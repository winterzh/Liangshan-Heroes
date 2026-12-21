# 总入口与宿主约定

入口为 `res://chronicle/front/home.gd`，继承 `Control`。宿主先调用 `setup(data: Dictionary)`，连接 `signal action(which: String, options: Dictionary)`，再 `add_child(home)`。入口自己管理展示人物、音乐、音效与键盘。进入总入口前先对旧声场调用 `audio.unbind_screen()`，不要把 Home 当作战场传给 `bind_screen`。

切走前调用 `home.release()`，再移出并释放节点。建议延迟处理 `launch`、`resume` 和切换场景，避免在按钮回调中拆除场景。开战或读档失败时调用 `home.report_error(message: String)` 留在原页。重新进入可在 `setup` 内给出 `page` 和 `level`。

## 输入

所有字段可选。前台读取快照，不向其中写入成绩。脚本尚未载入时可以先传字典，已迁入的本地定义可供前台按需读取。

| 字段 | 约定 |
| --- | --- |
| `page`、`level` | 入口页默认为 `home`。可用 `campaign`、`briefing`、`chronicle`、`recollection`、`ending`、`defense`、`custom`、`duel`、`economy`、`resume`、`codex`、`audio`、`settings`、`scenario`、`history`、`achievements`。选中幕用 `level6` 等具体 ID。 |
| `levels` | 按 ID 索引的字典，或含 `id` 的字典数组。条目可含 `title, sub, region, unlocked, hero_key, partner_key, role_tag, core_goal, threat, fail_condition, story_goals`。也接受嵌套 `briefing`。可选目标为带 `id, text` 的字典或字符串。 |
| `records` | 按幕 ID 索引的战果字典。识别 `cleared, story_complete, best_goal_ids, best_done, story_total, earned_tactic, gao_escort_memory`。八幕默认开放，未通关优先，其次优先未集齐演义印。 |
| `support`、`remembered` | 按幕 ID 索引，前者是已解锁战术 ID 数组，后者是上次手动选择的 ID。无 `support` 时优先从本作 `core/campaign_tactics.gd` 的 `options(level, records)` 推导。描述取 `support_labels` 或本作 `core/campaign_support.gd` 的 `LABELS`。 |
| `slots` | 可读档位数组。每条用 `slot` 作为不透明标识，保留字符串或整数类型。另可含 `id, title, stamp, note, elapsed, valid, backup`。按给定顺序列出，`valid=false` 只展示。 |
| `settings` | 平铺的本地设置字典。识别 `quality, fullscreen, bgm, sfx, muted, game_speed, auto_micro_level, formation_mode, atmosphere, edge_scroll, cam_speed, zoom_sens, auto_frame_pacing, effects_quality, show_damage, show_healthbars, show_cooldown, show_command_queue, show_target_lines, show_range_rings, show_control_help, ai_difficulty, victory_mode, keybinds`。按键值为 Godot 键码。可用顶层 `default_keys` 提供默认键表。 |
| `prefs` | 沿用下方启动参数名保存上次难度、倍率、随机波次、自动指挥等偏好。 |
| `preset`、`custom_config` | 从结算「调整驻守」回到 `page="defense"` 时，`preset` 可传 20、30、60、0（随机）或 −1（试炼）。回到 `page="custom"` 时传 `custom_config`，经 `CustomConfig.prepare` 校验后成为本次编辑草稿。 |
| `defense_continue` | 已校验的经典 30 波专属档，字段同单个 `slots` 条目。空字典不设入口。继续时固定调用 `resume`，传 `slot="classic"` 和档案的 `backup`。 |
| `last_defense` | `Sortie.remember` 生成的上一局开局参数。再战过滤无关字段，排除已用种子与战斗进度，走同一 `launch` 路径。 |
| `defense_history` | `classic20,classic30,classic60,random,trial,custom` 各有独立统计。每项同 `history`，另支持 `best_wave,best_hall,last.won,last.title,last.wave,last.waves,last.report`。一类最多保留五场，按 `recent[0]` 最新排列，每条格式同 `last`，使用 `run` 去重。没有 `recent` 的旧记录回退到 `last`。报告字段见 `chronicle/defense/returns.gd` 的 `snapshot`。 |
| `units, abilities, items, stars` | 可覆盖本作 `core/defs.gd`、`bios.gd` 提供的同名常量。图鉴可按需调用已迁入的 `bios.gd`、`lore_data.gd`。 |
| `custom_configs`、`trial` | 据守配置字典数组、双滩告急配置。未传时通过本作 `core/custom_config.gd` 的 `default_config, list_saved, load_by_name, save` 和 `core/trial_challenges.gd` 的 `twin_shoals_config` 操作。 |
| `scenarios` | 已有可玩关卡字典数组，每条用 `name` 标识，可含 `description` 和 `data`。入口仅选择和游玩。 |
| `achievements` | 本地成就字典数组，每条可含 `id, title, description, unlocked, progress, total`。 |
| `history` | 本地战绩，按 `level1` 等幕 ID 或玩法 ID 索引。每条可含 `clears, attempts, kills, best_difficulty, best_time` 和 `last`。最近一局可含 `victory, difficulty, kills, elapsed, stamp, note`。时长按秒，难度用 `easy/normal/hard`。未提供时显示尚无战绩。 |
| `book_state` | 从人物志返回图鉴的一次性快照，保留选中条目、筛选、模型朝向、上级页面和焦点。若经驻守军令跳转，还保留当前军令条目、开局配置、波次、战报与在编草稿。由前台生成，宿主整体透传，不写入存档。 |

驻守军令以 `economy` 为页面 ID，兼容原来的经济入门入口。战绩用 `defense_records`。战前简报 `defense_briefing` 在前台内部打开，使用 `home.state.defense_request` 和从零计数的 `defense_wave`。预览随机波次只读取基础兵力和固定投石车，不消耗战局随机数。

前台内部的 `defense_report` 页面读取所选战果的 `report.heroes`。按英雄 ID 索引，每条含 `name,level,standing,kills,damage,taken,healing,rank_by_slot,skill_damage,item_stats`。技能等级数组从零计数，伤害字典按技能 ID 索引。物品字典按物品 ID 索引，各项含名称、伤害、治疗和击杀。缺少英雄数据时仍展示场次、胜负和实际保存的战局信息。详情页只读历史，不触发存档读取或再战。

## 输出

`action` 的第二个参数始终是字典。切换场景前复制参数。战术只随新出征传出，续玩完全沿用档内状态。

| which | options |
| --- | --- |
| `launch` 战役 | `{id:"level6", campaign_difficulty:"normal", choice:"", remember:false}`。幕 ID 的剧情顺序为 `level6, level1, level7, level2, level3, level4, level8, level5`。手动选择非空战术时 `remember=true`。宿主将 `{level:options.id, choice:options.choice, remember:options.remember}` 交给本地战术逻辑，并在合法启动后记录偏好。 |
| `launch` 驻守 | `{id:"skirmish", defense_waves:30, defense_hero_cap:4, defense_random:false, defense_rand_waves:30, defense_interval:25.0, ai_friendly:false, auto_camera:false, scale_on:false, enemy_mult:2.0, hero_mult:2.0, hero_mult_touched:false}`。经典 20、30、60 波上限分别 4、4、6。随机波次也写入 `defense_waves`，上限 6。倍率仅在 `scale_on` 时启用。 |
| `launch` 自定义据守及试炼 | `{id:"custom_defense", custom_config:cfg, ai_friendly, auto_camera, scale_on, enemy_mult, hero_mult, hero_mult_touched}`。固定试炼带 `custom_config.trial_id="twin_shoals_trial"` 和 `fixed_scale=true`，忽略倍率。 |
| `launch` 对战 | `{id:"skirmish_ai", ai_difficulty:"normal", victory_mode:"conquest", rts_training_intel:false, ai_friendly:false}`。难度为 `easy/normal/hard`。现行胜利条件为 `conquest/regicide`。训练情报开启时不计正式奖励。 |
| `launch` 已有关卡 | `{id:"scenario", name, scenario_data}`。 |
| `resume` | `{slot, backup: false}`。 |
| `settings` | 当前设置的完整平铺字典。由宿主应用和保存。点击恢复操作提示时附带一次性 `reset_hints=true`。 |
| `gallery`、`wind`、`quit` | 进入人物志、风火梁山泊演示、退出。指定人物时 `gallery` 带 `model`，例如 `lin_chong` 或 `lin_chong_prisoner`。图鉴入口还带 `return_to`，宿主放入 `args.gallery_return`。人物志消费后清掉该字段，返回时调用宿主 `home(return_to)`。其他入口没有快照，直接回主页。 |
