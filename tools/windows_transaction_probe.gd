extends "res://tools/windows_save_compatibility_probe.gd"
## Run only in the isolated split export. Steam remains disabled throughout.

func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	flow = get_node("/root/ContinueFlow")
	if not expect("private offline split export", flow._private_qa_enabled() and SteamService.native == null
			and OS.has_feature("lsh_windows_split_pack") and DisplayServer.get_name() == "Windows"
			and "--offline-playtest" in OS.get_cmdline_user_args()):
		finish()
		return
	var menu := MENU.instantiate()
	get_tree().root.add_child(menu)
	get_tree().current_scene = menu
	if not expect("startup accepts commands", await until(func(): return flow.can_launch(), 55000)):
		finish()
		return
	report.startup_ms = Time.get_ticks_msec()
	expect("startup checked", flow.last_result.get("startup_checked", false))
	expect("prepared identity", flow.has_prepared_entry_identity())
	if stage == "cloud":
		_probe_cloud()
	elif await prepare_entry(menu):
		var battle := await current_battle()
		if battle != null and await start(battle):
			await _probe_settlement(battle)
	finish()


func _probe_cloud() -> void:
	var cloud := get_node("/root/SteamCloud")
	var fake := preload("res://tools/steam_fake_api.gd").new()
	SteamService.set_process(false)
	SteamService.native = fake
	SteamService.account = str(fake.owner)
	SteamService.available = true
	var remote: Dictionary = cloud._build_payload(str(fake.owner))
	remote.campaign.unlocked = 2
	fake.cloud_files[cloud.CLOUD_FILE] = JSON.stringify(remote).to_utf8_buffer()
	var started := Time.get_ticks_usec()
	cloud._attach_account()
	report.cloud_ms = (Time.get_ticks_usec() - started) / 1000.0
	expect("cloud ready", cloud.cloud_ready and cloud._pulled, cloud.status)
	expect("owner bound", Campaign.cloud_owner == str(fake.owner))
	expect("progress merged", Campaign.unlocked == 2)
	expect("no pending writes", not cloud.shared_profile_pending() and not Campaign.persistence_busy())
	expect("one read and upload", fake.file_reads == 1 and fake.file_writes == 1)
	expect("menu ready", flow.can_launch())
	expect("cloud attach under one second", report.cloud_ms < 1000, report.cloud_ms)
	SteamService.available = false
	SteamService.native = null


func _probe_settlement(battle: Node) -> void:
	for i in range(20): await get_tree().process_frame
	var win := stage == "win"
	if stage == "invalid":
		# Invalidate only this process's in-memory reference. Never touch either
		# hard-linked file, including its timestamps.
		flow._startup_entry_provider._prepared_pack_files.executable_stamp = []
	var started := Time.get_ticks_usec()
	battle._end(win, "QA")
	await until(func(): return not flow.busy() or flow.phase == flow.Phase.ERROR, 60000)
	await RenderingServer.frame_post_draw
	report.settlement_ms = (Time.get_ticks_usec() - started) / 1000.0
	if stage == "invalid":
		expect("terminal held", flow.phase == flow.Phase.ERROR and flow.last_result.get("terminal_pending", false))
		expect("changed installation", flow.last_result.get("code") == "SPLIT_PACK_CHANGED_RESTART")
		expect("no settlement", not flow.last_result.get("terminal_completed", false))
		expect("no cloud rebaseline", not SteamCloud._actual_installed_identity().get("ok", false))
		expect("no battle receipt", battle._continue_receipt == null)
		return
	expect("terminal completed", flow.last_result.get("terminal_completed", false), flow.last_result.get("code", ""))
	expect("committed", flow.last_result.get("campaign_progress_committed", false))
	expect("report visible", is_instance_valid(battle.hud._end_root) and battle.hud._end_root.is_visible_in_tree())
	expect("chapter progress matches outcome", Campaign.unlocked == (2 if win else 1))
	expect("single claim", not flow.claim_campaign_completion(battle, win).ok)
	expect("report under one second", report.settlement_ms < 1000, report.settlement_ms)
