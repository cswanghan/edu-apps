# 开源许可与第三方声明 — 卡序 (CardSeq)

本文件列出「卡序 (CardSeq)」所使用的开源软件依赖、公开算法参考及其许可声明。完整内容需展示于应用内「设置 → 开源许可」页面。

---

## 1. 直接链接的开源 SwiftPM 依赖

### 1.1 GRDB.swift
- **项目地址**：https://github.com/groue/GRDB.swift
- **用途**：本地 SQLite 数据持久化与 `.apkg` 归档内嵌 SQLite 数据库只读解析
- **许可证**：MIT License
- **版权声明**：Copyright (c) 2015–2025 Gwendal Roué

### 1.2 ZIPFoundation
- **项目地址**：https://github.com/weichsel/ZIPFoundation
- **用途**：纯 Swift 解析与解压 `.apkg` ZIP 归档文件
- **许可证**：MIT License
- **版权声明**：Copyright (c) 2017–2025 Thomas Zoechling

---

## 2. 算法与语法规范参考（均由自研 Swift 代码实现）

### 2.1 open-spaced-repetition / ts-fsrs
- **项目地址**：https://github.com/open-spaced-repetition/ts-fsrs
- **用途**：FSRS-6（Free Spaced Repetition Scheduler v6）数学模型与默认参数参考；由共享引擎 `EduCoreKit/EduSRS` 独立使用 Swift 6 原生实现
- **许可证**：MIT License
- **版权声明**：Copyright (c) 2023–2025 Open Spaced Repetition

### 2.2 open-spaced-repetition / fsrs4anki
- **项目地址**：https://github.com/open-spaced-repetition/fsrs4anki
- **用途**：期望保留率调节范围、记忆留存预测与复习负载评估指标参考
- **许可证**：MIT License
- **版权声明**：Copyright (c) 2022–2025 Open Spaced Repetition

### 2.3 st3v3nmw / obsidian-spaced-repetition
- **项目地址**：https://github.com/st3v3nmw/obsidian-spaced-repetition
- **用途**：轻量级 Markdown 与挖空（Cloze）纯文本卡片标记习惯参考
- **许可证**：MIT License
- **版权声明**：Copyright (c) 2021–2025 Stephen Mwangi

---

## 3. 合规隔离声明（GPL / 商标边界）

- 本应用**未包含、未复制、未翻译**任何 GPL-3.0 / AGPL-3.0 项目代码（包括但不限于 `Anki-Android` 或 Anki 桌面端源码）。
- 本应用的 `.apkg` 导入模块完全由自研 Swift 代码基于公开 ZIP 与 SQLite 结构编写，用于保障用户迁移自有学习笔记的数据可携性。
- 「卡序 (CardSeq)」为独立开发的间隔重复工具，与 Anki 或 Ankitects Pty Ltd 无任何隶属、背书或合作关系。

---

## MIT License 通用条款摘要

Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the "Software"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
