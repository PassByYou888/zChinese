# zChinese 可用大模型（ModelScope PassByYou888）

> 仓库：https://github.com/PassByYou888/zChinese ｜ 更新：2026-12-25 ｜ 适用模型：1 个
>
> 本文件由 Z 系通用大模型库存档同一数据源（zmodels.json）生成。网站存档：https://zpascal.net/models.html ｜ ModelScope 总档案：https://www.modelscope.cn/datasets/PassByYou888/z-model-library-archive

## 怎么用这份清单

- 本项目需要的大模型全部由 PassByYou888 托管在 ModelScope；下面逐个写明「在本项目中的作用」「原始发源地（上游）」「许可」与「下载命令」。
- 每个模型仓根目录的 ARCHIVE.md 是同一份单模型存档；总档案数据集为 PassByYou888/z-model-library-archive。
- 模型是可选后端 / 候选能力，本项目代码不强制绑定某一个模型；默认与候选口径见各条作用说明。

## 模型快速索引

- `bge-large-zh-v1.5-gguf` — 文本向量（952.5 MiB）

## 模型清单与在本项目中的作用

### 1. BGE Large ZH v1.5 GGUF（中文专用文本向量）

- ModelScope 仓库：[PassByYou888/bge-large-zh-v1.5-gguf](https://www.modelscope.cn/models/PassByYou888/bge-large-zh-v1.5-gguf)
- 在本项目的作用：中文语义相似度、去重、聚类工具向量后端
- 模型作用（通用）：中文专用 1024 维文本向量模型（约 0.33B 参数，512 token 上下文）：f16（621 MiB）+ q8_0（332 MiB）；中文短查询、标题、知识条目语义匹配效果稳定，CPU 可跑。
- 任务类型 / 批次：文本向量（Text Embedding） · 第 2 批 · 2 个文件 · 952.5 MiB
- 原始发源地（上游）：BAAI/bge-large-zh-v1.5（GGUF 转换：Embedding-GGUF/bge-large-zh-v1.5） — https://www.modelscope.cn/models/Embedding-GGUF/bge-large-zh-v1.5
- 许可：MIT（可商用）
- 下载：`modelscope download --model PassByYou888/bge-large-zh-v1.5-gguf --local_dir ./models/bge-large-zh-v1.5-gguf`
- 单模型存档：https://www.modelscope.cn/models/PassByYou888/bge-large-zh-v1.5-gguf ｜ 模型仓 ARCHIVE.md ｜ 总档案 models/bge-large-zh-v1.5-gguf.md

## 相关链接

- 网站存档（可搜索、按任务与项目筛选）：https://zpascal.net/models.html
- ModelScope 总档案（数据集）：https://www.modelscope.cn/datasets/PassByYou888/z-model-library-archive
- ModelScope 组织主页：https://www.modelscope.cn/organization/PassByYou888
