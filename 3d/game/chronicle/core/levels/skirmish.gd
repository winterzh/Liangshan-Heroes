extends LevelBase
## 自由「遭遇战」模式（经营养成 + 英雄成长）。
## 梁山泊据守：原著地貌压缩为水泊、港汊、芦苇滩、林峦三关与忠义堂前平地。
## 普通驻守使用三路新阵。保留旧的双滩和自定义兵船阵，按原地形接续老存档。

const T := GameMap.T
const Layout := preload("res://chronicle/core/liangshan_layout.gd")
const Landscape := preload("res://chronicle/core/liangshan_environment.gd")
const HALL := Vector2i(18, 30)
const HILLTOP_FLAG := Vector2i(18, 23)
const GOLD := Vector2i(7, 35)
const TREE_GROVE_WEST := [
	Vector2i(8, 23), Vector2i(10, 23), Vector2i(12, 24), Vector2i(9, 25),
	Vector2i(11, 26), Vector2i(8, 27), Vector2i(13, 27), Vector2i(11, 29),
]
const TREE_GROVE_REAR := [
	Vector2i(10, 32), Vector2i(12, 32), Vector2i(13, 33), Vector2i(9, 34),
	Vector2i(11, 35), Vector2i(13, 36), Vector2i(10, 37), Vector2i(12, 38),
]
# 原著到第八十回明确写成：水泊四面芦苇烟水，旱路只有山前新筑大路。
# 据守战因此保留一路陆军进山，并把另两路解释为鸭嘴滩、金沙滩登陆后的岸军。
const GATE_A := Vector2i(18, 1)    # 山前大路：经林中山道进入寨侧
const GATE_B := Vector2i(32, 32)   # 鸭嘴滩：东港登陆，经东山关入寨
const GATE_C := Vector2i(18, 50)   # 金沙滩：主码头登陆，经山前关入寨
const Roads=preload("res://chronicle/defense/three_roads.gd")
var three_roads:=false
var defense_rotation := false
var GATES:Array=[GATE_A,GATE_B,GATE_C]
const LANE_NAMES := ["山前大路", "鸭嘴滩", "金沙滩"]

# 官军围剿波次，t 为距上一波的秒数。三路阵的 0、1、2 分别从东、东南、南进兵。
# 定时来袭、不等清场 → 波次叠加；里程碑波出「地方英雄」boss（自动学满技能、会放招）。
# 难度曲线：1-9 立寨练兵期 → 10-20 三面围攻 → 21-30 群英压境·多将合围，第 30 波三帅决死。
const WAVES := [
	{"t": 120.0, "msg": "官军探马杀到——头一拨人马已近寨门！",
		"groups": [["guan_dao", 6, 0], ["guan_gong", 3, 0]]},
	{"t": 32.0, "msg": "马军突进，小心骑兵冲阵！",
		"groups": [["guan_dao", 7, 0], ["guan_qi", 3, 1], ["guan_gong", 3, 0]]},
	{"t": 30.0, "msg": "官军大队压上，寨子吃紧！",
		"groups": [["guan_dao", 8, 0], ["guan_gong", 4, 1], ["guan_qi", 4, 0]]},
	{"t": 30.0, "msg": "两路夹攻，弓马齐至！",
		"groups": [["guan_dao", 9, 0], ["guan_gong", 5, 1], ["guan_qi", 5, 0]]},
	{"t": 32.0, "msg": "祝家庄教师栾廷玉，铁棒开路！",
		"groups": [["luan_tingyu", 1, 0], ["guan_dao", 9, 0], ["guan_qi", 4, 1], ["guan_gong", 4, 0]]},
	{"t": 30.0, "msg": "西北沙碛驼铃骤响——骆驼快骑绕道扰寨！",
		"groups": [["camel_rider", 4, 1], ["guan_dao", 10, 2], ["guan_gong", 6, 1], ["guan_qi", 4, 0]]},
	{"t": 28.0, "msg": "南疆战象踏阵而来，地动山摇！（属马军，长枪钩镰克之）",
		"groups": [["war_elephant", 1, 0], ["guan_jingqi", 5, 0], ["guan_dao", 10, 2], ["guan_gong", 6, 1]]},
	{"t": 30.0, "msg": "官军合兵来袭——王焕与韩滔、彭玘率队杀到！",
		"groups": [["wang_huan", 1, 0], ["han_tao", 1, 0], ["peng_qi", 1, 2], ["guan_qi", 6, 0], ["guan_gong", 6, 1]]},
	{"t": 28.0, "msg": "官军新编火枪队，铅子如雹！",
		"groups": [["guan_musket", 4, 0], ["guan_zhanzi", 4, 2], ["guan_dao", 10, 0], ["guan_gong", 6, 1]]},
	{"t": 32.0, "msg": "双鞭呼延灼，连环铁骑踏寨而来！",
		"groups": [["hu_yanzhuo", 1, 0], ["guan_jingqi", 6, 0], ["guan_qi", 5, 1], ["guan_gong", 6, 2]]},
	{"t": 28.0, "msg": "节度使徐京、王文德两路并进！",
		"groups": [["xu_jing", 1, 2], ["wang_wende", 1, 0], ["guan_jingqi", 5, 0], ["guan_gong", 8, 1], ["guan_qi", 5, 2]]},
	{"t": 28.0, "msg": "官军投弹手掷震天雷，火光四溅！",
		"groups": [["guan_bomber", 4, 1], ["guan_zhanzi", 6, 2], ["guan_dao", 12, 0], ["guan_gong", 8, 1]]},
	{"t": 30.0, "msg": "祝家庄祝虎、祝彪领庄兵杀到！",
		"groups": [["zhu_hu", 1, 0], ["zhu_biao", 1, 1], ["zhu_qi", 6, 0], ["zhu_gong", 6, 1], ["guan_dao", 8, 2]]},
	{"t": 28.0, "msg": "颍州汝南节度使梅展率骆驼快骑突阵！",
		"groups": [["mei_zhan", 1, 0], ["camel_rider", 5, 1], ["guan_jingqi", 7, 0], ["guan_gong", 8, 1]]},
	{"t": 32.0, "msg": "快活林蒋门神，赤膊巨汉压阵！",
		"groups": [["jiang_menshen", 1, 0], ["jiang_thug", 8, 0], ["guan_dao", 12, 2], ["guan_gong", 8, 1]]},
	{"t": 28.0, "msg": "中山安平节度使张开来袭，弓手火枪手助阵！",
		"groups": [["zhang_kai", 1, 1], ["guan_musket", 5, 0], ["guan_zhanzi", 6, 2], ["guan_gong", 9, 1]]},
	{"t": 28.0, "msg": "江夏零陵节度使杨温率战象冲营！",
		"groups": [["yang_wen", 1, 0], ["war_elephant", 1, 2], ["guan_qi", 8, 0], ["guan_gong", 10, 1]]},
	{"t": 30.0, "msg": "一丈青扈三娘、祝龙双将临阵！",
		"groups": [["hu_sanniang", 1, 2], ["zhu_long", 1, 0], ["zhu_qi", 8, 0], ["guan_jingqi", 6, 2], ["guan_gong", 8, 1]]},
	{"t": 28.0, "msg": "李从吉与段鹏举率铁骑两路压境！",
		"groups": [["li_congji", 1, 0], ["duan_pengju", 1, 2], ["guan_jingqi", 8, 0], ["camel_rider", 5, 1], ["guan_gong", 10, 1]]},
	{"t": 34.0, "msg": "没羽箭张清携龚旺、丁得孙，飞石如雨！",
		"groups": [["zhang_qing", 1, 1], ["gong_wang", 1, 0], ["ding_desun", 1, 0], ["guan_qi", 8, 0], ["guan_gong", 10, 1], ["guan_dao", 10, 2]]},
	{"t": 28.0, "msg": "琅琊彭城节度使项元镇引弓进逼，投弹手助阵！",
		"groups": [["xiang_yuanzhen", 1, 0], ["guan_bomber", 5, 1], ["guan_jingqi", 8, 0], ["guan_gong", 10, 1]]},
	{"t": 28.0, "msg": "清河天水节度使荆忠挥大杆刀杀来！",
		"groups": [["jing_zhong", 1, 2], ["guan_zhanzi", 8, 2], ["guan_jingqi", 7, 0], ["guan_gong", 12, 1]]},
	{"t": 30.0, "msg": "凌州水火二将——圣水单廷珪、神火魏定国合阵！",
		"groups": [["shan_tinggui", 1, 0], ["wei_dingguo", 1, 1], ["guan_jingqi", 8, 0], ["guan_qi", 8, 2], ["guan_gong", 10, 1]]},
	{"t": 28.0, "msg": "铁骑洪流，三面倾轧！",
		"groups": [["guan_jingqi", 10, 0], ["guan_zhanzi", 10, 2], ["guan_gong", 12, 1], ["guan_qi", 6, 1]]},
	{"t": 34.0, "msg": "曾头市史文恭携轰天雷凌振，画戟火炮齐至！",
		"groups": [["shi_wengong", 1, 0], ["ling_zhen", 1, 1], ["guan_musket", 6, 0], ["guan_jingqi", 8, 0], ["guan_gong", 12, 1]]},
	{"t": 28.0, "msg": "倾巢精锐，战象铁骑围寨！",
		"groups": [["guan_jingqi", 10, 0], ["war_elephant", 1, 2], ["guan_zhanzi", 8, 1], ["guan_gong", 12, 1]]},
	{"t": 30.0, "msg": "大名府都监闻大刀闻达督军压境！",
		"groups": [["wen_da", 1, 0], ["hu_yanzhuo", 1, 2], ["guan_jingqi", 9, 0], ["camel_rider", 6, 1], ["guan_gong", 12, 1]]},
	{"t": 28.0, "msg": "刽子手、火枪手与铁骑死战不退！",
		"groups": [["guan_zhanzi", 12, 2], ["guan_musket", 6, 0], ["guan_jingqi", 10, 0], ["guan_gong", 12, 1]]},
	{"t": 30.0, "msg": "祝龙、祝虎、祝彪——祝家三杰合围，战象开道！",
		"groups": [["zhu_long", 1, 0], ["zhu_hu", 1, 0], ["zhu_biao", 1, 1], ["zhu_qi", 10, 0], ["war_elephant", 1, 2], ["guan_gong", 12, 1]]},
	{"t": 36.0, "msg": "枢密使童贯亲督中军，高太尉、王焕、史文恭合围——决死一战！",
		"groups": [["tong_guan", 1, 0], ["gao_qiu", 1, 0], ["wang_huan", 1, 2], ["shi_wengong", 1, 1], ["guan_jingqi", 10, 0], ["war_elephant", 1, 2], ["guan_musket", 6, 0], ["guan_gong", 14, 1]]},
]

var hall: SagaUnit
var _wave := 0
var _wave_t := 0.0
var _wave_spawned := false
var _started := false
var _final_cleanup_last_alive := -1
var _final_cleanup_last_hp := -1.0
var _final_cleanup_contact := false
var _final_cleanup_positions := {}
var _final_cleanup_quiet := 0.0
var _final_cleanup_tick := 0.0
var _final_cleanup_active := false

const FINAL_CLEANUP_LOW_QUIET := 8.0
const FINAL_CLEANUP_STEP := 2.0


func id() -> String: return "skirmish"
func title() -> String: return "驻守战"
func subtitle() -> String: return "水泊三关 · 据守忠义堂"
func expand_field(rotation := false)->void:
	defense_rotation = rotation
	three_roads=true
	GATES=Roads.CAMPS.duplicate()

func map_w() -> int: return Roads.SIZE.x if three_roads else 60
func map_h() -> int: return Roads.SIZE.y if three_roads else 60
func map_theme() -> String: return "marsh"
func map_base() -> int: return T.WATER
# 等距画面的屏幕水平由 x-y 决定；(23,35)与忠义堂(18,30)同为-12，
# 因而堂、主路正好落在可玩区水平中线，而不是按网格x误判居中。
func camera_start_cell() -> Vector2i: return Vector2i(17,34) if three_roads else Vector2i(23,35)

func economy_enabled() -> bool: return true
func hero_start_rank() -> int: return 0   # 驻守战：英雄仍走原来的经验升级学技能
func start_gold() -> int: return 250
func start_wood() -> int: return 150
func base_pop_cap() -> int: return 20
func hero_cap() -> int: return int(Campaign.defense_hero_cap)   # 驻守战英雄上限（菜单选：默认 4 / 60关 6）
func fog_enabled() -> bool: return true
func threat_gates() -> Array: return GATES   # 官军固定三门来路 → 托管分路防守/陷阱布走廊
func auto_start_after_intro() -> bool: return true

func deploy_hint() -> String:
	if three_roads:return "我方英雄靠近，守军开门。官军须破门，喽啰可修关。"
	return "备战时可采金伐木、整军建寨。两座寨门均可修理，我方英雄靠近时自动开门，官军须破门才能入寨。"


func intro_lines() -> Array:
	if three_roads:
		return [
			{"who":"军令","key":"narrator","text":"忠义堂在西北。东面是山前大路，东南是鸭嘴滩，南面是金沙滩。看准侦报，按来敌方向布防。"},
			{"who":"军令","key":"narrator","text":"矿旁先起仓库，喽啰分头采金伐木。东山关、水寨关、山前关，英雄近前，守军自会开门放行！"},
		]
	return [
		{"who": "旁白", "key": "narrator", "text": "梁山泊外芦苇烟水、港汊纵横；由金沙滩上岸，穿林过三关，便到忠义堂前。本模式把不同章回的敌将与游戏军种编成来袭波次。遣喽啰采办钱粮，招兵买马，凭水泊与关隘长久周旋。"},
		{"who": "军令", "key": "narrator", "text": "【据守战】官军一路由山前新筑大路进兵，两路乘船抢登鸭嘴滩、金沙滩。一波紧似一波，更有栾廷玉、呼延灼、史文恭等敌将压阵。守山路、扼滩头、护住忠义堂！"},
	]


func _stockade_layout() -> Array:
	var gates := [["main", Layout.RTS_GATE, "山前关寨门"], ["east", Layout.RTS_EAST_GATE, "东山关寨门"]]
	if three_roads: gates.append(["ford", Roads.FORD, "水寨关寨门"])
	return gates


func paint_map(map: GameMap) -> void:
	map.stockade_sites.clear()
	for spec in _stockade_layout():
		map.stockade_sites[spec[1]] = spec[0]
	if three_roads:
		Roads.paint(map)
		return
	map.set_meta("liangshan_rts_court", true)
	# 原著没有直写堂门罗盘方向；按“山前南路三关→忠义堂前”的中轴关系，
	# 并采用传统正殿坐北朝南，驻守战把 +Y 约定为南，堂门朝南面向山前关。
	map.set_meta("zhongyi_hall_facing_cardinal", "south")
	map.set_meta("zhongyi_hall_front_vector", Vector2i(0, 1))
	# 先给寨心留出可经营的平地，再由共同梁山地貌写入外圈水泊、芦汊、林峦和岩脊。
	# COMBAT_GROUND 会保留这块非规则腹地，不会把经济模式压成只能沿一条窄路建造。
	map.fill_ellipse(Vector2(20, 30), 19, 16, T.MARSH)
	map.fill_ellipse(Vector2(20, 30), 14, 11, T.GRASS)
	map.scatter(T.MARSH, T.REEDS, 6)
	map.fill_ellipse(Vector2(14, 24), 3, 2, T.FOREST, [T.GRASS])
	map.fill_ellipse(Vector2(13, 37), 3, 2, T.FOREST, [T.GRASS])
	map.fill_ellipse(Vector2(25, 22), 2, 2, T.FOREST, [T.GRASS])
	Landscape.paint(map)
	# 第八十回所说的山前新筑大路；其余两路只从滩头登陆，不再跨水铺直线土路。
	map.paint_path([Vector2(18, 0), Vector2(18, 6), Vector2(21, 11), Vector2(19, 17),
		Vector2(33, 17), Vector2(34, 26), Vector2(GATE_B.x, GATE_B.y)], 1, T.ROAD)
	# 大路绕北墙外侧抵达东山关；最后重建院墙边界，避免铺路覆盖 CLIFF 造成隐形缺口。
	Layout.paint(map)
	# 忠义堂地基；厅、寨门、木墙、码头由共同视觉系统按同一坐标绘制。
	for y in range(HALL.y - 1, HALL.y + 2):
		for x in range(HALL.x - 1, HALL.x + 2):
			map.set_cell_t(x, y, T.HALL)


func decorate(map: GameMap) -> void:
	# 驻守战复用已经校准过的梁山泊第五关环境素材，但不改变关卡ID或战役进度。
	map.set_meta("liangshan_art_level_id", "level5")
	map.set_meta("liangshan_hall_cell", HALL)
	map.decor = liangshan_visual_decor()
	if three_roads:map.decor=map.decor.slice(0,3)
	map.enable_liangshan_sample()


## Pure original visual layout, shared by new games and fixed Gao reconstruction.
## Returns fresh values; does not decorate maps, consume RNG or deploy actors.
static func liangshan_visual_decor() -> Array:
	return [
		["banner", Vector2i(18, 33), 220.0, "zhongyi_hall_standard_east"],
		["banner", Vector2i(14, 33), 220.0, "zhongyi_hall_standard_west"],
		# 杏黄“替天行道”旗在山顶、忠义堂后方且位于寨墙以内；不再孤悬寨外。
		["banner", HILLTOP_FLAG, 220.0, "liangshan_hilltop_standard"],
		["boat", Vector2i(13, 49), 68.0], ["boat", Vector2i(20, 50), 68.0],
		["boat", Vector2i(37, 31), 58.0], ["boat", Vector2i(34, 53), 52.0],
		["rocks", Vector2i(7, 23), 128.0], ["rocks", Vector2i(26, 12), 128.0],
	]

## 子类(自定义据守)可覆写这些钩子改波次/投石车/数值；据守本体返回原值，行为不变。
var _wavelist_cache: Array = []
var _gameplay_rng_owner: WeakRef = null

func bind_gameplay_rng_owner(battle: Object) -> void:
	_gameplay_rng_owner = weakref(battle) if is_instance_valid(battle) else null

func _rng_owner_matches(battle: Object) -> bool:
	return _gameplay_rng_owner != null and _gameplay_rng_owner.get_ref() == battle

func _rng_draw(method: String) -> Dictionary:
	var battle: Object = _gameplay_rng_owner.get_ref() if _gameplay_rng_owner != null else null
	if not is_instance_valid(battle) or not battle.has_method(method):
		return {"ok": false, "code": "NO_BATTLE"}
	return battle.call(method)

func _waves() -> Array:
	if _wavelist_cache.is_empty():
		var candidate: Array = _build_wavelist()
		if candidate.is_empty(): return []
		_wavelist_cache = candidate
	return _wavelist_cache


func presence_wave() -> int: return _wave

func presence_wave_total() -> int:
	# Display must not build random waves or consume gameplay RNG before start.
	if not _wavelist_cache.is_empty(): return _wavelist_cache.size()
	return clampi(Campaign.defense_rand_waves, 1, 999) if Campaign.defense_random else maxi(1, Campaign.defense_waves)


## 按菜单所选波数构造波次表：30=经典原表；<30 取前 n 波；>30 经典之后循环加量续到 n 波。
func _build_wavelist() -> Array:
	if Campaign.defense_random:
		return _random_waves(int(Campaign.defense_rand_waves), float(Campaign.defense_interval))
	var n := int(Campaign.defense_waves)
	if n == WAVES.size():
		return WAVES.duplicate(true)
	if n < WAVES.size():
		return WAVES.slice(0, maxi(1, n))
	return _extended_waves(n)


## 60 关·史诗：前 29 波照旧，之后循环复用中后段波次并逐圈加量，末波仍为高太尉决战。
func _extended_waves(n: int) -> Array:
	var out: Array = WAVES.slice(0, WAVES.size() - 1)   # 前 29 波（决战留作末波）
	var pool: Array = WAVES.slice(6, WAVES.size() - 1)  # 中后段循环池
	var k := 0
	var boost := 1
	while out.size() < n - 1:
		var src: Dictionary = pool[k % pool.size()]
		var w: Dictionary = src.duplicate(true)
		w["t"] = maxf(20.0, float(src["t"]) - 2.0)
		var g2: Array = []
		for g in src["groups"]:
			g2.append([g[0], int(g[1]) + boost, int(g[2])])
		w["groups"] = g2
		w["msg"] = Localize.format_text("援军不绝，铁壁再压——第 %d 波来袭！", (out.size() + 1))
		out.append(w)
		k += 1
		if k % pool.size() == 0:
			boost += 1
	out.append(WAVES[WAVES.size() - 1].duplicate(true))
	return out


# —— 自定义随机波次 ——————————————————————————————————————————————
# 杂兵池（非英雄，构成主力）
const RAND_TROOPS := ["guan_dao", "guan_gong", "guan_qi", "guan_jingqi",
	"guan_zhanzi", "guan_musket", "guan_bomber", "camel_rider"]
# 敌将池（偶尔单个登场，概率随波次升高）
const RAND_BOSSES := ["luan_tingyu", "hu_yanzhuo", "jiang_menshen", "hu_sanniang",
	"zhang_qing", "yang_wen", "mei_zhan", "shan_tinggui", "wei_dingguo",
	"wang_huan", "xu_jing", "jing_zhong"]
const RAND_MSGS := ["官军杂队四面来袭！", "援军不绝，旗号杂乱却势凶！",
	"乌合之众却人多势众，守住！", "又一拨官军压上寨门！", "马步弓杂军合围而来！"]


## 每波目标兵力（仿经典波次的增长曲线）：首波约 10，逐波递增，封顶 42。
func _rand_wave_count(i: int) -> int:
	return clampi(10 + i + i / 3, 10, 42)


## 生成 n 波随机敌军，每波固定间隔 interval 秒。每波数量随波次增长（见 _rand_wave_count）；
## 数量×e、血/攻×倍率由 _spawn_wave 统一施加（与经典波次同一条路径）。
func _random_waves(n: int, interval: float) -> Array:
	n = clampi(n, 1, 999)
	interval = clampf(interval, 1.0, 600.0)
	var out: Array = []
	for i in range(n):
		var wave: Dictionary = _make_random_wave(i, interval)
		if wave.is_empty(): return []
		out.append(wave)
	if OS.get_environment("DEF_RANDOM_DEBUG") == "1":
		var sizes: Array = []
		var ts: Array = []
		for w in out:
			var c := 0
			for g in w["groups"]:
				c += int(g[1])
			sizes.append(c)
			ts.append(float(w["t"]))
		print("[randwave] n=%d interval=%.1f t=%s counts=%s" % [out.size(), interval, str(ts), str(sizes)])
	return out


## 单波随机编成：把目标兵力拆成 2~4 组随机杂兵(随机门)，并按波次概率附带敌将/战象。
func _make_random_wave(i: int, interval: float) -> Dictionary:
	var total := _rand_wave_count(i)
	var ng := clampi(2 + i / 6, 2, 4)
	var per := maxi(1, int(round(float(total) / float(ng))))
	var groups: Array = []
	var rem := total
	for gi in range(ng):
		var c := maxi(1, rem) if gi == ng - 1 else mini(per, maxi(1, rem - (ng - 1 - gi)))
		rem -= c
		var troop := _rng_draw("gameplay_randi")
		if not troop.ok: return {}
		var gate := _rng_draw("gameplay_randi")
		if not gate.ok: return {}
		groups.append([RAND_TROOPS[troop.value % RAND_TROOPS.size()], c, gate.value % GATES.size()])
	# 偶尔来个敌将（概率随波次升高，封顶 60%）
	if i >= 2:
		var boss_roll := _rng_draw("gameplay_randf")
		if not boss_roll.ok: return {}
		if boss_roll.value < clampf(0.15 + i * 0.02, 0.15, 0.6):
			var boss := _rng_draw("gameplay_randi")
			if not boss.ok: return {}
			var boss_gate := _rng_draw("gameplay_randi")
			if not boss_gate.ok: return {}
			groups.append([RAND_BOSSES[boss.value % RAND_BOSSES.size()], 1, boss_gate.value % GATES.size()])
	# 中后期偶尔压上一头战象
	if i >= 6:
		var elephant_roll := _rng_draw("gameplay_randf")
		if not elephant_roll.ok: return {}
		if elephant_roll.value < 0.25:
			var elephant_gate := _rng_draw("gameplay_randi")
			if not elephant_gate.ok: return {}
			groups.append(["war_elephant", 1, elephant_gate.value % GATES.size()])
	# 第 1 波固定 120 秒备战(与经典一致)，之后每波 = 玩家所填间隔
	var t: float = 120.0 if i == 0 else interval
	var message := _rng_draw("gameplay_randi")
	if not message.ok: return {}
	return {"t": t, "msg": RAND_MSGS[message.value % RAND_MSGS.size()], "groups": groups}


func _cata_for(i: int) -> int: return 1 if i < 10 else 2
func _apply_overrides(_b) -> void: pass
func _uses_extended_gold() -> bool:
	return int(Campaign.defense_waves) >= 60 or Campaign.defense_random


func deploy(b) -> void:
	_apply_overrides(b)   # 自定义据守：在任何 spawn 前把数值覆盖合并进 b._defs/_abilities
	hall = b.spawn_at("hall", SagaUnit.FACTION_LIANG, HALL)
	if hall == null:
		b._gameplay_rng_stop("ENTITY_DEPLOY_HALL")
		return
	hall.display_name = "忠义堂"
	hall.set_meta("campaign_environment_route", "zhongyi_hall")
	hall.set_meta("campaign_environment_state", "default")
	hall.set_meta("campaign_environment_text_surface_id", "level5_hall_plaque")
	hall.set_meta("campaign_environment_runtime_text", "忠义堂")
	hall.set_meta("campaign_environment_static_visual", true)
	var gm: SagaUnit = b.spawn_at("gold_mine", SagaUnit.FACTION_LIANG, GOLD)
	if gm == null:
		b._gameplay_rng_stop("ENTITY_DEPLOY_RESOURCE")
		return
	# 60 关·史诗 / 随机驻守：默认 6000 储量撑不到后期 → 金矿储量放宽到 18000；自定义据守由子类覆写隔离
	if gm != null and _uses_extended_gold():
		gm.res_left = 18000.0
	# 两片木材林团收在寨内西侧经济区，不再压住北路转东山关的敌军来路。
	# 树干各占一个导航格，树被砍完后才释放通道。
	for c in TREE_GROVE_WEST + (Roads.WEST if three_roads else TREE_GROVE_REAR):
		if b.spawn_at("tree", SagaUnit.FACTION_LIANG, c) == null:
			b._gameplay_rng_stop("ENTITY_DEPLOY_TREE")
			return
	# 寨门占满五格，官军必须先破门。我方陆上英雄可经中间三格出关或回防。
	for spec in _stockade_layout():
		var gate: SagaUnit = b.spawn_at("stockade_gate", SagaUnit.FACTION_LIANG, spec[1])
		if gate == null:
			b._gameplay_rng_stop("ENTITY_DEPLOY_GATE")
			return
		if gate != null:
			gate.display_name = String(spec[2])
			gate.set_meta("liangshan_gate_id", String(spec[0]))
			gate.set_meta("scene_visual_only", true)
	var crew:Array=Roads.CREW if three_roads else [Vector2i(17, 35), Vector2i(18, 36), Vector2i(19, 35), Vector2i(17, 37), Vector2i(19, 37)]
	for c in crew:
		if b.spawn_at("lou_luo", SagaUnit.FACTION_LIANG, c) == null:
			b._gameplay_rng_stop("ENTITY_DEPLOY_WORKER")
			return
	if b.spawn_at("liang_dao", SagaUnit.FACTION_LIANG, Vector2i(17, 39)) == null:
		b._gameplay_rng_stop("ENTITY_DEPLOY_TROOP")
		return
	if b.spawn_at("liang_dao", SagaUnit.FACTION_LIANG, Vector2i(19, 39)) == null:
		b._gameplay_rng_stop("ENTITY_DEPLOY_TROOP")
		return


func on_start(b) -> void:
	if not b.gameplay_rng_fault().is_empty(): return
	if not _rng_owner_matches(b):
		b._gameplay_rng_stop("LEVEL_RNG_OWNER")
		return
	if _started:
		return
	# 单金矿只容一人实地开采：开局 1 金 4 木，且只下这一次命令。
	var workers: Array = []
	for u in b.units:
		if is_instance_valid(u) and u.is_worker and u.faction == SagaUnit.FACTION_LIANG:
			workers.append(u)
	if three_roads:
		Roads.open_economy(b,workers)
	else:
		for i in range(workers.size()):
			var kind := "gold" if i == 0 else "wood"
			var node = b.nearest_resource(workers[i].position, kind)
			if node == null:
				node = b.nearest_resource(workers[i].position, "")
			if node != null:
				workers[i].order_gather(node)
		b.msg("喽啰开始采办钱粮——采金伐木，扩充寨势。", 4.0)
	_wave = 0
	var ws: Array = _waves()
	if ws.is_empty() or not b.gameplay_rng_fault().is_empty(): return
	_wave_t = float(ws[0]["t"]) if not ws.is_empty() else 9999.0
	_wave_spawned = false
	_started = true
	_final_cleanup_last_alive = -1
	_final_cleanup_last_hp = -1.0
	_final_cleanup_contact = false
	_final_cleanup_positions.clear()
	_final_cleanup_quiet = 0.0
	_final_cleanup_tick = 0.0
	_final_cleanup_active = false
	march_log.clear()
	gate_falls.clear()
	Logbook.capture(b,0,march_log)


func allows_checkpoint_save(b) -> bool:
	# A unit may destroy the hall after this tick's level check. Never replace
	# a healthy save during the frame between the death and the defeat dialog.
	return is_instance_valid(hall) and hall.hp>0. and b.units.has(hall)


# 经典、双滩沿用历史逐波计时。可编辑的间隔保留一帧内的余量，
# 避免 1 秒被重复计成 31 帧，或 1.125 秒排满后逐波积累误差。
func _precise_schedule() -> bool:
	return Campaign.defense_random


# 末波军队在寨前持续交战时位置和总血都可能不变。只接收实扣生命或盾的事件，
# 不让与残敌无关的固守塔、候泊船或只有锁定动作的零攻击单位阻止寻路恢复。
func final_contact(enemy: SagaUnit) -> void:
	if _started and _wave >= presence_wave_total() and not enemy.is_building and not enemy.has_meta("fleet"):
		_final_cleanup_contact = true


func process(b, delta: float) -> void:
	if not b.gameplay_rng_fault().is_empty(): return
	if not _rng_owner_matches(b):
		b._gameplay_rng_stop("LEVEL_RNG_OWNER")
		return
	if hall == null or not is_instance_valid(hall) or hall.hp <= 0.0:
		b.lose("忠义堂被攻破，杏黄旗倒下了……")
		return
	if not _started:
		return
	var ws: Array = _waves()
	if ws.is_empty() or not b.gameplay_rng_fault().is_empty(): return
	if _wave < ws.size():
		# 定时出兵：到点就放，不等上一波被清完 → 波次叠加，密度大、间隔短
		var precise := _precise_schedule()
		var ticking := _wave_t > 0.0
		_wave_t -= delta
		if _wave_t <= (0.000001 if precise else 0.0):
			if not _spawn_wave(b, _wave):
				# 没有可用登陆格时暂停发波。等候时间不抵扣下一批的备战时间。
				_wave_t = 0.0
				return
			_wave += 1
			presence_changed.emit()
			if _wave < ws.size():
				# 极短/零间隔仍至多每个物理步出一波，不在一帧内堆叠整表。
				var carry := minf(0.0, _wave_t) if precise and ticking else 0.0
				_wave_t = maxf(0.0, float(ws[_wave]["t"]) + carry)
	else:
		var alive: int = b.enemies_alive()
		if alive == 0:
			# 末波也已出，且场上敌人尽灭 → 守住了
			b.win("官军围剿一波波尽数瓦解——梁山大寨，固若金汤！")
			return
		# 手动/托管共用的末波监测：每 2 秒看一次敌军数量、总生命、位置和有效交战。
		# 任一项真有推进就重置；连续 8 秒全无进展才显形/修路，手动模式也不会卡结算。
		_final_cleanup_tick -= delta
		if _final_cleanup_tick > 0.0:
			return
		_final_cleanup_tick = FINAL_CLEANUP_STEP
		var total_hp := 0.0
		var positions := {}
		var moved := false
		for e in b.units:
			if not (is_instance_valid(e) and e.faction == SagaUnit.FACTION_GUAN and e.hp > 0.0 \
					and not e.is_building and e.story_outcome == ""):
				continue
			if e.has_meta("fleet"):continue
			total_hp += e.hp
			var eid: int = e.entity_id
			positions[eid] = e.position
			if _final_cleanup_positions.has(eid) and e.position.distance_to(_final_cleanup_positions[eid]) > 32.0:
				moved = true
		# Naval escorts follow an independent return schedule, including the
		# offshore queue. Only a stalled land force should trigger scouts.
		alive=positions.size()
		if alive==0:return
		var engaged := _final_cleanup_contact
		_final_cleanup_contact = false
		var progressed := engaged or _final_cleanup_last_alive < 0 or alive != _final_cleanup_last_alive \
			or (_final_cleanup_last_hp >= 0.0 and total_hp < _final_cleanup_last_hp - 0.5) or moved
		_final_cleanup_last_alive = alive
		_final_cleanup_last_hp = total_hp
		_final_cleanup_positions = positions
		_final_cleanup_quiet = 0.0 if progressed else _final_cleanup_quiet + FINAL_CLEANUP_STEP
		if not _final_cleanup_active and _final_cleanup_quiet >= FINAL_CLEANUP_LOW_QUIET:
			_final_cleanup_active = true
			b.msg("末波连续 8 秒无进展，哨骑已标出残敌并修复其进攻路线……", 4.0)
		if _final_cleanup_active and not engaged:
			b.final_wave_cleanup()


func _dispatch_group(b, key: String, count: int, gate: Vector2i, target: Vector2, _index: int) -> Array:
	return b.spawn_group(key, count, SagaUnit.FACTION_GUAN, gate, target)


# Some old dispatches named a fixed number of fronts. Use neutral wording when
# that number conflicts with the deployed lanes. Do not edit authored or random waves.
func wave_message(wave: Dictionary, index: int) -> String:
	var line:=String(wave.get("msg",""))
	if not three_roads: return line
	var rotating:=defense_rotation and (index+1)%10!=0
	if rotating and line=="铁骑洪流，三面倾轧！": return "铁骑洪流，直扑关门！"
	if not rotating:
		match line:
			"两路夹攻，弓马齐至！":return "弓马齐至，官军压境！"
			"节度使徐京、王文德两路并进！":return "节度使徐京、王文德并进！"
			"李从吉与段鹏举率铁骑两路压境！":return "李从吉与段鹏举率铁骑压境！"
	return line

func _spawn_wave(b, i: int) -> bool:
	if not b.gameplay_rng_fault().is_empty(): return false
	if not _rng_owner_matches(b):
		b._gameplay_rng_stop("LEVEL_RNG_OWNER")
		return false
	var ws: Array = _waves()
	if ws.is_empty() or not b.gameplay_rng_fault().is_empty() or i < 0 or i >= ws.size(): return false
	var wave: Dictionary = ws[i]
	var required_ids: int = maxi(0, _cata_for(i))
	var capacity_scale: float = b.enemy_count_mult()
	var dispatch:=Roads.deploy_groups(self,wave["groups"],capacity_scale,i)
	for group in dispatch:
		var group_count := maxi(0,int(group[1]))
		if group_count > 9223372036854775807 - required_ids:
			b._gameplay_rng_stop("ENTITY_WAVE_COUNT")
			return false
		required_ids += group_count
	if not b.entity_ids_available(required_ids):
		b._gameplay_rng_stop("ENTITY_WAVE_CAPACITY")
		return false
	b.msg(Localize.format_text("【第 %d/%d 波】%s", [i + 1, ws.size(), wave_message(wave,i)]), 5.5)
	var hall_pos: Vector2 = b.map.cell_to_world(HALL)
	# 敌方倍率 e（「改变倍率」开启时）：非英雄小兵 数量×e（向下取整，至少1）；小兵+大将 血/攻按倍率放大。
	var ecnt:=capacity_scale
	for g in dispatch:
		var gate: Vector2i = GATES[clampi(int(g[2]), 0, GATES.size() - 1)]
		var key := String(g[0])
		var cnt := int(g[1])
		var spawned: Array = _dispatch_group(b, key, cnt, gate, hall_pos, i)
		if not b.gameplay_rng_fault().is_empty(): return false
		register_lane(spawned,int(g[2]),i)
		_arm_boss(spawned, _group_rank(g))
		for u in spawned:
			b.apply_enemy_scale(u)   # 血/攻×倍率（小兵+大将都乘）
	# 每波附带投石车：射程远、专破箭楼，轮换从一门压上（数量由 _cata_for 决定）
	var n_cata: int = _cata_for(i)
	if n_cata > 0:
		var cgate: Vector2i = GATES[i % GATES.size()]
		var scata: Array = _dispatch_group(b, "siege_cata", n_cata, cgate, hall_pos, i)
		if not b.gameplay_rng_fault().is_empty(): return false
		register_lane(scata,i%GATES.size(),i)
		for u in scata:
			b.apply_enemy_scale(u)
	_wave_spawned = true
	Logbook.capture(b,i+1,march_log)
	b.defense_event.emit("advance",hall_pos,{"wave":i+1,"total":ws.size(),"fronts":next_wave_forecast(ecnt)})
	return true


## 经济模式下英雄技能默认未学(rank0)不放招 → 给来犯的地方英雄自动学满，使其会自动施放招式
func _arm_boss(spawned: Array, rank := 2) -> void:
	if rank <= 0:
		return   # rank 0：敌将不学技能、不放招
	for u in spawned:
		if not (is_instance_valid(u) and u.is_hero):
			continue
		for s in range(u.slot_count()):
			if not bool(u.ability_slots[s]["passive"]):
				u.ability_slots[s]["rank"] = clampi(rank, 1, 2)


## 该兵组敌将的技能等级（0=不放招 / 1 / 2满级）。据守本体一律满级；自定义据守按 config 第 4 元。
func _group_rank(_g) -> int:
	return 2


## 该兵种是否为英雄/敌将（AI友好模式下不×3）。
func _wave_group_count(key: String, count: int, scale: float) -> int:
	return maxi(1, int(floor(count * scale))) if scale > 1.0 and not _is_hero_key(key) else count


func _is_hero_key(key: String) -> bool:
	var d: Variant = Defs.UNITS.get(key, {})
	return d is Dictionary and bool((d as Dictionary).get("hero", false))


func final_message(_remaining:int)->String:
	return "清剿残敌"


func top_status(b) -> String:
	var total := presence_wave_total()
	var enemies:int=b.enemies_alive()
	var phase := "整军备战"
	if _started and _wave < total:
		var seconds := int(ceil(maxf(_wave_t, 0.0)))
		phase = Localize.format_text("%d秒", seconds) if b.hud.shows_defense_forecast() else \
			Localize.format_text("%d秒·%s", [seconds, _next_attack_lanes()])
	elif _started:
		phase = final_message(enemies)
	return Localize.format_text("忠义堂防线 ｜ %d/%d波 ｜ %s ｜ 堂%d%% ｜ 敌%d", [
		_wave, total, phase,
		Logbook.health(hall),
		enemies])


func _next_attack_lanes() -> String:
	var ws := _waves()
	if _wave < 0 or _wave >= ws.size():
		return Localize.text("三路")
	var lanes: Array[String] = []
	for group in Roads.deploy_groups(self,ws[_wave].get("groups", []),1.,_wave):
		var lane := Localize.text(LANE_NAMES[clampi(int(group[2]), 0, GATES.size() - 1)])
		if lane not in lanes:
			lanes.append(lane)
	if _cata_for(_wave) > 0:
		var siege_lane := Localize.text(LANE_NAMES[_wave % GATES.size()])
		if siege_lane not in lanes:
			lanes.append(siege_lane)
	return "/".join(lanes)


func planned_waves() -> Array:
	return _wavelist_cache

func next_wave_forecast(scale: float) -> Array[Dictionary]:
	# This view is derived from the already initialized plan, including on restore.
	# Never call _waves() from presentation code.
	var lanes: Array[Dictionary] = []
	var plan := planned_waves()
	if not _started or _wave < 0 or _wave >= plan.size():
		return lanes
	for lane in GATES.size():
		lanes.append({"name": LANE_NAMES[lane], "cell": GATES[lane], "entrance":landing_origin(GATES[lane]),"groups": {}})
	for group in Roads.deploy_groups(self,plan[_wave].groups,scale,_wave):
		var lane := clampi(int(group[2]), 0, GATES.size() - 1)
		var unit_key := String(group[0])
		var count := int(group[1])
		var groups: Dictionary = lanes[lane].groups
		if count > 0:
			groups[unit_key] = int(groups.get(unit_key, 0)) + count
	var siege_count := _cata_for(_wave)
	if siege_count > 0:
		var groups: Dictionary = lanes[_wave % GATES.size()].groups
		groups["siege_cata"] = int(groups.get("siege_cata", 0)) + siege_count
	return lanes

# 与升级、死亡及工人结算同一时间步写入；交由关卡存档与结果界面一并读取。
const Logbook=preload("res://chronicle/defense/chronology.gd")
var march_log:=PackedInt32Array()
var gate_falls:Dictionary={}
var defense_totals:Dictionary={}
var tally_by_lane:Dictionary={}
var gate_warnings:Dictionary={}
var _first_contact:Dictionary={}

func tally(key:String,amount:=1.)->void:
	defense_totals[key]=float(defense_totals.get(key,0.))+amount

func register_lane(actors:Array,index:int,wave:int)->void:
	var lane:String=LANE_NAMES[clampi(index,0,2)]
	var row:Dictionary=tally_by_lane.get(lane,{"in":0,"dead":0})
	for actor in actors:
		if not is_instance_valid(actor):continue
		actor.set_meta("defense_lane",lane)
		actor.set_meta("defense_wave",wave+1)
		row["in"]+=1
	tally_by_lane[lane]=row

func on_unit_trained(b,u,_building)->void:
	if u.faction!=SagaUnit.FACTION_LIANG:return
	tally("trained")
	var returning:bool=u.is_hero and u._hero_leveled and b.hero_progress.has(u.key)
	if returning:tally("revived")
	b.defense_event.emit("recruit",u.position,{"unit":u,"returning":returning})

func on_unit_died(b,u)->void:
	if u.is_resource or u.is_summon:return
	if u.faction==SagaUnit.FACTION_GUAN:
		if u.is_hero:tally("boss")
		var lane:=str(u.get_meta("defense_lane",""))
		if tally_by_lane.has(lane):tally_by_lane[lane].dead+=1
		return
	if u.faction!=SagaUnit.FACTION_LIANG:return
	if not u.is_building:
		tally("fallen")
		return
	if u.has_meta("liangshan_gate_id"):
		var side:=str(u.get_meta("liangshan_gate_id"))
		var breaches:={"main":"山前关已破，回防忠义堂南面！","east":"东山关已破，回防忠义堂东面！","ford":"水寨关已破，回防忠义堂东南！"}
		b.msg(breaches.get(side,breaches.main),4.)
		gate_falls[side]=roundi(b.time_played)
		gate_warnings[side]=b.time_played+8.
		b.defense_event.emit("breach",u.position,{"gate":side})

func contact(b,u)->void:
	var id:="hall" if u==hall else str(u.get_meta("liangshan_gate_id",""))
	if id.is_empty():return
	gate_warnings[id]=b.time_played+4.
	var ratio:float=u.hp/maxf(1.,u.max_hp)
	var threshold:=3 if ratio<=.25 else (2 if ratio<=.5 else 1)
	if int(_first_contact.get(id,0))>=threshold:return
	_first_contact[id]=threshold
	if u.hp<=0.:return
	var what:String=["","遭袭","耐久不超过一半","告急"][threshold]
	b.msg("%s%s，剩余 %d%%。"%[u.display_name,what,ceili(100.*ratio)],3.)
	b.defense_event.emit("signal",u.position,{"gate":id,"tier":threshold})

func resume_without_chronicle(b)->void:
	# No 0.5 file recorded first contact, casualties by lane or sales. Do not
	# confuse the temporary opening deployment with these missing events.
	defense_totals={"legacy_since":roundi(b.time_played)}
	march_log.clear()
	Logbook.capture(b,Logbook.RESUME,march_log)

func next_wave_index()->int:
	return _wave if _started and _wave<planned_waves().size() else -1

func defense_report(b)->Dictionary:
	return preload("res://chronicle/defense/returns.gd").snapshot(b)

## 常规三路来袭与末波回填共享入口。名义鸭嘴滩格正好在寨门的五格占地内，
## 直接找最近空地会把部分人投放到寨内。以门洞外沿为边界，不额外抽随机数。
func landing_origin(gate:Vector2i)->Vector2i:
	if three_roads:return gate
	if gate==GATE_B:return Layout.RTS_EAST_GATE+Vector2i(4,0)
	return gate

func landing_cell(map:GameMap,gate:Vector2i,offset:Vector2i,profile:String)->Vector2i:
	if three_roads:return Roads.landing(map,gate,offset,profile)
	var center:=landing_origin(gate)
	var wanted:=center+offset
	if gate not in GATES:return map.nearest_open(wanted,profile)
	var outside:=Rect2i(0,0,map.w,map.h)
	var pad:=GameMap.footprint_half_for(float(Defs.UNITS.stockade_gate.radius))+1
	if gate==GATE_A:
		outside.size.y=Layout.RTS_TERRACE.position.y
	elif gate==GATE_B:
		outside.position.x=Layout.RTS_EAST_GATE.x+pad
		outside.size.x=map.w-outside.position.x
	else:
		outside.position.y=Layout.RTS_GATE.y+pad
		outside.size.y=map.h-outside.position.y
	wanted=wanted.clamp(outside.position,outside.end-Vector2i.ONE)
	if map.is_open_cell(wanted,profile) and _on_approach(map,wanted,profile):return wanted
	# 贴岸或新增建筑占格时，在同一侧取最近通路。先取与原落点相同的一环。
	for r in range(1,maxi(outside.size.x,outside.size.y)):
		var best:=Vector2i(-1,-1)
		var score:=INF
		for dy in range(-r,r+1):
			var stride:=1 if absi(dy)==r else 2*r
			for dx in range(-r,r+1,stride):
				var candidate:=wanted+Vector2i(dx,dy)
				if not outside.has_point(candidate) or not map.is_open_cell(candidate,profile) or not _on_approach(map,candidate,profile):continue
				var d:=Vector2(candidate-wanted).length_squared()+Vector2(candidate-center).length_squared()*.01
				if d<score:
					score=d
					best=candidate
		if best.x>=0:return best
	return Vector2i(-1,-1)

func _on_approach(map:GameMap,c:Vector2i,profile:String)->bool:
	# Exclude isolated patches of reeds in the water. Gate defenders and
	# construction are deliberately ignored until the unit actually marches.
	return profile!="land" or map.roads==null or map.roads.on_shore(map,c,HALL+Vector2i(0,4))
