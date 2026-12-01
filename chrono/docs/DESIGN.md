# 时序 (Chrono) · 历史时间线 详细设计文档

---

## 1. 产品定位与核心循环

### 1.1 产品定位
**时序 (Chrono)** 是一款面向历史爱好者、中学生/文科备考者与通识学习者的 **100% 离线原生 iOS 交互式时空历史地图与因果脉络图谱**。

- **App Store 定位**：主分类 `Reference`，副分类 `Education`（独立历史参考典籍定位，与刷题/背词产品视觉与结构完全区隔）。
- **核心价值主张**：传统历史学习最大痛点在于“时间与空间割裂、世界史与中国史脱节、背了孤立年份却看不见事件前因后果”。Chrono 将 **动态疆域地图 + 世界史/中国史平行时间轴 + 结构化因果链 DAG** 融于同一块博物馆展陈画布，拖动年份即可同时看懂“同一时刻欧亚大陆发生了什么”以及“一件事如何引发下一场变革”。
- **业务 KPI**：次周留存 **D7 ≥ 18%**，订阅/买断转化率 **≥ 3%**。

### 1.2 核心探索循环
```text
从时代抽屉选择历史时代（世界史 12 大时代）
   ↓
下半屏左右拖动虚拟化时间轴（双指捏合切换 千年 / 百年 / 十年 尺度）
并同步观察「世界史」与「中国史」并行对照轨道
   ↓
上半屏离线历史地图随当前年份游标实时切换帝国/文明疆域边界与事件坐标点
   ↓
点击时间轴卡片或地图坐标 → 展开羊皮纸展陈卡「背景 → 转折 → 后果」
   ↓
沿 DAG 因果链连线图一键跳转上游诱因或下游后果（地图与时间轴同步穿梭）
   ↓
完成当前时代 3 题因果与时空排序测验，点亮博物馆青铜时代徽章
```

### 1.3 v1 范围与明确不做
| 维度 | v1 范围（Must Have） | 明确不做（Out of Scope） |
|---|---|---|
| 历史体量 | 世界史 12 大时代 + 中国史平行对照轨；300 个原创结构化事件；100 条可跳转因果链（DAG） | 维基百科全文离线镜像、海量流水账年表 |
| 离线地图 | Natural Earth Public Domain 110m 海岸线底图 + 24 个关键历史断面简化疆域多边形（原创 / CC0，复用 `EduGeo`） | 复制任何 GPL 历史地图库、高精度街区瓦片 |
| 检索与测验 | SQLite FTS5 全文检索（人物/地点/事件/年代）；每时代 3 题（共 36 题）时空排序与因果测验 | 在线搜索、UGC 社区投稿、用户自建词条 |
| 时间边界 | 公元前 3500 年 – 公元 1991 年（学术共识明确的历史节点，附 Wikidata QID 与史学来源） | 当代争议政治议题、时政新闻点评 |

---

## 2. 专属视觉设计系统与交互规范

### 2.1 博物馆展陈与古籍地图美学
借鉴大英博物馆特展展墙与铜版古地图（Antique Cartography），以沉稳深棕为展厅空间底色，以温润羊皮纸呈现史料卡片，以青铜金钩勒纪年刻度与因果连线。

#### 色彩 Token（`ChronoTokens.Colors`）
| 语义名称 | Hex | 用途 |
|---|---|---|
| `museumUmber` | `#1C1713` | 全屏展陈底色、时间轴轨道底板、导航栏背景（博物馆深棕底） |
| `galleryWalnut` | `#28211B` | 顶栏胶囊、时间轴辅轨底槽、地图海洋底色 |
| `parchmentCard` | `#F3ECE0` | 事件详情抽屉、时间轴展开卡、测验题卡（展墙暖羊皮纸） |
| `parchmentMuted` | `#E6DCCB` | 卡片内部分隔模块、学术来源标注块 |
| `inkSepia` | `#2A2118` | 羊皮纸卡片主标题与正文（古籍深棕墨） |
| `bronzeGold` | `#B08D57` | 当前年份中轴准星、因果连线箭头、青铜时代徽章、高亮边框（典雅青铜金） |
| `bronzeBright` | `#D4AF6A` | 焦点事件节点发光环、关键激活状态 |
| `landTan` | `#362D24` | 离线地图陆地默认底色 |
| `coastlineStroke` | `#5C4D3C` | Natural Earth 陆地海岸线描边 |
| `textIvory` | `#F5EFE6` | 深棕背景上的主标题与纪年刻度字色 |
| `textMutedSand` | `#A69888` | 深棕背景上的次要标签、中国朝代辅助标尺 |

#### 历史疆域古图半透明色板（统一叠加 `0.42` 填充透明度 + `0.85` 边框描边）
- 华夏/中原王朝系：朱砂红 `#B84A39`
- 地中海/欧洲古典帝国系：古典靛蓝 `#3D5A80`
- 近东/波斯/伊斯兰文明系：孔雀石绿 `#2E7D6B`
- 草原游牧帝国系：黄赭石 `#C28B37`
- 南亚/东南亚/美洲文明系：紫檀绛 `#7A496B`

#### 字体排版规范（`ChronoTokens.Typography`）
- **历史事件与时代标题（视觉签名）**：典雅衬线体（中文 `Songti SC` / 英文 `New York` `.serif`），20–26pt Semibold；
- **等宽纪年标尺与坐标**：`Font.system(size: 12, weight: .medium, design: .monospaced)`，统一格式化为 `BCE 221` / `1492 CE` / `前 221 年` / `1492 年`，避免拖拽滚动时年份宽度跳动；
- **事件三段结构正文（背景/转折/后果）**：SF Pro / PingFang SC Regular 15pt，行距 1.5。

### 2.2 专属导航骨架与交互规范
严格**不使用**传统底部 4-Tab 栏，核心界面为「全屏上下双联画布」：

1. **顶部悬浮展陈控制条（半透明深棕胶囊）**：
   - 左侧：时代抽屉按钮（显示当前时代名称与年代跨度，如 `轴心时代 · BCE 800 – BCE 200`）；
   - 中央：当前游标年份青铜徽标（如 `BCE 221`）+ 同步显示对应中国历史纪年（如 `秦始皇二十六年`）；
   - 右侧：离线全文检索图标（放大镜）、当前时代测验入口图标（青铜徽章）、设置图标。
2. **上半屏：离线动态历史地图（占屏高 44%，iPad 横屏切为左侧 56%）**
   - 渲染 Natural Earth 海岸线底图 + 当前年份对应的活跃帝国疆域多边形（年份跨越快照时执行 280ms 透明度交叉淡入淡出）+ 当前视窗时间范围内的事件金色坐标锚点；
   - 支持双指缩放与单指平移，点击任意帝国疆域弹出轻型青铜铭牌（政权名、存续年份、核心文明），点击事件坐标点同步定位下方时间轴并打开羊皮纸详情卡。
3. **下半屏：双轨虚拟化时间轴（占屏高 56%，iPad 横屏切为右侧 44%）**
   - 中央固定一条垂直青铜金「当前年份准星线」；
   - **上方主轨（世界史）**与**下方对照轨（中国史）**共享同一精确纪年横轴，用户单指左右丝滑拖拽（带原生惯性减速）即可同步横向浏览中外同一百年发生的历史事件；
   - 双指横向捏合缩放平滑切换三档时间尺度：`千年尺度（Millennium）` / `百年尺度（Century）` / `十年尺度（Decade）`（亦提供快捷缩放胶囊供单手操作）；
   - 轨道底部附带「中国史对照轨开关」（免费用户预览前 2 个时代可完整体验双轨，其余时代引导解锁）。

---

## 3. 信息架构与核心页面规格

### 3.1 页面路由图
```text
DualCanvasStageView（全屏地图 + 双轨时间轴双联画布，根视图）
 ├── sheet → EraDrawerSheet（12 大时代展陈目录：每个时代展示跨度、事件数、免费/Pro 状态、测验徽章完成度）
 ├── sheet → EventExhibitionCardSheet（展墙暖羊皮纸卡片）
 │    ├── 标题 + 纪年 + 地点坐标 + 中国同期朝代对照条
 │    ├── 结构化史学三段：「背景 Context」→「转折 Turning Point」→「后果 Consequence」
 │    ├── CausalDAGView（交互式因果连线节点图：上游原因节点 → 当前事件 → 下游影响节点，点击即刻跳转该事件时空）
 │    └── 学术来源脚标（Wikidata QID + 权威史学共识标注）
 ├── sheet → OfflineFTS5SearchSheet（SQLite FTS5 即时检索人物/地点/事件/年份 → 点击直达时空定位）
 ├── fullScreenCover → EraChronoQuizView（当前时代 3 题：含因果推理题 + 3 事件时空排序题）
 ├── sheet → ChronoPaywallView（博物馆展陈风格月/年/买断页）
 └── sheet → SettingsView（纪年格式 BCE/公元前切换、学术参考说明、开源许可与 GPL 隔离声明、恢复购买）
```

### 3.2 时代测验题型规格（每时代 3 题，共 36 题）
1. **第 1 题（中外同期对照题）**：给出某世界史关键事件（如“罗马共和国建立”），选择同一时期中国所处的历史事件或朝代；
2. **第 2 题（因果推理题）**：基于本时代真实 DAG 因果链，考查某事件最直接的历史诱因或长远后果；
3. **第 3 题（时空排序题）**：给出 3 个本时代核心事件卡片，要求用户拖拽或点击按时间先后排列正确顺序，提交后展示各自精确年份与因果关联。

---

## 4. 技术架构与完整 `project.yml` 模板

### 4.1 引擎复用与模块分层
- **复用 `EduCoreKit.EduGeo`**：
  - `GeoJSONDecoder` 解析 Natural Earth 110m 陆地底图与本地历史疆域多边形（原创 / CC0）；
  - `GeoProjection`（Equirectangular / NaturalEarth 近似投影）将经纬度映射至 Canvas 视口坐标；
  - `GeoHitTester`（BBox 预过滤 + Ray-Casting 点选命中）实现点击帝国疆域识别政权名称。
- **`Packages/ChronoCore`（纯 Swift + 系统 `SQLite3`）**：
  - `VirtualizedTimelineEngine`：基于可见时间窗口 `[minYear, maxYear]` 二分查找并仅输出屏幕内及左右 1 屏缓冲区的事件布局坐标（支持无重叠多泳道自动防碰撞排布），确保 300+ 事件 60fps 零掉帧；
  - `CausalDAG`：有向无环图校验（Kahn 拓扑排序检测环）、任意节点 2 跳上下游子图提取（供 `CausalDAGView` 渲染连线布局）；
  - `FTS5HistorySearchEngine`：直接调用 iOS/macOS 系统内置 `libsqlite3`（开启 FTS5），对事件标题、人物、地点、三段简评与纪年进行 `< 5ms` 离线全文检索与片段高亮。

### 4.2 完整 `project.yml` 模板

```yaml
name: Chrono
options:
  bundleIdPrefix: com.hanwang
  deploymentTarget:
    iOS: "17.0"
  xcodeVersion: "16.0"
  generateEmptyDirectories: true
  groupSortPosition: top

settings:
  base:
    DEVELOPMENT_TEAM: QY29J9ZMPU
    CODE_SIGN_STYLE: Automatic
    SWIFT_VERSION: "6.0"
    SWIFT_STRICT_CONCURRENCY: complete
    TARGETED_DEVICE_FAMILY: "1,2"
    MARKETING_VERSION: "1.0.0"
    CURRENT_PROJECT_VERSION: "1"

packages:
  EduCoreKit:
    path: ../EduCoreKit
  ChronoCore:
    path: Packages/ChronoCore

targets:
  Chrono:
    type: application
    platform: iOS
    sources:
      - path: Chrono/Sources
      - path: Chrono/Resources
      - path: Chrono/Localization
    settings:
      base:
        PRODUCT_BUNDLE_IDENTIFIER: com.hanwang.chrono
        PRODUCT_NAME: Chrono
        INFOPLIST_KEY_CFBundleDisplayName: 时序
        INFOPLIST_KEY_LSApplicationCategoryType: public.app-category.reference
        INFOPLIST_KEY_UIApplicationSceneManifest_Generation: YES
        INFOPLIST_KEY_UILaunchScreen_Generation: YES
        INFOPLIST_KEY_UISupportedInterfaceOrientations: "UIInterfaceOrientationPortrait UIInterfaceOrientationLandscapeLeft UIInterfaceOrientationLandscapeRight"
        INFOPLIST_KEY_UISupportedInterfaceOrientations_iPad: "UIInterfaceOrientationPortrait UIInterfaceOrientationPortraitUpsideDown UIInterfaceOrientationLandscapeLeft UIInterfaceOrientationLandscapeRight"
        ASSETCATALOG_COMPILER_APPICON_NAME: AppIcon
        GENERATE_INFOPLIST_FILE: YES
    dependencies:
      - package: EduCoreKit
        product: EduStore
      - package: EduCoreKit
        product: EduContent
      - package: EduCoreKit
        product: EduGeo
      - package: ChronoCore
        product: ChronoCore
      - sdk: StoreKit.framework
      - sdk: libsqlite3.tbd

  ChronoTests:
    type: bundle.unit-test
    platform: iOS
    sources:
      - path: ChronoTests
    dependencies:
      - target: Chrono
      - package: ChronoCore
        product: ChronoCore

schemes:
  Chrono:
    build:
      targets:
        Chrono: all
        ChronoTests: [test]
    run:
      config: Debug
      storeKitConfiguration: Chrono/Resources/StoreKit/Chrono.storekit
    test:
      config: Debug
      targets:
        - ChronoTests
```

---

## 5. 核心算法与引擎详细规格

### 5.1 双轨虚拟化时间轴与泳道防碰撞算法（`VirtualizedTimelineEngine`）
历史事件在时间分布上高度不均匀（例如公元前 2000 年较稀疏，15–20 世纪极其密集）。

1. **三档连续缩放比例（`pointsPerYear`）**：
   - `millennium`（千年尺度）：`0.35 pt/year`（一屏约览 1,000 年，适合看文明兴衰大局）；
   - `century`（百年尺度，默认）：`3.0 pt/year`（一屏约览 120 年）；
   - `decade`（十年尺度）：`18.0 pt/year`（一屏约览 20 年，适合密集近代史事件精细浏览）；
   - 捏合手势在 `[0.25, 24.0] pt/year` 之间连续无级缩放，并自动锁定用户双指中心对应的基准年份不飘移。
2. **二分可见裁剪**：所有事件按 `yearStart` 升序排列，每次视窗变化仅对 `[visibleMinYear - buffer, visibleMaxYear + buffer]` 区间内事件计算位置。
3. **贪心泳道分配（Lane Packing）**：
   - 世界史轨道支持最多 `3` 条水平泳道，中国史对照轨支持 `2` 条泳道；
   - 按 `xStart` 从左到右遍历可见事件，优先分配给 `laneLastRightX + horizontalGap <= eventXStart` 的最上方空闲泳道，杜绝标签重叠遮挡。

### 5.2 历史疆域时间快照调度与命中算法（`HistoricalMapEngine`）
- 离线内置 **24 个核心历史年份断面快照**（如 `-2500`, `-1200`, `-500`, `-221`, `100`, `400`, `750`, `1000`, `1279`, `1400`, `1492`, `1600`, `1700`, `1789`, `1815`, `1870`, `1914`, `1939`, `1945`, `1960`, `1991` 等）；
- 每个 `TerritoryPolity` 记录 `validFromYear`、`validToYear`、`colorGroup` 与基于 `EduGeo.GeoFeature` 表达的原创简化多边形轮廓；
- 给定当前游标年份 `currentYear`：
  1. 筛选满足 `validFromYear <= currentYear <= validToYear` 的全部活跃政权多边形（若位于过渡边缘 15 年窗口内，计算平滑渐变 `alpha`）；
  2. 借助 `EduGeo.GeoProjection` 将多边形与活跃事件经纬度实时投影至 Canvas 视口；
  3. 用户点击地图时，先检测是否命中 22pt 半径内的事件锚点（优先事件），否则调用 `EduGeo.GeoHitTester` 命中当前活跃历史疆域政权。

### 5.3 因果链有向无环图（`CausalDAG`）
- 定义 `CausalEdge(id, fromEventID, toEventID, relationType: .triggers | .enables | .accelerates | .respondsTo, explanationZH, explanationEN)`；
- **严格 DAG 校验（打包期 + 单测）**：
  - 使用 Kahn 算法校验全部 100 条（及以上）因果边构成严格有向无环图（绝不允许出现循环因果）；
  - 校验所有 `fromEventID` 与 `toEventID` 均存在于 300 个事件集合中，且满足史学时序约束：`fromEvent.yearStart <= toEvent.yearStart`（诱因不可晚于后果）。
- **子图提取（`subgraph(centeredAt: eventID, maxHops: 2)`）**：
  - 向左 BFS 最多 2 跳提取直接/间接诱因，向右 BFS 最多 2 跳提取直接/间接后果，按层级 `(depth: -2, -1, 0, +1, +2)` 输出规范化节点与边坐标供 `CausalDAGView` 绘制青铜贝塞尔连线。

### 5.4 SQLite FTS5 离线全文瞬时检索（`FTS5HistorySearchEngine`）
- 只读数据库 `chrono.sqlite` 内建 FTS5 虚拟表：
  ```sql
  CREATE VIRTUAL TABLE events_fts USING fts5(
      event_id UNINDEXED,
      title_zh,
      title_en,
      figures,
      location,
      body_text,
      year_label,
      tokenize = 'unicode61'
  );
  ```
- 针对中文检索额外在预构建脚本中生成二字/分词空格辅助索引列（如 `秦 始 皇 统 一 六 国` 与 `秦始皇 统一 六国`），使单字或词组前缀查询（如 `丝绸`、`拿破仑`、`1492`、`Rome`）在无外部中文分词插件的前提下也能在 `< 5ms` 精准命中并按 `bm25()` 排序。

---

## 6. Swift 数据模型与离线内容管线规格

### 6.1 核心 Swift 数据模型（`Packages/ChronoCore`）

```swift
public enum HistoryTrack: String, Codable, Sendable {
    case world
    case china
}

public enum CausalRelationType: String, Codable, Sendable {
    case triggers      // 直接引发
    case enables       // 创造条件
    case accelerates   // 显著加速
    case respondsTo    // 应对回应
}

public struct HistoricalEra: Codable, Sendable, Identifiable, Equatable {
    public let id: String               // 如 "era_03_axial_age"
    public let order: Int               // 1...12
    public let nameZH: String           // 如 "轴心时代与春秋战国"
    public let nameEN: String           // 如 "The Axial Age"
    public let startYear: Int           // 公元前用负数，如 -800
    public let endYear: Int             // 如 -200
    public let summaryZH: String
    public let chinaDynastySummaryZH: String // 如 "东周（春秋 · 战国）"
    public let isFreeTier: Bool         // 2 个免费时代为 true
}

public struct HistoricalEvent: Codable, Sendable, Identifiable, Equatable {
    public let id: String               // 如 "evt_qin_unification"
    public let eraID: String
    public let track: HistoryTrack      // .world 或 .china
    public let yearStart: Int           // 例如 -221
    public let yearEnd: Int?
    public let displayYearZH: String    // 例如 "前 221 年"
    public let displayYearEN: String    // 例如 "BCE 221"
    public let titleZH: String
    public let titleEN: String
    public let latitude: Double
    public let longitude: Double
    public let locationZH: String
    public let keyFigures: [String]
    public let contextZH: String        // 背景（原创结构化简评）
    public let turningPointZH: String   // 转折
    public let consequenceZH: String    // 后果
    public let wikidataQID: String      // 如 "Q7183"（CC0 客观事实来源标识）
    public let academicSourceNote: String
    public let importance: Int          // 1...3，用于缩放时渐进显现密度控制
}

public struct CausalEdge: Codable, Sendable, Identifiable, Equatable {
    public let id: String
    public let fromEventID: String
    public let toEventID: String
    public let relationType: CausalRelationType
    public let explanationZH: String
}

public struct TerritorySnapshot: Codable, Sendable, Identifiable, Equatable {
    public let id: String
    public let polityNameZH: String
    public let polityNameEN: String
    public let validFromYear: Int
    public let validToYear: Int
    public let colorGroup: String
    public let feature: GeoFeature      // 来自 EduCoreKit.EduGeo
}
```

### 6.2 世界史 12 大时代与免费额度分布
1. **早期河谷文明**（BCE 3500 – BCE 1200 · 华夏：新石器晚期–夏商）— Pro
2. **青铜晚期与铁器转型**（BCE 1200 – BCE 800 · 华夏：西周）— Pro
3. **轴心时代与春秋战国**（BCE 800 – BCE 200 · 华夏：春秋战国）— **免费完整体验 #1**
4. **古典帝国鼎盛**（BCE 200 – CE 500 · 华夏：秦汉–魏晋南北朝）— Pro
5. **欧亚中古重组与丝路盛世**（CE 500 – CE 1000 · 华夏：隋唐五代）— Pro
6. **宋元跨欧亚交流与十字军**（CE 1000 – CE 1400 · 华夏：两宋辽金元）— Pro
7. **文艺复兴与大航海时代**（CE 1400 – CE 1600 · 华夏：明代中后期）— **免费完整体验 #2**
8. **科学革命与绝对主义**（CE 1600 – CE 1750 · 华夏：明清易代–康雍乾前期）— Pro
9. **工业革命与大西洋革命**（CE 1750 – CE 1850 · 华夏：乾嘉–鸦片战争）— Pro
10. **民族国家与全球帝国格局**（CE 1850 – CE 1914 · 华夏：晚清洋务–辛亥革命）— Pro
11. **两次世界大战与秩序重塑**（CE 1914 – CE 1945 · 华夏：民国–抗战胜利）— Pro
12. **冷战格局与现代科技转型**（CE 1945 – CE 1991 · 华夏：现代史关键共识节点）— Pro

### 6.3 离线内容校验管线（`scripts/build_chrono_db.py`）
构建 `chrono.sqlite` 与 `chrono_manifest.json` 时自动执行严格门禁：
1. 恰好 12 个时代（2 个 `isFreeTier == true`）、≥ 300 个结构化事件（世界史与中国史双轨均衡覆盖）、≥ 100 条因果边、每时代精确 3 题（共 36 题）；
2. DAG 拓扑校验零环，且每条因果边满足 `from.yearStart <= to.yearStart`；
3. 每个事件具备有效经纬度（`-90...90`, `-180...180`）、有效 `wikidataQID`（正则 `^Q[0-9]+$`）与非空三段简评；
4. 疆域多边形来自本仓库原创或明确以 CC0 发布的历史数据。转换脚本保留来源和适用年份。

---

## 7. StoreKit 2 变现与免费额度方案

### 7.1 商品规格（对接 `EduStore`）
| Product ID | `StoreProductKind` | 定价（CN / US） | 权益范围 |
|---|---|---|---|
| `com.hanwang.chrono.pro.monthly` | `.subscriptionMonthly` | ¥15 / $2.49 月付 | 解锁全部 12 大时代、300 事件、100 条因果链、全时代中国史对照轨与 FTS5 离线全文检索 |
| `com.hanwang.chrono.pro.yearly` | `.subscriptionYearly` | ¥98 / $14.99 年付 | 同上，折合 ¥8.2/月 |
| `com.hanwang.chrono.pro.lifetime` | `.lifetime` | ¥128 / $19.99 买断（主推） | 一次买断永久解锁全部历史时空典藏 |

### 7.2 免费额度边界（`QuotaGate`）
- **免费完整探索**：
  - 完整解锁 **2 个核心时代**：`轴心时代与春秋战国`（BCE 800 – BCE 200）与 `文艺复兴与大航海时代`（CE 1400 – CE 1600）；
  - 在这两个时代内，动态历史地图、世界史/中国史双轨时间轴、因果链跳转与时代 3 题测验 **100% 开放体验**。
- **Pro 解锁**：
  - 其余 10 个世界史时代（共 12 时代 300 事件、100 条跨时代因果链）；
  - 全时间跨度的中国史同步对照轨；
  - SQLite FTS5 全局离线全文检索（人物/地点/事件/年代）。

---

## 8. 隐私权限与审核合规

### 8.1 隐私与权限清单
- **零硬件敏感权限**：不请求定位、相机、麦克风、相册、通讯录或 ATT 追踪；
- **100% 离线运行**：不连接任何地图瓦片服务器或内容 API，彻底规避中国区/全球区在线地图审图与网络波动风险；
- **`PrivacyInfo.xcprivacy`**：声明 `NSPrivacyTracking: false`、`NSPrivacyCollectedDataTypes: []`，仅声明 `UserDefaults`（`CA92.1`）用于偏好与离线权益缓存。

### 8.2 版权与史学合规红线
- **GPL-3.0 零容忍**：严禁使用 `aourednik/historical-basemaps` 的任何 GeoJSON 或代码，确保所有地理轮廓为 Public Domain Natural Earth 海岸线 + 原创或 CC0 历史势力范围矢量；
- **Wikipedia CC-BY-SA 隔离**：全部事件简评由团队依据 Wikidata（CC0）事实独立撰写，不复制维基百科正文，避免 Share-Alike 传染；
- **App Store 1.1 & 4.3 合规**：客观中立历史参考表达，时间轴止于 1991 年学术共识清晰时期，杜绝当代政治争议；博物馆深棕羊皮纸美学 + 双联地图时间轴确保与全线其他 App 彻底差异化。

---

## 9. Codex 里程碑与单元测试用例清单

### 9.1 开发里程碑
1. **M0 工程骨架与离线数据库构建脚本**：创建 `project.yml`、`Packages/ChronoCore`、`.storekit`、`PrivacyInfo.xcprivacy`、`coastlines_ne110m.geojson`、原创或 CC0 历史疆域多边形与 `scripts/build_chrono_db.py`，生成包含 12 时代 / 300 事件 / 100 因果链 / 36 测验题的 `chrono.sqlite` 并通过校验。
2. **M1 时间轴、因果 DAG、FTS5 与历史地图核心（`ChronoCore`）**：实现 `VirtualizedTimelineEngine`、`CausalDAG`、`HistoricalMapEngine`（对接 `EduGeo`）、`FTS5HistorySearchEngine` 与 `ChronoQuizEngine`，macOS `swift test` 覆盖率 ≥ 85%。
3. **M2 全屏双联展陈画布 UI**：实现 `ChronoTokens`、`DualCanvasStageView`（上半动态地图 + 下半世界/中国双轨虚拟化时间轴，支持捏合三档缩放与年份双向联动）、`EraDrawerSheet`。
4. **M3 羊皮纸事件卡、因果连线图、检索与测验**：实现 `EventExhibitionCardSheet`、`CausalDAGView`（可点击节点时空跳转）、`OfflineFTS5SearchSheet` 与 `EraChronoQuizView`。
5. **M4 StoreKit 2 变现与合规收尾**：接入 `EduStore` 三档内购与 `QuotaGate`（2 免费时代门控）、`ChronoPaywallView`、`LicenseNoticeView`、iPad 横屏左右分栏适配与双语本地化，完成模拟器构建验收。

### 9.2 必填单元测试用例（`Packages/ChronoCoreTests`）
1. `testSQLitePackCountsAndSchemaIntegrity`：验证 `chrono.sqlite` 精确包含 12 个时代（其中 2 个免费）、≥ 300 个事件、≥ 100 条因果边、36 道时代测验题且所有 `wikidataQID` 合法。
2. `testCausalDAGIsAcyclicAndChronologicallyValid`：运行 Kahn 拓扑排序验证全部因果边无环，且每条边满足 `fromEvent.yearStart <= toEvent.yearStart`。
3. `testCausalSubgraphTwoHopExtraction`：验证对枢纽事件提取 2 跳上下游子图节点完整、层级深度（`-2...2`）准确且无重复边。
4. `testVirtualizedTimelineViewportCullingAndLanePacking`：验证在千年/百年/十年三种缩放比例下仅渲染可见缓冲窗口内事件，且同一泳道内相邻事件水平坐标绝不重叠。
5. `testHistoricalMapSnapshotFilteringAndEduGeoHitTest`：验证游标年份切换（如 `-221` vs `1492`）返回对应时期活跃帝国多边形，且经由 `EduGeo.GeoHitTester` 点击帝国中心经纬度能准确命中对应政权。
6. `testFTS5SearchChineseEnglishFiguresAndYears`：验证 FTS5 搜索中文人名、英文事件名、地名与纪年（如 `秦始皇`、`Columbus`、`1492`）均能在 `< 20ms` 内返回预期首位匹配。
7. `testEraChronoQuizOrderingValidation`：验证时空排序题的正确顺序判定、部分错误反馈与时代徽章解锁状态持久化。
8. `testFreeEraQuotaGateEnforcement`：验证免费态仅放行「轴心时代」与「大航海时代」完整探索及测验，访问其余 10 个时代或全局 FTS5 触发付费门控；切换 Pro 权益后全量放行。
