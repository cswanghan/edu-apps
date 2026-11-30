# AGENTS.md — 诗芽 (PoemSprout) · 小学古诗词背诵

> 请先阅读工作区总规范 [`../AGENTS.md`](../AGENTS.md) 与共享引擎设计 [`../EduCoreKit/docs/DESIGN.md`](../EduCoreKit/docs/DESIGN.md)，再结合本项目 [`docs/DESIGN.md`](./docs/DESIGN.md)、竞品与行业方案 [`docs/COMPETITOR_RESEARCH.md`](./docs/COMPETITOR_RESEARCH.md)、高保真视觉交互原型 [`docs/design-mockup.html`](./docs/design-mockup.html) 与 [`docs/NOTICE.md`](./docs/NOTICE.md) 推进开发。

## 1. 项目身份与工程基线

- **App 名称**：诗芽（英文名：PoemSprout）
- **Bundle ID**：`com.hanwang.poemsprout`
- **Team ID**：`QY29J9ZMPU`
- **平台与语言**：iOS 17.0+（`TARGETED_DEVICE_FAMILY: "1,2"`，iPhone + iPad），Swift 6.0，`SWIFT_STRICT_CONCURRENCY: complete`
- **工程生成**：XcodeGen（唯一事实来源：`project.yml`，严禁手改 `.xcodeproj`）
- **App Store 分类**：Primary `Books` / Secondary `Education`
- **共享引擎依赖**：`../EduCoreKit` 中的 `EduSRS`、`EduStore`、`EduContent`、`EduAudio`、`EduPDF`（**不要**引入无关的 `EduGeo`）
- **第三方依赖策略**：零第三方库（全部使用 Apple 原生框架 `AVFoundation`、`Speech`、`CoreGraphics`、`PDFKit`、`StoreKit` + `EduCoreKit`）

## 2. 目录结构约定

```text
poemsprout/
├── AGENTS.md
├── project.yml
├── docs/
│   ├── DESIGN.md
│   ├── COMPETITOR_RESEARCH.md       # CN+US 竞品深度拆解与童声跟读/双排版/多音字/周报行业方案
│   ├── design-mockup.html           # 宋画青绿山水 5 屏 iOS 高保真交互原型（支持竖排/横排切换）与设计规范
│   └── NOTICE.md
├── Scripts/
│   └── build_poem_corpus.py         # 离线内容管线：从 chinese-poetry 筛选 155 首 + 校对多音字与元数据
├── Packages/
│   └── PoemSproutCore/
│       ├── Package.swift
│       ├── Sources/PoemSproutCore/
│       │   ├── Models/              # Poem, PoemLine, AnnotatedChar, GradeSemester, MasteryRecord
│       │   ├── Corpus/              # PoemRepository, AudioManifest, PinyinNormalizer
│       │   ├── Recitation/          # RecitationScorer (字级+拼音模糊对齐容错引擎), ChildFeedbackGenerator
│       │   ├── Quiz/                # ClozeQuizGenerator (挖空填空), RelayQuizGenerator (上下句接龙)
│       │   ├── FlyingFlower/        # FlyingFlowerEngine (周末飞花令离线判定引擎)
│       │   ├── Scheduler/           # DailyPoemPlanner (今日一首 + EduSRS 复习调度)
│       │   ├── Report/              # WeeklyReportBuilder, WeeklyReportPDFRenderer (基于 EduPDF)
│       │   └── ParentalGate/        # MultiplicationGateGenerator (家长乘法算术门控)
│       └── Tests/PoemSproutCoreTests/
└── PoemSprout/
    ├── Sources/
    │   ├── App/                     # PoemSproutApp, AppContainer, MainShellView
    │   ├── DesignSystem/            # SongLandscapeTheme (宋画青绿色彩/竖排笺纸/朱红闲章)
    │   ├── Features/
    │   │   ├── TodayPoem/           # 今日一诗笺纸主页（竖排/横排注音一键切换 + 听范读 + 跟读打分）
    │   │   ├── Practice/            # 智能挖空填空 & 上下句接龙测验流
    │   │   ├── Library/             # 小学 155 首诗库（按年级/主题筛选 + 成长萌芽状态）
    │   │   ├── FlyingFlower/        # 周末「飞花令」亲子对战台
    │   │   ├── WeeklyReport/        # 成长档案与家长周报 PDF 预览/分享导出
    │   │   ├── ParentalGate/        # 乘法算术家长门控弹窗
    │   │   └── Paywall/             # 青绿山水专属订阅/买断页（必须经家长门控进入）
    │   └── Services/                # PoemAudioPlayer (M4A 优先 + AVSpeechSynthesizer 兜底), OfflineSpeechRecognizer
    ├── Resources/
    │   ├── Assets.xcassets
    │   ├── PrivacyInfo.xcprivacy
    │   ├── PoemSprout.storekit
    │   └── Content/
    │       ├── poems_155.json       # 小学部编版必背 155 首离线诗库
    │       ├── audio_manifest.json  # 范读音频清单与逐句时间戳（无本地 M4A 时自动回退 TTS）
    │       └── flying_flower.json   # 飞花令离线题库与合法诗句索引
    └── Tests/PoemSproutUITests/
```

## 3. 绝对红线（不可违背）

1. **儿童合规与隐私保护（Guideline 1.3 & 5.1.4）**：
   - 所有付费入口、恢复购买、外部隐私/条款链接及家长周报分享**必须经过家长门控（随机乘法算术题）**；
   - 严禁强制登录、严禁收集儿童姓名/出生日期/音频到云端；语音识别**强制离线端侧执行**（`requiresOnDeviceRecognition = true`，若系统未下载离线语音包，清晰提示下载或在无网/无权限时平滑降级为「家长听背点选打分」）；
   - 严禁集成任何广告 SDK 或第三方数据分析/追踪 SDK。
2. **专属视觉与 4.3 防护**：
   - 严格采用宋画青绿山水美学（`#F2F5F0` 绢本淡青、`#2C5E5A` 远山石青、`#6D9B6E` 嫩芽苔绿、`#2B302E` 题跋墨灰、`#B94135` 闲章朱红）；
   - 必须完整实现**「竖排诗词笺纸」**与**「横排注音儿童阅读」**双模式一键切换与朱红闲章通关反馈；
   - 与成人文艺类诗词 App（如西窗烛）明确错位，不写长篇成人词话鉴赏。
3. **范围红线（明确不做）**：v1 不做视频讲解课、不做诗词社区/评论/排行榜、不做成人长篇鉴赏、不做账号系统。
4. **音频兜底机制**：v1 开发与审核阶段若部分或全部 M4A 真人音频未打包，必须通过 `audio_manifest.json` 无缝回退至 `AVSpeechSynthesizer` 中文朗读，并同样驱动逐句高亮；后续放入 `.m4a` 文件即可零改代码生效。

## 4. 里程碑推进与强制验收命令

按 `docs/DESIGN.md` 第 9 节的 `M0 -> M5` 顺序推进，每个里程碑结束必须执行并全部通过：

```bash
# 1. 生成 Xcode 工程（每改动 project.yml 或新增文件后必跑）
xcodegen generate

# 2. 核心纯逻辑包单测（macOS 秒级运行，核心模块覆盖率 >= 85%）
cd Packages/PoemSproutCore && swift test

# 3. iOS 模拟器编译验证（如本地无 iPhone 16，先用 xcrun simctl list devices available 替换）
cd /Users/hanwang/Documents/workspaces/edu-apps/poemsprout
xcodebuild -project PoemSprout.xcodeproj -scheme PoemSprout \
  -destination 'platform=iOS Simulator,name=iPhone 16' build
```

## 5. 关键设计核对清单

- [ ] 免费额度严格为 **20 首核心必背诗** 免费完整体验（覆盖 1–6 年级），其余 135 首、完整飞花令词库及家长周报 PDF 需订阅或买断解锁。
- [ ] 童声跟读评分引擎对平翘舌、前后鼻音与同音字具备宽容容错，永不输出打击儿童信心的严苛红叉，采用「青芽/春蕾/朱印」三级正向印章反馈。
- [ ] 多音字注音严格按小学部编版教材审定读音校对（如「远上寒山石径斜 `xié`」、「少小离家老大回 `shào`」、「朝辞白帝彩云间 `zhāo`」）。
- [ ] 家长周报 PDF 复用 `EduPDF` 生成清晰 A4 矢量文档（可直接 AirPrint 打印或微信/系统分享给家长）。
- [ ] 「设置 → 开源许可」完整展示 `docs/NOTICE.md` 内容（含 `chinese-poetry` MIT 署名）。
