# zChinese demos

This directory contains 8 Lazarus/FPC demo projects, shared demo units and JPG screenshots. All screenshots and one-line purpose notes are embedded in the "Demo list and screenshots" section of [README_en.md](../README_en.md); this page does not repeat the images.

## Layout

- `Common/ZChineseDemo.Kit.pas` — shared demo helpers for screenshots, folder selection and UTF-8 text saving.
- `Common/ZCDemo.HostForm.pas/.lfm` — shared form host designed and maintained in the Lazarus IDE Form Designer; all 8 demos share this `.lfm` layout.
- `Common/ZCDemo.Shared.pas` — shared helpers for dictionary discovery, default options, wrapped token formatting, relative paths and `TZChineseEngine` creation.
- `_001_ZC_SegmentDesk/` — 001 Segment Desk.
- `_002_ZC_NameSpotter/` — 002 Name Spotter.
- `_003_ZC_ContactParser/` — 003 Contact Parser.
- `_004_ZC_BatchSegment/` — 004 Batch Segment.
- `_005_ZC_KeywordFinder/` — 005 Keyword Finder.
- `_006_ZC_NewWordFinder/` — 006 New-Word Finder.
- `_007_ZC_LexiconInspect/` — 007 Lexicon Inspect.
- `_008_ZC_ModeCompare/` — 008 Mode Compare.
- `screenshots/` — 8 quality-50 JPG runtime screenshots.
- `pmmake.pms` — PascalMake discovery and build configuration.

## Build

Build a single demo with the Lazarus command line:

```powershell
lazbuild demos/_001_ZC_SegmentDesk/_001_ZC_SegmentDesk.lpi
```

All demo windows follow the "designer plus code" workflow of the Lazarus IDE Form Designer: controls and layout live in `Common/ZCDemo.HostForm.lfm`; each demo's `*Form.pas` only binds captions, visibility, events and business logic and never creates LCL controls; every `.lpi` declares the host unit with `HasResources` and `ResourceBaseClass`.

Demo programs look for the dictionary via `--dict=<folder>`, the `ZCHINESE_DICT` environment variable, and a `dict/` folder near the executable. Passing `--shot=<png path>` saves a window capture and exits without manual interaction, which is convenient for batch verification.

No Delphi demo projects are shipped in this release. The core library keeps a Delphi-compatible source style, but Delphi compilation is untested. Shared demo units use LCL forms and screenshot APIs and target Lazarus/FPC only.
