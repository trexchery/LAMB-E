"""Render the evaluated Typst math trees used in LAMB-E as LaTeX."""
import re

from math_oracle import VARIANTS

GLYPHS = {
    '−': '-', '≤': r'\le', '≥': r'\ge', '≠': r'\ne', '∈': r'\in', '∉': r'\notin',
    '∑': r'\sum', '∏': r'\prod', '∫': r'\int', '⨂': r'\bigotimes', '⊗': r'\otimes',
    '⊆': r'\subseteq', '⊂': r'\subset', '∩': r'\cap', '∪': r'\cup', '∅': r'\varnothing',
    '∣': r'\mid', '‖': r'\Vert', '∖': r'\setminus', '\\': r'\backslash',
    '⋅': r'\cdot', '×': r'\times', '∗': r'\ast', '○': r'\circ', '±': r'\pm',
    '→': r'\to', '←': r'\leftarrow', '↦': r'\mapsto', '…': r'\ldots', '∞': r'\infty',
    '∂': r'\partial', '∇': r'\nabla', '∨': r'\lor', '≡': r'\equiv', '∼': r'\sim',
    '⊤': r'\top', '⊥': r'\bot', 'ℓ': r'\ell', '□': r'\square',
    '≔': r'\mathrel{:=}', '≕': r'\mathrel{=:}',
    'ℂ': r'\mathbb{C}', 'ℚ': r'\mathbb{Q}', 'ℝ': r'\mathbb{R}', 'ℤ': r'\mathbb{Z}',
    '⌈': r'\lceil', '⌉': r'\rceil', '⌊': r'\lfloor', '⌋': r'\rfloor',
    '⟨': r'\langle', '⟩': r'\rangle', '{': r'\{', '}': r'\}',
    'α': r'\alpha', 'β': r'\beta', 'γ': r'\gamma', 'δ': r'\delta', 'ε': r'\varepsilon',
    'ζ': r'\zeta', 'η': r'\eta', 'θ': r'\theta', 'ι': r'\iota', 'κ': r'\kappa',
    'λ': r'\lambda', 'μ': r'\mu', 'ν': r'\nu', 'ξ': r'\xi', 'π': r'\pi',
    'ρ': r'\rho', 'σ': r'\sigma', 'τ': r'\tau', 'φ': r'\varphi', 'χ': r'\chi',
    'ψ': r'\psi', 'ω': r'\omega', 'Γ': r'\Gamma', 'Δ': r'\Delta', 'Θ': r'\Theta',
    'Λ': r'\Lambda', 'Π': r'\Pi', 'Φ': r'\Phi', 'Ψ': r'\Psi', 'Ω': r'\Omega',
}
OPEN = {"(", "[", "{", "|", "‖", "⟨", "⌈", "⌊"}
CLOSE = {")", "]", "}", "|", "‖", "⟩", "⌉", "⌋"}
ACCENT = {"̃": r"\tilde", "̂": r"\hat"}
STYLES = {
    "bold": r"\boldsymbol", "cal": r"\mathcal", "upright": r"\mathrm",
    "italic": r"\mathit", "bb": r"\mathbb", "frak": r"\mathfrak",
    "sans": r"\mathsf", "serif": r"\mathrm", "mono": r"\mathtt", "script": r"\mathcal",
}
TEXT_ESCAPES = str.maketrans({
    "#": r"\#", "%": r"\%", "&": r"\&", "_": r"\_", "\\": r"\textbackslash{}",
    "{": r"\{", "}": r"\}", "$": r"\$", "~": r"\textasciitilde{}", "^": r"\textasciicircum{}",
})


def glyph(text):
    if text in GLYPHS:
        return GLYPHS[text] + " "
    if re.fullmatch(r"[a-zA-Z0-9()[\]+.,:<>!=|/\-]", text):
        return text
    raise ValueError(f"Unmapped Typst glyph {text!r}")


def flat(node):
    """Yield adjacent sequence items while keeping grouping nodes intact."""
    if node["fn"] == "sequence":
        for child in node["fields"]["children"]:
            yield from flat(child)
    else:
        yield node


def symbol(node):
    return node["fields"]["text"] if node["fn"] == "symbol" else None


def delimited(body):
    items = [node for node in flat(body) if node["fn"] != "space"]
    if len(items) >= 2:
        first, last = symbol(items[0]), symbol(items[-1])
        if first in OPEN and last in CLOSE:
            middle = "".join(render(child) for child in items[1:-1])
            return r"\left" + glyph(first) + middle + r"\right" + glyph(last)
    return render(body)


def attachment(fields):
    base = render(fields["base"])
    if fields["base"]["fn"] in {"attach", "sequence"}:
        base = "{" + base + "}"
    if "b" in fields:
        base += "_{" + render(fields["b"]) + "}"
    if "t" in fields:
        base += "^{" + render(fields["t"]) + "}"
    if "tr" in fields:
        assert fields["tr"]["fn"] == "primes" and "t" not in fields
        base += "^{" + render(fields["tr"]) + "}"
    return base


def render(node):
    kind, fields = node["fn"], node["fields"]
    if kind == "sequence":
        return "".join(render(child) for child in fields["children"])
    if kind == "space":
        # A Typst math space guides parsing. It has no fixed printed width.
        return ""
    if kind == "symbol":
        return glyph(fields["text"])
    if kind == "text":
        text = fields["text"]
        if re.fullmatch(r"[0-9]+(?:\.[0-9]+)?|!!", text):
            return text
        return r"\text{" + text.translate(TEXT_ESCAPES) + "}"
    if kind == "frac":
        return r"\frac{" + render(fields["num"]) + "}{" + render(fields["denom"]) + "}"
    if kind == "attach":
        return attachment(fields)
    if kind == "lr":
        return delimited(fields["body"])
    if kind == "box":
        match = re.fullmatch(r"0% \+ (\d+)pt", fields["width"])
        style = VARIANTS[int(match[1]) - 1]
        return STYLES[style] + "{" + render(fields["body"]) + "}"
    if kind == "op":
        text = fields["text"]["fields"]["text"]
        if text == "mod":
            return r"\bmod "
        star = "*" if fields.get("limits") else ""
        return r"\operatorname" + star + "{" + text.translate(TEXT_ESCAPES) + "}"
    if kind == "primes":
        return r"\prime " * fields["count"]
    if kind == "root":
        return r"\sqrt{" + render(fields["radicand"]) + "}"
    if kind == "binom":
        assert len(fields["lower"]) == 1
        return r"\binom{" + render(fields["upper"]) + "}{" + render(fields["lower"][0]) + "}"
    if kind == "accent":
        return ACCENT[fields["accent"]] + "{" + render(fields["base"]) + "}"
    if kind == "overline":
        return r"\overline{" + render(fields["body"]) + "}"
    if kind == "h":
        return {"1em": r"\quad ", "0.17em": r"\,"}[fields["amount"]]
    if kind == "class":
        # The only generated styled atom here is Typst's upright differential.
        assert fields["class"] == "unary" and symbol(fields["body"]["fields"]["child"]) == "d"
        return r"\mathrm{d}"
    if kind == "raw":
        return r"\texttt{" + fields["text"].translate(TEXT_ESCAPES) + "}"
    if kind == "align-point":
        return "&"
    if kind == "linebreak":
        return r"\\"
    if kind == "cases":
        rows = [render(row) for row in fields["children"]]
        # The point following each case expression is the sole alignment column.
        assert all(row.count("&") <= 1 for row in rows)
        return r"\begin{cases}" + r"\\".join(rows) + r"\end{cases}"
    if kind == "mat":
        rows = [" & ".join(map(render, row)) for row in fields["rows"]]
        return r"\begin{pmatrix}" + r"\\".join(rows) + r"\end{pmatrix}"
    raise ValueError(f"Unmapped Typst math node: {node!r}")


def render_formula(tree, display=False):
    items = list(flat(tree))
    if any(child["fn"] in {"align-point", "linebreak"} for child in items):
        result = render(tree)
        result = r"\begin{aligned}" + result + r"\end{aligned}"
    elif display:
        result = render(tree)
    else:
        result = "".join(r",\allowbreak{}" if symbol(child) == "," else render(child)
                         for child in items)
    return result.strip()
