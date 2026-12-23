# zChinese 演示工程

本目录包含 8 个 Lazarus/FPC 演示工程、公共演示单元与 JPG 截图。全部截图和逐张用途说明见根目录 [README.md](../README.md) 的“Demo 列表与运行截图”章节，本页不重复嵌图。

## 目录说明

- `Common/ZChineseDemo.Kit.pas` — 演示公共工具：窗体截图、文件选择、UTF-8 文本保存等。
- `Common/ZCDemo.HostForm.pas/.lfm` — 共享窗体宿主，由 Lazarus IDE 自带 Form Designer 设计并维护，8 个演示共用这一套 `.lfm` 布局。
- `Common/ZCDemo.Shared.pas` — 演示公共单元：词库定位、默认选项、换行格式化、相对路径与 `TZChineseEngine` 创建。
- `_001_ZC_SegmentDesk/` — 001 分词工作台。
- `_002_ZC_NameSpotter/` — 002 姓名识别台。
- `_003_ZC_ContactParser/` — 003 联系人信息拆分。
- `_004_ZC_BatchSegment/` — 004 批量文本分词。
- `_005_ZC_KeywordFinder/` — 005 文档关键词定位。
- `_006_ZC_NewWordFinder/` — 006 新词候选发现。
- `_007_ZC_LexiconInspect/` — 007 词库体检与查询。
- `_008_ZC_ModeCompare/` — 008 分词模式对比。
- `screenshots/` — 8 张质量 50 的 JPG 运行截图。
- `pmmake.pms` — PascalMake 发现与构建配置。

## 构建

直接用 Lazarus 命令行构建单个演示：

```powershell
lazbuild demos/_001_ZC_SegmentDesk/_001_ZC_SegmentDesk.lpi
```

本目录所有演示界面统一走 Lazarus IDE 自带 Form Designer 的“设计器 + 代码”生产工艺：窗体控件与布局全部放在 `Common/ZCDemo.HostForm.lfm`，各演示 `*Form.pas` 只绑定标题、文案、显隐、事件与业务逻辑，不创建任何 LCL 控件；每个 `.lpi` 都声明该宿主单元的 `HasResources` 与 `ResourceBaseClass`。

演示程序查找词库目录的顺序包括 `--dict=<目录>` 参数、环境变量 `ZCHINESE_DICT`，以及可执行文件附近的 `dict/` 目录。使用 `--shot=<png路径>` 可在无人工操作的情况下保存窗口截图并退出，便于批量验证。

本版本没有附带 Delphi 演示工程；核心库源码保持 Delphi 兼容写法，Delphi 侧未做编译实测。公共演示单元使用 LCL 窗体与截图 API，只用于 Lazarus/FPC 演示。
