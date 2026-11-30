# 开源许可与音频合规声明 — 耳界 (Earscape)

> 本文件所列第三方开源参考与合规声明须完整展示于应用内「设置 → 开源许可与致谢」页面。

---

## 1. 乐理规则与交互参考（MIT）

1. **`cemolcay/MusicTheory`**
   - **项目主页**：https://github.com/cemolcay/MusicTheory
   - **许可证**：MIT License
   - **使用说明**：参考其 Swift 乐理音高、音程、和弦与音阶建模思路（或在明确声明下遵循 MIT 条款引入兼容模型），在应用内保留完整 MIT 版权声明。
2. **`tonaljs/tonal`**
   - **项目主页**：https://github.com/tonaljs/tonal
   - **许可证**：MIT License
   - **使用说明**：仅参考其公开乐理和弦与教会调式半音集合定义，未包含任何 JavaScript 代码。
3. **`ZaneH/piano-trainer`**
   - **项目主页**：https://github.com/ZaneH/piano-trainer
   - **许可证**：MIT License
   - **使用说明**：仅参考五线谱识谱与键盘输入交互体验设计，未复制源代码。

---

## 2. 音高检测算法学术来源

- **YIN 基频估计算法**：依据 Alain de Cheveigné & Hideki Kawahara (2002), *"YIN, a fundamental frequency estimator for speech and music"*, Journal of the Acoustical Society of America, 111(4), 1917–1930 公开学术论文，由本项目在 `EduCoreKit/EduAudio` 中独立用纯 Swift 实现。

---

## 3. 音频合成零版权声明

- 本应用内所有钢琴音色、音程、和弦与基准参考音均由 Apple 系统框架 `AVFoundation`（`AVAudioEngine`）结合 `EduAudio.SynthToneGenerator` **纯数学实时波形合成**（多谐波 + ADSR 包络 + 系统混响）。
- 本应用**不包含任何第三方钢琴采样、SoundFont (`.sf2`) 或受版权保护的录音与曲谱**。

---

## 4. 共享无头引擎

- **`EduCoreKit`**（内部自研共享无头 Swift Package）：本应用仅链接 `EduStore`、`EduContent`、`EduAudio` 三个无头模块。

---

## 5. 禁止引入清单（开发自检）

- 严禁引入 GPL / AGPL / CC-BY-NC 协议的音频 DSP 库、乐理库或曲谱渲染引擎（如 GPL 版本的 MuseScore/LilyPond 代码）。
- 严禁打包未获商业授权的乐器采样库或受版权保护的流行/现代曲谱。
