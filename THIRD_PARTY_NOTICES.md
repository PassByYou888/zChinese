# Third-party and historical corpus notices

This repository contains no vendored third-party source code. The core Pascal units under `src/` and the Lazarus demo code under `demos/` were written specifically for zChinese 2.0.

## Historical dictionary and corpus

- The rebuilt dictionaries under `dict/` are derived from the author's legacy zChinese 1.x dictionary archive and its name-category corpus. Legacy zChinese was released by the same author under Apache License 2.0.
- Word ordering and frequency filtering used the author's local Chinese general-word frequency table. Only derived entries and frequencies needed for segmentation are shipped in `dict/lexicon.tsv`; the raw frequency table is not included as a standalone file.
- The new `dict/` files were generated and verified by the author's dictionary build flow (see `tools/build_dict.py` and `dict/manifest.json`). Entry counts and SHA-256 hashes are recorded in `dict/manifest.json` for auditability.

## License compatibility

Both the legacy corpus and the rewritten code are distributed under Apache License 2.0 (see `LICENSE`). If you redistribute modified dictionaries, keep the license notice and document your changes.

## Residual notes

- The dictionary contains personal names collected from historical lists; inclusion is for segmentation accuracy only and does not imply anything about any real person.
- This notice is provided for transparency and is not legal advice.
