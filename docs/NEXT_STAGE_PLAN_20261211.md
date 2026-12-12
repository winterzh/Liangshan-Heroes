# 《水浒英雄传：八幕战役》后续开发总计划（Build 27310426 后 · 2026-12-11 定稿）

> 适用分支：`codex/sync-20260905-stable`（未获明确授权严禁合并 `main` 或上传 Steam）
> 配套执行队列：[NIGHTLY_QUEUE.md](NIGHTLY_QUEUE.md)（`D0 → D4`，12 条原子任务）
> 协同评审基线：Steam Windows Build `27310426`（源码 `75ad8ab3` / 文档收尾 `bc72d851`），经两轮 ChatGPT（6 Pro）协同制作人评审并逐行对照本地源码定稿。

## 1. 核心战略与冻结边界

未来 6 周主目标：**让 Build `27310426` 已经具备的八幕战役与 RTS 品质，真正被第一次打开游戏的玩家看见、听见、玩懂**，并做一次严格止损的长尾重玩验证。

- **本轮明确冻结**：第 9–12 幕新战役、大规模永久成长、全球竞争排行榜与服务端反作弊、每周固定更新承诺、全库 164 单位无差别美术翻新、`battle.gd` 集中式大重构、Android 全量追平、macOS 正式发行、新增语言与大批新成就。
- **UI 与美术硬纪律**：凡涉及玩家可见界面与提示的改动，必须通过 `1280×720` 真 Vulkan 8 语几何检查与实机截图直审，严守北宋水墨金漆 `UITheme` 风格（0 重叠、0 截断、0 越界、高对比可读）；严守 7 门外语 100.0%（`missing=0 extra=0 ph_mismatch=0 esc_nl=0`）。
- **存档与确定性红线**：沿用方案 A 与既有 `LevelState` / `MissionState` 字段契约（原则上 0 新增持久化字段）；音频与提示系统严禁污染 `GameplayRNG`；本轮不改动 `Settings.cloud_text()` 云同步结构。

## 2. 三级验收制度（A1 / A2 / B）

| 级别 | 负责方 | 覆盖内容 | 权限与边界 |
| --- | --- | --- | --- |
| **A1 工程验收** | AI 编程代理 | 专项自动化回归、8 语完整性、受影响页面 `1280×720` 真 Vulkan 截图/几何审计、存档/RNG 不变性、文档同步与远端 SHA 回读 | 达标即关闭当前原子任务并继续队列；每条必写「玩家体感检验句」 |
| **A2 候选放行** | AI 全检 + 开发者 5 分钟实机冷跑 | 冻结 `Windows Steam Split` 候选、跨版本读档/再保存/重启闭环、8 语全矩阵、包内探针 + 3 DLL 实载、独占 600 秒 Vulkan 长测、音频授权核对 | 仅在候选冻结时统一执行；不把工程通过冒充为陌生玩家理解通过 |
| **B 投资扩张门禁** | 开发者 + 外部反馈 / Steamworks 后台 | 决定是否立项第 2 张官方挑战、1v1 新地图/多性格 AI、第 9 幕外传或大规模跨平台 | 无真实反馈时保持冻结，不阻塞 A1/A2 工程交付 |

## 3. 五阶段路线总览（`D0 → D4`）

1. **D0｜发版安全、构建统一与线上缺陷止血**（`D0-A` ~ `D0-D`）：
   - `D0-A`：双处登记 Build `27310426`（`APPROVED_WINDOWS_ORIGINS` + `classic_from_release`）并补发布收据防漏检；
   - `D0-B`：修复 `tools/campaign_controls_regression_qa.gd` 不等 `ContinueFlow` 就绪/结算导致的假失败（源码直跑 10/10 绿）；
   - `D0-C`：在 `skirmish.gd` 抽 `_uses_extended_gold()` 并由 `custom_defense.gd` 覆盖为 `false`，根治自定义/工坊金矿 18,000 串扰；
   - `D0-D`：统一 `tools/build_steam_candidate.py` 动态尊重 `.gdignore`（不改动 `"import_ignore_is_exclusion": false` 身份契约）、仅预置被引用的 `.godot/imported` 缓存、固定 `build_identity` 工具路径并输出包体分类账。
2. **D1｜首局体验与跨幕衔接**（`D1-A` ~ `D1-B`）：
   - `D1-A`：战役胜利结算点「下一关」通过 `_begin_campaign_reentry(level_id, true)` 经舆图底页打开目标幕完整 `CampaignBriefing`（Enter 直出、Esc 回舆图选中目标幕；失败重试/降难重试/读档不额外弹窗）；
   - `D1-B`：抽离轻量表现层 `scripts/battle_hint_policy.gd`，仅上线 2 类最高回报情境提示（战役任务旗面右键、双兵营双击与 Shift 每座各排一名），同屏最多 1 条、不暂停、0 存档字段、8 语与水墨 UI 截图验收。
3. **D2｜音频品质突破（工程与素材解耦）**（`D2-A` ~ `D2-C`）：
   - `D2-A`：建立 `docs/AUDIO_PROVENANCE.md` 授权台账与受控供应规范，扩展 `build_steam_candidate.py` 支持 `assets/audio/`（`.ogg`/`.wav`）及缺失负例拦截；
   - `D2-B`：新增 `scripts/battle_audio_presenter.gd`，升级 6 类高频事件（`select`/`order`/`cant`/`alert`/`hit`/`complete`+`build_done`），沿用 10 声部拆分 8 普通 + 2 关键指令/警报保留通道、独立音频 RNG 隔离 `GameplayRNG`；
   - `D2-C`：升级 `scripts/music.gd` 双情绪（`calm`/`battle`）OGG 成品优先加载、严禁后台合成迟到串入已有成品池、静音淡出省解码与 `Settings.cloud_text()` 零回归。
   - **双状态记账**：严格区分「音频工程能力通过」与「正式商业素材交付通过」；无正式商业音频时运行时安全回退既有合成，补丁说明不提前宣称。
4. **D3｜候选冻结与正式验收**（`D3-A` ~ `D3-B`）：
   - `D3-A`：冻结 `Windows Steam Split` 候选包，全 8 幕 `LevelState`/`MissionState` 审计、Build `27310426`/`27290244`/`27252273` 跨版本读档再保存重启闭环、8 语 `1280×720` Vulkan UI 截图审计、包内探针与 3 DLL 实载；
   - `D3-B`：宿主机静默窗口独占 600 秒六入口 Vulkan 长测（`P95 ≤ 16.7 ms`、`P99 ≤ 33.3 ms`、0 警告、0 孤儿节点）+ 186 单位压力采样 + 第 3/4/6/7/8 幕出征加载摸底。
5. **D4｜单张 8 波挑战止损实验**（`D4-A`）：
   - `D4-A`：制作 1 张 8 波、10–12 分钟固定配置挑战《梁山试炼·双滩告急》，复用梁山地图与顶栏 `_next_attack_lanes()` 路线预告，显式配置 `cata` 与初始资源，保持 `custom` 分类不污染 30 波槽与官方成就；工程验收后交 B 层决定是否扩建。

## 4. 执行收官状态（2026-12-12）

- **完成度**：`D0 → D4` 全部 **12 / 12** 原子任务均已在 `codex/sync-20260905-stable` 闭环推送（逐条明细与「玩家体感检验」见 [NIGHTLY_QUEUE.md](NIGHTLY_QUEUE.md)）。
- **当前重新冻结（D3-R，2026-12-12）**：当前候选 20261212_211556_bb3611c9（PCK f5b1e82d…、运行时 d8c7d70d…）已完成[八语与构建检查](../qa/battle_entry_timing_20261116/windows_hint_layout_20261212.json)、[44 阶段/680 项旧档、状态组件和 380 项重开](../qa/battle_entry_timing_20261116/windows_frozen_state_20261212.json)，以及[本包性能验收与保留观察项](../qa/battle_entry_timing_20261116/windows_frozen_performance_20261212.json)的 606 秒/98 次切换长测、五幕冷出征、三轮压力基线和三轮诊断。长测 P95/P99 为 10.07/20.909 ms、回收检查通过；压力偶发长帧与第八幕慢加载样本仍保留。用户已回复“暂时没空试玩”，5 分钟亲手冷跑暂缓，完整 A2 未放行，D3-R 保持进行中。
- **当前包补充边界**：[展开目标栏补测](../qa/battle_entry_timing_20261116/windows_expanded_hint_20261212.json)完成简中目标栏展开/收起的 78 项和 4 图；其余 7 语因引擎占用待补。测试工具新增可独立选择的 hints_expanded，不改变运行时、候选或 A2 人工门禁。
- **A2 冻结候选收据**（源提交 `d50fe4fb`，未合并 `main`、未发布 Steam）：[D3-A 候选验收收据](../qa/battle_entry_timing_20261116/windows_candidate_acceptance_d3a_20261212.json)（包内探针 `1,756/1,756`、跨版本存读档 44/44、包内 8 语 27/27 全绿）与 [D3-B 独占 600 秒 Vulkan 长测收据](../qa/battle_entry_timing_20261116/windows_vulkan_soak_d3b_20261212.json)（`604.78s`、`max P95=6.91ms`、`max P99=9.25ms`、0 警告/0 孤儿节点、5 幕冷出征 `<0.59s`、218 单位均值 `9.65–12.41ms`）。
- **保持冻结与待办边界**：音频工程能力（D2-A/B/C）全绿，正式商业音频素材交付维持 `pending_external_supply`；B 层扩张（第 2 张挑战、1v1 扩展、第 9 幕）继续冻结，待开发者 5 分钟实机冷跑与外部玩家数据反馈后决策。
- **冻结后修正**：《双滩告急》开局改用实际波次时间与来路，后续接入[可点击侦报](../qa/battle_entry_timing_20261116/windows_trial_scouting_20261212.json)。[Windows 开局专项复测](../qa/battle_entry_timing_20261116/windows_twin_shoals_opening_20261212.json)记录首次修正。若纳入发行，需要针对新包重新执行 A2。
