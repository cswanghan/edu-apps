# 图行 (AtlasGo) · 产品与技术详细设计方案

> **版本**：v1.0（Wave 2）
> **Bundle ID**：`com.hanwang.atlasgo` ｜ **Team ID**：`QY29J9ZMPU`
> **目标平台**：iOS 17.0+（iPhone & iPad）｜ **语言**：Swift 6.0（Strict Concurrency）
> **工程管理**：XcodeGen（`project.yml`）｜ **共享底座**：`../EduCoreKit`（`EduSRS`, `EduStore`, `EduContent`, `EduGeo`）

---

## 1. 产品定位与核心循环

### 1.1 产品定位

**图行 (AtlasGo)** 是一款以**复古手绘地图集美学**与**全屏地图即时交互**为核心的地理问答游戏（App Store 主分类 `Games -> Trivia`，副分类 `Education`）。相比传统枯燥的地理题库列表，AtlasGo 让用户像翻阅精装世界地图集一样，在丝滑跟手的地图上直接缩放、点击、纠偏并记住世界 195 个国家、首都、国旗与中国 34 个省级行政区。

### 1.2 核心游戏循环

```text
[全屏可缩放地图即主页 + 底部模式抽屉]
        │  选择模式（世界国家 / 首都 / 国旗 / 中国 34 省 / 河流山脉扩展）
        │  & 玩法（点图找位置 / 看图选名称）
        ▼
┌────────────────────────────────────────────────────────────────────┐
│ 1. 顶部浮动题卡：展示目标（国名 / 首都名 / 国旗矢量图）+ 当前连击  │
│ 2. 地图交互作答：缩放并点选目标区域（微型岛国自动容差吸附）        │
│ 3. 即时空间反馈：                                                  │
│    • 答对：翠绿脉冲扩散 + 轻触感 + 连击递增 + 段位经验 +1          │
│    • 答错：砖红标出误点位置，绘制虚线大圆航线指向正确位置并提示    │
│      方位与球面距离（如「东北方向 · 1,240 km」），自动写入错题本   │
│ 4. 错题本复训：由 EduSRS (FSRS-6) 智能调度易忘国家与省份           │
└────────────────────────────────────────────────────────────────────┘
        │  回合结算（准确率、最高连击、探险家段位进度、错题一键再练）
        ▼
[返回全屏地图主页，掌握国家在图集底色上染为典雅森林绿]
```

### 1.3 v1 范围与明确不做

| 维度 | v1 范围（严格交付） | 明确不做（严禁擅自扩 scope） |
|---|---|---|
| **地理范围** | 世界 195 主权国家（ISO 3166-1，按 6 大洲分包）、中国 34 省级行政区（省/直辖市/自治区/特别行政区） | 争议领土不设考题、不做敏感政治标注 |
| **题型模式** | 点图作答（Map Pinpoint）+ 选名作答（4 选 1 速答）；涵盖国家、首都、国旗、中国 34 省；扩展包支持世界主要河流/山脉与历史古都 | 不做 GeoGuessr 街景、不做卫星影像盲猜 |
| **学习留存** | 自动错题本（集成 `EduSRS` FSRS-6 复习调度）、连击系统、探险家段位体系、大洲精通度热图 | 不做 UGC 自定义地图、不做联机 PvP 匹配、不做社交好友榜 |
| **离线与合规** | 海外世界模式 100% 离线矢量可用；中国区及中国 34 省模式通过 `RegionMapComplianceMode` 强制使用原生合规 `MapKit` 底图 | 严禁在中国区使用未经自然资源部审图号的自绘中国国界线矢量图 |

### 1.4 商业与留存 KPI

- **核心指标**：D7 留存 ≥ 25%，买断转化率 ≥ 4.0%。
- **App Store 分类**：主分类 `Games`（子分类 `Trivia`），副分类 `Education`。

---

## 2. 专属视觉设计系统与交互规范

### 2.1 视觉哲学：19 世纪典雅复古地图集（Vintage Cartographer's Atlas）

AtlasGo 从古典铜版地图集与航海经纬网汲取灵感，通篇采用羊皮纸、森林等高线、浅靛灰海洋与黄铜仪器的配色体系，绝不出现现代扁平白卡片列表风格。

### 2.2 色彩系统（`AtlasTokens.Colors`）

| Token | 浅色（经典羊皮纸，默认） | 深色（夜航星图模式） | 语义用途 |
|---|---|---|---|
| `parchmentLand` | `#EFE7D6` | `#2B2A24` | 默认陆地填充色、抽屉与题卡底色 |
| `oceanSlate` | `#CBD8DE` | `#17222B` | 海洋底色、全屏地图背景 |
| `contourForest` | `#2F5249` | `#6FA898` | 主视觉文字、等高线装饰、已掌握陆地染色 |
| `coastlineInk` | `#5E6B64` | `#809188` | 海岸线、内部经纬网细线（0.75pt） |
| `brassAccent` | `#C48B28` | `#E0AA46` | 当前选中高亮、探险家段位徽章、焦点边框 |
| `correctEmerald` | `#2E7D5B` | `#46B586` | 答对脉冲扩散、正确国界高亮 |
| `wrongBrick` | `#B84336` | `#E06658` | 误点标记、距离提示航线起点、错题计数 |
| `cardSurface` | `#F8F3E8` @ 94% | `#22252A` @ 94% | 地图上方半透明毛玻璃浮层题卡 |
| `inkPrimary` | `#232B27` | `#F0ECE1` | 国家名称、标题、题目文字 |
| `inkSecondary` | `#5F6A64` | `#A7B0AA` | 首都副标、距离方位文字、大洲标签 |

### 2.3 字体排版（`AtlasTokens.Typography`）

| 角色 | 字体规格 | 场景 |
|---|---|---|
| `atlasTitle` | New York (`.serif`), `22pt`, `.bold` | 题卡国家名 / 地图集标题 / 段位称号 |
| `promptTarget` | New York (`.serif`), `26pt`, `.bold` | 当前要寻找的目标国家/首都/省份名 |
| `mapLabel` | System Rounded, `11pt`, `.semibold`, tracking `+0.8` | 地图上已答对解锁的地名小标 |
| `bearingHUD` | Monospaced, `13pt`, `.semibold` | 误差方位距离读数（`NE · 1,240 km`）、连击数 `×12` |
| `drawerItem` | System Default, `15pt`, `.medium` | 底部模式抽屉卡片文字 |

### 2.4 核心交互与动效规范

1. **丝滑地图手势（矢量模式与 MapKit 模式统一体验）**：
   - 支持单指平移、双指捏合缩放（矢量模式缩放范围 `1.0x – 18.0x`，确保轻松点选马耳他、卢森堡、新加坡等小国）、双击放大；
   - **单击作答防误触**：仅当手指抬起位移 `< 8pt` 且非缩放态时触发命中判定，彻底避免拖拽地图误判答错。
2. **即时空间反馈动效**：
   - **命中正确**：目标中心向外绽放 2 圈 `correctEmerald` 涟漪（`0.45s`），触发 `UINotificationFeedbackGenerator(.success)`，1.0 秒后自动平稳过渡至下一题（也可点「下一题」立刻切题）。
   - **命中错误（Globle 启发式空间引导）**：
     - 误点处标记 `wrongBrick` 图钉；
     - 若处于「提示引导」或该题第 2 次答错，直接用黄铜色虚线弧线连接误点与正确位置，并在中点挂接胶囊标签（如 `↗ 东北 · 1,240 km`），同时摄像机平滑 `easeInOut` 平移涵盖两点，让用户建立真实空间方位感；
     - 超过 2 次未命中则高亮揭示正确答案并自动写入 `EduSRS` 错题本。
3. **微型国家/小区域友好机制**：
   - 对面积小于阈值（如梵蒂冈、摩纳哥、新加坡、马尔代夫、澳门、香港）的实体，地图在缩放比例 `< 4.0x` 时额外渲染一个精致的黄铜外环圆点热区，结合 `EduGeo.GeoHitTester` 容差吸附，手指不再点不到。

---

## 3. 信息架构与核心页面规格

### 3.1 导航骨架（全屏地图即主页 + 底部模式抽屉）

```text
ZStack (Full-Screen Map Root — 无传统 4-Tab 底栏)
 ├── Layer 0: AdaptiveAtlasMapView（全屏可缩放地图：离线矢量 / 合规 MapKit 双引擎）
 ├── Layer 1 (Idle State):
 │    ├── 顶部悬浮条：左侧「图行」罗盘徽标 + 探险家段位胶囊；右侧「错题本角标(N)」「设置」
 │    └── 底部三态抽屉（BottomSheet：收起态 140pt / 中态 48% / 展开态 86%）：
 │         ├── 快速开局卡片（世界大洲 / 中国 34 省 / 国旗 / 首都 / 河流山脉扩展）
 │         ├── 玩法切换胶囊（点图找位置 / 看图选名称）
 │         └── 个人图集进度（已精通国数、最高连击、各洲覆盖率进度条）
 ├── Layer 2 (Active Quiz State — 抽屉自动收起隐藏，100% 专注地图):
 │    ├── 顶部精简题卡：返回按钮 + 题目序号（5/15）+ 目标名称/国旗 + 连击火焰 + 提示按钮
 │    └── 底部轻浮条：选名模式下的 4 选 1 复古按钮网格，或点图模式下的距离方位反馈条
 └── Modal Sheets:
      ├── MistakeReviewSheet（FSRS 错题复习队列，支持一键开练到期错题）
      ├── RoundSummarySheet（回合结算 + 段位经验条 + 错题复盘列表）
      ├── AtlasPaywallSheet（¥38 买断 + 2 个可选扩展包）
      └── AtlasSettingsSheet（地图配色/显示设置、合规模式说明、恢复购买、开源许可）
```

### 3.2 五大核心游戏模式规格

1. **世界国家模式（195 国）**：支持按洲筛选（亚洲、欧洲、非洲、北美洲、南美洲、大洋洲、全球挑战），免费开放 **欧洲（44 国）** 完整大洲（含点图与选名双玩法）。
2. **首都定位模式**：给出首都名（如「堪培拉」「渥太华」）在地图上指出所属国家，或给出高亮国家选择首都名。
3. **国旗识图模式**：展示高清 SVG/标准矢量国旗，点选对应国家或四选一选国名；基础 30 面高频国旗测验免费开放。
4. **中国 34 省级行政区模式（买断解锁，强制 `.nativeCompliantMapKit`）**：
   - 在系统合规 `MapKit` 中国视域底图上，通过透明热区与省会/行政区交互 Pin 练习 23 省、5 自治区、4 直辖市、2 特别行政区的位置、简称与省会。
5. **扩展包模式（可选内购）**：
   - `pack.rivers_mountains`：世界 50 条主要河流（折线矢量/沿线航点）与 40 座著名山脉/高原定位问答；
   - `pack.historic_capitals`：世界 60 座历史古都与古代文明核心区位置问答（如长安、君士坦丁堡、迦太基、特诺奇蒂特兰）。

---

## 4. 技术架构与完整 `project.yml` 模板

### 4.1 目录结构

```text
atlasgo/
├── AGENTS.md
├── project.yml
├── docs/
│   ├── DESIGN.md
│   └── NOTICE.md
├── Packages/
│   └── AtlasGoCore/
│       ├── Package.swift
│       ├── Sources/
│       │   └── AtlasGoCore/
│       │       ├── Models/
│       │       │   ├── GeoPlace.swift
│       │       │   ├── QuizMode.swift
│       │       │   ├── ExplorerRank.swift
│       │       │   └── AtlasProgress.swift
│       │       ├── Compliance/
│       │       │   └── RegionMapComplianceMode.swift
│       │       ├── Engines/
│       │       │   ├── GeoDistanceCalculator.swift
│       │       │   ├── AtlasHitResolver.swift
│       │       │   ├── AtlasQuizEngine.swift
│       │       │   ├── MistakeSRSScheduler.swift
│       │       │   └── AtlasQuotaPolicy.swift
│       │       └── Repository/
│       │           ├── AtlasContentRepository.swift
│       │           └── AtlasProgressStore.swift
│       └── Tests/
│           └── AtlasGoCoreTests/
│               ├── RegionCompliancePolicyTests.swift
│               ├── GeoDistanceAndBearingTests.swift
│               ├── AtlasHitResolverTests.swift
│               ├── AtlasQuizEngineTests.swift
│               ├── MistakeSRSTests.swift
│               └── AtlasQuotaAndContentTests.swift
└── AtlasGo/
    ├── Sources/
    │   ├── App/
    │   │   ├── AtlasGoApp.swift
    │   │   └── AtlasGoStore.swift
    │   ├── DesignSystem/
    │   │   └── AtlasTokens.swift
    │   ├── MapRendering/
    │   │   ├── AdaptiveAtlasMapView.swift
    │   │   ├── VectorAtlasCanvasView.swift      # 仅海外世界模式
    │   │   └── CompliantMapKitCanvasView.swift  # 中国区 & 中国 34 省强制使用
    │   └── Features/
    │       ├── Home/AtlasHomeView.swift
    │       ├── Drawer/ModeDrawerView.swift
    │       ├── Quiz/QuizOverlayView.swift
    │       ├── Summary/RoundSummarySheet.swift
    │       ├── Mistakes/MistakeReviewSheet.swift
    │       ├── Paywall/AtlasPaywallSheet.swift
    │       └── Settings/AtlasSettingsSheet.swift
    ├── Resources/
    │   ├── Content/
    │   │   ├── manifest.json
    │   │   ├── countries_195.json
    │   │   ├── china_provinces_34.json
    │   │   ├── world_50m_simplified.geojson     # Natural Earth 1:50m Public Domain（仅非 CN 渲染）
    │   │   ├── pack_rivers_mountains.json
    │   │   └── pack_historic_capitals.json
    │   ├── Assets.xcassets
    │   ├── Localizable.xcstrings
    │   ├── PrivacyInfo.xcprivacy
    │   └── AtlasGo.storekit
    └── Tests/
        └── AtlasGoUITests/
```

### 4.2 完整 `project.yml` 模板

```yaml
name: AtlasGo
options:
  bundleIdPrefix: com.hanwang
  deploymentTarget:
    iOS: "17.0"
  xcodeVersion: "16.0"
  generateEmptyDirectories: true

settings:
  base:
    SWIFT_VERSION: "6.0"
    SWIFT_STRICT_CONCURRENCY: complete
    DEVELOPMENT_TEAM: QY29J9ZMPU
    CODE_SIGN_STYLE: Automatic
    TARGETED_DEVICE_FAMILY: "1,2"
    MARKETING_VERSION: "1.0.0"
    CURRENT_PROJECT_VERSION: "1"

packages:
  EduCoreKit:
    path: ../EduCoreKit
  AtlasGoCore:
    path: Packages/AtlasGoCore

targets:
  AtlasGo:
    type: application
    platform: iOS
    sources:
      - path: AtlasGo/Sources
      - path: AtlasGo/Resources
        excludes:
          - "AtlasGo.storekit"
    dependencies:
      - package: AtlasGoCore
        product: AtlasGoCore
      - package: EduCoreKit
        product: EduSRS
      - package: EduCoreKit
        product: EduStore
      - package: EduCoreKit
        product: EduContent
      - package: EduCoreKit
        product: EduGeo
    settings:
      base:
        PRODUCT_BUNDLE_IDENTIFIER: com.hanwang.atlasgo
        PRODUCT_NAME: AtlasGo
        INFOPLIST_KEY_CFBundleDisplayName: 图行
        INFOPLIST_KEY_UILaunchScreen_Generation: YES
        INFOPLIST_KEY_UISupportedInterfaceOrientations_iPhone: UIInterfaceOrientationPortrait
        INFOPLIST_KEY_UISupportedInterfaceOrientations_iPad: "UIInterfaceOrientationPortrait UIInterfaceOrientationPortraitUpsideDown UIInterfaceOrientationLandscapeLeft UIInterfaceOrientationLandscapeRight"
        ASSETCATALOG_COMPILER_APPICON_NAME: AppIcon
        ENABLE_PREVIEWS: YES
        STRING_CATALOG_GENERATE_SYMBOLS: YES

schemes:
  AtlasGo:
    build:
      targets:
        AtlasGo: all
    run:
      config: Debug
      storeKitConfiguration: AtlasGo/Resources/AtlasGo.storekit
    test:
      config: Debug
    profile:
      config: Release
    archive:
      config: Release
```

### 4.3 `Packages/AtlasGoCore/Package.swift` 模板

```swift
// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "AtlasGoCore",
    platforms: [
        .iOS(.v17),
        .macOS(.v14)
    ],
    products: [
        .library(name: "AtlasGoCore", targets: ["AtlasGoCore"])
    ],
    dependencies: [
        .package(path: "../../../EduCoreKit")
    ],
    targets: [
        .target(
            name: "AtlasGoCore",
            dependencies: [
                .product(name: "EduSRS", package: "EduCoreKit"),
                .product(name: "EduStore", package: "EduCoreKit"),
                .product(name: "EduContent", package: "EduCoreKit"),
                .product(name: "EduGeo", package: "EduCoreKit")
            ]
        ),
        .testTarget(
            name: "AtlasGoCoreTests",
            dependencies: ["AtlasGoCore"]
        )
    ]
)
```

---

## 5. 核心算法与引擎详细规格

### 5.1 双底图合规渲染开关（`RegionMapComplianceMode`）

这是 AtlasGo 最关键的架构与合规设计，确保同时满足中国大陆审图号法规与海外离线矢量体验：

```swift
public enum MapRendererBackend: String, Codable, Sendable, Equatable {
    /// 系统原生 MapKit 合规底图（中国大陆自动使用高德/Apple 合规审图底图，禁止叠加自绘国界多边形）
    case nativeCompliantMapKit
    /// 离线 Natural Earth 1:50m 复古矢量底图 + EduGeo 射线命中（仅非 CN 地区世界模式启用）
    case offlineVectorAtlas
}

public struct ComplianceRuntimeContext: Sendable, Equatable {
    public let storefrontCountryCode: String?   // 来自 StoreKit Storefront.current?.countryCode (ISO-3 如 "CHN")
    public let localeRegionIdentifier: String?  // 来自 Locale.current.region?.identifier (ISO-2 如 "CN")
    public let activeMode: AtlasQuizScope       // .world, .continent(...), .chinaProvinces34, .riversMountains, .historicCapitals
}

public struct RegionMapCompliancePolicy: Sendable {
    public static func resolveRenderer(for context: ComplianceRuntimeContext) -> MapRendererBackend {
        // 规则 1：凡涉及「中国 34 省级行政区」模式，无论用户在任何国家/地区，强制使用原生 MapKit 合规底图
        if context.activeMode == .chinaProvinces34 {
            return .nativeCompliantMapKit
        }
        // 规则 2：App Store 店面为中国大陆 ("CHN") 或系统地区为 "CN"，全局强制使用原生 MapKit 合规底图
        let isChinaStorefront = context.storefrontCountryCode?.uppercased() == "CHN"
        let isChinaLocale = context.localeRegionIdentifier?.uppercased() == "CN"
        if isChinaStorefront || isChinaLocale {
            return .nativeCompliantMapKit
        }
        // 规则 3：海外地区世界/大洲/河流/古都模式使用离线复古矢量底图
        return .offlineVectorAtlas
    }
}
```

- **渲染实现差异**：
  - **`CompliantMapKitCanvasView`（`.nativeCompliantMapKit`）**：
    - 使用 SwiftUI `Map(position:interactionModes:)` 配置 `.standard(elevation: .flat, pointsOfInterest: .excludingAll, showsTraffic: false)`，画面干净克制；
    - 通过 `MapReader { proxy in ... }` 将点击屏幕坐标转换为经纬度 `(lat, lon)`，交由 `AtlasHitResolver` 判定命中（中国 34 省使用内置只读行政中心坐标 + 粗略交互边界索引仅用于点击命中计算，**绝不在屏幕上绘制任何自定义国界线或省界矢量多边形**）；
    - 答对/答错仅渲染美观的复古脉冲圆环、黄铜 Pin、以及两点间 `MapPolyline` 航线与方位胶囊。
  - **`VectorAtlasCanvasView`（`.offlineVectorAtlas`）**：
    - 在 SwiftUI `Canvas` 上使用 `EduGeo.GeoProjection`（Natural Earth / Equirectangular）绘制预处理后的 `world_50m_simplified.geojson` 多边形，叠加复古羊皮纸底纹、经纬网与陆地状态着色；
    - 点击直接通过反投影得到 `(lon, lat)`，调用 `EduGeo.GeoHitTester.hitTest(lon:lat:toleranceDegrees:)`。

### 5.2 球面距离、方位角与容差命中（`GeoDistanceCalculator` & `AtlasHitResolver`）

```swift
public enum CardinalDirection: String, Codable, Sendable, CaseIterable {
    case north, northEast, east, southEast, south, southWest, west, northWest
}

public struct BearingHint: Sendable, Equatable {
    public let distanceKm: Double
    public let bearingDegrees: Double      // [0, 360)
    public let direction: CardinalDirection
}

public struct GeoDistanceCalculator: Sendable {
    /// Haversine 大圆距离（地球半径 R = 6371.0 km）
    public static func distanceKm(from: GeoCoordinate, to: GeoCoordinate) -> Double
    /// 初始大圆方位角与 8 方位映射（每 45° 一个扇区，如 337.5..360 & 0..22.5 -> .north）
    public static func bearingHint(from: GeoCoordinate, to: GeoCoordinate) -> BearingHint
}
```

- **动态容差吸附（`AtlasHitResolver`）**：
  - 根据当前缩放级别 `zoomScale` 动态调整命中容差：`toleranceDegrees = max(0.25, 2.2 / zoomScale)`；
  - 优先采用 `EduGeo.GeoHitTester` 精确多边形命中（处理内含飞地/国中国，如莱索托/南非、圣马力诺/意大利）；
  - 若点击落在海洋或微型国附近，按 `toleranceDegrees` 范围内质心距离吸附最近的有效目标，显著提升移动端手指体验。

### 5.3 测验状态机与 FSRS 错题集成（`AtlasQuizEngine` & `MistakeSRSScheduler`）

```swift
public enum AnswerEvaluation: Sendable, Equatable {
    case correct(placeID: String, streak: Int, xpEarned: Int)
    case wrongRetryable(tappedPlaceID: String?, hint: BearingHint, attemptsRemaining: Int)
    case wrongRevealed(tappedPlaceID: String?, correctPlaceID: String, hint: BearingHint)
}
```

- **错题自动入本规则**：
  - 每道题允许最多 2 次误点（第 1 次误点提示方位+距离，第 2 次误点直接揭示正确答案）；
  - 凡未一次命中（`attempts > 1` 或直接跳过/揭示）的实体，立即调用 `EduSRS.FSRSScheduler.review(card:rating:.again, now:)` 或将新实体创建为 `FSRSCard` 写入错题队列；
  - 在「错题本复习」中一次命中则按 `.good` 更新 `FSRSCard`，连续复习熟练后 `due` 拉长并从今日待复习列表移除。
- **探险家段位体系（`ExplorerRank`）**：
  - 6 级复古测绘头衔：`学徒绘图员 (0 XP)` → `沿岸领航员 (200 XP)` → `大洲勘测师 (600 XP)` → `皇家制图官 (1,500 XP)` → `环球大航海家 (3,000 XP)` → `星海宗师 (6,000 XP)`。
  - 连击加成：基础 `+10 XP`，连续答对 `5+` 得 `×1.5`，`10+` 得 `×2.0`。

---

## 6. Swift 数据模型与离线内容管线规格

### 6.1 核心 Swift 数据模型（`Packages/AtlasGoCore`）

```swift
public enum GeoContinent: String, Codable, Sendable, CaseIterable {
    case europe, asia, africa, northAmerica, southAmerica, oceania
}

public enum GeoPlaceKind: String, Codable, Sendable {
    case sovereignCountry      // 195 主权国家
    case chinaProvince         // 中国 34 省级行政区
    case riverOrMountain       // 扩展包：河流与山脉
    case historicCapital       // 扩展包：历史古都
}

public struct GeoCoordinate: Codable, Sendable, Equatable {
    public let latitude: Double
    public let longitude: Double
}

public struct GeoPlace: Identifiable, Codable, Sendable, Equatable {
    public let id: String                 // ISO-3 如 "FRA", 或 "CN-SC" (四川), "RIV-NILE"
    public let isoAlpha2: String?         // "FR"（用于国旗匹配）
    public let kind: GeoPlaceKind
    public let nameZH: String             // "法国" / "四川省"
    public let nameEN: String             // "France" / "Sichuan"
    public let shortCodeZH: String?       // 中国省份简称，如 "川/蜀"
    public let capitalZH: String?         // "巴黎" / "成都"
    public let capitalEN: String?         // "Paris" / "Chengdu"
    public let continent: GeoContinent?
    public let flagEmoji: String?         // "🇫🇷"（并配独立 SVG/Vector 资源名）
    public let flagAssetName: String?     // "flag_fr"
    public let centroid: GeoCoordinate    // 质心坐标（用于距离引导、Pin 锚点与小国吸附）
    public let hitRadiusKm: Double        // MapKit 透明热区默认半径（结合缩放与多边形索引）
    public let isMicroState: Bool         // true 时在低缩放级展示黄铜辅助热区点
    public let freeTierIncluded: Bool     // 欧洲 44 国 + 30 基础国旗为 true
    public let funFactZH: String          // 答对后一句简短有趣的地理冷知识
}
```

### 6.2 数据源清洗与离线内容管线

- **题库文本来源**：参考 `anki-geo/ultimate-geography`（Public Domain / CC0）的国家、首都、大洲结构，**彻底剥离**其仓库中任何带有 CC-BY-SA 或第三方版权限制的图片素材，仅保留无版权事实字段并补充严谨简体中文译名（依据民政部/新华社规范地名）。
- **矢量几何来源**：Natural Earth `ne_50m_admin_0_countries`（Public Domain），在构建管线用 Douglas-Peucker 算法（容差 `0.03°`）精简并去除无用属性，压缩后 `world_50m_simplified.geojson` 体积 `< 1.8 MB`，100% 离线打包。
- **数据校验**：通过 `EduContent.BundleContentLoader` 加载，校验 `manifest.json` 哈希与实体数量（精确 195 主权国 + 34 中国省级行政区）；用户进度与 `FSRSCard` 字典通过 `EduContent.AtomicJSONStore` 原子落盘。

---

## 7. StoreKit 2 变现与免费额度方案

### 7.1 商品矩阵（`AtlasGo.storekit`）

| Product ID | `StoreProductKind` | `grantsPro` | 价格（CN / US） | 权益说明 |
|---|---|---|---|---|
| `com.hanwang.atlasgo.pro.lifetime` | `.lifetime` | `true` | ¥38 / $9.99 | 永久解锁全球 195 国、中国 34 省级行政区、全部首都与国旗模式、FSRS 智能错题本与全段位统计 |
| `com.hanwang.atlasgo.pack.rivers_mountains` | `.nonConsumablePack` | `false` | ¥18 / $2.99 | 可选扩展：世界 50 大河流与 40 大山脉高原专题图集与问答 |
| `com.hanwang.atlasgo.pack.historic_capitals` | `.nonConsumablePack` | `false` | ¥18 / $2.99 | 可选扩展：世界 60 座历史古都与文明发源地专题图集与问答 |

### 7.2 免费额度策略（`AtlasQuotaPolicy` → `EduStore.QuotaGate`）

- **免费开放**：
  - 完整 **1 个大洲（欧洲 44 国）** 的「点图找位置」与「看图选名称」无限次畅玩；
  - **基础国旗测验**（全球 30 个代表性国家国旗）；
  - 完整体验距离方位引导、连击、段位与复古地图集缩放交互。
- **Pro 买断解锁**：亚洲/非洲/北美/南美/大洋洲/全球 195 国综合挑战、中国 34 省级行政区、全部 195 国首都与国旗、FSRS 错题本复训。
- **离线容错**：`EduStore.EntitlementSnapshot` 缓存保障离线/飞行模式已购用户正常游玩，设置页与 Paywall 均提供「恢复购买」。

---

## 8. 隐私权限与审核合规

### 8.1 权限与隐私（Guideline 5.1.1）

- **零敏感系统权限**：不需要定位（`NSLocationWhenInUseUsageDescription` 不申请）、不需要相机、不需要麦克风、不需要注册登录、不需要 ATT。
- **`PrivacyInfo.xcprivacy`**：
  - `NSPrivacyTracking`: `false`
  - `NSPrivacyCollectedDataTypes`: `[]`
  - `NSPrivacyAccessedAPITypes`: 仅声明 `NSPrivacyAccessedAPICategoryUserDefaults`（`CA92.1`）。

### 8.2 地图与地区审核专项合规清单（极其重要）

1. **中国大陆审图号合规**：
   - 当检测到中国大陆 App Store Storefront (`CHN`) 或地区 `CN` 时，**应用绝不加载/渲染 `world_50m_simplified.geojson` 的自绘国界底图**，全部视图统一走 `.nativeCompliantMapKit`；
   - 「中国 34 省级行政区」模式在**全球任何地区**均强制使用 `.nativeCompliantMapKit`；
   - 审核备注（App Review Notes）明确说明：中国区完全采用 Apple 原生 `MapKit` 合规底图，不携带或绘制未经审批的中国国界矢量图。
2. **中立与去争议原则**：
   - 海外世界模式严格按 ISO 3166-1 195 个联合国成员国及观察员国设题；
   - 任何争议边界或领土争端区域不设考题、不做政治色彩文案。
3. **App Store 4.3 差异化**：
   - 主分类投放 `Games (Trivia)`，与同产品线其他 Education/Reference/Music/Productivity App 错开分类池；
   - 全屏地图主页 + 底部抽屉 + 复古羊皮纸视觉彻底独立。

---

## 9. Codex 里程碑与单元测试用例清单

### 9.1 里程碑计划

| 里程碑 | 目标交付 | 验收标准 |
|---|---|---|
| **M0 · 工程骨架** | `project.yml`、`Packages/AtlasGoCore`、`AtlasGo.storekit`、`PrivacyInfo.xcprivacy` | `xcodegen generate`、`swift test`、`xcodebuild` 全部通过 |
| **M1 · 数据与合规引擎** | `countries_195.json`、`china_provinces_34.json`、`world_50m_simplified.geojson`、扩展包 JSON、`RegionMapCompliancePolicy` | 195 国 + 34 省完整性与双区策略单测全绿 |
| **M2 · 地理问答与 SRS 核心** | `GeoDistanceCalculator`、`AtlasHitResolver`、`AtlasQuizEngine`、`MistakeSRSScheduler`、`ExplorerRank`、`AtlasQuotaPolicy` | `swift test` 覆盖率 ≥ 85% |
| **M3 · 双底图与全屏交互 UI** | `AtlasTokens`、`VectorAtlasCanvasView`（海外矢量）、`CompliantMapKitCanvasView`（CN & 34 省）、底部三态抽屉、点图/选名浮层与航线引导 | iPhone & iPad 模拟器流畅运行，无并发告警 |
| **M4 · 错题本、StoreKit 2 与扩展包** | `MistakeReviewSheet`（FSRS）、`RoundSummarySheet`、`AtlasPaywallSheet`（买断 + 2 扩展包）、`AtlasSettingsSheet`（含 `NOTICE.md`） | 本地 `.storekit` 全链路购买与恢复测试通过 |
| **M5 · 双区合规复检与收尾** | 模拟 CN / US 地区切换验证双底图切换、离线模式验证、中英文 `Localizable.xcstrings`、审核备注定稿 | 全部测试与合规检查 100% 通过 |

### 9.2 `Packages/AtlasGoCore` 必写单元测试用例清单

1. **`RegionCompliancePolicyTests`**：
   - `testChinaStorefrontAlwaysUsesNativeMapKit`：无论 `activeMode` 是 `.world` 还是 `.continent(.europe)`，当 `storefrontCountryCode == "CHN"` 时必须返回 `.nativeCompliantMapKit`。
   - `testChinaLocaleAlwaysUsesNativeMapKit`：当 `localeRegionIdentifier == "CN"` 且 storefront 未知（离线）时必须返回 `.nativeCompliantMapKit`。
   - `testChinaProvincesModeForcesMapKitEvenInUS`：当 `storefrontCountryCode == "USA"` 且 `activeMode == .chinaProvinces34` 时必须返回 `.nativeCompliantMapKit`。
   - `testOverseasWorldModeUsesOfflineVectorAtlas`：当 `storefrontCountryCode == "USA"`、`locale == "US"` 且 `activeMode == .world` 时返回 `.offlineVectorAtlas`。
2. **`GeoDistanceAndBearingTests`**：
   - `testBeijingToTokyoDistanceAndBearing`：北京 `(39.90, 116.40)` 到东京 `(35.68, 139.69)`，距离误差 `< 25 km`（约 2,095 km），方位为 `.east`。
   - `testAntimeridianShortestDistance`：斐济 `(−18.14, 178.44)` 到萨摩亚 `(−13.83, −171.76)` 跨 ±180° 经线计算最短大圆距离约 1,150 km，不绕地球另一圈。
   - `testEightCardinalDirectionsBoundaries`：验证 0°/45°/90°/135°/180°/225°/270°/315° 精确映射至 8 方位。
3. **`AtlasHitResolverTests`**：
   - `testEnclaveHitLesothoInsideSouthAfrica`：验证点击莱索托内部坐标返回 `"LSO"` 而非 `"ZAF"`（验证 `EduGeo` 内环 hole 排除）。
   - `testMicroStateToleranceSnapping`：验证低缩放级点在新加坡质心旁 `0.4°` 时正确吸附命中 `"SGP"`。
4. **`AtlasQuizEngineTests`**：
   - `testFirstWrongGivesHintSecondWrongRevealsAndRecordsMistake`：验证 2 次误点逻辑、方位提示返回与错题回调。
   - `testStreakBonusXPAndRankPromotion`：验证连续答对 10 题触发 2x 加成并正确晋级探险家段位。
5. **`MistakeSRSTests`**：
   - `testWrongAnswerSchedulesImmediateReviewCard`：答错实体通过 `EduSRS` 生成待复习卡片；复习答对后 `scheduledDays` 增长且 `due > now`。
6. **`AtlasQuotaAndContentTests`**：
   - `testDatasetHas195CountriesAnd34ChinaProvinces`：验证精确数量、无重复 ID、所有质心经纬度在 `[-90, 90] × [-180, 180]` 合法范围。
   - `testFreeUserAccessesEuropeAndBasicFlagsOnly`：验证免费用户放行欧洲 44 国与 30 基础国旗，拦截亚洲/中国 34 省与错题本，买断后放行主体；扩展包独立门控。
