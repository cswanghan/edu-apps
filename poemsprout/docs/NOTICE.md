# 开源许可与第三方声明 — 诗芽 (PoemSprout)

本文件列出「诗芽 (PoemSprout)」所使用的开源语料来源、公开算法参考与版权声明。完整内容需展示于应用内「家长设置 → 开源许可」页面。

---

## 1. 开源数据与语料来源

### 1.1 古诗原文

诗库收录 155 首公有领域古典诗词，按简体字分句呈现。原有 20 首免费，会员解锁其余 135 首。其中 75 篇对应教育部《义务教育语文课程标准（2022 年版）》附录 1 的 1～6 年级背诵推荐目录，另 80 首为诗芽选编的拓展阅读。课标用于确定推荐篇目，不用于编排到具体册次。本应用的正文底本、分句与版本可能与所在学校使用的教材不同。

- [教育部 2022 年版语文课程标准](https://www.moe.gov.cn/srcsite/A26/s8001/202204/W020220420582344386456.pdf#page=65)，附录印刷页 58–61。推荐篇目根据篇名、作者和附录提示句识别。
- 原文底本逐首显示在阅读页。《长歌行》《敕勒歌》等参考乐府诗集，唐诗参考全唐诗与唐诗三百首，宋诗词参考诚斋集、东坡全集、剑南诗稿、稼轩长短句等公版文集。原文采用可追溯的通行版本，别集中的组诗按注明的单篇独立收录。
- 唐诗三百首的 62 项数字文本来自 [chinese-poetry 固定版本](https://github.com/chinese-poetry/chinese-poetry/blob/b8594f81a89752241442f2ce267d6f66f96704ee/%E5%85%A8%E5%94%90%E8%AF%97/%E5%94%90%E8%AF%97%E4%B8%89%E7%99%BE%E9%A6%96.json)，MIT License，Copyright (c) 2016 JackeyGao。底本异文和少数录入字修订保存在项目源目录。
- 新增篇目的注音离线构建使用 [pypinyin 0.55.0](https://github.com/mozillazg/python-pinyin/blob/v0.55.0/LICENSE.txt) 的 MIT 数据与工具，Copyright (c) 2016 mozillazg、闲耘。项目按上下文补校多音字，拼音供普通话阅读参考。白话简释与练习由本项目编写。

- [《唐诗三百首》](https://zh.wikisource.org/wiki/唐詩三百首)、[《古朗月行》](https://zh.wikisource.org/wiki/古朗月行)、[《小池》](https://zh.wikisource.org/wiki/小池)、[《游园不值》](https://zh.wikisource.org/wiki/遊園不值)。
- [人民教育出版社统编语文教材答疑](https://www.pep.com.cn/xw/zt/hd/zjywjytbskjc/201905/t20190514_1938126.html) 提供古诗版本及现代普通话读音取舍的参考。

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
