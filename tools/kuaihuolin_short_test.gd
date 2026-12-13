extends "res://tools/zhujiazhuang_rts_test.gd"
## KH_CASE=wine|direct|steady|trade|standing|all. Real routes never inject stats,
## positions, events or skill effects. Frozen boundary fixtures are separate.
var cases: Array=[]
var folder:="res://.godot/kuaihuolin_short"
var visual:=false
var cast_counts:={}
var charge_travel:=0.0
var min_hp:=INF
var execution_speed:=4.0

func _until(predicate: Callable,seconds: float) -> bool:
	var t:=0.0
	while not predicate.call() and t<seconds:
		await _wait(0.1); t+=0.1
	return bool(predicate.call())

func _move(b,u,p: Vector2) -> void:
	b.select_single(u,false); b.minimap_order(p,false); orders+=1

func _attack(b) -> void:
	b.select_single(b.level.wu,false)
	b._issue_order(b.to_screen(b.level.menshen.position),false)
	orders+=1

func _cast(b,slot: int) -> bool:
	var u=b.level.wu
	if not alive(u) or not u.slot_ready(slot) or u._cast_t>0: return false
	b.select_single(u,false); b._cast_ability_slot(slot)
	# The spell settles after the actor wind-up expires. Sending the next
	# movement at the zero-timer frame would cancel a still-pending cast.
	for frame in 120:
		if b.phase==b.Phase.END or not alive(u):return false
		if not b.is_cast_pending(u,slot) and u._cast_t<=0:break
		await process_frame
	if float(u.ability_slots[slot].cd_t)>0.0:
		cast_counts[slot]=int(cast_counts.get(slot,0))+1
		orders+=1
		return true
	return false

func _action_done(b,u,key: String,seconds:=55.0) -> bool:
	if not b.mission.actions.has(key): return false
	var event:="action:%s:%s"%[b.mission.stage_id,key]
	_action(b,u,key)
	var ok:=await _until(func(): return b.mission.has_event(event) or b.phase==b.Phase.END,seconds)
	if not b.mission.has_event(event): print("[kh-action-timeout] ",key," ",u.position," ",u._state," ",b.mission.active_action_id)
	return ok and b.mission.has_event(event)

func _shot(b,name: String) -> void:
	if not visual: return
	b.center_camera_cell(b.map.world_to_cell(b.level.wu.position))
	b.camera.zoom=Vector2.ONE*1.25
	await process_frame; await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(folder+"/"+name+".png")==OK,"saved live "+name)

func _live(name: String, on_counter_open := Callable()) -> void:
	var b=await _start("",6,5088120)
	if b==null: return
	var l=b.level
	orders=0; cast_counts={}; charge_travel=0; min_hp=l.wu.hp
	check(l.story_contract_version()==2 and not b._smoke and not b.economy,name+" starts current player-controlled short chapter")
	check(l.wu.max_hp==460 and l.menshen.max_hp==760 and l.shi.is_noncombat,name+" retains authored duel stats and vulnerable noncombat companion")
	check(b.mission.actions.has("drink_3") and b.mission.actions.has("provoke") and not b.mission.actions.has("practice_step"),"no extra drill gate")
	check(load("res://scripts/campaign_support.gd").selected(b.mission)=="","no starting support")
	if name in ["wine","steady"]:
		var sequence: Array = [0,1,2,3] if name=="wine" else [2,0,1,3]
		for i in sequence:
			check(await _action_done(b,l.wu,"drink_%d"%i),"walk to tavern and drink "+str(i))
		check(l.drunk==4 and l.wine_stance==("agile" if name=="wine" else "guard"), "the last full cup preserves just the selected stance")
		await _shot(b,name+"_road")
		check(await _action_done(b,l.wu,"provoke"),"explicit provocation")
	else:
		_move(b,l.wu,b.map.cell_to_world(l.KUAIHUO+Vector2i(-6,0)))
		check(await _until(func():return l.wu.position.distance_to(l.menshen.position)<280,50),name+" approaches the shop")
		if l.st==l.ROAD: _attack(b)
	check(await _until(func(): return l.st!=l.ROAD or b.phase==b.Phase.END,18.0), "enter tavern or encounter")
	for i in 250:
		if l.st!=l.STEP_DRILL or b.phase==b.Phase.END: break
		var nearby: Array=l.thugs.filter(func(u):return alive(u) and u.position.distance_to(l.wu.position)<77)
		if not nearby.is_empty():
			await _cast(b,0)
			await _cast(b,2)
		if l.thugs.any(alive) and not alive(l.wu._target):
			_click(b,[l.wu],b.map.world_to_cell(l.thugs.filter(alive).front().position),true)
		if l.wu.hp<l.wu.max_hp-65: await _cast(b,3)
		await _wait(0.15)
	check(l.st==l.SHOWDOWN, "start duel by real orders")
	if l.st!=l.SHOWDOWN:
		await _dispose(b)
		return
	await _duel(b,name,on_counter_open)

func _duel(b, name: String, on_counter_open := Callable()) -> void:
	var l=b.level
	var t:=0.0
	var seen_special:=-1
	var attack_wait:=0.0
	var previous: Vector2=l.menshen.position
	var evade:=name not in ["standing","trade"]
	cast_counts.clear() # count only the duel, excluding the tavern brawl
	var screenshots:={}
	while l.st==l.SHOWDOWN and b.phase!=b.Phase.END and t<240:
		if evade and l.wu.hp<l.wu.max_hp-60 and l.shi_cheer_cd<=0.0:
			var cheer=b.mission.find_level_button(l.SHI_CHEER_BUTTON)
			if is_instance_valid(cheer) and not cheer.disabled:
				b.mission._toggle.button_pressed=true
				cheer.pressed.emit()
				orders+=1
		if l.charge_running: charge_travel+=previous.distance_to(l.menshen.position)
		previous=l.menshen.position
		min_hp=minf(min_hp,l.wu.hp)
		if on_counter_open.is_valid():
			var window: Dictionary = l.counter_window_state(b)
			if not window.is_empty() and window.footwork and window.in_range and l.wu.slot_ready(2) and l.wu._cast_t <= 0:
				on_counter_open.call(b)
				return
		if evade and l.fist_windup>0 and seen_special!=l.special_index:
			seen_special=l.special_index
			if not screenshots.has(l.special_kind):
				screenshots[l.special_kind]=true
				await _shot(b,name+"_"+l.special_kind+"_tell")
			# Continue along the side chosen by the actual step, away from
			# the locked fist or charge line, never back through the marker.
			var stepped:bool=await _cast(b,1)
			var axis:Vector2=l.rush_from.direction_to(l.rush_end)
			var delta:Vector2=l.wu.position-l.fist_at
			var direction:Vector2=axis.orthogonal()
			if l.special_kind=="heavy" and delta.length()>8:
				direction=delta.normalized()
			elif direction.dot(delta)<0:
				direction=-direction
			var distance:float=150.0 if l.special_kind=="rush" else 118.0
			var destination:Vector2=l.fist_at+direction*distance
			if not b.map._segment_open(l.wu.position,destination,"land"): destination=l.fist_at-direction*distance
			print("TELL ",name," ",l.special_kind," #",l.special_index," time=",l.fist_windup," step=",stepped," travel=",l.step_travel)
			_move(b,l.wu,destination)
		elif l.fist_windup<=0 and not l.charge_running:
			if l.exposed_left>0 and evade:
				if l.wu.position.distance_to(l.menshen.position)<=82:
					if name!="steady" and not l._signature_footwork_ready() and l.wu.slot_ready(1) and l.exposed_left>1.1:
						await _cast(b,1)
					if l.wu.position.distance_to(l.menshen.position)>88:
						_move(b,l.wu,l.menshen.position+l.menshen.position.direction_to(l.wu.position)*42)
					else:
						await _cast(b,0 if name=="steady" else 2)
					if not screenshots.has("counter") and b.mission.has_event("mengzhou_signature"):
						screenshots.counter=true; await _shot(b,name+"_counter")
				elif l.wu._state!=l.wu.ST_MOVE or l.wu._path.is_empty() or l.wu._path[-1].distance_to(l.menshen.position)>85:
					_move(b,l.wu,l.menshen.position+l.menshen.position.direction_to(l.wu.position)*42)
			else:
				if name!="standing" and (name=="trade" or l.fist_cd>1.0) and l.wu.hp<l.wu.max_hp-60: await _cast(b,3)
				if name!="standing" and (l.fist_cd>1.0 or name=="trade") and l.wu.position.distance_to(l.menshen.position)<80:
					await _cast(b,0)
					if name=="trade": await _cast(b,2)
				if attack_wait<=0:
					_attack(b); attack_wait=0.7
		await _wait(0.05); t+=0.05; attack_wait-=0.05
	var standing_loss: bool=name=="standing" and not alive(l.wu) and b.phase==b.Phase.END and not l.victory
	check(standing_loss if name=="standing" else (l.st==l.RETURN_SHOP and l.menshen.story_outcome=="subdued"),name+" reaches the expected real outcome")
	if name=="standing":check(cast_counts.is_empty(),"attack only, no skills or recovery")
	if name=="trade":check(cast_counts.get(3,0)>0 and cast_counts.get(2,0)>0,"trade uses skills and healing but no step")
	if evade:
		check(l.heavy_dodges>0 and l.rush_dodges>0,name+" actually avoids both distinct specials")
		check(charge_travel>100,name+" boss visibly travels through an actual charge")
		check(l.counter_hits>0 and b.mission.has_event("mengzhou_signature")== (name!="steady"),name+" only a valid step/kick chain earns signature")
	else:
		check(not b.mission.has_event("mengzhou_signature"),"standing attacks cannot counterfeit footwork credit")
		check(l.drunk==0 and l.heavy_dodges==0 and l.rush_dodges==0 and l.counter_hits==0,name+" used no sidestep or counter")
	if l.st==l.RETURN_SHOP:
		await _shot(b,name+"_subdued")
		check(l.victory and b.mission.has_event("terms") and b.mission.has_event("restore_shop"), "concession and restoration on the spot, no trip for Shi En")
		check(not b.mission.actions.has("terms") and not b.mission.actions.has("restore_shop"),"no extra actions")
	elif standing_loss:
		check(not b.mission.has_event("terms"),"defeated standing control cannot speak terms")
		check(not b.mission.has_event("restore_shop"),"defeated standing control cannot restore the shop")
	check(b.phase==b.Phase.END and (l.victory or standing_loss),name+" explicitly ends without a timeout or fabricated result")
	var result: Dictionary=b.mission.result_snapshot(l.victory)
	if name=="wine": check(result.story_complete,"wine route earns all four optional story goals")
	else: check(not result.story_complete,"direct route does not invent optional wine/provocation credit")
	var row:={"route":name,"game_seconds":b.mission.total_game_seconds,"orders":orders,"casts":cast_counts,"drinks":l.drunk,"min_hp":min_hp,"final_hp":maxf(l.wu.hp,0.0) if is_instance_valid(l.wu) else 0.0,"heavy_dodges":l.heavy_dodges,"rush_dodges":l.rush_dodges,"charge_travel":charge_travel,"counter_hits":l.counter_hits,"victory":l.victory,"events":b.mission.events.keys(),"result":result}
	cases.append(row); print("[kh-live] ",JSON.stringify(row))
	await _dispose(b)

func _run() -> void:
	OS.set_environment("CAMPAIGN_QA","1")
	AudioServer.set_bus_mute(0,true)
	root.get_node("Settings").edge_scroll=false
	var flow := root.get_node("ContinueFlow")
	var deadline := Time.get_ticks_msec()+120000
	while not flow.can_launch():
		if flow.phase==flow.Phase.ERROR or Time.get_ticks_msec()>deadline:
			quit(2)
			return
		await process_frame
	var selected:=OS.get_environment("KH_CASE")
	if selected=="": selected="all"
	visual=OS.get_environment("KH_VISUAL")=="1" and DisplayServer.get_name()!="headless"
	if OS.get_environment("KH_OUT")!="": folder=OS.get_environment("KH_OUT")
	else: folder+="/"+selected+("_rendered" if visual else "")
	DirAccess.make_dir_recursive_absolute(folder)
	if visual:
		root.size=Vector2i(1440,900); DisplayServer.window_set_size(root.size)
	if not OS.get_environment("KH_SPEED").is_empty(): execution_speed=clampf(float(OS.get_environment("KH_SPEED")),1,4)
	Engine.time_scale=execution_speed
	for name in ["wine","steady","direct","trade","standing"]:
		if selected in ["all",name]: await _live(name)
	if selected=="all": await _combo_boundaries()
	var passed := failures.is_empty() and cases.size()==(5 if selected=="all" else 1)
	FileAccess.open(folder+"/report.json",FileAccess.WRITE).store_string(JSON.stringify({"passed":passed,"checks":checks,"failures":failures,"time_scale":execution_speed,"cases":cases,"scope":"Real commands and actual combat; not human pacing, fun or performance acceptance."},"\t"))
	print("[kuaihuolin-short] ",checks," checks; failures=",failures)
	quit(0 if passed else 1)


func _combo_boundaries() -> void:
	var b=await _start("",6,5088120)
	if b==null: return
	var l=b.level
	l._open_showdown(b,false)
	l.special_index=3
	l.opening_serial=3
	l.wu.position=l.menshen.position+Vector2(40,0)
	l.on_ability(b,l.wu,"mengzhou_step",Vector2.ZERO)
	l.on_ability(b,l.wu,"mengzhou_kick",Vector2.ZERO)
	check(not b.mission.has_event("mengzhou_signature") and l.step_serial==-1,"early kick invalidates step")
	l.exposed_left=2.0
	l.on_ability(b,l.wu,"mengzhou_step",Vector2.ZERO)
	check(not b.mission.has_event("mengzhou_signature"),"step alone never earns credit")
	l.wu.position=l.menshen.position+Vector2(256,0)
	l.on_ability(b,l.wu,"mengzhou_kick",Vector2.ZERO)
	check(not b.mission.has_event("mengzhou_signature") and l.step_serial==-1,"out-of-reach kick invalidates step")
	await _dispose(b)
