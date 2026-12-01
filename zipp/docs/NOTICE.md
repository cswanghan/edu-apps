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

内置书架收录 20 本中英文作品的 60 个原文选章，每章附 3 道由疾读编写的理解题。以下年份是相应原文或所用早期英译本的出版依据。古代作者生卒和版本依据因史料不同存在差异，表内用「约」标记。

中国大陆依据《中华人民共和国著作权法》第 22、23 条，核对作者及相关译者的财产权保护期限并保留署名。本书库收录文本的相关作者及译者均在 1975 年之前去世。美国依据美国版权局关于旧版作品及境外作品恢复版权期限的说明核对，所用原文或译本均在 1931 年前出版。核验日期为 2026 年 11 月 30 日。[中华人民共和国著作权法](https://wb.flk.npc.gov.cn/flfg/PDF/3d00c03d87cf4863878081a3e1b54638.pdf) · [美国版权局 Circular 22](https://www.copyright.gov/circs/circ22.pdf) · [美国版权局 Circular 38B](https://www.copyright.gov/circs/circ38b.pdf)

| 作品 | 署名与逝世年 | 出版或版本依据 | 电子文本 |
| --- | --- | --- | --- |
| The Gift of the Magi & Selected Stories | O. Henry，1910 | *The Four Million*，1906 | [PG #2776](https://www.gutenberg.org/ebooks/2776) |
| Alice’s Adventures in Wonderland | Lewis Carroll，1898 | 1865 | [PG #11](https://www.gutenberg.org/ebooks/11) |
| Pride and Prejudice | Jane Austen，1817 | 1813 | [PG #1342](https://www.gutenberg.org/ebooks/1342) |
| The Adventures of Sherlock Holmes | Arthur Conan Doyle，1930 | 1892 | [PG #1661](https://www.gutenberg.org/ebooks/1661) |
| The Art of War | 孙武，约公元前 5 世纪。Lionel Giles 译，1958 | 1910 英译 | [PG #132](https://www.gutenberg.org/ebooks/132) |
| Meditations | Marcus Aurelius，180。Meric Casaubon 译，1671 | 1634 英译 | [PG #2680](https://www.gutenberg.org/ebooks/2680) |
| Frankenstein | Mary Shelley，1851 | 1831 修订版 | [PG #84](https://www.gutenberg.org/ebooks/84) |
| The Great Gatsby | F. Scott Fitzgerald，1940 | 1925 | [PG #64317](https://www.gutenberg.org/ebooks/64317) |
| A Christmas Carol | Charles Dickens，1870 | 1843 | [PG #46](https://www.gutenberg.org/ebooks/46) |
| The Time Machine | H. G. Wells，1946 | 1895 | [PG #35](https://www.gutenberg.org/ebooks/35) |
| 朝花夕拾 | 鲁迅，1936 | 1928 结集出版 | [PG #25271](https://www.gutenberg.org/ebooks/25271) |
| 呐喊 | 鲁迅，1936 | 1923 结集出版 | [PG #27166](https://www.gutenberg.org/ebooks/27166) |
| 三国演义 | 传统署名罗贯中，约 1400 | 1522 年存世明刊本 | [PG #23950](https://www.gutenberg.org/ebooks/23950) |
| 水浒传 | 传统署名施耐庵，约 1365 | 明刊。所用金圣叹七十回本选楔子、第一回与第三回 | [PG #23863](https://www.gutenberg.org/ebooks/23863) |
| 西游记 | 传统署名吴承恩，约 1582 | 1592 年刊本 | [PG #23962](https://www.gutenberg.org/ebooks/23962) |
| 聊斋志异 | 蒲松龄，1715 | 1766 年刊本 | [PG #51828](https://www.gutenberg.org/ebooks/51828) |
| 史记 | 司马迁，约公元前 87 年 | 西汉成书。选前三篇本纪 | [PG #24226](https://www.gutenberg.org/ebooks/24226) |
| 世说新语 | 刘义庆，444 | 南朝宋成书 | [PG #24047](https://www.gutenberg.org/ebooks/24047) |
| 红楼梦 | 曹雪芹，约 1763 | 1791 年程甲本见于刊刻。选前八十回中的前三回 | [PG #24264](https://www.gutenberg.org/ebooks/24264) |
| 儒林外史 | 吴敬梓，1754 | 1803 年卧闲草堂本见于刊刻 | [PG #24032](https://www.gutenberg.org/ebooks/24032) |

电子版按 Project Gutenberg 的美国公版原文分发条款使用。正文调整段落内硬换行，移除了电子书的商标页眉、目录、许可附录以及插图说明。古籍原文字形尽量保留，《史记》电子底本的少数字库专用占位符对照旧刊恢复为 Unicode 汉字。各章的底本、起止位置和校验值可在源码包 `books_manifest.json` 查阅。[Project Gutenberg 许可](https://www.gutenberg.org/policy/license.html) · [武英殿本《史记》校勘](https://www.shidianguji.com/zh/book/CADAL02035457/chapter/1l3gyhf9b4e8y) · [《钦定史记》扫描页](https://commons.wikimedia.org/wiki/File:SSID-12529422_欽定史記_卷1-4.pdf)

短篇训练另收录《庄子·养生主》节选《庖丁解牛》及依据伊索寓言独立改写的 *The Wind and the Sun*。

---

## 4. 用户导入文档声明

用户通过系统文件选择器导入的本地 `.txt` 与 `.epub` 文件仅保存在用户本机 App 私有沙盒中，仅供个人离线速读练习，本应用不上传、不共享、不分发任何用户导入文本。
