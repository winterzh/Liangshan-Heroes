extends LevelBase
## 江州劫法场：分路混入、李逵先动手、解救二人、白龙庙相遇水军、活着登船。
const T := GameMap.T
const SCAFFOLD := Vector2i(30, 18)
const PLAZA_C := Vector2i(30, 24)
const GATE_N := Vector2i(30, 4)
const GATE_E := Vector2i(54, 24)
const SPAWN_W := Vector2i(8, 30)
const SPAWN_S := Vector2i(24, 40)
const DOCK_C := Vector2i(10, 50)
const BAILONG := Vector2i(14, 43)
const YAMEN := Vector2i(30, 8)
const EXEC_TIME := 120.0
const RESCUE_R := 62.0
const BAILONG_R := 150.0
const DOCK_R := 125.0
const RESCUERS := ["chao_gai", "li_kui", "hua_rong", "yan_shun"]
const START_ARMY := [
	["chao_gai", Vector2i(8, 30)], ["li_kui", Vector2i(9, 31)],
	["hua_rong", Vector2i(7, 29)], ["yan_shun", Vector2i(24, 40)],
	["liang_dao", Vector2i(9, 29)], ["liang_dao", Vector2i(10, 30)],
	["liang_dao", Vector2i(10, 31)], ["liang_gong", Vector2i(7, 31)],
	["liang_dao", Vector2i(25, 40)], ["liang_dao", Vector2i(23, 41)],
	["liang_gong", Vector2i(24, 41)], ["liang_gong", Vector2i(25, 41)],
]
enum { APPROACH, BREAK_EXEC, RESCUE, RETREAT, EMBARK }
var st := APPROACH
var scaffold: SagaUnit
var song_bound: SagaUnit
var dai_bound: SagaUnit
var song_freed: SagaUnit
var dai_freed: SagaUnit
var chao: SagaUnit
var cai: SagaUnit
var rescuing_army: Array = []
var exec_timer := EXEC_TIME
var rescued_song := false
var rescued_dai := false
var wave1_done := false
var wave2_done := false
var wave3_done := false
var at_dock_started := false
var smoke_phase := 0
var smoke_t := 0.0
var escape_route := ""
var route_changed := false
var rear_guard: SagaUnit
var rear_guard_recalled := false
var recall_action_added := false
var route_pressure: Array = []
var pursuit_timer := -1.0
var pursuit_wave_done := false

func id() -> String: return "level2"
func title() -> String: return "江州劫法场"
func subtitle() -> String: return "黑旋风劫法场·白龙庙会好汉"
func campaign_core_goal() -> String: return "救下宋江、戴宗，并让二人活着登船。"
func story_contract_version() -> int: return 1
func campaign_story_goals() -> Array:
	return [
		{"id": "li_kui_first", "label": "候到行刑时刻，由李逵排头扑向刽子手", "required_events": ["jiangzhou_li_first"], "forbidden_events": ["jiangzhou_other_first"]},
		{"id": "free_both", "label": "在法场分别救下宋江、戴宗", "required_events": ["free_song", "free_dai"], "forbidden_events": []},
		{"id": "bailong_meeting", "label": "护送二人到白龙庙，与张顺、张横相会", "required_events": ["bailong"], "forbidden_events": ["jiangzhou_direct_dock"]},
		{"id": "named_survive", "label": "本关具名好汉全身脱险", "required_events": ["jiangzhou_named_survive"], "forbidden_events": ["jiangzhou_named_lost"]},
	]
func map_w() -> int: return 60
func map_h() -> int: return 58
func map_theme() -> String: return "town"
func map_base() -> int: return T.TOWN
func camera_start_cell() -> Vector2i: return Vector2i(22, 29)
func deploy_hint() -> String:
	return "可依原著分路混入、候李逵排头动手，也可由任一好汉提前劫法场。任务栏只负责定位现场，所有移动、交互与战斗均由玩家下令。救下宋江、戴宗并让二人活着登船即可通关；白龙庙会水军与具名好汉全员脱险另计演义印。"

func apply_overrides(defs: Dictionary, _abilities: Dictionary) -> void:
	defs["scaffold"]["captive"] = true
	defs["tavern"]["captive"] = true
	# 两位囚犯脱困时没有武器，不以魔幻技能替代撤离任务。
	for key in ["song_jiang", "dai_zong", "yan_shun", "zhang_shun", "zhang_heng"]:
		defs[key]["abilities"] = []
		defs[key]["ability"] = ""
		if key in ["song_jiang", "dai_zong"]:
			defs[key]["atk"] = 0
		defs[key]["aura"] = ""

func intro_lines() -> Array:
	return [
		{"who": "旁白", "key": "narrator", "text": "宋江题诗获罪，戴宗因假书败露，一同押赴江州法场。晁盖等扮作客商、脚夫，分路混入街市；李逵也独自赶来，要救宋江。"},
		{"who": "晁盖", "key": "chao_gai", "text": "先救二人脱了刀下，再杀开一条路。各自分开行走，莫先露了形迹。"},
		{"who": "李逵", "key": "li_kui", "text": "法刀要落了，俺先救哥哥！"},
		{"who": "行前提示", "key": "narrator", "text": "先分路靠近，李逵动手后众人救人。离开法场仍须保护宋江、戴宗；到白龙庙江边遇上驾船来的张顺等人，护送二人登船脱险。"},
	]

func paint_map(map: GameMap) -> void:
	# 整城以城镇砖地为底（map_base=TOWN）。
	# 浔阳江：西南角一片大水域 + 沿江岸
	map.fill_ellipse(Vector2(6, 52), 16, 10, T.WATER)
	map.fill_rect(0, 48, 60, 10, T.WATER, [T.TOWN])  # 城南临江一带补水
	# 江岸滩涂
	map.fill_ellipse(Vector2(12, 47), 14, 4, T.SHORE, [T.WATER])
	map.fill_rect(0, 45, 30, 3, T.SHORE, [T.TOWN])
	# 法场夯土广场（开阔硬地，等同 road 速度）—— 十字街口核心
	map.fill_ellipse(Vector2(PLAZA_C.x, PLAZA_C.y), 9, 7, T.PLAZA)
	# 刑台四周清出广场地（刑台占 2x2，置 PLAZA 周边）
	map.fill_ellipse(Vector2(SCAFFOLD.x, SCAFFOLD.y), 5, 4, T.PLAZA)
	# 十字主街：南北大街（衙门→刑台→广场→码头方向）与东西街
	map.paint_path([Vector2(GATE_N.x, GATE_N.y), Vector2(30, 12), Vector2(30, 18), Vector2(30, 26), Vector2(30, 34), Vector2(26, 40)], 1, T.ROAD)
	map.paint_path([Vector2(GATE_E.x, GATE_E.y), Vector2(46, 24), Vector2(38, 24), Vector2(30, 24), Vector2(22, 26), Vector2(14, 30)], 1, T.ROAD)
	# 西巷、南巷（好汉入场）通向广场
	map.paint_path([Vector2(SPAWN_W.x, SPAWN_W.y), Vector2(14, 28), Vector2(20, 26), Vector2(26, 25)], 1, T.ROAD)
	map.paint_path([Vector2(SPAWN_S.x, SPAWN_S.y), Vector2(26, 36), Vector2(28, 30), Vector2(30, 26)], 1, T.ROAD)
	# 通往码头的撤退街巷（广场西南 → 江岸码头）
	map.paint_path([Vector2(22, 28), Vector2(18, 34), Vector2(14, 40), Vector2(DOCK_C.x, DOCK_C.y - 2)], 1, T.ROAD)
	# 码头栈道（伸入江面的木栈）
	map.fill_rect(DOCK_C.x - 3, DOCK_C.y - 1, 7, 3, T.DOCK, [T.SHORE, T.WATER])
	map.fill_rect(DOCK_C.x - 1, DOCK_C.y + 1, 3, 3, T.DOCK, [T.WATER])
	# 市井屋舍街区：用 HALL（不可通行）成排堆出街巷迷宫感
	_paint_block(map, 14, 14, 4, 3)
	_paint_block(map, 40, 14, 5, 3)
	_paint_block(map, 42, 30, 5, 4)
	_paint_block(map, 16, 18, 3, 3)
	_paint_block(map, 38, 38, 4, 3)
	_paint_block(map, 6, 36, 3, 3)
	# 衙门台阶区（蔡九驻立的硬地）
	map.fill_rect(YAMEN.x - 3, YAMEN.y - 1, 7, 3, T.PLAZA)


## 成排市井屋舍（不可通行的 HALL 块，构成街巷），但留出已铺的 ROAD/PLAZA
func _paint_block(map: GameMap, x0: int, y0: int, bw: int, bh: int) -> void:
	for y in range(y0, y0 + bh):
		for x in range(x0, x0 + bw):
			var t := map.t_at(x, y)
			if t == T.TOWN or t == T.PLAZA:
				map.set_cell_t(x, y, T.HALL)


func decorate(map: GameMap) -> void:
	map.decor = [
		["hall", Vector2i(SCAFFOLD.x, SCAFFOLD.y), 78.0],          # 刑台
		["tower", Vector2i(YAMEN.x, YAMEN.y), 72.0],               # 衙门
		["banner", Vector2i(31, 22), 50.0], ["banner", Vector2i(29, 22), 50.0],
		["hall", Vector2i(15, 15), 64.0], ["hall", Vector2i(42, 15), 64.0],
		["hall", Vector2i(44, 31), 64.0], ["hall", Vector2i(39, 39), 64.0],
		["boat", Vector2i(DOCK_C.x, DOCK_C.y + 2), 72.0],          # 接应快船
		["bridge", Vector2i(DOCK_C.x, DOCK_C.y), 70.0],            # 码头栈道
		["rocks", Vector2i(4, 44), 48.0], ["rocks", Vector2i(20, 46), 46.0],
		["tent", Vector2i(28, 6), 56.0], ["tent", Vector2i(32, 6), 56.0],
	]
