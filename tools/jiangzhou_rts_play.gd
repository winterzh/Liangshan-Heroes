extends "res://tools/zhujiazhuang_rts_test.gd"
## JZ_ROUTE=direct|story|south|south_meet, JZ_VISUAL=1. Real orders/costs/combat, no fixtures.
var phase := "approach"
var recruited := 0
var skill_orders := 0
var pictures := {}
var route_index := 0
var board_at := -1.0
var max_troops := 0
var resting := {}
func _run() -> void:
	# A fake CAMPAIGN_QA transaction cannot prove persistence. Only an isolated,
	# explicitly offline profile may run the durable Windows settlement path.
	var profile := OS.get_environment("LSH_CONTINUE_FLOW_PROFILE").replace("\\", "/").simplify_path()
	var private_user := OS.get_user_data_dir().replace("\\", "/").simplify_path()
	if OS.get_environment("STEAM_DISABLED") != "1" or not profile.begins_with("D:/CodexTemp/") \
			or not private_user.begins_with(profile + "/appdata/") or OS.get_environment("LSH_CONTINUE_FLOW_QA") != "1":
		print("JZ_PRIVATE_PROFILE_REQUIRED")
		quit(2)
		return
	OS.unset_environment("CAMPAIGN_QA")
	AudioServer.set_bus_mute(0,true)
	root.get_node("Settings").edge_scroll=false
	route=OS.get_environment("JZ_ROUTE")
	if route=="": route="direct"
	out_dir="res://.godot/jiangzhou_rts/"+route
	if OS.get_environment("JZ_VISUAL")=="1": out_dir+="_rendered"
	if not OS.get_environment("RTS_TEST_OUT").is_empty(): out_dir=OS.get_environment("RTS_TEST_OUT")
	DirAccess.make_dir_recursive_absolute(out_dir)
	root.size=Vector2i(1440,900)
	if DisplayServer.get_name()!="headless": DisplayServer.window_set_size(root.size)
	var flow = root.get_node("ContinueFlow")
	var deadline := Time.get_ticks_msec() + 120000
	while not flow.can_launch() and Time.get_ticks_msec() < deadline:
		await process_frame
	if not flow.can_launch():
		print("JZ_STARTUP_NOT_READY ", flow.phase)
		quit(1)
		return
	var b=await _start("",1,5088120)
	if b == null or b.phase != b.Phase.FIGHT:
		print("JZ_START_FAILED")
		quit(1)
		return
	Engine.time_scale=4
	await _play_rescue(b)
	if b.phase == b.Phase.END and b.level.victory:
		Engine.time_scale = 1
		deadline = Time.get_ticks_msec() + 120000
		while not b.hud._end_root.visible and Time.get_ticks_msec() < deadline:
			await process_frame
		check(b.hud._end_root.visible, "production settlement is visible")
		var planned_meeting := route in ["story","south_meet"]
		var expected := "大闹江州城 · 白龙庙聚义！" if planned_meeting else "江州脱险 · 扬帆离岸！"
		check(b.level.meeting == planned_meeting, "actual route matches order plan")
		check(b.hud._end_title.text == root.get_node("Localize").text(expected), "result reflects actual route")
		play_metrics["title"] = b.hud._end_title.text
		play_metrics["summary"] = b.hud._end_sub.text
		play_metrics["record"] = root.get_node("Campaign").level_record("level2")
		check((play_metrics.record.get("earned_tactic")=="old_friends")==planned_meeting,"only a meeting yields scouts")
		if route=="south_meet":
			check(not root.get_node("Campaign").has_jiangzhou_rescue_record(play_metrics.record) and b.mission.has_event("jiangzhou_named_lost"), "meeting still credits scouts but not all-six history")
		if OS.get_environment("JZ_JOIN_NEXT") == "1" and DisplayServer.get_name() == "Windows":
			await _follow_victory(b)
	play_metrics["gameplay_seed"] = 5088120
	var report={"route":route,"checks":checks,"passed":failures.is_empty(),"failures":failures,"metrics":play_metrics,"scope":"real player commands, money, queue time and combat; automated full-state planning, not human fun acceptance"}
	FileAccess.open(out_dir+"/report.json",FileAccess.WRITE).store_string(JSON.stringify(report,"\t"))
	print("[jiangzhou-play-result] ",JSON.stringify(report))
	if is_instance_valid(b): await _dispose(b)
	quit(0 if failures.is_empty() else 1)
func _shot(b,name: String,cell: Vector2i) -> void:
	if OS.get_environment("JZ_VISUAL")!="1" or DisplayServer.get_name()=="headless" or pictures.has(name): return
	pictures[name]=true
	b.camera.zoom=Vector2.ONE
	b.center_camera_cell(cell)
	await _wait(0.6)
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(out_dir+"/"+name+".png")==OK,"saved live "+name+" screenshot")
func _reinforce(b) -> void:
	for camp in b.level.camps:
		if not alive(camp) or not camp._train_queue.is_empty(): continue
		var key: String=["liang_qiang","liang_gong","liang_dao"][recruited%3]
		_click(b,[camp],Vector2i(22,28) if phase in ["approach","cache","fight","rescue"] else Vector2i(20,38))
		if b.queue_train(camp,key,false): recruited+=1
	for u in b.units:
		if alive(u) and u.faction==0 and u.is_hero:
			for slot in range(4):
				if u.can_learn(slot): u.learn(slot)
func _attack(b,army: Array,foe,cell: Vector2i) -> void:
	if army.is_empty(): return
	if alive(foe) and b.is_visible_world(foe.position):
		b.select_members(army,false); b._issue_order(b.to_screen(foe.position),false); orders+=1
	else: _click(b,army,cell,true)
func _skills(b,army: Array) -> void:
	for u in army:
		if not alive(u) or not u.is_hero or u._cast_t>0: continue
		var target = null # Avoid loading Unit before SceneTree autoloads.
		for enemy in b.units:
			if alive(enemy) and enemy.faction==1 and not enemy.is_building and b.is_visible_world(enemy.position) and u.position.distance_to(enemy.position)<200:
				target=enemy
				break
		if target==null: continue
		for slot in [0,1,3]:
			if slot>=u.slot_count() or not u.slot_ready(slot): continue
			b.select_members([u],false); b._cast_ability_slot(slot)
			if b._ability_armed!="": b._cast_armed_at(b.to_screen(target.position))
			skill_orders+=1; break
func _action(b, unit, action_id: String) -> void:
	if not alive(unit) or not b.mission.actions.has(action_id): return
	var a: Dictionary = b.mission.actions[action_id]
	if a.done or b.mission.active_action_id == action_id: return
	if unit.mission_order_active or unit.mission_order_arrival_t > 0.0: return
	b.select_single(unit, false)
	b._issue_order(b.to_screen(b.map.cell_to_world(a.cell)), false)
	orders += 1

func _play_rescue(b, stop_at_meeting := false) -> void:
	var l=b.level
	var t := 0.0
	var log_at := 0.0
	var camp_ids: Array=l.camps.map(func(u): return u.get_instance_id())
	await _shot(b,"start",Vector2i(18,28))
	while b.phase==b.Phase.FIGHT and t<360:
		if stop_at_meeting and l.meeting and l.pursuit_sent:
			return
		_reinforce(b)
		var army: Array=b.units.filter(func(u): return alive(u) and u.faction==0 and not u.is_building and not u.is_worker and not u.is_noncombat)
		max_troops=maxi(max_troops,army.filter(func(u): return u.key in ["liang_dao","liang_qiang","liang_gong","liang_ma"]).size())
		if phase in ["approach","cache","fight","rescue"]: army=army.filter(func(u): return u.key not in ["zhang_shun","zhang_heng"])
		if phase in ["fight","rescue"]:
			for u in army.duplicate():
				if u.key not in l.NAMED: continue
				var retreat_at: float=0.85 if u.key=="li_kui" else (0.65 if u.key=="hua_rong" else 0.5)
				if u.hp<u.max_hp*retreat_at: resting[u.key]=true
				if u.hp>u.max_hp*0.95: resting.erase(u.key)
				if resting.has(u.key):
					army.erase(u); _click(b,[u],Vector2i(21,28))
		if t>=log_at:
			print("[jiangzhou-play] t=",int(t)," phase=",phase," alarm=",l.alarm," exec=",l.exec_left," army=",army.size()," g/w=",[b.gold,b.wood]," trained=",recruited," towers=",l.towers.map(func(u): return u.hp if alive(u) else 0)," enemy=",b.enemies_alive()," pair=",[l.song_freed,l.dai_freed].map(func(u): return [u.hp,b.map.world_to_cell(u.position)] if alive(u) else [])," action=",b.mission.active_action_id," named=",l.NAMED.map(func(key):
				var u=l.named_units.get(key)
				return [key,u.hp,b.map.world_to_cell(u.position),u.story_outcome] if u!=null else [key,"lost"]))
			log_at+=30
		if phase=="approach":
			# Take the unguarded western cache while forming up, before starting
			# the pursuit. Use real pennant clicks, not minimap resource orders.
			var collector = l.named_units.get("chao_gai")
			var staging: Array = army.duplicate()
			if not l.cache_taken[0]:
				staging.erase(collector)
				_action(b, collector, "cache_0")
			if route=="story":
				staging.erase(l.named_units.get("li_kui"))
				staging.erase(l.named_units.get("yan_shun"))
				_action(b,l.named_units.get("li_kui"),"west_street")
				_action(b,l.named_units.get("yan_shun"),"south_lane")
			if t < 42 or int(t) % 4 == 0:
				_click(b,staging,Vector2i(22,28))
			if max_troops >= 12:
				if route == "story" and not l.alarm:
					_action(b,l.named_units.get("li_kui"),"first_axes")
				else:
					phase = "fight"
		if phase=="fight":
			var foes: Array=l.executioners.filter(func(u): return alive(u))
			if not foes.is_empty(): _attack(b,army,foes[0],l.SCAFFOLD)
			_skills(b,army)
			if l.execution_halted: phase="rescue"
		if phase=="rescue":
			if alive(l.towers[0]):
				var guards: Array=b.units.filter(func(u): return alive(u) and u.faction==1 and not u.is_building and u.position.distance_to(b.map.cell_to_world(Vector2i(29,23)))<270)
				guards.sort_custom(func(a,z): return a.position.distance_to(b.map.cell_to_world(Vector2i(29,25)))<z.position.distance_to(b.map.cell_to_world(Vector2i(29,25))))
				if not guards.is_empty():
					_attack(b,army,guards[0],b.map.world_to_cell(guards[0].position)); _skills(b,army)
					await _wait(1); t+=1; continue
			# Stop execution first, then clear the actual arrow fire covering
			# the scaffold before exposing the unarmed prisoners.
			if alive(l.towers[0]):
				_attack(b,army,l.towers[0],b.map.world_to_cell(l.towers[0].position))
				_skills(b,army)
				await _wait(1); t+=1; continue
			if route in ["south","south_meet"] and alive(l.towers[1]):
				# Secure the exit before exposing the rescued pair. The delay
				# costs reinforcements but the pursuit has not started yet.
				var path_cell := Vector2i(29,33)
				var path_point: Vector2 = b.map.cell_to_world(path_cell)
				var roadblock: Array = b.units.filter(func(u): return alive(u) and u.faction == 1 and not u.is_building and u.position.distance_to(path_point) < 238)
				var target = roadblock[0] if not roadblock.is_empty() else l.towers[1]
				_attack(b, army, target, path_cell)
				_skills(b, army)
				await _wait(1.0)
				t += 1.0
				continue
			var rescuer=l.named_units.get("chao_gai")
			if not alive(rescuer) or rescuer not in army: rescuer=army[0] if not army.is_empty() else null
			if alive(rescuer):
				army.erase(rescuer)
				_action(b,rescuer,"free_song" if l.song_freed==null else "free_dai")
			var foes: Array=b.units.filter(func(u): return alive(u) and u.faction==1 and not u.is_building)
			foes.sort_custom(func(a,z): return a.position.distance_to(b.map.cell_to_world(l.SCAFFOLD))<z.position.distance_to(b.map.cell_to_world(l.SCAFFOLD)))
			_attack(b,army,foes[0] if not foes.is_empty() else null,l.SCAFFOLD+Vector2i(0,3))
			_skills(b,army)
			if alive(l.song_freed) and alive(l.dai_freed):
				phase="escape"
				await _shot(b,"rescued",l.SCAFFOLD+Vector2i(0,4))
		if phase=="escape":
			if route=="story":
				var boatmen: Array=[l.named_units.zhang_shun,l.named_units.zhang_heng].filter(func(u): return alive(u))
				for u in boatmen: army.erase(u)
				_click(b,boatmen,l.BAILONG)
			else:
				# Keep the boatmen at their post. Bypass the temple along the
				# western edge and escort both men to the pier, without a rally.
				var boatmen: Array=[l.named_units.zhang_shun,l.named_units.zhang_heng].filter(func(u): return alive(u))
				for u in boatmen: army.erase(u)
				if not boatmen.is_empty(): _click(b,boatmen,l.DOCK)
			var points: Array=l.WEST_ROUTE if route=="story" else [Vector2i(22,28),Vector2i(18,34),Vector2i(9,38),Vector2i(7,44),l.DOCK]
			if route in ["south","south_meet"]: points = l.SOUTH_ROUTE
			var dest: Vector2i=points[mini(route_index,points.size()-1)]
			var pair: Array=[l.song_freed,l.dai_freed].filter(func(u): return alive(u))
			if pair.is_empty():
				phase = "boarding"
				await _wait(0.25)
				continue
			var center: Vector2=b.map.cell_to_world(dest)
			var close: Array=b.units.filter(func(u): return alive(u) and u.faction==1 and (not u.is_building or u.atk>0) and (u.position.distance_to(center)<240 or pair.any(func(p): return p.position.distance_to(u.position)<220)))
			var rear_threats: Array=close.filter(func(u): return pair.any(func(p): return p.position.distance_to(u.position)<220))
			rear_threats.sort_custom(func(a,z): return a.position.distance_to(pair[0].position)<z.position.distance_to(pair[0].position))
			close.sort_custom(func(a,z): return a.position.distance_to(center)<z.position.distance_to(center))
			if not rear_threats.is_empty():
				_attack(b,army,rear_threats[0],b.map.world_to_cell(rear_threats[0].position))
			else: _attack(b,army,close[0] if not close.is_empty() else null,dest)
			_skills(b,army)
			if close.is_empty():
				_click(b,pair,dest)
				if pair.size()==2 and pair.all(func(u): return u.position.distance_to(center)<90): route_index+=1
			else:
				b.select_members(pair,false); b._order_stop()
			if l.meeting or (route != "story" and (l.rally or route_index >= points.size()-1)):
				phase = "boarding"
			if route_index>=points.size():
				if route=="story" and not l.meeting and alive(l.named_units.zhang_shun) and alive(l.named_units.zhang_heng):
					_click(b,[l.named_units.get("zhang_shun"),l.named_units.get("zhang_heng")].filter(func(u): return alive(u)),l.BAILONG)
				else:
					if route=="story": await _shot(b,"meeting",l.BAILONG)
					phase="boarding"
		if phase=="boarding":
			await _shot(b,"boarding",l.DOCK+Vector2i(2,-3))
			# Keep the rear guard on the pursuit lane. Move heroes away from
			# the approach immediately instead of waiting for a passenger jam.
			var guards: Array = army.filter(func(u): return not u.is_hero)
			if not guards.is_empty():
				_click(b, guards, Vector2i(16, 39) if route == "story" else Vector2i(12, 39), true)
			if route == "story":
				var heroes: Array = l.named_units.values().filter(func(u): return alive(u))
				if not heroes.is_empty(): _click(b, heroes, l.DOCK + Vector2i(0, -1))
			# Boarding and departure are optional shortcuts in the collapsed
			# objective panel. Open it just as the player would before using them.
			if not b.mission._expanded:
				b.mission._toggle.button_pressed = true
				await process_frame
				check(b.mission._expanded, "open objectives to reach boarding controls")
			if route=="south_meet" and not l.meeting:
				var detour=b.mission.find_level_button("jiang_send_bailong")
				if is_instance_valid(detour) and detour.is_visible_in_tree() and not detour.disabled:
					b.mission._detail_scroll.ensure_control_visible(detour)
					detour.pressed.emit()
				await _wait(1.0)
				t+=1
				continue
			var board = b.mission.find_level_button("jiang_board_rescued")
			if is_instance_valid(board) and board.is_visible_in_tree() and not board.disabled and board_at < 0.0:
				b.mission._detail_scroll.ensure_control_visible(board)
				board.pressed.emit()
				board_at = t
			if route=="south" and board_at >= 0.0 and int(t-board_at)%15 == 0:
				for patient in [l.song_freed,l.dai_freed]:
					if not alive(patient): continue
					print("BOARD ",patient.key," t=",t," cell=",b.map.world_to_cell(patient.position)," step=",patient._path_i," path=",patient._path," moving=",patient.manual_order_active)
			var recall = b.mission.find_level_button("jiang_return_rearguard")
			if route=="story" and is_instance_valid(recall) and recall.is_visible_in_tree():
				recall.pressed.emit()
			if is_instance_valid(l.depart_button) and l.depart_button.is_visible_in_tree() and not l.depart_button.disabled:
				b.mission._detail_scroll.ensure_control_visible(l.depart_button)
				var all_safe: bool=l.NAMED.all(func(key):
					var u=l.named_units.get(key)
					return is_instance_valid(u) and u.story_outcome=="embarked")
				if route!="story" or all_safe or b.mission.has_event("jiangzhou_named_lost"): l.depart_button.pressed.emit()
		await _wait(1.0)
		t+=1
	check(b.phase==b.Phase.END and l.victory,route+" rescues both prisoners and wins using actual player commands")
	check(recruited>=5 and max_troops>=8,route+" pays for real ordinary reinforcements and fields them")
	check(l.execution_halted and b.mission.has_event("free_song") and b.mission.has_event("free_dai"),route+" stops execution and separately unbinds both prisoners")
	check(l.camps.map(func(u): return u.get_instance_id())==camp_ids,route+" keeps its original reinforcement camps throughout the mission")
	if route=="story": check(b.mission.result_snapshot(l.victory).story_complete,"story completes all four optional goals through real movement and combat")
	play_metrics={"game_seconds":l.elapsed,"controller_wait_seconds":t,"paid_recruits":recruited,"max_ordinary_troops":max_troops,"orders":orders,"skills":skill_orders,"enemy_paid_recruits":l.enemy_produced,"enemy_spent_gold":l.enemy_spent_gold,"enemy_spent_wood":l.enemy_spent_wood,"cache_taken":l.cache_taken,"events":b.mission.events.keys(),"result":b.mission.result_snapshot(l.victory)}
	play_metrics["waypoints"] = route_index
	play_metrics["boarding_first_order"] = board_at
	if route in ["south","south_meet"]:
		check(board_at >= 0, "south orders both passengers to the dock via the visible shortcut")
		check(route_index >= 4 and not alive(l.towers[1]), "both survivors followed the cleared southern lane")
	play_metrics["pursuit_sent"] = l.pursuit_sent
	play_metrics["pursuit_survivors"] = l.pursuit.filter(func(u): return alive(u)).size()
	play_metrics["search_steps"] = l.pursuit_steps.duplicate()
	await _shot(b,"result",l.DOCK)


func _follow_victory(b) -> void:
	# Test the actual bridge, including the one-key launch path. No synthetic
	# profile or campaign record is injected into either chapter.
	var catalog = load("res://scripts/campaign_support.gd")
	var campaign = root.get_node("Campaign")
	var expected := "old_friends" if route == "story" else "south_camp"
	var options: Array = catalog.available("level3")
	var text: String = b.hud._end_tally.text
	check(text.contains("前营接应") and text.contains("故人探路") == (route=="story"), "debrief lists support from actual route")
	check(catalog.selected(b.mission) == "dock_guard", "new Jiangzhou game deployed its only unlocked option")
	check(options.has("south_camp") and options.has("old_friends") == (route == "story"), "actual victory unlocks corresponding options")
	check(b.hud._end_next.visible and not b.hud._end_next.disabled, "next chapter enabled")
	b.hud._end_next.pressed.emit()
	var until_ms := Time.get_ticks_msec() + 120000
	var panel: Node
	while Time.get_ticks_msec() < until_ms:
		await process_frame
		if not is_instance_valid(current_scene): continue
		panel = current_scene.find_child("CampaignBriefing", true, false)
		if is_instance_valid(panel): break
	if not is_instance_valid(panel):
		check(false,"next briefing")
		return
	for i in 6: await RenderingServer.frame_post_draw
	check(panel._level_id == "level3" and panel.sortie_order().choice == expected, "automatic suggestion follows actual victory")
	check(root.gui_get_focus_owner() == panel._launch_btn,"Enter starts immediately")
	check(root.get_texture().get_image().save_png(out_dir+"/briefing.png")==OK,"capture linked briefing")
	for down in [true,false]:
		var e := InputEventKey.new()
		e.keycode = KEY_ENTER
		e.pressed = down
		Input.parse_input_event(e)
		Input.flush_buffered_events()
	until_ms = Time.get_ticks_msec() + 120000
	var battle_script = load("res://scripts/battle.gd")
	var z: Node
	while Time.get_ticks_msec() < until_ms:
		await process_frame
		if is_instance_valid(current_scene) and current_scene.get_script() == battle_script:
			z = current_scene
			break
	if not is_instance_valid(z):
		check(false,"after Enter transition")
		return
	check(z.level.id() == "level3" and catalog.selected(z.mission) == expected, "next chapter deploys selected tactic")
	var opening: String = z.level.intro_lines().front().text
	check(opening.contains("白龙庙") == (route == "story") and opening.contains("宋江") and opening.contains("独龙冈"), "opening recalls only confirmed history")
	var start := Vector2i(40,26) if route == "story" else Vector2i(48,37)
	var units_seen := []
	for unit in z.units:
		if unit.faction != 0 or unit.key not in ["liang_dao","liang_qiang","liang_gong"]: continue
		var cell: Vector2i = z.map.world_to_cell(unit.position)
		check(Rect2i(start,Vector2i(3,2)).has_point(cell) and unit._hold_order_active, "vanguard in position and holding")
		units_seen.append([unit.key, str(cell)])
	check(units_seen.size()==6 and not z.level.inside_open and not z.mission.has_event("zhu_side_breached"), "six troops and no free breach")
	check(campaign.remembered_support("level3").is_empty(), "default launch did not write permanent preference")
	play_metrics.next = {"opening":opening, "available":options, "deployed":catalog.selected(z.mission), "units":units_seen, "level":z.level.id()}
	for i in 3: await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(out_dir+"/deployed.png")==OK,"capture linked deployment")
	await _dispose(z)
