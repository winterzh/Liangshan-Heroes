extends Node
## Compare fixed animation states in packaged Windows builds. The active battle
## supplies the actual unit definitions, map and Art. Nothing is written to a slot.
const MENU = preload("res://scenes/menu.tscn")
const SHADOW = preload("res://scripts/world_shadow.gd")
const MAP = preload("res://scripts/game_map.gd")
const UNIT = preload("res://scripts/unit.gd")
const KINDS := ["liang_dao", "liang_gong", "guan_dao", "guan_gong", "guan_zhanzi", "lou_luo", "siege_cata", "wu_song"]
const TOTAL := 144
const DIRECTIONS := ["se", "sw", "ne", "nw"]
var report := {"checks": [], "images": [], "samples": []}
var output: String
var bodies: Array[Unit] = []


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	output = OS.get_environment("LSH_ACCEPT_REPORT")
	var profile := OS.get_environment("LSH_CONTINUE_FLOW_PROFILE")
	if output.is_empty() or profile.is_empty() or OS.get_environment("STEAM_DISABLED") != "1" \
			or not OS.get_user_data_dir().replace("\\", "/").begins_with(profile + "/appdata/"):
		get_tree().quit(2)
		return
	report.pid = OS.get_process_id()
	_run.call_deferred()


func check(label: String, valid: bool) -> bool:
	report.checks.append({"check": label, "passed": valid})
	if not valid:
		print("RENDER FAIL ", label)
	return valid


func finish() -> void:
	report.passed = report.checks.all(func(item): return item.passed)
	var f := FileAccess.open(output, FileAccess.WRITE)
	f.store_string(JSON.stringify(report, "  "))
	f.close()
	get_tree().quit(0 if report.passed else 1)


func wait_until(test: Callable) -> bool:
	var deadline := Time.get_ticks_msec() + 150000
	while not test.call() and Time.get_ticks_msec() < deadline:
		if ContinueFlow.phase == ContinueFlow.Phase.ERROR:
			print("Startup check failed ", ContinueFlow.last_result.get("code", ""))
			return false
		await get_tree().process_frame
	return test.call()


func _run() -> void:
	check("Windows Vulkan", OS.get_name() == "Windows" and RenderingServer.get_current_rendering_driver_name() == "vulkan")
	check("720p", get_viewport().get_visible_rect().size == Vector2(1280, 720))
	AudioServer.set_bus_mute(0, true)
	Settings.edge_scroll = false
	Settings.show_healthbars = true
	if not check("offline startup", await wait_until(func(): return ContinueFlow.can_launch())):
		finish()
		return
	var menu = MENU.instantiate()
	get_tree().root.add_child(menu)
	get_tree().current_scene = menu
	for i in 4:
		await RenderingServer.frame_post_draw
	Campaign.skirmish = true
	Campaign.defense_random = false
	Campaign.defense_waves = 30
	menu._launch()
	if not check("battle", await wait_until(func():
			var scene = get_tree().current_scene
			return is_instance_valid(scene) and scene.scene_file_path == "res://scenes/main.tscn" and scene.is_node_ready())):
		finish()
		return
	var b = get_tree().current_scene
	if not check("unit roster", b._defs.has_all(KINDS)):
		print("Missing ", KINDS.filter(func(k): return not b._defs.has(k)))
		finish()
		return
	get_tree().paused = true
	var view := SubViewport.new()
	view.size = Vector2i(1536, 1536)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.transparent_bg = true
	add_child(view)
	var world := Node2D.new()
	world.transform = MAP.ISO
	view.add_child(world)
	var batch = SHADOW.ShadowBatch.new()
	batch.setup(b)
	world.add_child(batch)
	batch.set_process(false)
	for i in TOTAL:
		var kind: String = KINDS[i % KINDS.size()]
		var actor := UNIT.new()
		actor.setup(kind, b._defs[kind], int(kind.begins_with("guan") or kind == "siege_cata"), b, b.map)
		actor.entity_id = i + 1
		actor.process_mode = Node.PROCESS_MODE_DISABLED
		world.add_child(actor)
		bodies.append(actor)
	# Pause physics and restore the original array before removing the viewport.
	var old_units: Array = b.units
	var old_lite: bool = b._lite_fx
	var old_count: int = b._mob_count
	b.units = bodies
	b._lite_fx = false
	b._mob_count = TOTAL
	for mode in ["idle", "walk", "attack", "hurt", "death", "select", "hidden", "return"]:
		_pose(mode)
		batch._update_visible_units()
		for frame in 3:
			await RenderingServer.frame_post_draw
		var expected := 96 if mode == "hidden" else TOTAL
		check("visible shadows " + mode, batch.active_count == expected)
		var image := view.get_texture().get_image()
		var file := output.get_base_dir().path_join(mode + ".png")
		check("nonempty " + mode, image.get_used_rect().get_area() > 1000000)
		check("capture " + mode, image.save_png(file) == OK)
		var data := []
		for index in batch.active_count:
			data.append(batch.paired_multimesh.get_instance_transform_2d(index))
			data.append(batch.paired_multimesh.get_instance_color(index))
		var hash_ctx := HashingContext.new()
		hash_ctx.start(HashingContext.HASH_SHA256)
		hash_ctx.update(var_to_bytes(data))
		report.images.append({"mode": mode, "count": batch.active_count, "shadow": hash_ctx.finish().hex_encode()})
	# No readback within the samples. Force a full redraw and time only the
	# process_frame to frame_pre_draw interval. Collect unchanged slots too.
	_pose("walk")
	for frame in 5:
		await RenderingServer.frame_post_draw
	for sample in 48:
		var t := Time.get_ticks_usec()
		for i in 6:
			batch._update_visible_units()
		var shadow_us := (Time.get_ticks_usec() - t) / 6.0
		for u in bodies:
			u.position += Vector2(1, 1) if sample % 2 == 0 else Vector2(-1, -1)
		t = Time.get_ticks_usec()
		batch._update_visible_units()
		var moved_us := Time.get_ticks_usec() - t
		await get_tree().process_frame
		t = Time.get_ticks_usec()
		for u in bodies:
			u.queue_redraw()
		await RenderingServer.frame_pre_draw
		report.samples.append([shadow_us, moved_us, Time.get_ticks_usec() - t])
		await RenderingServer.frame_post_draw
	b.units = old_units
	b._lite_fx = old_lite
	b._mob_count = old_count
	view.queue_free()
	bodies.clear()
	await get_tree().process_frame
	check("restored roster", is_same(old_units, b.units) and b.gameplay_rng_fault().is_empty())
	finish()


func _pose(mode: String) -> void:
	for i in bodies.size():
		var u := bodies[i]
		u.position = MAP.ISO_INV * Vector2((i % 12) * 128 + 64, floori(i / 12.0) * 128 + 92)
		u.animation_direction = DIRECTIONS[floori(i / 8.0) % 4]
		u.face_left = u.animation_direction.ends_with("w")
		u._anim_t = i * 0.19
		u._idle_t = i * 0.31
		u._move_blend = 1.0 if mode == "walk" else 0.0
		u._lunge = 0.07 + float(i % 15) / 17.0 if mode == "attack" else 0.0
		u._flinch = Vector2(-3, 1) if mode == "hurt" else Vector2.ZERO
		u._flash = 0.05 if mode == "hurt" else 0.0
		u._dying = mode == "death"
		u._death_t = u.DEATH_DUR * (0.15 + float(i % 7) * 0.12) if u._dying else 0.0
		u.hp = 0.0 if u._dying else u.max_hp * (0.3 if mode == "hurt" else 1.0)
		u.selected = mode == "select"
		u.is_active = u.selected and i % 3 == 1
		u.visible = mode != "hidden" or i % 3 != 0
		u.queue_redraw()
