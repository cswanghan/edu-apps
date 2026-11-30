# 墨字 (InkHanzi) · 技术与产品设计规格书

> 版本：v1.0（Wave 1）  
> 目标平台：iOS 17.0+（iPhone & iPad，原生支持 Apple Pencil 与手指触控）  
> 核心技术栈：Swift 6.0 · SwiftUI · `@Observable` · CoreGraphics · `AVSpeechSynthesizer` · StoreKit 2 · `EduCoreKit`

---

## 1. 产品定位与核心循环

### 1.1 产品定位
**墨字（InkHanzi）** 是一款零后端、100% 离线可用的原生汉字笔顺与练字工具，面向：
- **中国区（zh-Hans）**：小学 1–6 年级学生与家长（教材同步生字、控笔与笔顺纠错、打印 A4 纸质字帖、姓名练字）。
- **海外区（en）**：中文学习者（HSK 1–6 笔顺练习、拼音与词义查阅、iPad Apple Pencil 沉浸式临摹）。

核心差异化价值：**「字帖即界面」**——打开即落笔，无冗长课程、无花哨游戏干扰、无账号登录门槛，配合 FSRS-6 间隔复习与可打印 A4 字帖，打通「屏幕学笔顺 → 纸面练字 → 次日防遗忘」闭环。

### 1.2 核心循环（Core Loop）

```text
[1. 选字 / 每日 5 字计划]
   小学教材同步 · HSK 1-6 · 姓名定制 · 自由查字
           │
           ▼
[2. 3 秒笔顺动画示范]
   宣纸米字格中逐笔墨迹推进（支持 0.5x / 1x / 1.5x 与单笔重播）
           │
           ▼
[3. 手指 / Apple Pencil 逐笔跟写]
   实时采样 → 起收笔方向 + 重采样 DTW + 覆盖率判定
   精准（松烟墨落笔） / 偏差（朱砂提示起笔与方向重来）
           │
           ▼
[4. 单字精学卡片]
   声调拼音 · 部首笔画 · 核心释义 · 3-5 常用组词 · 离线普通话朗读
           │
           ▼
[5. 明日 FSRS-6 复习 + 可选 A4 字帖导出]
   根据本次误笔率自动建议评分（Again/Hard/Good/Easy）写入 EduSRS
```

### 1.3 成功指标（KPI）
- **D7 留存率**：≥ 25%（由每日 5 字轻量计划 + 印章打卡 + 离线稳定体验驱动）
- **买断转化率**：≥ 4%（100 字体验与每日 1 页 A4 字帖导出自然触发买断或教材包解锁）
- **工程质量验收**：逐笔判定离线测试集准确率 ≥ 95%，冷启动至可落笔时间 < 600ms，9,000 字搜索延迟 < 15ms。

---

## 2. 专属视觉设计系统与交互规范

为彻底规避 App Store 4.3 模板感，墨字采用**「宣纸笺牍 + 朱砂印章」**独立视觉体系，全屏以纸面材质与克制留白主导，拒绝大圆角彩色卡片堆砌。

### 2.1 色彩 Token（`InkPalette`）

| Token 名称 | Light（宣纸日间 · 默认） | Dark（松烟夜读 · 可选） | 用途说明 |
|---|---|---|---|
| `paperCanvas` | `#F5EFE3`（宣纸米白） | `#181613`（暖墨底） | 全局页面背景，叠加 2% 细微宣纸纤维纹理 |
| `paperSheet` | `#FCF8F0`（素笺白） | `#23201B`（深砚灰） | 练字格纸面、单字卡片、字帖预览纸面 |
| `inkPrimary` | `#17130E`（松烟墨黑） | `#EFE8DA`（霜宣白） | 主标题、已完成笔画填充、范字正文 |
| `inkSecondary` | `#5C5349`（淡烟灰） | `#A89F91`（浅烟灰） | 拼音、部首笔画信息、次要说明 |
| `inkGhost` | `#D8D0C3`（描红浅灰） | `#3A352E`（暗描灰） | 临摹模式下的底字轮廓 |
| `cinnabar` | `#B03A2B`（朱砂印红） | `#D45B4B`（亮朱砂） | 朱砂打卡印章、当前引导起笔圆点、错笔提醒、主 CTA |
| `celadonGrid` | `#C7D2CC`（淡青格线） | `#35403B`（青灰暗线） | 田字格/米字格虚线与外框线 |
| `jadeSuccess` | `#3D6B59`（松石绿） | `#5FA188`（翠青） | 整字完成微光反馈、掌握度达标 |

### 2.2 字体排版规范（`InkTypography`）
- **界面主标题 / 印章字**：系统衬线宋体（`Font.system(.title2, design: .serif).weight(.semibold)`，中文优先 `Songti SC`），营造古籍笺纸质感。
- **练字范字与 PDF 字帖**：内置开源手写楷体 `KoseFont`（`lxgw/kose-font`，OFL-1.1）；未覆盖的极生僻字自动回退至 `make-me-a-hanzi` 矢量字形轮廓绘制，确保 9,000 字无「豆腐块」缺字。
- **统计数字 / 笔顺序号**：`.monospacedDigit()`，避免计数跳动。
- **动态字体（Dynamic Type）**：除练字格内固定比例汉字外，正文与列表全面支持 Dynamic Type。

### 2.3 专属微交互规范
1. **落笔墨迹与压感**：Apple Pencil 采样 `force`（若无压感则根据瞬时速度 `velocity` 逆映射笔锋粗细，慢行粗、快撇细），起笔微顿、收笔微尖，渲染为松烟墨平滑贝塞尔路径。
2. **引导提示梯度**：
   - 第 1 遍跟写（描红模式）：显示底字轮廓 + 当前笔画淡青轨迹动画提示。
   - 第 2 遍跟写（半临模式）：仅显示底字轮廓，不预演当前笔；连错 2 次自动浮现朱砂起笔箭头与动画示范。
   - 第 3 遍跟写（默写模式）：仅保留空米字格，检验真实笔顺记忆。
3. **错笔触觉与视觉反馈**：写错笔画时触发轻触觉震动（`UIImpactFeedbackGenerator(style: .rigid)`），手写笔迹短暂闪现朱砂红后平滑淡出，并在正确起笔处脉动朱砂圆点 1.2 秒。
4. **整字完成朱砂印章**：最后一笔通过后，画布右下角盖下「善 / 佳 / 精」朱砂方形小印（按得分 ≥90「精」、≥75「佳」、<75「善」），伴随轻柔纸张触感反馈。

---

## 3. 信息架构与核心页面规格

### 3.1 导航骨架（严格差异化，3-Tab + 全屏宣纸画布）

- **iPhone**：底部 3-Tab（定制宣纸底栏，朱砂红激活图标）：
  1. **今日练字（Today）**：每日 5 字队列 + 一键进入全屏宣纸练字台。
  2. **查字帖（Library）**：9,000 字即时检索（汉字/拼音/部首）+ 教材同步/HSK 字表 + 姓名自定义字帖生成入口。
  3. **进度（Progress）**：365 天墨点热力图、连续打卡印章墙、薄弱字列表、家长周报 PDF 导出与设置入口。
- **iPad**：自适应分栏（`NavigationSplitView`），左侧展示今日字单或字帖列表，右侧常驻大尺寸宣纸米字格画布，横屏下可将「单字精学卡片」并排显示在画布右侧，充分发挥 Apple Pencil 大屏临摹体验。

### 3.2 核心页面详细规格

| 页面 | 核心组件与行为 |
|---|---|
| **`TodayPracticeView`（今日练字）** | 顶部显示农历/公历日期与今日进度印章（如 `2 / 5`）；中部以横向卷轴式字卡展示今日 5 字（区分「新字」与「复习」角标）；主区域直接嵌入**首字宣纸预览格**，点击即无缝展开全屏 `StrokePracticeView`；底部提供「导出今日字帖 PDF」快捷按钮。 |
| **`StrokePracticeView`（全屏宣纸练字台）** | 顶部精简工具条：返回、字序进度、当前字拼音与朗读按钮（喇叭图标）、格线切换（米字格/田字格/空框）、练习模式切换（描红/半临/默写）；中央为 `1:1` 最大化宣纸画布（自动适配安全区，禁用返回手势冲突）；下方为控制条（重播 3 秒笔顺、速度 `0.5x/1x/1.5x`、单笔提示、单字词义卡片抽屉）；写完整字后底部滑出精学卡片与 FSRS 4 档评分栏（根据正确率高亮推荐档位）。 |
| **`HanziSearchView`（查字帖）** | 顶部宣纸边框搜索栏（支持直接输入汉字、无声调拼音 `yong`、部首筛选）；下方三大精选模块：小学教材同步（1–6 年级上下册）、HSK 1–6 分级、**姓名/自定义练字**（输入 1–20 个汉字立即生成专属练习队列与 A4 字帖）；未解锁字帖包显示朱砂锁徽与试写前 3 字预览。 |
| **`CopybookPreviewSheet`（A4 字帖导出）** | 实时渲染 A4 PDF 预览（`PDFView` 包装）；可配置参数：格线类型（米字格/田字格）、每行格数（8 格/10 格/12 格）、描红梯度（范字 1 + 浅描 3 + 空白 6）、页眉自定义（学生姓名/班级/日期）；免费用户每日可导出 1 页，超限时先弹 `ParentalGateSheet` 再呈现 `InkPaywallView`。 |
| **`ProgressDashboardView`（进度与周报）** | 调用 `EduSRS.StudyMetrics` 渲染过去 90/365 天墨点热力图、当前连续天数、累计掌握字数（`/ 9,000`）、薄弱汉字排行（按错误率/FSRS 难度降序）；提供「生成家长周报 PDF」按钮（含本周完成字数、平均笔顺分、易错字清单）。 |
| **`SettingsView`（设置与合规）** | 每日练字目标（3/5/8/10 字）、默认格线、朗读语速、夜间松烟模式开关、已购权益管理与「恢复购买」、**开源许可声明（`OpenSourceNoticesView`，完整展示 `docs/NOTICE.md`）**、隐私说明（100% 离线零收集）。 |

---

## 4. 技术架构与完整 `project.yml` 模板

### 4.1 模块依赖图

```text
InkHanzi (iOS App Target: SwiftUI + Pencil/Touch + AVSpeechSynthesizer)
 ├── InkHanziCore (Packages/InkHanziCore — 纯 Swift 6，macOS 可跑 swift test)
 │    ├── EduSRS     (from ../EduCoreKit)
 │    ├── EduContent (from ../EduCoreKit)
 │    └── EduPDF     (from ../EduCoreKit)
 └── EduStore        (from ../EduCoreKit — StoreKit 2 购买与 QuotaGate)
```

### 4.2 完整 `project.yml` 模板

> Codex 在 M0 阶段直接以本模板生成 `inkhanzi/project.yml` 并执行 `xcodegen generate`。

```yaml
name: InkHanzi
options:
  bundleIdPrefix: com.hanwang
  deploymentTarget:
    iOS: "17.0"
  xcodeVersion: "16.0"
  minimumXcodeGenVersion: "2.42.0"
  defaultConfig: Debug
  groupSortPosition: top
  generateEmptyDirectories: true

settings:
  base:
    DEVELOPMENT_TEAM: QY29J9ZMPU
    CODE_SIGN_STYLE: Automatic
    SWIFT_VERSION: "6.0"
    SWIFT_STRICT_CONCURRENCY: complete
    TARGETED_DEVICE_FAMILY: "1,2"
    ENABLE_USER_SCRIPT_SANDBOXING: YES
    MARKETING_VERSION: "1.0.0"
    CURRENT_PROJECT_VERSION: "1"

packages:
  EduCoreKit:
    path: ../EduCoreKit
  InkHanziCore:
    path: Packages/InkHanziCore

targets:
  InkHanzi:
    type: application
    platform: iOS
    deploymentTarget: "17.0"
    sources:
      - path: InkHanzi/Sources
      - path: InkHanzi/Resources
        excludes:
          - "StoreKit/**"
    dependencies:
      - package: InkHanziCore
        product: InkHanziCore
      - package: EduCoreKit
        product: EduSRS
      - package: EduCoreKit
        product: EduStore
      - package: EduCoreKit
        product: EduContent
      - package: EduCoreKit
        product: EduPDF
    settings:
      base:
        PRODUCT_BUNDLE_IDENTIFIER: com.hanwang.inkhanzi
        PRODUCT_NAME: InkHanzi
        INFOPLIST_KEY_CFBundleDisplayName: 墨字
        INFOPLIST_KEY_LSApplicationCategoryType: public.app-category.education
        INFOPLIST_KEY_UIApplicationSceneManifest_Generation: YES
        INFOPLIST_KEY_UILaunchScreen_Generation: YES
        INFOPLIST_KEY_UISupportedInterfaceOrientations_iPhone: UIInterfaceOrientationPortrait
        INFOPLIST_KEY_UISupportedInterfaceOrientations_iPad: "UIInterfaceOrientationPortrait UIInterfaceOrientationPortraitUpsideDown UIInterfaceOrientationLandscapeLeft UIInterfaceOrientationLandscapeRight"
        ASSETCATALOG_COMPILER_APPICON_NAME: AppIcon
        GENERATE_INFOPLIST_FILE: YES
    info:
      path: InkHanzi/Resources/Info.plist
      properties:
        CFBundleDisplayName: "$(INFOPLIST_KEY_CFBundleDisplayName)"
        CFBundleShortVersionString: "$(MARKETING_VERSION)"
        CFBundleVersion: "$(CURRENT_PROJECT_VERSION)"
        UIAppFonts:
          - Fonts/KoseFont.ttf
        ITSAppUsesNonExemptEncryption: false

  InkHanziTests:
    type: bundle.unit-test
    platform: iOS
    deploymentTarget: "17.0"
    sources:
      - path: InkHanzi/Tests
    dependencies:
      - target: InkHanzi
      - package: InkHanziCore
        product: InkHanziCore
    settings:
      base:
        PRODUCT_BUNDLE_IDENTIFIER: com.hanwang.inkhanzi.tests
        GENERATE_INFOPLIST_FILE: YES

schemes:
  InkHanzi:
    build:
      targets:
        InkHanzi: all
        InkHanziTests: [test]
    run:
      config: Debug
      storeKitConfiguration: InkHanzi/Resources/StoreKit/InkHanzi.storekit
    test:
      config: Debug
      targets:
        - InkHanziTests
```

---

## 5. 核心算法与引擎详细规格

所有核心算法均位于 `Packages/InkHanziCore/Sources/InkHanziCore/Matching/`，零 UIKit/SwiftUI 依赖，使用 `struct Point2D: Codable, Sendable, Equatable { public let x: Double; public let y: Double }`，在 macOS 下通过 `swift test` 全量验证。

### 5.1 坐标系映射与归一化（`StrokeNormalizer`）

`makemeahanzi` 的字形轮廓（`strokes` SVG path）与中轴点列（`medians`）定义在 `1024 × 1024` 字体坐标系中，原点在左下偏移处：
- 官方变换矩阵：`transform="scale(1, -1) translate(0, -900)"`
- 转换到屏幕标准 `[0, 1] × [0, 1]`（左上角 `(0, 0)`，右下角 `(1, 1)`）公式：
  $$x_{\text{norm}} = \frac{x_{\text{raw}}}{1024.0}, \qquad y_{\text{norm}} = \frac{900.0 - y_{\text{raw}}}{1024.0}$$
- 用户触控采样点 $(u_x, u_y)$ 在画布矩形 `canvasSize = (W, H)` 中先映射至正方形核心区（含 4% 安全边距）：
  $$x_{\text{norm}} = \frac{u_x}{W}, \qquad y_{\text{norm}} = \frac{u_y}{H}$$

### 5.2 等距重采样（Fixed-Count Uniform Resampling）

将任意用户手写点列 $U$ 与参考中轴 $R$ 分别重采样为固定 $N = 32$ 个等弧长采样点（若总弧长 $L < 10^{-5}$，则视为单点点画，复制首点 $N$ 次）：

```swift
func resample(_ points: [Point2D], count n: Int = 32) -> [Point2D]
// 1. 计算累计弧长 prefixLen[0...m-1]，总长 L = prefixLen.last
// 2. 若 L < 1e-5：返回 Array(repeating: points[0], count: n)
// 3. 对 i in 0..<n：target = (Double(i) / Double(n - 1)) * L
//    线性插值找到所在分段，输出插值点
```

### 5.3 逐笔判定算法：「起收笔方向 + 重采样 DTW + 路径覆盖率」（`StrokeEvaluator`）

设重采样后的用户笔画为 $U = [u_0, \dots, u_{N-1}]$，当前目标参考中轴为 $R = [r_0, \dots, r_{N-1}]$（均位于 $[0, 1]^2$，画布边长为 1.0）。

#### 1) 长度与短笔检测
- 计算用户轨迹长度 $L_U$ 与参考中轴长度 $L_R$。
- **点画特判**：若 $L_R < 0.08$（如「永」字首点、三点水点画），启用短笔宽松模式：主要依据质心距离 $d_{\text{centroid}} \le 0.16$ 与主方向余弦 $\cos\theta \ge 0.25$ 判定，避免点画过短导致 DTW 误杀。
- **长度比例**：$\rho = L_U / \max(L_R, 0.05)$；正常笔画要求 $\rho \in [0.45, 1.85]$（儿童模式可放宽至 $[0.40, 2.00]$）。

#### 2) 起收笔位置与方向判定（防倒笔核心）
- **起笔偏差**：$d_{\text{start}} = \|u_0 - r_0\|_2$
- **收笔偏差**：$d_{\text{end}} = \|u_{N-1} - r_{N-1}\|_2$
- **整体主方向余弦**：
  $$\vec{v}_U = u_{N-1} - u_0, \quad \vec{v}_R = r_{N-1} - r_0, \quad c_{\text{global}} = \frac{\vec{v}_U \cdot \vec{v}_R}{\|\vec{v}_U\| \|\vec{v}_R\|}$$
- **分段切线方向余弦**（处理「横折」「竖弯钩」「横折折撇」等折笔，防止仅看首尾向量失真）：
  将 $N=32$ 切分为 4 段（每段跨度 8 点），计算每段切向量夹角余弦均值：
  $$c_{\text{seg}} = \frac{1}{4} \sum_{k=0}^{3} \cos\angle(u_{(k+1)\cdot 8 - 1} - u_{k\cdot 8},\; r_{(k+1)\cdot 8 - 1} - r_{k\cdot 8})$$
- **倒笔直接拦截**：比较正向代价与反转用户点列 $U^{\text{rev}}$ 后的距离；若 $c_{\text{seg}} < 0.15$ 且 $\text{DTW}(U^{\text{rev}}, R) < 0.72 \cdot \text{DTW}(U, R)$，直接判定失败并返回 `.reversedDirection`（提示「笔画方向写反了」）。

#### 3) 带 Sakoe-Chiba 窗约束的重采样 DTW 距离
使用带宽 $w = 6$（对 $N=32$ 约 18.75% 弹性对齐窗口，允许折角处轻微提前/滞后，同时防止时间轴乱序匹配）：

```swift
func constrainedDTW(_ a: [Point2D], _ b: [Point2D], window: Int = 6) -> Double {
    let n = a.count // 32
    var dp = Array(repeating: Array(repeating: Double.infinity, count: n + 1), count: n + 1)
    dp[0][0] = 0
    for i in 1...n {
        let jStart = max(1, i - window)
        let jEnd = min(n, i + window)
        for j in jStart...jEnd {
            let cost = hypot(a[i - 1].x - b[j - 1].x, a[i - 1].y - b[j - 1].y)
            dp[i][j] = cost + min(dp[i - 1][j], dp[i][j - 1], dp[i - 1][j - 1])
        }
    }
    return dp[n][n] / Double(n) // 归一化为每点平均欧氏误差
}
```

> 复杂度：$O(N \cdot w) \approx 32 \times 13 \approx 416$ 次浮点运算，耗时 < 0.05ms，可在 120Hz ProMotion 屏幕上实时无卡顿执行。

#### 4) 路径覆盖率（Path Coverage）
定义容差半径 $\tau = 0.095$（正常难度，儿童/宽松模式 $\tau = 0.125$）：
- **前向覆盖率**（参考笔画被用户覆盖的比例）：
  $$\text{cov}_{\text{ref}} = \frac{1}{N} \sum_{j=0}^{N-1} \mathbb{I}\!\left(\min_{0 \le i < N} \|u_i - r_j\|_2 \le \tau\right)$$
- **精密度**（用户笔迹落在参考笔画管道内的比例，防止乱画一通覆盖全屏作弊）：
  $$\text{prec}_{\text{user}} = \frac{1}{N} \sum_{i=0}^{N-1} \mathbb{I}\!\left(\min_{0 \le j < N} \|u_i - r_j\|_2 \le \tau\right)$$
- 综合覆盖率（F1）：
  $$\text{coverage} = \frac{2 \cdot \text{cov}_{\text{ref}} \cdot \text{prec}_{\text{user}}}{\max(\text{cov}_{\text{ref}} + \text{prec}_{\text{user}}, 10^{-6})}$$

#### 5) 综合评分与分级阈值

```swift
// 归一化各分项至 [0, 1]
let dtwScore       = clamp(1.0 - dtwMean / 0.18, 0, 1)
let endpointScore  = clamp(1.0 - (dStart + dEnd) / 0.42, 0, 1)
let directionScore = clamp((cSeg + 0.2) / 1.2, 0, 1)
let coverageScore  = clamp(coverage, 0, 1)

let finalScore = Int(round((0.35 * dtwScore
                          + 0.25 * directionScore
                          + 0.25 * coverageScore
                          + 0.15 * endpointScore) * 100))
```

| 判定结果 | 硬性门槛与分数条件 | 交互反馈 |
|---|---|---|
| `.excellent`（精准） | 非倒笔，长度合法，$d_{\text{start}} \le 0.16$，$c_{\text{seg}} \ge 0.55$，$\text{coverage} \ge 0.72$，且 `finalScore >= 82` | 松烟墨平滑吸附成标准字形笔画，静音轻震 |
| `.acceptable`（可接受） | 非倒笔，长度合法，$d_{\text{start}} \le 0.22$，$c_{\text{seg}} \ge 0.40$，$\text{coverage} \ge 0.55$，且 `finalScore >= 62` | 吸附通过，但计入轻微偏差提示（不阻断流畅度） |
| `.retry(reason:)`（重来） | 未满足上述条件；精确返回 `.reversedDirection` / `.wrongStartPoint` / `.tooShortOrLong` / `.offTrack` | 朱砂红闪退 + 对应文案提示 + 起笔圆点脉动引导 |

#### 6) 边界条件清单
- **折笔/弯钩类笔画**（如「乙」「乃」「凹」）：`cSeg` 分 4 段计算可准确捕捉每一折方向；若出现 3 次以上急转弯（折点数 ≥ 3），自动将 `window` 放宽至 `8` 并将 `cSeg` 拆为 6 段。
- **手写误触/单点抖动**：点数 `< 3` 且位移 `< 0.015` 时，除目标本身为点画外，直接静默忽略不计错笔（防止手掌误触惩罚）。
- **整字 FSRS 推荐评分映射**：
  - 误笔次数 = 0 且平均分 ≥ 85 → 推荐 `.easy`
  - 误笔次数 ≤ 1 且平均分 ≥ 72 → 推荐 `.good`
  - 误笔次数 2–3 或平均分 55–71 → 推荐 `.hard`
  - 误笔次数 ≥ 4 或放弃提示过半 → 推荐 `.again`

### 5.4 3 秒笔顺动画引擎（`StrokeAnimationTimeline`）
- 每个汉字无论 3 画还是 20 画，完整演示目标总时长按分段函数自适应：`T = clamp(0.45 * strokeCount, 1.8, 3.6)` 秒（默认标准字约 3 秒），用户可切换 `0.5x / 1.0x / 1.5x`。
- 动画渲染原理（原生双层蒙版）：
  1. 以 `makemeahanzi` SVG 轮廓 `CGPath` 作为外层 `mask`（精确还原楷体笔锋顿挫）。
  2. 在蒙版内沿 `medians` 折线绘制足够宽的圆形线帽描边路径（`lineWidth ≈ 130` in `1024` space），通过动画驱动 `strokeEnd: 0 → 1`，即可实现**极其逼真的毛笔行笔推进动画**，零位图、零 WebView。

### 5.5 A4 字帖 PDF 排版算法（`CopybookPDFGenerator`）
- 基于 `EduPDF.PDFPageSpec.a4`（`595.2 × 841.8 pt`），上下边距 `48 pt`，左右边距 `42 pt`，可用宽度 `511.2 pt`，可用高度 `745.8 pt`。
- 顶部页眉区 `44 pt`：左侧显示字帖标题（如「小学一年级上册 · 第一单元」或「张明远 姓名练字帖」），右侧显示姓名/日期填写下划线。
- 格子行布局（以 10 格/行默认规格为例）：
  - 单格边长 `cellSize = 511.2 / 10 = 51.12 pt`（约 18mm，贴合小学标准田字格本尺寸）。
  - 每行含上方 `16 pt` 拼音与笔顺小提示栏 + `51.12 pt` 方格行 + `10 pt` 行距，每页稳定排布 **9 行**（共 90 格）。
  - 行内梯度：第 1 格 100% 松烟墨范字 + 笔顺缩略提示；第 2–4 格描红浅灰（灰度 `0.78 / 0.84 / 0.90`）；第 5–10 格空白米字格/田字格。
  - 字体渲染：优先使用 `CTFont` 加载内嵌 `KoseFont`；若 `CTFontGetGlyphsForCharacters` 返回 `0`（缺字），无缝回退调用 `CGContext` 绘制 `makemeahanzi` 矢量 SVG 轮廓，保证 9,000 字零缺字打印。

---

## 6. Swift 数据模型与离线内容管线脚本规格

### 6.1 核心 Swift 数据模型（`InkHanziCore`）

```swift
import Foundation
import EduSRS

public struct Point2D: Codable, Sendable, Equatable {
    public let x: Double
    public let y: Double
}

public struct HanziStroke: Codable, Sendable, Equatable {
    public let index: Int
    /// makemeahanzi 原始 SVG path d 字符串（1024x1024 坐标系）
    public let svgPath: String
    /// 已归一化到 [0, 1]x[0, 1]（左上原点）的中轴点列
    public let normalizedMedian: [Point2D]
}

public struct HanziEntry: Codable, Sendable, Identifiable, Equatable {
    public let id: String               // 单字本身，如 "永"
    public let unicodeScalar: UInt32
    public let pinyin: [String]         // 带声调拼音，如 ["yǒng"]
    public let pinyinAscii: [String]    // 检索用无声调拼音，如 ["yong"]
    public let radical: String          // 部首，如 "水"
    public let strokeCount: Int
    public let definitionZH: String     // 简明中文释义
    public let definitionEN: String     // 英文释义（makemeahanzi）
    public let words: [String]          // 3-5 个常用组词，如 ["永远", "永久", "永别"]
    public let gradeLevel: Int?         // 1..6 小学对应年级，nil 表示非课标必学
    public let hskLevel: Int?           // 1..6 HSK 分级
    public let strokes: [HanziStroke]
}

public struct CopybookPack: Codable, Sendable, Identifiable, Equatable {
    public let id: String               // e.g. "free_starter_100", "pack.primary_sync"
    public let titleZH: String
    public let titleEN: String
    public let productID: String?       // nil 表示免费内置包
    public let units: [CopybookUnit]
}

public struct CopybookUnit: Codable, Sendable, Identifiable, Equatable {
    public let id: String
    public let titleZH: String
    public let titleEN: String
    public let characters: [String]
}

public struct HanziProgressRecord: Codable, Sendable, Equatable {
    public let character: String
    public var fsrsCard: FSRSCard
    public var totalAttempts: Int
    public var bestScore: Int
    public var recentMistakeStrokes: [Int] // 记录易错笔画序号用于周报分析
    public var lastPracticedAt: Date?
}
```

### 6.2 离线内容管线脚本规格（`Scripts/build_hanzi_db.py`）

- **定位**：开发期在 macOS 运行一次的 Python 3 构建脚本，将上游开源原始数据编译为紧凑只读的 `InkHanzi/Resources/Data/hanzi_v1.sqlite` 与 `content_manifest.json`（兼容 `EduContent.ContentManifest`）。
- **输入源**：
  1. `makemeahanzi/graphics.txt`（NDJSON：每行含 `character`, `strokes`, `medians`）
  2. `makemeahanzi/dictionary.txt`（NDJSON：`character`, `definition`, `pinyin`, `radical`, `decomposition`）
  3. `chinese-xinhua/data/word.json` + `ci.json`（MIT：补齐简明中文释义与高频 2–4 字组词）
  4. `hotoo/pinyin` 映射表参考（多音字主音校对与无声调检索索引生成）
  5. 静态分包清单 `packs_source.json`（免费 100 基础高频字、小学 1–6 年级课标识字表、HSK 1–6 字表）
- **SQLite Schema（只读索引优化，总包体控制在 ≤ 18 MB）**：
  ```sql
  CREATE TABLE hanzi (
      char TEXT PRIMARY KEY NOT NULL,
      unicode INTEGER NOT NULL,
      pinyin_json TEXT NOT NULL,
      pinyin_ascii TEXT NOT NULL,     -- 空格分隔，供 PREFIX 检索
      radical TEXT NOT NULL,
      stroke_count INTEGER NOT NULL,
      def_zh TEXT NOT NULL,
      def_en TEXT NOT NULL,
      words_json TEXT NOT NULL,
      grade_level INTEGER,
      hsk_level INTEGER,
      strokes_blob BLOB NOT NULL      -- zlib 压缩的 JSON（strokes + medians）
  );
  CREATE INDEX idx_hanzi_pinyin ON hanzi(pinyin_ascii);
  CREATE INDEX idx_hanzi_radical ON hanzi(radical, stroke_count);
  CREATE INDEX idx_hanzi_grade ON hanzi(grade_level);
  CREATE INDEX idx_hanzi_hsk ON hanzi(hsk_level);
  ```
- **产物校验**：脚本自动计算 `hanzi_v1.sqlite` 的 SHA-256，写入 `content_manifest.json`，并在构建结束时验证：
  - 总字数 ≥ 9,000（完整构建模式）或 `--sample 200`（M0 快速开发模式）；
  - 每条记录 `len(strokes) == len(medians) == stroke_count > 0`；
  - 免费 100 字与小学 1 年级字表 100% 命中无缺失。

---

## 7. StoreKit 2 变现与免费额度方案

### 7.1 商品矩阵（对接 `EduStore.StoreProductDescriptor`）

| Product ID | `StoreProductKind` | `grantsPro` | CN / US 锚定价 | 解锁权益 |
|---|---|---|---|---|
| `com.hanwang.inkhanzi.pro.lifetime` | `.lifetime` | `true` | ¥38 / $9.99 | **全量永久解锁**：全部 9,000 字练习、所有内建字帖包（教材同步/HSK/姓名定制）、无限次 A4 字帖导出、家长周报 PDF |
| `com.hanwang.inkhanzi.pack.primary_sync` | `.nonConsumablePack` | `false` | ¥12 / $2.99 | 单独解锁小学 1–6 年级教材同步字表与对应字帖导出 |
| `com.hanwang.inkhanzi.pack.hsk` | `.nonConsumablePack` | `false` | ¥12 / $2.99 | 单独解锁 HSK 1–6 全级别字表与对应字帖导出 |
| `com.hanwang.inkhanzi.pack.custom_name` | `.nonConsumablePack` | `false` | ¥6 / $1.99 | 单独解锁姓名与任意长文本（最多 20 字/次）定制字帖与无限次姓名 PDF 导出 |

### 7.2 免费额度规则（`EduStore.QuotaGate`）
- **免费可练字集**：内置精选 100 个基础高频汉字（涵盖一二年级核心独体字与基本笔画代表字如「永」「木」「水」「火」「山」「大」「人」等），永久免费无期限，含完整 3 秒笔顺动画、逐笔判定、朗读与 FSRS 复习。
- **免费字帖导出**：每日免费导出 **1 张** A4 字帖 PDF（按本地自然日重置计数，持久化至 `AtomicJSONStore`）。
- **买断优先呈现**：Paywall 首推「永久买断 ¥38（含全部字帖包）」，下方提供「仅需单项字帖包」折叠选项，清晰标注「一次付费，无自动续费订阅」，迎合家长群体对订阅疲劳的偏好。
- **离线权益兜底**：完全依赖 `EduStore.EntitlementSnapshot` 本地持久化缓存 + 启动监听 `Transaction.updates` + 设置页「恢复购买」按钮。

---

## 8. 隐私权限与审核合规（含 4.3 防护与家长门控）

### 8.1 权限与 `PrivacyInfo.xcprivacy`
- **零敏感系统权限**：不请求相机、麦克风、相册写权限（PDF 通过 `UIActivityViewController` / `ShareLink` 交给系统分享与打印）、定位、通知非强制（仅当用户主动开启每日练字提醒时请求本地通知 `UNUserNotificationCenter`）。
- **`PrivacyInfo.xcprivacy`**：
  - `NSPrivacyTracking`: `false`
  - `NSPrivacyTrackingDomains`: `[]`
  - `NSPrivacyCollectedDataTypes`: `[]`（100% 离线本地存储，不向开发者服务器发送任何数据）
  - `NSPrivacyAccessedAPITypes`: 声明 `NSPrivacyAccessedAPICategoryUserDefaults`（原因 `CA92.1`，仅用于读写本应用设置与 `EduStore` 权益缓存）。

### 8.2 家长门控（Parental Gate，针对 Kids/Education 审核要求）
- **触发时机**：任何指向 StoreKit 购买页（`InkPaywallView`）、恢复购买、家长周报外部分享或开源链接跳转前，若当前处于儿童保护模式（默认开启，家长可在设置通过门控后关闭），必须先弹出 `ParentalGateSheet`。
- **实现方式**：动态随机生成两位数的简单乘法或加法口算题（如「请家长作答：`14 + 27 = ?`」或「`7 × 8 = ?`」），提供 4 个数字按钮，答错自动换题，严禁硬编码固定密码。

### 8.3 App Store 4.3 防护与开源合规
- **4.3 独立性**：宣纸材质背景、朱砂印章反馈、底部 3-Tab + 全屏宣纸临摹台、`InkHanziCore` 专属笔画 DTW 引擎均完全独立，不与产品线其他 App 共享任何 UI 视图。
- **开源许可合规**：在「设置 → 开源许可」完整展示 `docs/NOTICE.md` 中的 Arphic PL、LGPL-3.0（含原始/衍生数据文件获取方式说明）、OFL-1.1（`kose-font` 不单独售卖字体声明）及 MIT 许可声明。

---

## 9. Codex 里程碑与单元测试用例清单

### 9.1 里程碑分解（对应 `AGENTS.md`）
- **M0**：`project.yml` + `Packages/InkHanziCore` + `Scripts/build_hanzi_db.py` + 200 字样本 DB + `InkHanzi.storekit` + `PrivacyInfo.xcprivacy`。
- **M1**：`StrokeNormalizer` + `DTWMatcher` + `StrokeEvaluator` + `DailyPlanEngine` + 全套核心单测。
- **M2**：宣纸 DesignSystem + 3-Tab 导航 + 3 秒笔顺动画 + 手指/Pencil 实时逐笔判定 + 词义卡片 + `AVSpeechSynthesizer`。
- **M3**：`CopybookPDFGenerator`（田字格/米字格/`kose-font`）+ `WeeklyReportPDFGenerator` + 预览与系统分享/打印。
- **M4**：`EduStore` 买断与 3 个单包 + `QuotaGate` + `ParentalGateSheet` + 双语本地化 + `OpenSourceNoticesView` + Release 构建验证。

### 9.2 `InkHanziCoreTests` 必测用例清单（≥ 25 个核心断言）

| 测试套件 | 核心测试用例 | 预期结果 |
|---|---|---|
| `StrokeNormalizerTests` | 1. `makemeahanzi` `(0, 900)` 映射至 `(0, 0)`，`(1024, -124)` 映射至 `(1, 1)`<br>2. 2 点直线重采样为 32 点等距<br>3. 零长度点画（全部重合点）重采样不产生 `NaN` | 误差 `< 1e-6`，无 `NaN`/崩溃 |
| `DTWMatcherTests` | 4. 完全相同轨迹 DTW 距离 = 0<br>5. 匀速平移 `0.05` 轨迹 DTW 距离 ≈ `0.05`<br>6. 变速书写（前半慢、后半快）同一路径在 `window=6` 下 DTW `< 0.03` | 精确匹配数学预期 |
| `StrokeEvaluatorTests` | 7. 标准横/竖/撇/捺准确临摹 → `.excellent` (`score >= 85`)<br>8. 轻微手抖（振幅 `0.025` 正弦噪声）→ `.excellent` 或 `.acceptable`<br>9. 倒笔横画（从右向左）→ `.retry(.reversedDirection)`<br>10. 倒笔竖画（从下向上）→ `.retry(.reversedDirection)`<br>11. 复杂折笔（「永」第 2 笔横折钩）正写通过、只写横不写折拒绝<br>12. 点画（「永」第 1 笔点）短距离准确落点通过、远偏移拒绝<br>13. 全屏乱画涂鸦（高覆盖但极低精密度）→ `.retry(.offTrack)`<br>14. 仅画前 20% 长度 → `.retry(.tooShortOrLong)`<br>15. 起笔严重偏离（`dStart > 0.25`）→ `.retry(.wrongStartPoint)` | 100% 符合判定预期，无误判 |
| `DailyPlanEngineTests` | 16. 每日 5 字计划优先排入到期 FSRS 复习字，再补新字<br>17. 免费用户仅从 100 字免费池取新字，Pro 用户可跨全库取字<br>18. 误笔率到 FSRS 评分推荐映射（0 错高分 → `.easy`，4 错 → `.again`） | 队列数量与排序准确 |
| `CopybookPDFTests` | 19. 导出 1 字/5 字/15 字自动分页（9 行/页）<br>20. 生成 `Data` 以 `%PDF-` 开头且字节数 `> 2048`<br>21. 田字格与米字格模式均可无异常生成<br>22. 家长周报 PDF 在 0 练习记录与 7 天满记录下均可正常渲染 | 全部通过，无空页或越界 |
| `HanziRepositoryTests` | 23. 按汉字、无声调拼音 `yong`、部首 `水` 检索命中<br>24. `ContentManifest` SHA-256 校验通过与篡改报错 | 检索 < 15ms，校验准确 |
