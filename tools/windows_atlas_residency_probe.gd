extends Node
## Packaged Windows regression for shared and mid-battle atlases. This probe
## never drives or modifies a live save. The launcher supplies a private profile.
const MENU = preload("res://scenes/menu.tscn")
const DIRECTIONS := ["se", "sw", "ne", "nw"]
const GROUPS := [
	["guan_dao", "hurt"], ["guan_gong", "hurt"], ["siege_cata", "idle"],
	["siege_cata", "walk"], ["siege_cata", "attack"], ["siege_cata", "death"],
	["guan_zhanzi", "idle"], ["guan_zhanzi", "walk"], ["guan_zhanzi", "attack"],
	["guan_zhanzi", "hurt"], ["guan_zhanzi", "death"],
]
var output := ""
var report := {"checks": [], "frames": {}, "textures": {}, "loads_ms": {}, "cycles": []}


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	output = OS.get_environment("LSH_ACCEPT_REPORT")
	_run.call_deferred()


func check(label: String, ok: bool) -> bool:
	report.checks.append({"check": label, "passed": ok})
	if not ok:
		print("ATLAS FAIL ", label)
	return ok


func finish() -> void:
	report.passed = report.checks.all(func(c): return c.passed)
	var stream := FileAccess.open(output, FileAccess.WRITE)
	stream.store_string(JSON.stringify(report, "  "))
	stream.close()
	get_tree().quit(0 if report.passed else 1)


func until(test: Callable, timeout_ms := 15000) -> bool:
	var end := Time.get_ticks_msec() + timeout_ms
	while not test.call() and Time.get_ticks_msec() < end:
		await get_tree().process_frame
	return test.call()


func _run() -> void:
	var profile := OS.get_environment("LSH_CONTINUE_FLOW_PROFILE")
	if output.is_empty() or profile.is_empty() or OS.get_environment("STEAM_DISABLED") != "1" \
			or not OS.get_user_data_dir().replace("\\", "/").begins_with(profile + "/appdata/"):
		get_tree().quit(2)
		return
	report.pid = OS.get_process_id()
	check("Windows Vulkan", OS.get_name() == "Windows" and RenderingServer.get_current_rendering_driver_name() == "vulkan")
	check("720p", get_viewport().get_visible_rect().size == Vector2(1280, 720))
	AudioServer.set_bus_mute(0, true)
	Settings.edge_scroll = false
	if not check("offline startup", await until(func(): return ContinueFlow.can_launch(), 60000)):
		finish()
		return
	if OS.get_environment("LSH_ACCEPT_STAGE") == "atlas":
		_measure_art()
		if report.checks.all(func(c): return c.passed):
			for side in [96, 160]:
				await _capture(side)
	else:
		await _interrupt()
	finish()


func _measure_art() -> void:
	var candidate := OS.get_environment("LSH_SOURCE_BUILD") == "candidate"
	var atlases := {}
	for action in GROUPS:
		for direction in DIRECTIONS:
			var tag := "%s_%s_%s" % [action[0], action[1], direction]
			var started := Time.get_ticks_usec()
			var frames: Array = Art.unit_anim_frames(action[0], action[1], direction)
			report.loads_ms[tag] = (Time.get_ticks_usec() - started) / 1000.0
			if not check("authored animation " + tag, not frames.is_empty() and frames.size() <= 8):
				return
			var params := []
			for frame: Texture2D in frames:
				var region := frame as AtlasTexture
				if not check("atlas region " + tag, region != null and region.atlas != null):
					return
				var atlas := region.atlas
				atlases[atlas.resource_path] = atlas
				params.append([atlas.resource_path, str(atlas.get_size()), str(region.region), str(region.margin),
					region.filter_clip, str(region.get_meta("draw_offset_px", Vector2.ZERO)),
					float(region.get_meta("draw_scale", 1.0))])
			report.frames[tag] = params
	check("all directions and 18 sheets", report.frames.size() == GROUPS.size() * DIRECTIONS.size() and atlases.size() == 18)
	# Reading pixels forces a driver sync. Keep it outside all CPU load timings.
	for path: String in atlases:
		var texture: Texture2D = atlases[path]
		var pixels := texture.get_image()
		if not check("readable " + path, pixels != null):
			return
		var single := path.ends_with("_hurt_direction4.png")
		check("mip policy " + path, pixels.has_mipmaps() != single)
		check("storage " + path, (pixels.get_format() == Image.FORMAT_BPTC_RGBA) == candidate)
		report.textures[path] = {"format": pixels.get_format(), "mips": pixels.get_mipmap_count(),
			"logical": str(texture.get_size()), "bytes": pixels.get_data_size()}


func _capture(side: int) -> void:
	var view := SubViewport.new()
	view.size = Vector2i(side * GROUPS.size() * DIRECTIONS.size(), side * 8)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var backdrop := ColorRect.new()
	backdrop.size = view.size
	backdrop.color = Color("#49554d")
	view.add_child(backdrop)
	for index in GROUPS.size():
		var group: Array = GROUPS[index]
		for d in DIRECTIONS.size():
			var frames: Array = Art.unit_anim_frames(group[0], group[1], DIRECTIONS[d])
			for i in frames.size():
				var rect := TextureRect.new()
				rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
				rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				rect.texture = frames[i]
				rect.size = Vector2(side, side)
				rect.position = Vector2(side * (index * DIRECTIONS.size() + d), i * side)
				backdrop.add_child(rect)
	for frame in 3:
		await RenderingServer.frame_post_draw
	var path := output.get_base_dir().path_join("atlas_%d.png" % side)
	check("render %d" % side, view.get_texture().get_image().save_png(path) == OK)
	view.queue_free()


func _interrupt() -> void:
	var menu: Node = MENU.instantiate()
	get_tree().root.add_child(menu)
	get_tree().current_scene = menu
	var previous: WeakRef
	var reuse := OS.get_environment("LSH_ACCEPT_STAGE") == "reuse"
	var sheet_ids := {}
	var sheet_refs := {}
	var owners := {}
	var repeats := 3 if reuse else 4
	for cycle in repeats:
		for frame in 4:
			await RenderingServer.frame_post_draw
		Campaign.skirmish = true
		Campaign.defense_random = false
		Campaign.defense_waves = 30
		menu = get_tree().current_scene
		menu._launch()
		var arrived := await until(func():
			var scene := get_tree().current_scene
			return is_instance_valid(scene) and scene.scene_file_path == "res://scenes/main.tscn" and scene.is_node_ready(), 50000)
		if not check("entered battle", arrived):
			return
		var b := get_tree().current_scene
		if not check("classic", b._official_context.get("mode") == "defense" and b._official_context.get("waves") == 30):
			return
		b.hud._intro_root.hide()
		b._on_intro_done()
		b.hud._on_start_pressed()
		var id := b.get_instance_id()
		owners[id] = true
		if not check("current queue", await until(func(): return Art._classic_prefetch_owner_id == id and Art._classic_prefetch_active)):
			return
		if reuse:
			# Expire only the first timer. The level dispatches the real wave
			# and schedules its normal next-wave prefetch.
			b.level._wave_t = 0.0
			if not check("opening assets settled", await until(func():
				return Art._classic_prefetch_wave == 1 and not Art._classic_prefetch_active)):
				return
			check("normal running wave", b.level._wave == 1 and b.enemies_alive() > 0 and b.gameplay_rng_fault().is_empty())
			sheet_refs.clear()
			var ids := {}
			for texture: Texture2D in Art._classic_texture_users:
				if texture is CompressedTexture2D and texture.get_load_path().ends_with(".bptc.ctex"):
					ids[texture.resource_path] = str(texture.get_instance_id())
					sheet_refs[texture.resource_path] = weakref(texture)
			check("eight distinct shared sheets", ids.size() == 8)
			if cycle == 0:
				sheet_ids = ids
			else:
				check("same backing textures as first battle", ids == sheet_ids)
		elif cycle % 2 == 1:
			if not check("staged", await until(func(): return Art._classic_prepared_bytes > 0)):
				return
		report.cycles.append({"cycle": cycle, "queued": Art._classic_prefetch_paths.size(),
			"staged": Art._classic_prepared_frames.size(), "estimate_bytes": Art._classic_prepared_bytes})
		check("estimate fits budget", Art._classic_prepared_bytes <= Art.CLASSIC_PREFETCH_TEXTURE_BUDGET)
		previous = weakref(b)
		b.hud.to_menu.emit()
		b = null
		var returned := await until(func():
			var scene := get_tree().current_scene
			return is_instance_valid(scene) and scene.scene_file_path == "res://scenes/menu.tscn")
		if not check("back to menu", returned):
			return
		check("released scene", await until(func(): return previous.get_ref() == null))
		check("cleared owner", await until(func(): return not Art._classic_prefetch_active and Art._classic_prefetch_owner_id == 0))
		check("staging released", Art._classic_texture_users.is_empty() and Art._classic_prepared_frames.is_empty()
			and Art._classic_prepared_bytes == 0 and Art._classic_prefetch_paths.is_empty())
		if reuse:
			for path: String in sheet_refs:
				check("shared pixel data still valid", sheet_refs[path].get_ref() != null
					and Art._prefetched_opening_textures.get(path) == sheet_refs[path].get_ref())
	check("distinct battles", owners.size() == repeats)
