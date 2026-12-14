class_name Unit
extends Node2D
# 0 is an unregistered constructor shell; real Battle entities are positive.
var entity_id: int = 0
const CampaignEnvironmentArt := preload("res://scripts/campaign_environment_art.gd")
## 单位：梁山好汉 / 官军。有图集贴图就用贴图，否则绘制占位图形。

const CampaignArt := preload("res://scripts/campaign_art.gd")
const TributeCartWheel := preload("res://scripts/tribute_cart_wheel_visual.gd")
const CampaignFlagOverlay := preload("res://scripts/campaign_flag_overlay.gd")
const WorldShadow := preload("res://scripts/world_shadow.gd")
const COL_NAME_LIANG := Color("ffd866")
const COL_NAME_GUAN := Color("ff8866")
const COL_GARRISON_TXT := Color("9fe8b0")
const COL_GROUP_BORDER := Color("ffd866")
const COL_GROUP_TXT := Color("ffe9a8")
const LIVE_TAVERN_FALLBACK := preload("res://assets/campaign/objects/roadside_tavern_default.png")
# Canvas draw commands retain texture RIDs, not a strong Resource reference.
# Keep the scoped texture alive between redraws instead of showing a white quad.
var _campaign_environment_render_texture: Texture2D

enum { FACTION_LIANG = 0, FACTION_GUAN = 1 }
enum { ST_IDLE, ST_MOVE, ST_AMOVE, ST_CHASE, ST_GATHER, ST_RETURN, ST_BUILD, ST_REPAIR, ST_GARRISON }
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
var story_assist_partner: Unit
var story_assist_owner: Unit

var key := ""
var display_name := ""
var faction := FACTION_LIANG
var max_hp := 100.0
var hp := 100.0
var atk := 10.0
var atk_cd := 1.0
var atk_range := 24.0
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

var battle = null           # Battle（不加类型注解避免循环引用）
var map: GameMap = null
var _track_combat_stats := false   # 生成时缓存模式开关，受击热路径不做动态属性查询

# 经济（遭遇战）：工人采集 / 资源点
var is_worker := false       # 喽啰：可采集/建造
var is_resource := false     # 资源点（金矿/林木）
var res_kind := ""           # "gold" / "wood"
var res_left := 0.0          # 资源点剩余储量
var _gold_miner: Unit = null # 金矿专用：当前在矿口开采的农民（金矿一次只许一人进，木头不限）
var _gold_waiters: Array = [] # 金矿等待队列：保证多名工人轮流进矿，不让后到者永久饿死
var _queue: Array = []       # 行动队列（Shift 排队）
var _gather_node: Unit = null
var _drop: Unit = null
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
var _build_site: Unit = null

# 驻军（经典RTS式 garrison）：单位可进入箭楼/聚义厅躲避并增援（远程兵增加塔的箭量）
var garrisoned := false        # 已驻入某建筑（隐身、不可被选/被打、停止一切活动）
var garrison_holder: Unit = null  # 驻入的建筑
var _garrison_dest: Unit = null   # 正前往驻入的目标建筑
var passengers: Array = []     # 仅建筑：当前驻军单位列表
var garrison_cap := 0          # 仅建筑：驻军容量
# 生产（建筑训练队列）+ 集结点
var _train_queue: Array = []
var production_blocked := false
var _production_retry := 0.0
var _train_t := 0.0
var rally := Vector2.ZERO
var has_rally := false
var rally_node: Unit = null   # 集结点设在资源上时记住该资源点（含种类），新工人自动去采该类资源
var rally_kind := ""          # "gold" / "wood"：集结资源点采空后据此就近补位
var _repair_g := 0.0
var _repair_w := 0.0
var _research_key := ""
var _research_t := 0.0

var selected := false
var is_active := false       # 编队里「活动单位」（命令面板/Tab 指向的那个）
var inspected := false       # 「查看中」的敌方单位（只读高亮：红圈，不可下令）
var fog_visible := true      # 战争迷雾情报可见性；Battle 再与镜头范围合并成 CanvasItem.visible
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
var ai_tick_phase := 0  # Assigned by Battle from successful mobile-unit spawn order.
var _ai_dest := Vector2.INF  # 托管移动去抖：上次下发的移动落点（同向不重发，免得每次决策都重算路径、朝向抖）
var _base_atk := 0.0
var _base_hp := 0.0
var _base_speed := 0.0
var _base_defense := 0.0
# 技能临时增益
var temp_atk := 1.0
var _temp_atk_t := 0.0
var temp_atk_add := 0.0     # 临时「平攻加成」（李逵暴走 +30 攻击；与 temp_atk 乘区分开，可叠加）
var _temp_atk_add_t := 0.0
var temp_speed := 1.0
var _temp_speed_t := 0.0
var _temp_move_boost := 1.0   # 独立于减速的限时移速增益（花荣 Q），两者相乘才不会互相覆盖
var _temp_move_boost_t := 0.0
var _stun_t := 0.0          # 眩晕（踩地板控制）剩余时长：>0 时本帧不移动/不攻击/不索敌
var temp_lifesteal := 0.0
var _temp_lifesteal_t := 0.0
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
var _shield := 0.0          # 护盾吸收池：take_damage 先扣盾再扣血
var _shield_t := 0.0        # 护盾剩余时长（到点清盾）
var _silence_t := 0.0       # 沉默：>0 时不可主动施法（被动不受影响）
var _root_t := 0.0          # 缠绕：>0 时不能移动，但可以攻击/施法（root）
var _disarm_t := 0.0        # 缴械：>0 时不能普攻，但可以移动/施法（disarm）
var _taunt_t := 0.0         # 嘲讽：>0 时被迫攻击 _taunt_src（无视原目标/玩家指令/AI），优先级低于眩晕
var _taunt_src: Unit = null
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
var _attack_speed_slow := 1.0   # 敌方攻速压制（<1）；与自身攻速增益相乘，黑雨等控制不会被增益池吃掉
var _attack_speed_slow_t := 0.0
var _aura_atkspeed := 1.0   # 义旗等区域攻速光环；与普通限时攻速取较高者，不相乘
var _aura_atkspeed_sources: Dictionary = {}   # source_id → {mult,t}，重叠旗独立到期并正确降档
# 被动衍生（_recompute_hero_stats 每次先重置再按已学被动累加）
var atkspeed_mult := 1.0    # 被动攻速倍率
var crit_chance_bonus := 0.0
var crit_mult_bonus := 0.0  # 暴击倍率加成（叠加在基础 ×1.8 之上）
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
var _damage_reduction := 0.0
var _damage_reduction_t := 0.0
var _damage_reduction_sources: Dictionary = {}   # source_id → {amount,t}，高阶旗离开后可正确降到仍生效的低阶旗
var _stats_mitigation_t := 0.0   # >0 时减伤挡下的数值也计入本英雄「承伤」（李逵 Q）
# 冲锋（李逵 W·矢量单击）：蓄力→猛冲，沿途撞伤。窗口期独立于普通状态机。
var _charge_t := 0.0        # 蓄力倒计时（>0 原地不动）
var _charge_dash := 0.0     # 冲刺剩余时长（>0 高速平移）
var _charge_dir := Vector2.ZERO
var _charge_dmg := 0.0
var _charge_ability_id := ""
var _charge_slow := 0.0
var _charge_slow_dur := 0.0
var _charge_width := 50.0
var _charge_hit: Array = [] # 本次冲刺已撞过的单位（每人只撞一次）
var _charge_phys_immune := false   # 李逵 W：蓄力+冲刺窗口物理免疫；不复用武松物免转血
# 花荣 E·五连珠：接下来五次平攻锁定该目标并无视攻击距离；玩家下新命令仍可主动打断。
var _hua_lock_target: Unit = null
var _hua_lock_shots := 0
const HERO_MAX_LEVEL := 12   # 满级 12 → 共 12 技能点（4 技能 ×3 级，可全点满）

var _state := ST_IDLE
var _path := PackedVector2Array()
var _path_i := 0
var _amove_dest := Vector2.ZERO
var _resume_amove := false
var _target: Unit = null
var _chase_intent := CHASE_AUTO
var _group_cap := 0.0       # 成队行军时的速度上限（取队伍最慢成员），>0 时生效，让一队人不散开
var _home := Vector2.ZERO   # 玩家单位的驻守点：追击后自动归位
var _has_home := false
var _cd := 0.0
var _repath := 0.0
var _acq_t := 0.0           # 待机索敌限流计时（每 ~0.12s 重扫一次最近敌人，省得兵海每帧全员索敌）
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
var _chase_t := 0.0        # 当前目标「出范围追击」的累计时长（进入攻击范围即清零）
var _chase_last_id := 0    # 上一次 _do_chase 处理的目标 id（用于换目标时清零 _chase_t）
var _chase_best_distance := INF # Reset the give-up clock while actually closing on the target.
var _giveup_id := 0        # 刚放弃的目标 instance_id
var _giveup_t := 0.0       # 放弃冷却剩余：>0 时本单位拒绝再锁定 _giveup_id
const CHASE_GIVEUP := 2.2       # 出范围连续追击上限(秒)：超时仍够不着 → 放弃改打就近
const CHASE_GIVEUP_FAST := 1.1  # 目标比自己快(根本追不上) → 更早放弃
const GIVEUP_COOLDOWN := 2.5    # 放弃后多久内不再重锁同一目标

# 程序化动画：行走起伏/摇摆 + 攻击突刺 + 待机呼吸 + 死亡倒地 + 脚步扬尘
var _stepped := false      # 本物理帧是否实际位移
var _move_blend := 0.0     # 行走动画权重（平滑启停）
var _tribute_wheel_angle := 0.0 # Transient visual phase; reset on restore, never a gameplay/save value.
var _anim_t := 0.0         # 步频相位
var _lunge := 0.0          # 攻击挥击进度（1→0），驱动出招动作
var _lunge_dir := Vector2.RIGHT
var _swing_kind := WK.SWORD
var _swing_speed := 3.6    # 挥击速度（衰减率），随武器不同
var _hit_at := 0.5         # 挥击进度降到此值时结算伤害（命中瞬间）
var _pending_target: Unit = null
var _pending_done := true  # 本次挥击是否已结算
var _flinch := Vector2.ZERO # 受击退缩位移（逐帧衰减）
var _shi_en_hurt_t := 0.0 # 施恩/张团练/阮小七/刘唐两帧受击；保留字段名及序列化接口。
const SHI_EN_HURT_DUR := 0.18
var _gather_anim_t := 0.0   # 采集挥击节拍：每隔一拍做一次「砍/凿」动作（纯表演不结算）
var _harvest_pulse := 0.0   # 资源点被采时的摇晃强度（被工人凿一下→置 1，逐帧衰减）
var _cast_t := 0.0          # 施法抬手·蓄势倒计时（>0 时播放抬手姿+蓄能辉光）
var _cast_dur := 0.001      # 本次抬手总时长（归一化抬手进度用）
var _cast_color := Color(0.82, 0.86, 1.0)  # 蓄能辉光色（取自技能色）
var _cast_serial := 0       # 每次起手/打断递增；Battle 用它淘汰同帧迭代中的过期待结算项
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
	# by Battle.world. Buildings/resources keep their authored texture outlines
	# through the local draw route below.
	if not is_building and not is_resource:
		WorldShadow.ensure_batch(battle)
	_track_combat_stats = p_battle != null and bool(p_battle.get("track_hero_combat_stats"))
	_base_atk = atk
	_base_hp = max_hp
	_base_speed = base_speed
	_base_defense = defense
	if is_hero:
		inventory = HeroInventory.new(self)
		_init_ability_slots(def)


func has_target() -> bool:
	return _target != null


## 该目标当前是否被本单位「放弃冷却」拉黑（刚追不上放手，短时间内别再锁它）。
func chase_blocked(v: Unit) -> bool:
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
func order_move(pos: Vector2, queued := false, group_cap := 0.0) -> void:
	_enqueue({"kind": "move", "pos": pos, "group_cap": group_cap}, queued)


## Queue the final leg of a scripted route whose existing mission order targets this point.
func queue_mission_move(pos: Vector2) -> void:
	_enqueue({"kind": "move", "pos": pos, "group_cap": 0.0, "continues_mission_order": true}, true)


func order_attack(t: Unit, queued := false, explicit := false) -> void:
	if t == null:
		return
	_enqueue({"kind": "attack", "target": t, "explicit": explicit}, queued)


func order_amove(pos: Vector2, queued := false, group_cap := 0.0) -> void:
	_enqueue({"kind": "amove", "pos": pos, "group_cap": group_cap}, queued)


func order_gather(node: Unit, queued := false) -> void:
	if node == null:
		return
	_enqueue({"kind": "gather", "target": node}, queued)


## 停止/原地待命：清空指令、放弃目标、就地驻守（用于 S 键）
func order_stop() -> void:
	if is_building:
		return
	clear_mission_order_intent()
	_order_serial += 1
	_cancel_hold_order()
	cancel_cast_windup()
	_queue.clear()
	_patrolling = false
	_target = null
	_clear_hua_lock()
	_resume_amove = false
	_chase_intent = CHASE_AUTO
	_group_cap = 0.0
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
func order_patrol(pos: Vector2) -> void:
	if is_captive or story_outcome != "":
		return
	if is_building or is_worker:
		return
	clear_mission_order_intent()
	_order_serial += 1
	_cancel_hold_order()
	cancel_cast_windup()
	_queue.clear()
	_move_retry = 0
	_move_retry_pos = position
	passive = false
	_patrol_a = position
	_patrol_b = pos
	_clear_hua_lock()
	_home = position
	_has_home = true
	_patrolling = true
	_begin_amove(pos)


func set_stance(s: int) -> void:
	if is_building or is_worker:
		return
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


static func shares_shore_escort_lane(a: Unit, b: Unit) -> bool:
	# A scripted march can pass friendly dock formations without displacing them.
	# Enemy blocking and map navigation still use the normal movement rules.
	return a.faction == b.faction and (a._marching_shore_prisoner() or b._marching_shore_prisoner())


func _marching_shore_prisoner() -> bool:
	if not is_noncombat or key != "gao_qiu" or _state != ST_MOVE:
		return false
	var link: Variant = get_meta(SHORE_ESCORT_ORDER, [])
	return link is Array and link.size() == 3 and link[0] == entity_id and link[1] == _order_serial


static func separation_yield_position(mover: Unit, mover_pos: Vector2, holder: Unit, holder_pos: Vector2,
		radial_pos: Vector2, overlap: float, nav_map: GameMap) -> Vector2:
	# A radial weight alone makes a head-on friend push the holder at 2.5% speed
	# indefinitely. Add a small navigable tangent for friends, never enemy phasing.
	if mover.faction != holder.faction or not holder.is_holding_ground(): return radial_pos
	if mover._state != ST_MOVE and mover._state != ST_AMOVE and mover._state != ST_CHASE: return radial_pos
	if mover._path_i >= mover._path.size(): return radial_pos
	var heading := (mover._path[mover._path_i] - mover_pos).normalized()
	var away := (mover_pos - holder_pos).normalized()
	if heading.dot(away) > -0.2: return radial_pos
	var tangent := away.orthogonal()
	var turn := heading.dot(tangent)
	if turn < -0.001 or (absf(turn) <= 0.001 and mover.entity_id % 2 == 0): tangent = -tangent
	var step := minf(3.0, overlap * 0.65)
	for side in [1.0, -1.0]:
		var candidate: Vector2 = radial_pos + tangent * step * side
		if nav_map._segment_open(mover_pos, candidate, mover.movement_profile): return candidate
	return radial_pos


func order_build(site: Unit, queued := false) -> void:
	if site == null:
		return
	_enqueue({"kind": "build", "target": site}, queued)


func order_repair(bld: Unit, queued := false) -> void:
	if bld == null:
		return
	_enqueue({"kind": "repair", "target": bld}, queued)


func order_garrison(bld: Unit, queued := false) -> void:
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


func _enqueue(o: Dictionary, queued: bool) -> void:
	if is_building or is_captive or story_outcome != "":
		return
	if queued:
		# 追加不取消当前抬手/走近施法/任务意图，也不改变覆盖命令序号。
		_queue.append(o)
		if _state == ST_IDLE and _target == null and not _action_queue_busy():
			_done_order()
		return
	clear_mission_order_intent()
	_cancel_hold_order()
	# 普通指令会打断尚未结算的施法抬手；不允许移动后技能仍从原地“幽灵施放”。
	cancel_cast_windup()
	_order_serial += 1
	passive = false
	_patrolling = false   # 任何新明确指令都终止巡逻
	_clear_hua_lock()   # 新的立即指令覆盖 E 的三箭锁定；Shift 排队不打断当前三箭
	_queue.clear()
	_begin_order(o)


## Battle拥有待结算/走近技能与物品，Unit拥有抬手/引导计时；两边都空才能执行下一令。
func _action_queue_busy() -> bool:
	if _cast_t > 0.0 or _channel_t > 0.0:
		return true
	if battle == null or not is_instance_valid(battle):
		return false
	if battle.get_script() == Battle:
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
		# Unit 先收完路径，CampaignMission 再在下一帧检查。仅移动右键的专用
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
		var n: Unit = null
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


func _begin_order(o: Dictionary) -> void:
	var continuing_token := 0
	if mission_order_active and o.get("continues_mission_order", false) and o.get("pos") == mission_order_target:
		continuing_token = mission_order_token
	clear_mission_order_intent()   # 追加时保留当前意图，轮到新命令真正开始时再解除。
	_cancel_hold_order()
	_patrolling = false
	passive = false
	var kind := String(o.get("kind", ""))
	# 一条新移动命令获得独立的有限重试额度；内部重寻直接调用 _begin_move/_begin_amove，
	# 不会在不可达点每帧把额度重置，避免残兵反复跑 A* 拖垮整局。
	if kind == "move" or kind == "amove":
		_move_retry = 0
		_move_retry_pos = position
	match kind:
		"move":
			_begin_move(o["pos"])
			if continuing_token > 0:
				stamp_mission_order_intent(o["pos"], continuing_token)
		"amove": _begin_amove(o["pos"])
		"attack": _begin_attack(o["target"], bool(o.get("explicit", false)))
		"gather": _begin_gather(o["target"])
		"build": _begin_build(o["target"])
		"repair": _begin_repair(o["target"])
		"garrison": _begin_garrison(o["target"])
	if kind == "move" or kind == "amove":
		_group_cap = float(o.get("group_cap", 0.0))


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
	_home = pos
	_has_home = true
	_path = map.find_path(position, pos, faction, movement_profile)
	_path_i = 0
	_state = ST_MOVE


func _begin_attack(t: Unit, explicit := false) -> void:
	if is_building or t == null:
		return
	_target = t
	_chasing_path_blocker = false
	_resume_amove = false
	_chase_intent = CHASE_EXPLICIT if explicit else CHASE_AUTO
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
	_path = map.find_path(position, pos, faction, movement_profile)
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
	var blocker: Unit = battle.resolve_path_blocker(self, _amove_dest, true)
	if blocker == null or not is_instance_valid(blocker) or blocker.hp <= 0.0:
		return false
	engage_path_blocker(blocker)
	return true


func engage_path_blocker(blocker: Unit) -> void:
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


func _begin_gather(node: Unit) -> void:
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
		_path = map.find_path(position, node.position, faction, movement_profile)
		_path_i = 0
		_state = ST_GATHER


func _begin_return(pending_gather: Unit = null) -> void:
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


func _begin_build(site: Unit) -> void:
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


func _begin_repair(bld: Unit) -> void:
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


func _begin_garrison(bld: Unit) -> void:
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
	if position.distance_to(bld.position) <= reach:
		_enter_garrison(bld)
	else:
		_repath -= delta
		if _repath <= 0.0 or _path_i >= _path.size():
			_repath = 0.5
			_path = map.find_path(position, bld.position, faction, movement_profile)
			_path_i = 0
		_follow_path(delta)


## 驻入：藏身、停活动、计入建筑 passengers
func _enter_garrison(bld: Unit) -> void:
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
	garrisoned = false
	garrison_holder = null
	visible = true
	if bld != null and is_instance_valid(bld):
		bld.passengers.erase(self)
		var exit_origin: Vector2i = map.world_to_cell(bld.position)
		var exit_roll: Dictionary = _gameplay_randi_range_checked(-2, 2)
		if not exit_roll.ok: return
		var cell := map.nearest_open(exit_origin + Vector2i(int(exit_roll.value), int(bld.get_meta("fhalf", 1)) + 1), movement_profile)
		position = map.cell_to_world(cell)
		if battle != null:
			battle.on_garrison_changed(bld)
	_state = ST_IDLE


var _killer: Unit = null   # 最后一击的攻击者（战后按英雄统计歼敌）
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


func _fortification_hit_mult(from: Unit, ignore_reduction: bool, damage_ability_id: String, siege_weapon_hit: bool) -> float:
	# Explicit source-free internal removals (Delete, section cleanup) must still
	# remove a building. Named DOT/skills cannot borrow this cleanup exception.
	if from == null and ignore_reduction and damage_ability_id.is_empty():
		return 1.0
	# Only ordinary attacks from real siege engines bypass fortification. A
	# generic ability attributed to an engine remains an ordinary skill hit.
	if damage_ability_id.is_empty() and (siege_weapon_hit or (is_instance_valid(from) and from.key in ["siege_ram", "siege_cata"])):
		return 1.0
	return fortification_regular_damage_mult()


func take_damage(d: float, from: Unit = null, crit := false, ignore_reduction := false,
		damage_ability_id := "", siege_weapon_hit := false) -> void:
	if not _gameplay_rng_fault().is_empty(): return
	if hp <= 0.0 or story_outcome != "":
		return
	if is_instance_valid(from) and from.story_outcome != "":
		return
	if _pending_build:
		return   # 工地虚影：尚未真正起建（工人未到），不可被攻击——「走过去再开始建造」后才挨打
	if garrisoned:
		return   # 驻军中：藏在建筑里受庇护，免疫伤害（飞行中的箭/范围技能也打不到；建筑被毁才弹出）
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
		if _shield <= 0.0:
			_shield_t = 0.0
	# 战斗统计只计减伤后真正打到护盾/生命的数值，且不计溢出死亡血量的 overkill。
	var hp_damage := minf(hp_before, maxf(0.0, d))
	var effective_damage := shield_absorbed + hp_damage
	hp -= d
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
	# 回马枪只响应 120 范围内第一次真正造成伤害的敌方攻击。减伤已在本次伤害前生效；
	# 反刺在本次受击后立即结算，致命一击不会让已经倒下的林冲继续反击。
	if hp > 0.0 and effective_damage > 0.0 and _lin_guard_t > 0.0 and not _lin_guard_used \
			and from != null and is_instance_valid(from) and from.hp > 0.0 and from.faction != faction \
			and position.distance_to(from.position) <= 120.0 + radius + from.radius:
		_lin_guard_used = true
		if battle != null and battle.has_method("trigger_lin_guard"):
			battle.trigger_lin_guard(self, from, _lin_guard_rank)
			if not _gameplay_rng_fault().is_empty(): return
	_flash = 0.30 if crit else 0.18
	_combat_cool = 6.0
	if from != null and is_instance_valid(from) and from.faction != faction:
		_hit_recent_t = 3.0   # 被敌方命中：3 秒内算「最近挨打」（托管磁滞用）

	# 飘字伤害（建筑也显示，资源点不显示）；暴击放大变色 + 轻屏震
	if battle != null and not is_resource:
		battle.spawn_damage(position, d, crit, faction == FACTION_LIANG)
		if crit:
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
			and (_state == ST_IDLE or _state == ST_AMOVE) and not waiting_manual_mission_arrival():
		if _state == ST_AMOVE:
			_resume_amove = true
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
			Sfx.play("death", -6.0, 0.12, 110)
			_dying = true
			_death_t = 0.0
			selected = false
			var ddir := Vector2.RIGHT
			if from != null and is_instance_valid(from):
				ddir = position - from.position
			_death_lean = 1.0 if (ddir.x - ddir.y) >= 0.0 else -1.0
			_request_redraw()


## Pure forwarding helpers; Battle owns the stream and its latched fault.
## No new Unit state and no global RNG fallback. Detached non-random fixtures
## may tick, but an actual draw without an owner fails the current action.
func _gameplay_rng_fault() -> String:
	if battle == null or not is_instance_valid(battle): return ""
	if battle.get_script() == Battle: return battle._gameplay_rng_issue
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
	# Catch-up physics ticks each flush deferred CanvasItem draws. Combine those
	# requests before the next process pass so the canvas sees the final state.
	# Non-physics input/UI requests keep the usual immediate queueing behavior.
	if not is_inside_tree() or not Engine.is_in_physics_frame():
		queue_redraw()
		return
	# Multiple effects on this actor can invalidate the same frame. An
	# already scheduled draw still runs after all the catch-up ticks.
	var frame := Engine.get_process_frames()
	if frame == _queued_redraw_frame or not is_visible_in_tree():
		return
	_queued_redraw_frame = frame
	get_tree().process_frame.connect(queue_redraw, CONNECT_ONE_SHOT)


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
	var real_battle: bool = battle != null and is_instance_valid(battle) and battle.get_script() == Battle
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
		if atk > 0.0 and not is_resource and not is_constructing:
			_tower_tick(delta)   # 防御塔（箭楼）固定索敌射击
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
			hp = minf(max_hp, hp + regen * delta)
			# 只把英雄被动产生的份额计入治疗；通用脱战补给不算英雄战绩。
			if _track_combat_stats and passive_regen > 0.0 and battle != null:
				var effective_regen := hp - hp_before_regen
				battle.record_hero_combat_healing(self, self, effective_regen * passive_regen / regen)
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
	if _temp_atk_add_t > 0.0:
		_temp_atk_add_t -= delta
		if _temp_atk_add_t <= 0.0:
			temp_atk_add = 0.0
	if _temp_speed_t > 0.0:
		_temp_speed_t -= delta
		if _temp_speed_t <= 0.0:
			temp_speed = 1.0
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
	if _target == null and _hua_lock_target != null and hua_lock_active():
		var lock_vis := true
		if battle != null:
			if real_battle:
				lock_vis = not (battle.fog and faction == FACTION_LIANG and _hua_lock_target.faction == FACTION_GUAN) or battle.target_visible_to(self, _hua_lock_target)
			elif battle.has_method("target_visible_to"):
				lock_vis = battle.target_visible_to(self, _hua_lock_target)
		if lock_vis:
			_begin_attack(_hua_lock_target, false)

	# 引导施法（凌振轰天连炮等）：定身、不索敌/不移动/不普攻，逐 tick 结算由 battle._channel_pass 负责。
	# 计时递减已在上面 timer 段完成；被眩晕/沉默/拖走时 _break_channel 会清零本状态。
	if _channel_t > 0.0:
		_stepped = false
		_queue_animated_redraw()
		return

	# 普通施法抬手是正式动作状态：定身、停攻、停索敌；归零后的技能结算由 Battle 下一物理帧完成。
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
			_target = _taunt_src
			_chase_intent = CHASE_FORCED
			_state = ST_CHASE
		if _state == ST_IDLE and not _queue.is_empty() and not _action_queue_busy():
			_done_order()   # 技能真正结算后先执行Shift后续命令，不先被闲置索敌抢走。
		match _state:
			ST_IDLE:
				# 已到任务现场、正等待前一项办理结束：短凭证由任务层逐帧验资格后续期。
				# 不让待机索敌/守备归位抢走玩家到达意图；取消或失效后仍会自然恢复。
				var awaiting_task := (mission_order_arrival_t > 0.0 and waiting_manual_mission_arrival()) or _action_queue_busy()
				if not passive and not is_worker and not awaiting_task:   # 工人不主动索敌（经典RTS式村民）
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
				elif not awaiting_task and stance == STANCE_DEFEND and _has_home and _amove_dest == Vector2.ZERO and position.distance_to(_home) > 30.0:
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

	# 动画状态推进：步频随移速，骑兵更快；停下时平滑收势
	if real_battle:
		if not battle._gameplay_rng_issue.is_empty(): return
	elif battle != null and not _gameplay_rng_fault().is_empty():
		return
	if tribute_roll:
		_tribute_wheel_angle = fposmod(_tribute_wheel_angle + TributeCartWheel.phase_delta(self, position - tribute_motion_origin, radius * 3.7 * visual_scale), TAU)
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
		var prev_l := _lunge
		_lunge = maxf(0.0, _lunge - delta * _swing_speed)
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
			if _has_home:
				_begin_move(_home, true)
			else:
				_path_i = mini(_path_i + 1, _path.size())
		ST_CHASE, ST_GATHER, ST_RETURN:
			_repath = 0.0


## Melee attacks reach the actual occupied edge of a solid building. Its art
## radius is smaller than its navigation footprint (a house is 3x3 cells), so
## testing distance to that radius leaves legal adjacent path endpoints out of
## reach forever. Mobile targets keep their circular body/range rule.
func _melee_target_in_range(t: Unit, extra := 0.0) -> bool:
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
	return position.distance_to(t.position) <= atk_range + radius + t.radius + extra


func _do_chase(delta: float) -> void:
	if _target != null and _target.get_instance_id() != _chase_last_id:
		_chase_last_id = _target.get_instance_id()   # 换了目标 → 追击计时重置
		_chase_t = 0.0
		_chase_best_distance = INF
	if _target == null:
		_chase_t = 0.0
		# 玩家点名目标结束后直接完成该命令并接下一条队列，不绕回旧驻守点。
		if _chase_intent == CHASE_EXPLICIT or _chase_intent == CHASE_FORCED:
			_chase_intent = CHASE_AUTO
			_done_order()
			return
		# 自动接敌目标没了：A 移动继续前进，普通警戒接敌回驻守点。
		if _resume_amove:
			_begin_amove(_amove_dest, true)
		elif _chase_intent == CHASE_AUTO and _has_home and position.distance_to(_home) > 30.0:
			var h := _home
			_begin_move(h)
			_home = h
		elif is_worker and _gather_node != null and is_instance_valid(_gather_node) and _gather_node.res_left > 0.0:
			_begin_gather(_gather_node)   # 工人反击退敌后续采
		else:
			_done_order()
		return
	var hua_locked := has_hua_locked_attack(_target)
	# 牵引距离：进攻=320 远追；守备=150 短追；据守=只在攻击范围内（绝不挪）
	var leash := 320.0
	if stance == STANCE_DEFEND:
		leash = 150.0
	elif stance == STANCE_HOLD:
		leash = atk_range + radius + 18.0
	# 玩家单位（或任何非进攻姿态单位）追击过远则脱离、回防，防止被引离阵地
	# 例外：托管(auto_micro)且进攻姿态的英雄不受牵引——主动压上交战、退守交给托管大脑
	if not hua_locked and _chase_intent == CHASE_AUTO and _has_home and not _resume_amove and not (auto_micro and stance == STANCE_AGGRO) \
			and (faction == FACTION_LIANG or stance != STANCE_AGGRO) \
			and position.distance_to(_home) > leash:
		_target = null
		var h2 := _home
		_begin_move(h2)
		_home = h2
		return
	var d := position.distance_to(_target.position)
	var reach := atk_range + radius + _target.radius
	var within_reach := d <= reach if is_ranged else _melee_target_in_range(_target)
	if within_reach or hua_locked:
		_chase_t = 0.0   # 已进攻击范围（咬住了）：追击计时清零
		_chase_best_distance = d
		_face_dir(_target.position - position)
		if _cd <= 0.0:
			_attack()
	elif stance == STANCE_HOLD and _chase_intent != CHASE_EXPLICIT and _chase_intent != CHASE_FORCED:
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
		var unreachable_explicit := _chase_intent == CHASE_EXPLICIT and _path.is_empty() and _chase_t >= 3.5
		if timed_out or unreachable_explicit:
			_giveup_id = _target.get_instance_id()
			_giveup_t = GIVEUP_COOLDOWN
			_target = null
			_chase_t = 0.0
			if can_give_up and not passive and not is_worker and stance != STANCE_PASSIVE:
				_acquire()   # 立刻改打就近威胁（_acquire 会跳过刚拉黑的目标）
			if _target == null:
				if _resume_amove:
					_begin_amove(_amove_dest, true)
				else:
					_done_order()
			return
		_repath -= delta
		if _repath <= 0.0:
			_repath = 0.4
			_path = map.find_path(position, _target.position, faction, movement_profile)
			if _path.is_empty() and is_ranged:
				_path = map.find_firing_path(position,_target.position,reach,faction,movement_profile)
			_path_i = 0
		_follow_path(delta)


## 采集：走到资源点→采满或采空→回卸货点（ST_RETURN）
## 这座金矿此刻是否正被「别的」农民占用（在矿口实地开采）。自校验：占用者一旦离开矿口
## （转返还/移动/阵亡/改采别处）即自动判定为空——无需在各处显式释放，杜绝占位泄漏。
func gold_busy(w: Unit) -> bool:
	var m := _gold_miner
	var active := m != null and is_instance_valid(m) and m.hp > 0.0 \
		and m._gather_node == self and m._state == ST_GATHER \
		and m.position.distance_to(position) <= radius + m.radius + 14.0
	if not active:
		_gold_miner = null
	while not _gold_waiters.is_empty():
		var q = _gold_waiters[0]
		if q != null and is_instance_valid(q) and q.hp > 0.0 and q._gather_node == self and q._state == ST_GATHER:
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
		var n: Unit = battle.nearest_resource(position, _carry_kind, self)
		if n != null:
			_gather_node = n
			_repath = 0.0
			_path = map.find_path(position, n.position, faction, movement_profile)
			_path_i = 0
		elif _carry_amt > 0.0:
			_begin_return()
		else:
			_done_order()
		return
	if _carry_amt > 0.0 and _carry_kind != _gather_node.res_kind:
		_begin_return()   # 同时保护旧存档/其他资源重定向入口，禁止混货后整袋按新种类结算。
		return
	var reach := _gather_node.radius + radius + 6.0
	if _gather_node.res_kind == "wood" and bool(_gather_node.get_meta("resource_footprint",false)):
		# A solid tree tile makes navigation end at a neighbouring cell centre,
		# including diagonals. The old 29px reach could never reach that 32px tile
		# (45px diagonally), leaving workers repathing forever without chopping.
		reach = maxf(reach, float(GameMap.CELL) * sqrt(2.0) + radius + 2.0)
	if position.distance_to(_gather_node.position) <= reach:
		# 金矿独占：矿口已有人开采 → 先就近改采别的空金矿，没有就在矿口排队等候（不计 tick）
		if _gather_node.res_kind == "gold" and _gather_node.gold_busy(self):
			var other: Unit = battle.nearest_free_gold(position, _gather_node, self)
			if other != null and other != _gather_node:
				_gather_node = other
				_repath = 0.0
				_path = map.find_path(position, other.position, faction, movement_profile)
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
		if _repath <= 0.0 or _path_i >= _path.size():
			_repath = 0.5
			_path = map.find_path(position, _gather_node.position, faction, movement_profile)
			_path_i = 0
		_follow_path(delta)


## 卸货：回最近卸货点入库→回资源点续采（自动循环）
func _do_return(delta: float) -> void:
	if _drop == null or not is_instance_valid(_drop) or _drop.hp <= 0.0:
		_drop = battle.nearest_dropoff(position, faction)
		if _drop == null:
			_done_order()
			return
		_repath = 0.0
		_path = map.find_path(position, _drop.position, faction, movement_profile)
		_path_i = 0
	# 卸货点占地已封路，工人只能停在外圈。触及半径必须按占地（而非视觉 radius）算，
	# 否则小占地的卸货点（如仓库 radius 20，封 3×3 格）外圈站位离中心 ~2.8 格 ≈ 90px，
	# 远超 radius+6=36，工人永远「到不了」→ 建好仓库后一群农民卡死不动。与 _do_build 同式。
	var fhalf := int(_drop.get_meta("fhalf", 1))
	var reach := maxf(_drop.radius, float((fhalf + 1) * GameMap.CELL) * 1.5) + radius + 8.0
	# 兜底：路已走完（贴到占地外圈、再近不了）即视为抵达——否则占地大/外圈被挤时工人会卡在 ST_RETURN 不卸货。
	var dd := position.distance_to(_drop.position)
	var path_done := _path_i >= _path.size()
	if dd <= reach or (path_done and dd <= reach + GameMap.CELL * 2.0):
		if _carry_amt > 0.0:
			# 玩家吃精耕科技加成；其它阵营吃自家采集系数（难度手感，普通=1 与玩家对等）
			var tg: float = float(battle.tech_gather) if faction == FACTION_LIANG else float(battle.faction_gather_mult.get(faction, 1.0))
			var amt := int(round(_carry_amt * tg))
			if _carry_kind == "gold":
				battle.add_resources(amt, 0, faction)
			else:
				battle.add_resources(0, maxi(1, int(round(amt * 0.5))), faction)   # 木头采集效率减半
		_carry_amt = 0.0
		var has_node := is_instance_valid(_gather_node) and _gather_node.res_left > 0.0
		# A different cargo kind belongs to the previous job. Start the selected node first,
		# including when resuming an older save halfway through that delivery.
		if not (has_node and _carry_kind != _gather_node.res_kind) and _start_next_queued_order():
			return
		if has_node:
			_begin_gather(_gather_node)
		else:
			var n: Unit = battle.nearest_resource(position, _carry_kind)
			if n != null:
				_begin_gather(n)
			else:
				_done_order()
	else:
		_repath -= delta
		if _repath <= 0.0 or _path_i >= _path.size():
			_repath = 0.5
			_path = map.find_path(position, _drop.position, faction, movement_profile)
			_path_i = 0
		_follow_path(delta)


## 工人施工：走到工地→在范围内推进施工进度（建好则收工）
func _do_build(delta: float) -> void:
	if _build_site == null or not is_instance_valid(_build_site) or not _build_site.is_constructing:
		_build_site = null
		_finish_worker_task()   # 建完/工地没了 → 自动回去采集（若之前在采）
		return
	# 工地占地已封路，寻路只能停在外圈；等距投影下「外圈站位」离中心可达 ~2.8 格世界距离，
	# 故触及半径用 1.5× 网格距离来覆盖（否则工人停在够不着的地方，进度永远 0）。
	var fhalf := int(_build_site.get_meta("fhalf", 1))
	var reach := float((fhalf + 1) * GameMap.CELL) * 1.5 + radius + 8.0
	if position.distance_to(_build_site.position) <= reach:
		_face_dir(_build_site.position - position)
		_build_site.advance_build(delta)
	else:
		_repath -= delta
		if _repath <= 0.0 or _path_i >= _path.size():
			_repath = 0.5
			_path = map.find_path(position, _build_site.position, faction, movement_profile)
			_path_i = 0
		_follow_path(delta)


## 工人修理：走到受损建筑→按比例花资源恢复 hp（资源不够则停修）
func _do_repair(delta: float) -> void:
	var bld := _build_site
	if bld == null or not is_instance_valid(bld) or bld.is_constructing or bld.hp <= 0.0 or bld.hp >= bld.max_hp:
		_build_site = null
		_finish_worker_task()
		return
	var fhalf := int(bld.get_meta("fhalf", 1))
	var reach := float((fhalf + 1) * GameMap.CELL) + radius + 6.0
	if position.distance_to(bld.position) <= reach:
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
		bld.hp = minf(bld.max_hp, bld.hp + dh)
		bld._request_redraw()
		if bld.hp >= bld.max_hp:
			_build_site = null
			_finish_worker_task()
	else:
		_repath -= delta
		if _repath <= 0.0 or _path_i >= _path.size():
			_repath = 0.5
			_path = map.find_path(position, bld.position, faction, movement_profile)
			_path_i = 0
		_follow_path(delta)


## 建筑施工推进（在建筑单位上调用；多个工人各加 delta → 经典RTS式加速）
func advance_build(delta: float) -> void:
	if not is_constructing:
		return
	if _pending_build:
		# 工人走到、起第一锤：虚影 → 实体工地。此刻才封路 + 立基（之前都是「虚的」，可被穿过、不可被攻击）。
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
		if not _train_queue.is_empty():
			_train_t = battle.train_time_for(_train_queue[0])


## 防御塔：固定索敌，冷却到就开火。读 setup_def 实现各塔特化：
##   target_priority=="hero" → 优先索敌敌方英雄（五雷法坛）；bonus_hero → 命中英雄倍伤；
##   splash → 落点溅射（霹雳炮）；slow_mult/slow_dur → 命中减速（拒马）。
func _tower_tick(delta: float) -> void:
	_cd = maxf(0.0, _cd - delta)
	_muzzle_t = maxf(0.0, _muzzle_t - delta)
	_tower_aim_hold = maxf(0.0, _tower_aim_hold - delta)
	if _target != null and (not is_instance_valid(_target) or _target.hp <= 0.0 or _target.garrisoned or _target.story_outcome != "" \
			or _target._invis_t > 0.0 or position.distance_to(_target.position) > atk_range + 60.0 \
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
	var best: Unit = null
	var best_d := INF
	var cap: float = maxf(aggro_range, atk_range)
	for u in battle.units_near(position, cap):
		if u == self or not is_instance_valid(u) or u.faction == faction or u.hp <= 0.0 \
				or not u.is_hero or u.garrisoned or u.story_outcome != "" or u.is_captive:
			continue
		var d: float = position.distance_to(u.position)
		if d <= cap and d < best_d:
			best = u
			best_d = d
	_target = best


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
	_lunge = 1.0
	_lunge_dir = logic_dir.normalized() if logic_dir.length() > 0.01 else Vector2.RIGHT
	_swing_kind = _weapon_kind()
	_pending_done = true
	_swing_speed = 2.2   # 采集砍凿：放慢看清（与攻击同步）
	_hit_at = 0.5
	_request_redraw()


## 挥击命中瞬间：结算伤害 / 放箭 + 命中火花
func _deal_hit() -> void:
	if not _gameplay_rng_fault().is_empty(): return
	_pending_done = true
	var t := _pending_target
	if story_outcome != "" or t == null or not is_instance_valid(t) or t.hp <= 0.0 or t.story_outcome != "":
		return
	# 近战伤害点到来前目标已经脱离武器范围，则这一刀落空；避免隔着数个身位“粘住”命中。
	if not is_ranged and not _melee_target_in_range(t, 8.0):
		return
	# E 锁定的是「接下来五次普攻」而非五次命中：箭一旦撒放，即使被致盲/闪避也消耗一发。
	_consume_hua_locked_attack(t)
	# 致盲（武松 E·双戒刀）：本单位攻击必失——不结算伤害、不发射弹丸、不吸血，仅一记落空火花
	if _blind_t > 0.0:
		if battle != null and battle.has_method("spawn_impact"):
			battle.spawn_impact(t.position + Vector2(0, -4), false)
		Sfx.play(_attack_sfx_name(), -11.0, 0.2, 45)
		return
	# 黑雨障目：按当前概率令这次普攻落空；技能伤害不受影响。
	if _attack_miss_t > 0.0:
		var miss_roll: Dictionary = _gameplay_randf_checked()
		if not miss_roll.ok: return
		if float(miss_roll.value) < _attack_miss_chance:
			if battle != null and battle.has_method("spawn_impact"):
				battle.spawn_impact(t.position + Vector2(0, -4), false)
			Sfx.play(_attack_sfx_name(), -11.0, 0.2, 45)
			return
	# 闪避（被动）：目标有几率整下闪开普攻（建筑/资源不闪）
	var target_evasion := t.current_evasion()
	if target_evasion > 0.0 and not t.is_building and not t.is_resource:
		var evasion_roll: Dictionary = _gameplay_randf_checked()
		if not evasion_roll.ok: return
		if float(evasion_roll.value) < target_evasion:
			if battle != null and battle.has_method("spawn_impact"):
				battle.spawn_impact(t.position + Vector2(0, -4), false)
			Sfx.play(_attack_sfx_name(), -10.0, 0.2, 55)
			return
	# 武松 R：学会后，有效近战普攻常驻分裂；主动期间才叠攻击层数。
	# 先叠后算，所以主动期当前这一刀立即吃到新增攻击，分裂也沿用同一层数。
	var wu_cleave := _wu_passive_cleave_fraction()
	var wu_cleave_hit := key == "wu_song" and wu_cleave > 0.0 and not is_ranged \
			and not t.is_building and not t.is_resource and not t.is_captive and not t.is_phys_immune()
	var wu_god_hit := wu_cleave_hit and _phys_immune_t > 0.0
	if wu_god_hit:
		_drunk_god_stacks = mini(_drunk_god_max_stacks, _drunk_god_stacks + 1)
		_buff_glow = 1.0
	var dmg := atk * buff_atk * temp_atk + temp_atk_add + _drunk_god_bonus_per_hit * float(_drunk_god_stacks)
	if _invis_strike_pending > 0.0:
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
	var crit: bool = false
	if not t.is_building and not t.is_resource:
		var crit_roll: Dictionary = _gameplay_randf_checked()
		if not crit_roll.ok: return
		crit = float(crit_roll.value) < clampf((0.25 if is_hero else 0.12) + crit_chance_bonus, 0.0, 1.0)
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
	if is_ranged:
		battle.spawn_projectile(self, t, dmg, crit, float(setup_def.get("splash", 0.0)))
		Sfx.play(_attack_sfx_name(), -5.0, 0.14, 95)
	elif t.is_phys_immune():
		# 醉神·物理免疫：普通攻击被挡下，累计转血量；不结算伤害、不吸血
		t.absorb_physical_damage(dmg, self)
		if battle.has_method("spawn_impact"):
			battle.spawn_impact(t.position, false)
		Sfx.play(_attack_sfx_name(), -8.0, 0.14, 60)
	else:
		var lin_pool_before := maxf(0.0, t.hp) + maxf(0.0, t._shield)
		t.take_damage(dmg, self, crit, false, stat_ability_id)
		if not _gameplay_rng_fault().is_empty(): return
		var lin_actual := maxf(0.0, lin_pool_before - maxf(0.0, t.hp) - maxf(0.0, t._shield))
		if lin_actual > 0.0 and inventory != null and battle != null:
			battle.trigger_item_event(self, "on_hit", {"target": t, "damage": lin_actual, "crit": crit})
			if not _gameplay_rng_fault().is_empty(): return
		if bool(lin_spear.get("proc", false)) and lin_actual > 0.0:
			heal(lin_actual * float(lin_spear.get("heal_frac", 0.0)), self)
			_buff_glow = 1.0
		if not lin_spear.is_empty() and battle.has_method("spawn_lin_spear_stack"):
			battle.spawn_lin_spear_stack(self, t, int(lin_spear.get("stacks", 0)), bool(lin_spear.get("proc", false)))
		if wu_cleave_hit and battle.has_method("spawn_wu_cleave"):
			battle.spawn_wu_cleave(self, t, wu_cleave)
			if not _gameplay_rng_fault().is_empty(): return
		# 攻击携带（orb/被动）：额外纯伤 / 减速 / 几率眩晕
		if on_hit_dmg > 0.0:
			t.take_damage(on_hit_dmg, self, false, false, stat_ability_id)
			if not _gameplay_rng_fault().is_empty(): return
		if on_hit_slow > 0.0:
			t.apply_slow(on_hit_slow, on_hit_slow_dur)
		if bash_chance > 0.0 and not t.is_building and not t.is_resource:
			var bash_roll: Dictionary = _gameplay_randf_checked()
			if not bash_roll.ok: return
			if float(bash_roll.value) < bash_chance:
				t.apply_stun(bash_dur)
		var ls_result: Dictionary = lifesteal_frac()
		if not ls_result.ok: return
		var ls: float = ls_result.value
		if ls > 0.0:
			heal(dmg * ls, self)
		# 林冲·猎骑被动：打骑兵 cav_ls_chance 几率额外吸血 cav_ls_frac×伤害
		if cav_ls_chance > 0.0 and not t.is_building and not t.is_resource:
			var cav_lifesteal_roll: Dictionary = _gameplay_randf_checked()
			if not cav_lifesteal_roll.ok: return
			if float(cav_lifesteal_roll.value) < cav_ls_chance:
				heal(dmg * (cav_ls_frac if t.is_cavalry else cav_ls_frac * 0.5), self)   # 打骑兵满额、非骑兵半额
				_buff_glow = 1.0
		if battle.has_method("spawn_impact"):
			battle.spawn_impact(t.position, _swing_kind in [WK.AXE, WK.IRON_STAFF] or crit)
		Sfx.play(_attack_sfx_name(), -4.0, 0.14, 75)


## 一次不含暴击/破隐、但包含兵种相克与目标护甲的普通攻击伤害。
## 李逵「蛮力」飞斧对每个目标分别调用，避免拿主目标的骑兵/护甲系数套给整圈敌人。
func secondary_basic_damage_against(t: Unit) -> float:
	if t == null or not is_instance_valid(t):
		return 0.0
	var dmg := atk * buff_atk * temp_atk + temp_atk_add + _drunk_god_bonus_per_hit * float(_drunk_god_stacks)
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
			return battle.spawn_li_brawn_axes(self, float(eff.get("axe_radius", 120.0)), String(eff.get("axe_art", "axe")))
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
func _counter_mult(t: Unit) -> float:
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


func _acquire(range_override := -1.0, closest_first := false) -> void:
	if aggro_range <= 0.0:
		return
	if stance == STANCE_PASSIVE:
		return   # 避战姿态：完全不主动索敌（撤退/包抄时不被沿途敌人勾住）
	# 据守姿态：只索取已进入攻击范围的敌人 → 原地开打、绝不挪窝
	var range_cap := aggro_range
	if stance == STANCE_HOLD:
		range_cap = atk_range + radius + 12.0
	if range_override >= 0.0:
		range_cap = minf(range_cap, range_override)   # A 移动时收紧索敌：只打路上近处的敌人，不被远处勾走
	var best: Unit = null
	var best_s := -INF
	var real_battle: bool = battle != null and battle.get_script() == Battle
	var check_fog_vis: bool = (battle.fog and faction == FACTION_LIANG) if real_battle else (battle != null and battle.has_method("target_visible_to"))
	var range_cap_sq := range_cap * range_cap
	var my_pos := position
	# 只在网格邻近格里找(按警戒/据守半径粗筛)——不再每帧全表扫描，是兵海索敌卡顿的主因之一。
	var candidates: Array = battle.enemy_candidates_near(my_pos, range_cap, faction) if (real_battle or battle.has_method("enemy_candidates_near")) else battle.units_near(my_pos, range_cap)
	for candidate in candidates:
		if not is_instance_valid(candidate) or candidate == self:
			continue
		var u: Unit = candidate
		# 资源点（金矿/林木）不是攻击目标——否则敌人冲过来一直砍树；
		# 被绑缚待救者（captive）亦非攻击目标——否则刽子手会在救援前先把人砍死。
		# The grid returns a square. Reject distant entries before checking
		# live combat flags, keeping bucket order (including equal scores).
		var d2 := my_pos.distance_squared_to(u.position)
		if d2 > range_cap_sq or u.faction == faction or u.hp <= 0.0 or u.is_resource \
				or u.garrisoned or not u.story_outcome.is_empty() or u.is_captive or u._pending_build or u._invis_t > 0.0:
			continue
		var limit := minf(range_cap, 75.0) if u.hidden_in_reeds else range_cap
		if u.hidden_in_reeds and d2 > limit * limit:
			continue
		if chase_blocked(u):
			continue
		# 战役目标物可被玩家明确集火或受真实范围伤害，但不得被闲置单位自动当成下一个敌人。
		# 黄泥冈纲担用此规则避免护卫倒下后，夺纲好汉自行砍坏必须带走的任务物件。
		if bool(u.get_meta("campaign_no_auto_target", false)):
			continue
		if check_fog_vis and (not real_battle or u.faction == FACTION_GUAN) and not battle.target_visible_to(self, u):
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
func _target_score(u: Unit, d: float) -> float:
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
	return base_speed * buff_speed * temp_speed * _temp_move_boost * _drunk_move * aura_slow * MOVE_SCALE * terrain


## 当前普攻闪避率：被动与限时身法相加，统一从这里读取，避免临时效果污染英雄永久属性重算。
func current_evasion() -> float:
	return clampf(evasion + _temp_evasion, 0.0, 0.95)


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
	var path_size := _path.size()
	if _path_i >= path_size:
		return true
	var cur_pos := position
	var wp := _path[_path_i]
	var dir := wp - cur_pos
	var dist := dir.length()
	var sp := current_move_speed(cur_pos)
	if _group_cap > 0.0 and (_state == ST_MOVE or _state == ST_AMOVE):
		sp = minf(sp, _group_cap)   # _group_cap 是下令时队伍最慢成员的实际速度上限
	var step := sp * delta
	var has_step_check: bool = battle != null and (battle.get_script() == Battle or battle.has_method("can_unit_step"))
	var is_last := _path_i >= path_size - 1
	# 中间路点到达半径放宽：被挤开时不必精确踩点（精确踩点会和挤开逻辑互相拉锯）
	var arrive := maxf(step, 4.0) if is_last else 14.0
	if dist <= arrive:
		if is_last:
			# 终点被敌方身体占住时视作已到邻接位，不把最后几像素硬吸进对方体内。
			if map._segment_open(cur_pos, wp, movement_profile) and (not has_step_check or battle.can_unit_step(self, wp)):
				position = wp
		_path_i += 1
		return _path_i >= path_size
	var next := cur_pos + dir / dist * step
	_face_dir(dir)
	var next_map_open := map._segment_open(cur_pos, next, movement_profile)
	var next_body_open: bool = next_map_open and (not has_step_check or battle.can_unit_step(self, next))
	if next_body_open:
		position = next
		_stepped = true
	else:
		# 静态封格与动态身体分开处理：都先贴边滑；只有建筑/地形真封路才重算 AStar。
		# 动态单位不在 AStar 里，反复重寻同一条静态路径只会制造 CPU 峰值，交给分离和卡死看门狗即可。
		var nx := Vector2(next.x, cur_pos.y)
		var ny := Vector2(cur_pos.x, next.y)
		var nx_map_open := absf(dir.x) > 0.5 and map._segment_open(cur_pos, nx, movement_profile)
		var ny_map_open := absf(dir.y) > 0.5 and map._segment_open(cur_pos, ny, movement_profile)
		var nx_body_open: bool = nx_map_open and (not has_step_check or battle.can_unit_step(self, nx))
		var ny_body_open: bool = ny_map_open and (not has_step_check or battle.can_unit_step(self, ny))
		if nx_body_open:
			position = nx
			_stepped = true
		elif ny_body_open:
			position = ny
			_stepped = true
		elif not next_map_open or (not nx_map_open and not ny_map_open):
			_block_rp -= delta
			if _block_rp <= 0.0:
				_block_rp = 0.45   # 重寻节流：封死路段最多每 0.45s 重算一次
				_path = map.find_path(cur_pos, _path[path_size - 1], faction, movement_profile)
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
			desired = animation_direction if animation_direction in CampaignArt.DIRECTIONS else "se"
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
## 第二次施放不会重置已经进行中的恢复，按标准顺序在第 10/20 秒各补回一点。
func _tick_ability_slots(delta: float) -> void:
	for i in ability_slots.size():
		var s: Dictionary = ability_slots[i]
		if float(s.get("cd_t", 0.0)) > 0.0:
			s["cd_t"] = maxf(0.0, float(s["cd_t"]) - delta)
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
			continue
		var recharge_t := float(s.get("recharge_t", 0.0))
		if recharge_t <= 0.0:
			recharge_t = recovery
		recharge_t -= delta
		while recharge_t <= 0.0 and charges < max_charges:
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
		var ad: Dictionary = (battle._abilities.get(id, {}) if (battle != null and id in battle._abilities) else Defs.ABILITIES.get(id, {}))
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
	if not is_hero or faction != FACTION_LIANG or not Campaign.scale_on:
		return 1.0
	if not (Campaign.skirmish or Campaign.custom_defense or Campaign.arena):
		return 1.0
	if Campaign.custom_defense and Campaign.custom_config is Dictionary and bool(Campaign.custom_config.get("fixed_scale", false)):
		return 1.0
	return clampf(float(Campaign.hero_mult), 1.0, 3.0)


func _slot_def(i: int) -> Dictionary:
	if i < 0 or i >= ability_slots.size():
		return {}
	var aid := String(ability_slots[i].get("id", ""))
	if battle != null and aid in battle._abilities:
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
	return maxf(0.0, float(_slot_def(i).get("charge_recovery", 0.0)))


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
		return maxf(0.0, float(ad.get("charge_recovery", 0.0)))
	# 冷却可随技能等级缩短（cd_ranks: [1级,2级,3级]），否则用固定 cd
	var cr: Array = ad.get("cd_ranks", [])
	var base: float = float(cr[clampi(int(ability_slots[i]["rank"]), 1, cr.size()) - 1]) if cr.size() > 0 else float(ad.get("cd", 0.0))
	return base * hero_cd_mult_for_n(hero_boost_n())


func slot_ready(i: int) -> bool:
	if story_outcome != "" or is_captive: return false
	if i < 0 or i >= ability_slots.size():
		return false
	var s: Dictionary = ability_slots[i]
	if int(s["rank"]) <= 0 or float(s["cd_t"]) > 0.0 or hp <= 0.0 or _silence_t > 0.0 \
			or _stun_t > 0.0 or _channel_t > 0.0 or _cast_t > 0.0 or _charge_t > 0.0 or _charge_dash > 0.0:
		return false
	if slot_max_charges(i) > 0 and slot_charges(i) <= 0:
		return false
	# 普通主动：非被动即可施放；混合型被动（带 active_kind，如宋江 R）也可主动施放
	return (not bool(s["passive"])) or slot_has_active(i)


## 该技能槽是否为「混合被动」：声明了 effect.active_kind ——既常驻被动又能主动施放。
func slot_has_active(i: int) -> bool:
	if i < 0 or i >= ability_slots.size():
		return false
	var eff: Dictionary = Defs.ABILITIES.get(ability_slots[i]["id"], {}).get("effect", {})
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
	return _slot_cd(i)


func slot_start_cd(i: int) -> void:
	if i < 0 or i >= ability_slots.size():
		return
	var maximum := slot_max_charges(i)
	if maximum > 0:
		var charges := slot_charges(i)
		if charges <= 0:
			return
		ability_slots[i]["charges"] = charges - 1
		if charges == maximum and float(ability_slots[i].get("recharge_t", 0.0)) <= 0.0:
			ability_slots[i]["recharge_t"] = slot_charge_recovery(i)
		ability_slots[i]["cast_seq"] = slot_cast_sequence(i) + 1
	else:
		ability_slots[i]["cd_t"] = _slot_cd(i)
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
func _recompute_hero_stats() -> void:
	if not is_hero:
		return
	var mult := 1.0 + 0.12 * float(hero_level - 1)
	var add_atk := 0.0
	var add_hp := 0.0
	var add_range := 0.0
	var add_cav := 0.0
	var item_mods := inventory.stat_modifiers() if inventory != null else {"flat": {}, "pct": {}}
	var item_flat: Dictionary = item_mods.get("flat", {})
	var item_pct: Dictionary = item_mods.get("pct", {})
	cav_ls_chance = 0.0
	cav_ls_frac = 0.0
	lin_spear_rank = 0
	atkspeed_mult = 1.0
	crit_chance_bonus = 0.0
	crit_mult_bonus = 0.0
	evasion = 0.0
	bash_chance = 0.0
	bash_dur = 0.0
	on_hit_slow = 0.0
	on_hit_slow_dur = 0.0
	on_hit_dmg = 0.0
	for s in ability_slots:
		if bool(s["passive"]) and int(s["rank"]) > 0:
			var eff: Dictionary = Defs.ABILITIES.get(s["id"], {}).get("effect", {})
			add_atk += float(eff.get("atk_add", 0.0)) * int(s["rank"])
			add_hp += float(eff.get("hp_add", 0.0)) * int(s["rank"])
			add_range += float(eff.get("range_add", 0.0)) * int(s["rank"])
			add_cav += float(eff.get("bonus_cav", 0.0)) * int(s["rank"])
			# 被动衍生：攻速 / 暴击 / 闪避 / 攻击携带眩晕·减速·纯伤
			atkspeed_mult += float(eff.get("atkspeed_add", 0.0)) * int(s["rank"])
			crit_chance_bonus += float(eff.get("crit_chance", 0.0)) * int(s["rank"])
			crit_mult_bonus += float(eff.get("crit_mult", 0.0)) * int(s["rank"])
			evasion = minf(0.8, evasion + float(eff.get("evasion", 0.0)) * int(s["rank"]))
			if float(eff.get("bash_chance", 0.0)) > 0.0:
				bash_chance = float(eff.get("bash_chance", 0.0))
				bash_dur = float(eff.get("bash_dur", 0.6))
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
	# 英雄生命只吃「基地(聚义厅)·时代科技」(hero_tech_hp，约+10%)，不吃兵营的坚铠——折进重算保持持久
	var tech_hp_f: float = float(battle.hero_tech_hp) if (battle != null and battle.economy and faction == FACTION_LIANG) else 1.0
	if battle != null and battle.economy and faction != FACTION_LIANG \
		and battle.level != null and battle.level.has_method("faction_hero_tech_hp"):
		tech_hp_f = float(battle.level.faction_hero_tech_hp(faction))
	# 物品固定属性放在英雄倍率之后，确保“+100生命”在 1×/3× 都严格只加 100；百分比再乘最终基础值。
	max_hp = ((_base_hp * mult + add_hp) * tech_hp_f * (1.0 + (hero_boost_n() - 1.0) / 3.0) \
		+ float(item_flat.get("hp", 0.0))) * (1.0 + float(item_pct.get("hp", 0.0)))
	hp = clampf(max_hp * frac, 1.0, max_hp)
	atk = ((_base_atk * mult + add_atk) * (1.0 + (hero_boost_n() - 1.0) * 0.1) \
		+ float(item_flat.get("attack", 0.0))) * (1.0 + float(item_pct.get("attack", 0.0)))
	atk_range = (float(setup_def.get("range", 24)) + add_range + float(item_flat.get("range", 0.0))) \
		* (1.0 + float(item_pct.get("range", 0.0)))
	bonus_vs_cav = float(setup_def.get("bonus_cav", 1.0)) + add_cav
	defense = (_base_defense + float(item_flat.get("defense", 0.0))) * (1.0 + float(item_pct.get("defense", 0.0)))
	base_speed = (_base_speed + float(item_flat.get("speed", 0.0))) * (1.0 + float(item_pct.get("speed", 0.0)))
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


## 已学被动提供的持续回血（如宋江·仁义）
func _passive_regen() -> float:
	if not is_hero:
		return 0.0
	var r := 0.0
	for s in ability_slots:
		if bool(s["passive"]) and int(s["rank"]) > 0:
			r += float(Defs.ABILITIES.get(s["id"], {}).get("effect", {}).get("regen", 0.0)) * int(s["rank"])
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
			ls += float(Defs.ABILITIES.get(s["id"], {}).get("effect", {}).get("lifesteal", 0.0))
	if inventory != null:
		var mods := inventory.stat_modifiers()
		ls += float((mods.get("pct", {}) as Dictionary).get("lifesteal", 0.0))
	if melee_mode:
		# 花荣·拔刀换刀：近战每次吸血在等级区间内随机 —— 1级20~40% / 2级30~50% / 3级40~60%
		var wr := 1
		for s in ability_slots:
			if String(Defs.ABILITIES.get(s["id"], {}).get("effect", {}).get("kind", "")) == "weapon_toggle":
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


func heal(amount: float, healer: Unit = null, source_id := "") -> float:
	if hp <= 0.0 or amount <= 0.0:
		return 0.0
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


## 林冲 W·回马枪：架枪期间减伤，并等待第一次 120 范围内的有效受击触发反刺。
func start_lin_guard(rank: int, dur: float, reduction: float) -> void:
	_lin_guard_rank = clampi(rank, 1, 3)
	_lin_guard_t = maxf(0.0, dur)
	_lin_guard_used = false
	apply_damage_reduction(reduction, dur, -500000 - int(get_instance_id()))
	_buff_glow = 1.0
	_request_redraw()


## 林冲 E·枪势叠层。返回本次额外伤害、回血比例及演出所需层数；空表表示被动未学或目标不合法。
func _advance_lin_spear(t: Unit) -> Dictionary:
	if lin_spear_rank <= 0 or t == null or not is_instance_valid(t) or t.is_building or t.is_resource or t.is_captive:
		return {}
	var eff: Dictionary = Defs.ABILITIES.get("lin_predator", {}).get("effect", {})
	var tid := int(t.get_instance_id())
	if _lin_spear_t <= 0.0 or _lin_spear_target_id != tid:
		_lin_spear_target_id = tid
		_lin_spear_stacks = 0
	var add := int(eff.get("cavalry_stacks", 2)) if t.is_cavalry else 1
	_lin_spear_stacks += add
	_lin_spear_t = float(eff.get("stack_dur", 4.0))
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


func apply_temp_atk(mult: float, dur: float) -> void:
	temp_atk = mult
	_temp_atk_t = dur
	_buff_glow = 0.6
	_request_redraw()


## 临时「平攻加成」（+N 攻击，与乘区 temp_atk 叠加）：李逵暴走用。
func apply_temp_atk_add(add: float, dur: float) -> void:
	temp_atk_add = add
	_temp_atk_add_t = dur
	_buff_glow = 0.6
	_request_redraw()


## 发动冲锋（李逵 W）：蓄力 windup 秒后，朝 dir 高速冲 dist 像素，撞翻沿途敌人。
func _begin_charge(dir: Vector2, dmg: float, windup: float, dist: float, width: float, slow: float, slow_dur: float,
		phys_immune := false, damage_ability_id := "") -> void:
	if dir.length() < 0.01:
		dir = Vector2(-1.0 if face_left else 1.0, 0.0)
	_charge_dir = dir.normalized()
	_charge_dmg = dmg
	_charge_ability_id = damage_ability_id
	_charge_t = windup
	_charge_dash = maxf(0.18, dist / 560.0)   # 冲刺时长：约 560px/s
	_charge_width = width
	_charge_slow = slow
	_charge_slow_dur = slow_dur
	_charge_phys_immune = phys_immune
	_charge_hit.clear()
	_target = null
	_state = ST_IDLE
	_queue.clear()
	_face_dir(_charge_dir, true)
	_request_redraw()


## 冲锋逐帧：蓄力期原地待命；冲刺期沿 dir 平移，扫到的敌人各撞一次。
func _do_charge_step(delta: float) -> void:
	if not _gameplay_rng_fault().is_empty(): return
	if _charge_t > 0.0:
		_charge_t = maxf(0.0, _charge_t - delta)
		_face_dir(_charge_dir)
		_request_redraw()
		return
	# 冲刺中：高速平移（受阻则停），撞伤沿途敌人
	var step := _charge_dir * 560.0 * delta
	var np := position + step
	if map != null and map._segment_open(position, np, movement_profile):
		position = np
		_stepped = true
	else:
		_charge_dash = 0.0   # 撞墙/出界 → 结束冲刺
	if battle != null:
		for u in battle.units:
			if not is_instance_valid(u) or u.faction == faction or u.hp <= 0.0 \
					or u.is_resource or u.garrisoned or u.story_outcome != "" or _charge_hit.has(u):
				continue
			if position.distance_to(u.position) <= _charge_width * 0.5 + u.radius:
				_charge_hit.append(u)
				if _charge_slow > 0.0:
					u.apply_slow(_charge_slow, _charge_slow_dur)
				u.take_damage(_charge_dmg, self, false, false, _charge_ability_id)
				if not _gameplay_rng_fault().is_empty(): return
				if battle.has_method("spawn_impact"):
					battle.spawn_impact(u.position, true)
	_charge_dash = maxf(0.0, _charge_dash - delta)
	_request_redraw()


func apply_lifesteal(frac: float, dur: float) -> void:
	temp_lifesteal = frac
	_temp_lifesteal_t = dur
	_buff_glow = 0.6


func apply_slow(mult: float, dur: float) -> void:
	temp_speed = mult
	_temp_speed_t = dur


## 花荣 Q：移速强化与敌方减速分槽保存，落地后即使中减速也按「强化×减速」正确叠算。
func apply_move_boost(mult: float, dur: float) -> void:
	_temp_move_boost = maxf(_temp_move_boost, mult)
	_temp_move_boost_t = maxf(_temp_move_boost_t, dur)
	_buff_glow = maxf(_buff_glow, 0.7)


## 花荣 Q：限时闪避只影响普攻，持续时间与永久被动分开。
func apply_temp_evasion(chance: float, dur: float) -> void:
	_temp_evasion = maxf(_temp_evasion, chance)
	_temp_evasion_t = maxf(_temp_evasion_t, dur)
	_buff_glow = maxf(_buff_glow, 0.7)


## 花荣 E：建立五箭单体锁定，并立刻把普通攻击目标切到被钉住者。
func start_hua_lock(t: Unit, shots := 5) -> void:
	if t == null or not is_instance_valid(t) or t.hp <= 0.0 or t.is_building or t.is_resource:
		return
	_hua_lock_target = t
	_hua_lock_shots = maxi(0, shots)
	if _hua_lock_shots > 0:
		_begin_attack(t, false)


func hua_lock_active() -> bool:
	return _hua_lock_shots > 0 and _hua_lock_target != null and is_instance_valid(_hua_lock_target) \
			and _hua_lock_target.hp > 0.0 and not _hua_lock_target.garrisoned and _hua_lock_target.story_outcome == ""


func has_hua_locked_attack(t: Unit) -> bool:
	return hua_lock_active() and t == _hua_lock_target


func _consume_hua_locked_attack(t: Unit) -> void:
	if not has_hua_locked_attack(t):
		return
	_hua_lock_shots = maxi(0, _hua_lock_shots - 1)
	if _hua_lock_shots > 0:
		return
	var beyond_normal_range := position.distance_to(t.position) > atk_range + radius + t.radius
	_clear_hua_lock()
	# 最后一箭仍由 _deal_hit 的局部目标继续发出；若目标在常规射程外，发完即停止，不追半张地图。
	if beyond_normal_range and _target == t:
		_target = null
		_state = ST_IDLE


func _clear_hua_lock() -> void:
	_hua_lock_target = null
	_hua_lock_shots = 0


## 三碗不过岗（武松 W）：dur 秒内移动/攻速在 [lo,hi] 间随机波动，立即先掷一次。
func start_drunk(lo: float, hi: float, dur: float) -> void:
	if not _gameplay_rng_fault().is_empty(): return
	_drunk_lo = lo
	_drunk_hi = hi
	_drunk_t = dur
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
	_phys_immune_t = dur
	_absorbed_phys = 0.0
	_drunk_god_bonus_per_hit = bonus
	_drunk_god_stacks = 0
	_drunk_god_max_stacks = maxi(1, max_stacks)
	_buff_glow = 1.0


func is_phys_immune() -> bool:
	return _phys_immune_t > 0.0 or (_charge_phys_immune and (_charge_t > 0.0 or _charge_dash > 0.0))


## 普攻/物理弹道命中物免时的统一入口：武松累计转血；所有英雄都可把拦下值计入承伤。
func absorb_physical_damage(amount: float, from: Unit = null) -> void:
	if amount <= 0.0:
		return
	if _phys_immune_t > 0.0:   # 只有武松 R 的计时物免在结束时转化50%回血；李逵冲锋不回血。
		_absorbed_phys += amount
	_buff_glow = 1.0
	if _track_combat_stats and is_hero and faction == FACTION_LIANG:
		battle.record_hero_combat_mitigation(self, amount)


## 护甲削减（武松 E·双戒刀）：amount 点防御，dur 秒。
func apply_def_down(amount: float, dur: float) -> void:
	_def_down = maxf(_def_down, amount)
	_def_down_t = maxf(_def_down_t, dur)


## 致盲（武松 E·双戒刀附带）：dur 秒内本单位攻击必失（_deal_hit 落空）。
func apply_blind(dur: float) -> void:
	_blind_t = maxf(_blind_t, dur)
	_buff_glow = 0.6


## 概率障目：chance 为 0~1；同一时刻只取更高概率，雨区每跳短暂刷新持续时间。
func apply_attack_miss_chance(chance: float, dur: float) -> void:
	_attack_miss_chance = maxf(_attack_miss_chance, clampf(chance, 0.0, 1.0))
	_attack_miss_t = maxf(_attack_miss_t, dur)
	_buff_glow = 0.35


func is_blinded() -> bool:
	return _blind_t > 0.0


func is_stunned() -> bool:
	return _stun_t > 0.0


## 眩晕（踩地板控制）：取较长者，松开当前目标，呆立挨打。
func apply_stun(dur: float) -> void:
	var entering := _stun_t <= 0.0
	_stun_t = maxf(_stun_t, dur)
	if entering:
		_target = null
		cancel_cast_windup()
		_break_channel()   # 眩晕必断引导
		_request_redraw()
	else:
		_queue_animated_redraw()


## 护盾：给一层吸收盾（取较大者，dur 秒后清盾）。
func apply_shield(amount: float, dur: float) -> void:
	_shield = maxf(_shield, amount)
	_shield_t = maxf(_shield_t, dur)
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
	_damage_reduction_sources[source_id] = {"amount": reduced, "t": dur}
	_refresh_damage_reduction()
	_buff_glow = maxf(_buff_glow, 0.55)


## 带「拦下伤害也计承伤」口径的减伤（李逵 Q）；减伤数值仍走通用多来源取最高逻辑。
func apply_counted_damage_reduction(amount: float, dur: float, source_id: int = 0) -> void:
	apply_damage_reduction(amount, dur, source_id)
	_stats_mitigation_t = maxf(_stats_mitigation_t, dur)


func clear_damage_reduction() -> void:
	_damage_reduction_sources.clear()
	_damage_reduction = 0.0
	_damage_reduction_t = 0.0
	_stats_mitigation_t = 0.0


func _refresh_damage_reduction() -> void:
	_damage_reduction = 0.0
	_damage_reduction_t = 0.0
	for state_v in _damage_reduction_sources.values():
		var state: Dictionary = state_v
		_damage_reduction = maxf(_damage_reduction, float(state["amount"]))
		_damage_reduction_t = maxf(_damage_reduction_t, float(state["t"]))


## 沉默：dur 秒内不可主动施法（被动不受影响）。
func apply_silence(dur: float) -> void:
	var entering := _silence_t <= 0.0
	_silence_t = maxf(_silence_t, dur)
	if entering:
		cancel_cast_windup()
		_break_channel()   # 沉默必断引导
		_request_redraw()
	else:
		_queue_animated_redraw()


## 缠绕(root)：dur 秒内不能移动，但可以攻击/施法——与眩晕互补的软控。
func apply_root(dur: float) -> void:
	var entering := _root_t <= 0.0
	_root_t = maxf(_root_t, dur)
	if entering:
		_request_redraw()
	else:
		_queue_animated_redraw()


## 缴械(disarm)：dur 秒内不能普攻，但可以移动/施法——克制物理核心的软控。
func apply_disarm(dur: float) -> void:
	var entering := _disarm_t <= 0.0
	_disarm_t = maxf(_disarm_t, dur)
	if entering:
		_request_redraw()
	else:
		_queue_animated_redraw()


## 引导施法开始：定身进入引导态（battle 侧登记 tick 结算）。dur 秒内不可移动/普攻/索敌。
func _begin_channel_state(dur: float) -> void:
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
	_invis_t = maxf(_invis_t, dur)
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
	if _form_t <= 0.0:   # 仅首次进入变身时备份原值（重复施放不叠备份）
		_form_backup = {"atk_cd": atk_cd, "base_speed": base_speed, "radius": radius,
			"mod_r": modulate.r, "mod_g": modulate.g, "mod_b": modulate.b}
	_form = form
	_form_t = dur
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
	_hex_t = maxf(_hex_t, dur)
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
		temp_atk_add = 0.0; _temp_atk_add_t = 0.0
		temp_atkspeed = 1.0; _temp_atkspeed_t = 0.0
		clear_aura_atkspeed()
		temp_lifesteal = 0.0; _temp_lifesteal_t = 0.0
		_shield = 0.0; _shield_t = 0.0
		clear_damage_reduction()
		if temp_speed > 1.0:
			temp_speed = 1.0; _temp_speed_t = 0.0   # 只清加速（减速归净化）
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
		if temp_speed < 1.0:
			temp_speed = 1.0; _temp_speed_t = 0.0   # 只清减速（加速归驱散）
	_request_redraw()


## 宋江 R 的定向解控：只清说明中承诺的四项，不顺带移除缴械、易伤、嘲讽、致盲等其他减益。
func cleanse_command_control() -> void:
	_stun_t = 0.0
	_root_t = 0.0
	_silence_t = 0.0
	if temp_speed < 1.0:
		temp_speed = 1.0
		_temp_speed_t = 0.0
	_request_redraw()


## 嘲讽(taunt)：dur 秒内被迫攻击 src（无视原目标/玩家指令/AI 大脑）。优先级低于眩晕。
func apply_taunt(src: Unit, dur: float) -> void:
	_taunt_t = maxf(_taunt_t, dur)
	_taunt_src = src
	if src != null and is_instance_valid(src):
		order_attack(src)   # 立刻转火
		_chase_intent = CHASE_FORCED
	_request_redraw()


## 易伤：dur 秒内受到的伤害放大 (1+amp) 倍（取较强者）。樊瑞 W·摄魂咒。
func apply_dmg_amp(amp: float, dur: float) -> void:
	_dmg_amp = maxf(_dmg_amp, amp)
	_dmg_amp_t = maxf(_dmg_amp_t, dur)
	_request_redraw()


## 攻速狂暴：临时攻速倍率（>1 出手更快），取较大者。
func apply_atkspeed(mult: float, dur: float) -> void:
	temp_atkspeed = maxf(temp_atkspeed, mult)
	_temp_atkspeed_t = maxf(_temp_atkspeed_t, dur)
	_buff_glow = 0.6


## 攻速减益独立于增益池：黑雨中即使身上有义旗/狂攻，也会在最终出手速度上正确相乘。
func apply_attack_speed_slow(mult: float, dur: float) -> void:
	_attack_speed_slow = minf(_attack_speed_slow, clampf(mult, 0.1, 1.0))
	_attack_speed_slow_t = maxf(_attack_speed_slow_t, dur)
	_buff_glow = maxf(_buff_glow, 0.35)


## 区域攻速光环：同一来源刷新，多来源取最高倍率；高阶旗到期后自动降到仍生效的低阶旗。
## 与普通限时攻速分池，离开义旗后可恢复原有技能攻速，而不会把旗倍率拖长到普通 buff 的时长。
func apply_aura_atkspeed(mult: float, dur: float, source_id: int) -> void:
	var boosted := maxf(1.0, mult)
	if boosted <= 1.0 or dur <= 0.0:
		return
	_aura_atkspeed_sources[source_id] = {"mult": boosted, "t": dur}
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

func _draw_cast_glow() -> void:
	if key in ["shi_en", "ruan_xiaoqi", "liu_tang", "ruan_xiaowu"]: return   # 枪棒蓄势只播身体动作，不画法术蓄光。
	var w := clampf(1.0 - _cast_t / _cast_dur, 0.0, 1.0)   # 0→1 蓄能进度
	var head := Vector2(0.0, -radius * 1.7)
	var c := _cast_color
	var pulse := 0.65 + 0.35 * sin(w * TAU * 3.0)
	draw_circle(head, radius * (0.26 + 0.40 * w), Color(c.r, c.g, c.b, 0.26 * w))   # 外晕
	draw_circle(head, radius * (0.12 + 0.18 * w), Color(1.0, 1.0, 1.0, 0.55 * w * pulse))  # 亮核
	var rr := radius * (1.55 - 1.15 * w)                    # 收束环：由外向内汇聚
	draw_arc(head, rr, 0.0, TAU, 28, Color(c.r, c.g, c.b, 0.5 * w), 2.0)
	for i in range(5):                                      # 上升能量丝
		var ph := fposmod(w * 1.4 + float(i) * 0.2, 1.0)
		var a := float(i) / 5.0 * TAU
		var p := Vector2(cos(a) * radius * 0.7 * (1.0 - ph), -radius * 0.2 - radius * 1.7 * ph)
		draw_circle(p, 2.2 * (1.0 - ph), Color(c.r, c.g, c.b, 0.55 * w * (1.0 - ph)))


## 施法抬手：开始一段蓄势（dur 秒），期间播放抬手姿+蓄能辉光；归零后由 battle 触发技能结算。
func begin_cast_windup(dur: float, col: Color, preserve_queue := false) -> void:
	# 新施法替换当前命令；同一走近动作转抬手则保留期间追加的后续队列。
	clear_mission_order_intent()
	if not preserve_queue:
		_queue.clear()
	_patrolling = false
	_target = null
	_resume_amove = false
	_chase_intent = CHASE_AUTO
	_group_cap = 0.0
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


## 直立精灵绘制 + 全部程序化动画（行走步态、待机呼吸、攻击突刺·劈砍、死亡倒地）
func _draw_sprite_animated(tex: Texture2D, tint: Color, death_f: float, ship_art: Dictionary = {}) -> void:
	if story_assistance_hidden(): return
	var s := radius * 3.7 * visual_scale
	var off := Vector2.ZERO
	var ang := 0.0
	var sx_scale := 1.0
	var sy := 1.0
	var frame := tex
	_frame_directional = false

	if movement_profile == "water" and setup_def.has("campaign_object"):
		if ship_art.is_empty():
			ship_art = Art.campaign_object_art(String(setup_def.campaign_object), String(get_meta("ship_state", "default")), animation_direction)
		var ship_frame: Texture2D = ship_art.texture
		if ship_frame != null: frame = ship_frame
		_frame_directional = ship_art.directional
		off.y = sin(_idle_t * 1.4) * 1.2 if story_outcome == "" else 0.0
	elif story_outcome != "":
		var down: Array = _story_animation_frames()
		if not down.is_empty():
			frame = down[-1]
		elif story_outcome == "unconscious":
			frame = _rest_frame(tex)
			ang = 1.42
			off.y = radius * 0.4
		else:
			frame = _rest_frame(tex)
			sy = 0.70
			off.y = radius * 0.15
	elif _dying:
		var df: Array = Art.unit_anim_frames(_anim_key(), "death", animation_direction, visual_art_variant())
		if not df.is_empty():
			_frame_directional = Art.unit_anim_uses_directional_source(_anim_key(), "death", animation_direction, visual_art_variant())
			# 真·死亡逐帧：按死亡进度播一遍、末帧定格在地；后 30% 才淡出（先看清倒地、再消失），不叠程序化倾倒
			_real_frames = true
			frame = df[mini(int(death_f * df.size()), df.size() - 1)]
			tint = Color(tint.r, tint.g, tint.b, 1.0 - clampf((death_f - 0.7) / 0.3, 0.0, 1.0))
		else:
			frame = _rest_frame(tex)               # 无死亡帧：退回程序化倒地（同一套美术，避免跳变）
			ang = _death_lean * death_f * 1.5      # 朝倒地方向旋转 ~86°
			off.y = death_f * radius * 0.55
			off.x += _death_lean * death_f * radius * 0.22
			sy = 1.0 - 0.18 * death_f
			tint = Color(tint.r, tint.g, tint.b, 1.0 - death_f)
	else:
		frame = _anim_frame_for_state(tex)
		# 有真·逐帧（腿部动作已画进帧里）时压低程序化次级运动，避免叠加抖动
		var fdamp := 0.28 if _real_frames else 1.0
		var fwd := -1.0 if face_left else 1.0                # 屏幕前进方向符号
		var gallop := 1.6 if is_cavalry else 1.0
		var mb := _move_blend
		# —— 步态：一个步幅 = 2π，含两次触地（cos(2θ)）——
		var stride_cos := cos(_anim_t * 2.0)
		var stride_sin := sin(_anim_t)
		var plant := (stride_cos + 1.0) * 0.5        # 1=触地吃重 0=腾空过渡
		var bodydown := stride_cos * 2.2 * gallop * mb * fdamp
		if is_cavalry:
			bodydown += -absf(stride_sin) * 1.6 * mb       # 奔马腾空上扬
		off.y = bodydown
		var breath := sin(_idle_t * 2.2) * 0.02 * (1.0 - mb) # 待机呼吸
		# 触地压缩 / 腾空拉伸（squash & stretch）
		var sq := (plant - 0.45) * mb * fdamp
		sy = (1.0 - sq * 0.16) + breath
		sx_scale *= (1.0 + sq * 0.11)
		# 重心左右换步 + 躯干侧倾（每步幅一次）
		off.x += stride_sin * 1.7 * gallop * mb * fdamp
		ang += stride_sin * 0.06 * mb * fdamp
		# 行进前倾（即便用逐帧也保留，体现冲势）
		ang += fwd * (0.045 + 0.05 * (gallop - 1.0)) * mb
		off.x += fwd * 1.4 * mb
		if is_cavalry and mb > 0.01:                         # 奔马前后涌动
			off.x += fwd * sin(_anim_t * 0.5) * 2.0 * mb
		off += _flinch                                        # 受击退缩
		if _lunge > 0.0:                                      # 武器化挥击
			# 本批完整四向攻击已经画入身体和武器运动，禁止再移动/旋转整张图。
			# 其他旧逐帧仍保留原有 25% 次级运动，程序图继续使用完整运动。
			var swdamp := _programmatic_swing_scale()
			if swdamp != 0.0:
				off += _swing_offset() * swdamp
				ang += _swing_rot() * swdamp
		# Authored catapult wheels and lever already carry all motion. A rigid
		# timber chassis must not inherit infantry breathing, gait or bow lean.
		if _authored_catapult_chassis_active():
			off = Vector2.ZERO
			ang = 0.0
			sx_scale = 1.0
			sy = 1.0
		if _cast_t > 0.0:                                     # 施法抬手：起身后仰蓄势，结算瞬间回落=「放招」
			var lift := 1.0 - _cast_t / _cast_dur             # 0→1
			lift = lift * lift * (3.0 - 2.0 * lift)           # smoothstep
			var k := 0.35 if _real_frames else 1.0            # 已有攻击帧表演时压低程序化抬身，避免叠加
			off.y -= 8.0 * lift * k                           # 抬身
			ang += fwd * -0.16 * lift * k                      # 略后仰
			sy += 0.07 * lift * k                              # 上扬拉伸

	var pushing := _campaign_tribute_push_active()
	var push_frame := pushing and not _campaign_tribute_push_state().is_empty()
	if push_frame:
		# Authored legs already move; a wheeled cart must not squash or bob.
		off = Vector2.ZERO
		ang = 0.0
		sx_scale = 1.0
		sy = 1.0
	var sx := (-1.0 if face_left and not _frame_directional else 1.0) * sx_scale
	if story_assistance_active():
		# The pair atlas is anchored between both feet. Keep both real units selectable.
		off = map.project((position+story_assist_partner.position)*0.5)-map.project(position)
		ang = 0.0
		sx = 1.0
		sy = 1.0
	var body_transform := GameMap.ISO_INV * Transform2D(ang, Vector2(sx, sy), 0.0, off)
	var separate_tribute := pushing and (not push_frame or _campaign_tribute_layered_frame(frame))
	if separate_tribute and animation_direction in ["ne", "nw"]:
		_draw_parked_tribute_cart(s, tint)
	draw_set_transform_matrix(body_transform)
	# A fallen rider beside its horse can exceed the standing frame's square.
	# Keep the authored body scale while retaining the same physical ground pivot.
	var drawn_size := s * _frame_draw_scale(frame)
	var srect := Rect2(-drawn_size * 0.5, -drawn_size * 0.82, drawn_size, drawn_size)
	# Art may attach a QA-approved per-frame compensation in native texture
	# pixels. Apply it only to the painted rectangle: physics, selection and the
	# unit's logical position remain unchanged. Unknown/legacy frames use zero.
	srect.position += _frame_draw_offset(frame, drawn_size)
	# 暗色描边：四方各偏移画成半透黑剪影，叠出轮廓 → 单位从草地/背景里清晰跳出（提升可读性）
	if not _dying and not _ultra_mass_visuals():
		var ow := 1.7
		var ocol := Color(0.05, 0.04, 0.03, 0.5)
		if _mass_visuals():
			draw_texture_rect(frame, Rect2(srect.position + Vector2(ow, ow), srect.size), false, Color(0.05, 0.04, 0.03, 0.42))
		else:
			draw_texture_rect(frame, Rect2(srect.position + Vector2(ow, 0), srect.size), false, ocol)
			draw_texture_rect(frame, Rect2(srect.position + Vector2(-ow, 0), srect.size), false, ocol)
			draw_texture_rect(frame, Rect2(srect.position + Vector2(0, ow), srect.size), false, ocol)
			draw_texture_rect(frame, Rect2(srect.position + Vector2(0, -ow), srect.size), false, ocol)
	draw_texture_rect(frame, srect, false, tint)
	if movement_profile == "water":
		_draw_ship_flag(s, tint)
	# 肩挑姿态已经画入两桶；只有精确动作缺失时才保留旧物件回退，避免四只桶。
	var wine_overlay := bool(get_meta("carrying_wine", false)) and _campaign_wine_carry_state().is_empty()
	if separate_tribute and animation_direction in ["se", "sw"]:
		_draw_parked_tribute_cart(s, tint)
		draw_set_transform_matrix(body_transform)
	var carried_key := "tribute_load" if not pushing and has_meta("carrying_tribute") else ("wine_buckets" if wine_overlay else "")
	if carried_key != "":
		# 黄泥冈任务物件走关卡隔离路由；源图缺失时保留原有 CampaignArt。
		var carried := _campaign_carried_texture(carried_key)
		if carried != null:
			var carried_rect:=Rect2(-s*0.45,-s*0.44,s*0.95,s*0.70)
			if carried_key=="tribute_load" and _active_campaign_level_id()=="level1" and setup_def.has("campaign_tribute_object"):
				# The new square source places its pole at shoulder height and keeps
				# its original proportions; the parcels hang above the carrier's feet.
				carried_rect=Rect2(-s*0.425,-s*0.72,s*0.85,s*0.85)
			draw_texture_rect(carried,carried_rect,false,tint)
	if not _dying and _lunge > 0.0 and _should_draw_programmatic_swing_fx():
		_draw_swing_fx()
	draw_set_transform_matrix(GameMap.ISO_INV)
	if not _dying and _cast_t > 0.0:
		_draw_cast_glow()


func _draw_parked_tribute_cart(body_size: float, tint: Color) -> void:
	if TributeCartWheel.enabled(self):
		TributeCartWheel.draw_cart(self, body_size, tint)
		return
	var frames: Array = Art.unit_anim_frames(key, "parked_cart", animation_direction, art_variant)
	if frames.is_empty(): return
	var cart: Texture2D = frames[0]
	var size := body_size * _frame_draw_scale(cart)
	var rect := Rect2(-size * 0.5, -size * 0.82, size, size)
	rect.position += _frame_draw_offset(cart, size)
	# The cart stays on the ground while the actor recoils or swings a weapon.
	draw_set_transform_matrix(GameMap.ISO_INV)
	draw_texture_rect(cart, rect, false, Color(1.0, 1.0, 1.0, tint.a))


func _campaign_carried_texture(carried_key: String) -> Texture2D:
	# The current Huangnigang chapter explicitly opts into a native-alpha sprite.
	# Other chapters and ordinary units keep their existing scoped/default art.
	if carried_key=="tribute_load" and _active_campaign_level_id()=="level1":
		var replacement := String(setup_def.get("campaign_tribute_object",""))
		if not replacement.is_empty():
			var texture := Art.campaign_object_texture(replacement)
			if texture!=null: return texture
	var texture := CampaignEnvironmentArt.object(_active_campaign_level_id(),carried_key)
	return texture if texture!=null else Art.campaign_object_texture(carried_key)


## 动态旗文须同时命中单位、物件和需要时的剧情 context；普通船和冒用 object key 的单位均为空。
func _campaign_flag_object_key() -> String:
	return String(_campaign_flag_route().get("object_key", ""))


func _draw_ship_flag(s: float, tint: Color) -> void:
	var flag_route := _campaign_flag_route(true)
	if not flag_route.is_empty():
		var flag_object := String(flag_route.get("object_key", ""))
		CampaignFlagOverlay.draw_dynamic_unit(self, key, flag_object, String(get_meta("campaign_flag_context", "")),
			String(get_meta("ship_state", "default")), animation_direction, s,
			Art.campaign_object_has_exact_directional_source(flag_object, String(get_meta("ship_state", "default")), animation_direction), tint.a)


func _campaign_flag_route(for_render := false) -> Dictionary:
	if movement_profile != "water" or not setup_def.has("campaign_object"):
		return {}
	var object_key := String(setup_def.campaign_object)
	var context := String(get_meta("campaign_flag_context", ""))
	var route := CampaignArt.dynamic_flag_route(key, object_key, context)
	if route.is_empty():
		return {}
	var state := String(get_meta("ship_state", "default"))
	if bool(route.get("require_exact_directional_art", false)) \
			and not Art.campaign_object_has_exact_directional_source(object_key, state, animation_direction):
		return {}
	if for_render and not _frame_directional:
		return {}
	return route


## Use the same exact selection for the real draw and story-pose QA. A captured
## actor keeps its living outcome; other outcomes and costumes keep their down route.
func _story_animation_frames() -> Array:
	if story_outcome == "captured":
		var captive: Array = Art.unit_captured_frames(_anim_key(), animation_direction, visual_art_variant())
		if not captive.is_empty():
			_frame_directional = true
			return captive
	var down: Array = Art.unit_anim_frames(_anim_key(), "down", animation_direction, visual_art_variant())
	_frame_directional = Art.unit_anim_uses_directional_source(_anim_key(), "down", animation_direction, visual_art_variant())
	return down


func _frame_draw_scale(frame: Texture2D) -> float:
	if frame == null: return 1.0
	var scale_meta: Variant = frame.get_meta("draw_scale", 1.0)
	if not (scale_meta is float or scale_meta is int): return 1.0
	var value := float(scale_meta)
	return value if is_finite(value) and value >= 0.25 and value <= 4.0 else 1.0


func _frame_draw_offset(frame: Texture2D, drawn_size: float) -> Vector2:
	if frame == null or frame.get_height() <= 0:
		return Vector2.ZERO
	var offset_meta: Variant = frame.get_meta("draw_offset_px", Vector2.ZERO)
	if not offset_meta is Vector2:
		return Vector2.ZERO
	return (offset_meta as Vector2) * (drawn_size / float(frame.get_height()))


## Only the currently promoted four-direction batch owns its complete attack
## silhouette. Scope this narrowly so legacy/campaign-variant animations keep
## their established secondary motion and effects.
func _authored_direction4_attack_active() -> bool:
	return _lunge > 0.0 and _real_frames and _frame_directional \
		and (art_variant.is_empty() or (key in ["ruan_xiaoqi", "liu_tang", "ruan_xiaowu", "ruan_xiaoer", "chao_gai", "wu_yong", "gongsun_sheng"] and art_variant == "hn_" + key)) and (AUTHORED_DIRECTION4_ATTACK_KEYS.has(key) or (key == "gongsun_sheng" and art_variant == "hn_gongsun_sheng"))


func _authored_catapult_chassis_active() -> bool:
	return key == "siege_cata" and art_variant.is_empty() and _real_frames and _frame_directional


func _programmatic_swing_scale() -> float:
	if _authored_direction4_attack_active():
		return 0.0
	return 0.25 if _real_frames else 1.0


func _should_draw_programmatic_swing_fx() -> bool:
	if visual_art_variant() == CampaignArt.SHI_EN_RECOVERY_VARIANT: return false
	# His canonical body punches bare-handed. The ordinary range-based weapon
	# inference must not paint a spear trail over it; keep hit timing unchanged.
	if key == "jiang_menshen" and art_variant.is_empty(): return false
	return not _authored_direction4_attack_active()


## 挥击位移（直立空间）：按武器类型给不同的起手—出招曲线
func _swing_offset() -> Vector2:
	var sd := _screen_dir(_lunge_dir)
	var ph := 1.0 - _lunge
	var thrust := sin(clampf((ph - 0.15) / 0.6, 0.0, 1.0) * PI)   # 出招主推力 0→1→0
	var anticip := clampf((0.2 - ph) / 0.2, 0.0, 1.0)            # 起手预备 1→0
	match _swing_kind:
		WK.SPEAR:
			return sd * (15.0 * thrust - 2.0 * anticip)
		WK.AXE:
			return sd * (10.0 * thrust - 7.0 * anticip) + Vector2(0.0, -9.0 * anticip + 4.0 * thrust)
		WK.IRON_STAFF:
			return sd * (9.0 * thrust - 6.0 * anticip) + Vector2(0.0, -6.0 * anticip + 3.0 * thrust)
		WK.BOW:
			return sd * (-5.0 * (anticip + thrust * 0.4))         # 张弓后拉
		_:
			return sd * (11.0 * thrust - 4.0 * anticip)           # 劈砍
	return Vector2.ZERO


func _swing_rot() -> float:
	var ph := 1.0 - _lunge
	var thrust := sin(clampf((ph - 0.15) / 0.6, 0.0, 1.0) * PI)
	var dir := -1.0 if face_left else 1.0
	match _swing_kind:
		WK.AXE:
			return dir * 0.30 * thrust
		WK.IRON_STAFF:
			return dir * 0.24 * thrust
		WK.SWORD:
			return dir * 0.18 * thrust
		_:
			return 0.0


## 挥击特效：刀光/斧光弧 / 枪刺线（弓无近战特效，箭矢本身即特效）
func _draw_swing_fx() -> void:
	var dir := -1.0 if face_left else 1.0
	var ph := 1.0 - _lunge
	match _swing_kind:
		WK.SWORD, WK.AXE:
			if _lunge > 0.05 and _lunge < 0.65:
				var a := clampf(sin(ph * PI), 0.0, 1.0)
				var rad := radius * (1.55 if _swing_kind == WK.AXE else 1.3)
				var base := 0.0 if dir > 0.0 else PI
				var spread := 1.25 if _swing_kind == WK.AXE else 1.0
				draw_arc(Vector2(dir * radius * 1.3, -radius * 1.3), rad, base - spread, base + spread, 18,
					Color(1, 1, 1, a * 0.85), 4.0 if _swing_kind == WK.AXE else 3.0)
		WK.IRON_STAFF:
			if _lunge > 0.05 and _lunge < 0.70:
				var a := clampf(sin(ph * PI), 0.0, 1.0)
				var center := Vector2(dir * radius * 0.7, -radius * 1.15)
				var base := 0.0 if dir > 0.0 else PI
				draw_arc(center, radius * 1.5, base - 1.12, base + 1.12, 20,
					Color(0.82, 0.70, 0.36, a * 0.68), 3.5)
				var staff_dir := Vector2(cos(base + dir * (ph - 0.5) * 1.4), sin(base + dir * (ph - 0.5) * 1.4))
				var tail := center - staff_dir * radius * 0.75
				var head := center + staff_dir * radius * 0.95
				draw_line(tail, head, Color(0.10, 0.11, 0.12, a * 0.8), 6.5)
				draw_line(tail, head, Color(0.58, 0.62, 0.64, a * 0.82), 3.0)
				draw_circle(tail, 3.5, Color(0.76, 0.65, 0.32, a * 0.85))
				draw_circle(head, 4.0, Color(0.76, 0.65, 0.32, a * 0.85))
		WK.SPEAR:
			if _lunge > 0.1 and _lunge < 0.7:
				var a := sin(ph * PI)
				var sd := _screen_dir(_lunge_dir)
				draw_line(Vector2(0.0, -radius * 0.9), Vector2(sd.x * radius * 2.6, -radius * 0.9 + sd.y * radius * 0.9),
					Color(0.92, 0.96, 1.0, a * 0.7), 2.5)


## Derived chapter appearance; the persisted variant and gameplay roles stay intact.
func visual_art_variant() -> String:
	if not art_variant.is_empty(): return art_variant
	if key == "gongsun_sheng" and is_instance_valid(battle) and is_instance_valid(battle.level) \
			and battle.level.get_script().resource_path in ["res://scripts/levels/level5_gao_rts.gd", "res://scripts/levels/level5_liangshan.gd"]:
		return Art.GONGSUN_LATER_VARIANT
	if key == "shi_en" and is_noncombat and faction == FACTION_LIANG \
			and is_instance_valid(battle) and is_instance_valid(battle.level):
		var chapter: String = battle.level.get_script().resource_path
		if chapter in ["res://scripts/levels/level7_kuaihuolin.gd", "res://scripts/levels/level7_kuaihuolin_short.gd"] \
				and battle.level.shi == self:
			return CampaignArt.SHI_EN_RECOVERY_VARIANT
	if not is_noncombat or is_hero or is_captive or faction != FACTION_LIANG \
			or not CampaignArt.NATIVE_WOUNDED_FAMILIES.has(key): return art_variant
	if not is_instance_valid(battle) or not is_instance_valid(battle.level): return art_variant
	if battle.level.get_script().resource_path != "res://scripts/levels/level3_zhujiazhuang_rts.gd": return art_variant
	# Only the chapter's actual seven actors qualify. Derive after restore from
	# persisted role flags, preserving the empty-variant legacy save contract.
	return "zhu_wounded_" + key if battle.level.prisoners.has(self) else art_variant

## 花荣拔刀近战时切到对应美术key（无素材则回退原key）。
func _anim_key() -> String:
	if melee_mode and can_melee_switch and not Art.unit_anim_frames(key + "_melee", "walk", animation_direction, visual_art_variant()).is_empty():
		return key + "_melee"
	return key


## 仅黄泥冈已取得纲担的七名推车者使用推车动作。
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


## Only the exact opt-in owner and its registered actor atlas can request its loaded cart.
## Ordinary/foreign/unloaded/terminal bodies must not duplicate that object.
func _campaign_tribute_layered_frame(frame: Texture2D) -> bool:
	if not _campaign_tribute_push_active() or not CampaignArt.NATIVE_TRIBUTE_LAYERED_FAMILIES.has(key) or art_variant != "hn_" + key: return false
	if not frame is AtlasTexture: return false
	var atlas_frame := frame as AtlasTexture
	if atlas_frame.atlas == null: return false
	var independent: Variant = atlas_frame.get_meta("independent_cart", false)
	return independent is bool and independent and atlas_frame.atlas.resource_path.begins_with("res://assets/characters/" + String(CampaignArt.NATIVE_TRIBUTE_LAYERED_FAMILIES[key]) + "/")


func _campaign_tribute_push_state() -> String:
	if not _campaign_tribute_push_active() or _lunge > 0.0 or _cast_t > 0.0 \
		or _shi_en_hurt_t > 0.0 or _flinch.length_squared() > 1.0:
		return ""
	var state := "push_walk" if _move_blend > 0.3 else "push_idle"
	return state if Art.campaign_variant_has_animation(art_variant, state, animation_direction) else ""


func _campaign_tribute_label_y(fallback_y: float) -> float:
	if not _campaign_tribute_push_active(): return fallback_y
	var label_frame: Texture2D
	if not _campaign_tribute_push_state().is_empty():
		label_frame = _anim_frame_for_state(null)
	else:
		var parked: Array = Art.unit_anim_frames(key, "parked_cart", animation_direction, art_variant)
		if not parked.is_empty(): label_frame = parked[0]
	if label_frame == null or not label_frame.has_meta("visible_top"): return fallback_y
	var size := radius * 3.7 * visual_scale * _frame_draw_scale(label_frame)
	var label_y := minf(fallback_y, size * (float(label_frame.get_meta("visible_top")) - 0.82) \
		+ _frame_draw_offset(label_frame, size).y - 8.0)
	if _campaign_tribute_layered_frame(label_frame):
		var cart_frames: Array = Art.unit_anim_frames(key, "parked_cart", animation_direction, art_variant)
		if not cart_frames.is_empty() and cart_frames[0].has_meta("visible_top"):
			var cart: Texture2D = cart_frames[0]
			var cart_size := radius * 3.7 * visual_scale * _frame_draw_scale(cart)
			label_y = minf(label_y, cart_size * (float(cart.get_meta("visible_top")) - 0.82) \
				+ _frame_draw_offset(cart, cart_size).y - 8.0)
	return label_y


## 白胜挑酒时须命中专属动作，普通待机不能替代。
func _campaign_wine_carry_state() -> String:
	if key != "bai_sheng" or art_variant != "hn_bai_sheng" or not bool(get_meta("carrying_wine", false)) or _dying or story_outcome != "":
		return ""
	var state := "carry_walk" if _move_blend > 0.3 else "carry_idle"
	return state if Art.campaign_variant_has_animation(art_variant, state, animation_direction) else ""


## 逐帧动画接口：若 assets/anim/<key>_<state>.png 存在则播放帧，否则返回单张立绘。
## 帧数任意：attack 随挥击进度播一遍，walk 按步幅相位均匀映射整条带，idle 缓慢循环。
func _anim_frame_for_state(fallback: Texture2D) -> Texture2D:
	var variant := visual_art_variant()
	_frame_directional = false
	if story_assist_partner != null and story_assistance_active():
		var assisted: Array = Art.unit_anim_frames(key,"assisted",animation_direction,variant)
		if not assisted.is_empty():
			_real_frames = true
			_frame_directional = Art.unit_anim_uses_directional_source(key, "assisted", animation_direction, variant)
			var phase := fposmod(_anim_t,TAU)/TAU if _move_blend>0.3 else 0.0
			return assisted[int(phase*assisted.size())%assisted.size()]
	var push_state := _campaign_tribute_push_state() if not art_variant.is_empty() else ""
	if not push_state.is_empty():
		var push_frames: Array = Art.unit_anim_frames(key, push_state, animation_direction, art_variant)
		if not push_frames.is_empty():
			_real_frames = true
			_frame_directional = Art.unit_anim_uses_directional_source(key, push_state, animation_direction, art_variant)
			var push_phase := fposmod(_anim_t, TAU) / TAU if _move_blend > 0.3 else 0.0
			return push_frames[int(push_phase * push_frames.size()) % push_frames.size()]
	var carry_state := _campaign_wine_carry_state() if key == "bai_sheng" else ""
	if not carry_state.is_empty():
		var carried_frames: Array = Art.unit_anim_frames(key, carry_state, animation_direction, variant)
		if not carried_frames.is_empty():
			_real_frames = true
			_frame_directional = Art.unit_anim_uses_directional_source(key, carry_state, animation_direction, variant)
			var carry_phase := fposmod(_anim_t, TAU) / TAU if _move_blend > 0.3 else 0.0
			return carried_frames[int(carry_phase * carried_frames.size()) % carried_frames.size()]
	var pose := String(get_meta("story_pose", ""))
	if pose == "intercept":
		var intercept: Array = Art.unit_anim_frames(key, "intercept", animation_direction, variant)
		if not intercept.is_empty():
			_frame_directional = Art.unit_anim_uses_directional_source(key, "intercept", animation_direction, variant)
			return intercept[0]
	if (pose == "windup" or pose == "rush_windup") \
			and art_variant == "jiang_menshen_fists":
		var windup: Array = Art.unit_anim_frames(key, "attack", animation_direction, variant)
		if not windup.is_empty():
			_frame_directional = Art.unit_anim_uses_directional_source(key, "attack", animation_direction, variant)
			return windup[0]
	var ak := _anim_key()
	if _cast_t > 0.0 and art_variant.is_empty() and key in ["ruan_xiaoqi", "liu_tang", "ruan_xiaowu"]:
		var ready: Array = Art.unit_anim_frames(ak, "attack", animation_direction, "")
		if not ready.is_empty():
			_real_frames = true
			_frame_directional = Art.unit_anim_uses_directional_source(ak, "attack", animation_direction, "")
			return ready[0]
	if _shi_en_hurt_t > 0.0 and ((key in ["shi_en", "zhang_tuanlian", "ruan_xiaoqi", "liu_tang", "ruan_xiaowu", "gongsun_sheng"] and art_variant.is_empty()) or (key in ["ruan_xiaoqi", "liu_tang", "ruan_xiaowu", "ruan_xiaoer", "chao_gai", "wu_yong", "gongsun_sheng"] and art_variant == "hn_" + key)):
		var recoil: Array = Art.unit_anim_frames(ak, "hurt", animation_direction, variant)
		if not recoil.is_empty():
			_real_frames = true
			_frame_directional = Art.unit_anim_uses_directional_source(ak, "hurt", animation_direction, variant)
			var phase := clampf(1.0 - _shi_en_hurt_t / SHI_EN_HURT_DUR, 0.0, 0.999)
			return recoil[int(phase * recoil.size())]
	if _flinch.length_squared() > 1.0:
		var hurt: Array = Art.unit_anim_frames(ak, "hurt", animation_direction, variant)
		if not hurt.is_empty():
			_frame_directional = Art.unit_anim_uses_directional_source(ak, "hurt", animation_direction, variant)
			return hurt[0]
	# 出招优先：若有 attack 帧带就同步挥击进度播放
	if _lunge > 0.0:
		# 采矿/采集时：优先用专属「采矿」帧带（如喽啰挥锄凿地），无则退回攻击帧
		if _state == ST_GATHER:
			var gf: Array = Art.unit_anim_frames(ak, "gather", animation_direction, variant)
			if not gf.is_empty():
				_real_frames = true
				_frame_directional = Art.unit_anim_uses_directional_source(ak, "gather", animation_direction, variant)
				var gph := clampf(1.0 - _lunge, 0.0, 0.999)
				return gf[int(gph * gf.size()) % gf.size()]
		var af: Array = Art.unit_anim_frames(ak, "attack", animation_direction, variant)
		if not af.is_empty():
			_real_frames = true
			_frame_directional = Art.unit_anim_uses_directional_source(ak, "attack", animation_direction, variant)
			var ph := clampf(1.0 - _lunge, 0.0, 0.999)       # 0→1 一遍挥击
			return af[int(ph * af.size()) % af.size()]
	# 施法抬手：借用攻击帧带做「抬手蓄势」姿（不结算伤害），停在挥击中段=举起待发
	if _cast_t > 0.0:
		var ac: Array = Art.unit_anim_frames(ak, "attack", animation_direction, variant)
		if not ac.is_empty():
			_real_frames = true
			_frame_directional = Art.unit_anim_uses_directional_source(ak, "attack", animation_direction, variant)
			var cph := clampf(1.0 - _cast_t / _cast_dur, 0.0, 1.0) * 0.55   # 只播到挥击中段
			return ac[int(cph * ac.size()) % ac.size()]
	var moving := _move_blend > 0.3
	var state := "walk" if moving else "idle"
	var frames: Array = Art.unit_anim_frames(ak, state, animation_direction, variant)
	if frames.is_empty() and not moving:
		# 无专门 idle 帧时，用走循环里「双腿并拢」的过渡帧当静止姿，
		# 确保静止与行走是同一套美术（否则会和旧静态图集立绘的大小/画风对不上 → 起停跳变）
		var rf := _rest_frame(fallback)
		_real_frames = rf != fallback
		return rf
	if frames.is_empty():
		_real_frames = false
		_frame_directional = false
		return fallback
	_real_frames = true
	_frame_directional = Art.unit_anim_uses_directional_source(ak, state, animation_direction, variant)
	var n := frames.size()
	var t := (fposmod(_anim_t, TAU) / TAU) if moving else (fposmod(_idle_t * 1.4, TAU) / TAU)
	return frames[int(t * n) % n]


## 静止姿：有走循环帧时取「双腿并拢」过渡帧（idle/死亡共用，保证全程一套美术），否则退回静态立绘
func _rest_frame(fallback: Texture2D) -> Texture2D:
	var wf: Array = Art.unit_anim_frames(_anim_key(), "walk", animation_direction, visual_art_variant())
	if not wf.is_empty():
		_frame_directional = Art.unit_anim_uses_directional_source(_anim_key(), "walk", animation_direction, visual_art_variant())
		return wf[1 % wf.size()]
	_frame_directional = false
	return fallback


func _building_shadow_texture(visible_texture: Texture2D, scoped_texture: Texture2D) -> Texture2D:
	# Gate feet describe the displayed variant. Falling back to the old atlas
	# here would cast a different silhouette through the new source anchors.
	if preload("res://scripts/campaign_gate_visual.gd").enabled(self) and not art_variant.is_empty() and visible_texture!=null:
		return visible_texture
	if scoped_texture!=null: return scoped_texture
	var texture: Texture2D=Art.building_texture(key)
	return texture if texture!=null else Art.terrain_texture(key)


func _draw() -> void:
	# Most mobile actors never carry a routed environment texture. Still let
	# the resolver clear old calibration metadata after a route is removed.
	var scoped_environment_tex: Texture2D
	if key == "treasure_cart" or has_meta("campaign_environment_route") \
			or has_meta("campaign_environment_foot") or has_meta("campaign_environment_visible_top"):
		scoped_environment_tex = _campaign_environment_texture()
	var local_shadow := (is_building or is_resource) and not bool(get_meta("campaign_environment_static_visual", false))
	# Buildings resolve their body art in _draw_building. Only the gate's special
	# shadow can need the animated Unit texture instead of the building atlas.
	var gate_unit_shadow := local_shadow and is_building and scoped_environment_tex == null \
		and not art_variant.is_empty() and preload("res://scripts/campaign_gate_visual.gd").enabled(self)
	var variant := visual_art_variant() if not is_building or gate_unit_shadow else ""
	var tex := scoped_environment_tex
	var ship_art: Dictionary
	if not is_building or gate_unit_shadow:
		if setup_def.has("campaign_object"):
			var object_key := String(setup_def.campaign_object)
			var state := String(get_meta("ship_state", "default"))
			if movement_profile == "water" and not is_building:
				ship_art = Art.campaign_object_art(object_key, state, animation_direction)
				if tex == null:
					tex = ship_art.texture
			elif tex == null:
				tex = Art.campaign_object_texture(object_key, state, animation_direction)
		if tex == null:
			tex = Art.unit_texture(key, variant, animation_direction)

	if story_outcome in ["embarked", "retreated"]:
		return
	var death_f := clampf(_death_t / DEATH_DUR, 0.0, 1.0) if _dying else 0.0
	# 普通单位和英雄已由 WorldShadowBatch 统一提交两次 MultiMesh 绘制；
	# 只让建筑/资源保留逐节点的纹理轮廓投影。这样兵海不会再为每个 Unit
	# 追加 CanvasItem 阴影命令，同时仍保持每个活动单位的接触影与右下投影。
	# A static campaign building can delegate its bitmap and single shared shadow
	# to the map scenery layer while this Unit retains collision, health and text.
	# This is opt-in metadata; every ordinary building keeps the existing route.
	if local_shadow:
		var shadow_tex := tex
		if is_building:
			shadow_tex = _building_shadow_texture(tex,scoped_environment_tex)
		# `_draw_sprite_animated` caches the actual source direction; reusing it
		# avoids a second Art/ResourceLoader query for the remaining sparse route.
		if key != "tavern" or scoped_environment_tex == null:
			WorldShadow.draw_unit(self, death_f, shadow_tex, _frame_directional)
	if Settings.get("effects_quality") != "reduced":
		for d in _dust:
			var da: float = d.t / DUST_DUR
			draw_circle(Vector2(d.x, d.y), 2.5 + 5.0 * (1.0 - da), Color(0.62, 0.56, 0.45, da * 0.4))
	if _buff_glow > 0.0:
		draw_circle(Vector2.ZERO, radius + 7.0, Color(1.0, 0.85, 0.35, _buff_glow * 0.5))
	# 被动/自身增益的持续视觉（只在状态激活时画、粒子≤3，兵海友好）
	if _shield > 0.0 and not _dying:
		# 护盾泡：身体外一圈淡蓝半透椭圆 + 搏动高光弧（take_damage 先扣此盾）
		var shp := 0.55 + 0.45 * sin(_idle_t * 4.0)
		draw_circle(Vector2.ZERO, radius + 5.0, Color(0.45, 0.72, 1.0, 0.10 + 0.05 * shp))
		draw_arc(Vector2.ZERO, radius + 6.0, 0.0, TAU, 30, Color(0.6, 0.85, 1.0, 0.45 + 0.3 * shp), 2.0)
	if (temp_atk > 1.01 or temp_atk_add > 0.0) and not _dying and key != "liu_tang":
		# 临时攻击增益：手部金红辉光粒子（环绕搏动）
		var gp := _idle_t * 3.0
		for gi in range(3):
			var ga := gp + float(gi) * TAU / 3.0
			draw_circle(Vector2(cos(ga), sin(ga) * 0.6) * (radius * 0.95), 2.0, Color(1.0, 0.68, 0.24, 0.6))
	if maxf(temp_atkspeed, _aura_atkspeed) > 1.01 and not _dying and key != "liu_tang":
		# 临时攻速：身侧双手残影短线
		var asx := radius * 0.85
		var aso := sin(_idle_t * 14.0) * 3.0
		draw_line(Vector2(-asx, aso), Vector2(-asx - 6.0, aso), Color(0.8, 0.9, 1.0, 0.5), 1.6)
		draw_line(Vector2(asx, -aso), Vector2(asx + 6.0, -aso), Color(0.8, 0.9, 1.0, 0.5), 1.6)
	# 减速光环（公孙胜 E）：脚下青蓝色范围环
	if slow_aura_r > 0.0 and not _dying:
		var pulse := 0.5 + 0.5 * sin(_idle_t * 2.2)
		draw_arc(Vector2.ZERO, slow_aura_r, 0.0, TAU, 40, Color(0.5, 0.8, 1.0, 0.18 + 0.10 * pulse), 2.0)
		draw_circle(Vector2.ZERO, slow_aura_r, Color(0.4, 0.7, 1.0, 0.05))
	# 醉神·物理免疫（武松 R）：金色护体环
	if is_phys_immune() and not _dying:
		var sp := 0.6 + 0.4 * sin(_idle_t * 7.0)
		draw_arc(Vector2.ZERO, radius + 6.0, 0.0, TAU, 28, Color(1.0, 0.82, 0.3, 0.85 * sp), 3.0)
	# 易伤（樊瑞 W·摄魂咒）：脚下暗红咒环 + 体表裂纹红光 + 头顶下垂的摄魂符，标识「受伤大增」
	if _dmg_amp_t > 0.0 and not _dying:
		var ap := 0.5 + 0.5 * sin(_idle_t * 5.0)
		draw_arc(Vector2.ZERO, radius + 4.0, 0.0, TAU, 32, Color(0.9, 0.18, 0.32, 0.45 + 0.4 * ap), 2.4)
		draw_circle(Vector2(0, -radius * 0.45), radius * 0.55, Color(0.75, 0.1, 0.28, 0.16 * ap))
		for ai in range(3):   # 环上三点游走的摄魂火
			var aa := _idle_t * 1.6 + float(ai) * TAU / 3.0
			draw_circle(Vector2(cos(aa), sin(aa)) * (radius + 4.0), 2.2, Color(1.0, 0.5, 0.55, 0.5 + 0.4 * ap))
	if _root_t > 0.0 and not _dying:
		# 缠绕标记：脚下几束藤蔓弧线勾住，随时间轻摆
		if _mass_status_visuals():
			draw_circle(Vector2(0, 2), radius * 0.72, Color(0.3, 0.66, 0.22, 0.34))
		else:
			var rp := sin(_idle_t * 6.0) * 2.0
			for ri in range(4):
				var ra := float(ri) * TAU / 4.0 + 0.4
				var rc := Vector2(cos(ra), sin(ra)) * (radius * 0.8)
				draw_arc(rc + Vector2(0, 2), 5.0 + rp * 0.5, ra + PI * 0.7, ra + PI * 1.7, 8, Color(0.35, 0.72, 0.25, 0.85), 2.2)
			draw_arc(Vector2(0, 2), radius * 0.9, 0.0, TAU, 24, Color(0.3, 0.6, 0.2, 0.5), 1.6)
	if _disarm_t > 0.0 and not _dying:
		# 缴械标记：头顶一把灰色斜杠划掉的小剑
		var dy := -radius - 12.0 + sin(_idle_t * 4.0)
		draw_line(Vector2(-4, dy + 4), Vector2(4, dy - 4), Color(0.75, 0.75, 0.78, 0.9), 2.0)
		draw_line(Vector2(0, dy - 5), Vector2(0, dy + 5), Color(0.6, 0.6, 0.65, 0.9), 2.4)
		draw_line(Vector2(-5, dy - 5), Vector2(5, dy + 5), Color(0.95, 0.3, 0.25, 0.95), 2.0)
	if _taunt_t > 0.0 and not _dying:
		# 嘲讽标记：脚下搏动的红色怒环 + 头顶红色怒气「!」（被迫死战）
		if _mass_status_visuals():
			draw_circle(Vector2(0, -radius - 9.0), 3.2, Color(1.0, 0.24, 0.18, 0.9))
		else:
			var tp := 0.5 + 0.5 * sin(_idle_t * 8.0)
			draw_arc(Vector2.ZERO, radius + 3.0, 0.0, TAU, 28, Color(0.95, 0.2, 0.15, 0.4 + 0.4 * tp), 2.6)
			var ty2 := -radius - 12.0 + sin(_idle_t * 5.0)
			draw_line(Vector2(0, ty2 - 6), Vector2(0, ty2 + 1), Color(1.0, 0.25, 0.2, 0.95), 2.8)
			draw_circle(Vector2(0, ty2 + 5), 1.7, Color(1.0, 0.25, 0.2, 0.95))
	if inspected and not selected and not _dying:
		# 查看中的敌方单位：红圈（与己方绿圈区分），只读
		draw_arc(Vector2.ZERO, radius + 5.0, 0.0, TAU, 28, Color(1.0, 0.4, 0.32, 0.92), 2.5)
		draw_arc(Vector2.ZERO, radius + 8.0, 0.0, TAU, 32, Color(1.0, 0.5, 0.3, 0.4), 1.5)
	if selected and not _dying:
		draw_arc(Vector2.ZERO, radius + 5.0, 0.0, TAU, 28, Color(0.35, 1.0, 0.45, 0.9), 2.5)
		if is_active:
			# 活动单位：醒目金色双环（地面圈层），在一队绿圈里一眼认出是哪个
			draw_arc(Vector2.ZERO, radius + 8.5, 0.0, TAU, 36, Color(1.0, 0.84, 0.26, 0.98), 3.5)
			draw_arc(Vector2.ZERO, radius + 2.5, 0.0, TAU, 30, Color(1.0, 0.96, 0.62, 0.55), 1.5)

	# 直立层：精灵/血条/名字抵消等距变换，保持竖直
	draw_set_transform_matrix(GameMap.ISO_INV)

	# 没有静态图集格、但放了逐帧走循环的单位（喽啰、梁山马军）也要走精灵绘制，
	# 否则会卡在占位符——_anim_frame_for_state 在 tex 为 null 时用走循环帧当静止/行走姿。
	var as_sprite := not is_building and (tex != null \
		or not Art.unit_anim_frames(_anim_key(), "walk", animation_direction, variant).is_empty())
	var tint := Color(1.4, 1.2, 1.1) if _flash > 0.0 else Color.WHITE
	if _hex_t > 0.0 and not is_building and not _dying:
		_draw_hex_critter()   # 变形术：以小猪替身取代本体立绘
	elif as_sprite:
		_draw_sprite_animated(tex, tint, death_f, ship_art)
	elif is_building:
		_draw_building(scoped_environment_tex)
	else:
		_draw_placeholder()

	var bar_y: float
	if is_building:
		bar_y = float(get_meta("campaign_environment_label_y", -radius * 1.9))
		# The bound prisoner uses a stationary unit but has a standing
		# sprite. Keep its name above the countdown at y = -64.
		if key == "lin_chong_bound": bar_y = -77.0
	elif as_sprite:
		bar_y = -radius * 3.3 * visual_scale
		if has_meta("carrying_tribute"): bar_y = _campaign_tribute_label_y(bar_y)
	else:
		bar_y = -radius - 9.0

	var show_name := (is_hero or is_building) and not _dying
	var show_hp := hp > 0.0 and story_outcome == "" and Settings.show_healthbars \
		and (not _mass_visuals() or hp < max_hp - 0.5)
	var uses_screen_labels := (show_name or show_hp) \
		and (is_hero or key == "treasure_cart" or key == "bai_sheng" or not story_outcome.is_empty()) \
		and preload("res://scripts/campaign_cart_captions.gd").world_labels_owned(self)
	# 名字（头领与建筑）
	if show_name and not uses_screen_labels:
		var f := ThemeDB.fallback_font
		var ty := bar_y - 6.0
		var nc := COL_NAME_LIANG if faction == FACTION_LIANG else COL_NAME_GUAN
		UITheme.draw_compact_label(self, f, Vector2(-50.0, ty), Localize.text(display_name), 100.0, 13, nc,
			Vector2.ONE, Color(0, 0, 0, 0.8))
		# 驻军占用徽标：建筑里有兵时在名字上方显示「▣ N/容量」，一眼看出驻军情况
		if is_building and not passengers.is_empty():
			var gt := "▣ %d/%d" % [passengers.size(), garrison_cap]
			var gy := ty - 14.0
			draw_string(f, Vector2(-49.0, gy + 1.0), gt, HORIZONTAL_ALIGNMENT_CENTER, 100.0, 12, Color(0, 0, 0, 0.8))
			draw_string(f, Vector2(-50.0, gy), gt, HORIZONTAL_ALIGNMENT_CENTER, 100.0, 12, COL_GARRISON_TXT)

	# 极端兵海下满血普通单位省略血条；受伤/英雄/选中单位仍完整显示，减少每帧上千次矩形绘制。
	if story_outcome != "" and not preload("res://scripts/campaign_cart_captions.gd").person_owned(self):
		var status_text := story_label()
		if not is_hero and not is_building and not inspected and movement_profile!="water":
			match story_outcome:
				"unconscious": status_text = Localize.text("昏")
				"subdued": status_text = Localize.text("服")
				"captured": status_text = Localize.text("俘")
		draw_string(ThemeDB.fallback_font, Vector2(-45,bar_y+12), status_text, HORIZONTAL_ALIGNMENT_CENTER, 90, 13, Color(0.96,0.83,0.53))
	if is_bound_person() and CampaignArt.native_bound_owner(art_variant).is_empty():
		for rope_y in [-22,-19]: draw_line(Vector2(-7,rope_y),Vector2(7,rope_y),Color(0.65,0.48,0.27),1.7)
	if show_hp and not uses_screen_labels:
		var w := (radius * 2.6) if (is_hero or is_building) else (radius * 2.1)
		var bh := 5.0 if (is_hero or is_building) else 4.0
		var frac := clampf(hp / max_hp, 0.0, 1.0)
		var hc := Color(0.85, 0.2, 0.15).lerp(Color(0.3, 0.85, 0.3), frac)
		if faction == FACTION_GUAN:
			hc = Color(0.6, 0.1, 0.1).lerp(Color(0.9, 0.55, 0.2), frac)
		if not _ultra_mass_visuals():
			draw_rect(Rect2(-w * 0.5 - 1.0, bar_y - 1.0, w + 2.0, bh + 2.0), Color(0, 0, 0, 0.8))
		draw_rect(Rect2(-w * 0.5, bar_y, w * frac, bh), hc)

	# 编队号徽标：单位右下角（同属多队 → 逐个号并排显示，如 1 2）
	if not group_nums.is_empty() and not _dying:
		var gf := ThemeDB.fallback_font
		var bx := radius * 0.55
		var by := radius * 0.2
		var cw := 13.0                                   # 每个号一格
		for i in group_nums.size():
			var cx := bx + cw * float(i)
			draw_rect(Rect2(cx, by, cw + 1.0, 16), Color(0.10, 0.08, 0.05, 0.92))
			draw_rect(Rect2(cx, by, cw + 1.0, 16), COL_GROUP_BORDER, false, 1.0)
			draw_string(gf, Vector2(cx + 3.0, by + 13.0), str(group_nums[i]), HORIZONTAL_ALIGNMENT_LEFT, cw, 13, COL_GROUP_TXT)

	# 引导进度条（凌振轰天连炮等）：头顶一条青蓝色余量条 + 上方脉冲光点（正在引导）
	if _channel_t > 0.0 and _channel_dur > 0.0 and not _dying:
		var cf := clampf(_channel_t / _channel_dur, 0.0, 1.0)
		var cwd := radius * 2.2
		var cyy := bar_y - 11.0
		draw_rect(Rect2(-cwd * 0.5 - 1.0, cyy - 1.0, cwd + 2.0, 5.0), Color(0, 0, 0, 0.8))
		draw_rect(Rect2(-cwd * 0.5, cyy, cwd * cf, 3.0), Color(0.5, 0.82, 1.0, 0.95))
		var cpz := 0.5 + 0.5 * sin(_idle_t * 12.0)
		draw_circle(Vector2(0, cyy - 6.0), 2.0 + cpz, Color(0.7, 0.9, 1.0, 0.5 + 0.4 * cpz))
	# 眩晕：头顶三颗旋转金星（经典「被打懵」标记）
	if _stun_t > 0.0 and not is_building and not _dying:
		var syc := bar_y - 16.0
		if _mass_status_visuals():
			draw_circle(Vector2(0, syc), 3.5, Color(1.0, 0.88, 0.28, 0.95))
		else:
			var spin := _idle_t * 6.0
			for i in range(3):
				var a := spin + float(i) * TAU / 3.0
				_draw_star(Vector2(cos(a) * 11.0, sin(a) * 4.0 + syc), 3.2, Color(1.0, 0.9, 0.35))

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 一颗五角星（眩晕标记）：c 中心、rad 外径，直立空间内绘制。
func _draw_star(c: Vector2, rad: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in range(10):
		var ang := -PI / 2.0 + float(i) * PI / 5.0
		var rr := rad if i % 2 == 0 else rad * 0.45
		pts.append(c + Vector2(cos(ang), sin(ang)) * rr)
	draw_colored_polygon(pts, col)


## 变形术替身：把被 hex 的目标画成一只蠢萌小猪（沉默+缴械+减速期间）。屏幕空间（调用处已切 ISO_INV）。
func _draw_hex_critter() -> void:
	var bob := sin(_idle_t * 6.0) * 2.0
	var c := Vector2(0, -8 + bob)
	var pink := Color(0.98, 0.66, 0.72)
	draw_circle(c, 9.0, pink)                                        # 身体
	draw_circle(c + Vector2(-4.5, -6.5), 2.6, pink)                  # 左耳
	draw_circle(c + Vector2(4.5, -6.5), 2.6, pink)                   # 右耳
	draw_circle(c + Vector2(0, 1.5), 4.2, Color(0.95, 0.55, 0.62))   # 猪拱嘴
	draw_circle(c + Vector2(-1.4, 1.5), 0.9, Color(0.4, 0.2, 0.25))
	draw_circle(c + Vector2(1.4, 1.5), 0.9, Color(0.4, 0.2, 0.25))
	draw_circle(c + Vector2(-3, -1.5), 1.0, Color(0.15, 0.1, 0.12))  # 眼
	draw_circle(c + Vector2(3, -1.5), 1.0, Color(0.15, 0.1, 0.12))
	for i in range(3):                                              # 头顶变形残光
		var a := _idle_t * 3.0 + float(i) * TAU / 3.0
		draw_circle(c + Vector2(cos(a) * 12.0, sin(a) * 6.0 - 10.0), 1.4, Color(0.7, 0.5, 0.95, 0.7))


func _draw_placeholder() -> void:
	var base := Color("e6b84c") if faction == FACTION_LIANG else Color("a03c33")
	if is_hero:
		base = base.lightened(0.15)
	if _flash > 0.0:
		base = base.lightened(0.5)
	var dark := base.darkened(0.45)

	if is_cavalry:
		# 骑兵：马身（横椭圆）+ 骑手
		draw_set_transform_matrix(GameMap.ISO_INV * Transform2D(0.0, Vector2(1.45, 0.85), 0.0, Vector2.ZERO))
		draw_circle(Vector2.ZERO, radius, base)
		draw_set_transform_matrix(GameMap.ISO_INV)
		draw_circle(Vector2(0, -5), radius * 0.55, base.lightened(0.2))
		draw_arc(Vector2(0, -5), radius * 0.55, 0.0, TAU, 16, dark, 1.5)
	else:
		draw_circle(Vector2.ZERO, radius, base)
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 20, dark, 1.5)
		if is_ranged:
			# 弓手：一张小弓
			draw_arc(Vector2(2, 0), radius * 0.6, -PI / 2.5, PI / 2.5, 10, dark, 2.0)
			draw_line(Vector2(-4, 0), Vector2(6, 0), dark, 1.5)
		elif atk_range >= 28.0:
			# 长枪手：一杆长枪
			draw_line(Vector2(-7, 6), Vector2(8, -8), dark, 2.0)
			draw_line(Vector2(8, -8), Vector2(5, -8), dark, 2.0)
		else:
			# 刀手：一柄朴刀（三角刀头）
			draw_colored_polygon(PackedVector2Array([Vector2(0, -7), Vector2(5, 4), Vector2(-5, 4)]), dark)
	if is_hero:
		draw_circle(Vector2(0, 0), 2.5, Color.WHITE)


## 是否为防御塔（可攻击的塔类建筑）：用于转向绘制。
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


## 程序化塔身（新塔暂无美术时的兜底）。当前处于 ISO_INV(直立)空间。
func _draw_tower_proc(tint: Color) -> void:
	var pal := {
		"thunder_tower": [Color("5a554f"), Color("7a3b2a")],
		"altar_tower": [Color("47436a"), Color("8a5cc0")],
		"caltrop_tower": [Color("6b573a"), Color("3a2f20")],
	}
	var cols: Array = pal.get(key, [Color("6a6258"), Color("4a443c")])
	var body: Color = (cols[0] as Color) * tint
	var top: Color = (cols[1] as Color) * tint
	var s := radius * 2.2
	draw_rect(Rect2(-s * 0.32, -s * 0.05, s * 0.64, s * 0.6), body)                    # 塔身
	draw_rect(Rect2(-s * 0.32, -s * 0.05, s * 0.64, s * 0.6), body.darkened(0.4), false, 2.0)
	draw_rect(Rect2(-s * 0.40, -s * 0.22, s * 0.80, s * 0.20), body.lightened(0.06))    # 平台
	for i in range(3):                                                                  # 垛口
		draw_rect(Rect2(-s * 0.40 + s * 0.28 * float(i), -s * 0.32, s * 0.16, s * 0.12), top)


## 会转向的炮管/法杖：从塔顶指向当前目标（无目标朝下）。ISO_INV(直立)空间，方向取屏幕投影。
func _draw_tower_barrel() -> void:
	var dlog := Vector2(0.4, 1.0)
	if _target != null and is_instance_valid(_target):
		dlog = _target.position - position
	var sd := GameMap.ISO.basis_xform(dlog)
	if sd.length() < 0.001:
		sd = Vector2(0, 1)
	sd = sd.normalized()
	var pivot := Vector2(0, -radius * 0.85)
	var col := Color("3a332b")
	match key:
		"altar_tower": col = Color("9a6cd0")
		"thunder_tower": col = Color("4a4540")
		"caltrop_tower": col = Color("6b573a")
	var blen := radius * 1.15
	draw_circle(pivot, radius * 0.34, col.darkened(0.25))           # 炮座
	draw_line(pivot, pivot + sd * blen, col, 4.0)                   # 炮管
	var muzzle := pivot + sd * blen
	draw_circle(muzzle, 3.2, col.lightened(0.25))                  # 口
	if key == "altar_tower" and _target != null:                   # 法坛：口部紫光球
		draw_circle(muzzle, 4.6, Color(0.66, 0.36, 1.0, 0.5))
	if _muzzle_t > 0.0:                                             # 开火闪光（朝目标，转向开火感）
		var fl := _muzzle_t / 0.18
		var fc := Color(1.0, 0.85, 0.4, 0.9 * fl)
		if key == "altar_tower":
			fc = Color(0.8, 0.5, 1.0, 0.9 * fl)
		draw_circle(muzzle, 4.0 + 5.0 * fl, fc)
		draw_circle(muzzle + sd * 4.0, 2.5 + 3.0 * fl, Color(fc.r, fc.g, fc.b, 0.6 * fl))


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


func _draw_building(scoped_tex: Texture2D) -> void:
	remove_meta("campaign_environment_label_y")
	# 某些关卡建筑由场景层绘制完整外观（例如梁山寨门）；Unit 只保留生命值、名字、受击与寻路占地。
	# 提前返回只跳过建筑本体，调用方后续仍会绘制名字和血条。
	if bool(get_meta("scene_visual_only", false)):
		return
	# 关卡把俘虏标为building仅为定身/任务判定；外观仍是被缚的人。
	if is_bound_person() and battle.map.environment_style!="":
		var captive_tex := Art.unit_texture(key.trim_suffix("_bound"), visual_art_variant(), animation_direction)
		if captive_tex!=null:
			draw_texture_rect(captive_tex,Rect2(-31,-53,62,62),false,Color(0.84,0.83,0.78))
			if CampaignArt.native_bound_owner(art_variant).is_empty():
				for y in [-24,-21]: draw_line(Vector2(-8,y),Vector2(8,y),Color(0.60,0.44,0.24),2.0)
		return
	if is_resource:
		_draw_resource_node()
		return
	# 防御塔：不能移动 → 用「转向」表达朝向。有 3x3 朝向图集就按对目标的方向取格(含开火朝向)；
	# 无图集则程序化塔身 + 一根会转向瞄准目标的炮管/法杖。
	if _is_tower():
		var ttint := (Color(0.5, 0.72, 1.0, 0.34) if _pending_build else Color(0.62, 0.66, 0.78, 0.82)) if is_constructing else Color.WHITE
		if Art.tower_sheet(key) != null:
			# 用塔自带的 8 向图按对目标方向取格(开火朝向)。朝向表已做过【脚底对齐】处理，
			# 各格塔身位置一致 → 切方向时只武器转、塔身不再移位。
			# 朝向用「保持式」：有目标时跟随，目标刚丢失/被打死的 0.55s 内仍维持上次开火方向，
			# 之后才回正面(待机)——消除「攻击后朝向闪回正面再乱跳」。
			var cell := _tower_aim if _tower_aim_hold > 0.0 else Vector2i(1, 1)
			var dt := Art.tower_dir_texture(key, cell)
			if dt != null:
				var s2 := GameMap.building_visual_px(GameMap.footprint_half_for(radius))
				draw_texture_rect(dt, Rect2(-s2 * 0.5, -s2 * 0.78, s2, s2), false, ttint)
				if is_constructing:
					_draw_build_progress()
				return
		var btex := Art.building_texture(key)
		if btex != null:   # 有静态图集(箭楼/buildings2 新塔)：用其美术当塔身
			var s3 := GameMap.building_visual_px(GameMap.footprint_half_for(radius))
			draw_texture_rect(btex, Rect2(-s3 * 0.5, -s3 * 0.78, s3, s3), false, ttint)
		else:              # 无美术：程序化塔身
			_draw_tower_proc(ttint)
		if not is_constructing:
			_draw_tower_barrel()   # 所有塔都叠「转向炮管/法杖 + 开火闪光」→ 朝当前目标(转向动画)
			if hp < max_hp * 0.65:
				_draw_burning(GameMap.building_visual_px(GameMap.footprint_half_for(radius)))
		if is_constructing:
			_draw_build_progress()
		return
	# 按建筑自身 key 找专属美术：遭遇战建筑在 buildings；treasure_cart 在 units3；其余在 terrain
	_campaign_environment_render_texture = scoped_tex
	var tex := scoped_tex
	# Use the legacy body routes only when an accepted scoped texture is absent.
	if tex == null:
		tex = Art.unit_texture(key, visual_art_variant(), animation_direction) if art_variant != "" else Art.building_texture(key)
		if setup_def.has("building_art_key"): tex=battle.building_visual_texture(key)
		if setup_def.has("campaign_object"):
			var prop := Art.campaign_object_texture(String(setup_def.campaign_object))
			if prop != null: tex = prop
		if tex == null:
			tex = Art.unit_texture(key, visual_art_variant(), animation_direction)
		if tex == null:
			tex = Art.terrain_texture(key)
		if tex == null:
			tex = Art.terrain_texture("hall")
	var tint := (Color(0.5, 0.72, 1.0, 0.34) if _pending_build else Color(0.62, 0.66, 0.78, 0.82)) if is_constructing else Color.WHITE
	tint.a *= float(get_meta("environment_roof_alpha",1.0))
	if key == "tavern" and tex is AtlasTexture:
		# The imported native atlas keeps its source bytes for QA, but Godot's
		# Unit canvas path composites this specific margin as white. Use the
		# already accepted transparent roadside-tavern PNG for the live draw.
		tex = LIVE_TAVERN_FALLBACK
	if tex != null:
		# 视觉尺寸与「建造预览虚影」完全一致（GameMap.building_visual_px）——预览多大、建好就多大，
		# 不再出现「预览很大、落成缩水」的落差。
		var s := GameMap.building_visual_px(GameMap.footprint_half_for(radius))
		if art_variant in ["tribute_load", "tribute_load_alpha_20260906", "wine_buckets", "jujube_load", "wine_bowls"]: s=62.0
		if preload("res://scripts/campaign_tribute_cart_visual.gd").enabled(self):
			s = preload("res://scripts/campaign_tribute_cart_visual.gd").visual_size(tex, visual_scale)
		var foot := 0.82 if art_variant!="" else 0.78
		if scoped_tex!=null:
			foot=float(get_meta("campaign_environment_foot",foot))
			if scoped_tex.has_meta("visible_top"):
				set_meta("campaign_environment_label_y",s*(float(scoped_tex.get_meta("visible_top"))-foot)-8.0)
			elif has_meta("campaign_environment_visible_top"):
				set_meta("campaign_environment_label_y",s*(float(get_meta("campaign_environment_visible_top"))-foot)-8.0)
		var static_campaign_visual := scoped_tex!=null \
			and bool(get_meta("campaign_environment_static_visual",false))
		if not static_campaign_visual:
			# A wall-facing gate can mirror its authored isometric axis without
			# rotating the roof, collision footprint, health bar or name.
			if preload("res://scripts/campaign_tribute_cart_visual.gd").layered(self):
				preload("res://scripts/campaign_tribute_cart_visual.gd").draw(self, tint)
			elif preload("res://scripts/campaign_gate_visual.gd").enabled(self):
				var gate_transform := preload("res://scripts/campaign_gate_visual.gd").source_transform(self, tex.get_size())
				draw_set_transform_matrix(GameMap.ISO_INV * gate_transform)
				draw_texture_rect(tex, Rect2(Vector2.ZERO, tex.get_size()), false, preload("res://scripts/campaign_gate_visual.gd").source_tint(self,tint))
				preload("res://scripts/campaign_gate_visual.gd").draw_closed_leaf(self,tex.get_size(),tint)
			elif bool(get_meta("building_visual_mirror",false)):
				draw_set_transform_matrix(GameMap.ISO_INV * Transform2D(Vector2(-1,0),Vector2(0,1),Vector2.ZERO))
				draw_texture_rect(tex, Rect2(-s * 0.5, -s * foot, s, s), false, tint)
			else:
				draw_texture_rect(tex, Rect2(-s * 0.5, -s * foot, s, s), false, tint)
			draw_set_transform_matrix(GameMap.ISO_INV)
		if key=="tavern" and battle.map.environment_style=="level7":
			# 酒望有自己的布幌，不再仅靠普通民居和悬浮名字辨认。
			var pole := Vector2(-s*0.42,-s*0.10)
			draw_line(pole,pole+Vector2(0,-63),Color(0.32,0.24,0.14,tint.a),3)
			draw_line(pole+Vector2(0,-61),pole+Vector2(24,-61),Color(0.32,0.24,0.14,tint.a),3)
			draw_rect(Rect2(pole+Vector2(4,-60),Vector2(22,35)),Color(0.88,0.80,0.61,tint.a))
			draw_string(ThemeDB.fallback_font,pole+Vector2(5,-34),"酒",HORIZONTAL_ALIGNMENT_LEFT,-1,21,Color(0.28,0.16,0.10,tint.a))
		if key=="signboard" and battle.map.environment_style=="level7" and scoped_tex==null:
			# 终点酒肉店按原著店名落牌，作为“丁字口大酒店”的叙事锚点。
			var board := Rect2(-s*0.42,-s*0.77,s*0.84,25.0)
			draw_rect(board,Color(0.28,0.17,0.10,tint.a))
			draw_rect(board,Color(0.72,0.55,0.30,tint.a),false,2.0)
			draw_string(ThemeDB.fallback_font,Vector2(board.position.x,-s*0.58),"河阳风月",HORIZONTAL_ALIGNMENT_CENTER,board.size.x,15,Color(0.96,0.86,0.61,tint.a))
		if scoped_tex!=null:
			_draw_campaign_environment_runtime_text(s,foot,tint.a)
		if not is_constructing and _has_smoke():
			_draw_smoke(s)
		if not is_constructing and hp < max_hp * 0.65:
			_draw_burning(s)   # 受损起火：火苗+浓烟（<35% 更旺）
		if is_constructing:
			_draw_build_progress()
		return
	_draw_building_fallback()

## Unit/building consumers opt in with campaign_environment_route. The current
## battle id is still passed to the resolver, so the same unit key in arena or a
## different chapter cannot see campaign-only art.
func _active_campaign_level_id() -> String:
	if battle != null and battle.level != null and battle.level.has_method("id"):
		return String(battle.level.id())
	return ""


## Instance UI can use the same scoped prop as the world without changing its
## drawing metadata. Character portraits keep their canonical identity route.
func ui_portrait_texture() -> Texture2D:
	if is_building and not is_hero and not is_bound_person() and not is_resource \
			and not _is_tower() and not bool(get_meta("scene_visual_only", false)):
		var scoped := _campaign_environment_texture(false)
		if scoped != null:
			# Match the live Unit canvas fallback for this native tavern atlas.
			return LIVE_TAVERN_FALLBACK if key == "tavern" and scoped is AtlasTexture else scoped
	return Art.ui_portrait_texture(key, visual_art_variant())


## Defense deliberately reuses the static Liangshan hall. Only that exact
## gameplay owner may share its scenery scope; unrelated props keep their level.
func _campaign_environment_art_level_id() -> String:
	var level_id := _active_campaign_level_id()
	if level_id in ["skirmish", "custom_defense"] and key == "hall" \
			and bool(get_meta("campaign_environment_static_visual", false)) \
			and String(get_meta("campaign_environment_route", "")) == "zhongyi_hall" \
			and battle != null and battle.map != null:
		var map = battle.map
		var hall_cell = map.get_meta("liangshan_hall_cell", null)
		if String(map.get_meta("liangshan_art_level_id", "")) == "level5" \
				and hall_cell is Vector2i and position == map.cell_to_world(hall_cell) \
				and map.sample_scenery != null:
			return "level5"
	return level_id


func _campaign_environment_texture(update_metadata := true) -> Texture2D:
	if update_metadata:
		remove_meta("campaign_environment_foot")
		remove_meta("campaign_environment_visible_top")
	if preload("res://scripts/campaign_tribute_cart_visual.gd").enabled(self):
		var cart_texture := Art.campaign_tribute_cart_texture(animation_direction)
		if cart_texture != null:
			if update_metadata: set_meta("campaign_environment_foot", 0.82)
			return cart_texture
	var route_key := String(get_meta("campaign_environment_route", ""))
	if route_key.is_empty(): return null
	var state := String(get_meta("campaign_environment_state", "default"))
	var art_level_id := _campaign_environment_art_level_id()
	var texture := CampaignEnvironmentArt.object(art_level_id, route_key, state)
	if texture==null: return null
	var registered_metrics: Dictionary = CampaignEnvironmentArt.VISUAL_CALIBRATIONS.get("object",{})
	if registered_metrics.has(route_key):
		var metrics := CampaignEnvironmentArt.calibrated_visual_metrics("object",
			art_level_id,route_key,state)
		if metrics.is_empty(): return null
		if update_metadata:
			set_meta("campaign_environment_foot",float(metrics.get("foot",0.78)))
			if bool(metrics.get("label_visible_top",false)):
				set_meta("campaign_environment_visible_top",float(metrics.normalized_visible_bbox[1]))
	var text_surface_id := String(get_meta("campaign_environment_text_surface_id",""))
	if not text_surface_id.is_empty():
		var normalized = CampaignEnvironmentArt.calibrated_text_rect("object",
			art_level_id,route_key,state,text_surface_id)
		if normalized==null: return null
		if update_metadata: set_meta("campaign_environment_text_rect",normalized)
	return texture


func _draw_campaign_environment_runtime_text(visual_size: float, foot: float, alpha: float) -> void:
	var label := String(get_meta("campaign_environment_runtime_text",""))
	if label.is_empty(): return
	var normalized = get_meta("campaign_environment_text_rect",null)
	if not normalized is Array or normalized.size()!=4: return
	var origin := Vector2(-visual_size*0.5,-visual_size*foot)
	var rect := Rect2(origin+Vector2(float(normalized[0]),float(normalized[1]))*visual_size,
		Vector2(float(normalized[2]),float(normalized[3]))*visual_size)
	if rect.size.x<1.0 or rect.size.y<1.0: return
	if rect.size.y > rect.size.x * 2.0:
		# A tall blank cloth receives vertical ink, fitted inside the measured surface.
		var step := rect.size.y / maxf(label.length(),1)
		var size_px := maxi(1,int(minf(rect.size.x*0.8,step*0.85)))
		for i in range(label.length()):
			var at := Vector2(rect.position.x,rect.position.y+step*i+(step+size_px)*0.5-1.0)
			draw_string(ThemeDB.fallback_font,at,label.substr(i,1),HORIZONTAL_ALIGNMENT_CENTER,int(rect.size.x),size_px,Color(0.23,0.14,0.08,alpha))
		return
	var font_size := maxi(8,int(minf(rect.size.y*0.72,rect.size.x/maxf(label.length(),1)*1.55)))
	var baseline := rect.position.y+(rect.size.y+font_size)*0.5-1.0
	var ink := Color(0.92,0.82,0.58,alpha)
	draw_string_outline(ThemeDB.fallback_font,Vector2(rect.position.x,baseline),label,
		HORIZONTAL_ALIGNMENT_CENTER,int(rect.size.x),font_size,maxi(1,int(font_size*0.1)),Color(0.05,0.04,0.03,alpha*0.9))
	draw_string(ThemeDB.fallback_font,Vector2(rect.position.x,baseline),label,
		HORIZONTAL_ALIGNMENT_CENTER,int(rect.size.x),font_size,ink)


## 建筑受损起火（屏幕空间，紧随建筑贴图同一变换）：血量<65% 两处火苗；<35% 三处大火+滚滚浓烟。
## 纯程序化摆动三角焰（外橙内黄）+ 上升灰烟团，_burn_t 驱动（受损建筑才逐帧重绘）。
func _draw_burning(s: float) -> void:
	var sev := 1.0 - hp / maxf(max_hp, 1.0)   # 损伤度 0.35..1
	var big := sev > 0.65
	var n_f := 3 if big else 2
	for i in range(n_f):
		var ph := _burn_t * (5.0 + float(i) * 1.7) + float(i) * 2.1
		var ax := (float(i) / float(maxi(1, n_f - 1)) - 0.5) * s * 0.46 + sin(ph * 0.7) * 2.0
		var ay := -s * (0.24 + 0.20 * float(i % 2))
		var fh := s * (0.11 + 0.07 * sev) * (0.8 + 0.25 * sin(ph))
		var fw := fh * 0.5
		var sway := sin(ph) * fw * 0.5
		draw_colored_polygon(PackedVector2Array([
			Vector2(ax - fw, ay), Vector2(ax + fw, ay), Vector2(ax + sway, ay - fh)]),
			Color(1.0, 0.42, 0.08, 0.78))
		draw_colored_polygon(PackedVector2Array([
			Vector2(ax - fw * 0.5, ay), Vector2(ax + fw * 0.5, ay), Vector2(ax + sway * 0.7, ay - fh * 0.62)]),
			Color(1.0, 0.86, 0.30, 0.85))
	if big:
		for k in range(3):   # 浓烟：三团循环上升、渐大渐淡
			var sp := fmod(_burn_t * 0.45 + float(k) * 0.33, 1.0)
			draw_circle(Vector2(sin((_burn_t + float(k) * 2.0) * 1.3) * s * 0.08, -s * 0.5 - sp * s * 0.55),
				s * (0.05 + sp * 0.10), Color(0.24, 0.22, 0.21, (1.0 - sp) * 0.42))
	if is_constructing:
		_draw_build_progress()


## 炊烟：从屋顶烟囱升起的几缕半透烟团，循环上飘+横移+渐隐渐大（直立/屏幕对齐空间）。
func _draw_smoke(s: float) -> void:
	var sx := -s * 0.16            # 烟囱大致位置（偏左上）
	var top := -s * 0.46
	for i in range(4):
		var ph := fposmod(_idle_t * 0.35 + float(i) * 0.25, 1.0)   # 0→1 上升相位
		var y := top - ph * s * 0.5
		var x := sx + sin(_idle_t * 1.4 + float(i) * 1.7) * ph * 9.0
		var a := (1.0 - ph) * 0.26
		draw_circle(Vector2(x, y), 3.0 + ph * 7.0, Color(0.72, 0.70, 0.67, a))


## 施工进度条（直立空间）：经典RTS式——黑边底槽 + 黄→绿渐进填充 + 百分比
func _draw_build_progress() -> void:
	if _pending_build:
		return   # 虚影态：尚未起建，不画进度条
	var frac := clampf(build_progress / maxf(build_time, 0.1), 0.0, 1.0)
	var bw := maxf(radius * 2.3, 48.0)
	var bh := 8.0
	var by := -radius * 1.4
	draw_rect(Rect2(-bw * 0.5 - 1.0, by - 1.0, bw + 2.0, bh + 2.0), Color(0, 0, 0, 0.85))
	draw_rect(Rect2(-bw * 0.5, by, bw, bh), Color(0.14, 0.14, 0.14, 0.95))
	var fc := Color(0.95, 0.74, 0.24).lerp(Color(0.40, 0.90, 0.45), frac)
	draw_rect(Rect2(-bw * 0.5, by, bw * frac, bh), fc)
	var f := ThemeDB.fallback_font
	var pct := "%d%%" % int(frac * 100.0)
	draw_string(f, Vector2(-14.0, by - 4.0), pct, HORIZONTAL_ALIGNMENT_CENTER, 28.0, 11, Color(0, 0, 0, 0.85))
	draw_string(f, Vector2(-15.0, by - 5.0), pct, HORIZONTAL_ALIGNMENT_CENTER, 28.0, 11, Color(1, 1, 1, 0.95))


## 资源点绘制（直立空间）：有美术贴图则用之（金矿/三种树循环），否则退回程序化占位。
func _draw_resource_node() -> void:
	var okey := "gold_mine"
	if res_kind == "wood":
		# 按节点坐标稳定地在三种树间取一种，让林子有变化
		var variants := ["tree", "tree1", "tree2"]
		okey = variants[int(absf(position.x * 0.13 + position.y * 0.07)) % 3]
	var tex: Texture2D = Art.object_texture(okey)
	if tex == null and res_kind == "wood":
		tex = Art.object_texture("tree")
	if tex != null:
		var s := radius * 3.4
		# 资源点动画：树随风轻摆、被砍时猛晃（绕根部旋转）；金矿被凿时左右震动。
		var piv := Vector2(0.0, s * 0.12)              # 旋转支点≈根部
		var sway := 0.0
		var shk := Vector2.ZERO
		if res_kind == "wood":
			sway = sin(_idle_t * 1.6 + position.x * 0.11) * 0.02 + sin(_idle_t * 22.0) * 0.10 * _harvest_pulse
		else:
			shk = Vector2(sin(_idle_t * 30.0) * 3.5 * _harvest_pulse, 0.0)
		draw_set_transform_matrix(GameMap.ISO_INV * Transform2D(sway, piv + shk) * Transform2D(0.0, -piv))
		draw_texture_rect(tex, Rect2(-s * 0.5, -s * 0.84, s, s), false)
		draw_set_transform_matrix(GameMap.ISO_INV)
		return
	if res_kind == "wood":
		var trunk := Color(0.42, 0.30, 0.18)
		var leaf := Color(0.20, 0.42, 0.20)
		draw_rect(Rect2(-3, -10, 6, 18), trunk)
		draw_circle(Vector2(0, -20), radius * 0.95, leaf.darkened(0.1))
		draw_circle(Vector2(-radius * 0.5, -14), radius * 0.7, leaf)
		draw_circle(Vector2(radius * 0.5, -15), radius * 0.7, leaf.lightened(0.08))
	else:
		var rock := Color(0.5, 0.48, 0.42)
		draw_circle(Vector2(0, -6), radius * 0.9, rock.darkened(0.15))
		draw_circle(Vector2(-radius * 0.4, -2), radius * 0.55, rock)
		draw_circle(Vector2(radius * 0.4, -4), radius * 0.5, rock.lightened(0.1))
		for off in [Vector2(-4, -8), Vector2(5, -5), Vector2(0, -12), Vector2(-8, -2)]:
			draw_circle(off, 2.2, Color(1.0, 0.82, 0.25))
	return


func _draw_building_fallback() -> void:
	# 占位聚义厅：木墙 + 双坡屋顶 + 杏黄旗
	var wall := Color("8a6f4d")
	var roof := Color("5a4632")
	draw_rect(Rect2(-38, -16, 76, 40), wall)
	draw_rect(Rect2(-38, -16, 76, 40), roof.darkened(0.2), false, 2.0)
	draw_colored_polygon(PackedVector2Array([Vector2(-46, -16), Vector2(0, -44), Vector2(46, -16)]), roof)
	draw_rect(Rect2(-8, 6, 16, 18), roof.darkened(0.3))
	# 杏黄旗
	draw_line(Vector2(30, -44), Vector2(30, -70), Color("6b5536"), 2.0)
	draw_colored_polygon(PackedVector2Array([Vector2(30, -70), Vector2(52, -64), Vector2(30, -56)]), Color("e6b84c"))


## Atomic story resolution: no death signal, rewards, corpse fade or subsequent damage.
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
