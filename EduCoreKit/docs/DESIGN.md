# EduCoreKit · 共享无头引擎设计方案

## 1. 设计目标与 4.3 合规边界

`EduCoreKit` 是 10 款教育 App 的共享底座，设计遵循两条核心原则：
1. **高内聚、按需引入**：拆分 6 个独立 SwiftPM Library Product，每个 App 只链接实际需要的子库，不背负无关依赖。
2. **严格无头（Headless）**：不提供任何 SwiftUI 画面、样式 Token 或文案模板，确保 10 款 App 的二进制 UI 层与视觉交互完全独立，规避 App Store 4.3 Spam 风险。

---

## 2. 包目录结构

```text
EduCoreKit/
├── Package.swift
├── Sources/
│   ├── EduSRS/
│   │   ├── FSRSParameters.swift       # FSRS-6 默认 21 权重参数 & 期望保留率配置
│   │   ├── FSRSCard.swift             # 卡片状态模型（new/learning/review/relearning）
│   │   ├── FSRSScheduler.swift        # 核心调度函数（纯函数，无副作用）
│   │   ├── ReviewLog.swift            # 复习日志模型
│   │   └── StudyMetrics.swift         # 热力图、连续天数、未来 7/30 天到期预测
│   ├── EduStore/
│   │   ├── StoreProductSpec.swift     # 商品元数据（id, kind: lifetime/monthly/yearly/pack）
│   │   ├── EntitlementState.swift     # 解锁状态集合（isPro, unlockedPackIDs）
│   │   ├── StoreEngine.swift          # StoreKit 2 封装（Actor，支持注入 MockBackend）
│   │   └── QuotaGate.swift            # 通用免费额度判定器（按计数/按日/按集合）
│   ├── EduContent/
│   │   ├── ContentManifest.swift      # 数据包版本号、哈希校验、许可声明索引
│   │   ├── BundleContentLoader.swift  # 只读 JSON / JSONL / SQLite 加载与缓存
│   │   └── AtomicJSONStore.swift      # 原子化本地用户状态持久化
│   ├── EduAudio/
│   │   ├── YINPitchDetector.swift     # 纯 Swift YIN 基频估计（支持 65Hz–1100Hz 人声/钢琴）
│   │   ├── PitchMath.swift            # Hz <-> MIDI <-> 音名 <-> 音分偏差换算
│   │   └── SynthToneGenerator.swift   # AVAudioEngine 谐波合成/ADSR 包络工具
│   ├── EduPDF/
│   │   ├── PDFPageSpec.swift          # A4 / US Letter 尺寸与页边距定义
│   │   ├── PDFCanvasBuilder.swift     # CoreGraphics 多页 PDF 渲染与 Data 输出
│   │   └── GridPrimitives.swift       # 田字格/米字格/回宫格/表格线绘制原语
│   └── EduGeo/
│       ├── GeoModels.swift            # GeoFeature, GeoPolygon(outer + holes), GeoBBox
│       ├── GeoJSONDecoder.swift       # 轻量 GeoJSON/简化多边形解码器
│       ├── GeoProjection.swift        # Equirectangular / WebMercator / NaturalEarth 近似投影
│       └── GeoHitTester.swift         # BBox 预筛 + Ray-Casting 点选命中（含邻近容差）
└── Tests/
    ├── EduSRSTests/
    ├── EduStoreTests/
    ├── EduContentTests/
    ├── EduAudioTests/
    ├── EduPDFTests/
    └── EduGeoTests/
```

---

## 3. 各模块核心接口规格

### 3.1 `EduSRS`（MIT 算法自研实现，参考 `ts-fsrs` 数学公式）

```swift
public enum FSRSRating: Int, Codable, Sendable, CaseIterable {
    case again = 1, hard = 2, good = 3, easy = 4
}

public enum FSRSState: Int, Codable, Sendable {
    case new = 0, learning = 1, review = 2, relearning = 3
}

public struct FSRSCard: Codable, Sendable, Equatable {
    public var id: String
    public var due: Date
    public var stability: Double
    public var difficulty: Double
    public var elapsedDays: Int
    public var scheduledDays: Int
    public var reps: Int
    public var lapses: Int
    public var state: FSRSState
    public var lastReview: Date?
}

public struct FSRSScheduler: Sendable {
    public let parameters: FSRSParameters
    public init(parameters: FSRSParameters = .defaultFSRS6)

    /// 一次性计算四个评分对应的下一状态，用于 UI 展示各按钮预览间隔（如 10m / 1d / 4d / 9d）
    public func preview(card: FSRSCard, now: Date) -> [FSRSRating: (card: FSRSCard, log: FSRSReviewLog)]
    public func review(card: FSRSCard, rating: FSRSRating, now: Date) -> (card: FSRSCard, log: FSRSReviewLog)
    public func retrievability(card: FSRSCard, now: Date) -> Double
}
```

- **算法要求**：实现完整 FSRS-6 遗忘曲线 $R(t, S) = (1 + \text{factor} \cdot t / S)^{-w_{20}}$、难度均值回归、短期复习（same-day review）更新公式，并支持自定义 `requestRetention`（默认 `0.9`）与 `maximumInterval`（默认 `36500` 天）。
- **统计工具 `StudyMetrics`**：输入 `[FSRSReviewLog]` 与 `[FSRSCard]`，纯函数输出：
  - 过去 365 天每日复习次数热力图 `[DateComponents: Int]`
  - 当前连续学习天数（Streak）与最长连续天数
  - 未来 30 天每日到期预测柱状数据 `[Int]`

### 3.2 `EduStore`（StoreKit 2 状态机）

```swift
public enum StoreProductKind: String, Codable, Sendable {
    case lifetime
    case subscriptionMonthly
    case subscriptionYearly
    case nonConsumablePack
}

public struct StoreProductDescriptor: Sendable, Hashable {
    public let id: String
    public let kind: StoreProductKind
    public let grantsPro: Bool
}

public struct EntitlementSnapshot: Codable, Sendable, Equatable {
    public var isPro: Bool
    public var activeProductIDs: Set<String>
    public var lastVerifiedAt: Date?
}
```

- 启动时监听 `Transaction.updates`，实时刷新 `EntitlementSnapshot`。
- 权益快照持久化到 `UserDefaults`（带轻量签名或本地缓存），保证无网/飞行模式下已买断用户仍立即可用，不误弹付费墙。
- 提供 `MockStoreBackend` 供单元测试和 SwiftUI Preview 使用。

### 3.3 `EduContent`（离线内容管线）

- `ContentManifest`：记录 `packId`, `version`, `itemCount`, `sha256`, `licenseSummary`。
- `BundleContentLoader`：支持从 `Bundle.main` / `Bundle.module` 解码 `.json` / `.jsonl`（按行懒加载，适合 9,000 汉字数据避免启动一次性峰值内存）以及只读打开 `.sqlite` 数据库。
- `AtomicJSONStore`：所有写入先写临时文件再 `replaceItemAt`，防止 App 强杀导致学习进度损坏。

### 3.4 `EduAudio`（音高与合成基础）

- `YINPitchDetector`：
  - 输入：`samples: [Float]`（推荐帧长 2048，采样率 44100Hz 或 48000Hz），`minFreq: Double = 65`（C2），`maxFreq: Double = 1100`（C#6），`threshold: Float = 0.15`。
  - 流程：差分函数 $d(\tau)$ → 累积均值归一化差分函数 CMND $d'(\tau)$ → 绝对阈值寻找首个极小值 → 抛物线插值精细周期估算 → RMS 能量门限降噪（静音过滤）。
  - 输出：`PitchEstimate(frequencyHz: Double, midiNote: Int, centsOffset: Double, confidence: Double)`。
- `SynthToneGenerator`：基于 `AVAudioEngine` + `AVAudioSourceNode` 生成多谐波衰减波形（类钢琴 ADSR 包络），彻底规避第三方音频采样版权风险。

### 3.5 `EduPDF`（矢量 PDF 生成）

- 使用 `CGContext` 矢量绘制，保证 A4 打印锐利不糊（支持 595.2 × 841.8 pt A4 与 612 × 792 pt Letter）。
- 提供可组合原语：`drawTianGrid`（田字格）、`drawMiGrid`（米字格）、`drawHeaderFooter`、`drawProgressBar`、`drawKeyValueGrid`，供墨字字帖与诗芽/墨字家长周报复用。

### 3.6 `EduGeo`（离线矢量地图命中）

- 解析精简 GeoJSON（单几何 `Polygon` 与多几何 `MultiPolygon`），预处理每个 Feature 的外接矩形 `GeoBBox`（处理跨 ±180° 经度拆分为东西两框）。
- `hitTest(lon: Double, lat: Double, toleranceDegrees: Double) -> [String]`：
  1. 先做 `GeoBBox` 过滤；
  2. 执行射线法（Ray-Casting）并排除内环（holes，如莱索托在南非内部）；
  3. 若未精确命中（如小岛国/微国），按距离质心/边界的容差 `toleranceDegrees` 兜底匹配最近目标，显著提升手指点选体验。

---

## 4. 开源合规说明

`EduCoreKit` 全部为自研 Swift 代码：
- `EduSRS` 参考公开学术论文及 `open-spaced-repetition/ts-fsrs`（MIT）数学公式自行用 Swift 重写，在 `EduCoreKit/NOTICE` 保留公式来源署名。
- `EduAudio` YIN 算法依据 Alain de Cheveigné & Hideki Kawahara (2002) 公开论文实现，无外部受限代码。
- 禁止在 `EduCoreKit` 中引入任何 GPL / AGPL / OSL / CC-BY-NC 依赖。
