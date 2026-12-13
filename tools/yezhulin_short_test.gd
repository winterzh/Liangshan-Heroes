extends "res://tools/zhujiazhuang_rts_test.gd"
## YF_CASE=north|south|late|force|boundaries|all; YF_VISUAL=1 saves live views.
## Live routes use player orders only. Boundary injections are explicitly labelled.
var cases: Array=[]
var visual := false
var folder := "res://.godot/yezhulin_short"


func _until(predicate: Callable,seconds: float) -> bool:
	var t := 0.0
	while not predicate.call() and t<seconds:
		await _wait(0.1)
		t+=0.1
	return bool(predicate.call())

func _shot(b,name: String,cell: Vector2i) -> void:
	if not visual: return
	b.mission._toggle.button_pressed = true
	b.camera.zoom=Vector2.ONE
	b.center_camera_cell(cell)
	await process_frame
	await RenderingServer.frame_post_draw
	if b.phase==b.Phase.FIGHT:
		check(b.mission._panel.get_global_rect().end.y<=b.hud._bottom_panel.get_global_rect().position.y-6,"objective panel avoids command cards at "+str(root.size))
		check(b.mission._buttons.get_child(-1).get_global_rect().end.y<=b.mission._scroll.get_global_rect().end.y+1,"last short-chapter control is visible at "+str(root.size))
	check(root.get_texture().get_image().save_png(folder+"/"+name+".png")==OK,"saved live "+name)

const GAME_SEED := 5088120

func _engage(b, team: Array, foes: Array) -> void:
	var targets := foes.filter(alive)
	if targets.is_empty() or not alive(team[0]): return
	var here: Vector2 = team[0].position
	targets.sort_custom(func(x,y): return x.position.distance_squared_to(here)<y.position.distance_squared_to(here))
	for u in team:
		if not alive(u) or u._cast_t>0.0: continue
		var target = targets[0]
		var distance: float = u.position.distance_to(target.position)
		var cast := false
		if distance < 134.0 and b.is_visible_world(target.position):
			for i in [3,0,1,2]:
				if not u.slot_ready(i): continue
				b.select_single(u,false)
				b._cast_ability_slot(i)
				if b._ability_armed!="": b._cast_armed_at(b.to_screen(target.position))
				orders+=1
				cast=true
				break
		if not cast and not alive(u._target):
			_click(b,[u],b.map.world_to_cell(target.position),true)


func _march(b, team: Array, cell: Vector2i) -> void:
	var pos: Vector2 = b.map.cell_to_world(cell)
	_click(b,team,cell)
	for i in 60:
		if b.phase==b.Phase.END or team.all(func(u):return alive(u) and u.position.distance_to(pos)<80): return
		await _wait(0.4)
		if i%8==7 and b.phase==b.Phase.FIGHT: _click(b,team,cell)


func _southern_walk(b,team:Array) -> void:
	var l=b.level
	# Put Lu between Lin and the patrollers. Approach on the south side
	# instead of standing in view of the archers on the main road.
	await _march(b,team,Vector2i(22,29))
	for x in [16,9]:
		if b.phase==b.Phase.END: return
		_click(b,[l.lu],Vector2i(x,29),true)
		for i in 34:
			if b.phase==b.Phase.END: return
			var watch:Array=l.bypass_patrol.filter(func(u):return alive(u) and u.position.distance_to(l.lu.position)<148.0)
			if not watch.is_empty():
				_engage(b,[l.lu],watch)
			elif not l.bypass_patrol.any(func(u):return alive(u) and b.map.world_to_cell(u.position).x>=x-2):
				break
			elif i%8==7: _click(b,[l.lu],Vector2i(x,28),true)
			await _wait(0.4)
		if b.phase==b.Phase.END:return
		print("PATROL ",x," ",l.bypass_patrol.size()," left, Lu ",l.lu.hp," Lin ",l.lin_hero.hp)
		await _march(b,team,Vector2i(x,30))
	if b.phase==b.Phase.FIGHT:await _march(b,team,Vector2i(4,28))


func _live(name: String) -> void:
	var b = await _start("",5,GAME_SEED)
	if b == null: return
	var l=b.level
	var at: int = b._run_clock._next_tick
	var start_orders := orders
	var events := {}
	check(l.st==l.STALK and b.selection==[l.lu] and l.lin_prisoner.is_noncombat, "Lu is selected, Lin is still a prisoner")
	check(l.story_contract_version()==4 and b.mission.story_goals.keys()==["stealth_rescue","ambush_cleared","pine_road_open"], "three optional versioned goals")
	check(load("res://scripts/campaign_support.gd").selected(b.mission)=="", "solo rescue never applies campaign support")
	await _shot(b,name+"_start",l.AMBUSH)
	if name=="late":
		await _until(func():return b.phase==b.Phase.END,65.0)
		check(b.phase==b.Phase.END and not l.victory and not l.rescued, "ignoring the danger causes a clear loss")
		cases.append({"route":name,"elapsed_ticks":b._run_clock._next_tick-at,"victory":l.victory})
		await _dispose(b)
		return
	events.first_order=b._run_clock._next_tick-at
	if name=="force":
		_click(b,[l.lu],Vector2i(34,20),true)
	else:
		_click(b,[l.lu],l.FIRST_MOVE_POINT)
		await _until(func():return l.lookback_active or l.st!=l.STALK,18.0)
		check(l.lookback_active and not l.shadow_exposed, "convoy looks back, Lu remains hidden")
		await _until(func():return alive(l.lin_bound) or l.st!=l.STALK,15.0)
		check(alive(l.lin_bound) and not l.shadow_exposed,"wait for the staff")
		await _shot(b,name+"_pine",l.PINE)
		_click(b,[l.lu],l.PINE)
	await _until(func():return l.st==l.RESCUE_FIGHT or b.phase==b.Phase.END,18)
	check(b.mission.has_event("stealth_intercept")== (name!="force") and l.early_engaged==(name=="force"),"interception depends on timing")
	events.rescue=b._run_clock._next_tick-at
	for i in 100:
		if l.rescued or b.phase==b.Phase.END: break
		_engage(b,[l.lu],l.escorts+l.scouts)
		await _wait(0.5)
	if not l.rescued or b.phase==b.Phase.END:
		check(false, name+" live rescue failed")
		await _dispose(b)
		return
	events.escort=b._run_clock._next_tick-at
	var team := [l.lu,l.lin_hero]
	var guard_start: Vector2 = l.escorts[0].position
	check(l.lin_hero.is_hero and not l.lin_hero.is_noncombat and b.selection.has(l.lin_hero), "rescued Lin fights beside Lu")
	check(l.escorts_spared_done and b.mission.has_event("pine_plea") and l.escorts.all(func(g):return g.story_outcome=="subdued" and g.hp>0.0 and g.is_noncombat), "plea prevents a lethal follow-up")
	await _shot(b,name+"_released",b.map.world_to_cell(l.lin_hero.position))
	for actor in team:
		print("ESCORT ",name," ",actor.key," hp=",actor.hp," at=",b.map.world_to_cell(actor.position))
	# Defeat the ambush together before choosing the western approach.
	if name in ["north","south"]:
		for i in 160:
			if b.phase==b.Phase.END or l.ambush_cleared: break
			_engage(b,team,l.ambush_squad)
			await _wait(0.5)
		check(l.ambush_cleared, "clear the forest ambush")
		events.ambush=b._run_clock._next_tick-at
	if name!="north" and b.phase==b.Phase.FIGHT:
		b.select_members(team,false)
		for count in 4:
			if team.all(func(u): return alive(u) and u.stance==u.STANCE_PASSIVE):break
			b._cycle_stance()
			orders+=1
		check(team.all(func(u):return alive(u) and u.stance==u.STANCE_PASSIVE), "avoid re-engaging during escape")
	if name=="north":
		if b.phase!=b.Phase.END:
			check(alive(l.lu_qian) and l.lu_qian.key=="gong_ren" and b.find_unit("lu_qian")==null,"only an unnamed scout leads the checkpoint")
			for i in 140:
				if b.phase==b.Phase.END or l.lu_qian_defeated: break
				_engage(b,team,[l.lu_qian]+l.checkpoint_guards)
				await _wait(0.5)
			check(b.mission.has_event("pine_road_open"),"checkpoint cleared")
	elif name=="south":
		await _southern_walk(b,team)
	else:
		for cell in [Vector2i(31,11),Vector2i(16,11),Vector2i(7,11),Vector2i(4,14)]:
			if b.phase!=b.Phase.END: await _march(b,team,cell)
	if b.phase!=b.Phase.END: await _march(b,team,l.EXIT_W)
	await _until(func():return b.phase==b.Phase.END,4.0)
	events.exit=b._run_clock._next_tick-at
	var survivors:=team.filter(alive).map(func(u):return [u.key,snappedf(u.hp,0.1),str(b.map.world_to_cell(u.position))])
	print("EXIT ",name," ",survivors," phase=",b.phase," elapsed=",b.mission.total_game_seconds)
	var res: Dictionary=b.mission.result_snapshot(l.victory)
	var facts: Array=l.campaign_debrief(b.mission)
	check(b.phase==b.Phase.END and l.victory, name+" wins using actual movement and combat")
	check(res.done_ids.has("stealth_rescue") == (name!="force"),"no stealth on early intervention")
	check(res.done_ids.has("pine_road_open") == (name=="north"),"no gate credit on a bypass")
	check(facts[2].args[0]=={"north":"正路破卡","south":"南林绕行突围","force":"抵达西口"}[name], "actual exit route in report")
	check(l.escorts[0].position.distance_to(guard_start)>96 and not l.escort_killed, "the escorts really travel with Lin")
	cases.append({"route":name,"events_ticks":events,"result":res,"facts":facts,"orders":orders-start_orders,"survivors":survivors,"seconds":b.mission.total_game_seconds})
	print("FOREST ",name, " ", events, " ", res.done_ids, " ", facts)
	await _shot(b,name+"_end",l.EXIT_W)
	await _dispose(b)


func _boundaries() -> void:
	var b=await _start("",5,GAME_SEED)
	if b==null: return
	var l=b.level
	for guard in l.escorts:
		guard.take_damage(99999.0,l.lu,false,true)
		var left: float = guard.hp
		for i in 3: guard.take_damage(99999.0,l.lu,false,true)
		check(guard.story_outcome=="subdued" and left>0.0 and guard.hp==left and not l.escort_killed, "fatal damage and repeated hits spare the escort")
	check(b.mission.report.filter(func(line): return "师兄住手" in line).size()==1, "only one plea")
	for enemy in l.scouts.duplicate():
		if alive(enemy): enemy.take_damage(99999.0,l.lu,false,true)
	await _until(func():return l.rescued,4)
	check(l.rescued,"lethal opener can still lead to a rescue")
	if l.rescued:
		for u in [l.lu,l.lin_hero]: u.position=b.map.cell_to_world(Vector2i(11,28))
		l._follow_escort(b,0.05)
		l.lin_hero.take_damage(99999.0,null,false,true)
		check(b.phase==b.Phase.END and not l.victory,"losing Lin ends escort")
		check(b.mission.has_event("pine_bypass") and l.campaign_debrief(b.mission)[2].args[0]=="绕入南林，未能出林","a failed crossing cannot be called an escape")
	await _dispose(b)


func _run() -> void:
	OS.set_environment("CAMPAIGN_QA","1")
	AudioServer.set_bus_mute(0,true)
	root.get_node("Settings").edge_scroll=false
	visual=OS.get_environment("YF_VISUAL")=="1" and DisplayServer.get_name()!="headless"
	var selected := OS.get_environment("YF_CASE")
	if selected=="": selected="all"
	var flow := root.get_node("ContinueFlow")
	var deadline := Time.get_ticks_msec()+120000
	while not flow.can_launch():
		if flow.phase==flow.Phase.ERROR or Time.get_ticks_msec()>deadline:
			quit(2)
			return
		await process_frame
	if OS.get_environment("YF_OUT")!="": folder=OS.get_environment("YF_OUT")
	else: folder+="/"+selected+("_rendered" if visual else "")
	if visual and OS.get_environment("YF_SIZE")=="1280" and OS.get_environment("YF_OUT")=="": folder+="_1280"
	DirAccess.make_dir_recursive_absolute(folder)
	if visual:
		root.size=Vector2i(1280,720) if OS.get_environment("YF_SIZE")=="1280" else Vector2i(1440,900)
		DisplayServer.window_set_size(root.size)
	Engine.time_scale=4
	for name in ["north","south","late","force"]:
		if selected in ["all",name]: await _live(name)
	if selected in ["all","boundaries"]: await _boundaries()
	FileAccess.open(folder+"/report.json",FileAccess.WRITE).store_string(JSON.stringify({"passed":failures.is_empty(),"checks":checks,"failures":failures,"cases":cases,"scope":"actual player routes; separately labelled injected boundaries, not human fun or performance acceptance"},"\t"))
	print("[yezhulin-short-result] ",checks," checks; failures=",failures)
	quit(0 if failures.is_empty() and checks>0 else 1)
