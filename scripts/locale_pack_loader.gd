extends RefCounted
## Manifest-driven, lazy-loading flat JSON locale pack loader.
## Source keys are Simplified Chinese (zh_CN); each enabled locale lives in its own
## flat {"source": "translation"} JSON dictionary under res://assets/localization/.

const MANIFEST_PATH := "res://assets/localization/manifest.json"
const SOURCE_LOCALE := "zh_CN"
const SOURCE_LABEL := "简体中文"

static var _manifest_loaded := false
static var _packs_by_id: Dictionary = {}
static var _pack_order: Array[String] = []
static var _dictionaries: Dictionary = {}
static var _char_maps: Dictionary = {}


static func reload_manifest(manifest_path: String = MANIFEST_PATH) -> void:
	_manifest_loaded = false
	_packs_by_id.clear()
	_pack_order.clear()
	_dictionaries.clear()
	_char_maps.clear()
	_ensure_manifest(manifest_path)


static func _ensure_manifest(manifest_path: String = MANIFEST_PATH) -> void:
	if _manifest_loaded:
		return
	_manifest_loaded = true
	if not FileAccess.file_exists(manifest_path):
		return
	var raw := FileAccess.get_file_as_string(manifest_path)
	if raw.is_empty():
		return
	var parsed: Variant = JSON.parse_string(raw)
	if not (parsed is Dictionary):
		return
	var packs: Variant = parsed.get("packs", [])
	if not (packs is Array):
		return
	var base_dir := manifest_path.get_base_dir()
	for entry in packs:
		if not (entry is Dictionary):
			continue
		if not bool(entry.get("enabled", false)):
			continue
		var code := String(entry.get("id", "")).strip_edges()
		var file_path := String(entry.get("file", "")).strip_edges()
		if code.is_empty() or code == SOURCE_LOCALE or file_path.is_empty():
			continue
		if not file_path.begins_with("res://") and not file_path.begins_with("user://"):
			file_path = base_dir.path_join(file_path)
		if not FileAccess.file_exists(file_path):
			continue
		var label := String(entry.get("label", code))
		var fallback := String(entry.get("fallback", SOURCE_LOCALE)).strip_edges()
		if fallback.is_empty():
			fallback = SOURCE_LOCALE
		var locales_match: Array[String] = []
		for item in entry.get("os_locales", [code]):
			var norm := String(item).strip_edges().to_lower().replace("-", "_")
			if not norm.is_empty():
				locales_match.append(norm)
		_packs_by_id[code] = {
			"id": code,
			"label": label,
			"file": file_path,
			"fallback": fallback,
			"os_locales": locales_match,
			"builtin": false,
		}
		if code not in _pack_order:
			_pack_order.append(code)


static func register_runtime_pack(code: String, label: String, translations: Dictionary, fallback: String = "en") -> void:
	_ensure_manifest()
	var clean_code := code.strip_edges()
	if clean_code.is_empty() or clean_code == SOURCE_LOCALE:
		return
	var fb := fallback.strip_edges()
	if fb.is_empty():
		fb = SOURCE_LOCALE
	_packs_by_id[clean_code] = {
		"id": clean_code,
		"label": label if not label.is_empty() else clean_code,
		"file": "",
		"fallback": fb,
		"os_locales": [clean_code.to_lower().replace("-", "_")],
		"builtin": false,
	}
	if clean_code not in _pack_order:
		_pack_order.append(clean_code)
	var clean: Dictionary = {}
	var cmap: Dictionary = {}
	var raw_cmap: Variant = translations.get("_char_map", {})
	if raw_cmap is Dictionary:
		for ch in raw_cmap.keys():
			if ch is String and ch.length() == 1 and raw_cmap[ch] is String and not String(raw_cmap[ch]).is_empty():
				cmap[ch] = String(raw_cmap[ch])
	for key in translations.keys():
		if key is String and key != "_meta" and key != "_char_map" and translations[key] is String:
			var val: String = translations[key]
			if not val.is_empty():
				clean[key] = val
	_dictionaries[clean_code] = clean
	_char_maps[clean_code] = cmap


static func available_languages() -> Array[Dictionary]:
	_ensure_manifest()
	var result: Array[Dictionary] = [
		{"id": SOURCE_LOCALE, "label": SOURCE_LABEL, "file": "", "fallback": SOURCE_LOCALE, "os_locales": ["zh_cn", "zh_hans"], "builtin": true},
	]
	for code in _pack_order:
		result.append(_packs_by_id[code].duplicate(true))
	return result


static func all_language_ids() -> Array[String]:
	var ids: Array[String] = []
	for item in available_languages():
		ids.append(String(item.id))
	return ids


static func is_supported(code: String) -> bool:
	_ensure_manifest()
	return code == SOURCE_LOCALE or _packs_by_id.has(code)


static func pack_info(code: String) -> Dictionary:
	_ensure_manifest()
	if code == SOURCE_LOCALE:
		return {"id": SOURCE_LOCALE, "label": SOURCE_LABEL, "file": "", "fallback": SOURCE_LOCALE, "builtin": true}
	return _packs_by_id.get(code, {})


static func fallback_language(code: String) -> String:
	_ensure_manifest()
	if _packs_by_id.has(code):
		return String(_packs_by_id[code].get("fallback", SOURCE_LOCALE))
	return SOURCE_LOCALE


static func match_os_locale(raw_locale: String) -> String:
	_ensure_manifest()
	var norm := raw_locale.strip_edges().to_lower().replace("-", "_")
	if norm.is_empty():
		return ""
	var parts := norm.split("_", false)
	if parts[0] == "zh":
		if "hans" in parts:
			return SOURCE_LOCALE
		if "hant" in parts or "tw" in parts or "hk" in parts or "mo" in parts:
			return "zh_TW" if _packs_by_id.has("zh_TW") else SOURCE_LOCALE
		return SOURCE_LOCALE
	for code in _pack_order:
		var pack: Dictionary = _packs_by_id[code]
		for prefix in pack.get("os_locales", []):
			if norm == prefix or norm.begins_with(prefix + "_"):
				return code
	return ""


static func dictionary_for(code: String) -> Dictionary:
	_ensure_manifest()
	if code == SOURCE_LOCALE or not _packs_by_id.has(code):
		return {}
	if _dictionaries.has(code):
		return _dictionaries[code]
	var file_path := String(_packs_by_id[code].get("file", ""))
	if file_path.is_empty() or not FileAccess.file_exists(file_path):
		_dictionaries[code] = {}
		_char_maps[code] = {}
		return _dictionaries[code]
	var raw := FileAccess.get_file_as_string(file_path)
	var parsed: Variant = JSON.parse_string(raw) if not raw.is_empty() else null
	var clean: Dictionary = {}
	var cmap: Dictionary = {}
	if parsed is Dictionary:
		var raw_cmap: Variant = parsed.get("_char_map", {})
		if raw_cmap is Dictionary:
			for ch in raw_cmap.keys():
				if ch is String and ch.length() == 1 and raw_cmap[ch] is String and not String(raw_cmap[ch]).is_empty():
					cmap[ch] = String(raw_cmap[ch])
		for key in parsed.keys():
			if key is String and key != "_meta" and key != "_char_map" and parsed[key] is String:
				var val: String = parsed[key]
				if not val.is_empty():
					clean[key] = val
	_dictionaries[code] = clean
	_char_maps[code] = cmap
	return clean


static func is_loaded(code: String) -> bool:
	return _dictionaries.has(code)


static func translate_exact(code: String, source: String) -> String:
	if source.is_empty() or code == SOURCE_LOCALE:
		return ""
	var table := dictionary_for(code)
	return String(table.get(source, ""))


static func translate_fallback_chars(code: String, source: String) -> String:
	if source.is_empty() or code == SOURCE_LOCALE:
		return ""
	dictionary_for(code)
	var cmap: Dictionary = _char_maps.get(code, {})
	if cmap.is_empty():
		return ""
	var out := ""
	var changed := false
	for i in range(source.length()):
		var ch := source.substr(i, 1)
		if cmap.has(ch):
			out += String(cmap[ch])
			changed = true
		else:
			out += ch
	return out if changed else ""
