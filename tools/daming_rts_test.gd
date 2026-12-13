extends "res://tools/zhujiazhuang_rts_test.gd"
## DAMING_TEST=contracts|assault|signal. Live routes never inject troops, money,
## damage or mission results; placement/freeze fixtures are limited to contracts.
const DAMING_BUILD_CELLS := [Vector2i(25,54),Vector2i(37,57),Vector2i(29,63),Vector2i(39,49),Vector2i(23,50),Vector2i(21,62),Vector2i(35,51),Vector2i(44,55),Vector2i(16,55),Vector2i(45,50),Vector2i(17,62)]
var skill_orders := 0
func _run() -> void:
	OS.set_environment("CAMPAIGN_QA","1")
	AudioServer.set_bus_mute(0,true)
	root.get_node("Settings").edge_scroll=false
	if OS.get_environment("DAMING_VISUAL")=="1": root.size=Vector2i(1440,900)
	route=OS.get_environment("DAMING_TEST")
	if route=="": route="contracts"
	out_dir="res://qa/daming_rts_20260905"
	build_cells=DAMING_BUILD_CELLS.duplicate()
	var flow=root.get_node("ContinueFlow")
	var until_ms:=Time.get_ticks_msec()+120000
	while not flow.can_launch() and Time.get_ticks_msec()<until_ms: await process_frame
	if not flow.can_launch():
		quit(2)
		return
	var managed:=OS.get_environment("LSH_SORTIE_ROUTE")!=""
	if managed:
		var profile:=OS.get_environment("LSH_CONTINUE_FLOW_PROFILE").replace("\\","/").simplify_path()
		if OS.get_environment("STEAM_DISABLED")!="1" or not profile.begins_with("D:/CodexTemp/") or not OS.get_user_data_dir().replace("\\","/").begins_with(profile+"/appdata/"):
			quit(2)
			return
		route=OS.get_environment("LSH_SORTIE_ROUTE")
		out_dir=OS.get_environment("RTS_TEST_OUT")
		DirAccess.make_dir_recursive_absolute(out_dir)
		if route=="orders":
			await _compare_plans()
			var data:={"checks":checks,"passed":failures.is_empty() and not play_metrics.is_empty(),"metrics":play_metrics,"failures":failures,"scope":"Action, damage, timing and placement fixtures with unlocked tactics, no live completion inferred"}
			FileAccess.open(out_dir+"/report.json",FileAccess.WRITE).store_string(JSON.stringify(data,"\t"))
			quit(0 if data.passed else 1)
			return
		if route=="raid":
			root.get_node("Campaign").records["level3"]={"cleared":true,"contract_version":2,"story_total":3,"best_done":0,"best_goal_ids":[]}
	var b=await _start("",7,5088120)
	if b==null:
		quit(2)
		return
	Engine.time_scale=4
	if route=="contracts": await _contracts_dm(b)
	else:
		var watch=load("res://tools/campaign_route_measurement.gd").new()
		watch.begin(b)
		await _play_dm(b)
		play_metrics["comparison"]=watch.finish(b)
	if route!="contracts":
		play_metrics["support"]=load("res://scripts/campaign_support.gd").selected(b.mission)
		play_metrics["debrief"]=b.level.campaign_debrief(b.mission)
		play_metrics["seed"]=5088120
	# Keep route count independent of the optional settle-before-free check.
	var route_checks:=checks
	await _dispose(b)
	var settlement_checks:=checks-route_checks
	if route=="contracts":
		b=await _start("skirmish")
		check(b._defs.shi_qian==load("res://scripts/defs.gd").UNITS.shi_qian and b._defs.hall==load("res://scripts/defs.gd").UNITS.hall,"spy/population/roster overrides do not leak to defense")
		await _dispose(b)
	Engine.time_scale=1
	check(checks-settlement_checks==({"contracts":36,"assault":5,"signal":7}.get(route,0)),"all expected route assertions executed")
	var result={"route":route,"checks":checks,"passed":failures.is_empty(),"failures":failures,"metrics":play_metrics,"scope":"isolated contract fixtures" if route=="contracts" else "automated actual economy and combat; not human fun acceptance"}
	DirAccess.make_dir_recursive_absolute(out_dir)
	FileAccess.open(out_dir+"/report.json" if managed else out_dir+"/"+route+".json",FileAccess.WRITE).store_string(JSON.stringify(result,"\t"))
	print("[daming-rts] ",JSON.stringify(result))
	quit(0 if failures.is_empty() else 1)
func _freeze_foes(b) -> void:
	for u in b.units:
		if u.faction==1: u.set_physics_process(false)
func _contracts_dm(b) -> void:
	var l=b.level
	check(l.get_script().resource_path.ends_with("level8_daming_rts.gd"),"level8 enters persistent RTS chapter")
	check(b.economy and b.fog and b.used_pop()==19 and b.pop_cap==24,"opening real economy/population matches deployed troops")
	check(b.find_unit("song_jiang")==null and b._defs.hall.produces.has("wu_yong"),"Song Jiang remains on Liangshan; Wu Yong commands field camp")
	for key in ["liang_dao","liang_qiang","liang_gong","siege_cata","siege_ram","arrow_tower","wu_yong","lu_zhishen","wu_song"]:
		check(_shared_definition_matches(b,key),"shared combat/costs unchanged; only declared enemy fortification allowed: "+key)
	check(l.lu.faction==2 and l.shi.faction==2 and l.lu.is_captive and l.shi.is_captive,"bound prisoners are neutral and cannot reveal city or fill field hero bar")
	check(l.reserve.size()==6 and l.pursuit.size()==6,"all diversion and pursuit soldiers exist before trigger")
	check(b.map.find_path(l.strategist.position,b.map.cell_to_world(l.PRISON_CHECK)).is_empty(),"closed gates prevent outside army from entering city")
	check(not b.map.find_path(l.chai.position,b.map.cell_to_world(l.PRISON_CHECK)).is_empty(),"inside agents can reach prison check without outside gate")
	check(b.map.find_path(l.chai.position,b.map.cell_to_world(l.PRISON_INSIDE)).is_empty(),"locked prison prevents walking through inner wall")
	var gold_before: int=b.gold
	var wood_before: int=b.wood
	await _wait(20)
	check(b.gold>gold_before and b.wood>wood_before,"camp workers really harvest and unload both resources")
	check(_place(b,"house"),"normal player building placement works in expanded camp")
	await _wait(25)
	check(b.pop_cap>24,"worker completes house without scripted stage reset")
	var barracks=b.units.filter(func(u): return u.faction==0 and u.key=="barracks")[0]
	var count: int=b.units.filter(func(u): return alive(u) and u.faction==0 and u.key=="liang_qiang").size()
	var old_gold: int=b.gold
	check(b.queue_train(barracks,"liang_qiang",false) and b.gold<old_gold,"ordinary troop recruitment debits real account")
	await _wait(25)
	check(b.units.filter(func(u): return alive(u) and u.faction==0 and u.key=="liang_qiang").size()==count+1,"recruited troop appears after actual timer")
	_freeze_foes(b)
	for worker in l.enemy_workers: worker.set_physics_process(false)
	b.faction_res[1]={"gold":0.0,"wood":0.0}
	l.train_t=0
	l._support_tick(b,1)
	check(l.ai_trained==0,"unfunded camps cannot add reinforcements")
	b.faction_res[1]={"gold":200.0,"wood":200.0}
	l.train_t=0
	l._support_tick(b,1)
	check(l.ai_trained==2 and b.faction_gold(1)<200,"both camps pay shared troop costs")
	l.signal_left=90
	l.train_t=0
	l._support_tick(b,1)
	check(l.ai_trained==3 and l.escorts[-1].get_meta("source_lane")==0,"signal pauses only inner production, outside threat remains")
	l.posts[0].take_damage(99999,l.strategist,true,true)
	l.train_t=0
	l._support_tick(b,1)
	check(l.ai_trained==3,"destroyed outside camp plus signal stops both active sources")
	l.signal_left=0
	l.train_t=0
	l._support_tick(b,1)
	check(l.ai_trained==4 and l.escorts[-1].get_meta("source_lane")==1,"inner camp resumes paid recruitment after signal window")
	# Actual fire dispatch rejects missing inside actors, without erasing camp.
	l.scout.position=b.map.cell_to_world(l.FIRE_CELL+Vector2i(0,1))
	_click(b,[l.scout],l.FIRE_CELL)
	await _wait(4)
	check(not l.signaled and not b.mission.actions.daming_fire.done,"early signal rejects absent prison agents and remains retryable")
	check(alive(l.hall) and b.pop_cap>24,"failed spy task preserves established economy")
	var gate_visual=load("res://scripts/campaign_gate_visual.gd")
	var size=Vector2(512,512)
	var tr: Transform2D=gate_visual.source_transform(l.gate,size)
	var endpoint: Vector2=b.map.project(Vector2(-64,0))
	check((tr*(l.gate.get_meta("campaign_gate_source_left")*size)).distance_to(-endpoint)<0.01 and (tr*(l.gate.get_meta("campaign_gate_source_right")*size)).distance_to(endpoint)<0.01,"authored city gate feet meet correct wall ends")
	check(absf(tr.y.x)<0.001 and tr.y.y>0,"mirrored city gate roof stays upright")
	l.gate.take_damage(99999,l.strategist,true,true)
	check(l.gate_open and b.mission.has_event("daming_gate_breached"),"direct gate damage opens route without choosing a story action")
	check(not b.map.find_path(l.strategist.position,b.map.cell_to_world(l.PRISON_CHECK)).is_empty(),"destroyed gate restores actual outside-to-city path")
	l.scout.take_damage(99999,l.posts[1],true,true)
	check(b.phase==b.Phase.FIGHT and b.mission.actions.daming_fire.actor_button.disabled,"lost scout blocks optional fire but leaves core rescue playable")
	l.lu.take_damage(99999,l.posts[1],true,true)
	check(b.phase==b.Phase.END and not b.mission.has_event("daming_victory"),"bound prisoner death correctly fails the core mission")
func _economy_dm(b) -> void:
	_mine_idle_workers(b)
	var own: Array=b.units.filter(func(u): return alive(u) and u.faction==0 and u.is_building)
	var reserve_gold := 0
	if not own.any(func(u): return u.is_constructing):
		var key := ""
		if b.pop_cap-b.used_pop()-b._queued_pop()<7 and b.pop_cap<84: key="house"
		elif not own.any(func(u): return u.key=="siege_workshop"): key="siege_workshop"
		elif own.filter(func(u): return u.key=="barracks").size()<2: key="barracks"
		if key!="" and not _place(b,key): reserve_gold=int(b._defs[key].cost_gold)
	var workers: Array=b.units.filter(func(u): return alive(u) and u.faction==0 and u.is_worker)
	var cata_count: int=b.units.filter(func(u): return alive(u) and u.faction==0 and u.key=="siege_cata").size()
	var ram_count: int=b.units.filter(func(u): return alive(u) and u.faction==0 and u.key=="siege_ram").size()
	for building in own:
		if building.is_constructing or not building._train_queue.is_empty(): continue
		var key := ""
		if building.key=="hall" and workers.size()<10: key="lou_luo"
		elif building.key=="barracks" and (cata_count>=2 or b.gold>135): key=["liang_qiang","liang_gong","liang_dao","liang_gong"][units_queued%4]
		elif building.key=="siege_workshop":
			if cata_count<2: key="siege_cata"
			elif ram_count<2: key="siege_ram"
		if key!="" and b.gold>=int(b._defs[key].cost_gold)+reserve_gold and b.queue_train(building,key,false):
			units_queued+=1
			units_queued_by_key[key]=int(units_queued_by_key.get(key,0))+1
	for hero in b.units:
		if alive(hero) and hero.faction==0 and hero.is_hero and hero.key in b.level.FIELD_KEYS:
			for slot in range(4):
				if hero.can_learn(slot): b.learn_slot(hero,slot)
func _skills_dm(b,army: Array) -> void:
	for hero in army:
		if not hero.is_hero or hero._cast_t>0: continue
		var foes: Array=b.units.filter(func(u): return alive(u) and u.faction==1 and u.fog_visible and not u.is_building and hero.position.distance_to(u.position)<230)
		if foes.is_empty(): continue
		foes.sort_custom(func(a,z): return hero.position.distance_to(a.position)<hero.position.distance_to(z.position))
		for slot in [0,1,3]:
			if slot>=hero.slot_count() or not hero.slot_ready(slot): continue
			b.select_members([hero],false)
			b._cast_ability_slot(slot)
			if b._ability_armed!="": b._cast_armed_at(b.to_screen(foes[0].position))
			skill_orders+=1
			break
func u_hp(unit) -> float:
	return unit.hp if is_instance_valid(unit) else 0.0


func _play_dm(b, stop_at := Callable(), stagger_evacuation := false) -> void:
	var l=b.level
	var time := 0.0
	var next_log := 0.0
	var start_hall=l.hall
	var phase := "extract" if l.rescued else "outpost"
	var spy_phase := "approach" if route=="signal" else "outside"
	var scout_phase := "east"
	var runner=null
	var departure:=false
	var captured := {}
	while b.phase==b.Phase.FIGHT and time<900:
		if stop_at.is_valid() and stop_at.call():
			return
		_economy_dm(b)
		var army: Array=b.units.filter(func(u): return alive(u) and u.faction==0 and not u.is_worker and not u.is_building and not u.is_noncombat and u.key not in l.SPY_KEYS)
		var target=null
		var cell: Vector2i=l.OUTPOST
		if phase=="outpost":
			if alive(l.posts[0]): target=l.posts[0]
			else: phase="signal" if route=="signal" else "gate_tower"
		if phase=="signal":
			# Keep artillery away from the gate. A cleared approach plus
			# three live comrades is enough for the mission order.
			army=army.filter(func(u):return u.key in l.FIELD_KEYS)
			cell=Vector2i(30,46)
			if l.gate_open: phase="prison_tower"
			elif l.signaled:
				cell=Vector2i(30,44)
				var opener=b.find_unit("lu_zhishen")
				if not alive(opener):opener=b.find_unit("wu_song")
				if alive(opener) and not l._guarded(b,l.GATE_APPROACH,150):
					_action(b,opener,"daming_gate")
					army.erase(opener)
		if phase=="gate_tower":
			cell=l.GATE_APPROACH
			if alive(l.towers[0]):target=l.towers[0]
			else:phase="gate"
		if phase=="gate":
			cell=l.GATE_APPROACH
			if l.gate_open:phase="prison_tower"
			else:target=l.gate
		if phase=="prison_tower":
			cell=Vector2i(22,25)
			if l.signaled and army.any(func(u):return l._near(b,u,l.PRISON_CHECK,260)):phase="rescue"
			elif alive(l.towers[1]):target=l.towers[1]
			else:phase="rescue"
		if phase=="rescue":
			cell=l.PRISON_CHECK
			if not l.rescued and l.prison_open and not l._guarded(b,l.JAIL_ACTION,120):
				if not alive(runner):
					var team:Array=army.filter(func(u):return u.key in l.RESCUERS)
					var door:Vector2=b.map.cell_to_world(l.JAIL_ACTION)
					team.sort_custom(func(u,v):return u.position.distance_squared_to(door)<v.position.distance_squared_to(door))
					if route=="signal" and l._inside_prison(b,l.chai):runner=l.chai
					elif not team.is_empty():runner=team[0]
				if alive(runner):
					if not runner.mission_order_active:_action(b,runner,"daming_rescue")
					army.erase(runner)
			if l.rescued:phase="extract"
		if phase=="extract":
			cell=Vector2i(30,30)
			army.erase(l.lu)
			army.erase(l.shi)
			if stagger_evacuation:
				var prisoner=l.lu if alive(l.lu) else l.shi
				if alive(prisoner):_click(b,[prisoner],l.EXIT_CELL)
			elif not departure or [l.lu,l.shi].any(func(u):return alive(u) and u._state==u.ST_IDLE):
				l.activate_mission_button(b,"daming_evac_wounded")
				departure=true
				orders+=1

		# Cross on the centre line between the prison guards. Yue stays
		# three tiles south of Chai during the document check.
		if route=="signal" and not l.signaled and not l.gate_open:
			if alive(l.scout):
				if scout_phase=="east":
					_click(b,[l.scout],Vector2i(44,16))
					if b.map.world_to_cell(l.scout.position).y<=17:scout_phase="west"
				elif scout_phase=="west":
					# Stay south of Wen Da and east of the last patrol.
					_click(b,[l.scout],Vector2i(39,16))
					if l._near(b,l.scout,Vector2i(39,16),36):scout_phase="north"
				elif scout_phase=="north":
					# The sentries overlook the south face. Reach the north
					# side before using the normal fire dispatch.
					_click(b,[l.scout],Vector2i(35,13))
					if l._near(b,l.scout,Vector2i(35,13),36):scout_phase="wait"
			if alive(l.chai) and alive(l.yue):
				if l.prison_open:
					spy_phase="inside"
					if not l._inside_prison(b,l.chai):_click(b,[l.chai],Vector2i(19,18))
					if not l._inside_prison(b,l.yue):_click(b,[l.yue],l.PRISON_INSIDE)
					if l._inside_prison(b,l.chai) and l._inside_prison(b,l.yue):spy_phase="ready"
				elif l.chai._invis_t<=0 or l.yue._invis_t<=0:
					spy_phase="approach"
					for agent in [l.chai,l.yue]:
						if not l._near(b,agent,l.SAFEHOUSE,74):_click(b,[agent],l.SAFEHOUSE)
				elif spy_phase=="approach":
					_click(b,[l.yue],Vector2i(19,27))
					_click(b,[l.chai],Vector2i(19,26))
					if l._near(b,l.yue,l.PRISON_CHECK,118) and l._near(b,l.chai,Vector2i(19,26),24):spy_phase="admit"
				elif not l.chai.mission_order_active:_action(b,l.chai,"daming_admit")
			if spy_phase=="ready" and phase=="signal" and scout_phase=="wait" and alive(l.scout):
				# Keep the party on the move while Shi Qian signals.
				# A guard near the plaza is not necessarily in the lane.
				if b.mission.active_action_id!="daming_fire" and not l.scout.mission_order_active:
					l.activate_mission_button(b,l.SEND_SCOUT_FIRE)
					orders+=1
					if not l.scout.mission_order_active:_action(b,l.scout,"daming_fire")
					print("[dispatch] ",time," order=",l.scout.mission_order_active," patrols=",l.patrols.map(func(u):return b.map.world_to_cell(u.position) if alive(u) else null))
		if route=="signal" and l.signaled and alive(l.scout) and scout_phase!="return":
			_click(b,[l.scout],l.SAFEHOUSE)
			scout_phase="return"

		if army.size()>=8 or time>120 or phase=="signal":
			army=army.filter(func(u):return b.mission._actor!=u)
			if not army.is_empty():
				if alive(target) and b.is_visible_world(target.position):
					b.select_members(army,false)
					b._issue_order(b.to_screen(target.position),false)
					orders+=1
				else:_click(b,army,cell,true)
		_skills_dm(b,army)
		if OS.get_environment("DAMING_VISUAL")=="1" and DisplayServer.get_name()!="headless":
			for shot in [["fire_signal",l.signaled,l.FIRE_CELL],["gate_open",l.gate_open,l.SOUTH_GATE],["prisoners_freed",l.rescued,l.PRISON_INSIDE]]:
				if shot[1] and not captured.has(shot[0]):
					captured[shot[0]]=true
					b.camera.zoom=Vector2.ONE*1.1
					b.center_camera_cell(shot[2])
					await RenderingServer.frame_post_draw
					root.get_texture().get_image().save_png(out_dir+"/"+shot[0]+".png")
		if time>=next_log:
			print("[daming-play] t=",int(time)," phase=",phase," spies=",spy_phase," army=",army.size()," cover=",l.spies.map(func(u): return alive(u) and u._invis_t>0)," gate=",l.gate_open," fire=",l.signaled," prison=",l.prison_open," rescued=",l.rescued," hall=",l.hall.hp if alive(l.hall) else 0)
			print("[infiltration] ",scout_phase," cells=",l.spies.map(func(u):return b.map.world_to_cell(u.position) if alive(u) else null)," crew=",l._gate_crew(b).size()," actor=",b.mission.active_action_id," runner=",b.map.world_to_cell(runner.position) if alive(runner) else null," guarded=",l._guarded(b,l.JAIL_ACTION,120))
			next_log+=2.5 if time<50 else 30
		if route=="signal" and not l.signaled and (not alive(l.scout) or l.gate_open):
			check(false,"cannot complete the original fire objective from here")
			break
		await _wait(1.25)
		time+=1.25
	check(b.phase==b.Phase.END and b.mission.has_event("daming_victory"),route+" route wins using real economy and battle")
	check(buildings_started>=2 and units_queued>=8 and units_queued_by_key.get("siege_cata",0)>=1,"route uses construction and paid army/siege production")
	check(l.hall==start_hall and alive(l.hall),"camp survives without phase redeployment")
	check(l.lu.story_outcome=="retreated" and l.shi.story_outcome=="retreated","same two prisoners actually reach exit alive")
	check(not alive(l.posts[0]),"route cuts paid outside reinforcement source")
	var result: Dictionary=b.mission.result_snapshot(b.mission.has_event("daming_victory"))
	if OS.get_environment("DAMING_VISUAL")=="1" and DisplayServer.get_name()!="headless":
		b.center_camera_cell(l.EXIT_CELL)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out_dir+"/signal_result.png")
	if route=="signal":
		check(l.signaled and not b.mission.has_event("daming_gate_breached"),"infiltration signal allows intact gate to open")
		check(result.story_complete and result.story_done==3,"live signal route completes all three story contracts")
	play_metrics={"game_seconds":time,"phase":phase,"spy_phase":spy_phase,"buildings_started":buildings_started,"units_queued":units_queued,"units_queued_by_key":units_queued_by_key,"orders":orders,"skill_orders":skill_orders,"ai_trained":l.ai_trained,"camp_hp":u_hp(l.hall),"prisoner_hp":[u_hp(l.lu),u_hp(l.shi)],"result":result,"events":b.mission.events.keys()}


func _compare_plans() -> void:
	var camp=root.get_node("Campaign")
	var catalog=load("res://scripts/campaign_support.gd")
	var tactics=load("res://scripts/campaign_tactics.gd")
	check(catalog.available("level8")==["south_gate"],"fresh start only has base deployment")
	for id in tactics.CONTRACTS:
		var rule:Dictionary=tactics.CONTRACTS[id]
		camp.records[id]={"cleared":true,"contract_version":rule.version,"best_goal_ids":rule.ids.duplicate(),"story_complete":true,"story_total":rule.ids.size(),"best_done":rule.ids.size(),"earned_tactic":tactics.REWARDS[id].special}
	var options:Array=catalog.available("level8")
	check(options.size()==5,"all plans available")
	# Each completed battle reloads the actual private profile. Restore the
	# same unlocked setup before each separate placement experiment.
	var unlocked:Dictionary=camp.records.duplicate(true)
	for plan in options:
		camp.records=unlocked.duplicate(true)
		camp.support_preferences[camp.cloud_owner+"/level8"]=plan
		var b=await _start("",7,5088120)
		if b==null: return
		var m=b.mission
		check(catalog.selected(m)==plan and tactics.valid_sortie("level8",m.events.keys(),100000),"one valid plan "+plan)
		check(not m.has_event(catalog.SPENT),"no opening trigger "+plan)
		await _probe_plan(b,plan)
		check(tactics.valid_sortie("level8",m.events.keys(),100000),"valid deployed events "+plan)
		await _dispose(b)


func _probe_plan(b,plan:String) -> void:
	var l=b.level
	var m=b.mission
	var wu=b.find_unit("wu_song")
	var monk=b.find_unit("lu_zhishen")
	var swords:Array=b.units.filter(func(u):return alive(u) and u.faction==0 and u.key=="liang_dao")
	var sample:={"wu":str(b.map.world_to_cell(wu.position)),"monk":str(b.map.world_to_cell(monk.position)),"scout":str(b.map.world_to_cell(l.scout.position)),"swords":swords.map(func(u):return str(b.map.world_to_cell(u.position)))}
	check(alive(monk) and alive(wu) and alive(l.scout) and not l.signaled and not l.gate_open,"original cast, gate still closed "+plan)
	check(swords.size()==2 and swords.all(func(u):return (b.map.world_to_cell(u.position).y==46)==(plan=="south_gate")),"only base gets the gate pair")
	b.select_members([wu,swords[0]],false)
	var serial:int=wu._order_serial
	l.activate_mission_button(b,l.SWAP)
	check(b.selection.has(l.chai) and b.selection.has(l.yue),"select insiders")
	b.select_single(l.scout,false)
	l.activate_mission_button(b,l.SWAP)
	check(b.selection.size()==2 and b.selection.has(wu) and b.selection.has(swords[0]) and wu._order_serial==serial,"restore field selection without new orders")
	l.activate_mission_button(b,l.SWAP)
	check(b.selection==[l.scout],"restore specific insider")
	if plan=="wu_advance":
		var active:Array=b.units.filter(func(u):return m.has_event("daming_first_%d" % u.entity_id))
		_click(b,[wu]+active,l.GATE_APPROACH)
		await _wait(0.45)
		check(wu._temp_move_boost_t>0.0 and active.size()==2 and active.all(func(u):return u._temp_move_boost_t>0.0) and monk._temp_move_boost_t<=0.0,"Wu and his pair move faster")
		sample["speed_left"]=wu._temp_move_boost_t
	if plan=="shi_scout" or plan=="south_gate":
		var patrol=l.patrols.front()
		var old_pos:Vector2=patrol.position
		patrol.position=l.scout.position+Vector2(20,0)
		for i in 7:l._cover_tick(b,0.25)
		check((l.scout._invis_t>0.0)==(plan=="shi_scout"),"first inspection extension "+plan)
		sample["covered_1_75"]=l.scout._invis_t>0.0
		patrol.position=old_pos
		if plan=="shi_scout":
			for i in 8:l._cover_tick(b,0.25)
			check(not m.has_event(l.SCOUT_GRACE),"no recurring inspection grace")
	if plan=="south_gate":
		l.scout.take_damage(100000,null,false,true)
		check(l.scout.story_outcome=="retreated" and not l.scout.visible and not m.actions.daming_fire.blocked_reason.is_empty(),"wounded scout leaves assault available")
		l.gate.take_damage(100000,null,false,true)
		l._open_prison(b,true)
	else:
		l._open_prison(b,false)
		for agent in [l.chai,l.yue]:
			agent.position=b.map.cell_to_world(l.PRISON_INSIDE)
			agent.order_stop()
		l._stand_by(b)
		check(m.has_event("daming_waiting") and not l.signaled,"waiting does not ignite tower")
		check([l.chai,l.yue].all(func(u):return u.stance==u.STANCE_PASSIVE and not u._hold_order_active),"waiting spies stay passive, including ranged agents")
		l.scout.position=b.map.cell_to_world(l.FIRE_CELL)
		l.on_mission_action(b,"daming_fire",l.scout)
		check(l.signaled and l.signal_left==30.0 and l.tower_silence_left==60.0 and not l.gate_open,"signal does not open gate")
		if plan=="shi_scout":
			l.gate.take_damage(100000,null,false,true)
			check(m.has_event("daming_gate_breached") and not m.has_event("daming_response_arrived"),"fire followed by breach")
		else:
			var lead=monk if plan=="lu_escort" else wu
			for u in [lead]+swords:u.position=b.map.cell_to_world(l.GATE_APPROACH)
			for e in b.units:
				if alive(e) and e.faction==1 and not e.is_building and l._near(b,e,l.GATE_APPROACH,220): e.position=b.map.cell_to_world(l.ENEMY_HQ)
			l.on_mission_action(b,"daming_gate",lead)
			check(m.has_event("daming_response_arrived"),"actual gate leader "+lead.key)
	if plan=="wu_advance":
		l.hall.take_damage(100000,null,false,true)
		check(b.phase==b.Phase.END and not l.victory,"successful response but loss")
	else:
		for guard in b.units:
			if alive(guard) and guard.faction==1 and not guard.is_building and l._near(b,guard,l.JAIL_ACTION,180):guard.position=b.map.cell_to_world(l.ENEMY_HQ)
		l.on_mission_action(b,"daming_rescue",l.chai if l.signaled else wu)
		check(l.rescued and l.gate_open and not l.victory,"both must leave after release")
		if plan=="lu_escort":
			monk.position=l.lu.position+Vector2(28,0)
			l.lu.take_damage(4.0,null,false,true)
			l._deploy_relief(b)
			check(l.lu._damage_reduction_t>0 and l.shi._damage_reduction_t>0,"Lu protects the two nearby survivors")
		if plan=="wu_intercept":
			l.lu.position=b.map.cell_to_world(Vector2i(30,28))
			l._update_pursuit(b,0.25)
			l._update_pursuit(b,9.1)
			check(l.pursuit_sent,"first pursuit launched")
			wu.position=l.wen_da.position+Vector2(35,0)
			wu.take_damage(4.0,l.wen_da,false,true)
			l._deploy_relief(b)
			check(l.wen_da.temp_speed<0.6 and m.has_event("campaign_tactic_spent"),"Wu slows the first pursuit on contact")
		l.lu.position=b.map.cell_to_world(l.EXIT_CELL)
		l.process(b,0.35)
		check(m.has_event("daming_lu_safe") and not l.victory,"one escape insufficient")
		l.shi.position=b.map.cell_to_world(l.EXIT_CELL)
		l.process(b,0.35)
		var res:Dictionary=m.result_snapshot(l.victory)
		check(l.victory and res.done_ids.has("daming_signal")== (plan in ["lu_escort","wu_intercept"]),"special only for the joint gate response")
		sample["done"]=res.done_ids
		sample["debrief"]=l.campaign_debrief(m)
	play_metrics[plan]=sample
