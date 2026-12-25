# zChinese 2.0

> **Z 系开源项目导航**：本项目属于 Z 系开源生态。项目入口 [zpascal.net/capability/zchinese.html](https://zpascal.net/capability/zchinese.html) · 能力与下载总览 [zpascal.net](https://zpascal.net/) · 桌面工作台 [Z-Studio](https://zpascal.net/zstudio.html) · 开源主页 [GitHub @PassByYou888](https://github.com/PassByYou888) · 问题反馈 [Issues](https://github.com/PassByYou888/zChinese/issues)


> 中文版：[README.md](README.md) | English version: [README_en.md](README_en.md)

**一个单功能的纯 Pascal 中文分词与姓名识别库：按词库切分中文文本，并标出中文名、古代人名、日文名与外文译名；兼容 FPC 与 Delphi 源码写法，Apache-2.0 许可证。**

## 这个仓库有什么用

- 纯中文分词：基于高频通用词库做动态规划切分，处理普通词语、数字、拉丁词、标点和空白。
- 姓名识别：内置中文名、古代人名、日文名、外文译名四类姓名表，分词时直接输出姓名标签。
- 姓氏启发式补全：遇到词库未收录的人名时，按“姓氏 + 1～2 个汉字”给出候选，并标注为启发式结果。
- 词库可完全外置：`dict/` 目录下的文本词库可直接替换、裁剪或扩充，不依赖任何 DLL、数据库或网络服务。
- 可与宿主程序一起编译：核心源码只有 4 个单元，复制到现有 FPC / Delphi 工程即可使用。

### 适用场景

- 中文文本预处理：把连续中文切成便于检索、统计或索引的词串。
- 姓名抽取：从新闻、通讯录、订单备注等文本中抽取并区分姓名类别。
- 批量文本工具：批量分词、关键词上下文定位、新词候选发现、词库体检。
- 嵌入式离线环境：不能联网、不能带大模型权重的桌面或服务端程序。

### 它不做什么

本仓库刻意只做“分词 + 姓名识别”，不是自然语言处理全家桶。它不提供词性标注、情感分析、文本分类、摘要、向量化、机器翻译或大模型推理。需要这些能力请使用独立的 Z-NLP 项目，不要把 ZChinese 扩展成多能力 NLP 框架。

## 与 Z-NLP 的区别（独立组件说明）

- **ZChinese**：单一功能分词库，核心问题是“把中文切成词，并标出姓名”。词库是静态文本词典，运行时不加载模型权重。
- **Z-NLP**：自然语言处理工具集合，覆盖分词之外的分类、情感、关键词、摘要等上层能力；它与本仓库没有强制代码依赖，可以单独使用。
- 如果只需要分词或姓名识别，直接复制本仓库的 `src/` 与 `dict/` 即可；不要把 Z-NLP 的额外依赖带进来。

## 算法、词典来源与许可说明

> 本节不是法律意见。商业使用请结合所在法域咨询专业律师。

- **分词算法**：先按字符类别把文本拆成连续片段，再对汉字/假名片段做动态规划。候选词的得分由“词长奖励 + 词频对数”组成，长词优先、同长度时高频词优先；单字未登录给予负分。
- **姓名识别**：姓名表与通用词表分开存放。现代中文名、日文名、外文译名以及不太常见的古代人名优先保留姓名标签；同时是高频普通词和古代人名别名的词条（例如“普通”）仍按普通词输出，避免误报。姓氏启发式只在没有词典词覆盖、且不会吞掉已知词语或姓名时启用。
- **词库来源**：新版词库由旧版 zChinese 1.x 的姓名分类语料整理而来，并用作者本地中文通用词频表做筛选与排序。词条数量与哈希记录在 `dict/manifest.json` 中，生成流程见 `tools/build_dict.py`。
- **许可**：本仓库代码与整理后的词库采用 Apache License 2.0，详见根目录 `LICENSE`；第三方与历史语料来源说明见 `THIRD_PARTY_NOTICES.md`。
- **名称与标识**：zChinese、Z-NLP 为作者项目名称，不代表任何标准组织或第三方产品的认证或背书。
- **无担保**：本仓库按“现状”提供，不附带明示或暗示担保；分词与姓名识别结果需要使用者结合业务场景自行验证。

## 仓库结构与使用

- `src/` — 核心源码：`ZChinese.Types.pas`、`ZChinese.Lexicon.pas`、`ZChinese.Segmenter.pas`、`ZChinese.pas`。
- `dict/` — 文本词库：`lexicon.tsv`（通用词与词频）、`names_cn.txt`、`names_ancient.txt`、`names_ja.txt`、`names_en.txt`、`surnames_cn.txt`、`manifest.json`。
- `tests/` — FPC 自测程序 `test_zchinese.lpr`。
- `demos/` — 8 个 Lazarus/FPC 演示工程、公共演示单元与 JPG 截图。
- `docs/` — 架构、词库格式与使用说明。
- `tools/` — 词库生成脚本与说明。

### 最小示例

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

### 构建与自测

```powershell
New-Item -ItemType Directory -Force tests/build | Out-Null
fpc -Mdelphi -Sh -Fu"src" -FU"tests/build" -o"tests/build/test_zchinese.exe" "tests/test_zchinese.lpr"
.\tests\build\test_zchinese.exe "dict"
```

### 编译演示工程（Lazarus/FPC）

```powershell
lazbuild demos/_001_ZC_SegmentDesk/_001_ZC_SegmentDesk.lpi
```

其余演示按同样方式替换目录名即可；演示程序启动时自动在自身目录附近查找 `dict/`，也可以用 `--dict=<词库目录>` 指定，或用 `--shot=<png路径>` 生成窗口截图后退出。演示界面统一使用 Lazarus IDE Form Designer 设计的共享窗体 `demos/Common/ZCDemo.HostForm.lfm`，各演示只做数据绑定与事件处理。

## 项目状态与边界

- 核心库：4 个单元，已在 FPC 3.2.2 上完成真实编译与自测，自测结果 `TOTAL_FAIL 0`，核心词库加载与分词约 2 秒量级。
- 演示工程：8 个 Lazarus/FPC 工程全部真实编译通过并已运行截图；共用由 Lazarus IDE Form Designer 维护的 `demos/Common/ZCDemo.HostForm.lfm` 窗体，各演示只写绑定与业务；Delphi 只做源码级兼容写法，未附带 Delphi 工程，未在 Delphi 下实测。
- 词库规模：通用词 445,686 条；中文名 1,203,134 条；古代人名 255,377 条；日文名 186,799 条；外文译名 479,635 条；姓氏 488 条；总词条 2,481,588 条，最大词长 14 个字符。
- 能力边界：不包含情感、分类、摘要、向量化、实体关系、语法解析等 NLP 能力；姓名启发式对极生僻姓氏或歧义词可能产生误报，应按业务场景复核。
- 平台边界：本版本只在 Windows 下的 FPC / Lazarus 实测；Linux、macOS 与 Delphi 未实测，需自行编译验证。

## 许可证

本项目采用 Apache License 2.0，允许使用、复制、修改、分发与商业使用，再分发时保留声明与许可文本。完整条款见 [LICENSE](LICENSE)，第三方与历史语料说明见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。

## 项目依赖关系

- 构建依赖：FPC 3.2.2 或更高版本（命令行自测）；Lazarus 2.x 或更高版本（演示工程，已验证 Lazarus 4.8 + FPC 3.2.2）。
- 运行依赖：只用 Object Pascal 标准 RTL / LCL（仅演示界面使用 LCL）；核心库运行时不需要外部 DLL、数据库、GPU 或网络。
- 词库依赖：`dict/` 目录必须与程序一起分发；`dict/manifest.json` 可用来核对文件完整性。
- 相关项目：Z-NLP 是独立的自然语言处理工具集合，与本仓库没有强制代码依赖；二者可按需同时使用，也可以完全分开部署。

## 技术体系构成

- 核心层：Object Pascal 编写的 UTF-8 编解码、哈希词库、动态规划分词器与姓名启发式模块。
- 词库层：6 个 UTF-8 文本词典文件与 1 个 JSON 清单；启动时整体载入内存，查询走开放寻址哈希表。
- 演示层：Lazarus/FPC 桌面演示程序，共 8 个独立工程；共享设计器窗体 `demos/Common/ZCDemo.HostForm.lfm` 提供统一布局，公共演示单元封装词库定位、控件绑定、事件与截图输出。
- 工具层：Python 3 词库构建脚本，用于从历史词库与词频表生成可复核的新版词典。

## 代码量统计

- 核心源码：4 个 `.pas` 单元，约 1,232 行。
- 自测程序：1 个 `.lpr` 文件，约 79 行。
- 演示工程：26 个 `.pas` / `.lpr` / `.lpi` 文件，约 3,549 行（含 Lazarus 工程文件）。
- 词库文件：7 个文件，共约 2,481,588 条词条，原始文本约 31 MB。
- 文档：中文与英文 README、llms.txt、docs 与 demos 说明若干。

## AI 重生成成本假设估算

以下为假设性估算，不代表实际发生费用，也不代表代码全部由 AI 生成。按核心源码与演示源码合计约 4,860 行 Pascal 计算，单次生成约需 7 万～10 万输出 token；考虑编译报错返工、界面微调、文档与校对，整体约需 50 万～120 万等效 token。按不同模型与接口单价折算，大致在数元到数十元人民币量级；若包含人工设计、截图检查与长期维护，实际投入会更高。

## Demo 列表与运行截图

以下演示均为 Lazarus/FPC 工程，按功能顺序排列；全部截图位于 `demos/screenshots/`，每张图上方一行说明用途。

001 分词工作台：输入文本并查看分词结果、逐词类别与词频明细，支持开关姓名识别。

![001 分词工作台](demos/screenshots/001_segment_desk.jpg)

002 姓名识别台：从任意文本中抽取中文名、古代人名、日文名、外文译名与姓氏启发式姓名，并去重汇总。

![002 姓名识别台](demos/screenshots/002_name_spotter.jpg)

003 联系人信息拆分：从杂乱的收货信息中拆出姓名、电话与地址。

![003 联系人信息拆分](demos/screenshots/003_contact_parser.jpg)

004 批量文本分词：处理文件夹内多个 `.txt` 文本，汇总词数与姓名数并导出 TSV。

![004 批量文本分词](demos/screenshots/004_batch_segment.jpg)

005 文档关键词定位：按关键词检索文本并输出命中次数与上下文窗口。

![005 文档关键词定位](demos/screenshots/005_keyword_finder.jpg)

006 新词候选发现：统计分词后的未登录汉字串，帮助发现词库外的新词候选。

![006 新词候选发现](demos/screenshots/006_new_word_finder.jpg)

007 词库体检与查询：查看词库加载规模、类别位、词频，并验证单条文本的分词结果。

![007 词库体检与查询](demos/screenshots/007_lexicon_inspect.jpg)

008 分词模式对比：对比纯词典、词典加姓名词典、词典加姓名词典加姓氏启发式三种模式的切分差异。

![008 分词模式对比](demos/screenshots/008_mode_compare.jpg)

## 授权与法律风险自评清单

> 本清单为工程自评，不构成法律意见，也不构成权利无瑕疵担保；使用或分发前请阅读根 `LICENSE`、`THIRD_PARTY_NOTICES.md` 与 `LICENSES/`。

- **根许可**：Apache-2.0（见根目录 `LICENSE`）；第三方组件保留其原许可。
- **源码再分发**：保留根 `LICENSE`、版权声明、源文件头归属与第三方许可提示；修改第三方文件须保留原声明并注明修改。
- **二进制与模型分发**：随包附带本仓库的许可与第三方声明；若 Release 附件包含第三方库/模型，按上游要求附带其许可全文与归属。
- **商业/闭源分发**：核对根许可与全部第三方许可的署名、源代码提供、专利及再分发义务。
- **专利与标准**：如涉及编解码、算法、模型或行业标准，仓库许可不授予专利许可，商业分发前自行做 FTO/专利评估。
- **无担保**：软件按“现状”提供，不附带适销性、特定用途适用性或不侵权担保，使用风险自担。
- **结论**：如不能接受上述任一残余风险，请先替换相关组件、取得授权或停止使用/分发。

## 关于作者

老张（QQ: 600585），GitHub：[PassByYou888](https://github.com/PassByYou888)。始于对纯 Pascal 中文工具的热爱，欢迎 Issue 与 PR；采用前请自行编译验证，项目当前处于 2.0 重构后的持续维护状态。

<!-- ZMODELS:START -->
## 可用大模型（ModelScope PassByYou888）

本项目的本地大模型由 [PassByYou888](https://www.modelscope.cn/organization/PassByYou888) 托管在 ModelScope，共 1 个适用模型；每个模型在本项目中的作用、原始发源地（上游）、许可与下载命令见 [MODELS.md](MODELS.md)，网站存档见 [zpascal.net/models.html](https://zpascal.net/models.html)。

适用模型：`bge-large-zh-v1.5-gguf`
<!-- ZMODELS:END -->
