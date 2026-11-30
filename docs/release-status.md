# EduApps 1.0.0 提审记录

目标为 10 款 iOS App 的 1.0.0。用户已授权上传和提交审核。首次审核批次计划选择手动发布。现有产品计划面向中国大陆与美国，实际 App Store 销售地区、商品可用性和隐私资料在各应用记录中核对。

## App Store Connect

2026-11-30 核对 Team QY29J9ZMPU。以下 10 个开发者 Bundle ID 注册均返回 HTTP 201，复查全部可见。App Store Connect 匹配应用记录为 0/10，上传与提审均为 0/10。每条记录需通过 App Store Connect 网页创建，随后才能关联构建。 [Apple 创建应用记录说明](https://developer.apple.com/help/app-store-connect/create-an-app-record/add-a-new-app/) · [Apple Apps API](https://developer.apple.com/documentation/appstoreconnectapi/apps)

| App | Bundle ID / 可用 SKU | Apple Developer 标识 | 目标版本 |
| --- | --- | --- | --- |
| 墨字 InkHanzi | com.hanwang.inkhanzi | 868VQXGMUL | 1.0.0 |
| 元物质 Elementa | com.hanwang.elementa | XCGS6RW86Y | 1.0.0 |
| 音标 Phonix | com.hanwang.phonix | SP398V6X85 | 1.0.0 |
| 图行 AtlasGo | com.hanwang.atlasgo | WV3AXJV2FZ | 1.0.0 |
| 耳界 Earscape | com.hanwang.earscape | ZUU27VXDHK | 1.0.0 |
| 卡序 CardSeq | com.hanwang.cardseq | NCSBP8RY96 | 1.0.0 |
| 诗芽 PoemSprout | com.hanwang.poemsprout | V7HQK9W6YP | 1.0.0 |
| 解剖 Anatomia | com.hanwang.anatomia | F2G2Q6BF77 | 1.0.0 |
| 疾读 Zipp | com.hanwang.zipp | 94835U64A4 | 1.0.0 |
| 时序 Chrono | com.hanwang.chrono | 6D657K74V8 | 1.0.0 |

## 工程与提审证据

- 基线为 Git 提交 e555460。从该提交在独立目录使用 Xcode 27.2 和自动签名归档解剖 Release，实际签名 Team 为 QY29J9ZMPU。此归档用于验证签名流程，最终候选构建另按应用记录核对。
- 10 款 App 均有独立 1024 × 1024 像素图标和签名分发预检 IPA。已核对 Apple Distribution 签名与 Team、版本 1.0.0（1）、iPhone 和 iPad 设备族、图标及隐私清单。各包路径和 SHA-256 在本地 `.build/release-v1/signed-package-audit.json`。签名预检包基于分别冻结的源码快照，供后续对照和复现。
- `./scripts/verify.sh` 在运行 iOS 27.2 的 iPhone Duo 上通过全线工程生成、Core 测试与模拟器构建。音标和耳界的最后一批变更也单独通过同样的检查。10 款 App 的本地 StoreKit 配置测试均通过，正式商品可用性仍待 Sandbox 验收。全线日志位于 `.build/release-v1/final-build-matrix.log`。
- 待核对每款应用记录的构建号、真实内购商品、生产隐私和支持链接、年龄分级、当期截图、出口合规、审核说明及提交回执。当前各应用的完整 v1 范围以 [开发计划](./DEVELOPMENT_PLAN.md) 与本项目设计文档为准。
- 本机已发现可用 iPhone / iPad 模拟器。已配对的实体 iPhone 在预检时不可用，麦克风、Pencil 和其他硬件相关用例的真机记录待补。

## 1.0.0 范围核对

| App | 本轮完成 | 完整 1.0.0 待交付 |
| --- | --- | --- |
| 墨字 | 9,565 条可追溯离线笔顺、100 个免费基础字、到期复习、A4 字帖与家长门控 | 年级和 HSK 映射、定制字帖、Apple Pencil 与 AirPrint 真机验收 |
| 元物质 | 118 个元素、118 条配平回归、历史与主题设置、溶解性、质量与物质的量换算、变式题和买断 | 解析报错的精确字符位置、多自由变量的全局最小解保证、正式内购与审核资料核对 |
| 音标 | 48 音练习、双口音听辨、设备端录音和双轨波形回放 | 获许可的真人标准音、课堂扩展、录音真机验收 |
| 图行 | 195 个国家、191 个首都点、34 个省级行政中心、国旗练习和到期错题 | 离线国界点选、完整题型、两个扩展包、付费入口和地区真机验收 |
| 耳界 | 听辨、视唱、识谱、实时音高、练习档案和买断 | 固定题量训练、实体麦克风与 MIDI 验收 |
| 卡序 | 嵌套牌组、FSRS 复习与撤销、CSV 交换、保留进度的 JSON 备份 | APKG、挖空卡、OCR、CloudKit、完整统计与付费入口 |
| 诗芽 | 20 首可搜索古诗、设备端跟读、离线手动核对、春季飞花令与 PDF 周报 | 155 首课标诗库、真人范读、其余飞花令主题、离线语音真机验收 |
| 解剖 | 7 个胸部结构的三语索引、正背侧视图、缩放和定位、测验与到期复习 | 8 大系统与 400 个结构的合规素材、多层图谱与局部 3D、扩展包 |
| 疾读 | TXT／EPUB 导入、逐词阅读、2 本公版选读共 6 章、理解测验和有效阅读速度 | 20 本公版书目标及双区内容验收 |
| 时序 | 11 个有来源的双语事件、2 条因果关联、3 道测验、FTS5 离线检索 | 12 个时代、300 个事件、100 条因果关联、36 道测验、24 个历史疆域断面与付费入口 |

## 元物质候选包

元物质 1.0.0 构建 1 已通过 Xcode 27.2 Release 签名归档与 App Store 分发导出。核对了 Bundle ID com.hanwang.elementa、iOS 17.0 最低系统、iPhone 与 iPad 设备族、图标和隐私清单。最新预检 IPA 的 SHA-256 为 d905bb0faac71b1f3e16da91f42891f1eb91edc4c989384f44b62ac59a948aa0，保存在工作区忽略目录 `.build/release-v1/elementa-distribution-check-qa/dist`。

- SwiftPM 通过 11 项测试，包含 118 个课堂配平回归。iPhone UI 测试通过方程式、重启恢复配平历史、元素查询、计算器、溶解性和测验入口。真实 EduStore 后端在 Xcode 本地 StoreKit 配置中通过买断、重新读缓存和退款撤销权益。
- 相同源码的 Release 模拟器构建已生成英文及简中截图。iPhone 为 1320 × 2868，iPad 为 2048 × 2732。商店文案和操作路径见 [元物质审核资料](../elementa/docs/app-store-metadata.md)。 [Apple 截图规格](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/)
- 20:55 与 21:16 使用 Apple altool 校验签名 IPA，均返回错误 19，明确无法找到 com.hanwang.elementa 的 Apple ID。正式上传、Sandbox 商品验收和审核提交待关联应用记录并核对上架资料。
