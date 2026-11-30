# AGENTS.md — 耳界 (Earscape)

> 定位：以「模拟硬件合成器控制台美学 + 实时合成钢琴听辨 + YIN 麦克风视唱音准表 + 矢量五线谱快读识谱（含 Core MIDI）」为核心的原生 iOS 视唱练耳与识谱训练器。
> 请同时遵守父级通用规范 [`../AGENTS.md`](../AGENTS.md)，详细规格见 [`docs/DESIGN.md`](./docs/DESIGN.md)，竞品与行业标杆方案见 [`docs/COMPETITOR_RESEARCH.md`](./docs/COMPETITOR_RESEARCH.md)，高保真视觉规范与交互原型见 [`docs/design-mockup.html`](./docs/design-mockup.html)，开源与音频合规声明见 [`docs/NOTICE.md`](./docs/NOTICE.md)。

## 1. 工程基线

- **App 名称**：耳界（中文）/ Earscape（英文）
- **Bundle ID**：`com.hanwang.earscape`
- **Team ID**：`QY29J9ZMPU`
- **最低系统**：iOS 17.0+（`TARGETED_DEVICE_FAMILY: "1,2"`，iPhone + iPad 双端适配）
- **语言与并发**：Swift 6.0，`SWIFT_STRICT_CONCURRENCY: complete`
- **工程生成**：XcodeGen（`project.yml` 为唯一事实来源，禁止手工修改 `.xcodeproj`）
- **核心纯逻辑包**：`Packages/EarscapeCore`（`.macOS(.v14), .iOS(.v17)`，支持 macOS 秒级 `swift test`）
- **共享引擎依赖**：`../EduCoreKit`（仅引入 `EduStore`、`EduContent`、`EduAudio`；禁止引入 `EduSRS`、`EduPDF`、`EduGeo`）
- **App Store 主分类**：Music（副分类：Education，分散品类防 4.3）

## 2. 架构、视觉与音频红线

1. **三层解耦**：
   - `Packages/EarscapeCore`：十二平均律乐理引擎（音高/音程/三和弦/七和弦/音阶与教会调式生成器）、视唱音高平滑滤波器（中值滤波 + 滞回锁定 + 音准达标判定器）、五线谱排版几何计算器（高音/低音/大谱表音符纵坐标、临时升降号布局与上下加线计算）、听辨/视唱/识谱出题与评估状态机、Core MIDI Note-On/Off 字节解析器、每日 3 组免费额度 `QuotaGate` 与训练档案存储。严禁 `import SwiftUI` / `UIKit` / `CoreMIDI`。
   - `Earscape/Sources/`：模拟硬件合成器 4-Tab 控制台 UI（听辨 / 视唱 / 识谱 / 档案）、`AVAudioEngine` + `EduAudio.SynthToneGenerator` 实时多谐波合成钢琴与轻混响链路、`AVAudioEngine` 麦克风输入 Tap 桥接 `EduAudio.YINPitchDetector`、`CoreMIDI` 外接电钢适配器、StoreKit 2 订阅与买断 Paywall。
2. **音频零版权风险铁律**：
   - **严禁打包任何第三方受版权保护的钢琴/乐器采样 SoundFont / WAV / SF2**。所有音程、和弦、音阶与参考基准音一律通过 `AVAudioEngine` + `EduAudio.SynthToneGenerator` 实时合成（基频 + 2~6 次衰减谐波 + ADSR 包络 + `AVAudioUnitReverb` 轻混响），总包体极轻且 100% 无版权隐患。
3. **视觉签名（防 4.3）**：
   - 模拟硬件合成器与精密音频仪表面板美学：暖胡桃木深底 `#1A1613`、面板炭黑 `#26211D`、琥珀 LED 电平表与指针 `#F5A623`、精准音准薄荷绿 `#34D399`、琴键象牙白 `#F4EFE6`、等宽频率与音分读数（如 `440.0 Hz · +2¢`）。实现 UI 时严格对齐 [`docs/design-mockup.html`](./docs/design-mockup.html) 的五屏设计稿与底部 Design System Spec Sheet。
4. **权限红线**：
   - 麦克风权限（`NSMicrophoneUsageDescription`）**仅在用户进入「视唱」Tab 并首次点击「开始视唱监听」时触发申请**；拒绝权限时仅影响视唱麦克风实时判音，听辨、识谱与虚拟琴键全部正常可用。

## 3. 范围纪律（v1 边界）

- **v1 必做**：
  - 音程听辨（纯一度至纯八度 13 种，上行/下行/和声）；
  - 和弦听辨（大/小/增/减三和弦 + 属七/大七/小七和弦）；
  - 音阶听辨（自然大调/自然小调/大调五声/小调五声/多利亚/混合利底亚等教会调式）；
  - 视唱模唱与实时 YIN 音高检测（含中值抗噪滤波、音分偏移表盘、持续达标计时锁定）；
  - 自研 SwiftUI 矢量五线谱渲染器（高音谱号、低音谱号、大谱表、升降号、上下加线）+ 虚拟触控钢琴键盘 + Core MIDI 外接键盘输入；
  - 连击、乐手段位、每日 5 分钟打卡与练习档案统计；
  - 每日 3 组免费额度 + StoreKit 2 订阅（¥25/月、¥128/年）+ 可选买断（¥298）。
- **明确不做（禁止擅自添加）**：
  - 不做视频乐理课或教学直播；
  - 不做受版权保护的流行/古典曲谱库或 MusicXML 曲库商店；
  - 不做多轨 DAW 编曲录音棚、不做社区广场或广告 SDK。

## 4. 验证命令

每完成一个里程碑，必须执行并通过：

```bash
xcodegen generate
cd Packages/EarscapeCore && swift test
xcodebuild -project Earscape.xcodeproj -scheme Earscape \
  -destination 'platform=iOS Simulator,name=iPhone 16' build
```

> 若模拟器名称不一致，先运行 `xcrun simctl list devices available` 选择本地可用最新 iPhone 模拟器。

## 5. Codex 里程碑执行顺序

1. **M0 工程骨架**：完成 `project.yml`、`Packages/EarscapeCore`、`Earscape.storekit`、`PrivacyInfo.xcprivacy`，构建零报错。
2. **M1 乐理引擎与五线谱几何计算**：实现音程/和弦/音阶生成模型、`StaffLayoutEngine`（高音/低音/大谱表音位、加线与升降号计算）与单测。
3. **M2 视唱滤波判定、MIDI 解析与练习状态机**：实现 `PitchStabilityFilter`（YIN 输出中值滤波 + 音分容差持续锁定）、`MIDIEventParser`、三模式出题引擎、每日 3 组 `EarscapeQuotaPolicy`，纯逻辑覆盖率 ≥ 85%。
4. **M3 实时合成音引擎与 4-Tab 合成器 UI**：实现 `EarscapeAudioEngine`（多谐波合成钢琴 + 麦克风 YIN Tap）、`CoreMIDIInputAdapter`、矢量五线谱视图、音准 LED 指针表盘、虚拟钢琴键盘与 4-Tab 页面。
5. **M4 StoreKit 2 订阅/买断与合规收尾**：接入月/年订阅 + ¥298 买断 Paywall、每日 5 分钟打卡档案、设置页开源许可（`NOTICE.md`）与审核全项检查。
