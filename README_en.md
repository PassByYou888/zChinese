# zChinese 2.0

> **Z-series open-source navigation**: this project is part of the Z-series open-source ecosystem. Project entry [zpascal.net/capability/zchinese.html](https://zpascal.net/capability/zchinese.html) · Capability and download overview [zpascal.net](https://zpascal.net/) · Desktop workbench [Z-Studio](https://zpascal.net/zstudio.html) · GitHub [@PassByYou888](https://github.com/PassByYou888) · Feedback [Issues](https://github.com/PassByYou888/zChinese/issues)

> Chinese version: [README.md](README.md) | English version: [README_en.md](README_en.md)

**A single-purpose pure Pascal Chinese word segmenter with personal-name recognition: split Chinese text with a lexicon and tag modern Chinese, ancient Chinese, Japanese and transliterated Western names; Delphi-compatible source style, Apache-2.0 license.**

## What this repository is for

- Chinese word segmentation: dynamic-programming segmentation over a high-frequency general lexicon, with separate handling for numbers, Latin words, punctuation and whitespace.
- Personal-name recognition: built-in tables for modern Chinese names, ancient Chinese names, Japanese names and transliterated Western names.
- Surname heuristic fallback: when a name is absent from the lexicon, propose 2-3 character candidates by "surname + 1..2 Han characters" and mark them as heuristic.
- Fully external dictionary: plain UTF-8 text files under `dict/` can be replaced, trimmed or extended without any DLL, database or network service.
- Easy to embed: the core library is only 4 units and can be copied into an existing FPC or Delphi project.

### Typical use cases

- Chinese text preprocessing for search, indexing or counting.
- Name extraction from news, contact notes or order remarks.
- Batch text tools: batch segmentation, keyword context lookup, new-word candidate discovery and lexicon inspection.
- Offline desktop or server programs that cannot use network access or large model weights.

### What it deliberately does not do

This repository only does segmentation plus personal-name recognition. It is not a general NLP toolkit. It does not provide POS tagging, sentiment analysis, text classification, summarisation, embeddings, machine translation or LLM inference. Use the separate Z-NLP project for those capabilities; do not turn ZChinese into a multi-purpose NLP framework.

## Relation to Z-NLP (independent component note)

- **ZChinese**: a single-purpose segmenter whose job is "split Chinese into words and tag names"; the dictionary is static text loaded at runtime, with no model weights.
- **Z-NLP**: a broader natural-language-processing toolkit covering classification, sentiment, keywords, summarisation and other upper-layer tasks. It has no mandatory code dependency on this repository and can be used separately.
- If you only need segmentation or name recognition, copy `src/` and `dict/` from this repository and leave Z-NLP dependencies out.

## Algorithm, dictionary provenance and licensing notes

> This section is not legal advice. Consult a qualified lawyer for commercial use in your jurisdiction.

- **Segmentation algorithm**: text is split into runs by character class, then Han/Kana runs are segmented by dynamic programming. Candidate scores combine a length bonus and log frequency: longer words win, and frequency breaks ties of equal length. Unknown single characters receive a negative score.
- **Name recognition**: name tables are stored separately from the general lexicon. Modern Chinese, Japanese, Western transliterations and rarer ancient names keep their name tag; words that are both high-frequency ordinary words and ancient-name aliases (for example 普通) stay ordinary words to avoid false positives. The surname heuristic runs only when no lexical word covers the span and it would not swallow a known word or name.
- **Dictionary provenance**: the new dictionary was rebuilt from the name-category corpus of legacy zChinese 1.x and ordered/filtered with the author's local Chinese word-frequency table. Entry counts and hashes are recorded in `dict/manifest.json`; the build flow is documented in `tools/build_dict.py`.
- **License**: repository code and the reorganized dictionary are released under Apache License 2.0; see `LICENSE` at the repository root. Historical corpus notes are in `THIRD_PARTY_NOTICES.md`.
- **Names and marks**: zChinese and Z-NLP are author project names and do not imply certification or endorsement by any standards body or third-party product.
- **No warranty**: the repository is provided "as is", without express or implied warranty; validate segmentation and name results for your own use case.

## Repository layout and usage

- `src/` — core units: `ZChinese.Types.pas`, `ZChinese.Lexicon.pas`, `ZChinese.Segmenter.pas`, `ZChinese.pas`.
- `dict/` — text dictionaries: `lexicon.tsv` (general words and frequencies), `names_cn.txt`, `names_ancient.txt`, `names_ja.txt`, `names_en.txt`, `surnames_cn.txt`, `manifest.json`.
- `tests/` — FPC self-test program `test_zchinese.lpr`.
- `demos/` — 8 Lazarus/FPC demo projects, shared demo units and JPG screenshots.
- `docs/` — architecture, dictionary format and usage notes.
- `tools/` — dictionary build script and notes.

### Minimal example

```pascal
uses
  SysUtils, ZChinese, ZChinese.Types;

var
  E: TZChineseEngine;
  Opt: TZCOptions;
  Tokens: TZCTokenArray;
  I: Integer;
begin
  E := TZChineseEngine.Create;
  try
    if not E.LoadDictionary('dict') then
        Halt(1);
    Opt := ZCDefaultOptions;
    Tokens := E.Segment('张三丰在东京遇见田中太郎', Opt);
    for I := 0 to Length(Tokens) - 1 do
        WriteLn(string(Tokens[I].Text), ' -> ', string(ZCKindName(Tokens[I].Kind)));
  finally
    E.Free;
  end;
end.
```

### Build and self-test

```powershell
New-Item -ItemType Directory -Force tests/build | Out-Null
fpc -Mdelphi -Sh -Fu"src" -FU"tests/build" -o"tests/build/test_zchinese.exe" "tests/test_zchinese.lpr"
.\tests\build\test_zchinese.exe "dict"
```

### Building demos (Lazarus/FPC)

```powershell
lazbuild demos/_001_ZC_SegmentDesk/_001_ZC_SegmentDesk.lpi
```

Use the same pattern for the other demos by replacing the directory name. Demo programs look for `dict/` near the executable, accept `--dict=<folder>` to override it, and accept `--shot=<png path>` to save a window capture and exit. Demo windows share the Lazarus IDE Form Designer layout `demos/Common/ZCDemo.HostForm.lfm`; each demo only binds captions, events and business logic.

## Project status and limits

- Core library: 4 units, really compiled and self-tested with FPC 3.2.2; self-test reports `TOTAL_FAIL 0`, and loading plus segmenting is in the roughly 2-second range.
- Demos: 8 Lazarus/FPC projects all compiled and captured successfully; they share the Lazarus IDE Form Designer form `demos/Common/ZCDemo.HostForm.lfm`, and Delphi compatibility is source-style only, with no Delphi project shipped and no Delphi runtime test performed.
- Dictionary size: 445,686 general words; 1,203,134 Chinese names; 255,377 ancient names; 186,799 Japanese names; 479,635 Western transliterations; 488 surnames; 2,481,588 entries in total, maximum word length 14 characters.
- Capability limits: no sentiment, classification, summary, embeddings, relation extraction or syntax parsing; the surname heuristic may produce false positives for rare surnames or ambiguous words and should be reviewed in production.
- Platform limits: this release was only tested on Windows with FPC/Lazarus; Linux, macOS and Delphi are untested and need your own verification.

## License

Apache License 2.0. You may use, copy, modify, distribute and commercialize the project, keeping notices and the license text on redistribution. See [LICENSE](LICENSE) for the full terms and [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) for historical corpus notes.

## Project dependencies

- Build tools: FPC 3.2.2 or newer for the command-line self-test; Lazarus 2.x or newer for demos (verified with Lazarus 4.8 + FPC 3.2.2).
- Runtime: Object Pascal RTL only for the core library; LCL only for demo forms. No external DLL, database, GPU or network is needed at runtime.
- Dictionary dependency: ship `dict/` with your executable; `dict/manifest.json` can be used to verify file integrity.
- Related project: Z-NLP is an independent NLP toolkit with no mandatory code dependency on this repository; use them together or separately as needed.

## Technology systems

- Core: Object Pascal UTF-8 codec, open-addressing hash lexicon, dynamic-programming segmenter and surname heuristic.
- Dictionary: 6 UTF-8 text dictionary files plus 1 JSON manifest; loaded into memory at startup and queried through a hash table.
- Demos: 8 independent Lazarus/FPC desktop projects; they share the Lazarus IDE Form Designer form `demos/Common/ZCDemo.HostForm.lfm`, while each demo only writes bindings and business logic. Shared demo units handle dictionary discovery, control binding, events and screenshots.
- Tools: Python 3 dictionary build script that produces the new lexicons from the historical dictionary and frequency table.

## Code statistics

- Core source: 4 `.pas` units, about 1,232 lines.
- Self-test: 1 `.lpr` file, about 79 lines.
- Demo projects: 26 `.pas` / `.lpr` / `.lpi` files, about 3,549 lines including Lazarus project files.
- Dictionary: 7 files with 2,481,588 entries in total, about 31 MB of raw text.
- Documentation: Chinese and English READMEs, llms.txt, docs and demo notes.

## Hypothetical AI regeneration cost estimate

This is a hypothetical estimate only. It does not represent actual spending, and the code was not necessarily generated entirely by AI. At roughly 4,860 lines of Pascal across core and demos, one-shot generation would need about 70k-100k output tokens; including compile-fix iterations, UI polish, documentation and review, the total is about 0.5M-1.2M equivalent tokens. Depending on model and API pricing this is roughly a few to a few dozen CNY; human design, screenshot review and long-term maintenance cost more.

## Demo list and screenshots

All demos are Lazarus/FPC projects ordered by function. Every screenshot lives in `demos/screenshots/`, with a one-line purpose note above each image.

001 Segment Desk: enter text and inspect tokens, kinds and frequencies, with a name-recognition toggle.

![001 Segment Desk](demos/screenshots/001_segment_desk.jpg)

002 Name Spotter: extract and deduplicate Chinese, ancient, Japanese, Western and heuristic names from free text.

![002 Name Spotter](demos/screenshots/002_name_spotter.jpg)

003 Contact Parser: split messy delivery notes into name, phone and address.

![003 Contact Parser](demos/screenshots/003_contact_parser.jpg)

004 Batch Segment: process every `.txt` file in a folder, summarise words and names, and export TSV.

![004 Batch Segment](demos/screenshots/004_batch_segment.jpg)

005 Keyword Finder: locate keywords in a document and show hit counts with context windows.

![005 Keyword Finder](demos/screenshots/005_keyword_finder.jpg)

006 New-Word Finder: collect out-of-vocabulary Han runs after segmentation as new-word candidates.

![006 New-Word Finder](demos/screenshots/006_new_word_finder.jpg)

007 Lexicon Inspect: inspect dictionary size, category bits and frequencies, and test segmentation of a query.

![007 Lexicon Inspect](demos/screenshots/007_lexicon_inspect.jpg)

008 Mode Compare: compare pure lexicon, lexicon plus name dictionaries, and lexicon plus names plus surname heuristic on the same text.

![008 Mode Compare](demos/screenshots/008_mode_compare.jpg)

## About the author

Lao Zhang (QQ: 600585), GitHub: [PassByYou888](https://github.com/PassByYou888). Started from a love of pure Pascal Chinese tooling; Issues and PRs are welcome. Please compile and verify before adoption; the project is under maintenance after the 2.0 rewrite.

<!-- ZMODELS:START -->
## Available Models (ModelScope PassByYou888)

The local models used by this project are hosted by [PassByYou888](https://www.modelscope.cn/organization/PassByYou888) on ModelScope (1 applicable models). See [MODELS.md](MODELS.md) for each model's role in this project, upstream origin, license and download command. Web archive: [zpascal.net/models.html](https://zpascal.net/models.html).

Applicable models: `bge-large-zh-v1.5-gguf`
<!-- ZMODELS:END -->
