# EduApps 1.0 发布记录

## 12 月 1 日审核补件

13:19（北京时间），Apple 已退回墨字、图行、耳界、诗芽、解剖、疾读。各自审核详情均为 Guideline 2.1，要求提供从启动开始的真机演示、产品用途与受众、操作和付费步骤、使用的外部服务、地区差异及适用的内容授权。元物质、音标、卡序、时序当时仍在等待审核。

六款专属的英文审核备注已保存至各自版本并逐字读回。图行和解剖各已附数据授权 PDF；墨字、诗芽和疾读各已附来源说明 ZIP，疾读包内另含导入示例。五件附件均由 Apple 返回 COMPLETE 并核对 MD5。墨字和疾读的中英文商店说明已更正免费范围，分别为 HSK 第一级开头的三个字、三部作品的九篇选文及两篇短练习。[审核资料和附件](../release/app-review/2.1/) · [Apple 补件回执](../release/app-review/2.1/apple-verification.json)

14:03（北京时间），图行、疾读和解剖已用原构建重新提交，Apple 返回等待审核。每款的审核附件均含来自 iPhone 16 Pro Max（iOS 27.3 beta 2）的真机录屏，以及该款相关的来源或授权资料。疾读录到了沙盒购买后解锁的章节和 400 WPM 阅读，解剖录到了循环系统和交互式心脏 3D。[重新提交与视频回执](../release/app-review/2.1/resubmission-receipts.json)

## 12 月 1 日商店与构建状态

截至 2026-12-01 10:43 CST，十款均已在 App Store Connect 建档，10 款的新图标版本已提交审核。元物质 1.0.0 已在美国商店公开，新图标随 1.0.1 提交。[美国商店](https://apps.apple.com/us/app/elementa-chemistry/id6841002350)

十款 App 均使用展示图所对应的 1024 × 1024 原稿。各原稿缩小后与展示图内的图案逐像素匹配。从当前十个签名分发包中分别提取了实际图标，并核对 iPhone、iPad 的主图标设置。[图标总览](icon-showcase.png)

每款都有 8 个来自真实界面的操作场景，各有简体中文、美国英语以及 iPhone、iPad 版本，共 320 张商店海报。Apple 回传的 40 个截图集各有 8 张，已逐张核对顺序、文件校验值和处理状态。[浏览海报](../release/store-gallery/index.html) · [Apple 核验记录](../release/store-gallery/apple-verification.json)

| App | Apple ID | 新图标版本（构建号） | Apple 构建状态 | Apple 版本状态 |
| --- | --- | --- | --- | --- |
| 墨字 InkHanzi | 6841003082 | 1.0.0（4） | VALID，已选定 | WAITING_FOR_REVIEW |
| 元物质 Elementa | 6841002350 | 1.0.1（3） | VALID，已选定 | WAITING_FOR_REVIEW |
| 音标 Phonix | 6841008128 | 1.0.0（4） | VALID，已选定 | WAITING_FOR_REVIEW |
| 图行 AtlasGo | 6841010428 | 1.0.0（4） | VALID，已选定 | WAITING_FOR_REVIEW |
| 耳界 Earscape | 6841010104 | 1.0.0（5） | VALID，已选定 | WAITING_FOR_REVIEW |
| 卡序 CardSeq | 6841010107 | 1.0.0（6） | VALID，已选定 | WAITING_FOR_REVIEW |
| 诗芽 PoemSprout | 6841017633 | 1.0.0（5） | VALID，已选定 | WAITING_FOR_REVIEW |
| 解剖 Anatomia | 6841219485 | 1.0.0（3） | VALID，已选定 | WAITING_FOR_REVIEW |
| 疾读 Zipp | 6841219216 | 1.0.0（5） | VALID，已选定 | WAITING_FOR_REVIEW |
| 时序 Chrono | 6841219961 | 1.0.0（4） | VALID，已选定 | WAITING_FOR_REVIEW |

上述十款均已正式提交，均设置为审核通过后自动发布。图行、卡序、解剖、时序已补齐中国大陆合规声明，图行、解剖和时序已发布隐私答复。

### 本轮新增审核回执

| 应用 | 提交时间（北京时间） | 提交内容 | Apple 审核提交编号 |
| --- | --- | --- | --- |
| 图行 AtlasGo | 2026-12-01 10:23:45 | App | c780f70c-73a8-4a07-b74c-43cc9be0dd68 |
| 时序 Chrono | 2026-12-01 10:27:27 | App、月订阅、年订阅、终身买断、订阅组 | e0868c55-7fc8-43be-b4b8-d73f0f12d41a |
| 卡序 CardSeq | 2026-12-01 10:35:51 | App、月订阅、年订阅、终身买断、订阅组 | b42c98fd-5d21-4389-a1dc-4a41aac45324 |
| 解剖 Anatomia | 2026-12-01 10:43:14 | App、Pro 终身买断 | 90fb9e32-f325-4784-a507-34ba501a32ef |

## 页首与搜索结果素材

12 月 1 日 10:54（北京时间），十款各自的素材库均已收到一张 5244 × 2950 的不透明 sRGB 通用图。Apple 已生成十张预览，并标记为兼容产品页页首与自然搜索结果。32 个上传分片的校验值均与 Apple 的 ETag 匹配。[十款主视觉](../release/store-creatives/overview.jpg) · [逐款入库回执](../release/store-creatives/apple-verification.json)

此次核验时，十款版本均保持原审核队列，页首与搜索结果仍待发布。元物质已有正式上架版本，素材已单独进入等待审核，提交编号为 `bdba79bb-33bc-4b06-b4be-49e848733587`。其余九款将在首版获批后提交素材，目标展示位覆盖简体中文和美国英语。

## 11 月 30 日工程与提审记录

- 基线为 Git 提交 e555460。从该提交在独立目录使用 Xcode 27.2 和自动签名归档解剖 Release，实际签名 Team 为 QY29J9ZMPU。此归档用于验证签名流程，最终候选构建另按应用记录核对。
- 10 款 App 均有独立 1024 × 1024 像素图标和签名分发预检 IPA。已核对 Apple Distribution 签名与 Team、版本 1.0.0（1）、iPhone 和 iPad 设备族、图标及隐私清单。各包路径和 SHA-256 在本地 `.build/release-v1/signed-package-audit.json`。签名预检包基于分别冻结的源码快照，供后续对照和复现。
- `./scripts/verify.sh` 在运行 iOS 27.2 的 iPhone Duo 上通过全线工程生成、Core 测试与模拟器构建。音标和耳界的最后一批变更也单独通过同样的检查。10 款 App 的本地 StoreKit 配置测试均通过，正式商品可用性仍待 Sandbox 验收。全线日志位于 `.build/release-v1/final-build-matrix.log`。
- 待核对每款应用记录的构建号、真实内购商品、生产隐私和支持链接、年龄分级、当期截图、出口合规、审核说明及提交回执。当前各应用的完整 v1 范围以 [开发计划](./DEVELOPMENT_PLAN.md) 与本项目设计文档为准。
- 本机已发现可用 iPhone / iPad 模拟器。已配对的实体 iPhone 在预检时不可用，麦克风、Pencil 和其他硬件相关用例的真机记录待补。

## 11 月 30 日的功能范围核对

| App | 当时已完成 | 当时待交付 |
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

## 元物质首次上架记录

元物质 1.0.0（2）的源代码提交为 `43ae1fd`。Apple Distribution 签名归档使用 Team QY29J9ZMPU，支持 iOS 17.0 起的 iPhone 和 iPad。独立快照的源码清单、分发包及签名审计位于 `.build/release-v1/elementa-distribution-check-policy2/` 和 `.build/release-v1/elementa-policy2-audit.json`。IPA SHA-256 为 `ad093678ac69c96d093e82bfce2ef5b8efe46487da1ca911c84b9f24d9c43bed`。

- 14 项 Core 测试通过，Core 源码行覆盖率为 97.4%，解析器为 95.5%，配平器为 99.1%。测试涵盖 118 条配平回归、原始输入字符的错误位置，以及多解情况下按系数和取最小值。若有界搜索未完成证明，界面提示搜索限制。三项 iPhone UI 测试通过，覆盖方程式、历史、周期表、计算器、溶解性、测验和设置中的支持与隐私入口。Xcode 本地 StoreKit 购买与权益测试通过。
- 元物质隐私政策和支持页面已通过匿名 HTTPS 核验。App Store Connect 已读回两个本地化版本的网址、应用描述、审核联系信息和操作说明。公开页面使用开发者在 Daily Rope 公布的支持邮箱。 [隐私政策](https://elementa-support.pages.dev/privacy) · [技术支持](https://elementa-support.pages.dev/)
- 已核对美国及中国大陆免费下载，年龄分级 4+。真实 iPhone 和 iPad 的简中及英文商店截图共四张，Apple 均返回 COMPLETE。 [商店资料](../elementa/docs/app-store-metadata.md)
- 非消耗型买断商品 `com.hanwang.elementa.pro.lifetime`（Apple ID `6841005226`）在美国为 $6.99，在中国大陆为 ¥28。审核截图已通过处理。首次审核提交编号为 `571e06b9-bd6b-4c48-982b-36516c7e537f`。2026-11-30 22:48:49（北京时间），Apple 返回提交与版本状态 `WAITING_FOR_REVIEW`。此次提交包含构建 2 和首个买断商品。Apple 已确认发布设置为 `AFTER_APPROVAL`。 [元物质 App Store Connect](https://appstoreconnect.apple.com/apps/6841002350/distribution)

墨字、音标、图行、耳界、卡序、诗芽、解剖、疾读、时序的中英文支持页面按产品分别发布，18 个页面均经匿名 HTTP 200 校验。墨字的姓名字帖功能与购买权限位于提交 `59869b6`。其独立商品 Apple ID 为 `6841014471`，中国大陆为 ¥6、美国为 $1.99，Plus 已含该权益。

耳界与音标的构建 3 源码位于 `5caa4c5`。耳界的 Core 行覆盖率为 94.8%，13 项 Core 测试及真实界面跨重启完成 10 题、查看成绩并进入下一组的回归通过。耳界终身买断在美国为 $49.99，在中国大陆为 ¥298；Apple 已处理真实购买界面的审核截图。音标已核验 IPA 内 9 个音频文件的签名包、来源与双语授权说明，商店文案列出 5 个通用美音单词和 4 个近 RP 英音例句。

墨字 HSK 六级映射来自 GF 0025-2021 汉字表的可复核转录。构建 3 的 15 项 Core 测试、3 项 StoreKit 测试和 2 项 UI 测试通过，正式导出包 SHA-256 为 `c2b50ddcda85b400ec77984534a8607cdf59815a47315fca9ca6db5d1ca06141`。HSK 单独买断的 Apple 商品 ID 为 `6841027777`，中国大陆 ¥12、美国 $2.99，审核截图已处理。
