# AGENTS.md — EduCoreKit（共享无头引擎）

> 目标：为 10 款原生 iOS 教育应用提供可复用的**无头（Headless）纯逻辑 Swift Package**，将共享代码占比控制在 40% 以内，且绝不包含任何 UI 视图、色彩或品牌文案。
> 详细设计见 [`docs/DESIGN.md`](./docs/DESIGN.md)。

## 工程约束

- **包名**：`EduCoreKit`（Swift Package Manager，swift-tools-version: 6.0）
- **平台**：`.iOS(.v17)`, `.macOS(.v14)`（确保所有纯逻辑模块可在 macOS 下直接 `swift test` 秒级运行）
- **并发**：Swift 6 严格并发（所有跨边界模型实现 `Sendable`）
- **零 UI 铁律**：严禁 `import SwiftUI` 或 `import UIKit`（仅 `EduPDF` 允许条件编译 `#if canImport(UIKit)` / `CoreGraphics` 用于 PDF 渲染上下文）。
- **依赖策略**：尽量零外部依赖；SQLite 相关使用标准 `SQLite3` C 库封装或明确声明的 `GRDB.swift`（MIT）。

## 导出库清单（按需引入）

| Library Product | 使用方 App | 核心职责 |
|---|---|---|
| `EduSRS` | 墨字、卡序、诗芽、图行、解剖 | FSRS-6 算法实现、卡片调度、错题权重、热力图统计 |
| `EduStore` | 全部 10 款 | StoreKit 2 购买/订阅/恢复状态机、权益缓存、离线兜底 |
| `EduContent` | 全部 10 款 | 离线内容包 Manifest 校验、版本迁移、只读 JSON/SQLite Loader |
| `EduAudio` | 耳界、音标、诗芽、墨字 | 无头音频基础：YIN 音高检测纯算法、AVAudioSession 协调器、基础合成音生成器 |
| `EduPDF` | 墨字、诗芽 | CoreGraphics PDF 页面排版引擎（A4 网格/卡片/家长周报基础原语） |
| `EduGeo` | 图行、时序 | GeoJSON / TopoJSON 解析、多边形 Ray-Casting 命中检测、投影变换与边界框 R-Tree/网格加速 |

## 常用验证命令

```bash
swift test
swift build -c release
```

## Codex 开发里程碑

1. **M0 骨架**：创建 `Package.swift`（6 个 library targets + 对应 test targets），确保 `swift build` 与 `swift test` 空跑通过。
2. **M1 `EduSRS`**：完整实现 FSRS-6 参数集、难度/稳定性/可提取性计算、`review(card:rating:now:)`、排程预览、连续打卡与热力图聚合；单测对照 `open-spaced-repetition/ts-fsrs` 官方标准测试向量，误差 `< 1e-4`。
3. **M2 `EduStore`**：实现 `EntitlementManager`（`@Observable` / `Sendable` 快照）、商品加载、购买、交易监听 `Transaction.updates`、恢复购买、免费额度校验器 `QuotaGate`、模拟测试钩子 `StoreBackendProtocol`。
4. **M3 `EduContent`**：实现内容包 Manifest（版本、SHA-256 校验、schemaVersion）、流式 JSON/SQLite 只读加载器、用户进度快照存储（JSON/SQLite 原子写入）。
5. **M4 `EduAudio` + `EduPDF` + `EduGeo`**：
   - `EduAudio`：纯 Swift YIN 音高检测算法（输入 `[Float]` PCM，输出 `PitchResult(hz, midiNote, centsOffset, confidence)`），用合成正弦波（A4=440Hz, C4=261.63Hz, E3=164.81Hz）验证单测精度 `±2 cents` 以内；
   - `EduPDF`：A4 300DPI/72pt 坐标系分页器、网格原语、页眉页脚绘制器；
   - `EduGeo`：Mercator / Equirectangular 投影、多边形/MultiPolygon 解析与快速点选命中（带 BoundingBox 预过滤），用单元测试验证凹多边形、含洞多边形与跨 180° 经线边缘用例。

## 禁止事项

- 禁止编写通用 PaywallView、通用 OnboardingView、通用 SettingView。
- 禁止复制任何 GPL/AGPL 代码（例如 AnkiDroid、historical-basemaps）。
- 禁止引入网络分析 SDK 或追踪 ID。
