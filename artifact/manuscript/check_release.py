"""Inspect a LAMB-E release without importing its proof or protocol code.

Run in an extracted release or beside the archive in the source checkout.
This checks structure and internal consistency. The manifest is unsigned.
"""
import argparse
import ast
from hashlib import sha256
from pathlib import Path, PurePosixPath
import re
import shlex
from zipfile import ZipFile


HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
MANIFEST = "SHA256SUMS"
ZIP = HERE / "LAMB-E-artifact.zip"
FORMAL = "manuscript/formal/"


def check(condition, message):
    if not condition:
        raise ValueError(message)


def read_members():
    # Read only the canonical paths in the manifest. Never extract a ZIP.
    def verify(read, names=None):
        raw = read(MANIFEST)
        files = {}
        for line in raw.decode("ascii").splitlines():
            digest, name = line.split("  ", 1)
            parts = PurePosixPath(name).parts
            check(re.fullmatch(r"[A-Za-z0-9_./-]+", name) and
                  parts and parts[0] in ("experiments", "impl", "manuscript", "reviews") and
                  ".." not in parts and "/".join(parts) == name and name not in files, name)
            data = read(name)
            check(sha256(data).hexdigest() == digest, name)
            if not name.endswith(".pdf"):
                data.decode("utf-8")
                check(b"\r" not in data, name)
            files[name] = data
        check(list(files) == sorted(files), "manifest order")
        if names is not None:
            check(names == list(files) + [MANIFEST], "missing, extra or repeated ZIP member")
        print("PASS", len(files), "raw payloads, manifest SHA256", sha256(raw).hexdigest())
        return files

    if (ROOT / MANIFEST).is_file():
        def read(name):
            path = (ROOT / name).resolve()
            check(path.is_relative_to(ROOT), name)
            return path.read_bytes()
        return verify(read)
    with ZipFile(ZIP) as archive:
        return verify(archive.read, archive.namelist())


def assignments(data):
    return {x.targets[0].id: x.value for x in ast.parse(data).body
            if isinstance(x, ast.Assign) and isinstance(x.targets[0], ast.Name)}


def check_commands(files, guide):
    script = assignments(files["manuscript/artifact.py"])

    def string(node):
        if isinstance(node, ast.Name) and node.id in ("TENT", "REPLAY"):
            return ast.literal_eval(script[node.id])
        if isinstance(node, ast.BinOp) and isinstance(node.op, ast.Add):
            return string(node.left) + string(node.right)
        return ast.literal_eval(node)

    commands = [[string(arg) for arg in cmd.elts] for cmd in script["COMMANDS"].elts]
    manual = guide[guide.index("python experiments/tent_prereqs.py"):].split(chr(96)*3)[0]
    check(commands == [shlex.split(line)[1:] for line in manual.strip().splitlines()],
          "guided commands disagree with the driver")
    for cmd in commands:
        check(cmd[0] in files, cmd[0])
    steps = ast.literal_eval(assignments(files["experiments/range_verify.py"])["steps"])
    for line in steps:
        check("experiments/" + line[0].split()[0] + ".py" in files, line[0])
    check(len(commands) == 50 and len(steps) == 35, "replay inventory")

    # Independent reconstruction of the test harness's LF-normalised source ID.
    port = ["impl/" + f + ".py" for f in (
        "abb", "lamb", "limbs", "ringops", "recovery", "test_lamb", "unit_tests")]
    port += ["experiments/" + f + ".py" for f in (
        "fndsa_law", "ring", "e11_exact_ortho", "e12_end_to_end", "params121",
        "e10_costs", "exact_public", "worker_budget")]
    code_id = sha256(b"".join(files[x] for x in port)).hexdigest()[:12]
    check(code_id == ast.literal_eval(script["PORT"]) and code_id in guide, "port ID")
    print("PASS", len(commands), "commands,", len(steps), "range stages, port ID", code_id)


def check_modules(files):
    mod = assignments(files[FORMAL + "check_arithmetic.py"])["MODULES"]
    order = ("LambeTent",) + ast.literal_eval(mod)
    names = [x.replace("/", ".") for x in order]
    check(len(set(names)) == len(order) and order[-1] == "LambeFormal/Audit", "Lean order")
    check({FORMAL + m + ".lean" for m in order} ==
          {k for k in files if k.endswith(".lean")}, "Lean source list")
    for i, name in enumerate(order):
        source = files[FORMAL + name + ".lean"].decode()
        for dep in re.findall(r"^import (\S+)", source, re.M):
            if dep.split(".")[0] in {"Wings", "LambeFormal", "LambeProbability", "LambeNext", "LambeClosure", "LambeTent"}:
                check(dep in names[:i], (name, dep))
    audit = source.split("def lambeProjectModules : List Name := [", 1)[1].split("]", 1)[0]
    audited = re.findall(r"`([\w.]+)", audit)
    check(sorted(audited) == sorted(names[:-1]), "audit omits or repeats a module")
    imports = re.findall(r"^import ((?:Wings|LambeTent|LambeFormal|LambeProbability|LambeNext|LambeClosure)\S*)$", source, re.M)
    check(sorted(imports) == sorted(audited) and len(audited) == 66,
          "expected all 66 proof modules in both the imports and the audit")
    guide = files["manuscript/ARTIFACT.md"].decode()
    check("compiles 66 proof modules" in guide and "imports all 66 modules" in guide,
          "check the guide's proof counts")
    print("PASS", len(audited), "proof modules in both inventories")


def check_paper(files, pdf):
    source = files["manuscript/LAMB-E.typ"].decode()
    titles = re.findall(r'#(?:claim|metadata)\("([^"]+) · [^"]+"\)', source)
    check(len(set(titles)) == len(titles) == 107, "missing or repeated result")
    check({int(t.split()[1]) for t in titles if t.split()[1].isdigit()} ==
          set(range(1, 97)), "result numbers")
    for name in re.findall(r'#result-link\("([^"]+)"', source):
        check(name in titles, name)
    refs = re.findall(r'^#refitem\((\d+),.*?,"(https?://[^"]+)"\)$', source, re.M)
    expected = list(range(1, 58))
    check([int(n) for n, _ in refs] == expected, "reference numbers")
    citations = re.findall(r"\\\[([0-9][^]\n]{0,40}?)\\\]", source)
    used = {int(n) for v in citations for n in re.match(r"[0-9]+(?:,[0-9]+)*", v)[0].split(",")}
    check(used == set(expected), "uncited or missing references")
    print("PASS", len(titles), "indexed results,", len(refs), "numbered references")
    if not pdf:
        return

    import pymupdf
    with pymupdf.open(stream=files["manuscript/LAMB-E.pdf"], filetype="pdf") as doc:
        title = re.search(r'#set document\(title: "([^"]+)"', source)[1]
        check(doc.metadata["title"] == title, "PDF title")
        toc = doc.get_toc()
        ix, = [page-1 for _, name, page in toc if name == "Index of results"]
        check(len(doc) == ix+3, "index length")
        urls, links, page_text = set(), {}, []
        for p in doc:
            page_text.append(p.get_text())
            check("\ufffd" not in page_text[-1] and len(page_text[-1]) > 850, p.number+1)
            body = [b for b in p.get_text("blocks") if 49 < b[1] < 781]
            check(body and all(57 <= b[0] < b[2] <= 547 and b[3] < 780 for b in body),
                  ("body outside area", p.number+1))
            for link in p.get_links():
                if link["kind"] == pymupdf.LINK_URI:
                    urls.add(link["uri"])
                    continue
                dest = link["page"]
                check(0 <= dest < len(doc), ("link", p.number+1))
                if p.number >= ix and link["from"].y0 > 49:
                    key = (dest, round(link["to"].y))
                    links.setdefault(key, p.number)
        check(len(links) == len(titles), "index destinations")
        for title, ((dest, _), page) in zip(titles, links.items()):
            check(title in page_text[page] and title in page_text[dest], (title, dest+1))
        for n, url in refs:
            check(url in urls, ("reference link", n, url))
        print("PASS", len(doc), "pages,", len(toc), "bookmarks, index targets and references")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--pdf", action="store_true", help="also inspect PDF with PyMuPDF")
    options = parser.parse_args()
    files = read_members()
    check_commands(files, files["manuscript/ARTIFACT.md"].decode())
    check_modules(files)
    check_paper(files, options.pdf)


if __name__ == "__main__":
    main()
