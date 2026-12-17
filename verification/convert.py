"""Convert the frozen LAMB-E v1.1 manuscript. Python 3.12, standard library."""
from argparse import ArgumentParser
from bisect import bisect_right
import hashlib
import json
from pathlib import Path
import re

from math_oracle import probe
from render_math import render_formula

SOURCE_SHA256 = "a6ece7f194c955ed2a5ec08e250019348c1f53983c641137acf516cb41a0eebe"
FIRST_SECTION = "= The question"
PAGINATION_EDITS = {
    "The next page gives the precise carry and cost analysis.":
        "The next two subsections give the precise carry and cost analysis.",
    "The next page describes the separate probability checks.":
        "The following subsection describes the separate probability checks.",
    "The next page collects the bounds by observable.":
        "The table below collects the bounds by observable.",
}

TEX_ESCAPE = str.maketrans({
    "\\": r"\textbackslash{}", "{": r"\{", "}": r"\}", "$": r"\$",
    "&": r"\&", "%": r"\%", "#": r"\#", "_": r"\_", "^": r"\textasciicircum{}",
    "~": r"\textasciitilde{}", "−": r"\ensuremath{-}", "∣": r"\ensuremath{\mid}",
})


def tex(value):
    return value.translate(TEX_ESCAPE)


def uri(value):
    # hyperref reads a URL with literal URL punctuation, including tilde.
    return value.replace("%", r"\%").replace("#", r"\#")


def result_key(identifier):
    return "res:" + identifier.lower().replace(" ", "-")


class Converter:
    def __init__(self, source, math_trees):
        self.source = source
        self.newlines = [m.start() for m in re.finditer("\n", source)]
        self.results = []
        self.references = []
        self.math = []
        self.edits = []
        self.result_links = []
        self.math_trees = iter(math_trees)

    def line(self, pos):
        return bisect_right(self.newlines, pos - 1) + 1

    def marker(self, pos):
        return f"\n% Typst line {self.line(pos)}\n"

    def quote(self, pos):
        # All strings in the frozen source use JSON-compatible escapes.
        assert self.source[pos] == '"', self.line(pos)
        value, consumed = json.JSONDecoder().raw_decode(self.source[pos:])
        return value, pos + consumed

    def balanced(self, pos, opening, closing):
        assert self.source[pos] == opening, (self.line(pos), self.source[pos:pos+40])
        cursor = pos + 1
        depth = 1
        while depth:
            char = self.source[cursor]
            if char == "\\":
                cursor += 2
                continue
            if char == "$" and opening == "[":
                cursor = self.end_math(cursor) + 1
                continue
            if char == '"' and opening == "(":
                _, cursor = self.quote(cursor)
                continue
            if char == "[" and opening == "(":
                cursor = self.balanced(cursor, "[", "]") + 1
                continue
            if char == "#" and opening == "[":
                call = re.match(r"#[\w-]+\(", self.source[cursor:])
                if call:
                    cursor = self.balanced(cursor + call.end() - 1, "(", ")") + 1
                    continue
            if char == opening:
                depth += 1
            elif char == closing:
                depth -= 1
            cursor += 1
        return cursor - 1

    def end_math(self, pos):
        match = re.search(r"(?<!\\)\$", self.source[pos + 1:])
        assert match is not None, self.line(pos)
        return pos + 1 + match.start()

    def markup_arg(self, pos):
        end = self.balanced(pos, "[", "]")
        return self.render(pos + 1, end), end + 1

    def add_result(self, title, pos):
        identifier, description = title.split(" · ", 1)
        self.results.append(dict(id=identifier, title=description, line=self.line(pos)))
        return result_key(identifier)

    def heading(self, opts, text, source_text, pos):
        meta = re.match(r'#metadata\("([^"]+)"\)', source_text)
        label = ""
        if meta:
            label = r"\label{" + result_key(meta[1].split(" · ", 1)[0]) + "}"
        if source_text == "References":
            return (r"\clearpage\phantomsection\addcontentsline{toc}{section}{References}" + "\n"
                    r"\begin{thebibliography}{57}" + "\n")
        if source_text.startswith("References · continued") or source_text == "References continued":
            return ""
        if source_text == "References and provenance":
            return ""
        if source_text.startswith("Index of results ·"):
            return ""
        if source_text == "Index of results":
            return r"\clearpage\IndexHeading{Index of results}{result-index}" + "\n"
        if source_text.startswith("Appendix "):
            letter, title = text.removeprefix("Appendix ").split(" · ", 1)
            return rf"\AppendixHeading{{{letter}}}{{{title}}}" + "\n"
        if not re.search(r"level\s*:\s*2", opts):
            raise ValueError((self.line(pos), opts, source_text))
        return r"\subsection*{" + text + "}" + label + "\n"

    def table(self, pos, end):
        widths_end = self.balanced(pos, "(", ")")
        units = re.findall(r"(\d+(?:\.\d+)?)(%|fr)", self.source[pos:widths_end])
        fixed = sum(float(x) for x, unit in units if unit == "%")
        flex = sum(float(x) for x, unit in units if unit == "fr")
        weights = [float(x) if unit == "%" else float(x) * (100 - fixed) / flex
                   for x, unit in units]
        assert weights, self.line(pos)
        cells = []
        pos = widths_end + 1
        while pos < end:
            if self.source[pos] in ", \n\t":
                pos += 1
            else:
                cell, pos = self.markup_arg(pos)
                cells.append(cell.strip())
        n = len(weights)
        assert len(cells) % n == 0, (self.line(end), n, len(cells))
        widths = [w / sum(weights) for w in weights]
        spec = "@{}" + "".join(rf"P{{{w:.8f}}}" for w in widths) + "@{}"
        lines = [r"\begin{PaperTable}{" + spec + r"}{" + str(n) + "}", r"\toprule"]
        header = [r"\textbf{" + cell + "}" for cell in cells[:n]]
        lines.extend([" & ".join(header) + r" \\", r"\midrule",
                      r"\endfirsthead", r"\toprule", " & ".join(header) + r" \\",
                      r"\midrule", r"\endhead", r"\midrule", r"\endfoot",
                      r"\bottomrule", r"\endlastfoot"])
        lines += [" & ".join(cells[i:i+n]) + r" \\" for i in range(n, len(cells), n)]
        lines.append(r"\end{PaperTable}")
        return "\n".join(lines) + "\n"

    def tagged(self, pos, end):
        source = self.source
        match = re.match(r"#([\w-]+)", source[pos:end])
        assert match, (self.line(pos), source[pos:pos + 40])
        name = match[1]
        arg_start = pos + match.end()
        args_end = arg_start
        args = ""
        if source[arg_start] == "(":
            args_end = self.balanced(arg_start, "(", ")") + 1
            args = source[arg_start + 1:args_end - 1]
        if name in ("pagebreak", "v", "set"):
            if name == "set":
                return "", source.index("\n", pos)
            return "", args_end
        if name == "tab":
            return self.marker(pos) + self.table(arg_start + 1, args_end - 1), args_end
        if name == "results":
            return "", args_end
        if name == "metadata":
            title, _ = self.quote(arg_start + 1)
            self.add_result(title, pos)
            return (r"\ResultAnchor{" + result_key(title.split(" · ", 1)[0]) + "}"
                    if title.startswith("Lemma 49a ") else ""), args_end
        if name == "claim":
            title, _ = self.quote(arg_start + 1)
            key = self.add_result(title, pos)
            body, close = self.markup_arg(args_end)
            block = (r"\begin{PaperResult}{" + key + "}{" + tex(title.replace(" · ", ". ", 1))
                     + "}\n" + body.strip() + "\n" + r"\end{PaperResult}" + "\n")
            return self.marker(pos) + block, close
        if name == "refitem":
            num = re.match(r"\d+,\s*", args)[0]
            offset = arg_start + 1 + len(num)
            authors, offset = self.markup_arg(offset)
            title, offset = self.markup_arg(offset + 1)
            publication, offset = self.markup_arg(offset + 1)
            url, _ = self.quote(offset + 1)
            n = int(num.strip().rstrip(","))
            self.references.append(dict(number=n, authors=authors, title=title,
                                        publication=publication, url=url, line=self.line(pos)))
            return self.marker(pos) + (rf"\bibitem{{ref:{n}}} {authors} "
                                       rf"\href{{{uri(url)}}}{{\emph{{{title}}}}}. {publication}"
                                       + "\n"), args_end
        if name == "result-link":
            identifier, offset = self.quote(arg_start + 1)
            shown = tex(identifier)
            if offset < args_end - 1:
                body = re.match(r",\s*body\s*:\s*", source[offset:args_end])[0]
                shown, _ = self.markup_arg(offset + len(body))
            self.result_links.append(identifier)
            return r"\hyperref[" + result_key(identifier) + "]{" + shown + "}", args_end
        if name == "raw":
            body, _ = self.quote(arg_start + 1)
            body = tex(body).replace("/", r"/\allowbreak{}")
            if "block:true" in args or "\n" in body:
                body = body.replace(" ", r"\ ")
                return r"\begin{CodeBlock}" + body.replace("\n", r"\\" + "\n") + r"\end{CodeBlock}", args_end
            return r"\texttt{" + body + "}", args_end
        if name == "link":
            url, _ = self.quote(arg_start + 1)
            label, close = self.markup_arg(args_end)
            return r"\href{" + uri(url) + "}{" + label + "}", close
        if name == "outline":
            return r"\PreprintContents", args_end
        if name in ("heading", "align", "block", "box", "text", "emph", "smallcaps"):
            body, close = self.markup_arg(args_end)
            if name == "heading":
                body = self.heading(args, body, source[args_end + 1:close - 1], pos)
                tag = re.match(r" <[a-z-]+>", source[close:])
                if tag:
                    close += len(tag[0])
                return self.marker(pos) + body, close
            if name == "align":
                return "\n" + r"\begin{center}" + body.strip() + r"\end{center}" + "\n", close
            if name == "block":
                return "\n" + body.strip() + "\n", close
            if name == "box":
                return r"\mbox{" + body + "}", close
            if name == "text":
                if body == "Notation and reading paths":
                    return r"\IndexHeading{Notation and reading paths}{notation}" + "\n", close
                return body, close
            command = "emph" if name == "emph" else "textsc"
            return "\\" + command + "{" + body + "}", close
        raise ValueError((self.line(pos), name, args))

    def list(self, start, end):
        inner = []
        pos = start
        while self.source.startswith("+ ", pos):
            tail = re.search(r"\n(?:\n|\+ )", self.source[pos + 2:end])
            stop = end if tail is None else pos + 2 + tail.start()
            inner.append(r"\item " + self.render(pos + 2, stop).strip())
            pos = stop
            while pos < end and self.source[pos] == "\n":
                pos += 1
        return "\n" + r"\begin{enumerate}" + "\n" + "\n".join(inner) + "\n" + r"\end{enumerate}" + "\n\n", pos

    def render(self, start, end, math_origin="body"):
        source = self.source
        out = []
        pos = start
        while pos < end:
            char = source[pos]
            if char == "\\" and source[pos + 1] in "[]":
                out.append(source[pos + 1])
                pos += 2
                continue
            if char == "\\" and source[pos + 1] in " \n":
                out.append(r"\newline{}" + "\n")
                pos += 2
                continue
            if char == "$":
                stop = self.end_math(pos)
                original = source[pos + 1:stop]
                display = original[:1].isspace() and original[-1:].isspace()
                try:
                    record = next(self.math_trees)
                    assert record["typst"] == original, (record["typst"], original)
                    converted = render_formula(record["tree"], display=display)
                except Exception as error:
                    raise ValueError(f"Typst line {self.line(pos)}: {original!r}") from error
                self.math.append(dict(line=self.line(pos), display=display, typst=original,
                                      latex=converted, origin=math_origin))
                if display:
                    out.append(self.marker(pos) + r"\PaperDisplay{" + converted + "}\n")
                else:
                    out.append(r"\(" + converted + r"\)")
                pos = stop + 1
                continue
            if char == "#":
                fragment, pos = self.tagged(pos, end)
                out.append(fragment)
                continue
            if char == "*":
                stop = pos + 1
                while source[stop] != "*":
                    stop = self.end_math(stop) + 1 if source[stop] == "$" else stop + 1
                    assert stop < end, self.line(pos)
                body = self.render(pos + 1, stop, math_origin)
                out.append((r"\emph{" if body.startswith("Proof") else r"\textbf{") + body + "}")
                pos = stop + 1
                continue
            if (pos == 0 or source[pos - 1] == "\n") and source.startswith("+ ", pos):
                fragment, pos = self.list(pos, end)
                out.append(fragment)
                continue
            if (pos == 0 or source[pos - 1] == "\n") and source.startswith(("= ", "== "), pos):
                stop = source.index("\n", pos)
                level, title = source[pos:stop].split(" ", 1)
                command = "section" if level == "=" else "subsection"
                out.append(self.marker(pos) + "\\" + command + "{" + tex(title) + "}\n")
                pos = stop
                continue
            if char == "<" and source.startswith("<toc>", pos):
                pos += len("<toc>")
                continue
            if source.startswith("The next page ", pos):
                original = source[pos:source.index(".", pos) + 1]
                replacement = PAGINATION_EDITS[original]
                self.edits.append(dict(line=self.line(pos), original=original, replacement=replacement))
                out.append(replacement)
                pos += len(original)
                continue
            if char == "," and pos + 1 < end and source[pos - 1].isdigit() and source[pos + 1].isdigit():
                out.append(r",\allowbreak{}")
                pos += 1
                continue
            out.append(tex(char))
            pos += 1
        return "".join(out)

    def generate(self, output):
        s = self.source
        first = s.index(FIRST_SECTION)
        bib = s.index("#heading(numbering:none)[References]")
        bib_def_start = s.index("#let refitem", bib)
        bib_items_start = s.index("#refitem(1,", bib_def_start)
        provenance = s.index("*Source editions.*", bib_items_start)
        app = s.index("#heading(numbering: none)[Appendix A")
        index = s.index("#heading(numbering:none)[Index of results]")
        # Record all old abstract formulas even though the abstract is edited independently.
        self.render(s.index("*Abstract.*"), first, math_origin="frozen abstract")
        chunks = {
            "body.tex": self.render(first, bib),
            "references.tex": (self.render(bib, bib_def_start) + self.render(bib_items_start, provenance)
                               + r"\end{thebibliography}" + "\n"
                               + r"\subsection*{References and provenance}" + "\n"
                               + self.render(provenance, app)),
            "appendices.tex": r"\TechnicalAppendices" + "\n" + self.render(app, index),
            "results.tex": self.render(index, len(s)),
        }
        assert len(self.results) == 107
        assert next(self.math_trees, None) is None
        identifiers = {r["id"] for r in self.results}
        assert len(identifiers) == 107 and set(self.result_links) <= identifiers
        assert [r["number"] for r in self.references] == list(range(1, 58))
        index_lines = [r"\begin{ResultIndex}"]
        for result in self.results:
            identifier = result["id"]
            index_lines.append(rf"\ResultIndexEntry{{{result_key(identifier)}}}"
                               rf"{{{tex(identifier)}}}{{{tex(result['title'])}}}")
        index_lines.append(r"\end{ResultIndex}")
        chunks["results.tex"] += "\n" + "\n".join(index_lines) + "\n"
        output.mkdir(parents=True, exist_ok=True)
        for filename, content in chunks.items():
            content = re.sub(r"\n[ \t]*\n(?:[ \t]*\n)+", "\n\n", content)
            (output / filename).write_text(content, encoding="utf-8", newline="\n")
        report = dict(source_sha256=SOURCE_SHA256, math=self.math, results=self.results,
                      references=self.references, editorial_body_edits=self.edits)
        (output / "conversion-map.json").write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n",
                                                    encoding="utf-8", newline="\n")
        print(f"Converted {len(self.math)} formula spans, {len(self.results)} indexed results, "
              f"and {len(self.references)} references.")


def main():
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("--output", type=Path, default=Path(__file__).resolve().parent)
    parser.add_argument("--math-trees", type=Path, help="reuse the output of math_oracle.py")
    args = parser.parse_args()
    original = args.source.read_bytes()
    if hashlib.sha256(original).hexdigest() != SOURCE_SHA256:
        parser.exit(1, "Source SHA-256 does not match the frozen manuscript.\n")
    source = original.decode("utf-8")
    if args.math_trees:
        with args.math_trees.open(encoding="utf-8") as tree_file:
            Converter(source, map(json.loads, tree_file)).generate(args.output)
    else:
        Converter(source, probe(source)).generate(args.output)


if __name__ == "__main__":
    main()
