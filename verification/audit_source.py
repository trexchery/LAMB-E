"""Compare frozen Typst and delivered TeX with a separate lexical pass."""
from argparse import ArgumentParser
from itertools import zip_longest
import hashlib
import json
from pathlib import Path
import re
import unicodedata

FROZEN = "a6ece7f194c955ed2a5ec08e250019348c1f53983c641137acf516cb41a0eebe"
PARTS = ("body.tex", "references.tex", "appendices.tex")
TYPOGRAPHY_EDITS = (
    ("The next page gives the precise carry and cost analysis.",
     "The next two subsections give the precise carry and cost analysis."),
    ("The next page describes the separate probability checks.",
     "The following subsection describes the separate probability checks."),
    ("The next page collects the bounds by observable.",
     "The table below collects the bounds by observable."),
)


def group(text, start):
    assert text[start] == "{"
    level = 1
    for match in re.finditer(r"\\[{}]|[{}]", text[start + 1:]):
        if match[0] == "{":
            level += 1
        elif match[0] == "}":
            level -= 1
        if not level:
            close = start + 1 + match.start()
            return text[start + 1:close], close + 1
    raise ValueError(f"Unclosed LaTeX group: {text[start:start + 80]!r}")


def strip_latex_math(text):
    pattern = re.compile(r"\\PaperDisplay\{|\\\(")
    pieces, formulas = [], []
    offset = 0
    while (match := pattern.search(text, offset)):
        pieces.append(text[offset:match.start()])
        if match[0] == r"\(":
            close = text.index(r"\)", match.end())
            value, offset = text[match.end():close], close + 2
        else:
            value, offset = group(text, match.end() - 1)
        formulas.append(value)
        pieces.append(" zzformulazz ")
    pieces.append(text[offset:])
    return "".join(pieces), formulas


def tokens(text):
    return re.findall(r"[^\W_]+", unicodedata.normalize("NFC", text))


def original_prose(source):
    text = source[source.index("= The question"):source.index("#heading(numbering:none)[Index of results]")]
    text = re.sub(r"#let refitem.*?\n\]\n", "", text, flags=re.S)
    text = re.sub(r'(?<!\\)\$.*?(?<!\\)\$', " zzformulazz ", text, flags=re.S)
    text = re.sub(r'(?m)^#heading\([^\n]*\)\[References(?: and provenance|(?: ·)? continued)?\]\n',
                  "", text)
    text = re.sub(r'(?m)^#block\(width:100%\)\[\n.*?<toc>\n\]\n', "", text, flags=re.S)
    text = re.sub(r'#refitem\((\d+),(.*?),"https?://[^"]+"\)$', r'\1 \2', text, flags=re.M)
    text = re.sub(r'#result-link\("[^"]+", body:\[([^\]]+)\]\)', r'\1', text)
    text = re.sub(r'#(?:claim|result-link)\("([^"]+)"\)', r'\1 ', text)
    text = re.sub(r'#(?:metadata|link)\("(?:[^"\\]|\\.)*"\)', '', text)
    text = re.sub(r'#raw\(("(?:(?:[^"\\])|(?:\\.))*")(?:,block:true)?\)',
                  lambda item: json.loads(item[1]), text)
    text = re.sub(r'(?m)^#set[^\n]*\n', '', text)
    text = re.sub(r'#tab\(\([^)]*\),', '', text)
    text = re.sub(r'#(?:heading|block|text|pagebreak|align|v)\([^)]*\)', '', text)
    # Block colour arguments contain a nested rgb(...) and are skipped as one call.
    text = re.sub(r',\s*inset:\s*\d+pt\s*,\s*width:\s*100%\)', '', text)
    text = re.sub(r'#(?:smallcaps|box|emph)(?=\[)', '', text)
    for before, after in TYPOGRAPHY_EDITS:
        text = text.replace(before, after)
    return text


def latex_prose(parts):
    text = "\n".join(parts)
    text = re.sub(r"(?m)^%.*$", "", text)
    text = re.sub(r"\\endfirsthead.*?\\endhead", "", text, flags=re.S)
    text, formula = strip_latex_math(text)
    text = re.sub(r"\\(?:begin\{PaperResult\}|label|ResultAnchor|href)\{[^}]+\}", "", text)
    text = re.sub(r"\\hyperref\[[^\]]+\]", "", text)
    text = re.sub(r"\\bibitem\{ref:(\d+)\}", r"\1 ", text)
    text = re.sub(r"\\addcontentsline\{[^}]+\}\{[^}]+\}\{[^}]+\}", "", text)
    text = re.sub(r"\\subsection\*\{References and provenance\}", "", text)
    text = re.sub(r"\\IndexHeading\{([^}]+)\}\{[^}]+\}", r"\1 ", text)
    text = re.sub(r"\\AppendixHeading\{([^}]+)\}", r"Appendix \1 ", text)
    text = re.sub(r"\\begin\{PaperTable\}\{[^\n]+\}\{\d+\}", "", text)
    text = re.sub(r"\\(?:begin|end)\{(?>thebibliography|enumerate|PaperTable|PaperResult|center|CodeBlock)\}(?:\{57\})?",
                  "", text)
    text = re.sub(r"\\(?:textasciicircum|textbackslash|textasciitilde|clearpage|phantomsection"
                  r"|TechnicalAppendices|PreprintContents|newline|item|texttt|textbf|textsc"
                  r"|mbox|ensuremath|toprule|midrule|bottomrule|endlastfoot|endfoot|emph|subsection"
                  r"|section|allowbreak|mid)\b\*?", "", text)
    return text, formula


def same(left, right, explanation):
    if left == right:
        return
    for index, (a, b) in enumerate(zip_longest(left, right)):
        if a != b:
            start, stop = max(0, index - 6), index + 11
            raise AssertionError((explanation, index, left[start:stop], right[start:stop]))


def audit(source, root):
    pinned = hashlib.sha256(source).hexdigest()
    assert pinned == FROZEN
    original = source.decode("utf-8")
    trace = json.loads((root / "conversion-map.json").read_text(encoding="utf-8"))
    assert trace["source_sha256"] == pinned
    parts = [(root / name).read_text(encoding="utf-8") for name in PARTS]
    raw_math = re.findall(r'(?<!\\)\$(.*?)(?<!\\)\$', original, re.S)
    same(raw_math, [item["typst"] for item in trace["math"]], "frozen math order and payload")
    formatted, formula = latex_prose(parts)
    placed_math = [item["latex"] for item in trace["math"] if item["origin"] == "body"]
    same(placed_math, formula, "math present in generated source in original order")
    a, b = tokens(original_prose(original)), tokens(formatted)
    same(a, b, "ordered prose words including result text and proofs")

    expected = re.findall(r'#(?:claim|metadata)\("([^"]+) · ([^"]+)"\)', original)
    actual = [(r["id"], r["title"]) for r in trace["results"]]
    assert len(expected) == 107 and len(set(expected)) == 107
    same(expected, actual, "ordered claim and metadata titles")
    index = (root / "results.tex").read_text(encoding="utf-8")
    index_rows = re.findall(r"^\\ResultIndexEntry\{[^}]+\}\{([^}]+)\}\{([^\n]+)\}$",
                            index, re.M)
    same(expected, index_rows, "index rows and titles")

    frozen_urls = re.findall(r'^#refitem\((\d+),.*?,"(https?://[^"]+)"\)$', original, re.M)
    latex_urls = re.findall(r"^\\bibitem\{ref:(\d+)\}.*?\\href\{([^}]+)\}", parts[1], re.M)
    assert len(frozen_urls) == 57
    same(frozen_urls, [(n, url.replace(r"\#", "#").replace(r"\%", "%")) for n, url in latex_urls],
         "ordered bibliography link targets")

    frozen_appendices = re.findall(r"^#heading\(numbering:\s*none\)\[Appendix ([A-Z]+) · ", original, re.M)
    compiled_appendices = re.findall(r"^\\AppendixHeading\{([A-Z]+)\}", parts[2], re.M)
    assert len(frozen_appendices) == 41
    same(frozen_appendices, compiled_appendices, "appendix order")
    print(f"PASS {len(a):,} ordered prose/math-marker tokens, {len(formula):,} body formulas, "
          f"{len(raw_math) - len(formula)} original abstract formulas, 107 index rows, "
          f"57 bibliography entries and {len(frozen_appendices)} appendices.")


def main():
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("frozen_typst", type=Path)
    parser.add_argument("latex_directory", type=Path)
    args = parser.parse_args()
    audit(args.frozen_typst.read_bytes(), args.latex_directory)


if __name__ == "__main__":
    main()
