# 开源许可、地理底图来源与史学数据合规说明 (NOTICE)

> 本文件全文将展示于「时序 (Chrono)」App 内的 **设置 → 开源许可与史学来源** 页面。

---

## 1. 严禁 GPL 污染绝对声明（CRITICAL）

> **⚠️ 重要合规红线警示**
>
> **`aourednik/historical-basemaps`（GPL-3.0）**：**严禁复制、转换、打包或引用其任何 GeoJSON / TopoJSON 数据文件或处理脚本！**
>
> 本项目在产品调研阶段参考过按历史断面展示势力范围的概念。当前展陈地图使用下述 Natural Earth 公有领域海岸线与经 CC0 授权的历史疆域。

---

## 2. 离线地图基础矢量来源（Public Domain）

### 2.1 Natural Earth（Public Domain）
- **数据用途**：本应用离线地图的全球陆地与主要岛屿海岸线底图（110m 比例尺简化矢量）。
- **首批展陈底图**：取自 [Natural Earth Land v5.1.2](https://github.com/nvkelso/natural-earth-vector/blob/v5.1.2/geojson/ne_110m_land.geojson) 的 1:110m 陆地轮廓，已转为应用内只读坐标资源。
- **版权状态**：[Public Domain](https://www.naturalearthdata.com/about/terms-of-use/)（Natural Earth 明确声明其公有领域地图数据可免费用于任何个人、教育或商业作品，无需特殊授权，在此致谢）。

---

### 2.2 OpenHistoricalMap 与 Record Atlas（CC0）

- App 内收录 24 个历史地理断面，来自 [Record Atlas 离线数据说明](https://recordatlas.org/data/?lang=en)中以 CC0 1.0 发布的 `history-ground.json`，底层数据由 [OpenHistoricalMap](https://www.openhistoricalmap.org/) 贡献者绘制。断面使用源数据近似边界，按各断面的适用年份显示。
- 本仓库记录所选历史政权及代表年、原数据 SHA-256 和逐点轮廓，保留可追溯关系。

---

## 3. 史学事实数据与原创文案说明

### 3.1 Wikidata（CC0 1.0 Universal Public Domain Dedication）
- **数据用途**：使用 Wikidata QID 标识 300 条展陈中的历史事件、文物、人物和地点。展陈纪年以所描述的事件或成果为准，已保留约年标记。事件详情附 Wikidata 条目及机构史料链接。
- **许可证**：[CC0 1.0 Public Domain](https://creativecommons.org/publicdomain/zero/1.0/)。

### 3.2 史料与原创说明
- 12 个时代的 300 条双语展陈、100 条关联与 36 道测验均使用原创表述。史料包括大都会艺术博物馆时间线、联合国教科文组织遗产档案、国家档案馆、图书馆馆藏和政府公开史料。各展陈和关联附对应的来源，测验反馈可打开相关史料。
- 地图的历史地点坐标用于学习定位。宽地域事件采用代表性地点，历史疆域由独立半透明图层显示。

---

## 4. 系统组件与共享引擎

- **`EduCoreKit`（`EduStore` / `EduContent` / `EduGeo`）**：自研原生 Swift 无头引擎，无第三方受限许可依赖。
- **SQLite 3 & FTS5**：使用 Apple iOS/macOS 系统内置 `libsqlite3`（Public Domain，D. Richard Hipp 等贡献者）。
