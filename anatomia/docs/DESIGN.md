# 解剖 (Anatomia) · 人体解剖图谱 详细设计文档

---

## 1. 产品定位与核心循环

### 1.1 产品定位
**解剖 (Anatomia)** 是一款面向医学生、执业医师/执业护士备考者、康复理疗师与运动科学学习者的 **100% 离线原生 iOS 人体解剖图谱与医考记忆工具**。

- **App Store 定位**：主分类 `Medical`，副分类 `Reference`（分散品类，独立临床工具定位，避免与普通学习类 App 同质化触发 4.3）。
- **核心价值主张**：打开即进入高对比临床暗室解剖视口，无账号、无弹窗广告、无需联网等待大模型下载；以「多视角分层剥离 + 精确临床考点 + FSRS 医考复习」闭环，直击医考解剖“看图认不出、英文拉丁名记不住、起止点血供神经支配易混淆”三大痛点。
- **业务 KPI**：高客单价低频刚需买断模式，目标买断转化率 **≥ 2%**。

### 1.2 核心学习循环
```text
选择解剖系统或局部区域（头颈 / 胸腹 / 上肢 / 下肢）
   ↓
操作全屏视口：切换前/后/侧视图（或重点区域 3D USDZ）
   ↓
右侧垂直层级剥离滑块（皮肤 → 肌肉 → 血管神经 → 骨骼 → 脏器）
+ X-Ray 透视 / Isolate 隔离单结构
   ↓
点选高亮结构 → 底部抽屉查看中/英/拉丁学名、TA2 编号、起止点/血供/神经支配与临床要点
   ↓
标签定位测验（点图找结构 / 看高亮选学名）
   ↓
错题与考点一键入栈 EduSRS（FSRS-6 医考长期记忆复习）
```

### 1.3 v1 范围与明确不做
| 维度 | v1 范围（Must Have） | 明确不做（Out of Scope） |
|---|---|---|
| 内容规模 | 8 大系统（骨骼、肌肉、循环、神经、呼吸、消化、泌尿、内分泌），共 400 个医考高频核心结构 | 全身数千细微筋膜/淋巴末梢全量建模 |
| 渲染架构 | 2D 高精度多视图分层矢量图谱（全量 400 结构可用）+ `AnatomyViewportProvider` 3D RealityKit USDZ 渐进接口（颅骨/心脏/脊柱/手骨按需加载，总包 ≤ 150MB） | 超高面数全身 CT/MRI 体积重建与手术模拟 |
| 检索标注 | 中文 / 英文 / 拉丁名 / TA2 编码四维瞬时离线检索 | 在线百科拉取、社区 UGC 标注 |
| 测验复习 | 点图找结构（Pin Quiz）、看高亮选学名、EduSRS FSRS-6 间隔重复 | 多人实时 PK、积分排行榜 |
| 医疗边界 | 明确标注「仅供医学教育与解剖学习参考」免责声明 | 任何临床诊断、症状问诊、手术视频或医疗建议 |

---

## 2. 专属视觉设计系统与交互规范

### 2.1 临床影像暗室美学（Clinical Darkroom Aesthetic）
借鉴放射科阅片灯箱与显微切片仪器面板，采用全暗室低眩光视觉系统，确保高亮解剖结构在深色背景中拥有极高空间辨识度。

#### 色彩 Token（`AnatomiaTokens.Colors`）
| 语义名称 | Hex | 用途 |
|---|---|---|
| `canvasVoid` | `#0E1116` | 全屏解剖视口主背景（临床深石墨底） |
| `sliceSurface` | `#1B212B` | 悬浮控制器、底部结构详情抽屉与切片面板（冷灰浮层） |
| `sliceElevated` | `#242C3A` | 卡片内嵌分组、考点标签底色 |
| `hairlineGrid` | `#2D3748` | 视口坐标刻度线、抽屉分隔线（1px 精确仪标感） |
| `highlightCyan` | `#22D3EE` | 当前选中结构高亮描边、定位准星与交互焦点（组织荧光青） |
| `arteryAlert` | `#EF4444` | 循环系统动脉高亮、测验错误反馈（动脉警示红） |
| `veinCobalt` | `#3B82F6` | 静脉结构着色（临床静脉钴蓝） |
| `nerveAmber` | `#FBBF24` | 神经系统结构高亮、重点临床考点标记（神经高亮琥珀） |
| `boneIvory` | `#E2E8F0` | 骨骼系统默认矢量填充 |
| `muscleCoral` | `#C25E66` | 肌肉系统默认矢量填充 |
| `visceraTeal` | `#14B8A6` | 呼吸/消化/泌尿/内分泌脏器分层色 |
| `textPrimary` | `#F8FAFC` | 中文主结构名、核心正文字色 |
| `textSecondary` | `#94A3B8` | 英文名、辅助说明、未选中刻度 |
| `successMint` | `#10B981` | 测验命中、记忆熟练度达标 |

#### 字体排版规范（`AnatomiaTokens.Typography`）
- **结构中文名**：SF Pro Display / PingFang SC Semibold，22pt（抽屉主标题）。
- **拉丁学名（视觉签名之一）**：斜体衬线体 `Font.system(size: 16, weight: .regular, design: .serif).italic()`（如 *Musculus sternocleidomastoideus*），强化经典医学图谱气质。
- **TA2 临床精确编号与参数标签**：等宽字体 `Font.system(size: 12, weight: .medium, design: .monospaced)`（如 `TA2-1234`、`L3 · 骨骼层`、`82% X-RAY`）。
- **正文考点（起止点/血供/神经/临床）**：SF Pro Text Regular，15pt，行距 1.45。

### 2.2 专属导航骨架与交互规范
严格**不使用**传统底部 4-Tab 栏，整个 App 以「全屏解剖视口」为唯一空间舞台：

1. **顶部浮层状态条（高度 48pt，半透明冷灰胶囊）**：
   - 左侧：系统/局部区域选择器胶囊（点击弹出 8 大系统 & 4 大局部区域矩阵浮层）；
   - 中央：视图切换分段胶囊（`前位` / `后位` / `侧位`，若当前区域具备 3D USDZ 资产则动态显示 `3D` 徽标按钮）；
   - 右侧：三语快速检索图标（放大镜）、测验模式入口图标、复习队列红点角标、设置齿轮。
2. **右侧垂直层级剥离滑块（`LayerPeelSlider`，宽度 44pt）**：
   - 5 个解剖深度档位自上而下排列：`皮肤体表` → `浅/深层肌肉` → `血管与神经` → `骨骼与关节` → `内脏器官`；
   - 支持单指上下拖动平滑连续剥离（外层透明度从 1.0 线性衰减至 0.0），同时支持点击单层图标独立开关（Toggle）；
   - 滑块底部附带两个一键工具按钮：`X-Ray`（将非选中结构降为 18% 半透明线框）与 `Isolate`（隐藏除当前结构外的全部结构）。
3. **底部结构考点卡片抽屉（`StructureDrawerSheet`）**：
   - 采用原生三段式 detents：`collapsed`（未选中时仅显示 44pt 极简提示条「轻触解剖结构查看考点」）、`peek`（选中后 180pt 展示中文名 + 英文名 + 斜体拉丁名 + TA2 编号 + 快捷加入复习按钮）、`expanded`（70% 屏高，展示起止点、血供、神经支配、毗邻关系、临床考点卡片及底部免责声明）。
4. **触控手势与反馈**：
   - 双指缩放（`1.0x` – `5.0x`）、单指平移、双击复位视口；
   - 点选命中结构触发 `UIImpactFeedbackGenerator(style: .light)` 触觉反馈，并以 220ms 荧光青呼吸光环标示；
   - iPad 端（Regular Width）自动切换为「左侧 68% 全屏解剖视口 + 右侧 32% 常驻临床考点侧栏」，层级剥离滑块贴靠视口右内缘。

---

## 3. 信息架构与核心页面规格

### 3.1 页面路由图
```text
AtlasWorkspaceView（全屏解剖工作台，根视图）
 ├── SystemRegionOverlay（顶部胶囊触发：8 大系统 & 4 大局部区域选择器 + 免费/Pro 标识）
 ├── TrilingualSearchSheet（中/英/拉丁/TA2 离线即时检索 → 点击直接定位并高亮视口结构）
 ├── StructureDrawerSheet（底部三段式考点抽屉：名词/起止点/血供/神经/临床要点/加入 FSRS）
 ├── QuizLauncherSheet（选择系统/区域 + 测验模式）
 │    ├── PinQuizView（点图找结构：顶部给学名，直接在视口点击对应解剖结构）
 │    └── HighlightChoiceQuizView（看高亮选学名：视口高亮某结构，4 选 1 作答）
 ├── SRSReviewView（基于 EduSRS 的医考间隔重复复习流：先隐藏名称亮图回忆，再评 Again/Hard/Good/Easy）
 ├── AnatomiaPaywallView（临床暗室风格买断页：对比免费骨骼 50 结构 vs 完整 8 系统 400 结构）
 └── SettingsView
      ├── MedicalDisclaimerView（医疗教育免责声明）
      ├── LicenseNoticeView（CC-BY-SA 2.1 JP / CC-BY-SA 4.0 / MIT 署名与衍生模型链接）
      └── CacheAndViewportSettings（2D/3D 默认模式、拉丁名显示开关、重置学习进度）
```

### 3.2 核心页面细节
- **PinQuizView（点图定位测验）**：
  - 每次 10 题，支持「错题自动加入 FSRS 复习队列」开关；
  - 答题前自动调整视口至包含目标结构的最佳视图（前/后/侧）并将遮挡层自动剥离至可见状态，避免“结构被肌肉盖住点不到”的挫折感；
  - 点错时以动脉警示红 `#EF4444` 闪现误点结构并显示「你点击了：XXX」，同时用荧光青虚线指示正确位置。
- **SRSReviewView（医考 FSRS 复习）**：
  - 卡片正面：自动聚焦到该结构的隔离/半透明解剖图 + 提示问题（如「指出高亮结构名称及其神经支配」）；
  - 轻触翻转/展开答案：展示中/英/拉丁名、TA2、核心考点与 4 个带下次间隔预览的 FSRS 评分按钮（`重来` / `困难` / `良好` / `简单`）。

---

## 4. 技术架构与完整 `project.yml` 模板

### 4.1 渐进式双模视口架构（关键降风险设计）
为彻底避免 3D 美术管线阻塞 v1.0 交付，定义统一视口协议 `AnatomyViewportProvider`（位于 `Packages/AnatomiaCore`），App 层提供两套实现：

```swift
public enum AnatomyViewAngle: String, Codable, Sendable, CaseIterable {
    case anterior, posterior, lateral
}

public enum AnatomyDepthLayer: Int, Codable, Sendable, CaseIterable, Comparable {
    case integumentary = 0   // 皮肤体表
    case muscular = 1        // 肌肉层
    case neurovascular = 2   // 血管与神经
    case skeletal = 3        // 骨骼与关节
    case visceral = 4        // 内脏器官

    public static func < (lhs: Self, rhs: Self) -> Bool { lhs.rawValue < rhs.rawValue }
}

public struct ViewportRenderState: Sendable, Equatable {
    public var angle: AnatomyViewAngle
    public var region: AnatomyRegion
    public var activeSystems: Set<AnatomySystemID>
    /// 连续剥离进度 0.0（全显）... 4.0（仅剩最深层）
    public var peelDepth: Double
    public var layerOverrides: [AnatomyDepthLayer: Bool]
    public var isXRayEnabled: Bool
    public var isolatedStructureID: String?
    public var selectedStructureID: String?
    public var highlightedStructureIDs: Set<String>
}

public protocol AnatomyViewportProvider: Sendable {
    var mode: ViewportMode { get } // .vector2D | .realityKit3D
    func supportedRegions() -> Set<AnatomyRegion>
    func hitTest(normalizedPoint: CGPoint, state: ViewportRenderState) -> String?
    func visibleStructureIDs(for state: ViewportRenderState) -> [String]
}
```

- **实现 1：`LayeredVectorViewportProvider`（v1.0 必选全量实现）**
  - 使用归一化坐标系 `[0, 1] × [0, 1]` 存储各视图（前/后/侧）下每个结构的闭合多边形/贝塞尔轮廓路径（JSON 离线矢量包）；
  - 通过 SwiftUI `Canvas` + CoreGraphics 渲染多图层叠加，支持 60fps 实时调节任意层透明度（X-Ray）、呼吸高亮描边、标注引导线（Callout Leader Lines）与精准点选命中测试；
  - 全部命中测试与层级可见性计算纯函数化，可在 macOS `swift test` 100% 单元测试。
- **实现 2：`RealityKitViewportAdapter`（渐进 3D 扩展通道）**
  - 检查 `Bundle.main` 中 `Models3D/<region>.usdz` 是否存在（优先预留 `skull.usdz`、`heart.usdz`、`spine.usdz`、`hand.usdz`，单文件经网格减面与 Draco/USDZ 压缩 ≤ 35MB，总计 ≤ 150MB）；
  - 使用 iOS 17 `RealityView` 加载 `Entity(named:)`，按节点名 `TA2_XXXX` 映射至 `AnatomyStructure.id`，支持 Orbit 轨道手势旋转、捏合缩放、`SimpleMaterial` 半透明 X-Ray 材质替换与 `SpatialTapGesture` 3D 射线拾取；
  - 若某区域无对应 `.usdz` 资源，UI 自动隐藏该区域的 `3D` 切换按钮并无缝停留在 `LayeredVectorViewportProvider`，确保零崩溃与零阻塞。

### 4.2 完整 `project.yml` 模板

```yaml
name: Anatomia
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
  AnatomiaCore:
    path: Packages/AnatomiaCore

targets:
  Anatomia:
    type: application
    platform: iOS
    sources:
      - path: Anatomia/Sources
      - path: Anatomia/Resources
      - path: Anatomia/Localization
    settings:
      base:
        PRODUCT_BUNDLE_IDENTIFIER: com.hanwang.anatomia
        PRODUCT_NAME: Anatomia
        INFOPLIST_KEY_CFBundleDisplayName: 解剖
        INFOPLIST_KEY_LSApplicationCategoryType: public.app-category.medical
        INFOPLIST_KEY_UIApplicationSceneManifest_Generation: YES
        INFOPLIST_KEY_UILaunchScreen_Generation: YES
        INFOPLIST_KEY_UISupportedInterfaceOrientations: "UIInterfaceOrientationPortrait UIInterfaceOrientationLandscapeLeft UIInterfaceOrientationLandscapeRight"
        INFOPLIST_KEY_UISupportedInterfaceOrientations_iPad: "UIInterfaceOrientationPortrait UIInterfaceOrientationPortraitUpsideDown UIInterfaceOrientationLandscapeLeft UIInterfaceOrientationLandscapeRight"
        ASSETCATALOG_COMPILER_APPICON_NAME: AppIcon
        GENERATE_INFOPLIST_FILE: YES
    dependencies:
      - package: EduCoreKit
        product: EduSRS
      - package: EduCoreKit
        product: EduStore
      - package: EduCoreKit
        product: EduContent
      - package: AnatomiaCore
        product: AnatomiaCore
      - sdk: RealityKit.framework
      - sdk: StoreKit.framework

  AnatomiaTests:
    type: bundle.unit-test
    platform: iOS
    sources:
      - path: AnatomiaTests
    dependencies:
      - target: Anatomia
      - package: AnatomiaCore
        product: AnatomiaCore

schemes:
  Anatomia:
    build:
      targets:
        Anatomia: all
        AnatomiaTests: [test]
    run:
      config: Debug
      storeKitConfiguration: Anatomia/Resources/StoreKit/Anatomia.storekit
    test:
      config: Debug
      targets:
        - AnatomiaTests
```

---

## 5. 核心算法与引擎详细规格

### 5.1 连续层级剥离合成算法（`LayerCompositor`）
输入 `peelDepth: Double`（范围 `0.0...4.0`）、`layerOverrides: [AnatomyDepthLayer: Bool]`、`isXRayEnabled: Bool`、`isolatedStructureID: String?` 与结构元数据，输出每个可见结构的渲染参数 `StructureRenderStyle(opacity: Double, strokeWidth: Double, isInteractive: Bool, zOrder: Int)`：

1. **隔离优先（Isolate）**：若 `isolatedStructureID != nil`，目标结构 `opacity = 1.0, isInteractive = true`，其余结构 `opacity = 0.0, isInteractive = false`（或当 `isXRayEnabled == true` 时其余结构保持 `opacity = 0.08` 作为空间参照幽灵轮廓）。
2. **连续剥离透明度函数**：对位于深度层 $L \in \{0, 1, 2, 3, 4\}$ 的结构：
   - 若用户手动关闭了 `layerOverrides[L] == false`，则 `opacity = 0.0, isInteractive = false`；
   - 否则计算残余厚度 $\Delta = L - \text{peelDepth}$：
     - $\Delta \ge 0$：`baseOpacity = 1.0`；
     - $-1.0 < \Delta < 0$：`baseOpacity = max(0.0, 1.0 + \Delta)`（平滑渐隐）；
     - $\Delta \le -1.0$：`baseOpacity = 0.0`（已完全剥离）。
   - 只有 `baseOpacity >= 0.25` 的结构允许参与点选命中（`isInteractive = true`），避免点到已几乎不可见的表层遮挡物。
3. **X-Ray 透视调制**：当 `isXRayEnabled == true` 且非当前选中结构时，`finalOpacity = min(baseOpacity, 0.18)`，描边切换为半透明荧光线框；选中结构维持 `finalOpacity = 1.0`。

### 5.2 2D 矢量多边形精准命中与小结构容差（`VectorHitTester`）
解剖结构中存在极细长的神经/动脉分支与小骨块（如腕骨舟骨、镫骨、喉返神经）。
- **步骤 1（Z-Order 倒序遍历）**：从最浅可交互层（最低 `depthLayer.rawValue`）向最深层遍历所有 `isInteractive == true` 且匹配当前 `angle` 的矢量形状。
- **步骤 2（AABB 预过滤）**：先用归一化外接框 `NormalizedRect` 过滤。
- **步骤 3（奇偶射线法 Even-Odd Ray Casting）**：判定点击点是否位于闭合轮廓多边形内部；对开放线段路径（神经干/血管分支）计算点到折线段最小欧氏距离 $d \le \text{hitRadius}$（默认归一化半径 `0.018`）。
- **步骤 4（小目标兜底容差）**：若未精确命中任何多边形，则在半径 `0.025` 范围内选取质心/边界距离最近的可见小结构，返回其 `structureID`。

### 5.3 三语医学模糊检索引擎（`TrilingualSearchEngine`）
支持对 400 个结构毫秒级离线检索，权重排序规则：
1. TA2 编码精确匹配（如 `TA2-0392`，权重 `100`）；
2. 中文名称/别名精确匹配或前缀匹配（如「胸锁乳突肌」「股骨」，权重 `90`）；
3. 英文名或拉丁学名不区分大小写/去除变音符前缀匹配（如 `sternocleido` / `femur`，权重 `80`）；
4. 拼音首字母缩写匹配（预生成于离线 JSON，如 `xslrtj` 命中「胸锁乳突肌」，权重 `70`）；
5. 临床要点与神经/血供关键词子串匹配（如搜索「腕管综合征」命中「正中神经」，权重 `50`）。

### 5.4 医考 FSRS 复习协调器（`AnatomySRSCoordinator`）
直接复用 `EduCoreKit.EduSRS` 的 `FSRSScheduler` 与 `FSRSCard`：
- 每个结构对应一张 `FSRSCard(id: structure.id)`，初次浏览结构点击「加入医考复习」或测验答错时自动建卡（`state: .new`）；
- 调用 `FSRSScheduler.preview(card:now:)` 展示四个评分按钮的下次复习间隔；
- 调用 `StudyMetrics` 统计医考复习连续天数与 8 大系统各自掌握度百分比（已进入 `.review` 且 `retrievability(card:now:) >= 0.85` 占比）。

---

## 6. Swift 数据模型与离线内容管线规格

### 6.1 核心 Swift 数据模型（`Packages/AnatomiaCore`）

```swift
public enum AnatomySystemID: String, Codable, Sendable, CaseIterable, Identifiable {
    case skeletal, muscular, cardiovascular, nervous
    case respiratory, digestive, urinary, endocrine
    public var id: String { rawValue }
}

public enum AnatomyRegion: String, Codable, Sendable, CaseIterable, Identifiable {
    case wholeBody, headNeck, thoraxAbdomen, upperLimb, lowerLimb
    public var id: String { rawValue }
}

public struct NormalizedPoint: Codable, Sendable, Equatable {
    public let x: Double
    public let y: Double
}

public struct StructureVectorShape: Codable, Sendable, Equatable {
    public let angle: AnatomyViewAngle
    public let region: AnatomyRegion
    public let isClosedPath: Bool      // true: 器官/骨骼/肌肉多边形; false: 血管/神经折线
    public let points: [NormalizedPoint]
    public let labelAnchor: NormalizedPoint
}

public struct AnatomyStructure: Codable, Sendable, Identifiable, Equatable {
    public let id: String              // 例如 "ta2_0392"
    public let ta2Code: String         // 例如 "TA2-0392"
    public let system: AnatomySystemID
    public let region: AnatomyRegion
    public let depthLayer: AnatomyDepthLayer
    public let nameZH: String          // 例如 "股骨"
    public let pinyinInitials: String  // 例如 "gg"
    public let nameEN: String          // 例如 "Femur"
    public let nameLatin: String       // 例如 "Os femoris"
    public let summaryZH: String
    public let originZH: String?       // 肌肉起点
    public let insertionZH: String?    // 肌肉止点
    public let bloodSupplyZH: String?  // 血供
    public let innervationZH: String?  // 神经支配
    public let clinicalPearlZH: String // 医考高频临床要点
    public let relatedIDs: [String]    // 毗邻或功能关联结构 ID
    public let vectorShapes: [StructureVectorShape]
    public let usdzNodeName: String?   // 3D 模型中对应的节点名，nil 表示仅 2D
    public let isFreeTier: Bool        // 骨骼系统核心 50 结构为 true
}
```

### 6.2 离线内容包配额与校验管线
- **数据文件清单**（内置于 `Anatomia/Resources/Content/`，由 `EduContent.BundleContentLoader` 加载并经 `ContentManifest` 校验 SHA-256）：
  - `anatomy_manifest.json`：版本 `1.0.0`，记录总结构数 `400`、各系统计数与校验和；
  - `structures.json`：8 大系统共 **400 个**医考高频结构（骨骼 70 [其中 50 免费]、肌肉 70、循环 55、神经 60、呼吸 35、消化 45、泌尿 35、内分泌 30）；
  - 术语基准统一对照 **Terminologia Anatomica (TA98 / TA2)** 与全国科学技术名词审定委员会《人体解剖学名词》；
  - `scripts/build_anatomy_pack.py`：在提交前校验：
    1. 总数精确 400、8 大系统非空、免费骨骼结构精确 50 个；
    2. 每个结构至少拥有 1 条有效 `vectorShapes`（坐标全部落在 `[0, 1]` 区间）；
    3. `id` 与 `ta2Code` 全局唯一；
    4. 无空拉丁名、无空中文名、无诊断/医疗建议禁用词。
- **用户进度持久化**：通过 `EduContent.AtomicJSONStore` 原子写入 `Application Support/Anatomia/study_state.json`（保存 `FSRSCard` 字典、`FSRSReviewLog`、收藏结构、测验历史与系统掌握统计）。

---

## 7. StoreKit 2 变现与免费额度方案

### 7.1 商品规格（对接 `EduStore`）
| Product ID | `StoreProductKind` | 定价（CN / US） | 权益范围 |
|---|---|---|---|
| `com.hanwang.anatomia.pro.lifetime` | `.lifetime` | ¥98 / $14.99 | 一次买断，永久解锁全部 8 大系统 400 结构、全系统标签测验、FSRS 医考复习与 3D 局部视图 |

### 7.2 免费额度边界（`QuotaGate`）
- **免费完整可用**：
  - 骨骼系统核心 **50 个结构**（覆盖颅骨、脊柱、胸廓、上肢骨、下肢骨主干）的完整 2D 多视图分层交互、X-Ray/Isolate、中/英/拉丁考点详情与骨骼系统标签定位测验；
  - 三语全局搜索（可搜到全部 400 结构名称，点击未解锁系统的结构在抽屉中展示预览卡片并引导解锁）。
- **买断解锁**：
  - 其余 7 大系统（肌肉、循环、神经、呼吸、消化、泌尿、内分泌）及骨骼系统进阶 20 个结构（共计解锁全部 400 结构）；
  - 全系统与局部区域混合测验；
  - `EduSRS` 完整 FSRS-6 医考长期复习队列与掌握度仪表盘。

### 7.3 StoreKit 2 实现要点
- 在 `Anatomia/Resources/StoreKit/Anatomia.storekit` 配置本地测试商品 `com.hanwang.anatomia.pro.lifetime`，并在 `project.yml` Debug Scheme 挂载；
- Paywall 独立设计为临床暗室规格卡片（严禁复用其他 App 模板），底部显式提供「恢复购买（Restore Purchases）」、隐私政策与免责声明链接；
- 通过 `EduStore.StoreEngine` 持久化 `EntitlementSnapshot`，确保医学生在图书馆/考场/飞行模式下已买断权益 100% 离线有效。

---

## 8. 隐私权限与审核合规

### 8.1 隐私与权限清单
- **零敏感系统权限**：不请求相机、麦克风、定位、通讯录、相册或跟踪（ATT）权限；
- **零网络数据采集**：100% 离线运行，除 Apple StoreKit 2 系统支付外不发起任何第三方网络请求；
- **`PrivacyInfo.xcprivacy`**：声明 `NSPrivacyTracking: false`、`NSPrivacyCollectedDataTypes: []`，仅声明使用 `UserDefaults`（原因码 `CA92.1`）用于本地设置与离线权益缓存。

### 8.2 App Store Medical 分类专项审核红线
- **Guideline 1.4.1（Safety - Physical Harm / Medical）**：
  - App 定位严格限定为「Anatomy Atlas & Study Reference（人体解剖学教育参考图谱）」，元数据、截图、App 内文案严禁出现“诊断、治疗、挂号、自查、处方、健康建议”等词汇；
  - 在首次进入视口、结构详情底部及设置页三处展示明确医疗教育免责声明，并列明术语参考来源（Terminologia Anatomica TA2）。
- **Guideline 4.3（Spam）**：独立 Medical 分类、独有临床深石墨暗室配色、斜体拉丁学名 + 等宽 TA2 编号、独有「全屏视口 + 右侧层级剥离滑块 + 底部三段抽屉」导航骨架。
- **CC-BY-SA 合规**：任何源自 BodyParts3D 或 Z-Anatomy 的 3D 改编模型，在设置页 `LicenseNoticeView` 完整列出署名与同名 CC-BY-SA 衍生资产获取说明，源码保持闭源独立。

---

## 9. Codex 里程碑与单元测试用例清单

### 9.1 开发里程碑
1. **M0 工程骨架与数据校验脚本**：建立 `project.yml`、`Packages/AnatomiaCore`、`.storekit`、`PrivacyInfo.xcprivacy` 与 `scripts/build_anatomy_pack.py`，生成 400 结构完整离线 JSON 包并通过 Schema 校验，`xcodegen generate` 与 `swift test` 绿灯。
2. **M1 核心引擎（`AnatomiaCore`）**：实现 `LayerCompositor`、`VectorHitTester`、`TrilingualSearchEngine`、`PinQuizEngine`、`AnatomySRSCoordinator` 与 `AnatomyContentRepository`，确保 macOS `swift test` 覆盖率 ≥ 85%。
3. **M2 全屏暗室解剖视口（2D 分层 + 3D 协议适配）**：实现 `AnatomiaTokens`、`LayeredVectorViewportView`（Canvas 高性能绘制 + 缩放平移 + 荧光青高亮 + X-Ray/Isolate）、右侧 `LayerPeelSlider`、`StructureDrawerSheet` 及 `RealityKitViewportView` 协议预留与降级逻辑。
4. **M3 测验与医考 FSRS 复习**：实现 `PinQuizView`、`HighlightChoiceQuizView`、`SRSReviewView` 与 `TrilingualSearchSheet`，打通错题自动入栈 FSRS。
5. **M4 StoreKit 2 变现、医疗免责与审核收尾**：接入 `EduStore` 免费额度门控、临床暗室风格 `AnatomiaPaywallView`、`MedicalDisclaimerView`、`LicenseNoticeView`、中英双语本地化与 iPad 侧栏适配，执行完整真机模拟器构建验收。

### 9.2 必填单元测试用例（`Packages/AnatomiaCoreTests`）
1. `testManifestAnd400StructuresIntegrity`：验证离线数据包精确包含 400 个结构、8 大系统均非空、免费骨骼结构精确为 50 个、所有 `ta2Code` 唯一且坐标在 `[0, 1]` 范围内。
2. `testLayerPeelContinuousOpacity`：验证 `peelDepth` 在 `0.0 / 0.5 / 1.0 / 2.5 / 4.0` 时 5 个解剖层的透明度连续过渡与 `isInteractive` 阈值（`< 0.25` 不可点选）。
3. `testIsolateAndXRayPrecedence`：验证 `isolatedStructureID` 开启时其余结构隐藏，叠加 `isXRayEnabled` 时非目标结构保留 `0.08` 参照轮廓。
4. `testVectorHitTesterZOrderAndSmallTargetFallback`：验证浅层结构优先于深层被命中；验证细长神经折线路径在 `hitRadius` 内可稳定命中；验证微小骨骼结构触控容差兜底。
5. `testTrilingualSearchRanking`：验证 TA2 编码精确匹配 > 中文前缀 > 拉丁/英文前缀 > 拼音首字母 > 临床要点关键词排序正确。
6. `testPinQuizAutoPeelsOccludingLayer`：验证出题引擎针对深层结构（如心脏/肾脏）自动输出合适的视图角度与建议 `peelDepth`，确保目标结构可见可点。
7. `testFreeQuotaGateEnforcement`：使用 `EduStore` 免费状态验证 50 个免费骨骼结构允许完整交互与测验，而肌肉/神经系统结构触发付费门控；切换 `.pro` 买断状态后全部 400 结构放行。
8. `testAnatomySRSSchedulingIntegration`：验证答错结构自动生成 `FSRSCard`，评分后正确推进 `due`、`stability` 并更新系统掌握度统计。
