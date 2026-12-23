# zChinese documentation

This directory contains architecture, dictionary format and verification notes for zChinese 2.0. For the project overview, build commands and all demo screenshots, see [README_en.md](../README_en.md) at the repository root.

## Architecture overview

```mermaid
flowchart LR
  Text[UTF-8 text] --> Types[ZChinese.Types<br/>classification and codec]
  Types --> Segmenter[ZChinese.Segmenter<br/>dynamic-programming segmentation]
  Dict[dict text files] --> Lexicon[ZChinese.Lexicon<br/>hash lexicon]
  Lexicon --> Segmenter
  Segmenter --> Engine[ZChinese<br/>TZChineseEngine facade]
  Engine --> Tokens[tokens / spaced text / names]
```

## Unit roles

- `ZChinese.Types.pas`: defines `TZCString`, `TZCTokenKind`, `TZCToken`, `TZCOptions`, plus UTF-8 decode, encode, character count and classification helpers.
- `ZChinese.Lexicon.pas`: loads text dictionaries from `dict/` into memory, using a word pool plus open-addressing hash; tracks category bits and surname data.
- `ZChinese.Segmenter.pas`: splits text into runs by character class; runs dynamic programming on Han/Kana runs; applies name dictionaries and surname heuristics; formats token arrays as text, spaced text, tagged text and TSV.
- `ZChinese.pas`: public `TZChineseEngine` facade exposing `LoadDictionary`, `Segment`, `SegmentWords`, `ExtractNames`, `Lexicon` and `Segmenter`.

## Dictionary format

- `dict/lexicon.tsv`: one entry per line as "word + Tab + frequency", UTF-8 without BOM, sorted by frequency descending then word. Frequency only breaks ties between equal-length candidates; longer lexical words still win.
- `dict/names_cn.txt`: modern Chinese names, one per line, at least 2 characters.
- `dict/names_ancient.txt`: ancient Chinese names, one per line.
- `dict/names_ja.txt`: Japanese names, one per line.
- `dict/names_en.txt`: transliterated Western names, one per line.
- `dict/surnames_cn.txt`: single and compound surnames, one per line, used by the surname heuristic.
- `dict/manifest.json`: bytes, line counts, SHA-256 and totals for every dictionary file, useful for release and distribution verification.

## Segmentation and scoring notes

- Text is first split into runs: whitespace, numbers, Latin letters, punctuation and Han/Kana.
- Han/Kana runs are segmented by dynamic programming over total score; candidate score is dominated by a length bonus plus a logarithmic frequency bonus.
- Name tables and the general lexicon are stored separately; words that are high-frequency ordinary words and only ancient-name aliases (for example 普通) stay ordinary words, while modern names and common historical figures keep their name tags.
- The surname heuristic proposes 2-3 character name candidates but skips positions already covered by a word, positions that would swallow a following known name or word, and positions that would swallow a common word starting at the second character.
- Unknown single characters receive a negative score so unknown text is not forced into single characters. Name recognition and heuristics can be toggled independently through `TZCOptions`.

## Demos and screenshots

Purpose notes, build instructions and JPG screenshots for the 8 Lazarus/FPC demos are kept in the "Demo list and screenshots" section of [README_en.md](../README_en.md) and in [demos/README_en.md](../demos/README_en.md). This page does not repeat the images. All demo windows use the shared Lazarus IDE Form Designer layout `demos/Common/ZCDemo.HostForm.lfm`; each demo unit only handles control binding and business logic.
