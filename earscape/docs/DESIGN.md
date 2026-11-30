# 耳界 (Earscape) · 产品与技术详细设计方案

> **版本**：v1.0（Wave 2）
> **Bundle ID**：`com.hanwang.earscape` ｜ **Team ID**：`QY29J9ZMPU`
> **目标平台**：iOS 17.0+（iPhone & iPad）｜ **语言**：Swift 6.0（Strict Concurrency）
> **工程管理**：XcodeGen（`project.yml`）｜ **共享底座**：`../EduCoreKit`（`EduStore`, `EduContent`, `EduAudio`）

---

## 1. 产品定位与核心循环

### 1.1 产品定位

**耳界 (Earscape)** 是一款面向音乐艺考生、乐器学习者（钢琴/吉他/弦乐/声乐）及音乐制作人的**高颜值模拟硬件控制台风格视唱练耳与识谱训练器**（App Store 主分类 `Music`，副分类 `Education`）。传统练耳 App 普遍界面陈旧、音色刺耳且缺少精准实时视唱反馈；Earscape 将「精密音频测量仪表」与「每日 5 分钟游戏化训练」融为一体：

- **听得准**：基于 `AVAudioEngine` + `EduAudio.SynthToneGenerator` 实时多谐波合成温润钢琴音色，覆盖纯一至纯八度音程、7 类三/七和弦与 8 类常用音阶/教会调式。
- **唱得稳**：内置 `EduAudio.YINPitchDetector` + 中值抗噪滤波，实时追踪人声基频并在琥珀/薄荷绿精密 LED 音分表盘上展示偏移（精度 `±2¢`），持续唱准 0.6 秒即绿色锁定通过。
- **读得快**：自研纯 SwiftUI 矢量五线谱渲染器（高音谱号、低音谱号、大谱表、升降号与上下加线），既支持屏幕象牙白虚拟键盘，也原生支持 **Core MIDI 外接电钢/MIDI 键盘**低延迟弹奏作答。

### 1.2 核心训练循环

```text
[4-Tab 模拟合成器控制台：听辨 / 视唱 / 识谱 / 档案]
        │
        ├──▶ Tab 1 · 听辨（Ear Training）
        │    合成钢琴弹奏音程/和弦/音阶（上行/下行/和声）
        │    → 四选一硬件按键或虚拟琴键作答 → 立即对比听觉回放
        │
        ├──▶ Tab 2 · 视唱（Sight-Singing Tuner）
        │    先播标准基准音与目标音（或音程模唱）→ 开启麦克风 YIN 实时测频
        │    → 琥珀指针实时追踪音分偏移 → 稳定落入 ±20¢ 区间 0.6s 触发薄荷绿锁定
        │
        ├──▶ Tab 3 · 识谱（Sight-Reading）
        │    五线谱实时生成目标音符（高音/低音/大谱表）
        │    → 点击虚拟钢琴键 或 弹奏外接 Core MIDI 键盘 → 毫秒级判正与连击加速
        │
        └──▶ Tab 4 · 档案（Studio Log）
             每日 5 分钟打卡环、连续天数、各音程/和弦薄弱项热力矩阵、乐手段位
```

### 1.3 v1 范围与明确不做

| 维度 | v1 范围（严格交付） | 明确不做（严禁擅自扩 scope） |
|---|---|---|
| **听辨训练** | 音程（纯一 P1 至纯八 P8 共 13 种，上行/下行/和声）、和弦（大/小/增/减三和弦 + 属七/大七/小七）、音阶（自然大/小、五声大小调、多利亚/弗里吉亚/利底亚/混合利底亚） | 不做复杂四声部和声听写、不做长旋律 Dictation |
| **视唱训练** | 单音模唱、音程模唱、音阶跟唱；YIN 实时基频检测 + 中值抗噪 + 实时音分指针与频率/音名 LED 读数 | 不做人声合唱录混、不做云端声乐评分 |
| **识谱训练** | 自研矢量五线谱（高音/低音/大谱表、临时升降号、上下 3 条加线）、1–2 八度虚拟触控键盘、Core MIDI 外接电钢直连 | 不做受版权保护的曲谱库、不做 MusicXML 乐谱商店 |
| **音频与架构** | 100% 本地合成钢琴音色 + 零外部后端 + 每日 5 分钟打卡与弱项雷达 | 不做视频乐理课、不做多轨 DAW 编曲、不做社区与广告 SDK |

### 1.4 商业与留存 KPI

- **核心指标**：D7 留存 ≥ 22%，订阅转化率 ≥ 3.0%。
- **App Store 分类**：主分类 `Music`，副分类 `Education`。

---

## 2. 专属视觉设计系统与交互规范

### 2.1 视觉哲学：经典模拟硬件合成器与录音棚调音台（Analog Studio Console）

Earscape 致敬 Moog / Teenage Engineering / 经典模拟调音台的精密触感：深邃暖胡桃木机箱底色、磨砂炭黑控制面板、带微光晕的琥珀色 LED 电平表与等宽数码管读数、温润象牙白琴键——**全天候默认深色录音棚美学**（同时兼顾无障碍高对比度），与同产品线其他 9 款 App 形成强烈区分。

### 2.2 色彩系统（`EarscapeTokens.Colors`）

| Token | Hex | 语义用途 |
|---|---|---|
| `walnutChassis` | `#1A1613` | 全局最底层背景（暖胡桃木深底） |
| `consolePanel` | `#26211D` | 模块卡片、音准表外壳、按键底座（面板炭黑） |
| `panelBevel` | `#3A332D` | 1pt 硬件面板微高光边框、五线谱框线 |
| `amberLED` | `#F5A623` | **核心主强调色**：LED 电平表、音准偏移指针、激活 Tab、频率读数 |
| `amberGlow` | `#F5A623` @ 22% | 指针/激活按键微光晕背底 |
| `mintInTune` | `#34D399` | **精准音准绿**：音分落入容差区、答对指示灯、视唱锁定完成 |
| `crimsonPeak` | `#EF4444` | 严重跑调警戒、答错警示灯、麦克风录制激活点 |
| `ivoryKey` | `#F4EFE6` | 虚拟白键、五线谱明亮音符与谱号主体、主文字 |
| `ebonyKey` | `#161412` | 虚拟黑键（带顶面微斜切高光 `#2E2A26`） |
| `mutedLegend` | `#9C9288` | 面板丝印标签、次要说明文字、未点亮 LED 刻度 |

### 2.3 字体排版（`EarscapeTokens.Typography`）

| 角色 | 字体规格 | 场景 |
|---|---|---|
| `ledReadout` | Monospaced, `28pt`, `.bold`, `.monospacedDigit()` | 音准仪表主读数（`A4`、`440.0 Hz · +2¢`） |
| `ledSmall` | Monospaced, `13pt`, `.semibold`, `.monospacedDigit()` | 连击数 `STREAK 08`、每日计时 `04:30 / 05:00`、MIDI 设备状态 |
| `consoleHeading` | System Rounded, `20pt`, `.bold` | 模块标题、题型分组标题 |
| `silkscreenLabel` | System Default, `11pt`, `.semibold`, uppercase, tracking `+1.2` | 硬件丝印风小标签（`INTERVAL` / `CHORD` / `CLEF` / `MIDI IN`） |
| `padButtonTitle` | System Default, `15pt`, `.semibold` | 四选一硬件打击垫按键文字（如「大三度 M3」「属七和弦 Dom7」） |

### 2.4 核心硬件风视觉组件

1. **精密音分表盘（`PitchMeterDialView`）**：
   - 半圆弧形刻度范围 `-50¢` 到 `+50¢`，中央 `±15¢` 标为薄荷绿甜点区，外侧为琥珀刻度；
   - 实时指针采用阻尼弹簧平滑追踪（避免视觉抖动），指针正下方等宽数码管实时显示 `音名 + 八度` 与 `440.0 Hz · +2¢`；
   - 底部附 16 段横向 LED 电平条指示麦克风输入音量（RMS dB），帮助用户直观感知是否离麦太远。
2. **自研矢量五线谱视图（`VectorStaffView`）**：
   - 纯 SwiftUI `Canvas` / `Path` 绘制，清晰锐利无模糊，支持高音谱号（Treble）、低音谱号（Bass）与大谱表（Grand Staff，带左侧大括号）；
   - 自动根据音高绘制精准的符头（椭圆微倾 `-18°`）、符干方向（第三线及以上向下、以下向上）、临时升号 `♯` / 降号 `♭` 与上下加线（Ledger Lines）。
3. **触控虚拟钢琴键盘（`TouchPianoKeyboardView`）**：
   - 象牙白 `#F4EFE6` 白键 + 乌木黑 `#161412` 黑键，支持多点触控与按下微沉压感阴影 + 轻触感反馈；
   - iPhone 默认展示 1.5 个八度（C4–G5，可左右拨档切换八度），iPad 横屏展开完整 2.5 个八度（C3–G5）；外接 Core MIDI 弹奏时对应琴键实时同步亮起琥珀光。

---

## 3. 信息架构与核心页面规格

### 3.1 4-Tab 模拟控制台导航

```text
TabView (定制深炭黑控制台底栏，带琥珀 LED 选中灯点)
 ├── Tab 1: EarTrainingConsoleView（听辨）
 │    ├── 顶部模式切换器（音程 / 和弦 / 音阶）+ 方向胶囊（上行 / 下行 / 和声）+ 免费额度 LED 计数（3/3）
 │    ├── 中央合成器示波/重播面板：超大琥珀「重播」按钮 + 动态简谱/音高波形动画
 │    └── 底部作答区：硬件打击垫网格（4 选 1 / 自定义题集）或切换为虚拟琴键弹奏作答
 │
 ├── Tab 2: SightSingingView（视唱）
 │    ├── 顶部练习类型（单音模唱 / 音程模唱 / 音阶跟唱）+ 音域选择（男低/男高/女低/女高）
 │    ├── 中央 PitchMeterDialView（音分指针 + 等宽 Hz/¢ 读数 + 0.6s 锁定进度环）
 │    ├── 小型参考五线谱（显示目标音符与当前唱到的音高影子）
 │    └── 底部控制条：「播放基准音」按钮 + 主「开始/停止麦判」发光开关
 │
 ├── Tab 3: SightReadingView（识谱）
 │    ├── 顶栏：谱号切换（高音 / 低音 / 大谱表）+ 调号难度（无升降 / 含基础升降号）+ MIDI 连接状态灯（`MIDI READY`）
 │    ├── 中央 VectorStaffView（实时卷动显示当前音符 + 下一音符预览，答对即平滑左移）
 │    └── 底部 TouchPianoKeyboardView（直接点击或用外接 MIDI 键盘弹奏作答）
 │
 └── Tab 4: StudioArchiveView（档案）
      ├── 每日 5 分钟训练能量环 + 连续打卡天数 + 乐手段位徽章
      ├── 音程/和弦正确率热力矩阵（一眼定位最弱音程如「小六度 m6」，点击直接发起专项特训）
      └── 右上角入口 → EarscapeSettingsSheet（A4 基准频率 440/442Hz、音量与混响开关、MIDI 设备选择、订阅管理、开源许可）
```

---

## 4. 技术架构与完整 `project.yml` 模板

### 4.1 目录结构

```text
earscape/
├── AGENTS.md
├── project.yml
├── docs/
│   ├── DESIGN.md
│   └── NOTICE.md
├── Packages/
│   └── EarscapeCore/
│       ├── Package.swift
│       ├── Sources/
│       │   └── EarscapeCore/
│       │       ├── MusicTheory/
│       │       │   ├── PitchNote.swift
│       │       │   ├── MusicalInterval.swift
│       │       │   ├── ChordQuality.swift
│       │       │   ├── ScaleType.swift
│       │       │   └── MusicTheoryGenerator.swift
│       │       ├── Staff/
│       │       │   └── StaffLayoutEngine.swift
│       │       ├── PitchTracking/
│       │       │   └── PitchStabilityFilter.swift
│       │       ├── MIDI/
│       │       │   └── MIDIEventParser.swift
│       │       ├── Engines/
│       │       │   ├── EarTrainingEngine.swift
│       │       │   ├── SightSingingEngine.swift
│       │       │   ├── SightReadingEngine.swift
│       │       │   ├── EarscapeQuotaPolicy.swift
│       │       │   └── MusicianRankEngine.swift
│       │       └── Repository/
│       │           └── EarscapeArchiveStore.swift
│       └── Tests/
│           └── EarscapeCoreTests/
│               ├── MusicTheoryTests.swift
│               ├── StaffLayoutEngineTests.swift
│               ├── PitchStabilityFilterTests.swift
│               ├── MIDIEventParserTests.swift
│               ├── TrainingEnginesTests.swift
│               └── QuotaAndArchiveTests.swift
└── Earscape/
    ├── Sources/
    │   ├── App/
    │   │   ├── EarscapeApp.swift
    │   │   └── EarscapeStore.swift
    │   ├── DesignSystem/
    │   │   └── EarscapeTokens.swift
    │   ├── Audio/
    │   │   ├── EarscapeAudioEngine.swift       # AVAudioEngine 合成钢琴 + 麦克风 YIN Tap
    │   │   └── CoreMIDIInputAdapter.swift      # CoreMIDI 外接电钢监听
    │   ├── Components/
    │   │   ├── PitchMeterDialView.swift
    │   │   ├── VectorStaffView.swift
    │   │   └── TouchPianoKeyboardView.swift
    │   └── Features/
    │       ├── EarTraining/EarTrainingConsoleView.swift
    │       ├── SightSinging/SightSingingView.swift
    │       ├── SightReading/SightReadingView.swift
    │       ├── Archive/StudioArchiveView.swift
    │       ├── Paywall/EarscapePaywallView.swift
    │       └── Settings/EarscapeSettingsSheet.swift
    ├── Resources/
    │   ├── Content/
    │   │   ├── manifest.json
    │   │   └── curriculum_presets.json
    │   ├── Assets.xcassets
    │   ├── Localizable.xcstrings
    │   ├── PrivacyInfo.xcprivacy
    │   └── Earscape.storekit
    └── Tests/
        └── EarscapeUITests/
```

### 4.2 完整 `project.yml` 模板

```yaml
name: Earscape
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
  EarscapeCore:
    path: Packages/EarscapeCore

targets:
  Earscape:
    type: application
    platform: iOS
    sources:
      - path: Earscape/Sources
      - path: Earscape/Resources
        excludes:
          - "Earscape.storekit"
    dependencies:
      - package: EarscapeCore
        product: EarscapeCore
      - package: EduCoreKit
        product: EduStore
      - package: EduCoreKit
        product: EduContent
      - package: EduCoreKit
        product: EduAudio
    settings:
      base:
        PRODUCT_BUNDLE_IDENTIFIER: com.hanwang.earscape
        PRODUCT_NAME: Earscape
        INFOPLIST_KEY_CFBundleDisplayName: 耳界
        INFOPLIST_KEY_UILaunchScreen_Generation: YES
        INFOPLIST_KEY_UISupportedInterfaceOrientations_iPhone: UIInterfaceOrientationPortrait
        INFOPLIST_KEY_UISupportedInterfaceOrientations_iPad: "UIInterfaceOrientationPortrait UIInterfaceOrientationPortraitUpsideDown UIInterfaceOrientationLandscapeLeft UIInterfaceOrientationLandscapeRight"
        INFOPLIST_KEY_NSMicrophoneUsageDescription: "耳界需要访问麦克风以实时检测你的视唱音高并显示音分偏移，所有音频仅在设备本地实时分析，不会录音保存或上传。"
        ASSETCATALOG_COMPILER_APPICON_NAME: AppIcon
        ENABLE_PREVIEWS: YES
        STRING_CATALOG_GENERATE_SYMBOLS: YES

schemes:
  Earscape:
    build:
      targets:
        Earscape: all
    run:
      config: Debug
      storeKitConfiguration: Earscape/Resources/Earscape.storekit
    test:
      config: Debug
    profile:
      config: Release
    archive:
      config: Release
```

### 4.3 `Packages/EarscapeCore/Package.swift` 模板

```swift
// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "EarscapeCore",
    platforms: [
        .iOS(.v17),
        .macOS(.v14)
    ],
    products: [
        .library(name: "EarscapeCore", targets: ["EarscapeCore"])
    ],
    dependencies: [
        .package(path: "../../../EduCoreKit")
    ],
    targets: [
        .target(
            name: "EarscapeCore",
            dependencies: [
                .product(name: "EduStore", package: "EduCoreKit"),
                .product(name: "EduContent", package: "EduCoreKit"),
                .product(name: "EduAudio", package: "EduCoreKit")
            ]
        ),
        .testTarget(
            name: "EarscapeCoreTests",
            dependencies: ["EarscapeCore"]
        )
    ]
)
```

---

## 5. 核心算法与引擎详细规格

### 5.1 十二平均律乐理引擎（`MusicTheoryGenerator`）

参考 `cemolcay/MusicTheory`（MIT）与 `tonaljs/tonal`（MIT）的乐理规则，以纯 Swift 6 `Sendable` 值类型独立实现，无第三方包版本漂移风险：

```swift
public enum PitchClass: Int, Codable, Sendable, CaseIterable {
    case c = 0, cSharp, d, dSharp, e, f, fSharp, g, gSharp, a, aSharp, b
}

public struct PitchNote: Codable, Sendable, Hashable, Comparable {
    public let midi: Int // 0...127, C4 = 60, A4 = 69
    public func frequencyHz(a4Reference: Double = 440.0) -> Double {
        a4Reference * pow(2.0, Double(midi - 69) / 12.0)
    }
}

public enum MusicalInterval: Int, Codable, Sendable, CaseIterable {
    case unison = 0, minorSecond = 1, majorSecond = 2, minorThird = 3, majorThird = 4
    case perfectFourth = 5, tritone = 6, perfectFifth = 7, minorSixth = 8, majorSixth = 9
    case minorSeventh = 10, majorSeventh = 11, octave = 12
}

public enum ChordQuality: String, Codable, Sendable, CaseIterable {
    case majorTriad          // [0, 4, 7]
    case minorTriad          // [0, 3, 7]
    case augmentedTriad      // [0, 4, 8]
    case diminishedTriad     // [0, 3, 6]
    case dominantSeventh     // [0, 4, 7, 10]
    case majorSeventh        // [0, 4, 7, 11]
    case minorSeventh        // [0, 3, 7, 10]
}

public enum ScaleType: String, Codable, Sendable, CaseIterable {
    case major               // [0, 2, 4, 5, 7, 9, 11, 12]
    case naturalMinor        // [0, 2, 3, 5, 7, 8, 10, 12]
    case majorPentatonic     // [0, 2, 4, 7, 9, 12]
    case minorPentatonic     // [0, 3, 5, 7, 10, 12]
    case dorian              // [0, 2, 3, 5, 7, 9, 10, 12]
    case phrygian            // [0, 1, 3, 5, 7, 8, 10, 12]
    case lydian              // [0, 2, 4, 6, 7, 9, 11, 12]
    case mixolydian          // [0, 2, 4, 5, 7, 9, 10, 12]
}
```

### 5.2 视唱实时音高抗噪滤波与锁定判定器（`PitchStabilityFilter`）

`EduAudio.YINPitchDetector` 每帧输出瞬时 `PitchEstimate(frequencyHz, midiNote, centsOffset, confidence)`，真实麦克风环境容易受到换气声、倍频跳变（Octave Jump）和背景噪点干扰。`PitchStabilityFilter` 在核心包中负责稳定平滑：

```swift
public struct SmoothedPitchFrame: Sendable, Equatable {
    public let frequencyHz: Double
    public let midiNote: Int
    public let centsOffset: Double       // [-50, +50]
    public let isTargetMatched: Bool     // 是否处于目标音容差内（支持允许八度等音或严格同八度）
    public let lockProgress: Double      // [0.0, 1.0]，连续唱准达标计时进度
    public let isLocked: Bool            // lockProgress >= 1.0，判定本音唱准通过
}

public struct PitchStabilityFilter: Sendable {
    public let windowSize: Int            // 默认 5 帧中值滤波窗口（约 110ms，消除单帧倍频毛刺）
    public let confidenceThreshold: Double // 默认 0.82（低于阈值视为静音或气声丢弃）
    public let toleranceCents: Double     // 默认 ±22¢（专业档可调至 ±12¢）
    public let requiredHoldSeconds: Double // 默认 0.60s 持续稳定即判定锁定

    public mutating func ingest(_ estimate: PitchEstimate?, targetMIDI: Int, deltaTime: Double) -> SmoothedPitchFrame?
}
```

- **抗抖动规则**：
  - 对最近 `windowSize = 5` 个有效 `frequencyHz` 取中位数，彻底滤除瞬时八度跳变；
  - 若期间出现不超过 `0.12s` 的短暂置信度跌落（如微弱换气颤音），`lockProgress` 按 `0.5x` 温和衰减而非瞬间归零，大幅提升真人跟唱流畅度。

### 5.3 五线谱矢量排版计算器（`StaffLayoutEngine`）

将任意 `MIDI` 音符与谱号（`Clef: .treble / .bass / .grand`）转换为纯数学坐标系（以「半间 step」为单位，其中五线谱底线 = `0`，第二线 = `2`，第三线 = `4`，第四线 = `6`，顶线 = `8`），供 SwiftUI `VectorStaffView` 无脑绘制：

```swift
public enum ClefType: String, Codable, Sendable, CaseIterable {
    case treble, bass, grand
}

public enum AccidentalKind: String, Codable, Sendable {
    case none, sharp, flat
}

public struct StaffNotePlacement: Sendable, Equatable {
    public let assignedClef: ClefType     // 大谱表时 MIDI >= 60 分配 .treble，MIDI < 60 分配 .bass
    public let diatonicStep: Int          // 相对于所在谱表底线的自然音阶步数（高音谱底线 E4 = 0；低音谱底线 G2 = 0）
    public let accidental: AccidentalKind // 默认采用常用记谱法（升号系或降号系可配）
    public let ledgerLineSteps: [Int]     // 需要绘制的加线位置列表（如高音谱 C4 -> [-2]，A5 -> [10]）
    public let stemDirectionUp: Bool      // diatonicStep < 4 向上，>= 4 向下
}

public struct StaffLayoutEngine: Sendable {
    public static func layout(midi: Int, clef: ClefType, preferFlats: Bool = false) -> StaffNotePlacement
}
```

### 5.4 Core MIDI 字节解析器（`MIDIEventParser`）

将底层 Core MIDI `MIDIEventList` / Legacy `MIDIPacket` 字节流在纯逻辑包中解析为强类型事件，便于 macOS 单元测试覆盖：

```swift
public enum MIDIKeyEvent: Sendable, Equatable {
    case noteOn(channel: UInt8, midiNote: Int, velocity: UInt8)
    case noteOff(channel: UInt8, midiNote: Int)
}

public struct MIDIEventParser: Sendable {
    /// 支持 MIDI 1.0 3-byte Channel Voice 消息；按规范将 NoteOn 且 velocity == 0 归一为 .noteOff
    public static func parse(bytes: [UInt8]) -> [MIDIKeyEvent]
}
```

### 5.5 实时合成钢琴音色架构（App 层 `EarscapeAudioEngine`）

- 底层组合 `AVAudioEngine` + `EduAudio.SynthToneGenerator`（实时多谐波振荡器：基频 `1.0` + 2 次谐波 `0.42` + 3 次谐波 `0.18` + 4 次谐波 `0.08` + 轻微高次泛音瞬态起振，配合快速起音 `Attack 8ms`、自然指数衰减 `Decay 1.2s`、平滑释音 `Release 180ms`）+ `AVAudioUnitReverb`（`.mediumRoom`, `wetDryMix = 14%`），听感温润如立式钢琴，**完全零采样文件、零版权风险**。
- 复音能力：支持最多 6 声部同时发声（完整覆盖七和弦 + 自由弹奏），动态增益缩放 `1 / sqrt(activeVoices)` 防削波失真。
- 音频会话：默认 `.playback`；进入「视唱」开始监听时按需切换 `.playAndRecord`（`[.defaultToSpeaker, .allowBluetoothA2DP]`），并在播放基准音时短暂停检 `YINPitchDetector`（避免扬声器声漏触发自检误判）。

---

## 6. Swift 数据模型与离线内容管线规格

### 6.1 核心 Swift 数据模型（`Packages/EarscapeCore`）

```swift
public enum TrainingDomain: String, Codable, Sendable, CaseIterable {
    case intervalEar
    case chordEar
    case scaleEar
    case sightSinging
    case sightReading
}

public struct TrainingSessionRecord: Identifiable, Codable, Sendable, Equatable {
    public let id: UUID
    public let domain: TrainingDomain
    public let completedAt: Date
    public let durationSeconds: Int
    public let totalQuestions: Int
    public let correctQuestions: Int
    public let maxStreak: Int
    public let itemOutcomes: [String: ItemAccuracyDelta] // 如 "interval_m6": (+1 correct / +2 total)
}

public struct DailyCheckInRecord: Codable, Sendable, Equatable {
    public let dateKey: String            // "2026-11-30" (本地自然日)
    public var practicedSeconds: Int      // 目标 300 秒（每日 5 分钟）
    public var freeSetsConsumed: Int      // 当日免费组数消耗计数（上限 3）
}

public struct EarscapeArchiveState: Codable, Sendable, Equatable {
    public var totalXP: Int
    public var currentStreakDays: Int
    public var longestStreakDays: Int
    public var a4ReferenceHz: Double      // 默认 440.0（支持 438–444 Hz 调音台习惯）
    public var dailyRecords: [String: DailyCheckInRecord]
    public var itemStats: [String: ItemAccuracySummary] // 用于档案 Tab 弱项热力矩阵
    public var recentSessions: [TrainingSessionRecord]
}
```

### 6.2 离线内容与持久化

- `curriculum_presets.json` 通过 `EduContent.BundleContentLoader` 加载内置阶梯练习组合（如「基础音程入门：P1/M3/P5/P8」「艺考全音程」「流行爵士七和弦」「高音谱号中央 C 周边」），启动时经 `ContentManifest` 校验版本与哈希。
- 用户档案 `EarscapeArchiveState` 通过 `EduContent.AtomicJSONStore` 原子写入 `Application Support/earscape_archive.json`，支持 100% 离线使用。

---

## 7. StoreKit 2 变现与免费额度方案

### 7.1 商品矩阵（`Earscape.storekit`）

| Product ID | `StoreProductKind` | `grantsPro` | 价格（CN / US） | 权益说明 |
|---|---|---|---|---|
| `com.hanwang.earscape.pro.monthly` | `.subscriptionMonthly` | `true` | ¥25 / $4.99（按月自动续期） | 解锁无限练习组数、全 13 音程、全三/七和弦、全音阶/调式、视唱实时麦判、低音/大谱表识谱与 Core MIDI 键盘支持 |
| `com.hanwang.earscape.pro.yearly` | `.subscriptionYearly` | `true` | ¥128 / $24.99（按年自动续期，首推标注省 57%） | 同 Pro 全部权益 |
| `com.hanwang.earscape.pro.lifetime` | `.lifetime` | `true` | ¥298 / $49.99（一次性高价买断） | 终身解锁全部 Pro 权益，无需续费 |

### 7.2 免费额度策略（`EarscapeQuotaPolicy` → `EduStore.QuotaGate`）

- **免费用户每日额度**：
  - 每日 **3 组完整练习**（每组 10 题，本地自然日 00:00 自动重置）；
  - 免费范围覆盖：**基础音程听辨**（纯一、大二度、大三度、纯四度、纯五度、纯八度上行）与 **高音谱号基础识谱**（C4–G5 无升降号）；
  - 虚拟钢琴键盘始终开放自由试音（零阻断体验合成器手感）。
- **订阅/买断解锁（`entitlement.isPro == true`）**：
  - 取消每日 3 组上限；
  - 开放全部 13 种音程（含下行与和声）、全部 7 类三/七和弦、8 类音阶/教会调式、**视唱麦克风实时 YIN 判音**、低音谱号/大谱表/升降号识谱、**Core MIDI 外接电钢支持**与档案薄弱项专项特训。
- **订阅合规（Guideline 3.1.2）**：
  - Paywall 页面明确清晰展示月/年价格、续期周期、取消方式，并提供「恢复购买」「隐私政策」「使用条款（Apple 标准 EULA）」链接。

---

## 8. 隐私权限与审核合规

### 8.1 权限申请策略（Guideline 5.1.1）

| 权限 Key | 用途 | 触发时机 | 拒绝后降级策略 |
|---|---|---|---|
| `NSMicrophoneUsageDescription` | 视唱练习实时 YIN 基频分析 | **仅在用户进入「视唱」Tab 并首次点击开始监听时触发** | 清晰展示前往系统设置指引，不阻断听辨、识谱、档案与虚拟琴键 |

- **无需网络、无需账号、无录音文件持久化、无 ATT 追踪、无广告 SDK**。
- Core MIDI 通过系统标准 USB/Bluetooth MIDI 框架读取，无需额外部署第三方驱动。

### 8.2 `PrivacyInfo.xcprivacy` 声明

- `NSPrivacyTracking`: `false`
- `NSPrivacyTrackingDomains`: `[]`
- `NSPrivacyCollectedDataTypes`: `[]`
- `NSPrivacyAccessedAPITypes`: 仅声明 `NSPrivacyAccessedAPICategoryUserDefaults`（`CA92.1`）。

### 8.3 音频版权与 App Store 4.2 / 4.3 核查

1. **零版权音频样本**：所有乐器声音由 `AVAudioEngine` 数学合成，无任何商业 Piano Sample / SoundFont，彻底杜绝版权下架风险。
2. **4.3 差异化**：主分类投放 `Music`；独家深胡桃木模拟合成器控制台视觉、精密音分指针表盘、纯矢量五线谱与 Core MIDI 硬件联动，具备鲜明专业工具辨识度。

---

## 9. Codex 里程碑与单元测试用例清单

### 9.1 里程碑计划

| 里程碑 | 目标交付 | 验收标准 |
|---|---|---|
| **M0 · 工程骨架** | `project.yml`、`Packages/EarscapeCore`、`Earscape.storekit`、`PrivacyInfo.xcprivacy` | `xcodegen generate`、`swift test`、`xcodebuild` 0 错误 |
| **M1 · 乐理与五线谱核心** | `PitchNote`、`MusicalInterval`、`ChordQuality`、`ScaleType`、`MusicTheoryGenerator`、`StaffLayoutEngine` | 全乐理公式与高/低/大谱表排版单测全绿 |
| **M2 · 视唱滤波、MIDI 与练习状态机** | `PitchStabilityFilter`、`MIDIEventParser`、三模块练习引擎、`EarscapeQuotaPolicy`、`EarscapeArchiveStore` | `swift test` 覆盖率 ≥ 85% |
| **M3 · 合成音、YIN 监听与 4-Tab 控制台** | `EarscapeAudioEngine`（多谐波合成 + YIN Tap）、`CoreMIDIInputAdapter`、`PitchMeterDialView`、`VectorStaffView`、`TouchPianoKeyboardView`、4-Tab 页面 | iPhone & iPad 模拟器流畅构建运行，无并发告警 |
| **M4 · StoreKit 2 订阅/买断与打卡档案** | `EarscapePaywallView`（月/年/买断）、每日 5 分钟打卡环、弱项热力矩阵、`EarscapeSettingsSheet`（含 `NOTICE.md`） | 本地 `.storekit` 订阅、续期、买断、恢复与每日 3 组额度流全通 |
| **M5 · 真机声学调优与审核自检** | 麦克风防声漏闭环验证、MIDI 模拟器/设备事件验证、中英文 `Localizable.xcstrings`、订阅合规检查 | 全部测试与合规检查 100% 通过 |

### 9.2 `Packages/EarscapeCore` 必写单元测试用例清单

1. **`MusicTheoryTests`**：
   - `testA4AndC4FrequencyAccuracy`：验证 `MIDI 69` 在 `a4Reference = 440.0` 时精确等于 `440.0 Hz`，`MIDI 60` 约 `261.6256 Hz`（误差 `< 1e-4`）。
   - `testAllThirteenIntervalsSemitoneSpan`：验证 `P1 (0)` 到 `P8 (12)` 生成音符差值与上下行顺序完全准确。
   - `testAllSevenChordQualitiesNotes`：验证 C 大/小/增/减三和弦与属七/大七/小七和弦生成的 MIDI 序列精确匹配（如 Cmaj7 = `[60, 64, 67, 71]`，C7 = `[60, 64, 67, 70]`）。
   - `testAllEightScaleIntervals`：验证自然大调、自然小调、五声与多利亚等 8 种音阶半音结构与终音八度闭合。
2. **`StaffLayoutEngineTests`**：
   - `testTrebleClefMiddleCNeedsOneBottomLedgerLine`：高音谱号 `MIDI 60 (C4)` 返回 `diatonicStep == -2`、`ledgerLineSteps == [-2]`、`stemDirectionUp == true`。
   - `testBassClefMiddleCNeedsOneTopLedgerLine`：低音谱号 `MIDI 60 (C4)` 返回 `diatonicStep == 10`、`ledgerLineSteps == [10]`、`stemDirectionUp == false`。
   - `testGrandStaffSplitsAtMiddleC`：大谱表下 `MIDI 59 (B3)` 分配至 `.bass`，`MIDI 60 (C4)` 分配至 `.treble`。
   - `testAccidentalPreferenceSharpVsFlat`：`MIDI 61` 在 `preferFlats == false` 时为 `C♯`，在 `preferFlats == true` 时为 `D♭`。
3. **`PitchStabilityFilterTests`**：
   - `testMedianFilterRejectsSingleOctaveSpike`：连续喂入 4 帧 `440 Hz` + 1 帧 `880 Hz` 噪声尖峰，输出平滑频率保持约 `440 Hz` 不跳变。
   - `testSustainedInTuneLocksAfterRequiredHoldTime`：持续输入 `A4 ±5¢` 共 `0.65s`，验证 `isLocked` 从 `false` 变为 `true` 且 `lockProgress == 1.0`。
   - `testOutOfTuneDoesNotLock`：输入偏高 `+38¢`，验证 `isTargetMatched == false` 且 `isLocked == false`。
4. **`MIDIEventParserTests`**：
   - `testParsesNoteOnAndVelocityZeroAsNoteOff`：输入 `[0x90, 0x3C, 0x64, 0x90, 0x3C, 0x00]`，解析为 `.noteOn(channel: 0, midiNote: 60, velocity: 100)` 与 `.noteOff(channel: 0, midiNote: 60)`。
   - `testParsesStandardNoteOff`：输入 `[0x80, 0x45, 0x40]` 解析为 `.noteOff(channel: 0, midiNote: 69)`。
5. **`TrainingEnginesTests`**：
   - `testEarTrainingDeterministicQuestionAndEvaluation`：固定种子 RNG 生成题目，验证正确作答更新连击与统计，错答归零连击并记录薄弱项。
   - `testSightReadingAcceptsExactPitchMatch`：验证虚拟键盘/MIDI 传入正确 MIDI 音符立即推进下一音符。
6. **`QuotaAndArchiveTests`**：
   - `testFreeUserLimitedToThreeSetsPerDayAndResetsNextDay`：验证免费用户第 1–3 组放行、第 4 组拦截，跨自然日后额度重置为 3；Pro 用户无限放行。
   - `testFreeUserBlockedFromSightSingingAndBassClef`：验证免费用户无法进入视唱麦判、低音/大谱表与 MIDI 解锁项，Pro 用户全部放行。
   - `testArchiveAtomicPersistenceRoundTrip`：验证打卡记录、弱项热力统计与 `a4ReferenceHz` 原子读写完全一致。
