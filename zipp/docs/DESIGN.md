# 疾读 (Zipp) · 速读训练 详细设计文档

---

## 1. 产品定位与核心循环

### 1.1 产品定位
**疾读 (Zipp)** 是一款专注于科学速读训练与注意力聚焦的 **极致极简原生 iOS RSVP（Rapid Serial Visual Presentation）阅读训练器**。

- **App Store 定位**：主分类 `Books`，副分类 `Productivity`（独立于常规刷题/学科类教育 App，规避 4.3 同质化）。
- **解决的核心痛点**：传统速读 App 在中文场景直接按单字或硬切 2 字闪现导致语义破碎、眼球在词长变化时不断左右微跳、且只堆高 WPM 却不测理解率（沦为“看闪字不入脑”）。Zipp 通过 **NaturalLanguage 自然意群分词 + 像素锁定 ORP 锚点 + 每章 3 题理解力闭环（Effective WPM）**，把速读做成真正可量化的脑力训练。
- **业务 KPI**：次周留存 **D7 ≥ 15%**，付费订阅/买断转化率 **≥ 3%**。

### 1.2 核心训练循环
```text
极简书架选书（内置 20 本中英公版书，或导入本地 TXT / EPUB）
   ↓
设定目标速度（150–1000 WPM / 字/分钟）与意群长度
   ↓
一键进入全屏无干扰 RSVP 播放台
（锚点字符红字锁定屏幕固定 X 线，标点/长词智能微停顿）
   ↓
每章结束立即弹出 3 道核心理解力检测题
   ↓
计算本次有效速读率（Effective WPM = WPM × Comprehension%）
   ↓
写入速度 × 理解率双轴成长曲线，智能推荐下次提速或稳固区间
```

### 1.3 v1 范围与明确不做
| 维度 | v1 范围（Must Have） | 明确不做（Out of Scope） |
|---|---|---|
| 内置书库 | 20 本中英精选公版书（10 英 + 10 中），每章附 3 道理解测验题 | 在线版权书城、第三方网络书源 |
| 自定义导入 | 本地 TXT（自动编码识别）与标准无 DRM EPUB（ZIP + OPF + XHTML） | PDF OCR 扫描重排、DRM 破解、MOBI/AZW3 |
| RSVP 引擎 | `NLTokenizer` 中英混合意群切分 + 像素对齐 ORP 锚点 + 标点/词长动态停顿 | 语音朗读 TTS 伴读、AI 总结提炼 |
| 统计分析 | 速度（WPM）× 理解率（%）双轴折线图 + Effective WPM 历史趋势 | 好友排行榜、社区晒图、账号云同步 |

---

## 2. 专属视觉设计系统与交互规范

### 2.1 极致高对比极简阅读器美学
去除一切卡片阴影、渐变装饰、拟物书架木纹与多余色彩。整个界面仅保留**纸面底色、高对比文字与唯一的 ORP 焦点锚点红**，把用户的视觉带宽 100% 留给眼前的词语。

#### 三套纯色主题 Token（`ZippTokens.Theme`）
| 主题 | 背景色 `canvas` | 辅助底色 `surface` | 主文字 `inkPrimary` | 次文字 `inkSecondary` | 极细刻度线 `reticleHairline` | ORP 唯一强调色 `orpCrimson` |
|---|---|---|---|---|---|---|
| 纯白纸面 `paperLight` | `#FFFFFF` | `#F7F7F7` | `#111111` | `#6B7280` | `#E5E7EB` | `#E11D48` |
| OLED 纯黑 `oledDark` | `#000000` | `#121212` | `#F5F5F5` | `#9CA3AF` | `#262626` | `#E11D48` |
| 护眼暖灰 `warmSepia` | `#F4F1EA` | `#EAE5DA` | `#1C1917` | `#78716C` | `#D6CFC2` | `#E11D48` |

#### 字体排版规范（`ZippTokens.Typography`）
- **RSVP 焦点词（舞台主角）**：36pt – 56pt 可调（默认 44pt），Medium 字重；支持在「无衬线（SF Pro / PingFang SC）」与「衬线（New York / Songti SC）」间切换；
- **速度与进度数值**：严格使用 `.monospacedDigit()`，避免播放期间 WPM 与剩余时间数字抖动；
- **书架标题**：大字号极简排版（SF Pro Display Bold 28pt，无冗余图标噪音）。

### 2.2 专属导航骨架与极简交互规范
严格**不使用** 4-Tab 底部导航栏，全 App 采用极简二层结构：

1. **第一层：极简书架页（`MinimalBookshelfView`）**
   - 顶部紧凑标题栏：左侧 `疾读` 标题，右侧仅 3 个极简图标按钮：`导入（+）`、`速度曲线（折线图标）`、`设置/主题`；
   - 顶部「继续训练」焦点条：展示上次未读完的书籍、章节进度与一键 `继续 320 WPM` 按钮；
   - 中间语言分段切换：`全部` / `中文经典` / `English Classics` / `我的导入`；
   - 极简纯文本排版书目列表（书名、作者、语言标识、免费/Pro 徽标、上次有效速读值），点击封面或任意行直接全屏进入播放台。
2. **第二层：全屏无干扰 RSVP 沉浸播放台（`RSVPStageView`）**
   - 播放态自动隐藏状态栏与一切多余控件，屏幕中央仅保留：
     - 上下两条 1pt 极细水平基准轨（`reticleHairline`）与中轴（或 38% 视觉黄金锚位）上下垂直红线小刻度 + 居中红点；
     - 唯一闪现的焦点词组，其中 ORP 锚点字符着色为 `#E11D48` 且中心严格对齐红色刻度线；
     - 底部极低不透明度（30%）单行细进度条与等宽 `320 WPM`。
   - **盲操手势（无需看按钮）**：
     - 单击屏幕中央：立即暂停 / 继续，暂停时平滑浮现精简底部控制条（WPM 步进器 `-25 / +25`、主题速切、意群长度、退出按钮）；
     - 双击左半屏 / 向右轻滑：精确回退至**上一句句首**并短暂停顿 400ms 供重新聚焦；
     - 暂停或播放态上下滑动（可选开启）：按 25 WPM 步进微调阅读速度，配合轻微触觉反馈（`UISelectionFeedbackGenerator`）。

---

## 3. 信息架构与核心页面规格

### 3.1 页面路由图
```text
MinimalBookshelfView（极简书架，根视图）
 ├── fullScreenCover → RSVPStageView（全屏无干扰 RSVP 播放台）
 │    ├── ChapterComprehensionView（每章结束立即弹出：3 道单选理解测验 + 即时计算 Effective WPM）
 │    └── ReaderQuickSettingsPopover（字号、字体、主题、意群长度、标点停顿开关）
 ├── sheet → DocumentImportCoordinator（系统 UIDocumentPickerViewController 导入 .txt / .epub）
 ├── navigationDestination → EffectiveWPMChartView（WPM × 理解率双轴曲线 + 历史训练日志）
 ├── sheet → ZippPaywallView（极简高对比订阅/买断页）
 └── sheet → SettingsView（主题默认、免费/Pro 状态、恢复购买、开源与公版书声明）
```

### 3.2 章末理解测验页（`ChapterComprehensionView`）
- 仅在内置 20 本公版书的每章播完后自动触发（用户导入的本地书跳过测验直接展示本章用时与均速）；
- 3 道四选一核心理解题（检验主旨、关键情节/论点与细节回忆，禁止刁钻生僻词考法）；
- 全部提交后立即展示本场训练战报：
  - **名义速度（Raw WPM）**：如 `420 WPM`
  - **理解正确率（Comprehension）**：`3/3 (100%)` 或 `2/3 (67%)`
  - **有效速读率（Effective WPM）**：`420 × 100% = 420 eWPM`
  - 若理解率 ≥ 67% 且处于稳定区间，给出「建议下次提速 +25 WPM」提示；若 `< 67%`，提示「建议先降速 50 WPM 稳固理解」。

---

## 4. 技术架构与完整 `project.yml` 模板

### 4.1 模块职责划分
- **`Packages/ZippCore`（纯 Swift + `NaturalLanguage` + `zlib`）**：
  - `BilingualChunkTokenizer`：中英文混合识别与自然意群切分；
  - `ORPCalculator`：中英文 ORP 锚点字符索引计算；
  - `RSVPPacingEngine`：单 Token 展示时长（毫秒）计算、句首索引表构建与回退 1 句定位；
  - `TXTImporter` & `EPUBImporter`：无外部第三方依赖的纯原生文本与 EPUB 书籍解析（通过系统 `zlib` 实现轻量 ZIP Central Directory 解压）；
  - `EffectiveWPMCalculator`：有效速读曲线、滑动平均与提速建议纯算法。
- **`Zipp/Sources/`（App 表现层）**：
  - `ORPFocusWordView`：使用 `TextRenderer` / CoreText（`CTLineGetTypographicBounds`）精确测量前缀宽与锚点字符半宽，使锚点字符中心与基准红线误差 `< 0.5pt`；
  - 高精度播放定时器：采用 `TimelineView` / `CADisplayLink` 或 `Task.sleep(for: .milliseconds(...))` 结合单调时钟 `ContinuousClock` 消除漂移，保证 1000 WPM（60ms/词）下帧率丝滑不跳帧。

### 4.2 完整 `project.yml` 模板

```yaml
name: Zipp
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
  ZippCore:
    path: Packages/ZippCore

targets:
  Zipp:
    type: application
    platform: iOS
    sources:
      - path: Zipp/Sources
      - path: Zipp/Resources
      - path: Zipp/Localization
    settings:
      base:
        PRODUCT_BUNDLE_IDENTIFIER: com.hanwang.zipp
        PRODUCT_NAME: Zipp
        INFOPLIST_KEY_CFBundleDisplayName: 疾读
        INFOPLIST_KEY_LSApplicationCategoryType: public.app-category.books
        INFOPLIST_KEY_UIApplicationSceneManifest_Generation: YES
        INFOPLIST_KEY_UILaunchScreen_Generation: YES
        INFOPLIST_KEY_LSSupportsOpeningDocumentsInPlace: YES
        INFOPLIST_KEY_UIFileSharingEnabled: NO
        INFOPLIST_KEY_UISupportedInterfaceOrientations: "UIInterfaceOrientationPortrait UIInterfaceOrientationLandscapeLeft UIInterfaceOrientationLandscapeRight"
        INFOPLIST_KEY_UISupportedInterfaceOrientations_iPad: "UIInterfaceOrientationPortrait UIInterfaceOrientationPortraitUpsideDown UIInterfaceOrientationLandscapeLeft UIInterfaceOrientationLandscapeRight"
        ASSETCATALOG_COMPILER_APPICON_NAME: AppIcon
        GENERATE_INFOPLIST_FILE: YES
    dependencies:
      - package: EduCoreKit
        product: EduStore
      - package: EduCoreKit
        product: EduContent
      - package: ZippCore
        product: ZippCore
      - sdk: NaturalLanguage.framework
      - sdk: Charts.framework
      - sdk: StoreKit.framework

  ZippTests:
    type: bundle.unit-test
    platform: iOS
    sources:
      - path: ZippTests
    dependencies:
      - target: Zipp
      - package: ZippCore
        product: ZippCore

schemes:
  Zipp:
    build:
      targets:
        Zipp: all
        ZippTests: [test]
    run:
      config: Debug
      storeKitConfiguration: Zipp/Resources/StoreKit/Zipp.storekit
    test:
      config: Debug
      targets:
        - ZippTests
```

---

## 5. 核心算法与引擎详细规格

### 5.1 中英文混合自然意群分词引擎（`BilingualChunkTokenizer`）
解决中文速读“单字太碎、硬切固定字数会劈开词义”的核心痛点：

1. **段落与句子切分**：先按换行符拆段落（标记 `isParagraphEnd = true`），再用 `NLTokenizer(unit: .sentence)` 记录每个句子的起始 Token 索引 `sentenceStartIndex`（供「回退 1 句」精准跳转）。
2. **词元切分**：对每个句子调用 `NLTokenizer(unit: .word)` 提取基础词元，保留附着在词尾的标点符号（如 `。！？，；：.,!?;:”’`）。
3. **中英文自适应意群合并规则**（配置 `chunkSize: ChunkSize = .single | .compact | .wide`）：
   - **英文词段**：默认按 1 词（`single`）闪现；若开启 `compact`（2 词），自动将短功能词（如 `the`, `a`, `of`, `in`, `to`, `and` 且总字符数 ≤ 11）与紧随实词合并为一个视觉块；
   - **中文词段（核心优化）**：
     - 避免单字孤立闪现：若当前词元为 1 字（如助词「的」「了」「在」「不」或单字动词），且合并后总汉字数 `<= maxCJKLength`（默认 `3` 或 `4` 字，随用户 `chunkSize` 设定）且未跨越句末/逗号停顿标点，则向后或向前合并成 **2–4 字自然意群**；
     - 尾随标点（如 `，。！？》”`）强制紧贴前一个意群，严禁标点单独占一帧闪现；
     - 四字成语或专有名词（`NLTokenizer` 识别为 4 字整词）保持完整不拆分。
4. 输出结构化的 `[RSVPToken]` 序列，每条记录 `text`、`orpIndex`、`pauseKind`、`sentenceIndex`、`isCJK`。

### 5.2 ORP（Optimal Recognition Point）锚点计算与像素对齐算法
眼球识别一个词的最佳凝视点略偏左于几何中心（约 30%–38% 位置）。

1. **锚点字符索引计算（`ORPCalculator.index(for:isCJK:)`）**：
   - 先剔除首尾标点计算有效核心字符长度 $n$（结果再加回前导标点偏移 `leadingPunctuationCount`）：
   - **英文/拉丁词**：
     - $n \le 1 \rightarrow 0$
     - $n \in 2...5 \rightarrow 1$
     - $n \in 6...9 \rightarrow 2$
     - $n \in 10...13 \rightarrow 3$
     - $n \ge 14 \rightarrow 4$
   - **中文意群（2–4 字，等宽方块字）**：
     - $n \le 1 \rightarrow 0$
     - $n \in 2...3 \rightarrow 1$（第 2 字居中偏稳）
     - $n \ge 4 \rightarrow 1$（4 字词第 2 字位于 37.5% 黄金视觉点）
2. **零抖动像素对齐布局（`ORPFocusWordView`）**：
   - 屏幕红点锚线固定位于 `anchorX = containerWidth * 0.38`（中文宽屏居中模式可选 `0.45`，单次阅读全程恒定不变）；
   - 将当前词拆分为三段：`prefix`（`0..<orpIndex`）、`pivot`（第 `orpIndex` 字符，渲染为 `#E11D48`）、`suffix`（`(orpIndex+1)...`）；
   - 使用 CoreText / `NSAttributedString.size()` 精确计算当前字体字号下的 `prefixWidth` 与 `pivotWidth`；
   - 整行文本左起点精确放置在：`originX = anchorX - prefixWidth - (pivotWidth / 2.0)`；
   - 结果：无论前后两帧是 2 字符的 `to` 还是 13 字符的 `comprehension`，红色 `pivot` 字符的几何中心永远与上下红色刻度线重合，误差 `< 0.5pt`。

### 5.3 RSVP 动态节奏与停顿时长模型（`RSVPPacingEngine`）
参考公开 MIT 节奏研究（`jrnxf/fsrx` 参数概念）并针对中文阅读节律优化：
设基础单帧时长 $T_{\text{base}} = \frac{60000}{\text{WPM}}$（毫秒）：

$$T_{\text{token}} = T_{\text{base}} \times M_{\text{length}} \times M_{\text{punct}} \times M_{\text{ramp}}$$

- **词长补偿因子 $M_{\text{length}}$**：
  - 英文有效字符 $n \le 5$：$1.0$；$n \in 6...8$：$1.12$；$n \in 9...11$：$1.28$；$n \ge 12$：$1.45$；
  - 中文意群字数 $c \le 2$：$1.0$；$c = 3$：$1.25$；$c \ge 4$：$1.50$（确保按“字/分钟”或“意群/分钟”口径下阅读负荷均匀）。
- **标点停顿因子 $M_{\text{punct}}$**：
  - 无标点：$1.0$；
  - 逗号 / 顿号 / 分号 / 冒号（`, ; : ， 、 ； ：`）：$1.45$；
  - 句号 / 问号 / 感叹号（`. ? ! 。 ？ ！`）：$1.95$；
  - 段落结尾（`isParagraphEnd`）：$2.40$；
  - 章节首句热身加速因子 $M_{\text{ramp}}$：启动或暂停恢复后的前 3 个词分别按 `1.5x -> 1.25x -> 1.1x` 平滑加速，避免刚按播放就被极速弹飞。

### 5.4 纯原生 EPUB 与 TXT 导入管线（无 GPL 依赖）
- **`TXTImporter`**：
  - 自动探测编码顺序：UTF-8 BOM / 严格 UTF-8 → UTF-16 → GB18030（覆盖绝大多数国内老式 TXT 小说编码）；
  - 按正则（`第[零一二三四五六七八九十百千万0-9]+[章节回]` 或 `Chapter \d+`）自动切分章节；若无章节标题则按每 1,800 字自动分段成逻辑章节，防止单章过长。
- **`EPUBImporter` + `MinimalZipReader`**：
  - 使用 Apple 系统自带 C 库 `zlib`（`inflateInit2_` raw deflate）读取标准 ZIP Central Directory（零第三方库）；
  - 解析 `META-INF/container.xml` 定位 `.opf` 路径 → 解析 `.opf` 中的 `<metadata>`（书名/作者/语言）、`<manifest>` 与 `<spine>` 阅读顺序；
  - 使用 `XMLParser` 清洗每个 XHTML 章节文件，剥离 `<script>/<style>`、保留 `<p>/<h1>-<h6>` 段落换行、解码 HTML 实体，组装为 `Book` 模型并持久化至本地沙盒。

---

## 6. Swift 数据模型与离线内容管线规格

### 6.1 核心 Swift 数据模型（`Packages/ZippCore`）

```swift
public enum BookLanguage: String, Codable, Sendable {
    case zhHans = "zh-Hans"
    case en = "en"
}

public enum BookSource: String, Codable, Sendable {
    case builtinPublicDomain
    case importedTXT
    case importedEPUB
}

public struct ComprehensionQuestion: Codable, Sendable, Identifiable, Equatable {
    public let id: String
    public let prompt: String
    public let choices: [String]       // 固定 4 项
    public let correctIndex: Int       // 0...3
    public let explanation: String
}

public struct BookChapter: Codable, Sendable, Identifiable, Equatable {
    public let id: String
    public let index: Int
    public let title: String
    public let bodyText: String
    public let estimatedWordCount: Int
    public let questions: [ComprehensionQuestion] // 内置书每章固定 3 题；导入书为空数组
}

public struct Book: Codable, Sendable, Identifiable, Equatable {
    public let id: String
    public let title: String
    public let author: String
    public let language: BookLanguage
    public let source: BookSource
    public let isFreeTier: Bool        // 3 本免费内置公版书为 true
    public let publicDomainNote: String
    public let chapters: [BookChapter]
}

public enum TokenPauseKind: Int, Codable, Sendable {
    case none, minorPunctuation, sentenceEnd, paragraphEnd
}

public struct RSVPToken: Sendable, Equatable {
    public let index: Int
    public let text: String
    public let orpIndex: Int
    public let isCJK: Bool
    public let pauseKind: TokenPauseKind
    public let sentenceStartIndex: Int
}

public struct ReadingSessionRecord: Codable, Sendable, Identifiable, Equatable {
    public let id: UUID
    public let bookID: String
    public let chapterID: String
    public let completedAt: Date
    public let averageWPM: Int
    public let wordsRead: Int
    public let durationSeconds: Double
    public let comprehensionScore: Double? // 0.0...1.0，导入书为 nil
    public var effectiveWPM: Double {
        let rate = comprehensionScore ?? 1.0
        return Double(averageWPM) * rate
    }
}
```

### 6.2 内置 20 本精选公版书清单规划（10 英文 + 10 中文）
每本精选 3–5 个代表性完整章节，总计约 60–80 章，**每章严格配备 3 道理解力检测题**：
- **免费体验 3 本**（中英兼顾）：
  1. 英文：`The Gift of the Magi & Selected Stories` — O. Henry（1910 逝世，公版）
  2. 中文：《背影与荷塘月色精选》— 朱自清（1948 逝世，公版）
  3. 英文：`Alice's Adventures in Wonderland`（精选章）— Lewis Carroll（1898 逝世，公版）
- **Pro 解锁 17 本**：
  - 英文（8 本，源自 Project Gutenberg 公版经典）：`Pride and Prejudice` (Jane Austen)、`The Adventures of Sherlock Holmes` (Arthur Conan Doyle)、`The Art of War` (Lionel Giles 1910 公版英译)、`Meditations` (Marcus Aurelius, George Long 译)、`Frankenstein` (Mary Shelley)、`The Great Gatsby` (F. Scott Fitzgerald, 1925 年出版已入 US/国际公版)、`A Christmas Carol` (Charles Dickens)、`The Time Machine` (H. G. Wells)。
  - 中文（9 本，作者逝世满 50 年且公版通行本核验）：《呐喊》精选（鲁迅，1936 逝世）、《朝花夕拾》精选（鲁迅，1936 逝世）、《呼兰河传》精选（萧红，1942 逝世）、《郁达夫散文选》（郁达夫，1945 逝世）、《徐志摩散文与书信选》（徐志摩，1931 逝世）、《三国演义》精选回（罗贯中，古籍通行本）、《水浒传》精选回（施耐庵，古籍通行本）、《西游记》精选回（吴承恩，古籍通行本）、《聊斋志异》白话/浅文言精选（蒲松龄，古籍通行本）。
- 校验脚本 `scripts/validate_books_pack.py` 校验 20 本书齐全、中英各 10 本、免费书 3 本、每本每章均有 3 道合法单选测验题且 `correctIndex ∈ 0...3`。

---

## 7. StoreKit 2 变现与免费额度方案

### 7.1 商品规格（对接 `EduStore`）
| Product ID | `StoreProductKind` | 定价（CN / US） | 权益范围 |
|---|---|---|---|
| `com.hanwang.zipp.pro.monthly` | `.subscriptionMonthly` | ¥12 / $1.99 月付 | 解锁全部 20 本公版书、TXT/EPUB 导入、最高 1000 WPM 与完整双曲线报告 |
| `com.hanwang.zipp.pro.yearly` | `.subscriptionYearly` | ¥68 / $9.99 年付（主推） | 同上，折合 ¥5.7/月 |
| `com.hanwang.zipp.pro.lifetime` | `.lifetime` | ¥98 / $14.99 买断 | 一次付费永久解锁上述全部功能 |

### 7.2 免费额度边界（`QuotaGate`）
- **免费完整体验**：
  - 3 本精选内置公版书（2 英 + 1 中）完整阅读、全部 3 套主题（纯白/纯黑/暖灰）与章末理解力测验；
  - RSVP 速度上限开放至 **350 WPM**（足够体验完整速读节奏并验证理解力）；
  - 查看最近 3 次有效速读记录。
- **Pro 解锁**：
  - 全部 20 本内置中英公版书；
  - 自定义本地 **TXT / EPUB 无限导入**；
  - 速度上限解放至 **1000 WPM**；
  - 完整历史「速度 × 理解率」双轴成长趋势图与提速建议引擎。

---

## 8. 隐私权限与审核合规

### 8.1 隐私与权限清单
- **零敏感硬件权限**：不请求相机、麦克风、定位、通讯录或 ATT 追踪权限；
- **文件导入合规**：使用系统标准 `UIDocumentPickerViewController`（`asCopy: true`）导入用户主动选择的 `.txt` / `.epub` 文件至 App 私有沙盒，不请求全盘目录权限；
- **`PrivacyInfo.xcprivacy`**：声明 `NSPrivacyTracking: false`、`NSPrivacyCollectedDataTypes: []`，仅声明 `UserDefaults`（`CA92.1`）用于阅读偏好与离线权益缓存。

### 8.2 审核与版权合规要点
- **App Store 3.1.2 订阅透明规范**：订阅页清晰标注月付/年付续订周期、价格、取消方式，并提供「隐私政策」「使用条款 (EULA)」「恢复购买」入口；
- **公版书合规**：所有英文文本已移除 Project Gutenberg 商标声明头尾；所有中文书籍严格核验作者逝世超过 50 年且不使用受现代出版社版权保护的校注/评点文本；
- **GPL 绝对隔离**：不复制任何 `LetoReader` 代码，所有核心引擎 100% 独立实现。

---

## 9. Codex 里程碑与单元测试用例清单

### 9.1 开发里程碑
1. **M0 工程骨架与 20 本公版书数据包**：创建 `project.yml`、`Packages/ZippCore`、`.storekit`、`PrivacyInfo.xcprivacy` 与 20 本中英公版书 JSON 资源（含每章 3 题），运行 `scripts/validate_books_pack.py` 与 `xcodegen generate` 绿灯。
2. **M1 分词、ORP 与 RSVP 节奏引擎（`ZippCore`）**：实现 `BilingualChunkTokenizer`、`ORPCalculator`、`RSVPPacingEngine`、`EffectiveWPMCalculator` 并在 macOS 跑通全面单测。
3. **M2 本地 TXT / EPUB 导入器**：实现 `MinimalZipReader`（系统 `zlib`）、`TXTImporter`（UTF-8 / GB18030）与 `EPUBImporter`（OPF + XHTML 提取），单测使用内存中构造的真实 ZIP/EPUB 样本验证。
4. **M3 极简书架与全屏 ORP 沉浸播放台 UI**：实现三主题 `ZippTokens`、`MinimalBookshelfView`、`RSVPStageView`、`ORPFocusWordView`（像素对齐红点锚线 + 盲操手势）、`ChapterComprehensionView` 与 `EffectiveWPMChartView`。
5. **M4 StoreKit 2 变现与合规收尾**：接入 `EduStore` 三档内购与 `QuotaGate`（3 本 + 350 WPM 上限门控）、`ZippPaywallView`、`LicenseNoticeView` 与双语本地化，完成模拟器构建验收。

### 9.2 必填单元测试用例（`Packages/ZippCoreTests`）
1. `testChineseNaturalPhraseChunkingNoIsolatedSingleChars`：验证中文长句经 `BilingualChunkTokenizer` 切分后，不出现孤立标点帧，助词（如「的」「了」）自动与相邻词合并成 2–4 字自然意群，且合并后拼接还原文本 100% 一致。
2. `testMixedChineseEnglishTokenization`：验证含中英混排句子（如「使用 Swift 6 编写高性能 RSVP 阅读器。」）正确保持英文整词与中文意群，并准确标记 `isCJK`。
3. `testORPCalculatorEnglishAndChineseIndices`：验证 1–16 字符英文单词、带前导引号单词（如 `"comprehension"`）与 1–4 字中文意群的 `orpIndex` 全部符合规格且永不越界。
4. `testRSVPPacingPunctuationAndRampMultipliers`：验证句号停顿 > 逗号停顿 > 普通词，长词减速生效，以及启动前 3 帧热身减速曲线。
5. `testRewindOneSentenceLocator`：验证在句中任意 Token 触发「回退 1 句」准确跳回当前句首或上一句句首，且在文章第 0 词不崩溃。
6. `testTXTImporterUTF8AndGB18030AutoDetection`：验证 UTF-8 与 GB18030 编码文本均能正确解码且按章节标题自动拆章。
7. `testEPUBImporterSpineOrderAndXHTMLStripping`：验证从标准内存 EPUB（含 `container.xml`、`content.opf` 与 2 个 XHTML 章节）正确按 `spine` 顺序提取纯文本并剔除 HTML 标签与 `<style>` 块。
8. `testEffectiveWPMCalculationAndQuotaGate`：验证 `Effective WPM = WPM × Comprehension%` 精确计算；验证免费用户速度被限制在 ≤ 350 WPM 且仅允许打开 3 本免费书，Pro 状态解除全部限制。
