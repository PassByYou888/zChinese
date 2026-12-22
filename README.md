# zChinese是什么

> **开发理念：以人类为中心，借助 AI 的力量。** 老张的所有项目都坚持这一原则：离开 AI 之后，人类仍然可以胜任并接手现有的开发。例如，你现在使用一个仓库的代码继续开发，可以完全脱离 AI，依靠源码、文档和常规工程流程独立完成；AI 只是加速开发的力量，不是接手项目的门槛。

中文自然语言支持的开源项目，基于Pascal语言做中文向量化处理的开发包，100%兼容FPC的AnsiChar/UnicodeString机制，100%兼容delphi的Unicode机制

zChinese遵循Apache2.0开源协议

# zChinese的特点
- 中文快速分词（三种快速分词：键值数据库分词，文本数据库分词，词性数据库分词）
- 中文词性分析（词性数据库）
- 中文词汇分类（键值数据库）
- 意志力分析（词性数据库）
- 中文量化分析（词性数据库）
- 中文情感正负向分析（词性数据库）
- 中文回馈正负向分析（词性数据库）
- 繁体支持（GBK数据库）
- 简体支持（GBK数据库）
- 香港体支持（GBK数据库）
- 乱码分析（GBK数据库）
- 外置大规模词典数据库支持（外置词典数据库管理系统）
- 内置小词典数据库

---

## 开发平台支持

- Delphi及IDE要求：Delphi Rad studio XE10.3.1 or Last
- FPC编译器支持:FPC3.0.4 or last,可参看本项目随附的[IOT入手指南](https://github.com/PassByYou888/ZServer4D/blob/master/Documents/%E5%85%A5%E6%89%8BIOT%E7%9A%84%E5%AE%8C%E5%85%A8%E6%94%BB%E7%95%A5.pdf)将FPC升级至github最新的版本
- CodeTyphon 6.0 or last（尽量使用Online更新到最新的Cross工具链+相关库）

---

## CPU架构支持，test with Delphi 10.3 upate 1 and FPC 3.0.4

- MIPS(fpc-little endian), soft float, test pass on QEMU 
- intel X86(fpc-x86), soft float
- x86 (Delphi + FPC), hard float
- intel X64(fpc-x86_64), soft float
- x86-64 (Delphi + FPC), hard float
- ARM(fpc-arm32-eabi,soft float):ARMV3,ARMV4,ARMV4T,ARMV5,ARMV5T,ARMV5TE,ARMV5TEJ
- ARM(fpc-arm32-eabi,hard float):ARMV6,ARMV6K,ARMV6T2,ARMV6Z,ARMV6M,ARMV7,ARMV7A,ARMV7R,ARMV7M,ARMV7EM
- ARM(fpc-arm64-eabi,hard float):ARMV8，aarch64


**特别提醒**

- 基于zChinese的所有文本数据库均为UTF8 no bom编码，zChiense也能支持非UTF8编码，比如windows默认的中文ucs2和ascii
- 基于FPC编译器使用zChinese时因为FPC的RT库默认为ansi字符处理机制，需要使用TUPascalString来处理Unicode的中文字符串
- 已在zChinese内部做了FPC支持：fpc使用zChinese的原理是传递字符到zChinese函数时强制转换成UnicodeString字符串，待处理完成后，再转换成FPC的内核字符串处理机制
- fpc在保存和读取基于zChinese的文本数据库时，均能支持UTF8
- 因为delphi和fpc内核的字符串链表到百万级数量以后问题很多，zChinese内置了一套大字符串链表系统
- delphi平台可以在手机以最小开销载入和使用
- delphi平台请选用XE10以上版本，无需做Unicode支持

# 数据下载

词库，词典，机器人，分类词汇等相关数据需要额外下载

https://github.com/PassByYou888/zChinese/releases

# 使用演示
```delphi

// 在程序启动时，如OnShow or OnCreate里面，使用LoadAndMergeDict读取外部词库
// 假如目录不存在，zChinese会自动创建词库目录
// 假如你有一定数量的词库，那么，将需要使用的词库以对应格式copy到词库路径即会生效
// LoadAndMergeDict在GBKMediaCenter.pas库中

LoadAndMergeDict(词库路径);

// 接下来，使用下列罗列的API即可
```

# API
```delphi
  // 键值词典分词，返回分词字符串，支持库：GBKBig.pas
  DoStatus('键值词典分词：' + BigKeyWord('中文自然语言支持的开源项目，它是中文化处理的地基库', True));

  // 文本词典分词，返回分词字符串，支持库：GBKBig.pas
  DoStatus('文本词典分词：' + BigWord('中文自然语言支持的开源项目，它是中文化处理的地基库', True));

  // 词性分词，返回分词字符串，支持库：GBKVec.pas
  DoStatus('词性分词：' + WordPart('中文自然语言支持的开源项目，它是中文化处理的地基库'));

  // 词性分词+分析，返回字符串，支持库：GBKVec.pas
  DoStatus('词性分词+分析：' + WordPartN('中文自然语言支持的开源项目，它是中文化处理的地基库'));

  // 意志力分析，返回数值，支持库：GBKVec.pas
  DoStatus('意志力分析：%d', [WillVec('中文自然语言支持的开源项目，感觉它是中文化处理的地基库')]);

  // 中文量化分析，返回数值，支持库：GBKVec.pas
  DoStatus('中文量化分析：%d', [WordVec('中文自然语言支持的开源项目，有一点要说明，它是中文化处理的地基库')]);

  // 情感正负面分析，返回数值，支持库：GBKVec.pas
  DoStatus('情感负面分析：%d', [BadEmotion('中文自然语言支持的开源项目，它是中文化处理的地基库，可是我现在心情不太好，让我冷静一下再说')]);
  DoStatus('情感正面分析：%d', [GoodEmotion('中文自然语言支持的开源项目，它是中文化处理的地基库')]);

  // 回馈正负面分析，返回数值，支持库：GBKVec.pas
  DoStatus('回馈负面分析:%d', [BadRep('中文自然语言支持的开源项目，它是中文化处理的地基库，我心情不好，什么都感觉很差')]);
  DoStatus('回馈正面分析:%d', [GoodRep('中文自然语言支持的开源项目，它是中文化处理的地基库')]);

  // GBK中文字符串自动化修复，自动修正繁体编码为简体，自动修正全角符号为半角，支持库：GBK.pas
  DoStatus('GBK中文字符串自动化修复：' + GBKString('中文自然语言支持的开源项目，它是中文化处理的地基库'));

  // 自动逆向拼音编码，自动返回带音标的字符串结果，自动区分多音字，支持库：GBK.pas
  DoStatus('自动逆向拼音编码：' + PY('中文自然语言支持的开源项目，它是中文化处理的地基库', True));
  DoStatus('自动逆向拼音编码：' + PY('中文自然语言支持的开源项目，它是中文化处理的地基库', False));

  // 简体转繁体，非纯编码转换，会自动生成繁体词组，支持库：GBK.pas
  DoStatus('简体转繁体：' + S2T('中文自然语言支持的开源项目，它是中文化处理的地基库'));

  // 简体转香港繁体，非纯编码转换，会自动生成香港繁体词组，支持库：GBK.pas
  DoStatus('简体转香港繁体：' + S2HK('中文自然语言支持的开源项目，它是中文化处理的地基库'));

  // 简体转台湾繁体，非纯编码转换，会自动生成台湾繁体词组，支持库：GBK.pas
  DoStatus('简体转台湾繁体：' + S2TW('中文自然语言支持的开源项目，它是中文化处理的地基库'));

  // 繁体转简体，非纯编码转换，会自动分析词组，如：网际互联网->互联网，支持库：GBK.pas
  DoStatus('繁体转简体：' + T2S('中文自然语言支持的开源项目，它是中文化处理的地基库'));

```

---

## 更新日志

**2021-9-22**

- delphi 11支持
- lazarus可跨平台编译，linux不支持小碎片，切词非常慢，使用可挂接MM库 https://github.com/PassByYou888/jemalloc4p

**2020-3**

- 内置字典数据库不再存放于Code中,使用resource代替
- 内置字典提供了编辑支持方式
- 外置字典新增数据库支持
- 新增tools,已包含源码

**2019-4**

- 修复ListEngine中的IgnoreCase问题，感谢qq56571173
- 内核字符串支持平台编码的bytes
- 内核字符串支持平台编码的PChar,PAnaiChar

**2018-7-6**

- 全面支持Linux(fpc方向)
- 大幅修正底层库的命名规则
- 全面支持Linux桌面级的机器学习应用程序开发
- 对fpc编译器3.1.1全面支持
- 新增大小字节序支持
- 修复对32位fpc编译器不认for用Int64的问题
- 修复字符串在fpc编译器运行于linux发生异常的问题
- 分别新增Delphi和lazarus两个平台的Demo，可以运行于所有操作系统


**2018-4-22**
- 更新内置中文小字典





----------

- create by.qq600585
- 2018-4

---

## 项目依赖关系

- 构建与运行所需的工具链、第三方组件与模型等依赖见上文对应章节。
- 相关仓库与项目：[ZServer4D](https://github.com/PassByYou888/ZServer4D)、[jemalloc4p](https://github.com/PassByYou888/jemalloc4p)。

---

## 技术体系构成

按项目源码文件归类：

- NLP 与中文体系（S11）
- 基础库体系（S01）

---

## 代码量统计

- 代码行（非空、非注释）：107,039 行
- 物理行：127,743 行
- 代码文件：88 个
- 语言构成：Pascal 106,582 行（99.6%）；ASM 415 行（0.4%）；Shell/Bat/PS 42 行（0.0%）
- 统计口径：代码行为非空且非注释行，不统计二进制、窗体与工程描述文件。

---

## AI 重生成成本假设估算

> 说明：本仓库代码不一定是全部由 AI 生成，很多可能由人工编写；以下仅为“如果本项目全部代码由 AI 从零重新生成”的假设性估算，不代表实际发生费用。价格按 2026 年 12 月 API 标价（1 美元 ≈ 7.1 元人民币）；假设白天工作（不使用 DeepSeek 夜间空闲折扣），按统计学估算，平均每个项目会失败 3 次以上；这里按 3 次失败保守计算（1 次成功 + 3 次失败重试，共 4 次尝试），每轮尝试按源码 token 的输入 5 倍、输出 2 倍计算，不含缓存与 Batch 折扣。
>
> 所有项目都不是凭空造出来的，而是在反反复复的失败、跌倒与重试中不断尝试做出来的，这也是 AI 智能体开发项目的常态。在智能体与 AI 时代普及之前，作者经常推翻自己的设计与架构；每一次推翻都是一次进步，每一次推翻也都是从头再来。大家可以从 ZServer4D，以及从 ZNet 到 ZNetV2 等项目的演进中看到这种蛛丝马迹。

- 源码规模：约 1,161,222 tokens（按 3.34 字符/token 抽样换算）
- 假设 token 消耗：输入约 23,224,440 tokens、输出约 9,289,776 tokens
- DeepSeek（deepseek-v4-pro 白天价）：约 ¥460（$64.77）
- Claude（Claude Sonnet 5.5/5.6）：约 ¥989（$139）
- GPT（GPT-6.2 Sol）：约 ¥989（$139）

---

## 关于作者

**老张（QQ: 600585）** — 独立开发者（PassByYou888），长期维护 Z 系开源项目。项目与反馈：<https://github.com/PassByYou888>。
