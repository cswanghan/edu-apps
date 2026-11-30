# 诗芽 (PoemSprout) · 小学古诗词背诵 — 完整设计方案

> **版本**：v1.0 Design Spec  
> **平台**：iOS 17.0+ (iPhone & iPad) · Swift 6 · XcodeGen  
> **Bundle ID**：`com.hanwang.poemsprout` · **Team ID**：`QY29J9ZMPU`  
> **App Store 分类**：Primary `Books` / Secondary `Education`  
> **共享引擎依赖**：`EduCoreKit` (`EduSRS`, `EduStore`, `EduContent`, `EduAudio`, `EduPDF`)  
> **核心指标目标**：D7 留存 ≥ 30%（家长驱动），付费订阅转化 ≥ 4%

---

## 1. 产品定位与核心循环

### 1.1 产品定位

**诗芽（PoemSprout）** 是一款专为中国 6–12 岁小学生及家长设计的**部编版必背古诗词科学背诵与亲子互动工具**。

- **解决的核心痛点**：
  1. 小学生每周都要背诵课标必背 155 首古诗词，但传统死记硬背容易「今天背完、下周忘光」，缺乏类似间隔重复的科学复习节奏；
  2. 家长工作忙，没时间天天手把手一句句听背、查多音字读音，市面上通用语音评测又对童声过于严苛，孩子一读错就受挫；
  3. 成人向诗词赏析类 App（如西窗烛）内容冗长、排版偏文人社交，不适合小学生日常 5 分钟轻量背诵与亲子巩固。
- **核心价值主张**：每天 1 首不焦虑 + 宽容童声离线跟读打分 + `EduSRS` FSRS-6 自动排期防遗忘 + 周末「飞花令」亲子挑战 + 一键生成可打印「家长周报 PDF」。

### 1.2 核心学习循环（Core Loop）

```text
[今日 1 首 · 每日任务]
  ├── 按小学 1–6 年级（部编版同步）或主题编排，自动搭配昨日到期复习诗
        ↓
[Step 1 · 听范读（韵律输入）]
  ├── 本地真人播音 M4A 优先 + AVSpeechSynthesizer 兜底
  └── 逐句卡拉OK高亮 + 0.8x 慢速/1.0x 常速切换 + 竖排笺纸 / 横排注音一键切换
        ↓
[Step 2 · 孩子跟读打分（口语输出）]
  ├── 离线 SFSpeechRecognizer (zh-CN) 端侧识别，音频永不上传云端
  └── 自研「字级 + 拼音模糊对齐」容错引擎（宽容平翘舌/前后鼻音/同音字），输出字准率、完整度与鼓励印章
        ↓
[Step 3 · 挖空填空 / 上下句接龙（提取巩固）]
  ├── 聚焦考点名句与高频易错字，点击宣纸字块补全或上下句连线
        ↓
[Step 4 · EduSRS 科学复习排程]
  ├── 根据跟读得分 + 测验表现自动映射 FSRSRating，安排明日 / 3 日 / 7 日 / 14 日回溯复习
  └── 诗歌成长态从「萌芽 → 抽枝 → 含苞 → 朱砂通关印章」渐进演化
        ↓
[周末亲子彩蛋 · 飞花令 & 家长周报]
  ├── 周末开启「飞花令」（春/花/月/雪/山/水），亲子轮流接令或人机对答
  └── 家长通过乘法门控一键导出 A4 矢量「本周诗词成长周报 PDF」
```

### 1.3 v1 范围与明确边界

#### ✅ v1 必须实现
1. **小学必背 155 首完整离线数据**：涵盖小学一至六年级上下册部编版必背与扩展必背篇目，每首包含：标题、朝代、作者、年级学期、分句正文、逐字校对拼音（重点人工校对多音字与古诗传统审定音）、儿童友好白话简译（每句一句浅白解释）、考点名句标记、飞花令主题词索引与逐句范读时间戳。
2. **双排版模式一键切换**：
   - **横排注音儿童阅读模式**：大号清晰宋体 + 逐字正上方圆体声调拼音 + 逐句高亮；
   - **竖排诗词笺纸模式**：古典从右至左竖排 + 0.5pt 青丝栏竖线 + 题跋印章（默认支持在页面右上角一键切换，满足审美熏陶与低年级注音刚需）。
3. **范读播放与逐句卡拉OK高亮**：优先播放本地离线 M4A 真人范读（按 `audio_manifest.json` 句级时间戳同步高亮）；当音频资源缺失或开发/测试期，自动无缝降级为 `AVSpeechSynthesizer` 中文朗读并通过 `willSpeakRangeOfSpeechString` 驱动同样精准的逐句高亮。
4. **离线童声跟读评分引擎**：使用 `SFSpeechRecognizer(locale: Locale(identifier: "zh-CN"))` + `requiresOnDeviceRecognition = true`，配合 `PoemSproutCore.RecitationScorer` 执行字面匹配 + 拼音模糊容错对齐，给出字准率、完整度、漏读/易混字温和提示以及正向印章；若设备不支持离线语音或家长处于安静环境，提供「家长听背模式」手工点选句段通过。
5. **智能挖空与上下句接龙测验**：每首诗自动生成「名句挖空填空」与「上下句接龙」两套轻测验。
6. **FSRS-6 复习计划**：封装 `EduSRS.FSRSScheduler`，维护 155 首诗的独立记忆曲线，首页每日自动聚合「今日新诗 1 首 + 到期复习诗（最多 3 首防超载）」。
7. **周末「飞花令」亲子挑战**：内置「春、花、月、雪、山、水」6 大核心主题（免费体验「春」，会员解锁全部），支持「亲子双人轮流」与「诗芽小书童人机对战」，支持语音说诗句或关键字检索选句，离线判定诗句合法性与去重。
8. **家长周报 PDF 导出 + 家长门控**：复用 `EduPDF` 生成 A4 矢量 PDF 成长周报（含本周新背、复习数、平均字准率、本周掌握诗目清单与底部「剪下贴冰箱」复习小卡）；进入付费墙、周报分享及外链前触发乘法算术家长门控。

#### 🚫 v1 明确不做（严守边界）
- **不做视频讲解课 / 动画片**：避免高昂制作成本、大包体与流媒体服务器。
- **不做诗词社交社区 / 评论 / 榜单**：严格规避儿童向 UGC 审核风险（Guideline 1.2 & 1.3）。
- **不做成人长篇词话鉴赏与生僻文言注释**：与「西窗烛」彻底错位，释义严格控制在小学生能读懂的简短白话。
- **不做账号注册登录与云端录音上传**：100% 本地优先，保护儿童隐私。

---

## 2. 专属视觉设计系统与交互规范

### 2.1 设计语言：宋画青绿山水 × 童趣青芽诗笺

灵感取自北宋王希孟《千里江山图》的清雅淡青绿设色与古籍雕版笺纸，克制高留白，远离花哨卡通贴纸与刺眼霓虹色，同时保留温柔的圆角触感与植物「萌芽」成长隐喻，兼顾家长审美高级感与孩子护眼阅读舒适度。

### 2.2 色彩系统（`SongLandscapeTheme.ColorToken`）

| Token 名称 | 色值 (Hex) | 深色/护眼夜读模式 | 语义用途 |
|---|---|---|---|
| `silkCanvas` | `#F2F5F0` (绢本淡青底) | `#181F1D` (夜墨松青) | 全局底色、护眼画布背景 |
| `letterPaper` | `#FAFCF9` (素白诗笺面) | `#202926` (深青诗笺) | 诗词正文卡片、测验笺纸 |
| `mineralCyan` | `#2C5E5A` (远山石青) | `#5FA39C` (浅石青) | 主按钮、主标题、朗读当前句高亮底框、核心视觉锚点 |
| `sproutMoss` | `#6D9B6E` (嫩芽苔绿) | `#85B886` (柔嫩苔绿) | 成长进度、跟读读对字词、已掌握标签、萌芽图标 |
| `inscriptionInk` | `#2B302E` (题跋墨灰) | `#ECF0EC` (宣纸浅白) | 诗词正文、主要可读文本 |
| `inkMuted` | `#636B67` (淡墨青灰) | `#9EA8A3` (淡青灰) | 拼音注音、朝代作者、白话简译、辅助说明 |
| `sealVermilion` | `#B94135` (闲章朱红) | `#D45B4F` (温朱红) | **印章专用色**：通关朱砂闲章、考点名句下划点、飞花令令牌、录音中脉冲 |
| `silkRule` | `#DCE3DA` (青丝栏界线) | `#2F3B37` (暗青丝栏) | 0.5pt 竖排界格线、分割线、卡片细描边 |
| `mistHighlight` | `#E3ECE7` (薄雾青底) | `#283834` (暗雾青) | 逐句卡拉OK朗读底亮、选中字块 |

### 2.3 字体与排版规范（`SongLandscapeTheme.Typography`）

- **诗词正文**：优先使用系统宋体 `STSong` / `Songti SC`（SwiftUI `.font(.custom("Songti SC", size: 28))` 并回退 `.system(.title, design: .serif)`），笔画端正清晰，方便小学生辨认字形结构。
- **逐字注音**：`.system(size: 13, weight: .medium, design: .rounded)`，颜色 `inkMuted`，支持一键显隐拼音（高年级孩子背诵时可关掉拼音挑战）。
- **竖排诗词笺纸布局组件（`VerticalPoemScrollView`）**：
  - 采用纯 SwiftUI 自定义列式排版：每句诗词为独立一列，列序**从右至左**（`HStack` 内按逆序排列句列，顶部留白对齐，列间绘制 0.5pt `silkRule` 青丝栏竖线）；
  - 最右列为诗题（大号石青）与次列题跋（朝代·作者，小号淡墨，下方微缩进）；
  - 左下角留白处预留朱砂印章落款位（背诵通关后触发「盖章落印」弹性缩放 + 轻微触感 `.medium` 动画，印文如「已诵」「诗芽初成」）。
- **横排注音儿童阅读组件（`HorizontalPinyinPoemView`）**：
  - 逐字渲染 `RubyCharacterView(char: String, pinyin: String, highlightState: CharHighlightState)`，确保每个汉字正上方严格居中对齐对应声调拼音；
  - 朗读或跟读时，当前整句浮现 `mistHighlight` 温润青雾底栏，读准的字柔和点亮 `sproutMoss`。

### 2.4 印章式正向反馈体系（绝不打击儿童）

| 综合表现 | 印章名称 | 视觉呈现 | 触发条件 | 对应 `FSRSRating` |
|---|---|---|---|---|
| 优秀通关 | **朱砂满印 · 妙语连珠** | `#B94135` 方形阳文篆刻闲章 + 轻微水墨散开动效 | 完整度 ≥ 90% 且字准率 ≥ 85% | `.easy` (≥95%) / `.good` |
| 良好通过 | **青芽初绽 · 朗朗上口** | `#6D9B6E` 圆形苔绿芽章 | 完整度 ≥ 75% 且字准率 ≥ 70% | `.good` / `.hard` |
| 继续加油 | **春风细读 · 再试一遍** | `#2C5E5A` 椭圆石青轻章（绝不用刺眼红色大叉！） | 完整度 < 75% 或字准率 < 70% | `.again`（引导重听一句再读） |

---

## 3. 信息架构与核心页面规格

### 3.1 导航骨架（反 4.3 差异化）

采用**「今日一诗笺纸主页」为核心焦点**，底部采用极浅透明青绿胶囊切换条（4 个专属学习场景，不采用标准列表工具风格）：

1. **今日诗笺**（`TodayPoemView`）：打开即见今天要背的 1 首诗大留白笺纸 + 待复习小纸签，直接开始听、读、练。
2. **诗芽库**（`PoemLibraryView`）：部编版小学 155 首按「一年级上 ~ 六年级下」与「四季/山水/边塞/送别/田园」浏览。
3. **飞花令**（`FlyingFlowerView`）：周末亲子诗词对决台。
4. **周报**（`GrowthReportView`）：成长萌芽图谱、复习热力点与家长周报 PDF 导出（含右上角设置与家长专区）。

iPad 适配：在 `regular` 宽度下，首页左侧 62% 展示舒朗的竖排/横排大笺纸，右侧 38% 并排展示范读控制、白话简译与跟读得分面板，无需上下频繁滚动。

### 3.2 核心页面详细规格

#### 页面 A：今日诗笺主页（`TodayPoemView`）
- **顶部极简状态栏**：
  - 左侧：当前选择年级（如 `三年级上` 点击可切换）与今日进度胶囊（`今日新诗 1/1 · 待复习 2`）；
  - 右侧：一键排版切换按钮（`竖排笺纸` ↔ `横排注音`）、拼音显隐开关（`拼`）。
- **主体诗词笺纸画布**：
  - 展示当前诗作，名句下方以极细 `sealVermilion` 朱红圆点标示；
  - 点击任意诗句可单独点读该句，底部可展开折叠的「白话小译」（适合小朋友的 1–2 句画面感解释）。
- **三步引导操作坞（笺纸下方）**：
  1. **听范读**：播放/暂停按钮 + 语速切换（`0.8x 慢读` / `1.0x 正常`）+ 逐句进度条；
  2. **跟读背诵**：长按或点击开始录音，波形采用极简青绿水波线，支持「看诗跟读」与「遮字盲背（全诗隐去只留首字提示）」双模式；
  3. **闯关巩固**：进入该诗的「挖空填空」与「上下句接龙」小测验。
- **待复习书签条**：若今日有 `EduSRS` 到期复习诗，顶部以 1–3 张淡青书签条呈现，点选即可直接复习打卡。

#### 页面 B：跟读评分结算弹层（`RecitationResultSheet`）
- 顶部落盖对应等级印章（朱砂满印 / 青芽初绽 / 春风细读）；
- 展示**字准率**与**完整度**两个温和圆环指标；
- 逐字高亮对照板：读对的字标 `sproutMoss`，漏读或读偏的字标柔和浅琥珀/石青下划线，点击该字立即播报标准读音及拼音；
- 底部操作：`再读一遍` / `去挖空巩固` / `记入复习计划`（写入 `EduSRS` 并展示下次复习时间，如「2 天后再见」）。

#### 页面 C：挖空填空与上下句接龙（`PoemPracticeView`）
- **模式一：名句挖空**：自动隐去 2–4 个关键词或半句（优先选取 `examHighlightLines` 考点名句），下方提供 6–8 个宣纸方格字块（含少量同主题干扰字），点击填入空白，答错轻晃并给出单字提示。
- **模式二：上下句接龙**：给出一句诗的上句或下句，从 4 张青绿诗签中选择正确配对句，连对 4 题即盖印通关。

#### 页面 D：小学 155 首诗库（`PoemLibraryView`）
- 顶部搜索栏（支持搜诗名、作者、名句关键词）+ 筛选胶囊（`全部 155` / `一年级 ~ 六年级` / `已背诵` / `待复习` / `免费 20 首`）。
- 每首诗卡片展示：诗题、朝代作者、年级标签、成长图标（未学空芽 / 学习中嫩芽 / 复习中抽枝 / 已掌握朱砂小印）；
- 免费 20 首之外的篇目右上角带一枚轻巧淡青锁印，点击时弹出「家长解锁提示 → 乘法算术家长门控 → Paywall」。

#### 页面 E：周末飞花令亲子挑战（`FlyingFlowerView`）
- **令字选择台**：6 枚古典朱红圆形令牌——`春`（免费体验）、`花`、`月`、`雪`、`山`、`水`（会员解锁）。
- **对局模式**：
  - **亲子双人轮流**：爸爸/妈妈与宝贝交替说出含令字的古诗句（支持离线语音口述识别或选字提示卡），每回合 30 秒倒计时（可关闭计时防紧张）；
  - **小书童人机对战**：孩子说一句含「月」的诗句，系统从离线 155 首 + 扩展小学课外名句库中自动应答一句未重复的诗句。
- **判定与激励**：不重复且包含令字即得分，连胜 5 回合颁发「小小飞花令主」朱红纪念印章，可存入本周周报。

#### 页面 F：家长成长周报与设置（`GrowthReportView`）
- 展示孩子近 7 天背诵概览：新背篇目、复习巩固次数、连续背诵天数、平均字准率趋势折线（Swift Charts 青绿极简风格）。
- **一键生成「家长周报 PDF」**（会员功能，免费用户可预览首张样例图；点击导出/分享需经家长门控）：
  - 调用 `WeeklyReportPDFRenderer`（封装 `EduPDF`）生成单页 A4 矢量 PDF；
  - 内置 `PDFKit.PDFView` 实时预览 + 系统 `ShareLink`（支持打印、微信/邮件保存）。
- **家长设置区（经家长门控进入）**：
  - 每日新诗数量（默认 1 首，可选 1–2 首）、每日复习上限（默认 3 首）；
  - 年级同步起点设置（一至六年级）；
  - 语音识别模式切换（端侧离线识别 / 家长听背模式）；
  - 订阅管理与恢复购买；
  - **开源许可（展示 `docs/NOTICE.md`）**与隐私政策。

---

## 4. 技术架构与完整 `project.yml` 模板

### 4.1 三层解耦架构

1. **`../EduCoreKit`（共享无头底座）**：
   - `EduSRS`：驱动 155 首诗的 FSRS-6 复习计划、连续天数与热力统计；
   - `EduStore`：管理月付/年付/买断 StoreKit 2 状态机与 20 首免费额度 `QuotaGate`；
   - `EduContent`：加载只读 `poems_155.json` / `audio_manifest.json` / `flying_flower.json`，并用 `AtomicJSONStore` 原子化保存学习进度与复习日志；
   - `EduAudio`：提供 `AVAudioSession` 播放/录音模式协调（防止播放范读与启动麦克风跟读相互抢占中断）；
   - `EduPDF`：提供 A4 坐标系、页眉页脚、进度条与网格原语，渲染家长周报 PDF。
2. **`Packages/PoemSproutCore`（专属纯逻辑 Swift Package）**：
   - 依赖 `EduSRS`、`EduStore`、`EduContent`、`EduPDF`。
   - 承载全部诗词领域模型、拼音模糊标准化器、童声跟读对齐评分引擎、挖空/接龙出题器、飞花令离线判定引擎、家长乘法算术门控生成器、周报 PDF 布局渲染器。
   - **完全零 UIKit/SwiftUI 依赖（除条件编译 CoreGraphics PDF）**，macOS 上 `swift test` 秒级跑通。
3. **`PoemSprout/`（App 表现层与系统硬件服务）**：
   - 宋画青绿视觉系统与竖排/横排诗词组件；
   - `PoemAudioPlayer`（本地 M4A 播放 + 定时同步句索引 + `AVSpeechSynthesizer` 自动兜底）；
   - `OfflineSpeechRecognizer`（`SFSpeechRecognizer` 端侧实时转写流）。

### 4.2 完整 `project.yml` 模板

```yaml
name: PoemSprout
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
  PoemSproutCore:
    path: Packages/PoemSproutCore

targets:
  PoemSprout:
    type: application
    platform: iOS
    sources:
      - path: PoemSprout/Sources
      - path: PoemSprout/Resources
        excludes:
          - "**/*.storekit"
    dependencies:
      - package: PoemSproutCore
      - package: EduCoreKit
        product: EduSRS
      - package: EduCoreKit
        product: EduStore
      - package: EduCoreKit
        product: EduContent
      - package: EduCoreKit
        product: EduAudio
      - package: EduCoreKit
        product: EduPDF
    info:
      path: PoemSprout/Info.plist
      properties:
        CFBundleDisplayName: 诗芽
        CFBundleName: PoemSprout
        CFBundleShortVersionString: $(MARKETING_VERSION)
        CFBundleVersion: $(CURRENT_PROJECT_VERSION)
        UILaunchScreen:
          UIColorName: LaunchBackground
        ITSAppUsesNonExemptEncryption: false
        NSMicrophoneUsageDescription: "诗芽需要使用麦克风进行本地离线古诗跟读背诵评分，所有录音仅在设备本地识别，绝不上传至任何服务器。"
        NSSpeechRecognitionUsageDescription: "诗芽使用系统离线语音识别比对孩子背诵的古诗句，帮助温柔纠正漏字与多音字读音。"
    settings:
      base:
        PRODUCT_BUNDLE_IDENTIFIER: com.hanwang.poemsprout
        ASSETCATALOG_COMPILER_APPICON_NAME: AppIcon
        INFOPLIST_KEY_UIApplicationSceneManifest_Generation: YES
        INFOPLIST_KEY_UISupportedInterfaceOrientations_iPhone: "UIInterfaceOrientationPortrait"
        INFOPLIST_KEY_UISupportedInterfaceOrientations_iPad: "UIInterfaceOrientationPortrait UIInterfaceOrientationPortraitUpsideDown UIInterfaceOrientationLandscapeLeft UIInterfaceOrientationLandscapeRight"

  PoemSproutUITests:
    type: ui-testing
    platform: iOS
    sources:
      - path: PoemSprout/Tests/PoemSproutUITests
    dependencies:
      - target: PoemSprout
    settings:
      base:
        PRODUCT_BUNDLE_IDENTIFIER: com.hanwang.poemsprout.uitests

schemes:
  PoemSprout:
    build:
      targets:
        PoemSprout: all
    run:
      config: Debug
      storeKitConfiguration: PoemSprout/Resources/PoemSprout.storekit
    test:
      config: Debug
      targets:
        - PoemSproutUITests
```

---

## 5. 核心算法与引擎详细规格

### 5.1 童声宽容离线跟读评分引擎（`RecitationScorer`）

小学生声带偏高、断句不均匀，且 `SFSpeechRecognizer` 常将古诗生僻字转为同音现代字（如把「春眠不觉晓」识别为「春棉不觉小」，把「白日依山尽」识别为「白日一山进」）。若仅做汉字精确比对会严重误判并挫伤孩子积极性。因此设计**三层宽容序列对齐算法**：

1. **预处理与标点剥离**：
   - 从目标古诗正文提取纯汉字序列 `targetChars: [AnnotatedChar]`（每个字已附带校对后的标准无声调拼音 `basePinyin`，如 `眠 -> "mian"`）；
   - 从 `SFSpeechRecognizer` 输出文本剥离标点、空白与常见口语填充词（`嗯`、`啊`、`那个`），通过内建离线拼音转换表（或 `CFStringTransform(.toLatin)` 无声调化）得到 `spokenChars: [(char: Character, basePinyin: String)]`。
2. **拼音模糊归一化（`PinyinNormalizer`）**：
   - 将声母/韵母做儿童友好模糊折叠，生成 `fuzzyKey`：
     - 平翘舌归一化：`zh -> z`, `ch -> c`, `sh -> s`
     - 前后鼻音归一化：`ing -> in`, `eng -> en`, `ang -> an`
     - 边鼻音轻度容错（可选开关，默认开启）：`l / n` 仅降低惩罚权重而非判错
     - `f / h` 保留区分
3. **动态规划全局序列对齐（Needleman-Wunsch 变体）**：
   - 计算每个目标字与识别字的匹配得分：
     - 汉字完全一致：`+1.0`（状态 `.exactMatch`）
     - 同音字（`basePinyin` 相同）：`+1.0`（状态 `.homophoneMatch`，对古诗口语背诵视为完全正确！）
     - 模糊音近（`fuzzyKey` 相同，如童声平翘舌不准）：`+0.85`（状态 `.fuzzyMatch`，视为通过但温和标注可练发音）
     - 替换失配：`-0.6`（状态 `.mismatch`）
     - 漏读/多读（Gap）：`-0.5`（状态 `.omitted`）
   - 回溯最优对齐路径，输出逐字结果数组 `[CharRecitationOutcome]`。
4. **综合指标与鼓励等级**：
   - `completeness`（完整度）= 非 `.omitted` 的目标字数 / 总目标字数；
   - `accuracy`（字准率）=（`.exactMatch` × 1.0 + `.homophoneMatch` × 1.0 + `.fuzzyMatch` × 0.85）/ 总目标字数；
   - 根据第 2.4 节规则输出 `StampGrade`（`.vermilionFull` / `.mossSprout` / `.gentleRetry`）及一句童趣正向评语，并映射为 `EduSRS.FSRSRating` 供排程调用。

### 5.2 范读音频与逐句卡拉OK双轨引擎（`PoemAudioPlayer`）

- 读取 `audio_manifest.json` 查询当前 `poemID` 是否存在打包的本地 `.m4a` 文件：
  - **路径 A（真人录音优先）**：使用 `AVAudioPlayer` 播放本地 M4A（启用 `enableRate = true` 支持 `0.8x / 1.0x`），以 30Hz 定时器对照 `lineTimestamps: [LineTimeRange(lineIndex, startSec, endSec)]` 实时更新 `activeLineIndex`；支持点任意诗句 `seek(to: startSec)` 单句精听。
  - **路径 B（`AVSpeechSynthesizer` 无缝兜底）**：当未找到 M4A 资源时，按句构造带轻微句间停顿（`postUtteranceDelay = 0.45s`）的 `AVSpeechUtterance`（语种 `zh-CN`，优先选择已安装的高质量中文女声/播音声音，速率 `0.42` 对应慢读、`0.48` 对应常速），在 `AVSpeechSynthesizerDelegate.didStart` 回调中精确推进 `activeLineIndex`，实现与真人录音完全一致的逐句卡拉OK高亮。
- 音频会话通过 `EduAudio` 协调器在 `.playback`（听范读）与 `.playAndRecord`（跟读录音）之间干净切换，并在录音前自动停止正在播放的范读。

### 5.3 智能挖空与上下句接龙出题引擎（`ClozeQuizGenerator` / `RelayQuizGenerator`）

- **挖空填空**：
  - 优先从 `poem.examHighlightLineIndices` 选句；每题从单句中挖去 2 个核心实词字（避开纯虚词如「之、乎、的」优先选名/动/形容词），混淆项从同诗其他字及同朝代高频字池抽取 4–6 个，确保每次进入顺序可复现（支持注入 `RandomNumberGenerator` 便于单测）。
- **上下句接龙**：
  - 按两句一对（偶句配奇句）构建题干，干扰项优先从**同体裁**（五言配五言、七言配七言）的其他诗句中抽取，避免字数一眼穿帮。

### 5.4 周末「飞花令」离线判定引擎（`FlyingFlowerEngine`）

- 主题令牌：`["春", "花", "月", "雪", "山", "水"]`（可扩展）。
- `flying_flower.json` 预编译每个令字对应的合法小学诗句索引（从 155 首必背诗 + 约 120 句常见小学课外名句自动抽取，附来源诗名与作者）。
- 玩家提交一句文本（语音转写或手动输入）：
  1. 标准化去除标点，校验是否包含目标令字（支持同音容错查表匹配库内最接近诗句，编辑距离 ≤ 1 且包含令字即自动纠偏归档为标准诗句）；
  2. 检查是否已在当前局 `usedLineIDs` 中出现（防重复）；
  3. 判定通过后，若是人机对战模式，AI 从剩余未用合法诗句中随机挑选一句作答并朗读；若库内全被用完或人类主动认输，生成对局战报。

### 5.5 家长周报 PDF 渲染引擎（`WeeklyReportPDFRenderer`）

- 基于 `EduPDF.PDFCanvasBuilder` 绘制 A4（595.2 × 841.8 pt）单页青绿雅致周报：
  1. **页眉**：诗芽标题 + 统计周期（如 `2026年11月23日 – 11月29日`）+ 淡青色山脉极简线条装饰；
  2. **核心四格统计栏**（复用 `EduPDF.GridPrimitives.drawKeyValueGrid`）：本周新背诗数、复习巩固次、连续打卡天数、平均背诵字准率；
  3. **本周诗目掌握明细表**：诗名、作者、最高字准率、已获印章（朱砂/青芽）、下次复习日期；
  4. **底部亲子冰箱贴复习小卡区**：虚线裁切框内排列 4 张本周待巩固的名句挖空小卡，方便家长打印后剪下贴在书桌或冰箱上随时问答。

### 5.6 家长门控（`MultiplicationGateGenerator`）

- 每次弹出生成一道小学低年级无法瞬间心算、但成人 2 秒可答的双位数/大九九乘法题（如 `7 × 8`、`9 × 6`、`12 × 4`，结果范围 `36...96`）；
- 提供 1 个正确答案 + 3 个相近干扰选项按钮（或数字键盘输入），连续答错 3 次自动刷新题目，通过后授予单次会话 60 秒家长操作通行证。

---

## 6. Swift 数据模型与离线内容管线规格

### 6.1 核心 Swift 6 模型（`Packages/PoemSproutCore/Sources/PoemSproutCore/Models/`）

```swift
import Foundation
import EduSRS

public enum GradeSemester: String, Codable, Sendable, CaseIterable, Comparable {
    case g1s1, g1s2, g2s1, g2s2, g3s1, g3s2, g4s1, g4s2, g5s1, g5s2, g6s1, g6s2
    public static func < (lhs: Self, rhs: Self) -> Bool {
        Self.allCases.firstIndex(of: lhs)! < Self.allCases.firstIndex(of: rhs)!
    }
}

public enum PoemForm: String, Codable, Sendable {
    case wuyanJueju      // 五言绝句
    case qiyanJueju      // 七言绝句
    case wuyanLvshi      // 五言律诗
    case qiyanLvshi      // 七言律诗
    case ci              // 词
    case yuefuOrGushi    // 乐府/古体诗
}

public struct AnnotatedChar: Codable, Sendable, Equatable {
    public let char: String            // 单个汉字或标点
    public let pinyin: String?         // 带声调拼音（标点为 nil），如 "xié"
    public let basePinyin: String?     // 无声调拼音，如 "xie"（用于跟读比对）
    public let isPolyphoneNote: Bool   // 是否属于教材重点多音字
}

public struct PoemLine: Codable, Sendable, Equatable, Identifiable {
    public let id: Int                 // 0-based 行号
    public let text: String            // 含标点诗句，如 "春眠不觉晓，"
    public let chars: [AnnotatedChar]
    public let plainTranslation: String // 儿童友好单句白话简译
    public let isExamHighlight: Bool   // 是否为小学考点名句
}

public struct Poem: Codable, Sendable, Equatable, Identifiable {
    public let id: String              // 稳定 ID，如 "g1s1_001_yong_e"
    public let indexNumber: Int        // 1 ... 155
    public let title: String
    public let dynasty: String         // 唐 / 宋 / 汉 / 清 ...
    public let author: String
    public let gradeSemester: GradeSemester
    public let form: PoemForm
    public let isFreeTier: Bool        // 前 20 首核心必背诗为 true
    public let themeTags: [String]     // ["春", "山水", "田园"]
    public let lines: [PoemLine]
    public let backgroundTip: String   // 40 字以内童趣背景导读
    public let flyingFlowerKeys: [String] // 命中的飞花令字 ["春", "花"]
}

public enum SproutStage: Int, Codable, Sendable {
    case seed = 0        // 未学习
    case sprouting = 1   // 初读/跟读中
    case budding = 2     // 复习巩固中 (reps >= 1)
    case stamped = 3     // 已牢固掌握 (stability >= 14d 且最近字准 >= 85%)
}

public struct PoemProgressRecord: Codable, Sendable, Equatable, Identifiable {
    public var id: String { poemID }
    public let poemID: String
    public var fsrs: FSRSCard          // 直接复用 EduSRS.FSRSCard
    public var stage: SproutStage
    public var bestAccuracy: Double    // 0.0 ... 1.0
    public var bestCompleteness: Double
    public var practiceCount: Int
    public var lastRecitedAt: Date?
}
```

### 6.2 离线内容管线与音频资源策略

1. **文本底座构建（`Scripts/build_poem_corpus.py`）**：
   - 从 MIT 许可的 `chinese-poetry/chinese-poetry`（全唐诗、宋词、蒙学等 JSON 数据）按小学部编版必背 155 首白名单索引抽取原诗正文与作者朝代；
   - 通过内置多音字校对覆写表 `polyphone_overrides.json` 严格修正教材审定读音（例如：`斜(xié)`、`少(shào)小离家`、`泊(bó)船瓜洲`、`朝(zhāo)辞白帝`、`行(háng)一行白鹭`、`重(chóng)山`、`更(gèng)上一层楼`、`乐(lè)游原`、`将(jiāng)进酒`、`长(cháng/zhǎng)` 等）；
   - 生成带 `ContentManifest`（含 `sha256`、`version`、`itemCount: 155`）的 `poems_155.json` 与 `flying_flower.json`，由 `EduContent.BundleContentLoader` 只读加载。
2. **音频资源清单（`audio_manifest.json`）**：
   - 结构：`{ "poemID": { "filename": "g1s1_001_yong_e.m4a", "durationSec": 18.4, "lineTimestamps": [{"lineIndex": 0, "start": 1.2, "end": 4.8}, ...] } }`；
   - **包体预算**：155 首小学古诗平均每首 22 秒，采用 64kbps HE-AAC 单声道 M4A 编码，每首约 180KB，155 首总计 **≈ 28MB**（远低于 45MB 红线）；
   - **开发与单元测试期**：`audio_manifest.json` 可仅声明元数据或标记 `filename: null`，`PoemAudioPlayer` 自动走 `AVSpeechSynthesizer` 中文朗读兜底，保证零外部录音文件也能完整跑通所有功能与单测；上架前替换/注入录制好的 M4A 文件即可无缝升级。

---

## 7. StoreKit 2 变现与免费额度方案

### 7.1 商品清单（`PoemSprout.storekit`）

| Product ID | `StoreProductKind` | 国区价格 | 美区锚点 | 说明 |
|---|---|---|---|---|
| `com.hanwang.poemsprout.pro.monthly` | `.subscriptionMonthly` | ¥18 / 月 | $2.99 / mo | 按月灵活订阅 |
| `com.hanwang.poemsprout.pro.yearly` | `.subscriptionYearly` | ¥98 / 年 | $14.99 / yr | 主推方案（合 ¥8.1/月，省 55%），可配 7 天免费试用 |
| `com.hanwang.poemsprout.pro.lifetime` | `.lifetime` | ¥198 买断 | $29.99 | 一次购买覆盖小学六年全部 155 首 |

### 7.2 免费额度与触发门控（接入 `EduStore.QuotaGate`）

| 功能项 | 免费版 | 诗芽会员 (Pro) |
|---|---|---|
| 古诗数量 | **20 首核心必背诗**免费完整体验（覆盖 1–6 年级代表篇目） | **全部 155 首**小学部编版必背完整诗库 |
| 听范读 + 竖排/横排切换 + 离线跟读评分 | ✅ 20 首内完整可用 | ✅ 155 首全部可用 |
| 挖空填空 + 上下句接龙 + FSRS 复习 | ✅ 20 首内完整可用 | ✅ 155 首全部可用 |
| 周末「飞花令」亲子挑战 | 免费体验「春」主题 | ✅ 完整 6 大主题词库（春/花/月/雪/山/水） |
| 家长周报 PDF 导出打印 | 仅可预览周报样例 | ✅ 无限次生成真实数据 A4 周报 PDF 并导出打印 |

### 7.3 家长门控与青绿山水 Paywall 规范

- **强制家长门控**：任何点击「升级会员」「解锁全部 155 首」「恢复购买」的操作，必须先通过 `ParentalGateSheet`（随机乘法题验证），杜绝儿童误点订阅。
- **专属视觉 Paywall**：绢本淡青背景 + 远山青绿线条插画 + 清晰三档卡片（年卡配 `闲章朱红` 印章角标「六年小学推荐」），明确展示续费规则、取消方式、隐私声明与恢复购买入口。

---

## 8. 隐私权限与审核合规

### 8.1 面向儿童的隐私与权限铁律（Guideline 1.3 & 5.1.4）

- **零个人身份信息收集**：不要求填写孩子真实姓名、年龄、手机号或邮箱；周报抬头默认写「诗芽小书童」，仅允许家长在本地自定义一个昵称（纯本机存储，不联网）。
- **端侧离线语音识别**：
  - 麦克风（`NSMicrophoneUsageDescription`）与语音识别（`NSSpeechRecognitionUsageDescription`）权限**仅在首次点击「跟读背诵」时请求**；
  - 强制设置 `SFSpeechAudioBufferRecognitionRequest.requiresOnDeviceRecognition = true`，确保童声录音绝不离开设备；
  - 若用户拒绝麦克风权限或设备未下载中文离线语音包，自动提供「家长听背点选通过」模式，不阻断学习闭环。
- **`PrivacyInfo.xcprivacy`**：
  - `NSPrivacyTracking = false`
  - `NSPrivacyTrackingDomains = []`
  - `NSPrivacyCollectedDataTypes = []`
  - `NSPrivacyAccessedAPITypes`：仅申报 `NSPrivacyAccessedAPICategoryUserDefaults`（`CA92.1`，用于权益缓存、年级选择与排版偏好）及 `NSPrivacyAccessedAPICategoryFileTimestamp`（`C617.1`，用于本地 JSON 进度读写与临时 PDF 导出）。

### 8.2 App Store 审核要点防护

- **Guideline 4.3（防雷同）**：主分类选 `Books`（次分类 `Education`），与同类工具明显区分；宋画青绿山水 + 竖排诗词笺纸 + 朱砂印章 + 亲子飞花令具有极高辨识度。
- **Guideline 1.3（儿童分类/儿童用户安全）**：所有内购入口、外链、PDF 分享均受乘法算术家长门控保护；无任何广告 SDK、无社交、无第三方埋点。
- **内容版权合规**：古诗词正文为公有领域文学作品，基础语料来自 `chinese-poetry/chinese-poetry`（MIT），注音校对与儿童白话简译为自研原创；完整许可声明展示在「家长设置 → 开源许可」。

---

## 9. Codex 里程碑与单元测试用例清单

### 9.1 开发里程碑（`M0 -> M5`）

1. **M0 · 工程骨架、青绿设计系统与离线诗库 Schema**：
   - 建立 `project.yml`、`Packages/PoemSproutCore/Package.swift`、`PoemSprout.storekit`、`PrivacyInfo.xcprivacy`、`SongLandscapeTheme`。
   - 构建 `poems_155.json`（含完整 155 首部编版小学必背古诗词结构化数据，其中标注 20 首 `isFreeTier: true`）、`audio_manifest.json`、`flying_flower.json` 及 `Scripts/build_poem_corpus.py`。
   - 验收：`xcodegen generate`、`swift test`、`xcodebuild` 全部通过。
2. **M1 · 跟读评分引擎 + 测验出题 + 飞花令 + 家长门控**：
   - 实现 `PinyinNormalizer`、`RecitationScorer`、`ClozeQuizGenerator`、`RelayQuizGenerator`、`FlyingFlowerEngine`、`MultiplicationGateGenerator`。
   - 验收：`PoemSproutCoreTests` 覆盖童声同音/平翘舌容错、挖空接龙、飞花令判定与门控逻辑，全部通过。
3. **M2 · 今日计划调度器 + 家长周报 PDF 渲染器**：
   - 接入 `EduSRS` 实现 `DailyPoemPlanner`（今日新诗 + 到期复习 + 成长阶段演进）；接入 `EduPDF` 实现 `WeeklyReportPDFRenderer` 输出合法 A4 PDF `Data`。
   - 验收：单测验证 FSRS 复习队列与生成的 PDF 字节头 `%PDF-`、页数与尺寸合法。
4. **M3 · 宋画青绿主页 + 竖排/横排切换 + 范读与离线跟读闭环**：
   - 实现 `TodayPoemView`、`VerticalPoemScrollView`、`HorizontalPinyinPoemView`、`PoemAudioPlayer`（M4A 优先 + `AVSpeechSynthesizer` 兜底逐句高亮）、`OfflineSpeechRecognizer`（含家长听背降级模式）及 `RecitationResultSheet` 印章动画。
5. **M4 · 155 首诗库 + 挖空接龙练习 + 周末飞花令 UI**：
   - 实现 `PoemLibraryView`、`PoemPracticeView`、`FlyingFlowerView`。
6. **M5 · 家长周报预览 + 家长门控 + StoreKit 2 变现与合规打磨**：
   - 接入 `EduStore`、实现 20 首免费 `QuotaGate`、`ParentalGateSheet`、青绿山水 Paywall、`GrowthReportView`（PDF 预览与分享）及 `SettingsView`（含 `NOTICE.md` 开源许可页）。

### 9.2 必写单元测试用例清单（`PoemSproutCoreTests`）

| 模块 | 测试文件 | 必测用例 |
|---|---|---|
| 诗库数据完整性 | `PoemCorpusIntegrityTests.swift` | 1. 准确加载 155 首诗，ID 全局唯一且 `indexNumber` 覆盖 1...155；<br>2. `isFreeTier == true` 严格等于 20 首且覆盖 1–6 年级；<br>3. 每首诗每个汉字均有非空 `pinyin` 与 `basePinyin`；<br>4. 重点多音字（如「石径斜 `xié`」「少小 `shào`」「泊船 `bó`」「朝辞 `zhāo`」）校验通过。 |
| 拼音模糊与跟读评分 | `RecitationScorerTests.swift` | 1. 完全正确背诵得分 1.0，输出 `.vermilionFull` 与 `.easy`；<br>2. 同音异字（如「春棉不觉小」对照「春眠不觉晓」）识别为 `.homophoneMatch` 且字准率 1.0；<br>3. 童声平翘舌/前后鼻音误差（如 `shi -> si`、`ing -> in`）按 `.fuzzyMatch` 宽容计 0.85 分；<br>4. 漏背半句时准确降低完整度并定位 `.omitted` 位置；<br>5. 空输入安全返回 0 分与 `.gentleRetry`，绝不崩溃。 |
| 挖空与接龙测验 | `PoemQuizTests.swift` | 1. 挖空优先选中 `isExamHighlight` 句且选项必然包含全部正确答案、无重复干扰字；<br>2. 上下句接龙干扰项与正确答案字数/体裁一致（五言不混入七言）；<br>3. 固定随机种子输出可复现。 |
| 飞花令引擎 | `FlyingFlowerEngineTests.swift` | 1. 提交含令字「春」的合法诗句判胜并记录已用；<br>2. 重复提交同一诗句被拦截并提示「这句已经用过啦」；<br>3. 不含令字的诗句判无效；<br>4. 人机模式 AI 应答诗句包含目标令字且不与历史重复。 |
| 今日规划与 FSRS | `DailyPoemPlannerTests.swift` | 1. 按当前年级优先推荐未学新诗，每日最多 1 首新诗 + 最多 3 首到期复习诗；<br>2. 免费用户仅在 20 首免费池内自动排新诗，不越权推荐锁定诗；<br>3. 连续复习后 `SproutStage` 正确从 `.seed -> .sprouting -> .budding -> .stamped` 演进。 |
| 家长周报 PDF | `WeeklyReportPDFTests.swift` | 1. 输入一周学习记录生成非空 `Data`，头部为合法 `%PDF-` 签名；<br>2. 无新背诗的空周也能生成鼓励版周报且不崩溃；<br>3. 超过 8 首诗时表格自动截断或分页不溢出 A4 边距。 |
| 家长门控与额度 | `ParentalGateAndQuotaTests.swift` | 1. 乘法门控生成题目结果范围在 `36...96`，选项含 1 个唯一正确答案与 3 个互异干扰项；<br>2. 答错 3 次触发自动换题；<br>3. `QuotaGate` 准确放行 20 首免费诗与「春」飞花令，拦截其余 135 首与 PDF 导出。 |
