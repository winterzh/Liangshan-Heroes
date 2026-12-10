class_name LevelBase
extends RefCounted
signal presence_changed
## 关卡基类。战斗运行器 Battle 通过这些钩子驱动各关内容与机制。
## 各关只需覆盖需要的钩子；通用系统（选取/指挥/技能/编队/动画/光环/隐蔽）由 Battle 统一负责。

# 状态码（关卡 process 中通过 b.win()/b.lose() 结束）
func id() -> String: return "level"
func title() -> String: return ""
func subtitle() -> String: return ""
func display_title() -> String: return Localize.text(title())
func display_subtitle() -> String: return Localize.text(subtitle())

# 地图
func map_w() -> int: return 60
func map_h() -> int: return 60
func map_theme() -> String: return "marsh"
func map_base() -> int: return GameMap.T.GRASS
func paint_map(_map: GameMap) -> void: pass        # 绘制地形（bake 前）
func decorate(_map: GameMap) -> void: pass         # 装饰物
func camera_start_cell() -> Vector2i: return Vector2i(map_w() / 2, map_h() / 2)

# 剧情与部署
func intro_lines() -> Array: return []
func localize_intro_text() -> bool: return true
func deploy_hint() -> String: return "查看战场形势与兵力部署，点「开战」开始（开战后方可选取、指挥兵马）。"
func auto_start_after_intro() -> bool: return false
func deploy(_b) -> void: pass                       # 部署初始我军（及预置敌军/目标）

# 流程
func on_start(_b) -> void: pass                     # 点「开战」后：启动波次/计时器
func process(_b, _delta: float) -> void: pass       # FIGHT 阶段每帧自定义机制 + 胜负判定
func on_unit_trained(_b, _unit, _building) -> void: pass # Chapter-specific orders for freshly paid recruits.
func on_unit_died(_b, _u) -> void: pass             # 单位阵亡钩子（统计英雄存活、营救判定等）
func on_unit_resolved(_b, _u, _outcome: String) -> void: pass
func on_mission_action(_b, _action_id: String, _actor) -> void: pass
func top_status(_b) -> String: return ""            # 顶栏文字
func presence_wave() -> int: return 0
func presence_wave_total() -> int: return 0
func on_ability(_b, _caster, _ability_id: String, _lp: Vector2) -> bool: return false  # 关卡自定义技能(如指路)，处理返回 true

# 战役双层结算。核心目标决定是否通关；演义目标只决定非数值奖励，
# 不能在公共层把偏离原著直接变成失败。具体关卡可逐步覆写，旧关卡默认无演义印。
func campaign_core_goal() -> String: return ""
func campaign_story_goals() -> Array[Dictionary]: return []
func story_contract_version() -> int: return 1
## Display-only rows derived from the final battle state. Keep source text and
## scalar arguments so the settlement can refresh them in another language.
func campaign_debrief(_mission) -> Array[Dictionary]: return []
# 战役三档难度与重塑底座钩子（普通档 1.0× 与既有平衡完全一致，不影响据守战/1v1）
func uses_campaign_difficulty() -> bool: return true
func campaign_enemy_hp_mult(diff: String) -> float:
	match diff:
		"easy": return 0.82
		"hard": return 1.18
		_: return 1.0
func campaign_enemy_atk_mult(diff: String) -> float:
	match diff:
		"easy": return 0.78
		"hard": return 1.20
		_: return 1.0
func compact_mission_panel() -> bool: return false
func allows_checkpoint_save(_b) -> bool: return true
func recheck_mission_state(_b) -> void: pass
func campaign_briefing() -> Dictionary: return {}

# 经济/经营（自由「遭遇战」模式）：默认关闭，战役关卡完全不受影响
func economy_enabled() -> bool: return false
func start_gold() -> int: return 0
func start_wood() -> int: return 0
func base_pop_cap() -> int: return 0
func hero_cap() -> int: return 0           # 英雄总数上限（0=不限）；驻守战覆写为 4
func threat_gates() -> Array: return []    # 敌方固定出兵门（格坐标）；驻守战覆写 → 托管分路防守/陷阱布来路
func fog_enabled() -> bool: return false   # 战争迷雾（默认关，战役不受影响）
func start_age() -> int: return 3          # 起始时代：默认 3=全解锁(不分代，据守/战役不受影响)；1v1 覆写为 1 走三代进阶
# 竞技场沙盒专用：聚义厅「点将」列出全部 108 将；即时成军。默认关——
# 故 1v1/驻守战仍只有原 6 个可训练英雄。
func uses_full_roster() -> bool: return false
func arena_instant_train() -> bool: return false
# 英雄初始技能等级：>0 ⇒ 有 4 技能组者一出场就满配该等级(无需经验加点)。
# 默认 2：战役/剧情(非经济)的英雄直接使用专属 4 技能组(2 级)。
# 经济模式 1v1/驻守战覆写为 0 ⇒ 仍走原来的「升级学技能」；竞技场覆写为 3(满级随便放)。
func hero_start_rank() -> int: return 2
