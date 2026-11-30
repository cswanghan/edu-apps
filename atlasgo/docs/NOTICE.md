# 开源许可与地图数据合规声明 — 图行 (AtlasGo)

> 本文件所列第三方数据源、开源参考与合规声明须完整展示于应用内「设置 → 开源许可与地图声明」页面。

---

## 1. 公开领域地图矢量数据 — Natural Earth

- **项目名称**：Natural Earth（1:50m / 1:110m Cultural Vectors）
- **项目主页**：https://www.naturalearthdata.com/
- **许可证**：Public Domain（公有领域，无使用与商用限制）
- **使用说明**：仅用于海外地区（非中国大陆）世界/大洲模式的离线矢量底图简化多边形与 `EduGeo` 离线几何命中计算；不用于中国大陆地区界面底图展示。

---

## 2. 地理事实题库结构参考 — Ultimate Geography

- **项目名称**：`anki-geo/ultimate-geography`
- **项目主页**：https://github.com/anki-geo/ultimate-geography
- **许可证**：CC0 1.0 Universal / Public Domain（核心文本地理事实数据表）
- **合规裁剪说明**：本项目仅参考其 CC0 文本题库字段结构（ISO 国家代码、主权国名、首都、大洲归属），**已严格排除**原仓库中任何带有 CC-BY-SA 或第三方版权约束的图片/摄影配图文件；所有中文地名依据标准中文规范独立校订，国旗采用独立矢量/标准 Unicode 资源。

---

## 3. 交互概念参考（未复制代码）

- **`the-abe-train/globle`**：仅在产品调研阶段参考了「答错后给出空间方位与距离渐进提示」的交互设计理念，未复制其任何源代码、美术或文本资产。

---

## 4. 中国大陆地区地图服务声明

- 在中国大陆地区及「中国 34 省级行政区」专题模式下，本应用严格采用 Apple iOS 系统原生 **MapKit** 框架提供的合规底图服务，未在应用内自绘或分发未经审图号的中国国界矢量地图。

---

## 5. 共享无头引擎

- **`EduCoreKit`**（内部自研共享无头 Swift Package）：本应用仅链接 `EduSRS`（FSRS-6 数学公式参考 `open-spaced-repetition/ts-fsrs` MIT 论文与公式自行 Swift 实现）、`EduStore`、`EduContent`、`EduGeo` 四个无头模块。

---

## 6. 禁止引入清单（开发自检）

- 严禁引入 `historical-basemaps`（GPL）或其他任何 GPL / AGPL / CC-BY-NC 地理数据包或代码。
- 严禁引入任何未经授权的商业地图瓦片抓取源或受版权保护的地理摄影图库。
