extends "res://tools/zhujiazhuang_rts_test.gd"
## GAO_ROUTE=assault|story, GAO_VISUAL=1. Real player commands/costs/combat.
## No injection in either live route. The separate orders cases below use explicit fixtures.
const GAO_BUILD_CELLS := [Vector2i(24,26),Vector2i(26,40),Vector2i(14,42),Vector2i(10,43),Vector2i(21,40),Vector2i(26,23),Vector2i(9,31),Vector2i(15,24)]
var skill_orders := 0
var captured := {}
var story_phase := "lure"
var last_land_order := ""
var recovering := {}
func _run() -> void:
	OS.set_environment("CAMPAIGN_QA","1")
	AudioServer.set_bus_mute(0,true)
	root.get_node("Settings").edge_scroll=false
	root.size=Vector2i(1440,900)
	route=OS.get_environment("GAO_ROUTE")
	if route=="": route="assault"
	var flow=root.get_node("ContinueFlow")
	var timeout:=Time.get_ticks_msec()+120000
	while not flow.can_launch() and Time.get_ticks_msec()<timeout: await process_frame
	if not flow.can_launch():
		quit(2)
		return
	out_dir="res://.godot/gao_rts/"+route
	if not OS.get_environment("RTS_TEST_OUT").is_empty():out_dir=OS.get_environment("RTS_TEST_OUT")
	DirAccess.make_dir_recursive_absolute(out_dir)
	build_cells=GAO_BUILD_CELLS.duplicate()
	if route=="orders":
		await _probe_gao()
		return
	var b=await _start("",4,5088120)
	if b==null:return
	Engine.time_scale=4
	var watch=load("res://tools/campaign_route_measurement.gd").new()
	watch.begin(b)
	await _play_gao(b)
	play_metrics["comparison"]=watch.finish(b)
	play_metrics["seed"]=5088120
	play_metrics["debrief"]=b.level.campaign_debrief(b.mission)
	play_metrics["ending"]=load("res://scripts/campaign_epilogue.gd").route(b.level,play_metrics.result)
	play_metrics["support"]=load("res://scripts/campaign_support.gd").selected(b.mission)
	await _dispose(b)
	var report={"route":route,"checks":checks,"passed":failures.is_empty(),"failures":failures,"metrics":play_metrics,"scope":"actual economy and combat controlled through player commands; automated, not human fun acceptance"}
	FileAccess.open(out_dir+"/report.json",FileAccess.WRITE).store_string(JSON.stringify(report,"\t"))
	print("[gao-play-result] ",JSON.stringify(report))
	quit(0 if failures.is_empty() else 1)
func _economy_gao(b) -> void:
	_mine_idle_workers(b)
	var own: Array=b.units.filter(func(u): return alive(u) and u.faction==0 and u.is_building)
	var yards: Array=own.filter(func(u): return u.key=="shipyard")
	if yards.size()<2 and b.can_afford(100,100):
		var workers: Array=b.units.filter(func(u): return alive(u) and u.faction==0 and u.is_worker and u._state!=6)
		if not workers.is_empty():
			for cell in [Vector2i(25,46),Vector2i(29,46),b.level.YARD_SITE]:
				if not b.building_terrain_valid("shipyard",cell) or b._building_overlap(cell,b.building_footprint_half("shipyard")):continue
				b.select_single(workers[0],false)
				b.arm_build("shipyard")
				var before: int=b.units.size()
				b._try_place_building(b.to_screen(b.map.cell_to_world(cell)))
				if b.units.size()>before:
					buildings_started+=1
					print("[naval] second line capacity ",yards.size()+1," at ",cell)
					break
	elif not own.any(func(u): return u.is_constructing):
		if b.pop_cap-b.used_pop()-b._queued_pop()<6 and b.pop_cap<84: _place(b,"house")
		elif own.filter(func(u): return u.key=="barracks").size()<2: _place(b,"barracks")
	if route=="assault" and b.level.elapsed>=118.0 and b.can_afford(65,30) and own.filter(func(u):return u.key=="arrow_tower").size()<2:
		# Put lumber workers in charge of the defenses so they don't
		# interrupt the three independent gold deposits during the rush.
		var builders:Array=b.units.filter(func(u):return alive(u) and u.is_worker and u.faction==0 and u._state!=6 and is_instance_valid(u._gather_node) and u._gather_node.res_kind=="wood")
		if not builders.is_empty():
			for cell in [Vector2i(24,30),Vector2i(24,34),Vector2i(20,26),Vector2i(20,35)]:
				if not b.building_terrain_valid("arrow_tower",cell) or b._building_overlap(cell,b.building_footprint_half("arrow_tower")):continue
				b.select_single(builders[-1],false)
				b.arm_build("arrow_tower")
				var before:int=b.units.size()
				b._try_place_building(b.to_screen(b.map.cell_to_world(cell)))
				if b.units.size()>before:
					buildings_started+=1
					print("[cover] Tower under construction ",cell,b.level.elapsed)
					break
	var ship_count: int=b.units.filter(func(u): return alive(u) and u.faction==0 and u.key in b.level.SHIP_KEYS and u.key!="zhang_shun_boat").size()
	var troop_count: int=b.units.filter(func(u): return alive(u) and u.faction==0 and u.key in ["liang_gong","liang_qiang","liang_dao"]).size()
	var worker_count: int=b.units.filter(func(u): return alive(u) and u.faction==0 and u.is_worker).size()
	for building in own:
		if building.is_constructing or not building._train_queue.is_empty(): continue
		var key := ""
		if building.key=="shipyard" and ship_count<12:
			key="liangshan_warship"
			_click(b,[building],Vector2i(29,53) if route=="assault" and b.level.elapsed>120 else Vector2i(31,52))
		elif building.key=="hall" and worker_count<11: key="lou_luo"
		elif building.key=="barracks" and troop_count<16 and (ship_count>=6 or troop_count<8 or b.gold>=190) and (route=="story" or b.level.elapsed<115 or troop_count<6 or b.gold>=175): key=["liang_qiang","liang_gong","liang_dao","liang_gong"][units_queued%4]
		if key!="" and b.queue_train(building,key,false):
			units_queued+=1
			units_queued_by_key[key]=int(units_queued_by_key.get(key,0))+1
	for u in b.units:
		if alive(u) and u.faction==0 and u.is_hero:
			for slot in range(4):
				if u.can_learn(slot): u.learn(slot)
func _skills(b,army: Array) -> void:
	for hero in army:
		if not hero.is_hero or hero._cast_t>0: continue
		var foes: Array=b.units.filter(func(u): return alive(u) and u.faction==1 and not u.is_building and b.is_visible_world(u.position) and u.position.distance_to(hero.position)<240)
		if foes.is_empty(): continue
		for slot in [1,0,3]:
			if slot>=hero.slot_count() or not hero.slot_ready(slot): continue
			b.select_members([hero],false); b._cast_ability_slot(slot)
			if b._ability_armed!="": b._cast_armed_at(b.to_screen(foes[0].position))
			skill_orders+=1; break
func _attack(b,army: Array,target,cell: Vector2i) -> void:
	if army.is_empty(): return
	if alive(target) and b.is_visible_world(target.position):
		b.select_members(army,false)
		b._issue_order(b.to_screen(target.position),false)
		orders+=1
	else: _click(b,army,cell,true)
func _shot(b,label: String,cell: Vector2i) -> void:
	if OS.get_environment("GAO_VISUAL")!="1" or DisplayServer.get_name()=="headless" or captured.has(label): return
	captured[label]=true
	b.camera.zoom=Vector2.ONE
	b.center_camera_cell(cell)
	await _wait(0.6)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out_dir+"/"+label+".png")
func _story(b,time: float) -> void:
	var l=b.level
	match story_phase:
		"lure":
			# Lure close to first departure. Waiting for two completed
			# warships lets the imperial fleet blockade the dock exit.
			if time>=46.0:
				_action(b,b.find_unit("ruan_xiaoqi_boat"),"gao_lure_side")
			if l.lure_started:
				var lead=b.find_unit("ruan_xiaoqi_boat")
				if alive(lead):_click(b,[lead],Vector2i(29,52))
				story_phase="wind"
		"wind":
			_action(b,b.find_unit("gongsun_sheng"),"gao_wind")
			if b.mission.has_event("gongsun_wind"): story_phase="prepare"
		"prepare":
			_action(b,b.find_unit("liu_tang"),"gao_prepare")
			if l.fire_prepared: story_phase="fire"
		"fire":
			var escorts:Array=[b.find_unit("ruan_xiaoer_boat"),b.find_unit("ruan_xiaowu_boat")].filter(func(u):return alive(u))
			if escorts.size()==2 and alive(l.fireboat):
				if l._visible_fire_target_count(b)>0 and l._fire_escorts(b,l.fireboat).size()==2:
					l.activate_mission_button(b,l.IGNITE_BUTTON)
					orders+=1
				else:
					_click(b,escorts+ [l.fireboat],Vector2i(39,44))
			if l.fire_lit: story_phase="withdraw"
		"withdraw":
			var five=b.find_unit("ruan_xiaowu_boat")
			if alive(five): _click(b,[five],l.FIRE_SAFE)
			_action(b,b.find_unit("ruan_xiaoer_boat"),"gao_fire_withdraw")
			if b.mission.has_event("fire_escort_safe"): story_phase="return"
		"return":
			_action(b,l.liu_carrier,"gao_liu_return")
			if b.mission.has_event("gao_liu_returned"): story_phase="battle"
		"battle":
			if l.flagship_disabled and not alive(l.posts[0]): story_phase="seal"
		"seal":
			var two=b.find_unit("ruan_xiaoer_boat")
			_action(b,two if alive(two) else b.find_unit("ruan_xiaowu_boat"),"gao_seal")
			if l.port_sealed: story_phase="recover"
		"recover":
			_action(b,b.find_unit("zhang_shun_boat"),"gao_scuttle")
			if l.recovered: story_phase="land"
		"land":
			_action(b,l.carrier,"gao_land")
			if l.landed: story_phase="escort"
func _play_gao(b, stop_at := Callable(), resume := false) -> void:
	var l=b.level
	var time: float = l.elapsed if resume else 0.0
	var next_log := time
	var start_hall=l.hall
	if not resume:
		b.select_members([l.song],false)
		b.arm_garrison()
		b._order_garrison_at(b.to_screen(l.hall.position))
		b.cancel_armed()
		orders+=1
		await _shot(b,"camp",Vector2i(23,38))
	while b.phase==b.Phase.FIGHT and time<1100:
		if stop_at.is_valid() and stop_at.call():
			return
		_economy_gao(b)
		# An early interception uses the fire crew but never sends Ruan
		# Xiaoqi to the decoy marker or Zhang Shun to the flagship.
		if route=="assault" and story_phase=="lure" and time>=46:story_phase="wind"
		if route=="story" or story_phase not in ["lure","battle"]:_story(b,time)
		if route=="assault" and l.fire_abandoned:story_phase="battle"
		var army: Array=b.units.filter(func(u): return alive(u) and u.faction==0 and u!=l.song and not u.is_worker and not u.is_building and not u.is_noncombat and u.movement_profile=="land" and b.mission._actor!=u)
		if story_phase in ["lure","wind","prepare"]:
			army=army.filter(func(u): return not (u.key=="gongsun_sheng" and story_phase in ["lure","wind"]) and not (u.key=="liu_tang" and story_phase in ["lure","wind","prepare"]))
		var land_target=null
		var land_cell := Vector2i(26,31)
		if route=="story" and story_phase in ["land","escort"] and not b.mission.has_event("gao_captured"):
			if l.landed and alive(l.prisoner):
				if l.prisoner._state!=l.prisoner.ST_MOVE:
					l.activate_mission_button(b,"gao_escort")
					orders+=1
			else: _click(b,army,l.LANDING+Vector2i(0,-2))
		else:
			var land_foes: Array=b.units.filter(func(u): return alive(u) and u.faction==1 and not u.is_building and u.movement_profile=="land")
			land_foes.sort_custom(func(a,z): return a.position.distance_to(l.hall.position)<z.position.distance_to(l.hall.position))
			if route=="assault" and time>106:
				# Cover the approaches until the final expedition has spent
				# its advance. The first two waves cannot bait us north.
				land_cell=Vector2i(24,31)
				if not land_foes.is_empty() and (land_foes[0].position.distance_to(l.hall.position)<360 or (time>315 and army.size()>=8)):
					land_target=land_foes[0]
					land_cell=b.map.world_to_cell(land_target.position)
			elif not land_foes.is_empty() and (army.size()>=14 or land_foes[0].position.distance_to(l.hall.position)<485):
				land_target=land_foes[0]; land_cell=b.map.world_to_cell(land_target.position)
			elif army.size()>=13 and alive(l.posts[0]): land_target=l.posts[0]; land_cell=l.LAND_POST
			_attack(b,army,land_target,land_cell)
			_skills(b,army)
		var fleet: Array=b.units.filter(func(u): return alive(u) and u.faction==0 and u.key in l.SHIP_KEYS and u.key!="zhang_shun_boat" and b.mission._actor!=u)
		if route=="story" or story_phase!="battle":
			if route=="story" and story_phase in ["lure","wind"]: fleet=fleet.filter(func(u): return u.key!="ruan_xiaoqi_boat")
			# Preserve the two rescue ships for their explicit task, with ordinary
			# paid ships screening them. Moving to the fire point starts before
			# the second wave, so task actors do not cross an engaged front late.
			if story_phase in ["lure","wind","prepare","fire","withdraw","return"]:
				fleet=fleet.filter(func(u): return u.key not in ["ruan_xiaoer_boat","ruan_xiaowu_boat"])
				if story_phase in ["lure","wind","prepare"]:
					for key in ["ruan_xiaoer_boat","ruan_xiaowu_boat"]:
						var rescue=b.find_unit(key)
						if alive(rescue): _click(b,[rescue],Vector2i(29,52))
			if story_phase=="seal":
				var seal_key: String="ruan_xiaoer_boat" if alive(b.find_unit("ruan_xiaoer_boat")) else "ruan_xiaowu_boat"
				fleet=fleet.filter(func(u): return u.key!=seal_key)
			for u in fleet.duplicate():
				if u.key in ["ruan_xiaoer_boat","ruan_xiaowu_boat"]:
					if u.hp<u.max_hp*0.7: recovering[u.key]=true
					if u.hp>=u.max_hp*0.95: recovering.erase(u.key)
					if recovering.has(u.key):
						_click(b,[u],Vector2i(29,53))
						fleet.erase(u)
		var sea_target=null
		var sea_cell := Vector2i(39,45)
		var naval_foes: Array=b.units.filter(func(u): return alive(u) and u.faction==1 and u.movement_profile=="water")
		naval_foes.sort_custom(func(a,z): return a.position.distance_to(b.map.cell_to_world(l.SEA_FRONT))<z.position.distance_to(b.map.cell_to_world(l.SEA_FRONT)))
		if not naval_foes.is_empty() and (fleet.size()>=6 or naval_foes[0].position.distance_to(b.map.cell_to_world(l.SEA_FRONT))<360):
			sea_target=naval_foes[0]; sea_cell=b.map.world_to_cell(sea_target.position)
		if not l.waves[2].sent or (fleet.size()<6 and not l.flagship_disabled):
			sea_target=null
			sea_cell=Vector2i(34,49)
			if not naval_foes.is_empty() and naval_foes[0].position.distance_to(b.map.cell_to_world(sea_cell))<370:
				sea_target=naval_foes[0]
		if story_phase in ["fire","withdraw"]:
			sea_target=null; sea_cell=Vector2i(38,46)
		elif fleet.size()>=6 and alive(l.posts[1]) and time>260 and (naval_foes.is_empty() or naval_foes[0].position.distance_to(b.map.cell_to_world(l.SEA_FRONT))>440):
			sea_target=l.posts[1]; sea_cell=l.SEA_POST
		if route=="story" and not b.mission.has_event("fleet_in_ambush") and l._count(l.water_groups[0])>0:
			# Let an actual enemy enter the trap instead of intercepting it at sea.
			sea_target=null; sea_cell=Vector2i(30,52)
		if route=="assault" and time>140 and not naval_foes.is_empty() and not fleet.is_empty():
			var center:Vector2=Vector2.ZERO
			for boat in fleet:center+=boat.position
			center/=fleet.size()
			naval_foes.sort_custom(func(a,z):return a.position.distance_squared_to(center)<z.position.distance_squared_to(center))
			sea_target=naval_foes.front()
			if fleet.size()>=6 or center.distance_to(sea_target.position)<300:
				sea_cell=b.map.world_to_cell(sea_target.position)
			else:
				sea_target=null
				sea_cell=Vector2i(34,49)
		_attack(b,fleet,sea_target,sea_cell)
		if route=="assault" and l.core_ready:
			b.mission._toggle.button_pressed=true
			if l.end_button.is_visible_in_tree() and not l.end_button.disabled:l.end_button.pressed.emit()
		if l.fire_lit: await _shot(b,"fire",l.FIRE_POINTS[1])
		if l.recovered: await _shot(b,"prisoner_aboard",b.map.world_to_cell(l.carrier.position))
		if l.landed: await _shot(b,"landed",l.LANDING)
		if time>=next_log:
			print("[gao-play] t=",int(time)," story=",story_phase," army=",army.size()," fleet=",fleet.size()," land=",l.land_groups.map(func(g): return l._count(g))," sea=",l.water_groups.map(func(g): return l._count(g))," flagship=",l.flagship.hp," g=",b.gold," w=",b.wood," pop=",b.used_pop(),"/",b.pop_cap," hall=",l.hall.hp)
			next_log+=60
			if route=="story":
				print("[gao-story] active=",b.mission.active_action_id," fire=",l.fire_lit," smallboat=",[l.fireboat.hp,b.map.world_to_cell(l.fireboat.position)] if alive(l.fireboat) else []," escorts=",["ruan_xiaoer_boat","ruan_xiaowu_boat"].map(func(key):
					var u=b.find_unit(key)
					return [key,u.hp,b.map.world_to_cell(u.position)] if alive(u) else [key,"lost"]))
		if route=="story" and (l.fire_abandoned or l.capture_lost or (l._count(l.water_groups[0])==0 and not b.mission.has_event("fleet_in_ambush"))):
			check(false,"one full-story prerequisite lost")
			break
		if route=="story" and story_phase=="fire" and l._count(l.water_groups[1])==0 and not l.fire_lit:
			check(false,"fire opportunity lost during actual battle; abort failed story route")
			break
		await _wait(2)
		time+=2
	var won: bool=b.mission.has_event("gao_basic_victory") or b.mission.has_event("gao_captured")
	check(b.phase==b.Phase.END and won,route+" wins through actual construction, production and combat")
	check(buildings_started>=2 and units_queued_by_key.get("liangshan_warship",0)>=3,route+" builds economy and pays for at least three replacement warships")
	check(l.hall==start_hall and alive(l.hall),route+" preserves original camp across three expeditions")
	check(l._core_threats_clear(),route+" defeats all core land/water forces and disables flagship")
	if route=="assault":
		check(not l.lure_started and not b.mission.has_event("fleet_in_ambush") and b.mission.has_event("gao_basic_victory") and not b.mission.has_event("gao_captured"),"direct withdrawal without a lure or personal escort")
	if route=="story":
		check(b.mission.has_event("fire_escort_safe"),"live story route performs fire attack and extracts both escort ships")
		check(l.landed and b.mission.has_event("gao_captured"),"live story route carries prisoner by water then escorts him to hall")
		check(b.mission.result_snapshot(won).story_complete,"live story route completes all four story goals")
	play_metrics={"game_seconds":time,"buildings_started":buildings_started,"units_queued":units_queued,"units_queued_by_key":units_queued_by_key,"orders":orders,"skill_orders":skill_orders,"enemy_paid_produced":l.produced,"enemy_spent_gold":l.ai_spent_gold,"enemy_spent_wood":l.ai_spent_wood,"camp_hp":l.hall.hp if alive(l.hall) else 0,"story_phase":story_phase,"events":b.mission.events.keys(),"result":b.mission.result_snapshot(won)}
	await _shot(b,"result",l.HALL+Vector2i(0,4))



func _probe_gao() -> void:
	var path:=OS.get_environment("LSH_CONTINUE_FLOW_PROFILE").replace("\\","/").simplify_path()
	if not path.begins_with("D:/CodexTemp/") or OS.get_environment("STEAM_DISABLED")!="1" or not OS.get_user_data_dir().replace("\\","/").begins_with(path+"/appdata/"):
		quit(2)
		return
	var camp=root.get_node("Campaign")
	var cat=load("res://scripts/campaign_support.gd")
	var rules=load("res://scripts/campaign_tactics.gd")
	var script=load("res://scripts/campaign_epilogue.gd")
	check(cat.available("level5")==["outer_harbor"],"fresh profile can enter final battle")
	var keys:={}
	for lid in rules.BASE:keys[rules.BASE[lid]]=true
	for id in rules.CONTRACTS:
		var c:Dictionary=rules.CONTRACTS[id]
		camp.records[id]={"cleared":true,"story_complete":true,"contract_version":c.version,"story_total":c.ids.size(),"best_done":c.ids.size(),"best_goal_ids":c.ids.duplicate(),"earned_tactic":rules.REWARDS[id].special}
		keys[rules.REWARDS[id].clear]=true
		keys[rules.REWARDS[id].special]=true
	check(keys.size()==21 and cat.LABELS.size()==21 and keys.keys().all(func(k):return cat.LABELS.has(k)),"21 distinct deployments with matching catalog")
	var plans:Array=cat.available("level5")
	check(plans.size()==5,"five final choices")
	var expected:={"outer_harbor":"personal","fire_wind":"shore","shore_guard":"boat","split_shores":"interrupted","naval_ambush":"regular","failed":"loss"}
	plans.append("failed")
	var unlocked:Dictionary=camp.records.duplicate(true)
	for key in plans:
		camp.records=unlocked.duplicate(true)
		var plan:String=key if key!="failed" else "outer_harbor"
		camp.support_preferences[camp.cloud_owner+"/level5"]=plan
		var b=await _start("",4,5088120)
		if b==null:return
		var l=b.level
		var m=b.mission
		var two=b.find_unit("ruan_xiaoer_boat")
		var five=b.find_unit("ruan_xiaowu_boat")
		var pilot=b.find_unit("zhang_shun_boat")
		var cover: Array=b.units.filter(func(u):return m.has_event("gao_line_%d" % u.entity_id))
		var data:={"ships":[str(b.map.world_to_cell(two.position)),str(b.map.world_to_cell(five.position))],"shore":cover.map(func(u):return str(b.map.world_to_cell(u.position)))}
		check(cat.selected(m)==plan and rules.valid_sortie("level5",m.events.keys(),100000),"one plan "+plan)
		check([two,five].all(func(u):return u._hold_order_active and u._hold_prev_stance==u.STANCE_DEFEND),"reserve boats restore defense on command")
		check(not m.has_event("fleet_in_ambush") and not m.has_event(cat.SPENT) and l._count(l.water_groups[0])>0,"no premature lure or boost")
		l._finish(b)
		check(not l.victory and b.phase==b.Phase.FIGHT,"cannot withdraw before victory")
		if plan=="split_shores":
			check(cover.size()==6,"six initial guards split")
			_click(b,[cover[0]],Vector2i(25,42))
			await _wait(0.55)
			check(cover[0]._temp_move_boost_t>0 and cover[1]._temp_move_boost_t<=0,"first crossing accelerates only moving soldier")
		if plan=="shore_guard":
			check(cover.size()==4,"four guards forward")
			cover[0].take_damage(9.0,null,false,true)
			l._shore_relief(b)
			check(cover.all(func(u):return u._damage_reduction_t>0.0),"front-line contact cover")
		if plan=="fire_wind":
			l.on_mission_action(b,"gao_wind",b.find_unit("gongsun_sheng"))
			l.on_mission_action(b,"gao_prepare",b.find_unit("liu_tang"))
			var fire:Vector2=b.map.cell_to_world(l.FIRE_POINTS[1])
			l.fireboat.position=fire
			two.position=fire+Vector2(32,0)
			five.position=fire-Vector2(32,0)
			l.water_groups[1][0].position=fire+Vector2(64,0)
			b.lit_cells[l.FIRE_POINTS[1]]=10.0
			await _wait(0.55)
			l._execute_fire_ignite(b,l.fireboat)
			check(l.fire_lit and two._temp_move_boost_t>0.0 and five._temp_move_boost_t>0.0,"both escorts move faster after ignition")
		if key in ["naval_ambush","failed"]:
			l.on_mission_action(b,"gao_lure_side",b.find_unit("ruan_xiaoqi_boat"))
			l.water_groups[0][0].position=b.map.cell_to_world(l.lure_cell)
			l.process(b,0.4)
			check(m.has_event("fleet_in_ambush"),"live first ship crosses lure zone")
			if key=="naval_ambush":check(two._temp_move_boost_t>0.0 and five._temp_move_boost_t>0.0,"lure accelerates flanks")
		if key=="failed":
			l.hall.take_damage(1000000,null,false,true)
			var rejected:={}
			rules.credit_victory("level5",rejected,m.result_snapshot(false))
			check(rejected.is_empty() and not l.victory and b.phase==b.Phase.END,"lure plus loss awards nothing")
			await _dispose(b)
			continue
		check(m.has_event(cat.SPENT)==(plan!="outer_harbor") and rules.valid_sortie("level5",m.events.keys(),100000),"effect does not stack")
		if plan in ["shore_guard","split_shores"]:
			var early:bool=plan=="shore_guard"
			if not early:l._send_wave(b,2)
			l.posts[1].take_damage(100000.0,null,false,true)
			if early:l._send_wave(b,2)
			var row:Dictionary=l.campaign_debrief(m).filter(func(item):return item.source=="东岸船坞 · %s").front()
			check(l.east_yard_halved==early and l._count(l.water_groups[2])==(3 if early else 6),"only an early yard loss halves the third wave")
			check(row.args==(["已毁（三批护舰折半）"] if early else ["船坞被毁"]),"report describes the actual reduction")
		for group in l.land_groups+l.water_groups:
			for enemy in group.duplicate():
				if alive(enemy):enemy.take_damage(100000.0,null,false,true)
		for i in range(1,l.generals.size()):
			if alive(l.generals[i]):l.generals[i].take_damage(100000.0,null,false,true)
		l.flagship.resolve_story("subdued")
		l.process(b,0.5)
		check(not l._core_threats_clear() and not l.core_ready,"last general still matters")
		if plan!="naval_ambush":
			two.position=l.flagship.position+Vector2(0,56)
			pilot.position=l.flagship.position+Vector2(-48,0)
			l._tick_auto_capture(b,3.6)
			check(l.port_sealed and l.recovered and not l.landed,"seal and recover without premature landing")
			if plan=="split_shores": pilot.take_damage(100000.0,null,false,true)
			elif plan!="shore_guard":
				pilot.position=b.map.cell_to_world(l.LANDING_WATER)
				l._tick_auto_capture(b,0.25)
				check(l.landed,"automatic handover at dock")
				if plan=="outer_harbor" and alive(l.prisoner):
					var guard=b.find_unit("liu_tang")
					l.prisoner.position=b.map.cell_to_world(l.PRISONER_HANDOVER)
					guard.position=l.prisoner.position+Vector2(28,0)
					l.process(b,0.4)
					check(l._capture_completed(b) and not l.victory,"early handover is safe without premature victory")
		l.generals[0].take_damage(100000.0,null,false,true)
		l.process(b,0.5)
		if not l.victory:
			check(l.core_ready and is_instance_valid(l.end_button),"optional withdrawal offered")
			l.activate_mission_button(b,"gao_end")
		l.activate_mission_button(b,"gao_end")
		var res:Dictionary=m.result_snapshot(l.victory)
		var outcome:String=script.route(l,res)
		var record:={}
		rules.credit_victory("level5",record,res)
		check(l.victory and outcome==expected[plan], "exit stage "+plan+" received "+outcome)
		check(record.get("gao_escort_memory",false)==(plan=="outer_harbor") and (record.get("earned_tactic","")=="naval_ambush")== (plan=="naval_ambush"),"escort and lure independent")
		check(res==m.result_snapshot(true) and not script.sequence(outcome).is_empty(),"repeat yields same report")
		data["ending"]=outcome
		data["result"]=res
		data["debrief"]=l.campaign_debrief(m)
		data["flags"]=record
		play_metrics[plan]=data
		await _dispose(b)
	var passed:=failures.is_empty() and play_metrics.size()==5
	FileAccess.open(out_dir+"/report.json",FileAccess.WRITE).store_string(JSON.stringify({"passed":passed,"metrics":play_metrics,"failures":failures,"checks":checks,"scope":"Injected action, position and combat boundaries only"},"\t"))
	quit(0 if passed else 1)
