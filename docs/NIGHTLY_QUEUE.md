# 水浒自动开发与验收队列（Campaign Rework Queue）

> 适用分支：`codex/sync-20260905-stable`
> 主设计文档：[CAMPAIGN_REWORK_PLAN_20261210.md](CAMPAIGN_REWORK_PLAN_20261210.md)
> 触发方式：人工 `/goal` 推进或后台定时自动化（每天 `01:00–08:00 Asia/Shanghai` 每小时整点运行一轮，每轮新开干净对话）。

## 执行红线与单轮协议（每轮必读）

1. **严格遵守 [AGENTS.md](../AGENTS.md)**：
   - 仅在 `codex/sync-20260905-stable` 分支工作；**严禁**合并 `main`、**严禁**上传或发布 Steam、**严禁**修改或上传玩家存档/凭据/Steam 缓存、**严禁**执行全盘 `git add` 或强推。
   - 推送前核对分支、差异、文件大小与敏感内容，不把无关临时产物混入提交；只读检查无变化时不创建空提交。
2. **独占引擎槽位保护**：
   - 开始任何工作前先检查宿主机正在运行的 `Godot` 进程（含 `Godot_v4.6.3-stable_win64.exe` 或 `LiangshanHeroes.exe`）：
     - 若执行 **C5（600 秒独占 Vulkan 长测）**，要求全机 **0 个**任何项目的 Godot/游戏进程且空闲内存 ≥ 5 GB；否则切勿强杀，记录 `SKIP` 后结束本轮。
     - 若执行其他条目，仅在检测到命令行指向 `D:\AI项目\水浒` 的 Godot 进程或 `LiangshanHeroes.exe` 时 `SKIP`（绝不强杀其他项目进程）。
   - 运行所有 Godot 验证一律使用本机 [godot.local.txt](../godot.local.txt) 路径，并强制设置 `STEAM_DISABLED=1` 与隔离的 `APPDATA` / `LOCALAPPDATA` / `TEMP` / `TMP`；临时产物统一放 `D:\CodexTemp\...` 并于完成后清理。
3. **存档兼容与每幕设计硬约束**：
   - 严守**方案 A**：`campaign.cfg` 通关进度、演义印与 Steam 云档 100% 保留，`classic30` 旧档继续兼容；重塑关卡递增 `profile_id` 并同步更新 `run_campaign_level_state.gd` 声明，绝不维护双套旧关卡脚本。
   - 冻结永久数值成长，严守原著关键人物与因果底线，优先复用 `scripts/defs.gd` 现成原著大将/兵种。
   - 每次新增或修改玩家可见文案须同步补齐 7 门外部语种，确保 `python -X utf8 -B tools/manage_locales.py status` 7/7 100%（`missing=0 extra=0 ph_mismatch=0 esc_nl=0`）。
4. **每轮只完成 1 个条目（完整闭环）**：
   - 领取下方第一个状态为 `[ ]` 且前置依赖已 `[x]` 的条目（若存在超过 90 分钟仍停留在 `[~]` 的异常中断条目，确认无本工程 Godot 进程后可接续收尾）。
   - 先将其改为 `[~]`，完成后跑齐对应验证、同步更新 `docs/WORKLOG.md`、`docs/PROJECT_STATUS.md`、`docs/DEVELOPMENT_PLAN.md`、`docs/SOURCE_SETUP.md`，按逐文件白名单 `git add` 提交并推送 `origin codex/sync-20260905-stable`，回读远端 SHA 后改为 `[x]` 并填写结果摘要。
5. **遇阻不编造、不死循环**：
   - 若某条目需要人工授权或修复 2 轮仍未通过，保留原始失败证据，将该条目改为 `[!]` 并写清阻塞原因与日志路径，结束本轮。

状态说明：`[ ]` 待执行 · `[~]` 执行中 · `[x]` 已完成并推送 · `[!]` 阻塞待人工处理

---

## 活跃任务队列（战役重塑主线 `C0 → C5`）

- [x] **C0｜战役重塑总计划落盘与仓库队列切换**
  - 前置依赖：无
  - 范围：将用户已批准的 2026-12-10 整合定稿计划写入 `docs/CAMPAIGN_REWORK_PLAN_20261210.md`，切换 `docs/NIGHTLY_QUEUE.md` 为 `C0 → C5` 战役重塑队列，并同步入口文档（`DEVELOPMENT_PLAN.md`、`PROJECT_STATUS.md`、`WORKLOG.md`、`SOURCE_SETUP.md`、`docs/README.md`）。
  - 完成记录（2026-12-10）：已完成总计划落盘与队列切换，保留 N5/N6/N7 维护改动在 `codex/sync-20260905-stable`，跳过单独热修直接进入阶段 1。

- [x] **C1-A｜阶段 1A：基础战斗底座体检与 P0 跨关硬伤止血**
  - 前置依赖：C0
  - 范围：修复 `scripts/unit.gd:2982` 单技能英雄 6 级锁技 Bug（解放晁盖等）；修复 `scripts/battle.gd` `nearest_free_gold()` 盲派农民跨迷雾/敌区送死；移除无意义的 `OS.get_name() == "Windows"` 玩法门控；排查窄路口寻路/集火/撤退/预警圈可读性并做定点修复。
  - 验收：专项单测覆盖单技能 1 级学技与避险采金；`combat_controls_regression_qa`、`rts_hud_snapshot_qa`、`crowd_buffer_qa` 全绿；不污染据守战/1v1 共享数值。
  - 完成记录（2026-12-10）：修复 `unit.gd` 单技能大招门控（晁盖 1 级即可学技，4 技能英雄仍保持 6 级大招）；新增 `battle.gd` `_resource_safe_for_auto()` 接入 `nearest_free_gold`/`nearest_resource`/`_eco_workers` 并为 `level3/4/5/8` 补安全伐木兜底（大名府 6/6 与高太尉 4/4 开局农民 0 送死）；清理 `level1`–`level6` 与 `campaign.gd` 无意义 Windows 玩法门控；回归 `combat_controls_regression_qa` 95/95、`rts_hud_snapshot_qa` 38/38、`rts_foundation_regression_qa` 47/47、`rts_economy_rules_qa` 66/66、`input_controls_regression_qa` 122/122、`campaign_controls_regression_qa` 32/32 全绿。

- [x] **C1-B｜阶段 1B：战役三档难度、幂等任务栏、失败降难重试与方案 A 旧中途档升级**
  - 前置依赖：C1-A
  - 范围：`campaign.gd` + `level_base.gd` 新增 `campaign_difficulty`（`easy`/`normal`/`hard`，持久化于 `campaign.cfg` 偏好不改 `records`）及战役难度缩放钩子；`campaign_mission.gd` 补 `recheck_state()` 幂等重检防软锁、多单位并发交互支持与任务栏默认瘦身；`hud.gd` 战败结算补「重开本幕 / 降低难度重试」并避免覆盖必败检查点；`run_official_restore_profile.gd` + `run_campaign_save_version.gd` + `continue_flow.gd` 落地**方案 A**（`CAMPAIGN_REWORK_SLOT_OBSOLETE` 清晰提示 + 「重新出征本幕」直达按钮，`classic30` 与 `campaign.cfg` 100% 保留）。
  - 验收：`manage_locales.py status` 7/7 100%；专项验证三档难度持久化与缩放、战败降难重开、幂等任务重检、方案 A 旧槽拦截与「重新出征本幕」启动、`classic30` 旧档仍正常恢复。
  - 完成记录（2026-12-10）：完成 `campaign.gd`/`level_base.gd`/`battle.gd` 三档战役难度（`easy`/`normal`/`hard`，`campaign.cfg` `[pref]` 持久化且不污染 `Store.OPTIONS` 与据守战）、`campaign_mission.gd` + `run_campaign_mission_state.gd` 0 新增字段落地 `recheck_state()` 幂等重检 + `set_action_parallel()` 并发交互 + 精简任务栏钩子、`hud.gd` 战败「降低难度重试」按钮、`run_official_restore_profile.gd`/`run_slot_store.gd`/`continue_flow.gd`/`menu.gd` 方案 A 退休槽拦截与「重新出征本幕」入口；7 门外语补齐新增 7 条文案（`manage_locales.py status` 7/7 5,388/5,388 100.0%，`missing=0 extra=0 ph_mismatch=0 esc_nl=0`）；`MissionState` 与全 8 关 `LevelState.audit_declarations()`、专项 36/36 验收及 `campaign_controls_regression_qa` 32/32 全绿。

- [x] **C2｜阶段 2：极简战前简报 + 第 1 幕《大闹野猪林》样板重塑**
  - 前置依赖：C1-B
  - 范围：`menu.gd` 区分「继续当前战局」与「推荐下一幕」（保留 8 幕自由点选）；新增 `scripts/campaign_briefing.gd` 一屏纯信息战前简报（主角/核心目标/威胁/败因/演义挑战/技能速览/三档难度/出征）；重塑 `scripts/levels/level6_yezhulin.gd`（升 `YEZHU_ID = "campaign_level6_v2"` 并更新 `run_campaign_level_state.gd`）：开局直进战斗、修复首步引导与真潜行、恢复鲁智深完整技能组 1 分钟内拦棍逼降并修复两解差留命真选择、林冲转可操作英雄双人技能破陆谦伏兵、双脱离路线到西林口直接结算（删除空走与强制歇脚）。
  - 验收：`manage_locales.py status` 7/7 100%；`LevelState.audit_declarations("level6")` 全过；第 1 幕 4 路径防软锁（正常通 / 提前强救或越序 / 两进程真 Vulkan 存读档 / 战败重开与降难）+ Build `27252273` `level6` 旧槽方案 A 拦截与一键重开 + 策略差异对照 + `1280×720` 简报与战内 UI 8 语无干涉。
  - 完成记录（2026-12-10）：新增 `scripts/campaign_briefing.gd` 一屏战前简报与 `menu.gd`「推荐下一幕」入口（保留 8 幕自由点选）；重塑 `scripts/levels/level6_yezhulin.gd`（升 `YEZHU_ID = "campaign_level6_v2"`、同步 `run_campaign_level_state.gd`/`run_campaign_progress_intent.gd`/`run_unit_graph.gd`/`run_unit_state.gd`/`campaign_mission.gd`，并将 `campaign_level6_v1` 登记入 `RETIRED_CAMPAIGN_PROFILES`），同时修复 `campaign_mission.gd` `_recheck_active` 元数据泄漏与 `run_slot_store.gd` `_validate_json_document()` 方案 A 提前路由；7 门外语补齐 95 条文案（`manage_locales.py status` 7/7 5,483/5,483 100.0%，`missing=0 extra=0 ph_mismatch=0 esc_nl=0`）；全套验收全绿：`LevelState.audit_declarations("level6")` & `MissionState.audit_declarations()` PASS、第 1 幕 4 路径与策略对照 28/28 PASS（7.5s 触战，双雄技能 vs 站撸留血 `860 vs 624`）、`campaign_controls_regression_qa` 32/32 PASS、`campaign_level6_v2` 两进程真 Vulkan 存读档 8/8 + 13/13 PASS（0 报错，含真实结算与 3/3 演义印落盘）、Build `27252273` `campaign_level6_v1` 旧槽方案 A 拦截与一键重开 8/8 + 10/10 PASS（0 报错，保留通关/演义印且 `classic30` 正常恢复）、`1280×720` 真 Vulkan 8 语简报/选关/战斗 HUD 几何巡检 66/66 PASS（0 报错）。

- [x] **C3-2｜阶段 3：第 2 幕《智取生辰纲》重塑**
  - 前置依赖：C2
  - 范围：重塑 `scripts/levels/level1_huangnigang_short.gd`（升 `HG_ID = "campaign_level1_v3"`）：砍 40s 开局死等并开放预走位；杨志/虞候动态巡视引目；将 21 次串行搬车与 14 个按钮合并为并行自动装运 + 35–40s 药效渐退杨志挣扎追赶压迫；校准阮小五超标数值与第 7 车撤离圈偏差；强夺线恢复朴实兵器主动技。
  - 验收：`manage_locales.py status` 7/7 100%；`LevelState.audit_declarations("level1")` 全过；第 2 幕 4 路径防软锁、两进程真 Vulkan 存读档、智取 vs 强夺对照及方案 A 旧槽拦截全绿。
  - 完成记录（2026-12-10，结合 ChatGPT 协同评审定稿）：重塑 `scripts/levels/level1_huangnigang_short.gd`（升 `HG_ID = "campaign_level1_v3"`、`level1_unit_graph_v3`/`level1_unit_state_v3`，将 `campaign_level1_v2` 登记入 `RETIRED_CAMPAIGN_PROFILES`，同步 `run_campaign_level_state.gd` 50 字段与 `campaign_mission.gd` 3 枚新快捷按钮）：15 人押队贴近冈顶开场（`~8.0s` 触发杨志盘问，白胜近坡 `6.0s` 入场，砍 40s 死等）；实装三级疑心（`0–39 镇定 / 40–79 起疑 / 80–100 盘查 4.5s 补救窗` + `吴用 · 借话消疑 -30` 主动化解，败露无缝转强夺）；并行近身自动取车/弃枣装车/不可逆交付（7 车交付点全收拢进 `WITHDRAW_RADIUS=215px`）+ 38s 药效渐退软倒计时（10s 预警，0s 杨志与 2 虞候 5 军汉挣扎醒转追击，绝不硬败）；校准阮小五（`235/20/90`）并恢复七星朴实近战 1 级主动技（0 仙侠召唤）。7 门外语补齐 97 条（`manage_locales.py status` 7/7 **5,580/5,580 100.0%**，`missing=0 extra=0 ph_mismatch=0 esc_nl=0`）；全套验收全绿：`LevelState("level1")` & `MissionState` PASS、4 路径与策略对照 25/25 PASS（智取 17.0s 并行出冈 4/4 印且药效余 19.8s；强夺开技能 `1329 HP / 13.0s` 胜站撸 `1262 HP / 15.0s`）、`campaign_controls` 32/32 PASS、`1280×720` 真 Vulkan `v3` 两进程存读档与 4/4 演义印落盘 8/8 + 10/10 PASS（0 报错）、Build `27252273` `v2` 方案 A 拦截与一键重开 6/6 + 8/8 PASS（0 报错）、8 语简报与战斗 HUD 巡检 13/13 PASS（0 报错）。

- [x] **C3-3｜阶段 3：第 3 幕《醉打蒋门神》重塑**
  - 前置依赖：C3-2
  - 范围：重塑 `scripts/levels/level7_kuaihuolin_short.gd`（升 `KUAI_ID = "campaign_level7_v2"`）：缩图至 36–40 格、酒望改 3 种稳态战术增益并删除 `0.64` 随机抽风移速、修通 `稳住酒势 +20% 攻`、`玉环步` 累计位移判定与 `drunk==0` 漏洞；启用 `defs.gd` `jiang_thug` 补齐「闹酒店」第一段清打手与施恩辅助技；蒋门神缩 CD 至 `~4.0s` + 半血二阶段连击，击败即胜（砍掉 27s 施恩跑图）。
  - 验收：`manage_locales.py status` 7/7 100%；`LevelState.audit_declarations("level7")` 全过；第 3 幕 4 路径防软锁、两进程真 Vulkan 存读档、站撸 vs 走位反击对照及方案 A 旧槽拦截全绿。
  - 完成记录（2026-12-10，结合 ChatGPT 协同评审定稿）：重塑 `scripts/levels/level7_kuaihuolin_short.gd`（升 `KUAI_ID = "campaign_level7_v2"`、`level7_unit_graph_v2`/`level7_unit_state_v2`，将 `campaign_level7_v1` 登记入 `RETIRED_CAMPAIGN_PROFILES`，同步 `run_campaign_level_state.gd` 41 字段、`run_visual_graph.gd`、`run_level7_visual_state.gd` 与 `campaign_mission.gd`）：保留 60×38 实景与酒肆支路同时将起步前移至 `(14,19)`（4 家饮酒+挑衅 `16.8s`、零喝直冲 `11.0s`）；实装互斥三稳态酒势（烈酒攻+20% / 缓酒减伤20% / 醒神酒冷却-20%，彻底清除 `0.64` 随机抽风移速且 `drunk==0` 零缺陷）；启用 `defs.gd` `jiang_thug` 落地「闹酒店」4 打手混战 + 施恩外围「递酒助威」回血提速；实装安全落点「玉环步」滑步与累计位移判定、兑现「稳住酒势」真 `+20%` 攻、破绽期「鸳鸯脚」高额破招爆发、蒋门神 `4.0s` 节拍与半血二阶段连招，击败即立誓退店直结（砍 27s 施恩跑图）。7 门外语补齐 96 条（`manage_locales.py status` 7/7 **5,676/5,676 100.0%**，`missing=0 extra=0 ph_mismatch=0 esc_nl=0`）；全套验收全绿：`LevelState("level7")` & `MissionState` PASS、4 路径与策略对照 20/20 PASS（躲招反击 **胜·余血 366.5 / 15.9s / 4 破招** vs 纯站撸 **败·0 HP**；4/4 演义印全通）、`campaign_controls` 32/32 PASS、`1280×720` 真 Vulkan `v2` 两进程存读档与 4/4 印落盘 9/9 + 11/11 PASS（0 报错）、Build `27252273` `v1` 方案 A 拦截与一键重开 6/6 + 8/8 PASS（0 报错）、8 语 UI 几何巡检 13/13 PASS（0 报错）。

- [x] **C3-4｜阶段 3：第 4 幕《江州劫法场》重塑**
  - 前置依赖：C3-3
  - 范围：重塑 `scripts/levels/level2_jiangzhou_rts.gd`（升 `JIANG_ID = "campaign_level2_v3"`）：清理燕顺/张顺/张横魔幻召唤技、`hero_start_rank=1`；西补给棚左移脱离 170px 禁领圈、南巷箭楼移离燕顺出生点、消除穿蜡像人墙；北门主力追兵（含骑兵）直插西巷迫使精锐断后、南巷清马军并连通白龙庙形成真抉择；宋戴移速 `50→64`、共享单码头自动登船与自动凯旋（砍掉 8 步审批流）。
  - 验收：`manage_locales.py status` 7/7 100%；`LevelState.audit_declarations("level2")` 全过；第 4 幕 4 路径防软锁、两进程真 Vulkan 存读档、西巷 vs 南巷双路线对照及方案 A 旧槽拦截全绿。
  - 完成记录（2026-12-10，结合 ChatGPT 协同评审定稿）：重塑 `scripts/levels/level2_jiangzhou_rts.gd`（升 `JIANG_ID = "campaign_level2_v3"`、`level2_unit_graph_v2`/`level2_unit_state_v2`，将 `campaign_level2_v2` 登记入 `RETIRED_CAMPAIGN_PROFILES` 与 `HISTORICAL`，同步 `run_campaign_level_state.gd` 42 字段、`campaign_environment.gd`/`run_map_state.gd` 广场围观外移、`menu.gd` 非 standalone 源码载入宽限）：剥离燕顺/张顺/张横魔幻召唤/分身/时停并恢复全员 1 级朴实武技（`hero_start_rank=1`，含晁盖 `chao_rally`）；西补给棚左移至 `(10,22)` 脱离 170px 禁领圈、南巷箭楼移至 `(31,35)` 距燕顺出生 `244px`、围观人群移出主路消除穿蜡像；两路并列就位 `3.95s` + 李逵排头战意爆发 + 平行解缚宋戴；北门三波有限骑步追兵（每波 6 人含 2 骑，西巷 4 人 vs 南巷 2 人 2 倍压力，严封 3 波/18 人上限，拦报信官差 `+12s`）；宋戴移速 `50→64`、自动跟随就近护卫、张顺张横白龙庙自动迎候、共享宽口径江边码头自动登船与收齐自动凯旋（另留 `jiang_depart` 随时开船不软锁）。7 门外语补齐 100 条（`manage_locales.py status` 7/7 **5,776/5,776 100.0%**，`missing=0 extra=0 ph_mismatch=0 esc_nl=0`）；全套验收全绿：`LevelState("level2")` & `MissionState` PASS、4 路径与双路线/技能策略对照 **33/33 PASS**（技能流 `1013 HP / 9 杀` vs 站撸 `823 HP / 4 杀`；4/4 演义印全通）、`campaign_controls` **32/32 PASS**、`1280×720` 真 Vulkan `v3` 两进程存读档（含 Wave 2 12 追兵恢复与 4/4 印落盘）**8/8 + 11/11 PASS（0 报错）**、Build `27252273` `v2` 方案 A 拦截与一键重开 **6/6 + 8/8 PASS（0 报错）**、8 语 UI 几何巡检 **13/13 PASS（0 报错）**。

- [x] **C3-5｜阶段 3：第 5 幕《三打祝家庄》重塑**
  - 前置依赖：C3-4
  - 范围：重塑 `scripts/levels/level3_zhujiazhuang_rts.gd`（升 `ZHU_ID = "campaign_level3_v4"`）：`train_clock 90→35s`、`raid_clock 150→65s`；启用 `defs.gd` 现成祝龙、祝彪（或栾廷玉）镇庄；孙立加外围前置堵死 35s 偷家逃课；做实正门佯攻牵动庄内主力令偏门空虚；破主庄且救人后直接结算（砍掉 1440px 伤员空跑与宋江打卡）。
  - 验收：`manage_locales.py status` 7/7 100%；`LevelState.audit_declarations("level3")` 全过；第 5 幕 4 路径防软锁、两进程真 Vulkan 存读档、正攻 vs 断援偏门对照及方案 A 旧槽拦截全绿。
  - 完成记录（2026-12-10，结合 ChatGPT Batch 2 评审定稿）：重塑 `scripts/levels/level3_zhujiazhuang_rts.gd`（升 `ZHU_ID = "campaign_level3_v4"`、`level3_unit_graph_v2`/`level3_unit_state_v2`，将 `campaign_level3_v3` 登记入 `RETIRED_CAMPAIGN_PROFILES` 与 `HISTORICAL`，同步 `run_campaign_level_state.gd` 53 字段）：采纳 ChatGPT 建议取消机械夺矿钥匙、改做真实守军调度——偏门开局由栾廷玉率精锐重兵镇守（侧门守军 HP `1010`），正门持续佯攻 6 秒将栾廷玉与大部偏门守军南调（偏门守军 HP 骤降至 `155`），创出可反复制造的 25 秒空虚窗令孙立开门耗时由 `5.0s` 减半至 `2.5s`；启用三名差异化原著大将（祝龙镇正门、祝彪 65s 领南营出击、栾廷玉守偏门机动回防），压缩 `train_clock 90→35s`、`raid_clock 150→65s`、开局即配 6 兵先遣队与双雄 1 级武技（`hero_start_rank=1`）；牢院近身清敌即自动脱困，主庄已破且七人脱困（先后顺序不限）即刻凯旋（彻底砍除 1440px 伤员空跑与宋江打卡）。7 门外语补齐 108 条（`manage_locales.py status` 7/7 **5,884/5,884 100.0%**，`missing=0 extra=0 ph_mismatch=0 esc_nl=0`）；全套验收全绿：`LevelState("level3")`（53 字段）& `MissionState` PASS、4 路径与佯攻调兵策略对照 **22/22 PASS**、`campaign_controls` **32/32 PASS**、`1280×720` 真 Vulkan `v4` 两进程存读档（含佯攻窗口+三将+擒扈三娘恢复与 3/3 印落盘）**9/9 + 11/11 PASS（0 报错）**、Build `27252273` `v3` 方案 A 拦截与一键重开 **6/6 + 8/8 PASS（0 报错）**、8 语 UI 巡检 **13/13 PASS（0 报错）**。

- [x] **C3-6｜阶段 3：第 6 幕《大破连环马》重塑**
  - 前置依赖：C3-5
  - 范围：重塑 `scripts/levels/level4_lianhuanma_rts.gd`（升 `LIAN_ID = "campaign_level4_v2"`）：实装「钩倒一马、连环俱翻」（75% 未破阵免伤 + 破阵 2.5s 翻马晕/25% 伤/连锁拽翻 1–2 骑）；修 `gou_lian` 2 人口倒挂；增 45s 韩滔前锋试探、`95s/185s` 波次，拆辎重营改给资源缴获而非 +45s 干等；教场木桩 400 HP + 全军钩镰增益；砍 110s 投石车绕南，大营前补箭楼与 `peng_qi`/呼延灼真决战。
  - 验收：`manage_locales.py status` 7/7 100%；`LevelState.audit_declarations("level4")` 全过；第 6 幕 4 路径防软锁、两进程真 Vulkan 存读档、硬冲 vs 钩镰破阵对照及方案 A 旧槽拦截全绿。
  - 完成记录（2026-12-10，结合 ChatGPT Batch 2 评审定稿）：重塑 `scripts/levels/level4_lianhuanma_rts.gd`（升 `LIAN_ID = "campaign_level4_v2"`、`level4_unit_graph_v2`/`level4_unit_state_v2`，将 `campaign_level4_v1` 登记入 `RETIRED_CAMPAIGN_PROFILES`，同步 `run_campaign_level_state.gd` 39 字段与 `run_level4_unit_contract.gd`）：按 ChatGPT 建议落地连环马明确三态——未破阵铁索连环 `70%` 高减伤 → 一次性钩破（剥离 `LINK_SOURCE=4705`、`22%` 直伤 + `2.2s` 翻马眩晕，并**非递归**连锁拽翻至多 2 匹邻骑各 `12%` 直伤 + `2.0s` 眩晕，单钩 6 骑必破 `3/6` 绝不无限晕锁） → 永久解链由刀弓主力集火收割；`gou_lian` 回归 `1` 人口专克骑兵；开局 0 秒即可破链，可选 400 HP 教场木桩合击奖励全军钩镰强化与 `lhm_training` 印；新增 40s 韩滔前锋试探（4 护卫，击败即生擒）、`90s/155s` 两路波次（清波东推提前 12s 触发南路）、拆辎重营即时缴获 `+140金/+80木` 彻底砍除 `+45s` 干等；移除 110s 投石车绕南，大营前新增 2 座箭楼 + 天目将彭玘 + 呼延灼真决战。7 门外语补齐 87 条（`manage_locales.py status` 7/7 **5,971/5,971 100.0%**，`missing=0 extra=0 ph_mismatch=0 esc_nl=0`）；全套验收全绿：`LevelState("level4")`（39 字段）& `MissionState` PASS、4 路径与混编钩镰 vs 纯硬冲策略对照 **22/22 PASS**（混编钩镰击杀 `2/6` 完胜纯硬冲 `0/6`，4/4 演义印全通）、`campaign_controls` **32/32 PASS**、`1280×720` 真 Vulkan `v2` 两进程存读档与 4/4 印落盘 **8/8 + 10/10 PASS（0 报错）**、Build `27252273` `v1` 方案 A 拦截与一键重开 **6/6 + 8/8 PASS（0 报错）**、8 语 UI 巡检 **13/13 PASS（0 报错）**。

- [x] **C3-7｜阶段 3：第 7 幕《智取大名府》重塑**
  - 前置依赖：C3-6
  - 范围：重塑 `scripts/levels/level8_daming_rts.gd`（升 `DAMING_ID = "campaign_level8_v2"`）：西外营 45s 袭扰倒逼抢富矿；补回 3 组元宵巡逻（暴露半径 96px）盘活蔡福家重整伪装；翠云楼火号改为失效城门设防+箭楼停火 60s（与攻城互补且照拿演义印）；启用 `defs.gd` `wen_da` 闻达解枷 3s 后率骑步截杀主街，护二将冲出南门即结算。
  - 验收：`manage_locales.py status` 7/7 100%；`LevelState.audit_declarations("level8")` 全过；第 7 幕 4 路径防软锁、两进程真 Vulkan 存读档、潜入里应外合 vs 强攻对照及方案 A 旧槽拦截全绿。
  - 完成记录（2026-12-10，结合 ChatGPT Batch 2 评审定稿）：重塑 `scripts/levels/level8_daming_rts.gd`（升 `DAMING_ID = "campaign_level8_v2"`、`level8_unit_graph_v2`/`level8_unit_state_v2`，将 `campaign_level8_v1` 登记入 `RETIRED_CAMPAIGN_PROFILES`，同步 `run_campaign_level_state.gd` 39 字段与 `run_level8_unit_contract.gd`）：采纳 ChatGPT 建议建立**双线时间协同**——城外开局 6 兵与吴用/鲁智深/武松默认稳守（给足 15–25s 城内安心微操窗），西外营仅在 `45s`/`100s` 发动两波有限袭扰（拔营独占西侧富金矿）；城内增设 3 组元宵灯巡（6 兵，`96px` 盘查 + `1.6s` 零漂移疑心宽限 + 蔡福家安全屋 `3s` 重整乔装，且永不重置已完成阶段）；翠云楼举火改为**永久瘫痪南门设防**（`fortification_damage_mult 0.25→1.0`、血量压至 `700`）+ 城内箭楼熄火 `60s` + 调离巡防与预备队 `30s`（即使 30s 结束城门削弱仍永久保留）；启用 `defs.gd` 大刀闻达（`620/26/96`），解枷即发 **9 秒提前预警**率 6 名骑步沿主街截杀，卢俊义与石秀自动跟随护卫冲出南门即刻凯旋（外军强攻零软锁）。7 门外语补齐 121 条（`manage_locales.py status` 7/7 **6,092/6,092 100.0%**，`missing=0 extra=0 ph_mismatch=0 esc_nl=0`）；全套验收全绿：`LevelState("level8")`（39 字段）& `MissionState` PASS、4 路径与举火永久破防策略对照 **25/25 PASS**、`campaign_controls` **32/32 PASS**、`1280×720` 真 Vulkan `v2` 两进程存读档（含箭楼熄火/闻达预警/6 灯巡恢复与 3/3 印落盘）**8/8 + 10/10 PASS（0 报错）**、Build `27252273` `v1` 方案 A 拦截与一键重开 **6/6 + 8/8 PASS（0 报错）**、8 语 UI 巡检 **13/13 PASS（0 报错）**。

- [x] **C3-8｜阶段 3：第 8 幕《三败高太尉》重塑**
  - 前置依赖：C3-7
  - 范围：重塑 `scripts/levels/level5_gao_rts.gd`（升 `GAO_ID = "campaign_level5_v3"`）：三波压紧 `90s/210s/340s` + 清波提前触发 + 补给营持续续航（拆东岸船坞减半三批护卫船）；战船与高俅海鳅船补标志技（240 射程反岸塔白嫖 + 督战鼓）；火攻简化操作+连环船连锁焚烧；陆路启用 `defs.gd` 十节度使名将 + 我方 `hero_cap=6`；座船 25% 血搁浅即触发残局封港→凿船擒高俅，押回主码头直接大结局。
  - 验收：`manage_locales.py status` 7/7 100%；`LevelState.audit_declarations("level5")` 全过；第 8 幕 4 路径防软锁、两进程真 Vulkan 存读档、火攻擒俘 vs 直接迎战对照及方案 A 旧槽拦截全绿。
  - 完成记录（2026-12-10，结合 ChatGPT Batch 2 评审定稿）：重塑 `scripts/levels/level5_gao_rts.gd`（完整保留原生梁山实景 `paint_map`/`decorate` 与 `refresh_restored_liu_return`，升 `GAO_ID = "campaign_level5_v3"`、`level5_unit_graph_v2`/`level5_unit_state_v2`，将 `campaign_level5_v2` 登记入 `RETIRED_CAMPAIGN_PROFILES` 与 `HISTORICAL`，同步 `run_campaign_level_state.gd` 41 字段、`run_level5_unit_contract.gd` 与 `campaign_mission.gd`）：压缩三波节拍至 `55s/145s/250s` 并实装清波提前 `10s` 触发；官军战船与海鳅座船升至 `240` 射程压制岸塔迫使正面水战，我方 `hero_start_rank=1` 且 `hero_cap=6`；启用 5 名十节度使波次名将（王焕、梅展、张开、王文德、段鹏举）；摧毁东岸官军船坞在第三批出发前直接减半护航舰队（`6→3`）；实装高俅座船 `+15%` 督战鼓光环（`DRUM_AURA_SOURCE=5801`）；火船备妥后新增一键点燃 `gao_ignite_now`（`14%` 瞬爆 + `1.0s` 延迟非叠层连锁蔓延至多 4 邻舰 + `7s` 25% 持续灼烧）；座船 `<=25%` 血即搁浅停航（`defeat_outcome="subdued"` 防爆发跳过），清敌后阮船贴近自动封港→张顺 `3.5s` 自动凿船→返港自动上岸→64 速押抵忠义堂迎来终幕大捷（全部 `campaign_controls_regression_qa` 押俘不变量 100% 保留）。7 门外语补齐 103 条（`manage_locales.py status` 7/7 **6,195/6,195 100.0%**，`missing=0 extra=0 ph_mismatch=0 esc_nl=0`）；全套验收全绿：`LevelState("level5")`（41 字段）& `MissionState` PASS、4 路径与拆船坞减半/连锁焚舰对照 **22/22 PASS**、`campaign_controls` **32/32 PASS**、`1280×720` 真 Vulkan `v3` 两进程存读档（含火船灼烧/搁浅座船/5 名节度使恢复与 4/4 印落盘）**8/8 + 10/10 PASS（0 报错）**、Build `27252273` `v2` 方案 A 拦截与一键重开 **6/6 + 8/8 PASS（0 报错）**、8 语 UI 巡检 **13/13 PASS（0 报错）**。

- [x] **C4｜阶段 4：章回事件路线舆图、展示型梁山聚义录与结算页升级**
  - 前置依赖：C3-8
  - 范围：新增 `scripts/campaign_map_view.gd`（8 幕章回事件节点舆图）与 `scripts/campaign_chronicle.gd`（由 `Campaign.records` 派生的纯展示型「梁山聚义录」，零数值被动）；升级 `scripts/hud.gd` 结算页按关卡性质区分标题氛围并加 2~3 句跨幕衔接文案与直达舆图/下一幕。
  - 验收：`manage_locales.py status` 7/7 100%；`1280×720` 8 语真 Vulkan 几何审计（主菜单/舆图/聚义录/简报/结算页 0 重叠、0 溢出、0 越界）。
  - 完成记录（2026-12-10）：新增 [campaign_chronicle.gd](file:///d:/AI项目/水浒/开发工程/scripts/campaign_chronicle.gd)（100% 由 `Campaign.records` 实时只读派生的纯展示型「梁山聚义录」，零新增持久化字段、零永久数值被动，呈现 8 幕通关数/演义印/留名好汉头像与章回记述）与 [campaign_map_view.gd](file:///d:/AI项目/水浒/开发工程/scripts/campaign_map_view.gd)（北宋水墨八幕路线画卷 + 固定尺寸头像徽章节点 + 宽幅底部章回卷宗栏，8 语天然零重叠，支持键盘左右切换/回车查看简报与一键切回卡片总览）；升级 [menu.gd](file:///d:/AI项目/水浒/开发工程/scripts/menu.gd)（剧情入口直达路线舆图，保留 `_make_card()` 与传统 8 卡总览互切，战后点「战役地图」自动回到舆图）与 [hud.gd](file:///d:/AI项目/水浒/开发工程/scripts/hud.gd)（0 新增实例字段，8 幕胜利结算升级为独立章回氛围主标题 + 跨幕叙事衔接文案，保留战绩滚区充足高度）。注：本步尝试联网咨询 ChatGPT 时触发 Cloudflare Turnstile 人机验证，严格遵守安全红线未绕过并按既定设计原则自主落地。7 门外语补齐 55 条（`manage_locales.py status` 7/7 **6,250/6,250 100.0%**，`missing=0 extra=0 ph_mismatch=0 esc_nl=0`）；`campaign_controls_regression_qa` **32/32 PASS**；`1280×720` 真 Vulkan 8 语舆图/聚义录/升级结算页几何审计 **20/20 PASS（0 警告、0 报错）**。

- [x] **C5｜阶段 5：战役重塑大版本 8 语全检、全幕回归、拆包探针与 600 秒长测**
  - 前置依赖：C4
  - 范围：全 8 幕 × 8 语 `1280×720` 真 Vulkan UI 几何复验；全 8 幕 4 路径回归 + Build `27252273` `classic30` 旧档兼容 + Build `27252273` 八幕旧中途档方案 A 拦截与一键重开复验；冻结导出 7 文件 `Windows Steam Split` 候选包 + `steam_package_probe.gd` 全绿 + 3 DLL `exe_smoke` + 离线冒烟 + 宿主机空闲窗口独占 600 秒六入口 Vulkan Forward+ 长测全绿（严禁自动合并 `main` 或上传 Steam，达标后待用户最终授权发版）。
  - 验收：全项绿灯且 600 秒长测 `P95 ≤ 16.7 ms` / `P99 ≤ 33.3 ms` / 0 警告 / 0 孤儿节点 / `passed: true`。
  - 完成记录（2026-12-10，C0–C5 全线收官，未动 `main`、未上传 Steam）：
    - **8 语词典与核心无头回归**：`manage_locales.py status` 7/7 启用语种 **6,250/6,250（100.0%，`missing=0 extra=0 ph_mismatch=0 esc_nl=0`）**；`combat_controls_regression_qa` **95/95 PASS**、`campaign_controls_regression_qa`（`ContinueFlow` 结算后）**32/32 PASS**。
    - **8×8 Vulkan 全矩阵与 Build `27252273` 兼容闭环**：`1280×720` 真 Vulkan Forward+ 5 阶段独立进程 **62/62 PASS（0 报错）**——覆盖 `MissionState` 与全 8 关 `LevelState.audit_declarations()`、全 64 屏 `CampaignBriefing`（8 幕 × 8 语）+ 8 语 `CampaignMapView` + 8 语 `CampaignChronicle` 几何全过（29/29）、全部 8 份 Build `27252273` 退役战役槽（`campaign_level6_v1` / `campaign_level1_v2` / `campaign_level7_v1` / `campaign_level2_v2` / `campaign_level3_v3` / `campaign_level4_v1` / `campaign_level8_v1` / `campaign_level5_v2`）方案 A 精确拦截返回 `CAMPAIGN_REWORK_SLOT_OBSOLETE` 且 `campaign.cfg` 8 幕通关与 **29/29 演义印** 100% 完好（4/4 + 19/19）、Build `27252273` `classic30` 官方跨版本双进程续玩恢复并推进 `+24` physics ticks（3/3 + 7/7）。
    - **冻结 `Windows Steam Split` 候选导出、包内探针与双模态离线冒烟**：基于 `7b8e97e3` 与 `HEAD` 官方 `build_identity.py` 冻结导出 `import`（74.79s）/ `export`（83.72s）全退出 `0`、0 报错、工作区 0 未跟踪残留；`content_version` `source-v1:996942b9f934409fc19871c225a2b51010bc004381cd561dd38c743da5f28974`，`SPLIT_ID` `eaeb0fab0da823cbf202ef46601571d8bde132667e7bd50b477af9141c729a79`（`LiangshanHeroes.exe` `104,886,784` B SHA-256 `d172e407132282594f00322cf2fb648c43eeb408ab48d7d600f8b2c151e284a4`；`LiangshanHeroes.pck` `1,756,646,444` B SHA-256 `86f7f6d1f5faa0b8c2a19d7e8f62b2b56b9ae339541736bd0cc147dddaaccb7b`）；`steam_package_probe.gd` **1,748/1,748 PASS**（175 份打包脚本含 `campaign_briefing.gd`/`campaign_chronicle.gd`/`campaign_map_view.gd`、8 语 6,250 词条、`mismatch_count=0`、109 传记与字体全过）；3 枚原生 DLL `exe_smoke` 实载哈希一致（`rc=0`，14.43s）及 `1280×720` Vulkan 离线冒烟（`rc=0`，10.97s）均 0 报错。
    - **独占 600 秒六入口 Vulkan Forward+ 长测全绿**：在宿主机 0 并发 Godot/游戏进程、可用内存 `10.47 GB` 窗口实跑 `611.675` 秒（10 完整分钟、**35 次场景进出**，RTX 4060 Laptop GPU / Vulkan `1.4.357` Forward+），**281/281 检查项全过、退出码 `0`、0 警告、0 孤儿节点**、`campaign.cfg` 字节未变；各完整分钟最高 **P95/P99 为 `14.279 / 14.649 ms`**（峰值 DrawCall `1,382`，最差单帧 `426.094 ms`）；热基线后 `working_set` `+29.2 MiB`、`private_bytes` `+30.4 MiB`、`godot_static` `+0.3 MiB`、`render_texture` `-0.7 MiB`、`render_buffer` `-1.3 MiB`、`render_video` `-2.0 MiB`、`object_count` `-11`、`resource_count` `+2`、`node_count` `0`，全项 `recovery_passed=true`、`monotonic_growth_detected=false`（`passed: true`, `acceptance_eligible: true`, `failures: []`，收据位于 `D:\CodexTemp\shuihu_c5_soak_20261210\out\campaign_mode_soak.json`）。

---

## 已归档维护批次（2026-12-09 ~ 2026-12-10，N1–N7）

- `[x]` **N1**（2026-12-09）：8 语 `steam_presence.gd` + Build `27231033` 登记 + 工具适配（`115/115 PASS`）。
- `[x]` **N2**（2026-12-09）：Build `27231033` 9 模式 27 进程旧档兼容闭环（`261/261 PASS`）。
- `[x]` **N3**（2026-12-09）：8 语 Windows Split 候选导出 + `steam_package_probe` `1,742/1,742 PASS` + 离线冒烟。
- `[x]` **N4**（2026-12-09）：8 语新版独占 600 秒六入口 Vulkan 长测全绿（`P95/P99 14.223/14.594 ms`，已随 Build `27250046`/`27252273` 上线）。
- `[x]` **N5**（2026-12-09）：剩余 7 幕 × 8 语 808 屏真 Vulkan UI 修复（含 230 处字面 `\n` 与非简中悬浮条存档修复，留于 `stable`）。
- `[x]` **N6**（2026-12-09）：140 敌群交战热路径零字段优化（`-9.3%~-19.5%`，420 帧 SHA-256 7/7 比特一致，留于 `stable`）。
- `[!]` **N7**（2026-12-10）：Build `27250046`/`27252273` 真实 `SPLIT_ID` 纠偏 + Build `27252273` 27 进程旧档闭环 `270/270 PASS` + `d1b3810c` 冻结导出探针 `1,742/1,742 PASS` 均已全绿；按用户确认跳过单独维护热修，独占 600 秒长测并入战役重塑大版本 **C5** 统一验收。

---

## 执行日志

- `2026-12-10 14:46`：完成 **C0**，将用户批准的 2026-12-10 整合定稿计划正式写入 `docs/CAMPAIGN_REWORK_PLAN_20261210.md`，归档 N1–N7 维护批次并将活跃队列切换为 `C0 → C5` 战役重塑主线。下一待执行条目：**C1-A**。
- `2026-12-10 20:36`：完成 **C5**，战役重塑主线 **C0 → C5 全部 12 项队列条目 100% 绿灯收官**（8 语 6,250 词条 100.0%、8×8 Vulkan 全矩阵 + Build `27252273` 八幕方案 A 与 `classic30` 兼容 62/62 PASS、冻结 `Windows Steam Split` 候选导出与 `steam_package_probe.gd` 1,748/1,748 PASS、3 DLL `exe_smoke` 与 `1280×720` Vulkan 离线冒烟 0 报错、独占 600 秒六入口 Vulkan 长测 611.675s / 35 次切换 / 281/281 PASS / P95 14.279 ms / P99 14.649 ms / 0 警告 / 0 孤儿节点）。未动 `main`、未上传 Steam，等待用户试玩验味与最终发版授权。
