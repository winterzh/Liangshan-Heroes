# 项目目录索引

- [Windows 启动与战报检查](../qa/windows_transactions_20261215/README.md)记录云档接入和结算耗时、异常拦截及旧档复测。脚本入口见[换机说明](SOURCE_SETUP.md)。

## GitHub 协作入口

- [贡献指南](../CONTRIBUTING.md)列出首次检出、模块分工和验证步骤。[仓库约定](GITHUB_REPOSITORY.md)说明分支、任务认领和复测。
- [.github/ISSUE_TEMPLATE](../.github/ISSUE_TEMPLATE/) 存放问题、建议、开发任务表单及导航。[PR 模板](../.github/PULL_REQUEST_TEMPLATE.md)用于记录改动范围、证据与未测项。
- [.github/workflows](../.github/workflows/) 存放协作检查工作流。[.github/scripts](../.github/scripts/) 中的链接检查读取 Git 索引，支持稀疏检出。

## 2026-12-15 Steam Windows 正式版

- [发布记录](STEAM_UPDATE_20261215.md)和[验收目录](../qa/steam_release_20261215/README.md)记录 Build 27404859 的来源、服务器清单、四语公开公告与服务端隔离下载校验。

## 2026-12-14 全量美术补全资产索引

- `assets/characters/unit_portraits_20261214/`：11 枚补齐的战斗单位 `512×512` 北宋工笔半身像及 `.png.import`（实现非建筑战斗单位 `164/164` 100% 头像覆盖）。
- `assets/ui/skills_v2/`：全套 124 枚（本次新增 100 枚）`256×256` RGBA 宋代古铜云纹圆徽技能图标及 `.png.import`，经 `scripts/art_db.gd` `ART_ICON_PATHS` 映射至 156 项技能（覆盖全 8 幕战役可操控英雄及核心名将/官军主将）。
- `assets/fx_ability_projectiles.png` 与 `assets/fx_ability_impacts.png`：升级后的 `1024×1024` RGBA 4×4 宋代工笔水墨弹道与命中爆裂图集（`256×256`/格）。
- 完整记录见 [ART_COMPLETION_20260926.md](ART_COMPLETION_20260926.md) 与 [WORKLOG.md](WORKLOG.md)。

## 2026-12-14 Steam Windows 正式版

- [发布记录](STEAM_UPDATE_20261214.md)和[验收目录](../qa/steam_release_20261214/README.md)记录 Build 27375730 的来源、服务器清单、公开公告、下载与客户端检查。

## 2026-12-14 Windows 实战帧率

- [开局实测与结算](WINDOWS_PLAY_60_20261214.md)及[逐场数据](../qa/campaign_routes_20261213/play_60.json)记录滚动帧数、超时帧和负载差异。
- [运行入口](../tools/run_windows_campaign_entries.py)、[交互采样](../tools/windows_ui_acceptance_probe.gd)、[投影对照](../tools/windows_projection_qa.gd)和[网格检查](../tools/grid_build_qa.gd)。

## 2026-12-14 Windows 单位绘制与交战

- [性能复测](WINDOWS_UNIT_PERFORMANCE_20261214.md)及[脱敏数据](../qa/campaign_routes_20261213/unit_performance.json)记录密集交战、六场景长测、八幕出征和旧档检查。
- [成品对照](../tools/run_windows_unit_render_compare.py)与[画面探针](../tools/windows_unit_render_probe.gd)比较单位画面、批量阴影和固定姿态下的耗时。

## 2026-12-14 Windows 性能复测

- [性能记录](WINDOWS_PERFORMANCE_20261214.md)与[数据](../qa/campaign_routes_20261213/performance.json)区分标准长测、原生显示设置和压力对照。
- [图集比对脚本](../tools/run_windows_atlas_comparison.py)和[隔离探针](../tools/windows_atlas_residency_probe.gd)核对实际动作与纹理、提前退场及跨局复用。

## 2026-12-14 Windows 验收索引

- [八幕测试说明](WINDOWS_CAMPAIGN_ACCEPTANCE_20261214.md)包含关卡路线、跨进程续玩、操作时序和多轮长测。
- [冻结包数据](../qa/campaign_routes_20261213/windows.json)保留包与原始测试哈希、逐项数据及异常轮次。

## 2026-12-13 出征与重试

- `tools/run_windows_campaign_entries.py` 负责冻结包多次出征、首个命令和模式切换，`tools/windows_ui_acceptance_probe.gd` 记录时间与验证行为。
- [首包诊断](../qa/campaign_routes_20261213/entry_fix.json)包含合格试次、排除原因和改动后的源码复测。

## 2026-12-13 终幕

[scripts/campaign_epilogue.gd](../scripts/campaign_epilogue.gd) 管理尾声演出与跳过、重看。结算和记录归属原有战役模块。[终幕测试记录](../qa/campaign_routes_20261213/finale.json) 包含实战、动作边界和存读档。

## 2026-12-13 战术对照

[连环马与大名府](../qa/campaign_routes_20261213/maneuvers.json)记录路线、四种与五种支援效果、两进程读档比对。[实战记录脚本](../tools/campaign_route_measurement.gd) 记录事件、目标、首条发生变化的指令和阵亡单位。操作入口见 [SOURCE_SETUP.md](SOURCE_SETUP.md)。

## 2026-12-13 英雄关测试结果

`qa/campaign_routes_20261213/heroes.json` 对应野猪林、黄泥冈、快活林和隔幕战果。用例入口列在 [SOURCE_SETUP.md](SOURCE_SETUP.md)。

## 2026-12-13 Windows 出征与跨幕联动

战果资格见 `scripts/campaign_tactics.gd`。可用部署和推荐逻辑在 `scripts/campaign_support.gd`，简报控件在 `scripts/campaign_tactic_picker.gd`。真实出征、命令和存档测试从 `tools/run_campaign_sorties_qa.py` 进入。设计及关卡用例见[江州和祝家庄](CAMPAIGN_ROUTES_20261213.md)。

## 2026-12-13 战果记录与读档

`scripts/campaign_tactics.gd` 维护八幕目标版本、两类奖励及适用幕次。战役本地进度、结算事务、云档及聚义录复用同一份证据。入口见 [复验说明](SOURCE_SETUP.md) 和 [分项收据](../qa/campaign_routes_20261213/records.json)。

## 2026-12-13 八幕战果与支援

[路线、奖励及用例](CAMPAIGN_ROUTES_20261213.md)对应 [qa/campaign_routes_20261213](../qa/campaign_routes_20261213/) 内的分批记录。改动前的 Windows 存档、性能和 UI 基线见 [baseline.json](../qa/campaign_routes_20261213/baseline.json)。测试账号目录、运行包和截图不入库。

当前最新 Steam Windows 正式版为 Build `27310426`（[发布收据](../qa/battle_entry_timing_20261116/windows_steam_release_27310426.json)）。开发分支 `codex/sync-20260905-stable` 的 `D0 → D4` 冻结候选验收与 600 秒独占 Vulkan 长测收据见 [D3-A 验收收据](../qa/battle_entry_timing_20261116/windows_candidate_acceptance_d3a_20261212.json) 与 [D3-B 长测收据](../qa/battle_entry_timing_20261116/windows_vulkan_soak_d3b_20261212.json)；本周期新增核心模块包括 `scripts/battle_hint_policy.gd`（情境提示表现层）、`scripts/battle_audio_presenter.gd`（音频清单与变体装配）、`scripts/trial_challenges.gd`（《梁山试炼·双滩告急》8 波固定挑战）、`assets/audio/manifest.json` + [AUDIO_PROVENANCE.md](AUDIO_PROVENANCE.md)（音频授权清单与台账）、`tools/verify_save_origin_registry.py`（发版存档来源校验）及 `tools/verify_audio_provenance.py`（音频准入校验）。

历史 2026-11-24 Steam 发布目录、机器验收和公告入口见 [2026-11-24 发布目录](../qa/steam_release_20261124/README.md)。

当前 Windows 离线试玩包位于 D:/AI项目/水浒/Windows候选/20261124-ee9f29f5/。ZIP 含配套 EXE、PCK、运行库、许可、启动器和说明。 [开场读取与进场数据](../qa/battle_entry_timing_20261116/windows_opening_portrait_entry_ee9f29f5.json)

快活林操作验收包位于 D:/AI项目/水浒/Windows候选/20261123-94629f93/。ZIP 含发行文件、启动器和说明。 [Windows 验收收据](../qa/campaign_counter_window_20261116/windows_shop_handover_94629f93.json)

江州操作验收所用 Windows 候选包位于 D:/AI项目/水浒/Windows候选/20261123-201c2c5f/。单个 ZIP 含发行文件、启动器和说明，同目录的「PC试玩」可直接启动。 [Windows 验收收据](../qa/campaign_pursuit_20261116/windows_jiang_boarding_201c2c5f.json)

前一 Windows 离线试玩包存放位置为 D:/AI项目/水浒/Windows候选/20261123-cf173596/。单个 ZIP 含发行文件、启动器和说明，同目录的「PC试玩」可直接启动。 [Windows 验收收据](../qa/battle_entry_timing_20261116/windows_same_checkpoint_resave_cf173596.json)

前一候选 `cf173596` 的经典驻守完整 30 波收据位于 `qa/classic30_continue_20260909/`。 [Windows 经典驻守收据](../qa/classic30_continue_20260909/windows_full_cf173596.json)

大名府操作专项的 Windows 离线试玩包位于 D:/AI项目/水浒/Windows候选/20261123-5256f8d3/。单个 ZIP 含发行文件、启动器和试玩说明，同目录的「PC试玩」可直接启动。 [Windows 大名府验收](../qa/campaign_wounded_selection_20261116/windows_daming_evacuation_5256f8d3.json)

八章旧档整体验收的 Windows 离线试玩 ZIP 和构建收据位于 D:/AI项目/水浒/Windows候选/20261123-91ab70df/。同目录的「PC试玩」可直接启动。 [本地试玩与八章兼容收据](../qa/battle_entry_timing_20261116/windows_playtest_and_legacy_26752476_91ab70df.json)

早期 Windows 离线试玩包 94d1e9a6 位于 `D:/AI项目/水浒/Windows候选/20261123-94d1e9a6/PC试玩/`。同一候选根目录含六文件 ZIP 和构建收据。[离线试玩包记录](../qa/battle_entry_timing_20261116/windows_playtest_package_94d1e9a6.json)

祝家庄提示与战役旧档兼容的 Windows 本地试玩包位于 `D:/AI项目/水浒/Windows候选/20261119-64965098/`。六文件 ZIP 与构建收据在根目录，独立离线入口在「PC试玩」。

Build 26752476 的 Windows 离线试玩入口位于本机 `D:/AI项目/水浒/Windows候选/20261118-0f133709/PC试玩/`。目录含启动器、试玩说明及六个发行文件。[发布后安装和试玩收据](../qa/battle_entry_timing_20261116/windows_post_release_26752476.json)

Windows 本地候选 `ef991d10` 的六文件 ZIP 与构建收据在 `D:/AI项目/水浒/Windows候选/20261118-ef991d10/`。 [整合及干净解压记录](../qa/battle_entry_timing_20261116/windows_integrated_ef991d10.json)

2026-11-18 Steam Windows 上传记录位于 docs/STEAM_UPDATE_20261118.md，脱敏收据位于 qa/steam_release_20261118/。 [本批记录](STEAM_UPDATE_20261118.md)

[Android 触控离线验收包收据](../qa/android_controls_performance_20260925/android_touch_candidate_492e6437.json)位于 qa/android_controls_performance_20260925/，本机产物位于 D:/AI项目/水浒/Android验收/2026-11-17-492e6437/。

早期试玩启动器见 `tools/start_windows_playtest_492e6437.cmd`。91ab70df 的 ZIP 内置支持正常本地存读档的离线启动器。 [本地试玩短检](../qa/battle_entry_timing_20261116/windows_playtest_launcher_492e6437.json)

[Windows 修复候选的发版短检](../qa/battle_entry_timing_20261116/README.md#windows-修复候选的发版短检)收据及菜单探针在 qa/battle_entry_timing_20261116/。

[短篇两关 Windows 续玩](../qa/campaign_short_player_continue_20261117/README.md#windows-短篇续玩和快活林修复)的收据、旧包失败记录及快活林探针差异位于 qa/campaign_short_player_continue_20261117/。

[连环马 Windows 续玩收据](../qa/campaign_cavalry_escort_20261116/player_continue/windows_candidate_fa4084ff.json)及外部探针在 qa/campaign_cavalry_escort_20261116/player_continue/。

[江州分次登船 Windows 收据](../qa/campaign_pursuit_20261116/player_continue/windows_candidate_fa4084ff.json)及探针差异在 qa/campaign_pursuit_20261116/player_continue/。

[高俅关 Windows 续玩收据](../qa/campaign_fire_readiness_20261116/player_continue/windows_candidate_fa4084ff.json)及外部探针位于 qa/campaign_fire_readiness_20261116/player_continue/。

[大名府强攻续玩 Windows 编译包收据](../qa/campaign_wounded_selection_20261116/player_continue/windows_candidate_fa4084ff.json)及外部探针在 qa/campaign_wounded_selection_20261116/player_continue/。

[Windows 候选高俅关 600 秒性能收据](../qa/campaign_sustained_performance_20261116/windows_pack_fa4084ff.json)包含编译包、辅助脚本和原始逐帧报告 SHA-256。真人试玩沿用[试玩清单](PLAYTEST_CHECKLIST_20260906.md)。

[Windows 八章结算候选](../qa/battle_entry_localization_20261116/README.md#windows-八章战果候选)收据与探针在 qa/battle_entry_localization_20261116/。

[三章短篇结算战果](../qa/battle_entry_localization_20261116/README.md#三章短篇的结算战果)的探针和收据位于 qa/battle_entry_localization_20261116/short_route_debrief/。

[江州与高俅路线结算](../qa/battle_entry_localization_20261116/README.md#江州与高俅的路线结算)的四语运行探针及收据位于 qa/battle_entry_localization_20261116/route_debrief/。

[大名府结算战果](../qa/campaign_wounded_selection_20261116/README.md#大名府结算的路线战果)的定向探针与四语结果位于 qa/campaign_wounded_selection_20261116/route_debrief/。

[连环马两路结算战果](../qa/campaign_cavalry_escort_20261116/README.md#连环马的两路结算战果)的定向探针和四语报告位于 qa/campaign_cavalry_escort_20261116/lane_debrief/。

[Windows 战果与续玩布局收据](../qa/campaign_siege_20261116/windows_campaign_candidate_04c8876b.json)保存同包的自然内应、四语实际结算、两进程续玩和六文件指纹。

[祝家庄路线战果](../qa/campaign_siege_20261116/README.md#祝家庄结算的路线战果)的实际结算探针和四语检查记录位于 qa/campaign_siege_20261116/route_debrief/。

[原生读档布局收据](../qa/campaign_short_player_continue_20261117/native_entry_geometry.json)记录祝家庄任务栏组件与野猪林玩家存读档的布局和结果。

[Windows 战役整合收据](../qa/battle_entry_timing_20261116/windows_candidate_5acd8be2.json)保存原生启动、黄泥冈冷／热进场、八章准入、四语、野猪林续玩和六文件指纹。

[黄泥冈首屏头像量测](../qa/battle_entry_timing_20261116/huangnigang_opening_portrait_prefetch.json)保存原 Windows 编译包冷／热进入、源码两帧分段和英雄栏与对白的选图核对。

[Windows 出征优化候选收据](../qa/battle_entry_timing_20261116/windows_candidate_4cc25919.json)保存原生启动、编译包的三路进场、布景和角色匹配与六文件指纹。

[祝家庄开场布景量测](../qa/battle_entry_timing_20261116/zhu_opening_scenery_prefetch.json)包含搭建、环境和逐物件分段，以及原布景贴图的匹配结果。

[祝家庄开场帧收据](../qa/battle_entry_timing_20261116/zhu_opening_frame_prefetch.json)包含同发行包的绘制分段诊断、源码前后对照及黄泥冈和祝家庄原资源核对。

`qa/battle_entry_timing_20261116/surface_mask_ab/` 保存硬边遮罩优化的探针、数据和旧实现指纹。[对照](../qa/battle_entry_timing_20261116/README.md#地表遮罩硬边复用)

`windows_mode_switch_413b95bb.json` 记录 Windows 整合候选六次进入、返回和祝家庄独立挂载分段。[收据](../qa/battle_entry_timing_20261116/windows_mode_switch_413b95bb.json)

八章续玩与四语 Windows 整合候选 `413b95bb` 的导出、准入、词库与进场记录在 [`windows_candidate_413b95bb.json`](../qa/battle_entry_timing_20261116/windows_candidate_413b95bb.json)。

`qa/battle_entry_localization_20261116/daming_notices/` 保存大名府乔装、断援、撤离与失败结算四语验证。[记录](../qa/battle_entry_localization_20261116/README.md#大名府战报四语)

`qa/battle_entry_localization_20261116/rescue_naval/` 保存江州救援与高俅水战四语界面探针和收据。[记录](../qa/battle_entry_localization_20261116/README.md#江州与高俅界面四语)

`qa/campaign_cavalry_escort_20261116/lane_notices/` 保存连环马六条战报的四语探针与收据。[验证](../qa/campaign_cavalry_escort_20261116/README.md#两路战报四语)

Windows 随机驻守首帧优化候选 `e5bf9414` 的六文件校验及编译包前后对照记录在 [`windows_candidate_e5bf9414.json`](../qa/battle_entry_timing_20261116/windows_candidate_e5bf9414.json)。

Windows 八章续玩候选 `72952e43` 的导出、准入、进场和野猪林续玩记录在 [`windows_candidate_72952e43.json`](../qa/battle_entry_timing_20261116/windows_candidate_72952e43.json)。

`qa/campaign_short_player_continue_20261117/` 保存野猪林、黄泥冈与快活林玩家续玩的探针、公共验证逻辑和三个收据。[验证](../qa/campaign_short_player_continue_20261117/README.md)

`qa/campaign_pursuit_20261116/player_continue/` 保存江州玩家续玩探针和三进程收据，沿用 `menu_resume/` 的会合与登船实战驱动。[验证](../qa/campaign_pursuit_20261116/README.md#江州玩家续玩)

`qa/campaign_fire_readiness_20261116/player_continue/` 保存高俅玩家续玩探针和三进程收据，复用 `menu_resume/` 的原接俘路线。[验证](../qa/campaign_fire_readiness_20261116/README.md#高俅玩家续玩)

`qa/campaign_wounded_selection_20261116/player_continue/` 保存大名府玩家续玩的探针和三进程收据，复用 `menu_resume/` 的实战驱动。[验证](../qa/campaign_wounded_selection_20261116/README.md#大名府玩家续玩)

`qa/campaign_cavalry_escort_20261116/player_continue/` 包含连环马玩家续玩的菜单探针与三进程验证收据。[连环马验收](../qa/campaign_cavalry_escort_20261116/README.md#连环马玩家续玩)

[随机波次开战对照](../qa/battle_entry_timing_20261116/README.md#随机波次偏好保存与进场)位于 `qa/battle_entry_timing_20261116/random_prefs/`，包括可复用探针、对照结果与六文件候选回执。

[Windows 结算候选回执](../qa/campaign_siege_20261116/settlement_integration/windows_candidate_a51c3453.json)与原生包首次出征探针位于 `qa/campaign_siege_20261116/settlement_integration/`。

[战役结算源码整合](../qa/campaign_siege_20261116/README.md#战役结算源码整合)的启动故障探针、来源摘要与回执位于 `qa/campaign_siege_20261116/settlement_integration/`。

[历史 Steam 结算的离线启动](../qa/campaign_siege_20261116/README.md#历史-steam-结算的离线启动)的模拟 Steam 账号、离线重启与续传验证位于 `qa/campaign_siege_20261116/offline_credit_candidate/`。

[结算中断候选复验](../qa/campaign_siege_20261116/README.md#现行版本的结算中断候选)的来源摘要、三进程结果与受控探针位于 `qa/campaign_siege_20261116/current_settlement_candidate/`。

[Windows 续玩候选回执](../qa/campaign_siege_20261116/player_continue/windows_candidate_2115c08f.json)位于 `qa/campaign_siege_20261116/player_continue/`，记录本机候选的包身份和六文件摘要。

[祝家庄玩家续玩入口](../qa/campaign_siege_20261116/README.md#祝家庄玩家续玩入口)的隔离双进程探针与报告位于 `qa/campaign_siege_20261116/player_continue/`。

[从史诗驻守返回后的战役续玩](../qa/campaign_siege_20261116/README.md#从史诗驻守返回后的战役续玩)的菜单探针、报告和运行日志位于 `qa/campaign_siege_20261116/mode_return_resume/`。

[祝家庄触屏操作](../qa/campaign_siege_20261116/README.md#前营采金接应与撤离的触屏提示)的桌面触屏探针和报告位于 `qa/campaign_siege_20261116/touch_controls/`。

[教场阶段与触屏下钩](../qa/campaign_cavalry_escort_20261116/README.md#教场阶段与触屏下钩)的桌面触屏探针和报告位于 `qa/campaign_cavalry_escort_20261116/touch_drill/`。

[大名府夺门与开枷提示](../qa/campaign_coordination_20261116/README.md#火号后的夺门与开枷提示)的桌面触屏探针和报告在 `qa/campaign_coordination_20261116/touch_gate/`。

[高俅举火与双船撤离](../qa/campaign_fire_readiness_20261116/README.md#触屏举火与双船撤离)的桌面触屏探针与报告位于 `qa/campaign_fire_readiness_20261116/touch_withdrawal/`。

[江州登船提示](../qa/campaign_pursuit_20261116/README.md#登船点危险提示与触屏指令)的桌面触屏探针与报告位于 `qa/campaign_pursuit_20261116/boarding_controls/`。

[三个短篇的任务提示](../qa/battle_entry_timing_20261116/README.md#三个短篇的任务提示)的桌面触屏探针与报告位于 `qa/battle_entry_timing_20261116/short_chapter_controls/`。

[触屏任务旗标](../qa/battle_entry_timing_20261116/README.md#触屏任务旗标与提示)含野猪林触屏预览探针和报告，位于 `qa/battle_entry_timing_20261116/touch_mission/`。

[Windows 战役小修候选](../qa/battle_entry_timing_20261116/README.md#windows-战役小修候选)包含七入口计时、原生 EXE 三关短测和六文件摘要。

[黄泥冈重车落地后续玩](../qa/campaign_transport_groups_20261116/README.md#实战重车落地后续玩)的探针与报告位于 `qa/campaign_transport_groups_20261116/loaded_relay/`。

[黄泥冈载货伤亡实战](../qa/campaign_transport_groups_20261116/README.md#载货途中被击倒与原车接力)的实跑探针、修复前后报告位于 `qa/campaign_transport_groups_20261116/loaded_relay/`。

[黄泥冈掉车定位](../qa/campaign_transport_groups_20261116/README.md#重车掉落后的定位)沿用 `qa/campaign_transport_groups_20261116/loaded_relay/` 夹具，最新结果见 `guidance_report.json`。

[野猪林强救解缚续玩](../qa/campaign_escort_arrival_20261116/README.md#提前强救解缚途中续玩)记录北路之外的第二条续玩路线，探针和报告在同一 `menu_resume/` 目录。

[野猪林歇脚途中续玩](../qa/campaign_escort_arrival_20261116/README.md#歇脚途中保存与续玩)记录原队伍、行进中的歇脚指令和独立进程通关。探针与原件位于 `qa/campaign_escort_arrival_20261116/menu_resume/`。

[快活林反击续玩](../qa/campaign_counter_window_20261116/README.md#酒路反击窗口续玩)记录酒势、破绽与鸳鸯脚提示的保存恢复。

[黄泥冈强夺装货接力后续玩](../qa/campaign_transport_groups_20261116/README.md#强夺装货接力后续玩)保留原车载货存档、接力与交付回读。

[高俅押俘续玩](../qa/campaign_fire_readiness_20261116/README.md#张顺接俘后续玩)记录接俘存档、原船恢复、主码头交接和押堂。

[高俅举火后续玩](../qa/campaign_fire_readiness_20261116/README.md#内港举火后续玩)保留实战中的火区存档、原载船恢复和撤离结果。

[大名府强攻续玩](../qa/campaign_wounded_selection_20261116/README.md#强攻后分批撤离续玩)记录分批撤离的存档修复和续玩证据。

[大名府举火夺门后续玩](../qa/campaign_wounded_selection_20261116/README.md#举火夺门后续玩)保留独立保存、读档和撤离实战报告。

[2026-11-17 Steam Windows 更新](STEAM_UPDATE_20261117.md)含候选来源、正式更新状态、服务端六文件收据和四语公告稿。

[江州会合后续玩](../qa/campaign_pursuit_20261116/README.md#白龙庙会合后续玩)记录开船引用校验及独立进程读档。

[江州白龙庙会合进度](../qa/campaign_pursuit_20261116/README.md#白龙庙会合进度)含会合距离、四语和实战报告。

[继续上次战斗后台校验](../qa/battle_entry_timing_20261116/README.md#继续上次战斗后台校验)记录空档返回、工作线程接管和独立进程续玩。

[Windows 候选 d645e44f](../qa/battle_entry_timing_20261116/windows_candidate_d645e44f.json)含离线原生启动、编译包六入口和六文件摘要。

[Windows 战役提示整合候选收据](../qa/battle_entry_timing_20261116/windows_candidate_d8085327.json)包含正式可执行文件离线启动、编译包六入口和六文件摘要。

[祝家庄查看与四语定向记录](../qa/campaign_siege_20261116/scouting_hints/report.json)含实际点击、迷雾和英文窄窗。

[高俅开战前预警与定位证据](../qa/campaign_flagship_escort_20261116/wave_warnings/report.json)含四语、时点和两个表现层描述符。

[高俅撤离后失船证据](../qa/campaign_naval_recovery_20261116/late_escort_loss/report.json)含实战驾驶、原日志和结算结果。

[Windows 黄泥冈首帧候选收据](../qa/battle_entry_timing_20261116/windows_candidate_d05b01d0.json)包含正式可执行文件离线启动、编译包四类模式和六文件摘要。

[黄泥冈首帧收据](../qa/battle_entry_timing_20261116/huangnigang_opening_frames_f274ad5e.json)包含渲染边界、单位绘制回调和首帧资源回读。

[Windows 进场光标收据](../qa/battle_entry_timing_20261116/windows_battle_install_cpu_cursor_782e4c95.json)包含两类入口的分段、像素校验和释放结果。

[Windows 72 FPS 发行候选收据](../qa/battle_entry_timing_20261116/windows_candidate_88e03a75.json)包含正式可执行文件离线启动、编译包四入口和六文件摘要。

[Windows 72 FPS 30 分钟收据](../qa/battle_entry_timing_20261116/windows_campaign_menu_soak_88e03a75.json)含六路进出、完整分钟帧时、资源回收与原件摘要。[预热内存回放收据](../qa/battle_entry_timing_20261116/windows_campaign_menu_soak_warm_replay_88e03a75.json)覆盖两轮的原始样本。

[Windows 加载帧时收据](../qa/battle_entry_timing_20261116/windows_loading_frame_cap_826f13c2.json)含加载、场景安装、战斗和返回的分段数据，以及生产改动后两次菜单验证。

[Windows 候选四种入口](../qa/battle_entry_timing_20261116/windows_candidate_7bd1f0e5.json)在候选原生启动收据中附编译包身份、五次进出和四语加载数据。

[Windows Steam 候选交接](STEAM_CANDIDATE_20261117.md)记录上一正式 Build、候选材料和四语草案，另附 [Depot 文件指纹](../qa/battle_entry_timing_20261116/windows_steam_depot_7bd1f0e5.json)。

[Windows 候选 7bd1f0e5 收据](../qa/battle_entry_timing_20261116/windows_candidate_7bd1f0e5.json)含构建、独立原生启动、发行文件摘要及 EXE 内嵌包的八章与四语内容核对。

[源码身份清单组装收据](../qa/battle_entry_timing_20261116/source_manifest_assembly_4f32cd96.json)含两版三次进场、文件身份和路径复核。

[Windows 源码目录校验对照](../qa/battle_entry_timing_20261116/windows_source_path_scan_49293156.json)含前后两版的菜单进入计时、独立身份对比、路径判断及文件摘要。

[模式切换 30 分钟收据](../qa/battle_entry_timing_20261116/windows_campaign_menu_soak_089a10d8.json)含 Vulkan 逐分钟帧时、各模式释放情况及资源趋势。

[Windows 候选 7ef55d27 收据](../qa/battle_entry_timing_20261116/windows_candidate_7ef55d27.json)含构建和性能来源、独立启动与四个发行文件的摘要。

[高俅稳定分支十分钟](../qa/campaign_sustained_performance_20261116/stable_960c9408.json)含 `960c9408` 的逐分钟帧间隔、性能门槛与同探针对照。


[单位绘制复用收据](../qa/campaign_sustained_performance_20261116/unit_draw_route_reuse.json)含三关画面对照、16 组配对绘制耗时及文件指纹。

[高俅后半场分段收据](../qa/campaign_sustained_performance_20261116/late_battle_sections.json)含区间帧时、脚本耗时、原件和插桩还原前的源码指纹。

[高俅稳定分支十分钟](../qa/campaign_sustained_performance_20261116/stable_9f94f0f3.json)含 `9f94f0f3` 的逐分钟帧间隔、性能门槛与同探针对照。


[原生英文高俅关收据](../qa/battle_entry_timing_20261116/windows_native_level5_bd057018.json)含 bd057018 发行 EXE、日志及视口图的摘要和英文开场核对项。

[Windows 本地候选 bd057018 的收据](../qa/battle_entry_timing_20261116/windows_candidate_bd057018.json)含导出与启动步骤、发行文件指纹、四模式菜单和四语加载对照。

[首批攻防与战船预读收据](../qa/campaign_sustained_performance_20261116/first_wave_paired_sections.json)记录五组同进程配对、首次出兵回调和两条预读取图验证。


[高俅稳定分支十分钟](../qa/campaign_sustained_performance_20261116/stable_aed84d03.json)含 `aed84d03` 的逐分钟帧间隔、性能门槛与同探针对照。


[平坦地形高度复用](../qa/campaign_sustained_performance_20261116/flat_height_grid_samples.json)记录地图内外采样、格点数据更换验证和短测。


[布景迷雾格复用](../qa/campaign_sustained_performance_20261116/scenery_fog_probe_cells.json)记录七种视野状态、移动和净空验证、配对计时及短测。


[视野范围合并收据](../qa/campaign_sustained_performance_20261116/fog_sight_span_union.json)记录实际开局、400 个布局、短测和基线第 5、10 分钟的引擎监视数据。


[高俅稳定分支十分钟](../qa/campaign_sustained_performance_20261116/stable_560deef6.json)含 `560deef6` 的逐分钟帧间隔、性能门槛与同探针对照。


[普通单位美术跨帧收据](../qa/campaign_sustained_performance_20261116/battle_art_lookup.json)包含对照计时、夹具更正、跨帧缓存和服装边界的验证数据。


[战船贴图与方向](../qa/campaign_sustained_performance_20261116/ship_art_lookup.json)记录 180 组资源配对、实际绘制对照和首批交战的分段结果。


[高俅稳定分支十分钟](../qa/campaign_sustained_performance_20261116/stable_cc860253.json)含 `cc860253` 的逐分钟帧间隔、性能门槛与同探针对照。


[树冠遮挡筛选收据](../qa/campaign_sustained_performance_20261116/canopy_unit_partition.json)记录实际场景和生成布局的透明度对照及 55 秒样本。


[静止单位复用阴影坡面](../qa/campaign_sustained_performance_20261116/stationary_shadow_geometry.json)包含定点坡面计算次数、缓冲复核和标准退出证据。


[阴影缓冲写入](../qa/campaign_sustained_performance_20261116/unchanged_shadow_slots.json)记录原始和按变更提交的槽位次数、缓冲对照及 55 秒游戏样本。


[同帧单位资源查询](../qa/campaign_sustained_performance_20261116/frame_asset_lookup.json)含 24 组配对计时、画面资源合同和短测夹具的边界。


[高俅稳定分支十分钟](../qa/campaign_sustained_performance_20261116/stable_5bf2ba1e.json)含 `5bf2ba1e` 的逐分钟帧间隔、性能门槛与同探针对照。


[标签缓存与隐藏单位重绘](../qa/campaign_sustained_performance_20261116/cached_labels_hidden_redraw.json)记录四语像素、交替重复标签计时和修正前后的退出状态。


[高俅单位绘制对照](../qa/campaign_sustained_performance_20261116/unit_draw_work.json)包含共享防守轨迹、四语标签像素摘要及分段耗时。


[高俅水陆接战帧分段](../qa/campaign_sustained_performance_20261116/sustained_frame_splits.json)含真实回调累计、165 秒统计与慢帧字段。


[Windows 原生高俅关直达](../qa/battle_entry_timing_20261116/windows_native_level5_e3a752f9.json)包含候选 EXE、原生启动日志和视口的文件摘要。


[Windows 进场优化候选](../qa/battle_entry_timing_20261116/windows_candidate_e3a752f9.json)包含 `e3a752f9` 发行文件摘要、原生启动与四模式编译包收据。


[进场地表贴图后台读取](../qa/battle_entry_timing_20261116/battle_entry_surface_prefetch.json)记录高俅和经典驻守各三张贴图的实际路径、缓存与绑定时点。


[梁山门楼与地表材质](../qa/battle_entry_timing_20261116/gao_scenery_gate_and_coast.json)保存门楼材质调用、两轴门架和地表加载分段。


[梁山树木贴图校验](../qa/battle_entry_timing_20261116/gao_scenery_tree_calibration.json)含两次高俅进场阶段耗时、校准调用次数和同一布景摘要。


[高俅英雄栏头像预读测点](../qa/battle_entry_timing_20261116/gao_intro_roster_prefetch.json)含首次对白前后的引擎帧、脚本绘制回调和实渲头像路径。


[高俅首段对白测点](../qa/battle_entry_timing_20261116/gao_intro_first_page_prefetch.json)记录按钮回调、渲染帧及吴用立绘与行走资源的读取时点。


[高俅关持续帧耗时](../qa/campaign_sustained_performance_20261116/README.md)含两次 600 秒正常速度对照、逐分钟尾帧、实际水陆负载、战斗退出及迷雾、寻路、固定景物短测、慢帧读取追踪与行走和攻击动画后台读取对照。原始逐帧数据留在本机验证目录。


[快活林起手预警](../qa/campaign_counter_window_20261116/README.md#起手倒计时与冲撞警戒区)含实渲预警、冲撞碰撞范围和完全受阻的证据。

[黄泥冈载重货车接力](../qa/campaign_transport_groups_20261116/README.md#载重货车掉落与接力)含载重掉落、障碍同侧、实际右键和单车交付的检查原件。

[黄泥冈伤亡接力四语](../qa/campaign_transport_groups_20261116/README.md#伤亡接力报告四语)记录清空格式缓存后的四语互切，原件与探针同在 `loaded_relay/`。

[大名府夺门与撤离追兵](../qa/campaign_wounded_selection_20261116/README.md#夺门与撤离追兵)含有效主将、原追兵身份、倒计时及提前拦截的定向证据。

[连环马余骑定位](../qa/campaign_cavalry_escort_20261116/README.md#提前歼骑与余骑定位)含北路提前歼灭、提前破营后的余骑和正常胜利回调证据。

[祝家庄断援与开门验收](../qa/campaign_siege_20261116/README.md#断援与开门后的战场提示)含释放后的偏门、第一入口守军和实际付费补兵证据及复跑脚本。

[江州码头撤离反馈](../qa/campaign_pursuit_20261116/README.md#码头收队与岸上好汉)含撤离名单定向检查、白龙庙实际路线及复跑脚本。

[Windows 主菜单预读](../qa/battle_entry_timing_20261116/README.md#windows-主菜单预读)保存同模板诊断包进场样本、内容身份、按钮探针及源码版跨模式返回、高俅首道移动、首次选择分段及[技能图标缓存命中时点](../qa/battle_entry_timing_20261116/gao_skill_icon_prefetch.json)。

[举火后接应船损失](../qa/campaign_naval_recovery_20261116/README.md#举火后接应船损失)含原接应船自然沉没、撤离成果保留夹具及两条复跑脚本。

[内港举火实跑](../qa/campaign_fire_readiness_20261116/README.md#内港火点与举火读条) 含旧点采样、新点完整实跑及生产文件哈希。

[载船沉没后重新集结实跑](../qa/campaign_naval_recovery_20261116/README.md#载船沉没后重新集结并收兵) 含原船损失、正常付费队列、角色身份和结算证据。

[受损后返港实跑](../qa/campaign_naval_recovery_20261116/README.md#火攻受阻后返港收兵) 含实跑指令、事件、结算与复跑脚本。

[牢院交接验收](../qa/campaign_coordination_20261116/README.md#牢院放行与开枷交接) 保存四语任务、关卡状态断言和复跑探针。

[押俘收兵验收](../qa/campaign_flagship_escort_20261116/README.md#押俘进度与收兵结算) 含四语任务走向、两种收尾的定向断言与复跑探针。

出征卡顿的分段量测、原始 JSON 与复现脚本见[出征量测记录](../qa/battle_entry_timing_20261116/README.md)。

[连环马余骑提示原件](../qa/campaign_cavalry_escort_20261116/wave_status/) 含 960 像素宽显示、运行日志及收据。

[最新候选续玩证据](../qa/campaign_resume_current_20261116/evidence/current_stable_07df0d96/README.md#2026-11-16-最新候选的连环马续玩链通过)

[最新续玩候选导入记录](../qa/campaign_resume_current_20261116/evidence/current_stable_07df0d96/README.md) 含冷导入收据、内容身份和复建所用的脚本 UID。

[同档胜利与旧档拒绝原件](../qa/campaign_resume_current_20261116/evidence/protected_drill_candidate/ram_escort_terminal/)含全过程胜利、独立进程拒绝及来源核对收据。

[战役进场文案验收](../qa/battle_entry_localization_20261116/README.md) 记录四语新增范围与词库校验。进场停顿复现和量测计划见[开发计划](DEVELOPMENT_PLAN.md#2026-11-16-出征与模式进场卡顿)。

[Steam 2026-11-16 正式更新](STEAM_UPDATE_20261116.md) 与 [发布验收收据](../qa/steam_release_20261116/README.md) 记录 Build、服务端清单、客户端安装和四语公告。

[连环马反攻提示原件](../qa/campaign_cavalry_escort_20261116/counter_briefing/) 保存首次夹具编译失败与最终定向运行。

[连环马南路续玩原件](../qa/campaign_resume_current_20261116/evidence/protected_drill_candidate/south_approach/) 保存尾段回执、战斗日志与通过或失败的报告。

野猪林 [提前强救](../qa/campaign_escort_arrival_20261116/early_force/) 与快活林 [酒路](../qa/campaign_counter_window_20261116/wine_route/) 保存独立运行报告和输入摘要。

黄泥冈 [强夺接力原件](../qa/campaign_transport_groups_20261116/force_relay/) 保存时限中止与最终实跑。

[连环马英雄支援反攻](../qa/campaign_resume_current_20261116/evidence/protected_drill_candidate/counter_support_heroes/)保存实际日志、战报与宿主收据。

[江州解缚与撤离交接](../qa/campaign_pursuit_20261116/rescue_handoff/)保留定向报告、白龙庙实跑与实际输入哈希。

[连环马保车反攻](../qa/campaign_resume_current_20261116/evidence/protected_drill_candidate/rams_held_in_reserve/)保存实际日志、战报与宿主收据。

[高俅第二批进港](../qa/campaign_flagship_escort_20261116/second_wave_front/)保存前港目的地检查、引擎日志和夹具来源哈希。

[祝家庄强攻任务提示](../qa/campaign_siege_20261116/frontal_briefing/)保存任务交接检查、引擎日志、回执和源码哈希。

[祝家庄纯强攻核心胜利](../qa/campaign_siege_20261116/rush_economy_observation/)收录外营保全、押送伤亡和矿量占用的原始战报与收据。

[祝家庄前营金矿定位](../qa/campaign_siege_20261116/README.md#前营金矿定位)记录视野、采运分工、独立采矿指令和四语提示的定向验证。

[祝家庄实战撤离续玩](../qa/campaign_siege_20261116/README.md#实战撤离续玩)收录两个最初的保存失败、修复后的四进程原件与复跑探针。

[祝家庄菜单续玩与本地进度回读](../qa/campaign_siege_20261116/README.md#菜单续玩与本地进度回读)收录两个独立进程的实际按钮操作，以及前次胜利后已写盘的章节记录。

[祝家庄终局恢复候选](../qa/campaign_siege_20261116/README.md#终局恢复候选)记录合并来源、UID 补齐、冷导入和三个独立进程的结算中断证据。

[连环马器械预算复跑](../qa/campaign_resume_current_20261116/evidence/protected_drill_candidate/counter_budget_stall/)保存四轮反攻、补矿命令及同工人伐木命令记录。

[祝家庄分兵纯强攻](../qa/campaign_siege_20261116/rush_split_force/)保存实际来源哈希、战报、引擎日志和宿主回执。

[祝家庄快速强攻](../qa/campaign_siege_20261116/README.md#跳过外围的快速强攻)的 `rush_first_attempt/` 和 `rush_central_road/` 分别保留首跑与中路复跑原件。

[连环马原槽反攻](../qa/campaign_resume_current_20261116/evidence/protected_drill_candidate/east_flank_not_reached/)保存第二次攻营复跑的原始报告、日志和宿主回执，涵盖未触发侧翼的反攻失利。

[连环马诱骑采样](../qa/campaign_resume_current_20261116/evidence/protected_drill_candidate/)新增 lure_baseline 和 lure_staged，分别保存原走位失败和并行预走位实际完成教场的日志、采样与回执。


[教场修正候选来源与首段回执](../qa/campaign_resume_current_20261116/evidence/protected_drill_candidate/)保存输入变化、冷导入、策略预检和首个保存阶段，含下阶段未启动的占用记录。


[连环马续玩教场观察](../qa/campaign_resume_current_20261116/README.md)：observe_drill.py用原私有存档的独立副本复现，evidence/drill_observation收录路径拒绝、实际游戏采样及修正后的定向夹具报告。tools/lianhuanma_drill_test.gd临时报告写到 .godot/lianhuanma-drill-fixture。


[当前玩法与续玩整合候选](../qa/campaign_resume_current_20261116/README.md)：prepare.py负责新私有来源及首次冷导入；overlay.json与battle_merge.patch记录原26模块和当前Battle合并；workers/与workers.json保留原连环马四进程断言及普通指令策略，run_lianhuanma.py绑定新来源。evidence/first_import保留缺13份元数据的失败，evidence/current_cold保留修正后冷导入及完整来源清单；不含缓存、玩家档或二进制。


[高俅座船护航](../qa/campaign_flagship_escort_20261116/README.md)：tools/gao_flagship_escort_qa.gd继承gao_rts_play，runner分--fixture-only与--live-only；fixtures为14项/英文查看图，live为7项实际防守反攻及通知文字调整前源码。翻译来源assets/localization/campaign_flagship_escort.json。


[高俅火攻反馈与完整演义](../qa/campaign_fire_readiness_20261116/README.md)：tools/gao_fire_readiness_qa.gd继承gao_rts_play，runner支持--fixture-only或--live-only；fixtures保留初次显示问题，live保留翻译修正前实战来源，final_fixtures为最终14项与两张图。翻译来源assets/localization/campaign_fire_readiness.json。


[大名府伤员选择与双路线](../qa/campaign_wounded_selection_20261116/README.md)：tools/daming_wounded_qa.gd继承现有daming_rts_test；runner支持--fixture-only或--live-only --route signal/assault。combined保留首次夹具/举火，fixtures保留展开面板补拍，assault保留实际强攻；四语来源assets/localization/campaign_wounded_selection.json。


[连环马断援侧翼路线](../qa/campaign_cavalry_raid_20261116/README.md)包含两次未完成反攻与最终9项实际通关原件；复用tools/lianhuanma_escort_qa.gd和前批runner.py，参数--live-only --route raid，不重复定向夹具。


[连环马护军配合](../qa/campaign_cavalry_escort_20261116/README.md)：定向入口tools/lianhuanma_escort_qa.gd，正常防守路线复用tools/lianhuanma_rts_test.gd，三条翻译来源assets/localization/campaign_cavalry_escort.json。


[黄泥冈运输分组](../qa/campaign_transport_groups_20261116/README.md)包含定向夹具、七车十一担实际路线、失败记录和缓存修复证据。入口tools/campaign_transport_groups_qa.gd继承更新后的huangnigang_short_test实时路线；该旧工具的历史三货物boundaries未纳入本批。翻译来源assets/localization/campaign_transport_groups.json。


[本批来源与限定验证](../qa/campaign_naval_recovery_20261116/README.md)。定向入口`tools/gao_naval_recovery_qa.gd`，实际路线复用`tools/gao_rts_play.gd`；QA含fixtures/和live/两份运行器/原件，翻译来源`assets/localization/campaign_naval_recovery.json`。


[大名府内外接应](../qa/campaign_coordination_20261116/README.md)记录M4第二批及失败/最终原件；定向入口`tools/daming_coordination_qa.gd`复用既有渲染捕获，翻译来源`assets/localization/campaign_coordination.json`，六张实际截图在QA的`screens/`。


[江州两路搜索](../qa/campaign_pursuit_20261116/README.md)包含M4首批源码与分组/保存/实际营救证据；定向入口`tools/jiangzhou_pursuit_qa.gd`及`.tscn`，实际路线复用`tools/jiangzhou_rts_play.gd`，翻译来源`assets/localization/campaign_pursuit.json`。

[祝家庄内应实际路线](../qa/campaign_inside_20261116/README.md)绑定cd197b30；[连环马条件反馈](../qa/campaign_hooks_20261116/README.md)记录其后继HUD/关卡改动，入口`tools/lianhuanma_tactics_qa.gd`，翻译来源`assets/localization/campaign_hooks.json`，原始五图在该QA目录`screens/`。

[祝家庄入口增援与营救交接](../qa/campaign_siege_20261116/README.md)记录第二批M2实现与限定验证；关卡仍在`level3_zhujiazhuang_rts.gd`，新增翻译来源`assets/localization/campaign_siege.json`，复用小队定向检查入口。

[八章后续路线图](CAMPAIGN_ROADMAP_20261116.md)记录2026-11-16确认范围、阶段、逐章合同与少测试原则。公共无状态小队指令位于`scripts/campaign_squad_orders.gd`；祝家庄持有其可保存状态。定向检查入口为`tools/campaign_squad_orders_qa.gd`，翻译来源为`assets/localization/campaign_tactics.json`。

[小队与侦察专项](../qa/campaign_squad_20261116/README.md)保留限定结果、来源摘要和失败记录；场景入口为`tools/campaign_squad_orders_qa.tscn`，隔离复跑包装器为`tools/run_campaign_squad_qa.py`。

[战役阶段任务提示专项](../qa/campaign_briefing_20261113/README.md)记录连环马阶段和地图定位、江州解缚、四语提示的集中 Godot 检查。

## 生成副本自动清理（2026-11-02）

[保留规则](GENERATED_ARTIFACT_RETENTION.md)说明最新有效版、开发依赖保护、当前用户启动项和安全退役；实现为`tools/generated_artifact_retention.py`、`tools/artifact_retirement_windows.py`及安装脚本。验证见[专项](../qa/generated_artifact_retention_20261102/README.md)，本机大清单/日志位于被忽略的`.godot/artifact_retention/`。

## 当前文档入口

| 用途 | 文件 |
| --- | --- |
| 仓库首页 | [README](../README.md) |
| 版本、交付范围与剩余工作 | [项目总览](PROJECT_STATUS.md) |
| 后续顺序与完整验收条件 | [开发计划](DEVELOPMENT_PLAN.md) |
| 启动、换机、共享引擎与源码同步 | [源码设置](SOURCE_SETUP.md) |
| 按批次记录完成事项 | [开发日志](WORKLOG.md) |
| 本轮重复缓存清理与恢复 | [清理收据与恢复器](../qa/storage_cleanup_20261027/README.md) |
| 10月27日取消全量测试及27个进程结果 | [停止原件](../qa/campaign_progress_recovery_20261026/daming_continue_candidate/evidence/negative_user_stop_20261027_183950/README.md)、[等待预算重规划原件](../qa/campaign_progress_recovery_20261026/daming_continue_candidate/evidence/negative_budget_cancel_20261027_175238/README.md) |
| 10月30日提示布局开销 | [同场景旧模块/新算法对比](../qa/caption_layout_cost_20261030/README.md) · 45组布局一致/173项/6图，密集中位降21% |
| 10月30日剧情状态标签 | [原人物/普通押队状态避让](../qa/story_captions_20261030/README.md) · 735项/11图；拥挤布局开销待优化 |
| 10月30日枣车四向准备 | [网页编辑参考与接图要求](../qa/jujube_cart_fourview_20261030/README.md) · 无新图/未采用 |
| 10月30日人物标签避让 | [人物/车辆共享布局](../qa/person_captions_20261030/README.md) · 四语/暂停/窄窗容量与原选择补验 |
| 10月30日原车跟随/轮角接力 | [原车跟随与轮角接力](../qa/cart_follow_relay_20261030/README.md) · 通行限界/真实死亡接力/旧缓存对照 |
| 10月30日公孙胜相位配准 | [公孙胜相位配准](../qa/gongsun_grip_registration_20261030/README.md) · 固定身体比例/握持点、原参数对照 |
| 10月30日已交付车辆提示 | [已交付车辆提示](../qa/cart_captions_20261030/README.md) · 按需显示/四语/暂停/布局专项 |
| 10月30日推车松手衔接 | [七人四向/地形/真实掉车接力专项](../qa/cart_handoff_20261030/README.md) |
| 10月30日其余三人分层 | [公孙胜/阮小二/阮小五原图及运行专项](../qa/remaining_carriers_layered_20261030/README.md) |
| 10月30日刘唐人物分层 | [刘唐原图/资源/实际关卡专项](../qa/liu_tang_layered_20261030/README.md) |
| 10月30日推车开发与针对性验证 | [三人分层轮转与下一步提示](../qa/transport_visuals_20261030/README.md) |
| 本次已交付Steam更新 | [10月28日Build26260970](STEAM_UPDATE_20261028.md)、[发布验收原件](../qa/steam_release_20261028/README.md) |
| 上次已交付Steam更新 | [10月20日更新](STEAM_UPDATE_20261019.md) |
| Steam交付步骤 | [发布指南](STEAM_RELEASE_GUIDE.md) |
| 美术缺口与来源 | [全量美术台账](ART_COMPLETION_20260926.md)及各人物/场景实现说明 |
| 入口文档历史与本次清理 | [QA及恢复说明](../qa/storage_cleanup_20261020/README.md) |

## 运行与资源目录

| 位置 | 用途 |
| --- | --- |
| `project.godot`、`Play.cmd` | Godot工程及本机启动器 |
| `scripts/`、`scenes/`、`assets/` | 运行代码、场景、正式资源及必要来源链 |
| `native/`、`vendor/` | 原生接口、第三方依赖与许可 |
| `tools/` | 构建、检查及受控执行工具 |
| `docs/` | 当前入口及人物/场景/玩法等专题说明 |
| `qa/` | 实际检查、失败记录、候选和来源证据；存在文件不代表已采用 |
| `marketing/` | 平台说明与宣传材料 |
| `.godot/`、`build/`、`scratchpad/` | 本地缓存/产物/临时资料，不据此同步全部文件 |
| `D:/AI项目/水浒/历史资料`、`归档` | 历史材料和可恢复归档 |

## 本批索引与新增规则

`qa/campaign_progress_recovery_20261026/daming_continue_candidate/`：基于941c的Session/Core/UnitContract三脚本候选、精确diff和来源；补章节定义装配与严格单囚安全撤离；`integration_941/`为只替三个已有文件的新冻结准备器，默认34项轻量来源检查；新3365完整准备及独立导入已完成；`evidence/full_freeze_20261027_063133/`为紧凑原件及旧来源SHA引用，`tests/daming_flow/`与`run_daming_flow.py`为五GD已原生加载、八进程尚未运行的双角色工具，实际资格集中在`VALIDATION.md`。

`qa/campaign_progress_recovery_20261026/recovery_readset_candidate/`：只对原Slot启用的严格读集优化候选、固定d7来源的新工程准备器、原Flow适配器与原生替换专项；768b6e59已导入，真实保存/恢复两案88项及12类异常/旧4MB副本285项通过。`VALIDATION.md`维护当前资格，创建时来源清单和工具README保持原字节，未采用生产。

`qa/campaign_progress_recovery_20261026/continue_binding_candidate/tests/classic_recovery_timing/`为原档只读、隔离副本原API计时工具；`evidence/classic_recovery_timing_20261027_031418/`保留15项诊断检查、原始来源/日志与文件不变证据，首次inspect超时，未执行恢复。

`qa/lianhuanma_resume_20261026/`：连环马自然付费训练、同槽同token三进程接续的外部驱动、执行器、成功及失败收据；私有存档与运行缓存留本机，100项只属于内部活动期专项。新的事务集成图在该目录。

`qa/campaign_progress_recovery_20261026/`：重基14文件候选、新context生命周期的135项训练证据、自然终局/重启旧槽拒绝1364项成功与首轮失败；`rebased_candidate/`尚未采用生产，`handoff_candidate/`的23c源码已通过99项模型、尾账/纠正回归、13阶段真实文件专项（含两类预期拒绝）及黄泥冈1386项；同源经典30波六进程443项也已通过。`store_protocol_candidate/`为仅替Store的后继候选和独立原生工具，修复唯一目录释放与首次重试CAS冲突，已另冻导入，14项模型及23进程/370项真实文件专项符合预期，延迟写入首批暴露外部PID判死问题，须先修统一恢复准入，尚无完整恢复或生产资格。当前资格见[本批README](../qa/campaign_progress_recovery_20261026/README.md)。

`qa/huangnigang_production_20261020/`：当前七车十一担生产接入、真实路线和内部冷恢复驱动；源码快照、导出程序及原始运行日志存于被忽略的`.godot`同名批次目录。隔离用户目录使用同盘短路径`D:/CodexQA/hngp/<唯一标识>`，具体位置见每次收据；完成证据以本批README为准。

`qa/storage_cleanup_20261020/`记录六份入口文档归档、哈希、重复缓存映射、实际删除流水和保护后验。10月19日旧缓存清理见[原记录](../qa/storage_cleanup_20261019/README.md)，本次Steam交付见[发布QA](../qa/steam_release_20261019/README.md)。

每类信息只维护一个当前入口，其他文档用链接引用；旧批次PID、命令和状态留对应QA，不再六处复制同一段过程日志。新增实现与QA目录后更新本索引，保留原图/提示/父图/原著依据/失败记录。候选与生产、源码同步与平台交付分别说明。

[历史全文与恢复说明](../qa/storage_cleanup_20261020/README.md)含整理前完整3,509行索引；旧来源清单绝对路径不批量改写。

## 2026-10-20 待提交来源入库

- `qa/pending_source_sync_20261020/`：原107个文件清单、SHA与只读检查。
- [公孙胜原型](../qa/gongsun_sheng_mounted_draw_20261019/README.md)：补齐剑臂与rig_v1/v2/v3候选源码。
- [杨林连续腿预览](../qa/yang_lin_continuous_leg_preview_20261019/README.md)：补齐构建/诊断/HTML/JS，候选未采用。

## GitHub导航与协作文件

- [CHANGELOG](../CHANGELOG.md)：Steam更新及15个历史GitHub Release索引。
- [CONTRIBUTING](../CONTRIBUTING.md)：协作与反馈入口。
- [docs导航](README.md)、[QA导航](../qa/README.md)：当前文档与证据分工。
- [仓库约定](GITHUB_REPOSITORY.md)：两个分支、38个标签、Release与管理员字段。
- `qa/github_organization_20261020/`：本次平台快照与整理检查。

## 2026-10-26 历史测试快照

`qa/storage_cleanup_20261026/` 保存54个旧project的归档索引、逐文件清单、SHA校验、保护结果和恢复工具；本机ZIP位于外层`归档/`，不入Git。旧批次原目录保留恢复提示及原有`.godot`，需要复验时先按[恢复说明](../qa/storage_cleanup_20261026/README.md)还原对应快照。

## 2026-10-26 第二轮与失效归档入口

`qa/storage_cleanup_20261026_round2/`：三个旧project的重复文件->当前保留文件/Git blob映射、独有文件索引、恢复器和保护检查。上一轮ZIP及9月7日7z已在其他聊天按用户要求删除，旧QA顶部已有现状提示；最新入口见[第二轮说明](../qa/storage_cleanup_20261026_round2/README.md)。

## 2026-10-26 战役奖励交接候选与故障证据

`qa/campaign_progress_recovery_20261026/process_liveness_candidate/`：独立C# Windows进程查询helper、Godot三态适配器和构建/模型/原生组件证据。已有13例helper、22项模型、49项Godot组件及独立19项超时检查通过；exe在忽略产物中，后继Store恢复准入另验。

`qa/campaign_progress_recovery_20261026/live_owner_candidate_tests/`：真实双进程活写者保护驱动；f6ef基线已复现活锁误清理，原始证据见同级`evidence/live_owner_baseline_20261026_234140/`。诊断成功不等于修复通过。

`qa/campaign_progress_recovery_20261026/process_liveness_integration_candidate/`：base/Steam Store、进程级manager和oracle v2的独立恢复候选、来源清单及专项验证；资格以该目录实测收据为准，未采用生产。

`qa/campaign_progress_recovery_20261026/prepare_liveness.py`：23脚本及固定native helper的独立冻结入口；默认预检，`--prepare`只创建新的私有工程，不启动引擎或改生产。导入和运行需另占共享通道。

`qa/campaign_progress_recovery_20261026/handoff_candidate/`：20文件独立候选、精确清单、模型/尾账回归/真实I/O/经典30波外部驱动及后继恢复协议设计。`evidence/` 保留每版来源、原始失败和成功worker收据；`generated_uids/` 是绑定冻结身份的少量文本证据，不能作为普通缓存忽略。当前范围和未验证门槛以[候选说明](../qa/campaign_progress_recovery_20261026/handoff_candidate/README.md)为准。

`qa/campaign_progress_recovery_20261026/tests/lianhuanma/`与`run_lianhuanma_terminal.py`：实际菜单/Flow的四进程自然胜利驱动，独立绑定当前20文件候选；只读身份预检通过，尚未编译或原生验收。使用方式及不授予的资格见[执行器说明](../qa/campaign_progress_recovery_20261026/tests/lianhuanma/README.md)。

`qa/campaign_progress_recovery_20261026/tests/lianhuanma_loss/`与`run_lianhuanma_loss.py`：真实Flow自然失败三进程代码，尚未原生运行。`evidence/store_protocol_io_20261026_220853/`保存23进程/370项已退出前提的真实文件证据；`store_delayed_first_failed_20261026_223919/`及`process_liveness_api_20261026_225300/`保留外部PID判断失败、最小原生API复现和官方来源。

## 2026-10-27 存档恢复与交错专项

`qa/campaign_progress_recovery_20261026/process_liveness_integration_candidate/tests/io_v2/`：严格23脚本＋helper的独立执行适配；23进程370项文件故障、4进程129项延迟写入已通过。原始输入、宿主、断点、helper JSON与逐文件SHA分别保存在 [文件专项](../qa/campaign_progress_recovery_20261026/evidence/liveness_io_v2_20261027_003556/README.md)、[交错专项](../qa/campaign_progress_recovery_20261026/evidence/liveness_delayed_v2_20261027_010849/README.md)，合成账号目录、exe与缓存留本机。半pending拒绝与成功恢复分别记录，不授全战役或SDK资格。

## 2026-10-27 继续入口三脚本候选

`evidence/classic_recovery_baseline_20261027_022930/`保存旧源两案82项缺陷复现；`evidence/classic_recovery_fixed_partial_20261027_023731/`保存新源pending成功/record超时、实际helper查询和完整失败输入。均位于`qa/campaign_progress_recovery_20261026/`，后者整体未通过。

`qa/campaign_progress_recovery_20261026/gaoqiu_continue_candidate/`保存高俅章节runtime单文件候选、相对d7差异和13项来源；`integration_768/`准备器已创建941c4786完整冻结并独立导入。`tests/gaoqiu_training/`及`run_gaoqiu_training.py`为三进程正常造船续玩工具；`tests/gaoqiu_loss/`及`run_gaoqiu_loss.py`为已通过三进程200项的自然失败/终局拒槽工具；`evidence/full_freeze_20261027_050851/`保留准备/导入原件，`evidence/training_complete_20261027_052101/`保留实际造船三进程190项原件；`evidence/loss_complete_20261027_054801/`保留自然失败200项原件；`tests/gaoqiu_terminal/`为核心胜利四进程工具，首次语法失败、`terminal_load_check_20261027_061546/`加载检查与`terminal_wave_failure_20261027_061644/`首次策略失败分别保留，完整玩法仍待验证。当前资格统一见该目录`VALIDATION.md`，未采用生产。

`evidence/lianhuanma_victory_20261027_014835/`与`evidence/lianhuanma_loss_20261027_020834/`分别保存当前d7源自然胜利345项、自然失败205项原件、来源映射与SHA清单。`continue_binding_candidate/tests/classic_recovery/`是独立的中断保存源码分支诊断工具，初始私有gate与公开入口资格分开，实际结果统一见下方VALIDATION。以上路径均相对`qa/campaign_progress_recovery_20261026/`。

qa/campaign_progress_recovery_20261026/continue_binding_candidate/：Flow/Session/本地生命周期修复、新独立冻结准备器、baseline/fixed真实磁盘模型及来源。当前资格集中于 [VALIDATION](../qa/campaign_progress_recovery_20261026/continue_binding_candidate/VALIDATION.md)，原README与source_manifest保持准备时字节；新增分支诊断工具未运行时仍不得当公开入口验收。

`qa/campaign_progress_recovery_20261026/daming_continue_candidate/evidence/flow_load_20261027_065614/`保留五GD原生加载原件；`evidence/fixture_model_20261027/`保留A闭合原件留存的53项隔离模型。`tests/daming_flow/fixture_freeze.py`只冻结已退出A的两份原件，后续只pin副本；未复制业务存档至Git。高俅`terminal_guard_failure_20261027_064112/`和`terminal_focus_load_20261027_070450/`分别保留纯H实跑失败与点目标策略加载证据。

`qa/campaign_progress_recovery_20261026/projectile_filter_candidate/`保存正常箭矢MIP过滤与Graph合同的最小修复、组件工具、无缓存完整准备/首次冷导入器，以及仅更新准入的新高俅复跑宿主。`VALIDATION.md`记录当前边界。大名府`tests/daming_negative_v2/`只包含52负例的准入与规划草案，完整负例执行循环尚未实现；`evidence/flow_first_failure_20261027_072035/`保留首轮A/B通过、C伤员阵亡的失败原件，业务存档载荷留本机。

大名府`evidence/flow_escort_load_20261027_080320/`保留新护送策略五GD独立加载的32命名pins；新统一源宿主位于`projectile_filter_candidate/run_daming_flow.py`及`tests/daming_replay/`，只改26+1/cold准入，尚无新实跑结果。
新统一源完整准备与首次冷导入原件：`qa/campaign_progress_recovery_20261026/projectile_filter_candidate/evidence/full_freeze_20261027_075456/`，只授该源准备和冷导入资格。

新52执行代码及8GD加载清单：`daming_continue_candidate/tests/daming_negative_v2/`；加载原件：同候选`evidence/negative_load_20261027_084545/`。高俅b22失败原件：`projectile_filter_candidate/evidence/terminal_toggle_failure_20261027_081838/`。以上均位于`qa/campaign_progress_recovery_20261026/`下。

高俅真实Viewport toggle修订加载原件：`qa/campaign_progress_recovery_20261026/projectile_filter_candidate/evidence/terminal_toggle_load_20261027_090855/`。

原19类故障当前协议适配：`qa/campaign_progress_recovery_20261026/projectile_filter_candidate/tests/persistence19/`保留19案映射、GD worker、只读默认计划、真实9／12协议证明和19进程宿主。当前19个独立进程／566项组件矩阵已通过；原失败和协议证明仍单独保留。[矩阵原件](../qa/campaign_progress_recovery_20261026/projectile_filter_candidate/evidence/persistence19_matrix_20261027_103731/README.md)为99文件紧凑归档，当前资格以专属VALIDATION为准。

高俅完整胜利416项原件：`qa/campaign_progress_recovery_20261026/projectile_filter_candidate/evidence/terminal_core_success_20261027_091102/`。外部七GD加载的seed冲突失败及最小修正：同候选`evidence/tools_load_seed_failure_20261027_094230/`；原19工具当前资格见`tests/persistence19/VALIDATION.md`。

大名府双路线部分结果原件：`qa/campaign_progress_recovery_20261026/daming_continue_candidate/evidence/flow_escort_partial_20261027_094353/`。原七GD修正后加载：同QA下`projectile_filter_candidate/evidence/tools_load_complete_20261027_101643/`；真实保存／取消／文件占用重试三进程外部工具：`projectile_filter_candidate/tests/ui_save_retry/`。

`projectile_filter_candidate/evidence/persistence19_protocol_20261027_101914/`为实际9／12故障证明60项原件；`ui_save_retry_load_20261027_102958/`与`guard_margin_load_20261027_103329/`为对应外部GD加载原件，均位于同候选evidence下。A修订后实际三进程216项已通过；新大名府双角色八流程未完成，加载不授实际流程资格。

`qa/campaign_progress_recovery_20261026/projectile_filter_candidate/tests/ui_config_retry/`与`tests/ui_startup_retry/`分别为B1设置重试、B2启动恢复重试工具，B1修订后实际两进程406项通过，B2实际三进程387项通过，各自VALIDATION维护当前资格。三GD纯加载原件位于同候选`evidence/ui_config_retry_load_20261027_111841/`（36运行pins）与`evidence/ui_startup_retry_load_20261027_111956/`（40运行pins）；均未实例化worker。

`qa/campaign_progress_recovery_20261026/projectile_filter_candidate/tests/ui_terminal_retry/`：自然核心终局四进程的6GD、宿主、契约与来源，新C不继承旧高俅416项；原六GD已加载，首跑宿主末阶段取证失败原件保留；Python宿主修正后新profile四进程737项完整通过。`evidence/ui_save_retry_breakpoint_failure_20261027_112148/`、`ui_config_retry_codec_failure_20261027_113510/`分别保存两次未完成首跑；`ui_save_retry_rearm_load_20261027_114727/`保存A修订加载，`config_active_key_probe_20261027_114911/`保存StringName语言模型与原Codec结果，均位于同候选evidence下。模型、加载与完整UI链分开记资格，业务载荷与host blocker不入Git。


`projectile_filter_candidate/evidence/ui_retry_tools_load_20261027_121008/`保留B1/B2/C修订组合12GD原生加载原件：129运行pins、62文件，实际流程资格仍分别维护于各工具VALIDATION。


`projectile_filter_candidate/evidence/ui_save_retry_complete_20261027_115057/`保存修订后A三进程216项完整原件与来源引用：31文件，864运行pins；其旧失败档继续保留。


`qa/campaign_progress_recovery_20261026/projectile_filter_candidate/tests/ui_release_fault_model/`保存D永久时钟故障下的真实RetryRelease／Leave／NO_SLOT两进程工具；同候选`evidence/ui_release_fault_load_20261027_122159/`保存44pins的三GD原生加载原件。模型实际执行资格见VALIDATION，加载未注入故障。


`projectile_filter_candidate/evidence/ui_config_retry_complete_20261027_121110/`保存B1设置重试两进程406项原件：17文件、849pins分类闭合；不包含私有业务profile、blocker载荷或EXE。


`qa/campaign_progress_recovery_20261026/daming_continue_candidate/evidence/flow_inner_failure_20261027_122311/`保存内圈修订首A307项的失败原件与冻结源码映射：13文件，未safe／未保存，实际伤员自然阵亡；物理profile和EXE未复制。侧向脱离修订与新执行资格见同候选VALIDATION。


同一`projectile_filter_candidate/evidence/`下：`daming_first_exit_load_20261027_125222/`为新侧向路线五GD纯加载原件（69pins，39文件）；`ui_startup_retry_complete_20261027_124055/`为B2中断写入后的启动恢复387项原件（871pins，28文件）。三份private_prepared_scope物理业务副本只保descriptor，不入Git。


`projectile_filter_candidate/run_lianhuanma_replay.py`及`tests/lianhuanma_replay/`保存b22胜4／败3同源复跑适配、README／来源表与当前VALIDATION；原九GD仍从原tests目录逐字冻结。同QA下`daming_continue_candidate/evidence/flow_flank_failure_20261027_125326/`保存侧向移动已生效、首次safe前仍自然失败的13文件原件，未复制业务profile／EXE。


`projectile_filter_candidate/evidence/pursuit_lian_load_20261027_134543/`保存大名府五GD与连环马九GD组合原生加载原件（59文件、118pins），只授加载。`ui_terminal_retry_checkpoint_failure_20261027_131330/`保存C四报告737项通过但宿主D取证失败的24文件原件，原整批资格false；`ui_release_fault_model_complete_20261027_134727/`保存D永久故障模型两进程154项完整原件（15文件、854pins），模型注入与自然运行资格分开。以上均位于`qa/campaign_progress_recovery_20261026/projectile_filter_candidate/evidence/`；物理业务profile、blocker原载荷及EXE均未复制。


`daming_continue_candidate/evidence/flow_pursuit_cancelled_20261027_135845/`为根任务确认QA集合点缺陷后主动中断的9文件原件，非自然失败、无最终GD报告；`projectile_filter_candidate/evidence/daming_pursuit_regroup_load_20261027_141224/`为该单调用修正后五GD加载原件（39文件／69pins）。两者均位于`qa/campaign_progress_recovery_20261026/`下。


`qa/campaign_progress_recovery_20261026/projectile_filter_candidate/run_gaoqiu_training.py`、`run_gaoqiu_loss.py`与`tests/gaoqiu_aux_replay/`保存高俅造船／自然败局到b22的外部复跑适配；原七GD继续取自gaoqiu_continue_candidate/tests，不重复复制为新的玩法实现。当前资格单独维护于[VALIDATION](../qa/campaign_progress_recovery_20261026/projectile_filter_candidate/tests/gaoqiu_aux_replay/VALIDATION.md)。


`projectile_filter_candidate/evidence/ui_terminal_retry_complete_20261027_141329/`为C宿主修正后的新profile实际四进程737项原件：21文件、905pins、完整来源／句柄／helper／子进程／锁终态通过；独立重启正常空checkpoint的实际磁盘读回已通过。该路径相对`qa/campaign_progress_recovery_20261026/`，旧取证失败档保持原资格。


`projectile_filter_candidate/evidence/gaoqiu_aux_replay_load_20261027_144549/`保存高俅造船3GD／自然败局4GD在b22上的纯加载原件（45文件／83pins），只授加载；同源实际三进程仍分别待跑。路径相对`qa/campaign_progress_recovery_20261026/`。


`qa/campaign_progress_recovery_20261026/daming_continue_candidate/tests/qualification61/`保存1+8+52同源原件核验器、来源合同、README和独立VALIDATION；复用原八Flow／closed-A准入及52报告验证，默认不启动引擎／profile，原部分批已实证拒绝，完整正向证据尚缺。该工具不运行或补造61阶段，不授原19／全战役／SDK资格。


`daming_continue_candidate/evidence/flow_pursuit_guard_failure_20261027_144758/`为Lu四报告746项通过、Shi首A近卫损失失败的18文件原件（875pins、整批933项932通过）；`projectile_filter_candidate/evidence/daming_guard_reserve_load_20261027_153202/`为普通预留护卫选择修订后的五GD纯加载原件（39文件／69pins）。路径均相对`qa/campaign_progress_recovery_20261026/`；两份Lu closed-A业务record及EXE仅保留hash元数据，原件不入Git。


`qa/campaign_progress_recovery_20261026/daming_continue_candidate/evidence/flow_complete_20261027_153316/`保存双角色八进程1398项完整原件：23文件／884pins，完整来源／自身cold／子进程／锁终态通过；四份原closed-A业务record及8EXE仅hash元数据，不入Git。后续52执行器固定消费这批完整原件；8通过不等于52／61已完成。

`daming_continue_candidate/evidence/negative_timeout_20261027_162116/`保留首次52负例首world超时原件：8文件／1810pins，原业务record只hash；`projectile_filter_candidate/evidence/daming_negative_timing_load_20261027_164702/`保存仅增加耗时输出的8GD纯加载原件：39文件／72pins。两路径相对`qa/campaign_progress_recovery_20261026/`，不授52／61通过。

`qa/campaign_progress_recovery_20261026/daming_continue_candidate/evidence/negative_timed_timeout_20261027_164910/`保存耗时版首world完成177／264行后900.252秒超时原件：8文件／1810pins，177行不授world／52／61；后继172552以既有CLI的3600秒宿主等待预算重新完整执行，原worker与断言保持。

`daming_continue_candidate/evidence/negative_apphang_20261027_172552/`保存首world在255行后Windows Application Hang关闭原件：9文件／1810pins，系统事件原XML只本地保留；`projectile_filter_candidate/evidence/daming_event_pump_load_20261027_175125/`保存暂停态逐行让帧版8GD纯加载：39文件／72pins。两路径相对`qa/campaign_progress_recovery_20261026/`；完整52／61待新批实际结果。


`qa/campaign_overlays_20261116/`保存任务/消息/底栏布局的定向渲染原件、失败与夹具修正过程、来源哈希和复跑器；对应`tools/campaign_overlay_layout_qa.gd`。final十图为冻结场景布局证据，不是整关、完整恢复或设备验收。


`qa/campaign_escort_arrival_20261116/`保存野猪林到达计数/定位定向夹具、两张渲染图、现有北路实际通关、首次编译失败、来源哈希及runner；`tools/campaign_escort_arrival_qa.gd`为入口，`assets/localization/campaign_escort_arrival.json`为本批八条四语来源。


`qa/campaign_counter_window_20261116/`保存快活林反击标记的原失败/夹具修正、标签调整前direct实战与最终三图定向检查，包含来源哈希和runner；入口`tools/campaign_counter_window_qa.gd`，四语来源`assets/localization/campaign_counter_window.json`。

[高俅三批阶段提示原件](../qa/campaign_flagship_escort_20261116/wave_objectives/)
