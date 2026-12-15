# 当前项目总览

## 2026-12-15 Steam Windows 正式版（Build `27404859`）已上线

Steam Windows 正式分支 `default` 已由 Build `27375730` 更新至 **[Build 27404859](STEAM_UPDATE_20261215.md)**（Windows Depot `5088121` 清单 `7219063074003571579`，增量预估 `141.5 MB`，源提交 `51cf0db8`，回滚基线 Build `27375730`）：
- **上线验收**：原生 Steam 整合 QA `225/225`、拆包候选探针 `1,764/1,764`、SteamPipe Preview/Upload、服务端清单 7/7 SHA-1、Builds 页 `default` 标签与 SteamCMD `app_info_print` 回读、隔离全新下载 7/7 SHA-256 及 900 帧离线冒烟（`exit=0`、`19.34s`、0 告警）均全绿通过；[四语公告](https://store.steampowered.com/news/app/5088120/view/737064457493022731)（Event ID `737064457493022731`）已公开并逐语回读一致；本机 Steam 客户端 GUI 启动、真人完整通关及新独占长测未在本次执行。
- **后续存档兼容已预登记**：Build `27404859` 的内容标识与拆包身份已同步登记到 `scripts/run_campaign_save_version.gd` 并通过 `verify_save_origin_registry.py`（`13/11`）。详见[机器收据](../qa/steam_release_20261215/release_27404859.json)。

## 2026-12-15 四向五态精灵推进至 `60/68`、图鉴与成就 Mipmap 升级及阶段收尾

开发分支 `codex/sync-20260905-stable` 已完成 `Wave A–D` 阶段推进与两批渲染/图鉴打磨（代码与资产至 `4504dfe0`），并已按用户指示于 2026-12-15 快进合并同步至 `main`（Steam 线上正式版仍为 Build `27375730`，未重新出包或上传）：
- **真实四向五态精灵（`37 → 60/68`，+23 单位全量 `.png` + `.png.import` 入库）**：
  - **Wave A（`731be7bc`，`41/68`）**：董超、薛霸（含护送变体）、军汉、攻城冲车。
  - **Wave B（`7dafcb52`，`51/68`）**：梁山五核心兵种（喽啰、刀手、枪兵、弓手、轻骑）+ 官军火铳兵、牢子、蒋门神打手、老都管、虞候。
  - **Wave C（`1eadb9a3`，`57/68`）**：白胜、戴宗、张顺、张横、燕顺、石秀。
  - **Wave D 已完成（`e72d5353` / `bb2fdb5c`，`60/68`）**：栾廷玉、汤隆、柴进。
- **图鉴质感、成就 Mipmap 与八幕四向预载（`d1794dfc` / `4504dfe0`）**：`scripts/codex.gd` 升级古铜金边技能徽章卡片与 `◀/▶` 四向转台预览；为 60 枚 Steam 成就徽章与公孙胜独立肖像共 61 份 `.png.import` 开启 Mipmap；`scripts/art_db.gd` 升级全八幕四向预载并放开第 7 幕大名府散图四向预载。
- **全绿回归与发布门禁复核**：各自全新隔离目录无头实测 `combat_controls_regression_qa.gd`（`95/95`）、`campaign_controls_regression_qa.gd`（`36/36`）、`gao_capture_test.gd`（`19/19`）全部 0 失败；`verify_save_origin_registry.py`（`27290244`/`27310426`/`27375730`，`12/10`）、`verify_audio_provenance.py`（`pending_external_supply`）、`build_steam_candidate.py --audit-inventory`（`staged_runtime_files=7325`，53 处 `.gdignore` 0 泄露）及 7 语词典 `6480/6480` 全绿通过。
- **剩余待办（`60 → 68/68`）**：生图额度待重置后补完最后 8 名单位（`yue_he` 乐和待机四向原稿已留存本机待补其余 4 态，另余 `shi_qian`、`ruan_brother`、`zhang_qing`、`guan_bomber`、`war_elephant`、`camel_rider`、`dragon_summon`）。详见 [WORKLOG.md](WORKLOG.md) 与 [ART_COMPLETION_20260926.md](ART_COMPLETION_20260926.md)。

## 2026-12-14 夜间优化第 6 批（全库 189/189 独立肖像与技能徽章 100% Mipmap）

开发分支 `codex/sync-20260905-stable` 已将剩余 18 枚主力英雄独立肖像（鲁智深/武松/晁盖/卢俊义/关胜/花荣/吴用/李逵等）与寨门 UI 图标全部开启 Mipmap 并重导，达成独立肖像/技能圆徽 **189/189（100%）** 抗锯齿覆盖，经真 Vulkan 720p 山河舆图目检与 Steam 清单审计通过。

## 2026-12-14 夜间优化第 5 批（战中悬浮说明卡古铜徽章/肖像接入）

开发分支 `codex/sync-20260905-stable` 已完成第 5 批 UI 质感精修（未合 `main`，Steam 线上仍为 Build `27375730`）：
- **战中悬浮说明卡图标化**：`show_skill_tip()` 在技能、英雄头像、命令卡、物品 4 类悬浮提示标题左侧展示 `34×34` Mipmap 古铜圆徽/肖像/建筑实图，并消除 FPS 标签重复重排与颜色解析；实机 Vulkan 720p 目检与 95/95 战斗回归通过。

## 2026-12-14 夜间优化第 4 批（全八幕 Vulkan 扫帧 / 1·2 幕巡逻预载 / 图鉴检索与高亮）

开发分支 `codex/sync-20260905-stable` 已追加第 4 批打磨（未合 `main`，Steam 线上仍为 Build `27375730`）：
- **全八幕真 Vulkan 1.4 扫帧**：8 幕均值 `4.36–6.27 ms`（`160–229 FPS`）、`P99` 全部 `<= 15.99 ms`，并补齐第 1 幕护送队与第 2 幕杨志押送队加载期预载。
- **英雄图鉴快捷检索与当前项高亮**：174 条目支持按 8 语名称/绰号/key 实时过滤与古铜金框定位，ESC 优先清空检索再退主菜单。

## 2026-12-14 夜间优化第 3 批（战前简报古铜徽章 64/64 八语 / 小地图英雄菱标 / 1·3 幕预载）

开发分支 `codex/sync-20260905-stable` 已追加第 3 批 UI 质感与战场可读性优化（未合 `main`，Steam 线上仍为 Build `27375730`）：
- **战前简报技能圆徽 + 悬浮详情**：全部 8 幕战前简报接入 32/32 古铜圆徽与悬浮技能数值；8 幕 × 8 语（`64/64`）实测 720p 单屏 0 溢出。
- **小地图英雄高亮 + 热点常量优化 + 1/3 幕预载**：小地图以暗边金/红菱形置顶标出敌我英雄并消除绘制期颜色字符串解析；第 1/3 幕接入加载期四向动作后台预载。

## 2026-12-14 夜间优化第 2 批（46 项技能文本勘误 / HUD 减负 99.8% / 驻守卡顿降 4.8×）

开发分支 `codex/sync-20260905-stable` 在等待图像配额重置期间已完成第 2 批高体感工程优化（未合 `main`，Steam 线上仍为 Build `27375730`）：
- **46 项技能说明勘误**：彻底消除 `Defs.ability_desc()` 的 38 项 `{v} → 0` 与 8 项秒数/移速错配（8 语零新增词条，6480/6480 全齐），同步清理图鉴被动技冗余空行。
- **HUD 脏态重绘 & 经典驻守接战去卡顿**：HUD 核心控件静态重绘由 6 秒 `1,604 → 3` 次（-99.8%，受击/冷却瞬时响应）；经典驻守后台预载打通四向 `.png` 与 `death` 帧，106 单位接战最长单帧由 `155–164 ms` 降至 `33.89 ms`（均值 `6.25 ms`、`P99 = 15.79 ms`，退战 0 泄漏）。

## 2026-12-14 夜间优化第 1 批 & 四向动作推进中（`37/68`）

开发分支 `codex/sync-20260905-stable` 已追加两轮实测入库（未合 `main`，Steam 线上仍为 Build `27375730`）：
- **四向动作阶段 1（`d78100ff`，`34 → 37` 完整 5 态四向）**：李逵、蒋门神、鲁智深补齐完整 5 态真实四向（含图鉴四向解锁），董超补齐四向攻击；图像配额重置（约 03:35）后将继续完成剩余 31 名高频单位至 `68/68`。
- **Build 27375730 旧档白名单 & HUD 精修**：补录 Build `27375730` 存档源至 `run_campaign_save_version.gd` 并升级 `verify_save_origin_registry.py` 扫描目录；为 124 枚 `skills_v2` 徽章与 11 枚新肖像启用 Mipmap 抗锯齿，升级 HUD 被动条、忠/义角标、热键帽与多充能圆点排布（零遮挡），并修复 `gao_capture_test.gd`（19/19）与 `campaign_controls_regression_qa.gd`（36/36）及 `combat_controls_regression_qa.gd`（95/95）三套回归全绿。

## 2026-12-14 开发分支美术补全（头像 100% / 32 格战斗特效 / 156 项技能古铜圆徽）

开发分支 `codex/sync-20260905-stable` 已完成一轮高体感美术资产补全（仅源码与资产入库，未合 `main`，Steam 线上正式版仍保持 Build `27375730`）：
- **战斗单位头像 100%（`164/164`）**：补齐 `assets/characters/unit_portraits_20261214/` 下全部 11 枚原缺失战斗单位半身像（`liang_gong`、`liang_ma`、`lou_luo`、`jun_han`、`guan_musket`、`guan_bomber`、`camel_rider`、`war_elephant`、`siege_cata`、`siege_ram`、`dragon_summon`，`512×512` RGB）。
- **战斗 VFX 图集重绘（`32/32`）**：`assets/fx_ability_projectiles.png` 与 `assets/fx_ability_impacts.png` 全面升级为 `1024×1024` RGBA 4×4 宋代工笔水墨图集（`256×256`/格，零白边）。
- **技能图标覆盖扩容近 4 倍（`40 → 156`）**：新增 100 枚统一古铜云纹圆徽 `256×256` RGBA 技能图标（`assets/ui/skills_v2/*_v2.png`）及 16 项经典单技能别名，实现全部 8 幕战役可操控英雄（含第三幕武松孟州徒手 4 招、晁盖替天聚义、石秀白杨指路）及核心名将/官军主将 100% 实图覆盖。
- 已通过 Godot 4.6.3 正式 `--import`、运行时全量资产校验（0 损坏）、`combat_controls_regression_qa`（95/95）、Steam 打包清单审计（0 泄露）及 5 张真实 Vulkan 1.4 `1280×720` 实机截图目检。详见 [ART_COMPLETION_20260926.md](ART_COMPLETION_20260926.md) 与 [WORKLOG.md](WORKLOG.md)。

## 2026-12-14 Windows 八幕战役

Steam Windows 正式分支已更新至 [Build 27375730](STEAM_UPDATE_20261214.md)。江州起每场可部署一项支援，前三幕战果留到后幕使用。终幕可以收兵或亲押高俅。据守新增八波试炼《双滩告急》。全新下载与本机库内七份文件均已核验。[四语公告](https://store.steampowered.com/news/app/5088120/view/737064457493022334)已公开。

[Windows 实测](WINDOWS_PLAY_60_20261214.md)的 720p 与 1080p 开局样本各 9/9 通过，转场和结算仍有等待。独占性能验收与真人试玩单列。另见[早期八语与 32 组回归](WINDOWS_CAMPAIGN_ACCEPTANCE_20261214.md)。

## 2026-12-12 补充界面边界检查

[展开目标栏补测](../qa/battle_entry_timing_20261116/windows_expanded_hint_20261212.json)已完成简中 78 项和 4 张实机截图：目标栏展开/收起时，两类提示无重叠、关闭及偏好保存正常。同一候选包未改动；其余 7 语因引擎占用尚待执行，不能标为八语补测通过。下方原 32 组验收结论保持其原范围，人工冷跑继续暂缓。

## 2026-12-12 当前候选：机器验收收齐，亲手试玩暂缓

[提示布局与本包八语验收](../qa/battle_entry_timing_20261116/windows_hint_layout_20261212.json)：首次显示任务旗或双兵营提示时，旧布局可能撑高遮挡战场，英文关闭按钮甚至落到屏幕外。现按最终文本宽度先计算高度；8 语首显采样均为 38–56 像素，关闭、恢复提示、暂停隐藏正常，提示刷新未改变战斗 RNG、云设置或战役记录。

当前候选为 .godot/steam_candidates/20261212_211556_bb3611c9/windows，PCK f5b1e82da649f30c9b0d7222dd8641145bd5e33ae575af5e404ee715c2bbd5b8。标准原生集成 225 项、包内 1756 项、身份 10+10 项、三份 DLL 实载通过；1280×720 真 Vulkan 8 语共 32 组通过，覆盖八幕×三档难度的 192 个简报布局、提示操作、试炼开场侦报及跨幕衔接。136 张截图中直接审阅 64 张代表画面，日志 0 报错/警告，七门外语 6311/6311。

[本包旧档、状态与重开验收](../qa/battle_entry_timing_20261116/windows_frozen_state_20261212.json)现已补齐同包三版旧档 44 阶段/680 项、八幕 335 字段及状态组件 221+121+23 项、默认/非默认设置试炼重开各 190 项；8 语 16 张结算图直审通过，另一设置的 16 张逐像素一致。15 组原测试档及 261 个真实玩家文件前后哈希一致。

[本包性能验收与保留观察项](../qa/battle_entry_timing_20261116/windows_frozen_performance_20261212.json)已完成同包 606 秒六入口长测、98 次切换，分钟段 P95 最高 10.07 ms、P99 最高 20.909 ms，10 项资源/内存回收检查通过，日志 0 报错/警告。五幕冷出征单样本首帧 370–494 ms；三轮压力和三轮诊断采样均保持 193–208 个战斗单位，平均帧时 8.3–13.1 ms。压力场景最慢一轮 P95/P99 为 24.093/34.271 ms；长测第八幕有一次 346.497 ms 加载长帧、首帧 686.085 ms，均保留为观察项，不宣称全程无停顿。

**当前待办**：开发者 5 分钟亲手冷跑。用户已回复“暂时没空试玩”，标记暂缓，不重复催促，也不能用脚本替代；一键隔离试玩入口已准备并完成不启动游戏的预检，见性能收据。完整 A2 尚未放行，D3-R 保持进行中，未合 main、未上传 Steam；B 层扩张继续冻结。

以下条目按完成时间保留历史过程；涉及“当前”“下一步”的表述，以本节和 NIGHTLY_QUEUE 的 D3-R 为准。

## 2026-12-12 试炼重开已核验

当前开发包的试炼失败重开、胜利返回主菜单与再次进入均正常。默认和非默认据守偏好各 186 项通过；8 语结算页 16 张截图均可完整显示操作按钮。[Windows 试炼重开核验](../qa/battle_entry_timing_20261116/windows_trial_replay_20261212.json)。本轮无运行时代码变化，测试主动触发胜败，只确认操作与配置保留，不计作自然通关或发版放行。

## 2026-12-12 Windows 侦报与点击定位

《双滩告急》新增可点击的侦报。悬停查看各路兵种和人数，点击地名定位，再右键调动原先选中的部队。金色标记只指出来路，迷雾保持原样。经典 30 波也使用这套定位提示，修复了第 12 波战术建议初次展开时遮住战场的问题。

8 语专项覆盖试炼全 8 波和经典 5 个关键波，另验证经典 30 波兵组表及 Build 27290244 第 12 波测试旧档。[Windows 侦报验收](../qa/battle_entry_timing_20261116/windows_trial_scouting_20261212.json)。仅更新开发分支，完整发版验收仍待下次冻结。

## 2026-12-12 冻结后修正｜《双滩告急》开场提示

开发分支已修正首波时间和来路。开场显示 **60 秒、鸭嘴滩**，实测首波 10 人到达后，顶栏预告 **52 秒、金沙滩**。经典 30 波仍有 120 秒备战。第三幕连续 8 次立即出征均能下令并看到武松移动。[Windows 专项复测](../qa/battle_entry_timing_20261116/windows_twin_shoals_opening_20261212.json)

**版本边界**　下方 D3-A / D3-B 记录对应 `d50fe4fb`。本次改动后的包只完成 A1 专项复测。`main` 与 Steam 正式版未变。

## 2026-12-12 D3-B：独占 600 秒六入口 Vulkan 长测全绿（D0 → D4 12/12 队列清零）

在宿主机独占窗口（0 并发引擎进程、空闲内存 `9.73 GB`）对 `D3-A` 冻结候选（`d50fe4fb`）完成 **600 秒六入口 Vulkan Forward+ 长测**（`passed: true` / `acceptance_eligible: true`，`604.78s`、`98` 次切换、0 报错、0 警告、0 孤儿节点，`max_minute_p95=6.91ms`、`max_minute_p99=9.25ms`，全项内存回收通过无泄漏），并建立 5 幕冷出征基线（第 3/4/6/7/8 幕首帧 `367–542ms`、贴图显存 `345–386 MiB`）与经典 30 波 218 单位（151 敌）密集交战压力基线（均值 `9.65–12.41ms`、热态 P95 `18.14–18.58ms`）。`D0 → D4` 全部 12 项均已在 `codex/sync-20260905-stable` 闭环推送（未合 `main`、未发 Steam；音频工程全绿，正式商业音频素材维持 `pending_external_supply`；待开发者 5 分钟冷跑与外部反馈决定后续发布/B 层扩张）。[Vulkan 长测与基线收据](../qa/battle_entry_timing_20261116/windows_vulkan_soak_d3b_20261212.json)

## 2026-12-12 D3-A：Windows Steam Split 冻结候选全量验收通过（44/44 跨版本闭环 + 27/27 包内 8 语）

已从干净提交 `d50fe4fb` 冻结 `Windows Steam Split` 候选包（`LiangshanHeroes.pck` `1,384,871,140` B，53 处 `.gdignore` 0 泄露，包内探针 `1,756/1,756` + 3 DLL `exe_smoke` + 源码/打包内容身份 `10/10` 全绿）。孤立桌面真 Vulkan `1280×720` 跨版本读档/推进/再保存/独立重启闭环 **44/44（499 项检查 0 报错）** 全绿（覆盖 Build `27310426` 全 8 幕 + 经典 30 波波间与实交战、`27290244` 3 组、`27252273` 方案 A 拦截与经典 30 波续玩），包内 8 语 `D1-A` / `D1-B` / `D4-A` 矩阵 **27/27 PASS** 且实机截图直审通过（仅验收未上传 Steam；正式商业音频素材维持 `pending_external_supply`）。[候选验收收据](../qa/battle_entry_timing_20261116/windows_candidate_acceptance_d3a_20261212.json)

## 2026-12-11 D4-A：《梁山试炼·双滩告急》8 波固定挑战止损样板验收完成

已上线首张 10–12 分钟 8 波固定试炼《梁山试炼·双滩告急》（`scripts/trial_challenges.gd` + 驻守选单鎏金入口 `TwinShoalsTrialBtn`），复用梁山三路与顶栏下波路线预告，保持 `custom` 分类（不写经典 30 波槽、不触发官方成就）且完全免疫 60 波扩矿与自定义倍率串扰；7/7 外语 `6309/6309`（100.0%），真 Vulkan `1280×720` 33/33 PASS（0 报错，16 张 8 语选单与三路顶栏截图直审全绿）。遵循 B 层门禁，不自动扩展第 2 张试炼。

## 2026-12-11 D2-C：双情绪 BGM 工程升级完成（D2 阶段 3/3 音频工程能力全通过）

`scripts/music.gd` 已支持 `calm`/`battle` 外部 OGG 成品优先加载、严格防合成迟到串播、淡出暂停解码与独立播放列表 RNG；真实 Godot OGG 导入及双/单/空池回归 11/11 PASS，`Settings.cloud_text()` 零漂移，`--verbose` 退出 0 泄露。**双状态记账**：音频工程能力（D2-A/B/C）全部通过；正式商业素材交付保持 `pending_external_supply`（运行时安全合成兜底）。

## 2026-12-11 D2-B：六类高频音效 8+2 优先级通道与确定性隔离验收完成

`scripts/battle_audio_presenter.gd` 与 `scripts/sfx.gd` 已升级 8+2 优先级声道（单 `Master` 总线）、外部 WAV/OGG 变体加载与缺失合成回退、独立音频 RNG；真实 Godot 导入与抗抢占 9/9 PASS、四组全战斗 `GameplayRNG` 零差异、`--verbose` 退出 0 泄露（SFX 工程能力通过，商业素材保持 `pending_external_supply`）。

## 2026-12-11 D2-A：音频授权台账与候选打包白名单/缺失拦截完成

已建立 `docs/AUDIO_PROVENANCE.md`、`assets/audio/manifest.json`、`tools/verify_audio_provenance.py` 及 `build_steam_candidate.py` 音频准入门禁（45 MiB 上限），`tools/test_audio_provenance.py` 3/3 PASS（含真实 Godot 4.6.3 WAV/OGG 导入与加载闭环）。当前双状态记账：音频门禁工程能力已就绪，正式商业音频素材交付状态保持 `pending_external_supply`。

## 2026-12-11 D1-B：战内情境操作提示上线并完成 8 语真 Vulkan 截图直审

已上线纯表现层 `scripts/battle_hint_policy.gd`（战役任务旗面右键与双兵营双击/Shift 批量 2 类情境提示，独立 `user://battle_hints.cfg` 持久化，支持设置页恢复，0 存档/云同步字段改动），7/7 外语 `6296/6296`（100.0%），真 Vulkan `1280×720` 36/36 PASS 且 8 语截图直审 0 遮挡。D1 阶段 2/2 全部完成。

## 2026-12-11 D1-A：跨幕战前简报衔接与 8 语简报视觉修缮完成

战役胜利「下一关」已接入目标幕完整 `CampaignBriefing`（Enter 直出含防穿透、Esc 返舆图聚焦目标幕、重试不弹窗），并同步修复宽语种底部难度栏半截裁切与第 3 幕技能 ID 裸露。真 Vulkan `1280×720` 37/37 PASS（8 语全一屏无滚动）、`campaign_controls_regression_qa` 35/35 PASS、7/7 外语 100.0%。

## 2026-12-11 D0-D：Steam 候选构建 `.gdignore` 过滤与工具链收口完成

`tools/build_steam_candidate.py` 已统一动态 `.gdignore` 过滤（53 目录 0 泄露）、选择性 `.godot/imported` 缓存预置、sparse-checkout 兼容的 `build_identity`/`probe_runner` 受控加载及 `>10 MiB` 分类体积账单；`tools/test_build_steam_candidate.py` 6/6 PASS，`--audit-inventory` 通过。D0 阶段 4/4 全部清零。

## 2026-12-11 D0-C：自定义据守与工坊金矿串扰修复完成

`skirmish.gd` / `custom_defense.gd` 已通过无状态虚方法 `_uses_extended_gold()` 隔离扩矿逻辑，8 格隔离矩阵与 4 项反向检查 14/14 PASS（0 报错）。

## 2026-12-11 D0-B：campaign_controls_regression_qa 连续 10/10 稳定通过

`tools/campaign_controls_regression_qa.gd` 已补齐 `ContinueFlow` 启动就绪等待及身份失败/超时负例检测，Windows 源码直跑连续 10/10 轮 `35/35 PASS`、0 报错。

## 2026-12-11 D0-A：Build 27310426 双处存档来源登记完成

`scripts/run_campaign_save_version.gd` 已双处登记 Build `27310426`（战役与经典 30 波），新增 `tools/verify_save_origin_registry.py` 自动校验通过，Godot 无头 `SaveVersion.resolve()` 18/18 PASS（0 报错）。

## 2026-12-11 Windows Steam 正式版（Build 27310426）

Steam Windows 正式分支 `default` 已更新到 Build `27310426`（生产源码 `75ad8ab3`，回滚基线 Build `27290244`），Windows 仓库 `5088121`，清单 `2202650356560569256`（增量预计下载 `90.5 MB`）。包内探针 `1,750/1,750`、3 枚原生 DLL 实载短测、独立 Vulkan 全 8 幕开局与经典 30 波实操及 Build `27290244` 跨版本读档/再保存/独立重启闭环 `18/18`（`253/253` 检查，0 报错）均已通过。从 Steam 全新下载后逐项核对 7 个文件 SHA-256 一致，下载版隔离启动 900 帧退出码为 0。简中、繁中、英语、日语补丁说明已公开并逐语回读确认；本机 Steam 客户端下载更新与真人完整通关仍另计。 [Steam 补丁说明](https://store.steampowered.com/news/app/5088120/view/737064457493021364) [正式版收据](../qa/battle_entry_timing_20261116/windows_steam_release_27310426.json)

## 2026-12-11 第三幕立即出征复测（已暂停）

第三幕立即出征的 4 次隔离试玩中，武松均执行了第一条移动指令。从点击出征到发出该指令分别为 1081、622、572、623 毫秒。首次样本超过 800 毫秒，原因待查。性能排查已暂停。 [查看四次实测](../qa/battle_entry_timing_20261116/windows_kuaihuolin_immediate_sortie_20261211.json)

## 2026-12-11 Windows 快活林自选酒势

第三幕《醉打蒋门神》的任务栏现在会显示下一家酒望的效果。左键酒望行定位，右键即可派武松到指定酒望。已在 Windows 导出包验证先喝第二家的缓酒，再转烈酒、醒神酒并走完四家。正式版 Build 27290244 的路途档和决斗档均已在候选包续玩。 [Windows 试玩及旧档记录](../qa/battle_entry_timing_20261116/windows_kuaihuolin_wine_choice_20261211.json)

## 2026-12-11 Windows 快活林战前简报

第三幕阅读简报约 1.2 秒的八组对照中，出征到首次有效移动指令的中位数从 606 降至 542 毫秒，加载最长帧间隔从 251 降至 209 毫秒。阅读期间最长帧间隔中位数由 37 变为 40 毫秒。立即出征的四组对照均能操作，两包在点击时提前校验的快活林贴图数均为零。 [Windows 验收与计时](../qa/battle_entry_timing_20261116/windows_kuaihuolin_briefing_preview_20261211.json)

## 2026-12-11 Windows 快活林出征载入

第三幕六组 Windows 对照中，加载画面最长帧间隔的中位数由 393 降至 244 毫秒。首次看到加载提示到战场首帧由 583 降至 516 毫秒。两包的地形、装饰、六处摊位招牌和八个开场单位逐项一致；Build 27290244 的破招中途档恢复了原有破绽时间和技能冷却。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_kuaihuolin_sortie_20261211.json)

## 2026-12-11 Windows 战役出征反馈与首条指令

点击出征到加载提示首次绘制的中位数，第三幕由 125.2 降至 50.2 毫秒，第五幕由 125.2 降至 43.8 毫秒。从出征到首条成功移动指令，第三幕由 603.3 变为 642.9 毫秒，第五幕由 515.3 变为 527.9 毫秒。困难难度经取消、重进及重新启动后保留。 [Windows 分幕计时与验收](../qa/battle_entry_timing_20261116/windows_story_sortie_feedback_20261211.json)

## 2026-12-11 Windows 启动校验与退出

隔离 Windows 导出包中，两轮并行测试均能通过新增硬链接复现启动校验失败；提前准备全部测试文件后，四个候选实例均进入菜单。永久错误可按回车退出，可恢复错误修复后可按回车重试。第五幕《三打祝家庄》存档写入与恢复期间，关闭请求受到保护。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_startup_identity_wait_20261211.json)

## 2026-12-11 Windows 驻守战模式入口

八种语言的驻守战入口均通过长文本宽度和可见范围检查。回车可进入经典 30 波，自定义 47 波、间隔 19 秒的配置可直接开战。900×720 逻辑视口测试中，两列自动换行，调整窗口后保留输入与焦点。 [验收记录](../qa/battle_entry_timing_20261116/windows_defense_picker_layout_20261211.json) [界面截图](../qa/battle_entry_timing_20261116/windows_defense_picker_1280x720_20261211.png)

## 2026-12-11 Windows 八幕舆图首次打开

Windows 候选在 1280×720 和 1920×1080 的舆图截屏逐像素相同。八幕选关、卡片和聚义录 52 项，出征取消重试 10 项，Steam Build 27290244 的第五幕《三打祝家庄》旧档续玩 11 项通过。PCK 增加 17.34 MiB。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_campaign_map_portraits_20261211.json)

## 2026-12-11 Windows 小地图首帧与战役入口计时

八组 Windows 对照中，从主菜单点击“开始战役”到看到战场的中位数由 879.5 变为 887.9 毫秒。逐格核对小地图颜色、指挥栏位置及战场初始状态均一致。Build 27290244 的第五幕《三打祝家庄》旧档在首次启动检查超时后，两次独立重试均通过续玩和工人排队指令检查。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_minimap_entry_palette_20261211.json)

## 2026-12-11 Windows《三打祝家庄》出征长帧

《三打祝家庄》加载期间最长帧间隔的中位数由 165.7 降至 135.2 毫秒。加载提示创建到战场第一帧用时中位数为 288.5 和 288.0 毫秒。Esc 取消后再次出征、Build 27290244 战役存档续玩均通过。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_zhujiazhuang_sortie_20261211.json)

## 2026-12-11 Windows 工人交货后执行追加命令

已用 Steam Build 27290244 在《三打祝家庄》保存工人背木回营并排队移动的中途档。Windows 候选从主菜单续玩，木材从 235 增至 240，工人随后走到旧档指定位置并停下，原槽哈希一致。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_worker_gather_queue_20261211.json)

## 2026-12-11 Windows 战役选关与聚义录翻页

Windows 候选的八幕选关与聚义录检查 52 项、主菜单键盘检查 34 项、正式 Build 27290244 的经典 30 波旧档续玩检查 8 项均通过。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_campaign_chapter_navigation_20261211.json)

## 2026-12-11 Windows 闲置工人批量派工

经典 30 波中，三名闲置工人已验一次选中并派去采集，其他人的采集、施工和维修目标均保留。已复验八种显示语言及正式版旧档续玩。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_idle_worker_selection_20261211.json)

## 2026-12-11 Windows 小地图集结旗与新工人去向

经典 30 波已复验多兵营小地图集结、资源标记边缘拾取、空地集结、迷雾与旧档续玩。选中多座建筑指向同一点时只显示一面小旗。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_minimap_rally_20261211.json)

## 2026-12-11 Windows 双击兵营与编队补兵

已复验 Windows 地图上双击同类建筑、批量训练、编队和双按队号定位。正式版 Build 27290244 的经典 30 波旧档可续玩，重新选中两座兵营后追加生产，原有训练队列顺序正确。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_barracks_double_click_20261211.json)

## 2026-12-11 Windows 主菜单键盘操作与一键续玩

Windows 主菜单的六个入口已支持键盘。候选包已验新玩家进战役、驻守与 1v1 选项、图鉴、更多菜单逐级返回、正式版旧档回车续玩和损坏档的恢复入口。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_main_menu_keyboard_20261211.json)

## 2026-12-11 Windows 自定义列表逐级返回

自定义配置和关卡列表已通过 Windows 包内键鼠验收。选择第二个文件后取消加载，两条路径都能按回车重试并进入选中的战斗。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_custom_picker_return_20261211.json)

## 2026-12-11 Windows《大闹野猪林》进场长帧

同机 Windows Vulkan 新旧包各跑三次，加载期间最长帧间隔中位数 217.7 → 131.4 毫秒，从加载提示创建到战场首帧的时间中位数 257.1 → 218.4 毫秒。候选包已验出征取消和重试、战役续玩及《智取生辰纲》入口。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_yezhulin_entry_split_20261211.json)

## 2026-12-11 Windows 多兵营训练与分派

Windows 经典 30 波多兵营训练已实测。修正了当前兵营研究时绿色训练按钮却无法下单的问题，并验证两兵营批量下单、出兵和正式版旧档续玩。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_group_training_20261211.json)

## 2026-12-11 Windows 取消施工与防误拆

Windows 候选已复验施工防误拆、显式退款和排队工地撤单。正式版在建民居可继续并弹出新的工地命令卡。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_explicit_construction_cancel_20261211.json)

## 2026-12-11 Windows 快活林反击提示与命中范围

Windows 候选《醉打蒋门神》根据当前可用招式显示反击提示和命中距离，已复验常规反击及演义连招。正式版破绽档可接着当前倒计时并用直拳反击。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_kuaihuolin_counter_readiness_20261211.json)

## 2026-12-11 Windows 野猪林警戒、拦棍和撤离范围

Windows 候选已对齐《大闹野猪林》的三种战场范围，顶栏可见当前救援时限和西林口人数。正式版林冲绑树档已实测续玩。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_yezhulin_tactical_ranges_20261211.json)

## 2026-12-11 Windows 高太尉火船目标预览与点火

Windows 候选的高太尉火船已显示直接命中目标，并在点火时核对视野和接应船。选择普通官船、优先连船、延迟蔓延和正式版备火档续玩均已实测。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_gao_fireboat_targets_20261211.json)

## 2026-12-11 Windows 连环马钩镰布阵预览

Windows 候选支持钩镰布阵站位预览和下令时的路径验证。普通布阵、部分可达、全线不可达和正式版行军档续玩均已实测。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_lianhuanma_hook_line_preview_20261211.json)

## 2026-12-11 Windows 祝家庄佯攻与偏门时机

Windows 候选已对齐祝家庄的佯攻进度、偏门剩余时间与实际回防。实测能在窗口内快速开门，过期后可让孙立继续原指令。正式版佯攻中途档已通过复验。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_zhujiazhuang_feint_timing_20261211.json)

## 2026-12-11 Windows 江州撤离跟随和原地待命

江州 Windows 候选已改善救人后的撤离操作。获救者会优先随队前往码头或白龙庙，原地待命、改令移动和码头自动登船已实测。正式版江州中途档续玩通过。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_jiangzhou_retreat_escort_20261211.json)

## 2026-12-11 Windows 战役旗标数字和定位提示

Windows 候选可直接右键任务旗号。定位时会在战场上高亮对应的旗标，并显示同号提示。实测江州的正式版旧档从暂停保存、主菜单续玩到原解缚完成。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_campaign_flag_badges_20261211.json)

## 2026-12-11 Windows 战役旗圈办理进度

Windows 候选已加入战役旗圈办理进度。江州实测两处解缚可独立推进，玩家可在收起任务栏时看进度和撤人结果。交互与渲染 19 项通过，任务存档组件两进程合计 144 项通过。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_campaign_flag_progress_20261211.json)

## 2026-12-11 Windows 战役旗标右键下令

Windows 候选支持选人后右键点任务旗面。《江州劫法场》实测晁盖能前往戴宗旗标并完成解缚。旗旁攻击、Shift 排队和正式版经典驻守旧档续玩已通过复验。Steam 公开分支当前为 Build 27290244。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_campaign_pennant_orders_20261211.json)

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


## 2026-12-10 战役重塑全队列 C0–C5 收官全绿（待用户验收与发版授权）

战役重塑主线 **C0 → C5 全部 12 项条目已 100% 绿灯收官**（全部改动位于 `codex/sync-20260905-stable`，未动 `main`、未上传 Steam）：
- **玩法与外层全量落地**：完成基础底座 P0 修复 + 三档战役难度/幂等任务栏/战败降难重试/方案 A 旧槽升级（`C1-A/B`）、极简一屏战前简报与全部 8 幕战役重塑（`C2` + `C3-2`–`C3-8`，第 2–8 幕融入 ChatGPT Batch 1/2 协同评审）、北宋水墨八幕路线舆图 + 只读展示型「梁山聚义录」+ 升级版章末战报（`C4`）。
- **C5 最终技术发版门槛全绿**：8 语词典 7/7 **6,250/6,250（100.0%，`missing=0 extra=0 ph_mismatch=0 esc_nl=0`）**；`combat_controls` 95/95、`campaign_controls` 32/32；`1280×720` 真 Vulkan 8×8 全矩阵（64 屏简报 + 8 语舆图/聚义录）+ 全 8 幕 Build `27252273` 退役槽方案 A 拦截（29/29 演义印完好）+ `classic30` 跨版本双进程续玩 **62/62 PASS（0 报错）**；冻结 `Windows Steam Split` 导出（`content_version` `source-v1:996942b9...`、`SPLIT_ID` `eaeb0fab...`）+ `steam_package_probe.gd` **1,748/1,748 PASS**（175 脚本）+ 3 DLL `exe_smoke` + `1280×720` Vulkan 离线冒烟全 `0` 报错；独占 **600 秒六入口 Vulkan Forward+ 长测**实跑 `611.675` 秒、35 次进出、**281/281 PASS**、P95/P99 **`14.279 / 14.649 ms`**、退出码 `0`、0 警告、0 孤儿节点（`D:\CodexTemp\shuihu_c5_soak_20261210\out\campaign_mode_soak.json`）。现等待用户试玩验味并下达是否合并 `main` / 上传 Steam 的明确指令。

## 2026-12-10 战役重塑阶段 4 外层舆图、聚义录与结算页完成全绿（C4，进入 C5 全版本验收与 600 秒长测）

已完成战役重塑队列 **C4**（未动 `main`、未上传 Steam）：新增 [campaign_chronicle.gd](file:///d:/AI项目/水浒/开发工程/scripts/campaign_chronicle.gd)（只读派生自 `Campaign.records` 的纯展示型「梁山聚义录」，0 新增存档字段、0 数值被动）与 [campaign_map_view.gd](file:///d:/AI项目/水浒/开发工程/scripts/campaign_map_view.gd)（北宋水墨八幕路线舆图 + 固定头像徽章节点 + 宽幅底部章回卷宗栏），更新 [menu.gd](file:///d:/AI项目/水浒/开发工程/scripts/menu.gd) 与 [hud.gd](file:///d:/AI项目/水浒/开发工程/scripts/hud.gd)（0 新增 `HUD` 字段，落地 8 幕独立胜利章回主标题、跨幕叙事衔接及战后直达舆图）。7 门外语 **6,250/6,250（100.0%）**；`campaign_controls` **32/32 PASS**；`1280×720` 真 Vulkan 8 语舆图/聚义录/升级结算页几何审计 **20/20 PASS（0 警告、0 报错）**。下一步立即执行最终阶段 **C5（全 8 幕 × 8 语全检、Build `27252273` `classic30` 与八幕方案 A 复验、冻结拆包导出探针及独占 600 秒 Vulkan 长测）**。

## 2026-12-10 战役重塑终幕第 8 幕《三败高太尉》全绿（C3-8，全部 8 幕重塑完成，进入 C4 外层舆图与聚义录）

已完成战役重塑队列 **C3-8**（结合 ChatGPT Batch 2 评审定稿，未动 `main`、未上传 Steam，全部 8 幕战役重塑收官）：重塑 [level5_gao_rts.gd](file:///d:/AI项目/水浒/开发工程/scripts/levels/level5_gao_rts.gd)（保留原生梁山实景，`GAO_ID = "campaign_level5_v3"`，`campaign_level5_v2` 入 `RETIRED_CAMPAIGN_PROFILES` 与 `HISTORICAL`），实装 `55s/145s/250s` 波次 + 清波提前 10s、官军战船 240 射程、我方 `hero_cap=6`、5 名十节度使名将、毁东岸船坞减半第三批护航舰队（`6→3`）、海鳅座船 `+15%` 督战鼓光环、火船一键点燃 + 1.0s 延迟非叠层连锁焚舰 7s、座船 `<=25%` 血搁浅与贴近自动封港→3.5s 自动凿船→自动上岸→64 速押堂终幕大捷。7 门外语 **6,195/6,195（100.0%）**；4 路径与策略对照 **22/22 PASS**、`campaign_controls` **32/32 PASS**、`1280×720` 真 Vulkan `v3` 两进程存读档与 4/4 印落盘 **8/8 + 10/10 PASS**、Build `27252273` `v2` 方案 A 拦截与一键重开 **6/6 + 8/8 PASS**、8 语 UI 巡检 **13/13 PASS**（全部 0 报错）。下一步立即推进 **C4（章回路线舆图、展示型梁山聚义录与结算页升级）**。

## 2026-12-10 战役重塑第 7 幕《智取大名府》完成全绿（C3-7，推进 C3-8《三败高太尉》）

已完成战役重塑队列 **C3-7**（结合 ChatGPT Batch 2 评审定稿，未动 `main`、未上传 Steam）：重塑 [level8_daming_rts.gd](file:///d:/AI项目/水浒/开发工程/scripts/levels/level8_daming_rts.gd)（`DAMING_ID = "campaign_level8_v2"`，`campaign_level8_v1` 入 `RETIRED_CAMPAIGN_PROFILES`），实装城外默认稳守 + 西外营 `45s/100s` 两波有限袭扰、城内 3 组 6 名元宵灯巡（`96px` 盘查 + `1.6s` 疑心宽限 + 蔡福家 `3s` 重整乔装）、翠云楼举火永久瘫痪南门设防 + 城内箭楼熄火 `60s` + 巡防调离 `30s`、解枷即 9 秒提前预警大刀闻达主街截杀及卢俊义石秀自动跟随冲出南门即胜。7 门外语 **6,092/6,092（100.0%）**；4 路径与举火永久破防对照 **25/25 PASS**、`campaign_controls` **32/32 PASS**、`1280×720` 真 Vulkan `v2` 两进程存读档与 3/3 印落盘 **8/8 + 10/10 PASS**、Build `27252273` `v1` 方案 A 拦截与一键重开 **6/6 + 8/8 PASS**、8 语 UI 巡检 **13/13 PASS**（全部 0 报错）。下一步立即推进 **C3-8（第 8 幕《三败高太尉》终幕重塑）**。

## 2026-12-10 战役重塑第 6 幕《大破连环马》完成全绿（C3-6，推进 C3-7《智取大名府》）

已完成战役重塑队列 **C3-6**（结合 ChatGPT Batch 2 评审定稿，未动 `main`、未上传 Steam）：重塑 [level4_lianhuanma_rts.gd](file:///d:/AI项目/水浒/开发工程/scripts/levels/level4_lianhuanma_rts.gd)（`LIAN_ID = "campaign_level4_v2"`，`campaign_level4_v1` 入 `RETIRED_CAMPAIGN_PROFILES`），实装连环马明确三态（70% 铁索减伤 → 一次性翻马眩晕与非递归连锁拽翻至多 2 邻骑 → 永久解链交由刀弓英雄收割）、`gou_lian` 回归 1 人口、可选 400 HP 教场木桩赠全军钩镰强化、40s 韩滔前锋试探 + `90s/155s` 含提前触发波次、拆辎重营即时缴获 `+140金/+80木`、砍除 110s 投石车绕南并补营前双箭楼 + 彭玘 + 呼延灼真决战。7 门外语 **5,971/5,971（100.0%）**；4 路径与混编 vs 硬冲对照 **22/22 PASS**、`campaign_controls` **32/32 PASS**、`1280×720` 真 Vulkan `v2` 两进程存读档与 4/4 印落盘 **8/8 + 10/10 PASS**、Build `27252273` `v1` 方案 A 拦截与一键重开 **6/6 + 8/8 PASS**、8 语 UI 巡检 **13/13 PASS**（全部 0 报错）。下一步立即推进 **C3-7（第 7 幕《智取大名府》重塑）**。

## 2026-12-10 战役重塑第 5 幕《三打祝家庄》完成全绿（C3-5，推进 C3-6《大破连环马》）

已完成战役重塑队列 **C3-5**（结合 ChatGPT Batch 2 评审定稿，未动 `main`、未上传 Steam）：重塑 [level3_zhujiazhuang_rts.gd](file:///d:/AI项目/水浒/开发工程/scripts/levels/level3_zhujiazhuang_rts.gd)（`ZHU_ID = "campaign_level3_v4"`，`campaign_level3_v3` 入 `RETIRED_CAMPAIGN_PROFILES`），实装真实正门佯攻守军调度（6 秒牵动栾廷玉与偏门主力南调，侧门守军 HP `1010→155`，创 25 秒空虚窗令孙立 2.5 秒速开偏门、零人造钥匙）、启用祝龙/祝彪/栾廷玉三名差异化原著大将、压紧 `train_clock 35s`/`raid_clock 65s` 与开局 6 兵先遣小队、破主庄且牢院近身自动救七人即直接凯旋。7 门外语 **5,884/5,884（100.0%）**；4 路径与佯攻调兵对照 **22/22 PASS**、`campaign_controls` **32/32 PASS**、`1280×720` 真 Vulkan `v4` 两进程存读档与 3/3 印落盘 **9/9 + 11/11 PASS**、Build `27252273` `v3` 方案 A 拦截与一键重开 **6/6 + 8/8 PASS**、8 语 UI 巡检 **13/13 PASS**（全部 0 报错）。下一步立即推进 **C3-6（第 6 幕《大破连环马》重塑）**。

## 2026-12-10 战役重塑第 4 幕《江州劫法场》完成全绿（C3-4，已完成 Batch 2 评审进入 C3-5《三打祝家庄》）

已完成战役重塑队列 **C3-4**（结合 ChatGPT 协同评审定稿，未动 `main`、未上传 Steam）：重塑 [level2_jiangzhou_rts.gd](file:///d:/AI项目/水浒/开发工程/scripts/levels/level2_jiangzhou_rts.gd)（`JIANG_ID = "campaign_level2_v3"`，`campaign_level2_v2` 入 `RETIRED_CAMPAIGN_PROFILES`），剥离魔幻召唤/分身/时停并全员 1 级朴实武技、修复西补给棚/南巷箭台/围观蜡像人墙、实装北门三波有限骑步追兵（西巷 2 倍压力迫使断后 vs 南巷破阻避锋）、宋戴移速 `64`+自动跟随+共享单码头自动登船与收齐自动凯旋。7 门外语 **5,776/5,776（100.0%）**；4 路径与双路线/技能策略对照 **33/33 PASS**（技能 `1013 HP/9 杀` vs 站撸 `823 HP/4 杀`）、`campaign_controls` **32/32 PASS**、`1280×720` 真 Vulkan `v3` 两进程存读档 **8/8 + 11/11 PASS**、Build `27252273` `v2` 方案 A 拦截与一键重开 **6/6 + 8/8 PASS**、8 语 UI 巡检 **13/13 PASS**（全部 0 报错）。同时已完成 ChatGPT Batch 2（第 5~8 幕 RTS）协同评审与后四幕存档契约审计，下一步立即推进 **C3-5（第 5 幕《三打祝家庄》重塑）**。

## 2026-12-10 战役重塑第 3 幕《醉打蒋门神》完成全绿（C3-3，推进 C3-4《江州劫法场》）

已完成战役重塑队列 **C3-3**（结合 ChatGPT 协同评审定稿，未动 `main`、未上传 Steam）：重塑 [level7_kuaihuolin_short.gd](file:///d:/AI项目/水浒/开发工程/scripts/levels/level7_kuaihuolin_short.gd)（`KUAI_ID = "campaign_level7_v2"`，`campaign_level7_v1` 入 `RETIRED_CAMPAIGN_PROFILES`），起步前移缩减空跑（`16.8s` 4 店挑衅 / `11.0s` 零喝直冲）、实装互斥三稳态酒势（零 `0.64` 随机抽风）、启用 `jiang_thug` 补齐「闹酒店」4 打手混战与施恩外围助威、落地玉环步安全滑步 + 稳住酒势真 `+20%` 攻 + 蒋门神 `4.0s` 节拍/半血二阶段连招与破招重创、击败即立誓直结。7 门外语 **5,676/5,676（100.0%）**；4 路径与策略对照 **20/20 PASS**（躲招反击胜余血 `366.5` vs 站撸 `0 HP` 败）、`campaign_controls` **32/32 PASS**、`1280×720` 真 Vulkan `v2` 两进程存读档 **9/9 + 11/11 PASS**、Build `27252273` `v1` 方案 A 拦截与一键重开 **6/6 + 8/8 PASS**、8 语 UI 巡检 **13/13 PASS**（全部 0 报错）。下一步立即推进 **C3-4（第 4 幕《江州劫法场》重塑）**。

## 2026-12-10 战役重塑第 2 幕《智取生辰纲》完成全绿（C3-2，推进 C3-3《醉打蒋门神》）

已完成战役重塑队列 **C3-2**（结合 ChatGPT 协同评审定稿，未动 `main`、未上传 Steam）：重塑 [level1_huangnigang_short.gd](file:///d:/AI项目/水浒/开发工程/scripts/levels/level1_huangnigang_short.gd)（`HG_ID = "campaign_level1_v3"`，`campaign_level1_v2` 入 `RETIRED_CAMPAIGN_PROFILES`），砍除 40s 开局死等（~8s 盘问 / 6s 白胜落担）、实装三级疑心（40 起疑 / 80 盘查 4.5s 补救窗 + 吴用话术消疑）、并行自动装车不可逆交付（7 车全收拢入西冈口圈）+ 38s 药效渐退杨志挣扎醒转追击，校准阮小五数值并恢复强夺线朴实近战主动技。7 门外语 **5,580/5,580（100.0%）**；4 路径与策略对照 **25/25 PASS**、`campaign_controls` **32/32 PASS**、`1280×720` 真 Vulkan `v3` 两进程存读档与 4/4 印落盘 **8/8 + 10/10 PASS**、Build `27252273` `v2` 方案 A 拦截与一键重开 **6/6 + 8/8 PASS**、8 语 UI 几何巡检 **13/13 PASS**（全部 0 报错）。下一步立即推进 **C3-3（第 3 幕《醉打蒋门神》重塑）**。

## 2026-12-10 战役重塑阶段 2 样板闭环完成（C2：极简战前简报 + 第 1 幕《大闹野猪林》重塑全绿）

已完成战役重塑队列 **C2**（未动 `main`、未上传 Steam），第 1 幕样板已就绪可供个人 5 分钟冷跑体验：
- **选关与一屏简报**：新增 [campaign_briefing.gd](file:///d:/AI项目/水浒/开发工程/scripts/campaign_briefing.gd)（主角/搭档/核心技能速览/目标/威胁/败因/演义印/三档难度/出征）及 [menu.gd](file:///d:/AI项目/水浒/开发工程/scripts/menu.gd)「推荐下一幕」快捷引导（保留 8 幕自由点选）。
- **第 1 幕《大闹野猪林》重塑**（[level6_yezhulin.gd](file:///d:/AI项目/水浒/开发工程/scripts/levels/level6_yezhulin.gd)，`YEZHU_ID = "campaign_level6_v2"`，`campaign_level6_v1` 已入 `RETIRED_CAMPAIGN_PROFILES`）：直进战斗 7.5–12s 触战、松林/芦丛真潜行 + 回头警戒圈、恢复鲁智深与林冲完整四技能、董超/薛霸逼降留命真抉择、中段林道伏兵 + 西口「正路斩陆谦 / 南林小道绕行」双路线突围直结；同步修复 `campaign_mission.gd` 元数据拦存与 `run_slot_store.gd` 方案 A 提前路由。
- **全套实机验收全绿**：7 门外语 **5,483/5,483（100.0%）**；4 路径防软锁与策略对照 **28/28 PASS**（双雄技能 vs 站撸留血 `860 vs 624`）；`campaign_controls_regression_qa` **32/32 PASS**；`1280×720` 真 Vulkan `campaign_level6_v2` 两进程存读档 **8/8 + 13/13 PASS（0 报错）**、Build `27252273` `campaign_level6_v1` 方案 A 拦截与一键重开 **8/8 + 10/10 PASS（0 报错）**、`classic30` 兼容全绿、8 语选关/简报/战斗 HUD 巡检 **66/66 PASS（0 报错）**。下一步可按个人试玩反馈微调或按队列顺序推进 **C3-2（第 2 幕《智取生辰纲》重塑）**。

## 2026-12-10 战役重塑阶段 1 全部完成（C1-A + C1-B，进入阶段 2 第 1 幕样板重塑）

已完成战役重塑队列 **C1-A** 与 **C1-B**（未动 `main`、未上传 Steam）：修复单技能英雄 6 级锁技（解放晁盖 1 级学技）、根除经济关农民跨迷雾/敌区自动采金送死（大名府 6/6 与高太尉 4/4 安全采矿）、清理无意义 Windows 玩法门控；落地战役三档难度（`easy`/`normal`/`hard`，持久化于 `campaign.cfg` `[pref]` 且 0 污染据守战）、`CampaignMission` 0 新增字段幂等 `recheck_state()` + 并发交互 + 精简任务栏钩子、战败「降低难度重试」按钮与**方案 A** 旧中途档拦截 + 「重新出征本幕」直达入口。7 门外语同步至 **5,388/5,388（100.0%）**，`MissionState`/全 8 关 `LevelState` 审计、阶段 1 专项 36/36、`campaign_controls_regression_qa` 32/32、`combat_controls_regression_qa` 95/95、`rts_hud_snapshot_qa` 38/38、`rts_foundation_regression_qa` 47/47、`rts_economy_rules_qa` 66/66 与 `input_controls_regression_qa` 122/122 全绿。现立即推进 **C2**（极简战前简报 + 第 1 幕《大闹野猪林》样板重塑）。

## 2026-12-10 八幕战役重塑总计划落盘与队列切换（C0 完成，进入阶段 1）

用户已拍板整合版战役重塑计划，跳过 N5/N6/N7 单独热修（保留在 `codex/sync-20260905-stable`，未动 `main`、未上传 Steam），现已将总蓝图正式落盘为 [CAMPAIGN_REWORK_PLAN_20261210.md](CAMPAIGN_REWORK_PLAN_20261210.md) 并将 [NIGHTLY_QUEUE.md](NIGHTLY_QUEUE.md) 切换为 `C0 → C5` 活跃队列（归档 N1–N7 维护批次）。当前即刻启动阶段 1（`C1-A` 基础战斗底座与 P0 硬伤止血 + `C1-B` 三档难度/幂等任务栏/失败降难重试/方案 A 旧中途档处理）与阶段 2（`C2` 极简简报 + 第 1 幕《大闹野猪林》样板重塑）。

## 2026-12-10 Build 27250046/27252273 SPLIT_ID 纠偏、27 进程旧档兼容 270/270 与候选导出全绿（N7，余独占长测）

已完成队列 **N7** 的全部代码修复、旧档闭环与冻结导出验收（未动 `main`、未上传 Steam），仅余独占 600 秒 Vulkan 长测受宿主机他项目并发阻塞待补跑：
- **线上升版旧档兼容关键修复**（[run_campaign_save_version.gd](file:///d:/AI项目/水浒/开发工程/scripts/run_campaign_save_version.gd)，`d1b3810c`）：登记 Build `27252273` 并纠正 Build `27250046` 与 `27252273` 的 `SPLIT_ID`（改按运行时真实域格式 `sha256("liangshan-windows-split-v1\n<exe>\n<pck>")`：`668232f6...` 与 `997c5dd1...`，根除原 `<exe>:<pck>` 误算导致的升版 `WORLD_CORE_IDENTITY` 拒载）。
- **真实旧档全模式闭环全绿**：Steam Build `27252273` 真实 EXE 9 模式 27 进程隔离复验（`level1`–`level8` + `classic30`，`1280×720` Vulkan Forward+）**9/9 模式、27/27 进程、270/270 PASS**（0 报错，收据 `qa/battle_entry_timing_20261116/windows_build_27252273_compat_d1b3810c.json`）；Build `27250046` 真实 EXE `level1` 2 进程抽检 PASS（`B27250046_OK=true`、`legacy=true`）。
- **新版冻结 `Windows Steam Split` 导出与探针全绿**：基于 `d1b3810c` 隔离导出 `EXPORT_RC=0`（0 未跟踪 `.import` 残留；`content_version` `source-v1:f80a7d14d4d5ce6ae49b72de35283576cc1795133972cc6076f4047ced542f6c`，真实 `SPLIT_ID` `89183f236cb2c9fc339631dc352b65183475879585daae979a826d9679631ad0`；`LiangshanHeroes.exe` `104,886,784` B、`LiangshanHeroes.pck` `1,755,534,704` B SHA-256 `2e47afee58ca437eb565c18e0c185e813d09cade24a88076cf2c9f0b29103ee5`），[steam_package_probe.gd](file:///d:/AI项目/水浒/开发工程/tools/steam_package_probe.gd) **1,742/1,742 PASS**、原生 3 DLL `exe_smoke` 全过、`1280×720` Vulkan 离线冒烟 `VULKAN_SMOKE_RC=0`（0 报错）。
- **独占 600 秒长测待静默窗口补跑**：2 轮运行分别稳定通过 7 次与 17 次切换（6 完整分钟、`P95 14.070–14.354 ms`、0 警告、100% 释放），均在中途因宿主机他项目（`盲盒`/`修仙分身`）并发拉起 Godot 测试使源码 6,646 文件哈希超过 25s 载入超时而中止（原始证据保留于 `D:\CodexTemp\shuihu_n7_soak_20261210` 与 `_run2`）。

## 2026-12-09 140 敌群交战热路径零字段／零存档变动优化（N6）

已完成队列 **N6**，在 0 新增实例字段、0 存档格式改动前提下优化 4 个交战核心热路径脚本（未动 `main`、未上传 Steam）：
- **优化内容**：[crowd_separation.gd](file:///d:/AI项目/水浒/开发工程/scripts/crowd_separation.gd) 单配置平坦整数数组网格与标量导航格判断；[game_map.gd](file:///d:/AI项目/水浒/开发工程/scripts/game_map.gd) 64 位浮点移速直查表与 `_segment_open` 射线内直调 `nav.is_point_solid`；[battle.gd](file:///d:/AI项目/水浒/开发工程/scripts/battle.gd) 无高度场直算等距投影、稀疏桶直扫（`can_unit_step`/`_aura_pass`/`_foe_within`）、`_auto_micro_pass` 单遍历提前相位门禁与 `_has_alive_enemy()` 渲染帧短路；[unit.gd](file:///d:/AI项目/水浒/开发工程/scripts/unit.gd) 无伴随单位短路校验、单次 `real_battle` 缓存与 `_face_dir` 内联四象限计算。
- **同机量化收益与等价回归**：交错 3+3 轮真 Vulkan `1280×720` 140 敌群对照：`march_140` 中位 `5094.8 → 4619.0 us/f`（`-9.3%`，静载 `-17.4%`）、`clash_140` 中位 `5455.4 → 4827.7 us/f`（`-11.5%`，静载 `-19.5%`）；420 帧全战斗确定性 SHA-256 7/7 比特全同，`crowd_buffer_qa` 105/105、`segment_navigation_qa` 58/58、`enemy_candidates_qa` PASS、`combat_controls_regression_qa` 95/95、`rts_hud_snapshot_qa` 38/38 及 `level5` 两进程真 Vulkan `1280×720` 存读档 `+24` tick 闭环全绿（0 报错）。

## 2026-12-09 剩余 7 幕战役 8 语真 Vulkan UI 干涉巡检与非简中悬浮条存档修复（N5）

已完成队列 **N5**，在 `1280×720` 真 Vulkan Forward+ 下对第 1、3、4、5、6、7、8 关 × 8 语共 **808 屏**完成全量巡检并修复全部缺陷（0 新增实例字段、0 存档格式改动，未动 `main`、未上传 Steam）：
- **词典与门禁**：修复 `ko`/`ru`/`de`/`es` 共 **230 处**多行译文字面 `\n`（77/34/40/79）并精简西语备战横幅文案；[manage_locales.py](file:///d:/AI项目/水浒/开发工程/tools/manage_locales.py) 新增 `esc_nl` 门禁，7/7 语种 **5,381/5,381（100.0%，0 缺失，0 占位符错误，0 字面 `\n`）**。
- **HUD／任务栏／补员提示修复**：[hud.gd](file:///d:/AI项目/水浒/开发工程/scripts/hud.gd) 根除经济关资源栏与 F1 英雄头像 `9px` 重叠及俄/德/西语顶栏截断、优化 `1280×720` 建筑命令卡与单体名称字号自适应、修复开场对话 `_intro_btn.reparent()` 丢失 `Localize` 绑定；[campaign_mission.gd](file:///d:/AI项目/水浒/开发工程/scripts/campaign_mission.gd) 为 `add_level_button()` 补齐 `AUTOWRAP_WORD_SMART`；[zhujiazhuang_recovery_hint.gd](file:///d:/AI项目/水浒/开发工程/scripts/zhujiazhuang_recovery_hint.gd) 补齐首帧宽度。
- **非简中存档拦截修复**：[run_hud_messages_state.gd](file:///d:/AI项目/水浒/开发工程/scripts/run_hud_messages_state.gd) 校验战报悬浮条文本时兼容 `Localize.current_text()` 译文，消除 7 门非简中语种带悬浮条保存触发 `HUD_TOAST_TEXT` 的问题。
- **实机复验**：全部 7 关 × 8 语 **808/808 屏 0 重叠、0 文本溢出、0 视口越界、0 字面 `\n`**；第三章西语两进程真 Vulkan 存读档与 6 语实时切换 `P1_RC=0`/`P2_RC=0`。

## 2026-12-09 Steam Windows 正式版 Build 27252273（60 枚重绘成就图标入包）上线与四语公告回读

已按用户授权合并 `main` 并完成 Steam Windows 正式版 **Build `27252273`**（生产源码 `bc2e91ed`）发布上线与公开回读：
- **构建与包内探针**：已登记 Build `27250046` 旧档兼容身份（八章 + 经典 30 波），冻结导出官方 7 文件 `Windows Steam Split` 拆包版，`steam_package_probe.gd` **1,742/1,742 PASS**，`exe_smoke` 三枚原生 DLL 实载核验与 `1280×720` Vulkan 离线冒烟通过；`content_version` 为 `source-v1:71327419c3dc4228b1eaae8c80d277d745dcdebcd6092836812d53d7fbc1822e`，`SPLIT_ID` 为 `0b922e2c737469171847460ad4997b791edb15011717f3e8ce65085f3fdebd59`。
- **上传与正式分支上线**：SteamCMD Preview 7/7 根文件字节数与 SHA-1 完全匹配后增量上传（仅变更 `LiangshanHeroes.pck` 8.38 MB / 11 块），取得 **BuildID `27252273`**、Windows Depot `5088121` **ManifestID `7010446725003913873`**（回滚基线 Build `27250046` / Manifest `2135818665228629938`）；经手机 Steam Guard 批准切换 `default`，Steamworks 构建页与 SteamCMD `app_info_print` 双双回读确认 `default/public` 为 `27252273`（未改动 `macos` 与 `steam-integration`）。
- **服务端交付校验**：SteamCMD 全新隔离下载 `default`（`DL_RC=0`），7/7 文件字节数与 SHA-256 与冻结候选完全一致，下载版 `LiangshanHeroes.exe` 隔离离线 `1280×720` Vulkan 冒烟通过（`DL_SMOKE_RC=0`，0 报错；本机 Steam 客户端自动更新与真人首玩另行验收）。
- **四语补丁说明公开回读**：已发布「小型更新 / 补丁说明」并关联 Build `27252273`（Event ID `708916870625886245`），[公开页面](https://store.steampowered.com/news/app/5088120/view/708916870625886245) 的 `schinese`、`tchinese`、`english`、`japanese` 四个语言页面标题、副标题与正文均已回读确认。

## 2026-12-09 全部 30 项成就图标重绘（60 张北宋金漆水墨徽章）并发布上线 Steamworks

已完成全部 30 项成就图标（30 解锁彩版 + 30 锁定玄铁灰版，共 60 张 `256×256` RGBA PNG）重绘与上线：
- **Steamworks 线上生效（`stats` Rev 3，0 待发布差异）**：一次性批量上传 60 张定制图标并发布，已于 Steam 社区成就页（`https://steamcommunity.com/id/gaojing666/achievements/5088120`）回读确认已解锁与未解锁新图标均已实时显示。
- **仓库资源同步**：同步更新 `assets/ui/achievements/ach_*.png`（60/60 校验通过，未重新打包发布游戏二进制，下次发版自动进入游戏内成就面板）。

## 2026-12-09 Steamworks 8 语商店页、30 项成就与 Rich Presence 补全上线

已完成 Steam App `5088120` 配套 8 语元数据全量补齐并公开发布（0 待发布差异）：
- **30 项 Steam 成就**：开启 8 语并批量导入与游戏内词典一致的 480 条译文，后台核验 8/8 语种 **`60 / 60`**（`stats` Rev 2 / `common` Rev 9 已发布）。
- **Steam 好友状态（Rich Presence）**：上传并发布 8 语 VDF 映射（`localization` Rev 3），`english`/`schinese`/`tchinese`/`japanese`/`koreana`/`russian`/`german`/`spanish` 全部生效。
- **Steam 商店页（Store Rev 10）**：支持语言界面勾选扩展至 8 语，修复英文页过时单语提示并补全其余 6 语「概述」与「关于此游戏」；公开回读 `https://store.steampowered.com/app/5088120/`（`english`/`korean`/`russian`/`german`/`spanish`/`japanese`/`tchinese`）确认全部生效。

## 2026-12-09 Steam Windows 正式版 Build 27250046（8 语大版本）上线与四语公告公开回读

已按用户授权合并 `main` 并完成 Steam Windows 正式版 **Build `27250046`**（生产源码 `48d0a2c2`）发布上线与公开回读：
- **构建与包内探针**：冻结导出官方 7 文件 `Windows Steam Split` 拆包版，`steam_package_probe.gd` **1,742/1,742 PASS**，`exe_smoke` 三枚原生 DLL 实载核验与 `1280×720` Vulkan 离线冒烟通过；`content_version` 为 `source-v1:a72548fe50fc8e9fdf19d3c8c24475ba6e674622f72b6fb511340879364ca25e`，`SPLIT_ID` 为 `3e95335b84223765be47719be1e732e405f47eaa774cc42e84a159f2d7d9cd99`。
- **上传与正式分支上线**：SteamCMD Preview 7/7 根文件字节数与 SHA-1 完全匹配后增量上传（仅变更 `LiangshanHeroes.pck` 14.18 MB / 18 块），取得 **BuildID `27250046`**、Windows Depot `5088121` **ManifestID `2135818665228629938`**（回滚基线 Build `27231033` / Manifest `8676499768117947517`）；经手机 Steam Guard 批准切换 `default`，Steamworks 构建页与 SteamCMD `app_info_print` 双双回读确认 `default/public` 为 `27250046`（未改动 `macos` 与 `steam-integration`）。
- **服务端交付校验**：SteamCMD 全新隔离下载 `default`（`DL_RC=0`），7/7 文件字节数与 SHA-256 与冻结候选完全一致，下载版 `LiangshanHeroes.exe` 隔离离线 `1280×720` Vulkan 冒烟通过（`DL_SMOKE_RC=0`，0 报错；本机 Steam 客户端自动更新与真人首玩另行验收）。
- **四语补丁说明公开回读**：已发布「小型更新 / 补丁说明」并关联 Build `27250046`（Event ID `708916870625886232`），[公开页面](https://store.steampowered.com/news/app/5088120/view/708916870625886232) 的 `schinese`、`tchinese`、`english`、`japanese` 四个语言页面标题、副标题与正文均已回读确认。

## 2026-12-09 8 语新版独占 600 秒六入口 Vulkan 长测全绿通过（N4，技术发布放行就绪）

已完成夜间队列 **N4**，在宿主机空闲窗口（起步空闲内存 `8.95 GB`、0 并发 Godot/游戏进程、隔离 `APPDATA`、`STEAM_DISABLED=1`，未动 `main`、未上传 Steam）通过独占 **600 秒六入口 Vulkan Forward+ 长测**：
- **正式全绿收据（第 2 轮）**：实跑 `604.826` 秒、10 个完整分钟、**37 次进出**、**退出码 `0`、0 警告、0 孤儿节点**、`campaign.cfg` 字节未变；各完整分钟最高 **P95／P99 为 `14.223 / 14.594 ms`**（门槛 `16.7 / 33.3 ms`）；热基线后 `working_set_bytes` `+25.4 MiB`、`private_bytes` `+29.3 MiB`、`render_texture_bytes` `-0.7 MiB`、`render_buffer_bytes` `-1.3 MiB`、`render_video_bytes` `-2.0 MiB`、`object_count` `-11`、`resource_count` `+2`、`node_count` `0`，全项 `recovery_passed=true`、`monotonic_growth_detected=false`（`acceptance_eligible: true`, `passed: true`, `failures: []`；首轮 `610.870` 秒退出时偶发 `ObjectDB` 警告已如实留证于 `D:\CodexTemp\shuihu_n4_soak_20261209_run1`；真人首玩体验另计）。
- **技术发布门槛全绿就绪**：N1（8 语好友状态 115/115）+ N2（Build `27231033` 27 进程旧档兼容 261/261）+ N3（Windows Split 候选导出 + 包内探针 1,742/1,742 + 离线冒烟）+ N4（独占 600 秒 Vulkan 长测全绿）全部达成，待用户明确授权后可执行 `main` 合并与 Steam 发布。

## 2026-12-09 8 语新版 Windows 候选包导出、包内探针与离线 Vulkan 冒烟全绿通过（N3）

已完成夜间队列 **N3**：基于当前分支 `5813247f` 在隔离目录 `D:\CodexTemp\lsh_win_candidate_n3` 完成 `Windows Steam Split` 冻结候选包导出、8 语包内探针与隔离离线启动冒烟（`STEAM_DISABLED=1`、隔离 `APPDATA`/`LOCALAPPDATA`/`TEMP`/`TMP`，未动 `main`、未上传 Steam，验证后已清理临时构建目录）：
- **冻结导出与哈希**：`EXPORT_RC=0`（0 报错，工作区 0 未跟踪 `.import` 残留），`content_version` `source-v1:a63a6dda1c9d9dad75d5c6a67343470a80d1aeeea5e2d0aa93755247f51bfaf4`，`SPLIT_ID` `45c7248767b6478f50dadb25d7881072d85bc0fa53cfc8dc797491eb90086c37`；核心产物 `LiangshanHeroes.exe`（`104,886,784` 字节，SHA-256 `d172e407132282594f00322cf2fb648c43eeb408ab48d7d600f8b2c151e284a4`）与 `LiangshanHeroes.pck`（`1,752,045,440` 字节，SHA-256 `05ac72699478f2e3cd797ec72c35ed0c0ec5cde34666c05fb84b38699004dd68`），3 枚原生 DLL SHA-256 与 `vendor/` 一致。
- **包内探针与离线冒烟**：[steam_package_probe.gd](file:///d:/AI项目/水浒/开发工程/tools/steam_package_probe.gd) **1,742/1,742 PASS**（8 语清单与 7 门 `5,381` 条外部词典完整打包 0 错配、109 传记、172 脚本、0 禁入路径）；无头原生加载冒烟 `EXE_SMOKE_RC=0`、实机 `1280×720` Vulkan `1.4.357` Forward+ 离线启动冒烟 `VULKAN_SMOKE_RC=0`（0 报错）。

## 2026-12-09 Build 27231033 27 进程全模式旧档兼容复验全绿通过（N2）

已完成 Steam Windows 正式版 **Build `27231033`**（`LiangshanHeroes.exe` SHA-256 `d172e407132282594f00322cf2fb648c43eeb408ab48d7d600f8b2c151e284a4`、`LiangshanHeroes.pck` SHA-256 `af4046427f298840047b715822948af83ae6f232a4761acf336ffaf34b6ae5a3`）的 9 模式 27 进程隔离实机闭环复验（`STEAM_DISABLED=1`、隔离 `APPDATA`/`LOCALAPPDATA`/`TEMP`/`TMP`、Vulkan Forward+ `1280×720`，未动 `main`、未上传 Steam）：
- 由 Build `27231033` 正式版经正常菜单与暂停保存生成 `level1`–`level8` 及 `classic30` 共 9 份首代旧档（9/9 退出码 `0`），再由当前 8 语候选（`41fe5ace`）经 18 个独立 Vulkan 进程逐一完成「续玩恢复 → 校验 Build `27231033` 原始身份与单位 → 实帧推进（各 `+24` tick） → 暂停再保存二代槽位 → 独立重读二代槽位」，**9/9 模式、261/261 检查项全绿 PASS**（0 报错），收据存至 `qa/battle_entry_timing_20261116/windows_build_27231033_compat_41fe5ace.json`。

## 2026-12-09 8 语 Steam 好友状态、Build 27231033 旧档登记与夜间队列就绪

完成 8 语 Steam 好友状态收尾、Build `27231033` 兼容白名单登记与夜间自动验收队列建立（未动 `main`、未上传 Steam）：
- [steam_presence.gd](file:///d:/AI项目/水浒/开发工程/scripts/steam_presence.gd) 支持全部 8 语好友状态与惰性词典包查表；[run_campaign_save_version.gd](file:///d:/AI项目/水浒/开发工程/scripts/run_campaign_save_version.gd) 已登记 Build `27231033`（`content_version` 与 `SPLIT_ID`）；[verify_platform_exports.py](file:///d:/AI项目/水浒/开发工程/tools/verify_platform_exports.py) 与 [run_rts_refinement_qa.py](file:///d:/AI项目/水浒/开发工程/tools/run_rts_refinement_qa.py) 完成 8 语清单与 `sparse-checkout` 适配；新增 [NIGHTLY_QUEUE.md](file:///d:/AI项目/水浒/开发工程/docs/NIGHTLY_QUEUE.md)。
- 隔离实机复验：`manage_locales.py status` 7/7 语种 **5,381/5,381（100.0%）**；`steam_presence_regression_qa.gd` 私有隔离快照 **115/115 PASS**（`source_drift: []`、`checkout_drift: []`）。后续按队列推进 Build `27231033` 27 进程旧档兼容、8 语候选导出冒烟及 600 秒 Vulkan 长测。

## 2026-12-08 全工程 8 语布局／标点一致性收口与跨界面色板／返回规范统一

按用户确认的范围完成八语跨语言布局标点一致性与全界面色板／返回交互规范统一（不动图标风格、0 新增实例字段、0 存档改动，未动 `main`、未上传 Steam）：
- **八语宽版布局与标点统一**（[localization.gd](file:///d:/AI项目/水浒/开发工程/scripts/localization.gd) 新增 `is_wide_locale()` 与 `sentence_period()`）：将全工程 5 处硬编码 `Localize.locale == "en"` 全部收口为数据驱动判定——[campaign_mission.gd](file:///d:/AI项目/水浒/开发工程/scripts/campaign_mission.gd#L180)（任务栏 370px）、[codex.gd](file:///d:/AI项目/水浒/开发工程/scripts/codex.gd#L107)（图鉴列表 340px）、[hud.gd](file:///d:/AI项目/水浒/开发工程/scripts/hud.gd#L563-L581)（顶部军情条 16px/68px）、[zhujiazhuang_recovery_hint.gd](file:///d:/AI项目/水浒/开发工程/scripts/zhujiazhuang_recovery_hint.gd#L94)（第 5 关提示卡 430px）与 [steam_panels.gd](file:///d:/AI项目/水浒/开发工程/scripts/steam_panels.gd#L101)（`ko/en/ru/de/es` 使用半角 `.`，`zh_CN/zh_TW/ja` 使用 `。`）；[menu.gd](file:///d:/AI项目/水浒/开发工程/scripts/menu.gd) 八幕战役卡片宽体欧语标题字号调至 `20px` 并紧凑卡片边距，对齐跨语种卡片高度节奏。
- **跨界面色板与返回规范统一**：[menu.gd](file:///d:/AI项目/水浒/开发工程/scripts/menu.gd) 子浮层底色收口至 `UITheme.INK`、清除 4 处旧冷蓝灰提示色改用 `UITheme.PAPER_DARK`/`PAPER_MUTED`/`PAPER`；[steam_panels.gd](file:///d:/AI项目/水浒/开发工程/scripts/steam_panels.gd) 显式挂接 `UITheme.shared()`、`UITheme.INK`、`UITheme.PAPER_DARK`、支持 `Esc` 关闭并统一返回按钮为 `←  返回 (Esc)`；[settings_panel.gd](file:///d:/AI项目/水浒/开发工程/scripts/settings_panel.gd) 补齐左上 `←  返回 (Esc)`、统一 760px 面板宽度与 220px 标签列、补齐分段按钮 10px 左右内边距并将语言标签更新为 `Language / 语言 / 言語 / 언어`；[editor.gd](file:///d:/AI项目/水浒/开发工程/scripts/editor.gd) 与 [scenario_editor.gd](file:///d:/AI项目/水浒/开发工程/scripts/scenario_editor.gd) 返回按钮与图鉴统一为 `返回主菜单`。
- **实机复验全绿**：`manage_locales.py status` 7/7 语种 **5,381/5,381（100.0%）**；真 Vulkan `1280×720` 多界面一致性专项 **25/25 PASS（20 屏 0 文本溢出、0 视口越界）** + 第二章战斗 HUD／暂停菜单四语 **8/8 屏全绿（0 重叠、0 溢出）**。

## 2026-12-08 新增四语（韩／俄／德／西）1280×720 真 Vulkan UI 干涉审计与 3 处修复

对 `ko`、`ru`、`de`、`es` 4 门新增语言在 `1280×720` 真 Vulkan Forward+ 渲染下完成 16 屏全量 UI 几何与视觉审计（主菜单、八幕战役选关、第二章战斗 HUD、暂停菜单各 4 语），捕获并修复 3 处越界／折行问题（0 新增实例字段、0 存档改动，未动 `main`、未上传 Steam）：
- **主菜单右上角全屏按钮右越界**（[menu.gd](file:///d:/AI项目/水浒/开发工程/scripts/menu.gd)）：为全屏按钮补充 `fs.grow_horizontal = Control.GROW_DIRECTION_BEGIN`，修复西语 `⛶ Pantalla completa` 宽文本向右越出 `1280px` 视口 `6px` 的问题。
- **战斗 HUD 紧凑底栏信息切换按钮贴边**（[ru.json](file:///d:/AI项目/水浒/开发工程/assets/localization/ru.json)、[de.json](file:///d:/AI项目/水浒/开发工程/assets/localization/de.json)）：精简俄语（`▲ Инфо` / `▼ Скрыть`）与德语（`▲ Infos` / `▼ Infos`）底栏收展文案，在 `132px` 最小宽度下获得充足水平留白。
- **德语第二章战役卡标题词中折行**（[de.json](file:///d:/AI项目/水浒/开发工程/assets/localization/de.json)）：将 `智取生辰纲` 译文由超长复合词 `Der Raub der Geburtstagsgeschenke` 调整为 `Der Raub des Tributzugs`，在 `212px` 战役卡宽内自然居中双行展示。
- **复验全绿**：`tools/manage_locales.py status` 7/7 语种 **5,381/5,381（100.0%，0 缺失，0 占位符错配）**；重跑全部 16 屏真 Vulkan 几何审计与截图抽检，**0 节点重叠、0 文本溢出、0 视口越界**。

## 2026-12-08 新增韩语、俄语、德语、西班牙语 4 门完整词典（全游戏扩至 8 语）

基于清单驱动单语扁平词典架构，新增 4 门全量覆盖语言包（未动 `main`、未上传 Steam）：
- **新增 4 门语言包**（共 21,524 条全量译文，0 回退）：[ko.json](file:///d:/AI项目/水浒/开发工程/assets/localization/ko.json)（한국어）、[ru.json](file:///d:/AI项目/水浒/开发工程/assets/localization/ru.json)（Русский）、[de.json](file:///d:/AI项目/水浒/开发工程/assets/localization/de.json)（Deutsch）、[es.json](file:///d:/AI项目/水浒/开发工程/assets/localization/es.json)（Español），已全部启用至 [manifest.json](file:///d:/AI项目/水浒/开发工程/assets/localization/manifest.json) 并纳入 [build_steam_candidate.py](file:///d:/AI项目/水浒/开发工程/tools/build_steam_candidate.py) 白名单；全游戏现支持 **8 门语言**（简中／繁中／英语／日语／韩语／俄语／德语／西班牙语）。
- **查表优先级修复**（[localization.gd](file:///d:/AI项目/水浒/开发工程/scripts/localization.gd)）：`Localize.text()` 改为优先精确命中当前语言词典、未命中再查 `_display_sources` 反向表，消除跨语种同名源键串键边界。
- **字体与实机验收**：打包字体 `NotoSansCJK-Regular.ttc` 实测对韩文、俄语西里尔字母及德／西语变音符号均 **0 缺失**（无需新增字体文件）；`tools/manage_locales.py status` 全部 7 门外部语言包 **5,381/5,381（100.0%，0 缺失，0 占位符错误）**；Godot 8 语全量运行时专项 **55/55 PASS**（含惰性启动 0 预载、8 语实时切换与下拉框、109 人物传记段落数一致、8 语固定短语注册与云档校验）。

## 2026-12-08 多语言架构升级为「清单 + 单语扁平字典 + 惰性加载」模式

参考同机《盲盒》方案，将《水浒》多语言系统升级为 `manifest.json` + 单语扁平 JSON 词典 + 按需惰性加载架构（0 业务调用改动，0 存档格式改动，未动 `main`、未上传 Steam）：
- **单一数据源拆分**：移除旧版合体 `assets/localization/catalog.json`，无损拆分为 [manifest.json](file:///d:/AI项目/水浒/开发工程/assets/localization/manifest.json) 与独立单语扁平词典 `zh_TW.json`、`en.json`、`ja.json`（每份 5,381 条，含 [README.md](file:///d:/AI项目/水浒/开发工程/assets/localization/README.md) 说明）；后续新增韩／俄／德等语种只需放入 `<lang>.json` 并在 `manifest.json` 开启 `enabled: true`，无需改动业务脚本。
- **惰性加载与动态语言栏**：新增 [locale_pack_loader.gd](file:///d:/AI项目/水浒/开发工程/scripts/locale_pack_loader.gd)，重构 [localization.gd](file:///d:/AI项目/水浒/开发工程/scripts/localization.gd) 启动仅读清单、切换语言时按需加载对应 JSON 并支持 `fallback` 回退链、`_char_map` 逐字兜底与 `register_runtime_pack()` 动态注入；`create_selector()` 改为动态枚举语言；同步适配 [run_campaign_presentation_state.gd](file:///d:/AI项目/水浒/开发工程/scripts/run_campaign_presentation_state.gd)（`is_supported_locale`）、[ui_theme.gd](file:///d:/AI项目/水浒/开发工程/scripts/ui_theme.gd)（补齐韩语 `ko` 字体面索引）、[export_presets.cfg](file:///d:/AI项目/水浒/开发工程/export_presets.cfg)、[build_steam_candidate.py](file:///d:/AI项目/水浒/开发工程/tools/build_steam_candidate.py) 与 [steam_package_probe.gd](file:///d:/AI项目/水浒/开发工程/tools/steam_package_probe.gd)。
- **词典工具与验证**：新增 [manage_locales.py](file:///d:/AI项目/水浒/开发工程/tools/manage_locales.py)（支持 `status` 覆盖率/占位符审计与 `export --lang <xx>` 增量导出）。实机复验：`manage_locales.py status` 三语 5,381/5,381（100.0%、0 缺失、0 占位符错配）；Godot 词典与惰性加载专项 **38/38 PASS**（含启动零加载未用语种、四语切换、`_bindings` 纯净度、固定短语注册与运行时注入韩语回退英语）；`level1` Build `26921663` 真 Vulkan 两进程旧档复验 **29/29 PASS**。

## 2026-12-08 Steam Windows 正式版 Build 27231033 上线与四语公告公开回读

已按用户授权合并 `main` 并完成 Steam Windows 正式版 **Build `27231033`**（生产源码 `e9202c68`）发布上线与公开回读：
- **构建与包内探针**：冻结导出官方 7 文件 `Windows Steam Split` 拆包版，修复 `catalog.json` 22 条新增词条 `zh-CN`/`zh-TW` → `zh_CN`/`zh_TW` 键名后，`steam_package_probe.gd` **1197/1197 PASS**，`exe_smoke` 三枚原生 DLL 实载核验通过；`content_version` 为 `source-v1:54763f0c19cc5720380b8cb6b0566cec9c0fe60231d330f714d6b7839e25eab3`，`SPLIT_ID` 为 `004471a89ec9fb8af8c1b94f019311b9375a7823cadb5bf778a7001a3798f239`。
- **上传与正式分支上线**：SteamCMD Preview 7/7 根文件字节数与 SHA-1 完全匹配后增量上传（仅变更 `LiangshanHeroes.pck` 10.21 MB / 13 块），取得 **BuildID `27231033`**、Windows Depot `5088121` **ManifestID `8676499768117947517`**（回滚基线 Build `26921663` / Manifest `5048782531594136459`）；经手机 Steam Guard 批准切换 `default`，Steamworks 构建页与 SteamCMD `app_info_print` 双双回读确认 `default/public` 为 `27231033`（未改动 `macos` 与 `steam-integration`）。
- **服务端交付校验**：SteamCMD 全新隔离下载 `default`（`DL_RC=0`），7/7 文件字节数与 SHA-256 与冻结候选完全一致，下载版 `LiangshanHeroes.exe` 隔离离线 Vulkan 冒烟通过（`DL_SMOKE_RC=0`，`0` 报错；本机 Steam 客户端自动更新与真人首玩另行验收）。
- **四语补丁说明公开回读**：已发布「小型更新 / 补丁说明」并关联 Build `27231033`（Event ID `680768739393670674`），[公开页面](https://store.steampowered.com/news/app/5088120/view/680768739393670674) 的 `schinese`、`tchinese`、`english`、`japanese` 四个语言页面标题、副标题与正文均已回读确认。

## 2026-12-08 候选 a84843b2 Windows 导出、离线冒烟与独占 600 秒六入口长测全绿通过

在宿主机空闲窗口（起步空闲内存 `12.27 GB`、0 并发引擎进程）完成 `a84843b2` 的 Windows 候选重新导出、离线启动冒烟与独占 600 秒六入口 Vulkan Forward+ 长测全绿验收（未动 `main`、未上传 Steam）：
- **Windows 候选包与离线冒烟**：导出 `LiangshanHeroes.exe`（`1,422,412,168` 字节，SHA-256 `C759242CC60841F4E5657A3499204D42428CD843265EAB132119986B242B3A69`，`EXPORT_RC=0`，工作区零残留），隔离 Vulkan Forward+ 离线启动冒烟 `EXE_SMOKE_RC=0`、`0` 报错。
- **独占 600 秒六入口 Vulkan Forward+ 长测全绿通过**（`1280×720`、隔离 `APPDATA`、`STEAM_DISABLED=1`，实跑 `613.558` 秒、**38 次进出**、退出码 `0`、0 警告、0 孤儿节点）：各完整分钟最高 **P95／P99 为 `14.165 / 14.486 ms`**（门槛 `16.7 / 33.3 ms`）；热基线后 `render_texture_bytes` `-0.7 MiB`、`render_buffer_bytes` `-1.3 MiB`、`render_video_bytes` `-1.0 MiB`、`object_count` `-11`、`resource_count` `+2`、`node_count` `0`、`orphan_node_count` `0`、`campaign.cfg` 字节未变，全部指标 `recovery_passed=true`、`monotonic_growth_detected=false`（`acceptance_eligible: true`, `passed: true`, `failures: []`；真人首玩节奏/平衡体验仍另行记录）。
- **技术发布门槛已全部就绪**：结合 `a84843b2` 的 Build `26921663` 旧档兼容 27 进程 `261/261 PASS`，当前分支 `codex/sync-20260905-stable` 已具备完整技术放行收据，待用户明确授权后再执行 `main` 合并与 Steam 发布。

## 2026-12-08 Steam 正式版 Build 26921663 旧档兼容登记与 27 进程全绿复验

已完成 Steam 正式版 Build `26921663`（Depot `5088121` 清单 `5048782531594136459`）的旧档兼容登记与 9 模式隔离实机复验（未动 `main`、未上传 Steam）：
- **身份登记**（[run_campaign_save_version.gd](file:///d:/AI项目/水浒/开发工程/scripts/run_campaign_save_version.gd)）：新增 `BUILD_26921663_CONTENT`（`source-v1:4355ff18cda6015c7338bedc95986e9550fa9636f240eb187bef75fbc6030765`）与 `BUILD_26921663_SPLIT_ID`（`fd0f6d20bb7768861df0fc45cc29a342e6e1df005e317f2234f2db57fd65dce1`），覆盖八章战役与经典 30 波驻守。
- **第 7 关导入配置补齐**：复验中捕获 `level7` 因源码树缺少 10 份 `assets/campaign/environment/level7/*.png.import` 导致的 `SCENERY_FIXED_STATE_CHANGED`（源码回退路径与正式包 `CompressedTexture2D` 不一致）；现已通过 `--import` 补齐并一并入库，消除源码复验偏差与后续导出残留。
- **27 进程隔离 Vulkan 复验全绿**：使用本机 Steam 正式版 Build `26921663`（9 进程，`STEAM_DISABLED=1` 隔离档案）正常进场生成 `level1`–`level8` 及 `classic30` 共 9 份首代旧档与账本，再由当前候选经 18 个独立 Vulkan 进程逐一完成「续玩恢复 → 校验 Build `26921663` 原始身份与单位 → 实帧推进 → 写入二代槽位 → 独立重启复读二代槽位」，**9/9 模式、261/261 检查项全部 PASS**（0 脚本报错）。
- **剩余发布阻塞项**：待宿主机空闲窗口补跑完整 600 秒六入口全绿长测并重新导出包含本轮兼容登记的 Windows 成品包。

## 2026-12-08 候选 2e63a14e Windows 导出、离线冒烟与宿主机竞争下长测实况记录

已在隔离目录完成 `2e63a14e` Windows 候选导出与离线启动冒烟（未动 `main`、未上传 Steam）：
- **候选产物**：`LiangshanHeroes.exe`（`1,422,412,712` 字节，SHA-256 `B14F3131EABB057E9F4F178E6FEEA82DEBB44FC4B5764946A10015DB37B4D14F`，`EXPORT_RC=0`，隔离离线启动冒烟 `EXE_SMOKE_RC=0`）。
- **600 秒长测待补**：受宿主机常驻高内存后台竞争影响，三轮源码树 600 秒长测均在中途触发 25 秒源码散文件扫描超时（第 2 轮前 6 分钟 19 次进出均 0 警告、0 报错、100% 释放，P95／P99 `14.097–14.172 / 14.340–14.988 ms`，工作集持平 `1,214.6–1,215.3 MiB`），不作为正式发布放行收据；后续需在宿主机空闲窗口补跑完整 600 秒全绿长测及 Build `26921663` 旧档兼容复验。

## 2026-12-04 第二章江州劫法场起事快捷按钮与 HUD 悬浮提示细节打磨

完成第二章起事阶段快捷微操与 HUD 核心控件悬浮提示打磨（0 新增实例字段，存档兼容）：
- 第二章《江州劫法场》新增「选中 · 李逵与燕顺」（`jiang_select_ambush`），开战后纯选中并定位未就位好汉、按两路进度提示、起事后自动隐藏。
- HUD 资源条（金／木／人口／闲置 `.` 键）、小地图与选区 `UnitIcon`（单体生命／叠堆点击筛选）补齐四语悬浮提示并修复资源标签 `MOUSE_FILTER_PASS`；`catalog.json` 补齐 13 条四语词条。
- 隔离实机复验：第二章与 HUD 专项 **40/40 PASS**、第二章真 Vulkan 两进程存读档 **`L2_SAVE_RC=0` / `L2_RESTORE_RC=0`（9/9 PASS）**、等价回归 **24/24 PASS**、HUD 打磨专项 **34/34 PASS**（未导出新成品包、未动 `main`、未上传 Steam）。

## 2026-12-04 交战物理热路径优化（群体分离／索敌／寻路网格）

完成一轮针对 126 单位交战物理热路径的零字段、零玩法变动优化（[crowd_separation.gd](file:///d:/AI项目/水浒/开发工程/scripts/crowd_separation.gd)、[unit.gd](file:///d:/AI项目/水浒/开发工程/scripts/unit.gd)、[battle.gd](file:///d:/AI项目/水浒/开发工程/scripts/battle.gd)、[game_map.gd](file:///d:/AI项目/水浒/开发工程/scripts/game_map.gd)）：
- 群体分离新增单运动态快路径并压缩 `NONCOMBAT` 位标志；单位物理去除重复 RNG 校验、无技能槽/无锁敌调用与冗余 `has_method`，索敌先距方剔除；网格与线段查询改用倒数与整型取整。
- 隔离实机复验：126 单位归一化对照 `separation` -6.6%、`grid` -6.0%、总物理 -3.2%；优化等价回归 **24/24 PASS**、HUD 专项 **34/34 PASS**、第 8 关真实 Vulkan 两进程恢复 **14/14 PASS**（未导出新成品包、未动 `main`、未上传 Steam）。

## 2026-12-04 本体 HUD 逐帧性能打磨与英雄头像栏悬浮提示／复活倒计时优化

围绕本地本体性能长尾与桌面微操体验完成一轮低风险打磨（不新增 `Battle` / `Unit` / `Level` 实例字段，不改动存档结构与玩法数值）：
- **HUD 逐帧热点收敛**：新增 `Battle.hero_roster_matches_keys()` 零分配快路径与 `Battle.hero_revive_left()` 辅助方法，`Battle.hero_roster_slots()` 仅在存在阵亡英雄时扫描非空训练队列；`HUD._refresh_hero_bar()`、`HUD._rebuild_command_card_for()` 与 `_eject_float` 去除逐帧数组/字符串分配并复用 `active_unit()`；`HUD._refresh_resource_values()` 合并两次全单位扫描为单遍并改用缓存 + `Localize.bind_text()`；`UnitIcon`／`SkillButton`／`CmdButton`／`HeroSlotButton`／`TouchChip` 节流重绘并保留触屏长按即时响应；`Minimap._draw()` 外提视口中心查询。同机 Vulkan Forward+ 146 单位剖析下，`HUD._process()` 从 **181–210 us 降至 28.0 us（-85%～-87%）**，`Battle._process()` 为 **71.0 us**。
- **英雄头像栏体验打磨**：`HeroChip` 新增桌面悬浮提示卡（含生命／等级／驻军／托管／阵亡／祭坛复活倒计时与热键提示）及阵亡复活倒计时金框视觉；`assets/localization/catalog.json` 补齐 9 条四语词条。
- **隔离实机验证**：HUD 专项 **34/34 PASS**、优化等价回归 **24/24 PASS**、第 8 关真实 Vulkan 两进程存读档 **14/14 PASS**、独占 95 秒六入口 Vulkan 短程诊断（`98.699` 秒、7 次进出、`runtime_checks_passed: true`、`failures: []`、完整分钟 P95／P99 **14.072／14.283 ms**、最差单帧 `140.569 ms`、0 孤儿节点；正式发布前仍需重新导出成品并复跑完整 600 秒长测）。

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

## 2026-11-25 Windows Steam 上传与正式分支确认

新 Windows 构建 26914334 已上传 App 5088120，Depot 5088121 的清单为 3706890338714832777，Steamworks 可见。Windows 菜单、八章战役和两种模式共 11 项启动通过。Steam 原生启动探针读回账号统计和云档。

同成品用原生帧设置复跑 610.2 秒，六入口 95 次实际交战与释放通过。最差完整分钟 P95／P99 为 52.59／141.30 毫秒，自定义驻守出现一次约 1.42 秒的进场绘制间隔。用户选择保留当前正式版，Steamworks 回读 default 为 Build 26873421。新版作为无分支构建保存在 Steamworks。

已验证并清理 14 个上传和原生启动验收使用的展开文件，单链接文件长度合计 3.46 GiB，另清理 209 个已退出测试的着色器缓存。保留 Windows ZIP、发布收据和原始验收数据。 [Windows 收尾记录](../qa/battle_entry_timing_20261116/windows_release_closeout_2449db1d.json)

## 2026-11-25 Windows 发布收尾

Windows 打包入口 `tools/build_steam_release_zip.py --frozen <冻结批次> --output <目录>` 接收已完成导入和导出的成品。校对冻结清单中的七个 EXE、PCK、库和许可文件，逐项读回新 ZIP 的 SHA-256，再生成打包收据。候选 2449db1d 的七个条目全部通过。

清理已结束的隔离测试中 28 个冗余硬链接和 C 盘 207 个空目录。硬链接目录项的逻辑大小共 6.91 GiB。保留独立测试报告、原始存档证据和现行商店素材。发布前标准长测完成 81 次进退后，1v1 有一次未进入战场并超时。原始失败证据保留，成品原生帧设置另行复验。 [Windows 收尾记录](../qa/battle_entry_timing_20261116/windows_release_closeout_2449db1d.json)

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

## 2026-11-25 祝家庄断援后的任务提示

祝家庄南营断援与正门攻破后，任务栏确认两项进展，提示攻破大营、救出时迁并护送他回前营。先拆南营时孙立照常到前营，正面强攻和偏门接应都可继续。

Windows 候选 b8d103a8 从正常菜单出征。实战在 116.2 游戏秒拔除南营，孙立到前营，随后于 248.7 秒攻破正门。通过付费建设、训练和下令完成，17 项覆盖进程身份、实际战况和两段任务栏的四语显示。四语目录新增一条。真人首玩仍待记录。 [Windows 验收记录](../qa/campaign_siege_20261116/windows_zhu_objective_state_b8d103a8.json)

## 2026-11-25 地图首绘候选与实战长帧

地图首绘候选 ab8842d3 在独立十分钟长测中完成 95 次实战活动和节点释放，进度文件字节一致。最差完整分钟 P95/P99 为 26.00/56.92 毫秒。高俅关最长绘制间隔为 337 毫秒。帧时超出原有门槛，候选保留在本地。超标分钟中，大于 33.3 毫秒的 669 个帧间隔有 499 个发生在实战阶段。后续帧时排查覆盖交战更新和地图进场。 [帧时记录](../qa/battle_entry_timing_20261116/windows_terrain_blend_frame_stages_ab8842d3.json)

## 2026-11-25 祝家庄北绕与 Windows 帧时复核

本机 Windows 候选 0a51ebfd 可从前营一键派孙立绕开北矿守军。实际跑完佯攻、偏门入庄、营救和收军，演义 3/3。途中保存和独立恢复共 24 项，存档字节一致。真人首玩和重玩待验。

原稳定成品复跑的最差完整分钟 P95/P99 为 14.70/33.34 毫秒，最长绘制间隔 421.4 毫秒。祝家庄同一候选调整清理程序前为 19.34/45.29 毫秒，调整后为 26.94/46.83 毫秒。本轮候选仍超出 16.7/33.3 毫秒门槛，代码保留在本地候选分支。 [Windows 验收记录](../qa/battle_entry_timing_20261116/windows_zhu_north_and_cleanup_io_20261125.json)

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


## 2026-11-25 Windows 野猪林强救续玩

Windows 成品 053a6611 从普通主菜单进入野猪林，在一倍速下提前现身并制住两名解差。解缚进行到 0.42 游戏秒时，从暂停菜单保存退出。独立启动后从主菜单恢复，读回同一存档字节、原角色、任务状态和解缚计时。续玩后原解缚和照伤自行结束，玩家再下一次出林令，原四人全部出林。本局 96.35 游戏秒结算基础胜利，演义 0/3。第三个进程从主菜单尝试继续，已结算旧槽被拒绝，原槽和已记进度的字节一致。三个隔离进程共通过 38 项。 [实窗验收](../qa/campaign_escort_arrival_20261116/windows_yezhulin_force_resume_053a6611.json)


## 2026-11-25 Windows 战斗慢帧分段

候选 ae664b39 用同一 Windows 成品跑两次约 132 秒的六入口分段诊断，各完成 21 次进退。两轮均关闭垂直同步。无帧率上限时，完整交战中 107 帧超过 33.3 毫秒。其中 60 帧的最长区间从物理信号到空闲信号，47 帧从空闲信号到绘制前信号。计入的物理工作以单位更新、分离和空间网格开销居前。限制 60 FPS 的一轮只有 1 帧超过 33.3 毫秒并被标在交战阶段，该帧横跨阶段边界。这轮同时观察到另一 Godot 进程。分段均为墙钟时间，两次短测不足以单独确定限帧效果或替代十分钟验收。 [分段记录](../qa/battle_entry_timing_20261116/windows_play_frame_phases_ae664b39.json)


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

实际选关的两组布景、阴影和地表签名一致。取消选关并重进通过。贴图仍在读取时处理关闭窗口请求，退出码为 0，未挂入战场，战役进度字节一致。正式 Build 26873421 的黄泥冈、高俅旧档通过继续、再保存与独立重读共 60 项。

六入口成品运行 602.1 秒，95 次活动和节点释放通过，进度字节一致。最差完整分钟 P95/P99 19.95/51.97 ms，私有内存较首轮结束变化 +33.7 MiB。十分钟验收未通过，原因见收据。

第 3、5、8 分钟超过帧时间门槛。这三个分钟内 1386 个超过 16.7 ms 的采样有 1267 个属于战斗阶段。记录包含阶段和模式计数，尚待同口径对照确认原因。

本次同步对照与验收记录，代码保存在本地候选分支。 [Windows 验收收据](../qa/battle_entry_timing_20261116/windows_ready_scenery_calibration_04c156b6.json)


## 2026-11-25 Windows 键位提示按需创建

Windows 保留键位提示面板，第一次显示时才创建提示文字。键位或语言在首次显示前改动时，首次显示直接使用最新值。提示面板继续避让战报与信息抽屉。

实际菜单出征后，Windows 成品在 960×540、1280×720、1920×1080 三种窗口参数下，通过四语抽屉开合、第一帧显示、键位更新、战报遮让和关闭后保持隐藏。1280×720 新旧版四语矩形在一像素内一致。

高俅关从实际选关快速第一次出征，同机 Vulkan 独立进程每版两次。底栏构建中位数 21.09 → 14.87 ms，HUD 构建 40.53 → 32.13 ms。点击至首帧 382.98 → 350.17 ms。黄泥冈实际实窗的 1280×720 单次对照中，点击至首帧为 345.61 和 370.42 ms。

Windows 正式 Build 26873421 的黄泥冈和高俅存档继续、再保存与独立重读共 60 项。黄泥冈以默认关闭设置实跑，高俅以已经保存的开启设置实跑。六入口成品运行 602.8 秒，共 97 次实际活动与场景释放。最差完整分钟 P95/P99 为 6.32/8.69 ms。十分钟验收通过。

本次随通过验收的 Windows 开发源码整合。 [Windows 验收收据](../qa/battle_entry_timing_20261116/windows_keyboard_help_first_display_fad60ea7.json)


## 2026-11-25 Windows 梁山岸线绘制

梁山地图绘制开始时准备四个芦苇岸线轮廓，每格复用这些轮廓。高俅关同一地图绘制中位数由 9.85 降到 8.09 ms。共 7 组原地图及混合地形对照，112,610 个寻路检查点与原有逐格地形、地图元数据一致。

两个成品分别做 90 秒定点进场，重进挂载前的地图准备中位数为 28.12 → 27.00 ms，其中地形绘制为 10.24 → 8.59 ms。另以四个独立 Windows 进程完成高俅直接进场 68 次，重进点击到首帧中位数 194.92 → 191.42 ms，最长绘制间隔中位数 66.50 → 64.44 ms。

正式 Build 26873421 的黄泥冈和高俅旧档通过续玩、再保存及独立重读共 50 项。六入口验证运行 604.0 秒，97 次活动与释放检查通过，进度字节一致。最差完整分钟 P95/P99 为 8.13/14.29 ms，结束私有内存较首轮变化 +38.7 MiB。十分钟验收通过。四组单关成品对照中，岸线候选有一轮超过工作集和私有内存回落门槛。带地图探针的 90 秒短测也记录了内存回落超限。原始结果见收据。

本次随已验的 Windows 开发源码整合。 [Windows 验收收据](../qa/battle_entry_timing_20261116/windows_liangshan_shoreline_cbf7db3b.json)


## 2026-11-24 Windows 高俅地图高度场构建

地图先标记水格四角，再计算剩余格点的地面高度。CPU 采样值和 GPU 的 RF 高度纹理仍使用相同的高度值。隔离 Windows 进程对同一高俅 60×60 地图交替构建 12 次，耗时中位数 5.15 → 1.65 ms。含全水、全陆、混合水岸及八种战役高度配置的 13 组检查中，采样数据、纹理字节、平地缓存和点位投影全部一致。

两个成品分别做 90 秒定点进场，重进挂载前的地图准备中位数为 31.47 → 28.12 ms，其中布景为 20.24 → 16.88 ms。另以四个独立 Windows 进程完成高俅直接进场 68 次，重进点击到首帧中位数 192.20 → 192.97 ms，最长绘制间隔中位数 61.22 → 64.75 ms。

正式 Build 26873421 的黄泥冈和高俅旧档通过续玩、再保存及独立重读共 50 项。六入口验证运行 603.2 秒，97 次活动与释放检查通过，进度字节一致。最差完整分钟 P95/P99 为 6.08/8.81 ms，结束私有内存较首轮变化 +22.2 MiB。十分钟验收通过。两版的单关短测均有工作集和私有内存回落超过门槛，保留单关原始记录。

本次随已验的 Windows 开发源码整合。 [Windows 验收收据](../qa/battle_entry_timing_20261116/windows_liangshan_height_636f089a.json)


## 2026-11-24 Windows 黄泥冈出征贴图预读

Windows 黄泥冈在加载画面首帧之后，沿用现有后台加载入口读取七辆枣车和一只枣筐。四个原生成品进程共 72 次进场，重进时从点击到战场首帧的中位数为 102.8 → 87.7 ms，最长绘制间隔中位数 73.1 → 58.3 ms。扩样后每版首次进场四次，点击到首帧中位数为 311.7 和 312.4 ms。

六入口长测 603.8 秒，共 97 次进退。97/97 次战斗活动和关键节点释放通过，战役进度字节一致。最差完整分钟 P95/P99 为 6.55/14.39 ms，工作集和私有内存较首轮结束变化 +21.4、+20.1 MiB。本次十分钟门槛通过。六入口最长绘制间隔 164.0 ms，出现在 level1。黄泥冈最长为 164.0 ms，原包曾出现的 395.7 ms 单次事件仍作为历史记录。

另做四轮黄泥冈与经典驻守交替，私有内存收尾绝对值为原版 1746.0、1752.6 MiB、候选 1757.6、1765.5 MiB。相对各自热身样本为原版 +9.8、+147.3 MiB、候选 +154.5、+157.8 MiB。私有内存回落检查中，原版通过 1/2 轮，候选通过 0/2 轮。再让两版各完成 15 轮黄泥冈和经典驻守并在同一入口之后收尾，结束时私有内存为 1745.3 和 1765.1 MiB，较热身变化 +146.7 和 +158.4 MiB。两版在这组短测中都超过回落门槛。

此实现随已验的 Windows 开发源码整合。 [Windows 对照收据](../qa/battle_entry_timing_20261116/windows_huangnigang_opening_preload_c882e734.json)


## 2026-11-24 Windows 黄泥冈开场图集对照

Windows 将黄泥冈的七辆枣车和枣筐打成随战场加载的图集。四个原生进程按原版、图集、图集、原版顺序完成 72 次普通进场。重进最长绘制间隔中位数为 75.23 和 75.02 ms，点击至首帧中位数为 105.02 和 104.63 ms。首次进场各两次，点击至首帧中位数为 293.95 和 308.40 ms。现有耗时数据不足以采用图集，本轮保留实验和对照。

黄泥冈与经典驻守交替进退 116 次。两次原版结束时私有内存较热身分别变化 +144.4、+143.4 MiB，图集版分别变化 +11.3、+151.8 MiB。私有内存回落检查通过次数为原版 0/2、图集版 1/2。四轮结束时的私有内存绝对值为原版 1751.6、1742.0 MiB，图集版 1746.8、1755.6 MiB。四轮交替使用原生 Vulkan，像素读回另行测试。 [Windows 对照收据](../qa/battle_entry_timing_20261116/windows_huangnigang_opening_atlas_experiment_9da97d6b.json)

## Windows 黄泥冈开场贴图驻留实验

测试 Windows 黄泥冈八张开场车筐贴图的进程内复用。原包与实验包四组独立进程共 72 次进场，重进最长绘制间隔中位数从 78.1 降至 58.7 ms，点击至战场首帧中位数从 108.2 降至 88.0 ms。部署插桩中位数从 20.8 降至 4.0 ms。Vulkan 和 OpenGL 实读的八张贴图像素、位置与绘制顺序一致，正式 Build 26873421 来源的黄泥冈旧档继续、再存与独立重读共 25 项通过。

实验包六入口十分钟实跑 97 次，活动和节点释放均通过，最差完整分钟 P95/P99 为 6.75/11.82 ms。同机无像素读回的黄泥冈与经典驻守交替短测中，私有内存相对热身分别增加 141.7 和 376.2 MiB，两者回落未达门槛，实验包增幅更大。在测试入口进其他模式前清除强引用，私有内存仍增加 238.7 MiB，未达门槛。据此不采用本轮驻留实现。此前 395.7 ms 的黄泥冈峰值没有在原包的复跑中重现，原因未确认。 [Windows 对照收据](../qa/battle_entry_timing_20261116/windows_huangnigang_texture_residency_experiment_c3390bf6.json)


## 2026-11-24 连环马更新候选 Windows 六入口长测

连环马更新候选 6e134685 独立运行六入口 605.8 秒。实际活动 97/97，场景与关键节点释放 97/97。最差完整分钟 P95/P99 为 12.82/29.43 ms，达到十分钟门槛。最长进场绘制间隔 395.7 ms。这次峰值出现在黄泥冈第 13 次整体进场，记录主要落在 HUD 挂载至首个单位和首个单位至场景就绪之间。此前高俅进场超时在本轮未复现。 [Windows 六入口收据](../qa/battle_entry_timing_20261116/windows_candidate_6e134685_mode_soak_600.json)


## 2026-11-24 Windows 连环马投石车绕行与到位

连环马绕行保留未选中投石车的据守和原命令。东侧到位后可一次选中已到车辆并定位。玩家仍决定何时攻营和是否先生擒韩滔。

旧候选从 Steam Build 26752476 来源的十一月旧档复现 H 据守被覆盖。新候选同档隔离复验，途中保存并独立重开，按原路线抵达。四语窄窗、实际点击、擒韩滔后攻营、演义 4/4 和终局旧槽拦截共 68 项通过。行军和结算使用四倍速自动指挥。 [Windows 验收收据](../qa/campaign_cavalry_escort_20261116/windows_lianhuanma_east_artillery_6e134685.json)


## 2026-11-24 Windows 战役选关直接续玩

Windows 候选 990254a9 已验证选关页直接续玩及四语重开说明。正式版来源的大名府旧档在 960×540 隔离窗口两进程通过 65 项检查。新档的暂停重开、结算重打和下一幕流程在 1280×720 独立通过，结算使用受控胜负。 [Windows 验收收据](../qa/battle_entry_timing_20261116/windows_campaign_picker_continue_990254a9.json)


## 2026-11-24 高俅撤船与返港保留原令

PC 任务栏「撤出接应船」只派待令船只，「送刘唐返港」只派待令的原载船。据守、改道和已经在途的船继续执行原命令。只派一艘时直接报实际数量。没有待令船只时显示玩家绑定的停止键。两艘接应船实际到齐并压退官船后才计火攻。

同一份正式 Build 26873421 举火旧档验证了旧版的据守覆盖及修复后的分批撤离。Windows 成品 cb6b808f 以四语窄窗实际点按验证，分开派船，撤离与返港各途中存一次，再经独立进程读回原命令。原载船靠港后刘唐实际上岸。继续以正常付费生产、擒俘和押堂完成演义 4/4，重启后原结算槽正确拦截。六个候选进程合计 122 项通过，四语目录 5,312 项从源表完整重建。 [Windows 高俅验收](../qa/campaign_fire_readiness_20261116/windows_gao_naval_orders_cb6b808f.json)

## 2026-11-24 大名府撤伤员保留原令

PC 任务栏「送伤员出城」只派还未撤出且正在待令的伤员。绕路、据守、原撤离路线和护卫命令均保留。无人待令时提示玩家绑定的停止键。先清开退路，伤员须实际走到城外才能计入撤离。旧成品对照能复现覆盖据守和绕路。

Windows 候选 9e0fe884 从 Steam 正式 Build 26752476 来源的分批撤离旧档继续。在按 960×540 参数启动的隔离窗口里，四语都按实际改键显示 J。先停止石秀，再点按钮发出撤离令。途中再存，独立重启后沿原路线在 20.47 游戏秒走到接应地，自然完成强攻基础胜利，旧槽拦截通过。三个成品续玩进程与受控检查合计 75 项。 [大名府验收收据](../qa/campaign_wounded_selection_20261116/windows_daming_evacuation_preserves_orders_9e0fe884.json)

## 2026-11-24 Windows 八章旧档在地表优化候选上的复验

Windows 候选 9ab33518 逐章继续正式 Build 26873421 来源的八份开局档。通过原菜单续玩和小地图移动，从暂停菜单再存，独立重读时校对原人物、生命、位置、路径、军资、地形和任务。复用同一成品已完成的高俅两进程结果，另重验七章十四进程。八章合计 200 项通过，首代存档和账本逐份 SHA-256 复核一致。 [八章 Windows 续玩收据](../qa/battle_entry_timing_20261116/windows_current_public_26873421_campaign_migration_9ab33518.json)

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

Windows 候选 2656b5f0 在 1280×720 Vulkan Forward+ 一倍速离线运行 601.127 秒。六入口共进退 96 次，实战活动通过 96 次，关键节点释放 96 次。战役进度字节一致。完整分钟最大 P95/P99 为 7.577/12.763 毫秒。十分钟验收未通过。经典驻守 16 次进场的最长停顿为 109.1 毫秒。全轮最长进场绘制间隔为 211.5 毫秒，出现在黄泥冈。另从实际菜单验过 20 波、60 波及随机 1 和 999 波的选项、开战与第一条移动。 [六入口十分钟收据](../qa/battle_entry_timing_20261116/windows_candidate_2656b5f0_mode_soak_600.json)

新旧版八个独立 Windows 进程按两组相反顺序共进行 32 次正常开战和返回。首进最长停顿中位数 198.5 → 149.2 毫秒，重进 134.8 → 91.7 毫秒。点击到首帧中位数首进 387.3 → 377.3 毫秒，重进 164.7 → 160.4 毫秒。隔离离线成品 1280×720 Vulkan Forward+，计时对照两版均为 60 FPS 上限。开发稳定分支采用 2656b5f0 的实现。 [经典驻守首帧与布局对照](../qa/battle_entry_timing_20261116/windows_classic_defense_prepared_map_2656b5f0.json)

Windows 候选 5efd3fb0 以 1280×720 Vulkan Forward+ 一倍速完成 602.211 秒隔离离线运行。六入口进退 96 次，实战活动通过 96 次，关键节点释放 96 次。战役进度字节一致。完整分钟最大 P95/P99 为 10.265/18.805 毫秒，均出现在第 9 分钟。十分钟验收通过。最长进场绘制间隔为 525.9 毫秒，出现在经典驻守。 [六入口十分钟收据](../qa/battle_entry_timing_20261116/windows_candidate_5efd3fb0_mode_soak_600.json)

从「驻守战 → 加载自定义配置」打开实际保存的预设。八个独立 Windows 进程各做一次首进和三次重进，按旧、新、新、旧和新、旧、旧、新轮换。32 次均核对预设、正常开战、移动指令、返回和战役进度。最长停顿中位数首进 238.5 → 214.5 毫秒，重进 139.0 → 128.2 毫秒。点击至首帧中位数首进 441.6 → 427.1 毫秒，重进 171.7 → 160.8 毫秒。首进点击至战场挂载中位数为 198.3 → 209.6 毫秒。首进到首帧的最慢单次由 475.0 变为 519.0 毫秒，挂载前等待仍有波动。 渲染调整进入稳定分支，六入口长测结果已另行记录。 [配置菜单与地形首绘对照](../qa/battle_entry_timing_20261116/windows_custom_defense_terrain_first_draw_5efd3fb0.json)

Windows 候选 49a27a43 以 1280×720 Vulkan Forward+ 一倍速实跑 602.079 秒。六入口 95 次进退，全部通过实战活动、节点释放和战役进度字节核对。最差完整分钟 P95/P99 为 11.048/20.365 毫秒。结束菜单孤立节点 0 个，工作集和私有字节较首轮结束增加 31.4、35.6 MiB。自定义驻守首进仍有一次 469.5 毫秒绘制间隔。

黄泥冈试验为任务和战报的 390 条四语短句复用同次登记中相同模板与参数类型的校验。四语翻译表共 27,416 条键值逐条对照一致，六种异常批次返回相同错误并保持登记的原子性。四个独立 Windows 进程交替跑黄泥冈时，本关定义阶段首进中位数 14.6 → 15.8 毫秒，重进 13.4 → 11.0 毫秒。点击至首帧的中位数分别为 726.6 → 891.6、127.8 → 137.5 毫秒。样本来自带阶段探针的隔离 Windows 离线成品。由于两种条件下首帧耗时都增加，本次保留原实现。 [十分钟验收](../qa/battle_entry_timing_20261116/windows_candidate_49a27a43_mode_soak_600.json) [黄泥冈四进程对照](../qa/battle_entry_timing_20261116/windows_huangnigang_phrase_format_c6f3c895.json)

大名府新增 PC 任务栏「派人开枷」。火号路线从在途档重启后仍由柴进完成开枷，演义 3/3。强攻路线由就近待令枪兵开枷，完成核心营救，演义 0/3。Windows 候选 49a27a43 三次隔离离线进程共 62 项通过。 [Windows 大名府开枷验收](../qa/campaign_coordination_20261116/windows_daming_pc_unlock_49a27a43.json)

江州打倒两名刽子手后，PC 任务栏新增「派人救宋江」「派人救戴宗」。每次点按派一名就近待令友军到对应旗标，仍需到场和完成原解缚过程。已在执行命令、据守或排队的队员保留原指令。重复点击不改令，S 可单独取消并重新派人，右键旗标仍可手动办理。Steam 正式 Build 26873421 的江州开局档在旧候选实战打停行刑后保存。Windows 候选 5935f70f 继续此档，在 960×540 窗口验证四语按钮和两道在途命令。再保存及独立重启后，两人按原路线解缚，实际护送经白龙庙并登船，核心胜利及演义 4/4。先前边打边收队的回合完成核心，因具名好汉伤亡仅得 3/4，后续实跑先清码头再收队。三次通过的隔离离线进程共 51 项，Steam 前台与云存档另验。 [Windows 江州解缚验收](../qa/campaign_pursuit_20261116/windows_jiangzhou_pc_rescue_5935f70f.json)

Windows 候选 dfe197b3 用 Vulkan Forward+ 以 1280×720、一倍速离线运行 601.167 秒。六入口 94 次进退全部有实际战斗活动、释放关键节点并保留进度原值。十分钟验收未通过。第 8 分钟 P95 为 20.701 毫秒，门槛为 16.7 毫秒。第 5 分钟的最高 P99 为 32.161 毫秒，在 33.3 毫秒门槛内。第 8 分钟，正常战斗的 9,549 个绘制间隔中有 843 个超过 16.7 毫秒，慢帧分布在多个入口的对战阶段。工作集和私有字节较首轮结束分别增加 29.8、37.0 MiB，内存回落通过，结束菜单孤立节点为零。 [十分钟验收收据](../qa/battle_entry_timing_20261116/windows_candidate_dfe197b3_mode_soak_600.json)

正式 Build 26873421 和当前 Windows 候选 dfe197b3 各用两个独立进程，七个入口首进和重进共 56 次，均能下令并返回主菜单，战场节点均释放，隔离战役进度字节一致。以每版两次的中位数比较，14 组里 13 组战场首帧更快。黄泥冈首进首帧由 531.1 毫秒降至 445.3 毫秒，自定义驻守首进由 248.5 毫秒增至 262.6 毫秒。候选最长绘制间隔为 248.0 ms，出现在黄泥冈首进，覆盖场景挂载到就绪及首帧绘制。经典驻守首进有一次加载提示到 78.7 ms 才画出。两项分别追查战场初始化与确认后加载提示前的等待。本机隔离离线采样，启动检查就绪后同顺序复测。Steam 登录前台、真人操作体验及当前候选十分钟长测仍待验。 [成品进场收据](../qa/battle_entry_timing_20261116/windows_entry_compare_26873421_dfe197b3.json)

## Windows 快活林两条路线的自然结算

候选 dfe197b3 通过零饮酒 3/4 和四处饮酒 4/4。零饮酒在途重开后由原施恩接店，另一次重启拒绝已结算旧槽。四个隔离进程共 75 项。真人体验、在线奖励和 Steam 云档另验。 [Windows 通关验收](../qa/campaign_counter_window_20261116/windows_kuaihuolin_pc_duel_terminal_dfe197b3.json)

## Windows 快活林开场路线

候选 dfe197b3 从正式 Build 26873421 的开场原档验证了饮一处、改去酒店和跳过全部酒望两路。两次在途保存及独立重开，四语窄窗和停止重下均通过。四个离线进程共 63 项。 [Windows 验收收据](../qa/campaign_counter_window_20261116/windows_kuaihuolin_pc_road_dfe197b3.json)

## Windows 高俅火攻后的整关结算

候选 9289bd84 用同一正式版衍生路线，从返港在途档继续到押堂，在第 581.47 游戏秒结算演义 4/4。三个隔离进程通过 43 项。独立重启拒绝已结算旧槽，本地战果及存档摘要一致。Steam 在线奖励、云存档与真人体验另验。 [Windows 结算验收](../qa/campaign_fire_readiness_20261116/windows_gao_pc_terminal_9289bd84.json)

## Windows 高俅火攻后的撤船与返港

候选 9289bd84 从正式 Build 26873421 的举火原档继续，验过两次从任务栏下令、两段在途保存、独立续玩、实际撤离和原刘唐下船。960×540 两个按钮四语可点。四个离线进程共 70 项通过。真人体验与 Steam 云档另验。 [Windows 验收收据](../qa/campaign_fire_readiness_20261116/windows_gao_pc_naval_retreat_9289bd84.json)

## 经典驻守 30 波跨版本续玩

正式 Build 26873421 的第 1 波档可在 Windows 候选 6164ba82 继续。第 2 波三骑按原计时出阵，再存及独立重开通过。另复验八章开局档。Steam 云档、成就与真人体验另验。 [Windows 续玩验收](../qa/battle_entry_timing_20261116/windows_classic30_public_26873421_migration_6164ba82.json)

## Steam 正式版八章旧档

正式 Build 26873421 的八章开局档均可在 Windows 候选 11118952 继续、移动原部队、再存并独立重开。大名府另有中途乔装档恢复到火号终局的独立验收。 [八章 Windows 验收](../qa/battle_entry_timing_20261116/windows_current_public_26873421_campaign_migration_11118952.json)

## Windows 大名府火号指令

候选 11118952 从正式 Build 26873421 存档继续，通过一键派时迁、按原路续玩、火号夺门和二人撤离。四语窄窗及终局旧槽拦截完成。 [Windows 成品验收](../qa/campaign_coordination_20261116/windows_daming_send_fire_11118952.json)


## 大名府恢复乔装后接回火号路线

Windows 候选 55c580d5 已从乔装恢复档打通火号路线，结算演义 3/3。真人潜入与整章体验待验。 [Windows 成品验收](../qa/campaign_coordination_20261116/windows_daming_cover_to_victory_55c580d5.json)


## Windows 大名府乔装反馈

Windows 候选 55c580d5 核对靠近巡守、暴露后回蔡福家、受阻等候与中途存档，恢复剩余计时后可继续潜入。 [Windows 成品验收](../qa/campaign_coordination_20261116/windows_daming_disguise_55c580d5.json)


## M7 黄泥冈寻路烘焙成品验收

黄泥冈实际菜单出征对照中，首帧中位数 368.62 → 358.61 ms，首条有效移动 480.62 → 481.64 ms。单独烘焙复测 1.72 → 0.31 ms。 [Windows 成品对照](../qa/battle_entry_timing_20261116/windows_compiled_nav_bake_93b2e9bd.json)


## Windows 祝家庄撤离险情

Windows 候选 93b2e9bd 已完成祝家庄撤离提示与续玩验收。用实战旧档布置险情，核对四语紧凑界面和按键定位。险情解除后实际送七人归营并结算。真人首玩与重玩待验。 [Windows 成品验收](../qa/campaign_siege_20261116/windows_zhu_evacuation_danger_93b2e9bd.json)


## Windows 祝家庄接应与偏门定位

祝家庄 PC 任务栏区分孙立赶路和旗标接应。正门已牵制守军时，提示同时说明需要维持压力。偏门可通行后改为「查看 · 偏门」，点击把镜头移到入口，队伍和原命令留在玩家手中。内应开门和器械破偏门都可显示入口。Windows 候选 2f60fd63 的三个隔离进程通过 72 项。孙立在途存档、重启后实际到场接应并开门，开门后再存及独立重启仍可点定位。四语读回和 960×540 定位按钮布局通过。强攻显示入口使用受控状态核对。

另走实战内应路线，在 452.75 游戏秒核心胜利，实际训练下单 51 次，演义 3/3。观察到正门牵制下的接应提示，偏门开后正门尚完整。使用正常经济与队伍指令，四倍速自动执行。首轮内应成功但撤离时迁阵亡，复验采取先清撤路再救人的打法。真人首玩与重玩待验。 [Windows 成品验收](../qa/campaign_siege_20261116/windows_zhu_side_handoff_2f60fd63.json)


## Windows 重开、重打与下一关

Windows 候选 a1bd61b0 的暂停重开、结算重打和下一关复用重新核对后的启动身份。每条入口各实测一次，点击至首帧暂停重开 5.16 → 0.16 秒、结算重打 5.08 → 0.14 秒、下一关 5.13 → 0.34 秒。取消重开仍回到同一局。重开后生成独立的新战斗，原进度未被改写。结算按钮使用受控胜负夹具。缺少预校验来源时原完整校验正常工作。 [实际按钮验收](../qa/battle_entry_timing_20261116/windows_campaign_reentry_a1bd61b0.json)

输入修复候选 48a6082d 的默认 Vulkan 六入口正常速度实跑 606.138 秒。97 次战斗活动及节点释放通过，战役进度字节一致。最差完整分钟 P95/P99 5.909/9.543 ms。工作集和私有字节较首轮结束分别变化 +33.0、+34.2 MiB，十分钟验收通过。前一 Vulkan 样本首轮和结束的私有字节为 1881.3、2041.1 MiB，本轮为 1999.8、2034.0 MiB。两轮结束读数接近，增量差异主要来自首轮基线。 [十分钟验收收据](../qa/battle_entry_timing_20261116/windows_candidate_48a6082d_mode_soak_600.json)


## Windows 战场点选使用事件位置

黄泥冈旧包收到实际左键事件时，战场读取了另一处即时指针位置，未选中点击目标。桌面战场现在用每个按键事件带来的位置处理左键按下和抬起，右键沿用同样的坐标换算。Windows 候选 48a6082d 在 1280×720 和 960×540 隔离窗口，用单击选中开场武将并直接右键下令。两种尺寸的 Shift 加选、再次点击移除、双击、拖框选择和 A 加左键攻击移动均通过。候选另走通六入口 12 次进出、实际战斗活动和节点释放，进度字节一致。测试包含窗口内事件和受控站位，实体键鼠体验另验。 [原生输入验收](../qa/battle_entry_timing_20261116/windows_pc_left_click_event_position_48a6082d.json)


## Windows 编队镜头与进场内存对照

PC 双按数字编队键现在把镜头对准当前选中的队员。驻军和已撤离成员不会把镜头拉走。没有可选队员时镜头留在原地。驻军出塔后可以用原编队键重新选中。同一窗口内按键夹具在旧包复现三个镜头偏差，Windows 候选 7e775856 通过对应检查。候选另走通六入口 12 次进出及现场活动，战役进度字节一致。 [原生编队复测](../qa/battle_entry_timing_20261116/windows_pc_control_group_camera_7e775856.json)

在候选 9c2b299d 的三个独立 Vulkan 短测中，保持高俅关先开、黄泥冈随后。现行画面在高俅首局观察到一批 8 个 32 MiB 私有提交区。切回梁山旧路径后，这批地址最早出现在切到黄泥冈的采样窗。同时切回黄泥冈旧路径，仍在这一交接时间窗看到 8 个。这两组对照包含画面和布局差异，采样无法区分退出原战场和挂载下一战场的先后归属。三组的 36 次进出、战斗活动、节点释放和档案检查通过。 [Vulkan 场景对照](../qa/battle_entry_timing_20261116/windows_candidate_9c2b299d_layout_vulkan_memory.json)


## Windows D3D12 对照与八章旧档复验

同一 Windows 候选 9c2b299d 改由 D3D12 Forward+ 在隔离桌面按原门槛实跑 606.744 秒。六入口 97 次进出，节点释放 97 次，实际战斗活动 97 次。战役进度字节一致。最差完整分钟 P95/P99 为 7.503/11.859 ms。工作集和私有字节较首轮结束分别变化 +35.5、+32.9 MiB，通过原十分钟门槛。最长进场绘制间隔 248.6 ms。结果来自这台 RTX 4060 Laptop GPU，游戏默认渲染设置仍为 Vulkan Forward+。 [D3D12 长测收据](../qa/battle_entry_timing_20261116/windows_candidate_9c2b299d_d3d12_mode_soak_600.json)

同一候选用默认 Vulkan Forward+ 离线读取正式 Build 26752476 的八章原始开局存档。每章从主菜单继续，在暂停菜单保存退出，再用独立进程继续第 2 代存档。第 6 关另用受控战败验证终局写入和再启动拒绝旧槽。合计 18 个渲染进程通过，原有 8 份存档与 8 份运行账本的初始记录字节一致。初次隔离运行遇到着色器缓存目录创建错误，缩短验收临时目录后从原件重跑。本项覆盖本机离线续玩，Steam 云档和真人操作另验。 [八章旧档收据](../qa/battle_entry_timing_20261116/windows_candidate_9c2b299d_legacy_26752476.json)

同机另用默认 Vulkan 将梁山布景加载、像素校验和实际进场分开采样。在菜单用原生产逻辑加载、校验 15 张布景贴图，再走六入口原流程。菜单、预读后、校验后、高俅首进前后采样的 32 MiB 私有提交区数量依次为 20、19、19、19、27。高俅首进前后出现 8 个新地址，8 个在最后一场战斗中采样仍有提交。这次短测把持久增量缩小到实际高俅进场附近。采样无法判定具体分配模块。 [Vulkan 分段采样](../qa/battle_entry_timing_20261116/windows_candidate_9c2b299d_vulkan_scenery_memory.json)

## Windows 默认渲染长测与内存定位

最新 Windows 候选 9c2b299d 用默认 Vulkan Forward+ 在隔离桌面以 1280×720、一倍速实跑 600.9 秒。六入口 96 次进出，实际战斗活动 96 次，关键节点释放 96 次。战役进度字节一致。最差完整分钟的 P95/P99 为 7.43/10.90 ms。工作集和私有字节分别较首轮结束增加 161.2、159.8 MiB。工作集和私有字节均超过 128 MiB 回收门槛，十分钟验收未通过。最长单次进场绘制间隔 213.4 ms。 [十分钟验收收据](../qa/battle_entry_timing_20261116/windows_candidate_9c2b299d_mode_soak_600.json)

使用同一 Windows 成品 f6d0dbf5 做了 8 个隔离进程对照。每次六入口运行至少 70 秒，高俅按两种顺序排在第一或第六。每次都执行开战、实际战斗活动和返回菜单。高俅首局观察到的 32 MiB 私有提交区数，Vulkan 四个条件分别为 8、8、8、8，D3D12 Forward+ 和 OpenGL Compatibility 四个条件为 0、0、0、0。Vulkan 的四个条件覆盖两种进场顺序、关闭 4× MSAA 和将渲染设备的传输缓冲上限调至 32 MiB。改变抗锯齿或缓冲上限后，32 MiB 私有提交区仍出现。兼容渲染器明确报告当前不支持 2D MSAA。采样来自 RTX 4060 Laptop GPU 这台 Windows 电脑。结果定位到 Vulkan 路径与高俅首次进场的组合，具体分配模块和回收时机仍待确认。两种单参数变体为本机诊断。前次 f6d0dbf5 未通过的十分钟内存验收记录继续有效。 [渲染内存对照](../qa/battle_entry_timing_20261116/windows_candidate_f6d0dbf5_renderer_memory_split.json)

## Windows 信息抽屉与键鼠提示

战斗中在信息抽屉勾选「在主界面显示操作提示」，收起抽屉后会立即显示键鼠提示。再次打开抽屉会隐藏提示，关闭开关后收起仍保持隐藏。Windows 候选 9c2b299d 从原主菜单进入黄泥冈，在 960×540、1280×720、1920×1080 隔离窗口各验证简中、繁中、英语、日语。十二组提示均显示在窗口内，文本与当前语言和键位匹配。六入口短测 15 次进出均通过，战役进度字节一致。 [验收收据](../qa/battle_entry_timing_20261116/windows_keyboard_help_after_drawer_9c2b299d.json)

## Windows 六入口十分钟复测

Windows 开发候选 f6d0dbf5 用 Vulkan Forward+ 1280×720 实跑 606.4 秒，六入口共进出 97 次。战斗活动 97/97，关键节点释放 97/97。十分钟验收未通过。工作集和私有字节各增加 162.6 MiB，超过 128 MiB 回收门槛。完整分钟中最高 P95/P99 为 6.19/8.58 ms。战役进度字节一致，结束菜单节点 74 个，孤立节点 0 个。最长进场绘制间隔为 226.3 ms，出现在经典驻守。测试使用隔离 Windows 离线档案。 [逐分钟收据](../qa/battle_entry_timing_20261116/windows_candidate_f6d0dbf5_mode_soak_600.json)

107.1 秒短测对同一成品采样了 119 次。第一次挂载高俅战场时，在同一个约一秒的采样区间出现 8 个各 32 MiB 的私有提交区，短测最后一次采样仍全部存在。两次长短测的首轮基线相差约 135 MiB，结束时私有字节分别为 2039 和 2024 MiB。分配归属和可回收性仍待验证。 [内存分段收据](../qa/battle_entry_timing_20261116/windows_candidate_f6d0dbf5_memory_step.json)

## Windows 黄泥冈战场挂载与地面图集

原场景的独立成品对照，直接出征每版四轮，点击到首帧 397.6 → 356.5 ms，到首个移动指令 519.9 → 455.6 ms，最长绘制间隔 214.1 → 186.2 ms。音乐就绪后每版两轮，点击到首帧 371.7 → 353.3 ms，到首个移动指令 505.2 → 472.6 ms，最长绘制间隔 211.8 → 180.5 ms。以上均报告中位数。Windows 开发候选 f6d0dbf5 采用这项调整。 图集尚在后台读取时触发退出，进程返回 0，战场未挂入，战役进度保持一致。六入口短测 94.8 秒，15 次进出均通过，进度文件校验一致。测试使用隔离桌面的 Windows 离线成品。 [Windows 验收收据](../qa/battle_entry_timing_20261116/windows_ground_atlas_attach_f6d0dbf5.json)

## Windows 黄泥冈地表预读复测

可操作菜单后直接出征首帧 395.2 → 380.6 ms，音乐就绪后首帧 421.0 → 393.6 ms。直接出征的首个移动指令 513.9 → 498.1 ms，最长绘制间隔中位数 195.8 → 206.9 ms。候选 e66d5047 采用这两张贴图的提前读取。进场的最长绘制间隔仍需单独处理。六入口短测 15 次及加载途中退出均通过。 [Windows 验收收据](../qa/battle_entry_timing_20261116/windows_startup_surface_prefetch_e66d5047.json)

Windows 地形实验从连续像素数据生成高度图和地表权重图，保留写入着色器的格式。八章和边界夹具完成 72 组高度、136 组地表对照。CPU 高度、插值、岸线保护和 GPU 像素逐字节一致，存档高度段沿用原值。黄泥冈的高度图生成 3.240 → 1.486 ms，自然地表权重 4.475 → 3.876 ms。高俅的高度图生成 6.266 → 2.200 ms。 Windows 实验 8ede7f8d 与现行候选各经四个独立 Vulkan 720p 进程测量。黄泥冈点击出征至首帧的中位数 421.0 → 447.6 ms，最长绘制间隔的中位数 194.7 → 207.5 ms，加载画面至挂载 215.0 → 237.0 ms。等背景音乐就绪后再出征，各两个进程的首帧中位数为 475.4 → 527.8 ms。十二次均正常开战、下达首条移动并返回。六入口短测 15 次，正常开战、战斗活动及关键节点释放通过。黄泥冈和高俅的 Build 26752476 实战旧档各通过继续、再存及独立重启，原档摘要在四个进程后保持一致。两种出征条件的首帧中位数均增加，开发分支继续采用现行候选。出征观察器将主要差异定位在战场挂载前，记录的是渲染帧上请求列表清空的时点。 [地形与成品对照](../qa/battle_entry_timing_20261116/windows_terrain_images_8ede7f8d.json)

Windows 候选 5b4b89ea 的六入口长测通过。602.401 秒内进退 96 次，战斗活动、关键节点释放和战役进度字节检查全部通过。最差完整分钟 P95/P99 为 6.019/10.993 ms。黄泥冈出现一次 213.6 ms 的进场间隔，最大重叠段为 HUD 至首个单位。 [六入口长测](../qa/battle_entry_timing_20261116/windows_candidate_5b4b89ea_mode_soak_600.json)

祝家庄 PC 任务栏新增「派孙立去偏门」。只发孙立本人，正门队伍、选择和镜头保持。道路受阻时保留原指令，重复点击保留在途路线，可用停止或改令接管。孙立要实际到场并完成原接应时间，军队随后由玩家指挥进入。候选 5b4b89ea 完整跑通北矿、断援、正门佯攻、按钮派令、偏门入庄并获胜。本局在时迁归营后收军，演义 2/3。另在两个 Windows 进程实点按钮、暂停保存与继续，保存前后同一孙立、原路点和命令摘要一致，从北侧就位后实际续走开门。原营直接出发的对照中，孙立被守军击杀。 [祝家庄验收收据](../qa/campaign_siege_20261116/windows_zhu_side_dispatch_5b4b89ea.json)

Build 26873421 对照 Windows 候选 5b4b89ea，每包两个独立进程、Vulkan Forward+ 720p。黄泥冈点击至战场首帧中位数 416.5 → 389.2 ms，点击至加载画面 14.1 → 10.8 ms，最长单次绘制间隔的中位数 222.6 → 198.7 ms。四次均完成原出征、首条移动及回菜单，战役进度字节一致。四个样本用于整包对照。 [黄泥冈成品对照](../qa/battle_entry_timing_20261116/windows_nav_entry_compare_5b4b89ea.json)

战场创建时按地图行合并同类地形，批量设置水陆寻路的通行状态和移动权重。Windows 同进程对照覆盖八章和一张离散压力图。144 次新建及同尺寸重烘焙的五套网格逐格一致，包含建筑临时阻挡的复位。八章首次烘焙中位数降幅为 78.9%–85.4%，黄泥冈从 3.321 ms 降至 0.540 ms。驻守寻路 955 项通过，源码在 Vulkan 窗口走完六种入口共 9 次，正常开战和关键节点释放均通过。进场首帧耗时仍需用成品对照。 [寻路对照与入口短测](../qa/battle_entry_timing_20261116/windows_map_bake_row_spans_20261124.json)

正式 Build 26873421 的高俅水战以默认 Vulkan Forward+、1440×900、标准特效和一倍速跑满十分钟。三波水陆交战均触发，付费排产 18 艘战船，13 项完整性检查通过。P95/P99 为 9.565/11.929 ms，达到 16.7/33.3 ms 门槛。最长一帧 98.793 ms，第 8 分钟有 42 帧超过 33.3 ms。 [正式版水战收据](../qa/campaign_sustained_performance_20261116/windows_published_26873421_default_water_600.json)

同一正式 Build 26873421 还通过上一正式 Build 26752476 的八章开战初期旧档继续、再存和独立重启。18 个原生进程退出 0，16 份原槽及账本文件摘要一致。野猪林以受控败局提交终局后，旧槽被拒绝。 [八章旧档收据](../qa/battle_entry_timing_20261116/windows_published_26873421_legacy_matrix.json)

2026-11-24 正式 Build 26873421 离线原生六入口长测通过。1280×720 Vulkan Forward+ 隔离桌面运行 604.766 秒，96 次进出均有实际战斗活动并释放关键节点。战役进度字节一致，结束菜单 74 个节点、无孤立节点。最差完整分钟 P95/P99 为 14.501/31.088 ms。黄泥冈仍有 215.6 ms 的单次进场绘制间隔。 [十分钟收据](../qa/battle_entry_timing_20261116/windows_published_26873421_mode_soak_600.json)

Steam Windows 正式 Build 26873421 已核验。发行来源 `ee9f29f5`，七文件完整干净下载，原生隔离启动通过。四语补丁说明已公开。 [发布与验收](STEAM_UPDATE_20261124.md)

黄泥冈 Windows 开场后台准备七张商客头像。对白按场上人物的外观直接取图，省掉随后会被覆盖的吴用普通头像。本版成品不再读入那张 1.63 MiB 的导入纹理。开场三页、七名好汉的头像路径与原版一致。 同机四次普通菜单出征中，点击至战场首帧中位数 505 → 490 毫秒，每版两次。进程启动至主菜单可操作的中位数为 7.31 → 7.80 秒。确认减少一次读取，整体耗时仍需更多样本。 六种菜单入口各首进和重进一次，12 次均能开战、下达首条移动并返回。祝家庄和高俅等开场共核对 26 页实际头像或占位。Steam 前台、云档和十分钟帧时另验。 [开场读取与进场数据](../qa/battle_entry_timing_20261116/windows_opening_portrait_entry_ee9f29f5.json)

黄泥冈 PC 任务栏可点「送待令空车去装货」。每辆待令空车前往自己的装车点。已在路上、改道或正在据守的车辆保持原命令。可用 S 停止，随后重新下令。到场才装货，出冈与最后集合仍各由玩家决定。

正式 Build 26752476 的酒计实战档有七辆空车，其中一辆已驶向装车点。Windows 候选 42604585 从主菜单继续。960×540 四语下，一次点击派出四辆待令车，原装货令、改道和据守均保留。之后停止三辆并重新下令，在途从暂停菜单保存退出。独立重启继续原七条路线，七车实际装货，再下令出冈并集合，运出十一担，演义 4/4。四个隔离离线进程共 87 项通过，含终局旧档拦截。真人试玩和此候选的 Steam 前台与云档待验。 [Windows 空车装货验收](../qa/campaign_transport_groups_20261116/windows_empty_cart_dispatch_42604585.json)

Windows 拆包候选 104ae848 与内嵌候选 fb368b0f 用八个隔离原生进程复测同一黄泥冈出征。菜单就绪即出征时，点击至战场首帧中位数 467 → 564 毫秒，加载提示至挂载 223 → 301 毫秒。等八首背景音乐就绪后再出征，分别为 432 → 477 和 219 → 256 毫秒。每种条件两次，首个加载提示均约 14 毫秒。额外等待主要集中在场景挂载前，复测尚不足以区分数据读取、资源解码与线程调度。 [出征分段对照](../qa/battle_entry_timing_20261116/windows_split_sortie_phase_control_104ae848.json)

Windows 拆包候选 104ae848 在 1280×720 Vulkan Forward+ 隔离原生窗口以一倍速切换六入口，实跑 603.751 秒。95 次均通过正常开战、实际战斗活动和关键节点释放，战役进度字节一致。结束菜单节点 74 个、孤立节点 0 个。工作集和私有字节较首轮结束分别增加 43.2、49.3 MiB，均在现有回收阈值内。第 3 分钟 P95/P99 达到 18.803/46.758 毫秒，超过 16.7/33.3 毫秒门槛，十分钟帧时验收未通过。全部进场中最长绘制间隔出现在高俅，为 286.4 毫秒，其中与地图节点至 HUD 阶段重叠 135.8 毫秒。 [六入口原生长测](../qa/battle_entry_timing_20261116/windows_mode_soak_600_104ae848.json)

Windows 离线试玩候选 104ae848 已由干净解包启动。本机四次隔离对照中，主菜单可操作中位数从 10.80 秒降至 7.49 秒，点击出征到战场首帧从 429 毫秒增至 584 毫秒。 正式 Build 26752476 的连环马旧档可在候选版继续。投石车南路指令、S 停止、右键改道、途中再存与独立进程续玩均通过，实战演义达成 4/4。 Steam 前台、云档、其他模式进场和真人试玩仍待用此候选验收。 [Windows 拆包验收](../qa/battle_entry_timing_20261116/windows_split_payload_and_resume_104ae848.json)

Windows 候选 fb368b0f 先绘制菜单，再在后台合成曲目和转换 PCM。按旧包、新包、新包、旧包运行四个离线成品进程，首张进度画面中位数 11.15 → 9.67 秒，主菜单可操作中位数 12.68 → 11.06 秒。新版首张菜单画面已绘制后 302–304 毫秒开始播放首曲。普通战役开战切换战曲，回菜单恢复经营曲。8 首固定种子音轨 PCM 数据逐字节一致，首曲合成期间退出亦通过。 [Windows 启动与音频验收](../qa/battle_entry_timing_20261116/windows_startup_music_and_pack_fb368b0f.json)

以正式版、候选、候选、正式版的顺序运行四个独立 Windows 进程。在共用的系统文件缓存下，进程启动到首次画出进度提示与主菜单可操作的中位数分别为 9533.1/9207.9 和 10838.1/10495.9 ms，进程启动到黄泥冈出征按钮显示为 10866.6/10522.4 ms。点击出征到画出加载提示、战场首帧、首次下令画出分别为 15.3/14.3、407.4/392.0、521.8/498.0 ms。四次实际点进正常战役，通过游戏选兵接口选中单位后均能用右键移动，隔离战役进度字节一致。 本机 Steam 安装的清单和六个文件摘要与 Build 26752476 一致。本次启动计时从游戏进程创建开始，使用原主场景和隔离离线档，读对白时间和 Steam 客户端前台体验另验。 [启动与出征收据](../qa/battle_entry_timing_20261116/windows_fresh_process_startup_bf99bd12.json)

Windows 候选 `bf99bd12` 实跑 602.669 秒，六入口 96 次进出。战斗活动 96/96，关键节点释放 96/96，战役进度字节一致。最差完整分钟 P95/P99 6.071/8.297 ms。十分钟验收未通过，原因保留在收据。结束菜单节点 74 个，较首轮结束 +0 个。孤立节点 0 个。工作集和私有字节分别较首轮结束 +172.9、+174.1 MiB。高俅直接进场共 16 次，重进首帧中位数 257.2 ms，进场最长绘制间隔 172.4 ms。该次场景挂载到就绪用 101.8 ms。六入口最大进场绘制间隔 340.6 ms，出现在黄泥冈，其中与「地图节点至 HUD」阶段重叠 88.3 ms。在隔离 Windows 离线窗口按一倍速进场。Steam 前台与真人体验待验。 [十分钟成品收据](../qa/battle_entry_timing_20261116/windows_mode_soak_600_bf99bd12.json)

大破连环马击溃十二骑后，展开任务栏即可点「投石车绕南侧」。选中投石车时派选中的，未选时派空闲的。投石车沿南缘到敌营东边，玩家可用 S 停止、右键改道，并自行决定抓韩滔与攻营的先后。

用正式 Build 26752476 在普通战役里生成十二骑已破的本地存档。Windows 候选 bf99bd12 从该档继续，验过 960×540 四语按钮、保留现有命令、S 停止、右键改道、在途保存及独立进程恢复。两辆投石车在续玩后用 132.67 游戏秒沿南缘到位。步军随后生擒韩滔，明确下达攻城令后击破大营，自然通关并达成演义 4/4。五个隔离原生成品进程共 104 项通过。 按钮测试用一倍速，实战用加速自动下令。真人体验和 Steam 云档待验。 [Windows 验收收据](../qa/campaign_cavalry_escort_20261116/windows_lianhuanma_southern_siege_bf99bd12.json)

Windows 离线候选 1ccb8af6 从正常菜单开始新局，实际走完引骑、撤步和徐宁与钩镰手的近身合击，在 32.55 游戏秒完成教场后保存。独立重启原样读回军资、十二骑身份与两路计时。守住中军后逐骑记录先破阵再击溃，韩滔被擒，官军大营被毁，呼延灼退走。808.55 游戏秒通关，演义 4/4，中军剩 1500 生命。三进程共 37 项通过，终局旧档被拦截，存档和已入账的战果摘要一致。 使用隔离 Windows 自动指挥，真人体验和 Steam 云档待验。 [Windows 验收收据](../qa/campaign_cavalry_escort_20261116/windows_lianhuanma_all_four_seals_1ccb8af6.json)

高俅、经典驻守和自定义驻守先显示加载画面，再用原像素校验逐批处理预读布景。同机四个原生进程对照中，高俅首次进场最长绘制间隔的中位数由 297.4 ms 变为 219.8 ms，场景挂载至就绪由 200.3 ms 变为 130.0 ms。点击到战场首帧由 422.7 ms 变为 420.5 ms。 六种普通入口各首进、重进，两版合计 48 次均可下令和返回，战斗场景释放，战役进度字节一致。经典驻守与自定义驻守另从独立进程首进和重进。高俅与两种驻守的布景、阴影和地表签名一致。高俅和自定义驻守在校验途中退出时均未挂入战场，恢复原 144 FPS 上限。 [Windows 进场验收](../qa/battle_entry_timing_20261116/windows_liangshan_loading_calibration_1ccb8af6.json)

快活林打赢后，PC 任务栏可点「让施恩接店」直接交割，也可以先点「让武松说清条件」，谈妥后再接店。到旗标后仍需现场办理，可手动停止或改道。 从正式 Build 26752476 真实打赢蒋门神后的旧档继续。Windows 候选 `94629f93` 的 960×540 窗口四语操作通过，谈完派施恩途中保存并独立重启，原路到场结算演义 2/4。同一旧档另一份直接接店，演义 1/4。五个隔离进程共 97 项通过。 真人首玩与新版 Steam 云档待验。 [Windows 验收收据](../qa/campaign_counter_window_20261116/windows_shop_handover_94629f93.json)

按正式版、候选、候选、正式版顺序运行四个独立 Windows 进程。六个入口各首进和重进一次，共 48 次。自定义驻守首进显示加载反馈的时间从 165.7 ms 降至 12.0 ms。最长单次进场绘制间隔在正式版和候选均出现在高俅首进，分别为 338.6 和 233.5 ms。祝家庄的两版首进首帧中位数分别为 349.4 和 355.1 ms。 [Windows 进场对照](../qa/battle_entry_timing_20261116/windows_release_compare_201c2c5f.json)

江州救下宋江、戴宗后，PC 任务栏可点「送获救者登船」。二人各走向自己的旗标，护卫继续原有指令。撤离途中仍可停止、改道或先走白龙庙。两人上船后由玩家决定何时开船。 候选 `201c2c5f` 从正式 Build 26752476 实战生成的双人登船前旧档继续。960×540 窗口点击一次后保存，独立重启按原路径完成登船，另下令撤回燕顺及开船，演义 4/4。再次继续时拒绝终局旧档。五个隔离进程共 73 项通过。 真人首玩与本候选 Steam 云档待验。 [Windows 验收收据](../qa/campaign_pursuit_20261116/windows_jiang_boarding_201c2c5f.json)

Windows 候选 `cf173596` 的经典驻守已自动完整运行 30 波，标准 1 倍速，三次真实保存和独立恢复以及末波胜利、两次终局旧档拒绝通过。Steam 在线与真人体验待验。 [Windows 验收收据](../qa/classic30_continue_20260909/windows_full_cf173596.json)

Windows 候选 `cf173596` 简化同局再保存。野猪林正式版旧档续玩后在歇脚途中用一次点击保存，仍保留原人物、行进状态和本局存档身份。 [Windows 验收收据](../qa/battle_entry_timing_20261116/windows_same_checkpoint_resave_cf173596.json)

Windows 候选 `42f13534` 新增野猪林护送的两项任务命令。实包验证正式版救人后的旧档、960×540 显示、四语按钮、停止、再保存及原路径恢复。Steam 前台和真人首玩待验。 [Windows 验收收据](../qa/campaign_escort_arrival_20261116/windows_escort_shortcuts_42f13534.json)

Windows 候选 `a8ba93b8` 复用地面图集。黄泥冈新旧包对照的重进首帧中位数由 250.98 ms 降至 230.45 ms。新包六入口混跑 603.7 秒，共 96 次进出，内存回收与帧时达标。Steam 前台计时和真人体验待验。 [Windows 验收收据](../qa/battle_entry_timing_20261116/windows_ground_overlay_atlas_a8ba93b8.json)

Windows 候选 913ee3ec 使用六入口原顺序混跑 604.6 秒，共 96 次进出。战斗活动、关键节点释放和战役进度字节检查通过。最差完整分钟 P95/P99 为 6.7/11.9 ms。按现有十分钟验收阈值通过。1v1 共 16 次，最长进场绘制间隔 88.5 ms。历史峰值仍待复现定位。

本次六入口最长进场间隔为黄泥冈 413.0 ms，其中最大一段在地图节点到 HUD，覆盖 129.1 ms。这一局点击后 2.1 ms 画出加载提示，835.1 ms 画出战场首帧。信号用于观察时间边界。该间隔周边的 636 ms 采样窗口中，机器总 CPU 利用率约 85%，窗口也包含卡顿前后的活动。Steam 前台实测待验。 [Windows 混合入口分段收据](../qa/battle_entry_timing_20261116/windows_mixed_entry_phases_913ee3ec.json)

Windows 候选 913ee3ec 补验黄泥冈强夺。吴用在实战中倒下，原第 2 车带两担落地。暂停保存并独立重启后，晁盖接回同一辆重车，公孙胜为第 3 车装货。任务栏点一次后两车各到原交付点，随后完成七车十一担并收拢幸存者，基础胜利、演义 0/4，终局旧档拦截通过。三个隔离 Windows 进程共 47 项。使用已有离线试玩包，真人体验和本候选 Steam 云档待验。 [Windows 强夺接力验收](../qa/campaign_transport_groups_20261116/windows_force_relay_dispatch_913ee3ec.json)

黄泥冈 PC 任务栏可点「送已装货的车出冈」，一次给待令货车下达各自的交付命令。车到旗标后仍要完成原交付，已在途的车保留原命令。玩家可随时停下和改道；取车、装货和最后集合仍按原规则办理。

从正式 Build 26752476 的酒计实战旧档继续。原有七辆车已装货，晁盖已在推第一辆车。候选 913ee3ec 点一次派出其余六辆，保留点在旗标边缘的原命令；旧档恢复默认滚动位置时，960×540 任务栏首次展开已完整显示按钮。途中保存重启后，七条独立命令照常把十一担交完，再由玩家令八人集合，正常结算演义 4/4。四个隔离 Windows 进程共 78 项通过。真人体验和当前候选 Steam 云档待验。 [Windows 黄泥冈验收](../qa/campaign_transport_groups_20261116/windows_loaded_cart_dispatch_913ee3ec.json)

大名府解枷且南门打开后，PC 任务面板可点「送伤员出城」。只向仍待撤且未在撤离途中的原伤员下达行军令。南门或接应地有可见守军时提示派战友清路。护卫命令、选区和镜头保持，玩家可手动改道。两人实际抵达且前营守住才结算。

正式 Build 26752476 的实际强攻旧档已撤出卢俊义。Windows 候选 5256f8d3 在 960×540 的任务栏点一次，让石秀向接应地行军。途中保存并用独立进程续玩，石秀沿原命令在 20.27 游戏秒抵达，基础胜利、演义 0/3，旧档拒绝重复结算。四个实战阶段共 56 项通过。另有 19 项原生受控检查，覆盖门未开、可见守军、部分伤员可达、停止后再下令。真人体验和当前候选 Steam 云档待验。 [Windows 大名府验收](../qa/campaign_wounded_selection_20261116/windows_daming_evacuation_5256f8d3.json)

Windows 候选 91ab70df 已用公开下载的 Build 26752476 从普通选关菜单在八章各生成一份开战初期存档。新版逐章继续、再存、独立重启，原第 1 代槽与运行账本的字节保留。野猪林另以受控失败提交原运行终局，重启后拒绝继续该旧槽。共 26 个隔离 Windows 进程退出 0。

本地试玩 ZIP 同时包含六个发行文件、启动器和试玩说明。干净解压和启动器短检通过。野猪林用同一离线启动参数经两个隔离实窗完成选关、移动、保存退出、重启续玩，原移动路径接着执行，共 51 项通过。 本批覆盖开战初期旧档及隔离离线运行。真人首玩、重玩、当前候选的 Steam 奖励和云档，以及实体键鼠和剪贴板另行验收。 [本地试玩与八章兼容收据](../qa/battle_entry_timing_20261116/windows_playtest_and_legacy_26752476_91ab70df.json)

江州完成码头收队且宋江、戴宗已登船后，PC 任务栏可点「撤回岸上好汉」。只向仍在岸上且尚未返程的可指挥好汉下令。码头有可见官军时提示先清开登船点。到场仍按原登船条件处理，出航由玩家决定。 Windows 候选 91ab70df 从正式版实战衍生的旧档继续。原五名好汉已登船，燕顺在岸上。点击一次给燕顺下令，在途保存。独立进程恢复原行军，燕顺实际抵达并登船。玩家另点击出航，演义 4/4，重复打开旧槽被拦截。三个隔离离线进程共 37 项通过。 [Windows 成品验收](../qa/campaign_pursuit_20261116/windows_jiang_return_party_91ab70df.json)

Windows 候选 a7529752 在隔离桌面针对经典 1v1 连续进出 25 次，全部完成开战、实际敌军下令及返回，战役进度字节一致。重进最长绘制间隔的中位数为 71.9 ms，全批最大为 111.0 ms。本次单模式复测未再出现 400 ms 以上的间隔，六入口混跑中出现的 463.2 ms 峰值仍需定位。 [1v1 进场记录](../qa/battle_entry_timing_20261116/windows_1v1_entry_followup_a7529752.json)

祝家庄攻破大营并解救伤员后，PC 任务栏可点「送伤员回前营」。快捷命令只派尚未归营且尚未在归营途中的伤员，玩家可手动停止或改令。 Windows 隔离源码场景通过 21 项定向检查，覆盖 960×540 四语布局、重复点击、手动停止、原路线行军及实际抵达后的演义判定。检查通过任务按钮的生产信号触发，使用受控战场状态。

Windows 候选 a7529752 从正式版实战衍生的前营旧档继续。原时迁已到，点击一次派回其余六人，在途正常保存。独立重启恢复原命令与路径，六人走回前营，再由宋江收军。七人全返演义单次本地结算，旧槽拒绝重复结算。三个隔离离线进程共 44 项通过。 [Windows 成品验收](../qa/campaign_siege_20261116/windows_zhu_wounded_return_a7529752.json) [定向检查](../qa/campaign_siege_20261116/README.md#pc-一键送伤员回前营)

Windows 候选 `f6eab724` 实跑 607.780 秒，六入口 95 次进出。战斗活动 95/95，关键节点释放 95/95，战役进度字节一致。最差完整分钟 P95/P99 13.506/27.810 ms。十分钟验收通过。1v1 的最长进场绘制间隔为 463.2 ms，单次峰值继续跟踪。结束菜单节点 74 个，较首轮结束 +0 个。孤立节点 0 个。工作集和私有字节分别较首轮结束 +31.8、+36.6 MiB。高俅直接进场共 15 次，重进首帧中位数 292.2 ms，进场最长绘制间隔 290.6 ms。该次场景挂载到就绪用 183.7 ms。在隔离 Windows 离线窗口按一倍速直接进场。同机同期运行祝家庄短时源码检查和下一候选导出。实体操作、真人感受和 Steam 前台待验。 [十分钟成品收据](../qa/battle_entry_timing_20261116/windows_mode_soak_600_f6eab724.json)

高俅上岸后，PC 任务栏可点击「押送高俅回堂」。附近最近的一名空闲岸军与高俅同行，走快了会等高俅跟上。高俅可穿过同阵营人群，岸军不必移开让路。没有空闲岸军时定位高俅并提示如何叫人，正在据守的部队保留原命令。玩家仍可手动选人指挥。 Windows 候选 f6eab724 读入上一候选从正式 Build 26752476 实战产生的登岸等待档，保留原俘虏、火攻与登岸事件。在 960×540 的任务栏以鼠标事件下达一次押送，保存退出。独立重启后原押送队按原命令穿过码头友军并抵达忠义堂，完成演义 4/4。四语按钮、无空闲护卫提示、重复点击、单次结算和旧槽拦截均通过。三个隔离离线进程共 61 项通过，真人试玩及本候选 Steam 云档待验。 [Windows 验收收据](../qa/campaign_fire_readiness_20261116/windows_gao_one_click_escort_f6eab724.json)

高俅上岸后失去岸军护卫会原地等候并保留原行军命令。地面战斗单位赶到后继续原路线，驻扎中的士兵不计入护卫。查看高俅可读当前等待或可押送状态。 Windows 候选 bbe6fc01 从正式 Build 26752476 的备火档继续，实际完成举火、撤离、接俘与登岸。用正常指令让护卫先离开，单独向高俅下达押堂命令，等待 3.2 游戏秒后暂停保存。独立重启读回原俘虏、地点与原路径，只给岸军下令返回，高俅继续原命令抵达忠义堂，结算演义 4/4。四语提示、本地单次结算及旧槽拦截均通过。三个隔离离线进程共 64 项通过，真人试玩和新版 Steam 云档待验。 [Windows 验收收据](../qa/campaign_fire_readiness_20261116/windows_gao_shore_escort_bbe6fc01.json)

连环马在营破后让仍在待命的原甲马沿原路线出击。查看可见大营会提示留兵守中军，战报显示对应路线实际由营破触发。按时出击的骑队、已出击部队及原断援收益沿用各自规则。 正式 Build 26752476 实际经营、双路断援和绕侧攻营，在 249.87 游戏秒攻破大营。南路原骑仍在等待并正常写档。候选 dbff5ccd 从普通菜单读入原档，恢复战斗后 0.133 游戏秒观察到原待命骑队出击。再保存和独立重启后继续按正常指令击溃十二骑，基本胜利、演义 2/4，四语战报与旧槽拦截通过。四个隔离离线进程合计 69 项，真人键鼠与新版 Steam 云档待验。 [Windows 验收收据](../qa/campaign_cavalry_escort_20261116/windows_lianhuanma_camp_fall_dbff5ccd.json)

祝家庄解救伤员后新增「选中 · 尚未归营伤员」。大营被攻破后，顶栏显示归营与阵亡人数。时迁回营时，任务区分可以先收军、七人全返已达成和已有伤亡三种情况。 正式 Build 26752476 沿偏门路线经营、断援、破营救出原七人，460.68 游戏秒在时迁已回营、其余六人未回营时保存。候选 e336e5ee 从普通菜单读入旧档，在滚动过任务栏后再存，独立重启返回 PRESENTATION_LAYOUT_TIMEOUT。修订候选 025ef7ad 读取同一档，恢复原 347 像素滚动位置，再存、独立重读、四语提示和选择均通过。用实际指令送回六人后由宋江收军，结算演义 3/3，旧槽拦截通过。五个成功的隔离离线进程合计 96 项通过。真实 Steam 云档和真人首玩待验。 [Windows 验收收据](../qa/campaign_siege_20261116/windows_evacuate_camp_025ef7ad.json)

江州办理码头收队后，任务栏新增「选中 · 岸上好汉」，只选仍留在岸上且可指挥的原队员。「查看 · 岸上好汉」用于定位，由玩家另下撤回命令。可选队员全部登船后，选择按钮变灰。 正式 Build 26752476 实跑到宋江、戴宗及 5 名好汉登船，燕顺留岸并保存退出。Windows 候选 f47fb1e0 读回原档，恢复战斗后补齐一个新按钮，再保存并独立重读。简繁中、英文和日文的按钮、悬停说明与人数提示通过。随后实际下令让燕顺归队，演义 4/4，旧槽拦截通过。四个隔离离线进程共 62 项通过。自动战斗以四倍速进行，真人键鼠和新版 Steam 云档待验。 [Windows 验收收据](../qa/campaign_pursuit_20261116/windows_jiangzhou_shore_selection_f47fb1e0.json)

Windows 候选 `cbf5fd2c` 在驻守选关和非空的自定义配置页显示 120 ms 后，每帧最多校验一张梁山贴图。页面切换时收取在途请求，已校验的贴图复用原缓存。经典驻守选关停留约 820 ms 后点击，首次挂载到就绪中位数 174.9 → 108.9 ms，点击到战场首帧 303.9 → 252.6 ms，每版两个独立进程。选关等待阶段最长绘制间隔 18.1 → 20.9 ms。直接出征、预取中返回、预取中进入自定义配置、空配置和重开选关均通过。22 次驻守进场的地表、布景位置、脚点和阴影数据一致。六入口 12 次进出释放，另复验高俅卡片提前校验。样本来自隔离 Windows 离线窗口。上次长测的 499 ms 经典驻守长帧尚未复现，当前证据覆盖提前校验与同机首进对照。 [Windows 预校验收据](../qa/battle_entry_timing_20261116/windows_defense_scenery_preview_cbf5fd2c.json)

Windows 候选 `7ea5b5d3` 实跑 604.218 秒，六入口 96 次进出。战斗活动 96/96，关键节点释放 96/96，隔离档案未写入战役进度。最差完整分钟 P95/P99 7.988/13.760 ms。十分钟验收通过。结束菜单节点 74 个，较首轮结束 +0 个。孤立节点 0 个。工作集和私有字节分别较首轮结束 +40.8、+44.4 MiB。高俅直接进场共 16 次，重进首帧中位数 259.4 ms，进场最长绘制间隔 165.2 ms。该次场景挂载到就绪用 98.6 ms。本轮最大间隔出现在经典驻守的第十次进入，为 499.5 ms，其中场景挂载到就绪 382.1 ms。经典驻守其余 15 次的最大间隔为 211.4 ms。在隔离 Windows 离线窗口按一倍速运行。条件为直接进场，实体操作、真人感受和 Steam 前台待验。 [十分钟成品收据](../qa/battle_entry_timing_20261116/windows_mode_soak_600_7ea5b5d3.json)

Windows 候选 `7ea5b5d3` 在高俅出征按钮连续悬停或聚焦 120 ms 后，使用既有校验器和缓存，每个绘制间隔最多处理一张贴图。持续聚焦约 820 ms 后点击，首次挂载到就绪中位数 214.2 → 141.3 ms，点击到战场首帧 377.1 → 279.6 ms。每版两个独立进程。黄泥冈原有 15 项开场预读也通过短焦点、就绪返回和请求中返回。22 次高俅进场的地表权重、静态布景位置、脚点、纹理及地面阴影摘要一致。新版六入口另有 12 次进出，均完成首条移动和战斗节点释放。样本来自隔离 Windows 离线窗口。Steam 前台、物理键鼠与长时内存回落另验。 [Windows 对照收据](../qa/battle_entry_timing_20261116/windows_gao_scenery_calibration_preview_7ea5b5d3.json)

成品隔离包六入口共 48 次进出，均完成首条移动和战斗节点释放。新候选高俅点击到首帧 177.6–314.0 ms，最长绘制间隔 269.5 ms。首轮旧包同时有一次离线旧档复验。当前证据只确认技能初始化提速，整段进场仍需单独对照。正式 Build `26752476` 的高俅备火档经正常菜单续玩、再保存和独立进程重读。原一代档与账本文件指纹一致，每次读回的 468 项技能特效字段与旧算法相同。本轮为 Windows 候选包隔离离线验收，Steam 前台与此候选的长时内存回落待验。 [Windows 验收收据](../qa/battle_entry_timing_20261116/windows_skill_visual_initialization_58cbcdb5.json)

本地成品包对照中，自定义驻守确认到加载提示的中位数 163.0 → 10.8 ms，到战场首帧 335.5 → 189.0 ms。六入口共 48 次进出，均发出首条移动令并释放战斗节点，未写入战役进度。新版最大帧间隔 234.1 ms，出现在高俅。测试在隔离 Windows 窗口离线进行。候选包未提交 Steam，正式客户端前台实测仍待补。 [原生进场收据](../qa/battle_entry_timing_20261116/windows_custom_config_decode_83f62108.json)

连环马查看可见辎重营时会说明断援的实际效果。原骑尚未出击且仍在场，毁营会停止补军并推迟冲锋 45 秒。已经出击的骑队照常作战。原骑提前全歼时，后拆营只停止补军，战报记录原骑未出击即被歼灭。北路或南路已断援时，任务改为提示布阵。四语、窄窗和三种断援情形的源码定向共 23 项。

Windows 候选 `d08f639b` 用普通指令在游戏 54.68、102.88 秒分别首次观察到北、南营被毁。两路原骑推迟至 195、315 秒出击，十二骑仍在。保存并独立重启后，原队伍、军资、倒计时、任务和存档字节读回一致。继续实际守住两路，从侧翼用投石车攻下大营，结算四语均列出实际延迟。三个隔离离线进程共 44 项通过，包括单次本地结算及终局旧档拦截。普通指令由自动化以四倍速执行，真人体验待验。 [Windows 连环马验收](../qa/campaign_cavalry_escort_20261116/windows_lianhuanma_supply_d08f639b.json)

黄泥冈旧版在七车十一担运完后，将右键西冈口集合误当成「先行收队」。酒计实跑时白胜仍距出口 590 像素，战役已结束并丢失全员生还。新版把先行收队旗标移到西冈口西侧。顶栏显示已到人数，任务可选中尚未到达的幸存者，由玩家另下移动令。源码实际酒计路线 29 项通过。

Windows 候选 `e384d66c` 用正常入口在七人到齐时保存。独立重启后从任务栏只选中白胜，右键集合，八人齐到，演义 4/4。另用正式 Build 26752476 生成七人到齐的旧档。新版读回只迁移未办理的收队旗标，原人物、车货、位置和存档文件校验一致。明确右键新收队旗标，取得基础胜利、演义 3/4。两路共 130 项从成品包通过，含四语人数、单次本地结算与旧槽拦截。均为隔离离线、四倍速自动指挥，真人试玩待验。 [Windows 黄泥冈验收](../qa/campaign_transport_groups_20261116/windows_huangnigang_rally_e384d66c.json)

快活林在破绽中按实际技能和距离更新顶栏、任务栏。鸳鸯脚就绪时优先提示出脚。鸳鸯脚冷却时可改用就绪的迎面直拳。桌面提示读取玩家的实际快捷键。旧提示在破绽剩 1.1 秒、鸳鸯脚还需 9 秒冷却时仍要求出脚。新版四语、英文 960×540 实窗和改键定向共 36 项通过。

Windows 候选 `de57f0e8` 从实际战役菜单直接挑战蒋门神。鸳鸯脚在破绽内命中后保存退出，重启读回同一破绽和直拳提示，继续用直拳命中，最终由施恩收回酒店，演义 2/4。三个隔离离线进程共 48 项通过，本地结算一次，旧槽拦截通过。实战使用四倍速自动指挥，真人首玩与 Steam 环境待验。 [Windows 快活林验收](../qa/campaign_counter_window_20261116/windows_kuaihuolin_counter_de57f0e8.json)

大名府火号到期后，任务栏继续按现场提示带队人、同伴、可见守军或右键夺门，并保留强攻选项。Windows 候选 `83087bd5` 用普通指令守满 90 秒，在南门仍关闭时保存退出。重启后重新组织接应，夺下完整南门、开枷，两人撤出，演义 3/3。共 73 项通过。

旧候选 `94d1e9a6` 在追兵警报刚出现时拒绝写档，返回 `LIT_CELLS`。大名府、江州和高俅的脚本揭雾时间统一用存档所需的数值类型。新候选 `83087bd5` 在原追兵倒计时仍有 15 秒、揭雾刚写入时，从暂停菜单保存。独立重启原样读回，完成两人撤离和演义 3/3。两次续玩、四语结算、单次本地入账及旧槽拦截共 74 项通过，源码定向另通过 56 项，江州与高俅开战时的揭雾共 11 项。使用隔离离线档案、四倍速自动指挥。真人体验和此候选的 Steam 云档待验。 [Windows 火号路线验收](../qa/campaign_coordination_20261116/windows_daming_fire_signal_83087bd5.json)

在相同 Windows 候选 `d05dcc60` 上，两次独立复跑高俅前 365 秒。默认 Vulkan Forward+、1440×900、固定镜头、标准特效和一倍速。原十分钟记录的前 365 秒共 461 帧超过 33.3 ms。逐帧分段复跑为 0 帧，最长 30.205 ms。沿用原游戏采样、只在进程外记录 Windows CPU 计数的复跑为 0 帧，最长 26.817 ms。

原第 4、5 分钟有 241 个超过 33.3 ms 的帧，两次复跑分别为 0、0 个。两次分别与原记录对齐 369、370 个逐秒战况，状态全部一致。两场均覆盖前两波、付费排产 11 艘战船及 13 项完整性检查。本次未取得能和主线程 CPU 时间配对的长帧，仍无法归因到调度、脚本或绘制。 [两次独立复跑收据](../qa/campaign_sustained_performance_20261116/windows_water_vulkan_reproduction_365_d05dcc60.json)

Windows 本地试玩包 `94d1e9a6` 可通过「PC试玩」启动器进行普通战役存档和续玩。新版启动参数跳过 Steam 连接，使用正常玩家的本地存读入口。P01、P02、P03 各有独立档案。

野猪林用两个隔离实窗进程完成选关、开战、首条移动、保存退出和主菜单继续，共 51 项通过。自动测试使用窗口消息，未使用物理键鼠。六文件 ZIP 干净解压与启动器短检通过。真人试玩记录待补。 [离线试玩包收据](../qa/battle_entry_timing_20261116/windows_playtest_package_94d1e9a6.json)

Windows 候选 `d05dcc60` 的高俅十分钟水战以默认 Vulkan Forward+、1440×900、标准特效、固定海岸镜头和一倍速运行。600.000 秒、92,214 帧，P95/P99 为 15.671/26.134 ms，达到路线图帧时分位数门槛 16.7/33.3 ms。超过 33.3 ms 的帧有 462 个，最长 253.255 ms。实际模拟推进 598.6 秒。第 4、5 分钟共出现 241 个超过 33.3 ms 的帧，最后 3 分钟为 0 个。慢帧尖峰仍待定位。

实际发生三波水陆攻防，正常付费排产 18 艘战船，13 项完整性检查通过。与前次同渲染器和脚本的样本对齐 603 个逐秒状态，其中 0 个不同。隔离离线样本使用原速度和真实付费生产，关闭垂直同步并开启视口计时。真人镜头操作和其他设备另验。 [默认渲染器性能收据](../qa/campaign_sustained_performance_20261116/windows_water_default_renderer_600_d05dcc60.json)

高俅关双船撤离后，任务继续显示刘唐返港。只有实际载他的船会显示返港提示并认领旗标。点火前是备火小船，点火后换阮小二船。刘唐上岸后，任务回到当时的舰队或开局目标。火攻失败仍可用普通舰队迎敌，并用原载船送回刘唐。第三批战事继续优先显示主战目标。

隔离 Windows 候选 `d05dcc60` 共 66 项通过。两个保存点分别在点火后和张顺接俘后。重启后原阮小二船仍是唯一可办理返港任务的船，实战撤离时显示返港，刘唐下船后清除提示。556.02 游戏秒完成 4/4，四语结算通过，旧槽无法再次结算。开局受阻的源码定向检查 22 项通过，正常下令让原船返港并读回开局目标。正式 Build 26752476 的备火旧档另外通过 23 项。读取保持原档字节，旗标只接受载人的备火小船，原刘唐可正常返港。候选使用离线隔离档案与四倍速自动指挥。真人体验与 Steam 云档待验。 [Windows 验收收据](../qa/campaign_fire_readiness_20261116/windows_gao_return_guidance_d05dcc60.json)

Windows 本地试玩包 6aa9d230 覆盖野猪林首条操作顶栏、四语实窗和首次指令前后续玩。六个文件干净解压与隔离启动通过。 [新版试玩包](../qa/battle_entry_timing_20261116/windows_playtest_package_6aa9d230.json)

Windows 本地试玩包 64965098 已校验并启动，包含祝家庄佯攻提示与当前正式版旧档兼容修复。用 Build 26752476 的同一祝家庄中途档完成继续、再保存和独立重启，原战斗身份保留。 [本地候选收据](../qa/battle_entry_timing_20261116/windows_candidate_64965098.json)

Steam Windows 正式版为 Build 26752476。本机客户端安装的六个文件已按大小和 SHA-256 与正式下载比对。此构建的 P01、P02、P03 离线试玩入口已准备，独立 QA 档案的启动短检通过。实体键鼠、系统剪贴板以及三位首次玩家与两次不同路线的重玩还待记录。 [Windows 正式版后验收](../qa/battle_entry_timing_20261116/windows_post_release_26752476.json)

## 先前版本记录

Windows 正式版已更新到 Build 26735223，四语公告已公开并逐项回读。服务器隔离下载六文件和后台启动已通过。本机客户端启动受云同步失败阻挡，真人及 Android 真机验收继续待办。 [本批记录](STEAM_UPDATE_20261118.md)

Windows 候选已上传为 Build 26735223，正式上线确认被 Escape 中断。public 回读仍为 26719792，四语公告及客户端下载验收待续。 [本批记录](STEAM_UPDATE_20261118.md)

Android 触控验收 APK 已为 492e6437 打包。Android ARM64、API 24 起；桌面仅验证 APK 资源、签名和触控布局挂载。手机和平板均待验。 [Android 本地验收包收据](../qa/android_controls_performance_20260925/android_touch_candidate_492e6437.json)

492e6437 的本地试玩材料已准备。待录入三名首次体验、至少两次不同计划重玩、八章真人记录和 Android 手机、平板触控结果。 [本地试玩短检](../qa/battle_entry_timing_20261116/windows_playtest_launcher_492e6437.json)

快活林修复后，八章及随机驻守在当前 Windows 候选进入战斗并返回菜单。原生 EXE 短检、候选哈希和真人待验范围已更新。 [新版进场验证](../qa/battle_entry_timing_20261116/README.md#windows-修复候选的发版短检)

快活林发行包保存拒绝场景元数据的问题已修复并导出 Windows 492e6437，实际存读档及四语结算通过；黄泥冈原重车接力在 fa4084ff 编译包通过。 [Windows 续玩记录](../qa/campaign_short_player_continue_20261117/README.md#windows-短篇续玩和快活林修复)

连环马北路出击后在 Windows 候选 fa4084ff 保存；重启后恢复两路局势，打完原战斗并核对四语结算和旧槽拒绝。 [连环马续玩收据](../qa/campaign_cavalry_escort_20261116/player_continue/windows_candidate_fa4084ff.json)

江州白龙庙路线在 Windows 候选 fa4084ff 保存一名乘员已登船的进度，恢复后另一名乘员与六名好汉登船，开船结算四项演义。 [江州续玩收据](../qa/campaign_pursuit_20261116/player_continue/windows_candidate_fa4084ff.json)

高俅关在 Windows 候选 fa4084ff 的实际水陆战中完成接俘保存、原船上岸、押抵忠义堂及四项演义结算。新进程拒绝已结算旧槽。 [高俅关续玩收据](../qa/campaign_fire_readiness_20261116/player_continue/windows_candidate_fa4084ff.json)

大名府强攻线用 Windows 候选 fa4084ff 在三个独立进程闭合中途保存、原任务继续、四语通关与旧槽拒绝。真实 Steam 客户端和真人体验待验。 [大名府续玩收据](../qa/campaign_wounded_selection_20261116/player_continue/windows_candidate_fa4084ff.json)

Windows 候选 fa4084ff 的高俅关标准特效正常速度实测 600.007 秒、67,536 帧，P95 14.707 ms、P99 17.135 ms，达到路线图 P95 ≤ 16.7 ms、P99 ≤ 33.3 ms 的门槛。 完整真人体验、其他设备和 Steam 客户端待验。 [十分钟帧时收据](../qa/campaign_sustained_performance_20261116/windows_pack_fa4084ff.json)

八章的四语本局战果已并入本地 Windows 候选 fa4084ff，实际结算界面通过 66 项编译包检查。真人验收和 Steam 正式版部署待办。 [本地候选验证](../qa/battle_entry_localization_20261116/windows_campaign_candidate_fa4084ff.json)

八章战役均已实现路线结算。野猪林、黄泥冈、快活林核对了部分撤出、部分交货和酒店尚未交还等实际结算显示，待并入整合 Windows 候选。 [短篇战果检查](../qa/battle_entry_localization_20261116/README.md#三章短篇的结算战果)

江州和高俅关均有路线战果。江州验证了会合后开船，高俅核对火攻已完成或放弃、收兵时已上岸或已押堂的差异。待合入下一份 Windows 候选。 [江州与高俅战果](../qa/battle_entry_localization_20261116/README.md#江州与高俅的路线结算)

大名府结算增加南门、牢院、追兵及两名伤员的结果。可分别看清火号接应与强攻、乔装通过或强开牢院，以及分批撤离时已撤与阵亡的区别。四语定向通过，待合入 Windows 候选。 [大名府路线战果](../qa/campaign_wounded_selection_20261116/README.md#大名府结算的路线战果)

连环马结算能对照北路与南路的断援时机及战果。混合断援、余骑、协同破阵和擒将结果通过四语定向检查。待合入 Windows 候选。 [两路战果](../qa/campaign_cavalry_escort_20261116/README.md#连环马的两路结算战果)

当前 Windows 本地候选 `04c8876b` 已包含祝家庄战果和战役任务栏的读档布局修复。内应路线自然通关与四语战果、野猪林独立保存和继续均通过。真人试玩、线上 Steam 客户端和设备待验。 [整合候选收据](../qa/campaign_siege_20261116/windows_campaign_candidate_04c8876b.json)

祝家庄的结算页增加北矿、断援和两道入口的战果。玩家可以在重玩时对照外营出击次数，并看清偏门是强攻还是由孙立打开。四语定向验证通过，待合入新 Windows 候选。 [战果核对](../qa/campaign_siege_20261116/README.md#祝家庄结算的路线战果)

修复了战役读档挂载时对拉伸控件重复写尺寸的问题。野猪林正常保存、继续及通关，任务栏滚动位置、按钮状态和跨语言布局通过组件校验。新 Windows 包待整合。 [读档布局收据](../qa/campaign_short_player_continue_20261117/native_entry_geometry.json)

当前 Windows 候选 `5acd8be2` 完成原生离线启动、黄泥冈原头像及进退场、八章续玩准入、四语及野猪林三进程续战。Steam 客户端、设备和真人体验待验。 [候选收据](../qa/battle_entry_timing_20261116/windows_candidate_5acd8be2.json)

黄泥冈首屏英雄栏已提前准备七组商贩头像。源码冷进场首帧后的停顿 420 → 8 ms，原头像和对白通过验证。新 Windows 包及 Steam 客户端测量待验。 [黄泥冈首屏头像](../qa/battle_entry_timing_20261116/README.md#黄泥冈首屏头像后台读取)

本地 Windows 候选 4cc25919 含祝家庄角色和布景后台读取。同一编译包三次正常开战与返回，祝家庄从就绪到渲染提交约 65 ms，完整进场约 394 ms。真人体验、设备和实际 Steam 客户端待验。 [候选收据](../qa/battle_entry_timing_20261116/windows_candidate_4cc25919.json)

祝家庄已在加载时准备祠堂和六组地饰。七组资源在摆放前可用，原布景纹理与返回流程通过。源码测点的布景摆放减少约 128 ms，整段冷启动需在新 Windows 包测量。 [祝家庄布景](../qa/battle_entry_timing_20261116/README.md#祝家庄开场布景贴图后台读取)

祝家庄开场角色帧已改为加载期间后台读取。Windows 源码对照中，就绪至渲染提交约 308 → 75 ms，最长绘制间隔约 612 → 404 ms。战场挂载仍是该样本的主要一段停顿，新发行包与 Steam 客户端待验。 [祝家庄首帧](../qa/battle_entry_timing_20261116/README.md#祝家庄开场角色帧后台读取)

祝家庄地表遮罩同图构建中位缩短约 20 ms，八章的遮罩字节与原算法一致。进场首轮绘制停顿和 Steam 客户端计时待验。[记录](../qa/battle_entry_timing_20261116/README.md#地表遮罩硬边复用)

整合候选 `413b95bb` 连续模式切换和返回通过。祝家庄仍可见加载动画停顿，独立分段显示战场挂载就绪用时约 247 ms，就绪至下一次绘制约 278 ms。[连续切换与分段](../qa/battle_entry_timing_20261116/README.md#windows-整合候选连续切换)

Windows 整合候选 `413b95bb` 含八章玩家续玩、随机驻守反馈优化和最近四关四语修正。实际编译包已确认对应准入、资源和定向进场。真人及设备验收、Steam 客户端实测与上线待开发收尾。[收据](../qa/battle_entry_timing_20261116/windows_candidate_413b95bb.json)

大名府乔装、断援、分批撤离及失败结算的相关战报通过四语切换检查。待下一份 Windows 候选整合验证。[验证](../qa/battle_entry_localization_20261116/README.md#大名府战报四语)

江州救下与登船旗标、救援战报，高俅举火旗标和两种收兵结局已通过四语即时切换检查。[验证](../qa/battle_entry_localization_20261116/README.md#江州与高俅界面四语)

连环马两路集结、冲锋与断援消息现支持战报四语切换，断援文案可从结算原始条目按当前语言渲染。Steam 上传待开发收尾。[验证](../qa/campaign_cavalry_escort_20261116/README.md#两路战报四语)

随机驻守开战的首帧卡顿已定位到偏好事务。新 Windows 候选 `e5bf9414` 把事务放到加载首帧后，定向实测反馈约 21 ms，进入战场约 0.52 秒。正式 Steam 客户端下载版仍待验证。[验收](../qa/battle_entry_timing_20261116/windows_candidate_e5bf9414.json)

包含八章续玩的 Windows 本地候选 `72952e43` 已封装。原生启动、编译包准入、野猪林实际续玩和两条菜单进场已验证。正常速度真人体验、Steam 客户端与设备验收待完成。[收据](../qa/battle_entry_timing_20261116/windows_candidate_72952e43.json)

开发源码已为八章接入玩家战役续玩。本轮野猪林、黄泥冈和快活林分别验证歇脚途中、重车落地及反击窗口的保存、重启恢复和结算。Steam 上传待开发收尾。[验证](../qa/campaign_short_player_continue_20261117/README.md)

江州在开发源码接入玩家续玩。白龙庙会合后保存，从主菜单继续并带原队伍登船，四项演义保留。Steam 上传待开发收尾。[验证](../qa/campaign_pursuit_20261116/README.md#江州玩家续玩)

高俅在开发源码加入玩家续玩。接俘后存档，重启仍由原船运送，继续交接和押堂后正常写入四项演义。Steam 上传待开发收尾。[验证](../qa/campaign_fire_readiness_20261116/README.md#高俅玩家续玩)

大名府已在开发源码接入玩家战役续玩。分批撤离后从主菜单读回，成功护送剩余伤员并结算，随后拦截旧档。Steam 上传等开发收尾。[证据范围](../qa/campaign_wounded_selection_20261116/README.md#大名府玩家续玩)

连环马已在开发源码开放玩家续玩。北路出击后的存档在独立进程恢复，并打完后半场；正常结算后旧档拦截通过。正式上传待开发收尾。[验证范围](../qa/campaign_cavalry_escort_20261116/README.md#连环马玩家续玩)

Windows 本地候选 `6906f075` 完成随机波次的偏好写入和进场。发行编译包的单样本开战至首帧为 0.51 秒。实际 Steam 客户端待验。[随机波次开战对照](../qa/battle_entry_timing_20261116/README.md#随机波次偏好保存与进场)

本地 Windows 成品候选 `a51c3453` 已封装。同一编译包在编辑器宿主中一次复用安装校验，祝家庄首帧为 0.69 秒。实际 Steam 客户端计时与奖励待验。[Windows 结算候选回执](../qa/campaign_siege_20261116/settlement_integration/windows_candidate_a51c3453.json)

战役结算恢复、离线历史加载、延迟发布及故障页退出已合入开发源码。在 Windows 源码环境通过实际菜单与模拟 SDK 定向；成品包、真机与实际 Steam 统计待验。[战役结算源码整合](../qa/campaign_siege_20261116/README.md#战役结算源码整合)

独立候选已验证祝家庄历史成绩离线加载与延迟统计就绪。测试使用模拟 Steam SDK，实际客户端资格和奖励待验。[历史 Steam 结算的离线启动](../qa/campaign_siege_20261116/README.md#历史-steam-结算的离线启动)

独立结算候选完成祝家庄受控中断、启动补写和再启复查。合入发布来源前仍需核对 Steam 账号可用和不可用时的启动、玩家续玩及奖励。[结算中断候选复验](../qa/campaign_siege_20261116/README.md#现行版本的结算中断候选)

本地 Windows 续玩候选 `2115c08f` 已封装。原生离线启动和同一编译包的两进程祝家庄保存、读取均通过。实际 Steam 客户端资格与奖励待验。[Windows 续玩候选回执](../qa/campaign_siege_20261116/player_continue/windows_candidate_2115c08f.json)

祝家庄在 Windows Steam 候选源码中接入玩家续玩。隔离测试替代平台开关，走玩家保存和继续事务。实际 Steam 客户端和统计奖励待验。[祝家庄玩家续玩入口](../qa/campaign_siege_20261116/README.md#祝家庄玩家续玩入口)

祝家庄在保留史诗驻守六人偏好时已能保存退出并独立读回。此项使用隔离入口，正式战役续玩待候选验收。[从史诗驻守返回后的战役续玩](../qa/campaign_siege_20261116/README.md#从史诗驻守返回后的战役续玩)

祝家庄的采金、接应孙立和伤员撤离已补触屏提示。桌面触屏预览中通过实际采集指令、旗标开门和七人行军指令。[祝家庄触屏操作](../qa/campaign_siege_20261116/README.md#前营采金接应与撤离的触屏提示)

连环马教场查看栏按引骑、后撤、两人近身和合击推进。在 Windows 触屏预览中，实际合击完成教场，正式甲马显示轻点下钩。[教场阶段与触屏下钩](../qa/campaign_cavalry_escort_20261116/README.md#教场阶段与触屏下钩)

大名府火号后区分接应人数不足和南门仍有守军。夺门、开枷和伤员撤离提示支持触屏。[大名府夺门与开枷提示](../qa/campaign_coordination_20261116/README.md#火号后的夺门与开枷提示)

高俅查看栏可提示先到火点、等连船或等接应船。两艘接应船编组时能轻点被船压住的撤离旗标。[高俅举火与双船撤离](../qa/campaign_fire_readiness_20261116/README.md#触屏举火与双船撤离)

江州伤员查看栏可提前提示看得见的登船点威胁，登船受阻明确要求清开后重下指令。触屏解缚提示已更新。[江州登船提示](../qa/campaign_pursuit_20261116/README.md#登船点危险提示与触屏指令)

野猪林拦棍和护送、黄泥冈「下一步」及快活林破绽文案已对齐触屏和键鼠。桌面预览定向通过。Android 实机及更新包待验。[三个短篇的任务提示](../qa/battle_entry_timing_20261116/README.md#三个短篇的任务提示)

触屏任务栏可提示选人后轻点旗标。野猪林修复拦棍旗标被囚犯选取抢占，桌面触屏预览实际完成拦棍。手机和平板仍待实测。[触屏任务旗标](../qa/battle_entry_timing_20261116/README.md#触屏任务旗标与提示)

Windows 本地候选 `455f2c62` 已封装，原生 EXE 离线启动及黄泥冈、快活林、大名府直达短测通过。同一个编译包运行七种菜单入口，八次开战及返回，点击至战场首帧 0.57–1.02 秒。Steam 下载版前台仍待验。[Windows 战役小修候选](../qa/battle_entry_timing_20261116/README.md#windows-战役小修候选)

黄泥冈实战掉落重车后可在隔离环境继续。读档保留仍在交战的押队与待接旗标，原车接力后七车十一担通关。26 项检查通过。[黄泥冈重车落地后续玩](../qa/campaign_transport_groups_20261116/README.md#实战重车落地后续玩)

黄泥冈已修复重车叠旗时右键打车。吴用实战载货阵亡后，晁盖接力并交付原车，最终七车十一担通关。13 项定向通过。[黄泥冈载货伤亡实战](../qa/campaign_transport_groups_20261116/README.md#载货途中被击倒与原车接力)

黄泥冈顶栏新增待接重车数，空手七星可一键优先定位有资格接手的原车。接手后导航指向出冈。22 项定向通过。[黄泥冈掉车定位](../qa/campaign_transport_groups_20261116/README.md#重车掉落后的定位)

野猪林强救在林冲解缚途中保存后，可接续照伤并由原四人直接出林。17 项隔离菜单检查通过。[野猪林强救解缚续玩](../qa/campaign_escort_arrival_20261116/README.md#提前强救解缚途中续玩)

野猪林北路在途中保存后可沿原指令完成歇脚，随后四人出林，演义 3/3。证据来自隔离的菜单流程。[野猪林歇脚途中续玩](../qa/campaign_escort_arrival_20261116/README.md#歇脚途中保存与续玩)

快活林已修正鸳鸯脚冷却提示，并在隔离菜单验证读档后利用原破绽反击，完成酒路演义 4/4。[快活林反击续玩](../qa/campaign_counter_window_20261116/README.md#酒路反击窗口续玩)

黄泥冈强夺后接力装货已通过独立续玩。读档保留第 4 车、晁盖及已交付进度，完成剩余三车，以七车十一担通关。[黄泥冈续玩](../qa/campaign_transport_groups_20261116/README.md#强夺装货接力后续玩)

高俅张顺接俘后已验证隔离续玩。存档保留随船载俘和收兵资格，读档后原船靠岸，完成演义 4/4。[押俘续玩](../qa/campaign_fire_readiness_20261116/README.md#张顺接俘后续玩)

高俅内港举火后的隔离续玩已走通。读档保留火区、三批出发标志和原载船，之后完成两船撤离、刘唐返港及基础通关。[高俅续玩](../qa/campaign_fire_readiness_20261116/README.md#内港举火后续玩)

大名府强攻路线已修复分批撤离时无法存档。隔离菜单读档后能单独选中还在城里的石秀，完成撤离并通关。正式包公开入口待验。[大名府强攻续玩](../qa/campaign_wounded_selection_20261116/README.md#强攻后分批撤离续玩)

大名府举火路线已在隔离环境验证夺门后续玩，读档保留追兵倒计时、原伤员及前营，两人撤出后获演义 3/3。[大名府举火续玩](../qa/campaign_wounded_selection_20261116/README.md#举火夺门后续玩)

Windows 正式分支为 Build `26719792`，四语公告已公开。本机 Steam 已安装，下载版前台验证待完成。[发行记录](STEAM_UPDATE_20261117.md)

江州白龙庙在任务栏可查看谁还没到。修复显示定位按钮时无法存档的问题。隔离环境独立保存与读档后，八人登船，演义 4/4。公开续玩入口、发行包和真人体验待验。[江州会合后续玩](../qa/campaign_pursuit_20261116/README.md#白龙庙会合后续玩)

Windows 源码版在继续读取时保持画面更新，隔离双进程通过 19 项。最新正式候选尚未包含该源码修改，Steam 线上进场待实测。[继续读取验证](../qa/battle_entry_timing_20261116/README.md#继续上次战斗后台校验)

使用 `d645e44f` 封装。Windows 原生 EXE 离线启动通过。编译包实际运行六种入口、四语和六次正常返回，祝家庄可定位可采矿点，黄泥冈原存档文字可按当前语言显示接力报告。Steam 下载与前台验证待验。[本地 Windows 候选](../qa/battle_entry_timing_20261116/README.md#windows-含矿点与接力补译的候选)

现行祝家庄续玩菜单与原结算恢复模块已在独立候选完成冷导入。终局落盘后中断的本地进度补写通过，复启无重复结算。公开入口和发行包仍待验。[终局恢复候选](../qa/campaign_siege_20261116/README.md#终局恢复候选)

祝家庄隔离菜单的保存退出和独立继续已通过，确认沿用原前营、经济及任务。前次胜利的本地进度实际保留演义 3/3，并解锁下一章。公开续玩、发行包和奖励重试仍待验。[菜单续玩与进度](../qa/campaign_siege_20261116/README.md#菜单续玩与本地进度回读)

祝家庄内应线的实战撤离续玩已在源码的内部事务通过。首存和再存都有两枚未落地弹道，恢复保留原七人及任务。七人归营，演义 3/3，旧档被拒绝。公开续玩、发行包和真人体验仍待验。[祝家庄实战撤离续玩](../qa/campaign_siege_20261116/README.md#实战撤离续玩)

祝家庄新增前营可采金矿定位。玩家能在纯强攻缺金时找到工人较少的矿点，再自行调配工人。真人首通、不同计划重玩和完整恢复仍待验。[祝家庄前营金矿](../qa/campaign_siege_20261116/README.md#前营金矿定位)

黄泥冈伤亡和空车、载重车掉落报告支持在缓存清空后按当前语言显示。定向复核四语，载重途中自然战斗伤亡和完整恢复仍待验。[黄泥冈接力文案](../qa/campaign_transport_groups_20261116/README.md#伤亡接力报告四语)

使用 `d8085327` 封装。原生 EXE 离线启动通过，同一编译包验证了三关战役与三种自由模式，四语加载、六次返回和运行身份一致性均通过。实测高俅首批预警和两个定位、祝家庄外营查看与迷雾约束，完整词库摘要与构建输入一致。Steam 前台验证仍待完成。[最新 Windows 候选](../qa/battle_entry_timing_20261116/README.md#windows-战役提示整合候选)

祝家庄查看可见外营、北矿守军、正门和偏门时，面板给出断援、占矿、护械或接应的下一步。孙立到场或阵亡会更新偏门建议。四语定向通过，真人首通仍待验。[祝家庄侦察查看](../qa/campaign_siege_20261116/README.md#侦察后查看打法)

高俅三批在出发前约 25 秒各提示一次。首批提示岸船互援，第二批提示备火和接应，第三批提示判断座船及护航位置。火攻失去条件、座船先停时自动提示续战。任务栏新增东山关与内港定位。定向验证通过，未重跑整关。[高俅三批预警与定位](../qa/campaign_flagship_escort_20261116/README.md#开战前预警与两线定位)

高俅两艘接应船在 368.73 游戏秒安全撤离，随后阮小二原载船在 586.40 秒的采样前遭官船击沉。忠义堂正常支付 175 金、34 木重新集结刘唐。最终基础收兵，火攻演义保留，本局演义 3/4。9 项通过。完整恢复和真人体验待验。[高俅撤离后失船实跑](../qa/campaign_naval_recovery_20261116/README.md#两船安全撤离后失船)

使用 `d05b01d0` 封装。离线原生启动通过，四语、四类模式和黄泥冈重进由同一编译包验证。黄泥冈首次启动前七套站姿进入缓存，重进复用，六次均可回菜单。游戏内光标使用 CPU 图像。Steam 前台验证仍待完成。[最新 Windows 候选](../qa/battle_entry_timing_20261116/README.md#windows-黄泥冈首帧优化发行候选)

Windows 黄泥冈加载时后台读取七名好汉的东南向站姿。定点冷进对照从场景就绪到首帧 267.31 → 69.23 ms。七套站姿在安装前已缓存，重进直接复用。最新 Steam 候选仍待重新封装。[黄泥冈首帧分段](../qa/battle_entry_timing_20261116/README.md#黄泥冈首帧站姿后台读取)

Windows 战场光标直接使用 CPU 图像。Vulkan 定向对照中，黄泥冈首次光标阶段 31.04 → 22.51 ms，重进 15.27 → 5.35 ms。竞技场也有下降，七种光标像素一致。战场首次渲染仍待单独定位。[进场分段与光标回读](../qa/battle_entry_timing_20261116/README.md#windows-进场分段与光标)

使用 `7341bd27` 封装，实际运行输入与长测的 `88e03a75` 相同。离线原生启动通过，四语、四入口及高俅重进由同一编译包验证。默认加载上限 72 FPS，既有 45 FPS 上限保留。五次正常返回。Steam 前台验证仍待完成。[最新 Windows 候选](../qa/battle_entry_timing_20261116/README.md#windows-含-72-fps-加载上限的候选)

Windows 72 FPS 批次完成 30 分钟验收。实跑 1808.448 秒，109 次进出，关键节点释放 109/109。最差一分钟 P95 14.123 ms、P99 14.371 ms。旧工具把冷启动读数计入内存趋势。修正后从预热快照起算，原数据回放显示私有内存增加 64.41 MiB，低于 128 MiB 门槛。保留实跑原判定。[72 FPS 长测结果](../qa/battle_entry_timing_20261116/README.md#windows-72-fps-模式切换三十分钟)

Windows 加载动画 P95 经定向对照从 17.070 降至 14.275 ms。更新后的三十分钟场景切换验收与候选成品计时仍待测。[Windows 加载帧时分段](../qa/battle_entry_timing_20261116/README.md#windows-加载动画与场景切换帧时)

本地候选 7bd1f0e5 的四种菜单入口已开战，高俅重进通过。五次返回共核对 25 项关键场景引用释放。Steam 客户端前台计时待验。[当前 Windows 四入口验证](../qa/battle_entry_timing_20261116/README.md#windows-候选四入口与重复进场)

候选 7bd1f0e5 的本地 Depot 六文件与四语公告草案已备。正式发布以 Steam 平台回执为准。[Windows Steam 候选交接](STEAM_CANDIDATE_20261117.md)

Windows 候选 7bd1f0e5 的实际 EXE 包内含八章编译脚本及四语加载文案。候选前台进场单独待验。[Windows 候选的成品包核对](../qa/battle_entry_timing_20261116/README.md#windows-候选成品内容核对)

本地 Windows 候选 7bd1f0e5 已导出并完成离线启动。Steam 客户端进场仍待量测。[Windows 本地候选 7bd1f0e5](../qa/battle_entry_timing_20261116/README.md#windows-本地候选-7bd1f0e5)

Windows 源码进场清单组装优化后，祝家庄首次与重进分别为 10.30 秒、11.31 秒。Steam 前台仍待测。[源码清单组装优化](../qa/battle_entry_timing_20261116/README.md#源码清单组装优化)

Windows 源码祝家庄重进到战场首帧 19.00 秒 → 15.65 秒。Steam 安装包进场正在单独跟踪。[Windows 源码目录校验复用](../qa/battle_entry_timing_20261116/README.md#windows-源码目录校验复用)

长时间切换工具接入正式菜单和 HUD 返回。30 分钟共 70 次进出，关键节点释放 70/70。资源与内存回收均在预热基线容差内，未检出持续单调增长。完整长测未通过。[模式切换长测结果](../qa/battle_entry_timing_20261116/README.md#windows-主菜单模式切换三十分钟)

本地 Windows 候选 `7ef55d27` 已导出并原生启动，包含十分钟源码验收通过的绘制改动。[Windows 本地候选 7ef55d27](../qa/battle_entry_timing_20261116/README.md#windows-本地候选-7ef55d27)

## 2026-11-17 高俅十分钟整帧

整段 P95 16.045 ms、P99 18.634 ms，记录三批水陆交火。这一 Windows 源码样本达到两项帧时门槛。正式包操作和其他设备继续单独验收。[高俅稳定分支十分钟结果](../qa/campaign_sustained_performance_20261116/README.md#单位绘制优化后的十分钟复测)


单位绘制减少建筑贴图、战役场景贴图和屏幕标记归属的重复查找。高俅、黄泥冈、快活林的实际冻结画面对照像素一致。[单位绘制复用验证](../qa/campaign_sustained_performance_20261116/README.md#单位绘制复用建筑贴图和标记判断)

高俅第 9 分钟已分段采样，单位绘制脚本是测得耗时最大的脚本回调。此前第 405 秒的集中慢帧未再出现。[高俅后半场分段采样](../qa/campaign_sustained_performance_20261116/README.md#高俅后半场分段采样)

## 2026-11-17 高俅十分钟整帧

整段 P95 17.531 ms、P99 20.561 ms，记录三批水陆交火。整帧 P95 高于 16.7 ms，性能验收继续。[高俅稳定分支十分钟结果](../qa/campaign_sustained_performance_20261116/README.md#官军战船预读后的十分钟复测)


## 2026-11-17 Windows 原生英文开场

候选 bd057018 已原生加载并绘制英文高俅关开场。Steam 客户端前台出征及模式进场仍待计时。[Windows 原生英文高俅关](../qa/battle_entry_timing_20261116/README.md#windows-原生英文高俅关)

## 2026-11-17 新 Windows 本地候选

候选 bd057018 已通过原生离线启动与同一编译包四入口验证。实际 Steam 客户端的前台操作、进场耗时和完整性能验收仍待完成。[当前 Windows 本地候选](../qa/battle_entry_timing_20261116/README.md#windows-本地候选-bd057018)

## 2026-11-17 高俅首批出兵追踪

165 秒诊断通过 14 项，上一轮集中慢帧未在该窗口复现。两张官军战船冷贴图接入 Windows 后台准备，完整负载 P95 和正式客户端进场仍待验。[首批攻防分段与战船预读](../qa/campaign_sustained_performance_20261116/README.md#首批攻防分段与战船预读)


## 2026-11-17 高俅十分钟整帧

整段 P95 18.448 ms、P99 23.074 ms，记录三批水陆交火。整帧 P95 高于 16.7 ms，性能验收继续。[高俅稳定分支十分钟结果](../qa/campaign_sustained_performance_20261116/README.md#迷雾与地形优化后的十分钟复测)


## 2026-11-17 平坦地形高度复核

高俅 14,404 个坐标的高度与原插值一致。55 秒实渲 17 项通过，三项近期优化合入后进行当前源码的十分钟验收。[地形高度定向复测](../qa/campaign_sustained_performance_20261116/README.md#平坦地形直接读取高度)


## 2026-11-17 静态布景迷雾

高俅实际场景 153 个布景节点，七种视野状态及位置和净空变化均通过。55 秒实跑 16 项通过，十分钟门槛仍待当前源码验收。[布景迷雾复测](../qa/campaign_sustained_performance_20261116/README.md#布景迷雾检查格复用)


## 2026-11-17 视野范围复核

实际高俅场景 1,141 个视野格与原实现相同，400 个生成布局逐格一致。55 秒短测 14 项通过，十分钟整帧仍待当前源码复测。[重叠视野复测](../qa/campaign_sustained_performance_20261116/README.md#迷雾重叠视野区间合并)


## 2026-11-17 高俅十分钟整帧

整段 P95 17.196 ms、P99 20.038 ms，记录三批水陆交火。整帧 P95 高于 16.7 ms，性能验收继续。[高俅稳定分支十分钟结果](../qa/campaign_sustained_performance_20261116/README.md#普通单位美术复用后的十分钟复测)


## 2026-11-17 普通单位美术查询

复核 56 条资源组合、跨帧缓存、别名立即更新及 252 项服装边界。55 秒校正复测整帧 P95 14.955 ms。完整十分钟门槛仍待使用当前源码验证。[普通单位美术复用](../qa/campaign_sustained_performance_20261116/README.md#普通单位美术跨帧复用)


## 2026-11-17 战船绘制与高俅慢帧定位

180 组贴图及方向配对通过。165 秒样本覆盖首批水陆战斗，170 条逐秒战况与完整样本一致。十分钟整帧仍以 P95 20.330 ms 的结果跟踪。[战船绘制定向复测](../qa/campaign_sustained_performance_20261116/README.md#战船贴图与朝向合并查询)


## 2026-11-17 高俅十分钟整帧

整段 P95 20.330 ms、P99 24.077 ms，记录三批水陆交火。整帧 P95 高于 16.7 ms，继续缩短持续慢帧。[高俅稳定分支十分钟结果](../qa/campaign_sustained_performance_20261116/README.md#阴影与树冠优化后的十分钟复测)


## 2026-11-17 进场文案与卡顿跟踪

源码版已补齐四语进场提示，覆盖战役、驻守、1v1、竞技场和自定义模式。Steam 正式客户端的首次和重进等待仍待复测。[本地化复查](../qa/battle_entry_timing_20261116/README.md#四语进场文案复查) · [问题记录](DEVELOPMENT_PLAN.md#2026-11-16-出征与模式进场卡顿)

## 2026-11-17 梁山树冠遮挡

高俅关 106 棵树、2 座门楼的遮挡透明度一致，另有 2,400 个生成布局通过对照。十分钟负载和进场等待仍各自验收。[树冠遮挡复测](../qa/campaign_sustained_performance_20261116/README.md#梁山树冠遮挡范围筛选)


## 2026-11-17 阴影坡面复用

高俅关的定向实渲和 55 秒生产样本 24 项通过。移动、换高度场、平地和恢复阴影缓冲继续正确计算。两次快速探针曾报告退出资源泄漏，标准战场退出流程复测零错误。[静止单位阴影坡面复测](../qa/campaign_sustained_performance_20261116/README.md#静止单位复用阴影坡面)


## 2026-11-17 单位阴影定向验证

20 项短测通过，包含阴影缓冲重排、恢复后首次提交和实战付费生产。每 60 次静止刷新中位 11.012 → 10.764 ms。十分钟性能目标仍待完成。[单位阴影复测](../qa/campaign_sustained_performance_20261116/README.md#单位阴影变换与颜色提交)


## 2026-11-17 单位资源解析

十类贴图和动画查询通过，涵盖缺图、非法方向和同帧美术别名替换。局部计时收益已记录，十分钟性能门槛仍按稳定分支完整样本跟踪。[单位资源查询复测](../qa/campaign_sustained_performance_20261116/README.md#同帧复用单位资源查询)


## 2026-11-17 高俅十分钟整帧

整段 P95 19.552 ms、P99 23.186 ms，记录三批水陆交火。整帧 P95 高于 16.7 ms 目标，继续定位重负载持续慢帧。[高俅稳定分支十分钟结果](../qa/campaign_sustained_performance_20261116/README.md#稳定分支十分钟复测)


## 2026-11-17 紧凑标签与隐藏单位

四种语言标签像素和隐藏再显示通过定向比对。重复标签基准更快，55 秒整帧 P95 高于前一样本，十分钟验收仍待办。[标签缓存与隐藏单位](../qa/campaign_sustained_performance_20261116/README.md#标签缓存与隐藏单位重绘)


## 2026-11-17 单位绘制去除重复查询

高俅首批水陆交火对照完成，四语标签图像对照通过。170 条共享逐秒战况一致，600 秒整帧性能仍待验。[单位绘制对照](../qa/campaign_sustained_performance_20261116/README.md#单位绘制去除重复查询)


## 2026-11-17 高俅长局帧分段

165 秒追踪将接战阶段的持续重负载定位到单位绘制，最慢 5% 帧的单位绘制中位 7.324 ms。600 秒验收门槛仍待达成。[高俅长局帧分段](../qa/campaign_sustained_performance_20261116/README.md#首批水陆接战的帧分段)


## 2026-11-17 Windows 原生高俅画面

本地候选通过原生进关渲染。前台真实菜单在 Windows 锁屏解除后才能复测出征等待。[Windows 原生高俅画面](../qa/battle_entry_timing_20261116/README.md#windows-原生高俅关直达)


## 2026-11-17 Windows 本地候选四入口

进场优化已进入本地 Windows 候选。原生程序完成隔离渲染启动，四个模式通过同一编译包的菜单回调进场。Steam 安装版手动进场和正式发布待办。[Windows 本地候选复测](../qa/battle_entry_timing_20261116/README.md#windows-本地候选四入口)


## 2026-11-17 地表贴图进场等待

高俅关和驻守战经典 30 关已走实际菜单到开战，确认三张梁山地表贴图在挂载战场前准备完成。正式包与其余战役入口仍待实测。[进场地表贴图复测](../qa/battle_entry_timing_20261116/README.md#进场地表贴图后台读取)


## 2026-11-17 梁山进场材质

高俅关 RTS 门楼跳过未使用的正门位图及其校验，门轴、门匾和布景摘要在定向对照中一致。地表贴图路由的初次读取是下一项待处理开销。[梁山门楼与地表材质](../qa/battle_entry_timing_20261116/README.md#梁山门楼与地表材质)


## 2026-11-17 高俅进场布景

梁山布景改为每局每种树校验一次，两轮树木与地面投影摘要一致。高俅关定向对照的布景阶段为 667.43 → 489.24 ms。Steam 客户端和使用同一布景的驻守战待验证。[梁山布景校验对照](../qa/battle_entry_timing_20261116/README.md#梁山布景树木校验)


## 2026-11-17 高俅英雄栏首帧

该关的宋江、吴用、刘唐、公孙胜头像已在 Windows 出征后后台准备完毕。公孙胜仍显示本章立绘。首段对白反馈定向复测约 48 ms，进场身份校验以及 Steam 客户端和其他入口的实际响应仍保留待办。[高俅英雄栏首次绘制](../qa/battle_entry_timing_20261116/README.md#高俅英雄栏首次绘制)


## 2026-11-17 高俅首段对白

吴用立绘和东南向行走均在首帧前完成后台读入。按下首段对白至下一帧仍约 152 ms，继续保留开场卡顿和正式客户端进场待测。[高俅首段对白复测](../qa/battle_entry_timing_20261116/README.md#高俅首段对白与吴用资源)


## 2026-11-17 刘唐首次选择复测

Windows 源码高俅关的四张技能图标在战场首帧前读取完毕。首次选择至画出 17.69 ms，先前同路线为 149.52 ms。出征或选择模式后到战场可操作的卡顿仍保留在待办。[刘唐首次选择复测](../qa/battle_entry_timing_20261116/README.md#刘唐技能图标后台读取)


## 2026-11-16 刘唐首次选择停顿

首次选中刘唐的技能卡仍同步读取四张图标，累计约 131 ms。单独移动的首帧约 3.5 ms，开场连点的物理回调间隔另待归因。[高俅首条命令和选择分段](../qa/battle_entry_timing_20261116/README.md#高俅首条命令与选择分段)

## 2026-11-16 高俅开场动画加载

12 套目标动画提前到出征加载期间读入。Windows 源码入口已验证，进场与首条命令的端到端时间尚无明显改善。[高俅出征动画预读](../qa/battle_entry_timing_20261116/README.md#高俅出征时提前读取行走和攻击动画)

## 2026-11-16 高俅首次行走停顿

西北向行走资源在开局后台准备完成，原接战时点附近最慢帧 44.23 → 33.86 ms。夹具立刻开打时东南向仍会先同步读取。[刘唐行走动画后台读取](../qa/campaign_sustained_performance_20261116/README.md#高俅开场后台读取行走动画)

## 2026-11-16 高俅首次攻击停顿

后台读取后两处超 100 ms 的首次攻击慢帧未重现。刘唐行走资源约 24 ms 首次同步读取及十分钟整帧仍待处理。[高俅后台读取对照](../qa/campaign_sustained_performance_20261116/README.md#高俅开场后台读取攻击动画)

## 2026-11-16 战役动画读取停顿

高俅三处慢帧关联吴用攻击的重复读取和刘唐首次读取。吴用等路径验证的重复读取已修正，首次读取及整帧仍待优化或复测。[慢帧与动画读取记录](../qa/campaign_sustained_performance_20261116/README.md#慢帧归因与动画重复读取)

## 2026-11-16 战役持续性能复测

高俅关 600 秒复测中 P95 21.201 ms、P99 25.140 ms。两轮最慢三帧都在采样开始后约 102.7、119.1、151.5 秒，性能目标仍未完全达成。[高俅关十分钟复测](../qa/campaign_sustained_performance_20261116/README.md#局部优化后的同负载复测)

## 2026-11-16 固定景物渲染

高俅关 151 个固定景物免去逐帧重复投影。三关场景挂载像素对照通过，实战整帧待复测。[固定景物高度短测](../qa/campaign_sustained_performance_20261116/README.md#固定景物高度短测)

## 2026-11-16 进场与返回菜单

祝家庄、经典 30 关、1v1 普通、竞技场和祝家庄重进均完成实际菜单切换。源码版战场首帧为 19.13–21.18 秒，等待期间持续绘制加载画面，退出后旧战场节点释放。[进场与返回菜单记录](../qa/battle_entry_timing_20261116/README.md#源码版跨模式返回主菜单)


## 2026-11-16 水陆落点查找

高俅关固定目标夹具的落点查找耗时下降 71.3%，保留原落点及完整路径选择。点击和整帧收益待实测。[水陆落点短测](../qa/campaign_sustained_performance_20261116/README.md#水陆编队落点短测)

## 2026-11-16 战场迷雾开销优化

高俅关短测迷雾耗时中位数降低约 52%，逐格对照视野、临时照亮和纹理通过。整帧 P95 仍高于目标。[迷雾短测](../qa/campaign_sustained_performance_20261116/README.md#迷雾短测对照)


## 2026-11-16 高俅关持续性能

Windows Compatibility 源码版高俅关实跑 600 秒。P95 21.396 ms 超过 16.7 ms 目标，P99 24.924 ms 达标。三批水陆军和付费造船均出现。战斗释放后节点计数回到 27，仍需定位持续慢帧及验证实际菜单切换。[高俅关持续帧耗时](../qa/campaign_sustained_performance_20261116/README.md)


## 2026-11-16 快活林危险范围

蒋门神起手时显示重拳或冲撞倒计时。冲撞警戒区把武松、施恩的碰撞半径计入，并标出前后端的危险范围。若地形完全挡住冲撞，蒋门神原地露出破绽，躲招演义只记录真正落空的招式。[快活林起手预警](../qa/campaign_counter_window_20261116/README.md#起手倒计时与冲撞警戒区)

## 2026-11-16 黄泥冈重车落点与接手

黄泥冈的重车落点受原推车人一侧的地面通路限制。掉落旗标优先放在车旁相通的空地，窄路上可落在本车格。接力者实际到车旁同侧才可接手，仍需另下出冈指令。[黄泥冈载重货车接力](../qa/campaign_transport_groups_20261116/README.md#载重货车掉落与接力)

## 2026-11-16 大名府撤离军情

夺门时核对实际带队的鲁智深或武松能否行动。已有伤员离开牢区时，仍存活的原留守队才会开始 15 秒倒计时。军情显示倒计时、追击中或已击退，玩家可以先截击留守队再带伤员撤出。[大名府夺门与撤离追兵](../qa/campaign_wounded_selection_20261116/README.md#夺门与撤离追兵)

## 2026-11-16 连环马目标交接

某路原甲马在出发前全歼时，军情显示该路余 0 骑，跳过这路后续集结预告和冲锋。北路打完而南路尚未出发时，任务指向准备南路。攻破大营后，两路军情直接显示剩余人数，「查看 · 余骑」定位离中军最近的一骑。[连环马余骑定位](../qa/campaign_cavalry_escort_20261116/README.md#提前歼骑与余骑定位)

## 2026-11-16 祝家庄战术提示

祝家庄拆南营后会提示庄内仍可训练守军，并在视野内提醒尚在出击或退守的旧部队。强攻偏门后，任务由已登记的破门事件保持攻庄阶段。两门可通时提示分兵，孙立阵亡后回到器械强攻建议。[祝家庄断援与开门验收](../qa/campaign_siege_20261116/README.md#断援与开门后的战场提示)

## 2026-11-16 江州码头撤离

江州的码头收队办理后，任务状态显示六名好汉已登船人数、阵亡人数和仍在岸上的人名。点击「查看 · 岸上好汉」可将镜头移到离码头最远的在世好汉。白龙庙实际路线 123.93 游戏秒完成，六名好汉及宋江、戴宗均登船，演义 4/4。[江州码头撤离反馈](../qa/campaign_pursuit_20261116/README.md#码头收队与岸上好汉)

## 2026-11-16 Windows 模式进场等待

等待主菜单后台校验完成后出征，Windows 诊断 EXE 的祝家庄、驻守战经典 30 关和 1v1 普通分别在 0.63、0.49、0.08 秒画出战场。刚开菜单立刻点竞技场的样本等了 5.13 秒，期间继续绘制加载。[Windows 主菜单预读](../qa/battle_entry_timing_20261116/README.md#windows-主菜单预读)

## 2026-11-16 高俅举火后失船补救

撤离前沉没时火攻演义未成。若已完成两船撤离，之后失船仍保留该演义。刘唐失散后解除人口和唯一性占位，原船返港失效，可在忠义堂按正常成本重新集结。[举火后接应船损失](../qa/campaign_naval_recovery_20261116/README.md#举火后接应船损失)

## 2026-11-16 高俅内港火点

当前来源已实跑内港正常举火、接应与收兵。[内港举火实跑](../qa/campaign_fire_readiness_20261116/README.md#内港火点与举火读条)

## 2026-11-16 高俅沉船后援

载船实际沉没后，忠义堂可按正常成本重新集结刘唐，普通舰队继续作战并完成基础结算。[载船沉没后重新集结实跑](../qa/campaign_naval_recovery_20261116/README.md#载船沉没后重新集结并收兵)

## 2026-11-16 高俅火攻主动止损

已实跑火攻受阻时由原载船返港下船，之后用普通舰队收兵。[受损后返港实跑](../qa/campaign_naval_recovery_20261116/README.md#火攻受阻后返港收兵)

## 2026-11-16 大名府任务交接

现有潜入与强攻路径按实际门院状态和乔装状态给出下一步。[牢院交接验收](../qa/campaign_coordination_20261116/README.md#牢院放行与开枷交接)

## 2026-11-16 高俅押俘收尾

基础目标已达成后，任务显示押俘的实际下一步。押俘失利会在基础胜利结算中正确呈现。[押俘收兵验收](../qa/campaign_flagship_escort_20261116/README.md#押俘进度与收兵结算)

## 2026-11-16 出征与模式进场卡顿

三打祝家庄源码版已复现并定位到同步扫描及校验源码文件树，桌面主菜单已把高耗时文件读取和源码扫描移至后台，本次祝家庄进场身份与同步校验一致，Windows 本地候选已启动，编译包四种入口各完成两次实测，诊断 EXE 已采集祝家庄与竞技场耗时，原候选前台和另外两种模式原生耗时待测。 [出征量测记录](../qa/battle_entry_timing_20261116/README.md)

## 2026-11-16 连环马两路军情

连环马顶栏按原十二骑的所属路线更新。该路出击前显示倒计时，出击后显示活着的原骑兵数。军情第一行放两路，第二行放击溃、钩破和辎重。[余骑提示验证](../qa/campaign_cavalry_escort_20261116/README.md#两路余骑与窄窗口军情)

## 2026-11-16 最新候选的连环马续玩链通过

最新冻结身份 `ad20ef6c` 完成四个独立进程的实际验证。首存及再存均通过原菜单动作保存并退出。恢复后原训练完成一次。原档继续后自然攻破大营，十二骑先钩破再击溃，四项演义达成。独立重启拒绝已结算的旧档 `LOCAL_RUN_TERMINAL`，保持存档、进度及奖励记录。保留首次导入原始收据和引擎锁恢复来源。首存 53 项、恢复与再存 76 项、胜利结算 167 项、旧档拒绝 65 项均通过。[最新候选续玩证据](../qa/campaign_resume_current_20261116/evidence/current_stable_07df0d96/README.md#2026-11-16-最新候选的连环马续玩链通过)

## 2026-11-16 战役交接

八个里程碑的现行验收状态见[路线图当前进度](CAMPAIGN_ROADMAP_20261116.md#当前落地进度)。

## 2026-11-16 最新续玩候选状态

候选身份 `ad20ef6c` 已通过首次导入和来源一致性校验。独立续玩阶段待本轮引擎锁交接。[候选与校验记录](../qa/campaign_resume_current_20261116/evidence/current_stable_07df0d96/README.md)

## 2026-11-16 连环马同档通关与终局拒绝

在冻结来源 `627d59a1` 的原再保存槽继续。十二骑全部先钩破再击溃，733.33 游戏秒生擒韩滔，两辆付费撞车经南路由步军掩护攻破大营。自然胜利与四项演义均通过，终局落盘为第 3 代。胜利阶段 179 项通过，独立进程旧槽拒绝 65 项通过，拒绝码 `LOCAL_RUN_TERMINAL`，两阶段退出 0。复核进度、奖励及旧档字节，冻结来源一致。本批为原冻结候选的私有 Windows 验证。最新稳定源码候选需要独立导入和验证。[同档胜利与旧档拒绝原件](../qa/campaign_resume_current_20261116/evidence/protected_drill_candidate/ram_escort_terminal/)

## 2026-11-16 战役本地化与进场卡顿反馈

本批源码补齐战役出征与相关 HUD、存档提示的四语文案。Steam Windows Build `26699320` 收到进场停顿反馈，待测耗时和瓶颈。[本地化验收](../qa/battle_entry_localization_20261116/README.md) · [问题记录](DEVELOPMENT_PLAN.md#2026-11-16-出征与模式进场卡顿)

## 2026-11-16 Steam 正式版本

Windows 正式分支当前为 Build `26699320`。本批战役玩法和任务反馈更新及四语公告已上线。[发布记录](STEAM_UPDATE_20261116.md)

## 2026-11-16 连环马反攻提示

连环马选中可见韩滔时会说明击败即可生擒。擒获后，反攻任务确认战果并指向攻破大营，正面受阻时提示步军牵制、投石车侧翼攻营。三个四语条目，无新增保存字段。25项定向检查通过，29.20秒、退出0、错误0。[反攻提示原件](../qa/campaign_cavalry_escort_20261116/README.md#擒获韩滔后的反攻提示)。

## 2026-11-16 连环马南路续玩

原再保存槽读回，十二骑全部先钩破再击溃。24人从南路出发，完成三个推进点；443.42游戏秒生擒韩滔，转入侧翼攻营时大营1435生命。7辆投石车先后抵达侧翼末段，工具记录25次点营指令。本轮自然通关未完成，独立旧槽拒绝仍待验。恢复实跑129/132项通过，1151.599秒，退出1，脚本错误0。冻结来源后验一致，自有锁已释放。[南路续玩原件](../qa/campaign_resume_current_20261116/evidence/protected_drill_candidate/south_approach/)。

## 2026-11-16 野猪林提前救援与快活林酒路

野猪林提前强救会显示仍抵抗的解差人数。制住解差后先提示鲁智深回到林冲身边，到场后显示实际解缚和照伤倒计时。16项定向及实跑检查通过，162.03实际秒；97.75游戏秒，四人出林、核心胜利、演义0/3。[野猪林原件](../qa/campaign_escort_arrival_20261116/README.md#提前强救与照伤提示)。

快活林修正未饮酒时调息结束产生酒势波动。武松查看栏显示饮酒普攻加成和移速、攻速的倍率区间，调息期间显示稳定剩余时间。26项定向及实跑检查通过，132.26实际秒；酒路68.97游戏秒，四处饮酒、实际躲招并反击三次，施恩收回酒店，演义4/4。[快活林原件](../qa/campaign_counter_window_20261116/README.md#饮酒与调息)。


## 2026-11-16 黄泥冈强夺伤亡接力

黄泥冈强夺线以实际伤亡验证接力。五名好汉倒下，其中四名有车。吴用依次接手原四车七担，阮小五、阮小七完成各自车货并与吴用在西口会合。七车十一担仅结算一次，核心胜利、演义0/4。21项通过，最后一车在283.80游戏秒交付，本批110.93实际秒、39次指令，退出0、错误0；实测4倍。[强夺路线及原件](../qa/campaign_transport_groups_20261116/README.md#强夺伤亡接力实跑)。

## 2026-11-16 连环马英雄支援反攻

同一再保存档完成教场和十二骑全部钩破后击溃。林冲、花荣按正常成本下单及出阵，共8笔英雄招募。反攻出击6次，撤回5次，每次撤回时两辆撞车仍在。补矿0次，2.5秒内被同工人伐木覆盖0次。韩滔未擒，大营未受损，未进入终局写入和旧槽拒绝。197/200项通过，1146.617秒、退出1、错误0。冻结来源后验一致，宿主锁已释放。[同档实跑原件](../qa/campaign_resume_current_20261116/evidence/protected_drill_candidate/counter_support_heroes/)。


## 2026-11-16 江州解缚分工与白龙庙通关

江州第一次解缚即显示仍需救谁，并提供西巷、南巷、白龙庙定位。先登船一人时继续指向尚未救出者。两人都获救但白龙庙会合失去条件时，任务改指登船，二人登船后接续开船按钮。新增五条四语。定向18项通过，7.95秒。白龙庙路线实跑5项通过，66.93实秒、136.27游戏秒，演义4/4，六名具名好汉与宋江、戴宗均登船，两名追兵仍在场。两批退出0、错误0。此前直救路线也有自然胜利证据，人工体验与完整续玩仍待验证。[两种营救及本批原件](../qa/campaign_pursuit_20261116/README.md#解缚与撤离目标交接)。


## 2026-11-16 连环马保车反攻

同一再保存档再次完成教场和十二骑全部钩破后击溃。限制补矿预算后，本轮补矿1次，在2.5秒内被同工人伐木指令覆盖0次。5次退回集结时两辆撞车均在，步军失利使韩滔未擒、官军大营未受损，未进入终局写入和旧槽拒绝。192/195项通过，1146.714秒、退出1、错误0。运行后的冻结来源完整，宿主锁已释放。[同档实跑原件](../qa/campaign_resume_current_20261116/evidence/protected_drill_candidate/rams_held_in_reserve/)。


## 2026-11-16 高俅第二批连船进港

高俅第二批五艘原船分别向前港的五个进港点攻击移动。留出船身间距，舰队到达后仍处在相近的火攻范围。选中可见的第二批战船时，查看栏提示等多艘入火区再举火。新增一条四语。既有海战夹具15项通过，29.18秒、退出0、脚本错误0。验证五艘原船实际获得不同且可航行的目标坐标，沿途编队和自然火攻通关待实跑。[定向检查原件](../qa/campaign_flagship_escort_20261116/second_wave_front/)。


## 2026-11-16 祝家庄强攻任务提示

祝家庄在正门已破、外营仍有援军时，任务栏提示留兵守营、护送器械、集市补给或转走断援。提示在断援、救人或撤离后让位给相应任务。四语文案已同步。复用既有夹具17项通过，7.46秒，退出0、脚本错误0。只验证任务状态交接，未复跑整关或完整保存继续。[任务提示检查](../qa/campaign_siege_20261116/frontal_briefing/)。


## 2026-11-16 祝家庄纯强攻核心通关

纯强攻首次取得核心胜利：323.47游戏秒破正门，770.60游戏秒收军，北矿一直未占、外营始终未拆、无内应。拆2座塔，外营出击7次、敌军付费训练27次，前营最低采样1500生命、宋江存活、时迁归营。护送发生伤亡，演义全员回营未达成，5/6项通过，219.3秒、退出1、引擎与脚本错误0。此前断援、内应各有自然通关记录，三种打法现均有核心通关证据。真人首通与重玩、完整恢复仍待验。本次集市成交0次，不能把过关归因于交易。426.47游戏秒时三处未堵金矿余量合计2270，三处均未分配工人。终局仍有1860未采的本营金矿。资源账把交易收入与其他收入分开，其他收入包括采集和战斗赏金。[实跑原件](../qa/campaign_siege_20261116/rush_economy_observation/)。


## 2026-11-16 连环马器械预算与采集冲突

原再保存槽再次完成教场与十二骑全部钩破击溃，补充撞车的实际付费通过。四轮反攻都未伤及官军大营，韩滔未擒，未进入终局写入或旧槽拒绝。补矿124次，118次在2.5游戏秒内将同一工人重新调去伐木。矿17在补矿记录中仅从1120降至1110。采集需要同一处决策，器械需在护军到位后推进。186/189项通过，1146.393秒、退出1、脚本错误0。原候选身份不变，宿主锁已释放。[复跑原件](../qa/campaign_resume_current_20261116/evidence/protected_drill_candidate/counter_budget_stall/)。


## 2026-11-16 祝家庄前营留守与护械强攻

快攻驾驶分出最多4名留守，攻城器械与步弓护卫分别下令。本局322.67游戏秒攻破正门，当时外营完好、北矿未占。共1600.80游戏秒结束，未取得核心胜利，前营存活、宋江存活，前营最低存活采样1500.00生命。外营累计出击16次，敌军训练69次；4/6项通过、进程437.64秒、退出1、错误0。留守部队守住了前营，但主攻后期只剩2至5人，库存金2至23，未能维持攻城。优先排查本营三处金矿的占用、剩余和实际返仓，再评估纯强攻成本。[分兵实跑原件](../qa/campaign_siege_20261116/rush_split_force/)。


## 2026-11-16 祝家庄跳过外围的快速强攻

祝家庄新增快速强攻自动路线，检查破门时和结束时均未夺北矿、未拆外营，并核对七人实际归营。首跑481.60游戏秒核心通关、七人归营，但破门前外营已被拆。第二次改为沿中路普通行军，见到正门后点名攻击。219.20游戏秒破门，破门时外营仍在，未断援、未夺矿。1271.47游戏秒结束，自然战败，未完成核心胜利，外营始终完好，未取得七人全员归营。4/6项通过，进程355.47秒、退出1、脚本/引擎错误0。外营存续期间共出击12次，敌军付费训练54次。后续应留兵守前营并集中投石车与护卫推进。夺矿断援与内应两路已各有自然通关记录。 本批只改自动路线与记录。完整战役恢复和真人体验仍待验证。[复跑原件及范围](../qa/campaign_siege_20261116/README.md#跳过外围的快速强攻)。


## 2026-11-16 连环马侧翼攻营复跑

已从原再保存槽发起攻营复跑。教场、钩破和首轮擒将策略沿用。仅在十二骑已击溃、韩滔已擒且大营剩四成以下时切到侧翼收尾。工人继续采集，暂停步弓补员以支付投石车；步军在西侧牵制，投石车各自经南侧绕到东面，再攻击可见的大营。保留原1倍速度、既有时限和四项演义断言。同一原再保存槽复跑再次完成教场、十二骑钩破及击溃，中军1500生命、宋江280生命。韩滔未被擒，大营1500生命，侧翼投石车阶段未触发。反攻后段中军附近金矿余量2890长期不动，日志最终采样金9、木1367、撞车0。应先恢复安全金矿的实际采集并预留攻城预算，再判断侧翼表现。1146.876秒、退出1、脚本错误0，139项中136项通过。终局和旧槽拒绝未执行，锁已释放。[本轮原始回执](../qa/campaign_resume_current_20261116/evidence/protected_drill_candidate/east_flank_not_reached/)。[侧翼攻营复跑](../qa/campaign_resume_current_20261116/README.md#侧翼攻营复跑)。


## 2026-11-16 连环马从原再保存槽续跑

原自然路线在诱骑处退出且未改变已提交存档。只针对该已记录故障开放尾段重跑，逐项验证首存、再保存、失败报告、原日志、旧策略 Git 字节、新策略固定哈希及候选身份。重跑在同一原私有槽上继续，沿用终局、四项演义及旧槽拒绝的原断言，避免重复执行前两段。整关复跑使用同一物理再保存槽，完成教场合击、十二骑全部先钩破再击溃，以及生擒韩滔。中军1500生命、宋江280生命。三次攻营后官军大营剩217.88生命，最后一辆撞车损失后步弓兵继续消耗新采金钱，未再排出攻城器械。自然路线在既定时限内退出，1191.302秒、退出1、脚本错误0，169项中166项通过。来源后验通过、自有锁已释放。未进入终局写入或旧槽拒绝。后续应保持已通过的教场与钩破策略，韩滔被擒后保留器械预算，借用已实跑的南绕东侧攻城路径，避免重复正面消耗。[本次原始回执](../qa/campaign_resume_current_20261116/evidence/protected_drill_candidate/original_resave_assault/)。[已核对的续玩来源与执行记录](../qa/campaign_resume_current_20261116/README.md#同一原档续跑自然终局)。


## 2026-11-16 连环马续玩教场已通过短程复验

原策略在复制的再保存档中复现，枪兵13由距演练骑547.75像素移动至200.55像素，仍在正常路径中。关卡未认定任一诱敌手。新策略用同一保存来源，让枪兵先到教场外待命，与徐宁摆骑并行。实际复验64项通过，153.365秒、退出0、脚本错误0。原枪兵13诱入、撤步，演练骑在点名前满120生命，徐宁4与原付费钩镰兵56实际合击并完成教学。修改仅限验证策略、诊断工具和证据，原关卡判定及整关胜利断言均保留。完整自然终局和旧槽拒绝仍待验。[诱骑诊断与短程复验](../qa/campaign_resume_current_20261116/README.md#诱骑走位短程复验)。


## 2026-11-16 教场修正后的续玩候选

教场修正后的候选身份627d59a1。7,173个输入中仅连环马关卡脚本变化，冷导入75.567秒、退出0、错误0。首个真实保存进程53项通过，第二进程启动前引擎占用。续接工具从已验证的一个或两个保存阶段继续，保留同一档案、身份、进程与演义断言，并等待未启动的下一阶段。续接的恢复训练／再保存通过76项，217.008秒、退出0。自然路线进程正常读回再保存档并摆骑，但指定枪兵未触发诱敌手条件，61项中60项通过，211.995秒、退出1、脚本错误0。原报告没有记录单位到达位置或实际诱敌手，原因仍待查明。终局及旧槽拒绝未验，来源后验通过、引擎锁已释放。[来源和首段回执](../qa/campaign_resume_current_20261116/evidence/protected_drill_candidate/)。


## 2026-11-16 连环马续玩教场修正

原续玩候选的独立读档诊断复现了教场卡点。演练骑被手动点名之前已损血，搭档尚未进入攻击距离便倒下。现有关卡已排除对演练骑的自动索敌，保留手动合击、重摆与完整演义要求。修正后完整续玩终局与旧槽拒绝待验。[教场诊断与定向验证](../qa/campaign_resume_current_20261116/README.md)。


## 2026-11-16 当前玩法续玩整合候选

当前独立玩法来源cf206b6f已与原26模块续玩载荷合并到新私有候选，保留本轮玩法；补齐首次导入生成的13份源码元数据后，7,173输入自身冷导入及来源后验通过，生成身份b32972f3。当前来源保存53项、独立恢复/再保存76项通过；第三进程恢复成功后卡在教学协同攻击，退出1、脚本错误0，来源不变且自有锁已释放。失败原因需进一步区分指令/站位/教学判定；自然终局和终局旧槽拒绝未通过，M1和完整路线图继续开放。没有改动主目录旧冻结候选或真实存档，没有开放公开战役续玩或发布Steam。[本批来源与记录](../qa/campaign_resume_current_20261116/README.md)。


## 2026-11-16 高俅座船护航与防守反攻

高俅第三批原六船中的两艘改为护航座船：集结靠拢、出发随行、座船停航后守卫附近；原船沉没才转向已知前港。保留近处可见交战和嘲讽，普通水上指令实际行军，不新增兵力、伤害、回血或保存字段。14项定向检查及英文960查看图通过；防守到第三批出发再反攻的实际路线7项通过，179.20秒、退出0/错误0。594游戏秒自然收兵，忠义堂1500生命，演义1/4；原第三批六船保留到出发，护船ID59/60各在战斗中死亡一次，存在护船时座船实际推进713.65像素。本局未备火，接应船损失仍可完成核心通关。之后仅调整出发通知措辞，避免提前击沉护船后仍固定声称两艘随行；未重跑整关。完整恢复、普通速度平衡/真人体验与M5整体仍待完成。[来源与限定证据](../qa/campaign_flagship_escort_20261116/README.md)。


## 2026-11-16 高俅火攻反馈与完整演义路线

高俅火攻查看提示加入祭风/木材准备、火船附近可见连船数、接应到位与安全撤离人数、原船返港/失去条件的补救说明；复用原200/220/120距离判定，不泄露迷雾，不改伤害、花费或胜负，不新增保存字段。最终14项定向检查与英文/日文960窄窗图通过。翻译调用修正前的同玩法来源实跑9项通过：554游戏秒完成火攻、双船撤离、原刘唐返港、张顺接俘与押堂，演义4/4，忠义堂1500生命；173.17秒、退出0/错误0。随后仅补四条Localize.text调用并复查显示，未重复整关。完整恢复、火攻失败的自然补救、三批差异和真人体验仍待验，M5未完成。[来源、初次翻译问题与实际路线](../qa/campaign_fire_readiness_20261116/README.md)。


## 2026-11-16 大名府伤员选择与双路线

大名府获救后新增“选中 · 待撤伤员”，仅选原卢俊义/石秀中仍待撤的可选人物，镜头指向距出口更远者；不自动下令、回血或替换人物。四条四语与固定按钮白名单同步，无新增Level保存字段。最终15项选择/英文960窄窗定向检查通过；实际举火177.50游戏秒核心胜利、演义3/3，实际强攻253.75秒核心胜利、演义0/3，两路原伤员均撤出且前营1500生命，进程退出0/脚本错误0。两路使用普通经营/指令，不注资源、不冻结敌军；完整恢复、真人体验与M4整体仍待完成。[来源与限定证据](../qa/campaign_wounded_selection_20261116/README.md)。


## 2026-11-16 连环马断援与侧翼

连环马新增断援实跑证据：先拆两营，再守两路，投石车经南侧绕到大营东侧、步军从西牵制，433.75游戏秒自然胜利；9项检查通过，141.87秒、退出0/错误0。两营首次毁后观察在54.80/102.87秒，未发骑队各延迟45秒，现存十二骑与南路两名护军保留；两营毁后无新护军，官军本局仅训练2名。玩家付费下单41单位（含两辆投石车），中军1500生命，十一骑钩破、演义1/4。游戏代码和数值未改；首两次正面攻营未完成的原件保留。完整恢复、人工体验与M3整体仍待完成。[来源与验证边界](../qa/campaign_cavalry_raid_20261116/README.md)。


## 2026-11-16 连环马护军配合

连环马的付费护军先候骑集结，再跟随本路甲马；该路骑兵尽失后实际退守大营，回营仍能防守。断援保留已出场部队，不改十二骑身份、成本、速度或破阵判定。阶段由既有状态派生，三条四语同步，不新增关卡保存字段。最终生产来源的20项定向检查及英文960窄窗图通过；独立实际防守攻营路线5项通过，120.51秒、退出0/错误0。后者342.50游戏秒，付费下单37个单位（含花荣和两辆撞车）、建造6次、59次队伍指令、13次技能操作；十二骑击溃、十一骑协同钩破，官军大营被毁，中军1500生命，演义2/4。普通速度体验、提前双路断援、完整恢复和人工趣味仍待验，M3及全路线图未完成。[实现与限定证据](../qa/campaign_cavalry_escort_20261116/README.md)。


## 2026-11-16 黄泥冈运输分工

黄泥冈新增推空车/已装货同伴分组，查看面板显示车号与担数；下一步定位按人物状态选择最近可办理标记，跳过失效任务。按钮只选择与定位，取车、装车、交付及收拢仍由玩家分别下令；七车十一担和结算保持，八条四语同步，无新增保存字段。最终40项定向/单路检查通过，156.90秒、退出0/错误0；简中1280与英文960两图已目检。一次酒计实际路线93.50游戏秒、29次指令，七车十一担交付、八人全员出冈、核心胜利与演义4/4。使用自动驾驶；入口请求4倍后场景初始化会重设速度，本批未记录实际倍率，不声称4倍或正常速度性能，也不代替真人体验。强夺/伤亡接力实际路线、完整恢复和人工体验仍待验，M6及八章路线图未完成。[实现与限定证据](../qa/campaign_transport_groups_20261116/README.md)。


## 2026-11-16 快活林反击窗口

快活林招式落空后，蒋门神周围显示随原计时收缩的反击环及上方倒计时；查看面板补换步、距离与鸳鸯脚冷却。原连招判定抽出共用，伤害/窗口/结算不变；八条四语同步，不新增保存节点或字段。最终22项定向检查通过，32.82秒、退出0/错误0，三图已目检。标签调整前一次direct自然胜利，演义2/4；最终仅复跑定向夹具，未重复实战。完整恢复、酒路/站桩后继来源、人工体验及M6整体仍待完成。[来源与验证边界](../qa/campaign_counter_window_20261116/README.md)。


## 2026-11-16 野猪林撤离反馈

野猪林顶栏新增歇脚/出林实际到达人数，任务列出未到齐幸存者，并提供只移镜头的掉队定位。计数与原到达门槛共用，保留同行、停止、生命及演义条件；8条四语和固定按钮白名单同步，不新增保存字段。38项定向/单路检查通过，进程99.96秒、退出0/错误0；其中北路实际49.35游戏秒、四人生还，核心胜利及演义3/3。完整恢复、提前强救、其他短篇和人工体验待验，M6未完成。[本批来源与限定证据](../qa/campaign_escort_arrival_20261116/README.md)。


## 2026-11-16 战役消息与指令栏避让

任务与消息依据实际底栏及展开任务边界避让，预览最多三行并保留完整记录；建筑/工人指令和长生产队列加入桌面紧凑滚动布局。定向实际渲染91项通过，50.05秒、退出0/脚本错误0；十张图覆盖四语、960窄窗、展开记录、满八项队列及末项取消退款、1920宽屏恢复和非战役模式。本批不授完整恢复、全语言、性能/设备或真人整关资格，M7和八章路线图未完成。[来源与原件](../qa/campaign_overlays_20261116/README.md)。


## 2026-11-16 高俅返港补救

刘唐备火后可由原载船返港下船，复用原人物和伤势/成长/装备；未完成火攻撤离时放弃该演义、耗材不退，已完成成果保留。死亡接应船等造成的火攻死任务停用，基础收兵继续。新放弃字段显式保存，高俅profile升v2。 定向20项通过（121.88秒）；既有assault路线4项通过（118.89秒），318.0游戏秒自然收兵，付费普通战船10艘，忠义堂剩余1500.0生命。完整自然火攻返港/擒俘、三阶段体验与完整恢复仍待验；M5和全路线图未完成。[本批来源与限定验证](../qa/campaign_naval_recovery_20261116/README.md)。


## 2026-11-16 大名府内外协同反馈

M4第二批补门外定位、内外准备人数、火号时机和过期补救、强攻与撤离目标。28项定向检查及四语/窄窗六图通过；保留提前举火和强攻，不新增保存字段。当前大名府自然内应/强攻路线、完整续玩与人工体验仍待验，M4及全路线图未完成。[本批记录](../qa/campaign_coordination_20261116/README.md)。


## 2026-11-16 江州撤离压力

[江州分路搜索](../qa/campaign_pursuit_20261116/README.md)已接入：原有追兵及付费补军沿两巷搜索，凭实际目击追赶，断后与换路可影响追踪。新增状态保存/profile v2与7条四语同步，12项夹具通过；一次真实direct回放完成两人登船和核心胜利，演义1/4、有接应好汉阵亡。完整M4、全员演义、真人压力和完整恢复仍待完成。

## 2026-11-16 内应路线与连环马可读性

祝家庄在cd197b30追加[内应真实路线](../qa/campaign_inside_20261116/README.md)，正门完整时入庄、七人归营并演义3/3，5项通过。随后连环马新增[破阵条件查看](../qa/campaign_hooks_20261116/README.md)，原判定与HUD共用、四语同步、20项冻结条件/渲染检查通过。前者不作后继来源实战证明，后者不作整关或完整恢复证明；真人、快速强攻和UI整合仍待完成。

## 2026-11-16 战役玩法深化

后继[入口增援与营救交接](../qa/campaign_siege_20261116/README.md)已接入：首次开门引来原有守军，另一入口可形成侧翼；破营、救人、撤离和收军按实际顺序更新目标。保存profile为v3，9条四语同步，16项定向夹具通过；完整样板尚未完成。

该来源追加一条真实正攻回放：夺矿断援、破门攻营、七人返回后自然胜利，5项通过，364.47游戏秒。它覆盖这条实际战场流程；内应绕袭、快速强攻、完整恢复、四语界面与真人趣味仍待验。

用户已要求按[八章路线图](CAMPAIGN_ROADMAP_20261116.md)开发、减少测试。祝家庄首批加入真实小队出击/退守/重新集结和视野约束的情报反馈，新增保存字段与四语同批维护。开发在独立来源，不改正在交接的续玩冻结候选。[本批11项定向夹具](../qa/campaign_squad_20261116/README.md)通过，实际行军、整关平衡与真人趣味待验。本批不等于八章完成、完整战役续玩开放或Steam更新。

## 2026-10-30 推车小批次开发

黄泥冈七位载货者均已接入本人分层与独立轮转，交付/掉车承接轮底及现场轮角，已交付车标签按需显示；公孙胜身体相位配准已修正。最新[原车跟随与轮角接力](../qa/cart_follow_relay_20261030/README.md)补枣车通行限界/绕行与接手原车轮角，95项/12图专项通过，原PNG未改。[分批设计、来源和QA](TRIBUTE_CART_WHEEL_UNIT_20261018.md)保留原始失败、临时阻挡/旧轮角夹具和各批限定资格。

最新[短黄泥冈人物标签](../qa/person_captions_20261030/README.md)将七星、白胜及杨志的名字/血条纳入同一避让层，尺寸不随世界镜头放大，原角色身份/选择与玩法保持。四语小窗口及与车辆卡联用在本批范围内；极窄英文消息拥挤时按优先级收起无空位卡。

本批[剧情状态避让](../qa/story_captions_20261030/README.md)735项/11图显示专项通过：短章英雄/白胜及普通押队的原昏迷/制服/被擒状态以固定尺寸显示，原查看面板和姿态保留。21候选窄窗16卡的布局诊断20.756ms，开销优化仍在近期待办，不计性能通过。

最新[提示布局开销对比](../qa/caption_layout_cost_20261030/README.md)45组新旧布局字段一致、173项/6图；21候选窄窗配对中位17.840→14.090ms（降21.0%），密集旧/新整张PNG同SHA。交付车小增94微秒保留，正常10分钟整帧性能仍未授。

当前为stable源码更新。完整自然握把/步态、空车/装载、不同体型接力配准、其他章节/正常战斗标签可读性与密集布局开销、整关体验和完整续玩仍待完成；Steam仍为下方已交付版本。

## 2026-10-28 Steam更新已交付

来源47168f00的原生219、包内1169、身份20、实际EXE十一场景及键鼠入口操作已验。**Steam default已是Build26260970，四语公告已公开，全新下载与Steam库六文件哈希、实际客户端启动和退出0均已核对。** 本轮未重跑全量52／61；人工整关运输未计通过。完整战役续玩候选未采用，main未合并。[本批交付收据](../qa/steam_release_20261028/README.md)。

## 本轮全量测试已按用户要求停止

全量负例按用户要求停止：27个进程39383项通过，1个取消、24个未启动；完整52／61未通过。当批测试进程已退出，自有锁当时已释放。后续采用针对修改的必要测试。[本批原件](../qa/campaign_progress_recovery_20261026/daming_continue_candidate/evidence/negative_user_stop_20261027_183950/README.md)。当前源码未采用生产，公开战役继续仍关闭。

核对日期：2026-10-28（北京时间）。**本次黄泥冈运输与界面更新已发布Steam；完整开发计划及人工整关试玩仍未完成。** 人物、兵器、服饰和剧情状态先核对《水浒传》百二十回本，具体配色、动作编排与招式数值明示为游戏设计。

## 当前版本与交付

| 项目 | 当前状态 |
| --- | --- |
| GitHub | [winterzh/Liangshan-Heroes / stable](https://github.com/winterzh/Liangshan-Heroes/tree/codex/sync-20260905-stable)：10月30日开发与专项证据按白名单增量同步，具体提交以远端分支历史为准 |
| 主线合并 | 本轮未合并main，当前main为1598c7c0 |
| Steam Windows | default Build **26260970** / Manifest **7760891311054131368**，2026-10-28完成发布验收 |
| 冻结生产来源 | 47168f003cb860271ce8e09e1d4a1fca5a282d58；后继发布收据／文档不改变已上传包 |
| 补丁说明 | [简中、繁中、英文、日文公开公告](https://store.steampowered.com/news/app/5088120/view/680765564125184330) |
| GitHub Releases / Android | 右侧Android 2.0为历史发布；本次未发布Android或创建新的GitHub Release |

本次已交付黄泥冈七车十一担的取车、推空车、装载、交付与倒地接力，任务/HUD/选择指令栏、Esc暂停和四语提示。上次人物形象、动作与场景采用范围仍见[10月20日记录](STEAM_UPDATE_20261019.md)，本次范围见[10月28日记录](STEAM_UPDATE_20261028.md)。未采用美术和完整续玩候选不计入发布。

本批原生整合219项、包内1169项、来源及包内身份各10项、实际EXE十一场景通过。服务器六文件、全新下载与Steam客户端安装文件核对一致，实际客户端启动与退出已验收。以上属于本批发布证据，不代表完整通关、长期性能或全库美术完成。[发布收据](../qa/steam_release_20261028/README.md)、[最终交付记录](../qa/steam_release_20261028/delivery_complete.json)。

## 仍未完成

- 全库人物、剧情变体、头像、自然动作、场景、特效及多尺寸UI仍需补齐。杨林、公孙胜骑乘、邹润动作和陶宗旺／李云新头像仍有候选未采用。
- 完整战役续玩尚未开放。当前中途保存/退出/继续仅支持经典固定30波据守；旧恢复测试的局部通过与中断记录不能当完整恢复通过。
- 完整流程与竞技平衡、真人试玩、约10分钟性能/内存和Android真机验收仍待完成；Steam启动通过不能代替这些要求。

## 后续顺序

1. [黄泥冈七车十一担](../qa/huangnigang_production_20261020/README.md)实现及自动证据已同步stable `f5325c25`：编译包普通路线1206项、九阶段1768项与四语三尺寸24图目检通过。10月28日已补发行包必要检查、键鼠入口操作并发布Steam Build26260970；完整普通键鼠酒计／运输整关和真人体验仍待办，公开战役续玩未开放。
2. 完整战役续玩仍在候选阶段。[b22当前验证](../qa/campaign_progress_recovery_20261026/projectile_filter_candidate/VALIDATION.md)已有高俅核心416项、持久化19案566项及保存216／设置406／启动恢复387／终局重试737项通过；释放失败154项是明确QA永久故障模型。大名府153316双角色八进程1398项完整通过，完整来源、子进程和锁后验闭合；全量负例按用户要求停止，27个进程39383项通过；52／61整组未取得，后续按修改做针对性测试。连环马七进程、高俅造船／败局各三进程、其余章节、云同步与奖励仅一次仍待验；候选未采用或公开开放。
3. 七位载货者均已接入本人分层与独立轮转，交付/掉车承接原车轮底/尺寸/方向；继续握把遮挡、自然步态、空车/装载与不同体型接力、密集标签，再处理其余人物/剧情变体、场景、特效及界面美术。
4. 回归八章与九玩法完整流程，完成真人试玩、性能/内存、切换清理和设备验收。详细条件保留在[开发计划](DEVELOPMENT_PLAN.md)，不由已发布批次替代。

## 从哪里开始

| 需要做什么 | 入口 |
| --- | --- |
| 本机开发 | `D:/AI项目/水浒/开发工程/project.godot` |
| 本机启动 | `D:/AI项目/水浒/开始游戏.cmd` |
| 启动、换机、分支同步 | [源码设置](SOURCE_SETUP.md) |
| 查询每批记录 | [开发日志](WORKLOG.md)、[目录索引](DIRECTORY_INDEX.md)、`qa/` |
| 查看此次更新 | [Steam更新文档](STEAM_UPDATE_20261028.md) |

桌面旧目录保留历史兼容用途，当前开发入口以D盘工程为准。原107个待提交文件已按用户要求全部补交：81份导入设置、26份候选工具/预览源码；候选仍未采用，详见[入库记录](../qa/pending_source_sync_20261020/README.md)。历史源码、原图、玩家数据、失败证据及可恢复归档保持。


## 历史与恢复

旧批次总览已完整归档，[历史全文与恢复说明](../qa/storage_cleanup_20261020/README.md)；历史版本结论不覆盖本页当前状态。

本轮旧缓存去重及入口文档归并见[清理与恢复](../qa/storage_cleanup_20261027/README.md)。

### 2026-11-16 高俅三批任务提示

高俅三次出击的任务正文按战局更新，并显示下一批倒计时。火攻失败后转回常规舰队提示，座船停航后提醒击退余部。22 项定向检查通过，50.75 秒，退出 0，错误 0。[高俅阶段提示验证](../qa/campaign_flagship_escort_20261116/README.md#三批阶段提示)
