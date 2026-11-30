# 开源许可、公版书版权核验与合规说明 (NOTICE)

> 本文件全文将展示于「疾读 (Zipp)」App 内的 **设置 → 开源许可与公版书声明** 页面。

---

## 1. 严禁 GPL 污染合规声明

- **`DavideWiest/LetoReader`（GPL-3.0）**：**本应用未复制、未翻译、未链接其任何一行源代码或资源文件**，仅在产品调研阶段了解 RSVP 交互形态。本应用全部 RSVP 调度器、ORP 对齐布局、中英文分词引擎与 EPUB/TXT 导入器均为 100% 原创自研 Swift 代码。

---

## 2. 开源算法参考与许可署名

### 2.1 `jrnxf/fsrx`（MIT License）
- **用途**：参考其 RSVP 标点停顿与词长减速节奏参数研究思路。
- **许可全文**：

```text
MIT License

Copyright (c) jrnxf/fsrx contributors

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

### 2.2 系统框架与 zlib
- 本应用使用 Apple 原生 `NaturalLanguage`、`StoreKit`、`Charts` 框架及系统内置 `zlib`（zlib License，Jean-loup Gailly & Mark Adler）执行无损 ZIP/EPUB 解包，不引入任何 GPL 压缩库。

---

## 3. 随应用发行的公版文本与原创练习

内置书架收录以下作品的完整选章。选章只包含公版作品正文。四选一章末习题由本应用编写。

1. *The Gift of the Magi & Selected Stories* — O. Henry，收录 *The Gift of the Magi*、*The Cop and the Anthem* 与 *After Twenty Years*。三篇均刊于 1906 年出版的 *The Four Million*。电子文本来源为 [Project Gutenberg #2776](https://www.gutenberg.org/ebooks/2776)（[GITenberg 文本镜像](https://github.com/GITenberg/The-Four-Million_2776)）。
2. *Alice’s Adventures in Wonderland* — Lewis Carroll，收录 1865 年原作前三章。电子文本来源为 [Project Gutenberg #11](https://www.gutenberg.org/ebooks/11)（[GITenberg 文本镜像](https://github.com/GITenberg/Alice-s-Adventures-in-Wonderland_11)）。

电子文本的 Project Gutenberg 页眉、许可附录与目录未纳入选章。选章保留原文段落和叙事内容，调整换行以便速读。短篇训练另收录《庄子·养生主》节选《庖丁解牛》，以及基于伊索寓言独立改写的 *The Wind and the Sun*。

---

## 4. 用户导入文档声明

用户通过系统文件选择器导入的本地 `.txt` 与 `.epub` 文件仅保存在用户本机 App 私有沙盒中，仅供个人离线速读练习，本应用不上传、不共享、不分发任何用户导入文本。
