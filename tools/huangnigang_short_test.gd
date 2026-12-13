extends "res://tools/zhujiazhuang_rts_test.gd"
## HNS_CASE=wine|rear|force|relay|boundaries|all. Live routes use actual player orders.
var cases: Array=[]
var visual:=false
var folder:="res://.godot/huangnigang_short"
var boundaries_done:=false

func until(predicate: Callable, seconds: float) -> bool:
	var t:=0.0
	while not predicate.call() and t<seconds:
		await _wait(0.1); t+=0.1
	return bool(predicate.call())

func action(b,u,key: String,seconds:=35.0) -> bool:
	if not alive(u) or not b.mission.actions.has(key): return false
	var event:="action:%s:%s"%[b.mission.stage_id,key]
	# Carts now exist at entry. A fresh optional care order must really complete;
	# the already-recorded merchant setup event is not evidence of this order.
	if key=="place_dates": event="dates_checked" if b.mission.has_event("place_dates") else "place_dates"
	_action(b,u,key)
	var ok:=await until(func(): return b.mission.has_event(event) or b.phase==b.Phase.END,seconds)
	if not b.mission.has_event(event): print("[hns-action] timeout ",key," stage=",b.mission.stage_id," actor=",u.position," exposure=",b.level.exposure," controls=",b.mission.actions.keys())
	return ok and b.mission.has_event(event)

func shot(b,name: String,cell: Vector2i) -> void:
	if not visual: return
	b.camera.zoom=Vector2.ONE
	b.center_camera_cell(cell)
	await process_frame
	await RenderingServer.frame_post_draw
	if b.phase==b.Phase.FIGHT:
		check(b.mission._panel.get_global_rect().end.y<=b.hud._bottom_panel.get_global_rect().position.y-6,"short chapter task panel avoids command cards")
	check(root.get_texture().get_image().save_png(folder+"/"+name+".png")==OK,"saved "+name)

func _live(name: String, on_relay_loaded := Callable()) -> void:
	var b=await _start("",0,5088120)
	if b==null: return
	Engine.time_scale=4.0
	if name=="relay": print("[hns-relay] active time scale=",Engine.time_scale)
	var l=b.level
	var start_orders:=orders
	var combat: Dictionary={}
	check(l.st==l.MARCH and l.convoy.size()==15 and l.bundles.size()==11 and b.mission.has_event("convoy_entered") and not b._smoke and not b.economy,"complete column still moving to its rest positions, eleven distinct loads")
	check(l.jujube_carts.size()==7 and l.actors.size()==7 and b.mission.has_event("place_dates") and b.find_unit("bai_sheng")==null,"seven merchants and original carts are present before Bai appears")
	var liu=b.find_unit("liu_tang")
	var before: Vector2=liu.position
	var serial: int=liu._order_serial
	b.mission._toggle.button_pressed=true
	var select_button=b.mission.find_level_button("hg_liu_tang")
	if is_instance_valid(select_button): select_button.pressed.emit()
	check(is_instance_valid(select_button) and b.selection==[liu] and before==liu.position and serial==liu._order_serial,"selection shortcut selects without issuing movement")
	await shot(b,name+"_start",l.TOP)
	check(load("res://scripts/campaign_support.gd").selected(b.mission)=="","no support in merchant chapter")
	if name in ["wine","rear"]:
		check(not b.mission.actions.has("place_dates") and not b.mission.actions.has("scout_shade"),"no repeated setup chore")
		check(await until(func(): return l.st==l.INQUIRY,60) and l.convoy.size()==15 and b.mission.has_event("convoy_rested"),"all fifteen convoy members finish real arrival before inquiry")
		check(await until(func(): return b.mission.has_event("yang_inquired"),12),"Yang actually approaches the merchants before they answer")
		check(await action(b,b.find_unit("liu_tang"),"answer_yang"),"Liu answers Yang at the actual inquiry point")
		var bai=b.find_unit("bai_sheng")
		var bai_origin: Vector2=bai.position if is_instance_valid(bai) else Vector2.ZERO
		var arrival_orders:=orders
		check(is_instance_valid(bai) and l.bai_arrival_auto and bai._order_serial==l.bai_arrival_serial,"answer starts one automatic Bai arrival order")
		check(await until(func(): return is_instance_valid(bai) and bai.position.distance_to(bai_origin)>120,15) and l.st==l.ARRIVAL and bai.get_meta("carrying_wine",false),"Bai really carries wine along the road without a player bring-wine order")
		check(await until(func(): return l.st==l.WINE and b.mission.has_event("bai_unloaded"),50) and orders==arrival_orders and not l.bai_arrival_auto and l.bai_unload_t==0.0,"Bai automatically arrives and unloads without new player orders")
		if l.st!=l.WINE:
			cases.append({"route":name,"failed_stage":l.st}); await _dispose(b); return
		_click(b,[b.find_unit("wu_yong")],l.WU_STATION)
		_click(b,[b.find_unit("bai_sheng")],l.BAI_STATION)
		check(await action(b,b.find_unit("liu_tang"),"taste_wine"),"first wine trial uses real Liu movement")
		check(await until(func(): return l._team_ready(b),20),"Wu and Bai can preposition without false suspicion")
		await shot(b,"wine_ready",l.SALE_WINE)
		check(await action(b,b.find_unit("liu_tang"),"distract_yang"),"Liu initiates the actual cooperative distraction")
		check(await until(func(): return l.drug_done or l.force_started,8) and l.drug_done,"three real participants complete one wine handoff")
		check(b.kills==0 and l.convoy.all(func(u): return u.hp>0 and u.story_outcome=="unconscious"),"all fifteen convoy members survive unconscious")
	else:
		# The first 20260909_143823_8b2868e3 driver attacked from the seven
		# scattered cart positions after all guards had gathered and lost. Keep
		# that evidence; this is a different, explicitly coordinated live plan.
		var rally:=Vector2i(27,17)
		var seven: Array=l.actors.duplicate()
		_click(b,seven,rally)
		check(await until(func(): return seven.all(func(u): return alive(u) and u.position.distance_to(b.map.cell_to_world(rally))<=110),18) and not l.force_started,"force route gathers all seven through actual movement before opening the ambush")
		combat["strategy"]="gather_seven_then_attack_entering_column"
		combat["gather_seconds"]=b.mission.total_game_seconds
		combat["guards_entered_at_attack"]=l.convoy.size()
		combat["previous_failed_strategy"]="scattered_merchants_attack_complete_resting_convoy"
		combat["previous_failure_log"]="qa/huangnigang_arrival_20260909/20260909_143823_8b2868e3/huangnigang.log"
		b.center_camera_cell(l.TOP)
		var opening := seven
		if name=="relay":
			var ranked: Array=seven.duplicate()
			ranked.sort_custom(func(a,z): return a.hp<z.hp)
			opening=[ranked[0]]
			combat["strategy"]="one_vanguard_then_actual_survivor_relay"
			combat["vanguard"]=opening[0].key
			_click(b,ranked.slice(1),rally+Vector2i(-5,0))
		b.select_members(opening,false)
		b._issue_order(b.to_screen(l.yang.position),false); orders+=1
		check(await until(func(): return l.force_started,35),"actual player attack starts the force route")
		if not l.force_started:
			cases.append({"route":name,"failed_stage":l.st}); await _dispose(b); return
		if name=="relay":
			await until(func(): return not alive(opening[0]) or b.phase==b.Phase.END,18)
		var t:=0.0
		while b.phase==b.Phase.FIGHT and (l.convoy.size()<15 or l.convoy.any(func(u): return alive(u))) and t<100:
			var guards: Array=l.convoy.filter(func(u): return alive(u))
			var fighters: Array=l.actors.filter(func(u): return alive(u))
			if not guards.is_empty() and not fighters.is_empty():
				b.select_members(fighters,false)
				b._issue_order(b.to_screen(guards[0].position),false); orders+=1
			await _wait(2); t+=2
		check(l.convoy.size()==15 and l.convoy.all(func(u): return u.hp>0 and u.story_outcome=="subdued") and b.phase==b.Phase.FIGHT,"real force combat subdues all fifteen convoy members without killing Yang")
		print("[hns-combat] phase=",b.phase," actors=",l.actors.map(func(u): return [u.key,u.hp,b.map.world_to_cell(u.position)] if is_instance_valid(u) else ["fallen"])," guards=",l.convoy.map(func(u): return [u.key,u.hp,u.story_outcome]))
		combat["actors"]=l.actors.map(func(u): return {"key":u.key,"hp":u.hp,"max_hp":u.max_hp} if is_instance_valid(u) else {"fallen":true})
		combat["guards"]=l.convoy.map(func(u): return {"key":u.key,"hp":u.hp,"outcome":u.story_outcome})
		await shot(b,"force_battle",l.TOP)
	if b.phase==b.Phase.END:
		cases.append({"route":name,"failed_phase":true}); await _dispose(b); return
	if name!="relay" or not on_relay_loaded.is_valid():
		await _play_transport(b,name,start_orders,combat)
		return
	check(not b.mission.actions.has("cargo_group_plan") and not b.mission.actions.has("stage_0"),"cargo needs no planning or staging chores")
	var carriers: Dictionary={}
	var relay_indices: Array=[]
	for index in range(l.Transport.CART_COUNT):
		var owner = b.find_unit(l.Transport.owner(index))
		if alive(owner): carriers[index]=owner
		else: relay_indices.append(index)
	if name=="relay":
		combat["missing_cart_owners"]=relay_indices.map(func(index): return l.Transport.owner(index))
		check(not relay_indices.is_empty(),"relay route loses an original cart owner through actual combat")
	elif not relay_indices.is_empty():
		check(false,"all seven allocated cart owners survive live route"); await _dispose(b); return
	for index in carriers: _action(b,carriers[index],"force_take_%d_0"%index)
	check(await until(func(): return l.empty_cargo.size()==carriers.size() or b.phase==b.Phase.END,45) and l.empty_cargo.size()==carriers.size(),"available original owners physically take their carts")
	if l.empty_cargo.size()!=carriers.size():
		print("[hns-empty] ",l.empty_cargo," actions=",b.mission.actions.keys()); await _dispose(b); return
	for index in carriers: _action(b,carriers[index],"force_load_%d_0"%index)
	check(await until(func(): return l.cargo.size()==carriers.size() or b.phase==b.Phase.END,70) and l.cargo.size()==carriers.size(),"available owners physically load their original carts")
	if l.cargo.size()!=carriers.size():
		print("[hns-cargo] ",l.cargo," actions=",b.mission.actions.keys()); await _dispose(b); return
	var loaded: Array=carriers.values()
	var idle_positions: Array=loaded.map(func(u): return u.position)
	await _wait(1)
	check(range(loaded.size()).all(func(i): return loaded[i].position.distance_to(idle_positions[i])<3),"loaded carriers wait for separate exit orders")
	await shot(b,name+"_cargo",l.TOP)
	for index in carriers: _action(b,carriers[index],"force_deliver_%d_0"%index)
	await _wait(0.5)
	check(loaded.all(func(u): return u._state==u.ST_MOVE),"loaded carriers walk concurrently on player orders")
	var reserves: Array=l.actors.filter(func(u): return alive(u) and not u.has_meta("carrying_tribute") and not u.has_meta("pushing_empty_tribute"))
	if name!="wine" and not reserves.is_empty(): _click(b,reserves,l.GATE_W+Vector2i(-1,0))
	check(await until(func(): return l._delivered_cart_indices(b).size()>=carriers.size() or b.phase==b.Phase.END,90)
		and carriers.keys().all(func(i): return i in l._delivered_cart_indices(b)),"surviving owners finish their original shipments")
	if not relay_indices.is_empty():
		combat["relay_deliveries"]=[]
		for index in relay_indices:
			var candidates: Array=l._transport_candidates(b,index)
			if candidates.is_empty():
				check(false,"an eligible survivor must be free to relay the abandoned cart"); await _dispose(b); return
			var carrier = b.find_unit(candidates[0])
			var original_owner: String=l.Transport.owner(index)
			var attempt: int=l.force_attempts.get(index,0)
			check(alive(carrier) and carrier.key!=original_owner,"a different survivor takes over the original empty cart")
			if not await action(b,carrier,"force_take_%d_%d"%[index,attempt],55) or l.empty_cargo.get(index)!=carrier:
				check(false,"a survivor must walk to and take the empty cart"); await _dispose(b); return
			if not await action(b,carrier,"force_load_%d_%d"%[index,attempt],75) or l.cargo.get(index)!=carrier:
				check(false,"the same survivor must load the original relay cart"); await _dispose(b); return
			if on_relay_loaded.is_valid():
				on_relay_loaded.call(b,index,carrier)
				return
			if not await action(b,carrier,"force_deliver_%d_%d"%[index,attempt],80) or index not in l._delivered_cart_indices(b):
				check(false,"the same survivor must deliver the original relay cart"); await _dispose(b); return
			print("[hns-relay] delivered cart ",index+1," with ",carrier.key," at ",b.mission.total_game_seconds)
			combat.relay_deliveries.append({"cart":index,"loads":l.Transport.weight(index),"original_owner":original_owner,"carrier":carrier.key})
	check(l.st==l.WITHDRAW,"seven physical deliveries unlock final assembly")
	if name=="wine":
		await _rally_after_wine(b)
	else:
		_click(b,l.actors.filter(func(u): return alive(u)),l.GATE_W)
	check(await until(func(): return l.victory or b.phase==b.Phase.END,25) and l.victory,"a separate player order assembles all companions at the west exit")
	print("[hns-exit] ",name," ",l.actors.map(func(u): return [u.key,u.hp,b.map.world_to_cell(u.position),u._state] if is_instance_valid(u) else ["fallen"])," phase=",b.phase," stage=",l.st)
	var result: Dictionary=b.mission.result_snapshot(l.victory)
	check(l.delivered==11 and l._delivered_cart_indices(b).size()==7 and l.cargo.is_empty() and l.empty_cargo.is_empty(),"all eleven loads delivered in the original seven carts exactly once")
	if name=="wine": check(result.story_complete,"wine route earns all four optional story goals")
	else: check(not result.story_complete and b.mission.has_event("huangnigang_all_safe")==l.actors.all(func(u): return alive(u)),"force route credits actual survivors without inventing wine or all-safe goals")
	await shot(b,name+"_result",l.GATE_W)
	cases.append({"route":name,"orders":orders-start_orders,"seconds":b.mission.total_game_seconds,"result":result,"events":b.mission.events.keys(),"alive":l.actors.filter(func(u): return alive(u)).size(),"combat":combat})
	await _dispose(b)

func _play_transport(b,name:String,start_orders:int,combat:Dictionary) -> void:
	var l=b.level
	var bai=b.find_unit("bai_sheng")
	var parallel_peak:=0
	var first_delivery:=-1.0
	if name in ["wine","rear"]:
		check(l.auto_haul and l.drug_done, "wine win starts parallel loading on its own")
	else:
		await _wait(0.4)
		var start=b.mission.find_level_button(l.AUTO_HAUL_BTN)
		b.mission._toggle.button_pressed=true
		if is_instance_valid(start):
			start.pressed.emit()
			orders+=1
		check(l.auto_haul and l.force_started and not l.drug_done,"activate parallel loading after the assault")
	var rear_sent := false
	var rear_returned := false
	var rejoined := false
	var covering: Array=[bai]
	var attacked:=false
	var wake:=-1.0
	var moved_carts:={}
	var last_done:=0
	for i in 720:
		if b.phase==b.Phase.END: break
		if l.wake_triggered and wake<0: wake=b.mission.total_game_seconds
		var loaded:=0
		for index in l.cargo:
			var u=l.cargo[index]
			if alive(u):
				moved_carts[index]=u.key
				if u._state==u.ST_MOVE: loaded+=1
		parallel_peak=maxi(loaded,parallel_peak)
		if l.delivered>0 and first_delivery<0: first_delivery=b.mission.total_game_seconds
		if l.delivered<last_done or l.delivered>11:
			check(false,"invalid delivered weight")
			break
		last_done=l.delivered
		if name=="rear" and alive(bai) and not rear_sent and not l.wake_triggered:
			_click(b,[bai],b.map.world_to_cell(l.yang.position)+Vector2i(-2,0))
			if bai.position.distance_to(l.yang.position)<90:
				b.select_single(bai,false)
				b._order_hold_position()
				rear_sent=true
		if name=="rear" and not rejoined and l.delivered==11:
			for role in ["chao_gai","liu_tang","ruan_xiaoer"]:
				var helper=b.find_unit(role)
				if alive(helper): covering.append(helper)
			_click(b,covering.filter(alive),Vector2i(21,21))
			rejoined=true
			combat["rejoined_at"]=b.mission.total_game_seconds
			print("REAR column returned ",covering.size()," ",l.wake_left)
		if name=="rear" and rejoined and not l.wake_triggered:
			for u in covering:
				if alive(u) and not u._hold_order_active and u.position.distance_to(b.map.cell_to_world(Vector2i(21,21)))<96:
					b.select_single(u,false)
					b._order_hold_position()
					orders+=1
		if name=="rear" and l.wake_triggered and not rear_returned:
			var allies:Array=covering.filter(alive)
			if b.mission.has_event("huangnigang_convoy_hurt"):
				if not allies.is_empty(): _click(b,allies,l.GATE_W)
				rear_returned=true
				combat["fall_back_at"]=b.mission.total_game_seconds
			elif not allies.is_empty() and not attacked:
				_click(b,allies,b.map.world_to_cell(l.yang.position),true)
				attacked=true
				print("REAR wake ",l.yang.story_outcome," active=",allies.size())
		if i%80==0: print("CONVOY ",name," t=",b.mission.total_game_seconds," cargo=",l.cargo.keys()," empty=",l.empty_cargo.keys()," weight=",l.delivered," wake=",l.wake_left)
		await _wait(0.25)
	check(l.victory and b.phase==b.Phase.END,name+" gets through with actual transport")
	check(l.delivered==11 and l._delivered_cart_indices(b).size()==7 and l.cargo.is_empty() and l.empty_cargo.is_empty(), "seven carts and eleven loads exactly once")
	check(parallel_peak>=2, "at least two carts physically moving at once")
	var res: Dictionary=b.mission.result_snapshot(l.victory)
	var debrief: Array=l.campaign_debrief(b.mission)
	check(res.done_ids.has("wine_scheme")== (name in ["wine","rear"]), "wine independent of bloodshed")
	check(res.done_ids.has("no_bloodshed")== (name=="wine"), "bloodshed depends on actual damage")
	if name=="rear": check(rear_sent and rejoined and rear_returned and l.wake_triggered and b.mission.has_event("huangnigang_convoy_hurt"),"rear guard makes contact after the draught wears off")
	if name in ["force","relay"]: check(debrief[0].args[0]=="破局强夺","no false success in report")
	if name=="relay": check(moved_carts.keys().any(func(index):return moved_carts[index]!=l.Transport.owner(index)), "a surviving merchant pushes a missing owner's cart")
	await shot(b,name+"_end",l.GATE_W)
	cases.append({"route":name,"orders":orders-start_orders,"seconds":b.mission.total_game_seconds,"result":res,"events":b.mission.events.keys(),"alive":l.actors.filter(func(u): return alive(u)).size(),"combat":combat, "moved":moved_carts,"peak":parallel_peak,"first_delivery":first_delivery,"wake":wake,"debrief":debrief})
	await _dispose(b)


func _rally_after_wine(b) -> void:
	var l=b.level
	var bai=b.find_unit("bai_sheng")
	var exit_point: Vector2=b.map.cell_to_world(l.GATE_W)
	var waiting: Array=l._living_companions().filter(func(u): return not l._at_withdrawal(u,exit_point))
	var ready: Array=l._living_companions().filter(func(u): return l._at_withdrawal(u,exit_point))
	check(waiting.has(bai) and not ready.is_empty(),"the original Bai is still behind while the carts and some companions reach the exit")
	if waiting.is_empty() or ready.is_empty(): return
	_click(b,ready,l.GATE_W)
	await _wait(1.6)
	check(b.phase==b.Phase.FIGHT and not l.depart_requested and not l.victory,
		"ordinary right-click at the exit never orders early departure")
	var waiting_button: Button
	for button in b.mission._buttons.get_children():
		if button.get_meta(b.mission.PRESENTATION_META,{}).get("button_id","")=="hg_waiting":
			waiting_button=button
			break
	check(waiting_button!=null,"the mission offers a selector for companions who have yet to arrive")
	if waiting_button==null: return
	waiting=l._living_companions().filter(func(u): return not l._at_withdrawal(u,exit_point))
	var serials: Array=waiting.map(func(u): return u._order_serial)
	waiting_button.pressed.emit()
	check(b.selection.size()==waiting.size() and waiting.all(func(u): return u in b.selection)
		and waiting.map(func(u): return u._order_serial)==serials,
		"selecting the missing companions leaves all orders alone")
	b.minimap_order(exit_point,false)
	orders+=1

func _complete_convoy_fixture(b) -> void:
	# Explicit frozen boundary fixture only. This bypasses entry timing and is
	# never used by either live completion route or the arrival observation test.
	var l=b.level
	while l.convoy.size()<15:
		var before: int=l.convoy.size()
		l._spawn_next_convoy_member(b)
		if l.convoy.size()==before:
			check(false,"boundary fixture can create the remaining finite convoy")
			break
	for u in l.convoy: u.set_physics_process(false)
	check(l.convoy.size()==15,"boundary fixture explicitly contains all fifteen original convoy roles")

func _wine_fixture():
	var b=await _start("",0)
	b.set_process(false); b.set_physics_process(false)
	for u in b.units: u.set_physics_process(false)
	var l=b.level
	_complete_convoy_fixture(b)
	# Explicitly inject the completed arrival layout, not the entry gate layout.
	# Missing-partner tests use the far gate as safe absence; leaving loads there
	# would instead exercise the unrelated suspicious-cargo-approach fallback.
	for i in range(l.convoy.size()):
		l.convoy[i].position=b.map.cell_to_world(l._convoy_rest_cell(i))
		l.convoy[i].order_stop() # Explicit fixture: arrival has already ended.
	for i in range(l.bundles.size()):
		l.bundles[i].position=b.map.cell_to_world(l.TOP+Vector2i(i,0))
	l._place_jujube_carts(b)
	b.mission.mark("place_dates","explicit boundary fixture")
	b.mission.mark("merchant_identity_confirmed","explicit boundary fixture")
	var bai=l._ensure_bai_short(b,true)
	bai.set_physics_process(false)
	l.st=l.WINE; l.clean_trial=true
	b.mission.mark("bring_wine","explicit boundary fixture")
	l._begin_team_setup(b,false)
	b.find_unit("liu_tang").position=b.map.cell_to_world(l.DISTRACT)
	b.find_unit("wu_yong").position=b.map.cell_to_world(l.WU_STATION)
	bai.position=b.map.cell_to_world(l.BAI_STATION)
	l.yang.position=b.map.cell_to_world(Vector2i(28,21))
	return b

func _start_fixture_distraction(b) -> void:
	_action(b,b.find_unit("liu_tang"),"distract_yang")
	b.mission.tick(1.0)

func _check_cargo_marker_numbers(b,label: String) -> void:
	var rows: Array=[]
	var seen: Dictionary={}
	var ordered:=true
	var unique:=true
	var index:=0
	for action_id in b.mission.actions:
		index+=1
		var item: Dictionary=b.mission.actions[action_id]
		if not is_instance_valid(item.marker):
			ordered=false; unique=false
			continue
		var number: int=item.marker.number
		ordered=ordered and number==index
		unique=unique and not seen.has(number)
		seen[number]=true
		rows.append({"action_id":action_id,"number":number,"done":item.done})
	print("[hns-marker-fixture] ",label," ",rows)
	check(ordered and unique and seen.size()==b.mission.actions.size(),label+": all retained action markers have unique consecutive numbers in action order")

func _boundaries() -> void:
	var b=await _start("",0,5088120)
	if b==null:return
	var l=b.level
	var art=root.get_node("Art")
	var replacement=art.campaign_object_texture(l.TRIBUTE_ART)
	check(replacement!=null and l.bundles.size()==11 and l.bundles.all(func(u): return not u.has_meta("campaign_environment_route") and u.setup_def.campaign_object==l.TRIBUTE_ART and art.unit_texture(u.key,u.art_variant)==replacement),"eleven original loads use the correct art")
	check(l.actors.size()==7 and l.actors.all(func(u):return u._campaign_carried_texture("tribute_load")==replacement),"seven pushers use the same carried prop")
	var carts: Array=l.jujube_carts.duplicate()
	l._place_jujube_carts(b)
	check(carts.size()==7 and carts==l.jujube_carts, "repeated setup creates no additional carts")
	var witness=b.find_unit("chao_gai")
	var here:Vector2=witness.position
	var toward:Vector2=l._watch_direction(b)
	l.suspicious_keys.assign([witness.key])
	witness.position=l.yang.position+toward*135.0
	check(l._in_yang_view(b),"inside the visible cone")
	witness.position=l.yang.position-toward*135.0
	check(not l._in_yang_view(b),"less risk behind Yang")
	witness.position=l.yang.position-toward*50.0
	check(l._in_yang_view(b),"close circle works in both directions")
	witness.position=l.yang.position+toward*190.0
	check(not l._in_yang_view(b),"outside the drawn range")
	witness.position=here
	l.suspicious_keys.clear()
	l._begin_force_route(b,"boundary",true)
	var first=b.find_unit("chao_gai")
	var second=b.find_unit("wu_yong")
	var third=b.find_unit("liu_tang")
	var other=b.find_unit("gongsun_sheng")
	var original=l.bundles[0]
	check(l._claim_empty_cart(b,2,other) and l._complete_load_cart(b,2,other), "separate loaded cart in motion")
	check(l._claim_empty_cart(b,0,first) and not l._claim_empty_cart(b,0,second), "one pusher at a time")
	check(not l._complete_load_cart(b,0,second),"only actual pusher can load cart")
	first.take_damage(1e6,null,false,true)
	check(first.story_outcome=="retreated" and not first.visible and not l.empty_cargo.has(0) and not first.has_meta("pushing_empty_tribute"),"empty cart released on injury")
	check(l._claim_empty_cart(b,0,second) and l._complete_load_cart(b,0,second) and not l._complete_load_cart(b,0,second),"replacement takes and loads exactly once")
	check(not b.units.has(original) and not original.visible and not b.units.has(l.bundles[7]),"both bundles stowed for the same cart")
	second.take_damage(1e6,null,false,true)
	check(second.story_outcome=="retreated" and not second.visible and not second.has_meta("carrying_tribute"),"loaded cart released on injury")
	check(l.delivered==0 and b.units.has(original) and original.visible and l.cargo_ready[0] and l.cargo.get(2)==other, "load returns to the map, other cart still in transit")
	check(not l._complete_deliver_cart(b,0,second) and l._claim_loaded_relay(b,0,third), "injured owner cannot deliver, third merchant can take over")
	third.position=b.map.cell_to_world(l._cart_destination(0))
	check(l._complete_deliver_cart(b,0,third) and not l._complete_deliver_cart(b,0,third), "duplicate delivery callback ignored")
	check(l.delivered==2 and l._delivered_cart_indices(b)==[0] and l.bundles[0]==original and not l._claim_loaded_relay(b,0,other),"one original cart, two of eleven loads, no second award")
	check(not b.mission.has_event("huangnigang_all_safe") and b.mission.has_event("huangnigang_actor_lost"),"retreat disqualifies full evacuation")
	l.bundles[3].take_damage(1e6,null,false,true)
	check(b.phase==b.Phase.END and not l.victory,"destroyed tribute makes full delivery impossible")
	await _dispose(b)
	b=await _wine_fixture(); l=b.level
	var liu=b.find_unit("liu_tang")
	var wu=b.find_unit("wu_yong")
	var bai=b.find_unit("bai_sheng")
	check(bai._campaign_carried_texture("tribute_load")==replacement,"late-arriving Bai uses the same new carried prop")
	_start_fixture_distraction(b)
	check(l.wine_step=="cooperate","real distraction command starts the frozen cooperation fixture")
	wu.position=b.map.cell_to_world(l.GATE_E)
	l.process(b,2)
	check(not l.drug_done and l.team_t==0 and is_equal_approx(l.attention_left,23.0),"missing partner prevents wine completion and time still runs")
	b.select_single(liu,false); b._order_stop()
	l.process(b,0)
	check(l.wine_step=="attention" and l.clean_trial and not l.drug_done,"actual stop cancels distraction without making the player repeat good wine")
	_start_fixture_distraction(b)
	var before_clock: float=l.rest_t
	check(l.wine_step=="cooperate" and is_equal_approx(l.attention_left,25.0),"fresh distraction receives the 25 second window")
	l.process(b,24.9)
	check(l.wine_step=="cooperate" and l.attention_left>0 and not l.drug_done,"missing partner holds the window open until expiry")
	l.process(b,0.2)
	check(l.wine_step=="attention" and l.clean_trial and l.rest_t>=before_clock+25,"expired cooperation window does not refill the total rest clock")
	wu.position=b.map.cell_to_world(l.WU_STATION)
	_start_fixture_distraction(b)
	l.process(b,1)
	check(l.team_t>0 and not l.drug_done, "returning partner starts a new incomplete handoff")
	wu.position=b.map.cell_to_world(l.GATE_E)
	l.process(b,0.1)
	check(l.team_t==0 and not l.drug_done,"partner departure resets incomplete handoff progress")
	wu.position=b.map.cell_to_world(l.WU_STATION)
	l.process(b,3.1)
	check(l.drug_done and l.convoy.size()==15 and l.convoy.all(func(u): return u.hp>0 and u.story_outcome=="unconscious"),"retry with all three present completes the same nonlethal convoy")
	await _dispose(b)
	boundaries_done=true


func _run() -> void:
	OS.set_environment("CAMPAIGN_QA","1")
	AudioServer.set_bus_mute(0,true)
	root.get_node("Settings").edge_scroll=false
	var flow := root.get_node("ContinueFlow")
	var deadline := Time.get_ticks_msec()+120000
	while not flow.can_launch():
		if flow.phase==flow.Phase.ERROR or Time.get_ticks_msec()>=deadline:
			quit(2)
			return
		await process_frame
	Engine.time_scale=4
	var selected:=OS.get_environment("HNS_CASE")
	if selected=="": selected="all"
	visual=OS.get_environment("HNS_VISUAL")=="1" and DisplayServer.get_name()!="headless"
	var custom_folder := OS.get_environment("HNS_OUT")
	if custom_folder.is_empty(): folder+="/"+selected+("_rendered" if visual else "")
	else: folder=custom_folder
	if visual:
		root.size=Vector2i(1280,720) if OS.get_environment("HNS_SIZE")=="1280" else Vector2i(1440,900)
		DisplayServer.window_set_size(root.size)
		if root.size.x==1280: folder+="_1280"
	DirAccess.make_dir_recursive_absolute(folder)
	for name in ["wine","rear","force","relay"]:
		if selected==name or (selected=="all" and name!="relay"): await _live(name)
	if selected=="boundaries": await _boundaries()
	var expected:=3 if selected=="all" else (0 if selected=="boundaries" else 1)
	var boundary_ok:=boundaries_done if selected=="boundaries" else true
	var passed:=selected in ["all","wine","rear","force","relay","boundaries"] and failures.is_empty() and boundary_ok and cases.size()==expected and cases.all(func(row): return row.has("result") and row.result.core_cleared)
	FileAccess.open(folder+"/report.json",FileAccess.WRITE).store_string(JSON.stringify({"checks":checks,"passed":passed,"failures":failures,"cases":cases,"boundaries_done":boundaries_done},"\t"))
	print("[hns-result] ",checks," checks, failures=",failures)
	quit(0 if passed else 1)
