extends RefCounted
## Trusted Script injection only. No script/resource path comes from a snapshot.
## Capture under the outer complete-step barrier; pending deletions must finish.
## units_root children (including dying Units) and Battle.units have separate order.
## Battle allocates positive Unit.entity_id; caller injects the exact matching map.
## Caller retains the shared native identity context across later saves.
## prepare() never installs Battle fields, connects signals, attaches or activates.
const SCHEMA := "defense_unit_graph_v2"
const LEVEL3_SCHEMA := "level3_unit_graph_v2"
const LEVEL1_SCHEMA := "level1_unit_graph_v3"
const LEVEL6_SCHEMA := "level6_unit_graph_v2"
const LEVEL2_SCHEMA := "level2_unit_graph_v2"
const LEVEL5_SCHEMA := "level5_unit_graph_v2"
const LEVEL8_SCHEMA := "level8_unit_graph_v2"
const GAO_CONTEXT := {"mode":"campaign","level_id":"level5","waves":0}
const DAMING_CONTEXT := {"mode":"campaign","level_id":"level8","waves":0}
const Gao := preload("res://scripts/levels/level5_gao_rts.gd")
const Daming := preload("res://scripts/levels/level8_daming_rts.gd")
const LEVEL4_SCHEMA := "level4_unit_graph_v2"
const LIAN_CONTEXT := {"mode": "campaign", "level_id": "level4", "waves": 0}
const Lian := preload("res://scripts/levels/level4_lianhuanma_rts.gd")
const LEVEL7_SCHEMA := "level7_unit_graph_v2"
const CLASSIC_CONTEXT := {"mode": "defense", "level_id": "", "waves": 30}
const ZHU_CONTEXT := {"mode": "campaign", "level_id": "level3", "waves": 0}
const HG_CONTEXT := {"mode": "campaign", "level_id": "level1", "waves": 0}
const PINE_CONTEXT := {"mode": "campaign", "level_id": "level6", "waves": 0}
const JIANG_CONTEXT := {"mode": "campaign", "level_id": "level2", "waves": 0}
const KUAI_CONTEXT := {"mode": "campaign", "level_id": "level7", "waves": 0}
const LevelState := preload("res://scripts/run_campaign_level_state.gd")
const Zhu := preload("res://scripts/levels/level3_zhujiazhuang_rts.gd")
const Huang := preload("res://scripts/levels/level1_huangnigang_short.gd")
const Pine := preload("res://scripts/levels/level6_yezhulin.gd")
const Jiang := preload("res://scripts/levels/level2_jiangzhou_rts.gd")
const Kuai := preload("res://scripts/levels/level7_kuaihuolin_short.gd")
const CampaignScript := preload("res://scripts/campaign.gd")
const HG_EXTERNAL_FIELDS := ["good_sign", "sale_sign", "suspicion_sign"]
const HG_EXTERNAL_ARRAYS := ["field_signs", "jujube_carts"]
var _graph_schema := SCHEMA
var _campaign_level_id := ""

var _scope_error := ""
var _unit_state_script: Script
var _codec_script: Script
var _inventory_script: Script
const MAX_UNITS := 4096
const MAX_ID := "9223372036854775806"
const MAX_NEXT_ID := "9223372036854775807"
const GRAPH_FIELDS := ["schema", "content_version", "root_order", "active_order", "records", "next_entity_id"]
var _factory: Variant = null
var _identity_script: Script
var _unit_script: Script
var _battle_script: Script
var _map_script: Script

func _init(unit_state_script: Script, identity_script: Script, codec_script: Script,
		unit_script: Script, inventory_script: Script, battle_script: Script, map_script: Script,
		trusted_context: Dictionary = CLASSIC_CONTEXT) -> void:
	_unit_state_script = unit_state_script
	_codec_script = codec_script
	_inventory_script = inventory_script
	_identity_script = identity_script
	_unit_script = unit_script
	_battle_script = battle_script
	_map_script = map_script
	for script: Script in [unit_state_script, identity_script, codec_script, unit_script,
		inventory_script, battle_script, map_script]:
		if script == null or not script.can_instantiate(): return
	_factory = unit_state_script.new(codec_script, unit_script, inventory_script)
	_configure_context(trusted_context)

func _configure_context(context: Dictionary) -> void:
	if not _fields(context, ["mode", "level_id", "waves"]) or typeof(context.mode) != TYPE_STRING or typeof(context.level_id) != TYPE_STRING or typeof(context.waves) not in [TYPE_INT, TYPE_FLOAT]:
		_scope_error = "GRAPH_CONTEXT_FIELDS"; return
	if context.mode == "defense" and context.level_id == "" and context.waves == 30: return
	if context.mode != "campaign" or context.waves != 0 or context.level_id not in ["level3", "level1", "level6", "level2", "level7", "level4", "level5", "level8"]:
		_scope_error = "GRAPH_CONTEXT_UNSUPPORTED"; return
	# Chapter roles may only be derived from this installed Level's checked record.
	# No injected substitute factory/Unit/host/codec may weaken that contract.
	if _unit_state_script != preload("res://scripts/run_unit_state.gd") or _identity_script != preload("res://scripts/run_graph_identity.gd") or _codec_script != preload("res://scripts/run_state_value_codec.gd") or _unit_script != preload("res://scripts/unit.gd") or _inventory_script != preload("res://scripts/hero_inventory.gd") or _battle_script != preload("res://scripts/battle.gd") or _map_script != preload("res://scripts/game_map.gd"):
		_scope_error = "CHAPTER_INSTALLED_SCRIPTS_REQUIRED"; return
	if context.level_id == "level5":
		if CampaignScript.LEVELS.size() <= 4 or CampaignScript.LEVELS[4].id != "level5" or CampaignScript.LEVELS[4].script != (Gao as Script).resource_path:
			_scope_error = "LEVEL5_INSTALLED_CATALOG_REQUIRED"; return
		_graph_schema = LEVEL5_SCHEMA; _campaign_level_id = "level5"; return
	if context.level_id == "level8":
		if CampaignScript.LEVELS.size() <= 7 or CampaignScript.LEVELS[7].id != "level8" or CampaignScript.LEVELS[7].script != (Daming as Script).resource_path:
			_scope_error = "LEVEL8_INSTALLED_CATALOG_REQUIRED"; return
		_graph_schema = LEVEL8_SCHEMA; _campaign_level_id = "level8"; return
	if context.level_id == "level4":
		if CampaignScript.LEVELS.size() <= 3 or CampaignScript.LEVELS[3].id != "level4" or CampaignScript.LEVELS[3].script != (Lian as Script).resource_path:
			_scope_error = "LEVEL4_INSTALLED_CATALOG_REQUIRED"; return
		_graph_schema = LEVEL4_SCHEMA
		_campaign_level_id = "level4"
		return
	if context.level_id == "level3":
		var installed_level_script: Script = Zhu
		if CampaignScript.LEVELS.size() <= 2 or CampaignScript.LEVELS[2].id != "level3" or CampaignScript.LEVELS[2].script != installed_level_script.resource_path:
			_scope_error = "LEVEL3_INSTALLED_CATALOG_REQUIRED"; return
		_graph_schema = LEVEL3_SCHEMA
		_campaign_level_id = "level3"
		return
	if context.level_id == "level6":
		var installed_pine_script: Script = Pine
		if CampaignScript.LEVELS.size() <= 5 or CampaignScript.LEVELS[5].id != "level6" or CampaignScript.LEVELS[5].script != installed_pine_script.resource_path:
			_scope_error = "LEVEL6_INSTALLED_CATALOG_REQUIRED"; return
		_graph_schema = LEVEL6_SCHEMA
		_campaign_level_id = "level6"
		return
	if context.level_id == "level2":
		var installed_jiang_script: Script = Jiang
		if CampaignScript.LEVELS.size() <= 1 or CampaignScript.LEVELS[1].id != "level2" or CampaignScript.LEVELS[1].script != installed_jiang_script.resource_path:
			_scope_error = "LEVEL2_INSTALLED_CATALOG_REQUIRED"; return
		_graph_schema = LEVEL2_SCHEMA
		_campaign_level_id = "level2"
		return
	if context.level_id == "level7":
		var installed_kuai_script: Script = Kuai
		if CampaignScript.LEVELS.size() <= 6 or CampaignScript.LEVELS[6].id != "level7" or CampaignScript.LEVELS[6].script != installed_kuai_script.resource_path:
			_scope_error = "LEVEL7_INSTALLED_CATALOG_REQUIRED"; return
		_graph_schema = LEVEL7_SCHEMA
		_campaign_level_id = "level7"
		return
	var installed_hg_script: Script = Huang
	if CampaignScript.LEVELS.size() <= 0 or CampaignScript.LEVELS[0].id != "level1" or CampaignScript.LEVELS[0].script != installed_hg_script.resource_path:
		_scope_error = "LEVEL1_INSTALLED_CATALOG_REQUIRED"; return
	_graph_schema = LEVEL1_SCHEMA
	_campaign_level_id = "level1"

func _select_factory(level_record: Variant, content_version: String, known: Dictionary,
		next_id: int, mission_token: String, external_tokens: Dictionary = {}) -> Dictionary:
	if not _scope_error.is_empty(): return _bad(_scope_error)
	if _graph_schema == SCHEMA:
		if level_record != null or mission_token != "": return _bad("CLASSIC_CHAPTER_CONTEXT")
		return {"ok": true}
	var checked: Dictionary = LevelState.new().validate(level_record, _campaign_level_id, content_version, known, next_id, external_tokens, mission_token)
	if not checked.ok: return _bad("LEVEL_" + String(checked.code), String(checked.get("field", "")))
	var refs: Dictionary = checked.value.references
	if _graph_schema in [LEVEL5_SCHEMA, LEVEL8_SCHEMA]:
		if _graph_schema == LEVEL5_SCHEMA:
			var token: Variant = checked.value.external.end_button
			if token != null and (typeof(token) != TYPE_STRING or token != "level5:end"):return _bad("LEVEL5_END_TOKEN")
			if external_tokens.size() != (0 if token == null else 1) or (token != null and not external_tokens.has("level5:end")):return _bad("LEVEL5_END_EXTERNAL_SET")
		var roles := {"values":checked.value.values,"references":refs,"external":checked.value.external}
		_factory = _unit_state_script.new(_codec_script,_unit_script,_inventory_script,GAO_CONTEXT if _graph_schema == LEVEL5_SCHEMA else DAMING_CONTEXT,roles)
	elif _graph_schema == LEVEL4_SCHEMA:
		var lian_roles: Dictionary = refs.duplicate(true)
		for field in ["broken_count", "lhm_killed", "waves", "drill_complete"]:
			lian_roles[field] = checked.value.values[field]
		_factory = _unit_state_script.new(_codec_script, _unit_script, _inventory_script, LIAN_CONTEXT, lian_roles)
	elif _graph_schema == LEVEL3_SCHEMA:
		var roles := {"hu": refs.hu, "gate": refs.gate, "side_gate": refs.side_gate, "prisoners": refs.prisoners}
		_factory = _unit_state_script.new(_codec_script, _unit_script, _inventory_script, ZHU_CONTEXT, roles)
	elif _graph_schema == LEVEL6_SCHEMA:
		var values: Dictionary = checked.value.values
		var pine_roles := {"lu": refs.lu, "lin_prisoner": refs.lin_prisoner,
			"lin_bound": refs.lin_bound, "lin_hero": refs.lin_hero,
			"lu_qian": refs.lu_qian, "escorts": refs.escorts,
			"scouts": refs.scouts, "ambush_squad": refs.ambush_squad,
			"checkpoint_guards": refs.checkpoint_guards, "bypass_patrol": refs.bypass_patrol,
			"stage": values.st, "rescued": values.rescued,
			"escort_subdued": values.escort_subdued}
		_factory = _unit_state_script.new(_codec_script, _unit_script, _inventory_script, PINE_CONTEXT, pine_roles)
	elif _graph_schema == LEVEL2_SCHEMA:
		var values: Dictionary = checked.value.values
		var button: Variant = checked.value.external.depart_button
		if typeof(button) != TYPE_NIL and (typeof(button) != TYPE_STRING or button != "level2:depart"):
			return _bad("LEVEL2_DEPART_TOKEN")
		if external_tokens.size() != (0 if typeof(button) == TYPE_NIL else 1) or (typeof(button) != TYPE_NIL and not external_tokens.has("level2:depart")):
			return _bad("LEVEL2_DEPART_EXTERNAL_SET")
		var jiang_roles: Dictionary = refs.duplicate(true)
		for field: String in ["cache_taken", "alarm", "execution_halted", "first_rescued", "pursuit_sent", "meeting", "rally", "enemy_produced", "enemy_spent_gold", "enemy_spent_wood", "pursuit_wave"]:
			jiang_roles[field] = values[field]
		jiang_roles["depart_ready"] = typeof(button) != TYPE_NIL
		_factory = _unit_state_script.new(_codec_script, _unit_script, _inventory_script, JIANG_CONTEXT, jiang_roles)
	elif _graph_schema == LEVEL7_SCHEMA:
		var kuai_roles: Dictionary = checked.value.values.duplicate(true)
		kuai_roles.merge(refs)
		kuai_roles.merge(checked.value.external)
		var expected_tokens: Dictionary = {}
		for field: String in ["fist_marker", "drill_marker"]:
			var token: Variant = kuai_roles[field]
			if typeof(token) == TYPE_NIL: continue
			var expected: String = "level7:fist" if field == "fist_marker" else "level7:drill"
			if typeof(token) != TYPE_STRING or token != expected: return _bad("LEVEL7_TELL_TOKEN", field)
			expected_tokens[token] = true
		if external_tokens.size() != expected_tokens.size(): return _bad("LEVEL7_TELL_EXTERNAL_SET")
		for token: Variant in external_tokens:
			if typeof(token) != TYPE_STRING or not expected_tokens.has(token): return _bad("LEVEL7_TELL_EXTERNAL_SET")
		_factory = _unit_state_script.new(_codec_script, _unit_script, _inventory_script, KUAI_CONTEXT, kuai_roles)
	else:
		var hg_roles := {"cart": refs.cart, "yang": refs.yang, "bundles": refs.bundles,
			"convoy": refs.convoy if refs.has("convoy") else [], "actors": refs.actors if refs.has("actors") else [], "cargo": refs.cargo,
			"cart_loaded": checked.value.values.cargo_ready, "delivered_loads": checked.value.values.delivered,
			"empty_cargo": refs.empty_cargo}
		_factory = _unit_state_script.new(_codec_script, _unit_script, _inventory_script, HG_CONTEXT, hg_roles)
	# Membership also rejects a malformed/empty role set before Unit allocation.
	return {"ok": true}

func _bad(code: String, field: String = "") -> Dictionary:
	return {"ok": false, "code": code, "field": field}

func _version(value: String) -> bool:
	return not value.strip_edges().is_empty() and value.length() <= 256

func _id(value: Variant) -> bool:
	if typeof(value) != TYPE_STRING or value.is_empty() or value.length() > MAX_ID.length(): return false
	if value.unicode_at(0) < 49 or value.unicode_at(0) > 57: return false
	for index in range(1, value.length()):
		if value.unicode_at(index) < 48 or value.unicode_at(index) > 57: return false
	return value.length() < MAX_ID.length() or value <= MAX_ID

func _next_id(value: Variant) -> bool:
	# Reuse canonical positive text grammar, with MAX allowed only for next.
	return _id(value) or (typeof(value) == TYPE_STRING and value == MAX_NEXT_ID)


func _fields(value: Variant, expected: Array) -> bool:
	if typeof(value) != TYPE_DICTIONARY or value.size() != expected.size(): return false
	for key in value:
		if typeof(key) != TYPE_STRING or key not in expected: return false
	return true

func _node(value: Variant, script: Script) -> bool:
	return typeof(value) == TYPE_OBJECT and is_instance_valid(value) and value is Node \
		and value.get_script() == script and not value.is_queued_for_deletion()

func _destination(battle: Variant, game_map: Variant) -> Dictionary:
	if _factory == null: return _bad("MODULE_CONFIGURATION")
	if not _scope_error.is_empty(): return _bad(_scope_error)
	if not _node(battle, _battle_script): return _bad("BATTLE_INSTANCE")
	if not _node(game_map, _map_script) or not is_same(battle.map, game_map): return _bad("BATTLE_MAP")
	if battle.is_inside_tree() and not battle.get_tree().paused: return _bad("PAUSED_BATTLE_REQUIRED")
	return {"ok": true}

func _live_graph(battle: Variant) -> Dictionary:
	if not _node(battle, _battle_script): return _bad("BATTLE_INSTANCE")
	# Never serialize a partial mission/creation commit after fail-stop.
	if not battle.gameplay_rng_fault().is_empty(): return _bad("BATTLE_FAULT")
	var checked: Dictionary = _destination(battle, battle.map)
	if not checked.ok: return checked
	if typeof(battle.next_entity_id) != TYPE_INT or battle.next_entity_id < 1: return _bad("NEXT_ENTITY_ID")
	var unit_root: Variant = battle.units_root
	if typeof(unit_root) != TYPE_OBJECT or not is_instance_valid(unit_root) or not unit_root is Node2D:
		return _bad("UNITS_ROOT")
	if unit_root.is_queued_for_deletion() or not battle.is_ancestor_of(unit_root): return _bad("UNITS_ROOT")
	if unit_root.get_child_count(true) > MAX_UNITS: return _bad("UNIT_LIMIT")
	var ordered: Array = []
	var membership: Dictionary = {}
	# Internal children are included; an unexpected non-Unit is rejected, not skipped.
	for child: Variant in unit_root.get_children(true):
		if not _node(child, _unit_script): return _bad("ROOT_CHILD_UNIT")
		if not is_same(child.battle, battle) or not is_same(child.map, battle.map): return _bad("UNIT_OWNER")
		ordered.append(child)
		membership[child] = true
	if typeof(battle.units) != TYPE_ARRAY or battle.units.size() > MAX_UNITS: return _bad("ACTIVE_ARRAY")
	var active: Array = []
	var seen: Dictionary = {}
	for unit: Variant in battle.units:
		if not _node(unit, _unit_script) or not membership.has(unit): return _bad("ACTIVE_UNIT_OUTSIDE_ROOT")
		if seen.has(unit): return _bad("ACTIVE_DUPLICATE")
		seen[unit] = true
		active.append(unit)
	return {"ok": true, "ordered": ordered, "active": active, "membership": membership}

func _capture_failed(error: Dictionary, identity: Variant, owns_identity: bool) -> Dictionary:
	if owns_identity: identity.dispose()
	return error

func capture(battle: Variant, object_to_id: Variant, content_version: String,
		retained_identity: Variant = null, chapter_boundary: Dictionary = {}) -> Dictionary:
	if _factory == null: return _bad("MODULE_CONFIGURATION")
	if not _scope_error.is_empty(): return _bad(_scope_error)
	if not _version(content_version): return _bad("CONTENT_VERSION")
	var graph: Dictionary = _live_graph(battle)
	if not graph.ok: return graph
	if typeof(object_to_id) != TYPE_DICTIONARY or object_to_id.size() != graph.ordered.size():
		return _bad("REGISTRY_COMPLETE_SET")
	var id_to_unit: Dictionary = {}
	for unit: Variant in object_to_id:
		if not _node(unit, _unit_script) or not graph.membership.has(unit): return _bad("REGISTRY_COMPLETE_SET")
		var entity_id: Variant = object_to_id[unit]
		if not _id(entity_id): return _bad("ENTITY_ID")
		if unit.entity_id < 1 or str(unit.entity_id) != entity_id: return _bad("ENTITY_FIELD_REGISTRY")
		if unit.entity_id >= battle.next_entity_id: return _bad("ENTITY_COUNTER_BOUND")
		if id_to_unit.has(entity_id): return _bad("ENTITY_ID_DUPLICATE")
		id_to_unit[entity_id] = unit
	var level_record: Variant = null
	var mission_token := ""
	var mission_events: Variant = null
	var token_to_external: Dictionary = {}
	if _graph_schema in [LEVEL3_SCHEMA, LEVEL1_SCHEMA, LEVEL6_SCHEMA, LEVEL2_SCHEMA, LEVEL7_SCHEMA, LEVEL4_SCHEMA, LEVEL5_SCHEMA, LEVEL8_SCHEMA]:
		if not _fields(chapter_boundary, ["mission_token", "deferred_drained"]) or typeof(chapter_boundary.mission_token) != TYPE_STRING or typeof(chapter_boundary.deferred_drained) != TYPE_BOOL or not chapter_boundary.deferred_drained:
			return _bad("LEVEL_EXTERNAL_BOUNDARY_REQUIRED")
		var external_to_token: Dictionary = {}
		if _graph_schema == LEVEL1_SCHEMA:
			var mission: Variant = battle.mission
			if typeof(mission) != TYPE_OBJECT or not is_instance_valid(mission) or mission.get_script() != preload("res://scripts/campaign_mission.gd") or typeof(mission.events) != TYPE_DICTIONARY:
				return _bad("LEVEL1_MISSION_EVENTS_REQUIRED")
			for event_id: Variant in mission.events:
				if typeof(mission.events[event_id]) != TYPE_BOOL or not mission.events[event_id]:
					return _bad("LEVEL1_MISSION_EVENT")
			mission_events = mission.events.keys()
			external_to_token = _level1_external_tokens(battle.level)
		elif _graph_schema == LEVEL5_SCHEMA:
			var external: Dictionary = _level5_external_tokens(battle)
			if not external.ok:return external
			external_to_token = external.value
		elif _graph_schema == LEVEL2_SCHEMA:
			var external: Dictionary = _level2_external_tokens(battle)
			if not external.ok: return external
			external_to_token = external.value
		elif _graph_schema == LEVEL7_SCHEMA:
			var external: Dictionary = _level7_external_tokens(battle)
			if not external.ok: return external
			external_to_token = external.value
		for node in external_to_token:
			token_to_external[external_to_token[node]] = node
		var captured_level: Dictionary = LevelState.new().capture(battle.level, _campaign_level_id, content_version, id_to_unit, battle.next_entity_id, external_to_token, chapter_boundary)
		if not captured_level.ok: return _bad("LEVEL_" + String(captured_level.code), String(captured_level.get("field", "")))
		level_record = captured_level.record
		mission_token = chapter_boundary.mission_token
	elif not chapter_boundary.is_empty(): return _bad("CLASSIC_CHAPTER_CONTEXT")
	var selected: Dictionary = _select_factory(level_record, content_version, id_to_unit, battle.next_entity_id, mission_token, token_to_external)
	if not selected.ok: return selected
	var owns_identity: bool = typeof(retained_identity) == TYPE_NIL
	var identity: Variant = retained_identity
	if owns_identity:
		identity = _identity_script.new(_unit_script)
	elif typeof(identity) != TYPE_OBJECT or not is_instance_valid(identity) or identity.get_script() != _identity_script:
		return _bad("IDENTITY_CONTEXT")
	var configured: Dictionary = identity.configure(id_to_unit, graph.ordered)
	if not configured.ok: return _capture_failed(configured, identity, owns_identity)
	var records: Array = []
	var root_order: Array = []
	var active_order: Array = []
	for unit: Variant in graph.ordered:
		var entity_id: String = object_to_id[unit]
		var result: Dictionary = _factory.capture(unit, entity_id, content_version, object_to_id, identity.encode_identity)
		if not result.ok: return _capture_failed(result, identity, owns_identity)
		records.append(result.record)
		root_order.append(entity_id)
	for unit: Variant in graph.active: active_order.append(object_to_id[unit])
	var snapshot := {"schema": _graph_schema, "content_version": content_version,
		"root_order": root_order, "active_order": active_order, "records": records, "next_entity_id": str(battle.next_entity_id)}
	# Capture must enforce the same full-graph membership as file validation.
	# A held source with a missing live/captured role in Battle.units is not saved.
	if _graph_schema in [LEVEL3_SCHEMA, LEVEL1_SCHEMA, LEVEL6_SCHEMA, LEVEL2_SCHEMA, LEVEL7_SCHEMA, LEVEL4_SCHEMA, LEVEL5_SCHEMA, LEVEL8_SCHEMA]:
		var verified: Dictionary = validate(snapshot, content_version, level_record, mission_token, token_to_external, mission_events)
		if not verified.ok: return _capture_failed(verified, identity, owns_identity)
	var response := {"ok": true, "value": snapshot, "identity": identity, "complete_battle_restore": false}
	if _graph_schema in [LEVEL3_SCHEMA, LEVEL1_SCHEMA, LEVEL6_SCHEMA, LEVEL2_SCHEMA, LEVEL7_SCHEMA, LEVEL4_SCHEMA, LEVEL5_SCHEMA, LEVEL8_SCHEMA]: response["level_record"] = level_record
	return response

func _level1_external_tokens(level: Variant) -> Dictionary:
	return preload("res://scripts/run_level1_visual_state.gd").tokens(level)

func _level2_external_tokens(battle: Variant) -> Dictionary:
	if typeof(battle.level) != TYPE_OBJECT or not is_instance_valid(battle.level) or battle.level.get_script() != Jiang:
		return _bad("LEVEL2_INSTALLED_LEVEL_REQUIRED")
	var mission: Variant = battle.mission
	if typeof(mission) != TYPE_OBJECT or not is_instance_valid(mission) or mission.get_script() != preload("res://scripts/campaign_mission.gd") or not is_instance_valid(mission._buttons) or not mission._buttons is Node or mission._buttons.is_queued_for_deletion():
		return _bad("LEVEL2_MISSION_BUTTONS")
	var found: Variant = null
	for child: Node in mission._buttons.get_children():
		var meta: Variant = child.get_meta(&"campaign_presentation_v1", null)
		if typeof(meta) != TYPE_DICTIONARY: continue
		if typeof(meta.get("kind")) != TYPE_STRING: return _bad("LEVEL2_BUTTON_METADATA")
		if meta.kind != "level": continue
		if not child is Button or child.is_queued_for_deletion() or child.get_script() != null or typeof(meta.get("button_id")) != TYPE_STRING or meta.button_id not in mission.LEVEL_BUTTON_IDS.level2:
			return _bad("LEVEL2_DEPART_BUTTON")
		# Map locators belong to the mission, but only the departure control is a Level reference.
		if meta.button_id != "jiang_depart": continue
		if is_instance_valid(found): return _bad("LEVEL2_DEPART_BUTTON")
		found = child
	var button: Variant = battle.level.depart_button
	if is_instance_valid(button):
		if not is_same(button, found): return _bad("LEVEL2_DEPART_REFERENCE")
		return {"ok": true, "value": {button: "level2:depart"}}
	if is_instance_valid(found): return _bad("LEVEL2_DEPART_REFERENCE")
	return {"ok": true, "value": {}}

func _level5_external_tokens(battle: Variant) -> Dictionary:
	if typeof(battle.level) != TYPE_OBJECT or not is_instance_valid(battle.level) or battle.level.get_script() != Gao:
		return _bad("LEVEL5_INSTALLED_LEVEL_REQUIRED")
	var mission: Variant = battle.mission
	if typeof(mission) != TYPE_OBJECT or not is_instance_valid(mission) or mission.get_script() != preload("res://scripts/campaign_mission.gd") or not is_instance_valid(mission._buttons) or not mission._buttons is Node or mission._buttons.is_queued_for_deletion():
		return _bad("LEVEL5_MISSION_BUTTONS")
	var found: Variant = null
	for child: Node in mission._buttons.get_children():
		var meta: Variant = child.get_meta(&"campaign_presentation_v1", null)
		if typeof(meta) != TYPE_DICTIONARY: continue
		if typeof(meta.get("kind")) != TYPE_STRING: return _bad("LEVEL5_BUTTON_METADATA")
		if meta.kind != "level": continue
		if not child is Button or child.is_queued_for_deletion() or child.get_script() != null or typeof(meta.get("button_id")) != TYPE_STRING or meta.button_id not in mission.LEVEL_BUTTON_IDS.level5:
			return _bad("LEVEL5_END_BUTTON")
		# Only the end button is referenced by the Level. Escort is owned by Mission.
		if meta.button_id != "gao_end": continue
		if is_instance_valid(found): return _bad("LEVEL5_END_BUTTON")
		found = child
	var button: Variant = battle.level.end_button
	if is_instance_valid(button):
		if not is_same(button, found): return _bad("LEVEL5_END_REFERENCE")
		return {"ok": true, "value": {button: "level5:end"}}
	if is_instance_valid(found): return _bad("LEVEL5_END_REFERENCE")
	return {"ok": true, "value": {}}

func _level7_external_tokens(battle: Variant) -> Dictionary:
	if typeof(battle.level) != TYPE_OBJECT or not is_instance_valid(battle.level) or battle.level.get_script() != Kuai:
		return _bad("LEVEL7_INSTALLED_LEVEL_REQUIRED")
	var registered: Dictionary = preload("res://scripts/run_level7_visual_state.gd").tokens(battle.level, battle.fx_root)
	if not registered.ok: return registered
	return {"ok": true, "value": registered.external_to_token}

# Structural index only; does not certify a Unit or allocate one. The Level
# reference decoder needs this before its trusted role map can be constructed.
func validate_index(snapshot: Variant, content_version: String) -> Dictionary:
	if _factory == null: return _bad("MODULE_CONFIGURATION")
	if not _scope_error.is_empty(): return _bad(_scope_error)
	if not _version(content_version): return _bad("CONTENT_VERSION")
	if not _fields(snapshot, GRAPH_FIELDS): return _bad("GRAPH_FIELDS")
	if typeof(snapshot.schema) != TYPE_STRING or snapshot.schema != _graph_schema: return _bad("GRAPH_SCHEMA")
	if typeof(snapshot.content_version) != TYPE_STRING or snapshot.content_version != content_version:
		return _bad("CONTENT_VERSION")
	if not _next_id(snapshot.next_entity_id): return _bad("NEXT_ENTITY_ID")
	var next_id: int = String(snapshot.next_entity_id).to_int()
	for field: String in ["root_order", "active_order", "records"]:
		if typeof(snapshot[field]) != TYPE_ARRAY or snapshot[field].size() > MAX_UNITS: return _bad("GRAPH_ARRAY", field)
	if snapshot.records.size() != snapshot.root_order.size(): return _bad("RECORD_COUNT")
	var known: Dictionary = {}
	for entity_id: Variant in snapshot.root_order:
		if not _id(entity_id): return _bad("ENTITY_ID")
		if String(entity_id).to_int() >= next_id: return _bad("ENTITY_COUNTER_BOUND")
		if known.has(entity_id): return _bad("ROOT_ID_DUPLICATE")
		known[entity_id] = true
	var active_seen: Dictionary = {}
	for entity_id: Variant in snapshot.active_order:
		if not _id(entity_id) or not known.has(entity_id): return _bad("ACTIVE_ID_UNKNOWN")
		if active_seen.has(entity_id): return _bad("ACTIVE_ID_DUPLICATE")
		active_seen[entity_id] = true
	return {"ok": true, "known_ids": known, "next_entity_id": next_id, "index_only": true}

func validate(snapshot: Variant, content_version: String, level_record: Variant = null,
		mission_token: String = "", external_tokens: Dictionary = {}, mission_events: Variant = null) -> Dictionary:
	var indexed: Dictionary = validate_index(snapshot, content_version)
	if not indexed.ok: return indexed
	var known: Dictionary = indexed.known_ids
	var next_id: int = indexed.next_entity_id
	var selected: Dictionary = _select_factory(level_record, content_version, known, next_id, mission_token, external_tokens)
	if not selected.ok: return selected
	var states: Dictionary = {}
	# Validate every record before any Unit or tombstone is allocated. The inner
	# codec bounds each record; outer RunSession must additionally bound file bytes.
	var identity: Variant = _identity_script.new(_unit_script)
	var declared: Dictionary = identity.declare_entities(known)
	if not declared.ok:
		identity.dispose()
		return declared
	for index in range(snapshot.records.size()):
		var record: Variant = snapshot.records[index]
		if typeof(record) != TYPE_DICTIONARY or typeof(record.get("entity_id")) != TYPE_STRING or record.entity_id != snapshot.root_order[index]:
			identity.dispose()
			return _bad("RECORD_ORDER", str(index))
		var result: Dictionary = _factory.validate(record, content_version, known, identity.validate_identity)
		if not result.ok:
			identity.dispose()
			return _bad("UNIT_" + String(result.get("code", "INVALID")), str(index) + ":" + String(result.get("field", "")))
		states[record.entity_id] = result
	if _graph_schema in [LEVEL5_SCHEMA,LEVEL8_SCHEMA]:
		var membership: Dictionary = _factory.validate_level5_membership(states,snapshot.active_order) if _graph_schema == LEVEL5_SCHEMA else _factory.validate_level8_membership(states,snapshot.active_order)
		if not membership.ok:
			identity.dispose();return membership
	elif _graph_schema == LEVEL4_SCHEMA:
		var membership: Dictionary = _factory.validate_level4_membership(states, snapshot.active_order)
		if not membership.ok:
			identity.dispose()
			return membership
	elif _graph_schema == LEVEL3_SCHEMA:
		var membership: Dictionary = _factory.validate_level3_membership(states, snapshot.active_order)
		if not membership.ok:
			identity.dispose()
			return membership
	elif _graph_schema == LEVEL1_SCHEMA:
		var hg_membership: Dictionary = _factory.validate_level1_membership(states, snapshot.active_order, mission_events)
		if not hg_membership.ok:
			identity.dispose()
			return hg_membership
	elif _graph_schema == LEVEL6_SCHEMA:
		var pine_membership: Dictionary = _factory.validate_level6_membership(states, snapshot.active_order)
		if not pine_membership.ok:
			identity.dispose()
			return pine_membership
	elif _graph_schema == LEVEL2_SCHEMA:
		var jiang_membership: Dictionary = _factory.validate_level2_membership(states, snapshot.active_order)
		if not jiang_membership.ok:
			identity.dispose()
			return jiang_membership
	elif _graph_schema == LEVEL7_SCHEMA:
		var kuai_membership: Dictionary = _factory.validate_level7_membership(states, snapshot.active_order)
		if not kuai_membership.ok:
			identity.dispose()
			return kuai_membership
	identity.dispose()
	# Deep copy only after the bounded inner codec has rejected cycles/invalid trees.
	return {"ok": true, "value": snapshot.duplicate(true), "known_ids": known, "next_entity_id": next_id}

func _restore_failed(error: Dictionary, created: Array, identity: Variant = null) -> Dictionary:
	# Only newly created, never-attached Units enter this list; source graph excluded.
	if identity != null: identity.dispose()
	var freed: int = 0
	for unit: Variant in created:
		if is_instance_valid(unit):
			unit.free()
			freed += 1
	return {"ok": false, "code": error.get("code", "RESTORE_FAILED"), "field": error.get("field", ""),
		"created_count": created.size(), "freed_count": freed, "battle_modified": false}

func prepare(snapshot: Variant, content_version: String, battle: Variant, game_map: Variant,
		level_record: Variant = null, mission_token: String = "", external_tokens: Dictionary = {}, mission_events: Variant = null) -> Dictionary:
	var destination: Dictionary = _destination(battle, game_map)
	if not destination.ok: return _restore_failed(destination, [])
	var checked: Dictionary = validate(snapshot, content_version, level_record, mission_token, external_tokens, mission_events)
	if not checked.ok: return _restore_failed(checked, [])
	var saved: Dictionary = checked.value
	var identity: Variant = _identity_script.new(_unit_script)
	var declared: Dictionary = identity.declare_entities(checked.known_ids)
	if not declared.ok: return _restore_failed(declared, [], identity)
	var created: Array = []
	var id_to_unit: Dictionary = {}
	var object_to_id: Dictionary = {}
	var activation_plan: Array = []
	for record: Dictionary in saved.records:
		var shell: Dictionary = _factory.instantiate(record, content_version, checked.known_ids, identity.validate_identity)
		if not shell.ok: return _restore_failed(shell, created, identity)
		created.append(shell.unit)
		id_to_unit[shell.entity_id] = shell.unit
		object_to_id[shell.unit] = shell.entity_id
		activation_plan.append({"entity_id": shell.entity_id, "unit": shell.unit, "activation": shell.activation})
	var configured: Dictionary = identity.configure(id_to_unit, created)
	if not configured.ok: return _restore_failed(configured, created, identity)
	var expired: Variant = identity.expired_unit() if not created.is_empty() else null
	for index in range(created.size()):
		var bound: Dictionary = _factory.bind(created[index], saved.records[index], content_version, id_to_unit,
			battle, game_map, identity.decode_identity, identity.validate_identity, expired)
		if not bound.ok: return _restore_failed(bound, created, identity)
	# Unit binding is complete, but the outer Battle/effect transaction still uses
	# this same identity. Caller releases all tombstones only after every graph has
	# bound, then attaches/activates while the complete-step barrier remains held.
	var active: Array = []
	for entity_id: String in saved.active_order: active.append(id_to_unit[entity_id])
	return {"ok": true, "units_in_root_order": created, "active_units": active,
		"id_to_unit": id_to_unit, "object_to_id": object_to_id, "activation_plan": activation_plan,
		"identity": identity, "expired_unit": expired, "attached": false, "activated": false,
		"tombstones_released": false,
		"pending_battle_fields": {"next_entity_id": checked.next_entity_id}, "entity_allocator_installed": false,
		"pending_battle_signals": ["died", "story_resolved"], "complete_battle_restore": false}
