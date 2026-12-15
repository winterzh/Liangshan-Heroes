extends RefCounted
## No save/version/environment identity input. The host reads this exact rules string too.
const INPUT_RULES_JSON := """{"schema":1,"header":"liangshan-installed-inputs-v1","roots":["scripts","scenes","assets","content","scenarios","fonts","shaders","addons"],"required_roots":["scripts","scenes"],"root_files":["project.godot","export_presets.cfg","icon.png","icon.png.import","icon.ico"],"required_files":["project.godot"],"optional_content":["content/units.json","content/abilities.json"],"skip_directories":[".godot",".git","__pycache__"],"import_ignore_is_exclusion":false,"derived":"scripts/run_build_identity.gd","max_files":60000,"max_bytes":34359738368,"max_depth":40}"""
const BUILD_PATH := "res://scripts/run_build_identity.gd"
const PROVIDER_PATH := "res://scripts/run_content_identity.gd"
const SPLIT_PACK_FEATURE := "lsh_windows_split_pack"
const SPLIT_IDENTITY_DOMAIN := "liangshan-windows-split-v1"
var _rules: Dictionary = {}
var _files: Dictionary = {}
var _dirs: Dictionary = {}
var _case_paths: Dictionary = {}
var _total_bytes: int = 0
var _error := ""
var _stamps: Dictionary = {}
var _verify_rows: Dictionary = {}
var _verify_stamps: Dictionary = {}
var _source_read_cancelable := false
var _source_dir_access: DirAccess
var _scan_thread: Thread
var _scan_context: Dictionary
var _prepared_pack_files: Dictionary = {}
var _scan_cancel := Mutex.new()
var _scan_cancelled := false

func _bad(code: String) -> Dictionary:
	return {"ok": false, "code": code, "save_eligible": false, "save_code": code, "identity_scope": "installed_inputs"}

func _sha_text(text: String) -> String:
	return text.sha256_text()

func _valid_sha(value: Variant) -> bool:
	if typeof(value) != TYPE_STRING or value.length() != 64: return false
	for ch in value.to_utf8_buffer():
		if not (ch >= 48 and ch <= 57) and not (ch >= 97 and ch <= 102): return false
	return true

func _path_ok(path: String) -> bool:
	if path.is_empty() or path.is_absolute_path() or "\\" in path or ":" in path: return false
	for part in path.split("/"):
		if part in ["", ".", ".."]: return false
	for ch in path.to_utf8_buffer():
		if ch < 32 or ch == 127: return false
	return true

func _register(path: String) -> bool:
	if not _path_ok(path):
		_error = "INPUT_PATH"
		return false
	var folded: String = path.to_lower()
	if _case_paths.has(folded) and _case_paths[folded] != path:
		_error = "INPUT_CASE_COLLISION"
		return false
	_case_paths[folded] = path
	return true

func _no_link(path: String) -> bool:
	var current: String = path.simplify_path()
	var parent_path := current.get_base_dir()
	while current.length() > 3 and current != parent_path:
		var valid: bool
		if _source_dir_access != null:
			# Windows DirAccess.open() changes and restores the process working
			# directory. Reuse an accessor for absolute, live attribute checks.
			valid = _source_dir_access.dir_exists(parent_path) and not _source_dir_access.is_link(current)
		else:
			var parent := DirAccess.open(parent_path)
			valid = parent != null and not parent.is_link(current.get_file())
		if not valid:
			_error = "INPUT_LINK_OR_PARENT"
			return false
		current = parent_path
		parent_path = current.get_base_dir()
	return true

func _file(base: String, relative: String) -> void:
	if not _error.is_empty() or relative == String(_rules.derived) or _files.has(relative): return
	if _source_read_cancelable and _scan_was_cancelled():
		_error = "IDENTITY_CANCELLED"
		return
	if not _register(relative): return
	var absolute: String = base.path_join(relative)
	if not _no_link(absolute): return
	var file := FileAccess.open(absolute, FileAccess.READ)
	if file == null:
		_error = "INPUT_UNREADABLE:" + relative
		return
	var size: int = file.get_length()
	file.close()
	if _files.size() >= int(_rules.max_files) or size < 0 or size > int(_rules.max_bytes) - _total_bytes:
		_error = "INPUT_BUDGET"
		return
	var before_time: int = FileAccess.get_modified_time(absolute)
	var digest: String
	if _verify_rows.is_empty():
		digest = _hash_scan_file(absolute) if _source_read_cancelable and size > 4 * 1024 * 1024 else FileAccess.get_sha256(absolute)
	else:
		if not _verify_rows.has(relative) or size != _verify_rows[relative].bytes or before_time != _verify_stamps.get(relative):
			_error = "INPUT_LIST_CHANGED:" + relative
			return
		digest = _verify_rows[relative].sha256
	file = FileAccess.open(absolute, FileAccess.READ)
	if file == null:
		_error = "INPUT_DISAPPEARED:" + relative
		return
	var after_size: int = file.get_length()
	file.close()
	if not _valid_sha(digest) or after_size != size or FileAccess.get_modified_time(absolute) != before_time:
		_error = "INPUT_CHANGED:" + relative
		return
	_files[relative] = {"path": relative, "bytes": size, "sha256": digest}
	_stamps[relative] = before_time
	_total_bytes += size

func _walk(base: String, relative: String, depth: int) -> void:
	if not _error.is_empty(): return
	if depth > int(_rules.max_depth):
		_error = "INPUT_DEPTH"
		return
	if not _register(relative) or not _no_link(base.path_join(relative)): return
	var dir := DirAccess.open(base.path_join(relative))
	if dir == null:
		_error = "INPUT_DIRECTORY_UNREADABLE:" + relative
		return
	_dirs[relative] = true
	# .gdignore is an import hint, not proof that explicit load/FileAccess cannot read a file.
	dir.include_hidden = true
	dir.include_navigational = false
	if dir.list_dir_begin() != OK:
		_error = "INPUT_DIRECTORY_LIST:" + relative
		return
	var name: String = dir.get_next()
	while not name.is_empty():
		if dir.is_link(name):
			_error = "INPUT_LINK:" + relative.path_join(name)
			break
		if dir.current_is_dir():
			if name not in _rules.skip_directories: _walk(base, relative.path_join(name), depth + 1)
		else:
			_file(base, relative.path_join(name))
		if not _error.is_empty(): break
		name = dir.get_next()
	dir.list_dir_end()

func _optional(base: String, relative: String) -> Dictionary:
	if _files.has(relative):
		var row: Dictionary = _files[relative].duplicate()
		row["present"] = true
		return row
	# These JSON files are opened directly by Defs; keep explicit absence markers too.
	if FileAccess.file_exists(base.path_join(relative)):
		_file(base, relative)
		if _files.has(relative):
			var row: Dictionary = _files[relative].duplicate()
			row["present"] = true
			return row
	if DirAccess.dir_exists_absolute(base.path_join(relative)): _error = "CONTENT_INPUT_TYPE:" + relative
	return {"path": relative, "present": false, "bytes": 0, "sha256": ""}

func _source_snapshot(base: String, provider_relative: String, verify_rows: Dictionary = {}, verify_stamps: Dictionary = {}) -> Dictionary:
	_files = {}; _dirs = {}; _case_paths = {}; _stamps = {}; _total_bytes = 0; _error = ""
	_verify_rows = verify_rows; _verify_stamps = verify_stamps
	if not base.is_absolute_path() or not _no_link(base): return _bad("SOURCE_ROOT")
	for name in _rules.root_files:
		var relative: String = name
		if FileAccess.file_exists(base.path_join(relative)):
			_file(base, relative)
		elif relative in _rules.required_files:
			return _bad("SOURCE_REQUIRED_FILE:" + relative)
		else:
			if DirAccess.dir_exists_absolute(base.path_join(relative)): return _bad("SOURCE_FILE_TYPE:" + relative)
			_dirs["@file/" + relative] = false
	for name in _rules.roots:
		var relative: String = name
		if DirAccess.dir_exists_absolute(base.path_join(relative)):
			_walk(base, relative, 0)
		elif relative in _rules.required_roots:
			return _bad("SOURCE_REQUIRED_DIRECTORY:" + relative)
		else:
			if FileAccess.file_exists(base.path_join(relative)): return _bad("SOURCE_DIRECTORY_TYPE:" + relative)
			_dirs[relative] = false
	_file(base, provider_relative) # Also pins the actual reviewed provider when loaded from scratchpad.
	var optional: Array[Dictionary] = []
	for relative in _rules.optional_content: optional.append(_optional(base, String(relative)))
	if not _error.is_empty(): return _bad(_error)
	var rules_sha := _sha_text(INPUT_RULES_JSON)
	var lines := PackedStringArray([String(_rules.header), "rules\t" + rules_sha])
	var dir_names: Array = _dirs.keys()
	dir_names.sort()
	for name in dir_names: lines.append("D\t%s\t%d" % [name, 1 if _dirs[name] else 0])
	var names: Array = _files.keys()
	names.sort()
	var records: Array[Dictionary] = []
	var native: Array[Dictionary] = []
	for name in names:
		var row: Dictionary = _files[name]
		lines.append("F\t%s\t%d\t%s" % [name, row.bytes, row.sha256])
		records.append(row)
		if String(name).begins_with("addons/") and String(name).get_extension() in ["dll", "so", "dylib", "gdextension"]: native.append(row)
	for row in optional: lines.append("O\t%s\t%d" % [row.path, 1 if row.present else 0])
	lines.append("") # The final newline is part of the identity format.
	var result: Dictionary = {"ok": true, "code": "OK", "schema": 1, "rules_sha256": rules_sha,
		"source_sha256": _sha_text("\n".join(lines)), "file_count": records.size(), "total_bytes": _total_bytes,
		"files": records, "directories": _dirs.duplicate(), "optional_content": optional, "native_files": native,
		"provider_path": provider_relative, "provider_sha256": String(_files[provider_relative].sha256)}
	if verify_rows.is_empty():
		# The second pass builds its own tables and reads these records as the reference.
		var second: Dictionary = _source_snapshot(base, provider_relative, _files, _stamps)
		if not second.ok or second != result: return _bad("INPUT_ENUMERATION_CHANGED")
	return result

func _mount_status() -> Dictionary:
	var tree: MainLoop = Engine.get_main_loop()
	if not tree is SceneTree: return _bad("MOUNT_PROVENANCE_UNAVAILABLE")
	var updater: Node = (tree as SceneTree).root.get_node_or_null("AndroidUpdater")
	if updater == null or not updater.has_method("run_content_mount_identity"):
		return _bad("MOUNT_PROVENANCE_UNAVAILABLE")
	var proof: Variant = updater.call("run_content_mount_identity")
	if typeof(proof) != TYPE_DICTIONARY or proof.size() != 3 or typeof(proof.get("schema")) != TYPE_INT \
		or proof.get("schema") != 1 or typeof(proof.get("complete")) != TYPE_BOOL or proof.get("complete") != true \
		or typeof(proof.get("patch_sha256")) != TYPE_STRING:
		return _bad("MOUNT_PROVENANCE_INVALID")
	var patch: String = proof.patch_sha256
	if not patch.is_empty():
		return _bad("PATCH_MOUNT_UNSUPPORTED" if _valid_sha(patch) else "MOUNT_PROVENANCE_INVALID")
	return {"ok": true}

func _check_optional_content(rows: Array) -> Dictionary:
	if rows.size() != _rules.optional_content.size(): return _bad("BUILD_OPTIONAL_FIELDS")
	for i in range(rows.size()):
		var row: Variant = rows[i]
		if typeof(row) != TYPE_DICTIONARY or row.size() != 4 or row.get("path") != _rules.optional_content[i] \
			or typeof(row.get("present")) != TYPE_BOOL or typeof(row.get("bytes")) != TYPE_INT or typeof(row.get("sha256")) != TYPE_STRING:
			return _bad("BUILD_OPTIONAL_FIELDS")
		var path: String = "res://" + String(row.path)
		if FileAccess.file_exists(path) != bool(row.present): return _bad("CONTENT_PRESENCE_MISMATCH:" + String(row.path))
		if not row.present:
			if row.bytes != 0 or row.sha256 != "": return _bad("BUILD_OPTIONAL_FIELDS")
			continue
		var file := FileAccess.open(path, FileAccess.READ)
		if file == null: return _bad("CONTENT_UNREADABLE:" + String(row.path))
		var size: int = file.get_length()
		file.close()
		if not _valid_sha(row.sha256) or size != row.bytes or FileAccess.get_sha256(path) != row.sha256:
			return _bad("CONTENT_BYTES_MISMATCH:" + String(row.path))
	return {"ok": true}

func _native_export_check(rows: Array, exe: String, source_base: String = "") -> Dictionary:
	if rows.is_empty():
		return _bad("NATIVE_UNPINNED") if Engine.has_singleton("Steam") or ClassDB.class_exists("SteamStatsReader") else {"ok": true}
	# Only the fixed GodotSteam layout and optional complete read-only reader pair
	# are supported. Every binding and binary remains part of installed identity.
	if OS.get_name() != "Windows": return _bad("NATIVE_PLATFORM_UNSUPPORTED")
	var godotsteam_paths := ["addons/godotsteam/godotsteam.gdextension", "addons/godotsteam/win64/steam_api64.dll",
		"addons/godotsteam/win64/libgodotsteam.windows.template_debug.x86_64.dll", "addons/godotsteam/win64/libgodotsteam.windows.template_release.x86_64.dll"]
	var reader_paths := ["addons/steam_stats_reader/reader.gdextension", "addons/steam_stats_reader/steam_stats_reader.dll"]
	var seen: Dictionary = {}
	var pins: Dictionary = {}
	for row in rows:
		if typeof(row) != TYPE_DICTIONARY or row.size() != 3 or typeof(row.get("path")) != TYPE_STRING \
			or typeof(row.get("bytes")) != TYPE_INT or row.get("bytes") < 0 or row.get("bytes") > int(_rules.max_bytes) \
			or not _valid_sha(row.get("sha256")):
			return _bad("NATIVE_FIELDS")
		var path: String = row.path
		if not _path_ok(path) or path not in godotsteam_paths and path not in reader_paths: return _bad("NATIVE_LAYOUT_UNSUPPORTED")
		if seen.has(path): return _bad("NATIVE_DUPLICATE")
		seen[path] = true
		if path.get_extension() == "gdextension":
			# Export may rewrite a binding resource. Its source bytes are in the compiled manifest;
			# actual external library bytes below and the existing loaded-module probe verify runtime binding.
			if not ResourceLoader.exists("res://" + path): return _bad("NATIVE_BINDING_MISSING")
		elif path.get_extension() == "dll":
			if pins.has(path.get_file()): return _bad("NATIVE_DUPLICATE")
			pins[path.get_file()] = row
		else:
			return _bad("NATIVE_LAYOUT_UNSUPPORTED")
	if not Engine.has_singleton("Steam"): return _bad("NATIVE_NOT_LOADED")
	for path in godotsteam_paths:
		if not seen.has(path): return _bad("NATIVE_PIN_MISSING:" + path)
	var has_reader: bool = seen.has(reader_paths[0]) or seen.has(reader_paths[1])
	if has_reader:
		for path in reader_paths:
			if not seen.has(path): return _bad("NATIVE_PIN_MISSING:" + path)
		if not ClassDB.class_exists("SteamStatsReader"): return _bad("NATIVE_READER_NOT_LOADED")
	elif ClassDB.class_exists("SteamStatsReader"):
		return _bad("NATIVE_READER_UNPINNED")
	var mode := "debug" if OS.has_feature("editor") else "release"
	var runtime_binaries := ["steam_api64.dll", "libgodotsteam.windows.template_%s.x86_64.dll" % mode]
	if has_reader: runtime_binaries.append("steam_stats_reader.dll")
	for name in runtime_binaries:
		if not pins.has(name): return _bad("NATIVE_PIN_MISSING:" + name)
		var path: String = exe.get_base_dir().path_join(name) if source_base.is_empty() else source_base.path_join(String(pins[name].path))
		if not _no_link(path) or FileAccess.get_sha256(path) != pins[name].sha256:
			return _bad("NATIVE_BINARY_MISMATCH:" + name)
	return {"ok": true}

func resolve_runtime_identity() -> Dictionary:
	var context := _prepare_runtime_identity()
	if not context.ok: return context
	return _complete_runtime_identity(context, _read_runtime_identity_files(context))


# The Windows split build has already streamed both files on a worker. Each
# transaction must recheck that same installation, including mount and DLLs.
# Never accept a digest from a caller or rebaseline after a failed check.
func resolve_transaction_identity() -> Dictionary:
	if not OS.has_feature(SPLIT_PACK_FEATURE): return resolve_runtime_identity()
	var tree := Engine.get_main_loop() as SceneTree
	var flow := tree.root.get_node_or_null("ContinueFlow") if tree != null else null
	if flow == null: return _bad("SPLIT_PACK_CHANGED_RESTART")
	var actual: Dictionary = flow.revalidate_startup_identity()
	return actual if actual.get("ok", false) else _bad("SPLIT_PACK_CHANGED_RESTART")


func begin_runtime_identity_scan(prewarm := false) -> Error:
	_scan_context = _prepare_runtime_identity()
	if not _scan_context.ok: return OK
	_scan_context.prewarm = prewarm and not _scan_context.source_mode
	_scan_thread = Thread.new()
	var priority := Thread.PRIORITY_LOW if _scan_context.prewarm else Thread.PRIORITY_NORMAL
	var status := _scan_thread.start(_read_runtime_identity_files.bind(_scan_context, true), priority)
	if status != OK:
		_scan_thread = null
	return status


func runtime_identity_scan_pending() -> bool:
	return _scan_thread != null and _scan_thread.is_alive()


func finish_runtime_identity_scan() -> Dictionary:
	if not _scan_context.ok: return _scan_context
	var physical: Dictionary = _scan_thread.wait_to_finish()
	_scan_thread = null
	var mount := _mount_status()
	if not mount.ok: return mount
	if _scan_context.prewarm and physical.ok \
			and physical.executable_stamp != _installed_payload_stamp(_scan_context):
		return _bad("SPLIT_PACK_CHANGED_RESTART" if _scan_context.split_pack != "" else "PREWARM_EXECUTABLE_CHANGED")
	var result := _complete_runtime_identity(_scan_context, physical)
	if result.ok and _scan_context.prewarm:
		_prepared_pack_files = physical
	return result

func revalidate_prepared_runtime_identity() -> Dictionary:
	if _prepared_pack_files.is_empty(): return {}
	var mount := _mount_status()
	if not mount.ok or _prepared_pack_files.executable_stamp != _installed_payload_stamp(_scan_context): return {}
	var result := _complete_runtime_identity(_scan_context, _prepared_pack_files)
	if not _scan_context.split_pack.is_empty() and _prepared_pack_files.executable_stamp != _installed_payload_stamp(_scan_context):
		return _bad("SPLIT_PACK_CHANGED_RESTART")
	return result


func cancel_runtime_identity_scan() -> void:
	if _scan_thread == null: return
	_scan_cancel.lock()
	_scan_cancelled = true
	_scan_cancel.unlock()
	_scan_thread.wait_to_finish()
	_scan_thread = null


func _scan_was_cancelled() -> bool:
	_scan_cancel.lock()
	var cancelled := _scan_cancelled
	_scan_cancel.unlock()
	return cancelled


func _new_file_sha256(accelerated: bool) -> RefCounted:
	if accelerated and ClassDB.class_exists(&"RunWindowsSha256"):
		var native: RefCounted = ClassDB.instantiate(&"RunWindowsSha256")
		if native != null and native.start() == OK:
			return native
	var sha := HashingContext.new()
	return sha if sha.start(HashingContext.HASH_SHA256) == OK else null


func _hash_scan_file(path: String, accelerated := false) -> String:
	# Keep window close responsive even when the executable contains the full PCK.
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null: return ""
	var sha := _new_file_sha256(accelerated)
	if sha == null: return ""
	var modified := FileAccess.get_modified_time(path)
	var length := file.get_length()
	var remaining := length
	while remaining > 0:
		if _scan_was_cancelled(): return ""
		var count := mini(remaining, 1024 * 1024)
		var block := file.get_buffer(count)
		if block.size() != count or sha.update(block) != OK: return ""
		remaining -= count
	if file.get_length() != length or FileAccess.get_modified_time(path) != modified:
		return ""
	return sha.finish().hex_encode()


func _executable_stamp(path: String) -> Array[int]:
	if not _no_link(path): return []
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null: return []
	return [file.get_length(), FileAccess.get_modified_time(path)]


func _installed_payload_stamp(context: Dictionary) -> Array:
	if context.split_pack.is_empty():
		return _executable_stamp(context.exe)
	var bridge: RefCounted = ClassDB.instantiate(&"RunWindowsSha256")
	var stamp: PackedByteArray = bridge.payload_stamp(false)
	return [] if stamp.is_empty() else [stamp]


func _prepare_windows_pack(context: Dictionary) -> Dictionary:
	if OS.get_name() != "Windows" or OS.has_feature("editor"):
		return context
	var pack: String = context.exe.get_basename() + ".pck"
	if not OS.has_feature(SPLIT_PACK_FEATURE):
		return _bad("SPLIT_PACK_UNEXPECTED") if FileAccess.file_exists(pack) else context
	if not FileAccess.file_exists(pack):
		return _bad("SPLIT_PACK_MISSING")
	if not _no_link(pack):
		return _bad("SPLIT_PACK_UNREADABLE")
	if not ClassDB.class_exists(&"RunWindowsSha256"):
		return _bad("SPLIT_PACK_BRIDGE_MISSING")
	var bridge: RefCounted = ClassDB.instantiate(&"RunWindowsSha256")
	if bridge == null or not bridge.has_method("payload_stamp") or not bridge.has_method("uses_default_project"):
		return _bad("SPLIT_PACK_BRIDGE_MISSING")
	if not bridge.uses_default_project():
		return _bad("SPLIT_PACK_LAUNCH_UNSUPPORTED")
	var startup_stamp: PackedByteArray = bridge.payload_stamp(true)
	if startup_stamp.is_empty():
		return _bad("SPLIT_PACK_UNREADABLE")
	context.split_pack = pack
	context.launch_stamp = [startup_stamp]
	if _installed_payload_stamp(context) != context.launch_stamp:
		return _bad("SPLIT_PACK_CHANGED_RESTART")
	return context


func _prepare_runtime_identity() -> Dictionary:
	_rules = JSON.parse_string(INPUT_RULES_JSON)
	var mount := _mount_status()
	if not mount.ok: return mount
	# The script backing distinguishes sources from a compiled export even when
	# Godot has already consumed --main-pack.
	var script: Script = get_script()
	var source_mode := script.has_source_code()
	var resource := script.resource_path
	var context := {
		"ok": true, "exe": OS.get_executable_path(), "source_mode": source_mode,
		"source_base": "", "provider_relative": "", "provider_source": "", "split_pack": "", "launch_stamp": [],
	}
	if source_mode:
		if not OS.has_feature("editor"): return _bad("SOURCE_BACKING_UNSUPPORTED")
		if not resource.begins_with("res://"): return _bad("SOURCE_PROVIDER_UNREADABLE")
		context.source_base = ProjectSettings.globalize_path("res://").simplify_path()
		context.provider_relative = resource.trim_prefix("res://")
		context.provider_source = script.source_code
	elif resource != PROVIDER_PATH:
		return _bad("BUILD_PROVIDER_PATH")
	else:
		return _prepare_windows_pack(context)
	return context


# Called once per provider from the menu worker. Use only filesystem IO and
# provider-local data here. Mount, script and native binding access stay on main.
func _read_runtime_identity_files(context: Dictionary, cancelable := false) -> Dictionary:
	_source_read_cancelable = cancelable
	var exe: String = context.exe
	if not exe.is_absolute_path() or not _no_link(exe): return _bad("ENGINE_BINARY_UNREADABLE")
	var prewarm: bool = context.get("prewarm", false)
	var split_pack: String = context.split_pack
	var stamp: Array = _installed_payload_stamp(context) if prewarm or not split_pack.is_empty() else []
	if not split_pack.is_empty() and stamp != context.launch_stamp:
		return _bad("SPLIT_PACK_CHANGED_RESTART")
	var accelerated: bool = not context.source_mode and OS.get_name() == "Windows" and OS.has_feature("steam")
	var engine_sha := _hash_scan_file(exe, accelerated) if cancelable else FileAccess.get_sha256(exe)
	if not _valid_sha(engine_sha): return _bad("ENGINE_BINARY_UNREADABLE")
	if not split_pack.is_empty():
		var pack_sha := _hash_scan_file(split_pack, accelerated) if cancelable else FileAccess.get_sha256(split_pack)
		if stamp != _installed_payload_stamp(context): return _bad("SPLIT_PACK_CHANGED_RESTART")
		if not _valid_sha(pack_sha): return _bad("SPLIT_PACK_UNREADABLE")
		# Same slot field and schema as the embedded layout, with both physical files bound.
		engine_sha = _sha_text("%s\n%s\n%s" % [SPLIT_IDENTITY_DOMAIN, engine_sha, pack_sha])
	elif prewarm and (stamp.is_empty() or stamp != _installed_payload_stamp(context)):
		return _bad("PREWARM_EXECUTABLE_CHANGED")
	var snapshot: Dictionary = {}
	if context.source_mode:
		var base: String = context.source_base
		var relative: String = context.provider_relative
		var file := FileAccess.open(base.path_join(relative), FileAccess.READ)
		if file == null: return _bad("SOURCE_PROVIDER_UNREADABLE")
		var raw := file.get_as_text()
		file.close()
		var source_code: String = context.provider_source
		if raw.trim_prefix("\ufeff").replace("\r\n", "\n") != source_code.trim_prefix("\ufeff").replace("\r\n", "\n"):
			return _bad("SOURCE_EXECUTING_PROVIDER_MISMATCH")
		if OS.get_name() == "Windows":
			_source_dir_access = DirAccess.open(base)
		snapshot = _source_snapshot(base, relative)
		_source_dir_access = null
		if not snapshot.ok: return snapshot
	return {"ok": true, "engine_sha": engine_sha, "snapshot": snapshot, "executable_stamp": stamp}


func _complete_runtime_identity(context: Dictionary, physical: Dictionary) -> Dictionary:
	if not physical.ok: return physical
	var source_mode: bool = context.source_mode
	var snapshot: Dictionary = physical.snapshot
	if not source_mode:
		if not ResourceLoader.exists(BUILD_PATH): return _bad("BUILD_IDENTITY_MISSING")
		# Dynamic load after Updater, no Autoload/global symbol or preloaded base constant.
		var build: Resource = ResourceLoader.load(BUILD_PATH, "GDScript", ResourceLoader.CACHE_MODE_IGNORE)
		if not build is Script: return _bad("BUILD_IDENTITY_SCRIPT")
		if (build as Script).has_source_code(): return _bad("BUILD_IDENTITY_BACKING")
		var constants: Dictionary = (build as Script).get_script_constant_map()
		var value: Variant = constants.get("IDENTITY")
		if typeof(value) != TYPE_DICTIONARY: return _bad("BUILD_IDENTITY_FIELDS")
		snapshot = value
		var fields := ["schema", "rules_sha256", "source_sha256", "file_count", "total_bytes", "optional_content", "native_files", "provider_path", "provider_sha256"]
		if snapshot.size() != fields.size(): return _bad("BUILD_IDENTITY_FIELDS")
		for field in fields:
			if not snapshot.has(field): return _bad("BUILD_IDENTITY_FIELDS")
		if typeof(snapshot.schema) != TYPE_INT or snapshot.schema != 1 or snapshot.rules_sha256 != _sha_text(INPUT_RULES_JSON) \
			or not _valid_sha(snapshot.source_sha256) or not _valid_sha(snapshot.provider_sha256) \
			or snapshot.provider_path != PROVIDER_PATH.trim_prefix("res://") \
			or typeof(snapshot.file_count) != TYPE_INT or snapshot.file_count <= 0 or snapshot.file_count > int(_rules.max_files) \
			or typeof(snapshot.total_bytes) != TYPE_INT or snapshot.total_bytes < 0 or snapshot.total_bytes > int(_rules.max_bytes) \
			or typeof(snapshot.optional_content) != TYPE_ARRAY or typeof(snapshot.native_files) != TYPE_ARRAY:
			return _bad("BUILD_IDENTITY_FIELDS")
	var native: Dictionary = _native_export_check(snapshot.native_files, context.exe, context.source_base)
	if not native.ok: return native
	var optional: Dictionary = _check_optional_content(snapshot.optional_content)
	if not optional.ok: return optional
	return {"ok": true, "code": "OK", "identity_schema": 1, "identity_scope": "installed_inputs",
		"content_version": "source-v1:" + String(snapshot.source_sha256), "source_sha256": snapshot.source_sha256,
		"engine_binary_sha256": physical.engine_sha, "source_mode": source_mode, "save_eligible": true, "save_code": "OK",
		"rules_sha256": snapshot.rules_sha256, "file_count": snapshot.file_count, "total_bytes": snapshot.total_bytes,
		"provider_sha256": snapshot.provider_sha256, "optional_content": snapshot.optional_content}
