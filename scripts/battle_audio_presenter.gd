extends RefCounted
## 音频表现层调度器（纯表现层，严禁接触 GameplayRNG 或全局随机数）：
## 1) 解析 assets/audio/manifest.json，为 6 类高频 SFX 与双情绪 BGM 加载经审批的外部 WAV/OGG 资产；
## 2) 外部资产缺失或加载失败时安全回退既有程序化合成，不抛未捕获异常、不影响玩法确定性；
## 3) 将 10 路音频池划分为 8 路普通交战通道 + 2 路玩家指令/警报专用优先通道（不新增子总线）。

const DEFAULT_MANIFEST_PATH := "res://assets/audio/manifest.json"
const HIGH_FREQ_SFX_SLOTS := ["select", "order", "cant", "alert", "hit", "complete"]
const BGM_MOODS := ["calm", "battle"]
const SFX_SLOT_ALIASES := {
	"build_done": "complete",
}
const PRIORITY_EVENTS := {
	"select": true,
	"order": true,
	"cant": true,
	"alert": true,
	"complete": true,
	"build_done": true,
}

var _sfx_variants: Dictionary = {}   # canonical slot -> Array[AudioStream]
var _last_variant_idx: Dictionary = {}
var _load_report: Dictionary = {
	"manifest_loaded": false,
	"sfx_external_slots": [],
	"sfx_fallback_entries": [],
	"commercial_delivery_status": "pending_external_supply",
}


static func canonical_sfx_slot(event_name: String) -> String:
	return String(SFX_SLOT_ALIASES.get(event_name, event_name))


static func is_priority_event(event_name: String) -> bool:
	return bool(PRIORITY_EVENTS.get(event_name, false))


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
			and bool(prov.get("commercial_game_ok", false))


static func _safe_res_path(rel_path: String) -> String:
	if rel_path.is_empty() or "\\" in rel_path or ".." in rel_path or rel_path.begins_with("/"):
		return ""
	if not rel_path.begins_with("assets/audio/"):
		return ""
	return "res://" + rel_path


static func _load_audio_stream(res_path: String) -> AudioStream:
	if res_path.is_empty():
		return null
	if not ResourceLoader.exists(res_path):
		return null
	var res: Resource = ResourceLoader.load(res_path)
	return res as AudioStream if res is AudioStream else null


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
				if slot not in HIGH_FREQ_SFX_SLOTS:
					continue
				if not _entry_approved(item):
					fallback_entries.append(String(item.get("id", slot)) + ":unapproved")
					continue
				var rel := String(item.get("path", ""))
				var ext := rel.get_extension().to_lower()
				if ext != "wav" and ext != "ogg":
					fallback_entries.append(String(item.get("id", slot)) + ":unsupported_ext")
					continue
				var stream := _load_audio_stream(_safe_res_path(rel))
				if stream == null:
					fallback_entries.append(String(item.get("id", slot)) + ":missing_or_unloaded")
					continue
				if not _sfx_variants.has(slot):
					_sfx_variants[slot] = []
				(_sfx_variants[slot] as Array).append(stream)

	for slot in HIGH_FREQ_SFX_SLOTS:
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


func pick_sfx_stream(event_name: String, fallback_bank: Dictionary, audio_rng: RandomNumberGenerator) -> AudioStream:
	var slot := canonical_sfx_slot(event_name)
	var arr: Variant = _sfx_variants.get(slot, null)
	if arr is Array and not arr.is_empty():
		var count: int = arr.size()
		var idx := 0
		if count > 1:
			var prev := int(_last_variant_idx.get(slot, -1))
			idx = audio_rng.randi_range(0, count - 1)
			if idx == prev:
				idx = (idx + 1) % count
		_last_variant_idx[slot] = idx
		return arr[idx] as AudioStream
	var fallback: Variant = fallback_bank.get(event_name, null)
	if fallback == null and slot != event_name:
		fallback = fallback_bank.get(slot, null)
	return fallback as AudioStream


func status_report() -> Dictionary:
	return _load_report.duplicate(true)


static func load_bgm_manifest(manifest_path := DEFAULT_MANIFEST_PATH) -> Dictionary:
	var pools := {"calm": [], "battle": []}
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
				var stream := _load_audio_stream(_safe_res_path(rel))
				if stream == null:
					fallback_entries.append(String(item.get("id", mood)) + ":missing_or_unloaded")
					continue
				(pools[mood] as Array).append(stream)
	return {
		"manifest_loaded": not data.is_empty(),
		"manifest_path": manifest_path,
		"commercial_delivery_status": String(data.get("commercial_delivery_status", "pending_external_supply")),
		"pools": pools,
		"fallback_entries": fallback_entries,
	}
