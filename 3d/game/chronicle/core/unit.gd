class_name SagaUnit
extends Node2D
const HeroTraits=preload("res://chronicle/core/hero_traits.gd")
# 0 is an unregistered constructor shell; real SagaBattle entities are positive.
var entity_id: int = 0
const Evacuation := preload("res://chronicle/defense/evacuation.gd")
const TributeCartWheel := preload("res://chronicle/core/tribute_cart_wheel_visual.gd")
const COL_NAME_LIANG := Color("ffd866")
const COL_NAME_GUAN := Color("ff8866")
const COL_GARRISON_TXT := Color("9fe8b0")
const COL_GROUP_BORDER := Color("ffd866")
const COL_GROUP_TXT := Color("ffe9a8")
enum { FACTION_LIANG = 0, FACTION_GUAN = 1 }
enum { ST_IDLE, ST_MOVE, ST_AMOVE, ST_CHASE, ST_GATHER, ST_RETURN, ST_BUILD, ST_REPAIR, ST_GARRISON, ST_FOLLOW }
const SHORE_ESCORT_ORDER := &"gao_shore_escort_order"
enum { STANCE_AGGRO, STANCE_DEFEND, STANCE_HOLD, STANCE_PASSIVE }   # 进攻=追击/守备=守阵/据守=原地/避战=不索敌不还手
enum { CHASE_AUTO, CHASE_AMOVE, CHASE_EXPLICIT, CHASE_FORCED }
enum WK { SWORD, SPEAR, AXE, BOW, FIST, IRON_STAFF }   # FIST is a per-campaign unarmed style; IRON_STAFF is Lu Zhishen's iron Buddhist staff.

signal died(unit)
signal story_resolved(unit, outcome: String)
signal appearance_changed(unit)

var defeat_outcome := ""
var story_outcome := ""
var movement_profile := "land"
var art_variant := "":
	set(value):
		if art_variant == value: return
		art_variant = value
		_request_redraw()
		appearance_changed.emit(self)
var animation_direction := "se"
var _direction_candidate := "se"
var _direction_votes := 0
var _story_pose_t := 0.0
var _pose_previous_variant := ""
var story_assist_partner: SagaUnit
var story_assist_owner: SagaUnit

var key := ""
var display_name := ""
var faction := FACTION_LIANG
var max_hp := 100.0
var hp := 100.0
var atk := 10.0
var atk_cd := 1.0
var atk_range := 24.0
var rune_reach := 0.0  # 闯关：一个命中窗口内临时延展，面板射程不写回。
var base_speed := 70.0
var is_ranged := false
var can_melee_switch := false   # 花荣：可在弓/刀间切换
var melee_mode := false         # true=拔刀近战（射程缩短 + 额外吸血）
var is_cavalry := false
var bonus_vs_cav := 1.0
var defense := 0.0            # 防御值：每点 +5% 等效血量，仅减「普通攻击」伤害（技能伤害不受影响）
var is_hero := false
var is_building := false
var is_captive := false     # 被绑缚待救（第2关）
var is_objective := false   # 关卡目标物（如生辰纲宝车）
var is_noncombat := false   # 非战斗单位
var setup_def := {}         # 原始定义（关卡逻辑读标签用）
var aura := ""              # "atk" / "speed"
var aura_radius := 170.0
var aura_power := 1.0
var radius := 11.0
var visual_scale := 1.0       # 只放大立绘、不改变碰撞；武松双虎用它做得明显大于人物
var aggro_range := 200.0

var battle = null           # SagaBattle（不加类型注解避免循环引用）
var encounter = null        # 可选的房间伤害规则，不接管出手、命中、护盾和死亡流程
var uninterruptible := false  # 仅由明示不可打断的攻势开关。伤害、破甲、易伤仍然生效。
# 关口只对梁山陆路英雄开放。门建好、倒塌或读档后都从主地图实时取通道。
var map: GameMap = null:
	get:
		if is_hero and faction == FACTION_LIANG and movement_profile == "land" and map and map.hero_route:
			return map.hero_route
		return map
var _track_combat_stats := false   # 生成时缓存模式开关，受击热路径不做动态属性查询

# 经济（遭遇战）：工人采集 / 资源点
var is_worker := false       # 喽啰：可采集/建造
var is_resource := false     # 资源点（金矿/林木）
var res_kind := ""           # "gold" / "wood"
var res_left := 0.0          # 资源点剩余储量
var _gold_miner: SagaUnit = null # 金矿专用：当前在矿口开采的农民（金矿一次只许一人进，木头不限）
var _gold_waiters: Array = [] # 金矿等待队列：保证多名工人轮流进矿，不让后到者永久饿死
var _queue: Array = []       # 行动队列（Shift 排队）
var _gather_node: SagaUnit = null
var _drop: SagaUnit = null
var _carry_kind := ""
var _carry_amt := 0.0
var _gather_t := 0.0
const GATHER_CAP := 10.0
const GATHER_PER_TICK := 10.0
const GATHER_TICK := 1.6
# 建造（建筑施工）
var is_constructing := false
var _pending_build := false   # 工地「虚影」态：已下单但工人未到、未真正起建——不挡路、不可被攻击、半透显示；工人到场起第一锤才转实体
var build_progress := 0.0
var build_time := 0.0
var _build_site: SagaUnit = null

# 驻军（经典RTS式 garrison）：单位可进入箭楼/聚义厅躲避并增援（远程兵增加塔的箭量）
var garrisoned := false        # 已驻入某建筑（隐身、不可被选/被打、停止一切活动）
var garrison_holder: SagaUnit = null  # 驻入的建筑
var _garrison_dest: SagaUnit = null   # 正前往驻入的目标建筑
var passengers: Array = []     # 仅建筑：当前驻军单位列表
var garrison_cap := 0          # 仅建筑：驻军容量
# 生产（建筑训练队列）+ 集结点
var _train_queue: Array = []
var _player_train_until := 0   # 玩家明确下达的队列在全托管时仍然保留。
var production_blocked := false
var _production_retry := 0.0
var _train_t := 0.0
var rally := Vector2.ZERO
var has_rally := false
var rally_node: SagaUnit = null   # 集结点设在资源上时记住该资源点（含种类），新工人自动去采该类资源
var rally_kind := ""          # "gold" / "wood"：集结资源点采空后据此就近补位
var _repair_g := 0.0
var _repair_w := 0.0
var _research_key := ""
var _research_t := 0.0

var selected := false
var is_active := false       # 编队里「活动单位」（命令面板/Tab 指向的那个）
var inspected := false       # 「查看中」的敌方单位（只读高亮：红圈，不可下令）
var fog_visible := true      # 战争迷雾情报可见性；SagaBattle 再与镜头范围合并成 CanvasItem.visible
var passive := false        # 伏击/按兵不动：不主动索敌，待玩家下令或被攻击才出手
var stance := STANCE_AGGRO   # 作战姿态：进攻=追击索敌；守备=守阵地短追；据守=原地只打近敌
var _hold_order_active := false
var _hold_prev_stance := STANCE_AGGRO
var _patrol_a := Vector2.ZERO  # 巡逻端点 A/B（攻击移动来回）
var _patrol_b := Vector2.ZERO
var _patrolling := false
var hidden_in_reeds := false
var buff_atk := 1.0
var buff_speed := 1.0
var face_left := false
var group_nums: Array = []  # 所属编队号（升序，可同属多队），显示在单位右下角

# 主动技能（兼容字段：ability = 第一个技能槽 id）
var ability := ""           # 技能 id，"" = 无
var ability_cd := 0.0       # 冷却时长（槽0）
var _ability_t := 0.0       # 当前剩余冷却（槽0，兼容用）
# 英雄技能槽（多技能 + 经典RTS式升级）：[{id, rank, cd_t, passive}]
var ability_slots: Array = []
var inventory: HeroInventory = null   # 六格单局物品栏；非英雄保持 null，空栏零事件开销
var _hero_leveled := false  # 自由模式英雄：经验升级 + 技能点学习
var hero_level := 1
var hero_xp := 0.0
var skill_points := 0
var auto_micro := false      # 托管：自动放招 + 自动加点 + 走位/退守/索敌（per-unit 开关，PC/移动端通用）
var ai_tick_phase := 0  # Assigned by SagaBattle from successful mobile-unit spawn order.
var _ai_dest := Vector2.INF  # 托管移动去抖：上次下发的移动落点（同向不重发，免得每次决策都重算路径、朝向抖）
var _base_atk := 0.0
var _campaign_atk_add := 0.0 # 战役额外拳力，重算英雄属性时仍独立有效
var _base_hp := 0.0
var _base_speed := 0.0
var _base_defense := 0.0
# 技能临时增益
var temp_atk := 1.0
var _temp_atk_t := 0.0
var _temp_atk_source := ""
var temp_atk_add := 0.0     # 临时「平攻加成」（李逵暴走 +30 攻击；与 temp_atk 乘区分开，可叠加）
var _temp_atk_add_t := 0.0
var _temp_atk_add_source := ""
var temp_speed := 1.0
var _temp_speed_t := 0.0
var _temp_speed_source := ""
# 同时存在两种持续时间时，减速占用原槽以供净化、控制判定和攻击特性读取。
# 加速单独计时、相乘，减速结束才移回原槽。未重叠时沿用旧档字段。
var _parallel_haste := 1.0
var _parallel_haste_t := 0.0
var _parallel_haste_source := ""
# 只在施加或刷新时记录完整时长。不要在 HUD 选中单位时重新开始计时。
var _status_spans: Dictionary = {}
var _temp_move_boost := 1.0   # 独立于减速的限时移速增益（花荣 Q），两者相乘才不会互相覆盖
var _temp_move_boost_t := 0.0
var _stun_t := 0.0          # 眩晕（踩地板控制）剩余时长：>0 时本帧不移动/不攻击/不索敌
var temp_lifesteal := 0.0
var _temp_lifesteal_t := 0.0
var _lifesteal_source := ""  # 只记录当前生效技能的演出归属，物品和旧档留空
var cav_ls_chance := 0.0    # 林冲被动·猎骑：击中骑兵触发吸血的概率
var cav_ls_frac := 0.0      # 触发时按伤害多少比例吸血
# 林冲 W·回马枪：减伤沿用通用多来源池；这里仅记录 2 秒内尚未触发的首次近身反刺。
var _lin_guard_t := 0.0
var _lin_guard_rank := 0
var _lin_guard_used := false
# 林冲 E·枪势：同一目标连续普攻叠层，骑兵每击两层；满层当刀结算额外伤害与实际伤害回血。
var lin_spear_rank := 0
var _lin_spear_target_id := 0
var _lin_spear_stacks := 0
var _lin_spear_t := 0.0
var _buff_glow := 0.0       # 受增益时的金色辉光
# 召唤物：到期自动消散（>0 时倒计时，归零即消失）。is_summon 标记（不计人口、攻击表演）
var is_summon := false
var summon_kind := ""       # "tiger"/"dragon" → 驱动专属绘制
var _summon_ttl := 0.0      # >0 = 限时召唤物剩余存活；0 = 永久（虎）
var summoner_entity:=0     # 同一兵组可包含多位同名敌将，召唤物的替换按实体区分。
var stat_owner_key := ""    # 驻守战统计归属：召唤物/幻象的伤害与击杀计入召唤英雄 key
var stat_ability_id := ""   # 由主动召唤技产生时记录技能 id；召唤物后续普攻归到该主动技能
# 三碗不过岗（武松 W）：移动/攻速在 [lo,hi] 间随机波动，按 _drunk_reroll 周期重掷
var _drunk_t := 0.0
var _drunk_lo := 1.0
var _drunk_hi := 1.0
var _drunk_reroll := 0.0
var _drunk_move := 1.0      # 当前随机移动倍率
var _drunk_atk := 1.0       # 当前随机攻速倍率
# 醉神大闹快活林（武松 R）：学会后常驻分裂；主动时物理免疫 + 有效普攻叠攻 + 结束转血
var _phys_immune_t := 0.0
var _absorbed_phys := 0.0   # 物免期间被普通攻击「挡下」的累计伤害
var _drunk_god_bonus_per_hit := 0.0
var _drunk_god_stacks := 0
var _drunk_god_max_stacks := 5
# 护甲削减（武松 E·双戒刀）：临时降低目标防御
var _def_down := 0.0
var _def_down_t := 0.0
# 致盲（武松 E·双戒刀附带）：>0 时本单位攻击必失（不结算伤害、不吸血）
var _blind_t := 0.0
# 概率障目（公孙胜 Q·黑雨）：与“攻击必失”的完全致盲分开计时，避免两种强度互相覆盖。
var _attack_miss_chance := 0.0
var _attack_miss_t := 0.0
# 通用减速光环：每帧由 _aura_pass 写入；<1 = 受敌方减速光环影响。slow_aura_r>0 时自身画光环环
var aura_slow := 1.0
var slow_aura_r := 0.0
# ===== 技能新原语状态（护盾/沉默/攻速/暴击/闪避/攻击携带）=====
# The source and original pool drive the shield material only. No hit direction is saved.
var _shield_ability := ""
var _shield_peak := 0.0
var _shield := 0.0          # 护盾吸收池：take_damage 先扣盾再扣血
var _shield_t := 0.0        # 护盾剩余时长（到点清盾）
var _silence_t := 0.0       # 沉默：>0 时不可主动施法（被动不受影响）
var _root_t := 0.0          # 缠绕：>0 时不能移动，但可以攻击/施法（root）
var _disarm_t := 0.0        # 缴械：>0 时不能普攻，但可以移动/施法（disarm）
var _taunt_t := 0.0         # 嘲讽：>0 时被迫攻击 _taunt_src（无视原目标/玩家指令/AI），优先级低于眩晕
var _taunt_src: SagaUnit = null
var _channel_t := 0.0       # 引导施法：>0 时定身、不索敌/不普攻（battle._channel_pass 逐 tick 结算）；被眩晕/沉默打断
var _channel_dur := 0.0     # 引导总时长（画头顶引导进度条用）
var _invis_t := 0.0         # 主动隐身：>0 时不可被索敌/指向（己方半透可见），攻击/施法即破隐
var _invis_strike_bonus := 0.0   # 破隐首击的额外纯伤（进入隐身时设定）
var _invis_strike_pending := 0.0 # 已破隐、待下一击兑现的加成（_attack 设置 → _deal_hit 消费）
var _hex_t := 0.0           # 变形术(hex)：>0 时画"小猪替身"（沉默+缴械+减速由 apply_hex 一并挂上）
var _form_t := 0.0          # 变身(transform)：>0 时处于临时形态（燕顺狼形/朱仝龙形）——换攻/攻速/移速/体型/染色
var _form: Dictionary = {}       # 当前形态修正表（recompute 时叠加 atk/hp/射程；到期还原）
var _form_backup: Dictionary = {} # 进入变身前的原始 atk_cd/base_speed/radius/modulate（到期恢复）
var _order_serial := 0      # 替代指令序号：Shift追加不改变它，走近施法只向明确改令让路。
var temp_atkspeed := 1.0    # 临时攻速倍率（>1 出手更快），_attack 并入 _cd
var _temp_atkspeed_t := 0.0
var _atkspeed_source := ""
var _attack_speed_slow := 1.0   # 敌方攻速压制（<1）；与自身攻速增益相乘，黑雨等控制不会被增益池吃掉
var _attack_speed_slow_t := 0.0
var _aura_atkspeed := 1.0   # 义旗等区域攻速光环；与普通限时攻速取较高者，不相乘
var _aura_atkspeed_sources: Dictionary = {}   # source_id → {mult,t}，重叠旗独立到期并正确降档
# 被动衍生（_recompute_hero_stats 每次先重置再按已学被动累加）
var atkspeed_mult := 1.0    # 被动攻速倍率
var skill_cd_mult := 1.0    # 行装，只影响本人的招式和充能，不改本场技能表
var _tide_slot := -1
var crit_chance_bonus := 0.0
var crit_mult_bonus := 0.0
var _critical_slot := -1  # 使用最终暴击档的被动。装备、反伤与次目标不参与本次掷骰。
var evasion := 0.0          # 闪避概率（被攻击时整下闪开）
var _temp_evasion := 0.0    # 限时闪避（花荣 Q）；与被动闪避相加后封顶 95%
var _temp_evasion_t := 0.0
var bash_chance := 0.0      # 攻击附带眩晕概率
var bash_dur := 0.0
var on_hit_slow := 0.0      # 攻击附带减速（orb）
var on_hit_slow_dur := 0.0
var on_hit_dmg := 0.0       # 攻击附带额外纯伤
# 易伤（樊瑞 W·摄魂咒）：>0 时本单位受到的一切伤害放大 (1+_dmg_amp) 倍，到点失效
var _dmg_amp := 0.0
var _dmg_amp_t := 0.0
# 忠义旗等区域护阵：受到的一切伤害按比例减免；多个来源只取最高值，不叠乘。
var _passive_reduction := 0.0   # 战役常驻减伤，与临时来源取最高值
var _damage_reduction := 0.0
var _damage_reduction_t := 0.0
var _damage_reduction_sources: Dictionary = {}   # source_id → {amount,t}，高阶旗离开后可正确降到仍生效的低阶旗
var _stats_mitigation_t := 0.0   # >0 时减伤挡下的数值也计入本英雄「承伤」（李逵 Q）
# 冲锋（李逵 W·矢量单击）：蓄力→猛冲，沿途撞伤。窗口期独立于普通状态机。
const CHARGE_SPEED := 560.0
var _charge_t := 0.0        # 蓄力倒计时（>0 原地不动）
var _charge_dash := 0.0     # 冲刺剩余时长（>0 高速平移）
var _charge_dir := Vector2.ZERO
var _charge_dmg := 0.0
var _charge_ability_id := ""
var _charge_slow := 0.0
var _charge_slow_dur := 0.0
var _charge_stun := 0.0
var _charge_width := 50.0
var _charge_hit: Array = [] # 本次冲刺已撞过的单位（每人只撞一次）
var _charge_phys_immune := false   # 李逵 W：蓄力+冲刺窗口物理免疫；不复用武松物免转血
# 花荣 E·五连珠：接下来五次平攻锁定该目标并无视攻击距离；玩家下新命令仍可主动打断。
var _hua_lock_target: SagaUnit = null
var _hua_lock_shots := 0
const HERO_MAX_LEVEL := 12   # 满级 12 → 共 12 技能点（4 技能 ×3 级，可全点满）

var _state := ST_IDLE
var _path := PackedVector2Array()
var _path_i := 0
var _path_revision := -1
var _amove_dest := Vector2.ZERO
var _resume_amove := false
var _target: SagaUnit = null
var _follow_target: SagaUnit = null
var _follow_offset := Vector2.ZERO
var _chase_intent := CHASE_AUTO
var _group_cap := 0.0       # 成队行军时的速度上限（取队伍最慢成员），>0 时生效，让一队人不散开
var _march_id := 0         # 同一次玩家行军指令共享。0 表示单人或有独立速度约束的剧情命令。
var _home := Vector2.ZERO   # 玩家单位的驻守点：追击后自动归位
var _has_home := false
var _cd := 0.0
var _repath := 0.0
var _acq_t := 0.0           # 待机索敌限流计时（每 ~0.12s 重扫一次最近敌人，省得兵海每帧全员索敌）
var _manual_stop_t := 0.0  # 仅玩家 S / 停止按钮。按战斗时钟保存，AI、剧情与 H 不添加等待。
var _flash := 0.0
var _muzzle_t := 0.0        # 防御塔开火闪光剩余时长（转向炮口闪一下）
var _tower_aim := Vector2i(1, 1)   # 防御塔当前朝向格(8 向图)；目标丢失后短暂保持，避免「攻击后朝向闪回正面」
var _tower_aim_hold := 0.0  # 朝向保持计时：>0 时即便暂无目标也维持上次开火方向
var _stuck_t := 0.0
var _idle_push_t := 0.0     # 进攻方(官军)呆住计时：闲置太久没目标 → 重新攻击移动压向聚义厅
var _blocker_check_t := 0.0  # 堵路建筑解析限流：单位最快每 0.5 秒问一次
var _chasing_path_blocker := false
var _eject_t := 0.0         # 建筑占地弹出检查限流（10Hz）：兜传送类落点落进占地
var _block_rp := 0.0        # 撞封格重寻节流：路径被新建筑截断时最多每 0.45s 重寻一次
var _burn_t := 0.0          # 建筑受损起火动画计时（血量<65% 起火苗，<35% 大火浓烟）
var manual_order_t := 0.0   # 手动指令保护期(秒)：>0 时托管 AI 不得覆盖玩家刚下的指令
var manual_order_active := false # 手动指令链未完成前，托管不得因固定超时抢回控制
# 任务交互意图与普通手动指令分开：只有实际解析为移动的右键才会写入目标点；攻击、停驻、巡逻和脚本移动都不会触发任务区。
var mission_order_active := false
var mission_order_arrival_t := 0.0
var mission_order_target := Vector2.INF
var mission_order_token := 0
var _move_retry := 0        # ST_MOVE/ST_AMOVE 路径耗尽重寻计数：同一地点反复重寻视为目的地不可达
var _move_retry_pos := Vector2.ZERO
var _last_pos := Vector2.ZERO
const MOVE_STALL_SECONDS := 1.5
const MOVE_PROGRESS_DISTANCE := 2.0
const PATROL_RETRY_DELAY := 2.0
const HOLD_SEPARATION_SHARE := 0.025 # 据守仍保留少量软让路，不把窄口变成硬碰撞死锁。
var _combat_cool := 0.0  # 最近交战计时；梁山兵脱战后回血（主场休整）
var _hit_recent_t := 0.0 # 最近被敌方击中计时（托管磁滞：被打后扩大防区/搜索范围）
# 追击放弃：出攻击范围连续追同一目标却始终够不着(对方更快/在风筝) → 超时放手，改打就近威胁，
# 并在 _giveup_t 秒内不再重新锁定该目标(_giveup_id)，免得脑子立刻又把它锁回来一路追死。
var _falling_back := false
var _flank_id := 0
var _flank_at := Vector2.ZERO
var _chase_t := 0.0        # 当前目标「出范围追击」的累计时长（进入攻击范围即清零）
var _chase_last_id := 0    # 上一次 _do_chase 处理的目标 id（用于换目标时清零 _chase_t）
var _chase_best_distance := INF # Reset the give-up clock while actually closing on the target.
var _giveup_id := 0        # 刚放弃的目标 instance_id
var _giveup_t := 0.0       # 放弃冷却剩余：>0 时本单位拒绝再锁定 _giveup_id
const CHASE_GIVEUP := 2.2       # 出范围连续追击上限(秒)：超时仍够不着 → 放弃改打就近
const CHASE_GIVEUP_FAST := 1.1  # 目标比自己快(根本追不上) → 更早放弃
const GIVEUP_COOLDOWN := 2.5    # 放弃后多久内不再重锁同一目标

# 程序化动画：行走起伏/摇摆 + 攻击突刺 + 待机呼吸 + 死亡倒地 + 脚步扬尘
# 只记录状态机主动走的那一步。分离、击退与挤出建筑仍只改变坐标。
var motion_step := Vector2.ZERO
# 马身纵向也参与侧面接战的间距计算。停步后保留，随三维战局快照保存。
var _saddle_forward := Vector2.ZERO
var _stepped := false      # 本物理帧是否实际位移
var _move_blend := 0.0     # 行走动画权重（平滑启停）
var _tribute_wheel_angle := 0.0 # Transient visual phase; reset on restore, never a gameplay/save value.
var _anim_t := 0.0         # 步频相位
var _lunge := 0.0          # 攻击挥击进度（1→0），驱动出招动作
var _lunge_dir := Vector2.RIGHT
var _swing_kind := WK.SWORD
var _swing_speed := 3.6    # 挥击速度（衰减率），随武器不同
var _hit_at := 0.5         # 挥击进度降到此值时结算伤害（命中瞬间）
var _pending_target: SagaUnit = null
var _pending_done := true  # 本次挥击是否已结算
var _flinch := Vector2.ZERO # 受击退缩位移（逐帧衰减）
var _shi_en_hurt_t := 0.0 # 施恩/张团练/阮小七/刘唐两帧受击；保留字段名及序列化接口。
const SHI_EN_HURT_DUR := 0.18
var _gather_anim_t := 0.0   # 采集挥击节拍：每隔一拍做一次「砍/凿」动作（纯表演不结算）
var _harvest_pulse := 0.0   # 资源点被采时的摇晃强度（被工人凿一下→置 1，逐帧衰减）
var _cast_t := 0.0          # 施法抬手·蓄势倒计时（>0 时播放抬手姿+蓄能辉光）
var _cast_dur := 0.001      # 本次抬手总时长（归一化抬手进度用）
var _cast_color := Color(0.82, 0.86, 1.0)  # 蓄能辉光色（取自技能色）
var _cast_serial := 0       # 每次起手/打断递增；SagaBattle 用它淘汰同帧迭代中的过期待结算项
var _weapon := -1          # 缓存武器类型
var _idle_t := 0.0         # 待机呼吸相位（恒进）
var _real_frames := false  # 当前状态是否在播放真·逐帧（用于压低程序化叠加）
var _frame_directional := false # 当前实际帧是否来自四向资源；false时才允许旧素材水平镜像
var _animated_redraw_t := 0.0 # 兵海时受击/状态/死亡动画的重绘节流；移动动画仍逐帧
var _queued_redraw_frame := -1
var _dying := false        # 死亡动画进行中（已脱离战斗，待倒地淡出后释放）
var _death_t := 0.0
var _death_lean := 1.0     # 倒地方向（屏幕左右）
var _dust: Array = []      # 脚步扬尘 [{x,y,t}]
const MOVE_SCALE := 0.66      # 全局移动速度系数：放慢行军节奏（不影响任何「走时」/冷却，那些走真实秒）
const DEATH_DUR := 1.4   # 死亡动画时长（秒）：放慢倒地，看清逐帧（原 0.7 太快）
const DUST_DUR := 0.36
# These units have authored four-direction attack frames. Their
# body motion and weapon pose already live in the bitmap, so the legacy whole-
# sprite swing and procedural weapon trail must not be layered on top.
const AUTHORED_DIRECTION4_ATTACK_KEYS := {
	"gongsun_sheng": true,
	"ruan_xiaoer": true,
	"ruan_xiaowu": true,
	"liu_tang": true,
	"ruan_xiaoqi": true,
	"zhang_tuanlian": true,
	"shi_en": true,
	"wu_song": true,
	"guan_zhanzi": true,
	"guan_dao": true,
	"guan_gong": true,
	"guan_jingqi": true,
	"guan_qi": true,
	"song_jiang": true,
	"lin_chong": true,
	"sun_li": true,
	"hu_sanniang": true,
	"hu_yanzhuo": true,
	"wu_yong": true,
	"hua_rong": true,
	"yang_zhi": true,
	"lu_junyi": true,
	"guan_sheng": true,
	"qin_ming": true,
	"chao_gai": true,
	"siege_cata": true,
	"zhu_qi": true,
	"zhu_gong": true,
	"zhu_keke": true,
	"gou_lian": true,
	"lian_huan_ma": true,
	"xu_ning": true,
	"han_tao": true,
}


func setup(p_key: String, def: Dictionary, p_faction: int, p_battle, p_map: GameMap) -> void:
	key = p_key
	movement_profile = String(def.get("movement_profile", "land"))
	art_variant = String(def.get("art_variant", ""))
	defeat_outcome = String(def.get("defeat_outcome", ""))
	display_name = def.get("name", p_key)
	faction = p_faction
	max_hp = float(def.get("hp", 100))
	hp = max_hp
	atk = float(def.get("atk", 10))
	atk_cd = float(def.get("cd", 1.0))
	atk_range = float(def.get("range", 24))
	base_speed = float(def.get("speed", 70))
	is_ranged = bool(def.get("ranged", false))
	can_melee_switch = bool(def.get("melee_switch", false))
	is_cavalry = bool(def.get("cavalry", false))
	bonus_vs_cav = float(def.get("bonus_cav", 1.0))
	defense = Defs.armor_for(key, def)   # 护甲：def 显式 > ARMOR 表 > 角色兜底；仅减普通攻击，技能不吃
	is_hero = bool(def.get("hero", false))
	is_building = bool(def.get("building", false))
	is_captive = bool(def.get("captive", false))
	is_objective = bool(def.get("objective", false))
	is_noncombat = bool(def.get("noncombat", false))
	is_worker = bool(def.get("worker", false))
	if is_worker:
		base_speed *= 1.1   # 工人移速 +10%：采集来回更跟脚
	is_resource = def.has("res_kind")
	res_kind = String(def.get("res_kind", ""))
	res_left = float(def.get("res_amount", 0))
	garrison_cap = int(def.get("garrison_cap", 0))
	setup_def = def
	aura = String(def.get("aura", ""))
	aura_radius = float(def.get("aura_r", 170))
	aura_power = float(def.get("aura_p", 1.0))
	ability = String(def.get("ability", ""))
	radius = float(def.get("radius", 13.0 if is_hero else 11.0))
	visual_scale = maxf(0.25, float(def.get("visual_scale", 1.0)))
	build_time = float(def.get("build_time", 0))
	# 防御塔=带攻击的建筑：也要索敌；资源点/纯建筑不索敌
	aggro_range = maxf(200.0, atk_range + 50.0) if (not is_building or atk > 0.0) else 0.0
	battle = p_battle
	map = p_map
	# Mobile units and heroes share one two-submission terrain-shadow batch owned
	# by SagaBattle.world. Buildings/resources keep their authored texture outlines
	# through the local draw route below.
	_track_combat_stats = p_battle != null and bool(p_battle.get("track_hero_combat_stats"))
	# 出战身份决定属性，阵营只决定敌友关系。保留关卡专门改写的攻击和非战斗角色。
	if uses_hero_traits() and Defs.UNITS.has(key):
		if atk==float(Defs.UNITS[key].get("atk",0.)):atk=HeroTraits.opening(key,atk)
		_apply_hero_interval()
	_base_atk = atk
	_base_hp = max_hp
	_base_speed = base_speed
	_base_defense = defense
	if is_hero:
		inventory = HeroInventory.new(self)
		_init_ability_slots(def)


func _apply_hero_interval()->void:
	if HeroTraits.INTERVAL.has(key) and is_equal_approx(atk_cd,Defs.UNITS[key].cd):
		atk_cd=HeroTraits.INTERVAL[key]

func uses_hero_traits()->bool:
	return is_hero and faction in [FACTION_LIANG,FACTION_GUAN] and not (is_noncombat or is_captive or is_building or is_summon or is_resource)


func has_target() -> bool:
	return _target != null


## 表现层使用。正在回刀或等待下一击时，不能因掉血而反复插入整身受击姿势。
func in_attack_motion() -> bool:
	return _lunge > 0.0 or (_state == ST_CHASE and is_instance_valid(_target)) \
			or _cast_t > 0.0 or _channel_t > 0.0 or _charge_t > 0.0 or _charge_dash > 0.0


## 该目标当前是否被本单位「放弃冷却」拉黑（刚追不上放手，短时间内别再锁它）。
func chase_blocked(v: SagaUnit) -> bool:
	return v != null and _giveup_t > 0.0 and v.get_instance_id() == _giveup_id


func is_idle_worker() -> bool:
	return is_worker and hp > 0.0 and not is_captive and story_outcome.is_empty() and not garrisoned \
		and _state == ST_IDLE and _queue.is_empty() and _target == null


func set_selected(v: bool) -> void:
	if selected != v:
		selected = v
		if not v:
			is_active = false
		_request_redraw()


## 查看高亮：被「查看」的敌方单位画红圈（区别于己方绿圈），只读不可下令。
func set_inspected(v: bool) -> void:
	if inspected != v:
		inspected = v
		_request_redraw()


## 活动单位高亮：Tab/命令面板当前指向的那个（编队里多于一个时才标，便于「确定是哪个」）
func set_active(v: bool) -> void:
	if is_active != v:
		is_active = v
		_request_redraw()


## 公开指令入口：Shift 排队（queued=true 追加队列，否则清空队列立即执行）。
func _queue_march(kind: String, pos: Vector2, queued: bool, group_cap: float, march_id: int) -> void:
	var order := {"kind": kind, "pos": pos, "group_cap": group_cap}
	if march_id > 0:
		order["march_id"] = march_id
	_enqueue(order, queued)


func order_move(pos: Vector2, queued := false, group_cap := 0.0, march_id := 0) -> void:
	_queue_march("move", pos, queued, group_cap, march_id)


## Queue the final leg of a scripted route whose existing mission order targets this point.
func queue_mission_move(pos: Vector2) -> void:
	_enqueue({"kind": "move", "pos": pos, "group_cap": 0.0, "continues_mission_order": true}, true)


## 跟随只记录友军引用，不占用敌方攻击目标，也不给任务交互发到达凭证。
func can_follow(leader: SagaUnit) -> bool:
	if not is_instance_valid(leader) or leader == self or leader.hp <= 0.0 or leader.faction != faction \
			or leader.is_queued_for_deletion() or leader.is_building or leader.is_resource or leader.is_captive \
			or leader.is_noncombat or leader.is_objective or leader.garrisoned or leader.story_outcome != "" \
			or leader.movement_profile != movement_profile:
		return false
	# 下令和出队时拦截互相跟随，已经失效的链头由各单位在下一帧清理。
	var seen := {self: true}
	var next := leader
	while is_instance_valid(next):
		if seen.has(next): return false
		if next._state != ST_FOLLOW: break
		seen[next] = true
		next = next._follow_target
	return true


func order_follow(leader: SagaUnit, queued := false, offset := Vector2.ZERO) -> void:
	if can_follow(leader):
		_enqueue({"kind": "follow", "target": leader, "offset": offset}, queued)


func _begin_follow(leader: SagaUnit, offset: Vector2) -> void:
	_follow_target = leader
	_follow_offset = offset
	_target = null
	_resume_amove = false
	_chasing_path_blocker = false
	_chase_intent = CHASE_AUTO
	_group_cap = 0.0
	_path = PackedVector2Array()
	_path_i = 0
	_repath = 0.0
	_state = ST_FOLLOW


func _do_follow(delta: float) -> void:
	var leader := _follow_target
	var live := is_instance_valid(leader) and not leader.is_queued_for_deletion() and leader.hp > 0.0 \
		and not leader.garrisoned and not leader.is_captive and leader.story_outcome == "" \
		and leader.faction == faction and leader.movement_profile == movement_profile
	if live:
		# 进入跟随距离后留一点余量，队长小幅调整不会让队友反复起停。
		var resting := _path_i >= _path.size()
		var goal := leader.position + _follow_offset
		var gap := radius + leader.radius + 12.0
		if _follow_offset != Vector2.ZERO:
			if map._segment_open(leader.position, goal, movement_profile):
				gap = radius + 3.0
			else:
				# 队长靠墙或过桥时优先跟上，不追到墙后或水里。
				goal = leader.position
				gap = maxf(gap, _follow_offset.length())
		if resting: gap += 12.0
		var close := position.distance_squared_to(goal) <= gap * gap \
			and map._segment_open(position, goal, movement_profile)
		if not close:
			_repath -= delta
			if _repath <= 0.0 and (resting or _path[-1].distance_squared_to(goal) > 196.0):
				if position.distance_squared_to(goal) <= (14.0 * GameMap.CELL) ** 2 and map._segment_open(position, goal, movement_profile):
					_path = PackedVector2Array([goal])
					_path_i = 0
				elif _path_i + 1 < _path.size() and map._segment_open(_path[-2], goal, movement_profile):
					# 队长还在移动，原路线经过的门没变，只更新出口后的终点。
					_path[-1] = goal
				else:
					_path = map.find_path(position, goal, faction, movement_profile)
					_path_i = 0
				_repath = 0.75 if _path.is_empty() else 0.18 + 0.02 * (entity_id % 4)
			if _path_i < _path.size(): _follow_path(delta)
			return
		if not _path.is_empty():
			_path = PackedVector2Array()
			_path_i = 0
			_repath = 0.0
		if _queue.is_empty(): return
	# 目标离场或追上队友后有下一条命令，立即交接。
	_follow_target = null
	_follow_offset = Vector2.ZERO
	_path = PackedVector2Array()
	_path_i = 0
	_home = position
	_has_home = true
	_done_order()


func order_attack(t: SagaUnit, queued := false, explicit := false) -> void:
	if t == null:
		return
	_enqueue({"kind": "attack", "target": t, "explicit": explicit}, queued)


func order_amove(pos: Vector2, queued := false, group_cap := 0.0, march_id := 0) -> void:
	_queue_march("amove", pos, queued, group_cap, march_id)


func order_gather(node: SagaUnit, queued := false) -> void:
	if node == null:
		return
	_enqueue({"kind": "gather", "target": node}, queued)


## 停止/原地待命：清空指令、放弃目标、就地驻守（用于 S 键）
func order_stop(player_stop := false) -> void:
	if is_building:
		return
	_manual_stop_t = 0.35 if player_stop and faction == FACTION_LIANG and not is_worker else 0.0
	if _manual_stop_t > 0.0: _acq_t = 0.0
	_interrupt_strike()
	clear_mission_order_intent()
	_order_serial += 1
	_cancel_hold_order()
	cancel_cast_windup()
	_break_channel()
	_queue.clear()
	_patrolling = false
	_follow_target = null
	_follow_offset = Vector2.ZERO
	_target = null
	_clear_hua_lock()
	_resume_amove = false
	_chase_intent = CHASE_AUTO
	_group_cap = 0.0
	_march_id = 0
	_home = position
	_has_home = true
	_path = PackedVector2Array()
	_state = ST_IDLE


## 经典 RTS 的 Hold Position：临时原地据守；下一条明确命令恢复进入 H 前的姿态。
func order_hold_position() -> void:
	if is_building or is_worker:
		return
	_cancel_hold_order()
	order_stop()
	_hold_prev_stance = stance
	stance = STANCE_HOLD
	_home = position
	_has_home = true
	_hold_order_active = true


## 巡逻：在当前位置与 pos 之间用「攻击移动」来回，沿途交战（用于 P 键）
func order_patrol(pos: Vector2, queued := false, group_cap := 0.0, march_id := 0) -> void:
	if is_building or is_worker:
		return
	_queue_march("patrol", pos, queued, group_cap, march_id)


func _begin_patrol(pos: Vector2) -> void:
	# A queued patrol starts where its preceding order actually finished.
	_patrol_a = position
	_patrol_b = pos
	_clear_hua_lock()
	_home = position
	_has_home = true
	_patrolling = true
	_begin_amove(pos, true)


func set_stance(s: int) -> void:
	if is_building or is_worker:
		return
	_manual_stop_t = 0.0
	_hold_order_active = false
	stance = s
	# 切到守备/据守时把当前位置定为阵地锚点，便于短追后归位
	if s != STANCE_AGGRO:
		_home = position
		_has_home = true


## H/据守的身体位置优先级，不限制明确攻击、嘲讽或正在行军的单位。
func is_holding_ground() -> bool:
	return stance == STANCE_HOLD and (_state == ST_IDLE \
		or (_state == ST_CHASE and _chase_intent == CHASE_AUTO))


static func shares_shore_escort_lane(a: SagaUnit, b: SagaUnit) -> bool:
	# A scripted march can pass friendly dock formations without displacing them.
	# Enemy blocking and map navigation still use the normal movement rules.
	return a.faction == b.faction and (a._marching_shore_prisoner() or b._marching_shore_prisoner())


func _marching_shore_prisoner() -> bool:
	if not is_noncombat or key != "gao_qiu" or _state != ST_MOVE:
		return false
	var link: Variant = get_meta(SHORE_ESCORT_ORDER, [])
	return link is Array and link.size() == 3 and link[0] == entity_id and link[1] == _order_serial


func is_player_marching() -> bool:
	return (_march_id > 0 or manual_order_active) and (_state == ST_MOVE or _state == ST_AMOVE or _state == ST_FOLLOW)


## 零号还用于独立限速的护送等剧情。只有玩家直接下令的单人行军才各自算一列。
func _solo_column() -> bool:
	return _march_id == 0 and manual_order_active and faction == FACTION_LIANG and _group_cap <= 0.0 \
			and (_state == ST_MOVE or _state == ST_AMOVE) and not _patrolling and not is_noncombat \
			and not is_captive and not is_objective and story_outcome.is_empty() and not has_meta(SHORE_ESCORT_ORDER)


func _another_column(other: SagaUnit) -> bool:
	if _march_id != other._march_id: return true
	return other != self and _solo_column() and other._solo_column()


## 门外预让与门内分离采用相同先后。两条单人令用存档稳定的实体号打破平局。
static func _passes_first(a: SagaUnit, b: SagaUnit) -> bool:
	return a._march_id < b._march_id if a._march_id != b._march_id else a.entity_id < b.entity_id


static func march_clearance(mover: SagaUnit, other: SagaUnit, distance: float) -> float:
	# 只在普通友军之间为归队者让出通道。站稳后恢复完整间距，据守和敌方不受影响。
	if mover.is_player_marching() \
			and other._state == ST_IDLE and mover.faction == other.faction and mover._path_i == mover._path.size() - 1:
		return distance * 0.6
	return distance


func _fixed_position() -> bool:
	return base_speed <= 0.0 or _root_t > 0.0 or _stun_t > 0.0 or _cast_t > 0.0 or _channel_t > 0.0 or _charge_t > 0.0 \
			or (_lunge > 0.0 and not _pending_done)


func walking_route() -> bool:
	# 分离时只看实际的下一段路，不依赖指令来源或编队号。留着旧路点的施法者、交战者和在岗工人不能让道。
	if _path_i >= _path.size() or _fixed_position():
		return false
	if _state == ST_MOVE or _state == ST_AMOVE or _state == ST_FOLLOW:return true
	if _state == ST_CHASE:
		return is_instance_valid(_target) and _target.hp > 0.0 and not is_holding_ground() and not _at_attack_position()
	if not is_worker:return false
	if _state == ST_GATHER:
		return is_instance_valid(_gather_node) and _gather_node.res_left > 0. \
			and not preload("res://chronicle/defense/mine_access.gd").can_gather(self,_gather_node)
	if _state == ST_RETURN and is_instance_valid(_drop):
		var half := int(_drop.get_meta("fhalf",1))
		var reach := maxf(_drop.radius,float((half+1)*GameMap.CELL)*1.5)+radius+8.
		return not _at_structure(_drop,half,reach)
	return false


func _at_attack_position() -> bool:
	if has_hua_locked_attack(_target): return true
	return position.distance_to(_target.position) <= atk_range + radius + _target.radius if is_ranged else _melee_target_in_range(_target)


## 最后一步跨进射程的追兵已不再有路点。让主动靠近的一方退开，
## 避免与站稳的战友平分位移，打断他已开始的挥击。
func closing_on_ally(away: Vector2) -> bool:
	return _state == ST_CHASE and motion_step.dot(away) < -.02 \
			and not is_holding_ground() and not _fixed_position()


func protects_position() -> bool:
	if is_holding_ground() or _fixed_position(): return true
	if _state == ST_CHASE and is_instance_valid(_target) and _target.hp > 0.0:
		return _at_attack_position()
	return _state == ST_GATHER and preload("res://chronicle/defense/mine_access.gd").can_gather(self,_gather_node)


## 自己已经站稳的友军可以给后续纵队腾出半个身位。越靠外，后续的让位
## 越多由过路者绕行承担。向原位挪动不减力，守备、采集和作战保留各自的规则。
static func idle_separation_share(holder: SagaUnit, here: Vector2, push: Vector2) -> float:
	if holder._state != ST_IDLE or not holder._has_home or holder.is_worker:
		return HOLD_SEPARATION_SHARE
	var drift := here - holder._home
	if drift.dot(push) <= 0.0:
		return HOLD_SEPARATION_SHARE
	var radius2 := holder.radius * holder.radius
	return HOLD_SEPARATION_SHARE * (1.0 - 0.9 * smoothstep(radius2 * 0.25, radius2, drift.length_squared()))


## 单列口两人并行会把彼此推回两侧墙角。只改友军分离量的分配，
## 先行者不被后排挤偏，避让者仍由 separate_body 做地形和建筑扫掠。
static func _single_file_offset(a: SagaUnit, a_pos: Vector2, b: SagaUnit, b_pos: Vector2,
		away: Vector2, overlap: float, aw: float, lane: Rect2) -> Vector4:
	var axis := Vector2.RIGHT if lane.size.x > 0.0 else Vector2.DOWN
	var center := lane.get_center()
	var half := lane.size.dot(axis) * 0.5
	var goal_a := (a._path[-1] - center).dot(axis)
	var goal_b := (b._path[-1] - center).dot(axis)
	if absf(goal_a) < half or absf(goal_b) < half: return Vector4.ZERO
	var pa := (a_pos - center).dot(axis)
	var pb := (b_pos - center).dot(axis)
	var a_first: bool
	var yield_step := Vector2.ZERO
	if goal_a * goal_b > 0.0:
		# 入口外同向归并和主动排队使用同一个优先级。若只沿通道轴排先后，
		# 贴墙的后排会反复把正在侧移入门的前排挤回墙角。入门后按前后次序。
		var forward := signf(goal_a)
		if pa * forward <= -half and pb * forward <= -half:
			var guide := center - axis * forward * maxf(0.0, half - GameMap.CELL * 0.5)
			var rank_a := a_pos.distance_squared_to(guide)
			var rank_b := b_pos.distance_squared_to(guide)
			a_first = a.entity_id < b.entity_id if rank_a == rank_b else rank_a < rank_b
		else:
			a_first = a.entity_id < b.entity_id if absf(pa - pb) < 1.0 else (pa - pb) * goal_a > 0.0
		yield_step = -axis * signf(goal_a) * minf(2.0, overlap) * (1.0 - absf(away.dot(axis)))
	else:
		# 迎面让同一条行军令的整队先过，避让者退到出口后才侧移。
		if (pa - pb) * goal_a > 0.0: return Vector4.ZERO
		a_first = _passes_first(a, b)
		if absf(pb if a_first else pa) >= half + (b.radius if a_first else a.radius):
			var side := axis.orthogonal()
			var across := side.dot((b_pos if a_first else a_pos) - center)
			yield_step = side * (1.0 if across >= 0.0 else -1.0) * minf(3.0, overlap)
	var shift := away * overlap * (-aw if a_first else 1.0 - aw)
	var da := shift if a_first else shift + yield_step
	var db := shift + yield_step if a_first else shift
	return Vector4(da.x, da.y, db.x, db.y)


static func march_passing_step(a: SagaUnit, a_pos: Vector2, b: SagaUnit, b_pos: Vector2, away: Vector2, overlap: float, aw:float, board:GameMap) -> Vector4:
	# 迎面相接时沿切线各走半步。严格对齐时双方都靠自己右侧，已有错位时顺着空隙通过。
	if a.faction != b.faction:return Vector4.ZERO
	if board.clearance and a.movement_profile == "land" and a.is_player_marching() and b.is_player_marching() \
			and (a._march_id > 0 or b._march_id > 0 or (a._solo_column() and b._solo_column())):
		var lane := board.clearance.passage_centerline(a_pos)
		if lane.size == Vector2.ZERO: lane = board.clearance.passage_centerline(b_pos)
		if lane.size != Vector2.ZERO:
			var offset := _single_file_offset(a, a_pos, b, b_pos, away, overlap, aw, lane)
			if offset != Vector4.ZERO: return offset
	var va := (a._path[a._path_i] - a_pos).normalized()
	var vb := (b._path[b._path_i] - b_pos).normalized()
	var closing := va - vb
	if va.dot(vb) > -0.65 or closing.dot(away) >= 0.0: return Vector4.ZERO
	var tangent := away.orthogonal()
	var turn := closing.dot(tangent)
	if turn < -0.15:tangent = -tangent
	if board.clearance and a.movement_profile=="land" and (board.clearance.close_to_wall(a_pos) or board.clearance.close_to_wall(b_pos)):
		var shoulder := tangent*((a.radius+b.radius+2.)*.5)
		if not board.body_open(a_pos,a_pos+shoulder,"land",a.radius) and not board.body_open(b_pos,b_pos-shoulder,"land",b.radius):
			if absf(turn)<=.15 and (board.body_open(a_pos,a_pos-shoulder,"land",a.radius) or board.body_open(b_pos,b_pos+shoulder,"land",b.radius)):
				tangent = -tangent
			else:
				# 单列窄口没有两肩的余量。固定编号的一方先过，另一方沿原路退至开阔处；最终位移仍走碰撞检查。
				var shift := away*overlap*(-aw if a.entity_id < b.entity_id else 1.-aw)
				return Vector4(shift.x,shift.y,shift.x,shift.y)
	var step := tangent * minf(1.5, overlap * 0.6)
	return Vector4(step.x,step.y,-step.x,-step.y)


## 一格门前站稳的同伴给后队空出门槛。只挪到原位侧面一小步，
## 双侧都没有空间时维持常规分离。地形、据守、作战与采集优先。
static func idle_door_position(holder: SagaUnit, at: Vector2, mover: SagaUnit, origin: Vector2,
		radial: Vector2, board: GameMap) -> Vector2:
	if not board.clearance or mover._march_id <= 0 or mover.movement_profile != "land" \
			or holder._state != ST_IDLE or not holder._has_home or holder.is_worker \
			or not holder.battle or not holder.battle.has_method("can_unit_step") \
			or holder.faction != mover.faction or holder.protects_position() or not mover.walking_route():
		return radial
	var lane := board.clearance.passage_centerline(holder._home)
	if lane.size == Vector2.ZERO: return radial
	var axis := Vector2.RIGHT if lane.size.x > 0.0 else Vector2.DOWN
	var half := lane.size.dot(axis) * 0.5
	var center := lane.get_center()
	var before := (holder._home - center).dot(axis)
	if absf(before) < half or absf(before) > half + GameMap.CELL: return radial
	axis *= -signf(before)
	if (origin - holder._home).dot(axis) >= mover.radius or (mover._path[-1] - center).dot(axis) < -half: return radial
	var side := axis.orthogonal()
	if (at - origin).dot(side) < 0.0: side = -side
	var offset := side * minf(holder.radius * 1.36, (holder.radius + mover.radius + 2.0) * 0.6)
	for shoulder in [holder._home + offset, holder._home - offset]:
		if not board.body_open(holder._home, shoulder, "land", holder.radius): continue
		var next := at.move_toward(shoulder, 1.0)
		if board.body_open(at, next, "land", holder.radius) and holder.battle.can_unit_step(holder, next):
			return next
	return radial


static func separation_yield_position(mover: SagaUnit, mover_pos: Vector2, holder: SagaUnit, holder_pos: Vector2,
		radial_pos: Vector2, overlap: float, nav_map: GameMap, anchored:=false) -> Vector2:
	# A radial weight alone makes a head-on friend push the holder at 2.5% speed
	# indefinitely. Add a small navigable tangent for friends, never enemy phasing.
	if mover.faction != holder.faction: return radial_pos
	if not anchored and not holder.is_holding_ground() and (not mover.is_player_marching() or holder._state != ST_IDLE): return radial_pos
	if not anchored and mover._state != ST_MOVE and mover._state != ST_AMOVE and mover._state != ST_CHASE and mover._state != ST_FOLLOW: return radial_pos
	var heading := Vector2.ZERO
	if mover._path_i < mover._path.size():
		heading = (mover._path[mover._path_i] - mover_pos).normalized()
	elif anchored and mover._state == ST_CHASE:
		heading = mover.motion_step.normalized()
	else: return radial_pos
	var away := (mover_pos - holder_pos).normalized()
	if heading.dot(away) > -0.2: return radial_pos
	var tangent := away.orthogonal()
	var turn := heading.dot(tangent)
	if turn < -0.001 or (absf(turn) <= 0.001 and mover.entity_id % 2 == 0): tangent = -tangent
	var step := minf(3.0, overlap if not holder.is_holding_ground() else overlap * 0.65)
	for side in [1.0, -1.0]:
		var candidate: Vector2 = radial_pos + tangent * step * side
		if nav_map.body_open(mover_pos, candidate, mover.movement_profile, mover.radius): return candidate
	return radial_pos


func order_build(site: SagaUnit, queued := false) -> void:
	if site == null:
		return
	_enqueue({"kind": "build", "target": site}, queued)


func order_repair(bld: SagaUnit, queued := false) -> void:
	if bld == null:
		return
	_enqueue({"kind": "repair", "target": bld}, queued)


func order_garrison(bld: SagaUnit, queued := false) -> void:
	if bld == null:
		return
	_enqueue({"kind": "garrison", "target": bld}, queued)


func clear_mission_order_intent() -> void:
	mission_order_active = false
	mission_order_arrival_t = 0.0
	mission_order_target = Vector2.INF
	mission_order_token = 0


func stamp_mission_order_intent(target: Vector2, token: int) -> void:
	clear_mission_order_intent()
	mission_order_target = target
	mission_order_token = token
	# 同格点击或不可达路径可能在 order_move 内同步收尾；仍只留一张短凭证，
	# 避免一个永不结束的 active 意图日后被脚本位移误用。
	if _state == ST_IDLE and _queue.is_empty():
		mission_order_arrival_t = 0.35
	else:
		mission_order_active = true


## Ordinary ground moves also receive an arrival token. Only a still-qualified
## task arrival may suspend automatic combat, never every right-click for 0.35s.
## This is read-only: the mission keeps ownership of finite renewal/cancellation.
func waiting_manual_mission_arrival() -> bool:
	if mission_order_arrival_t <= 0.0 or mission_order_token <= 0 or mission_order_target == Vector2.INF \
			or map == null or battle == null or battle.mission == null:
		return false
	var mission = battle.mission
	if bool(get_meta(mission.AUTO_DISPATCH_META, false)):
		return false
	var action_id: String = mission._nearest_clicked_action(mission_order_target)
	if action_id.is_empty():
		return false
	var action: Dictionary = mission.actions[action_id]
	var destination: Vector2 = map.cell_to_world(action.cell)
	return String(action.get("blocked_reason", "")).is_empty() and mission._valid_action_actor(self, action) \
		and position.distance_to(destination) <= float(action.reach) \
		and map._segment_open(position, destination, movement_profile)


## 连点仍是一条新的覆盖令，照常收起施法、清队列并更新队形、意图和令号。
## 仅当同类型指令明确指向同一位置，且前方畅通，才复用已经走过的路径进度。
func _same_clear_route(goal: Vector2) -> bool:
	return _path_i < _path.size() and _path[-1] == goal and _stuck_t < 0.16 \
			and _path_revision == map.navigation_revision() \
			and map.body_open(position, _path[_path_i], movement_profile, radius)


func _repeat_march(o: Dictionary) -> bool:
	if not manual_order_active or _patrolling:
		return false
	# 攻击移动已经接敌时，反复 A 地面只改战后的目的地。重新索敌会取消近战
	# 命中前的挥击，也会让射手在两次索敌之间向前挪一步。明确点人不走此分支。
	if o.kind == "amove" and _state == ST_CHASE and _resume_amove and _chase_intent == CHASE_AMOVE \
			and not _chasing_path_blocker and is_instance_valid(_target) and _target.hp > 0.0 \
			and not _target.is_queued_for_deletion() and not _target.garrisoned and _target.story_outcome == "" and _target._invis_t <= 0.0:
		return (not _pending_done and _pending_target == _target) or _at_attack_position()
	if _move_retry != 0 or _target != null \
			or (_march_id > 0) != (int(o.get("march_id", 0)) > 0):
		return false
	if (_state == ST_MOVE and o.kind == "move" and _has_home and o.pos == _home) \
			or (_state == ST_AMOVE and o.kind == "amove" and o.pos == _amove_dest):
		return _same_clear_route(o.pos)
	return false


## 抬手计时归零至技能结算之间仍有一个输入窗口。只有这两招会在生效时主动点名。
func _pending_attack_cast() -> bool:
	if battle == null or battle.get_script() != SagaBattle: return false
	return (key == "hua_rong" and battle.is_cast_pending(self, -1 if hua_lock_active() else 2)) \
			or (key == "lin_chong" and battle.is_cast_pending(self, 3))


func _enqueue(o: Dictionary, queued: bool) -> void:
	if is_building or is_captive or story_outcome != "":
		return
	if queued:
		# 追加不取消当前抬手/走近施法/任务意图，也不改变覆盖命令序号。
		_queue.append(o)
		if _state == ST_IDLE and _target == null and not _action_queue_busy():
			_done_order()
		return
	# 玩家方抬手锁定到生效帧。右键连点只留下最后一次，Shift 仍按原顺序续排。
	# 先走近再施法的阶段没有抬手，仍可直接下达新的移动命令。
	if is_hero and faction == FACTION_LIANG and (_cast_t > 0.0 or _channel_t > 0.0 or _pending_attack_cast()):
		_queue.clear()
		o["after_cast"] = true
		_queue.append(o)
		_order_serial += 1
		manual_order_active = true
		return
	var keep_route := _repeat_march(o)
	clear_mission_order_intent()
	_cancel_hold_order()
	# 敌方 AI 与非英雄单位沿用各自的中止策略。
	cancel_cast_windup()
	_order_serial += 1
	passive = false
	_patrolling = false   # 任何新明确指令都终止巡逻
	_queue.clear()
	_begin_order(o, keep_route)


## Battle拥有待结算/走近技能与物品，Unit拥有抬手/引导计时；两边都空才能执行下一令。
func _action_queue_busy() -> bool:
	if _cast_t > 0.0 or _channel_t > 0.0:
		return true
	if battle == null or not is_instance_valid(battle):
		return false
	if battle.get_script() == SagaBattle:
		return battle.unit_action_queue_busy(self)
	return battle.has_method("unit_action_queue_busy") and battle.unit_action_queue_busy(self)


## 同一走近施法动作的内部重寻，不清空玩家已追加的后续命令。
func continue_action_move(pos: Vector2) -> void:
	_begin_move(pos)


## Battle先移除失效的走近意图，再结束其内部移动；不能中断较新的覆盖命令。
## 路径耗尽可先进入无目标待机，此时也要清掉旧_home，避免守备重新走回去。
## 不增加命令序号、不清空Shift队列，由_done_order立即交接下一令。
func finish_action_move(expected_order_serial: int) -> bool:
	if _order_serial != expected_order_serial or _state not in [ST_MOVE, ST_IDLE] \
			or (_state == ST_IDLE and _target != null) or hp <= 0.0 \
			or is_captive or garrisoned or story_outcome != "":
		return false
	_path = PackedVector2Array()
	_path_i = 0
	_target = null
	_chasing_path_blocker = false
	_resume_amove = false
	_group_cap = 0.0
	_home = position
	_has_home = true
	_move_retry = 0
	_move_retry_pos = position
	_last_pos = position
	_stuck_t = 0.0
	_state = ST_IDLE
	_done_order()
	return true


## 取队首指令执行；队列空则回待机（队列空时等价于原 _state = ST_IDLE，战役行为不变）
func _done_order() -> void:
	if _action_queue_busy():
		_state = ST_IDLE
		return
	# 巡逻：到达一端 → 攻击移动折返另一端（沿途自动交战）。去离当前更远的那个端点。
	if _patrolling and _queue.is_empty():
		# 不可达端点等待再试；不能把耗尽的三次额度绕成每物理帧一次A*。
		if position.distance_to(_amove_dest) > 70.0 and _move_retry >= 3:
			_repath = PATROL_RETRY_DELAY
			_state = ST_AMOVE
			return
		var far := _patrol_b if position.distance_to(_patrol_b) >= position.distance_to(_patrol_a) else _patrol_a
		_move_retry = 0
		_move_retry_pos = position
		_begin_amove(far, true)
		return
	if not _start_next_queued_order():
		_march_id = 0
		# SagaUnit 先收完路径，CampaignMission 再在下一帧检查。仅移动右键的专用
		# 任务意图获得短到达凭证；普通攻击/停驻留下的 AI 保护戳不能触发剧情。
		if mission_order_active:
			mission_order_arrival_t = maxf(mission_order_arrival_t, 0.35)
			mission_order_active = false
		manual_order_t = 0.0   # 手动指令自然执行完毕 → 立即解除托管保护，AI 无缝接管
		manual_order_active = false
		_state = ST_IDLE


func _start_next_queued_order() -> bool:
	while not _queue.is_empty():
		var order: Dictionary = _queue.pop_front()
		if order.has("target"):
			var target: Variant = order["target"]
			if not is_instance_valid(target) or target.is_queued_for_deletion() or target.hp <= 0.0:
				continue
			if order["kind"] == "follow" and not can_follow(target):
				continue
			if order["kind"] == "gather" and target.res_left <= 0.0:
				continue
		_begin_order(order)
		return true
	return false


## 工人完成建造/修理后收尾：有排队指令先执行；否则若之前在采集就自动回去采（经典RTS式自动复工，
## 省去反复手动把建完的工人拉回资源点）。本来就闲着来建的工人则保持待命。
func _finish_worker_task() -> void:
	if _start_next_queued_order():
		return
	if is_worker and battle != null:
		if _gather_node != null and is_instance_valid(_gather_node) and _gather_node.res_left > 0.0:
			_begin_gather(_gather_node)
			return
		# 之前在采某类资源就近找同类续采；否则就近找任意资源——建完/修完别杵在仓库边发呆
		# （修「建了仓库后一群农民跑到仓库旁不干活」：来建造的工人收工即自动复工）。
		var n: SagaUnit = null
		if _carry_kind != "":
			n = battle.nearest_resource(position, _carry_kind)
		if n == null:
			n = battle.nearest_resource(position, "")
		if n != null:
			_begin_gather(n)
			return
	_state = ST_IDLE


func _cancel_hold_order() -> void:
	if not _hold_order_active:
		return
	stance = _hold_prev_stance
	_hold_order_active = false


func _begin_order(o: Dictionary, keep_route := false) -> void:
	# 显式指令与真正开始执行的 Shift 队列都能立即接管。
	_manual_stop_t = 0.0
	var keep_contact := keep_route and _state == ST_CHASE
	if not _pending_done and not keep_contact and (o.get("kind") != "attack" or o.get("target") != _pending_target):
		_interrupt_strike()
	# 重复点名同一个人不放弃五连珠。移动、换人等在命令实际执行时解除锁定。
	if _hua_lock_target != null and (o.get("kind") != "attack" or not has_hua_locked_attack(o.get("target"))):
		_clear_hua_lock()
	var continuing_token := 0
	if mission_order_active and o.get("continues_mission_order", false) and o.get("pos") == mission_order_target:
		continuing_token = mission_order_token
	clear_mission_order_intent()   # 追加时保留当前意图，轮到新命令真正开始时再解除。
	_cancel_hold_order()
	_patrolling = false
	passive = false
	_march_id = 0
	_group_cap = 0.0
	_follow_target = null
	_follow_offset = Vector2.ZERO
	var kind := String(o.get("kind", ""))
	# 一条新移动命令获得独立的有限重试额度；内部重寻直接调用 _begin_move/_begin_amove，
	# 不会在不可达点每帧把额度重置，避免残兵反复跑 A* 拖垮整局。
	var marching := kind in ["move", "amove", "patrol"]
	if marching:
		_move_retry = 0
		_move_retry_pos = position
		_group_cap = float(o.get("group_cap", 0.0))
		_march_id = int(o.get("march_id", 0))
		if keep_route:
			if keep_contact: _amove_dest = o["pos"]
			return
	match kind:
		"move":
			_begin_move(o["pos"], true)
			if continuing_token > 0:
				stamp_mission_order_intent(o["pos"], continuing_token)
		"amove": _begin_amove(o["pos"], true)
		"patrol": _begin_patrol(o["pos"])
		"follow": _begin_follow(o["target"], o.get("offset", Vector2.ZERO))
		"attack": _begin_attack(o["target"], bool(o.get("explicit", false)))
		"gather": _begin_gather(o["target"])
		"build": _begin_build(o["target"])
		"repair": _begin_repair(o["target"])
		"garrison": _begin_garrison(o["target"])
	if _march_id > 0 and _path.size() >= 2:
		# 穿过窄口后，能直达各自落点就提前展开，不挤到同一个末段拐点才分流。
		var start := _path[-3] if _path.size() > 2 else position
		if map._segment_open(start, _path[-1], movement_profile):
			_path.remove_at(_path.size() - 2)


func _march_path(pos: Vector2) -> PackedVector2Array:
	if _march_id <= 0: return map.find_path(position, pos, faction, movement_profile)
	var route := map.find_march_path(position, pos, faction, movement_profile) if _move_retry == 0 \
			else map.find_path(position, pos, faction, movement_profile)
	return _keep_march_slot(route, pos)


## 从拐角直达席位被墙角挡住时，A* 会保留目标格中心。横列的两排可能
## 相距 30 像素却同属一格。若同格内还有一段安全直线，就让两人各归原位。
func _keep_march_slot(route: PackedVector2Array, goal: Vector2) -> PackedVector2Array:
	if not route.is_empty() and route[-1] != goal and map.clearance and movement_profile == "land" \
			and not map.clearance.close_to_wall(goal) and map.world_to_cell(route[-1]) == map.world_to_cell(goal) \
			and map.body_open(route[-1], goal, movement_profile, radius):
		route.append(goal)
	return route


# —— 原始指令（不动队列；供内部重发/回防/续采复用）——
func _begin_move(pos: Vector2, preserve_group_cap := false) -> void:
	if is_captive or story_outcome != "":
		return
	if is_building:
		return
	if _lunge > 0.0 and _pending_done:
		_lunge = 0.0   # 命中后的后摇可被移动取消，提升走A响应；未命中前仍不能白嫖伤害
	_target = null
	_chasing_path_blocker = false
	_resume_amove = false
	_chase_intent = CHASE_AUTO
	if not preserve_group_cap:
		_group_cap = 0.0
		_march_id = 0
	_falling_back = _falling_back and preserve_group_cap and _state == ST_MOVE and _home == pos
	_home = pos
	_has_home = true
	_path = _march_path(pos)
	_path_revision = map.navigation_revision() if manual_order_active else -1
	if map.clearance and not _path.is_empty() and movement_profile=="land" and map.clearance.close_to_wall(pos):
		_home=_path[-1]
	_path_i = 0
	_state = ST_MOVE


func _same_attack_route(t: SagaUnit) -> bool:
	if _flank_id == 0: return _same_clear_route(t.position)
	# 合围的终点是刀枪可及的空位。保留原重寻倒计时，不因连点延长预约。
	if not _on_flank() or t.hp <= 0.0 or t.is_queued_for_deletion() or t.garrisoned \
			or not t.story_outcome.is_empty() or t._invis_t > 0.0:
		return false
	var seat := _path[-1]
	var reach := strike_reach(t)
	return seat.distance_squared_to(t.position) <= reach * reach and _same_clear_route(seat)


func _begin_attack(t: SagaUnit, explicit := false) -> void:
	if is_building or t == null:
		return
	# 同一名敌军被连续点名时，已经走过的路段不能反复回放。
	# 仅复用到下一次正常追击刷新。移动目标、改令、道路封闭和停滞照常重寻。
	var retain_route := explicit and manual_order_active and _state == ST_CHASE \
			and _chase_intent == CHASE_EXPLICIT and _target == t and not _chasing_path_blocker \
			and _repath > 0.0 and _same_attack_route(t)
	_target = t
	_chasing_path_blocker = false
	_resume_amove = false
	_chase_intent = CHASE_EXPLICIT if explicit else CHASE_AUTO
	if retain_route:
		return
	_flank_id = 0
	_repath = 0.0
	_path = PackedVector2Array()
	_path_i = 0
	_state = ST_CHASE


func _begin_amove(pos: Vector2, preserve_group_cap := false) -> void:
	if is_captive or story_outcome != "":
		return
	if is_building:
		return
	if _lunge > 0.0 and _pending_done:
		_lunge = 0.0
	_target = null
	_chasing_path_blocker = false
	_amove_dest = pos
	_resume_amove = false
	_chase_intent = CHASE_AMOVE
	if not preserve_group_cap:
		_group_cap = 0.0
		_march_id = 0
	_path = _march_path(pos)
	_path_revision = map.navigation_revision() if manual_order_active else -1
	_path_i = 0
	_state = ST_AMOVE
	if _patrolling and _move_retry >= 3 and _path.is_empty():
		_repath = PATROL_RETRY_DELAY


func _waiting_patrol_retry(delta: float) -> bool:
	if not _patrolling or _move_retry < 3 or _path_i < _path.size() \
		or position.distance_to(_amove_dest) <= 70.0:
		return false
	if not _queue.is_empty():
		_done_order()   # 本段已失败，不能让无限巡逻阻塞玩家追加的撤离命令。
		return true
	_repath -= delta
	if _repath <= 0.0:
		_move_retry = 0
		_move_retry_pos = position
		_begin_amove(_amove_dest, true)
	return true


func _try_attack_path_blocker() -> bool:
	if faction != FACTION_GUAN or movement_profile != "land" or battle == null or _blocker_check_t > 0.0:
		return false
	_blocker_check_t = 0.5
	var blocker: SagaUnit = battle.resolve_path_blocker(self, _amove_dest, true)
	if blocker == null or not is_instance_valid(blocker) or blocker.hp <= 0.0:
		return false
	engage_path_blocker(blocker)
	return true


func engage_path_blocker(blocker: SagaUnit) -> void:
	if blocker == null or not is_instance_valid(blocker) or blocker.hp <= 0.0:
		return
	_target = blocker
	_resume_amove = true
	_chasing_path_blocker = true
	_chase_intent = CHASE_AMOVE
	_repath = 0.0
	_path = PackedVector2Array()
	_path_i = 0
	_state = ST_CHASE


func _begin_gather(node: SagaUnit) -> void:
	if node == null or not is_instance_valid(node):
		_done_order()
		return
	_target = null
	_resume_amove = false
	_chase_intent = CHASE_AUTO
	_group_cap = 0.0   # 采集独立行动，解除队伍限速（与 _begin_move 一致）
	_gather_node = node
	# 已携带的货物不能因改点资源而变种类；先卸旧货，再按新节点续采。
	if _carry_amt <= 0.0:
		_carry_kind = node.res_kind
	if _carry_amt >= GATHER_CAP or (_carry_amt > 0.0 and _carry_kind != node.res_kind):
		# A full load from another same-kind node must be dropped before this assignment starts.
		_begin_return(node if _carry_kind == node.res_kind else null)
	else:
		_repath = 0.0
		_path = preload("res://chronicle/defense/mine_access.gd").path(self,node)
		_path_i = 0
		_state = ST_GATHER


func _begin_return(pending_gather: SagaUnit = null) -> void:
	_drop = battle.nearest_dropoff(position, faction)   # 卸到自己阵营的卸货点
	if _drop == null:
		_done_order()   # 无卸货点（聚义厅/仓库都没了）：收工待命，避免空转
		return
	if pending_gather != null:
		_queue.push_front({"kind": "gather", "target": pending_gather})
	_repath = 0.0
	_path = map.find_path(position, _drop.position, faction, movement_profile)
	_path_i = 0
	_state = ST_RETURN


func _begin_build(site: SagaUnit) -> void:
	if site == null or not is_instance_valid(site):
		_done_order()
		return
	_target = null
	_resume_amove = false
	_group_cap = 0.0
	_build_site = site
	_repath = 0.0
	_path = map.find_path(position, site.position, faction, movement_profile)
	_path_i = 0
	_state = ST_BUILD


func _begin_repair(bld: SagaUnit) -> void:
	if bld == null or not is_instance_valid(bld) or bld.hp >= bld.max_hp:
		_done_order()
		return
	_target = null
	_resume_amove = false
	_group_cap = 0.0
	_build_site = bld
	_repair_g = 0.0
	_repair_w = 0.0
	_repath = 0.0
	_path = map.find_path(position, bld.position, faction, movement_profile)
	_path_i = 0
	_state = ST_REPAIR


func _begin_garrison(bld: SagaUnit) -> void:
	if bld == null or not is_instance_valid(bld) or is_building \
			or bld.garrison_cap <= 0 or bld.faction != faction or bld.is_constructing \
			or bld.passengers.size() >= bld.garrison_cap:
		_done_order()
		return
	_target = null
	_resume_amove = false
	_garrison_dest = bld
	_repath = 0.0
	_path = map.find_path(position, bld.position, faction, movement_profile)
	_path_i = 0
	_state = ST_GARRISON


func _contact_path(bld: SagaUnit) -> PackedVector2Array:
	if map.roads and movement_profile == "land":
		return map.roads.contact_path(self, bld)
	return map.find_path(position, bld.position, faction, movement_profile)


## 方形建筑的角位实际可达，不能拿中心圆的半径排除寻路终点。
## 相邻近战或驻军不能穿透另一座建筑、山石和岸线。
func _at_structure(bld: SagaUnit, half: int, reach: float) -> bool:
	if not map.roads or movement_profile != "land" or not bld.get_meta("footprint_blocked",false):
		return position.distance_squared_to(bld.position) <= reach * reach
	var extent := float(half * GameMap.CELL) + GameMap.CELL * .5
	var v := position - bld.position
	var separation := v - v.clamp(-Vector2.ONE * extent, Vector2.ONE * extent)
	var gap := reach - extent
	if separation.length_squared() > gap * gap:return false
	if separation.is_zero_approx():return false
	var contact := position - separation + separation.normalized() * .25
	return map._segment_open(position, contact, movement_profile)


## ST_GARRISON：走到目标建筑，进入触及半径即驻入
func _do_garrison(delta: float) -> void:
	var bld := _garrison_dest
	if bld == null or not is_instance_valid(bld) or bld.hp <= 0.0 \
			or bld.passengers.size() >= bld.garrison_cap:
		_garrison_dest = null
		_done_order()
		return
	var fhalf := int(bld.get_meta("fhalf", 1))
	var reach := float((fhalf + 1) * GameMap.CELL) + radius + 10.0
	if _at_structure(bld, fhalf, reach):
		_enter_garrison(bld)
	else:
		_repath -= delta
		if _repath <= 0.0 or (_path_i >= _path.size() and (not _path.is_empty() or not map.roads)):
			_repath = 0.5
			_path = _contact_path(bld)
			_path_i = 0
		_follow_path(delta)


## 驻入：藏身、停活动、计入建筑 passengers
func _enter_garrison(bld: SagaUnit) -> void:
	_interrupt_strike()
	# 容量二次确认：两个单位同帧抵达时，避免双双挤入超过上限
	if bld.passengers.size() >= bld.garrison_cap or bld.passengers.has(self):
		_garrison_dest = null
		_done_order()
		return
	garrisoned = true
	garrison_holder = bld
	_garrison_dest = null
	_target = null
	_queue.clear()
	bld.passengers.append(self)
	visible = false
	selected = false
	is_active = false
	_state = ST_IDLE
	position = bld.position
	if battle != null:
		battle.on_garrison_changed(bld)


## 驻出：从建筑弹出到附近空地，恢复活动
func leave_garrison() -> void:
	if not _gameplay_rng_fault().is_empty(): return
	var bld := garrison_holder
	var cell:=Vector2i(-1,-1)
	var defending:=_uses_defense_rules()
	if is_instance_valid(bld):
		if defending and map.roads and movement_profile=="land":
			var forced:=bld.hp<=0. or not bool(bld.get_meta("footprint_blocked",false))
			cell=preload("res://chronicle/defense/evacuation_gate.gd").choose(self,bld,forced)
			if cell.x<0:return
		else:
			var exit_origin: Vector2i = map.world_to_cell(bld.position)
			var exit_roll: Dictionary = _gameplay_randi_range_checked(-2, 2)
			if not exit_roll.ok:return
			cell=map.nearest_open(exit_origin+Vector2i(int(exit_roll.value),int(bld.get_meta("fhalf",1))+1),movement_profile)
	garrisoned=false
	garrison_holder=null
	visible=true
	if defending:
		manual_order_active=false
		manual_order_t=0.
	if is_instance_valid(bld):
		bld.passengers.erase(self)
		position=map.cell_to_world(cell)
		if defending:
			if movement_profile=="land" and map.roads:
				position=preload("res://chronicle/defense/evacuation_gate.gd").origin(self,cell)
			_last_pos=position
		if battle!=null:battle.on_garrison_changed(bld)
	_state = ST_IDLE


var _killer: SagaUnit = null   # 最后一击的攻击者（战后按英雄统计歼敌）
var _killer_source_id := ""   # 最后一击来源；item: 前缀用于物品明细归因

## 最近是否被敌方击中（托管磁滞：被打后扩大防区/搜索范围）。
func recently_hit() -> bool:
	return _hit_recent_t > 0.0


## Ordinary attacks, including tower and garrison arrows, share this armor rule.
## Skills do not call this helper and continue to bypass physical armor.
func physical_damage_after_armor(d: float) -> float:
	return d / (1.0 + 0.05 * maxf(0.0, defense - _def_down))


## Chapters opt individual building definitions into fortified defenses. The
## faction gate prevents the same definition from silently buffing player towers.
func fortification_regular_damage_mult() -> float:
	if not is_building or is_resource:
		return 1.0
	if int(setup_def.get("fortification_faction", faction)) != faction:
		return 1.0
	return clampf(float(setup_def.get("fortification_damage_mult", 1.0)), 0.05, 1.0)


func _fortification_hit_mult(from: SagaUnit, ignore_reduction: bool, damage_ability_id: String, siege_weapon_hit: bool) -> float:
	# Explicit source-free internal removals (Delete, section cleanup) must still
	# remove a building. Named DOT/skills cannot borrow this cleanup exception.
	if from == null and ignore_reduction and damage_ability_id.is_empty():
		return 1.0
	# Only ordinary attacks from real siege engines bypass fortification. A
	# generic ability attributed to an engine remains an ordinary skill hit.
	if damage_ability_id.is_empty() and (siege_weapon_hit or (is_instance_valid(from) and from.key in ["siege_ram", "siege_cata"])):
		return 1.0
	return fortification_regular_damage_mult()


func take_damage(d: float, from: SagaUnit = null, crit := false, ignore_reduction := false,
		damage_ability_id := "", siege_weapon_hit := false, basic_hit := false, lingering := false) -> void:
	if not _gameplay_rng_fault().is_empty(): return
	if hp <= 0.0 or story_outcome != "":
		return
	if is_instance_valid(from) and from.story_outcome != "":
		return
	if _pending_build:
		return   # 工地虚影：尚未真正起建（工人未到），不可被攻击——「走过去再开始建造」后才挨打
	if garrisoned:
		return   # 驻军中：藏在建筑里受庇护，免疫伤害（飞行中的箭/范围技能也打不到；建筑被毁才弹出）
	if encounter!=null:
		d=encounter.incoming(self,from,d,damage_ability_id,basic_hit,crit)
		if d<=0.:return
	if _track_combat_stats and damage_ability_id == "" and from != null and is_instance_valid(from) \
			and from.stat_ability_id != "":
		damage_ability_id = from.stat_ability_id
	# Fortification is a building/weapon interaction, separate from temporary
	# damage reduction. Piercing spells and source-free named DOT still obey it.
	if d > 0.0:
		d *= _fortification_hit_mult(from, ignore_reduction, damage_ability_id, siege_weapon_hit)
	var hp_before := hp
	var shield_absorbed := 0.0
	# 易伤：摄魂咒等令目标「受到伤害大增」——在扣盾/扣血前先把这一击整体放大
	if _dmg_amp > 0.0 and d > 0.0:
		d *= 1.0 + _dmg_amp
	var before_reduction := maxf(0.0, d)
	# 护阵减伤作用于普攻和技能等一切伤害；先结算易伤、再按最高减伤折算，随后才由护盾吸收。
	if not ignore_reduction and _damage_reduction > 0.0 and d > 0.0:
		d *= 1.0 - clampf(_damage_reduction, 0.0, 0.95)
	# 护盾：先扣吸收盾，剩余才扣血（盾扣空即失效）
	if _shield > 0.0 and d > 0.0:
		var _ab: float = minf(_shield, d)
		shield_absorbed = _ab
		_shield -= _ab
		d -= _ab
		_buff_glow = 1.0
		if encounter==null and is_hero and battle is SagaBattle and battle.field_talents:
			battle.field_talents.guard(self,from,basic_hit,_ab,_shield<=0.,_shield_ability)
		if is_instance_valid(battle) and battle.has_signal("art_event") and battle.art_event.has_connections():
			battle.art_event.emit("guard_hit", position, {"unit":self, "source":from,
				"amount":_ab, "broken":_shield <= 0.0, "id":_shield_ability, "peak":maxf(_shield_peak, _shield + _ab)})
		if _shield <= 0.0:
			_shield_t = 0.0
			_shield_ability = ""
			_shield_peak = 0.0
	# 战斗统计只计减伤后真正打到护盾/生命的数值，且不计溢出死亡血量的 overkill。
	var hp_damage := minf(hp_before, maxf(0.0, d))
	var effective_damage := shield_absorbed + hp_damage
	hp -= d
	if encounter!=null and hp_damage>0.:
		encounter.dealt(self,from,hp_damage,damage_ability_id,basic_hit,lingering,crit)
	elif hp_damage>0. and battle is SagaBattle and battle.field_talents and is_instance_valid(from) \
			and (is_hero or is_summon or from.is_hero or from.summoner_entity>0):
		battle.field_talents.dealt(self,from,hp_damage,damage_ability_id,basic_hit,crit)
	if hp <= 0.0 and defeat_outcome != "":
		resolve_story(defeat_outcome)
		return
	if effective_damage > 0.0 and battle != null and is_hero and inventory != null:
		battle.trigger_item_event(self, "on_damaged", {"attacker": from, "damage": effective_damage,
			"source_id": damage_ability_id})
		if not _gameplay_rng_fault().is_empty(): return
		if hp > 0.0 and hp / maxf(max_hp, 1.0) <= 0.35:
			battle.trigger_item_event(self, "low_hp", {"attacker": from, "damage": effective_damage,
				"source_id": damage_ability_id})
			if not _gameplay_rng_fault().is_empty(): return
	if _track_combat_stats and effective_damage > 0.0:
		if is_instance_valid(from) and from.faction != faction and not is_resource and _uses_defense_rules():
			battle.level.final_contact(from if from.faction == FACTION_GUAN else self)
		var attacker_relevant := from != null and is_instance_valid(from) \
				and from.faction == FACTION_LIANG and (from.is_hero or from.stat_owner_key != "")
		attacker_relevant = attacker_relevant or damage_ability_id != ""
		var victim_relevant := is_hero and faction == FACTION_LIANG
		if attacker_relevant or victim_relevant:
			battle.record_hero_combat_damage(self, from, effective_damage, damage_ability_id)
	# 李逵 Q 的承伤口径：实际扣盾/扣血仍按减伤后值；被该状态拦下的部分额外计入李逵承伤。
	# 敌方输出仍只记 effective_damage，避免同一笔免伤同时虚增输出数据。
	var mitigated := maxf(0.0, before_reduction - maxf(0.0, d + shield_absorbed))
	if _track_combat_stats and _stats_mitigation_t > 0.0 and mitigated > 0.0 \
			and is_hero and faction == FACTION_LIANG:
		battle.record_hero_combat_mitigation(self, mitigated)
	# 回马枪只响应本局反击范围内第一次真正造成伤害的敌方攻击。减伤已在本次伤害前生效；
	# 反刺在本次受击后立即结算，致命一击不会让已经倒下的林冲继续反击。
	if hp > 0.0 and effective_damage > 0.0 and _lin_guard_t > 0.0 and not _lin_guard_used \
			and from != null and is_instance_valid(from) and from.hp > 0.0 and from.faction != faction \
			and position.distance_to(from.position) <= float(_match_ability("lin_sweep").get("effect",{}).get("counter_radius",120.)) + radius + from.radius:
		_lin_guard_used = true
		if battle != null and battle.has_method("trigger_lin_guard"):
			battle.trigger_lin_guard(self, from, _lin_guard_rank)
			if not _gameplay_rng_fault().is_empty(): return
	_flash = 0.30 if crit else 0.18
	_combat_cool = 6.0
	if from != null and is_instance_valid(from) and from.faction != faction:
		# 水军筋骨只有生命上限。交锋中首次实扣生命时在本人身上提示，护盾全挡不亮。
		if is_hero and hp > 0.0 and hp_damage > 0.0 and battle is SagaBattle:
			# 警戒 AI 统计盾伤。筋骨提示按真实伤口计时，不能复用警戒的受击时间。
			var now: float = battle.effect_clock
			var first_wound := now - float(get_meta(&"_trait_wound", -10.0)) >= 3.0
			set_meta(&"_trait_wound", now)
			if first_wound:
				for slot in ability_slots:
					if slot["id"] == "ruan_xiaoqi_e" and slot["passive"] and int(slot["rank"]) > 0 \
							and float(_match_ability(slot["id"]).get("effect", {}).get("hp_add", 0.0)) > 0.0:
						_show_trait("ruan_xiaoqi_e", "stance")
						break
		_hit_recent_t = 3.0   # 被敌方命中：3 秒内算「最近挨打」（托管磁滞用）
		if effective_damage > 0.0 and battle != null and battle.get_script() == SagaBattle:
			battle.report_audio_contact(self, from, crit, basic_hit)
			if basic_hit:
				battle.confirm_strike(from, self, hp_damage, shield_absorbed, crit)

	# 飘字伤害（建筑也显示，资源点不显示）；暴击放大变色 + 轻屏震
	if battle != null and not is_resource:
		if battle is SagaBattle:
			var volley:=Vector3i(-1,0,0)
			if encounter and faction==FACTION_GUAN and not basic_hit and not crit and not is_hero and not is_building:
				volley=Vector3i(encounter._step,from.entity_id if is_instance_valid(from) else -1,hash(damage_ability_id)&0x7fffffff)
			battle.spawn_damage(position,d,crit,faction==FACTION_LIANG,self,from if basic_hit else null,volley)
		else:
			battle.spawn_damage(position, d, crit, faction == FACTION_LIANG)
		if crit and not basic_hit:
			battle.shake(3.0, position)
	# 己方建筑遭袭 → 告警（小地图闪烁 + 音效，主控内部节流）。
	# 资源点(金矿/林木 building+is_resource)排除：它们挂 LIANG 是中立可争夺，被技能扫到不算「寨子遭袭」。
	if is_building and not is_resource and faction == FACTION_LIANG and from != null and is_instance_valid(from) \
			and from.faction != faction and battle != null:
		battle.alert(position)
	# 受击退缩：朝受击反方向一顿（屏幕空间）
	if from != null and is_instance_valid(from):
		var fd := _screen_dir(position - from.position)
		_flinch = fd * 4.0
		if ((key in ["shi_en", "zhang_tuanlian", "ruan_xiaoqi", "liu_tang", "ruan_xiaowu", "gongsun_sheng"] and art_variant.is_empty()) or (key in ["ruan_xiaoqi", "liu_tang", "ruan_xiaowu", "ruan_xiaoer", "chao_gai", "wu_yong", "gongsun_sheng"] and art_variant == "hn_" + key)):
			_shi_en_hurt_t = SHI_EN_HURT_DUR
	_request_redraw()
	# 被打就还手（仅限当前没有目标的战斗单位）
	if not is_building and from != null and is_instance_valid(from) \
			and from.hp > 0.0 and from.faction != faction:
		passive = false
	# 只有「待命」或「攻击移动」时才自动还手；正在执行移动/采集/建造/返还/修理等
	# 明确命令时，挨一下不回头（含到任务点后仍有效的现场等待意图）。
	if not is_building and stance != STANCE_PASSIVE and _target == null and from != null and is_instance_valid(from) \
			and from.hp > 0.0 and from.faction != faction \
			and ((_state == ST_IDLE and _manual_stop_t <= 0.0) or _state == ST_AMOVE) and not waiting_manual_mission_arrival():
		if _state == ST_AMOVE:
			_resume_amove = true
		_chase_intent = CHASE_AMOVE if _resume_amove else CHASE_AUTO
		_acq_t = 0.0
		_target = from
		_repath = 0.0
		_state = ST_CHASE
	if hp <= 0.0:
		hp = 0.0
		_killer = from if (from != null and is_instance_valid(from)) else null
		_killer_source_id = damage_ability_id
		if inventory != null and battle != null:
			battle.trigger_item_event(self, "on_death", {"attacker": from, "source_id": damage_ability_id})
			if not _gameplay_rng_fault().is_empty(): return
		# 英雄/建筑倒下时给一记屏震，强调份量
		if battle != null and (is_hero or is_building):
			battle.shake(5.0 if is_building else 4.0, position)
		died.emit(self)  # 通知主控（移出 units、计数、血渍标记）
		if not _gameplay_rng_fault().is_empty(): return
		if is_building:
			# 建筑被摧毁前，把驻军全部弹出（不随建筑陪葬）
			if not passengers.is_empty():
				for pg in passengers.duplicate():
					if is_instance_valid(pg):
						pg.leave_garrison()
						if not _gameplay_rng_fault().is_empty(): return
				passengers.clear()
			# 非资源建筑不留废墟：battle._on_unit_died 播放坍塌演出并释放节点，地面恢复如初（星际/红警式）。
			# 资源点（金矿/林木）保留旧染暗表现（枯竭另走 deplete_resource）。
			if is_resource:
				modulate = Color(0.45, 0.4, 0.38)
				_request_redraw()
		else:
			# 进入死亡动画：朝受击反方向倒地、淡出后再释放
			_emit_action("death", -6.0, 0.12, 110)
			_dying = true
			_death_t = 0.0
			selected = false
			var ddir := Vector2.RIGHT
			if from != null and is_instance_valid(from):
				ddir = position - from.position
			_death_lean = 1.0 if (ddir.x - ddir.y) >= 0.0 else -1.0
			_request_redraw()
	# 闯关的命中附伤等主击处理完再触发。闪电可以补掉本目标，不能在未决的
	# 伤害中再次走一次死亡分支。纯扣盾也属于命中，反伤另按实际损血计算。
	if encounter != null and basic_hit and not lingering and effective_damage > 0.0:
		encounter.basic_landed(self, from)


## Pure forwarding helpers; SagaBattle owns the stream and its latched fault.
## No new SagaUnit state and no global RNG fallback. Detached non-random fixtures
## may tick, but an actual draw without an owner fails the current action.
func _gameplay_rng_fault() -> String:
	if battle == null or not is_instance_valid(battle): return ""
	if battle.get_script() == SagaBattle: return battle._gameplay_rng_issue
	if not battle.has_method("gameplay_rng_fault"): return "GAMEPLAY_RNG_INTERFACE"
	var fault: Variant = battle.gameplay_rng_fault()
	return fault if typeof(fault) == TYPE_STRING else "GAMEPLAY_RNG_FAULT_SHAPE"


func _gameplay_draw_checked(method: String, arguments: Array, expected_type: int) -> Dictionary:
	if not is_instance_valid(battle): return {"ok": false, "code": "NO_BATTLE"}
	var fault: String = _gameplay_rng_fault()
	if not fault.is_empty(): return {"ok": false, "code": fault}
	if not battle.has_method(method): return {"ok": false, "code": "GAMEPLAY_RNG_INTERFACE"}
	var result: Variant = battle.callv(method, arguments)
	if typeof(result) != TYPE_DICTIONARY or typeof(result.get("ok")) != TYPE_BOOL:
		return {"ok": false, "code": "GAMEPLAY_RNG_RESULT_SHAPE"}
	if not result.ok: return result
	if typeof(result.get("value")) != expected_type:
		return {"ok": false, "code": "GAMEPLAY_RNG_VALUE_TYPE"}
	if expected_type == TYPE_FLOAT and not is_finite(result.value):
		return {"ok": false, "code": "GAMEPLAY_RNG_VALUE_FINITE"}
	return result


func _gameplay_randf_checked() -> Dictionary:
	return _gameplay_draw_checked("gameplay_randf", [], TYPE_FLOAT)


func _gameplay_randf_range_checked(lo: float, hi: float) -> Dictionary:
	return _gameplay_draw_checked("gameplay_randf_range", [lo, hi], TYPE_FLOAT)


func _gameplay_randi_range_checked(lo: int, hi: int) -> Dictionary:
	return _gameplay_draw_checked("gameplay_randi_range", [lo, hi], TYPE_INT)


func _physics_process(delta: float) -> void:
	motion_step = Vector2.ZERO
	# 压测计时(PERF_BENCH)：把单位每帧逻辑耗时回填到 battle._unit_proc_us；正常游玩零开销
	if battle != null and battle._prof_on:
		var __t0 := Time.get_ticks_usec()
		_phys_body(delta)
		battle._unit_proc_us += Time.get_ticks_usec() - __t0
	else:
		_phys_body(delta)
	# This chapter has only two paired actors. Either actor changing position, dying or
	# attacking must invalidate BOTH canvas command lists, even if the other is idle.
	if story_assist_partner != null or story_assist_owner != null:
		if not _gameplay_rng_fault().is_empty(): return
		var has_partner := story_assist_partner != null and is_instance_valid(story_assist_partner)
		var has_owner := story_assist_owner != null and is_instance_valid(story_assist_owner)
		if has_partner or has_owner:
			_request_redraw()
			if has_partner: story_assist_partner._request_redraw()
			if has_owner: story_assist_owner._request_redraw()


func _request_redraw() -> void:
	# Animation is driven by the 3D proxy. Keep a cheap revision for overlays.
	_queued_redraw_frame=Engine.get_process_frames()
func _queue_animated_redraw(interval := 0.08, force := false) -> void:
	if battle != null and battle._lite_fx:
		if not force and _animated_redraw_t > 0.0:
			return
		if not battle.unit_visual_active(position):
			return
		if not force:
			_animated_redraw_t = interval
	_request_redraw()


func _queue_motion_redraw() -> void:
	if battle != null and battle._lite_fx:
		if battle._mob_count > 260 and not selected:
			# Keep the existing per-instance cadence; reject before projecting.
			var stride := 3 if battle._mob_count > 500 else 2
			if entity_id % stride != int(Engine.get_physics_frames()) % stride:
				return
		if not battle.unit_visual_active(position):
			return
	_request_redraw()


func _mass_visuals() -> bool:
	return battle != null and battle._mob_count > 320 and not selected and not is_hero and not is_building and not is_resource


func _ultra_mass_visuals() -> bool:
	return battle != null and battle._mob_count > 500 and not selected and not is_hero and not is_building and not is_resource


func _mass_status_visuals() -> bool:
	return battle != null and battle._lite_fx and not selected and not is_hero and not is_building and not is_resource


func _phys_body(delta: float) -> void:
	var real_battle: bool = battle != null and is_instance_valid(battle) and battle.get_script() == SagaBattle
	if real_battle:
		if not battle._gameplay_rng_issue.is_empty(): return
	elif battle != null and not _gameplay_rng_fault().is_empty():
		return
	var tribute_roll := not art_variant.is_empty() and not is_building and TributeCartWheel.enabled(self)
	var tribute_motion_origin := position if tribute_roll else Vector2.ZERO
	if _story_pose_t > 0.0:
		_story_pose_t -= delta
		if _story_pose_t <= 0.0:
			art_variant = _pose_previous_variant
			remove_meta("story_pose")
			_request_redraw()
	if not story_outcome.is_empty() or is_captive:
		return
	if _animated_redraw_t > 0.0:
		_animated_redraw_t = maxf(0.0, _animated_redraw_t - delta)
	if is_building:
		if hp <= 0.0:
			return   # 已被摧毁的建筑：停止一切活动（节点随后由主控释放；自检直接置 hp=0 时也安全）
		if not is_resource and not is_constructing and hp < max_hp * 0.65:
			_burn_t += delta   # 受损起火：驱动火苗/浓烟动画（仅受损建筑每帧重绘，常态零开销）
			_queue_animated_redraw()
		if not passengers.is_empty():
			for pg in passengers:   # 驻军缓慢回血（经典RTS式）
				if is_instance_valid(pg) and pg.hp > 0.0 and pg.hp < pg.max_hp:
					pg.hp = minf(pg.max_hp, pg.hp + 9.0 * delta)
		# 建筑分支先返回，不能依赖步兵分支更新控制计时。只阻止攻击，
		# 不冻结招募、研究、驻军回复或已发出的弹道。
		var unable_to_attack := _stun_t > 0.0 or _disarm_t > 0.0
		_stun_t = maxf(0.0, _stun_t - delta)
		_disarm_t = maxf(0.0, _disarm_t - delta)
		if atk > 0.0 and not is_resource and not is_constructing:
			_tower_tick(delta, unable_to_attack)   # 防御塔（箭楼）固定索敌射击
		if not is_constructing and not _train_queue.is_empty():
			_production_tick(delta)
			if not _gameplay_rng_fault().is_empty(): return
		elif not is_constructing and _research_key != "":
			_research_t -= delta
			if _research_t <= 0.0:
				var rk := _research_key
				_research_key = ""
				if battle != null:
					battle.on_research_done(self, rk)
		# 建筑/资源点动画时钟：炊烟·资源被采摇晃（建筑物理在此 return，不走下面的 _idle_t）
		if is_resource or _has_smoke():
			_idle_t += delta
			# Gold only moves while the harvest pulse is active. Draw its last
			# pulse step as well, so the canvas settles at the unshifted position.
			var animated := not is_resource or res_kind == "wood" or _harvest_pulse > 0.0
			if _harvest_pulse > 0.0:
				_harvest_pulse = maxf(0.0, _harvest_pulse - delta * 2.0)
			if animated and (not is_resource or res_kind != "wood" or key != "tree" \
					or battle == null or not battle.defer_far_tree_sway(self)):
				_queue_animated_redraw(0.08, is_resource and res_kind != "wood" and _harvest_pulse <= 0.0)
		return
	if _dying:
		_death_t += delta
		# A lethal hit sets the same short white flash as any other hit. Death used
		# to return before the normal decay below, leaving all 1.4 seconds tinted.
		if _flash > 0.0:
			_flash = maxf(0.0, _flash - delta)
		_queue_animated_redraw()
		if _death_t >= DEATH_DUR:
			queue_free()
		return
	if garrisoned:
		return   # 驻军中：藏在建筑里，停止一切活动（移动/索敌/动画）
	if _cd > 0.0:
		_cd = maxf(0.0, _cd - delta)
	if _flash > 0.0:
		_flash = maxf(0.0, _flash - delta)
		_queue_animated_redraw(0.08, _flash <= 0.0)
	if _shi_en_hurt_t > 0.0:
		_shi_en_hurt_t = maxf(0.0, _shi_en_hurt_t - delta)
		_request_redraw()

	# 梁山兵熟悉水泊、补给充足，脱战 6 秒后缓慢回血；官军远征无此待遇
	if _combat_cool > 0.0:
		_combat_cool = maxf(0.0, _combat_cool - delta)
	if _hit_recent_t > 0.0:
		_hit_recent_t = maxf(0.0, _hit_recent_t - delta)
	# 只有受伤时才汇总英雄被动与装备回血。
	if hp < max_hp:
		var regen := 0.0
		if faction == FACTION_LIANG and _combat_cool <= 0.0:
			regen += 2.5
		var passive_regen := _passive_regen()
		regen += passive_regen
		if regen > 0.0:
			var hp_before_regen := hp
			var amount := regen * delta
			if encounter != null:amount=encounter.recovery(self,amount,"regen")
			hp = minf(max_hp, hp + amount)
			# 只把英雄被动产生的份额计入治疗；通用脱战补给不算英雄战绩。
			if _track_combat_stats and passive_regen > 0.0 and battle != null:
				var effective_regen := hp - hp_before_regen
				battle.record_hero_combat_healing(self, self, effective_regen * passive_regen / regen)
			if passive_regen > 0.0 and hp > hp_before_regen and _idle_t >= float(get_meta(&"_trait_regen_at", 0.0)):
				# 每次真实回血后至多四秒一次。脱战补给、装备独立回血都没有技能演出。
				set_meta(&"_trait_regen_at", _idle_t + 4.0)
				for slot in ability_slots:
					if slot["passive"] and int(slot["rank"]) > 0 \
							and float(_match_ability(slot["id"]).get("effect", {}).get("regen", 0.0)) > 0.0:
						_show_trait(String(slot["id"]), "regen")
			_request_redraw()

	# 技能冷却/充能（各槽）与临时增益计时
	if not ability_slots.is_empty():
		_tick_ability_slots(delta)
	if inventory != null:
		inventory.tick(delta)
		if not _gameplay_rng_fault().is_empty(): return
	if _temp_atk_t > 0.0:
		_temp_atk_t -= delta
		if _temp_atk_t <= 0.0:
			temp_atk = 1.0
			_temp_atk_source = ""
	if _temp_atk_add_t > 0.0:
		_temp_atk_add_t -= delta
		if _temp_atk_add_t <= 0.0:
			temp_atk_add = 0.0
			_temp_atk_add_source = ""
	if _parallel_haste_t > 0.0:
		_parallel_haste_t -= delta
		if _parallel_haste_t <= 0.0:
			_clear_parallel_haste()
	if _temp_speed_t > 0.0:
		_temp_speed_t -= delta
		if _temp_speed_t <= 0.0:
			_finish_speed_slot()
	if _temp_move_boost_t > 0.0:
		_temp_move_boost_t -= delta
		if _temp_move_boost_t <= 0.0:
			_temp_move_boost = 1.0
	if _temp_evasion_t > 0.0:
		_temp_evasion_t -= delta
		if _temp_evasion_t <= 0.0:
			_temp_evasion = 0.0
	if _temp_lifesteal_t > 0.0:
		_temp_lifesteal_t -= delta
		if _temp_lifesteal_t <= 0.0:
			temp_lifesteal = 0.0
			_lifesteal_source = ""
	# 三碗不过岗：醉酒期间周期性重掷移动/攻速倍率（醉态飘忽）
	if _drunk_t > 0.0:
		_drunk_t -= delta
		_drunk_reroll -= delta
		if _drunk_reroll <= 0.0:
			_drunk_reroll = 1.4
			var drunk_move_roll: Dictionary = _gameplay_randf_range_checked(_drunk_lo, _drunk_hi)
			if not drunk_move_roll.ok: return
			_drunk_move = float(drunk_move_roll.value)
			var drunk_atk_roll: Dictionary = _gameplay_randf_range_checked(_drunk_lo, _drunk_hi)
			if not drunk_atk_roll.ok: return
			_drunk_atk = float(drunk_atk_roll.value)
			_buff_glow = maxf(_buff_glow, 0.5)
		if _drunk_t <= 0.0:
			_drunk_move = 1.0
			_drunk_atk = 1.0
	# 醉神：物免倒计时；结束瞬间把期间挡下物理伤害的 50% 转化为回血
	if _phys_immune_t > 0.0:
		_phys_immune_t -= delta
		if _phys_immune_t <= 0.0:
			if _absorbed_phys > 0.0:
				heal(_absorbed_phys * 0.5, self)
				_buff_glow = 1.0
			_absorbed_phys = 0.0
			_drunk_god_bonus_per_hit = 0.0
			_drunk_god_stacks = 0
	if _stats_mitigation_t > 0.0:
		_stats_mitigation_t = maxf(0.0, _stats_mitigation_t - delta)
	if _lin_guard_t > 0.0:
		_lin_guard_t = maxf(0.0, _lin_guard_t - delta)
		if _lin_guard_t <= 0.0:
			_lin_guard_rank = 0
			_lin_guard_used = false
	if _lin_spear_t > 0.0:
		_lin_spear_t = maxf(0.0, _lin_spear_t - delta)
		if _lin_spear_t <= 0.0:
			_lin_spear_target_id = 0
			_lin_spear_stacks = 0
	# 护甲削减计时
	if _def_down_t > 0.0:
		_def_down_t -= delta
		if _def_down_t <= 0.0:
			_def_down = 0.0
	# 致盲计时（武松 E）：期间攻击必失
	if _blind_t > 0.0:
		_blind_t -= delta
	# 概率障目计时（公孙胜 Q）：只影响普攻命中率，离开雨区后很快恢复。
	if _attack_miss_t > 0.0:
		_attack_miss_t -= delta
		if _attack_miss_t <= 0.0:
			_attack_miss_chance = 0.0
	# 技能原语计时：护盾 / 沉默 / 临时攻速
	if _shield_t > 0.0:
		_shield_t -= delta
		if _shield_t <= 0.0:
			_shield = 0.0
			_shield_ability = ""
			_shield_peak = 0.0
	if _silence_t > 0.0:
		_silence_t = maxf(0.0, _silence_t - delta)
	if _root_t > 0.0:
		_root_t = maxf(0.0, _root_t - delta)
		_queue_animated_redraw(0.08, _root_t <= 0.0)
	if _disarm_t > 0.0:
		_disarm_t = maxf(0.0, _disarm_t - delta)
		_queue_animated_redraw(0.08, _disarm_t <= 0.0)
	if _taunt_t > 0.0:
		_taunt_t = maxf(0.0, _taunt_t - delta)
		if _taunt_t <= 0.0 or _taunt_src == null or not is_instance_valid(_taunt_src) or _taunt_src.hp <= 0.0:
			_taunt_t = 0.0
			_taunt_src = null
			if _chase_intent == CHASE_FORCED:
				_chase_intent = CHASE_AUTO
		_queue_animated_redraw(0.08, _taunt_t <= 0.0)
	if _channel_t > 0.0:
		_channel_t = maxf(0.0, _channel_t - delta)
		_queue_animated_redraw(0.08, _channel_t <= 0.0)
	if _invis_t > 0.0:
		_invis_t = maxf(0.0, _invis_t - delta)
		if _invis_t <= 0.0:
			modulate.a = 1.0   # 隐身自然结束 → 现形（_stealth_pass 下一帧亦会校正）
		_queue_animated_redraw(0.08, _invis_t <= 0.0)
	if _hex_t > 0.0:
		_hex_t = maxf(0.0, _hex_t - delta)
		_queue_animated_redraw(0.08, _hex_t <= 0.0)
	if _form_t > 0.0:
		_form_t = maxf(0.0, _form_t - delta)
		if _form_t <= 0.0:
			_end_form()   # 变身到期 → 还原形态
		_queue_animated_redraw(0.08, _form_t <= 0.0)
	if _dmg_amp_t > 0.0:
		_dmg_amp_t -= delta
		if _dmg_amp_t <= 0.0:
			_dmg_amp = 0.0
	if not _damage_reduction_sources.is_empty():
		for source_id in _damage_reduction_sources.keys():
			var state: Dictionary = _damage_reduction_sources[source_id]
			state["t"] = float(state["t"]) - delta
			if float(state["t"]) <= 0.0:
				_damage_reduction_sources.erase(source_id)
		_refresh_damage_reduction()
	if _temp_atkspeed_t > 0.0:
		_temp_atkspeed_t -= delta
		if _temp_atkspeed_t <= 0.0:
			temp_atkspeed = 1.0
			_atkspeed_source = ""
	if _attack_speed_slow_t > 0.0:
		_attack_speed_slow_t -= delta
		if _attack_speed_slow_t <= 0.0:
			_attack_speed_slow = 1.0
	if not _aura_atkspeed_sources.is_empty():
		for source_id in _aura_atkspeed_sources.keys():
			var aura_state: Dictionary = _aura_atkspeed_sources[source_id]
			aura_state["t"] = float(aura_state["t"]) - delta
			if float(aura_state["t"]) <= 0.0:
				_aura_atkspeed_sources.erase(source_id)
		_refresh_aura_atkspeed()
	# 限时召唤物：寿命到 → 消散
	if _summon_ttl > 0.0:
		_summon_ttl -= delta
		if _summon_ttl <= 0.0 and not _dying and hp > 0.0:
			_summon_ttl = 0.0
			if battle != null and battle.has_method("despawn_summon"):
				battle.despawn_summon(self)
				if not _gameplay_rng_fault().is_empty(): return
	if _buff_glow > 0.0:
		_buff_glow = maxf(0.0, _buff_glow - delta)
		_queue_animated_redraw(0.08, _buff_glow <= 0.0)
	if _giveup_t > 0.0:
		_giveup_t = maxf(0.0, _giveup_t - delta)   # 追击放弃冷却：到点后可重新锁定旧目标
	if _blocker_check_t > 0.0:
		_blocker_check_t = maxf(0.0, _blocker_check_t - delta)
	if manual_order_t > 0.0:
		manual_order_t = maxf(0.0, manual_order_t - delta)
	if _manual_stop_t > 0.0:
		_manual_stop_t = maxf(0.0, _manual_stop_t - delta)
	if mission_order_arrival_t > 0.0:
		mission_order_arrival_t = maxf(0.0, mission_order_arrival_t - delta)
		if mission_order_arrival_t <= 0.0:
			mission_order_target = Vector2.INF
			mission_order_token = 0

	# 星际/红警式硬占位兜底：机动单位若被「放」进建筑占地（出生/钩拽/闪现/直点建筑中心），
	# 弹出到占地外沿。寻路层本就把占地当 solid（走不进）；这里只兜传送类落点。10Hz 限流。
	_eject_t -= delta
	if _eject_t <= 0.0:
		_eject_t = 0.1
		if not is_building and not garrisoned and hp > 0.0 and battle != null:
			battle.eject_from_buildings(self)

	if _target != null:
		var target_invalid: bool = not is_instance_valid(_target) or _target.hp <= 0.0 or _target.garrisoned \
				or not _target.story_outcome.is_empty() or _target._invis_t > 0.0
		if not target_invalid and battle != null:
			if real_battle:
				if battle.fog and faction == FACTION_LIANG and _target.faction == FACTION_GUAN and not battle.target_visible_to(self, _target):
					target_invalid = true
			elif battle.has_method("target_visible_to") and not battle.target_visible_to(self, _target):
				target_invalid = true
		if target_invalid:
			_target = null   # 目标若已驻入建筑（隐身无敌）→ 放弃追击
	if _hua_lock_target != null and (not is_instance_valid(_hua_lock_target) or _hua_lock_target.hp <= 0.0 \
			or _hua_lock_target.garrisoned or not _hua_lock_target.story_outcome.is_empty() or _hua_lock_target._invis_t > 0.0):
		_clear_hua_lock()
	# 施放其他技能会暂时清掉普通攻击目标；技能结束后若 E 的连珠箭尚未打完，就继续优先射原目标。
	if _target == null and _hua_lock_target != null and hua_lock_active() and not _action_queue_busy():
		var lock_vis := true
		if battle != null:
			if real_battle:
				lock_vis = not (battle.fog and faction == FACTION_LIANG and _hua_lock_target.faction == FACTION_GUAN) or battle.target_visible_to(self, _hua_lock_target)
			elif battle.has_method("target_visible_to"):
				lock_vis = battle.target_visible_to(self, _hua_lock_target)
		if lock_vis:
			attack_after_cast(_hua_lock_target)

	# 引导施法（凌振轰天连炮等）：定身、不索敌/不移动/不普攻，逐 tick 结算由 battle._channel_pass 负责。
	# 计时递减已在上面 timer 段完成；被眩晕/沉默/拖走时 _break_channel 会清零本状态。
	if _channel_t > 0.0:
		_stepped = false
		_queue_animated_redraw()
		return

	# 普通施法抬手是正式动作状态：定身、停攻、停索敌；归零后的技能结算由 SagaBattle 下一物理帧完成。
	if _cast_t > 0.0:
		_cast_t = maxf(0.0, _cast_t - delta)
		_stepped = false
		_queue_animated_redraw(0.08, _cast_t <= 0.0)
		return

	# 冲锋窗口（李逵 W）：优先于普通状态机。蓄力期原地，冲刺期高速平移撞伤。
	if _charge_t > 0.0 or _charge_dash > 0.0:
		_do_charge_step(delta)
		return

	if _stun_t > 0.0:
		_stun_t = maxf(0.0, _stun_t - delta)   # 眩晕（踩地板）：呆立，本帧不索敌/不移动/不攻击
		_queue_animated_redraw(0.08, _stun_t <= 0.0)
	else:
		# 嘲讽(taunt)：dur 内强制锁定并攻击 _taunt_src，压过玩家指令与 AI 大脑（仅上面的眩晕能盖过）
		if _taunt_t > 0.0 and _taunt_src != null and is_instance_valid(_taunt_src) and _taunt_src.hp > 0.0 and _target != _taunt_src:
			_follow_target = null
			_follow_offset = Vector2.ZERO
			_target = _taunt_src
			_chase_intent = CHASE_FORCED
			_state = ST_CHASE
		var stride_origin := position
		if _state == ST_IDLE and not _queue.is_empty() and not _action_queue_busy():
			_done_order()   # 技能真正结算后先执行Shift后续命令，不先被闲置索敌抢走。
		match _state:
			ST_IDLE:
				# 已到任务现场、正等待前一项办理结束：短凭证由任务层逐帧验资格后续期。
				# 不让待机索敌/守备归位抢走玩家到达意图；取消或失效后仍会自然恢复。
				var awaiting_task := (mission_order_arrival_t > 0.0 and waiting_manual_mission_arrival()) or _action_queue_busy()
				if not passive and not is_worker and not awaiting_task and _manual_stop_t <= 0.0:   # 工人不主动索敌
					_acq_t -= delta
					if _acq_t <= 0.0:
						_acq_t = 0.04 if (battle != null and battle.selection.has(self)) else 0.12
						_acquire()
				if _target != null:
					_chase_intent = CHASE_AUTO
					if not _has_home:
						_home = position
						_has_home = true
					_repath = 0.0
					_idle_push_t = 0.0
					_state = ST_CHASE
				elif not awaiting_task and stance == STANCE_DEFEND and _has_home and _amove_dest == Vector2.ZERO and position.distance_to(_home) > 30.0 \
						and (not map.roads or map.is_open_world(_home,movement_profile)):
					# A target that escapes/gives up can end a chase directly in idle.
					# Defensive guards still return home; explicit Stop resets this
					# anchor and Hold Position never enters this branch.
					_begin_move(_home)
				elif faction == FACTION_GUAN and _amove_dest != Vector2.ZERO and battle != null:
					# 进攻方呆住看门狗：没目标却停在原地超 2.5s → 重新攻击移动压向聚义厅，半路遇我方单位就接着打
					_idle_push_t += delta
					if _idle_push_t > 2.5:
						_idle_push_t = 0.0
						var hall = battle.main_base(FACTION_LIANG)
						var dest: Vector2 = hall.position if (hall != null and is_instance_valid(hall)) else _amove_dest
						order_amove(dest)
			ST_MOVE:
				if _follow_path(delta):
					# 路径提前耗尽但离目的地还远（被挤出路线/跳点吃光路径导致截断）→ 重新寻路续走。
					# 与 ST_AMOVE 同款兜底；否则半路转 IDLE 被待机索敌勾走，表现为「走一半回头打两下」。
					if position.distance_to(_move_retry_pos) > 24.0:
						_move_retry = 0   # 有实际推进 → 重置计数（长途拥挤行军允许多次重寻）
					if _has_home and position.distance_to(_home) > 70.0 and _move_retry < 3:
						_move_retry += 1
						_move_retry_pos = position
						var mh := _home
						_begin_move(mh, true)
					else:
						_done_order()
			ST_AMOVE:
				if _target == null:
					# A 移动时收紧索敌半径，但保留足够侧翼宽度；否则往一个方向 A 地板时，
					# 侧边敌人擦身接敌却没进窄扫描圈，会表现成“接敌但不打”。
					# 限流 ~8 次/秒：兵海里大量「无目标 A 移动」单位每帧重扫，是索敌开销的最大头。
					_acq_t -= delta
					if (battle != null and battle._no_opt) or _acq_t <= 0.0:
						_acq_t = 0.04 if (battle != null and battle.selection.has(self)) else 0.12
						_acquire(maxf(atk_range + radius + 56.0, 180.0), true)
				if _target != null:
					_resume_amove = true
					_chase_intent = CHASE_AMOVE
					_repath = 0.0
					_state = ST_CHASE
				elif _waiting_patrol_retry(delta):
					pass
				elif _follow_path(delta):
					# 路径走完但离目的地还远（被挤出路线/目的地不可达）→ 有限重寻。
					# 原逻辑会在空路径时每物理帧重跑 A*；末波几个卡墙残兵就能把帧率压垮。
					var engaged_blocker := position.distance_to(_amove_dest) > 70.0 and _try_attack_path_blocker()
					if engaged_blocker:
						pass
					elif position.distance_to(_move_retry_pos) > 24.0:
						_move_retry = 0
					if not engaged_blocker and position.distance_to(_amove_dest) > 70.0 and _move_retry < 3:
						_move_retry += 1
						_move_retry_pos = position
						_begin_amove(_amove_dest, true)
					elif not engaged_blocker:
						_done_order()
			ST_CHASE:
				_do_chase(delta)
			ST_GATHER:
				_do_gather(delta)
			ST_RETURN:
				_do_return(delta)
			ST_BUILD:
				_do_build(delta)
			ST_REPAIR:
				_do_repair(delta)
			ST_GARRISON:
				_do_garrison(delta)
			ST_FOLLOW:
				_do_follow(delta)
		if _stepped:
			motion_step = position - stride_origin
			if is_cavalry and motion_step.length_squared() > .04:
				_saddle_forward = motion_step.normalized()

	# 动画状态推进：步频随移速，骑兵更快；停下时平滑收势
	if real_battle:
		if not battle._gameplay_rng_issue.is_empty(): return
	elif battle != null and not _gameplay_rng_fault().is_empty():
		return
	if tribute_roll:
		_tribute_wheel_angle = fposmod(_tribute_wheel_angle + TributeCartWheel.phase_delta(self, position - tribute_motion_origin, radius * 3.7 * visual_scale), TAU)
	var audible_step := _stepped and (selected or is_hero or is_cavalry)
	_move_blend = move_toward(_move_blend, 1.0 if _stepped else 0.0, delta * 6.0)
	_stepped = false
	_idle_t += delta
	if _move_blend > 0.01:
		var prev := _anim_t
		# 步频与「实际移速」(含 MOVE_SCALE 减速) 挂钩：腿不再比身体快、不再刨地（原来没乘 MOVE_SCALE→偏快）
		_anim_t += delta * (13.0 if is_cavalry else 9.5) * MOVE_SCALE * (base_speed / 72.0)
		# 每半个步频相位 = 一次落脚 → 扬尘
		if floori(_anim_t / PI) != floori(prev / PI):
			_spawn_dust()
			if real_battle and audible_step and faction == FACTION_LIANG:
				var sound := "splash" if movement_profile == "water" else "hoof" if is_cavalry else "foot"
				battle.unit_sound(self, sound, -5.5 if selected else -10.0, .055, 230 if is_cavalry else 178)
		_queue_motion_redraw()
	if not _dust.is_empty():
		var keep := 0
		for i in range(_dust.size()):
			var d = _dust[i]
			d.t -= delta
			if d.t > 0.0:
				if keep != i:
					_dust[keep] = d
				keep += 1
		if keep != _dust.size():
			_dust.resize(keep)
		_request_redraw()
	if _lunge > 0.0:
		# 未接触时可以跟随对手小幅转向，不允许切走以后再追溯旧目标的伤害。
		if not _pending_done and not is_ranged:
			if not is_instance_valid(_pending_target) or _target != _pending_target:
				_interrupt_strike()
			else:
				var aim := _pending_target.position - position
				if aim.length_squared() > 0.01:
					var bearing := clampf(_lunge_dir.angle_to(aim), -TAU * delta, TAU * delta)
					_lunge_dir = _lunge_dir.rotated(bearing)
		var prev_l := _lunge
		_lunge = maxf(0.0, _lunge - delta * _swing_speed)
		if not _pending_done and not is_ranged and (selected or is_hero) and _lunge > _hit_at:
			var gust := minf(.97, _hit_at + .092 * _swing_speed)
			if prev_l > gust and _lunge <= gust:
				_emit_action("strike_wind", -12.5 if selected else -17., .06, 92)
		if not _pending_done and prev_l > _hit_at and _lunge <= _hit_at:
			_deal_hit()
			if real_battle:
				if not battle._gameplay_rng_issue.is_empty(): return
			elif battle != null and not _gameplay_rng_fault().is_empty():
				return
		_request_redraw()
	if _flinch != Vector2.ZERO:
		_flinch = _flinch.move_toward(Vector2.ZERO, delta * 90.0)
		_queue_animated_redraw(0.08, _flinch == Vector2.ZERO)
	_movement_watchdog(delta)


## 以累计位移刷新观察锚点，而不是把每帧不到2px的正常行军误当成停滞。
func _movement_watchdog(delta: float) -> void:
	if (_state != ST_MOVE and _state != ST_AMOVE and _state != ST_CHASE and _state != ST_GATHER and _state != ST_RETURN) \
		or _root_t > 0.0 or _stun_t > 0.0 \
		or (_patrolling and _move_retry >= 3 and _path_i >= _path.size()):
		_stuck_t = 0.0
		_last_pos = position
		return
	if position.distance_squared_to(_last_pos) >= MOVE_PROGRESS_DISTANCE * MOVE_PROGRESS_DISTANCE:
		_stuck_t = 0.0
		_last_pos = position
		return
	_stuck_t += delta
	if _stuck_t < MOVE_STALL_SECONDS:
		return
	_stuck_t = 0.0
	_last_pos = position
	match _state:
		ST_AMOVE:
			_begin_amove(_amove_dest, true)
		ST_MOVE:
			# 进攻波次的官军施法后可能自动返回驻点。只有连续受阻时，
			# 才允许它还击已在兵器范围内的对手；纯移动与守备令仍优先。
			if _falling_back and _can_retaliate_on_return():
				_acquire(atk_range + radius + 16.0, true, true)
				if is_instance_valid(_target):
					_falling_back = false
					_repath = .0
					_state = ST_CHASE
					return
			if _has_home:
				_begin_move(_home, true)
			else:
				_path_i = mini(_path_i + 1, _path.size())
		ST_CHASE, ST_GATHER, ST_RETURN:
			_repath = 0.0


## 近战量的是脚底投影中心之间的距离。单人绕行用的圆盘还包含队列空隙，
## 不能再把两个圆的半径叠加到刀尖上。16 逻辑点为一米，数据在固定步内可用。
func _on_foot() -> bool:
	return movement_profile == "land" and not (is_cavalry or is_resource or is_building or is_summon or is_objective) \
			and key not in ["siege_ram", "siege_cata", "war_elephant", "tiger", "wolf"]


const CONTACT_STANCE := {
	# 徒手、腰牌与短兵。
	"wu_song_mengzhou":18.4, "jiang_menshen_fists":18.4, "jiao_ting":18.4,
	"song_jiang":18.4, "wu_song":22.0, "shi_qian":22.2, "shi_xiu":22.2,
	"sun_erniang":22.2, "yan_qing":22.2, "gu_dasao":22.2, "ma_lin":22.2,
	"shi_qian_lantern":17.0, "bai_sheng":17.0, "hn_bai_sheng":17.0,
	"cai_jiu":19.0, "chai_jin":19.0, "lao_duguan":18.3, "zhu_zhaofeng":19.0,
	"gao_qiu":19.0, "tong_guan":19.0, "lou_luo":16.75,
	# 双手枪与单手长柄。高低差及缩放由已测的角色出招宽度吸收。
	"lin_chong":34.0, "liang_qiang":32.0, "yang_wen":32.0, "wang_huan":33.0,
	"wen_da":33.0, "xu_jing":34.0, "shan_tinggui":34.0, "lu_junyi":36.0,
	"xu_ning":39.0, "li_yun":39.0, "xie_bao":38.0, "gou_lian":37.5,
	"ruan_xiaoqi":38.0, "zhang_heng":39.0, "tong_meng":38.0, "yang_lin":39.0,
	"chen_da":39.0, "song_wan":39.0, "du_qian":39.0, "li_zhong":39.0, "yu_baosi":39.0,
	# 刀斧与杆棒。
	"liu_tang":30.0, "ding_desun":30.0, "jiang_menshen":32.0, "chao_gai":27.8,
	"yang_zhi":27.8, "shi_jin":27.8, "shi_yong":27.8, "tao_zongwang":27.8,
	"xue_yong":27.8, "zou_run":27.8, "li_kui":24.8, "lu_zhishen":28.0, "suo_chao":24.3,
	"liang_dao":25.6, "guan_dao":25.6,
}


func _hand_reach() -> float:
	if not art_variant.is_empty():
		if CONTACT_STANCE.has(art_variant): return float(CONTACT_STANCE[art_variant])
		# 黄泥冈为商客装扮，自带朴刀，不能继承英雄原本的长枪距离。
		if art_variant.begins_with("hn_"): return 25.6
	if CONTACT_STANCE.has(key): return float(CONTACT_STANCE[key])
	match _weapon_kind():
		WK.FIST: return 18.4
		WK.IRON_STAFF: return 29.1
		WK.SPEAR:
			# 旧数据会把射程 ≥ 28 的短刀一并猜成长枪，明确的枪势才可伸远。
			if setup_def.get("weapon_profile", "") == "spear": return 32.5
		WK.AXE: return 24.8
	return 25.6


const SHORT_RIDERS := ["gao_qiu", "zhu_hu", "hu_sanniang", "hu_yanzhuo", "peng_qi", "li_congji", "dong_ping",
		"huang_xin", "sun_li", "xuan_zan", "sun_xin", "duan_jingzhu"]
const POLE_RIDERS := ["guan_qi", "zhu_long", "zhu_qi", "lian_huan_ma", "han_tao", "guan_jingqi",
		"gong_wang", "shi_wengong", "liang_ma", "camel_rider", "wang_wende", "duan_pengju", "guan_sheng",
		"zhu_tong", "hao_siwen", "lu_fang", "guo_sheng", "wang_ying", "zhou_tong"]


func _mounted_fighter() -> bool:
	return is_cavalry and movement_profile == "land" and (key in SHORT_RIDERS or key in POLE_RIDERS)


## 骑士交手时从鞍侧递出兵器。持短兵需要让马身多偏一点，避免挥向自己的马颈。
func saddle_angle(t: SagaUnit) -> float:
	if key == "gao_qiu": return .956 if is_instance_valid(t) and t.is_cavalry else .72
	if key == "camel_rider": return .334
	if key in POLE_RIDERS: return .292
	return .406 if key in SHORT_RIDERS else .0


func resting_mount_axis() -> Vector2:
	if _saddle_forward != Vector2.ZERO: return _saddle_forward
	# 新部署和旧快照沿用原来的确定性开场朝向。
	var heading := (PI if faction else .0) + lerpf(-.65, .65, fposmod(entity_id * .73205, 1.))
	return Vector2(sin(heading), cos(heading))


## 侧击马身时不能再加上整段马颈的长度。只用快照中已有的逻辑朝向，
## 避免把镜头、骨骼姿势或上一个渲染帧的位移混入伤害与分离计算。
func _horse_extension(t: SagaUnit, front: float) -> float:
	var axis := Vector2.ZERO
	if t._charge_t > 0.0 or t.dashing():
		axis = t._charge_dir
	elif t._lunge > 0.0:
		axis = t._lunge_dir
		if is_instance_valid(t._pending_target) and (t._pending_target._on_foot() or t._pending_target._mounted_fighter()):
			axis = axis.rotated(-t.saddle_angle(t._pending_target))
	elif t._state == ST_CHASE and is_instance_valid(t._target):
		axis = t._target.position - t.position
	elif t._state in [ST_MOVE, ST_AMOVE, ST_FOLLOW] and t._path_i >= 0 and t._path_i < t._path.size():
		axis = t._path[t._path_i] - t.position
	if axis.is_zero_approx(): axis = t.resting_mount_axis()
	var along := axis.normalized().dot(t.position.direction_to(position))
	# 正迎量到马颈，追尾只量到臀侧。短兵走鞍侧，略近于长杆。
	if is_cavalry:
		var flank := 1.4 if key in SHORT_RIDERS else 3.25
		return lerpf(flank, front if along >= .0 else 7.9, smoothstep(.30, .94, absf(along)))
	# 马正面取胸骨，侧面取鞍下肋部；不能把头颈的前伸量折算成腰肋的宽度。
	return lerpf(.15, front if along >= .0 else 6.4, smoothstep(.22, .95, absf(along)))


func strike_reach(t: SagaUnit) -> float:
	if encounter!=null and rune_reach>0. and key=="tao_zongwang":
		var rule=encounter.glyphs.verses.get(key)
		if not rule or rule.u!=self or not rule.over_bank(t):return _base_strike_reach(t)
	return _base_strike_reach(t)+(rune_reach if encounter!=null and not t.is_building else .0)

func _base_strike_reach(t: SagaUnit) -> float:
	var original := atk_range + radius + t.radius
	if is_ranged or t.is_building or t.is_resource: return original
	if _on_foot():
		if t._on_foot(): return minf(original, _hand_reach())
		# 马颈在鞍座前，步战从近侧触及坐骑。
		if t._mounted_fighter(): return minf(original, _hand_reach() + _horse_extension(t, 4.6))
	elif _mounted_fighter() and (t._on_foot() or t._mounted_fighter()):
		var seated := 19.5 if key == "gao_qiu" else (26.0 if key in SHORT_RIDERS else 34.0)
		return minf(original, seated + (_horse_extension(t, 10.3) if t.is_cavalry else 0.0))
	return original


## 玩家点名合围时普通步卒收起行军预留的挥臂空隙。双方必须已在同一个敌人近旁；
## 骑兵、英雄、远程以及经过战圈的其它单位继续使用原有间距。
static func press_gap(a: SagaUnit, b: SagaUnit, normal: float) -> float:
	if a.faction != b.faction: return engaged_gap(a, b, normal)
	if a._state != ST_CHASE or b._state != ST_CHASE or a._target != b._target \
			or a._chase_intent != CHASE_EXPLICIT or b._chase_intent != CHASE_EXPLICIT \
			or a.is_ranged or b.is_ranged or a.is_hero or b.is_hero: return normal
	var mark := a._target
	if not is_instance_valid(mark) or mark.hp <= 0.0 or mark.faction == a.faction \
			or not mark._on_foot() or not a._on_foot() or not b._on_foot(): return normal
	const LIMIT_SQ := 68.0 * 68.0
	if a.position.distance_squared_to(mark.position) > LIMIT_SQ or b.position.distance_squared_to(mark.position) > LIMIT_SQ: return normal
	return minf(normal, maxf(15.75, (a.radius + b.radius) * .72))


## 仅收窄正在交手的敌对步兵彼此的站位。未交手的行军、友军、房屋和寻路膨胀半径不变。
## 探测续追时，可按要追的人计算接触距离，不能把正在清路的短兵相接当成已经让路。
## 缺省仍用当前交手对象，查询不会临时改动任何一方的实际目标。
static func engaged_gap(a: SagaUnit, b: SagaUnit, normal: float, pursuit: SagaUnit = null) -> float:
	var left := (a._target if pursuit == null else pursuit) == b and a._state == ST_CHASE and not a.is_ranged
	var right := b._target == a and b._state == ST_CHASE and not b.is_ranged
	if a.faction == b.faction: return normal
	# 快活林预警会主动清掉仇恨。出拳收脚和冲撞蓄力仍是同一次贴身交锋，
	# 此时恢复行军半径会把蒋门神推离地上已经亮出的冲撞起点。
	if not (left or right):
		if (a._cast_t > 0.0 or b._cast_t > 0.0 or a._stun_t > 0.0 or b._stun_t > 0.0) and (
				(a.art_variant == "wu_song_mengzhou" and b.art_variant == "jiang_menshen_fists") or
				(b.art_variant == "wu_song_mengzhou" and a.art_variant == "jiang_menshen_fists")):
			return minf(normal, 16.4)
		return normal
	var gap := normal
	if a.is_cavalry or b.is_cavalry:
		# 奔跑中的目标每步可能走过一整点。追尾时给跟进留出同样的余量，
		# 否则移动碰撞会拒绝进入攻击距离的最后一步。对峙不改变站位。
		if left or (right and a._pressing_in_melee(pursuit)):
			gap = minf(gap, a.strike_reach(b) - (2.2 if left and b.motion_step.length_squared() > .09 else 1.0))
		if right or (left and b._pressing_in_melee()):
			gap = minf(gap, b.strike_reach(a) - (2.2 if right and a.motion_step.length_squared() > .09 else 1.0))
	elif a._on_foot() and b._on_foot():
		# 长兵合围短刀时，侧面几人的攻击站位也会挡住短刀迈向正敌的最后一步。
		# 对正在还击的两方同时留出贴身余量。仍按原兵器距离验伤，不增射程。
		if left or (right and a._pressing_in_melee(pursuit)): gap = minf(gap, a._hand_reach() - 2.0)
		if right or (left and b._pressing_in_melee()): gap = minf(gap, b._hand_reach() - 2.0)
	return gap


func _pressing_in_melee(pursuit: SagaUnit = null) -> bool:
	# 护盾和醉神可能让本次接触不扣血。看对战距离，不用掉血计时推断是否贴身。
	var foe := _target if pursuit == null else pursuit
	return _state == ST_CHASE and not is_ranged and is_instance_valid(foe) \
			and not foe.is_building and not foe.is_resource \
			and position.distance_squared_to(foe.position) < 45.0 * 45.0


# 逻辑坐标存于单精度向量。两人刚好贴到半径之和时，回写位置最多差一个
# 1024 处的浮点步长，不能让碰撞认为已到位、兵器却永远够不着。
const CONTACT_TOLERANCE := 1.0 / 8192.0

## Melee attacks reach the actual occupied edge of a solid building. Its art
## radius is smaller than its navigation footprint (a house is 3x3 cells), so
## testing distance to that radius leaves legal adjacent path endpoints out of
## reach forever. Foot combat has its own weapon envelope.
func _melee_target_in_range(t: SagaUnit, extra := 0.0) -> bool:
	if t.is_building and not t.is_resource and map != null and bool(t.get_meta("footprint_blocked", false)):
		var cell: Vector2i = t.get_meta("fcell", map.world_to_cell(t.position))
		var half := int(t.get_meta("fhalf", GameMap.footprint_half_for(t.radius)))
		var lo := Vector2(cell - Vector2i(half, half)) * GameMap.CELL
		var hi := lo + Vector2.ONE * float((2 * half + 1) * GameMap.CELL)
		var contact := Vector2(clampf(position.x, lo.x, hi.x), clampf(position.y, lo.y, hi.y))
		var toward := contact - position
		if toward.length() > atk_range + radius + extra:
			return false
		# The final quarter-pixel belongs to the target's own solid footprint.
		# The approach before it must still be legal terrain: a different wall or
		# shoreline cannot be ignored just because the building is in melee reach.
		var approach := contact - toward.normalized() * minf(0.25, toward.length())
		return map._segment_open(position, approach, movement_profile)
	var limit := strike_reach(t) + extra
	if not t.is_building and not t.is_resource: limit += CONTACT_TOLERANCE
	return position.distance_squared_to(t.position) <= limit * limit


## 收最后一步，不再停在上一轮寻路留下的目标中心。墙角、缠绕和其他敌人的阻挡
## 仍然有效。贴身时主要解决目标后退，绕位仍走现有路径。
func _step_into_reach(delta: float, d: float, reach: float) -> bool:
	if _root_t > 0.0 or d > reach + GameMap.CELL or d <= reach or map == null: return false
	if _chase_intent == CHASE_EXPLICIT and (_repath <= 0.0 or _on_flank()): return false
	if _chase_t >= .35 and (_repath <= 0.0 or _path_i < _path.size() - 1): return false
	var toward := _target.position - position
	# 追赶正在远离的单位时，最后一步要留出对方下一步的位移。
	# 仍受自身步幅、地形和碰撞约束。起手和命中都按原武器距离复核。
	var lead := clampf(toward.dot(_target.motion_step) / d, .0, 1.5 if is_cavalry or _target.is_cavalry else 1.3)
	var step := minf(current_move_speed(position) * delta, d - reach + .65 + lead)
	if step <= 0.0: return false
	var next := position + toward * (step / d)
	if not map.body_open(position, next, movement_profile, radius): return false
	if battle != null and (battle.get_script() == SagaBattle or battle.has_method("can_unit_step")) and not battle.can_unit_step(self, next): return false
	# 原地起步也要有下一步的方向，否则友军分离不能判断谁已经占好位置。
	if _path_i >= _path.size():
		_path = PackedVector2Array([_target.position])
		_path_i = 0
		_repath = .4
	elif _path_i == _path.size() - 1:
		_path[_path_i] = _target.position
	_face_dir(toward)
	position = next
	_stepped = true
	return true


## 点杀时绕到空着的一面。路点和临时占位只在原有的重寻周期内有效，
## 没有长期排队或跨帧全局名册。目标转身不改变站位，明显移步才重寻。
func _on_flank() -> bool:
	return _flank_id != 0 and _path_i < _path.size() and _state == ST_CHASE \
			and _chase_intent == CHASE_EXPLICIT and is_instance_valid(_target) \
			and _flank_id == _target.entity_id and _flank_at.distance_squared_to(_target.position) < 36.0


func _flank_path(reach: float, distance: float) -> PackedVector2Array:
	var none := PackedVector2Array()
	if distance > reach + GameMap.CELL * 1.5 or distance < .01 or reach <= 1.0 \
			or movement_profile != "land" or not map.clearance or _target.is_building or _target.is_resource \
			or battle == null or not battle.has_method("units_near"):
		return none
	var center := _target.position
	var occupied := PackedVector2Array()
	var clearance := PackedFloat32Array()
	for u: SagaUnit in battle.units_near(center, reach + GameMap.CELL):
		if not is_instance_valid(u) or u == self or u == _target or u.hp <= 0.0 or u.is_building or u.is_resource \
				or u.garrisoned or u.movement_profile != movement_profile or u.story_outcome != "":
			continue
		var gap := press_gap(self, u, radius + u.radius + 2.0)
		var outer := reach + gap
		if u.faction == faction and u._target == _target and u._repath > .0 and u._on_flank():
			# 同伴已沿着外圈绕位，在他前面不抢终点，身后却可以补上空位。
			occupied.append(u._path[-1])
			clearance.append(gap * gap)
		elif center.distance_squared_to(u.position) < outer * outer:
			occupied.append(u.position)
			clearance.append(gap * gap)
	if occupied.is_empty() or not map.body_open(position, center, movement_profile, radius): return none
	var outward := (position - center) / distance
	for i in 36:
		var angle := (PI / 18.0) * ceilf(float(i) * .5) * (1.0 if (entity_id + i) % 2 else -1.0)
		var goal := center + outward.rotated(angle) * (reach - .8)
		var used := false
		for j in occupied.size():
			if occupied[j].distance_squared_to(goal) < clearance[j]:
				used = true
				break
		if used: continue
		var route := PackedVector2Array()
		var start := position
		var count := ceili(absf(angle) / (PI / 6.0)) if absf(angle) > .4 else 0
		# 大角度沿外圈分段走，不能用穿过目标的弦线，也不能跨墙、跨水。
		for part in range(1, count + 1):
			var turn := center + outward.rotated(angle * part / count) * (reach + radius * 1.7)
			if not map.body_open(start, turn, movement_profile, radius):
				used = true
				break
			route.append(turn)
			start = turn
		if used or not map.body_open(start, goal, movement_profile, radius): continue
		route.append(goal)
		return route
	return none


func _can_retaliate_on_return() -> bool:
	return faction == FACTION_GUAN and stance == STANCE_AGGRO and not is_ranged and not passive \
			and _amove_dest != Vector2.ZERO and not manual_order_active and _queue.is_empty() \
			and not _patrolling and not is_worker and not is_noncombat and _uses_defense_rules()


const GateThreat := preload("res://chronicle/defense/threat84.gd")

func _guard_leash() -> float:
	if stance == STANCE_DEFEND: return 150.0
	if stance == STANCE_HOLD: return atk_range + radius + 18.0
	return 320.0


## 只在目标失效或放弃追击时额外查一次邻格。接战期间保留攻击冷却、原驻点、
## A 移动和巡逻终点，不能把每次击杀的位置当作下一次警戒的起点。
func _continue_engagement() -> bool:
	if battle == null or passive or is_worker or is_noncombat or stance == STANCE_PASSIVE \
			or _manual_stop_t > 0.0 or waiting_manual_mission_arrival() or _action_queue_busy():
		return false
	if _resume_amove:
		_acquire(maxf(atk_range + radius + 56.0, 180.0), true)
	else:
		if _chase_intent != CHASE_AUTO or not _queue.is_empty():
			return false
		var leash := _guard_leash()
		if _has_home and position.distance_squared_to(_home) > leash * leash:
			return false
		_acquire(-1.0, true, false, leash)
	if _target == null:
		return false
	if not _resume_amove and not _has_home:
		_home = position
		_has_home = true
	_chasing_path_blocker = false
	_flank_id = 0
	_repath = 0.0
	_path = PackedVector2Array()
	_path_i = 0
	return true


## 后排箭矢先到时，自动还击可能被前排挡住。只在普攻就绪且现目标不可及时
## 检查贴身敌人，沿用可见性、驻点、据守和合法目标规则。绝不截断出招或接管点名。
func _retaliate_in_reach(delta: float) -> bool:
	if (_hit_recent_t <= 0.0 and _chase_t < .24) or _cd > 0.0 or not _pending_done or is_ranged or is_worker \
			or _chase_intent not in [CHASE_AUTO, CHASE_AMOVE] or _chasing_path_blocker \
			or stance == STANCE_PASSIVE or passive or battle == null or _disarm_t > 0.0:
		return false
	_acq_t -= delta
	if _acq_t > 0.0: return false
	_acq_t = 0.12
	var prior := _target
	var progress := _chase_best_distance
	var leash := _guard_leash() if _chase_intent == CHASE_AUTO else INF
	_acquire(atk_range + radius + 20.0, true, true, leash)
	# 短刀可能比外围战士的占位半径短。先贴近挡路的前排，不能穿到后面一层。
	if _target == null and _on_foot() and stance != STANCE_HOLD:
		var front := _hand_reach() + 7.0
		if position.distance_squared_to(prior.position) > front * front:
			_acquire(front, true, false, leash)
	if _target == null:
		_target = prior
		_chase_best_distance = progress
		return false
	_chase_last_id = _target.get_instance_id()
	_path = PackedVector2Array()
	_path_i = 0
	_repath = 0.0
	return true


func _do_chase(delta: float) -> void:
	# 攻关兵处理关外拦截。正常向寨门行进时不增加任何邻格扫描。
	if faction == FACTION_GUAN and _resume_amove and _chase_intent == CHASE_AMOVE \
			and _target != null and (_target.key != "stockade_gate" or (not is_ranged and _chase_t >= 0.65)) \
			and _lunge <= 0.0 and not manual_order_active and has_meta("defense_lane") \
			and not passive and stance != STANCE_PASSIVE and stance != STANCE_HOLD:
		_acq_t -= delta
		if _acq_t <= 0.0:
			_acq_t = 0.35
			GateThreat.review_contact(self)
	if _target != null and _target.get_instance_id() != _chase_last_id:
		_chase_last_id = _target.get_instance_id()   # 换了目标 → 追击计时重置
		_chase_t = 0.0
		_chase_best_distance = INF
	if _target == null:
		_chase_t = 0.0
		# 玩家点名目标结束后直接完成该命令并接下一条队列，不绕回旧驻守点。
		if _chase_intent == CHASE_EXPLICIT or _chase_intent == CHASE_FORCED:
			if _chase_intent == CHASE_EXPLICIT and _queue.is_empty() and not _patrolling:
				_home = position
				_has_home = true
				_acq_t = 0.0
			_chase_intent = CHASE_AUTO
			_done_order()
			return
		# 附近仍有合法目标时直接接战。整片敌群清空后才恢复行军或归位。
		if _continue_engagement():
			return
		if _resume_amove:
			_begin_amove(_amove_dest, true)
		elif stance == STANCE_HOLD or not _queue.is_empty():
			_done_order()
		elif _chase_intent == CHASE_AUTO and _has_home and position.distance_to(_home) > 30.0:
			var h := _home
			_begin_move(h)
			_falling_back = _can_retaliate_on_return()
			_home = h
		elif is_worker and _gather_node != null and is_instance_valid(_gather_node) and _gather_node.res_left > 0.0:
			_begin_gather(_gather_node)   # 工人反击退敌后续采
		else:
			_done_order()
		return
	var hua_locked := has_hua_locked_attack(_target)
	# 牵引距离：进攻=320 远追；守备=150 短追；据守=只在攻击范围内（绝不挪）
	# 玩家单位（或任何非进攻姿态单位）追击过远则脱离、回防，防止被引离阵地
	# 例外：托管(auto_micro)且进攻姿态的英雄不受牵引——主动压上交战、退守交给托管大脑
	if not hua_locked and _chase_intent == CHASE_AUTO and _has_home and not _resume_amove and not (auto_micro and stance == STANCE_AGGRO) \
			and (faction == FACTION_LIANG or stance != STANCE_AGGRO) \
			and position.distance_to(_home) > _guard_leash():
		_target = null
		var h2 := _home
		_begin_move(h2)
		_home = h2
		return
	var d := position.distance_to(_target.position)
	var reach := strike_reach(_target)
	var within_reach := d <= reach if is_ranged else _melee_target_in_range(_target)
	if not within_reach and not hua_locked and _retaliate_in_reach(delta):
		d = position.distance_to(_target.position)
		reach = strike_reach(_target)
		within_reach = _melee_target_in_range(_target)
	if within_reach or hua_locked:
		if _flank_id != 0:
			_flank_id = 0
			_repath = .0
		_chase_t = 0.0   # 已进攻击范围（咬住了）：追击计时清零
		_chase_best_distance = d
		_face_dir(_target.position - position)
		if _cd <= 0.0:
			_attack()
	elif (stance == STANCE_HOLD or (_chase_intent==CHASE_AUTO and _keeping_cover())) and _chase_intent != CHASE_EXPLICIT and _chase_intent != CHASE_FORCED:
		# 据守：目标跑出攻击范围就放手，原地不动，不追
		_target = null
		_done_order()
	else:
		# 追不上判定：连续追同一目标却始终够不着 → 超时放手（对方更快则更早放弃），
		# 拉黑该目标 GIVEUP_COOLDOWN 秒并就近重新索敌，免得一路追死/被旁敌砍死。
		_chase_t += delta
		# A faster unit standing still is still catchable. Only time without
		# meaningful closing progress counts toward abandoning this pursuit.
		if d < _chase_best_distance - 12.0:
			_chase_best_distance = d
			_chase_t = 0.0
		var can_give_up := (_chase_intent == CHASE_AUTO or _chase_intent == CHASE_AMOVE) and not _chasing_path_blocker
		# Speed only affects the early give-up window; avoid terrain reads otherwise.
		var timed_out := can_give_up and _chase_t >= CHASE_GIVEUP_FAST and (
			_chase_t >= CHASE_GIVEUP or _target.current_move_speed() > current_move_speed() + 1.0)
		# 玩家点名攻击不因“目标更快”自行改令；只有目标连续不可达才结束，避免永远撞墙。
		var unreachable_explicit := _chase_intent == CHASE_EXPLICIT and _path_i >= _path.size() and _chase_t >= 3.5
		if timed_out or unreachable_explicit:
			_giveup_id = _target.get_instance_id()
			_giveup_t = GIVEUP_COOLDOWN
			_target = null
			_chase_t = 0.0
			if can_give_up and _continue_engagement():
				return   # _acquire 会跳过刚拉黑的目标，同时清除旧的追击路线。
			if _resume_amove:
				_begin_amove(_amove_dest, true)
			else:
				_done_order()
			return
		_repath -= delta
		if not is_ranged and reach < atk_range + radius + _target.radius and _step_into_reach(delta, d, reach):
			return
		if _repath <= 0.0:
			_repath = 0.4
			_path = map.find_path(position, _target.position, faction, movement_profile)
			_path_revision = map.navigation_revision() if manual_order_active else -1
			_flank_id = 0
			if _chase_intent == CHASE_EXPLICIT and not is_ranged and not _path.is_empty():
				var flank := _flank_path(reach, d)
				if not flank.is_empty():
					_path = flank
					_flank_id = _target.entity_id
					_flank_at = _target.position
			if _path.is_empty() and is_ranged:
				_path = map.find_firing_path(position,_target.position,reach,faction,movement_profile)
			if _path.is_empty() and _chasing_path_blocker and map.roads and _chase_t>.78:
				# Newly blocked approaches can invalidate the old breach order.
				# Resume the original march and resolve the first obstacle again.
				_chase_t=.0
				_begin_amove(_amove_dest,true)
				return
			_path_i = 0
		_follow_path(delta)


## 采集：走到资源点→采满或采空→回卸货点（ST_RETURN）
## 这座金矿此刻是否正被「别的」农民占用（在矿口实地开采）。自校验：占用者一旦离开矿口
## （转返还/移动/阵亡/改采别处）即自动判定为空——无需在各处显式释放，杜绝占位泄漏。
func gold_busy(w: SagaUnit) -> bool:
	var m := _gold_miner
	var active := m != null and is_instance_valid(m) and m.hp > 0.0 \
		and m._gather_node == self and m._state == ST_GATHER \
		and m.position.distance_to(position) <= radius + m.radius + 14.0 \
		and preload("res://chronicle/defense/mine_access.gd").guard(m, self)
	if not active:
		_gold_miner = null
	while not _gold_waiters.is_empty():
		var q = _gold_waiters[0]
		if q != null and is_instance_valid(q) and q.hp > 0.0 and q._gather_node == self and q._state == ST_GATHER \
				and preload("res://chronicle/defense/mine_access.gd").guard(q, self, true):
			break
		_gold_waiters.pop_front()
	if _gold_miner == w:
		return false
	if not _gold_waiters.has(w):
		_gold_waiters.append(w)
	return _gold_miner != null or (_gold_waiters[0] != w)


func _do_gather(delta: float) -> void:
	if _gather_node == null or not is_instance_valid(_gather_node) or _gather_node.res_left <= 0.0:
		if not _queue.is_empty():
			if _carry_amt > 0.0:
				_begin_return()
				return
			if _start_next_queued_order():
				return
		var n: SagaUnit = battle.nearest_resource(position, _carry_kind, self)
		if n != null:
			_gather_node = n
			_repath = 0.0
			_path = preload("res://chronicle/defense/mine_access.gd").path(self,n)
			_path_i = 0
		elif _carry_amt > 0.0:
			_begin_return()
		else:
			_done_order()
		return
	if _carry_amt > 0.0 and _carry_kind != _gather_node.res_kind:
		_begin_return()   # 同时保护旧存档/其他资源重定向入口，禁止混货后整袋按新种类结算。
		return
	if preload("res://chronicle/defense/mine_access.gd").can_gather(self,_gather_node):
		# 金矿独占：矿口已有人开采 → 先就近改采别的空金矿，没有就在矿口排队等候（不计 tick）
		if _gather_node.res_kind == "gold" and _gather_node.gold_busy(self):
			var other: SagaUnit = battle.nearest_free_gold(position, _gather_node, self)
			if other != null and other != _gather_node:
				_gather_node = other
				_repath = 0.0
				_path = preload("res://chronicle/defense/mine_access.gd").path(self,other)
				_path_i = 0
			else:
				_face_dir(_gather_node.position - position)   # 排队：面向矿口待命
			return
		if _gather_node.res_kind == "gold":
			_gather_node._gold_miner = self   # 占住矿口（独占开采）
			_gather_node._gold_waiters.erase(self)
		_carry_kind = _gather_node.res_kind
		_face_dir(_gather_node.position - position)
		_gather_anim_t += delta               # 采集挥击：每 ~0.7s 砍/凿一下（借攻击帧，纯表演）
		if _gather_anim_t >= 0.7 and _lunge <= 0.0:
			_gather_anim_t = 0.0
			_begin_cosmetic_swing(_gather_node.position - position)
		_gather_t += delta
		if _gather_t >= GATHER_TICK:
			_gather_t = 0.0
			var amt: float = minf(GATHER_PER_TICK, minf(GATHER_CAP - _carry_amt, _gather_node.res_left))
			_carry_amt += amt
			_gather_node.res_left -= amt
			if _carry_amt >= GATHER_CAP or _gather_node.res_left <= 0.0:
				if _gather_node.res_left <= 0.0:
					battle.deplete_resource(_gather_node)
					_gather_node = null
				_begin_return()
	elif is_instance_valid(_gather_node):
		_repath -= delta
		if _repath <= 0.0 or (_path_i >= _path.size() and (not _path.is_empty() or not map.roads)):
			_repath = 0.5
			_path = preload("res://chronicle/defense/mine_access.gd").path(self,_gather_node)
			_path_i = 0
		_follow_path(delta)


## 卸货：回最近卸货点入库→回资源点续采（自动循环）
func _do_return(delta: float) -> void:
	if _drop == null or not is_instance_valid(_drop) or _drop.hp <= 0.0 \
			or (map.roads and _repath <= 0. and not map.roads.accessible(map, map.world_to_cell(position), \
				map.world_to_cell(_drop.position), int(_drop.get_meta("fhalf", 1)))):
		_drop = battle.nearest_dropoff(position, faction)
		if _drop == null:
			_done_order()
			return
		_repath = 0.0
		_path = _contact_path(_drop)
		_path_i = 0
	# 卸货点占地已封路，工人只能停在外圈。触及半径必须按占地（而非视觉 radius）算，
	# 否则小占地的卸货点（如仓库 radius 20，封 3×3 格）外圈站位离中心 ~2.8 格 ≈ 90px，
	# 远超 radius+6=36，工人永远「到不了」→ 建好仓库后一群农民卡死不动。与 _do_build 同式。
	var fhalf := int(_drop.get_meta("fhalf", 1))
	var reach := maxf(_drop.radius, float((fhalf + 1) * GameMap.CELL) * 1.5) + radius + 8.0
	# 兜底：路已走完（贴到占地外圈、再近不了）即视为抵达——否则占地大/外圈被挤时工人会卡在 ST_RETURN 不卸货。
	var dd := position.distance_to(_drop.position)
	var path_done := _path_i >= _path.size()
	var arrived := dd <= reach or (path_done and dd <= reach + GameMap.CELL * 2.0)
	if map.roads:arrived = _at_structure(_drop, fhalf, reach)
	if arrived:
		if _carry_amt > 0.0:
			# 玩家吃精耕科技加成；其它阵营吃自家采集系数（难度手感，普通=1 与玩家对等）
			var tg: float = float(battle.tech_gather) if faction == FACTION_LIANG else float(battle.faction_gather_mult.get(faction, 1.0))
			var amt := int(round(_carry_amt * tg))
			battle.deliver_cargo(self,_drop,_carry_kind,amt)
		_carry_amt = 0.0
		var has_node := is_instance_valid(_gather_node) and _gather_node.res_left > 0.0
		# A different cargo kind belongs to the previous job. Start the selected node first,
		# including when resuming an older save halfway through that delivery.
		if not (has_node and _carry_kind != _gather_node.res_kind) and _start_next_queued_order():
			return
		if has_node:
			_begin_gather(_gather_node)
		else:
			var n: SagaUnit = battle.nearest_resource(position, _carry_kind, self if map.roads else null)
			if n != null:
				_begin_gather(n)
			else:
				_done_order()
	else:
		_repath -= delta
		if _repath <= 0.0 or (_path_i >= _path.size() and (not _path.is_empty() or not map.roads)):
			_repath = 0.5
			_path = _contact_path(_drop)
			_path_i = 0
		_follow_path(delta)


## 工人施工：走到工地→在范围内推进施工进度（建好则收工）
## Both the action clock and the visible hands use the same interaction edge.
func in_build_reach() -> bool:
	if not is_instance_valid(_build_site) or not _build_site.is_constructing:return false
	var half := int(_build_site.get_meta("fhalf", 1))
	var reach := float((half + 1) * GameMap.CELL) * 1.5 + radius + 8.0
	if not _at_structure(_build_site, half, reach):return false
	# Until the first worker arrives the site itself does not obstruct motion.
	return not (_build_site._pending_build and map.roads) or map._segment_open(position, _build_site.position, movement_profile)


func in_repair_reach() -> bool:
	if not is_instance_valid(_build_site) or _build_site.is_constructing or _build_site.hp <= 0.0 or _build_site.hp >= _build_site.max_hp:return false
	var half := int(_build_site.get_meta("fhalf", 1))
	return _at_structure(_build_site, half, float((half + 1) * GameMap.CELL) + radius + 6.0)


func _do_build(delta: float) -> void:
	if _build_site == null or not is_instance_valid(_build_site) or not _build_site.is_constructing:
		_build_site = null
		_finish_worker_task()   # 建完/工地没了 → 自动回去采集（若之前在采）
		return
	# 工地占地已封路，寻路只能停在外圈；等距投影下「外圈站位」离中心可达 ~2.8 格世界距离，
	# 故触及半径用 1.5× 网格距离来覆盖（否则工人停在够不着的地方，进度永远 0）。
	if in_build_reach():
		_face_dir(_build_site.position - position)
		_build_site.advance_build(delta)
	else:
		_repath -= delta
		if _repath <= 0.0 or (_path_i >= _path.size() and (not _path.is_empty() or not map.roads)):
			_repath = 0.5
			_path = _contact_path(_build_site)
			_path_i = 0
		_follow_path(delta)


## 工人修理：走到受损建筑→按比例花资源恢复 hp（资源不够则停修）
func _do_repair(delta: float) -> void:
	var bld := _build_site
	if bld == null or not is_instance_valid(bld) or bld.is_constructing or bld.hp <= 0.0 or bld.hp >= bld.max_hp:
		_build_site = null
		_finish_worker_task()
		return
	if in_repair_reach():
		_face_dir(bld.position - position)
		# 维修速度降至原来的 20%（修得更慢；总耗材不变，只是耗时拉长到 5 倍）
		var rate := bld.max_hp / maxf(float(bld.setup_def.get("build_time", 20.0)) * 0.5, 8.0) * 0.2
		var dh := rate * delta
		# 维修费改以木为主（金是全程瓶颈、木后期积压）：金份额只摊造价 15%，省下的 25% 金份额
		# 折成木支付，木本身仍按 40% 摊——总耗材价值不变，大头落在木上，给后期木头一个刚性去向。
		_repair_g += float(bld.setup_def.get("cost_gold", 0)) * 0.15 / maxf(bld.max_hp, 1.0) * dh
		_repair_w += (float(bld.setup_def.get("cost_wood", 0)) * 0.4 + float(bld.setup_def.get("cost_gold", 0)) * 0.25) \
			/ maxf(bld.max_hp, 1.0) * dh
		var sg := int(_repair_g)
		var sw := int(_repair_w)
		if sg > 0 or sw > 0:
			if battle.can_afford(sg, sw):
				battle.spend(sg, sw)
				_repair_g -= sg
				_repair_w -= sw
			else:
				_build_site = null
				_finish_worker_task()   # 没钱修了 → 回去采集攒资源
				return
		if faction==FACTION_LIANG and battle.level.has_method("defense_report"):
			battle.level.tally("repaired",minf(dh,bld.max_hp-bld.hp))
		bld.hp = minf(bld.max_hp, bld.hp + dh)
		bld._request_redraw()
		if bld.hp >= bld.max_hp:
			_build_site = null
			_finish_worker_task()
	else:
		_repath -= delta
		if _repath <= 0.0 or (_path_i >= _path.size() and (not _path.is_empty() or not map.roads)):
			_repath = 0.5
			_path = _contact_path(bld)
			_path_i = 0
		_follow_path(delta)


## 建筑施工推进（在建筑单位上调用；多个工人各加 delta → 经典RTS式加速）
func advance_build(delta: float) -> void:
	if not is_constructing:
		return
	if _pending_build:
		# 工人走到、起第一锤：虚影 → 实体工地。此刻才封路 + 立基（之前都是「虚的」，可被穿过、不可被攻击）。
		if battle!=null and map!=null and map.roads!=null:
			if not Evacuation.clear_site(battle,self):
				if not has_meta("awaiting_site"):
					set_meta("awaiting_site",true)
					if faction==FACTION_LIANG:
						battle.msg(Localize.text("工地周围没有空位，请移开士兵再开工。"),3.)
				return
			if has_meta("awaiting_site"):remove_meta("awaiting_site")
		_pending_build = false
		if battle != null and battle.has_method("register_building_footprint"):
			battle.register_building_footprint(self)
		hp = max_hp * 0.1
		_request_redraw()
	build_progress += delta
	hp = max_hp * clampf(0.1 + 0.9 * build_progress / maxf(build_time, 0.1), 0.1, 1.0)
	_request_redraw()
	if build_progress >= build_time:
		is_constructing = false
		build_progress = build_time
		hp = max_hp
		if battle != null:
			battle.on_building_complete(self)
		_request_redraw()


func production_wait_label() -> String:
	var water := not _train_queue.is_empty() and battle!=null \
		and String(battle._defs.get(_train_queue[0],{}).get("movement_profile","land"))=="water"
	return Localize.text("等待下水") if water else Localize.text("等待出口")


## 建筑生产：完成且出口可用时才出队；堵口的成船仍可取消并退费。
func _production_tick(delta: float) -> void:
	if battle==null: return
	if production_blocked:
		_production_retry-=delta
		if _production_retry>0: return
	_train_t = maxf(0.0,_train_t-delta)
	if _train_t <= 0.0:
		var key: String = _train_queue[0]
		if not battle.on_unit_trained(self,key):
			if not _gameplay_rng_fault().is_empty(): return
			if not production_blocked and faction==FACTION_LIANG:
				battle.msg(Localize.format_text("%s：%s%s", [display_name, production_wait_label(), "，请清开出口；取消队列可退资源。"]),4)
			production_blocked=true
			_production_retry=0.5
			return
		production_blocked=false
		_production_retry=0.0
		_train_queue.pop_front()
		_player_train_until=maxi(0,_player_train_until-1)
		if not _train_queue.is_empty():
			_train_t = battle.train_time_for(_train_queue[0])


## 防御塔：固定索敌，冷却到就开火。读 setup_def 实现各塔特化：
##   target_priority=="hero" → 优先索敌敌方英雄（五雷法坛）；bonus_hero → 命中英雄倍伤；
##   splash → 落点溅射（霹雳炮）；slow_mult/slow_dur → 命中减速（拒马）。
func _tower_tick(delta: float, controlled := false) -> void:
	_cd = maxf(0.0, _cd - delta)
	_muzzle_t = maxf(0.0, _muzzle_t - delta)
	_tower_aim_hold = maxf(0.0, _tower_aim_hold - delta)
	if controlled or _stun_t > 0.0 or _disarm_t > 0.0:
		return
	if _target != null and (not is_instance_valid(_target) or _target.hp <= 0.0 or _target.garrisoned or _target.story_outcome != "" \
			or _target._invis_t > 0.0 or position.distance_to(_target.position) > atk_range + (_target.radius if _uses_defense_rules() else 60.0) \
			or (battle != null and battle.has_method("target_visible_to") and not battle.target_visible_to(self, _target))):
		_target = null
	if _target == null:
		if String(setup_def.get("target_priority", "")) == "hero":
			_tower_acquire_hero()   # 法坛：先锁英雄
		if _target == null:
			_acquire()              # 无英雄(或非法坛)→ 取最近
	if _target != null:
		_tower_aim = _dir8_cell(_target.position - position)   # 有目标→朝向跟随
		_tower_aim_hold = 0.55                                  # 持续顶满保持时间；目标丢失后才开始倒数
		var reach := atk_range + _target.radius
		if position.distance_to(_target.position) <= reach and _cd <= 0.0:
			_cd = atk_cd
			var dmg := atk * buff_atk
			if _target.is_hero:
				dmg *= float(setup_def.get("bonus_hero", 1.0))   # 法坛对英雄 3×
			var sp := float(setup_def.get("splash", 0.0))         # 霹雳炮溅射
			# Single-target tower fire follows ordinary armor. Preserve existing
			# splash damage until it has per-victim armor and saved provenance;
			# the primary target's armor must not leak into every blast victim.
			if sp <= 0.0:
				dmg = _target.physical_damage_after_armor(dmg)
			var sm := float(setup_def.get("slow_mult", 1.0))      # 拒马减速倍率
			var sd := float(setup_def.get("slow_dur", 0.0))       # 拒马减速时长
			battle.spawn_projectile(self, _target, dmg, false, sp, sm, sd)
			_muzzle_t = 0.18                                       # 炮口闪光（朝目标方向，转向开火感）
			# 驻军增援：每个驻入的远程兵额外放一箭（经典RTS式 garrison-fire）
			for pg in passengers:
				if is_instance_valid(pg) and pg.is_ranged and pg.hp > 0.0:
					battle.spawn_projectile(self, _target, _target.physical_damage_after_armor(pg.atk * 0.85))


## 五雷法坛专用索敌：警戒范围内优先取最近的「敌方英雄」；无英雄则留空(交回 _acquire 取最近)。
func _tower_acquire_hero() -> void:
	var best: SagaUnit = null
	var best_d := INF
	var cap: float = maxf(aggro_range, atk_range)
	for u in battle.units_near(position, cap):
		if u == self or not is_instance_valid(u) or u.faction == faction or u.hp <= 0.0 \
				or not u.is_hero or u.garrisoned or u.story_outcome != "" or u.is_captive:
			continue
		var d: float = position.distance_to(u.position)
		if (u.hidden_in_reeds and d > 75.0) or not battle.target_visible_to(self, u):
			continue
		if _uses_defense_rules() and d>atk_range+u.radius:continue
		if d <= cap and d < best_d:
			best = u
			best_d = d
	_target = best


## 尚未贴身的出招被明确打断时，耗去的攻击间隔不退还。弓箭有独立的撒放规则。
func _interrupt_strike(change_weapon := false) -> void:
	if _pending_done or (is_ranged and not change_weapon): return
	_pending_done = true
	_pending_target = null
	_lunge = 0.0
	_invis_strike_pending = 0.0


## 发起一次攻击：起手挥击动画，伤害延后到挥击命中瞬间结算（含起手预备）
func _attack() -> void:
	if not _gameplay_rng_fault().is_empty(): return
	if story_outcome != "" or is_captive or not is_instance_valid(_target) or _target.story_outcome != "":
		return
	_face_dir(_target.position - position, true)
	if _disarm_t > 0.0:
		return   # 缴械：出不了手（可移动/施法；_cd 不重置，解除后立刻能打）
	if _invis_t > 0.0:
		_invis_strike_pending = _invis_strike_bonus   # 破隐突袭：这一击兑现加成
		_break_invis()
	var attack_rate := maxf(_drunk_atk * maxf(temp_atkspeed, _aura_atkspeed) * atkspeed_mult * _attack_speed_slow, 0.1)
	_cd = atk_cd / attack_rate   # 增益取高值，再乘醉酒/被动与敌方攻速压制
	_combat_cool = 6.0
	_lunge = 1.0
	_lunge_dir = (_target.position - position).normalized()
	if is_cavalry: _saddle_forward = _lunge_dir
	_swing_kind = _weapon_kind()
	_pending_target = _target
	_pending_done = false
	if inventory != null and battle != null:
		battle.trigger_item_event(self, "on_attack", {"target": _target})
		if not _gameplay_rng_fault().is_empty(): return
	match _swing_kind:
		WK.SPEAR:
			_swing_speed = 2.8; _hit_at = 0.45   # 突刺（放慢看清，原 4.6）
		WK.AXE:
			_swing_speed = 1.8; _hit_at = 0.35   # 大斧抡砸·命中靠后（放慢，原 2.7）
		WK.IRON_STAFF:
			_swing_speed = 1.9; _hit_at = 0.38   # 浑铁禅杖横扫·重而不作刀斧劈砍
		WK.BOW:
			_swing_speed = 1.9; _hit_at = 0.42   # 张弓→撒放（放慢，原 2.9）
		_:
			_swing_speed = 2.1; _hit_at = 0.48   # 劈砍（放慢看清，原 3.6）
	# The authored hit phase and the attack cooldown share one rate. Otherwise a
	# fast next attack restarts _lunge before this one reaches its damage frame.
	# Fit unusually short base attack periods too; ordinary unbuffed weapons keep
	# their existing timing, and higher attack speed still grants more real hits.
	_swing_speed = maxf(_swing_speed, 1.0 / maxf(atk_cd, 0.01)) * attack_rate
	_request_redraw()


## 纯表演挥击（采集砍凿等）：只播挥击动作，不结算伤害（_pending_done=true 跳过 _deal_hit）。
func _begin_cosmetic_swing(logic_dir: Vector2) -> void:
	_pending_target = null
	_lunge = 1.0
	_lunge_dir = logic_dir.normalized() if logic_dir.length() > 0.01 else Vector2.RIGHT
	_swing_kind = _weapon_kind()
	_pending_done = true
	_swing_speed = 2.2   # 采集砍凿：放慢看清（与攻击同步）
	_hit_at = 0.5
	_request_redraw()


## 挥击命中瞬间：结算伤害 / 放箭 + 命中火花
func _emit_action(event: String, gain: float, spread: float, gap: int) -> void:
	if battle != null and is_instance_valid(battle) and battle.get_script() == SagaBattle:
		battle.unit_sound(self, event, gain, spread, gap)


func _deal_hit() -> void:
	if not _gameplay_rng_fault().is_empty(): return
	_pending_done = true
	var t := _pending_target
	if story_outcome != "" or t == null or not is_instance_valid(t) or t.hp <= 0.0 or t.story_outcome != "":
		return
	# 近战伤害点到来前目标已经脱离武器范围，则这一刀落空；避免隔着数个身位“粘住”命中。
	if not is_ranged:
		var physical := (_on_foot() or _mounted_fighter()) and (t._on_foot() or t._mounted_fighter())
		# 贴身时只给解算挤压留不足 4 厘米，真正脱身不会继续挨打。
		if not _melee_target_in_range(t, .6 if physical else 8.0) or t.garrisoned or _stun_t > 0.0 or _disarm_t > 0.0:
			_invis_strike_pending = 0.0
			return
		if physical and _lunge_dir.dot((t.position - position).normalized()) < .94:
			_invis_strike_pending = 0.0
			return
	# E 锁定的是「接下来五次普攻」而非五次命中：箭一旦撒放，即使被致盲/闪避也消耗一发。
	_consume_hua_locked_attack(t)
	_resolve_basic(t)


## 技能独立给出的攻击只借用正常出手结算。由技能挑选合法目标、控制发射节奏，
## 不抢走移动指令、普攻前摇、攻击间隔或正在使用的锁定箭数。
func fire_skill_attack(t: SagaUnit, fraction := 1.0, origin := Vector2.INF) -> void:
	if _can_fire_at(t):
		_resolve_basic(t, true, fraction, origin)


func _can_fire_at(t: SagaUnit) -> bool:
	if not is_ranged or not _gameplay_rng_fault().is_empty(): return false
	if hp <= 0.0 or is_queued_for_deletion() or garrisoned or story_outcome != "" or _disarm_t > 0.0 or _stun_t > 0.0: return false
	if not is_instance_valid(t) or t.is_queued_for_deletion() or t.hp <= 0.0 or t.faction == faction: return false
	return not t.garrisoned and t.story_outcome == "" and not t.is_resource and not t.is_captive


## 由一击派生的副箭保留自己的倍率和发射位置。携带命中特性，但不再衍生另一轮追射。
func fire_followup(t: SagaUnit, origin: Vector2, fraction: float, high := false) -> SagaProjectile:
	if not _can_fire_at(t) or fraction <= 0.0 or not _basic_connects(t): return null
	var roll := _critical_roll(t)
	if not _gameplay_rng_fault().is_empty(): return null
	var power := basic_attack_power() * fraction * (1.8 + crit_mult_bonus if roll >= 0.0 else 1.0)
	var shot := SagaProjectile.new()
	shot.trait_critical_slots_at_launch = _critical_trait_slots(roll) if roll >= 0.0 and is_hero else 0
	shot.trait_critical_at_launch = shot.trait_critical_slots_at_launch > 0
	battle.fx_root.add_child(shot)
	shot.position = origin
	shot.setup(self, t, secondary_basic_damage_against(t, power), roll >= 0.0)
	shot.damage_ability_id = SagaProjectile.FOLLOWUP
	if high: shot.launch_height = 2.67
	return shot


func _basic_connects(t: SagaUnit) -> bool:
	# 挥空保留出手的破风。没有接触点就不播碰撞声或命中火花。
	if _blind_t > 0.0:
		if t.encounter!=null:t.encounter.glyphs.missed(t,self,"blind")
		elif battle is SagaBattle and battle.field_talents:battle.field_talents.missed(t,self,"blind")
		return false
	# 黑雨障目：按当前概率令这次普攻落空；技能伤害不受影响。
	if _attack_miss_t > 0.0:
		var miss_roll: Dictionary = _gameplay_randf_checked()
		if not miss_roll.ok: return false
		if float(miss_roll.value) < _attack_miss_chance:
			if t.encounter!=null:t.encounter.glyphs.missed(t,self,"miss")
			elif battle is SagaBattle and battle.field_talents:battle.field_talents.missed(t,self,"miss")
			return false
	# 闪避（被动）：目标有几率整下闪开普攻（建筑/资源不闪）
	var target_evasion := t.current_evasion()
	if target_evasion > 0.0 and not t.is_building and not t.is_resource:
		var evasion_roll: Dictionary = _gameplay_randf_checked()
		if not evasion_roll.ok: return false
		if float(evasion_roll.value) < target_evasion:
			if t.encounter!=null:t.encounter.glyphs.missed(t,self,"evade")
			elif battle is SagaBattle and battle.field_talents:battle.field_talents.missed(t,self,"evade")
			if t.is_hero:
				t._show_evasion_trait(float(evasion_roll.value))
			return false
	return true


## 成功暴击时保留原始掷值以判定被动归属。建筑和资源不消耗随机数。
func _critical_roll(t: SagaUnit) -> float:
	if t.is_building or t.is_resource: return -1.0
	var roll: Dictionary = _gameplay_randf_checked()
	if not roll.ok: return -1.0
	var chance := clampf((0.25 if is_hero else 0.12) + crit_chance_bonus, 0.0, 1.0)
	return float(roll.value) if float(roll.value) < chance else -1.0


func _resolve_basic(t: SagaUnit, skill_attack := false, fraction := 1.0, origin := Vector2.INF) -> void:
	if not _basic_connects(t): return
	# 武松 R：学会后，有效近战普攻常驻分裂；主动期间才叠攻击层数。
	# 先叠后算，所以主动期当前这一刀立即吃到新增攻击，分裂也沿用同一层数。
	var wu_cleave := _wu_passive_cleave_fraction()
	var wu_cleave_hit := key == "wu_song" and wu_cleave > 0.0 and not is_ranged \
			and not t.is_building and not t.is_resource and not t.is_captive and not t.is_phys_immune()
	var wu_god_hit := wu_cleave_hit and _phys_immune_t > 0.0
	if wu_god_hit:
		_drunk_god_stacks = mini(_drunk_god_max_stacks, _drunk_god_stacks + 1)
		_buff_glow = 1.0
	# 出手失败不会耗掉水刀。只给本次的攻击快照加值，不动面板、攻速或其他分裂。
	var tide := _tide_slot >= 0 and not is_ranged and float(ability_slots[_tide_slot].cd_t) <= 0.0 \
			and not t.is_building and not t.is_resource and not t.is_captive and not t.is_phys_immune() \
			and t.faction != faction and battle is SagaBattle
	var wave: Dictionary = _slot_def(_tide_slot).effect if tide else {}
	var power := basic_attack_power() * fraction
	if tide:
		power += float(wave.tide_bonus) * int(ability_slots[_tide_slot].rank)
	var dmg := power
	if _invis_strike_pending > 0.0 and not skill_attack:
		if encounter!=null:
			var ambush=encounter.glyphs.verses.get(key)
			if ambush and ambush.u==self:ambush.event("ambush",{"target_unit":t})
		elif battle is SagaBattle and battle.field_talents:
			var observer=battle.field_talents.observe(self)
			if observer:observer.event("ambush",{"target_unit":t})
		dmg += _invis_strike_pending   # 破隐第一击加成（隐身潜行后突袭）
		_invis_strike_pending = 0.0
	if t.is_cavalry:
		dmg *= bonus_vs_cav
	# 兵种相克（枪>骑>远>步>枪）：克制目标普攻 +10%、被目标克制 −10%。仅作战单位间生效，建筑/资源不参与。
	if not t.is_building and not t.is_resource:
		dmg *= _counter_mult(t)
	# 投石车·攻城：仅对箭楼额外 ×N 伤害（其余建筑/单位无加成）
	if t.key == "arrow_tower" and setup_def.has("vs_tower"):
		dmg *= float(setup_def["vs_tower"])
	# 撞车·破城：对一切建筑 ×N 巨额伤害（撞车 atk 很低，全靠这个倍率拆楼）
	if t.is_building and setup_def.has("vs_building"):
		dmg *= float(setup_def["vs_building"])
	# 投石车对英雄单位伤害大减（笨重攻城器砸不准灵活英雄）：×vs_hero（如 0.3）
	if t.is_hero and setup_def.has("vs_hero"):
		dmg *= float(setup_def["vs_hero"])
	# 暴击：英雄 25%、普通兵 12%，伤害 ×1.8（建筑/资源不暴击，免得拆墙乱跳）
	var crit_roll := _critical_roll(t)
	if not _gameplay_rng_fault().is_empty(): return
	var crit := crit_roll >= 0.0
	var critical_slots := _critical_trait_slots(crit_roll) if crit and is_hero else 0
	if crit:
		dmg *= 1.8 + crit_mult_bonus
	# 林冲 E：命中且未被物免挡下才叠枪势；满层额外伤害不吃本次暴击倍率，但仍受目标护甲。
	var lin_spear: Dictionary = {}
	if not is_ranged and not t.is_phys_immune():
		lin_spear = _advance_lin_spear(t)
		dmg += float(lin_spear.get("bonus", 0.0))
	# 目标防御值：每点 +5% 等效血量 → 伤害 ÷(1+0.05·防御)。仅普通攻击在此减；技能走 take_damage 不经过这里。
	# 护甲削减（双戒刀）：有效防御 = 防御 − _def_down
	dmg = t.physical_damage_after_armor(dmg)
	# 李逵 E·蛮力：每次有效普攻只掷一次概率；飞斧自身直接结算伤害，不会递归触发本被动。
	_try_li_brawn_axes()
	if not _gameplay_rng_fault().is_empty(): return
	if _temp_atkspeed_t > 0.0 and temp_atkspeed > 1.0 and temp_atkspeed >= _aura_atkspeed \
			and not _atkspeed_source.is_empty() and battle is SagaBattle and _trait_visible():
		battle.art_event.emit("tempered", position, {"id":_atkspeed_source, "unit":self})
	if is_ranged:
		var splash_radius := float(setup_def.get("splash", 0.0))
		if battle is SagaBattle:
			battle.spawn_projectile(self, t, dmg, crit, splash_radius, 1.0, 0.0, critical_slots, "", skill_attack, origin)
		else:
			battle.spawn_projectile(self, t, dmg, crit, splash_radius)
		_emit_action(_attack_sfx_name(), -5.0, 0.14, 95)
	elif t.is_phys_immune():
		# 醉神·物理免疫：普通攻击被挡下，累计转血量；不结算伤害、不吸血
		t.absorb_physical_damage(dmg, self)
		if battle.has_method("spawn_impact"):
			battle.spawn_impact(t.position, false, t)
		_emit_action("strike_guard", -8.0, .055, 95)
	else:
		var lin_pool_before := maxf(0.0, t.hp) + maxf(0.0, t._shield)
		t.take_damage(dmg, self, crit, false, stat_ability_id, false, true)
		if not _gameplay_rng_fault().is_empty(): return
		var lin_actual := maxf(0.0, lin_pool_before - maxf(0.0, t.hp) - maxf(0.0, t._shield))
		if tide and lin_actual > 0.0:
			slot_start_cd(_tide_slot)
			_show_trait("guan_sheng_w", "tide", t)
			battle.secondary_arc(self, t, 1.0, float(wave.tide_reach), "guan_sheng_w",
					0, float(wave.tide_angle), position, power)
			if not _gameplay_rng_fault().is_empty(): return
		if crit and _critical_slot>=0 and lin_actual>0.0:
			_critical_contact(t,minf(dmg,lin_actual))
			if not _gameplay_rng_fault().is_empty():return
		if lin_actual > 0.0 and inventory != null and battle != null:
			battle.trigger_item_event(self, "on_hit", {"target": t, "damage": lin_actual, "crit": crit})
			if not _gameplay_rng_fault().is_empty(): return
		if bool(lin_spear.get("proc", false)) and lin_actual > 0.0:
			var spear_heal := heal(lin_actual * float(lin_spear.get("heal_frac", 0.0)), self)
			_buff_glow = 1.0
			if spear_heal > 0.0 or float(lin_spear.get("bonus", 0.0)) > 0.0:
				_show_trait("lin_predator", "spear", t)
		if not lin_spear.is_empty() and battle.has_method("spawn_lin_spear_stack"):
			battle.spawn_lin_spear_stack(self, t, int(lin_spear.get("stacks", 0)), bool(lin_spear.get("proc", false)))
		if wu_cleave_hit and battle.has_method("spawn_wu_cleave"):
			var side_hits: Array = battle.spawn_wu_cleave(self, t, wu_cleave)
			if not _gameplay_rng_fault().is_empty(): return
			if is_instance_valid(t) and t._trait_visible():
				# 只给离主落刀点最近的可见旁敌补短刀光。密阵时网格顺序可能先遇到最远者。
				var spark_target: SagaUnit
				var spark_dist := INF
				for other: SagaUnit in side_hits:
					if not is_instance_valid(other): continue
					var dist := t.position.distance_squared_to(other.position)
					if dist < spark_dist and other._trait_visible():
						spark_target = other
						spark_dist = dist
				if spark_target:
					_show_trait("wu_drunkgod", "cleave", spark_target)
		# 攻击携带（orb/被动）：额外纯伤 / 减速 / 几率眩晕
		var dealt_bonus := false
		var slowed := false
		var bashed := false
		if on_hit_dmg > 0.0:
			var pool_before := t.hp + t._shield
			t.take_damage(on_hit_dmg, self, false, false, stat_ability_id)
			if not _gameplay_rng_fault().is_empty(): return
			dealt_bonus = t.hp + t._shield < pool_before
		if on_hit_slow > 0.0:
			var old_speed := t.temp_speed
			var old_duration := t._temp_speed_t
			t.apply_slow(on_hit_slow, on_hit_slow_dur)
			slowed = t._basic_slow_changed(old_speed, old_duration)
		if bash_chance > 0.0 and not t.is_building and not t.is_resource:
			var bash_roll: Dictionary = _gameplay_randf_checked()
			if not bash_roll.ok: return
			if float(bash_roll.value) < bash_chance:
				var stun_before := t._stun_t
				t.apply_stun(bash_dur)
				bashed = t.hp > 0.0 and t._stun_t > stun_before
				if key=="lu_zhishen" and battle.has_signal("play_effect"):
					battle.play_effect.emit("bash",position,{"caster":self,"target":t.position,
						"target_unit":t,"id":_bash_trait_id(),"applied":bashed})
				elif encounter!=null:
					var verse=encounter.glyphs.verses.get(key)
					if verse and verse.u==self:
						verse.event("bash",{"target":t.position,"target_unit":t,"applied":bashed})
		var ls_result: Dictionary = lifesteal_frac()
		if not ls_result.ok: return
		var ls: float = ls_result.value
		var restored := 0.0
		# 闯关小兵的剩余生命常远低于这一斧的面板。只按实际扣掉的血与盾取血。
		var drain_base := minf(dmg, lin_actual) if encounter != null else dmg
		if ls > 0.0:
			restored = heal(drain_base * ls, self)
			if encounter!=null:encounter.glyphs.siphon(self,restored,_lifesteal_source,drain_base*ls,t)
		# 林冲·猎骑被动：打骑兵 cav_ls_chance 几率额外吸血 cav_ls_frac×伤害
		if cav_ls_chance > 0.0 and not t.is_building and not t.is_resource:
			var cav_lifesteal_roll: Dictionary = _gameplay_randf_checked()
			if not cav_lifesteal_roll.ok: return
			if float(cav_lifesteal_roll.value) < cav_ls_chance:
				heal(drain_base * (cav_ls_frac if t.is_cavalry else cav_ls_frac * 0.5), self)   # 打骑兵满额、非骑兵半额
				_buff_glow = 1.0
		if is_hero and (lin_actual > 0.0 or dealt_bonus or slowed or bashed or restored > 0.0):
			# 近战的附伤和控制独立结算。主伤为零时只提示确实生效的后续部分。
			_show_attack_traits(t, critical_slots, dealt_bonus, slowed, bashed, restored, -1 if lin_actual > 0.0 else 0, lin_actual > 0.0)
		var heavy: bool = _swing_kind in [WK.AXE, WK.IRON_STAFF] or crit
		if lin_actual > 0.0 and battle is SagaBattle:
			battle.spawn_impact(t.position, heavy, t, self)
		elif lin_actual > 0.0 and battle.has_method("spawn_impact"):
			battle.spawn_impact(t.position, heavy, t)


## 以下只读结算结果。下划线元数据仅控制表现，不入档。
## 常驻攻速、攻击、射程没有额外伤害段，只在有效普攻时偶尔提示本人。
const TRAIT_STANCES := {
	"hua_eye": true, "zhou_tong_e": true, "zou_yuan_e": true, "li_yun_e": true,
	"guan_valor": true, "jd_valor": true, "mu_hong_r": true, "liu_tang_e": true,
	"shi_xiu_e": true, "li_gun_e": true, "shan_tinggui_e": true, "zhu_gui_e": true,
	"hu_sanniang_e": true, "dong_ping_e": true,
}
const TRAIT_GAPS := {
	"stance": 5.0, "learn": 0.15, "evade": 0.38, "crit": 0.22, "bash": 0.22,
	"axes": 0.22, "spear": 0.22,
}


func _trait_visible() -> bool:
	if garrisoned or is_captive or not story_outcome.is_empty() or story_assistance_hidden() \
			or _invis_t > 0.0 or hidden_in_reeds or not fog_visible:
		return false
	if faction == FACTION_GUAN and is_instance_valid(battle) and battle.has_method("is_visible_world"):
		if battle is SagaBattle and battle.fog and (battle.map == null or battle._sight_now.is_empty()):
			return false
		return battle.is_visible_world(position)
	return true


func _show_trait(aid: String, trigger: String, victim: SagaUnit = null) -> void:
	if not is_instance_valid(battle) or not battle.has_signal("art_event") or hp <= 0.0 or not _trait_visible():
		return
	if victim != null and (not is_instance_valid(victim) or not victim._trait_visible()):
		return
	var now: float = battle.effect_clock if battle is SagaBattle else _idle_t
	var last: Dictionary = get_meta(&"_trait_last", {})
	# 加点和实效相互独立。同招同击有多种收益时只播一次，避免掷斧和吸血叠播。
	var cue := aid + "/learn" if trigger == "learn" else aid
	if now - float(last.get(cue, -10.0)) < float(TRAIT_GAPS.get(trigger, 0.72)):
		return
	last[cue] = now
	set_meta(&"_trait_last", last)
	battle.art_event.emit("trait", position, {"id": aid, "caster": self,
		"target": victim.position if victim != null else position, "target_unit": victim, "trigger": trigger})


func _show_evasion_trait(roll: float) -> void:
	# 重用实际闪避判定，按属性重算顺序先分给被动，装备及临时闪避的区间不播。
	var chance := 0.0
	for slot in ability_slots:
		if not slot["passive"] or int(slot["rank"]) <= 0:
			continue
		var eff: Dictionary = _match_ability(slot["id"]).get("effect", {})
		chance = minf(0.8, chance + float(eff.get("evasion", 0.0)) * int(slot["rank"]))
		if roll < chance:
			_show_trait(String(slot["id"]), "evade")
			return


func _bash_trait_id() -> String:
	# 与属性重算的覆盖顺序一致，换技或克隆后按实际负责本次眩晕的招式分流。
	for i in range(ability_slots.size() - 1, -1, -1):
		var slot: Dictionary = ability_slots[i]
		if slot.passive and int(slot.rank) > 0 and float(_match_ability(slot.id).get("effect", {}).get("bash_chance", 0.0)) > 0.0:
			return String(slot.id)
	return ""


func _trait_launch_mask() -> int:
	# 箭在空中升级时不把出手前未学的暴击或常驻加成追认给它。
	var mask := 0
	for i in ability_slots.size():
		if ability_slots[i]["passive"] and int(ability_slots[i]["rank"]) > 0:
			mask |= 1 << i
	return mask


## 仅在已判定暴击后读取同一骰值。概率按属性重算时的槽序累加，倍率在整个暴击区间生效。
func _critical_contact(t:SagaUnit,actual:float)->void:
	if t.is_building or t.is_resource or t.faction==faction or hp<=0.0:return
	var slot:Dictionary=ability_slots[_critical_slot]
	var row:Dictionary=HeroTraits.CRITICAL[slot.id]
	var i:=clampi(slot.rank,1,3)-1
	if row.has("shred") and t.hp>0.:
		t.apply_def_down(row.shred[i],2.)
	elif row.has("arc") and battle is SagaBattle:
		battle.secondary_arc(self,t,row.arc[i]*.01,72.,slot.id,2)
	elif row.has("drain"):
		heal(actual*row.drain[i]*.01,self,slot.id)

func _critical_trait_slots(roll: float, launch_mask := -1) -> int:
	if _critical_slot>=0:
		var profile:Dictionary=HeroTraits.CRITICAL[ability_slots[_critical_slot].id]
		# 只加概率时，基础暴击不额外播放被动演出。带附效的暴击均有自己的演出。
		if crit_mult_bonus<=0. and profile.size()==2 and roll>=0. and roll<.25:return 0
		return launch_mask & (1<<_critical_slot)
	var chance_slots := 0
	var multiplier_slots := 0
	var bonus := 0.0
	var base := 0.25 if is_hero else 0.12
	for i in ability_slots.size():
		var bit := 1 << i
		var slot: Dictionary = ability_slots[i]
		var rank := int(slot["rank"])
		if (launch_mask & bit) == 0 or not slot["passive"] or rank <= 0:
			continue
		var eff: Dictionary = _match_ability(slot["id"]).get("effect", {})
		if crit_mult_bonus > 0.0 and float(eff.get("crit_mult", 0.0)) > 0.0:
			multiplier_slots |= bit
		var start := base + bonus
		bonus += float(eff.get("crit_chance", 0.0)) * rank
		if base + bonus > start and (roll < 0.0 or (roll >= start and roll < base + bonus)):
			chance_slots |= bit
	# 旧箭只有“发生技能暴击”标记，缺少骰值。倍率已足以触发标记，或有多个概率来源时不猜概率槽。
	if roll < 0.0 and (multiplier_slots != 0 or (chance_slots & (chance_slots - 1)) != 0):
		return multiplier_slots
	return multiplier_slots | chance_slots


## 近远程普攻都在原减速结算后检查新挂、加深或续期。
func _basic_slow_changed(old_speed: float, old_duration: float) -> bool:
	return hp > 0.0 and not is_building and not is_resource and temp_speed < 1.0 and _temp_speed_t > 0.0 \
			and (temp_speed < old_speed or _temp_speed_t > old_duration)


func _show_attack_traits(t: SagaUnit, critical_slots: int, dealt_bonus: bool, slowed: bool,
		bashed: bool, restored: float, launch_mask := -1, direct_hit := true,
		orb_slots := Vector2i(-1, -1)) -> void:
	# 演出只消费本次真实回血，不二次查询带随机数的吸血倍率。
	if direct_hit and restored > 0.0 and _temp_lifesteal_t > 0.0 and temp_lifesteal > 0.0 \
			and not _lifesteal_source.is_empty() and battle is SagaBattle \
			and _trait_visible() and is_instance_valid(t) and t._trait_visible():
		battle.art_event.emit("siphon", position, {"id":_lifesteal_source, "caster":self,
			"target_unit":t, "restored":restored})
	# 普攻眩晕、减速取最后一个声明该项的已学被动。附伤、吸血和暴击按原结算叠加。
	for i in range(ability_slots.size() - 1, -1, -1):
		var slot: Dictionary = ability_slots[i]
		if not slot["passive"] or int(slot["rank"]) <= 0:
			continue
		var aid := String(slot["id"])
		var eff: Dictionary = _match_ability(aid).get("effect", {})
		var bit := 1 << i
		var active_at_launch := (launch_mask & bit) != 0
		var carries_bash := bashed and float(eff.get("bash_chance", 0.0)) > 0.0
		var carries_slow := (orb_slots.y & bit) != 0 and slowed and float(eff.get("on_hit_slow", 0.0)) > 0.0
		if carries_bash:
			bashed = false
		if carries_slow:
			slowed = false
		if carries_bash:
			_show_trait(aid, "bash", t)
		elif active_at_launch and (critical_slots & bit) != 0:
			_show_trait(aid, "crit", t)
		elif carries_slow:
			_show_trait(aid, "slow", t)
		elif restored > 0.0 and float(eff.get("lifesteal", 0.0)) > 0.0:
			_show_trait(aid, "lifesteal", t)
		elif (orb_slots.x & bit) != 0 and dealt_bonus and float(eff.get("on_hit_dmg", 0.0)) > 0.0:
			_show_trait(aid, "on_hit", t)
		elif active_at_launch and t.is_cavalry and float(eff.get("bonus_cav", 0.0)) > 0.0:
			_show_trait(aid, "cavalry", t)
		elif active_at_launch and TRAIT_STANCES.has(aid) and t._trait_visible() \
				and (float(eff.get("atk_add", 0.0)) > 0.0 or float(eff.get("atkspeed_add", 0.0)) > 0.0):
			_show_trait(aid, "stance")


## 普攻出手时的攻击力，尚未计入目标、暴击和本次专属附伤。
func basic_attack_power() -> float:
	return atk * buff_atk * temp_atk + temp_atk_add + _drunk_god_bonus_per_hit * float(_drunk_god_stacks)


## 一次不含暴击/破隐、但包含兵种相克与目标护甲的普通攻击伤害。
## 李逵「蛮力」飞斧对每个目标分别调用，避免拿主目标的骑兵/护甲系数套给整圈敌人。
func secondary_basic_damage_against(t: SagaUnit, strike_power := -1.0) -> float:
	if t == null or not is_instance_valid(t):
		return 0.0
	var dmg := basic_attack_power() if strike_power < 0.0 else strike_power
	if t.is_cavalry:
		dmg *= bonus_vs_cav
	if not t.is_building and not t.is_resource:
		dmg *= _counter_mult(t)
	if t.key == "arrow_tower" and setup_def.has("vs_tower"):
		dmg *= float(setup_def["vs_tower"])
	if t.is_building and setup_def.has("vs_building"):
		dmg *= float(setup_def["vs_building"])
	if t.is_hero and setup_def.has("vs_hero"):
		dmg *= float(setup_def["vs_hero"])
	dmg = t.physical_damage_after_armor(dmg)
	return dmg


## 武松 R 的常驻分裂比例。R 仍是可主动施放的混合技能，因此按已学等级即时读取，
## 不依赖主动是否处于持续期，也无需把 R 伪装成 passive 槽。
func _wu_passive_cleave_fraction() -> float:
	if key != "wu_song":
		return 0.0
	for i in ability_slots.size():
		var s: Dictionary = ability_slots[i]
		if String(s.get("id", "")) != "wu_drunkgod" or int(s.get("rank", 0)) <= 0:
			continue
		var eff: Dictionary = _slot_def(i).get("effect", {})
		var ranks: Array = eff.get("cleave_ranks", [])
		if ranks.is_empty():
			return 0.0
		return clampf(float(ranks[clampi(int(s["rank"]) - 1, 0, ranks.size() - 1)]), 0.0, 1.5)
	return 0.0


## 李逵「蛮力」飞斧判定。proc_roll 仅供确定性自检注入；正常攻击传 -1 使用随机数。
func _try_li_brawn_axes(proc_roll := -1.0):
	if not _gameplay_rng_fault().is_empty(): return null
	if battle == null or not battle.has_method("spawn_li_brawn_axes"):
		return null
	for i in ability_slots.size():
		var s: Dictionary = ability_slots[i]
		if String(s.get("id", "")) != "li_brawn" or int(s.get("rank", 0)) <= 0:
			continue
		var eff: Dictionary = _slot_def(i).get("effect", {})
		var chance := float(eff.get("axe_chance", 0.0))
		var roll: float = proc_roll
		if proc_roll < 0.0:
			var axes_roll: Dictionary = _gameplay_randf_checked()
			if not axes_roll.ok: return null
			roll = float(axes_roll.value)
		if chance > 0.0 and roll < chance:
			var axes = battle.spawn_li_brawn_axes(self, float(eff.get("axe_radius", 120.0)), String(eff.get("axe_art", "axe")))
			if encounter!=null and axes!=null:
				var verse=encounter.glyphs.verses.get(key)
				if verse and verse.u==self:verse.event("axes",{"axes":axes})
			# 只在至少有一把斧头飞向可见敌人时提示手部发力，不暴露雾中目标。
			if axes is Node and "hits" in axes:
				for hit in axes.get("hits"):
					var mark: SagaUnit = hit.get("target")
					if is_instance_valid(mark) and mark._trait_visible():
						_show_trait("li_brawn", "axes")
						break
			return axes
		return null
	return null


## 兵种相克环：枪克骑、骑克远、远克步、步克枪（克者攻击 +10%，被克者 −10%）。
const COUNTER_BEATS := {"spear": "cav", "cav": "archer", "archer": "inf", "inf": "spear"}


## 本单位的相克类别：骑兵/远程/枪兵(带克骑)/步兵；攻城器与非作战单位不参与(返回"")。
func _counter_class() -> String:
	if key == "siege_cata" or key == "siege_ram" or not (atk > 0.0) or is_worker:
		return ""
	if is_cavalry:
		return "cav"
	if is_ranged:
		return "archer"   # 弓手/法师（花荣挂弓时也算；拔刀近战则落到步/枪）
	if float(setup_def.get("bonus_cav", 1.0)) > 1.0:
		return "spear"    # 长枪手/林冲（带克骑加成）
	return "inf"


## 普攻对 t 的相克伤害系数：克制 1.1、被克 0.9、其余 1.0。
func _counter_mult(t: SagaUnit) -> float:
	var a := _counter_class()
	var d := t._counter_class()
	if a == "" or d == "":
		return 1.0
	if String(COUNTER_BEATS.get(a, "")) == d:
		return 1.1
	if String(COUNTER_BEATS.get(d, "")) == a:
		return 0.9
	return 1.0


## 该建筑是否冒炊烟（有灶火的据点：聚义厅/民居/兵营）——驱动烟柱动画+保持动画时钟。
func _has_smoke() -> bool:
	return key == "hall" or key == "house" or key == "barracks"


## 攻击音效名：先按特殊单位（投石/弩/双鞭/拳/禅杖），否则按武器类型——让不同兵器各有其声。
func _attack_sfx_name() -> String:
	match key:
		"siege_cata": return "atk_catapult"
		"zhu_qi": return "atk_spear"       # Authored spear appearance; existing hit timing stays unchanged.
		"guan_gong": return "atk_crossbow"   # 弩手
		"hu_yanzhuo": return "atk_mace"       # 双鞭
		"jiang_menshen": return "atk_fist"    # 赤手
		"lu_zhishen": return "atk_staff"      # 禅杖
	match _weapon_kind():
		WK.FIST: return "atk_fist"
		WK.SPEAR: return "atk_spear"
		WK.AXE: return "atk_axe"
		WK.IRON_STAFF: return "atk_staff"
		WK.BOW: return "atk_bow"
		_: return "atk_sword"


func _weapon_kind() -> int:
	# Chapter16 Gongsun carries pu-dao; keep the ordinary ranged profile separate.
	if key == "gongsun_sheng" and art_variant == "hn_gongsun_sheng": return WK.SWORD
	# Chapter16 merchant carries pu-dao; ordinary scholar ranged profile remains separate.
	if key == "wu_yong" and art_variant == "hn_wu_yong": return WK.SWORD
	# Chapter16 merchant uses an authored pu-dao cut; range28 alone must not select a spear thrust.
	if key == "chao_gai" and art_variant == "hn_chao_gai": return WK.SWORD
	if key == "ruan_xiaoqi" and art_variant == "hn_ruan_xiaoqi": return WK.SWORD # Chapter16 pu-dao cut, not chapter19 spear thrust.
	if art_variant in ["wu_song_mengzhou", "jiang_menshen_fists"]: return WK.FIST
	if _weapon >= 0:
		return _weapon
	# Authored weapon contracts take priority over attack-range inference.  The
	# key fallback keeps older saved/custom definitions compatible when they do
	# not yet carry weapon_profile.
	var weapon_profile := String(setup_def.get("weapon_profile", ""))
	if weapon_profile == "iron_staff" or key == "lu_zhishen":
		_weapon = WK.IRON_STAFF
	elif weapon_profile == "spear":
		_weapon = WK.SPEAR
	elif key == "wu_song":
		_weapon = WK.SWORD
	elif key == "lian_huan_ma":
		_weapon = WK.SPEAR
	elif is_ranged:
		_weapon = WK.BOW
	elif key == "li_kui":
		_weapon = WK.AXE
	elif atk_range >= 28.0:
		_weapon = WK.SPEAR
	else:
		_weapon = WK.SWORD
	return _weapon


func _keeping_cover() -> bool:
	return encounter != null and is_hero and faction == FACTION_LIANG and encounter.waiting_out_strike(self)


func _acquire(range_override := -1.0, closest_first := false, in_reach_only := false, home_leash := INF) -> void:
	if aggro_range <= 0.0:
		return
	if stance == STANCE_PASSIVE:
		return   # 避战姿态：完全不主动索敌（撤退/包抄时不被沿途敌人勾住）
	if _state == ST_IDLE and _keeping_cover():
		in_reach_only = true
	# 据守姿态：只索取已进入攻击范围的敌人 → 原地开打、绝不挪窝
	var range_cap := aggro_range
	if stance == STANCE_HOLD:
		var search := atk_range + radius + 12.0
		range_cap = search if is_building else maxf(search,aggro_range)
	if range_override >= 0.0:
		range_cap = minf(range_cap, range_override)   # A 移动时收紧索敌：只打路上近处的敌人，不被远处勾走
	var best: SagaUnit = null
	var best_s := -INF
	var real_battle: bool = battle != null and battle.get_script() == SagaBattle
	var check_fog_vis: bool = (battle.fog and faction == FACTION_LIANG) if real_battle else (battle != null and battle.has_method("target_visible_to"))
	var range_cap_sq := range_cap * range_cap
	var fixed_post:=is_building and _uses_defense_rules()
	var my_pos := position
	if _state == ST_IDLE and not is_building and stance == STANCE_DEFEND:
		home_leash = _guard_leash()
	var guard_area := _has_home and home_leash < INF and stance != STANCE_HOLD
	# 只在网格邻近格里找(按警戒/据守半径粗筛)——不再每帧全表扫描，是兵海索敌卡顿的主因之一。
	var candidates: Array = battle.enemy_candidates_near(my_pos, range_cap, faction) if (real_battle or battle.has_method("enemy_candidates_near")) else battle.units_near(my_pos, range_cap)
	for candidate in candidates:
		if not is_instance_valid(candidate) or candidate == self:
			continue
		var u: SagaUnit = candidate
		# 资源点（金矿/林木）不是攻击目标——否则敌人冲过来一直砍树；
		# 被绑缚待救者（captive）亦非攻击目标——否则刽子手会在救援前先把人砍死。
		# The grid returns a square. Reject distant entries before checking
		# live combat flags, keeping bucket order (including equal scores).
		var d2 := my_pos.distance_squared_to(u.position)
		if d2 > range_cap_sq or u.faction == faction or u.hp <= 0.0 or u.is_resource \
				or u.garrisoned or not u.story_outcome.is_empty() or u.is_captive or u._pending_build or u._invis_t > 0.0:
			continue
		# A fixed post cannot pursue a candidate beyond its attack radius.
		if fixed_post and d2>(atk_range+u.radius)*(atk_range+u.radius):continue
		# 据守时不能走上去补距离。和追击共用实际身宽、建筑边界及隔墙判定。
		if (stance == STANCE_HOLD or in_reach_only) and not is_building:
			if is_ranged:
				var reach := atk_range + radius + u.radius
				if d2 > reach * reach: continue
			elif not _melee_target_in_range(u):
				continue
		var limit := minf(range_cap, 75.0) if u.hidden_in_reeds else range_cap
		if u.hidden_in_reeds and d2 > limit * limit:
			continue
		if chase_blocked(u):
			continue
		# 只要求兵器触及目标，不要求目标中心也在驻点半径内。弓手能在边界射击，
		# 步卒则不会反复去追一个即使走到牵引边界也打不到的敌人。
		if guard_area:
			var from_home := _home.distance_squared_to(u.position)
			if from_home > home_leash * home_leash:
				var edge := home_leash + strike_reach(u)
				if from_home > edge * edge: continue
		# 门内外隔离时近身单位先处理可接触的目标。远程和技能仍遵循各自射程。
		if map!=null and map.roads and movement_profile=="land" and not is_ranged and not u.is_building:
			if not map.roads.same(map,map.world_to_cell(my_pos),map.world_to_cell(u.position)):continue
		# 战役目标物可被玩家明确集火或受真实范围伤害，但不得被闲置单位自动当成下一个敌人。
		# 黄泥冈纲担用此规则避免护卫倒下后，夺纲好汉自行砍坏必须带走的任务物件。
		if bool(u.get_meta("campaign_no_auto_target", false)):
			continue
		if check_fog_vis and (not real_battle or u.faction == FACTION_GUAN) and not battle.target_visible_to(self, u):
			continue
		if real_battle and faction == FACTION_GUAN and u.key == "stockade_gate" and battle.outposts \
				and has_meta("defense_lane") and u.has_meta("liangshan_gate_id") and not is_building \
				and movement_profile == "land" and stance != STANCE_HOLD:
			# 水寨关与山前关可能同时落在投石车的射程内。一路破门后该路
			# 继续攻堂，不因邻关尚存而绕路，也不隔着外侧封锁去够门。
			if GateThreat.lane_gate(self, range_cap, u) == u:
				best = u
				break
			continue
		var d := sqrt(d2)
		var score := (-d + (24.0 if u == _target else 0.0)) if closest_first else _target_score(u, d)
		if score > best_s:
			best = u
			best_s = score
	if best != _target:
		_chase_best_distance = INF # Reacquiring the same intruder after returning is a fresh pursuit.
	_target = best


## 待机自动索敌的软优先级。权重刻意小于一个近战身位，避免越过眼前敌人追远处英雄。
func _target_score(u: SagaUnit, d: float) -> float:
	var s := -d
	if u._target == self:
		s += 52.0   # 正在攻击自己的敌人优先还手
	if u.is_hero:
		s += 28.0
	elif String(u.key).begins_with("siege"):
		s += 34.0
	elif u.is_ranged:
		s += 14.0
	s += (1.0 - clampf(u.hp / maxf(u.max_hp, 1.0), 0.0, 1.0)) * 24.0
	if u == _target:
		s += 30.0
	if battle != null and not u.is_hero:
		# 集火人数走 battle 每帧统计的全局表(O(1))——此前逐候选扫邻格是 O(候选×邻居)，兵海下正是索敌卡顿的老路
		var already := int(battle._focus_counts.get(u.entity_id, 0))
		if u == _target:
			already -= 1   # 自己当前锁定的不算「别人集火」
		s -= float(clampi(already, 0, 6)) * 8.0
	return s


func current_move_speed(at := Vector2.INF) -> float:
	var p: Vector2 = position if at == Vector2.INF else at
	var terrain := map.speed_mult_at(p, faction, movement_profile) if map != null else 1.0
	return base_speed * buff_speed * temp_speed * _parallel_haste * _temp_move_boost * _drunk_move * aura_slow * MOVE_SCALE * terrain


## 当前普攻闪避率：被动与限时身法相加，统一从这里读取，避免临时效果污染英雄永久属性重算。
func current_evasion() -> float:
	return clampf(evasion + _temp_evasion, 0.0, 0.95)


## 队友把人挤出进门直线时，沿墙走向相邻的有效开口。
## 只检查当前侧的两个格子。必须能横移、穿过开口且从那里直达下一路点。
func _slide_to_opening(blocked: Vector2, wp: Vector2, step: float, check_units: bool) -> bool:
	var here := map.world_to_cell(position)
	var wall := map.world_to_cell(blocked)
	var axis := wall - here
	if axis == Vector2i.ZERO and _march_id > 0 and map.clearance and movement_profile == "land" \
			and is_player_marching() and _path_i < _path.size():
		# 身体边缘先碰到墙角时，中心还在原格。沿外墙走足可用步长，
		# 避免把很短的横向投影当成整步挪动，后排也能更早通过。
		var lane := map.clearance.passage_centerline(position)
		if lane.size == Vector2.ZERO:
			lane = map.clearance.passage_centerline(wp)
		if lane.size == Vector2.ZERO:
			lane = map.clearance.double_passage(wp)
		if lane.size != Vector2.ZERO:
			var along := Vector2.RIGHT if lane.size.x > 0.0 else Vector2.DOWN
			var center := lane.get_center()
			var half := along.dot(lane.size) * 0.5
			var goal := (_path[-1] - center).dot(along)
			var forward := (position - center).dot(along)
			if absf(goal) > half and forward * goal < 0.0 and absf(forward) >= half + radius - 0.01 \
					and absf(forward) <= half + radius + step:
				var lateral := position.move_toward(center + along * forward, step)
				if lateral != position and map.body_open(position, lateral, movement_profile, radius) \
						and (not check_units or battle.can_unit_step(self, lateral)):
					position = lateral
					_stepped = true
					return true
	if absi(axis.x) + absi(axis.y) != 1: return false
	var side := Vector2i(-axis.y, axis.x)
	if Vector2(side).dot(wp - position) < 0.0: side = -side
	for distance in [1, 2]:
		for offset in [side * distance, -side * distance]:
			var door: Vector2i = wall + offset
			if not map.is_open_cell(door, movement_profile): continue
			var entry := map.cell_to_world(door - axis)
			if not map.body_open(position, entry,movement_profile,radius) \
					or not map.body_open(map.cell_to_world(door), wp,movement_profile,radius):
				continue
			var next := position + Vector2(offset).normalized() * step
			if map.body_open(position, next,movement_profile,radius) and (not check_units or battle.can_unit_step(self, next)):
				position = next
				_stepped = true
				return true
	return false


## 只在即将提前收步时检查。另一队正在借道且目标在远处，等它让出阵位；
## 站定的友军、同队邻位及目标重合的命令仍允许就近停下。
func _slot_has_through_traffic(goal: Vector2) -> bool:
	if (_march_id <= 0 and not _solo_column()) or not map.clearance or movement_profile != "land" \
			or battle == null or not battle.has_method("units_near"):
		return false
	for u: SagaUnit in battle.units_near(goal, radius + GameMap.CELL):
		if not is_instance_valid(u) or u.faction != faction or u.hp <= 0.0 or not _another_column(u) \
				or u.garrisoned or u.movement_profile != movement_profile or not u.is_player_marching() or not u.walking_route():
			continue
		var gap := radius + u.radius + 2.0
		if u.position.distance_squared_to(goal) < gap * gap and u._path[-1].distance_squared_to(goal) > gap * gap:
			return true
	return false


## 脚下正好跨过索引边界时，身体前缘仍在门外，保持同一条让行规则。
func near_march_wall(wp: Vector2) -> bool:
	return map.clearance.close_to_wall(position) or map.clearance.close_to_wall(position.move_toward(wp, radius))


## 有同阵营另一支队伍迎面走来时，才在两格宽的门前分向通行。
## 只调整通过夹道的一小段，保留余下折线、目标、令号和速度。
func _keep_right(wp: Vector2) -> void:
	if (_march_id <= 0 and not _solo_column()) or not map.clearance or movement_profile != "land" or not is_player_marching() \
			or not battle or not battle.has_method("units_near"):
		return
	var point := position.move_toward(wp, GameMap.CELL * 2.0)
	var lane := map.clearance.double_passage(point)
	if lane.size == Vector2.ZERO: return
	var center := lane.get_center()
	var axis := Vector2.RIGHT if lane.size.x > 0.0 else Vector2.DOWN
	var half := lane.size.dot(axis) * 0.5
	var goal := (_path[-1] - center).dot(axis)
	var margin := GameMap.CELL * 0.5
	if absf(goal) < half + margin: return
	axis *= signf(goal)
	var progress := (position - center).dot(axis)
	if progress > -half - radius + 0.01 or progress < -half - 3.0 * GameMap.CELL: return
	var side := -axis.orthogonal()
	var right := center + side * margin
	var entrance := right - axis * (half + margin)
	var outlet := right + axis * (half + margin)
	if wp == outlet or (wp == entrance and _path_i + 1 < _path.size() and _path[_path_i + 1] == outlet): return
	var merge := _path_i
	while merge < _path.size() - 1 and (_path[merge] - center).dot(axis) < half + margin:
		merge += 1
	if not map.body_open(position, entrance, movement_profile, radius) \
			or not map.body_open(entrance, outlet, movement_profile, radius) \
			or not map.body_open(outlet, _path[merge], movement_profile, radius):
		return
	for other: SagaUnit in battle.units_near(center, half + 3.0 * GameMap.CELL):
		if not is_instance_valid(other) or other.faction != faction or other.hp <= 0.0 or not _another_column(other) \
				or other.garrisoned or other.movement_profile != movement_profile or not other.is_player_marching() or not other.walking_route():
			continue
		var delta := other.position - center
		var ahead := delta.dot(axis)
		if ahead < -half or ahead > half + 3.0 * GameMap.CELL or absf(delta.dot(side)) > 2.0 * GameMap.CELL \
				or (other._path[-1] - center).dot(axis) > -half - margin:
			continue
		var tail := _path.slice(merge)
		_path = _path.slice(0, _path_i)
		if position.distance_squared_to(entrance) > 0.01:
			_path.append(entrance)
		if tail[0] != outlet:
			_path.append(outlet)
		_path.append_array(tail)
		return


## 只在接近建筑夹道时检查门口。入门前给对向先行队伍留出出口，
## 不在相遇后靠反复挤压整个纵队倒退。已经入内的单位继续前进。
func _door_step(wp: Vector2, step: float, check_units: bool) -> float:
	# 靠近入口路点时，这个路点同时也是后排的排队依据。碰撞可能让队尾在
	# 地基索引的边缘内外浮动，不让等候者因查不到门而反复冲进前排。
	const APPROACH := GameMap.CELL * 3.0
	var near_point := position.distance_squared_to(wp) <= APPROACH * APPROACH
	if not near_march_wall(wp) and not near_point: return step
	# 相邻两道门可能相互垂直。脚下索引若命中了刚走过的出口，
	# 以当前路段前方的入口决定让行，避免碰撞挪过格线就反复放行。
	var lane := map.clearance.passage_centerline(wp if near_point else position.move_toward(wp, GameMap.CELL * 2.0))
	if lane.size == Vector2.ZERO:
		lane = map.clearance.passage_centerline(position)
	if lane.size == Vector2.ZERO or not battle or not battle.has_method("units_near"): return step
	var axis := Vector2.RIGHT if lane.size.x > 0.0 else Vector2.DOWN
	var center := lane.get_center()
	var half := lane.size.dot(axis) * 0.5
	var goal := (_path[-1] - center).dot(axis)
	if absf(goal) <= half: return step
	axis *= signf(goal)
	var forward := (position - center).dot(axis)
	if forward > -half - radius + 0.01 or forward < -half - GameMap.CELL * 2.0: return step
	var side := axis.orthogonal()
	var across := (position - center).dot(side)
	var local: Array = battle.units_near(center, half + GameMap.CELL * 2.0)
	for u: SagaUnit in local:
		if not is_instance_valid(u) or u.faction != faction or u.hp <= 0.0 or not _another_column(u) \
				or u.garrisoned or u.movement_profile != movement_profile or not u.is_player_marching() or not u.walking_route():
			continue
		var rel := u.position - center
		var progress := rel.dot(axis)
		if (u._path[-1] - center).dot(axis) > -half or absf(rel.dot(side)) > GameMap.CELL \
				or progress < -half - u.radius or progress > half + GameMap.CELL * 1.5:
			continue
		if _passes_first(self, u) and progress >= half + u.radius - 0.01: continue
		var room := radius + u.radius + 4.0 - absf(across)
		if room > 0.0:
			var next := position + side * (1.0 if across >= 0.0 else -1.0) * minf(step, room)
			# 同一列中已有队友让至这一侧时，不再反复踏进他的分离半径。
			var room_to_step := true
			for partner: SagaUnit in local:
				if partner == self or not is_instance_valid(partner) or partner._march_id != _march_id or partner.faction != faction \
						or partner.hp <= 0.0 or partner.garrisoned or partner.movement_profile != movement_profile: continue
				var gap := (radius + partner.radius) * 0.93
				if partner.position.distance_squared_to(next) < gap * gap and (partner.position - position).dot(next - position) > 0.0:
					room_to_step = false
					break
			if room_to_step and map.body_open(position, next, movement_profile, radius) and (not check_units or battle.can_unit_step(self, next)):
				position = next
				_stepped = true
		_stuck_t = 0.0
		_last_pos = position
		return 0.0
	# 同列后排只走到前排留出的空位。按距入口内侧的距离排序，
	# 并列按实体编号，不能互相等待。让行只限同一令的入口外侧。
	if _march_id <= 0:
		return step
	var guide := center - axis * maxf(0.0, half - GameMap.CELL * 0.5)
	var rank := position.distance_squared_to(guide)
	var heading := (wp - position).normalized()
	var allowed := step
	for partner: SagaUnit in local:
		if partner == self or not is_instance_valid(partner) or partner._march_id != _march_id \
				or partner._state != _state or partner.hp <= 0.0 or partner.garrisoned \
				or partner.faction != faction or partner.movement_profile != movement_profile:
			continue
		var gap := (radius + partner.radius + 2.0) * 0.84
		var rel := partner.position - position
		var d2 := rel.length_squared()
		if d2 >= (gap + step) * (gap + step) or not partner.walking_route():
			continue
		var other := partner.position.distance_squared_to(guide)
		var closing := rel.dot(heading)
		if closing <= gap * 0.4 or other > rank or (other == rank and partner.entity_id > entity_id) \
				or (partner._path[-1] - center).dot(axis) <= half:
			continue
		# d² − 2·s·closing + s² >= gap²。去掉末项保守估计本步上限。
		allowed = minf(allowed, (d2 - gap * gap) / (2.0 * closing))
		if allowed < 0.05:
			return 0.0
	return allowed


func _follow_path(delta: float) -> bool:
	if _root_t > 0.0:
		_stepped = false
		return false   # 缠绕：原地定身（不吃掉路点、不算到达），可照常攻击/施法
	var shore_escort := (is_noncombat and key == "gao_qiu") or (_group_cap > 0.0 and has_meta(SHORE_ESCORT_ORDER))
	if shore_escort and battle != null and battle.level != null \
			and battle.level.has_method("wait_for_shore_escort") and battle.level.wait_for_shore_escort(battle, self):
		_stepped = false
		# Waiting for a guard is intentional; keep the path and do not repath.
		_stuck_t = 0.0
		_last_pos = position
		return false
	if (_march_id > 0 or (manual_order_active and map.clearance and movement_profile == "land")) and _path_i < _path.size():
		_keep_right(_path[_path_i])
	var path_size := _path.size()
	if _path_i >= path_size:
		return true
	var cur_pos := position
	var wp := _path[_path_i]
	var dir := wp - cur_pos
	var dist := dir.length()
	var sp := current_move_speed(cur_pos)
	if _group_cap > 0.0 and (_state == ST_MOVE or _state == ST_AMOVE):
		sp = minf(sp, _group_cap)
	var step := sp * delta
	var has_step_check: bool = battle != null and (battle.get_script() == SagaBattle or battle.has_method("can_unit_step"))
	var is_last := _path_i >= path_size - 1
	# 只对玩家直接指挥的行军与点杀连续过弯。移除到下个路点的空步，
	# 每次仍须实体可通行，遇窄门或封角就踩原路点，用足这一步再转向。
	var guided := manual_order_active and not _patrolling and (_state == ST_MOVE or _state == ST_AMOVE \
			or (_state == ST_CHASE and _chase_intent == CHASE_EXPLICIT and not _chasing_path_blocker))
	if guided and not is_last and dist < GameMap.CELL * 3.0:
		var pass_radius := float(GameMap.CELL) if _march_id > 0 and map.clearance and movement_profile == "land" else 14.0
		if _on_flank(): pass_radius = step
		# 末段的格心已经在指定席位之后时，允许穿过先到友军间的空隙直接入位。
		var goal := _path[-1]
		if _march_id > 0 and _path_i == path_size - 2 and cur_pos.distance_squared_to(goal) < dir.length_squared() \
				and map.world_to_cell(wp) == map.world_to_cell(goal):
			pass_radius = dist
		while not is_last and dist <= maxf(step, pass_radius) and map.body_open(cur_pos, _path[_path_i + 1], movement_profile, radius):
			_path_i += 1
			wp = _path[_path_i]
			dir = wp - cur_pos
			dist = dir.length()
			is_last = _path_i >= path_size - 1
	if (_march_id > 0 or manual_order_active) and map.clearance and movement_profile == "land" and is_player_marching():
		step = _door_step(wp, step, has_step_check)
		if step <= 0.0:
			return false
	# 中间路点到达半径放宽：被挤开时不必精确踩点（精确踩点会和挤开逻辑互相拉锯）
	var tight := not is_last and not guided and map.clearance != null and movement_profile == "land" and map.clearance.close_to_wall(wp)
	var arrive := step if guided else (maxf(step, 4.0) if is_last else (step if tight else 14.0))
	# 出门后如能直达下一段，允许在一格内提前展开，避免为了踩旧路点挤回队友身上。
	if not guided and not is_last and _march_id > 0 and map.clearance and movement_profile == "land" and dist < GameMap.CELL \
			and dist > arrive and is_player_marching() and map.body_open(cur_pos, _path[_path_i + 1], movement_profile, radius):
		_path_i += 1
		return false
	# 同队已站定的伙伴可能挡住最后几步。贴近目标且持续受阻时就地收步，禁止隔墙到达。
	if is_last and (_march_id > 0 or manual_order_active) and _stuck_t >= 0.2 and dist <= radius * 1.5 \
			and (_state == ST_MOVE or _state == ST_AMOVE) and map.body_open(cur_pos, wp,movement_profile,radius) \
			and not _slot_has_through_traffic(wp):
		_path_i += 1
		return true
	if dist <= arrive:
		if is_last or tight or guided:
			# 终点被敌方身体占住时视作已到邻接位，不把最后几像素硬吸进对方体内。
			if map.body_open(cur_pos, wp,movement_profile,radius) and (not has_step_check or battle.can_unit_step(self, wp)):
				position = wp
				if guided and dist > 0.001:
					_stepped = true
		_path_i += 1
		return _path_i >= path_size
	var next := cur_pos + dir / dist * step
	_face_dir(dir)
	var next_map_open := map.body_open(cur_pos, next,movement_profile,radius)
	var next_body_open: bool = next_map_open and (not has_step_check or battle.can_unit_step(self, next))
	if next_body_open:
		position = next
		_stepped = true
	elif not next_map_open and (_state == ST_FOLLOW or is_player_marching()) \
			and _slide_to_opening(next, wp, step, has_step_check):
		return false
	else:
		# 静态封格与动态身体分开处理：都先贴边滑；只有建筑/地形真封路才重算 AStar。
		# 动态单位不在 AStar 里，反复重寻同一条静态路径只会制造 CPU 峰值，交给分离和卡死看门狗即可。
		if next_map_open and encounter != null and is_hero and faction == FACTION_LIANG and _state == ST_MOVE and manual_order_active:
			var around: Vector2 = encounter.passage_step(self, wp, step)
			if around.is_finite():
				position = around
				_stepped = true
				return false
		var nx := Vector2(next.x, cur_pos.y)
		var ny := Vector2(cur_pos.x, next.y)
		var nx_map_open := absf(dir.x) > 0.5 and map.body_open(cur_pos, nx,movement_profile,radius)
		var ny_map_open := absf(dir.y) > 0.5 and map.body_open(cur_pos, ny,movement_profile,radius)
		var nx_body_open: bool = nx_map_open and (not has_step_check or battle.can_unit_step(self, nx))
		var ny_body_open: bool = ny_map_open and (not has_step_check or battle.can_unit_step(self, ny))
		if nx_body_open:
			position = nx
			_stepped = true
		elif ny_body_open:
			position = ny
			_stepped = true
		# 靠近拐点时沿墙滑入路口即可。若下一段仍要穿过整格障碍，说明挤回了墙的另一侧。
		if not next_map_open and (position == cur_pos or (nx_body_open and absf(dir.y) > GameMap.CELL * 2.0) \
				or (ny_body_open and absf(dir.x) > GameMap.CELL * 2.0)):
			_block_rp -= delta
			if _block_rp <= 0.0:
				_block_rp = 0.45   # 重寻节流：封死路段最多每 0.45s 重算一次
				var goal := _path[path_size - 1]
				_path = map.find_path(position, goal, faction, movement_profile)
				if _march_id > 0 and is_player_marching(): _path = _keep_march_slot(_path, goal)
				_path_i = 0
	return false


const FACE_FLIP_MIN := 7.0   # 翻面磁滞带：要改朝向必须明确朝反方向超过此屏幕横向量，
                             # 否则目标在正上/正下方(sdx≈0)时微小抖动会让单位左右摇头
func _face_dir(d: Vector2, force := false) -> void:
	var redraw_needed := false
	var sdx := d.x - d.y  # 等距投影下屏幕横向 = 逻辑 x - 逻辑 y
	# 所有可移动人物都持续记录四象限；即使当前仍用旧素材，之后换成剧情variant也能保持朝向。
	if not is_building and base_speed > 0.0:
		if not force and (_lunge > 0.0 or _cast_t > 0.0):
			return
		var d2 := d.length_squared()
		if d2 < (0.000001 if force else 4.0):
			return
		var desired: String
		if d2 <= 0.000001:
			desired = animation_direction if animation_direction in ["se","ne","nw","sw"] else "se"
		else:
			var sdy := d.x + d.y
			desired = ("se" if sdx >= 0.0 else "sw") if sdy >= 0.0 else ("ne" if sdx >= 0.0 else "nw")
		if desired != _direction_candidate:
			_direction_candidate = desired
			_direction_votes = 0
		_direction_votes += 1
		if force or _direction_votes >= 4:
			if animation_direction != desired:
				animation_direction = desired
				redraw_needed = true
	var f := sdx < 0.0
	if f != face_left and (force or absf(sdx) >= FACE_FLIP_MIN):
		face_left = f
		redraw_needed = true
	if redraw_needed:
		_request_redraw()


## ---------- 技能接口（多槽 + 经典RTS式升级）----------

## 普通技能走 cd_t；多充能技能另走 charges/recharge_t，保留 cd_t 作为关卡/测试的硬锁。
## 第二次施放不会重置已经进行中的恢复。消去浮点余量，整秒冷却不多占一个逻辑步。
func _tick_ability_slots(delta: float) -> void:
	for i in ability_slots.size():
		var s: Dictionary = ability_slots[i]
		if float(s.get("cd_t", 0.0)) > 0.0:
			var left := float(s["cd_t"]) - delta
			s["cd_t"] = left if left > 0.000001 else 0.0
		var max_charges := slot_max_charges(i)
		if max_charges <= 0:
			continue
		var charges := clampi(int(s.get("charges", max_charges)), 0, max_charges)
		if charges >= max_charges:
			s["charges"] = max_charges
			s["recharge_t"] = 0.0
			continue
		var recovery := slot_charge_recovery(i)
		if recovery <= 0.0:
			# A zero recharge in a custom siege is immediate, including old saves.
			s["charges"] = max_charges
			s["recharge_t"] = 0.0
			continue
		var recharge_t := float(s.get("recharge_t", 0.0))
		if recharge_t <= 0.0:
			recharge_t = recovery
		recharge_t -= delta
		while recharge_t <= 0.000001 and charges < max_charges:
			charges += 1
			if charges < max_charges:
				recharge_t += recovery
			else:
				recharge_t = 0.0
		s["charges"] = charges
		s["recharge_t"] = recharge_t


## 建立技能槽：自由模式英雄用 abilities 全套(未学习)；其余用单 ability(默认满级可用)
func _init_ability_slots(def: Dictionary) -> void:
	ability_slots.clear()
	_hero_leveled = battle != null and battle.economy
	# 关卡指定的英雄初始技能等级：>0 且有 4 技能组 ⇒ 一出场满配该等级、无需加点。
	# 战役默认 2(换上对应英雄的 4 技能)、竞技场 3(满级随便放)、1v1/驻守战 0(走原经验加点)。
	var start_rank := 2
	if battle != null and battle.level != null and battle.level.has_method("hero_start_rank"):
		start_rank = int(battle.level.hero_start_rank())
	var fixed_kit: bool = start_rank > 0 and def.has("abilities")
	var ids: Array = []
	if fixed_kit:
		ids = def["abilities"]
		_hero_leveled = false              # 固定等级模式：不走经验加点(即便竞技场是经济模式)
	elif _hero_leveled and def.has("abilities"):
		ids = def["abilities"]             # 1v1/驻守战：经验升级学技能
	elif String(def.get("ability", "")) != "":
		ids = [def["ability"]]
	for id in ids:
		# 优先取本场战斗的(可能被场景/内容包覆盖的)技能表，使本场景新增/改过的技能也能正确建槽
		var ad: Dictionary = _match_ability(id)
		var r := 1
		if fixed_kit:
			r = start_rank
		elif _hero_leveled:
			r = 0
		var max_charges := maxi(0, int(ad.get("max_charges", 0)))
		ability_slots.append({"id": String(id), "rank": r,
			"cd_t": 0.0, "passive": bool(ad.get("passive", false)),
			"charges": max_charges, "recharge_t": 0.0, "cast_seq": 0})
	if _hero_leveled:
		hero_level = 1
		skill_points = 1
		hero_xp = 0.0
	if not ability_slots.is_empty():
		ability = String(ability_slots[0]["id"])
	_recompute_hero_stats()


func slot_count() -> int:
	return ability_slots.size()


## 英雄倍率(改变倍率开启 + 你方英雄)：n=clamp(Campaign.hero_mult,1,3)，1=不变。放大技能范围/CD/伤害/血量。
## 只在会同步放大敌方的模式生效（驻守/自定义据守/竞技场）——修「驻守战开过倍率后进 1v1，
## 玩家英雄仍单方面吃 1~3 倍加成而 AI 不吃」的跨模式泄漏。
func hero_boost_n() -> float:
	if is_instance_valid(battle) and battle.level and battle.level.id()=="wind_exercise":return 1.
	if not is_hero or faction != FACTION_LIANG or not Campaign.scale_on:
		return 1.0
	if not (Campaign.skirmish or Campaign.custom_defense):
		return 1.0
	if Campaign.custom_defense and Campaign.custom_config is Dictionary and bool(Campaign.custom_config.get("fixed_scale", false)):
		return 1.0
	return clampf(float(Campaign.hero_mult), 1.0, 3.0)


func _slot_def(i: int) -> Dictionary:
	if i < 0 or i >= ability_slots.size():
		return {}
	return _match_ability(ability_slots[i].get("id", ""))


# Ordinary, passive and mixed skills must use the same match-specific balance.
# Falling back to global Defs is only appropriate for a detached unit.
func _match_ability(aid:String)->Dictionary:
	if is_instance_valid(battle) and aid in battle._abilities:
		return battle._abilities[aid]
	return Defs.ABILITIES.get(aid, {})


func slot_max_charges(i: int) -> int:
	return maxi(0, int(_slot_def(i).get("max_charges", 0)))


func slot_charges(i: int) -> int:
	var maximum := slot_max_charges(i)
	if maximum <= 0 or i < 0 or i >= ability_slots.size():
		return 0
	return clampi(int(ability_slots[i].get("charges", maximum)), 0, maximum)


func slot_charge_recovery(i: int) -> float:
	var ad := _slot_def(i)
	return maxf(0.0, float(ad.get("charge_recovery", 0.0))) * _cooldown_factor(ad)


func _cooldown_factor(ad: Dictionary) -> float:
	# 歃血以生命换取固定的 0.7 秒间隔。
	return 1.0 if float(ad.get("hp_cost_ratio", 0.0)) > 0.0 else skill_cd_mult


func slot_recharge_left(i: int) -> float:
	if slot_max_charges(i) <= 0 or i < 0 or i >= ability_slots.size():
		return 0.0
	return maxf(0.0, float(ability_slots[i].get("recharge_t", 0.0)))


func slot_cast_sequence(i: int) -> int:
	if i < 0 or i >= ability_slots.size():
		return 0
	return maxi(0, int(ability_slots[i].get("cast_seq", 0)))


## 指定倍率下的技能冷却系数。绝大多数英雄每档缩短20%；公孙胜等纯控场英雄可在单位表降低成长。
func hero_cd_mult_for_n(n: float) -> float:
	var step := clampf(float(setup_def.get("hero_cd_step", 0.20)), 0.0, 0.40)
	return maxf(0.20, 1.0 - (clampf(n, 1.0, 3.0) - 1.0) * step)


func _slot_cd(i: int) -> float:
	if i < 0 or i >= ability_slots.size():
		return 0.0
	var ad: Dictionary = _slot_def(i)
	if int(ad.get("max_charges", 0)) > 0:
		return slot_charge_recovery(i)
	# 冷却可随技能等级缩短（cd_ranks: [1级,2级,3级]），否则用固定 cd
	var cr: Array = ad.get("cd_ranks", [])
	var base: float = float(cr[clampi(int(ability_slots[i]["rank"]), 1, cr.size()) - 1]) if cr.size() > 0 else float(ad.get("cd", 0.0))
	if ability_slots[i].id not in ["qin_ming_q", "guan_sheng_w"] and not ad.has("hp_cost_ratio"):
		base *= hero_cd_mult_for_n(hero_boost_n())
	return base * _cooldown_factor(ad)


func slot_ready(i: int, allow_windup := false) -> bool:
	if story_outcome != "" or is_captive: return false
	if i < 0 or i >= ability_slots.size():
		return false
	var s: Dictionary = ability_slots[i]
	if int(s["rank"]) <= 0 or float(s["cd_t"]) > 0.0 or hp <= 0.0 or _silence_t > 0.0 \
			or _stun_t > 0.0 or _channel_t > 0.0 or (not allow_windup and _cast_t > 0.0) or _charge_t > 0.0 or _charge_dash > 0.0:
		return false
	if slot_max_charges(i) > 0 and slot_charges(i) <= 0:
		return false
	if encounter!=null and hp<=max_hp*float(_slot_def(i).get("hp_cost_ratio",0.)):
		return false
	# 普通主动：非被动即可施放；混合型被动（带 active_kind，如宋江 R）也可主动施放
	return (not bool(s["passive"])) or slot_has_active(i)


## 该技能槽是否为「混合被动」：声明了 effect.active_kind ——既常驻被动又能主动施放。
func slot_has_active(i: int) -> bool:
	if i < 0 or i >= ability_slots.size():
		return false
	var eff: Dictionary = _slot_def(i).get("effect", {})
	return eff.has("active_kind")


func slot_cd_frac(i: int) -> float:
	var cd := _slot_cd(i)
	if cd <= 0.0 or i < 0 or i >= ability_slots.size():
		return 0.0
	if float(ability_slots[i].get("cd_t", 0.0)) > 0.0:
		return clampf(float(ability_slots[i]["cd_t"]) / cd, 0.0, 1.0)
	if slot_max_charges(i) > 0 and slot_charges(i) < slot_max_charges(i):
		return clampf(slot_recharge_left(i) / cd, 0.0, 1.0)
	return 0.0


## 该技能槽按当前等级的冷却总时长（cd_ranks 优先），供 UI 显示「CD 多少秒」。
func slot_cd(i: int) -> float:
	return 0.0 if training_ready(i) else _slot_cd(i)


func training_ready(i: int) -> bool:
	if i < 0 or i >= ability_slots.size():
		return false
	if not is_hero or faction != FACTION_LIANG or not is_instance_valid(battle) or not battle is SagaBattle:
		return false
	return battle.level != null and battle.level.id() == "wind_exercise" and bool(battle.level.zero_cooldown) \
			and (not bool(_slot_def(i).get("passive", false)) or slot_has_active(i) or i == _tide_slot)

func slot_start_cd(i: int) -> void:
	if i < 0 or i >= ability_slots.size():
		return
	var maximum := slot_max_charges(i)
	if maximum > 0:
		var charges := slot_charges(i)
		if charges <= 0:
			return
		ability_slots[i]["charges"] = maximum if slot_charge_recovery(i)<=0.0 else charges - 1
		if charges == maximum and float(ability_slots[i].get("recharge_t", 0.0)) <= 0.0:
			ability_slots[i]["recharge_t"] = slot_charge_recovery(i)
		ability_slots[i]["cast_seq"] = slot_cast_sequence(i) + 1
	else:
		ability_slots[i]["cd_t"] = _slot_cd(i)
	# 演武保留真实出手次序和蓄能记号，只返还这次消耗的冷却或次数。
	if training_ready(i):
		ability_slots[i]["cd_t"] = 0.0
		if maximum > 0:
			ability_slots[i]["charges"] = maximum
			ability_slots[i]["recharge_t"] = 0.0
	_buff_glow = 0.6
	_request_redraw()


## 升级门槛：当前 rank→下一级需达英雄等级。普通技能 [1,3,5]；
## R 大招（最后一个技能槽）要英雄 6 级起才能学/升：[6,8,10]——大招是后期收益。
func can_learn(i: int) -> bool:
	if not _hero_leveled or skill_points <= 0 or i < 0 or i >= ability_slots.size():
		return false
	var r := int(ability_slots[i]["rank"])
	if r >= 3:
		return false
	var is_ultimate := ability_slots.size() > 1 and i == ability_slots.size() - 1
	var gate: Array = [6, 8, 10] if is_ultimate else [1, 3, 5]
	return hero_level >= int(gate[r])


func learn(i: int) -> void:
	if not can_learn(i):
		return
	var was_unlearned := int(ability_slots[i]["rank"]) == 0
	skill_points -= 1
	ability_slots[i]["rank"] = int(ability_slots[i]["rank"]) + 1
	if was_unlearned and slot_max_charges(i) > 0:
		ability_slots[i]["charges"] = slot_max_charges(i)
		ability_slots[i]["recharge_t"] = 0.0
		ability_slots[i]["cast_seq"] = 0
	if bool(ability_slots[i]["passive"]):
		_recompute_hero_stats()
		_show_trait(String(ability_slots[i]["id"]), "learn")
	_request_redraw()


## 战死英雄在聚义厅重练后恢复原有等级/经验/技能点/已学技能（不再从 1 级重来）。
func restore_progress(level: int, xp: float, sp: int, ranks: Array) -> void:
	if not _hero_leveled:
		return
	hero_level = clampi(level, 1, HERO_MAX_LEVEL)
	hero_xp = xp
	skill_points = sp
	for i in range(mini(ranks.size(), ability_slots.size())):
		ability_slots[i]["rank"] = int(ranks[i])
	if not ability_slots.is_empty():
		ability = String(ability_slots[0]["id"])
	_recompute_hero_stats()
	hp = max_hp


func xp_to_next() -> float:
	return 100.0 + 60.0 * float(hero_level - 1)


func gain_xp(amount: float) -> void:
	if garrisoned:
		return   # 驻军中（藏在建筑里、不可见）不结算升级，避免隐身改属性 + 升级光效跑到建筑上
	if not _hero_leveled or hero_level >= HERO_MAX_LEVEL:
		return
	hero_xp += amount
	while hero_xp >= xp_to_next() and hero_level < HERO_MAX_LEVEL:
		hero_xp -= xp_to_next()
		hero_level += 1
		skill_points += 1
		var prev_max := max_hp
		var prev_hp := hp
		_recompute_hero_stats()
		# 升级不回满：当前血量只按「最大生命的增长量」上调（受伤的还是受伤，但享受到成长）
		hp = clampf(prev_hp + (max_hp - prev_max), 1.0, max_hp)
		_buff_glow = 1.0
		if battle != null and battle.has_method("spawn_levelup"):
			battle.spawn_levelup(position)
	_request_redraw()


## 重算英雄属性：基础 ×等级成长 + 已学被动加成
## 梁山的原生被动直接定义一对最终值。多技能模板只能取一对，不拼接两个技能的概率和倍率。
## 双方同名英雄采用相同档位。自编数值沿用关卡配置，未学技能的英雄仍是 25% × 1.8。
func _rebuild_critical()->void:
	crit_chance_bonus=0.
	crit_mult_bonus=0.
	_critical_slot=-1
	var native:=uses_hero_traits()
	var best:=-1.
	for i in ability_slots.size():
		var s:Dictionary=ability_slots[i]
		if not s.passive or s.rank<=0:continue
		var eff:Dictionary=_match_ability(s.id).get("effect",{})
		if native and Defs.native_critical(s.id,eff):
			var row:Dictionary=HeroTraits.CRITICAL[s.id]
			var j:=clampi(s.rank,1,3)-1
			var chance:float=row.chance[j]*.01
			var mult:float=row.power[j]
			var mean:=chance*(mult-1.)
			if mean>best:
				best=mean
				_critical_slot=i
				crit_chance_bonus=chance-.25
				crit_mult_bonus=mult-1.8
		elif _critical_slot<0:
			crit_chance_bonus+=float(eff.get("crit_chance",0.))*s.rank
			crit_mult_bonus+=float(eff.get("crit_mult",0.))*s.rank

func _level_life(value:float)->float:
	# 原生将领先按普通闯关的整点气血成长，再叠加时代、装备和变身。保留自编的精确基值。
	if uses_hero_traits() and Defs.UNITS.has(key) and _base_hp==float(Defs.UNITS[key].hp):return roundf(value)
	return value

func _hero_life(value:float,flat:Dictionary,pct:Dictionary)->float:
	var tech:float=float(battle.hero_tech_hp) if (battle!=null and battle.economy and faction==FACTION_LIANG) else 1.
	if battle!=null and battle.economy and faction!=FACTION_LIANG and battle.level!=null and battle.level.has_method("faction_hero_tech_hp"):
		tech=float(battle.level.faction_hero_tech_hp(faction))
	return (value*tech*(1.+(hero_boost_n()-1.)/3.)+float(flat.get("hp",0.)))*(1.+float(pct.get("hp",0.)))

func _hero_power(value:float,flat:Dictionary,pct:Dictionary)->float:
	return (value*(1.+(hero_boost_n()-1.)*.1)+float(flat.get("attack",0.)))*(1.+float(pct.get("attack",0.)))+_campaign_atk_add

func _recompute_hero_stats() -> void:
	if not is_hero:
		return
	var mult := 1.0 + 0.12 * float(hero_level - 1)
	var add_atk := 0.0
	var add_hp := 0.0
	var add_range := 0.0
	var add_cav := 0.0
	var passive_speed := 0.0
	var item_mods := inventory.stat_modifiers() if inventory != null else {"flat": {}, "pct": {}}
	var item_flat: Dictionary = item_mods.get("flat", {})
	var item_pct: Dictionary = item_mods.get("pct", {})
	cav_ls_chance = 0.0
	cav_ls_frac = 0.0
	lin_spear_rank = 0
	atkspeed_mult = 1.0
	skill_cd_mult = 1.0
	_tide_slot = -1
	_rebuild_critical()
	evasion = 0.0
	bash_chance = 0.0
	bash_dur = 0.0
	on_hit_slow = 0.0
	on_hit_slow_dur = 0.0
	on_hit_dmg = 0.0
	for i in ability_slots.size():
		var s: Dictionary = ability_slots[i]
		if bool(s["passive"]) and int(s["rank"]) > 0:
			var eff: Dictionary = _match_ability(s["id"]).get("effect", {})
			if s.id == "guan_sheng_w" and eff.has("tide_bonus"):
				_tide_slot = i
			var flat:=float(eff.get("atk_add",0.))
			if flat!=0. and uses_hero_traits():flat=Defs.passive_attack(s.id,eff)
			add_atk += flat * int(s["rank"])
			add_hp += float(eff.get("hp_add", 0.0)) * int(s["rank"])
			add_range += float(eff.get("range_add", 0.0)) * int(s["rank"])
			add_cav += float(eff.get("bonus_cav", 0.0)) * int(s["rank"])
			# 被动衍生：攻速 / 暴击 / 闪避 / 攻击携带眩晕·减速·纯伤
			# The source tables encode the same 6% bonus as either 0.06 or 1.06.
			var boost:=float(eff.get("speed_mult",0.0))
			passive_speed+=(boost-1.0 if boost>=1.0 else boost)*int(s["rank"])
			atkspeed_mult += float(eff.get("atkspeed_add", 0.0)) * int(s["rank"])
			evasion = minf(0.8, evasion + float(eff.get("evasion", 0.0)) * int(s["rank"]))
			if float(eff.get("bash_chance", 0.0)) > 0.0:
				bash_chance = float(eff.get("bash_chance", 0.0))
				bash_dur = Defs.passive_bash_duration(s.id,eff,s.rank) if uses_hero_traits() else float(eff.get("bash_dur", .6))
			if float(eff.get("on_hit_slow", 0.0)) > 0.0:
				on_hit_slow = float(eff.get("on_hit_slow", 0.0))
				on_hit_slow_dur = float(eff.get("on_hit_slow_dur", 1.0))
			on_hit_dmg += float(eff.get("on_hit_dmg", 0.0)) * int(s["rank"])
			# 技能等级化光环（§3d）：被动声明 aura_power_ranks/aura_radius_ranks → 按当前等级写回单位 aura 字段，
			# 令固定光环随该被动升级而增强（宋江 song_lead 的 speed_aura_ranks 是同款思路）。
			if eff.has("aura_power_ranks"):
				var apr: Array = eff["aura_power_ranks"]
				if apr.size() > 0:
					aura_power = float(apr[clampi(int(s["rank"]) - 1, 0, apr.size() - 1)])
			if eff.has("aura_radius_ranks"):
				var arr: Array = eff["aura_radius_ranks"]
				if arr.size() > 0:
					aura_radius = float(arr[clampi(int(s["rank"]) - 1, 0, arr.size() - 1)])
			# 林冲·猎骑：被动学了就启用「打骑兵概率吸血」。frac 可按被动等级取数组 cav_ls_frac_ranks。
			if float(eff.get("cav_ls_chance", 0.0)) > 0.0:
				cav_ls_chance = float(eff.get("cav_ls_chance", 0.0))
				var fr: Array = eff.get("cav_ls_frac_ranks", [])
				if fr.size() > 0:
					cav_ls_frac = float(fr[clampi(int(s["rank"]) - 1, 0, fr.size() - 1)])
				else:
					cav_ls_frac = float(eff.get("cav_ls_frac", 0.0))
			if bool(eff.get("lin_spear", false)):
				lin_spear_rank = int(s["rank"])
	var frac := (hp / max_hp) if max_hp > 0.0 else 1.0
	# 物品固定属性放在英雄倍率之后，确保“+100生命”在 1×/3× 都严格只加 100；百分比再乘最终基础值。
	max_hp = _hero_life(_level_life(_base_hp * mult + add_hp),item_flat,item_pct)
	hp = clampf(max_hp * frac, 1.0, max_hp)
	atk = _hero_power(_base_atk * mult + add_atk,item_flat,item_pct)
	atk_range = (float(setup_def.get("range", 24)) + add_range + float(item_flat.get("range", 0.0))) \
		* (1.0 + float(item_pct.get("range", 0.0)))
	bonus_vs_cav = float(setup_def.get("bonus_cav", 1.0)) + add_cav
	defense = (_base_defense + float(item_flat.get("defense", 0.0))) * (1.0 + float(item_pct.get("defense", 0.0)))
	base_speed = (_base_speed + float(item_flat.get("speed", 0.0))) * (1.0 + passive_speed) * (1.0 + float(item_pct.get("speed", 0.0)))
	atkspeed_mult *= 1.0 + float(item_pct.get("attack_speed", 0.0))
	evasion = minf(0.8, evasion + float(item_pct.get("evasion", 0.0)))
	if melee_mode:                 # 拔刀近战：射程缩为肉搏（即便升被动也维持近战）
		atk_range = 27.0           # 必须 <28：否则 _weapon_kind/身姿绘制会按「长枪」阈值画成枪而非刀
	# 变身(transform)：形态修正叠加在基础数值之上——变身期间任何 recompute（升级/学技能）都保持形态加成
	if _form_t > 0.0 and not _form.is_empty():
		var ffrac := (hp / max_hp) if max_hp > 0.0 else 1.0
		max_hp *= float(_form.get("hp_mult", 1.0))
		hp = clampf(max_hp * ffrac, 1.0, max_hp)
		atk *= float(_form.get("atk_mult", 1.0))
		base_speed *= float(_form.get("speed_mult", 1.0))
		if _form.has("range"):
			atk_range = float(_form["range"])
	if encounter!=null:encounter.stats(self)


## 已学被动提供的持续回血（如宋江·仁义）
func _passive_regen() -> float:
	if not is_hero:
		return 0.0
	var r := 0.0
	for s in ability_slots:
		if bool(s["passive"]) and int(s["rank"]) > 0:
			r += float(_match_ability(s["id"]).get("effect", {}).get("regen", 0.0)) * int(s["rank"])
	if inventory != null:
		var mods := inventory.stat_modifiers()
		r += float((mods.get("flat", {}) as Dictionary).get("regen", 0.0))
	return r


## 已学被动提供的吸血比例（+ 临时嗜血 + 近战持刀加成）
func lifesteal_frac() -> Dictionary:
	var fault: String = _gameplay_rng_fault()
	if not fault.is_empty(): return {"ok": false, "code": fault}
	var ls := temp_lifesteal
	for s in ability_slots:
		if bool(s["passive"]) and int(s["rank"]) > 0:
			ls += float(_match_ability(s["id"]).get("effect", {}).get("lifesteal", 0.0))
	if inventory != null:
		var mods := inventory.stat_modifiers()
		ls += float((mods.get("pct", {}) as Dictionary).get("lifesteal", 0.0))
	if melee_mode:
		# 花荣·拔刀换刀：近战每次吸血在等级区间内随机 —— 1级20~40% / 2级30~50% / 3级40~60%
		var wr := 1
		for s in ability_slots:
			if String(_match_ability(s["id"]).get("effect", {}).get("kind", "")) == "weapon_toggle":
				wr = clampi(int(s["rank"]), 1, 3)
				break
		var lifesteal_roll: Dictionary = _gameplay_randf_range_checked(0.10 + 0.10 * float(wr), 0.30 + 0.10 * float(wr))
		if not lifesteal_roll.ok: return lifesteal_roll
		ls += float(lifesteal_roll.value)
	return {"ok": true, "value": ls}


## 花荣·拔刀/挂弓：在远程弓与近战刀之间切换。近战射程缩短、武器改劈砍、并 +10% 吸血。
func toggle_melee() -> void:
	if not can_melee_switch:
		return
	_interrupt_strike(true)
	melee_mode = not melee_mode
	is_ranged = (not melee_mode) and bool(setup_def.get("ranged", false))
	_weapon = -1                 # 重算武器：近战→劈砍，远程→弓
	_recompute_hero_stats()      # 内部按 melee_mode 决定射程
	aggro_range = maxf(200.0, atk_range + 50.0)
	_buff_glow = 0.6
	_request_redraw()


# 兼容旧单技能接口（= 槽0）
func ability_ready() -> bool:
	return slot_ready(0)


func ability_cd_frac() -> float:
	return slot_cd_frac(0)


func start_ability_cd() -> void:
	slot_start_cd(0)


func heal(amount: float, healer: SagaUnit = null, source_id := "") -> float:
	if hp <= 0.0 or amount <= 0.0:
		return 0.0
	if encounter != null: amount = encounter.recovery(self, amount, source_id)
	var hp_before := hp
	hp = minf(max_hp, hp + amount)
	var effective := hp - hp_before
	if effective <= 0.0:
		return 0.0
	if _track_combat_stats and healer != null and battle != null:
		battle.record_hero_combat_healing(self, healer, effective, source_id)
	_buff_glow = 0.6
	_request_redraw()
	return effective


# A zero-duration custom effect cannot tick down, so it must never write
# a permanent modifier. Other chapters use apply_slow(1,0) as an explicit
# reset in their story scripts and keep their original semantics.
func _uses_defense_rules()->bool:
	return is_instance_valid(battle) and "outposts" in battle and battle.outposts!=null


## 林冲 W·回马枪：架枪期间减伤，并等待第一次配置范围内的有效受击（默认 120）触发反刺。
func start_lin_guard(rank: int, dur: float, reduction: float) -> void:
	if dur<=0. and _uses_defense_rules():return
	_lin_guard_rank = clampi(rank, 1, 3)
	_lin_guard_t = maxf(0.0, dur)
	_status_spans["lin_sweep"] = _lin_guard_t
	_lin_guard_used = false
	apply_damage_reduction(reduction, dur, -500000 - int(get_instance_id()))
	_buff_glow = 1.0
	_request_redraw()


## 林冲 E·枪势叠层。返回本次额外伤害、回血比例及演出所需层数；空表表示被动未学或目标不合法。
func _advance_lin_spear(t: SagaUnit) -> Dictionary:
	if lin_spear_rank <= 0 or t == null or not is_instance_valid(t) or t.is_building or t.is_resource or t.is_captive:
		return {}
	var eff: Dictionary = _match_ability("lin_predator").get("effect", {})
	var tid := int(t.get_instance_id())
	if _lin_spear_t <= 0.0 or _lin_spear_target_id != tid:
		_lin_spear_target_id = tid
		_lin_spear_stacks = 0
	var add := int(eff.get("cavalry_stacks", 2)) if t.is_cavalry else 1
	_lin_spear_stacks += add
	_lin_spear_t = float(eff.get("stack_dur", 4.0))
	_status_spans["lin_predator"] = _lin_spear_t
	var maximum := maxi(1, int(eff.get("max_stacks", 3)))
	var proc := _lin_spear_stacks >= maximum
	var out := {"proc": proc, "bonus": 0.0, "heal_frac": 0.0, "stacks": mini(_lin_spear_stacks, maximum)}
	if proc:
		var bonuses: Array = eff.get("bonus_ranks", [35.0, 55.0, 75.0])
		var heals: Array = eff.get("heal_frac_ranks", [0.35, 0.45, 0.55])
		var ri := clampi(lin_spear_rank - 1, 0, 2)
		out["bonus"] = float(bonuses[mini(ri, bonuses.size() - 1)]) if not bonuses.is_empty() else 0.0
		out["heal_frac"] = float(heals[mini(ri, heals.size() - 1)]) if not heals.is_empty() else 0.0
		out["stacks"] = 0
		_lin_spear_target_id = 0
		_lin_spear_stacks = 0
		_lin_spear_t = 0.0
	return out


# 只延长剩余时间的效果收到更短的同类技能时，保留原时长与环形进度。
func _longer_status(id: String, remaining: float, dur: float) -> float:
	if dur >= remaining:
		_status_spans[id] = dur
	return maxf(remaining, dur)


func apply_temp_atk(mult: float, dur: float, source_id: String = "") -> void:
	if dur<=0. and _uses_defense_rules():return
	temp_atk = mult
	_temp_atk_t = dur
	_status_spans["atk_mult"] = dur
	_temp_atk_source = source_id
	_buff_glow = 0.6
	_request_redraw()


## 临时「平攻加成」（+N 攻击，与乘区 temp_atk 叠加）：李逵暴走用。
func apply_temp_atk_add(add: float, dur: float, source_id: String = "") -> void:
	if dur<=0. and _uses_defense_rules():return
	temp_atk_add = add
	_temp_atk_add_t = dur
	_status_spans["atk_flat"] = dur
	_temp_atk_add_source = source_id
	_buff_glow = 0.6
	_request_redraw()


## 发动冲锋（李逵 W）：蓄力 windup 秒后，朝 dir 高速冲 dist 像素，撞翻沿途敌人。
func _begin_charge(dir: Vector2, dmg: float, windup: float, dist: float, width: float, slow: float, slow_dur: float,
		phys_immune := false, damage_ability_id := "", stun := 0.0) -> void:
	_interrupt_strike()
	if dir.length() < 0.01:
		dir = Vector2(-1.0 if face_left else 1.0, 0.0)
	_charge_dir = dir.normalized()
	_charge_dmg = dmg
	_charge_ability_id = damage_ability_id
	_charge_t = windup
	_charge_dash = maxf(0.0 if _uses_defense_rules() else 0.18, dist / CHARGE_SPEED)   # 冲刺时长：约 560px/s
	_status_spans["charge"] = _charge_t + _charge_dash
	_charge_width = width
	_charge_slow = slow
	_charge_slow_dur = slow_dur
	_charge_stun = stun
	_charge_phys_immune = phys_immune
	_charge_hit.clear()
	_target = null
	_state = ST_IDLE
	_queue.clear()
	_face_dir(_charge_dir, true)
	_request_redraw()


## 冲锋逐帧：蓄力期原地待命；冲刺期沿 dir 平移，扫到的敌人各撞一次。
func dashing()->bool:
	return _charge_dash>0. and _charge_t<=0.

func _do_charge_step(delta: float) -> void:
	if not _gameplay_rng_fault().is_empty(): return
	if _charge_t > 0.0:
		_charge_t = maxf(0.0, _charge_t - delta)
		_face_dir(_charge_dir)
		_request_redraw()
		return
	# 冲刺中：高速平移（受阻则停），撞伤沿途敌人
	var origin:=position
	var step := _charge_dir * CHARGE_SPEED * minf(_charge_dash,delta)
	var np := position + step
	if map != null and map.body_open(position,np,movement_profile,radius):
		position = np
		motion_step = position - origin
		_stepped = true
	else:
		# 闯关的反弹可续原冲刺余程，共用同一张命中表。
		var left:=_charge_dash
		_charge_dash = 0.0
		if encounter!=null and _charge_ability_id in ["ma_lin_r","mu_chun_w"]:
			var verse=encounter.glyphs.verses.get(key)
			if verse and verse.u==self:verse.event("wall",{"left":left,"step":step})
	if battle != null:
		# 驻守战沿用原有的逐目标结算。回马枪会在 take_damage 内击退冲锋者，
		# 该步后续目标取击退后的实时位置。其他模式仍按本步前进段判定。
		var live_endpoint := _uses_defense_rules()
		var dash_tip := position
		for u in battle.units.duplicate():
			if not is_instance_valid(u) or u.faction == faction or u.hp <= 0.0 \
					or u.is_resource or u.garrisoned or u.story_outcome != "" or _charge_hit.has(u):
				continue
			var end_of_step := position if live_endpoint else dash_tip
			var closest := Geometry2D.get_closest_point_to_segment(u.position, origin, end_of_step) if origin != end_of_step else end_of_step
			if closest.distance_to(u.position) <= _charge_width * 0.5 + u.radius:
				if _charge_ability_id == "mengzhou_menshen_rush" and map and not map._segment_open(closest,u.position,"land"):
					continue
				_charge_hit.append(u)
				if _charge_stun>0. and not u.is_building:u.apply_stun(_charge_stun)
				if _charge_slow > 0.0:
					u.apply_slow(_charge_slow, _charge_slow_dur, _charge_ability_id)
				u.take_damage(_charge_dmg, self, false, false, _charge_ability_id)
				if not _gameplay_rng_fault().is_empty(): return
				if battle.has_method("spawn_impact"):
					battle.spawn_impact(u.position, true, u)
	_charge_dash = maxf(0.0, _charge_dash - delta)
	_request_redraw()


func apply_lifesteal(frac: float, dur: float, source_id := "") -> void:
	if dur<=0. and _uses_defense_rules():return
	_lifesteal_source = source_id if frac > 0.0 and dur > 0.0 else ""
	temp_lifesteal = frac
	_temp_lifesteal_t = dur
	_status_spans["lifesteal"] = dur
	_buff_glow = 0.6


func _clear_parallel_haste() -> void:
	_parallel_haste = 1.0
	_parallel_haste_t = 0.0
	_parallel_haste_source = ""


func _finish_speed_slot() -> void:
	temp_speed = _parallel_haste
	_temp_speed_t = _parallel_haste_t
	_temp_speed_source = _parallel_haste_source
	_clear_parallel_haste()


func extend_haste(mult: float, dur: float) -> void:
	var slowed := temp_speed < 1.0
	var active := _parallel_haste if slowed else temp_speed
	var remaining := _parallel_haste_t if slowed else _temp_speed_t
	var span := float(_status_spans.get("haste", remaining))
	var source := _parallel_haste_source if slowed else _temp_speed_source
	apply_slow(maxf(mult, active), maxf(dur, remaining), source if active >= mult else "")
	if remaining > dur:
		_status_spans["haste"] = span


func clear_slow() -> void:
	if temp_speed < 1.0:
		_finish_speed_slot()


func apply_slow(mult: float, dur: float, source_id: String = "") -> void:
	if dur <= 0.0 and _uses_defense_rules():
		return
	if dur <= 0.0:
		# 黄泥冈卸车使用 (1, 0) 解负重。先被净化时也要保留现有加速。
		if mult > 1.0:
			_clear_parallel_haste()
			if temp_speed > 1.0:
				_finish_speed_slot()
		else:
			clear_slow()
		return
	if is_equal_approx(mult, 1.0):
		return
	_status_spans["haste" if mult > 1.0 else "slow"] = dur
	if mult > 1.0 and temp_speed < 1.0 and _temp_speed_t > 0.0:
		_parallel_haste = mult
		_parallel_haste_t = dur
		_parallel_haste_source = source_id
		return
	if mult < 1.0 and temp_speed > 1.0 and _temp_speed_t > 0.0:
		_parallel_haste = temp_speed
		_parallel_haste_t = _temp_speed_t
		_parallel_haste_source = _temp_speed_source
	temp_speed = mult
	_temp_speed_t = dur
	_temp_speed_source = source_id


## 花荣 Q：移速强化与敌方减速分槽保存，落地后即使中减速也按「强化×减速」正确叠算。
func apply_move_boost(mult: float, dur: float) -> void:
	if dur<=0. and _uses_defense_rules():return
	_temp_move_boost = maxf(_temp_move_boost, mult)
	_temp_move_boost_t = _longer_status("move_boost", _temp_move_boost_t, dur)
	_buff_glow = maxf(_buff_glow, 0.7)


## 花荣 Q：限时闪避只影响普攻，持续时间与永久被动分开。
func apply_temp_evasion(chance: float, dur: float) -> void:
	if dur<=0. and _uses_defense_rules():return
	_temp_evasion = maxf(_temp_evasion, chance)
	_temp_evasion_t = _longer_status("evasion", _temp_evasion_t, dur)
	_buff_glow = maxf(_buff_glow, 0.7)


## 点将、定身神箭的默认普攻在技能结算后接手。抬手中明确改令的优先级更高，
## Shift 则在该目标打完后续排。这里不能重新下达覆盖令，否则会清掉两种后续命令。
func attack_after_cast(t: SagaUnit, explicit := false) -> void:
	if not _queue.is_empty() and _queue[0].get("after_cast", false) and _start_next_queued_order():
		return
	# 抬手已结束的同帧 S/H 不撤销已经生效的技能，也不能被默认追击覆盖。
	if _manual_stop_t > 0.0 or (_hold_order_active and manual_order_active and _queue.is_empty()):
		_clear_hua_lock()
		return
	if explicit:
		_order_serial += 1
		_begin_order({"kind": "attack", "target": t, "explicit": true})
	else:
		_begin_attack(t)


## 花荣 E：建立五箭单体锁定，并立刻把普通攻击目标切到被钉住者。
func start_hua_lock(t: SagaUnit, shots := 5) -> void:
	if t == null or not is_instance_valid(t) or t.hp <= 0.0 or t.is_building or t.is_resource:
		return
	_hua_lock_target = t
	_hua_lock_shots = maxi(0, shots)
	if _hua_lock_shots > 0:
		attack_after_cast(t)


func hua_lock_active() -> bool:
	return _hua_lock_shots > 0 and _hua_lock_target != null and is_instance_valid(_hua_lock_target) \
			and _hua_lock_target.hp > 0.0 and not _hua_lock_target.garrisoned and _hua_lock_target.story_outcome == ""


func has_hua_locked_attack(t: SagaUnit) -> bool:
	return hua_lock_active() and t == _hua_lock_target


func _consume_hua_locked_attack(t: SagaUnit) -> void:
	if not has_hua_locked_attack(t):
		return
	_hua_lock_shots = maxi(0, _hua_lock_shots - 1)
	if _hua_lock_shots > 0:
		return
	var beyond_normal_range := position.distance_to(t.position) > atk_range + radius + t.radius
	_clear_hua_lock()
	# 最后一箭仍从 _deal_hit 的局部目标发出。射完续排 Shift，或停止追赶超距目标。
	if (beyond_normal_range or not _queue.is_empty()) and _target == t:
		_target = null
		_state = ST_IDLE


func _clear_hua_lock() -> void:
	_hua_lock_target = null
	_hua_lock_shots = 0


## 三碗不过岗（武松 W）：dur 秒内移动/攻速在 [lo,hi] 间随机波动，立即先掷一次。
func start_drunk(lo: float, hi: float, dur: float) -> void:
	if dur<=0. and _uses_defense_rules():return
	if not _gameplay_rng_fault().is_empty(): return
	_drunk_lo = lo
	_drunk_hi = hi
	_drunk_t = dur
	_status_spans["wu_wine"] = dur
	_drunk_reroll = 0.0   # 下帧立刻重掷
	var drunk_move_roll: Dictionary = _gameplay_randf_range_checked(lo, hi)
	if not drunk_move_roll.ok: return
	_drunk_move = float(drunk_move_roll.value)
	var drunk_atk_roll: Dictionary = _gameplay_randf_range_checked(lo, hi)
	if not drunk_atk_roll.ok: return
	_drunk_atk = float(drunk_atk_roll.value)
	_buff_glow = 1.0


## 醉神大闹快活林（武松 R）主动：物免期间每次有效平攻叠 bonus（最多 max_stacks）。
## 分裂是学会 R 后的常驻被动，由 _wu_passive_cleave_fraction 独立读取。
func start_drunk_god(bonus: float, dur: float, max_stacks := 5) -> void:
	if dur<=0. and _uses_defense_rules():return
	_phys_immune_t = dur
	_status_spans["wu_drunkgod"] = dur
	_absorbed_phys = 0.0
	_drunk_god_bonus_per_hit = bonus
	_drunk_god_stacks = 0
	_drunk_god_max_stacks = maxi(1, max_stacks)
	_buff_glow = 1.0


func is_phys_immune() -> bool:
	return _phys_immune_t > 0.0 or (_charge_phys_immune and (_charge_t > 0.0 or _charge_dash > 0.0))


## 普攻/物理弹道命中物免时的统一入口：武松累计转血；所有英雄都可把拦下值计入承伤。
func absorb_physical_damage(amount: float, from: SagaUnit = null) -> void:
	if amount <= 0.0:
		return
	if _phys_immune_t > 0.0:   # 只有武松 R 的计时物免在结束时转化50%回血；李逵冲锋不回血。
		_absorbed_phys += amount
		if encounter!=null:
			var art=encounter.glyphs.verses.get(key)
			if art and art.u==self:art.event("absorb",{"from":from,"amount":amount})
	_buff_glow = 1.0
	if _track_combat_stats and is_hero and faction == FACTION_LIANG:
		battle.record_hero_combat_mitigation(self, amount)


## 护甲削减（武松 E·双戒刀）：amount 点防御，dur 秒。
func apply_def_down(amount: float, dur: float) -> void:
	if dur<=0. and _uses_defense_rules():return
	_def_down = maxf(_def_down, amount)
	_def_down_t = _longer_status("armor_down", _def_down_t, dur)


## 致盲（武松 E·双戒刀附带）：dur 秒内本单位攻击必失（_deal_hit 落空）。
func apply_blind(dur: float) -> void:
	if dur<=0. and _uses_defense_rules():return
	_blind_t = _longer_status("blind", _blind_t, dur)
	_buff_glow = 0.6


## 概率障目：chance 为 0~1；同一时刻只取更高概率，雨区每跳短暂刷新持续时间。
func apply_attack_miss_chance(chance: float, dur: float) -> void:
	if dur<=0. and _uses_defense_rules():return
	_attack_miss_chance = maxf(_attack_miss_chance, clampf(chance, 0.0, 1.0))
	_attack_miss_t = _longer_status("miss", _attack_miss_t, dur)
	_buff_glow = 0.35


func is_blinded() -> bool:
	return _blind_t > 0.0


func is_stunned() -> bool:
	return _stun_t > 0.0


func begin_uninterruptible() -> void:
	uninterruptible = true
	_stun_t = 0.0
	_root_t = 0.0
	_disarm_t = 0.0
	_silence_t = 0.0
	_hex_t = 0.0
	_taunt_t = 0.0
	_taunt_src = null


## 眩晕（踩地板控制）：取较长者，松开当前目标，呆立挨打。
func apply_stun(dur: float) -> void:
	if uninterruptible: return
	if dur<=0. and _uses_defense_rules():return
	if dur > 0.0: _interrupt_strike()
	var entering := _stun_t <= 0.0
	_stun_t = _longer_status("stun", _stun_t, dur)
	if entering:
		_target = null
		cancel_cast_windup()
		_break_channel()   # 眩晕必断引导
		_request_redraw()
	else:
		_queue_animated_redraw()


## 护盾：给一层吸收盾（取较大者，dur 秒后清盾）。
func apply_shield(amount: float, dur: float, ability_id: String = "") -> void:
	if dur<=0. and _uses_defense_rules():return
	if amount > _shield:
		_shield_ability = ability_id
		_shield_peak = amount
	_shield = maxf(_shield, amount)
	_shield_t = _longer_status("shield", _shield_t, dur)
	if is_instance_valid(battle) and battle.has_signal("art_event") and battle.art_event.has_connections():
		battle.art_event.emit("guard_set", position, {"unit":self})
	_buff_glow = 1.0
	_request_redraw()


## 区域护阵减伤：同一来源刷新，多个来源只取当前最高比例；来源到期后会正确降档。
## source_id=0 保留给无来源的直接增益，同一批调用仍按最高值合并。
func apply_damage_reduction(amount: float, dur: float, source_id: int = 0) -> void:
	var reduced := clampf(amount, 0.0, 0.95)
	if reduced <= 0.0 or dur <= 0.0:
		return
	if source_id == 0 and _damage_reduction_sources.has(0):
		var prior: Dictionary = _damage_reduction_sources[0]
		reduced = maxf(reduced, float(prior["amount"]))
		dur = maxf(dur, float(prior["t"]))
	_damage_reduction_sources[source_id] = {"amount": reduced, "t": dur, "span": dur}
	_refresh_damage_reduction()
	_buff_glow = maxf(_buff_glow, 0.55)


## 带「拦下伤害也计承伤」口径的减伤（李逵 Q）；减伤数值仍走通用多来源取最高逻辑。
func apply_counted_damage_reduction(amount: float, dur: float, source_id: int = 0) -> void:
	apply_damage_reduction(amount, dur, source_id)
	_stats_mitigation_t = maxf(_stats_mitigation_t, dur)


func clear_damage_reduction() -> void:
	_damage_reduction_sources.clear()
	_damage_reduction = _passive_reduction
	_damage_reduction_t = 0.0
	_stats_mitigation_t = 0.0


func _refresh_damage_reduction() -> void:
	_damage_reduction = _passive_reduction
	_damage_reduction_t = 0.0
	for state_v in _damage_reduction_sources.values():
		var state: Dictionary = state_v
		_damage_reduction = maxf(_damage_reduction, float(state["amount"]))
		_damage_reduction_t = maxf(_damage_reduction_t, float(state["t"]))


## 沉默：dur 秒内不可主动施法（被动不受影响）。
func apply_silence(dur: float) -> void:
	if uninterruptible: return
	if dur<=0. and _uses_defense_rules():return
	var entering := _silence_t <= 0.0
	_silence_t = _longer_status("silence", _silence_t, dur)
	if entering:
		cancel_cast_windup()
		_break_channel()   # 沉默必断引导
		_request_redraw()
	else:
		_queue_animated_redraw()


## 缠绕(root)：dur 秒内不能移动，但可以攻击/施法——与眩晕互补的软控。
func apply_root(dur: float) -> void:
	if uninterruptible: return
	if dur<=0. and _uses_defense_rules():return
	var entering := _root_t <= 0.0
	_root_t = _longer_status("root", _root_t, dur)
	if entering:
		_request_redraw()
	else:
		_queue_animated_redraw()


## 缴械(disarm)：dur 秒内不能普攻，但可以移动/施法——克制物理核心的软控。
func apply_disarm(dur: float) -> void:
	if uninterruptible: return
	if dur<=0. and _uses_defense_rules():return
	if dur > 0.0: _interrupt_strike()
	var entering := _disarm_t <= 0.0
	_disarm_t = _longer_status("disarm", _disarm_t, dur)
	if entering:
		_request_redraw()
	else:
		_queue_animated_redraw()


## 引导施法开始：定身进入引导态（battle 侧登记 tick 结算）。dur 秒内不可移动/普攻/索敌。
func _begin_channel_state(dur: float) -> void:
	_interrupt_strike()
	_channel_t = dur
	_channel_dur = dur
	_target = null   # 放下当前目标，就地引导
	_request_redraw()


## 引导被打断（眩晕/沉默/被拖走）：立即中止——battle._channel_pass 下一帧发现 _channel_t<=0 即停止结算。
func _break_channel() -> void:
	if _channel_t > 0.0:
		_channel_t = 0.0
		_request_redraw()


## 主动隐身：dur 秒内不可被索敌/指向（己方半透可见）；破隐首击带 strike_bonus 纯伤。
func apply_invis(dur: float, strike_bonus: float) -> void:
	if dur<=0. and _uses_defense_rules():return
	_invis_t = _longer_status("invis", _invis_t, dur)
	_invis_strike_bonus = strike_bonus
	modulate.a = 0.35
	_request_redraw()


## 破隐（攻击/施法即现形）：清隐身，并把破隐加成挂到下一击（由 _deal_hit 兑现）。
func _break_invis() -> void:
	if _invis_t > 0.0:
		_invis_t = 0.0
		modulate.a = 1.0
		_request_redraw()


## 变身(transform)：dur 秒内换到临时形态——按 form 表改攻/攻速/移速/体型/染色（到期还原）。
## 无贴图版：靠染色(modulate)+体型(radius)+数值区分形态；atk/hp/射程修正在 _recompute_hero_stats 末尾叠加。
func apply_form(form: Dictionary, dur: float) -> void:
	if dur<=0. and _uses_defense_rules():return
	if _form_t <= 0.0:   # 仅首次进入变身时备份原值（重复施放不叠备份）
		_form_backup = {"atk_cd": atk_cd, "base_speed": base_speed, "radius": radius,
			"mod_r": modulate.r, "mod_g": modulate.g, "mod_b": modulate.b}
	_form = form
	_form_t = dur
	_status_spans["form"] = dur
	# 不经 recompute 的部分（攻速/移速/体型/染色）在此直接套用
	if form.has("atk_cd_mult"):
		atk_cd = float(_form_backup["atk_cd"]) * float(form["atk_cd_mult"])
	if form.has("speed_mult"):
		base_speed = float(_form_backup["base_speed"]) * float(form["speed_mult"])
	if form.has("radius"):
		radius = float(form["radius"])
	if form.has("tint"):
		var tc: Color = form["tint"]
		modulate = Color(tc.r, tc.g, tc.b, modulate.a)
	_recompute_hero_stats()   # 让 atk/血量/射程叠加 form 修正
	_buff_glow = 1.0
	_request_redraw()


## 变身到期：从备份还原体型/攻速/移速/染色，清形态并重算（recompute 此时不再叠 form 修正）。
func _end_form() -> void:
	if not _form_backup.is_empty():
		atk_cd = float(_form_backup.get("atk_cd", atk_cd))
		base_speed = float(_form_backup.get("base_speed", base_speed))
		radius = float(_form_backup.get("radius", radius))
		modulate = Color(float(_form_backup.get("mod_r", 1.0)), float(_form_backup.get("mod_g", 1.0)), float(_form_backup.get("mod_b", 1.0)), modulate.a)
	_form = {}
	_form_backup = {}
	_form_t = 0.0
	if is_hero:
		_recompute_hero_stats()
	_request_redraw()


## 变形术(hex)：dur 秒内沉默+缴械+大幅减速（组合软控·可反击），并显示"小猪替身"视觉。
func apply_hex(dur: float) -> void:
	if uninterruptible: return
	if dur<=0. and _uses_defense_rules():return
	_hex_t = _longer_status("hex", _hex_t, dur)
	apply_silence(dur)
	apply_disarm(dur)
	apply_slow(0.35, dur)   # 变形期间步履蹒跚
	_request_redraw()


## 驱散/净化：hostile=true 清自身增益（樊瑞驱敌方 buff）；false 清自身减益（安道全神医解控）。
## buff_atk/aura_slow 由 _aura_pass 每帧重算，清了会立即回填，故不在此处理。
func dispel(hostile: bool) -> void:
	if hostile:
		# 清增益：临时攻/攻速/吸血/护盾/加速/隐身
		temp_atk = 1.0; _temp_atk_t = 0.0
		_temp_atk_source = ""
		temp_atk_add = 0.0; _temp_atk_add_t = 0.0
		_temp_atk_add_source = ""
		_atkspeed_source = ""
		_lifesteal_source = ""
		temp_atkspeed = 1.0; _temp_atkspeed_t = 0.0
		clear_aura_atkspeed()
		temp_lifesteal = 0.0; _temp_lifesteal_t = 0.0
		_shield = 0.0; _shield_t = 0.0
		_shield_ability = ""
		_shield_peak = 0.0
		clear_damage_reduction()
		_clear_parallel_haste()
		if temp_speed > 1.0:
			_finish_speed_slot()
		if _invis_t > 0.0:
			_break_invis()
	else:
		# 净化减益：眩晕/缠绕/缴械/沉默/易伤/嘲讽/致盲/减速
		_stun_t = 0.0
		_root_t = 0.0
		_disarm_t = 0.0
		_silence_t = 0.0
		_dmg_amp = 0.0; _dmg_amp_t = 0.0
		_taunt_t = 0.0; _taunt_src = null
		_blind_t = 0.0
		_attack_miss_chance = 0.0; _attack_miss_t = 0.0
		_attack_speed_slow = 1.0; _attack_speed_slow_t = 0.0
		clear_slow()
	_request_redraw()


## 宋江 R 的定向解控：只清说明中承诺的四项，不顺带移除缴械、易伤、嘲讽、致盲等其他减益。
func cleanse_command_control() -> void:
	_stun_t = 0.0
	_root_t = 0.0
	_silence_t = 0.0
	clear_slow()
	_request_redraw()


## 嘲讽(taunt)：dur 秒内被迫攻击 src（无视原目标/玩家指令/AI 大脑）。优先级低于眩晕。
func apply_taunt(src: SagaUnit, dur: float) -> void:
	if uninterruptible: return
	if dur<=0. and _uses_defense_rules():return
	_taunt_t = _longer_status("taunt", _taunt_t, dur)
	_taunt_src = src
	if src != null and is_instance_valid(src):
		order_attack(src)   # 立刻转火
		_chase_intent = CHASE_FORCED
	_request_redraw()


## 易伤：dur 秒内受到的伤害放大 (1+amp) 倍（取较强者）。樊瑞 W·摄魂咒。
func apply_dmg_amp(amp: float, dur: float) -> void:
	if dur<=0. and _uses_defense_rules():return
	_dmg_amp = maxf(_dmg_amp, amp)
	_dmg_amp_t = _longer_status("vulnerable", _dmg_amp_t, dur)
	_request_redraw()


## 攻速狂暴：临时攻速倍率（>1 出手更快），取较大者。
func apply_atkspeed(mult: float, dur: float, source_id := "") -> void:
	if dur<=0. and _uses_defense_rules():return
	if mult >= temp_atkspeed:
		_atkspeed_source = source_id if mult > 1.0 and dur > 0.0 else ""
	temp_atkspeed = maxf(temp_atkspeed, mult)
	_temp_atkspeed_t = _longer_status("attack_speed", _temp_atkspeed_t, dur)
	_buff_glow = 0.6


## 攻速减益独立于增益池：黑雨中即使身上有义旗/狂攻，也会在最终出手速度上正确相乘。
func apply_attack_speed_slow(mult: float, dur: float) -> void:
	if dur<=0. and _uses_defense_rules():return
	_attack_speed_slow = minf(_attack_speed_slow, clampf(mult, 0.1, 1.0))
	_attack_speed_slow_t = _longer_status("attack_slow", _attack_speed_slow_t, dur)
	_buff_glow = maxf(_buff_glow, 0.35)


## 区域攻速光环：同一来源刷新，多来源取最高倍率；高阶旗到期后自动降到仍生效的低阶旗。
## 与普通限时攻速分池，离开义旗后可恢复原有技能攻速，而不会把旗倍率拖长到普通 buff 的时长。
func apply_aura_atkspeed(mult: float, dur: float, source_id: int) -> void:
	var boosted := maxf(1.0, mult)
	if boosted <= 1.0 or dur <= 0.0:
		return
	_aura_atkspeed_sources[source_id] = {"mult": boosted, "t": dur, "span": dur}
	_refresh_aura_atkspeed()
	_buff_glow = maxf(_buff_glow, 0.45)


func clear_aura_atkspeed() -> void:
	_aura_atkspeed_sources.clear()
	_aura_atkspeed = 1.0


func _refresh_aura_atkspeed() -> void:
	_aura_atkspeed = 1.0
	for state_v in _aura_atkspeed_sources.values():
		var state: Dictionary = state_v
		_aura_atkspeed = maxf(_aura_atkspeed, float(state["mult"]))


func _spawn_dust() -> void:
	if is_cavalry:
		return  # 骑兵用马蹄尘另算；步兵扬尘
	if battle != null and battle._mob_count > 260:
		return  # 兵海不为每名步兵维护独立尘粒数组；技能/地面主特效照常保留。
	if map != null and map.t_world(position) == GameMap.T.WATER:
		return
	var back := 5.0 if face_left else -5.0   # 朝行进反方向向后蹬出
	_dust.append({"x": back + randf_range(-3.0, 3.0), "y": randf_range(1.0, 4.0), "t": DUST_DUR})
	if _dust.size() > 4:
		_dust.pop_front()


## 施法抬手·蓄能辉光（屏幕对齐空间绘制）：头顶光球渐亮、外环向心收束、几点能量丝上升。
## Skill damage has already settled. Reuse only serialized swing presentation;
## never queue an ordinary hit or add a new persistent gameplay field.
func show_ruan_spear_followthrough() -> void:
	if key != "ruan_xiaoqi" or not art_variant.is_empty(): return
	if _lunge > 0.0 and not _pending_done: return
	_pending_target = null
	_pending_done = true
	_swing_kind = WK.SPEAR
	_swing_speed = 2.8
	_lunge = 0.45
	_lunge_dir = {"se": Vector2.RIGHT, "sw": Vector2.DOWN, "ne": Vector2.UP, "nw": Vector2.LEFT}.get(animation_direction, Vector2.RIGHT)
	_request_redraw()

## Presentation only: damage has settled, no queued ordinary hit.
func show_liu_pudao_followthrough() -> void:
	if key not in ["liu_tang", "ruan_xiaowu"] or not art_variant.is_empty(): return
	if _lunge > 0.0 and not _pending_done: return
	_pending_target = null
	_pending_done = true
	_swing_kind = WK.SWORD
	_swing_speed = 2.1
	_lunge = 0.48
	_lunge_dir = {"se": Vector2.RIGHT, "sw": Vector2.DOWN, "ne": Vector2.UP, "nw": Vector2.LEFT}.get(animation_direction, Vector2.RIGHT)
	_request_redraw()

func begin_cast_windup(dur: float, col: Color, preserve_queue := false) -> void:
	_manual_stop_t = 0.0
	_interrupt_strike()
	# 新施法替换当前命令；同一走近动作转抬手则保留期间追加的后续队列。
	clear_mission_order_intent()
	if not preserve_queue:
		_queue.clear()
	_patrolling = false
	_follow_target = null
	_follow_offset = Vector2.ZERO
	_target = null
	_resume_amove = false
	_chase_intent = CHASE_AUTO
	_group_cap = 0.0
	_march_id = 0
	_path = PackedVector2Array()
	_path_i = 0
	_state = ST_IDLE
	manual_order_active = not _queue.is_empty()
	_cast_serial += 1
	_cast_t = dur
	_cast_dur = maxf(dur, 0.001)
	_cast_color = col
	_request_redraw()


func cancel_cast_windup() -> void:
	if _cast_t <= 0.0:
		return
	_cast_serial += 1
	_cast_t = 0.0
	if battle != null and battle.has_method("cancel_pending_cast"):
		battle.cancel_pending_cast(self)
	_request_redraw()


## 逻辑方向 → 直立(屏幕)空间方向，用于攻击突刺/劈砍朝向
func _screen_dir(d: Vector2) -> Vector2:
	return Vector2(d.x - d.y, (d.x + d.y) * 0.5).normalized()

func visual_art_variant()->String:
	if art_variant!="":return art_variant
	if key=="gongsun_sheng" and _active_campaign_level_id()=="level5":return "later"
	if is_noncombat and is_instance_valid(battle) and _active_campaign_level_id()=="level3" and battle.level.prisoners.has(self):return "zhu_wounded_"+key
	if key=="shi_en" and is_noncombat and _active_campaign_level_id()=="level7":return "recovery"
	return ""

func _anim_key()->String:
	return key
func _campaign_tribute_push_active() -> bool:
	if art_variant.is_empty() or not has_meta("carrying_tribute"): return false
	return ((key == "liu_tang" and art_variant == "hn_liu_tang") \
		or (key == "chao_gai" and art_variant == "hn_chao_gai") \
		or (key == "wu_yong" and art_variant == "hn_wu_yong") \
		or (key == "gongsun_sheng" and art_variant == "hn_gongsun_sheng") \
		or (key == "ruan_xiaoer" and art_variant == "hn_ruan_xiaoer") \
		or (key == "ruan_xiaowu" and art_variant == "hn_ruan_xiaowu") \
		or (key == "ruan_xiaoqi" and art_variant == "hn_ruan_xiaoqi")) and _active_campaign_level_id() == "level1" \
		and not _dying and story_outcome.is_empty()
func _is_tower() -> bool:
	return is_building and not is_resource and atk > 0.0 and String(setup_def.get("build_cat", "")) == "tower"


## 逻辑方向 → 3x3 朝向格（中心(1,1)=待机）。0=E 顺时针 8 向。
func _dir8_cell(dlog: Vector2) -> Vector2i:
	var sd := GameMap.ISO.basis_xform(dlog)   # 投影到屏幕方向
	if sd.length() < 0.001:
		return Vector2i(1, 1)
	var sector := int(round(atan2(sd.y, sd.x) / (PI / 4.0)))
	sector = ((sector % 8) + 8) % 8   # 0=E 1=SE 2=S 3=SW 4=W 5=NW 6=N 7=NE
	var cells := [Vector2i(2, 1), Vector2i(2, 2), Vector2i(1, 2), Vector2i(0, 2),
		Vector2i(0, 1), Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)]
	return cells[sector]
func story_assistance_active() -> bool:
	if art_variant!="lin_chong_escort" or String(get_meta("story_pose",""))!="assisted": return false
	if not is_instance_valid(story_assist_partner) or hp<=0.0 or story_outcome!="" or is_captive or garrisoned: return false
	if story_assist_partner.hp<=0.0 or story_assist_partner.story_outcome!="" or story_assist_partner.is_captive or story_assist_partner.garrisoned: return false
	if _lunge>0.0 or _cast_t>0.0 or story_assist_partner._lunge>0.0 or story_assist_partner._cast_t>0.0: return false
	if position.distance_to(story_assist_partner.position)>70.0 or map==null: return false
	if not map._segment_open(position,story_assist_partner.position,movement_profile): return false
	# Exact availability, never an idle fallback that would hide the helper accidentally.
	return Art.has_method("campaign_variant_has_animation") and bool(Art.call("campaign_variant_has_animation",art_variant,"assisted",animation_direction))

func story_assistance_hidden() -> bool:
	return is_instance_valid(story_assist_owner) and story_assist_owner.story_assist_partner==self and story_assist_owner.story_assistance_active()

func is_bound_person() -> bool:
	# Static mission objects also use captive to reject combat orders.
	# Only actual people receive ropes and the human-size rendering branch.
	return is_captive and (is_hero or key.ends_with("_bound"))

func _active_campaign_level_id() -> String:
	if battle != null and battle.level != null and battle.level.has_method("id"):
		return String(battle.level.id())
	return ""
func ui_portrait_texture()->Texture2D:
	if key=="liu_tang_fireboat" and (get_meta("story_commander","")=="liu_tang" or get_meta("carried_story_person","")=="liu_tang"):
		return Art.ui_portrait_texture("liu_tang")
	return Art.ui_portrait_texture(key,visual_art_variant())
func resolve_story(outcome: String) -> bool:
	if story_outcome != "" or _dying or (hp <= 0.0 and defeat_outcome == ""):
		return false
	if outcome not in ["unconscious", "subdued", "captured", "retreated", "embarked"]:
		return false
	story_outcome = outcome
	hp = maxf(1.0, hp)
	order_stop()
	_pending_target = null
	_pending_done = true
	_lunge = 0.0
	_cast_t = 0.0
	_stepped = false
	_move_blend = 0.0
	passive = true
	stance = STANCE_PASSIVE
	selected = false
	if outcome in ["embarked", "retreated"]:
		visible = false
	_request_redraw()
	story_resolved.emit(self, outcome)
	return true


func story_label() -> String:
	if movement_profile == "water" and story_outcome == "subdued":
		match String(get_meta("ship_state", "")):
			"flooding": return Localize.text("正在进水")
			"disabled": return Localize.text("已沉陷")
			_: return Localize.text("已停航")
	match story_outcome:
		"unconscious": return Localize.text("昏迷")
		"subdued": return Localize.text("已制服")
		"captured": return Localize.text("已被擒")
		"retreated": return Localize.text("已撤离")
		"embarked": return Localize.text("已登船")
		_: return ""

func play_story_pose(pose: String, variant: String, duration := 2.0) -> void:
	if _story_pose_t <= 0.0: _pose_previous_variant = art_variant
	art_variant = variant
	set_meta("story_pose", pose)
	_story_pose_t = duration
	_request_redraw()
