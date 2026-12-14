extends CanvasLayer
## Normal-scene save/continue orchestration. Player scope is explicitly selected
## below; internal campaign adapters are not automatically public.
## QA uses the same transactions in an isolated, Steam-disabled profile.
signal operation_finished(result: Dictionary)
const PLAYER_ENTRY_ENABLED := true
const Slot = preload("res://scripts/run_slot_store.gd")
const Session = preload("res://scripts/run_world_session.gd")
const ContentIdentity = preload("res://scripts/run_content_identity.gd")
const CampaignCoordinator = preload("res://scripts/run_campaign_progress_coordinator.gd")
const CampaignLifecycle = preload("res://scripts/run_campaign_local_lifecycle.gd")
const CampaignStartup = preload("res://scripts/run_campaign_startup_scan.gd")
const ConfigTransaction = preload("res://scripts/run_campaign_cfg_transaction.gd")
const ProgressGate = preload("res://scripts/run_campaign_progress_gate.gd")
const SaveVersion := preload("res://scripts/run_campaign_save_version.gd")
enum Phase { IDLE, CONFIRM, SAVING, RESTORING, ERROR, EXITING, EXIT_CONFIRM, SETTLING, CHECKPOINT }
var phase := Phase.IDLE
var last_result: Dictionary = {}
var _source: Node
var _restore_scan: RefCounted
var _expected: Dictionary = {}
var _session: RefCounted
var _overlay: Control
var _graph: RefCounted
var _graph_owner: WeakRef
var _restored_slot_sha := ""
var _before_paused := false
var _menu_buttons: Array = []
var _terminal: Dictionary = {}
var _campaign_terminal: RefCounted
var _terminal_scan: RefCounted
var _campaign_completion: Dictionary = {}
var _startup_identity: Dictionary = {}
var _startup_scan: RefCounted
var _startup_entry_provider: RefCounted
var _startup_entry_used := false
var _startup_owner := ""
var _startup_items: Array = []
var _startup_index := 0
var _startup_coordinator: RefCounted
var _startup_lifecycle: RefCounted
var _startup_scanned := false
var _startup_cfg: RefCounted
var _startup_cfg_scope: Dictionary = {}
var _config_was_paused := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 100
	set_process(false)
	set_process_input(false)
	if not SteamRunPolicy.uses_campaign_transactions(): return
	phase = Phase.RESTORING
	_show("正在确认战役进度，请稍候…")
	get_tree().process_frame.connect(_startup_recover, CONNECT_ONE_SHOT)

func is_enabled() -> bool:
	if PLAYER_ENTRY_ENABLED and OS.get_name() == "Windows" and OS.has_feature("steam") and not SteamRunPolicy.test_environment(): return true
	return _private_qa_enabled()

func _private_qa_enabled() -> bool:
	if OS.get_environment("STEAM_DISABLED") != "1" or OS.get_environment("LSH_CONTINUE_FLOW_QA") != "1": return false
	var profile := OS.get_environment("LSH_CONTINUE_FLOW_PROFILE").replace("\\", "/").trim_suffix("/")
	if not profile.is_absolute_path() or profile.is_empty(): return false
	for name in ["APPDATA", "LOCALAPPDATA", "TEMP", "TMP"]:
		if OS.get_environment(name).replace("\\", "/").trim_suffix("/") != profile.path_join(name.to_lower()): return false
	return OS.get_user_data_dir().replace("\\", "/").begins_with(profile.path_join("appdata") + "/")

func _player_launch_context() -> Dictionary:
	if Campaign.skirmish_ai or Campaign.arena or Campaign.custom_defense or Campaign.scenario:
		return {}
	if Campaign.skirmish:
		var classic := Campaign.defense_waves == 30 and Campaign.defense_hero_cap == 4 and not Campaign.defense_random
		return Slot.CONTEXT if classic else {}
	if Campaign.current < 0 or Campaign.current >= Campaign.LEVELS.size():
		return {}
	var context := {"mode": "campaign", "level_id": Campaign.LEVELS[Campaign.current].id, "waves": 0}
	return context if Session.Profiles.is_player_campaign_context(context) else {}

func busy() -> bool:
	return phase != Phase.IDLE

func _bad(code: String) -> Dictionary:
	return {"ok": false, "code": code}

func add_continue_entry(parent: Control, menu: Node) -> void:
	if not is_enabled():
		return
	var slot := Slot.new()
	if slot.directory.is_empty() or not DirAccess.dir_exists_absolute(slot.directory):
		return
	var button := _button("继续上次战斗", func() -> void: request_continue(menu))
	button.name = "ContinueBattle"
	parent.add_child(button)
	var entry: WeakRef = weakref(button)
	var menu_owner: WeakRef = weakref(menu)
	# Reading the journal verifies the complete payload, which can be large.
	# Keep the entry available for recovery while the summary loads.
	var task := WorkerThreadPool.add_task(func() -> void:
		var saved := slot.read_slot()
		var context: Dictionary = saved.document.context if saved.ok else {}
		if context.is_empty() and String(saved.get("code", "")) == "CAMPAIGN_REWORK_SLOT_OBSOLETE" and not String(saved.get("level_id", "")).is_empty():
			context = {"mode": "campaign", "level_id": String(saved.get("level_id", "")), "waves": 0}
		_apply_menu_slot_summary.call_deferred(entry, menu_owner, context, String(saved.get("code", ""))), false, "Continue menu slot summary")
	_retire_menu_slot_task(task)

func add_campaign_continue_entry(parent: Control, menu: Node) -> void:
	# Both views use the same verified slot summary. Opening a picker does not
	# read or hash the save again and cannot start a separate restore operation.
	var original := menu.find_child("ContinueBattle", true, false) as Button
	if original == null:
		return
	var ready := original.has_meta(&"continue_slot_context")
	var context: Dictionary = original.get_meta(&"continue_slot_context", {})
	if ready and not Session.Profiles.is_player_campaign_context(context):
		return
	var button := _button("继续上次战斗", func() -> void: request_continue(menu))
	button.name = "ContinueCampaignFromPicker"
	button.hide()
	parent.add_child(button)
	if ready:
		_show_campaign_continue(button, context)


func _show_campaign_continue(button: Button, context: Dictionary) -> void:
	if not Session.Profiles.is_player_campaign_context(context):
		button.queue_free()
		return
	var index := Campaign.index_for_id(context.level_id)
	if index < 0:
		button.queue_free()
		return
	Localize.bind_format(button, "继续上次战斗 · %s", Campaign.LEVELS[index]["title"])
	button.show()


func _retire_menu_slot_task(task: int) -> void:
	while not WorkerThreadPool.is_task_completed(task):
		await get_tree().process_frame
	WorkerThreadPool.wait_for_task_completion(task)

func _apply_menu_slot_summary(entry: WeakRef, menu_owner: WeakRef, context: Dictionary, error_code: String) -> void:
	var button := entry.get_ref() as Button
	var menu := menu_owner.get_ref() as Node
	if not is_instance_valid(button) or not button.is_inside_tree() or not is_instance_valid(menu):
		return
	button.set_meta(&"continue_slot_context", context)
	var campaign_entry := menu.find_child("ContinueCampaignFromPicker", true, false) as Button
	if campaign_entry != null:
		_show_campaign_continue(campaign_entry, context)
	if context.is_empty():
		if error_code == "NO_SLOT":
			button.queue_free()
		else:
			Localize.bind_text(button, "检查战斗存档")
		return
	var chapter := "驻守战"
	if context.mode == "campaign":
		var index := Campaign.index_for_id(context.level_id)
		if index < 0:
			Localize.bind_text(button, "检查战斗存档")
			return
		chapter = Campaign.LEVELS[index]["title"]
	Localize.bind_format(button, "继续上次战斗 · %s", chapter)
	button.get_parent().move_child(button, 0)

func add_save_entry(parent: Control, hud: Node) -> void:
	if not is_enabled(): return
	if not _private_qa_enabled() and _player_launch_context().is_empty(): return
	# HUD builds before setup(owner); resolve its Battle at click time, also for
	# private restored HUDs whose owner is attached during component activation.
	var button := _button("保存并退出游戏", func() -> void: request_save_exit(hud.battle))
	button.name = "SaveAndExit"
	parent.add_child(button)

func _button(text: String, action: Callable) -> Button:
	var button := Button.new()
	Localize.bind_text(button, text)
	button.custom_minimum_size = Vector2(300, 48)
	button.add_theme_font_size_override("font_size", 22)
	button.pressed.connect(action)
	return button

func _show(message: String, confirm: String = "") -> void:
	_clear_overlay()
	var shade := ColorRect.new()
	shade.color = Color(0.04, 0.035, 0.025, 0.97)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)
	_overlay = shade
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.add_child(center)
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 640
	box.add_theme_constant_override("separation", 20)
	center.add_child(box)
	var label := Label.new()
	label.name = "Status"
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = 640
	label.add_theme_font_size_override("font_size", 24)
	Localize.bind_render(label, func() -> String:
		var translated := PackedStringArray()
		for part in message.split("\n\n"): translated.append(Localize.text(part))
		return "\n\n".join(translated))
	box.add_child(label)
	if not confirm.is_empty():
		var failed_exit := phase == Phase.EXIT_CONFIRM
		var cancel_button := _button("取消", _cancel_failed_exit if failed_exit else cancel)
		cancel_button.name = "CancelSave"
		box.add_child(cancel_button)
		var accept := _button(confirm, _confirm_failed_exit if failed_exit else confirm_save)
		accept.name = "ConfirmSave"
		box.add_child(accept)
		cancel_button.grab_focus()
	elif phase == Phase.CHECKPOINT:
		var retry := _button("从检查点重试", _retry_checkpoint)
		retry.name = "RetryCampaignCheckpoint"
		box.add_child(retry)
		var settle := _button("结束本局并查看结算", _settle_defeat)
		settle.name = "SettleCampaignDefeat"
		box.add_child(settle)
		retry.grab_focus()
	elif phase == Phase.ERROR:
		if last_result.get("startup_pending", false):
			var retry: Button
			if last_result.get("code", "") != "SPLIT_PACK_CHANGED_RESTART":
				retry = _button("重试确认进度", retry_startup)
				retry.name = "RetryCampaignStartup"
				box.add_child(retry)
			var leave := _button("退出游戏", _startup_quit)
			leave.name = "LeaveCampaignStartup"
			box.add_child(leave)
			if retry != null: retry.grab_focus()
			else: leave.grab_focus()
		elif last_result.get("config_pending", false):
			var retry := _button("重试保存设置", retry_config)
			retry.name = "RetryCampaignConfig"
			box.add_child(retry)
			var leave := _button("退出游戏", _startup_quit)
			leave.name = "LeaveCampaignConfig"
			box.add_child(leave)
			retry.grab_focus()
		elif last_result.get("battle_held", false):
			var pending_save: bool = last_result.get("pending_save", false)
			var retry: Button
			if last_result.get("terminal_pending", false):
				retry = _button("重试结算", retry_terminal)
				retry.name = "RetryTerminal"
				box.add_child(retry)
			elif not pending_save or last_result.get("retryable", false):
				retry = _button("重试保存" if pending_save else "重试恢复战斗", retry_save if pending_save else retry_release)
				retry.name = "RetrySave" if pending_save else "RetryRelease"
				box.add_child(retry)
			var leave := _button("退出游戏", _request_failed_exit)
			leave.name = "LeaveHeldBattle"
			box.add_child(leave)
			if retry != null: retry.grab_focus()
			else: leave.grab_focus()
		elif last_result.get("code", "") == "CAMPAIGN_REWORK_SLOT_OBSOLETE" \
				and Campaign.index_for_id(String(last_result.get("level_id", ""))) >= 0 \
				and is_instance_valid(_source) and _source.get_script() == Session.MenuScript:
			var restart_level_id := String(last_result.get("level_id", ""))
			var restart_btn := _button("重新出征本幕", func() -> void: _restart_obsolete_campaign(restart_level_id))
			restart_btn.name = "RestartReworkedChapter"
			box.add_child(restart_btn)
			var close := _button("返回", dismiss_error)
			close.name = "CloseError"
			box.add_child(close)
			restart_btn.grab_focus()
		else:
			var close := _button("返回", dismiss_error)
			close.name = "CloseError"
			box.add_child(close)
			close.grab_focus()
	set_process_input(true)

func _clear_overlay() -> void:
	if is_instance_valid(_overlay): _overlay.free()
	_overlay = null
	set_process_input(false)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if phase == Phase.CONFIRM: cancel()
		elif phase == Phase.EXIT_CONFIRM: _cancel_failed_exit()
		elif phase == Phase.ERROR: dismiss_error()
		get_viewport().set_input_as_handled()

func request_save_exit(battle: Node) -> Dictionary:
	if not is_enabled(): return _bad("CONTINUE_NOT_RELEASED")
	if busy(): return _bad("OPERATION_BUSY")
	if not is_instance_valid(battle) or battle != get_tree().current_scene or battle.get_script() != Session.Core.B: return _bad("CURRENT_BATTLE_REQUIRED")
	if not ProgressGate.status().startup_checked: return _bad("CAMPAIGN_STARTUP_RECOVERY_REQUIRED")
	if not _private_qa_enabled():
		var context := _player_launch_context()
		if context.is_empty() or battle._official_context != context:
			return _bad("CONTINUE_CONTEXT_NOT_RELEASED")
	if not is_instance_valid(battle._save_barrier): return _bad("RUN_BARRIER_UNAVAILABLE")
	if battle.level != null and battle.level.has_method("allows_checkpoint_save") and not battle.level.allows_checkpoint_save(battle):
		return _bad("CHECKPOINT_UNSAFE_STATE")
	_source = battle
	_before_paused = get_tree().paused
	var supported: Dictionary = battle._save_barrier._scope()
	if not supported.ok: return _fail(supported, false)
	var read: Dictionary = Slot.new().inspect_slot()
	if not read.ok: return _fail(read, false)
	_expected = {"revision": read.revision, "file_sha256": read.file_sha256}
	# Only the installed battle can advance the exact checkpoint it loaded
	# without prompting. The write still uses the same revision and SHA check.
	var same_checkpoint: bool = _graph_owner != null and _graph_owner.get_ref() == battle \
		and _restored_slot_sha == read.file_sha256
	if read.exists and not same_checkpoint:
		phase = Phase.CONFIRM
		get_tree().paused = true
		_show("覆盖上次的战斗存档？\n\n本机只保留一个继续槽。成功保存后会替换上次存档，取消将留在当前战斗。", "确认覆盖并保存")
		return {"ok": true, "confirmation_required": true}
	return _begin_save()

func cancel() -> void:
	if phase != Phase.CONFIRM: return
	get_tree().paused = _before_paused
	phase = Phase.IDLE
	_source = null
	_expected.clear()
	_clear_overlay()

func confirm_save() -> Dictionary:
	if phase != Phase.CONFIRM: return _bad("CONFIRMATION_NOT_PENDING")
	return _begin_save()

func _begin_save() -> Dictionary:
	phase = Phase.SAVING
	if not is_instance_valid(_source) or _source != get_tree().current_scene: return _fail(_bad("CURRENT_BATTLE_REQUIRED"), false)
	if not is_instance_valid(_source._save_barrier): return _fail(_bad("RUN_BARRIER_UNAVAILABLE"), false)
	var matching: Dictionary = Slot.new().check_expected(_expected)
	if not matching.ok: return _fail(matching, false)
	_show("正在保存战斗，请稍候…")
	# Restore the prior pause intent before the barrier records it.
	get_tree().paused = _before_paused
	_source._save_barrier.capture_ready.connect(_capture_ready, CONNECT_ONE_SHOT)
	_source._save_barrier.capture_rejected.connect(_capture_rejected, CONNECT_ONE_SHOT)
	var requested: Dictionary = _source.request_run_capture()
	if not requested.ok:
		_disconnect_capture()
		return _fail(requested, false)
	return {"ok": true, "pending": true}

func _disconnect_capture() -> void:
	if not is_instance_valid(_source): return
	var barrier: Node = _source._save_barrier
	if not is_instance_valid(barrier): return
	if barrier.capture_ready.is_connected(_capture_ready): barrier.capture_ready.disconnect(_capture_ready)
	if barrier.capture_rejected.is_connected(_capture_rejected): barrier.capture_rejected.disconnect(_capture_rejected)

func _capture_rejected(code: String) -> void:
	if phase != Phase.SAVING: return
	_disconnect_capture()
	_fail(_bad(code), false)

func _capture_ready(_clock: Dictionary) -> void:
	_disconnect_capture()
	if phase != Phase.SAVING: return
	# Even an unchanged prompt cannot authorize overwriting a new slot written by
	# another process while the input barrier was draining.
	var trusted := ContentIdentity.new().resolve_runtime_identity()
	if not trusted.ok: _fail(trusted, false); return
	var runtime := {"defs": _source._defs, "abilities": _source._abilities, "items": _source._items}
	_session = Session.new(trusted, runtime)
	var retained: Variant = _graph if _graph_owner != null and _graph_owner.get_ref() == _source else null
	var result: Dictionary = _session.save_held(_source, retained, _expected)
	if not result.ok: _fail(result, false); return
	_save_complete(result)

func _save_complete(result: Dictionary) -> void:
	_session.dispose(); _session = null
	phase = Phase.EXITING
	last_result = result.duplicate(true)
	_show("存档已保存，正在退出…")
	operation_finished.emit(last_result)
	get_node("/root/AppLifecycle").request_quit("continue_saved")

func _runtime() -> Dictionary:
	var defs: Dictionary = Defs.UNITS.duplicate(true)
	var abilities: Dictionary = Defs.ABILITIES.duplicate(true)
	Defs.apply_content_pack(defs, abilities)
	AbilityVisuals.apply(defs, abilities)
	return {"defs": defs, "abilities": abilities, "items": Defs.ITEMS.duplicate(true)}

func request_continue(menu: Node) -> Dictionary:
	if not is_enabled(): return _bad("CONTINUE_NOT_RELEASED")
	if busy(): return _bad("OPERATION_BUSY")
	if not is_instance_valid(menu) or menu != get_tree().current_scene or menu.get_script() != Session.MenuScript: return _bad("CURRENT_MENU_REQUIRED")
	if menu.get_node_or_null("BattleLoading") != null: return _bad("OPERATION_BUSY")
	phase = Phase.RESTORING
	_restore_scan = menu.take_battle_prewarm()
	_source = menu
	_before_paused = get_tree().paused
	get_tree().paused = true
	_show("正在读取战斗，请稍候…")
	_freeze_menu(menu)
	# Native mouse input can flush deferred calls during a physics frame.
	# Installation requires a paused tree outside physics, like terminal commit.
	get_tree().process_frame.connect(_restore, CONNECT_ONE_SHOT)
	return {"ok": true, "pending": true}

func _freeze_menu(menu: Node) -> void:
	var stack: Array = [menu]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is BaseButton:
			_menu_buttons.append({"node": node, "disabled": node.disabled})
			node.disabled = true
		stack.append_array(node.get_children())

func _unfreeze_menu() -> void:
	for row in _menu_buttons:
		if is_instance_valid(row.node): row.node.disabled = row.disabled
	_menu_buttons.clear()

func _restore() -> void:
	if phase != Phase.RESTORING: return
	var slot_dir: String = Slot.new().directory
	if not slot_dir.is_empty() and not DirAccess.dir_exists_absolute(slot_dir):
		_cancel_restore_scan()
		_fail(_bad("NO_SLOT"), true)
		return
	var trusted := take_startup_entry_identity() if _restore_scan == null else {}
	if _restore_scan == null and trusted.is_empty():
		_restore_scan = ContentIdentity.new()
		if _restore_scan.begin_runtime_identity_scan() != OK:
			_restore_scan = null
			_fail(_bad("IDENTITY_SCAN_START_FAILED"), true)
			return
	if _restore_scan != null:
		while _restore_scan.runtime_identity_scan_pending():
			await get_tree().process_frame
		trusted = _restore_scan.finish_runtime_identity_scan()
		_restore_scan = null
	if trusted.get("code") == "PREWARM_EXECUTABLE_CHANGED":
		_restore.call_deferred()
		return
	if not trusted.ok: _fail(trusted, true); return
	_session = Session.new(trusted, _runtime())
	var entry := Session.RestoreEntry.QA_MENU if _private_qa_enabled() else Session.RestoreEntry.PLAYER_MENU
	var checkpoint_sha := _restored_slot_sha if not _terminal.is_empty() else ""
	var prepared: Dictionary = _session.prepare_restore(_source, entry, checkpoint_sha)
	if not prepared.ok: _fail(prepared, true); return
	var installed: Dictionary
	if prepared.campaign:
		installed = await _session.commit_restore_async()
	else:
		installed = _session.commit_restore()
	if not installed.ok: _fail(installed, true); return
	_session.dispose(); _session = null
	if _graph != null: _graph.dispose()
	_graph = installed.identity
	_graph_owner = weakref(installed.battle)
	_restored_slot_sha = installed.slot_file_sha256
	_terminal.clear()
	_menu_buttons.clear()
	_source = null
	phase = Phase.IDLE
	_clear_overlay()
	last_result = {"ok": true, "generation": installed.generation, "paused": installed.paused, "steam_credit": installed.steam_credit}
	set_process(true)
	operation_finished.emit(last_result)

func _cancel_restore_scan() -> void:
	if _restore_scan != null:
		_restore_scan.cancel_runtime_identity_scan()
		_restore_scan = null

func _exit_tree() -> void:
	_cancel_terminal_check()
	_cancel_restore_scan()
	if _startup_scan != null:
		_startup_scan.cancel_runtime_identity_scan()
		_startup_scan = null

func _process(_delta: float) -> void:
	if _graph_owner != null and _graph_owner.get_ref() == null:
		_graph.dispose(); _graph = null; _graph_owner = null
		_restored_slot_sha = ""
		set_process(false)

func _fail(result: Dictionary, restoring: bool) -> Dictionary:
	# Keep a bounded local diagnostic even in release templates without stdout.
	# Never include world contents, account IDs or Steam binding tokens.
	var diagnostic := FileAccess.open("user://continue_error.json", FileAccess.WRITE)
	if diagnostic != null:
		diagnostic.store_string(JSON.stringify({"code": String(result.get("code", "UNKNOWN")), "restoring": restoring, "engine": Engine.get_version_info().string}))
		diagnostic.close()
	var pending_save: bool = _session != null and _session.has_pending_save()
	if pending_save:
		result = result.duplicate(true)
		result["pending_save"] = true
		result["battle_held"] = true
	elif _session != null:
		_session.dispose(); _session = null
	if not pending_save and not restoring and is_instance_valid(_source) and _source.get_script() == Session.Core.B:
		var barrier: Node = _source._save_barrier
		if not is_instance_valid(barrier):
			# No capture could hold this boundary; restore the confirmation pause intent.
			get_tree().paused = _before_paused
		elif barrier.state == barrier.State.HELD:
			var released: Dictionary = barrier.release_capture()
			if not released.ok: result = {"ok": false, "code": released.code, "original_error": result.get("code", ""), "battle_held": true}
		elif barrier.state == barrier.State.IDLE:
			# A prompt may pause an otherwise running battle. Rejection before
			# requesting the barrier must restore that caller's pause intent too.
			get_tree().paused = _before_paused
	if restoring: get_tree().paused = _before_paused
	_unfreeze_menu()
	last_result = result.duplicate(true)
	if restoring and not _terminal.is_empty():
		phase = Phase.CHECKPOINT
		_show(_error_message(String(result.get("code", "")), true))
		operation_finished.emit(last_result)
		return last_result
	phase = Phase.ERROR
	_show(_held_message() if result.get("battle_held", false) else _error_message(String(result.get("code", "")), restoring))
	operation_finished.emit(last_result)
	return last_result

func _error_message(code: String, restoring: bool) -> String:
	if code == "NO_SLOT": return "没有可继续的战斗存档。"
	if code == "SLOT_CHANGED": return "存档已变化，请重新操作并确认。"
	if code in ["OWNER", "ACCOUNT_MISMATCH"]: return "此存档所属的Steam账号与当前账号不一致。"
	if "TERMINAL" in code or "SETTLED" in code: return "这场战斗已经结束，不能再次继续或领取结算。"
	if code == "CAMPAIGN_REWORK_SLOT_OBSOLETE": return "本幕战役玩法已升级重塑，旧版中途战斗存档无法继续；你的章节通关记录与演义印已完整保留。"
	if code == "CHECKPOINT_UNSAFE_STATE": return "当前战局已处于必败或结束阶段，暂不允许覆盖安全检查点。"
	if "CONTENT" in code or "SCHEMA" in code or "VERSION" in code or "ENGINE" in code: return "存档内容与当前安装版本不一致，暂时无法继续。"
	if "STEAM" in code or "RECEIPT" in code: return "当前Steam进度无法安全绑定存档，请保留当前战斗。"
	if "CLASSIC" in code or code in ["CONTINUE_CONTEXT_NOT_RELEASED", "UNSUPPORTED_CAPTURE_ENVIRONMENT"]: return "当前玩法尚不支持中途保存。"
	return "读取失败，原存档已保留。" if restoring else "保存未能确认完成，当前战斗已保留。请检查存储后重试。"

func dismiss_error() -> void:
	if phase != Phase.ERROR: return
	if last_result.get("battle_held", false) or last_result.get("startup_pending", false) or last_result.get("config_pending", false): return
	phase = Phase.IDLE
	_source = null
	_expected.clear()
	_clear_overlay()


func _restart_obsolete_campaign(level_id: String) -> void:
	if phase != Phase.ERROR or last_result.get("code", "") != "CAMPAIGN_REWORK_SLOT_OBSOLETE":
		return
	var idx := Campaign.index_for_id(level_id)
	if idx < 0 or not is_instance_valid(_source) or _source.get_script() != Session.MenuScript:
		dismiss_error()
		return
	var menu := _source
	phase = Phase.IDLE
	_source = null
	_expected.clear()
	_clear_overlay()
	if menu.has_method("launch_campaign_chapter"):
		menu.launch_campaign_chapter(level_id)
	else:
		Campaign.current = idx
		Campaign.arena = false
		Campaign.skirmish = false
		Campaign.skirmish_ai = false
		Campaign.custom_defense = false
		Campaign.scenario = false
		Campaign.ai_friendly = false
		menu._launch(level_id)

func _held_message() -> String:
	if last_result.get("terminal_pending", false): return "战斗已结束，但战役进度尚未确认保存，结算暂未发放。请检查存储后重试结算，或退出游戏。"
	if last_result.get("pending_save", false):
		if last_result.get("retryable", false): return "存档写入尚未完成，战斗已保持暂停。请检查存储后重试保存，或退出游戏。已有文件会保留。"
		return "存档状态暂时无法安全确认，战斗已保持暂停。请退出游戏并检查存储，已有文件会保留。"
	return "战斗暂时无法安全恢复，已保持暂停。可以重试恢复，或退出游戏。尚未确认保存的进度可能丢失。"

func retry_save() -> void:
	if phase != Phase.ERROR or _session == null or not _session.has_pending_save() or not last_result.get("retryable", false): return
	phase = Phase.SAVING
	_show("正在保存战斗，请稍候…")
	var retried: Dictionary = _session.retry_pending_save(_source)
	if not retried.ok: _fail(retried, false); return
	_save_complete(retried)

func retry_release() -> void:
	if phase != Phase.ERROR or not last_result.get("battle_held", false) or not is_instance_valid(_source): return
	if last_result.get("pending_save", false) or last_result.get("terminal_pending", false): return
	if not is_instance_valid(_source._save_barrier):
		last_result["release_error"] = "RUN_BARRIER_UNAVAILABLE"
		_show(_held_message())
		return
	var released: Dictionary = _source._save_barrier.release_capture()
	if not released.ok:
		last_result["release_error"] = released.code
		_show(_held_message())
		return
	last_result["battle_held"] = false
	_show(_error_message(String(last_result.get("original_error", last_result.code)), false))

func _request_failed_exit() -> void:
	if phase != Phase.ERROR or not last_result.get("battle_held", false): return
	phase = Phase.EXIT_CONFIRM
	_show("退出游戏？\n\n尚未确认保存的进度可能丢失。已有存档文件将保留。", "确认退出游戏")

func _cancel_failed_exit() -> void:
	if phase != Phase.EXIT_CONFIRM: return
	phase = Phase.ERROR
	_show(_held_message())

func _confirm_failed_exit() -> void:
	if phase != Phase.EXIT_CONFIRM: return
	phase = Phase.EXITING
	get_node("/root/AppLifecycle").request_quit("continue_failed")

func finish_local_battle(battle: Node, victory: bool, line: String) -> void:
	# Battle enters END first. Defer disk work until the current physics step
	# has closed, and issue no rewards or settlement UI before durable closure.
	if not _terminal.is_empty(): return
	var cancel_save: bool = has_capture_request(battle)
	if cancel_save: _disconnect_capture()
	_terminal = {"victory": victory, "line": line, "cancel_save": cancel_save}
	_source = battle
	_before_paused = get_tree().paused
	_expected.clear()
	if not victory and not cancel_save and phase == Phase.IDLE and is_enabled() \
		and Session.Profiles.is_player_campaign_context(battle._official_context) \
		and _graph_owner != null and _graph_owner.get_ref() == battle and not _restored_slot_sha.is_empty():
		phase = Phase.CHECKPOINT
		_show(line + "\n\n" + "可以从本局上次保存的位置重试。")
		return
	phase = Phase.SETTLING
	_clear_overlay()
	get_tree().process_frame.connect(_commit_terminal, CONNECT_ONE_SHOT)

func _retry_checkpoint() -> void:
	if phase != Phase.CHECKPOINT or _terminal.is_empty(): return
	phase = Phase.RESTORING
	get_tree().paused = true
	_show("正在读取战斗，请稍候…")
	get_tree().process_frame.connect(_restore, CONNECT_ONE_SHOT)


func _settle_defeat() -> void:
	if phase != Phase.CHECKPOINT or _terminal.is_empty(): return
	phase = Phase.SETTLING
	_clear_overlay()
	get_tree().process_frame.connect(_commit_terminal, CONNECT_ONE_SHOT)


func has_capture_request(battle: Node) -> bool:
	return phase == Phase.SAVING and is_instance_valid(battle) and _source == battle and is_instance_valid(battle._save_barrier) and battle._save_barrier.input_closed()

func _cancel_terminal_check() -> void:
	if _terminal_scan != null:
		_terminal_scan.cancel_runtime_identity_scan()
		_terminal_scan = null
	if _campaign_terminal != null:
		_campaign_terminal.cancel_live_check()


# The split Windows pack is over 1 GiB. Stream each full verification on
# its own worker while the pause overlay remains responsive. Never dispatch
# scene access, credit, transaction writes or rewards to the worker.
func _prepare_terminal_check() -> bool:
	var initial := _campaign_terminal == null
	if initial: _terminal_scan = ContentIdentity.new()
	var status: Error = _terminal_scan.begin_runtime_identity_scan(true) if initial else _campaign_terminal.begin_live_check()
	if status != OK:
		_terminal_failed(_bad("CAMPAIGN_TERMINAL_SCAN_START"))
		return false
	while (_terminal_scan.runtime_identity_scan_pending() if initial else _campaign_terminal.live_check_pending()):
		await get_tree().process_frame
	if phase != Phase.SETTLING or _terminal.is_empty() or not is_instance_valid(_source) \
			or _source != get_tree().current_scene or _source.get_script() != Session.Core.B or not get_tree().paused:
		_terminal_failed(_bad("LOCAL_TERMINAL_SOURCE_CHANGED"))
		return false
	return true


func _commit_terminal() -> void:
	if phase != Phase.SETTLING or _terminal.is_empty(): return
	if Engine.is_in_physics_frame():
		get_tree().process_frame.connect(_commit_terminal, CONNECT_ONE_SHOT)
		return
	get_tree().paused = true
	if not is_instance_valid(_source) or _source != get_tree().current_scene or _source.get_script() != Session.Core.B:
		_terminal_failed(_bad("LOCAL_TERMINAL_SOURCE_CHANGED")); return
	var campaign_end: bool = Session.Profiles.is_official_campaign_context(_source._official_context)
	if not campaign_end and _source._continue_receipt == null and not _terminal.cancel_save:
		_terminal_failed(_bad("LOCAL_TERMINAL_SOURCE_CHANGED")); return
	if _terminal.cancel_save:
		if not is_instance_valid(_source._save_barrier):
			_terminal_failed(_bad("RUN_BARRIER_UNAVAILABLE")); return
		var cancelled: Dictionary = _source._save_barrier.cancel_for_terminal()
		if not cancelled.ok: _terminal_failed(cancelled); return
		_terminal.cancel_save = false
	var ended: Dictionary
	var background := campaign_end and OS.get_name() == "Windows" and OS.has_feature(ContentIdentity.SPLIT_PACK_FEATURE)
	if background:
		_show("正在确认战役进度，请稍候…")
	if campaign_end:
		if Campaign.persistence_busy() and _campaign_terminal == null:
			var cloud := get_node("/root/SteamCloud")
			var prior_write: Dictionary = cloud.retry_shared_profile() if cloud.shared_profile_pending() else Campaign.retry_persistence()
			if not prior_write.ok and Campaign.persistence_busy(): _terminal_failed(prior_write); return
		if _campaign_terminal == null:
			if background and not await _prepare_terminal_check(): return
			var trusted: Dictionary = _terminal_scan.finish_runtime_identity_scan() if background else ContentIdentity.new().resolve_runtime_identity()
			_terminal_scan = null
			if not trusted.ok: _terminal_failed(trusted); return
			_campaign_terminal = CampaignCoordinator.new(Campaign, trusted)
		if background and not await _prepare_terminal_check(): return
		ended = _campaign_terminal.retry() if _campaign_terminal.started() else _campaign_terminal.begin_live(_source, _terminal.victory)
	else:
		ended = {"ok":true} if _source._continue_receipt == null else _source._continue_receipt.terminal(_terminal.victory)
	if not ended.ok:
		_terminal_failed(ended); return
	if campaign_end:
		if background and not await _prepare_terminal_check(): return
		var authorized: Dictionary = _campaign_terminal.consume_live_completion(_source)
		if not authorized.ok: _terminal_failed(authorized); return
		_campaign_completion = {"battle":weakref(_source), "victory":_terminal.victory, "result":authorized.result.duplicate(true)}
	var completed: Node = _source
	var outcome := _terminal.duplicate(true)
	_terminal.clear(); _source = null
	phase = Phase.IDLE
	_clear_overlay()
	get_tree().paused = _before_paused
	completed._complete_end(outcome.victory, outcome.line)
	_campaign_terminal = null
	last_result = {"ok":true, "terminal_completed":true, "local_terminal":completed._continue_receipt != null, "campaign_progress_committed":campaign_end}
	operation_finished.emit(last_result)

func _terminal_failed(reason: Dictionary) -> void:
	_cancel_terminal_check()
	last_result = reason.duplicate(true)
	last_result["battle_held"] = true
	last_result["terminal_pending"] = true
	phase = Phase.ERROR
	_show(_held_message())
	operation_finished.emit(last_result)

func retry_terminal() -> void:
	if phase != Phase.ERROR or not last_result.get("terminal_pending", false): return
	phase = Phase.SETTLING
	_clear_overlay()
	get_tree().process_frame.connect(_commit_terminal, CONNECT_ONE_SHOT)

func claim_campaign_completion(battle: Node, victory: bool) -> Dictionary:
	if _campaign_completion.is_empty() or not is_instance_valid(battle) or battle != get_tree().current_scene \
		or battle.get_script() != Session.Core.B or _campaign_completion.battle.get_ref() != battle \
		or _campaign_completion.victory != victory: return _bad("CAMPAIGN_COMPLETION_NOT_AUTHORIZED")
	var result: Dictionary = _campaign_completion.result.duplicate(true)
	_campaign_completion.clear()
	return {"ok":true, "result":result}

func can_launch() -> bool:
	if not SteamRunPolicy.uses_campaign_transactions(): return not busy()
	if SteamService.available and not Campaign.cloud_owner.is_empty() and SteamService.account != Campaign.cloud_owner: return false
	return not busy() and ProgressGate.status().startup_checked and ProgressGate.background_allowed() and not Campaign.persistence_busy()

func _startup_failed(reason: Dictionary) -> void:
	phase = Phase.ERROR
	last_result = reason.duplicate(true)
	last_result.startup_pending = true
	if String(reason.get("code", "")).begins_with("SPLIT_PACK_"):
		_show("无法确认 Windows 游戏文件。请检查 EXE 和 PCK 是否来自同一版本，然后退出并重新启动游戏。")
	else:
		_show("战役进度暂时无法确认，已有记录已保留。请检查存储或当前账号后重试，或退出游戏。")
	operation_finished.emit(last_result)

func report_installation_failure(reason: Dictionary) -> void:
	if not busy() and String(reason.get("code", "")).begins_with("SPLIT_PACK_"):
		_startup_failed(reason)

func retry_startup() -> void:
	if phase != Phase.ERROR or not last_result.get("startup_pending", false) or AppLifecycle.quit_started(): return
	if last_result.get("code", "") == "SPLIT_PACK_CHANGED_RESTART": return
	phase = Phase.RESTORING
	_show("正在确认战役进度，请稍候…")
	get_tree().process_frame.connect(_startup_recover, CONNECT_ONE_SHOT)

func can_close_busy_window() -> bool:
	if phase == Phase.CHECKPOINT: return true
	if OS.get_name() != "Windows": return false
	# The initial payload scan only reads files. Recovery and save transactions own their exit.
	return (phase == Phase.RESTORING and _startup_scan != null) \
		or (phase == Phase.ERROR and last_result.get("startup_pending", false))


func _startup_quit() -> void:
	get_node("/root/AppLifecycle").request_quit("continue_failed")

func take_startup_entry_identity() -> Dictionary:
	if _startup_entry_used: return {}
	_startup_entry_used = true
	return revalidate_startup_identity()

func has_prepared_entry_identity() -> bool:
	return _startup_entry_provider != null

func revalidate_startup_identity() -> Dictionary:
	if _startup_entry_provider == null: return {}
	var identity: Dictionary = _startup_entry_provider.revalidate_prepared_runtime_identity()
	if not identity.get("ok",false): _startup_entry_provider = null
	return identity

func _startup_recover() -> void:
	if phase != Phase.RESTORING or AppLifecycle.quit_started(): return
	if Engine.is_in_physics_frame():
		get_tree().process_frame.connect(_startup_recover, CONNECT_ONE_SHOT)
		return
	if _startup_scan == null:
		_startup_scan = ContentIdentity.new()
		if _startup_scan.begin_runtime_identity_scan(true) != OK:
			_startup_scan = null
			_startup_failed(_bad("IDENTITY_SCAN_START_FAILED"))
			return
	while _startup_scan.runtime_identity_scan_pending():
		await get_tree().process_frame
		if AppLifecycle.quit_started(): return
	var provider := _startup_scan
	var actual: Dictionary = provider.finish_runtime_identity_scan()
	_startup_scan = null
	if not actual.ok: _startup_failed(actual); return
	if not _startup_identity.is_empty() and (actual.content_version != _startup_identity.content_version \
		or actual.engine_binary_sha256 != _startup_identity.engine_binary_sha256):
		_startup_failed(_bad("STARTUP_INSTALLED_IDENTITY_CHANGED")); return
	_startup_identity = actual
	if not _startup_scanned:
		var cfg: RefCounted = _startup_cfg if _startup_cfg != null else ConfigTransaction.new()
		var status: Dictionary = cfg.pending_status()
		if not status.ok: _startup_failed(status); return
		_startup_owner = Campaign.cloud_owner
		if status.get("pending", false):
			if FileAccess.file_exists(Campaign.SAVE_PATH) and Campaign.cloud_owner not in [status.document.original_owner, status.document.target_owner]:
				_startup_failed(_bad("STARTUP_CFG_OWNER_CHANGED")); return
			_startup_owner = status.document.target_owner
		var catalog: Dictionary = CampaignStartup.scan(actual, _startup_owner)
		if not catalog.ok: _startup_failed(catalog); return
		var pending_credit: bool = catalog.pending.any(func(item): return item.intent.credit.kind == "steam")
		var ledger_ready: Dictionary = SteamService.prepare_campaign_startup(catalog.credit_references, pending_credit)
		if not ledger_ready.ok: _startup_failed(ledger_ready); return
		if (status.get("pending", false) or not catalog.pending.is_empty()) and not _startup_owner.is_empty() and SteamService.available and SteamService.account != _startup_owner:
			_startup_failed(_bad("STARTUP_ACCOUNT_MISMATCH")); return
		if status.get("pending", false):
			if status.document.operation == "progress":
				var matches: Array = catalog.pending.filter(func(item): return item.token == status.document.run_token and JSON.stringify(item.intent).sha256_text() == status.document.intent_sha256)
				if matches.size() != 1: _startup_failed(_bad("STARTUP_CFG_FROZEN_RUN_REQUIRED")); return
			else:
				if _startup_cfg == null:
					_startup_cfg = cfg
					_startup_cfg_scope = status.document.duplicate(true)
				else:
					for key in _startup_cfg_scope:
						if key not in ["generation","state"] and status.document.get(key) != _startup_cfg_scope[key]:
							_startup_failed(_bad("STARTUP_CFG_PROPOSAL_CHANGED")); return
				var restored: Dictionary = cfg.retry_write() if cfg.busy() else cfg.recover_pending(actual, _startup_owner)
				if not restored.ok: _startup_failed(restored); return
				_startup_cfg = null
				_startup_cfg_scope.clear()
		# This is a transient bound recovery owner while the public CFG may be
		# absent in its owned backup window. Cloud/UI writers are still blocked.
		Campaign.cloud_owner = _startup_owner
		_startup_items = catalog.pending.duplicate(true)
		_startup_scanned = true
	while _startup_index < _startup_items.size():
		if not _startup_owner.is_empty() and SteamService.available and SteamService.account != _startup_owner:
			_startup_failed(_bad("STARTUP_ACCOUNT_MISMATCH")); return
		var item: Dictionary = _startup_items[_startup_index]
		var finished: Dictionary
		if _startup_coordinator == null:
			var run := SaveVersion.resolve(item.context, item.intent.content_version, item.intent.engine_sha256, actual)
			if not run.ok: _startup_failed(run); return
			_startup_coordinator = CampaignCoordinator.new(Campaign, actual)
			_startup_lifecycle = CampaignLifecycle.new(item.token, CampaignStartup.SLOT_ROOT, item.context, run.identity, _startup_owner)
		finished = _startup_coordinator.retry() if _startup_coordinator.started() else _startup_coordinator.begin_recovery(_startup_lifecycle)
		if not finished.ok: _startup_failed(finished); return
		_startup_coordinator = null
		_startup_lifecycle = null
		_startup_index += 1
	var final_cfg: Dictionary = ConfigTransaction.new().pending_status()
	if not final_cfg.ok or final_cfg.get("pending", false): _startup_failed(_bad("STARTUP_CFG_PENDING")); return
	var final_catalog: Dictionary = CampaignStartup.scan(actual, _startup_owner)
	if not final_catalog.ok or not final_catalog.pending.is_empty(): _startup_failed(_bad("STARTUP_RUNS_CHANGED")); return
	Campaign._load()
	if Campaign.cloud_owner != _startup_owner: _startup_failed(_bad("STARTUP_OWNER_CHANGED")); return
	var steam_ready: Dictionary = SteamService.complete_campaign_startup(final_catalog.historical)
	if not steam_ready.ok: _startup_failed(steam_ready); return
	var completed: Dictionary = CampaignCoordinator.new(Campaign, actual).startup_complete()
	if not completed.ok: _startup_failed(completed); return
	if not actual.source_mode: _startup_entry_provider = provider
	SteamService.refresh_campaign_targets()
	Campaign.resume_pending_preferences()
	phase = Phase.IDLE
	_clear_overlay()
	last_result = {"ok":true, "startup_checked":true, "progress_recovered":_startup_index, "settlement_authorized":false}
	operation_finished.emit(last_result)

func note_config_failure(reason: Dictionary) -> void:
	if busy(): return
	_config_was_paused = get_tree().paused
	get_tree().paused = true
	phase = Phase.ERROR
	last_result = reason.duplicate(true)
	last_result.config_pending = true
	_show("设置暂时未能确认保存，已有文件已保留。请检查存储后重试，或退出游戏。")
	operation_finished.emit(last_result)

func retry_config() -> void:
	if phase != Phase.ERROR or not last_result.get("config_pending", false): return
	get_tree().process_frame.connect(_retry_config_write, CONNECT_ONE_SHOT)

func _retry_config_write() -> void:
	if Engine.is_in_physics_frame():
		get_tree().process_frame.connect(_retry_config_write, CONNECT_ONE_SHOT)
		return
	var cloud := get_node("/root/SteamCloud")
	var saved: Dictionary = cloud.retry_shared_profile() if cloud.shared_profile_pending() else Campaign.retry_persistence()
	if not saved.ok:
		last_result = saved.duplicate(true)
		last_result.config_pending = true
		_show("设置暂时未能确认保存，已有文件已保留。请检查存储后重试，或退出游戏。")
		return
	get_tree().paused = _config_was_paused
	phase = Phase.IDLE
	_clear_overlay()
	last_result = saved
	operation_finished.emit(last_result)
