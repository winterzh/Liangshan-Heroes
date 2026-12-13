extends "res://tools/zhujiazhuang_rts_test.gd"
## Same-seed opening comparison. The live order sample ends before any
## boundary fixture. Keep all fixture events out of the live metrics.
const SEED := 5088120
var sample := {}
var rows := {}
var maneuver := ""
var gate_times := {}
var first_order := -1.0
var first_gold := -1.0
var last_gold := 0


func _run() -> void:
	var profile := OS.get_environment("LSH_CONTINUE_FLOW_PROFILE").replace("\\", "/").simplify_path()
	if not profile.begins_with("D:/CodexTemp/") or OS.get_environment("STEAM_DISABLED") != "1" \
			or not OS.get_user_data_dir().replace("\\", "/").begins_with(profile + "/appdata/"):
		quit(2)
		return
	# The normal progress transaction deliberately refuses the dry-run flag.
	# Only the verified private offline profile above can receive a result.
	OS.unset_environment("CAMPAIGN_QA")
	AudioServer.set_bus_mute(0, true)
	root.get_node("Settings").edge_scroll = false
	var flow = root.get_node("ContinueFlow")
	var deadline := Time.get_ticks_msec() + 120000
	while not flow.can_launch() and Time.get_ticks_msec() < deadline: await process_frame
	if not flow.can_launch():
		quit(1)
		return
	out_dir = OS.get_environment("RTS_TEST_OUT")
	route = OS.get_environment("RTS_TEST_ROUTE")
	var camp = root.get_node("Campaign")
	var prior: Dictionary = camp.records.duplicate(true)
	var cfg := ConfigFile.new()
	cfg.set_value("progress","schema",2)
	cfg.set_value("progress","owner",camp.cloud_owner)
	cfg.set_value("progress","records",{"level2":{"cleared":true,"story_complete":false, "contract_version":2,
		"story_total":4,"best_done":2,"best_goal_ids":["free_both","bailong_meeting"]}})
	if FileAccess.file_exists(camp.SAVE_PATH) or cfg.save(camp.SAVE_PATH)!=OK:
		quit(2)
		return
	camp._load()
	check(camp.level_record("level2").get("earned_tactic")=="old_friends","isolated prerequisite victory")
	if route in ["north", "south", "idle"]:
		for tactic in ["north_mine", "old_friends", "south_camp"]:
			camp.support_preferences[camp.cloud_owner+"/level3"] = tactic
			var b = await _start("", 2, SEED)
			if b == null: break
			Engine.time_scale = 4.0
			if route == "idle":
				await _idle_opening(b, tactic)
			else:
				await _opening(b, tactic)
				await _boundaries(b, tactic)
				await _wait_for_result(b)
			Engine.time_scale = 1.0
			await _dispose(b)
			_write_report()
		if rows.size() == 3 and route != "idle":
			var best := "north_mine" if route == "north" else "south_camp"
			for item in rows:
				if item != best:
					check(rows[best].arrival < rows[item].arrival, best + " reaches its position before " + item)
			if route == "north":
				check(rows.north_mine.secured > 0 and (rows.old_friends.secured < 0 or rows.north_mine.secured < rows.old_friends.secured), "north controls mine earlier than scouts")
	else:
		maneuver = route
		if route == "quiet": route = "inside"
		if route == "camp": route = "direct"
		var tactic := "south_camp" if maneuver == "camp" else ("old_friends" if route == "inside" else "north_mine")
		camp.support_preferences[camp.cloud_owner+"/level3"] = tactic
		var battle = await _start("", 2, SEED)
		if battle != null:
			Engine.time_scale = 4.0
			last_gold = battle.gold
			await _play(battle)
			play_metrics["first_order"] = first_order
			play_metrics["first_gold"] = first_gold
			play_metrics["gate_times"] = gate_times.duplicate()
			play_metrics["debrief"] = battle.level.campaign_debrief(battle.mission)
			play_metrics["tactic"] = tactic
			if maneuver in ["inside","quiet"]:
				check(battle.mission.has_event("zhu_feint_at_side") == (maneuver=="inside"), "credit a feint only when active on opening")
				check(battle.mission.has_event("zhu_gate_opened") and not battle.mission.has_event("zhu_side_breached"),"an actual inside opening")
			if maneuver == "camp":
				check(gate_times.get("supply_cut",9999) < gate_times.get("expansion",9999),"south relieved before taking mine")
			rows[maneuver] = play_metrics
			await _dispose(battle)
			Engine.time_scale = 1.0
	camp.records = prior
	if route in ["north", "south"]:
		await _meeting_outcome(route == "north")
	_write_report()
	quit(0 if failures.is_empty() else 1)


# Independent action and damage fixtures. Never counted as a live route.
func _meeting_outcome(leave_early: bool) -> void:
	var b = await _start("", 1, SEED)
	if b == null: return
	var l = b.level
	var leader = l._named_hero("chao_gai")
	l._uprising(b,leader)
	for u in l.executioners:
		if l.active(u): u.take_damage(100000.0,leader,false,true)
	for i in 90:
		await process_frame
		if l.execution_halted: break
	check(l.execution_halted,"stop execution before meeting fixture")
	l._free(b,true)
	l._free(b,false)
	await process_frame
	await process_frame
	for u in l._bailong_party(): u.position = b.map.cell_to_world(l.BAILONG)
	l.recheck_mission_state(b)
	check(l.meeting and b.mission.has_event("bailong"), "meet before a possible loss")
	if leave_early:
		l._named_hero("zhang_heng").take_damage(100000.0,null,false,true)
		for u in [l.song_freed,l.dai_freed]: u.position = b.map.cell_to_world(l.DOCK)
		l.recheck_mission_state(b)
		l._finish(b)
	else:
		l.song_freed.take_damage(100000.0,null,false,true)
	check(b.phase == b.Phase.END and l.victory == leave_early, "meeting cannot substitute for getting both aboard")
	var result: Dictionary = b.mission.result_snapshot(l.victory)
	var record := {}
	var rules = load("res://scripts/campaign_tactics.gd")
	rules.credit_victory("level2",record,result)
	check((record.get("earned_tactic","") == "old_friends") == leave_early, "win with the boatmen required for scouts")
	check(not root.get_node("Campaign").is_jiangzhou_rescue(result.done_ids), "no all-six memory from a partial evacuation")
	await _wait_for_result(b)
	await _dispose(b)


# Campaign completion commits on the next non-physics frame. Queueing
# the current scene for deletion earlier invalidates the in-flight result.
func _wait_for_result(b) -> void:
	var flow = root.get_node("ContinueFlow")
	if b.phase!=b.Phase.END:
		check(false,"boundary battle had an outcome")
		return
	for i in 120:
		await process_frame
		if flow.can_launch() or flow.phase==flow.Phase.ERROR: break
	var committed: bool = flow.can_launch() and flow.last_result.get("terminal_completed", false) and not paused
	check(committed, "result committed before closing the fixture")
	if not committed: print("SETTLEMENT ",flow.phase," ",flow.last_result.get("code","unknown"))


func _write_report() -> void:
	var file := FileAccess.open(out_dir+"/report.json", FileAccess.WRITE)
	file.store_string(JSON.stringify({"route":route, "seed":SEED, "checks":checks, "failures":failures,
		"passed":failures.is_empty(), "rows":rows,
		"scope":"Real opening commands with an unlocked profile. Later pressure, injury and breach fixtures test boundaries separately."}, "\t"))
	file.close()


func _opening(b, tactic: String) -> void:
	var catalog = load("res://scripts/campaign_support.gd")
	var l = b.level
	var team: Array = b.units.filter(func(u): return alive(u) and u.faction == 0 and u.key in ["liang_dao","liang_qiang","liang_gong"])
	var initial_gold: int = b.gold
	var target: Vector2i = l.EXPANSION if route == "north" else l.OUTPOST
	var center: Vector2 = b.map.cell_to_world(target)
	check(catalog.selected(b.mission)==tactic and team.size()==6, tactic + " exactly six soldiers")
	var cells := []
	for u in team:
		cells.append(str(b.map.world_to_cell(u.position)))
		check(u._hold_order_active, "hold until orders " + tactic)
	sample = {"cells":cells, "gold":initial_gold, "wood":b.wood, "arrival":-1.0, "secured":-1.0,
		"contact":-1.0, "income":-1.0, "mitigation":0.0, "lost":0, "raids":0, "command":-1.0}
	await _wait(1.0)
	check(not l.inside_open and not b.mission.has_event("zhu_side_breached") and not b.mission.has_event(catalog.SPENT), tactic + " idle opening is safe")
	_click(b,team,target,true)
	sample.command = l.elapsed
	check(team.all(func(u): return not u._hold_order_active), tactic + " first order accepted")
	var deadline: float = 74.0
	while b.phase == b.Phase.FIGHT and l.elapsed < deadline:
		await _wait(0.25)
		if b.gold > initial_gold and sample.income < 0: sample.income = l.elapsed
		for unit in team:
			if not alive(unit): continue
			if sample.arrival < 0 and unit.position.distance_to(center) < 220.0: sample.arrival = l.elapsed
			if sample.contact < 0 and unit._combat_cool > 0.0: sample.contact = l.elapsed
			sample.mitigation = maxf(sample.mitigation, unit._damage_reduction)
		if sample.secured < 0 and (l.expansion_secured if route=="north" else l.supply_cut): sample.secured = l.elapsed
	sample.lost = team.filter(func(u): return not alive(u)).size()
	sample.raids = l.raids_sent
	sample.outpost_hp = l.outpost.hp if alive(l.outpost) else 0.0
	sample.events = b.mission.events.keys()
	rows[tactic] = sample.duplicate(true)
	check(sample.income > 0 and sample.arrival > 0 and sample.contact > 0, "arrival, battle and worker income " + tactic)
	check(is_equal_approx(sample.mitigation, 0.2 if tactic == "south_camp" else 0.0), "first contact protection only for relief")
	check(b.mission.has_event(catalog.SPENT) == (tactic == "south_camp"), "no second effect " + tactic)
	check(not l.inside_open and not b.mission.has_event("zhu_side_breached"), "no unattended gate")
	print("OPENING ",tactic," ",JSON.stringify(sample))


func _boundaries(b, tactic: String) -> void:
	var l = b.level
	var mission = b.mission
	var rules = load("res://scripts/campaign_tactics.gd")
	check(rules.valid_sortie("level3", mission.events.keys(), 1000000), "valid event state")
	check(not rules.valid_sortie("level3", ["campaign_tactic:north_mine","campaign_tactic:old_friends"], 1000), "reject stacking")
	check(not rules.valid_sortie("level2", ["campaign_tactic:north_mine"], 1000), "reject foreign deployment")
	check(not rules.valid_sortie("level3", ["campaign_tactic:old_friends","zhu_scout_delay"], 1000), "reject unspent extended timer")
	check(rules.valid_sortie("level3", ["zhu_feint_rule"], 1000), "no support in older run")
	if not l.sent_sun: l._introduce_sun(b)
	var lin = b.find_unit("lin_chong")
	var guards: Array = [l.song,lin]
	if not guards.all(alive):
		check(false, "leaders available for pressure fixture")
		return
	for u in guards: u.position = b.map.cell_to_world(l.MAIN_GATE + Vector2i(3,0))
	for i in 12: l._feint_tick(b,0.5)
	var extra := 4.0 if tactic == "old_friends" else 0.0
	check(l.defense_state=="feint" and l.feint_window==25.0+extra, "first feint " + tactic)
	check(not l.inside_open and not mission.has_event("zhu_gate_opened"), "feint cannot open gate")
	for u in guards: u.position = b.map.cell_to_world(l.CAMP)
	l._feint_tick(b,0.5)
	check(l._feint_seconds_until_return(b)==9.5+extra, "loss of pressure delay " + tactic)
	for i in int(19+extra*2): l._feint_tick(b,0.5)
	check(l.defense_state=="returning" and not mission.has_event(l.EXTRA_FEINT), "guards returning " + tactic)
	check(mission.has_event("zhu_return_warning"),"guards warn before they return")
	for i in l.gate_defenders.size():
		if alive(l.gate_defenders[i]): l.gate_defenders[i].position = b.map.cell_to_world(l.GATE_DEFENDER_POSTS[i])
	l._feint_tick(b,0.5)
	for u in guards: u.position = b.map.cell_to_world(l.MAIN_GATE + Vector2i(3,0))
	for i in 12: l._feint_tick(b,0.5)
	check(l.feint_window==25.0 and not mission.has_event(l.EXTRA_FEINT), "second feint always normal")
	check(not mission.has_event("zhu_return_warning"),"next feint has an independent warning")
	if tactic == "north_mine":
		l.on_mission_action(b, l.INSIDE_ACTION, l.sun)
		check(l.inside_open and mission.has_event("zhu_gate_opened"), "inside gate before failure")
		l.hall.take_damage(1000000.0, null, false, true)
		var failed: Dictionary = mission.result_snapshot(false)
		var reward := {}
		rules.credit_victory("level3",reward,failed)
		check(b.phase==b.Phase.END and not l.victory and reward.is_empty(), "losing the camp overrides a successful opening")
		return
	l.sun.take_damage(1000000.0, null, false, true)
	check(l.sun.story_outcome=="retreated" and not l.sun.visible and not l._inside_action_available(b, mission.actions[l.INSIDE_ACTION]),"wounded Sun Li closes shortcut")
	l.side_gate.take_damage(1000000.0, null, false, true)
	check(mission.has_event("zhu_side_breached") and not mission.has_event("zhu_gate_opened") and not l.inside_open, "forced breach after losing Sun Li")
	if tactic == "old_friends":
		l._free_all_prisoners(b)
		check(l.prisoners_freed and not l.manor_fallen and not l.victory, "release alone does not win")
		l.enemy_base.take_damage(1000000.0, null, false, true)
	else:
		l.enemy_base.take_damage(1000000.0, null, false, true)
		check(not l.prisoners_freed and l.manor_fallen and not l.victory, "taking the manor alone does not win")
		l._free_all_prisoners(b)
	var win: Dictionary = mission.result_snapshot(true)
	check(l.victory and b.phase==b.Phase.END and win.done_ids.has("zhu_seven") and not win.done_ids.has("zhu_inside"), "both orders win without inside credit")
	check(not mission.has_event(l.FEINT_AT_SIDE), "earlier feints cannot credit a forced breach")


func _idle_opening(b, tactic: String) -> void:
	var team: Array = b.units.filter(func(u):return alive(u) and u.faction==0 and u.key in ["liang_dao","liang_qiang","liang_gong"])
	var start := {}
	for u in team:
		start[str(u.entity_id)] = {"cell":str(b.map.world_to_cell(u.position)), "hp":u.hp}
	var engaged := []
	var first := -1.0
	var lost := 0
	for i in 40:
		await _wait(0.5)
		for u in team:
			if not alive(u): continue
			if u._combat_cool > 0.0 or u.hp < start[str(u.entity_id)].hp:
				if first < 0: first = b.level.elapsed
				if not engaged.has(u.key): engaged.append(u.key)
	lost = team.filter(func(u):return not alive(u)).size()
	var enemies := []
	for target in b.units:
		if alive(target) and target.faction==1 and target._combat_cool>0.0:
			enemies.append([target.key,str(b.map.world_to_cell(target.position))])
	rows[tactic] = {"initial":start,"first_contact":first,"engaged":engaged,"enemies":enemies,"lost":lost}
	print("IDLE ",tactic," ",JSON.stringify(rows[tactic]))
	check(first<0 and lost==0 and not b.mission.has_event("campaign_tactic_spent"), "idle team safe until instructed " + tactic)
	check(not b.level.expansion_secured and not b.level.inside_open and not b.level.supply_cut and not b.mission.has_event("zhu_side_breached"), "idle team did not take objectives")


func _observe_times(b) -> void:
	var l = b.level
	if first_order < 0: first_order = l.elapsed
	if first_gold < 0 and b.gold > last_gold: first_gold = l.elapsed
	last_gold = b.gold
	for item in [["expansion",l.expansion_secured],["supply_cut",l.supply_cut],
			["sun",l.sent_sun],["feint",b.mission.has_event(l.FEINT_HAPPENED)],
			["gate",l.inside_open or l.main_breached],["prisoners",l.prisoners_freed],["hall",l.manor_fallen]]:
		if item[1] and not gate_times.has(item[0]): gate_times[item[0]]=l.elapsed


func _action(b, actor, action_id: String) -> void:
	if not alive(actor) or not b.mission.actions.has(action_id): return
	var action: Dictionary = b.mission.actions[action_id]
	if action.done or b.mission.active_action_id == action_id: return
	if action_id == b.level.INSIDE_ACTION:
		if maneuver == "inside" and not b.mission.has_event(b.level.FEINT_HAPPENED): return
		if b.level._sun_ordered_to_side_gate(b): return
		var button = b.mission.find_level_button(b.level.SEND_SUN_BUTTON)
		if is_instance_valid(button) and not button.disabled:
			button.pressed.emit()
			orders += 1
		return
	if actor.mission_order_active or actor.mission_order_arrival_t > 0.0: return
	b.select_single(actor,false)
	b._issue_order(b.to_screen(b.map.cell_to_world(action.cell)),false)
	orders += 1


func _move_field(b, members: Array, cell: Vector2i, assault: bool, within := 93.0) -> void:
	var destination: Vector2 = b.map.cell_to_world(cell)
	var moving := []
	for u in members:
		if not alive(u) or u.position.distance_to(destination) < within: continue
		if assault and is_instance_valid(u._target) and alive(u._target) and u.position.distance_to(u._target.position) < u.atk_range+65: continue
		if u._path_i < u._path.size() and u._path[-1].distance_to(destination)<98.0: continue
		moving.append(u)
	if not moving.is_empty(): super._click(b, moving, cell, assault)


func _focus_building(b, group: Array, target, approach: Vector2i) -> void:
	if not alive(target) or group.is_empty(): return
	if not target.visible or not b.is_visible_world(target.position):
		_move_field(b,group,approach,true,30.0)
		return
	var waiting: Array = group.filter(func(u):return not is_instance_valid(u._target) or u._target != target)
	if waiting.is_empty(): return
	b.select_members(waiting,false)
	b._issue_order(b.to_screen(target.position),false)
	orders += 1


func _train_field(b, army: Array) -> void:
	_mine_idle_workers(b)
	var own: Array = b.units.filter(func(u):return alive(u) and u.faction==0 and u.is_building)
	if not own.any(func(u):return u.is_constructing):
		if b.pop_cap-b.used_pop()-b._queued_pop()<7 and b.pop_cap<74: _place(b,"house")
		elif not own.any(func(u):return u.key=="siege_workshop"): _place(b,"siege_workshop")
		elif own.filter(func(u):return u.key=="barracks").size()<2: _place(b,"barracks")
	var workers: Array = b.units.filter(func(u):return alive(u) and u.faction==0 and u.is_worker)
	var stones := army.filter(func(u):return u.key=="siege_cata").size()
	var rams := army.filter(func(u):return u.key=="siege_ram").size()
	own.sort_custom(func(a,z):return a.key=="siege_workshop" and z.key!="siege_workshop")
	for u in own:
		if u.is_constructing or not u._train_queue.is_empty(): continue
		var recruit := ""
		if u.key == "hall" and b.find_unit("hua_rong")==null and units_queued_by_key.get("hua_rong",0)==0:
			recruit="hua_rong"
		elif u.key == "hall" and workers.size()<10 and b.gold>110:
			recruit="lou_luo"
		elif u.key == "siege_workshop" and (army.size()>=10 or stones==0):
			if stones<2: recruit="siege_cata"
			elif rams<2: recruit="siege_ram"
		elif u.key=="barracks" and army.size()<32:
			if army.size()<15 or (stones>=2 and rams>=2) or (b.gold>140 and b.wood>125):
				recruit=["liang_qiang","liang_gong","liang_dao","liang_gong"][units_queued%4]
		if recruit!="" and b.queue_train(u,recruit,false):
			units_queued+=1
			units_queued_by_key[recruit]=int(units_queued_by_key.get(recruit,0))+1
	for u in army:
		if not u.is_hero: continue
		for i in range(4):
			if u.can_learn(i): u.learn(i)


func _play(b, _stop_after_rescue := false) -> void:
	var l = b.level
	var side := route == "inside"
	var south_first := maneuver == "camp"
	var stage := "gather" if south_first else "mine"
	var tower_cell: Vector2i = Vector2i(17,20) if side else l.MAIN_TOWER
	var towers: Array = b.units.filter(func(u):return u.faction==1 and u.key=="arrow_tower" and b.map.world_to_cell(u.position)==tower_cell)
	if towers.size()!=1:
		check(false,"tower available")
		return
	var tower = towers[0]
	var approach := Vector2i(25,19) if side else Vector2i(24,29)
	var regroup := Vector2i(37,25) if side else Vector2i(40,30)
	var entered := false
	var muster := 0
	var attack := false
	var next_time := 0.0
	var stages := []
	var starting := true
	var prior := ""
	while b.phase == b.Phase.FIGHT and l.elapsed<1000.0:
		await _wait(1.5)
		if b.phase!=b.Phase.FIGHT: break
		_observe_times(b)
		var army: Array = b.units.filter(func(u):return alive(u) and u.faction==0 and not u.is_worker and not u.is_building and not u.is_noncombat and not u.is_captive and u.key not in ["song_jiang","sun_li"])
		_train_field(b,army)
		var field := army.filter(func(u):return not u.key.begins_with("siege_"))
		var engines := army.filter(func(u):return u.key.begins_with("siege_"))
		var catas := engines.filter(func(u):return u.key=="siege_cata")
		var rams := engines.filter(func(u):return u.key=="siege_ram")
		if stage!=prior:
			stages.append([stage,l.elapsed,army.size(),l.raids_sent])
			prior=stage
		if l.elapsed>=next_time:
			next_time=l.elapsed+45.0
			print("MANOR ",stage," t=",int(l.elapsed)," field=",field.size()," engines=",catas.size(),"/",rams.size()," gold=",b.gold," wood=",b.wood," tower=",tower.hp if alive(tower) else 0," gate=",l.gate.hp if alive(l.gate) else 0," hall=",l.enemy_base.hp if alive(l.enemy_base) else 0," side=",l.inside_open)
		if l.inside_open and not l.main_breached and army.any(func(u):return b.map.world_to_cell(u.position).x<19): entered=true
		if stage=="mine":
			if starting:
				super._click(b,field,l.EXPANSION,true)
				starting=false
			else: _move_field(b,field,l.EXPANSION,true)
			_move_field(b,engines,regroup,false)
			if l.expansion_secured:
				stage="prepare" if l.supply_cut else "gather"
		elif stage=="gather":
			_move_field(b,army,Vector2i(48,31),true,140)
			if field.size()>=17 or (field.size()>=13 and engines.size()>=2):stage="camp"
		elif stage=="camp":
			_move_field(b,field,l.OUTPOST,true)
			_focus_building(b,engines,l.outpost,Vector2i(41,37))
			if l.supply_cut:stage="prepare" if l.expansion_secured else "mine"
		elif stage=="prepare":
			if field.size()>=12 and catas.size()>=1 and (side or not rams.is_empty()):
				_move_field(b,army,regroup,false,140)
				muster=army.filter(func(u):return u.position.distance_to(b.map.cell_to_world(regroup))<190.0).size()
				if muster>=12:stage="feint" if maneuver=="inside" else ("agent" if side else "tower")
			else: _move_field(b,army,Vector2i(45,28),true,145)
		elif stage=="feint":
			var detachment := field.slice(0,mini(7,field.size()))
			_move_field(b,detachment,Vector2i(26,28),false,55)
			_move_field(b,engines,Vector2i(32,20),false)
			if l.defense_state=="feint":stage="agent"
		elif stage=="agent":
			if not alive(l.sun):
				check(false,"Sun Li stayed in the field until opening")
				break
			_action(b,l.sun,l.INSIDE_ACTION)
			_move_field(b,field,Vector2i(26,19),true)
			_move_field(b,engines,Vector2i(28,20),false)
			if l.inside_open:stage="tower"
		elif stage=="tower":
			if not alive(tower):
				stage="cross" if side else "gate"
				continue
			if catas.is_empty() or field.size()<7:
				_move_field(b,army,regroup,false,115)
				continue
			_move_field(b,field,approach,true,90)
			_move_field(b,rams,approach,false)
			_focus_building(b,catas,tower,approach)
		elif stage=="gate":
			_move_field(b,field,Vector2i(23,28),true)
			_focus_building(b,engines,l.gate,Vector2i(24,28))
			if l.main_breached: stage="cross"
		elif stage=="cross":
			if field.size()<6: attack=false
			if not attack:
				var muster_cell := Vector2i(46,27) if field.size()<15 else regroup
				_move_field(b,army,muster_cell,false,150)
				muster=field.filter(func(u):return u.position.distance_to(b.map.cell_to_world(regroup))<200.0).size()
				if field.size()<15 or muster<12:continue
				attack=true
			var inner := Vector2i(15,18) if side else Vector2i(15,27)
			_move_field(b,field,inner,true,75)
			_move_field(b,engines,inner,false,80)
			if army.filter(func(u):return b.map.world_to_cell(u.position).x<19).size()>=4: stage="manor"
		elif stage=="manor":
			if l.manor_fallen:
				stage="rescue"
				continue
			if field.size()<5 and not army.any(func(u):return b.map.world_to_cell(u.position).x<19):
				stage="cross"
				attack=false
				continue
			_move_field(b,field,Vector2i(13,24),true)
			_focus_building(b,engines,l.enemy_base,Vector2i(14,24))
			if field.size()>=8: _focus_building(b,field.slice(0,5),l.enemy_base,Vector2i(13,24))
		elif stage=="rescue":
			var rescuers := field.filter(func(u):return u.key in l.FIELD_ACTORS)
			if rescuers.is_empty(): continue
			rescuers.sort_custom(func(a,z):return a.position.distance_squared_to(l.prisoners[0].position)<z.position.distance_squared_to(l.prisoners[0].position))
			_move_field(b,army.filter(func(u):return u!=rescuers.front()),l.PRISON+Vector2i(3,0),true)
			_action(b,rescuers.front(),"zhu_rts_rescue")
	_observe_times(b)
	check(b.mission.has_event("zhu_victory") and b.phase==b.Phase.END, "victory via live commands and economy")
	check(l.expansion_secured and l.supply_cut and l.prisoners_freed and l.manor_fallen,"mine, supplies, rescue and manor")
	check(not alive(tower) and buildings_started>=2 and units_queued>=6,"built an army and removed the tower")
	check((l.inside_open and entered) if side else (l.main_breached and not l.inside_open), "independent entry route")
	play_metrics={"events":b.mission.events.keys(), "stages":stages, "elapsed":l.elapsed,"orders":orders,
		"buildings_started":buildings_started,"trained":units_queued_by_key.duplicate(),"raids_sent":l.raids_sent,
		"side_entry_with_main_intact":entered,"result":b.mission.result_snapshot(l.victory)}
