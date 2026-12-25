extends LevelBase
## 第 8 幕《三败高太尉》（C3-8 终幕重塑版）：水陆双线经营 + 火船连锁焚舰 + 十节度使名将 + 座船搁浅擒高俅。
## 结合 ChatGPT Batch 2 评审：压缩波次至 55s/145s/250s 并实装清波提前 10s 触发；官军战船 240 射程反岸塔白嫖；
## 拆东岸船坞减半第三批护航舰队；高俅座船带督战鼓光环（+15%攻速）与 25% 血搁浅（防一击秒跳）；
## 火船一键点燃（14% 瞬伤 + 1.0s 延迟不叠层连锁蔓延至多 4 船 + 7s 25% 灼烧）；十节度使率三路陆军；
## 座船搁浅后就近自动封港→张顺3.5秒自动凿船→返港自动上岸→岸军高速押堂（64速）即迎梁山终幕大捷！
const T := GameMap.T
const Support := preload("res://chronicle/core/campaign_support.gd")
const RELIEF_SHIPS := {
	"outer_harbor":[Vector2i(40,46),Vector2i(41,48)],
	"fire_wind":[Vector2i(43,45),Vector2i(45,46)],
	"naval_ambush":[Vector2i(48,42),Vector2i(47,45)],
}
const BANK_PAIRS := [Vector2i(27,29),Vector2i(24,42)]
const Naval := preload("res://chronicle/core/naval_production.gd")
const Layout := preload("res://chronicle/core/liangshan_layout.gd")
const HALL := Vector2i(18,30)
const YARD_SITE := Vector2i(27,46)
const LAND_POST := Vector2i(26,7)
const SEA_POST := Vector2i(55,34)
const LAND_FRONT := Vector2i(34,31)
const SEA_FRONT := Vector2i(39,44)
const CHAIN_FRONT := [Vector2i(40,43),Vector2i(44,43),Vector2i(40,45),Vector2i(44,45),Vector2i(42,44)]
const LANDING := Vector2i(20,49)
const LANDING_WATER := Vector2i(22,52)
const LIU_RETURN := Vector2i(20,52)
const WIND := Vector2i(29,38)
const FIRE_POINTS := [Vector2i(42,29),Vector2i(40,40)]
# 火圈只表示首次接火。延烧半径及撤退安全范围分别结算。
const FIRE_ZONE_RADIUS := preload("res://scripts/logic/mission.gd").IGNITION_RADIUS
const FIRE_BURN_DURATION := 7.0
const FIRE_SPREAD_DELAY := 1.0
const FIRE_SPREAD_RADIUS := 180.0
const FIRE_MAX_SPREAD := 4
const DRUM_AURA_SOURCE := 5801
const DRUM_AURA_RADIUS := 260.0
const SELECT_FIREBOAT := "gao_select_fireboat"
const IGNITE_BUTTON := "gao_ignite_now"
const PRISONER_ESCORT_RADIUS := 180.0
const SHORE_ESCORT_SPACING := 104.0
const PRISONER_WAITING := "高俅正在等待岸军护卫。已下达的行军命令会保留。"
const PRISONER_HANDOVER := HALL + Vector2i(0,4)
const ESCORT_PROMPT := "高俅已上岸！点「押送高俅回堂」调岸军护送至忠义堂前即可迎来终幕大捷！"
const FINISH_WAVES := "海鳅座船已搁浅！击退其余主力即可收兵通关。"
const CARRIER_PROMPT := "张顺凿穿海鳅船生擒高俅！驶回主码头即自动上岸交接！"
const UNDER_ESCORT := "岸军已出发，正押送高俅回忠义堂！"
const FIRE_SAFE := Vector2i(32,50)
const FIRE_WITHDRAW_SLOTS := [Vector2i(-1, -1), Vector2i(0, 1)]
const WITHDRAW_ESCORT_SHIPS := "gao_withdraw_escort_ships"
const RETURN_LIU_TANG := "gao_return_liu_tang"
const RECRUIT_LIU_TANG := "gao_recruit_liu_tang"
const WITHDRAW_ACTION := "gao_fire_withdraw"
const RETURN_ACTION := "gao_liu_return"
const WITHDRAW_PROMPT := "火船已引燃连锁大火！点「撤出接应船」令阮氏两船撤往安全水域即可保留火攻演义印。"
const RETURN_PROMPT := "双船已撤离！可点「送刘唐返港」让载他的原船回主码头下船。"
const SHIP_KEYS := ["ruan_xiaoqi_boat","ruan_xiaoer_boat","ruan_xiaowu_boat","zhang_shun_boat","liangshan_warship"]
const OPENING_OBJECTIVE := "首批约55秒出发，后两批约145与250秒（清波提前10秒来袭）。东岸船坞被毁将减半第三批护航舰队；官军战船240射程须以水军或火船正面破阵！"

var hall: SagaUnit
var song: SagaUnit
var flagship: SagaUnit
var fireboat: SagaUnit
# 只允许衔接上一次系统派出的撤离，不打断玩家另下的新军令。
var _carrier_withdraw_order := -1
var embarked_liu: SagaUnit
var liu_carrier: SagaUnit
var prisoner: SagaUnit
var carrier: SagaUnit
var workers: Array[SagaUnit] = []
var posts: Array[SagaUnit] = []
var support: Array[SagaUnit] = []
var generals: Array[SagaUnit] = []
var burn_targets: Array[SagaUnit] = []
var water_groups: Array = []
var land_groups: Array = []
var waves := [{"time":55.0,"sent":false,"warned":false},{"time":145.0,"sent":false,"warned":false},{"time":250.0,"sent":false,"warned":false}]
var elapsed := 0.0
var strategy_t := 0.0
var burn_left := 0.0
var burn_spread_t := 0.0
var scuttle_auto_t := 0.0
var production_t := [80.0,120.0]
var produced := [0,0]
var ai_spent_gold := 0
var ai_spent_wood := 0
var lure_started := false
var lure_cell := Vector2i(39,41)
var fire_prepared := false
var fire_lit := false
var fire_abandoned := false
var port_sealed := false
var flagship_disabled := false
var recovered := false
var landed := false
var capture_lost := false
var core_ready := false
var escort_warning := false
var burn_spread_done := false
var east_yard_halved := false
var victory := false
var end_button: Button

func id() -> String: return "level5"
func title() -> String: return "三败高太尉"
func subtitle() -> String: return "水陆双线·火焚连舰·擒高收官"
func economy_enabled() -> bool: return true
func start_gold() -> int: return 380
func start_wood() -> int: return 280
func base_pop_cap() -> int: return 48
func start_age() -> int: return 3
func hero_start_rank() -> int: return 1
func hero_cap() -> int: return 6
func fog_enabled() -> bool: return true
func auto_start_after_intro() -> bool: return true
func compact_mission_panel() -> bool: return true
func map_w() -> int: return 60
func map_h() -> int: return 60
func map_base() -> int: return T.WATER
func camera_start_cell() -> Vector2i: return Vector2i(23,37)
func story_contract_version() -> int: return 3

func allows_checkpoint_save(b) -> bool:
	if victory or b == null or b.phase != b.Phase.FIGHT:
		return false
	return alive(hall) and alive(song)

func campaign_core_goal() -> String:
	return "守住忠义堂与宋江，击退三批水陆主力与十节度使大将，打停高俅海鳅座船；可收兵大捷，亦可封港凿船生擒高俅押回堂前。"

func campaign_story_goals() -> Array:
	return [
		{"id":"gao_lure","label":"阮小七引活官船进入港汊伏区","required_events":["fleet_in_ambush"]},
		{"id":"gao_fire","label":"公孙胜祭风、刘唐登船举火，护两艘接应船撤离","required_events":["gongsun_wind","liu_tang_fire_leader","fireboat_prepared","fire_escort_safe"]},
		{"id":"gao_land","label":"击退岸军并拔除山前补给营","required_events":["gao_land_cleared","gao_land_post_destroyed"]},
		{"id":"gao_capture","label":"封港凿船、水上接俘、返航后押至忠义堂","required_events":["port_sealed","flagship_scuttled","gao_landed","gao_captured"],"forbidden_events":["gao_escaped"]},
	]

func campaign_briefing() -> Dictionary:
	return {
		"hero_key": "song_jiang",
		"partner_key": "wu_yong",
		"role_tag": "八幕终战 · 水陆协同 · 火船擒将",
		"core_goal": campaign_core_goal(),
		"threat": "十节度使王焕、梅展、张开、王文德、段鹏举率三批主力于55s/145s/250s压境（清波提前10秒）；官军战船240射程压制岸塔，高俅座船带+15%督战鼓光环！毁东岸船坞可减半三批护舰；刘唐备火后一键点燃连锁焚船；座船25%血搁浅后贴近自动封港凿船生擒高俅！",
		"fail_condition": "忠义堂失守或宋江阵亡。",
		"skills": ["song_rally", "song_banner", "song_fire", "song_lead"],
	}

func deploy_hint() -> String:
	return "水陆并进！首批55秒压境、清波提前10秒；英雄上限放宽至6员。毁东岸船坞可减半第三批护航战船；公孙胜祭风+刘唐备火后可一键引燃连锁大火；高俅座船25%血搁浅后，阮船与张顺贴近即自动封港凿船返航！"

func intro_lines() -> Array:
	var lines := [
		{"who":"旁白","key":"narrator","text":"童贯败归，高俅亲统十节度使王焕、梅展、张开、王文德、段鹏举，驾海鳅巨船水陆并进征讨梁山！八百里水泊迎来终幕决战！"},
		{"who":"吴用","key":"wu_yong","text":"高俅三路军马分别于55秒、145秒与250秒压境。官军战船240射程胜过岸楼，须以水军迎击；若先毁东岸官军船坞，第三批护航战船便折损过半！"},
		{"who":"刘唐","key":"liu_tang","text":"公孙先生祭风后我于码头登船备火，贴近连环官船与阮氏双船即可一键举火——瞬爆加7秒连锁烈焰，烧得官船人仰马翻！"},
		{"who":"宋江","key":"song_jiang","text":"先保忠义堂！打退三批主力，打停高俅座船，就可以收兵。若能把高俅亲自押到堂前，另记一功！"},
	]
	if Campaign.has_jiangzhou_rescue_record(Campaign.level_record("level2")):
		lines.insert(1, {"who":"宋江", "key":"song_jiang", "text":"江州白龙庙会齐以来，弟兄们百战不折。今日水陆齐心，叫高俅有来无回！"})
	return lines

func apply_overrides(defs: Dictionary, abilities: Dictionary) -> void:
	load("res://chronicle/core/levels/level5_liangshan.gd").new().apply_overrides(defs, abilities)
	Naval.configure(defs)
	defs.hall.produces = ["lou_luo","song_jiang","wu_yong","gongsun_sheng","liu_tang","lin_chong","hua_rong"]
	for key in SHIP_KEYS:
		defs[key].pop = 3
	defs.liu_tang_fireboat.pop = 0
	defs.liu_tang_fireboat.atk = 0
	defs.liu_tang_fireboat.name = "待装火具小船"
	# 官军战船 240 射程（高于岸上箭楼 215），防止岸塔无伤白嫖、迫使水军与火船正面交锋
	for skey in ["imperial_warship", "official_vanguard", "gao_flagship"]:
		defs[skey]["range"] = 240
	# 校准十节度使波次名将数值
	defs["wang_huan"]["hp"] = 460; defs["wang_huan"]["atk"] = 22; defs["wang_huan"]["speed"] = 92
	defs["mei_zhan"]["hp"] = 500; defs["mei_zhan"]["atk"] = 24; defs["mei_zhan"]["speed"] = 98
	defs["zhang_kai"]["hp"] = 420; defs["zhang_kai"]["atk"] = 22; defs["zhang_kai"]["speed"] = 88; defs["zhang_kai"]["range"] = 200
	defs["wang_wende"]["hp"] = 540; defs["wang_wende"]["atk"] = 25; defs["wang_wende"]["speed"] = 106
	defs["duan_pengju"]["hp"] = 540; defs["duan_pengju"]["atk"] = 25; defs["duan_pengju"]["speed"] = 106

func paint_map(map: GameMap) -> void:
	load("res://chronicle/core/levels/skirmish.gd").new().paint_map(map)
	map.set_meta("liangshan_hall_cell",HALL)
	# Northern land road skirts the east wall; never paints a hidden hole in it.
	Layout.paint(map)
	map.fill_rect(22,3,10,10,T.GRASS)
	map.paint_path([Vector2(LAND_POST),Vector2(30,14),Vector2(35,19),Vector2(35,31),Vector2(Layout.RTS_EAST_GATE)],1,T.ROAD)
	map.fill_rect(39,1,15,29,T.WATER)
	map.fill_rect(39,29,14,25,T.WATER)
	map.paint_path([Vector2(42,33),Vector2(37,37),Vector2(37,42),Vector2(40,44)],1,T.WATER)
	map.fill_rect(20,51,25,4,T.WATER)
	# Dedicated buildable shore beside, not on top of, the static main pier.
	map.paint_path([Vector2(18,45),Vector2(27,45)],1,T.ROAD)
	map.fill_rect(24,44,7,4,T.GRASS)
	map.fill_rect(23,48,10,7,T.WATER)
	map.fill_rect(54,31,5,8,T.GRASS)
	map.fill_rect(50,30,4,10,T.WATER)
	map.fill_rect(7,29,7,12,T.GRASS)
	map.fill_rect(33,26,5,8,T.GRASS)
	map.paint_path([Vector2(35,19),Vector2(LAND_FRONT),Vector2(Layout.RTS_EAST_GATE)],1,T.ROAD)
	map.fill_rect(HALL.x-1,HALL.y-1,3,3,T.HALL)

func decorate(map: GameMap) -> void:
	load("res://chronicle/core/levels/skirmish.gd").new().decorate(map)
	map.decor=map.decor.filter(func(d): return d[0]!="boat")

func alive(u) -> bool: return is_instance_valid(u) and u.hp > 0 and u.story_outcome == ""
func _count(group: Array) -> int: return group.filter(func(u): return alive(u)).size()

func _guard(b, key: String, cell: Vector2i, faction := 1) -> SagaUnit:
	var u: SagaUnit = b.spawn_at(key, faction, cell)
	if u == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return null
	u.set_stance(SagaUnit.STANCE_DEFEND)
	if u.movement_profile == "water":
		u.visual_scale = 1.2
	return u

func _resource(b, key: String, cell: Vector2i, amount: float) -> void:
	var u: SagaUnit = b.spawn_at(key, 0, cell)
	if u == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return
	u.res_left = amount

func deploy(b) -> void:
	hall = b.spawn_at("hall", 0, HALL)
	if hall == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return
	hall.display_name = "忠义堂"
	for pair in [["campaign_environment_route","zhongyi_hall"],["campaign_environment_state","default"],["campaign_environment_text_surface_id","level5_hall_plaque"],["campaign_environment_runtime_text","忠义堂"],["campaign_environment_static_visual",true]]:
		hall.set_meta(pair[0], pair[1])
	var _created_entity_1: SagaUnit = b.spawn_at("barracks", 0, Vector2i(24,37))
	if _created_entity_1 == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return
	song = b.spawn_at("song_jiang", 0, Vector2i(20,34))
	if song == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return
	for record in [["wu_yong",Vector2i(22,34)],["gongsun_sheng",Vector2i(23,34)],["liu_tang",Vector2i(21,36)]]:
		var u: SagaUnit = b.spawn_at(record[0], 0, record[1])
		if u == null:
			b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
			return
		u.set_stance(SagaUnit.STANCE_DEFEND)
	for i in range(6):
		var _created_entity_2: SagaUnit = b.spawn_at("lou_luo", 0, Vector2i(10+i, 31))
		if _created_entity_2 == null:
			b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
			return
		workers.append(_created_entity_2)
	var plan:=Support.selected(b.mission)
	for i in range(6):
		var spot:=Vector2i(28+i%2,30+i/2)
		var ahead:=plan=="shore_guard" and i<4
		if ahead: spot=Vector2i(30+i%2,31+i/2)
		if plan=="split_shores":spot=BANK_PAIRS[i%2]+Vector2i(i/2,0)
		var _created_entity_3: SagaUnit = _guard(b, "liang_qiang" if i < 3 else "liang_gong", b.map.nearest_open(spot), 0)
		if _created_entity_3 == null:
			b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
			return
		if ahead or plan=="split_shores":
			b.mission.events["gao_line_%d" % _created_entity_3.entity_id]=true
			_created_entity_3.order_hold_position()
	for c in [Vector2i(9,35), Vector2i(12,35), Vector2i(11,39)]:
		_resource(b, "gold_mine", c, 2600)
		if not b._gameplay_rng_issue.is_empty(): return
	for c in [Vector2i(8,28), Vector2i(10,26), Vector2i(13,25), Vector2i(8,40)]:
		_resource(b, "tree", c, 1900)
		if not b._gameplay_rng_issue.is_empty(): return
	_resource(b, "gold_mine", Vector2i(29,4), 4500)
	if not b._gameplay_rng_issue.is_empty(): return
	_resource(b, "tree", Vector2i(23,4), 2500)
	if not b._gameplay_rng_issue.is_empty(): return
	for record in [["ruan_xiaoqi_boat",Vector2i(35,49)],["ruan_xiaoer_boat",Vector2i(38,47)],["ruan_xiaowu_boat",Vector2i(40,50)],["zhang_shun_boat",Vector2i(25,53)]]:
		var relief_index:=["ruan_xiaoer_boat","ruan_xiaowu_boat"].find(record[0])
		var spot:Vector2i=record[1]
		if relief_index>=0 and RELIEF_SHIPS.has(plan):
			spot=RELIEF_SHIPS[plan][relief_index]
		var _created_entity_4: SagaUnit = _guard(b, record[0], spot, 0)
		if _created_entity_4 == null:
			b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
			return
		if relief_index>=0 and plan!="":
			# Defend this station without chasing the first patrol. H is
			# temporary. A permanent passive stance would also suppress
			# an explicit attack-move after the player took command.
			_created_entity_4.order_hold_position()
	fireboat = _guard(b, "liu_tang_fireboat", LANDING_WATER, 0)
	if fireboat == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return
	fireboat.passive = true
	fireboat.set_stance(SagaUnit.STANCE_PASSIVE)
	var _created_entity_5: SagaUnit = b.spawn_at("barracks", 1, LAND_POST)
	if _created_entity_5 == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return
	var _created_entity_6: SagaUnit = b.spawn_at("shipyard", 1, SEA_POST)
	if _created_entity_6 == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return
	posts = [_created_entity_5, _created_entity_6]
	posts[0].display_name = "山前补给营"
	posts[1].display_name = "东岸官军船坞"
	for c in [Vector2i(23,10), Vector2i(30,9)]:
		var tower: SagaUnit = b.spawn_at("arrow_tower", 1, c)
		if tower == null:
			b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
			return
		tower.display_name = "补给营护军箭楼"
	for wave in range(3):
		var water: Array = []
		for i in range([3,5,6][wave]):
			var cell := Vector2i(43+i%2*3, 23+i/2*3) if wave == 0 else Vector2i(43+i%2*3, 5+i/2*3) if wave == 1 else Vector2i(50+i%2*2, 15+i/2*3)
			var ship := _guard(b, "official_vanguard" if wave == 2 and i == 0 else "imperial_warship", cell)
			if ship == null:
				b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
				return
			ship.set_meta("gao_wave", wave)
			if wave == 2 and i == 0:
				ship.set_meta("campaign_flag_context", "chapter80_vanguard_headship")
			water.append(ship)
		water_groups.append(water)
		var land: Array = []
		for i in range([4,6,8][wave]):
			var key: String = "guan_qi" if wave == 2 and i < 3 else "guan_gong" if i % 3 == 2 else "guan_dao"
			var land_cell := Vector2i(34+i%2, 24+i/2) if wave == 0 else Vector2i(30+i%2, 13+i/2) if wave == 1 else Vector2i(23+i%3, 3+i/3)
			var _created_entity_7: SagaUnit = _guard(b, key, land_cell)
			if _created_entity_7 == null:
				b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
				return
			land.append(_created_entity_7)
		land_groups.append(land)
	# 十节度使波次名将：第1批王焕，第2批梅展+张开，第3批王文德+段鹏举
	for gspec in [
		["wang_huan", Vector2i(35, 23)],
		["mei_zhan", Vector2i(30, 12)],
		["zhang_kai", Vector2i(31, 12)],
		["wang_wende", Vector2i(24, 3)],
		["duan_pengju", Vector2i(26, 3)],
	]:
		var gu: SagaUnit = _guard(b, String(gspec[0]), gspec[1])
		if gu == null:
			return
		generals.append(gu)
	flagship = _guard(b, "gao_flagship", Vector2i(51,5))
	if flagship == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return
	flagship.visual_scale = 1.8
	flagship.defeat_outcome = "subdued"
	flagship.set_meta("campaign_flag_context", "chapter80_gao_flagship")
	pass

func on_start(b) -> void:
	b.faction_res[1] = {"gold": 560.0, "wood": 400.0}
	for i in range(workers.size()):
		var node = b.nearest_free_gold(workers[i].position, null, workers[i]) if i < 3 else null
		if node == null: node = b.nearest_resource(workers[i].position, "wood", workers[i])
		if node != null: workers[i].order_gather(node)
	b.mission.begin("gao_rts", "经营水寨 · 分守水陆", OPENING_OBJECTIVE)
	b.mission.enable_scrolling()
	b.mission.add_map_locator("东山关防线", LAND_FRONT)
	b.mission.add_map_locator("内港接战线", SEA_FRONT)
	b.mission.add_map_locator("南岸建船坞", YARD_SITE)
	b.mission.add_map_locator("北岸补给营", LAND_POST)
	b.mission.add_map_locator("东岸官军船坞", SEA_POST)
	b.mission.add_action("gao_lure_main", "阮小七：主港诱舰", Vector2i(42,31), ["ruan_xiaoqi_boat"], 1, 64)
	b.mission.add_action("gao_lure_side", "阮小七：侧汊诱舰", Vector2i(37,39), ["ruan_xiaoqi_boat"], 1, 64)
	b.mission.add_action("gao_wind", "公孙胜：祭风", WIND, ["gongsun_sheng"], 2, 64)
	b.mission.add_actor_locator("gao_wind", "gongsun_sheng")
	for cell in [YARD_SITE, LAND_POST, SEA_POST, LAND_FRONT, SEA_FRONT]:
		b.lit_cells[cell] = 25.0
	b.msg("水陆终战打响！首批约55秒出发（清波提前10秒）；毁东岸船坞可减半第三批护航战船，英雄上限已放宽至6员！", 10.0)

func _retry(b, key: String, text: String) -> void:
	if not b.mission.actions.has(key): return
	var a: Dictionary = b.mission.actions[key]
	a.done = false
	if is_instance_valid(a.button): a.button.disabled = false
	a.marker.show()
	b.mission.set_status(text)

func _hide_action(b, key: String) -> void:
	if not b.mission.actions.has(key): return
	var a: Dictionary = b.mission.actions[key]
	a.done = true
	a.marker.hide()
	if is_instance_valid(a.button): a.button.hide()

func _wave_generals(index: int) -> Array:
	if generals.size() < 5: return []
	match index:
		0: return [generals[0]]
		1: return [generals[1], generals[2]]
		_: return [generals[3], generals[4]]

func _wave_has_force(index: int) -> bool:
	return water_groups[index].any(func(u): return alive(u)) \
		or land_groups[index].any(func(u): return alive(u)) \
		or _wave_generals(index).any(func(u): return alive(u)) \
		or (index == 2 and alive(flagship))

func _send_wave(b, index: int) -> void:
	if waves[index].sent: return
	waves[index].sent = true
	if not _wave_has_force(index): return
	# 战略联动：若第三批出发前已毁东岸官军船坞，第三批护航战船直接减半（保留先锋头船与座船双护卫）
	if index == 2 and not alive(posts[1]) and not east_yard_halved:
		east_yard_halved = true
		for idx in [1, 2, 3]:
			if idx < water_groups[2].size() and alive(water_groups[2][idx]):
				water_groups[2][idx].take_damage(99999.0, song, false, true)
		b.msg("东岸官军船坞已毁！高俅第三批护航舰队未能齐装出海，护船数量折半！", 7.5)
	var guards := _flagship_guards() if index == 2 else []
	for slot in range(water_groups[index].size()):
		var u: SagaUnit = water_groups[index][slot]
		if not alive(u) or u in guards: continue
		var destination := lure_cell if index == 0 and lure_started else SEA_FRONT
		if index == 1 and slot < CHAIN_FRONT.size() and Naval.clear_water(b.map, CHAIN_FRONT[slot], u.radius):
			destination = CHAIN_FRONT[slot]
		u.set_stance(SagaUnit.STANCE_AGGRO)
		u.order_amove(b.map.cell_to_world(destination))
	for u in land_groups[index] + _wave_generals(index):
		if alive(u):
			u.set_stance(SagaUnit.STANCE_AGGRO)
			u.order_amove(b.map.cell_to_world(LAND_FRONT))
			u.order_amove(hall.position, true)
	if index == 2 and alive(flagship):
		flagship.order_amove(b.map.cell_to_world(Vector2i(44,40)))
		b.msg("高俅海鳅座船击鼓压港（周边官船+15%攻速）！将其打至25%血以下即搁浅停航！", 8.0)
	if not core_ready:
		b.mission.set_title(["第一败 · 王焕领兵压境","第二败 · 梅展张开连舰来犯","第三败 · 海鳅座船与节度使总攻"][index])
		_update_wave_objective(b)
	b.msg(Localize.format_text("第%d批水陆主力与十节度使名将出发！营寨与舰队持续保留。", (index + 1)), 7.0)

func _flagship_guards() -> Array:
	if water_groups.size() < 3 or water_groups[2].size() != 6: return []
	return [water_groups[2][4], water_groups[2][5]].filter(func(u): return alive(u))

func _flagship_guard_plan(b, side: int) -> Dictionary:
	if not is_instance_valid(flagship) or flagship.hp <= 0:
		return {"phase":"advance","goal":b.map.cell_to_world(SEA_FRONT)}
	var phase := "defend" if flagship_disabled else "escort" if waves[2].sent else "muster"
	var cell: Vector2i = b.map.world_to_cell(flagship.position)
	for offset in [Vector2i(side*2,2),Vector2i(side,2),Vector2i(0,2),Vector2i(side,1),Vector2i.ZERO]:
		var point: Vector2 = b.map.cell_to_world(cell+offset)
		if Naval.clear_water(b.map, cell+offset, 25) and b.map._segment_open(flagship.position, point, "water"):
			return {"phase":phase,"goal":point}
	return {"phase":phase,"goal":flagship.position}

func _flagship_guard_orders(b) -> void:
	var guards := _flagship_guards()
	for u in guards:
		if u.garrisoned or u.is_captive or u._taunt_t > 0: continue
		var goal: Vector2 = _flagship_guard_plan(b, -1 if water_groups[2][4] == u else 1).goal
		var sight: float = float(u.setup_def.get("sight", 8)) * GameMap.CELL
		if alive(u._target) and u._target.faction != u.faction and u.position.distance_to(u._target.position) <= sight and b.target_visible_to(u, u._target): continue
		if u.position.distance_to(goal) <= 80:
			if u._state != SagaUnit.ST_IDLE or u._target != null: u.order_stop()
			u._amove_dest = Vector2.ZERO
			u._idle_push_t = 0.0
			if u.stance != SagaUnit.STANCE_DEFEND: u.set_stance(SagaUnit.STANCE_DEFEND)
		elif u._state != SagaUnit.ST_AMOVE or u._amove_dest.distance_to(goal) > 96:
			u.order_amove(goal)

func _production(b, delta: float) -> void:
	if core_ready:
		return
	for lane in range(2):
		if not alive(posts[lane]) or produced[lane] >= [10,4][lane]:
			continue
		production_t[lane] -= delta
		if production_t[lane] > 0:
			continue
		var naval := lane == 1
		var key: String = "imperial_warship" if naval else "guan_gong" if produced[0] % 3 == 2 else "guan_dao"
		var price: Dictionary = b._defs.liangshan_warship if naval else b._defs.liang_gong if key == "guan_gong" else b._defs.liang_dao
		var cell: Vector2i = Naval.exit_cell(b, posts[lane], b._defs[key]) if naval else b.map.nearest_open(LAND_POST + Vector2i(0,3))
		if cell == Naval.INVALID or not b.faction_spend(1, int(price.cost_gold), int(price.cost_wood)):
			production_t[lane] = 1.0
			continue
		var u: SagaUnit = _guard(b, key, cell)
		if u == null:
			b.add_resources(int(price.cost_gold), int(price.cost_wood), 1)
			return
		u.set_meta("gao_source", lane)
		u.order_amove(b.map.cell_to_world(SEA_FRONT if naval else LAND_FRONT))
		if not naval:
			u.order_amove(hall.position, true)
		support.append(u)
		produced[lane] += 1
		ai_spent_gold += int(price.cost_gold)
		ai_spent_wood += int(price.cost_wood)
		production_t[lane] = float(price.train_time)

func _near(b, u, cell: Vector2i, radius: float) -> bool:
	return alive(u) and u.position.distance_to(b.map.cell_to_world(cell)) <= radius

func _enemy_near(b, p: Vector2, radius: float) -> bool:
	return b.units.any(func(u): return alive(u) and u.faction == 1 and not u.is_resource and not u.is_building and u.position.distance_to(p) < radius)

func _all_enemy_warships(b) -> Array:
	var ships: Array = []
	for u in b.units:
		if alive(u) and u.faction == 1 and u.movement_profile == "water" and not u.is_building:
			ships.append(u)
	return ships

func _fire_target_in_range(actor: SagaUnit, ship, b: Node) -> bool:
	return alive(ship) and ship.faction == SagaUnit.FACTION_GUAN and ship.movement_profile == "water" \
		and not ship.is_building and not ship.garrisoned \
		and ship.position.distance_squared_to(actor.position) <= FIRE_ZONE_RADIUS * FIRE_ZONE_RADIUS \
		and (b == null or (ship._invis_t <= 0.0 and b.is_visible_world(ship.position)))

# Apply current sight before picking the preferred wave, so a hidden linked hull
# cannot suppress an exposed fallback target.
func _fire_targets(actor, b: Node = null) -> Array:
	if not alive(actor): return []
	var hits: Array = water_groups[1].filter(func(u): return _fire_target_in_range(actor, u, b))
	if not hits.is_empty():
		return hits
	# 若二批连船已清或混合接战，亦允许点燃火区内的其他敌舰（永不卡死一键举火）
	for g in [water_groups[0], water_groups[2], support]:
		for u in g:
			if not hits.has(u) and _fire_target_in_range(actor, u, b):
				hits.append(u)
	if not flagship_disabled and not hits.has(flagship) and _fire_target_in_range(actor, flagship, b):
		hits.append(flagship)
	return hits

func _fire_escorts(b, actor) -> Array:
	if not alive(actor): return []
	return [b.find_unit("ruan_xiaoer_boat"), b.find_unit("ruan_xiaowu_boat")].filter(func(u): return alive(u) and u.position.distance_to(actor.position) <= 240.0)

func _visible_fire_target_count(b) -> int:
	return _fire_targets(fireboat, b).size()

func _fire_next_step(b, visible_targets: int, escorts: int) -> String:
	if visible_targets == 0 and not waves[1].sent:
		return "第二批连船尚未出发。可留火船在安全水域，等连船驶近后一键举火。"
	if visible_targets == 0:
		return "先侦察并贴近官船，待船身进入火圈再举火。"
	if escorts < 2:
		return "让阮小二、阮小五两艘接应船靠近火船，即可一键点燃连锁大火。"
	return "火攻就绪！点击「立即点燃火船」攻击已标记的官船。"

func draw_tactical_overlay(b, overlay: Node2D) -> void:
	if b.phase != b.Phase.FIGHT:
		return
	# 高俅海鳅座船督战鼓光环范围指示
	if alive(flagship) and not flagship_disabled and b.is_visible_world(flagship.position):
		var drum_ring := PackedVector2Array()
		drum_ring.resize(33)
		for idx in range(drum_ring.size()):
			drum_ring[idx] = b.to_screen(flagship.position + Vector2.from_angle(TAU * idx / 32.0) * DRUM_AURA_RADIUS)
		overlay.draw_polyline(drum_ring, Color(0.95, 0.35, 0.25, 0.45), 2.0, true)
	# 火船燃烧范围圈
	if fireboat in b.selection and _can_select_fireboat(b):
		var targets := _fire_targets(fireboat, b)
		var ready := not targets.is_empty() and _fire_escorts(b, fireboat).size() == 2
		var ring := PackedVector2Array()
		ring.resize(33)
		for index in range(ring.size()):
			var offset := Vector2.from_angle(TAU * index / 32.0) * FIRE_ZONE_RADIUS
			ring[index] = b.to_screen(fireboat.position + offset)
		var color := Color(1.0, 0.76, 0.24, 0.96) if ready else Color(0.98, 0.54, 0.29, 0.60)
		overlay.draw_polyline(ring, color, 3.0 if ready else 2.0, true)
		for ship: SagaUnit in targets:
			var center: Vector2 = b.to_screen(ship.position)
			var radius := maxf(16.0, ship.radius + 6.0)
			overlay.draw_arc(center, radius, 0.0, TAU, 24, Color(0.16, 0.10, 0.06, 0.92), 5.0, true)
			overlay.draw_arc(center, radius, 0.0, TAU, 24, color, 3.0, true)

func _fire_hint(b) -> String:
	var visible_targets := _visible_fire_target_count(b)
	var escorts := _fire_escorts(b, fireboat).size()
	var count := Localize.format_text("瞬爆目标%d艘 · 接应船到位%d/2。", [visible_targets, escorts])
	if not alive(fireboat):
		return count
	return count + "\n" + Localize.text(_fire_next_step(b, visible_targets, escorts))

func _escort_ships(b) -> Array:
	return [liu_carrier, b.find_unit("ruan_xiaowu_boat")]

func _withdraw_crew(b) -> Array:
	return _escort_ships(b).filter(func(ship): return _near(b, ship, FIRE_SAFE, 120))

func arrival_wait(b, key: String, actor) -> String:
	match key:
		WITHDRAW_ACTION:
			if _withdraw_crew(b).size() != 2:
				return "等两艘接应船到齐"
			if _enemy_near(b, b.map.cell_to_world(FIRE_SAFE), 230):
				return "先清退附近官船"
		RETURN_ACTION:
			if actor != _liu_return_ship() or not _near(b, actor, LIU_RETURN, 64):
				return "等刘唐返港"
			if _enemy_near(b, b.map.cell_to_world(LANDING), 180):
				return "先清退码头守军"
	return ""


func can_start_manual_mission_action(b, action_id: String) -> bool:
	return action_id != WITHDRAW_ACTION or b.hud.touch_ui or _withdraw_crew(b).size() == 2

func _fire_route_ships(b, button_id: String) -> Array:
	if b.hud.touch_ui:
		return []
	var withdrew: bool = b.mission.has_event("fire_escort_safe")
	var missed: bool = b.mission.story_goals.get("gao_fire", {}).get("state", "") == "missed"
	var withdrawing := button_id == WITHDRAW_ESCORT_SHIPS
	if withdrawing and (not fire_lit or withdrew or missed or fire_abandoned):
		return []
	if not withdrawing and not withdrew and not missed:
		return []
	var action_id := WITHDRAW_ACTION if withdrawing else RETURN_ACTION
	var action: Dictionary = b.mission.actions.get(action_id, {})
	if action.is_empty() or action.done or not String(action.get("blocked_reason", "")).is_empty():
		return []
	var ships: Array = _escort_ships(b) if withdrawing else [_liu_return_ship()]
	return ships if ships.all(func(ship): return b.mission._valid_action_actor(ship, action)) else []

func _can_select_fireboat(b) -> bool:
	return fire_prepared and not fire_lit and not fire_abandoned \
		and alive(fireboat) and fireboat.faction == SagaUnit.FACTION_LIANG and not fireboat.garrisoned and not fireboat.is_captive \
		and b.mission.story_goals.get("gao_fire", {}).get("state", "") == "pending"

func _sync_fire_route_button(b, button_id: String, label: String, tooltip: String, available: bool) -> void:
	var button: Button = b.mission.find_level_button(button_id)
	if not available:
		if button != null:
			button.get_parent().remove_child(button)
			button.queue_free()
	elif button == null:
		button = b.mission.add_level_button(button_id, label, tooltip)
		button.get_parent().move_child(button, 0)
		b.mission.reveal_primary_level_button()

func _offers_liu_tang_recruitment(b) -> bool:
	return b.phase == b.Phase.FIGHT and not b.hud.touch_ui and alive(hall) \
		and b.mission.has_event("liu_tang_lost") and not hall._train_queue.has("liu_tang") \
		and b.count_alive(SagaUnit.FACTION_LIANG, "liu_tang") == 0

func _sync_recruit_liu_tang_button(b) -> void:
	var button: Button = b.mission.find_level_button(RECRUIT_LIU_TANG)
	if not _offers_liu_tang_recruitment(b):
		if button != null:
			button.get_parent().remove_child(button)
			button.queue_free()
	elif button == null:
		button = b.mission.add_level_button(RECRUIT_LIU_TANG, "付费重募刘唐",
			"在忠义堂按正常价格排队重募刘唐。完成后，他将在岸上出阵。")
		button.get_parent().move_child(button, 0)
		b.mission.reveal_primary_level_button()

func _recruit_liu_tang(b) -> void:
	if _offers_liu_tang_recruitment(b) and b.queue_train(hall, "liu_tang"):
		_sync_recruit_liu_tang_button(b)
		b.mission.set_feedback("刘唐已加入忠义堂的训练队列。")

func _order_fire_route(b, button_id: String) -> void:
	if not b._gameplay_rng_issue.is_empty():
		return
	var withdrawing := button_id == WITHDRAW_ESCORT_SHIPS
	var action_id := WITHDRAW_ACTION if withdrawing else RETURN_ACTION
	var ships := _fire_route_ships(b, button_id)
	if ships.is_empty() or b.mission.active_action_id == action_id:
		return
	var action: Dictionary = b.mission.actions[action_id]
	var marker: Vector2 = b.map.cell_to_world(action.cell)
	var movers: Array = []
	var targets: Array[Vector2] = []
	var busy := false
	for index in range(ships.size()):
		var ship: SagaUnit = ships[index]
		if (ship.mission_order_active or ship.mission_order_arrival_t > 0.0) \
				and ship.mission_order_target == marker:
			continue
		# 双船一进安全圈即算撤离。此时阮小二可能还有几步才停稳。
		var completing_withdrawal: bool = not withdrawing and ship == liu_carrier and b.mission.has_event("fire_escort_safe") \
				and ship._order_serial == _carrier_withdraw_order and ship._state in [SagaUnit.ST_MOVE, SagaUnit.ST_IDLE] \
				and _near(b, ship, FIRE_SAFE, 120)
		if ship._hold_order_active or ship._patrolling or ship._target != null or not ship._queue.is_empty() \
				or ship._action_queue_busy() or (not completing_withdrawal and (ship._state != SagaUnit.ST_IDLE \
				or ship.mission_order_active or ship.mission_order_arrival_t > 0.0)):
			busy = true
			continue
		var cell: Vector2i = action.cell
		if withdrawing:
			cell += FIRE_WITHDRAW_SLOTS[index]
		var target: Vector2 = b.map.cell_to_world(cell)
		var path: PackedVector2Array = b.map.find_path(ship.position, target, ship.faction, ship.movement_profile)
		if path.is_empty() or path[-1].distance_to(marker) > float(action.reach) \
				or not b.map._segment_open(path[-1], marker, ship.movement_profile):
			b.mission.set_feedback("暂时走不到旗标。请清开道路或手动改道。")
			return
		movers.append(ship)
		targets.append(target)
	if movers.is_empty():
		if busy:
			b.mission.set_feedback(Localize.format_text("当前没有待令船只。改派可先选船按 %s 停止。", Settings.key_label("stop")))
		return
	if not b.mission.can_tap_action(movers, marker):
		return
	b._stamp_manual(movers)
	for index in range(movers.size()):
		movers[index].order_move(targets[index])
		if withdrawing and movers[index]==liu_carrier:
			_carrier_withdraw_order=movers[index]._order_serial
	b._stamp_mission_move(movers, marker)
	var feedback := "载刘唐的船已启程返港。"
	if withdrawing:
		feedback = "两艘接应船正驶往安全水域。" if movers.size() == 2 else "已派一艘接应船驶向安全水域。"
	b.mission.set_feedback(feedback)
	Sfx.play("order")

func _liu_return_ship() -> SagaUnit:
	if not is_instance_valid(embarked_liu): return null
	var ship = liu_carrier if fire_lit else fireboat
	return ship if alive(ship) else null

func refresh_restored_liu_return(b) -> void:
	var ship := _liu_return_ship()
	var action: Dictionary = b.mission.actions.get(RETURN_ACTION, {})
	if ship != null and not action.is_empty() and not action.done and not action.has("blocked_reason") and action.actors != [ship.key]:
		b.mission.update_action_actors(RETURN_ACTION, [ship.key])
	_update_wave_objective(b)

func _fire_aftermath(withdrew: bool, can_return: bool) -> String:
	if withdrew:
		return "双船已撤离，火攻演义保留。可让阮小二送刘唐返港下船。" if can_return else "双船已撤离，火攻演义保留。"
	return "火攻未成。普通战船可继续迎敌，载刘唐的船可返港下船。" if can_return else "火攻未成，继续用普通战船迎敌。"

func _liu_loss_text(b) -> String:
	if not fire_lit:
		return "搭载刘唐的船只损失，刘唐失散；可在忠义堂正常付费重新集结，火攻不再能补办。"
	if b.mission.has_event("fire_escort_safe"):
		return "刘唐随阮小二船失散。已完成的火攻演义保留，可在忠义堂付费重新集结刘唐。"
	return "阮小二船在撤离前沉没，刘唐失散。火攻演义未成，可在忠义堂付费重新集结刘唐。"

func unit_tactical_hint(b, u) -> String:
	if not is_instance_valid(u): return ""
	if u == flagship and alive(flagship) and not flagship_disabled:
		return Localize.text("高俅海鳅座船 · 督战鼓光环（周边官船+15%攻速）\n打至25%血以下即搁浅停航，随后可封港凿船擒高俅！")
	if u.faction == 1 and _flagship_guards().has(u):
		return Localize.text("座船护航 · 随座船集结与推进\n毁东岸官军船坞可减半第三批护航战船。")
	if u.faction == 1 and water_groups.size() > 1 and u in water_groups[1]:
		return Localize.text("第二批连环战船 · 怕火攻连锁焚烧\n令刘唐火船贴近并点「立即点燃火船」即可重创整片连舰！")
	if u.faction != 0: return ""
	if u == prisoner and alive(prisoner) and not capture_lost:
		return Localize.text(PRISONER_WAITING if prisoner_waiting_for_escort(b, prisoner)
			else "已有岸军护卫。可押回忠义堂前迎来终幕大捷！")
	if u.key not in ["liu_tang","liu_tang_fireboat","ruan_xiaoer_boat","ruan_xiaowu_boat"]: return ""
	if b.mission.has_event("gao_liu_returned") and u.key == "liu_tang":
		return Localize.text("刘唐已返港，可继续指挥岸军。")
	if b.mission.has_event("liu_tang_lost"):
		return Localize.text("刘唐已重新集结，可继续指挥岸军。" if alive(b.find_unit("liu_tang")) else _liu_loss_text(b))
	var withdrew: bool = b.mission.has_event("fire_escort_safe")
	if withdrew or fire_abandoned or b.mission.story_goals.get("gao_fire",{}).get("state","") == "missed":
		return Localize.text(_fire_aftermath(withdrew, u == _liu_return_ship()))
	if fire_lit:
		var prompt := "接应船已到安全区%d/2。等双船停稳，击退附近官船即可。"
		return Localize.format_text(prompt, _withdraw_crew(b).size())
	if fire_prepared:
		return _fire_hint(b)
	if not b.mission.has_event("gongsun_wind"):
		return Localize.text("公孙胜先到祭风标记；刘唐随后码头备火。\n备火后贴近官船即可一键点燃连锁烈焰。")
	return Localize.format_text("刘唐到码头备火需60木，当前%d木。\n待装火具小船须留在主码头。", [int(b.wood)])

func _fire_unavailable(b, reason: String) -> void:
	if b.mission.has_event("fire_escort_safe"): return
	if not b.mission.miss_story_goal("gao_fire", reason): return
	for action in ["gao_wind","gao_prepare","gao_fire_0","gao_fire_1","gao_fire_withdraw"]:
		b.mission.block_action(action, reason)

func _liu_landing_cell(b) -> Vector2i:
	if not is_instance_valid(embarked_liu): return Naval.INVALID
	for r in range(3):
		for y in range(-r, r+1):
			for x in range(-r, r+1):
				if maxi(absi(x), absi(y)) != r: continue
				var cell := LANDING + Vector2i(x, y)
				var point: Vector2 = b.map.cell_to_world(cell)
				if not b.map.is_open_cell(cell, "land"): continue
				if b.units.any(func(u): return alive(u) and not u.garrisoned and u.position.distance_to(point) < u.radius + embarked_liu.radius + 4): continue
				return cell
	return Naval.INVALID

func _disembark_liu(b, actor) -> void:
	if not is_instance_valid(embarked_liu) or embarked_liu.story_outcome != "embarked": return
	if actor != _liu_return_ship() or not _near(b, actor, LIU_RETURN, 64) or _enemy_near(b, b.map.cell_to_world(LANDING), 180):
		_retry(b, "gao_liu_return", "请把搭载刘唐的原船驶到返港标记，先清开码头附近官军。")
		return
	var cell := _liu_landing_cell(b)
	if cell == Naval.INVALID:
		_retry(b, "gao_liu_return", "码头岸上没有安全空位，请移开部队或清理阻挡后再下船。")
		return
	var hero = embarked_liu
	embarked_liu = null
	liu_carrier = null
	hero.story_outcome = ""
	hero.position = b.map.cell_to_world(cell)
	hero.order_stop()
	hero.passive = false
	hero.set_stance(SagaUnit.STANCE_DEFEND)
	hero.show()
	hero.queue_redraw()
	actor.remove_meta("carried_story_person")
	if not fire_lit:
		actor.remove_meta("story_commander")
		actor.resolve_story("retreated")
	if not b.mission.has_event("fire_escort_safe"):
		fire_abandoned = true
		_fire_unavailable(b, "刘唐已返港放弃本次火攻；火具耗材不退，可继续指挥岸军、造普通战船。")
	b.mission.mark("gao_liu_returned", "刘唐已由原船返港下船，保留生命、成长和装备，可重新指挥岸军。")
	b.hud.update_selection_panel(b.selection)

func _execute_fire_ignite(b, actor: SagaUnit, action_key := "") -> void:
	if fire_lit or not fire_prepared or fire_abandoned or actor != fireboat or not alive(actor):
		return
	var near := _fire_targets(actor, b)
	var escorts := _fire_escorts(b, actor)
	if near.is_empty() or escorts.size() != 2:
		var message := _fire_next_step(b, near.size(), escorts.size())
		if not action_key.is_empty():
			_retry(b, action_key, message)
		else:
			b.mission.set_feedback(message)
		return
	var two: SagaUnit = escorts[0]
	fire_lit = true
	if b.mission.has_event(Support.PREFIX+"fire_wind") and not b.mission.has_event(Support.SPENT):
		for ship in escorts: ship.apply_move_boost(1.28,9.0)
		b.mission.mark(Support.SPENT,"借火乘风，两艘接应船加速九秒。")
	burn_left = FIRE_BURN_DURATION
	burn_spread_t = FIRE_SPREAD_DELAY
	burn_spread_done = false
	burn_targets.clear()
	liu_carrier = two
	two.set_meta("carried_story_person", "刘唐")
	b.mission.update_action_actors("gao_liu_return", ["ruan_xiaoer_boat"])
	# 14% 最大生命值瞬时火爆 + 减速 + 7 秒 25% 持续灼烧 + 1.0s 后向邻舰不叠层蔓延（最多 4 船）
	b._spawn_ground_fire(actor.position, FIRE_ZONE_RADIUS, 120.0, FIRE_BURN_DURATION, actor, 1, "gao_fireboat")
	for u in near:
		if alive(u):
			u.take_damage(u.max_hp * 0.14, actor)
			u.apply_slow(0.35, FIRE_BURN_DURATION)
			if alive(u) and not burn_targets.has(u):
				burn_targets.append(u)
	var keep_command: bool = b.selection == [actor] and not b.is_armed()
	actor.set_meta("ship_state", "disabled")
	actor.resolve_story("retreated")
	if keep_command and b.selection.is_empty():
		b.select_members(escorts, false)
	_hide_action(b, "gao_fire_0")
	_hide_action(b, "gao_fire_1")
	b.mission.mark("gao_fire_lit", "刘唐引燃火船！瞬爆重创连环官船，1秒后烈焰还将连锁蔓延邻舰7秒！")
	b.mission.add_action("gao_fire_withdraw", "阮氏接应船：撤出险水", FIRE_SAFE, ["ruan_xiaoer_boat","ruan_xiaowu_boat"], 1, 64)
	b.msg("火船轰然引爆！连环官船瞬间受创并起火，1秒后将连锁蔓延邻舰！速撤阮氏接应船！", 7.5)
	_update_wave_objective(b)

func _tick_fire_burn(b, dt: float) -> void:
	if burn_left <= 0.0:
		if not burn_targets.is_empty():
			burn_targets.clear()
		return
	burn_left = maxf(0.0, burn_left - dt)
	burn_targets = burn_targets.filter(func(u): return alive(u))
	if not burn_spread_done:
		burn_spread_t -= dt
		if burn_spread_t <= 0.0:
			burn_spread_done = true
			var added := 0
			var candidates := _all_enemy_warships(b)
			var seeds := burn_targets.duplicate()
			for cand in candidates:
				if added >= FIRE_MAX_SPREAD: break
				if burn_targets.has(cand) or not alive(cand): continue
				var adjacent := seeds.any(func(s): return is_instance_valid(s) and cand.position.distance_to(s.position) <= FIRE_SPREAD_RADIUS)
				if adjacent:
					burn_targets.append(cand)
					added += 1
					cand.take_damage(cand.max_hp * 0.08, liu_carrier if alive(liu_carrier) else song)
					cand.apply_slow(0.35, maxf(2.0, burn_left))
					b._spawn_ground_fire_quiet(cand.position, 64.0, 40.0, maxf(2.0, burn_left), liu_carrier if alive(liu_carrier) else song, 1, "gao_fireboat")
			if added > 0:
				b.msg(Localize.format_text("借风火势蔓延！又引燃%d艘邻近官军战船！", added), 5.0)
	var credit: SagaUnit = liu_carrier if alive(liu_carrier) else song
	for u in burn_targets.duplicate():
		if alive(u):
			var dmg: float = u.max_hp * (0.25 / FIRE_BURN_DURATION) * dt
			u.take_damage(dmg, credit)
	burn_targets = burn_targets.filter(func(u): return alive(u))
	if burn_left <= 0.0:
		burn_targets.clear()

func on_mission_action(b, key: String, actor) -> void:
	if fire_abandoned and key in ["gao_wind","gao_prepare","gao_fire_0","gao_fire_1","gao_fire_withdraw"]: return
	match key:
		"gao_liu_return":
			_disembark_liu(b, actor)
		"gao_lure_main","gao_lure_side":
			if lure_started or _count(water_groups[0]) == 0:
				return
			lure_started = true
			lure_cell = Vector2i(39,43) if key == "gao_lure_main" else Vector2i(37,42)
			_send_wave(b, 0)
			for u in water_groups[0]:
				if alive(u):
					u.order_amove(b.map.cell_to_world(lure_cell))
			b.msg("阮小七引得官船追入港汊！把哨船退回主力后方，水军合击歼敌！", 7.0)
		"gao_wind":
			b.mission.mark("gongsun_wind", "公孙胜祭风借火，刘唐可在主码头登船备火！")
			b.mission.add_action("gao_prepare", "刘唐：码头备火登船", LANDING, ["liu_tang"], 2, 48)
			b.mission.add_actor_locator("gao_prepare", "liu_tang")
		"gao_prepare":
			if fire_prepared:
				return
			if not _near(b, fireboat, LANDING_WATER, 80) or b.wood < 60:
				_retry(b, key, "待装火具小船需在主码头水面，另需60木备火。")
				return
			b.add_resources(0, -60)
			fire_prepared = true
			embarked_liu = actor
			# 登船后可接着指挥这条船。读条期间切到别处作战时，保持玩家的选区。
			var keep_command: bool = b.selection == [actor] and not b.is_armed() and not b._dragging
			actor.resolve_story("embarked")
			fireboat.display_name = "刘唐·举火小船"
			fireboat.set_meta("story_commander", "liu_tang")
			if keep_command and b.selection.is_empty():
				b.select_members([fireboat], false)
			b.mission.mark("liu_tang_fire_leader", "刘唐带引火物登上主码头小船。")
			b.mission.mark("fireboat_prepared", "火船备妥！驶近官船并带两艘阮船护航后点「立即点燃火船」即可！")
			for i in range(FIRE_POINTS.size()):
				var action_id := "gao_fire_%d" % i
				b.mission.add_action(action_id, "刘唐：外港举火" if i == 0 else "刘唐：内港举火", FIRE_POINTS[i], ["liu_tang_fireboat"], 1.5, 48)
				b.mission.actions[action_id].settle_margin = 12.0
			b.mission.add_action("gao_liu_return", "刘唐：原船返港下船", LIU_RETURN, ["liu_tang_fireboat"], 1.5, 48)
			b.msg("火船已备妥！贴近连环官船与阮氏接应船，点「立即点燃火船」即可一键引爆连锁烈焰！", 7.0)
			_update_wave_objective(b)
		"gao_fire_0","gao_fire_1":
			_execute_fire_ignite(b, actor, key)
		"gao_fire_withdraw":
			if _withdraw_crew(b).size() != 2 or _enemy_near(b, b.map.cell_to_world(FIRE_SAFE), 230):
				_retry(b, key, "两艘接应船都需回到南侧安全水域，并先压退230距离内的官船。")
				return
			b.mission.mark("fire_escort_safe", "两艘阮氏接应船和刘唐安全撤出险水！")
			_hide_action(b, "gao_fire_withdraw")
		"gao_seal":
			if capture_lost or port_sealed or not flagship_disabled:
				return
			if _enemy_near(b, flagship.position, 260):
				_retry(b, key, "座船已搁浅，但周围仍有官船；先清开水面即可封港。")
				return
			port_sealed = true
			_hide_action(b, "gao_seal")
			b.mission.mark("port_sealed", "阮氏水军封锁搁浅座船外侧港口！张顺贴近座船3.5秒即自动凿船擒高俅！")
			b.mission.add_action("gao_scuttle", Localize.text("张顺：凿船接俘"), b.map.world_to_cell(flagship.position) + Vector2i(-3,0), ["zhang_shun_boat"], 3, 64)
		"gao_scuttle":
			if capture_lost or recovered or not port_sealed:
				return
			if actor.position.distance_to(flagship.position) > 160 or _enemy_near(b, actor.position, 200):
				_retry(b, key, "张顺须贴近搁浅座船，先清开靠船处的官军。")
				return
			recovered = true
			carrier = actor
			_hide_action(b, "gao_scuttle")
			actor.set_meta("carried_story_person", "高俅")
			actor.display_name = "张顺·押送高俅"
			flagship.set_meta("ship_state", "disabled")
			flagship.queue_redraw()
			b.mission.mark("flagship_scuttled", CARRIER_PROMPT)
			b.mission.add_action("gao_land", "押送艇：主码头交接", LANDING_WATER, ["zhang_shun_boat"], 1, 40)
			# 自动引导张顺返航主码头（玩家可随时手控改道）
			if actor._state == SagaUnit.ST_IDLE:
				actor.order_move(b.map.cell_to_world(LANDING_WATER))
		"gao_land":
			if capture_lost or landed or not recovered or actor != carrier:
				return
			if not _near(b, actor, LANDING_WATER, 80) or _enemy_near(b, b.map.cell_to_world(LANDING), 160):
				_retry(b, key, "押送艇需抵主码头水面，岸上交接地须安全。")
				return
			var replacement: SagaUnit = b.spawn_at("gao_qiu", 0, LANDING)
			if replacement == null:
				b._gameplay_rng_stop("ENTITY_REQUIRED_REPLACEMENT")
				return
			prisoner = replacement
			landed = true
			_hide_action(b, "gao_land")
			actor.remove_meta("carried_story_person")
			actor.display_name = "张顺·凿船小艇"
			prisoner.display_name = "高俅·待押堂"
			prisoner.art_variant = "gao_qiu_captured"
			prisoner.is_hero = false
			prisoner.is_cavalry = false
			prisoner.is_noncombat = true
			prisoner.base_speed = 64.0
			prisoner.atk = 0
			prisoner.hp = 180
			prisoner.max_hp = 180
			prisoner.ability = ""
			prisoner.ability_slots.clear()
			prisoner.aura = ""
			prisoner.setup_def = prisoner.setup_def.duplicate(true)
			prisoner.setup_def["pop"] = 0
			prisoner.set_stance(SagaUnit.STANCE_PASSIVE)
			var briefing := "高俅已上岸！选中他和岸军一同押往忠义堂前即可终幕大捷！" if b.hud.touch_ui else ESCORT_PROMPT
			b.mission.mark("gao_landed", briefing)
			b.mission.add_map_locator(Localize.text("押俘终点 · 忠义堂前"), PRISONER_HANDOVER)
			_sync_prisoner_escort_button(b)

func _capture_failed(b, reason: String) -> void:
	if capture_lost: return
	capture_lost = true
	b.mission.mark("gao_escaped", reason + Localize.text("；仍可打停座船、击退三批主力取得大捷通关。"))
	for key in ["gao_seal","gao_scuttle","gao_land"]:
		b.mission.block_action(key, reason)
	_sync_prisoner_escort_button(b)
	if core_ready: _update_withdrawal_briefing(b)

func _is_shore_guard(guard: SagaUnit) -> bool:
	return alive(guard) and guard.faction == SagaUnit.FACTION_LIANG and guard.story_outcome == "" \
		and not guard.is_building and not guard.is_worker and not guard.is_noncombat \
		and not guard.garrisoned and not guard.is_captive and guard.movement_profile == "land"

func prisoner_waiting_for_escort(b, unit: SagaUnit) -> bool:
	if unit != prisoner or not landed or capture_lost:
		return false
	return not b.units_near(unit.position, PRISONER_ESCORT_RADIUS).any(func(guard):
		return _is_shore_guard(guard) and guard.position.distance_to(unit.position) < PRISONER_ESCORT_RADIUS)

func wait_for_shore_escort(b, mover: SagaUnit) -> bool:
	if mover == prisoner:
		return prisoner_waiting_for_escort(b, mover)
	var link: Variant = mover.get_meta(SagaUnit.SHORE_ESCORT_ORDER, [])
	if not alive(prisoner) or capture_lost or not _is_shore_guard(mover) \
			or not link is Array or link != [prisoner.entity_id, prisoner._order_serial, mover._order_serial]:
		mover.remove_meta(SagaUnit.SHORE_ESCORT_ORDER)
		return false
	if prisoner._state != SagaUnit.ST_MOVE or mover._path_i >= mover._path.size():
		return false
	var gap: Vector2 = mover.position - prisoner.position
	var step: Vector2 = mover._path[mover._path_i] - mover.position
	return gap.length_squared() >= SHORE_ESCORT_SPACING * SHORE_ESCORT_SPACING and gap.dot(step) > 0.0

func _sync_prisoner_escort_button(b) -> void:
	var button: Button = b.mission.find_level_button("gao_escort")
	if not landed or capture_lost or not alive(prisoner) or b.mission.has_event("gao_captured"):
		if button != null: button.queue_free()
	elif button == null and not b.hud.touch_ui:
		button = b.mission.add_level_button("gao_escort", "押送高俅回堂", "派附近一名空闲岸军与高俅高速同行至忠义堂前。")
		button.get_parent().move_child(button, 0)
		b.mission.set_guidance(ESCORT_PROMPT)
		b.mission.reveal_primary_level_button()

func _order_prisoner_escort(b) -> void:
	if not landed or capture_lost or not alive(prisoner) or b.mission.has_event("gao_captured") or not b._gameplay_rng_issue.is_empty():
		return
	var destination: Vector2 = b.map.cell_to_world(PRISONER_HANDOVER)
	if prisoner._state == SagaUnit.ST_MOVE and prisoner._home.distance_to(destination) < 100.0 \
			and not prisoner_waiting_for_escort(b, prisoner):
		b.mission.set_feedback("高俅正在押送途中。")
		return
	var guard: SagaUnit
	var closest := PRISONER_ESCORT_RADIUS
	for candidate: SagaUnit in b.units_near(prisoner.position, PRISONER_ESCORT_RADIUS):
		if not _is_shore_guard(candidate) or candidate._state != SagaUnit.ST_IDLE or candidate._target != null \
				or not candidate._queue.is_empty() or candidate.stance == SagaUnit.STANCE_HOLD or candidate._patrolling \
				or candidate._action_queue_busy() or candidate.waiting_manual_mission_arrival():
			continue
		var distance := candidate.position.distance_to(prisoner.position)
		if distance < closest:
			guard = candidate
			closest = distance
	if guard == null:
		b.center_camera_cell(b.map.world_to_cell(prisoner.position))
		b.mission.set_feedback("附近没有空闲岸军。让一名岸军到高俅身边待命，再点押送。", 4.0)
		return
	var group := [guard, prisoner]
	var targets: Array = b._formation_targets(group, destination)
	var pace: float = b._group_speed_cap(group)
	b._stamp_manual(group)
	guard.order_move(targets[0], false, pace)
	prisoner.order_move(targets[1], false, pace)
	var link := [prisoner.entity_id, prisoner._order_serial, guard._order_serial]
	guard.set_meta(SagaUnit.SHORE_ESCORT_ORDER, link)
	prisoner.set_meta(SagaUnit.SHORE_ESCORT_ORDER, link)
	b.select_members(group, false)
	Sfx.play("order")
	b.mission.set_feedback(UNDER_ESCORT)

func _capture_completed(b) -> bool:
	return not capture_lost and landed and recovered and port_sealed and is_instance_valid(prisoner) and prisoner.hp>0.0 \
		and b.mission.has_event("gao_captured") and not b.mission.has_event("gao_escaped")

func _update_withdrawal_briefing(b) -> void:
	var title := "主力已退 · 收兵或押俘"
	var objective := "三批主力与海鳅座船已破，可直接收兵大捷；也可贴近搁浅座船自动封港凿船生擒高俅！"
	if capture_lost:
		title = "主力已退 · 收兵通关"
		objective = "核心目标已达成，生擒路线已失去条件。可直接点击收兵通关。"
	elif _capture_completed(b):
		objective = "高俅已押抵忠义堂！点击「收兵通关」即可结算。"
	elif landed:
		if prisoner_waiting_for_escort(b, prisoner):
			objective = "高俅正在等待岸军护卫。令护卫靠近即可押回忠义堂，也可直接收兵。"
		elif is_instance_valid(prisoner) and prisoner.has_meta(SagaUnit.SHORE_ESCORT_ORDER):
			objective = UNDER_ESCORT
		else:
			objective = "高俅已上岸！点「押送高俅回堂」押抵忠义堂即大结局，也可直接收兵。"
	elif recovered:
		# 允许手控改道，不能假定押送艇仍在自动返航。
		objective = CARRIER_PROMPT
	elif port_sealed:
		objective = "港口已封！张顺贴近搁浅座船3.5秒即自动凿船生擒高俅，也可直接收兵。"
	if b.mission.stage_title != title: b.mission.set_title(title)
	if b.mission.objective != objective: b.mission.set_objective(objective)

func _core_threats_clear() -> bool:
	return flagship_disabled and _count(generals)==0 and water_groups.all(func(group): return _count(group) == 0) and land_groups.all(func(group): return _count(group) == 0)

func _finish(b) -> void:
	if victory or b.phase != b.Phase.FIGHT or not _core_threats_clear() or not alive(hall) or not alive(song): return
	victory = true
	var captured := _capture_completed(b)
	if not captured:
		if b.mission.has_event("gao_captured"):
			_capture_failed(b, "押俘所需小艇或俘虏损失")
		b.mission.mark("gao_basic_victory", "三败高太尉，海鳅巨船搁浅，梁山水泊大捷！")
	b.win("梁山水陆大捷，高俅已押抵忠义堂！" if captured else "三批主力已退，海鳅座船搁浅，梁山水陆大捷！")

func _wave_objective(b) -> String:
	if waves[2].sent:
		if not flagship_disabled:
			return "高俅海鳅座船击鼓压港（周边官船+15%攻速）！集火将其打至25%血以下即搁浅！"
		if capture_lost or _capture_completed(b): return FINISH_WAVES
		if landed:
			if prisoner_waiting_for_escort(b, prisoner): return PRISONER_WAITING
			if is_instance_valid(prisoner) and prisoner.has_meta(SagaUnit.SHORE_ESCORT_ORDER): return UNDER_ESCORT
			return ESCORT_PROMPT
		if recovered: return CARRIER_PROMPT
		if port_sealed: return "阮氏水军封锁搁浅座船外侧港口！张顺贴近座船3.5秒即自动凿船擒高俅！"
		return "海鳅座船已搁浅！清退余部后阮船与张顺贴近即可封港凿船擒高俅。"
	var withdrew: bool = b.mission.has_event("fire_escort_safe")
	var fire_available: bool = not fire_abandoned and not withdrew \
		and b.mission.story_goals.get("gao_fire",{}).get("state","") != "missed"
	if not fire_available and _liu_return_ship() != null:
		if withdrew and not b.hud.touch_ui:
			return RETURN_PROMPT
		return _fire_aftermath(withdrew, true)
	if fire_available:
		if fire_lit:
			return "火船已点燃！令两艘阮氏接应船撤到安全水域。" if b.hud.touch_ui else WITHDRAW_PROMPT
		if fire_prepared and alive(fireboat):
			return _fire_next_step(b, _visible_fire_target_count(b), _fire_escorts(b, fireboat).size())
	if waves[1].sent:
		if fire_available and _count(water_groups[1]) > 0:
			return "第二批连船与梅展、张开已压境！可用刘唐火船一键连锁焚舰，或以舰队正面对决。"
		return "岸军守住东山关，战船迎击内港！拔除东岸船坞可减半第三批护航战船！"
	if waves[0].sent:
		var can_lure: bool = _count(water_groups[0]) > 0 and not b.mission.has_event("fleet_in_ambush")
		return "首批王焕与官船已来犯！阮小七可引活官船入港汊合击，岸军迎击东山关。" if can_lure else "补齐岸军与舰队，可拔北岸营断陆援、拔东岸船坞减半第三批护舰！"
	return OPENING_OBJECTIVE

func _wave_warning(b, index: int) -> String:
	match index:
		0:
			return "第一批（节度使王焕）约18秒后出发！岸军守东山关，阮小七可前出诱舰。"
		1:
			var fire_goal: Dictionary = b.mission.story_goals.get("gao_fire", {})
			if not fire_lit and not fire_abandoned and fire_goal.get("state", "") != "missed" and _count(water_groups[1]) > 0:
				return "第二批连环战船（梅展、张开）约20秒后出发！可备火船等待一键焚舰！"
			return "第二批水陆主力（梅展、张开）约20秒后出发！备好舰队与岸军迎敌。"
		_:
			if flagship_disabled:
				return "第三批余部约20秒后出发！座船已搁浅，清退余敌即可收兵。"
			return "第三批总攻（高俅座船与王文德、段鹏举）约20秒后出发！毁东岸船坞可使护舰减半！"

func _update_wave_objective(b) -> void:
	_sync_recruit_liu_tang_button(b)
	_sync_fire_route_button(b, IGNITE_BUTTON, "立即点燃火船",
		"贴近官船，让阮氏双船接应。火圈内的官船先起火，1 秒后延烧邻船。", _can_select_fireboat(b))
	_sync_fire_route_button(b, SELECT_FIREBOAT, "选中 · 刘唐火船",
		"定位火船，查看接应船到位情况和一键举火条件。", _can_select_fireboat(b))
	_sync_fire_route_button(b, WITHDRAW_ESCORT_SHIPS, "撤出接应船",
		"派待令接应船驶向安全水域。两船到齐并压退附近官船后保留火攻演义印。", not _fire_route_ships(b, WITHDRAW_ESCORT_SHIPS).is_empty())
	_sync_fire_route_button(b, RETURN_LIU_TANG, "送刘唐返港",
		"派载刘唐的原船返回主码头。靠岸并清开登陆点后，刘唐即可下船再战。", not _fire_route_ships(b, RETURN_LIU_TANG).is_empty())
	if core_ready: return
	var objective := _wave_objective(b)
	if b.mission.objective != objective: b.mission.set_objective(objective)

func _tick_auto_capture(b, step_dt: float) -> void:
	if not flagship_disabled or capture_lost:
		return
	if not port_sealed and is_instance_valid(flagship) and not _enemy_near(b, flagship.position, 260.0):
		for key in ["ruan_xiaoer_boat", "ruan_xiaowu_boat"]:
			var ruan: SagaUnit = b.find_unit(key)
			if alive(ruan) and ruan.position.distance_to(flagship.position) <= 200.0:
				on_mission_action(b, "gao_seal", ruan)
				break
	if port_sealed and not recovered and is_instance_valid(flagship):
		var zs: SagaUnit = b.find_unit("zhang_shun_boat")
		if alive(zs) and zs.position.distance_to(flagship.position) <= 160.0 and not _enemy_near(b, zs.position, 200.0):
			scuttle_auto_t += step_dt
			if scuttle_auto_t >= 3.5:
				on_mission_action(b, "gao_scuttle", zs)
		else:
			scuttle_auto_t = maxf(0.0, scuttle_auto_t - step_dt)
	if recovered and not landed and alive(carrier):
		if _near(b, carrier, LANDING_WATER, 80.0) and not _enemy_near(b, b.map.cell_to_world(LANDING), 160.0):
			on_mission_action(b, "gao_land", carrier)

func _shore_relief(b) -> void:
	if b.mission.has_event(Support.SPENT):return
	var cover:bool=b.mission.has_event(Support.PREFIX+"shore_guard")
	if not cover and not b.mission.has_event(Support.PREFIX+"split_shores"):return
	var team:Array[SagaUnit]=[]
	var engaged:=false
	for u in b.units:
		if not alive(u) or u.faction!=0 or u.key not in ["liang_qiang","liang_gong"] or not b.mission.has_event("gao_line_%d" % u.entity_id):continue
		if cover:
			team.append(u)
			if u._combat_cool>0.0: engaged=true
		elif u.manual_order_active and u._path_i<u._path.size():
			var start:Vector2i=b.map.world_to_cell(u.position)
			var dest:Vector2i=b.map.world_to_cell(u._path[-1])
			if (start.y<=33 and dest.y>=39) or (start.y>=39 and dest.y<=33):team.append(u)
	if team.is_empty() or (cover and not engaged):return
	for u in team:
		if cover: u.apply_damage_reduction(0.25,6.0)
		else: u.apply_move_boost(1.25,8.0)
	b.mission.mark(Support.SPENT,"岸军接防，前队获得六秒掩护。" if cover else "分守两岸，换防人马加速八秒。")


func process(b, delta: float) -> void:
	if victory or not alive(hall) or not alive(song):
		return
	elapsed += delta
	_production(b, delta)
	if not b._gameplay_rng_issue.is_empty(): return
	# 座船 <= 25% 血立即搁浅停航（防爆发伤害秒跳残局擒将体验）
	if not flagship_disabled and alive(flagship) and flagship.hp <= flagship.max_hp * 0.25:
		flagship.resolve_story("subdued")
	strategy_t -= delta
	if strategy_t > 0.0:
		return
	var step_dt: float = 0.25 - strategy_t
	strategy_t = 0.25
	_shore_relief(b)
	# 清波提前 10 秒触发下一批（防打完干等）
	if not flagship_disabled:
		for i in range(2):
			if waves[i].sent and not waves[i + 1].sent and _count(water_groups[i]) == 0 and _count(land_groups[i]) == 0 and _count(_wave_generals(i))==0:
				if float(waves[i + 1].time) > elapsed + 10.0:
					waves[i + 1].time = elapsed + 10.0
					waves[i + 1].warned = true
					b.msg(Localize.format_text("第%d批主力已被全歼！官军急调第%d批主力10秒后压境，抓紧休整！", [i + 1, i + 2]), 6.0)
	for i in range(3):
		if waves[i].sent:
			continue
		var warn_lead: float = 18.0 if i == 0 else 20.0
		if elapsed >= float(waves[i].time) - warn_lead and not waves[i].warned:
			waves[i].warned = true
			if _wave_has_force(i):
				b.msg(_wave_warning(b, i), 6.0)
		if elapsed >= float(waves[i].time):
			_send_wave(b, i)
	# 高俅海鳅座船督战鼓光环：周边 260px 敌舰攻速 +15%
	if alive(flagship) and not flagship_disabled:
		for ship in _all_enemy_warships(b):
			if ship != flagship and ship.position.distance_to(flagship.position) <= DRUM_AURA_RADIUS:
				ship.apply_aura_atkspeed(1.15, 1.0, DRUM_AURA_SOURCE)
	_tick_fire_burn(b, step_dt)
	_flagship_guard_orders(b)
	if lure_started and not b.mission.has_event("fleet_in_ambush") and water_groups[0].any(func(u): return _near(b, u, lure_cell, 170)):
		b.mission.mark("fleet_in_ambush", "阮小七引得活官船深入港汊，主力可以合击！")
		if b.mission.has_event(Support.PREFIX+"naval_ambush") and not b.mission.has_event(Support.SPENT):
			for key in ["ruan_xiaoer_boat","ruan_xiaowu_boat"]:
				var ship=b.find_unit(key)
				if alive(ship):ship.apply_move_boost(1.30,8.0)
			b.mission.mark(Support.SPENT,"水军设伏，侧翼接应船加速八秒。")
	if _count(water_groups[0]) == 0 and not b.mission.has_event("fleet_in_ambush"):
		b.mission.miss_story_goal("gao_lure", "官船在入伏区前已被击退；基础通关不受影响。")
		for key in ["gao_lure_main","gao_lure_side"]:
			b.mission.block_action(key, "第一批官船已击退，继续经营和进攻即可。")
	if _count(water_groups[1]) == 0 and not fire_lit:
		_fire_unavailable(b, "第二批连船已击退，可继续用现存舰队进攻；已登船的刘唐可由原船返港下船。")
	_update_wave_objective(b)
	if _count(generals)==0 and land_groups.all(func(group): return _count(group) == 0):
		b.mission.mark("gao_land_cleared", "三批岸上主力均已击退！")
	if flagship_disabled and not capture_lost and not b.mission.actions.has("gao_seal"):
		b.mission.add_action("gao_seal", Localize.text("阮氏水军：封港"), b.map.world_to_cell(flagship.position) + Vector2i(0,3), ["ruan_xiaoer_boat","ruan_xiaowu_boat"], 2, 64)
	_tick_auto_capture(b, step_dt)
	if landed and not capture_lost and alive(prisoner):
		if prisoner_waiting_for_escort(b, prisoner):
			if not escort_warning:
				b.msg(PRISONER_WAITING, 5.0)
			escort_warning = true
		else:
			escort_warning = false
			if _near(b, prisoner, PRISONER_HANDOVER, 100) and not _enemy_near(b, prisoner.position, 180):
				prisoner.resolve_story("captured")
				b.mission.mark("gao_captured", "高俅与护卫已押抵忠义堂前！")
				_sync_prisoner_escort_button(b)
				if _core_threats_clear():
					_finish(b)
					return
		_sync_prisoner_escort_button(b)
	if _core_threats_clear():
		if _capture_completed(b):
			_finish(b)
			return
		if not core_ready or not is_instance_valid(end_button):
			core_ready = true
			end_button = b.mission.find_level_button("gao_end")
			if end_button==null: end_button = b.mission.add_level_button("gao_end", "收兵通关 · 三败高太尉")
			b.mission._buttons.move_child(end_button,0)
			b.mission.reveal_primary_level_button()
		end_button.disabled=false
		_update_withdrawal_briefing(b)
	elif core_ready:
		core_ready=false
		if is_instance_valid(end_button):end_button.disabled=true

func activate_mission_button(b, button_id: String) -> void:
	if button_id == "gao_end": _finish(b)
	elif button_id == "gao_escort": _order_prisoner_escort(b)
	elif button_id == IGNITE_BUTTON: _execute_fire_ignite(b, fireboat)
	elif button_id == RECRUIT_LIU_TANG: _recruit_liu_tang(b)
	elif button_id == SELECT_FIREBOAT:
		if _can_select_fireboat(b):
			b.select_single(fireboat, false)
			b.center_camera_cell(b.map.world_to_cell(fireboat.position))
	elif button_id == WITHDRAW_ESCORT_SHIPS or button_id == RETURN_LIU_TANG:
		_order_fire_route(b, button_id)

func on_unit_resolved(b, u, outcome: String) -> void:
	if u == flagship and outcome == "subdued":
		flagship_disabled = true
		u.set_meta("ship_state", "damaged")
		if capture_lost:
			b.mission.mark("flagship_disabled", FINISH_WAVES)
			b.msg(FINISH_WAVES, 8.5)
			return
		b.mission.mark("flagship_disabled", "高俅海鳅座船重创搁浅！清开周边官船后，阮船与张顺贴近即自动封港凿船生擒高俅！")
		b.msg("高俅海鳅座船重创搁浅停航！清开周边官船后，阮氏战船贴近即可自动封港，张顺贴近3.5秒自动凿船擒高俅！", 8.5)

func on_unit_died(b, u) -> void:
	if u == hall or u == song:
		b.lose(Localize.text(u.display_name) + Localize.text("失守！岸军守东山关，水军护码头；可重开或降难调整水陆投入。"))
		return
	var lost_liu: bool = is_instance_valid(embarked_liu) and ((u == fireboat and not fire_lit) or u == liu_carrier)
	if lost_liu:
		b.units.erase(embarked_liu)
		embarked_liu.queue_free()
		embarked_liu = null
		if u == liu_carrier:
			liu_carrier = null
			u.remove_meta("carried_story_person")
		var reason := _liu_loss_text(b)
		b.mission.mark("liu_tang_lost", reason)
		b.mission.block_action("gao_liu_return", "载船已损失，刘唐失散；可在忠义堂付费重新集结。")
		_fire_unavailable(b, reason)
		_update_wave_objective(b)
	if u == posts[0]: b.mission.mark("gao_land_post_destroyed", "山前补给营被拔，北路官军断援且可争夺北侧富矿！")
	if u == posts[1]:
		b.mission.mark("gao_sea_post_destroyed", "东岸官军船坞被拔！停止海上补援并大幅削弱第三批护航舰队！")
		if not waves[2].sent:
			b.msg("东岸官军船坞已毁！第三批高俅护航战船将直接减半！", 7.0)
	if u in generals:
		b.msg(Localize.format_text("十节度使名将%s已被击破！", Localize.text(u.display_name)), 4.5)
	if u == flagship:
		flagship_disabled = true
		_capture_failed(b, "座船已沉，未能生擒高俅")
	if u == prisoner or (not landed and (u == carrier or u.key == "zhang_shun_boat")):
		_capture_failed(b, "押俘所需小艇或俘虏损失")
	if u.key in ["ruan_xiaoer_boat","ruan_xiaowu_boat"]:
		if not port_sealed and not alive(b.find_unit("ruan_xiaoer_boat")) and not alive(b.find_unit("ruan_xiaowu_boat")):
			_capture_failed(b, "两艘封港专船均已损失")
		if not lost_liu and not b.mission.has_event("fire_escort_safe"):
			_fire_unavailable(b, "接应船损失，可继续用普通舰队作战；刘唐若仍在原船上，可返港下船。")
	if not lost_liu and u == fireboat and not fire_lit:
		_fire_unavailable(b, "火船损失，可建船坞补普通战船继续进攻。")

# Combat messages include orders that have already expired. The result
# keeps the original event log intact and renders only facts from it.
func campaign_final_log(mission) -> Array:
	var lines := []
	if mission.has_event("gao_land_post_destroyed"):lines.append("山前补给营已拔，北路官军断援。")
	if mission.has_event("gao_liu_returned"):lines.append("刘唐已安全返岸。")
	elif mission.has_event("liu_tang_lost"):lines.append("刘唐与接应船失散。")
	return lines


func campaign_debrief(mission) -> Array[Dictionary]:
	var fire_result := "未备火船"
	if mission.has_event("fire_escort_safe"):
		fire_result = "一键连锁焚舰并撤出双船"
	elif fire_abandoned:
		fire_result = "已放弃火攻"
	elif fire_lit:
		fire_result = "已举火，接应撤离未完成"
	elif fire_prepared:
		fire_result = "已备火船，尚未举火"
	var capture_result := "未接俘"
	if _capture_completed(mission.battle):
		capture_result = "擒俘押堂 · 亲自押抵忠义堂"
	elif capture_lost:
		capture_result = "押俘中断，未能亲押到堂"
	elif landed:
		capture_result = "已上岸，尚未押堂"
	elif recovered:
		capture_result = "已接俘，尚未上岸"
	return [
		{"source": "阮小七诱敌 · %s", "args": ["官船入伏" if mission.has_event("fleet_in_ambush") else "未成"]},
		{"source": "火攻 · %s", "args": [fire_result]},
		{"source": "东岸船坞 · %s", "args": ["已毁（三批护舰折半）" if east_yard_halved else ("船坞被毁" if mission.has_event("gao_sea_post_destroyed") else "留存")]},
		{"source": "座船 · %s", "args": ["已重创搁浅" if flagship_disabled else "尚未打停"]},
		{"source": "押俘 · %s", "args": [capture_result]},
	]

func top_status(b) -> String:
	if not core_ready:
		for index in range(waves.size()):
			if not waves[index].sent and _wave_has_force(index):
				var remaining := maxi(0, ceili(float(waves[index].time) - elapsed))
				return Localize.format_text("三败高太尉 · 第%d批约%d秒 · 官军补援 陆%d/10 船%d/4", [index + 1, remaining, produced[0], produced[1]])
	if flagship_disabled and not capture_lost and not _capture_completed(b):
		if landed:
			if escort_warning: return Localize.text(PRISONER_WAITING)
			if is_instance_valid(prisoner) and prisoner.has_meta(SagaUnit.SHORE_ESCORT_ORDER): return Localize.text(UNDER_ESCORT)
			return Localize.text("押送高俅回堂")
		if recovered: return Localize.text("押送艇：主码头交接")
		if port_sealed: return Localize.text("张顺：凿船接俘")
		return Localize.text("三败高太尉 · 座船已搁浅 · 贴近封港凿船生擒高俅")
	return Localize.format_text("三败高太尉 · 官军补援 陆%d/10 船%d/4", [produced[0], produced[1]])
