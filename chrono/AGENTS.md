# AGENTS.md — 时序 (Chrono) · 历史时间线

> 必须同时遵守上级总规范 [`../AGENTS.md`](../AGENTS.md) 与本文件。
> 完整设计规格见 [`docs/DESIGN.md`](./docs/DESIGN.md)，竞品深度调研与行业技术方案见 [`docs/COMPETITOR_RESEARCH.md`](./docs/COMPETITOR_RESEARCH.md)，高保真视觉与交互设计稿见 [`docs/design-mockup.html`](./docs/design-mockup.html)，GPL 严禁警告与史学数据来源见 [`docs/NOTICE.md`](./docs/NOTICE.md)。

## 1. 项目身份与红线

- **App 名称**：时序（英文名：Chrono）
- **Bundle ID**：`com.hanwang.chrono`
- **Team ID**：`QY29J9ZMPU`
- **App Store 分类**：主分类 `Reference`（副分类 `Education`）
- **平台与工具**：iOS 17.0+（`TARGETED_DEVICE_FAMILY: "1,2"`，iPhone + iPad）、Swift 6.0（严格并发）、XcodeGen（`project.yml`）
- **依赖 `EduCoreKit` 子库**：`EduStore`、`EduContent`、`EduGeo`
- **专属 Core Package**：`Packages/ChronoCore`（纯 Swift + 系统 `SQLite3` FTS5 + `EduGeo`；可在 macOS 直接 `swift test`）
- **数据与开源许可绝对红线（CRITICAL）**：
  - `aourednik/historical-basemaps` 为 **GPL-3.0** —— **严禁复制、转换或包含其任何 GeoJSON、TopoJSON 或脚本代码**！仅作历史时代切片概念参考。
  - 本应用离线历史疆域地图必须 100% 基于 **Public Domain 的 Natural Earth（110m 陆地海岸线）** + **本仓库原创 / CC0 简化历史势力范围轮廓多边形** 构建。
  - 严禁直接照抄 Wikipedia（CC-BY-SA）正文；全部 300 个历史事件的「背景 → 转折 → 后果」简评必须基于 Wikidata（CC0）客观事实与权威史学共识独立撰写，彻底规避 share-alike 传染与版权风险。
- **史学中立与内容红线**：
  - 时间跨度明确限定于**学术共识清晰的历史时期（公元前 3500 年 – 公元 1991 年）**，不涉及当代争议政治议题；
  - 所有事件标注客观史学参考来源与 Wikidata QID。

## 2. 目录结构约定

```text
chrono/
├── AGENTS.md
├── project.yml
├── docs/
│   ├── DESIGN.md
│   ├── COMPETITOR_RESEARCH.md
│   ├── design-mockup.html
│   └── NOTICE.md
├── Packages/
│   └── ChronoCore/
│       ├── Package.swift
│       ├── Sources/ChronoCore/
│       │   ├── Models/            # HistoricalEra, HistoricalEvent, CausalEdge, TerritorySnapshot, EraQuizQuestion
│       │   ├── Timeline/          # VirtualizedTimelineEngine, YearScaleTransform, EraAlignmentMapper
│       │   ├── CausalGraph/       # CausalDAG, CausalChainNavigator, CycleValidator
│       │   ├── Map/               # HistoricalMapEngine (桥接 EduGeo 投影/命中/时间快照插值)
│       │   ├── Search/            # FTS5HistorySearchEngine (SQLite3 FTS5 全文瞬时检索)
│       │   ├── Quiz/              # ChronoQuizEngine (时空排序 + 因果推理测验)
│       │   └── Repository/        # ChronoContentRepository, ChronoProgressStore
│       └── Tests/ChronoCoreTests/
├── Chrono/
│   ├── Sources/
│   │   ├── App/                   # ChronoApp.swift, AppDependencies.swift
│   │   ├── DesignSystem/          # ChronoTokens.swift (博物馆深棕 + 羊皮纸 + 青铜金)
│   │   ├── Features/
│   │   │   ├── Stage/             # DualCanvasStageView (上半动态历史地图 + 下半双轨虚拟时间轴)
│   │   │   ├── Map/               # HistoricalCanvasMapView, TerritoryLegendChip
│   │   │   ├── Timeline/          # DualTrackTimelineView, YearRulerBar, EraDrawerSheet
│   │   │   ├── Inspector/         # EventExhibitionCardSheet, CausalDAGView (节点连线图)
│   │   │   ├── Search/            # OfflineFTS5SearchSheet
│   │   │   ├── Quiz/              # EraChronoQuizView (每时代 3 题)
│   │   │   ├── Paywall/           # ChronoPaywallView (月/年/买断三档)
│   │   │   └── Settings/          # SettingsView, AcademicSourcesView, LicenseNoticeView
│   │   └── Store/                 # ChronoStageStore (@Observable)
│   ├── Resources/
│   │   ├── Assets.xcassets
│   │   ├── PrivacyInfo.xcprivacy
│   │   ├── StoreKit/Chrono.storekit
│   │   └── Content/               # chrono_manifest.json, chrono.sqlite (FTS5 只读库), coastlines_ne110m.geojson, territories/*.json
│   └── Localization/
│       ├── zh-Hans.lproj/Localizable.strings
│       └── en.lproj/Localizable.strings
└── scripts/
    └── build_chrono_db.py         # 构建只读 SQLite + FTS5 索引并校验 DAG 无环/300事件/100因果链
```

## 3. 范围纪律

### v1 必须完成
- 世界史 **12 大时代** + **中国史平行对照轨**，共 **300 个**结构化历史事件、**100 条**可跳转因果链（DAG 有向无环图）。
- 上半屏离线动态历史地图（Natural Earth 110m 海岸线底图 + 随年份实时切换的原创简化历史疆域多边形 + 事件坐标点，复用 `EduGeo` 投影与点选命中）。
- 下半屏双轨虚拟化时间轴：支持丝滑左右拖拽与双指捏合缩放（千年 / 百年 / 十年三档尺度），时间游标与上方地图年份 60fps 双向联动。
- 点击事件弹出展陈羊皮纸详情卡，展示「背景 → 转折 → 后果」及交互式因果连线图（DAG），支持点击上游/下游节点直接时空跳转。
- SQLite FTS5 离线瞬时全文检索（人物、地点、事件名、纪年）。
- 每个时代 3 题因果与时空排序测验（共 36 题）。
- StoreKit 2 变现：月付 `com.hanwang.chrono.pro.monthly`（¥15/月）、年付 `com.hanwang.chrono.pro.yearly`（¥98/年）、买断 `com.hanwang.chrono.pro.lifetime`（¥128）；免费完整探索 2 个核心时代（轴心时代/春秋战国、大航海时代）。

### 明确不做（严禁擅自添加）
- 不做维基百科全文离线镜像。
- 不做用户投稿 UGC、评论区或账号系统。
- 不做当代争议政治议题（止步于学术共识明确的历史时期）。
- 不做联网流式瓦片地图或第三方分析/广告 SDK。

## 4. 验证命令

每个里程碑完成后必须全部执行并通过：

```bash
xcodegen generate
cd Packages/ChronoCore && swift test
cd ../..
xcodebuild -project Chrono.xcodeproj -scheme Chrono \
  -destination 'platform=iOS Simulator,name=iPhone 16' build
```
