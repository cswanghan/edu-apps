# AGENTS.md — 音标 (Phonix)

> 定位：以「可视图解口腔剖面 + 最小对立对 + 麦克风跟读 A/B 波形回放 + 自然拼读拆解」为核心的离线原生 iOS 英语国际音标与发音训练应用。
> 请同时遵守父级通用规范 [`../AGENTS.md`](../AGENTS.md)，详细规格见 [`docs/DESIGN.md`](./docs/DESIGN.md)，竞品研究与行业标杆方案见 [`docs/COMPETITOR_RESEARCH.md`](./docs/COMPETITOR_RESEARCH.md)，高保真交互设计稿与设计规范见 [`docs/design-mockup.html`](./docs/design-mockup.html)，开源与素材合规声明见 [`docs/NOTICE.md`](./docs/NOTICE.md)。

## 1. 工程基线

- **App 名称**：音标（中文）/ Phonix（英文）
- **Bundle ID**：`com.hanwang.phonix`
- **Team ID**：`QY29J9ZMPU`
- **最低系统**：iOS 17.0+（`TARGETED_DEVICE_FAMILY: "1,2"`，iPhone + iPad 双端适配）
- **语言与并发**：Swift 6.0，`SWIFT_STRICT_CONCURRENCY: complete`
- **工程生成**：XcodeGen（`project.yml` 为唯一事实来源，禁止手工修改 `.xcodeproj`）
- **核心纯逻辑包**：`Packages/PhonixCore`（`.macOS(.v14), .iOS(.v17)`，支持 macOS 秒级 `swift test`）
- **共享引擎依赖**：`../EduCoreKit`（仅引入 `EduStore`、`EduContent`、`EduAudio`；禁止引入 `EduSRS`、`EduPDF`、`EduGeo`）
- **App Store 主分类**：Education（副分类：Reference）

## 2. 架构与视觉红线

1. **三层解耦**：
   - `Packages/PhonixCore`：48 国际音标元数据模型、DJ/KK（RP/GA）音标体系映射、口腔矢状剖面参数化几何计算（舌位控制点、唇形开合、气流路径、声带振动状态）、最小对立对调度与听音辨音题库生成、PCM/M4A 波形归一化包络提取、掌握度计算与进度持久化仓库。严禁 `import SwiftUI` / `UIKit`。
   - `Phonix/Sources/`：SwiftUI 专属视觉系统、矢状口腔/正面唇形矢量绘图组件、`AVAudioSession` / `AVAudioRecorder` / `AVAudioPlayer` / `AVSpeechSynthesizer` 适配层、StoreKit 2 买断 Paywall。
2. **视觉与导航差异化（防 4.3）**：
   - 严禁使用传统 4-Tab 底部导航栏！主入口必须是 **「48 音标分类矩阵主页 + 顶部口音/体系切换与进度胶囊 + 点击进入沉浸式 6 步跟读卡片流」**。
   - 配色严格锚定：暖象牙画布 `#FBF9F5`、珊瑚红舌位与唇形强调 `#E85D4A`、声带振动靛蓝 `#2B4C7E`、暖炭墨主文字 `#1E1B18`、线稿描边 `#2C2825`。
   - UI 实现与动效细节必须对照 [`docs/design-mockup.html`](./docs/design-mockup.html)（含 5 屏 393×852pt 原型与 Design System Spec Sheet），核心工程取舍对照 [`docs/COMPETITOR_RESEARCH.md`](./docs/COMPETITOR_RESEARCH.md)。
3. **音频版权与权限红线**：
   - 严禁抓取或打包任何牛津/剑桥/朗文/有道等受版权保护词典的发音音频。
   - 音频策略：48 音标 + 核心最小对立对使用自制/真人录制的本地 AAC/M4A（总音频包体 `< 25 MB`），扩展示例词可用 `AVSpeechSynthesizer`（`en-GB` / `en-US`）兜底，禁止在未拿到音频文件前用网络 URL 拉取。
   - 麦克风权限（`NSMicrophoneUsageDescription`）**仅在用户首次点击跟读录音按钮（Step 4）时触发申请**；拒绝权限时优雅降级为「仅听辨与口型跟练」，不阻塞其他 5 步。

## 3. 范围纪律（v1 边界）

- **v1 必做**：48 国际音标（20 元音 + 28 辅音，支持英式 RP/DJ 与美式 GA/KK 切换）、参数化自绘矢状口腔剖面 + 正面唇形动画、60+ 组中国学习者高频最小对立对、低延迟跟读录音与双轨 RMS 波形 A/B 回放对比、每音 3–5 个高频拼读例词（含音节与重音拆解）、听音辨音小测验、掌握度与学习进度、12 个免费音标完整体验 + StoreKit 2 买断（¥28 / $6.99）+ 可选教室大屏展示扩展包。
- **明确不做（禁止擅自添加）**：
  - 不做 AI 自动纠音打分（避免云推理成本与低质误判，坚持用 A/B 波形回放与口型图解让用户自听自查）；
  - 不做背单词系统或长文跟读课程；
  - 不做账号体系、云同步、社交分享广场或广告 SDK。

## 4. 验证命令

每完成一个里程碑，必须执行并通过：

```bash
xcodegen generate
cd Packages/PhonixCore && swift test
xcodebuild -project Phonix.xcodeproj -scheme Phonix \
  -destination 'platform=iOS Simulator,name=iPhone 16' build
```

> 若模拟器名称不一致，先运行 `xcrun simctl list devices available` 选择本地可用最新 iPhone 模拟器。

## 5. Codex 里程碑执行顺序

1. **M0 骨架与工程生成**：搭建 `project.yml`、`Packages/PhonixCore`、`Phonix/Sources` 目录、`Phonix.storekit` 与 `PrivacyInfo.xcprivacy`，通过 `xcodegen generate` 与空测构建。
2. **M1 领域模型与 48 音标数据管线**：完成 48 音标完整 JSON 词库（含 RP/DJ 与 GA/KK 映射、口腔参数、60+ 组最小对立对、拼读例词）与 `PhonixContentRepository` + 校验单测。
3. **M2 口腔剖面几何引擎与波形提取**：实现 `VocalTractGeometry` 贝塞尔控制点生成器、`WaveformEnvelopeExtractor`（RMS 归一化包络）与 `MinimalPairQuizEngine`，确保纯逻辑覆盖率 ≥ 85%。
4. **M3 视觉矩阵主页与沉浸式 6 步跟读流**：实现 48 音标分类矩阵主页、口腔矢状剖面 + 唇形联动动画、`AVAudioRecorder`/`AVAudioPlayer` A/B 对比录音机与拼读拆解/听辨小测。
5. **M4 StoreKit 2、教室大屏扩展与合规打磨**：接入 `EduStore` 买断与 12 免费音标 `QuotaGate`、教室大屏展示模式（AirPlay / iPad 横屏教学视图）、设置页开源声明（读取 `NOTICE.md` 内容）与全量审核自检。
