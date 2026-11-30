# AGENTS.md — 疾读 (Zipp) · 速读训练

> 必须同时遵守上级总规范 [`../AGENTS.md`](../AGENTS.md) 与本文件。
> 完整设计规格见 [`docs/DESIGN.md`](./docs/DESIGN.md)，竞品深度调研与行业技术方案见 [`docs/COMPETITOR_RESEARCH.md`](./docs/COMPETITOR_RESEARCH.md)，高保真视觉与交互设计稿见 [`docs/design-mockup.html`](./docs/design-mockup.html)，开源许可与公版书核验清单见 [`docs/NOTICE.md`](./docs/NOTICE.md)。

## 1. 项目身份与红线

- **App 名称**：疾读（英文名：Zipp）
- **Bundle ID**：`com.hanwang.zipp`
- **Team ID**：`QY29J9ZMPU`
- **App Store 分类**：主分类 `Books`（副分类 `Productivity`）
- **平台与工具**：iOS 17.0+（`TARGETED_DEVICE_FAMILY: "1,2"`，iPhone + iPad）、Swift 6.0（严格并发）、XcodeGen（`project.yml`）
- **依赖 `EduCoreKit` 子库**：`EduStore`、`EduContent`
- **专属 Core Package**：`Packages/ZippCore`（纯 Swift + Apple `NaturalLanguage` + 系统 `zlib`；可在 macOS 直接 `swift test` 秒级跑通）
- **开源许可绝对红线**：
  - `DavideWiest/LetoReader` 为 **GPL-3.0** —— **严禁复制、翻译或参考其任何源码文件**，仅作 RSVP 交互概念了解；
  - 本工程所有 RSVP 调度器、ORP 对齐计算、分词引擎与 EPUB/TXT 解析器必须 100% 独立原生编写。

## 2. 目录结构约定

```text
zipp/
├── AGENTS.md
├── project.yml
├── docs/
│   ├── DESIGN.md
│   ├── COMPETITOR_RESEARCH.md
│   ├── design-mockup.html
│   └── NOTICE.md
├── Packages/
│   └── ZippCore/
│       ├── Package.swift
│       ├── Sources/ZippCore/
│       │   ├── Models/            # Book, Chapter, ComprehensionQuestion, ReadingSession, ReadingTheme
│       │   ├── Tokenizer/         # BilingualChunkTokenizer (NLTokenizer 中英混合自然意群切分)
│       │   ├── Engine/            # ORPCalculator, RSVPPacingEngine, RSVPPlaybackStateMachine
│       │   ├── Importer/          # TXTImporter, EPUBImporter, MinimalZipReader (zlib)
│       │   ├── Analytics/         # EffectiveWPMCalculator, SpeedComprehensionMetrics
│       │   └── Repository/        # BuiltinBookRepository, UserLibraryStore
│       └── Tests/ZippCoreTests/
├── Zipp/
│   ├── Sources/
│   │   ├── App/                   # ZippApp.swift, AppDependencies.swift
│   │   ├── DesignSystem/          # ZippTokens.swift (纯白/OLED纯黑/护眼暖灰 + ORP 红点)
│   │   ├── Features/
│   │   │   ├── Shelf/             # MinimalBookshelfView, BookRowCard, ImportDocumentPicker
│   │   │   ├── Reader/            # RSVPStageView, ORPFocusWordView, ReaderGestureOverlay
│   │   │   ├── Quiz/              # ChapterComprehensionView (每章 3 题即时检测)
│   │   │   ├── Stats/             # EffectiveWPMChartView (速度×理解率双曲线)
│   │   │   ├── Paywall/           # ZippPaywallView (月/年/买断三档)
│   │   │   └── Settings/          # ReaderPreferencesSheet, LicenseNoticeView
│   │   └── Store/                 # LibraryStore, RSVPPlayerStore (@Observable)
│   ├── Resources/
│   │   ├── Assets.xcassets
│   │   ├── PrivacyInfo.xcprivacy
│   │   ├── StoreKit/Zipp.storekit
│   │   └── Books/                 # books_manifest.json + 20 本精选公版书 JSON（含章末 3 题）
│   └── Localization/
│       ├── zh-Hans.lproj/Localizable.strings
│       └── en.lproj/Localizable.strings
└── scripts/
    └── validate_books_pack.py     # 公版书目录、章末 3 题与字数完整性校验脚本
```

## 3. 范围纪律

### v1 必须完成
- 20 本精选内置公版书（10 本英文 Project Gutenberg + 10 本中文公版经典/散文），每本含精选章节与**每章 3 道理解力检测题**。
- 基于 `NaturalLanguage`（`NLTokenizer(unit: .word)`）的中英文混合分词与意群合并引擎（中文自动合并为 2–4 字自然短语，彻底消除按单字闪现的割裂感）。
- 像素级 **ORP（Optimal Recognition Point）锚点锁定渲染**：居中红点与上下细线刻度固定在屏幕恒定 X 坐标，锚点字符（`#E11D48`）严格对齐基准线，杜绝眼球左右微跳。
- RSVP 动态节奏引擎：支持标点停顿系数（句号/问号/段落/逗号）、长词减速补偿、1–3 词 / 2–4 字分块可调、单句回退与即时变速手势。
- 本地 TXT（UTF-8 / GB18030 自动探测）与标准 EPUB（ZIP + `container.xml` + OPF `spine` + XHTML 正文抽取）导入。
- 有效速读曲线（`Effective WPM = WPM × Comprehension%`）双轴趋势报告。
- StoreKit 2 变现：月订阅 `com.hanwang.zipp.pro.monthly`（¥12/月）、年订阅 `com.hanwang.zipp.pro.yearly`（¥68/年）、买断 `com.hanwang.zipp.pro.lifetime`（¥98）；免费体验 3 本公版书 + 最高 350 WPM。

### 明确不做（严禁擅自添加）
- 不做社交动态、好友打卡或速读排行榜。
- 不做 AI 自动摘要或聊天问答。
- 不做版权书城或在线抓书爬虫。
- 不做账号体系、广告 SDK 或非必要后台任务。

## 4. 验证命令

每个里程碑完成后必须全部执行并通过：

```bash
xcodegen generate
cd Packages/ZippCore && swift test
cd ../..
xcodebuild -project Zipp.xcodeproj -scheme Zipp \
  -destination 'platform=iOS Simulator,name=iPhone 16' build
```
