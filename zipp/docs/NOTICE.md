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

## 3. 内置 20 本公版书版权核验清单

本应用内置的 20 本中英文书籍均已逐本核验进入**公有领域（Public Domain）**，章末配套的 3 道理解力测验题与解析为本应用独立原创编写。

### 3.1 英文公版书（10 本，源自 Project Gutenberg 公有领域文本）
依据 Project Gutenberg 商标规范，本应用已完整移除原文件头尾的 Project Gutenberg 许可页眉与商标声明，仅保留纯公有领域文学正文：

1. *The Gift of the Magi & Selected Stories* — O. Henry (d. 1910, Public Domain)
2. *Alice's Adventures in Wonderland* — Lewis Carroll (d. 1898, Public Domain)
3. *Pride and Prejudice* — Jane Austen (d. 1817, Public Domain)
4. *The Adventures of Sherlock Holmes* — Arthur Conan Doyle (d. 1930, Public Domain)
5. *The Art of War* — Sun Tzu, trans. Lionel Giles (1910 translation, Public Domain)
6. *Meditations* — Marcus Aurelius, trans. George Long (1862 translation, Public Domain)
7. *Frankenstein* — Mary Shelley (d. 1851, Public Domain)
8. *The Great Gatsby* — F. Scott Fitzgerald (1925, Public Domain in US & 70-year p.m.a. jurisdictions)
9. *A Christmas Carol* — Charles Dickens (d. 1870, Public Domain)
10. *The Time Machine* — H. G. Wells (d. 1946, Public Domain)

### 3.2 中文公版经典与现代早期散文（10 本）
依据《中华人民共和国著作权法》（作者终生及其死亡后五十年）逐本核验作者逝世年份，全部采用无现代受保护评注的纯公版通行正文：

1. 《背影与荷塘月色精选》— 朱自清（1948 年逝世，1998 年底进入公有领域）
2. 《呐喊》精选 — 鲁迅（1936 年逝世，1986 年底进入公有领域）
3. 《朝花夕拾》精选 — 鲁迅（1936 年逝世，1986 年底进入公有领域）
4. 《呼兰河传》精选 — 萧红（1942 年逝世，1992 年底进入公有领域）
5. 《郁达夫散文选》— 郁达夫（1945 年逝世，1995 年底进入公有领域）
6. 《徐志摩散文与书信选》— 徐志摩（1931 年逝世，1981 年底进入公有领域）
7. 《三国演义》精选回 — 罗贯中（明代古籍通行本，公有领域）
8. 《水浒传》精选回 — 施耐庵（明代古籍通行本，公有领域）
9. 《西游记》精选回 — 吴承恩（明代古籍通行本，公有领域）
10. 《聊斋志异》精选 — 蒲松龄（清代古籍通行本，公有领域）

---

## 4. 用户导入文档声明

用户通过系统文件选择器导入的本地 `.txt` 与 `.epub` 文件仅保存在用户本机 App 私有沙盒中，仅供个人离线速读练习，本应用不上传、不共享、不分发任何用户导入文本。
