extends LevelBase
## A persistent field camp and a simultaneous infiltration inside the existing city.
## The signal diverts a finite reserve and pauses one paid reinforcement source.
const T := GameMap.T
const CAMP := Vector2i(31,57)
const SOUTH_GATE := Vector2i(30,39)
const GATE_APPROACH := Vector2i(30,43)
const GATE_GUARD_RADIUS := 150.0
const WICKET := Vector2i(33,39)
const SAFEHOUSE := Vector2i(24,28)
const SAFEHOUSE_RADIUS := 88.0
const COVER_RECOVERY := 3.0
const SEND_SCOUT_FIRE := "daming_send_scout_fire"
const SEND_UNLOCK := "daming_send_rescuer"
const SELECT_INSIDERS := "daming_select_insiders"
const PRISON_DOOR := Vector2i(19,20)
const PRISON_CHECK := Vector2i(19,24)
const PRISON_INSIDE := Vector2i(18,18)
const JAIL_ACTION := Vector2i(19,15) # Separate opening locks from the south waiting area.
const JAIL_GUARD_RADIUS := 120.0
const FIRE_CELL := Vector2i(35,16)
const TOWER_CELL := Vector2i(37,15)
const OUTPOST := Vector2i(13,46)
const CITY_POST := Vector2i(37,27)
const ENEMY_HQ := Vector2i(44,8)
const EXIT_CELL := Vector2i(30,49)
const EXIT_RADIUS := 130.0
const EXIT_MIN_ROW := 45
const SPY_KEYS := ["shi_qian","chai_jin","yue_he"]
const SPY_EXPOSED_NOTICE := {
	"shi_qian": "时迁暴露了！由玩家撤离；甩开追兵后到蔡福家停留3秒，可恢复乔装。",
	"chai_jin": "柴进暴露了！由玩家撤离；甩开追兵后到蔡福家停留3秒，可恢复乔装。",
	"yue_he": "乐和暴露了！由玩家撤离；甩开追兵后到蔡福家停留3秒，可恢复乔装。",
}
const SPY_RESTORED_NOTICE := {
	"shi_qian": "时迁已在蔡福家恢复乔装。",
	"chai_jin": "柴进已在蔡福家恢复乔装。",
	"yue_he": "乐和已在蔡福家恢复乔装。",
}
const SUPPLY_LOST_NOTICE := [
	"城西外营已毁，该处停止后续补军，已出场部队仍在",
	"城内巡防营已毁，该处停止后续补军，已出场部队仍在",
]
const FIELD_KEYS := ["wu_yong","lu_zhishen","wu_song","hua_rong","liang_dao","liang_qiang","liang_gong","liang_ma"]
const RESCUERS := ["chai_jin","yue_he","shi_qian","wu_yong","lu_zhishen","wu_song","hua_rong","liang_dao","liang_qiang","liang_gong","liang_ma"]
var hall: Unit
var strategist: Unit
var scout: Unit
var chai: Unit
var yue: Unit
var gate: Unit
var lu: Unit
var shi: Unit
var enemy_hq: Unit
var posts: Array[Unit]=[]
var towers: Array[Unit]=[]
var spies: Array[Unit]=[]
var workers: Array[Unit]=[]
var enemy_workers: Array[Unit]=[]
var reserve: Array[Unit]=[]
var pursuit: Array[Unit]=[]
var escorts: Array[Unit]=[]
var gate_open := false
var prison_open := false
var rescued := false
var signaled := false
var signal_left := 0.0
var reserve_returned := false
var elapsed := 0.0
var strategy_t := 0.0
var train_t := 115.0
var ai_trained := 0
var ai_spent_gold := 0
var ai_spent_wood := 0
var pursuit_warned := false
var pursuit_sent := false
var pursuit_t := 15.0
var phase_title := ""

func id() -> String: return "level8"
func title() -> String: return "智取大名府"
func subtitle() -> String: return "城外经营·翠云举火·接应劫牢"
func economy_enabled() -> bool: return true
func start_gold() -> int: return 300
func start_wood() -> int: return 200
func base_pop_cap() -> int: return 24
func start_age() -> int: return 3
func hero_start_rank() -> int: return 0
func hero_cap() -> int: return 7 # Three spies plus up to four field commanders.
func fog_enabled() -> bool: return true
func map_w() -> int: return 60
func map_h() -> int: return 66
func map_theme() -> String: return "town"
func map_base() -> int: return T.GRASS
func camera_start_cell() -> Vector2i: return CAMP
func campaign_core_goal() -> String: return "守住梁山前营，救出卢俊义、石秀，护送二人活着抵达城外接应地。"
func story_contract_version() -> int: return 2
func campaign_story_goals() -> Array:
	return [
		{"id":"daming_infiltration","label":"柴进、乐和乔装入牢，时迁按分工举火","required_events":["daming_prison_admitted","daming_inner_ready","daming_fire_lit"],"forbidden_events":["daming_gate_breached","daming_prison_breached"]},
		{"id":"daming_signal","label":"翠云火号发动里应外合","required_events":["daming_fire_lit","daming_gate_opened"],"forbidden_events":["daming_gate_breached"]},
		{"id":"daming_response","label":"鲁智深或武松夺门，牢中内应开枷","required_events":["daming_response_arrived","daming_inner_unlock"],"forbidden_events":["daming_early_unlock","daming_prison_breached"]},
	]
func deploy_hint() -> String:
	return "外军开局即可采集、造兵与攻城。内应先在牢前会合入牢，再由时迁举火，可调开六名机动守军并暂停城内补兵90秒；强攻也能救人。两名伤员必须由玩家带到城外接应地。设防城门与箭楼只承受25%的普通武器和技能伤害，撞车、投石车不受此限制。"
func intro_lines() -> Array:
	return [
		{"who":"旁白","key":"narrator","text":"元宵将至，宋江留山调养，吴用领军在大名府南面扎营。时迁已越墙带火种入城；蔡福已替柴进、乐和换好公人旧衣，三人分头接应。"},
		{"who":"吴用","key":"wu_yong","text":"外军经营练兵，可先拆西侧外营，断掉来袭。时迁举火会调走城中机动军，抓住机会接近南门；也可护器械直接攻门，切勿忘了前营。"},
		{"who":"时迁","key":"shi_qian","text":"柴进、乐和先到牢前会合，进内院等候。我再到翠云楼举火。乔装可避寻常索敌，贴着巡守久留或动手施法都会露馅；甩开追兵可退回蔡福家重整装束。"},
		{"who":"军令","key":"narrator","text":"鲁智深、武松带兵接南门，军队清牢前、拆牢区箭楼，再由内应开枷。卢俊义、石秀获救后不参战，选中二人沿退路走到城外接应地；不必杀光全城。"},
	]
func apply_overrides(defs: Dictionary,_abilities: Dictionary) -> void:
	for key in ["zhu_gate", "arrow_tower"]:
		defs[key]["fortification_damage_mult"] = 0.25
		defs[key]["fortification_faction"] = Unit.FACTION_GUAN
	defs.hall.produces=["lou_luo","wu_yong","lu_zhishen","wu_song","hua_rong"]
	for key in SPY_KEYS+["lu_junyi","shi_xiu"]:
		defs[key].hero_trainable=false
		defs[key].pop=0
func paint_map(map: GameMap) -> void:
	load("res://scripts/levels/level8_dongchangfu.gd").new().paint_map(map)
	map.fill_rect(3,45,54,21,T.GRASS)
	map.paint_path([Vector2(CAMP),Vector2(EXIT_CELL),Vector2(GATE_APPROACH)],2,T.ROAD)
	map.paint_path([Vector2(26,55),Vector2(18,51),Vector2(OUTPOST)],1,T.ROAD)
	map.fill_ellipse(Vector2(7,57),5,5,T.FOREST)
	map.fill_ellipse(Vector2(51,59),5,5,T.FOREST)
	map.set_meta("campaign_city_sign_cell",Vector2i(26,43))
	map.set_meta("campaign_city_wicket_sealed",true)
func decorate(map: GameMap) -> void:
	load("res://scripts/levels/level8_dongchangfu.gd").new().decorate(map)
	map.decor.append_array([["banner",CAMP+Vector2i(-3,1),90.0],["story_sign",SAFEHOUSE,66.0,"蔡福家"],["story_sign",EXIT_CELL,64.0,"接应地"]])
func alive(u) -> bool: return is_instance_valid(u) and u.hp>0 and u.story_outcome==""
func _effective(u) -> bool: return alive(u) and not u.is_captive and not u.garrisoned and u._stun_t<=0 and u._disarm_t<=0
func _near(b,u,cell: Vector2i,radius: float) -> bool: return alive(u) and u.position.distance_to(b.map.cell_to_world(cell))<=radius
func _guard(b,key: String,cell: Vector2i) -> Unit:
	var u: Unit=b.spawn_at(key,1,cell)
	if u == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return null
	u.set_stance(Unit.STANCE_DEFEND)
	return u
func _resource(b,key: String,cell: Vector2i,amount: float) -> Unit:
	var u: Unit=b.spawn_at(key,0,cell)
	if u == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return null
	u.res_left=amount
	return u
func _cover(u) -> void:
	u.apply_invis(99999,0)
	u.modulate.a=0.85
	u.set_meta("daming_covered",true)
	u.set_meta("daming_suspicion",0.0)
	u.set_meta("daming_recover",0.0)
	u.display_name=u.setup_def.name+"·乔装"
	u.set_stance(Unit.STANCE_PASSIVE)
func deploy(b) -> void:
	hall=b.spawn_at("hall",0,CAMP)
	if hall == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return
	hall.display_name="梁山前营"
	var _created_entity_1: Unit = b.spawn_at("barracks",0,Vector2i(24,58))
	if _created_entity_1 == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return
	strategist=b.spawn_at("wu_yong",0,Vector2i(29,54))
	if strategist == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return
	var _created_entity_2: Unit = b.spawn_at("lu_zhishen",0,Vector2i(30,52))
	if _created_entity_2 == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return
	var _created_entity_3: Unit = b.spawn_at("wu_song",0,Vector2i(32,52))
	if _created_entity_3 == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return
	for i in range(4):
		var _created_entity_4: Unit = b.spawn_at("liang_qiang" if i<2 else "liang_gong",0,Vector2i(29+i,51))
		if _created_entity_4 == null:
			b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
			return
	for i in range(6):
		var _created_entity_5: Unit = b.spawn_at("lou_luo",0,Vector2i(26+i,61))
		if _created_entity_5 == null:
			b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
			return
		workers.append(_created_entity_5)
	for c in [Vector2i(21,63),Vector2i(37,63)]:
		var _created_entity_6: Unit = _resource(b,"gold_mine",c,2800)
		if _created_entity_6 == null:
			b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
			return
	for c in [Vector2i(21,54),Vector2i(20,58),Vector2i(41,58),Vector2i(39,54)]:
		var _created_entity_7: Unit = _resource(b,"tree",c,1600)
		if _created_entity_7 == null:
			b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
			return
	var _created_entity_8: Unit = _resource(b,"gold_mine",Vector2i(8,47),4500)
	if _created_entity_8 == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return
	var _created_entity_9: Unit = _resource(b,"tree",Vector2i(8,51),2500)
	if _created_entity_9 == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return
	scout=b.spawn_at("shi_qian",0,Vector2i(46,29))
	if scout == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return
	chai=b.spawn_at("chai_jin",0,SAFEHOUSE+Vector2i(1,0))
	if chai == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return
	yue=b.spawn_at("yue_he",0,SAFEHOUSE+Vector2i(2,1))
	if yue == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return
	scout.art_variant="shi_qian_lantern"
	chai.art_variant="chai_jin_officer"
	yue.art_variant="yue_he_officer"
	spies=[scout,chai,yue]
	for u in spies:
		_cover(u)
	gate=b.spawn_at("zhu_gate",1,SOUTH_GATE)
	if gate == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return
	gate.display_name="大名府南门"
	gate.art_variant="daming_south_gate"
	gate.set_meta("campaign_gate_wall_span",Vector2(-128,0))
	gate.set_meta("campaign_gate_visual_height",256.0)
	gate.set_meta("campaign_gate_source_left",Vector2(0.22,0.822))
	gate.set_meta("campaign_gate_source_right",Vector2(0.943,0.635))
	gate.set_meta("campaign_gate_closed_leaf",true)
	b.map.block_footprint(WICKET,0,true)
	b.map.block_footprint(PRISON_DOOR,0,true)
	lu=b.spawn_at("lu_junyi",2,Vector2i(18,16))
	if lu == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return
	shi=b.spawn_at("shi_xiu",2,Vector2i(19,16))
	if shi == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return
	for u in [lu,shi]:
		u.is_captive=true
		u.is_noncombat=true
		u.base_speed=0
		u.atk=0
		u.ability=""
		u.ability_slots.clear()
		u.set_stance(Unit.STANCE_PASSIVE)
		u.art_variant="daming_bound_"+u.key
	for cell in [OUTPOST,CITY_POST]:
		var post: Unit=b.spawn_at("barracks",1,cell)
		if post == null:
			b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
			return
		post.display_name="城西外营" if cell==OUTPOST else "城内巡防营"
		posts.append(post)
	enemy_hq=b.spawn_at("hall",1,ENEMY_HQ)
	if enemy_hq == null:
		b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
		return
	enemy_hq.display_name="留守大营"
	for i in range(2):
		var node=_resource(b,"gold_mine",Vector2i(47+i*3,8),2000)
		if node == null:
			b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
			return
		var worker: Unit=b.spawn_at("lou_luo",1,Vector2i(47+i*3,11))
		if worker == null:
			b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
			return
		worker.set_meta("daming_mine",node)
		enemy_workers.append(worker)
	for c in [Vector2i(26,36),Vector2i(23,19)]:
		var tower: Unit=b.spawn_at("arrow_tower",1,c)
		if tower == null:
			b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
			return
		tower.display_name="南门箭楼" if c.y==36 else "牢区箭楼"
		towers.append(tower)
	for c in [Vector2i(29,42),Vector2i(31,42),Vector2i(28,34),Vector2i(31,33),Vector2i(16,23),Vector2i(22,23),Vector2i(11,44),Vector2i(15,44)]:
		var _created_entity_10: Unit = _guard(b,"guan_dao",c)
		if _created_entity_10 == null:
			b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
			return
	for c in [Vector2i(26,33),Vector2i(24,22),Vector2i(12,43)]:
		var _created_entity_11: Unit = _guard(b,"guan_gong",c)
		if _created_entity_11 == null:
			b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
			return
	for i in range(6):
		var _created_entity_12: Unit = _guard(b,"guan_dao" if i<4 else "guan_gong",Vector2i(30+i%3,26+i/3))
		if _created_entity_12 == null:
			b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
			return
		reserve.append(_created_entity_12)
	for i in range(6):
		var _created_entity_13: Unit = _guard(b,"guan_dao" if i<4 else "guan_gong",Vector2i(40+i%3,11+i/3))
		if _created_entity_13 == null:
			b._gameplay_rng_stop("ENTITY_REQUIRED_UNIT")
			return
		pursuit.append(_created_entity_13)
func on_start(b) -> void:
	b.faction_res[1]={"gold":160.0,"wood":240.0}
	for i in range(workers.size()):
		var node=b.nearest_free_gold(workers[i].position,null,workers[i]) if i<3 else null
		if node==null: node=b.nearest_resource(workers[i].position,"wood",workers[i])
		if node!=null: workers[i].order_gather(node)
	for u in enemy_workers: u.order_gather(u.get_meta("daming_mine"))
	b.mission.begin("daming_rts","两线筹备 · 经营与潜入","城外练兵备器械；柴进、乐和同到牢前受验后入内院，时迁择机举火。先拆西外营可保后路。")
	b.mission.add_action("daming_admit","柴进、乐和：牢前受验",PRISON_CHECK,["chai_jin"],1.5,64)
	b.mission.add_actor_locator("daming_admit","chai_jin")
	b.mission.add_action("daming_fire","时迁：翠云楼举火",FIRE_CELL,["shi_qian"],2,64)
	b.mission.add_actor_locator("daming_fire","shi_qian")
	b.mission.add_map_locator("蔡福家 · 重整乔装",SAFEHOUSE)
	b.mission.add_map_locator("南门外 · 接应集结",GATE_APPROACH)
	_update_insiders_shortcut(b)
	b.lit_cells[OUTPOST]=20.0
	b.lit_cells[EXIT_CELL]=20.0
	b.msg("城外军队可立即出击与经营；约115秒后两处营地开始付费补军。内应举火提供90秒进攻机会，不会免费生出接应军。",9)
func _retry(b,action_id: String,text: String) -> void:
	var a: Dictionary=b.mission.actions[action_id]
	a.done=false
	a.button.disabled=false
	if is_instance_valid(a.get("actor_button")): a.actor_button.disabled=false
	a.marker.show()
	b.mission.set_status(text)
func _hide_action(b,action_id: String) -> void:
	if not b.mission.actions.has(action_id): return
	var a: Dictionary=b.mission.actions[action_id]
	a.done=true
	a.marker.hide()
	a.button.hide()
	if is_instance_valid(a.get("actor_button")): a.actor_button.hide()
func _inside_prison(b,u) -> bool:
	if not _effective(u): return false
	var c: Vector2i=b.map.world_to_cell(u.position)
	return c.x>15 and c.x<21 and c.y>13 and c.y<20
func _gate_crew(b) -> Array:
	# The briefing and the real gate action count the same effective soldiers.
	return b.units.filter(func(u): return _effective(u) and u.faction==0 and not u.is_noncombat and u.key in FIELD_KEYS and _near(b,u,GATE_APPROACH,180))
func coordination_state(b) -> Dictionary:
	var crew := _gate_crew(b)
	return {"inside": [chai,yue].filter(func(u): return _inside_prison(b,u)).size(),
		"crew": crew.size(), "leader": crew.any(func(u): return u.key in ["lu_zhishen","wu_song"]),
		"agents_alive": [scout,chai,yue].all(func(u): return alive(u)),
		"safe": int(b.mission.has_event("daming_lu_safe"))+int(b.mission.has_event("daming_shi_safe"))}
func _gate_response_advice(b, state: Dictionary) -> String:
	if not state.leader:
		return "接应需鲁智深或武松亲自到场"
	if state.crew < 3:
		return "带至少两名战友到南门外"
	if _guarded(b,GATE_APPROACH,GATE_GUARD_RADIUS,true):
		return "接应人手已齐。南门仍有可见守军，清开后再夺门。"
	if b.hud.touch_ui:
		return "接应人手已齐。选鲁智深或武松，轻点夺门旗标。"
	return "接应人手已齐。选鲁智深或武松，右键夺门旗标。"

func _spy_cover_hint(b, spy: Unit) -> String:
	if spy._invis_t > 0:
		if float(spy.get_meta("daming_suspicion", 0.0)) >= 1.0:
			return Localize.text("乔装快被识破 · 退开巡守")
		return ""
	var recovering := float(spy.get_meta("daming_recover", 0.0))
	if recovering > 0.0:
		return Localize.format_text("重整乔装 · 还需 %d 秒", ceili(COVER_RECOVERY - recovering))
	if _near(b, spy, SAFEHOUSE, SAFEHOUSE_RADIUS):
		return Localize.text("已到蔡福家 · 等附近安全后再重整")
	return Localize.text("已暴露 · 甩开巡守，返回蔡福家")

func unit_tactical_hint(b,unit) -> String:
	if not alive(unit) or unit.faction!=0: return ""
	if unit in [lu,shi] and rescued:
		return Localize.text("伤员不参战 · 手动护送至城外\n南门必须打开，二人都须撤出")
	if unit not in spies and unit.key not in ["wu_yong","lu_zhishen","wu_song"]: return ""
	if not b.hud.touch_ui and not signaled and not gate_open and not rescued and unit in spies:
		var cover := _spy_cover_hint(b, unit)
		if not cover.is_empty():
			return cover
	if gate_open:
		if prison_open and not rescued:
			if _guarded(b,JAIL_ACTION,JAIL_GUARD_RADIUS,true):
				return Localize.text("牢院已通，开枷处仍有可见守军。先清开，再入牢救人。")
			return Localize.text("牢院已通。选好汉，轻点开枷旗标。" if b.hud.touch_ui \
				else "牢院已通。选好汉，右键开枷旗标。")
		return Localize.text("南门已通 · 清牢救人，留兵护退路")
	var s := coordination_state(b)
	var heading := Localize.format_text("牢内%d/2 · 门外%d/3",[s.inside,s.crew])
	if signaled:
		return heading+"\n"+Localize.text(_gate_response_advice(b, s))
	var advice := "里外已就位，派时迁到翠云楼举火。"
	if not s.agents_alive: advice="内应不齐，可护器械强攻南门"
	elif not s.leader: advice="接应需鲁智深或武松亲自到场"
	elif s.crew<3: advice="带至少两名战友到南门外"
	elif s.inside<2: advice="柴进、乐和先进入牢内院"
	elif scout._invis_t<=0: advice="时迁恢复乔装后才能举火"
	return heading+"\n"+Localize.text(advice)
func _briefing(b) -> Dictionary:
	var s := coordination_state(b)
	if rescued:
		if not gate_open:
			return {"title":"撤离 · 先打开南门", "text":"二人已解枷，南门尚未打开。外军先打开通路，伤员留在安全处；门开后护送二人到城外接应地。"}
		var objective := "已撤出%d/2。派战友清开退路，再点「送伤员出城」。前营须守住，不必扫清全城。"
		if b.hud.touch_ui:
			objective = "已撤出%d/2。选中尚未撤出的卢俊义、石秀，带兵护送到城外接应地；前营须守住，不必扫清全城。"
		return {"title":"护送 · 二人活着出城", "text":Localize.format_text(objective,s.safe)}
	if gate_open:
		if prison_open:
			var order := "南门和牢院已通。清开枷锁旁守军，选一名好汉轻点开枷旗标，留兵保护前营和退路。" if b.hud.touch_ui \
				else "南门和牢院已通。先清开枷锁旁守军，再点「派人开枷」或右键旗标。留兵保护前营和退路。"
			return {"title":"牢内 · 开枷救人", "text":order}
		return {"title":"入城 · 清牢前救人", "text":"南门已通。军队清开牢前与箭楼，再入牢开枷救人；留兵保护前营和出城退路。"}
	if signaled:
		if signal_left>0:
			return {"title":"火号生效 · 城内暂停补兵", "text":_gate_response_advice(b, s)}
		var recovery := "火号已过，幸存守军回防，未拆的城内营恢复补兵。\n%s\n也可护送器械强攻南门。"
		return {"title":"回防 · 重整再接应", "text":Localize.format_text(recovery, _gate_response_advice(b, s))}
	if not s.agents_alive:
		return {"title":"强攻 · 内应失去接应", "text":"内应人手不齐，火号路线不可用。城外继续经营，护器械打破南门，清牢前救人；前营和两名囚犯必须保住。"}
	if s.inside==2:
		if scout._invis_t<=0:
			return {"title":"潜入 · 重整乔装", "text":"柴进、乐和已在牢内。时迁需甩开守军，到蔡福家停留3秒恢复乔装。外军也可直接攻门。"}
		if s.leader and s.crew >= 3:
			return {"title":"待机 · 自选举火时机", "text":"里外已就位，派时迁到翠云楼举火。"}
		return {"title":"待机 · 自选举火时机", "text":"柴进、乐和已在牢内。可先让鲁智深或武松带兵靠近南门，再由仍有乔装的时迁举火争取90秒机会；也可提前举火或直接强攻。"}
	if prison_open:
		return {"title":"入院 · 就位接应", "text":"牢院已放行。带柴进、乐和进入内院，再由时迁择机举火。清开枷锁旁守军后，也可先开枷。"}
	if chai._invis_t<=0 or yue._invis_t<=0:
		return {"title":"潜入 · 重整乔装", "text":"柴进或乐和已暴露。甩开追兵后，到蔡福家停留3秒恢复乔装，再回牢前受验。外军也可护送器械强攻南门。"}
	return {"title":"两线筹备 · 经营与潜入", "text":"城外练兵备器械；柴进、乐和乔装到牢前受验后进入内院。暴露可甩开守军，退到蔡福家重整；时迁等候举火。"}
func _fire_shortcut_available(b, action: Dictionary) -> bool:
	return not b.hud.touch_ui and not signaled and not gate_open and not rescued \
		and not action.is_empty() and not action.done and String(action.get("blocked_reason", "")).is_empty() \
		and _inside_prison(b, chai) and _inside_prison(b, yue) \
		and _effective(scout) and b.mission._valid_action_actor(scout, action) and scout._invis_t > 0.0


func _update_fire_shortcut(b) -> void:
	var action: Dictionary = b.mission.actions.get("daming_fire", {})
	var button: Button = b.mission.find_level_button(SEND_SCOUT_FIRE)
	if not _fire_shortcut_available(b, action):
		if button != null:
			button.get_parent().remove_child(button)
			button.queue_free()
	elif button == null:
		button = b.mission.add_level_button(SEND_SCOUT_FIRE, "派时迁去举火",
			"派乔装的时迁去翠云楼。到场停留两秒后举火，火号给外军九十秒接应窗口。")
		button.get_parent().move_child(button, 0)
		b.mission.reveal_primary_level_button()


func _order_scout_fire(b) -> void:
	var action: Dictionary = b.mission.actions.get("daming_fire", {})
	if not b._gameplay_rng_issue.is_empty() or not _fire_shortcut_available(b, action):
		return
	if b.mission.active_action_id == "daming_fire" or ((scout.mission_order_active or scout.mission_order_arrival_t > 0.0) \
			and b.mission._nearest_clicked_action(scout.mission_order_target) == "daming_fire"):
		return
	var target: Vector2 = b.map.cell_to_world(action.cell)
	var path: PackedVector2Array = b.map.find_path(scout.position, target, scout.faction, scout.movement_profile)
	if path.is_empty() or path[-1].distance_to(target) > float(action.reach) \
			or not b.map._segment_open(path[-1], target, scout.movement_profile):
		b.mission.set_feedback("暂时走不到旗标。请清开道路或手动改道。")
		return
	var group := [scout]
	var move: Dictionary = b.mission.prepare_manual_move(group, target)
	if move.is_empty() or move.actor != scout:
		return
	b._stamp_manual(group)
	scout.order_move(move.target)
	b._stamp_mission_move(group, target)
	Sfx.play("order")


func _infiltration_pair(b) -> Array:
	var pair: Array = []
	for u in [chai, yue]:
		if _effective(u) and b.units.has(u) and u.faction == 0:
			pair.append(u)
	return pair


func _insiders_shortcut_available(b) -> bool:
	return b.phase == b.Phase.FIGHT and not b.hud.touch_ui and not rescued \
		and not (_inside_prison(b, chai) and _inside_prison(b, yue)) \
		and not _infiltration_pair(b).is_empty()


func _update_insiders_shortcut(b) -> void:
	var button: Button = b.mission.find_level_button(SELECT_INSIDERS)
	if not _insiders_shortcut_available(b):
		if button != null:
			button.get_parent().remove_child(button)
			button.queue_free()
	elif button == null:
		b.mission.add_level_button(SELECT_INSIDERS, "选中 · 柴进与乐和",
			"选中并定位柴进与乐和；同到牢前受验并进入内院，不自动下令。")


func _select_insiders(b) -> void:
	if not _insiders_shortcut_available(b):
		return
	var pair := _infiltration_pair(b)
	if pair.is_empty():
		return
	var goal_cell: Vector2i = PRISON_INSIDE if prison_open else PRISON_CHECK
	var goal_pos: Vector2 = b.map.cell_to_world(goal_cell)
	pair.sort_custom(func(a, z): return a.position.distance_squared_to(goal_pos) > z.position.distance_squared_to(goal_pos))
	b.select_members(pair, false)
	b.center_camera_cell(b.map.world_to_cell(pair[0].position))
	var exposed := pair.any(func(u): return u._invis_t <= 0.0)
	if exposed:
		b.mission.set_status(Localize.text("已选中内应；暴露者需甩开守军，退回蔡福家停留3秒恢复乔装。"))
	elif prison_open:
		b.mission.set_status(Localize.text("已选中柴进、乐和；带二人进入牢院，再由时迁举火。"))
	else:
		b.mission.set_status(Localize.text("已选中柴进、乐和；同到牢前受验，再进入内院接应。"))


func _update_briefing(b) -> void:
	_update_fire_shortcut(b)
	_update_unlock_shortcut(b)
	_update_insiders_shortcut(b)
	if rescued and gate_open and not b.hud.touch_ui:
		_update_evacuation_button(b)
	var next := _briefing(b)
	if next.title!=phase_title:
		phase_title=next.title
		b.mission.set_title(phase_title)
	if next.text!=b.mission.objective: b.mission.set_objective(next.text)
func _guarded(b,cell: Vector2i,radius: float,visible_only := false) -> bool:
	var target: Vector2 = b.map.cell_to_world(cell)
	return b.units.any(func(u): return _effective(u) and u.faction==1 and not u.is_resource and _near(b,u,cell,radius) \
		and (not visible_only or (u._invis_t <= 0.0 and b.is_visible_world(u.position))) and b.map._segment_open(u.position,target))
func _unlock_shortcut_available(b, action: Dictionary) -> bool:
	return (
		b.phase == b.Phase.FIGHT and not b.hud.touch_ui and gate_open and prison_open and not rescued
		and not action.is_empty() and not action.done and String(action.get("blocked_reason", "")).is_empty()
	)


func _update_unlock_shortcut(b) -> void:
	var action: Dictionary = b.mission.actions.get("daming_rescue", {})
	var button: Button = b.mission.find_level_button(SEND_UNLOCK)
	if not _unlock_shortcut_available(b, action):
		if button != null:
			button.get_parent().remove_child(button)
			button.queue_free()
	elif button == null:
		button = b.mission.add_level_button(SEND_UNLOCK, "派人开枷",
			"有内应时派待令的柴进或乐和，否则派就近待令友军。到场停留三秒后开枷。")
		button.get_parent().move_child(button, 0)
		b.mission.reveal_primary_level_button()


func _order_unlock(b) -> void:
	var action: Dictionary = b.mission.actions.get("daming_rescue", {})
	if not _unlock_shortcut_available(b, action) or not b._gameplay_rng_issue.is_empty():
		return
	if b.mission.active_action_id == "daming_rescue":
		b.mission.set_feedback("已有友军正在开枷。")
		return
	if _guarded(b, JAIL_ACTION, JAIL_GUARD_RADIUS, true):
		b.mission.set_feedback("开枷处还有可见守军。先清开，再派人开枷。")
		return
	var target: Vector2 = b.map.cell_to_world(action.cell)
	if b.mission._nearest_clicked_action(target) != "daming_rescue":
		return
	# A waiting insider can still earn the route's unlock objective. Leave
	# the choice to override that assignment to the original manual command.
	var inner_team := _inside_prison(b, chai) and _inside_prison(b, yue)
	var waiting: Array[Unit] = []
	for actor: Unit in b.units:
		if not _effective(actor) or not b.mission._valid_action_actor(actor, action):
			continue
		if actor.mission_order_active or actor.mission_order_arrival_t > 0.0:
			if b.mission._nearest_clicked_action(actor.mission_order_target) == "daming_rescue":
				b.mission.set_feedback("已有友军前往开枷旗标。")
				return
			continue
		if inner_team and actor not in [chai, yue]:
			continue
		if (
			actor == b.mission._actor or actor._state != Unit.ST_IDLE or actor._hold_order_active
			or actor._patrolling or actor._target != null or not actor._queue.is_empty() or actor._action_queue_busy()
		):
			continue
		waiting.append(actor)
	waiting.sort_custom(func(a: Unit, other: Unit) -> bool:
		var left := a.position.distance_squared_to(target)
		var right := other.position.distance_squared_to(target)
		return a.entity_id < other.entity_id if left == right else left < right)
	for actor in waiting:
		var path: PackedVector2Array = b.map.find_path(actor.position, target, actor.faction, actor.movement_profile)
		if (path.is_empty() or path[-1].distance_to(target) > float(action.reach)
			or not b.map._segment_open(path[-1], target, actor.movement_profile)):
			continue
		var group := [actor]
		b._stamp_manual(group)
		actor.order_move(target)
		b._stamp_mission_move(group, target)
		Sfx.play("order")
		b.mission.set_feedback(Localize.format_text("已派%s前往开枷旗标。", Localize.text(actor.display_name)))
		return
	if not waiting.is_empty():
		b.mission.set_feedback("暂时走不到旗标。请清开道路或手动改道。")
	elif inner_team:
		b.mission.set_feedback("柴进和乐和正在执行命令。可让一人停止，再下令开枷。")
	else:
		b.mission.set_feedback("当前没有待令友军。可停止一名友军，再下令开枷。")


func _add_rescue(b) -> void:
	b.mission.add_action("daming_rescue","牢内：开枷救出二人",JAIL_ACTION,RESCUERS,3,64)
func _open_prison(b,breached: bool) -> void:
	if prison_open: return
	prison_open=true
	b.map.block_footprint(PRISON_DOOR,0,false)
	if breached: b.mission.mark("daming_prison_breached","外军打通牢前，强开牢院；内应路线未完成，核心营救可继续")
	else: b.mission.mark("daming_prison_admitted","蔡福安排的公人身份受验通过，柴进与乐和可入牢就位")
	_hide_action(b,"daming_admit")
	_add_rescue(b)
	_update_briefing(b)
func _open_gate(b,breached: bool) -> void:
	if gate_open: return
	gate_open=true
	if alive(gate):
		b.unregister_building_footprint(gate)
		gate.resolve_story("retreated")
	if breached: b.mission.mark("daming_gate_breached","梁山直接攻破南门，未按火号夺门；仍可劫牢救人")
	else: b.mission.mark("daming_response_arrived","鲁智深或武松带军夺下南门，接应火号")
	b.mission.mark("daming_gate_opened","南门已开，军队和器械由玩家调入，前营继续经营")
	_hide_action(b,"daming_gate")
	_update_briefing(b)
func on_mission_action(b,action_id: String,actor) -> void:
	match action_id:
		"daming_admit":
			if not _effective(chai) or not _effective(yue) or chai._invis_t<=0 or yue._invis_t<=0 or not _near(b,yue,PRISON_CHECK,128):
				_retry(b,action_id,"柴进、乐和须同时到牢前且仍有乔装；暴露者甩开追兵后退到蔡福家，可恢复掩护再试。")
				return
			_open_prison(b,false)
			b.mission.set_status("牢门已放行；手动带柴进、乐和进入内院，然后由时迁举火。外军可继续准备。")
		"daming_fire":
			if not _inside_prison(b,chai) or not _inside_prison(b,yue) or scout._invis_t<=0:
				_retry(b,action_id,"举火要有牢中接应：柴进、乐和仍须在内院，时迁须甩开盘查。可等待外军准备好再举火。")
				return
			signaled=true
			signal_left=90
			b.mission.mark("daming_inner_ready","柴进、乐和在真实牢院内接应")
			b.mission.mark("daming_fire_lit","时迁点燃翠云楼；机动守军被调往救火，城内补兵暂停90秒")
			if b.map.sample_scenery!=null: b.map.sample_scenery.set_story_object_state("cuiyun_tower","signal")
			for u in reserve:
				if alive(u): u.order_move(b.map.cell_to_world(TOWER_CELL+Vector2i(1,4)))
			scout._break_invis()
			_hide_action(b,"daming_fire")
			if not gate_open: b.mission.add_action("daming_gate","鲁智深或武松：带军夺门",GATE_APPROACH,["lu_zhishen","wu_song"],2,64)
			_update_briefing(b)
			b.msg("火号已起！城内补兵暂停90秒，机动守军北去。鲁智深或武松带兵清开南门，再下达夺门指令。时迁由玩家自行撤开。",8)
		"daming_gate":
			var crew := _gate_crew(b)
			if actor not in crew:
				_retry(b,action_id,"带队好汉暂时无法夺门。待鲁智深或武松恢复行动，再带人回到南门外办理。")
				return
			if crew.size()<3:
				_retry(b,action_id,"接应人手不足。鲁智深或武松须带至少两名有效战友到南门外。")
				return
			if _guarded(b,GATE_APPROACH,GATE_GUARD_RADIUS):
				_retry(b,action_id,"门前仍有抵抗。让外军清开南门后，再下达夺门指令。")
				return
			_open_gate(b,false)
		"daming_rescue":
			if not prison_open or _guarded(b,JAIL_ACTION,JAIL_GUARD_RADIUS):
				_retry(b,action_id,"牢院未通或近处仍有守军，先带军清开牢前再开枷。")
				return
			if rescued: return
			rescued=true
			if not signaled: b.mission.mark("daming_early_unlock","先开枷后举火，核心营救仍可继续")
			if actor in [chai,yue] and _inside_prison(b,chai) and _inside_prison(b,yue): b.mission.mark("daming_inner_unlock","柴进、乐和在牢内开枷救出二人")
			for u in [lu,shi]:
				u.faction=0
				u.is_captive=false
				u.is_hero=false
				u.base_speed=68
				u.art_variant="daming_rescued_"+u.key
				u.queue_redraw()
			if b.map.sample_scenery!=null: b.map.sample_scenery.set_story_object_state("prison_gate","open")
			b.mission.mark("daming_prisoners_freed","卢俊义、石秀已脱枷；两名伤员仍由玩家选中并护送，不自动走路")
			_hide_action(b,"daming_rescue")
			b.mission.add_level_button("daming_select_wounded","选中 · 待撤伤员","选中已获救且尚未撤出的卢俊义、石秀；镜头定位较远者，不自动下令。")
			b.mission.add_map_locator("城外接应地 · 二人撤离",EXIT_CELL)
			_update_briefing(b)
func _wounded_group(b) -> Array:
	# Derived from the original prisoners; selecting never moves or rescues them.
	if not rescued: return []
	return [lu,shi].filter(func(u): return alive(u) and b.units.has(u) and u.faction==0 and not u.is_captive and not u.garrisoned)

func _update_evacuation_button(b) -> void:
	var available := not _wounded_group(b).is_empty()
	var button: Button = b.mission.find_level_button("daming_evac_wounded")
	if button == null and available:
		button = b.mission.add_level_button("daming_evac_wounded", "送伤员出城",
			"派待令伤员前往城外接应地。先派战友清开退路。")
		button.get_parent().move_child(button, 0)
		b.mission.reveal_primary_level_button()
	if button != null:
		button.disabled = not available

func _in_exit_zone(b, point: Vector2) -> bool:
	return point.distance_to(b.map.cell_to_world(EXIT_CELL)) <= EXIT_RADIUS \
		and b.map.world_to_cell(point).y >= EXIT_MIN_ROW

func _order_wounded_evacuation(b) -> void:
	if not rescued or not gate_open or not alive(hall) or b.hud.touch_ui or not b._gameplay_rng_issue.is_empty():
		return
	var wounded := _wounded_group(b).filter(func(u: Unit) -> bool: return not _in_exit_zone(b, u.position))
	if wounded.is_empty():
		return
	var pending := wounded.filter(func(u: Unit) -> bool:
		return u._state == Unit.ST_IDLE and not u._hold_order_active and not u._patrolling \
			and u._target == null and u._queue.is_empty() and not u._action_queue_busy() \
			and not u.mission_order_active and u.mission_order_arrival_t <= 0.0)
	if pending.is_empty():
		if wounded.all(func(u: Unit) -> bool:
			return u._state == Unit.ST_MOVE and u._path_i < u._path.size() and _in_exit_zone(b, u._path[-1])):
			b.mission.set_feedback("伤员正在前往城外接应地。")
		else:
			b.mission.set_feedback(Localize.format_text("当前没有待令伤员。改派可先选人按 %s 停止。", Settings.key_label("stop")))
		return
	if _guarded(b,SOUTH_GATE,GATE_GUARD_RADIUS,true) or _guarded(b,EXIT_CELL,EXIT_RADIUS,true):
		b.mission.set_feedback("退路还有可见守军。派战友清开，再下令撤离。")
		return
	var exit_pos: Vector2 = b.map.cell_to_world(EXIT_CELL)
	var targets: Array = b._formation_targets(pending, exit_pos)
	var ordered := 0
	for i in range(pending.size()):
		var u: Unit = pending[i]
		var target: Vector2 = targets[i]
		if not _in_exit_zone(b, target):
			target = exit_pos
		var path: PackedVector2Array = b.map.find_path(u.position, target, u.faction, u.movement_profile)
		if target != exit_pos and (path.is_empty() or not _in_exit_zone(b, path[-1])):
			path = b.map.find_path(u.position, exit_pos, u.faction, u.movement_profile)
		if path.is_empty() or not _in_exit_zone(b, path[-1]):
			continue
		b._stamp_manual([u])
		u.order_move(path[-1])
		ordered += 1
	if ordered > 0:
		Sfx.play("order")
	if ordered == pending.size():
		b.mission.set_feedback(Localize.format_text("已派%d名伤员前往城外接应地。",ordered))
	elif ordered > 0:
		b.mission.set_feedback("已派出可撤伤员。另有伤员无法到达，请清开退路或手动改道。")
	else:
		b.mission.set_feedback("伤员暂时无法到达接应地。请清开退路或手动改道。")

func activate_mission_button(b,button_id: String) -> void:
	if b.phase!=b.Phase.FIGHT: return
	if button_id == SEND_SCOUT_FIRE:
		_order_scout_fire(b)
		return
	if button_id == SEND_UNLOCK:
		_order_unlock(b)
		return
	if button_id == SELECT_INSIDERS:
		_select_insiders(b)
		return
	if not rescued: return
	if button_id=="daming_evac_wounded":
		_order_wounded_evacuation(b)
		return
	if button_id!="daming_select_wounded": return
	var members := _wounded_group(b)
	if members.is_empty():
		b.mission.set_status(Localize.text("当前没有可选择的待撤伤员；原选区保留，驻守者需先出营。"))
		return
	var exit_pos: Vector2=b.map.cell_to_world(EXIT_CELL)
	members.sort_custom(func(a,z): return a.position.distance_squared_to(exit_pos)>z.position.distance_squared_to(exit_pos))
	b.select_members(members,false)
	b.center_camera_cell(b.map.world_to_cell(members[0].position))
	var prompt := "已选中%d名待撤伤员；派战友护送，轻点城外接应地前进。" if b.hud.touch_ui \
		else "已选中%d名待撤伤员；请右键下令，派战友沿途护送。"
	b.mission.set_status(Localize.format_text(prompt,members.size()))
func _cover_tick(b,delta: float) -> void:
	for u in spies:
		if not alive(u): continue
		var close: bool=b.units.any(func(e): return _effective(e) and e.faction==1 and not e.is_building and not e.is_worker and u.position.distance_to(e.position)<68 and b.map._segment_open(u.position,e.position))
		if bool(u.get_meta("daming_covered")):
			var suspicion: float=clampf(float(u.get_meta("daming_suspicion"))+(delta if close else -delta),0,2.5)
			u.set_meta("daming_suspicion",suspicion)
			if suspicion>=2.5: u._break_invis()
			if u._invis_t<=0:
				u.set_meta("daming_covered",false)
				u.display_name=u.setup_def.name+"·暴露"
				b.msg(SPY_EXPOSED_NOTICE[u.key],5)
		elif _near(b,u,SAFEHOUSE,SAFEHOUSE_RADIUS) and not _guarded(b,SAFEHOUSE,170):
			u.set_meta("daming_recover",float(u.get_meta("daming_recover"))+delta)
			if float(u.get_meta("daming_recover"))>=COVER_RECOVERY: _cover(u); b.msg(SPY_RESTORED_NOTICE[u.key],4)
		else: u.set_meta("daming_recover",0.0)
func _support_tick(b,delta: float) -> void:
	if not alive(enemy_hq):
		return
	train_t-=delta
	if train_t>0:
		return
	train_t=38
	escorts=escorts.filter(func(u): return alive(u))
	for lane in range(2):
		if escorts.size()>=12:
			break
		if not alive(posts[lane]) or (lane==1 and signal_left>0):
			continue
		var key: String="guan_gong" if ai_trained%3==2 else "guan_dao"
		var cost: Dictionary=b._defs.liang_gong if key=="guan_gong" else b._defs.liang_dao
		if not b.faction_spend(1,int(cost.cost_gold),int(cost.cost_wood)):
			continue
		var u=_guard(b,key,(OUTPOST if lane==0 else CITY_POST)+Vector2i(-3,1))
		if u == null:
			b.add_resources(int(cost.cost_gold),int(cost.cost_wood),1)
			return
		u.set_meta("source_lane",lane)
		u.order_amove(hall.position if lane==0 else b.map.cell_to_world(PRISON_CHECK))
		escorts.append(u)
		ai_trained+=1
		ai_spent_gold+=int(cost.cost_gold)
		ai_spent_wood+=int(cost.cost_wood)

func _update_pursuit(b) -> void:
	if pursuit_sent or not pursuit.any(alive): return
	if not pursuit_warned:
		if [lu,shi].any(func(u): return alive(u) and b.map.world_to_cell(u.position).y>=24):
			pursuit_warned=true
			b.lit_cells[ENEMY_HQ]=20.0
			b.msg("已有伤员离开牢区，北面留守队15秒后追向南门。可先派兵拦截。",7)
		return
	pursuit_t=maxf(0,pursuit_t-0.25)
	if pursuit_t>0: return
	pursuit_sent=true
	for u in pursuit:
		if alive(u):
			u.order_amove(b.map.cell_to_world(Vector2i(30,30)))
			u.order_amove(b.map.cell_to_world(EXIT_CELL),true)
	b.mission.mark("daming_pursuit","现存留守队开始追击，未新增或复生敌军")

func process(b,delta: float) -> void:
	if not alive(hall):
		return
	elapsed+=delta
	_support_tick(b,delta)
	if not b._gameplay_rng_issue.is_empty(): return
	signal_left=maxf(0,signal_left-delta)
	strategy_t-=delta
	if strategy_t>0:
		return
	strategy_t=0.25
	_cover_tick(b,0.25)
	if signaled and signal_left<=0 and not reserve_returned:
		reserve_returned=true
		for u in reserve:
			if alive(u):
				u.order_amove(b.map.cell_to_world(PRISON_CHECK))
		b.msg("救火调动结束，机动守军正赶回牢前；城内营恢复付费补兵。",6)
	if gate_open and not prison_open and not _guarded(b,PRISON_CHECK,160):
		if b.units.any(func(u): return _effective(u) and u.faction==0 and u.key in FIELD_KEYS and _near(b,u,PRISON_CHECK,70)):
			_open_prison(b,true)
			b.msg("外军已控制牢前，牢院通道打开；选一名好汉进入牢内开枷，其余军队守住退路。",6)
	if rescued:
		_update_pursuit(b)
		for record in [[lu,"daming_lu_safe","卢俊义已活着抵达城外接应地"],[shi,"daming_shi_safe","石秀已活着抵达城外接应地"]]:
			var u=record[0]
			if alive(u) and gate_open and _in_exit_zone(b,u.position):
				u.resolve_story("retreated")
				b.mission.mark(record[1],record[2])
		if b.mission.has_event("daming_lu_safe") and b.mission.has_event("daming_shi_safe"):
			b.mission.mark("daming_victory","两名获救者生还，梁山前营守住")
			b.win("卢俊义、石秀已一同活着出城，营救完成！城外经营、城内行动与护送战果按本局记录结算。")
	_update_briefing(b)
func on_unit_died(b,u) -> void:
	if u==hall: b.lose("梁山前营失守，接应与后勤被切断。可重开并留兵保护营地。")
	elif u==lu or u==shi: b.lose("卢俊义在营救途中阵亡；二人必须活着抵达接应地。" if u==lu else "石秀在营救途中阵亡；二人必须活着抵达接应地。")
	elif u==gate: _open_gate(b,true)
	elif u in posts:
		var index: int=posts.find(u)
		b.mission.mark("daming_post_%d"%index,SUPPLY_LOST_NOTICE[index])
	elif u==enemy_hq: b.mission.mark("daming_hq_fallen","留守大营已毁，两处补军停止；已经在场的留守队仍须提防")
	elif u in spies:
		if u==scout and not signaled: b.mission.block_action("daming_fire","时迁阵亡，火号无法办理；外军可直接击破南门继续营救。")
		if u in [chai,yue]:
			if not prison_open: b.mission.block_action("daming_admit","牢中内应不齐，外军可清开牢前强入。")
			if not signaled: b.mission.block_action("daming_fire","牢中内应不齐，火号路线不可用；仍可正面攻门救人。")
func campaign_debrief(mission) -> Array[Dictionary]:
	var gate_route := "未打开"
	if gate_open:
		gate_route = "火号接应夺门" if mission.has_event("daming_response_arrived") else "强攻破门"
	var prison_route := "未打开"
	if prison_open:
		prison_route = "乔装受验入牢" if mission.has_event("daming_prison_admitted") else "外军强开牢院"
	var pursuit_status := "追兵已出动" if pursuit_sent else "追兵未出动"
	if not pursuit.any(alive):
		pursuit_status = "出动后被击退" if pursuit_sent else "出动前被击退"
	return [
		{"source": "南门 · %s", "args": [gate_route]},
		{"source": "牢院 · %s", "args": [prison_route]},
		{"source": "留守追兵 · %s", "args": [pursuit_status]},
		{"source": "撤离 · 卢俊义 %s · 石秀 %s", "args": [
			_evacuation_result(lu, mission.has_event("daming_lu_safe")),
			_evacuation_result(shi, mission.has_event("daming_shi_safe")),
		]},
	]

func _evacuation_result(wounded: Unit, safe: bool) -> String:
	if safe:
		return "已撤离"
	if not is_instance_valid(wounded) or wounded.hp <= 0.0:
		return "阵亡"
	return "尚未撤出" if rescued else "尚未解枷"

func top_status(b) -> String:
	var s := coordination_state(b)
	if rescued:
		var status := Localize.format_text("大名府 · 撤出%d/2 · %s",[s.safe,Localize.text("南门已通" if gate_open else "须打开南门")])
		if not pursuit.any(alive):
			return status+"\n"+Localize.text("北面留守队已击退")
		if pursuit_sent:
			return status+"\n"+Localize.text("留守队正追向南门")
		if pursuit_warned:
			return status+"\n"+Localize.format_text("留守队%d秒后追击",ceili(pursuit_t))
		return status
	return Localize.format_text("大名府 · 牢内%d/2 · 门外%d/3 · 火号%s",[s.inside,s.crew,Localize.format_text("%d秒",ceili(signal_left)) if signal_left>0 else Localize.text("已过" if signaled else "待起")])
