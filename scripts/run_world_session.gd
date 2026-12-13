extends RefCounted
## Internal save/install transaction for official classic worlds and durable local runs.
## Trusted identity/runtime are provided by the current installation, never the slot.
## SDK dispatch and normal player entry remain separate integration gates.
const Core = preload("res://scripts/run_battle_world_core.gd")
const Store = preload("res://scripts/run_slot_store.gd")
const Codec = preload("res://scripts/run_state_value_codec.gd")
const SteamScript = preload("res://scripts/steam_service.gd")
const MenuScript = preload("res://scripts/menu.gd")
const CampaignScript = preload("res://scripts/campaign.gd")
const SettingsScript = preload("res://scripts/settings.gd")
const LocalLifecycle = preload("res://scripts/run_local_lifecycle.gd")
const CampaignLifecycle = preload("res://scripts/run_campaign_local_lifecycle.gd")
const Profiles = preload("res://scripts/run_official_restore_profile.gd")
const SaveVersion := preload("res://scripts/run_campaign_save_version.gd")
const FLAGS := {"skirmish": true, "skirmish_ai": false, "arena": false, "custom_defense": false, "scenario": false, "defense_waves": 30, "defense_random": false}
const ALL_CAMPAIGN_FLAGS := ["current", "skirmish", "skirmish_ai", "arena", "custom_defense", "scenario", "defense_waves", "defense_random"]
enum RestoreEntry { INTERNAL, PLAYER_MENU, QA_MENU }
var _core: RefCounted
var _store: RefCounted
var _trusted: Dictionary
var _run_identity: Dictionary
var _runtime: Dictionary
var _packet: Dictionary = {}
var _old_scene: Node
var _steam_lease: Dictionary = {}
var _campaign_before: Dictionary = {}
var _settings_before: Dictionary = {}
var _campaign_applied := false
var _canvas_before := Transform2D.IDENTITY
var _slot_sha := ""
var _retrying_checkpoint := false
var _phase := "new"
var _save_source: WeakRef
var _save_lease: Dictionary = {}
var _save_clock: Dictionary = {}
var _slot_root := ""
var _local_receipt: RefCounted

func _init(trusted: Dictionary, runtime: Dictionary, slot_root := "user://continue/v1") -> void:
	_trusted = trusted.duplicate(true)
	_run_identity = _trusted
	_runtime = runtime
	_core = Core.new(trusted, runtime)
	_store = Store.new(slot_root)
	_slot_root = slot_root

func _bad(code: String) -> Dictionary:
	return {"ok": false, "code": code}

func _new_local_receipt(run_token: String, context: Dictionary) -> RefCounted:
	if Profiles.is_official_campaign_context(context):
		return CampaignLifecycle.new(run_token, _slot_root, context, _run_identity, _campaign().cloud_owner)
	return LocalLifecycle.new(run_token, _slot_root)

func _local_scope(receipt: Variant, context: Dictionary) -> Dictionary:
	if typeof(receipt) != TYPE_OBJECT or not is_instance_valid(receipt) or not receipt is RefCounted:
		return _bad("LOCAL_LIFECYCLE_SCRIPT")
	var official_campaign: bool = Profiles.is_official_campaign_context(context)
	var expected_script: Script = CampaignLifecycle if official_campaign else LocalLifecycle
	if receipt.get_script() != expected_script: return _bad("LOCAL_LIFECYCLE_SCRIPT")
	if not LocalLifecycle._hex(receipt.token, 32): return _bad("LOCAL_BINDING_TOKEN")
	if official_campaign and not receipt.matches_scope(context, _run_identity, _campaign().cloud_owner):
		return _bad("LOCAL_CAMPAIGN_SCOPE_CHANGED")
	if not official_campaign and context != LocalLifecycle.CONTEXT: return _bad("CLASSIC_CONTEXT_REQUIRED")
	var expected_receipt: RefCounted = _new_local_receipt(receipt.token, context)
	if receipt.directory.is_empty() or receipt.directory != expected_receipt.directory:
		return _bad("LOCAL_LIFECYCLE_SCOPE")
	return {"ok":true}

func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree

func _campaign() -> Node:
	return _tree().root.get_node("Campaign")

func _settings() -> Node:
	return _tree().root.get_node("Settings")

func _steam() -> Node:
	return _tree().root.get_node("SteamService")

func _lease() -> Dictionary:
	var steam := _steam()
	if steam.get_script() != SteamScript or (steam._active_run != 0 and steam._local_runs == null): return _bad("PERSISTENT_STEAM_BINDING_REQUIRED")
	return {"ok": true, "active": steam._active_run, "counter": steam._run_counter, "account": steam.account, "available": steam.available, "ready": steam.stats_ready, "context": steam._context.duplicate(true), "local": steam._local_runs, "token": "" if steam._local_runs == null else steam._local_runs._token}

func save_held(source: Variant, retained_identity: Variant = null, expected_slot: Dictionary = {}) -> Dictionary:
	if _phase != "new": return _bad("SESSION_ALREADY_USED")
	if not expected_slot.is_empty():
		var matching: Dictionary = _store.check_expected(expected_slot)
		if not matching.ok: return matching
	if not is_instance_valid(source) or source.get_script() != Core.B or source != _tree().current_scene or source.get_parent() != _tree().root: return _bad("CURRENT_BATTLE_REQUIRED")
	if not _tree().paused or Engine.is_in_physics_frame(): return _bad("PAUSED_SAVE_REQUIRED")
	if _campaign().get_script() != CampaignScript: return _bad("CAMPAIGN_REQUIRED")
	var official_campaign: bool = Profiles.is_official_campaign_context(source._official_context)
	if official_campaign:
		if not Profiles.is_official_campaign_context(SteamRunPolicy.classify(_campaign(), source.level)): return _bad("CAMPAIGN_CONTEXT_REQUIRED")
	else:
		if SteamRunPolicy.classify(_campaign(), source.level) != Store.CONTEXT or source._official_context != Store.CONTEXT: return _bad("CLASSIC_CONTEXT_REQUIRED")
	if _settings().get_script() != SettingsScript: return _bad("SETTINGS_REQUIRED")
	var lease := _lease()
	if not lease.ok or source._steam_run_id != lease.active: return _bad("PERSISTENT_STEAM_BINDING_REQUIRED")
	if source._steam_run_id != 0 and lease.context != source._official_context: return _bad("PERSISTENT_STEAM_BINDING_REQUIRED")
	var run := SaveVersion.for_battle(source, _trusted)
	if not run.ok: return run
	_run_identity = run.identity
	if run.legacy:
		_core.dispose()
		_core = Core.new(_run_identity, _runtime)
	var captured: Dictionary = _core.capture(source, retained_identity)
	if not captured.ok: return captured
	var options := {}
	for name in Store.OPTIONS: options[name] = _campaign().get(name)
	var encoded_options: Dictionary = Codec.new().encode(options)
	var session_settings := {}
	for name in Store.SESSION_SETTINGS: session_settings[name] = _settings().get(name)
	var encoded_settings: Dictionary = Codec.new().encode(session_settings)
	var root_node: Dictionary = Codec.new().encode(_core._visuals(source)._read_node(source))
	if retained_identity == null: captured.identity.dispose()
	if not encoded_options.ok: return encoded_options
	if not encoded_settings.ok: return encoded_settings
	if not root_node.ok: return root_node
	var binding := {}
	if source._steam_run_id != 0:
		var bound: Dictionary = _steam()._persistent_binding(source._steam_run_id, source._official_context, source._steam_valid_kills)
		if not bound.ok: return bound
		binding = bound.binding
		if official_campaign:
			if binding.owner != _campaign().cloud_owner: return _bad("CAMPAIGN_STEAM_PROFILE_OWNER_REQUIRED")
			if source._continue_receipt == null:
				source._continue_receipt = _new_local_receipt(binding.token, source._official_context)
			var receipt_check: Dictionary = _local_scope(source._continue_receipt, source._official_context)
			if not receipt_check.ok or source._continue_receipt.token != binding.token: return _bad("CAMPAIGN_CREDITED_TOKEN_CHANGED")
			var begun: Dictionary = source._continue_receipt.binding()
			if not begun.ok: return begun
	else:
		if source._continue_receipt == null:
			source._continue_receipt = _new_local_receipt(Crypto.new().generate_random_bytes(16).hex_encode(), source._official_context)
		var receipt_check: Dictionary = _local_scope(source._continue_receipt, source._official_context)
		if not receipt_check.ok: return receipt_check
		var bound: Dictionary = source._continue_receipt.binding()
		if not bound.ok: return bound
		binding = bound.binding
	var slot_schema: String = Store.CAMPAIGN_SCHEMA if official_campaign else Store.SCHEMA
	var packet := {"schema": slot_schema, "generation": 0, "context": source._official_context.duplicate(true), "binding": binding, "resume_paused": source._save_barrier._was_paused, "options": encoded_options.value, "session_settings": encoded_settings.value, "root_node": root_node.value, "world": captured.record}
	var clock: Dictionary = source._run_clock.capture()
	if not clock.ok: return clock
	var written: Dictionary = _store.write_slot(packet, expected_slot)
	if not written.ok:
		if written.get("pending_save", false):
			_phase = "save_pending"
			_save_source = weakref(source)
			_save_lease = lease.duplicate(true)
			_save_clock = clock.record.duplicate(true)
		return written
	_phase = "saved"
	return {"ok": true, "generation": written.generation, "file_sha256": written.file_sha256, "source_retained": true, "source_held": source._save_barrier.health().ok}

func has_pending_save() -> bool:
	return _phase == "save_pending" and _store.has_pending_write()

func pending_save_status() -> Dictionary:
	return _store.pending_write_status()

func _pending_save_refused(code: String) -> Dictionary:
	return {"ok": false, "code": code, "pending_save": has_pending_save(), "retryable": false, "unsafe": true, "restart_required": true}

func retry_pending_save(source: Variant) -> Dictionary:
	# Keep this Session and the original Battle HELD after a pending write. A
	# later running battle must never quit based on an older frozen proposal.
	if not has_pending_save(): return _bad("NO_PENDING_SAVE")
	if not is_instance_valid(source) or _save_source == null or _save_source.get_ref() != source or source.get_script() != Core.B or source != _tree().current_scene or source.get_parent() != _tree().root: return _pending_save_refused("PENDING_SAVE_SOURCE_CHANGED")
	if not _tree().paused or Engine.is_in_physics_frame() or source._save_barrier == null or source._save_barrier.state != source._save_barrier.State.HELD: return _pending_save_refused("PENDING_SAVE_HOLD_LOST")
	var held: Dictionary = source._save_barrier.health()
	if not held.ok: return _pending_save_refused(held.code)
	var clock: Dictionary = source._run_clock.capture()
	if not clock.ok or clock.record != _save_clock: return _pending_save_refused("PENDING_SAVE_CLOCK_CHANGED")
	if _lease() != _save_lease: return _pending_save_refused("PENDING_SAVE_STEAM_CHANGED")
	var written: Dictionary = _store.retry_pending_write()
	if not written.ok: return written
	_phase = "saved"
	_save_source = null; _save_lease.clear(); _save_clock.clear()
	return {"ok": true, "generation": written.generation, "file_sha256": written.file_sha256, "source_retained": true, "source_held": true, "owned_retry": true}

func _restore_packet_scope(packet: Dictionary, player_entry: bool, lease: Dictionary) -> Dictionary:
	if player_entry and packet.context != Store.CONTEXT and not Profiles.is_player_campaign_context(packet.context):
		return _bad("CONTINUE_CONTEXT_NOT_RELEASED")
	var run := SaveVersion.resolve(packet.context, packet.world.content_version, packet.world.engine_sha256, _trusted)
	if not run.ok: return run
	if packet.binding.kind == "steam":
		if not lease.available or packet.binding.owner != lease.account or not _steam().ensure_account(): return _bad("ACCOUNT_MISMATCH")
		if Profiles.is_official_campaign_context(packet.context) and packet.binding.owner != _campaign().cloud_owner:
			return _bad("CAMPAIGN_STEAM_PROFILE_OWNER_REQUIRED")
	return run

func _read_restore_slot(player_entry: bool, lease: Dictionary) -> Dictionary:
	if not Profiles.trusted_identity(_trusted): return _bad("WORLD_CORE_IDENTITY")
	var read: Dictionary = _store.read_slot()
	if not read.ok and read.code == "RECOVERY_REQUIRED":
		# Inspect only, then authorize the exact verified head/pending document.
		# Neither the public scope gate nor account/install rejection may claim a
		# foreign slot. recover(plan) still performs its own fresh owner/CAS checks.
		var plan: Dictionary = _store.inspect_recovery()
		if not plan.ok: return plan
		var candidate: Dictionary = _store._verified("receipt.pending") if plan.action == "forward_pending" else _store._chain()
		if not candidate.ok: return candidate
		if candidate.revision == 0:
			# A first-save owner can die before any packet exists. Preserve the
			# original read_slot(true) cleanup contract without inventing a scope:
			# only this exact empty head + owner-only inventory may be reclaimed.
			if plan.action != "release_committed_lock" or plan.head_revision != 0 \
				or plan.head_sha256 != Store.ZERO or candidate.file_sha256 != Store.ZERO \
				or not candidate.document.is_empty() or plan.inventory.size() != 2 \
				or not plan.inventory.has_all(["writing/", "writing/owner.json"]): return _bad("SLOT_CHANGED")
			var empty_recovered: Dictionary = _store.recover(plan)
			if not empty_recovered.ok: return empty_recovered
			if empty_recovered.revision != 0 or empty_recovered.file_sha256 != Store.ZERO \
				or not empty_recovered.document.is_empty(): return _bad("SLOT_CHANGED")
			return _bad("NO_SLOT")
		if plan.action == "forward_pending":
			if candidate.revision != plan.head_revision + 1 or candidate.previous != plan.head_sha256 \
				or candidate.file_sha256 != plan.inventory.get("receipt.pending", ""): return _bad("SLOT_CHANGED")
		elif plan.action == "release_committed_lock":
			if candidate.revision != plan.head_revision or candidate.file_sha256 != plan.head_sha256 \
				or candidate.file_sha256 != plan.inventory.get("record_%010d.json" % candidate.revision, ""): return _bad("SLOT_CHANGED")
		else: return _bad("SLOT_RECOVERY_ACTION")
		var admitted: Dictionary = _restore_packet_scope(candidate.document,player_entry,lease)
		if not admitted.ok: return admitted
		read = _store.recover(plan)
		if not read.ok: return read
		if read.revision != candidate.revision or read.file_sha256 != candidate.file_sha256 \
			or read.document != candidate.document: return _bad("SLOT_CHANGED")
	if not read.ok: return read
	var final_scope: Dictionary = _restore_packet_scope(read.document,player_entry,lease)
	return read if final_scope.ok else final_scope

func prepare_restore(scene: Node, entry := RestoreEntry.INTERNAL, checkpoint_sha := "") -> Dictionary:
	if _phase != "new": return _bad("SESSION_ALREADY_USED")
	if not is_instance_valid(scene) or not scene.is_inside_tree() or scene != _tree().current_scene or scene.get_parent() != _tree().root or scene.is_queued_for_deletion(): return _bad("CURRENT_MENU_REQUIRED")
	_retrying_checkpoint = not checkpoint_sha.is_empty()
	if _retrying_checkpoint:
		if scene.get_script() != Core.B or scene.phase != scene.Phase.END or entry != RestoreEntry.PLAYER_MENU \
			or not Profiles.is_player_campaign_context(scene._official_context):
			return _bad("CHECKPOINT_SOURCE_CHANGED")
	elif scene.get_script() != MenuScript: return _bad("CURRENT_MENU_REQUIRED")
	if not _tree().paused or Engine.is_in_physics_frame(): return _bad("PAUSED_RESTORE_REQUIRED")
	var lease := _lease()
	if not lease.ok: return lease
	if lease.active != (scene._steam_run_id if _retrying_checkpoint else 0): return _bad("ACTIVE_STEAM_RUN")
	if _campaign().get_script() != CampaignScript: return _bad("CAMPAIGN_REQUIRED")
	if _settings().get_script() != SettingsScript: return _bad("SETTINGS_REQUIRED")
	# A retry can only read the exact checkpoint already installed in this battle.
	# A different or pending slot still uses the main menu's normal recovery path.
	var read: Dictionary = _store.read_slot() if _retrying_checkpoint else _read_restore_slot(entry == RestoreEntry.PLAYER_MENU,lease)
	if not read.ok: return read
	if _retrying_checkpoint:
		if read.file_sha256 != checkpoint_sha or read.document.context != scene._official_context:
			return _bad("SLOT_CHANGED")
		var admitted := _restore_packet_scope(read.document, true, lease)
		if not admitted.ok: return admitted
		if (read.document.binding.kind == "steam") != (lease.active != 0):
			return _bad("CHECKPOINT_SOURCE_CHANGED")
		if lease.active != 0:
			if read.document.binding.token != lease.token or read.document.context != lease.context:
				return _bad("CHECKPOINT_SOURCE_CHANGED")
			var durable: Dictionary = _steam()._checkpoint_persistent_run()
			if not durable.ok: return durable
	_packet = read.document; _slot_sha = read.file_sha256
	var version := SaveVersion.resolve(_packet.context, _packet.world.content_version, _packet.world.engine_sha256, _trusted)
	if not version.ok: return version
	_run_identity = version.identity
	var campaign := Profiles.is_official_campaign_context(_packet.context)
	# Public scope and account/install identity were checked before any recovery
	# mutation. Mount still rechecks this complete packet and its original SHA.
	if _packet.binding.kind == "steam" and Profiles.is_official_campaign_context(_packet.context):
		if _packet.binding.owner != _campaign().cloud_owner: return _bad("CAMPAIGN_STEAM_PROFILE_OWNER_REQUIRED")
		_local_receipt = _new_local_receipt(_packet.binding.token, _packet.context)
		var marker: Dictionary = _local_receipt.prepare_credited_resume(_packet.binding.token, _packet.binding.owner)
		if not marker.ok: return marker
	if _packet.binding.kind == "uncredited":
		_local_receipt = _new_local_receipt(_packet.binding.token, _packet.context)
		var receipt_check: Dictionary = _local_scope(_local_receipt, _packet.context)
		if not receipt_check.ok: return receipt_check
		var local_plan: Dictionary = _local_receipt.prepare_resume(_packet.binding)
		if not local_plan.ok: return local_plan
	if campaign and (entry != RestoreEntry.INTERNAL or _packet.context in [Profiles.LIAN_CONTEXT, Profiles.GAO_CONTEXT, Profiles.DAMING_CONTEXT]):
		# The installed profile has already limited this id to the eight chapters.
		var factory: Script = load("res://scripts/run_%s_world_factory.gd" % _packet.context.level_id)
		var runtime: Dictionary = factory.prepare_runtime(_trusted)
		if not runtime.ok: return runtime
		_core.dispose()
		_core = Core.new(_run_identity, runtime.runtime)
	elif version.legacy:
		_core.dispose()
		_core = Core.new(_run_identity, _runtime)
	var prepared: Dictionary = _core.prepare(_packet.world)
	if not prepared.ok: return prepared
	if _packet.binding.kind == "steam":
		var retry_source: Node = scene if _retrying_checkpoint else null
		var binding_plan: Dictionary = _steam()._prepare_persistent_resume(_packet.binding, _packet.context, _core._battle._steam_valid_kills, retry_source)
		if not binding_plan.ok: _core.dispose(); return binding_plan
	_old_scene = scene; _steam_lease = lease
	_canvas_before = _tree().root.canvas_transform
	for name in ALL_CAMPAIGN_FLAGS: _campaign_before[name] = _campaign().get(name)
	for name in Store.OPTIONS: _campaign_before[name] = _campaign().get(name)
	for name in Store.SESSION_SETTINGS: _settings_before[name] = _settings().get(name)
	_phase = "prepared"
	return {"ok": true, "generation": _packet.generation, "menu_retained": true, "battle": _core._battle, "campaign": campaign}

func _rollback(reason: Dictionary) -> Dictionary:
	_core.dispose(); _phase = "failed"
	if _campaign_applied:
		for name in _campaign_before: _campaign().set(name, _campaign_before[name])
		for name in _settings_before: _settings().set(name, _settings_before[name])
		_tree().root.canvas_transform = _canvas_before
		_campaign_applied = false
	return {"ok": false, "code": reason.get("code", "RESTORE_FAILED"), "menu_retained": is_instance_valid(_old_scene)}

func stage_mount() -> Dictionary:
	if _phase != "prepared": return _bad("RESTORE_NOT_PREPARED")
	if not _tree().paused or Engine.is_in_physics_frame() or not is_instance_valid(_old_scene) or _tree().current_scene != _old_scene or _old_scene.get_parent() != _tree().root or _old_scene.is_queued_for_deletion(): return _rollback(_bad("MENU_CHANGED"))
	if _lease() != _steam_lease: return _rollback(_bad("STEAM_LEASE_CHANGED"))
	for name in _campaign_before:
		if _campaign().get(name) != _campaign_before[name]: return _rollback(_bad("CAMPAIGN_CHANGED"))
	if _settings().get_script() != SettingsScript: return _rollback(_bad("SETTINGS_REQUIRED"))
	for name in _settings_before:
		if _settings().get(name) != _settings_before[name]: return _rollback(_bad("SETTINGS_CHANGED"))
	var latest: Dictionary = _store.read_slot()
	if not latest.ok or latest.file_sha256 != _slot_sha or latest.document != _packet: return _rollback(_bad("SLOT_CHANGED"))
	if _local_receipt != null and _packet.binding.kind == "steam":
		var receipt_check: Dictionary = _local_scope(_local_receipt, _packet.context)
		if not receipt_check.ok: return _rollback(receipt_check)
		var marker: Dictionary = _local_receipt.prepare_credited_resume(_packet.binding.token, _packet.binding.owner)
		if not marker.ok: return _rollback(marker)
	if _local_receipt != null and _packet.binding.kind == "uncredited":
		var receipt_check: Dictionary = _local_scope(_local_receipt, _packet.context)
		if not receipt_check.ok: return _rollback(receipt_check)
		var local_plan: Dictionary = _local_receipt.prepare_resume(_packet.binding)
		if not local_plan.ok: return _rollback(local_plan)
	var options: Dictionary = Codec.new().decode(_packet.options)
	var settings: Dictionary = Codec.new().decode(_packet.session_settings)
	var node: Dictionary = Codec.new().decode(_packet.root_node)
	if not options.ok or not settings.ok or not node.ok: return _rollback(_bad("PACKET_CHANGED"))
	var official_campaign: bool = Profiles.is_official_campaign_context(_packet.context)
	var flags_to_apply: Dictionary = {}
	if official_campaign:
		var flags_result: Dictionary = Profiles.install_flags(Profiles.normalize_context(_packet.context).profile_id)
		if not flags_result.ok: return _rollback(flags_result)
		flags_to_apply = flags_result.flags
	else:
		flags_to_apply = Profiles.CLASSIC_FLAGS
	for name in flags_to_apply: _campaign().set(name, flags_to_apply[name])
	for name in Store.OPTIONS: _campaign().set(name, options.value[name])
	for name in Store.SESSION_SETTINGS: _settings().set(name, settings.value[name])
	_campaign_applied = true
	var mounted: Dictionary = _core.mount_disabled(_tree().root)
	if not mounted.ok: return _rollback(mounted)
	var battle: Node = _core._battle
	battle._official_context = _packet.context.duplicate(true)
	battle._steam_run_id = 0
	battle._continue_receipt = _local_receipt
	_phase = "mounted"
	return {"ok": true, "battle": battle, "requires_same_turn_install_and_activate": mounted.requires_same_turn_install_and_activate, "presentation_module": mounted.presentation_module}

func finish_presentation_layout() -> Dictionary:
	return _core.finish_presentation_layout()

func commit_restore() -> Dictionary:
	if _phase == "prepared":
		var staged: Dictionary = stage_mount()
		if not staged.ok: return staged
	if _phase != "mounted": return _bad("RESTORE_NOT_PREPARED")
	if not _tree().paused or Engine.is_in_physics_frame() or not is_instance_valid(_old_scene) or _tree().current_scene != _old_scene or _old_scene.get_parent() != _tree().root or _old_scene.is_queued_for_deletion(): return _rollback(_bad("MENU_CHANGED"))
	if _retrying_checkpoint and _lease() != _steam_lease: return _rollback(_bad("STEAM_LEASE_CHANGED"))
	if _core._is_official_campaign() and _core._presentation_module != null and not _core._presentation_module._layout_done:
		return _bad("PRESENTATION_LAYOUT_REQUIRED")
	var node: Dictionary = Codec.new().decode(_packet.root_node)
	if not node.ok: return _rollback(_bad("PACKET_CHANGED"))
	var battle: Node = _core._battle
	var activated: Dictionary = _core.activate_components(node.value)
	if not activated.ok: return _rollback(activated)
	var binding_plan := {}
	if _packet.binding.kind == "steam":
		var retry_source: Node = _old_scene if _retrying_checkpoint else null
		binding_plan = _steam()._prepare_persistent_resume(_packet.binding, _packet.context, battle._steam_valid_kills, retry_source)
		if not binding_plan.ok: return _rollback(binding_plan)
	var owned: Dictionary = _core.handoff_world()
	if not owned.ok: return _rollback(owned)
	if not binding_plan.is_empty():
		_steam()._install_persistent_resume(binding_plan)
		battle._steam_run_id = binding_plan.handle
	_steam()._context = _packet.context.duplicate(true)
	_tree().current_scene = battle
	_old_scene.free(); _old_scene = null
	match _packet.context.get("level_id", ""):
		"level6": battle.level.refresh_forest_checkpoint(battle)
		"level1": battle.level.refresh_restored_withdrawal(battle)
		"level5": battle.level.refresh_restored_liu_return(battle)
		"level7": battle.level.refresh_road_controls(battle)
	if not node.value.name.is_empty(): battle.name = node.value.name
	battle._install_target_cursor()
	Engine.time_scale = _tree().root.get_node("Settings").game_speed
	_phase = "installed"
	_tree().paused = _packet.resume_paused
	return {"ok": true, "battle": battle, "identity": owned.identity, "generation": _packet.generation,
		"slot_file_sha256": _slot_sha, "steam_credit": not binding_plan.is_empty(), "steam_published": false, "paused": _tree().paused}

func commit_restore_async(max_layout_frames := 12) -> Dictionary:
	if _phase == "new": return _bad("RESTORE_NOT_PREPARED")
	if _phase == "prepared":
		var staged: Dictionary = stage_mount()
		if not staged.ok: return staged
	if _phase != "mounted": return _bad("RESTORE_NOT_PREPARED")
	if _core._is_official_campaign():
		var layout_ok := false
		for frame: int in range(max_layout_frames):
			await _tree().process_frame
			var res: Dictionary = finish_presentation_layout()
			if res.ok:
				layout_ok = true
				break
			if res.code != "PRESENTATION_LAYOUT_PENDING":
				return _rollback(res)
		if not layout_ok:
			return _rollback(_bad("PRESENTATION_LAYOUT_TIMEOUT"))
	return commit_restore()

func dispose() -> Dictionary:
	# The caller must retain this object when this refusal is returned. Dropping
	# the final reference would discard the only live token for this write.
	if has_pending_save(): return _pending_save_refused("PENDING_SAVE_RETAIN_SESSION")
	if _phase != "installed":
		_core.dispose()
		if _campaign_applied:
			for name in _campaign_before: _campaign().set(name, _campaign_before[name])
			for name in _settings_before: _settings().set(name, _settings_before[name])
			_tree().root.canvas_transform = _canvas_before
			_campaign_applied = false
	_old_scene = null; _packet.clear()
	return {"ok": true}
