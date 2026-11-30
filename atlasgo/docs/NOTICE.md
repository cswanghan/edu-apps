# 开源许可与地图数据合规声明 — 图行 (AtlasGo)

> 本文件所列第三方数据源、开源参考与合规声明须完整展示于应用内「设置 → 开源许可与地图声明」页面。

---

## 1. 公开领域地图矢量数据 — Natural Earth

- **项目名称**：Natural Earth（1:50m Cultural Vectors 国家轮廓与 1:10m Populated Places 城市点位）
- **项目主页**：https://www.naturalearthdata.com/
- **许可证**：Public Domain（公有领域，无使用与商用限制）
- **使用说明**：世界目录使用 195 个国家条目，首都练习提供 191 个对应城市点位。34 个省级行政区练习使用城市点位，不含省级边界。自然地球行政界线简化多边形仅在符合地区条件的海外世界或大洲地图显示。
- **来源核验**：[Natural Earth 城市点位](https://www.naturalearthdata.com/downloads/10m-cultural-vectors/10m-populated-places/)、[联合国会员国](https://www.un.org/en/about-us/member-states)、[联合国观察员国](https://www.un.org/en/about-us/non-member-states)、[中国省级行政区](https://english.www.gov.cn/archive/china_abc/2014/08/27/content_281474983873401.htm)、[哈萨克斯坦首都更名法令](https://www.gov.kz/org/mfa-pretoria/press/news/details/429981?lang=ru)。

---

## 2. 地理事实题库结构参考 — Ultimate Geography

- **项目名称**：`anki-geo/ultimate-geography`
- **项目主页**：https://github.com/anki-geo/ultimate-geography
- **许可证**：CC0 1.0 Universal / Public Domain（核心文本地理事实数据表）
- **合规裁剪说明**：本项目参考其 CC0 文本字段结构（ISO 国家代码、国名、首都、大洲归属）。国旗由系统通过 Unicode 区域指示符呈现。

---

## 3. 交互概念参考（未复制代码）

- **`the-abe-train/globle`**：仅在产品调研阶段参考了「答错后给出空间方位与距离渐进提示」的交互设计理念，未复制其任何源代码、美术或文本资产。

---

## 4. 中国大陆地区地图服务声明

- 中国大陆地区、「中国 34 省级行政区」模式以及地区信息缺失时使用 Apple iOS 原生 **MapKit**。练习界面叠加城市点位与答题连线。

---

## 5. 共享无头引擎

- **`EduCoreKit`**（内部自研共享无头 Swift Package）：本应用仅链接 `EduSRS`（FSRS-6 数学公式参考 `open-spaced-repetition/ts-fsrs` MIT 论文与公式自行 Swift 实现）、`EduStore`、`EduContent`、`EduGeo` 四个无头模块。

---

## 6. 禁止引入清单（开发自检）

- 严禁引入 `historical-basemaps`（GPL）或其他任何 GPL / AGPL / CC-BY-NC 地理数据包或代码。
- 严禁引入任何未经授权的商业地图瓦片抓取源或受版权保护的地理摄影图库。
