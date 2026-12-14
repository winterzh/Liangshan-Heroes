# 当前开发计划（2026-10-30）

## 2026-12-14 正常游玩 60 帧

[逐帧检查](WINDOWS_PLAY_60_20261214.md)从可操作时刻开始，覆盖移动和镜头操作。720p 和 1080p 开局各 9/9 达标。后续在完整战局复查首次交战和密集波次，继续检查处理器性能下降时的掉帧、模式切换和结算等待。其他游戏客户端仍在运行，独占长测待复核。

## 2026-12-14 Windows 密集交战复测

已完成[索敌、动画和阴影优化](WINDOWS_UNIT_PERFORMANCE_20261214.md)。3 轮独占长测共切换 291 次，内存和显存回收均通过，2 轮同时达到帧时要求。继续跟踪首次出征、模式切换和高负载下的长帧。固定画面结果、实际交战和默认垂直同步数据各自列出。

## 2026-12-14 Windows 八幕开发与自动回归

第 0 至 6 批的八幕开发与自动验证已执行。[32 组回归](WINDOWS_CAMPAIGN_ACCEPTANCE_20261214.md)对应性能修复前的包。已追踪驻留内存跳升、对照预取纹理实例并完成[六轮复测](WINDOWS_PERFORMANCE_20261214.md)。内存和显存回收六轮均通过，不限帧的帧时三轮达标。继续关注持续密集交战的 P95、P99，以及冷出征和切换时最长单帧。默认显示配置另测，不并入标准成绩。

开发者冷跑、外部招募继续暂缓。真实 Steam 服务、合并与发布不在本轮范围。下方各段为实施过程，不再把旧包作为本轮候选。

## 2026-12-13 先复核出征首次响应

首包定位到偏好写盘拖慢首次反馈，已调整保存时序和新局地图准备。下一份候选重新跑完整 Windows 验收，单列首次反馈、进入战场、能否下令和最长单帧。首包及源码时长仅供[定位问题](../qa/campaign_routes_20261213/entry_fix.json)。

## 2026-12-13 终幕和八幕记录

终幕直接收兵与亲押路线见[五种结局与实战结果](../qa/campaign_routes_20261213/finale.json)。八幕支援共 21 项，前三幕不显示部署栏，后五幕各选一项。接下来冻结 Windows 包，同包检查集成、旧档、八语、键鼠和性能。开发者与外部玩家试玩暂缓，线上服务验证和发布另行处理。

## 2026-12-13 第六、七幕完成双路线验证

连环马可据守芦苇地再反攻，或先断辎重。大名府可潜入举火后夺门，或正面强攻。存档续玩和补救分支已核对，详见[战术对照](../qa/campaign_routes_20261213/maneuvers.json)。下一批处理三次进攻、收兵与亲押分支，最后用冻结候选验收八幕。

## 2026-12-13 前三幕验证与下一步

前三幕已覆盖主动出手与等待时机的差异。玩家可越过伏兵直接出林，可以省下酒计改抢纲担，也能不饮酒直接挑战蒋门神。路线和失手后果见[场景表](CAMPAIGN_ROUTES_20261213.md)，自动指令与存档见[测试结果](../qa/campaign_routes_20261213/heroes.json)。

下一步验证连环马四种部署和大名府五种部署。重点对照两路钩镰到位时间、时迁受伤后的强攻、武松或鲁智深领队接应。冻结同一 Windows 包后再复验整套界面、旧版存档、出征长帧和六入口长测。

## 2026-12-13 Windows 跨幕支援与剩余工作

已完成[永久战果和旧档资格](../qa/campaign_routes_20261213/records.json)，继而验证江州到祝家庄的出征与战场。见[路线表](CAMPAIGN_ROUTES_20261213.md)及[部署记录](../qa/campaign_routes_20261213/deployment.json)。Windows 开发分支与既有 Steam 正式版分开维护。真人试玩继续暂缓。

第 2 批 13:28 开始在工程内接入，至 15:57 约 148 分钟，含脚本调试、源码校验、窗口检查和自动交战，也包含约 32 分钟等候其他项目释放引擎以及同时起草后续内容的时间，不包含前一批准备的草稿。这是本机自动执行时长，不能直接折算人日。最费复核的是跨进程恢复条件、敌方自动换位和长流程指令。可复用的选择控件与存档事件已建立。

后续人工工作量暂估 19–27 人日。第 3 批 6–8 人日，野猪林需单列目标版本和旧档。第 4 批 5–7 人日，第 5 批 3–5 人日。第 6 批 5–7 人日，补足多语、兼容、进场与长测复验。相比初估后四批增加两人日的余量，单独保留素材重制、真人和平台验证的不确定性。

## 2026-12-13 Windows 八幕战役打磨启动

当前授权按[新计划](CAMPAIGN_ROUTES_20261213.md)分批执行。第 0 批完成江州双路线结算和改动前基线。下一批先做战果与存档，随后验证江州到祝家庄，再推广到其余章节。原候选展开目标栏的繁中、英、日、韩、俄、德、西语已补测。保留开发者冷跑和商业音频待办，外部试玩继续暂缓，不以自动化推断新玩家体验。后文的旧队列和暂不加玩法属于先前阶段。

## 2026-12-12 补充待办

[展开目标栏补测](../qa/battle_entry_timing_20261116/windows_expanded_hint_20261212.json)简中已完成；引擎自然空闲后，只补跑 `hints_expanded` 的繁中、英、日、韩、俄、德、西语并直看截图。无运行时变化，无须重建候选或重复无关全量测试；人工冷跑仍暂缓，D3-R 保持进行中。

## 2026-12-12 D3-R 进行中：固定提示修复后的同一份包验收

[提示布局与本包八语验收](../qa/battle_entry_timing_20261116/windows_hint_layout_20261212.json)已完成真实首显布局修复及本包 8 语 32 组界面回归。当前只使用 .godot/steam_candidates/20261212_211556_bb3611c9/windows（PCK f5b1e82d…）；b0d601b5…已是上一个候选，不再作为当前测试入口。标准原生集成 225 项、包内 1756 项、身份 10+10 项和三份 DLL 已通过。

[本包旧档、状态与重开验收](../qa/battle_entry_timing_20261116/windows_frozen_state_20261212.json)已完成同包三版旧档 44 阶段/680 项、335 字段与组件 221+121+23 项，以及默认/非默认设置下试炼重开共 380 项。[本包性能验收与保留观察项](../qa/battle_entry_timing_20261116/windows_frozen_performance_20261212.json)进一步完成 606 秒/98 次切换长测、五幕冷出征和三轮压力基线及三轮诊断。长测门槛通过；压力最慢一轮 P95/P99 为 24.093/34.271 ms，另保留第八幕 346.497 ms 加载长帧。现有计数器尚不能将长帧归因到具体函数，不据此盲改核心战斗代码。

下一项是开发者 5 分钟亲手冷跑，用户已明确暂时没空，保持待办且不重复催促。当前包和一键隔离试玩入口保留，后续若复现影响操作的加载/交战停顿，再针对同一场景定位。暂不增加新玩法，不合 main、不上传 Steam，正式商业音频仍待交付，B 层扩张继续冻结。以下为历史开发过程，当前顺序以本节为准。

## 2026-12-12 结算重开无需另加入口

现有「重打本关」已能一次点击重开双滩告急，返回主菜单后重进也正常；默认与非默认偏好、8 语胜败页面已完成[Windows 试炼重开核验](../qa/battle_entry_timing_20261116/windows_trial_replay_20261212.json)。保留现有操作，不增加确认层或重复模式选择。开发者冷跑时继续观察真实失守后的重打意愿和操作负担；下一份发行候选仍需完成同包 A2，专项结论不替代发布门禁。

## 2026-12-12 据守调防已完成专项验收

[Windows 侦报验收](../qa/battle_entry_timing_20261116/windows_trial_scouting_20261212.json)覆盖试炼 8 波来路、点击定位、保留选兵、自动镜头让位和经典模式回归。开发者冷跑时可在第四波分兵前点两侧侦报，观察能否在不丢失选兵的情况下决定支援哪一边。加速托管只用于检查换波和结算，暂不据此修改阵容、间隔或难度。下一份发行候选仍需单独冻结并完成 A2。

## 2026-12-12 冻结后补测与下一次放行

- 第三幕立即出征已按[原慢样本](../qa/battle_entry_timing_20261116/windows_kuaihuolin_immediate_sortie_20261211.json)的两个区间复查。8 次加载提示首帧到预建战场绘制为 164–205 毫秒，战场就绪到绘制前为 116–163 毫秒。出征到移动指令 452–601 毫秒，到武松实际移动 538–714 毫秒。本组未复现超过 800 毫秒的指令延迟，保留慢样本继续观察。[Windows 专项复测](../qa/battle_entry_timing_20261116/windows_twin_shoals_opening_20261212.json)
- 如将试炼开局修正纳入下一版，需重新冻结同一份 Windows 包，复验跨版本读档、包内探针、三份 DLL、8 语界面与 600 秒独占长测，并由开发者冷跑 5 分钟。下方 12 项的结论只覆盖当时的冻结版本。

## 2026-12-12 D0 → D4 十二项原子队列全量收官与后续门禁

`codex/sync-20260905-stable` 已完成 [NEXT_STAGE_PLAN_20261211.md](NEXT_STAGE_PLAN_20261211.md) 与 [NIGHTLY_QUEUE.md](NIGHTLY_QUEUE.md) 全部 12 项任务（`D0-A/B/C/D`、`D1-A/B`、`D2-A/B/C`、`D4-A`、`D3-A`、`D3-B`）：
- **工程与体验交付**：完成 Build `27310426` 双处来源登记与防漏检、`campaign_controls_regression_qa` 10/10 稳绿、自定义/工坊金矿隔离、统一 `.gdignore`（53 目录 0 泄露）与体积账单、跨幕完整战前简报（同步修宽语种底部裁切与第 3 幕原始技能 ID）、战役任务旗与双兵营情境提示（0 存档字段）、音频 45 MiB 法务打包门禁 / `8+2` 优先级声道零 RNG 污染 / 双情绪 BGM OGG 优先防串播淡出暂停、以及《梁山试炼·双滩告急》8 波固定试炼（7/7 外语 `6309/6309` 100.0%）。
- **冻结候选全量验收（`d50fe4fb`）**：`LiangshanHeroes.pck` `1,384,871,140` B，包内探针 `1,756/1,756` + 3 DLL `exe_smoke` + 源码/打包内容身份 `10/10` 全绿；孤立桌面真 Vulkan 跨版本存读档闭环 **44/44（499 项检查 0 报错）** + 包内 8 语 **27/27**；宿主机独占 600 秒六入口 Vulkan 长测 **604.78s / 98 次切换 / 0 错 / 0 警告 / 0 孤儿节点**（`max P95=6.91ms`, `max P99=9.25ms`），5 幕冷出征全部 `< 0.59s`（显存贴图 `345–386 MiB`，现阶段无需激进全局 BC7 或分帧加载重构），218 单位三波合围均值 `9.65–12.41ms`。 [D3-A 候选验收收据](../qa/battle_entry_timing_20261116/windows_candidate_acceptance_d3a_20261212.json) · [D3-B 独占长测收据](../qa/battle_entry_timing_20261116/windows_vulkan_soak_d3b_20261212.json)
- **下一步门禁**：1) 开发者 5 分钟实机冷跑确认手感后决定是否合并 `main` 发布下个 Steam Build；2) 正式商业音频素材交付维持 `pending_external_supply`（待商用 WAV/OGG 到位后按 [AUDIO_PROVENANCE.md](AUDIO_PROVENANCE.md) 登记入库）；3) B 层扩张（第 2 张试炼、1v1 新图/多性格 AI、第 9 幕等）按门禁继续冻结等待外部反馈与 Steamworks 数据。

## 2026-12-11 Build 27310426 后六周质量与重玩总计划落盘（D0 → D4）

经两轮 ChatGPT（6 Pro）协同制作人评审并经用户批准，已将下阶段总计划写入 [NEXT_STAGE_PLAN_20261211.md](NEXT_STAGE_PLAN_20261211.md)，并将 [NIGHTLY_QUEUE.md](NIGHTLY_QUEUE.md) 切换为 `D0 → D4` 共 12 条原子队列（聚焦发版安全与线上缺陷止血、跨幕战前简报与情境提示、音频品质工程与授权台账、冻结候选全检与独占长测、单张 8 波止损挑战样板；严格执行 A1/A2/B 三级验收与 `1280×720` 真 Vulkan 8 语 UI/美术直审）。

## 2026-12-11 Windows Steam 正式版（Build 27310426）

本轮已合并 `codex/sync-20260905-stable` 至 `main` 并上线 Steam Windows `default` Build `27310426`（清单 `2202650356560569256`，四语公告 Event ID `737064457493021364`）。下轮继续开发前需将 Build `27310426` 的 `content_version` 与 `split_engine_sha256` 成对登记入 `scripts/run_campaign_save_version.gd`，随后按需恢复排查第三幕立即出征首样本超 800 毫秒的两段耗时。 [Steam 补丁说明](https://store.steampowered.com/news/app/5088120/view/737064457493021364) [正式版收据](../qa/battle_entry_timing_20261116/windows_steam_release_27310426.json)

## 2026-12-11 第三幕立即出征复测（已暂停）

当前暂停在第三幕立即出征的耗时排查。恢复时优先复核两段耗时：慢样本从加载提示首帧到预建战场所在的加载帧用了 463 毫秒，从战场就绪到首次绘制前回调用了 273 毫秒。保留“右键后武松实际移动”作为复测终点的有效性检查。 [查看四次实测](../qa/battle_entry_timing_20261116/windows_kuaihuolin_immediate_sortie_20261211.json)

## 2026-12-11 Windows 快活林自选酒势

快活林的选酒指令已完成 Windows 导出包验收，覆盖选择非顺路酒望、到店切换酒势、途中保存退出、跨进程续玩与八种界面语言。下轮继续复测立即出征时超过 800 毫秒的样本，按玩家实际可下令的时点计时。 [Windows 试玩及旧档记录](../qa/battle_entry_timing_20261116/windows_kuaihuolin_wine_choice_20261211.json)

## 2026-12-11 Windows 快活林战前简报

第三幕简报可在玩家阅读时准备十张开场招牌，八组试玩中有六组更早能指挥武松。已验证中途退出简报、立即出征、加载时取消、首次饮酒和旧档破招。下一轮优先跟踪候选包快速出征到首次下令仍超过 800 毫秒的样本，分别核对界面创建、首次绘制和玩家输入，并继续实测关内目标的操作步数。 [Windows 验收与计时](../qa/battle_entry_timing_20261116/windows_kuaihuolin_briefing_preview_20261211.json)

## 2026-12-11 Windows 快活林出征载入

已完成第三幕街市场景载入的首轮优化。六组交替测试中，最长加载帧间隔和首次下令耗时的中位数均缩短，但个别轮次下令仍慢于旧包。下一步继续拆分地图准备完毕到战场第一帧之间的耗时，重点看单位外观首次绘制与 HUD 初始化，并保留移动指令和旧档破招回归。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_kuaihuolin_sortie_20261211.json)

## 2026-12-11 Windows 战役出征反馈与首条指令

第三幕《醉打蒋门神》和第五幕《三打祝家庄》已按舆图顺序分开计时。候选包从选中关卡到简报可操作，中位数分别为 144.2 和 133.5 毫秒。出征提示提前出现，完整下令用时仍有改进空间。下一轮优先查第三幕从加载提示到战场首帧之间的资源载入与主线程停顿，继续以同一路径验证右键移动。 [Windows 分幕计时与验收](../qa/battle_entry_timing_20261116/windows_story_sortie_feedback_20261211.json)

## 2026-12-11 Windows 启动校验与退出

已定位并行离线复验中一种会等满 65 秒的情形，测试目录的硬链接创建顺序会触发启动校验错误。新测试区分启动错误与耗时过长；缺少错误码的历史样本仍无法逐次归因。后续单独测量第三幕从选择关卡到简报可操作、从出征到可下令的耗时。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_startup_identity_wait_20261211.json)

## 2026-12-11 Windows 驻守战模式入口

驻守战的首屏入口和键盘操作已在 Windows 导出包中复验。四组交替测试里，从点击驻守战到绘制选项的中位数为旧包 38.6 毫秒、新包 42.5 毫秒。后续继续单独计时第三幕简报和出征，并排查并行离线复验中偶发的启动等待超过 65 秒。 [验收记录](../qa/battle_entry_timing_20261116/windows_defense_picker_layout_20261211.json)

## 2026-12-11 Windows 八幕舆图首次打开

已缩短首次打开八幕舆图的停顿。后续优先分开计时模式选择和第三幕简报，继续跟踪快速点击出征的完整路径与加载帧间隔。本轮第五幕《三打祝家庄》加载提示到战场首帧的中位数由 307 降至 265 毫秒，最长帧间隔的中位数由 132 降至 117 毫秒。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_campaign_map_portraits_20261211.json)

## 2026-12-11 Windows 小地图首帧与战役入口计时

下一轮优先定位首次打开八幕舆图时的停顿。候选包从主菜单到出征前的最长帧间隔中位数为 309.9 毫秒，上一开发包为 297.0 毫秒。后续继续并列核对“开始战役”到战场、加载提示到首帧两段时间。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_minimap_entry_palette_20261211.json)

## 2026-12-11 Windows《三打祝家庄》出征长帧

已验证《三打祝家庄》分开准备地图与挂载战斗可缩短单次停顿。仍有约 135 毫秒的长帧中位数，下一步可继续拆测战斗挂载、HUD 初始化和首帧绘制各自的耗时。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_zhujiazhuang_sortie_20261211.json)

## 2026-12-11 Windows 工人交货后执行追加命令

已验证采集、交货、换资源及排队移动这一整条派工路线。Windows 候选 80 项检查、源码回归 50 项通过，包含战役旧档和经典 30 波旧档。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_worker_gather_queue_20261211.json)

## 2026-12-11 Windows 战役选关与聚义录翻页

已逐幕走通舆图、卡片、简报和返回操作，并验证键盘可单独翻阅聚义录。候选同时通过原有主菜单和驻守战旧档回归。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_campaign_chapter_navigation_20261211.json)

## 2026-12-11 Windows 闲置工人批量派工

Windows 派工已验普通轮选、Shift 批量派工、改键和旧档。全选时保留当前观察位置，资源栏人数会随工人实际接单情况更新。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_idle_worker_selection_20261211.json)

## 2026-12-11 Windows 小地图集结旗与新工人去向

已验证从多兵营设点、排队到新兵抵达的完整操作。点地和点资源对应的工人行为均已验证，正式版经典 30 波中途档可以继续生产并改设集结点。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_minimap_rally_20261211.json)

## 2026-12-11 Windows 双击兵营与编队补兵

经典 30 波已验从地图双击兵营到批量训练的完整操作，也验过工地、敌方和屏外兵营的筛选，以及编队召回和镜头定位。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_barracks_double_click_20261211.json)

## 2026-12-11 Windows 主菜单键盘操作与一键续玩

主菜单已完成 Windows 键盘路线验收。玩家可用方向键和回车进战役选章，也能从主菜单进入驻守战与 1v1。设置、成就与工坊的 Tab 导航和 Esc 返回，以及自定义配置返回原处和取消后重试，均已在候选包中复验。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_main_menu_keyboard_20261211.json)

## 2026-12-11 Windows 自定义列表逐级返回

已复验驻守战和更多菜单的自定义内容入口。玩家从列表退回时保留原面板、滚动位置和未提交设置。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_custom_picker_return_20261211.json)

## 2026-12-11 Windows《大闹野猪林》进场长帧

同机 Windows Vulkan 新旧包各跑三次，加载期间最长帧间隔中位数 217.7 → 131.4 毫秒，从加载提示创建到战场首帧的时间中位数 257.1 → 218.4 毫秒。采样覆盖《大闹野猪林》新启动进程。其他入口的帧时继续按各自实测记录。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_yezhulin_entry_split_20261211.json)

## 2026-12-11 Windows 多兵营训练与分派

经典 30 波补兵已复验普通命令优先最快出兵和 Shift 批量训练。训练会按实际余额和人口限制下单，战报显示有多少座成功接单。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_group_training_20261211.json)

## 2026-12-11 Windows 取消施工与防误拆

经典 30 波建造和集结操作已复验。取消施工释放占地并完整退款，排队中的其他工地继续按顺序建造。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_explicit_construction_cancel_20261211.json)

## 2026-12-11 Windows 快活林反击提示与命中范围

快活林决斗已复验破绽期的冷却、距离、改键和连招。出圈攻击不会误记破招，正式版破绽档可继续当前反击。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_kuaihuolin_counter_readiness_20261211.json)

## 2026-12-11 Windows 野猪林警戒、拦棍和撤离范围

野猪林已有可按实际边界判断的警戒、拦棍和撤离圈。已验证侧面暴露边界、倒计时中定位林冲、双人到位和中途档继续救援。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_yezhulin_tactical_ranges_20261211.json)

## 2026-12-11 Windows 高太尉火船目标预览与点火

高太尉水战已复验备火、预览、点火、瞬爆与延迟蔓延。可据圈出的瞬爆目标决定点火时机，正式版备火档可打开并继续原有任务。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_gao_fireboat_targets_20261211.json)

## 2026-12-11 Windows 连环马钩镰布阵预览

连环马战役钩镰布阵已经过实测。普通阵线的预览与松手后的站位一致，遇到隔断时提示可达结果，原有行军旧档能继续到位。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_lianhuanma_hook_line_preview_20261211.json)

## 2026-12-11 Windows 祝家庄佯攻与偏门时机

祝家庄佯攻玩法已复验完整一轮。从正门施压、守军被调走到回防，顶栏与任务提示均可用于判断偏门机会。及时开门和错过窗口后续办均已验证。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_zhujiazhuang_feint_timing_20261211.json)

## 2026-12-11 Windows 江州撤离跟随和原地待命

江州撤离流程已复验跟随护卫、原地待命与自动登船。验证覆盖直奔码头和先绕向白龙庙的两种实际移动指令，以及正式版半程解缚档进入同一关卡并继续完成任务。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_jiangzhou_retreat_escort_20261211.json)

## 2026-12-11 Windows 战役旗标数字和定位提示

战役定位与实地下令的闭环已在江州通过复验。提示中的号码能对应战场旗号，三档镜头缩放都能点数字牌，正式版旧档可继续未完成的解缚。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_campaign_flag_badges_20261211.json)

## 2026-12-11 Windows 战役旗圈办理进度

已把现有任务进度显示到战场上的旗圈。验收覆盖并行解缚、改令中断、完成收旗和半程存档恢复。江州两个解缚点的进度由各自的原有任务计时驱动。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_campaign_flag_progress_20261211.json)

## 2026-12-11 Windows 战役旗标右键下令

已修复 Windows 战役右键点击旗面落到地面的问题。后续给战役增加任务旗标时，在正常出征路线验证任务旗面、旗圈中心和旗边敌人的点击结果，并覆盖至少一次缩放后的实际到场办理。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_campaign_pennant_orders_20261211.json)

## 2026-12-11 Windows《智取生辰纲》首次进场

六入口长测的约 334 毫秒长帧对应关卡 ID level1，关名是《智取生辰纲》。旧记录误写成了《大闹野猪林》，后者的 ID 是 level6。分段计时测得首次应用运纲关卡定义耗时约 234 毫秒，对应首次载入支持的各语种词库并注册运纲提示。Windows 出征加载界面现在跨帧准备词库和三组运纲提示，每次等待后核实发起这次出征的加载请求仍有效。关内常规注册保留既有路径，已准备相同文案时复用内容。

四次相同的 Windows Vulkan 冷出征中，原包和新包分别采样两次。从点击出征到战场首帧的最长帧间隔中位数为 333.2 → 106.6 毫秒，地图到 HUD 挂载用时中位数为 239.0 → 12.8 毫秒。点击到首帧总用时中位数为 468.2 → 489.9 毫秒。复验《大闹野猪林》按正常入口启动并能下令。八语转换的旧运纲提示一致，加载中取消 7 项检查通过。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_huangnigang_locale_entry_20261211.json)


## 2026-12-11 Windows 英雄贴图候选跨模式长测

使用英雄贴图 BC7 优化后冻结的 Windows EXE 与 PCK，按现有六入口路线持续进退。覆盖智取生辰纲、高太尉、演武场、经典 30 波、AI 对战和自定义驻守。每次进入后至少运行六秒正常战斗模拟。

实跑 603.8 秒，98 次完整进退，722/722 项检查通过。最差完整分钟 P95／P99 为 9.9／13.1 毫秒，通过帧时与资源门槛。199 次主机采样中，55 次观察到其他引擎进程。热启动基线后的进程私有内存变化 +37.3 MiB，贴图显存计数变化 -0.7 MiB。全部战斗节点按验收脚本释放，隔离配置存档字节一致。首次进入《智取生辰纲》时测到 333.8 毫秒帧间隔，其中地图挂载至 HUD 挂载记录间隔为 233.5 毫秒。

补测经典 30 波四次快速进退，分别在预读已排队、贴图已进入待用缓存时返回。36 项检查通过，旧战斗和预读缓存正常释放。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_combat_bc7_six_route_soak_20261211.json)


## 2026-12-11 Windows 英雄动作贴图首次加载

Windows Steam 候选构建时，从现有 SpriteFrames 引用提取公孙胜攻击、武松攻击及移动所需 26 张贴图，在隔离导出目录使用带 Mipmap 的 BC7 格式。源 PNG、动作帧顺序、图集区域、角色偏移和原始逻辑尺寸沿用现有资源。运行时的预读预算和存档规则沿用现有配置。

同机两轮新旧包冷读中，公孙胜西北向攻击首次查询耗时中位数 121.1 → 15.8 毫秒，武松东北向攻击 45.1 → 6.7 毫秒，武松西南向移动 69.8 → 12.8 毫秒。四轮经典 30 波压力场景交战帧时 P99 中位数 27.6 → 21.1 毫秒，最长帧中位数 111.5 → 56.7 毫秒。固定布置的备战 P99 为 13.5 → 12.6 毫秒，部分窗口观测到其他 Godot 进程。

96 和 160 像素原生渲染对照确认有损压缩出现像素差异，记录整张动作样张的色差统计及 112 组动作的图集参数比对。PCK 增加 30.0 MiB。Steam Build 27290244 的旧档续玩 10 项通过。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_combat_anim_bc7_20261211.json)


## 2026-12-11 Windows 经典驻守受击图集与预读预算

经典 30 波在预计来敌及场上官军中优先准备受击动作。四个方向共用的底层图集只计一次，保留任一方向时继续计入预读内存。全 Mipmap RGBA 的预读估算预算从 512 降为 320 MiB。

Windows Vulkan 在旧包和新包上分别跑了两轮相同的压力短测。备战末段等待使用的去重贴图估算由 347.8 降为 316.3 MiB。官军刀兵和弓手的八组受击动作覆盖 0 → 8 组。采样中首次显示这两种受击动作时的最慢帧，按两轮中位数由 112.6 变为 25.2 毫秒。交战帧时 P99 中位数 22.9 → 25.3 毫秒，最长帧中位数 112.6 → 100.4 毫秒。部分窗口观测到其他 Godot 进程。核对 112 组动作的素材和采样参数一致，Steam Build 27290244 的旧档续玩 10 项通过。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_classic30_shared_hurt_atlases_20261211.json)


## 2026-12-11 Windows 经典驻守动画预读

密集交战的慢帧集中在多段动画首次出现时。经典 30 波在备战时后台预读当前英雄和下一波兵种的动作，优先移动与攻击。每次只发出一个请求，已读等待使用的贴图按全 Mipmap RGBA 估算受 512 MiB 上限约束，退出战斗回收未用缓存。

同机 Windows Vulkan 导出包按旧、新、新、旧运行四轮压力场景，交战帧时 P99 中位数 32.7 → 23.7 毫秒，每轮最长间隔的中位数 174.1 → 108.6 毫秒。固定布置下测得的备战 P99 为 13.2 → 13.7 毫秒，备战最长帧的中位数 193.2 → 219.2 毫秒。短测期间观察到其他 Godot 进程。核对 96 组动作的纹理来源、帧顺序和图集取样参数一致。从 Steam Build 27290244 保存的第 12 波前旧档续玩通过 10 项，归属和存档副本的 SHA-256 均一致。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_classic30_animation_prefetch_20261211.json)


## 2026-12-11 Windows 密集战斗移动阻挡

经典 30 波压力场景峰值 186 个机动单位。移动时先排除邻格内身体距离不够的候选，再核对接触单位的生命、驻军、剧情和移动类型。冻结的 Windows 导出包与原实现逐项对照 24,000 次，结果一致。双方密集接触的查询耗时中位数从 28.79 降到 20.40 毫秒，每批 6,000 次，下降 29.1%。同机四段作战压力跑均正常刷出第 30 波，候选绘制帧时 P99 为 33.3–43.5 毫秒，基线为 31.9–32.3 毫秒。最后一段基线前观察到其他引擎进程，本轮证据支持局部查询节省，整场卡顿仍需继续定位。Steam Build 27290244 的经典驻守旧档共 9 项续玩检查通过，副本的两份记录哈希一致。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_classic30_body_checks_20261211.json)


## 2026-12-11 Windows 大名府潜入与撤退反馈

大名府内应在头像上显示盘查、暴露和复装状态。右键受查或暴露的内应头像可下令退回蔡福家，并保留城外部队的当前选中。任务栏复用闻达截杀倒计时，按待出动、截杀中、残敌仍在和击退切换，修正未举火强攻时的城门提示。在 Windows Vulkan 导出包用真实点击、路径移动、乔装恢复和截杀调度复验，共 32 项通过。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_daming_infiltration_feedback_20261211.json)


## 2026-12-11 Windows 经典 30 波侦报

经典 30 波从实际出兵表显示下一波各路人数和兵种，鼠标点击路线可定位。第 3、21 波补报金沙滩投石车，第 12 波提示分散对付投弹手，第 24 波提示在两路骑兵来向布置长枪或钩镰并留兵看守金沙滩。在冻结的 Windows 成品中使用 1280×720 原生 Vulkan 核对 30 波和八语下的四个关键波，共 77 项通过，第 12、24 波实发兵种与预告一致。Steam 正式 Build 27290244 的第 12 波准备期旧档通过新导出包跨进程续玩，原槽位哈希一致，侦报可立即定位。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_classic30_wave_forecast_20261211.json)


## 2026-12-10 Windows 战役重试和下一幕加载反馈

暂停重开、结算降难重试和下一幕使用已有出征加载流程，立即显示关卡名，加载可取消并返回对应幕舆图。Windows 正式 Build 27290244 与私有导出包用同样三条路径对照，加载提示最迟 14.5 毫秒出现。最长绘制空档由 114.6 变为 63.8 毫秒，平均场景就绪时间由 126.7 变为 122.6 毫秒。三条路径均可正常下令。实际结算复验覆盖记录保留、降难写入及下一幕接续。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_campaign_reentry_loading_20261210.json)


## 2026-12-10 Windows 选关和结算操作打磨

正式版在 1280×720 的八幕八语简报中，6 个组合的底部操作随正文被遮挡。现将「返回选关」和「立即出征」固定在屏幕底部，正文单独滚动并跟随键盘焦点。原生 Vulkan 复验 64 个组合均可见且点击有效，野猪林走通舆图出征和结算返回。经典 30 波的结算按钮已更正为「返回主菜单」。 [Windows 复验](../qa/battle_entry_timing_20261116/windows_campaign_briefing_footer_20261210.json)


## 2026-12-10 Windows 八幕战役 Steam 正式版

Steam Windows 正式分支已更新到 Build `27290244`，Windows 仓库 `5088121`，清单 `5812992227439895222`。从 Steam 全新下载后逐个核对了 7 个文件的 SHA-256，隔离启动退出码为 0。八幕正式试玩范围覆盖简报、出征和开局操作。旧战役中途档从对应幕重新出征，章节记录和演义印保留，经典 30 波旧档可以续玩。简中、繁中、英语、日语补丁说明已发布并逐语回读。 [Steam 补丁说明](https://store.steampowered.com/news/app/5088120/view/737064457493021202) [正式版收据](../qa/battle_entry_timing_20261116/windows_steam_release_27290244.json)


## 2026-12-10 Windows 八幕战役发版前独立试玩验收

用 Windows 冻结成品 1605051b 从舆图逐幕进简报，点击「立即出征」并实际下令，八幕开局验证通过。修复战前简报不可见和野猪林林冲押送期间误显示阵亡。正式 Build 27252273 的八幕中途档均正确提示重新出征，原槽位保持，经典 30 波旧档成功继续。包内检查 1748 项通过。六入口 Vulkan 长测实跑 605.791 秒、切换 98 次，P95／P99 为 11.699／16.579 毫秒。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_campaign_rework_review_1605051b.json)


## 2026-12-10 战役重塑大版本 C5 验收全绿（C0–C5 全队列收官，待用户授权发版）

已完成收官阶段 **C5**，至此 [CAMPAIGN_REWORK_PLAN_20261210.md](CAMPAIGN_REWORK_PLAN_20261210.md) 与 [NIGHTLY_QUEUE.md](NIGHTLY_QUEUE.md) 全部 `C0 → C5` 队列条目 100% 闭环通过（未动 `main`、未上传 Steam）：7/7 外部语种 6,250/6,250（100.0%）、`combat_controls` 95/95、`campaign_controls` 32/32、`1280×720` 真 Vulkan 8×8 全矩阵（64 屏简报 + 8 语舆图/聚义录）与 Build `27252273` 八幕方案 A 拦截（29/29 演义印完好）+ `classic30` 跨版本续玩 62/62 PASS（0 报错）、冻结 `Windows Steam Split` 候选导出与 `steam_package_probe.gd` 1,748/1,748 PASS（175 脚本）+ 3 DLL `exe_smoke` + `1280×720` Vulkan 离线冒烟全 0 报错、独占 600 秒六入口 Vulkan Forward+ 长测 611.675s / 35 次切换 / 281/281 PASS / P95 `14.279 ms` / P99 `14.649 ms` / 0 警告 / 0 孤儿节点。当前技术发布门槛全部达成，等待用户个人试玩体验反馈或明确授权后再执行 `main` 合并与 Steam 发版。

## 2026-12-10 战役重塑阶段 4 完成全绿（C4 外层舆图/聚义录/结算页，进入最终阶段 C5）

完成 **C4**（新增 `scripts/campaign_chronicle.gd` 与 `scripts/campaign_map_view.gd`，更新 `scripts/menu.gd` 与 `scripts/hud.gd`）：落地 8 幕水墨山河舆图（固定头像节点 + 底部宽幅卷宗栏，8 语零重叠，支持一键切回传统 8 卡总览）、只读展示型「梁山聚义录」（0 新增存档字段、0 数值被动）及 8 幕专属胜利主标题与跨幕叙事衔接文案。7 门外语同步至 6,250/6,250（100.0%），`campaign_controls` 32/32 PASS，`1280×720` 真 Vulkan 8 语几何审计 20/20 PASS（0 警告、0 报错）。下一步立即推进收官阶段 **C5（全 8 幕 × 8 语全检、全核心回归、Build `27252273` 兼容复验、冻结拆包导出探针及独占 600 秒 Vulkan 长测）**。

## 2026-12-10 战役重塑第 8 幕《三败高太尉》完成全绿（C3-8，全部 8 幕重塑收官，推进 C4）

结合 ChatGPT Batch 2 评审完成 **C3-8**（重塑 `scripts/levels/level5_gao_rts.gd`，升 `GAO_ID = "campaign_level5_v3"` 并登记 `campaign_level5_v2` 方案 A 退休槽）：落地 `55s/145s/250s` 波次与清波提前 10s、官舰 240 射程、`hero_cap=6`、5 名十节度使名将、毁东岸船坞减半第三批护舰（`6→3`）、高俅座船 `+15%` 督战鼓、一键火船连锁焚舰、座船 25% 血搁浅与流畅自动封港凿船上岸押堂终幕大捷。7 门外语同步至 6,195/6,195（100.0%），4 路径与策略对照 22/22、`campaign_controls` 32/32、`1280×720` 真 Vulkan `v3` 两进程存读档 8/8 + 10/10、Build `27252273` `v2` 方案 A 拦截与一键重开 6/6 + 8/8、8 语 UI 巡检 13/13 全部 0 报错通过。全部 8 幕核心战役重塑闭环完成，下一步顺次推进 **C4（章回路线舆图、展示型梁山聚义录与结算页升级）→ C5（全版本回归、冻结拆包探针与 600 秒长测）**。

## 2026-12-10 战役重塑第 7 幕《智取大名府》完成全绿（C3-7，顺次推进终幕 C3-8《三败高太尉》）

结合 ChatGPT Batch 2 评审完成 **C3-7**（重塑 `scripts/levels/level8_daming_rts.gd`，升 `DAMING_ID = "campaign_level8_v2"` 并登记 `campaign_level8_v1` 方案 A 退休槽）：落地城外默认稳守与西外营 `45s/100s` 两波有限袭扰、城内 3 组元宵灯巡（`96px` 盘查 / `1.6s` 疑心宽限 / 蔡福家 `3s` 重整乔装）、翠云楼举火永久瘫痪南门设防 + 箭楼熄火 `60s` + 巡防调离 `30s`、解枷 9 秒预警大刀闻达率骑步主街截杀及卢石自动跟随出南门即胜。7 门外语同步至 6,092/6,092（100.0%），4 路径与举火对照 25/25、`campaign_controls` 32/32、`1280×720` 真 Vulkan `v2` 两进程存读档 8/8 + 10/10、Build `27252273` `v1` 方案 A 拦截与一键重开 6/6 + 8/8、8 语 UI 巡检 13/13 全部 0 报错通过。下一步顺次推进 **C3-8（第 8 幕《三败高太尉》）→ C4（外层舆图与聚义录）→ C5（全版本长测与拆包验收）**。

## 2026-12-10 战役重塑第 6 幕《大破连环马》完成全绿（C3-6，顺次推进 C3-7《智取大名府》）

结合 ChatGPT Batch 2 评审完成 **C3-6**（重塑 `scripts/levels/level4_lianhuanma_rts.gd`，升 `LIAN_ID = "campaign_level4_v2"` 并登记 `campaign_level4_v1` 方案 A 退休槽）：落地连环马三态非递归破链翻马、`gou_lian` 1 人口定位、400 HP 可选教场全军强化、40s 韩滔前锋 + `90s/155s` 提速波次、拆辎重营即时 `+140金/+80木` 缴获及营前双箭楼 + 彭玘 + 呼延灼正面决战。7 门外语同步至 5,971/5,971（100.0%），4 路径与策略对照 22/22、`campaign_controls` 32/32、`1280×720` 真 Vulkan `v2` 两进程存读档 8/8 + 10/10、Build `27252273` `v1` 方案 A 拦截与一键重开 6/6 + 8/8、8 语 UI 巡检 13/13 全部 0 报错通过。下一步顺次推进 **C3-7（第 7 幕《智取大名府》）→ C3-8（第 8 幕《三败高太尉》）→ C4（外层舆图与聚义录）→ C5（全版本长测与拆包验收）**。

## 2026-12-10 战役重塑第 5 幕《三打祝家庄》完成全绿（C3-5，顺次推进 C3-6《大破连环马》）

结合 ChatGPT Batch 2 评审完成 **C3-5**（重塑 `scripts/levels/level3_zhujiazhuang_rts.gd`，升 `ZHU_ID = "campaign_level3_v4"` 并登记 `campaign_level3_v3` 方案 A 退休槽）：落地正门 6 秒佯攻真实调走偏门栾廷玉与大部守军（侧门守军 HP `1010→155`，25 秒空虚窗令孙立 2.5 秒速开偏门、无机械钥匙）、启用祝龙/祝彪/栾廷玉差异化原著大将、提速至 `35s/65s` 与开局 6 兵先遣队、破营并牢院自动救七人双序直结。7 门外语同步至 5,884/5,884（100.0%），4 路径与佯攻对照 22/22、`campaign_controls` 32/32、`1280×720` 真 Vulkan `v4` 两进程存读档 9/9 + 11/11、Build `27252273` `v3` 方案 A 拦截与一键重开 6/6 + 8/8、8 语 UI 巡检 13/13 全部 0 报错通过。下一步顺次推进 **C3-6（第 6 幕《大破连环马》）→ C3-7（第 7 幕《智取大名府》）→ C3-8（第 8 幕《三败高太尉》）**。

## 2026-12-10 战役重塑第 4 幕《江州劫法场》完成全绿（C3-4，顺次推进 Batch 2 第 5 幕《三打祝家庄》）

结合 ChatGPT 协同评审完成 **C3-4**（重塑 `scripts/levels/level2_jiangzhou_rts.gd`，升 `JIANG_ID = "campaign_level2_v3"` 并登记 `campaign_level2_v2` 方案 A 退休槽）：剥离燕顺/张顺/张横魔幻技并全员 1 级朴实武技、修复西补给棚 `(10,22)` / 南巷箭台 `(31,35)` / 围观蜡像外移、实装北门三波有限骑步追兵（西巷 2 倍压力迫使断后 vs 南巷破阻避锋）、宋戴移速 64+自动跟随+共享单码头自动登船与自动凯旋。7 门外语同步至 5,776/5,776（100.0%），4 路径与策略对照 33/33、`campaign_controls` 32/32、`1280×720` 真 Vulkan `v3` 两进程存读档 8/8 + 11/11、Build `27252273` `v2` 方案 A 拦截与一键重开 6/6 + 8/8、8 语 UI 巡检 13/13 全部 0 报错通过。已完成 ChatGPT Batch 2 评审与后四幕契约审计，下一步顺次推进 **C3-5（第 5 幕《三打祝家庄》）→ C3-6（第 6 幕《大破连环马》）→ C3-7（第 7 幕《智取大名府》）→ C3-8（第 8 幕《三败高太尉》）**。

## 2026-12-10 战役重塑第 3 幕《醉打蒋门神》完成全绿（C3-3，顺次推进 C3-4《江州劫法场》）

结合 ChatGPT 协同评审完成 **C3-3**（重塑 `scripts/levels/level7_kuaihuolin_short.gd`，升 `KUAI_ID = "campaign_level7_v2"` 并登记 `campaign_level7_v1` 方案 A 退休槽）：紧凑起步、互斥三稳态酒势（零随机抽风、`drunk==0` 全通）、「闹酒店」4 `jiang_thug` 混战与施恩外围助威、安全落点玉环步 + 稳住酒势真 `+20%` 攻 + 蒋门神 `4.0s` 节拍与半血二阶段连招、击败即胜。7 门外语同步至 5,676/5,676（100.0%），4 路径与策略对照 20/20（躲招反击胜 `366.5 HP` vs 站撸败）、`campaign_controls` 32/32、`1280×720` 真 Vulkan `v2` 两进程存读档 9/9 + 11/11、Build `27252273` `v1` 方案 A 拦截与一键重开 6/6 + 8/8、8 语 UI 巡检 13/13 全部 0 报错通过。下一步顺次推进 **C3-4（第 4 幕《江州劫法场》）**，完成后即与 ChatGPT 协同评审后四幕 RTS（`C3-5`–`C3-8`）。

## 2026-12-10 战役重塑第 2 幕《智取生辰纲》完成全绿（C3-2，顺次推进 C3-3《醉打蒋门神》）

结合 ChatGPT 协同评审完成 **C3-2**（重塑 `scripts/levels/level1_huangnigang_short.gd`，升 `HG_ID = "campaign_level1_v3"` 并登记 `campaign_level1_v2` 方案 A 退休槽）：砍 40s 开局空等、实装三级疑心与吴用话术消疑、并行自动装车不可逆交付 + 38s 药效渐退杨志挣扎醒转追击、校准阮小五并恢复强夺线朴实近战主动技。7 门外语同步至 5,580/5,580（100.0%），4 路径与策略对照 25/25、`campaign_controls` 32/32、`1280×720` 真 Vulkan `v3` 两进程存读档 8/8 + 10/10、Build `27252273` `v2` 方案 A 拦截与一键重开 6/6 + 8/8、8 语 UI 巡检 13/13 全部 0 报错通过。下一步顺次推进 **C3-3（第 3 幕《醉打蒋门神》）→ C3-4（第 4 幕《江州劫法场》）**。

## 2026-12-10 战役重塑阶段 2 完成（C2 战前简报 + 第 1 幕样板重塑全绿，待个人冷跑验味后推进 C3-2）

已完成 **C2**（新增 `scripts/campaign_briefing.gd` 一屏战前简报与 `menu.gd`「推荐下一幕」入口，完成第 1 幕《大闹野猪林》`level6_yezhulin.gd` 样板重塑、`YEZHU_ID = "campaign_level6_v2"` 升版与方案 A 旧槽拦截，同步修复 `campaign_mission.gd` `_recheck_active` 元数据与 `run_slot_store.gd` 方案 A 路由）。7 门外语补齐至 5,483/5,483（100.0%），4 路径防软锁与策略对照 28/28、`campaign_controls_regression_qa` 32/32、`1280×720` 真 Vulkan `campaign_level6_v2` 两进程存读档 8/8 + 13/13、Build `27252273` `v1` 方案 A 拦截与一键重开 8/8 + 10/10、`classic30` 兼容与 8 语 UI 巡检 66/66 全部 0 报错通过。下一步待用户完成 5 分钟个人冷跑自检确认样板手感后，按 [NIGHTLY_QUEUE.md](NIGHTLY_QUEUE.md) 顺次推进 **C3-2 → C3-8**（第 2–8 幕逐关重塑）。

## 2026-12-10 战役重塑阶段 1 完成（C1-A + C1-B，进入 C2 第 1 幕样板重塑）

已完成 **C1-A**（单技能英雄 1 级学技、农民自动避险采矿/伐木、清理无意义 Windows 玩法门控）与 **C1-B**（战役三档难度及缩放、`CampaignMission` 幂等 `recheck_state()`/并发交互/精简任务栏、战败降难重试、方案 A 退休槽拦截与「重新出征本幕」直达、必败检查点保护），7 门外语同步至 5,388/5,388（100.0%），阶段 1 专项与核心 RTS/战役回归全绿。下一步立即实施 **C2**：新增一屏极简战前简报（`scripts/campaign_briefing.gd`）与选关页「推荐下一幕」引导，并完成第 1 幕《大闹野猪林》（`level6_yezhulin.gd`、`YEZHU_ID = "campaign_level6_v2"`）样板重塑及 4 路径防软锁 / 两进程真 Vulkan 存读档 / Build `27252273` 方案 A 旧槽闭环验收。

## 2026-12-10 战役重塑总计划落盘与队列切换（C0 完成，启动阶段 1）

按用户批准，正式跳过 N5/N6/N7 单独维护热修（保留在 `codex/sync-20260905-stable`），全面转入**八幕战役趣味重塑主线**：新增现行总蓝图 [CAMPAIGN_REWORK_PLAN_20261210.md](CAMPAIGN_REWORK_PLAN_20261210.md) 并将 [NIGHTLY_QUEUE.md](NIGHTLY_QUEUE.md) 切换为 `C0 → C5` 原子执行队列（锁定 5 条原则：先里后外按 1→8 幕推进、冻结永久数值成长、优先复用 `defs.gd` 现成原著大将、存档兼容采用方案 A 保留 `campaign.cfg` 与演义印并一键重开旧中途档、单人自动化 4 路径回归 + 个人冷跑自检）。下一步立即按序列推进 **C1-A**（战斗底座体检与 P0 跨关硬伤修复）、**C1-B**（战役三档难度、幂等任务栏、失败降难重试与方案 A 旧中途档处理）及 **C2**（极简战前简报 + 第 1 幕《大闹野猪林》样板重塑）。

## 2026-12-10 Build 27250046/27252273 旧档兼容修复与候选导出全绿（N7 仅余独占 600 秒长测待静默窗口）

已完成队列 **N7** 的全部代码与打包验证（未动 `main`、未上传 Steam）：在 `scripts/run_campaign_save_version.gd`（`d1b3810c`）登记 Build `27252273` 并修复 Build `27250046`/`27252273` 实机 `SPLIT_ID` 哈希纠偏（`668232f6...`/`997c5dd1...`）；通过 Build `27252273` 9 模式 27 进程实机旧档闭环 **270/270 PASS**（收据 `qa/battle_entry_timing_20261116/windows_build_27252273_compat_d1b3810c.json`）+ Build `27250046` `level1` 实机抽检 PASS；完成 `d1b3810c` 隔离冻结 `Windows Steam Split` 候选导出、`steam_package_probe.gd` **1,742/1,742 PASS**、3 DLL `exe_smoke` 与 `1280×720` Vulkan 离线冒烟 PASS（0 报错）。唯一余项为独占 600 秒 Vulkan Forward+ 长测：2 轮分别稳定跑过 7 次与 17 次切换（6 完整分钟、`P95 14.070–14.354 ms`、0 警告），但中途均受宿主机并行 `盲盒`/`修仙分身` Godot 测试竞争触发 25s 源码哈希载入超时（已留证并标 `[!]`）。下一步待宿主机无他项目 Godot 进程干扰的 10 分钟静默窗口直接补跑 `tools/run_campaign_mode_soak.ps1` 闭环 N7，之后即可在用户明确授权下合并 `main` 并发布新一版 Steam 更新。

## 2026-12-09 140 敌群交战热路径零字段／零存档变动优化完成（N6）

已完成队列 **N6**：围绕 140 敌群（166 总单位）交战热路径优化 `crowd_separation.gd`（平坦整数数组网格与标量导航边界）、`game_map.gd`（64 位移速查表与 `_segment_open` 直调）、`battle.gd`（无高度场直算投影、稀疏桶直扫、`_auto_micro_pass` 单遍历与 `_has_alive_enemy()` 短路）及 `unit.gd`（单次 `real_battle` 缓存、无伴随短路与 `_face_dir` 内联），0 新增实例字段、0 存档格式变动。同机 3+3 轮真 Vulkan `1280×720` 交错对照 `march_140` 中位 `-9.3%`（静载 `-17.4%`）、`clash_140` 中位 `-11.5%`（静载 `-19.5%`），420 帧确定性 SHA-256 7/7 比特全同，`crowd_buffer_qa` 105/105、`segment_navigation_qa` 58/58、`enemy_candidates_qa` PASS、`combat_controls_regression_qa` 95/95、`rts_hud_snapshot_qa` 38/38 及 `level5` 两进程真 Vulkan 存读档全绿。下一步按 [NIGHTLY_QUEUE.md](file:///d:/AI项目/水浒/开发工程/docs/NIGHTLY_QUEUE.md) 执行最后一项 **N7**（登记 Build `27252273` 旧档兼容身份，完成 Build `27252273` 27 进程旧档兼容、冻结候选导出与包内探针、以及宿主机空闲窗口独占 600 秒六入口 Vulkan 长测）。

## 2026-12-09 剩余 7 幕战役 8 语真 Vulkan UI 干涉巡检与非简中悬浮条存档修复完成（N5）

已完成队列 **N5**：修复 `ko`/`ru`/`de`/`es` 共 230 处字面 `\n` 并在 `tools/manage_locales.py` 补齐 `esc_nl` 门禁（7/7 5,381/5,381 100%）、精简西语备战横幅、消除经济关资源栏与英雄栏 `9px` 重叠与顶栏截断、补齐 `add_level_button()` 自动折行、优化 `1280×720` 建筑命令卡与单体名称自适应字号、修复 `_intro_btn.reparent()` 绑定丢失与祝家庄补员卡首帧高度，并修复 `run_hud_messages_state.gd` 非简中悬浮条保存 `HUD_TOAST_TEXT` 拦截；7 关 × 8 语 **808/808 屏真 Vulkan 复验 0 缺陷**，第三章西语两进程真 Vulkan 存读档全绿。下一步按 [NIGHTLY_QUEUE.md](file:///d:/AI项目/水浒/开发工程/docs/NIGHTLY_QUEUE.md) 推进 **N6**（低风险性能热点打磨）与 **N7**（登记 Build `27252273` 旧档兼容并复验导出、旧档闭环与独占 600 秒长测）。

## 2026-12-09 Steam Windows 正式版 Build 27252273 已上线（60 枚重绘成就图标入包 + 四语公告公开回读）

已完成 Build `27250046` 旧档兼容登记（`bc2e91ed`）、`main` 快进合并与 Steam Windows 正式版 Build `27252273`（Depot `5088121` 清单 `7010446725003913873`，回滚基线 Build `27250046`）发布上线、SteamCMD 隔离下载 7 文件 SHA-256 核验与离线 Vulkan 冒烟，以及四语补丁说明发布回读（Event ID `708916870625886245`，`https://store.steampowered.com/news/app/5088120/view/708916870625886245`）。后续继续按 [NIGHTLY_QUEUE.md](file:///d:/AI项目/水浒/开发工程/docs/NIGHTLY_QUEUE.md) 推进 **N5** 与 **N6**，并在下一版更新前登记 Build `27252273` 旧档兼容身份。

## 2026-12-09 全部 30 项成就图标重绘完成并已上线 Steamworks（`stats` Rev 3）

已完成全部 30 项成就图标（60 张 `256×256` 北宋金漆水墨解锁/锁定 PNG）重绘、Steamworks 批量上传与发布（0 待发布差异，社区成就页回读生效）及仓库 `assets/ui/achievements/` 同步（下次发布新游戏构建时一并打入游戏内成就面板）。后续继续按 [NIGHTLY_QUEUE.md](file:///d:/AI项目/水浒/开发工程/docs/NIGHTLY_QUEUE.md) 推进 **N5** 与 **N6**。

## 2026-12-09 Steamworks 8 语商店页、成就与 Rich Presence 全部补齐上线

已完成 App `5088120` 全部 30 项成就 8 语（`60 / 60` × 8，`stats` Rev 2 / `common` Rev 9）、Rich Presence 8 语 VDF（`localization` Rev 3）及 Steam 商店页 8 语支持语言与全部 8 语简介／详情（Store Rev 10）公开发布与公开商店页逐语回读。后续按 [NIGHTLY_QUEUE.md](file:///d:/AI项目/水浒/开发工程/docs/NIGHTLY_QUEUE.md) 推进 **N5**（剩余 7 关 8 语 UI 干涉巡检）与 **N6**（低风险性能热点打磨）。

## 2026-12-09 Steam Windows 正式版 Build 27250046（8 语大版本）已上线（四语公告公开回读完成）

已完成 `main` 快进合并（`48d0a2c2`）与 Steam Windows 正式版 Build `27250046`（Depot `5088121` 清单 `2135818665228629938`，回滚基线 Build `27231033`）发布上线、SteamCMD 隔离下载 7 文件 SHA-256 核验与离线 Vulkan 冒烟，以及四语补丁说明发布回读（Event ID `708916870625886232`，`https://store.steampowered.com/news/app/5088120/view/708916870625886232`）。后续按 [NIGHTLY_QUEUE.md](file:///d:/AI项目/水浒/开发工程/docs/NIGHTLY_QUEUE.md) 推进 **N5**（剩余 7 关 8 语 UI 干涉巡检）与 **N6**（低风险性能热点打磨），并在下一版更新前登记 Build `27250046` 旧档兼容身份。

## 2026-12-09 8 语新版独占 600 秒六入口 Vulkan 长测全绿通过（N4 完成，技术发布放行就绪）

已完成夜间队列 **N4**：在宿主机空闲窗口（起步空闲内存 `8.95 GB`、0 并发 Godot/游戏进程）独占通过 600 秒六入口 Vulkan Forward+ 长测（实跑 `604.826` 秒、37 次进出、各分钟最高 P95／P99 `14.223 / 14.594 ms`、退出码 `0`、0 警告、0 孤儿节点、显存 `-2.0 MiB`、`object_count -11`、`passed: true`、`failures: []`；首轮 `610.870` 秒退出瞬时偶发 `ObjectDB` 警告已如实保留于 `D:\CodexTemp\shuihu_n4_soak_20261209_run1`）。至此 8 语新版全部技术发布门槛（N1–N4）已达成，待用户授权后可安排 `main` 合并与 Steam 发布，或按 [NIGHTLY_QUEUE.md](file:///d:/AI项目/水浒/开发工程/docs/NIGHTLY_QUEUE.md) 继续推进 **N5**（剩余 7 关 8 语 UI 干涉巡检）。

## 2026-12-09 8 语新版 Windows 候选包导出、包内探针与离线冒烟通过（N3 完成）

已完成夜间队列 **N3**：在隔离目录基于 `5813247f` 完成 `Windows Steam Split` 冻结导出（`EXPORT_RC=0`，工作区 0 未跟踪 `.import` 残留；`LiangshanHeroes.exe` `104,886,784` 字节 / `LiangshanHeroes.pck` `1,752,045,440` 字节）、[steam_package_probe.gd](file:///d:/AI项目/水浒/开发工程/tools/steam_package_probe.gd) **1,742/1,742 PASS**（8 语清单与 7×5,381 词典、109 传记、172 脚本）、无头原生 DLL 加载冒烟（`EXE_SMOKE_RC=0`）与 `1280×720` Vulkan Forward+ 离线启动冒烟（`VULKAN_SMOKE_RC=0`，0 报错，临时构建目录已清理）。下一步按 [NIGHTLY_QUEUE.md](file:///d:/AI项目/水浒/开发工程/docs/NIGHTLY_QUEUE.md) 在 0 并发 Godot 窗口推进 **N4**（独占 600 秒六入口 Vulkan 长测）或无阻塞条目 **N5**。

## 2026-12-09 Build 27231033 27 进程全模式旧档兼容复验通过（N2 完成）

已完成夜间队列 **N2**：使用 Steam 正式版 Build `27231033` 隔离生成的 `level1`–`level8` 与 `classic30` 首代旧档，在当前 8 语候选（`41fe5ace`）18 个独立 Vulkan Forward+ 进程中完成续玩恢复、实帧推进（`+24` tick）、二代再保存与独立重启复读闭环，**9/9 模式、27 进程、261/261 检查项 PASS**（0 报错，收据 `qa/battle_entry_timing_20261116/windows_build_27231033_compat_41fe5ace.json`）。下一步按 [NIGHTLY_QUEUE.md](file:///d:/AI项目/水浒/开发工程/docs/NIGHTLY_QUEUE.md) 推进 **N3**（8 语新版 Windows 候选包导出、包内探针与离线冒烟）。

## 2026-12-09 8 语好友状态收尾、Build 27231033 登记与夜间验收队列建立

已完成 8 语 `steam_presence.gd`（支持惰性词典包）、`run_campaign_save_version.gd` Build `27231033` 身份登记及 `verify_platform_exports.py`/`run_rts_refinement_qa.py` 8 语与稀疏检出适配，通过 `manage_locales.py status` 7/7 100% 与私有快照 `steam_presence_regression_qa.gd` **115/115 PASS**。同步建立 [NIGHTLY_QUEUE.md](file:///d:/AI项目/水浒/开发工程/docs/NIGHTLY_QUEUE.md)（N1 已完成），下一步按序列推进 Build `27231033` 27 进程旧档兼容（N2）、8 语 Windows 候选导出与冒烟（N3）、独占 600 秒六入口 Vulkan 长测（N4）及剩余 7 关 8 语 UI 干涉巡检（N5）。

## 2026-12-08 全工程 UI 一致性收口完成（8 语布局／标点 + 色板与返回规范）

已完成 `Localize.is_wide_locale()` / `sentence_period()` 统一（消除全部 5 处 `locale == "en"` 硬编码）、战役卡片跨语高度节奏优化、设置页统一宽版列宽与分段按钮留白、`SteamPanels` 主题与 `Esc` 返回补齐、驻守／1v1 暖纸色板收口及双编辑器返回文案统一，真 Vulkan `1280×720` 20 屏一致性专项 25/25 PASS + 战斗 HUD 四语 8 屏全绿。后续拟推送新一版 Steam 更新时，可在 `run_campaign_save_version.gd` 登记 Build `27231033` 后统一走成品导出、旧档兼容与长测验收。

## 2026-12-08 新增四语（韩／俄／德／西）UI 干涉审计与 3 处修复完成

已完成 `ko`/`ru`/`de`/`es` 在 `1280×720` 真 Vulkan 下的 16 屏 UI 干涉审计（主菜单／战役选关／第二章战斗 HUD／暂停菜单），并修复主菜单全屏按钮西语右越界（`scripts/menu.gd`）、俄／德语 HUD 紧凑底栏信息按钮贴边及德语第二章标题词中折行（`de.json`/`ru.json`），复验全部 16 屏 0 重叠、0 文本溢出、0 视口越界。后续拟推送新一版 Steam 更新时，可在 `run_campaign_save_version.gd` 登记 Build `27231033` 后统一执行成品导出、旧档兼容与长测验收。

## 2026-12-08 新增韩语、俄语、德语、西班牙语 4 门全量词典（支持 8 语）

已完成韩语（`ko`）、俄语（`ru`）、德语（`de`）、西班牙语（`es`）4 门全量 5,381 条词典翻译与启用，通过 `NotoSansCJK` 0 缺字检查、`manage_locales.py status` 7/7 100% 及 Godot 8 语运行时专项 55/55 PASS。后续拟对外推送新一版 Steam 更新时，可在 `run_campaign_save_version.gd` 登记 Build `27231033` 身份后统一走导出、旧档兼容与长测验收。

## 2026-12-08 多语言系统升级为清单驱动单语扁平词典（为扩展多语种就绪）

已完成 `assets/localization/manifest.json` + 单语扁平词典（`zh_TW.json`、`en.json`、`ja.json`）+ `scripts/locale_pack_loader.gd` 惰性加载改造及 `tools/manage_locales.py` 导出/校验工具，并通过 `status` 100%、Godot 专项 38/38 PASS 与 `level1` 真 Vulkan 两进程旧档闭环 29/29 PASS。后续如需新增韩语、俄语、德语等语种，可直接通过 `manage_locales.py export --lang <xx>` 生成模板并启用。

## 2026-12-08 Steam Windows 正式版 Build 27231033 已上线（四语公告公开回读完成）

已完成 `main` 合并与 Steam Windows 正式版 Build `27231033`（Depot `5088121` 清单 `8676499768117947517`，生产源码 `e9202c68`）发布上线、SteamCMD 隔离下载 7 文件 SHA-256 核验与离线冒烟，以及四语补丁说明发布回读（Event ID `680768739393670674`，`https://store.steampowered.com/news/app/5088120/view/680768739393670674`）。后续按计划推进本机 Steam 客户端实机更新验证与真人首玩体验收集。

## 2026-12-08 候选 a84843b2 导出、冒烟与 600 秒六入口长测全绿通过（技术放行就绪）

已完成 `a84843b2` Windows Desktop 候选导出（`LiangshanHeroes.exe`，`1,422,412,168` 字节，SHA-256 `C759242CC60841F4E5657A3499204D42428CD843265EAB132119986B242B3A69`，`EXPORT_RC=0`，离线冒烟 `EXE_SMOKE_RC=0`）与独占 600 秒六入口 Vulkan Forward+ 长测全绿通过（实跑 `613.558` 秒、38 次进出、P95／P99 `14.165 / 14.486 ms`、0 警告、0 孤儿节点、`passed: true`, `failures: []`）。至此所有技术发布门槛（旧档兼容 27 进程 261/261 PASS + 600 秒全绿长测 + 导出与冒烟）已全部达成，待用户明确授权后可执行 `main` 合并与 Steam 发布（真人首玩体验另行安排）。

## 2026-12-08 Steam Build 26921663 旧档兼容复验全绿通过（27 进程 261/261 PASS）

已在 `scripts/run_campaign_save_version.gd` 登记 Steam 正式版 Build `26921663` 身份并补齐 `assets/campaign/environment/level7/*.png.import`（10 份），完成 `level1`–`level8` 与 `classic30` 共 9 模式、27 个隔离 Windows Vulkan 进程的旧档生成→续玩推进→二代再保存→独立重启复读全闭环，**261/261 PASS**。下一步：在宿主机空闲窗口重新导出 Windows 候选包并补跑完整 600 秒六入口全绿长测。

## 2026-12-08 候选 2e63a14e Windows 导出与离线冒烟完成（600 秒正式长测待空闲窗口补跑）

已完成 `2e63a14e` Windows Desktop 候选导出（`LiangshanHeroes.exe`，`1,422,412,712` 字节，SHA-256 `B14F3131EABB057E9F4F178E6FEEA82DEBB44FC4B5764946A10015DB37B4D14F`，`EXPORT_RC=0`）及隔离离线启动冒烟（`EXE_SMOKE_RC=0`）。源码树 600 秒长测第 2 轮前 6 分钟 19 次进出全绿（P95／P99 `14.097–14.172 / 14.340–14.988 ms`、0 警告、0 报错），但因宿主机常驻后台内存/磁盘竞争触发第 20 次切图 25 秒源码散文件校验超时，暂不作正式放行收据。下一步：待宿主机空闲内存充裕时补跑 600 秒全绿收据 + Build `26921663` 旧档兼容复验。

## 2026-12-04 第二章江州劫法场起事快捷按钮与 HUD 悬浮提示细节打磨

已完成第二章「选中 · 李逵与燕顺」快捷按钮及 HUD 资源条／小地图／选区图标四语悬浮提示打磨（0 新增实例字段，存档兼容），并通过第二章/HUD 专项 40/40、第二章真 Vulkan 两进程存读档（双 `RC=0`、9/9 PASS）、等价回归 24/24、HUD 专项 34/34 验证。后续拟发布前统一导出 Windows 成品并复跑完整 600 秒长测。

## 2026-12-04 交战物理热路径优化（群体分离／索敌／寻路网格）

已完成 `crowd_separation.gd`、`unit.gd`、`battle.gd` 与 `game_map.gd` 的交战物理热路径优化（0 新增实例字段，存档兼容）：126 单位归一化对照 `separation` -6.6%、`grid` -6.0%、总物理 -3.2%；等价回归 24/24、HUD 专项 34/34、第 8 关两进程 Vulkan 恢复 14/14 全过。后续拟发布前统一重新导出 Windows 成品并复跑完整 600 秒长测。

## 2026-12-04 本体 HUD 逐帧性能打磨与英雄头像栏悬浮提示／复活倒计时优化

已完成一轮本体 HUD 逐帧性能优化与英雄头像栏体验打磨（0 新增 `Battle`/`Unit`/`Level` 字段，存档兼容）：
- `HUD._process()` 由 181–210 us 降至 **28.0 us**（-85%～-87%），`Battle._process()` 为 **71.0 us**；`HeroChip` 新增四语桌面悬浮提示卡与阵亡复活倒计时视觉（`catalog.json` +9 条四语词条）。
- 已通过 HUD 专项 34/34、等价回归 24/24、第 8 关两进程 Vulkan 存读档 14/14，以及独占 95 秒六入口 Vulkan 短程诊断（`98.699` 秒、7 次进出、`runtime_checks_passed: true`、`failures: []`、P95／P99 `14.072／14.283 ms`、0 孤儿节点）。后续如拟对外发布，需重新导出 Windows 成品并复跑完整 600 秒长测。

## 2026-12-04 候选 d5e8675d 存档修复、第 8 关两进程 Vulkan 复验与 600 秒长测全绿通过

在第 8 关真实两进程 Vulkan 存读档复验中捕获并修复一处发布级存档回归（提交 `d5e8675d`）：先前优化 `Localize.bind_text()` 时写入 `Localize._bindings` 的缓存键被 `run_campaign_presentation_state.gd` 严格字段白名单拦截（`UNKNOWN_LOCALIZATION_FIELD`）。现已将缓存迁至独立 `_bind_text_cache` 字典，保持 `_bindings` 结构 100% 原始纯净，同时保留 60 Hz 零分配快路径。

基于 `d5e8675d` 完成三项隔离实机验证（全部使用隔离 `APPDATA`、`STEAM_DISABLED=1`，未上传 Steam、未动 `main`）：
- **第 8 关两进程真实 Vulkan 存读档闭环**：进程 1 正常菜单进场、核对「选中 · 柴进与乐和」四语实时切换与纯选人不自动移动、暂停后走正式 `ContinueFlow.request_save_exit()` 写槽退出（`RC1=0`）；进程 2 独立重启后 `ContinueFlow.request_continue()` 读档恢复，按钮、暴露提示、放行提示、入牢自动收起及「派时迁去举火」接续 **14/14 PASS**（`RC2=0`，0 泄漏）。
- **Windows 候选导出与离线冒烟**：导出 `LiangshanHeroes.exe`（`1,422,397,288` 字节，SHA-256 `1792DBAE35B6FF793E6BCEC6AAD29E8C8A0F752DB2EED099DC220CA2EE4E1E67`，退出码 `0`），隔离 Vulkan Forward+ 离线启动冒烟退出码 `0`。
- **独占 600 秒六入口 Vulkan Forward+ 长测全绿通过**（起步空闲内存 5.58 GB，实跑 `602.277` 秒、10 个完整分钟、31 次进出、退出码 `0`、0 警告、0 孤儿节点）：各分钟最高 **P95／P99 为 14.469／21.881 ms**（门槛 16.7／33.3 ms），全程最差单帧 `258.223 ms`；热基线后 `working_set_bytes` +43.7 MiB、`private_bytes` +42.8 MiB、`godot_static_bytes` +0.5 MiB、`render_texture_bytes` -0.7 MiB、`render_buffer_bytes` -1.3 MiB、`render_video_bytes` -2.0 MiB、`object_count` -11、`resource_count` +2、`node_count` 0、`campaign.cfg` 字节未变，全部指标 `recovery_passed=true`、`monotonic_growth_detected=false`（`acceptance_eligible: true`, `passed: true`, `failures: []`；真人首玩节奏/平衡体验仍另行记录）。

## 2026-12-04 第八章大名府新增「选中 · 柴进与乐和」任务栏快捷按钮

《智取大名府》开局与潜入阶段在任务栏新增「选中 · 柴进与乐和」（`daming_select_insiders`，已登记至 `CampaignMission.LEVEL_BUTTON_IDS["level8"]`），不新增任何关卡实例字段，保持旧档兼容：
- 仅在战斗开始后、尚未解救且柴进/乐和未全部进入牢院前显示；点击后同时选中在场内应并将镜头定位至距目标更远者，不自动下令移动。
- 按当前局势给出对应状态提示（暴露时提示退回蔡福家停留 3 秒重整乔装；牢院放行后提示带二人入内院再由时迁举火）；二人均进入牢院后按钮自动收起，无缝交由「派时迁去举火」接续。
- 已在 `assets/localization/catalog.json` 补齐 5 条四语词条（简中／繁中／英语／日语）。
- 源码树无头功能与声明审计回归 46/46 通过（含 `LevelState.audit_declarations("level8")`、四语实时切换、暴露/放行/入牢全状态流转，退出码 0；属源码树专项验证，真机渲染与发布前完整验收待后续打包一并执行）。

## 2026-12-04 悬停检测剔除、候选包导出与 600 秒六入口长测记录

提交 `0b67c80b` 在 `Battle._hover_kind_at()` 中增加等距 X 坐标（`pos.x - pos.y`）提前剔除，并清理了重新导入时在 `assets/campaign/environment/level7/` 生成的 10 个未跟踪 `.png.import` 文件。源码树等价性脚本 24/24 通过，146 单位空地悬停 `Battle._process` 从 175 us 再降至 98 us（较优化前 262–286 us 累计降约 65%）。

在隔离目录完成 `0b67c80b` 的 Windows Desktop 正式导出（`LiangshanHeroes.exe`，1,422,366,728 字节，SHA-256 `F564D1A2FF8736345301C2CBEB08FCFBD04A3DC2D3E6F646C342DC2BCCF4E639`），隔离离线启动冒烟退出码 0（未上传 Steam，未动 `main`）。

在独占引擎槽位运行 600 秒六入口 Vulkan Forward+ 长测（实际 617.3 秒、10 个完整分钟、34 次进出、隔离 `APPDATA`、`STEAM_DISABLED=1`）：
- 帧时与引擎内部指标全项通过：各完整分钟最差 P95／P99 为 14.245／14.718 ms（门槛 16.7／33.3 ms），全过程最差单帧 184.712 ms（较历史 304–340 ms 明显收敛），0 警告，0 孤儿节点；热基线后 `private_bytes` +28.9 MiB、`godot_static_bytes` +0.4 MiB、`render_texture_bytes` -0.7 MiB、`render_video_bytes` -2.0 MiB、`object_count` -10、`resource_count` +2 均通过收敛检查。
- 原始失败项如实保留：`working_set_bytes` 由热基线 1,035.7 MiB 回升至 1,521.2 MiB（+485.5 MiB，超过 128 MiB 门槛，且仍低于平稳的 `private_bytes` 2,018.6 MiB），导致该轮长测脚本总状态返回 FAIL，不作为正式发布放行收据，后续打包发布前需在物理内存空闲状态下复跑确认。

## 2026-12-04 入口文档同步与进场/交战长尾优化

已同步更新根目录 `README.md`、`CHANGELOG.md` 与 `docs/README.md`，对齐 Steam Windows 正式版 Build 26921663（源码 `6c84c543`）及 2026-11-25 发布的 Build 26918086 / 26915924 回执与公告链接。

在本地源码树（Godot 4.6.3 Windows Vulkan Forward+、隔离 `APPDATA`、`STEAM_DISABLED=1`）完成进场与实战热点剖析及低风险优化，不新增 `Battle` / `Unit` 实例字段，不改动玩法与存档格式：
- 进场长尾：`CampaignEnvironmentArt.surface()` 在 Windows 上保留 5 张共享地表贴图，避免切关/重开/续玩后同步重复解码 WebP；`AbilityVisuals.apply()` 增加有界纯缓存；`Battle._install_target_cursor()` 与 `Battle._build_dapple()` 复用静态 CPU `Image`。同机对照下，热切图 `prepare_entry_map` 从 322.4／323.4／215.6 ms（skirmish／level5／level1）降至 38.7／38.2／22.8 ms（-88%～-89%），`install_cursors` 从 3.0–3.5 ms 降至 0.01–0.02 ms，`AbilityVisuals.apply` 热耗时从 6.4 ms 降至 2.0–2.5 ms。
- 交战与渲染热循环：`LiangshanScenery` 缓存静态树冠包络与芦苇迷雾探测格索引并按单位包围盒裁剪，10 Hz 景物检查从 1.27 ms 降至 0.47 ms（-63%）；`CampaignScenery` 预计算单位屏幕坐标避免嵌套投影；`Battle._hover_kind_at()` 合并为单遍短路扫描（空地悬停 262–286 us → 160 us）；`Battle._grid_build()`、`_aura_pass()`、`Unit`（`_gameplay_rng_fault`、`TributeCartWheel` 短路、`_dust` 原地压缩、`_movement_watchdog`）及 `Localize.bind_text()` 去除高频分配与冗余重绘，126 单位压测单帧物理总耗时从 5.17 ms 降至 4.61 ms（-11%），level5 从 1.66 ms 降至 1.40 ms（-16%）。

源码树等价性脚本 24/24 通过；六模式 75 秒短程真实 Vulkan 诊断（6 次完整进出）最差分钟 P95／P99 为 14.124／14.404 ms、0 警告、0 孤儿节点，单轮热基线后显存/资源/节点零增长（短测不含正式 600 秒发布验收，导出成品与完整 10 分钟长测待打包发布前另行执行）。

## 2026-11-25 Windows 三关战役更新发布

Steam 正式分支已更新到 Windows Build 26921663。Windows depot 5088121 的清单为 5048782531594136459。从正式分支重新下载的七个文件与候选 6c84c543 的 SHA-256 全部一致，独立启动通过。现有 Steam 账号的统计和云存档读取通过。 [Steam 发布验收](../qa/battle_entry_timing_20261116/windows_steam_release_26921663.json)

黄泥冈可一键派待令货车走北坡。祝家庄可比较正攻与内应的用时和伤员结算。三败高太尉选中火船时会显示火攻范围。真人首玩招募按当前安排暂缓。 [本版技术验收](../qa/battle_entry_timing_20261116/windows_campaign_routes_6c84c543.json)


## 2026-11-25 Windows 三关战役候选验证

候选 6c84c543 已走通黄泥冈北坡交付、祝家庄正门和偏门，以及三败高太尉的火船范围。黄泥冈复验确认两个北坡按钮已登记，可保留已下达的命令，独立重启后能继续交齐七车共十一件，撤离结算演义 4/4。祝家庄两路均完成营救和收军，结算显示本局耗时和伤员去向，四语通过。高太尉实机画面核对火船效果半径，火船和实际移动命令经保存重启保留，举火后以撤离操作接续。

由当前正式 Build 26918086 创建的八章及经典 30 波存档通过 27 个 Windows Vulkan 隔离进程复验。六入口长测完成 89 次进场，最差完整分钟 P95／P99 为 56.528／174.705 毫秒，超出发布门槛。本轮最长一次进场帧间隔约 1189.9 毫秒。真人首玩招募按当前安排暂缓，目前暂无体验记录。 [战役候选验收](../qa/battle_entry_timing_20261116/windows_campaign_routes_6c84c543.json)

第八章首次保存成功后触及验收工具的退出时限。同一成品用全新隔离档案单独复测，正常退出与重启均通过。

同机六入口短测每包至少 120 秒。正式版 26918086 与本候选最差完整分钟 P99 分别为 149.696 和 190.572 毫秒，两轮采样均记录到另一个 Godot 进程。正式性能放行仍以完整长测为准。

同一 Windows 成品的独立长测完成 88 次进场。最差完整分钟 P95／P99 为 169.290／634.282 毫秒，仍超出发布门槛。最长一次进场帧间隔为 1871.7 毫秒。

第二轮竞技场的 1871.7 毫秒原始间隔中，有 1548.1 毫秒与测试脚本同步查询 Windows 内存的时段重叠。改用进程外内存采样后，同一 Windows 成品的六入口短测里，脚本读取一次缓存的最长耗时为 51.2 毫秒。最差完整分钟 P95／P99 仍为 93.384／205.374 毫秒。进程外采样的六入口长测完成 96 次进场，最差完整分钟 P95／P99 为 16.584／32.169 毫秒，达到门槛。最长进场帧间隔为 325.5 毫秒。启动前观察到空闲窗口，运行中 115 次观测里有 72 次出现其他引擎进程。


## 2026-11-25 Windows 操作更新发布

《水浒英雄传：八幕战役》Windows Build 26918086 已在 Steam 正式分支上线。Steamworks 回读 Windows depot 5088121 的清单为 7002951564687617430。从正式分支全新下载的七个文件与验收候选 3cb48869 的 SHA-256 全部一致，独立离线启动退出 0。

本版支持用任务栏和左键拖动布置钩镰队。在从已有战役存档续玩后，可以在战败时点一次回到原检查点，或结束本局。关闭战败选择窗口后仍可继续原存档。Build 26915924 的八章和经典 30 波存档均通过兼容验收。Steam 现有账号统计和云档读取成功，客户端自动更新了同步时间，战役进度、设置和语言数据与前次云档核验一致。 [Steam 发布验收](../qa/battle_entry_timing_20261116/windows_steam_release_26918086.json)


## 2026-11-25 Windows 战役操作候选六入口长测

候选 3cb48869 在 Windows Vulkan 隔离桌面跑了 606.3 秒，完成 98 次进场。按完整分钟统计，最差 P95／P99 为 7.629／11.440 毫秒，通过 16.7／33.3 毫秒门槛。该轮最大进场帧间隔 304.229 毫秒。 [六入口原生测量](../qa/battle_entry_timing_20261116/windows_checkpoint_six_entry_3cb48869.json)


## 2026-11-25 Windows 正式版 26915924 存档兼容

从 Steam 公开下载的 Build 26915924 在八章战役和经典 30 波分别生成存档。候选 3cb48869 逐场续玩、再保存及独立进程重读，27 个 Windows Vulkan 隔离进程共通过 317 项，原始槽位和运行账本的首代哈希一致。兼容名单核对该正式版的内容与 EXE／PCK 联合身份。

同一候选另有 125 项检查覆盖钩镰队鼠标布阵、四语提示和战败检查点。触发窗口关闭事件后，原存档仍可从新进程继续。结束本局后，终局槽位会阻止再次继续。 [Windows 验收记录](../qa/battle_entry_timing_20261116/windows_26915924_save_round_trip_3cb48869.json)


## 2026-11-25 Windows 检查点候选六入口帧时复测

对同一成品 e4489775 独立运行 604.3 秒，六入口 98 次实战及关键节点释放通过，战役进度保持字节一致。十个完整分钟的最差 P95／P99 为 5.86／7.63 毫秒，通过 16.7／33.3 毫秒的门槛。最长进场绘制间隔为黄泥冈的 138.60 毫秒。本次无运行错误或警告。 [复测记录](../qa/battle_entry_timing_20261116/windows_checkpoint_e4489775_retest_soak.json) · [首轮记录](../qa/battle_entry_timing_20261116/windows_checkpoint_e4489775_first_soak.json)

## 2026-11-25 Windows 检查点候选八章旧档验收

e4489775 从 Windows Steam Build 26873421 的原始八章存档逐章继续、移动、再保存，并用独立进程打开新一代保存。16 个隔离进程共通过 200 项，八章原件及其隔离首代副本的存档与账本均保持字节一致。 [八章旧档验收](../qa/battle_entry_timing_20261116/windows_checkpoint_e4489775_eight_legacy_saves.json)

Steam 发布指南已对齐冻结文件直接上传与 ZIP 两条入口。拆包版核对 EXE、PCK 和五个依赖及许可文件。 [Steam 发布指南](STEAM_RELEASE_GUIDE.md)

## 2026-11-25 Windows 检查点候选首次六入口长测

候选 e4489775 在 Windows Vulkan 1280×720 隔离进程中运行 602.1 秒。六入口 96 次实际交战及场景释放通过，战役进度字节一致，运行日志错误和警告均为零。

第 7 分钟 P95／P99 为 18.96／44.82 毫秒，超过 16.7／33.3 毫秒门槛。第 9 分钟 P99 为 35.33 毫秒。两分钟分别有 104 和 90 次超过 33.3 毫秒的绘制间隔发生在交战阶段。最长进场绘制间隔是经典驻守的 340.35 毫秒。本轮帧时验收未通过，独立验证旧档后再用同成品复测。 [首轮 Windows 长测](../qa/battle_entry_timing_20261116/windows_checkpoint_e4489775_first_soak.json)

## 2026-11-25 Windows 战败后从检查点重试

从已保存的战役继续后，如果本局败北，可点击「从检查点重试」恢复原槽位，或选择「结束本局并查看结算」。继续和重试使用同一组存档校验。完成本局结算后，已结束的存档仍会被拦截。

候选 e4489775 在 Windows Vulkan 960×540 的两个隔离进程共通过 88 项。关闭再启动后，两次触发受控战败，实际点击了检查点重试和结束本局。重试回到第 1 代保存的资源、队伍和据守命令，原槽位与战役进度摘要一致。结束后战败账本进入第 3 代，旧槽位保持，续玩被拦截且未发放奖励。四语按钮均通过。该专项使用离线进度，Steam 账号验收与六入口帧时另行验证。 [Windows 验收记录](../qa/campaign_cavalry_escort_20261116/windows_checkpoint_retry_e4489775.json)

## 2026-11-25 Windows 连环马鼠标布阵

任务栏「布阵 · 钩镰队」选中可用钩镰手，接着用鼠标左键拖出阵线。Esc 可取消，Alt 加右键拖动继续可用。暂停时取消未划出的阵线，已经下达的据守位置随存档恢复。

从正常出征进入 Windows Vulkan 960×540 窗口，实际点选与拖动、四语提示、暂停保存和独立进程续玩共 71 项通过。两种拖法给出相同的据守位置。首轮候选遗漏手势字段分类，保存被拒绝。复验候选 b4704ff6 将该字段标为临时输入，恢复后槽位摘要与保存时一致。 [Windows 验收记录](../qa/campaign_cavalry_escort_20261116/windows_mouse_formation_b4704ff6.json)

## 2026-11-25 Windows Steam 正式版 26915924

Steamworks 的正式分支 `default` 已回读为 Build 26915924，Windows Depot 5088121 的清单为 `6846342387370384249`。独立 SteamCMD 从公开分支重新下载安装，七个文件的 SHA-256 与发布源逐项一致。使用下载版 EXE 在隔离离线配置中启动，退出码为 0，日志错误 0。本次从已验收目录直接上传。

补丁说明关联 Build 26915924，已逐页核对简中、繁中、英语和日语公开公告的标题及正文。 [Steam 公告](https://store.steampowered.com/news/app/5088120/view/680768104678031405?l=schinese) · [发布验收](../qa/battle_entry_timing_20261116/windows_steam_release_26915924.json)

## 2026-11-25 Windows 成品续玩、Steam 读取与标准帧时复测

08d41e35 的 Windows 成品在独立验收窗口完成 97 次实战和进退。最差完整分钟 P95/P99 为 8.28/12.63 毫秒，标准帧时复测通过。首次标准长测的失败记录仍保留。

正式版 Build 26873421 的八章旧档各经过续玩、再保存、独立进程读取，新旧代存档验证通过。Steam 原生启动完成账号统计和云档读取，客户端按现有流程自动同步。战役进度、设置和语言与此前的云档收据一致，只有同步时间变化。 [本批验收](../qa/battle_entry_timing_20261116/windows_loading_08d41e35_release_checks.json)

## 2026-11-25 Windows 单调时钟候选首次标准长测

08d41e35 在六入口完成 97 次进退和实战，进度校验、关键节点释放均通过。十个完整分钟的最高 P95 为 11.15 毫秒。第 5 分钟 P99 为 34.44 毫秒，超过 33.3 毫秒门槛。该分钟 130 个超过门槛的绘制间隔中，102 个发生在实战阶段。最长 1v1 进场间隔约 420 毫秒，场景挂载后占主要部分。原始失败保留，同成品另行在不执行其他验证和构建的窗口复跑。 [首次长测](../qa/battle_entry_timing_20261116/windows_loading_wall_clock_08d41e35_standard_first.json)

## 2026-11-25 Windows 加载超时按实际经过时间计算

前一成品 d9e16809 完成六入口长测 97 次，最差完整分钟 P95/P99 9.69/22.35 毫秒。受控的暂停渲染试验结束时，加载仍未返回。 [前一成品长测](../qa/battle_entry_timing_20261116/windows_loading_recovery_d9e16809_standard.json)

新版 08d41e35 改用单调时钟。在隔离 Windows 成品中屏蔽渲染完成信号，1v1 在 25.018 秒提示返回选关。点击返回后可从同一难度页重新进入并执行右键移动，重复确认没有启动第二个加载流程。另有自定义驻守、1v1 和高太尉三入口共六次恢复后进场。新成品的完整帧时和八章旧档另行验收。 [实际超时记录](../qa/battle_entry_timing_20261116/windows_loading_wall_clock_08d41e35.json)

## 2026-11-25 Windows 进场对照与加载恢复

正式 Build 26873421 与候选 Build 26914334 在同机、1280×720、Vulkan、60 帧上限和隔离账号设置下完成 72 次操作。两版分别验证自定义驻守、1v1 和《三败高太尉》的加载反馈、首帧、开战与移动命令。自定义驻守首帧中位数 172.76 → 121.33 毫秒，高太尉 156.02 → 114.47 毫秒，1v1 84.70 → 100.28 毫秒。历次最长约 1.42 秒的自定义驻守停顿和 1v1 超时在本次短测中均未出现。 [对照收据](../qa/battle_entry_timing_20261116/windows_entry_release_candidate_pair_20261125.json)

Windows 候选 d9e16809 的加载界面可用取消按钮或 Esc 返回，25 秒后提示返回选关重试。实际 Windows 包验证了鼠标取消、Esc 返回、在 1v1 已准备的战场挂载前触发超时、四语提示及三个入口的再次进场和右键下令。超时回调由测试触发；记录保留完整帧时长测门槛。 [恢复收据](../qa/battle_entry_timing_20261116/windows_loading_recovery_d9e16809.json)

## 2026-11-25 Windows 地图正向投影

平地图直接使用等距矩阵，有高差的地图从当前高度场取样一次，保留原有向量换算顺序。同一 Windows Vulkan 成品中交替运行两种投影，3,816 个实战单位位置及地图边界坐标逐一相同。配对计时的中位降幅在有高差地图为 13.0–13.1%，平地图为 43.6–43.7%。这些数据衡量投影函数本身。

Windows 候选 2449db1d 在 1280×720 隔离窗口走六入口，19 次实际交战、返回及关键节点释放通过；3,816 个坐标与原公式逐一相同。原生包导入和导出通过，运行输入的差异集中在地图脚本。 [Windows 对照收据](../qa/battle_entry_timing_20261116/windows_map_projection_2449db1d.json)

## 2026-11-25 Windows 孙立绕行候选六入口十分钟验收

Windows 候选 9b48bd57 在 1280×720 Vulkan 隔离窗口运行 606.9 秒。六入口 97 次实际交战、关键节点释放和存档校验均通过。孤立节点 0，结束私有内存比首轮多 25.9 MiB。祝家庄绕行、续存和通关另有同一成品的专项验收。

最差完整分钟 P95／P99 为 17.75／51.88 毫秒，超出 16.7／33.3 毫秒的标准帧时门槛。超标分钟里大于 33.3 毫秒的帧间隔共 134 个，其中 105 个在交战中。进场最长帧间隔为 1v1的 548.8 毫秒。最长完整交战帧间隔为 124.2 毫秒，期间有 6 步物理更新。 [Windows 长测收据](../qa/battle_entry_timing_20261116/windows_zhu_north_9b48bd57_six_entry_soak.json)

## 2026-11-25 Windows 祝家庄孙立绕行北矿

北矿尚未占领、孙立位于矿区东侧时，点击「派孙立去偏门」会先向北绕行，再到偏门旗标。矿区已占领或孙立已绕过时，按当前位置直达旗标。下达派遣时保留玩家选中的部队，前线牵制和接应时机仍由玩家控制。

Windows 候选 9b48bd57 从正常战役入口侦察并用任务栏派遣。途中存档经独立进程继续，路线队列和存档摘要一致，继续后 14.9 游戏秒抵达。另一进程实际牵制、从偏门入庄、救出时迁及收军，413.7 游戏秒取得演义 3/3，包含四语结算。三次隔离离线进程共 43 项通过。通关脚本使用加速模拟。真人首玩与标准帧时门槛分别验收。 [Windows 路线和续玩收据](../qa/campaign_siege_20261116/windows_zhu_north_current_9b48bd57.json)

## 2026-11-25 Windows 原生帧设置六入口复查

同一候选 7261671c 使用成品原生帧设置，在 1280×720 Vulkan 隔离窗口运行 606.4 秒。六入口 97 次实际交战与关键节点释放通过，战役进度字节一致，结束孤立节点 0。

最差完整分钟 P95／P99 为 13.31／31.49 毫秒，0 个完整分钟超过标准帧时门槛。六入口标准长测的对应指标为 19.20／51.17 毫秒。完整分钟的交战阶段分别记录 260 和 548 个大于 33.3 毫秒的帧间隔。最长的完整交战间隔为 129.7 毫秒，期间有 7 步物理更新。 原生帧设置下，最长进场间隔为 289.8 毫秒。两种设置先后各实测一次，按运行记录核对帧时和阶段。原生帧设置一轮为独立诊断。 [Windows 同成品记录](../qa/battle_entry_timing_20261116/windows_reed_native_frames_7261671c_six_entry.json)

## 2026-11-25 Windows 驻守地形准备顺序对照

同一 Windows Vulkan 成品各用独立离线配置测试，比较等待贴图和准备地形的先后顺序。经典与自定义驻守的 12 次进退共通过 192 项，地图格、装饰、开场和镜头位置一致，返回菜单后战场节点均释放。

冷启动同帧选定开战时，从点击到战斗首帧的对照中位数，经典驻守为 565.3 → 647.6 毫秒，自定义驻守为 944.9 → 525.2 毫秒。两种设置各测两次。经典驻守的两对结果均变慢。自定义驻守的两对结果方向相反，串行组里有一次用时 1,345.4 毫秒。选关界面停留 400 毫秒的一组中，18 张贴图的累计等待均低于 0.34 毫秒，提前准备地形的分支未触发。维持现有选关预读流程，试验改动保留在本地候选。 [Windows 对照收据](../qa/battle_entry_timing_20261116/windows_entry_terrain_overlap_15228ef3.json)

## 2026-11-25 Windows 芦苇候选六入口十分钟验收

候选 7261671c 在 Windows Vulkan 1280×720 跑了 602.0 秒。六入口 96 次实际交战与关键节点释放通过，战役进度字节一致，孤立节点 0。收尾私有内存较首轮多 28.9 MiB。

最差完整分钟 P95／P99 为 19.20／51.17 毫秒，本轮未通过 16.7／33.3 毫秒的帧时门槛。超标的三个完整分钟出现 441 个大于 33.3 毫秒的帧间隔，其中 354 个发生在交战中。进场最长间隔为 1v1 的 454.6 毫秒，其中约 447.3 毫秒在场景挂载之后。自定义驻守另一次 418.7 毫秒间隔发生在挂载前。覆盖两段的 Windows 主线程 CPU 时间均为 375 毫秒。 [Windows 长测收据](../qa/battle_entry_timing_20261116/windows_reed_scenery_7261671c_six_entry_soak.json)

## 2026-11-25 Windows 梁山芦苇网格准备

梁山芦苇网格一次分配线段顶点和颜色缓冲。同一丛芦苇相邻顶点复用锚点的雾区结果。场景加载和运行中的网格重建沿用同一套可见性条件。

同地图各交替测 24 次。经典驻守无雾网格构建中位数 2.010 → 1.452 毫秒，部分迷雾时 5.521 → 3.283 毫秒。《三败高太尉》对应为 1.464 → 0.968 毫秒和 3.539 → 2.103 毫秒。两种地图的顶点、颜色及可见性签名相同。Windows 隔离窗口从普通菜单进入战斗，共 26 项通过。 [Windows 网格对照](../qa/battle_entry_timing_20261116/windows_reed_mesh_buffers_7261671c.json)

## 2026-11-25 Windows 梁山进场布景分段

30394b4e 分段复验三入口共 53 次，均完成战斗活动与关键节点释放。之前经典驻守的两次 400 毫秒级峰值这一轮未重现。自定义驻守首次进场有约 82.6 毫秒在等待石地贴图状态。三条路线重进的布景准备中位数分别为经典驻守 21.4 毫秒、自定义驻守 22.0 毫秒、《三败高太尉》18.6 毫秒。 [Windows 分段收据](../qa/battle_entry_timing_20261116/windows_entry_scenery_breakdown_30394b4e.json)

## 2026-11-25 Windows 战役跳过开场对话

Windows 战役的多页开场提供「跳过对话」。回车仍默认继续一页。跳过或读完后进入备战，玩家照常点「开战」。

候选 04a227d6 从普通菜单出征，在 960×540 验过简繁中、英语和日语按钮、回车翻页与实际点击跳过。另走完整对话和 20 关驻守开场，共通过 49 项。 [Windows 操作验收](../qa/battle_entry_timing_20261116/windows_dialogue_skip_04a227d6.json)

## 2026-11-25 Windows 经典驻守挂载前主线程采样

在同一 Windows 候选 30394b4e 的三入口短测里，全系统线程快照的采样耗时中位数为 11.54 毫秒。改查本局主线程后，采样中位数为 153 微秒，定向一轮 51 次进退均完成战斗活动和节点释放。

经典驻守第 28、31 次进退出现 439.0 和 412.3 毫秒绘制间隔，均在战场挂载前。两次从最后一次空闲更新信号到绘制前信号的间隔分别为 433.3 和 406.4 毫秒。区间内主线程 CPU 时间至少 375 和 359 毫秒。各有 27 和 26 个采样点处于执行状态，具体函数仍待定位。 [Windows 线程收据](../qa/battle_entry_timing_20261116/windows_main_thread_wait_30394b4e.json)

## 2026-11-25 Windows 刘唐火船定位

《三败高太尉》备好火船后，任务面板可点「选中 · 刘唐火船」。镜头定位当前火船，便于查看接应船到位情况和举火条件。已有命令保持，举火点和时机由玩家决定。

Windows 候选 30394b4e 在正式 Build 26752476 的备火旧档上验证 960×540 四语按钮、实际点选、普通右键航行、再保存和独立进程继续。正式 Build 26873421 的举火旧档进入后显示撤船入口。两份旧档及原运行账本字节一致，共通过 55 项。 [Windows 验收](../qa/campaign_fire_readiness_20261116/windows_gao_fireboat_30394b4e.json)

## 2026-11-25 Windows 钩镰队候选十分钟验收

候选 eb4964e6 的 Vulkan 长测持续 605.4 秒，六入口 98 次完成战斗活动和关键节点释放。最差完整分钟 P95／P99 为 7.82／14.53 毫秒，通过 16.7／33.3 毫秒门槛。结束私有内存较首轮增加 32.6 MiB，孤立节点为 0。

经典驻守的最长进场绘制间隔为 289.1 毫秒，其中 237.2 毫秒在战场挂载前。 上一帧绘制结束到下一次物理回调相隔 236.4 毫秒，覆盖该段的 Windows 样本记录主线程 CPU 时间 31.2 毫秒。按阶段划分，超过 33.3 毫秒的样本在挂载阶段 147 个、返回阶段 98 个、交战阶段 19 个、开战阶段 2 个。 [Windows 长测收据](../qa/battle_entry_timing_20261116/windows_hook_team_six_entry_eb4964e6.json)

## 2026-11-25 Windows 进场分段与渲染线程对照

Windows 候选 eb4964e6 在 Vulkan 隔离窗口分段复验 140.3 秒，六个入口完成 44 次交战与关键节点释放。《三败高太尉》本轮最长绘制间隔为 100.8 毫秒，点击到首帧最慢 178.1 毫秒。上轮约 1.4 秒的进场峰值未重现。

经典驻守首次进场出现 84.2 毫秒的挂载前绘制间隔。该段完整落在湿岸贴图等待内。资源完成后取回耗时 8 微秒。等待段包含帧间轮询，当前量测没有拆开资源工作线程与渲染等待。

用同一成品直接启动对照。Godot 4.6.3 的独立渲染线程在启动阶段记录 3 次空贴图更新错误，默认线程启动与窗口关闭无错误。当前继续使用默认渲染线程。十分钟验收另行进行。 [Windows 验收收据](../qa/battle_entry_timing_20261116/windows_loading_phases_eb4964e6.json)

## 2026-11-25 Windows 连环马钩镰队选中

十二骑尚未击溃且有至少两名可布阵的钩镰手时，任务面板可点「选中 · 钩镰队」。队伍原有命令与镜头保持，玩家按 Alt 拖动右键划出阵线。按钮只纳入能使用该阵线操作的钩镰手。

Windows 候选 eb4964e6 从普通出征入场，用初始两名钩镰手验证 960×540 四语按钮、实际点选和布阵、保存退出以及独立进程继续。两名钩镰手的据守位置和原保存摘要一致。另用受控状态核对人数不足和十二骑击溃时按钮收起，合计 47 项通过。 [Windows 战役验收](../qa/campaign_cavalry_escort_20261116/windows_hook_team_eb4964e6.json)

## 2026-11-25 祝家庄定位候选 Windows 六入口复验

Windows 候选 6de9015e 的六入口 Vulkan 长测持续 602.1 秒。96 次均进入战斗、完成活动并释放关键节点，隔离配置在测试前后均无战役进度文件。最差完整分钟 P95／P99 为 22.26／53.49 毫秒，未通过 16.7／33.3 毫秒门槛。收尾私有内存较首轮增加 41.6 MiB，孤立节点为 0。《三败高太尉》最慢一次从点击到战斗首帧约 1401 毫秒。 Windows CPU 抽样的系统时钟发生一次回拨，重叠时段未用于 CPU 对齐。 [Windows 长测收据](../qa/battle_entry_timing_20261116/windows_zhu_manor_six_entry_6de9015e.json)

《三败高太尉》最长一次出现约 1,035 毫秒绘制间隔，其中约 947 毫秒发生在战斗场景挂载前。覆盖该间隔的 Windows 样本里，主线程 CPU 时间约 94 毫秒。后续进场跟踪可先缩小挂载前的等待范围。

## 2026-11-25 Windows 祝家庄大营定位

祝家庄在打通任一庄门并发现大营后，任务栏提供「查看 · 祝家庄大营」。点击把镜头移到大营，当前队伍继续执行原命令。大营攻破后按钮随之收起。

Windows 候选 6de9015e 从正常菜单出征，实战先拔南营、再攻正门，在 288.1 游戏秒发现大营。四语与 960×540 窗口的实际点击、正常保存退出及独立重启继续共通过 64 项。恢复后于 115.6 游戏秒内实际攻破大营，原槽位摘要一致。 [Windows 战役验收](../qa/campaign_siege_20261116/windows_zhu_manor_locator_6de9015e.json)

## 2026-11-25 Windows 行军碰撞查询

对照沿用候选 b8d103a8 的六入口实战。三轮分别比较字段读取、邻格存储和仅取实际行军坐标。混合样本含 816 次受阻查询。实际路径样本的 1528 次查询结果一致。竞技场的邻格列表复用每次查询中位数 1.66 → 1.18 微秒。其他入口的实际路径对照耗时上升，当前使用既有碰撞查询。 [Windows 查询对照](../qa/battle_entry_timing_20261116/windows_body_query_comparison_b8d103a8.json)

## 2026-11-25 祝家庄候选六入口复验

Windows 候选 b8d103a8 的六入口 Vulkan 标准长测运行 603.8 秒，97 次实际交战与关键节点释放通过，战役进度字节一致。最差完整分钟 P95/P99 为 9.32/29.49 毫秒，达到门槛。收尾私有内存较首轮结束变化 +35.5 MiB，孤立节点为 0。

本轮第 24 次进场为高俅关，出现 328.4 毫秒绘制间隔，始于加载提示出现之后，结束于战场挂载之前。该次点击至战场首帧 462.6 毫秒。 [Windows 长测](../qa/battle_entry_timing_20261116/windows_zhu_b8d103a8_six_entry_soak.json)

六入口短测在同一单位状态交错比较 525 次。两个写法的网格、深度、可见性和位置一致。加深度检查的写法先跑时，配对耗时中位差为 +36 微秒，后跑时为 -39 微秒。差异随顺序改变，测试分支结束在原写法。 [Windows 配对对照](../qa/battle_entry_timing_20261116/windows_grid_depth_b8d103a8_pairs.json)

## 2026-11-25 祝家庄断援后的任务提示

祝家庄南营断援与正门攻破后，任务栏确认两项进展，提示攻破大营、救出时迁并护送他回前营。先拆南营时孙立照常到前营，正面强攻和偏门接应都可继续。

Windows 候选 b8d103a8 从正常菜单出征。实战在 116.2 游戏秒拔除南营，孙立到前营，随后于 248.7 秒攻破正门。通过付费建设、训练和下令完成，17 项覆盖进程身份、实际战况和两段任务栏的四语显示。四语目录新增一条。真人首玩仍待记录。 [Windows 验收记录](../qa/campaign_siege_20261116/windows_zhu_objective_state_b8d103a8.json)

## 2026-11-25 地图首绘候选与实战长帧

地图首绘候选 ab8842d3 在独立十分钟长测中完成 95 次实战活动和节点释放，进度文件字节一致。最差完整分钟 P95/P99 为 26.00/56.92 毫秒。高俅关最长绘制间隔为 337 毫秒。帧时超出原有门槛，候选保留在本地。超标分钟中，大于 33.3 毫秒的 669 个帧间隔有 499 个发生在实战阶段。后续帧时排查覆盖交战更新和地图进场。 [帧时记录](../qa/battle_entry_timing_20261116/windows_terrain_blend_frame_stages_ab8842d3.json)

## 2026-11-25 祝家庄北绕与 Windows 帧时复核

原稳定成品复跑的最差完整分钟 P95/P99 为 14.70/33.34 毫秒，最长绘制间隔 421.4 毫秒。祝家庄同一候选调整清理程序前为 19.34/45.29 毫秒，调整后为 26.94/46.83 毫秒。本轮候选仍超出 16.7/33.3 毫秒门槛，代码保留在本地候选分支。

候选的独立短测用 16 个场景初始化时间点覆盖 27 次战斗进场。1v1 的 HUD 挂载与构建中位数为 11.4 毫秒，氛围与微尘创建为 7.3 毫秒。短测中的 1v1 最大间隔为 67.7 毫秒。长测的 401 毫秒峰值仍需按场景就绪前后继续定位。 [Windows 验收记录](../qa/battle_entry_timing_20261116/windows_zhu_north_and_cleanup_io_20261125.json)

## 2026-11-25 Windows 梁山静态阴影复用

试验版在 Windows 用相同的投影位置、地表坡度、透明度和贴图区域复用静态阴影网格，每个进程最多保留三组网格。每次进场重新绑定本局的贴图。通过改变并恢复投影位置、透明度和图集区域验证重建与复用。

四个隔离 Windows 进程按旧、新、新、旧顺序运行 72 次进退。同地格对应的阴影顶点、颜色、UV、索引和图集来源一致。重进后对同一组布景输入单独计时，阴影构建中位数为经典驻守 3.68 → 0.70，自定义驻守 3.68 → 0.89，高俅 3.49 → 0.71 毫秒。实际点击至首帧中位数为经典驻守 100.90 → 100.76，自定义驻守 103.25 → 111.87，高俅 104.01 → 115.03 毫秒。经典驻守 40 秒独立轮次收尾，旧版和新版的私有字节较首轮结束分别增加 146.3 和 144.4 MiB。两版均超过该单模式短测的 128 MiB 门槛。含阴影变更探针的单模式短测为 +141.8 MiB，超过该短测使用的 128 MiB 门槛。 [Windows 对照收据](../qa/battle_entry_timing_20261116/windows_liangshan_shadow_geometry_7fe27151.json)

同一成品内交替重建及复用，共 27 次进退。复用与重建的点击至首帧配对中位差为经典驻守 -5.5，自定义驻守 +7.3，高俅 -9.5 毫秒。两成品对照中，新版一次经典驻守首次进场为 903.2 毫秒。阴影复用保留为本地试验，当前开发分支继续使用原绘制路径。

Steam 正式 Build 26873421 的八章旧档在试验候选中逐章继续、移动、再保存并独立启动读回。16 个 Windows 进程共 200 项通过，原首代存档和账本字节一致。

试验候选 7fe27151 的独立六入口长测跑了 604.3 秒，98 次交战和节点释放通过，战役进度字节一致。最差完整分钟 P95/P99 为 6.71/9.44 毫秒，标准长测门槛通过。私有字节比首轮结束变化 +23.8 MiB，结束时孤立节点 0。 [长测收据](../qa/battle_entry_timing_20261116/windows_shadow_geometry_7fe27151_six_entry_soak.json)

## 2026-11-25 Windows 快活林候选六入口长测及驻守分段

候选 c89f5e66 的 Windows Vulkan 标准长测持续 600.8 秒，六入口 97 次进入交战并通过关键节点释放检查，战役进度字节一致。最差完整分钟 P95/P99 为 13.48/25.43 毫秒，十分钟门槛通过。收尾私有字节比首轮结束多 31.0 MiB，孤立节点为 0。此次最长进场绘制间隔 164.75 毫秒，发生在首次进入黄泥冈，跨战场挂载到首帧。[长测收据](../qa/battle_entry_timing_20261116/windows_current_c89f5e66_six_entry_soak.json)

同一成品另用分段探针进行 152.1 秒短测，67 次均完成交战和退出。其中一次经典驻守的挂载前地图准备 147.4 毫秒，布景占 100.0 毫秒。同次最长绘制间隔 267.3 毫秒，主要时间在战场挂载后。高俅一次 183.6 毫秒间隔发生在挂载前，该次布景耗时 61.2 毫秒。探针首次编译可能增加首进开销，以上分段与标准长测独立记录。同一成品另做 13 次身份核验分段回读，核验中位数为 18.46 毫秒，其中本机 DLL 检查占 17.72 毫秒。分段在战场首帧后重复调用，用于定位校验开销。[分段收据](../qa/battle_entry_timing_20261116/windows_liangshan_entry_stages_c89f5e66.json)

## 2026-11-25 Windows 当前候选六入口十分钟验收

Windows 候选 4954bcb6 用 Vulkan Forward+ 跑了 605.8 秒。六入口 97 次均完成战斗活动并释放关键节点，战役进度字节一致。最差完整分钟 P95/P99 为 16.44/29.84 毫秒，十分钟门槛通过。收尾私有字节较首轮结束变化 +33.3 MiB，孤立节点 0。最长一次进场绘制间隔出现在经典驻守，为 354.5 毫秒。最长这次间隔的终点仍在战场挂载前，点击至战场首帧共 658.9 毫秒。 [Windows 长测收据](../qa/battle_entry_timing_20261116/windows_current_4954bcb6_six_entry_soak.json)

## 2026-11-25 Windows 快活林换步与反击提示

快活林的 PC 顶栏和任务栏在破绽内显示玉环步与鸳鸯脚的实际按键。按下玉环步后，提示转为实际换位。提前踢中会提示下一次的顺序，取得演义后继续显示普通反击。新提示按当前战况计算。

Windows 候选 c89f5e66 读回 Steam 正式版 Build 26873421 在实际躲招后保存的反击窗口。960×540 隔离窗口用 J、K 验证了顶栏四语完整可见、站在原地反击和后续自然取印。站立反击真实命中且未计入换位演义，随后武松实际踏步换位、接鸳鸯脚并让施恩接店，演义 2/4。原保存与账本字节一致，终局旧槽拦截通过，三个进程合计 67 项。四语目录重建为 5,330 条，新增四条文案。 [Windows 战役验收](../qa/campaign_counter_window_20261116/windows_kuaihuolin_footwork_c89f5e66.json)

## 2026-11-25 Windows 1v1 加载与地图挂载

Windows 的 1v1 难度确认后，先呈现加载提示，再在挂载前准备地图。场景挂载沿用原有的 HUD、开局部署和战斗初始化。两个版本按旧、新、新、旧顺序在四个隔离进程中对照，共有 97 次入口完成战斗活动和关键节点释放，进度字节一致。重进点击至加载提示的中位数 17.4 → 1.3 毫秒。重进点击至战场首帧中位数 79.2 → 80.5 毫秒，P95 86.4 → 96.7 毫秒。最长单次绘制间隔的中位数 60.9 → 59.8 毫秒，P95 66.9 → 71.3 毫秒。四次首进单列在收据里。

另在 960×540 隔离窗口用真实菜单按钮走了简单、普通、困难三个选项，均进入开战。新旧包的地图格、装饰、电脑工人数、开局资源和采集倍率逐项一致。竞技场的三种邻桶缓存在 555 个同状态物理步中位置相同，耗时未下降，继续使用现有分离算法。短对照覆盖 1v1 入口，六入口十分钟长测门槛仍独立。 [Windows 对照收据](../qa/battle_entry_timing_20261116/windows_1v1_loading_4954bcb6.json)

## 2026-11-25 Windows 连环马南路行军提示

Windows 连环马在投石车沿南路行军时显示「正在绕南侧」，停车或离开绕行路线后恢复待派遣指引；实际抵达后提示选中东侧投石车。行军提示从现有目标和排队指令推导，另保留生擒韩滔的选择。

候选 cc642b54 从 Steam Build 26752476 来源的旧档继续。实际点击绕行、停止、手动改道、四语提示、途中再保存与独立恢复在三个隔离 Windows 进程共通过 77 项。两辆原投石车抵达东侧，实际擒获韩滔后完成攻城，演义 4/4，终局旧槽正确拦截。原首代保存与账本字节一致。四语目录重建逐项一致，共 5,326 条，补回江州白龙庙和野猪林共八条源译文。 [Windows 战役验收](../qa/campaign_cavalry_escort_20261116/windows_lianhuanma_south_march_cc642b54.json)

## 2026-11-25 Windows 地形候选六入口长测

候选 a8933611 的六入口 Windows Vulkan 标准长测持续 605.2 秒，97 次均有战斗活动并释放关键节点，进度字节一致。最差完整分钟 P95/P99 为 18.84/38.29 毫秒，标准十分钟门槛未通过。结束时私有字节较首轮结束变化 +31.3 MiB，孤立节点 0。 第 2 分钟单独超标，交战中出现 66 次超过 33.3 毫秒的绘制间隔，涉及六种入口。竞技场一次 160.8 毫秒的间隔记录了 8 步物理更新，单位物理计时 62.8 毫秒，单位分离计时 35.0 毫秒。 最长进场绘制间隔为1v1 318.2 毫秒。点击到首帧的最慢一次为1v1 420.0 毫秒。 峰值绘制间隔的内部 293.3 毫秒采样窗记录主线程 CPU 281.2 毫秒。 [Windows 长测收据](../qa/battle_entry_timing_20261116/windows_terrain_mesh_a8933611_six_entry_long_soak.json)

## 2026-11-25 Windows 地形网格跨局复用

Windows 默认自然地表的地图尺寸、全部地格、地表主题和使用的图集身份一致时，复用上一次构建的地形网格。每个进程最多保留三份。修改地格、改图集区域或改用旧版逐格提交时重新走原绘制流程。

同机四个原生 Windows Vulkan 进程交错运行，新旧共 48 次进退。重进时场景就绪到战场首帧的中位数，经典驻守 23.2 → 16.1 毫秒，自定义驻守 24.0 → 16.7 毫秒，高俅 25.4 → 18.0 毫秒。对照逐一核对了地格、顶点、UV、顶点色和索引。另用定向窗口核对改格、图集坐标变化以及恢复旧绘制路径，共 7 项通过。

四进程对照中，从点击到首帧的重进中位数，经典驻守 110.2 → 111.2 毫秒，自定义驻守 112.3 → 117.9 毫秒，高俅 120.4 → 121.7 毫秒。另在同一个新成品进程中交替重建与复用，同一段就绪到首帧的中位数依次为 24.5 → 15.1、24.7 → 16.1、25.4 → 15.4 毫秒；各次点击到首帧见收据。

当前候选 a8933611 已对照 Steam 正式 Build 26873421 的高俅旧档，继续、移动、再保存和独立重读共 25 项通过，原档和测试副本的首代槽位、账本摘要一致。

此前成品 e4e45635 的三入口原生帧设置跟踪运行 122.8 秒、38 次。高俅一次 116.6 毫秒间隔的内部 109.2 毫秒采样窗记录主线程 CPU 109.4 毫秒，首帧绘制信号间隔 3.6 毫秒。自定义驻守一次 112.0 毫秒的间隔中，内部 90.6 毫秒采样窗只记录约 15.6 毫秒的主线程 CPU。此前 330 毫秒的个别停顿保留为长尾问题。 [Windows 原生验收收据](../qa/battle_entry_timing_20261116/windows_terrain_mesh_reuse_a8933611.json)

## 2026-11-25 Windows 模式加载提示与自定义驻守分段

同一成品 e4e45635 的四个 Windows 隔离进程各走两轮真实菜单按钮。改为先画加载提示，再开始身份校验后，竞技场提示首帧中位数 17.6 → 7.5 毫秒，1v1 普通 21.7 → 7.5 毫秒。竞技场从点击到战场首帧中位数 81.3 → 101.4 毫秒，1v1 普通 104.3 → 89.8 毫秒。当前 Windows 成品沿用原启动顺序。

十分钟标准长测自定义驻守最慢一次，加载提示在 2.18 毫秒画出，地图节点在 124.70 毫秒挂载，场景在 336.00 毫秒就绪，450.66 毫秒画出首帧。最后一个完整间隔持续 330.17 毫秒，跨 HUD 构建、部队部署及场景就绪至绘制。

另用保存的自定义预设做四次定向分段。首次包含本地探针脚本编译，约 346 毫秒。后三次的 HUD 构建为 9.9–14.6 毫秒，就绪到首帧为 22.5–28.0 毫秒。450.66 毫秒的极值来自独立的六入口成品长测。后续优先复现挂载后的长间隔。 [Windows 对照收据](../qa/battle_entry_timing_20261116/windows_entry_feedback_and_custom_mount_e4e45635.json)

## 2026-11-25 当前 Windows 候选六入口长测与八章续玩

候选 e4e45635 在 1280×720 Windows Vulkan 窗口跑了 602.8 秒。六入口实际下令并回收战场共 97 次，战役进度字节一致。最差完整分钟 P95/P99 为 12.63/23.92 毫秒，十分钟标准门槛通过。本轮标准长测沿用夹具的关闭垂直同步、无帧率上限设置，分入口首帧、慢帧和内存数据见收据。

使用 Steam 正式 Build 26873421 的八章旧档，各走菜单「继续上次战斗」、战场移动、暂停保存和独立启动重读。16 个隔离 Windows 进程共 200 项通过。新存档还原了再保存时的战场状态，八章原槽位、旧账本及其测试副本的第 1 代记录字节一致。

高俅关同一成品用两种帧设置各跑 165 秒，169 个共同逐秒状态一致。原生设置下最长完整绘制间隔 93.28 毫秒，52.44 毫秒落在上一帧绘制完成至本帧空闲信号之间，含 4 次物理回调，绘制信号间隔 11.50 毫秒。附近四个连续长帧中，Windows 计数的内部 322 毫秒采样窗记录了约 313 毫秒主线程 CPU 时间。计入完整相邻帧时，原生设置有 6 帧超过 50 毫秒，关闭垂直同步的一轮为 0 帧。该配对各只跑一次，用于区分阶段，随后按实测复查物理、空闲更新和进场首帧等待。 [Windows 验收收据](../qa/battle_entry_timing_20261116/windows_gao_draw_cpu_and_latest_saves_e4e45635.json)

## 2026-11-25 Windows 高俅关满血更新

单位受伤时才计算英雄被动和装备回血。定向原生检查覆盖满血、受伤、脱战补给、触及满血上限时的治疗记账和冷却持续推进，共 6 项通过。高俅首次交战前后相同的四名满血英雄，在配对回放中每物理步的回血查询工作省约 18–26 微秒。

两版各跑 165 秒 Windows Vulkan 一倍速水陆战，均完成 5 艘付费战船生产和 13 项运行检查。两版 170 个共同逐秒状态一致。各跑一次的 P95 为 12.93 → 12.62 毫秒，P99 为 17.31 → 15.89 毫秒。整段帧时使用独立样本，收益以配对查询计时为准。

原版最长已分段帧为 96.5 毫秒，包含 1 个物理步。绘制前后信号间隔为 85.3 毫秒。该分段是墙钟时间，保留用于对照系统调度和渲染器。 [Windows 验收收据](../qa/battle_entry_timing_20261116/windows_gao_regeneration_lookup_e4e45635.json)

## 2026-11-25 Windows 六入口、经典驻守续玩与模式选择

Windows 候选 bd2ebb7a 以正常游戏速度运行六入口 604.9 秒，97 次均实际下令并释放战场节点，战役进度字节一致。最差完整分钟 P95/P99 为 14.18/30.87 毫秒，十分钟门槛通过。最长进场绘制间隔为黄泥冈 283.4 毫秒，覆盖战场挂载和首帧。完整交战段的慢帧有 289 个，高俅关占 127 个。内存回落和分段见收据。

同一候选从正式 Build 26873421 的经典 30 波旧档继续。部队按指令实际移动，并收到第二波三名骑兵。暂停再保存后用另一进程读回，共 34 项通过。原第 1 代存档与账本字节一致。

Windows 驻守战和 1v1 选项页会把键盘焦点滚到屏内，初始分别为经典 30 波和普通难度。Tab 和 Shift+Tab 保持在当前页，按 Enter 开战后加载层接管焦点。1v1 指南关闭后返回原按钮。Windows 候选 30c666bc 在 960×540 隔离窗口经过 33 项检查，验证两种战斗实际打开、自定义配置和战役选关返回。 [Windows 验收收据](../qa/battle_entry_timing_20261116/windows_bd2ebb7a_soak_and_mode_picker.json)

## 2026-11-25 Windows 黄泥冈开场立绘导入优化

Windows 私有导出将七张黄泥冈商客立绘从 1254×1254 导入为 627×627，保留透明度、原图和多级纹理。成品 PCK 减少 11.20 MiB。96、192、320 像素共 42 组明暗背景合成对照中，RGB 通道最大平均差 0.293/255，单点通道最大差 5/255。

同包隔离对照按两轮反向顺序运行，首次点击出征到战场首帧为 296.8 → 264.1 毫秒、379.5 → 333.2 毫秒。重进四次中位数 74.0 → 84.2 毫秒。无损原始像素的开场人物帧增加约 49 MiB，首进没有测到改善，沿用原格式。

烘焙候选 bd2ebb7a 首次进场 267.2 毫秒，合计三次出征、行军和节点释放通过。正式 Build 26873421 的黄泥冈原档在候选中继续、再保存、独立重读共 25 项通过，原档和复制首代记录字节一致。本轮范围为单章隔离验收。 [Windows 开场与续档收据](../qa/battle_entry_timing_20261116/windows_huangnigang_opening_portraits.json)

## 2026-11-25 Windows 当前成品交战慢帧复查

同一 Windows 成品以正常游戏速度完成六入口分段测量。两轮短测各执行 21 和 21 次进出，无垂直同步与原生帧设置下，完整交战中的慢帧各 0 和 0 个。两轮按原生窗口运行，帧设置及每分钟数据随收据保存。

独立十分钟分段复测完成 97 次活动与释放，存档字节一致，完整分钟最高 P95/P99 10.713/14.753 毫秒。十分钟门槛通过。 本轮交战慢帧 0 个，其中 0 个有完整分段。

CAMPAIGN_SOAK_NATIVE_FRAME_SETTINGS=1 沿用成品的帧设置，用于诊断。CAMPAIGN_SOAK_PLAY_CPU_TRACE=1 与交战慢帧追踪同时启用时，附上单位和战场物理段计数。维护工具的两项原生检查分别验证默认配置及可控慢帧计数。 [Windows 分段收据](../qa/battle_entry_timing_20261116/windows_live_frame_phases_4c3e31fa.json)

## 2026-11-25 Windows 梁山地表贴图解码优化

Windows 私有导出副本的石地、林地和湿岸采用无损原始像素，成品增加约 33.2 MiB。三张贴图逐像素相同，石地单张原生加载中位数 84.1 → 9.1 毫秒。同包分段对照中，驻守战、自定义据守和高俅关的六次重进合并中位数 218.3 → 126.9 毫秒，贴图等待中位数 99.8 → 0.1 毫秒。

新 Windows 包通过旧版高俅关继续、再保存和独立重读共 25 项。六入口十分钟完成 97 次活动和节点释放，进度字节一致，最差完整分钟 P95/P99 为 16.035/37.751 毫秒。结束时私有内存较首轮多 31.9 MiB。十分钟门槛未通过，超标分钟的 98 个慢帧中有 69 个在交战阶段。 [Windows 地表贴图对照与成品收据](../qa/battle_entry_timing_20261116/windows_liangshan_surface_import_experiment.json)

## 2026-11-25 Windows 战场氛围着色器复用

本地 Windows 候选复用同一份着色器，每局独立维护材质和水面相位。同机两版各自运行 18 次进出，活动及节点释放全部通过。每版 12 次重进的氛围构建中位数 9.215 → 0.110 毫秒，点击到首帧中位数 180.1 → 165.9 毫秒。两种水面相位像素一致。校验拒绝被修改的着色器，下一场重建正确资源。

正式 Build 26873421 的黄泥冈旧档通过继续、再保存和另启进程重读，共 30 项，原档字节一致，水面相位精确读回。

驻守战第三次进场到首帧 286.6 → 326.9 毫秒。新版环境贴图等待累计 212.0 毫秒，分段见收据。候选短测结束时，工作集和私有内存比首轮结束多 137.9 和 137.7 MiB，超过 128 MiB 门槛。此前接近一秒的峰值未在两轮分段短测重现。独立成品内的石地贴图单独读取、WebP 解码中位数为 2.1 和 90.2 毫秒，解码所得与原生贴图逐像素一致。

独立十分钟验收中，六入口完成 95 次实际活动和节点释放，最差完整分钟 P95/P99 为 27.914/53.214 毫秒。工作集和私有内存比首轮结束多 155.1 和 154.3 MiB。帧时和内存均超出门槛，实现保留在本地 Windows 候选。 [Windows 进场及续档收据](../qa/battle_entry_timing_20261116/windows_shared_atmosphere_465328a2.json)

## 2026-11-25 黄泥冈四语优化后的六入口长测

当前 Windows 成品 `fb76edbd` 跑满 600.8 秒，六种入口实际操作 95/95 次，关键节点释放 95/95 次。空白档案在进退期间未生成战役进度文件。完整分钟的 P95 和 P99 最高分别为 16.469 和 36.321 毫秒，十分钟验收未通过。

1 个完整分钟超标，这些分钟的 116 个慢帧里，88 个发生在交战阶段。超过 33.3 毫秒的绘制间隔在挂载、开战、交战、返回阶段分别有 163、11、166、95 个。进场最长绘制间隔 302.0 毫秒，出现在驻守战，其中 107.4 毫秒跨过「场景就绪至战场首帧」阶段。点击至首帧的最长一次为驻守战 1014.7 毫秒。

工作集及私有内存比首轮结束变化 +28.3/+28.5 MiB，结束时孤立节点 0 个。黄泥冈重进到首帧中位数 120.11 → 90.68 毫秒，两版在独立轮次运行。本轮交战中，每千个绘制间隔的慢帧数以驻守战最高，为 5.35 个。最慢进场中，加载提示首帧至战场挂载经过 713.4 毫秒，挂载至战场首帧经过 298.1 毫秒。两轮最慢进场都出现在第 15 次进场的驻守战。同成品的氛围着色器实验中，独立轮次的重进氛围构建中位数 7.55 → 0.10 毫秒。重进点击至首帧中位数 84.59 → 76.72 毫秒，两轮各 14 次进退。两种水面相位的像素对照和各局材质状态通过，实验实现留在本地。此前候选的逐入口对照与各分钟数据见收据。 [六入口成品验收](../qa/battle_entry_timing_20261116/windows_candidate_fb76edbd_mode_soak_600.json)


## 2026-11-25 Windows 黄泥冈复用四语运输提示

Windows 黄泥冈首次进入时登记七星推车、交货和伤亡接力的四语提示。同一进程再次进关，八名人物的名称一致时复用已成功登记的提示。人物配置与别名照常按本局设置。

四个隔离 Windows 进程按旧、新、新、旧完成 55 次进退。重进关卡配置中位数 18.20 → 0.05 毫秒，点击到首帧中位数 115.81 → 84.65 毫秒，最长绘制间隔的中位数 72.07 → 50.99 毫秒。地表、布景和阴影按首进与重进对应比对，摘要一致。

四语提示在清空格式缓存后仍可跨语言读回。正式 Build 26873421 的黄泥冈旧档已通过继续、移动、再保存和独立重启，两个进程共 57 项通过，原档字节一致。六入口十分钟帧时仍待当前候选复验。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_huangnigang_fixed_transport_phrases_fb76edbd.json)


## 2026-11-25 当前 Windows 候选六入口十分钟验收

当前 Windows 成品 `9697a674` 跑满 603.0 秒，六种入口实际操作 95/95 次，关键节点释放 95/95 次。空白档案在进退期间未生成战役进度文件。完整分钟的 P95 和 P99 最高分别为 18.636 和 39.916 毫秒，十分钟验收未通过。

3 个完整分钟超标，这些分钟的 349 个慢帧里，264 个发生在交战阶段。超过 33.3 毫秒的绘制间隔在挂载、开战、交战、返回阶段分别有 165、14、534、95 个。进场最长绘制间隔 424.2 毫秒，出现在黄泥冈，其中 186.4 毫秒跨过「地图节点至 HUD」阶段。点击至首帧的最长一次为驻守战 981.0 毫秒。

工作集及私有内存比首轮结束变化 +29.5/+34.2 MiB，结束时孤立节点 0 个。另用江州演义 4/4 的实际进度副本进退 13 次，进场前和返回后均成功读回演义记录，原件与副本 SHA-256 一致。同机正式版和候选的首帧对照为独立轮次，逐入口数据及失败项见收据。 [六入口成品验收](../qa/battle_entry_timing_20261116/windows_candidate_9697a674_mode_soak_600.json)


## 2026-11-25 Windows 江州白龙庙快捷指令

宋江、戴宗获救后，Windows 任务栏可点击「送获救者去白龙庙」。指令只派当前待令且未到场的宋江和戴宗，保留正在行军、据守和手动选人的状态。张顺、张横继续由玩家指挥。四人到场才算会合，码头仍可直接撤离。

从 Steam 正式 Build 26873421 衍生的法场旧档继续，实走西巷。960×540 原生窗口验证简中、繁中、英文和日文。两次点击分别派出宋江和戴宗，中间用 S 解除戴宗的据守。途中从暂停菜单保存，独立启动后读回四人、原命令和路径。139.13 游戏秒四人会合，158.45 游戏秒完成撤离，演义 4/4。用自动化发出正常玩家指令。两个隔离离线进程共 42 项通过，原续玩档的字节一致。 [Windows 验收](../qa/campaign_pursuit_20261116/windows_jiang_bailong_shortcut_9697a674.json)


## 2026-11-25 Windows 野猪林护送行进状态

Windows 野猪林的相送队已有有效歇脚或出林路线时，任务栏显示正在前往的目的地和已到人数。停止或需要重新下令时，显示原到齐提示和未到齐同伴名单。正走原路时重复点击同一按钮，沿用原命令。

两版从 Steam 正式版 Build 26873421 生成的同一个强救解缚存档继续。1280×720 的原生窗口均展开任务栏，实点歇脚、用 S 停止，再下达出林令。旧版在途中继续提示右键。新版四语显示行进状态，停止后恢复等待提示，重复点同一目标和切换语言均保持原命令序号。测试档和原始档的记录字节一致。 [Windows 验收](../qa/campaign_escort_arrival_20261116/windows_yezhulin_escort_guidance_e7cddd8f.json)


## 2026-11-25 Windows 空间网格对照

同一份 Windows 成品在六种入口的暂停快照下，分别对照减少分桶查找、明确单位类型和跳过相同深度写入三种做法。每组反复重建现有格，比较有序单位查询、位置、可见性和深度。四项结果完全一致。投影、可见性和深度占逐单位计时窗口约 48%–71%。三种改写的局部收益随战场变化，未整合网格改写。 [对照收据](../qa/battle_entry_timing_20261116/windows_spatial_grid_trial_053a6611.json)


## 2026-11-25 Windows 返回主菜单背景复用

本地 Windows 候选在主菜单首次创建时保留原背景贴图，结束一局后直接复用。

独立导出的前后两版均从暂停菜单点按返回确认，每版取六入口的前两轮。确认至菜单首帧中位数由 62.44 降至 35.16 毫秒。跨返回的绘制间隔超过 33.3 毫秒的次数由 12/12 降至 9/12，返回前纹理内存中位数变化 +6.56 MiB。Esc 取消返回确认、各入口战斗活动、场景释放和进度校对通过。菜单背景纹理像素摘要一致。

六入口长测 601.4 秒内完成 94 次活动和节点释放，战役进度字节一致。最差完整分钟 P95/P99 为 38.33/80.32 毫秒。十分钟验收未通过。有 5 个完整分钟超过门槛，超过 33.3 毫秒的采样有 787/932 个在战斗阶段。本次同步对照及验收记录。 [Windows 验收记录](../qa/battle_entry_timing_20261116/windows_menu_background_ae664b39.json)


## 2026-11-25 Windows 战役选关键盘焦点

进入战役选关时，焦点落在首个可执行按钮。界面显示继续按钮时，焦点优先落在继续按钮。Tab 和 Shift+Tab 移动焦点时，窗口会滚动到按钮。Enter 执行当前操作，Esc 关闭选关。

1280×720 的 Windows 成品对照复现第二排按钮焦点跑出屏幕。修复后每幕按钮在获焦时均完整可见，正反切换通过，Esc 关闭后可重新打开，Enter 从聚焦的高俅按钮进入战斗。点击高俅出征复验两次，地面和布景签名与上一版一致。载入正式 Build 26873421 的高俅存档后，从选关按 Enter 恢复原战斗。原始和私有测试存档的字节一致。

贴图加载顺序长测的同脚本对照中，上一版完成 95 次进退。无帧率上限、关闭垂直同步时，最差完整分钟 P95/P99 为 46.78/110.63 ms。两版均出现超标，帧时间问题继续跟踪。 [Windows 实窗验收](../qa/battle_entry_timing_20261116/windows_campaign_picker_focus_053a6611.json)


## 2026-11-25 Windows 出征贴图校验顺序

高俅、经典驻守和自定义驻守进入加载画面后，先校验已读完的布景贴图。所有剩余资源仍未完成时让出一帧，继续沿用既有像素校验和分批交还绘制的预算。

独立导出的 Windows 成品从实际选关点击出征，每版两次。加载画面到挂载中位数 253.07 → 195.97 ms，点击至首帧 467.98 → 402.65 ms，点击至绘制首条移动指令 633.27 → 580.27 ms，最长绘制间隔 214.90 → 197.84 ms。

六入口成品运行 602.1 秒，95 次活动和节点释放通过，进度字节一致。最差完整分钟 P95/P99 19.95/51.97 ms，私有内存较首轮结束变化 +33.7 MiB。十分钟验收未通过，原因见收据。

本次同步对照与验收记录，代码保存在本地候选分支。 [Windows 验收收据](../qa/battle_entry_timing_20261116/windows_ready_scenery_calibration_04c156b6.json)


## 2026-11-25 Windows 键位提示按需创建

Windows 保留键位提示面板，第一次显示时才创建提示文字。键位或语言在首次显示前改动时，首次显示直接使用最新值。提示面板继续避让战报与信息抽屉。

高俅关从实际选关快速第一次出征，同机 Vulkan 独立进程每版两次。底栏构建中位数 21.09 → 14.87 ms，HUD 构建 40.53 → 32.13 ms。点击至首帧 382.98 → 350.17 ms。黄泥冈实际实窗的 1280×720 单次对照中，点击至首帧为 345.61 和 370.42 ms。

Windows 正式 Build 26873421 的黄泥冈和高俅存档继续、再保存与独立重读共 60 项。黄泥冈以默认关闭设置实跑，高俅以已经保存的开启设置实跑。六入口成品运行 602.8 秒，共 97 次实际活动与场景释放。最差完整分钟 P95/P99 为 6.32/8.69 ms。十分钟验收通过。

本次随通过验收的 Windows 开发源码整合。 [Windows 验收收据](../qa/battle_entry_timing_20261116/windows_keyboard_help_first_display_fad60ea7.json)


## 2026-11-25 Windows 高俅 HUD 与小地图首绘

四个独立 Windows Vulkan 进程通过实际选关第一次进入高俅。原 HUD 构建中位数 38.44 ms，底栏占 21.48 ms。加载画面出帧后提前读取同一张地形图集，小地图首绘构建 6.17 → 2.89 ms，四次小地图像素摘要一致。点击出征至首帧的中位数为 364.37 → 381.06 ms。最长绘制间隔中位数为 162.04 → 167.32 ms。提前读取仅保留实验记录。 [Windows 复测收据](../qa/battle_entry_timing_20261116/windows_gao_hud_atlas_readback_cbf7db3b.json)


## 2026-11-25 Windows 梁山岸线绘制

上版的两次真实选关首次出征，点击到战场首帧 379.9–388.0 ms。环境资源等待 84.7–84.8 ms，贴图像素校验 50.6–51.0 ms，战场场景实例化均小于 0.1 ms。另两次分段复测中，HUD 挂载到开始绑定战场数据用时 37.4–37.8 ms。

两个成品分别做 90 秒定点进场，重进挂载前的地图准备中位数为 28.12 → 27.00 ms，其中地形绘制为 10.24 → 8.59 ms。另以四个独立 Windows 进程完成高俅直接进场 68 次，重进点击到首帧中位数 194.92 → 191.42 ms，最长绘制间隔中位数 66.50 → 64.44 ms。

正式 Build 26873421 的黄泥冈和高俅旧档通过续玩、再保存及独立重读共 50 项。六入口验证运行 604.0 秒，97 次活动与释放检查通过，进度字节一致。最差完整分钟 P95/P99 为 8.13/14.29 ms，结束私有内存较首轮变化 +38.7 MiB。十分钟验收通过。四组单关成品对照中，岸线候选有一轮超过工作集和私有内存回落门槛。带地图探针的 90 秒短测也记录了内存回落超限。原始结果见收据。

本次随已验的 Windows 开发源码整合。 [Windows 验收收据](../qa/battle_entry_timing_20261116/windows_liangshan_shoreline_cbf7db3b.json)


## 2026-11-24 Windows 高俅地图高度场构建

定点采样发现高俅重进偶发停顿既可能出现在首帧前的菜单准备，也可能横跨已挂载战场。本次耗时改动定位在地图布景阶段的高度场构建。

两个成品分别做 90 秒定点进场，重进挂载前的地图准备中位数为 31.47 → 28.12 ms，其中布景为 20.24 → 16.88 ms。另以四个独立 Windows 进程完成高俅直接进场 68 次，重进点击到首帧中位数 192.20 → 192.97 ms，最长绘制间隔中位数 61.22 → 64.75 ms。

正式 Build 26873421 的黄泥冈和高俅旧档通过续玩、再保存及独立重读共 50 项。六入口验证运行 603.2 秒，97 次活动与释放检查通过，进度字节一致。最差完整分钟 P95/P99 为 6.08/8.81 ms，结束私有内存较首轮变化 +22.2 MiB。十分钟验收通过。两版的单关短测均有工作集和私有内存回落超过门槛，保留单关原始记录。

本次随已验的 Windows 开发源码整合。 [Windows 验收收据](../qa/battle_entry_timing_20261116/windows_liangshan_height_636f089a.json)


## 2026-11-24 Windows 黄泥冈出征贴图预读

Windows 黄泥冈在加载画面首帧之后，沿用现有后台加载入口读取七辆枣车和一只枣筐。四个原生成品进程共 72 次进场，重进时从点击到战场首帧的中位数为 102.8 → 87.7 ms，最长绘制间隔中位数 73.1 → 58.3 ms。扩样后每版首次进场四次，点击到首帧中位数为 311.7 和 312.4 ms。

六入口长测 603.8 秒，共 97 次进退。97/97 次战斗活动和关键节点释放通过，战役进度字节一致。最差完整分钟 P95/P99 为 6.55/14.39 ms，工作集和私有内存较首轮结束变化 +21.4、+20.1 MiB。本次十分钟门槛通过。六入口最长绘制间隔 164.0 ms，出现在 level1。黄泥冈最长为 164.0 ms，原包曾出现的 395.7 ms 单次事件仍作为历史记录。

此实现随已验的 Windows 开发源码整合。 [Windows 对照收据](../qa/battle_entry_timing_20261116/windows_huangnigang_opening_preload_c882e734.json)


## 2026-11-24 Windows 黄泥冈开场图集对照

Windows 将黄泥冈的七辆枣车和枣筐打成随战场加载的图集。四个原生进程按原版、图集、图集、原版顺序完成 72 次普通进场。重进最长绘制间隔中位数为 75.23 和 75.02 ms，点击至首帧中位数为 105.02 和 104.63 ms。首次进场各两次，点击至首帧中位数为 293.95 和 308.40 ms。现有耗时数据不足以采用图集，本轮保留实验和对照。

后继方案在 Windows 加载画面首帧后预读原来的贴图，复用现有异步请求和战场就绪前的资源持有。 [Windows 对照收据](../qa/battle_entry_timing_20261116/windows_huangnigang_opening_atlas_experiment_9da97d6b.json)

## Windows 黄泥冈开场贴图驻留实验

测试 Windows 黄泥冈八张开场车筐贴图的进程内复用。原包与实验包四组独立进程共 72 次进场，重进最长绘制间隔中位数从 78.1 降至 58.7 ms，点击至战场首帧中位数从 108.2 降至 88.0 ms。部署插桩中位数从 20.8 降至 4.0 ms。Vulkan 和 OpenGL 实读的八张贴图像素、位置与绘制顺序一致，正式 Build 26873421 来源的黄泥冈旧档继续、再存与独立重读共 25 项通过。

实验包六入口十分钟实跑 97 次，活动和节点释放均通过，最差完整分钟 P95/P99 为 6.75/11.82 ms。同机无像素读回的黄泥冈与经典驻守交替短测中，私有内存相对热身分别增加 141.7 和 376.2 MiB，两者回落未达门槛，实验包增幅更大。在测试入口进其他模式前清除强引用，私有内存仍增加 238.7 MiB，未达门槛。据此不采用本轮驻留实现。此前 395.7 ms 的黄泥冈峰值没有在原包的复跑中重现，原因未确认。 [Windows 对照收据](../qa/battle_entry_timing_20261116/windows_huangnigang_texture_residency_experiment_c3390bf6.json)


## 2026-11-24 Windows 连环马投石车绕行与到位

连环马的侧翼推进减少到位后的选车与切镜头操作，同时保留据守、改道、显式选车和最终攻营操作。真人观察仍沿用现有首玩验收口径。

旧候选从 Steam Build 26752476 来源的十一月旧档复现 H 据守被覆盖。新候选同档隔离复验，途中保存并独立重开，按原路线抵达。四语窄窗、实际点击、擒韩滔后攻营、演义 4/4 和终局旧槽拦截共 68 项通过。行军和结算使用四倍速自动指挥。 [Windows 验收收据](../qa/campaign_cavalry_escort_20261116/windows_lianhuanma_east_artillery_6e134685.json)


## 2026-11-24 Windows 战役选关直接续玩

完成 PC 选关页少一步续玩，并校对暂停重开说明。当前候选以正式版大名府档进行下令、再存和冷重读。新档用受控胜负验收到结算后的实际重打和下一幕入口。后续按既有玩家实玩口径观察发现入口的时间与误点情况。 [Windows 验收收据](../qa/battle_entry_timing_20261116/windows_campaign_picker_continue_990254a9.json)


## 2026-11-24 高俅撤船与返港保留原令

PC 任务栏「撤出接应船」只派待令船只，「送刘唐返港」只派待令的原载船。据守、改道和已经在途的船继续执行原命令。只派一艘时直接报实际数量。没有待令船只时显示玩家绑定的停止键。两艘接应船实际到齐并压退官船后才计火攻。

同一份正式 Build 26873421 举火旧档验证了旧版的据守覆盖及修复后的分批撤离。Windows 成品 cb6b808f 以四语窄窗实际点按验证，分开派船，撤离与返港各途中存一次，再经独立进程读回原命令。原载船靠港后刘唐实际上岸。继续以正常付费生产、擒俘和押堂完成演义 4/4，重启后原结算槽正确拦截。六个候选进程合计 122 项通过，四语目录 5,312 项从源表完整重建。 [Windows 高俅验收](../qa/campaign_fire_readiness_20261116/windows_gao_naval_orders_cb6b808f.json)

## 2026-11-24 大名府撤伤员保留原令

PC 任务栏「送伤员出城」只派还未撤出且正在待令的伤员。绕路、据守、原撤离路线和护卫命令均保留。无人待令时提示玩家绑定的停止键。先清开退路，伤员须实际走到城外才能计入撤离。旧成品对照能复现覆盖据守和绕路。

Windows 候选 9e0fe884 从 Steam 正式 Build 26752476 来源的分批撤离旧档继续。在按 960×540 参数启动的隔离窗口里，四语都按实际改键显示 J。先停止石秀，再点按钮发出撤离令。途中再存，独立重启后沿原路线在 20.47 游戏秒走到接应地，自然完成强攻基础胜利，旧槽拦截通过。三个成品续玩进程与受控检查合计 75 项。 [大名府验收收据](../qa/campaign_wounded_selection_20261116/windows_daming_evacuation_preserves_orders_9e0fe884.json)

## 2026-11-24 Windows 高俅出征地表遮罩复用

旧版高俅第 42 次整体进退中的两段相邻绘制间隔为 300.8 和 445.3 ms。插桩复跑 19 次进退，其中高俅三次，布景准备中位数 29.7 ms，地表材质 7.2 ms，HUD 15.0 ms，69 个单位生成合计 5.5 ms。插桩短测的内存回落超出阈值。原成品另跑 318.9 秒，51 次活动和释放通过。高俅最大 117.8 ms，主线程 CPU 夹取 93.8–125.0 ms。旧峰值在两轮均未复现。

Windows 按尺寸、网格、环境样式和自然地表开关复用两张纹理，最多三组。每局各自持有材质。Vulkan、OpenGL 的实际纹理读取与重新生成的字节相同，网格变化、样式和开关失效、淘汰和原持有者均通过。32 次交错同入口出征，重进点击至首帧中位数 144.5 → 136.4 ms，点击到挂载 72.0 → 65.3 ms。首次各四次，点击至首帧 427.0 → 421.8 ms。重进的首条右键到动作中位数 8.7 → 9.3 ms。取消出征、返回、重进、地表和布景对照通过。Steam 正式 Build 26873421 来源的高俅存档通过正常继续、再保存和独立重启。 [出征对照与旧档收据](../qa/battle_entry_timing_20261116/windows_gao_coast_mask_9ab33518.json)

Windows 候选 9ab33518 按等速运行 603.946 秒，实际活动 97/97，节点释放 97/97，最差完整分钟 P95/P99 为 6.105/12.472 ms，工作集和私有字节较首轮后 +20.8、+27.4 MiB。全轮最大进场间隔 207.6 ms。十分钟验收通过并纳入稳定开发分支。 [六入口长测](../qa/battle_entry_timing_20261116/windows_candidate_9ab33518_mode_soak_600.json)

## 2026-11-24 Windows 梁山岸线网格复用

原 337.347 ms 进场记录中，HUD 挂载到首个单位 127.037 ms，场景就绪至绘制前信号 131.504 ms，绘制前信号至首帧 4.331 ms。这些区间仍需单独追踪。

分项插桩确认日常重进的布景首绘开销主要在岸线构建。按完整投影端点和绘制标记复用岸线网格，Windows 保留三个有效条目。Vulkan 和 OpenGL Compatibility 的两种布局同图、键变化重建、淘汰与关闭批处理检查通过。成品在两份驻守预设交替进出 32 次。重进点击到首帧中位数 168.7 → 149.8 ms。两版首进各四次，点击到首帧中位数为 495.5 和 506.2 ms。分开的回调插桩测得重进布景首绘中位数 11.894 → 0.475 ms。 [画面和操作对照](../qa/battle_entry_timing_20261116/windows_liangshan_bank_reuse_4f66b9b7.json)

候选 4f66b9b7 的六入口长测运行 603.533 秒，实战和关键节点释放各 96/96。最差完整分钟 P95/P99 12.554/23.477 ms。工作集和私有字节较热身后变化 +20.6、+22.7 MiB。十分钟验收通过，全轮最大单次进场绘制间隔 445.3 ms。复用实现已纳入稳定开发分支。 [六入口长测](../qa/battle_entry_timing_20261116/windows_candidate_4f66b9b7_mode_soak_600.json)

## 2026-11-24 梁山台地复用在当前 Windows 整合版复验

当前开发候选 27f65984 与复用候选 78c249d8 以两份驻守预设交替进行 32 次实际菜单进出。重进点击到首帧中位数 164.3 → 152.3 ms，最长绘制间隔中位数 92.0 → 81.8 ms，就绪到绘制前中位数 42.6 → 31.3 ms。分开的插桩对照中，重进的梁山入口绘制回调中位数 10.842 → 0.470 ms，新候选仅首次构建，随后 15 次复用。Vulkan Forward+ 与 OpenGL Compatibility 的两种布局画面、缓存失效和关闭批处理路径通过。 [画面及进场对照](../qa/battle_entry_timing_20261116/windows_liangshan_terrace_reuse_78c249d8.json)

Windows 六入口长测 606.337 秒，战斗活动 96/96，关键节点释放 96/96。最差完整分钟 P95/P99 13.811/24.370 ms，工作集和私有字节较热身后分别变化 +34.8、+36.7 MiB，十分钟验收通过。自定义驻守进场重进最大 337.3 ms，全场最大进场间隔 337.3 ms。 实例画面、操作和十分钟门槛本轮均通过，复用实现纳入稳定开发分支。 [六入口长测](../qa/battle_entry_timing_20261116/windows_candidate_78c249d8_mode_soak_600.json)

## 2026-11-24 祝家庄送伤员回营保留原令

PC 任务栏「送伤员回前营」只派待令伤员。已有据守、绕路或归营令继续执行。路线暂时不通的人留在原处，提示按实际成功派遣人数显示。无人待令时显示玩家当前的停止键。

Windows 候选 27f65984 继续正式 Build 26752476 衍生的前营旧档。隔离夹具短暂标记一格不可通行，点击只派三名可达伤员，并保留绕路和据守。恢复通路后单独补派一人，明确停止另两人后再次派遣。暂停保存并独立重启，六名在途伤员按原路实际归营，宋江收军获七人全返演义，旧槽拦截通过。三个隔离离线成品进程共 66 项通过，四语提示与按 960×540 启动的窗口均已验证。 [Windows 验收收据](../qa/campaign_siege_20261116/windows_zhu_wounded_preserves_orders_27f65984.json)

## 2026-11-24 自定义驻守首帧 Canvas 回调细分

Windows 候选 9ddf9a11 在 1280×720 Vulkan Forward+ 短混测 332.755 秒，53 次实际进退和关键节点释放通过。9 次进入自定义驻守，最长绘制间隔 102.092 ms。此前的 379 和 718 ms 峰值在这次采样中未出现。

九次从场景就绪至绘制前信号均为 42.127–48.641 ms，首末 Canvas 绘制信号之间为 41.739–48.221 ms。每次都观察到梁山入口发出绘制信号至寨门信号的 11.287–13.972 ms，以及布景信号至下一个节点的 10.275–11.545 ms。这些是相邻信号的间隔。旧台地网格复用试验已通过画面对照，两个旧十分钟帧时门槛均未通过，补丁能干净应用到当前源码。 [Canvas 复测收据](../qa/battle_entry_timing_20261116/windows_custom_defense_canvas_profile_9ddf9a11.json)

## 2026-11-24 江州撤回保留后卫命令

PC 任务栏「撤回岸上好汉」只下令给待令的岸上队员。后卫继续据守或改道。没有待令人员时，提示显示玩家当前绑定的停止键。

Windows 候选 9ddf9a11 继续正式 Build 26752476 衍生的燕顺留岸档。实际点击保留据守、改道、原选区和镜头，改绑 J 后四语均显示 J。明确停止燕顺后再次召回，在途存档可独立重启，燕顺按原令登船。玩家另点开船，演义 4/4，旧槽与结算摘要通过后验。三个隔离离线成品进程共通过 52 项，窗口按 960×540 启动。 [Windows 验收收据](../qa/campaign_pursuit_20261116/windows_jiang_return_preserves_orders_9ddf9a11.json)

## 2026-11-24 Windows 自定义驻守长帧复测

旧候选 2ff9a3e5 的 718.215 ms 进场停顿中，从场景就绪至第一次绘制前信号为 367.334 ms，随后至首帧完成为 26.680 ms。候选 ea18f2cf 的隔离 Windows 单模式复测 29 次，最长 148.368 ms。六入口短混测共进退 35 次，其中自定义驻守 6 次，最长 378.872 ms。这次从场景就绪至绘制前信号耗时 226.515 ms，同区间 Windows 主线程 CPU 时间界限为 171.875–187.500 ms。原 718 ms 峰值尚未复现，现有采样定位到绘制前的区间，具体函数仍待细分。

单模式的关键节点释放通过 29/29，工作集和私有字节较热身后分别增加 150.5、153.7 MiB，均超出 128 MiB 回落门槛。混测释放通过 35/35，两项增量为 +21.8、+22.3 MiB。两组都以正常速度、1280×720 和 Vulkan Forward+ 运行。 [原生分段与 CPU 计数收据](../qa/battle_entry_timing_20261116/windows_custom_defense_tail_profile_ea18f2cf.json)

## 2026-11-24 黄泥冈一键集合

七车十一担交齐后，PC 任务栏可点「送待令同伴去西冈口」。只给尚未到达的待令同伴下移动令。据守、改道和已经到场的人保留原令。先行收队仍由西侧旗标办理。

Windows 候选 ea18f2cf 从 Steam Build 26873421 来源的七人到齐档继续。实际移出两人，分别据守和改道，再用鼠标点击集合，仅派仍待令的白胜。在途保存和独立重启后释放两人并发出集合令，八人到场获得演义 4/4。另一份原档按西侧旗标先行收队，完成核心胜利和演义 3/4。四语按钮和提示通过，按 960×540 窗口参数启动时按钮完整可用，已结算旧槽正确拦截。五个隔离离线成品进程共通过 115 项，路线布置及结算使用四倍速。 [Windows 验收收据](../qa/campaign_transport_groups_20261116/windows_huangnigang_quick_rally_ea18f2cf.json)

## 2026-11-24 Windows 黄泥冈货车指令整合候选六入口长测

Windows 候选 `2ff9a3e5` 实跑 606.031 秒，六入口 96 次进出。战斗活动 96/96，关键节点释放 96/96，战役进度字节一致。最差完整分钟 P95/P99 7.737/15.883 ms。十分钟验收通过。 结束菜单节点 74 个，较首轮结束 +0 个。孤立节点 0 个。工作集和私有字节分别较首轮结束 +23.9、+27.5 MiB。 六入口最大进场绘制间隔 718.2 ms，出现在 custom_defense，其中与「场景就绪至战场首帧」阶段重叠 394.0 ms。 本次使用隔离离线窗口与一倍速。 [十分钟成品收据](../qa/battle_entry_timing_20261116/windows_candidate_2ff9a3e5_mode_soak_600.json)

## 2026-11-24 黄泥冈批量出冈保留原指令

PC 任务栏「送已装货的车出冈」只派待令车辆。已在交付、手动改道和据守的货车继续原令。全车有令时，提示显示当前绑定的停止键。停止指定车辆后可重新派遣。

从 Steam Build 26873421 的本机成品跑出七车满载档，使用 Windows 候选 2ff9a3e5 继续。一次点击只派四辆，原交付、改道和据守未变。960×540 的按钮布局及改绑 J 后的四语提示通过。再保存并用独立进程恢复，按 J 释放两辆后再次派出，七车十一担实际交付，八人集合，演义 4/4。已结算旧槽被拦截，原槽摘要一致。4 个隔离离线 Windows 进程共通过 91 项，结算段使用四倍速。 [Windows 验收收据](../qa/campaign_transport_groups_20261116/windows_loaded_cart_order_preservation_2ff9a3e5.json)

## 2026-11-24 Windows 迷雾双版短测

同一夹具各执行一次六入口短测，每版 20 次进出。实战活动、关键节点释放和战役进度文件读回均通过。候选 7d5e25ef 两个完整分钟的最高 P95/P99 为 13.971/26.557 ms，开发基线 9017cb7e 为 23.788/45.348 ms。基线第二分钟超出 16.7/33.3 ms 门槛，本轮到此保留短测结果。此前候选十分钟验收未通过，迷雾试验仍留在本地试验分支。 [短测收据](../qa/battle_entry_timing_20261116/windows_fog_short_control_7d5e25ef.json)

## 2026-11-24 Windows 战争迷雾刷新复用

Windows 迷雾同步试验保留定向对照和完整帧时记录。 经典驻守、高俅关的原生同态对照通过 39 项。画面纹理、逻辑格、剩余时间与敌人显隐逐项一致。真实进出场的 99 次刷新中有 32 次复用视野。就地对照的整次刷新耗时中位数在视野来源同格时下降 89.7%–95.5%，跨格对照变化 -1.4% 至 +72.2%。跨格的正数表示节省，负数表示增加。 [原生视野对照](../qa/battle_entry_timing_20261116/windows_fog_refresh_7d5e25ef.json) 原生六入口候选 7d5e25ef 正常速度运行 605.188 秒，88/88 次交战及 88/88 次关键节点释放通过，战役进度字节一致。完整分钟最高 P95/P99 为 96.559/259.364 毫秒，十分钟验收未通过，见失败记录。 随后同机以相同夹具运行开发基线 130 秒，完整分钟最高 P95/P99 为 51.990/124.810 毫秒。 [六入口长测](../qa/battle_entry_timing_20261116/windows_candidate_7d5e25ef_mode_soak_600.json)

实现和原生对照夹具保存在本地试验分支 `codex/windows-fog-refresh-20261124`。

## 2026-11-24 Windows 密集小队单位分离

Windows 战况中，48 至 63 个机动单位平均每个已占用的空间格超过 2.5 个单位时，使用既有批量分离算法。占位和通行边界用本次开发基线逐步对照。 原生成品竞技场六组 53 单位的实时站位，位置对照逐一相同。单次分离中位耗时下降 10.8%–40.4%。现行开发基线的 105 项位置与状态检查通过，合计 82,872 次坐标比较。两次原生竞技场进场用相同战况逐步比较 480 个物理步，位置和推挤后的状态均一致。其中 465 步触发新版分支，分离耗时中位数每步 1.561 → 1.287 毫秒。独立启动的两版战况摘要存在差异，原始对照见收据。 [位置与成品对照](../qa/battle_entry_timing_20261116/windows_compact_separation_9017cb7e.json) Windows 候选 9017cb7e 正常速度运行 602.672 秒，六入口活动与关键节点释放均通过 95/95，存档字节一致。完整分钟最高 P95/P99 为 15.166/26.926 毫秒，十分钟验收通过。 同包首次长测也留档，完整分钟最大 P95/P99 为 38.207/91.390 毫秒。 紧接着用同一夹具跑开发基线的前两分钟，最高 P95/P99 为 10.768/27.308 毫秒。这组短对照用于复核帧时环境。 [六入口长测](../qa/battle_entry_timing_20261116/windows_candidate_9017cb7e_mode_soak_600.json) [首次长测](../qa/battle_entry_timing_20261116/windows_compact_separation_first_soak_9017cb7e_600.json)

## 2026-11-24 Windows 交战慢帧分段

开发基线 f76e44fd 与台地试验 d09f8f4f 各跑约四分钟，同样的六入口均进退 38 次。完整交战中的 35 个长帧里，34 个的最长区间位于开始绘制之前，其中 18 个落在物理信号到空闲信号，16 个落在空闲信号到绘制前。31 个长帧之间执行了至少两步物理更新。分段记录用于定位耗时。 另开分项计数。竞技场一帧 70.8 毫秒，物理区间 42.6 毫秒，其中单位逻辑 17.7 毫秒，单位分离 13.2 毫秒。经典驻守一帧 91.8 毫秒，物理区间 41.5 毫秒，其中单位逻辑 15.1 毫秒，空间网格 6.6 毫秒，战争迷雾 6.5 毫秒。分项在隔离原生窗口用现有 Battle 与 Unit 计数器测得。 [Windows 分段收据](../qa/battle_entry_timing_20261116/windows_play_frame_phases_f76e44fd_d09f8f4f.json)


## 2026-11-24 Windows 梁山入口台地绘制复用

Windows 本地试验复用梁山台地网格。六入口验收未通过，候选结果保留。 两份预设在八个隔离 Windows 进程交替运行，共 32 次实际菜单进出。重进时点击到首帧中位数 188.0 → 175.9 毫秒，最长绘制间隔中位数 109.9 → 97.2 毫秒，就绪到开始绘制中位数 47.5 → 36.6 毫秒。第一组首进点击到首帧中位数 530.4 → 578.3 毫秒。另以相反顺序补跑 8 个独立进程，两组共 16 次首进的中位数为 511.1 → 489.8 毫秒，完整样本和各阶段见收据。 [新旧成品及渲染验证](../qa/battle_entry_timing_20261116/windows_liangshan_terrace_reuse_d09f8f4f.json) [六入口长测](../qa/battle_entry_timing_20261116/windows_candidate_d09f8f4f_mode_soak_600.json) 同包首次长测 P95/P99 峰值分别为 20.682/57.679 毫秒，超过门槛。超标分钟的慢帧主要处于交战阶段。独立复测结果另记，保留两次完整数据。 [首次长测](../qa/battle_entry_timing_20261116/windows_terrace_first_soak_d09f8f4f_600.json)

两轮十分钟的帧时结果见各自收据。原生隔离测试和实现保存在本地试验分支 `codex/windows-terrace-experiment-20261124`。

## 2026-11-24 自定义驻守首帧绘制与主线程取样

两轮隔离 Windows 六入口长测覆盖第 65 次自定义驻守。首次所测就绪至绘制前约 123.5 毫秒，第二轮新增画布回调和内存采样边界。 [Windows 绘制追踪](../qa/battle_entry_timing_20261116/windows_cycle11_draw_cpu_f76e44fd.json)


## 2026-11-24 自定义驻守 Windows 地图分段加载

Windows 从已保存预设开始自定义驻守时，在加载画面内准备地形、寻路和布景。预设数值仍在正局部署时应用。重进最长间隔的中位数从 133.5 到 95.3 毫秒。已核对两份不同预设。 [实际预设对照](../qa/battle_entry_timing_20261116/windows_custom_defense_prepared_map_f76e44fd.json) [六入口长测](../qa/battle_entry_timing_20261116/windows_candidate_f76e44fd_mode_soak_600.json)

## 2026-11-24 高俅关 Windows 地图分段加载

Windows 选关开始高俅关时，在加载画面内准备梁山地形、寻路和布景。开场对白、部队和任务在场景挂载后初始化。32 次同机对照中，重进最长间隔中位数从 134.5 到 95.1 毫秒。高俅关正式版旧档续玩检查通过。 [出征对照与分段](../qa/battle_entry_timing_20261116/windows_gao_prepared_map_27e27e9f.json) [六入口十分钟收据](../qa/battle_entry_timing_20261116/windows_candidate_27e27e9f_mode_soak_600.json)

## 2026-11-24 黄泥冈 Windows 地图分段加载

Windows 从菜单开始黄泥冈时，加载画面先画出，随后在最后一帧加载画面前准备地形、寻路和场景物件。开场对白、部队和任务在场景挂载后按原入口初始化。首进到战场首帧中位数 457.5 → 378.0 毫秒。 [黄泥冈出征对照](../qa/battle_entry_timing_20261116/windows_huangnigang_prepared_map_fb1da805.json) [六入口十分钟收据](../qa/battle_entry_timing_20261116/windows_candidate_fb1da805_mode_soak_600.json)

## 2026-11-24 PC 本局信息复制与剪贴板占用反馈

暂停和结算的「复制本局信息」在 Windows 确认能读回时显示已复制。剪贴板被占用时显示「复制失败，点此重试」。原候选在占用时会误报成功。候选 acc67e63 通过独立不可见窗口站复测，受控占用时外部读回为空，按钮正确提示重试。解除占用后，暂停和结算四语共 8 次实际点击，Windows UTF-16 文本经换行归一后与对应本局信息逐份一致。两轮的交互桌面剪贴板序号和格式数量均一致。测试使用 1280×720 隔离原生窗口和受控战报，结算面板由验收场景打开。 [Windows 剪贴板验收收据](../qa/battle_entry_timing_20261116/windows_feedback_clipboard_retry_acc67e63.json)

## 2026-11-24 最新 Windows 候选六入口十分钟整合验收

候选 bdafa9ee 在 1280×720 Vulkan Forward+ 隔离 Windows 窗口以正常速度运行 600.995 秒，六入口共进退 95 次。实战活动 95/95，对应节点释放 95/95。战役进度字节一致。最差完整分钟 P95/P99 为 12.688/32.117 毫秒。收尾时工作集与私有字节较首轮分别变化 +33.5、+39.8 MiB，孤立节点 0 个。十分钟验收通过。黄泥冈单次进场最长绘制间隔为 406.7 毫秒。 [六入口长测收据](../qa/battle_entry_timing_20261116/windows_candidate_bdafa9ee_mode_soak_600.json)

## 2026-11-24 最新 Windows 候选八章续玩回归

候选 bdafa9ee 用正式 Build 26873421 先前实机生成的八份开局档逐章继续。通过原小地图指令移动同一战场单位，再从暂停保存。独立进程读回新档，核对原部队、血量、位置、路径、军资、地形摘要和任务事件。16 个隔离离线 Windows 进程共通过 200 项，原始首代槽与首代账本逐份按 SHA-256 复核一致。 [八章隔离成品回归](../qa/battle_entry_timing_20261116/windows_current_public_26873421_campaign_migration_bdafa9ee.json)

## 2026-11-24 高俅关 PC 任务栏付费重募刘唐

载刘唐的船沉没后，PC 任务栏可点「付费重募刘唐」。忠义堂按正常费用排队，玩家可继续指挥已选中的部队。资源不足沿用训练提示。成功排队后收起按钮，训练完成才在岸上出阵。

Windows 候选 bdafa9ee 从正式 Build 26873421 来源的双船撤离档继续。按普通玩家指令迎敌，原载船被官船击沉，火攻战果保留。960×540 的四语按钮均处于可点击区域。保存待重募状态并独立重启，实际点击支付 175 金、34 木，原选择和镜头保持，额外触发仍只扣一次费用。在训练途中再存，独立重启后实际出阵一人并正常收兵，演义 3/4。再次继续时，已结算旧槽被拦截。四个隔离离线 Windows 成品进程共通过 68 项。战斗使用四倍速自动指令，资源不足单独用受控点击验证。 [Windows 验收收据](../qa/campaign_naval_recovery_20261116/windows_gao_recruit_liu_tang_bdafa9ee.json)

## 2026-11-24 高俅接应船沉没后的 Windows 续玩

从 Steam Build 26873421 来源的已撤船档正常继续，送仍载刘唐的阮小二船进入交战水域。官船在 585.95 游戏秒击沉原船，火攻撤离保留。原忠义堂支付 175 金、34 木，在重募排队时用暂停菜单保存。独立重启保留原队列、计时、资源和火攻战果，于 627.22 游戏秒观察到一名新刘唐出阵，随即正常收兵，演义 3/4。第三进程拒绝已结算旧槽，战役记录与存档指纹一致，关闭提示后返回主菜单。三次隔离离线 Windows 成品进程通过 41 项，使用四倍速自动下达正常玩家指令。 [Windows 验收收据](../qa/campaign_naval_recovery_20261116/windows_gao_late_loss_resume_2656b5f0.json)

## 2026-11-24 Windows 六入口内存采样对照

短测结束私有内存，5efd3fb0 为 2011.0、2022.9 MiB，2656b5f0 为 2010.8、2017.7 MiB。四次首次观察到 128 MiB 私有提交区的返回点依次为经典驻守、自定义驻守、经典驻守、高俅关。四次高俅首进的区间还各新增 8 个 32 MiB 私有提交区。采样粒度为相邻两次返回菜单间隔，分配归属仍待定位。

已有两次十分钟长测的结束私有内存约为 2053.9、2044.8 MiB，首轮返回时相差约 125.5 MiB。短测用于定位变化时点，2656b5f0 的原十分钟内存回落判定继续为未通过。 [Windows 内存采样与原长测对照](../qa/battle_entry_timing_20261116/windows_classic_defense_memory_checkpoints_2656b5f0.json)

## 2026-11-24 经典驻守跨版本验收

离线原生验收从 Steam 正式 Build 26873421的第 1 波途中续玩至候选 6164ba82，第 2 波实际出现后再存，独立重启继续第 2 代。覆盖原部队、资源、波次和计时。四语、性能与真人体验仍按各自证据记录。 [Windows 续玩验收](../qa/battle_entry_timing_20261116/windows_classic30_public_26873421_migration_6164ba82.json)

黄泥冈 Windows 开场后台准备七张商客头像。对白按场上人物的外观直接取图，省掉随后会被覆盖的吴用普通头像。本版成品不再读入那张 1.63 MiB 的导入纹理。开场三页、七名好汉的头像路径与原版一致。 同机四次普通菜单出征中，点击至战场首帧中位数 505 → 490 毫秒，每版两次。进程启动至主菜单可操作的中位数为 7.31 → 7.80 秒。确认减少一次读取，整体耗时仍需更多样本。 六种菜单入口各首进和重进一次，12 次均能开战、下达首条移动并返回。祝家庄和高俅等开场共核对 26 页实际头像或占位。Steam 前台、云档和十分钟帧时另验。 [开场读取与进场数据](../qa/battle_entry_timing_20261116/windows_opening_portrait_entry_ee9f29f5.json)

黄泥冈 PC 任务栏可点「送待令空车去装货」。每辆待令空车前往自己的装车点。已在路上、改道或正在据守的车辆保持原命令。可用 S 停止，随后重新下令。到场才装货，出冈与最后集合仍各由玩家决定。

正式 Build 26752476 的酒计实战档有七辆空车，其中一辆已驶向装车点。Windows 候选 42604585 从主菜单继续。960×540 四语下，一次点击派出四辆待令车，原装货令、改道和据守均保留。之后停止三辆并重新下令，在途从暂停菜单保存退出。独立重启继续原七条路线，七车实际装货，再下令出冈并集合，运出十一担，演义 4/4。四个隔离离线进程共 87 项通过，含终局旧档拦截。真人试玩和此候选的 Steam 前台与云档待验。 [Windows 空车装货验收](../qa/campaign_transport_groups_20261116/windows_empty_cart_dispatch_42604585.json)

Windows 拆包候选 104ae848 与内嵌候选 fb368b0f 用八个隔离原生进程复测同一黄泥冈出征。菜单就绪即出征时，点击至战场首帧中位数 467 → 564 毫秒，加载提示至挂载 223 → 301 毫秒。等八首背景音乐就绪后再出征，分别为 432 → 477 和 219 → 256 毫秒。每种条件两次，首个加载提示均约 14 毫秒。额外等待主要集中在场景挂载前，复测尚不足以区分数据读取、资源解码与线程调度。 后续优先定位挂载前的纹理解码和载入时序。 [出征分段对照](../qa/battle_entry_timing_20261116/windows_split_sortie_phase_control_104ae848.json)

Windows 拆包候选 104ae848 已把 EXE 与独立数据包共同纳入启动和存档校验。本机四次隔离对照中，主菜单可操作中位数从 10.80 秒降至 7.49 秒，点击出征到战场首帧从 429 毫秒增至 584 毫秒。 下一轮继续复查出征帧间隔、其他模式与十分钟内存，Steam 前台与云档用同一候选另验。 [Windows 拆包验收](../qa/battle_entry_timing_20261116/windows_split_payload_and_resume_104ae848.json)

Windows 候选 fb368b0f 先绘制菜单，再在后台合成曲目和转换 PCM。按旧包、新包、新包、旧包运行四个离线成品进程，首张进度画面中位数 11.15 → 9.67 秒，主菜单可操作中位数 12.68 → 11.06 秒。新版首张菜单画面已绘制后 302–304 毫秒开始播放首曲。普通战役开战切换战曲，回菜单恢复经营曲。8 首固定种子音轨 PCM 数据逐字节一致，首曲合成期间退出亦通过。

上一轮用相同内容试验了 Windows EXE 和 PCK 分离，调用 Windows 创建进程至返回的中位数从 5.01 秒降至 0.33 秒。上一版 fb368b0f 的试玩包维持内嵌布局，存档身份绑定 EXE。 [Windows 启动与音频验收](../qa/battle_entry_timing_20261116/windows_startup_music_and_pack_fb368b0f.json)

六入口十分钟长测第 1 分钟私有字节较热身后增加 137.8 MiB，第 8 到第 10 分钟变化 +0.09 MiB。随后分别在上一个 Windows 包 1ccb8af6 和新版 bf99bd12 走两轮相同入口，逐次返回菜单取进程内存。从第一轮至第二轮末，旧包工作集和私有字节增加 7.5、8.4 MiB，新版增加 4.3、4.2 MiB。新版两轮之间，最大单段私有字节增长出现在返回经典驻守后的采样，增加 2.3 MiB。新版长测热身点的私有字节为 1883.6 MiB，逐次短测首轮结束为 2006.0 MiB。每版一次短测，记录显示首轮采样的内存存在较大差异，完整十分钟内存验收仍待通过。 [逐次返回采样](../qa/battle_entry_timing_20261116/windows_mode_memory_followup_bf99bd12.json)

以正式版、候选、候选、正式版的顺序运行四个独立 Windows 进程。在共用的系统文件缓存下，进程启动到首次画出进度提示与主菜单可操作的中位数分别为 9533.1/9207.9 和 10838.1/10495.9 ms，进程启动到黄泥冈出征按钮显示为 10866.6/10522.4 ms。点击出征到画出加载提示、战场首帧、首次下令画出分别为 15.3/14.3、407.4/392.0、521.8/498.0 ms。四次实际点进正常战役，通过游戏选兵接口选中单位后均能用右键移动，隔离战役进度字节一致。 本机 Steam 安装的清单和六个文件摘要与 Build 26752476 一致。本次启动计时从游戏进程创建开始，使用原主场景和隔离离线档，读对白时间和 Steam 客户端前台体验另验。 [启动与出征收据](../qa/battle_entry_timing_20261116/windows_fresh_process_startup_bf99bd12.json)

大破连环马击溃十二骑后，展开任务栏即可点「投石车绕南侧」。选中投石车时派选中的，未选时派空闲的。投石车沿南缘到敌营东边，玩家可用 S 停止、右键改道，并自行决定抓韩滔与攻营的先后。 用正式 Build 26752476 在普通战役里生成十二骑已破的本地存档。Windows 候选 bf99bd12 从该档继续，验过 960×540 四语按钮、保留现有命令、S 停止、右键改道、在途保存及独立进程恢复。两辆投石车在续玩后用 132.67 游戏秒沿南缘到位。步军随后生擒韩滔，明确下达攻城令后击破大营，自然通关并达成演义 4/4。五个隔离原生成品进程共 104 项通过。 首玩仍需观察玩家能否自然找到这个按钮、是否知道到位后怎样攻营。 [Windows 验收收据](../qa/campaign_cavalry_escort_20261116/windows_lianhuanma_southern_siege_bf99bd12.json)

Windows 离线候选 1ccb8af6 从正常菜单开始新局，实际走完引骑、撤步和徐宁与钩镰手的近身合击，在 32.55 游戏秒完成教场后保存。独立重启原样读回军资、十二骑身份与两路计时。守住中军后逐骑记录先破阵再击溃，韩滔被擒，官军大营被毁，呼延灼退走。808.55 游戏秒通关，演义 4/4，中军剩 1500 生命。三进程共 37 项通过，终局旧档被拦截，存档和已入账的战果摘要一致。 真人正常速度下的教场路线与破阵理解仍待验。 [Windows 验收收据](../qa/campaign_cavalry_escort_20261116/windows_lianhuanma_all_four_seals_1ccb8af6.json)

高俅、经典驻守和自定义驻守先显示加载画面，再用原像素校验逐批处理预读布景。同机四个原生进程对照中，高俅首次进场最长绘制间隔的中位数由 297.4 ms 变为 219.8 ms，场景挂载至就绪由 200.3 ms 变为 130.0 ms。点击到战场首帧由 422.7 ms 变为 420.5 ms。 Steam 前台和真人感受待复查。 [Windows 进场验收](../qa/battle_entry_timing_20261116/windows_liangshan_loading_calibration_1ccb8af6.json)

快活林打赢后，PC 任务栏可点「让施恩接店」直接交割，也可以先点「让武松说清条件」，谈妥后再接店。到旗标后仍需现场办理，可手动停止或改道。 从正式 Build 26752476 真实打赢蒋门神后的旧档继续。Windows 候选 `94629f93` 的 960×540 窗口四语操作通过，谈完派施恩途中保存并独立重启，原路到场结算演义 2/4。同一旧档另一份直接接店，演义 1/4。五个隔离进程共 97 项通过。 [Windows 验收收据](../qa/campaign_counter_window_20261116/windows_shop_handover_94629f93.json)

按正式版、候选、候选、正式版顺序运行四个独立 Windows 进程。六个入口各首进和重进一次，共 48 次。自定义驻守首进显示加载反馈的时间从 165.7 ms 降至 12.0 ms。最长单次进场绘制间隔在正式版和候选均出现在高俅首进，分别为 338.6 和 233.5 ms。祝家庄的两版首进首帧中位数分别为 349.4 和 355.1 ms。 Steam 前台、从双击到可出征及真人体验待验。 [Windows 进场对照](../qa/battle_entry_timing_20261116/windows_release_compare_201c2c5f.json)

江州救下宋江、戴宗后，PC 任务栏可点「送获救者登船」。二人各走向自己的旗标，护卫继续原有指令。撤离途中仍可停止、改道或先走白龙庙。两人上船后由玩家决定何时开船。 Windows 原生旧档、双人在途再保存、重启和四项演义结算已验证。真人首玩继续观察能否找到任务按钮、识别码头危险和主动改道。 [Windows 验收收据](../qa/campaign_pursuit_20261116/windows_jiang_boarding_201c2c5f.json)

Windows `cf173596` 已完成经典驻守全 30 波、三次续玩与终局旧档拦截。兼容渲染观察中，第 12、24 波所在采样分钟的 P95 为 17.746 和 17.720 ms，先保留为定向性能复查区间。Steam 前台与真人体验继续跟踪。 [Windows 验收收据](../qa/classic30_continue_20260909/windows_full_cf173596.json)

野猪林 PC 护送可从任务栏直接下令。正式版救人后存档的继续、行军中再保存与重启已按 Windows 原生入口验证。真人首玩仍分别观察歇脚选择、停止及完成条件是否看得懂。 [Windows 验收收据](../qa/campaign_escort_arrival_20261116/windows_escort_shortcuts_42f13534.json)

续玩当前存档后，若本机读入的同一份存档仍原样存在，点一次「保存并退出游戏」即可。新开一局或本机存档已被更新时，继续使用覆盖确认。 [Windows 验收收据](../qa/battle_entry_timing_20261116/windows_same_checkpoint_resave_cf173596.json)

黄泥冈复用 Windows 地面图集后，重进道具及小景初始化中位数由 26.97 ms 降至 2.44 ms。首次出征仍按需读取纹理。六入口十分钟验收通过，偶发长帧继续跨模式跟踪。 [Windows 验收收据](../qa/battle_entry_timing_20261116/windows_ground_overlay_atlas_a8ba93b8.json)

Windows 候选 913ee3ec 使用六入口原顺序混跑 604.6 秒，共 96 次进出。战斗活动、关键节点释放和战役进度字节检查通过。最差完整分钟 P95/P99 为 6.7/11.9 ms。按现有十分钟验收阈值通过。1v1 共 16 次，最长进场绘制间隔 88.5 ms。历史峰值仍待复现定位。

本次六入口最长进场间隔为黄泥冈 413.0 ms，其中最大一段在地图节点到 HUD，覆盖 129.1 ms。这一局点击后 2.1 ms 画出加载提示，835.1 ms 画出战场首帧。信号用于观察时间边界。该间隔周边的 636 ms 采样窗口中，机器总 CPU 利用率约 85%，窗口也包含卡顿前后的活动。Steam 前台实测待验。 [Windows 混合入口分段收据](../qa/battle_entry_timing_20261116/windows_mixed_entry_phases_913ee3ec.json)

## 2026-11-16 出征与模式进场卡顿

Windows 候选 2656b5f0 在 1280×720 Vulkan Forward+ 一倍速离线运行 601.127 秒。六入口共进退 96 次，实战活动通过 96 次，关键节点释放 96 次。战役进度字节一致。完整分钟最大 P95/P99 为 7.577/12.763 毫秒。十分钟验收未通过。经典驻守 16 次进场的最长停顿为 109.1 毫秒。全轮最长进场绘制间隔为 211.5 毫秒，出现在黄泥冈。另从实际菜单验过 20 波、60 波及随机 1 和 999 波的选项、开战与第一条移动。 [六入口十分钟收据](../qa/battle_entry_timing_20261116/windows_candidate_2656b5f0_mode_soak_600.json)

当前候选 5efd3fb0 在三个独立 Windows 进程按经典驻守正常选关进退 12 次，单次最长停顿约 223 毫秒。前次混合长测记录的 525.9 毫秒尖峰在这组短测里没有复现。 新旧版八个独立 Windows 进程按两组相反顺序共进行 32 次正常开战和返回。首进最长停顿中位数 198.5 → 149.2 毫秒，重进 134.8 → 91.7 毫秒。点击到首帧中位数首进 387.3 → 377.3 毫秒，重进 164.7 → 160.4 毫秒。隔离离线成品 1280×720 Vulkan Forward+，计时对照两版均为 60 FPS 上限。开发稳定分支采用 2656b5f0 的实现。 [经典驻守首帧与布局对照](../qa/battle_entry_timing_20261116/windows_classic_defense_prepared_map_2656b5f0.json)

Windows 候选 5efd3fb0 以 1280×720 Vulkan Forward+ 一倍速完成 602.211 秒隔离离线运行。六入口进退 96 次，实战活动通过 96 次，关键节点释放 96 次。战役进度字节一致。完整分钟最大 P95/P99 为 10.265/18.805 毫秒，均出现在第 9 分钟。十分钟验收通过。最长进场绘制间隔为 525.9 毫秒，出现在经典驻守。 [六入口十分钟收据](../qa/battle_entry_timing_20261116/windows_candidate_5efd3fb0_mode_soak_600.json)

从「驻守战 → 加载自定义配置」打开实际保存的预设。八个独立 Windows 进程各做一次首进和三次重进，按旧、新、新、旧和新、旧、旧、新轮换。32 次均核对预设、正常开战、移动指令、返回和战役进度。最长停顿中位数首进 238.5 → 214.5 毫秒，重进 139.0 → 128.2 毫秒。点击至首帧中位数首进 441.6 → 427.1 毫秒，重进 171.7 → 160.8 毫秒。首进点击至战场挂载中位数为 198.3 → 209.6 毫秒。首进到首帧的最慢单次由 475.0 变为 519.0 毫秒，挂载前等待仍有波动。 另用基线在三个独立进程测了 12 次真实自定义预设进退场，最大绘制间隔为 284.0 毫秒。前次六入口长测出现的 469.5 毫秒停顿在此轮短测尚未复现。样本来自隔离 Windows Vulkan Forward+ 原生窗口，鼠标指令通过测试窗口内接口发出。 渲染调整进入稳定分支，六入口长测结果已另行记录。 [配置菜单与地形首绘对照](../qa/battle_entry_timing_20261116/windows_custom_defense_terrain_first_draw_5efd3fb0.json)

Windows 候选 49a27a43 以 1280×720 Vulkan Forward+ 一倍速实跑 602.079 秒。六入口 95 次进退，全部通过实战活动、节点释放和战役进度字节核对。最差完整分钟 P95/P99 为 11.048/20.365 毫秒。结束菜单孤立节点 0 个，工作集和私有字节较首轮结束增加 31.4、35.6 MiB。自定义驻守首进仍有一次 469.5 毫秒绘制间隔。

黄泥冈试验为任务和战报的 390 条四语短句复用同次登记中相同模板与参数类型的校验。四语翻译表共 27,416 条键值逐条对照一致，六种异常批次返回相同错误并保持登记的原子性。四个独立 Windows 进程交替跑黄泥冈时，本关定义阶段首进中位数 14.6 → 15.8 毫秒，重进 13.4 → 11.0 毫秒。点击至首帧的中位数分别为 726.6 → 891.6、127.8 → 137.5 毫秒。样本来自带阶段探针的隔离 Windows 离线成品。由于两种条件下首帧耗时都增加，本次保留原实现。 [十分钟验收](../qa/battle_entry_timing_20261116/windows_candidate_49a27a43_mode_soak_600.json) [黄泥冈四进程对照](../qa/battle_entry_timing_20261116/windows_huangnigang_phrase_format_c6f3c895.json)

Windows 候选 dfe197b3 用 Vulkan Forward+ 以 1280×720、一倍速离线运行 601.167 秒。六入口 94 次进退全部有实际战斗活动、释放关键节点并保留进度原值。十分钟验收未通过。第 8 分钟 P95 为 20.701 毫秒，门槛为 16.7 毫秒。第 5 分钟的最高 P99 为 32.161 毫秒，在 33.3 毫秒门槛内。第 8 分钟，正常战斗的 9,549 个绘制间隔中有 843 个超过 16.7 毫秒，慢帧分布在多个入口的对战阶段。工作集和私有字节较首轮结束分别增加 29.8、37.0 MiB，内存回落通过，结束菜单孤立节点为零。进场峰值出现在自定义驻守重进。加载提示在 3.7 毫秒画出，随后最长绘制间隔为 754.1 毫秒，和地图节点至 HUD 的阶段重叠 283.7 毫秒，和场景就绪至战场首帧的阶段重叠 308.1 毫秒。 [十分钟验收收据](../qa/battle_entry_timing_20261116/windows_candidate_dfe197b3_mode_soak_600.json)

同一候选在独立诊断进程用阶段探针覆盖六入口 8 次进出。黄泥冈首次挂载至就绪为 144.6 毫秒，其中单位及道具部署 45.6 毫秒、HUD 构建 41.5 毫秒。同进程重进时部署 20.3 毫秒、HUD 构建 14.1 毫秒。单独把部署步骤拆开测量，以确认枣车、人物初始化及道具读盘各自的占用。 [分段诊断收据](../qa/battle_entry_timing_20261116/windows_candidate_dfe197b3_mount_stages.json)

在同一冻结包用四个独立进程交替诊断。黄泥冈七辆枣车和一只枣筐的资源路径、位置及尺寸一致。出征后一次加入八张后台纹理请求，部署中位数由 38.8 毫秒降至 14.9 毫秒，点击至首帧由 666.3 毫秒增至 708.2 毫秒，最长绘制间隔由 516.9 毫秒增至 532.0 毫秒。每组两次，时间含分段探针开销。本次方案未采用。 [预读对照收据](../qa/battle_entry_timing_20261116/windows_candidate_dfe197b3_cart_prefetch_trial.json)

正式 Build 26873421 和当前 Windows 候选 dfe197b3 各用两个独立进程，七个入口首进和重进共 56 次，均能下令并返回主菜单，战场节点均释放，隔离战役进度字节一致。以每版两次的中位数比较，14 组里 13 组战场首帧更快。黄泥冈首进首帧由 531.1 毫秒降至 445.3 毫秒，自定义驻守首进由 248.5 毫秒增至 262.6 毫秒。候选最长绘制间隔为 248.0 ms，出现在黄泥冈首进，覆盖场景挂载到就绪及首帧绘制。经典驻守首进有一次加载提示到 78.7 ms 才画出。两项分别追查战场初始化与确认后加载提示前的等待。本机隔离离线采样，启动检查就绪后同顺序复测。Steam 登录前台、真人操作体验及当前候选十分钟长测仍待验。 [成品进场收据](../qa/battle_entry_timing_20261116/windows_entry_compare_26873421_dfe197b3.json)

Windows 拆包候选 104ae848 在 1280×720 Vulkan Forward+ 隔离原生窗口以一倍速切换六入口，实跑 603.751 秒。95 次均通过正常开战、实际战斗活动和关键节点释放，战役进度字节一致。结束菜单节点 74 个、孤立节点 0 个。工作集和私有字节较首轮结束分别增加 43.2、49.3 MiB，均在现有回收阈值内。第 3 分钟 P95/P99 达到 18.803/46.758 毫秒，超过 16.7/33.3 毫秒门槛，十分钟帧时验收未通过。全部进场中最长绘制间隔出现在高俅，为 286.4 毫秒，其中与地图节点至 HUD 阶段重叠 135.8 毫秒。 后续按慢帧分钟与进场阶段分别复查。 [六入口原生长测](../qa/battle_entry_timing_20261116/windows_mode_soak_600_104ae848.json)

Windows 候选 `bf99bd12` 实跑 602.669 秒，六入口 96 次进出。战斗活动 96/96，关键节点释放 96/96，战役进度字节一致。最差完整分钟 P95/P99 6.071/8.297 ms。十分钟验收未通过，原因保留在收据。高俅直接进场共 16 次，重进首帧中位数 257.2 ms，进场最长绘制间隔 172.4 ms。该次场景挂载到就绪用 101.8 ms。六入口最大进场绘制间隔 340.6 ms，出现在黄泥冈，其中与「地图节点至 HUD」阶段重叠 88.3 ms。在隔离 Windows 离线窗口按一倍速进场。Steam 前台与真人体验待验。 [十分钟成品收据](../qa/battle_entry_timing_20261116/windows_mode_soak_600_bf99bd12.json)

Windows 候选 `f6eab724` 实跑 607.780 秒，六入口 95 次进出。战斗活动 95/95，关键节点释放 95/95，战役进度字节一致。最差完整分钟 P95/P99 13.506/27.810 ms。十分钟验收通过。1v1 的最长进场绘制间隔为 463.2 ms，单次峰值继续跟踪。高俅直接进场共 15 次，重进首帧中位数 292.2 ms，进场最长绘制间隔 290.6 ms。该次场景挂载到就绪用 183.7 ms。在隔离 Windows 离线窗口按一倍速直接进场。同机同期运行祝家庄短时源码检查和下一候选导出。实体操作、真人感受和 Steam 前台待验。 [十分钟成品收据](../qa/battle_entry_timing_20261116/windows_mode_soak_600_f6eab724.json)

Windows 候选 `cbf5fd2c` 在驻守选关和非空的自定义配置页显示 120 ms 后，每帧最多校验一张梁山贴图。页面切换时收取在途请求，已校验的贴图复用原缓存。经典驻守选关停留约 820 ms 后点击，首次挂载到就绪中位数 174.9 → 108.9 ms，点击到战场首帧 303.9 → 252.6 ms，每版两个独立进程。选关等待阶段最长绘制间隔 18.1 → 20.9 ms。样本来自隔离 Windows 离线窗口。上次长测的 499 ms 经典驻守长帧尚未复现，当前证据覆盖提前校验与同机首进对照。 [Windows 预校验收据](../qa/battle_entry_timing_20261116/windows_defense_scenery_preview_cbf5fd2c.json)

Windows 候选 `7ea5b5d3` 实跑 604.218 秒，六入口 96 次进出。战斗活动 96/96，关键节点释放 96/96，隔离档案未写入战役进度。最差完整分钟 P95/P99 7.988/13.760 ms。十分钟验收通过。高俅直接进场共 16 次，重进首帧中位数 259.4 ms，进场最长绘制间隔 165.2 ms。该次场景挂载到就绪用 98.6 ms。本轮最大间隔出现在经典驻守的第十次进入，为 499.5 ms，其中场景挂载到就绪 382.1 ms。经典驻守其余 15 次的最大间隔为 211.4 ms。在隔离 Windows 离线窗口按一倍速运行。条件为直接进场，实体操作、真人感受和 Steam 前台待验。 [十分钟成品收据](../qa/battle_entry_timing_20261116/windows_mode_soak_600_7ea5b5d3.json)

Windows 候选 `7ea5b5d3` 在高俅出征按钮连续悬停或聚焦 120 ms 后，使用既有校验器和缓存，每个绘制间隔最多处理一张贴图。持续聚焦约 820 ms 后点击，首次挂载到就绪中位数 214.2 → 141.3 ms，点击到战场首帧 377.1 → 279.6 ms。每版两个独立进程。同一轮选关聚焦期间，旧包与新包最长绘制间隔分别 17.7、20.2 ms。直接点击和短暂聚焦未开始预校验。直接出征各采一次，新候选点击到首帧为 432.5 ms。部分预校验时可直接出征。完成后切回焦点无需再次提交贴图请求。关闭选关后检索不到未收取的贴图请求，可以重新进入。样本来自隔离 Windows 离线窗口。Steam 前台、物理键鼠与长时内存回落另验。 [Windows 对照收据](../qa/battle_entry_timing_20261116/windows_gao_scenery_calibration_preview_7ea5b5d3.json)

高俅挂载探针中，初次布景组装 131.3 ms，同进程重进 48.7 ms。初次场景挂载至就绪 293.1 ms，就绪到首帧 124.8 ms。本轮减少开局技能文字处理。各 14 次技能特效初始化的中位数 19.5 → 11.0 ms。原始数据、当前内容包、含重叠关键词和自定义效果的配置、空输入四组输出完全一致。成品隔离包六入口共 48 次进出，均完成首条移动和战斗节点释放。新候选高俅点击到首帧 177.6–314.0 ms，最长绘制间隔 269.5 ms。首轮旧包同时有一次离线旧档复验。当前证据只确认技能初始化提速，整段进场仍需单独对照。本轮为 Windows 候选包隔离离线验收，Steam 前台与此候选的长时内存回落待验。 [Windows 验收收据](../qa/battle_entry_timing_20261116/windows_skill_visual_initialization_58cbcdb5.json)

本地成品包对照中，自定义驻守确认到加载提示的中位数 163.0 → 10.8 ms，到战场首帧 335.5 → 189.0 ms。六入口共 48 次进出，均发出首条移动令并释放战斗节点，未写入战役进度。新版最大帧间隔 234.1 ms，出现在高俅，包含约 172 ms 的场景挂载和初始化。本次去除了自定义驻守确认时重复遍历全技能表。后续进场计时继续分别记录确认反馈、场景挂载和战场首帧。测试在隔离 Windows 窗口离线进行。候选包未提交 Steam，正式客户端前台实测仍待补。 [原生进场收据](../qa/battle_entry_timing_20261116/windows_custom_config_decode_83f62108.json)

**状态：本地 Windows 候选已优化，Steam 实际入口待验。** 玩家可见问题是每次点「出征」或确认模式后，进场等待明显。待在 Steam Windows 正式客户端按战役、驻守战经典 30 关、1v1 普通和竞技场分别复测首次和重进。每轮记录点击到加载提示、战场首帧和首次可操作三段时间，并记录加载动画有无掉帧。2026-11-17 的四语进场文案验证仅覆盖文案和页面更新，进场性能按上述指标单独验收。

Windows 候选 4cc25919 已完成原生离线启动和三路编译包定向进场。祝家庄首帧约 394 ms，最长绘制间隔约 251 ms。实际 Steam 客户端仍需核对首次、重进及首次可操作时间。 [候选收据](../qa/battle_entry_timing_20261116/windows_candidate_4cc25919.json)

2026-11-17 本地 Windows 候选 `d645e44f` 已通过离线启动和六种入口的编译包检查。Windows 仍处于锁屏，Steam 正式客户端的冷进、重进和首次可操作时间仍缺实际前台记录。[候选核对](../qa/battle_entry_timing_20261116/README.md#windows-含矿点与接力补译的候选)

「继续上次战斗」已接入后台身份校验。Windows 源码版隔离续玩在校验期间持续绘制读取界面，无档时约 21 ms 返回提示。本批未重新封装 Windows 候选。[继续读取验证](../qa/battle_entry_timing_20261116/README.md#继续上次战斗后台校验)

**桌面主菜单已改为后台校验，Windows 候选的编译包通过四种菜单入口。** 玩家反馈每次点击「出征」或确认模式进场时明显停顿。三打祝家庄首次出征至战场首帧 45.85 秒，同一进程再次进入 20.17 秒。其中场景节点加入至就绪分别耗时 45.19 秒和 20.13 秒，期间没有新帧。打开剧情选关页分别为 35.06 毫秒和 13.89 毫秒。Steam Windows Build `26699320` 的出征耗时仍待实际界面量测。[原始数据与复现脚本](../qa/battle_entry_timing_20261116/README.md)

分段诊断显示，源码文件树扫描与校验占场景初始化约 98% 和 96%，首次为 44.31 秒，再次为 18.88 秒。Steam 安装包独立哈希实测为 5.90 秒和 7.23 秒，正式包端到端进场仍待实测。桌面主菜单进场已移出大文件读取和源码树扫描，加载时显示动画。祝家庄两次加载提示均在 5 毫秒内出帧，战斗身份与同步路径逐字段一致。Windows 本地候选已导出并启动，隔离宿主从同一编译包完成四个模式各两次菜单进场。同模板诊断 EXE 实测，祝家庄首次战场首帧 6.17 s、重进 5.77 s、竞技场首次 5.23 s，三次都及时画出加载状态。原候选的前台操作仍待测。[Windows 原生进场实测](../qa/battle_entry_timing_20261116/README.md#windows-原生-exe-进场实测)[阶段数据](../qa/battle_entry_timing_20261116/README.md#场景初始化分段)

等待主菜单后台校验完成后出征，Windows 诊断 EXE 的祝家庄、驻守战经典 30 关和 1v1 普通分别在 0.63、0.49、0.08 秒画出战场。刚开菜单立刻点竞技场的样本等了 5.13 秒，期间继续绘制加载。同模板诊断 EXE 已覆盖四种入口，线上正式包仍待界面实测。[Windows 主菜单预读](../qa/battle_entry_timing_20261116/README.md#windows-主菜单预读)

高俅关细分进场后，场景文件读取低于 1 ms。梁山布景的树木校验改为每局每种树一次，源码对照中战斗节点至就绪由 851.44 ms 降到 690.98 ms。[梁山布景校验对照](../qa/battle_entry_timing_20261116/README.md#梁山布景树木校验)

战役、驻守、1v1 和竞技场共用 `scripts/menu.gd` 的 `_launch()` 进入 `scenes/main.tscn`。正式客户端的首次和重复前台进场继续量测。记录点击到首个画面反馈、首个战场画面和首次可操作的时间。单项修复后对照数据，验证出征提示、输入、重复点击和存档身份校验。

最新本地候选 bd057018 已重验四个菜单入口与四语加载。高俅关英文开场也经本地原生 EXE 直达确认。计时来自编辑器宿主挂载发行编译包，Steam 正式客户端的首次和重进问题继续跟踪。[当前 Windows 本地候选](../qa/battle_entry_timing_20261116/README.md#windows-本地候选-bd057018) · [Windows 原生英文高俅关](../qa/battle_entry_timing_20261116/README.md#windows-原生英文高俅关)

Windows 源码版经当前异步菜单完成 70 次进出。各模式从启动回调至开战的中位数为 19.26–19.89 秒。关键节点均释放，逐分钟 P95 门槛仍未达标。[模式切换长测](../qa/battle_entry_timing_20261116/README.md#windows-主菜单模式切换三十分钟)

减少 Windows 源码目录重复打开后，祝家庄重进到战场首帧 19.00 秒 → 15.65 秒。本次仍采用源代码加载，正式客户端计时待测。[Windows 源码目录校验复用](../qa/battle_entry_timing_20261116/README.md#windows-源码目录校验复用)

身份清单组装优化后，Windows 源码祝家庄重进首帧 14.93 秒 → 11.31 秒。竞技场从 14.02 秒 改为 10.88 秒。[源码清单组装优化](../qa/battle_entry_timing_20261116/README.md#源码清单组装优化)

## 2026-11-16 八章深化计划已启动

祝家庄样板加上前营到达人数、未归营伤员选择和演义伤亡提示。已通过偏门路线的正式版旧档与自然结算验收。 [Windows 验收收据](../qa/campaign_siege_20261116/windows_evacuate_camp_025ef7ad.json)

江州白龙庙路线追加码头后卫选择，已覆盖正式旧档的分批登船与结算。 [Windows 验收收据](../qa/campaign_pursuit_20261116/windows_jiangzhou_shore_selection_f47fb1e0.json)

用户确认保留八关、允许关内重构、面向普通单机RTS玩家，三个短篇按短篇节奏验收，并要求“按计划开发，少测试”。[完整路线图](CAMPAIGN_ROADMAP_20261116.md)为当前新增工作的顺序入口：衔接已有续玩批次，祝家庄完整玩法样板，连环马战术，江州/大名府，高俅，短篇和整合收尾。既有存档、美术、性能和设备未完成项不缩减。每批只运行受改动影响的必要检查，不自动重开52/61矩阵。

首批在独立工作树推进祝家庄集结、出击、退守与侦察反馈；不覆盖主目录的未提交收据，也不改另一工作树的高俅/大名府提示。现有续玩候选仍独立验收，不能继承为本批通过。

## 2026-11-13 战役方向与当前顺序

按《魔兽争霸》和《帝国时代》的战役方向推进。英雄和对话交代冲突、提供战术能力，采集、生产、地图争夺和攻城由玩家指挥。军事章节要让玩家在资源、兵力和时机之间做选择。短篇保留人物特色，用现场判断和可补救的失误承担节奏变化。每章分别显示基础胜利与可选演义。

先闭合连环马胜利续玩，再集中做同源回归。连环马同时作为任务提示样板，按局势更新任务正文。体验调整进入下一次冻结候选，用普通键鼠分别观察守反与断援。八章处理顺序见[战役节奏](CAMPAIGN_PACING.md)。

本轮全量测试已按用户要求停止；后续按实际修改做必要的针对性测试。已过27个进程及未完成范围见[项目总览](PROJECT_STATUS.md)。

10月30日七人本人分层/独立轮转、交付/掉车衔接、车辆按需提示及公孙胜相位配准已完成各自必要专项；最新[原车跟随与轮角接力](../qa/cart_follow_relay_20261030/README.md)补枣车合法跟随及接手轮角，95项/12图通过。[分批设计与原始QA](TRIBUTE_CART_WHEEL_UNIT_20261018.md)保留来源和边界。继续枣车四向/轮转与本人空车配准、装载过渡、七人握把/自然动作、不同体型接力配准、其余章节/剧情状态的标签与战斗可读性、完整续玩及其余计划；人工整关和全量矩阵不阻塞独立开发。

本批[短黄泥冈人物标签](../qa/person_captions_20261030/README.md)复用车辆提示层，为七星、白胜及杨志提供固定逻辑画布尺寸名字/血条，与人物身体、载货车及HUD避让。四语/多尺寸、优先级、暂停镜头和原取车/交付联用按本批记录验收；960英文长消息拥挤时收起无空位的普通卡，选中白胜优先显示，消息隐藏夹具恢复全显。该范围不扩成其他章节/剧情状态或正常战斗/设备验收。

最新[剧情状态避让](../qa/story_captions_20261030/README.md)735项/11图完成功能专项，覆盖短章原昏迷/制服/被擒及普通押队查看；撤离/登船不留卡。21候选窄窗布局诊断20.756ms已列近期待办：[减少重复计算与同场景配对](../qa/caption_layout_cost_20261030/README.md)已完成一次优化，45组布局一致/173项/6图，窄窗中位17.840→14.090ms、暂停降23.2%；交付车小增94微秒如实记录，正常P95/P99、其他章节/战斗可读性仍待验。

10月28日Steam Windows Build26260970及四语补丁说明已交付，服务器下载与客户端启动退出已核验，本轮未合并main。详情见[项目总览](PROJECT_STATUS.md)与[发布记录](STEAM_UPDATE_20261028.md)。以下工作仍按实际未完成范围推进。

1. **黄泥冈人工整关与体验。** 取车、装货、运输、交付、死亡接力、重复交付保护、四语界面与内部存读档已接入；八人全活仍为可选目标，强夺和提前撤离保留。编译包普通路线1206项、九阶段专项1768项、四语多尺寸24图通过，已同步stable `f5325c25`。10月28日发行包必要检查、实际键鼠菜单／关卡进入／选择与右键任务／任务滚动／Esc和退出已验，并发布Steam Build26260970；完整普通键鼠酒计／运输整关与真人体验仍未计通过，不阻止独立代码工作。公开战役续玩仍关闭。[自动证据与失败记录](../qa/huangnigang_production_20261020/README.md)、[发行交付边界](../qa/steam_release_20261028/README.md)。
2. **恢复完整战役续玩（候选运行验证中）。** b22完整冻结／首次cold、44项视觉合同、高俅核心胜利416项、原19类持久化组件566项已通过；保存216项、设置406项、启动恢复387项、自然终局重试737项及显式释放失败模型154项通过。大名府153316双角色八进程1398项完整通过（Lu698／Shi700），实际两次保存、自然终局和独立重启拒旧槽闭合，完整来源／子进程／锁后验通过；旧失败保持原件。全量负例按用户要求停止，已过27个进程39383项；其余取消/未运行，52／61未授。后续按修改选择必要测试，完整矩阵不作为当前代码和文档工作的阻塞条件。连环马同源七进程、高俅造船／败局各三进程及其余章节同源回归、云同步、奖励仅一次仍待验。候选未采用生产，公开战役续玩保持关闭；[当前证据](../qa/campaign_progress_recovery_20261026/projectile_filter_candidate/VALIDATION.md)分开记录组件、加载、实际路线与未完成条件。
3. **剩余美术与原著纠偏。** 晁盖、吴用已接入独立轮转，刘唐已补本人分层与轮转；公孙胜、阮小二、阮小五也已补本人分层与轮转；交付/倒地掉车已按原车轮底衔接，不再重置到人物脚下；接续完善七人握把遮挡、自然推车动作、空车/装载与不同体型接力配准、其余章节/剧情状态标签与战斗可读性、骑乘体量与步态；接续杨林、公孙胜骑乘、邹润动作及陶宗旺／李云新头像候选，再按实际出场补人物/剧情变体、场景、特效及界面。候选须在实际关卡、图鉴和HUD核验后采用。新图和改图统一使用侧边栏浏览器中的ChatGPT网页端；本地仅必要裁切、缩放、导入与验证。
4. **完成整体验收。** 八章与九玩法完整回归、竞技平衡、真人试玩、正常时钟约10分钟性能/内存、切换清理及Android手机/平板触控、DPI和安全区验证。保留既有同负载P95≤16.7ms/P99≤33.3ms要求，不以局部截图FPS代替。

所有造型、兵器、动作及剧情调整先核对百二十回本；具体招式数值、动画编排和配色作为游戏设计说明，不新增原著情节。排行榜/每周挑战等后续平台功能排在既有质量工作之后，联机另行立项。

## 完整验收条件

以下保留原计划的完整批次与门槛；前述当前顺序优先，表内历史基础通过不授予全库或全游戏资格。


下表保留各专题范围及完整结束条件，执行次序以上方本轮确认的四批为准；不据此自动新增关卡、扩充成长系统或发布平台版本。每批只记录已完成的实现与实际验收，不按候选生成次数累计进度。

| 专题 | 工作批次 | 范围与交付 | 验收及结束条件 |
| --- | --- | --- | --- |
| 1 | 核心人物身份与动作 | 七名核心人物及晁盖基础四向已完成；其他人物按现行出场与头像/身体差异继续处理 | 每人逐方向审核待机、行走、攻击、受击、死亡，以及武器、脚点、骑乘、打击节奏和剧情换装；实际图鉴/HUD 与正常速度战斗目检，保留来源链 |
| 2 | 全库美术及界面 | 按真实出场频率补普通兵/剧情变体；重绘旧头像交叠与同质脸；处理场景清晰度、道具、技能/弹道和多尺寸 UI | 按当前八幕入口核对用途，不把所有非建筑定义都强制做五状态；同版来源/路由回归，实际缩放与战斗可读性、多分辨率截图目检 |
| 3 | 战役中途续玩 | 连环马补自然训练/交战、任务分支、同局生命周期及终局旧槽拒绝；再接高俅和大名府，并复验已有章节 | 实际落盘、退出、独立进程继续、再次保存、自然胜败及奖励不重发；九玩法同版回归和发行程序验证完成后再决定开放哪些入口 |
| 4 | 玩法、性能与设备收尾 | 无攻略试玩检验目标提示、操作、失败建议和不同计划的代价；补尾帧归因、切换清理及 Android 2.0.1 真机后验 | 自动路线与真人结论分别记录；桌面同负载比较，正常玩法 60 FPS、P95≤16.7ms/P99≤33.3ms 目标继续保留；按用户约 10 分钟长测要求设计能正常结束并核验清理的夹具，不擅自恢复 30 分钟要求 |
| 5 | 平台新功能 | 工坊已开放，后续功能方向为排行榜/每周挑战；再评估 Steam Input/Deck、卡牌等；联机合作单独立项 | 榜单按规则/难度/内容版本区分，固定种子，修改内容不进官方榜；先完成既有成就真实解锁、重启/离线回连验证。功能完成、设备实测和平台资格分别验收 |

大厅修复和呼延灼基础身份/四向均已完成，分别见 [大厅](DEFENSE_HALL_20261003.md)、[呼延灼](HU_YANZHUO_DIRECTION4_20261003.md)。具体美术缺项见 [全量美术台账](ART_COMPLETION_20260926.md)，平台方向见 [Steam 功能优先级](STEAM_FEATURE_PRIORITY_20260921.md)。快活林只在原著饮酒、挑衅、拳脚、交店内评估有效选择；是否改为插章、降级或删章须由用户决定，不自行扩写军事冲突或删章。


## 历史计划

旧阶段计划、失败与候选入口见[历史全文与恢复说明](../qa/storage_cleanup_20261020/README.md)及各自QA目录。旧PID、后台队列和旧源码准入不作为当前运行状态；没有缩减完整范围。
