# Dictionary build tool

`build_dict.py` rebuilds the new `dict/` files from the legacy zChinese 1.x dictionary archive and a general word-frequency table. The repository ships the rebuilt dictionary artifacts under `dict/` and this script, but does not bundle the legacy 7z archive or the raw frequency table; provide your own `legacy_dict/` and frequency file when re-running.

## Inputs

- `legacy_dict/BIG-KEY/小型键值词库650万.txt` — legacy key-value lexicon, one `word=category,...` entry per line.
- `legacy_dict/BIG-TEXT/中文人名.txt`, `古代人名.txt`, `日译人名.txt`, `英译人名.txt` — legacy name lists, one name per line.
- `freq_all.txt` — general frequency table, one `word<TAB>frequency` entry per line.

## Outputs

- `dict/lexicon.tsv`, `dict/names_cn.txt`, `dict/names_ancient.txt`, `dict/names_ja.txt`, `dict/names_en.txt`, `dict/surnames_cn.txt` and `dict/manifest.json`.

## Usage

```powershell
python tools/build_dict.py --legacy-dict legacy_dict --freq freq_all.txt --out dict
```

The script uses only the Python standard library; all outputs are UTF-8 text with CRLF newlines, and `manifest.json` records bytes, line counts and SHA-256 for each file.
