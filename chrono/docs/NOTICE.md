# 开源许可、地理底图来源与史学数据合规说明 (NOTICE)

> 本文件全文将展示于「时序 (Chrono)」App 内的 **设置 → 开源许可与史学来源** 页面。

---

## 1. 严禁 GPL 污染绝对声明（CRITICAL）

> **⚠️ 重要合规红线警示**
>
> **`aourednik/historical-basemaps`（GPL-3.0）**：**严禁复制、转换、打包或引用其任何 GeoJSON / TopoJSON 数据文件或处理脚本！**
>
> 本项目在产品调研阶段参考过按历史断面展示势力范围的概念。当前展陈地图使用下述 Natural Earth 公有领域海岸线及历史事件地点。

---

## 2. 离线地图基础矢量来源（Public Domain）

### 2.1 Natural Earth（Public Domain）
- **数据用途**：本应用离线地图的全球陆地与主要岛屿海岸线底图（110m 比例尺简化矢量）。
- **首批展陈底图**：取自 [Natural Earth Land v5.1.2](https://github.com/nvkelso/natural-earth-vector/blob/v5.1.2/geojson/ne_110m_land.geojson) 的 1:110m 陆地轮廓，已转为应用内只读坐标资源。
- **版权状态**：[Public Domain](https://www.naturalearthdata.com/about/terms-of-use/)（Natural Earth 明确声明其公有领域地图数据可免费用于任何个人、教育或商业作品，无需特殊授权，在此致谢）。

---

## 3. 史学事实数据与原创文案说明

### 3.1 Wikidata（CC0 1.0 Universal Public Domain Dedication）
- **数据用途**：用于核验当前 11 个展陈事件的客观纪年、地点及实体标识符（Wikidata QID）。事件详情附 Wikidata 条目链接。
- **许可证**：[CC0 1.0 Public Domain](https://creativecommons.org/publicdomain/zero/1.0/)。

### 3.2 史料与原创说明
- 「背景 → 转折 → 后果」三段式简评和两条因果链接阐释为原创文字。三道大航海时代测验使用展陈事件和因果链接。因果关系依据[联合国教科文组织《托尔德西利亚斯条约》档案](https://www.unesco.org/en/memory-world/treaty-tordesillas)及[世界遗产提名档案资料](https://whc.unesco.org/uploads/nominations/1466.pdf)。阿波罗 11 号展陈参考 [NASA 任务记录](https://www.nasa.gov/mission/apollo-11/)。
- 若未来版本在特定专题中直接引用 Wikipedia 原文摘录，必须明确标注原条目链接并遵循 CC-BY-SA 4.0 署名与同类共享条款。

---

## 4. 系统组件与共享引擎

- **`EduCoreKit`（`EduStore` / `EduContent` / `EduGeo`）**：自研原生 Swift 无头引擎，无第三方受限许可依赖。
- **SQLite 3 & FTS5**：使用 Apple iOS/macOS 系统内置 `libsqlite3`（Public Domain，D. Richard Hipp 等贡献者）。
