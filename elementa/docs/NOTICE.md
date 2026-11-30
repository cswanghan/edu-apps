# 元物质 (Elementa) · 开源许可与合规声明（NOTICE）

> 本文件既是研发期的开源合规审计清单，也是 App 内「设置 → 开源许可」页面的唯一权威展示文案来源。

---

## 一、参考数据来源与合规边界

| 项目 / 来源 | 地址 | 许可证 / 性质 | 本项目使用方式 | 合规义务与限制 |
|---|---|---|---|---|
| **IUPAC Commission on Isotopic Abundances and Atomic Weights (CIAAW) & PubChem / NIST** | `https://ciaaw.org`<br>`https://pubchem.ncbi.nlm.nih.gov` | 客观科学事实数据（Public Domain / 公开科学常量） | 作为 118 元素标准原子量、原子序数、电子排布、电负性、熔沸点与常见氧化态的**权威主校对源**，由 `Scripts/build_elements_data.py` 独立构建 `elements_118.json` | 客观物理化学常量本身不受版权垄断，注明 IUPAC / PubChem / NIST 权威校对来源。 |
| **Periodic-Table-JSON** | `https://github.com/Bowserinator/Periodic-Table-JSON` | **CC-BY-SA-3.0**（数据集整理） / 客观科学事实 | 仅用作 118 元素周期表坐标映射与数值交叉比对参考；**严禁复制其 `summary` 文学性英文简介文本或其他非事实性衍生描述**，所有最终字段以 IUPAC / PubChem 公开事实数据独立二次校对重建 | 保留来源署名与 CC-BY-SA 说明，严格隔离纯事实数值字段，杜绝受 ShareAlike 约束的文学性描述进入闭源安装包。 |
| **Periodum (`cagrimertbakirci/periodum`)** | `https://github.com/cagrimertbakirci/periodum` | **Open Software License 3.0 (OSL-3.0)** | **仅在前期调研中了解周期表信息架构概念；本项目 0 代码、0 数据、0 素材源自该仓库** | **严禁复制任何源码、JSON 数据、图标或 UI 代码！**（见下方红色警示） |


首轮工程的 118 元素数据取自 2026-11-30 的 PubChem 事实字段快照，收录原子序数、符号、英文名称、PubChem 原子量与元素分类。周期表位置独立整理。 [PubChem 周期表](https://pubchem.ncbi.nlm.nih.gov/ptable/) · [IUPAC 周期表](https://iupac.org/what-we-do/periodic-table-of-elements/)

---

## 二、严禁复制与红线警示（DO NOT COPY）

> [!CAUTION]
> **【红色最高警戒 — OSL-3.0 与版权隔离】**
> 1. **严禁从 `cagrimertbakirci/periodum`（OSL-3.0）复制任何一行代码、JSON 文件、元素数据、颜色配置或界面实现！** OSL-3.0 属于强传染性互惠许可且与闭源 App Store 分发存在严重合规冲突。本工程所有 Swift 代码与 `elements_118.json` 必须完全独立编写，并以 IUPAC / PubChem 公开科学常量重新校对生成。
> 2. **严禁直接拷贝 `Bowserinator/Periodic-Table-JSON` 中的 `summary` 段落文本、图片链接或直接将原始 JSON 原封不动打包进 App Bundle**，防止触发 CC-BY-SA-3.0 衍生作品共享义务。
> 3. **严禁爬取或复制任何商业教辅、人教社/沪教版教材原题、AP/IB 历年真题或第三方题库网站题目**。变式测验题必须由 `VariantQuizGenerator` 基于客观化学计量法则与基础反应事实程序化动态生成。
> 4. **严禁引入任何 GPL / AGPL / OSL / CC-BY-NC 第三方 Swift 库或矩阵运算源码**。`Fraction` 与 RREF 高斯-约旦消元引擎全部为本仓库自研纯 Swift 实现。

---

## 三、App 内置「设置 → 开源许可」展示文本

> Codex 须将下方文本原样内置于 `OpenSourceNoticesView`（支持中英文界面展示）。

```text
元物质 (Elementa) 的化学元素基础物理常量与算法实现遵循严谨的科学数据核对与开源合规规范：

1. 元素物理与化学常量数据来源
   - 相对原子质量：参照 IUPAC CIAAW (Commission on Isotopic Abundances and Atomic Weights) 公开标准原子量表校对。
   - 元素电子排布、电负性（Pauling 标度）、电离能与常见氧化态：参照 PubChem (National Library of Medicine, NIH) 与 NIST 公开科学数据库独立核对整理。
   - 周期表字段交叉校对参考：Bowserinator/Periodic-Table-JSON
     (https://github.com/Bowserinator/Periodic-Table-JSON, CC-BY-SA-3.0)。
     本应用仅交叉核对客观物理化学事实常量，未复制其受版权保护的文本描述内容。

2. 化学式解析与矩阵配平引擎
   - 递归下降化学式解析器、精确有理数运算（Fraction）与高斯-约旦消元（RREF）配平引擎、酸碱盐溶解性判定及变式题生成器均为本应用独立自研原生 Swift 实现，未包含任何受 GPL/AGPL/OSL 约束的第三方源码。

3. 数据精度说明
   - 本应用内置的相对原子质量、溶解性表与常见弱酸碱电离常数（25°C）供教学与学习参考使用，高精度科研实验请以最新 IUPAC 与专业化学手册为准。
```

### 1.0 数据版本

- 元素标准原子量取 CIAAW《Abridged Standard Atomic Weights 2024》表列值。没有标准原子量的元素保留 PubChem 原始参考值供查阅，摩尔质量计算不会把该参考值当作标准原子量。 [CIAAW](https://ciaaw.org/abridged-atomic-weights.htm)
- 118 个元素的物态、电子排布及部分物理量取自 PubChem 的公开周期表事实字段。 [PubChem](https://pubchem.ncbi.nlm.nih.gov/rest/pug/periodictable/CSV)
- 室温溶解性矩阵采用基础化学定性规律，并为缺少通用结论的组合保留未知状态。沉淀提示不替代给定浓度、pH 和温度下的平衡计算。 [OpenStax 沉淀反应章节](https://openstax.org/books/chemistry-atoms-first-2e/pages/7-2-classifying-chemical-reactions) · [溶度积表](https://openstax.org/books/chemistry-2e/pages/j-solubility-products)
