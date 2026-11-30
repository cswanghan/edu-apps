# EduApps 产品线通用 Codex 开发规范

本文件约束 `/Users/hanwang/Documents/workspaces/edu-apps/` 下所有 10 款 iOS App 与共享引擎 `EduCoreKit` 的共同工程红线。进入任意子项目开发时，必须同时遵守本文件与子项目根目录的 `AGENTS.md`。

## 1. 工程基线

- **平台**：iOS 17.0+（SwiftUI + `@Observable` + Swift Concurrency）
- **语言**：Swift 6.0，开启 `SWIFT_STRICT_CONCURRENCY: complete`
- **工程描述**：统一使用 **XcodeGen**（`project.yml`）。禁止手工修改 `.xcodeproj`，凡增删文件/依赖/Target/权限，一律改 `project.yml` 后执行 `xcodegen generate`。
- **Bundle ID**：`com.hanwang.<slug>`；Team ID：`QY29J9ZMPU`；`CODE_SIGN_STYLE: Automatic`。
- **双端适配**：除特别声明仅 iPhone 的 App 外，均设置 `TARGETED_DEVICE_FAMILY: "1,2"`（iPhone + iPad），确保 iPad 布局优雅不拉伸变形。

## 2. 分层架构与设计真源（强约束）

进入任意 App 开发 UI 与交互前，Codex 必须先读取该项目的：
- `docs/design-mockup.html`（唯一前端像素、色板、SVG 图形、字号、圆角与状态机真源）
- `docs/COMPETITOR_RESEARCH.md`（CN/US 同类竞品标杆方案与避坑红线）
- `docs/DESIGN.md`（数据模型、核心算法、StoreKit 2 与 `project.yml`）
- `docs/NOTICE.md`（开源许可与禁用红线）

每个 App 必须遵循三层解耦：

1. **共享无头引擎 `../EduCoreKit`**（SwiftPM 本地依赖，按需引入具体产品库，如 `EduSRS`、`EduStore`、`EduContent`、`EduPDF`、`EduAudio`）：
   - **严禁包含任何 SwiftUI View、颜色、字体、Logo 或文案模板**，以规避 Apple 4.3 换皮风险。
2. **专属核心层 `Packages/<AppName>Core`**（纯 Swift Package）：
   - 存放领域模型、核心算法（如笔画 DTW、方程式矩阵配平、YIN 音高检测、RSVP 分词、地理命中）、数据解析、Repository 协议与纯函数计算。
   - **必须能在 macOS 上直接 `swift test` 秒级跑通**，核心算法覆盖率 ≥ 85%。
3. **App 表现层 `<AppName>/Sources/`**：
   - SwiftUI 视图、专属视觉 DesignTokens、薄 `@Observable` Store、系统硬件适配（PencilKit、AVAudioEngine、MapKit、Speech、RealityKit、CloudKit）。

## 3. 测试与验收标准

Codex 每完成一个里程碑，必须实际执行并验证通过以下命令（不可跳过）：

```bash
xcodegen generate
cd Packages/<AppName>Core && swift test
xcodebuild -project <AppName>.xcodeproj -scheme <AppName> \
  -destination 'platform=iOS Simulator,name=iPhone 16' build
```

> 若本地可用模拟器型号不同（如 `iPhone 17`），先运行 `xcrun simctl list devices available` 自动选择可用的最新 iPhone 模拟器。

## 4. App Store 审核与合规红线

- **4.2 最低功能**：100% 原生 SwiftUI / UIKit / Metal / MapKit / AVFoundation，严禁 WebView 壳。
- **4.3 Spam 防护**：严格实现各自 `docs/DESIGN.md` 定义的独立视觉系统、图标语言、导航结构与核心循环。
- **3.1.1 内购**：数字解锁全部走 StoreKit 2；每个 App 必须包含可工作的本地 `.storekit` 配置文件，并在 `project.yml` 的 Scheme 中挂接，支持「恢复购买」与离线缓存权益状态。
- **5.1.1 隐私与权限**：无强制注册/登录；权限（相机、麦克风、语音识别）仅在用户主动触发对应功能时请求；所有 App 必须提供 `PrivacyInfo.xcprivacy`，不勾选跨应用追踪（ATT 不使用）。
- **2.5.2 可执行代码**：内容包只允许只读 JSON / SQLite / SVG / USDZ / 音频，禁止热更新脚本或动态下发可执行代码。
- **开源许可**：严禁引入或翻译任何 GPL / AGPL / CC-BY-NC 源码；MIT / OFL / Arphic / LGPL / CC-BY-SA 的署名声明必须展示在「设置 → 开源许可」页，文本来自各项目 `docs/NOTICE.md`。

## 5. 范围纪律

- 严格遵守各项目 `docs/DESIGN.md` 中的 **「v1 范围」** 与 **「明确不做」**。
- 不得擅自添加账号系统、云后端、社区广场、广告 SDK 或未经设计的 AI 对话页。
- 优先使用 Apple 系统框架（`StoreKit`, `PDFKit`, `PencilKit`, `AVFoundation`, `Speech`, `MapKit`, `NaturalLanguage`, `Vision`, `RealityKit`, `CloudKit`），减少第三方依赖。
