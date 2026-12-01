# 开源许可、医学术语标准与资产署名说明 (NOTICE)

> 本文件全文将展示于「解剖 (Anatomia)」App 内的 **设置 → 开源许可与医学署名** 页面。

---

## 1. 医疗教育免责声明

**解剖 (Anatomia)** 是一款面向医学学习与解剖学教学的离线参考工具，所含图谱、结构标注与临床要点仅用于医学教育与备考复习参考，**不构成任何形式的医疗建议、临床诊断或治疗依据**。如有健康疑问或临床决策需求，请咨询具备执业资格的医疗专业人员。

---

## 2. 医学术语标准基准

本应用收录 400 个可在图中定位的结构，覆盖八个解剖系统。结构取自 BodyParts3D 的 FMA 记录，TA2 编号与英、拉丁名称来自独立术语条目。

- **Terminologia Anatomica (TA98 / TA2)** — Federative International Programme for Anatomical Terminology (FIPAT), International Federation of Associations of Anatomists (IFAA).
- 中文名称来自可定位到具体 FMA 概念的 [Wikidata CC0 数据](https://www.wikidata.org/wiki/Wikidata:Licensing)及本应用核对的中文解剖术语。保留逐项 FMA 编号和适用的 TA2 编号。
- FIPAT. *Terminologia Anatomica*. 2nd ed. Federative International Programme for Anatomical Terminology, 2019. 仅引用公有领域中的独立术语及编号。未重新发布 CC BY-ND 的原著、成套编排和注释。

胸椎（TA2 1058）和气管（TA2 3213）的编号与术语依 FIPAT 的独立条目校对。胸部三视图为原创二维示意图。 [FIPAT Part II](https://fipat.library.dal.ca/wp-content/uploads/2020/09/FIPAT-TA2-Part-2.pdf) · [FIPAT Part III](https://cdn.dal.ca/content/dam/dalhousie/pdf/library/FIPAT/TA2/FIPAT-TA2-Part-3.pdf)

---

## 3. 第三方代码与交互参考署名

### 3.1 `EduCoreKit`（自研闭源 / MIT 算法参考）
- 本应用间隔重复引擎 `EduSRS` 依据公开 FSRS-6 学术论文及 `open-spaced-repetition/ts-fsrs`（MIT License）数学公式独立用 Swift 实现。

### 3.2 `ashemag/human-atlas`（MIT License）
- **用途**：仅作为解剖分层交互架构与导航工作流参考。
- **许可摘要**：

```text
MIT License

Copyright (c) ashemag/human-atlas contributors

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT.
```

---

## 4. BodyParts3D 派生图谱与局部模型

**BodyParts3D, © The Database Center for Life Science licensed under CC Attribution 4.0 International.**

- [原始 LSDB Archive 数据](https://dbarchive.biosciencedbc.jp/en/bodyparts3d/download.html) · [官方 CC BY 4.0 许可页](https://dbarchive.biosciencedbc.jp/en/bodyparts3d/lic.html) · [2026-11-26 对旧 OBJ 文件头的官方说明](https://dbarchive.biosciencedbc.jp/update_histories/180).
- [CC BY 4.0 正文](https://creativecommons.org/licenses/by/4.0/). 其适用于这里使用的官方归档数据及本应用发布的网格与轮廓派生素材。
- 数据版本 `isa_BP3D_4.0_obj_99.zip`，SHA-256 `ac7d9ab0b3d75b4c75445f0f39e3782f309bbb321d2191f449773107ae504793`。原归档及 IS-A/PART-OF 的 FMA–FJ 对照表可在下载页取得。逐项结构和原始网格组件列在本工程的 `scripts/selected_structures.json`。
- 前、后、右侧的二维轮廓来自同一成年男性参考模型的正交投影。轮廓经过栅格化、矢量化和简化，保留同一原始轴系与可追溯位置。其叠加深度是结构级近似；实际人体存在正常差异。
- 颅骨、心脏、脊柱、右掌骨的局部 3D 文件按官方 PART-OF 聚合，转换轴向、居中、按最大跨度等比例缩放，并打包为 USDZ。颅骨选取原始聚合中的骨性组件，排除眼球、泪腺、晶状体韧带和舌骨。它们用于观察形态，视图中的缩放比例不用于测量。
- 原始研究：[Mitsuhashi 等，BodyParts3D: 3D structure database for anatomical concepts](https://doi.org/10.1093/nar/gkn613).

The 400 atlas entries combine published BodyParts3D geometry with separately referenced anatomical terms. The anterior, posterior, and right-lateral outlines are simplified projections derived from the same adult male reference. The four local USDZ files contain reoriented, recentered, uniformly scaled DBCLS meshes. Individual anatomical variation and spatial measurement are outside this reference's intended use.

---

## 5. 合规红线声明

本工程严禁引入任何 GPL / AGPL / CC-BY-NC 协议的源代码或受限版权医学影像（如受版权保护的纸质解剖图谱扫描件）。
