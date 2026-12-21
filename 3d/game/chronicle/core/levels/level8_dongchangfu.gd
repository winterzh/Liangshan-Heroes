extends LevelBase
## 第66回：八路集中南门为地图压缩；宋江留山。三名内应实际穿过核验门洞。
const T := GameMap.T
const SOUTH_GATE := Vector2i(30,39)
const WICKET := Vector2i(33,39)
const CITY_CHECK := Vector2i(33,42)
const CITY_INSIDE := Vector2i(33,36)
const DISGUISE_CELL := Vector2i(38,47)
const OFFICER_CELL := Vector2i(23,28)
const PRISON_DOOR := Vector2i(19,20)
const PRISON_CHECK := Vector2i(19,24)
const PRISON_INSIDE := Vector2i(18,18)
const FIRE_CELL := Vector2i(35,16)
const TOWER_CELL := Vector2i(37,15)
const JAIL_CELL := Vector2i(17,16)
const JAIL_ACTION := Vector2i(19,19)
const EXIT_CELL := Vector2i(30,48)
const CACHE_CELL := Vector2i(43,28)
const EAST_ALLEY := Vector2i(43,18)
const CROWD_CELL := Vector2i(44,30)
const PEOPLE_CELL := Vector2i(43,31)
const PEOPLE_SAFE := Vector2i(49,31)
const MAIN_STREET_CELL := Vector2i(30,31)
const JAIL_LINE_CELL := Vector2i(20,24)
const ESCORT_KEYS := ["lu_zhishen","wu_song","liang_qiang","liang_gong"]
var stage := "approach"
var scout: SagaUnit
var strategist: SagaUnit
var gate: SagaUnit
var lu: SagaUnit
var shi: SagaUnit
var chai: SagaUnit
var yue: SagaUnit
var guards: Array = []
var patrols: Array = []
var outside_army: Array = []
var civilians: Array = []
var alarm := 0.0
var alarmed := false
var scout_cover := false
var officer_cover := false
var wicket_open := false
var prison_door_open := false
var rescued := false
var gate_open := false
var reinforcements_sent := false
var smoke_t := 0.0
var fire_fx_t := 0.0
var patrol_t := 0.0
var street_secured := false
var jail_secured := false
var first_pressure_line := ""
var street_pressure_debt := false
var jail_pressure_debt := false
var street_loss_t := 0.0
var jail_loss_t := 0.0
var street_recoveries := 0
var jail_recoveries := 0
var people_timing := ""
var open_assault := false
var prison_breached := false

func id() -> String: return "level8"
func title() -> String: return "智取大名府"
func subtitle() -> String: return "元宵潜入·翠云火号·里应外合"
func campaign_core_goal() -> String: return "救出卢俊义、石秀并让二人活着出城。可以潜入，也可以公开攻城劫牢。"
func story_contract_version() -> int: return 1
func campaign_story_goals() -> Array:
	return [
		{"id":"daming_infiltration","label":"时迁潜入，柴进、乐和由蔡福换装入牢","required_events":["daming_city_entered","daming_officer_cover","daming_chai_positioned","daming_yue_positioned"],"forbidden_events":["daming_open_assault"]},
		{"id":"daming_signal","label":"牢中内应就位后，时迁点燃翠云楼火号","required_events":["daming_fire_lit"],"forbidden_events":["daming_signal_missed"]},
		{"id":"daming_response","label":"鲁智深、武松从南门接应劫牢","required_events":["daming_gate_opened","daming_prisoners_freed"],"forbidden_events":["daming_gate_breached","daming_prison_breached"]},
	]
func map_w() -> int: return 60
func map_h() -> int: return 52
func map_theme() -> String: return "town"
func map_base() -> int: return T.GRASS
func camera_start_cell() -> Vector2i: return Vector2i(35,43)
func deploy_hint() -> String:
	return "原著路线是时迁越墙潜入，柴进、乐和由蔡福换装引入牢中；本关合并为侧门潜入。可依翠云楼火号里应外合，也可公开攻门。无论如何，卢俊义、石秀都要活着出城。"
func intro_lines() -> Array:
	return [
		{"who":"旁白","key":"narrator","text":"上元将近，大名府张灯结彩。宋江背疮渐愈，仍在山寨调养；吴用代领军马，派众好汉潜入城中，营救卢俊义与石秀。"},
		{"who":"时迁","key":"shi_qian","text":"我先越墙入城，元宵夜上翠云楼举火。柴大官人、乐和兄弟另去蔡福家，由他换旧衣、引入牢中接应。"},
		{"who":"吴用","key":"wu_yong","text":"以翠云楼火起为号。鲁智深、武松守住南门，接应牢里的兄弟；卢员外与石秀，务必一同救出！"},
		{"who":"军令","key":"narrator","text":"入城后分头行事，莫在巡守跟前久留。若身份受疑，先退到衣帽点或混入灯市人群，甩开盘查后再去办事。"}]

func paint_map(map: GameMap) -> void:
	map.fill_rect(0,0,60,52,T.FIELD)
	map.fill_rect(7,4,46,36,T.TOWN)
	map.fill_rect(7,4,46,1,T.CLIFF)
	map.fill_rect(7,4,1,36,T.CLIFF)
	map.fill_rect(52,4,1,36,T.CLIFF)
	for x in range(7,53):
		if (x < 29 or x > 31) and x != WICKET.x: map.set_cell_t(x,39,T.CLIFF)
	map.paint_path([Vector2(30,49),Vector2(30,39),Vector2(30,10)],1,T.ROAD)
	map.paint_path([Vector2(33,43),Vector2(33,34)],0,T.ROAD)
	map.paint_path([Vector2(14,25),Vector2(45,25)],1,T.ROAD)
	map.paint_path([Vector2(19,19),Vector2(19,25),Vector2(30,25)],1,T.ROAD)
	map.paint_path([Vector2(30,20),Vector2(35,20),Vector2(35,16)],1,T.ROAD)
	map.paint_path([Vector2(43,33),Vector2(43,28),Vector2(43,20),Vector2(35,20)],1,T.ROAD)
	map.fill_ellipse(Vector2(37,20),5,3,T.PLAZA)
	map.fill_ellipse(Vector2(19,19),4,3,T.PLAZA)
	for c in [Vector2i(13,11),Vector2i(24,11),Vector2i(45,11),Vector2i(12,30),Vector2i(23,32),Vector2i(45,35)]: map.fill_rect(c.x-1,c.y-1,3,3,T.HALL)
	map.fill_rect(36,14,3,3,T.HALL)
	map.fill_rect(15,13,7,1,T.CLIFF)
	map.fill_rect(15,13,1,8,T.CLIFF)
	map.fill_rect(21,13,1,8,T.CLIFF)
	map.fill_rect(15,20,7,1,T.CLIFF)
	map.set_cell_t(19,20,T.ROAD)
	map.fill_rect(16,14,2,3,T.HALL)

func decorate(map: GameMap) -> void:
	map.decor = [["town_house",Vector2i(13,11),92.0],["town_house",Vector2i(24,11),94.0],
		["town_house",Vector2i(45,11),96.0],["town_house",Vector2i(12,30),98.0],
		["town_house",Vector2i(23,32),88.0],["town_house",Vector2i(45,35),96.0],
		["cuiyun_tower",TOWER_CELL,184.0],["zhu_hall",JAIL_CELL,124.0],["prison_gate",PRISON_DOOR,90.0],
		["banner",Vector2i(28,43),74.0],["banner",Vector2i(32,43),74.0]]
