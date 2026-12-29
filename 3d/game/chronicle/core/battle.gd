class_name SagaBattle
extends Node2D
## （框选指挥、攻击移动、英雄技能、编队、光环、芦苇隐蔽、分离避让、动画）。
## 关卡专属内容（地图布局、部署、波次、机制、胜负）由 level 钩子驱动。

enum Phase { INTRO, DEPLOY, FIGHT, END }

signal desktop_hover_ready

var level: LevelBase
var field_talents
var original_defense_layout:=false
var mission = null
var _official_context: Dictionary = {}
const SkillLimits=preload("res://chronicle/defense/skill_limits.gd")
const AimGeometry=preload("res://chronicle/defense/aim_geometry.gd")
const Sortie=preload("res://chronicle/defense/sortie.gd")
const Pickets=preload("res://chronicle/defense/pickets.gd")
var outposts:Pickets
var _gameplay_rng_issue := ""
var _defs := {}
var _abilities := {}
var _items := {}
# SagaBattle-wide item stack identity. MAX is an exhausted next-counter sentinel;
# it is never issued, so next_item_uid always exceeds every allocated item UID.
const ITEM_UID_EXHAUSTED := 9223372036854775807
var next_item_uid: int = 1
# Positive per-SagaBattle SagaUnit identity; MAX is an exhausted next-counter sentinel.
const ENTITY_ID_EXHAUSTED := 9223372036854775807
var next_entity_id: int = 1
var world: Node2D
var map: GameMap
var _entry_map_prepared := false
var hud: SagaHUD
var camera: RTSCamera
var units_root: Node2D
var fx_root: Node2D
var overlay: Node2D

# AI友好模式（驻守战）：开则敌方小兵×3(在 skirmish 出兵处生效) + 全员托管后自动镜头巡战场
var ai_friendly := false
var _autocam_enabled := false          # 玩家是否点了「自动镜头」按钮开启（全托管后左下角出现该按钮）
var _autocam_active := false           # 当前是否正由自动镜头接管
var _autocam_dwell := 0.0              # 当前机位已停留秒数（≥AUTOCAM_DWELL 才重选）
var _autocam_target_pos := Vector2.ZERO   # 目标镜头中心(屏幕/iso 空间)
var _autocam_target_zoom := 1.1        # 目标缩放
var _autocam_focus := Vector2.INF      # 当前聚焦战团中心(逻辑坐标)，用于跨帧判定战团是否还在
var _autocam_review_idx := 0           # 检阅模式：当前轮到第几名英雄
var _autocam_review_unit: SagaUnit = null  # 检阅模式：正在跟拍的英雄（非空=检阅中，每帧跟随其走位）
const AUTOCAM_DWELL := 4.0             # 全托管观战每个机位至少停留 4 秒，避免连续跳镜头看不清战局
const AUTOCAM_HOT_R := 224.0           # 战团聚合半径(px) ≈ 7 格
const AUTOCAM_REVIEW_ZOOM := 1.5       # 检阅我方英雄时的近景缩放（比战斗略近，看清人物）

# 全托管经济 AI（auto_micro_level>=3）：喽啰自动采集/建造/修复 + 自动练兵练将研究
# 策略（用户定）：优先出齐英雄(AoE 打 3× 群)，再升级基地/造兵/科技/箭楼。
# Combat scheduling must not depend on decoration/resource ObjectIDs.
var _ai_spawn_serial := 0
var _ai_tick_frame := 0
var _eco_t := 0.0
var _eco_last_wood := -1
var _eco_wood_stall := 0.0
var _eco_trap_cd := 0.0   # 全托管布陷阱节流
var _eco_trap_lane := 0   # 布陷阱轮换的来路序号（三门轮流照顾）
var _eco_lane_cache_bucket := -1   # 动态分路态势按 AI_TICK 缓存；6 将同拍共用，避免兵海里重复全表扫描
var _eco_lane_cache := {}
var _last_hb := 1.0       # 上次英雄倍率(变了就重算在场英雄血量)
const ECO_MAX_SITES := 2              # 同时在建的工地数（并行施工，盖得快、补得上被拆的）
const ECO_POP_HEADROOM := 10          # 人口余量(上限+在建民居 − 已用 − 在产)低于此值才补民居——按需建，不无脑堆满
const ECO_POP_MAX := 90               # 人口上限硬顶（容 40 常备军+6 英雄+农民有余）；到顶不再铺民居
const ECO_WCAP := 8                    # 平时农民目标（5采金 + 3伐木，给塔/民居稳定供木，少卡木荒）
const ECO_WCAP_WOOD := 12             # 木紧时农民上限：英雄之后主动多产喽啰，多出的全去伐木
const ECO_GOLD_MINERS := 5            # 金矿工目标（贴仓库·采矿效率 max，多留点金以备不时之需），其余伐木；木紧时-1
# 木头目标：库存 ≈ 金的一半（建房/塔期极费木，民居/仓库/集市是纯木 0 金）。低于此比例或绝对地板 = 吃紧。
const ECO_WOOD_RATIO := 0.6
const ECO_WOOD_FLOOR := 140
const ECO_MIN_WOODCUTTERS := 3
const ECO_ARMY_CAP := 40              # 兵营常备军上限（不含英雄/农民）
# 经济建筑(仓库/民居/集市)堆在金矿后方(安全角，远离东侧出兵口)护住人口；兵营在聚义厅、各塔往前沿外推御敌。
## 全托管常备建筑配额（出齐英雄后按序补，被拆即重建）。民居不在此列——改按人口需求动态补(见 _eco_house_needed)。塔走多塔种混搭、往前沿外推，构筑前置防线。
const ECO_MAINT := [["depot", 1, "gold"], ["barracks", 3, "hall"], ["market", 1, "gold"],
	["arrow_tower", 4, "front"], ["caltrop_tower", 2, "front"], ["thunder_tower", 3, "front"], ["altar_tower", 2, "front"]]
const ECO_FRONT_CELLS := 18.0    # 塔前推格数（聚义厅→敌向）：构筑前置防线，越大越靠前线（18×32 ≈ 576px）
const ECO_FRONT_CAP_FRAC := 0.55 # 塔前推距离上限 = hall→最近敌 ×此值：小图/敌近时别把半成品塔锚到敌脸上被秒
const ECO_TRAP_CAP := 6   # 全托管同时在场陷阱上限
const ECO_REVIVE_GOLD := 160   # 估算每个英雄复活所需金；复活留底线 = max(2,战死数)×此值
const ECO_HERO_ORDER := ["song_jiang", "hua_rong", "lin_chong", "gongsun_sheng", "li_kui", "wu_song"]

var units: Array = []
var _occupied_rows: Array = []   # materialized only for very wide candidate searches
var _grid: Dictionary = {}            # 空间网格(每物理帧重建)：Vector2i 格 → Array[SagaUnit]，加速分离/光环/索敌的邻近查询
var _mob_grid: Dictionary = {}        # 仅存机动单位；分离按桶对遍历，避免每名单位重复查询 9 个邻桶
var _body_grid_liang: Dictionary = {} # 身体阻挡只查敌方机动单位；分阵营建桶，避免后排单位反复扫描大批友军
var _body_grid_guan: Dictionary = {}
var _focus_counts: Dictionary = {}    # 目标 entity_id → 有多少机动单位正锁定它(每物理帧随网格重建)；索敌打分的「过度集火」惩罚用
var _res_block_cache: Dictionary = {} # 资源点 entity_id → 是否被建筑压住(按物理帧缓存；排矿农民每帧都问，别每次全表扫建筑)
var _res_block_frame := -1
var _blocker_cache: Dictionary = {}   # 起点格|终点格|导航版本 → 首个堵路建筑（或 null）
var _blocker_cache_revision := -1
var _blocker_query_budget := 8        # 每物理帧最多做 8 次新静态路线解析，兵海不同帧抢 A*
var _lite_fx := false                 # 大规模交战/全托管观战启用视觉预算，保留技能主体但限制逐目标反馈洪峰
var _mob_count := 0
var _sep_phase := 0
var _impact_fx_frame := 0
var _damage_fx_frame := 0
var _ground_fire_visuals := 0
var _unit_draw_rect := Rect2()
const TREE_SWAY_VIEW_MARGIN := 200.0
var _defer_tree_sway := DesktopHost.supported and DisplayServer.get_name() != "headless"
var _deferred_tree_sway: Dictionary[int, SagaUnit] = {}
var _tree_sway_canvas := Transform2D()
var _tree_sway_view := Rect2()
const LITE_IMPACT_BUDGET := 16
const LITE_DAMAGE_BUDGET := 12
const LITE_GROUND_FIRE_CAP := 8
const LITE_FX_MOB_THRESHOLD := 90
const LITE_FX_FULL_AUTO_THRESHOLD := 36 # AI宏控第一波接战规模就开始削减逐目标反馈，避免等到90人才救帧。
const DEATH_REMAINS_LIFETIME := 45.0
const DEATH_REMAINS_FADE := 8.0
const DEATH_REMAINS_CAP := 48
const DEATH_REMAINS_LITE_LIFETIME := 24.0
const DEATH_REMAINS_LITE_FADE := 5.0
const DEATH_REMAINS_LITE_CAP := 24
# A fresh mark appears only after the body has started falling. Nearby deaths
# refresh one ground trace instead of stacking identical props at a choke.
const DEATH_REMAINS_REVEAL_DELAY := 0.35
const DEATH_REMAINS_REVEAL_FADE := 0.20
const DEATH_REMAINS_MERGE_DISTANCE := 36.0
# The web atlas also has two bone-heavy cells. Ordinary battlefield deaths use
# only restrained fresh blood/equipment cells; the fallen banner (6) is no
# longer a generic troop result and remains available only to authored scenery.
const DEATH_REMAINS_SAFE_FRAMES := [0, 1, 2, 3, 5]
const DEATH_REMAINS_FRAME_SCALE := {
	0: 0.65, # compact blood and dust
	1: 0.45, # long broken spear
	2: 0.25, # helmet and bracer
	3: 0.38, # shield fragments and arrows
	5: 0.30, # staff, shoe and cloth
}
# Pixel offsets compensate for the different painted alpha bounds inside each
# 256px cell. They move the artwork only; no bitmap is mirrored or redrawn.
const DEATH_REMAINS_FRAME_ANCHOR := {
	0: Vector2(0.0, -4.0),
	1: Vector2(1.0, -3.0),
	2: Vector2(-1.0, -3.0),
	3: Vector2(2.0, -3.0),
	5: Vector2(1.0, 1.0),
}
const DEATH_REMAINS_NON_CHARACTER_KEYS := ["siege_cata", "siege_ram"]
var _death_remains: Array = []
var _death_remains_atlas: Texture2D = null
var _death_remains_atlas_checked := false
var _death_remains_serial := 0
var _no_opt := false                  # 压测对照(NO_OPT=1)：关掉 1.1.1 索敌限流，量优化前后差
var _stealth_acc := 0.0               # 潜行 pass 限流累加（不必每帧跑）
var _ecast_acc := 0.0                 # 敌将放招 pass 限流累加（不必每帧跑）
var _prof_on := false                 # 性能压测(PERF_BENCH)：逐帧给各系统计时；正常游玩为 false
var _prof := {}                       # 标签 → 累计微秒
var _prof_frames := 0
var _prof_print_acc := 0.0
var _unit_proc_us := 0                # 单位 _physics_process 累计耗时(由 unit.gd 回填)
const GRID_CELL := 64.0               # 空间网格边长(px)
var selection: Array = []
var phase := Phase.INTRO
var kills := 0

var hero_kills := {}          # 按英雄统计歼敌：instance_id -> {name, key, n}（战后结算展示）
var track_hero_combat_stats := false   # 仅驻守/自定义据守启用；其他模式的受击路径只多一次布尔判断
var hero_combat_stats := {}    # 英雄 key -> {name, damage, taken, healing, kills, skill_damage, item_stats}，英雄战死重练仍沿用
var _ability_owner_cache := {} # 主动技能 id -> 英雄 key；供施法者阵亡后仍在跳伤的 DOT 继续正确归属
var _active_ability_cache := {} # 技能 id -> bool；伤害热路径只在首次遇到该技能时读定义
var _hero_active_ability_cache := {} # "英雄|技能" -> bool；避免每次范围跳伤都重扫四个技能槽
var hero_progress := {}        # 英雄战死存档：key -> {level,xp,sp,ranks}（聚义厅重练后恢复，不从1级重来）
var hero_item_progress := {}   # 所有英雄的物品快照；与等级系统分离，固定技能英雄复活也能恢复
var lit_cells := {}          # 关卡高亮格（如盘陀路指路）：Vector2i -> 剩余秒

# 经济（自由「遭遇战」模式；战役关卡 economy=false，下列全部不参与）
var economy := false
var gold := 0
var wood := 0
var pop_cap := 0
var current_age := 1    # 玩家时代：1草莽 / 2聚义 / 3替天行道（聚义厅研究升代；门槛 min_age 过滤菜单）
var faction_res := {}   # 非玩家阵营的私有钱粮池 {faction: {gold, wood}}（1v1 里 AI 官军用，与玩家互不串账）
var faction_gather_mult := {}   # 非玩家阵营的采集系数 {faction: float}（难度手感：易<1、普=1 对等、难>1）
# 科技升级（已研究项 + 全局加成）
var _tech_done := {}
var tech_atk := 1.0
var tech_hp := 1.0
# 英雄专用科技倍率：只累计「聚义厅·时代科技」(tech_age2/age3)，不含兵营的利刃/坚铠——
# 兵营升级只强化常备军，英雄的攻防只受基地(聚义厅)升级影响(各 +10% 左右)。
var hero_tech_atk := 1.0
var hero_tech_hp := 1.0
var tech_gather := 1.0

# 战争迷雾
var fog := false
var _vision: PackedByteArray       # 每格 0=未探索 1=已探索(阴影) 2=明亮(当前确有视野)
var _sight_now: PackedByteArray    # 本次 pass 是否真正在某单位视野内（复用，免每帧重分配）
var _reveal_t: PackedFloat32Array  # 技能临时侦察剩余秒数；属于真实视野，不与地面驻留混用
var _vision_img: Image
# 仅供迷雾刷新校验的上次输出。没有这些副本也能全量还原，不参与存读。
var _fog_clean_pixels: PackedByteArray
var _fog_clean_vision: PackedByteArray
var _fog_clean_timers: PackedFloat32Array
var _fog_tex: ImageTexture
var _fog_layer: Node2D
var _fog_t := 0.0
const FOG_STEP := 0.18              # 迷雾逻辑/纹理刷新拍；明暗和敌军显隐在同一拍切换

var _dragging := false
var _drag_from := Vector2.ZERO
const HoldMove = preload("res://chronicle/core/hold_move.gd")
var _hold_move: HoldMove
var _desktop_press_actor: SagaUnit
var _desktop_press_story := ""
var _click_fx_pos := Vector2.ZERO
var _click_fx_t := 0.0
var _click_fx_attack := false
var _amove_armed := false
var _patrol_armed := false
var _field_order_armed := ""   # move 只移动，follow 跟随友军
var _repair_armed := false     # 武装维修：点己方受损建筑即派工人修缮
var _garrison_armed := false   # 武装驻扎：英雄「驻扎」键点亮后，左键点己方建筑即进驻
var _ability_armed := ""
var _release_cast_key: int = KEY_NONE
var _ability_caster: SagaUnit = null
var _ground_dots: Array = []   # 活动的地面烈焰 DOT：{pos,r,foe,caster,t,tick_t,tick,per}
var _hua_snipe_dots: Array = [] # 花荣 R 敌将单体百分比流血：{target,caster,t,tick_t,tick,pct}
var _lin_duels: Array = []      # 林冲 R 点将：{caster,target,t,heal_pct}；目标限时内死亡即回血并刷新 Q/W
var _chrono_zones: Array = []  # 时空封印立场：{pos,r,foe,t}——每帧把域内敌军续晕（林冲 R）
var _orbit_zones: Array = []   # 双斧回旋扫伤区：{caster,foe,r,t,tick,tick_t,dmg,slow,slow_dur}（李逵 Q）
var _meteor_zones: Array = []  # 天降陨石滚动区：{pos,dir,remain,hw,foe,caster,impact,dps,dot_dur,hit,trail}（宋江 W）
var _gong_lines: Array = []    # 公孙胜 E 行进兽群：按施法瞬间自身实际移速×倍率推进，沿途逐个命中
var _ice_walls: Array = []     # 冰墙阻挡：{cells:[Vector2i],t}——到期解锁格子（公孙胜 W）
var _wards: Array = []          # 立桩/旗阵：治疗、攻击、毒桩及忠义旗（减伤+忠回血/义攻速）
var _ward_serial := 0           # 忠义旗光环来源编号：让重叠旗按来源独立到期并正确降档
var _fire_trails: Array = []    # 火径：{caster,t,drop_t,drop,dps,dot_dur,r,foe}——随身移动沿途铺地火（魏定国 E）
var _bolts: Array = []          # 技能弹道：{mode:bolt/hook_out/hook_drag, pos,tgt/dir,eff,sc,rank,caster,fx}——追踪弹/钩镰
var _walk_casts: Array = []     # 走近施法队列：{c,slot,tgt/point,serial,t,age}——超射程时自动接近原目标再放
var _channels: Array = []       # 引导施法：{caster,center,eff,sc,rank,r,tick,tick_t}——逐 tick 结算，施法者被打断即止
var _pending_casts: Array = []  # 施法抬手·待结算队列：{caster,slot,lp}——抬手归零后才真正放招
const CAST_WINDUP := 0.34       # 施法抬手时长（秒）：先抬手蓄势，再结算技能
var _ability_slot := 0
var _item_armed := ""         # 待指向主动物品 id（与英雄技能 armed 独立，沉默规则不同）
var _item_caster: SagaUnit = null
var _item_slot := 0
var _pending_item_casts: Array = []
var _walk_item_casts: Array = []
var _build_armed := ""        # 待放置的建筑 key（遭遇战建造）
var _trap_armed := ""         # 待布置的陷阱 key（喽啰 E 子菜单·一次性机关）
var _worker_cat := ""         # 喽啰命令卡当前分类页：""=根 / "build"建筑 / "tower"塔 / "trap"陷阱
var _hall_page := 0           # 聚义厅「点将」菜单当前页（108 将太多 → 按星次分页）
var _traps: Array = []        # 已布置的陷阱：{key,pos,trigger_r,arm_t,effect,owner,fx}
var _active: SagaUnit = null      # 当前子组「活动单位」（Tab 切换；命令卡/QWER 针对它）
var _inspect_unit: SagaUnit = null  # 「查看中」的敌方单位（只读：显示信息+高亮，但不进 selection、不可下令）
var _demolish_on:Array[int]=[]
var _demolish_armed_t := 0.0  # 拆除已成型建筑的二次确认计时
var _alert_t := 0.0           # 遭袭告警计时（小地图闪烁）
var _alert_pos := Vector2.ZERO
var _idle_i := 0              # 闲置喽啰轮询索引
var _groups := {}
var _last_group_key := -1
var _last_group_time := 0
var _hero_roster_keys: Array[String] = [] # 本局加入顺序固定，阵亡不补位。
var _last_hero_slot := -1
var _last_hero_key := ""
var _last_hero_time := 0
var _camera_poses := {}
var _camera_locs := {}     # Ctrl/⌘+F1-F4 记录；Shift+F1-F4 跳转
var touch_orders:RefCounted
var _touch_mode := false   # 触摸屏模式（一旦收到触摸事件即开启触摸交互：轻点选取、长按下令）
# 触控板手势由桌面镜头接管。杂散触摸不能切换 HUD、打断框选或施法。
var _allow_touch := preload("res://scripts/touch_shell.gd").battle_enabled()
var _press_ms := 0         # 左键/单指按下的时刻
var _box_mode := false     # 触屏：长按原地后进入「框选」态（再拖动拖出选择框）
var _panning := false      # 触屏：单指拖动地图中
var _drag_cur := Vector2.ZERO   # 触屏为当前世界坐标，键鼠为按下时的视口坐标
var _last_tap_ms := 0      # 触屏双击检测
var _last_tap_pos := Vector2.ZERO
var _target_cursor: Image   # 攻击/施法指向时的「圈中带点」鼠标
var _cur_attack: Image
var _cur_gather_wood: Image
var _cur_gather_gold: Image
var _cur_repair: Image
var _cur_select: Image
var _cur_garrison: Image   # 驻军：靛蓝环+拱门，提示「点这进驻」
var _hover_kind := "normal"
var _cursor_resources_released := false


func gameplay_rng_fault() -> String:
	return _gameplay_rng_issue


func _gameplay_rng_stop(code: String) -> Dictionary:
	if _gameplay_rng_issue.is_empty():
		_gameplay_rng_issue = code if not code.is_empty() else "UNKNOWN_RNG_FAULT"
		print("[gameplay rng] stopped: " + _gameplay_rng_issue)
		if is_inside_tree():
			get_tree().paused = true
			if hud != null:
				hud.show_pause()
				hud.show_message(Localize.text("本局运行异常，已暂停。请重新开始或返回主菜单。"), 6.0)
	return {"ok": false, "code": _gameplay_rng_issue}
signal change_page(key:String,options:Dictionary)
signal session_over(victory:bool,outcome:Dictionary)
signal release_model(unit:SagaUnit)
signal play_effect(key:String,p:Vector2,payload:Dictionary)
## 仅真实普攻的直击。溅射、附伤、装饰挥击和落空不会重复触发。
signal strike_landed(attacker:SagaUnit,victim:SagaUnit,force:float,focused:bool,guarded:bool)
# Presentation consumes the actual swept contact and the *clipped* endpoint.
# The instantaneous movement, damage, slow and once-per-line set stay authoritative.
signal stampede_contact(victim:SagaUnit,origin:Vector2,endpoint:Vector2,direction:Vector2,speed:float)
var _stampede_victim:SagaUnit
var _stampede_origin:=Vector2.ZERO
# Optional presentation-only notifications. No signal handler participates in
# hit detection, targeting, RNG, resource costs, or advancement of a cast.
signal art_event(key:String,p:Vector2,payload:Dictionary)
signal defense_event(key:String,p:Vector2,payload:Dictionary)
var viewport_bridge:Node
var sealed:=false
var options:Dictionary={}
var randomizer:=RandomNumberGenerator.new()
var run_seed:=0
var time_played:=.0
var outcome:Dictionary={}
var won:=false
var props:Array[Dictionary]=[]
var effect_clock:=.0
var save_handler:Callable
func _run_cache_frame()->int:
	return _ai_tick_frame
func _run_capture_input_closed()->bool:
	return sealed
func request_run_capture()->Dictionary:
	return save_handler.call() if save_handler.is_valid() else {"ok":false,"message":"当前战局尚未准备好。"}
func gameplay_randi()->Dictionary:
	return {"ok":true,"value":randomizer.randi()}
func gameplay_randf()->Dictionary:
	return {"ok":true,"value":randomizer.randf()}
func gameplay_randi_range(lo:int,hi:int)->Dictionary:
	return {"ok":true,"value":randomizer.randi_range(lo,hi)}
func gameplay_randf_range(lo:float,hi:float)->Dictionary:
	return {"ok":true,"value":randomizer.randf_range(lo,hi)}
func _ready()->void:
	if preload("res://scripts/touch_shell.gd").enabled():
		touch_orders=load("res://chronicle/touch_orders.gd").new(self)
	run_seed=int(options.get("seed",Time.get_ticks_usec()))
	randomizer.seed=run_seed
	var exercise:=str(options.get("id",""))=="wind_exercise"
	# 闯关只注入地图与关卡规则，仍由本战场处理单位、指令和技能。
	var attached:=level!=null
	if exercise:
		var practice=load("res://chronicle/exercise/wind.gd").new()
		practice.setup(str(options.get("model","lin_chong")))
		level=practice
	elif not attached:
		level=Campaign.make_level()
		if level.id()=="skirmish" and not original_defense_layout:
			level.expand_field(options.get("defense_rotation",false) == true and not options.get("defense_random",false))
	if level.id()!="gauntlet":
		field_talents=load("res://chronicle/core/field_talents.gd").new(self)
	if level.has_method("landing_cell"):
		outposts=Pickets.new()
		defense_event.connect(Sfx.defense_notice)
	if level.has_method("bind_gameplay_rng_owner"):
		level.bind_gameplay_rng_owner(self)
	var mode:=String(options.get("id",level.id()))
	_official_context={"level_id":level.id(),"mode":"campaign" if Campaign.index_for_id(mode)>=0 else mode}
	if mode=="skirmish" and not Campaign.defense_random:
		_official_context={"mode":"defense","level_id":"","waves":Campaign.defense_waves}
	set_meta("campaign_orders",{"level":level.id(),"choice":options.get("choice",""),"remember":options.get("remember",false)})
	Settings.settings_applied.connect(_on_settings_applied)
	track_hero_combat_stats=exercise or Campaign.skirmish or Campaign.custom_defense
	if track_hero_combat_stats:_prepare_report_icons.call_deferred()
	_defs=Defs.UNITS.duplicate(true)
	_abilities=Defs.ABILITIES.duplicate(true)
	_items=Defs.ITEMS.duplicate(true)
	Art.set_runtime_alias({})
	var environment:=preload("res://chronicle/core/campaign_environment.gd")
	if level.has_method("apply_overrides"):
		level.apply_overrides(_defs,_abilities)
	# 白胜与阮氏的战役身份由剧情指定。堂口训练出来的好汉需要完整技能槽。
	if mode in ["skirmish","skirmish_ai","custom_defense"]:
		for candidate in ["ruan_brother","bai_sheng"]:
			if _defs.get(candidate,{}).get("hero_trainable",false):
				_defs[candidate]["hero"]=true
	AbilityVisuals.apply(_defs,_abilities)

	economy = level.economy_enabled()
	if economy:
		gold = level.start_gold()
		wood = level.start_wood()
		pop_cap = level.base_pop_cap()
		current_age = level.start_age() if level.has_method("start_age") else 3
	fog = level.fog_enabled() and not (Sortie.active(options) and options.get("reveal_map",false) == true)

	if not _entry_map_prepared:
		_build_entry_map(environment)
	world.hide()

	units_root = Node2D.new()
	# 不用 y_sort：它按「逻辑 y」排，而本作等距投影的屏幕深度是 (x+y)——单位站在建筑东南侧(屏幕上明明在前)
	# 会因 y 更小被建筑盖住。改为每帧按 z_index=(x+y) 排（_grid_build 顺路更新，星际/红警同款深度序）。
	units_root.y_sort_enabled = false
	world.add_child(units_root)

	fx_root = Node2D.new()
	fx_root.z_index = 3500   # 特效永远压在全体单位(z≤3400)之上，维持原「fx_root 在 units_root 之后」的层序
	world.add_child(fx_root)

	if fog:
		_init_fog()

	overlay = Overlay.new()
	overlay.b = self
	overlay.z_index = 3800   # 选框/指示器永远最上（SagaHUD 之下）；单位深度 z≤3400
	add_child(overlay)

	camera = RTSCamera.new()
	camera.touch_mode=_touch_mode
	# 相机限制 = 地图等距投影包围盒 + 四周余量，可滚到地图边缘「之外」一截，
	# 边角单位不至于卡在屏幕边；底部再多留一个面板高度，好把地图下沿拉到面板上方。
	var mw := float(map.w * GameMap.CELL)
	var mh := float(map.h * GameMap.CELL)
	var margin := 540.0
	camera.limit_left = int(-mh - margin)
	camera.limit_top = int(-margin)
	camera.limit_right = int(mw + margin)
	camera.limit_bottom = int((mw + mh) * 0.5 + margin + RTSCamera.PANEL_H)
	add_child(camera)
	ai_friendly = not attached and not exercise and Campaign.ai_friendly   # 指挥、镜头、敌方规模为三个独立选择。
	# 自动指挥默认全托管。手动驻守以本地设置控制 T 委派资格，不自动接管任何英雄。
	if not attached:
		Settings.auto_micro_level=clampi(int(options.get("auto_micro_level",3 if ai_friendly else 0)),0,3 if ai_friendly else 2)
	_autocam_enabled=bool(options.get("auto_camera",ai_friendly))
	_autocam_target_zoom=camera.zoom.x

	hud = SagaHUD.new()
	_connect_hud_signals()
	add_child(hud)
	hud.setup(self)
	if touch_orders:hud.set_touch_ui(true)
	if not _gameplay_rng_issue.is_empty(): return
	_install_target_cursor()

	if _official_context.get("mode") == "campaign":
		mission = preload("res://chronicle/core/campaign_mission.gd").new(self)
		preload("res://chronicle/core/campaign_support.gd").bind_sortie(self, level.id())
	level.deploy(self)
	if not _gameplay_rng_issue.is_empty(): return

	camera.position = to_screen(map.cell_to_world(level.camera_start_cell()))
	camera.clamp_to_limits()
	hud.set_top(Localize.format_text("%s · %s", [level.display_title(), level.display_subtitle()], false))
	if fog:
		_fog_pass(0.0)
	Engine.time_scale=Settings.game_speed
	hud.show_intro(level.intro_lines(),level.localize_intro_text())
func _build_entry_map(environment: Script) -> void:
	world = Node2D.new()
	world.name="逻辑坐标"
	add_child(world)

	map = GameMap.new()
	world.add_child(map)
	map.init_map(level.map_w(), level.map_h(), level.map_theme(), level.map_base())
	level.paint_map(map)
	environment.paint(map,level.id())
	map.bake()
	level.decorate(map)
	map.enable_campaign_environment(level.id())


func defense_options()->void:
	if sealed or not Sortie.active(options):return
	var preset:=int(options.get("defense_waves",30))
	var bracket:=Sortie.bracket(options)
	if bracket=="custom":
		change_page.emit("home",{"page":"custom","custom_config":options.custom_config.duplicate(true)})
	else:
		if bracket=="trial":preset=-1
		elif bracket=="random":preset=0
		change_page.emit("home",{"page":"defense","preset":preset})

func _goto_menu()->void:
	if not sealed:change_page.emit("home",{})
# 驻守时的应急半速只影响本局，菜单保存的档位继续作为恢复速度。
var _tempo_base := -1.0
var _tempo_now := -1.0

func match_speed() -> float:
	if not is_equal_approx(Settings.game_speed, _tempo_base):
		_tempo_now = -1.0
	return _tempo_now if _tempo_now > 0.0 else Settings.game_speed

func toggle_defense_speed() -> void:
	if sealed or phase != Phase.FIGHT or get_tree().paused or _run_capture_input_closed() \
			or not is_instance_valid(hud.defense_watch): return
	var slow := match_speed() > 0.5
	_tempo_base = Settings.game_speed
	_tempo_now = 0.5 if slow else (1.0 if _tempo_base <= 0.5 else _tempo_base)
	Engine.time_scale = _tempo_now
	hud.defense_watch.sync_speed()
	hud.show_order_hint(Localize.text("游戏速度") + "  ×%.1f" % _tempo_now, 1.0)

func _on_settings_applied() -> void:
	# A late cloud pull can arrive during play. Respect presentation/pause clocks
	# and let _close_pause apply the new speed after an already paused battle.
	if is_inside_tree() and phase in [Phase.DEPLOY, Phase.FIGHT] and not get_tree().paused:
		Engine.time_scale = match_speed()


## 安卓系统「返回键」：开/关暂停菜单——而非默认「直接退出 app」(被当成闪退)。
func _notification(what: int) -> void:
	if what == NOTIFICATION_EXIT_TREE:
		_release_custom_cursor_resources()
	elif what == NOTIFICATION_WM_MOUSE_EXIT or what == NOTIFICATION_PAUSED:
		if not touch_orders and not _touch_mode:
			_desktop_leave()
	elif what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		if touch_orders:touch_orders.reset()
		if touch_orders and mission and mission.touch_notes:mission.touch_notes.swipe.reset()
		if not touch_orders and not _touch_mode: _desktop_leave()
		elif overlay is Overlay: overlay.pointer = Vector2.INF
		if level != null and level.has_method("cancel_hook_line"):
			level.cancel_hook_line()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST and not touch_orders:
		if _run_capture_input_closed(): return
		if hud != null and hud._pause_root != null and hud._pause_root.visible:
			hud.pause_back()
		else:
			_open_pause()


func _open_pause() -> void:
	if _run_capture_input_closed(): return
	if phase == Phase.END or phase == Phase.INTRO:
		return
	if level != null and level.has_method("cancel_hook_line"):
		level.cancel_hook_line()
	if touch_orders:touch_orders.reset()
	get_tree().paused = true
	hud.show_pause()


func _close_pause() -> void:
	if _run_capture_input_closed(): return
	if not _gameplay_rng_issue.is_empty():
		if hud != null:
			hud.show_message(Localize.text("本局运行异常，已暂停。请重新开始或返回主菜单。"), 6.0)
		return
	get_tree().paused = false
	if phase != Phase.END:
		Engine.time_scale = match_speed()   # 恢复对战时套用最新游戏速度（设置改了即生效）
	hud.hide_pause()


## ---------- 关卡可用的辅助 API ----------

func to_screen(p: Vector2) -> Vector2:
	return map.project(p) if map != null else GameMap.ISO * p


func to_logic(p: Vector2) -> Vector2:
	return map.unproject(p) if map != null else GameMap.ISO_INV * p


func view_point(p:Vector2, height:=.0)->Vector2:
	if viewport_bridge!=null:return viewport_bridge.pixel(p,height)
	return get_viewport().get_canvas_transform()*to_screen(p)

func _advance_click(dt:float)->void:
	if _click_fx_t>0. and not (_hold_move and _hold_move.active):
		_click_fx_t=maxf(0.,_click_fx_t-dt)

func pointer_point(pixel:Vector2,snap:=false)->Vector2:
	if viewport_bridge!=null:return viewport_bridge.to_order(pixel,snap)
	return get_canvas_transform().affine_inverse()*pixel

func cursor_point()->Vector2:
	return pointer_point(get_viewport().get_mouse_position())

func entity_ids_available(count: int = 1) -> bool:
	return count >= 0 and next_entity_id >= 1 and next_entity_id <= ENTITY_ID_EXHAUSTED \
		and count <= ENTITY_ID_EXHAUSTED - next_entity_id


func _allocate_entity_id() -> int:
	if not _gameplay_rng_issue.is_empty(): return 0
	if not entity_ids_available(1):
		_gameplay_rng_stop("ENTITY_ID_EXHAUSTED")
		return 0
	var allocated: int = next_entity_id
	next_entity_id += 1
	# Failed later construction burns this ID. No rollback/reuse, including death.
	return allocated


func spawn_unit(key: String, faction: int, world_pos: Vector2, observers: Array[Vector3i] = []) -> SagaUnit:
	if not _gameplay_rng_issue.is_empty(): return null
	if not _defs.has(key) or not world_pos.is_finite():
		_gameplay_rng_stop("ENTITY_SPAWN_ARGUMENTS")
		return null
	var stable_id: int = _allocate_entity_id()
	if stable_id == 0: return null
	var u := SagaUnit.new()
	u.entity_id = stable_id
	units_root.add_child(u)
	u.setup(key, _defs[key], faction, self, map)
	if not u.is_building and not u.map.is_open_world(world_pos, u.movement_profile):
		var legal := u.map.nearest_open(map.world_to_cell(world_pos), u.movement_profile)
		if legal.x < 0:
			u.queue_free()
			push_error("No passable spawn region for " + key)
			return null
		world_pos = map.cell_to_world(legal)
	if u.is_hero and faction == SagaUnit.FACTION_LIANG and u.inventory != null and hero_item_progress.has(key):
		if not u.inventory.restore(hero_item_progress[key]):
			# Keep the retired snapshot if its UID domain is not installed yet.
			u.queue_free()
			return null
		hero_item_progress.erase(key)
	if u.is_hero and faction == SagaUnit.FACTION_LIANG and u.inventory != null:
		# 复活恢复旧包后补到至少一瓶，不覆盖满栏，也不重复累加。
		if not u.inventory.has_item("health_potion"):
			u.inventory.add_item("health_potion", 1)
		if key not in _hero_roster_keys:
			_hero_roster_keys.append(key)
	if track_hero_combat_stats and u.is_hero and faction == SagaUnit.FACTION_LIANG:
		_ensure_hero_combat_stat(u.key, u.display_name)
	if u.ability != "" and _abilities.has(u.ability):
		u.ability_cd = _abilities[u.ability]["cd"]
	if economy and tech_hp != 1.0 and faction == SagaUnit.FACTION_LIANG and not u.is_building and not u.is_hero:
		u.max_hp *= tech_hp
		u.hp = u.max_hp
	if _official_context.get("mode") == "campaign" and level.uses_campaign_difficulty() \
			and faction == SagaUnit.FACTION_GUAN and not u.is_resource and not u.is_noncombat:
		var cdiff := Campaign.normalize_campaign_difficulty(Campaign.campaign_difficulty)
		var hp_m: float = level.campaign_enemy_hp_mult(cdiff)
		var atk_m: float = level.campaign_enemy_atk_mult(cdiff)
		if not is_equal_approx(hp_m, 1.0):
			u.max_hp = maxf(1.0, roundf(u.max_hp * hp_m))
			u.hp = u.max_hp
		if not is_equal_approx(atk_m, 1.0) and u.atk > 0.0:
			u.atk = maxf(1.0, roundf(u.atk * atk_m))
	u.position = world_pos
	# 迷雾中新刷出的官军按「此刻真实视野」初始化，不能借用上一拍缓存先闪现一帧。
	if fog and faction == SagaUnit.FACTION_GUAN:
		var seen_now := _has_live_sight_at(world_pos, observers)
		u.fog_visible = (seen_now or is_explored_world(world_pos)) if u.is_building else seen_now
		u.visible = u.fog_visible
	u.died.connect(_on_unit_died)
	u.story_resolved.connect(_on_unit_story_resolved)
	if not u.is_building and not u.is_resource:
		u.ai_tick_phase = AI_TICK_PHASES[_ai_spawn_serial % AI_TICK]
		_ai_spawn_serial += 1
	units.append(u)
	if field_talents and u.is_hero:field_talents.attach(u)
	if u.is_building: configure_production_berth(u)
	return u


func spawn_at(key: String, faction: int, cell: Vector2i) -> SagaUnit:
	var d: Dictionary = _defs.get(key, {})
	var is_bld := bool(d.get("building", false)) and not d.has("res_kind")
	# 任务建筑沿用 captive 禁止战斗交互；是否有实体占地由 register_building_footprint 统一决定。
	# 建筑必须落在关卡声明的准确格位；机动单位/资源仍避开实心地形。
	var at := cell if is_bld else map.nearest_open(cell, String(d.get("movement_profile", "land")))
	if at.x < 0:
		push_error("No valid spawn terrain for " + key)
		return null
	var u := spawn_unit(key, faction, map.cell_to_world(at))
	if u == null: return null
	if is_bld:
		register_building_footprint(u)
	elif u != null and u.is_resource and (u.res_kind=="wood" or (map.clearance and u.res_kind=="gold")):
		# 树干与驻守金矿各自独占一格，采空时同步释放。
		u.set_meta("fcell", at)
		u.set_meta("fhalf", 0)
		u.set_meta("resource_footprint", true)
		map.block_footprint(at, 0, true)
		u.set_meta("footprint_blocked", true)
		if map.clearance and u.res_kind=="gold":map.register_clearance(u,at,0)
	return u


func register_building_footprint(bld: SagaUnit) -> void:
	if bld == null or not is_instance_valid(bld) or not bld.is_building or bld.is_resource \
			or (bld.is_captive and not bool(bld.setup_def.get("mission_solid",false))) or bool(bld.get_meta("footprint_blocked", false)):
		return
	var c: Vector2i = bld.get_meta("fcell", map.world_to_cell(bld.position))
	var half: int = int(bld.get_meta("fhalf", building_footprint_half(bld.key)))
	bld.set_meta("fcell", c)
	bld.set_meta("fhalf", half)
	map.block_footprint(c, half, true)
	bld.set_meta("footprint_blocked", true)
	if map.clearance:
		map.register_clearance(bld,c,half)
		# Those already outside the site need only a small local correction
		# if they stood with one shoulder inside the future wall.
		for pawn:SagaUnit in units:
			if not _wall_actor(pawn):continue
			if absi(map.world_to_cell(pawn.position).x-c.x)>half+1 or absi(map.world_to_cell(pawn.position).y-c.y)>half+1:continue
			eject_from_buildings(pawn)
	_refresh_building(bld)

func _refresh_building(bld:SagaUnit)->void:
	if is_instance_valid(viewport_bridge) and viewport_bridge.has_method("refresh_building"):
		viewport_bridge.refresh_building(bld)

func _wall_actor(pawn:SagaUnit)->bool:
	return is_instance_valid(pawn) and pawn.hp>0. and not pawn.is_building and not pawn.is_resource \
			and not pawn.garrisoned and pawn.story_outcome=="" and pawn.movement_profile=="land"

func rebuild_clearance()->void:
	if not map.clearance:return
	for u:SagaUnit in units:
		if u.hp<=0. or not u.get_meta("footprint_blocked",false):continue
		if (u.is_building and not u.is_resource) or u.res_kind=="gold":
			map.register_clearance(u,u.get_meta("fcell",map.world_to_cell(u.position)),int(u.get_meta("fhalf",0)))
	for pawn:SagaUnit in units:
		if _wall_actor(pawn) and map.clearance.close_to_wall(pawn.position):eject_from_buildings(pawn)


func unregister_building_footprint(bld: SagaUnit) -> void:
	if bld == null or not is_instance_valid(bld) or not bool(bld.get_meta("footprint_blocked", false)):
		return
	map.block_footprint(bld.get_meta("fcell"), int(bld.get_meta("fhalf", 1)), false)
	bld.set_meta("footprint_blocked", false)
	if map.clearance:map.remove_clearance(bld.entity_id)
	_refresh_building(bld)


func _blocking_building_at_cell(c: Vector2i, attacker_faction: int) -> SagaUnit:
	for u in units:
		if not (is_instance_valid(u) and u.hp > 0.0 and u.is_building and not u.is_resource \
				and u.faction != attacker_faction and not u._pending_build \
				and bool(u.get_meta("footprint_blocked", false))):
			continue
		var fc: Vector2i = u.get_meta("fcell", map.world_to_cell(u.position))
		var half := int(u.get_meta("fhalf", building_footprint_half(u.key)))
		if c.x >= fc.x - half and c.x <= fc.x + half and c.y >= fc.y - half and c.y <= fc.y + half:
			return u
	return null


## 进攻方的动态路线为空时，沿“忽略建筑的静态地形路线”找到第一座堵路建筑。
## 只在声明了固定威胁来路的经营关中启用，不改变普通战役 AI。
func resolve_path_blocker(mover: SagaUnit, destination: Vector2, known_no_dynamic_route := false) -> SagaUnit:
	if mover == null or not is_instance_valid(mover) or mover.faction != SagaUnit.FACTION_GUAN \
			or mover.movement_profile != "land" or not economy or level.threat_gates().is_empty():
		return null
	if not known_no_dynamic_route and not map.find_path(mover.position, destination, mover.faction, mover.movement_profile).is_empty():
		return null
	# 波次的最终目的地是忠义堂周围各轴 ±70 的落点。先攻本路可接触的关隘；
	# 门破、前方另有封锁或其他临时目标，仍按原预算解析静态路线上第一座障碍。
	if outposts and mover.has_meta("defense_lane") and is_instance_valid(level.hall) \
			and destination.distance_squared_to(level.hall.position) <= 2.0 * 70.0 * 70.0:
		var gate := preload("res://chronicle/defense/threat84.gd").lane_gate(mover)
		if gate != null:
			return gate
	var revision := map.navigation_revision()
	if revision != _blocker_cache_revision:
		_blocker_cache_revision = revision
		_blocker_cache.clear()
	var from_cell := map.world_to_cell(mover.position)
	var to_cell := map.world_to_cell(destination)
	var cache_key := "%d,%d|%d,%d|%d" % [from_cell.x, from_cell.y, to_cell.x, to_cell.y, revision]
	if _blocker_cache.has(cache_key):
		var cached = _blocker_cache[cache_key]
		if cached == null:
			return null
		if is_instance_valid(cached) and cached.hp > 0.0 and bool(cached.get_meta("footprint_blocked", false)):
			return cached
		_blocker_cache.erase(cache_key)
	if _blocker_query_budget <= 0:
		return null
	_blocker_query_budget -= 1
	var blocker: SagaUnit = null
	for cell in map.find_static_cell_path(mover.position, destination, mover.faction, mover.movement_profile):
		if not map.is_dynamic_blocked(cell):
			continue
		blocker = _blocking_building_at_cell(cell, mover.faction)
		if blocker != null:
			break
	_blocker_cache[cache_key] = blocker
	return blocker


## 成批生成敌军并向目标 attack-move（波次用）。返回生成的单位数组。
func spawn_group(key: String, n: int, faction: int, gate: Vector2i, target_w: Vector2, spread := 2) -> Array:
	if not _gameplay_rng_issue.is_empty(): return []
	if not entity_ids_available(maxi(0, n)):
		_gameplay_rng_stop("ENTITY_WAVE_CAPACITY")
		return []
	var out: Array = []
	# 同组官军同步进场。循环内只增官军，友军、侦察计时和时钟不变。
	var observers:Array[Vector3i]=[]
	if outposts and fog and faction == SagaUnit.FACTION_GUAN and n > 1:
		observers = _spawn_observers()
	for i in range(n):
		var cell_x := gameplay_randi_range(-spread, spread)
		if not cell_x.ok: return out
		var cell_y := gameplay_randi_range(-spread, spread)
		if not cell_y.ok: return out
		var offset := Vector2i(cell_x.value, cell_y.value)
		var profile := String(_defs[key].get("movement_profile", "land"))
		var cell:Vector2i
		if faction==SagaUnit.FACTION_GUAN and profile=="water" and level.has_method("escort_entry"):
			cell=level.escort_entry(gate,next_entity_id,i)
		elif faction==SagaUnit.FACTION_GUAN and _defs[key].get("building",false) and level.has_method("emplacement_cell"):
			cell=level.emplacement_cell(map,gate,offset)
		elif faction==SagaUnit.FACTION_GUAN and level.has_method("landing_cell"):
			cell=level.landing_cell(map,gate,offset,profile)
		else:
			cell=map.nearest_open(gate+offset,profile)
		if cell.x<0:
			_gameplay_rng_stop("WAVE_LANDING")
			return out
		var u := spawn_unit(key, faction, map.cell_to_world(cell), observers)
		if u == null:
			_gameplay_rng_stop("WAVE_UNIT_CREATION")
			return out
		var target_x := gameplay_randf_range(-70.0, 70.0)
		if not target_x.ok: return out
		var target_y := gameplay_randf_range(-70.0, 70.0)
		if not target_y.ok: return out
		if outposts and u.faction==SagaUnit.FACTION_GUAN and u.is_building:
			# Static enemy emplacements from the custom roster reserve their own
			# cell, never the full three-cell corridor of an enclosed tower.
			u.set_meta("fhalf",0)
			register_building_footprint(u)
		elif profile!="water" or not level.has_method("escort_entry"):
			u.order_amove(target_w + Vector2(target_x.value, target_y.value))
		out.append(u)
	return out


func units_of(faction: int, key := "") -> Array:
	return units.filter(func(u) -> bool:
		return is_instance_valid(u) and u.hp > 0.0 and u.faction == faction and (key == "" or u.key == key))


func count_alive(faction: int, key := "") -> int:
	return units_of(faction, key).size()


func find_unit(key: String) -> SagaUnit:
	for u in units:
		if is_instance_valid(u) and u.key == key and u.hp > 0.0:
			return u
	return null


func hero_alive(key: String) -> bool:
	return find_unit(key) != null


func players_alive() -> int:
	var n := 0   # 朴素循环：不再每次 filter 新建数组+lambda（关卡条件/音乐每帧多次调用）
	for u in units:
		if is_instance_valid(u) and u.faction == SagaUnit.FACTION_LIANG and not u.is_building and u.hp > 0.0:
			n += 1
	return n


func enemies_alive() -> int:
	var n := 0
	for u_v in units:
		if not is_instance_valid(u_v):
			continue
		var u: SagaUnit = u_v
		if u.faction == SagaUnit.FACTION_GUAN and not u.is_building and u.hp > 0.0 and u.story_outcome.is_empty():
			n += 1
	return n


## 声音坐标与镜头一致。只报告参战且玩家已知的交锋，绝不通过声音探雾。
func sound_position(u: SagaUnit) -> Vector2:
	if not is_inside_tree() or u == null or u.garrisoned or u.is_resource or u.story_assistance_hidden():
		return Vector2.INF
	if u.faction == SagaUnit.FACTION_GUAN:
		if u._invis_t > 0.0 or u.hidden_in_reeds or not u.fog_visible or not is_visible_world(u.position):
			return Vector2.INF
	return view_point(u.position,.85)


func unit_sound(u: SagaUnit, event: String, gain: float, spread: float, gap: int) -> void:
	if phase == Phase.END or not Sfx.enabled:
		return
	var screen := sound_position(u)
	if screen.is_finite():
		Sfx.play_at(event, screen, gain, spread, gap)


func report_audio_contact(victim: SagaUnit, attacker: SagaUnit, critical: bool, basic := false) -> void:
	if phase != Phase.FIGHT or victim.is_resource or attacker.is_resource:
		return
	var friendly := victim.faction == SagaUnit.FACTION_LIANG
	if not friendly and (not victim.fog_visible or victim.hidden_in_reeds or victim._invis_t > 0.0):
		return
	if friendly and victim.is_building and level.has_method("contact"):
		level.contact(self,victim)
	Music.note_contact(get_instance_id(), friendly and (victim.is_hero or victim.is_building))
	if not basic and (critical or attacker.is_ranged):
		unit_sound(victim, "hit", -5.5 if critical else -10.0, .058, 107)


func _strike_focus(u: SagaUnit) -> bool:
	return u.faction == SagaUnit.FACTION_LIANG and u.is_hero and (u.selected or selection.is_empty())


func confirm_strike(attacker: SagaUnit, victim: SagaUnit, loss: float, shield: float, critical: bool) -> void:
	if phase != Phase.FIGHT or victim.is_resource or attacker.is_resource or loss+shield <= 0.:return
	if _hidden_contact(victim) or _hidden_contact(attacker):return
	var guarded := shield > .0 and loss <= .0
	var focus := _strike_focus(attacker)
	var heavy := attacker._swing_kind in [SagaUnit.WK.AXE,SagaUnit.WK.IRON_STAFF] or attacker.is_cavalry
	var force := (.77 if heavy else .5) + (.32 if critical else .0) + (.13 if victim.hp <= .0 else .0)
	if guarded:force = .38
	if attacker.is_ranged:force *= .76
	strike_landed.emit(attacker,victim,minf(1.,force),focus,guarded)
	if not Sfx.enabled:return
	var point := sound_position(victim)
	if not point.is_finite():return
	var cue := "strike_edge"
	if guarded:cue = "strike_guard"
	elif attacker.is_ranged:cue = "strike_shaft" if not heavy else "strike_cleave"
	else:
		match attacker._attack_sfx_name():
			"atk_axe":cue = "strike_cleave"
			"atk_mace","atk_staff":cue = "strike_iron"
			"atk_spear":cue = "strike_thrust"
			"atk_fist":cue = "strike_punch"
	Sfx.strike(cue,point,focus,critical and not guarded,heavy)


func _order_sound(queued: bool, action := "order") -> void:
	Sfx.play("queue" if queued else action)


func msg(text: String, dur := 3.5) -> void:
	hud.show_message(text, dur)


func set_top(text: String) -> void:
	hud.set_top(text)


func center_camera_cell(cell: Vector2i) -> void:
	camera.position = to_screen(map.cell_to_world(cell))
	camera.clamp_to_limits()


func _jump_alert_or_home() -> void:
	camera.hold_manual_view()
	if _alert_t > 0.0:
		camera.position = to_screen(_alert_pos)
		camera.clamp_to_limits()
	else:
		center_camera_cell(level.camera_start_cell())


func _save_camera_loc(n: int) -> void:
	_camera_locs[n] = camera.view_center()
	if is_instance_valid(viewport_bridge) and viewport_bridge.has_method("state"):
		_camera_poses[n] = viewport_bridge.state()
	msg(Localize.format_text("已记录镜头位置 F%d", n), 1.1)
	Sfx.play("click")


func _jump_camera_loc(n: int) -> void:
	if not _camera_locs.has(n):
		msg(Localize.format_text("F%d 尚未记录镜头位置", n), 1.1)
		return
	camera.hold_manual_view()
	if not (_camera_poses.has(n) and is_instance_valid(viewport_bridge) \
			and viewport_bridge.has_method("recall") and viewport_bridge.recall(_camera_poses[n])):
		camera.position = _camera_locs[n]
		camera.clamp_to_limits()
	Sfx.play("select")


## 主地图和小地图用同一套落点及 Shift 排队规则。
func confirm_armed_march(p: Vector2, queued: bool, exact := false, hit: SagaUnit = null) -> bool:
	if _field_order_armed != "":
		_confirm_field_order(p, queued, exact, hit)
	elif _amove_armed:
		_order_amove_at(p, queued, exact, hit)
		_disarm_amove()
	elif _patrol_armed:
		_order_patrol_at(p, queued)
		_disarm_patrol()
	else:
		return false
	return true


func pointing_spell() -> bool:
	return not _ability_armed.is_empty() or not _item_armed.is_empty()


# 小地图已经是世界坐标，因此不取主镜头深度，也不沿镜头方向二次投射。
# 色点只协助选择当前可见且合法的单位，不能借此锁定阴影里的位置记忆。
func _map_cast_unit(logic_pos: Vector2, pixels_per_unit: Vector2, spec: Dictionary) -> SagaUnit:
	var team := String(spec.get("unit_team", "enemy"))
	var best: SagaUnit
	var nearest := INF
	for u: SagaUnit in units:
		if not is_instance_valid(u) or u.hp <= 0.0 or u.garrisoned or u.is_resource or u.story_outcome != "":
			continue
		if u.story_assistance_hidden() or (bool(spec.get("hero_only", false)) and not u.is_hero): continue
		if bool(spec.get("combat_only", false)) and (u.is_building or u.is_captive): continue
		var gap := ((u.position - logic_pos) * pixels_per_unit).length_squared()
		var reach := (9.0 if touch_orders else 4.0) + (2.0 if u.is_hero else 0.0)
		if gap >= nearest or gap > reach * reach: continue
		if _armed_unit_at(Vector2.ZERO, team, true, u) == null: continue
		best = u
		nearest = gap
	return best


func aim_from_minimap(logic_pos: Vector2, pixels_per_unit: Vector2) -> void:
	if not pointing_spell() or not logic_pos.is_finite() or phase != Phase.FIGHT \
			or get_tree().paused or _run_capture_input_closed() or not _gameplay_rng_issue.is_empty(): return
	var spec := _aim_spec()
	var hit: SagaUnit
	if spec.get("target", "point") == "unit":
		hit = _map_cast_unit(logic_pos, pixels_per_unit, spec)
	# 从快捷键松开施法切回确认模式，避免移镜后松键误投。
	_release_cast_key = KEY_NONE
	var p := to_screen(logic_pos)
	if _ability_armed != "":
		_cast_armed_at(p, true, hit)
	else:
		_cast_item_armed_at(p, true, hit)


func minimap_order(logic_pos: Vector2, amove: bool, queued := false) -> void:
	var p := to_screen(logic_pos)
	if amove:
		_order_amove_at(p, queued)
		_disarm_amove()
	elif (DesktopHost.supported or touch_orders) and hud != null and hud.minimap != null:
		_issue_context_order(p, queued, false, hud.minimap.resource_marker_at(logic_pos))
	else:
		_issue_order(p, queued)


func win(line: String) -> void:
	_end(true, line)


func lose(line: String) -> void:
	_end(false, line)


func spawn_projectile(from: SagaUnit, target: SagaUnit, dmg: float, crit := false, splash := 0.0,
		slow_mult := 1.0, slow_dur := 0.0, critical_slots := 0, source_id := "", skill_attack := false,
		origin := Vector2.INF) -> void:
	var p := SagaProjectile.new()
	p.skill_attack = skill_attack
	p.trait_critical_slots_at_launch = critical_slots if crit else 0
	p.trait_critical_at_launch = p.trait_critical_slots_at_launch > 0
	fx_root.add_child(p)
	p.position = origin if origin.is_finite() else from.position + Vector2(0, -4)
	p.splash = splash
	p.on_slow_mult = slow_mult
	p.on_slow_dur = slow_dur
	p.setup(from, target, dmg, crit)
	if source_id!="":p.damage_ability_id=source_id
	if from.encounter!=null:from.encounter.glyphs.fired(p)


## 李逵 E·蛮力：一次触发只建一个效果节点，内部为范围内每名敌军各维护一把追踪飞斧。
## 返回节点供自检直接推进；没有合法目标时返回 null。
func spawn_li_brawn_axes(caster: SagaUnit, effect_radius: float, art := "axe", eligible := Callable()):
	if not _gameplay_rng_issue.is_empty(): return null
	if not is_instance_valid(caster) or caster.hp <= 0.0:
		return null
	var foe := SagaUnit.FACTION_GUAN if caster.faction == SagaUnit.FACTION_LIANG else SagaUnit.FACTION_LIANG
	var hits: Array = []
	for u in units_near(caster.position, effect_radius + 32.0):
		if not (is_instance_valid(u) and u.faction == foe and u.hp > 0.0):
			continue
		if u.is_building or u.is_resource or u.garrisoned or u.story_outcome != "" or u.is_captive:
			continue
		if caster.position.distance_to(u.position) > effect_radius:
			continue
		# 有选敌条件的变招在投掷前筛选，空挥不产生飞斧模型或音效。
		if eligible.is_valid() and not eligible.call(u):
			continue
		var hit_dmg := caster.secondary_basic_damage_against(u)
		if hit_dmg > 0.0:
			hits.append({"target": u, "dmg": hit_dmg})
	if hits.is_empty():
		return null
	var fx := LiBrawnAxesFx.new()
	fx.position = caster.position + Vector2(0, -8)
	fx.caster = caster
	fx.game = self
	fx.hits = hits
	fx.tex = Art.item_texture(art)
	if fx.tex == null:
		fx.tex = Art.ability_projectile_texture(art)
	fx_root.add_child(fx)
	unit_sound(caster, "sk_axes", -8.0, 0.1, 55)
	return fx


## 武松 R·狂战斧分裂：主目标身后 100°、120 距离的活体敌军各吃一次独立计算的普通伤害比例。
## 直接结算副目标，不走 _deal_hit，因此不会暴击、吸血、附带攻击特效或递归分裂。
func spawn_wu_cleave(caster: SagaUnit, primary: SagaUnit, fraction: float) -> Array:
	return secondary_arc(caster, primary, fraction, 120.0, "wu_drunkgod")


## 武松和开山斧从主目标量距离。水刀以挥刀者为扇心，覆盖与浪头相同的扇区。
func secondary_arc(caster: SagaUnit, primary: SagaUnit, fraction: float, reach: float, source: String,
		limit := 0, degrees := 100.0, origin := Vector2.INF, strike_power := -1.0) -> Array:
	if not _gameplay_rng_issue.is_empty(): return []
	var hit: Array = []
	if not is_instance_valid(caster) or not is_instance_valid(primary) or fraction <= 0.0:
		return hit
	var dir := primary.position - caster.position
	if dir.length() < 1.0:
		dir = Vector2(-1.0 if caster.face_left else 1.0, 0.0)
	dir = dir.normalized()
	if not origin.is_finite(): origin = primary.position
	var half_angle := deg_to_rad(degrees * 0.5)
	var tide := source == "guan_sheng_w"
	var anchor := origin if tide else primary.position
	var nearby := enemy_candidates_near(anchor, reach + 32.0, caster.faction) if limit > 0 else units_near(anchor, reach + 32.0)
	if limit > 0:
		var center := primary.position
		nearby.sort_custom(func(a, b):
			var da := center.distance_squared_to(a.position)
			var db := center.distance_squared_to(b.position)
			return da < db if da != db else a.entity_id < b.entity_id)
	for u in nearby:
		if u == primary or not (is_instance_valid(u) and u.faction != caster.faction and u.hp > 0.0):
			continue
		if u.is_building or u.is_resource or u.garrisoned or u.story_outcome != "" or u.is_captive:
			continue
		var rel: Vector2 = u.position - origin
		if u.position.distance_to(anchor) > reach + (u.radius if not tide and limit == 0 else 0.0) or rel.dot(dir) <= 0.0:
			continue
		if absf(dir.angle_to(rel.normalized())) > half_angle:
			continue
		var dmg := caster.secondary_basic_damage_against(u, strike_power) * fraction
		if dmg <= 0.0:
			continue
		if u.is_phys_immune():
			u.absorb_physical_damage(dmg, caster)
		else:
			u.take_damage(dmg, caster, false, false, source)
			if not _gameplay_rng_issue.is_empty(): return hit
		spawn_impact(u.position, true, u)
		hit.append(u)
		if limit > 0 and hit.size() >= limit: break
	# 由调用方按实际命中列表绘制刀光。
	return hit


## 近战命中火花（heavy=斧/重击更大）
func _hidden_contact(victim: SagaUnit) -> bool:
	if not is_instance_valid(victim) or victim.faction != SagaUnit.FACTION_GUAN:
		return false
	return victim.hidden_in_reeds or victim._invis_t > 0.0 or (fog and not is_visible_world(victim.position))


func spawn_impact(lp: Vector2, heavy := false, victim: SagaUnit = null, melee_source: SagaUnit = null) -> void:
	var focused := is_instance_valid(melee_source) and _strike_focus(melee_source)
	if _lite_fx:
		var limit := LITE_IMPACT_BUDGET + (7 if focused else (4 if heavy else 0))
		if _impact_fx_frame >= limit:
			return
		_impact_fx_frame += 1
	var fx := HitSpark.new()
	fx.position = lp + Vector2(0, -6)
	fx.heavy = heavy
	if _hidden_contact(victim):fx.set_meta("_art_concealed", true)
	elif is_instance_valid(melee_source) and is_instance_valid(victim):
		# 仅普通近战实击使用。致命一击在绘制前就可能移走人物，保留体型作回退。
		# 临时数据不入档，不记录隐身攻击者的位置或方向。
		fx.set_meta("_art_melee", {
			"actor": -1 if _hidden_contact(melee_source) else melee_source.entity_id,
			"victim": victim.entity_id, "building": victim.is_building, "radius": victim.radius,
			"mounted": victim.is_cavalry, "water": victim.movement_profile == "water", "focused": focused
		})
	fx_root.add_child(fx)


## 屏震（相机偏移抖动）。只在画面可见区域附近才震，免得远处交战晃屏。
func shake(amount: float, at := Vector2.INF) -> void:
	if camera == null or not is_instance_valid(camera):
		return
	if at != Vector2.INF:
		# camera.position 是视图中心（iso 屏幕空间）；偏移超出半屏的 ~0.7 倍则不震
		var off := to_screen(at) - camera.view_center()
		var rect := get_viewport().get_visible_rect()
		if off.length() > rect.size.length() * 0.7 / camera.zoom.x:
			return
	camera.add_shake(amount)


## 飘字伤害（fx 层）。crit=暴击放大变色；on_player=落在己方单位上（偏红警示）。
func spawn_damage(lp: Vector2, amount: float, crit := false, on_player := false, victim: SagaUnit = null, direct: SagaUnit = null, volley:=Vector3i(-1,0,0)) -> void:
	if amount < 1.0 or not Settings.show_damage:
		return
	var focused := is_instance_valid(direct) and _strike_focus(direct)
	if _lite_fx:
		# 己方受创/暴击保留额外额度；普通 AoE 不再为数百个目标同时各建一个逐帧 Node2D。
		var limit := LITE_DAMAGE_BUDGET + (9 if focused else (6 if crit or on_player else 0))
		if _damage_fx_frame >= limit:
			return
		_damage_fx_frame += 1
	var fl := FloatLabel.new()
	var hit:=_stampede_origin if victim!=null and victim==_stampede_victim else lp
	fl.position = hit + Vector2(0, -float(radius_hint()))
	fl.amount = int(round(amount))
	fl.crit = crit
	fl.on_player = on_player
	if volley.x>=0 and is_instance_valid(victim) and victim.encounter and victim!=overlay.hover_unit and (not is_instance_valid(_active) or _active._target!=victim):
		var locked:Dictionary=victim.encounter.focus
		if not locked or locked.get("unit")!=victim:
			fl.set_meta(&"volley",Vector4i(volley.x,volley.y,volley.z,fl.amount))
	if focused:
		fl.set_meta(&"direct_hit",true)
		if is_instance_valid(victim):
			fl.set_meta(&"target_height",clampf(1.82*float(victim.get_meta(&"trial_giant",1.)),2.05,5.6))
	if _hidden_contact(victim):fl.set_meta("_art_concealed", true)
	fx_root.add_child(fl)


func radius_hint() -> int:
	return 26


func ability_def(id: String) -> Dictionary:
	return _abilities.get(id, {})


## 遭袭告警（被多处调用，内部节流）：小地图闪烁 + 音效 + 提示
func alert(pos: Vector2) -> void:
	_alert_pos = pos
	if _alert_t <= 0.0:
		msg(Localize.text("⚠ 寨子遭到攻击！"), 2.0)
	_alert_t = 2.0
	Sfx.play("alert", 0.0, 0.0, 6000)


## 英雄升级金光
func spawn_levelup(lp: Vector2) -> void:
	_spawn_ability_fx(lp, 52.0, Color("ffe066"))
	if is_visible_world(lp):
		Sfx.play("levelup", 0.0, 0.02, 300)


## ---------- 经济（遭遇战）----------

func can_afford(g: int, w: int) -> bool:
	return gold >= g and wood >= w


## QA-only tap for player resource events. Production leaves this empty (no-op).
var qa_resource_observer: Callable = Callable()


func _qa_resource_event(kind: String, g: int, w: int) -> void:
	if qa_resource_observer.is_valid():
		qa_resource_observer.call(kind, g, w)


func spend(g: int, w: int) -> bool:
	if not can_afford(g, w):
		return false
	gold -= g
	wood -= w
	_qa_resource_event("spend", g, w)
	return true


func refund(g: int, w: int) -> void:
	gold += g
	wood += w
	_qa_resource_event("refund", g, w)


func deliver_cargo(worker:SagaUnit,depot:SagaUnit,kind:String,amount:int)->void:
	var paid:=amount if kind=="gold" else maxi(1,roundi(amount*.5))
	add_resources(paid if kind=="gold" else 0,paid if kind!="gold" else 0,worker.faction)
	if worker.faction==SagaUnit.FACTION_LIANG and level.has_method("defense_report"):
		level.tally("earned_"+kind,paid)
		defense_event.emit("income",worker.position,{"unit":worker,"depot":depot,"kind":kind,"amount":paid})

func add_resources(g: int, w: int, faction := SagaUnit.FACTION_LIANG) -> void:
	# 玩家(梁山)用主资源池 gold/wood；其它阵营(如 AI 官军)各自记在 faction_res 私池里，
	# 让 1v1 双方经济互不串账（工人卸货按自己阵营进自己的库）。默认阵营=玩家，保持原有调用不变。
	if faction == SagaUnit.FACTION_LIANG:
		gold += g
		wood += w
		_qa_resource_event("income", g, w)
		return
	if not faction_res.has(faction):
		faction_res[faction] = {"gold": 0.0, "wood": 0.0}
	faction_res[faction]["gold"] = maxf(0.0, float(faction_res[faction]["gold"]) + float(g))
	faction_res[faction]["wood"] = maxf(0.0, float(faction_res[faction]["wood"]) + float(w))


## 某阵营当前金/木（玩家=主池；其它=私池）。供 AI/SagaHUD 读取。
func faction_gold(faction: int) -> float:
	if faction == SagaUnit.FACTION_LIANG:
		return float(gold)
	return float(faction_res.get(faction, {}).get("gold", 0.0))


func faction_wood(faction: int) -> float:
	if faction == SagaUnit.FACTION_LIANG:
		return float(wood)
	return float(faction_res.get(faction, {}).get("wood", 0.0))


func faction_can_afford(faction: int, g: int, w: int) -> bool:
	return faction_gold(faction) >= float(g) and faction_wood(faction) >= float(w)


## 从某阵营私池扣费（玩家走 spend）。成功返回 true。
func faction_spend(faction: int, g: int, w: int) -> bool:
	if not faction_can_afford(faction, g, w):
		return false
	if faction == SagaUnit.FACTION_LIANG:
		gold -= g
		wood -= w
		return true
	faction_res[faction]["gold"] = float(faction_res[faction]["gold"]) - float(g)
	faction_res[faction]["wood"] = float(faction_res[faction]["wood"]) - float(w)
	return true


## 已占人口：玩家方非建筑单位的 pop 之和（默认每个 1）
func used_pop() -> int:
	var n := 0
	for u in units:
		if is_instance_valid(u) and u.faction == SagaUnit.FACTION_LIANG and not u.is_building and u.hp > 0.0:
			n += int(u.setup_def.get("pop", 1))
	return n


## 最近的资源点（kind 限定金/木；空=不限）
func _resource_safe_for_auto(node: SagaUnit, w: SagaUnit) -> bool:
	if node == null or not is_instance_valid(node):
		return false
	if w == null or not is_instance_valid(w):
		return true
	if fog and w.faction == SagaUnit.FACTION_LIANG and not is_explored_world(node.position):
		return false
	var np := node.position
	if outposts and map.roads and w.movement_profile=="land":
		if not preload("res://chronicle/defense/mine_access.gd").accessible(w,node):return false
	for e: SagaUnit in units:
		if not is_instance_valid(e) or e.hp <= 0.0 or e.faction == w.faction:
			continue
		if e.is_resource or e.is_noncombat or e.is_captive or e.story_outcome != "":
			continue
		if e.is_building and e.atk <= 0.0:
			continue
		var danger_r := maxf(220.0, e.atk_range + 24.0)
		if np.distance_squared_to(e.position) <= danger_r * danger_r:
			return false
	return true


func nearest_resource(p: Vector2, kind := "", w: SagaUnit = null) -> SagaUnit:
	var best: SagaUnit = null
	var bd := INF
	for u in units:
		if is_instance_valid(u) and u.is_resource and u.res_left > 0.0 and (kind == "" or u.res_kind == kind) \
				and not _resource_blocked(u) and _resource_safe_for_auto(u, w):
			var d: float = p.distance_to(u.position)
			if d < bd:
				bd = d
				best = u
	return best


## 最近的「空闲」金矿（矿口没有别的农民在采），用于独占模式下自动分流。无空闲则返回 null（原地等）。
func nearest_free_gold(p: Vector2, exclude: SagaUnit, w: SagaUnit) -> SagaUnit:
	var best: SagaUnit = null
	var bd := INF
	for u in units:
		if not is_instance_valid(u) or not u.is_resource or u.res_kind != "gold" or u.res_left <= 0.0 \
				or _resource_blocked(u) or not _resource_safe_for_auto(u, w):
			continue
		if u == exclude or u.gold_busy(w):
			continue
		var d: float = p.distance_to(u.position)
		if d < bd:
			bd = d
			best = u
	return best


## 硬占位（星际/红警式）：实心格（建筑占地/实心地形）永不站人。判定直接问寻路网格——
## 与走路吃同一份真源，绝不会「格子明明能走却被弹开」。此前按 radius 猜占地会比真实封闭区
## 大一圈，把合法走廊上的工人反复弹出、与寻路拔河钉死（竞技场喽啰采矿卡住的元凶）。
## 只兜「传送类」落点：出生挤压、钩拽/闪现落点、AI 直点建筑中心。单位侧 10Hz 限流，O(1)。
func eject_from_buildings(u: SagaUnit) -> void:
	var route := u.map if u.map else map
	var c := route.world_to_cell(u.position)
	if route.is_open_cell(c, u.movement_profile):
		if route.clearance and u.movement_profile=="land":
			var safe:=route.clearance.fit(u.position,u.radius)
			if safe!=u.position:u.position=safe
		return
	var legal := route.nearest_open(c, u.movement_profile)
	if legal.x >= 0:
		u.position = route.cell_to_world(legal)


func _resource_blocked(node: SagaUnit) -> bool:
	if node == null or not is_instance_valid(node):
		return true
	var fr := _run_cache_frame()
	if _res_block_frame != fr:
		_res_block_frame = fr
		_res_block_cache.clear()
	var nid := node.entity_id
	if _res_block_cache.has(nid):
		return bool(_res_block_cache[nid])
	var blocked := _resource_blocked_calc(node)
	_res_block_cache[nid] = blocked
	return blocked


func _resource_blocked_calc(node: SagaUnit) -> bool:
	var rc := map.world_to_cell(node.position)
	# 林木自己的单格占地不能反过来把自己判成“不可采”；其它地形/建筑封锁仍照常拒绝。
	if not map.is_open_cell(rc) and not bool(node.get_meta("resource_footprint", false)):
		return true
	for u in units:
		if not (is_instance_valid(u) and u.is_building and not u.is_resource and u.hp > 0.0):
			continue
		var bc: Vector2i = u.get_meta("fcell", map.world_to_cell(u.position))
		var bh: int = int(u.get_meta("fhalf", GameMap.footprint_half_for(u.radius)))
		if rc.x >= bc.x - bh and rc.x <= bc.x + bh and rc.y >= bc.y - bh and rc.y <= bc.y + bh:
			return true
	return false


## 最近的卸货点（指定阵营、带 drop_off 标记的建筑：聚义厅/仓库；默认玩家）
func nearest_dropoff(p: Vector2, faction := SagaUnit.FACTION_LIANG) -> SagaUnit:
	var best: SagaUnit = null
	var bd := INF
	for u in units:
		if is_instance_valid(u) and u.is_building and u.hp > 0.0 and u.faction == faction \
				and not u.is_constructing and u.setup_def.get("drop_off", false):
			var d: float = p.distance_to(u.position)
			if d < bd:
				if outposts and map.roads and not map.roads.accessible(map,map.world_to_cell(p), \
						map.world_to_cell(u.position),int(u.get_meta("fhalf",1))):
					continue
				bd = d
				best = u
	return best


## 资源点采空：移出并释放
func deplete_resource(node: SagaUnit) -> void:
	unregister_building_footprint(node)
	units.erase(node)
	selection.erase(node)
	if is_instance_valid(node):
		_deferred_tree_sway.erase(node.entity_id)
		node.queue_free()


## ---------- 建造 ----------

## 命令卡·建造菜单：从 defs 派生「可建造建筑」（带 buildable 标记的都自动上菜单，
## 顺序按 build_order）——这样内容包加新建筑无需改引擎。时代未到的不显示。
func build_menu() -> Array:
	var keys: Array = []
	for key in _defs:
		if bool(_defs[key].get("buildable", false)):
			keys.append(key)
	keys.sort_custom(func(a: String, b: String) -> bool:
		var oa := int(_defs[a].get("build_order", 99))
		var ob := int(_defs[b].get("build_order", 99))
		return oa < ob if oa != ob else a < b)
	var out: Array = []
	for key in keys:
		var d: Dictionary = _defs.get(key, {})
		if int(d.get("min_age", 1)) > current_age:
			continue   # 时代未到 → 不显示（攻城作坊需替天行道代）
		var cg := int(d.get("cost_gold", 0))
		var cw := int(d.get("cost_wood", 0))
		out.append({"key": key, "label": String(d.get("name", key)),
			"cost_g": cg, "cost_w": cw, "affordable": can_afford(cg, cw)})
	return out


## 命令卡·建造菜单（分类）：cat="build"普通建筑 / "tower"防御塔。未标 build_cat 的默认归"build"。
func build_menu_cat(cat: String) -> Array:
	var out: Array = []
	for spec in build_menu():
		var d: Dictionary = _defs.get(String(spec["key"]), {})
		if String(d.get("build_cat", "build")) == cat:
			out.append(spec)
	return out


## 命令卡·陷阱菜单（喽啰 E）：从 Defs.TRAPS 派生，附当前是否买得起。
func trap_menu() -> Array:
	var out: Array = []
	for key in Defs.TRAPS:
		var d: Dictionary = Defs.TRAPS[key]
		var cg := int(d.get("cost_gold", 0))
		var cw := int(d.get("cost_wood", 0))
		out.append({"key": key, "label": String(d.get("name", key)),
			"cost_g": cg, "cost_w": cw, "affordable": can_afford(cg, cw)})
	return out


## 主基地建筑（带 is_main_base 标记，回退到 key=="hall"）：引擎里"退守基地""默认卸货点"等用。
## 让引擎不写死 水浒 的"聚义厅"键——内容包把自己的主基地标 is_main_base 即可。
func main_base(p_faction := SagaUnit.FACTION_LIANG) -> SagaUnit:
	for u in units:
		if is_instance_valid(u) and u.is_building and u.hp > 0.0 and u.faction == p_faction \
				and (bool(u.setup_def.get("is_main_base", false)) or u.key == "hall"):
			return u
	return null


## 集市贸易菜单：木↔金互换（固定汇率含价差，反经济卡死：矿采空也能换金练兵）
const TRADE_AMT := 100
const TRADE_GET := 70

func trade_menu(_bld: SagaUnit) -> Array:
	return [
		{"kind": "trade", "give": "wood", "label": Localize.text("卖木换金"), "cost_g": 0, "cost_w": TRADE_AMT,
			"affordable": wood >= TRADE_AMT, "sub": Localize.format_text("%d 木 → %d 金", [TRADE_AMT, TRADE_GET])},
		{"kind": "trade", "give": "gold", "label": Localize.text("卖金换木"), "cost_g": TRADE_AMT, "cost_w": 0,
			"affordable": gold >= TRADE_AMT, "sub": Localize.format_text("%d 金 → %d 木", [TRADE_AMT, TRADE_GET])},
	]


func do_trade(give: String) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	if give == "wood":
		if wood < TRADE_AMT:
			Sfx.play("cant"); return
		wood -= TRADE_AMT
		add_resources(TRADE_GET, 0)
	else:
		if gold < TRADE_AMT:
			Sfx.play("cant"); return
		gold -= TRADE_AMT
		add_resources(0, TRADE_GET)
	if outposts:level.tally("bought_gold" if give=="wood" else "bought_wood",TRADE_GET)
	Sfx.play("complete", -4.0, 0.04, 120)


func building_footprint_half(key: String) -> int:
	return GameMap.footprint_half_for(float(_defs.get(key, {}).get("radius", 24)))


## 点击命中容差：镜头拉远后 ISO 世界里的固定像素在屏幕上按 zoom 等比缩小 → 容差按 zoom 反向放大
## （上限 4 倍），保证屏幕手感恒定——拉远后点小兵不再是像素级操作。拉近(zoom≥1)不额外缩小。
func _click_tol(base: float) -> float:
	if camera == null:
		return base
	return base / clampf(camera.zoom.x, 0.25, 1.0)


## 建筑「可点半径」：跟视觉贴图同宽（GameMap.building_visual_px 的一半），否则视觉放大后点不到边缘——
## 选取/驻军/修理全用它，让整个看得见的建筑都能点中。
func _bld_click_r(u: SagaUnit) -> float:
	var vis := GameMap.building_visual_px(GameMap.footprint_half_for(u.radius))
	return maxf(u.radius + _click_tol(16.0), vis * 0.5)


## 该格放置的建筑是否会压到（或紧贴到）别的建筑：用占地 AABB 各向外扩 1 格判定，
## 确保两座建筑之间至少留一格缝、贴图屋檐不相叠（防止把箭塔造进聚义厅那种重叠）。
## 关卡预置与动态建筑都会登记 fcell/占地；这里仍保留 position+radius 兜底，兼容脚本直接 spawn_unit 的临时建筑。
func _building_overlap(cell: Vector2i, half: int) -> bool:
	for u in units:
		if not (is_instance_valid(u) and u.is_building and not u.is_resource and u.hp > 0.0):
			continue
		var bc: Vector2i = u.get_meta("fcell", map.world_to_cell(u.position))
		var bh: int = int(u.get_meta("fhalf", GameMap.footprint_half_for(u.radius)))
		if cell.x - half - 1 <= bc.x + bh and cell.x + half + 1 >= bc.x - bh \
				and cell.y - half - 1 <= bc.y + bh and cell.y + half + 1 >= bc.y - bh:
			return true
	return false


func _resource_overlap(cell: Vector2i, half: int) -> bool:
	for u in units:
		if not (is_instance_valid(u) and u.is_resource and u.res_left > 0.0):
			continue
		var rc := map.world_to_cell(u.position)
		if rc.x >= cell.x - half and rc.x <= cell.x + half and rc.y >= cell.y - half and rc.y <= cell.y + half:
			return true
	return false


func arm_build(key: String) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	if not _defs.get(key, {}).get("buildable", false):
		return
	cancel_armed()
	_build_armed = key
	# 触屏：先把虚影摆到视图中心，玩家再拖动定位、松手落地（见 _unhandled_input 触屏分支）。
	if hud != null and hud.touch_ui:
		_drag_cur = camera.view_center() if is_instance_valid(camera) else cursor_point()
		msg(Localize.text("拖动选址 → 松手建造（点「取消」放弃）"), 2.0)
	Sfx.play("click")
	Input.set_default_cursor_shape(Input.CURSOR_CROSS)


func _cancel_build() -> void:
	_build_armed = ""
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)


## 预览、点击与三维建筑虚影共享同一份校验。p 使用战局指令坐标。
## 不把界外落点夹到地图边缘，避免高处镜头对着水面误扣钱。
func placement_report(p: Vector2 = Vector2.INF) -> Dictionary:
	if _build_armed.is_empty() and _trap_armed.is_empty():return {}
	var preview := not p.is_finite()
	var trap := not _trap_armed.is_empty()
	var key := _trap_armed if trap else _build_armed
	var spec:Dictionary = Defs.TRAPS.get(key,{}) if trap else _defs.get(key,{})
	if spec.is_empty():return {}
	var visible_site := true
	if preview:
		var vp := get_viewport()
		var pixel:Vector2 = overlay.pointer if overlay.pointer.is_finite() else vp.get_mouse_position()
		var field := vp.get_visible_rect()
		field.size.y -= RTSCamera.PANEL_H
		visible_site = phase==Phase.FIGHT and not get_tree().paused and field.has_point(pixel) \
			and (_touch_mode or vp.gui_get_hovered_control()==null)
		p = _drag_cur if _touch_mode else pointer_point(pixel)
		if visible_site and not _touch_mode:
			visible_site = valid_order_ground(pixel, to_logic(p))
	var logic := to_logic(p)
	var cell := Vector2i(floori(logic.x/GameMap.CELL),floori(logic.y/GameMap.CELL))
	var half := 0 if trap else building_footprint_half(key)
	var gold_due := int(spec.get("cost_gold",0))
	var wood_due := int(spec.get("cost_wood",0))
	var builders := selection.filter(func(u)->bool:
		return is_instance_valid(u) and u.is_worker and u.hp>0.0 and not u.garrisoned and u.faction==SagaUnit.FACTION_LIANG)
	var reason := ""
	var within := cell.x>=0 and cell.x<map.w and cell.y>=0 and cell.y<map.h
	if not within:
		reason = Localize.text("超出地图")
	elif builders.is_empty():
		reason = Localize.text("请先选中喽啰")
	elif not map.area_buildable(cell,half):
		reason = Localize.text("地形不平或已被占用")
	elif not trap and not building_terrain_valid(key,cell):
		reason = Localize.text("船坞须建在岸上，外侧留出开阔水面")
	elif not trap and _building_overlap(cell,half):
		reason = Localize.text("与相邻建筑至少留一格")
	elif not trap and _resource_overlap(cell,half):
		reason = Localize.text("不能把建筑压在资源点上")
	elif not can_afford(gold_due,wood_due):
		if is_instance_valid(hud):reason = hud.defense_shortage("trap" if trap else "build",key,gold_due,wood_due)
		if reason.is_empty():reason = Localize.format_text("资源不足：需 金%d 木%d",[gold_due,wood_due])
	if reason.is_empty() and not trap and outposts:
		builders=outposts.workers(map,builders,cell)
		if builders.is_empty():reason=Localize.text("喽啰无法到达，请选可通行的地点")
	return {"key":key,"trap":trap,"cell":cell,"pos":map.cell_to_world(cell),"size":Vector2i.ONE*(half*2+1),
		"half":half,"valid":reason.is_empty(),"reason":reason,"visible":visible_site and within,
		"builders":builders,"gold":gold_due,"wood":wood_due,"spec":spec}

func _valid_placement(plan:Dictionary)->bool:
	if plan.is_empty():return false
	if not plan.valid:
		msg(plan.reason,1.5)
		Sfx.play("cant")
		return false
	return true

func _try_place_building(p: Vector2) -> void:
	if not _gameplay_rng_issue.is_empty() or _build_armed.is_empty(): return
	var plan := placement_report(p)
	if not _valid_placement(plan):return
	var key:String = plan.key
	var cell:Vector2i = plan.cell
	var half:int = plan.half
	var cg:int = plan.gold
	var cw:int = plan.wood
	var player_builders:Array = plan.builders
	_stamp_manual(player_builders)
	spend(cg, cw)
	Sfx.play("build")
	if not _start_construction(key, cell, half, player_builders):
		refund(cg, cw)
		return
	if not Input.is_key_pressed(KEY_SHIFT):   # 按住 Shift 连续放置
		_cancel_build()


func _start_construction(key: String, cell: Vector2i, half: int, assigned: Array = []) -> bool:
	if not _gameplay_rng_issue.is_empty(): return false
	var site := spawn_unit(key, SagaUnit.FACTION_LIANG, map.cell_to_world(cell))
	if site == null: return false
	site.is_constructing = true
	site._pending_build = true   # 先「虚影」：不挡路、不可被攻击；工人走到起第一锤才转实体、封路（见 advance_build）
	site.build_progress = 0.0
	site.hp = site.max_hp * 0.1
	site.set_meta("fcell", cell)
	site.set_meta("fhalf", half)
	var builders := assigned if not assigned.is_empty() else selection.filter(func(u) -> bool:
		return is_instance_valid(u) and u.is_worker and u.hp > 0.0)
	_order_builders_to_site(builders, site, Input.is_key_pressed(KEY_SHIFT))
	msg(Localize.format_text("开始建造 %s", String(_defs[key].get("name", key))), 1.5)
	return true


## Shift 连放语义：首座「立刻开工」（非排队，打断采集——采集是无限循环任务，排在它后面的建造令
## 永远轮不到，工地全成幽灵虚影；此时再手动催某座会先建那座、完了才轮旧单——正是用户反馈的
## 「顺序与 Shift 顺序不符 + 卡住」）。工人已在建造/队列里已有建造令时才排队跟进，保持逐座顺序。
func _order_builders_to_site(builders: Array, site: SagaUnit, shift: bool) -> void:
	for wkr in builders:
		var busy_building: bool = wkr._state == SagaUnit.ST_BUILD
		if not busy_building:
			for o in wkr._queue:
				if String(o.get("kind", "")) == "build":
					busy_building = true
					break
		wkr.order_build(site, shift and busy_building)


## AI 真实建造：在 cell 起一座 faction 阵营的工地（10% 血、占地封路），派 builder 工人去建。
## 与玩家 _start_construction 同机制（工人 advance_build → 完工 on_building_complete），只是阵营/工人由调用方指定。
func ai_start_construction(key: String, cell: Vector2i, faction: int, builder: SagaUnit) -> SagaUnit:
	var half := building_footprint_half(key)
	var site := spawn_unit(key, faction, map.cell_to_world(cell))
	if site == null: return null
	site.is_constructing = true
	site._pending_build = true   # 同玩家：先虚影、工人到场起建才封路（见 advance_build）
	site.build_progress = 0.0
	site.hp = site.max_hp * 0.1
	site.set_meta("fcell", cell)
	site.set_meta("fhalf", half)
	if is_instance_valid(builder):
		builder.order_build(site)
	return site


# ---------- 喽啰命令卡·分类页（建筑 / 塔 / 陷阱 / 维修） ----------

## 进入某分类子页（建筑/塔/陷阱）：先撤一切待指向态，刷新命令卡。
func _open_worker_cat(cat: String) -> void:
	cancel_armed()
	_worker_cat = cat
	Sfx.play("click")
	if hud != null:
		hud.refresh_command()


## 退回命令卡根页（返回键 / 右键 / Esc）。
func _worker_back() -> void:
	if _worker_cat == "":
		return
	_worker_cat = ""
	if hud != null:
		hud.refresh_command()


## 喽啰 QWER：按当前分类页分派——根页开分类/维修；建筑/塔页放建筑；陷阱页布陷阱。
func _worker_hotkey(slot: int) -> void:
	match _worker_cat:
		"build", "tower":
			var menu := build_menu_cat(_worker_cat)
			if slot < menu.size():
				arm_build(String(menu[slot]["key"]))
			else:
				_worker_back()   # 返回键位
		"trap":
			var tm := trap_menu()
			if slot < tm.size():
				arm_trap(String(tm[slot]["key"]))
			else:
				_worker_back()
		_:
			match slot:
				0: _open_worker_cat("build")
				1: _open_worker_cat("tower")
				2: _open_worker_cat("trap")
				3: arm_repair()


# ---------- 陷阱（一次性地面机关） ----------

## 武装布置陷阱（喽啰 E 子菜单）：随后点地放置。触屏先把虚影摆到视图中心，拖动定位、松手落地。
func arm_trap(key: String) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	if not Defs.TRAPS.has(key):
		return
	cancel_armed()
	_trap_armed = key
	if hud != null and hud.touch_ui:
		_drag_cur = camera.view_center() if is_instance_valid(camera) else cursor_point()
		msg(Localize.text("拖动选址 → 松手布置（点「取消」放弃）"), 2.0)
	Sfx.play("click")
	Input.set_default_cursor_shape(Input.CURSOR_CROSS)


func _cancel_trap() -> void:
	_trap_armed = ""
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)


## 落点放置陷阱：校验地面可放 + 花费 → 登记一枚陷阱（短暂布防后生效）。
func _try_place_trap(p: Vector2) -> void:
	if not _gameplay_rng_issue.is_empty() or _trap_armed.is_empty():return
	var plan := placement_report(p)
	if not _valid_placement(plan):return
	var key:String = plan.key
	var cell:Vector2i = plan.cell
	var cg:int = plan.gold
	var cw:int = plan.wood
	var player_trappers:Array = plan.builders
	_stamp_manual(player_trappers)
	spend(cg, cw)
	Sfx.play("build")
	_place_trap(key, map.cell_to_world(cell), SagaUnit.FACTION_LIANG)
	if not Input.is_key_pressed(KEY_SHIFT):
		_cancel_trap()


## 登记一枚陷阱（玩家或全托管 AI 共用）：lp=逻辑落点，owner=布置方阵营（伤其敌）。
func _place_trap(key: String, lp: Vector2, owner: int) -> void:
	var d: Dictionary = Defs.TRAPS.get(key, {})
	if d.is_empty():
		return
	var fx := TrapMarkerFx.new()
	fx.position = lp
	fx.key = key
	fx.col = d.get("color", Color("ffaa44"))
	fx.rad = float(d.get("trigger_r", 65.0)) * 0.4
	fx_root.add_child(fx)
	if owner==SagaUnit.FACTION_LIANG and level.has_method("defense_report"):
		level.tally("placed")
	_traps.append({
		"key": key, "pos": lp, "trigger_r": float(d.get("trigger_r", 65.0)),
		"arm_t": float(d.get("arm_t", 1.0)), "effect": d.get("effect", {}),
		"owner": owner, "fx": fx})


## 陷阱逐帧：布防计时 → 警戒圈内出现敌人即触发一次后销毁。
func _trap_pass(delta: float) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	if _traps.is_empty():
		return
	var triggered: Array = []
	for tr in _traps:
		if float(tr["arm_t"]) > 0.0:
			tr["arm_t"] = float(tr["arm_t"]) - delta
			if float(tr["arm_t"]) <= 0.0 and is_instance_valid(tr["fx"]):
				tr["fx"].armed = true   # 布防完成
			continue
		var owner: int = int(tr["owner"])
		var pos: Vector2 = tr["pos"]
		var rr: float = float(tr["trigger_r"])
		var victim: SagaUnit = null
		for u in units:
			if not is_instance_valid(u) or u.faction == owner or u.hp <= 0.0 \
					or u.is_resource or u.is_building or u.garrisoned or u.story_outcome != "" or u.is_captive:
				continue
			if pos.distance_to(u.position) <= rr:
				victim = u
				break
		if victim != null:
			_trigger_trap(tr, victim)
			if not _gameplay_rng_issue.is_empty(): return
			triggered.append(tr)
	for tr in triggered:
		if is_instance_valid(tr["fx"]):
			tr["fx"].queue_free()
		_traps.erase(tr)


## 触发一枚陷阱：按 effect.kind 结算（aoe 范围伤 / stun 范围晕 / fire 地面长燃）。
func _trigger_trap(tr: Dictionary, victim: SagaUnit) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	var owner: int = int(tr["owner"])
	var pos: Vector2 = tr["pos"]
	var eff: Dictionary = tr["effect"]
	if owner==SagaUnit.FACTION_LIANG and level.has_method("defense_report"):
		level.tally("triggered")
	defense_event.emit("trap",pos,{"key":tr.key,"target":victim,"effect":eff,"owner":owner})
	# A lethal hit synchronously removes the unit. Resolve one impact against
	# its starting roster in order, including the next neighbour after a kill.
	var kind := String(eff.get("kind", "aoe"))
	var r := float(eff.get("radius", 90.0))
	match kind:
		"fire":
			_spawn_ground_fire(pos, r, float(eff.get("total", 150.0)), float(eff.get("dur", 6.0)), null, victim.faction)
		"stun":
			var sdmg := float(eff.get("dmg", 0.0))
			var sdur := float(eff.get("dur", 2.0))
			for u in units.duplicate():
				if is_instance_valid(u) and u.faction != owner and u.hp > 0.0 and not u.is_resource \
						and not u.is_building and not u.garrisoned and u.story_outcome == "" and pos.distance_to(u.position) <= r:
					u.apply_stun(sdur)
					if sdmg > 0.0:
						u.take_damage(sdmg, null)
						if not _gameplay_rng_issue.is_empty(): return
			spawn_impact(pos, true)
			shake(4.0, pos)
		_:   # aoe
			var dmg := float(eff.get("dmg", 120.0))
			for u in units.duplicate():
				if is_instance_valid(u) and u.faction != owner and u.hp > 0.0 and not u.is_resource \
						and not u.is_building and not u.garrisoned and u.story_outcome == "" and pos.distance_to(u.position) <= r:
					u.take_damage(dmg, null)
					if not _gameplay_rng_issue.is_empty(): return
			spawn_impact(pos, true)
			shake(5.0, pos)
	Sfx.play("sk_smite")


func on_building_complete(b: SagaUnit) -> void:
	_refresh_building(b)
	if b.faction==SagaUnit.FACTION_LIANG and level.has_method("defense_report"):
		level.tally("built")
		defense_event.emit("built",b.position,{"building":b})
	var pp := int(b.setup_def.get("provides_pop", 0))
	if pp > 0 and b.faction == SagaUnit.FACTION_LIANG:   # 人口上限只随玩家建筑增长；AI 人口由其关卡自行记账
		pop_cap += pp
	if b.faction == SagaUnit.FACTION_LIANG:
		msg(Localize.format_text("%s 建造完成！", b.display_name), 2.0)
		Sfx.play("complete", 0.0, 0.04, 200)


## ---------- 生产（建筑训练队列）----------

func _trainable_keys(bld: SagaUnit) -> Array:
	if bld == null or not is_instance_valid(bld):
		return []
	var keys: Array = bld.setup_def.get("produces", []).duplicate()
	return keys


## 命令卡·生产菜单：该建筑可训练的单位
func train_menu(bld: SagaUnit) -> Array:
	var workers: Array = []
	var heroes: Array = []
	for key in _trainable_keys(bld):
		var d: Dictionary = _defs.get(key, {})
		var cg := int(d.get("cost_gold", 0))
		var cw := int(d.get("cost_wood", 0))
		if bool(d.get("hero_trainable", false)):
			# 已在阵中(现役/在产)不显示；战死(hero_progress)显示「复活」
			if count_alive(SagaUnit.FACTION_LIANG, key) > 0 or _eco_in_queue(key):
				continue
			var lbl := String(d.get("name", key))
			var is_revive := false
			if hero_progress.has(key):
				is_revive = true
				lbl = Localize.format_text("复活·%s Lv%d", [lbl, int(hero_progress[key].get("level", 1))])
			heroes.append({"kind": "train", "key": key, "label": lbl,
				"cost_g": cg, "cost_w": cw, "affordable": train_block_reason(bld, key).is_empty(), "bld": bld, "revive": is_revive,
				"min_age": int(d.get("min_age", 1)), "blocked": train_block_reason(bld, key),
				"_star": int((Bios.STAR.get(key, [999]) as Array)[0])})
		else:
			workers.append({"kind": "train", "key": key, "label": String(d.get("name", key)),
				"cost_g": cg, "cost_w": cw, "affordable": train_block_reason(bld, key).is_empty(), "bld": bld, "revive": false,
				"min_age": int(d.get("min_age", 1)), "blocked": train_block_reason(bld, key)})
	heroes.sort_custom(func(a, b): return int(a["_star"]) < int(b["_star"]))   # 天罡在前、地煞在后
	var out: Array = workers.duplicate()
	var PAGE := 6
	if heroes.size() <= PAGE + 1:
		out.append_array(heroes)
		return out
	var pages := int(ceil(float(heroes.size()) / float(PAGE)))
	_hall_page = clampi(_hall_page, 0, pages - 1)
	var start := _hall_page * PAGE
	out.append_array(heroes.slice(start, mini(start + PAGE, heroes.size())))
	out.append({"kind": "train_page", "dir": -1, "label": Localize.text("◀上页"),
		"cost_g": 0, "cost_w": 0, "affordable": true, "bld": bld})
	out.append({"kind": "train_page", "dir": 1, "label": Localize.format_text("%d/%d页▶", [_hall_page + 1, pages]),
		"cost_g": 0, "cost_w": 0, "affordable": true, "bld": bld})
	return out


## 聚义厅「点将」翻页（108 将太多 → 分页浏览；越界由 train_menu 钳制）。
func hall_page_turn(dir: int) -> void:
	_hall_page += dir
	Sfx.play("click")
	if hud != null:
		hud.refresh_command()


## 队列中尚未生成的单位人口之和
func _queued_pop() -> int:
	var n := 0
	for u in units:
		if is_instance_valid(u) and u.is_building and u.faction == SagaUnit.FACTION_LIANG:
			for k in u._train_queue:
				n += int(_defs.get(k, {}).get("pop", 1))
	return n


func population_summary() -> Dictionary:
	return {"active": used_pop(), "queued": _queued_pop(), "cap": pop_cap}


## SagaHUD 与下单使用相同的条件，不能只按库存点亮按钮。
func train_block_reason(bld: SagaUnit, key: String) -> String:
	var reason := _train_block_reason(bld, key)
	if not reason.is_empty():
		for candidate in _selected_producers_for(bld, key):
			if _train_block_reason(candidate, key).is_empty():
				return ""
	match reason:
		"": return ""
		"age": return Localize.format_text("需要时代 %d", int(_defs.get(key, {}).get("min_age", 1)))
		"population": return Localize.text("人口已预占，需建民居")
		"resources": return Localize.text("资源不足")
		"constructing": return Localize.text("建筑尚未完成")
		"researching": return Localize.text("正在研究科技")
		"queue_full": return Localize.text("生产队列已满")
		"hero_exists": return Localize.text("该英雄已在场或训练中")
		"hero_cap": return Localize.text("已达英雄数量上限")
		_: return Localize.text("该建筑不能训练此单位")


## 训练/研究共用建筑的唯一训练校验入口。返回空串=可下单；非空为稳定原因码。
## 玩家与托管都走这一套，避免自动预检和实际下单条件漂移。
func _train_block_reason(bld: SagaUnit, key: String) -> String:
	if bld == null or not is_instance_valid(bld):
		return "invalid"
	if bld.faction != SagaUnit.FACTION_LIANG:
		return String(level.faction_train_block_reason(self, bld, key)) if level != null and level.has_method("faction_train_block_reason") else "unsupported"
	if bld.is_constructing:
		return "constructing"
	if bld._research_key != "":
		return "researching"
	var d: Dictionary = _defs.get(key, {})
	if d.is_empty() or key not in _trainable_keys(bld):
		return "unsupported"
	if int(d.get("min_age", 1)) > current_age:
		return "age"
	if bool(d.get("hero_trainable", false)):   # 英雄每种限一员
		var have := count_alive(SagaUnit.FACTION_LIANG, key)
		for u in units:
			if is_instance_valid(u) and u.is_building and u.faction == SagaUnit.FACTION_LIANG:
				have += u._train_queue.count(key)
		if have >= 1:
			return "hero_exists"
		# 驻守战·英雄总数上限（关卡可配，0=不限）：现役英雄 + 在产英雄 ≤ hero_cap
		var hcap := int(level.hero_cap()) if (level != null and level.has_method("hero_cap")) else 0
		if hcap > 0:
			var htotal := liang_heroes().size()
			for u in units:
				if is_instance_valid(u) and u.is_building and u.faction == SagaUnit.FACTION_LIANG:
					for qk in u._train_queue:
						if bool(_defs.get(qk, {}).get("hero_trainable", false)):
							htotal += 1
			if htotal >= hcap:
				return "hero_cap"
	if used_pop() + _queued_pop() + int(d.get("pop", 1)) > pop_cap:
		return "population"
	if not can_afford(int(d.get("cost_gold", 0)), int(d.get("cost_wood", 0))):
		return "resources"
	if bld._train_queue.size() >= 8:
		return "queue_full"
	return ""


func _show_train_block(reason: String, key: String) -> void:
	var d: Dictionary = _defs.get(key, {})
	if outposts and is_instance_valid(hud) and reason in ["resources", "population"]:
		var missing := hud.defense_shortage("train", key, int(d.get("cost_gold", 0)), int(d.get("cost_wood", 0)))
		if not missing.is_empty():
			msg(missing, 1.6)
			Sfx.play("cant")
			return
	match reason:
		"researching": msg(Localize.text("该建筑正在研究科技，暂时不能训练"), 1.4)
		"hero_exists": msg(Localize.format_text("%s 已在阵中", String(d.get("name", key))), 1.5)
		"hero_cap":
			var hcap := int(level.hero_cap()) if (level != null and level.has_method("hero_cap")) else 0
			msg(Localize.format_text("英雄名额已满（本局上限 %d 员）", hcap), 1.8)
		"population": msg(Localize.text("人口已满（造民居可加人口）"), 1.5)
		"resources": msg(Localize.format_text("资源不足：需 金%d 木%d", [int(d.get("cost_gold", 0)), int(d.get("cost_wood", 0))]), 1.5)
		"queue_full": msg(Localize.text("生产队列已满"), 1.2)
		"age": msg(Localize.text("当前时代尚不能训练该单位"), 1.4)
		"unsupported": msg(Localize.text("该建筑不能训练此单位"), 1.4)
		_: return
	Sfx.play("cant")


## feedback=false 供全托管使用：预期的等待不弹玩家提示、不播放失败/点击音效。
func queue_train(bld: SagaUnit, key: String, feedback := true) -> bool:
	if not _gameplay_rng_issue.is_empty(): return false
	var reason := _train_block_reason(bld, key)
	if reason != "":
		if feedback:
			_show_train_block(reason, key)
		return false
	var d: Dictionary = _defs.get(key, {})
	var cg := int(d.get("cost_gold", 0))
	var cw := int(d.get("cost_wood", 0))
	if not faction_spend(bld.faction, cg, cw):
		return false
	if feedback:
		Sfx.play("click")
	bld._train_queue.append(key)
	if outposts and feedback:bld._player_train_until=bld._train_queue.size()
	if bld._train_queue.size() == 1:
		bld._train_t = train_time_for(key)
	return true


func train_time_for(key: String) -> float:
	return float(_defs.get(key, {}).get("train_time", 12.0))


## 普通下单交给预计最快完工的建筑。桌面 Shift 批量时，每座可生产建筑排一名。
func queue_train_multi(bld: SagaUnit, key: String, batch_requested := false) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	var group := _selected_producers_for(bld, key)
	var available := group.filter(func(candidate: SagaUnit) -> bool: return _train_block_reason(candidate, key).is_empty())
	if available.is_empty():
		queue_train(bld, key)
		return
	available.sort_custom(_producer_finishes_first)
	if not batch_requested or group.size() <= 1 or not _can_batch_train(key):
		queue_train(available[0], key)
		return
	var count := 0
	for candidate: SagaUnit in available:
		# Each order rechecks shared population and resources after earlier orders.
		if not queue_train(candidate, key, false):
			break
		if outposts:candidate._player_train_until=candidate._train_queue.size()
		count += 1
	if count == 0:
		return
	var name := Localize.text(String(_defs[key].get("name", key)))
	msg(Localize.format_text("%s · 已安排 %d/%d 座生产", [name, count, group.size()]), 2.0)
	if count >= 2 and hud != null and hud.has_method("notify_contextual_hint_completed"):
		hud.notify_contextual_hint_completed("multi_barracks")
	Sfx.play("click")


func _producer_finishes_first(a: SagaUnit, b: SagaUnit) -> bool:
	if a.production_blocked != b.production_blocked:
		return not a.production_blocked
	var wait_a := _queued_training_seconds(a)
	var wait_b := _queued_training_seconds(b)
	return wait_a < wait_b or (wait_a == wait_b and a.entity_id < b.entity_id)


func _queued_training_seconds(bld: SagaUnit) -> float:
	if bld._train_queue.is_empty():
		return 0.0
	var seconds := bld._train_t
	for index in range(1, bld._train_queue.size()):
		seconds += train_time_for(bld._train_queue[index])
	return seconds


func _can_batch_train(key: String) -> bool:
	return DesktopHost.supported and not _touch_mode and not bool(_defs.get(key, {}).get("hero_trainable", false))


func _selected_producers_for(bld: SagaUnit, key := "") -> Array[SagaUnit]:
	var out: Array[SagaUnit] = []
	if not is_instance_valid(bld):
		return out
	for u: SagaUnit in selection:
		if not (is_instance_valid(u) and u.is_building and u.hp > 0.0 and not u.is_constructing \
				and u.faction == bld.faction and u.key == bld.key):
			continue
		if key.is_empty() or key in _trainable_keys(u):
			out.append(u)
	return out


## 取消生产队列里第 index 个（经典RTS式：点队列图标即撤单），全额退还资源；撤的是队首则重置计时。
func cancel_train(bld: SagaUnit, index: int) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	if bld == null or not is_instance_valid(bld) or index < 0 or index >= bld._train_queue.size():
		return
	var key: String = bld._train_queue[index]
	var d: Dictionary = _defs.get(key, {})
	add_resources(int(d.get("cost_gold", 0)), int(d.get("cost_wood", 0)), bld.faction)   # 退还原阵营花费
	bld._train_queue.remove_at(index)
	if index<bld._player_train_until:bld._player_train_until-=1
	if index==0:
		bld.production_blocked=false
		bld._production_retry=0.0
		bld._train_t=0.0
	if index == 0 and not bld._train_queue.is_empty():   # 撤的是正在训练的 → 计时重置到新队首
		bld._train_t = train_time_for(bld._train_queue[0])
	Sfx.play("order")
	msg(Localize.format_text("已取消生产 %s（资源已退还）", String(d.get("name", key))), 1.2)
	if hud != null:
		hud.refresh_command()


## 命令卡·科技菜单：该建筑可研究、且尚未完成/进行中的科技
func research_menu(bld: SagaUnit) -> Array:
	var out: Array = []
	for key in bld.setup_def.get("researches", []):
		if _tech_done.has(key) or _tech_in_progress(key):
			continue
		if int(Defs.TECHS.get(key, {}).get("min_age", 1)) > current_age:
			continue   # 升「替天行道」需先到聚义代
		var d: Dictionary = Defs.TECHS.get(key, {})
		var cg := int(d.get("cost_gold", 0))
		var cw := int(d.get("cost_wood", 0))
		var summary:=String(d.get("desc",""))
		if outposts and key=="tech_age2":summary="全军生命 +10%（含英雄）。驻守战开局已可训练马军。"
		if outposts and key=="tech_age3":summary="全军攻击 +10%（含英雄）。驻守战开局已可训练攻城器械。"
		out.append({"kind": "research", "key": key, "label": String(d.get("name", key)),
			"cost_g": cg, "cost_w": cw, "affordable": can_afford(cg, cw), "bld": bld,
			"sub": summary})
	return out


## 同一科技是全局状态：任意建筑研究中，都不能在另一座建筑重复扣费研究。
func _tech_in_progress(key: String, faction := SagaUnit.FACTION_LIANG) -> bool:
	for u in units:
		if is_instance_valid(u) and u.is_building and u.hp > 0.0 and u.faction == faction and u._research_key == key:
			return true
	return false


func _research_block_reason(bld: SagaUnit, key: String) -> String:
	if bld == null or not is_instance_valid(bld):
		return "invalid"
	if bld.faction != SagaUnit.FACTION_LIANG:
		return String(level.faction_research_block_reason(self, bld, key)) if level != null and level.has_method("faction_research_block_reason") else "unsupported"
	if bld.is_constructing:
		return "constructing"
	if bld._research_key != "":
		return "researching"
	var d: Dictionary = Defs.TECHS.get(key, {})
	if d.is_empty() or key not in bld.setup_def.get("researches", []):
		return "unsupported"
	if int(d.get("min_age", 1)) > current_age:
		return "age"
	if not bld._train_queue.is_empty():
		return "production"
	if _tech_done.has(key):
		return "done"
	if _tech_in_progress(key):
		return "in_progress"
	if not can_afford(int(d.get("cost_gold", 0)), int(d.get("cost_wood", 0))):
		return "resources"
	return ""


func _show_research_block(reason: String, key: String) -> void:
	var d: Dictionary = Defs.TECHS.get(key, {})
	if outposts and is_instance_valid(hud) and reason in ["resources", "population"]:
		var missing := hud.defense_shortage("research", key, int(d.get("cost_gold", 0)), int(d.get("cost_wood", 0)))
		if not missing.is_empty():
			msg(missing, 1.6)
			Sfx.play("cant")
			return
	match reason:
		"production": msg(Localize.text("请先完成或取消生产队列，再开始研究"), 1.5)
		"researching": msg(Localize.text("该建筑已有科技正在研究"), 1.4)
		"in_progress": msg(Localize.text("该科技已在另一座建筑研究中"), 1.4)
		"resources": msg(Localize.format_text("资源不足：需 金%d 木%d", [int(d.get("cost_gold", 0)), int(d.get("cost_wood", 0))]), 1.5)
		"age": msg(Localize.text("当前时代尚不能研究该科技"), 1.4)
		"unsupported": msg(Localize.text("该建筑不能研究此科技"), 1.4)
		_: return
	Sfx.play("cant")


func queue_research(bld: SagaUnit, key: String, feedback := true) -> bool:
	if not _gameplay_rng_issue.is_empty(): return false
	var reason := _research_block_reason(bld, key)
	if reason != "":
		if feedback:
			_show_research_block(reason, key)
		return false
	var d: Dictionary = Defs.TECHS.get(key, {})
	var cg := int(d.get("cost_gold", 0))
	var cw := int(d.get("cost_wood", 0))
	if not faction_spend(bld.faction, cg, cw):
		return false
	if feedback:
		Sfx.play("click")
	bld._research_key = key
	bld._research_t = float(d.get("time", 25.0))
	if hud != null:
		hud.refresh_command()
	return true


func on_research_done(bld: SagaUnit, key: String) -> void:
	if is_instance_valid(bld) and bld.faction != SagaUnit.FACTION_LIANG:
		if level != null and level.has_method("on_faction_research_done"):
			level.on_faction_research_done(self, bld, key)
		return
	if _tech_done.has(key):
		return
	_tech_done[key] = true
	if level.has_method("defense_report"):
		defense_event.emit("study",bld.position,{"building":bld,"key":key})
	var eff: Dictionary = Defs.TECHS.get(key, {}).get("effect", {})
	if eff.has("advance_age"):   # 时代进阶：解锁后期单位/建筑/科技
		current_age = maxi(current_age, int(eff["advance_age"]))
		if hud != null and not outposts:
			hud.show_message(Localize.format_text("【时代】晋升至「%s」！", ["", Localize.text("草莽"), Localize.text("聚义"), Localize.text("替天行道")][clampi(current_age, 1, 3)]), 3.0)
	tech_atk *= float(eff.get("atk_mult", 1.0))
	tech_gather *= float(eff.get("gather_mult", 1.0))
	var hp_m := float(eff.get("hp_mult", 1.0))
	if eff.has("advance_age"):   # 仅聚义厅·时代科技加成英雄：英雄攻/血各按该科技倍率(+10% 左右)
		hero_tech_atk *= float(eff.get("atk_mult", 1.0))
		hero_tech_hp *= hp_m
	if hp_m != 1.0:
		tech_hp *= hp_m
		for u in units:   # 现役梁山兵立即受益
			if not (is_instance_valid(u) and u.faction == SagaUnit.FACTION_LIANG and not u.is_building and u.hp > 0.0):
				continue
			if u.is_hero:
				u._recompute_hero_stats()   # 英雄把 tech_hp 折进重算→持久（否则下次重算被清）
			else:
				var frac: float = u.hp / u.max_hp
				u.max_hp *= hp_m
				u.hp = u.max_hp * frac
	msg(Localize.format_text("【科技】%s 研究完成！", String(Defs.TECHS.get(key, {}).get("name", key))), 2.5)
	Sfx.play("complete", 0.0, 0.04, 200)
	if hud != null:
		hud.refresh_command()


func building_terrain_valid(key: String, cell: Vector2i) -> bool:
	var half := building_footprint_half(key)
	if not map.area_buildable(cell,half): return false
	return not bool(_defs.get(key,{}).get("requires_shore",false)) \
		or preload("res://chronicle/core/naval_production.gd").berth(map,cell,half)!=Vector2i(-1,-1)


func building_visual_texture(key: String) -> Texture2D:
	var art_key := String(_defs.get(key,{}).get("building_art_key",key))
	var texture := Art.building_texture(art_key)
	return texture if texture!=null else Art.terrain_texture(art_key)


func configure_production_berth(bld: SagaUnit) -> void:
	if bool(bld.setup_def.get("requires_shore",false)):
		bld.set_meta("production_berth",preload("res://chronicle/core/naval_production.gd").berth(map,map.world_to_cell(bld.position),building_footprint_half(bld.key)))


func production_exit_cell(bld: SagaUnit, key: String) -> Vector2i:
	if String(_defs.get(key,{}).get("movement_profile","land"))=="water":
		return preload("res://chronicle/core/naval_production.gd").exit_cell(self,bld,_defs[key])
	var half:=int(bld.get_meta("fhalf",building_footprint_half(bld.key)))
	return preload("res://chronicle/core/production_exit.gd").land(self,bld,key,half)


func on_unit_trained(bld: SagaUnit, key: String) -> bool:
	var cell := production_exit_cell(bld,key)
	if cell==Vector2i(-1,-1): return false
	var u := spawn_unit(key, bld.faction, map.cell_to_world(cell))
	if u==null: return false
	level.on_unit_trained(self,u,bld)
	if bld.faction != SagaUnit.FACTION_LIANG:
		if level.has_method("on_faction_unit_trained"):
			level.on_faction_unit_trained(self, bld, u)
		return true
	# 战死英雄重练 → 恢复原等级/技能（不从 1 级重来）
	if u.is_hero and u._hero_leveled and hero_progress.has(key):
		var pr: Dictionary = hero_progress[key]
		u.restore_progress(int(pr["level"]), float(pr["xp"]), int(pr["sp"]), pr["ranks"])
		hero_progress.erase(key)
		msg(Localize.format_text("%s 重整旗鼓归来——仍是 %d 级好汉！", [u.display_name, u.hero_level]), 3.5)
	if outposts and bld.has_rally and bld.get_meta("manual_rally",false):
		_stamp_manual([u])
	if u.is_worker:
		# 工人优先复用 typed 集结点：去采指定资源；采空则就近补同类；都没有就近采任意资源
		var node: SagaUnit = null
		if bld.rally_node != null and is_instance_valid(bld.rally_node) and bld.rally_node.res_left > 0.0:
			node = bld.rally_node
		elif bld.rally_kind != "":
			node = nearest_resource(bld.rally, bld.rally_kind, u if touch_orders or DesktopHost.supported else null)
		elif bld.has_rally and not touch_orders and not DesktopHost.supported:
			var rn := nearest_resource(bld.rally, "")
			if rn != null and rn.position.distance_to(bld.rally) < 70.0:
				node = rn
		if node != null:
			u.order_gather(node)
			return true
		if bld.has_rally:
			u.order_move(bld.rally)
			return true
		# 无集结点：自动去采当前较缺的那种资源（经典RTS式新村民不闲置）
		var want := "gold" if gold <= wood else "wood"
		var auto := nearest_resource(u.position, want, u if outposts else null)
		if auto == null:
			auto = nearest_resource(u.position, "", u if outposts else null)
		if auto != null:
			u.order_gather(auto)
	elif bld.has_rally:
		u.order_move(bld.rally)
	elif ai_friendly and int(Settings.auto_micro_level) >= 3 and not u.is_hero:
		u.order_amove(_eco_frontline())   # 全托管：新练的兵自动 A 移到防御前线（边走边打）
	return true


## ---------- 主循环 ----------

func _on_intro_done() -> void:
	if _run_capture_input_closed(): return
	if not _gameplay_rng_issue.is_empty(): return
	phase = Phase.DEPLOY
	var hint: String = level.deploy_hint()
	var immediate: bool = level.auto_start_after_intro()
	if not hint.is_empty():
		# 这五关会在同一帧派发即时军令。长篇布阵说明留在军报，不压住开场。
		if immediate and level.id() in ["level2", "level3", "level4", "level5", "level8"]:
			hud.record_message(hint)
		else:
			hud.show_message(hint, 6.0)
	if immediate:
		hud.hide_deploy()
		_on_start_battle()
		if mission == null and phase == Phase.FIGHT and _gameplay_rng_issue.is_empty():
			hud.set_top(level.top_status(self))
		if not _gameplay_rng_issue.is_empty(): return
	else:
		hud.show_deploy()
		hud.set_top(Localize.text("准备阶段 — 查看战场，点击「开战」开始（开战前不能操作单位）"))


func _on_start_battle() -> void:
	if _run_capture_input_closed(): return
	if not _gameplay_rng_issue.is_empty(): return
	if phase != Phase.DEPLOY:
		return
	hud.hide_deploy()
	phase = Phase.FIGHT
	if mission != null:
		mission.configure_campaign(level.campaign_core_goal(), level.campaign_story_goals(), level.story_contract_version())
	level.on_start(self)
	if not _gameplay_rng_issue.is_empty(): return
func _on_unit_died(u: SagaUnit) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	if field_talents:field_talents.fallen(u)
	if _ability_caster == u: _disarm_ability()
	if _item_caster == u: _disarm_item()
	_cancel_walk_cast_intents(u)
	cancel_pending_cast(u)
	_resolve_lin_duel_death(u)   # 必须在 units.erase 前判定；助攻/队友补刀同样由目标死亡事件结算。
	var item_killer: SagaUnit = u._killer
	if item_killer != null and is_instance_valid(item_killer) and item_killer.faction != u.faction \
			and item_killer.inventory != null:
		trigger_item_event(item_killer, "on_kill", {"target": u, "source_id": u._killer_source_id})
		if not _gameplay_rng_issue.is_empty(): return
	if String(u._killer_source_id).begins_with("item:"):
		record_item_kill(item_killer, String(u._killer_source_id).trim_prefix("item:"))
	if u.is_hero and u.faction == SagaUnit.FACTION_LIANG and u.inventory != null:
		hero_item_progress[u.key] = u.inventory.snapshot()
	# 战死英雄存档：可培养英雄阵亡时记下等级/经验/技能点/已学技能，重练后恢复（issue：复活变1级）
	if u.is_hero and u.faction == SagaUnit.FACTION_LIANG and u._hero_leveled:
		hero_progress[u.key] = {
			"level": u.hero_level, "xp": u.hero_xp, "sp": u.skill_points,
			"ranks": u.ability_slots.map(func(s: Dictionary) -> int: return int(s["rank"]))}
	units.erase(u)
	# The combat registry forgets the victim first, while its Node stays alive for
	# the 1.4 second death strip. Retain only its render-side shadow in the shared
	# batch; never put a dead unit back into targeting/pathfinding.
	release_model.emit(u)
	selection.erase(u)
	if _ability_caster == u:   # 施法者阵亡：解除指向态，避免光标/预览悬空
		_disarm_ability()
	if _item_caster == u:
		_disarm_item()
	if u.is_building:
		unregister_building_footprint(u)   # 摧毁后放开占地（地面恢复可通行）
		if not u.is_constructing and u.faction == SagaUnit.FACTION_LIANG:   # 只扣玩家人口上限
			var pp := int(u.setup_def.get("provides_pop", 0))
			if pp > 0:
				pop_cap = maxi(0, pop_cap - pp)
		# 非资源建筑：坍塌演出 + 释放节点——不留黑废墟，尘埃散尽地面如初（星际/红警式）。
		# 场景层建筑由其自身切换破坏状态，不能再拿不存在的通用建筑贴图重复画坍塌。
		if not u.is_resource and not bool(u.get_meta("scene_visual_only", false)):
			var cfx := BuildingCollapseFx.new()
			cfx.position = u.position
			cfx.tex = Art.building_texture(u.key)
			if cfx.tex == null:
				cfx.tex = Art.terrain_texture(u.key)
			cfx.s = GameMap.building_visual_px(GameMap.footprint_half_for(u.radius))
			fx_root.add_child(cfx)
			unit_sound(u, "atk_catapult", -2.0, 0.10, 150)   # 坍塌闷响
			u.queue_free()
		elif not u.is_resource:
			u.queue_free()
	_update_sel_label()
	if u.faction == SagaUnit.FACTION_GUAN and not u.is_building:
		kills += 1
		# 按英雄统计歼敌：把这一杀记到「最后一击」的梁山英雄名下。
		# 用英雄 key 作键（而非 instance_id）→ 英雄阵亡后在聚义厅复活(新实例)仍并入同一条战功，不另起一行。
		var k: SagaUnit = u._killer
		# 延迟伤害可能在倒地表现结束、原节点释放后才致命。只补战报，
		# 不伪造存活的攻击者来领奖、触发物品或把经验交给复活的新实例。
		var hero_key := ""
		if is_instance_valid(k) and k.is_hero and k.faction == SagaUnit.FACTION_LIANG:
			hero_key = k.key
		elif outposts and k == null and _is_active_ability(u._killer_source_id):
			hero_key = _hero_key_for_ability(u._killer_source_id)
		var hero_name := ""
		if hero_key != "":
			hero_name = k.display_name if is_instance_valid(k) else String(_defs.get(hero_key, {}).get("name", hero_key))
			var rec: Dictionary = hero_kills.get(hero_key, {"name": hero_name, "key": hero_key, "n": 0})
			rec["n"] = int(rec["n"]) + 1
			hero_kills[hero_key] = rec
		if track_hero_combat_stats:
			# 召唤单位沿用原有的主人归属，仅计入战斗统计。
			var stat_key := hero_key if hero_key != "" else _hero_stat_attacker_key(k)
			if stat_key != "":
				var stat_name := hero_name if hero_key != "" else String(_defs.get(stat_key, {}).get("name", stat_key))
				var combat_rec := _ensure_hero_combat_stat(stat_key, stat_name)
				combat_rec["kills"] = int(combat_rec["kills"]) + 1
				hero_combat_stats[stat_key] = combat_rec
		if economy:   # 自由模式：击杀经验 + 击杀赏金
			# 赏金：官军阵亡给一小笔金（血量 5%，敌将×2）。守住本身产生收益——
			# 单金矿 6000 采干后金收入不再断崖（塔/陷阱/英雄杀敌一律计入，不看最后一击是谁）。
			var bounty := maxi(1, int(round(u.max_hp * 0.05 * (2.0 if u.is_hero else 1.0))))
			if _song_jiang_alive():
				bounty = maxi(bounty + 1, int(round(bounty * 1.25)))   # 及时雨·仗义疏财：宋江在场赏金 +25%
			add_resources(bounty, 0)
			if outposts:level.tally("bounty",bounty)
			var xp: float = float(u.setup_def.get("xp", 0.0))
			if xp <= 0.0:
				xp = u.max_hp * 0.4 + 20.0
			# 最后一击的英雄无论距离多远都得经验：超视距/远程技能补刀也算
			var xk_id := 0
			if k != null and is_instance_valid(k) and k.is_hero and k.faction == SagaUnit.FACTION_LIANG and k.hp > 0.0:
				k.gain_xp(xp)
				xk_id = k.get_instance_id()
			# 附近其他玩家英雄共享经验（不重复给最后一击者）
			for h in units:
				if is_instance_valid(h) and h.is_hero and h.faction == SagaUnit.FACTION_LIANG and h.hp > 0.0 \
						and h.get_instance_id() != xk_id \
						and h.position.distance_to(u.position) < 300.0:
					h.gain_xp(xp)
	elif economy and u.faction == SagaUnit.FACTION_LIANG and not u.is_building and not u.is_resource:
		# 对称赏金/经验：1v1 里 AI 官军杀梁山单位 → 金入其私池、经验给其英雄（与玩家同公式）。
		# 仅限有私池的对局（1v1）；驻守战官军无经济不受影响。配合敌将 1 级出场+自动加点 → 双方英雄成长对等。
		if faction_res.has(SagaUnit.FACTION_GUAN):
			add_resources(maxi(1, int(round(u.max_hp * 0.05 * (2.0 if u.is_hero else 1.0)))), 0, SagaUnit.FACTION_GUAN)
			var xpg: float = float(u.setup_def.get("xp", 0.0))
			if xpg <= 0.0:
				xpg = u.max_hp * 0.4 + 20.0
			var kg: SagaUnit = u._killer
			var xkg_id := 0
			if kg != null and is_instance_valid(kg) and kg.is_hero and kg.faction == SagaUnit.FACTION_GUAN and kg.hp > 0.0:
				kg.gain_xp(xpg)
				xkg_id = kg.get_instance_id()
			for h in units:
				if is_instance_valid(h) and h.is_hero and h.faction == SagaUnit.FACTION_GUAN and h.hp > 0.0 \
						and h.get_instance_id() != xkg_id \
						and h.position.distance_to(u.position) < 300.0:
					h.gain_xp(xpg)
	if phase == Phase.FIGHT:
		level.on_unit_died(self, u)
		if mission != null and phase == Phase.FIGHT:
			mission.recheck_state()


func _unit_leaves_death_remains(u: SagaUnit) -> bool:
	# Only a real, on-land character death reaches this helper. Story outcomes
	# use story_resolved instead of died; ships, scenery and summons must not
	# leave a human blood/equipment decal.
	return u != null and is_instance_valid(u) and u.story_outcome == "" \
		and not u.is_building and not u.is_resource and not u.is_summon \
		and u.movement_profile == "land" and u.key not in DEATH_REMAINS_NON_CHARACTER_KEYS


func _song_jiang_alive() -> bool:
	for v in units:
		if is_instance_valid(v) and v.key == "song_jiang" and v.faction == SagaUnit.FACTION_LIANG and v.hp > 0.0:
			return true
	return false


## ---------- 性能压测 / profiler（PERF_BENCH=N：造 N/side 混战，逐帧累计各系统微秒）----------
func _pf(label: String, t0: int) -> int:
	var now := Time.get_ticks_usec()
	_prof[label] = int(_prof.get(label, 0)) + (now - t0)
	return now


func _prof_tick(delta: float) -> void:
	_prof_print_acc += delta
	if _prof_print_acc >= 1.0:
		_prof_print_acc = 0.0
		_prof_dump()


func _prof_dump() -> void:
	var f := float(maxi(1, _prof_frames))
	var ne := 0   # 敌(官军)机动数
	var na := 0   # 我方机动数
	for u in units:
		if is_instance_valid(u) and not u.is_building and not u.is_resource and u.hp > 0.0:
			if u.faction == SagaUnit.FACTION_GUAN:
				ne += 1
			elif u.faction == SagaUnit.FACTION_LIANG:
				na += 1
	var keys := _prof.keys()
	keys.sort()
	var parts := PackedStringArray()
	var work := float(_unit_proc_us) / f
	for k in keys:
		work += float(_prof[k]) / f
		parts.append("%s=%.0f" % [k, float(_prof[k]) / f])
	parts.append("units=%.0f" % (float(_unit_proc_us) / f))
	print("[prof] fps=%.1f n=%d(e%d a%d) work=%.0fus/f(%.1fms) | %s" % [
		Engine.get_frames_per_second(), ne + na, ne, na, work, work / 1000.0, " ".join(parts)])
	_prof.clear()
	_prof_frames = 0
	_unit_proc_us = 0


## 防御压测：n 个官军压向基地侧 vs 我方 6 英雄(开技能·自动放招) → 打开 profiler。贴近 60关5x 实战峰值。
func _physics_process(delta: float) -> void:
	if phase==Phase.END:return
	if phase==Phase.FIGHT:
		time_played+=delta
		effect_clock+=delta
	if not _gameplay_rng_issue.is_empty(): return
	if phase == Phase.INTRO:
		return
	if _hold_move and not _hold_move.sample(self, delta / maxf(.1, Engine.time_scale)):
		_hold_move = null
	_ai_tick_frame += 1
	_blocker_query_budget = 8
	for snap in hero_item_progress.values():
		HeroInventory.tick_snapshot(snap, delta)   # 阵亡等待复活时冷却继续按游戏时间流逝
	var _t := Time.get_ticks_usec() if _prof_on else 0
	if _prof_on: _prof_frames += 1
	_grid_build()
	if field_talents:field_talents.step()
	if _prof_on: _t = _pf("grid", _t)
	_hero_boost_refresh()
	_aura_pass()
	if phase == Phase.FIGHT and _ai_tick_frame % 4 == 0:
		_refresh_march_speeds()
	if _prof_on: _t = _pf("aura", _t)
	# 潜行/敌将放招这些「决策」不必每帧跑：限流到 ~7~10Hz，兵海后期省下大把 O(N) 扫描
	_stealth_acc += delta
	if _stealth_acc >= 0.15:
		_stealth_acc = 0.0
		_stealth_pass()
	_ecast_acc += delta
	if _ecast_acc >= 0.1:
		_ecast_acc = 0.0
		_enemy_ability_pass()
		if not _gameplay_rng_issue.is_empty(): return
	if _prof_on: _t = _pf("stealth_ecast", _t)
	_auto_micro_pass()
	if not _gameplay_rng_issue.is_empty(): return
	if _prof_on: _t = _pf("automicro", _t)
	_summon_hunt_pass()
	if ai_friendly and int(Settings.auto_micro_level) >= 3:
		_auto_economy_pass(delta)   # 全托管(仅AI友好模式)：喽啰自动经营（只在 FIGHT 跑）
		if not _gameplay_rng_issue.is_empty(): return
	if _prof_on: _t = _pf("summon_eco", _t)
	_separation_pass(delta)   # 每帧全速跑：分离是软约束，隔帧跑会在密集堆里抖动(画面/手感优先)
	if _prof_on: _t = _pf("separation", _t)
	_decay_lit(delta)
	if fog:
		_fog_pass(delta)
	if _prof_on: _t = _pf("fog", _t)

	if phase != Phase.FIGHT:
		if _prof_on: _prof_tick(delta)
		return

	_ground_dot_pass(delta)
	if not _gameplay_rng_issue.is_empty(): return
	_hua_snipe_dot_pass(delta)
	if not _gameplay_rng_issue.is_empty(): return
	_lin_duel_pass(delta)
	if not _gameplay_rng_issue.is_empty(): return
	_zone_pass(delta)
	if not _gameplay_rng_issue.is_empty(): return
	_trap_pass(delta)
	if not _gameplay_rng_issue.is_empty(): return
	_ice_wall_pass(delta)
	if not _gameplay_rng_issue.is_empty(): return
	_ward_pass(delta)
	if not _gameplay_rng_issue.is_empty(): return
	_trail_pass(delta)
	if not _gameplay_rng_issue.is_empty(): return
	_bolt_pass(delta)
	if not _gameplay_rng_issue.is_empty(): return
	_walk_cast_pass(delta)
	if not _gameplay_rng_issue.is_empty(): return
	_walk_item_cast_pass(delta)
	if not _gameplay_rng_issue.is_empty(): return
	if _ability_armed != "" or _item_armed != "":
		_refresh_cast_preview()
	_channel_pass(delta)
	if not _gameplay_rng_issue.is_empty(): return
	_tick_pending_casts()
	if not _gameplay_rng_issue.is_empty(): return
	_tick_pending_item_casts()
	if not _gameplay_rng_issue.is_empty(): return
	if _prof_on: _t = _pf("zones", _t)
	if mission != null:
		mission.tick(delta)
		if not _gameplay_rng_issue.is_empty(): return
	if phase == Phase.FIGHT:
		level.process(self, delta)
		if not _gameplay_rng_issue.is_empty(): return
	if phase == Phase.FIGHT:
		hud.set_top(level.top_status(self))
		if not _gameplay_rng_issue.is_empty(): return
	if _prof_on:
		_t = _pf("level_hud", _t)
		_prof_tick(delta)

func _process(_delta: float) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	# 新局和读档只在场景启用后接管音频，后台预载不发声。
	if level != null and not Music.owns_scene(get_instance_id()):
		Music.enter_battle(get_instance_id(), level.id(), level.map_theme())
	# 触屏：单指按住原地 ≥350ms → 长按。按在己方可驻军建筑上且选了可动单位 → 驻扎；
	# 否则进入「框选」态（之后拖动拖出选择框，不再拖地图）。建造选址态(_build_armed)不参与长按。
	if touch_orders:touch_orders.tick(_delta)
	if not touch_orders and _dragging and _touch_mode and not _box_mode and not _panning and _build_armed == "" \
			and _ability_armed == "" and _item_armed == "" \
			and Time.get_ticks_msec() - _press_ms >= 350 and _drag_from.distance_to(_drag_cur) < 16.0:
		if _garrisonable_at(_drag_from) != null and not _selected_movers().is_empty():
			_dragging = false
			_order_garrison_at(_drag_from)   # 长按建筑 = 驻扎（短按仍是切换选择）
		else:
			_box_mode = true
			overlay.queue_redraw()
			Sfx.play("click")
	# 触屏·指向技能瞄准：手指拖到屏幕边缘 → 地图朝该方向自动滚屏（够得着屏外目标；准星仍跟手指、松手即放）
	if (not touch_orders or touch_orders.fingers.is_empty()) and _touch_mode and _dragging and (_ability_armed != "" or _item_armed != "") \
			and camera != null and not get_tree().paused:
		var vs: Vector2 = get_viewport().get_visible_rect().size
		var sm: Vector2 = get_viewport().get_mouse_position()
		var bottom: float = vs.y - RTSCamera.PANEL_H   # 底部命令栏之上才算「下边缘」
		var m := 70.0
		var dir := Vector2.ZERO
		if sm.x < m: dir.x = -1.0
		elif sm.x > vs.x - m: dir.x = 1.0
		if sm.y < m: dir.y = -1.0
		elif sm.y > bottom - m: dir.y = 1.0
		if dir != Vector2.ZERO:
			camera.position += dir * (640.0 * _delta * Settings.cam_speed) / camera.zoom.x
			camera.clamp_to_limits()
			_drag_cur = cursor_point()   # 滚屏后准星落在新露出的区域
			overlay.queue_redraw()
	_advance_click(_delta)
	if _alert_t > 0.0:
		_alert_t = maxf(0.0, _alert_t - _delta)
	if _demolish_armed_t > 0.0:
		_demolish_armed_t = maxf(0.0, _demolish_armed_t - _delta)
	_update_hover_cursor()
	if not touch_orders:
		desktop_hover_ready.emit()
	_autocam_tick(_delta)
func _autocam_tick(delta: float) -> void:
	# 手动与自动指挥都能按局切换跟拍。过场、英雄阵亡和暂停只挂起镜头，
	# 不能重写玩家意图。全托管开局尚未造出首名英雄时仍可观看交战。
	var full := ai_friendly and int(Settings.auto_micro_level) >= 3
	var managed := phase == Phase.FIGHT and not get_tree().paused and (full or _all_heroes_managed())
	if hud != null:
		hud.set_autocam_button(managed, _autocam_enabled)
	var want := managed and _autocam_enabled
	camera.auto_driving = want
	if want != _autocam_active:
		_autocam_active = want
		_autocam_dwell = 999.0           # 刚接管：立即选点
		_autocam_focus = Vector2.INF     # 清掉上次的聚焦（未选到目标前不移镜）
		_autocam_review_unit = null
		_autocam_target_pos = camera.view_center()   # 安全兜底：先对齐当前视角，避免漂向 (0,0)
		if not want:
			return
	if not _autocam_active:
		return
	if is_armed() or _dragging:
		camera.hold_manual_view()
		return # 技能、物品、建造和框选时保持落点稳定。
	# 玩家显式操控镜头（方向键/滚轮/拖拽/手势）→ 暂时让位，期间不抢镜
	if camera.user_controlling():
		_autocam_dwell = 999.0           # 让位结束后立即重新选点
		return
	_autocam_dwell += delta
	if _autocam_dwell >= AUTOCAM_DWELL:
		_autocam_repick()
	# 检阅模式：持续跟拍被检阅的英雄（它会走动），镜头平滑跟随
	if _autocam_review_unit != null and is_instance_valid(_autocam_review_unit) and _autocam_review_unit.hp > 0.0:
		_autocam_target_pos = to_screen(_autocam_review_unit.position)
		_autocam_focus = _autocam_review_unit.position
	# 还没选到任何目标（_autocam_focus 仍为 INF）→ 保持原地，绝不漂向地图原点(尖角)
	if _autocam_focus == Vector2.INF:
		return
	# 平滑插值到目标机位（时间无关阻尼，掉帧也不突跳）
	var t := 1.0 - pow(0.0025, delta)
	camera.position = camera.position.lerp(_autocam_target_pos, t)
	camera.zoom = camera.zoom.lerp(Vector2.ONE * _autocam_target_zoom, t)
	camera.clamp_to_limits()


## 左下角「自动镜头」按钮的点击回调：开/关自动镜头（仅全托管时按钮可见）。
func toggle_autocam() -> void:
	_autocam_enabled = not _autocam_enabled
	if hud != null:
		hud.show_message(Localize.format_text("自动镜头：%s", (Localize.text("开") if _autocam_enabled else Localize.text("关"))), 1.2)


## 是否「全部我方英雄都在托管」（且至少有一名存活英雄）。
func _all_heroes_managed() -> bool:
	if int(Settings.auto_micro_level) <= 0:
		return false
	var any := false
	for u_v in units:
		if not is_instance_valid(u_v):
			continue
		var u: SagaUnit = u_v
		if not u.is_hero:
			continue
		if u.faction == SagaUnit.FACTION_LIANG and u.hp > 0.0 and not u.is_building:
			any = true
			if not u.auto_micro:
				return false
	return any


## 重新选机位：找最激烈战团；当前战团仍在且别处没「明显更激烈又离得远」时，继续跟随当前战团。
func _autocam_repick() -> void:
	var pts := _combat_points()
	if pts.is_empty():
		_autocam_review()   # 没有交战 → 转去逐个检阅我方英雄
		return
	_autocam_review_unit = null   # 进入战斗模式，停止检阅
	var chosen := _cluster_at(pts, _densest_point(pts))
	var ch_center: Vector2 = chosen["center"]
	var ch_heat := float(chosen["heat"])
	if _autocam_focus != Vector2.INF:
		var cur := _cluster_at(pts, _autocam_focus)
		var cur_heat := float(cur["heat"])
		# 当前战团还在、且别处没「(1.3×)更激烈又>9格远」→ 继续跟当前战团（防镜头来回跳）
		if cur_heat > 0.0 and not (ch_center.distance_to(_autocam_focus) > 288.0 and ch_heat >= cur_heat * 1.3):
			chosen = cur
			ch_center = cur["center"]
	_autocam_focus = ch_center
	_autocam_target_pos = to_screen(ch_center)
	_autocam_target_zoom = float(chosen["zoom"])
	_autocam_dwell = 0.0


## 检阅模式：无战事时，镜头近景逐个巡视我方英雄（每名停留 ≥AUTOCAM_DWELL 秒，循环）。
func _autocam_review() -> void:
	var heroes: Array = []
	for u in units:
		if is_instance_valid(u) and u.is_hero and u.faction == SagaUnit.FACTION_LIANG \
				and u.hp > 0.0 and not u.is_building:
			heroes.append(u)
	if heroes.is_empty():
		_autocam_review_unit = null   # 没英雄可看 → 保持原地
		return
	_autocam_review_idx = (_autocam_review_idx + 1) % heroes.size()
	var h: SagaUnit = heroes[_autocam_review_idx]
	_autocam_review_unit = h
	_autocam_focus = h.position
	_autocam_target_pos = to_screen(h.position)
	_autocam_target_zoom = AUTOCAM_REVIEW_ZOOM
	_autocam_dwell = 0.0


## 交战点：每个「附近有我方战斗单位」的官军单位记一个带权点（敌将权重更高，更值得看）。
func _combat_points() -> Array:
	var lians: Array = []
	for u in units:
		if is_instance_valid(u) and u.faction == SagaUnit.FACTION_LIANG and u.hp > 0.0 \
				and not u.is_building and not u.is_resource:
			lians.append(u)
	var pts: Array = []
	if lians.is_empty():
		return pts
	var near2 := (6.0 * GameMap.CELL) * (6.0 * GameMap.CELL)   # 6 格内算「交战」
	for e in units:
		if not (is_instance_valid(e) and e.faction == SagaUnit.FACTION_GUAN and e.hp > 0.0 and not e.is_building):
			continue
		var w := 0.0
		for l in lians:
			if e.position.distance_squared_to(l.position) <= near2:
				w += 3.0 if l.is_hero else 1.0
		if w > 0.0:
			pts.append([e.position, w * (2.0 if e.is_hero else 1.0)])
	return pts


## 局部热度最高的交战点（聚合半径内权重和最大者）作为战团种子。
func _densest_point(pts: Array) -> Vector2:
	var r2 := AUTOCAM_HOT_R * AUTOCAM_HOT_R
	var best := -1.0
	var seed: Vector2 = pts[0][0]
	for i in range(pts.size()):
		var pi: Vector2 = pts[i][0]
		var heat := 0.0
		for j in range(pts.size()):
			if pi.distance_squared_to(pts[j][0]) <= r2:
				heat += float(pts[j][1])
		if heat > best:
			best = heat
			seed = pi
	return seed


## 以 seed 为中心聚合半径内交战点 → {center 加权中心, heat 权重和, zoom 按散布定缩放}。
func _cluster_at(pts: Array, seed: Vector2) -> Dictionary:
	var r2 := AUTOCAM_HOT_R * AUTOCAM_HOT_R
	var center := Vector2.ZERO
	var wsum := 0.0
	for j in range(pts.size()):
		var pj: Vector2 = pts[j][0]
		if seed.distance_squared_to(pj) <= r2:
			center += pj * float(pts[j][1])
			wsum += float(pts[j][1])
	if wsum <= 0.0:
		return {"center": seed, "heat": 0.0, "zoom": _autocam_target_zoom}
	center /= wsum
	# 实际散布半径（中心周围所有交战点）→ 定缩放：让战团约占视口 0.6
	var maxd := 0.0
	for j in range(pts.size()):
		var pj2: Vector2 = pts[j][0]
		if seed.distance_squared_to(pj2) <= r2:
			maxd = maxf(maxd, center.distance_to(pj2))
	var vp := get_viewport().get_visible_rect().size
	var span := maxf(maxd * 2.0 * 1.12, 3.0 * GameMap.CELL)   # iso 投影约同尺度，留底
	var zoom := clampf(vp.y * 0.6 / span, 0.85, 1.7)
	return {"center": center, "heat": wsum, "zoom": zoom}


## 全托管 = AI友好模式 + 英雄托管档「全托管(3)」。统一闸门，避免散落的内联判断不一致。
func _full_auto() -> bool:
	return ai_friendly and int(Settings.auto_micro_level) >= 3


## 驻守战末波扫尾（由关卡在“战况长期无进展”后低频调用）。
## 手动模式也会修复/显形敌军，但绝不改动任何友军命令；只有全托管才另外派出扫尾部队。
## 返回统计供专项自检使用。
func final_wave_cleanup() -> Dictionary:
	var result := {"enemies": 0, "revealed": 0, "relocated": 0, "repathed": 0, "blockers": 0, "hunters": 0}
	var hall := main_base(SagaUnit.FACTION_LIANG)
	if hall == null or not is_instance_valid(hall):
		return result
	var residuals: Array = []
	for e in units:
		if is_instance_valid(e) and e.faction == SagaUnit.FACTION_GUAN and e.hp > 0.0 \
				and not e.is_building and not e.is_resource and not e.garrisoned and e.story_outcome == "" and not e.is_captive:
			if not e.has_meta("fleet"):residuals.append(e)
	result["enemies"] = residuals.size()
	if residuals.is_empty():
		return result
	var lanes := _eco_lanes()
	for e: SagaUnit in residuals:
		# 地面和敌军共用同一份临时视野，避免出现“亮地上凭空冒兵”。下一次迷雾刷新会同时生效。
		_reveal_fog_at(e.position, maxf(96.0, e.radius + 64.0), 3.5)
		result["revealed"] = int(result["revealed"]) + 1
		var last_pos: Vector2 = e.get_meta("final_cleanup_pos", e.position)
		var stalled := int(e.get_meta("final_cleanup_stall", 0))
		if e.position.distance_to(last_pos) < 10.0 and not e.has_target():
			stalled += 1
		else:
			stalled = 0
		e.set_meta("final_cleanup_pos", e.position)
		e.set_meta("final_cleanup_stall", stalled)
		var far_from_hall := e.position.distance_to(hall.position) > 70.0
		# 正常行军单位不重复跑 A*；只检查已经待机、路径为空，或连续三拍（约 6 秒）没有移动的残敌。
		var needs_route_check := not e.has_target() and (e._state == SagaUnit.ST_IDLE \
				or (e._state == SagaUnit.ST_AMOVE and e._path.is_empty()) or stalled >= 3)
		var no_route := false
		if far_from_hall and needs_route_check:
			no_route = map.find_path(e.position, hall.position, e.faction).is_empty()
		if far_from_hall and needs_route_check and no_route:
			var blocker := resolve_path_blocker(e, hall.position, true)
			if blocker != null:
				e.engage_path_blocker(blocker)
				result["blockers"] = int(result["blockers"]) + 1
			elif map.find_static_cell_path(e.position, hall.position, e.faction, e.movement_profile).is_empty() and not lanes.is_empty():
				# 静态地形本身都断路才允许回填。玩家建筑封路必须正常攻破，不能瞬移越过。
				var li := _eco_nearest_lane(e.position, lanes)
				var eid := e.entity_id
				var spread := Vector2i((eid % 5) - 2, (floori(float(eid) / 5.0) % 5) - 2)
				var rc := Vector2i(-1,-1)
				# lane 是我军在寨内的集结点，敌军纠偏必须回到对应的寨外来路。
				if level.has_method("landing_cell"):
					var origin:=str(e.get_meta("defense_lane",""))
					var idx:int=level.LANE_NAMES.find(origin)
					rc=level.landing_cell(map,level.threat_gates()[idx if idx>=0 else li],spread,e.movement_profile)
				else:
					rc=map.nearest_open(map.world_to_cell(lanes[li])+spread)
				if rc.x >= 0:
					e.position = map.cell_to_world(rc)
					e._target = null
					e._path = PackedVector2Array()
					e.set_meta("final_cleanup_pos", e.position)
					e.set_meta("final_cleanup_stall", 0)
					e.order_amove(hall.position)
					_reveal_fog_at(e.position, maxf(96.0, e.radius + 64.0), 3.5)
					result["relocated"] = int(result["relocated"]) + 1
		elif needs_route_check and not no_route:
			# 可达但因拥挤/旧命令停住：低频补一条进攻令，单位自身有限重寻负责兜底。
			e.order_amove(hall.position)
			result["repathed"] = int(result["repathed"]) + 1
	# 不足十人的残存守军原本会一直留在集结点；扫尾期让所有空闲托管战斗单位就近搜索残敌。
	if not _full_auto():
		return result
	for s in units:
		if not (is_instance_valid(s) and s.faction == SagaUnit.FACTION_LIANG and s.hp > 0.0 \
				and not s.is_worker and not s.is_building and not s.is_summon and not s.garrisoned and s.story_outcome == ""):
			continue
		if s.manual_order_active or s.manual_order_t > 0.0 or s.has_target() or s._state == SagaUnit.ST_CHASE:
			continue
		if s.is_hero and not s.auto_micro:
			continue
		var nearest: SagaUnit = residuals[0]
		var best_d: float = s.position.distance_squared_to(nearest.position)
		for ri in range(1, residuals.size()):
			var d: float = s.position.distance_squared_to(residuals[ri].position)
			if d < best_d:
				best_d = d
				nearest = residuals[ri]
		# 已经朝该片残敌 A 移就不重复下令，避免每两秒清空路径。
		if s._state != SagaUnit.ST_AMOVE or s._amove_dest.distance_to(nearest.position) > 100.0:
			s.order_amove(nearest.position)
			result["hunters"] = int(result["hunters"]) + 1
	return result


## ───────────────── 全托管·经济 AI（喽啰自动经营，auto_micro_level>=3）─────────────────
## 每 ~0.5s 一拍：喽啰采集/建造/修复 → 推进建造计划 → 练农民/兵/将 → 研究科技 → 把成军拉去前线。
## 仅在 FIGHT 后才动；驻守战剧情结束会自动进入可操作的 120 秒备战。
func _auto_economy_pass(delta: float) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	if not economy or level == null or phase != Phase.FIGHT:
		return
	_eco_t -= delta
	if _eco_t > 0.0:
		return
	_eco_t = 0.5
	# 先规划研究，再让建造/训练消费资源。研究目标建筑会停止续排，最高优先科技保留一份预算。
	var research_plans := _eco_research_plans()
	var tech_reserve := _eco_research_reserve(research_plans)
	_eco_update_wood_stall()
	_eco_workers()
	_eco_build(tech_reserve)
	if not _gameplay_rng_issue.is_empty(): return
	_eco_train(research_plans, tech_reserve)
	_eco_research(research_plans)
	# 研究可能已在本拍启动并扣费；重新计算剩余计划，避免继续为已启动项目重复留预算。
	var remaining_plans := _eco_research_plans()
	var remaining_reserve := _eco_research_reserve(remaining_plans)
	_eco_trade(remaining_reserve)
	_eco_traps(remaining_reserve)
	if not _gameplay_rng_issue.is_empty(): return
	_eco_muster_and_charge()


## 全托管：把所有「非喽啰非英雄」的成军(闲置、未交战、离前线尚远)攻击移动到防御前线集结，参战。
## 已在交战/已在前线附近/身边有敌(自行索敌中) → 不打扰，免得反复改令抖动。
## 全托管·成军集结后整队出击：兵营集结点设到「基地外面一点」的集结点 → 新兵直接走出去、不在寨门口堆住；
## 闲散的成军回集结；攒够 ECO_CHARGE_SIZE 个就整队 A 移冲向最密敌群。彻底解决兵/虎卡在基地周围。
const ECO_CHARGE_SIZE := 10
func _eco_muster_and_charge() -> void:
	var muster := _eco_muster_point()
	# 兵营集结点 → 集结点（新兵 on_unit_trained 走 has_rally 分支，直接奔集结点，不堆寨门）
	for u in units:
		if is_instance_valid(u) and u.key == "barracks" and u.faction == SagaUnit.FACTION_LIANG \
				and not u.is_constructing and u.hp > 0.0:
			if outposts and u.get_meta("manual_rally",false):continue
			if not u.has_rally or u.rally.distance_to(muster) > 80.0:
				u.has_rally = true
				u.rally = muster
				u.rally_kind = ""
				u.rally_node = null
	# 收集闲散成军：交战中/身边有敌的不动；离集结远的回集结；到了集结的列入待命队
	var mustered: Array = []
	for u in units:
		if not (is_instance_valid(u) and u.faction == SagaUnit.FACTION_LIANG and u.hp > 0.0 \
				and not u.is_worker and not u.is_hero and not u.is_building and not u.is_summon and not u.garrisoned and u.story_outcome == ""):
			continue
		if u.has_target() or u._state == SagaUnit.ST_CHASE:
			continue
		if outposts and (u.manual_order_active or u.manual_order_t>0.):continue
		if _foe_within(u.position, u.aggro_range, u.faction):
			continue   # 身边有敌 → 自行索敌，不硬拉
		if u.position.distance_to(muster) > 150.0:
			if u._state != SagaUnit.ST_AMOVE and u._state != SagaUnit.ST_MOVE:
				u.order_move(muster)   # 散在外面的回集结点（不 A 移，免得半路被零散勾走）
		else:
			mustered.append(u)
	# 攒够一队 → 整队冲向最密敌群（没敌人就压到前线待命）
	if mustered.size() >= ECO_CHARGE_SIZE:
		var tgt := _densest_foe_pos(SagaUnit.FACTION_LIANG, 120.0)
		if tgt == Vector2.INF:
			tgt = _nearest_foe_pos(muster, SagaUnit.FACTION_LIANG)
		if tgt == Vector2.INF:
			tgt = _eco_frontline()
		for s in mustered:
			s.order_amove(tgt)


## 集结点：前沿建筑外再朝敌方推一点（够 10 兵就从这儿冲出去）。
func _eco_muster_point() -> Vector2:
	if outposts:
		var ready:=outposts.positions(self)
		return outposts.standby(self,_eco_lane_pressure(ready))
	var f := _eco_frontline()
	var foe := _nearest_foe_pos(f, SagaUnit.FACTION_LIANG)
	if foe != Vector2.INF:
		return f + (foe - f).normalized() * minf(f.distance_to(foe) * 0.5, 160.0)
	return f


## 喽啰：闲置→补在建工地/采集（金矿工不足补金、否则伐木）；另抽工修受损建筑。
## 木头吃紧：库存低于「金的一半」(ECO_WOOD_RATIO) 或绝对地板。塔/民居/仓库/集市很费木(多为纯木)，木常成瓶颈。
func _eco_wood_short() -> bool:
	return float(wood) < float(gold) * ECO_WOOD_RATIO or wood < ECO_WOOD_FLOOR


## 金矿工目标：平时 5(其余伐木)；木紧时降到 4，把多产的农民全推去伐木（四到五个金矿工）。
func _eco_gold_target() -> int:
	return (ECO_GOLD_MINERS - 1) if _eco_wood_short() else ECO_GOLD_MINERS


## 农民上限：平时 6；木紧时拉到 10——英雄之后、军队之前主动补喽啰专去伐木（修「木荒却不产农民」）。
func _eco_wcap_dyn() -> int:
	return ECO_WCAP_WOOD if _eco_wood_short() else ECO_WCAP


## 采集参照点：主基地(聚义厅)位置——按「离基地最近」挑资源点，避免工人跑远。
func _eco_base_pos() -> Vector2:
	var hall := main_base(SagaUnit.FACTION_LIANG)
	return hall.position if hall != null else map.cell_to_world(level.camera_start_cell())


func _eco_update_wood_stall() -> void:
	if _eco_last_wood < 0:
		_eco_last_wood = wood
		return
	if _eco_wood_short() and wood <= _eco_last_wood:
		_eco_wood_stall += 0.5
	else:
		_eco_wood_stall = 0.0
	_eco_last_wood = wood


func _eco_worker_kind(w: SagaUnit) -> String:
	if w == null or not is_instance_valid(w):
		return ""
	if w._carry_kind != "" and (w._state == SagaUnit.ST_RETURN or w._carry_amt > 0.0):
		return w._carry_kind
	if is_instance_valid(w._gather_node) and (w._state == SagaUnit.ST_GATHER or w._state == SagaUnit.ST_RETURN):
		return String(w._gather_node.res_kind)
	return ""


func _eco_effective_miners(kind: String) -> int:
	var n := 0
	for u in units:
		if is_instance_valid(u) and u.is_worker and u.faction == SagaUnit.FACTION_LIANG and u.hp > 0.0 \
				and (u._state == SagaUnit.ST_GATHER or u._state == SagaUnit.ST_RETURN) \
				and _eco_worker_kind(u) == kind:
			n += 1
	return n


func _eco_wood_target() -> int:
	var workers := _eco_count_workers()
	if workers <= 0:
		return 0
	var keep_gold := 1 if workers > 1 else 0
	var baseline := maxi(ECO_MIN_WOODCUTTERS, _eco_wcap_dyn() - _eco_gold_target())
	return clampi(baseline, 1, maxi(1, workers - keep_gold))


func _eco_reassign_wood(workers: Array) -> void:
	if not _eco_wood_short():
		return
	var target := _eco_wood_target()
	if target <= 0:
		return
	var have := _eco_effective_miners("wood")
	var force_refresh := _eco_wood_stall >= 3.0
	if have >= target and not force_refresh:
		return
	var node := nearest_resource(_eco_base_pos(), "wood")
	if node == null:
		return
	var keep_gold := _eco_effective_miners("gold")
	var candidates: Array = []
	for w in workers:
		if not (is_instance_valid(w) and w.hp > 0.0 and not w.garrisoned and w.story_outcome == ""):
			continue
		if w._state == SagaUnit.ST_BUILD or w._state == SagaUnit.ST_REPAIR:
			continue
		var k := _eco_worker_kind(w)
		if k == "wood" and not force_refresh:
			continue
		if k == "gold" and keep_gold <= 1:
			continue
		var pri := 2
		if w.is_idle_worker():
			pri = 0
		elif k == "wood":
			pri = 1
		elif k == "":
			pri = 1
		elif k == "gold":
			pri = 4
		candidates.append({"w": w, "p": pri, "d": w.position.distance_to(node.position), "k": k})
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["p"]) == int(b["p"]):
			return float(a["d"]) < float(b["d"])
		return int(a["p"]) < int(b["p"]))
	var orders := 0
	var max_orders := target if force_refresh else maxi(0, target - have)
	for c in candidates:
		if orders >= max_orders:
			break
		var w: SagaUnit = c["w"]
		if String(c["k"]) == "gold":
			if keep_gold <= 1:
				continue   # 收集候选时用的是初始金矿工数，这里按实时余量再拦一次——至少留 1 个金矿工
			keep_gold -= 1
		w.order_gather(node)
		orders += 1


## 反向再平衡：木不紧却金矿工不足目标、且伐木工有富余 → 每轮调一名伐木工回采金。
## 修「早期木荒把 5/6 工人一次性锁死在伐木，此后木溢到上千、金却始终 1 个矿工饿死，
## 全托管三分多钟才凑出 4 将——玩家看到左侧英雄栏长期空着」。与 _eco_reassign_wood 互斥(一个只在木紧时推、一个只在木足时拉)。
func _eco_rebalance_to_gold(workers: Array) -> void:
	if _eco_wood_short():
		return
	if _eco_count_miners("gold") >= _eco_gold_target():
		return
	# 木已明显富余(>金+300)只留 1 个维持伐木，否则守 ECO_MIN_WOODCUTTERS 保底——绝不把人锁死在伐木让金饿死
	var wood_floor := 1 if wood > gold + 300 else ECO_MIN_WOODCUTTERS
	if _eco_effective_miners("wood") <= wood_floor:
		return
	var ref := _eco_base_pos()
	var best: SagaUnit = null
	var bd := INF
	for w in workers:
		if not (is_instance_valid(w) and w.hp > 0.0 and not w.garrisoned and w.story_outcome == ""):
			continue
		if w._state == SagaUnit.ST_BUILD or w._state == SagaUnit.ST_REPAIR:
			continue
		if _eco_worker_kind(w) != "wood":
			continue
		var d: float = w.position.distance_to(ref)
		if d < bd:
			bd = d
			best = w
	if best == null:
		return
	var node: SagaUnit = nearest_free_gold(ref, null, best)
	if node != null:
		best.order_gather(node)   # 每 0.5s 调 1 名，渐进收敛不抖


func _eco_workers() -> void:
	var workers: Array = []
	for u in units:
		if is_instance_valid(u) and u.is_worker and u.faction == SagaUnit.FACTION_LIANG and u.hp > 0.0:
			if outposts and (u.manual_order_active or u.manual_order_t>0. or u.garrisoned):continue
			workers.append(u)
	if workers.is_empty():
		return
	_eco_reassign_wood(workers)
	_eco_rebalance_to_gold(workers)
	var gold_miners := _eco_count_miners("gold")
	for w in workers:
		if not w.is_idle_worker():
			continue
		var site := _eco_pending_site()
		if site != null and not _eco_wood_short():
			w.order_build(site)
			continue
		var want_gold := gold_miners < _eco_gold_target()   # 木紧时金矿工目标-1，腾人去伐木
		var ref := _eco_base_pos()   # 以基地为参照：先采离基地最近的资源，别让工人跑去远处那棵树
		var node: SagaUnit = nearest_free_gold(ref, null, w) if want_gold else null
		if node == null:
			node = nearest_resource(ref, "wood", w)
		if node == null:
			node = nearest_resource(ref, "", w)
		if node != null:
			w.order_gather(node)
			if node.res_kind == "gold":
				gold_miners += 1
	_eco_repair()


## 自动修复：受损(<65%)、非施工、附近无敌的己方建筑 → 抽一名非金矿工去修（已有人修则不重复）。
func _eco_repair() -> void:
	if _eco_wood_short() and _eco_effective_miners("wood") < _eco_wood_target():
		return
	var dmg: SagaUnit = null
	for u in units:
		if is_instance_valid(u) and u.is_building and u.faction == SagaUnit.FACTION_LIANG and not u.is_constructing \
				and u.hp > 0.0 and u.hp < u.max_hp * 0.65 and not _foe_within(u.position, 220.0, SagaUnit.FACTION_LIANG):
			dmg = u
			break
	if dmg == null:
		return
	for u in units:   # 已有人在修这座 → 不再派
		if is_instance_valid(u) and u.is_worker and u.faction == SagaUnit.FACTION_LIANG \
				and u._state == SagaUnit.ST_REPAIR and u.position.distance_to(dmg.position) < 130.0:
			return
	var w := _eco_free_worker(_eco_wood_short())
	if w != null:
		w.order_repair(dmg)


## 建造（并行·纯状态驱动）：先给所有在建工地补工人；在建数 < ECO_MAX_SITES 且按需+负担得起+有空闲工 → 再开一座。
func _eco_build(tech_reserve := {}) -> void:
	var active := 0
	for u in units:
		if is_instance_valid(u) and u.is_building and u.faction == SagaUnit.FACTION_LIANG and u.is_constructing and u.hp > 0.0:
			active += 1
			if _eco_builders_on(u) == 0:   # 工地没人施工(工人阵亡/被打断)→ 补一个
				var bw := _eco_free_worker(_eco_wood_short())
				if bw != null:
					bw.order_build(u)
	if active >= ECO_MAX_SITES:
		return
	var e: Dictionary = _eco_next_build()
	if e.is_empty():
		return
	var key: String = e["key"]
	if _eco_wood_short() and _eco_effective_miners("wood") < _eco_wood_target() \
			and key != "depot" and key != "house":
		return
	var d: Dictionary = _defs.get(key, {})
	var cg := int(d.get("cost_gold", 0))
	var cw := int(d.get("cost_wood", 0))
	if not can_afford(cg, cw):
		return
	# 仓库/卡人口民居/第一座兵营是经济继续运转的硬前置，可突破科技预留；其余常备建筑先给科技让预算。
	var essential := key == "depot" or key == "house" or (key == "barracks" and _eco_count_building("barracks") < 1)
	if not essential and not _eco_can_spend_after_tech(cg, cw, tech_reserve):
		return
	if cg > 0 and gold - cg < _eco_revive_reserve():
		return   # 费金建筑要给复活留底线（纯木建筑 cg==0 不受限，照常盖）
	var cell := _eco_find_cell(_eco_anchor(String(e.get("near", "hall"))), key)
	if cell.x < 0:
		return
	# 前沿建筑(兵营/各塔·near=hall/front)选址处有敌 → 这拍先别起：否则工人和半成品都会被火线上的敌人打掉。
	# 塔(front)耐打、本就该顶在前面 → 只避开「贴脸」的敌(120px)，否则一开打就永远建不起来各种塔。
	var nr := String(e.get("near", "hall"))
	var guard_r := 120.0 if nr == "front" else 240.0
	if (nr == "hall" or nr == "front") and _foe_within(map.cell_to_world(cell), guard_r, SagaUnit.FACTION_LIANG):
		return
	var builder := _eco_free_worker(_eco_wood_short())
	if builder == null:
		return
	if not spend(cg, cw):
		return
	if outposts and outposts.workers(map,[builder],cell).is_empty():
		refund(cg,cw)
		return
	if ai_start_construction(key, cell, SagaUnit.FACTION_LIANG, builder) == null:
		refund(cg, cw)
		return


## 练兵（英雄至上·高于一切）：只要还没出齐 或 有英雄战死，聚义厅就【只许排英雄】——
## 立刻停掉队列里的所有非英雄(喽啰)退资源，然后 有钱就复活 > 有钱就按序把没出的英雄全塞进队列。
## 期间不补农民、不造兵。英雄全员在阵且无人阵亡时，才补农民到 wcap + 兵营练常备军。
func _eco_train(research_plans := [], tech_reserve := {}) -> void:
	var hall := main_base(SagaUnit.FACTION_LIANG)
	if hall == null or hall.is_constructing:
		return
	var reserved := _eco_reserved_buildings(research_plans)
	var hero_pending := _eco_hero_count() < _eco_hero_target()   # 没出齐 或 有人战死(现役<目标)
	if hero_pending:
		_eco_clear_hall_nonhero(hall)   # 聚义厅有非英雄队列(喽啰)→ 全停掉，腾出来出英雄/复活
		# 木荒急救(高于英雄逻辑)：木紧且喽啰不足上限 → 即便在攒/复活英雄，也补一个喽啰去伐木。
		# 喽啰仅 20 金且不碰复活底线；否则「伐木工全死 + 英雄战死攒金复活」会锁死经济、永不产喽啰(用户反馈)。
		var wood_emergency := _eco_wood_short() and _eco_effective_miners("wood") < ECO_MIN_WOODCUTTERS
		var worker_cost := int(_defs.get("lou_luo", {}).get("cost_gold", 20))
		if _eco_wood_short() and _eco_count_workers() < _eco_wcap_dyn() and not _eco_in_queue("lou_luo") \
				and _eco_can_train("lou_luo", hall) \
				and (wood_emergency or gold - worker_cost >= _eco_revive_reserve()):
			queue_train(hall, "lou_luo", false)
		# 有钱就复活：战死英雄(有存档、不在场、未在队列) → 按 ORDER 能复几个复几个
		var revived := false
		for hk in ECO_HERO_ORDER:
			if hero_progress.has(hk) and count_alive(SagaUnit.FACTION_LIANG, hk) == 0 and not _eco_in_queue(hk):
				if not _eco_can_train(hk, hall):
					break
				if queue_train(hall, hk, false):   # 原价复活，保留等级/技能
					revived = true
		if revived:
			return
		# 有钱就出：按 ORDER 把还没出的英雄一口气全塞进队列(直到钱/人口/队列上限)；绝不越位、不补农民/造兵
		for hk in ECO_HERO_ORDER:
			if count_alive(SagaUnit.FACTION_LIANG, hk) > 0 or _eco_in_queue(hk) or hero_progress.has(hk):
				continue
			if not _eco_can_train(hk, hall):
				break
			queue_train(hall, hk, false)
		return
	# 英雄齐全且无人阵亡：补农民 → 兵营常备军
	if not reserved.has(hall.entity_id) and _eco_count_workers() < _eco_wcap_dyn() \
			and _eco_can_train("lou_luo", hall, tech_reserve):
		queue_train(hall, "lou_luo", false)
		return
	if _eco_army_count() + _eco_queued_army() < ECO_ARMY_CAP:
		var bar := _eco_idle_barracks(reserved)   # 选队列最短的非研究兵营，多兵营并行出兵
		if bar != null:
			var sk := _eco_pick_soldier()
			# 练常备军也要给复活留底线（费金）；纯靠木的兵很少，金不足就先攒着复活金
			if sk != "" and _eco_can_train(sk, bar, tech_reserve) and gold - int(_defs.get(sk, {}).get("cost_gold", 0)) >= _eco_revive_reserve():
				queue_train(bar, sk, false)


## 聚义厅队列里所有「非英雄」项(喽啰)立刻停掉并退还资源——全托管下英雄/复活高于一切，聚义厅专供英雄。
## 静默处理(不弹提示/音效)：训练中的队首(index 0)也照停，停后重置队首计时。
func _eco_clear_hall_nonhero(hall: SagaUnit) -> void:
	if hall._player_train_until>0:return
	var keep_wood := _eco_wood_short()   # 木荒急救：保留喽啰(伐木工)，别把救命工也一并退了
	var changed := false
	var i := 0
	while i < hall._train_queue.size():
		var k: String = hall._train_queue[i]
		if bool(_defs.get(k, {}).get("hero_trainable", false)) or (keep_wood and k == "lou_luo"):
			i += 1
			continue
		var d: Dictionary = _defs.get(k, {})
		add_resources(int(d.get("cost_gold", 0)), int(d.get("cost_wood", 0)))   # 退还花费
		hall._train_queue.remove_at(i)
		if i == 0 and not hall._train_queue.is_empty():
			hall._train_t = train_time_for(hall._train_queue[0])
		changed = true
	if changed and hud != null:
		hud.refresh_command()


## 研究（英雄之后）：规划和提交分离。规划阶段保留建筑/预算，提交阶段只在队列已空时静默下单。
## 聚义厅与兵营是两条独立通道；一边排队不会再阻塞另一边的科技。
func _eco_research_plans() -> Array:
	var out: Array = []
	if _eco_hero_count() < _eco_hero_target():
		return out
	var hall := main_base(SagaUnit.FACTION_LIANG)
	if hall != null and not hall.is_constructing and hall._research_key == "":
		var hall_key := _eco_next_tech(["tech_gather", "tech_age2", "tech_age3"])
		if hall_key != "":
			out.append(_eco_research_plan(hall, hall_key))
	# 兵营科技保持串行，但从所有兵营中挑队列最短的一座；不再写死 units 里的第一座。
	if not _eco_research_channel_busy(["tech_armor", "tech_weapon"]):
		var bar := _eco_research_barracks()
		var bar_key := _eco_next_tech(["tech_armor", "tech_weapon"])
		if bar != null and bar_key != "":
			out.append(_eco_research_plan(bar, bar_key))
	return out


func _eco_next_tech(order: Array) -> String:
	for key_v in order:
		var key := String(key_v)
		if _tech_done.has(key) or _tech_in_progress(key):
			continue
		if int(Defs.TECHS.get(key, {}).get("min_age", 1)) > current_age:
			continue
		return key
	return ""


func _eco_research_channel_busy(keys: Array) -> bool:
	for u in units:
		if not (is_instance_valid(u) and u.is_building and u.faction == SagaUnit.FACTION_LIANG and u.hp > 0.0):
			continue
		if u._research_key in keys:
			return true
	return false


func _eco_research_barracks() -> SagaUnit:
	var best: SagaUnit = null
	for u in units:
		if not (is_instance_valid(u) and u.key == "barracks" and u.faction == SagaUnit.FACTION_LIANG \
				and u.hp > 0.0 and not u.is_constructing and u._research_key == ""):
			continue
		if best == null or u._train_queue.size() < best._train_queue.size() \
				or (u._train_queue.size() == best._train_queue.size() and u.entity_id < best.entity_id):
			best = u
	return best


func _eco_research_plan(bld: SagaUnit, key: String) -> Dictionary:
	var d: Dictionary = Defs.TECHS.get(key, {})
	return {"bld": bld, "key": key, "cost_g": int(d.get("cost_gold", 0)), "cost_w": int(d.get("cost_wood", 0))}


## 一次只为最高优先级、尚未启动的科技留预算；启动扣费后下一拍自然轮到另一通道，避免过度冻结经济。
func _eco_research_reserve(plans: Array) -> Dictionary:
	if plans.is_empty():
		return {"gold": 0, "wood": 0}
	return {"gold": int(plans[0].get("cost_g", 0)), "wood": int(plans[0].get("cost_w", 0))}


func _eco_reserved_buildings(plans: Array) -> Dictionary:
	var out := {}
	for p in plans:
		var bld = p.get("bld", null)
		if is_instance_valid(bld):
			out[bld.entity_id] = true
	return out


func _eco_can_spend_after_tech(cg: int, cw: int, reserve: Dictionary) -> bool:
	return can_afford(cg, cw) and gold - cg >= int(reserve.get("gold", 0)) \
		and wood - cw >= int(reserve.get("wood", 0))


func _eco_research(plans := []) -> void:
	var held := {"gold": 0, "wood": 0}
	for p in plans:
		var bld = p.get("bld", null)
		var key := String(p.get("key", ""))
		if not is_instance_valid(bld):
			continue
		var cg := int(p.get("cost_g", 0))
		var cw := int(p.get("cost_w", 0))
		if not bld._train_queue.is_empty() or not _eco_can_spend_after_tech(cg, cw, held):
			# 正常等待队列/资源：保住这项更高优先科技的预算，但仍允许另一通道用真正多出来的资源启动。
			held["gold"] = maxi(int(held["gold"]), cg)
			held["wood"] = maxi(int(held["wood"]), cw)
			continue
		# 每拍至多启动一项；下一拍已启动通道会退出计划，另一通道即可接着启动，既能并行又不越过预算优先级。
		if queue_research(bld, key, false):
			return
		held["gold"] = maxi(int(held["gold"]), cg)
		held["wood"] = maxi(int(held["wood"]), cw)


## 集市贸易（双向·防经济死锁）：有集市才换。
## ① 木荒急救(优先)：木紧(库存<金六成或低于地板)且金有富余(留足复活底线) → 卖金换木；
##    修「有钱却无木 → 建造与补伐木工两停」的硬死锁（全托管常被塔/民居等纯木建筑把木抽干）。
## ② 缺金囤木：金不足又木溢出 → 卖木换金（金是后期练兵瓶颈，木常溢出）。
func _eco_trade(tech_reserve := {}) -> void:
	if _eco_first_building("market") == null:
		return
	var wood_emergency := _eco_wood_short() and (_eco_effective_miners("wood") < ECO_MIN_WOODCUTTERS or _eco_wood_stall >= 3.0)
	var gold_reserved := int(tech_reserve.get("gold", 0))
	var wood_reserved := int(tech_reserve.get("wood", 0))
	if _eco_wood_short() and (gold >= TRADE_AMT + maxi(_eco_revive_reserve(), gold_reserved) \
			or (wood_emergency and gold >= TRADE_AMT + 20)):
		do_trade("gold")   # 100 金 → 70 木：木荒兜底；常规不动复活底线，紧急木荒(伐木断档/木量停滞)例外——先解锁经济再攒复活金
		return
	if gold < 300 and wood >= 500 and wood - TRADE_AMT >= wood_reserved:
		do_trade("wood")   # 100 木 → 70 金


## 复活留金底线 = max(2, 当前战死可复活英雄数) × ECO_REVIVE_GOLD。
## 所有非复活的花金行为(造塔/练常备军/布陷阱)都不得把金压到此线以下；复活本身(_eco_train 英雄分支)无视它。
func _eco_revive_reserve() -> int:
	var dead := 0
	for hk in ECO_HERO_ORDER:
		if hero_progress.has(hk) and count_alive(SagaUnit.FACTION_LIANG, hk) == 0 and not _eco_in_queue(hk):
			dead += 1
	return maxi(2, dead) * ECO_REVIVE_GOLD


## 全托管布陷阱：出齐英雄后、钱有富余时，沿前线再往敌方推一点散布一次性机关（轮换三种），上限 ECO_TRAP_CAP。
func _eco_traps(tech_reserve := {}) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	_eco_trap_cd -= 0.5   # 本拍 ~0.5s 调一次
	if _eco_trap_cd > 0.0:
		return
	_eco_trap_cd = 5.0
	if _traps.size() >= ECO_TRAP_CAP:
		return
	if _eco_hero_count() < _eco_hero_target():
		return   # 英雄至上：没出齐不布陷阱
	if gold < _eco_revive_reserve() + 80:
		return   # 留钱给英雄复活(底线)+一点富余才布陷阱
	var pick := ""
	var available_types:Array=Defs.TRAPS.keys()
	if outposts:
		for i in (_eco_trap_lane+_eco_trap_lane/3)%available_types.size():
			available_types.push_back(available_types.pop_front())
	for k in available_types:
		var d: Dictionary = Defs.TRAPS[k]
		if can_afford(int(d.get("cost_gold", 0)), int(d.get("cost_wood", 0))):
			pick = k
			break
	if pick == "":
		return
	# 落点：优先布在敌人固定来路上（三门→基地的走廊，轮流照顾三路）——驻守战敌人只走这几条道，
	# 撒在走廊里必踩；没有门数据（非驻守）才退回旧的「集结点外推+随机散布」。
	var spot: Vector2
	var lanes := _eco_lanes()
	if not lanes.is_empty():
		var gates: Array = level.threat_gates()
		var li := _eco_trap_lane % lanes.size()
		_eco_trap_lane += 1
		var anchor: Vector2 = lanes[li]
		var gw: Vector2 = map.cell_to_world(gates[li])
		var fwd := (gw - anchor)
		fwd = fwd.normalized() if fwd.length() > 1.0 else Vector2(1, 0)
		var forward := gameplay_randf_range(40.0, 170.0)
		if not forward.ok: return
		var offset_x := gameplay_randf_range(-55.0, 55.0)
		if not offset_x.ok: return
		var offset_y := gameplay_randf_range(-55.0, 55.0)
		if not offset_y.ok: return
		spot = anchor + fwd * forward.value + Vector2(offset_x.value, offset_y.value)
		if outposts:
			spot=outposts.snare(self,li,Vector2(forward.value-40.+offset_x.value*.18,offset_y.value))
			if not spot.is_finite():return
	else:
		var muster := _eco_muster_point()
		var fl := _eco_frontline()
		var fwd2 := muster - fl
		fwd2 = fwd2.normalized() if fwd2.length() > 1.0 else Vector2(1, 0)
		var forward := gameplay_randf_range(40.0, 150.0)
		if not forward.ok: return
		var offset_x := gameplay_randf_range(-90.0, 90.0)
		if not offset_x.ok: return
		var offset_y := gameplay_randf_range(-90.0, 90.0)
		if not offset_y.ok: return
		spot = muster + fwd2 * forward.value + Vector2(offset_x.value, offset_y.value)
	# spot 全程是逻辑空间（unit.position/cell_to_world 同系）——原先这里多套了一层 to_logic(ISO逆变换)，
	# 把落点扭到斜 45° 的错位处，陷阱经常落在莫名其妙的地方/直接放不下。
	var cell := map.world_to_cell(spot)
	if not map.area_buildable(cell, 0):
		return
	var wp := map.cell_to_world(cell)
	for tr in _traps:   # 别和已有陷阱挤一起
		if wp.distance_to(tr["pos"]) < 80.0:
			return
	var dd: Dictionary = Defs.TRAPS[pick]
	var cg := int(dd.get("cost_gold", 0))
	var cw := int(dd.get("cost_wood", 0))
	if not _eco_can_spend_after_tech(cg, cw, tech_reserve) or not spend(cg, cw):
		return
	_place_trap(pick, wp, SagaUnit.FACTION_LIANG)


# ---------- 全托管经济·助手 ----------

## 下一座要建的（纯状态驱动·英雄优先）：
##   ①仓库(采金命脉，最先且被拆即重建) → ②出英雄前只铺够 6 英雄人口的民居，其余省钱给英雄
##   → ③出齐英雄后按 ECO_MAINT 补兵营/民居/箭楼(被拆即重建)。
func _eco_next_build() -> Dictionary:
	if _eco_count_building("depot") < 1:
		return {"key": "depot", "near": "gold"}
	# 出 2 个英雄后：在树边补一座仓库(木头落点)，缩短伐木往返、拉高木产；木紧时尤为关键。
	if _eco_hero_count() >= 2 and not _eco_has_depot_near_wood():
		return {"key": "depot", "near": "wood"}
	# 民居：仅在人口快不够时按需补(含在产英雄/兵的人口)，不再无脑堆——出英雄前后同此一处判定。
	if _eco_house_needed():
		return {"key": "house", "near": "back"}
	# 英雄未出齐时：金吃紧→把金留给英雄/复活(别的不修)；金有富余→照样修塔/兵营/集市(走 ECO_MAINT)。
	# 硬等「6 英雄同时在场」常因前线伤亡永远凑不齐，会让上千金睡大觉、各种塔永远建不起来——故富余即放行。
	if _eco_hero_count() < _eco_hero_target() and gold < _eco_revive_reserve() + 200:
		return {}
	for m in ECO_MAINT:
		if _eco_count_building(String(m[0])) < int(m[1]):
			return {"key": String(m[0]), "near": String(m[2])}
	return {}


## 该补民居了吗？——按需建：把(已用人口+在产队列人口) 与 (当前上限+在建民居将提供的人口) 比，
## 余量低于 ECO_POP_HEADROOM 才盖；并设硬顶 ECO_POP_MAX 防止无限堆。人口只在「快不够」时才扩。
func _eco_house_needed() -> bool:
	if pop_cap >= ECO_POP_MAX:
		return false
	var projected_cap := pop_cap + _eco_constructing_pop()   # 现上限 + 在建民居完工后会加的人口
	var demand := used_pop() + _queued_pop()                 # 现役 + 兵营队列里待产的人口
	return demand + ECO_POP_HEADROOM > projected_cap


## 在建中(尚未完工)的供人口建筑将来会提供的人口之和——避免施工期间重复下单把民居堆爆。
func _eco_constructing_pop() -> int:
	var n := 0
	for u in units:
		if is_instance_valid(u) and u.faction == SagaUnit.FACTION_LIANG and u.is_building \
				and u.is_constructing and u.hp > 0.0:
			n += int(u.setup_def.get("provides_pop", 0))
	return n


## 树边是否已有仓库(木头落点)：最近林木 320px 内有完好仓库即算有。无林木则视为不需要。
func _eco_has_depot_near_wood() -> bool:
	var hall := main_base(SagaUnit.FACTION_LIANG)
	var hp: Vector2 = hall.position if hall != null else map.cell_to_world(level.camera_start_cell())
	var tree := nearest_resource(hp, "wood")
	if tree == null:
		return true
	for u in units:
		if is_instance_valid(u) and u.key == "depot" and u.faction == SagaUnit.FACTION_LIANG \
				and u.hp > 0.0 and not u.is_constructing and u.position.distance_to(tree.position) < 320.0:
			return true
	return false


func _eco_count_building(key: String) -> int:
	var n := 0
	for u in units:
		if is_instance_valid(u) and u.key == key and u.faction == SagaUnit.FACTION_LIANG and u.hp > 0.0 and not u.is_constructing:
			n += 1
	return n


func _eco_anchor(near: String) -> Vector2i:
	if outposts and near in ["back","front"]:return outposts.post(self,near)
	var hall := main_base(SagaUnit.FACTION_LIANG)
	var hp: Vector2 = hall.position if hall != null else map.cell_to_world(level.camera_start_cell())
	if near == "gold":
		var g := nearest_resource(hp, "gold")
		if g != null:
			return map.world_to_cell(g.position)
	if near == "wood":
		var w := nearest_resource(hp, "wood")
		if w != null:
			return map.world_to_cell(w.position)
	if near == "back":
		# 基地「后方」（远离前线一侧）外推 7 格——民居堆这儿，别挤在基地/集结走廊/采矿角，免得卡住单位
		var fl := _eco_frontline()
		var away := hp - fl
		away = away.normalized() if away.length() > 1.0 else Vector2(-1, 1)
		return map.world_to_cell(hp + away * (7.0 * float(GameMap.CELL)))
	if near == "front":
		# 塔往前沿外推：从聚义厅朝「敌军来向」推出 ECO_FRONT_CELLS 格，在基地前面结成前置防线。
		# 距离上限 = hall→最近敌 ×ECO_FRONT_CAP_FRAC：小图/敌近时别把塔锚到敌脸上、半成品被秒。
		var dir := _eco_forward_dir()
		var dist := ECO_FRONT_CELLS * float(GameMap.CELL)
		var nf := _nearest_foe_pos(hp, SagaUnit.FACTION_LIANG)
		if nf != Vector2.INF:
			dist = minf(dist, hp.distance_to(nf) * ECO_FRONT_CAP_FRAC)
		return map.world_to_cell(hp + dir * dist)
	return map.world_to_cell(hp)


## 驻守托管选址在同一拍内反复试格。一次标出所有碰到资源或与建筑间隔不足的中心格：
## 与 _resource_overlap、_building_overlap 一致，后者额外留一格。地图、陷阱和通路仍查实时状态。
## 掩码仅在本次同步搜索中有效。下一次重新读实体，涵盖同一帧的采尽、战损和新工地。
func _eco_court_blocked(bounds: Rect2i, half: int) -> PackedByteArray:
	var blocked := PackedByteArray()
	blocked.resize(bounds.get_area())
	for u in units:
		if not is_instance_valid(u):continue
		var center: Vector2i
		var margin := half
		if u.is_resource and u.res_left > 0.0:
			center = map.world_to_cell(u.position)
		elif u.is_building and not u.is_resource and u.hp > 0.0:
			center = u.get_meta("fcell", map.world_to_cell(u.position))
			margin += 1 + int(u.get_meta("fhalf", GameMap.footprint_half_for(u.radius)))
		else:
			continue
		var marked := bounds.intersection(Rect2i(center, Vector2i.ONE).grow(margin))
		for row in range(marked.position.y, marked.end.y):
			var at := (row - bounds.position.y) * bounds.size.x + marked.position.x - bounds.position.x
			for i in range(at, at + marked.size.x):
				blocked[i] = 1
	return blocked


## 锚点四周环形搜一个能放下该建筑(footprint 全空)的格；找不到返回 (-1,-1)。
func _eco_find_cell(anchor: Vector2i, key: String) -> Vector2i:
	var half := building_footprint_half(key)
	var court := Rect2i()
	var blocked := PackedByteArray()
	if outposts:
		court = Pickets.Layout.RTS_COURT.grow(-half)
		if not court.has_area():return Vector2i(-1, -1)
		blocked = _eco_court_blocked(court, half)
	for r in range(0 if outposts and key.ends_with("_tower") else half+2,17):
		for dy in range(-r, r + 1):
			# 首尾行横扫，中间行只看左右端点；与原来的逐行逐列顺序一致。
			for dx in range(-r, r + 1, 1 if absi(dy) == r else 2*r):
				var c := anchor + Vector2i(dx, dy)
				if outposts:
					if not court.has_point(c):continue
					var index := (c.y - court.position.y) * court.size.x + c.x - court.position.x
					if blocked[index]:continue
					if not map.area_buildable(c, half) or not outposts.site_ok(self,c,half):continue
				elif not map.area_buildable(c, half) or _resource_overlap(c, half):
					continue
				return c
	return Vector2i(-1, -1)


## 拉一名可建造的工人：常规优先非金矿工；木荒时保护正在伐木/送木的工人，避免越缺木越把木工拉走。
func _eco_free_worker(protect_wood := false) -> SagaUnit:
	var fallback_gold: SagaUnit = null
	for u in units:
		if not (is_instance_valid(u) and u.is_worker and u.faction == SagaUnit.FACTION_LIANG and u.hp > 0.0):
			continue
		if u._state == SagaUnit.ST_BUILD or u._state == SagaUnit.ST_REPAIR:
			continue
		if outposts and (u.manual_order_active or u.manual_order_t>0. or u.garrisoned):continue
		var k := _eco_worker_kind(u)
		if protect_wood and k == "wood":
			continue   # 木荒保护：绝不抽伐木/送木工（宁可这轮没人可派）
		if k == "gold":
			fallback_gold = u
			continue
		return u
	return fallback_gold


func _eco_pending_site() -> SagaUnit:
	for u in units:
		if is_instance_valid(u) and u.is_building and u.faction == SagaUnit.FACTION_LIANG \
				and u.is_constructing and u.hp > 0.0 and _eco_builders_on(u) == 0:
			return u
	return null


func _eco_builders_on(site: SagaUnit) -> int:
	var n := 0
	for u in units:
		if is_instance_valid(u) and u.is_worker and u.faction == SagaUnit.FACTION_LIANG and u.hp > 0.0 \
				and u._state == SagaUnit.ST_BUILD and u.position.distance_to(site.position) < 130.0:
			n += 1
	return n


func _eco_count_workers() -> int:
	var n := 0
	for u in units:
		if is_instance_valid(u) and u.is_worker and u.faction == SagaUnit.FACTION_LIANG and u.hp > 0.0:
			n += 1
	return n


func _eco_count_miners(kind: String) -> int:
	var n := 0
	for u in units:
		if is_instance_valid(u) and u.is_worker and u.faction == SagaUnit.FACTION_LIANG and u.hp > 0.0 \
				and is_instance_valid(u._gather_node) and u._gather_node.res_kind == kind:
			n += 1
	return n


func _eco_hero_count() -> int:
	var n := 0
	for u in units:
		if is_instance_valid(u) and u.is_hero and u.faction == SagaUnit.FACTION_LIANG and u.hp > 0.0 and not u.is_building:
			n += 1
	return n


## 升科技的英雄目标数：min(6, 英雄上限)；上限 0(不限)则按 6。
func _eco_hero_target() -> int:
	var hcap := int(level.hero_cap()) if (level != null and level.has_method("hero_cap")) else 0
	return mini(6, hcap) if hcap > 0 else 6


func _eco_army_count() -> int:
	var n := 0
	for u in units:
		if is_instance_valid(u) and u.faction == SagaUnit.FACTION_LIANG and not u.is_building \
				and not u.is_worker and not u.is_hero and not u.is_summon and u.hp > 0.0:
			n += 1
	return n


func _eco_in_queue(key: String) -> bool:
	for u in units:
		if is_instance_valid(u) and u.is_building and u.faction == SagaUnit.FACTION_LIANG and key in u._train_queue:
			return true
	return false


func _eco_first_building(key: String) -> SagaUnit:
	for u in units:
		if is_instance_valid(u) and u.key == key and u.faction == SagaUnit.FACTION_LIANG and u.hp > 0.0 and not u.is_constructing:
			return u
	return null


## 全托管·防御前线：新练的兵集结处。优先取我方前沿建筑(兵营/箭楼)形心并略向敌方推进；
## 没有前沿建筑则朝最近的来犯之敌推进；都没有就站在聚义厅前沿。
func _eco_frontline() -> Vector2:
	var base := main_base(SagaUnit.FACTION_LIANG)
	var hp: Vector2 = base.position if (base != null and is_instance_valid(base)) else map.cell_to_world(level.camera_start_cell())
	var sum := Vector2.ZERO
	var n := 0
	for u in units:
		if is_instance_valid(u) and u.faction == SagaUnit.FACTION_LIANG and u.is_building \
				and not u.is_constructing and (u.key == "barracks" or u.key == "arrow_tower"):
			sum += u.position
			n += 1
	if n > 0:
		var c: Vector2 = sum / float(n)
		var dir: Vector2 = c - hp
		return (c + dir.normalized() * 110.0) if dir.length() > 1.0 else c   # 站到前沿建筑「外面一点」
	var foe := _nearest_foe_pos(hp, SagaUnit.FACTION_LIANG)
	if foe != Vector2.INF:
		return hp.lerp(foe, 0.45)
	return hp


## 「前方」单位向量（聚义厅→敌军来向）：优先朝最近敌，无敌则朝战线方向，再无则默认东南。
## 塔的前推方向用它——保证塔阵正对敌军来路，而非朝着随机环放的兵营。O(n)，只在建造拍/无塔时调用。
func _eco_forward_dir() -> Vector2:
	var base := main_base(SagaUnit.FACTION_LIANG)
	var hp: Vector2 = base.position if (base != null and is_instance_valid(base)) else map.cell_to_world(level.camera_start_cell())
	var nf := _nearest_foe_pos(hp, SagaUnit.FACTION_LIANG)
	if nf != Vector2.INF:
		var d := nf - hp
		if d.length() > 1.0:
			return d.normalized()
	var fl := _eco_frontline()
	var fwd := fl - hp
	return fwd.normalized() if fwd.length() > 1.0 else Vector2(1, -1)


## 英雄 hold-line（依塔而战的锚点）：我方已建成前置塔群的质心，朝外(远离聚义厅)再推 1.5 格——
## 英雄站在塔阵稍前一点替塔扛线、依塔御敌。尚无塔时回退到塔的规划锚点(front anchor)。
## 只在「身边无敌该回防待命」时调用(见 _auto_micro_hero)，故 O(n) 扫描落在低战斗负载的拍，不进热路径。
## 分路防守：驻守战敌人固定从右侧三门来（level.threat_gates）。技能有施法距离后英雄不能再全挤
## 在「各塔平均位置」——另一路出兵时技能够不着还要慢慢走过去。这里给每条来路算一个前置锚点
## （基地→门约 1/3 处），托管英雄按稳定顺序轮流领路；自己那路暂时没敌人就去支援最热的一路。
func _eco_lanes() -> Array:
	if outposts:return outposts.positions(self)
	var gates: Array = level.threat_gates()
	if gates.is_empty():
		return []
	var base := main_base(SagaUnit.FACTION_LIANG)
	if base == null or not is_instance_valid(base):
		return []
	var out: Array = []
	for g in gates:
		var gw: Vector2 = map.cell_to_world(g)
		var p: Vector2 = base.position + (gw - base.position) * 0.35
		out.append(map.cell_to_world(map.nearest_open(map.world_to_cell(p))))
	return out


## 返回离 pos 最近的路线编号。路线锚点从基地向三个敌门展开，可同时用于敌军/守军/英雄归路。
func _eco_nearest_lane(pos: Vector2, lanes: Array) -> int:
	if lanes.is_empty():
		return -1
	var best := 0
	var bd := INF
	for i in range(lanes.size()):
		var d: float = pos.distance_squared_to(lanes[i])
		if d < bd:
			bd = d
			best = i
	return best


## 各路当前敌军数量（该路锚点是三路里离它最近的一路）。
func _eco_lane_threat(lanes: Array) -> Array:
	var th: Array = []
	th.resize(lanes.size())
	th.fill(0)
	for u in units:
		if not is_instance_valid(u) or u.faction != SagaUnit.FACTION_GUAN or u.is_building \
				or u.is_resource or u.garrisoned or u.story_outcome != "" or u.hp <= 0.0:
			continue
		var bi := outposts.route_index(self,u) if outposts else -1
		if bi<0 or bi>=lanes.size():bi=_eco_nearest_lane(u.position,lanes)
		if bi >= 0:
			th[bi] += 1
	return th


## 各路加权压力：普通兵=1、骑兵=1.25、攻城/战象=2.5、敌将=3。
## 数量仍是主因素，但少量高威胁单位不会被误判成“这路没事”。
func _eco_lane_pressure(lanes: Array) -> Array:
	var pressure: Array = []
	pressure.resize(lanes.size())
	pressure.fill(0.0)
	for u in units:
		if not is_instance_valid(u) or u.faction != SagaUnit.FACTION_GUAN or u.is_building \
				or u.is_resource or u.garrisoned or u.story_outcome != "" or u.is_captive or u.hp <= 0.0:
			continue
		var w := 1.0
		if u.is_hero:
			w = 3.0
		elif String(u.key).begins_with("siege") or u.key == "war_elephant":
			w = 2.5
		elif u.is_cavalry:
			w = 1.25
		var li := outposts.route_index(self,u) if outposts else -1
		if li<0 or li>=lanes.size():li=_eco_nearest_lane(u.position,lanes)
		if li >= 0:
			pressure[li] = float(pressure[li]) + w
	return pressure


## 路线上已存在、不会参与本轮英雄调度的守备力量。工人不算；普通兵=1、塔=2.5、手操英雄=3。
## 全托管英雄不在这里重复计数，稍后由分配器按每人 3 点防守量逐个填入。
func _eco_lane_cover(lanes: Array) -> Array:
	var cover: Array = []
	cover.resize(lanes.size())
	cover.fill(0.0)
	for u in units:
		if not is_instance_valid(u) or u.faction != SagaUnit.FACTION_LIANG or u.hp <= 0.0 \
				or u.is_resource or u.is_worker or u.garrisoned or u.story_outcome != "":
			continue
		var w := 1.0
		if u.is_building:
			if u.is_constructing or u.atk <= 0.0:
				continue
			w = 2.5
		elif u.is_hero:
			if u.auto_micro and not u.manual_order_active and u.manual_order_t <= 0.0:
				continue
			w = 3.0
		var li := _eco_nearest_lane(u.position, lanes)
		if li >= 0:
			cover[li] = float(cover[li]) + w
	return cover


func _eco_lane_heroes() -> Array:
	var heroes: Array = []
	for h in units:
		if is_instance_valid(h) and h.faction == SagaUnit.FACTION_LIANG and h.is_hero and h.hp > 0.0 \
				and h.auto_micro and not h.manual_order_active and h.manual_order_t <= 0.0:
			heroes.append(h)
	heroes.sort_custom(func(a, b): return a.entity_id < b.entity_id)
	return heroes


const ECO_LANE_HERO_COVER := 3.0


## 纯分配器：无敌时均匀站三路；有敌时每次把下一名英雄投向
## pressure / (现有守军 + 已派英雄) 最大的一路。多路同时来敌会自然分兵，守军已足的路不再堆人。
func _eco_lane_allocate(pressure: Array, cover: Array, hero_count: int) -> Array:
	var out: Array = []
	out.resize(maxi(0, hero_count))
	out.fill(-1)
	var lane_n := pressure.size()
	if lane_n <= 0 or hero_count <= 0:
		return out
	var total := 0.0
	for p in pressure:
		total += maxf(0.0, float(p))
	if total <= 0.0:
		for hi in range(hero_count):
			out[hi] = hi % lane_n
		return out
	var assigned: Array = []
	assigned.resize(lane_n)
	assigned.fill(0)
	var hi := 0
	# 先给“有敌且现有守军压不住”的每一路至少一名英雄。敌军再多，也不能把另一条漏兵路线完全放空。
	var uncovered: Array = []
	for li in range(lane_n):
		var fixed_cover := float(cover[li]) if li < cover.size() else 0.0
		if float(pressure[li]) > maxf(0.0, fixed_cover):
			uncovered.append(li)
	while hi < hero_count and not uncovered.is_empty():
		var pick := int(uncovered[0])
		var pick_score := -INF
		for li in uncovered:
			var fixed_cover := float(cover[int(li)]) if int(li) < cover.size() else 0.0
			var score := float(pressure[int(li)]) / maxf(1.0, fixed_cover)
			if score > pick_score:
				pick_score = score
				pick = int(li)
		out[hi] = pick
		assigned[pick] = 1
		uncovered.erase(pick)
		hi += 1
	# 剩余英雄继续投向压力/防守量最高的一路。
	for slot_i in range(hi, hero_count):
		var best := -1
		var best_score := -INF
		for li in range(lane_n):
			var p := maxf(0.0, float(pressure[li]))
			if p <= 0.0:
				continue
			var fixed_cover := float(cover[li]) if li < cover.size() else 0.0
			var defence := maxf(1.0, fixed_cover + float(assigned[li]) * ECO_LANE_HERO_COVER)
			var score := p / defence
			if score > best_score:
				best_score = score
				best = li
		if best < 0:
			best = slot_i % lane_n
		out[slot_i] = best
		assigned[best] = int(assigned[best]) + 1
	return out


## 把分配器给出的各路“名额”映射到具体英雄：优先保留已经在该路的人，只调走超额者，减少横跳换线。
func _eco_lane_assignments(lanes: Array, heroes: Array, pressure: Array, cover: Array) -> Dictionary:
	var slots := _eco_lane_allocate(pressure, cover, heroes.size())
	var need: Array = []
	need.resize(lanes.size())
	need.fill(0)
	for li in slots:
		if int(li) >= 0:
			need[int(li)] = int(need[int(li)]) + 1
	var result := {}
	var open: Array = heroes.duplicate()
	# 先保留本来就在该路的英雄（离该路锚点近者优先）。
	for li in range(lanes.size()):
		var stay: Array = []
		for h in open:
			if _eco_nearest_lane(h.position, lanes) == li:
				stay.append(h)
		stay.sort_custom(func(a, b): return a.position.distance_squared_to(lanes[li]) < b.position.distance_squared_to(lanes[li]))
		for si in range(mini(int(need[li]), stay.size())):
			var h: SagaUnit = stay[si]
			result[h.entity_id] = li
			open.erase(h)
			need[li] = int(need[li]) - 1
	# 剩余英雄按到尚缺路线的距离补位，跨路人数保持最少。
	for h in open:
		var best := -1
		var bd := INF
		for li in range(lanes.size()):
			if int(need[li]) <= 0:
				continue
			var d: float = h.position.distance_squared_to(lanes[li])
			if d < bd:
				bd = d
				best = li
		if best < 0:
			best = _eco_nearest_lane(h.position, lanes)
		result[h.entity_id] = best
		if best >= 0:
			need[best] = maxi(0, int(need[best]) - 1)
	return result


## 同一个 AI 决策周期只扫描一次全场敌军/守军，所有英雄共享同一份路线计划。
## 最多延迟 AI_TICK 帧（约 0.27 秒）响应新波次，和英雄本身的决策节流一致。
func _eco_lane_runtime_state() -> Dictionary:
	var bucket := int(_run_cache_frame() / maxi(1, AI_TICK))
	if _eco_lane_cache_bucket == bucket and not _eco_lane_cache.is_empty():
		return _eco_lane_cache
	var lanes := _eco_lanes()
	var pressure: Array = _eco_lane_pressure(lanes) if not lanes.is_empty() else []
	var heroes := _eco_lane_heroes()
	var assignments := _eco_lane_assignments(lanes, heroes, pressure, _eco_lane_cover(lanes)) \
			if not lanes.is_empty() else {}
	_eco_lane_cache_bucket = bucket
	_eco_lane_cache = {"lanes": lanes, "pressure": pressure, "heroes": heroes, "assignments": assignments}
	return _eco_lane_cache


func _eco_hold_line() -> Vector2:
	var base := main_base(SagaUnit.FACTION_LIANG)
	var hp: Vector2 = base.position if (base != null and is_instance_valid(base)) else map.cell_to_world(level.camera_start_cell())
	var sum := Vector2.ZERO
	var n := 0
	for u in units:
		if is_instance_valid(u) and u.faction == SagaUnit.FACTION_LIANG and u.is_building \
				and not u.is_constructing and u.hp > 0.0 \
				and (u.key == "arrow_tower" or u.key == "caltrop_tower" \
					or u.key == "thunder_tower" or u.key == "altar_tower"):
			sum += u.position
			n += 1
	if n > 0:
		var c: Vector2 = sum / float(n)
		var out := c - hp
		out = out.normalized() if out.length() > 1.0 else Vector2(1, -1)
		return c + out * (1.5 * float(GameMap.CELL))
	return map.cell_to_world(_eco_anchor("front"))


## 队列最短的可训练兵营（多兵营并行出兵，研究中/研究保留的建筑不参与）。
func _eco_idle_barracks(reserved := {}) -> SagaUnit:
	var best: SagaUnit = null
	var bq := 999
	for u in units:
		if is_instance_valid(u) and u.key == "barracks" and u.faction == SagaUnit.FACTION_LIANG \
				and u.hp > 0.0 and not u.is_constructing and u._research_key == "" \
				and not reserved.has(u.entity_id) and u._train_queue.size() < bq:
			bq = u._train_queue.size()
			best = u
	return best


## 各兵营队列里已排的常备兵总数（避免排超过军队上限）。
func _eco_queued_army() -> int:
	var n := 0
	for u in units:
		if is_instance_valid(u) and u.key == "barracks" and u.faction == SagaUnit.FACTION_LIANG:
			n += u._train_queue.size()
	return n


## 兵营出兵：弓手/长枪/刀手/马军里挑一个能负担的（偏好弓+枪，远程+克骑兵）。
func _eco_pick_soldier() -> String:
	for sk in ["liang_gong", "liang_qiang", "liang_dao", "liang_ma"]:
		var d: Dictionary = _defs.get(sk, {})
		if d.is_empty() or int(d.get("min_age", 1)) > current_age:
			continue
		if can_afford(int(d.get("cost_gold", 0)), int(d.get("cost_wood", 0))):
			return sk
	return "liang_dao"


## 自动训练前置检查：复用正式下单校验，再叠加科技预算；不会再漏掉「建筑正在研究」。
func _eco_can_train(key: String, bld: SagaUnit, tech_reserve := {}) -> bool:
	if _train_block_reason(bld, key) != "":
		return false
	var d: Dictionary = _defs.get(key, {})
	return _eco_can_spend_after_tech(int(d.get("cost_gold", 0)), int(d.get("cost_wood", 0)), tech_reserve)


## 地面斑驳光影：生成一张柔和径向贴图，在地图范围内确定性地撒若干「亮斑/暗斑」（云隙光）。
func _init_fog() -> void:
	var n := map.w * map.h
	_vision = PackedByteArray()
	_vision.resize(n)               # 默认 0=未探索
	_sight_now = PackedByteArray()
	_sight_now.resize(n)
	_reveal_t = PackedFloat32Array()
	_reveal_t.resize(n)
	_vision_img = Image.create(map.w, map.h, false, Image.FORMAT_RGBA8)
	_vision_img.fill(Color(0, 0, 0, 1.0))
	_fog_tex = ImageTexture.create_from_image(_vision_img)
	_fog_layer = FogLayer.new()
	_fog_layer.z_index = 3600   # 迷雾盖住单位(z≤3400)与特效(3500)，维持原层序
	_fog_layer.tex = _fog_tex
	_fog_layer.ws = Vector2(map.w * GameMap.CELL, map.h * GameMap.CELL)
	world.add_child(_fog_layer)   # 在 units/fx 之后 → 盖住迷雾中的敌人


# 「当前可见」：只认单位真实视野或技能临时侦察。决定敌军显示、点击和锁定。
func is_visible_world(p: Vector2) -> bool:
	if not fog:
		return true
	var c := map.world_to_cell(p)
	if c.x < 0 or c.y < 0 or c.x >= map.w or c.y >= map.h:
		return false
	var i := c.y * map.w + c.x
	return _sight_now[i] == 1 or _reveal_t[i] > 0.0


# 出生帧专用的即时视野判定：不读取最多落后 FOG_STEP 的 _sight_now，直接按当前友军格位计算。
# 只在生成官军时调用，避免把全单位扫描放进逐帧索敌热路径。
func _spawn_observers() -> Array[Vector3i]:
	var eyes:Array[Vector3i]=[]
	for u in units:
		if not is_instance_valid(u) or u.faction != SagaUnit.FACTION_LIANG or u.hp <= 0.0 \
				or u.is_resource or u.garrisoned or u.story_outcome != "":
			continue
		var uc := map.world_to_cell(u.position)
		var r := int(u.setup_def.get("sight", 10 if u.is_building else 8))
		eyes.append(Vector3i(uc.x,uc.y,r))
	return eyes


func _has_live_sight_at(p: Vector2, observers: Array[Vector3i] = []) -> bool:
	if not fog:
		return true
	var c := map.world_to_cell(p)
	if c.x < 0 or c.y < 0 or c.x >= map.w or c.y >= map.h:
		return false
	var idx := c.y * map.w + c.x
	if not _reveal_t.is_empty() and _reveal_t[idx] > 0.0:
		return true
	if observers.is_empty():observers=_spawn_observers()
	for eye: Vector3i in observers:
		var dx := c.x - eye.x
		var dy := c.y - eye.y
		if dx * dx + dy * dy <= eye.z * eye.z:
			return true
	return false


# 地面明亮与实时可见严格同义；失去视野后立即转为已探索阴影。
func is_lit_world(p: Vector2) -> bool:
	if not fog:
		return true
	var c := map.world_to_cell(p)
	if c.x < 0 or c.y < 0 or c.x >= map.w or c.y >= map.h:
		return false
	return _vision[c.y * map.w + c.x] == 2


# 「已探索」：曾照亮过（_vision != 0）。决定敌方建筑是否留在阴影里（记忆迷雾）。
func is_explored_world(p: Vector2) -> bool:
	if not fog:
		return true
	var c := map.world_to_cell(p)
	if c.x < 0 or c.y < 0 or c.x >= map.w or c.y >= map.h:
		return false
	return _vision[c.y * map.w + c.x] != 0


func target_visible_to(observer: SagaUnit, target: SagaUnit) -> bool:
	if target == null or not is_instance_valid(target) or target._invis_t > 0.0:
		return false
	# 战争迷雾是玩家情报规则；官军 AI 不读取玩家的视野缓存。
	if fog and observer != null and observer.faction == SagaUnit.FACTION_LIANG and target.faction == SagaUnit.FACTION_GUAN:
		if is_visible_world(target.position):
			return true
		# 视野纹理约 0.18 秒刷新一次；逻辑索敌用观察者距离即时补判，避免敌人贴脸后还短暂无敌。
		var sight := float(observer.setup_def.get("sight", 10 if observer.is_building else 8)) * GameMap.CELL
		return observer.position.distance_to(target.position) <= sight
	return true


func _fog_pass(delta: float) -> void:
	_fog_t -= delta
	if _fog_t > 0.0:
		return
	var step := FOG_STEP - _fog_t               # 距上次 pass 的实际秒数（用于临时侦察倒计时）
	_fog_t = FOG_STEP
	var n := _vision.size()
	# 1) 计算本次真正在视野内的格（_sight_now）
	_refresh_sight_mask()
	# 2) 逻辑和贴图同拍更新；读取实际像素以覆盖临时侦察与旧档的图、值差异。
	var pixels := _vision_img.get_data()
	var changed := false
	# 仅当读回的像素、探索与倒计时都仍是上一拍的结果，才略过前后均不明亮的区域。
	# 每次刷新结束时，尚有侦察时长的格必为 2。新侦察、换图和旧档差异均触发全量核对。
	var clean := pixels == _fog_clean_pixels and _vision == _fog_clean_vision and _reveal_t == _fog_clean_timers
	var cursor := 0
	var previous := -1
	var current := -1
	while cursor < n:
		var stop := n
		if clean:
			# find 从上一段末尾开始，两个游标都只向前。连续处理一小段，避免逐格搜索。
			if previous < cursor:
				previous = _vision.find(2, cursor)
				if previous < 0:previous = n
			if current < cursor:
				current = _sight_now.find(1, cursor)
				if current < 0:current = n
			cursor = mini(previous, current)
			stop = mini(cursor + 64, n)
		for i in range(cursor, stop):
			if _reveal_t[i] > 0.0:
				_reveal_t[i] = maxf(0.0, _reveal_t[i] - step)
			var state := 2 if _sight_now[i] == 1 or _reveal_t[i] > 0.0 else mini(_vision[i], 1)
			_vision[i] = state
			var alpha := 0 if state == 2 else (127 if state == 1 else 255)
			var offset := i * 4 + 3
			if pixels[offset] != alpha:
				pixels[offset] = alpha
				changed = true
		cursor = stop
	_fog_clean_pixels = pixels
	_fog_clean_vision = _vision.duplicate()
	_fog_clean_timers = _reveal_t.duplicate()
	# 3) 复用已有纹理句柄。画面没有变化时免上传。
	if changed:
		_vision_img.set_data(map.w, map.h, false, Image.FORMAT_RGBA8, pixels)
		_fog_tex.update(_vision_img)
	# 4) 迷雾中的敌人：普通单位仅「明亮」时显示；建筑一旦探明便留在阴影里（记忆迷雾）。
	#    fog 层绘制在 units 之后、已探索格罩 0.5 黑 → 保留的建筑自然呈半暗阴影轮廓，
	#    玩家始终知道开过图处官军大营/箭楼/兵营的位置。
	for candidate in units:
		if not is_instance_valid(candidate): continue
		var u: SagaUnit = candidate
		if u.faction == SagaUnit.FACTION_GUAN:
			if u.is_building:
				u.fog_visible = is_explored_world(u.position)
			else:
				u.fog_visible = is_visible_world(u.position)
			var reveal_now: bool = u.fog_visible and not u.garrisoned and u.story_outcome != "embarked" and u.story_outcome != "retreated" and unit_visual_active(u.position)
			if reveal_now and not u.visible:
				u.queue_redraw()   # 屏外/迷雾期间状态可能已结束，重新入画时丢弃旧绘制命令。
			if u.visible != reveal_now:
				u.visible = reveal_now


## 临时照亮一片区域（技能落点等）：把范围内格设为「明亮」并给驻留时长，_fog_pass 会自然延时再退阴影。
## 仅 fog 模式生效；不在任何单位视野内时，dur 秒后自动淡回阴影。
func _reveal_fog_at(center: Vector2, radius_px: float, dur := 6.0) -> void:
	if not fog or _vision.is_empty():
		return
	var c := map.world_to_cell(center)
	var r := maxi(1, int(ceil(radius_px / float(GameMap.CELL))))
	var r2 := r * r
	for y in range(maxi(c.y-r,0),mini(c.y+r+1,map.h)):
		var dy:=y-c.y
		for x in range(maxi(c.x-r,0),mini(c.x+r+1,map.w)):
			var dx:=x-c.x
			if dx*dx+dy*dy>r2:continue
			var idx := y * map.w + x
			_vision[idx] = 2
			_reveal_t[idx] = maxf(_reveal_t[idx], dur)


func _refresh_sight_mask() -> void:
	_sight_now.fill(0)
	var stride := _sight_now.size()
	var runs := PackedInt64Array()
	for candidate in units:
		# 资源和驻军不另供视野；驻军建筑自身提供视野。
		if not is_instance_valid(candidate): continue
		var u: SagaUnit = candidate
		if u.faction != SagaUnit.FACTION_LIANG or u.hp <= 0.0 or u.is_resource or u.garrisoned or not u.story_outcome.is_empty():
			continue
		var radius := int(u.setup_def.get("sight", 10 if u.is_building else 8))
		_append_sight_runs(runs, stride, map.world_to_cell(u.position), radius)
	_mark_sight_runs(runs, stride)


func _append_sight_runs(runs: PackedInt64Array, stride: int, center: Vector2i, radius: int) -> void:
	var radius_sq := radius * radius
	for y in range(maxi(0, center.y - radius), mini(map.h - 1, center.y + radius) + 1):
		var dy := y - center.y
		var span := int(sqrt(float(radius_sq - dy * dy)))
		var row := y * map.w
		var first := row + maxi(0, center.x - span)
		var last := row + mini(map.w - 1, center.x + span)
		# Encode inclusive endpoints so the packed array sorts by start index.
		runs.append(first * stride + last)


func _mark_sight_runs(runs: PackedInt64Array, stride: int) -> void:
	if runs.is_empty():
		return
	runs.sort()
	var pending_first := 0
	var pending_last := -1
	for encoded in runs:
		@warning_ignore("integer_division")
		var first := encoded / stride
		var last := encoded % stride
		if first > pending_last + 1:
			for index in range(pending_first, pending_last + 1):
				_sight_now[index] = 1
			pending_first = first
			pending_last = last
		else:
			pending_last = maxi(pending_last, last)
	for index in range(pending_first, pending_last + 1):
		_sight_now[index] = 1


func _decay_lit(delta: float) -> void:
	if lit_cells.is_empty():
		return
	var dead: Array = []
	for c in lit_cells:
		lit_cells[c] -= delta
		if lit_cells[c] <= 0.0:
			dead.append(c)
	for c in dead:
		lit_cells.erase(c)
	overlay.queue_redraw()


func _end(victory: bool, line: String) -> void:
	if phase == Phase.END:
		return
	phase = Phase.END
	Music.finish_battle(get_instance_id(), victory)
	_disarm_amove()
	_disarm_patrol()
	_disarm_ability()
	_disarm_item()
	_complete_end(victory,line)
func _complete_end(victory: bool, line: String) -> void:
	var camp = get_node_or_null("/root/Campaign")
	var campaign_result: Dictionary = {}
	if mission != null:
		# Freeze the same-run goal states before persistence, metrics, callbacks or
		# settlement UI can observe or mutate them.
		campaign_result = mission.result_snapshot(victory)
	elif level.has_method("defense_report"):
		campaign_result.defense=level.defense_report(self)
	var official_campaign: bool = _official_context.get("mode") == "campaign"
	if camp!=null and victory and official_campaign:
		var saved:Dictionary=camp.on_level_won(campaign_result,_official_context)
		campaign_result.new_story_seal=saved.get("new_story_seal",false)
	outcome=campaign_result.duplicate(true)
	won=victory
	session_over.emit(victory,outcome)
	var frozen_result: Dictionary = campaign_result.duplicate(true)
	var saved_rows: Array = []
	var debrief_rows: Array[Dictionary] = []
	var saved_heroes := {"track_combat": track_hero_combat_stats,
		"kills": hero_kills.duplicate(true), "combat": hero_combat_stats.duplicate(true)}
	var has_mission: bool = mission != null
	if mission != null:
		mission.finish_metrics(victory)
		saved_rows = mission.report.duplicate()
		if official_campaign and level.has_method("campaign_final_log"):
			saved_rows = level.campaign_final_log(mission)
		debrief_rows = level.campaign_debrief(mission)
		mission._panel.hide()
	var render_report: Callable = func() -> String:
		return _end_report_text(frozen_result, saved_rows, saved_heroes, has_mission, debrief_rows)
	var report: String = render_report.call()
	hud.show_end(victory, line, kills, mission != null and camp != null and victory and camp.has_next(), report, frozen_result, render_report)
func _end_report_text(result: Dictionary, rows: Array, heroes: Dictionary, has_mission: bool,
		debrief_rows: Array[Dictionary] = []) -> String:
	var hero_report := _hero_end_tally(heroes)
	if result.has("defense"):
		var defense_report:=preload("res://chronicle/defense/returns.gd").format_report(result.defense)
		return defense_report+("\n\n"+hero_report if not hero_report.is_empty() else "")
	if not has_mission:
		return hero_report
	var report_sections: Array[String] = [mission.result_report(result)]
	if _official_context.get("mode") == "campaign":
		report_sections.append_array(preload("res://chronicle/core/campaign_support.gd").victory_lines(String(_official_context.level_id), result))
	if not debrief_rows.is_empty():
		var debrief: Array[String] = [Localize.text("本局战果")]
		for row in debrief_rows:
			var line := Localize.format_text(row.source, row.args) if row.has("args") else Localize.text(row.source)
			debrief.append(line)
		report_sections.append("\n".join(debrief))
	var translated_rows: Array[String] = []
	for row: String in rows:
		# Each authored log entry retains its existing source/provenance lookup.
		# Never guess translations for a concatenated multiline report.
		translated_rows.append(Localize.current_text(row))
	if not translated_rows.is_empty(): report_sections.append("\n".join(translated_rows))
	if hero_report != "": report_sections.append(hero_report)
	return Localize.text("任务战报\n") + "\n".join(report_sections)


## 战后按英雄歼敌排行（多→少），用于结算面板「各路好汉战功」
func _hero_kill_tally(snapshot: Dictionary = {}) -> String:
	var arr: Array = snapshot.get("kills", hero_kills).values()
	arr.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["n"]) > int(b["n"]))
	var parts: Array = []
	for r in arr:
		if int(r["n"]) > 0:
			parts.append(Localize.format_text("%s 斩 %d", [r["name"], int(r["n"])]))
	return "    ".join(parts)


## 驻守战结算展示完整英雄战绩；其他模式保持原有击杀摘要。
func _hero_end_tally(snapshot: Dictionary = {}) -> String:
	if not bool(snapshot.get("track_combat", track_hero_combat_stats)):
		return _hero_kill_tally(snapshot)
	var arr: Array = snapshot.get("combat", hero_combat_stats).values()
	arr.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ak := int(a.get("kills", 0))
		var bk := int(b.get("kills", 0))
		if ak != bk:
			return ak > bk
		return float(a.get("damage", 0.0)) > float(b.get("damage", 0.0)))
	var parts: Array = []
	for r in arr:
		var hero_key := String(r.get("key", ""))
		var block := Localize.format_text("%s　击杀 %d　伤害 %s　承伤 %s　治疗 %s", [
			String(r.get("name", Localize.text("好汉"))), int(r.get("kills", 0)),
			_format_end_combat_stat(float(r.get("damage", 0.0))),
			_format_end_combat_stat(float(r.get("taken", 0.0))),
			_format_end_combat_stat(float(r.get("healing", 0.0)))])
		var skill_damage: Dictionary = r.get("skill_damage", {})
		var active_ids := _active_ability_ids_for_hero(hero_key)
		for entry in active_ids:
			var aid := String(entry.get("id", ""))
			var slot_i := int(entry.get("slot", 0))
			var slot_name: String = String(["Q", "W", "E", "R"][slot_i]) if slot_i < 4 else str(slot_i + 1)
			block += "\n　%s %s　%s" % [slot_name, Localize.text(String(_abilities[aid].get("name", aid))),
				_format_end_combat_stat(float(skill_damage.get(aid, 0.0)))]
		var item_stats: Dictionary = r.get("item_stats", {})
		var item_ids: Array = item_stats.keys()
		item_ids.sort()
		for item_id_v in item_ids:
			var item_id := String(item_id_v)
			var ir: Dictionary = item_stats[item_id]
			var item_name := String(ir.get("name", item_def(item_id).get("name", item_id)))
			block += Localize.format_text("\n　物品 %s　伤害 %s　治疗 %s　击杀 %d", [item_name,
				_format_end_combat_stat(float(ir.get("damage", 0.0))),
				_format_end_combat_stat(float(ir.get("healing", 0.0))), int(ir.get("kills", 0))])
		parts.append(block)
	return "\n\n".join(parts)


func _format_end_combat_stat(value: float) -> String:
	var safe := maxf(0.0, value)
	if safe >= 1000000.0:
		return "%.1fM" % (floorf(safe / 100000.0 + 0.5) / 10.0)
	if safe >= 1000.0:
		return "%.1fk" % (floorf(safe / 100.0 + 0.5) / 10.0)
	return str(int(round(safe)))


## 驻守战英雄实时统计。伤害在 SagaUnit.take_damage 减伤/护盾结算后按实际值增量回填，
## 治疗只记实际恢复生命（过量治疗不计）；
## 没有逐帧遍历；召唤物/幻象通过 stat_owner_key 归到召唤英雄。
# The snapshot installs the existing roster after _ready, including dead heroes.
func _prepare_report_icons()->void:
	if not is_inside_tree():return
	for key in hero_combat_stats:
		Art.prime_report(key,_active_ability_ids_for_hero(key))


func _ensure_hero_combat_stat(hero_key: String, hero_name: String) -> Dictionary:
	if not hero_combat_stats.has(hero_key):Art.prime_report(hero_key,_active_ability_ids_for_hero(hero_key))
	var rec: Dictionary = hero_combat_stats.get(hero_key, {
		"name": hero_name, "key": hero_key, "damage": 0.0, "taken": 0.0, "healing": 0.0,
		"kills": 0, "skill_damage": {}, "item_stats": {}})
	if not rec.has("healing"):
		rec["healing"] = 0.0
	if not rec.has("key"):
		rec["key"] = hero_key
	if not rec.has("skill_damage"):
		rec["skill_damage"] = {}
	if not rec.has("item_stats"):
		rec["item_stats"] = {}
	if String(rec.get("name", "")) == "":
		rec["name"] = hero_name
	hero_combat_stats[hero_key] = rec
	return rec


func _hero_stat_attacker_key(attacker: SagaUnit) -> String:
	if attacker == null or not is_instance_valid(attacker) or attacker.faction != SagaUnit.FACTION_LIANG:
		return ""
	if attacker.is_hero:
		return attacker.key
	return attacker.stat_owner_key


func record_hero_combat_damage(victim: SagaUnit, attacker: SagaUnit, amount: float,
		damage_ability_id := "") -> void:
	if not track_hero_combat_stats or amount <= 0.0:
		return
	var attacker_key := _hero_stat_attacker_key(attacker)
	if attacker_key == "" and _is_active_ability(damage_ability_id):
		attacker_key = _hero_key_for_ability(damage_ability_id)
	if attacker_key != "" and victim != null and is_instance_valid(victim) \
			and victim.faction == SagaUnit.FACTION_GUAN:
		var attacker_name := String(_defs.get(attacker_key, {}).get("name", attacker_key))
		if attacker != null and is_instance_valid(attacker) and attacker.is_hero:
			attacker_name = attacker.display_name
		var dealt := _ensure_hero_combat_stat(attacker_key, attacker_name)
		dealt["damage"] = float(dealt["damage"]) + amount
		if _is_active_ability_for_hero(damage_ability_id, attacker_key):
			var skill_damage: Dictionary = dealt.get("skill_damage", {})
			skill_damage[damage_ability_id] = float(skill_damage.get(damage_ability_id, 0.0)) + amount
			dealt["skill_damage"] = skill_damage
		if String(damage_ability_id).begins_with("item:"):
			var item_id := String(damage_ability_id).trim_prefix("item:")
			var item_stats: Dictionary = dealt.get("item_stats", {})
			var item_rec: Dictionary = item_stats.get(item_id, _new_item_stat(item_id))
			item_rec["damage"] = float(item_rec.get("damage", 0.0)) + amount
			item_stats[item_id] = item_rec
			dealt["item_stats"] = item_stats
		hero_combat_stats[attacker_key] = dealt
	if victim != null and is_instance_valid(victim) and victim.is_hero \
			and victim.faction == SagaUnit.FACTION_LIANG:
		var received := _ensure_hero_combat_stat(victim.key, victim.display_name)
		received["taken"] = float(received["taken"]) + amount
		hero_combat_stats[victim.key] = received


## 仅增加己方英雄承伤，不增加敌方/己方输出：用于记录李逵 Q 减免、W 物免真正拦下的伤害。
func record_hero_combat_mitigation(victim: SagaUnit, amount: float) -> void:
	if not track_hero_combat_stats or amount <= 0.0 or victim == null or not is_instance_valid(victim):
		return
	if not victim.is_hero or victim.faction != SagaUnit.FACTION_LIANG:
		return
	var received := _ensure_hero_combat_stat(victim.key, victim.display_name)
	received["taken"] = float(received["taken"]) + amount
	hero_combat_stats[victim.key] = received


## 记录己方英雄（含归属该英雄的召唤物）对己方活体单位造成的实际有效治疗。
func record_hero_combat_healing(target: SagaUnit, healer: SagaUnit, amount: float, source_id := "") -> void:
	if not track_hero_combat_stats or amount <= 0.0 or target == null or not is_instance_valid(target):
		return
	if target.faction != SagaUnit.FACTION_LIANG or target.is_building or target.is_resource:
		return
	var healer_key := _hero_stat_attacker_key(healer)
	if healer_key == "":
		return
	var healer_name := healer.display_name if healer.is_hero \
			else String(_defs.get(healer_key, {}).get("name", healer_key))
	var rec := _ensure_hero_combat_stat(healer_key, healer_name)
	rec["healing"] = float(rec.get("healing", 0.0)) + amount
	if String(source_id).begins_with("item:"):
		var item_id := String(source_id).trim_prefix("item:")
		var item_stats: Dictionary = rec.get("item_stats", {})
		var item_rec: Dictionary = item_stats.get(item_id, _new_item_stat(item_id))
		item_rec["healing"] = float(item_rec.get("healing", 0.0)) + amount
		item_stats[item_id] = item_rec
		rec["item_stats"] = item_stats
	hero_combat_stats[healer_key] = rec


func _new_item_stat(item_id: String) -> Dictionary:
	return {"name": String(item_def(item_id).get("name", item_id)), "damage": 0.0,
		"healing": 0.0, "kills": 0}


func record_item_kill(attacker: SagaUnit, item_id: String) -> void:
	if not track_hero_combat_stats or attacker == null or not is_instance_valid(attacker) or item_id == "":
		return
	var hero_key := _hero_stat_attacker_key(attacker)
	if hero_key == "":
		return
	var hero_name := attacker.display_name if attacker.is_hero \
		else String(_defs.get(hero_key, {}).get("name", hero_key))
	var rec := _ensure_hero_combat_stat(hero_key, hero_name)
	var item_stats: Dictionary = rec.get("item_stats", {})
	var item_rec: Dictionary = item_stats.get(item_id, _new_item_stat(item_id))
	item_rec["kills"] = int(item_rec.get("kills", 0)) + 1
	item_stats[item_id] = item_rec
	rec["item_stats"] = item_stats
	hero_combat_stats[hero_key] = rec


func hero_combat_stat(hero_key: String) -> Dictionary:
	return hero_combat_stats.get(hero_key, {
		"damage": 0.0, "taken": 0.0, "healing": 0.0, "kills": 0,
		"skill_damage": {}, "item_stats": {}})


## 纯被动默认不进入结算技能栏；混合主动技能，或显式声明 stats_damage 的伤害型被动除外。
## stats_damage 只开放技能栏位；具体哪些伤害归入该技能，仍由命中处传入 ability_id 决定。
func _is_active_ability(aid: String) -> bool:
	if _active_ability_cache.has(aid):
		return bool(_active_ability_cache[aid])
	if aid == "" or not _abilities.has(aid):
		_active_ability_cache[aid] = false
		return false
	var ad: Dictionary = _abilities[aid]
	var active := not bool(ad.get("passive", false)) \
			or (ad.get("effect", {}) as Dictionary).has("active_kind") \
			or bool(ad.get("stats_damage", false))
	_active_ability_cache[aid] = active
	return active


func _is_active_ability_for_hero(aid: String, hero_key: String) -> bool:
	var cache_key := hero_key + "|" + aid
	if _hero_active_ability_cache.has(cache_key):
		return bool(_hero_active_ability_cache[cache_key])
	var matches := false
	if _is_active_ability(aid) and hero_key != "" and _defs.has(hero_key):
		var def: Dictionary = _defs[hero_key]
		var ids: Array = def.get("abilities", [])
		matches = (aid in ids) if not ids.is_empty() else String(def.get("ability", "")) == aid
	_hero_active_ability_cache[cache_key] = matches
	return matches


func _hero_key_for_ability(aid: String) -> String:
	if _ability_owner_cache.has(aid):
		return String(_ability_owner_cache[aid])
	for hero_key_v in _defs:
		var hero_key := String(hero_key_v)
		var def: Dictionary = _defs[hero_key]
		if not bool(def.get("hero", false)):
			continue
		var ids: Array = def.get("abilities", [])
		if aid in ids or (ids.is_empty() and String(def.get("ability", "")) == aid):
			_ability_owner_cache[aid] = hero_key
			return hero_key
	_ability_owner_cache[aid] = ""
	return ""


func _active_ability_ids_for_hero(hero_key: String) -> Array:
	var result: Array = []
	if hero_key == "" or not _defs.has(hero_key):
		return result
	var def: Dictionary = _defs[hero_key]
	var ids: Array = def.get("abilities", [])
	if ids.is_empty() and String(def.get("ability", "")) != "":
		ids = [String(def["ability"])]
	for slot_i in ids.size():
		var aid_v = ids[slot_i]
		var aid := String(aid_v)
		if _is_active_ability(aid):
			result.append({"id": aid, "slot": slot_i})
	return result


## ---------- 全局逐帧效果 ----------

func _aura_pass() -> void:
	var holders: Array[SagaUnit] = []
	for u_v in units:
		var u: SagaUnit = u_v
		u.buff_atk = 1.0
		u.buff_speed = 1.0
		u.aura_slow = 1.0
		u.slow_aura_r = 0.0
		if (u.is_hero or not u.aura.is_empty()) and u.hp > 0.0 and not u.garrisoned and u.story_outcome.is_empty():
			holders.append(u)
	var use_grid := not _grid.is_empty()
	var inv_cell := 1.0 / GRID_CELL
	for h in holders:
		var hpos: Vector2 = h.position
		var hfac: int = h.faction
		# 友方增益光环（攻/速）——直接遍历阵营机动桶，免去 units_near 数组拷贝与开方
		if not h.aura.is_empty():
			var ar: float = h.aura_radius
			var ar2: float = ar * ar
			var apow: float = h.aura_power
			var is_atk: bool = h.aura == "atk"
			var is_spd: bool = h.aura == "speed"
			if is_atk or is_spd:
				if use_grid:
					var fgrid: Dictionary = _body_grid_liang if hfac == SagaUnit.FACTION_LIANG else _body_grid_guan
					if not fgrid.is_empty():
						var rr := ceili(ar * inv_cell)
						var cx := floori(hpos.x * inv_cell)
						var cy := floori(hpos.y * inv_cell)
						var span := 2 * rr + 1
						if fgrid.size() < span * span:
							for cell: Vector2i in fgrid:
								if absi(cell.x - cx) > rr or absi(cell.y - cy) > rr:
									continue
								for v_v in fgrid[cell]:
									var v: SagaUnit = v_v
									if v == h or v.faction != hfac or v.hp <= 0.0 or v.garrisoned or not v.story_outcome.is_empty():
										continue
									if hpos.distance_squared_to(v.position) <= ar2:
										if is_atk:
											v.buff_atk = maxf(v.buff_atk, apow)
										else:
											v.buff_speed = maxf(v.buff_speed, apow)
						else:
							for gy in range(cy - rr, cy + rr + 1):
								for gx in range(cx - rr, cx + rr + 1):
									var bucket: Variant = fgrid.get(Vector2i(gx, gy))
									if bucket == null:
										continue
									for v_v in bucket:
										var v: SagaUnit = v_v
										if v == h or v.faction != hfac or v.hp <= 0.0 or v.garrisoned or not v.story_outcome.is_empty():
											continue
										if hpos.distance_squared_to(v.position) <= ar2:
											if is_atk:
												v.buff_atk = maxf(v.buff_atk, apow)
											else:
												v.buff_speed = maxf(v.buff_speed, apow)
				else:
					for v_v in units:
						var v: SagaUnit = v_v
						if v == h or v.faction != hfac or v.is_building or v.hp <= 0.0 or v.garrisoned or not v.story_outcome.is_empty():
							continue
						if hpos.distance_squared_to(v.position) <= ar2:
							if is_atk:
								v.buff_atk = maxf(v.buff_atk, apow)
							else:
								v.buff_speed = maxf(v.buff_speed, apow)
		# 通用减速光环与常驻移速光环：单次扫英雄技能槽，免去临时数组分配
		if h.is_hero and not h.ability_slots.is_empty():
			var has_slow := false
			var slow_mult := 1.0
			var slow_r := 0.0
			var has_speed := false
			var speed_mult := 1.0
			var speed_r := 0.0
			for s in h.ability_slots:
				var rank := int(s["rank"])
				if rank <= 0:
					continue
				var ab: Variant = _abilities.get(s["id"])
				if ab == null:
					continue
				var eff: Dictionary = (ab as Dictionary).get("effect", {})
				if not has_slow and String(eff.get("kind", "")) == "slow_aura":
					slow_mult = 1.0 - float(eff.get("slow", 0.10)) * float(rank)
					slow_r = float((ab as Dictionary).get("radius", 160.0))
					has_slow = true
				if not has_speed and eff.has("speed_aura_ranks"):
					speed_mult = float(_pick(eff["speed_aura_ranks"], rank))
					speed_r = float((ab as Dictionary).get("radius", 170.0))
					has_speed = true
				if has_slow and has_speed:
					break
			if has_slow:
				var sfoe := SagaUnit.FACTION_GUAN if hfac == SagaUnit.FACTION_LIANG else SagaUnit.FACTION_LIANG
				h.slow_aura_r = slow_r
				var sr2 := slow_r * slow_r
				if use_grid:
					var egrid: Dictionary = _body_grid_guan if sfoe == SagaUnit.FACTION_GUAN else _body_grid_liang
					if not egrid.is_empty():
						var rr := ceili(slow_r * inv_cell)
						var cx := floori(hpos.x * inv_cell)
						var cy := floori(hpos.y * inv_cell)
						var span := 2 * rr + 1
						if egrid.size() < span * span:
							for cell: Vector2i in egrid:
								if absi(cell.x - cx) > rr or absi(cell.y - cy) > rr:
									continue
								for v_v in egrid[cell]:
									var v: SagaUnit = v_v
									if v.faction == sfoe and v.hp > 0.0 and not v.garrisoned and v.story_outcome.is_empty() \
											and hpos.distance_squared_to(v.position) <= sr2:
										v.aura_slow = minf(v.aura_slow, slow_mult)
						else:
							for gy in range(cy - rr, cy + rr + 1):
								for gx in range(cx - rr, cx + rr + 1):
									var bucket: Variant = egrid.get(Vector2i(gx, gy))
									if bucket == null:
										continue
									for v_v in bucket:
										var v: SagaUnit = v_v
										if v.faction == sfoe and v.hp > 0.0 and not v.garrisoned and v.story_outcome.is_empty() \
												and hpos.distance_squared_to(v.position) <= sr2:
											v.aura_slow = minf(v.aura_slow, slow_mult)
				else:
					for v_v in units:
						var v: SagaUnit = v_v
						if v.faction == sfoe and not v.is_building and not v.is_resource and v.hp > 0.0 and not v.garrisoned and v.story_outcome.is_empty() \
								and hpos.distance_squared_to(v.position) <= sr2:
							v.aura_slow = minf(v.aura_slow, slow_mult)
			if has_speed:
				var spr2 := speed_r * speed_r
				if use_grid:
					var fgrid: Dictionary = _body_grid_liang if hfac == SagaUnit.FACTION_LIANG else _body_grid_guan
					if not fgrid.is_empty():
						var rr := ceili(speed_r * inv_cell)
						var cx := floori(hpos.x * inv_cell)
						var cy := floori(hpos.y * inv_cell)
						var span := 2 * rr + 1
						if fgrid.size() < span * span:
							for cell: Vector2i in fgrid:
								if absi(cell.x - cx) > rr or absi(cell.y - cy) > rr:
									continue
								for v_v in fgrid[cell]:
									var v: SagaUnit = v_v
									if v.faction == hfac and v.hp > 0.0 and not v.garrisoned and v.story_outcome.is_empty() \
											and hpos.distance_squared_to(v.position) <= spr2:
										v.buff_speed = maxf(v.buff_speed, speed_mult)
						else:
							for gy in range(cy - rr, cy + rr + 1):
								for gx in range(cx - rr, cx + rr + 1):
									var bucket: Variant = fgrid.get(Vector2i(gx, gy))
									if bucket == null:
										continue
									for v_v in bucket:
										var v: SagaUnit = v_v
										if v.faction == hfac and v.hp > 0.0 and not v.garrisoned and v.story_outcome.is_empty() \
												and hpos.distance_squared_to(v.position) <= spr2:
											v.buff_speed = maxf(v.buff_speed, speed_mult)
				else:
					for v_v in units:
						var v: SagaUnit = v_v
						if v.faction == hfac and not v.is_building and v.hp > 0.0 and not v.garrisoned and v.story_outcome.is_empty() \
								and hpos.distance_squared_to(v.position) <= spr2:
							v.buff_speed = maxf(v.buff_speed, speed_mult)
	if tech_atk != 1.0 or hero_tech_atk != 1.0:
		for u in units:
			if is_instance_valid(u) and u.faction == SagaUnit.FACTION_LIANG and not u.is_building:
				u.buff_atk *= (hero_tech_atk if u.is_hero else tech_atk)   # 英雄只吃基地科技；喽啰/常备军吃兵营+基地
	if level != null and level.has_method("faction_attack_tech_mult"):
		for u in units:
			if is_instance_valid(u) and u.faction != SagaUnit.FACTION_LIANG and u.hp > 0.0 and not u.is_building:
				u.buff_atk *= float(level.faction_attack_tech_mult(u))


func _slow_aura_of(h: SagaUnit) -> Array:
	for s in h.ability_slots:
		if int(s["rank"]) <= 0:
			continue
		var eff: Dictionary = _abilities.get(s["id"], {}).get("effect", {})
		if String(eff.get("kind", "")) == "slow_aura":
			var pct := float(eff.get("slow", 0.10)) * float(int(s["rank"]))
			var rad := float(_abilities.get(s["id"], {}).get("radius", 160.0))
			return [pct, rad]
	return []


## 已学的「常驻移速光环」(声明 speed_aura_ranks 的被动，如宋江 R)：返回 [速度乘子, 半径]，无则空。
func _speed_aura_of(h: SagaUnit) -> Array:
	for s in h.ability_slots:
		if int(s["rank"]) <= 0:
			continue
		var eff: Dictionary = _abilities.get(s["id"], {}).get("effect", {})
		if eff.has("speed_aura_ranks"):
			var mult := float(_pick(eff["speed_aura_ranks"], int(s["rank"])))
			var rad := float(_abilities.get(s["id"], {}).get("radius", 170.0))
			return [mult, rad]
	return []


func _stealth_pass() -> void:
	for u in units:
		if u.is_building or u.hp <= 0.0:
			continue
		u.hidden_in_reeds = u.faction == SagaUnit.FACTION_LIANG and not u.has_target() \
			and map.t_world(u.position) == GameMap.T.REEDS
		if not u._dying:
			if u._invis_t > 0.0:
				u.modulate.a = 0.35   # 主动隐身：己方半透可见
			elif u.hidden_in_reeds:
				u.modulate.a = 0.55
			else:
				u.modulate.a = 1.0


## 敌方英雄自动施放技能。遍历全部技能槽(Q/W/E/R)：交战中就按招式智能起手——
## 指向型技能瞄准最近的梁山兵，范围攻击需附近有敌，自/友增益(鼓舞/死战)交战即放。
## 每帧每将最多起手一招（靠施法抬手 windup 自然错开 QWER，不会一帧全倒出来）。
func _enemy_ability_pass() -> void:
	for u in units:
		if not is_instance_valid(u) or u.faction != SagaUnit.FACTION_GUAN or u.hp <= 0.0 or u.is_building:
			continue
		if u.is_hero and u.skill_points > 0:
			_auto_learn(u)   # 1v1 敌将 1 级出场吃经验升级 → 自动加点（与玩家托管同一套加点序）
		if u.slot_count() <= 0 or u._cast_t > 0.0:   # 没技能槽 / 正在抬手 → 跳过
			continue
		var engaged: bool = u.has_target()
		for i in range(u.slot_count()):
			if not u.slot_ready(i):
				continue
			var ad: Dictionary = _abilities.get(String(u.ability_slots[i]["id"]), {})
			if ad.is_empty():
				continue
			var r: float = float(ad.get("radius", 100.0))
			var lp: Vector2 = u.position
			var eff: Dictionary = ad.get("effect", {})
			if String(eff.get("kind", "")) == "ward" and String(eff.get("ward_mode", "")) == "banner":
				# 敌方宋江同样把旗插在自己的受压阵线，而不是按通用指向技塞到梁山单位脚下。
				lp = _best_banner_pos(u.faction, float(eff.get("ward_radius", r)), 190.0)
				if lp == Vector2.INF or u.position.distance_to(lp) > 560.0:
					continue
				_begin_cast(u, i, lp)
				break
			if bool(ad.get("targeted", false)):
				# 远程指向技能：敌人一进施法距离就先手放，不必等交战——修「敌将被风筝在射程外全程哑火」。
				# 无施法距离上限的（全图豁免类）仍要求已交战，免得敌将一出生就隔半张图开大。
				var fp := _nearest_foe_pos(u.position, u.faction)
				if fp == Vector2.INF:
					continue
				var d: float = u.position.distance_to(fp)
				var rng := ability_cast_range(u, ad)
				if rng == INF:
					if not engaged or d > maxf(r, u.aggro_range):
						continue
				elif d > rng:
					continue
				lp = fp
			else:
				if not engaged:
					continue   # 自身/范围类仍要求已交战（贴身才有意义）
				var kind := String(ad.get("effect", {}).get("kind", ""))
				var buff := kind in ["rally", "haste", "self_buff", "rally_heroes", "drunk_buff", "drunk_god"]
				if not buff and r>0.0 and not _foe_within(u.position, r, u.faction):
					continue   # 范围攻击但附近没敌 → 不放
			_begin_cast(u, i, lp)
			break


## 在 pos 半径 r 内是否有 my_fac 的敌方作战单位（供敌将范围技能起手判定）。
func _foe_within(pos: Vector2, r: float, my_fac: int) -> bool:
	var r2 := r * r
	if _grid.is_empty():
		for v_v in units:
			if not is_instance_valid(v_v):
				continue
			var v: SagaUnit = v_v
			if v.faction != my_fac and not v.is_building and not v.is_resource \
					and not v.garrisoned and v.story_outcome.is_empty() and v.hp > 0.0 and pos.distance_squared_to(v.position) <= r2:
				return true
		return false
	var src_grid: Dictionary = _body_grid_guan if my_fac == SagaUnit.FACTION_LIANG else _grid
	if src_grid.is_empty():
		return false
	var inv_cell := 1.0 / GRID_CELL
	var rr := ceili(r * inv_cell)
	var cx := floori(pos.x * inv_cell)
	var cy := floori(pos.y * inv_cell)
	var span := 2 * rr + 1
	if src_grid.size() < span * span:
		for cell: Vector2i in src_grid:
			if absi(cell.x - cx) > rr or absi(cell.y - cy) > rr:
				continue
			for v_v in src_grid[cell]:
				if not is_instance_valid(v_v):
					continue
				var v: SagaUnit = v_v
				if v.faction != my_fac and not v.is_building and not v.is_resource \
						and not v.garrisoned and v.story_outcome.is_empty() and v.hp > 0.0 and pos.distance_squared_to(v.position) <= r2:
					return true
		return false
	for gy in range(cy - rr, cy + rr + 1):
		for gx in range(cx - rr, cx + rr + 1):
			var bucket: Variant = src_grid.get(Vector2i(gx, gy))
			if bucket == null:
				continue
			for v_v in bucket:
				if not is_instance_valid(v_v):
					continue
				var v: SagaUnit = v_v
				if v.faction != my_fac and not v.is_building and not v.is_resource \
						and not v.garrisoned and v.story_outcome.is_empty() and v.hp > 0.0 and pos.distance_squared_to(v.position) <= r2:
					return true
	return false


## 英雄托管(auto_micro)：自动加点 + 分英雄战术大脑（走位/退守/索敌/放招）。PC/移动端通用。
## 按 u.key 分派到 _brain_*（林冲盯骑兵、花荣后排风筝、武松召虎开大…），无专属脑者走 _auto_micro_generic。
## 只对开了 auto_micro 的英雄生效；没人托管时整 pass 只是一次廉价过滤。每将每 ~0.27s 一个动作。
const AI_TICK := 16   # 托管决策节流：每英雄约每 16 物理帧(~0.27s)决策一次，错帧分散
# Spread consecutive spawns across the cycle before filling neighboring ticks.
const AI_TICK_PHASES := [0,8,4,12,2,10,6,14,1,9,5,13,3,11,7,15]

## Manual autoplay controls share one state transition on desktop and touch.
## Cancelling a hero while fully automated exits the active level-3
## policy first, otherwise the next AI pass would immediately undo the click.
## The settings panel reflects level 2; choosing full automation there restores
## level 3. No save is triggered here, but a later Settings.save() saves this level.
func set_heroes_managed(heroes: Array, enabled: bool) -> Dictionary:
	var result := {"changed": 0, "exited_full_auto": false}
	if not gameplay_rng_fault().is_empty() or (enabled and int(Settings.auto_micro_level) <= 0):
		return result
	var targets: Array = []
	for hero in heroes:
		if is_instance_valid(hero) and hero is SagaUnit and units.has(hero) \
				and hero.faction == SagaUnit.FACTION_LIANG and hero.is_hero \
				and not hero.is_building and hero.hp > 0.0 and not targets.has(hero):
			targets.append(hero)
	if targets.is_empty():
		return result
	if not enabled and _full_auto():
		Settings.auto_micro_level = 2
		_autocam_enabled = false
		_autocam_review_unit = null
		_autocam_focus = Vector2.INF
		result.exited_full_auto = true
	for hero in targets:
		if hero.auto_micro == enabled:
			continue
		hero.auto_micro = enabled
		result.changed += 1
		if enabled:
			hero.manual_order_active = false
			hero.manual_order_t = 0.0
			hero.clear_mission_order_intent()
			hero.set_stance(SagaUnit.STANCE_AGGRO)
	return result


func _auto_micro_pass() -> void:
	if hud == null:
		return
	var lvl := int(Settings.auto_micro_level)
	if lvl <= 0:
		# 无托管：把任何仍处托管态的英雄一律关掉（切到「无」即全军取消托管）
		for u_v in units:
			if not is_instance_valid(u_v):
				continue
			var u: SagaUnit = u_v
			if u.is_hero and u.auto_micro:
				u.auto_micro = false
		return
	var full_auto := lvl >= 3 and ai_friendly
	var frame_mod := _ai_tick_frame % AI_TICK
	for u_v in units:
		if not is_instance_valid(u_v):
			continue
		var u: SagaUnit = u_v
		if not u.is_hero or u.faction != SagaUnit.FACTION_LIANG or u.hp <= 0.0:
			continue
		if full_auto and not u.auto_micro:
			u.auto_micro = true   # 全托管(仅AI友好模式)：所有英雄自动进入托管，无需手动点「托管军」
		if not u.auto_micro or u.is_building or (outposts and u.garrisoned):
			continue
		if u.skill_points > 0:   # 自动加点（受 can_learn 等级门槛约束）
			_auto_learn(u)
		# 每 ~0.27s 一次；按战斗内生成顺序分配相位，不受装饰对象数量影响。
		if frame_mod != u.ai_tick_phase:
			continue
		if u.ability_slots.is_empty() or u._cast_t > 0.0:
			continue
		if u.manual_order_active or u.manual_order_t > 0.0 \
				or u.waiting_manual_mission_arrival() or is_manual_aiming(u) or unit_action_queue_busy(u):
			continue   # 玩家命令及经任务层有限续期的现场等待：托管不抢走；取消/完成后解除
		if String(u.key) == "hua_rong" and u.hua_lock_active() and target_visible_to(u, u._hua_lock_target):
			continue   # E 的五次跨距锁定普攻正在执行：托管不能用走位/换目标把它中途覆盖
		if lvl == 1:
			_auto_micro_weak(u)   # 弱托管：守住附近一块（~15×15 格），不追远、不管别处
		else:
			_auto_micro_hero(u)


## 弱托管：英雄各守一方。守备姿态（守阵短追、打完归位），只对「防区」内的敌人放招——
## 不越区追击、不管别处战事。增益/召唤照常；指向技能命中点钳制在防区内。
## 防区按角色缩放（各司其职）：近战 ≈15×15 格；远程更宽 ≈20×20 格（+5 格，能提前点射来犯）；
## 且不低于英雄自身够得着的范围（攻击距离+缓冲），免得忽视射程内的敌人。
const WEAK_LEASH := 240.0        # 近战防区半径（px）：240/32 ≈ 7.5 格 → ~15×15 格
const WEAK_LEASH_RANGED := 320.0 # 远程防区半径（px）：320/32 = 10 格 → ~20×20 格（比近战 +5 格直径）
const WEAK_GLOBAL := 760.0       # 超远支援技能(weak_global)在弱托管下的施放半径(≈24格≈全屏)

func _weak_leash(u: SagaUnit) -> float:
	var r: float = WEAK_LEASH_RANGED if u.is_ranged else WEAK_LEASH
	return maxf(r, u.atk_range + 48.0)

const WEAK_HYST := 320.0   # 磁滞：被敌击中后防区/搜索范围 +10 格（≈320px），脱战 3 秒后收回
func _auto_micro_weak(u: SagaUnit) -> void:
	if u.stance != SagaUnit.STANCE_DEFEND:
		u.set_stance(SagaUnit.STANCE_DEFEND)   # 守阵短追、自动归位
	# 磁滞回线：主动引敌范围小；一旦被打，防区 +10 格（去追打你的那个，不再呆站挨射）
	var hit := u.recently_hit()
	var leash := _weak_leash(u) + (WEAK_HYST if hit else 0.0)
	var fp := _nearest_foe_pos(u.position, u.faction)
	var dfp: float = u.position.distance_to(fp) if fp != Vector2.INF else 1.0e20
	# 弱托管也走花荣新单体逻辑：危险时先向外 Q；E/R 只点高价值目标，R 优先于 E。
	if String(u.key) == "hua_rong" and fp != Vector2.INF:
		if u.slot_ready(0) and u.hp / maxf(u.max_hp, 1.0) < 0.45 and dfp <= 160.0:
			var away_dir := u.position - fp
			if away_dir.length() < 1.0:
				away_dir = Vector2(-1.0 if u.face_left else 1.0, 0.0)
			_begin_cast(u, 0, u.position + away_dir.normalized() * 330.0)
			return
		for hs in [3, 2]:
			if not u.slot_ready(hs):
				continue
			var had: Dictionary = _abilities.get(String(u.ability_slots[hs]["id"]), {})
			var hreach := INF if hs == 2 else minf(WEAK_GLOBAL, ability_cast_range(u, had))
			var high := _hua_high_value_target(u, hreach)
			if high != null:
				_begin_cast(u, hs, high.position, high)
				return
	# 弱托管同样使用林冲新版单体口径，但严格受本地防区限制，不为远处敌将擅离岗位。
	if String(u.key) == "lin_chong" and fp != Vector2.INF and dfp <= leash:
		var duel := _best_lin_duel_target(u)
		if duel != null and u.position.distance_to(duel.position) <= leash and u.slot_ready(3):
			_begin_cast(u, 3, duel.position, duel)
			return
		var close_cav := _nearest_foe_unit(u.position, u.faction, true, false, false, u)
		if u.slot_ready(1) and (_any_enemy_hero_within(u.position, 145.0, u.faction) \
				or (close_cav != null and u.position.distance_to(close_cav.position) <= 165.0) \
				or (u.hp / maxf(u.max_hp, 1.0) < 0.60 and _foe_within(u.position, 120.0, u.faction))):
			_begin_cast(u, 1, u.position)
			return
		var qeff: Dictionary = (_abilities.get("lin_thrust", {}) as Dictionary).get("effect", {})
		var qpoint := _best_lin_q_point(u, float(qeff.get("len", 260.0)), float(qeff.get("width", 48.0)))
		if qpoint != Vector2.INF and u.slot_ready(0):
			_begin_cast(u, 0, qpoint)
			return
	for i in range(u.slot_count()):
		if not u.slot_ready(i):
			continue
		var ad: Dictionary = _abilities.get(String(u.ability_slots[i]["id"]), {})
		if ad.is_empty():
			continue
		# 召唤类：与防区/托管档位无关——CD 一好、场上有敌、还有名额就放，
		# 召唤物自己扑出去打（_summon_hunt_pass）。「拉到战场上」靠召唤物自行索敌，不占英雄走位。
		var eff: Dictionary = ad.get("effect", {})
		if String(u.key) == "hua_rong" and i in [0, 2, 3]:
			continue   # Q/E/R 已由上方专属决策处理；不能退回“对最近杂兵施放”
		if String(u.key) == "lin_chong" and i in [0, 1, 3]:
			continue   # 林冲 Q/W/R 已按新版枪线、架枪、仅敌将目标处理。
		if String(eff.get("kind", "")) == "summon":
			if String(u.key) == "wu_song" and String(eff.get("summon_kind", "")) == "tiger" \
					and _count_owned_summons(u, "tiger") >= maxi(1, int(eff.get("count", 1))):
				continue
			if fp != Vector2.INF:
				_begin_cast(u, i, u.position)
				return
			continue
		# 忠义旗是点地友军支援技：弱托管也必须插在己方交战阵线，不能沿用“指向技瞄最近敌”的落点。
		if String(eff.get("kind", "")) == "ward" and String(eff.get("ward_mode", "")) == "banner":
			var bp := _best_banner_pos(u.faction, float(eff.get("ward_radius", ad.get("radius", 130.0))), 190.0)
			if bp != Vector2.INF and u.position.distance_to(bp) <= WEAK_GLOBAL:
				_begin_cast(u, i, bp)
				return
			continue
		# 超远支援技能（weak_global，如花荣箭雨/定身、宋江/吴用火攻）弱托管下仍全屏支援，无视防区
		var reach: float = WEAK_GLOBAL if bool(ad.get("weak_global", false)) else leash
		reach = minf(reach, ability_cast_range(u, ad))   # 不越施法距离硬放（放出去也会被钳短落空）
		# 防区内没有敌人 → 一律不放（含增益/大招）：边上没人不要轻易开大
		if dfp > reach:
			continue
		var lp: Vector2 = fp if bool(ad.get("targeted", false)) else u.position
		_begin_cast(u, i, lp)
		return
	# 被打之后主动出击：奔向防区内最近的敌人砍/射，别原地呆站（与「开大后赶紧去砍人」同源）
	if hit and dfp <= leash and u._state == SagaUnit.ST_IDLE:
		u.order_amove(fp)


## 召唤物自动出击：召出来的猛虎/金龙(is_summon)无需手操——空闲就攻击移动扑向最近敌、持续索敌
## （等价「框住按 A 出去」）。与托管档位无关，始终生效；不打断正在进行的攻击/移动。
func _summon_hunt_pass() -> void:
	var frame_mod := _ai_tick_frame % AI_TICK
	for u_v in units:
		if not is_instance_valid(u_v):
			continue
		var u: SagaUnit = u_v
		if not u.is_summon or u.hp <= 0.0 or u._state != SagaUnit.ST_IDLE:
			continue
		if frame_mod != u.ai_tick_phase:
			continue
		var fp := _nearest_foe_pos(u.position, u.faction)
		if fp != Vector2.INF:
			u.order_amove(fp)
		elif _full_auto() and u.faction == SagaUnit.FACTION_LIANG:
			# 没敌人时别窝在基地口堆着（卡住兵/虎）→ 去前线集结点待命
			var fl := _eco_frontline()
			if u.position.distance_to(fl) > 160.0:
				u.order_amove(fl)


## 托管自动加点：受 can_learn 全部门槛约束（普通[1,3,5]/大招[6,8,10]/技能点/满级3），先大招后 Q/W/E。
func _auto_learn(h: SagaUnit) -> void:
	var order := _learn_order(h)
	var guard := 0
	while h.skill_points > 0 and guard < 16:
		guard += 1
		var pick := -1
		for s in order:
			if h.can_learn(s):
				pick = s
				break
		if pick < 0:
			break
		h.learn(pick)


## 托管加点优先级（受 can_learn 等级门槛约束，学不了就顺到下一个）。
## 默认：先抢大招，再 Q/W/E。宋江特例：先学忠义双旗(W) → 火攻(E) → 大招 → Q。
func _learn_order(h: SagaUnit) -> Array:
	var last := h.slot_count() - 1
	match String(h.key):
		"song_jiang": return [1, 2, last, 0]   # 忠义双旗(song_banner, W=1) 优先 → 火攻(E=2) → 大招 → Q
		"hua_rong": return [1, last, 2, 0]      # W 先稳清线；能学 R 就抢，随后单体 E，Q 最后
		"lin_chong": return [2, last, 0, 1]     # 猎骑被动(lin_predator, E=2) 优先
		"gongsun_sheng": return [last, 0, 2, 1] # 抢召龙，其次黑雨/百兽控场，冰墙最后补
	var o := [last]                             # 其它英雄照旧：先抢大招，再 Q/W/E
	for i in range(maxi(0, last)):
		o.append(i)
	return o


## ───────────────── 分英雄战术大脑（托管 AI）：每帧每将只发一个动作 ─────────────────
## 按 key 分派；无专属脑→通用放招。所有动作走 _begin_cast / order_*，靠抬手 windup 自然错开 QWER。
## 单位战斗力粗估：有效输出(atk×buff_atk/cd) × 当前血量。用于「能否轻松战胜」的双方对比，
## 比单纯数人头更准——同样 2 个，普通小兵可秒、精锐/骑兵则未必。
func _combat_power(u: SagaUnit) -> float:
	if u == null or not is_instance_valid(u) or u.hp <= 0.0:
		return 0.0
	var dps: float = u.atk * maxf(u.buff_atk, 0.1) / maxf(u.atk_cd, 0.3)
	return dps * u.hp


## 勇敢反打：血量 > 1/5，且「自己的战斗力 ≥ 周围全部追兵之和 × BRAVE_MARGIN」才回身反打——
## 不再只看血量/人数(2 个精锐或骑兵照样该退就退)。作各英雄脑「残血退守」分支的闸门，
## 满足时不撤退、落回正常索敌反打（远程英雄=回身放风筝）。
const BRAVE_MARGIN := 2.0   # 需把追兵总战斗力压制到 2 倍以上才算「轻松战胜」
func _brave_retaliate(u: SagaUnit) -> bool:
	if u.hp / maxf(u.max_hp, 1.0) <= 0.20:
		return false
	var r: float = maxf(220.0, u.aggro_range)
	var foe_pow := 0.0
	var n := 0
	for v in units:
		if not (is_instance_valid(v) and v.faction != u.faction and not v.is_building \
				and not v.is_resource and not v.garrisoned and v.story_outcome == "" and not v.is_captive and v.hp > 0.0):
			continue
		if u.position.distance_to(v.position) > r:
			continue
		foe_pow += _combat_power(v)
		n += 1
	if n == 0:
		return false
	return _combat_power(u) >= foe_pow * BRAVE_MARGIN


## 全托管·非守家英雄是否「该出手」：身边有敌(260)就打；否则只在敌人已推进到防线内(离聚义厅≤HERO_FRONT_LEASH)
## 才迎上去——避免战场空了还独自冲到敌方出生点被 ×3 群殴。
const HERO_FRONT_LEASH := 820.0   # 英雄迎敌半径(以聚义厅为心，≈26 格)：敌人进了这圈才主动压上(依塔而战·前压)
func _hero_engage_ok(u: SagaUnit) -> bool:
	if _foe_within(u.position, maxf(u.aggro_range, 260.0), u.faction):
		return true
	var base := main_base(u.faction)
	if base == null:
		return true
	var nf := _nearest_foe_pos(u.position, u.faction)
	if nf == Vector2.INF:
		return false
	return base.position.distance_to(nf) <= HERO_FRONT_LEASH


const ECO_LANE_TRANSFER_DANGER := 130.0   # 跨路调兵时若已被贴脸，先解决眼前威胁再走，避免转身白挨打


## 全托管英雄分路调度。返回 true 表示本拍已接管（调路/去锚点/原地待命），不再进入个人战术脑。
## 仅 _full_auto() 调用：弱托管和手动档完全不走这里；玩家手动命令也已在上层过滤。
func _eco_rebalance_hero(u: SagaUnit) -> bool:
	var state := _eco_lane_runtime_state()
	var lanes: Array = state.get("lanes", [])
	if lanes.is_empty():
		# 非三路关卡沿用原来的统一塔线，不改变其它模式的托管行为。
		if not _hero_engage_ok(u):
			var hold := _eco_hold_line()
			if u.position.distance_to(hold) > 140.0:
				_ai_move(u, hold)
			return true
		return false
	var pressure: Array = state.get("pressure", [])
	var assignments: Dictionary = state.get("assignments", {})
	var li := int(assignments.get(u.entity_id, _eco_nearest_lane(u.position, lanes)))
	if li < 0:
		return false
	var anchor: Vector2 = lanes[li]
	var total := 0.0
	for p in pressure:
		total += float(p)
	# 无敌时三路均匀前出待命；不是把公孙胜单独钉回聚义厅。
	if total <= 0.0:
		if not _hero_engage_ok(u):
			if u.position.distance_to(anchor) > 140.0:
				_ai_move(u, anchor)
			return true
		return false
	# 压力变化后只调走“当前路线超额”的英雄。真正贴脸或残血时先让个人战术脑保命/清敌，脱身后再换路。
	var here := _eco_nearest_lane(u.position, lanes)
	var healthy := u.hp / maxf(u.max_hp, 1.0) > 0.45
	if here != li and float(pressure[li]) > 0.0 and healthy \
			and not _foe_within(u.position, ECO_LANE_TRANSFER_DANGER, u.faction):
		if u.stance != SagaUnit.STANCE_AGGRO:
			u.set_stance(SagaUnit.STANCE_AGGRO)
		u._home = u.position
		_ai_move(u, anchor)   # 换线用普通移动，避免被沿途零散敌军反复勾停
		return true
	# 敌军尚在远端时先到自己路线的前置锚点，等进入防线再由各英雄大脑迎击。
	if not _hero_engage_ok(u):
		if u.position.distance_to(anchor) > 140.0:
			_ai_move(u, anchor)
		return true
	return false


## 回身秒杀贴脸弱敌：被一两个能轻松砍死的近敌贴身追打时 → 直接回身普攻它，不绕去远处目标、不空等技能。
## 解决「被一个小兵追着砍、要等半天才放个技能、其实回头一刀就砍死」。成群敌人(>2)交给脑放技能/AoE。
func _kill_close_gnat(u: SagaUnit) -> bool:
	if u.hp / maxf(u.max_hp, 1.0) <= 0.25:
		return false   # 残血走撤退脑，不恋战
	if _foe_count_within(u.position, u.aggro_range, u.faction) > 2:
		return false   # 成群敌人交给脑(放技能/AoE)，这里只清一两个贴脸小兵
	var best: SagaUnit = null
	var best_d := INF
	var reach: float = u.atk_range + u.radius + 60.0   # 贴脸/一两步内
	for v in units:
		if not (is_instance_valid(v) and v.faction != u.faction and not v.is_building \
				and not v.is_resource and not v.garrisoned and v.story_outcome == "" and not v.is_captive and v.hp > 0.0):
			continue
		var d := u.position.distance_to(v.position)
		if d <= reach and d < best_d:
			best = v
			best_d = d
	if best == null:
		return false
	var my_dps: float = u.atk * maxf(u.buff_atk, 0.1) / maxf(u.atk_cd, 0.3)
	if best.hp > my_dps * 2.0:
		return false   # 不是一两刀能解决的(精锐/厚血) → 交给脑正常应对
	if u._target != best:   # 回身锁定这个贴脸小兵，普攻砍死
		if u.stance != SagaUnit.STANCE_AGGRO:
			u.set_stance(SagaUnit.STANCE_AGGRO)
		u._home = u.position
		u.order_attack(best)
	return true


## 末波守门时，投石车可在英雄的守线半径之外轰击。出门道路又可能
## 被己方城门封住。只派已经学会远程支援的托管英雄按正常规则反击。
func _counter_battery(u: SagaUnit) -> bool:
	if not outposts or level.presence_wave() < level.presence_wave_total() \
			or u.key not in ["hua_rong", "song_jiang", "wu_yong"] or u.stance == SagaUnit.STANCE_PASSIVE:
		return false
	var guns: Array[SagaUnit] = []
	for foe: SagaUnit in units:
		if not is_instance_valid(foe) or foe.hp <= 0.0 or foe.faction != SagaUnit.FACTION_GUAN \
				or foe.is_resource or foe.is_building or foe.is_captive or foe.garrisoned \
				or not foe.story_outcome.is_empty() or foe.has_meta("fleet"):
			continue
		if foe.key != "siege_cata":
			return false
		if not is_instance_valid(foe._target) or not foe._target.is_building or foe._target.faction != u.faction:
			continue
		if not target_visible_to(u, foe) or u.position.distance_to(foe.position) > WEAK_GLOBAL:
			continue
		guns.append(foe)
	if guns.is_empty():
		return false
	for i in range(u.slot_count() - 1, -1, -1):
		if not u.slot_ready(i):
			continue
		var id := str(u.ability_slots[i].id)
		if id not in ["hua_blade", "hua_pin", "hua_rain", "song_fire", "wu_yong_q"]:
			continue
		var ad: Dictionary = _abilities.get(id, {})
		if ad.is_empty():
			continue
		var reach := ability_cast_range(u, ad)
		if id == "wu_yong_q":
			reach = minf(reach, float(ad.get("effect", {}).get("len", 0.0)))
		var target: SagaUnit
		for gun in guns:
			if u.position.distance_to(gun.position) <= reach and (not target or gun.hp > target.hp):
				target = gun
		if target:
			return _ai_cast_slot(u, i, target.position, target if ad.get("target", "") == "unit" else null)
	return false


func _auto_micro_hero(u: SagaUnit) -> void:
	if _kill_close_gnat(u):
		return   # 贴脸弱敌优先回身砍死，别绕远/空等技能
	# 全托管统一进入动态分路：公孙胜不再专职守家；敌多守少的路线自动多派英雄。
	if _full_auto() and (_counter_battery(u) or _eco_rebalance_hero(u)):
		return
	match String(u.key):
		"lin_chong": _brain_lin(u)
		"li_kui": _brain_li(u)
		"wu_song": _brain_wu(u)
		"hua_rong": _brain_hua(u)
		"gongsun_sheng": _brain_gong(u)
		"song_jiang": _brain_song(u)
		_: _auto_micro_generic(u)


## 半径为零代表不画圆形范围，扇面、冲刺和跳跃治疗有各自的判定距离。
func _untargeted_reach(u:SagaUnit,ad:Dictionary)->float:
	var r:=float(ad.get("radius",.0))
	if r>.0:return r
	var e:Dictionary=ad.get("effect",{})
	var key:String={"sector_nuke":"range","charge":"dist","heal_wave":"jump"}.get(e.get("kind",""),"")
	return maxf(1.,float(e.get(key,u.aggro_range)))

func _useful_support(u:SagaUnit,eff:Dictionary,r:float)->bool:
	# Reserve short-lived boosts until someone can make use of them.
	var kind:String=eff.get("kind","")
	var sense:=maxf(maxf(u.aggro_range,u.atk_range),r)
	if kind=="summon":sense=maxf(340.,sense)
	if _foe_within(u.position,sense,u.faction):return true
	if u.has_target() and is_instance_valid(u._target) and u.position.distance_squared_to(u._target.position)<=sense*sense:return true
	if kind not in ["heal","heal_wave","rally_heroes","rally","shield","haste","atkspeed"]:return false
	var can_heal:=kind in ["heal","heal_wave","rally_heroes"] or float(eff.get("heal",0.0))>0.
	for v in units_near(u.position,r+24.):
		if not is_instance_valid(v) or v.faction!=u.faction or v.hp<=0. or v.is_building or v.is_resource or v.garrisoned or v.story_outcome!="":continue
		if v.position.distance_squared_to(u.position)>r*r:continue
		if can_heal and v.hp<v.max_hp*.89:return true
		if v.has_target() and is_instance_valid(v._target) and v.position.distance_to(v._target.position)<=maxf(v.atk_range,120.)+28.:return true
	return false

## 通用托管使用技能。没有已交战条件时，进攻技能仍要确认有效目标。
func _auto_micro_generic(u: SagaUnit) -> void:
	for i in range(u.slot_count()):
		if not u.slot_ready(i):
			continue
		var ad: Dictionary = _abilities.get(String(u.ability_slots[i]["id"]), {})
		if ad.is_empty():
			continue
		var r: float = float(ad.get("radius", 100.0))
		var eff: Dictionary = ad.get("effect", {})
		var lp: Vector2 = u.position
		# 通用托管遇到旗阵类技能时，也必须插在己方受压阵线，不能沿用攻击型指向技的敌方落点。
		if String(eff.get("kind", "")) == "ward" and String(eff.get("ward_mode", "")) == "banner":
			lp = _best_banner_pos(u.faction, float(eff.get("ward_radius", r)), 190.0)
			if lp == Vector2.INF or u.position.distance_to(lp) > 560.0:
				continue
			_begin_cast(u, i, lp)
			break
		if bool(ad.get("targeted", false)):
			var fp := _nearest_foe_pos(u.position, u.faction)
			if fp == Vector2.INF or u.position.distance_to(fp) > maxf(r, u.aggro_range):
				continue
			lp = fp
		else:
			var kind := String(eff.get("kind", ""))
			var buff := kind in ["rally", "haste", "self_buff", "rally_heroes", "drunk_buff", "drunk_god", "summon", "shield", "atkspeed"]
			if kind == "global_nuke":
				if _nearest_foe_pos(u.position, u.faction) == Vector2.INF:
					continue   # 全图大招：场上有敌才放
			elif buff or kind in ["heal","heal_wave"]:
				var range_hint:=_untargeted_reach(u,ad) if kind=="heal_wave" else r
				if not _useful_support(u,eff,range_hint):continue
			elif not _foe_within(u.position, _untargeted_reach(u,ad), u.faction):
				continue
		_begin_cast(u, i, lp)
		break
	# 没在放招时，主动集火高价值目标（敌将/投石/远程/残血），别干站等引擎索敌
	if u._cast_t <= 0.0:
		var gt := _focus_target(u, maxf(280.0, u.aggro_range))
		if gt != null and u._target != gt:
			u.order_attack(gt)


## 林冲·反冲锋/点将单挑：R 只抓武将，W 顶住贴身来袭，Q 尽量贯穿多人并给骑将挂破绽。
func _brain_lin(u: SagaUnit) -> void:
	if not is_instance_valid(u) or u.hp <= 0.0:
		return
	var hp_frac := u.hp / u.max_hp
	var duel_target := _best_lin_duel_target(u)
	# R 点将：只扫描可见敌将；残血可击杀者＞远程输出将＞骑将＞其余武将。
	if duel_target != null and u.slot_ready(3):
		if _ai_cast_slot(u, 3, duel_target.position, duel_target):
			return
	var cav := _nearest_foe_unit(u.position, u.faction, true, false, false, u)
	var hero_closing := _any_enemy_hero_within(u.position, 145.0, u.faction)
	var cav_closing: bool = cav != null and target_visible_to(u, cav) and u.position.distance_to(cav.position) <= 165.0
	var any_close := _foe_within(u.position, 120.0, u.faction)
	# W 回马枪：敌将/骑兵将贴身，或自身低于60%且已经挨近战时架枪；不对远处箭雨空开。
	if u.slot_ready(1) and (hero_closing or cav_closing or (hp_frac < 0.60 and any_close)):
		if _ai_cast_slot(u, 1, u.position):
			return
	# 真正濒死且没有架枪窗口时才撤；点将和回马枪均已优先尝试，避免刚开技能就被撤退令打断。
	if hp_frac < 0.20 and u._lin_guard_t <= 0.0 and not _brave_retaliate(u):
		if u.stance != SagaUnit.STANCE_PASSIVE:
			u.set_stance(SagaUnit.STANCE_PASSIVE)
		_ai_move(u, _retreat_point(u, 210.0))
		return
	elif u.stance == SagaUnit.STANCE_PASSIVE and hp_frac > 0.34:
		u.set_stance(SagaUnit.STANCE_AGGRO)
		u._home = u.position
	# Q 破阵：最多试12条敌向直线，以贯穿人数为主、骑兵/武将加权，不再只朝最近一人乱刺。
	var qeff: Dictionary = (_abilities.get("lin_thrust", {}) as Dictionary).get("effect", {})
	var qpoint := _best_lin_q_point(u, float(qeff.get("len", 260.0)), float(qeff.get("width", 48.0)))
	if qpoint != Vector2.INF:
		if _ai_cast_slot(u, 0, qpoint):
			return
	# 普攻优先接续当前想点的武将，其次骑兵（E 对骑兵一刀叠两层），再切远程。
	if duel_target != null:
		if u._target != duel_target:
			u.order_attack(duel_target)
	elif cav != null:
		if u._target == null or not is_instance_valid(u._target) or not u._target.is_cavalry:
			u.order_attack(cav)
	else:
		var sq := _nearest_foe_unit(u.position, u.faction, false, true, false, u)
		if sq != null and u._target == null:
			u.order_attack(sq)
	if not u.has_target():
		_ai_push_into_range(u, _nearest_foe_pos(u.position, u.faction), 90.0)


## 林冲 R 候选：只看施法距离内、当前阵营可见的敌方武将。返回值按离散优先级后再比残血和距离。
func _best_lin_duel_target(u: SagaUnit) -> SagaUnit:
	var best: SagaUnit = null
	var best_score := INF
	var rng: float = ability_cast_range(u, _abilities.get("lin_chrono", {}))
	for v in units_near(u.position, rng + 24.0):
		if not (is_instance_valid(v) and v.faction != u.faction and v.is_hero and v.hp > 0.0 \
				and not v.garrisoned and v.story_outcome == "" and target_visible_to(u, v)):
			continue
		var dist: float = u.position.distance_to(v.position)
		if dist > rng:
			continue
		var frac: float = v.hp / maxf(v.max_hp, 1.0)
		var killable: bool = frac <= 0.38 or v.hp <= u.atk * 3.0
		var tier: int = 0 if killable else (1 if v.is_ranged else (2 if v.is_cavalry else 3))
		var score: float = float(tier) * 100000.0 + frac * 10000.0 + dist
		if score < best_score:
			best_score = score
			best = v
	return best


## 林冲 Q 最优枪线：候选方向限制为附近敌人的方向（最多12条），每条只遍历同一份局部列表。
func _best_lin_q_point(u: SagaUnit, length: float, width: float) -> Vector2:
	var foes: Array = []
	for v in units_near(u.position, length + 36.0):
		if is_instance_valid(v) and v.faction != u.faction and v.hp > 0.0 and not v.garrisoned and v.story_outcome == "" \
				and not v.is_resource and target_visible_to(u, v) and u.position.distance_to(v.position) <= length + v.radius:
			foes.append(v)
	if foes.is_empty():
		return Vector2.INF
	foes.sort_custom(func(a: SagaUnit, b: SagaUnit) -> bool:
		var ah := 0 if a.is_hero else (1 if a.is_cavalry else 2)
		var bh := 0 if b.is_hero else (1 if b.is_cavalry else 2)
		return ah < bh if ah != bh else u.position.distance_squared_to(a.position) < u.position.distance_squared_to(b.position))
	var best_dir := Vector2.ZERO
	var best_score := -1.0
	for i in range(mini(12, foes.size())):
		var dir: Vector2 = foes[i].position - u.position
		if dir.length() < 1.0:
			continue
		dir = dir.normalized()
		var score := 0.0
		for v in foes:
			if _in_capsule(u.position, dir, length, width * 0.5 + v.radius, v.position):
				score += 10.0 + (8.0 if v.is_hero else 0.0) + (3.0 if v.is_cavalry else 0.0)
		if score > best_score:
			best_score = score
			best_dir = dir
	return u.position + best_dir * length if best_dir != Vector2.ZERO else Vector2.INF


## 李逵·黑旋风：W 冲锋切入 → Q 双斧绕身 → R 嗜血暴走（被围/残血就开，靠 150% 吸血反打）。
## 残血且大招没好 → 回撤。
func _brain_li(u: SagaUnit) -> void:
	if not is_instance_valid(u) or u.hp <= 0.0:
		return
	var frac := u.hp / u.max_hp
	if frac < 0.30 and not u.slot_ready(3) and not _brave_retaliate(u):
		if u.stance != SagaUnit.STANCE_PASSIVE:
			u.set_stance(SagaUnit.STANCE_PASSIVE)
		_ai_move(u, _retreat_point(u,220.0))
		return
	elif u.stance == SagaUnit.STANCE_PASSIVE and frac > 0.4:
		u.set_stance(SagaUnit.STANCE_AGGRO)
		u._home = u.position   # 牵引锚点跟随本体，免得恢复进攻后被旧撤退点拽回
	var fp := _nearest_foe_pos(u.position, u.faction)
	var d: float = u.position.distance_to(fp) if fp != Vector2.INF else 1.0e20
	# W 莽撞冲锋：中距离一跃切入（贴脸则别浪费 1s 蓄力）
	if fp != Vector2.INF and d > 90.0 and d <= 210.0:
		if _ai_cast_slot(u, 1, fp):
			return
	# Q 双斧回旋：定位为冲阵减伤，紧跟 W 冲锋落点开出5秒减伤，再靠蛮力高频群斧普攻。
	if _foe_within(u.position, 120.0, u.faction):
		if _ai_cast_slot(u, 0, u.position):
			return
	# R 嗜血暴走（有大就开）：在近战中且被围≥2 或 残血
	if u.slot_ready(3) and _foe_within(u.position, 150.0, u.faction):
		if _foe_count_within(u.position, 150.0, u.faction) >= 2 or frac < 0.45:
			if _ai_cast_slot(u, 3, u.position):
				return
	# P3 兜底：集火高价值目标（敌将/投石/远程/残血先杀），够不着才攻击移动切入贴脸
	_engage_focus(u, fp)


## 武松·行者：R 分裂学会即常驻；被围主动开 R 取物免/叠攻/转血，再配合 E 横扫。残血没大招才避战回撤。
func _brain_wu(u: SagaUnit) -> void:
	if not is_instance_valid(u) or u.hp <= 0.0:
		return
	var frac := u.hp / u.max_hp
	var fp := _nearest_foe_pos(u.position, u.faction)
	var melee_near := _foe_count_within(u.position, 160.0, u.faction, false, true)
	# P1 残血：有大开大（短时物免+叠攻+结束转血=保命兼反打），否则更低再避战回撤
	if frac <= 0.35:
		if u.slot_ready(3):
			if _ai_cast_slot(u, 3, u.position):
				if fp != Vector2.INF:
					_ai_move(u, fp, true)
				return
		elif frac <= 0.30 and not _brave_retaliate(u):
			if u.stance != SagaUnit.STANCE_PASSIVE:
				u.set_stance(SagaUnit.STANCE_PASSIVE)
			_ai_move(u, _retreat_point(u,220.0))
			return
	elif u.stance == SagaUnit.STANCE_PASSIVE and frac > 0.45:
		u.set_stance(SagaUnit.STANCE_AGGRO)
		u._home = u.position
	# P2 推进：离敌尚远→攻击移动压上贴脸（不限 aggro，靠 amove 收紧索敌；近处交给放招）
	_ai_push_into_range(u, fp, 90.0)
	# P3 放招
	# R 醉神大闹快活林（进攻开大）：①贴身交战(≤180)或被围就开；②看对面人多(防区内≥3)且自己血不满 →
	# 先开大再扎进人堆。分裂已经常驻，主动的物免+每击叠攻仍是核心强势期，别苛求条件否则放不出。
	if u.slot_ready(3):
		var crowd := _foe_count_within(u.position, 240.0, u.faction, false, false)
		# 被围(身边≥2近战)就开；或「对面人多(防区内≥3)且血不满」→ 先开再扎进人堆。单个杂兵不浪费大招。
		if melee_near >= 2 or (frac < 0.92 and crowd >= 3):
			if _ai_cast_slot(u, 3, u.position):
				return   # 开完大招：下一拍 P2 推进会自动扎进最近人堆（此处别下移动令，免得打断施法）
	# Q 驱使猛虎：维持技能声明的双虎上限；少一只且CD已好就整组替换，绝不超过两只。
	var tiger_eff: Dictionary = (_abilities.get("wu_tigers", {}) as Dictionary).get("effect", {})
	var tiger_cap := maxi(1, int(tiger_eff.get("count", 1)))
	if fp != Vector2.INF and _count_owned_summons(u, "tiger") < tiger_cap:
		if _ai_cast_slot(u, 0, u.position):
			return
	# E 双戒刀横扫（削甲+致盲）
	if _foe_within(u.position, 110.0, u.faction):
		if _ai_cast_slot(u, 2, u.position):
			return
	# W 三碗不过岗（血健康时增益攻速移速）
	if frac > 0.40 and _foe_within(u.position, 110.0, u.faction):
		if _ai_cast_slot(u, 1, u.position):
			return
	# 兜底集火：扑向高价值目标（敌将/投石/远程/残血），而非干站等引擎索敌
	_engage_focus(u, fp)


## 花荣·神射手：R/E 只狙高价值单位；W 用于多人减速；Q 永远朝远离威胁方向闪，落地靠身法增益风筝。
func _brain_hua(u: SagaUnit) -> void:
	if not is_instance_valid(u) or u.hp <= 0.0:
		return
	var hp_frac := u.hp / u.max_hp
	var nf := _nearest_foe_pos(u.position, u.faction)
	if nf == Vector2.INF:
		if u.stance == SagaUnit.STANCE_PASSIVE:
			u.set_stance(SagaUnit.STANCE_AGGRO)
			u._home = u.position
		return
	var dnf := u.position.distance_to(nf)
	var melee_threat := _foe_within(u.position, 130.0, u.faction)
	# 安全了（血回稳且已拉开距离）→ 退出避战，恢复后排平 A
	if u.stance == SagaUnit.STANCE_PASSIVE and hp_frac > 0.5 and dnf > 200.0:
		u.set_stance(SagaUnit.STANCE_AGGRO)
		u._home = u.position
	# P1 濒危优先脱身：Q 落地给 5 秒闪避/移速，绝不朝敌群方向使用。
	if hp_frac < 0.40 and dnf < 160.0 and not _brave_retaliate(u):
		if u.slot_ready(0):
			var flee_dir := u.position - nf
			if flee_dir.length() < 1.0:
				flee_dir = Vector2(-1.0 if u.face_left else 1.0, 0.0)
			var away := u.position + flee_dir.normalized() * 330.0
			if _ai_cast_slot(u, 0, away):         # 凌空闪·朝远离方向逃
				return
		if u.stance != SagaUnit.STANCE_PASSIVE:
			u.set_stance(SagaUnit.STANCE_PASSIVE)   # 避战，免得跑到撤退点又自动索敌回冲
		_ai_move(u, _retreat_point(u,260.0))
		return
	# P2 百步穿杨：只给高价值目标。敌将优先，其次投石车、其他攻城器、远程重火力/精锐冲阵单位。
	if u.slot_ready(3):
		var ult_tgt := _hua_high_value_target(u, 760.0 * _hero_rb(u))
		if ult_tgt != null and _ai_cast_slot(u, 3, ult_tgt.position, ult_tgt):
			return
	# P3 定身神箭：全图可见范围找高价值目标；命中后 SagaUnit 会完成五次跨距锁定平攻，托管期间不改令。
	if u.slot_ready(2):
		var pin_tgt := _hua_high_value_target(u, INF)
		if pin_tgt != null and _ai_cast_slot(u, 2, pin_tgt.position, pin_tgt):
			return
	# P4 健康时被普通近战贴脸：E/R 不浪费给杂兵，改用 Q 拉开并吃满落地身法。
	if melee_threat and u.slot_ready(0):
		var cen := _foe_centroid_within(u.position, 200.0, u.faction)
		var fromp: Vector2 = cen if cen != Vector2.INF else nf
		var kite_dir := u.position - fromp
		if kite_dir.length() < 1.0:
			kite_dir = Vector2(-1.0 if u.face_left else 1.0, 0.0)
		if _ai_cast_slot(u, 0, u.position + kite_dir.normalized() * 330.0):
			return
	# P5 箭雨：优先覆盖最密敌群；新增 50% 减速用于稳线，没高价值目标时也可压住单个来敌。
	if u.slot_ready(1):
		var cc := _densest_foe_pos(u.faction, 100.0)
		if cc == Vector2.INF or u.position.distance_to(cc) > 520.0:
			cc = nf
		if cc != Vector2.INF and u.position.distance_to(cc) <= 520.0:
			if _ai_cast_slot(u, 1, cc):
				return
	# P6 默认平 A 也尽量点高价值；没有高价值才找远程脆皮，最后攻击移动压进弓程。
	var focus := _hua_high_value_target(u, maxf(320.0, u.aggro_range))
	if focus == null:
		focus = _nearest_foe_unit(u.position, u.faction, false, true)
	if focus != null and u._target == null and u.position.distance_to(focus.position) <= u.atk_range + 40.0:
		u.order_attack(focus)
		return
	_ai_push_into_range(u, nf, u.atk_range - 20.0)


## 公孙胜托管只按本方真实可见敌情选落点。prefer_attackers=true 时额外偏向敌将、远程和高频输出者，
## 供黑雨选择“最值得压制的火力群”；百兽仍以纯密度/距离为主。
func _gong_visible_cluster(u: SagaUnit, reach: float, sample_r: float, prefer_attackers := false) -> Dictionary:
	var best := {"pos": Vector2.INF, "count": 0, "hero": false, "attackers": 0, "pressure": 0.0}
	var best_score := -INF
	for anchor in units:
		if not (is_instance_valid(anchor) and anchor.faction != u.faction and anchor.hp > 0.0):
			continue
		if anchor.is_building or anchor.is_resource or anchor.garrisoned or anchor.story_outcome != "" or anchor.is_captive \
				or u.position.distance_to(anchor.position) > reach or not target_visible_to(u, anchor):
			continue
		var count := 0
		var has_hero := false
		var attackers := 0
		var pressure := 0.0
		for foe in units_near(anchor.position, sample_r):
			if is_instance_valid(foe) and foe.faction != u.faction and foe.hp > 0.0 and not foe.is_building \
					and not foe.is_resource and not foe.garrisoned and foe.story_outcome == "" and not foe.is_captive \
					and anchor.position.distance_to(foe.position) <= sample_r and target_visible_to(u, foe):
				count += 1
				has_hero = has_hero or foe.is_hero
				pressure += minf(80.0, foe.atk / maxf(foe.atk_cd, 0.25))
				if foe.is_hero or foe.is_ranged or foe.atk >= 18.0 or foe.atk_cd <= 0.90:
					attackers += 1
		var score := float(count) * 100.0 + (70.0 if has_hero else 0.0) - u.position.distance_to(anchor.position) * 0.015
		if prefer_attackers:
			score += pressure * 2.0 + float(attackers) * 65.0 + (120.0 if has_hero else 0.0)
		if score > best_score:
			best_score = score
			best = {"pos": anchor.position, "count": count, "hero": has_hero,
				"attackers": attackers, "pressure": pressure}
	return best


## 公孙胜·法师：黑雨压制敌方主力火力、冰墙分割道路、百兽奔袭推开冲脸者、画龙点睛召龙助战。
## 全托管时与其他英雄共用动态分路；这里只负责法师自身保命、控场优先级和后排站位。
func _brain_gong(u: SagaUnit) -> void:
	if not is_instance_valid(u) or u.hp <= 0.0:
		return
	var hp_frac := u.hp / u.max_hp
	var threat := _nearest_foe_unit(u.position, u.faction, false, false, true)   # 最近的近战/骑兵威胁
	var nf := _nearest_foe_pos(u.position, u.faction)
	var d_near: float = u.position.distance_to(nf) if nf != Vector2.INF else 1.0e20
	var melee_110: bool = threat != null and u.position.distance_to(threat.position) <= 110.0
	# P1 保命：先以兽群把贴脸者沿身前方向推出去；E 不可用才立冰墙，随后拉开。
	if (hp_frac <= 0.45 or melee_110) and not _brave_retaliate(u):
		if u.stance != SagaUnit.STANCE_PASSIVE:
			u.set_stance(SagaUnit.STANCE_PASSIVE)
		if u.slot_ready(2) and threat != null and target_visible_to(u, threat):
			if _ai_cast_slot(u, 2, threat.position):
				return
		if u.slot_ready(1) and threat != null:
			var awy := (u.position - threat.position).normalized()
			if _ai_cast_slot(u, 1, u.position - awy * 120.0):   # 冰墙横在身前阻路
				return
		_ai_move(u, _retreat_point(u,160.0))
		return
	elif u.stance == SagaUnit.STANCE_PASSIVE:
		u.set_stance(SagaUnit.STANCE_AGGRO)   # 脱离威胁、血也够 → 恢复远程索敌
		u._home = u.position
	# P2 R 画龙点睛：有效战斗已经进入 720 范围且本人没有存活金龙时召唤；不会提前刷新尚在作战的龙。
	if u.slot_ready(3) and _count_owned_summons(u, "dragon") <= 0 \
			and nf != Vector2.INF and d_near <= 720.0:
		if _ai_cast_slot(u, 3, u.position):
			return
	# P3 Q 黑雨：优先罩敌将、远程/高频输出构成的火力群，其次才按人数密度压制普通战阵。
	if u.slot_ready(0):
		var qad: Dictionary = _abilities.get("gong_blackrain", {})
		var qscaled: Dictionary = _scaled_ability(qad, _hero_rb(u), _hero_db(u))
		var qpack := _gong_visible_cluster(u, ability_cast_range(u, qad), float(qscaled.get("radius", 100.0)), true)
		if qpack["pos"] != Vector2.INF and (int(qpack["count"]) >= 2 \
				or bool(qpack["hero"]) or int(qpack["attackers"]) >= 2):
			if _ai_cast_slot(u, 0, qpack["pos"]):
				return
	# P4 E 百兽奔袭：两人以上成团或近身威胁就推；方向取密集点，兽群会把他们统一往外赶。
	if u.slot_ready(2):
		var ead: Dictionary = _abilities.get("gong_slow", {})
		var escaled: Dictionary = _scaled_ability(ead, _hero_rb(u), _hero_db(u))
		var ehalf_width := float((escaled.get("effect", {}) as Dictionary).get("width", 120.0)) * 0.5
		var epack := _gong_visible_cluster(u, ability_cast_range(u, ead), maxf(60.0, ehalf_width))
		if epack["pos"] != Vector2.INF \
				and (int(epack["count"]) >= 2 or u.position.distance_to(epack["pos"]) <= 180.0):
			if _ai_cast_slot(u, 2, epack["pos"]):
				return
	# P5 W 冰墙进攻：利用与 E 一致的320施法距离，提前截断冲锋骑兵，而不是等其贴脸才放。
	if u.slot_ready(1) and threat != null and threat.is_cavalry \
			and u.position.distance_to(threat.position) <= 300.0:
		var awy2 := (u.position - threat.position).normalized()
		var wall_step := clampf(u.position.distance_to(threat.position) * 0.65, 120.0, 260.0)
		if _ai_cast_slot(u, 1, u.position - awy2 * wall_step):
			return
	# P6 站位：太近则后撤一点；够不着且血健康 → 攻击移动压进普通攻击射程。
	if d_near < 160.0 and threat != null:
		_ai_move(u, u.position + (u.position -threat.position).normalized() * 70.0)
	elif d_near > u.atk_range and hp_frac > 0.5:
		_ai_push_into_range(u, nf, u.atk_range - 20.0)


## 宋江·指挥：站队伍质心放光环/群体增益。Q 局部群疗+狂攻 / R 全图英雄急救解控（Q/R 关联冷却）/
## W 在交战最密的己方阵线插忠义旗稳阵 / E 火攻砸敌群。残血贴脸→先自救再撤。
func _brain_song(u: SagaUnit) -> void:
	if not is_instance_valid(u) or u.hp <= 0.0:
		return
	var hpf := u.hp / u.max_hp
	var melee_near := _foe_within(u.position, 60.0, u.faction)
	# P1 退守（残血且贴脸）：先自救 Q / R 再撤（被一两个小兵追且血>1/5 则不撤，靠 P2/P3 边奶边打）
	if hpf < 0.45 and melee_near and not _brave_retaliate(u):
		if u.slot_ready(0):
			if _ai_cast_slot(u, 0, u.position):
				return
		if u.slot_ready(3) and u.slot_has_active(3):
			if _ai_cast_slot(u, 3, u.position):
				return
		if u.stance != SagaUnit.STANCE_PASSIVE:
			u.set_stance(SagaUnit.STANCE_PASSIVE)
		_ai_move(u, _retreat_point(u,120.0))
		return
	elif hpf >= 0.6 and u.stance == SagaUnit.STANCE_PASSIVE:
		u.set_stance(SagaUnit.STANCE_AGGRO)
		u._home = u.position
	# P2 R 号令众将：任意英雄重伤或被关键控制就全图急救；小兵受伤留给局部 Q。
	if u.slot_ready(3) and u.slot_has_active(3):
		if _ally_hero_hurt(u.faction, 0.45) or _ally_hero_command_controlled(u.faction):
			if _ai_cast_slot(u, 3, u.position):
				return
	# P3 Q 替天行道（群体回血+狂攻 60%）
	if u.slot_ready(0):
		var allies := _ally_combat_count_within(u.position, 200.0, u.faction)
		if (allies >= 3 and _foe_within(u.position, 220.0, u.faction)) \
				or _ally_hurt_within(u.position, 200.0, u.faction, 0.6):
			if _ai_cast_slot(u, 0, u.position):
				return
	# P4 W 忠义双旗：优先插在 560 内正受敌军冲击、友军最密的阵线；无交战不浪费。
	if u.slot_ready(1):
		var bp := _best_banner_pos(u.faction, 130.0, 190.0)
		if bp != Vector2.INF and u.position.distance_to(bp) <= 560.0:
			if _ai_cast_slot(u, 1, bp):
				return
	# P5 E 火攻连营（超视距·有 CD 就放：优先砸最密敌群，太远则砸最近敌，≤520）
	if u.slot_ready(2):
		var fp := _densest_foe_pos(u.faction, 100.0)
		if fp == Vector2.INF or u.position.distance_to(fp) > 520.0:
			fp = _nearest_foe_pos(u.position, u.faction)
		if fp != Vector2.INF and u.position.distance_to(fp) <= 520.0:
			if _ai_cast_slot(u, 2, fp):
				return
	# P6 站位：太靠前→退到 buff 圈后沿；掉队→归队；都不满足且敌中距(360,520]→压进火攻射程
	var c := _ally_combat_centroid(u.faction)
	var front := _nearest_foe_pos(u.position, u.faction)
	if front != Vector2.INF and u.position.distance_to(front) < 90.0:
		_ai_move(u, u.position + (u.position -front).normalized() * 70.0)
	elif c != Vector2.INF and u.position.distance_to(c) > 120.0:
		_ai_move(u, c)
	elif front != Vector2.INF and u.position.distance_to(front) <= 520.0:
		_ai_push_into_range(u, front, 340.0)


## 采金循环中的农民（去采 / 运回）→ 进入「相位」彼此穿过，不在矿口/运线上互相卡位。
func _gold_phasing(u: SagaUnit) -> bool:
	return u.is_worker and u._carry_kind == "gold" \
		and (u._state == SagaUnit.ST_GATHER or u._state == SagaUnit.ST_RETURN)


## ---------- 空间网格（邻近查询加速：把分离/光环/索敌从 O(N²) 降到 O(N·k)） ----------

## 每物理帧重建一次：把所有存活(未驻军)单位按 GRID_CELL 分桶；顺带统计机动单位数。
func _grid_build() -> void:
	_occupied_rows.clear()
	_grid.clear()
	_mob_grid.clear()
	_body_grid_liang.clear()
	_body_grid_guan.clear()
	_focus_counts.clear()
	if camera != null:
		var half: Vector2 = get_viewport().get_visible_rect().size * 0.5 / camera.zoom
		_unit_draw_rect = Rect2(camera.view_center() - half, half * 2.0).grow(120.0)
	var mob := 0
	var inv_cell := 1.0 / GRID_CELL
	var lite_fx := _lite_fx
	# The 3D presenter keeps the canvas hidden. Only a visible canvas
	# needs per-actor depth sorting. Visual timers still use the projected
	# visibility test, with exact height lookup near the viewport edges.
	var canvas_depth := world != null and world.visible
	for u_v in units:
		if not is_instance_valid(u_v):
			continue
		var u: SagaUnit = u_v
		var upos: Vector2 = u.position
		var outcome: String = u.story_outcome
		var render_visible: bool = u.fog_visible and not u.garrisoned \
				and (outcome.is_empty() or (outcome != "retreated" and outcome != "embarked")) \
				and (not lite_fx or unit_visual_active(upos))
		if u.visible != render_visible:
			if render_visible:
				u.queue_redraw()
			u.visible = render_visible
			# Visibility callbacks may move a unit; retain the post-change depth.
			upos = u.position
		if canvas_depth:
			var z := clampi(1 + int(to_screen(upos).y), 1, 3400)
			if u.z_index != z:
				u.z_index = z
		if u.hp <= 0.0 or u.garrisoned or not outcome.is_empty() or u.is_resource:
			continue   # 资源点(金矿/林木)从不是分离/索敌/光环目标 → 不入网格，免得林边把桶撑大拖慢邻近查询
		var k := Vector2i(floori(upos.x * inv_cell), floori(upos.y * inv_cell))
		if not u.is_building:
			mob += 1
			var mb: Variant = _mob_grid.get(k)
			if mb != null:
				(mb as Array).append(u)
			else:
				_mob_grid[k] = [u]
			var body_grid: Dictionary = _body_grid_liang if u.faction == SagaUnit.FACTION_LIANG else _body_grid_guan
			var bb: Variant = body_grid.get(k)
			if bb != null:
				(bb as Array).append(u)
			else:
				body_grid[k] = [u]
			var ft = u._target   # 目标可能已在同帧释放；先以 Variant 接住，再做实例有效性检查。
			if ft != null and is_instance_valid(ft):   # 顺路统计「谁被几人锁定」，索敌打分 O(1) 查——别在打分里逐目标扫邻格
				var fid: int = (ft as SagaUnit).entity_id
				_focus_counts[fid] = int(_focus_counts.get(fid, 0)) + 1
		var gb: Variant = _grid.get(k)
		if gb != null:
			(gb as Array).append(u)
		else:
			_grid[k] = [u]
	_mob_count = mob
	var lite_threshold := LITE_FX_FULL_AUTO_THRESHOLD if _full_auto() else LITE_FX_MOB_THRESHOLD
	_lite_fx = mob > lite_threshold
	_impact_fx_frame = 0
	_damage_fx_frame = 0


func defer_far_tree_sway(tree: SagaUnit) -> bool:
	if not _defer_tree_sway or camera == null or tree.radius > 40.0 or tree.get_viewport() != get_viewport():
		return false
	if _tree_sway_bounds(get_viewport().get_visible_rect()).has_point(tree.get_global_transform_with_canvas().origin):
		_deferred_tree_sway.erase(tree.entity_id)
		return false
	_deferred_tree_sway[tree.entity_id] = tree
	return true


func _tree_sway_bounds(view: Rect2) -> Rect2:
	# The projected crown and ground shadow extend beyond the tree's origin.
	return view.grow(TREE_SWAY_VIEW_MARGIN * maxf(1.0, maxf(camera.zoom.x, camera.zoom.y)))


func _refresh_deferred_tree_sway() -> void:
	if _deferred_tree_sway.is_empty() or not is_inside_tree() or not is_instance_valid(camera):
		return
	var viewport := get_viewport()
	var view := viewport.get_visible_rect()
	var canvas := viewport.get_canvas_transform()
	if view == _tree_sway_view and canvas == _tree_sway_canvas:
		return
	_tree_sway_view = view
	_tree_sway_canvas = canvas
	var bounds := _tree_sway_bounds(view)
	for id in _deferred_tree_sway.keys():
		var tree: SagaUnit = _deferred_tree_sway[id]
		if not is_instance_valid(tree) or tree.get_viewport() != viewport:
			_deferred_tree_sway.erase(id)
		elif bounds.has_point(tree.get_global_transform_with_canvas().origin):
			_deferred_tree_sway.erase(id)
			tree.queue_redraw()


func unit_visual_active(world_pos: Vector2) -> bool:
	if not _lite_fx:
		return true
	# Projecting onto terrain only moves the point upward, by at most
	# MAX_HEIGHT. Only the two horizontal edge strips need a height lookup.
	var flat := GameMap.ISO * world_pos
	var top := _unit_draw_rect.position.y
	var bottom := _unit_draw_rect.end.y
	const RISE := preload("res://chronicle/core/liangshan_height.gd").MAX_HEIGHT
	if flat.x < _unit_draw_rect.position.x or flat.x >= _unit_draw_rect.end.x or flat.y < top:
		return false
	if flat.y - RISE >= top and flat.y < bottom:
		return true
	return _unit_draw_rect.has_point(to_screen(world_pos))


# Custom ranges may exceed the map. Order matters when two candidates
# tie. Reuse occupied buckets in exactly the old y, x, insertion sequence.
func _wide_candidates(cx:int,cy:int,rr:int,foe_of:Variant=null)->Array:
	if _occupied_rows.size()!=_grid.size():
		_occupied_rows=_grid.keys()
		_occupied_rows.sort_custom(func(a:Vector2i,b:Vector2i):return a.y<b.y if a.y!=b.y else a.x<b.x)
	var result:Array=[]
	for k:Vector2i in _occupied_rows:
		if absi(k.x-cx)>rr or absi(k.y-cy)>rr:continue
		var bucket:Array=_grid[k]
		if foe_of==null:
			result.append_array(bucket)
		else:
			for u in bucket:
				if is_instance_valid(u) and u.faction!=foe_of:result.append(u)
	return result


## 返回 pos 半径 radius 内(按网格粗筛、含相邻格)的候选单位；调用方自行做精确距离判定。
func units_near(pos: Vector2, radius: float) -> Array:
	if _grid.is_empty():
		return units   # 网格尚未构建(自检/首帧)→退回全表，正确性优先(调用方有精确距离判定)
	var out: Array = []
	var inv_cell := 1.0 / GRID_CELL
	var rr := ceili(radius * inv_cell)
	var cx := floori(pos.x * inv_cell)
	var cy := floori(pos.y * inv_cell)
	if rr>=9 and _grid.size()<(2*rr+1)*(2*rr+1):return _wide_candidates(cx,cy,rr)
	for gy in range(cy - rr, cy + rr + 1):
		for gx in range(cx - rr, cx + rr + 1):
			var bucket: Variant = _grid.get(Vector2i(gx, gy))
			if bucket != null:
				out.append_array(bucket)
	return out


## Collect only valid instances of other factions, preserving grid/bucket order.
## Faction is read on every query; capture/conversion and edited grids are immediate.
func enemy_candidates_near(pos: Vector2, radius: float, faction: int) -> Array:
	var out: Array = []
	if _grid.is_empty():
		for u in units:
			if is_instance_valid(u) and u.faction != faction: out.append(u)
		return out
	var inv_cell := 1.0 / GRID_CELL
	var rr := ceili(radius * inv_cell)
	var cx := floori(pos.x * inv_cell)
	var cy := floori(pos.y * inv_cell)
	if rr>=9 and _grid.size()<(2*rr+1)*(2*rr+1):return _wide_candidates(cx,cy,rr,faction)
	for gy in range(cy - rr, cy + rr + 1):
		for gx in range(cx - rr, cx + rr + 1):
			var bucket: Variant = _grid.get(Vector2i(gx, gy))
			if bucket == null: continue
			for u in bucket:
				if is_instance_valid(u) and u.faction != faction: out.append(u)
	return out


## 只在下一步落入原分离圈时调用。近战转身或换目标会恢复原间距，
## 此时允许从重叠处逐步向外退，但不能向内走再从敌人背后穿出。
static func _blocks_contact_step(mover: SagaUnit, other: SagaUnit, after: Vector2, d2: float, normal: float, pursuit: SagaUnit = null) -> bool:
	if mover.faction == other.faction: return false
	var gap := SagaUnit.engaged_gap(mover, other, normal, pursuit)
	var before := mover.position - other.position
	var before2 := before.length_squared()
	var step := after - before
	if d2 < gap * gap:
		return d2 <= before2 + 0.0001 or before.dot(step) < 0.0
	# 两端都能落脚时还需排除弦穿过接触圈的情形。最近点在端点时无需再算。
	if before.dot(step) >= 0.0 or after.dot(step) <= 0.0: return false
	var cross := before.cross(after)
	return cross * cross < gap * gap * step.length_squared()


## 轻量身体阻挡：敌对机动单位不能互相穿身；友军仍交给软分离，避免大编队堵死。
func can_unit_step(mover: SagaUnit, next: Vector2) -> bool:
	if mover == null or not is_instance_valid(mover):
		return false
	var route := mover.map if mover.map else map
	if route and route.clearance and mover.movement_profile=="land" and not route.clearance.clear(mover.position,next,mover.radius):
		return false
	if _grid.is_empty():
		for other in units:   # 首帧/自检兜底；正常物理帧都走下方零分配网格查询。
			if other == mover or not is_instance_valid(other) or other.hp <= 0.0 or other.garrisoned or other.story_outcome != "" \
					or other.is_building or other.is_resource or other.faction == mover.faction or other.movement_profile != mover.movement_profile:
				continue
			var diff: Vector2 = next - other.position
			var min_d: float = mover.radius + other.radius + 2.0
			var d2 := diff.length_squared()
			if d2 < min_d * min_d and _blocks_contact_step(mover, other, diff, d2, min_d):
				return false
		return true
	var blockers: Dictionary = _body_grid_guan if mover.faction == SagaUnit.FACTION_LIANG else _body_grid_liang
	if blockers.is_empty():
		return true
	var m_rad := mover.radius
	var m_prof := mover.movement_profile
	var inv_cell := 1.0 / GRID_CELL
	var rr := ceili((m_rad + 34.0) * inv_cell)
	var cx := floori(next.x * inv_cell)
	var cy := floori(next.y * inv_cell)
	# Most candidates share nearby buckets but are still outside contact distance.
	# Inspect live activity and movement profile only when the bodies overlap.
	var span := 2 * rr + 1
	if blockers.size() < span * span:
		for cell: Vector2i in blockers:
			if absi(cell.x - cx) > rr or absi(cell.y - cy) > rr:
				continue
			for other_v in blockers[cell]:
				if not is_instance_valid(other_v):
					continue
				var other: SagaUnit = other_v
				var diff: Vector2 = next - other.position
				var min_d: float = m_rad + other.radius + 2.0
				var d2 := diff.length_squared()
				if d2 < min_d * min_d and not (other.hp <= 0.0 or other.garrisoned \
						or not other.story_outcome.is_empty() or other.movement_profile != m_prof) \
						and _blocks_contact_step(mover, other, diff, d2, min_d):
					return false
		return true
	for gy in range(cy - rr, cy + rr + 1):
		for gx in range(cx - rr, cx + rr + 1):
			var bucket: Variant = blockers.get(Vector2i(gx, gy))
			if bucket == null:
				continue
			for other_v in bucket:
				if not is_instance_valid(other_v):
					continue
				var other: SagaUnit = other_v
				var diff: Vector2 = next - other.position
				var min_d: float = m_rad + other.radius + 2.0
				var d2 := diff.length_squared()
				if d2 < min_d * min_d and not (other.hp <= 0.0 or other.garrisoned \
						or not other.story_outcome.is_empty() or other.movement_profile != m_prof) \
						and _blocks_contact_step(mover, other, diff, d2, min_d):
					return false
	return true


func _separation_pass(_delta: float) -> void:
	# 分离是软约束：常规规模逐帧；超过 320 名机动单位后分三组轮询（每组 20Hz）。
	# 位移/攻击仍是 60Hz，这里只给每对重叠单位隔几帧做一次位置校正。
	_sep_phase = (_sep_phase + 1) % 3
	# Packed neighbors also save work in compact desktop encounters such as
	# the 53-mover arena. Small groups need more overlap to repay setup.
	var populated_cells := _mob_grid.size()
	if _mob_count <= 320 and ((_mob_count >= 64 and populated_cells * 2 < _mob_count) \
			or (_mob_count >= 48 and populated_cells * 5 < _mob_count * 2 and DesktopHost.supported)):
		preload("res://chronicle/core/crowd_separation.gd").solve(units, _mob_grid, map, GRID_CELL)
		return
	var stagger := _mob_count > 320
	for a: SagaUnit in units:
		if a.is_building or a.is_resource or a.hp <= 0.0 or a.garrisoned or a.story_outcome != "":
			continue
		if a.dashing():continue
		var aid := a.entity_id
		if stagger and aid % 3 != _sep_phase:
			continue
		# Only contact can require orders, routes or stance checks. No unit
		# moves inside this scan before the first contact, so evaluate once there.
		var in_contact := false
		var a_mv := false
		var a_hold := false
		var a_march := false
		var a_walking := false
		var a_phase := false
		var a_pos := a.position
		var a_radius := a.radius
		var a_profile := a.movement_profile
		var cx := int(floor(a_pos.x / GRID_CELL))
		var cy := int(floor(a_pos.y / GRID_CELL))
		# 所有机动单位半径 <=20，两身体的分离距离 < GRID_CELL，查 3×3 桶足够。
		for gy in range(cy - 1, cy + 2):
			for gx in range(cx - 1, cx + 2):
				var bucket_v: Variant = _mob_grid.get(Vector2i(gx, gy))
				if bucket_v == null:
					continue
				var bucket: Array = bucket_v
				for b: SagaUnit in bucket:
					if b.entity_id <= aid:continue
					var b_pos := b.position
					var diff := a_pos - b_pos
					var d2 := diff.length_squared()
					var min_d := a_radius + b.radius + 2.0
					if d2 >= min_d * min_d or d2 <= 0.0001:
						continue
					if not b.story_outcome.is_empty() or b.movement_profile != a_profile or b.dashing():
						continue
					min_d = SagaUnit.press_gap(a, b, min_d)
					if d2 >= min_d * min_d: continue
					if not in_contact:
						in_contact = true
						a_mv = a._state == SagaUnit.ST_MOVE or a._state == SagaUnit.ST_AMOVE or a._state == SagaUnit.ST_CHASE or a._state == SagaUnit.ST_FOLLOW
						a_hold = a.is_holding_ground()
						a_march = a_mv and a.is_player_marching()
						a_walking = a.walking_route()
						a_phase = _gold_phasing(a)
					if a_phase and _gold_phasing(b):
						continue
					if (a.is_noncombat or b.is_noncombat) and SagaUnit.shares_shore_escort_lane(a, b):
						continue
					var d := sqrt(d2)
					var b_mv := b._state == SagaUnit.ST_MOVE or b._state == SagaUnit.ST_AMOVE or b._state == SagaUnit.ST_CHASE or b._state == SagaUnit.ST_FOLLOW
					var aw := 0.5
					var bw := 0.5
					var b_hold := b.is_holding_ground()
					var b_march := b_mv and b.is_player_marching()
					if a_hold != b_hold:
						aw = SagaUnit.HOLD_SEPARATION_SHARE if a_hold else 1.0 - SagaUnit.HOLD_SEPARATION_SHARE
						bw = 1.0 - aw
					elif a_mv and not b_mv:
						bw = SagaUnit.idle_separation_share(b, b_pos, -diff) if a_march and a.faction == b.faction else 0.15
						aw = 1.0 - bw
					elif b_mv and not a_mv:
						aw = SagaUnit.idle_separation_share(a, a_pos, diff) if b_march and b.faction == a.faction else 0.15
						bw = 1.0 - aw
					var dirn := diff / d
					if a_mv and b_mv and a._march_id > 0 and a._march_id == b._march_id \
							and a._state == b._state and (a._state == SagaUnit.ST_MOVE or a._state == SagaUnit.ST_AMOVE):
						min_d *= 0.84
						if d >= min_d: continue
					elif a_mv != b_mv and not a_hold and not b_hold:
						min_d = SagaUnit.march_clearance(a, b, min_d) if a_mv else SagaUnit.march_clearance(b, a, min_d)
						if d >= min_d: continue
					var overlap := min_d - d
					var ap := a_pos + dirn * overlap * aw
					var bp := b_pos - dirn * overlap * bw
					var a_map := a.map if map.hero_route and a.map else map
					var b_map := b.map if map.hero_route and b.map else map
					var b_walking := a.faction == b.faction and b.walking_route()
					if a_walking and b_walking and a.faction == b.faction:
						var delta := SagaUnit.march_passing_step(a, a_pos, b, b_pos, dirn, overlap, aw, a_map if a_map == b_map else map)
						ap += Vector2(delta.x,delta.y)
						bp += Vector2(delta.z,delta.w)
					elif a.faction == b.faction and (a_walking or a.closing_on_ally(dirn)) and b.protects_position():
						bp = b_pos
						ap = SagaUnit.separation_yield_position(a, a_pos, b, b_pos, a_pos+dirn*overlap, overlap, a_map, true)
					elif a.faction == b.faction and (b_walking or b.closing_on_ally(-dirn)) and a.protects_position():
						ap = a_pos
						bp = SagaUnit.separation_yield_position(b, b_pos, a, a_pos, b_pos-dirn*overlap, overlap, b_map, true)
					elif (a_hold and not b_hold) or (b_march and not a_mv):
						bp = SagaUnit.separation_yield_position(b, b_pos, a, a_pos, bp, overlap, b_map)
						ap = SagaUnit.idle_door_position(a, a_pos, b, b_pos, ap, a_map)
					elif (b_hold and not a_hold) or (a_march and not b_mv):
						ap = SagaUnit.separation_yield_position(a, a_pos, b, b_pos, ap, overlap, a_map)
						bp = SagaUnit.idle_door_position(b, b_pos, a, a_pos, bp, b_map)
					a_pos=a_map.separate_body(a_pos,ap,a_profile,a_radius)
					var free_b:=b_map.separate_body(b_pos,bp,a_profile,b.radius)
					if free_b!=b_pos:b.position=free_b
		if a.position != a_pos:
			a.position = a_pos


## ---------- 选取与指挥 ----------

## 旧安卓 APK 的 Settings Autoload 在内容补丁挂载前已经实例化，没有 1.6 新增的物品键位接口。
## 热更新继续沿用固定默认键，避免按键事件调用不存在的方法。
func _item_slot_for_event_compat(event: InputEventKey) -> int:
	if Settings.has_method("item_slot_for_event"):
		return int(Settings.call("item_slot_for_event", event))
	var legacy_keys := [KEY_Z, KEY_X, KEY_C, KEY_V, KEY_B, KEY_N]
	return legacy_keys.find(event.keycode)


func _cancel_desktop_press() -> void:
	_desktop_press_story = ""
	_dragging = false
	_desktop_press_actor = null


func _desktop_leave() -> void:
	_hold_move = null
	# The release may be swallowed by the window boundary. Drop an active
	# line drag as well as the marquee, but keep a pending first click armed.
	if level != null and level.has_method("cancel_hook_drag"):
		level.cancel_hook_drag()
	_last_group_key=-1
	_last_hero_key=""
	# An ordinary click-to-cast stays armed across the edge. A pending
	# key release must never survive a pause or a trip outside the client.
	if _release_cast_key != KEY_NONE: _disarm_ability()
	# Edge scrolling separately samples the desktop pointer.
	_cancel_desktop_press()
	if overlay is Overlay:
		overlay.pointer = Vector2(-1, -1)
		overlay.pointer_actor = null
		overlay.hover_unit = null


func _input(event: InputEvent) -> void:
	if _hold_move and not _hold_move.accept(self, event):
		_hold_move = null
	# Only two consecutive plain recalls form a camera gesture. Assigning a
	# group, selecting a unit or switching to another key breaks the pair.
	if not touch_orders and not _touch_mode and (_last_group_key>=0 or not _last_hero_key.is_empty()):
		if event is InputEventMouseButton and event.pressed:
			_last_group_key=-1
			_last_hero_key=""
		elif event is InputEventKey and event.pressed and not event.echo:
			var code:int=event.keycode
			var plain:bool=not (event.shift_pressed or event.ctrl_pressed or event.meta_pressed or event.alt_pressed)
			if not plain or code not in [KEY_0+_last_group_key,KEY_KP_0+_last_group_key]:
				_last_group_key=-1
			if not plain or code!=KEY_F1+_last_hero_slot:
				_last_hero_key=""
	if _release_cast_key != KEY_NONE and event is InputEventKey and not event.pressed and event.keycode == _release_cast_key:
		_release_aim()
		get_viewport().set_input_as_handled()
		return
	if touch_orders and touch_orders.motion_or_end(event):
		get_viewport().set_input_as_handled()
		return
	if touch_orders and mission and mission.touch_notes and mission.touch_notes.input(mission, event):
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouse and event.device != InputEvent.DEVICE_ID_EMULATION and overlay is Overlay:
		overlay.pointer = event.position
		if not touch_orders and not _touch_mode:
			if not get_viewport().get_visible_rect().has_point(event.position):
				_desktop_leave()
				if event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
					get_viewport().set_input_as_handled()
				return
	if level != null and level.has_method("continue_hook_line") and phase == Phase.FIGHT \
			and not get_tree().paused and not _run_capture_input_closed() and _gameplay_rng_issue.is_empty():
		if level.continue_hook_line(self, event):
			get_viewport().set_input_as_handled()
			return
	# GUI tooltips consume ui_cancel before _unhandled_input. Keep the battle's
	# cancel/pause command available even while a mission tooltip is showing.
	# Paused menus retain their own Escape handling in SagaHUD/SettingsPanel.
	# A right-click also cancels targeting over the SagaHUD, where GUI eats the release.
	var esc: bool = event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE
	var selecting := _dragging and not _touch_mode
	# Only a press that reached the battlefield can start a desktop marquee.
	# Finish it before a HUD Control can consume the release and leave it stuck.
	if selecting and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT \
			and not event.pressed and _desktop_picker():
		_finish_desktop_selection(event)
		get_viewport().set_input_as_handled()
		return
	var cancel_click: bool = event is InputEventMouseButton and event.pressed \
		and event.button_index == MOUSE_BUTTON_RIGHT and (selecting or is_armed())
	if not esc and not cancel_click:
		return
	# 指向过程中右击小地图交给其 GUI 移镜，战场上的右击仍可取消指向。
	if cancel_click and not selecting and pointing_spell() and hud != null \
			and is_instance_valid(hud.minimap) and hud.minimap.contains_pixel(event.position):
		return
	if get_tree().paused or _run_capture_input_closed() or not _gameplay_rng_issue.is_empty():
		return
	if phase != Phase.FIGHT:
		return
	if selecting or is_armed():
		cancel_armed()
	elif economy and _worker_cat != "":
		_worker_back()
	elif esc and (not selection.is_empty() or is_instance_valid(_inspect_unit)):
		# 清空当前选择和敌方查看，保留数字编队、已有指令和镜头。
		_set_selection([])
	else:
		_open_pause()
	get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if _run_capture_input_closed(): return
	if touch_orders:
		if event is InputEventScreenTouch:
			if touch_orders.start(event):get_viewport().set_input_as_handled()
			return
		if event is InputEventScreenDrag or (event is InputEventMouse and event.device==InputEvent.DEVICE_ID_EMULATION):return
	if not _gameplay_rng_issue.is_empty(): return
	# 开战(FIGHT)之前一律不接收对单位的操作：旁白/布阵/结算阶段不能选取或指挥单位。
	# （镜头平移缩放在 RTSCamera 里另行处理，「开战」按钮是 SagaHUD 控件，二者不受影响。）
	if phase != Phase.FIGHT:
		return
	# 桌面端纯键鼠：丢弃一切触摸事件（不切触屏布局、不复位框选/施法）。触摸经鼠标模拟仍当点击用。
	if not _allow_touch and (event is InputEventScreenTouch or event is InputEventScreenDrag):
		return
	# 真实鼠标恢复键鼠语义；触屏合成的鼠标(device=-1)仍沿用触屏模式。
	if event is InputEventMouse and event.device != InputEvent.DEVICE_ID_EMULATION and _touch_mode:
		_touch_mode = false
		_dragging = false
		_box_mode = false
		_panning = false
		camera.touch_mode = false
		if hud != null:
			hud.set_touch_ui(false)
	if event is InputEventScreenTouch:
		if not _touch_mode:
			_touch_mode = true   # 进入触摸交互模式 → 通知 SagaHUD 切到触屏布局（屏上操作栏/编队条/长按出说明）
			camera.touch_mode = true
			if hud != null:
				hud.set_touch_ui(true)
		if event.pressed and event.index >= 1:
			_dragging = false   # 第二指按下 → 双指手势（缩放/平移），取消单指框选/平移，交给相机
			_box_mode = false
			_panning = false
	# 触屏单指拖动：未进入框选 → 「拖地图」（相机平移）；长按后进入框选 → 拖出选择框。
	# 用 cursor_point()（随触摸模拟跟手）与既有框选同坐标系；平移用屏幕增量 relative/zoom。
	if event is InputEventScreenDrag and event.index == 0 and _touch_mode and _dragging:
		_drag_cur = cursor_point()
		if _build_armed != "":
			overlay.queue_redraw()   # 建造选址：单指拖动只移动虚影，不拖地图
		elif _ability_armed != "" or _item_armed != "":
			overlay.queue_redraw()   # 技能瞄准：单指拖动只移动准星，不拖地图（松手才放招）
		elif _box_mode:
			overlay.queue_redraw()
		elif _panning or _drag_from.distance_to(_drag_cur) > 12.0:
			_panning = true
			camera.position -= event.relative / camera.zoom.x
			camera.clamp_to_limits()
		return
	if event is InputEventMouseButton:
		if event.button_index != MOUSE_BUTTON_LEFT and event.button_index != MOUSE_BUTTON_RIGHT:
			return
		if event.pressed and event.canceled and not _touch_mode:
			return
		if not event.pressed and not _touch_mode:
			if _dragging and event.button_index == MOUSE_BUTTON_LEFT:
				_finish_desktop_selection(event)
			return
		# Use the reported desktop click even if the pointer moved before dispatch.
		var snap:=_build_armed=="" and _trap_armed=="" and not _patrol_armed and _field_order_armed!="move"
		# A terrain skill should aim at the cursor, even over a friend's head.
		# All 3D maps have a picker, independently of their navigation grids.
		var desktop := _desktop_picker()
		if desktop and snap and (_ability_armed != "" or _item_armed != ""):
			snap = _aim_spec().get("target", "point") == "unit"
		var exact:=snap and desktop
		var projected:bool=snap and (event.button_index==MOUSE_BUTTON_LEFT or (exact and event.button_index==MOUSE_BUTTON_RIGHT)) and is_instance_valid(viewport_bridge) and viewport_bridge.has_method("pick_actor")
		var hit:SagaUnit=viewport_bridge.pick_actor(event.position) if projected else null
		if exact and _amove_armed and not _projected_enemy(hit):
			hit = null
		var actor:=hit
		var p:Vector2=to_screen(actor.position) if actor else pointer_point(event.position,snap and not projected)
		if actor and (actor.faction!=SagaUnit.FACTION_LIANG or actor.is_resource or actor.story_outcome!=""):
			actor=null
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				if event.device != InputEvent.DEVICE_ID_EMULATION and level.has_method("begin_armed_hook_line"):
					if level.begin_armed_hook_line(self, p):
						return
				# Keep the armed command and the existing order queue on a miss.
				# A picked enemy has its own position even above the horizon.
				if desktop and not hit and (_build_armed != "" or _trap_armed != "" \
						or _field_order_armed == "move" or _patrol_armed or _amove_armed) \
						and not _accept_order_ground(event.position, p):
					return
				if _build_armed != "":
					if _touch_mode:
						# 触屏：按下开始「拖动选址」，松手才落地（见下方 release 分支）；其间虚影跟手。
						_dragging = true
						_drag_from = p
						_drag_cur = p
						_box_mode = false
						_panning = false
						_press_ms = Time.get_ticks_msec()
						overlay.queue_redraw()
					else:
						_try_place_building(p)
					return
				if _trap_armed != "":
					if _touch_mode:
						_dragging = true
						_drag_from = p
						_drag_cur = p
						_box_mode = false
						_panning = false
						_press_ms = Time.get_ticks_msec()
						overlay.queue_redraw()
					else:
						_try_place_trap(p)
					return
				if _ability_armed != "":
					if _touch_mode:
						# 触屏：按下开始「拖动瞄准」，松手才放招——可先按下技能再拖到合适落点(见 release 分支)
						_dragging = true
						_drag_from = p
						_drag_cur = p
						_box_mode = false
						_panning = false
						_press_ms = Time.get_ticks_msec()
						overlay.queue_redraw()
					elif exact or _accept_order_ground(event.position, p):
						_cast_armed_at(p, exact, hit)
					return
				if _item_armed != "":
					if _touch_mode:
						_dragging = true
						_drag_from = p
						_drag_cur = p
						_box_mode = false
						_panning = false
						_press_ms = Time.get_ticks_msec()
						overlay.queue_redraw()
					elif exact or _accept_order_ground(event.position, p):
						_cast_item_armed_at(p, exact, hit)
						if not _gameplay_rng_issue.is_empty(): return
					return
				if confirm_armed_march(p, event.shift_pressed, exact, hit):
					return
				if _repair_armed:
					_order_repair_at(p,event.shift_pressed,exact,actor)
					_disarm_repair()
					return
				if _garrison_armed:
					_order_garrison_at(p,event.shift_pressed,exact,actor)
					_disarm_garrison()
					return
				if (event.double_click or event.ctrl_pressed or event.meta_pressed) and not _touch_mode:
					var du := actor if (actor or exact) else _unit_at(p)
					if not exact and du == null and DesktopHost.supported:
						du = _friendly_building_at(p, true)
					if du != null and not du.is_constructing:
						_select_all_type(du, event.shift_pressed)
						return
				_dragging = true
				if desktop:
					_desktop_press_actor = hit
					_desktop_press_story = ""
					if mission and not (event.shift_pressed or event.alt_pressed or event.ctrl_pressed or event.meta_pressed or event.double_click) and viewport_bridge.has_method("story_press"):
						_desktop_press_story = viewport_bridge.story_press(event.position, not is_instance_valid(hit))
				_drag_from = p
				_drag_cur = p if _touch_mode else event.position
				_box_mode = false
				_panning = false
				_press_ms = Time.get_ticks_msec()
			elif _dragging:
				_dragging = false
				overlay.queue_redraw()
				if _build_armed != "" and _touch_mode:
					# 触屏：松手 → 在虚影处落地（无效则保留 armed，可重选址或点「取消」）
					_try_place_building(_drag_cur)
				elif _ability_armed != "" and _touch_mode:
					# 触屏：松手 → 在准星(手指当前处)放招（按下后可拖动调整落点/贴边滚屏，松手才结算）
					_cast_armed_at(p)
				elif _item_armed != "" and _touch_mode:
					_cast_item_armed_at(p)
					if not _gameplay_rng_issue.is_empty(): return
				elif _trap_armed != "" and _touch_mode:
					# 触屏：松手 → 在虚影处布置陷阱（无效则保留 armed，可重选址或点「取消」）
					_try_place_trap(_drag_cur)
				elif _touch_mode:
					if _box_mode:
						if _drag_from.distance_to(p) >= 8.0:
							_box_select(_rect_from(_drag_from, p), event.shift_pressed)
						_box_mode = false           # 长按框选完成
					elif _panning:
						_panning = false            # 拖地图结束
					else:
						_touch_tap_or_double(p, event.shift_pressed, actor)   # 轻点：双击选同类 / 否则点选即下令
		elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			if is_armed():
				cancel_armed()
				return
			if event.alt_pressed and event.device != InputEvent.DEVICE_ID_EMULATION \
					and level.has_method("begin_hook_line") and level.begin_hook_line(self, p):
				return
			if exact:
				var node:=hit if hit and hit.is_resource else null
				var steer: bool = Settings.hold_to_move and not touch_orders and not hit and not event.canceled \
						and event.device != InputEvent.DEVICE_ID_EMULATION and not event.shift_pressed \
						and not event.meta_pressed and not event.ctrl_pressed and not event.alt_pressed
				_issue_context_order(p,event.shift_pressed,event.device!=InputEvent.DEVICE_ID_EMULATION,node,event.alt_pressed,event.position,true,hit,steer)
			else:_issue_order(p, event.shift_pressed, event.device != InputEvent.DEVICE_ID_EMULATION, event.alt_pressed, event.position)
	elif event is InputEventKey and event.pressed and not event.echo:
		var kc: int = event.keycode
		var item_slot := _item_slot_for_event_compat(event)
		var num := -1
		if kc >= KEY_0 and kc <= KEY_9:
			num = kc - KEY_0
		elif kc >= KEY_KP_0 and kc <= KEY_KP_9:
			num = kc - KEY_KP_0
		if num >= 0:
			if event.ctrl_pressed or event.meta_pressed:
				_assign_group(num)
			elif event.shift_pressed:
				_add_to_group(num)
			else:
				_recall_group(num)
		elif kc >= KEY_F1 and kc <= KEY_F4 and (event.ctrl_pressed or event.meta_pressed):
			_save_camera_loc(kc - KEY_F1 + 1)
		elif kc >= KEY_F1 and kc <= KEY_F4 and event.shift_pressed:
			_jump_camera_loc(kc - KEY_F1 + 1)
		elif kc >= KEY_F1 and kc <= KEY_F8:
			_select_hero_by_index(kc - KEY_F1)
			if not _gameplay_rng_issue.is_empty(): return
		elif kc == KEY_F10 and kc not in Settings.keybinds.values() and is_instance_valid(hud.defense_watch) \
				and not (event.ctrl_pressed or event.alt_pressed or event.meta_pressed or event.shift_pressed):
			toggle_defense_speed()
		elif Settings.key_matches(event, "alert"):
			_jump_alert_or_home()
		elif Settings.key_matches(event, "base"):
			var base := main_base()
			if base != null and base.story_outcome == "" and not base.garrisoned:
				cancel_armed()
				focus_unit(base)
			elif hud != null:
				hud.show_order_hint(Localize.text("当前没有可选的基地"), 1.2)
		elif Settings.key_matches(event, "move"):
			arm_field_order("move")
		elif Settings.key_matches(event, "follow"):
			arm_field_order("follow")
		elif Settings.key_matches(event, "amove"):
			if Settings.quick_amove and not touch_orders and _desktop_picker():
				_quick_amove(event)
			else:
				arm_amove()
		elif Settings.key_matches(event, "stop"):
			_order_stop()
		elif Settings.key_matches(event, "hold"):
			_order_hold_position()
		elif Settings.key_matches(event, "patrol"):
			arm_patrol()
		elif Settings.key_matches(event, "stance"):
			_cycle_stance()
		elif Settings.key_matches(event, "auto"):
			if hud != null and int(Settings.auto_micro_level) > 0:   # 「无托管」档关闭 T 热键
				if event.shift_pressed:
					hud._toggle_all_auto()        # Shift+T：全军托管
				else:
					hud.toggle_auto_selected()    # T：托管选中英雄（单个 / 编队）
		elif Settings.key_matches(event, "demolish") or (Settings.key_for("demolish") == KEY_DELETE and kc == KEY_BACKSPACE and not Settings.keybinds.values().has(kc)):
			delete_selected(event.shift_pressed)   # 拆除选中己方单位/建筑（Mac 上 Delete 即 Backspace；Shift 跳过确认）
			if not _gameplay_rng_issue.is_empty(): return
		elif item_slot >= 0:
			use_item_hotkey(item_slot)
			if not _gameplay_rng_issue.is_empty(): return
		elif Settings.key_matches(event, "command_0"):
			_command_hotkey(0, event.shift_pressed, kc)
		elif Settings.key_matches(event, "command_1"):
			_command_hotkey(1, event.shift_pressed, kc)
		elif Settings.key_matches(event, "command_2"):
			_command_hotkey(2, event.shift_pressed, kc)
		elif Settings.key_matches(event, "command_3"):
			_command_hotkey(3, event.shift_pressed, kc)
		elif Settings.key_matches(event, "subgroup"):
			_cycle_subgroup(event.shift_pressed, event.ctrl_pressed or event.meta_pressed)
		elif Settings.key_matches(event, "idle_worker") \
				or (Settings.key_for("idle_worker") == KEY_PERIOD and kc == KEY_COMMA and not Settings.keybinds.values().has(kc)):
			_cycle_idle_worker(DesktopHost.supported and event.shift_pressed)


## 「圈中带点」指向光标：注册到 CURSOR_CROSS 形状上。攻击移动(A)与指向施法
## 已经把光标切到 CURSOR_CROSS，于是这两种指令自动显示此光标，松手即恢复箭头。
func _install_target_cursor() -> void:
	_cursor_resources_released = false
	if DisplayServer.get_name() == "headless":
		return
	var sz := 30
	var c := Vector2(sz * 0.5, sz * 0.5)
	var cache := _CursorImageCache.images
	var img: Image = cache.get("target")
	if img == null:
		img = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
		for y in range(sz):
			for x in range(sz):
				var d := Vector2(x + 0.5, y + 0.5).distance_to(c)
				if d >= 10.5 and d <= 12.5:
					img.set_pixel(x, y, Color(1, 1, 1, 0.95))        # 外圈（白）
				elif (d >= 9.0 and d < 10.5) or (d > 12.5 and d <= 14.0):
					img.set_pixel(x, y, Color(0.05, 0.05, 0.05, 0.7)) # 外圈描边
				elif d <= 2.2:
					img.set_pixel(x, y, Color(1, 1, 1, 0.95))        # 中心点
				elif d <= 3.4:
					img.set_pixel(x, y, Color(0.05, 0.05, 0.05, 0.7)) # 中心点描边
		cache["target"] = img
		# 情境悬停光标：每种动作=不同颜色+不同图标，一眼区分。
		# 选取用「中性白」而非绿——把绿色让给「林木采集」，避免悬停树/空地都是绿环分不清。
		cache["attack"] = _ring_cursor(Color(1.0, 0.28, 0.22), "dot")
		cache["gather_wood"] = _ring_cursor(Color(0.38, 0.86, 0.30), "tree")   # 林木：绿环+松树
		cache["gather_gold"] = _ring_cursor(Color(1.0, 0.82, 0.18), "coin")   # 金矿：金环+金锭
		cache["rally"] = _ring_cursor(Color(0.42, 0.93, 0.84), "flag")        # 生产建筑的资源集结点
		cache["repair"] = _ring_cursor(Color(0.4, 0.85, 1.0), "plus")          # 修理：天蓝环+加号
		cache["garrison"] = _ring_cursor(Color(0.62, 0.64, 1.0), "door")      # 驻军：靛蓝环+拱门
		cache["follow"] = _ring_cursor(_order_color("follow"), "follow")
		cache["select"] = _ring_cursor(Color(0.94, 0.94, 0.80), "")           # 选取：中性米白环
	# The window system reads cursor pixels on the CPU. Keep the generated
	# image here so registering or changing a cursor needs no GPU readback.
	_target_cursor = img
	Input.set_custom_mouse_cursor(_target_cursor, Input.CURSOR_CROSS, c)
	_cur_attack = cache["attack"]
	_cur_gather_wood = cache["gather_wood"]
	_cur_gather_gold = cache["gather_gold"]
	_cur_repair = cache["repair"]
	_cur_garrison = cache["garrison"]
	_cur_select = cache["select"]


## Input/DisplayServer 会跨场景缓存已注册的光标资源，离开战场时还原系统光标。
func _release_custom_cursor_resources() -> void:
	if _cursor_resources_released:
		return
	_cursor_resources_released = true
	if DisplayServer.get_name() != "headless":
		Input.set_custom_mouse_cursor(null, Input.CURSOR_ARROW)
		Input.set_custom_mouse_cursor(null, Input.CURSOR_CROSS)
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	_target_cursor = null
	_cur_attack = null
	_cur_gather_wood = null
	_cur_gather_gold = null
	_cur_repair = null
	_cur_select = null
	_cur_garrison = null


const CURSOR_SZ := 38   # 光标边长（热点取一半，见 _update_hover_cursor）

## 构造一枚环形光标（粗环与中心动作图标）
func _ring_cursor(col: Color, glyph: String) -> Image:
	var sz := CURSOR_SZ
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var cc := Vector2(sz * 0.5, sz * 0.5)
	var edge := Color(0.04, 0.04, 0.04, 0.9)
	for y in range(sz):
		for x in range(sz):
			var pt := Vector2(x + 0.5, y + 0.5)
			var d := pt.distance_to(cc)
			var rx := pt.x - cc.x
			var ry := pt.y - cc.y
			if d >= 12.5 and d <= 16.0:
				img.set_pixel(x, y, col)               # 粗环
			elif (d >= 10.5 and d < 12.5) or (d > 16.0 and d <= 17.5):
				img.set_pixel(x, y, edge)              # 环描边
			else:
				match glyph:
					"dot":
						if d <= 3.4: img.set_pixel(x, y, col)
						elif d <= 4.6: img.set_pixel(x, y, edge)
					"tree":   # 松树：上窄下宽的三角树冠 + 树干
						if ry >= -6.0 and ry <= 3.0 and absf(rx) <= (ry + 6.5) * 0.52:
							img.set_pixel(x, y, col)
						elif ry > 3.0 and ry <= 6.0 and absf(rx) <= 1.6:
							img.set_pixel(x, y, col)
					"coin":   # 金锭：菱形元宝
						if absf(rx) + absf(ry) <= 4.6: img.set_pixel(x, y, col)
						elif absf(rx) + absf(ry) <= 6.0: img.set_pixel(x, y, edge)
					"flag":
						var pole := absf(rx + 4.0) <= 1.0 and absf(ry) <= 7.0
						var cloth := rx >= -3.0 and rx <= 6.0 and absf(ry + 3.0) <= (7.0 - rx) * 0.35
						if pole or cloth: img.set_pixel(x, y, col)
					"box":
						if absf(rx) <= 2.8 and absf(ry) <= 2.8: img.set_pixel(x, y, col)
					"follow":
						if absf(ry) <= 4.5 and absf(absf(rx + absf(ry) - 2.0) - 2.6) < 1.3:
							img.set_pixel(x, y, col)
					"door":   # 拱门：两根门柱 + 半圆拱顶 + 门槛 → 一眼是「进驻」
						var ax := absf(rx)
						var on_pillar := ax >= 3.2 and ax <= 4.8 and ry >= -2.0 and ry <= 5.5
						var on_arch := ry < -2.0 and absf(Vector2(rx, ry + 2.0).length() - 4.0) <= 0.95
						var on_sill := ry >= 5.5 and ry <= 6.6 and ax <= 4.8
						if on_pillar or on_arch or on_sill:
							img.set_pixel(x, y, col)
					"plus":
						if (absf(rx) <= 1.7 and absf(ry) <= 5.0) or (absf(ry) <= 1.7 and absf(rx) <= 5.0):
							img.set_pixel(x, y, col)
	return img


func _resource_hover_kind(node: SagaUnit) -> String:
	# 混选时一次右键能同时设集结点和派工。优先显示立即执行的采集，不随 Tab 焦点切换。
	var rally := false
	for u in selection:
		if not is_instance_valid(u) or u.hp <= 0.0 or u.garrisoned or u.story_outcome != "": continue
		if u.is_building:
			if not u.is_constructing and u.setup_def.has("produces"): rally = true
		elif u.is_worker and not u.is_captive and node.res_left > 0.0:
			return "gather_gold" if node.res_kind == "gold" else "gather_wood"
	return "rally" if rally else "normal"


## HUD 与指针提示共用一次三维拾取。点击时根据事件位置重新拾取，不沿用上一帧目标。
func _desktop_hover(pixel: Vector2, force_garrison := false) -> String:
	overlay.hover_unit = null
	overlay.pointer_actor = null
	if _patrol_armed or _field_order_armed == "move" or _build_armed != "" or _trap_armed != "":
		return "normal"
	var spell := _ability_armed != "" or _item_armed != ""
	var spec: Dictionary
	if spell:
		spec = _aim_spec()
		if spec.get("target", "point") != "unit": return "normal"
	var hit: SagaUnit = viewport_bridge.pick_actor(pixel)
	overlay.pointer_actor = hit
	if not hit or hit.story_outcome != "": return "normal"
	if spell:
		var target := _armed_unit_at(Vector2.ZERO, String(spec.get("unit_team", "enemy")), true, hit)
		if target and cast_target_error(_ability_caster, target, spec).is_empty():
			overlay.hover_unit = target
		return "normal"
	if _amove_armed:
		if _projected_enemy(hit): overlay.hover_unit = hit
		return "normal"
	if _field_order_armed == "follow":
		var leader := _armed_unit_at(Vector2.ZERO, "ally", true, hit)
		if leader and _can_follow_group(_selected_movers(), leader, true):
			overlay.hover_unit = leader
		return "normal"
	var friendly_site := hit.faction == SagaUnit.FACTION_LIANG and hit.is_building and not hit.is_resource and not hit.is_constructing
	if _repair_armed or _garrison_armed:
		if friendly_site and ((_repair_armed and hit.hp < hit.max_hp) \
				or (_garrison_armed and hit.garrison_cap > hit.passengers.size())):
			overlay.hover_unit = hit
		return "normal"
	if hit.is_resource:
		overlay.hover_unit = hit
		return _resource_hover_kind(hit)
	if _projected_enemy(hit):
		overlay.hover_unit = hit
		return "attack"
	if hit.faction != SagaUnit.FACTION_LIANG: return "normal"
	overlay.hover_unit = hit
	if selection.is_empty(): return "select"
	var movers := _selected_movers()
	if movers.is_empty(): return "select"
	if not hit.is_building:
		return "follow" if _context_follow_target(movers, to_screen(hit.position), true, hit, pixel) else "select"
	var worker := movers.any(func(u: SagaUnit) -> bool: return u.is_worker)
	if hit.is_constructing: return "build" if worker else "normal"
	if hit.garrison_cap > hit.passengers.size() and movers.any(func(u: SagaUnit) -> bool: return not u.is_hero):
		return _garrison_action(hit, worker, force_garrison)
	return "repair" if worker and hit.hp < hit.max_hp else "normal"


## 每帧按鼠标下内容切换悬停光标（采集/攻击/修理/选取/普通）
func _update_hover_cursor() -> void:
	if DisplayServer.get_name() == "headless" or not overlay is Overlay:
		return
	overlay.hover_unit = null
	overlay.pointer_actor = null
	if get_tree().paused: return
	var vp := get_viewport()
	var pointer: Vector2 = overlay.pointer if overlay.pointer.is_finite() else vp.get_mouse_position()
	var area := vp.get_visible_rect()
	area.size.y -= RTSCamera.PANEL_H
	var on_map := phase == Phase.FIGHT and not _dragging and not _touch_mode \
		and area.has_point(pointer) and vp.gui_get_hovered_control() == null and get_window().has_focus()
	var kind := "normal"
	if on_map and _hold_move and _hold_move.active:
		kind = "normal"
	elif on_map and _desktop_picker():
		kind = _desktop_hover(pointer, Input.is_key_pressed(KEY_ALT))
	elif on_map:
		var point := pointer_point(pointer, true)
		if _amove_armed:
			overlay.hover_unit = _enemy_at(point)
		elif _field_order_armed == "follow":
			var leader := _unit_at(point)
			if leader != null and _selected_movers().any(func(u: SagaUnit) -> bool: return u.can_follow(leader)):
				overlay.hover_unit = leader
		elif not is_armed():
			kind = _hover_kind_at(point, Input.is_key_pressed(KEY_ALT))
			if kind == "attack": overlay.hover_unit = _enemy_at(point)
			elif kind == "follow": overlay.hover_unit = _unit_at(point)
	if is_armed(): return   # 指向态自管光标
	if kind == _hover_kind:
		return
	_hover_kind = kind
	var hot := Vector2(CURSOR_SZ * 0.5, CURSOR_SZ * 0.5)
	match kind:
		"attack": Input.set_custom_mouse_cursor(_cur_attack, Input.CURSOR_ARROW, hot)
		"gather_wood": Input.set_custom_mouse_cursor(_cur_gather_wood, Input.CURSOR_ARROW, hot)
		"gather_gold": Input.set_custom_mouse_cursor(_cur_gather_gold, Input.CURSOR_ARROW, hot)
		"rally": Input.set_custom_mouse_cursor(_CursorImageCache.images.get("rally"), Input.CURSOR_ARROW, hot)
		"build": Input.set_custom_mouse_cursor(_cur_repair, Input.CURSOR_ARROW, hot)
		"repair": Input.set_custom_mouse_cursor(_cur_repair, Input.CURSOR_ARROW, hot)
		"garrison": Input.set_custom_mouse_cursor(_cur_garrison, Input.CURSOR_ARROW, hot)
		"follow": Input.set_custom_mouse_cursor(_CursorImageCache.images.get("follow"), Input.CURSOR_ARROW, hot)
		"select": Input.set_custom_mouse_cursor(_cur_select, Input.CURSOR_ARROW, hot)
		_: Input.set_custom_mouse_cursor(null, Input.CURSOR_ARROW)


func arm_field_order(kind: String) -> void:
	if not _gameplay_rng_issue.is_empty() or _selected_movers().is_empty(): return
	if kind != "move" and kind != "follow": return
	cancel_armed()
	_field_order_armed = kind
	Input.set_default_cursor_shape(Input.CURSOR_CROSS)
	hud.show_order_hint(Localize.text("跟随 · 左键点选友军") if kind == "follow" else Localize.text("移动 · 左键指定位置"), 1.3, true)


func _confirm_field_order(p: Vector2, queued: bool, exact := false, hit: SagaUnit = null) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	var movers := _selected_movers()
	var leader: SagaUnit
	if _field_order_armed == "follow":
		leader = _armed_unit_at(p, "ally", exact, hit)
		movers = movers.filter(func(u: SagaUnit) -> bool: return u.can_follow(leader))
		if movers.is_empty():
			hud.show_order_hint(Localize.text("请选择可跟随的友军"), 1.2, true)
			Sfx.play("cant")
			return
		_stamp_manual(movers, queued)
		_follow_order(movers, leader, queued)
	else:
		_stamp_manual(movers, queued)
		_issue_ground_order(movers, to_logic(p), queued, null, null, false, null, hit == null and not queued)
	_mark_order(p, _field_order_armed, leader if exact else null)
	_order_sound(queued, "follow" if _field_order_armed == "follow" else "order")
	cancel_armed()


func _follow_order(movers: Array, leader: SagaUnit, queued: bool) -> void:
	var offsets := preload("res://chronicle/core/formation_slots.gd").follow_offsets(movers, leader, queued)
	for i in movers.size():
		movers[i].order_follow(leader, queued, offsets[i])
	hud.show_order_hint(Localize.format_text("跟随 %s", leader.display_name), 1.1)


func _context_follow_target(movers: Array, p: Vector2, exact := false, hit: SagaUnit = null, pixel := Vector2.INF) -> SagaUnit:
	if movers.is_empty() or _touch_mode: return null
	var leader := _armed_unit_at(p, "ally", exact, hit)
	if leader == null or movers.has(leader): return null
	if not exact and (_pick_score(leader, p, 0.0) == INF or _friendly_building_at(p, true) != null): return null
	if mission != null and not pixel.is_finite(): pixel = get_viewport().get_mouse_position()
	if mission != null and (mission.can_tap_action(movers, to_logic(p)) \
			or (DesktopHost.supported and mission.clicked_pennant_target(movers, p, pixel) != Vector2.INF)):
		return null
	return leader if _can_follow_group(movers, leader, false) else null


## 与 SagaUnit.can_follow 相同。右键要求全队可跟随，F 指向时允许部分成员。
## 一次鼠标采样只检查一次目标的跟随链，不在两次输入之间保留单位引用。
func _can_follow_group(movers: Array, leader: SagaUnit, any_member: bool) -> bool:
	if movers.is_empty() or not is_instance_valid(leader): return false
	if movers.size() == 1:
		return is_instance_valid(movers[0]) and movers[0].can_follow(leader)
	if leader.hp <= 0.0 or leader.is_queued_for_deletion() or leader.is_building or leader.is_resource \
			or leader.is_captive or leader.is_noncombat or leader.is_objective or leader.garrisoned or leader.story_outcome != "":
		return false
	var chain := {}
	var link := leader
	while is_instance_valid(link):
		if chain.has(link): return false
		chain[link] = true
		if link._state != SagaUnit.ST_FOLLOW: break
		link = link._follow_target
	for u: SagaUnit in movers:
		var eligible := is_instance_valid(u) and not chain.has(u) and u.faction == leader.faction and u.movement_profile == leader.movement_profile
		if eligible == any_member: return any_member
	return not any_member


## 工人右键可驻军建筑时优先修理。Alt 明确要求进驻，英雄仍须单独下令。
func _garrison_action(bld: SagaUnit, has_worker: bool, force_garrison: bool) -> String:
	return "repair" if has_worker and bld.hp < bld.max_hp and not force_garrison else "garrison"


func _hover_kind_at(p: Vector2, force_garrison := false) -> String:
	var has_mover := false
	var has_worker := false
	var can_garrison := false
	for su in selection:
		if not is_instance_valid(su) or su.hp <= 0.0 or su.is_building or su.garrisoned or su.story_outcome != "":
			continue
		has_mover = true
		if not su.is_hero:
			can_garrison = true
		if su.is_worker:
			has_worker = true
			break
	var enemy_tol := _click_tol(12.0)
	var unit_tol := _click_tol(10.0)
	var bld_tol := _click_tol(16.0)
	var has_attack := false
	var best_res: SagaUnit = null
	var best_res_d2 := INF
	var has_build := false
	var has_repair := false
	var has_select := false
	# 单遍扫描单位列表，按优先级提前短路，并用等距 X 坐标 (pos.x - pos.y) 提前剔除远端单位。
	var px: float = p.x
	for u_v in units:
		if not is_instance_valid(u_v):
			continue
		var u: SagaUnit = u_v
		var upos: Vector2 = u.position
		var sx_dx: float = absf((upos.x - upos.y) - px)
		if has_attack:
			# 受围的建筑仍可修缮或驻军。
			if u.faction == SagaUnit.FACTION_LIANG and u.is_building and u.garrison_cap > 0 \
					and not u.is_constructing and u.hp > 0.0 and u.passengers.size() < u.garrison_cap:
				var gr := maxf(u.radius + bld_tol, GameMap.building_visual_px(GameMap.footprint_half_for(u.radius)) * 0.5)
				if sx_dx <= gr + 0.01 and to_screen(upos).distance_squared_to(p) <= gr * gr:
					return _garrison_action(u, has_worker, force_garrison)
			continue
		if u.is_resource:
			if u.res_left > 0.0:
				var s: float = u.radius * 3.4
				if sx_dx <= s * 0.44 + 4.01:
					var ro := to_screen(upos)
					var dx: float = absf(px - ro.x)
					var dy: float = p.y - ro.y
					if dx <= s * 0.44 + 4.0 and dy >= -s * 0.82 and dy <= s * 0.16 + 4.0:
						var cy := dy + s * 0.34
						var rd2 := dx * dx + cy * cy
						if rd2 < best_res_d2:
							best_res_d2 = rd2
							best_res = u
			continue
		if u.hp <= 0.0:
			continue
		if u.faction == SagaUnit.FACTION_GUAN:
			if u.garrisoned or not u.story_outcome.is_empty() or u._invis_t > 0.0:
				continue
			var er: float = u.radius + enemy_tol
			if sx_dx > er + 0.01:
				continue
			if fog and not is_visible_world(upos):
				continue
			if _pick_score(u, p, enemy_tol) < INF:
				if not can_garrison:
					return "attack"
				has_attack = true
			continue
		if u.faction != SagaUnit.FACTION_LIANG:
			continue
		if u.is_building:
			var need_garrison: bool = can_garrison and u.garrison_cap > 0 and not u.is_constructing and u.passengers.size() < u.garrison_cap
			var need_build: bool = has_worker and best_res == null and not has_build and u.is_constructing
			var need_repair: bool = has_worker and best_res == null and not has_build and not has_repair and not u.is_constructing and u.hp < u.max_hp
			var need_select: bool = not has_mover and best_res == null and not has_build and not has_repair and not has_select
			if not (need_garrison or need_build or need_repair or need_select):
				continue
			var bld_r := 0.0
			var max_r := 0.0
			if need_garrison or need_repair:
				bld_r = maxf(u.radius + bld_tol, GameMap.building_visual_px(GameMap.footprint_half_for(u.radius)) * 0.5)
				max_r = bld_r
			elif need_build:
				max_r = u.radius + 10.0
			else:
				max_r = u.radius + 8.0
			if sx_dx > max_r + 0.01:
				continue
			var d2: float = to_screen(upos).distance_squared_to(p)
			if need_garrison and d2 <= bld_r * bld_r:
				return _garrison_action(u, has_worker, force_garrison)
			if need_build:
				var cr: float = u.radius + 10.0
				if d2 <= cr * cr:
					has_build = true
					continue
			if need_repair and d2 <= bld_r * bld_r:
				has_repair = true
				continue
			if need_select:
				var sr: float = u.radius + 8.0
				if d2 <= sr * sr:
					has_select = true
		else:
			if best_res != null or has_build or has_repair or has_select:
				continue
			if u.garrisoned or not u.story_outcome.is_empty():
				continue
			var ur: float = u.radius + unit_tol
			if sx_dx <= ur + 0.01 and _pick_score(u, p, unit_tol) < INF:
				has_select = true
	if has_attack:
		return "attack"
	if best_res != null:
		return _resource_hover_kind(best_res)
	if has_build:
		return "build"
	if has_repair:
		return "repair"
	if has_select:
		if has_mover and _context_follow_target(_selected_movers(), p) != null:
			return "follow"
		return "select"
	return "normal"


func _selection_has_worker() -> bool:
	for u in selection:
		if is_instance_valid(u) and u.is_worker:
			return true
	return false


func _player_building_at(p: Vector2) -> SagaUnit:
	for u in units:
		if is_instance_valid(u) and u.faction == SagaUnit.FACTION_LIANG and u.is_building and not u.is_resource and u.hp > 0.0:
			if to_screen(u.position).distance_to(p) <= u.radius + 8.0:
				return u
	return null


func _disarm_amove() -> void:
	_amove_armed = false
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)


func _disarm_patrol() -> void:
	_patrol_armed = false
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)


## 只替代桌面攻移热键后的一次左键确认。面板、触屏与编队排队仍走原来的指令。
## 按键时重新投射，绝不使用上一帧悬停留下的目标。
func _quick_amove(event: InputEventKey) -> void:
	if event.ctrl_pressed or event.meta_pressed or event.alt_pressed \
			or _dragging or get_tree().paused or not overlay is Overlay:
		return
	var vp := get_viewport()
	var area := vp.get_visible_rect()
	area.size.y -= RTSCamera.PANEL_H
	var pixel: Vector2 = overlay.pointer
	if not area.has_point(pixel) or vp.gui_get_hovered_control() != null \
			or (hud != null and hud.covers_order_point(pixel)) or _selected_movers().is_empty():
		return
	var hit: SagaUnit = viewport_bridge.pick_actor(pixel)
	if not _projected_enemy(hit): hit = null
	var p: Vector2 = to_screen(hit.position) if hit else pointer_point(pixel)
	if not p.is_finite() or (not hit and not valid_order_ground(pixel, to_logic(p))): return
	cancel_armed()
	_order_amove_at(p, event.shift_pressed, true, hit)


## 武装攻击移动（A 键与触屏「攻击」按钮共用）：随后点地即攻击移动。
func arm_amove() -> void:
	if not _gameplay_rng_issue.is_empty(): return
	if _selected_movers().is_empty():
		return
	cancel_armed()
	_amove_armed = true
	Input.set_default_cursor_shape(Input.CURSOR_CROSS)
	if hud != null and not _touch_mode:
		hud.show_order_hint(Localize.text("攻击移动"), 1.3, true)


func arm_patrol() -> void:
	if not _gameplay_rng_issue.is_empty(): return
	if field_recipients("patrol").is_empty():
		return
	cancel_armed()
	_patrol_armed = true
	Input.set_default_cursor_shape(Input.CURSOR_CROSS)
	hud.show_order_hint(Localize.text("巡逻：左键选择另一端"), 1.4, true)


func _disarm_repair() -> void:
	_repair_armed = false
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)


## 武装维修（农民命令卡「维修」键）：随后点己方受损建筑 → 工人前去修缮。
func arm_repair() -> void:
	if not _gameplay_rng_issue.is_empty(): return
	if not _selection_has_worker():
		msg(Localize.text("先选中农民/工人，再点维修"), 1.3)
		return
	cancel_armed()
	_repair_armed = true
	Input.set_default_cursor_shape(Input.CURSOR_CROSS)
	hud.show_order_hint(Localize.text("维修：点选要修缮的己方建筑"), 1.5, true)


func _disarm_garrison() -> void:
	_garrison_armed = false
	Input.set_custom_mouse_cursor(null, Input.CURSOR_ARROW)
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	_hover_kind = ""   # 让 _update_hover_cursor 下一帧重新按悬停内容上光标


## 武装驻扎（英雄命令卡「驻扎」键）：点亮后左键点己方箭楼/聚义厅 → 选中单位进驻。
## 英雄不再走右键自动驻扎，避免据守战里右键聚义厅误判成攻击近敌（见 _issue_order）。
func arm_garrison() -> void:
	if not _gameplay_rng_issue.is_empty(): return
	if _selected_movers().is_empty():
		return
	cancel_armed()
	_garrison_armed = true
	Input.set_custom_mouse_cursor(_cur_garrison, Input.CURSOR_ARROW, Vector2(CURSOR_SZ * 0.5, CURSOR_SZ * 0.5))
	hud.show_order_hint(Localize.text("驻扎 · 左键点选己方箭楼或忠义堂" if outposts else "驻扎：左键点选要进驻的己方建筑（箭楼/聚义厅）"), 1.6, true)


## 武装驻扎落点：点己方有空位的箭楼/聚义厅 → 选中可动单位进驻（含英雄）。
func _order_garrison_at(p: Vector2, queued := false, exact:=false, hit:SagaUnit=null) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	var bld:SagaUnit
	if not exact:bld=_garrisonable_at(p)
	elif hit and hit.is_building and not hit.is_constructing and hit.garrison_cap>hit.passengers.size():bld=hit
	if bld == null:
		msg(Localize.text("请选择有空位的己方箭楼或忠义堂" if outposts else "那不是可进驻的建筑（需箭楼/聚义厅且有空位）"), 1.4)
		return
	var movers := _selected_movers()
	if movers.is_empty():
		return
	_stamp_manual(movers, queued)
	var space: int = bld.garrison_cap - bld.passengers.size()
	var sent := 0
	var glp := to_logic(p)
	for u in movers:
		if sent < space:
			u.order_garrison(bld, queued)
			sent += 1
		else:
			u.order_move(glp, queued)   # 满了的就移动过去待有空位再点
	if sent > 0:
		_mark_order(p)
		_order_sound(queued)
		hud.show_order_hint(Localize.format_text("驻入 %s（%d 人）", [bld.display_name, sent]), 1.2)


## 取消一切「待指向」状态（触屏取消键 / Esc / 右键共用）
func cancel_armed() -> void:
	if touch_orders:touch_orders.cancel_order()
	# A hotkey, right-click or Escape during a drag wins over the pending release.
	if not _touch_mode: _cancel_desktop_press()
	if _field_order_armed != "":
		_field_order_armed = ""
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	if _amove_armed: _disarm_amove()
	if _patrol_armed: _disarm_patrol()
	if _repair_armed: _disarm_repair()
	if _ability_armed != "": _disarm_ability()
	if _item_armed != "": _disarm_item()
	if _garrison_armed: _disarm_garrison()
	if _build_armed != "": _cancel_build()
	if _trap_armed != "": _cancel_trap()


## 某编队当前存活成员数（触屏编队 chip 用来判断是否点亮）
func group_size(n: int) -> int:
	if not _groups.has(n):
		return 0
	return (_groups[n] as Array).filter(func(u) -> bool:
		return is_instance_valid(u) and u.hp > 0.0).size()


## 是否处于待指向态（触屏「取消」键据此显隐）
func is_armed() -> bool:
	return _field_order_armed != "" or _amove_armed or _patrol_armed or _repair_armed or _garrison_armed \
		or _ability_armed != "" or _item_armed != "" or _build_armed != "" or _trap_armed != ""


## 选中并把镜头移到某单位（触屏英雄快切栏：点英雄头像直达）
func focus_unit(u: SagaUnit) -> void:
	if not is_instance_valid(u) or u.hp <= 0.0:
		return
	_set_selection([u])
	_center_on([u])


## F1..F8：按英雄头像栏顺序（liang_heroes 同序）选中第 idx 个英雄。
## 在场时单按选中，双按居中，按住第二下跟拍。驻军中的英雄改为「出击」。
func _select_hero_by_index(idx: int) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	var hs := hero_roster_slots()
	if idx < 0 or idx >= hs.size():
		return
	var h: SagaUnit = hs[idx].get("hero")
	if not is_instance_valid(h):
		if hero_awaiting_rescue(String(hs[idx].get("key", ""))):
			msg(Localize.text("待营救"), 1.5)
		else:
			msg(defense_revival_notice(String(hs[idx].get("key",""))) if outposts else Localize.text("该英雄已阵亡，可在聚义厅复活"), 1.5)
		return
	if h.garrisoned:
		sortie_unit(h)
		if not _gameplay_rng_issue.is_empty(): return
	else:
		_set_selection([h])
		var now := Time.get_ticks_msec()
		if _last_hero_key == h.key and now - _last_hero_time < 350:
			_center_on([h])
			if _desktop_picker() and viewport_bridge.has_method("watch_recalled"):
				viewport_bridge.watch_recalled(h,KEY_F1+idx)
		_last_hero_slot = idx
		_last_hero_key = h.key
		_last_hero_time = now


func hero_awaiting_rescue(hero_key: String) -> bool:
	return level != null and level.has_method("hero_awaiting_rescue") and level.hero_awaiting_rescue(hero_key)


func defense_revival_notice(hero_key:String)->String:
	var hall:=main_base()
	if not is_instance_valid(hall):return Localize.text("忠义堂已失守")
	if hero_key in hall._train_queue:
		if hall.production_blocked:return Localize.text("忠义堂出口受阻，请清开通路")
		return Localize.format_text("忠义堂复活中 · 剩余 %d 秒",maxi(1,ceili(hero_revive_left(hero_key))))
	var data:Dictionary=_defs.get(hero_key,{})
	var cost:=[int(data.get("cost_gold",0)),int(data.get("cost_wood",0))]
	return Localize.format_text("已阵亡 · 忠义堂复活需 %d 金、%d 木",cost)


func hero_revive_left(hero_key: String) -> float:
	var revive_left := -1.0
	for bld in units:
		if not is_instance_valid(bld) or not bld.is_building or bld.faction != SagaUnit.FACTION_LIANG or bld._train_queue.is_empty():
			continue
		var elapsed: float = bld._train_t
		for i in range(bld._train_queue.size()):
			if i > 0:
				elapsed += train_time_for(bld._train_queue[i])
			if bld._train_queue[i] == hero_key:
				revive_left = 0.0 if outposts and bld.production_blocked else elapsed
	return revive_left


func hero_roster_matches_keys(cached_keys: Array, cached_unit_count: int) -> bool:
	if cached_unit_count != units.size() or cached_keys.size() != _hero_roster_keys.size():
		return false
	for key in hero_progress:
		if key not in _hero_roster_keys:
			return false
	for i in range(cached_keys.size()):
		var pair: Variant = cached_keys[i]
		if not (pair is Array) or pair.size() != 2 or pair[0] != _hero_roster_keys[i]:
			return false
		var hid: int = int(pair[1])
		if hid == 0:
			return false
		var h: Object = instance_from_id(hid)
		if not is_instance_valid(h) or not (h is SagaUnit):
			return false
		var u: SagaUnit = h as SagaUnit
		if u.hp <= 0.0 or u.faction != SagaUnit.FACTION_LIANG or not u.is_hero or u.key != pair[0]:
			return false
	return true


func hero_roster_slots() -> Array:
	# 恢复/测试入口不一定走 spawn_unit；补登记，但不因阵亡移除旧槽位。
	var live := liang_heroes()
	for h in live:
		if h.key not in _hero_roster_keys:
			_hero_roster_keys.append(h.key)
	for key in hero_progress:
		if key not in _hero_roster_keys:
			_hero_roster_keys.append(key)
	var live_by_key := {}
	for h in live:
		live_by_key[h.key] = h
	var reviving_blds: Array = []
	var checked_blds := false
	var out: Array = []
	for key in _hero_roster_keys:
		var hero: SagaUnit = live_by_key.get(key)
		var revive_left := -1.0
		if hero == null:
			if not checked_blds:
				checked_blds = true
				for bld in units:
					if is_instance_valid(bld) and bld.is_building and bld.faction == SagaUnit.FACTION_LIANG and not bld._train_queue.is_empty():
						reviving_blds.append(bld)
			for bld in reviving_blds:
				var elapsed: float = bld._train_t
				for i in range(bld._train_queue.size()):
					if i > 0: elapsed += train_time_for(bld._train_queue[i])
					if bld._train_queue[i] == key: revive_left = elapsed
		out.append({"key": key, "hero": hero, "name": String(_defs.get(key, {}).get("name", key)),
			"hotkey": "F%d" % (out.size() + 1), "dead": hero == null, "revive_left": revive_left})
	return out


## 全选己方军队（非工人、非建筑、未驻军的作战单位）——触屏「全军」一键
func select_all_army() -> void:
	var arr: Array = []
	for u in units:
		if is_instance_valid(u) and u.faction == SagaUnit.FACTION_LIANG and u.hp > 0.0 \
				and not u.is_building and not u.is_worker and not u.garrisoned and u.story_outcome == "":
			arr.append(u)
	if not arr.is_empty():
		_set_selection(arr)


## 当前存活的己方英雄（英雄快切栏用），按 key 稳定排序。
## 含已驻军的英雄——快切栏会标「驻」并允许点击出击（不剔除，否则进驻后英雄从栏里消失就没法点出击了）。
func liang_heroes() -> Array:
	var hs: Array = []
	for u in units:
		if is_instance_valid(u) and u.faction == SagaUnit.FACTION_LIANG and u.hp > 0.0 \
				and u.is_hero and not u.is_building:
			hs.append(u)
	hs.sort_custom(func(a: SagaUnit, b: SagaUnit) -> bool: return a.key < b.key)
	return hs


func _rect_from(a: Vector2, b: Vector2) -> Rect2:
	return Rect2(Vector2(minf(a.x, b.x), minf(a.y, b.y)), (b - a).abs())


func _click_select(p: Vector2, additive: bool, actor: SagaUnit = null) -> void:
	var best := actor if actor else _unit_at(p)
	if best == null:
		best = _friendly_building_at(p, true)
	if best == null and not additive:
		# 没点到己方 → 试着「查看」敌方单位（只读：高亮+看信息，但不可下令）
		var foe := _enemy_at(p)
		if foe != null:
			_set_inspect(foe)
		# 点到空地（无己方单位/建筑、无敌人）：保留当前选区，不再清空
		# （用户要求：已选中单位时，单击空地不取消选择）
		return
	var new_sel: Array = []
	if additive:
		new_sel = selection.duplicate()
	if best != null:
		if additive and new_sel.has(best):
			new_sel.erase(best)
		elif not new_sel.has(best):
			new_sel.append(best)
	_set_selection(new_sel)


## 触屏·点选即下令（轻操作式）：点到己方单位/建筑 = 选取；点空地/敌人/资源且有选中 = 上下文指令。
func _tap_command(p: Vector2, additive: bool, actor: SagaUnit = null) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	var friendly := actor if actor else _friendly_at(p)
	if friendly != null:
		# A captive or a selected actor can overlap the task flag.
		# Preserve selection priority for other friendly units.
		if not additive and mission != null and not selection.is_empty() \
				and (friendly.is_captive or friendly in selection) \
				and mission.can_tap_action(_selected_movers(),to_logic(p),selection.size() > 1 and not friendly.is_captive):
			_issue_order(p,false)
			return
		_click_select(p, additive, actor)        # 命中己方单位/建筑 → 选取（含建筑回退、Shift 追加）
	elif not selection.is_empty():
		_issue_order(p, false)            # 点别处且有选中 → 移动/攻击/采集/进驻
	else:
		_click_select(p, additive, actor)        # 没选中也点空地 → 清空选区


## 屏幕点下处是否有「可选的己方单位或建筑」（用于区分 tap 是选取还是下令）
func _friendly_at(p: Vector2) -> SagaUnit:
	var u := _unit_at(p)
	if u != null:
		return u
	for b in units:
		if is_instance_valid(b) and b.faction == SagaUnit.FACTION_LIANG and b.hp > 0.0 \
				and b.is_building and not b.is_resource \
				and to_screen(b.position).distance_to(p) <= _bld_click_r(b):
			return b
	return null


## 触屏轻点：320ms 内在同位置再点一次 = 双击选同屏同类；否则点选即下令。
func _touch_tap_or_double(p: Vector2, additive: bool, actor: SagaUnit = null) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	var now := Time.get_ticks_msec()
	if now - _last_tap_ms < 360 and _last_tap_pos.distance_to(p) < 56.0:   # 高分屏手指抖动大，放宽容差
		_last_tap_ms = 0
		var du := actor if actor else _unit_at(p)
		if du != null and du.faction == SagaUnit.FACTION_LIANG and not du.is_building:
			_select_all_type(du, additive)        # 双击单位 → 选同屏同类
			return
	_last_tap_ms = now
	_last_tap_pos = p
	_tap_command(p, additive, actor)


func _desktop_picker() -> bool:
	return not _touch_mode and is_instance_valid(viewport_bridge) and viewport_bridge.has_method("pick_actor")


func _finish_desktop_selection(event: InputEventMouseButton) -> void:
	var hit = _desktop_press_actor
	var story := _desktop_press_story
	_cancel_desktop_press()
	overlay.queue_redraw()
	if event.canceled or get_tree().paused or phase != Phase.FIGHT or _run_capture_input_closed() or not _gameplay_rng_issue.is_empty():
		return
	var pixel := event.position
	if _desktop_picker() and not get_viewport().get_visible_rect().has_point(pixel):
		return
	if _drag_cur.distance_squared_to(pixel) >= 64.0:
		var start := _drag_cur if viewport_bridge != null else _drag_from
		_box_select(_rect_from(start, _desktop_box_point(pixel)), event.shift_pressed)
		return
	if not _desktop_picker():
		_click_select(pointer_point(pixel, true), event.shift_pressed)
		return
	var under := get_viewport().gui_get_hovered_control()
	if under and under.get_global_rect().has_point(pixel):
		return
	if not story.is_empty() and viewport_bridge.has_method("story_release"):
		viewport_bridge.story_release(pixel, story)
		return
	# A short click owns the body visible when the button went down. A
	# crossing unit must not steal the press, even when the hit was empty.
	if not is_instance_valid(hit) or hit.is_queued_for_deletion() or hit.is_resource or hit.hp <= 0.0 \
			or hit.garrisoned or hit.story_outcome != "" or hit.story_assistance_hidden() or not units.has(hit):
		return
	if hit.faction == SagaUnit.FACTION_LIANG:
		_click_select(to_screen(hit.position), event.shift_pressed, hit)
	elif not event.shift_pressed and _projected_enemy(hit):
		_set_inspect(hit)


func _desktop_box_point(pointer: Vector2) -> Vector2:
	# 松手落在命令栏时，选框止于战场边界，不带入面板后看不见的单位。
	var edge := get_viewport().get_visible_rect().size - Vector2(0, RTSCamera.PANEL_H)
	if viewport_bridge!=null:return pointer.clamp(Vector2.ZERO,edge)
	return get_canvas_transform().affine_inverse() * pointer.clamp(Vector2.ZERO, edge)


func _box_hits(rect: Rect2, projected:=false) -> Array:
	var hits: Array = []
	var desktop := _desktop_picker() and viewport_bridge.has_method("desktop_box_hit")
	for u in units:
		if u.faction != SagaUnit.FACTION_LIANG or u.is_building or u.garrisoned or u.story_outcome != "" or u.hp <= 0.0:
			continue
		if desktop:
			if viewport_bridge.desktop_box_hit(rect, u): hits.append(u)
			continue
		if viewport_bridge!=null and (not _touch_mode or projected):
			var foot:Vector2=viewport_bridge.project_unit(u)
			var chest:Vector2=viewport_bridge.project_unit(u,1.25)
			if rect.has_point(foot) or rect.has_point(chest):hits.append(u)
			continue
		var feet := to_screen(u.position)
		if rect.has_point(feet) or rect.has_point(feet - Vector2(0.0, _torso_height(u))):
			hits.append(u)
	return hits


func _box_select(rect: Rect2, additive: bool, projected:=false) -> void:
	var hits := _box_hits(rect,projected)
	# 框到空地（框内无单位）：保持当前选择不变，不清空（与「单击空地不取消选择」一致）
	if hits.is_empty():
		return
	var new_sel: Array = selection.duplicate() if additive else []
	for u in hits:
		if not new_sel.has(u):
			new_sel.append(u)
	_set_selection(new_sel)


## ---------- 英雄技能 ----------

## 当前活动单位（Tab 子组）；命令卡与 QWER 都针对它
func active_unit() -> SagaUnit:
	if _active != null and is_instance_valid(_active) and _active.hp > 0.0 and selection.has(_active):
		return _active
	_active = _default_active()
	return _active


func _default_active() -> SagaUnit:
	for u in selection:                       # 英雄优先
		if is_instance_valid(u) and u.hp > 0.0 and u.is_hero:
			return u
	for u in selection:
		if is_instance_valid(u) and u.hp > 0.0:
			return u
	return null


## 与左下头像顺序一致。同种士兵也能逐个查看，Ctrl 可跳过同类快速换兵种。
func _cycle_subgroup(reverse := false, by_type := false) -> void:
	if selection.size() <= 1:
		return
	var current := active_unit()
	var candidates: Array[SagaUnit] = []
	var seen := {}
	var position := -1
	for member: SagaUnit in selection:
		if not is_instance_valid(member) or member.hp <= 0.0 or member.garrisoned or member.story_outcome != "":
			continue
		if by_type and seen.has(member.key):
			continue
		if member == current or (by_type and is_instance_valid(current) and member.key == current.key):
			position = candidates.size()
		candidates.append(member)
		if by_type: seen[member.key] = true
	if candidates.size() > 1:
		activate_member(candidates[posmod(position + (-1 if reverse else 1), candidates.size())])
	elif by_type and candidates.size() == 1:
		_cycle_subgroup(reverse)


## 只改变活动成员，不重排队列或移动镜头。
func activate_member(member: SagaUnit) -> void:
	if not is_instance_valid(member) or member.hp <= 0.0 or member.garrisoned or member.story_outcome != "" or not selection.has(member):
		return
	cancel_armed()
	if _active != member:
		_worker_cat = ""
		_active = member
	_update_sel_label()


## 快捷技能栏可以直接点到队中另一位英雄。只有队外英雄才需要改选。
func _focus_caster(caster: SagaUnit) -> void:
	if active_unit() == caster:
		return
	if selection.has(caster):
		activate_member(caster)
	else:
		_set_selection([caster])


# Desktop targeting is a preview until the player picks a valid target.
# Touch orders retain their existing press/drag/release handling.
func _desktop_cast_preview() -> bool:
	return not touch_orders and _desktop_picker()


# Only for desktop terrain orders. The point is in logical map coordinates,
# not the isometric screen plane. Actors, markers and the minimap resolve
# their own world positions and must not be rejected by the ray behind them.
func valid_order_ground(pixel: Vector2, point: Vector2) -> bool:
	if not _desktop_cast_preview(): return true
	if not pixel.is_finite() or not get_viewport_rect().has_point(pixel): return false
	if not point.is_finite() or not Rect2(Vector2.ZERO, Vector2(map.w, map.h) * GameMap.CELL).has_point(point):
		return false
	if viewport_bridge.has_method("ground_reached"):
		return viewport_bridge.ground_reached(pixel, point)
	return not viewport_bridge is Camera3D or viewport_bridge.project_ray_normal(pixel).y < -0.0001


func valid_cast_ground(pixel: Vector2, point: Vector2) -> bool:
	return valid_order_ground(pixel, point)


func _accept_order_ground(pixel: Vector2, projected: Vector2) -> bool:
	if valid_order_ground(pixel, to_logic(projected)): return true
	hud.show_order_hint(Localize.text("没有有效目标"), 1.2)
	return false


func _confirm_cast_target(caster: SagaUnit) -> void:
	if _release_cast_key != KEY_NONE or _desktop_cast_preview():
		_cancel_walk_cast_intents(caster)
	_stamp_manual([caster])


# A previous approach may reach cast range while the cursor is still out.
# Retire the same slot's preview on windup, but let the player line up a
# different skill. Hard control and lost readiness also invalidate the aim.
func _refresh_cast_preview() -> void:
	if not _desktop_cast_preview(): return
	if _ability_armed != "":
		var hero := _ability_caster
		if not is_instance_valid(hero) or is_cast_pending(hero, _ability_slot) \
				or (hero._cast_t <= 0.0 and not hero.slot_ready(_ability_slot)):
			_disarm_ability()
	elif _item_armed != "":
		var hero := _item_caster
		if not is_instance_valid(hero) or hero.inventory == null or is_item_cast_pending(hero, _item_slot) \
				or String(hero.inventory.slot_item(_item_slot).get("id", "")) != _item_armed \
				or (hero._cast_t <= 0.0 and not hero.inventory.ready(_item_slot)):
			_disarm_item()


## ---------- 英雄物品栏 ----------

func allocate_item_uid() -> int:
	if next_item_uid <= 0 or next_item_uid >= ITEM_UID_EXHAUSTED:
		return 0
	var uid: int = next_item_uid
	next_item_uid += 1
	return uid


func item_def(item_id: String) -> Dictionary:
	return _items.get(item_id, {})


func use_item_hotkey(slot: int) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	var hero := active_unit()
	if hero != null and is_instance_valid(hero) and hero.is_hero:
		cast_item(hero, slot, true)
		if not _gameplay_rng_issue.is_empty(): return


func cast_item(caster: SagaUnit, slot: int, show_blocked := false) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	if caster == null or not is_instance_valid(caster) or caster.inventory == null \
			or slot < 0 or slot >= HeroInventory.SLOT_COUNT:
		return
	var item: Dictionary = caster.inventory.slot_item(slot)
	var idef: Dictionary = caster.inventory.slot_def(slot)
	var active: Dictionary = idef.get("active", {})
	if item.is_empty() or active.is_empty():
		return
	if not caster.inventory.ready(slot):
		if show_blocked:
			_show_item_blocked(caster, slot)
		return
	_focus_caster(caster)
	var mode := String(active.get("target", "self"))
	var targeted := mode == "point" or mode == "unit"
	var preview := targeted and _desktop_cast_preview()
	if not preview: _cancel_walk_cast_intents(caster)
	cancel_armed()
	if not preview: _stamp_manual([caster])
	if targeted:
		_item_caster = caster
		_item_armed = String(item.get("id", ""))
		_item_slot = slot
		Input.set_default_cursor_shape(Input.CURSOR_CROSS)
		var hint := Localize.text("左键选择目标位置")
		if mode == "unit":
			hint = Localize.text("左键点选目标单位（超射程会自动走近）")
		msg(Localize.format_text("%s · %s：%s", [caster.display_name, String(idef.get("name", _item_armed)), hint]), 2.2)
		if overlay != null:
			overlay.queue_redraw()
	else:
		_stamp_manual([caster])
		_begin_item_cast(caster, slot, caster.position)
		if not _gameplay_rng_issue.is_empty(): return


func _show_item_blocked(caster: SagaUnit, slot: int) -> void:
	if hud == null or caster == null or not is_instance_valid(caster) or caster.inventory == null:
		return
	var item_id := String(caster.inventory.slot_item(slot).get("id", ""))
	var idef := item_def(item_id)
	var text := Localize.text("暂时无法使用")
	if caster.inventory.cooldown_left(item_id) > 0.0:
		text = Localize.format_text("物品冷却中（%d秒）", int(ceil(caster.inventory.cooldown_left(item_id))))
	elif caster._stun_t > 0.0:
		text = Localize.text("眩晕中，无法使用")
	elif caster.garrisoned:
		text = Localize.text("驻军中，无法使用")
	elif caster._cast_t > 0.0 or caster._channel_t > 0.0:
		text = Localize.text("正在施法，无法使用")
	elif bool(idef.get("active", {}).get("requires_missing_hp", false)) and caster.hp >= caster.max_hp:
		text = Localize.text("生命已满，血瓶未消耗")
	msg(Localize.format_text("%s · %s：%s", [caster.display_name, String(idef.get("name", item_id)), text]), 1.3)


func _disarm_item() -> void:
	_item_armed = ""
	_item_caster = null
	_item_slot = 0
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	if overlay != null:
		overlay.queue_redraw()


func _cast_item_armed_at(p: Vector2, exact := false, hit: SagaUnit = null) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	var caster := _item_caster
	var slot := _item_slot
	if caster == null or not is_instance_valid(caster) or caster.inventory == null \
			or slot < 0 or slot >= HeroInventory.SLOT_COUNT \
			or String(caster.inventory.slot_item(slot).get("id", "")) != _item_armed \
			or not caster.inventory.ready(slot):
		_disarm_item()
		return
	var active: Dictionary = caster.inventory.slot_def(slot).get("active", {})
	var mode := String(active.get("target", "point"))
	if mode == "unit":
		var target := _armed_unit_at(p, String(active.get("unit_team", "enemy")), exact, hit)
		if target == null:
			msg(Localize.text("请点选一个目标单位（右键取消）"), 1.2)
			return
		_confirm_cast_target(caster)
		_disarm_item()
		var rng := item_cast_range(active)
		if rng != INF and caster.position.distance_to(target.position) > rng:
			_queue_walk_item(caster, slot, target, Vector2.INF)
		else:
			_begin_item_cast(caster, slot, target.position, target)
			if not _gameplay_rng_issue.is_empty(): return
		return
	var point := to_logic(p)
	_confirm_cast_target(caster)
	_disarm_item()
	var range := item_cast_range(active)
	if range != INF and caster.position.distance_to(point) > range:
		_queue_walk_item(caster, slot, null, point)
	else:
		_begin_item_cast(caster, slot, point)
		if not _gameplay_rng_issue.is_empty(): return


func item_cast_range(active: Dictionary) -> float:
	if not active.has("range"):
		return INF
	return maxf(0.0, float(active.get("range", 0.0)))


func _begin_item_cast(caster: SagaUnit, slot: int, point: Vector2, target: SagaUnit = null, preserve_queue := false) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	if caster == null or not is_instance_valid(caster) or caster.inventory == null \
			or not caster.inventory.ready(slot):
		return
	var idef := caster.inventory.slot_def(slot)
	var active: Dictionary = idef.get("active", {})
	var aim_point: Vector2 = target.position if target != null and is_instance_valid(target) else point
	caster._face_dir(aim_point - caster.position, true)
	var windup := maxf(0.0, float(active.get("cast_time", 0.0)))
	if windup <= 0.0:
		_do_item_active(caster, slot, point, target)
		if not _gameplay_rng_issue.is_empty(): return
		return
	var col: Color = idef.get("color", Color("d9bd75"))
	caster.begin_cast_windup(windup, col, preserve_queue)
	_pending_item_casts.append({"caster": caster, "slot": slot, "uid": int(caster.inventory.slot_item(slot).get("uid", 0)),
		"point": point, "target": target, "serial": caster._cast_serial})
	unit_sound(caster, "cast", -1.0, 0.05, 70)


func _tick_pending_item_casts() -> void:
	if not _gameplay_rng_issue.is_empty(): return
	if _pending_item_casts.is_empty():
		return
	var keep: Array = []
	for pc in _pending_item_casts:
		var caster = pc.get("caster")
		if caster == null or not is_instance_valid(caster) or caster.hp <= 0.0 or caster.inventory == null:
			continue
		if int(pc.get("serial", -1)) != caster._cast_serial:
			continue
		if caster._cast_t > 0.0:
			keep.append(pc)
			continue
		var slot: int = caster.inventory.find_uid(int(pc.get("uid", 0)))
		if slot < 0 or not caster.inventory.ready(slot):
			continue
		var target = pc.get("target")
		if typeof(target) == TYPE_OBJECT and not is_instance_valid(target):
			continue # Freed targets must never reach a typed SagaUnit cast API.
		if target != null and (not is_instance_valid(target) or target.hp <= 0.0 or target.garrisoned or target.story_outcome != ""):
			continue
		_do_item_active(caster, slot, pc.get("point", caster.position), target)
		if not _gameplay_rng_issue.is_empty(): return
	_pending_item_casts = keep


func is_item_cast_pending(caster: SagaUnit, slot: int) -> bool:
	if caster == null or not is_instance_valid(caster) or caster.inventory == null:
		return false
	var uid := int(caster.inventory.slot_item(slot).get("uid", 0))
	for pc in _pending_item_casts:
		if pc.get("caster") == caster and int(pc.get("uid", -1)) == uid \
				and int(pc.get("serial", -1)) == caster._cast_serial:
			return true
	return false


func cancel_pending_item_cast(caster: SagaUnit) -> void:
	if caster == null:
		return
	_pending_item_casts = _pending_item_casts.filter(func(pc: Dictionary) -> bool: return pc.get("caster") != caster)


func _cancel_walk_cast_intents(caster: SagaUnit) -> void:
	if caster == null:
		return
	_walk_casts = _walk_casts.filter(func(wc: Dictionary) -> bool: return wc.get("c") != caster)
	_walk_item_casts = _walk_item_casts.filter(func(wc: Dictionary) -> bool: return wc.get("c") != caster)


func _do_item_active(caster: SagaUnit, slot: int, point: Vector2, target: SagaUnit = null) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	if caster == null or not is_instance_valid(caster) or caster.inventory == null \
			or not caster.inventory.ready(slot):
		return
	var item: Dictionary = caster.inventory.slot_item(slot)
	var item_id := String(item.get("id", ""))
	var idef := caster.inventory.slot_def(slot)
	var active: Dictionary = idef.get("active", {})
	var mode := String(active.get("target", "self"))
	if mode == "unit" and (target == null or not is_instance_valid(target) or target.hp <= 0.0):
		return
	var center := target.position if mode == "unit" else (caster.position if mode == "self" else point)
	_apply_item_effect_bundle(caster, item_id, active.get("effect", {}), active, center, target, "item:" + item_id)
	if not _gameplay_rng_issue.is_empty(): return
	caster.inventory.start_cooldown(slot)
	if bool(active.get("consume", false)):
		caster.inventory.consume_one(slot)
	var radius := float(active.get("radius", 0.0))
	spawn_impact(center, radius >= 40.0)
	unit_sound(caster, "cast", -0.8, 0.05, 70)
	msg(Localize.format_text("【%s】", String(idef.get("name", item_id))), 1.5)
	if hud != null:
		hud.refresh_inventory()


func _apply_item_effect_bundle(caster: SagaUnit, item_id: String, effect_v, spec: Dictionary,
		center: Vector2, explicit_target: SagaUnit, source_id: String) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	var effects: Array = effect_v if effect_v is Array else [effect_v]
	for ev in effects:
		if not (ev is Dictionary):
			continue
		var effect: Dictionary = ev
		var targets := _item_effect_targets(caster, effect, spec, center, explicit_target)
		for target in targets:
			_apply_item_effect_to(caster, target, effect, source_id)
			if not _gameplay_rng_issue.is_empty(): return
		if float(effect.get("reveal", 0.0)) > 0.0:
			_reveal_fog_at(center, float(effect.get("reveal", 0.0)), float(effect.get("reveal_dur", 4.0)))


func _item_effect_targets(caster: SagaUnit, effect: Dictionary, spec: Dictionary, center: Vector2,
		explicit_target: SagaUnit) -> Array:
	var selector := String(effect.get("target", ""))
	if selector == "self":
		return [caster]
	if selector == "explicit" and explicit_target != null and is_instance_valid(explicit_target):
		return [explicit_target]
	var radius := maxf(0.0, float(effect.get("radius", spec.get("radius", 0.0))))
	if radius <= 0.0:
		if explicit_target != null and is_instance_valid(explicit_target):
			return [explicit_target]
		return [caster]
	var team := String(effect.get("team", spec.get("unit_team", "")))
	if team == "":
		team = "enemy" if float(effect.get("damage", 0.0)) > 0.0 else "ally"
	var out: Array = []
	for unit in units_near(center, radius + 40.0):
		if not is_instance_valid(unit) or unit.hp <= 0.0 or unit.garrisoned or unit.story_outcome != "" or unit.is_resource:
			continue
		if center.distance_to(unit.position) > radius + unit.radius:
			continue
		var allied: bool = unit.faction == caster.faction
		if (team == "ally" and not allied) or (team == "enemy" and allied):
			continue
		out.append(unit)
	return out


func _apply_item_effect_to(caster: SagaUnit, target: SagaUnit, effect: Dictionary, source_id: String) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	if target == null or not is_instance_valid(target) or target.hp <= 0.0:
		return
	var damage := maxf(0.0, float(effect.get("damage", 0.0)))
	if damage > 0.0 and target.faction != caster.faction:
		target.take_damage(damage, caster, false, bool(effect.get("ignore_reduction", false)), source_id)
		if not _gameplay_rng_issue.is_empty(): return
	var healing := maxf(0.0, float(effect.get("heal", 0.0)) \
		+ target.max_hp * maxf(0.0, float(effect.get("heal_max_hp_pct", 0.0))))
	if healing > 0.0 and target.faction == caster.faction:
		target.heal(healing, caster, source_id)
	var dur := maxf(0.0, float(effect.get("duration", effect.get("dur", 0.0))))
	if float(effect.get("shield", 0.0)) > 0.0 and target.faction == caster.faction:
		target.apply_shield(float(effect["shield"]), dur)
	if float(effect.get("damage_reduction", 0.0)) > 0.0 and target.faction == caster.faction:
		target.apply_damage_reduction(float(effect["damage_reduction"]), dur, String(source_id).hash())
	if float(effect.get("attack_mult", 0.0)) > 0.0 and target.faction == caster.faction:
		target.apply_temp_atk(float(effect["attack_mult"]), dur)
	if float(effect.get("attack_add", 0.0)) != 0.0 and target.faction == caster.faction:
		target.apply_temp_atk_add(float(effect["attack_add"]), dur)
	if float(effect.get("attack_speed", 0.0)) > 0.0 and target.faction == caster.faction:
		target.apply_atkspeed(float(effect["attack_speed"]), dur)
	if float(effect.get("move_speed", 0.0)) > 0.0 and target.faction == caster.faction:
		target.apply_move_boost(float(effect["move_speed"]), dur)
	if float(effect.get("lifesteal", 0.0)) > 0.0 and target.faction == caster.faction:
		target.apply_lifesteal(float(effect["lifesteal"]), dur)
	if float(effect.get("slow", 0.0)) > 0.0 and target.faction != caster.faction:
		target.apply_slow(float(effect["slow"]), dur)
	if float(effect.get("stun", 0.0)) > 0.0 and target.faction != caster.faction:
		target.apply_stun(float(effect["stun"]))
	if float(effect.get("root", 0.0)) > 0.0 and target.faction != caster.faction:
		target.apply_root(float(effect["root"]))


## 被动物品事件分发：只在攻击/受击/击杀等既有结算点触发，不做全战场逐帧扫描。
func trigger_item_event(owner: SagaUnit, event: String, context: Dictionary) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	if owner == null or not is_instance_valid(owner) or owner.inventory == null \
			or (owner.hp <= 0.0 and event != "on_death"):
		return
	for rec_v in owner.inventory.event_passives(event):
		var rec: Dictionary = rec_v
		var passive: Dictionary = rec.get("passive", {})
		var effect_v = rec.get("effect", {})
		var trigger: Dictionary = effect_v if effect_v is Dictionary else {}
		var uid := int(rec.get("uid", 0))
		if not owner.inventory.proc_ready(uid, event):
			continue
		var proc_roll := gameplay_randf()
		if not proc_roll.ok: return
		if proc_roll.value > clampf(float(trigger.get("chance", passive.get("chance", 1.0))), 0.0, 1.0):
			continue
		if float(trigger.get("hp_below", 0.0)) > 0.0 \
				and owner.hp / maxf(owner.max_hp, 1.0) > float(trigger["hp_below"]):
			continue
		var explicit_target: SagaUnit = null
		var selector := String(trigger.get("target", ""))
		if selector == "attacker":
			explicit_target = context.get("attacker")
		elif selector == "self":
			explicit_target = owner
		else:
			explicit_target = context.get("target")
			if explicit_target == null and float(trigger.get("damage", 0.0)) <= 0.0:
				explicit_target = owner
		var center := explicit_target.position if explicit_target != null and is_instance_valid(explicit_target) else owner.position
		var source := "item_passive:" + String(rec.get("item_id", ""))
		# 先占用触发锁再结算效果，避免双方反伤类物品在同一调用栈里互相递归。
		var proc_cd := maxf(0.001, float(trigger.get("cooldown",
			trigger.get("interval", passive.get("cooldown", 0.0)))))
		owner.inventory.start_proc_cooldown(uid, event, proc_cd)
		_apply_item_effect_bundle(owner, String(rec.get("item_id", "")), effect_v, trigger, center, explicit_target, source)
		if not _gameplay_rng_issue.is_empty(): return


func swap_hero_items(hero: SagaUnit, from_slot: int, to_slot: int) -> bool:
	if not _gameplay_rng_issue.is_empty(): return false
	return hero != null and is_instance_valid(hero) and hero.inventory != null \
		and hero.inventory.swap_slots(from_slot, to_slot)


func transfer_hero_item(from_hero: SagaUnit, slot: int, to_hero: SagaUnit) -> bool:
	if not _gameplay_rng_issue.is_empty(): return false
	if from_hero == null or to_hero == null or not is_instance_valid(from_hero) or not is_instance_valid(to_hero) \
			or from_hero == to_hero or from_hero.faction != SagaUnit.FACTION_LIANG \
			or to_hero.faction != SagaUnit.FACTION_LIANG or from_hero.inventory == null or to_hero.inventory == null:
		return false
	if from_hero.hp <= 0.0 or to_hero.hp <= 0.0 or from_hero.garrisoned or to_hero.garrisoned:
		return false
	if from_hero.position.distance_to(to_hero.position) > 200.0:
		msg(Localize.text("请让两位英雄靠近后再转交物品（距离200以内）"), 1.5)
		return false
	var ok := from_hero.inventory.transfer_slot(slot, to_hero.inventory)
	if not ok:
		msg(Localize.format_text("%s 的物品栏已满", to_hero.display_name), 1.3)
	return ok


# 只有玩家确认另一项技能时才换招。瞄准中、同键连按、失效目标与 AI 都不能抢走本次出手。
func can_command_spell(caster: SagaUnit, slot: int) -> bool:
	if not is_instance_valid(caster) or caster.garrisoned or not caster.slot_ready(slot, true):
		return false
	if caster._cast_t <= 0.0:
		return not is_cast_pending(caster, slot)
	return caster.faction == SagaUnit.FACTION_LIANG and is_cast_pending(caster, -1) \
			and not is_cast_pending(caster, slot)


func _replace_manual_spell(caster: SagaUnit) -> void:
	if caster._cast_t > 0.0:
		caster.cancel_cast_windup()
	_cancel_walk_cast_intents(caster)
	_stamp_manual([caster])


func cast_ability(caster: SagaUnit, slot := 0, show_blocked := false, held_key: int = KEY_NONE) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	if is_instance_valid(caster) and (caster.story_outcome != "" or caster.is_captive): return
	if caster == null or not is_instance_valid(caster) or slot < 0 or slot >= caster.slot_count():
		return
	if not can_command_spell(caster, slot):
		if show_blocked:
			_show_cast_blocked(caster, slot)
		return
	# A ready replacement command owns the cursor, including instant/self skills.
	# A blocked click above deliberately preserves the player's current aim.
	cancel_armed()
	_focus_caster(caster)
	var aid: String = caster.ability_slots[slot]["id"]
	var ad: Dictionary = _abilities[aid]
	# Both normal click-to-cast and held hotkeys defer manual takeover.
	if ad["targeted"] and held_key == KEY_NONE and not _desktop_cast_preview() and caster._cast_t <= 0.0:
		_stamp_manual([caster])
		_cancel_walk_cast_intents(caster)
	if ad["targeted"]:
		_release_cast_key = held_key
		_ability_caster = caster
		_ability_armed = aid
		_ability_slot = slot
		Input.set_default_cursor_shape(Input.CURSOR_CROSS)
		if held_key != KEY_NONE:
			hud.show_order_hint(Localize.text(ad["name"]) + " · " + Localize.text("松键施法，右键取消"), 2.5, true)
			return
		var aim_hint := Localize.text("左键选择目标位置")
		if String(ad.get("target", "point")) == "unit":
			aim_hint = Localize.text("左键点选目标单位（超射程会自动走近再放）")
		hud.show_message(Localize.format_text("%s · %s：%s", [caster.display_name, ad["name"], aim_hint]), 2.5)
	else:
		_replace_manual_spell(caster)
		_begin_cast(caster, slot, caster.position)


## 玩家从命令卡/触屏技能轨快速连点时给出真实阻塞原因。多充能技能第一发抬手期间
## 第二次点击不是“没能量”，只是上一发尚未结算；以前这里静默 return，容易误判成只有1点充能。
func _show_cast_blocked(caster: SagaUnit, slot: int) -> void:
	if hud == null or caster == null or not is_instance_valid(caster) or slot < 0 or slot >= caster.slot_count():
		return
	var text := Localize.text("暂时无法施放")
	if is_cast_pending(caster, slot) or caster._cast_t > 0.0:
		text = Localize.text("上一发仍在施法，请稍候")
	elif caster.slot_max_charges(slot) > 0 and caster.slot_charges(slot) <= 0:
		text = Localize.text("能量恢复中")
	elif float(caster.ability_slots[slot].get("cd_t", 0.0)) > 0.0:
		text = Localize.text("技能冷却中")
	elif caster._silence_t > 0.0:
		text = Localize.text("沉默中，无法施法")
	elif caster._stun_t > 0.0:
		text = Localize.text("眩晕中，无法施法")
	hud.show_message(Localize.format_text("%s：%s", [caster.display_name, text]), 1.2)


## QWER：对「活动英雄」的第 slot 个技能（学习/施放/提示）
## QWER 命令热键：按活动单位上下文分派（英雄技能 / 工人建造 / 建筑训练）
func _command_hotkey(slot: int, batch_requested := false, held_key: int = KEY_NONE) -> void:
	var au := active_unit()
	if au == null:
		return
	if au.is_hero and au.slot_count() > 0:
		var quick := Settings.cast_on_release and _desktop_cast_preview()
		_cast_ability_slot(slot, held_key if quick else KEY_NONE)
	elif economy and au.is_worker:
		_worker_hotkey(slot)   # 分类页分派（建筑/塔/陷阱/维修）
	elif economy and au.is_building and not au.is_constructing and au.setup_def.has("produces"):
		var tm := train_menu(au)
		if slot < tm.size():
			queue_train_multi(au, String(tm[slot]["key"]), batch_requested)
	elif economy and au.is_building and not au.is_constructing and au.setup_def.has("trades"):
		var trm := trade_menu(au)
		if slot < trm.size():
			do_trade(String(trm[slot]["give"]))


## 循环选中闲置喽啰（经典RTS式）
func _cycle_idle_worker(select_all := false) -> void:
	var idle: Array[SagaUnit] = []
	for offset in range(units.size()):
		var index := (_idle_i + offset) % units.size()
		var worker: SagaUnit = units[index]
		if not is_instance_valid(worker) or worker.faction != SagaUnit.FACTION_LIANG or not worker.is_idle_worker():
			continue
		if not select_all:
			# Keep the cursor in the unit roster when the previous worker starts a job.
			_idle_i = index + 1
			_set_selection([worker])
			center_camera_cell(map.world_to_cell(worker.position))
			return
		idle.append(worker)
	if idle.is_empty():
		hud.show_message(Localize.text("没有闲置的喽啰"), 1.2)
	else:
		_set_selection(idle)


## 双击选同屏同类（经典RTS式）
func _select_all_type(proto: SagaUnit, additive: bool) -> void:
	if proto == null or proto.faction != SagaUnit.FACTION_LIANG or proto.is_resource or proto.is_constructing:
		return
	# 「屏幕内」要在 ISO 世界空间判定：to_screen(u.position) 是世界坐标，而 get_visible_rect()
	# 是屏幕像素——空间不符会几乎一个都框不中（之前双击选同类失效的根因）。这里用相机中心+缩放
	# 算出当前可见的世界矩形，再向外放宽 64px 让贴边单位也算「在屏内」。
	var vsize: Vector2 = get_viewport().get_visible_rect().size / camera.zoom
	var vrect := Rect2(camera.view_center() - vsize * 0.5, vsize)
	if not proto.is_building:
		vrect = vrect.grow(64.0)
	var sel: Array = selection.duplicate() if additive else []
	if proto.is_building and not sel.has(proto):
		sel.append(proto)   # 贴边只露出一部分的建筑也能点中。
	for u in units:
		if is_instance_valid(u) and u.faction == SagaUnit.FACTION_LIANG and u.hp > 0.0 and u.is_building == proto.is_building and not u.is_constructing and not u.garrisoned and u.story_outcome == "" \
				and u.key == proto.key and (viewport_bridge.contains(u.position,25.) if viewport_bridge!=null else vrect.has_point(to_screen(u.position))) and not sel.has(u):
			sel.append(u)
	_set_selection(sel)
	if proto.is_building and hud != null and hud.has_method("notify_contextual_hint_completed"):
		var same_blds := 0
		for u in sel:
			if is_instance_valid(u) and u.is_building and not u.is_constructing and u.key == proto.key:
				same_blds += 1
		if same_blds >= 2 and not _trainable_keys(proto).is_empty():
			hud.notify_contextual_hint_completed("multi_barracks")


func _cast_ability_slot(slot: int, held_key: int = KEY_NONE) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	var h := active_unit()
	if h == null or not h.is_hero or slot >= h.slot_count():
		return
	var s: Dictionary = h.ability_slots[slot]
	if bool(s["passive"]) and not h.slot_has_active(slot):   # 纯被动不可施放；混合被动（宋江R）可主动放
		return
	if int(s["rank"]) <= 0:
		hud.show_message(Localize.format_text("%s 尚未学习该技能（升级后点 + 学习）", h.display_name), 1.5)
		return
	if can_command_spell(h, slot):
		cast_ability(h, slot, false, held_key)
	else:
		_show_cast_blocked(h, slot)


## 学习/升级活动英雄的第 slot 个技能（花一点技能点）
func learn_slot(h: SagaUnit, slot: int) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	if h == null or not is_instance_valid(h):
		return
	if not h.can_learn(slot):
		return
	h.learn(slot)
	hud.update_selection_panel(selection)


# A release belongs to the key that successfully armed this particular
# command. Never inherit a previous actor or pixel from an earlier hover.
func _release_aim() -> void:
	var vp := get_viewport()
	var area := vp.get_visible_rect()
	area.size.y -= RTSCamera.PANEL_H
	var pixel: Vector2 = overlay.pointer if overlay is Overlay and overlay.pointer.is_finite() else vp.get_mouse_position()
	if not Settings.cast_on_release or not _desktop_picker() or touch_orders or phase != Phase.FIGHT \
			or get_tree().paused or _run_capture_input_closed() or not _gameplay_rng_issue.is_empty() \
			or not is_instance_valid(_ability_caster) or _ability_caster != active_unit() \
			or _ability_caster.hp <= 0.0 or _ability_caster.garrisoned or _ability_caster.story_outcome != "" \
			or not area.has_point(pixel) or vp.gui_get_hovered_control() != null or (hud != null and hud.covers_order_point(pixel)):
		_disarm_ability()
		return
	var direct: bool = _aim_spec().get("target", "point") == "unit"
	var hit: SagaUnit = viewport_bridge.pick_actor(pixel) if direct else null
	var p := to_screen(hit.position) if is_instance_valid(hit) else pointer_point(pixel)
	if p.is_finite() and (direct or _accept_order_ground(pixel, p)):
		_cast_armed_at(p, direct, hit)
	# Click-to-cast can retry a miss. A released hotkey always ends aiming.
	if _release_cast_key != KEY_NONE: _disarm_ability()


func _cast_armed_at(p: Vector2, exact := false, hit: SagaUnit = null) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	var caster := _ability_caster
	var ab := _ability_armed
	var slot := _ability_slot
	if caster == null or not is_instance_valid(caster) or slot >= caster.slot_count() \
			or caster.ability_slots[slot]["id"] != ab or not can_command_spell(caster, slot):
		_disarm_ability()
		return
	var ad: Dictionary = _abilities.get(ab, {})
	if String(ad.get("target", "point")) == "unit":
		# 单体指向：必须点到一个合法单位；点空地保持待指向态（可再点/右键取消）
		var tu := _armed_unit_at(p, String(ad.get("unit_team", "enemy")), exact, hit)
		if tu == null:
			if _release_cast_key != KEY_NONE:
				hud.show_order_hint(Localize.text("没有有效目标"), 1.2)
			else:
				hud.show_message(Localize.text("请点选一个目标单位（右键取消）"), 1.2)
			return
		var invalid := cast_target_error(caster, tu, ad)
		if not invalid.is_empty():
			hud.show_message(Localize.text(invalid), 1.2)
			return
		_replace_manual_spell(caster)
		_disarm_ability()
		var rng := ability_cast_range(caster, ad)
		if rng != INF and caster.position.distance_to(tu.position) > rng:
			_queue_walk_cast(caster, slot, tu)   # 超出射程：走近了自动放
		else:
			_begin_cast(caster, slot, tu.position, tu)
		return
	if not p.is_finite(): return
	_replace_manual_spell(caster)
	_disarm_ability()
	var lp := to_logic(p)
	var rng := ability_cast_range(caster, ad)
	if rng != INF and caster.position.distance_to(lp) > rng:
		_queue_walk_cast_point(caster, slot, lp)   # 保留玩家原落点，走进射程后再放
	else:
		_begin_cast(caster, slot, lp)


## 阵营与视野由 _armed_unit_at 校验，附加限制在光标、预览和实际下令时共用。
func cast_target_error(caster: SagaUnit, tu: SagaUnit, ad: Dictionary) -> String:
	if not is_instance_valid(tu): return "没有有效目标"
	if caster == tu and ad.get("effect", {}).get("kind", "") == "swap":
		return "换位请点选其他单位"
	if bool(ad.get("combat_only", false)) and (tu.is_building or tu.is_resource or tu.is_captive):
		return "该技能只能选择作战单位"
	if bool(ad.get("hero_only", false)) and not tu.is_hero:
		return "该技能只能选择敌方武将"
	return ""


func _aim_spec() -> Dictionary:
	if _ability_armed != "": return _abilities.get(_ability_armed, {})
	if _item_armed != "": return item_def(_item_armed).get("active", {})
	return {}


func _projected_enemy(hit: SagaUnit) -> bool:
	return is_instance_valid(hit) and hit.faction == SagaUnit.FACTION_GUAN and hit.hp > 0.0 \
		and not hit.is_resource and not hit.garrisoned and hit.story_outcome == "" \
		and hit._invis_t <= 0.0 and not hit.hidden_in_reeds and (not fog or is_visible_world(hit.position))


## 单体指向以本次事件的三维命中为准。明确点空或阵营不符时，不能改选附近单位。
func _armed_unit_at(p: Vector2, team: String, exact := false, hit: SagaUnit = null) -> SagaUnit:
	if exact:
		if team != "ally" and _projected_enemy(hit): return hit
		if team != "enemy" and is_instance_valid(hit) and hit.faction == SagaUnit.FACTION_LIANG and hit.hp > 0.0 \
				and not hit.is_building and not hit.is_resource and not hit.garrisoned and hit.story_outcome == "":
			return hit
		return null
	if team == "enemy":
		return _enemy_at(p)
	if team == "ally":
		return _unit_at(p)
	var e := _enemy_at(p)
	return e if e != null else _unit_at(p)


func _disarm_ability() -> void:
	_release_cast_key = KEY_NONE
	_ability_armed = ""
	_ability_caster = null
	_ability_slot = 0
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)


func cancel_pending_cast(caster: SagaUnit) -> void:
	if caster == null:
		return
	if not _pending_casts.is_empty():
		_pending_casts = _pending_casts.filter(func(pc: Dictionary) -> bool: return pc.get("caster") != caster)
	cancel_pending_item_cast(caster)


func is_manual_aiming(caster: SagaUnit) -> bool:
	return (_ability_armed != "" and _ability_caster == caster) or (_item_armed != "" and _item_caster == caster)


## SagaUnit 队列门闩：抬手计时归零但本帧尚未结算时，也不能抢跑下一条移动。
func unit_action_queue_busy(caster: SagaUnit) -> bool:
	if not is_instance_valid(caster):
		return false
	if _pending_casts.is_empty() and _pending_item_casts.is_empty() and _walk_casts.is_empty() and _walk_item_casts.is_empty():
		return false
	if is_cast_pending(caster, -1): return true
	for pc in _pending_item_casts:
		if pc.get("caster") == caster and int(pc.get("serial", -1)) == caster._cast_serial:
			return true
	for wc in _walk_casts:
		if wc.get("c") == caster and int(wc.get("serial", -1)) == caster._order_serial:
			return true
	for wc in _walk_item_casts:
		if wc.get("c") == caster and int(wc.get("serial", -1)) == caster._order_serial:
			return true
	return false


func hero_command_state(hero: SagaUnit, slot: int) -> Dictionary:
	if not is_instance_valid(hero) or hero.hp <= 0.0:
		return {"state": "controlled", "label": Localize.text("阵亡")}
	if hero._stun_t > 0.0:
		return {"state": "controlled", "label": Localize.text("眩晕"), "remaining": hero._stun_t}
	if hero._silence_t > 0.0:
		return {"state": "controlled", "label": Localize.text("沉默"), "remaining": hero._silence_t}
	if hero.garrisoned:
		return {"state": "controlled", "label": Localize.text("驻军")}
	if _ability_caster == hero and _ability_armed != "" and _ability_slot == slot:
		return {"state": "aiming", "label": Localize.text("瞄准中")}
	for wc in _walk_casts:
		if wc.get("c") == hero and int(wc.get("slot", -1)) == slot and int(wc.get("serial", -1)) == hero._order_serial:
			return {"state": "approaching", "label": Localize.text("接近目标")}
	if is_cast_pending(hero, slot):
		return {"state": "casting", "label": Localize.text("施法中"), "remaining": hero._cast_t, "span": hero._cast_dur}
	if hero._channel_t > 0.0:
		# 读出实际引导的技能。其他三个槽暂不可用，不能都亮起施法进度。
		if slot>=0 and slot<hero.slot_count():
			var key := String(hero.ability_slots[slot]["id"])
			for ch: Dictionary in _channels:
				if ch.caster != hero:continue
				var source := String(ch.eff.get("_ability_id",""))
				if source==key or (source.is_empty() and ability_def(key).get("effect",{}).get("kind","")=="channel"):
					return {"state": "casting", "label": Localize.text("引导中"), "remaining": hero._channel_t, "span": hero._channel_dur}
		return {"state": "busy", "label": Localize.text("引导中")}
	if hero._charge_t > 0.0 or hero._charge_dash > 0.0:
		return {"state": "controlled", "label": Localize.text("冲锋中")}
	return {"state": "ready", "label": ""}


func _report_cast_cancel(caster: SagaUnit, item := false) -> void:
	if is_instance_valid(caster) and caster.faction == SagaUnit.FACTION_LIANG \
			and (caster.manual_order_active or caster.manual_order_t > 0.0):
		msg(Localize.text("目标不可用，物品命令已取消") if item else Localize.text("目标不可用，施法已取消"), 1.5)


## SagaHUD 查询：某个技能是否正在抬手待结算。这与 cd_t 是两个独立状态，不能把抬手误画成「冷却 0」。
func is_cast_pending(caster: SagaUnit, slot: int) -> bool:
	if caster == null or not is_instance_valid(caster):
		return false
	for pc in _pending_casts:
		if pc.get("caster") == caster and (slot < 0 or int(pc.get("slot", -1)) == slot) \
				and int(pc.get("serial", -1)) == caster._cast_serial:
			return true
	return false


## 花荣·切刀/挂弓：在弓与刀之间切换（命令卡按钮触发）。
func toggle_hero_melee(hero) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	if hero == null or not is_instance_valid(hero) or not hero.can_melee_switch:
		return
	hero.toggle_melee()
	Sfx.play("click")
	hud.show_message(Localize.format_text("%s · %s", [hero.display_name, Localize.text("拔刀近战（+10% 吸血）") if hero.melee_mode else Localize.text("挂弓远射")]), 1.8)
	hud.refresh_command()   # 刷新命令卡，更新「持刀/持弓」按钮态


## 指向技能施法距离：点目标 AoE 不再全图可放。基础 380px + 技能自身半径（越大的招允许放得越远），
## effect.cast_range 可显式覆写。豁免（返回 INF=全图）：global_nuke 全图轰本来就是设计；
## 宋江/花荣定位就是超视距支援（保持全图）；blink/charge/blink_shot/ice_wall 默认由自身长度限制，
## 但 effect.cast_range 可显式覆盖默认豁免（公孙胜冰墙用它让预览、走近施法和实际落墙距离一致）。
## 钳制沿「施法者→点击点」射线收短：方向型技能（line/fissure/fire_line 等）方向不变，行为零差异。
const DEFAULT_CAST_RANGE := 380.0
const CAST_RANGE_EXEMPT := ["global_nuke", "blink", "charge", "blink_shot", "ice_wall"]
const CAST_RANGE_FREE_HEROES := ["song_jiang", "hua_rong"]

func ability_cast_range(caster: SagaUnit, ad: Dictionary) -> float:
	if not bool(ad.get("targeted", false)):
		return INF
	var eff: Dictionary = ad.get("effect", {})
	var kind := String(eff.get("active_kind", eff.get("kind", "")))
	# 显式射程优先于种类豁免：既可限制单体狙击，也可让自带长度的冰墙拥有所见即所得的施法环。
	if eff.has("cast_range"):
		var range_scale := _range_growth_scale(_hero_rb(caster), float(eff.get("cast_range_growth", 1.0))) \
				if bool(eff.get("scale_cast_range", true)) else 1.0
		return float(eff["cast_range"]) * range_scale
	if kind in CAST_RANGE_EXEMPT:
		return INF
	if caster != null and is_instance_valid(caster) and String(caster.key) in CAST_RANGE_FREE_HEROES:
		return INF
	var base: float = DEFAULT_CAST_RANGE + float(ad.get("radius", 0.0))
	return base * _hero_rb(caster)


func _clamp_cast_point(caster: SagaUnit, ad: Dictionary, lp: Vector2) -> Vector2:
	var rng := ability_cast_range(caster, ad)
	if rng == INF:
		return lp
	var off := lp - caster.position
	if off.length() <= rng:
		return lp
	return caster.position + off.normalized() * rng


## 施法抬手：技能不再瞬发——先让英雄抬手蓄势 CAST_WINDUP 秒（带蓄能辉光），归零后才结算。
## 目标点 lp 在点击瞬间已锁定，抬手只是表演；抬手期间技能仍占「就绪」，靠 _cast_t>0 防连发。
func _begin_cast(caster: SagaUnit, slot: int, lp: Vector2, tgt: SagaUnit = null, preserve_queue := false) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	if is_instance_valid(caster) and (caster.story_outcome != "" or caster.is_captive): return
	if caster == null or not is_instance_valid(caster):
		return
	# AI decisions run before pending casts settle. When windup just reached
	# zero, replacing its serial here would cancel that spell forever.
	if caster._cast_t > 0.0 or is_cast_pending(caster, -1):
		return
	var aid: String = caster.ability_slots[slot]["id"]
	var ad: Dictionary = _abilities.get(aid, {})
	# 单体指向：AI/兜底路径没显式给目标时，以落点最近的敌方单位为目标（玩家路径由 _cast_armed_at 传入）
	if String(ad.get("target", "point")) == "unit" and (tgt == null or not is_instance_valid(tgt)):
		if String(ad.get("unit_team", "enemy")) != "ally":
			tgt = _nearest_foe_unit(lp, caster.faction)
	if bool(ad.get("hero_only", false)) and (tgt == null or not is_instance_valid(tgt) or not tgt.is_hero):
		return
	if tgt == caster and ad.get("effect", {}).get("kind", "") == "swap": return
	if tgt != null and is_instance_valid(tgt):
		lp = tgt.position
	var col: Color = ad.get("color", Color(0.82, 0.86, 1.0))
	if bool(ad.get("targeted", false)):
		var cast_range := ability_cast_range(caster, ad)
		if String(ad.get("target", "point")) == "unit" and tgt != null and cast_range != INF \
				and caster.position.distance_to(tgt.position) > cast_range:
			return   # 单体技能不能像点地技那样把落点钳短后仍隔空命中原目标
		lp = _clamp_cast_point(caster, ad, lp)   # 超出施法距离 → 沿射线收短到最远可放点
	# 非指向式扇击与冲刺在抬手时锁定方向，普通自身范围技能仍然以自身为中心。
	if not bool(ad.get("targeted",false)) and ad.get("effect",{}).get("kind","") in ["sector_nuke","charge"]:
		var front:=_nearest_foe_unit(caster.position,caster.faction)
		if is_instance_valid(front) and caster.position.distance_to(front.position)<=_untargeted_reach(caster,ad)+front.radius:
			lp=front.position
		else:
			lp=caster.position+Vector2.LEFT*64. if caster.face_left else caster.position+Vector2.RIGHT*64.
	# 自身圆场类技能通常没有有效点击方向。需要具名动作朝向时，只把最近且
	# 在声明半径内的敌人用于美术锁向；伤害中心和目标规则仍按原技能执行。
	var facing_point := lp
	var visual: Dictionary = ad.get("visual", {})
	if bool(visual.get("face_nearest_foe", false)):
		var facing_foe := _nearest_foe_unit(caster.position, caster.faction)
		if facing_foe != null and is_instance_valid(facing_foe):
			var facing_radius := float(visual.get("face_nearest_foe_radius", ad.get("radius", 0.0))) \
					+ caster.radius + facing_foe.radius
			if caster.position.distance_to(facing_foe.position) <= facing_radius:
				facing_point = facing_foe.position
	caster._face_dir(facing_point - caster.position, true)   # 起手立即锁定施法方向，不能被四向磁滞留在旧朝向
	var windup := float(ad.get("cast_windup", CAST_WINDUP))
	caster.begin_cast_windup(windup, col, preserve_queue)
	play_effect.emit("windup",caster.position,{"id":aid,"caster":caster,"target":facing_point,"duration":windup,"color":col,"target_unit":tgt,"slot":slot,"serial":caster._cast_serial})
	_pending_casts.append({"caster": caster, "slot": slot, "lp": lp, "tgt": tgt, "serial": caster._cast_serial})
	if aid == "hua_blade" and tgt != null and is_instance_valid(tgt):
		var aim := HuaSnipeAimFx.new()   # R 的 1 秒蓄力全程可见：收束准星 + 单体瞄准线
		aim.caster = caster
		aim.target = tgt
		aim.life = windup
		aim.col = col
		fx_root.add_child(aim)
	unit_sound(caster, "cast", -0.6, 0.05, 90)        # 抬手蓄能轻响（结算时各分支另有命中声）


## 抬手结算：每帧检查待结算队列，施法者抬手归零即真正放招（死亡/失效则丢弃）。
func _tick_pending_casts() -> void:
	if not _gameplay_rng_issue.is_empty(): return
	if _pending_casts.is_empty():
		return
	var keep: Array = []
	for pc in _pending_casts:
		var c = pc["caster"]
		if c == null or not is_instance_valid(c) or c.hp <= 0.0:
			continue                        # 抬手途中阵亡：取消
		if int(pc.get("serial", -1)) != c._cast_serial:
			continue                        # 被控制、停止、据守打断，或已被下一次起手替代
		if c._cast_t > 0.0:
			keep.append(pc)                 # 仍在抬手
		else:
			var tgt = pc.get("tgt")
			if typeof(tgt) == TYPE_OBJECT and not is_instance_valid(tgt):
				_report_cast_cancel(c)
				continue   # A freed Object may compare equal to null; never pass it to a typed cast API.
			if tgt != null and (not is_instance_valid(tgt) or tgt.hp <= 0.0 or tgt.garrisoned or tgt.story_outcome != "" \
					or not target_visible_to(c, tgt)):
				_report_cast_cancel(c)
				continue
			_do_ability(c, int(pc["slot"]), pc["lp"], tgt)
			if not _gameplay_rng_issue.is_empty(): return
	_pending_casts = keep


## 技能音效名：签名 id 优先，否则按 effect.kind，再退 "cast"。
## 数据化技能结算：按 effect.kind 统一处理；伤害/治疗随技能等级缩放。
## 英雄倍率改动 → 实时重算在场你方英雄属性（血量随 n 缩放，保留当前血量百分比）。CD/范围/伤害在施放时即时取值无需重算。
func _ignores_defense_scale() -> bool:
	return level != null and level.has_method("ignores_defense_scale") and bool(level.ignores_defense_scale())


func _hero_boost_refresh() -> void:
	var cur: float = Campaign.hero_mult if (Campaign.scale_on and not _ignores_defense_scale()) else 1.0
	if cur == _last_hb:
		return
	_last_hb = cur
	for u in units:
		if is_instance_valid(u) and u.is_hero and u.faction == SagaUnit.FACTION_LIANG:
			u._recompute_hero_stats()


## 英雄倍率(改变倍率开启 + 你方英雄)：n=clamp(Campaign.hero_mult,1,3)。
## 与 SagaUnit.hero_boost_n 同门禁：仅驻守/自定义据守/竞技场生效（修 1v1 跨模式泄漏；固定试炼不受倍率串扰）。
func _hero_boost_n(u: SagaUnit) -> float:
	if u == null or not u.is_hero or u.faction != SagaUnit.FACTION_LIANG or not Campaign.scale_on or _ignores_defense_scale():
		return 1.0
	if not (Campaign.skirmish or Campaign.custom_defense):
		return 1.0
	return clampf(float(Campaign.hero_mult), 1.0, 3.0)


func _hero_rb(u: SagaUnit) -> float:   # 范围(半径)倍率 1+(n-1)·0.4（n3=1.8×、面积3.24×）
	return 1.0 + (_hero_boost_n(u) - 1.0) * 0.4


func _hero_db(u: SagaUnit) -> float:   # 伤害倍率 1+(n-1)/4
	return 1.0 + (_hero_boost_n(u) - 1.0) / 4.0


## 敌方倍率 e（改变倍率开启时；1~5）：小兵数量×e；血量×(1+(e-1)/3)、攻击×(1+(e-1)/4)。
func _enemy_e() -> float:
	return clampf(float(Campaign.enemy_mult), 1.0, 5.0) if (Campaign.scale_on and not _ignores_defense_scale()) else 1.0


func enemy_count_mult() -> float:
	return _enemy_e()


func enemy_hp_mult() -> float:
	return 1.0 + (_enemy_e() - 1.0) / 3.0


func enemy_atk_mult() -> float:
	return 1.0 + (_enemy_e() - 1.0) / 4.0


## 给一个已落点的敌方单位按敌方倍率放大 血/攻（小兵+大将都调；数量由出兵处×e）。基/现值同步缩放，兼顾英雄重算。
func apply_enemy_scale(u: SagaUnit) -> void:
	if not Campaign.scale_on or _ignores_defense_scale() or not is_instance_valid(u):
		return
	var hpf := enemy_hp_mult()
	var atkf := enemy_atk_mult()
	if hpf != 1.0:
		u._base_hp *= hpf
		u.max_hp *= hpf
		u.hp = u.max_hp
	if atkf != 1.0:
		u._base_atk *= atkf
		u.atk *= atkf


func _scale_num_arr(a: Array, f: float) -> Array:
	var o: Array = []
	for v in a:
		o.append(float(v) * f)
	return o


## 把通用范围倍率 rb 的“额外成长部分”按技能压缩；1=完整成长，0=固定基础范围。
func _range_growth_scale(rb: float, growth: float) -> float:
	return 1.0 + maxf(0.0, rb - 1.0) * maxf(0.0, growth)


## 英雄倍率：返回按 rb(范围:radius/radius_ranks/len/width)、db(伤害:dmg/dps/dps_ranks/impact_ranks/dot_total/total)。
## 技能可用 scale_radius/scale_len/scale_width=false 单独固定某维；也可用 radius/len/width_growth 压缩额外成长。
## fixed_geometry=true 则全部固定。
## 缩放后的技能 def 深拷贝（不动原表、不缩 heal/slow/dur/atk 等）。rb=db=1 时原样返回（零开销）。
func _scaled_ability(ad: Dictionary, rb: float, db: float) -> Dictionary:
	if rb == 1.0 and db == 1.0:
		return ad
	var out := ad.duplicate(true)
	var eff: Dictionary = out.get("effect", {})
	var fixed_geometry := bool(eff.get("fixed_geometry", false))
	var scale_radius := bool(eff.get("scale_radius", true))
	var radius_rb := _range_growth_scale(rb, float(eff.get("radius_growth", 1.0)))
	if out.has("radius") and not fixed_geometry and scale_radius:
		out["radius"] = float(out["radius"]) * radius_rb
	if out.has("radius_ranks") and not fixed_geometry and scale_radius:
		out["radius_ranks"] = _scale_num_arr(out["radius_ranks"], radius_rb)
	if eff.has("len") and not fixed_geometry and bool(eff.get("scale_len", true)):
		eff["len"] = float(eff["len"]) * _range_growth_scale(rb, float(eff.get("len_growth", 1.0)))
	if eff.has("width") and not fixed_geometry and bool(eff.get("scale_width", true)):
		eff["width"] = float(eff["width"]) * _range_growth_scale(rb, float(eff.get("width_growth", 1.0)))
	for k in ["dmg", "dps", "dot_total", "total"]:
		if eff.has(k):
			eff[k] = float(eff[k]) * db
	for k in ["dmg_ranks", "dps_ranks", "impact_ranks"]:
		if eff.has(k):
			eff[k] = _scale_num_arr(eff[k], db)
	return out


## 通用「效果骑手」结算（三轴模型的效果轴）：任何 kind 命中一个单位后调它，把 effect 里声明的
## 控制/减益一次性挂上——slow/stun/def_down/blind/silence/amp/root/disarm。新增 kind 不再复制这堆 if。
func _apply_riders(u: SagaUnit, eff: Dictionary, rank: int, caster: SagaUnit = null) -> void:
	if is_instance_valid(u) and u.story_outcome != "": return
	if is_instance_valid(caster) and caster.story_outcome != "": return
	if eff.get("slow", 0.0) > 0.0:
		u.apply_slow(eff["slow"], float(eff.get("slow_dur", 2.0)), String(eff.get("_ability_id", "")))
	if eff.get("stun", 0.0) > 0.0 and (not eff.has("rune_stun") or u.entity_id in eff.rune_stun):
		u.apply_stun(eff["stun"])
	if eff.has("def_down"):
		u.apply_def_down(float(_pick(eff["def_down"], rank)), float(eff.get("def_down_dur", 8.0)))
	if eff.has("blind") and (not eff.has("blind_targets") or u.entity_id in eff.blind_targets):
		u.apply_blind(float(eff["blind"]))
	if eff.get("silence", 0.0) > 0.0:
		u.apply_silence(float(eff["silence"]))
	if eff.get("amp", 0.0) > 0.0:
		u.apply_dmg_amp(float(eff["amp"]), float(eff.get("amp_dur", 6.0)))
	if eff.get("root", 0.0) > 0.0:
		u.apply_root(float(eff["root"]))
	if eff.get("disarm", 0.0) > 0.0:
		u.apply_disarm(float(eff["disarm"]))
	if eff.get("taunt", 0.0) > 0.0 and caster != null and is_instance_valid(caster) and (not eff.has("rune_taunt") or u.entity_id in eff.rune_taunt):
		u.apply_taunt(caster, float(eff["taunt"]))
	if String(eff.get("dispel", "")) == "buffs":
		u.dispel(true)   # 樊瑞·驱敌方增益（命中即抹掉护盾/攻增/加速/隐身）
	if eff.get("hex", 0.0) > 0.0:
		u.apply_hex(float(eff["hex"]))   # 变形术：沉默+缴械+减速的组合软控 + 小猪替身视觉


func _do_ability(caster: SagaUnit, slot: int, lp: Vector2, tgt: SagaUnit = null, repeat := false, line_origin := Vector2.INF, banner_offset := 0, line_hits = null, variation: Dictionary = {}) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	if not is_instance_valid(caster) or (not repeat and not caster.slot_ready(slot)):
		return
	var aid: String = caster.ability_slots[slot]["id"]
	var ad: Dictionary = _scaled_ability(_abilities[aid], _hero_rb(caster), _hero_db(caster))   # 英雄倍率
	if not repeat and level.on_ability(self, caster, aid, lp):
		caster.slot_start_cd(slot)
		_start_song_shared_cooldown(caster, aid)
		return
	var rank := int(caster.ability_slots[slot]["rank"])
	var sc := 0.6 + 0.4 * float(rank)     # rank1=1.0 rank2=1.4 rank3=1.8
	var eff: Dictionary = ad.get("effect", {})
	# 伤害事件随效果携带来源技能；延迟弹道/DOT 也可沿原记录准确归因，无需逐帧反查。
	eff["_ability_id"] = aid
	# 单体指向（target:"unit"）：抬手期间跟踪目标，结算时以目标当前位置为落点；
	# 目标在抬手途中阵亡/驻入 → 取消施放（不进 CD 不白费）。AI 的目标兜底解析在 _begin_cast。
	if tgt != null and (not is_instance_valid(tgt) or tgt.hp <= 0.0 or tgt.garrisoned or tgt.story_outcome != ""):
		tgt = null
	if String(ad.get("target", "point")) == "unit":
		if tgt == null:
			return
		if bool(ad.get("combat_only", false)) and (tgt.is_building or tgt.is_resource or tgt.is_captive):
			return
		if bool(ad.get("hero_only", false)) and not tgt.is_hero:
			return
		if tgt == caster and eff.get("kind", "") == "swap": return
		lp = tgt.position
	var sound := sound_position(caster)
	if sound.is_finite() and not repeat:
		Sfx.play_ability(aid, String((ad.get("visual", {}) as Dictionary).get("theme", "")),
				String(eff.get("active_kind", eff.get("kind", ""))), -1.0, sound)
	# 兼容旧技能数据/模组的武器切换分支；新版花荣 R 已改为 hua_snipe，不再进入这里。
	if String(eff.get("kind", "")) == "weapon_toggle":
		caster.toggle_melee()
		_spawn_ability_fx(caster.position, 46.0, ad["color"])
		hud.show_message(Localize.format_text("%s · %s", [caster.display_name, Localize.text("拔刀近战（+10% 吸血）") if caster.melee_mode else Localize.text("挂弓远射")]), 1.8)
		caster.slot_start_cd(slot)
		hud.refresh_command()
		return
	var origin_3d:=caster.position
	if repeat and line_origin.is_finite():origin_3d=line_origin
	var r: float = ad["radius"]
	var center: Vector2 = lp if ad["targeted"] or eff.get("kind","") in ["sector_nuke","charge"] else caster.position
	if repeat and caster.encounter!=null and not variation.is_empty():
		r=variation.get("radius",r)
		eff=eff.duplicate()
		eff.merge(variation,true)
		center=lp
	if not repeat and caster.encounter!=null:
		# 消耗仍由本函数处理。变招只读本次的独立技能副本，绝不修改共享技能表。
		var change:Dictionary=caster.encounter.glyphs.before_skill(caster,slot,center,tgt,r,eff)
		if not change.is_empty():
			center=change.get("at",center)
			lp=center
			r=change.get("r",r)
			if change.has("effect"):eff=change.effect
			if change.has("origin"):origin_3d=change.origin
	elif not repeat and field_talents:
		field_talents.prepare(caster,aid,center,tgt,r,eff)
	# 指向型技能打到阴影区 → 短暂照亮落点（花荣箭雨/宋江放火等：「看清自己往哪儿打」）
	if bool(ad.get("targeted", false)):
		_reveal_fog_at(center, r + 40.0, 6.0)
	var ally := caster.faction
	var foe := SagaUnit.FACTION_GUAN if ally == SagaUnit.FACTION_LIANG else SagaUnit.FACTION_LIANG
	var snap := units.duplicate()
	# 施放分派种类：混合被动（声明 active_kind，如宋江 R）按其主动种类走；其余按 effect.kind
	var cast_kind := String(eff["active_kind"]) if eff.has("active_kind") else String(eff.get("kind", ""))
	var event_radius := r
	var contacts: Array = []
	var first_visual := fx_root.get_child_count() if art_event.has_connections() else -1
	match cast_kind:
		"rally_heroes":   # 宋江 R·号令众将：按 R 自身等级全图救援英雄并定向解控
			var rally_heal := float(_pick(eff.get("active_heal_ranks", [90.0, 140.0, 190.0]), rank))
			for u in snap:
				if is_instance_valid(u) and u.faction == ally and u.is_hero and u.hp > 0.0 and not u.garrisoned and u.story_outcome == "":
					contacts.append({"at":u.position, "unit":u})
					u.heal(rally_heal, caster)
					if bool(eff.get("cleanse_command_control", false)):
						u.cleanse_command_control()
					spawn_impact(u.position + Vector2(0, -10), false, u)   # 群英金光
		"rally":
			var rally_atk := float(_pick(eff["atk_mult_ranks"], rank)) if eff.has("atk_mult_ranks") \
					else float(eff.get("atk_mult", 1.0))
			for u in snap:
				if is_instance_valid(u) and u.faction == ally and not u.is_building and not u.garrisoned and u.story_outcome == "" and u.hp > 0.0 \
						and caster.position.distance_to(u.position) <= r:
					contacts.append({"at":u.position, "unit":u})
					u.heal(float(eff["heal"]) * sc, caster)
					u.apply_temp_atk(rally_atk, eff["dur"], aid)
					spawn_impact(u.position + Vector2(0, -10), false, u)   # 鼓舞金光
		"haste":
			for u in snap:
				if is_instance_valid(u) and u.faction == ally and not u.is_building and not u.garrisoned and u.story_outcome == "" and u.hp > 0.0 \
						and caster.position.distance_to(u.position) <= r:
					contacts.append({"at":u.position, "unit":u})
					u.apply_slow(eff["speed_mult"], eff["dur"], aid)
		"smite":
			var needs_contact := bool(eff.get("needs_contact",false))
			for u in snap:
				if eff.get("delayed_strike",false):break
				if is_instance_valid(u) and u.faction == foe and u.hp > 0.0 and not u.garrisoned and u.story_outcome == "" and not u.is_resource \
						and center.distance_to(u.position) <= r:
					if needs_contact and not map.strike_open(caster.position,u.position,caster.radius):
						continue
					if eff.has("rune_allow") and u.entity_id not in eff.rune_allow:continue
					contacts.append({"at":u.position, "unit":u})
					var dmg: float = float(eff["dmg"]) * sc
					if eff.get("cav_bonus", 0.0) > 0.0 and u.is_cavalry:
						dmg *= eff["cav_bonus"]
					if not variation.has("riders") or not variation.riders.has(u.entity_id):
						_apply_riders(u, eff, rank, caster)   # slow/stun/削甲/致盲/沉默/易伤/缠绕/缴械/嘲讽 一站式
						if variation.has("riders"):variation.riders[u.entity_id]=true
					u.take_damage(dmg, caster, false, false, aid)
					if not _gameplay_rng_issue.is_empty(): return
					spawn_impact(u.position, true, u)   # 命中火花
			if eff.get("self_atk", 0.0) > 0.0:
				caster.apply_temp_atk(eff["self_atk"], eff["self_dur"], aid)
			if eff.get("self_lifesteal", 0.0) > 0.0:
				caster.apply_lifesteal(eff["self_lifesteal"], eff["self_lifesteal_dur"], aid)
			if eff.get("self_shield", 0.0) > 0.0:   # 索超急锋叱喝：暴喝后自披硬甲护盾
				caster.apply_shield(float(eff["self_shield"]) * sc, float(eff.get("self_shield_dur", 4.0)), aid)
			if eff.get("amp", 0.0) > 0.0:   # 摄魂咒：一圈紫魂向落点旋拢（易伤标记画在单位身上）
				var amf := AmpCastFx.new()
				amf.position = center
				amf.rad = r
				amf.col = ad["color"]
				fx_root.add_child(amf)
		"hua_pin_target":   # 花荣 E：真正单体定身；后续五次平攻锁定该目标并无视攻击距离
			if tgt != null and is_instance_valid(tgt):
				var pin_dmg := float(_pick(eff.get("dmg_ranks", [24.0, 34.0, 43.0]), rank))
				var pin_root := float(_pick(eff.get("root_ranks", [2.0, 2.5, 3.0]), rank))
				tgt.take_damage(pin_dmg, caster, false, false, aid)
				if not _gameplay_rng_issue.is_empty(): return
				if tgt.hp > 0.0:
					tgt.apply_root(pin_root)
					caster.start_hua_lock(tgt, int(eff.get("lock_shots", 5)))
				var pfx := HuaTargetArrowFx.new()
				pfx.position = caster.position + Vector2(0, -10)
				pfx.end_w = tgt.position
				pfx.col = ad["color"]
				pfx.snipe = false
				pfx.lock_shots = int(eff.get("lock_shots", 5))
				fx_root.add_child(pfx)
				if tgt.hp > 0.0:
					var lock_mark := HuaLockMarkFx.new()
					lock_mark.source = caster
					lock_mark.target = tgt
					lock_mark.col = ad["color"]
					fx_root.add_child(lock_mark)
				spawn_impact(tgt.position, false, tgt)
		"hua_snipe":   # 花荣 R·百步穿杨：非敌将处决；敌将吃最大生命百分比爆发 + 5 次逐秒伤害
			if tgt != null and is_instance_valid(tgt):
				var shot_end := tgt.position
				if tgt.is_hero:
					var burst_pct := float(_pick(eff.get("hero_burst_ranks", [0.20, 0.25, 0.30]), rank))
					var dot_pct := float(_pick(eff.get("hero_dot_ranks", [0.03, 0.04, 0.05]), rank))
					tgt.take_damage(tgt.max_hp * burst_pct, caster, false, false, aid)
					if not _gameplay_rng_issue.is_empty(): return
					if tgt.hp > 0.0 and dot_pct > 0.0:
						var dot_dur := float(eff.get("dot_dur", 5.0))
						var dot_tick := float(eff.get("dot_tick", 1.0))
						_hua_snipe_dots.append({"target": tgt, "caster": caster, "ability_id": aid,
							"t": dot_dur, "span": dot_dur, "tick_t": dot_tick, "tick": dot_tick, "pct": dot_pct,
							"ticks_left": maxi(1, int(round(dot_dur / maxf(dot_tick, 0.05))))})
						var mark := HuaSnipeMarkFx.new()
						mark.target = tgt
						mark.life = dot_dur
						fx_root.add_child(mark)
				else:
					# 处决绕过护阵减伤，并把当前护盾也计入斩杀量，确保任何非敌将作战单位真正一箭毙命。
					tgt.take_damage(tgt.hp + tgt._shield + 1.0, caster, false, true, aid)
					if not _gameplay_rng_issue.is_empty(): return
				var sfx := HuaTargetArrowFx.new()
				sfx.position = caster.position + Vector2(0, -10)
				sfx.end_w = shot_end
				sfx.col = ad["color"]
				sfx.snipe = true
				fx_root.add_child(sfx)
				spawn_impact(shot_end, true)
		"debuff":
			for u in snap:
				if is_instance_valid(u) and u.faction == foe and u.hp > 0.0 and not u.garrisoned and u.story_outcome == "" and not u.is_resource \
						and center.distance_to(u.position) <= r:
					contacts.append({"at":u.position, "unit":u})
					u.apply_slow(eff["slow"], eff["dur"], aid)
					u.apply_temp_atk(eff["atk_mult"], eff["dur"], aid)
		"drag":
			for u in snap:
				if is_instance_valid(u) and u.faction == foe and u.hp > 0.0 and not u.garrisoned and u.story_outcome == "" and not u.is_resource \
						and center.distance_to(u.position) <= r:
					var pull_origin: Vector2 = u.position
					var wdir := _nearest_water_dir(u.position)
					if not u.uninterruptible and wdir != Vector2.ZERO:
						var np: Vector2 = u.position + wdir * 36.0
						if u.map._segment_open(u.position, np, u.movement_profile):
							u.position = u.map.limit_displacement(u.position,np,u.movement_profile,u.radius) if map.clearance else np
					contacts.append({"at":u.position, "unit":u, "origin":pull_origin})
					u.take_damage(float(eff["dmg"]) * sc, caster, false, false, aid)
					if not _gameplay_rng_issue.is_empty(): return
		"line_nuke":   # 林冲 Q·破阵突刺：从施法者朝指向贯穿一条矩形带
			var ldir := center - origin_3d
			if ldir.length() < 1.0:
				ldir = Vector2(-1.0 if caster.face_left else 1.0, 0.0)
			ldir = ldir.normalized()
			var llen := float(eff.get("len", r))
			var lhw := float(eff.get("width", 48.0)) * 0.5
			var line_dmg := float(_pick(eff["dmg_ranks"], rank)) if eff.has("dmg_ranks") \
					else float(eff.get("dmg", 0.0)) * sc
			for u in snap:
				if eff.get("delayed_strike",false):break
				if is_instance_valid(u) and u.faction == foe and u.hp > 0.0 and not u.garrisoned and u.story_outcome == "" and not u.is_resource \
						and (u.entity_id in eff.rune_line if eff.has("rune_line") else _in_capsule(origin_3d, ldir, llen, lhw + u.radius, u.position)):
					if eff.has("rune_starts") and (u.position-origin_3d).dot(ldir)<float(eff.rune_starts):
						_apply_riders(u,eff,rank,caster)
						contacts.append({"at":u.position,"unit":u})
						continue
					# 同一轮多方向突刺的枪根有重叠，命中、削甲与击退只记一次。
					if line_hits!=null:
						if line_hits.has(u.entity_id):continue
						line_hits[u.entity_id]=true
					contacts.append({"at":u.position, "unit":u})
					_apply_riders(u, eff, rank, caster)   # 21 条直线技顺带获得全套骑手（缠绕/缴械/沉默…）
					if bool(eff.get("lin_break", false)) and not u.is_building and not u.is_captive:
						if u.is_hero or u.is_cavalry or u.uninterruptible:
							u.apply_def_down(float(_pick(eff.get("def_down_ranks", [2.0, 4.0, 6.0]), rank)),
								float(eff.get("def_down_dur", 5.0)))
						else:
							var push := float(_pick(eff.get("push_ranks", [60.0, 80.0, 100.0]), rank))
							var desired: Vector2 = u.position + ldir * push
							var landing: Vector2 = desired
							if u.map._segment_open(u.position, landing, u.movement_profile):
								u.position = u.map.limit_displacement(u.position,landing,u.movement_profile,u.radius) if map.clearance else landing
					u.take_damage(line_dmg, caster, false, false, aid)
					if not _gameplay_rng_issue.is_empty(): return
					spawn_impact(u.position, true, u)
			if bool(eff.get("lin_break", false)):
				center = origin_3d + ldir * llen   # 专属枪影始终刺满固定260射程，不随近点点击或英雄倍率伸长。
		"blink_shot":   # 花荣 Q·凌空闪：闪现落地，获得 5 秒闪避 + 移速（旧沿路 AoE 已取消）
			var route := AimGeometry.blink_shot(caster.map, caster.position, center, eff, r, caster.face_left, caster.movement_profile)
			var bdir: Vector2 = route.dir
			var blen: float = route.length
			var bhw := float(eff.get("width", 42.0)) * 0.5
			var blink_dmg := float(eff.get("dmg", 0.0))
			if blink_dmg > 0.0:   # 兼容旧数据/模组；新版花荣 Q 没有伤害字段，不再扫一路 AoE
				for u in snap:
					if is_instance_valid(u) and u.faction == foe and u.hp > 0.0 and not u.garrisoned and u.story_outcome == "" and not u.is_resource \
							and _in_capsule(caster.position, bdir, blen, bhw + u.radius, u.position):
						contacts.append({"at":u.position, "unit":u})
						u.take_damage(blink_dmg * sc, caster, false, false, aid)
						if not _gameplay_rng_issue.is_empty(): return
						spawn_impact(u.position, true, u)
			var bstart := caster.position
			# A custom damaging dash can destroy a blocker. Keep the old order
			# of operations and resolve that landing on the newly opened ground.
			caster.position = AimGeometry.open_center(caster.map, bstart + bdir * blen, caster.movement_profile) if blink_dmg > 0.0 else route.landing
			var buff_dur := float(eff.get("buff_dur", 5.0))
			caster.apply_temp_evasion(float(_pick(eff.get("evasion_ranks", [0.30, 0.60, 0.90]), rank)), buff_dur)
			caster.apply_move_boost(float(_pick(eff.get("move_ranks", [1.30, 1.40, 1.50]), rank)), buff_dur)
			var bfx := BlinkShotFx.new()           # 穿云箭流光 + 起落双闪
			bfx.feather_step = aid == "hua_blink"
			bfx.start_w = bstart
			bfx.end_w = caster.position
			bfx.col = ad["color"]
			fx_root.add_child(bfx)
			shake(2.5, caster.position)
			center = caster.position   # 后续华丽演出落在新位置
		"charge":   # 李逵 W·莽撞冲锋：蓄力后朝指向猛冲（结算在 unit._do_charge_step）
			var cdir := center - caster.position
			caster._begin_charge(cdir, float(eff["dmg"]) * sc, float(eff.get("windup", 1.0)),
				float(eff.get("dist", 200.0)), float(eff.get("width", 54.0)),
				float(eff.get("slow", 0.0)), float(eff.get("slow_dur", 1.0)), bool(eff.get("phys_immune", false)), aid, float(eff.get("stun", 0.0)))
			# kind 级冲刺尾迹（16 个 charge 英雄统一获得残影冲线；旧 2 个 aid 是 smite 走别处，不双份）
			var chfx := ChargeFx.new()
			chfx.position = caster.position
			chfx.rad = maxf(60.0, r)
			chfx.col = ad.get("color", Color("c0a0ff"))
			chfx.dir = -1.0 if cdir.x < 0.0 else 1.0
			fx_root.add_child(chfx)
		"sector_nuke":   # 花荣 W·箭雨扇击：朝指向的前方扇形区域
			var arc := AimGeometry.sector(caster.position, center, eff, r, caster.face_left)
			var sdir: Vector2 = arc.dir
			var srange: float = arc.reach
			var shalf: float = arc.half_angle
			for u in snap:
				if not (is_instance_valid(u) and u.faction == foe and u.hp > 0.0 and not u.garrisoned and u.story_outcome == "" and not u.is_resource):
					continue
				var rel: Vector2 = u.position - caster.position
				var dd := rel.length()
				if dd > srange + float(u.radius):
					continue
				if dd > 1.0 and absf(rel.angle_to(sdir)) > shalf:
					continue
				if eff.has("rune_paths"):
					var touches:=false
					for trace in eff.rune_paths:
						if Geometry2D.get_closest_point_to_segment(u.position,trace[0],trace[1]).distance_to(u.position)<=trace[2]+u.radius:
							touches=true
							break
					if not touches:continue
				if dd>1. and absf(rel.angle_to(sdir))<float(eff.get("rune_gap",.0)):continue
				if eff.has("rune_slug") and eff.rune_slug!=u.entity_id:
					u.apply_slow(float(eff.get("slow",.65)),float(eff.get("slow_dur",1.)),aid)
					continue
				contacts.append({"at":u.position, "unit":u})
				if not u.uninterruptible and not u.is_building and eff.has("push_range") and dd<=float(eff.push_range):
					var shove:Vector2=rel.normalized() if dd>1. else sdir
					u.position=u.map.limit_displacement(u.position,u.position+shove*float(eff.get("push",0.)),u.movement_profile,u.radius)
				if eff.get("slow", 0.0) > 0.0:
					u.apply_slow(eff["slow"], eff["slow_dur"], aid)
				u.take_damage(float(eff["dmg"]) * sc, caster, false, false, aid)
				if not _gameplay_rng_issue.is_empty(): return
				spawn_impact(u.position, true, u)
			center = caster.position + sdir * clampf(caster.position.distance_to(center), 50.0, srange * 0.95)   # 演出贯穿到扇区前沿(与真实伤害范围一致)
		"orbit_axes":   # 李逵 Q·双斧回旋：绕身持续扫伤的区域，跟随施法者
			var orbit_dur := float(eff.get("dur", 3.0))
			_orbit_zones.append({"caster": caster, "foe": foe, "ability_id": aid, "r": r, "t": orbit_dur, "span": orbit_dur,
				"tick": float(eff.get("tick", 0.5)), "tick_t": float(eff.get("tick", 0.5)),
				"dmg": float(eff["dmg"]) * sc, "slow": float(eff.get("slow", 0.0)), "slow_dur": float(eff.get("slow_dur", 1.0))})
			# 逢三开山追掷斧刃，只有手动起招立起护身减伤。
			if float(eff.get("self_reduction", 0.0)) > 0.0 and not (repeat and caster.encounter!=null):
				caster.apply_counted_damage_reduction(float(eff["self_reduction"]),
					float(eff.get("self_reduction_dur", orbit_dur)), -int(caster.get_instance_id()))
			var oax := OrbitAxesFx.new()
			oax.target = caster
			oax.rad = r
			oax.col = ad["color"]
			oax.life = orbit_dur
			if eff.has("orbit_art"):
				var oa := String(eff["orbit_art"])
				oax.tex = Art.item_texture(oa)   # 手绘环绕物（李逵板斧等旧图）
				if oax.tex == null:
					oax.tex = Art.ability_projectile_texture(oa)   # 批量技能视觉图集
			fx_root.add_child(oax)
			if caster.encounter!=null:_orbit_zones.back().art=oax
		"chrono":   # 吴用 R·锁链连环。域内 10 Hz 续控，事件与阵法共用实际半径，保留原演出。
			var cr := r
			if eff.has("radius_ranks"):
				cr = float(_pick(eff["radius_ranks"], rank))
			event_radius = cr
			_chrono_zones.append({"pos": center, "r": cr, "foe": foe, "t": float(eff.get("dur", 10.0)),
				"tick": 0.1, "tick_t": 0.0})
			var cz := ChronoFx.new()
			cz.position = center
			cz.rad = cr
			cz.col = ad["color"]
			cz.life = float(eff.get("dur", 10.0))
			cz.lite = _lite_fx
			fx_root.add_child(cz)
			if caster.encounter!=null:
				_chrono_zones.back().art=cz
				_chrono_zones.back().caster=caster
			shake(4.0, center)
		"lin_guard":   # 林冲 W·回马枪：2 秒架枪减伤；首次近身有效受击由 SagaUnit.take_damage 回调反刺。
			var guard_dur := float(eff.get("dur", 2.0))
			var guard_reduce := float(_pick(eff.get("reduction_ranks", [0.35, 0.45, 0.55]), rank))
			caster.start_lin_guard(rank, guard_dur, guard_reduce)
			var lg := LinGuardFx.new()
			lg.target = caster
			lg.life = guard_dur
			lg.col = ad["color"]
			fx_root.add_child(lg)
		"lin_duel":   # 林冲 R·点将：仅敌将；突进、嘲讽单挑并登记限时死亡结算。
			if tgt != null and is_instance_valid(tgt) and tgt.is_hero and tgt.faction == foe:
				var duel_dur := float(_pick(eff.get("dur_ranks", [5.0, 6.0, 7.0]), rank))
				var duel_reduce := float(_pick(eff.get("reduction_ranks", [0.30, 0.40, 0.50]), rank))
				var duel_speed := float(_pick(eff.get("atkspeed_ranks", [1.40, 1.60, 1.80]), rank))
				var from := caster.position
				var approach := caster.position - tgt.position
				if approach.length() < 1.0:
					approach = Vector2(-1.0 if tgt.face_left else 1.0, 0.0)
				var gap := float(eff.get("dash_gap", 34.0)) + caster.radius + tgt.radius
				var desired := tgt.position + approach.normalized() * gap
				var landing := _nearest_duel_landing(tgt.position, desired, gap, caster.movement_profile, caster.map)
				if caster.map.is_open_world(landing, caster.movement_profile):
					caster.position = landing
				caster.apply_damage_reduction(duel_reduce, duel_dur, -600000 - int(caster.get_instance_id()))
				caster.apply_atkspeed(duel_speed, duel_dur, aid)
				tgt.apply_taunt(caster, duel_dur)
				caster.attack_after_cast(tgt, true)
				_lin_duels.append({"caster": caster, "target": tgt, "t": duel_dur, "span": duel_dur,
					"heal_pct": float(_pick(eff.get("heal_pct_ranks", [0.30, 0.40, 0.50]), rank))})
				play_effect.emit("rush",from,{"caster":caster,"target":tgt.position,"end":caster.position})
				var dash_fx := BlinkShotFx.new()
				dash_fx.start_w = from
				dash_fx.end_w = caster.position
				dash_fx.col = ad["color"]
				fx_root.add_child(dash_fx)
				var duel_fx := LinDuelFx.new()
				duel_fx.source = caster
				duel_fx.target = tgt
				duel_fx.life = duel_dur
				duel_fx.col = ad["color"]
				fx_root.add_child(duel_fx)
				shake(4.0, tgt.position)
		"self_buff":   # 李逵 R·嗜血暴走：自身平攻 +N、吸血拉满
			caster.apply_temp_atk_add(float(eff.get("atk_add", 0.0)) * sc, float(eff.get("dur", 5.0)), aid)
			caster.apply_lifesteal(float(eff.get("lifesteal", 1.0)), float(eff.get("dur", 5.0)), aid)
		"summon":   # 召唤物：武松·驱使猛虎及其他英雄召唤技
			_do_summon(caster, eff, rank, contacts)
			if not _gameplay_rng_issue.is_empty(): return
		"meteor":
			_do_meteor(caster, eff, rank, center, foe)
		"black_rain":   # 黑雨类 DOT：可指定落点或跟随施法者；每秒伤害/时长随等级
			var br_dur := float(_pick(eff["dur_ranks"], rank)) if eff.has("dur_ranks") else float(eff.get("dur", 6.0))
			var br_dps := float(_pick(eff["dps_ranks"], rank)) if eff.has("dps_ranks") else (float(eff["dmg"]) * sc / maxf(br_dur, 0.1))
			var br_follow: SagaUnit = caster if bool(eff.get("follow", false)) else null
			var br_center: Vector2 = caster.position if br_follow != null else center
			var br_attack_slow := float(_pick(eff["attack_slow_ranks"], rank)) if eff.has("attack_slow_ranks") else 1.0
			var br_attack_miss := float(_pick(eff["attack_miss_ranks"], rank)) if eff.has("attack_miss_ranks") else 0.0
			_spawn_black_rain(br_center, r, br_dps * br_dur, br_dur, caster, foe, br_follow,
				br_attack_slow, br_attack_miss, aid)
		"ice_wall":   # 公孙胜 W·冰墙：少量伤害 + 阻隔敌军移动
			if eff.has("split_ice"):
				var shared_hits:={}
				for leg in eff.split_ice:
					_do_ice_wall(caster, eff, sc, rank, center, foe, ad["color"],leg,shared_hits)
			else:_do_ice_wall(caster, eff, sc, rank, center, foe, ad["color"])
			if not _gameplay_rng_issue.is_empty(): return
		"beast_stampede":   # 公孙胜 E·百兽奔袭：直线击退判定，单张猛兽贴图错列复用成兽群
			_do_beast_stampede(caster, eff, sc, rank, center, foe)
		"drunk_buff":   # 武松 W·三碗不过岗：移动/攻速随机波动
			caster.start_drunk(float(_pick(eff.get("lo", [0.9]), rank)), float(_pick(eff.get("hi", [1.3]), rank)), float(eff.get("dur", 30.0)))
			if not _gameplay_rng_issue.is_empty(): return
		"drunk_god":   # 武松 R·醉神大闹快活林主动：物免 + 每击加攻 + 结束转血；分裂为已学即常驻
			var god_dur := float(_pick(eff["dur_ranks"], rank)) if eff.has("dur_ranks") else float(eff.get("dur", 20.0))
			caster.start_drunk_god(float(_pick(eff.get("bonus", [10.0]), rank)), god_dur,
				int(eff.get("max_stacks", 5)))
		"blink":   # 闪现：朝落点闪现(限 dist)，落点可带小范围伤
			center = _do_blink(caster, eff, sc, center, r, foe, snap, ad, contacts)
			if not _gameplay_rng_issue.is_empty(): return
		"channel":   # 引导：定身逐 tick 轰击落点区域（凌振轰天连炮）；被眩晕/沉默即止
			_begin_channel(caster, center, eff, sc, rank, ad)
		"invis":   # 主动隐身：自身隐入（不可被索敌/指向），攻击/施法破隐，破隐首击带加成
			caster.apply_invis(float(eff.get("dur", 8.0)), float(eff.get("strike_bonus", 0.0)) * sc)
		"transform":   # 变身：临时换形态（燕顺狼形/朱仝龙形）——换攻/攻速/移速/体型/染色，到期还原
			caster.apply_form(eff.get("form", {}), float(eff.get("dur", 15.0)))
		"pull":   # 钩拉：沿一线把敌人拖向施法者
			_do_pull(caster, eff, sc, center, r, foe, snap, contacts)
			if not _gameplay_rng_issue.is_empty(): return
		"knockback":   # 击退：推离落点 + 伤害
			_do_knockback(caster, eff, sc, center, r, foe, snap, contacts)
			if not _gameplay_rng_issue.is_empty(): return
		"global_nuke":   # 全图轰击(或仅敌方英雄)
			_do_global_nuke(caster, eff, sc, foe, snap, contacts)
			if not _gameplay_rng_issue.is_empty(): return
		"chain_nuke":   # 弹射闪电：逐跳衰减
			_do_chain_nuke(caster, eff, sc, center, foe, snap, ad, contacts)
			if not _gameplay_rng_issue.is_empty(): return
		"shield":   # 护盾：自身/范围友军吸收盾
			_do_shield(caster, eff, sc, r, ally, snap, contacts)
		"atkspeed":   # 攻速狂暴：自身/范围友军提速
			_do_atkspeed(caster, eff, r, ally, snap, aid, contacts)
		"bolt":   # 单体弹：默认追踪弹（飞向目标单位）；homing:false 变体为非追踪直线弹（可走位躲开）
			if bool(eff.get("homing", true)):
				var bolt_t: SagaUnit = tgt
				if bolt_t == null or not is_instance_valid(bolt_t) or bolt_t.hp <= 0.0:
					bolt_t = _nearest_foe_unit(center, caster.faction)
				if bolt_t != null:
					_spawn_bolt(caster, bolt_t, ad, eff, sc, rank)
			else:
				_spawn_bolt_line(caster, center, ad, eff, sc, rank)   # 直线弹按施法瞬间落点方向飞出
		"hook":   # 钩镰（方向技）：钩头贯线飞出，钩中第一个敌人拖回身前，链条全程可见
			_spawn_hook(caster, center, ad, eff, sc, rank)
		"swap":   # 换位（单体指向·敌我皆可点）：与目标瞬间互换位置
			var swap_t: SagaUnit = tgt
			if swap_t == null or not is_instance_valid(swap_t) or swap_t.hp <= 0.0:
				swap_t = _nearest_foe_unit(center, caster.faction)
			if swap_t != null and not swap_t.is_building:
				_do_swap(caster, swap_t, ad, eff, sc, rank, contacts)
				if not _gameplay_rng_issue.is_empty(): return
		"ward":   # 立桩：在落点插一根「桩」，原地持续脉冲（治疗友军 / 连珠射敌 / 毒射减速）
			_do_ward(caster, eff, rank, center, ally, foe, ad, slot, banner_offset)
		"fissure":   # 裂地：一线贯穿伤+晕，并沿线裂出一道阻路实墙（鲁智深 Q）
			_do_fissure(caster, eff, sc, center, foe, snap, ad)
			if not _gameplay_rng_issue.is_empty(): return
		"echo":   # 回音重踏：敌越密，每个目标受创越重（鲁智深 R）
			_do_echo(caster, eff, sc, center, r, foe, snap)
			if not _gameplay_rng_issue.is_empty(): return
		"heal_wave":   # 影波：一道波纹在敌我间往复弹跳——灼伤敌、抚愈友（安道全 E）
			_do_heal_wave(caster, eff, sc, center, ally, foe, snap, ad, contacts)
			if not _gameplay_rng_issue.is_empty(): return
		"fire_line":   # 一线长焰：沿指向铺一条直线地火（解珍 R）
			_do_fire_line(caster, eff, rank, center, foe)
		"fire_trail":   # 火径：随身移动，沿途不断在脚下落地火（魏定国 E）
			var ft_dur := float(_pick(eff["dur_ranks"], rank)) if eff.has("dur_ranks") else float(eff.get("dur", 6.0))
			var ft_dps := float(_pick(eff["dps_ranks"], rank)) if eff.has("dps_ranks") else float(eff.get("dps", 16.0))
			_fire_trails.append({"caster": caster, "ability_id": aid, "t": ft_dur, "span": ft_dur, "drop_t": 0.0, "drop": float(eff.get("drop", 0.3)),
				"dps": ft_dps, "dot_dur": float(eff.get("patch_dur", 2.0)), "r": float(eff.get("patch_r", 46.0)), "foe": foe})
			var ff := FireflyFx.new()   # 随身飞舞的橙红萤火，存续整段火径
			ff.follow = caster
			ff.life = ft_dur
			ff.col = ad["color"]
			fx_root.add_child(ff)
	if String(eff.get("kind", "")) == "fire_dot":
		var fd_dur := float(_pick(eff["dur_ranks"], rank)) if eff.has("dur_ranks") else float(eff.get("dur", 5.0))
		var fd_total := (float(eff["dps"]) * fd_dur) if eff.has("dps") else (float(eff["dmg"]) * sc)
		_spawn_ground_fire(center, r, fd_total, fd_dur, caster, foe, aid)
	if eff.has("dot_total") and cast_kind!="bolt":   # 普通技附带地面持续伤害（如箭雨钉地续伤），不挂火焰演出，沿用本招演出
		_add_ground_dot(center, r, float(eff["dot_total"]) * sc, float(eff.get("dot_dur", 3.0)), caster, foe,
			null, 1.0, 0.0, aid)
	# 官军破隐的出招按现形后的可见性通知。破隐本身仍在原结算点执行。
	var reveals_enemy := caster.faction == SagaUnit.FACTION_GUAN and cast_kind != "invis" and caster._invis_t > 0.0
	var release_data := {"caster":caster,"target":center,"id":aid,"kind":cast_kind,
		"radius":event_radius,"color":ad.get("color",Color.WHITE),"effect":eff,"origin":origin_3d,"target_unit":tgt,"rank":rank,"serial":caster._cast_serial,
		"contacts":contacts}
	if repeat:release_data["repeat"]=true
	if not reveals_enemy:
		play_effect.emit("ability", caster.position, release_data)
	# 批量技能视觉优先替换默认大光环；没有 visual 的旧技能仍走 smite 分流/通用冲击波。
	var _ability_visual_replaces := _spawn_ability_visual_fx(caster, center, r, ad, eff, cast_kind)
	var _smite_special := false
	if not _ability_visual_replaces:
		_smite_special = String(eff.get("kind", "")) == "smite" and _spawn_smite_variant_fx(center, r, eff, ad)
	if not _ability_visual_replaces and not _smite_special and cast_kind not in ["sector_nuke", "hua_pin_target", "hua_snipe", "lin_guard", "lin_duel"]:   # 单体/架枪专属演出不画 AoE 大光环
		_spawn_ability_fx(center, r, ad["color"])
	_spawn_hero_skill_fx(aid, caster, center, ad)   # 英雄专属华丽演出（花荣箭雨/神箭…）
	if first_visual >= 0:
		art_event.emit("ownership", origin_3d, {"id":aid, "caster":caster, "first":first_visual, "kind":cast_kind})
	if cast_kind != "invis" and caster._invis_t > 0.0 and not eff.get("rune_hide",false):
		caster._break_invis()   # 施法（隐身技本身除外）即现形
	if reveals_enemy:
		release_data["revealed"] = true
		play_effect.emit("ability", caster.position, release_data)
	# 符文追击复用原招命中、弹道和演出，只有主招消耗次数并开始冷却。
	if repeat:return
	caster.slot_start_cd(slot)
	_start_song_shared_cooldown(caster, aid)
	if caster.slot_max_charges(slot) > 0:
		var remaining := caster.slot_charges(slot)
		var maximum := caster.slot_max_charges(slot)
		var cast_label := String(ad["name"])
		if aid == "song_banner":
			# cast_seq 已在扣能量后 +1；刚刚落下的第奇数面为忠、偶数面为义。
			cast_label = Localize.format_text("忠义双旗·%s旗", (Localize.text("忠") if caster.slot_cast_sequence(slot) % 2 == 1 else Localize.text("义")))
		hud.show_message(Localize.format_text("【%s】· 剩余能量 %d/%d", [cast_label, remaining, maximum]), 2.0, true)
	else:
		hud.show_message(Localize.format_text("【%s】", ad["name"]), 1.8, true)
	# 技能音已在函数开头按 id/种类播放，这里不再重复


## 宋江 Q/R 主动共享「Q 的冷却时长」作为关联锁：Q 不会把 R 反复压回完整大招 CD，
## R 自己施放后的剩余冷却也不会被 Q 缩短。这里只写计时，不改等级，因此 R 被动始终生效。
func _start_song_shared_cooldown(caster: SagaUnit, cast_aid: String) -> void:
	if caster == null or not is_instance_valid(caster) or caster.key != "song_jiang" \
			or cast_aid not in ["song_rally", "song_lead"]:
		return
	var q_slot := -1
	var linked_slot := -1
	var linked_aid := "song_lead" if cast_aid == "song_rally" else "song_rally"
	for i in caster.slot_count():
		var slot_aid := String(caster.ability_slots[i]["id"])
		if slot_aid == "song_rally":
			q_slot = i
		if slot_aid == linked_aid and int(caster.ability_slots[i]["rank"]) > 0:
			linked_slot = i
	if q_slot < 0 or linked_slot < 0 or caster.training_ready(linked_slot):
		return
	var linked_lock := caster.slot_cd(q_slot)
	caster.ability_slots[linked_slot]["cd_t"] = maxf(
		float(caster.ability_slots[linked_slot].get("cd_t", 0.0)), linked_lock)
	caster.queue_redraw()


## 点 p 是否落在「从 origin 沿 dir 长 len、半宽 hw」的胶囊带内（线形/冲锋判定共用）。
func _in_capsule(origin: Vector2, dir: Vector2, length: float, hw: float, p: Vector2) -> bool:
	var rel := p - origin
	var along := rel.dot(dir)
	if along < -hw or along > length + hw:
		return false
	var perp := absf(rel.dot(Vector2(-dir.y, dir.x)))
	return perp <= hw


## 点将突进优先落在目标身边的开放格。单纯 nearest_open(desired) 会受扫描顺序影响，
## 在建筑群里偶尔把林冲送到目标另一侧一百多像素外，视觉上像没有突进到位。
func _nearest_duel_landing(target_pos: Vector2, desired: Vector2, gap: float, profile: String = "land", route: GameMap = null) -> Vector2:
	if route == null: route = map
	if route.is_open_world(desired, profile):
		return desired
	var tc := route.world_to_cell(target_pos)
	var best := Vector2.INF
	var best_score := INF
	for dy in range(-3, 4):
		for dx in range(-3, 4):
			var cell := tc + Vector2i(dx, dy)
			if not route.is_open_cell(cell, profile):
				continue
			var wp := route.cell_to_world(cell)
			var td := wp.distance_to(target_pos)
			if td < gap * 0.65 or td > gap + float(GameMap.CELL) * 0.9:
				continue
			var score := absf(td - gap) * 3.0 + wp.distance_to(desired)
			if score < best_score:
				best_score = score
				best = wp
	if best != Vector2.INF:
		return best
	return route.cell_to_world(route.nearest_open(route.world_to_cell(desired), profile))


## 时空封印 + 双斧回旋：每帧推进计时，按各自节拍结算范围目标。
func _zone_pass(delta: float) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	# 时空封印：10Hz 续 0.22s 晕，持续定身语义不变；施法者/友军不受影响。
	if not _chrono_zones.is_empty():
		for z in _chrono_zones:
			if float(z.t)<=0.:continue
			z["t"] = float(z["t"]) - delta
			z["tick_t"] = float(z["tick_t"]) - delta
			if float(z["tick_t"]) <= 0.0:
				z["tick_t"] = float(z["tick_t"]) + float(z["tick"])
				var zp: Vector2 = z["pos"]
				var zr: float = z["r"]
				var zfoe: int = int(z["foe"])
				for u in units_near(zp, zr):
					if is_instance_valid(u) and u.faction == zfoe and u.hp > 0.0 and not u.is_building \
							and not u.is_resource and not u.garrisoned and u.story_outcome == "" and zp.distance_to(u.position) <= zr:
						if z.has("cross_width"):
							var d:Vector2=(u.position-zp).abs()
							if minf(d.x,d.y)>z.cross_width:continue
						if z.has("frost_hits"):
							if u.uninterruptible or u.has_meta("trial_giant"):
								u.apply_slow(.73,.22,"sun_erniang_r")
								continue
							z.frost_hits[u.entity_id]=true
						u.apply_stun(0.22)
		_chrono_zones = _chrono_zones.filter(func(z): return float(z["t"]) > 0.0)
	# 双斧回旋：跟随施法者，按节拍对周围敌军扫伤减速。
	if not _orbit_zones.is_empty():
		for z in _orbit_zones:
			z["t"] = float(z["t"]) - delta
			z["tick_t"] = float(z["tick_t"]) - delta
			var src = z["caster"]   # 同 _ground_dot_pass：不加类型注解，避免对已释放施法者赋值时直接报错
			if not is_instance_valid(src) or src.hp <= 0.0:
				z["t"] = 0.0
				continue
			if float(z["tick_t"]) <= 1e-4:
				z["tick_t"] = float(z["tick_t"]) + float(z["tick"])
				var zr2: float = z["r"]
				var zfoe2: int = int(z["foe"])
				var orbit_at:Vector2=src.position+z.get("shift",Vector2.ZERO)
				for u in units_near(orbit_at, zr2):
					if is_instance_valid(u) and u.faction == zfoe2 and u.hp > 0.0 and not u.is_resource \
							and not u.garrisoned and u.story_outcome == "" and orbit_at.distance_to(u.position) <= zr2:
						if z.has("blades"):
							var band:=int(src.position.distance_to(u.position)>float(z.blades.inner))
							if z.blades.mute[band]:continue
						if z.has("broadside") and absf(z.broadside.dot(orbit_at.direction_to(u.position)))>.903:continue
						if float(z["slow"]) > 0.0:
							u.apply_slow(float(z["slow"]), float(z["slow_dur"]), String(z.get("ability_id", "")))
						if z.get("focused",false) and orbit_at.distance_to(u.position)>zr2*.55:continue
						u.take_damage(float(z["dmg"]), src, false, false, String(z.get("ability_id", "")),false,false,z.get("lingering",false))
						if not _gameplay_rng_issue.is_empty(): return
						spawn_impact(u.position, false, u)
		_orbit_zones = _orbit_zones.filter(func(z): return float(z["t"]) > 0.0)
	# 天降陨石：滚动推进，碾过敌人吃一次冲击伤害，过处地面铺灼烧 DOT
	if not _meteor_zones.is_empty():
		for z in _meteor_zones:
			var step: float = minf(float(z["speed"]) * delta, float(z["remain"]))
			z["remain"] = float(z["remain"]) - step
			z["pos"] = Vector2(z["pos"]) + Vector2(z["dir"]) * step
			var mp: Vector2 = z["pos"]
			var mhw: float = float(z["hw"])
			var mfoe: int = int(z["foe"])
			var src = z["caster"]
			var hit: Dictionary = z["hit"]
			for u in units_near(mp, mhw + 40.0):
				if is_instance_valid(u) and u.faction == mfoe and u.hp > 0.0 and not u.is_resource and not u.garrisoned and u.story_outcome == "" \
						and not hit.has(u.get_instance_id()) and mp.distance_to(u.position) <= mhw + u.radius:
					hit[u.get_instance_id()] = true
					u.take_damage(float(z["impact"]), src if is_instance_valid(src) else null, false, false,
						String(z.get("ability_id", "")))
					if not _gameplay_rng_issue.is_empty(): return
					spawn_impact(u.position, true, u)
			# 过处地面铺火（每滚约 60px 落一处持续灼烧），用现成地火 DOT 系统
			z["trail"] = float(z["trail"]) + step
			if float(z["trail"]) >= 60.0:
				z["trail"] = 0.0
				var dd: float = float(z["dot_dur"])
				_spawn_ground_fire(mp, mhw, float(z["dps"]) * dd, dd,
					src if is_instance_valid(src) else null, mfoe, String(z.get("ability_id", "")))
		_meteor_zones = _meteor_zones.filter(func(z): return float(z["remain"]) > 0.0)
	# 公孙胜 E：兽群头部按真实速度扫过路径；伤害与推退只在兽群抵达目标时结算。
	if not _gong_lines.is_empty():
		for z in _gong_lines:
			var remain: float = float(z["length"]) - float(z["traveled"])
			var step_g: float = minf(float(z["speed"]) * delta, remain)
			if step_g <= 0.0:
				continue
			var dir_g: Vector2 = z["dir"]
			var sweep_start: Vector2 = Vector2(z["origin"]) + dir_g * float(z["traveled"])
			z["traveled"] = float(z["traveled"]) + step_g
			var sweep_mid := sweep_start + dir_g * step_g * 0.5
			var hw_g: float = float(z["half_width"])
			var foe_g: int = int(z["foe"])
			var hit_g: Dictionary = z["hit"]
			var src = z["caster"]
			for u in units_near(sweep_mid, step_g * 0.5 + hw_g + 40.0):
				if not (is_instance_valid(u) and u.faction == foe_g and u.hp > 0.0):
					continue
				if u.is_building or u.is_resource or u.garrisoned or u.story_outcome != "" or u.is_captive \
						or hit_g.has(u.get_instance_id()):
					continue
				if not _in_capsule(sweep_start, dir_g, step_g, hw_g + u.radius, u.position):
					continue
				hit_g[u.get_instance_id()] = true
				var contact:Vector2=u.position
				var desired: Vector2 = contact + dir_g * float(z["push"])
				if not u.uninterruptible:
					u.position = u.map.limit_displacement(contact, desired, u.movement_profile,u.radius)
					stampede_contact.emit(u,contact,u.position,dir_g,float(z["speed"]))
				_stampede_victim=u
				_stampede_origin=contact
				u.apply_slow(float(z["slow"]), float(z["slow_dur"]), String(z.get("ability_id", "")))
				u.take_damage(float(z["dmg"]), src if is_instance_valid(src) else null, false, false,
					String(z.get("ability_id", "")))
				_stampede_victim=null
				if not _gameplay_rng_issue.is_empty(): return
				spawn_impact(contact, true, u)
		_gong_lines = _gong_lines.filter(func(z): return float(z["traveled"]) < float(z["length"]))


## 宋江 W·天降陨石：宋江脸前召落陨石朝指向滚出，建立滚动伤害区（碾过冲击 + 过处地火 DOT）。
func _do_meteor(caster: SagaUnit, eff: Dictionary, rank: int, center: Vector2, foe: int) -> void:
	var dir := center - caster.position
	if dir.length() < 1.0:
		dir = Vector2(-1.0 if caster.face_left else 1.0, 0.0)
	dir = dir.normalized()
	var hw := float(eff.get("width", 96.0)) * 0.5
	var llen := float(eff.get("len", 600.0))
	var rspeed := float(eff.get("roll_speed", 320.0))
	var start := caster.position + dir * (caster.radius + 40.0)   # 「脸前」一点落下
	_meteor_zones.append({"pos": start, "dir": dir, "remain": llen, "speed": rspeed, "hw": hw,
		"foe": foe, "caster": caster, "ability_id": String(eff.get("_ability_id", "")),
		"impact": float(_pick(eff["impact_ranks"], rank)),
		"dps": float(_pick(eff["dps_ranks"], rank)), "dot_dur": float(eff.get("dot_dur", 10.0)),
		"hit": {}, "trail": 999.0})   # trail 初值大 → 起手立刻先铺一处火
	var mfx := MeteorFx.new()
	mfx.start_w = start
	mfx.end_w = start + dir * llen
	mfx.rad = hw
	mfx.life = llen / maxf(rspeed, 1.0)
	mfx.col = Color("ff7a2a")
	fx_root.add_child(mfx)
	shake(5.0, start)


## ===== 新技能原语结算（闪现/钩拉/击退/全图/弹射/护盾/攻速）=====
## 闪现：朝落点闪现(限 dist)，落点可带小范围伤；返回闪现后中心(供演出落点)。
func _do_blink(caster: SagaUnit, eff: Dictionary, sc: float, center: Vector2, r: float, foe: int, snap: Array, ad: Dictionary, contacts: Array = []) -> Vector2:
	if not _gameplay_rng_issue.is_empty(): return center
	var from := caster.position
	caster.position = AimGeometry.blink(caster.map, from, center, eff, caster.movement_profile)
	# 双端闪（19 个 blink 英雄零演出→有）：起点残影消散 + 落点闪现绽放 + 中间流光带（复用 BlinkShotFx）
	if from.distance_to(caster.position) > 4.0:
		var bfx := BlinkShotFx.new()
		bfx.start_w = from
		bfx.end_w = caster.position
		bfx.position = caster.position
		bfx.col = ad.get("color", Color(0.62, 0.85, 1.0))
		fx_root.add_child(bfx)
	var dmg := float(eff.get("dmg", 0.0)) * sc
	var trail:bool=bool(eff.get("along_path",false)) and not from.is_equal_approx(caster.position)
	if dmg > 0.0:
		for u in snap:
			if is_instance_valid(u) and u.faction == foe and u.hp > 0.0 and not u.garrisoned and u.story_outcome == "" and not u.is_resource and not u.is_building:
				var nearest:=Geometry2D.get_closest_point_to_segment(u.position,from,caster.position) if trail else caster.position
				if nearest.distance_squared_to(u.position)>r*r:continue
				contacts.append({"at":u.position, "unit":u})
				if eff.get("slow", 0.0) > 0.0:
					u.apply_slow(eff["slow"], eff.get("slow_dur", 1.0), String(eff.get("_ability_id", "")))
				u.take_damage(dmg, caster, false, false, String(eff.get("_ability_id", "")))
				if not _gameplay_rng_issue.is_empty(): return caster.position
				spawn_impact(u.position, true, u)
	return caster.position


## 钩拉：沿 caster→落点一线把敌人拖向施法者 + 伤害(可眩晕)。
func _do_pull(caster: SagaUnit, eff: Dictionary, sc: float, center: Vector2, r: float, foe: int, snap: Array, contacts: Array = []) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	var dir := center - caster.position
	if dir.length() < 1.0:
		dir = Vector2(-1.0 if caster.face_left else 1.0, 0.0)
	dir = dir.normalized()
	var llen := float(eff.get("len", r))
	var hw := float(eff.get("width", 70.0)) * 0.5
	var pull := float(eff.get("pull_dist", 120.0))
	for u in snap:
		if is_instance_valid(u) and u.faction == foe and u.hp > 0.0 and not u.garrisoned and u.story_outcome == "" and not u.is_resource and not u.is_building and (u.entity_id in eff.rune_line if eff.has("rune_line") else _in_capsule(caster.position, dir, llen, hw + u.radius, u.position)):
			var pull_origin: Vector2 = u.position
			if eff.has("rune_allow") and u.entity_id not in eff.rune_allow:continue
			var toc: Vector2 = eff.get("pull_to",caster.position) - u.position
			var np: Vector2 = u.position + toc.normalized() * minf(pull, maxf(0.0, toc.length() - (caster.radius + u.radius)))
			if not u.uninterruptible and u.map._segment_open(u.position, np, u.movement_profile):
				u.position = u.map.limit_displacement(u.position,np,u.movement_profile,u.radius) if map.clearance else np
			contacts.append({"at":u.position, "unit":u, "origin":pull_origin})
			if eff.get("stun", 0.0) > 0.0:
				u.apply_stun(eff["stun"])
			u.take_damage(float(eff.get("dmg", 0.0)) * sc, caster, false, false,
				String(eff.get("_ability_id", "")))
			if not _gameplay_rng_issue.is_empty(): return
			spawn_impact(u.position, true, u)


## ───────────────── 技能弹道系统（bolt 追踪弹 / hook 钩镰拖回）─────────────────
## 弹道条目由 _bolt_pass 逐帧推进；BoltFx 只负责演出（位置由这里驱动），命中/落空即 free。

## 追踪弹：登记一枚飞向目标单位的弹道，命中时结算 dmg×sc + 全套骑手（目标半路死亡则落空消散）。
func _spawn_bolt(caster: SagaUnit, tgt: SagaUnit, ad: Dictionary, eff: Dictionary, sc: float, rank: int) -> void:
	var fx := BoltFx.new()
	fx.position = caster.position + Vector2(0, -10)
	fx.col = ad.get("color", Color(0.8, 0.85, 1.0))
	fx.art = String(eff.get("bolt_art", ""))   # 弹体皮肤：axe/poison/ice/dark/lasso，缺省=程序化光球
	fx_root.add_child(fx)
	_bolts.append({"mode": "bolt", "pos": caster.position + Vector2(0, -10), "tgt": tgt,
		"speed": float(eff.get("proj_speed", 420.0)), "eff": eff, "sc": sc, "rank": rank,
		"caster": caster, "fx": fx})


## 非追踪直线弹（可躲的技能弹）：从施法者朝落点方向直线飞出（len 上限），命中第一个敌人 → 伤害+骑手后消散；
## 飞满 len 无所获则落空——因方向在施法瞬间锁定、途中不追踪，敌人可走位闪开（张清没羽箭）。
func _spawn_bolt_line(caster: SagaUnit, aim: Vector2, ad: Dictionary, eff: Dictionary, sc: float, rank: int) -> void:
	var dir := aim - caster.position
	if dir.length() < 1.0:
		dir = Vector2(-1.0 if caster.face_left else 1.0, 0.0)
	dir = dir.normalized()
	var fx := BoltFx.new()
	fx.position = caster.position + Vector2(0, -10)
	fx.col = ad.get("color", Color(0.85, 0.85, 1.0))
	fx.art = String(eff.get("bolt_art", ""))
	fx_root.add_child(fx)
	_bolts.append({"mode": "bolt_line", "pos": caster.position + Vector2(0, -10), "dir": dir, "traveled": 0.0,
		"len": float(eff.get("len", 520.0)), "width": float(eff.get("width", 40.0)),
		"speed": float(eff.get("proj_speed", 620.0)), "eff": eff, "sc": sc, "rank": rank,
		"caster": caster, "fx": fx})


## 钩镰（方向技）：钩头沿指向贯线飞出（len 上限），钩中第一个敌人 → 拖回身前结算伤害+骑手。
func _spawn_hook(caster: SagaUnit, at: Vector2, ad: Dictionary, eff: Dictionary, sc: float, rank: int) -> void:
	var dir := at - caster.position
	if dir.length() < 1.0:
		dir = Vector2(-1.0 if caster.face_left else 1.0, 0.0)
	dir = dir.normalized()
	var fx := BoltFx.new()
	fx.position = caster.position
	fx.col = ad.get("color", Color(0.85, 0.7, 0.4))
	fx.chain = true
	fx.chain_from = caster
	fx_root.add_child(fx)
	_bolts.append({"mode": "hook_out", "pos": caster.position, "dir": dir, "traveled": 0.0,
		"len": float(eff.get("len", 300.0)), "width": float(eff.get("width", 26.0)),
		"speed": float(eff.get("proj_speed", 520.0)), "eff": eff, "sc": sc, "rank": rank,
		"caster": caster, "fx": fx})


## 换位（扈三娘·乾坤挪移）：与目标瞬间互换位置——可点敌将拖入阵，也可点袍泽换其脱险。
## 换到敌人才结算伤害+骑手；两端各留一道残光。
func _do_swap(caster: SagaUnit, tgt: SagaUnit, ad: Dictionary, eff: Dictionary, sc: float, rank: int, contacts: Array = []) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	if caster.story_outcome != "" or tgt.story_outcome != "" or caster.is_captive or tgt.is_captive: return
	if not caster.map.is_open_world(tgt.position, caster.movement_profile) or not tgt.map.is_open_world(caster.position, tgt.movement_profile): return
	var pa := caster.position
	var pb := tgt.position
	# 固守中的目标吃伤害和骑手，两人均不挪位。保留命中点供符文结算。
	var anchored:=tgt.uninterruptible or caster.uninterruptible
	if not anchored:
		caster.position=caster.map.clearance.fit(pb,caster.radius) if caster.map.clearance and caster.movement_profile=="land" else pb
		tgt.position=tgt.map.clearance.fit(pa,tgt.radius) if tgt.map.clearance and tgt.movement_profile=="land" else pa
	var contact:={"at":tgt.position, "unit":tgt}
	if anchored:contact.anchored=true
	contacts.append(contact)
	if tgt.faction != caster.faction:
		_apply_riders(tgt, eff, rank, caster)
		if float(eff.get("dmg", 0.0)) > 0.0:
			tgt.take_damage(float(eff["dmg"]) * sc, caster, false, false,
				String(eff.get("_ability_id", "")))
			if not _gameplay_rng_issue.is_empty(): return
	if anchored:
		spawn_impact(pb,true,tgt)
		return
	for pair in [[pa, pb], [pb, pa]]:
		var s := BlinkShotFx.new()
		s.start_w = pair[0]
		s.end_w = pair[1]
		s.position = pair[1]
		s.col = ad.get("color", Color(0.62, 0.85, 1.0))
		fx_root.add_child(s)
	_reveal_fog_at(pb, 90.0, 4.0)


func _advance_line_spell(state:Dictionary,delta:float)->SagaUnit:
	var source=state["caster"]
	var foe:=SagaUnit.FACTION_GUAN
	if is_instance_valid(source) and source.faction==foe:foe=SagaUnit.FACTION_LIANG
	var span:=float(state.width)*.5
	var from:Vector2=state.pos
	var distance:=float(state.speed)*delta
	# Ordinary shots keep their authored endpoint/target order. A designer
	# can move a whole screen in one tick, so cover the whole segment then.
	var sweep:=Campaign.custom_defense and distance>maxf(12.,span)
	if sweep:distance=minf(distance,maxf(.0,float(state.len)-float(state.traveled)))
	var to:Vector2=from+Vector2(state.dir)*distance
	state.pos=to
	state.traveled=float(state.traveled)+distance
	var center:Vector2=from.lerp(to,.5) if sweep else to
	var width:=span+40.+(distance*.5 if sweep else 0.)
	var first:SagaUnit=null
	var nearest:=INF
	for u in units_near(center,width):
		if not is_instance_valid(u) or u.faction!=foe or u.hp<=0. or u.garrisoned or u.story_outcome!="" or u.is_building or u.is_resource:continue
		var reach:float=span+u.radius
		if not sweep:
			if to.distance_to(u.position)<=reach:return u
			continue
		var offset:Vector2=u.position-from
		var along:=offset.dot(state.dir)
		var d2:=maxf(0.,offset.length_squared()-along*along)
		if d2>reach*reach:continue
		var half:=sqrt(reach*reach-d2)
		var entry:=maxf(0.,along-half)
		if along+half>=0. and entry<=distance and entry<nearest:
			first=u
			nearest=entry
	if first!=null:state.pos=from+Vector2(state.dir)*nearest
	return first


func _bolt_pass(delta: float) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	if _bolts.is_empty():
		return
	var keep: Array = []
	for b in _bolts:
		var fx = b["fx"]
		var caster = b["caster"]
		# Legacy designs may include zero or sub-pixel speeds. Keep their
		# travel budget in the snapshot, including an in-progress return.
		if Campaign.custom_defense:
			b["flight_left"]=float(b.get("flight_left",SkillLimits.FLIGHT_SECONDS))-delta
			if b["flight_left"]<=0. or float(b["speed"])<=0.:
				if is_instance_valid(fx):fx.queue_free()
				continue
		if is_instance_valid(caster) and caster.story_outcome != "":
			if is_instance_valid(fx): fx.queue_free()
			continue
		var alive := true
		match String(b["mode"]):
			"bolt":
				var tgt = b["tgt"]
				if tgt == null or not is_instance_valid(tgt) or tgt.hp <= 0.0 or tgt.garrisoned or tgt.story_outcome != "":
					alive = false   # 目标没了：弹道落空消散
				else:
					var to: Vector2 = tgt.position + Vector2(0, -8) - b["pos"]
					var step: float = float(b["speed"]) * delta
					if b.has("knot"):
						var via:Vector2=b.knot-b.pos
						if via.length()>step:
							b.pos+=via.normalized()*step
							if is_instance_valid(fx):fx.position=b.pos
							keep.append(b)
							continue
						b.pos=b.knot
						b.erase("knot")
						step-=via.length()
						to=tgt.position+Vector2(0,-8)-b.pos
					if to.length() <= step + tgt.radius:
						var beff: Dictionary = b["eff"]
						_apply_riders(tgt, beff, int(b["rank"]), caster if is_instance_valid(caster) else null)
						if float(beff.get("dmg", 0.0)) > 0.0:
							tgt.take_damage(float(beff["dmg"]) * float(b["sc"]),
								caster if (caster != null and is_instance_valid(caster)) else null, false, false,
								String(beff.get("_ability_id", "")))
							if not _gameplay_rng_issue.is_empty(): return
						# Unit-bound chills begin on contact. They cannot stay on a missed point
						# or spread to a second unit which happens to cross the same spot.
						if beff.has("dot_total") and tgt.hp>0. and tgt.story_outcome=="":
							_add_ground_dot(tgt.position,0.,float(beff.dot_total)*float(b.sc),float(beff.get("dot_dur",3.)),
								caster if is_instance_valid(caster) else null,tgt.faction,tgt,1.,0.,String(beff.get("_ability_id","")))
							_ground_dots.back()["single_target"]=true
						spawn_impact(tgt.position, true, tgt)
						art_event.emit("contact", tgt.position, {"shot":b, "unit":tgt})
						alive = false
					else:
						b["pos"] = Vector2(b["pos"]) + to.normalized() * step
			"bolt_line":   # 非追踪直线弹：沿锁定方向推进，命中第一个敌人 → 伤害+骑手后消散；飞满 len 落空
				var stone=null
				if b.has("stone_origin") and is_instance_valid(caster) and caster.encounter!=null:
					stone=caster.encounter.glyphs.verses.get(caster.key)
				var hitl:SagaUnit=stone.advance_stone(b,delta) if stone else _advance_line_spell(b,delta)
				if hitl != null:
					if field_talents and b.has("stone_origin") and b.stone_origin.distance_to(hitl.position)>=128.:
						var listener=field_talents.observe(caster)
						if listener and caster.key=="zhang_qing":listener.gift()
					var leff: Dictionary = b["eff"]
					_apply_riders(hitl, leff, int(b["rank"]), caster if is_instance_valid(caster) else null)
					if float(leff.get("dmg", 0.0)) > 0.0:
						hitl.take_damage(float(leff["dmg"]) * float(b["sc"]),
							caster if (caster != null and is_instance_valid(caster)) else null, false, false,
							String(leff.get("_ability_id", "")))
						if not _gameplay_rng_issue.is_empty(): return
					spawn_impact(hitl.position, true, hitl)
					art_event.emit("contact", hitl.position, {"shot":b, "unit":hitl})
					alive = b.get("pierced",false)
				elif float(b["traveled"]) >= float(b["len"]):
					alive = false   # 飞满射程无所获 → 消散（被走位躲开了）
			"hook_out":
				# 钩索由活人收紧。阵亡动画期间和读档后都在碰撞前断开，
				# 避免原局多挂一次眩晕。已离手的普通飞弹仍按原路线推进。
				if not is_instance_valid(caster) or caster.hp <= 0.0:
					if is_instance_valid(fx): fx.queue_free()
					continue
				var watcher=caster.encounter.glyphs.verses.get(caster.key) if caster.encounter!=null else null
				var hit:SagaUnit=watcher.hook_step(b,delta) if watcher and watcher.u==caster and watcher.has_method("hook_step") else _advance_line_spell(b,delta)
				if hit != null:
					if field_talents:field_talents.hook_contact(caster,hit)
					b["mode"] = "hook_drag"
					b["victim"] = hit
					hit.apply_stun(1.2)   # 拖拽途中定住（拖回时间通常 <1s，1.2s 稳妥覆盖）
					spawn_impact(hit.position, true, hit)
				elif float(b["traveled"]) >= float(b["len"]):
					alive = false   # 飞满射程没钩到 → 消散
			"hook_drag":
				var v = b["victim"]
				if v == null or not is_instance_valid(v) or v.hp <= 0.0 or v.story_outcome != "" \
						or caster == null or not is_instance_valid(caster) or caster.hp <= 0.0 or caster.story_outcome != "":
					alive = false
				else:
					var toc2: Vector2 = caster.position - v.position
					var step3: float = float(b["speed"]) * 1.15 * delta
					if v.uninterruptible or toc2.length() <= caster.radius + v.radius + 12.0 or toc2.length() <= step3:
						var heff: Dictionary = b["eff"]
						_apply_riders(v, heff, int(b["rank"]), caster)
						if float(heff.get("dmg", 0.0)) > 0.0:
							v.take_damage(float(heff["dmg"]) * float(b["sc"]), caster, false, false,
								String(heff.get("_ability_id", "")))
							if not _gameplay_rng_issue.is_empty(): return
						# 拖行逐段检查通行域，停在岸边或墙前，不越界寻找落点
						if not v.uninterruptible:v.position = v.map.limit_displacement(v.position, v.position, v.movement_profile,v.radius)
						spawn_impact(v.position, true, v)
						art_event.emit("contact", v.position, {"shot":b, "unit":v})
						alive = false
					else:
						var desired: Vector2 = v.position + toc2.normalized() * step3
						var legal: Vector2 = v.map.limit_displacement(v.position, desired, v.movement_profile,v.radius)
						if legal.distance_to(desired) > 0.1: alive = false
						v.position = legal
						b["pos"] = v.position
		if alive:
			if fx != null and is_instance_valid(fx):
				fx.position = b["pos"]
			keep.append(b)
		else:
			if fx != null and is_instance_valid(fx):
				fx.queue_free()
	_bolts = keep


## ───────────────── 走近使用物品（与技能同一套玩家意图规则）─────────────────
func _queue_walk_item(caster: SagaUnit, slot: int, tgt: SagaUnit, point: Vector2) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	if caster == null or not is_instance_valid(caster) or caster.inventory == null:
		return
	var uid := int(caster.inventory.slot_item(slot).get("uid", 0))
	if uid <= 0:
		return
	caster.order_move(tgt.position if is_instance_valid(tgt) else point)
	caster.manual_order_active = true
	for wc in _walk_item_casts:
		if wc.get("c") == caster:
			wc["uid"] = uid
			wc["tgt"] = tgt
			wc["point"] = point
			wc["serial"] = caster._order_serial
			wc["t"] = 0.0
			wc["age"] = 0.0
			return
	_walk_item_casts.append({"c": caster, "uid": uid, "tgt": tgt, "point": point,
		"serial": caster._order_serial, "t": 0.4, "age": 0.0})
	if hud != null:
		hud.show_message(Localize.text("超出物品使用距离——正在接近…"), 1.4)


func _walk_item_cast_pass(delta: float) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	if _walk_item_casts.is_empty():
		return
	var keep: Array = []
	var cancelled: Array = []
	for wc in _walk_item_casts:
		var caster = wc.get("c")
		var target = wc.get("tgt")
		if caster == null or not is_instance_valid(caster) or caster.hp <= 0.0:
			continue
		if int(wc.get("serial", -1)) >= 0 and caster._order_serial != int(wc["serial"]):
			continue # A replacement player command must never be stopped by stale intent.
		if typeof(target) == TYPE_OBJECT and not is_instance_valid(target):
			_report_cast_cancel(caster, true)
			cancelled.append(wc)
			continue # Freed targets must never reach a typed SagaUnit cast API.
		if caster.inventory == null:
			cancelled.append(wc)
			continue
		if target != null and (not is_instance_valid(target) or target.hp <= 0.0 or target.garrisoned or target.story_outcome != ""):
			_report_cast_cancel(caster, true)
			cancelled.append(wc)
			continue
		var slot: int = caster.inventory.find_uid(int(wc.get("uid", 0)))
		if slot < 0 or not caster.inventory.ready(slot):
			cancelled.append(wc)
			continue
		wc["age"] = float(wc.get("age", 0.0)) + delta
		if float(wc["age"]) > 15.0:
			if caster.faction == SagaUnit.FACTION_LIANG:
				msg(Localize.text("无法接近物品使用位置，命令已取消"), 1.5)
			cancelled.append(wc)
			continue
		var active: Dictionary = caster.inventory.slot_def(slot).get("active", {})
		var range := item_cast_range(active)
		var cast_pos: Vector2 = target.position if target != null else wc.get("point", Vector2.INF)
		if not cast_pos.is_finite():
			cancelled.append(wc)
			continue
		if range == INF or caster.position.distance_to(cast_pos) <= range:
			_begin_item_cast(caster, slot, cast_pos, target, true)
			if not _gameplay_rng_issue.is_empty(): return
			continue
		wc["t"] = float(wc.get("t", 0.0)) - delta
		if float(wc["t"]) <= 0.0:
			wc["t"] = 0.4
			caster.continue_action_move(cast_pos)
			wc["serial"] = caster._order_serial
			caster.manual_order_active = true
		keep.append(wc)
	_walk_item_casts = keep
	_finish_cancelled_approaches(cancelled)


func _finish_cancelled_approaches(cancelled: Array) -> void:
	# Drop SagaBattle's busy latch before SagaUnit hands off the existing Shift queue.
	for intent in cancelled:
		var caster = intent.get("c")
		if is_instance_valid(caster) and caster.hp > 0.0:
			caster.finish_action_move(int(intent.get("serial", -1)))


## ───────────────── 走近施法 ─────────────────
## 单体技能点了超射程的目标 → 自动朝目标走，一进射程就自动施放。
## 玩家中途下达任何新指令（_order_serial 变化）即取消；目标/技能失效也取消。
func _queue_walk_cast(caster: SagaUnit, slot: int, tgt: SagaUnit) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	if not is_instance_valid(caster) or not is_instance_valid(tgt): return
	caster.order_move(tgt.position)
	caster.manual_order_active = true
	for wc in _walk_casts:
		if wc["c"] == caster:
			wc["slot"] = slot
			wc["tgt"] = tgt
			wc["point"] = Vector2.INF
			wc["serial"] = caster._order_serial
			wc["age"] = 0.0
			return
	_walk_casts.append({"c": caster, "slot": slot, "tgt": tgt, "point": Vector2.INF, "serial": caster._order_serial, "t": 0.4, "age": 0.0})
	if hud != null:
		hud.show_message(Localize.text("目标超出施法距离——正在接近…"), 1.4)


func _queue_walk_cast_point(caster: SagaUnit, slot: int, point: Vector2) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	if not is_instance_valid(caster) or not point.is_finite(): return
	caster.order_move(point)
	caster.manual_order_active = true
	for wc in _walk_casts:
		if wc["c"] == caster:
			wc["slot"] = slot
			wc["tgt"] = null
			wc["point"] = point
			wc["serial"] = caster._order_serial
			wc["age"] = 0.0
			return
	_walk_casts.append({"c": caster, "slot": slot, "tgt": null, "point": point, "serial": caster._order_serial, "t": 0.4, "age": 0.0})
	if hud != null:
		hud.show_message(Localize.text("落点超出施法距离——正在接近原落点…"), 1.4)


func _walk_cast_pass(delta: float) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	if _walk_casts.is_empty():
		return
	var keep: Array = []
	var cancelled: Array = []
	for wc in _walk_casts:
		var c = wc["c"]
		var tgt = wc.get("tgt")
		if c == null or not is_instance_valid(c) or c.hp <= 0.0:
			continue
		if int(wc["serial"]) >= 0 and c._order_serial != int(wc["serial"]):
			continue   # 玩家亲自下了新指令 → 让路取消，不停止新路径。
		if typeof(tgt) == TYPE_OBJECT and not is_instance_valid(tgt):
			_report_cast_cancel(c)
			cancelled.append(wc)
			continue   # A freed Object may compare equal to null; never pass it to a typed cast API.
		if tgt != null and (not is_instance_valid(tgt) or tgt.hp <= 0.0 or tgt.garrisoned or tgt.story_outcome != "" \
				or not target_visible_to(c, tgt)):
			_report_cast_cancel(c)
			cancelled.append(wc)
			continue
		var slot: int = int(wc["slot"])
		if slot < 0 or slot >= c.slot_count() or not c.slot_ready(slot):
			cancelled.append(wc)
			continue
		wc["age"] = float(wc.get("age", 0.0)) + delta
		if float(wc["age"]) > 15.0:
			if c.faction == SagaUnit.FACTION_LIANG:
				msg(Localize.text("无法接近施法位置，命令已取消"), 1.5)
			cancelled.append(wc)
			continue
		var ad: Dictionary = _abilities.get(String(c.ability_slots[slot]["id"]), {})
		var rng := ability_cast_range(c, ad)
		var cast_pos: Vector2 = tgt.position if tgt != null else wc.get("point", Vector2.INF)
		if not cast_pos.is_finite():
			cancelled.append(wc)
			continue
		if rng == INF or c.position.distance_to(cast_pos) <= rng:
			_begin_cast(c, slot, cast_pos, tgt, true)
			continue
		wc["t"] = float(wc["t"]) - delta
		if float(wc["t"]) <= 0.0:
			wc["t"] = 0.4
			c.continue_action_move(cast_pos)   # 追目标不覆盖玩家已追加的后续命令
			wc["serial"] = c._order_serial
			c.manual_order_active = true   # 走近期间托管别插手（这就是玩家的意图）
		keep.append(wc)
	_walk_casts = keep
	_finish_cancelled_approaches(cancelled)


## ───────────────── 引导施法（channel）─────────────────
## 施法者定身、每 tick 对落点区域结算一轮（伤害+骑手）。被眩晕/沉默/拖走 → unit._break_channel 清零 → 本 pass 停结算。
func _begin_channel(caster: SagaUnit, center: Vector2, eff: Dictionary, sc: float, rank: int, ad: Dictionary) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	var dur := float(eff.get("dur", 3.0))
	caster._begin_channel_state(dur)
	_channels.append({"caster": caster, "center": center, "eff": eff, "sc": sc, "rank": rank,
		"r": float(ad.get("radius", 110.0)), "tick": float(eff.get("tick", 0.5)), "tick_t": 0.0, "ad": ad})


func _channel_pass(delta: float) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	if _channels.is_empty():
		return
	var keep: Array = []
	for ch in _channels:
		var caster = ch["caster"]
		# 引导结束/被打断（_channel_t 归零）/施法者阵亡 → 效果停止（不再登记）
		if caster == null or not is_instance_valid(caster) or caster.hp <= 0.0 or caster._channel_t <= 0.0:
			continue
		ch["tick_t"] = float(ch["tick_t"]) - delta
		if ch["tick_t"] <= 0.0:
			ch["tick_t"] = float(ch["tick"])
			_channel_tick(caster, ch)
			if not _gameplay_rng_issue.is_empty(): return
		keep.append(ch)
	_channels = keep


## 引导单跳结算：对落点半径内敌军结算一轮伤害 + 全套骑手 + 一枚落弹演出。
func _channel_tick(caster: SagaUnit, ch: Dictionary) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	var watcher=caster.encounter.glyphs.verses.get(caster.key) if caster.encounter!=null else null
	if field_talents:watcher=field_talents.observe(caster)
	if watcher and watcher.u==caster and watcher.has_method("volley"):
		var hit:={}
		for shell in watcher.volley(ch):
			_channel_shell(caster,ch,shell[0],shell[1],hit)
	else:_channel_shell(caster,ch,ch.center,ch.r,{})

func _channel_shell(caster:SagaUnit,ch:Dictionary,center:Vector2,r:float,seen:Dictionary)->void:
	var eff: Dictionary = ch["eff"]
	var sc: float = float(ch["sc"])
	var rank: int = int(ch["rank"])
	var foe := SagaUnit.FACTION_GUAN if caster.faction == SagaUnit.FACTION_LIANG else SagaUnit.FACTION_LIANG
	for u in units_near(center, r + 40.0):
		if is_instance_valid(u) and u.faction == foe and u.hp > 0.0 and not u.garrisoned and u.story_outcome == "" and not u.is_resource \
				and not u.is_building and center.distance_to(u.position) <= r + u.radius:
			if seen.has(u.entity_id):continue
			seen[u.entity_id]=true
			_apply_riders(u, eff, rank, caster)
			if float(eff.get("dmg", 0.0)) > 0.0:
				u.take_damage(float(eff["dmg"]) * sc, caster, false, false,
					String(eff.get("_ability_id", "")))
				if not _gameplay_rng_issue.is_empty(): return
			spawn_impact(u.position, true, u)
	# 落弹演出：每跳一朵扩散冲击（复用 AbilityFx，落点带随机抖动更像连炮）
	var jx := (float((int(center.x) * 7 + int(ch["tick_t"] * 100.0)) % 100) / 100.0 - 0.5) * r * 0.7
	var jy := (float((int(center.y) * 13 + int(caster.position.x)) % 100) / 100.0 - 0.5) * r * 0.7
	var impact_pos:=center + Vector2(jx, jy)
	var flash_color:Color=ch["ad"].get("color", Color("ff7a2a"))
	play_effect.emit("volley",caster.position,{"caster":caster,"target":impact_pos,"radius":r,"color":flash_color,
		"id":String(eff.get("_ability_id","")), "rank":rank, "effect":eff})
	_spawn_ability_fx(impact_pos, r * 0.5, flash_color)


## 击退：范围内敌人被推离落点 + 伤害(可减速/眩晕)。
func _do_knockback(caster: SagaUnit, eff: Dictionary, sc: float, center: Vector2, r: float, foe: int, snap: Array, contacts: Array = []) -> void:
	if not _gameplay_rng_issue.is_empty() or eff.get("delayed_strike",false): return
	for u in snap:
		if is_instance_valid(u) and u.faction == foe and u.hp > 0.0 and not u.garrisoned and u.story_outcome == "" and not u.is_resource and not u.is_building and center.distance_to(u.position) <= r:
			if eff.has("rune_allow") and u.entity_id not in eff.rune_allow:continue
			var pull_origin: Vector2 = u.position
			var away: Vector2 = u.position - center
			if eff.has("rune_push"):away=eff.rune_push
			if away.length() < 1.0:
				away = Vector2(1, 0)
			var np: Vector2 = u.position + away.normalized() * float(eff.get("push", 90.0))
			if eff.has("rune_landings"):np=eff.rune_landings.get(u.entity_id,u.position)
			if not u.uninterruptible and eff.get("push_to_wall",false):
				u.position=u.map.limit_displacement(u.position,np,u.movement_profile,u.radius)
			elif not u.uninterruptible and u.map._segment_open(u.position, np, u.movement_profile):
				u.position = u.map.limit_displacement(u.position,np,u.movement_profile,u.radius) if map.clearance else np
			contacts.append({"at":u.position, "unit":u, "origin":pull_origin})
			if eff.get("slow", 0.0) > 0.0:
				u.apply_slow(eff["slow"], eff.get("slow_dur", 1.0), String(eff.get("_ability_id", "")))
			if eff.get("stun", 0.0) > 0.0:
				u.apply_stun(eff["stun"])
			u.take_damage(float(eff.get("dmg", 0.0)) * sc, caster, false, false,
				String(eff.get("_ability_id", "")))
			if not _gameplay_rng_issue.is_empty(): return
			spawn_impact(u.position, true, u)


## 全图轰击：对全场敌军(或仅敌方英雄)结算一次(可减速/眩晕)。
func _do_global_nuke(caster: SagaUnit, eff: Dictionary, sc: float, foe: int, snap: Array, contacts: Array = []) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	var hero_only := bool(eff.get("heroes_only", false))
	for u in snap:
		if is_instance_valid(u) and u.faction == foe and u.hp > 0.0 and not u.garrisoned and u.story_outcome == "" and not u.is_resource and not u.is_building and (not hero_only or u.is_hero):
			if eff.has("wave_ids") and not eff.wave_ids.has(u.entity_id):continue
			contacts.append({"at":u.position, "unit":u})
			_apply_riders(u, eff, 1, caster)   # 全图技也吃全套骑手（裴宣·满堂封口的全场沉默靠它）
			u.take_damage(float(eff.get("dmg", 0.0)) * sc, caster, false, false,
				String(eff.get("_ability_id", "")))
			if not _gameplay_rng_issue.is_empty(): return
			spawn_impact(u.position, true, u)


## 弹射闪电：从落点最近敌人起跳，逐个弹向最近未命中目标，伤害逐跳衰减。
func _do_chain_nuke(caster: SagaUnit, eff: Dictionary, sc: float, center: Vector2, foe: int, snap: Array, ad: Dictionary, contacts: Array = []) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	var jumps := int(eff.get("jumps", 4))
	var jrange := float(eff.get("jump", 150.0))
	var dmg := float(eff.get("dmg", 0.0)) * sc
	var fall := float(eff.get("falloff", 0.85))
	var hit := {}
	var cur: SagaUnit = _nearest_foe_to(center, foe, hit, INF, snap)
	var prev := center
	while cur != null and jumps > 0:
		hit[cur.get_instance_id()] = true
		contacts.append({"at":cur.position, "unit":cur})
		if eff.get("slow", 0.0) > 0.0:
			cur.apply_slow(eff["slow"], eff.get("slow_dur", 1.0), String(eff.get("_ability_id", "")))
		if eff.get("stun", 0.0) > 0.0:
			cur.apply_stun(eff["stun"])
		cur.take_damage(dmg, caster, false, false, String(eff.get("_ability_id", "")))
		if not _gameplay_rng_issue.is_empty(): return
		spawn_impact(cur.position, true, cur)
		var bolt := BlinkShotFx.new()
		bolt.start_w = prev
		bolt.end_w = cur.position
		bolt.col = ad["color"]
		if eff.get("_art_replaced", false): bolt.set_meta("_art_concealed", true)
		fx_root.add_child(bolt)
		prev = cur.position
		dmg *= fall
		jumps -= 1
		if eff.get("rune_fork",false) and jumps==2:prev=center
		cur = _nearest_foe_to(prev, foe, hit, jrange, snap)
		if jumps>eff.get("prime_last",jumps):continue
		for lure in eff.get("primed",[]):
			if is_instance_valid(lure) and lure.hp>0. and not hit.has(lure.get_instance_id()) and lure.position.distance_to(prev)<=jrange:
				cur=lure
				break


## chain 用：找离 p 最近、未命中、在 maxd 内的敌军(无则 null)。
func _nearest_foe_to(p: Vector2, foe: int, hit: Dictionary, maxd: float, snap: Array) -> SagaUnit:
	var best: SagaUnit = null
	var bd := maxd
	for u in snap:
		if is_instance_valid(u) and u.faction == foe and u.hp > 0.0 and not u.garrisoned and u.story_outcome == "" and not u.is_resource and not u.is_building and not hit.has(u.get_instance_id()):
			var d := p.distance_to(u.position)
			if d <= bd:
				bd = d
				best = u
	return best


## 护盾：给自身(或范围友军)一层吸收盾。
func _do_shield(caster: SagaUnit, eff: Dictionary, sc: float, r: float, ally: int, snap: Array, contacts: Array = []) -> void:
	var amt := float(eff.get("shield", 100.0)) * sc
	var dur := float(eff.get("dur", 8.0))
	var cleanse := String(eff.get("dispel", "")) == "debuffs"   # 安道全·神医解控：护体同时净化友军减益
	if bool(eff.get("allies", false)):
		for u in snap:
			if is_instance_valid(u) and u.faction == ally and not u.is_building and not u.garrisoned and u.story_outcome == "" and u.hp > 0.0 and caster.position.distance_to(u.position) <= r:
				if eff.get("heroes_only_shield",false) and not u.is_hero:continue
				contacts.append({"at":u.position, "unit":u})
				u.apply_shield(amt, dur, eff.get("_ability_id", ""))
				if cleanse:
					u.dispel(false)
	else:
		contacts.append({"at":caster.position, "unit":caster})
		caster.apply_shield(amt, dur, eff.get("_ability_id", ""))
		if cleanse:
			caster.dispel(false)


## 攻速狂暴：自身(或范围友军)提升攻速(可加移速/平攻)。
func _do_atkspeed(caster: SagaUnit, eff: Dictionary, r: float, ally: int, snap: Array, source_id := "", contacts: Array = []) -> void:
	var asx := float(eff.get("atkspeed", 1.5))
	var dur := float(eff.get("dur", 6.0))
	var spd := float(eff.get("speed_mult", 0.0))
	if bool(eff.get("allies", false)):
		for u in snap:
			if is_instance_valid(u) and u.faction == ally and not u.is_building and not u.garrisoned and u.story_outcome == "" and u.hp > 0.0 and caster.position.distance_to(u.position) <= r:
				contacts.append({"at":u.position, "unit":u})
				u.apply_atkspeed(asx, dur, source_id)
				if spd > 0.0:
					u.apply_slow(spd, dur, source_id)
	else:
		contacts.append({"at":caster.position, "unit":caster})
		caster.apply_atkspeed(asx, dur, source_id)
		if spd > 0.0:
			caster.apply_slow(spd, dur, source_id)
	if eff.get("self_atk", 0.0) > 0.0:
		caster.apply_temp_atk(eff["self_atk"], dur, source_id)


## ===== 第二批「兑现宣称」原语：立桩 / 裂地 / 回音 / 影波 / 一线火 =====
## 立桩：在落点插一根原地不动的桩，登记到 _wards 持续脉冲。mode=heal 给友军续血；
## mode=attack 每跳锁最近敌连射；mode=poison 连射 + 减速；mode=banner 轮换忠/义双旗。
## 桩与旗本身不可被摧毁（限时）。
func _do_ward(caster: SagaUnit, eff: Dictionary, rank: int, center: Vector2, ally: int, foe: int, ad: Dictionary, slot := -1, banner_offset := 0) -> void:
	var mode := String(eff.get("ward_mode", "attack"))
	var dur := float(_pick(eff["dur_ranks"], rank)) if eff.has("dur_ranks") else float(eff.get("ward_dur", 8.0))
	var wr := float(eff.get("ward_radius", 200.0))
	var pulse := float(eff.get("pulse", 1.0))
	var heal := (float(_pick(eff["heal_ranks"], rank)) if eff.has("heal_ranks") else float(eff.get("heal", 0.0)))
	var dmg := (float(_pick(eff["dmg_ranks"], rank)) if eff.has("dmg_ranks") else float(eff.get("dmg", 0.0)))
	var hero_reduction := (float(_pick(eff["hero_reduction_ranks"], rank)) if eff.has("hero_reduction_ranks") else 0.0)
	var troop_reduction := (float(_pick(eff["troop_reduction_ranks"], rank)) if eff.has("troop_reduction_ranks") else 0.0)
	var atkspeed := (float(_pick(eff["atkspeed_ranks"], rank)) if eff.has("atkspeed_ranks") else 1.0)
	var banner_kind := ""
	if mode == "banner":
		var variants: Array = eff.get("banner_variants", ["loyalty", "righteous"])
		var sequence := caster.slot_cast_sequence(slot) + banner_offset if slot >= 0 else 0
		banner_kind = String(variants[sequence % variants.size()]) if not variants.is_empty() else "loyalty"
	var pos := map.cell_to_world(map.nearest_open(map.world_to_cell(center)))
	# 只错开视觉节点，不移动实际光环圆心；避免边缘单位因旗面演出意外进出效果范围。
	var visual_pos := pos
	if banner_kind == "loyalty":
		visual_pos += Vector2(-10, 10)
	elif banner_kind == "righteous":
		visual_pos += Vector2(10, -10)
	var ward_col: Color = Color("4b92df") if banner_kind == "loyalty" else ad["color"]
	_ward_serial += 1
	_wards.append({"pos": pos, "r": wr, "t": dur, "span": dur, "pulse": pulse, "pulse_t": pulse * 0.35, "aura_t": 0.0,
		"mode": mode, "ally": ally, "foe": foe, "caster": caster,
		"ability_id": String(eff.get("_ability_id", "")),
		"heal": heal, "dmg": dmg, "atkspeed": atkspeed, "banner_kind": banner_kind,
		"slow": float(eff.get("slow", 0.0)), "slow_dur": float(eff.get("slow_dur", 1.0)),
		"hero_reduction": hero_reduction, "troop_reduction": troop_reduction, "aura_id": _ward_serial,
		"col": ward_col})
	var wf := WardFx.new()
	if caster.encounter!=null:
		wf.set_meta(&"ward_serial",_ward_serial)
		_wards.back().art=wf
	wf.position = visual_pos
	wf.center = pos
	wf.rad = wr
	wf.life = dur
	wf.col = ward_col
	wf.style = String(eff.get("ward_style", mode))
	wf.banner_kind = banner_kind
	wf.lite = _lite_fx
	fx_root.add_child(wf)
	shake(2.0, pos)


## 立桩逐帧：治疗桩抚平友军；攻击/毒桩锁敌；忠义旗 10Hz 刷新共同减伤，忠每秒回血、义持续加攻速。
func _ward_pass(delta: float) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	if _wards.is_empty():
		return
	for w in _wards:
		w["t"] = float(w["t"]) - delta
		var visual=w.get("art")
		if is_instance_valid(visual) and not visual.is_queued_for_deletion():
			if w.t<=0.:visual.queue_free()
			elif w.pos!=visual.center or w.t<visual.t-.08:
				visual.position+=w.pos-visual.center
				visual.center=w.pos
				visual.t=minf(w.t,visual.t)
		if float(w["t"]) <= 0.0:
			continue
		var mode := String(w["mode"])
		var wp: Vector2 = w["pos"]
		var wr: float = w["r"]
		var src = w["caster"]
		if not is_instance_valid(src):
			src = null
		if mode == "banner":
			# 旗阵减伤不能靠 1 秒回血脉冲刷新，否则进出边界手感迟钝；独立以 10Hz 扫描并留 0.22 秒容差。
			w["aura_t"] = float(w.get("aura_t", 0.0)) - delta
			if float(w["aura_t"]) <= 0.0:
				w["aura_t"] = float(w["aura_t"]) + 0.1
				var afac: int = int(w["ally"])
				for u in units_near(wp, wr):
					if not (is_instance_valid(u) and u.faction == afac and u.hp > 0.0 and not u.is_building \
							and not u.is_resource and not u.garrisoned and u.story_outcome == "" and not u.is_captive \
							and wp.distance_to(u.position) <= wr):
						continue
					var reduction := float(w["hero_reduction"]) if u.is_hero else float(w["troop_reduction"])
					u.apply_damage_reduction(reduction, 0.22, int(w["aura_id"]))
					if String(w.get("banner_kind", "loyalty")) == "righteous":
						u.apply_aura_atkspeed(float(w.get("atkspeed", 1.0)), 0.22, int(w["aura_id"]))
			if String(w.get("banner_kind", "loyalty")) == "loyalty":
				w["pulse_t"] = float(w["pulse_t"]) - delta
				if float(w["pulse_t"]) <= 0.0:
					w["pulse_t"] = float(w["pulse_t"]) + float(w["pulse"])
					var afac2: int = int(w["ally"])
					for u in units_near(wp, wr):
						if is_instance_valid(u) and u.faction == afac2 and u.hp > 0.0 and not u.is_building \
								and not u.is_resource and not u.garrisoned and u.story_outcome == "" and not u.is_captive \
								and wp.distance_to(u.position) <= wr:
							u.heal(float(w["heal"]), src, "song_banner" if u.encounter != null else "")
			continue
		w["pulse_t"] = float(w["pulse_t"]) - delta
		if float(w["pulse_t"]) > 0.0:
			continue
		w["pulse_t"] = float(w["pulse_t"]) + float(w["pulse"])
		if mode == "heal":
			var recipients: Array = []
			var hv: float = float(w["heal"])
			var afac: int = int(w["ally"])
			for u in units_near(wp, wr):
				if is_instance_valid(u) and u.faction == afac and not u.is_building and not u.is_resource \
						and not u.garrisoned and u.story_outcome == "" and u.hp > 0.0 and u.hp < u.max_hp and wp.distance_to(u.position) <= wr:
					if u.heal(hv, src) > 0.:
						recipients.append({"at":u.position, "unit":u, "heal":true})
					spawn_impact(u.position + Vector2(0, -10), false, u)
			if not recipients.is_empty():
				art_event.emit("ward", wp, {"ward":w, "contacts":recipients})
		else:
			var ffac: int = int(w["foe"])
			var best: SagaUnit = null
			var bd := wr
			for u in units_near(wp, wr):
				if is_instance_valid(u) and u.faction == ffac and u.hp > 0.0 and not u.is_resource \
						and not u.garrisoned and u.story_outcome == "" and not u.is_building:
					if w.has("pair") and w.pair.get("at",-1)==w.pair.get("time",0) and w.pair.get("id",-1)==u.entity_id:continue
					var dd := wp.distance_to(u.position)
					if dd<=wr and w.get("rune_prefer",-1)==u.entity_id:
						best=u
						break
					if dd <= bd:
						bd = dd
						best = u
			if best != null:
				if w.has("pair"):
					w.pair.id=best.entity_id
					w.pair.at=w.pair.get("time",0)
				if float(w["slow"]) > 0.0:
					best.apply_slow(float(w["slow"]), float(w["slow_dur"]), String(w.get("ability_id", "")))
				var prior:float=best.hp+best._shield
				best.take_damage(float(w["dmg"]), src, false, false, String(w.get("ability_id", "")))
				if not _gameplay_rng_issue.is_empty(): return
				if w.get("garden",false) and is_instance_valid(src) and best.hp+best._shield<prior:
					var rule=src.encounter.glyphs.verses.get(src.key) if src.encounter!=null else (field_talents.observe(src) if field_talents else null)
					if rule and rule.u==src:rule.event("garden",{"ward":w,"victim":best})
				spawn_impact(best.position, true, best)
				var bolt := BlinkShotFx.new()
				bolt.start_w = wp + Vector2(0, -26)
				bolt.end_w = best.position
				bolt.col = w["col"]
				fx_root.add_child(bolt)
				art_event.emit("ward", wp, {"ward":w, "target":best, "beam":bolt})
	_wards = _wards.filter(func(w): return float(w["t"]) > 0.0)


## 裂地（鲁智深 Q）：朝指向一线贯穿伤+晕，并把沿线格子锁死成一道阻路实墙(复用冰墙解锁过场)。
func _do_fissure(caster: SagaUnit, eff: Dictionary, sc: float, center: Vector2, foe: int, snap: Array, ad: Dictionary) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	var ldir := center - caster.position
	if ldir.length() < 1.0:
		ldir = Vector2(-1.0 if caster.face_left else 1.0, 0.0)
	ldir = ldir.normalized()
	# 变招只改变裂隙分布，一次施法共用一次命中表。主裂优先，重合处不叠伤或控制。
	var rays := maxi(1,int(eff.get("rays",1)))
	var touched := {}
	for ray in rays:
		var along := ldir.rotated(ray*TAU/rays)
		_fissure_ray(caster,eff,sc,along,foe,snap,ad,touched,ray>0)
		if not _gameplay_rng_issue.is_empty():return
	shake(4.5, caster.position)


func _fissure_ray(caster: SagaUnit, eff: Dictionary, sc: float, ldir: Vector2, foe: int, snap: Array, ad: Dictionary, touched: Dictionary, flank: bool) -> void:
	var llen := float(eff.get("len", 320.0))
	if flank:
		llen *= float(eff.get("flank_length",1.))
		sc *= float(eff.get("flank_damage",1.))
	var hold := float(eff.get("flank_control",1.)) if flank else 1.
	var lhw := float(eff.get("width", 40.0)) * 0.5
	for u in snap:
		if is_instance_valid(u) and u.faction == foe and u.hp > 0.0 and not u.garrisoned and u.story_outcome == "" and not u.is_resource and not touched.has(u.entity_id) \
				and _in_capsule(caster.position, ldir, llen, lhw + u.radius, u.position):
			touched[u.entity_id]=true
			if eff.get("slow", 0.0) > 0.0:
				u.apply_slow(eff["slow"], eff.get("slow_dur", 1.5)*hold, String(eff.get("_ability_id", "")))
			if eff.get("stun", 0.0) > 0.0:
				u.apply_stun(float(eff["stun"])*hold)
			u.take_damage(float(eff["dmg"]) * sc, caster, false, false,
				String(eff.get("_ability_id", "")))
			if not _gameplay_rng_issue.is_empty(): return
			spawn_impact(u.position, true, u)
	var cells: Array = []
	var step := float(GameMap.CELL) * 0.85
	var nseg := maxi(2, int(llen / step))
	for i in range(0 if eff.get("passable",false) else nseg + 1):
		var wp := caster.position + ldir * (float(i) * step)
		var cell := map.world_to_cell(wp)
		if eff.get("rune_step",false) and wp.distance_to(caster.position)<32.:continue
		if eff.get("rune_bridge",false) and cell==map.world_to_cell(caster.position+ldir*llen*.5):continue
		if eff.has("open_gates"):
			if wp.distance_to(caster.position)<46. or i>=nseg:continue
			if eff.open_gates.any(func(gate):return wp.distance_to(gate)<63.):continue
		if map.is_open_cell(cell) and not _cell_has_unit(wp):
			map.block_footprint(cell, 0, true)
			cells.append(cell)
	if not cells.is_empty():
		_ice_walls.append({"cells": cells, "t": float(eff.get("wall_dur", 4.0))})
	var ef := EarthCrackFx.new()
	ef.position = caster.position
	ef.dir = ldir
	ef.length = llen
	ef.cells = cells.duplicate()
	ef.width = lhw * 2.
	ef.life = float(eff.get("wall_dur", 4.0))
	ef.col = ad["color"]
	fx_root.add_child(ef)
	if caster.encounter!=null and not cells.is_empty():
		_ice_walls.back().art=ef
		_ice_walls.back().caster=caster
		_ice_walls.back().crack=true


## 回音重踏（鲁智深 R）：圈内敌越多，每个目标受创越重(base + echo×(n-1))，附眩晕。「敌越密则伤越重」。
func _do_echo(caster: SagaUnit, eff: Dictionary, sc: float, center: Vector2, r: float, foe: int, snap: Array) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	var hits: Array = []
	for u in snap:
		if is_instance_valid(u) and u.faction == foe and u.hp > 0.0 and not u.garrisoned and u.story_outcome == "" and not u.is_resource \
				and not u.is_building and center.distance_to(u.position) <= r:
			hits.append(u)
	var n := hits.size()
	var echoes := mini(maxi(0,n-1),int(eff.get("echo_limit",n)))
	var per := float(eff.get("dmg", 70.0)) * sc + float(eff.get("echo", 16.0)) * sc * float(echoes)
	var es := EchoSlamFx.new()   # 中心碎裂 + 多重外扩冲击环 + 放射地裂
	es.position = center
	es.rad = r
	if eff.get("_art_replaced", false): es.set_meta("_art_concealed", true)
	fx_root.add_child(es)
	for u in hits:
		if eff.get("stun", 0.0) > 0.0:
			u.apply_stun(float(eff["stun"]))
		if eff.get("slow", 0.0) > 0.0:
			u.apply_slow(eff["slow"], eff.get("slow_dur", 1.5), String(eff.get("_ability_id", "")))
		u.take_damage(per, caster, false, false, String(eff.get("_ability_id", "")))
		if not _gameplay_rng_issue.is_empty(): return
		spawn_impact(u.position, true, u)
		var ep := EchoSlamFx.new()   # 每个被命中敌人脚下再炸一记小回音环（人越密、回音越多）
		ep.position = u.position
		ep.rad = 48.0
		# 明格中的隐身者和苇丛伏兵仍计入回音倍率。小圈只在命中一刻已显形时绘制。
		if eff.get("_art_replaced", false) or _hidden_contact(u): ep.set_meta("_art_concealed", true)
		fx_root.add_child(ep)


## 影波（安道全 E）：从施法者起波，在友/敌间往复弹跳——撞到敌人灼伤，撞到友军回血。
func _do_heal_wave(caster: SagaUnit, eff: Dictionary, sc: float, _center: Vector2, ally: int, foe: int, snap: Array, ad: Dictionary, contacts: Array = []) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	var jumps := int(eff.get("jumps", 5))
	var jrange := float(eff.get("jump", 130.0))
	var dmg := float(eff.get("dmg", 0.0)) * sc
	var heal := float(eff.get("heal", 0.0)) * sc
	var hit := {}
	hit[caster.get_instance_id()] = true
	if heal > 0.0:
		caster.heal(heal, caster)
		spawn_impact(caster.position + Vector2(0, -10), false, caster)
	var prev := caster.position
	var cur: SagaUnit = _nearest_wave_node(prev, ally, foe, hit, jrange, snap)
	while cur != null and jumps > 0:
		hit[cur.get_instance_id()] = true
		contacts.append({"at":cur.position, "unit":cur, "heal":cur.faction == ally})
		var bolt := BlinkShotFx.new()
		bolt.start_w = prev
		bolt.end_w = cur.position
		bolt.col = ad["color"]
		fx_root.add_child(bolt)
		var rip := ShadowWaveFx.new()   # 节点涟漪：治友青绿十字 / 伤敌冷蓝环
		rip.position = cur.position
		if cur.faction == foe:
			rip.col = Color("9fd8ff")
			rip.heal = false
			cur.take_damage(dmg, caster, false, false, String(eff.get("_ability_id", "")))
			if not _gameplay_rng_issue.is_empty(): return
			spawn_impact(cur.position, true, cur)
		else:
			rip.col = Color("8fe6a0")
			rip.heal = true
			cur.heal(heal, caster)
			spawn_impact(cur.position + Vector2(0, -10), false, cur)
		fx_root.add_child(rip)
		prev = cur.position
		jumps -= 1
		cur = _nearest_wave_node(prev, ally, foe, hit, jrange, snap)


## 影波弹跳取点：离 p 最近、未命中、在 maxd 内的「友或敌」活体单位(非建筑/资源)。
func _nearest_wave_node(p: Vector2, ally: int, foe: int, hit: Dictionary, maxd: float, snap: Array) -> SagaUnit:
	var best: SagaUnit = null
	var bd := maxd
	for u in snap:
		if is_instance_valid(u) and u.hp > 0.0 and not u.is_resource and not u.is_building and not u.garrisoned and u.story_outcome == "" \
				and (u.faction == ally or u.faction == foe) and not hit.has(u.get_instance_id()):
			var d := p.distance_to(u.position)
			if d <= bd:
				bd = d
				best = u
	return best


## 一线长焰（解珍 R）：沿指向铺一排互叠的地火，连成「一条长焰」焚尽来路。
func _do_fire_line(caster: SagaUnit, eff: Dictionary, rank: int, center: Vector2, foe: int) -> void:
	var fdir := center - caster.position
	if fdir.length() < 1.0:
		fdir = Vector2(-1.0 if caster.face_left else 1.0, 0.0)
	fdir = fdir.normalized()
	var flen := float(eff.get("len", 300.0))
	var fdur := float(_pick(eff["dur_ranks"], rank)) if eff.has("dur_ranks") else float(eff.get("dur", 8.0))
	var fdps := float(_pick(eff["dps_ranks"], rank)) if eff.has("dps_ranks") else float(eff.get("dps", 22.0))
	var pr := float(eff.get("patch_r", 60.0))
	if pr<=0.:return
	var n := mini(SkillLimits.FIRE_SEGMENTS,SkillLimits.segments(flen,pr))
	for i in range(n + 1):
		var fp := caster.position + fdir * (float(i) / float(n) * flen)
		_spawn_ground_fire_quiet(fp, pr, fdps * fdur, fdur, caster, foe,
			String(eff.get("_ability_id", "")))
	var flf := FireLineFx.new()   # 火舌沿指向逐段点燃铺过去
	flf.position = caster.position
	flf.dir = fdir
	flf.length = flen
	flf.col = Color("ff5522")
	fx_root.add_child(flf)
	shake(3.0, caster.position)


## 火径逐帧（魏定国 E）：限时内每隔 drop 秒在施法者「当前脚下」落一处地火 → 随移动拖出一条火尾。
func _trail_pass(delta: float) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	if _fire_trails.is_empty():
		return
	for ftr in _fire_trails:
		ftr["t"] = float(ftr["t"]) - delta
		ftr["drop_t"] = float(ftr["drop_t"]) - delta
		var src = ftr["caster"]
		if not is_instance_valid(src) or src.hp <= 0.0:
			ftr["t"] = 0.0
			continue
		if float(ftr["drop_t"]) <= 0.0:
			ftr["drop_t"] = float(ftr["drop_t"]) + float(ftr["drop"])
			var dd: float = float(ftr["dot_dur"])
			var glyph=src.encounter.glyphs.verses.get(src.key) if src.encounter!=null else null
			if glyph and glyph.u==src and glyph.has_method("lay_trail"):
				glyph.lay_trail(ftr)
				continue
			_spawn_ground_fire_quiet(src.position, float(ftr["r"]), float(ftr["dps"]) * dd, dd, src,
				int(ftr["foe"]), String(ftr.get("ability_id", "")))
	_fire_trails = _fire_trails.filter(func(ftr): return float(ftr["t"]) > 0.0)


## 安静版地火（火径/一线火专用）：只登记 DOT + 铺火演出，不附加点燃爆闪与屏震(密集落点不刷屏)。
func _spawn_ground_fire_quiet(center: Vector2, r: float, total: float, dur: float, caster: SagaUnit, foe: int,
		ability_id := "") -> void:
	_add_ground_dot(center, r, total, dur, caster, foe, null, 1.0, 0.0, ability_id)
	_ground_dots.back().ground_fire=true
	var fx=_add_ground_fire_visual(center, r, dur)
	if fx!=null and is_instance_valid(caster) and caster.encounter!=null:_ground_dots.back().art=fx


func _add_ground_fire_visual(center: Vector2, r: float, dur: float):
	if _lite_fx and _ground_fire_visuals >= LITE_GROUND_FIRE_CAP:
		return null
	var fx := GroundFireFx.new()
	fx.position = center
	fx.rad = r
	fx.life = dur
	fx.lite = _lite_fx
	_ground_fire_visuals += 1
	fx.tree_exited.connect(_on_ground_fire_visual_exited)
	fx_root.add_child(fx)
	return fx


func _on_ground_fire_visual_exited() -> void:
	_ground_fire_visuals = maxi(0, _ground_fire_visuals - 1)


func _nearest_water_dir(p: Vector2) -> Vector2:
	var c := map.world_to_cell(p)
	for radius in range(1, 8):
		for dy in range(-radius, radius + 1):
			for dx in range(-radius, radius + 1):
				if maxi(absi(dx), absi(dy)) != radius:
					continue
				if map.t_at(c.x + dx, c.y + dy) == GameMap.T.WATER:
					return Vector2(dx, dy).normalized()
	return Vector2.ZERO


func _spawn_ability_fx(lp: Vector2, r: float, col: Color) -> void:
	var fx := AbilityFx.new()
	fx.position = lp
	fx.rad = r
	fx.col = col
	fx_root.add_child(fx)
	# 大招炸响 → 屏震（按范围给强度，仅可见区域附近）
	shake(clampf(r / 14.0, 2.0, 6.0), lp)


## smite 按控制/减益参数分流一个专属演出（替换默认冲击环 AbilityFx，避免双重闪光）。返回 true=已出专属演出。
## 优先级：眩晕(StompFx) > 噤声(SilenceFx) > 削甲(ArmorCrackFx) > 灼烧(FlameburstFx) > 减速(SlashArcFx)。
func _spawn_smite_variant_fx(center: Vector2, r: float, eff: Dictionary, ad: Dictionary) -> bool:
	var col: Color = ad.get("color", Color.WHITE)
	var node: TimedFx = null
	if float(eff.get("stun", 0.0)) > 0.0:
		var st := StompFx.new(); st.rad = r; st.col = col; node = st
	elif float(eff.get("silence", 0.0)) > 0.0:
		var si := SilenceFx.new(); si.rad = r; si.col = col; node = si
	elif eff.has("def_down"):
		var ac := ArmorCrackFx.new(); ac.rad = r; ac.col = col; node = ac
	elif eff.has("dot_total"):
		var fb := FlameburstFx.new(); fb.rad = r; fb.col = col; node = fb
	elif float(eff.get("slow", 0.0)) > 0.0:
		var sa := SlashArcFx.new(); sa.rad = r; sa.col = col; node = sa
	if node == null:
		return false
	node.position = center
	fx_root.add_child(node)
	shake(clampf(r / 16.0, 1.5, 5.0), center)   # 保留原冲击屏震手感
	return true


## 108 将批量技能视觉层：按 AbilityVisuals 写入的 visual 字段生成弹体/符文/命中/扫线演出。
## 这里只管表现，不延迟既有结算，避免改变竞技场外 AI/关卡节奏。
func _spawn_ability_visual_fx(caster: SagaUnit, center: Vector2, r: float, ad: Dictionary, eff: Dictionary, cast_kind: String) -> bool:
	var visual: Dictionary = ad.get("visual", {})
	if visual.is_empty():
		return false
	var delivery := String(visual.get("delivery", "impact"))
	var theme := String(visual.get("theme", "stone"))
	var col := _ability_visual_color(theme, ad.get("color", Color.WHITE))
	var projectile := String(visual.get("projectile", "stone"))
	var impact := String(visual.get("impact", "dust_ring"))
	var start := caster.position + Vector2(0, -10)
	var target := center
	match delivery:
		"staff":
			if caster.key == "ruan_xiaoqi" and cast_kind == "smite":
				caster.show_ruan_spear_followthrough()
			if caster.key in ["liu_tang", "ruan_xiaowu"] and cast_kind == "smite":
				caster.show_liu_pudao_followthrough()
			var motion := StaffMotionFx.new()
			motion.position = caster.position
			motion.rad = maxf(16.0, r)
			motion.aim = {"se": Vector2.RIGHT, "sw": Vector2.DOWN, "ne": Vector2.UP, "nw": Vector2.LEFT}.get(caster.animation_direction, Vector2.RIGHT)
			motion.stance = cast_kind == "atkspeed"
			fx_root.add_child(motion)
		"projectile", "thrown", "lob":
			if cast_kind != "bolt":
				if start.distance_to(target) > 18.0:
					var pfx := AbilityProjectileFx.new()
					pfx.position = start
					pfx.end_w = target
					pfx.col = col
					pfx.tex = Art.ability_projectile_texture(projectile)
					pfx.impact_tex = Art.ability_impact_texture(impact)
					pfx.lob = delivery == "lob"
					fx_root.add_child(pfx)
				else:
					_spawn_ability_impact_node(target, r, col, impact, "impact")
		"beam":
			var bfx := AbilityBeamFx.new()
			bfx.position = target
			bfx.start_w = start
			bfx.end_w = target
			bfx.col = col
			fx_root.add_child(bfx)
		"sweep":
			var sw := AbilitySweepFx.new()
			sw.position = caster.position
			sw.end_w = target
			sw.rad = r
			sw.col = col
			fx_root.add_child(sw)
		"chain":
			if cast_kind != "hook":
				var cfx := AbilityBeamFx.new()
				cfx.position = target
				cfx.start_w = start
				cfx.end_w = target
				cfx.col = col
				cfx.chain = true
				fx_root.add_child(cfx)
		"dash":
			if cast_kind != "blink":
				var dfx := AbilityBeamFx.new()
				dfx.position = target
				dfx.start_w = caster.position
				dfx.end_w = target
				dfx.col = col
				dfx.dash = true
				fx_root.add_child(dfx)
		"aura":
			_spawn_ability_impact_node(caster.position, r, col, impact, "aura")
		"rune", "manifest", "roar", "impact":
			_spawn_ability_impact_node(target, r, col, impact, delivery)
		_:
			_spawn_ability_impact_node(target, r, col, impact, "impact")
	return bool(visual.get("replace_default", true))


func _spawn_ability_impact_node(pos: Vector2, r: float, col: Color, style: String, mode: String) -> void:
	var fx := AbilityImpactFx.new()
	fx.position = pos
	fx.rad = maxf(42.0, r)
	fx.col = col
	fx.tex = Art.ability_impact_texture(style)
	fx.mode = mode
	fx_root.add_child(fx)
	if mode != "aura" and mode != "rune":   # 增益光环/符文域不震屏——放招频繁，逢法必抖会让镜头一直发颤
		shake(clampf(r / 18.0, 1.2, 4.0), pos)


func _ability_visual_color(theme: String, fallback: Color) -> Color:
	var tc := fallback
	match theme:
		"hammer", "stone":
			tc = Color(0.72, 0.66, 0.52)
		"axe", "blade", "spear", "arrow":
			tc = Color(0.88, 0.86, 0.74)
		"fire":
			tc = Color(1.0, 0.38, 0.12)
		"ice":
			tc = Color(0.58, 0.88, 1.0)
		"water":
			tc = Color(0.28, 0.66, 1.0)
		"poison":
			tc = Color(0.34, 0.95, 0.32)
		"thunder":
			tc = Color(0.55, 0.86, 1.0)
		"shadow":
			tc = Color(0.62, 0.38, 0.95)
		"holy":
			tc = Color(1.0, 0.86, 0.36)
		"beast":
			tc = Color(0.95, 0.47, 0.24)
		"chain":
			tc = Color(0.72, 0.68, 0.58)
		"command":
			tc = Color(0.95, 0.76, 0.28)
	return fallback.lerp(tc, 0.65)


## 地面烈焰 DOT：在 center 铺一片燃烧区，dur 秒内按固定节拍分多次跳伤敌人（累计 total），
## 配 GroundFireFx 持续火焰演出。伤害结算在 _ground_dot_pass（施法者可中途阵亡，火照烧）。
func _pick(arr, rank: int):
	if arr is Array and (arr as Array).size() > 0:
		return arr[clampi(rank - 1, 0, (arr as Array).size() - 1)]
	return arr


func _nearest_foe_pos(from: Vector2, my_fac: int) -> Vector2:
	var best := Vector2.INF
	var bd2 := INF
	var check_fog := fog and my_fac == SagaUnit.FACTION_LIANG
	for u_v in units:
		if not is_instance_valid(u_v):
			continue
		var u: SagaUnit = u_v
		if u.faction == my_fac or u.is_building or u.is_resource or u.garrisoned or not u.story_outcome.is_empty() or u.is_captive or u.hp <= 0.0:
			continue
		var upos := u.position
		var d2 := from.distance_squared_to(upos)
		if d2 >= bd2:
			continue
		if check_fog and not is_visible_world(upos):
			continue   # 托管不开图挂：雾里的敌人对我方 AI 同样不可见
		bd2 = d2
		best = upos
	return best


## ───────────────── 托管 AI 通用工具（faction 过滤，绝不命中己方召唤物）─────────────────

## 最近的敌方『单位』（非位置），可按类别过滤：only_cav=只骑兵 / only_ranged=只远程 / only_melee=非远程(含骑兵)。
func _nearest_foe_unit(from: Vector2, my_fac: int, only_cav := false, only_ranged := false, only_melee := false, chaser: SagaUnit = null) -> SagaUnit:
	var best: SagaUnit = null
	var bd2 := INF
	var check_fog := fog and my_fac == SagaUnit.FACTION_LIANG
	for v_v in units:
		if not is_instance_valid(v_v):
			continue
		var v: SagaUnit = v_v
		if v.faction == my_fac or v.is_building or v.is_resource \
				or v.garrisoned or not v.story_outcome.is_empty() or v.is_captive or v.hp <= 0.0 or v._invis_t > 0.0:
			continue
		if only_cav and not v.is_cavalry:
			continue
		if only_ranged and not v.is_ranged:
			continue
		if only_melee and v.is_ranged:
			continue
		var vpos := v.position
		var d2 := from.distance_squared_to(vpos)
		if d2 >= bd2:
			continue
		if check_fog and not is_visible_world(vpos):
			continue   # 托管不开图挂
		if chaser != null and chaser.chase_blocked(v):
			continue   # 追击放弃冷却中：本单位暂不重锁该目标（取次近的）
		bd2 = d2
		best = v
	return best


## 集火目标（托管智商↑）：reach 内挑「最该先杀」的敌——敌将＞投石＞远程脆皮，残血可秒优先，越近越好。
## 带去抖加权：当前目标仍有效就略加分，避免每拍换目标抖动。近战脑兜底索敌用。
func _focus_target(u: SagaUnit, reach: float) -> SagaUnit:
	var best: SagaUnit = null
	var best_s := -1.0e20
	var u_fac := u.faction
	var u_pos := u.position
	var reach2 := reach * reach
	var check_fog := fog and u_fac == SagaUnit.FACTION_LIANG
	for v_v in units:
		if not is_instance_valid(v_v):
			continue
		var v: SagaUnit = v_v
		if v.faction == u_fac or v.is_building or v.is_resource or v.garrisoned \
				or not v.story_outcome.is_empty() or v.is_captive or v.hp <= 0.0 or v._invis_t > 0.0:
			continue
		var vpos := v.position
		var d2 := u_pos.distance_squared_to(vpos)
		if d2 > reach2:
			continue
		if check_fog and not is_visible_world(vpos):
			continue   # 托管不开图挂
		if u.chase_blocked(v):
			continue   # 刚追不上放弃的目标：冷却期内不再集火（免得立刻又锁回去一路追）
		var d := sqrt(d2)
		var s := -d                                       # 近优先（基准）
		if v.is_hero:
			s += 320.0                                    # 敌将最该集火
		elif String(v.key).begins_with("siege"):
			s += 240.0                                    # 投石车（破基地/箭楼）次之
		elif v.is_ranged:
			s += 150.0                                    # 远程脆皮
		s += (1.0 - v.hp / maxf(v.max_hp, 1.0)) * 170.0   # 残血可秒：先收掉，少一个输出源
		if v == u._target:
			s += 90.0                                     # 粘滞防抖：略偏向保持现目标
		if s > best_s:
			best_s = s
			best = v
	return best


## 花荣 E/R 专属高价值目标：严格按类别分层，距离只在同一层内比较。
## 敌将 > 投石车 > 其他攻城器 > 高威胁远程/精锐骑兵/战象等精英；普通刀枪兵不会浪费 E/R。
func _hua_high_value_target(u: SagaUnit, reach: float) -> SagaUnit:
	var best: SagaUnit = null
	var best_score := -1.0e20
	for v in units:
		if not (is_instance_valid(v) and v.faction != u.faction and not v.is_building and not v.is_resource \
				and not v.garrisoned and v.story_outcome == "" and not v.is_captive and v.hp > 0.0 and v._invis_t <= 0.0):
			continue
		if fog and u.faction == SagaUnit.FACTION_LIANG and not is_visible_world(v.position):
			continue
		var d := u.position.distance_to(v.position)
		if d > reach:
			continue
		var tier := -1
		if v.is_hero:
			tier = 5
		elif String(v.key) == "siege_cata":
			tier = 4
		elif String(v.key).begins_with("siege"):
			tier = 3
		elif (v.is_ranged and (v.atk >= 18.0 or v.atk_range >= 200.0)) \
				or (v.is_cavalry and (v.max_hp >= 175.0 or v.atk >= 16.0)) \
				or v.max_hp >= 300.0 or v.atk >= 24.0:
			tier = 2   # 火枪/投弹/远程重火力、精骑/战象，以及其他明显精英
		if tier < 0:
			continue
		var threat: float = v.atk / maxf(v.atk_cd, 0.25) + v.max_hp * 0.025
		var wounded: float = (1.0 - v.hp / maxf(v.max_hp, 1.0)) * 50.0
		var score: float = float(tier) * 100000.0 + threat + wounded - d * 0.02
		if score > best_score:
			best_score = score
			best = v
	return best


## 近战脑统一的「集火索敌」兜底：reach 内有高价值/残血目标就 order_attack(去抖)，没有则攻击移动压上最近敌。
func _engage_focus(u: SagaUnit, fp: Vector2) -> void:
	var tgt := _focus_target(u, maxf(300.0, u.aggro_range))
	if tgt != null:
		if u._target != tgt:
			u.order_attack(tgt)
		return
	_ai_push_into_range(u, fp, 90.0)


## 半径内敌方单位计数（want_cav=只数骑兵 / want_melee=只数非远程，含骑兵）。
func _foe_count_within(pos: Vector2, r: float, my_fac: int, want_cav := false, want_melee := false) -> int:
	var c := 0
	for v in units_near(pos, r):
		if not is_instance_valid(v) or v.faction == my_fac or v.is_building or v.is_resource \
				or v.garrisoned or v.story_outcome != "" or v.is_captive or v.hp <= 0.0:
			continue
		if want_cav and not v.is_cavalry:
			continue
		if want_melee and v.is_ranged:
			continue
		if pos.distance_to(v.position) <= r:
			c += 1
	return c


## 半径内是否有敌方英雄（林冲 R / 武松 R 开大判定）。
func _any_enemy_hero_within(pos: Vector2, r: float, my_fac: int) -> bool:
	for v in units_near(pos, r):
		if is_instance_valid(v) and v.faction != my_fac and v.is_hero and v.hp > 0.0 \
				and not v.is_building and pos.distance_to(v.position) <= r:
			return true
	return false


## 存活的己方召唤物计数（全阵营/种类）。
func _count_my_summons(owner_fac: int, kind: String) -> int:
	var c := 0
	for v in units:
		if is_instance_valid(v) and v.faction == owner_fac and v.is_summon and v.summon_kind == kind and v.hp > 0.0:
			c += 1
	return c


## 同一英雄本人拥有的存活召唤物计数；不会把队友同种猛兽算进武松的一虎上限。
func _same_summoner(candidate:SagaUnit,owner:SagaUnit,kind:String)->bool:
	if not is_instance_valid(candidate) or candidate.hp<=0. or not candidate.is_summon:return false
	if candidate.faction!=owner.faction or candidate.summon_kind!=kind or candidate.stat_owner_key!=owner.key:return false
	# Friendly heroes keep their ownership on revival. Old saves without
	# caster IDs keep their historical per-character association.
	return candidate.summoner_entity<=0 or candidate.summoner_entity==owner.entity_id


func _count_owned_summons(owner: SagaUnit, kind: String) -> int:
	if owner == null or not is_instance_valid(owner):
		return 0
	var c := 0
	for v in units:
		if _same_summoner(v,owner,kind):
			c += 1
	return c


## 敌方最密集处的落点（AoE/大招落点：宋江火攻/花荣箭雨/林冲 R）。无敌返回 INF；仅 1 敌返回其位置。
func _densest_foe_pos(my_fac: int, sample_r: float) -> Vector2:
	var foes: Array = []
	for v in units:
		if is_instance_valid(v) and v.faction != my_fac and not v.is_building and not v.is_resource \
				and not v.garrisoned and v.story_outcome == "" and not v.is_captive and v.hp > 0.0:
			foes.append(v)
	if foes.is_empty():
		return Vector2.INF
	if foes.size() == 1:
		return foes[0].position
	var best: Vector2 = foes[0].position
	var bestn := -1
	for a in foes:
		var n := 0
		for b in units_near(a.position, sample_r):
			if b.faction != my_fac and not b.is_building and not b.is_resource \
					and not b.garrisoned and b.story_outcome == "" and not b.is_captive and b.hp > 0.0 \
					and a.position.distance_to(b.position) <= sample_r:
				n += 1
		if n > bestn:
			bestn = n
			best = a.position
	return best


## 可走的撤退点：朝「远离附近敌群质心」且「偏向聚义厅」的方向退 kite_dist；无敌则退向聚义厅。
## 用质心(而非最近敌)+回家偏置 → 被左右夹击时方向稳定，不会因「最近敌」左右翻转而原地左右横跳被打死。
func _retreat_point(u: SagaUnit, kite_dist: float) -> Vector2:
	var base := main_base(u.faction)
	var home: Vector2 = base.position if (base != null and is_instance_valid(base)) else u.position
	var c := _foe_centroid_within(u.position, maxf(300.0, u.aggro_range), u.faction)
	var dir: Vector2
	if c != Vector2.INF and u.position.distance_to(c) > 1.0:
		dir = (u.position - c).normalized()                 # 远离敌群质心
		var hd := home - u.position
		if hd.length() > 1.0:
			dir = (dir + hd.normalized()).normalized()       # 再朝家方向混合（别往敌后/地图角落撤）
	else:
		var hd2 := home - u.position
		dir = hd2.normalized() if hd2.length() > 1.0 else Vector2(-1, 0)
	var p := u.position + dir * kite_dist
	if not map.is_open_world(p):
		p = map.cell_to_world(map.nearest_open(map.world_to_cell(p)))
	return p


## 半径内敌方单位的位置质心（无则 INF）。用于撤退/走位取「敌群中心」，避免只盯最近敌而方向抖动。
func _foe_centroid_within(pos: Vector2, r: float, my_fac: int) -> Vector2:
	var sum := Vector2.ZERO
	var n := 0
	for v in units:
		if not is_instance_valid(v) or v.faction == my_fac or v.is_building or v.is_resource \
				or v.garrisoned or v.story_outcome != "" or v.is_captive or v.hp <= 0.0:
			continue
		if pos.distance_to(v.position) <= r:
			sum += v.position
			n += 1
	return (sum / float(n)) if n > 0 else Vector2.INF


## 抬手守卫的单次放招：就绪且未抬手且落点有效→放并返回 true（调用方据此 return）。非指向传 lp=自身位置。
func _ai_cast_slot(u: SagaUnit, slot: int, lp: Vector2, tgt: SagaUnit = null) -> bool:
	if u._cast_t > 0.0 or not u.slot_ready(slot) or lp == Vector2.INF:
		return false
	_begin_cast(u, slot, lp, tgt)
	return true


## 托管·压上进射程：敌超出自身索敌半径(站桩真空)时，攻击移动逼近到 want_dist 处再交战。
## 仅 ST_IDLE 时发(去抖)，避战/无敌不动。返回 true=已下令（调用方据此 return）。各脑最低优先级兜底。
func _ai_push_into_range(u: SagaUnit, foe_pos: Vector2, want_dist: float) -> bool:
	if foe_pos == Vector2.INF or u.stance == SagaUnit.STANCE_PASSIVE or u._state != SagaUnit.ST_IDLE:
		return false
	var d := u.position.distance_to(foe_pos)
	if d <= want_dist:
		return false
	_ai_move(u, u.position + (foe_pos - u.position).normalized() * (d - want_dist), true)
	return true


## 托管移动·去抖：目标点与上次几乎相同且已在对应移动态 → 不重发（免得每次决策都 find_path 重算、朝向来回抖）。
func _ai_move(u: SagaUnit, dest: Vector2, amove := false) -> void:
	if dest == Vector2.INF:
		return
	var moving := u._state == (SagaUnit.ST_AMOVE if amove else SagaUnit.ST_MOVE)
	if moving and u._ai_dest.distance_to(dest) <= 30.0:
		return
	u._ai_dest = dest
	if amove:
		u.order_amove(dest)
	else:
		u.order_move(dest)


## ── 宋江指挥用·己方态势小工具 ──
func _count_ally_heroes(fac: int) -> int:
	var c := 0
	for v in units:
		if is_instance_valid(v) and v.faction == fac and v.is_hero and v.hp > 0.0 and not v.is_building:
			c += 1
	return c


func _ally_hero_hurt(fac: int, thr: float) -> bool:
	for v in units:
		if is_instance_valid(v) and v.faction == fac and v.is_hero and v.hp > 0.0 and not v.is_building \
				and v.hp / v.max_hp < thr:
			return true
	return false


func _ally_hero_command_controlled(fac: int) -> bool:
	for v in units:
		if not (is_instance_valid(v) and v.faction == fac and v.is_hero and v.hp > 0.0 \
				and not v.is_building and not v.garrisoned and v.story_outcome == ""):
			continue
		if v._stun_t > 0.0 or v._root_t > 0.0 or v._silence_t > 0.0 or v.temp_speed < 1.0:
			return true
	return false


## 半径内是否有受伤的己方作战单位（troops_only=只看非英雄小兵——用于 R/Q 互斥判定）。
func _ally_hurt_within(pos: Vector2, r: float, fac: int, thr: float, troops_only := false) -> bool:
	for v in units:
		if not is_instance_valid(v) or v.faction != fac or v.is_building or v.is_resource \
				or v.garrisoned or v.story_outcome != "" or v.hp <= 0.0:
			continue
		if troops_only and v.is_hero:
			continue
		if v.hp / v.max_hp < thr and pos.distance_to(v.position) <= r:
			return true
	return false


func _ally_combat_count_within(pos: Vector2, r: float, fac: int) -> int:
	var c := 0
	for v in units:
		if not is_instance_valid(v) or v.faction != fac or v.is_building or v.is_resource \
				or v.garrisoned or v.story_outcome != "" or v.is_worker or v.hp <= 0.0:
			continue
		if pos.distance_to(v.position) <= r:
			c += 1
	return c


func _ally_combat_centroid(fac: int) -> Vector2:
	var sum := Vector2.ZERO
	var n := 0
	for v in units:
		if not is_instance_valid(v) or v.faction != fac or v.is_building or v.is_resource \
				or v.garrisoned or v.story_outcome != "" or v.is_worker or v.hp <= 0.0:
			continue
		sum += v.position
		n += 1
	if n == 0:
		return Vector2.INF
	return sum / float(n)


## 某名友军是否已经处于本阵营一面有效忠义旗的减伤范围内。
## 忠/义的减伤不叠加，托管若把第二点立刻砸在同一战团，只会让 UI 瞬间从 2/2 变 0/2。
func _active_banner_covers(pos: Vector2, fac: int) -> bool:
	for w in _wards:
		if String(w.get("mode", "")) != "banner" or int(w.get("ally", -1)) != fac \
				or float(w.get("t", 0.0)) <= 0.0:
			continue
		if Vector2(w.get("pos", Vector2.INF)).distance_to(pos) <= float(w.get("r", 0.0)):
			return true
	return false


## 宋江忠义旗落点：只在正在交战的己方作战单位中选点。优先覆盖尚未吃到忠义旗减伤的人，
## 再比较本旗总覆盖人数，最后才用敌军压力破平局。这样第二点会留给另一条受压战线；若所有
## 交战友军都已在旗内则返回 INF，等旧旗到期再补，不把两点无意义地叠在同一处。
## 返回具体友军脚下，避免落在几路部队质心的空地上；无有效战团返回 INF。
func _best_banner_pos(fac: int, banner_r: float, threat_r: float) -> Vector2:
	var allies: Array = []
	for v in units:
		if is_instance_valid(v) and v.faction == fac and v.hp > 0.0 and not v.is_building \
				and not v.is_resource and not v.is_worker and not v.garrisoned and v.story_outcome == "" and not v.is_captive:
			allies.append(v)
	var best := Vector2.INF
	var best_uncovered := -1
	var best_covered := -1
	var best_foes := -1
	for anchor in allies:
		var foes := _visible_foe_count_within(anchor.position, threat_r, fac)
		if foes <= 0:
			continue
		var covered := 0
		var uncovered := 0
		for friend in units_near(anchor.position, banner_r):
			if is_instance_valid(friend) and friend.faction == fac and friend.hp > 0.0 and not friend.is_building \
					and not friend.is_resource and not friend.is_worker and not friend.garrisoned and friend.story_outcome == "" \
					and anchor.position.distance_to(friend.position) <= banner_r:
				covered += 1
				if not _active_banner_covers(friend.position, fac):
					uncovered += 1
		if uncovered <= 0:
			continue
		if uncovered > best_uncovered \
				or (uncovered == best_uncovered and covered > best_covered) \
				or (uncovered == best_uncovered and covered == best_covered and foes > best_foes):
			best_uncovered = uncovered
			best_covered = covered
			best_foes = foes
			best = anchor.position
	return best


## 忠义旗托管只依据本阵营已掌握的敌情；玩家方绝不因阴影外敌军而提前插旗或顺带开视野。
func _visible_foe_count_within(pos: Vector2, r: float, fac: int) -> int:
	var n := 0
	for v in units_near(pos, r):
		if not (is_instance_valid(v) and v.faction != fac and v.hp > 0.0 and not v.is_building \
				and not v.is_resource and not v.is_worker and not v.garrisoned and v.story_outcome == "" and not v.is_captive \
				and pos.distance_to(v.position) <= r):
			continue
		if fog and fac == SagaUnit.FACTION_LIANG and not is_visible_world(v.position):
			continue
		n += 1
	return n


## 召唤物（虎/龙）：在施法者周围生成 count 个单位，按 copy_caster 或等级数组定血/攻；dur>0 则限时。
func _do_summon(caster: SagaUnit, eff: Dictionary, rank: int, contacts: Array = []) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	var skey := String(eff.get("unit", ""))
	var skind := String(eff.get("summon_kind", ""))
	# 真·分身：copy_caster 且种类是「幻象类」→ 用施法者自己的兵种 key 生成，于是分身长得就是英雄本人
	# （替代以往一律生成的猛虎/巨龙，彻底消除「召唤=老虎」的同质化）。
	var illusion := bool(eff.get("copy_caster", false)) and skind in ["image", "clone", "copy", "phantom", "rider", "double"]
	if illusion and caster != null and _defs.has(caster.key):
		skey = caster.key
	if skey == "" or not _defs.has(skey):
		return
	if outposts:
		var base_hp:float=caster.max_hp if eff.get("copy_caster",false) else float(_defs[skey].get("hp",100))
		if eff.get("copy_caster",false):
			base_hp*=float(_pick(eff.get("copy_hp_mult",eff.get("copy_mult",[1.])),rank))
		elif eff.has("hp"):base_hp=float(_pick(eff.hp,rank))
		if not is_finite(base_hp) or base_hp<=0.:return
	var n := clampi(int(eff.get("count",1)),1,SkillLimits.GROUP)
	if outposts and not bool(eff.get("replace_existing",false)):
		n=mini(n,SkillLimits.GROUP-_count_owned_summons(caster,skind))
		if n<=0:return
	if not entity_ids_available(n):
		_gameplay_rng_stop("ENTITY_SUMMON_CAPACITY")
		return
	var spawn_positions: Array[Vector2] = []
	for i in n:
		var ang := TAU * (float(i) / float(n)) + 0.6
		var dist:=34.0+8.0*float(n)
		if n>12:
			# A large optional group must not spawn beyond the map boundary.
			ang=TAU*(float(i%12)/12.)+.6+float(i/12)*.36
			dist=82.+26.*float(i/12)
		var off := Vector2(cos(ang), sin(ang))*dist
		var cell: Vector2i = map.nearest_open(map.world_to_cell(caster.position + off))
		if cell.x < 0:
			_gameplay_rng_stop("ENTITY_SUMMON_TERRAIN")
			return
		spawn_positions.append(map.cell_to_world(cell))
	# 武松虎等“场上只留一只”的召唤：仅替换同一英雄本人拥有、同种类的旧召唤，不误伤队友的虎。
	if bool(eff.get("replace_existing", false)):
		for old in units.duplicate():
			if _same_summoner(old,caster,skind):
				despawn_summon(old)
				if not _gameplay_rng_issue.is_empty(): return
	var dur := float(_pick(eff["dur_ranks"], rank)) if eff.has("dur_ranks") else float(eff.get("dur", 0.0))
	var cmult := float(_pick(eff["copy_mult"], rank)) if eff.has("copy_mult") else 1.0   # copy_caster 时按等级取本体血/攻的百分比
	var hp_mult := float(_pick(eff["copy_hp_mult"], rank)) if eff.has("copy_hp_mult") else cmult
	var atk_mult := float(_pick(eff["copy_atk_mult"], rank)) if eff.has("copy_atk_mult") else cmult
	for i in n:
		var pos: Vector2 = spawn_positions[i]
		var su := spawn_unit(skey, caster.faction, pos)
		if su == null:
			_gameplay_rng_stop("ENTITY_SUMMON_CREATION")
			return
		contacts.append({"at":su.position, "unit":su})
		su.is_summon = true
		su.summon_kind = skind
		if skind=="skeleton":
			su.is_cavalry=false
			su.is_ranged=true
			su.atk_range=float(eff.get("ranged_reach",185.))
			su.setup_def=su.setup_def.duplicate(true)
			su.setup_def.merge({"ranged":true,"range":su.atk_range,"proj_kind":"fireball","cavalry":false},true)
		if outposts and caster.faction==SagaUnit.FACTION_GUAN:su.summoner_entity=caster.entity_id
		if field_talents and caster.uses_hero_traits():su.summoner_entity=caster.entity_id
		if caster.encounter!=null:
			su.summoner_entity=caster.entity_id
			su.encounter=caster.encounter
		su.stat_owner_key = caster.key   # 驻守战的召唤物/幻象战绩归召唤英雄
		su.stat_ability_id = String(eff.get("_ability_id", ""))
		su.visual_scale = maxf(0.25, float(eff.get("visual_scale", 1.0)))
		if illusion:
			# 幻象：长得像英雄但不是英雄——不占英雄位、不放技能、不吃英雄增益；半透蓝影标识虚实
			su.is_hero = false
			su.ability = ""
			su.ability_slots.clear()
			su.modulate = Color(0.62, 0.78, 1.25, 0.82)
		if bool(eff.get("copy_caster", false)):
			su.max_hp = caster.max_hp * hp_mult
			su.hp = su.max_hp
			su.atk = caster.atk * atk_mult
			su._base_hp = su.max_hp
			su._base_atk = su.atk
		else:
			if eff.has("hp"):
				su.max_hp = float(_pick(eff["hp"], rank))
				su.hp = su.max_hp
			if eff.has("atk"):
				su.atk = float(_pick(eff["atk"], rank))
		if dur > 0.0:
			su._summon_ttl = dur
			su._status_spans["summon"] = dur
		su.set_stance(SagaUnit.STANCE_AGGRO)   # 召唤物默认进攻姿态：自己索敌（配合 _summon_hunt_pass 持续出击）
		var tp := _nearest_foe_pos(pos, caster.faction)
		if tp != Vector2.INF and pos.distance_to(tp) < 1200.0:
			su.order_amove(tp)
		if illusion:   # 镜分演出：竖向镜光 + 从本体飞来的残影点
			var sm := SplitMirrorFx.new()
			sm.position = pos
			sm.from_w = caster.position
			sm.col = Color("8fd3ff")
			fx_root.add_child(sm)
		else:
			var pf := AbilityFx.new()
			pf.position = pos
			pf.rad = su.radius * 2.4
			pf.col = Color("ffd24a") if skind == "dragon" else Color("e8a23c")
			fx_root.add_child(pf)


## 召唤物到期消散：消散小特效 + 走既有死亡清理。
func despawn_summon(u: SagaUnit) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	if not is_instance_valid(u):
		return
	var pf := AbilityFx.new()
	pf.position = u.position
	pf.rad = u.radius * 2.0
	pf.col = Color("ffd24a") if u.summon_kind == "dragon" else Color("cfe3ff")
	fx_root.add_child(pf)
	u._shield = 0.0
	u._shield_ability = ""
	u._shield_peak = 0.0
	u._shield_t = 0.0   # 消散不是受击；不能被友军临时护盾挡住，确保“重放替换旧虎”恒成立
	u.take_damage(u.hp + 1.0, null, false, true)
	if not _gameplay_rng_issue.is_empty(): return


## 黑雨 DOT（公孙胜 Q）：机制同地火，黑紫演出。
func _spawn_black_rain(center: Vector2, r: float, total: float, dur: float, caster: SagaUnit, foe: int,
		follow: SagaUnit = null, attack_slow := 1.0, attack_miss := 0.0, ability_id := "") -> void:
	_add_ground_dot(center, r, total, dur, caster, foe, follow, attack_slow, attack_miss, ability_id)
	var fx := BlackRainFx.new()
	fx.position = center
	fx.rad = r
	fx.life = dur
	fx.follow = follow   # 跟随施法者移动（以己为心的黑雨）
	fx.lite = _lite_fx
	fx_root.add_child(fx)
	if caster!=null and caster.encounter!=null:_ground_dots.back().storm_art=fx
	shake(2.0, center)


## 冰墙（公孙胜 W）：沿垂直于施法方向布一道墙，少量伤害+减速，并把墙线格子临时锁死阻挡寻路。
func ice_geometry(caster: SagaUnit, eff: Dictionary, rank: int, center: Vector2) -> Dictionary:
	var wdir := center - caster.position
	if wdir.length() < 1.0:
		wdir = Vector2(-1.0 if caster.face_left else 1.0, 0.0)
	wdir = wdir.normalized()
	var perp := Vector2(-wdir.y, wdir.x)
	var reach := clampf(caster.position.distance_to(center), 40.0, float(eff.get("range", 170.0)))
	var wc := caster.position + wdir * reach
	var wall_len := float(_pick(eff["len_ranks"], rank)) if eff.has("len_ranks") else float(eff.get("len", 130.0))
	var wall_dur := float(_pick(eff["dur_ranks"], rank)) if eff.has("dur_ranks") else float(eff.get("dur", 5.0))
	return {"center":wc,"dir":perp,"half_len":wall_len*.5,"duration":wall_dur}

# 预览和落冰共用同一份测算。实际落冰时，先结算伤害，再按当时仍然存活的单位重新测格。
func ice_cells(wc:Vector2,perp:Vector2,half_len:float)->Array:
	var cells: Array = []
	var step := float(GameMap.CELL) * 0.85
	var nseg := maxi(2, int(half_len * 2.0 / step))
	for i in range(-nseg / 2, nseg / 2 + 1):
		var wp := wc + perp * (float(i) * step)
		var cell := map.world_to_cell(wp)
		if cell not in cells and map.is_open_cell(cell) and not _cell_has_unit(wp):cells.append(cell)
	return cells

func _do_ice_wall(caster: SagaUnit, eff: Dictionary, sc: float, rank: int, center: Vector2, foe: int, col: Color, geometry:Dictionary={}, touched:Dictionary={}) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	var field := ice_geometry(caster,eff,rank,center) if geometry.is_empty() else geometry
	var wc:Vector2=field.center
	var perp:Vector2=field.dir
	var half_len:float=field.half_len
	var wall_dur:float=field.duration
	var dmg_base := float(_pick(eff["dmg_ranks"], rank)) if eff.has("dmg_ranks") else float(eff.get("dmg", 18.0))
	var dmg := dmg_base if eff.has("dmg_ranks") else dmg_base * sc
	for u in units.duplicate():
		if is_instance_valid(u) and u.faction == foe and u.hp > 0.0 and not u.garrisoned and u.story_outcome == "" and not u.is_resource \
				and _in_capsule(wc - perp * half_len, perp, half_len * 2.0, 24.0 + u.radius, u.position):
			if not geometry.is_empty():
				if touched.has(u.entity_id):continue
				touched[u.entity_id]=true
			u.take_damage(dmg, caster, false, false, String(eff.get("_ability_id", "")))
			if not _gameplay_rng_issue.is_empty(): return
			u.apply_slow(float(eff.get("slow", 0.45)), float(eff.get("slow_dur", 1.4)), String(eff.get("_ability_id", "")))
			spawn_impact(u.position, false, u)
	var cells:=ice_cells(wc,perp,half_len)
	for cell in cells:map.block_footprint(cell,0,true)
	if not cells.is_empty():
		_ice_walls.append({"cells": cells, "t": wall_dur, "center":wc, "dir":perp, "life":wall_dur, "tint":col})
	var ifx := IceWallFx.new()
	ifx.position = wc
	ifx.dir = perp
	ifx.half_len = half_len
	ifx.cells = cells.duplicate()
	ifx.life = wall_dur
	ifx.col = col
	if caster.encounter!=null and not cells.is_empty():
		_ice_walls.back().art=ifx
		_ice_walls.back().caster=caster
		_ice_walls.back().half=half_len
	fx_root.add_child(ifx)
	shake(2.5, wc)


## 公孙胜 E·百兽奔袭：兽群以施法瞬间公孙胜实际移速的指定倍率前进，沿途逐个结算。
## 每个敌人至多命中一次，统一沿奔袭方向推退，避免七张复用贴图被误算成七段伤害。
func _do_beast_stampede(caster: SagaUnit, eff: Dictionary, sc: float, rank: int, center: Vector2, foe: int, origin := Vector2.INF) -> int:
	if not origin.is_finite():origin=caster.position
	var dir := center - origin
	if dir.length() < 1.0:
		dir = Vector2(-1.0 if caster.face_left else 1.0, 0.0)
	dir = dir.normalized()
	var llen := float(eff.get("len", 320.0))
	var half_width := float(eff.get("width", 120.0)) * 0.5
	var dmg := float(_pick(eff["dmg_ranks"], rank)) if eff.has("dmg_ranks") else float(eff.get("dmg", 0.0)) * sc
	var push := float(_pick(eff["push_ranks"], rank)) if eff.has("push_ranks") else float(eff.get("push", 120.0))
	var travel_speed := maxf(caster.current_move_speed() * float(eff.get("proj_speed_mult", 1.5)), 1.0)
	_gong_lines.append({"kind": "beast", "origin": origin, "dir": dir, "length": llen,
		"traveled": 0.0, "speed": travel_speed, "half_width": half_width, "foe": foe,
		"caster": caster, "ability_id": String(eff.get("_ability_id", "")), "dmg": dmg,
		"push": push, "slow": float(eff.get("slow", 0.70)),
		"slow_dur": float(eff.get("slow_dur", 2.0)), "hit": {}})
	var bfx := BeastStampedeFx.new()
	bfx.position = origin
	bfx.dir = dir
	bfx.length = llen
	bfx.travel_speed = travel_speed
	bfx.width = half_width * 2.
	bfx.count = clampi(int(eff.get("beast_count", 7)),1,SkillLimits.GROUP)
	if caster.encounter!=null:_gong_lines.back().art=bfx
	fx_root.add_child(bfx)
	shake(4.0, origin + dir * llen * 0.5)
	return 0


func _cell_has_unit(wp: Vector2) -> bool:
	for u in units:
		if is_instance_valid(u) and not u.is_building and u.hp > 0.0 and wp.distance_to(u.position) < float(GameMap.CELL) * 0.6:
			return true
	return false


## 冰墙到期：解锁此前锁死的格子。
func _ice_wall_pass(delta: float) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	if _ice_walls.is_empty():
		return
	for w in _ice_walls:
		w["t"] = float(w["t"]) - delta
		if float(w["t"]) <= 0.0:
			for c in w["cells"]:
				map.block_footprint(c, 0, false)
	_ice_walls = _ice_walls.filter(func(w): return float(w["t"]) > 0.0)


## 仅登记地面 DOT 伤害区（无演出）：供 fire/黑雨/箭雨续伤等共用。
func _add_ground_dot(center: Vector2, r: float, total: float, dur: float, caster: SagaUnit, foe: int,
		follow: SagaUnit = null, attack_slow := 1.0, attack_miss := 0.0, ability_id := "") -> void:
	var tick := 0.5
	var ticks := maxi(1, int(round(dur / tick)))
	var dot := {
		"pos": center, "r": r, "foe": foe, "caster": caster, "follow": follow,
		"attack_slow": attack_slow, "attack_miss": attack_miss,
		"ability_id": ability_id, "t": dur, "span": dur, "tick_t": tick, "tick": tick, "per": total / float(ticks)}
	# 自订时长精确到毫秒。完整半秒照常跳伤，末段只收剩余时间的份额。
	# 保存本段长度和下次结算倒计时，读档后不会把残余不足半秒当整跳。
	if outposts and dur > 0.0:
		dot.per = total * tick / dur
		dot.slice_s = minf(tick, dur)
		dot.tick_t = dot.slice_s
	_ground_dots.append(dot)


func _spawn_ground_fire(center: Vector2, r: float, total: float, dur: float, caster: SagaUnit, foe: int,
		ability_id := "") -> void:
	_add_ground_dot(center, r, total, dur, caster, foe, null, 1.0, 0.0, ability_id)
	_ground_dots.back().ground_fire=true
	var fx = _add_ground_fire_visual(center, r, dur)
	if fx == null:
		return
	if caster!=null and caster.encounter!=null:_ground_dots.back().art=fx
	var ignite := FlameburstFx.new()   # 点燃瞬间一记火爆，叠在持续地火之上，起手更有冲击力
	ignite.position = center
	ignite.rad = r
	ignite.col = fx.col
	fx_root.add_child(ignite)
	shake(clampf(r / 18.0, 2.0, 4.0), center)


## 地面烈焰逐帧推进：到节拍跳伤区内敌人；区到期移除。
func _ground_dot_pass(delta: float) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	if _ground_dots.is_empty():
		return
	for d in _ground_dots:
		if float(d.t)<=0.:continue
		d["t"] = float(d["t"]) - delta
		d["tick_t"] = float(d["tick_t"]) - delta
		# 跟随型黑雨：区中心每帧跟到施法者脚下（以己为心随身移动）
		var fol = d.get("follow")
		var bound:=bool(d.get("single_target",false))
		if bound and (not is_instance_valid(fol) or fol.hp<=0. or fol.story_outcome!=""):
			d.t=0.
			continue
		if fol != null and is_instance_valid(fol) and fol.hp > 0.0:
			d["pos"] = fol.position
		# 容差 1e-6：t 与 tick_t 同步递减，在 DOT 到期那一帧 tick_t 常落在极小正 epsilon
		# （如 144Hz 下 +7.8e-15），用 <=0 会漏掉最后一跳 → 只结算 9/10 跳（117 而非 130）。
		# 固定步为 1/30 秒，同一帧最多跨过一个整跳和一个极短尾段。
		# 老存档没有 slice_s，沿用其原有每跳伤害和周期。
		for pulse in (2 if d.has("slice_s") else 1):
			if float(d["tick_t"]) > 1e-6:break
			var per := float(d["per"])
			if d.has("slice_s"):
				var left := float(d.t) - float(d.tick_t)
				per *= float(d.slice_s) / float(d.tick)
				if left <= 1e-6:
					d.t = 0.0
					d.tick_t = d.tick
				else:
					d.slice_s = minf(left, float(d.tick))
					d.tick_t = float(d.tick_t) + float(d.slice_s)
			else:
				d["tick_t"] = float(d["tick_t"]) + float(d["tick"])
			var src = d["caster"]   # 不加 :SagaUnit 类型注解——施法者已被释放时，对「类型变量」赋已释放实例会直接报错（在 is_instance_valid 之前）
			if not is_instance_valid(src):
				src = null
			var fpos: Vector2 = d["pos"]
			var fr: float = d["r"]
			var foe2: int = int(d["foe"])
			var attack_slow: float = float(d.get("attack_slow", 1.0))
			var attack_miss: float = float(d.get("attack_miss", 0.0))
			if bound:
				if not fol.garrisoned and fol.faction==foe2:
					fol.take_damage(per,src,false,false,String(d.get("ability_id","")),false,false,d.get("lingering",false))
					if not _gameplay_rng_issue.is_empty():return
				continue
			for u in units.duplicate():
				if is_instance_valid(u) and u.faction == foe2 and u.hp > 0.0 and not u.garrisoned and u.story_outcome == "" \
						and not u.is_resource and (Geometry2D.get_closest_point_to_segment(u.position,d.strip_a,d.strip_b).distance_to(u.position)<=fr if d.has("strip_a") else fpos.distance_to(u.position)<=fr):
					if d.has("rune_arc") and (fpos.distance_to(u.position)<fr*.48 or d.rune_arc.dot(u.position-fpos)<0.):continue
					if d.has("quiet") and fpos.distance_to(u.position)<d.quiet:continue
					if d.has("burn_gate") and is_instance_valid(src) and src.encounter!=null:
						var clock:int=src.encounter.glyphs.time
						if int(d.burn_gate.get(u.entity_id,-1))>clock:continue
						d.burn_gate[u.entity_id]=clock+roundi(float(d.tick)*30.)
					if attack_slow < 1.0:
						u.apply_attack_speed_slow(attack_slow, float(d["tick"]) + 0.12)
					if attack_miss > 0.0:
						u.apply_attack_miss_chance(attack_miss, float(d["tick"]) + 0.12)
					u.take_damage(per, src, false, false, String(d.get("ability_id", "")),false,false,d.get("lingering",false))
					if not _gameplay_rng_issue.is_empty(): return
	_ground_dots = _ground_dots.filter(func(d): return float(d["t"]) > 0.0)


## 花荣 R 敌将持续伤害：固定跟随单个目标，每秒按该目标当前最大生命结算一次，共 5 次。
## 与地面 DOT 分开，目标走出原位置也不会脱离；目标死亡/驻入建筑即停止。
func _hua_snipe_dot_pass(delta: float) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	if _hua_snipe_dots.is_empty():
		return
	for d in _hua_snipe_dots:
		var target = d.get("target")
		if target == null or not is_instance_valid(target) or target.hp <= 0.0 or target.garrisoned or target.story_outcome != "":
			d["t"] = 0.0
			continue
		d["t"] = float(d["t"]) - delta
		d["tick_t"] = float(d["tick_t"]) - delta
		var src = d.get("caster")
		if not is_instance_valid(src):
			src = null
		var guard := 0
		while float(d["tick_t"]) <= 1e-4 and int(d.get("ticks_left", 0)) > 0 and guard < 8:
			guard += 1
			d["tick_t"] = float(d["tick_t"]) + float(d["tick"])
			d["ticks_left"] = int(d["ticks_left"]) - 1
			target.take_damage(target.max_hp * float(d["pct"]), src, false, false,
				String(d.get("ability_id", "")),false,false,d.get("lingering",false))
			if not _gameplay_rng_issue.is_empty(): return
			if target.hp <= 0.0:
				break
	_hua_snipe_dots = _hua_snipe_dots.filter(func(d):
		return float(d["t"]) > 0.0 and int(d.get("ticks_left", 0)) > 0 \
				and d.get("target") != null and is_instance_valid(d.get("target")) and d.get("target").hp > 0.0)


## 林冲 W 的受击回调：仅 SagaUnit 判定到首次近身有效伤害后调用，保证远程擦伤不会浪费反刺。
func trigger_lin_guard(caster: SagaUnit, attacker: SagaUnit, rank: int) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	if caster == null or attacker == null or not is_instance_valid(caster) or not is_instance_valid(attacker) \
			or caster.hp <= 0.0 or attacker.hp <= 0.0 or caster.faction == attacker.faction:
		return
	var ad: Dictionary = _scaled_ability(_abilities.get("lin_sweep", {}), _hero_rb(caster), _hero_db(caster))
	var eff: Dictionary = ad.get("effect", {})
	var ri := clampi(rank, 1, 3)
	var dmg := float(_pick(eff.get("counter_dmg_ranks", [55.0, 80.0, 105.0]), ri))
	var stun := float(_pick(eff.get("counter_stun_ranks", [1.0, 1.3, 1.6]), ri))
	var dir := attacker.position - caster.position
	if dir.length() < 1.0:
		dir = Vector2(-1.0 if caster.face_left else 1.0, 0.0)
	dir = dir.normalized()
	var desired := attacker.position + dir * float(eff.get("counter_push", 70.0))
	if caster.encounter!=null:
		var rule=caster.encounter.glyphs.verses.get("lin_chong")
		if rule and rule.u==caster:desired=attacker.position+rule.counter_dir(dir)*float(eff.get("counter_push",70.))
	attacker.position = attacker.map.limit_displacement(attacker.position, desired, attacker.movement_profile,attacker.radius)
	attacker.apply_stun(stun)
	attacker.take_damage(dmg, caster, false, false, "lin_sweep")
	if not _gameplay_rng_issue.is_empty(): return
	play_effect.emit("counter",caster.position,{"caster":caster,"target":attacker.position})
	var fx := LinCounterFx.new()
	fx.position = caster.position
	fx.end_w = attacker.position
	fx.col = ad.get("color", Color("9fc8ff"))
	fx_root.add_child(fx)
	spawn_impact(attacker.position, true)
	shake(3.0, attacker.position)


## 林冲 E 层数提示：只在一名目标头顶短暂画 1~2 枚枪势，满层则画贯穿爆闪。
func spawn_lin_spear_stack(source: SagaUnit, target: SagaUnit, stacks: int, proc: bool) -> void:
	if source == null or target == null or not is_instance_valid(source) or not is_instance_valid(target):
		return
	play_effect.emit("spear_stack",source.position,{"caster":source,"victim":target,"target":target.position,"stacks":stacks,"proc":proc})
	var fx := LinSpearStackFx.new()
	fx.target = target
	fx.stacks = stacks
	fx.proc = proc
	fx_root.add_child(fx)
	if proc:
		shake(2.0, target.position)


## 点将只推进极小的活动记录表，不扫描全场。超时即失效，随后目标再死不会回血。
func _lin_duel_pass(delta: float) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	if _lin_duels.is_empty():
		return
	for d in _lin_duels:
		d["t"] = float(d["t"]) - delta
		var caster = d.get("caster")
		var target = d.get("target")
		if caster == null or target == null or not is_instance_valid(caster) or not is_instance_valid(target) \
				or caster.hp <= 0.0 or target.hp <= 0.0:
			d["t"] = 0.0
	_lin_duels = _lin_duels.filter(func(d): return float(d["t"]) > 0.0)


## 目标死亡事件结算点将：不看 killer，所以林冲助攻、队友补刀都能触发；点将已超时则记录不存在。
func _resolve_lin_duel_death(dead: SagaUnit) -> void:
	if dead == null or _lin_duels.is_empty():
		return
	for d in _lin_duels:
		if d.get("target") != dead or float(d.get("t", 0.0)) <= 0.0:
			continue
		var caster = d.get("caster")
		if caster != null and is_instance_valid(caster) and caster.hp > 0.0:
			caster.heal(caster.max_hp * float(d.get("heal_pct", 0.0)), caster)
			for i in range(mini(2, caster.slot_count())):   # 最终确认口径：点将目标阵亡同时刷新 Q/W。
				caster.ability_slots[i]["cd_t"] = 0.0
			caster.queue_redraw()
			var fx := LinDuelResolveFx.new()
			fx.position = caster.position
			fx_root.add_child(fx)
			if hud != null:
				hud.show_message(Localize.text("【豹子头·点将】敌将授首，林冲回复生命并刷新 Q/W"), 2.0)
		d["t"] = 0.0
	_lin_duels = _lin_duels.filter(func(d): return float(d["t"]) > 0.0)


# 技能 id → 招式特效主题。每个英雄技能都按招式归类放一段专属演出（火攻有火、落雷有电、
# 鼓舞金光、神行疾风、横扫刀光、拖人水花、蒙药毒雾、神箭破空、飞石…）。未列者退回通用冲击波。
const ABILITY_FX := {
	"gongsun_thunder": "thunder",
	"song_rally": "rally", "chao_rally": "rally",
	"dai_dash": "haste",
	"lin_charge": "charge", "lin_storm": "stomp",
	"liu_cleave": "slash", "li_berserk": "stomp", "li_whirl": "whirl", "li_rage": "blood",
	"luan_smash": "slash", "hu_whips": "slash", "xu_drill": "slash",
	"lu_sweep": "iron_staff", "wu_kick": "slash", "jiang_smash": "stomp", "shi_spear": "spear",
	"zhang_drag": "water", "bai_drug": "poison",
	"hua_rain": "arrow_rain", "hua_shot": "arrow_shot",
	"zhang_stone": "stone",
	# 技能改版：lin_thrust 长枪波 / li_charge 莽冲(复用 charge) / li_fury 暴走(复用 blood)。
	# 林冲回马枪/点将、花荣凌空闪、李逵回旋的主演出在 _do_ability 内直接生成，不走这里。
	"lin_thrust": "thrust", "li_charge": "charge", "li_fury": "blood",
	# 新英雄：公孙胜 / 武松。黑雨·冰墙·兽群·真龙线的主演出在 _do_ability 内直接生成。
	"wu_wine": "haste", "wu_blades": "whirl", "wu_drunkgod": "rally",
}


## 英雄专属技能演出：在通用冲击波之上叠一层「招式」动画。按技能主题分派。
func _spawn_hero_skill_fx(aid: String, caster: SagaUnit, center: Vector2, ad: Dictionary) -> void:
	var col: Color = ad.get("color", Color.WHITE)
	var rad: float = float(ad.get("radius", 90.0))
	if rad <= 1.0:
		rad = 90.0
	match String(ABILITY_FX.get(aid, "")):
		"arrow_rain":   # 箭雨：一根根箭从天而降覆盖 AoE
			var fx := ArrowRainFx.new()
			fx.life = float(ad.get("effect",{}).get("dot_dur",1.2))
			fx.position = center
			fx.rad = rad
			fx.col = col
			fx_root.add_child(fx)
		"arrow_big":   # 花荣 E·定身神箭：一根加粗破空大箭自花荣远程射向目标，命中留插地大箭 + 蓝色定身环
			var bfx := ArrowShotFx.new()
			bfx.position = caster.position + Vector2(0, -10)
			bfx.end_w = center
			bfx.big = true
			bfx.pin = true
			bfx.col = col
			fx_root.add_child(bfx)
			shake(3.0, center)
		"arrow_shot":   # 百步穿杨：一根大箭破空穿透射出
			var fx := ArrowShotFx.new()
			fx.position = caster.position + Vector2(0, -10)
			fx.end_w = center
			fx.col = col
			fx_root.add_child(fx)
			shake(2.5, center)
		"pin":   # 定身神箭：重箭钉入 + 地面尖桩定身笼 + 蓝色束缚环（与破空飞箭判然不同）
			var fx := PinFx.new()
			fx.position = center
			fx.rad = rad
			fx.col = col
			fx_root.add_child(fx)
			shake(2.0, center)
		"spear":   # 丈八蛇矛横扫：一杆长矛蜿蜒扫过（蛇形残影），异于通用横扫
			var fx := SpearSweepFx.new()
			fx.position = center
			fx.rad = rad
			fx.col = col
			fx_root.add_child(fx)
			shake(2.5, center)
		"thrust":   # 丈八·破阵突刺：一杆巨枪朝指向猛刺贯穿（直线长矛波）
			var fx := ThrustFx.new()
			fx.position = caster.position
			fx.end_w = center
			fx.col = col
			fx_root.add_child(fx)
			shake(3.0, caster.position)
		"stomp":   # 撼地踏（震晕控制）：地裂放射 + 尘环猛扩 + 碎石腾起
			var fx := StompFx.new()
			fx.position = center
			fx.rad = rad
			fx.col = col
			fx_root.add_child(fx)
			shake(6.0, center)
		"whirl":   # 黑旋风：多刃绕身高速旋扫
			var fx := WhirlFx.new()
			fx.position = center
			fx.rad = rad
			fx.col = col
			fx_root.add_child(fx)
		"blood":   # 嗜血狂斩：交叉血痕 + 血珠迸溅
			var fx := BloodFx.new()
			fx.position = center
			fx.rad = rad
			fx.col = col
			fx_root.add_child(fx)
		"charge":   # 豹影冲锋：朝面向猛扑的残影冲线 + 前缘新月
			var fx := ChargeFx.new()
			fx.position = caster.position
			fx.rad = rad
			fx.col = col
			fx.dir = -1.0 if caster.face_left else 1.0
			fx_root.add_child(fx)
			shake(3.0, caster.position)
		"thunder":   # 落雷：一道天雷劈下 + 电火花
			var fx := LightningFx.new()
			fx.position = center
			fx.rad = rad
			fx.col = col
			fx_root.add_child(fx)
			shake(4.0, center)
		"rally":   # 鼓舞：金光腾起 + 愈合十字
			var fx := RallyFx.new()
			fx.position = caster.position
			fx.rad = rad
			fx.col = col
			fx_root.add_child(fx)
		"haste":   # 神行：疾风纹向外扩散
			var fx := HasteFx.new()
			fx.position = caster.position
			fx.rad = rad
			fx.col = col
			fx_root.add_child(fx)
		"iron_staff":   # 鲁智深：浑铁禅杖横扫，不复用刀弧、枪尖或锤头
			var fx := IronStaffSweepFx.new()
			fx.position = center
			fx.rad = rad
			fx.col = col
			fx_root.add_child(fx)
			shake(3.0, center)
		"slash":   # 横扫：一道大刀光弧扫过 + 激波
			var fx := SlashArcFx.new()
			fx.position = center
			fx.rad = rad
			fx.col = col
			fx_root.add_child(fx)
		"water":   # 拖人：水柱炸开 + 涟漪
			var fx := WaterSplashFx.new()
			fx.position = center
			fx.rad = rad
			fx.col = col
			fx_root.add_child(fx)
		"poison":   # 蒙汗药：翻涌的毒雾
			var fx := PoisonCloudFx.new()
			fx.position = center
			fx.rad = rad
			fx.col = col
			fx_root.add_child(fx)
		"stone":   # 飞石：一记石子破空打去
			var fx := StoneFx.new()
			fx.position = caster.position + Vector2(0, -10)
			fx.end_w = center
			fx.col = col
			fx_root.add_child(fx)
			shake(2.0, center)


## ---------- 编队 ----------
# 一个单位可同属多个编队（Ctrl 重设该队 / Shift 并入该队，都不动其它队）——
# 例如全选 Ctrl1、再选一小队 Ctrl2，这一小队 1、2 两队都能调出。
# 角标并排显示其所属的全部队号（升序，见 _refresh_group_badges）。

func _assign_group(n: int) -> void:
	var members := selection.filter(func(u) -> bool:
		return is_instance_valid(u) and u.hp > 0.0 and not u.is_resource)
	if members.is_empty():
		_groups.erase(n)
		_refresh_group_badges()
		return
	_groups[n] = members.duplicate()
	_refresh_group_badges()
	hud.show_order_hint(Localize.format_text("编队 [%d]：%d 个单位", [n, members.size()]), 1.4)


func _add_to_group(n: int) -> void:
	var members := selection.filter(func(u) -> bool:
		return is_instance_valid(u) and u.hp > 0.0 and not u.is_resource)
	if members.is_empty():
		return
	# 并入 n 队（保留 n 队原有成员 + 新增选中；不动其它队 → 可同属多队）
	var combined: Array = []
	for u in _groups.get(n, []):
		if is_instance_valid(u) and u.hp > 0.0 and not combined.has(u):
			combined.append(u)
	var previous_size := combined.size()
	for u in members:
		if not combined.has(u):
			combined.append(u)
	_groups[n] = combined
	_refresh_group_badges()
	hud.show_order_hint(Localize.format_text("编队 [%d] +%d：共 %d 个单位", [n, combined.size() - previous_size, combined.size()]), 1.4)


func _refresh_group_badges() -> void:
	var badges := {}
	var keys := _groups.keys()
	keys.sort()
	for n in keys:
		for u in _groups[n]:
			if not is_instance_valid(u): continue
			if not badges.has(u):
				badges[u] = [n]
			elif badges[u].back() != n:
				badges[u].append(n)
	# 只重画队号实际变化的成员。整图重画会连未选中的建筑和场景物件一起刷新。
	for u in units:
		if not is_instance_valid(u) or (u.group_nums.is_empty() and not badges.has(u)): continue
		var next: Array = badges.get(u, [])
		if u.group_nums != next:
			u.group_nums = next
			u.queue_redraw()


func _recall_group(n: int) -> void:
	if not _groups.has(n):
		return
	var members: Array = _groups[n].filter(func(u) -> bool:
		return is_instance_valid(u) and u.hp > 0.0)
	if members.is_empty():
		_groups.erase(n)
		return
	_groups[n] = members
	_active = null   # 召回从默认子组开始，由 _set_selection 一次完成选区、命令栏与高亮刷新。
	_set_selection(members)
	var now := Time.get_ticks_msec()
	if _last_group_key == n and now - _last_group_time < 350:
		_center_on(selection)
	_last_group_key = n
	_last_group_time = now


func _center_on(members: Array) -> void:
	if members.is_empty(): return
	var c := Vector2.ZERO
	for u in members:
		c += u.position
	var destination:=c/float(members.size())
	if members.size()>1 and _desktop_picker() and viewport_bridge.has_method("party_center"):
		destination=viewport_bridge.party_center(members,destination,active_unit())
	camera.position = to_screen(destination)
	camera.hold_manual_view()
	camera.clamp_to_limits()


func select_single(u: SagaUnit, additive: bool) -> void:
	if not is_instance_valid(u) or u.hp <= 0.0:
		return
	var new_sel: Array
	if additive:
		new_sel = selection.duplicate()
		if new_sel.has(u):
			new_sel.erase(u)
		else:
			new_sel.append(u)
	else:
		new_sel = [u]
	_set_selection(new_sel)


func select_members(members: Array, additive: bool) -> void:
	var valid: Array = members.filter(func(u) -> bool:
		return is_instance_valid(u) and u.hp > 0.0 and not u.garrisoned and u.story_outcome == "")
	if valid.is_empty():
		return
	if not additive:
		_set_selection(valid)
		return
	var out := selection.duplicate()
	var all_selected := valid.all(func(u) -> bool: return out.has(u))
	for u in valid:
		if all_selected:
			out.erase(u)
		elif not out.has(u):
			out.append(u)
	_set_selection(out)


func select_same_in_selection(proto: SagaUnit) -> void:
	if not is_instance_valid(proto):
		return
	var arr: Array = selection.filter(func(u) -> bool:
		return is_instance_valid(u) and u.hp > 0.0 and u.key == proto.key and u.faction == proto.faction)
	if not arr.is_empty():
		_set_selection(arr)


## 查看敌方单位（只读）：清掉己方选区与命令卡，高亮该敌、面板显示其信息，但不可对其下令。
func _set_inspect(u: SagaUnit) -> void:
	cancel_armed()
	for s in selection:
		if is_instance_valid(s):
			s.set_selected(false)
	selection = []
	_active = null
	if _inspect_unit != null and is_instance_valid(_inspect_unit):
		_inspect_unit.set_inspected(false)
	_inspect_unit = u
	if u != null and is_instance_valid(u):
		u.set_inspected(true)
		Sfx.play("select")
	_update_sel_label()


func _set_selection(arr: Array) -> void:
	if _demolish_armed_t>0. and arr!=selection:
		_demolish_armed_t=0.
		_demolish_on.clear()
	if _inspect_unit != null and is_instance_valid(_inspect_unit):
		_inspect_unit.set_inspected(false)   # 选己方 → 退出敌方查看态
	_inspect_unit = null
	_worker_cat = ""   # 改选单位 → 命令卡回到根页（建筑/塔/陷阱/维修）
	for u in selection:
		if is_instance_valid(u):
			u.set_selected(false)
	# 中央过滤：驻军单位（藏在建筑里）一律不可选——覆盖框选/双击/编队召回等一切选取路径
	var valid: Array = arr.filter(func(u) -> bool: return is_instance_valid(u) and u.hp > 0.0 and not u.garrisoned and u.story_outcome == "")
	# 英雄排在普通单位前面：影响命令面板显示顺序、Tab 轮换顺序、以及「编队第一个」
	var heroes: Array = valid.filter(func(u) -> bool: return u.is_hero)
	var others: Array = valid.filter(func(u) -> bool: return not u.is_hero)
	var next_selection := heroes + others
	if selection != next_selection:
		_hold_move = null
		cancel_armed()
	selection = next_selection
	for u in selection:
		u.set_selected(true)
	if _active == null or not selection.has(_active):
		_active = _default_active()
	if _ability_armed != "" and _ability_caster != _active:
		_disarm_ability()
	if _item_armed != "" and _item_caster != _active:
		_disarm_item()
	if not selection.is_empty():
		Sfx.play("select")
	_update_sel_label()


func _update_sel_label() -> void:
	_refresh_active_highlight()
	hud.update_selection_panel(selection)


## 标记「活动单位」高亮：仅当编队多于一个单位时才标（单个时本就是它，无需区分）
func _refresh_active_highlight() -> void:
	var act := active_unit()
	var multi := selection.size() > 1
	for u in selection:
		if is_instance_valid(u):
			u.set_active(multi and u == act)


# 手动指令保护戳：至少保护 5 秒，并持续到整条指令链自然执行完；停止/据守则保持到下一条命令。
const MANUAL_ORDER_PROTECT := 5.0
var _mission_order_token_seq := 0
func _stamp_manual(arr: Array, queued := false) -> void:
	if level != null and level.has_method("cancel_ram_escort"):
		level.cancel_ram_escort(arr)
	for u in arr:
		if is_instance_valid(u):
			# 任何新玩家命令都先取消同一人物正在办理的任务；随后本命令正常接管。
			if not queued and mission != null:
				mission.on_player_order(u)
			if not queued:
				u.clear_mission_order_intent()
			u.manual_order_t = MANUAL_ORDER_PROTECT
			u.manual_order_active = true


## 复用随战局保存的单调序号。编队按命令分组，不随当前选区变化。
func _next_order_token() -> int:
	_mission_order_token_seq += 1
	if _mission_order_token_seq <= 0:
		_mission_order_token_seq = 1
	return _mission_order_token_seq


func _stamp_mission_move(arr: Array, target: Vector2) -> void:
	var token := _next_order_token()
	for u in arr:
		if is_instance_valid(u):
			u.stamp_mission_order_intent(target, token)


func _mark_order(p: Vector2, kind := "move", actor: SagaUnit = null) -> void:
	_click_fx_pos = p
	_click_fx_t = 0.5
	_click_fx_attack = kind == "attack" or kind == "amove"
	if overlay is Overlay:
		overlay.order_kind = kind
		overlay.order_actor = actor
		overlay.queue_redraw()
	if is_instance_valid(hud) and hud.minimap != null:
		hud.minimap.queue_redraw()


func order_feedback_color() -> Color:
	return _order_color("attack" if _click_fx_attack else (overlay.order_kind if overlay is Overlay else "move"))


func _order_color(kind: String) -> Color:
	match kind:
		"attack", "amove": return Color("ff8465")
		"patrol": return Color("6be2ec")
		"follow": return Color("ddaeff")
		"repair": return Color("ffe193")
	return Color("79ee99")


func _issue_order(p: Vector2, queued := false, allow_pennant := false, force_garrison := false, pixel := Vector2.INF) -> void:
	_issue_context_order(p, queued, allow_pennant, _resource_at(p), force_garrison, pixel)


func _issue_context_order(p: Vector2, queued: bool, allow_pennant: bool, resource: SagaUnit, force_garrison := false, pixel := Vector2.INF, exact:=false, hit:SagaUnit=null, steer:=false) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	if allow_pennant and not queued and mission != null and (touch_orders or (not _touch_mode and DesktopHost.supported)):
		var selected := _selected_movers()
		var task_target: Vector2 = mission.clicked_pennant_target(selected, p, pixel)
		if task_target != Vector2.INF:
			_mark_order(to_screen(task_target))
			_order_sound(queued)
			_stamp_manual(selected, false)
			_issue_pennant_order(selected, task_target)
			if hud != null and hud.has_method("notify_contextual_hint_completed"):
				hud.notify_contextual_hint_completed("pennant_dispatch")
			return
	# Check only after the mission marker, before a rally change, manual
	# stamp, movement receipt or hold-to-move controller can touch the queue.
	if exact and not hit and not valid_order_ground(pixel, to_logic(p)):
		return
	# 选工人右键工地可续建。桌面端的取消施工通过工地命令卡或拆除键处理，
	# 否则为空选或生产建筑设置集结点而右键，也可能误拆工地。
	var structure:=hit if hit and hit.is_building and not hit.is_resource and hit.faction==SagaUnit.FACTION_LIANG else null
	var con:SagaUnit=(structure if structure and structure.is_constructing else null) if exact else _constructing_building_at(p)
	if con != null:
		var movers_c := _selected_movers()
		var builders := movers_c.filter(func(u: SagaUnit) -> bool: return u.is_worker)
		if not builders.is_empty():
			# 工人续建：右键在建工地 → 派工人接着建。地基永不消失、任何工人都能续建（经典RTS式）。
			_stamp_manual(builders, queued)
			for w in builders:
				w.order_build(con, queued)
			_mark_order(p, "repair")
			_order_sound(queued)
			hud.show_order_hint(Localize.format_text("工人前去续建 %s", con.display_name), 1.2)
			return
		if movers_c.is_empty() and not DesktopHost.supported and not touch_orders:
			cancel_construction(con)
			return
		# 继续处理部队移动或生产建筑集结点。
	# 生产建筑：右键设集结点（rally）。设在资源上 → 记住该资源点(typed gather-point)，
	# 新练的工人会自动去采该类资源，采空后就近补位（经典RTS式 TC 集结到金矿）。
	var rallied := false
	for u in selection:
		if is_instance_valid(u) and u.is_building and not u.is_constructing and u.setup_def.has("produces"):
			u.rally = to_logic(p)
			u.has_rally = true
			if outposts:u.set_meta("manual_rally",true)
			u.rally_node = resource
			u.rally_kind = resource.res_kind if resource != null else ""
			rallied = true
	if rallied:
		_mark_order(p)
	var movers := _selected_movers()
	if movers.is_empty():
		if rallied: _order_sound(queued)
		return
	if not queued and level.has_method("try_ram_escort"):
		# The escort hook also has a planar fallback. Never let a ram near a
		# clicked enemy or on clear ground take over that order.
		var escorted: bool
		if exact and not _touch_mode:
			escorted = hit != null and level.try_ram_escort(self, p, movers, hit)
		else:
			escorted = level.try_ram_escort(self, p, movers)
		if escorted:
			_order_sound(queued)
			_mark_order(p)
			return
	_stamp_manual(movers, queued)
	# 受围时仍可维修或驻军，混选中的英雄只移动到建筑旁。
	var garr:SagaUnit
	if not exact:garr=_garrisonable_at(p)
	elif structure and not structure.is_constructing and structure.garrison_cap>structure.passengers.size():garr=structure
	if garr != null and movers.any(func(u: SagaUnit) -> bool: return not u.is_hero):
		var space: int = garr.garrison_cap - garr.passengers.size()
		var sent := 0
		var repaired := false
		var glp := to_logic(p)
		for u: SagaUnit in movers:
			if _garrison_action(garr, u.is_worker, force_garrison) == "repair":
				u.order_repair(garr, queued)
				repaired = true
			elif not u.is_hero and sent < space:
				u.order_garrison(garr, queued)
				sent += 1
			else:
				u.order_move(glp, queued)
		_order_sound(queued)
		_mark_order(p, "repair" if repaired else "move")
		if repaired:
			hud.show_order_hint(Localize.format_text("工人前去修缮 %s", garr.display_name), 1.3)
		elif sent > 0:
			hud.show_order_hint(Localize.format_text("驻入 %s（%d 人）", [garr.display_name, sent]), 1.2)
		return
	var enemy:SagaUnit=(hit if hit and not hit.is_resource and hit.faction==SagaUnit.FACTION_GUAN and hit.story_outcome=="" else null) if exact else _enemy_at(p)
	# A loaded cart's fallback relay flag can share its tile. Preserve the
	# ordinary manual task path when the click lands on that cart's own flag.
	if enemy != null and enemy.key == "treasure_cart" and not queued and mission != null \
			and level.has_method("is_loaded_relay_click") and level.is_loaded_relay_click(self,enemy,to_logic(p)):
		enemy = null
	if enemy != null:
		if mission != null and mission.actions.has("zhu_rts_inside") and not mission.actions["zhu_rts_inside"].done \
				and is_instance_valid(enemy) and enemy.display_name == "祝家庄偏门" \
				and movers.any(func(u: SagaUnit) -> bool: return u.is_hero) \
				and not movers.any(func(u: SagaUnit) -> bool: return String(u.key).begins_with("siege")):
			var contact_world: Vector2 = map.cell_to_world(mission.actions["zhu_rts_inside"].cell)
			_order_sound(queued)
			_mark_order(to_screen(contact_world))
			msg(Localize.text("正在前往偏门前接应内应孙立/孙新，切勿强攻偏门！"), 3.0)
			for u in movers:
				u.order_move(contact_world, queued)
			if not queued:
				_stamp_mission_move(movers, contact_world)
			return
		_order_sound(queued, "attack_order")
		_mark_order(p, "attack", enemy)
		for u in movers:
			u.order_attack(enemy, queued, true)
		return
	var rep:SagaUnit=(structure if structure and not structure.is_constructing and structure.hp<structure.max_hp else null) if exact else _damaged_building_at(p)
	# 普通右键只在明确点中友军身体时跟随。旗帜、救援、工地、资源和建筑仍走原来的交互。
	if allow_pennant and not _touch_mode and rep == null and resource == null and con == null and garr == null:
		var leader := _context_follow_target(movers, p, exact, hit, pixel)
		if leader != null:
			_order_sound(queued, "follow")
			_mark_order(p, "follow", leader if exact else null)
			_follow_order(movers, leader, queued)
			return
	_order_sound(queued)
	_mark_order(p, "repair" if rep != null and resource == null and _selection_has_worker() else "move")
	var goal := to_logic(p)
	# 点队伍内部的空地是收拢指令。资源、工地、旗标与人物的交互仍有优先权。
	var gather := not queued and not rallied and hit == null and resource == null and rep == null \
			and con == null and garr == null and not force_garrison
	if steer and not rallied and movers == selection and Rect2(Vector2.ZERO, Vector2(map.w, map.h) * GameMap.CELL).has_point(goal):
		_hold_move = HoldMove.new(pixel, movers, goal)
		_issue_ground_order(movers, goal, false, null, null, true, _hold_move.slots, gather)
		if _hold_move: _hold_move.remember()
	else:
		_issue_ground_order(movers, goal, queued, resource, rep, true, null, gather)


func _issue_pennant_order(movers: Array, site: Vector2) -> void:
	_issue_ground_order(movers, site, false, null, null, true, null, false, true)


func _issue_ground_order(movers: Array, lp: Vector2, queued: bool, node: SagaUnit, rep: SagaUnit,
		interact := true, held = null, gather := false, explicit_site := false) -> void:
	var ground_movers := movers
	if node != null or rep != null:
		ground_movers = movers.filter(func(u: SagaUnit) -> bool: return not u.is_worker)
	var task_move: Dictionary = {}
	if interact and not queued and mission != null:
		var site: String = mission._nearest_clicked_action(lp)
		if not explicit_site and mission.needs_explicit_order(site):
			interact = false
		elif not site.is_empty():
			task_move = mission.prepare_manual_move(ground_movers, lp, site)
	var targets := _formation_targets(ground_movers, lp, 30.0, queued, held, gather and task_move.is_empty())
	if not task_move.is_empty():
		_hold_move = null
		targets[ground_movers.find(task_move.actor)] = task_move.target
	var move_cap := _group_speed_cap(ground_movers)
	var march_id := _next_order_token() if ground_movers.size() > 1 else 0
	var repaired := false
	var next_slot := 0
	for u: SagaUnit in movers:
		if node != null and u.is_worker:
			u.order_gather(node, queued)        # 工人采集
		elif rep != null and u.is_worker:
			u.order_repair(rep, queued)         # 工人修理受损建筑
			repaired = true
		else:
			u.order_move(targets[next_slot], queued, move_cap, march_id)
			next_slot += 1
	# 任务系统只认一次非排队、实际解析为“移动”的右键及其原始点击点。
	# 林地任务标记可能压着树木，但英雄右键树木仍解析为移动；工人采集、
	# 攻击、修理、驻扎、A/S/H/P 均只有通用手动保护，不携带剧情交互意图。
	if interact and not queued and not ground_movers.is_empty():
		_stamp_mission_move(ground_movers, lp)
	if repaired:
		hud.show_order_hint(Localize.format_text("工人前去修缮 %s", rep.display_name), 1.3)


## 武装维修落点：点己方建筑 → 选区里的工人前去修缮（受损才修；完好则提示）。
func _order_repair_at(p: Vector2, queued := false, exact:=false, hit:SagaUnit=null) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	var workers: Array = selection.filter(func(u: SagaUnit) -> bool:
		return is_instance_valid(u) and u.is_worker and u.faction == SagaUnit.FACTION_LIANG and u.hp > 0.0)
	if workers.is_empty():
		msg(Localize.text("没有可派遣的工人"), 1.2)
		return
	var rep:SagaUnit
	if not exact:rep=_damaged_building_at(p)
	elif hit and hit.is_building and not hit.is_constructing and hit.hp<hit.max_hp:rep=hit
	if rep == null:
		# 也许点到的是完好的己方建筑 → 明确告知无需修缮，而不是静默无反应
		var whole:SagaUnit=(hit if hit and hit.is_building and not hit.is_constructing else null) if exact else _friendly_building_at(p)
		if whole != null:
			msg(Localize.format_text("%s 完好无损，无需修缮", whole.display_name), 1.3)
		else:
			msg(Localize.text("请点选要修缮的己方建筑"), 1.3)
		return
	_stamp_manual(workers, queued)
	for u in workers:
		u.order_repair(rep, queued)
	_mark_order(p, "repair")
	_order_sound(queued)
	hud.show_order_hint(Localize.format_text("工人前去修缮 %s", rep.display_name), 1.3)


## 屏幕点下处是否为己方非资源建筑（完好或受损都算；用于维修反馈区分）
func _friendly_building_at(p: Vector2, include_sites := false) -> SagaUnit:
	var best: SagaUnit = null
	var bd := INF
	for u in units:
		if not is_instance_valid(u) or u.faction != SagaUnit.FACTION_LIANG or not u.is_building \
				or u.is_resource or (u.is_constructing and not include_sites) or u.hp <= 0.0:
			continue
		var d: float = to_screen(u.position).distance_to(p)
		if d <= _bld_click_r(u) and d < bd:
			bd = d
			best = u
	return best


func _order_amove_at(p: Vector2, queued := false, exact := false, hit: SagaUnit = null) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	var movers := _selected_movers()
	if movers.is_empty():
		return
	var enemy := _armed_unit_at(p, "enemy", exact, hit)
	_mark_order(p, "attack" if exact and enemy else "amove", enemy if exact else null)
	_order_sound(queued, "attack_order")
	_stamp_manual(movers, queued)
	if enemy != null:
		for u in movers:
			u.order_attack(enemy, queued, true)   # A+点单位是明确集火，不降级成地面阵型落点
		return
	var lp := to_logic(p)
	var targets := _formation_targets(movers, lp, 30.0, queued)
	var move_cap := _group_speed_cap(movers)
	var march_id := _next_order_token() if movers.size() > 1 else 0
	for i in range(movers.size()):
		movers[i].order_amove(targets[i], queued, move_cap, march_id)


## S：停止/原地待命——清空选中单位的指令、就地驻守
func _order_stop() -> void:
	if not _gameplay_rng_issue.is_empty(): return
	cancel_armed()
	var movers := _selected_movers()
	if movers.is_empty():
		if not outposts:return
		var cleared:=false
		for building in selection:
			if not is_instance_valid(building) or building.faction!=SagaUnit.FACTION_LIANG \
					or not building.is_building or not building.get_meta("manual_rally",false):continue
			building.remove_meta("manual_rally")
			building.has_rally=false
			building.rally=Vector2.ZERO
			building.rally_node=null
			building.rally_kind=""
			cleared=true
		if cleared:
			Sfx.play("stop")
			hud.show_order_hint(Localize.text("已撤销手动集结点"),1.4)
		return
	_click_fx_t = 0.0
	_stamp_manual(movers)
	for u in movers:
		u.order_stop(true)
	Sfx.play("stop")
	hud.show_order_hint(Localize.text("原地待命"), 1.2)


## H：原地据守——停止当前命令并切到据守姿态，只攻击进入射程的敌人。
func _order_hold_position() -> void:
	if not _gameplay_rng_issue.is_empty(): return
	cancel_armed()
	var movers := field_recipients("hold")
	if movers.is_empty():
		return
	_click_fx_t = 0.0
	_stamp_manual(movers)
	for u in movers:
		u.order_hold_position()
	Sfx.play("hold")
	hud.show_order_hint(Localize.text("原地据守"), 1.2)
	_refresh_active_highlight()


## P：巡逻——选中的战斗单位在「当前位置 ↔ 鼠标点」间往返，沿途攻击移动迎敌
func _order_patrol_at(p: Vector2, queued := false) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	var movers := field_recipients("patrol")
	if movers.is_empty():
		return
	_mark_order(p, "patrol")
	_order_sound(queued, "patrol")
	var lp := to_logic(p)
	var targets := _formation_targets(movers, lp, 30.0, queued)
	_stamp_manual(movers, queued)
	var move_cap := _group_speed_cap(movers)
	var march_id := _next_order_token() if movers.size() > 1 else 0
	for i in range(movers.size()):
		movers[i].order_patrol(targets[i], queued, move_cap, march_id)
	hud.show_order_hint(Localize.text("巡逻"), 1.2)


## G：循环切换选中战斗单位的作战姿态（进攻 → 守备 → 据守）
func _cycle_stance() -> void:
	if not _gameplay_rng_issue.is_empty(): return
	var movers := _selected_movers().filter(func(u): return not u.is_worker)
	if movers.is_empty():
		return
	# 以「活动单位」当前姿态为基准循环，整组统一
	var base: int = active_unit().stance if active_unit() != null else movers[0].stance
	var nxt := (base + 1) % 4
	for u in movers:
		u.set_stance(nxt)
	var names := [Localize.text("进攻（追击索敌）"), Localize.text("守备（守阵地·短追）"), Localize.text("据守（原地·只打近敌）"), Localize.text("避战（不索敌·不还手）")]
	Sfx.play("click")
	hud.show_order_hint(Localize.text("姿态：") + names[nxt], 1.6)
	_refresh_active_highlight()


## 屏幕点下的资源点（金矿/林木）。命中区匹配「直立精灵」的实际绘制范围
## （见 unit._draw_resource_node：尺寸 s=radius*3.4，纵向 [-0.84s,+0.16s]，居原点上方），
## 否则只点到脚下那一小圈、点不到矿/树的图（树尤甚），鼠标也不会切到采集光标。
func _resource_at(p: Vector2) -> SagaUnit:
	var best: SagaUnit = null
	var bd := INF
	for u in units:
		if not (is_instance_valid(u) and u.is_resource and u.res_left > 0.0):
			continue
		if DesktopHost.supported and fog and not is_explored_world(u.position):
			continue
		var o := to_screen(u.position)
		var s: float = u.radius * 3.4
		var dx: float = absf(p.x - o.x)
		var dy: float = p.y - o.y                      # 屏幕向下为正；精灵主要在原点上方（dy<0）
		if dx <= s * 0.44 + 4.0 and dy >= -s * 0.82 and dy <= s * 0.16 + 4.0:
			var d: float = Vector2(dx, dy + s * 0.34).length()   # 离精灵视觉中心的距离
			if d < bd:
				bd = d
				best = u
	return best


## 队伍命令和底栏计数共用同一筛选。跟随还要等玩家选定领队后才能排除领队本人。
func field_recipients(order: String) -> Array:
	var movers := _selected_movers()
	if order in ["hold", "patrol"]:
		return movers.filter(func(u: SagaUnit) -> bool: return not u.is_worker)
	return movers


func _selected_movers() -> Array:
	return selection.filter(func(u) -> bool: return is_instance_valid(u) and u.hp > 0.0 and not u.is_building and not u.garrisoned and u.story_outcome == "")


func _formation_targets(movers: Array, dest: Vector2, spacing := 30.0, queued := false, held = null, gather := false) -> Array:
	return preload("res://chronicle/core/formation_slots.gd").targets(map, movers, dest, spacing, queued, Settings.formation_mode, held, gather)


func _group_speed_cap(movers: Array) -> float:
	if movers.size() <= 1:
		return 0.0
	var slow := INF
	for u: SagaUnit in movers:
		slow = minf(slow, u.current_move_speed())
	return slow


## 仅刷新仍在执行同一道行军令的成员。独立剧情限速、追击与未执行的队列均不参与。
func _refresh_march_speeds() -> void:
	var slowest := {}
	var moving: Array[SagaUnit] = []
	for u: SagaUnit in units:
		if u._march_id <= 0 or u.hp <= 0.0 or u.garrisoned or u.story_outcome != "":
			continue
		if u._state != SagaUnit.ST_MOVE and u._state != SagaUnit.ST_AMOVE:
			continue
		var speed := u.current_move_speed()
		slowest[u._march_id] = minf(speed, slowest.get(u._march_id, INF))
		moving.append(u)
	for u in moving:
		u._group_cap = slowest[u._march_id]


## 显式应用一次固定限速，供独立脚本与回归用例使用。
func _apply_group_cap(movers: Array) -> void:
	if movers.size() <= 1:
		if movers.size() == 1:
			movers[0]._group_cap = 0.0
		return
	var slow := _group_speed_cap(movers)
	for u in movers:
		u._group_cap = slow


## 立绘脚底是地图锚点。框选只取脚底与躯干中心，点选额外接受两者之间的身体。
func _torso_height(u: SagaUnit) -> float:
	if u.is_building or u.is_resource or u.is_objective or u.movement_profile == "water":
		return 0.0
	return u.radius * clampf(1.45 * u.visual_scale, 1.1, 1.8)


func _pick_score(u: SagaUnit, p: Vector2, tolerance: float) -> float:
	var offset := p - to_screen(u.position)
	var reach := u.radius + tolerance
	if absf(offset.x) > reach or offset.y > reach:
		return INF
	var feet_d2 := offset.length_squared()
	var h := _torso_height(u)
	var dy := offset.y + clampf(-offset.y, 0.0, h)
	var body_d2 := offset.x * offset.x + dy * dy
	var body_reach := u.radius + tolerance * 0.5
	if feet_d2 > reach * reach and body_d2 > body_reach * body_reach:
		return INF
	# 单位重叠时，身体命中优先于外围容差。中轴重叠时优先靠近点击处的脚底。
	var score := body_d2 + feet_d2 * 0.01
	return -1.0 / (1.0 + score) if body_d2 <= u.radius * u.radius else score


func _enemy_at(p: Vector2) -> SagaUnit:
	var best: SagaUnit = null
	var best_d := INF
	var tolerance := _click_tol(12.0)
	for u in units:
		if u.faction != SagaUnit.FACTION_GUAN or u.hp <= 0.0 or u.garrisoned or u.story_outcome != "" or u._invis_t > 0.0:
			continue
		# 迷雾里的敌人（含只剩记忆轮廓的建筑）不可交互；可攻击地面去探，但不能锁实时目标。
		if fog and not is_visible_world(u.position):
			continue
		var d := _pick_score(u, p, tolerance)
		if d < best_d:
			best = u
			best_d = d
	return best


func _unit_at(p: Vector2) -> SagaUnit:
	var best: SagaUnit = null
	var best_d := INF
	var tolerance := _click_tol(10.0)
	for u in units:
		if u.faction != SagaUnit.FACTION_LIANG or u.hp <= 0.0 or u.is_building or u.garrisoned or u.story_outcome != "":
			continue
		var d := _pick_score(u, p, tolerance)
		if d < best_d:
			best = u
			best_d = d
	return best


## 屏幕点下「己方受损建筑」（修理目标）
func _damaged_building_at(p: Vector2) -> SagaUnit:
	var best: SagaUnit = null
	var bd := INF
	for u in units:
		if not is_instance_valid(u) or u.faction != SagaUnit.FACTION_LIANG or not u.is_building \
				or u.is_resource or u.is_constructing or u.hp <= 0.0 or u.hp >= u.max_hp:
			continue
		var d: float = to_screen(u.position).distance_to(p)
		if d <= _bld_click_r(u) and d < bd:
			bd = d
			best = u
	return best


## 右键点中的己方工地，可派工人续建。
func _constructing_building_at(p: Vector2) -> SagaUnit:
	var best: SagaUnit = null
	var bd := INF
	for u in units:
		if not is_instance_valid(u) or u.faction != SagaUnit.FACTION_LIANG or not u.is_constructing or u.hp <= 0.0:
			continue
		var d: float = to_screen(u.position).distance_to(p)
		if d <= u.radius + 10.0 and d < bd:
			bd = d
			best = u
	return best


## 取消建造：退还全额资源、解除占地封路、停下建造工人、移除工地
func cancel_construction(bld: SagaUnit) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	if bld == null or not is_instance_valid(bld) or not bld.is_constructing:
		return
	var d: Dictionary = _defs.get(bld.key, {})
	add_resources(int(d.get("cost_gold", 0)), int(d.get("cost_wood", 0)))
	unregister_building_footprint(bld)
	bld.is_constructing = false
	for u: SagaUnit in units:
		if not is_instance_valid(u) or not u.is_worker:
			continue
		if u._build_site == bld:
			u._build_site = null
		for index in range(u._queue.size() - 1, -1, -1):
			var order: Dictionary = u._queue[index]
			if order.get("kind") == "build" and is_same(order.get("target"), bld):
				u._queue.remove_at(index)
	if selection.has(bld):
		var ns := selection.duplicate()
		ns.erase(bld)
		_set_selection(ns)
	units.erase(bld)
	bld.queue_free()
	msg(Localize.format_text("已取消建造 %s（资源已退还）", String(d.get("name", bld.key))), 1.5)
	Sfx.play("cant")


## 驻军变化（进/出/弹出）：刷新命令卡与面板，让驻军数/出击按钮即时更新
func on_garrison_changed(_bld: SagaUnit) -> void:
	# 进驻的单位从选区里移除（已藏进建筑，不该再显示在编队栏）
	if not selection.is_empty():
		var keep: Array = selection.filter(func(u: SagaUnit) -> bool:
			return is_instance_valid(u) and not u.garrisoned and u.story_outcome == "")
		if keep.size() != selection.size():
			_set_selection(keep)
			return
	if hud != null:
		hud.refresh_command()
		_update_sel_label()


## 单个英雄出击：从所驻建筑弹出并选中居中（英雄快切栏点驻军英雄=出击）
func sortie_unit(u: SagaUnit) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	if u == null or not is_instance_valid(u) or not u.garrisoned or u.story_outcome != "":
		return
	var bld := u.garrison_holder
	u.leave_garrison()
	if not _gameplay_rng_issue.is_empty(): return
	if u.garrisoned:
		msg(Localize.text("出口被堵，驻军暂留。"),2.)
		return
	Sfx.play("order")
	msg(Localize.format_text("%s 出击！", u.display_name), 1.2)
	if bld != null and is_instance_valid(bld):
		on_garrison_changed(bld)
	focus_unit(u)


## 出击：把建筑里的驻军全部弹出
func ungarrison(bld: SagaUnit) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	if bld == null or not is_instance_valid(bld):
		return
	for pg in bld.passengers.duplicate():
		if is_instance_valid(pg):
			pg.leave_garrison()
			if not _gameplay_rng_issue.is_empty(): return
	if outposts and bld.passengers.any(func(guard):return is_instance_valid(guard) and guard.garrisoned and guard.garrison_holder==bld):
		msg(Localize.text("出口被堵，驻军暂留。"),2.)
		on_garrison_changed(bld)
		return
	bld.passengers.clear()
	Sfx.play("order")
	msg(Localize.text("驻军出击！"), 1.2)
	on_garrison_changed(bld)


## 屏幕点下「可驻军的己方建筑」（有空位才返回）
func _garrisonable_at(p: Vector2) -> SagaUnit:
	for u in units:
		if not (is_instance_valid(u) and u.faction == SagaUnit.FACTION_LIANG and u.is_building \
				and u.garrison_cap > 0 and not u.is_constructing and u.hp > 0.0):
			continue
		if u.passengers.size() >= u.garrison_cap:
			continue
		if to_screen(u.position).distance_to(p) <= _bld_click_r(u):
			return u
	return null


## 拆除（经典RTS式 Delete）：删除选中的己方单位/建筑。建筑/地基立即释放占地以防卡位；不退资源。
## 在建工地按「取消建造」退资源走 cancel_construction；已成型建筑/单位则直接销毁。
func delete_selected(skip_confirm := false) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	if selection.is_empty():
		return
	var doomed: Array = selection.filter(func(u: SagaUnit) -> bool:
		return is_instance_valid(u) and u.faction == SagaUnit.FACTION_LIANG and not u.is_resource and u.hp > 0.0)
	if doomed.is_empty():
		return
	# 拆「已成型建筑」需二次确认，防误删基地（纯单位/在建工地立即拆）。Shift 跳过确认。
	var solid_blds: int = doomed.filter(func(u: SagaUnit) -> bool:
		return u.is_building and not u.is_constructing).size()
	var current:Array[int]=[]
	if solid_blds>0 and not skip_confirm:
		for u in doomed:current.append(u.entity_id)
		current.sort()
		if _demolish_armed_t<=0. or _demolish_on!=current:
			_demolish_armed_t=2.5
			_demolish_on=current
			var shortcut:=Settings.key_label("demolish")
			if outposts and level.hall in doomed:
				msg(Localize.format_text("拆除忠义堂将立即战败。再点拆除或按 %s 确认。",shortcut,false),2.5)
			else:
				msg(Localize.format_text("再点拆除或按 %s 确认拆除 %d 座建筑。按住 Shift 跳过确认。",[shortcut,solid_blds],false),2.5)
			Sfx.play("click")
			return
	_demolish_armed_t=0.
	_demolish_on.clear()
	var n := 0
	for u in doomed:
		if u.is_constructing:
			cancel_construction(u)   # 在建工地：退资源 + 释放占地
		else:
			_demolish(u)
			if not _gameplay_rng_issue.is_empty(): return
		n += 1
	_set_selection([])
	Sfx.play("cant")
	msg(Localize.format_text("已拆除 %d 个目标", n), 1.2)


## 销毁单个已成型目标：释放占地、清理工人引用、扣回人口、留血渍、移除节点
func _demolish(u: SagaUnit) -> void:
	if not _gameplay_rng_issue.is_empty(): return
	if not is_instance_valid(u):
		return
	if u.is_building:
		# 拆除带驻军的建筑前，把驻军全部弹出（否则它们会卡在已删建筑里：隐身、无敌、永久失联）
		# 只在四周封死时才先拆地基给驻军腾出空间，正常撤离保留原落点。
		if outposts and not u.passengers.is_empty() and preload("res://chronicle/defense/evacuation_gate.gd").sealed(u):
			unregister_building_footprint(u)
		if not u.passengers.is_empty():
			for pg in u.passengers.duplicate():
				if is_instance_valid(pg):
					pg.leave_garrison()
					if not _gameplay_rng_issue.is_empty(): return
			u.passengers.clear()
		unregister_building_footprint(u)
		var pp := int(u.setup_def.get("provides_pop", 0))
		if pp > 0:
			pop_cap = maxi(0, pop_cap - pp)
		for w in units:
			if is_instance_valid(w) and w._build_site == u:
				w._build_site = null
	if outposts and u.is_building:
		u.hp=0.
		if u.has_meta("liangshan_gate_id"):level.on_unit_died(self,u)
	var mark := FadingMark.new()
	mark.position = u.position
	fx_root.add_child(mark)
	units.erase(u)
	u.queue_free()


## ---------- 自检 / 截图（headless） ----------

## 驻守战英雄战绩自检（COMBAT_STATS_TEST=1 + SKIRMISH=1）：验证减伤后的实际伤害、
## 护盾、overkill 截断、召唤物归属、击杀/有效治疗归属、数字缩写和头像右侧三行布局。
class Overlay extends Node2D:
	var b
	var order_kind:="move"
	var order_actor: SagaUnit
	var pointer:=Vector2.INF
	var pointer_actor: SagaUnit
	var hover_unit:SagaUnit
class TimedFx extends Node2D:
	var medium:String="TimedFx"
	var dur := 1.0
	var t := 1.0

	func _physics_process(delta: float) -> void:
		t -= delta
		if t <= 0.0:
			queue_free()
		queue_redraw()


## 施恩贴身枪棒短促尘迹；没有独立飞行兵器、光环或扩散伤害域。
class StaffMotionFx extends TimedFx:
	func effect_name()->String:return "StaffMotionFx"
	var rad := 36.0
	var aim := Vector2.RIGHT
	var stance := false
	func _ready() -> void:
		if has_meta("_run_restore_prepared"): return
		dur = 0.28
		t = dur
class AbilityFx extends TimedFx:
	func effect_name()->String:return "AbilityFx"
	var rad := 90.0
	var col := Color.WHITE
	var _seed := 0

	func _ready() -> void:
		if get_meta("_run_restore_prepared", false): return
		dur = 0.7
		t = 0.7
		_seed = (int(position.x) * 13 + int(position.y) * 7) % 360

class HuaSnipeAimFx extends TimedFx:
	func effect_name()->String:return "HuaSnipeAimFx"
	var caster: SagaUnit = null
	var target: SagaUnit = null
	var life := 1.0
	var col := Color("ffd86a")

	func _ready() -> void:
		if has_meta("_run_restore_prepared"): return
		dur = maxf(life, 0.05)
		t = dur

	func _physics_process(delta: float) -> void:
		if caster == null or target == null or not is_instance_valid(caster) or not is_instance_valid(target) \
				or caster.hp <= 0.0 or target.hp <= 0.0 or caster._cast_t <= 0.0:
			t = minf(t, 0.02)
		elif is_instance_valid(caster):
			position = caster.position + Vector2(0, -10)
		super._physics_process(delta)

class HuaTargetArrowFx extends TimedFx:
	func effect_name()->String:return "HuaTargetArrowFx"
	var end_w := Vector2.ZERO
	var col := Color("8fd3ff")
	var snipe := false
	var lock_shots := 5
	var travel := 0.2
	var _E := Vector2.ZERO

	func _ready() -> void:
		if has_meta("_run_restore_prepared"): return
		travel = 0.13 if snipe else 0.22
		dur = travel + (0.62 if snipe else 0.72)
		t = dur
		_E = GameMap.projected_delta(self, end_w - position)

class HuaSnipeMarkFx extends TimedFx:
	func effect_name()->String:return "HuaSnipeMarkFx"
	var target: SagaUnit = null
	var life := 5.0

	func _ready() -> void:
		if has_meta("_run_restore_prepared"): return
		dur = life
		t = life

	func _physics_process(delta: float) -> void:
		if target == null or not is_instance_valid(target) or target.hp <= 0.0:
			t = minf(t, 0.08)
		else:
			position = target.position
		super._physics_process(delta)

class HuaLockMarkFx extends Node2D:
	func effect_name()->String:return "HuaLockMarkFx"
	var source: SagaUnit = null
	var target: SagaUnit = null
	var col := Color("8fd3ff")
	var pulse := 0.0

	func _physics_process(delta: float) -> void:
		if source == null or target == null or not is_instance_valid(source) or not is_instance_valid(target) \
				or source.hp <= 0.0 or target.hp <= 0.0 or source._hua_lock_target != target or source._hua_lock_shots <= 0:
			queue_free()
			return
		position = target.position
		pulse += delta
		queue_redraw()

class LinGuardFx extends TimedFx:
	func effect_name()->String:return "LinGuardFx"
	var target: SagaUnit = null
	var life := 2.0
	var col := Color("9fc8ff")

	func _ready() -> void:
		if has_meta("_run_restore_prepared"): return
		dur = life
		t = life

	func _physics_process(delta: float) -> void:
		if target == null or not is_instance_valid(target) or target.hp <= 0.0:
			t = minf(t, 0.05)
		else:
			position = target.position
		super._physics_process(delta)

class LinCounterFx extends TimedFx:
	func effect_name()->String:return "LinCounterFx"
	var end_w := Vector2.ZERO
	var col := Color("9fc8ff")
	var _end := Vector2.ZERO

	func _ready() -> void:
		if has_meta("_run_restore_prepared"): return
		dur = 0.46
		t = dur
		_end = GameMap.projected_delta(self, end_w - position)

class LinSpearStackFx extends TimedFx:
	func effect_name()->String:return "LinSpearStackFx"
	var target: SagaUnit = null
	var stacks := 0
	var proc := false

	func _ready() -> void:
		if has_meta("_run_restore_prepared"): return
		dur = 0.58 if proc else 0.42
		t = dur

	func _physics_process(delta: float) -> void:
		if target == null or not is_instance_valid(target):
			queue_free()
			return
		position = target.position
		super._physics_process(delta)

class LinDuelFx extends TimedFx:
	func effect_name()->String:return "LinDuelFx"
	var source: SagaUnit = null
	var target: SagaUnit = null
	var life := 5.0
	var col := Color("ffd06a")

	func _ready() -> void:
		if has_meta("_run_restore_prepared"): return
		dur = life
		t = life

	func _physics_process(delta: float) -> void:
		if source == null or target == null or not is_instance_valid(source) or not is_instance_valid(target) \
				or source.hp <= 0.0 or target.hp <= 0.0:
			t = minf(t, 0.05)
		else:
			position = target.position
		super._physics_process(delta)

class LinDuelResolveFx extends TimedFx:
	func effect_name()->String:return "LinDuelResolveFx"
	func _ready() -> void:
		if has_meta("_run_restore_prepared"): return
		dur = 0.75
		t = dur

class ArrowRainFx extends TimedFx:
	func effect_name()->String:return "ArrowRainFx"
	const FALL := 0.24            # 单根下坠时长
	const DROP := 240.0           # 起始高度（屏幕像素）
	const N := 18
	var life := 1.2
	var rad := 100.0
	var col := Color("a0e8c0")
	var _arrows: Array = []       # 每根：{p:Vector2(屏幕落点偏移), delay:float}

	func _ready() -> void:
		if get_meta("_run_restore_prepared", false): return
		dur = maxf(.84,life)
		t = dur
		for i in range(N):
			var a := randf() * TAU
			var dist := sqrt(randf()) * rad
			var lo := Vector2(cos(a), sin(a)) * dist          # 逻辑空间圆内随机点
			_arrows.append({"p": GameMap.ISO.basis_xform(lo), "delay": float(i) * (0.55 / float(N)) + randf() * 0.045})

class ArrowShotFx extends TimedFx:
	func effect_name()->String:return "ArrowShotFx"
	var end_w := Vector2.ZERO     # 目标逻辑坐标
	var col := Color("a0e8c0")
	var pin := false
	var big := false             # 花荣·箭雨改：加粗破空大箭
	var travel := 0.0
	var _E := Vector2.ZERO        # 目标相对起点的屏幕偏移
	var _ang := 0.0

	func _ready() -> void:
		if get_meta("_run_restore_prepared", false): return
		travel = 0.24 if (pin or big) else 0.18
		dur = travel + (0.6 if (pin or big) else 0.34)
		t = dur
		_E = GameMap.projected_delta(self, end_w - position)
		_ang = _E.angle()

class FlameburstFx extends TimedFx:
	func effect_name()->String:return "FlameburstFx"
	var rad := 95.0
	var col := Color("ff7a2a")
	var _flames: Array = []
	var _embers: Array = []

	func _ready() -> void:
		if get_meta("_run_restore_prepared", false): return
		dur = 0.85
		t = 0.85
		var n := 9 + int(rad / 14.0)
		for i in range(n):
			var a := randf() * TAU
			var d := sqrt(randf()) * rad
			_flames.append({"p": GameMap.ISO.basis_xform(Vector2(cos(a), sin(a)) * d),
				"delay": randf() * 0.28, "h": randf_range(24.0, 42.0), "w": randf_range(8.0, 15.0), "ph": randf() * TAU})
		for i in range(12):
			var a := randf() * TAU
			var d := sqrt(randf()) * rad
			_embers.append({"p": GameMap.ISO.basis_xform(Vector2(cos(a), sin(a)) * d),
				"delay": randf() * 0.4, "spd": randf_range(45.0, 90.0), "drift": randf_range(-12.0, 12.0)})

class LightningFx extends TimedFx:
	func effect_name()->String:return "LightningFx"
	const DROP := 235.0
	var rad := 95.0
	var col := Color("8fd3ff")
	var _segs := PackedVector2Array()
	var _branches: Array = []

	func _ready() -> void:
		if has_meta("_run_restore_prepared"): return
		dur = 0.55
		t = 0.55
		var steps := 7
		_segs.append(Vector2(0.0, -DROP))
		for i in range(1, steps + 1):
			var y := -DROP * (1.0 - float(i) / float(steps))
			var x := 0.0 if i == steps else randf_range(-16.0, 16.0)
			_segs.append(Vector2(x, y))
		for i in range(3):
			var idx := randi_range(2, steps - 1)
			var o: Vector2 = _segs[idx]
			_branches.append([o, o + Vector2(randf_range(-32.0, 32.0), randf_range(-8.0, 22.0))])

class RallyFx extends TimedFx:
	func effect_name()->String:return "RallyFx"
	var rad := 180.0
	var col := Color("ffd24a")
	var _motes: Array = []

	func _ready() -> void:
		if has_meta("_run_restore_prepared"): return
		dur = 0.95
		t = 0.95
		for i in range(18):
			var a := randf() * TAU
			var d := sqrt(randf()) * rad
			_motes.append({"p": GameMap.ISO.basis_xform(Vector2(cos(a), sin(a)) * d),
				"delay": randf() * 0.4, "spd": randf_range(45.0, 80.0), "cross": randf() < 0.35})

class HasteFx extends TimedFx:
	func effect_name()->String:return "HasteFx"
	var rad := 180.0
	var col := Color("9ce0a0")

	func _ready() -> void:
		if has_meta("_run_restore_prepared"): return
		dur = 0.6
		t = 0.6

class SlashArcFx extends TimedFx:
	func effect_name()->String:return "SlashArcFx"
	var rad := 110.0
	var col := Color("c0a0ff")
	var _a0 := 0.0

	func _ready() -> void:
		if has_meta("_run_restore_prepared"): return
		dur = 0.42
		t = 0.42
		_a0 = randf() * TAU

class IronStaffSweepFx extends TimedFx:
	func effect_name()->String:return "IronStaffSweepFx"
	var rad := 110.0
	var col := Color("e0c25a")
	var _a0 := 0.0

	func _ready() -> void:
		if has_meta("_run_restore_prepared"): return
		dur = 0.46
		t = dur
		_a0 = randf() * TAU

class WaterSplashFx extends TimedFx:
	func effect_name()->String:return "WaterSplashFx"
	var rad := 90.0
	var col := Color("5fbfe0")
	var _drops: Array = []

	func _ready() -> void:
		if has_meta("_run_restore_prepared"): return
		dur = 0.8
		t = 0.8
		for i in range(12):
			_drops.append({"ang": randf() * TAU, "spd": randf_range(60.0, 120.0), "delay": randf() * 0.1})

class PoisonCloudFx extends TimedFx:
	func effect_name()->String:return "PoisonCloudFx"
	var rad := 110.0
	var col := Color("b8e060")
	var _blobs: Array = []
	var _bubbles: Array = []

	func _ready() -> void:
		if has_meta("_run_restore_prepared"): return
		dur = 1.2
		t = 1.2
		for i in range(9):
			var a := randf() * TAU
			var d := sqrt(randf()) * rad * 0.8
			_blobs.append({"p": Vector2(cos(a), sin(a)) * d, "r": randf_range(18.0, 30.0), "ph": randf() * TAU})
		for i in range(10):
			var a := randf() * TAU
			var d := sqrt(randf()) * rad
			_bubbles.append({"p": GameMap.ISO.basis_xform(Vector2(cos(a), sin(a)) * d), "delay": randf() * 0.6, "spd": randf_range(20.0, 40.0)})

class StoneFx extends TimedFx:
	func effect_name()->String:return "StoneFx"
	var end_w := Vector2.ZERO
	var col := Color("cfd6dd")
	var travel := 0.0
	var _E := Vector2.ZERO
	var _ang := 0.0

	func _ready() -> void:
		if has_meta("_run_restore_prepared"): return
		travel = 0.16
		dur = travel + 0.28
		t = dur
		_E = GameMap.projected_delta(self, end_w - position)
		_ang = _E.angle()

class FogLayer extends Node2D:
	func effect_name()->String:return "FogLayer"
	var tex: Texture2D
	var ws := Vector2.ZERO

	func _process(_d: float) -> void:
		queue_redraw()

class _CursorImageCache:
	static var images: Dictionary[String, Image] = {}


class FadingMark extends Node2D:
	func effect_name()->String:return "FadingMark"
	var t := 1.2

	func _physics_process(delta: float) -> void:
		t -= delta
		if t <= 0.0:
			queue_free()
		queue_redraw()

class HitSpark extends Node2D:
	func effect_name()->String:return "HitSpark"
	var t := 0.18
	var dur := 0.18
	var heavy := false
	var _seed := 0

	func _ready() -> void:
		if get_meta("_run_restore_prepared", false): return
		_seed = get_index() * 37 + int(position.x) + int(position.y)

	func _physics_process(delta: float) -> void:
		t -= delta
		if t <= 0.0:
			queue_free()
		queue_redraw()

class FloatLabel extends Node2D:
	func effect_name()->String:return "FloatLabel"
	var amount := 0
	var crit := false
	var on_player := false
	var t := 0.0
	const DUR := 0.72
	const CDUR := 0.95

	func _physics_process(delta: float) -> void:
		t += delta
		if t >= (CDUR if crit else DUR):
			queue_free()
		queue_redraw()

class TrapMarkerFx extends Node2D:
	func effect_name()->String:return "TrapMarkerFx"
	var key := ""
	var col := Color("ffaa44")
	var rad := 22.0
	var armed := false
	var _t := 0.0

	func _physics_process(delta: float) -> void:
		_t += delta
		queue_redraw()

class MeteorFx extends TimedFx:
	func effect_name()->String:return "MeteorFx"
	var start_w := Vector2.ZERO
	var end_w := Vector2.ZERO
	var rad := 48.0
	var life := 2.0
	var col := Color("ff7a2a")
	var _roll := 0.0
	var _embers: Array = []

	func _ready() -> void:
		if get_meta("_run_restore_prepared", false): return
		dur = life
		t = life
		position = start_w
		for i in range(14):
			_embers.append({"a": randf() * TAU, "d": randf(), "sp": randf_range(40.0, 95.0), "ph": randf() * TAU})

	func _physics_process(delta: float) -> void:
		t -= delta
		if t <= 0.0:
			queue_free()
			return
		var k := clampf(1.0 - t / maxf(dur, 0.01), 0.0, 1.0)
		position = start_w.lerp(end_w, k)
		_roll += delta * 4.5
		queue_redraw()


class GroundFireFx extends TimedFx:
	func effect_name()->String:return "GroundFireFx"
	var rad := 95.0
	var col := Color("ff7a2a")
	var life := 5.0
	var lite := false
	var _flames: Array = []
	var _embers: Array = []

	func _ready() -> void:
		if get_meta("_run_restore_prepared", false): return
		dur = life
		t = life
		var n := (5 + int(rad / 20.0)) if lite else (10 + int(rad / 10.0))
		for i in range(n):
			var a := randf() * TAU
			var d := sqrt(randf()) * rad
			_flames.append({"p": GameMap.ISO.basis_xform(Vector2(cos(a), sin(a)) * d),
				"h": randf_range(20.0, 40.0), "w": randf_range(7.0, 14.0),
				"ph": randf() * TAU, "rate": randf_range(1.4, 2.4)})
		var ember_n := (3 + int(rad / 18.0)) if lite else (int(rad / 8.0) + 6)
		for i in range(ember_n):
			var a := randf() * TAU
			var d := sqrt(randf()) * rad
			_embers.append({"p": GameMap.ISO.basis_xform(Vector2(cos(a), sin(a)) * d),
				"ph": randf() * TAU, "spd": randf_range(34.0, 70.0), "drift": randf_range(-10.0, 10.0)})

class StompFx extends TimedFx:
	func effect_name()->String:return "StompFx"
	var rad := 100.0
	var col := Color("ffd24a")
	var _cracks: Array = []
	var _debris: Array = []

	func _ready() -> void:
		if has_meta("_run_restore_prepared"): return
		dur = 0.6
		t = 0.6
		for i in range(7):
			_cracks.append({"a": randf() * TAU, "len": randf_range(0.55, 1.0), "w": randf_range(2.0, 3.5)})
		for i in range(12):
			var a := randf() * TAU
			_debris.append({"dir": Vector2(cos(a), sin(a) * 0.6), "spd": randf_range(60.0, 130.0)})

class WhirlFx extends TimedFx:
	func effect_name()->String:return "WhirlFx"
	var rad := 110.0
	var col := Color("ff5544")
	var _spin := 0.0

	func _ready() -> void:
		if has_meta("_run_restore_prepared"): return
		dur = 0.5
		t = 0.5
		_spin = randf() * TAU

class BloodFx extends TimedFx:
	func effect_name()->String:return "BloodFx"
	var rad := 95.0
	var col := Color("ff3322")
	var _drops: Array = []
	var _a0 := 0.0

	func _ready() -> void:
		if has_meta("_run_restore_prepared"): return
		dur = 0.45
		t = 0.45
		_a0 = randf() * TAU
		for i in range(14):
			var a := randf() * TAU
			_drops.append({"dir": Vector2(cos(a), sin(a) * 0.6), "spd": randf_range(70.0, 150.0), "r": randf_range(1.6, 3.2)})

class ChargeFx extends TimedFx:
	func effect_name()->String:return "ChargeFx"
	var rad := 92.0
	var col := Color("c0a0ff")
	var dir := 1.0   # 面向：+1 右 / -1 左

	func _ready() -> void:
		if has_meta("_run_restore_prepared"): return
		dur = 0.4
		t = 0.4

class PinFx extends TimedFx:
	func effect_name()->String:return "PinFx"
	var rad := 55.0
	var col := Color("8fd3ff")
	var _stakes: Array = []

	func _ready() -> void:
		if has_meta("_run_restore_prepared"): return
		dur = 0.7
		t = 0.7
		for i in range(6):
			_stakes.append(TAU * float(i) / 6.0 + 0.25)

class BoltFx extends Node2D:
	func effect_name()->String:return "BoltFx"
	var col := Color(0.8, 0.85, 1.0)
	var chain := false
	var chain_from: SagaUnit = null
	var art := ""            # 弹体皮肤（bolt_art）：axe/poison/ice/dark → fx_items；lasso → fx_kit2
	var _trail: Array = []   # 世界坐标尾迹
	var _t := 0.0

	func _physics_process(delta: float) -> void:
		_t += delta
		_trail.append(position)
		if _trail.size() > 10:
			_trail.pop_front()
		queue_redraw()

class AbilityProjectileFx extends TimedFx:
	func effect_name()->String:return "AbilityProjectileFx"
	var end_w := Vector2.ZERO
	var col := Color(0.85, 0.85, 1.0)
	var tex: Texture2D = null
	var impact_tex: Texture2D = null
	var lob := false
	var _E := Vector2.ZERO
	var _ang := 0.0

	func _ready() -> void:
		if has_meta("_run_restore_prepared"): return
		dur = 0.62
		t = dur
		_E = GameMap.projected_delta(self, end_w - position)
		_ang = _E.angle()

class BuildingCollapseFx extends TimedFx:
	func effect_name()->String:return "BuildingCollapseFx"
	var tex: Texture2D = null
	var s := 96.0
	const N := 10   # 10×10 = 100 块碎片：块切得细才有「一块块塌下来」的颗粒感

	func _ready() -> void:
		if get_meta("_run_restore_prepared", false): return
		dur = 1.1
		t = dur


	func _rnd(i: int, j: int) -> float:
		return absf(fmod(sin(float(i * 73 + j * 131 + 7)) * 43758.5453, 1.0))

class AbilityImpactFx extends TimedFx:
	func effect_name()->String:return "AbilityImpactFx"
	var rad := 90.0
	var col := Color(0.85, 0.85, 1.0)
	var tex: Texture2D = null
	var mode := "impact"

	func _ready() -> void:
		if has_meta("_run_restore_prepared"): return
		dur = 0.78
		t = dur

class AbilityBeamFx extends TimedFx:
	func effect_name()->String:return "AbilityBeamFx"
	var start_w := Vector2.ZERO
	var end_w := Vector2.ZERO
	var col := Color(0.85, 0.85, 1.0)
	var chain := false
	var dash := false
	var _S := Vector2.ZERO
	var _E := Vector2.ZERO

	func _ready() -> void:
		if has_meta("_run_restore_prepared"): return
		dur = 0.46
		t = dur
		_S = GameMap.ISO.basis_xform(start_w - position)
		_E = GameMap.projected_delta(self, end_w - position)

class AbilitySweepFx extends TimedFx:
	func effect_name()->String:return "AbilitySweepFx"
	var end_w := Vector2.ZERO
	var rad := 90.0
	var col := Color(0.85, 0.85, 1.0)
	var _E := Vector2.ZERO
	var _ang := 0.0

	func _ready() -> void:
		if has_meta("_run_restore_prepared"): return
		dur = 0.42
		t = dur
		_E = GameMap.projected_delta(self, end_w - position)
		if _E.length() < 1.0:
			_E = Vector2(rad, 0)
		_ang = _E.angle()

class SpearSweepFx extends TimedFx:
	func effect_name()->String:return "SpearSweepFx"
	var rad := 100.0
	var col := Color("c0a0ff")
	var _a0 := 0.0
	var _dir := 1.0

	func _ready() -> void:
		if has_meta("_run_restore_prepared"): return
		dur = 0.46
		t = 0.46
		_a0 = randf() * TAU
		_dir = -1.0 if randf() < 0.5 else 1.0

class ThrustFx extends TimedFx:
	func effect_name()->String:return "ThrustFx"
	var end_w := Vector2.ZERO
	var col := Color("c0a0ff")
	var _E := Vector2.ZERO
	var _ang := 0.0

	func _ready() -> void:
		if has_meta("_run_restore_prepared"): return
		dur = 0.40
		t = dur
		_E = GameMap.projected_delta(self, end_w - position)
		_ang = _E.angle()

class BlinkShotFx extends TimedFx:
	func effect_name()->String:return "BlinkShotFx"
	var feather_step := false # 同色技能也能区分花荣的双股羽迹，读档时不猜施法者。
	var start_w := Vector2.ZERO
	var end_w := Vector2.ZERO
	var col := Color("a0e8c0")
	var _S := Vector2.ZERO
	var _E := Vector2.ZERO

	func _ready() -> void:
		if get_meta("_run_restore_prepared", false): return
		dur = 0.42
		t = dur
		_S = GameMap.ISO.basis_xform(start_w - position)   # position == end_w（节点放在落点）
		_E = GameMap.projected_delta(self, end_w - position)

class OrbitAxesFx extends TimedFx:
	func effect_name()->String:return "OrbitAxesFx"
	var target: SagaUnit = null
	var rad := 120.0
	var col := Color("ff7744")
	var life := 3.0
	var tex: Texture2D = null   # 手绘环绕物贴图（orbit_art，如李逵板斧）；null=程序化斧刃
	var _spin := 0.0

	func _ready() -> void:
		if has_meta("_run_restore_prepared"): return
		dur = life
		t = life

	func _physics_process(delta: float) -> void:
		if is_instance_valid(target):
			position = target.position
		else:
			t = minf(t, 0.15)
		_spin += delta * 9.0
		super._physics_process(delta)

class LiBrawnAxesFx extends Node2D:
	signal blade_contact(victim: SagaUnit, index: int)
	func effect_name()->String:return "LiBrawnAxesFx"
	var caster: SagaUnit = null
	var game = null
	var hits: Array = []          # [{target: SagaUnit, dmg: float}]
	var tex: Texture2D = null
	var dur := 0.36
	var elapsed := 0.0
	var resolved := false

	func _gameplay_faulted() -> bool:
		return is_instance_valid(game) and not game.gameplay_rng_fault().is_empty()

	func _physics_process(delta: float) -> void:
		if is_queued_for_deletion() or _gameplay_faulted(): return
		elapsed += delta
		if elapsed >= dur:
			resolve_hits()
			return
		queue_redraw()


	func resolve_hits() -> void:
		if resolved or is_queued_for_deletion():
			return
		if _gameplay_faulted(): return
		resolved = true
		var src: SagaUnit = caster if is_instance_valid(caster) else null
		for index in hits.size():
			var hit: Dictionary = hits[index]
			var target_value: Variant = hit.get("target")
			if not is_instance_valid(target_value):
				continue
			var target: SagaUnit = target_value
			if not is_instance_valid(target) or target.hp <= 0.0 or target.garrisoned or target.story_outcome != "":
				continue
			var dmg := float(hit.get("dmg", 0.0))
			blade_contact.emit(target, index)
			if target.is_phys_immune():
				target.absorb_physical_damage(dmg, src)
			else:

				target.take_damage(dmg, src, false, false, "li_brawn")
				if _gameplay_faulted():
					queue_free()
					return
			if game != null and is_instance_valid(game):
				game.spawn_impact(target.position, true, target)
		queue_free()

class ChronoFx extends TimedFx:
	func effect_name()->String:return "ChronoFx"
	var rad := 150.0
	var col := Color("a070ff")
	var life := 10.0
	var lite := false
	var _spin := 0.0

	func _ready() -> void:
		if has_meta("_run_restore_prepared"): return
		dur = life
		t = life

	func _physics_process(delta: float) -> void:
		_spin += delta * 0.5
		super._physics_process(delta)

class BlackRainFx extends TimedFx:
	func effect_name()->String:return "BlackRainFx"
	var rad := 100.0
	var col := Color("6a4fb0")
	var life := 10.0
	var follow: SagaUnit = null   # 非空 → 每帧跟到施法者脚下（以己为心的黑雨）
	var lite := false
	var _drops: Array = []

	func _ready() -> void:
		if has_meta("_run_restore_prepared"): return
		dur = life
		t = life
		var drop_count := int(rad / (8.0 if lite else 5.0)) + (8 if lite else 14)
		for i in range(drop_count):
			var a := randf() * TAU
			var d := sqrt(randf()) * rad
			_drops.append({"p": GameMap.ISO.basis_xform(Vector2(cos(a), sin(a)) * d),
				"ph": randf() * TAU, "spd": randf_range(120.0, 200.0), "h": randf_range(26.0, 46.0)})

	func _physics_process(delta: float) -> void:
		if follow != null and is_instance_valid(follow) and follow.hp > 0.0:
			position = follow.position
		super._physics_process(delta)

class IceWallFx extends TimedFx:
	func effect_name()->String:return "IceWallFx"
	var dir := Vector2.RIGHT
	var half_len := 65.0
	var cells: Array = []
	var col := Color("9fd8ff")
	var life := 5.0
	var _shards: Array = []

	func _ready() -> void:
		if has_meta("_run_restore_prepared"): return
		dur = life
		t = life
		var n := maxi(3, int(half_len * 2.0 / 22.0))
		for i in range(n + 1):
			var f := float(i) / float(n) * 2.0 - 1.0
			_shards.append({"off": dir * (f * half_len), "h": randf_range(20.0, 34.0),
				"w": randf_range(9.0, 14.0)})

class BeastStampedeFx extends TimedFx:
	func effect_name()->String:return "BeastStampedeFx"
	var dir := Vector2.RIGHT
	var length := 320.0
	var travel_speed := 120.0
	var width := 120.0
	var count := 7
	var tex: Texture2D = null
	var _pack: Array = []
	const FRAME_SIZE := Vector2(256.0, 256.0)
	const FRAME_POS := [Vector2(0.0, 0.0), Vector2(256.0, 0.0), Vector2(0.0, 256.0), Vector2(256.0, 256.0)]
	const FRAME_BOB := [-2.0, 1.5, 0.0, -1.0]

	func _ready() -> void:
		if get_meta("_run_restore_prepared", false): return

		dur = (length + 150.0) / maxf(travel_speed, 1.0)
		t = dur
		var n := maxi(1, count)
		for i in range(n):
			var lane := (i % 3) - 1
			var row := i / 3
			_pack.append({"side": float(lane) * 37.0 + (-8.0 if row % 2 == 1 else 8.0),
				"delay": float(row) * 58.0 + float(abs(lane)) * 16.0,
				"size": 72.0 + float((i * 11) % 13)})

class WardFx extends TimedFx:
	func effect_name()->String:return "WardFx"
	var rad := 200.0
	var col := Color("a0e8c0")
	var life := 8.0
	var style := "heal"
	var banner_kind := ""
	var center := Vector2(-1.,-1.)
	var lite := false
	var _ph := 0.0

	func _ready() -> void:
		if get_meta("_run_restore_prepared", false): return
		dur = life
		t = life
		_ph = float((int(position.x) * 7 + int(position.y) * 3) % 100) * 0.06

	func _physics_process(delta: float) -> void:
		_ph += delta
		super._physics_process(delta)

class EarthCrackFx extends TimedFx:
	var cells:Array=[]
	var width:=40.
	func effect_name()->String:return "EarthCrackFx"
	var dir := Vector2.RIGHT
	var length := 320.0
	var col := Color("8a5a2a")
	var life := 4.0
	var _pts: PackedVector2Array
	var _rub: Array = []

	func _ready() -> void:
		if has_meta("_run_restore_prepared"): return
		dur = life
		t = life
		var perp := Vector2(-dir.y, dir.x)
		var n := maxi(6, int(length / 26.0))
		_pts = PackedVector2Array()
		for i in range(n + 1):
			var f := float(i) / float(n)
			var jit := 0.0
			if i > 0 and i < n:
				jit = float((i * 37) % 100 - 50) / 50.0 * 9.0
			var p: Vector2 = dir * (f * length) + perp * jit
			_pts.append(p)
			if i % 2 == 0:
				_rub.append(p)

class EchoSlamFx extends TimedFx:
	func effect_name()->String:return "EchoSlamFx"
	var rad := 280.0
	var col := Color("8a5a2a")

	func _ready() -> void:
		if has_meta("_run_restore_prepared"): return
		dur = 0.85
		t = 0.85

class SplitMirrorFx extends TimedFx:
	func effect_name()->String:return "SplitMirrorFx"
	var col := Color("8fd3ff")
	var from_w := Vector2.ZERO

	func _ready() -> void:
		if has_meta("_run_restore_prepared"): return
		dur = 0.5
		t = 0.5

class FireflyFx extends TimedFx:
	func effect_name()->String:return "FireflyFx"
	var follow: SagaUnit = null
	var life := 6.0
	var col := Color("ff7a2a")
	var _motes: Array = []

	func _ready() -> void:
		if has_meta("_run_restore_prepared"): return
		dur = life
		t = life
		for i in range(10):
			_motes.append({"a": float(i) * 0.63, "r": 10.0 + float(i % 4) * 5.0, "sp": 1.6 + float(i % 3) * 0.5, "ph": float(i) * 0.9})

	func _physics_process(delta: float) -> void:
		if follow != null and is_instance_valid(follow) and follow.hp > 0.0:
			position = follow.position
		else:
			t = minf(t, 0.1)
		super._physics_process(delta)

class FireLineFx extends TimedFx:
	func effect_name()->String:return "FireLineFx"
	var dir := Vector2.RIGHT
	var length := 340.0
	var col := Color("ff5522")

	func _ready() -> void:
		if has_meta("_run_restore_prepared"): return
		dur = 0.6
		t = 0.6

class ShadowWaveFx extends TimedFx:
	func effect_name()->String:return "ShadowWaveFx"
	var col := Color("9fd8ff")
	var heal := false

	func _ready() -> void:
		if has_meta("_run_restore_prepared"): return
		dur = 0.45
		t = 0.45

class AmpCastFx extends TimedFx:
	func effect_name()->String:return "AmpCastFx"
	var rad := 110.0
	var col := Color("6a4fb0")

	func _ready() -> void:
		if has_meta("_run_restore_prepared"): return
		dur = 0.7
		t = 0.7

class SilenceFx extends TimedFx:
	func effect_name()->String:return "SilenceFx"
	var rad := 100.0
	var col := Color("9a5fd0")
	var _talismans: Array = []

	func _ready() -> void:
		if has_meta("_run_restore_prepared"): return
		dur = 0.8
		t = 0.8
		for i in range(4):
			var a := randf() * TAU
			var d := sqrt(randf()) * rad * 0.7
			_talismans.append({"p": GameMap.ISO.basis_xform(Vector2(cos(a), sin(a)) * d),
				"delay": randf() * 0.2, "sway": randf() * TAU, "h": randf_range(20.0, 30.0)})

class ArmorCrackFx extends TimedFx:
	func effect_name()->String:return "ArmorCrackFx"
	var rad := 90.0
	var col := Color("b8c0cc")
	var _shards: Array = []
	var _cracks: Array = []

	func _ready() -> void:
		if has_meta("_run_restore_prepared"): return
		dur = 0.6
		t = 0.6
		for i in range(9):
			var a := randf() * TAU
			_shards.append({"dir": Vector2(cos(a), sin(a) * 0.6), "spd": randf_range(70.0, 150.0), "rot": randf() * TAU, "sz": randf_range(3.0, 5.5)})
		for i in range(5):
			_cracks.append({"a": randf() * TAU, "len": randf_range(0.5, 1.0), "w": randf_range(1.5, 2.6)})
func _on_unit_story_resolved(unit: SagaUnit, outcome: String) -> void:
	selection.erase(unit)
	if _ability_caster == unit: _disarm_ability()
	if _item_caster == unit: _disarm_item()
	cancel_pending_cast(unit)
	_cancel_walk_cast_intents(unit)
	_channels = _channels.filter(func(ch): return ch.get("caster") != unit)
	for other in units:
		if not is_instance_valid(other):
			continue
		if other._target == unit:
			other.order_stop()
		if other._pending_target == unit:
			other._pending_target = null
			other._pending_done = true
		if other._hua_lock_target == unit:
			other._clear_hua_lock()
	if phase == Phase.FIGHT:
		level.on_unit_resolved(self, unit, outcome)
		if mission != null and phase == Phase.FIGHT:
			mission.recheck_state()
	if hud != null:
		hud.update_selection_panel(selection)


func next_campaign_chapter()->void:
	if mission==null or phase!=Phase.END or not Campaign.has_next() or sealed:return
	_begin_campaign_reentry(Campaign.LEVELS[Campaign.next_index()].id,true)

func _restart_battle()->void:
	if sealed:return
	var retry:=options.duplicate(true)
	if Sortie.active(options):
		retry.seed=run_seed
		if retry.get("ai_friendly",false):retry.auto_micro_level=3
	retry.campaign_difficulty=Campaign.campaign_difficulty
	change_page.emit("launch",retry)

func _begin_campaign_reentry(key:String,_next:bool)->bool:
	change_page.emit("home",{"page":"briefing","level":key})
	return true

func show_story_art(key:String,point:Vector2,size:float,duration:float,state:="default")->void:
	props.append({"key":key,"position":point,"size":size,"state":state,"start":effect_clock,"duration":duration})

func show_campaign_environment_art(_chapter:String,key:String,_fallback:String,point:Vector2,size:float,duration:float,state:="default")->void:
	show_story_art(key,point,size,duration,state)
func clear_campaign_section() -> void:
	if mission == null: return
	_disarm_ability()
	_disarm_item()
	_disarm_amove()
	_disarm_patrol()
	_set_selection([])
	_inspect_unit = null
	_autocam_review_unit = null
	for wall in _ice_walls:
		for cell in wall["cells"]: map.block_footprint(cell, 0, false)
	for u in units:
		if is_instance_valid(u):
			unregister_building_footprint(u)
			u.process_mode = Node.PROCESS_MODE_DISABLED
			u.queue_free()
	units.clear()
	_ai_spawn_serial = 0
	_ai_tick_frame = 0
	for effect in fx_root.get_children():
		effect.process_mode = Node.PROCESS_MODE_DISABLED
		effect.queue_free()
	_death_remains.clear()
	for collection in [_grid,_mob_grid,_body_grid_liang,_body_grid_guan,_focus_counts,_res_block_cache,
		_ground_dots,_hua_snipe_dots,_lin_duels,_chrono_zones,_orbit_zones,_meteor_zones,_gong_lines,
		_ice_walls,_wards,_fire_trails,_bolts,_walk_casts,_channels,_pending_casts,_pending_item_casts,
		_walk_item_casts,_traps,_groups,hero_item_progress,hero_progress]:
		collection.clear()
	_mob_count = 0
	_ground_fire_visuals = 0


func _connect_hud_signals() -> void:
	hud.start_battle.connect(_on_start_battle)
	hud.intro_done.connect(_on_intro_done)
	hud.restart.connect(_restart_battle)
	hud.to_menu.connect(func() -> void: get_tree().paused = false; _goto_menu())
	hud.resume_game.connect(_close_pause)
	hud.quit_game.connect(func()->void: change_page.emit("quit",{}))
