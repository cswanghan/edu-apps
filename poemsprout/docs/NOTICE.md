# 开源许可与第三方声明 — 诗芽 (PoemSprout)

本文件列出「诗芽 (PoemSprout)」所使用的开源语料来源、公开算法参考与版权声明。完整内容需展示于应用内「家长设置 → 开源许可」页面。

---

## 1. 开源数据与语料来源

### 1.1 chinese-poetry / chinese-poetry
- **项目地址**：https://github.com/chinese-poetry/chinese-poetry
- **用途**：用于筛选并核对小学必背 155 首公有领域中华古诗词的原始诗文、朝代与作者基础文本；应用内逐字拼音（含部编版多音字校对）、儿童白话简译、考点名句标示与飞花令索引均为本项目二次整理与原创编校。
- **许可证**：MIT License
- **版权声明**：Copyright (c) 2016–2025 chinese-poetry contributors

---

## 2. 算法参考（由自研 Swift 代码实现）

### 2.1 open-spaced-repetition / ts-fsrs
- **项目地址**：https://github.com/open-spaced-repetition/ts-fsrs
- **用途**：FSRS-6 间隔重复数学公式与默认参数参考；由共享引擎 `EduCoreKit/EduSRS` 独立使用 Swift 6 原生实现，用于古诗词科学抗遗忘复习排程。
- **许可证**：MIT License
- **版权声明**：Copyright (c) 2023–2025 Open Spaced Repetition

---

## 3. 音频与系统框架声明

- 本应用不链接任何第三方闭源或 GPL/AGPL/CC-BY-NC 音频或代码库。
- 范读音频优先使用本项目自采授权播音 M4A 离线文件，并在缺失或开发阶段由 Apple 系统框架 `AVFoundation`（`AVSpeechSynthesizer`）提供朗读支持。
- 语音跟读比对由 Apple 系统端侧 `Speech` 框架（`SFSpeechRecognizer` 离线模式）与自研 `PoemSproutCore` 拼音模糊对齐算法在设备本地完成，不上传任何音频数据。

---

## MIT License 通用条款摘要

Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the "Software"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
