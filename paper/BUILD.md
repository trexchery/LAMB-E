# Build the LAMB-E v1.1 LaTeX preprint

The seven LaTeX inputs are in this directory. Use Tectonic 0.17.0 with its standard LaTeX bundle.

    tectonic --keep-logs --keep-intermediates LAMB-E-preprint.tex

For the original frozen release timestamp, set SOURCE_DATE_EPOCH=1797526839. The current edition changes the author, affiliation and abstract relative to the reviewed anonymous LaTeX source. The proof text remains unchanged.

See ../artifact/manuscript/ARTIFACT.md for the independent numerical and formal research artifact.
