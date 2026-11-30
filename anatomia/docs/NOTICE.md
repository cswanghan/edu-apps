# 开源许可、医学术语标准与资产署名说明 (NOTICE)

> 本文件全文将展示于「解剖 (Anatomia)」App 内的 **设置 → 开源许可与医学署名** 页面。

---

## 1. 医疗教育免责声明

**解剖 (Anatomia)** 是一款面向医学学习与解剖学教学的离线参考工具，所含图谱、结构标注与临床要点仅用于医学教育与备考复习参考，**不构成任何形式的医疗建议、临床诊断或治疗依据**。如有健康疑问或临床决策需求，请咨询具备执业资格的医疗专业人员。

---

## 2. 医学术语标准基准

本应用所收录的 8 大系统 400 项解剖结构中、英、拉丁三语名称及编码，参照以下国际与国家权威解剖学术语标准进行校对：

- **Terminologia Anatomica (TA98 / TA2)** — Federative International Programme for Anatomical Terminology (FIPAT), International Federation of Associations of Anatomists (IFAA).
- **《人体解剖学名词》** — 全国科学技术名词审定委员会审定公布。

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

## 4. 3D 解剖模型资产许可说明（CC-BY-SA 合规条款）

本应用 v1.0 核心 2D 分层矢量图谱数据为原创制作。对于可选加载的局部 3D USDZ 解剖模型（颅骨、心脏、脊柱、手骨等），如源自下列开源解剖模型项目，本应用严格遵守相应的 **Creative Commons Attribution-ShareAlike (CC-BY-SA)** 协议：

### 4.1 BodyParts3D / Anatomography
- **来源**：Database Center for Life Science (DBCLS), University of Tokyo — *BodyParts3D* (`Kevin-Mattheus-Moerman/BodyParts3D` 网格整理仓库)
- **许可证**：[CC-BY-SA 2.1 Japan](https://creativecommons.org/licenses/by-sa/2.1/jp/deed.en)
- **合规履行**：
  - 保留原作者 DBCLS 完整署名；
  - 凡基于 BodyParts3D 进行减面、坐标系对齐与 USDZ 格式转换的衍生 3D 模型资产，继续以 **CC-BY-SA 2.1 JP** 许可免费向公众开放下载（下载页地址配置于 App 设置页「衍生 3D 模型开放下载」入口）；
  - 本应用独立编写的 Swift 应用程序源码与 UI 设计属于独立聚合作品，不受数据资产 CC-BY-SA 条款传染。

### 4.2 Z-Anatomy（备选模型与命名结构参考）
- **来源**：`Z-Anatomy/Models-of-human-anatomy` (Z-Anatomy open-source 3D atlas project)
- **许可证**：[CC-BY-SA 4.0 International](https://creativecommons.org/licenses/by-sa/4.0/)
- **合规履行**：若使用或改编 Z-Anatomy 的 3D 网格资产，均在对应模型信息卡及设置页标明原作者署名，并将改编后的衍生网格以 CC-BY-SA 4.0 同类许可共享。

---

## 5. 合规红线声明

本工程严禁引入任何 GPL / AGPL / CC-BY-NC 协议的源代码或受限版权医学影像（如受版权保护的纸质解剖图谱扫描件）。
