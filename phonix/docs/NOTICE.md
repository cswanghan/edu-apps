# 开源许可与内容合规声明 — 音标 (Phonix)

> 本文件所列第三方标准、数据来源与开源许可须完整展示于应用内「设置 → 开源许可与致谢」页面。

---

## 1. 国际音标标准（IPA）

- **标准来源**：International Phonetic Alphabet (IPA)，由国际语音学会（International Phonetic Association）发布。
- **使用说明**：本应用展示的 48 个英语国际音标符号（含英式 RP/DJ 与美式 GA/KK 对应表）属于公开学术语言学标准符号体系；所有口腔矢状剖面图与正面唇形动画均为本项目原创参数化矢量图形（SwiftUI `Path`）。

- **参考**：[Peter Roach 英式英语语音说明](https://www.cambridge.org/core/services/aop-cambridge-core/content/view/S0025100304001768) · [爱荷华大学 Sounds of Speech](https://soundsofspeech.uiowa.edu/)

---

## 2. 音频资产合规策略

1. **原创/自有录制音频**：
   - 标注「系统合成」的例词和听辨示范使用设备系统语音。试听页另提供有明确口音说明的公开真人录音，逐条来源如下。
2. **可选语音校对参考 — Mozilla Common Voice**：
   - **项目主页**：https://commonvoice.mozilla.org/
   - **许可证**：CC0 1.0 Universal (Public Domain Dedication)
   - **用途**：开发期间的语音校对参考。下列随应用分发的录音均来自所列作者或研究机构。
3. **系统合成语音兜底**：
   - 扩展示例词在离线无真人录音时，调用 Apple iOS 系统内置 `AVFoundation` (`AVSpeechSynthesizer`) 实时朗读，不涉及第三方音频分发授权。
4. **版权红线声明**：
   - 本项目**严禁**抓取、转码、打包或分发任何受版权保护的商业词典发音文件（包括但不限于 Oxford、Cambridge、Longman、Merriam-Webster、Collins、Youdao 等词典音频）。

### 本构建收录的通用美音真人示例

下面的录音由原作者发布。应用保留完整的发音，将音频转为单声道 AAC。

- **Dabblequeen**，录音采用 [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/)。[thin](https://commons.wikimedia.org/wiki/File:Thin-pronunciation-nonlabial-audio.ogg) · [this](https://commons.wikimedia.org/wiki/File:This-prounciation-audio-nonlabial.ogg) · [tree](https://commons.wikimedia.org/wiki/File:Tree-pronunciation-audio-garp.ogg)
- **Muke Tever**，原作者将两段录音发布于公有领域并授予不受版权条件限制的使用权。[English](https://commons.wikimedia.org/wiki/File:En-us-English.ogg) · [I](https://commons.wikimedia.org/wiki/File:En-us-I.ogg)

### 本构建收录的近 RP 英音真人例句

四句来自 **Carl Hopkins、Simone Graetzer、Gary Seiffert** 的 ARU Speech Corpus，University of Liverpool。语料研究筛选了口音接近 Received Pronunciation 的英国英语母语者。此处使用说话人 ID01 的完整录音，音频转为单声道 AAC。数据档案授权为 [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/)。[原始语料档案](https://datacat.liverpool.ac.uk/681/) · [录音方法与说话人选择](https://datacat.liverpool.ac.uk/681/2/ARU_Speech_Corpus_Read_Me%20v_1_1.pdf)

- ship 对应 List 5, Sentence 2。
- thin 对应 List 8, Sentence 9。
- this 对应 List 7, Sentence 8。
- tree 对应 List 15, Sentence 7。

---

## 3. 共享无头引擎

- **`EduCoreKit`**（内部自研共享无头 Swift Package）：本应用仅链接 `EduStore`、`EduContent`、`EduAudio` 三个无头模块，遵循各自许可声明。

---

## 4. 禁止引入清单（开发自检）

- 严禁引入 GPL / AGPL / CC-BY-NC 协议的代码、音频或插画资产。
- 严禁未经授权复制商业教材（如《赖世雄》《新概念》《English Pronunciation in Use》）的整段图文或原声录音。
