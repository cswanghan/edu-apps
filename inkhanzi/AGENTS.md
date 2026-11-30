# AGENTS.md — 墨字 (InkHanzi) · 汉字笔顺与练字

> 本项目隶属 `edu-apps` Wave 1，开始任何改动前必须同时遵守父级 [`../AGENTS.md`](../AGENTS.md) 与本文件，并严格对照 [`docs/DESIGN.md`](./docs/DESIGN.md)、[`docs/design-mockup.html`](./docs/design-mockup.html)、[`docs/COMPETITOR_RESEARCH.md`](./docs/COMPETITOR_RESEARCH.md) 与 [`docs/NOTICE.md`](./docs/NOTICE.md) 实现。
>
> **视觉与竞品事实来源（Codex 必读）**：
> - [`docs/design-mockup.html`](./docs/design-mockup.html)：**前端像素、布局层级、色彩 HEX、矢量汉字笔画与 SwiftUI 组件映射的唯一视觉事实来源**，实现 `DesignSystem/` 与 `Features/` 视图时须逐屏对齐。
> - [`docs/COMPETITOR_RESEARCH.md`](./docs/COMPETITOR_RESEARCH.md)：**行业标杆 UX 与工程防踩坑指南**（笔顺双层蒙版、DTW 反倒笔、字帖打印与家长门控闭环），严格落实其中的「借鉴 / 避坑 / 差异化破局」矩阵。

## 1. 应用身份与工程基线

| 字段 | 值 |
|---|---|
| 产品名 | 墨字 · InkHanzi |
| 定位 | 离线汉字笔顺动画、实时逐笔跟写判定与 A4 字帖 PDF 练字工具 |
| Bundle ID | `com.hanwang.inkhanzi` |
| Team ID | `QY29J9ZMPU`（`CODE_SIGN_STYLE: Automatic`） |
| 最低系统 / 语言 | iOS 17.0+ / Swift 6.0（`SWIFT_STRICT_CONCURRENCY: complete`） |
| 支持设备 | `TARGETED_DEVICE_FAMILY: "1,2"`（iPhone + iPad，支持手指与 Apple Pencil） |
| 工程管理 | XcodeGen（`project.yml` 为唯一事实来源，严禁手改 `.xcodeproj`） |
| App Store 分类 | 主分类 `Education`，副分类 `Reference` |
| 核心 Package | `Packages/InkHanziCore`（纯 SwiftPM，支持 macOS 直接 `swift test`） |
| 依赖 `EduCoreKit` 子库 | `EduSRS`、`EduStore`、`EduContent`、`EduPDF` |
| 核心 KPI | D7 ≥ 25%、买断转化 ≥ 4%、逐笔判定测试集准确率 ≥ 95% |

## 2. 目录结构与分层架构

```text
inkhanzi/
├── AGENTS.md
├── project.yml                         # XcodeGen 工程描述（唯一事实来源）
├── docs/
│   ├── DESIGN.md                       # 完整架构、视觉、算法与数据规格
│   ├── COMPETITOR_RESEARCH.md          # 竞品深度拆解与行业标杆工程/UX 方案
│   ├── design-mockup.html              # 5 屏 iPhone 16 Pro 高保真交互视觉原型与 Design Token 规范
│   └── NOTICE.md                       # 开源许可署名与 Arphic/LGPL/OFL 合规声明
├── Scripts/
│   └── build_hanzi_db.py               # 离线内容管线：编译 9,000 字 SQLite + Manifest
├── Packages/
│   └── InkHanziCore/
│       ├── Package.swift
│       ├── Sources/InkHanziCore/
│       │   ├── Models/                 # HanziEntry, StrokeMedian, CopybookPack, PracticeRecord
│       │   ├── Matching/               # StrokeNormalizer, DTWMatcher, StrokeEvaluator
│       │   ├── Planning/               # DailyPlanEngine, CopybookLayoutEngine
│       │   ├── Repository/             # HanziRepositoryProtocol, SQLiteHanziRepository, ProgressStore
│       │   └── Export/                 # CopybookPDFGenerator, WeeklyReportPDFGenerator
│       └── Tests/InkHanziCoreTests/
├── InkHanzi/
│   ├── Sources/
│   │   ├── App/                        # InkHanziApp, AppEnvironment, NavigationShell
│   │   ├── DesignSystem/               # InkTheme, RicePaperBackground, SealStamp, GridOverlay
│   │   ├── Features/
│   │   │   ├── Today/                  # TodayPracticeView, DailyPlanHeader, StrokeCanvasHost
│   │   │   ├── StrokeCanvas/           # PencilInputView, StrokeAnimationLayer, StrokeFeedbackBadge
│   │   │   ├── Library/                # HanziSearchView, PackBrowserView, CustomNameInputView
│   │   │   ├── CopybookExport/         # CopybookPreviewSheet, PDFShareSheet
│   │   │   ├── Progress/               # ProgressDashboardView, WeeklyReportView
│   │   │   ├── Paywall/                # InkPaywallView, ParentalGateSheet
│   │   │   └── Settings/               # SettingsView, OpenSourceNoticesView
│   │   └── Services/                   # SpeechPronouncer (AVSpeechSynthesizer), InkStoreCoordinator
│   ├── Resources/
│   │   ├── Data/                       # hanzi_v1.sqlite, content_manifest.json, packs_v1.json
│   │   ├── Fonts/                      # KosefontP-JP.ttf / KoseFont.ttf (OFL-1.1)
│   │   ├── StoreKit/                   # InkHanzi.storekit
│   │   ├── Assets.xcassets/
│   │   ├── Localizable.xcstrings
│   │   └── PrivacyInfo.xcprivacy
│   └── Tests/
└── InkHanziUITests/
```

## 3. 常用验证命令（每个里程碑必须实跑）

```bash
# 1. 生成 Xcode 工程
xcodegen generate

# 2. 运行纯 Swift 核心包单元测试（macOS 秒级执行）
cd Packages/InkHanziCore && swift test && cd -

# 3. 检查可用 iOS 模拟器并编译 App Target
xcrun simctl list devices available | grep -E "iPhone|iPad"
xcodebuild -project InkHanzi.xcodeproj -scheme InkHanzi \
  -destination 'platform=iOS Simulator,name=iPhone 16' build
```

> 若本机模拟器型号不同（如 `iPhone 17`），替换为 `xcrun simctl list devices available` 中的实际型号。

## 4. v1 范围与严格禁止清单

### v1 必做范围
- **9,000 字离线字库**：基于 `skishore/makemeahanzi` + `pwxcoo/chinese-xinhua` + `hotoo/pinyin` 离线预编译为只读 `hanzi_v1.sqlite`（启动零峰值内存，检索 < 15ms）。
- **3 秒笔顺动画**：基于字形 SVG 轮廓裁切与 `medians` 中轴路径推进（`CAShapeLayer` / SwiftUI `Canvas`），支持播放/暂停/慢速（0.5x/1x/1.5x）与逐笔单播。
- **手指 / Apple Pencil 实时逐笔跟写判定**：低延迟触控采样 + 「起收笔方向 + 等距重采样 DTW + 路径覆盖率」算法，实时反馈精准 / 可接受 / 重来，支持倒笔与错位提示。
- **单字精学卡片**：拼音（带声调）、部首、总笔画、释义、常用组词（3–5 组）、`AVSpeechSynthesizer` 离线普通话朗读。
- **每日 5 字计划 & FSRS-6 复习**：结合 `EduSRS`，自动编排新字与到期复习字，支持小学教材同步、HSK 1–6 与自定义姓名练字。
- **A4 字帖 PDF 导出**：调用 `EduPDF`，支持田字格/米字格切换、描红灰度梯度、`kose-font` 手写参考字渲染与系统打印/AirPrint/分享。
- **家长周报 PDF + 家长门控**：统计本周练字数、逐笔正确率、薄弱笔画分布，生成 A4 周报 PDF；付费购买与外部导出链接前必须经过家长门控（Parental Gate）。
- **StoreKit 2 买断与字帖包**：¥38 / $9.99 永久买断 + 3 个可选单买字帖包 + 免费额度（100 字 + 每日 1 张字帖 PDF）。

### v1 明确不做（严禁擅自引入）
- 不做视频/音频名师课程或练字直播课。
- 不做 AI 讲解、大模型点评或对话聊天页。
- 不做识字闯关游戏、宠物养成、积分排行榜或社交广场。
- 不做用户注册/登录、自建云后端、广告 SDK 或第三方埋点分析。
- 不得嵌入 WebView 或运行 `hanzi-writer` 的 JS 源码（仅可参考其思路以纯 Swift 重写）。

## 5. Codex 里程碑（M0 → M4）

| 里程碑 | 交付目标 | 必须通过的验证标准 |
|---|---|---|
| **M0 工程骨架与离线管线** | 编写 `project.yml`、`Packages/InkHanziCore/Package.swift`、`Scripts/build_hanzi_db.py`、`PrivacyInfo.xcprivacy`、`InkHanzi.storekit`；接入 `EduCoreKit` 4 个子库；产出至少含 200 字样本的可运行 `hanzi_v1.sqlite`（支持全量 9,000 字无改动构建）。 | `xcodegen generate` 成功；`swift test` 通过 Manifest 与 SQLite 冒烟测试；`xcodebuild build` 零告警/零错误。 |
| **M1 逐笔判定与排程引擎** | 在 `InkHanziCore` 完成 SVG 路径/中轴解析、`StrokeNormalizer`（1024 坐标归一化 + 32 点等距重采样）、`DTWMatcher`（带窗约束）、`StrokeEvaluator`（起收笔方向 + DTW + 覆盖率 + 倒笔判定）、`DailyPlanEngine`（衔接 `EduSRS`）。 | `swift test` 覆盖 30+ 笔画用例（横/竖/撇/捺/折/钩/复杂字如「永」「赢」的正写、倒笔、偏移、短笔、手抖），单测全绿且核心算法覆盖率 ≥ 85%。 |
| **M2 宣纸练字台与核心闭环** | 实现专属视觉 DesignTokens（宣纸米白/松烟墨黑/朱砂印红/淡青格线）、3-Tab 导航（今日练字 / 查字帖 / 进度）、3 秒笔顺动画画布、手指/Pencil 实时跟写判定 UI、单字词义卡片与 `AVSpeechSynthesizer` 朗读。 | 模拟器端到端跑通「每日 5 字 → 看笔顺动画 → 逐笔跟写完成 → 查看词义读音 → FSRS 评分进入明日复习」完整闭环，iPhone 与 iPad 布局均无截断重叠。 |
| **M3 A4 字帖 PDF 与家长周报** | 在 `InkHanziCore` 基于 `EduPDF` 实现 `CopybookPDFGenerator`（田字格/米字格、描红梯度、`kose-font` 渲染、姓名定制字帖）与 `WeeklyReportPDFGenerator`；实现预览、打印与系统分享页。 | 单测验证生成 PDF `Data` 非空、页数正确（按单页字数分页）、含合法 `%PDF-` 头且可在 `PDFDocument` 解析；实机/模拟器预览字帖清晰无错位。 |
| **M4 商业化、家长门控与合规收尾** | 接入 `EduStore`（买断 + 3 个可选字帖包 + 100 字 & 每日 1 页 PDF `QuotaGate`）、定制宣纸风格 `InkPaywallView`、`ParentalGateSheet`、中英文双语 `Localizable.xcstrings`、设置页内置完整 `docs/NOTICE.md` 开源声明。 | StoreKit 本地沙盒测试购买/恢复/离线重开均生效；免费额度越界触发家长门控后弹 Paywall；`swift test` 与 Release `xcodebuild` 全通过。 |
