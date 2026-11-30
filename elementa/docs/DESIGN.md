# 元物质 (Elementa) · 技术与产品设计规格书

> 版本：v1.0（Wave 1）  
> 目标平台：iOS 17.0+（iPhone & iPad）  
> 核心技术栈：Swift 6.0 · SwiftUI · `@Observable` · StoreKit 2 · `EduCoreKit`（`EduStore`, `EduContent`）

---

## 1. 产品定位与核心循环

### 1.1 产品定位
**元物质（Elementa）** 是一款 100% 离线运行的原生化学工具台与元素速查手册，面向初高中理科学生、AP/IB/A-Level 化学学习者以及大学基础化学学生。产品拒绝臃肿网课和拍照搜题外挂，以**工程蓝图级精密仪器手感**整合「118 元素周期表 + 精确数学矩阵配平 + 摩尔/浓度/pH 计算 + 酸碱盐溶解性现象 + 即时变式巩固测验」。

### 1.2 核心循环（Core Loop）

```text
[1. 输入化学方程式]
   专用化学快捷键键盘（高频元素/下标/→/·/()/⁺⁻）
   （v1.1 预留 EquationOCRProvider 视觉识别接口）
           │
           ▼
[2. 精确有理数 RREF 自动配平]
   荧光反应青高亮化学计量系数 + 可展开矩阵消元步骤详解（Pro）
           │
           ▼
[3. 联动定量计算与反应现象]
   一键带入任意物种查摩尔质量/浓度/pH + 琥珀告警高亮沉淀↓/气体↑与颜色
           │
           ▼
[4. 生成 3 道同类型变式测验]
   程序化生成系数填空 / 缺项补全 / 定量计算 / 沉淀共存题（Pro）
           │
           ▼
[5. 离线错题复练队列]
   答错题自动写入轻量本地复练队列，按间隔巩固
```

### 1.3 成功指标（KPI）
- **D7 留存率**：≥ 20%（作业期高频查元素、配平核对、摩尔质量与 pH 速算驱动复访）
- **买断转化率**：≥ 3%（高性价比 ¥28 / $6.99 永久买断解锁配平详解、完整溶解性表与变式错题复练）
- **核心算法验收**：100+ 经典方程式测试集（初高中、氧化还原、离子、水合物、多解与非法输入）配平与诊断准确率 **100%**。

---

## 2. 专属视觉设计系统与交互规范

为构建不可复制的硬核理科辨识度并严格满足 App Store 4.3 差异化，元物质采用**「实验室工程蓝图（Blueprint Dark · 默认）」**主视觉，同时提供**「浅色实验笔记（Lab Notebook Light）」**切换。

### 2.1 色彩 Token（`BlueprintPalette`）

| Token 名称 | Blueprint Dark（蓝图深蓝 · 默认） | Lab Notebook Light（实验笔记 · 浅色） | 用途说明 |
|---|---|---|---|
| `blueprintCanvas` | `#0B192C`（实验室深蓝） | `#F4F7FA`（工程图纸白） | 全局底色，叠加 24pt 蓝图方格坐标线 |
| `panelSurface` | `#132743`（精密面板蓝） | `#FFFFFF`（纯白实验卡） | 工作台面板、周期表详情卡、计算器模块 |
| `panelElevated` | `#1B3559`（高阶仪表蓝） | `#EAF1F8`（淡蓝工具条） | 化学键盘按键、分段切换底座 |
| `gridLine` | `#2E8BC0`（22% 不透明度） | `#94A3B8`（24% 不透明度） | 工程坐标网格、仪表刻度线、卡片细边框 |
| `textPrimary` | `#E8F1F8`（冷白刻度字） | `#0F2942`（深蓝钢笔墨） | 化学式正文、元素符号、核心数值 |
| `textSecondary` | `#8BA9C4`（蓝灰辅字） | `#4B6584`（灰蓝辅字） | 原子序数、单位、次级参数 |
| `reactionCyan` | `#38BDF8`（荧光反应青） | `#0284C7`（实验钴青） | 配平计量系数高亮、激活控件、主 CTA |
| `precipitateAmber` | `#F59E0B`（告警沉淀琥珀） | `#D97706`（深琥珀） | 沉淀 `↓` / 气体 `↑` 徽章、无解/语法错误告警 |
| `balancedEmerald` | `#10B981`（滴定翠绿） | `#059669`（深翠绿） | 配平守恒验证通过标识、测验答对 |

### 2.2 字体与化学式排版规范（`BlueprintTypography`）
- **数值与化学式**：全部使用等宽字体（`Font.system(..., design: .monospaced)`）并开启 `.monospacedDigit()`，杜绝参数跳动。
- **Unicode 上下标渲染引擎（`FormulaUnicodeFormatter`）**：所有化学式实时格式化输出规范 Unicode 字符，如 `H₂SO₄`、`Fe³⁺`、`MnO₄⁻`、`CuSO₄·5H₂O`、`2KMnO₄ + 5H₂O₂ + 3H₂SO₄ → K₂SO₄ + 2MnSO₄ + 5O₂↑ + 8H₂O`。
- **计量系数高亮**：配平结果中的系数单独以 `reactionCyan` 加粗高亮，与物种化学式形成清晰视觉层级；`↓` 与 `↑` 符号以 `precipitateAmber` 标注。
- **周期表元素格细节**：左上角原子序数（等宽小号）、右上角相对原子质量（精确到小数点后 2–3 位）、中央加粗元素符号、底部中英文名，左上/右边缘带 2pt 族色标条。

### 2.3 专属微交互规范
1. **专用化学快捷键键盘（`ChemKeyboardView`）**：
   - 替代系统默认全键盘，无需反复切大小写与符号页。
   - 布局为 4 行精密按键：
     - 第 1 行（高频元素快键，可左右滑动扩展）：`H` `O` `C` `N` `S` `Cl` `Na` `K` `Ca` `Fe` `Cu` `Ag` `Ba` `Al` `Mn`
     - 第 2 行（操作符与括号）：`+` `→` `(` `)` `[` `]` `·` `⁺` `⁻` `e⁻`
     - 第 3–4 行（数字 `0–9`、常用原子团快捷片 `OH` `SO4` `NO3` `CO3` `NH4`、`退格`、`清空`、`立即配平`）。
   - 同时保留右上角小切换键呼出系统全键盘（用于输入生僻元素如 `W`、`Pt`、`La`）。
2. **即时守恒核对仪表**：配平完成后底部显示精简「原子守恒校验条」（例如 `Fe: 2=2 · O: 3=3 · C: 3=3 · q: 0=0`），绿灯指示守恒，强化科学严谨感。
3. **周期表热图过渡**：切换着色模式（族分类 / 标准状态 / 电负性 / 原子半径 / 第一电离能）时，118 个元素格以平滑颜色渐变过渡，顶部同步显示工程图例刻度尺。

---

## 3. 信息架构与核心页面规格

### 3.1 导航骨架（严格差异化：双焦点工具台，无传统 4-Tab 底栏）

- **顶部精密导航栏**：
  - 居中双焦点分段控件：**「方程式工作台」** | **「周期表」**
  - 右侧图标入口：溶解性表快捷按钮（烧杯/矩阵图标）、设置与主题切换按钮。
- **底部紧凑浮动入口条（Floating Lab Dock）**：
  - 左侧：计算器快捷切换胶囊（摩尔质量 / 浓度与稀释 / pH）
  - 右侧：变式测验与错题复练计数徽章（如「错题复练 · 3」）。
- **iPad 横屏增强**：方程式工作台左右双栏展示（左侧输入 + 键盘 + 历史记录，右侧实时配平结果 + 消元步骤 + 物种摩尔质量/沉淀联查）。

### 3.2 核心页面详细规格

| 页面 / 模块 | 核心组件与行为 |
|---|---|
| **`EquationWorkbenchView`（方程式工作台）** | 上部蓝图显示框展示当前格式化化学方程式（可点击光标编辑或一键选用经典示例）；配平结果卡高亮展示最小整数系数、原子/电荷守恒条及产物沉淀/气体现象徽章；结果下方提供 3 个即时动作：①「查看配平步骤」（展开 RREF 矩阵与消元推导，Pro 解锁）、②「计算此方程式摩尔质量」（一键带入各物种）、③「生成 3 道同类型变式题」（Pro 解锁，含每日免费体验 1 次）。 |
| **`PeriodicTableView`（118 元素周期表）** | 支持双指缩放（`0.65x–2.2x`）与二维流畅滚动的完整 18 列标准长式周期表（含第 6/7 周期下方镧系 57–71 与锕系 89–103）；顶部蓝图筛选栏支持搜索（符号/中文名/英文名/序数）与 5 种着色模式切换；点击任意元素弹出 `ElementDetailSheet`（电子层排布环图、标准原子量、电子排布式、常见氧化态、电负性、熔沸点、密度、标准物态）。 |
| **`CalculatorsSheet`（理化计算器组）** | 3 个精密子面板：① **摩尔质量计算器**（输入任意化学式如 `CuSO4·5H2O`，实时输出摩尔质量 `249.685 g/mol`、各元素质量占比柱状条、质量 ↔ 物质的量换算）；② **溶液浓度与稀释**（$c = n/V$ 与 $c_1V_1 = c_2V_2$ 四缺一自动反算）；③ **酸碱 pH / pOH 计算器**（支持常见强酸强碱与内置弱酸弱碱 $K_a/K_b$ 库，支持自定义 $K_a$ 输入）。 |
| **`SolubilityMatrixSheet`（酸碱盐溶解性矩阵）** | 14 种中学常见阳离子 × 11 种常见阴离子交互二维蓝图矩阵，单元格用颜色与代码清晰标注：`S`（易溶）、`SS`（微溶）、`I`（难溶沉淀 `↓`）、`D`（水中分解/双水解/挥发）或 `—`（不存在）；点击任意沉淀格弹出沉淀颜色、化学式及典型生成离子方程式。免费版开放前 5×5 核心离子交集预览，Pro 解锁完整 14×11 矩阵与离子共存检测器。 |
| **`VariantQuizSheet` & `MistakeReviewView`** | 每次围绕当前方程式或选定反应类型（化合/分解/置换/复分解/氧化还原）生成 3 道变式题；答题后立即给出推导解析；答错题自动加入离线错题队列（显示待复练计数，按 10m / 1d / 3d / 7d 递增巩固）。 |
| **`SettingsView`（设置与合规）** | 主题切换（蓝图深蓝 / 浅色实验笔记 / 跟随系统）、原子量精度设置（2 位 / 4 位小数）、清空配平历史、已购权益与「恢复购买」、**开源许可与数据来源声明（`OpenSourceNoticesView`，完整呈现 `docs/NOTICE.md`）**。 |

---

## 4. 技术架构与完整 `project.yml` 模板

### 4.1 模块依赖图

```text
Elementa (iOS App Target: SwiftUI + 蓝图视觉系统 + 化学键盘)
 ├── ElementaCore (Packages/ElementaCore — 纯 Swift 6，macOS 可跑 swift test)
 │    └── EduContent (from ../EduCoreKit — ContentManifest, BundleContentLoader, AtomicJSONStore)
 └── EduStore        (from ../EduCoreKit — StoreKit 2 买断状态机与 QuotaGate)
```

> 说明：元物质错题复练使用轻量本地间隔队列（`MistakeQueueStore` 基于 `EduContent.AtomicJSONStore`），不链接 `EduSRS`、`EduPDF`、`EduAudio` 或 `EduGeo`，严格遵守 `EduCoreKit` 按需引入原则。

### 4.2 完整 `project.yml` 模板

> Codex 在 M0 阶段直接以本模板生成 `elementa/project.yml` 并执行 `xcodegen generate`。

```yaml
name: Elementa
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
  ElementaCore:
    path: Packages/ElementaCore

targets:
  Elementa:
    type: application
    platform: iOS
    deploymentTarget: "17.0"
    sources:
      - path: Elementa/Sources
      - path: Elementa/Resources
        excludes:
          - "StoreKit/**"
    dependencies:
      - package: ElementaCore
        product: ElementaCore
      - package: EduCoreKit
        product: EduStore
      - package: EduCoreKit
        product: EduContent
    settings:
      base:
        PRODUCT_BUNDLE_IDENTIFIER: com.hanwang.elementa
        PRODUCT_NAME: Elementa
        INFOPLIST_KEY_CFBundleDisplayName: 元物质
        INFOPLIST_KEY_LSApplicationCategoryType: public.app-category.reference
        INFOPLIST_KEY_UIApplicationSceneManifest_Generation: YES
        INFOPLIST_KEY_UILaunchScreen_Generation: YES
        INFOPLIST_KEY_UISupportedInterfaceOrientations_iPhone: "UIInterfaceOrientationPortrait UIInterfaceOrientationLandscapeLeft UIInterfaceOrientationLandscapeRight"
        INFOPLIST_KEY_UISupportedInterfaceOrientations_iPad: "UIInterfaceOrientationPortrait UIInterfaceOrientationPortraitUpsideDown UIInterfaceOrientationLandscapeLeft UIInterfaceOrientationLandscapeRight"
        ASSETCATALOG_COMPILER_APPICON_NAME: AppIcon
        GENERATE_INFOPLIST_FILE: YES
    info:
      path: Elementa/Resources/Info.plist
      properties:
        CFBundleDisplayName: "$(INFOPLIST_KEY_CFBundleDisplayName)"
        CFBundleShortVersionString: "$(MARKETING_VERSION)"
        CFBundleVersion: "$(CURRENT_PROJECT_VERSION)"
        ITSAppUsesNonExemptEncryption: false

  ElementaTests:
    type: bundle.unit-test
    platform: iOS
    deploymentTarget: "17.0"
    sources:
      - path: Elementa/Tests
    dependencies:
      - target: Elementa
      - package: ElementaCore
        product: ElementaCore
    settings:
      base:
        PRODUCT_BUNDLE_IDENTIFIER: com.hanwang.elementa.tests
        GENERATE_INFOPLIST_FILE: YES

schemes:
  Elementa:
    build:
      targets:
        Elementa: all
        ElementaTests: [test]
    run:
      config: Debug
      storeKitConfiguration: Elementa/Resources/StoreKit/Elementa.storekit
    test:
      config: Debug
      targets:
        - ElementaTests
```

---

## 5. 核心算法与引擎详细规格

所有解析、线性代数、理化计算与变式题逻辑全部下沉至 `Packages/ElementaCore`，纯 Swift 6 无 UI 依赖。

### 5.1 递归下降化学式 Parser（`FormulaParser`）

#### 1) 输入预处理归一化
- 将 Unicode 下标 `₀–₉` 转为 ASCII `0–9`；
- 将 Unicode 上标 `⁰–⁹⁺⁻` 转为显式电荷语法 `^<num><+|->`（例如 `Fe³⁺` → `Fe^3+`，`MnO₄⁻` → `MnO4^-`，`SO₄²⁻` → `SO4^2-`）；
- 方程式箭头归一化：`==`, `===`, `=`, `->`, `-->`, `→`, `⇌`, `<=>` 统一识别为反应分隔符（有且仅有一个分隔符）；
- 忽略尾随物态与现象标注 `(s)`, `(l)`, `(g)`, `(aq)`, `↓`, `↑`，并记录为 `SpeciesPhase?` 元数据。

#### 2) EBNF 文法定义
```ebnf
Equation    ::= TermList Arrow TermList
TermList    ::= Term ( "+" Term )*
Term        ::= [ LeadingInt ] HydrateChain [ Charge ] [ Phase ]
HydrateChain::= HydratePart ( ("·" | "." | "*") HydratePart )*
HydratePart ::= [ MultiplierInt ] GroupSeq
GroupSeq    ::= Unit+
Unit        ::= ( Element | "(" GroupSeq ")" | "[" GroupSeq "]" | "{" GroupSeq "}" ) [ SubscriptInt ]
Element     ::= ElectronToken ("e") | ValidElementSymbol (118 元素表贪心匹配 2 字母优先)
Charge      ::= "^" [ Int ] ("+" | "-")
              | [ Int ] ("+" | "-")       (* 仅当位于 Term 末尾且符合离子写法，如 Fe3+, MnO4-, SO4^2- *)
```

#### 3) 关键歧义消解与边界条件
- **2 字母元素优先匹配**：解析 `Co` 时优先命中钴 `Co`；解析 `CO` 时 `C` + `O`（严格区分大小写，首个字母大写，第二字母必须小写）。
- **电子物种 `e-` / `e^-`**：支持半反应（如 `MnO4- + 8H+ + 5e- -> Mn2+ + 4H2O`），解析为 `atoms = [:]`, `charge = -1`。
- **结晶水倍数**：`CuSO4·5H2O` 解析为 `Cu:1, S:1, O:9, H:10`；嵌套水合物 `KAl(SO4)2·12H2O` 正确累加。
- **末尾数字与电荷区分**：如 `Fe3+` 中 `3` 属于电荷而非下标（因为后面紧跟 `+` 且无 `^`），而 `NH4+` 中 `4` 属于 `H` 的下标、电荷为 `+1`（歧义规则：若数字紧跟在已知多原子离子或元素后且直接跟单一 `+`/`-`，优先支持显式 `^` 如 `SO4^2-`；对于常见无 `^` 写法，查内置歧义消解规则：单元素后 `<digit>+/-` 如 `Fe3+`/`Ca2+`/`O2-` 视作电荷，特例 `O2-` 与 `O2^2-` 提示使用 `^` 消除歧义，而 `NH4+`/`H3O+`/`MnO4-`/`Cr2O7^2-` 中常见原子团后缀按标准离子解析）。推荐键盘输出电荷统一带 `⁺`/`⁻`/`²⁺`/`²⁻`/`³⁺`，从源头彻底消除歧义！
- **错误诊断**：遇到非法元素（如 `Xx`）、未闭合括号 `Ca(OH2`、零下标 `H0O`、空反应侧 `H2 + O2 ->`、超大下标（`> 10_000` 防恶意输入溢出）时，抛出携带精确字符偏移 `index: Int` 的 `FormulaParseError`。

### 5.2 精确有理数与 RREF 矩阵配平器（`Fraction` + `EquationBalancer`）

#### 1) 溢出安全的精确有理数 `Fraction`（兼容 iOS 17，不依赖 iOS 18 `Int128`）
```swift
public struct Fraction: Equatable, Comparable, Sendable, CustomStringConvertible {
    public let num: Int64
    public let den: Int64 // 始终 > 0，且 gcd(|num|, den) == 1

    public init(_ n: Int64, _ d: Int64 = 1) throws {
        guard d != 0 else { throw BalancerError.divisionByZero }
        if n == Int64.min || d == Int64.min { throw BalancerError.arithmeticOverflow }
        let sign: Int64 = d < 0 ? -1 : 1
        let absN = abs(n)
        let absD = abs(d)
        let g = Self.gcd(absN, absD)
        self.num = (n / g) * sign
        self.den = absD / g
    }
}
```
- **防溢出预约分乘法**：计算 $\frac{a}{b} \times \frac{c}{d}$ 前，先分别求 $g_1 = \gcd(|a|, d)$ 与 $g_2 = \gcd(|c|, b)$，再对 $(a/g_1) \times (c/g_2)$ 与 $(b/g_2) \times (d/g_1)$ 使用 `multipliedReportingOverflow` 检查溢出。
- **防溢出加法**：计算 $\frac{a}{b} + \frac{c}{d}$ 前，先求 $g = \gcd(b, d)$，通分分母为 $(b/g) \times d$，全程使用 `multipliedReportingOverflow` 与 `addingReportingOverflow`，任一步溢出立即抛出 `BalancerError.arithmeticOverflow`，绝不发生运行时 Trap 崩溃。

#### 2) 守恒矩阵构建与高斯-约旦消元（RREF）
设反应物有 $r$ 个物种 $R_0, \dots, R_{r-1}$，生成物有 $p$ 个物种 $P_0, \dots, P_{p-1}$，总列数 $m = r + p$。
1. 收集所有物种出现的元素集合 $E = [e_0, \dots, e_{k-1}]$（按字母序稳定排序）。
2. 构建矩阵 $A$：
   - 对每个元素行 $i \in [0, k)$：
     $$A[i, j] = \begin{cases} +\text{count}(R_j, e_i), & 0 \le j < r \\ -\text{count}(P_{j-r}, e_i), & r \le j < m \end{cases}$$
   - 若任意物种电荷 $q_j \ne 0$，追加一行**电荷守恒行** $k$：
     $$A[k, j] = \begin{cases} +q_j, & 0 \le j < r \\ -q_j, & r \le j < m \end{cases}$$
3. 执行精确有理数 **Gauss-Jordan RREF 消元**：
   ```swift
   var pivotRow = 0
   var pivotCols: [Int] = []
   for col in 0..<m {
       guard pivotRow < rowCount else { break }
       // 寻找当前列第一个非零元作为主元行
       guard let found = (pivotRow..<rowCount).first(where: { matrix[$0][col].num != 0 }) else {
           continue
       }
       if found != pivotRow { matrix.swapAt(found, pivotRow); recordStep(.swap(found, pivotRow)) }
       let pivotVal = matrix[pivotRow][col]
       if pivotVal != .one {
           for c in col..<m { matrix[pivotRow][c] = try matrix[pivotRow][c] / pivotVal }
           recordStep(.scale(pivotRow, by: try .one / pivotVal))
       }
       for r in 0..<rowCount where r != pivotRow && matrix[r][col].num != 0 {
           let factor = matrix[r][col]
           for c in col..<m {
               matrix[r][c] = try matrix[r][c] - (factor * matrix[pivotRow][c])
           }
           recordStep(.eliminate(target: r, source: pivotRow, factor: factor))
       }
       pivotCols.append(col)
       pivotRow += 1
   }
   ```
4. **零空间求解与分类**：
   - 自由列集合 $F = \{0 \dots m-1\} \setminus \text{pivotCols}$。
   - 对每个自由列 $f \in F$，构造基础解向量 $v^{(f)} \in \mathbb{Q}^m$：
     - $v^{(f)}[f] = 1$；其他自由列位置为 $0$；
     - 对每个主元行 $i$ 对应主元列 $p_i$：$v^{(f)}[p_i] = -A_{\text{rref}}[i, f]$。
   - **情况 A（$|F| = 0$）**：只有零解 → 返回 `.unbalanceable(.onlyTrivialSolution)`（如 `H2 + O2 -> CO2`）。
   - **情况 B（$|F| = 1$，唯一解，占 99% 经典反应）**：
     - 将唯一基础解向量 $v$ 乘以所有分母的最小公倍数 `LCM`，得到整数向量 $c \in \mathbb{Z}^m$；
     - 若所有分量均为负数则整体取反；
     - 若存在任意 $c_j \le 0$（例如物种写错反应侧，如 `H2O + O2 -> H2`）→ 返回 `.unbalanceable(.nonPositiveCoefficients)` 并高亮问题物种；
     - 全体除以 $\gcd(c_0, \dots, c_{m-1})$ 得最小正整数解 → 返回 `.unique(coefficients: c, steps: steps)`。
   - **情况 C（$|F| \ge 2$，多自由变量 / 独立反应叠加）**：
     - 例如 `C + O2 -> CO + CO2` 或 `KMnO4 + H2O2 + H2SO4 -> K2SO4 + MnSO4 + O2 + H2O`。
     - 将每个基础解向量整数化为 $B = [b^{(1)}, \dots, b^{(d)}]$；
     - 尝试寻找一组最小正整数线性组合（例如令各自由参数 $t_i \in \{1, 2, 3\}$ 枚举搜索使全部物种系数 $> 0$ 的最简组合），返回 `.multipleSolutions(sampleCoefficients: best, basis: B, steps: steps)`，并在 UI 明确提示「该方程式包含多个独立反应，存在无穷组配平比例，已给出一组最简正整数解」。
5. **强不变式后置校验（Post-Condition Assertion）**：
   无论唯一解还是多解样本，返回前必须再次遍历原始 `ParsedEquation` 核对：
   - 每个系数 $c_j \ge 1$；
   - 每个元素左右两侧原子总数严格相等；
   - 左右两侧总电荷严格相等；
   - 唯一解满足 $\gcd(c_0, \dots, c_{m-1}) == 1$。

### 5.3 理化计算器数学公式（`MolarMassCalculator` & `SolutionCalculator`）
- **摩尔质量**：$M = \sum_{e} \text{count}(e) \cdot A_r(e)$（采用 IUPAC 2021 标准原子量），质量分数 $w_e = \frac{\text{count}(e) \cdot A_r(e)}{M} \times 100\%$。
- **摩尔浓度与稀释**：$c = n / V$（$V$ 自动支持 `mL`/`L` 换算）；稀释公式 $c_1 V_1 = c_2 V_2$，输入任意 3 项自动解第 4 项，校验分母 $> 0$。
- **强酸/强碱 pH（含极稀溶液水电离修正）**：
  设等效酸浓度 $c_a = k \cdot c$（$k$ 为元数，如 $\text{H}_2\text{SO}_4$ 取 2），考虑 $K_w = 1.0 \times 10^{-14}$：
  $$[\text{H}^+] = \frac{c_a + \sqrt{c_a^2 + 4 K_w}}{2}, \qquad \text{pH} = -\log_{10}[\text{H}^+]$$
  （即使输入 $10^{-8}\text{ mol/L}$ 极稀盐酸也能正确得出 $\text{pH} \approx 6.98$ 而非错误的 $8.0$！强碱对称求 $[\text{OH}^-]$ 再得 $\text{pH} = 14 - \text{pOH}$）。
- **弱酸/弱碱 pH（一元二次精确求根）**：
  解 $K_a = \frac{x^2}{c - x} \Rightarrow x^2 + K_a x - K_a c = 0$：
  $$[\text{H}^+] = \frac{-K_a + \sqrt{K_a^2 + 4 K_a c}}{2}$$
  同时内置常见弱酸/弱碱常数（$\text{CH}_3\text{COOH}\;1.75\times 10^{-5}$、$\text{H}_2\text{CO}_3\;4.3\times 10^{-7}$、$\text{HF}\;6.8\times 10^{-4}$、$\text{NH}_3\cdot\text{H}_2\text{O}\;1.76\times 10^{-5}$ 等）。

### 5.4 程序化变式题生成器（`VariantQuizGenerator`）
基于当前已配平方程式 + 离线反应模板库（`reaction_templates_v1.json`，覆盖化合、分解、置换、复分解、氧化还原 5 类共 60+ 标准反应事实）程序化生成 3 道不重复变式题（支持传入确定性 `SeededRandomNumberGenerator` 供单测 100% 复现）：
1. **系数配平题**：隐藏目标方程式中随机 1 个物种的系数（或求全部系数之和），生成 3 个合理数值干扰项（$\pm 1, \pm 2, \times 2$）。
2. **反应现象/溶解性判断题**：基于 `SolubilityMatrix` 生成「下列离子组合在水中会产生沉淀/气体的是？」或「该反应生成的沉淀颜色为？」（4 选 1）。
3. **定量化学计量题**：随机选取干净反应物质量（如 `10.0 g` 或 `0.50 mol`），依据配平系数比计算指定产物的理论物质的量或质量，选项保留 2 位小数。

---

## 6. Swift 数据模型与离线内容管线脚本规格

### 6.1 核心 Swift 数据模型（`ElementaCore`）

```swift
import Foundation

public enum ElementCategory: String, Codable, Sendable, CaseIterable {
    case alkaliMetal, alkalineEarthMetal, transitionMetal, postTransitionMetal
    case metalloid, reactiveNonmetal, halogen, nobleGas, lanthanide, actinide, unknown
}

public enum StandardPhase: String, Codable, Sendable {
    case solid, liquid, gas, unknown
}

public struct ChemicalElement: Codable, Sendable, Identifiable, Equatable {
    public let number: Int                // 1...118
    public var id: Int { number }
    public let symbol: String             // "Fe"
    public let nameZH: String             // "铁"
    public let nameEN: String             // "Iron"
    public let atomicMass: Double         // IUPAC 2021 standard atomic weight, e.g. 55.845
    public let group: Int?                // 1...18 (nil for La/Ac series main grid position)
    public let period: Int                // 1...7
    public let gridRow: Int               // 1...10 (row 9 = Lanthanides, row 10 = Actinides)
    public let gridColumn: Int            // 1...18
    public let category: ElementCategory
    public let phase: StandardPhase
    public let electronegativity: Double? // Pauling scale
    public let atomicRadiusPm: Double?
    public let firstIonizationKJ: Double?
    public let meltingPointK: Double?
    public let boilingPointK: Double?
    public let electronConfiguration: String // "[Ar] 3d⁶ 4s²"
    public let shells: [Int]              // [2, 8, 14, 2]
    public let oxidationStates: [Int]     // [2, 3]
}

public struct ParsedSpecies: Codable, Sendable, Equatable {
    public let rawText: String
    public let formattedUnicode: String
    public let atoms: [String: Int]       // ["Fe": 1, "O": 3, ...]
    public let charge: Int                // +3, -1, 0
    public let phaseHint: String?         // "s", "l", "g", "aq"
}

public enum BalanceOutcome: Sendable, Equatable {
    case unique(coefficients: [Int], steps: [EliminationStep])
    case multipleSolutions(sampleCoefficients: [Int], basis: [[Int]], steps: [EliminationStep])
    case unbalanceable(UnbalanceableReason)
}

public struct MistakeItem: Codable, Sendable, Identifiable, Equatable {
    public let id: String
    public let question: QuizQuestion
    public var wrongCount: Int
    public var correctStreak: Int         // 连续答对 2 次出队
    public var nextReviewAt: Date
    public var lastReviewedAt: Date
}

/// v1.1 预留视觉识题接口，v1 仅定义协议不实现相机采集
public protocol EquationOCRProvider: Sendable {
    func recognizeEquation(from imageData: Data) async throws -> String
}
```

### 6.2 离线内容管线脚本规格（`Scripts/build_elements_data.py`）
- **定位**：验证并生成 `Elementa/Resources/Data/` 下的 4 个静态只读文件：
  1. `elements_118.json`：118 元素标准物理化学常量（经由 IUPAC 2021 原子量与 PubChem/NIST 公开事实交叉校验，**不包含任何第三方长篇文学性描述文本**，杜绝 CC-BY-SA 文本传染与 OSL-3.0 污染）。
  2. `solubility_v1.json`：14 阳离子 × 11 阴离子标准溶解性表、沉淀颜色及气体列表。
  3. `reaction_templates_v1.json`：60+ 中学/大学经典基础反应模板（仅供变式题生成与工作台示例）。
  4. `content_manifest.json`：记录版本号、条目数与各 JSON 的 SHA-256 哈希，运行时由 `EduContent.ContentManifest` 校验。

---

## 7. StoreKit 2 变现与免费额度方案

### 7.1 商品矩阵（对接 `EduStore.StoreProductDescriptor`）

| Product ID | `StoreProductKind` | `grantsPro` | CN / US 锚定价 | 解锁权益 |
|---|---|---|---|---|
| `com.hanwang.elementa.pro.lifetime` | `.lifetime` | `true` | ¥28 / $6.99 | **全功能永久买断**：配平矩阵步骤详解、无限变式题测验生成、完整 14×11 酸碱盐溶解性矩阵与离子共存检测、离线错题复练队列 |

### 7.2 免费 vs 买断边界（`EduStore.QuotaGate`）

| 功能模块 | 免费版 | Pro 买断（¥28 / $6.99） |
|---|---|---|
| 118 元素交互周期表（含全部 5 种着色与详情卡） | **永久完全免费** | 永久免费 |
| 基础化学方程式配平结果（最小整数系数 + 守恒条 + 沉淀/气体标注） | **永久免费** | 永久免费 |
| 摩尔质量 / 溶液浓度 / 稀释 / 强弱酸碱 pH 计算器 | **永久免费** | 永久免费 |
| 配平步骤详解（守恒矩阵 → RREF 消元推导过程） | 预览第 1 步，完整步骤锁定 | **永久解锁** |
| 完整 14×11 酸碱盐溶解性交互矩阵 | 开放核心 5×5 子集预览 | **永久解锁** |
| 程序化 3 题变式测验生成器 | 每日免费体验 1 组（3 题） | **无限次生成** |
| 离线错题复练队列 | 仅查看最近 3 条记录 | **无限容量 + 间隔复练** |

- 买断权益由 `EduStore.StoreEngine` 管理，支持本地 `.storekit` 沙盒测试、`Transaction.updates` 实时监听、离线缓存兜底与设置页「恢复购买」。

---

## 8. 隐私权限与审核合规（含 4.3 防护与家长门控）

### 8.1 权限与 `PrivacyInfo.xcprivacy`
- **零硬件敏感权限**：v1 不申请相机（OCR 仅留协议待 v1.1）、麦克风、定位、通讯录、照片库或 ATT 追踪权限。
- **`PrivacyInfo.xcprivacy`**：
  - `NSPrivacyTracking`: `false`
  - `NSPrivacyTrackingDomains`: `[]`
  - `NSPrivacyCollectedDataTypes`: `[]`
  - `NSPrivacyAccessedAPITypes`: 声明 `NSPrivacyAccessedAPICategoryUserDefaults`（原因 `CA92.1`，用于主题偏好与 `EduStore` 权益缓存）。

### 8.2 家长门控与年龄分级说明
- 本应用主分类为 `Reference`（副分类 `Education`），目标用户为中学及大学理科学习者（年龄分级 `4+`，不归入 Kids 专区）。
- 为保护未成年中学生避免误买，在 `ElementaPaywallView` 购买按钮旁清晰标明「一次性买断 · 无自动续费」，并由 Apple 原生 StoreKit 2 系统支付弹窗（Face ID / Touch ID / 家长购买前询问 Ask to Buy）完成二次确认。

### 8.3 App Store 4.3 防护与合规检查
- **视觉与骨架完全独立**：深蓝工程蓝图网格 + 等宽化学式字体 + 顶部双焦点分段工作台 + 底部紧凑浮动测验条，与同产品线其他 App（如宣纸 3-Tab 的墨字）零 UI 相似度。
- **版权清洁度**：118 元素数据基于 IUPAC / PubChem / NIST 客观科学事实独立校对构建，严禁拷贝 `periodum`（OSL-3.0）代码或数据，在「设置 → 开源许可」中清晰展示 `docs/NOTICE.md`。

---

## 9. Codex 里程碑与单元测试用例清单

### 9.1 里程碑分解（对应 `AGENTS.md`）
- **M0**：`project.yml` + `Packages/ElementaCore` + `Scripts/build_elements_data.py` + `elements_118.json` / `solubility_v1.json` / `reaction_templates_v1.json` + `Elementa.storekit` + `PrivacyInfo.xcprivacy`。
- **M1**：`FormulaUnicodeFormatter` + 递归下降 `FormulaParser` / `EquationParser` + 溢出安全 `Fraction` + RREF `EquationBalancer` + 100+ 方程式回归测试集（准确率 100%）。
- **M2**：`MolarMassCalculator` + `SolutionCalculator` + `SolubilityMatrix` + `PhenomenonDetector` + `VariantQuizGenerator` + `MistakeQueueStore` + `EquationOCRProvider` 协议。
- **M3**：蓝图双主题 DesignSystem + 双焦点工具台 + 118 周期表缩放视图 + 化学快捷键键盘 + 配平/计算/溶解性/测验完整 UI。
- **M4**：`EduStore` 买断与 `QuotaGate` + 独立蓝图 Paywall + 双语本地化 + `OpenSourceNoticesView` + Release 编译验证。

### 9.2 `ElementaCoreTests` 必测用例清单（核心验收：100+ 方程式 100% 准确）

| 测试套件 | 核心测试用例 | 预期结果 |
|---|---|---|
| `FormulaParserTests` | 1. 常规分子：`H2O`, `H2SO4`, `C6H12O6`<br>2. 嵌套括号：`Ca(OH)2`, `Al2(SO4)3`, `K4[Fe(CN)6]`, `[Cu(NH3)4]SO4`<br>3. 结晶水合物：`CuSO4·5H2O`, `Na2CO3.10H2O`, `KAl(SO4)2·12H2O`<br>4. 离子与电子：`MnO4-`, `Cr2O7^2-`, `Fe3+`, `NH4+`, `e-`, Unicode `Fe³⁺`/`SO₄²⁻`<br>5. 物态标注忽略：`AgCl(s)`, `CO2(g)`, `HCl(aq)`<br>6. 异常语法：`Xx2O3`、`Ca(OH2`、`H0O`、`Al2()3` | 原子字典与电荷 100% 准确；非法输入返回精确字符位置错误，零崩溃 |
| `FractionTests` | 7. 约分与负号归一化：`(-6)/(-9) == 2/3`、`4/(-6) == -2/3`<br>8. 溢出保护：`Int64.max / 1 + 1 / 1` 返回 `.arithmeticOverflow` 而非 Trap<br>9. 预约分大数乘法不误溢出 | 精确无浮点误差，无运行时崩溃 |
| `EquationBalancer100Tests` | **100+ 方程式回归集**（`Fixtures/balanced_equations_100.json`），必须覆盖：<br>• 初中基础（25 道）：`H2 + O2 -> H2O`, `Fe + O2 -> Fe3O4`, `KClO3 -> KCl + O2`, `CaCO3 + HCl -> CaCl2 + H2O + CO2`, `Fe2O3 + CO -> Fe + CO2` 等<br>• 高中氧化还原（30 道）：`Cu + HNO3 -> Cu(NO3)2 + NO + H2O`, `KMnO4 + HCl -> KCl + MnCl2 + Cl2 + H2O`, `K2Cr2O7 + FeSO4 + H2SO4 -> Cr2(SO4)3 + Fe2(SO4)3 + K2SO4 + H2O`, `FeS2 + O2 -> Fe2O3 + SO2`, `P4 + NaOH + H2O -> PH3 + NaH2PO2`, `KSCN + KIO3 + HCl -> KHSO4 + ICl + HCN + KCl + H2O` 等<br>• 离子方程式与半反应（20 道）：`MnO4- + Fe2+ + H+ -> Mn2+ + Fe3+ + H2O`, `Cr2O7^2- + C2O4^2- + H+ -> Cr3+ + CO2 + H2O`, `MnO4- + H+ + e- -> Mn2+ + H2O`, `Al + OH- + H2O -> AlO2- + H2` 等<br>• 水合物与配合物（10 道）：`CuSO4·5H2O -> CuSO4 + H2O`, `K4[Fe(CN)6] + KMnO4 + H2SO4 -> KHSO4 + Fe2(SO4)3 + MnSO4 + HNO3 + CO2 + H2O`（经典大系数挑战：`10, 122, 299 -> 162, 5, 122, 60, 60, 188`！）<br>• 多解/自由变量（5 道）：`C + O2 -> CO + CO2`, `KMnO4 + H2O2 + H2SO4 -> K2SO4 + MnSO4 + O2 + H2O`<br>• 不可配平与错误输入（10+ 道）：`H2 + O2 -> CO2`, `H2O + O2 -> H2`, `Fe -> Fe2+`, 空侧、非法元素 | **100 / 100+ 全部精确通过**；所有正整数解均通过原子与电荷双守恒断言 |
| `CalculatorTests` | 10. 摩尔质量：`H2O ≈ 18.015`, `CuSO4·5H2O ≈ 249.685`（误差 `< 0.005`）<br>11. 稀释反算：`c1=2.0, V1=50mL, V2=200mL -> c2=0.5`<br>12. 强酸极稀修正：`1e-8 M HCl -> pH ≈ 6.978`（非 8.0）<br>13. 弱酸：`0.1 M CH3COOH (Ka=1.75e-5) -> pH ≈ 2.88` | 精度达到理化教材标准 |
| `SolubilityAndQuizTests` | 14. `AgNO3 + NaCl -> AgCl + NaNO3` 自动检出 `AgCl 白↓`<br>15. `CaCO3 + 2HCl -> CaCl2 + H2O + CO2` 自动检出 `CO2↑`<br>16. 确定性种子生成 3 道变式题，选项互不重复且含唯一正解<br>17. 错题队列连续答对 2 次移出待复练队列 | 100% 命中，持久化可原子读写 |
