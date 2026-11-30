# AGENTS.md — 解剖 (Anatomia) · 人体解剖图谱

> 必须同时遵守上级总规范 [`../AGENTS.md`](../AGENTS.md) 与本文件。
> 完整设计规格见 [`docs/DESIGN.md`](./docs/DESIGN.md)，竞品拆解与行业标杆方案见 [`docs/COMPETITOR_RESEARCH.md`](./docs/COMPETITOR_RESEARCH.md)，临床暗室 5 屏高保真交互原型与视觉规范见 [`docs/design-mockup.html`](./docs/design-mockup.html)，开源合规与 CC-BY-SA 署名见 [`docs/NOTICE.md`](./docs/NOTICE.md)。

## 1. 项目身份与红线

- **App 名称**：解剖（英文名：Anatomia）
- **Bundle ID**：`com.hanwang.anatomia`
- **Team ID**：`QY29J9ZMPU`
- **App Store 分类**：主分类 `Medical`（副分类 `Reference`）
- **平台与工具**：iOS 17.0+（`TARGETED_DEVICE_FAMILY: "1,2"`，iPhone + iPad）、Swift 6.0（严格并发）、XcodeGen（`project.yml`）
- **依赖 `EduCoreKit` 子库**：`EduSRS`、`EduStore`、`EduContent`
- **专属 Core Package**：`Packages/AnatomiaCore`（可在 macOS 直接 `swift test`）
- **核心架构约束（防 3D 资产卡死）**：
  - 必须实现统一视口协议 `AnatomyViewportProvider`，同时承载：
    1. **2D 高精度多视图分层矢量图谱（v1.0 默认主力引擎）**：前位（Anterior）/ 后位（Posterior）/ 侧位（Lateral）多解剖层级矢量路径叠加、X-Ray 透明度控制、结构隔离（Isolate）与精准命中测试；
    2. **3D RealityKit USDZ 渐进扩展通道**：支持加载压缩后的重点局部 USDZ（颅骨/心脏/脊柱/手骨，总包体积严格控制 ≤ 150MB）；当局部 3D 模型尚未就绪时自动回退至 2D 多视图，严禁因缺失 `.usdz` 阻塞编译或测试。
- **医疗审核红线**：
  - 严禁出现任何诊断建议、疾病自测、用药指导或症状问诊文案；
  - 必须在首次启动说明、设置页及结构详情抽屉底部固定展示「本应用仅用于医学解剖教育与学习参考，不构成任何临床诊断或医疗建议」免责声明。

## 2. 目录结构约定

```text
anatomia/
├── AGENTS.md
├── project.yml
├── docs/
│   ├── DESIGN.md
│   ├── COMPETITOR_RESEARCH.md     # CN+US 竞品拆解与医考复习/2D渐进3D/X-Ray交互/医疗审核方案
│   ├── design-mockup.html         # 临床影像暗室 5 屏 iOS 高保真交互原型（支持 5 层剥离与 X-Ray）与设计规范
│   └── NOTICE.md
├── Packages/
│   └── AnatomiaCore/
│       ├── Package.swift
│       ├── Sources/AnatomiaCore/
│       │   ├── Models/            # AnatomySystem, AnatomyRegion, AnatomyStructure, LayerSpec
│       │   ├── Viewport/          # AnatomyViewportProvider, LayerCompositor, VectorHitTester
│       │   ├── Search/            # TrilingualSearchEngine (中/英/拉丁/TA2)
│       │   ├── Quiz/              # PinQuizEngine, StructureQuizSession
│       │   ├── Study/             # AnatomySRSCoordinator (桥接 EduSRS)
│       │   └── Repository/        # AnatomyContentRepository, ProgressStore
│       └── Tests/AnatomiaCoreTests/
├── Anatomia/
│   ├── Sources/
│   │   ├── App/                   # AnatomiaApp.swift, AppDependencies.swift
│   │   ├── DesignSystem/          # AnatomiaTokens.swift (临床暗室美学)
│   │   ├── Viewport/              # LayeredVectorViewportView.swift, RealityKitViewportView.swift
│   │   ├── Features/
│   │   │   ├── Atlas/             # AtlasWorkspaceView, LayerPeelSlider, SystemRegionPicker
│   │   │   ├── Inspector/         # StructureDrawerSheet, ClinicalNotesSection
│   │   │   ├── Quiz/              # PinQuizView, HighlightChoiceQuizView
│   │   │   ├── Review/            # SRSReviewView (医考间隔重复)
│   │   │   ├── Paywall/           # AnatomiaPaywallView (买断 ¥98 / $14.99)
│   │   │   └── Settings/          # SettingsView, MedicalDisclaimerView, LicenseNoticeView
│   │   └── Store/                 # AtlasSessionStore (@Observable)
│   ├── Resources/
│   │   ├── Assets.xcassets
│   │   ├── PrivacyInfo.xcprivacy
│   │   ├── StoreKit/Anatomia.storekit
│   │   ├── Content/               # anatomy_manifest.json, structures.json, vector_layers/*.json
│   │   └── Models3D/              # 可选压缩 USDZ（skull.usdz, heart.usdz 等，按需加载）
│   └── Localization/
│       ├── zh-Hans.lproj/Localizable.strings
│       └── en.lproj/Localizable.strings
└── scripts/
    └── build_anatomy_pack.py      # 离线术语与矢量层校验/打包脚本
```

## 3. 范围纪律

### v1 必须完成
- 8 大解剖系统（骨骼、肌肉、循环、神经、呼吸、消化、泌尿、内分泌）、400 个医考高频结构完整离线数据（附 TA2 编码与中/英/拉丁三语名词）。
- 2D 多视图（前/后/侧）分层矢量渲染引擎 + 右侧垂直层级剥离滑块（皮肤 → 肌肉 → 血管神经 → 骨骼 → 脏器）+ X-Ray 半透明透视与单结构 Isolate 隔离。
- `AnatomyViewportProvider` 协议 + `RealityKitViewportView` 可选 3D 局部视口（含空资产优雅降级）。
- 双模式标签测验（点图找结构 Pin Quiz + 看高亮选学名 Multiple-Choice）+ `EduSRS` 医考记忆复习。
- StoreKit 2 买断内购（`com.hanwang.anatomia.pro.lifetime`）：骨骼系统 50 个结构全功能免费，其余 7 大系统 350 个结构、全系统测验与 FSRS 复习一次买断解锁。

### 明确不做（严禁擅自添加）
- 不做手术教学视频或真人临床影像诊断库。
- 不做病理分析、症状自查或 AI 问诊助手。
- 不做全身体检式超高面数 3D 扫描模型（防止包体失控与低端机 OOM）。
- 不做账号登录、云同步后端、社区讨论或广告 SDK。

## 4. 开源合规与许可核查

- 仅参考 `ashemag/human-atlas`（MIT）交互架构，保留 MIT 署名。
- 若集成源自 `Kevin-Mattheus-Moerman/BodyParts3D`（CC-BY-SA 2.1 JP）或 `Z-Anatomy/Models-of-human-anatomy`（CC-BY-SA 4.0）的 3D 衍生 USDZ 模型：
  - 必须在「设置 → 开源许可与医学署名」完整呈现 `docs/NOTICE.md`；
  - 必须提供改编后 USDZ 衍生模型的同等 CC-BY-SA 下载说明链接；
  - 闭源 App 的 Swift 源码不受 CC-BY-SA 资产许可传染，但不得将任何 GPL/AGPL 代码混入工程。

## 5. 验证命令

每个里程碑完成后必须全部执行并通过：

```bash
xcodegen generate
cd Packages/AnatomiaCore && swift test
cd ../..
xcodebuild -project Anatomia.xcodeproj -scheme Anatomia \
  -destination 'platform=iOS Simulator,name=iPhone 16' build
```
