# 音标 (Phonix) · 产品与技术详细设计方案

> **版本**：v1.0（Wave 2）
> **Bundle ID**：`com.hanwang.phonix` ｜ **Team ID**：`QY29J9ZMPU`
> **目标平台**：iOS 17.0+（iPhone & iPad）｜ **语言**：Swift 6.0（Strict Concurrency）
> **工程管理**：XcodeGen（`project.yml`）｜ **共享底座**：`../EduCoreKit`（`EduStore`, `EduContent`, `EduAudio`）

---

## 1. 产品定位与核心循环

### 1.1 产品定位

**音标 (Phonix)** 是一款面向中国英语学习者（中小学、大学生及成人纠音群体）与海外英语语音入门者的**纯离线可视化发音图解训练器**。市面上大多数音标 App 要么只是静态音标点读表，要么堆砌不准的 AI 打分和广告。Phonix 回到发音教学的本质：

- **看得见**：自绘矢状口腔剖面矢量动画（舌尖/舌面/舌根高度与前后位、硬腭/软腭/齿龈接触点、气流通路、清浊声带振动）+ 正面唇形动画（展唇/圆唇/唇齿轻咬）。
- **听得出**：内置 **60+ 组中国学习者高频易混最小对立对**（如 `/ɪ/` vs `/iː/` `ship/sheep`、`/θ/` vs `/s/` `think/sink`、`/v/` vs `/w/` `vest/west`、`/æ/` vs `/e/` `bad/bed`），通过 A/B 瞬时切换训练耳朵分辨细微音质差异。
- **对得上**：低延迟麦克风跟读录音 + 标准音/自录音**双轨波形胶囊 A/B 一键回放对比**，让学习者不依赖黑盒分数，自己听出差距并立即修正口型。
- **拼得开**：每个音标配 3–5 个高频自然拼读例词，高亮对应字母组合（Grapheme）与重音音节切分。

### 1.2 核心学习循环（6 步沉浸式跟读流）

```text
[48 音标分类矩阵主页]
        │  点击任意音标（免费 12 音标直接进，其余可预览 Step 1-2 或买断解锁）
        ▼
┌────────────────────────────────────────────────────────────────────┐
│ Step 1 · 听音入耳   慢速(0.75x) / 常速(1.0x) 播放标准音 + 清浊标签   │
│ Step 2 · 口腔图解   矢状剖面舌位动画 + 正面唇形 + 声带振动指示        │
│ Step 3 · 最小对立   对比易混音标（如 /θ/ vs /s/）听辨词对 A/B 切换    │
│ Step 4 · 跟读对比   按住/点击录音 → 双轨波形胶囊 → 轮播/单播 A/B 对比 │
│ Step 5 · 拼读拆解   3-5 个高频词音节切分 + 发音字母组合珊瑚红高亮     │
│ Step 6 · 听音小测   4 题快速辨音测验（含本音与易混音）→ 更新掌握度     │
└────────────────────────────────────────────────────────────────────┘
        │  完成结算（掌握度 +1 档，写入本地进度）
        ▼
[返回矩阵主页，该音标胶囊点亮掌握环]
```

### 1.3 v1 范围与明确不做

| 维度 | v1 范围（严格交付） | 明确不做（严禁擅自扩 scope） |
|---|---|---|
| **音标体系** | 完整 48 国际音标（20 元音：12 单元音 + 8 双元音；28 辅音：清浊成对 + 鼻/边/半元音）；支持 **英式 RP (DJ)** 与 **美式 GA (KK)** 一键切换 | 不做国际音标罕见辅音/非英语语言音素（如法语小舌音、吸气音） |
| **口型可视化** | 参数化 SwiftUI `Shape`/`Path` 矢状口腔剖面图解 + 正面唇形图 + 双元音舌位滑动插值动画 + 声带振动波纹 | 不做 3D 写实人头模型、不做真人拍摄口型视频（避免庞大体积与带宽） |
| **纠音方式** | 麦克风本地低延迟录音 + 双轨归一化波形对比条 + A/B 交替自动回放 | **不做 AI 自动纠音评分**（避免云端推理成本、隐私上传与低质量误判） |
| **词汇与拼读** | 每音 3–5 个高频词自然拼读拆解（字母组合高亮 + 音节/重音标示）+ 60+ 组最小对立对 | 不做背单词计划、FSRS 词库、整句/文章口语评测 |
| **教学扩展** | 可选「教师大屏展示模式」（高对比大字排版、双音标并排对比、投屏/iPad 横屏友好） | 不做账号登录、班级云管理、社区打卡、广告 SDK |

### 1.4 商业与留存 KPI

- **核心指标**：D7 留存 ≥ 20%，买断转化率 ≥ 3.0%。
- **包体预算**：总 IPA 安装包 ≤ 35 MB（其中 48 音标 + 最小对立对 AAC/M4A 音频合计 < 25 MB）。
- **App Store 分类**：主分类 `Education`，副分类 `Reference`。

---

## 2. 专属视觉设计系统与交互规范

### 2.1 视觉哲学：语音学手绘线稿图鉴

Phonix 采用**暖纸面教材线稿风（Editorial Phonetics Diagram）**，灵感来自经典语音学教科书的精准解剖线条与双色套印印刷（珊瑚红标识主动发音器官——舌与唇，靛蓝标识发声动力——声带振动与气流）：

- **绝不使用深色科技感、霓虹渐变或传统 4-Tab 底部栏**，在视觉和信息骨架上与同产品线其他 App 彻底区隔。

### 2.2 色彩系统（`PhonixTokens.Colors`）

| Token | 浅色模式 Hex（默认） | 深色模式 Hex | 语义用途 |
|---|---|---|---|
| `canvas` | `#FBF9F5` | `#191715` | 主画布（暖象牙纸底） |
| `surface` | `#F4EFE6` | `#24211E` | 音标卡片底面、步骤卡片容器 |
| `surfaceElevated` | `#FFFFFF` | `#2E2A26` | 弹层、当前激活音标卡片 |
| `inkPrimary` | `#1E1B18` | `#F5F1EB` | 音标符号、标题、主正文 |
| `inkSecondary` | `#665E55` | `#AEA69C` | 分类标签、例词音标标注、说明文字 |
| `diagramStroke` | `#2C2825` | `#DDD6CC` | 口腔剖面线稿外轮廓、腭部/齿部线条 |
| `coralArticulator` | `#E85D4A` | `#F27462` | **核心强调色**：舌体轮廓、嘴唇高亮、拼读字母组合高亮、录音态 |
| `coralSoftFill` | `#E85D4A` @ 14% | `#F27462` @ 20% | 舌体半透明填充、发音焦点高亮底 |
| `indigoVoicing` | `#2B4C7E` | `#6B93D6` | **第二强调色**：浊音标识、声带振动波纹、标准音波形条 |
| `indigoSoftFill` | `#2B4C7E` @ 12% | `#6B93D6` @ 20% | 浊音胶囊底色、气流箭头辅助填充 |
| `unvoicedSlate` | `#7A8694` | `#94A0AE` | 清音标识（无声带振动）、纯气流虚线箭头 |
| `masteryJade` | `#2E8B67` | `#47B087` | 已掌握进度环、辨音测验答对反馈 |
| `hairline` | `#E5DDD0` | `#3A3530` | 细分割线、音标矩阵格子描边 |

### 2.3 字体排版（`PhonixTokens.Typography`）

| 角色 | 字体规格 | 场景 |
|---|---|---|
| `ipaHero` | System Rounded / Charis-compatible Unicode IPA, `44pt`, `.semibold` | 沉浸式卡片顶部超大音标（确保 `/θ/ /ð/ /ʃ/ /ʒ/ /ŋ/ /æ/ /ʌ/ /ɜː/` 完整清晰渲染，无豆腐块） |
| `ipaTile` | System Default（支持完整 IPA 扩展区）, `22pt`, `.medium` | 48 音标矩阵格主符号 |
| `sectionTitle` | System Rounded, `20pt`, `.bold` | 分类标题（长元音 / 短元音 / 双元音 / 爆破音等） |
| `wordDisplay` | System Default, `26pt`, `.semibold`, tracking `+0.5` | 拼读例词与最小对立对大词 |
| `phoneticCaption` | Monospaced / System, `14pt`, `.regular` | 单词完整音标 `/ʃɪp/`、发音要领标签 |
| `microBadge` | System, `11pt`, `.semibold` | `清音` / `浊音` / `RP` / `GA` / `FREE` 胶囊 |

> **IPA 渲染校验要求**：iOS 17 系统字体 SF Pro 完整覆盖 IPA Extensions (`U+0250–U+02AF`) 与组合长音符 `ː` (`U+02D0`)，但需在单元测试和 UI Preview 中显式校验 48 个符号的 Unicode 规范化（统一使用 `U+02D0` `ː` 而非 ASCII 冒号 `:`，统一使用 `ɡ` `U+0261` 或 `g` 一致标准，推荐使用标准 IPA `ɡ` `U+0261`）。

### 2.4 核心组件视觉与动效规范

1. **矢状口腔剖面图（`VocalTractDiagramView`）**：
   - 固定 `280 × 220 pt` 逻辑坐标系（矢量缩放适配 iPhone/iPad）。
   - 静态解剖层（线宽 `1.75pt`，`diagramStroke`）：鼻腔轮廓、上唇、上门齿、齿龈脊（Alveolar Ridge）、硬腭（Hard Palate）、软腭与小舌（Velum/Uvula，鼻音时自动下垂打开鼻腔通道）、咽后壁、下颌与下门齿、声带符号区（喉部位置）。
   - 动态发音层：
     - **舌体曲线**：由参数化贝塞尔曲线实时插值，`coralArticulator` 描边 + `coralSoftFill` 填充；双元音播放时沿起点舌位平滑过渡到终点舌位（`0.65s` easeInOut）。
     - **气流粒子/箭头**：口腔气流（或鼻音时的鼻腔气流）用虚线动画路径展示；塞音（`/p/ /b/ /t/ /d/ /k/ /ɡ/`）展示「先阻断蓄压 → 瞬间爆破释放」两阶段动效。
     - **声带振动指示**：浊音（`isVoiced == true`）在喉部显示 `indigoVoicing` 双层脉冲声波环 + 可选 `UIImpactFeedbackGenerator(.light)` 轻触感模拟声带震动；清音显示静止灰线并标注「声带不振动」。
2. **正面唇形联动图（`LipShapeDiagramView`）**：
   - `96 × 72 pt` 线稿简图，置于口腔剖面右下角或并排，参数化控制嘴角宽度（展唇 vs 圆唇突唇）、上下唇开口度、下唇与上门齿接触状态（唇齿音 `/f/ /v/`）以及舌尖轻露（齿间音 `/θ/ /ð/`）。
3. **双轨波形对比胶囊（`DualWaveformCompareBar`）**：
   - 上轨（`indigoVoicing`）：标准音 48 根垂直胶囊柱，播放时从左至右高亮扫过。
   - 下轨（`coralArticulator`）：用户录音 48 根垂直胶囊柱，录音时实时采样跳动，录完自动裁剪前后静音并归一化峰值高度，便于直观比较时长与重音节奏。
   - 底部 3 颗触控按钮：`播放标准 (A)`、`播放我的 (B)`、`A→B 自动轮播对比`。
4. **音标矩阵格（`PhonemeTileCell`）**：
   - `surface` 卡片底，`hairline` 1pt 描边，右上角显示微小掌握度圆点（未学灰 / 练习中琥珀 / 已掌握 `masteryJade`），锁定音标在右下角显示克制的极细锁图标，绝不用刺眼灰色遮罩破坏版面美感。

---

## 3. 信息架构与核心页面规格

### 3.1 导航骨架（无传统 4-Tab 底栏）

```text
NavigationStack
 ├── Root: PhonemeMatrixHomeView（48 音标分类矩阵主页）
 │    ├── 顶栏：左侧「音标 Phonix」字标 + 右侧「RP/GA 切换胶囊」「易混对直达」「设置」
 │    ├── 顶部概览条：已掌握进度环（X / 48）+ 快捷入口「继续上次：/θ/」+「快速辨音挑战」
 │    ├── 分类矩阵区（分段胶囊过滤：全部 / 元音 20 / 辅音 28 / 易混重点）：
 │    │    ├── 单元音 · 前/中/后（12）
 │    │    ├── 双元音 · 合口/集中（8）
 │    │    └── 辅音 · 清浊配对行（爆破/摩擦/破擦）+ 鼻/边/近音（28）
 │    ├── .fullScreenCover / push → PhonemeLessonFlowView（沉浸式 6 步跟读卡片流）
 │    ├── .sheet → MinimalPairLabView（60+ 组最小对立对专项实验室）
 │    ├── .fullScreenCover → ClassroomBoardView（可选购买：教师大屏双音标教学模式）
 │    ├── .sheet → PhonixPaywallView（买断解锁 + 教室扩展包）
 │    └── .sheet → PhonixSettingsView（口音默认项、自动播放、录音清理、恢复购买、开源许可）
```

### 3.2 核心页面规格

#### 页面 A：`PhonemeMatrixHomeView`（音标矩阵主页）
- **布局**：
  - iPhone：元音 4 列自适应网格，清浊成对辅音按 **「清音 | 浊音」左右成对卡片组** 排列（一眼建立清浊对照认知），独立辅音（`/m/ /n/ /ŋ/ /l/ /r/ /h/ /w/ /j/`）4 列排列。
  - iPad：左侧 65% 展示完整 48 音标全景矩阵，右侧 35% 常驻选中音标的快速口腔预览与「开始 6 步练习」主按钮（支持横屏一屏看全 48 音标）。
- **交互**：
  - **短按**音标格：立即发声试听一次 + 弹出底部轻预览浮条（显示口型关键词 +「进入 6 步跟读」按钮）。
  - **双击**或点浮条「进入跟读」：直接进入 `PhonemeLessonFlowView`。
  - **RP (DJ) / GA (KK) 顶栏切换**：实时切换音标符号显示（例如英式 `/ɒ/` → 美式 `/ɑː/`，英式 `/eə/` → 美式 `/er/`，卷舌 r 化标注提示）与对应口音音频轨道。

#### 页面 B：`PhonemeLessonFlowView`（沉浸式 6 步跟读流）
- **顶部栏**：关闭按钮 + 6 段细线进度条（支持点击已解锁步骤回跳）+ 当前音标与 `RP/GA` 徽标 + 发声复播图标。
- **Step 1 · 听音感知**：超大 IPA 符号、中文发音类比提示（严谨标注「近似但不同之处」，严禁低质谐音梗）、`0.75x 慢速` / `1.0x 常速` 切换播放、声带清浊状态卡。
- **Step 2 · 口腔与唇形图解**：居中 `VocalTractDiagramView` + `LipShapeDiagramView`，下方 3 条结构化要领胶囊（`舌位`、`唇形`、`气流/声带`）；点击「演示动效」重播舌位运动与爆破/摩擦气流；提供「对比常见误区」开关（如练 `/θ/` 时叠加虚线显示中国学习者易错的 `/s/` 舌位）。
- **Step 3 · 最小对立对（Minimal Pairs）**：展示该音标最核心的 2–3 组易混音对（例如学 `/ɪ/` 时对比 `/iː/`：`ship /ʃɪp/` vs `sheep /ʃiːp/`、`live` vs `leave`、`bit` vs `beat`）。支持点击左侧词、右侧词或「连读对比 A → B」，下方简明对比两者的口型关键差异。
- **Step 4 · 麦克风跟读与 A/B 波形对比**：
  - 首次点击录音按钮时检查权限并弹出系统麦克风授权；若被拒，展示清晰引导去「系统设置」开启，同时允许点击「跳过录音继续 Step 5」。
  - 录音最长单次 4 秒（短促清晰防冗余），松手或点击停止后立即在 `DualWaveformCompareBar` 渲染归一化双轨波形。
  - 每次录音自动覆盖当前临时缓冲，支持一键 `A → B` 轮播对照，自评「听起来像了 / 再录一次」。
- **Step 5 · 自然拼读拆解（Phonics Breakdown）**：
  - 3–5 个高频词卡片，每个词按音节切分、标出重音符号、并用 `coralArticulator` 高亮发出该目标音的字母或字母组合（例如 `/iː/`：`sh` + **`ee`** + `p`、`t` + **`ea`** + `ch`、`k` + **`ey`**），点击任意例词即可播放发音。
- **Step 6 · 听音辨音小测（4 题）**：
  - 自动从当前音标及其易混最小对立对中抽取 4 题（盲听音频 → 从 2 选 1 或 4 选 1 中选出正确音标/单词）。
  - 完成后展示本音标掌握结算（如 4/4 → 标记 `mastered`，`< 4` → 标记 `practicing` 并提示易错对），提供「下一个音标」按钮。

#### 页面 C：`MinimalPairLabView`（易混最小对立对实验室）
- 按中国学习者最高频错误分组（`长短元音 6 组`、`咬舌与齿龈 4 组`、`唇齿与双唇 3 组`、`卷舌与边音 3 组`、`清浊尾音 6 组` 等，共 60+ 组词对）。
- 支持「盲听辨音连胜模式」：随机播放词对中的 A 或 B，用户盲选，统计辨音正确率。

#### 页面 D：`ClassroomBoardView`（可选扩展：`pack.classroom`）
- 面向英语教师投屏（AirPlay / HDMI / iPad 横屏）设计的无干扰大屏教学板：
  - 支持任选 2 个音标左右并排展示超大口腔剖面图与唇形图；
  - 隐藏进度条与付费元素，支持大号一键慢速播放与板书高亮。

---

## 4. 技术架构与完整 `project.yml` 模板

### 4.1 目录结构

```text
phonix/
├── AGENTS.md
├── project.yml
├── docs/
│   ├── DESIGN.md
│   └── NOTICE.md
├── Packages/
│   └── PhonixCore/
│       ├── Package.swift
│       ├── Sources/
│       │   └── PhonixCore/
│       │       ├── Models/
│       │       │   ├── Phoneme.swift
│       │       │   ├── AccentSystem.swift
│       │       │   ├── ArticulationSpec.swift
│       │       │   ├── MinimalPair.swift
│       │       │   ├── PhonicsWord.swift
│       │       │   └── PhonemeProgress.swift
│       │       ├── Geometry/
│       │       │   ├── VocalTractGeometry.swift
│       │       │   └── LipShapeGeometry.swift
│       │       ├── AudioAnalysis/
│       │       │   └── WaveformEnvelopeExtractor.swift
│       │       ├── Engines/
│       │       │   ├── MinimalPairQuizEngine.swift
│       │       │   ├── MasteryEvaluator.swift
│       │       │   └── PhonixQuotaPolicy.swift
│       │       └── Repository/
│       │           ├── PhonixContentRepository.swift
│       │           └── PhonixProgressStore.swift
│       └── Tests/
│           └── PhonixCoreTests/
│               ├── ContentIntegrityTests.swift
│               ├── VocalTractGeometryTests.swift
│               ├── WaveformEnvelopeTests.swift
│               ├── MinimalPairQuizEngineTests.swift
│               └── MasteryAndQuotaTests.swift
└── Phonix/
    ├── Sources/
    │   ├── App/
    │   │   ├── PhonixApp.swift
    │   │   └── PhonixStore.swift
    │   ├── DesignSystem/
    │   │   └── PhonixTokens.swift
    │   ├── Audio/
    │   │   ├── PhonixAudioEngine.swift
    │   │   └── SpeechFallbackSpeaker.swift
    │   ├── Components/
    │   │   ├── VocalTractDiagramView.swift
    │   │   ├── LipShapeDiagramView.swift
    │   │   ├── DualWaveformCompareBar.swift
    │   │   └── PhonemeTileCell.swift
    │   └── Features/
    │       ├── MatrixHome/PhonemeMatrixHomeView.swift
    │       ├── LessonFlow/PhonemeLessonFlowView.swift
    │       ├── MinimalPairs/MinimalPairLabView.swift
    │       ├── Classroom/ClassroomBoardView.swift
    │       ├── Paywall/PhonixPaywallView.swift
    │       └── Settings/PhonixSettingsView.swift
    ├── Resources/
    │   ├── Content/
    │   │   ├── manifest.json
    │   │   ├── phonemes_48.json
    │   │   └── minimal_pairs.json
    │   ├── Audio/
    │   │   ├── rp/                     # 48 音标 + 核心词对 M4A (AAC 64kbps mono)
    │   │   └── ga/                     # 美式差异音标与词对 M4A
    │   ├── Assets.xcassets
    │   ├── Localizable.xcstrings
    │   ├── PrivacyInfo.xcprivacy
    │   └── Phonix.storekit
    └── Tests/
        └── PhonixUITests/
```

### 4.2 完整 `project.yml` 模板

```yaml
name: Phonix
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
  PhonixCore:
    path: Packages/PhonixCore

targets:
  Phonix:
    type: application
    platform: iOS
    sources:
      - path: Phonix/Sources
      - path: Phonix/Resources
        excludes:
          - "Phonix.storekit"
    dependencies:
      - package: PhonixCore
        product: PhonixCore
      - package: EduCoreKit
        product: EduStore
      - package: EduCoreKit
        product: EduContent
      - package: EduCoreKit
        product: EduAudio
    settings:
      base:
        PRODUCT_BUNDLE_IDENTIFIER: com.hanwang.phonix
        PRODUCT_NAME: Phonix
        INFOPLIST_KEY_CFBundleDisplayName: 音标
        INFOPLIST_KEY_UILaunchScreen_Generation: YES
        INFOPLIST_KEY_UISupportedInterfaceOrientations_iPhone: UIInterfaceOrientationPortrait
        INFOPLIST_KEY_UISupportedInterfaceOrientations_iPad: "UIInterfaceOrientationPortrait UIInterfaceOrientationPortraitUpsideDown UIInterfaceOrientationLandscapeLeft UIInterfaceOrientationLandscapeRight"
        INFOPLIST_KEY_NSMicrophoneUsageDescription: "音标需要访问麦克风以录制你的跟读发音，仅在设备本地生成对比波形与回放，不会上传任何音频。"
        ASSETCATALOG_COMPILER_APPICON_NAME: AppIcon
        ENABLE_PREVIEWS: YES
        STRING_CATALOG_GENERATE_SYMBOLS: YES

schemes:
  Phonix:
    build:
      targets:
        Phonix: all
    run:
      config: Debug
      storeKitConfiguration: Phonix/Resources/Phonix.storekit
    test:
      config: Debug
    profile:
      config: Release
    archive:
      config: Release
```

### 4.3 `Packages/PhonixCore/Package.swift` 模板

```swift
// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "PhonixCore",
    platforms: [
        .iOS(.v17),
        .macOS(.v14)
    ],
    products: [
        .library(name: "PhonixCore", targets: ["PhonixCore"])
    ],
    dependencies: [
        .package(path: "../../../EduCoreKit")
    ],
    targets: [
        .target(
            name: "PhonixCore",
            dependencies: [
                .product(name: "EduContent", package: "EduCoreKit"),
                .product(name: "EduStore", package: "EduCoreKit"),
                .product(name: "EduAudio", package: "EduCoreKit")
            ]
        ),
        .testTarget(
            name: "PhonixCoreTests",
            dependencies: ["PhonixCore"]
        )
    ]
)
```

---

## 5. 核心算法与引擎详细规格

### 5.1 参数化口腔剖面与唇形几何引擎（`VocalTractGeometry`）

为避免维护 48 张静态大 SVG 且实现**双元音平滑舌位过渡**与**易错音虚线叠加对比**，口腔剖面采用「静态解剖轮廓 + 参数化舌体/软腭/唇形三次贝塞尔曲线生成器」：

```swift
public struct Point2D: Codable, Sendable, Equatable {
    public let x: Double // 归一化 [0, 1]，对应 280x220 画布缩放
    public let y: Double
}

public struct ArticulationPose: Codable, Sendable, Equatable {
    public let tongueHeight: Double      // 0.0 (低 /ɑː/) ~ 1.0 (高 /iː/ /uː/)
    public let tongueBackness: Double    // 0.0 (前 /iː/ /æ/) ~ 1.0 (后 /uː/ /ɔː/)
    public let tongueTipElevation: Double // 0.0 ~ 1.0 (齿龈音/齿间音/卷舌音)
    public let tongueTipProtrusion: Double // 0.0 ~ 1.0 (齿间音 /θ/ /ð/ 舌尖微伸)
    public let lipRounding: Double       // 0.0 (展唇) ~ 1.0 (圆唇突唇)
    public let jawOpenness: Double       // 0.0 (闭) ~ 1.0 (大开)
    public let velumLowered: Bool        // true = 鼻音 (/m/ /n/ /ŋ/)，气流走鼻腔
    public let constrictionZone: ConstrictionZone // bilabial, labiodental, dental, alveolar, postalveolar, palatal, velar, glottal, open
}

public struct VocalTractGeometry: Sendable {
    /// 根据姿态与进度 t ∈ [0, 1]（双元音用于 startPose -> endPose 插值）生成舌体闭合轮廓控制点
    public static func interpolate(from start: ArticulationPose, to end: ArticulationPose?, progress t: Double) -> ArticulationPose
    /// 生成舌背三次贝塞尔段（从舌根 → 舌面最高点 → 舌尖 → 舌底）
    public static func tongueOutlinePoints(for pose: ArticulationPose) -> [Point2D]
    /// 生成气流路径点列（区分口腔通道 vs 鼻腔通道；塞音在 t < 0.45 时截断于阻塞点）
    public static func airflowPath(for pose: ArticulationPose, manner: ArticulationManner, phase: Double) -> [Point2D]
}
```

- **插值公式**：双元音使用平滑 Hermite 曲线 $s(t) = 3t^2 - 2t^3$ 对 `tongueHeight`, `tongueBackness`, `lipRounding`, `jawOpenness` 进行线性插值，保证舌位滑动自然不抖动。
- **边界约束**：舌背最高点自动限制在硬腭/软腭曲线之下（辅音阻塞点除外），由单元测试断言所有 48 个音标生成点均落在 `[0.05, 0.95]` 画布安全区内且不出现 NaN / 自交尖刺。

### 5.2 双轨归一化波形包络提取器（`WaveformEnvelopeExtractor`）

用户跟读录音的原始 PCM 样本往往存在前后静音与音量差异，如果直接画原始振幅会显得细小或错位。`WaveformEnvelopeExtractor` 负责将任意长度的 `[Float]` PCM 转为固定 `barCount = 48` 根视觉对齐的对比柱：

```swift
public struct WaveformEnvelope: Sendable, Equatable {
    public let bars: [Float]          // 固定长度 48，范围 [0.08, 1.0]
    public let trimmedDuration: Double // 裁剪前后静音后的有效发音时长（秒）
    public let peakAmplitude: Float
}

public struct WaveformEnvelopeExtractor: Sendable {
    /// 1. 计算滑动窗口 RMS（每帧 10ms），裁剪首尾低于 noiseFloor (默认 0.025 * peak 或 0.015) 的静音段（各保留 40ms 呼吸余量）
    /// 2. 将有效段等分为 barCount 个桶，每桶取 RMS 值
    /// 3. 对桶序列做峰值归一化与轻度压缩 (pow(x, 0.72))，钳制至 [0.08, 1.0]
    public static func extract(
        samples: [Float],
        sampleRate: Double,
        barCount: Int = 48,
        silenceThreshold: Float = 0.015
    ) -> WaveformEnvelope
}
```

- **体验细节**：若用户未发声（`peakAmplitude < 0.01`），返回 `trimmedDuration = 0` 与全 `0.08` 扁平条，UI 温和提示「未检测到清晰人声，请靠近麦克风重试」。

### 5.3 听音辨音测验与掌握度引擎（`MinimalPairQuizEngine` & `MasteryEvaluator`）

```swift
public struct ListeningQuestion: Identifiable, Sendable, Equatable {
    public let id: String
    public let targetPhonemeID: String
    public let promptAudioKey: String
    public let promptWord: String?        // nil 表示纯音标辨音，非 nil 表示单词辨音
    public let options: [QuizOption]      // 2 选 1（最小对立对）或 4 选 1
    public let correctOptionID: String
}

public enum MasteryLevel: Int, Codable, Sendable, Comparable {
    case unseen = 0
    case familiar = 1     // 完成过步骤 1-5
    case practicing = 2   // 测验正确率 50% - 75%
    case mastered = 3     // 测验 4/4 或累计辨音正确率 >= 85% 且至少 2 次达标
}
```

- **抽题策略**：每音 4 题测验包含：
  - 第 1 题：本音标 vs 最易混音标的纯音标 2 选 1；
  - 第 2–3 题：本音标所属最小对立对的单词 2 选 1（随机抽选目标音或干扰音，防用户无脑全选本音）；
  - 第 4 题：4 选 1 综合辨音（本音 + 1 个易混音 + 2 个同大类干扰音）。
- 所有随机抽题接受可注入 `RandomNumberGenerator`，保证单元测试 100% 确定性。

### 5.4 低延迟录音与音频会话协调（App 层 `PhonixAudioEngine`）

- 播放标准音与最小对立对时使用 `.playback`（或切换跟读页时预配置 `.playAndRecord`，选项 `[.defaultToSpeaker, .allowBluetooth]`），确保外放声音洪亮不误走听筒。
- 录音格式：本地临时文件 `kAudioFormatLinearPCM`（16kHz / 44.1kHz mono Float32）以便直接读入 `WaveformEnvelopeExtractor`，退出当前卡片立即清理临时 WAV 文件，零持久化残留。
- **音频降级兜底**：优先加载 `Resources/Audio/{rp|ga}/{audioKey}.m4a`；若某扩展示例词暂无真人录音，自动走 `SpeechFallbackSpeaker`（`AVSpeechSynthesizer`，指定 `en-GB` 或 `en-US`，语速 `0.45` 常速 / `0.32` 慢速）。

---

## 6. Swift 数据模型与离线内容管线规格

### 6.1 核心 Swift 数据模型（`Packages/PhonixCore`）

```swift
public enum AccentSystem: String, Codable, Sendable, CaseIterable {
    case rpDJ = "rp_dj"   // 英式 RP（DJ 音标体系，中国教材最常用）
    case gaKK = "ga_kk"   // 美式 GA（KK 音标体系）
}

public enum PhonemeCategory: String, Codable, Sendable, CaseIterable {
    case monophthongLong      // 长元音 (5)
    case monophthongShort     // 短元音 (7)
    case diphthong            // 双元音 (8)
    case plosive              // 爆破音 (6)
    case fricative            // 摩擦音 (10)
    case affricate            // 破擦音 (6: /tʃ/ /dʒ/ /tr/ /dr/ /ts/ /dz/ 或标准 48 体系配置)
    case nasal                // 鼻音 (3)
    case lateralAndApproximant // 边音与近音/半元音 (3: /l/ /r/ /w/ /j/ 依 48 音标标准分类)
}

public struct Phoneme: Identifiable, Codable, Sendable, Equatable {
    public let id: String                      // 如 "v_i_long", "c_theta"
    public let ipaRP: String                   // 英式符号，如 "iː"
    public let ipaGA: String                   // 美式符号，如 "i"
    public let category: PhonemeCategory
    public let isVoiced: Bool
    public let pairedPhonemeID: String?        // 清浊配对 ID，如 "c_theta" <-> "c_eth"
    public let freeTierIncluded: Bool          // 12 个免费核心音标标记为 true
    public let startPose: ArticulationPose
    public let endPose: ArticulationPose?      // 仅双元音非 nil
    public let manner: ArticulationManner
    public let tipTongueZH: String
    public let tipLipsZH: String
    public let tipAirflowZH: String
    public let commonMistakeZH: String         // 中国学习者常见误区说明
    public let commonMistakePhonemeID: String? // 用于 Step 2 叠画误区舌位虚线
    public let audioKeyRP: String
    public let audioKeyGA: String
    public let minimalPairIDs: [String]
    public let phonicsWords: [PhonicsWord]     // 每音 3-5 个
}

public struct PhonicsWord: Identifiable, Codable, Sendable, Equatable {
    public let id: String
    public let word: String                    // "sheep"
    public let ipaRP: String                   // "/ʃiːp/"
    public let ipaGA: String                   // "/ʃip/"
    public let meaningZH: String               // "绵羊"
    public let syllables: [String]             // ["sheep"] 或 ["tea", "cher"]
    public let stressedSyllableIndex: Int      // 0
    public let highlightRanges: [LetterRange]  // 高亮 "ee" -> Range(2..<4)
    public let audioKeyRP: String?
    public let audioKeyGA: String?
}

public struct MinimalPair: Identifiable, Codable, Sendable, Equatable {
    public let id: String                      // "mp_ship_sheep"
    public let groupTag: String                // "长短元音" / "咬舌音" / "唇齿与双唇"
    public let phonemeAID: String
    public let phonemeBID: String
    public let wordA: String
    public let ipaARP: String
    public let ipaAGA: String
    public let meaningAZH: String
    public let audioKeyARP: String
    public let audioKeyAGA: String
    public let wordB: String
    public let ipaBRP: String
    public let ipaBGA: String
    public let meaningBZH: String
    public let audioKeyBRP: String
    public let audioKeyBGA: String
    public let contrastTipZH: String           // "ship 舌位略低短促；sheep 嘴角拉开拉长"
}
```

### 6.2 48 国际音标完整清点（数据构建约束）

为保证国内教学与标准 IPA 完全对齐，`phonemes_48.json` 必须完整包含中国英语教育通用的 **48 个国际音标**：
- **20 元音**：
  - 长元音（5）：`/iː/`, `/ɜː/`, `/ɑː/`, `/ɔː/`, `/uː/`
  - 短元音（7）：`/ɪ/`, `/e/`, `/æ/`, `/ə/`, `/ʌ/`, `/ɒ/`, `/ʊ/`
  - 双元音（8）：`/eɪ/`, `/aɪ/`, `/ɔɪ/`, `/əʊ/`, `/aʊ/`, `/ɪə/`, `/eə/`, `/ʊə/`
- **28 辅音**：
  - 爆破音（6）：`/p/ /b/`, `/t/ /d/`, `/k/ /ɡ/`
  - 摩擦音（10）：`/f/ /v/`, `/θ/ /ð/`, `/s/ /z/`, `/ʃ/ /ʒ/`, `/h/`, `/r/`
  - 破擦音（6）：`/tʃ/ /dʒ/`, `/tr/ /dr/`, `/ts/ /dz/`
  - 鼻音（3）：`/m/`, `/n/`, `/ŋ/`
  - 边音与半元音（3）：`/l/`, `/w/`, `/j/`
- **12 个免费完整体验音标（精选最具代表性与痛点感）**：
  - 元音 6 个：`/iː/`, `/ɪ/`, `/æ/`, `/e/`, `/uː/`, `/aɪ/`（覆盖长短对比、大口/小口、双元音滑动）
  - 辅音 6 个：`/θ/`, `/ð/`, `/s/`, `/z/`, `/v/`, `/w/`（覆盖最易错的咬舌音、唇齿音、清浊对照）

### 6.3 离线内容管线与持久化

- 静态只读内容通过 `EduContent.BundleContentLoader` 加载 `manifest.json`、`phonemes_48.json`、`minimal_pairs.json`（启动时校验 SHA-256 与 48 音标条目数）。
- 用户学习状态 `PhonixUserProgress`（各音标 `MasteryLevel`、辨音历史正确/总次数、首选口音 `AccentSystem`、上次学习音标 ID）通过 `EduContent.AtomicJSONStore` 原子写入 `Application Support/phonix_progress.json`。
- 离线音频压缩规格：单声道 44.1kHz AAC-LC 64kbps `.m4a`，单条音标/单词约 12–25 KB；全部 48 音标（RP+GA）+ 60 组最小对立对音频总计约 6–12 MB，远低于 25 MB 预算。

---

## 7. StoreKit 2 变现与免费额度方案

### 7.1 商品矩阵（`Phonix.storekit`）

| Product ID | `StoreProductKind` | `grantsPro` | 价格（CN / US） | 权益说明 |
|---|---|---|---|---|
| `com.hanwang.phonix.pro.lifetime` | `.lifetime` | `true` | ¥28 / $6.99 | 永久解锁全部 48 国际音标（RP/DJ + GA/KK 双口音）、60+ 组最小对立对实验室与无限跟读对比 |
| `com.hanwang.phonix.pack.classroom` | `.nonConsumablePack` | `false` | ¥38 / $9.99 | 可选扩展：解锁「教师大屏展示模式」（双音标并排对比、投屏无干扰板书模式） |

### 7.2 免费额度判定（`PhonixQuotaPolicy` → `EduStore.QuotaGate`）

- **免费用户**：
  - 12 个精选核心音标享受 **100% 完整 6 步体验**（无次数限制、含口腔动画、最小对立对、无限次录音 A/B 波形对比、拼读拆解与辨音测验）；
  - 其余 36 个音标在主页仍可**试听单音并预览音标卡片**，点击进入完整跟读流时优雅唤起 `PhonixPaywallView`；
  - 最小对立对实验室开放前 10 组核心易混对免费练习。
- **买断用户（`entitlement.isPro == true`）**：全 48 音标 + 全 60+ 最小对立对永久解锁，无订阅续费焦虑。
- **离线容错**：依赖 `EduStore.EntitlementSnapshot` 本地持久化，飞行模式下已买断用户立即可用；设置页与 Paywall 显著位置提供「恢复购买」按钮。

---

## 8. 隐私权限与审核合规

### 8.1 权限申请策略（Guideline 5.1.1）

| 权限 Key | 用途 | 触发时机 | 拒绝后降级策略 |
|---|---|---|---|
| `NSMicrophoneUsageDescription` | 跟读录音生成本地波形对比 | **仅在用户首次点击 Step 4 录音按钮时请求** | 禁用录音按钮并显示去设置开启引导，Step 1/2/3/5/6 全部正常可用 |

- **无账号注册、无网络埋点、无 ATT 追踪、无广告 SDK**。

### 8.2 `PrivacyInfo.xcprivacy` 声明

- `NSPrivacyTracking`: `false`
- `NSPrivacyTrackingDomains`: `[]`
- `NSPrivacyCollectedDataTypes`: `[]`（录音仅在本地内存/临时目录用于即时回放，退出即删，零数据采集与上传）
- `NSPrivacyAccessedAPITypes`: 仅声明 `NSPrivacyAccessedAPICategoryUserDefaults`（原因 `CA92.1`：保存本地口音偏好与 `EduStore` 权益缓存）。

### 8.3 版权与 App Store 4.2 / 4.3 合规核查

1. **音频零侵权**：
   - 所有内置 M4A 音频必须为团队自录真人音频或已获明确商业可分发授权/CC0（如 Mozilla Common Voice CC0 校对片段）的音频；严禁从牛津、剑桥、有道、百度词典等抓取任何 MP3。
   - 开发与 CI 阶段允许使用 `AVSpeechSynthesizer` 或本地合成占位音完成工程闭环，上架前替换为正式录制包并在 `manifest.json` 校验哈希。
2. **4.3 差异化**：专属暖象牙线稿口腔解剖美学 + 无底栏矩阵沉浸流 + 参数化矢量舌位动画，与同产品线其他 9 款 App 零视觉雷同。
3. **2.5.2 合规**：纯只读 JSON 与 M4A 音频资源，无任何脚本或动态代码下发。

---

## 9. Codex 里程碑与单元测试用例清单

### 9.1 里程碑计划

| 里程碑 | 目标交付 | 验收标准 |
|---|---|---|
| **M0 · 工程骨架** | `project.yml`、`Packages/PhonixCore/Package.swift`、`Phonix.storekit`、`PrivacyInfo.xcprivacy`、空壳入口 | `xcodegen generate` 成功，`swift test` 与 `xcodebuild` 0 错误 |
| **M1 · 48 音标内容库** | 完整 `phonemes_48.json`（48 音标含 RP/GA、口腔参数、例词）+ `minimal_pairs.json`（60+ 组）+ `PhonixContentRepository` | 数据完整性校验测试全绿 |
| **M2 · 核心纯逻辑引擎** | `VocalTractGeometry`、`LipShapeGeometry`、`WaveformEnvelopeExtractor`、`MinimalPairQuizEngine`、`MasteryEvaluator`、`PhonixQuotaPolicy` | `swift test` 全通过，纯逻辑覆盖率 ≥ 85% |
| **M3 · 视觉与 6 步跟读流** | `PhonixTokens`、48 音标分类矩阵主页、`VocalTractDiagramView`、`LipShapeDiagramView`、`DualWaveformCompareBar`、`PhonixAudioEngine`（含录音与降级）、6 步沉浸流 | iPhone + iPad 模拟器构建通过，无并发告警 |
| **M4 · 易混实验室与变现** | `MinimalPairLabView`、`PhonixPaywallView`（StoreKit 2）、`ClassroomBoardView`（扩展包）、`PhonixSettingsView`（含 `NOTICE.md` 展示） | 本地 `.storekit` 购买/恢复/离线额度闭环跑通 |
| **M5 · 审核自检与收尾** | 完整真机音频会话切换验证、VoiceOver 无障碍标签、中英双语 `Localizable.xcstrings`、包体大小核查 | 所有测试全绿，合规清单 100% 勾选 |

### 9.2 `Packages/PhonixCore` 必写单元测试用例清单

1. **`ContentIntegrityTests`**：
   - `testFortyEightPhonemesComplete`：验证 `phonemes_48.json` 精确包含 48 个音标（20 元音 + 28 辅音），无重复 ID。
   - `testTwelveFreePhonemesExactCount`：验证 `freeTierIncluded == true` 精确为 12 个。
   - `testMinimalPairsCountAndReferentialIntegrity`：验证至少 60 组最小对立对，且每组 `phonemeAID`/`phonemeBID` 均存在于 48 音标中且两者不等。
   - `testPhonicsWordsHighlightBounds`：验证所有例词的 `highlightRanges` 均不越界且 `stressedSyllableIndex < syllables.count`。
   - `testIPAUnicodeNormalization`：验证所有 IPA 长音符号使用标准 `U+02D0`（`ː`），无误用 ASCII `:`。
2. **`VocalTractGeometryTests`**：
   - `testAllPhonemePosesProduceValidControlPoints`：遍历 48 音标验证生成点列无 NaN、无无穷大且全在 `[0, 1]` 合法区间内。
   - `testDiphthongInterpolationEndpoints`：`t = 0` 精确等于 `startPose`，`t = 1` 精确等于 `endPose`，`t = 0.5` 位于中点。
   - `testNasalAirflowRoutesThroughNasalCavity`：验证 `/m/ /n/ /ŋ/` 的 `velumLowered == true` 且气流路径经过鼻腔区域。
3. **`WaveformEnvelopeTests`**：
   - `testSilenceTrimmingAndNormalization`：输入前后各 0.5 秒静音 + 中间 0.4 秒 440Hz 正弦波，验证 `trimmedDuration` 约 `0.48s ± 0.05s`（含余量）且 `bars.count == 48`、最大值归一为 `1.0`。
   - `testSilentInputReturnsFlatFloor`：输入全零或极微噪声样本，验证 `trimmedDuration == 0` 且不发生除零错误。
4. **`MinimalPairQuizEngineTests`**：
   - `testGeneratesFourDeterministicQuestions`：注入固定种子 RNG，验证生成 4 题，每题含唯一 `correctOptionID` 且选项无重复。
   - `testDistractorsIncludeConfusablePair`：验证 `/θ/` 的测验中必然包含其易混音 `/s/` 或 `/ð/` 干扰项。
5. **`MasteryAndQuotaTests`**：
   - `testFreeUserCanAccessTwelvePhonemesOnly`：验证 `isPro == false` 时 12 免费音标放行、其余 36 音标被 `PhonixQuotaPolicy` 拦截；`isPro == true` 时全 48 放行。
   - `testClassroomPackIndependentFromPro`：验证买断 `pro.lifetime` 不自动解锁 `pack.classroom`，购买 `pack.classroom` 后独立解锁。
   - `testProgressAtomicPersistenceRoundTrip`：写入掌握度更新后重新加载，状态完全一致。
