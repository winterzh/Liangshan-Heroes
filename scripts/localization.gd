extends Node
## Display-only localization backed by manifest-driven, lazy-loading flat JSON packs.
## Source keys are the existing Simplified Chinese text (zh_CN);
## identifiers, saves, scenario names and gameplay values remain unchanged.

signal language_changed(locale: String)

const PackLoader := preload("res://scripts/locale_pack_loader.gd")
const MANIFEST_PATH := PackLoader.MANIFEST_PATH
const CATALOG_PATH := "res://assets/localization/catalog.json"
const PREFERENCE_PATH := "user://language.cfg"
const SOURCE_LOCALE := PackLoader.SOURCE_LOCALE
const LOCALES := ["zh_CN", "zh_TW", "en", "ja"]
const LANGUAGE_NAMES := ["简体中文", "繁體中文", "English", "日本語"]

var locale := SOURCE_LOCALE
var _test_override := false
var _translations: Array[Translation] = []
var _translations_by_locale: Dictionary = {}
var _loaded_dicts: Dictionary = {}
var _active_dict: Dictionary = {}
var _bindings: Dictionary = {}
var _bind_text_cache: Dictionary = {}
var _display_sources: Dictionary = {}
var _formatted_sources: Dictionary = {}
var _fixed_phrase_rows: Array = []
const FORMAT_HISTORY_LIMIT := 512


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	PackLoader.reload_manifest(MANIFEST_PATH)
	_ensure_locale_loaded(SOURCE_LOCALE)
	var preference := ConfigFile.new()
	var selected := ""
	if preference.load(PREFERENCE_PATH) == OK:
		var saved: Variant = preference.get_value("language", "locale", "")
		if saved is String and is_supported_locale(saved):
			selected = saved
	if selected.is_empty():
		selected = normalize_locale(OS.get_locale())
	var forced := OS.get_environment("LSH_LANGUAGE").strip_edges()
	_test_override = not forced.is_empty()
	if _test_override:
		selected = normalize_locale(forced)
	set_language(selected, false)


func available_languages() -> Array[Dictionary]:
	return PackLoader.available_languages()


func supported_locales() -> Array[String]:
	return PackLoader.all_language_ids()


func is_supported_locale(code: String) -> bool:
	return PackLoader.is_supported(code)


## Alphabetic / non-CJK locales (en, ru, de, es, ...) need wider layout budgets
## than compact CJK / Hangul scripts (zh_CN, zh_TW, ja, ko).
func is_wide_locale(code: String = "") -> bool:
	var target := locale if code.is_empty() else code
	return not (target in ["zh_CN", "zh_TW", "ja", "ko"])


## Full-width ideographic period only belongs to Chinese and Japanese.
func sentence_period(code: String = "") -> String:
	var target := locale if code.is_empty() else code
	return "。" if target in ["zh_CN", "zh_TW", "ja"] else "."


func register_runtime_pack(code: String, label: String, translations: Dictionary, fallback: String = "en") -> void:
	PackLoader.register_runtime_pack(code, label, translations, fallback)
	_loaded_dicts.erase(code)
	if _translations_by_locale.has(code):
		TranslationServer.remove_translation(_translations_by_locale[code])
		_translations.erase(_translations_by_locale[code])
		_translations_by_locale.erase(code)
	if locale == code:
		_ensure_locale_loaded(code)
		_active_dict = _loaded_dicts.get(code, {})
		_refresh_bindings()


## Explicit script wins over region: zh-Hans-TW still means Simplified Chinese.
func normalize_locale(value: String) -> String:
	var matched := PackLoader.match_os_locale(value)
	if not matched.is_empty():
		return matched
	var parts := value.replace("-", "_").to_lower().split("_", false)
	if parts.is_empty():
		return "en" if is_supported_locale("en") else SOURCE_LOCALE
	if parts[0] == "zh":
		if "hant" in parts:
			return "zh_TW" if is_supported_locale("zh_TW") else SOURCE_LOCALE
		if "hans" in parts:
			return SOURCE_LOCALE
		return "zh_TW" if ("tw" in parts or "hk" in parts or "mo" in parts) and is_supported_locale("zh_TW") else SOURCE_LOCALE
	if parts[0] == "ja" and is_supported_locale("ja"):
		return "ja"
	return "en" if is_supported_locale("en") else SOURCE_LOCALE


func set_language(value: String, persist := true) -> bool:
	if not is_supported_locale(value):
		return false
	_ensure_locale_loaded(value)
	var changed := locale != value or TranslationServer.get_locale() != value
	locale = value
	_active_dict = _loaded_dicts.get(locale, {})
	UITheme.apply_language_font(locale)
	TranslationServer.set_locale(locale)
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_title(text(String(ProjectSettings.get_setting("application/config/name"))))
	if persist and not _test_override:
		var preference := ConfigFile.new()
		preference.set_value("language", "locale", locale)
		var error := preference.save(PREFERENCE_PATH)
		if error != OK:
			push_warning("Could not save language preference: %s" % error_string(error))
		else:
			var cloud := get_node_or_null("/root/SteamCloud")
			if cloud != null:
				cloud.mark_dirty()
	if changed:
		_refresh_bindings()
		language_changed.emit(locale)
	return true


func cloud_text() -> String:
	return _language_config(locale).encode_to_text()


func default_cloud_text() -> String:
	return _language_config(normalize_locale(OS.get_locale())).encode_to_text()


func _language_config(selected: String) -> ConfigFile:
	var cfg := ConfigFile.new()
	cfg.set_value("language", "locale", selected)
	return cfg


func validate_cloud_text(value: String) -> bool:
	if value.to_utf8_buffer().size() > 4096:
		return false
	var cfg := ConfigFile.new()
	if cfg.parse(value) != OK:
		return false
	var selected: Variant = cfg.get_value("language", "locale", normalize_locale(OS.get_locale()))
	return selected is String and is_supported_locale(selected)


## Persistence is coordinated by SteamCloud after the complete payload validates.
func apply_cloud_text(value: String) -> bool:
	if not validate_cloud_text(value):
		return false
	var cfg := ConfigFile.new()
	cfg.parse(value)
	return set_language(String(cfg.get_value("language", "locale", normalize_locale(OS.get_locale()))), false)


func text(source: String) -> String:
	if source.is_empty():
		return ""
	if locale == SOURCE_LOCALE:
		return _display_sources.get(source, source)
	var hit: Variant = _active_dict.get(source)
	if hit is String and not hit.is_empty():
		return hit
	var canonical: String = _display_sources.get(source, source)
	if canonical != source:
		hit = _active_dict.get(canonical)
		if hit is String and not hit.is_empty():
			return hit
	var char_fb := PackLoader.translate_fallback_chars(locale, canonical)
	if not char_fb.is_empty():
		return char_fb
	var fb_locale := PackLoader.fallback_language(locale)
	if fb_locale != locale and fb_locale != SOURCE_LOCALE and is_supported_locale(fb_locale):
		_ensure_locale_loaded(fb_locale)
		var fb_dict: Dictionary = _loaded_dicts.get(fb_locale, {})
		var fb_hit: Variant = fb_dict.get(canonical)
		if fb_hit is String and not fb_hit.is_empty():
			return fb_hit
	return canonical


## Translate the template before substitution. Argument ordering and numeric types
## are preserved. Pass false for translate_arguments when args contain player text.
func format_text(source: String, args: Variant, translate_arguments := true) -> String:
	var localized_args: Variant = args
	if translate_arguments:
		if args is Array or args is PackedStringArray:
			var values: Array = []
			for value in args:
				values.append(text(String(value)) if value is String or value is StringName else value)
			localized_args = values
		elif args is String or args is StringName:
			localized_args = text(String(args))
	var result := text(source) % localized_args
	# A message may reach a display binding after it has already been formatted.
	# Retain its template and plain values, never a Unit or a gameplay callback.
	var values: Variant = args.duplicate(true) if args is Array or args is Dictionary else args
	if translate_arguments:
		if values is Array or values is PackedStringArray:
			var canonical: Array = []
			for value in values:
				canonical.append(_display_sources.get(String(value), value) if value is String or value is StringName else value)
			values = canonical
		elif values is String or values is StringName:
			values = _display_sources.get(String(values), values)
	_formatted_sources[result] = {"source": source, "args": values, "translate_arguments": translate_arguments}
	if _formatted_sources.size() > FORMAT_HISTORY_LIMIT:
		_formatted_sources.erase(_formatted_sources.keys()[0])
	return result


## Bind only intentional display properties; no scene scans or per-frame matching.
func bind_text(target: Object, source: String, property: StringName = &"text", suffix := "") -> void:
	if not is_instance_valid(target):
		return
	var key := _binding_key(target, property)
	var existing: Variant = _bindings.get(key)
	var cached: Variant = _bind_text_cache.get(key)
	var fmt: Variant = _formatted_sources.get(source)
	if existing is Dictionary and cached is Array:
		var eb: Dictionary = existing
		var ca: Array = cached
		if ca[0] == locale and ca[1] == source and ca[2] == suffix and target.get(property) == ca[3]:
			if fmt == null:
				if not eb.has("args") and not eb.has("render") and eb.get("source") == _display_sources.get(source, source):
					return
			elif eb.has("args") and eb.get("source") == fmt["source"] \
					and eb.get("translate_arguments") == fmt["translate_arguments"] \
					and eb.get("args") == fmt["args"]:
				return
	var descriptor: Dictionary
	if fmt != null:
		descriptor = (fmt as Dictionary).duplicate(true)
	else:
		descriptor = {"source": _display_sources.get(source, source)}
	descriptor["suffix"] = suffix
	_bind(target, property, descriptor)
	_bind_text_cache[key] = [locale, source, suffix, target.get(property)]


## Refresh already rendered, recent built-in log text; never apply to player input.
func current_text(display: String) -> String:
	if _formatted_sources.has(display):
		var descriptor: Dictionary = _formatted_sources[display]
		return format_text(descriptor["source"], descriptor["args"], descriptor["translate_arguments"])
	return text(_display_sources.get(display, display))


## Warm the existing locale tables a frame at a time during a cancellable load.
func prepare_fixed_phrase_languages(launch_active: Callable) -> bool:
	for code in supported_locales():
		if _translations_by_locale.has(code):
			continue
		await RenderingServer.frame_post_draw
		if not launch_active.call():
			return false
		_ensure_locale_loaded(code)
	return launch_active.call()


## Installed, finite phrase families only; never pass player text or save data.
## Register every rendered language as a lookup key in every language table.
## This survives process-local format-history eviction and needs no save fields.
func register_fixed_phrases(rows: Array) -> Dictionary:
	var all_locales := supported_locales()
	if rows.is_empty() or rows.size() > 256 or all_locales.is_empty():
		return {"ok": false, "code": "FIXED_PHRASE_INPUTS"}
	for code in all_locales:
		_ensure_locale_loaded(code)
	var aliases: Dictionary = {}
	for raw: Variant in rows:
		if typeof(raw) != TYPE_DICTIONARY or raw.size() != 2 or not raw.has_all(["source", "args"]) or typeof(raw.source) != TYPE_STRING or typeof(raw.args) != TYPE_ARRAY:
			return {"ok": false, "code": "FIXED_PHRASE_ROW"}
		var rendered: Array[String] = []
		for code in all_locales:
			var template := _lookup_for_locale(code, raw.source)
			if template.is_empty():
				return {"ok": false, "code": "FIXED_PHRASE_TEMPLATE", "source": raw.source}
			var args: Array = []
			for value: Variant in raw.args:
				if typeof(value) == TYPE_STRING:
					var translated := _lookup_for_locale(code, value)
					args.append(value if translated.is_empty() else translated)
				elif typeof(value) == TYPE_INT:
					args.append(value)
				else:
					return {"ok": false, "code": "FIXED_PHRASE_ARGUMENT"}
			if not _fixed_phrase_format_valid(template, args):
				return {"ok": false, "code": "FIXED_PHRASE_FORMAT", "source": raw.source}
			rendered.append(template % args)
		for alias: String in rendered:
			if aliases.has(alias) and aliases[alias] != rendered:
				return {"ok": false, "code": "FIXED_PHRASE_ALIAS_CONFLICT"}
			aliases[alias] = rendered
	# Check the complete batch before writing anything. Existing catalog keys
	# and reverse lookups are retained; identical registrations are idempotent.
	for alias: String in aliases:
		var rendered: Array = aliases[alias]
		if _display_sources.has(alias) and _display_sources[alias] != rendered[0]:
			return {"ok": false, "code": "FIXED_PHRASE_SOURCE_CONFLICT"}
		for index: int in range(all_locales.size()):
			var code := all_locales[index]
			var existing := _existing_message_for_locale(code, alias)
			if not existing.is_empty() and existing != rendered[index]:
				return {"ok": false, "code": "FIXED_PHRASE_CATALOG_CONFLICT"}
	var added := 0
	for alias: String in aliases:
		var rendered: Array = aliases[alias]
		for index: int in range(all_locales.size()):
			var code := all_locales[index]
			if _existing_message_for_locale(code, alias).is_empty():
				if code != SOURCE_LOCALE:
					(_loaded_dicts[code] as Dictionary)[alias] = rendered[index]
				(_translations_by_locale[code] as Translation).add_message(alias, rendered[index])
				added += 1
		if alias != rendered[0] and not _display_sources.has(alias):
			_display_sources[alias] = rendered[0]
	for raw in rows:
		_fixed_phrase_rows.append(raw.duplicate(true))
	return {"ok": true, "phrases": rows.size(), "aliases": aliases.size(), "messages_added": added}


func _lookup_for_locale(code: String, source: String) -> String:
	if code == SOURCE_LOCALE:
		return source
	var table: Dictionary = _loaded_dicts.get(code, {})
	var hit: Variant = table.get(source)
	if hit is String and not hit.is_empty():
		return hit
	var fb := PackLoader.fallback_language(code)
	if fb != code and fb != SOURCE_LOCALE and _loaded_dicts.has(fb):
		var fb_hit: Variant = (_loaded_dicts[fb] as Dictionary).get(source)
		if fb_hit is String and not fb_hit.is_empty():
			return fb_hit
	return ""


func _existing_message_for_locale(code: String, alias: String) -> String:
	if code == SOURCE_LOCALE:
		return String((_translations_by_locale[code] as Translation).get_message(alias))
	return String((_loaded_dicts[code] as Dictionary).get(alias, ""))


func _fixed_phrase_format_valid(template: String, args: Array) -> bool:
	var index := 0
	var argument := 0
	while index < template.length():
		if template[index] != "%": index += 1; continue
		index += 1
		if index >= template.length(): return false
		if template[index] == "%": index += 1; continue
		if argument >= args.size(): return false
		if template[index] == "s":
			if typeof(args[argument]) != TYPE_STRING: return false
		elif template[index] == "d":
			if typeof(args[argument]) != TYPE_INT: return false
		else: return false
		argument += 1
		index += 1
	return argument == args.size()


func bind_format(target: Object, source: String, args: Variant, property: StringName = &"text", translate_arguments := true) -> void:
	var kept_args: Variant = args.duplicate(true) if args is Array or args is Dictionary else args
	_bind(target, property, {"source": source, "args": kept_args, "translate_arguments": translate_arguments})


## A display builder is useful for joined help text or several translated fragments.
## Keep it free of gameplay side effects; it runs only on binding or language change.
func bind_render(target: Object, render: Callable, property: StringName = &"text") -> void:
	_bind(target, property, {"render": render})


func unbind(target: Object, property: StringName = &"text") -> void:
	if is_instance_valid(target):
		var key := _binding_key(target, property)
		_bindings.erase(key)
		_bind_text_cache.erase(key)


func create_selector() -> OptionButton:
	var selector := OptionButton.new()
	selector.name = "LanguageSelector"
	selector.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	selector.tooltip_text = "语言 / Language / 言語"
	selector.custom_minimum_size = Vector2(168, 36)
	selector.add_theme_font_size_override("font_size", 17)
	var langs := available_languages()
	var ids: Array[String] = []
	for item in langs:
		selector.add_item(String(item.label))
		ids.append(String(item.id))
	var current_idx := ids.find(locale)
	selector.select(current_idx if current_idx >= 0 else 0)
	selector.item_selected.connect(func(index: int) -> void:
		if index >= 0 and index < ids.size():
			set_language(ids[index]))
	var sync_selection := func(value: String) -> void:
		if is_instance_valid(selector):
			var idx := ids.find(value)
			if idx >= 0:
				selector.select(idx)
	language_changed.connect(sync_selection)
	selector.tree_exiting.connect(func() -> void: language_changed.disconnect(sync_selection), CONNECT_ONE_SHOT)
	return selector


func _ensure_locale_loaded(code: String) -> void:
	if _translations_by_locale.has(code):
		return
	var translation := Translation.new()
	translation.locale = code
	if code == SOURCE_LOCALE:
		_loaded_dicts[code] = {}
		TranslationServer.add_translation(translation)
		_translations.append(translation)
		_translations_by_locale[code] = translation
		return
	var pack_dict := PackLoader.dictionary_for(code).duplicate()
	var zh_translation: Translation = _translations_by_locale.get(SOURCE_LOCALE)
	for source in pack_dict:
		var translated: String = pack_dict[source]
		translation.add_message(source, translated)
		if zh_translation != null:
			zh_translation.add_message(source, source)
		if translated != source and not _display_sources.has(translated):
			_display_sources[translated] = source
	_loaded_dicts[code] = pack_dict
	TranslationServer.add_translation(translation)
	_translations.append(translation)
	_translations_by_locale[code] = translation


func _binding_key(target: Object, property: StringName) -> String:
	return "%d:%s" % [target.get_instance_id(), property]


func _bind(target: Object, property: StringName, binding: Dictionary) -> void:
	if not is_instance_valid(target):
		return
	var key := _binding_key(target, property)
	var existed := _bindings.has(key)
	_bind_text_cache.erase(key)
	binding["target"] = weakref(target)
	binding["property"] = property
	_bindings[key] = binding
	if target is Node and not existed:
		(target as Node).tree_exiting.connect(func() -> void:
			_bindings.erase(key)
			_bind_text_cache.erase(key), CONNECT_ONE_SHOT)
	_render_binding(binding)


func _render_binding(binding: Dictionary) -> bool:
	var target: Object = (binding["target"] as WeakRef).get_ref()
	if not is_instance_valid(target):
		return false
	var rendered: String
	if binding.has("render"):
		var render: Callable = binding["render"]
		if not render.is_valid():
			return false
		rendered = String(render.call())
	elif binding.has("args"):
		rendered = format_text(binding["source"], binding["args"], binding["translate_arguments"])
	else:
		rendered = text(binding["source"])
	var final_text := rendered + String(binding.get("suffix", ""))
	if target.get(binding["property"]) != final_text:
		target.set(binding["property"], final_text)
	return true


func _refresh_bindings() -> void:
	_bind_text_cache.clear()
	for key in _bindings.keys():
		if not _render_binding(_bindings[key]):
			_bindings.erase(key)
