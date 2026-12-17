"""Inspect the generated PDF. Optional PNGs support a full visual review."""
from argparse import ArgumentParser
import hashlib
import json
from pathlib import Path
import re
import unicodedata

import pymupdf

LOCAL_LINKS = {pymupdf.LINK_GOTO, pymupdf.LINK_NAMED}


def normal(s):
    return " ".join(unicodedata.normalize("NFKC", s).split())


def inspect(pdf, manifest):
    data = json.loads(manifest.read_text(encoding="utf-8"))
    assert len(data["references"]) == 57 and len(data["results"]) == 107
    urls = set()
    expected_urls = {ref["url"] for ref in data["references"]}
    with pymupdf.open(pdf) as doc:
        contents = doc.get_toc()
        index, = [n - 1 for _, title, n in contents if title == "Index of results"]
        text = [normal(page.get_text()) for page in doc]
        targets = set()
        index_text = " ".join(text[index:])
        for result in data["results"]:
            assert normal(result["id"]) in index_text, result
        bounds_issues = []
        n_internal = 0
        n_external = 0
        for i, page in enumerate(doc):
            assert "\ufffd" not in text[i] and len(text[i]) > 350, (i + 1, len(text[i]))
            for block in page.get_text("blocks"):
                x0, y0, x1, y1 = block[:4]
                if (x0 < 69 or x1 > page.rect.width - 69 or y0 < 65
                        or y1 > page.rect.height - 34):
                    bounds_issues.append([i + 1, [round(n, 2) for n in block[:4]], block[4][:90]])
            for link in page.get_links():
                if link["kind"] == pymupdf.LINK_URI:
                    n_external += 1
                    urls.add(link["uri"])
                elif link["kind"] in LOCAL_LINKS:
                    dest = link["page"]
                    assert 0 <= dest < len(doc), (i + 1, link)
                    n_internal += 1
                    if i >= index and link["from"].y0 < page.rect.height - 58:
                        targets.add((dest, round(link["to"].y, 2)))
        missing_uris = sorted(expected_urls - urls)
        assert len(targets) == len(data["results"]), (len(targets), len(data["results"]))
        # The first annotation of each index row goes to a page carrying its result identifier.
        index_anchors = []
        for i in range(index, len(doc)):
            page = doc[i]
            seen = set()
            for link in sorted(page.get_links(), key=lambda link: (link["from"].y0, link["from"].x0)):
                if link["kind"] not in LOCAL_LINKS or link["from"].y0 >= page.rect.height - 58:
                    continue
                key = (link["page"], round(link["to"].y, 2))
                if key not in seen:
                    seen.add(key)
                    index_anchors.append(key)
        assert len(index_anchors) == len(data["results"])
        for result, (page, _) in zip(data["results"], index_anchors, strict=True):
            assert re.search(r"\b" + re.escape(result["id"]) + r"\b", text[page]), (result, page + 1)
        return {
            "sha256": hashlib.sha256(pdf.read_bytes()).hexdigest(),
            "pages": len(doc),
            "first_index_page": index + 1,
            "bookmarks": len(contents),
            "index_destinations": len(targets),
            "resolved_internal_links": n_internal,
            "external_links": n_external,
            "present_bibliography_urls": len(expected_urls) - len(missing_uris),
            "missing_bibliography_urls": missing_uris,
            "outlying_text_bounds": bounds_issues,
            "metadata": doc.metadata,
        }


def render(pdf, preview=None, sheets=None):
    with pymupdf.open(pdf) as doc:
        if preview:
            doc[0].get_pixmap(matrix=pymupdf.Matrix(2, 2), alpha=False).save(preview)
        if sheets:
            from PIL import Image, ImageDraw
            sheets.mkdir(parents=True, exist_ok=True)
            columns, rows = 4, 3
            width, height, gap = 225, 319, 12
            for begin in range(0, len(doc), columns * rows):
                end = min(begin + columns * rows, len(doc))
                canvas = Image.new("RGB", (columns * (width + gap) + gap,
                                            rows * (height + 26 + gap) + gap), "#dedede")
                draw = ImageDraw.Draw(canvas)
                for i in range(begin, end):
                    j = i - begin
                    page = doc[i]
                    mx = width / page.rect.width
                    pix = page.get_pixmap(matrix=pymupdf.Matrix(mx, mx), alpha=False)
                    x = gap + j % columns * (width + gap)
                    y = gap + j // columns * (height + 26 + gap)
                    canvas.paste(Image.frombytes("RGB", [pix.width, pix.height], pix.samples), (x, y + 20))
                    draw.text((x + 8, y + 3), str(i + 1), fill="#202020")
                canvas.save(sheets / f"pages-{begin + 1:03d}-{end:03d}.png")


def main():
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("pdf", type=Path)
    parser.add_argument("conversion_map", type=Path)
    parser.add_argument("--preview", type=Path)
    parser.add_argument("--sheets", type=Path)
    args = parser.parse_args()
    result = inspect(args.pdf, args.conversion_map)
    print(json.dumps(result, ensure_ascii=False, indent=2))
    if args.preview or args.sheets:
        render(args.pdf, args.preview, args.sheets)
    return int(bool(result["missing_bibliography_urls"] or result["outlying_text_bounds"]))


if __name__ == "__main__":
    raise SystemExit(main())
