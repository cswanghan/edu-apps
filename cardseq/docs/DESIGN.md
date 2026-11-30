# 卡序 (CardSeq) · FSRS 记忆卡 — 完整设计方案

> **版本**：v1.0 Design Spec  
> **平台**：iOS 17.0+ (iPhone & iPad) · Swift 6 · XcodeGen  
> **Bundle ID**：`com.hanwang.cardseq` · **Team ID**：`QY29J9ZMPU`  
> **App Store 分类**：Primary `Productivity` / Secondary `Education`  
> **共享引擎依赖**：`EduCoreKit` (`EduSRS`, `EduStore`, `EduContent`)  
> **核心指标目标**：D30 留存 ≥ 20%，Pro 付费转化 ≥ 5%

---

## 1. 产品定位与核心循环

### 1.1 产品定位

**卡序（CardSeq）** 是一款面向医学生、法学生、语言深度学习者、考研/考证人群与知识工作者的**原生 iOS FSRS-6 间隔重复索引卡工具**。

- **解决的核心痛点**：
  1. 传统记忆卡客户端界面停留在十年前、排程算法陈旧（SM-2 易陷入复习雪崩）、定价高昂或需要繁琐账号配置；
  2. 现有通用笔记软件缺乏真正科学的 FSRS-6 排程与高效复习手势，难以支撑每日数百张卡片的长期复习；
  3. 学习者手上已有大量 `.apkg` 历史牌组或 CSV 词表，迁移成本极高。
- **核心价值主张**：瑞士精密排版般的冷静克制 + 原生 FSRS-6 科学排程 + 无账号 iCloud 私有同步 + 零阻力 `.apkg` / CSV / Vision OCR / Apple Pencil 制卡体验。

### 1.2 核心学习循环（Core Loop）

```text
[多源建卡]
  ├── 手动创建：基础卡 / 挖空卡 {{c1::答案}} / Apple Pencil 手写卡
  ├── 批量导入：.apkg 牌组包原生解析 / CSV 映射导入
  └── 拍照摘录：Vision 端侧 OCR 拍书转正反面卡片
        ↓
[EduSRS · FSRS-6 排程引擎]
  ├── 每牌组独立配置期望保留率 (0.70–0.97) 与每日新卡/复习限额
  └── 实时计算可提取性 R(t, S) 与四档下一次间隔预览
        ↓
[全屏物理卡片翻面复习流]
  ├── 点击/空格翻面（3D 轻微纸张翻转 + 触感反馈）
  └── 四向手势（左 Again / 下 Hard / 右 Good / 上 Easy）或底栏 4 档按钮
        ↓
[量化记忆反馈]
  ├── 365 天复习热力图 & 连续打卡天数
  ├── 未来 30 天到期负载预测柱状图
  └── 记忆留存率分布 & 单卡稳定性 (S) / 难度 (D) 透明展示
        ↓
[本地数据主权]
  └── 完整 JSON 备份（含 FSRS 历史） / 通用 CSV 导出 + iCloud Private DB 静默同步
```

### 1.3 v1 范围与明确边界

#### ✅ v1 必须实现
1. **层级牌组管理**：支持 `::` 路径嵌套子牌组（如 `临床医学::内科学::心血管`），每个牌组显示 `新卡 / 学习中 / 到期` 三列等宽计数与独立 FSRS 设置。
2. **三种原生卡片类型**：
   - **基础卡（Basic）**：正面问题 + 背面答案 + 补充备注 + 标签 + 内联图片。
   - **挖空卡（Cloze）**：支持 `{{c1::答案}}` 与 `{{c1::答案::提示}}` 语法，单条笔记自动派生多张独立调度的 `StudyCard`。
   - **Apple Pencil 手写卡（Sketch）**：正/反面独立 `PKCanvasView` 笔迹画布（支持压感、压笔擦除、导出缩略图，iPad 与 iPhone 均可查看与绘制）。
3. **完整 FSRS-6 调度**：接入 `EduSRS.FSRSScheduler`，支持期望保留率 `requestRetention`（0.70–0.97 步进 0.01）、`maximumInterval`、撤销上一次评分（Undo）、暂停/搁置卡片（Suspend / Bury）。
4. **原生 `.apkg` 与 CSV 导入**：纯 Swift + `ZIPFoundation` + `GRDB.swift` 解析 `collection.anki2` / `collection.anki21`，提取牌组层级、笔记字段、挖空语法与 `media` 媒体文件；CSV 支持 UTF-8/UTF-8 BOM、自动检测分隔符与列映射。
5. **CloudKit 私有同步（Pro）**：基于 iOS 17 原生 `CKSyncEngine` 同步至用户自己的 `CKContainer.privateCloudDatabase`，无需注册任何账号。
6. **Vision 端侧 OCR 摘录**：通过相机或相册识别中英混排纸质书籍/讲义文本，用户一键划选或切分段落生成正反面卡片。
7. **统计与数据导出**：365 天等宽热力图、未来 30 天到期柱状预测、记忆留存曲线、全量 JSON 备份恢复与单牌组 CSV 导出。

#### 🚫 v1 明确不做（严守边界）
- **不做 AI 自动生成卡片**：避免云后端维护、Token 成本及 App Store 1.2 UGC/AI 内容合规风险。
- **不做共享牌组市场 / 社交广场 / 排行榜**：保持工具纯净与零后端架构。
- **不做独立账号注册与登录体系**：完全依赖本地 SQLite + 用户 iCloud 私有库。
- **严禁商标侵权与 UI 复刻**：名称、副标题、文案、截图与导入界面绝不出现 "Anki" 品牌搭便车；导入入口统一称为「导入 `.apkg` 牌组包」。

---

## 2. 专属视觉设计系统与交互规范

### 2.1 设计语言：瑞士国际主义排版 × 物理索引卡盒

受 Josef Müller-Brockmann 瑞士网格系统与 Dieter Rams 工业极简哲学启发，将「记忆卡」还原为**精密的物理纸质索引卡（Index Card）与抽屉编目系统**，与市面上陈旧的列表工具或花哨游戏化卡片形成强烈区隔。

### 2.2 色彩系统（`SwissTheme.ColorToken`）

全站保持极端克制的无彩色体系，**仅保留唯一功能强调色——瑞士朱红（Swiss Vermilion）**，使注意力完全聚焦于卡片文本与到期紧迫度。

| Token 名称 | 浅色模式 (Default) | 深色模式 (Dark) | 语义用途 |
|---|---|---|---|
| `canvasBg` | `#F7F7F5` (暖纸灰白) | `#111110` (碳墨黑) | 全局底色、索引抽屉背景 |
| `cardSurface` | `#FFFFFF` (纯白索引卡) | `#1B1B19` (暗炭索引卡) | 复习卡片实体、输入画布、弹窗主体 |
| `surfaceMuted` | `#EFEFEA` (淡纸灰) | `#242421` (次级面板) | 搜索栏、统计卡片底板、标签胶囊 |
| `gridHairline` | `#E2E2DD` (极细网格线) | `#2E2E2A` (暗网格线) | 0.5pt 瑞士分隔线、卡盒边界、表格线 |
| `inkPrimary` | `#111111` (印刷墨黑) | `#F4F4F0` (温白墨字) | 主标题、卡片正文、关键数字 |
| `inkSecondary` | `#5E5E5A` (石墨灰) | `#9B9B94` (浅灰标注) | 副标题、标签、间隔提示、路径面包屑 |
| `inkTertiary` | `#94948E` (淡铅灰) | `#63635E` (弱化标注) | 索引序号、空状态说明、占位符 |
| `accentVermilion` | `#D92B2B` (瑞士朱红) | `#F04444` (亮朱红) | **唯一强调色**：到期数量角标、Again 评分、当前选中指示线、遗忘警戒线 |
| `stateGood` | `#111111` (高对比墨黑) | `#F4F4F0` (高对比纸白) | Good 评分主按钮（黑白反转强调，不滥用高饱和绿） |
| `heatmapLevel1..4` | `#E6E6E0` / `#B8B8B0` / `#6E6E68` / `#111111` | `#262623` / `#4A4A45` / `#8F8F88` / `#F4F4F0` | 365 天黑白灰阶热力图（今日完成点缀 1 个 `#D92B2B` 指示点） |

### 2.3 字体与排版规范（`SwissTheme.Typography`）

- **标题字体**：SF Pro Display（Bold / Semibold），紧凑字距 `-0.02em`，左对齐，遵循严格 8pt 基线网格。
- **索引与数据指标（强制等宽）**：`SF Mono`（Regular / Medium / Semibold）配合 `.monospacedDigit()`。用于：
  - 牌组索引号（如 `IDX 01`、`IDX 02`）
  - 到期 / 新卡 / 复习数（如 `DUE 24`）
  - FSRS 指标（`R 91.4%`、`S 14.2d`、`D 5.1`）
  - 按钮预览间隔（`10m`、`12h`、`4d`、`11d`）
- **卡片正文**：SF Pro Text（18pt–22pt，行距 1.55x，支持 Dynamic Type 缩放）；挖空区域采用 **1pt 实线底框 + `#F7F7F5` 填充**，未翻面时显示 `[  ...  ]` 或 `[ 提示词 ]`，翻面后切换为瑞士朱红下划线高亮答案。

### 2.4 瑞士网格与物理索引卡动效

1. **0.5pt 精密网格线**：所有分隔线、卡片顶部装订红线（模拟物理索引卡顶部的水平基准线：1pt `#D92B2B` 细横线 + 下方 0.5pt `#E2E2DD` 横格线）严格对齐屏幕像素边界（`@Environment(\.displayScale)`）。
2. **全屏复习手势流**：
   - **翻面**：点击卡片正面任意区域或上滑微抬，触发 0.24s 物理微翻转（`rotation3DEffect` 轻微透视 + 阻尼弹簧 `response: 0.28, dampingFraction: 0.86`），同时底部 4 档评分栏从网格下方平滑展开。
   - **四向拖拽评分（可选开关，默认开启）**：翻面后支持拖拽卡片：
     - 向左拖过阈值（> 88pt）→ **Again**（卡边亮起 `#D92B2B` 朱红标签 + 重触感 `.rigid`）
     - 向右拖过阈值（> 88pt）→ **Good**（卡边亮起墨黑反白标签 + 轻触感 `.light`）
     - 向上拖过阈值（> 72pt）→ **Easy**（卡边亮起浅灰描边标签 + `.soft`）
     - 向下拖过阈值（> 72pt）→ **Hard**（卡边亮起石墨灰标签 + `.medium`）
   - **键盘快捷键（iPad 外接键盘）**：`Space` 翻面、`1` Again、`2` Hard、`3` Good、`4` Easy、`⌘Z` 撤销。

---

## 3. 信息架构与核心页面规格

### 3.1 导航骨架（反 4.3 差异化）

**禁止使用底部 4-Tab 栏**。采用类物理索引箱的「**主索引抽屉 + 全屏专注复习流**」架构：

- **iPhone**：单栈 `NavigationStack`，首页即「索引抽屉（Deck Index）」；顶部极简瑞士工具栏（左侧 `STATS` 统计入口、右侧 `+` 建卡/导入、`⋯` 设置）；点击任意牌组进入全屏复习流（无底栏干扰）或牌组卡片浏览器。
- **iPad**：原生 `NavigationSplitView`：
  - 左侧栏（280pt 固定网格）：牌组树索引 + 底部统计与设置入口。
  - 右侧详情区：默认显示选中牌组的概览与「开始复习」大卡片面板，或切换为「卡片表格浏览器」；点击开始复习时进入全屏聚焦模式（可折叠侧边栏）。

### 3.2 核心页面详细规格

#### 页面 A：索引抽屉主页（`DeckIndexView`）
- **顶部瑞士摘要带**（固定 0.5pt 底线）：
  - 左侧大号等宽数字：今日总待复习卡片数（`DUE 42`，> 0 时数字为 `#D92B2B`，= 0 时为 `#111111` 并显示 `CLEAR`）。
  - 右侧两列微型指标：`STREAK 14D`（连续天数）、`RETENTION 91%`（近 30 天实际留存率）。
  - 顶部右上角操作：统计图标（跳转 `AnalyticsView`）、新建/导入菜单（新建基础卡 / 新建手写卡 / 拍照 OCR / 导入 `.apkg` / 导入 CSV）、设置图标。
- **快速继续栏**：若存在待复习卡片，显示一条通栏黑白高对比按钮：`开始今日复习 · 42 张 [→]`。
- **层级牌组索引列表**：
  - 每行呈现为一张瑞士目录条目，左侧等宽索引号（`01`、`02`）与可折叠子牌组缩进竖线（0.5pt `#E2E2DD`）。
  - 中部：牌组名称 + 卡片总量小标（如 `248 CARDS`）。
  - 右侧三联等宽数字：`NEW`（灰） / `LRN`（黑） / `DUE`（朱红）。
  - 左滑操作：`浏览卡片`、`牌组 FSRS 设置`、`导出 CSV`、`删除`。
- **免费额度状态条（仅非 Pro 用户显示）**：底部极细 0.5pt 状态栏：`FREE INDEX · 74 / 100 CARDS · 1 / 1 DECK` + `升级 PRO` 链接。

#### 页面 B：全屏物理卡片复习流（`ReviewSessionView`）
- **顶部极简进度条**：2pt 瑞士红/黑双段线性进度条，下方一行等宽元数据：`08 / 42` · 牌组名 · 右侧 `撤销` / `编辑` / `更多（搁置/暂停/单卡FSRS参数）` / `关闭`。
- **中央物理索引卡画布**：
  - 卡片顶部自带 1pt `#D92B2B` 索引基准红线 + 右上角卡片类型等宽标签（`BASIC` / `CLOZE C1` / `SKETCH`）。
  - **正面态**：展示问题文本/挖空隐去态/正面 PencilKit 笔迹图像；下方轻提示 `点击卡片或按空格显示背面`。
  - **背面态**：上方保留缩略或分隔线后的正面上下文，0.5pt 横线下方展开答案、挖空高亮结果、背面 PencilKit 笔迹与补充备注；底部附一行微弱等宽诊断信息（可配置开关）：`S 6.4d · D 4.8 · R 89%`。
- **底部 4 档评分坞（翻面后出现）**：
  - 4 列等宽无圆角/微圆角（4pt）瑞士方格按钮，中间以 0.5pt 网格线分割：
    1. `AGAIN`（顶边 2pt `#D92B2B` 朱红条）+ 预览间隔（如 `10m`）
    2. `HARD`（石墨灰文字）+ 预览间隔（如 `12h`）
    3. `GOOD`（墨黑反白主按钮）+ 预览间隔（如 `4d`）
    4. `EASY`（纯白描边）+ 预览间隔（如 `11d`）
- **复习完成结算卡片**：呈现一张索引归档回执单（本次复习卡数、耗时、Again 比例、今日保留率估计、下一次复习预告），底部一键返回索引抽屉。

#### 页面 C：卡片编辑器与多模态录入（`CardEditorView`）
- **顶部类型分段切换**：`基础 Basic` | `挖空 Cloze` | `手写 Sketch`（手写卡若未解锁 Pro，可预览画布并在保存时引导解锁）。
- **牌组选择与标签**：选择所属牌组，输入逗号分隔标签。
- **挖空辅助工具条**：选中文本一键包裹 `{{c1::...}}`（自动递增编号 `c2`、`c3` 或复用当前编号），实时底部提示「将生成 N 张复习卡」。
- **Vision OCR 入口**：编辑栏提供相机/相册图标，拍完后进入 `OCRCropAssignSheet`，逐行勾选并一键填入「正面」或「背面」。
- **PencilKit 手写卡**：正/反面独立标签页，内嵌 `PKCanvasView` + 极简工具条（钢笔/荧光笔/橡皮/撤销/底格切换：空白/点阵/横线），保存时序列化 `PKDrawing.dataRepresentation()` 并生成低分辨率缩略图加速列表渲染。

#### 页面 D：导入与备份中心（`ImportExportView`）
- **`.apkg` 牌组包导入（Pro 解锁；免费用户可试读元信息预览卡数后引导解锁）**：
  1. 系统 `fileImporter` 选择 `.apkg` 文件；
  2. 后台解析并展示预检摘要：牌组树结构、笔记数、预计展开卡片数、内嵌媒体数、是否包含复习历史（可选「保留复习历史」或「作为全新卡片导入」）；
  3. 进度条实时展示导入状态并报告跳过/异常条目数量。
- **CSV 导入**：文件选择 → 分隔符检测（`,` / `\t` / `;`）→ 首行表头预览 → 列映射（正面 / 背面 / 备注 / 标签 / 牌组）→ 批量写入。
- **备份与导出**：
  - 导出全量 JSON 备份（含所有牌组、笔记、FSRS 参数与复习日志，免费可用，保障用户数据主权）；
  - 从 JSON 备份恢复（合并或覆盖模式）；
  - 单牌组导出 CSV。

#### 页面 E：FSRS 统计与遗忘预测（`AnalyticsView`）
- **顶部核心四宫格等宽数据卡**：`总卡片` / `成熟卡 (S≥21d)` / `近30日留存率` / `最长连续天数`。
- **365 天复习热力图**：52 列 × 7 行极简方格，灰阶表示每日复习量，点击单格显示当日日期与复习次数。
- **未来 30 天到期负载预测**：Swift Charts 极简黑白柱状图，超过每日均值 1.5 倍的峰值日以 `#D92B2B` 朱红标出，提示用户调节新卡上限或期望保留率。
- **记忆稳定性分布 & 牌组健康度**：展示 `新卡 / 学习中 / 青年卡 (S<21d) / 成熟卡 (S≥21d)` 占比条与平均可提取性 `R`。

#### 页面 F：牌组 FSRS 设置与全局设置（`SettingsView`）
- **单牌组参数**：期望保留率滑块（`0.70`–`0.97`，实时显示预期复习量倍率提示）、每日新卡上限（默认 20）、每日最大复习数（默认 200）、最大间隔天数（默认 36500）。
- **iCloud 同步状态（Pro）**：显示最近同步时间、已同步记录数、手动立即同步按钮与开关（无需登录任何自建账号）。
- **外观与交互**：浅色/深色/跟随系统、翻面四向手势开关、复习时显示 FSRS 诊断数值开关。
- **合规入口**：订阅管理、恢复购买、隐私声明、**开源许可（完整渲染 `docs/NOTICE.md`）**。

---

## 4. 技术架构与完整 `project.yml` 模板

### 4.1 三层解耦架构

1. **`../EduCoreKit`（共享无头底座）**：
   - `EduSRS`：提供 `FSRSParameters`、`FSRSCard`、`FSRSScheduler`、`FSRSReviewLog`、`StudyMetrics`。
   - `EduStore`：提供 `StoreEngine`、`StoreProductDescriptor`、`EntitlementSnapshot`、`QuotaGate`。
   - `EduContent`：提供 `AtomicJSONStore` 与校验辅助。
2. **`Packages/CardSeqCore`（专属纯逻辑 Swift Package）**：
   - 依赖 `EduSRS`、`EduStore`、`EduContent`、`GRDB.swift`（MIT）、`ZIPFoundation`（MIT）。
   - 负责 SQLite Schema 与迁移、牌组树聚合、Cloze 解析器、`.apkg` 原生 ZIP+SQLite 导入器、CSV/JSON 编解码器、每日复习队列构建器与 Undo 快照栈。
   - **完全不依赖 SwiftUI / UIKit / CloudKit / PencilKit**，可在 macOS 直接 `swift test` 秒级跑通。
3. **`CardSeq/`（iOS/iPadOS App 表现层）**：
   - 薄 `@Observable` 状态容器（`DeckIndexStore`, `ReviewSessionStore`, `ImportStore`）。
   - 系统硬件桥接：`CKSyncEngine` 同步服务、`Vision` OCR 识别服务、`PencilKit` 手写画布封装。

### 4.2 完整 `project.yml` 模板

```yaml
name: CardSeq
options:
  bundleIdPrefix: com.hanwang
  deploymentTarget:
    iOS: "17.0"
  xcodeVersion: "16.0"
  generateEmptyDirectories: true
  groupSortPosition: top

settings:
  base:
    SWIFT_VERSION: "6.0"
    SWIFT_STRICT_CONCURRENCY: complete
    DEVELOPMENT_TEAM: QY29J9ZMPU
    CODE_SIGN_STYLE: Automatic
    TARGETED_DEVICE_FAMILY: "1,2"
    MARKETING_VERSION: "1.0.0"
    CURRENT_PROJECT_VERSION: "1"
    ENABLE_USER_SCRIPT_SANDBOXING: YES

packages:
  EduCoreKit:
    path: ../EduCoreKit
  CardSeqCore:
    path: Packages/CardSeqCore
  GRDB:
    url: https://github.com/groue/GRDB.swift.git
    from: "7.0.0"
  ZIPFoundation:
    url: https://github.com/weichsel/ZIPFoundation.git
    from: "0.9.19"

targets:
  CardSeq:
    type: application
    platform: iOS
    sources:
      - path: CardSeq/Sources
      - path: CardSeq/Resources
        excludes:
          - "**/*.storekit"
    dependencies:
      - package: CardSeqCore
      - package: EduCoreKit
        product: EduSRS
      - package: EduCoreKit
        product: EduStore
      - package: EduCoreKit
        product: EduContent
    entitlements:
      path: CardSeq/CardSeq.entitlements
      properties:
        com.apple.developer.icloud-container-identifiers:
          - iCloud.com.hanwang.cardseq
        com.apple.developer.icloud-services:
          - CloudKit
        aps-environment: development
    info:
      path: CardSeq/Info.plist
      properties:
        CFBundleDisplayName: 卡序
        CFBundleName: CardSeq
        CFBundleShortVersionString: $(MARKETING_VERSION)
        CFBundleVersion: $(CURRENT_PROJECT_VERSION)
        UILaunchScreen:
          UIColorName: LaunchBackground
        ITSAppUsesNonExemptEncryption: false
        NSCameraUsageDescription: "卡序需要访问相机，以便拍摄书页或笔记并通过端侧 OCR 转换为记忆卡片。"
        NSPhotoLibraryUsageDescription: "卡序需要访问相册，以便从已有图片中识别文字或插入卡片配图。"
        UTImportedTypeDeclarations:
          - UTTypeIdentifier: com.hanwang.cardseq.apkg
            UTTypeDescription: "Spaced Repetition Deck Archive"
            UTTypeConformsTo:
              - public.zip-archive
              - public.data
            UTTypeTagSpecification:
              public.filename-extension:
                - apkg
        CFBundleDocumentTypes:
          - CFBundleTypeName: "Deck Package"
            LSHandlerRank: Alternate
            LSItemContentTypes:
              - com.hanwang.cardseq.apkg
              - public.comma-separated-values-text
    settings:
      base:
        PRODUCT_BUNDLE_IDENTIFIER: com.hanwang.cardseq
        ASSETCATALOG_COMPILER_APPICON_NAME: AppIcon
        INFOPLIST_KEY_UIApplicationSceneManifest_Generation: YES
        INFOPLIST_KEY_UISupportedInterfaceOrientations_iPhone: "UIInterfaceOrientationPortrait"
        INFOPLIST_KEY_UISupportedInterfaceOrientations_iPad: "UIInterfaceOrientationPortrait UIInterfaceOrientationPortraitUpsideDown UIInterfaceOrientationLandscapeLeft UIInterfaceOrientationLandscapeRight"

  CardSeqUITests:
    type: ui-testing
    platform: iOS
    sources:
      - path: CardSeq/Tests/CardSeqUITests
    dependencies:
      - target: CardSeq
    settings:
      base:
        PRODUCT_BUNDLE_IDENTIFIER: com.hanwang.cardseq.uitests

schemes:
  CardSeq:
    build:
      targets:
        CardSeq: all
    run:
      config: Debug
      storeKitConfiguration: CardSeq/Resources/CardSeq.storekit
    test:
      config: Debug
      targets:
        - CardSeqUITests
```

---

## 5. 核心算法与引擎详细规格

### 5.1 FSRS-6 调度与复习队列引擎（`CardSeqFSRSEngine`）

- 底层直接调用 `EduSRS.FSRSScheduler(parameters: deckSettings.toFSRSParameters())`。
- **牌组参数转换**：
  - `requestRetention`: `Double`（钳位在 `0.70 ... 0.97`，默认 `0.90`）
  - `maximumInterval`: `Int`（默认 `36500`）
  - 权重数组使用 FSRS-6 默认 21 权重参数 `FSRSParameters.defaultFSRS6.weights`。
- **每日队列生成规则（`DeckReviewQueueBuilder`）**：
  1. 递归收集选中牌组及其所有子牌组中未暂停（`!isSuspended`）且未搁置（`buriedUntil == nil || buriedUntil! <= todayStart`）的卡片；
  2. 分桶排序：
     - **到期学习/重学卡（Learning / Relearning）**：按 `due` 升序，最优先出队；
     - **到期复习卡（Review, `due <= now`）**：按 `retrievability(card, now)` 升序（最接近遗忘的优先）或按 `due` 升序，受 `dailyReviewLimit` 约束；
     - **新卡（New）**：按创建顺序或牌组顺序出队，受当日已学新卡数 `dailyNewLimit - studiedNewToday` 约束；
  3. **同笔记防剧透搁置（Sibling Burying）**：同一条 Cloze 笔记派生出多张卡（`c1`, `c2`）时，若开启 `burySiblings = true`，答完 `c1` 后自动将同笔记其余同日待复习卡搁置至次日 `04:00`。
- **事务化评分与撤销（Undo）**：
  - 每次 `rate(cardID, rating, now)` 在单个 SQLite 事务内：更新 `StudyCard` 的 FSRS 字段 + 插入 `ReviewLogRecord` + 返回包含前序状态的 `ReviewUndoToken`；
  - 撤销操作在事务内回滚 `StudyCard` 至 `previousState` 并删除对应 `ReviewLogRecord`（同时标记 CloudKit 删除/更新脏位）。

### 5.2 Cloze 挖空解析器（`ClozeParser`）

参考 `obsidian-spaced-repetition`（MIT）与标准挖空语法，使用纯 Swift 正则/词法扫描器实现：

- **语法规范**：`{{c<index>::<answer>}}` 或 `{{c<index>::<answer>::<hint>}}`，其中 `<index>` 为正整数 `1...99`。
- **多索引与同索引分组**：
  - 同一笔记中出现 `{{c1::心脏}} 位于 {{c2::纵隔}}，由 {{c1::心肌}} 构成` 时：
    - 提取去重有序索引 `[1, 2]`；
    - 为 `c1` 生成第 1 张卡片：将所有 `c1` 处遮盖，同时将 `c2` 直接展开为明文 `纵隔`；
    - 为 `c2` 生成第 2 张卡片：将 `c2` 处遮盖，所有 `c1` 展开为明文。
- **渲染片段输出（`[ClozeSegment]`）**：
  - `.plain(String)`
  - `.hiddenTarget(index: Int, answer: String, hint: String?)`
  - `.revealedTarget(index: Int, answer: String)`
- **边界容错**：未闭合的 `{{` 按普通文本保留不崩溃；答案为空时忽略该挖空并给出编辑器警告。

### 5.3 原生 `.apkg` 解析引擎（`APKGImporter`，100% 自研 MIT 栈）

> **合规铁律**：绝对禁止参考或复制 GPL 代码。`.apkg` 本质是公开的 ZIP 归档，内含 SQLite 数据库与以数字命名的媒体文件。

**解析管线**：
1. **解压到临时沙盒目录**：使用 `ZIPFoundation.FileManager.unzipItem` 解压 `.apkg` 至 `FileManager.default.temporaryDirectory/apkg-<uuid>/`（导入完成或异常时 `defer` 清理）。
2. **定位数据库文件**：
   - 优先检查 `collection.anki21`，其次 `collection.anki2`；
   - 若仅发现 `collection.anki21b`（zstd 压缩的新版二进制格式），抛出结构化错误 `.unsupportedCompressedSchema`，界面清晰提示用户导出兼容格式或 CSV（避免在 v1 引入额外 C 压缩库与复杂 protobuf 维护成本）。
3. **只读打开 SQLite**：用 `GRDB.DatabaseQueue(path: dbPath, configuration: readonlyConfig)` 打开，防止误修改源文件。
4. **提取表数据**：
   - `col` 表：解析 `decks`（JSON 字典：`deckId -> {name, ...}`）与 `models`（JSON 字典：`modelId -> {name, type (0=standard, 1=cloze), flds, tmpls}`）。
   - `notes` 表：读取 `id, mid, tags, flds`（字段以 `\u{001F}` ASCII 0x1F 分隔），按 `model.type` 映射为 CardSeq 的 `.basic` 或 `.cloze`；HTML 清洗器 `HTMLToPlainTextSanitizer` 将 `<br>`、`<div>` 转为换行、保留 `<img src="xxx">` 为内联 `![img](media/<id>)` 占位符，剥离 `<script>`/`<style>`。
   - `cards` 表：关联 `nid -> did`，将笔记分配到对应层级牌组；若用户勾选「保留复习进度」，将旧队列的 `ivl`（间隔天数）与 `reps`/`lapses` 按启发式映射初始化 `FSRSCard`（`stability = max(1.0, Double(ivl))`, `difficulty = 5.0`）。
   - `media` 文件：读取根目录 JSON 映射 `{"0": "heart.jpg", "1": "sound.mp3"}`，仅复制被卡片引用的图片媒体（`.png`/`.jpg`/`.webp`/`.svg`）到 App `Application Support/CardSeqMedia/` 并以 SHA-256 去重存储，限制单文件最大 15MB 防止恶意炸弹包（ZIP Bomb 防护：检查解压总字节上限 500MB）。

### 5.4 CloudKit Private DB 无账号同步（`CloudKitSyncService`）

- 使用 iOS 17 原生 `CKSyncEngine`，专用自定义 Zone：`CardSeqZone`。
- 同步 RecordType：`CSDeck`、`CSNote`、`CSStudyCard`、`CSReviewLog`。
- **增量变更追踪**：本地 SQLite 维护 `sync_pending_changes(entity_type, entity_id, change_kind, updated_at)` 表；每次写入业务表在同一事务内插入待同步条目。
- **冲突解决策略**：
  - `CSDeck` / `CSNote` / `CSStudyCard`：按 `updatedAt` 时间戳执行 Last-Write-Wins（LWW），若同卡片在两台设备分别复习，则以 `reps` 更大且 `lastReview` 更新者胜出。
  - `CSReviewLog`：不可变追加日志（Append-Only，按 UUID 去重），永不覆盖丢失历史复习记录。
- **二进制资产**：PencilKit `.drawing` 与图片通过 `CKAsset` 上传，本地保留 SHA-256 索引避免重复上传。

### 5.5 Vision 端侧 OCR 摘录（`VisionOCRService`）

- 使用 `VNRecognizeTextRequest`（`recognitionLevel = .accurate`、`recognitionLanguages = ["zh-Hans", "en-US"]`、`usesLanguageCorrection = true`）。
- 输出按 `boundingBox.midY` 降序排序的文本块列表 `[OCRTextBlock(id, text, confidence)]`，用户在弹窗中点选任意文本块归入「正面」或「背面」，零网络传输，离线秒级响应。

---

## 6. Swift 数据模型与离线内容管线规格

### 6.1 核心 Swift 6 模型（`Packages/CardSeqCore/Sources/CardSeqCore/Models/`）

```swift
import Foundation
import EduSRS

public enum CardKind: String, Codable, Sendable {
    case basic
    case cloze
    case sketch
}

public struct DeckSettings: Codable, Sendable, Equatable {
    public var requestRetention: Double = 0.90     // 0.70 ... 0.97
    public var maximumInterval: Int = 36500
    public var dailyNewLimit: Int = 20
    public var dailyReviewLimit: Int = 200
    public var burySiblings: Bool = true
}

public struct DeckRecord: Codable, Sendable, Equatable, Identifiable {
    public var id: UUID
    public var name: String                        // 层级路径，如 "医学::解剖::神经"
    public var settings: DeckSettings
    public var sortOrder: Int
    public var createdAt: Date
    public var updatedAt: Date
    public var isDeleted: Bool
}

public struct NoteRecord: Codable, Sendable, Equatable, Identifiable {
    public var id: UUID
    public var deckID: UUID
    public var kind: CardKind
    public var frontText: String                   // Cloze 模式下存放含 {{c1::...}} 的全文
    public var backText: String                    // Basic 模式答案；Cloze 模式补充解析
    public var extraNotes: String
    public var tags: [String]
    public var frontDrawingRef: String?            // PencilKit PKDrawing 相对文件名
    public var backDrawingRef: String?
    public var mediaRefs: [String]                 // SHA-256 媒体文件名列表
    public var createdAt: Date
    public var updatedAt: Date
    public var isDeleted: Bool
}

public struct StudyCardRecord: Codable, Sendable, Equatable, Identifiable {
    public var id: UUID
    public var noteID: UUID
    public var deckID: UUID
    public var ordinal: Int                        // Basic/Sketch=0; Cloze=1,2,3...
    public var fsrs: FSRSCard                      // 直接内嵌 EduSRS.FSRSCard
    public var isSuspended: Bool
    public var buriedUntil: Date?
    public var updatedAt: Date
    public var isDeleted: Bool
}

public struct ReviewLogRecord: Codable, Sendable, Equatable, Identifiable {
    public var id: UUID
    public var cardID: UUID
    public var deckID: UUID
    public var rating: FSRSRating
    public var reviewedAt: Date
    public var elapsedDays: Int
    public var scheduledDays: Int
    public var durationMs: Int
    public var stateBefore: FSRSState
}
```

### 6.2 SQLite Schema（`GRDB` Migrations）

- 数据库路径：`Application Support/CardSeq/cardseq.sqlite`，启用 WAL 模式（`PRAGMA journal_mode = WAL`）与外键约束（`PRAGMA foreign_keys = ON`）。
- 核心表与索引：
  - `decks(id PK, name, settings_json, sort_order, created_at, updated_at, is_deleted)`
  - `notes(id PK, deck_id FK, kind, front_text, back_text, extra_notes, tags_json, front_drawing_ref, back_drawing_ref, media_refs_json, created_at, updated_at, is_deleted)`
  - `study_cards(id PK, note_id FK, deck_id FK, ordinal, due, stability, difficulty, elapsed_days, scheduled_days, reps, lapses, state, last_review, is_suspended, buried_until, updated_at, is_deleted)`
    - 索引：`idx_cards_deck_due ON study_cards(deck_id, is_deleted, is_suspended, due)`
    - 索引：`idx_cards_note ON study_cards(note_id)`
  - `review_logs(id PK, card_id FK, deck_id, rating, reviewed_at, elapsed_days, scheduled_days, duration_ms, state_before)`
    - 索引：`idx_logs_reviewed_at ON review_logs(reviewed_at)`
  - `sync_pending_changes(entity_type, entity_id, change_kind, updated_at, PRIMARY KEY(entity_type, entity_id))`

### 6.3 首次引导离线示例牌组（`SampleDecks/starter_fsrs.json`）

应用内随包提供 1 个精简示例牌组「认识卡序与 FSRS-6」（含 8 张示范卡：4 张基础卡 + 4 张挖空卡），让用户首开 5 秒内即可直接体验翻面、四向手势、挖空显示与 FSRS-6 间隔预览；用户可随时清空或删除。

---

## 7. StoreKit 2 变现与免费额度方案

### 7.1 商品清单（`CardSeq.storekit`）

| Product ID | `StoreProductKind` | 国区价格 | 美区锚点 | 说明 |
|---|---|---|---|---|
| `com.hanwang.cardseq.pro.monthly` | `.subscriptionMonthly` | ¥12 / 月 | $1.99 / mo | 灵活月度订阅，无试用门槛 |
| `com.hanwang.cardseq.pro.yearly` | `.subscriptionYearly` | ¥68 / 年 | $9.99 / yr | 主推方案（省 53%），可配 7 天免费试用 |
| `com.hanwang.cardseq.pro.lifetime` | `.lifetime` | ¥198 买断 | $29.99 | 一次付费永久拥有（面向高客单考证/医学用户） |

### 7.2 免费额度与触发门控（接入 `EduStore.QuotaGate`）

| 功能项 | 免费版 | CardSeq Pro |
|---|---|---|
| 牌组数量 | 最多 **1 个** 活跃牌组 | **无限**牌组与多级子牌组 |
| 活跃卡片数 | 最多 **100 张**（`!isDeleted`） | **无限**卡片 |
| 完整 FSRS-6 调度与参数微调 | ✅ 完整可用 | ✅ 完整可用 |
| 365 天热力图与 30 天预测 | ✅ 完整可用 | ✅ 完整可用 |
| 本地 JSON 备份 / CSV 导出 | ✅ 完整可用（不锁死用户数据） | ✅ 完整可用 |
| `.apkg` 牌组包完整导入 | ❌ 仅预览牌组结构，导入需 Pro | ✅ 完整导入含媒体与进度 |
| CSV 批量导入（>100 张或新建牌组） | 受 100 张 / 1 牌组额度限制 | ✅ 无限制批量导入 |
| Apple Pencil 手写卡 | ❌ 预览画布，保存需 Pro | ✅ 完整正反面 PencilKit 手写 |
| iCloud CloudKit 私有同步 | ❌ 仅本机 | ✅ 全设备无账号静默同步 |
| Vision OCR 拍照摘录 | 每日 3 次体验 | ✅ 无限次拍照摘录 |

### 7.3 专属瑞士风格 Paywall 设计规范

- **非模板化视觉**：采用瑞士编辑部海报式黑白对比排版——超大 `PRO` 编号标题、0.5pt 对比表格、三档等宽价格卡片（年付卡以 1pt `#D92B2B` 顶线标出「推荐」），附明确自动续费说明、隐私政策、使用条款链接与「恢复购买」按钮。
- **不拦截已建卡片复习**：即使用户订阅到期且本地卡片超过 100 张，**永久允许复习、查看与导出已有全部卡片**，仅在新建第 101 张卡、新建第 2 个牌组或导入 `.apkg` 时提示升级。

---

## 8. 隐私权限与审核合规

### 8.1 权限按需申请与 `PrivacyInfo.xcprivacy`

- **相机权限（`NSCameraUsageDescription`）**：仅当用户在卡片编辑器主动点击「拍照 OCR」时触发请求；拒绝后仍可使用相册选图或手动输入。
- **相册权限（`NSPhotoLibraryUsageDescription`）**：优先使用系统 `PhotosPicker`（无需全局相册权限），仅在保存导出图片或旧版读取时按需申请。
- **`PrivacyInfo.xcprivacy`**：
  - `NSPrivacyTracking = false`（零跨应用追踪，不集成任何广告/第三方统计 SDK）
  - `NSPrivacyTrackingDomains = []`
  - `NSPrivacyCollectedDataTypes = []`（用户数据仅存本机或用户个人 iCloud 私有库，开发者无法访问）
  - `NSPrivacyAccessedAPITypes`：如实声明 `NSPrivacyAccessedAPICategoryUserDefaults`（`CA92.1`，用于权益缓存与界面偏好）、`NSPrivacyAccessedAPICategoryFileTimestamp`（`C617.1`，用于备份文件与 SQLite/ZIP 读写）。

### 8.2 App Store 审核要点防护

- **Guideline 4.3（防雷同）**：主分类选 `Productivity`，独立瑞士极简网格视觉 + 索引抽屉/全屏手势流架构；严禁在 App 名称、副标题、描述中出现「系列」「合集」或 "Anki" 商标。
- **Guideline 3.1.2（订阅透明）**：Paywall 清晰列出月付/年付/买断价格、计费周期、随时在 iOS 订阅设置中取消的说明，并挂接可运行的 `CardSeq.storekit`。
- **Guideline 5.1.1（无强制登录）**：完全无需登录即可使用所有本地核心功能；iCloud 同步随系统账号静默开启。
- **开源合规**：`Settings -> 开源许可` 展示 `docs/NOTICE.md`，清晰署名 `ts-fsrs`、`fsrs4anki`、`obsidian-spaced-repetition`、`GRDB.swift`、`ZIPFoundation`（全部 MIT）。

---

## 9. Codex 里程碑与单元测试用例清单

### 9.1 开发里程碑（`M0 -> M5`）

1. **M0 · 工程骨架与设计系统**：
   - 建立 `project.yml`、`Packages/CardSeqCore/Package.swift`、`CardSeq.storekit`、`PrivacyInfo.xcprivacy` 与 `SwissTheme` DesignTokens。
   - 验收：`xcodegen generate`、`swift test`、`xcodebuild` 全部通过。
2. **M1 · 数据层 + Cloze 解析 + FSRS 调度核心**：
   - 实现 `CardSeqDatabase`（GRDB 迁移与 Repository）、`ClozeParser`、`DeckReviewQueueBuilder`、`CardSeqFSRSEngine` 与 `Undo` 事务栈。
   - 验收：`CardSeqCoreTests` 覆盖数据库 CRUD、挖空展开、队列优先级、同笔记搁置与撤销回滚，全部通过。
3. **M2 · `.apkg` / CSV / JSON 编解码管线**：
   - 实现纯 Swift `APKGImporter`（ZIPFoundation + GRDB 只读解析 `collection.anki2`/`anki21`）、`CSVCodec` 与 `JSONBackupCodec`。
   - 验收：单元测试在运行时程序化构造合成 `.apkg` ZIP（含 SQLite `col`/`notes`/`cards` 表与 `media` 映射）验证端到端解析、HTML 清洗、媒体去重与防 ZIP Bomb 保护。
4. **M3 · 瑞士索引抽屉与全屏物理翻面复习流 UI**：
   - 实现 `DeckIndexView`（iPhone 列表 + iPad `NavigationSplitView`）、`ReviewSessionView`（翻面动效、四向拖拽评分、底栏 4 档间隔预览、撤销、完成回执）、`CardEditorView`（基础卡 + 挖空卡）。
5. **M4 · PencilKit 手写卡 + Vision OCR + CloudKit 同步 + 统计页**：
   - 接入 `PKCanvasView` 手写卡、`VisionOCRService` 拍照摘录、`CKSyncEngine` 私有同步、365 天热力图与 30 天预测图表。
6. **M5 · StoreKit 2 变现闭环与审核打磨**：
   - 接入 `EduStore`、实现 100 卡/1 牌组 `QuotaGate`、专属瑞士风格 Paywall、`SettingsView`（含 `NOTICE.md` 开源许可页）、引导示例牌组与 UI Smoke Tests。

### 9.2 必写单元测试用例清单（`CardSeqCoreTests`）

| 模块 | 测试文件 | 必测用例 |
|---|---|---|
| Cloze 解析 | `ClozeParserTests.swift` | 1. 单挖空 `{{c1::答案}}` 正确展开为 1 张卡；<br>2. 带提示 `{{c1::答案::提示}}` 正面显示提示词；<br>3. 同编号多处 `c1` 同时遮盖，不同编号 `c1`/`c2` 互不遮盖并派生 2 张卡；<br>4. 畸形未闭合语法降级为普通文本不崩溃；<br>5. 含换行与中文标点挖空准确解析。 |
| 数据库与牌组树 | `CardSeqDatabaseTests.swift` | 1. 牌组 `A::B::C` 正确构建层级树并向上汇总 `new/learning/due` 计数；<br>2. 删除父牌组或软删除笔记正确级联更新 `isDeleted` 与 `sync_pending_changes`；<br>3. 免费额度统计函数精确排除软删除卡片。 |
| FSRS 队列与撤销 | `ReviewQueueTests.swift` | 1. 到期学习卡优先于到期复习卡，复习卡优先于新卡；<br>2. 严格遵守 `dailyNewLimit` 与 `dailyReviewLimit`；<br>3. 同笔记 `burySiblings` 生效，答完 `c1` 后 `c2` 从今日队列移除；<br>4. 评分后执行 `undo` 完整恢复 `FSRSCard` 状态并删除 `ReviewLog`。 |
| `.apkg` 导入 | `APKGImporterTests.swift` | 1. 动态构造 `collection.anki2` ZIP 正确导入 Basic + Cloze 笔记与层级牌组；<br>2. 动态构造 `collection.anki21` 含 `media` JSON 映射正确提取并去重图片；<br>3. HTML 标签（`<br>`、`<div>`、`<script>`）安全清洗；<br>4. 仅有 `collection.anki21b` 时返回 `.unsupportedCompressedSchema` 明确错误；<br>5. 损坏 ZIP 或超限包触发错误且清理临时目录。 |
| CSV & JSON 备份 | `ImportExportCodecTests.swift` | 1. CSV 处理引号内逗号、换行、UTF-8 BOM 与自定义列映射；<br>2. 全量 JSON 导出后清空数据库再导入，验证卡片数、FSRS 稳定性/难度与复习日志 100% 无损还原。 |
| 统计与预测 | `AnalyticsTests.swift` | 1. 365 天热力图按本地日历边界准确聚合；<br>2. 未来 30 天到期预测数组长度为 30 且边界日期归桶准确；<br>3. 过期卡正确计入第 0 天（今日到期）。 |
| 免费额度门控 | `CardSeqQuotaTests.swift` | 1. 非 Pro 用户第 100 张卡允许创建，第 101 张拦截；<br>2. 非 Pro 用户第 2 个牌组拦截，Pro 用户放行；<br>3. 非 Pro 用户超额（如降级后 150 张卡）仍允许正常复习与导出。 |
