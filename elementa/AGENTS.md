# AGENTS.md — 元物质 (Elementa) · 化学方程式与元素

> 本项目隶属 `edu-apps` Wave 1，开始任何改动前必须同时遵守父级 [`../AGENTS.md`](../AGENTS.md) 与本文件，并严格对照 [`docs/DESIGN.md`](./docs/DESIGN.md)、[`docs/design-mockup.html`](./docs/design-mockup.html)、[`docs/COMPETITOR_RESEARCH.md`](./docs/COMPETITOR_RESEARCH.md) 与 [`docs/NOTICE.md`](./docs/NOTICE.md) 实现。
>
> **视觉与竞品事实来源（Codex 必读）**：
> - [`docs/design-mockup.html`](./docs/design-mockup.html)：**前端像素、蓝图双主题 HEX、化学键盘与周期表网格布局及 SwiftUI 组件映射的唯一视觉事实来源**，实现 `DesignSystem/` 与 `Features/` 视图时须逐屏对齐。
> - [`docs/COMPETITOR_RESEARCH.md`](./docs/COMPETITOR_RESEARCH.md)：**行业标杆 UX 与工程防踩坑指南**（专用化学键盘、有理数 RREF 配平、周期表热力着色与变式测验留存闭环），严格落实其中的「借鉴 / 避坑 / 差异化破局」矩阵。

## 1. 应用身份与工程基线

| 字段 | 值 |
|---|---|
| 产品名 | 元物质 · Elementa |
| 定位 | 离线 118 元素周期表、精确矩阵方程式配平、理化计算与变式测验工具台 |
| Bundle ID | `com.hanwang.elementa` |
| Team ID | `QY29J9ZMPU`（`CODE_SIGN_STYLE: Automatic`） |
| 最低系统 / 语言 | iOS 17.0+ / Swift 6.0（`SWIFT_STRICT_CONCURRENCY: complete`） |
| 支持设备 | `TARGETED_DEVICE_FAMILY: "1,2"`（iPhone + iPad，横竖屏适配周期表与工作台） |
| 工程管理 | XcodeGen（`project.yml` 为唯一事实来源，严禁手改 `.xcodeproj`） |
| App Store 分类 | 主分类 `Reference`，副分类 `Education` |
| 核心 Package | `Packages/ElementaCore`（纯 SwiftPM，支持 macOS 直接 `swift test`） |
| 依赖 `EduCoreKit` 子库 | `EduStore`、`EduContent` |
| 核心 KPI | D7 ≥ 20%、买断转化 ≥ 3%、100+ 经典方程式配平测试集准确率 **100%** |

## 2. 目录结构与分层架构

```text
elementa/
├── AGENTS.md
├── project.yml                         # XcodeGen 工程描述（唯一事实来源）
├── docs/
│   ├── DESIGN.md                       # 完整架构、蓝图视觉、解析与配平算法规格
│   ├── COMPETITOR_RESEARCH.md          # 竞品深度拆解与行业标杆工程/UX 方案
│   ├── design-mockup.html              # 5 屏 iPhone 16 Pro 双主题高保真交互原型与 Design Token 规范
│   └── NOTICE.md                       # 开源数据署名与 OSL-3.0 严禁复制警示
├── Scripts/
│   └── build_elements_data.py          # 离线校验与编译 118 元素 + 溶解性 + 模板 JSON
├── Packages/
│   └── ElementaCore/
│       ├── Package.swift
│       ├── Sources/ElementaCore/
│       │   ├── Models/                 # ChemicalElement, ParsedFormula, BalancedEquation, QuizQuestion
│       │   ├── Formatting/             # FormulaUnicodeFormatter (H₂SO₄, Fe³⁺, CuSO₄·5H₂O)
│       │   ├── Parser/                 # FormulaLexer, FormulaParser, EquationParser
│       │   ├── Math/                   # Fraction (Int64 checked), RationalMatrix, EquationBalancer
│       │   ├── Calculators/            # MolarMassCalculator, SolutionCalculator (c/稀释/pH)
│       │   ├── Solubility/             # SolubilityMatrix, PhenomenonDetector (沉淀↓/气体↑)
│       │   ├── Quiz/                   # VariantQuizGenerator, MistakeQueueStore
│       │   └── OCR/                    # EquationOCRProvider (v1.1 预留空协议，v1 不实现)
│       └── Tests/ElementaCoreTests/
│           ├── Fixtures/               # balanced_equations_100.json (100+ 经典测试集)
│           └── ...
├── Elementa/
│   ├── Sources/
│   │   ├── App/                        # ElementaApp, AppEnvironment, WorkbenchShell
│   │   ├── DesignSystem/               # BlueprintTheme, BlueprintGridBackground, FormulaText, MetricGauge
│   │   ├── Features/
│   │   │   ├── PeriodicTable/          # PeriodicTableView, ElementTileView, ElementDetailSheet
│   │   │   ├── EquationWorkbench/      # EquationWorkbenchView, ChemKeyboardView, BalanceStepsDrawer
│   │   │   ├── Calculators/            # MolarMassView, SolutionPHView
│   │   │   ├── Solubility/             # SolubilityMatrixSheet
│   │   │   ├── Quiz/                   # VariantQuizSheet, MistakeReviewView
│   │   │   ├── Paywall/                # ElementaPaywallView
│   │   │   └── Settings/               # SettingsView, OpenSourceNoticesView
│   │   └── Services/                   # ElementaStoreCoordinator
│   ├── Resources/
│   │   ├── Data/                       # elements_118.json, solubility_v1.json, reaction_templates_v1.json, content_manifest.json
│   │   ├── StoreKit/                   # Elementa.storekit
│   │   ├── Assets.xcassets/
│   │   ├── Localizable.xcstrings
│   │   └── PrivacyInfo.xcprivacy
│   └── Tests/
└── ElementaUITests/
```

## 3. 常用验证命令（每个里程碑必须实跑）

```bash
# 1. 生成 Xcode 工程
xcodegen generate

# 2. 运行纯 Swift 核心包单元测试（含 100+ 方程式配平回归集）
cd Packages/ElementaCore && swift test && cd -

# 3. 检查可用 iOS 模拟器并编译 App Target
xcrun simctl list devices available | grep -E "iPhone|iPad"
xcodebuild -project Elementa.xcodeproj -scheme Elementa \
  -destination 'platform=iOS Simulator,name=iPhone 16' build
```

> 若本机模拟器型号不同（如 `iPhone 17`），替换为 `xcrun simctl list devices available` 中的实际型号。

## 4. v1 范围与严格禁止清单

### v1 必做范围
- **118 元素交互周期表**：18 族 × 7 周期 + 镧系/锕系双指缩放与自由拖拽，支持按族分类、标准物态、电负性热图、原子半径、第一电离能切换着色，点击弹出精密元素仪表详情卡。
- **递归下降化学式 Parser**：支持括号嵌套（`Ca(OH)2`、`K4[Fe(CN)6]`）、结晶水（`CuSO4·5H2O`）、电荷离子（`MnO4-`、`Cr2O7^2-`、`Fe3+`、`e-`）、Unicode 上下标归一化与精确报错位置定位。
- **精确有理数 RREF 配平器**：基于溢出安全约分 `Fraction(Int64/Int64)` 的高斯-约旦消元，支持分子方程式、离子电荷守恒、水合物、多自由变量检测与消元步骤输出。
- **专用化学快捷键键盘**：高频元素、下标数字、`+`、`→`、`·`、`()`、`⁺/⁻`、`e⁻` 一键输入，实时渲染 Unicode 化学式；在 `ElementaCore` 中仅预留 `EquationOCRProvider` 协议待 v1.1 接入。
- **理化基础计算器**：摩尔质量与质量分数分解、溶液摩尔浓度/稀释（$c_1V_1=c_2V_2$）、强弱酸碱 pH/pOH（含弱酸 $K_a$ 一元二次精确求根）。
- **中学常见酸碱盐溶解性矩阵与现象识别**：自动标注产物沉淀（`↓` + 颜色）与气体（`↑`），并提供交互式阳离子 × 阴离子溶解性表。
- **程序化变式题测验 + 轻量离线错题队列**：围绕当前配平方程式或内置反应模板动态生成 3 道同类型变式题（系数填空、缺项补全、定量计算、沉淀共存），答错自动入队间隔复练。
- **StoreKit 2 买断变现**：¥28 / $6.99 永久买断（`com.hanwang.elementa.pro.lifetime`），无订阅。

### v1 明确不做（严禁擅自引入）
- 不做有机化学反应机理推导或产物预测引擎。
- 不爬取、不内置任何有版权归属的外部教辅/考试题库。
- v1 不实现拍照识题 OCR，不申请相机权限（仅保留 `EquationOCRProvider` 协议签名）。
- 不做用户账号系统、云后端、社区讨论区或广告 SDK。
- **版权红线**：严禁复制 `cagrimertbakirci/periodum`（OSL-3.0）的任何代码、JSON 或素材（详见 `docs/NOTICE.md`）。

## 5. Codex 里程碑（M0 → M4）

| 里程碑 | 交付目标 | 必须通过的验证标准 |
|---|---|---|
| **M0 工程骨架与数据校验** | 编写 `project.yml`、`Packages/ElementaCore/Package.swift`、`Scripts/build_elements_data.py`、118 元素 IUPAC 校对数据 `elements_118.json`、`solubility_v1.json`、`Elementa.storekit`、`PrivacyInfo.xcprivacy`。 | `xcodegen generate` 成功；`swift test` 验证 118 元素原子序数 1–118 连续完整且 Manifest SHA-256 校验通过；`xcodebuild build` 通过。 |
| **M1 化学式 Parser 与 RREF 配平核心** | 实现 `FormulaUnicodeFormatter`、递归下降 `FormulaParser` / `EquationParser`、溢出安全 `Fraction`、高斯-约旦 RREF `EquationBalancer`（含电荷守恒、自由变量、步骤快照）以及 `balanced_equations_100.json` 回归测试集。 | `swift test` 跑通 **100+ 经典方程式**（含初高中、大学氧化还原、离子方程、水合物、多解与非法输入），准确率 **100%**，算法覆盖率 ≥ 90%。 |
| **M2 计算器、溶解性与变式题引擎** | 实现 `MolarMassCalculator`、`SolutionCalculator`（浓度/稀释/强弱酸碱 pH）、`SolubilityMatrix`、`PhenomenonDetector`、`VariantQuizGenerator`、`MistakeQueueStore`（基于 `EduContent.AtomicJSONStore`）与 `EquationOCRProvider` 空协议。 | `swift test` 验证摩尔质量精度 `±0.002 g/mol`、强弱酸 pH 精度 `±0.01`、沉淀/气体命中率 100%、每类模板均可生成 3 道不重复变式题。 |
| **M3 蓝图工作台与 118 元素周期表 UI** | 实现专属蓝图深蓝 + 浅色实验笔记双主题 DesignSystem、双焦点工具台导航（顶部「周期表 / 方程式工作台」切换 + 底部紧凑测验入口条）、可缩放 118 元素周期表、化学快捷键键盘、配平荧光青高亮与沉淀琥珀标识、计算器与溶解性抽屉。 | 模拟器端到端跑通「输入方程式 → 配平高亮 → 查看沉淀与摩尔质量 → 生成 3 道变式题 → 错题复练」完整闭环；iPhone 竖屏与 iPad 横屏布局精密无重叠。 |
| **M4 变现、本地化与合规收尾** | 接入 `EduStore`（¥28 / $6.99 永久买断 + `QuotaGate` 精细门控免费与 Pro 功能）、独立蓝图风格 `ElementaPaywallView`、中英文 `Localizable.xcstrings`、设置页内置 `docs/NOTICE.md` 开源声明。 | 本地 `.storekit` 购买/恢复/离线重开均生效；免费与 Pro 边界符合设计规格；`swift test` 与 Release `xcodebuild` 全通过。 |
