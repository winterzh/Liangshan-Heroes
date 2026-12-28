extends RefCounted
## The file is a data graph. Engine objects and runtime paths never cross the boundary.
## Instantiate only known unit types, level-owned effect classes, and the mission's controls.
const REF:="@ls3d"
const FieldNotes=preload("res://chronicle/archive/field_notes.gd")
const BATTLE_FIELDS:="""next_item_uid next_entity_id ai_friendly _autocam_enabled _autocam_active _autocam_dwell
_autocam_target_pos _autocam_target_zoom _autocam_focus _autocam_review_idx _autocam_review_unit
_ai_spawn_serial _ai_tick_frame _eco_t _eco_last_wood _eco_wood_stall _eco_trap_cd _eco_trap_lane
_sep_phase _stealth_acc _ecast_acc selection kills hero_kills track_hero_combat_stats hero_combat_stats
hero_progress hero_item_progress lit_cells gold wood pop_cap current_age faction_res faction_gather_mult
_tech_done tech_atk tech_hp hero_tech_atk hero_tech_hp tech_gather _vision _sight_now _reveal_t _fog_t
_ground_dots _hua_snipe_dots _lin_duels _chrono_zones _orbit_zones _meteor_zones _gong_lines
_ice_walls _wards _ward_serial _fire_trails _bolts _walk_casts _channels _pending_casts
_pending_item_casts _walk_item_casts _worker_cat _hall_page _traps _active _inspect_unit
_alert_t _alert_pos _idle_i _groups _hero_roster_keys _camera_locs run_seed time_played props
effect_clock _mission_order_token_seq"""
# 0.5 存档没有指令预览，缺省时按未瞄准恢复。
const AIM_FIELDS:="""_ability_armed _ability_caster _ability_slot _item_armed _item_caster
_item_slot _build_armed _trap_armed _amove_armed _patrol_armed _repair_armed _garrison_armed _field_order_armed"""
const MISSION_FIELDS:="""stage_id stage_title objective core_goal story_goals story_contract_version elapsed
events report actions active_action_id _actor _progress _retry _generation _expanded
_feedback_text _feedback_active _feedback_left stage_metrics total_game_seconds _stage_commands
_stage_repaths _stage_interruptions _metrics_closed _campaign_configured _story_miss_notified"""
## Blocked routes participate in an eight-query budget. Losing the cache on
## restore would change which soldier can acquire a gate on the next step.
## Older files do not store these optional transient route decisions.
const ROUTES := "_camera_poses _eco_lane_cache_bucket _eco_lane_cache _last_hb _blocker_cache _blocker_cache_revision _blocker_query_budget"
const SAVE_FIELDS := BATTLE_FIELDS+" "+AIM_FIELDS+" "+ROUTES
const EXCLUDE:={"map":true,"battle":true,"inventory":true,"motion_step":true,"_queued_redraw_frame":true,"_dust":true,
	"owner":true,"setup_def":true,"_gameplay_rng_owner":true,"_hook":true,"contact_texture":true,"tex":true,"_locator_tween":true}
var problem:=""
var b:SagaBattle
var types:Dictionary={}
var props_cache:Dictionary={}
var refs:Dictionary={}
var nodes:Dictionary={}
var instances:Dictionary={}
var keymap:Dictionary={}
var fx_nodes:Array[Node]=[]
var world:Dictionary={}

func _fail(what:String)->bool:
	if problem.is_empty():problem=what
	return false

func _init(battle:SagaBattle)->void:
	b=battle
	types["Projectile"]=SagaProjectile
	for item in [b,b.level]:
		var script:Script=item.get_script()
		while script!=null:
			var table:=script.get_script_constant_map()
			for k in table:
				var val:Variant=table[k]
				if val is Script and val.get_instance_base_type()=="Node2D" and val.can_instantiate():
					types[str(k)]=val
			script=script.get_base_script()
	_link(b,"battle")
	_link(b.level,"level")
	_link(b.map,"map")
	_link(b.camera,"camera")
	if b.mission:_link(b.mission,"mission")

func _link(item,ref:String,old:=0)->void:
	refs[item.get_instance_id()]=ref
	nodes[ref]=item
	if old!=0:instances[old]=item.get_instance_id()

func _fields(obj:Object)->PackedStringArray:
	var key:Script=obj.get_script()
	if props_cache.has(key):return props_cache[key]
	var names:=PackedStringArray()
	for entry in obj.get_property_list():
		var label:=str(entry.name)
		if entry.usage&PROPERTY_USAGE_SCRIPT_VARIABLE and not EXCLUDE.has(label) and entry.type not in [TYPE_CALLABLE,TYPE_SIGNAL]:
			names.append(label)
	props_cache[key]=names
	return names

func _parse_fields(fields:String)->PackedStringArray:
	return fields.replace("\n"," ").split(" ",false)

func _plain(v:Variant,depth:=0)->Variant:
	if depth>36:
		_fail("nested property too deep")
		return null
	match typeof(v):
		TYPE_OBJECT:
			if not is_instance_valid(v):return null
			var id:int=v.get_instance_id()
			if refs.has(id):return {REF:refs[id]}
			if v is Resource or v is Tween or (v is Node and v.is_queued_for_deletion()):return null
			if v is SagaUnit and (v._dying or v.hp<=0.):return null
			_fail("unmapped "+str(v.get_class())+" "+str(v.get_script()))
			return null
		TYPE_CALLABLE,TYPE_SIGNAL,TYPE_RID:
			return null
		TYPE_ARRAY:
			var array:=[]
			array.resize(v.size())
			for i in v.size():array[i]=_plain(v[i],depth+1)
			return array
		TYPE_DICTIONARY:
			var dict:={}
			for k in v:
				var key:Variant=_plain(k,depth+1)
				if key!=null:dict[key]=_plain(v[k],depth+1)
			return dict
		_:return v

func _live(v:Variant,depth:=0)->Variant:
	if depth>36:
		_fail("invalid property depth")
		return null
	if v is Dictionary:
		if v.size()==1 and v.has(REF):
			if not nodes.has(v[REF]):_fail("missing reference "+str(v[REF]))
			return nodes.get(v[REF])
		var dict:={}
		for k in v:
			var key:Variant=_live(k,depth+1)
			if key!=null:dict[key]=_live(v[k],depth+1)
		return dict
	if v is Array:
		var values:=[]
		for entry in v:values.append(_live(entry,depth+1))
		return values
	if v is int:
		if instances.has(v):return instances[v]
		if v< -10000000:
			for offset in [0,500000,600000]:
				if instances.has(-v-offset):return -int(instances[-v-offset])-offset
	return v

func _capture(obj:Object,fields:PackedStringArray=PackedStringArray())->Dictionary:
	var result:={}
	if fields.is_empty():fields=_fields(obj)
	for k in fields:
		result[k]=_plain(obj.get(k))
		if problem!="":
			problem+=" in "+str(obj.get_script())+"."+str(k)
			return {}
	return result

func _apply(obj:Object,values:Dictionary,fields:PackedStringArray=PackedStringArray())->bool:
	if fields.is_empty():fields=_fields(obj)
	for k in fields:
		if not values.has(k):continue
		var value:Variant=_live(values[k])
		if problem!="":return false
		var now:Variant=obj.get(k)
		if now is Array and now.is_typed() and value is Array:
			var typed:Array=now.duplicate()
			typed.assign(value)
			value=typed
		elif now is Dictionary and now.is_typed() and value is Dictionary:
			var typed:Dictionary=now.duplicate()
			typed.assign(value)
			value=typed
		obj.set(k,value)
	return true

func _meta(o:Object)->Dictionary:
	var row:={}
	for k in o.get_meta_list():
		if str(k).begins_with("_") or k=="render_height":continue
		row[str(k)]=_plain(o.get_meta(k))
	return row

func _write_meta(o:Object,row:Dictionary)->void:
	for k in row:
		if k is String and k.is_valid_identifier() and not k.begins_with("_"):
			o.set_meta(k,_live(row[k]))

func _index_fx()->void:
	for child in b.fx_root.get_children():
		if child.is_queued_for_deletion() or refs.has(child.get_instance_id()):continue
		var script:Script=child.get_script()
		if not script:continue
		var key:Variant=types.find_key(script)
		if key==null:
			_fail("unknown effect "+str(script))
			return
		_link(child,"fx"+str(fx_nodes.size()))
		fx_nodes.append(child)
		keymap[child]=key

func _index_mission()->Dictionary:
	var m=b.mission
	if m==null:return {}
	var panel:=[]
	var specs:=[]
	for id in m.actions:
		var action:Dictionary=m.actions[id]
		var mark=action.marker
		var spec:={"id":id,"label":action.label,"cell":action.cell,"actors":action.actors,
			"duration":action.duration,"reach":action.reach,"click_reach":action.click_reach,
			"show_button":action.show_button,"visible":false,"progress":0,"position":b.map.cell_to_world(action.cell)}
		if is_instance_valid(mark):
			_link(mark,"flag"+str(id))
			spec.visible=mark.visible
			spec.progress=mark._progress_step
			spec.position=mark.position
			spec.caption=mark.show_caption
		specs.append(spec)
	for child in m._buttons.get_children():
		if not child is Button or child.is_queued_for_deletion():continue
		var desc:Dictionary=child.get_meta(m.PRESENTATION_META,{})
		if desc.is_empty():continue
		_link(child,"control"+str(panel.size()))
		panel.append({"args":desc,"text":child.text,"hint":child.tooltip_text,"visible":child.visible,"disabled":child.disabled})
	return {"controls":panel,"specs":_plain(specs),"status":m._status.text,"scroll":m.detail_scroll_offset(),
		"stage_ms":maxi(0,Time.get_ticks_msec()-int(m._stage_started_ms))}

func capture()->Dictionary:
	var n:=0
	for u in b.units:
		if not is_instance_valid(u) or u.is_queued_for_deletion():continue
		_link(u,"unit"+str(u.entity_id))
		n+=1
	var panel:=_index_mission()
	_index_fx()
	if problem!="":return {}
	var units:=[]
	for u:SagaUnit in b.units:
		if not is_instance_valid(u) or not refs.has(u.get_instance_id()):continue
		var row:={"key":u.key,"id":u.entity_id,"runtime":u.get_instance_id(),"faction":u.faction,"pos":u.position,
			"mode":u.process_mode,"meta":_meta(u),"fields":_capture(u)}
		if not b._defs.has(u.key) or u.setup_def!=b._defs[u.key]:row.setup=_plain(u.setup_def)
		if u.inventory:row.inventory=_capture(u.inventory)
		if b.field_talents and u.uses_hero_traits() and b.field_talents.by_id.has(u.entity_id):
			row.talent=_plain(b.field_talents.snapshot(u))
			row.shared_stats=true
		units.append(row)
		if problem!="":return {}
	var fx:=[]
	for child:Node2D in fx_nodes:
		fx.append({"key":keymap[child],"fields":_capture(child),"meta":_meta(child),"pos":child.position,
			"turn":child.rotation,"visible":child.visible,"mode":child.process_mode})
	if b.mission:panel.state=_capture(b.mission,_parse_fields(MISSION_FIELDS))
	var grid:={"size":Vector2i(b.map.w,b.map.h),"tiles":b.map.grid,"blocks":b.map._block_count,
		"revision":b.map._navigation_revision,"story":_plain(b.map.sample_scenery.story)}
	world={"actors":units,"fx":fx,"clock":b.randomizer.state,"level":b.level.id(),"map":grid,
		"mission":panel,"root":_capture(b,_parse_fields(SAVE_FIELDS)),"meta":_meta(b),
		"scenario":_capture(b.level),"scenario_meta":_meta(b.level),"unit_count":n,
		"micro":Settings.auto_micro_level,"notes":FieldNotes.capture(b.hud),"manual_view":b.camera._user_input_t}
	if problem!="":return {}
	# 驻守战可自订兵组、召唤与技能。覆盖检查点前先按读档的规则验证。
	if b.level.has_method("defense_report") and not _validate(world):return {}
	return world

func _validate(data:Dictionary)->bool:
	if data.get("level")!=b.level.id() or not data.has_all(["map","root","actors","fx","mission","scenario","scenario_meta","clock","micro","meta"]):
		return _fail("chapter or header mismatch")
	for key in ["root","scenario","scenario_meta","meta","mission"]:
		if not data[key] is Dictionary:return _fail("invalid section "+key)
	if not data.clock is int or not data.micro is int or data.micro<0 or data.micro>3:return _fail("invalid clock")
	var m=b.map
	var limit:int=m.w*m.h
	if not data.map is Dictionary or data.map.get("size")!=Vector2i(m.w,m.h):return _fail("map dimensions")
	if not data.map.get("tiles") is PackedInt32Array or not data.map.get("blocks") is PackedInt32Array:return _fail("map type")
	if not data.map.get("revision") is int or not data.map.get("story") is Dictionary:return _fail("map metadata")
	if data.map.tiles.size()!=limit or data.map.blocks.size()!=limit:return _fail("tile count")
	for k in limit:
		if not GameMap.INFO.has(data.map.tiles[k]) or data.map.blocks[k]<0 or data.map.blocks[k]>4096:return _fail("bad tile")
	if not data.actors is Array or data.actors.is_empty() or data.actors.size()>10000:return _fail("invalid actor count")
	if data.get("unit_count",data.actors.size())!=data.actors.size():return _fail("actor count mismatch")
	if not data.root.has_all(Array(_parse_fields(BATTLE_FIELDS))):return _fail("missing battle fields")
	if b.fog and (not data.root._vision is PackedByteArray or not data.root._sight_now is PackedByteArray or not data.root._reveal_t is PackedFloat32Array):
		return _fail("fog types")
	if not data.root.next_entity_id is int or not data.root.next_item_uid is int:return _fail("bad counters")
	if not data.root.time_played is float or not is_finite(data.root.time_played) or data.root.time_played<0.:return _fail("elapsed")
	if data.root.has("_blocker_cache") and not data.root._blocker_cache is Dictionary:return _fail("route data")
	if b.fog and (data.root._vision.size()!=limit or data.root._sight_now.size()!=limit or data.root._reveal_t.size()!=limit):return _fail("fog count")
	if data.root.next_entity_id<1 or data.root.next_item_uid<1:return _fail("counters")
	var ids:={}
	var runtime_ids:={}
	var item_ids:={}
	for row in data.actors:
		if not row is Dictionary or not row.has_all(["key","id","runtime","pos","fields","mode","meta","faction"]):return _fail("missing actor properties")
		if not row.id is int or not row.runtime is int or not row.faction is int or not row.mode is int:
			return _fail("actor numbers")
		if not row.fields is Dictionary or not row.meta is Dictionary or (row.has("setup") and not row.setup is Dictionary):
			return _fail("actor properties")
		if runtime_ids.has(row.runtime):return _fail("duplicate actor")
		runtime_ids[row.runtime]=true
		if row.id<=0 or row.id>=data.root.next_entity_id or ids.has(row.id):return _fail("actor identity")
		ids[row.id]=true
		if not b._defs.has(row.key) or not row.pos is Vector2 or not row.pos.is_finite():return _fail("actor location")
		if row.fields.get("entity_id")!=row.id or row.fields.get("key")!=row.key:return _fail("actor record")
		if row.has("talent") and not row.talent is Dictionary:return _fail("invalid talent state")
		if row.has("inventory"):
			if not row.inventory is Dictionary:return _fail("inventory")
			var slots:Variant=row.inventory.get("slots")
			if not slots is Array or slots.size()!=HeroInventory.SLOT_COUNT:return _fail("inventory size")
			for item in slots:
				if not item is Dictionary:return _fail("inventory item")
				if item.is_empty():continue
				if not item.get("uid") is int:return _fail("item id")
				var uid:int=item.get("uid",0)
				if uid<=0 or uid>=data.root.next_item_uid or item_ids.has(uid):return _fail("item identity")
				item_ids[uid]=true
	if b.level.has_method("defense_report"):
		var progress:Dictionary=data.scenario
		var hall:Variant=progress.get("hall")
		if not hall is Dictionary or not hall.has(REF) or not str(hall[REF]).begins_with("unit"):
			return _fail("missing hall")
		if not data.actors.any(func(row:Dictionary)->bool:return row.key=="hall" and row.faction==SagaUnit.FACTION_LIANG and "unit"+str(row.id)==hall[REF]):
			return _fail("wrong headquarters")
		if not progress.get("_wave") is int or progress._wave<0 or progress._wave>b.level.presence_wave_total():
			return _fail("wave count")
		if progress.has("march_log"):
			var notes:Variant=progress.march_log
			if not notes is PackedInt32Array or notes.size()%preload("res://chronicle/defense/chronology.gd").STRIDE!=0:return _fail("wave record")
		for key in ["defense_totals","gate_falls","tally_by_lane","gate_warnings"]:
			if progress.has(key) and not progress[key] is Dictionary:return _fail("invalid defense section")
	if not data.fx is Array or data.fx.size()>24000:return _fail("effects")
	for row in data.fx:
		if not row is Dictionary or not types.has(row.get("key")) or not row.get("fields") is Dictionary:return _fail("unknown effect")
		if not row.get("meta") is Dictionary or not row.get("pos") is Vector2 or not row.pos.is_finite():return _fail("effect data")
		if not row.get("mode") is int or not row.get("turn") is float or not row.get("visible") is bool:return _fail("effect properties")
	if not data.mission is Dictionary or (b.mission!=null)==data.mission.is_empty():return _fail("mission type")
	if b.mission and not data.mission.has_all(["controls","specs","state","status","scroll","stage_ms"]):return _fail("mission fields")
	return true

func _terrain(m:GameMap,grid:Dictionary)->void:
	m.grid=grid.tiles.duplicate()
	m.bake()
	m._block_count=grid.blocks.duplicate()
	for i in m._block_count.size():
		if m._block_count[i]<=0:continue
		var cell:=Vector2i(i%m.w,i/m.w)
		m.astar.set_point_solid(cell,true)
		m.astar_guan.set_point_solid(cell,true)
		m.astar_water.set_point_solid(cell,true)
	m._navigation_revision=grid.revision
	m.sample_scenery.story=grid.story.duplicate(true)

func _panel(data:Dictionary)->bool:
	var m=b.mission
	if not m:return true
	for c in m._buttons.get_children():
		m._buttons.remove_child(c)
		c.queue_free()
	m._markers.clear()
	m.actions.clear()
	for a in data.specs:
		m.add_action(a.id,a.label,a.cell,a.actors,a.duration,a.reach,a.click_reach,a.show_button)
		var marker=m.actions[a.id].marker
		marker.position=a.position
		marker.visible=a.visible
		marker._progress_step=a.progress
		marker.show_caption=a.get("caption",not a.show_button)
		_link(marker,"flag"+str(a.id))
	for index in data.controls.size():
		var record:Dictionary=data.controls[index]
		var d:Dictionary=record.args
		var button:Button
		match d.get("kind",""):
			"action":
				if not m.actions.has(d.action_id):return _fail("no such action")
				button=m.actions[d.action_id].button
			"actor":
				if not m.actions.has(d.action_id):return _fail("locator")
				m.add_actor_locator(d.action_id,d.actor_key)
				button=m.actions[d.action_id].actor_button
			"map":
				button=m.add_map_locator(d.label,d.cell)
			"level":
				button=m.add_level_button(d.button_id,d.label,d.tooltip)
			_:return _fail("unknown control")
		if not is_instance_valid(button):return _fail("level button")
		m._buttons.move_child(button,index)
		button.text=record.text
		button.tooltip_text=record.hint
		button.visible=record.visible
		button.disabled=record.disabled
		_link(button,"control"+str(index))
	m.set_status(data.status)
	return true

func _refresh_panel(data:Dictionary)->void:
	var m=b.mission
	if not m:return
	m._stage_started_ms=Time.get_ticks_msec()-int(data.stage_ms)
	m.set_title(m.stage_title)
	m.set_objective(m.objective)
	m._refresh_campaign_text()
	m._set_expanded(m._expanded)
	m.defer_detail_scroll(data.scroll)
	m.queue_restored_detail_scroll()
	m._refresh_marker_captions()

func _detach(root:Node)->void:
	for child in root.get_children():
		root.remove_child(child)
		child.queue_free()

## 早期存档直接保存攻击和生命。只换算旧成长部分，不重新施加天赋、临时增益、装备或复活阵亡者。
func _migrate_stats(unit:SagaUnit,old_roster:bool)->void:
	var growth:=1.+.12*(unit.hero_level-1)
	var old_attack:=unit._base_atk*growth
	if old_roster and Defs.UNITS.has(unit.key) and unit._base_atk==float(Defs.UNITS[unit.key].get("atk",0.)):
		unit._base_atk=unit.HeroTraits.opening(unit.key,unit._base_atk)
	var new_attack:=unit._base_atk*growth
	var life:=unit._base_hp*growth
	for slot in unit.ability_slots:
		if not slot.passive or slot.rank<=0:continue
		var eff:Dictionary=unit._match_ability(slot.id).get("effect",{})
		var amount:=float(eff.get("atk_add",0.))
		var shared:=Defs.passive_attack(slot.id,eff)
		old_attack+=(shared if unit.HeroTraits.FLAT_ATTACK.has(slot.id) else amount)*slot.rank
		new_attack+=shared*slot.rank
		life+=float(eff.get("hp_add",0.))*slot.rank
		if float(eff.get("bash_chance",0.))>0.:
			unit.bash_dur=Defs.passive_bash_duration(slot.id,eff,slot.rank)
	var mods:Dictionary=unit.inventory.stat_modifiers() if unit.inventory else {"flat":{},"pct":{}}
	if old_attack!=new_attack:
		var before:=unit._hero_power(old_attack,mods.flat,mods.pct)
		if before>0.:unit.atk*=unit._hero_power(new_attack,mods.flat,mods.pct)/before
	var next_life:=unit._level_life(life)
	if life==next_life:return
	var form:=float(unit._form.get("hp_mult",1.)) if unit._form_t>0. else 1.
	var previous:=unit._hero_life(life,mods.flat,mods.pct)*form
	if previous>0. and is_equal_approx(previous,unit.max_hp):
		var fraction:=unit.hp/unit.max_hp
		unit.max_hp=unit._hero_life(next_life,mods.flat,mods.pct)*form
		unit.hp=unit.max_hp*fraction

func restore(data:Dictionary)->bool:
	if not _validate(data):return false
	# Only hydrate a new scene. The caller keeps the old playable world until validation.
	b.cancel_armed()
	_detach(b.units_root)
	_detach(b.fx_root)
	b.units.clear()
	if b.field_talents:b.field_talents.clear()
	b.selection.clear()
	b._active=null
	b._inspect_unit=null
	_terrain(b.map,data.map)
	b.next_item_uid=data.root.next_item_uid
	Settings.auto_micro_level=clampi(int(data.micro),0,3)
	for row in data.actors:
		var u:=SagaUnit.new()
		u.entity_id=row.id
		b.units_root.add_child(u)
		u.setup(row.key,b._defs[row.key],row.faction,b,b.map)
		u.position=row.pos
		u.died.connect(b._on_unit_died)
		u.story_resolved.connect(b._on_unit_story_resolved)
		b.units.append(u)
		_link(u,"unit"+str(row.id),row.runtime)
	for i in data.fx.size():
		var fx:Node2D=types[data.fx[i].key].new()
		fx.set_meta("_run_restore_prepared",true)
		fx_nodes.append(fx)
		_link(fx,"fx"+str(i))
	if not _panel(data.mission):return false
	for i in data.actors.size():
		var row:Dictionary=data.actors[i]
		var u:SagaUnit=b.units[i]
		if not _apply(u,row.fields):return false
		if row.has("setup"):u.setup_def=_live(row.setup)
		u.process_mode=row.mode
		u.visible=u.fog_visible and not u.garrisoned
		_write_meta(u,row.meta)
		if row.has("inventory"):
			if not u.inventory or not _apply(u.inventory,row.inventory):return _fail("cannot install inventory")
	for i in data.fx.size():
		var fx:Node2D=fx_nodes[i]
		var row:Dictionary=data.fx[i]
		fx.position=row.pos
		fx.rotation=row.turn
		fx.visible=row.visible
		fx.process_mode=row.mode
		_write_meta(fx,row.meta)
		if not _apply(fx,row.fields):return false
		b.fx_root.add_child(fx)
		fx.remove_meta("_run_restore_prepared")
	if not _apply(b,data.root,_parse_fields(SAVE_FIELDS)):return false
	if not _apply(b.level,data.scenario):return false
	if b.field_talents:
		for i in data.actors.size():
			var unit:SagaUnit=b.units[i]
			if not unit.uses_hero_traits():continue
			var actor:Dictionary=data.actors[i]
			unit._apply_hero_interval()
			b.field_talents.attach(unit)
			if actor.has("talent"):
				if not b.field_talents.resume(unit,_live(actor.talent)):return _fail("invalid hero progress")
			else:
				# 旧档可能已保存官军原有的叠加暴击。换档时保留剧情攻击、难度、当前血量与存活状态。
				unit._rebuild_critical()
			if not actor.has("talent") or not actor.get("shared_stats",false):
				_migrate_stats(unit,not actor.has("talent"))
	# Mouse buttons are not held across sessions. Keep the soldiers' orders,
	# but never treat a new click as the release of a pre-save drag.
	if b.level.has_method("cancel_hook_line"):b.level.cancel_hook_line()
	_write_meta(b.level,data.scenario_meta)
	_write_meta(b,data.meta)
	if b.mission and not _apply(b.mission,data.mission.state,_parse_fields(MISSION_FIELDS)):return false
	b.randomizer.seed=data.root.run_seed
	b.randomizer.state=data.clock
	b.phase=SagaBattle.Phase.FIGHT
	if not data.scenario.has("march_log") and b.level.has_method("resume_without_chronicle"):
		b.level.resume_without_chronicle(b)
	if b.level and b.level.has_method("after_restore"):
		b.level.after_restore(b)
	_refresh_panel(data.mission)
	if b.map.clearance:
		preload("res://chronicle/defense/mine_access.gd").repair(b)
		b.rebuild_clearance()
	b._grid_build()
	b._refresh_group_badges()
	b._update_sel_label()
	b.camera.auto_driving=b._autocam_active
	b.camera._user_input_t=clampf(float(data.get("manual_view",0.)),0.,RTSCamera.USER_HOLD)
	if b._ability_armed!="" and not is_instance_valid(b._ability_caster):b._disarm_ability()
	if b._item_armed!="" and not is_instance_valid(b._item_caster):b._disarm_item()
	if b.is_armed():Input.set_default_cursor_shape(Input.CURSOR_CROSS)
	b.hud.refresh_inventory()
	b.hud.refresh_command()
	if data.get("notes") is Dictionary:FieldNotes.restore(b.hud,data.notes)
	if b.level.has_method("next_wave_forecast"):
		b.hud.set_top(b.level.top_status(b))
		b.hud._layout_top_status()
	if b.hud.has_method("_refresh_resource_values"):b.hud._refresh_resource_values()
	return problem.is_empty() and b.gameplay_rng_fault().is_empty()
