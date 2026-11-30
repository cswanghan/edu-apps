# 开源许可、地理底图来源与史学数据合规说明 (NOTICE)

> 本文件全文将展示于「时序 (Chrono)」App 内的 **设置 → 开源许可与史学来源** 页面。

---

## 1. 严禁 GPL 污染绝对声明（CRITICAL）

> **⚠️ 重要合规红线警示**
>
> **`aourednik/historical-basemaps`（GPL-3.0）**：**严禁复制、转换、打包或引用其任何 GeoJSON / TopoJSON 数据文件或处理脚本！**
>
> 本项目仅在早期产品调研阶段参考了“按历史断面展示势力范围”的时代切片概念。本应用内打包的所有陆地海岸线与历史疆域多边形数据，均 **100% 独立重建** 于下述 Public Domain 海岸线底图与本团队原创/CC0 简化历史势力范围矢量，不含任何 GPL-3.0 受传染资产或代码。

---

## 2. 离线地图基础矢量来源（Public Domain）

### 2.1 Natural Earth（Public Domain）
- **数据用途**：本应用离线地图的全球陆地与主要岛屿海岸线底图（110m 比例尺简化矢量）。
- **首批展陈底图**：取自 [Natural Earth Land v5.1.2](https://github.com/nvkelso/natural-earth-vector/blob/v5.1.2/geojson/ne_110m_land.geojson) 的 1:110m 陆地轮廓，已转为应用内只读坐标资源。
- **版权状态**：[Public Domain](https://www.naturalearthdata.com/about/terms-of-use/)（Natural Earth 明确声明其公有领域地图数据可免费用于任何个人、教育或商业作品，无需特殊授权，在此致谢）。
- **历史疆域多边形**：24 个历史年份断面的帝国与文明势力范围多边形，均为本应用基于公认历史地理学术地图轮廓原创绘制的简化矢量轮廓（标注为教育示意图，非精确现代国界测绘数据）。

---

## 3. 史学事实数据与原创文案说明

### 3.1 Wikidata（CC0 1.0 Universal Public Domain Dedication）
- **数据用途**：用于核验 300 个历史事件的客观纪年、地理坐标（经纬度）、人物关系及实体标识符（Wikidata QID）。
- **许可证**：[CC0 1.0 Public Domain](https://creativecommons.org/publicdomain/zero/1.0/)。

### 3.2 Wikipedia（CC-BY-SA 4.0）规避与原创声明
- 为确保史学叙事精炼一致并彻底避免 CC-BY-SA Share-Alike 文本依赖，本应用 v1.0 **不直接复制或镜像任何 Wikipedia 正文段落**；
- 全部 300 个历史事件的「背景 → 转折 → 后果」三段式结构化简评、100 条因果链阐释及 36 道时代测验题，均由本团队依据 Wikidata（CC0）客观事实与公开通史学术共识独立原创撰写。
- 若未来版本在特定专题中直接引用 Wikipedia 原文摘录，必须明确标注原条目链接并遵循 CC-BY-SA 4.0 署名与同类共享条款。

---

## 4. 系统组件与共享引擎

- **`EduCoreKit`（`EduStore` / `EduContent` / `EduGeo`）**：自研原生 Swift 无头引擎，无第三方受限许可依赖。
- **SQLite 3 & FTS5**：使用 Apple iOS/macOS 系统内置 `libsqlite3`（Public Domain，D. Richard Hipp 等贡献者）。
