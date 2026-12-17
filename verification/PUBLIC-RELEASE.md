**Editorial update on main.** Only the abstract changed in the manuscript. The rebuilt 293-page PDF passed the link, index and page-boundary audit. Its SHA-256 is 2d3c242f1099b2fe083ba3e84ecf1d0c0b2ca809fc7c2f6086402a4c3074c14a. The checks below describe the original v1.1 tag.

# Public release verification

The public LaTeX edition is derived from the frozen LAMB-E v1.1 research release. The anonymous LaTeX derivative passed an independent fidelity audit of 107 indexed results, 57 references, 41 appendices, and 10,656 original mathematical spans. Its 293-page PDF reproduced byte for byte from the source ZIP; six underfull line-spacing diagnostics remained.

This release changes the author and affiliation in authors.tex only, and supplies an updated build guide. The private release wrapper, internal agent review records and coordinator logs are not distributed.

The 256 original standalone artifact payloads were verified against the original manifest. In the public copy, the machine hostname was generalized in two documentation/test-record files and a local default cache directory was renamed in the Lean verifier. All remaining payloads are byte-identical, including the frozen Typst PDF and source, all 66 Lean proof modules, numerical test data, and reference implementation. SHA256SUMS in artifact reflects the public bytes.

The prior combined Lean audit recorded 471 public theorems under its name filter, 1,289 theorem objects, 485 definitions and zero opaque declarations. Its two negative controls passed. The original reference/numerical replay passed 50 commands, 35 numerical stages and 29 interstage comparisons, as well as the reference-port checks. These are reported prior verification results, not a fresh independent audit of the public edition. Full protocol refinement and the analytic acceptance and quantum-observer arguments are not completely Lean-verified.

To verify the public manifest, from artifact run:

    python manuscript/artifact.py --verify

See the artifact guide for full replay and dependency details.

## Public PDF checks

The named PDF was rebuilt with Tectonic 0.17.0. All five substantive LaTeX source files match the reviewed anonymous edition byte for byte. All 293 pages have identical text after replacing the author line and accounting for two lines reflowing onto page 2. Raster comparison found changes on pages 1 and 2 only. The source audit passed all 118,969 ordered prose/math-marker tokens, 10,656 formula checks, 107 index rows, 57 bibliography entries and 41 appendices. The PDF audit confirmed 60 bookmarks, 1,012 resolved internal links, all 57 bibliography URLs, and no outlying text bounds. It retained the six original underfull spacing warnings. The public PDF SHA-256 is `7d18a9bd8ead00c9b92a03e0a83df618c853fe4b47fc124e735a86857b1d757d`.
