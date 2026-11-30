# EduApps · 10 款原生 iOS 教育应用产品线

> 来源选品报告：[`index.html`](file:///Users/hanwang/Documents/deepseek-harness/default-workspace/report/index.html)（2026-11-30）
> 开发模式：单人 + Codex / AI 代理 · 原生 SwiftUI + Swift 6 + XcodeGen · 零后端优先（10 款中 9 款零后端）

本仓库包含 10 款独立 iOS 教育应用与共享无头引擎 `EduCoreKit`。每个 App 有独立的 XcodeGen 工程、SwiftPM Core、技术设计文档（`docs/DESIGN.md`）、同类竞品调研与行业方案（`docs/COMPETITOR_RESEARCH.md`）、5 屏 iPhone 16 Pro 高保真交互设计稿（`docs/design-mockup.html`）和许可说明（`docs/NOTICE.md`）。开发顺序、依赖与验收标准见 [执行与开发计划](./docs/DEVELOPMENT_PLAN.md)。

- **10 款 App 统一高保真视觉画廊（可直接浏览器打开横向对比 4.3 差异化并预览全 50 屏）**：[`design-gallery.html`](./design-gallery.html)

## 本地启动

安装带 iOS 模拟器的 Xcode、XcodeGen 2.42+ 和 Python 3。在仓库根目录运行以下命令，生成工程、编译共享与专属核心包，并构建 App。

```bash
./scripts/verify.sh
./scripts/verify.sh inkhanzi elementa
open inkhanzi/InkHanzi.xcodeproj
```

每个 App 的 Debug Scheme 已挂接自己的本地 StoreKit 商品。在专用测试模拟器上运行 `SIMULATOR_UDID=<UDID> ./scripts/verify.sh --storekit`，可验证商品加载和买断权益。测试会重置该模拟器上对应 App 的本地 StoreKit 测试交易。

---

## 一、产品矩阵与开发波次

| # | 目录 | 中文名 / 英文名 | 定位 | 层级 | 波次 | 预计工期 | 定价锚点 | App Store 主分类（防 4.3） | 视觉签名（严禁雷同） |
|---|---|---|---|---|---|---|---|---|---|
| 00 | [`EduCoreKit/`](./EduCoreKit/) | 共享引擎 | 无头底层 SwiftPM（SRS/IAP/内容/PDF） | Core | W1–W2 | 1 周 | — | — | 无 UI（仅协议与纯逻辑） |
| 01 | [`inkhanzi/`](./inkhanzi/) | 墨字 · InkHanzi | 汉字笔顺与练字 | T1 | Wave 1 | 3 周 | ¥38 / $9.99 买断 | Education | 宣纸米白、松烟墨黑、朱砂印红；字帖即界面 |
| 02 | [`elementa/`](./elementa/) | 元物质 · Elementa | 化学方程式与元素 | T1 | Wave 1 | 3 周 | ¥28 / $6.99 买断 | Reference | 实验室蓝图深蓝、氰蓝网格、等宽数值 |
| 03 | [`phonix/`](./phonix/) | 音标 · Phonix | 英语音标与发音 | T2 | Wave 2 | 2 周 | ¥28 / $6.99 买断 | Education | 浅暖白画布、珊瑚红舌位图解、声波胶囊 |
| 04 | [`atlasgo/`](./atlasgo/) | 图行 · AtlasGo | 地理地图问答 | T2 | Wave 2 | 4 周 | ¥38 / $9.99 买断 | Games (Trivia) / Education | 复古地图集米色、等高线暗绿、黄铜标注 |
| 05 | [`earscape/`](./earscape/) | 耳界 · Earscape | 视唱练耳与识谱 | T1 | Wave 2 | 4 周 | ¥25/月 或 ¥128/年 | Music | 模拟合成器暖胡桃木、琥珀电平表、实时波形 |
| 06 | [`cardseq/`](./cardseq/) | 卡序 · CardSeq | FSRS 记忆卡 | T1 | Wave 3 | 5 周 | ¥68/年 或 ¥198 买断 | Productivity | 瑞士国际主义网格、纯白索引卡、黑白单色+极简红线 |
| 07 | [`poemsprout/`](./poemsprout/) | 诗芽 · PoemSprout | 小学古诗词背诵 | T2 | Wave 3 | 3 周 | ¥18/月 或 ¥98/年 | Books / Education | 宋画青绿、大留白、竖排笺纸、印章打卡 |
| 08 | [`anatomia/`](./anatomia/) | 解剖 · Anatomia | 人体解剖图谱 | T3 | Wave 4 | 6 周 | ¥98 / $14.99 买断 | Medical / Reference | 临床深石墨底、冷灰切片层、高亮荧光解剖标签 |
| 09 | [`zipp/`](./zipp/) | 疾读 · Zipp | 速读训练 | T3 | Wave 4 | 2 周 | ¥12/月 或 ¥68/年 | Books / Productivity | 高对比黑白极简、超大焦点字、红点 ORP 锚线 |
| 10 | [`chrono/`](./chrono/) | 时序 · Chrono | 历史时间线 | T3 | Wave 4 | 6 周 | ¥15/月 或 ¥128 买断 | Reference / Education | 博物馆深棕羊皮纸、典雅衬线体、纵横联动轴 |

---

## 二、共享边界与 4.3 Spam 规避铁律

1. **共享代码占比严格控制在 40% 以下**：`EduCoreKit` **绝不导出任何 SwiftUI 视图、色彩、字体或文案模板**（Paywall 仅提供 StoreKit 2 状态机与购买引擎，UI 必须由各 App 按自身视觉语言独立编写）。
2. **导航骨架差异化**：禁止 10 款 App 使用千篇一律的 4-Tab 底部栏：
   - 墨字：底部 3-Tab（今日练字 / 查字帖 / 进度）+ 字帖全屏画布
   - 元物质：双焦点工具台（周期表 + 方程式工作台顶部分段切换 + 底部测验入口）
   - 音标：音标矩阵主页 + 沉浸式跟读练习流（无传统底栏）
   - 图行：全屏地图首页 + 底部模式抽屉（地图即主界面）
   - 耳界：练习台 / 视唱调音台 / 识谱 / 档案（4-Tab 合成器面板）
   - 卡序：侧边栏/列表式牌组索引 + 全屏卡片复习流（类原生备忘录/索引箱）
   - 诗芽：今日一诗笺纸主页 + 诗库 + 飞花令 + 家长周报
   - 解剖：全屏切片/3D 视口 + 悬浮层级控制器 + 结构详情抽屉
   - 疾读：极简书架 + 全屏无干扰 RSVP 播放台
   - 时序：全屏「地图 + 时间轴」双联画布 + 时代抽屉
3. **错峰提交与独立品牌叙事**：每 2–4 周最多提交 1 个新 App；元数据、副标题、App Icon、截图叙事完全独立，严禁出现「系列」「全家桶」「合集」字样。
4. **开源许可绝对红线**：严禁复制任何 GPL / AGPL / CC-BY-NC 代码或数据进入闭源工程（AnkiDroid、LetoReader、historical-basemaps、hello-algo、kana-dojo、qwerty-learner 等仅作交互概念参考）。所有合规署名见各 App 目录下的 `docs/NOTICE.md`。

---

## 三、如何用 Codex 开发

### 推荐执行顺序（前 90 天先跑通引擎 + 2 款 MVP）

1. **第 1 步：构建共享引擎 `EduCoreKit`**
   ```bash
   cd /Users/hanwang/Documents/workspaces/edu-apps/EduCoreKit
   # 启动 Codex，指令：
   # "阅读 AGENTS.md 和 docs/DESIGN.md，按 M0 -> M4 里程碑实现 EduCoreKit 并确保 swift test 全部通过。"
   ```
2. **第 2 步：Wave 1 先发墨字与元物质**
   ```bash
   cd /Users/hanwang/Documents/workspaces/edu-apps/inkhanzi
   # 启动 Codex，指令：
   # "阅读 AGENTS.md、docs/DESIGN.md 和 docs/NOTICE.md，从 M0 开始按里程碑推进，每完成一个里程碑跑通测试并汇报。"
   ```
   元物质同理：`cd /Users/hanwang/Documents/workspaces/edu-apps/elementa`。
3. **第 3 步：按波次复盘后推进 Wave 2 → Wave 3 → Wave 4**
   - Wave 1 过审并验证 D7 与付费转化后，再依次启动 Wave 2（`phonix`、`atlasgo`、`earscape`）、Wave 3（`cardseq`、`poemsprout`）、Wave 4（`anatomia`、`zipp`、`chrono`）。

---

## 四、通用技术栈约定

- **最低系统**：iOS 17.0+（SwiftUI + `@Observable` + Swift 6 严格并发）
- **工程生成**：XcodeGen（`project.yml` 为唯一事实来源，严禁手改 `.xcodeproj`）
- **架构原则**：核心算法 / Parser / 数据层全部下沉至纯 Swift Package（`Packages/<App>Core`），在 macOS 上秒级运行 `swift test`；App Target 仅保留 SwiftUI 视图与系统框架桥接
- **Bundle ID 规范**：`com.hanwang.<slug>`
- **Team ID**：`QY29J9ZMPU`（与工作区现有已上架项目一致，可在 `project.yml` 覆盖）
- **本地化**：默认支持简体中文（`zh-Hans`）与英文（`en`），按双区（CN / US）定位区分文案重点
