# EduApps 1.0.0 提审记录

目标为 10 款 iOS App 的 1.0.0。用户已授权上传、提交审核和正式发布。元物质已设置为审核通过后自动发布，其余草稿的发布方式在正式送审时核对。现有产品计划面向中国大陆与美国，实际 App Store 销售地区、商品可用性和隐私资料在各应用记录中核对。

## App Store Connect

2026-11-30 23:30（北京时间）已核对 Apple Developer 的 10 个 Bundle ID。下表中的 Apple App ID 来自 App Store Connect 的正式应用记录。此时已验证 7 款建档，1 款提交审核，0 款公开上架。

| App | Bundle ID / SKU | Apple App ID | 构建与审核进度 |
| --- | --- | --- | --- |
| 墨字 InkHanzi | com.hanwang.inkhanzi | 6841003082 | 构建 2 已 VALID；HSK 构建 3 已送达 Apple，等待处理 |
| 元物质 Elementa | com.hanwang.elementa | 6841002350 | 构建 2 和首个买断商品已提交，Apple 返回 WAITING_FOR_REVIEW |
| 音标 Phonix | com.hanwang.phonix | 6841008128 | 含 9 段真人示范的构建 3 已 VALID |
| 图行 AtlasGo | com.hanwang.atlasgo | 6841010428 | 构建 2 已 VALID |
| 耳界 Earscape | com.hanwang.earscape | 6841010104 | 构建 3 已 VALID 并已选定；买断、月订阅、年订阅与订阅组均已加入审核草稿 |
| 卡序 CardSeq | com.hanwang.cardseq | 6841010107 | 构建 2 已 VALID |
| 诗芽 PoemSprout | com.hanwang.poemsprout | 6841017633 | 构建 2 已 VALID，四张双语商店截图均已处理 |
| 解剖 Anatomia | com.hanwang.anatomia | 待核验 | 已验证本地签名包 |
| 疾读 Zipp | com.hanwang.zipp | 待核验 | 已验证本地签名包 |
| 时序 Chrono | com.hanwang.chrono | 待核验 | 已验证本地签名包 |

## 工程与提审证据

- 基线为 Git 提交 e555460。从该提交在独立目录使用 Xcode 27.2 和自动签名归档解剖 Release，实际签名 Team 为 QY29J9ZMPU。此归档用于验证签名流程，最终候选构建另按应用记录核对。
- 10 款 App 均有独立 1024 × 1024 像素图标和签名分发预检 IPA。已核对 Apple Distribution 签名与 Team、版本 1.0.0（1）、iPhone 和 iPad 设备族、图标及隐私清单。各包路径和 SHA-256 在本地 `.build/release-v1/signed-package-audit.json`。签名预检包基于分别冻结的源码快照，供后续对照和复现。
- `./scripts/verify.sh` 在运行 iOS 27.2 的 iPhone Duo 上通过全线工程生成、Core 测试与模拟器构建。音标和耳界的最后一批变更也单独通过同样的检查。10 款 App 的本地 StoreKit 配置测试均通过，正式商品可用性仍待 Sandbox 验收。全线日志位于 `.build/release-v1/final-build-matrix.log`。
- 待核对每款应用记录的构建号、真实内购商品、生产隐私和支持链接、年龄分级、当期截图、出口合规、审核说明及提交回执。当前各应用的完整 v1 范围以 [开发计划](./DEVELOPMENT_PLAN.md) 与本项目设计文档为准。
- 本机已发现可用 iPhone / iPad 模拟器。已配对的实体 iPhone 在预检时不可用，麦克风、Pencil 和其他硬件相关用例的真机记录待补。

## 1.0.0 范围核对

| App | 本轮完成 | 完整 1.0.0 待交付 |
| --- | --- | --- |
| 墨字 | 9,565 条可追溯离线笔顺、100 个免费基础字、到期复习、A4 字帖、1 至 20 字姓名字帖、HSK 六级的 1,800 个分级字与家长门控 | 小学教材年级映射、Apple Pencil 与 AirPrint 真机验收 |
| 元物质 | 118 个元素、118 条配平回归、历史与主题设置、溶解性、质量与物质的量换算、变式题和买断 | 等待 Apple 审核，批准后自动发布并核验商店 |
| 音标 | 48 音练习、双口音听辨、设备端录音和双轨波形回放、5 段通用美音单词与 4 段近 RP 英音例句录音 | 两种口音的完整真人示范、课堂扩展、录音真机验收 |
| 图行 | 195 个国家、191 个首都点、34 个省级行政中心、国旗练习和到期错题 | 离线国界点选、完整题型、两个扩展包、付费入口和地区真机验收 |
| 耳界 | 听辨、视唱、识谱、实时音高、练习档案、10 题一组的训练与每日 3 组免费额度 | 实体麦克风与 MIDI 验收、商店商品核验 |
| 卡序 | 嵌套牌组、FSRS 复习与撤销、CSV 交换、保留进度的 JSON 备份 | APKG、挖空卡、OCR、CloudKit、完整统计与付费入口 |
| 诗芽 | 20 首可搜索古诗、设备端跟读、离线手动核对、春季飞花令与 PDF 周报 | 155 首课标诗库、真人范读、其余飞花令主题、离线语音真机验收 |
| 解剖 | 7 个胸部结构的三语索引、正背侧视图、缩放和定位、测验与到期复习 | 8 大系统与 400 个结构的合规素材、多层图谱与局部 3D、扩展包 |
| 疾读 | TXT／EPUB 导入、逐词阅读、2 本公版选读共 6 章、理解测验和有效阅读速度 | 20 本公版书目标及双区内容验收 |
| 时序 | 11 个有来源的双语事件、2 条因果关联、3 道测验、FTS5 离线检索 | 12 个时代、300 个事件、100 条因果关联、36 道测验、24 个历史疆域断面与付费入口 |

## 元物质候选包

元物质 1.0.0（2）的源代码提交为 `43ae1fd`。Apple Distribution 签名归档使用 Team QY29J9ZMPU，支持 iOS 17.0 起的 iPhone 和 iPad。独立快照的源码清单、分发包及签名审计位于 `.build/release-v1/elementa-distribution-check-policy2/` 和 `.build/release-v1/elementa-policy2-audit.json`。IPA SHA-256 为 `ad093678ac69c96d093e82bfce2ef5b8efe46487da1ca911c84b9f24d9c43bed`。

- 14 项 Core 测试通过，Core 源码行覆盖率为 97.4%，解析器为 95.5%，配平器为 99.1%。测试涵盖 118 条配平回归、原始输入字符的错误位置，以及多解情况下按系数和取最小值。若有界搜索未完成证明，界面提示搜索限制。三项 iPhone UI 测试通过，覆盖方程式、历史、周期表、计算器、溶解性、测验和设置中的支持与隐私入口。Xcode 本地 StoreKit 购买与权益测试通过。
- 元物质隐私政策和支持页面已通过匿名 HTTPS 核验。App Store Connect 已读回两个本地化版本的网址、应用描述、审核联系信息和操作说明。公开页面使用开发者在 Daily Rope 公布的支持邮箱。 [隐私政策](https://elementa-support.pages.dev/privacy) · [技术支持](https://elementa-support.pages.dev/)
- 已核对美国及中国大陆免费下载，年龄分级 4+。真实 iPhone 和 iPad 的简中及英文商店截图共四张，Apple 均返回 COMPLETE。 [商店资料](../elementa/docs/app-store-metadata.md)
- 非消耗型买断商品 `com.hanwang.elementa.pro.lifetime`（Apple ID `6841005226`）在美国为 $6.99，在中国大陆为 ¥28。审核截图已通过处理。首次审核提交编号为 `571e06b9-bd6b-4c48-982b-36516c7e537f`。2026-11-30 22:48:49（北京时间），Apple 返回提交与版本状态 `WAITING_FOR_REVIEW`。此次提交包含构建 2 和首个买断商品。Apple 已确认发布设置为 `AFTER_APPROVAL`。 [元物质 App Store Connect](https://appstoreconnect.apple.com/apps/6841002350/distribution)

墨字、音标、图行、耳界、卡序、诗芽、解剖、疾读、时序的中英文支持页面按产品分别发布，18 个页面均经匿名 HTTP 200 校验。墨字的姓名字帖功能与购买权限位于提交 `59869b6`。其独立商品 Apple ID 为 `6841014471`，中国大陆为 ¥6、美国为 $1.99，Plus 已含该权益。

耳界与音标的构建 3 源码位于 `5caa4c5`。耳界的 Core 行覆盖率为 94.8%，13 项 Core 测试及真实界面跨重启完成 10 题、查看成绩并进入下一组的回归通过。耳界终身买断在美国为 $49.99，在中国大陆为 ¥298；Apple 已处理真实购买界面的审核截图。音标已核验 IPA 内 9 个音频文件的签名包、来源与双语授权说明，商店文案列出 5 个通用美音单词和 4 个近 RP 英音例句。

墨字 HSK 六级映射来自 GF 0025-2021 汉字表的可复核转录。构建 3 的 15 项 Core 测试、3 项 StoreKit 测试和 2 项 UI 测试通过，正式导出包 SHA-256 为 `c2b50ddcda85b400ec77984534a8607cdf59815a47315fca9ca6db5d1ca06141`。HSK 单独买断的 Apple 商品 ID 为 `6841027777`，中国大陆 ¥12、美国 $2.99，审核截图已处理。
