extends "res://tools/zhujiazhuang_rts_test.gd"
## LHMR_TEST=contracts|defend|raid. Live routes use paid production and normal
## commands. Contract fixtures that reposition/freeze entities are separate.
var skill_orders := 0
func _run() -> void:
	OS.set_environment("CAMPAIGN_QA","1")
	AudioServer.set_bus_mute(0,true)
	root.get_node("Settings").edge_scroll=false
	route=OS.get_environment("LHMR_TEST")
	if route=="": route="contracts"
	out_dir="res://qa/lianhuanma_rts_20260905"
	if not OS.get_environment("RTS_TEST_OUT").is_empty(): out_dir=OS.get_environment("RTS_TEST_OUT")
	build_cells=[Vector2i(5,28),Vector2i(5,35),Vector2i(12,36),Vector2i(17,36),Vector2i(12,23),Vector2i(16,24),Vector2i(9,43),Vector2i(20,34)]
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
	var b=await _start("",3,5088120)
	if b==null:
		quit(2)
		return
	Engine.time_scale=4
	if route=="contracts": await _contracts_lhm(b)
	else:
		var watch=load("res://tools/campaign_route_measurement.gd").new()
		watch.begin(b)
		await _play_lhm(b)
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
		check(b._defs.gou_lian==load("res://scripts/defs.gd").UNITS.gou_lian,"hook recruitment overrides do not leak to defense")
		check(b._defs.barracks==load("res://scripts/defs.gd").UNITS.barracks,"chapter barracks menu does not leak to defense")
		await _dispose(b)
	check(checks-settlement_checks==({"contracts":42,"defend":5,"raid":6}.get(route,0)),"all expected route assertions executed")
	Engine.time_scale=1
	DirAccess.make_dir_recursive_absolute(out_dir)
	var result := {"route":route,"checks":checks,"passed":failures.is_empty(),"failures":failures,"metrics":play_metrics,"scope":"isolated boundary fixtures" if route=="contracts" else "automated actual economy/combat, not human fun acceptance"}
	FileAccess.open(out_dir+"/report.json" if managed else out_dir+"/"+route+".json",FileAccess.WRITE).store_string(JSON.stringify(result,"\t"))
	print("[lhm-rts] ",JSON.stringify(result))
	quit(0 if failures.is_empty() else 1)
func _contracts_lhm(b) -> void:
	var l=b.level
	check(b.level.get_script().resource_path.ends_with("level4_lianhuanma_rts.gd"),"campaign level4 menu loads the persistent RTS level")
	check(b.economy and b.fog and b.used_pop()==20 and b.pop_cap==24,"real economy and opening population are consistent")
	check(b._defs.barracks.produces.has("gou_lian") and b._defs.gou_lian.cost_gold==36 and b._defs.gou_lian.pop==2,"hook soldiers have explicit paid recruitment")
	for key in ["liang_dao","liang_qiang","liang_gong","liang_ma","caltrop_tower","arrow_tower","siege_cata"]:
		check(b._defs[key]==load("res://scripts/defs.gd").UNITS[key],"shared combat/economy unchanged: "+key)
	for field in ["hp","atk","cd","range","speed","bonus_cav"]: check(b._defs.gou_lian[field]==load("res://scripts/defs.gd").UNITS.gou_lian[field],"hook combat definition unchanged: "+field)
	check(l.riders.size()==12,"all twelve finite riders exist from deployment")
	for cell in [l.LANES[0],l.LANES[1],l.NORTH_POST,l.SOUTH_POST,l.ENEMY_CAMP,l.DRILL]:
		check(not b.map.find_path(l.song.position,b.map.cell_to_world(cell)).is_empty(),"strategic destination reachable: "+str(cell))
	var gold_before: int=b.gold
	var wood_before: int=b.wood
	await _wait(20)
	check(b.gold>gold_before and b.wood>wood_before,"workers gather and unload both resources")
	check(_place(b,"house"),"player can place a population building")
	await _wait(25)
	check(b.pop_cap>24,"worker finishes house and adds population")
	var barracks=b.units.filter(func(u): return u.faction==0 and u.key=="barracks")[0]
	var before: int=b.gold
	check(b.queue_train(barracks,"gou_lian",false) and b.gold==before-36,"hook recruitment debits actual gold")
	await _wait(21)
	check(b.units.filter(func(u): return alive(u) and u.faction==0 and u.key=="gou_lian").size()==3,"paid hook soldier appears after real training time")
	# Isolate finite enemy-account contracts from their miners and battle.
	for worker in l.enemy_workers: worker.set_physics_process(false)
	b.faction_res[1]={"gold":0.0,"wood":0.0}
	var old_trained: int=l.ai_trained
	l.escort_t=0
	l._support_tick(b,1)
	check(l.ai_trained==old_trained,"unfunded supply posts cannot spawn escorts")
	b.faction_res[1]={"gold":200.0,"wood":200.0}
	l.escort_t=0
	l._support_tick(b,1)
	check(l.ai_trained==old_trained+2 and b.faction_gold(1)<200,"both live supply posts pay for escorts")
	var old_time: float=l.waves[0].time
	l.posts[0].take_damage(999999,l.song,true,true)
	check(l.waves[0].time==old_time+45 and b.mission.has_event("lhm_supply_0"),"raiding source delays unsent north riders and records result")
	old_trained=l.ai_trained
	l.escort_t=0
	l._support_tick(b,1)
	check(l.ai_trained==old_trained+1,"destroyed supply post stops only its own future escorts")
	l._send_wave(b,1)
	var wave_before: bool=l.waves[1].sent
	l.posts[1].take_damage(999999,l.song,true,true)
	check(wave_before and l.waves[1].sent and l.riders.size()==12,"destroyed supply cannot erase or duplicate launched riders")
	old_trained=l.ai_trained
	l.escort_t=0
	l._support_tick(b,1)
	check(l.ai_trained==old_trained,"two destroyed posts end escort production")
	# Real attacks after a clearly labelled placement fixture.
	for u in b.units:
		if u.faction==1: u.set_physics_process(false)
	var rider=l.riders[0]
	var neighbor=l.riders[1]
	rider.position=b.map.cell_to_world(l.LANES[0])
	neighbor.position=rider.position+Vector2(110,0)
	l._rider_tick(b)
	check(rider._damage_reduction_sources.has(l.LINK_SOURCE),"nearby linked riders receive formation protection")
	neighbor.position+=Vector2(400,0)
	l._rider_tick(b)
	check(not rider._damage_reduction_sources.has(l.LINK_SOURCE),"isolated rider loses linked protection")
	var hooks: Array=b.units.filter(func(u): return alive(u) and u.faction==0 and u.key=="gou_lian")
	for i in range(hooks.size()):
		hooks[i].position=rider.position+Vector2(-36-i*20,10)
		hooks[i].order_hold_position()
		hooks[i].set_physics_process(false)
	hooks[1]._disarm_t=10
	hooks[2].position+=Vector2(300,0)
	hooks[0]._target=rider
	l._rider_tick(b)
	check(not bool(rider.get_meta("formation_broken")),"one effective hook soldier cannot break a rider")
	hooks[1]._disarm_t=0
	hooks[0].set_physics_process(true)
	hooks[1].set_physics_process(true)
	b.fog=false
	for u in b.units: u.fog_visible=true; u.show()
	await _wait(0.5) # Rebuild battle spatial index after the placement fixture.
	b.select_members([hooks[0],hooks[1]],false)
	b._issue_order(b.to_screen(rider.position),false)
	await _wait(1.5)
	print("[hook-contract] hp=",rider.hp," broken=",rider.get_meta("formation_broken")," terrain=",b.map.t_world(rider.position)," hooks=",l._hook_team(b,rider).size()," target=",hooks[0]._target," state=",hooks[0]._state)
	check(bool(rider.get_meta("formation_broken")) and rider.hp<rider.max_hp,"two actual hook attackers break and damage an impeded rider")
	var old_hall=l.hall
	l.lhm_killed=12 # Boundary: victory must still require enemy HQ.
	await _wait(0.5)
	check(b.phase==b.Phase.FIGHT and l.hall==old_hall,"defeating riders alone neither wins nor resets the camp")
	l.hall.take_damage(999999,l.hu,true,true)
	check(b.phase==b.Phase.END and not b.mission.has_event("lhm_victory"),"mid-campaign hall loss ends in defeat")
func _economy_lhm(b) -> void:
	_mine_idle_workers(b)
	var own: Array=b.units.filter(func(u): return alive(u) and u.faction==0 and u.is_building)
	var reserve_gold := 0
	if not own.any(func(u): return u.is_constructing):
		var building_key := ""
		if b.pop_cap-b.used_pop()-b._queued_pop()<8 and b.pop_cap<84: building_key="house"
		elif own.filter(func(u): return u.key=="barracks").size()<2: building_key="barracks"
		elif not own.any(func(u): return u.key=="siege_workshop"): building_key="siege_workshop"
		if building_key!="" and not _place(b,building_key): reserve_gold=int(b._defs[building_key].cost_gold)
	var worker_count: int=b.units.filter(func(u): return alive(u) and u.faction==0 and u.is_worker).size()
	var advancing:bool=b.level.lhm_killed>=12 or (route=="raid" and b.level.elapsed>=210)
	var artillery:int=b.units.filter(func(u):return alive(u) and u.faction==0 and u.key=="siege_cata").size()
	for building in own:
		if building.is_constructing or not building._train_queue.is_empty(): continue
		var key := ""
		if building.key=="barracks":
			if not advancing:key=["gou_lian","liang_gong","liang_qiang","gou_lian","liang_dao"][units_queued%5]
			elif artillery>=2 or b.gold>=145:key=["liang_dao","liang_gong","liang_qiang","liang_gong"][units_queued%4]
		elif building.key=="siege_workshop" and advancing and artillery<3:key="siege_cata"
		elif building.key=="siege_workshop" and (advancing or route!="raid") and b.units.filter(func(u): return alive(u) and u.faction==0 and u.key=="siege_ram").size()<2: key="siege_ram"
		elif building.key=="hall" and worker_count<10: key="lou_luo"
		if key!="" and b.gold>=int(b._defs[key].cost_gold)+reserve_gold and b.queue_train(building,key,false):
			units_queued+=1
			units_queued_by_key[key]=int(units_queued_by_key.get(key,0))+1
	for hero in b.units:
		if alive(hero) and hero.faction==0 and hero.is_hero:
			for slot in range(4):
				if hero.can_learn(slot): hero.learn(slot)
func _skills_lhm(b,army: Array) -> void:
	for hero in army:
		if not hero.is_hero or hero._cast_t>0: continue
		var foes: Array=b.units.filter(func(u): return alive(u) and u.faction==1 and u.fog_visible and not u.is_building and hero.position.distance_to(u.position)<250)
		if foes.is_empty(): continue
		foes.sort_custom(func(a,z): return hero.position.distance_to(a.position)<hero.position.distance_to(z.position))
		for slot in [1,0,3]:
			if slot>=hero.slot_count() or not hero.slot_ready(slot): continue
			b.select_members([hero],false)
			b._cast_ability_slot(slot)
			if b._ability_armed!="": b._cast_armed_at(b.to_screen(foes[0].position))
			skill_orders+=1
			break
func _play_lhm(b) -> void:
	var l=b.level
	var time := 0.0
	var next_log := 0.0
	var phase := "north"
	var assault_ready := false
	var pull_back := false
	var starting_hall=l.hall
	b.select_members([l.song],false)
	# Right-click moves a hero to the hall. Only the explicit garrison
	# command actually puts him inside.
	b.arm_garrison()
	b._order_garrison_at(b.to_screen(l.hall.position))
	b.cancel_armed()
	orders+=1
	while b.phase==b.Phase.FIGHT and time<900:
		_economy_lhm(b)
		# Keep the fragile required commander at camp; front-line heroes and
		# replaceable troops do the fighting. No health/stat changes in live routes.
		var army: Array=b.units.filter(func(u): return alive(u) and u.faction==0 and u!=l.song and not u.is_worker and not u.is_building and not u.is_noncombat)
		var target_cell: Vector2i=l.LANES[0]
		var target=null
		var attack_move := true
		if route=="raid" and alive(l.posts[0]):
			phase="raid_north"
			target=l.posts[0]
			target_cell=l.NORTH_POST
		elif l.manor_fallen:
			phase="cleanup"
			var seen:Array=l.riders.filter(func(u):return alive(u) and b.is_visible_world(u.position))
			if not seen.is_empty():
				seen.sort_custom(func(u,v):return u.position.distance_squared_to(l.hall.position)<v.position.distance_squared_to(l.hall.position))
				target=seen[0]
				target_cell=b.map.world_to_cell(target.position)
		elif l.lhm_killed>=12 or (route=="raid" and time>=215):
			if route=="raid" and alive(l.posts[1]):
				phase="raid_south"
				target_cell=l.SOUTH_POST
				if b.is_visible_world(l.posts[1].position):target=l.posts[1]
			else:phase="counter"
		elif route=="raid":
			# A second immediate rush leaves the hall exposed to Han Tao.
			# Pull the northern raiders straight back to protect the workers.
			if phase=="raid_north":pull_back=true
			phase="guard_camp"
			target_cell=Vector2i(16,29)
			if pull_back:
				attack_move=false
				if time>74 or army.filter(func(u):return u.position.distance_to(b.map.cell_to_world(target_cell))<190).size()>=6:pull_back=false
			elif not l.riders.any(func(u):return alive(u) and int(u.get_meta("wave_group"))==0):
				# Sweep the southern approach instead of waiting at camp.
				target_cell=l.LANES[1] if time>158 else Vector2i(17,34)
		elif l.riders.any(func(u):return alive(u) and int(u.get_meta("wave_group"))==0):
			phase="north"
		else:
			phase="south"
			target_cell=l.LANES[1]
		if phase=="counter":
			# Assemble outside tower range and advance together. Infantry
			# engage the defenders while siege units target the first tower.
			target_cell=Vector2i(20,31)
			target=null
			attack_move=true
			var group:Array=army.filter(func(u):return u.position.distance_to(b.map.cell_to_world(target_cell))<256)
			if not assault_ready and group.size()>=23 and group.any(func(u):return u.key=="siege_cata"):
				assault_ready=true
				print("[counter] march ",time," allies ",group.size())
			if assault_ready:
				target_cell=l.ENEMY_CAMP
				var engines:Array=army.filter(func(u):return u.key in ["siege_cata","siege_ram"])
				var siege_target=l.enemy_base
				for tower in l.towers:
					if alive(tower) and b.is_visible_world(tower.position):
						siege_target=tower
						break
				if not engines.is_empty() and alive(siege_target) and b.is_visible_world(siege_target.position):
					b.select_members(engines,false)
					b._issue_order(b.to_screen(siege_target.position),false)
					orders+=1
					army=army.filter(func(u):return u not in engines)
		if not army.is_empty() and (army.size()>=8 or time>120 or phase=="counter" or (route=="raid" and phase!="raid_north")):
			if alive(target) and target.visible:
				b.select_members(army,false)
				b._issue_order(b.to_screen(target.position),false)
				orders+=1
			else: _click(b,army,target_cell,attack_move)
		_skills_lhm(b,army)
		if time>=next_log:
			print("[lhm-play] t=",int(time)," phase=",phase," army=",army.size()," riders=",l.lhm_killed," hooks=",l.broken_count," posts=",l.posts.filter(func(u): return alive(u)).size()," g=",b.gold," w=",b.wood," hall=",l.hall.hp," inside=",l.song.garrisoned," enemy=",l.enemy_base.hp if alive(l.enemy_base) else 0," siege=",army.filter(func(u):return u.key=="siege_cata").size())
			next_log+=60
		await _wait(1.25)
		time+=1.25
	check(b.phase==b.Phase.END and b.mission.has_event("lhm_victory"),route+" route wins through real economy and combat")
	check(buildings_started>=2 and units_queued>=8,route+" route uses building and paid recruitment")
	check(l.hall==starting_hall and alive(l.hall),route+" keeps original camp alive across phases")
	check(l.lhm_killed==12 and l.manor_fallen,route+" clears finite riders and enemy headquarters")
	check(l.broken_count>0,route+" army performs actual hook counterplay")
	if route=="raid": check(b.mission.has_event("lhm_supply_0") and b.mission.has_event("lhm_supply_1"),"raiding stops both escort sources")
	play_metrics={"game_seconds":time,"riders_defeated":l.lhm_killed,"hook_broken":l.broken_count,"camp_hp":l.hall.hp,"song_hp":l.song.hp,"buildings_started":buildings_started,"units_queued":units_queued,"units_queued_by_key":units_queued_by_key,"ai_trained":l.ai_trained,"orders":orders,"skill_orders":skill_orders,"result":b.mission.result_snapshot(b.mission.has_event("lhm_victory")),"events":b.mission.events.keys()}


func _compare_plans() -> void:
	var camp=root.get_node("Campaign")
	var catalog=load("res://scripts/campaign_support.gd")
	var tactics=load("res://scripts/campaign_tactics.gd")
	check(catalog.available("level4")==["hook_line"],"fresh start only has base deployment")
	for id in tactics.CONTRACTS:
		var rule:Dictionary=tactics.CONTRACTS[id]
		camp.records[id]={"cleared":true,"contract_version":rule.version,"best_goal_ids":rule.ids.duplicate(),"story_complete":true,"story_total":rule.ids.size(),"best_done":rule.ids.size(),"earned_tactic":tactics.REWARDS[id].special}
	var options:Array=catalog.available("level4")
	check(options.size()==4,"all plans available")
	# Each completed battle reloads the actual private profile. Restore the
	# same unlocked setup before each separate placement experiment.
	var unlocked:Dictionary=camp.records.duplicate(true)
	for plan in options:
		camp.records=unlocked.duplicate(true)
		camp.support_preferences[camp.cloud_owner+"/level4"]=plan
		var b=await _start("",3,5088120)
		if b==null: return
		var m=b.mission
		check(catalog.selected(m)==plan and tactics.valid_sortie("level4",m.events.keys(),100000),"one valid plan "+plan)
		check(not m.has_event(catalog.SPENT),"no opening trigger "+plan)
		await _probe_plan(b,plan)
		check(tactics.valid_sortie("level4",m.events.keys(),100000),"valid deployed events "+plan)
		await _dispose(b)
	if play_metrics.size()==4:
		check(play_metrics.reserve_hooks.transfer_ticks<play_metrics.hook_line.transfer_ticks,"reserve completes the south switch sooner than the north pair")
		check(play_metrics.hook_line.distance.max()<play_metrics.reserve_hooks.distance.min(),"base holds the northern line sooner")


func _probe_plan(b,plan:String) -> void:
	var l=b.level
	var hooks:Array=b.units.filter(func(u):return alive(u) and u.key=="gou_lian" and u.faction==0)
	var m=b.mission
	var due:float=l.waves[1].time
	l.waves[1].time=l.elapsed+12.0
	check(l._arrival_warning(1).contains("12") and not l._arrival_warning(1).contains("18"),"early advance uses the actual remaining time")
	l.waves[1].time=due
	var sample:={"hooks":hooks.map(func(u):return str(b.map.world_to_cell(u.position))),"distance":hooks.map(func(u):return roundi(u.position.distance_to(b.map.cell_to_world(l.LANES[0]))))}
	check(hooks.size()==2 and not l.drill_complete and l.broken_count==0,"two original soldiers, optional drill "+plan)
	if plan=="hook_line": check(sample.distance.max()<181 and hooks.all(func(u):return u._hold_order_active),"north ambush ready")
	if plan=="pincer": check(b.map.world_to_cell(hooks[1].position).y>35,"split across routes")
	# One genuine opening order for all four deployments. Sample the
	# first arrival and both soldiers ready before any forced damage.
	var tick:int=b._run_clock._next_tick
	_click(b,hooks,l.LANES[1])
	await _wait(0.55)
	check(hooks.all(func(u): return (u._temp_move_boost_t>0.0)==(plan=="reserve_hooks")),"transfer speed only on reserve "+plan)
	var left:float=hooks[0]._temp_move_boost_t
	l._reserve_transfer(b)
	check(hooks[0]._temp_move_boost_t==left,"reserve ability cannot refresh")
	var destination:Vector2=b.map.cell_to_world(l.LANES[1])
	sample["first_ticks"]=-1
	sample["transfer_ticks"]=-1
	for i in 90:
		if sample.first_ticks<0 and hooks.any(func(u):return u.position.distance_to(destination)<112):sample.first_ticks=b._run_clock._next_tick-tick
		if hooks.all(func(u):return u.position.distance_to(destination)<112):
			sample.transfer_ticks=b._run_clock._next_tick-tick
			break
		await _wait(0.2)
	check(sample.transfer_ticks>0,"reach southern line "+plan)
	sample["hp_before_fixture"]=hooks.map(func(u):return u.hp)
	for u in hooks: u.order_stop()
	var gold:int=b.gold
	var wood:int=b.wood
	l.posts[0].take_damage(100000.0,l.xu,false,true)
	sample["first_loot"]=[b.gold-gold,b.wood-wood]
	check(sample.first_loot==([175,100] if plan=="flank_supply" else [140,80]),"first camp loot "+plan)
	gold=b.gold
	wood=b.wood
	l.posts[1].take_damage(100000.0,l.xu,false,true)
	check(b.gold-gold==140 and b.wood-wood==80,"second camp normal loot")
	var lead=l.riders[0]
	lead.position=b.map.cell_to_world(Vector2i(39,20))
	hooks[0].position=lead.position+Vector2(-25,0)
	hooks[0].order_attack(lead)
	check(not l.hook_conditions(b,lead).ready,"one hook on open ground before training")
	hooks[1].position=lead.position+Vector2(25,0)
	check(l.hook_conditions(b,lead).ready,"a pair can break on open ground")
	lead.position=b.map.cell_to_world(l.LANES[0])
	hooks[0].position=lead.position+Vector2(-25,0)
	hooks[1].position=lead.position+Vector2(250,0)
	check(l.hook_conditions(b,lead).ready,"one hook in the reeds")
	for i in [1,2,3]:l.riders[i].position=lead.position+Vector2(i*35,0)
	l._rider_tick(b)
	check(l.broken_count==3,"one primary and exactly two neighbors")
	sample["stuns"]=[lead._stun_t,l.riders[1]._stun_t,l.riders[2]._stun_t]
	check(is_equal_approx(l.riders[1]._stun_t,3.0 if plan=="pincer" else 2.0),"first chain neighbor duration "+plan)
	l._break_rider_link(b,lead,hooks[0])
	check(l.broken_count==3,"the same rider cannot break twice")
	if plan=="pincer":
		l._break_rider_link(b,l.riders[6],hooks[0])
		check(is_equal_approx(l.riders[7]._stun_t,2.0),"second chain boost unavailable")
	if plan=="reserve_hooks" or plan=="flank_supply":
		l.on_mission_action(b,"lhm_drill_reset",l.xu)
		check(alive(l.dummy) and not l.drill_complete,"activate optional drill at the training ground")
		if not alive(l.dummy):return
		l.xu.position=l.dummy.position+Vector2(-32,0)
		hooks[0].position=l.dummy.position+Vector2(32,0)
		l.dummy.take_damage(100000.0,l.xu,false,true)
		check(m.has_event("lhm_drill_complete"),"optional joint drill")
	if plan=="flank_supply":
		l.hall.take_damage(100000.0,null,false,true)
		check(not l.victory and b.phase==b.Phase.END,"training cannot save a fallen camp")
	else:
		if plan=="hook_line":l.enemy_base.take_damage(100000.0,null,false,true)
		for rider in l.riders.duplicate():
			if alive(rider):rider.take_damage(100000.0,null,false,true)
		if plan!="hook_line":l.enemy_base.take_damage(100000.0,null,false,true)
		l.process(b,0.5)
		check(l.victory and m.has_event("lhm_hu_fled") and l.hu.story_outcome=="retreated","both objective orders end with retreat")
		var result:Dictionary=m.result_snapshot(true)
		check(result.done_ids.has("lhm_training")== (plan=="reserve_hooks"),"only trained victory qualifies")
		var journal=load("res://scripts/campaign_chronicle.gd")
		check(not result.done_ids.has("lhm_hooks") and journal.chapter_victory_title("level4",result)=="铁骑溃散 · 官军大营告破！","direct kills never imply a full hook sweep")
	play_metrics[plan]=sample
