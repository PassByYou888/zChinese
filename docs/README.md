# zChinese 文档

本目录保存 zChinese 2.0 的架构、词库格式与验证说明。项目总览、构建命令与全部演示截图见仓库根目录的 [README.md](../README.md)。

## 架构概览

```mermaid
flowchart LR
  Text[UTF-8 文本] --> Types[ZChinese.Types<br/>字符分类与编解码]
  Types --> Segmenter[ZChinese.Segmenter<br/>动态规划分词]
  Dict[dict 文本词库] --> Lexicon[ZChinese.Lexicon<br/>哈希词库]
  Lexicon --> Segmenter
  Segmenter --> Engine[ZChinese<br/>TZChineseEngine 门面]
  Engine --> Tokens[词元数组 / 分词串 / 姓名列表]
```

## 角色分工

- `ZChinese.Types.pas`：定义 `TZCString`、`TZCTokenKind`、`TZCToken`、`TZCOptions`，提供 UTF-8 解码、编码、字符计数与分类函数。
- `ZChinese.Lexicon.pas`：把 `dict/` 中的文本词库加载到内存，使用词池加开放寻址哈希做查询；维护类别位与姓氏表。
- `ZChinese.Segmenter.pas`：按字符类别切分文本片段；对汉字/假名片段做动态规划；处理姓名词典与姓氏启发式；输出词元数组及文本、空格、标签、TSV 格式化结果。
- `ZChinese.pas`：对外的 `TZChineseEngine` 门面，对外提供 `LoadDictionary`、`Segment`、`SegmentWords`、`ExtractNames`、`Lexicon` 与 `Segmenter`。

## 词库格式

- `dict/lexicon.tsv`：每行“词语 + Tab + 频次”，UTF-8 无 BOM；按频次降序、同频次按词语排序。词频只影响同长度候选的排序，不改变最长匹配优先的基本策略。
- `dict/names_cn.txt`：现代中文名，每行一个，长度至少 2 个字符。
- `dict/names_ancient.txt`：古代人名，每行一个。
- `dict/names_ja.txt`：日文名，每行一个。
- `dict/names_en.txt`：外文译名，每行一个。
- `dict/surnames_cn.txt`：单姓与复姓，每行一个，用于姓氏启发式。
- `dict/manifest.json`：记录每个词库文件的字节数、行数、SHA-256 以及总词条规模，便于发布与分发时校验。

## 分词与评分要点

- 文本先按空白、数字、拉丁字母、标点与汉字/假名切成连续片段。
- 汉字/假名片段用动态规划求总得分最高的切分；候选词得分以长度奖励为主，叠加词频的对数奖励。
- 姓名表与通用词表分开储存；通用词频很高且只是古代人名别名的词（例如“普通”）按普通词处理，现代姓名与常见历史人物仍保留姓名标签。
- 姓氏启发式提出 2～3 字姓名候选，但会跳过已有词语覆盖的位置、会吞掉后续已知姓名或已知词的位置，以及会跨过常见普通词起始的位置，降低误报。
- 词库外的单字给负分，避免把未知文本硬拆成单字；姓名识别与启发式可以通过 `TZCOptions` 独立开关。

## 演示与截图

8 个 Lazarus/FPC 演示的用途说明、构建方式与 JPG 截图统一放在根目录 [README.md](../README.md) 的“Demo 列表与运行截图”章节和 [demos/README.md](../demos/README.md) 中；本页不重复嵌图。演示界面统一使用 Lazarus IDE Form Designer 设计的共享窗体 `demos/Common/ZCDemo.HostForm.lfm`，各演示单元只负责控件绑定与业务逻辑。
