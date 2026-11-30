# AGENTS.md — 图行 (AtlasGo)

> 定位：以「全屏可缩放复古地图集 + 丝滑跟手点图作答 + 方位距离引导 + FSRS 错题本」为核心的原生 iOS 地理地图问答游戏。
> 请同时遵守父级通用规范 [`../AGENTS.md`](../AGENTS.md)，详细规格见 [`docs/DESIGN.md`](./docs/DESIGN.md)，竞品研究与行业标杆方案见 [`docs/COMPETITOR_RESEARCH.md`](./docs/COMPETITOR_RESEARCH.md)，高保真交互设计稿与设计规范见 [`docs/design-mockup.html`](./docs/design-mockup.html)，开源与地图合规声明见 [`docs/NOTICE.md`](./docs/NOTICE.md)。

## 1. 工程基线

- **App 名称**：图行（中文）/ AtlasGo（英文）
- **Bundle ID**：`com.hanwang.atlasgo`
- **Team ID**：`QY29J9ZMPU`
- **最低系统**：iOS 17.0+（`TARGETED_DEVICE_FAMILY: "1,2"`，iPhone + iPad 双端适配）
- **语言与并发**：Swift 6.0，`SWIFT_STRICT_CONCURRENCY: complete`
- **工程生成**：XcodeGen（`project.yml` 为唯一事实来源，禁止手工修改 `.xcodeproj`）
- **核心纯逻辑包**：`Packages/AtlasGoCore`（`.macOS(.v14), .iOS(.v17)`，支持 macOS 秒级 `swift test`）
- **共享引擎依赖**：`../EduCoreKit`（仅引入 `EduSRS`、`EduStore`、`EduContent`、`EduGeo`；禁止引入 `EduAudio`、`EduPDF`）
- **App Store 主分类**：Games（子分类：Trivia）；副分类：Education（主动分散品类防 4.3）

## 2. 地图合规与边界红线（最高优先级）

> **绝对红线**：中国大陆地区展示自定义绘制的中国国界地图需要自然资源部审图号。严禁在中国区或「中国 34 省级行政区」模式中自绘未经审图号的中国国界线矢量底图！

必须严格实现 `RegionMapComplianceMode` 双底图渲染架构开关（详述见 `docs/DESIGN.md` 第 5.1 节与第 8.2 节）：
1. **`.nativeCompliantMapKit`（中国区默认 & 中国 34 省模式强制启用）**：
   - 使用 Apple 系统原生 `MapKit`（中国大陆由系统底层自动提供合规高德/Apple 审图底图，港澳台及海外使用 Apple 地图）作为可视化底图；
   - 仅在 `MapKit` 上叠加**透明交互热区/行政中心 Pin/连线引导与反馈气泡**，绝不在底图上绘制自定义国界多边形描边。
2. **`.offlineVectorAtlas`（仅限海外区世界模式）**：
   - 仅当 Storefront/地区策略判定为非 CN 且当前为世界/大洲模式时，允许使用基于 Natural Earth 1:50m (Public Domain) 预处理的复古羊皮纸离线矢量底图 + `EduGeo` 射线法命中引擎；
   - 严格遵循 ISO 3166-1 主权国家清单（195 国），**争议地区不设考题、不做敏感政治标注**。

## 3. 架构与视觉红线

1. **三层解耦**：
   - `Packages/AtlasGoCore`：地理实体模型（195 国、34 省级行政区、首都、国旗、河流扩展包）、测验状态机（点图作答 + 选名作答）、Haversine 球面大圆距离与 8 方位角计算器、小国/岛国容差吸附命中封装、连击与探险家段位引擎、`EduSRS` 错题调度桥接、`RegionMapCompliancePolicy` 策略决策器。严禁 `import SwiftUI` / `UIKit` / `MapKit`。
   - `AtlasGo/Sources/`：复古地图集专属视觉系统、双底图渲染容器（`VectorAtlasCanvasView` + `CompliantMapKitCanvasView`）、底部可折叠模式/成绩抽屉、StoreKit 2 买断与扩展包 Paywall。
2. **视觉与导航差异化（防 4.3）**：
   - 严禁使用传统列表首页或 4-Tab 底栏！主界面就是 **「全屏可缩放地图画布 + 顶部极简出题/连击浮条 + 底部可滑动模式/成绩抽屉」**。
   - 配色严格锚定：羊皮纸米色 `#EFE7D6`、等高线森林暗绿 `#2F5249`、海洋浅靛灰 `#CBD8DE`、黄铜高亮 `#C48B28`、正确翠绿 `#2E7D5B`、错误砖红 `#B84336`。
   - UI 实现与双底图交互对照 [`docs/design-mockup.html`](./docs/design-mockup.html)（含 5 屏 393×852pt 原型与 Design System Spec Sheet），地图手势/容差/合规工程标杆对照 [`docs/COMPETITOR_RESEARCH.md`](./docs/COMPETITOR_RESEARCH.md)。

## 4. 范围纪律（v1 边界）

- **v1 必做**：世界 195 主权国家（ISO 3166-1）、中国 34 省级行政区、国旗测验、首都测验、点图作答 + 选名作答双模式、点错方位距离连线引导、FSRS 错题本、连击与探险家段位、1 个完整大洲 + 基础国旗测验免费 + StoreKit 2 买断（¥38 / $9.99）+ 可选扩展包（`pack.rivers_mountains`、`pack.historic_capitals`）。
- **明确不做（禁止擅自添加）**：
  - 不做 GeoGuessr 街景模式；
  - 不做 UGC 自定义地图编辑器；
  - 不做实时联机对战、全球账号排行榜或广告 SDK。

## 5. 验证命令

每完成一个里程碑，必须执行并通过：

```bash
xcodegen generate
cd Packages/AtlasGoCore && swift test
xcodebuild -project AtlasGo.xcodeproj -scheme AtlasGo \
  -destination 'platform=iOS Simulator,name=iPhone 16' build
```

> 若模拟器名称不一致，先运行 `xcrun simctl list devices available` 选择本地可用最新 iPhone 模拟器。

## 6. Codex 里程碑执行顺序

1. **M0 工程骨架**：完成 `project.yml`、`Packages/AtlasGoCore`、`AtlasGo.storekit`、`PrivacyInfo.xcprivacy`，构建零报错。
2. **M1 地理数据管线与合规策略**：建立 195 国 + 34 省离线元数据、Natural Earth 精简 GeoJSON 加载校验、`RegionMapCompliancePolicy` 决策器与单测。
3. **M2 核心问答引擎**：实现点图/选名双模式状态机、Haversine 距离与方位角、微型岛国容差吸附、`EduSRS` 错题本集成、段位与额度策略，覆盖率 ≥ 85%。
4. **M3 全屏双底图与底部抽屉 UI**：实现复古地图集视觉系统、海外矢量 Canvas（支持双指缩放拖拽与脉冲高亮）、中国区/34 省原生 `MapKit` 合规叠加画布、点错连线引导与底部抽屉。
5. **M4 StoreKit 2、扩展包与合规收尾**：接入买断与 2 个可选扩展包、错题复习页、设置页开源声明（`NOTICE.md`）与双区审核自检。
