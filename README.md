# 水浒英雄传：八幕战役

Liangshan Heroes · 基于 Godot 4.6.3 的水浒题材即时战略项目。

人物、兵器、服饰与剧情调整先核对《水浒传》百二十回本，具体动作编排、配色与招式数值属于游戏表现。**游戏已有发布版本，完整开发计划仍在进行。**

[Steam 正式版](https://store.steampowered.com/app/5088120/) · [当前进度](docs/PROJECT_STATUS.md) · [参与开发](CONTRIBUTING.md) · [任务列表](https://github.com/winterzh/Liangshan-Heroes/issues?q=is%3Aissue%20is%3Aopen%20label%3Atask) · [提交反馈](https://github.com/winterzh/Liangshan-Heroes/issues/new/choose) · [自动检查](https://github.com/winterzh/Liangshan-Heroes/actions/workflows/collaboration.yml)

## 协作开发

**日常开发和 PR 目标分支为 `codex/sync-20260905-stable`**。[查看开发分支](https://github.com/winterzh/Liangshan-Heroes/tree/codex/sync-20260905-stable) · [查看与 main 的差异](https://github.com/winterzh/Liangshan-Heroes/compare/main...codex/sync-20260905-stable)

| 协作环节 | 入口 |
| --- | --- |
| 第一次运行项目 | [轻量克隆、Godot 4.6.3 与启动步骤](CONTRIBUTING.md#2-在-windows-获取源码) |
| 找工作或分工 | [待认领](https://github.com/winterzh/Liangshan-Heroes/issues?q=is%3Aissue%20is%3Aopen%20label%3Atask%20no%3Aassignee) · [拆分新任务](https://github.com/winterzh/Liangshan-Heroes/issues/new?template=task.yml) · [美术缺口](docs/ART_COMPLETION_20260926.md) |
| 修改代码或资源 | [模块与验证入口](CONTRIBUTING.md#4-找到代码和验证入口) · [QA 导航](qa/README.md) |
| 提交或审查 | [提交步骤](CONTRIBUTING.md#5-提交与审查) · [待审 PR](https://github.com/winterzh/Liangshan-Heroes/pulls) · [分支与交接](docs/GITHUB_REPOSITORY.md) |

## Windows 正式版与主线进展

- **Steam 线上正式版（2026-12-15 · Build 27404859）**：战斗单位半身像补齐至 **164/164（100%）**，战斗弹道与命中特效重绘为 **32/32** 工笔水墨图集，英雄技能古铜云纹圆徽扩至 **156 项**，**26 名高频单位**升级真实四向五态动作（累计 `60/68`，余 8 单位待收尾）；同步上线 46 项技能说明数值勘误、图鉴检索与四向转台、战前简报与战中悬浮徽章、全库独立头像/成就 Mipmap 及八幕/经典驻守预载优化。详见[发布记录](docs/STEAM_UPDATE_20261215.md)、[项目总览](docs/PROJECT_STATUS.md)与[美术台账](docs/ART_COMPLETION_20260926.md)。
- **上一版基线（2026-12-14 · Build 27375730）**：[Windows 60 帧实测](docs/WINDOWS_PLAY_60_20261214.md)对比了八幕开局移动和镜头操作（720p/1080p 均 9/9 通过，最低连续一秒 101 / 111 帧）。另见[密集交战](docs/WINDOWS_UNIT_PERFORMANCE_20261214.md)、[早期八语与 32 组验收](docs/WINDOWS_CAMPAIGN_ACCEPTANCE_20261214.md)与[上一版发布记录](docs/STEAM_UPDATE_20261214.md)。

## 发布与源码

| 入口 | 版本与用途 |
| --- | --- |
| [Steam Windows](https://store.steampowered.com/app/5088120/) | 正式 Build **27404859**（Depot `5088121` 清单 `7219063074003571579`，源码基线 [51cf0db8](https://github.com/winterzh/Liangshan-Heroes/commit/51cf0db847e02c87f02296e7769fdf1e2e3c205a)）。[四语公告](https://store.steampowered.com/news/app/5088120/view/737064457493022731) · [发布收据](qa/steam_release_20261215/release_27404859.json) |
| [main](https://github.com/winterzh/Liangshan-Heroes/tree/main) · [开发分支](https://github.com/winterzh/Liangshan-Heroes/tree/codex/sync-20260905-stable) | Build `27404859` 对应的游戏生产源码已在 `main` 与 `codex/sync-20260905-stable`；发布收据与后续日常开发增量同步在 `codex/sync-20260905-stable`。 |
| [GitHub Releases](https://github.com/winterzh/Liangshan-Heroes/releases) | GitHub 历史安装包（最新附件为 Android `v2.0`），平台和版本见[更新记录](CHANGELOG.md)。 |

当前试玩入口为 Steam Windows 正式版 Build **27404859**。[试玩步骤](docs/PLAYTEST_CHECKLIST_20260906.md)

Windows「驻守战 → 双滩告急」与经典 30 波可在顶栏下方查看侦报。悬停路线查看兵种，点击地名定位，再右键调防。原先选中的士兵会保持选中。

Windows 战役多页开场可点「跳过对话」进入备战（自 Build 26915924 起已上线正式版）。回车每次继续一页，到备战后照常点「开战」。[操作验收记录](qa/battle_entry_timing_20261116/windows_dialogue_skip_04a227d6.json)

<details>
<summary>展开八幕战役玩法与出征支援（含终幕剧情）</summary>

## Windows 战役终幕与聚义录

守住忠义堂和宋江，击退三批水陆主力，打停高俅座船后即可收兵。也可以接着封港、凿船，把高俅亲自押抵堂前。岸军可一键接手押送。阮小七诱敌和押堂各自记功。

战报按这一局的去向接入尾声，回车翻页，Esc 跳过。结算页可重看本局尾声。聚义录按过往胜局列出可用支援，分列整幕演义印和目标数。有擒俘押堂记录时可重看亲押演出。

## Windows 战役第六、七幕

连环马开战前可让两名钩镰手埋伏北路，也能选已解锁的侧袭、换防或夹击。旗号显示马队从哪边来。草林里一人可以破链，平地让两人合力或派徐宁出手。教场合练可跳过。

大名府可以用“切换 · 内应与外军”找回上次选过的人。时迁举火后，趁箭楼停射让鲁智深或武松带队接应。错过火号仍能强攻南门。卢俊义和石秀都要活着出城。

## Windows 八幕战役前三幕

前三幕首玩和重玩都能直接出征。野猪林可以等解差举棍再现身，或先出手救林冲。黄泥冈可用酒计，也能集结强夺。七辆车装载十一担财物，推车人负伤后，其他空闲的七星好汉可以接手。快活林可沿途饮酒选酒势，也能直奔店门。蒋门神告饶后当场还店。

前三幕的战果会在后续关卡提供选择。江州可以调用晁盖聚众或分路乔装，祝家庄可以让林冲护阵。重打早先章节不需要先改动任何部署。

## Windows 八幕战役出征支援

江州起，战前简报显示本役部署。按回车即可出征。可选多种支援时，点「更换支援」，用方向键预览、回车选定，或按 Esc 放弃改选。返回简报后再按回车出征。已出征的手动选择会按当前玩家和关卡记住。重打本关与降难重试沿用刚才的支援，选择「调整支援」可重回简报。

首次直接选江州可用渡口接应，直接选祝家庄可用北矿先遣。江州胜利后可改用前营接应。若同一胜局在白龙庙会合，还能用故人探路。一次只用一项。续玩恢复之前的部署和剩余效果，旧版中途档在下一次新出征时才应用支援。详见[战役路线和奖励](docs/CAMPAIGN_ROUTES_20261213.md)。

</details>

## 文档与源码

| 你要做什么 | 入口 |
| --- | --- |
| 看目前做到哪里 | [项目总览](docs/PROJECT_STATUS.md) |
| 看接下来的工作 | [开发计划](docs/DEVELOPMENT_PLAN.md) |
| 看版本和更新记录 | [更新记录](CHANGELOG.md) |
| 下载源码、启动和换机 | [源码设置](docs/SOURCE_SETUP.md) |
| 查设计、实现和来源 | [文档导航](docs/README.md) |
| 查已验证范围、候选和失败记录 | [QA导航](qa/README.md) |
| 报问题或参与开发 | [Issues](https://github.com/winterzh/Liangshan-Heroes/issues/new/choose) · [协作说明](CONTRIBUTING.md) |

## 源码启动

使用 Godot **4.6.3**。在仓库根目录运行 `.\Play.cmd`，进入编辑器用 `.\Play.cmd -Mode editor`。引擎路径见[启动与导入](docs/SOURCE_SETUP.md#启动与导入)。Steam 安装包单独存放。

长期维护 `main`（主线）和 `codex/sync-20260905-stable`（开发同步）两个分支；提交时保留候选与生产的状态区别。分支、标签和Release说明见[仓库约定](docs/GITHUB_REPOSITORY.md)。历史文档见[归档记录](qa/storage_cleanup_20261020/README.md)。
