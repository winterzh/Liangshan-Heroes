# 更新记录与版本入口

Steam Build、Git源码提交、版本标签及GitHub Release各自记账。源码里有新提交或新候选，不代表玩家已收到更新。

## 2026-12-15 · Steam Windows Build 27404859

- 全量美术与 UI 质感升级：补齐战斗单位半身像 `164/164`（100%）、32 格宋代工笔水墨弹道/命中特效、`156` 项技能古铜云纹圆徽，以及独立肖像/技能徽章与 60 枚成就徽章 Mipmap 抗锯齿；新增 **26 名高频单位**真实四向五态动作精灵（`34 → 60/68`，余 8 单位待后续补齐）。
- 交互与性能打磨：修复 46 项英雄技能说明数值错漏，升级战前简报/战中悬浮卡古铜徽章、小地图英雄菱标、英雄图鉴快捷检索与四向转台预览、HUD 脏态重绘及经典驻守/全八幕四向动作预载；全面兼容 Build `27375730` 战役与经典 30 波存档。
- 生产源码为 `51cf0db8`（`content_version`：`source-v1:fef406f34930ccb942c359fbf3b594c64807f8ac75d79570af7e37e906ddc6b3`，`SPLIT_ID`：`10a42e0ae4adee688604d2d9a36cf3cbb94f9088fe4e0066b9c3c6c7ca3918f5`）；原生整合 QA `225/225`、包内探针 `1,764/1,764`、冻结包 900 帧冒烟全绿。
- 正式分支 `default`、Windows Depot `5088121` 清单（`7219063074003571579`，增量预估 `141.5 MB`，仅 `LiangshanHeroes.pck` 变更）、7 文件 SHA-256、SteamCMD 干净下载与 900 帧离线冒烟及四语公告（Event ID `737064457493022731`）均已回读核验（回滚基线 Build `27375730`）。

[更新详情](docs/STEAM_UPDATE_20261215.md) · [发布收据](qa/steam_release_20261215/release_27404859.json) · [四语公告](https://store.steampowered.com/news/app/5088120/view/737064457493022731)

## 2026-12-14 · Steam Windows Build 27375730

- 八幕战役联动与终幕完善：前三幕战果可留到后续章节作为出征支援，江州撤离路线影响祝家庄可选部署，每场可直接采用推荐支援；终幕《三败高太尉》打停座船后即可收兵，也可继续封港凿船并亲押高俅回堂，结算可重看尾声、聚义录可回看各幕记录。
- 驻守新增 8 波固定试炼《梁山试炼·双滩告急》，侦报点击地名定位保留既有部队选中；跨幕「下一关」接入目标幕完整简报，新增战役任务旗与双兵营情境提示。
- 性能与音频工程升级：提前预载行走与大名府首战资源、后台化结算扫描（720p/1080p 开局 9/9 达标，最低连续一秒 101/111 帧）；完成 `8+2` 优先级音效通道与双情绪 BGM 工程底座（商业外部音频素材维持 `pending_external_supply`，运行时安全合成兜底）。
- 生产源码为 `bcfb0513`（`content_version`：`source-v1:1bf2d9043d21563d77bc4e8ff32cb9d69ca208f02d773a180cc84e0ed00e043f`，`SPLIT_ID`：`f9883eaa912ce31fcadc855011c1f22593c6c14446c5dae232d7b920499edbcf`）；原生 225 项、包内 1,764 项、旧档续玩 168 项通过。
- 正式分支 `default`、Windows Depot `5088121` 清单（`1851334167089631455`）、7 文件 SHA-256、SteamCMD 干净下载、本机客户端启动及四语公告（Event ID `737064457493022334`）均已回读核验（回滚基线 Build `27310426`）。

[更新详情](docs/STEAM_UPDATE_20261214.md) · [发布收据](qa/steam_release_20261214/release_27375730.json) · [四语公告](https://store.steampowered.com/news/app/5088120/view/737064457493022334)

## 2026-12-11 · Steam Windows Build 27310426

- 升级战役任务旗标（右键直接点击旗面派兵、旗圈办理进度与清晰编号高亮）与多幕战术交互：快活林任务栏可查看下家酒望效果并右键自选酒势，破绽反击提示与命中范围对齐；同步完善野猪林警戒/拦棍/撤离范围圈、江州撤离跟随与原地待命、祝家庄佯攻实际倒计时、连环马钩镰布阵预览、大名府内应头像退回与闻达倒计时、高太尉火船可见目标预览。
- 强化 RTS 与经典 30 波操作：新增经典 30 波来袭兵种与可点击定位的路线侦报，重排驻守战首屏入口；新增双击选同屏兵营、多兵营分派与 Shift 批量下单、Shift 全选闲置工人、工人交货后执行排队指令、小地图集结旗与资源点集结，以及工地显式「取消施工」防误拆。
- 完善主菜单、八幕舆图与梁山聚义录完整键盘导航，固定战前简报底部操作栏并修正自定义列表逐级返回；缩短八幕舆图首次打开及多幕出征/重试载入的长帧停顿，并优化密集交战与部分英雄首次出招的帧时表现。
- 兼容 Build `27290244` 的八幕战役中途档与经典 30 波存档（独立 Vulkan `18/18` 项、`253/253` 检查全绿，包内探针 `1,750/1,750 PASS`）；生产源码为 `75ad8ab3`（`content_version`：`source-v1:d40fc83a70f18b5a591a9b0c3b0244c978c1d732f952a1edfea627bce3a57059`，`SPLIT_ID`：`b05f6acb096198bbdff05ab806c183fa3f02a55dece7ddfb2688e566bb719438`）。
- 正式分支 `default`、Windows Depot `5088121` 清单（`2202650356560569256`）、7 文件 SHA-256、SteamCMD 干净下载、下载版 900 帧隔离启动冒烟及四语公告（Event ID `737064457493021364`）均已回读核验（回滚基线 Build `27290244`）。

[发布收据](qa/battle_entry_timing_20261116/windows_steam_release_27310426.json) · [四语公告](https://store.steampowered.com/news/app/5088120/view/737064457493021364)

## 2026-12-10 · Steam Windows Build 27290244

- 全八幕战役重塑上线，新增战前简报、三档难度、北宋水墨八幕路线舆图与纯展示型《梁山聚义录》，升级战后结算与失败降难重试。
- 保留既有章节通关记录与演义印；重塑前旧战役中途档提示「重新出征本幕」，Build `27252273` 经典 30 波旧档继续兼容；生产源码为 `1605051b`（`content_version`：`source-v1:a1bd96abf1eb533106ff13c98d548dab96c8a442c10ff183e970d5c18e90a43c`，`SPLIT_ID`：`4d6a2126fdf0604ceafc35a583a746a64d75084f1ce5c73f6b42b33df44c4453`）。
- 正式分支 `default`、Windows Depot `5088121` 清单（`5812992227439895222`）、7 文件 SHA-256、SteamCMD 干净下载、隔离启动冒烟及四语公告（Event ID `737064457493021202`）均已回读核验（回滚基线 Build `27252273`）。

[发布收据](qa/battle_entry_timing_20261116/windows_steam_release_27290244.json) · [四语公告](https://store.steampowered.com/news/app/5088120/view/737064457493021202)

## 2026-12-09 · Steam Windows Build 27252273

- 全部 30 项成就图标全面重绘为 60 枚独立北宋金漆水墨徽章（30 彩色解锁 + 30 玄铁灰锁定），游戏内成就面板与 Steam 社区（`stats` Rev 3）同步焕新。
- Steamworks 商店页（Store Rev 10）、30 项成就（`stats` Rev 2 / `common` Rev 9）与好友状态（`localization` Rev 3）全面补齐至 8 门语言。
- 兼容 Build `27250046` 创建的八章战役与经典 30 波存档；生产源码为 `bc2e91ed`（`content_version`：`source-v1:71327419c3dc4228b1eaae8c80d277d745dcdebcd6092836812d53d7fbc1822e`，`SPLIT_ID`：`0b922e2c737469171847460ad4997b791edb15011717f3e8ce65085f3fdebd59`），包内探针 `1,742/1,742 PASS`。
- 正式分支 `default`、Windows Depot `5088121` 清单（`7010446725003913873`）、7 文件 SHA-256、SteamCMD 干净下载、下载版离线 Vulkan 启动冒烟及四语公告（Event ID `708916870625886245`）均已回读核验（回滚基线 Build `27250046`）。

[四语公告](https://store.steampowered.com/news/app/5088120/view/708916870625886245)

## 2026-12-09 · Steam Windows Build 27250046

- 新增韩语（`ko`）、俄语（`ru`）、德语（`de`）、西班牙语（`es`）4 门全量语言包（每门 5,381 条，现共支持 8 种语言），并升级为清单驱动按需加载架构。
- 统一 8 语宽体布局与句末标点规范，修复西语主菜单全屏按钮右越界、俄／德语紧凑底栏按钮贴边及德语第二章标题折行，收口设置页、Steam 面板、驻守／1v1 选单及双编辑器的 `UITheme` 色板与 `Esc` 返回交互。
- Steam 好友状态（Rich Presence）同步支持全部 8 种语言（115/115 PASS）；兼容 Build `27231033` 创建的八章战役与经典 30 波存档（27 进程 `261/261 PASS`），独占 600 秒六入口 Vulkan 长测 37 次进出全绿（P95／P99 `14.223 / 14.594 ms`，0 警告）。
- 生产源码为 `48d0a2c2`（`content_version`：`source-v1:a72548fe50fc8e9fdf19d3c8c24475ba6e674622f72b6fb511340879364ca25e`，`SPLIT_ID`：`3e95335b84223765be47719be1e732e405f47eaa774cc42e84a159f2d7d9cd99`），包内探针 `1,742/1,742 PASS`。
- 正式分支 `default`、Windows Depot `5088121` 清单（`2135818665228629938`）、7 文件 SHA-256、SteamCMD 干净下载、下载版离线 Vulkan 启动冒烟及四语公告（Event ID `708916870625886232`）均已回读核验（回滚基线 Build `27231033`）。

[四语公告](https://store.steampowered.com/news/app/5088120/view/708916870625886232)

## 2026-12-08 · Steam Windows Build 27231033

- 第二章《江州劫法场》新增任务栏快捷按钮「选中 · 李逵与燕顺」，第八章《智取大名府》新增「选中 · 柴进与乐和」，均为纯选中与镜头定位并按战局给提示，操作权仍归玩家。
- 英雄头像栏新增桌面悬浮提示卡及阵亡祭坛复活倒计时金框；补齐顶部资源条、小地图与底部选区图标的四语悬浮提示，并修复 22 条新增词条的 `zh_CN`/`zh_TW` 键名。
- 优化进场共享地表贴图与技能特效缓存、大军团交战物理热路径（群体分离／索敌／寻路网格）、景物视野裁剪、鼠标悬停判定与 HUD 逐帧刷新（独占 600 秒六入口 Vulkan 长测 38 次进出全绿，P95／P99 `14.165 / 14.486 ms`）。
- 兼容 Build 26921663 创建的八章战役与经典 30 波存档（27 进程 `261/261 PASS`），生产源码为 `e9202c68`（`content_version`：`source-v1:54763f0c19cc5720380b8cb6b0566cec9c0fe60231d330f714d6b7839e25eab3`，`SPLIT_ID`：`004471a89ec9fb8af8c1b94f019311b9375a7823cadb5bf778a7001a3798f239`）。
- 正式分支 `default`、Windows Depot 5088121 清单（`8676499768117947517`）、7 文件 SHA-256、SteamCMD 干净下载、下载版离线启动冒烟及四语公告（Event ID `680768739393670674`）已回读核验。

[四语公告](https://store.steampowered.com/news/app/5088120/view/680768739393670674)

## 2026-11-25 · Steam Windows Build 26921663

- 黄泥冈支持一键派待令货车走北坡并保留已有指令；祝家庄结算支持比较正攻与内应的用时和伤员去向；三败高太尉选中火船时显示火攻范围。
- 兼容 Build 26918086 创建的八章战役与经典 30 波存档，生产源码为 `6c84c543`。
- 正式分支、Windows Depot 5088121 清单（`5048782531594136459`）、七文件哈希、干净下载、独立启动、账号统计与云档读取及四语公告已核验。

[发布收据](qa/battle_entry_timing_20261116/windows_steam_release_26921663.json) · [技术验收](qa/battle_entry_timing_20261116/windows_campaign_routes_6c84c543.json) · [四语公告](https://store.steampowered.com/news/app/5088120/view/680768104678031454)

## 2026-11-25 · Steam Windows Build 26918086

- 连环马任务栏新增「布阵 · 钩镰队」，支持左键拖动布置钩镰阵线（Esc 取消，保留 Alt+右键拖动）。
- 从已有战役存档续玩后，战败时支持「从检查点重试」恢复原存档槽位或「结束本局并查看结算」，关闭窗口后仍可继续原存档。
- 兼容 Build 26915924 的八章与经典 30 波存档，生产源码为 `3cb48869`。正式分支、七文件哈希、全新下载、独立离线启动及账号统计与云档读取已记录。

[发布收据](qa/battle_entry_timing_20261116/windows_steam_release_26918086.json)

## 2026-11-25 · Steam Windows Build 26915924

- 战斗加载界面支持取消按钮或 Esc 返回选关；加载超时改用单调时钟，超过 25 秒提示返回重试。
- Windows 战役支持跳过多页开场对白，并可从选关界面继续已有战斗；改善战役、驻守与 1v1 难度页键盘焦点，确认 1v1 难度后先显示加载提示。
- 祝家庄新增孙立绕北矿派遣和大营定位，连环马任务栏可选中钩镰队，三败高太尉任务栏可定位并选中已备好的火船。
- 兼容 Build 26873421 的八章旧档，生产源码为 `08d41e35`。正式分支、七文件哈希、干净下载、独立离线启动及四语公告已核验。

[发布收据](qa/battle_entry_timing_20261116/windows_steam_release_26915924.json) · [四语公告](https://store.steampowered.com/news/app/5088120/view/680768104678031405)

## 2026-11-24 · Steam Windows Build 26873421

- 为黄泥冈、野猪林、连环马、江州、祝家庄、大名府和高俅关加入装货、护送、撤离或战术快捷命令。
- 改善 Windows 冷启动和开场资源读取。兼容旧档恢复后，存档槽未变化即可直接再次保存退出。
- 正式分支、七文件、干净下载、成品启动和四语公告已回读。

[更新详情](docs/STEAM_UPDATE_20261124.md) · [发布收据](qa/steam_release_20261124/release_26873421.json) · [四语公告](https://store.steampowered.com/news/app/5088120/view/680767470935475624)

## 2026-11-18 · Steam Windows Build 26752476

- 更快显示出征和模式加载反馈。主菜单继续入口显示章名，野猪林补充首次右键移动提示。
- 改善兼容旧档续玩与再次保存。祝家庄增加撞车护卫和正门牵制，连环马增加钩镰手布阵，江州为救援与撤离增加前后章呼应。
- 正式分支、四语公告、服务器干净下载及真实 Steam 账号的续玩、结算与云档回读均已记录。

[发布收据](qa/steam_release_20261118/release_26752476.json) · [四语公告](https://store.steampowered.com/news/app/5088120/view/680767470935474309)

## 2026-11-18 · Steam Windows Build 26735223

- 八章加入兼容的战役中途保存与继续，调整部分任务提示、战场读取及结算。
- 正式分支、Windows Depot 和干净安装已核对。

[版本详情](docs/STEAM_UPDATE_20261118.md) · [Steam 下载收据](qa/steam_release_20261118/server_download_verified.json)

## 2026-11-17 · Steam Windows Build 26719792

- 增加 Windows 进场加载反馈与后台资源准备，更新八章中的任务定位、目标提示和战场反馈。

[版本详情](docs/STEAM_UPDATE_20261117.md) · [四语公告](https://store.steampowered.com/news/app/5088120/view/708914425087657030)

## 2026-10-28 · Steam Windows Build26260970

- 完善黄泥冈七辆原车、十一担财物的取车→推空车→装载→交付，以及倒地后幸存者接力和重复交付保护。
- 改善任务面板、队伍选择、多选指令栏、悬浮提示下Esc暂停和四语提示。
- 正式default、四语公告、全新下载／Steam库六文件哈希及实际客户端启动／退出已核验。完整战役续玩候选未采用，未重跑全量测试，人工整关通关未计通过。

[更新与验证范围](docs/STEAM_UPDATE_20261028.md) · [四语公开公告](https://store.steampowered.com/news/app/5088120/view/680765564125184330) · [最终交付收据](qa/steam_release_20261028/delivery_complete.json)

## 2026-10-20 · Steam Windows Build26048429

- 调整部分人物形象、兵器及技能图标，更新部分待机/行走/攻击/受击/倒地动作。
- 改善黄泥冈携车、货物与车轮表现，更新快活林酒肆/摊位/植被。
- 修正窄窗口技能栏及换选时旧控件残留。

[完整更新与实际验证范围](docs/STEAM_UPDATE_20261019.md) · [四语公开公告](https://steamcommunity.com/games/5088120/announcements/detail/669505296465397048) · [发布QA](qa/steam_release_20261019/README.md)

生产冻结来源0083b47a；后继主线提交补QA、候选保存与仓库文档，不改变已发布游戏包。完整战役续玩尚未开放，全库美术、完整流程、真人/性能/设备验收仍待完成。

## 2026-10-20 · 源码与仓库收尾

- 补齐主线合并、发布记录和首页当前状态。
- 精简六份入口文档，完整历史归档；清理有相同保留副本的重复缓存。[清理记录](qa/storage_cleanup_20261020/README.md)
- 原107个待提交文件已全部保存：81份资源导入配置、26份未采用候选工具/预览源码。[入库记录](qa/pending_source_sync_20261020/README.md)
- 整理首页、文档/QA导航、历史版本索引及协作/反馈入口。[仓库约定](docs/GITHUB_REPOSITORY.md)

## GitHub历史安装包

以下按2026-10-20 GitHub API实际回读整理，日期为平台记录的UTC发布日期。15个Release保留原附件与地址；**Android v2.0的Latest标识只针对这些GitHub Release，不表示当前Steam Windows版本。**

| GitHub Release | 发布日期（UTC） | 现有安装包平台 |
| --- | --- | --- |
| [v2.0](https://github.com/winterzh/Liangshan-Heroes/releases/tag/v2.0) | 2026-09-25 | Android |
| [v1.8](https://github.com/winterzh/Liangshan-Heroes/releases/tag/v1.8) | 2026-08-10 | Android / Windows / macOS |
| [v1.7](https://github.com/winterzh/Liangshan-Heroes/releases/tag/v1.7) | 2026-07-21 | Android / Windows / macOS |
| [v1.6](https://github.com/winterzh/Liangshan-Heroes/releases/tag/v1.6) | 2026-07-15 | Android / Windows / macOS |
| [v1.5.2](https://github.com/winterzh/Liangshan-Heroes/releases/tag/v1.5.2) | 2026-07-13 | Android / Windows / macOS |
| [v1.5](https://github.com/winterzh/Liangshan-Heroes/releases/tag/v1.5) | 2026-07-13 | Android / Windows / macOS |
| [v1.4.0](https://github.com/winterzh/Liangshan-Heroes/releases/tag/v1.4.0) | 2026-07-12 | Android |
| [v1.3.5](https://github.com/winterzh/Liangshan-Heroes/releases/tag/v1.3.5) | 2026-07-10 | Android / Windows / macOS |
| [v1.3.3](https://github.com/winterzh/Liangshan-Heroes/releases/tag/v1.3.3) | 2026-06-29 | Android / Windows / macOS |
| [v1.3.2](https://github.com/winterzh/Liangshan-Heroes/releases/tag/v1.3.2) | 2026-06-29 | Android / Windows / macOS |
| [v1.3](https://github.com/winterzh/Liangshan-Heroes/releases/tag/v1.3) | 2026-06-28 | Android / Windows / macOS |
| [v1.2](https://github.com/winterzh/Liangshan-Heroes/releases/tag/v1.2) | 2026-06-28 | Android / Windows / macOS |
| [v1.1.1](https://github.com/winterzh/Liangshan-Heroes/releases/tag/v1.1.1) | 2026-06-25 | Android / Windows / macOS |
| [v1.1](https://github.com/winterzh/Liangshan-Heroes/releases/tag/v1.1) | 2026-06-25 | Android / Windows / macOS |
| [v1.0](https://github.com/winterzh/Liangshan-Heroes/releases/tag/v1.0) | 2026-06-24 | Android / Windows / macOS |

## 标签与历史源码

仓库现有38个[版本标签](https://github.com/winterzh/Liangshan-Heroes/tags)，本次不移动、重打或删除。`v2.0.1`目前有源码标签，但未出现在上述Release列表，不能据标签宣称新的安装包已发布。当前开发源码从[main](https://github.com/winterzh/Liangshan-Heroes/tree/main)进入，历史全文和旧批次证据仍保留。
