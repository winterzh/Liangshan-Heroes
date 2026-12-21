extends LevelBase
## 第七十八至八十回：三次进兵分别部署，真实水路与山前陆路并用。
const T := GameMap.T
const Layout := preload("res://chronicle/core/liangshan_layout.gd")
const Landscape := preload("res://chronicle/core/liangshan_environment.gd")
const HALL_CELL := Vector2i(16,30)
const AMBUSH_E := Vector2i(36,25)
const AMBUSH_S := Vector2i(34,40)
const PRISONER_DOCK_LAND := Layout.DOCK+Vector2i(2,1)
const PRISONER_DOCK_WATER := PRISONER_DOCK_LAND+Vector2i(1,0)
const MAIN_LURE_CELL := Vector2i(41,26)
const MAIN_RETURN_CELL := Vector2i(41,41)
const SIDE_LURE_CELL := Vector2i(36,24)
const SIDE_AMBUSH_CELL := Vector2i(34,29)
const SIDE_RETURN_CELL := Vector2i(39,36)
const FIRE_PREP_CELL := Vector2i(41,39)
const FIRE_WIND_CELL := Vector2i(31,36)
const FIRE_LEADER_CELL := Vector2i(36,39)
const FIRE_NORTH_CELL := Vector2i(40,23)
const FIRE_SOUTH_CELL := Vector2i(40,30)
const FIRE_SAFE_CELL := Vector2i(42,47)
const FINAL_FLAG_CELL := Vector2i(34,51)
const FINAL_SEAL_CELL := Vector2i(39,48)
const FINAL_SCUTTLE_CELL := Vector2i(34,51)
const SCUTTLE_RANGE := 192.0
var stage := ""
var hall: SagaUnit
var gao: SagaUnit
var flagship: SagaUnit
var vanguard_headship: SagaUnit
var fleet: Array = []
var enemy_fleet: Array = []
var land_enemies: Array = []
var commanders: Array = []
var lure_started := false
var lure_complete := false
var transfer_done := false
var recovered_gao := false
var land_started := false
var elapsed := 0.0
var lure_route := ""
var fireboat: SagaUnit
var fire_escorts: Array = []
var fire_leader: SagaUnit
var wind_leader: SagaUnit
var fire_wind_ready := false
var fire_prepared := false
var fire_point := ""
var fire_lit := false
var fire_withdrawn := false
var port_sealed := false
var escort_suppressed := false
var hard_rushes := 0
var first_direct := false
var fire_direct := false
var final_direct := false
var final_direct_victory := false

func id() -> String: return "level5"
func title() -> String: return "三败高太尉"
func subtitle() -> String: return "港汊诱舰·火船破连舰·封港凿船"
func campaign_core_goal() -> String: return "守住忠义堂与中军，击退三次进兵。末战击退或击沉高俅座船即可；生擒押堂为演义目标。"
func story_contract_version() -> int: return 2
func campaign_story_goals() -> Array:
	return [
		{"id":"gao_lure","label":"先诱官船深入港汊，再以伏兵合击","required_events":["fleet_in_ambush"],"forbidden_events":["gao_first_direct"]},
		{"id":"gao_fire","label":"公孙胜祭风，刘唐领火船贴近相连官船举火，并护接应船撤出","required_events":["gongsun_wind","liu_tang_fire_leader","fireboat_prepared","fire_escort_safe"],"forbidden_events":["gao_fire_direct"]},
		{"id":"gao_land","label":"火攻后以岸上伏兵守住山前来路","required_events":["second_defeat"],"forbidden_events":[]},
		{"id":"gao_capture","label":"封港后由张顺凿船，生擒高俅并押回忠义堂","required_events":["port_sealed","flagship_scuttled","gao_captured"],"forbidden_events":["gao_escaped"]},
	]
func map_w() -> int: return 60
func map_h() -> int: return 60
func map_base() -> int: return T.WATER
func camera_start_cell() -> Vector2i: return Vector2i(32,39)
func deploy_hint() -> String: return "三次进兵都可按演义布置，也可直接迎战。诱舰、公孙胜祭风与刘唐举火、岸军追击、封港凿船和生擒押堂分别计演义印；专用人物或船只损失不会立即判负，现存兵力仍可正面击退官军。陆军不能下水，战船不能登岸。"
func intro_lines() -> Array:
	return [{"who":"旁白","key":"narrator","text":"童贯败归之后，高俅请命征讨梁山，调集水陆军马，拘刷船只。芦苇遮住了港汊，也藏住了梁山水军。"},
		{"who":"吴用","key":"wu_yong","text":"官船虽多，却不识这泊里的深浅。阮家兄弟先引他深入，水军伏在芦苇中，等号炮一响便合击；岸上人马守住来路。"},
		{"who":"宋江","key":"song_jiang","text":"众兄弟分守水陆，莫教官军逼近山寨。若拿住高俅，须留他性命，我还有话问他。"}]

func apply_overrides(defs: Dictionary, _abilities: Dictionary) -> void:
	for record in [["ruan_xiaoqi_boat","阮小七·哨船",760.0,85.0,26.0],["liu_tang_fireboat","刘唐·举火小船",760.0,85.0,26.0],["ruan_xiaoer_boat","阮小二·战船",950.0,62.0,34.0],
		["ruan_xiaowu_boat","阮小五·战船",950.0,62.0,34.0],["zhang_shun_boat","张顺·凿船小艇",720.0,80.0,24.0],
		["liangshan_warship","梁山水军战船",800.0,62.0,34.0],
		["imperial_warship","官军战船",600.0,45.0,30.0],["official_vanguard","丘岳、徐京、梅展·先锋头船",600.0,45.0,30.0],
		["gao_flagship","高俅座船",2100.0,38.0,42.0]]:
		var d: Dictionary = defs["guan_gong"].duplicate(true)
		d["name"]=record[1]; d["hp"]=record[2]; d["speed"]=record[3]; d["atk"]=record[4]
		d["range"]=180; d["radius"]=25; d["hero"]=false; d["building"]=false
		var vessel_key := String(record[0])
		var vessel_art := "liangshan_boat"
		if vessel_key == "gao_flagship": vessel_art = "gao_flagship"
		elif vessel_key == "imperial_warship": vessel_art = "official_warship"
		elif vessel_key == "official_vanguard": vessel_art = "official_vanguard"
		d["movement_profile"]="water"; d["art_variant"]=vessel_art; d["campaign_object"]=vessel_art
		d["ability"]=""; d["abilities"]=[]
		defs[record[0]]=d
