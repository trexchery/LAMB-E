"""Read the evaluated math tree from Typst 0.15.2.

This is a parser bridge. It evaluates the frozen paper's mathematical markup
with the same operators as the original. Font variants are wrapped first so
their identity survives the public content API.
"""
from argparse import ArgumentParser
import hashlib
import json
from pathlib import Path
import re

SOURCE_SHA256 = "a6ece7f194c955ed2a5ec08e250019348c1f53983c641137acf516cb41a0eebe"

PROBE = r"""
#let encode(it) = {
  if type(it) == content {
    (fn: repr(it.func()), fields: it.fields().pairs().map(((k, v)) => (k, encode(v))).to-dict())
  } else if type(it) == array { it.map(encode) }
  else if type(it) == dictionary { it.pairs().map(((k, v)) => (k, encode(v))).to-dict() }
  else if type(it) in (str, bool, int, float, none) { it }
  else { repr(it) }
}
#show math.equation: it => [#metadata(encode(it.body)) <lambe-formula>]
"""
VARIANTS = ("bold", "cal", "upright", "italic", "bb", "frak", "sans", "serif", "mono", "script")


def probe(source, use_wrappers=True):
    import typst

    assert typst.__version__ == "0.15.2", typst.__version__
    operators = "\n".join(re.findall(r'^#let \w+ = math\.op\("[^"]+"\)$', source, re.M))
    assert len(operators.splitlines()) == 6
    wrappers = "\n".join(f"#let {name}(x) = box(x, width: {index}pt)"
                         for index, name in enumerate(VARIANTS, 1)) if use_wrappers else ""
    content = source[source.index("*Abstract.*"):]
    fragments = re.findall(r"(?<!\\)\$((?:\\\$|[^$])*?)(?<!\\)\$", content, re.S)
    program = "\n".join([PROBE, operators, wrappers, *("$" + f + "$" for f in fragments)])
    trees = json.loads(typst.query(program.encode(), "<lambe-formula>", field="value"))
    assert len(trees) == len(fragments) == 10656
    return [dict(typst=f, tree=t) for f, t in zip(fragments, trees, strict=True)]


def unmark_styles(node):
    """Restore the shape visible through the original Typst content API."""
    if isinstance(node, list):
        return [unmark_styles(item) for item in node]
    if isinstance(node, dict):
        if node.get("fn") == "box":
            return {"fn": "styled", "fields": {
                "child": unmark_styles(node["fields"]["body"]), "styles": "styles(..)"}}
        return {name: unmark_styles(value) for name, value in node.items()}
    return node


def main():
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--plain", action="store_true")
    parser.add_argument("--check-style-markers", action="store_true")
    args = parser.parse_args()
    data = args.source.read_bytes()
    assert hashlib.sha256(data).hexdigest() == SOURCE_SHA256
    source = data.decode("utf-8")
    trees = probe(source, not args.plain)
    if args.check_style_markers:
        assert not args.plain
        assert unmark_styles(trees) == probe(source, use_wrappers=False)
        print("PASS every style-marked math tree matches the original after restoring its style wrappers.")
    with args.output.open("w", encoding="utf-8", newline="\n") as output:
        for row in trees:
            output.write(json.dumps(row, ensure_ascii=False, separators=(",", ":")) + "\n")
    print(f"Read {len(trees)} evaluated Typst formulas.")


if __name__ == "__main__":
    main()
