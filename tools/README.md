# 词库构建工具

`build_dict.py` 用于从旧版 zChinese 1.x 的词库归档与通用词频表生成新版 `dict/` 文件。仓库只附带整理后的词库产物（`dict/`）与构建脚本，不附带旧版 7z 归档与原始词频表；如需重跑，请准备自己的 `legacy_dict/` 目录与词频文件。

## 输入

- `legacy_dict/BIG-KEY/小型键值词库650万.txt` — 旧版键值词库，每行 `词=分类,...`。
- `legacy_dict/BIG-TEXT/中文人名.txt`、`古代人名.txt`、`日译人名.txt`、`英译人名.txt` — 旧版姓名分类文本，每行一个姓名。
- `freq_all.txt` — 通用词频表，每行 `词<TAB>频次`。

## 输出

- `dict/lexicon.tsv`、`dict/names_cn.txt`、`dict/names_ancient.txt`、`dict/names_ja.txt`、`dict/names_en.txt`、`dict/surnames_cn.txt` 与 `dict/manifest.json`。

## 用法

```powershell
python tools/build_dict.py --legacy-dict legacy_dict --freq freq_all.txt --out dict
```

脚本只使用 Python 标准库，所有输出为 UTF-8 文本与 CRLF 换行；`manifest.json` 记录每个文件的字节数、行数与 SHA-256。
