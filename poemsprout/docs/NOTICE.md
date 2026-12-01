# 开源许可与第三方声明 — 诗芽 (PoemSprout)

本文件列出「诗芽 (PoemSprout)」所使用的开源语料来源、公开算法参考与版权声明。完整内容需展示于应用内「家长设置 → 开源许可」页面。

---

## 1. 开源数据与语料来源

### 1.1 古诗原文

应用当前收录 20 首公有领域古诗，飞花令中另附 7 则唐宋诗句，采用简体字。原文参考《全唐诗》、《唐诗三百首》及宋代诗词的公版文本。逐字拼音、白话简释和练习由本项目编写。

- 《唐诗三百首》：https://zh.wikisource.org/wiki/唐詩三百首
- 杨万里《小池》：https://zh.wikisource.org/wiki/小池
- 叶绍翁《游园不值》：https://zh.wikisource.org/wiki/遊園不值

---

## 2. 算法参考（由自研 Swift 代码实现）

### 2.1 open-spaced-repetition / ts-fsrs
- **项目地址**：https://github.com/open-spaced-repetition/ts-fsrs/releases/tag/v5.4.2
- **用途**：FSRS-6 间隔重复数学公式与默认参数参考；由共享引擎 `EduCoreKit/EduSRS` 独立使用 Swift 6 原生实现，用于古诗词科学抗遗忘复习排程。
- **许可证**：MIT License
- **版权声明**：Copyright (c) 2026 Open Spaced Repetition

---

## 3. 音频与系统框架声明

- 本应用不链接任何第三方闭源或 GPL/AGPL/CC-BY-NC 音频或代码库。
- 范读由 Apple 系统框架 `AVFoundation`（`AVSpeechSynthesizer`）提供朗读支持。
- 语音跟读比对由 Apple 系统端侧 `Speech` 框架（`SFSpeechRecognizer` 离线模式）与自研 `PoemSproutCore` 拼音模糊对齐算法在设备本地完成，不上传任何音频数据。

---

## MIT License 通用条款摘要

Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the "Software"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.

## 飞花令诗句出处

六种令字为春、花、月、雪、山、水。题库从本机诗库逐行选句，并保留诗名和作者。雪令补入了高适《别董大》、祖咏《终南望余雪》和岑参《白雪歌送武判官归京》的公版诗句。对照文本见维基文库的[《别董大》](https://zh.wikisource.org/wiki/別董大)、[《终南望余雪》](https://zh.wikisource.org/wiki/終南望餘雪)和[《古今图书集成》影印页](https://zh.wikisource.org/wiki/Page:Gujin_Tushu_Jicheng,_Volume_014_(1700-1725).djvu/24)。
