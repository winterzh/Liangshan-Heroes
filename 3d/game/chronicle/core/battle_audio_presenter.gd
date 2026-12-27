extends RefCounted
## 音频只读取已核验的资源。清单和 Godot 导入同时缺失时安静降级，不阻塞输入。
## 运行期的变体轮换只使用音频专用 RNG。

const DEFAULT_MANIFEST_PATH := "res://assets/audio/manifest.json"
const SFX_SLOTS := [
	"fort_advance", "fort_last", "fort_warning", "fort_breach", "fort_return",
	"click", "select", "order", "attack_order", "stop", "hold", "patrol", "queue", "follow", "cant", "page",
	"build", "complete", "levelup", "alert", "foot", "hoof", "splash", "hit", "death", "cast",
	"atk_sword", "atk_bow", "atk_spear", "atk_axe", "atk_staff", "atk_crossbow", "atk_mace", "atk_fist", "atk_catapult",
	"strike_wind", "strike_thrust", "strike_iron", "strike_cleave", "strike_edge", "strike_punch", "strike_shaft", "strike_guard",
	"sk_fire", "sk_ice", "sk_chrono", "sk_thunder", "sk_water", "sk_poison", "sk_shadow", "sk_holy", "sk_chain",
	"sk_stone", "sk_smite", "sk_beast", "sk_rain", "sk_charge", "sk_fury", "sk_axes", "sk_thrust", "sk_sweep",
	"sk_blink", "sk_rally", "sk_banner", "sk_haste", "sk_swap", "sk_debuff", "amb_pines", "amb_reeds", "amb_plain",
]
const BGM_MOODS := ["calm", "battle", "victory", "defeat"]
const SFX_SLOT_ALIASES := {"build_done": "complete", "arrow": "atk_bow", "sk_drag": "sk_chain"}
const PRIORITY_EVENTS := [
	"fort_advance", "fort_last", "fort_warning", "fort_breach", "fort_return",
	"click", "page", "select", "order", "attack_order", "stop", "hold", "patrol", "queue",
	"follow", "cant", "build", "complete", "levelup", "alert",
]

var _sfx_variants: Dictionary = {}
var _last_variant_idx: Dictionary = {}
var _load_report: Dictionary = {}


static func canonical_sfx_slot(event_name: String) -> String:
	return String(SFX_SLOT_ALIASES.get(event_name, event_name))


static func is_priority_event(event_name: String) -> bool:
	return canonical_sfx_slot(event_name) in PRIORITY_EVENTS


static func _read_manifest_dict(manifest_path: String) -> Dictionary:
	if manifest_path.is_empty() or not FileAccess.file_exists(manifest_path):
		return {}
	var raw := FileAccess.get_file_as_string(manifest_path)
	if raw.is_empty():
		return {}
	var parsed: Variant = JSON.parse_string(raw)
	if not (parsed is Dictionary) or int(parsed.get("schema", 0)) != 1:
		return {}
	return parsed


static func _entry_approved(entry: Dictionary) -> bool:
	var prov: Variant = entry.get("provenance", {})
	if not (prov is Dictionary):
		return false
	return String(prov.get("approval_status", "")) == "approved" \
			and prov.get("commercial_game_ok") == true \
			and prov.get("promo_trailer_ok") == true \
			and prov.get("repo_redistribution_ok") == true \
			and prov.get("non_generative_verified") == true


static func _safe_res_path(rel_path: String) -> String:
	if rel_path.is_empty() or "\\" in rel_path or ".." in rel_path or rel_path.begins_with("/"):
		return ""
	if not rel_path.begins_with("assets/audio/"):
		return ""
	return "res://" + rel_path


static func _load_audio_stream(res_path: String, entry: Dictionary) -> AudioStream:
	if res_path.is_empty():
		return null
	if not ResourceLoader.exists(res_path):
		return null
	var stream := ResourceLoader.load(res_path) as AudioStream
	var wave := String(entry.get("waveform", ""))
	if stream != null and wave.length() == 288 and wave.is_valid_hex_number(false):
		stream.set_meta(&"waveform", wave.hex_decode())
	return stream


func load_sfx_manifest(manifest_path := DEFAULT_MANIFEST_PATH) -> Dictionary:
	_sfx_variants.clear()
	_last_variant_idx.clear()
	var data := _read_manifest_dict(manifest_path)
	var fallback_entries: Array[String] = []
	var external_slots: Array[String] = []

	if not data.is_empty():
		var assets: Variant = data.get("assets", [])
		if assets is Array:
			for item in assets:
				if not (item is Dictionary):
					continue
				if String(item.get("kind", "")) != "sfx":
					continue
				var slot := String(item.get("slot", ""))
				if slot not in SFX_SLOTS:
					continue
				if not _entry_approved(item):
					fallback_entries.append(String(item.get("id", slot)) + ":unapproved")
					continue
				var rel := String(item.get("path", ""))
				var ext := rel.get_extension().to_lower()
				if ext != "wav" and ext != "ogg":
					fallback_entries.append(String(item.get("id", slot)) + ":unsupported_ext")
					continue
				var stream := _load_audio_stream(_safe_res_path(rel), item)
				if stream == null:
					fallback_entries.append(String(item.get("id", slot)) + ":missing_or_unloaded")
					continue
				if not _sfx_variants.has(slot):
					_sfx_variants[slot] = []
				(_sfx_variants[slot] as Array).append(stream)

	for slot in SFX_SLOTS:
		if _sfx_variants.has(slot) and not (_sfx_variants[slot] as Array).is_empty():
			external_slots.append(slot)

	_load_report = {
		"manifest_loaded": not data.is_empty(),
		"manifest_path": manifest_path,
		"commercial_delivery_status": String(data.get("commercial_delivery_status", "pending_external_supply")),
		"sfx_external_slots": external_slots,
		"sfx_fallback_entries": fallback_entries,
	}
	return _load_report.duplicate(true)


func clear_external_sfx() -> void:
	_sfx_variants.clear()
	_last_variant_idx.clear()


func has_external_sfx(event_name: String) -> bool:
	var slot := canonical_sfx_slot(event_name)
	var arr: Variant = _sfx_variants.get(slot, null)
	return arr is Array and not arr.is_empty()


func variants(slot: String) -> Array:
	return _sfx_variants.get(canonical_sfx_slot(slot), []).duplicate()


func pick_sfx_stream(event_name: String, audio_rng: RandomNumberGenerator) -> AudioStream:
	var slot := canonical_sfx_slot(event_name)
	var variants_list: Array = _sfx_variants.get(slot, [])
	if variants_list.is_empty():
		return null
	var last := int(_last_variant_idx.get(slot, -1))
	var n := variants_list.size()
	var idx := 0
	if n > 1:
		idx = audio_rng.randi_range(0, n - 2 if last >= 0 else n - 1)
		if last >= 0 and idx >= last:
			idx += 1
	_last_variant_idx[slot] = idx
	return variants_list[idx] as AudioStream


func status_report() -> Dictionary:
	return _load_report.duplicate(true)


static func load_bgm_manifest(manifest_path := DEFAULT_MANIFEST_PATH) -> Dictionary:
	var pools := {"calm": [], "battle": [], "victory": [], "defeat": []}
	var cues := {}
	var titles := {}
	var fallback_entries: Array[String] = []
	var data := _read_manifest_dict(manifest_path)
	if not data.is_empty():
		var assets: Variant = data.get("assets", [])
		if assets is Array:
			for item in assets:
				if not (item is Dictionary):
					continue
				if String(item.get("kind", "")) != "bgm":
					continue
				var mood := String(item.get("slot", ""))
				if mood not in BGM_MOODS:
					continue
				if not _entry_approved(item):
					fallback_entries.append(String(item.get("id", mood)) + ":unapproved")
					continue
				var rel := String(item.get("path", ""))
				if rel.get_extension().to_lower() != "ogg":
					fallback_entries.append(String(item.get("id", mood)) + ":non_ogg")
					continue
				var stream := _load_audio_stream(_safe_res_path(rel), item)
				if stream == null:
					fallback_entries.append(String(item.get("id", mood)) + ":missing_or_unloaded")
					continue
				if stream is AudioStreamOggVorbis:
					stream.loop = false
				var cue := String(item.get("id", rel.get_file().get_basename())).trim_prefix("bgm_")
				cues[cue] = stream
				titles[cue] = String(item.get("title", cue))
				(pools[mood] as Array).append(cue)
	return {
		"manifest_loaded": not data.is_empty(),
		"manifest_path": manifest_path,
		"commercial_delivery_status": String(data.get("commercial_delivery_status", "pending_external_supply")),
		"pools": pools, "cues": cues, "titles": titles,
		"fallback_entries": fallback_entries,
	}
