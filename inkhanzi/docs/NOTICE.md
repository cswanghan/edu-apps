# 墨字 (InkHanzi) · 开源许可与合规声明（NOTICE）

> 本文件既是研发期的开源合规审计清单，也是 App 内「设置 → 开源许可」页面的唯一权威展示文案来源。

---

## 本次内置笔顺数据

墨字内置只读 SQLite 笔顺库，来自 Hanzi Writer Data 2.0.1（Make Me a Hanzi，Shaunak Kishore；打包者 David Chanin），共 9,565 个原始几何条目。2026-11-30 转换为 SQLite 与 DEFLATE，保留上游 SVG 轮廓和中轴，未修改笔形。默认拼音用系统普通话转写生成。数据包不含 Make Me a Hanzi 字典、教材内容或第三方字体。

文鼎公众授权书原文随数据包提供，并写入数据库的 metadata 表。成年人可在「进度 → 设置 → 开源许可」验证后导出完整数据库。数据可依据文鼎公众授权书复制、修改和再分发。构建脚本为 \`Scripts/build_hanzi_db.py\`，输入为锁定 SHA-256 的 [Hanzi Writer Data 2.0.1 数据包](https://registry.npmjs.org/hanzi-writer-data/-/hanzi-writer-data-2.0.1.tgz)。

共享的 FSRS-6 数值回归使用 ts-fsrs 5.4.2，Open Spaced Repetition © 2026，MIT 许可证与来源见 [EduCoreKit/NOTICE](../../EduCoreKit/NOTICE)。


## 一、第三方开源资源清单与合规边界

| 项目 | 仓库地址 | 许可证 | 本项目使用方式 | 合规义务与限制 |
|---|---|---|---|---|
| **Make Me a Hanzi** | `https://github.com/skishore/makemeahanzi` | **Arphic Public License**（字形与笔顺 `graphics.txt`）<br>**LGPL-3.0**（字典与拆字 `dictionary.txt`） | 离线编译提取 9,000 字笔顺 SVG 轮廓、`medians` 坐标与英文基础释义至只读数据库 `hanzi_v1.sqlite` | **允许商用**，但必须：<br>1. 保留完整署名与 Arphic PL / LGPL-3.0 许可文本；<br>2. 明确说明字形与字典数据源自 Make Me a Hanzi 并经过格式转换；<br>3. 提供公开可获取原始/衍生数据脚本（`Scripts/build_hanzi_db.py`）与数据文件说明，确保 LGPL-3.0 数据部分可被用户独立替换或获取。 |
| **KoseFont (小赖字体 / 芫荽手写体)** | `https://github.com/lxgw/kose-font` | **SIL Open Font License 1.1 (OFL-1.1)** | 内嵌字体文件 `KoseFont.ttf`，用于练字范字与 A4 字帖 PDF 渲染 | **允许商用与随 App 分发**，但必须：<br>1. 保留原始版权与 OFL-1.1 许可声明；<br>2. **禁止将字体文件本身作为独立商品售卖**（字帖包售卖的是教材词表编排与软件功能，不单独售卖字体）；<br>3. 若对字形做修改，不得沿用保留字体名称（Reserved Font Name）。 |
| **chinese-xinhua (中华新华字典数据库)** | `https://github.com/pwxcoo/chinese-xinhua` | **MIT License** | 离线构建期提取简明中文释义与高频常用组词写入 `hanzi_v1.sqlite` | 保留 MIT 版权与许可声明即可商用。 |
| **pinyin** | `https://github.com/hotoo/pinyin` | **MIT License** | 仅在构建脚本中参考其多音字与声调映射规则校对拼音检索索引 | 保留 MIT 版权与许可声明即可商用。 |
| **Hanzi Writer** | `https://github.com/chanind/hanzi-writer` | **MIT License** | **仅参考交互节奏与笔顺匹配算法思路**；本项目以 100% 原生 Swift 从零重写，未引入其 JavaScript/TypeScript 代码 | 保留致谢与 MIT 声明。 |
| **ts-fsrs（经由 `EduCoreKit/EduSRS`）** | `https://github.com/open-spaced-repetition/ts-fsrs` | **MIT License** | 数学公式参考，已在 `EduSRS` 以纯 Swift 独立重写 | 保留公式来源署名与 MIT 声明。 |

---

## 二、严禁复制与红线警示（DO NOT COPY）

> [!CAUTION]
> **以下内容严禁引入或复制进入本工程：**
> 1. **严禁引入或运行 `chanind/hanzi-writer` 的 JS 源码或通过 `WKWebView` 封装加载**，所有渲染与笔画判定必须为原生 Swift 实现（既符合性能要求，亦满足 App Store 4.2/4.3 规范）。
> 2. **严禁单独打包售卖 `lxgw/kose-font` 字体文件**，或在商品描述中将字体本身作为售卖标的（违反 OFL-1.1 条款 1）。
> 3. **严禁删除 `Make Me a Hanzi` 的 Arphic PL 与 LGPL-3.0 许可声明**；对 `dictionary.txt` 衍生出的字段须保持只读数据分离存储，并提供对应构建脚本与上游数据获取链接，避免与闭源二进制静态纠缠。
> 4. **严禁引入任何 GPL / AGPL / CC-BY-NC 许可的字库、教材音频、人教版扫描图片或商业付费字库（如方正/汉仪未授权字体）**。小学同步字表仅包含国家通用规范汉字列表（纯汉字序列属公开课标事实），严禁复制教材课文原文或插图。

---

## 三、App 内置「设置 → 开源许可」展示文本

> Codex 须将下方文本原样内置于 `OpenSourceNoticesView`（支持中英文界面展示）。

```text
墨字 (InkHanzi) 使用了以下开源数据、字体与技术参考，谨向开源社区致谢：

1. Make Me a Hanzi (https://github.com/skishore/makemeahanzi)
   - 字形轮廓与笔顺中轴数据（graphics.txt）衍生自文鼎公开字体（Arphic PL），受 Arphic Public License 约束。
   - 汉字基础字典数据（dictionary.txt）受 GNU Lesser General Public License v3.0 (LGPL-3.0) 约束。
   - 本应用对上述只读数据进行了离线 SQLite 索引化转换（hanzi_v1.sqlite）。用户可通过项目开源数据说明获取上游原始数据及转换方式。

   ARPHIC PUBLIC LICENSE
   Copyright (C) 1999 Arphic Technology Co., Ltd.
   11Fl. No.168, Yung Chi Rd., Taipei, 110 Taiwan. All rights reserved except as specified below.
   Everyone is permitted to copy and distribute verbatim copies of this license document,
   but changing it is not allowed.
   (完整条款见 https://www.gnu.org/licenses/lgpl-3.0.txt 与 Arphic Public License 原文)

2. KoseFont / 小赖字体 (https://github.com/lxgw/kose-font)
   - Copyright (c) 2020-2024 LXGW (落霞孤鹜) & Original Authors
   - Licensed under the SIL Open Font License, Version 1.1 (OFL-1.1).
   - 本字体随应用内嵌用于字帖展示与打印，不作为独立软件组件售卖。
   - 完整条款见 https://openfontlicense.org/

3. chinese-xinhua (https://github.com/pwxcoo/chinese-xinhua)
   - Copyright (c) pwxcoo
   - Licensed under the MIT License.

4. pinyin (https://github.com/hotoo/pinyin)
   - Copyright (c) 闲耘 (hotoo)
   - Licensed under the MIT License.

5. Hanzi Writer (https://github.com/chanind/hanzi-writer)
   - Copyright (c) David Chanin
   - Licensed under the MIT License（交互与匹配算法思路参考，原生 Swift 独立实现）。

6. FSRS-6 / ts-fsrs (https://github.com/open-spaced-repetition/ts-fsrs)
   - Copyright (c) Open Spaced Repetition
   - Licensed under the MIT License（经由 EduCoreKit/EduSRS 纯 Swift 实现）。

MIT License Summary:
Permission is hereby granted, free of charge, to any person obtaining a copy of this software
and associated documentation files, to deal in the Software without restriction, including
without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense,
and/or sell copies of the Software, subject to the above copyright notice and this permission
notice being included in all copies or substantial portions of the Software.
THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND.
```

## HSK 1–6 字帖的分级数据

依据教育部、国家语言文字工作委员会《国际中文教育中文水平等级标准》GF 0025–2021 汉字分级。内置第 1–6 级，每级 300 字，合计 1,800 个独立汉字，与内置笔顺库逐字核对。

- 标准原文： https://www.moe.gov.cn/jyb_xwfb/gzdt_gzdt/s5987/202103/W020210329527301787356.pdf
- 分级事实转录： https://github.com/ivankra/hsk30/blob/4ff9e3915ce87baaecd7ebe263085573a4ea3192/hsk30-chars.csv
- Git 数据对象： `1d4e4f5a9fe2aa169caf2aeb2eff51625b84840f`。生成器只读取汉字和等级，不分发示例词汇、频率或其他字段。
- MIT 许可全文：

MIT License

Copyright (c) 2023 Ivan Krasilnikov
Copyright (c) 2021 Shawky
Copyright (c) 2021 Pleco Inc.

Permission is hereby granted, free of charge, to any person obtaining
a copy of this software and associated documentation files (the
"Software"), to deal in the Software without restriction, including
without limitation the rights to use, copy, modify, merge, publish,
distribute, sublicense, and/or sell copies of the Software, and to
permit persons to whom the Software is furnished to do so, subject to
the following conditions:

The above copyright notice and this permission notice shall be
included in all copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND,
EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF
MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND
NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE
LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION
OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION
WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
