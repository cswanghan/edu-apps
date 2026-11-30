# AGENTS.md — 卡序 (CardSeq) · FSRS 记忆卡

> 请先阅读工作区总规范 [`../AGENTS.md`](../AGENTS.md) 与共享引擎设计 [`../EduCoreKit/docs/DESIGN.md`](../EduCoreKit/docs/DESIGN.md)，再结合本项目 [`docs/DESIGN.md`](./docs/DESIGN.md)、[`docs/COMPETITOR_RESEARCH.md`](./docs/COMPETITOR_RESEARCH.md)（竞品与行业标杆方案）、[`docs/design-mockup.html`](./docs/design-mockup.html)（瑞士网格高保真视觉与交互原型）与 [`docs/NOTICE.md`](./docs/NOTICE.md) 推进开发。

## 1. 项目身份与工程基线

- **App 名称**：卡序（英文名：CardSeq）
- **Bundle ID**：`com.hanwang.cardseq`
- **Team ID**：`QY29J9ZMPU`
- **平台与语言**：iOS 17.0+（`TARGETED_DEVICE_FAMILY: "1,2"`，iPhone + iPad），Swift 6.0，`SWIFT_STRICT_CONCURRENCY: complete`
- **工程生成**：XcodeGen（唯一事实来源：`project.yml`，严禁手改 `.xcodeproj`）
- **App Store 分类**：Primary `Productivity` / Secondary `Education`
- **共享引擎依赖**：`../EduCoreKit` 中的 `EduSRS`、`EduStore`、`EduContent`（**不要**引入无关的 `EduAudio` / `EduPDF` / `EduGeo`）
- **第三方 SwiftPM 依赖（仅允许 MIT）**：
  - `GRDB.swift`（MIT）：本地 SQLite 存储与只读读取 `.apkg` 内嵌数据库
  - `ZIPFoundation`（MIT）：解压 `.apkg` 归档文件

## 2. 目录结构约定

```text
cardseq/
├── AGENTS.md
├── project.yml
├── docs/
│   ├── DESIGN.md
│   ├── COMPETITOR_RESEARCH.md
│   ├── design-mockup.html
│   └── NOTICE.md
├── Packages/
│   └── CardSeqCore/
│       ├── Package.swift
│       ├── Sources/CardSeqCore/
│       │   ├── Models/          # Deck, Note, StudyCard, CardKind, DeckSettings, MediaAsset
│       │   ├── Cloze/           # ClozeParser ({{c1::ans::hint}} -> Card 展开与渲染片段)
│       │   ├── Storage/         # CardSeqDatabase (GRDB), Migrations, Repositories
│       │   ├── ImportExport/    # APKGImporter (纯 Swift ZIP+SQLite), CSVCodec, JSONBackupCodec
│       │   ├── Scheduler/       # DeckReviewQueue, CardSeqFSRSEngine (封装 EduSRS)
│       │   └── Analytics/       # RetentionForecast, HeatmapAggregator
│       └── Tests/CardSeqCoreTests/
└── CardSeq/
    ├── Sources/
    │   ├── App/                 # CardSeqApp, AppContainer, NavigationShell
    │   ├── DesignSystem/        # SwissTheme (色彩/字体/0.5pt网格/索引卡样式)
    │   ├── Features/
    │   │   ├── DeckIndex/       # 索引抽屉、层级子牌组、到期角标
    │   │   ├── ReviewFlow/      # 全屏翻面物理手势流、4 档评分与间隔预览
    │   │   ├── CardEditor/      # 基础卡、挖空卡、PencilKit 手写卡、Vision OCR 导入
    │   │   ├── ImportCenter/    # .apkg / CSV 导入向导与备份导出
    │   │   ├── Analytics/       # 365 天热力图、30 天到期预测与遗忘曲线
    │   │   └── Paywall/         # 瑞士排版专属 Pro 订阅与买断页
    │   └── Services/            # CloudKitSyncService (CKSyncEngine), VisionOCRService, PencilKitStore
    ├── Resources/
    │   ├── Assets.xcassets
    │   ├── PrivacyInfo.xcprivacy
    │   ├── CardSeq.storekit
    │   └── SampleDecks/         # 首次安装引导示例牌组 (JSON)
    └── Tests/CardSeqUITests/
```

## 3. 绝对红线（不可违背）

1. **严禁 GPL 污染**：绝不可复制、翻译或参考移植 `Anki-Android`（GPL-3.0）或 Anki 桌面端（AGPL-3.0）的任何源码。`.apkg` 导入必须 100% 由自研 Swift 代码结合 `ZIPFoundation`（MIT）与 `GRDB.swift`（MIT）完成。
2. **商标与 4.3 防护**：
   - App 名称、副标题、UI 文案、截图中**严禁出现 "Anki" 商标搭便车**；导入入口统一使用「导入 `.apkg` 牌组包」。
   - 视觉必须严格执行瑞士国际主义网格与物理索引卡盒风格（`#FFFFFF` / `#F7F7F5` / `#E2E2DD` / `#111111` / `#D92B2B`），绝不可做成复古蓝灰列表。
   - 导航骨架为「索引抽屉（iPhone 列表 / iPad `NavigationSplitView`）+ 全屏物理卡片翻面手势流」，严禁套用传统 4-Tab 底栏。
3. **范围红线（明确不做）**：v1 不做 AI 制卡、不做共享牌组市场/社区、不做用户账号注册登录系统。
4. **并发与持久化安全**：所有跨 actor 传递的数据模型必须遵循 `Sendable`；SQLite 读写全部封装在 `GRDB` 的 `DatabaseQueue` / `DatabasePool` 事务内。

## 4. 里程碑推进与强制验收命令

按 `docs/DESIGN.md` 第 9 节的 `M0 -> M5` 顺序推进，每个里程碑结束必须执行并全部通过：

```bash
# 1. 生成 Xcode 工程（每改动 project.yml 或新增文件后必跑）
xcodegen generate

# 2. 核心纯逻辑包单测（macOS 秒级运行，核心模块覆盖率 >= 85%）
cd Packages/CardSeqCore && swift test

# 3. iOS 模拟器编译验证（如本地无 iPhone 16，先用 xcrun simctl list devices available 替换）
cd /Users/hanwang/Documents/workspaces/edu-apps/cardseq
xcodebuild -project CardSeq.xcodeproj -scheme CardSeq \
  -destination 'platform=iOS Simulator,name=iPhone 16' build
```

## 5. 关键设计核对清单

- [ ] 免费版严格限制：最多 1 个牌组且最多 100 张活跃卡片；超出后允许继续复习已有卡片，但新建/导入触发专属 Paywall。
- [ ] `.apkg` 导入测试必须覆盖 `collection.anki2` 与 `collection.anki21` 两种 SQLite schema、媒体映射重命名、`{{c1::...}}` 挖空语法解析与损坏包容错。
- [ ] CloudKit 仅使用 `CKContainer.default().privateCloudDatabase`，不要求任何独立注册登录。
- [ ] 相机/相册权限仅在点击「拍照 OCR 摘录」时触发申请，并附清晰中文/英文用途说明。
- [ ] 「设置 → 开源许可」完整展示 `docs/NOTICE.md` 内容。
