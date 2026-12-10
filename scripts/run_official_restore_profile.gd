extends RefCounted
## Fixed installed adapters only. Selection does not activate a world.
## The host supplies the installed identity; a slot supplies only scalar context.
const CampaignScript := preload("res://scripts/campaign.gd")
const Policy := preload("res://scripts/steam_run_policy.gd")
const Classic := preload("res://scripts/levels/skirmish.gd")
const Zhu := preload("res://scripts/levels/level3_zhujiazhuang_rts.gd")
const Huang := preload("res://scripts/levels/level1_huangnigang_short.gd")
const Yezhu := preload("res://scripts/levels/level6_yezhulin.gd")
const Jiang := preload("res://scripts/levels/level2_jiangzhou_rts.gd")
const Kuai := preload("res://scripts/levels/level7_kuaihuolin_short.gd")
const Gao := preload("res://scripts/levels/level5_gao_rts.gd")
const Daming := preload("res://scripts/levels/level8_daming_rts.gd")
const GAO_ID := "campaign_level5_v3"
const DAMING_ID := "campaign_level8_v2"
const GAO_CONTEXT := {"mode": "campaign", "level_id": "level5", "waves": 0}
const DAMING_CONTEXT := {"mode": "campaign", "level_id": "level8", "waves": 0}
const GAO_FLAGS := {"current": 4, "skirmish": false, "skirmish_ai": false, "arena": false, "custom_defense": false, "scenario": false}
const DAMING_FLAGS := {"current": 7, "skirmish": false, "skirmish_ai": false, "arena": false, "custom_defense": false, "scenario": false}
const SCHEMA := "official_restore_profile_v1"
const CLASSIC_ID := "classic_30_v1"
const ZHU_ID := "campaign_level3_v4"
# Eleven distinct loads cannot be inferred from the old three-load profile.
# The old profile is rejected by the existing slot/core gates, never migrated.
const HG_ID := "campaign_level1_v3"
const YEZHU_ID := "campaign_level6_v2"
const JIANG_ID := "campaign_level2_v3"
const LIAN_ID := "campaign_level4_v2"
const LIAN_CONTEXT := {"mode": "campaign", "level_id": "level4", "waves": 0}
const LIAN_FLAGS := {"current": 3, "skirmish": false, "skirmish_ai": false, "arena": false, "custom_defense": false, "scenario": false}
const Lian := preload("res://scripts/levels/level4_lianhuanma_rts.gd")
const KUAI_ID := "campaign_level7_v2"
const CLASSIC_CONTEXT := {"mode": "defense", "level_id": "", "waves": 30}
const ZHU_CONTEXT := {"mode": "campaign", "level_id": "level3", "waves": 0}
const HG_CONTEXT := {"mode": "campaign", "level_id": "level1", "waves": 0}
const YEZHU_CONTEXT := {"mode": "campaign", "level_id": "level6", "waves": 0}
const JIANG_CONTEXT := {"mode": "campaign", "level_id": "level2", "waves": 0}
const KUAI_CONTEXT := {"mode": "campaign", "level_id": "level7", "waves": 0}
const PLAYER_CAMPAIGN_CONTEXTS := [ZHU_CONTEXT, LIAN_CONTEXT, DAMING_CONTEXT, GAO_CONTEXT, JIANG_CONTEXT, HG_CONTEXT, YEZHU_CONTEXT, KUAI_CONTEXT]
# 方案 A：重塑后的关卡递增 profile_id，并将旧版中途槽 profile_id 登记于此，
# 以便明确告知玩家已保留通关进度与演义印，并提供「重新出征本幕」直达入口。
const RETIRED_CAMPAIGN_PROFILES := {
	"campaign_level6_v1": "level6",
	"campaign_level1_v2": "level1",
	"campaign_level7_v1": "level7",
	"campaign_level2_v2": "level2",
	"campaign_level3_v3": "level3",
	"campaign_level4_v1": "level4",
	"campaign_level8_v1": "level8",
	"campaign_level5_v2": "level5",
}


static func is_retired_campaign_profile(profile_id: String, level_id: String) -> bool:
	return not profile_id.is_empty() and not level_id.is_empty() and String(RETIRED_CAMPAIGN_PROFILES.get(profile_id, "")) == level_id


static func retired_level_for_profile(profile_id: String) -> String:
	return String(RETIRED_CAMPAIGN_PROFILES.get(profile_id, ""))
const CLASSIC_FLAGS := {"skirmish": true, "skirmish_ai": false, "arena": false,
	"custom_defense": false, "scenario": false, "defense_waves": 30, "defense_random": false}
const ZHU_FLAGS := {"current": 2, "skirmish": false, "skirmish_ai": false,
	"arena": false, "custom_defense": false, "scenario": false}
const HG_FLAGS := {"current": 0, "skirmish": false, "skirmish_ai": false,
	"arena": false, "custom_defense": false, "scenario": false}
const YEZHU_FLAGS := {"current": 5, "skirmish": false, "skirmish_ai": false,
	"arena": false, "custom_defense": false, "scenario": false}
const JIANG_FLAGS := {"current": 1, "skirmish": false, "skirmish_ai": false,
	"arena": false, "custom_defense": false, "scenario": false}
const KUAI_FLAGS := {"current": 6, "skirmish": false, "skirmish_ai": false,
	"arena": false, "custom_defense": false, "scenario": false}

static func _bad(code: String) -> Dictionary:
	return {"ok": false, "code": code, "complete_world": false, "player_entry_enabled": false}

static func _sha(value: Variant) -> bool:
	if typeof(value) != TYPE_STRING or value.length() != 64: return false
	for character: String in value:
		if not (character >= "0" and character <= "9") and not (character >= "a" and character <= "f"): return false
	return true

static func trusted_identity(identity: Dictionary) -> bool:
	# These values must originate in RunContentIdentity, never decoded slot data.
	return typeof(identity.get("ok")) == TYPE_BOOL and identity.ok \
		and typeof(identity.get("save_eligible")) == TYPE_BOOL and identity.save_eligible \
		and typeof(identity.get("content_version")) == TYPE_STRING \
		and not identity.content_version.is_empty() and identity.content_version.length() <= 256 \
		and _sha(identity.get("engine_binary_sha256"))

static func normalize_context(value: Variant) -> Dictionary:
	if typeof(value) != TYPE_DICTIONARY or value.size() != 3 or not value.has_all(["mode", "level_id", "waves"]): return _bad("OFFICIAL_CONTEXT_FIELDS")
	if typeof(value.mode) != TYPE_STRING or typeof(value.level_id) != TYPE_STRING or typeof(value.waves) not in [TYPE_INT, TYPE_FLOAT]: return _bad("OFFICIAL_CONTEXT_TYPES")
	if value.mode == "defense" and value.level_id == "" and value.waves == 30:
		return {"ok": true, "context": CLASSIC_CONTEXT.duplicate(), "profile_id": CLASSIC_ID}
	if value.mode == "campaign" and value.level_id == "level3" and value.waves == 0:
		return {"ok": true, "context": ZHU_CONTEXT.duplicate(), "profile_id": ZHU_ID}
	if value.mode == "campaign" and value.level_id == "level1" and value.waves == 0:
		return {"ok": true, "context": HG_CONTEXT.duplicate(), "profile_id": HG_ID}
	if value.mode == "campaign" and value.level_id == "level6" and value.waves == 0:
		return {"ok": true, "context": YEZHU_CONTEXT.duplicate(), "profile_id": YEZHU_ID}
	if value.mode == "campaign" and value.level_id == "level2" and value.waves == 0:
		return {"ok": true, "context": JIANG_CONTEXT.duplicate(), "profile_id": JIANG_ID}
	if value.mode == "campaign" and value.level_id == "level7" and value.waves == 0:
		return {"ok": true, "context": KUAI_CONTEXT.duplicate(), "profile_id": KUAI_ID}
	if value.mode == "campaign" and value.level_id == "level4" and value.waves == 0:
		return {"ok": true, "context": LIAN_CONTEXT.duplicate(), "profile_id": LIAN_ID}
	if value.mode == "campaign" and value.level_id == "level5" and value.waves == 0:
		return {"ok": true, "context": GAO_CONTEXT.duplicate(), "profile_id": GAO_ID}
	if value.mode == "campaign" and value.level_id == "level8" and value.waves == 0:
		return {"ok": true, "context": DAMING_CONTEXT.duplicate(), "profile_id": DAMING_ID}
	return _bad("OFFICIAL_CONTEXT_NOT_SUPPORTED")

static func _installed(profile_id: String) -> bool:
	match profile_id:
		GAO_ID:
			return CampaignScript.LEVELS.size() > 4 and CampaignScript.LEVELS[4].id == "level5" and CampaignScript.LEVELS[4].script == (Gao as Script).resource_path
		DAMING_ID:
			return CampaignScript.LEVELS.size() > 7 and CampaignScript.LEVELS[7].id == "level8" and CampaignScript.LEVELS[7].script == (Daming as Script).resource_path
		LIAN_ID:
			return CampaignScript.LEVELS.size() > 3 and CampaignScript.LEVELS[3].id == "level4" and CampaignScript.LEVELS[3].script == (Lian as Script).resource_path
		CLASSIC_ID:
			var classic_script: Script = Classic
			return CampaignScript.SKIRMISH_SCRIPT == classic_script.resource_path
		ZHU_ID:
			var zhu_script: Script = Zhu
			return CampaignScript.LEVELS.size() > 2 \
				and CampaignScript.LEVELS[2].id == "level3" \
				and CampaignScript.LEVELS[2].script == zhu_script.resource_path
		HG_ID:
			var hg_script: Script = Huang
			return CampaignScript.LEVELS.size() > 0 \
				and CampaignScript.LEVELS[0].id == "level1" \
				and CampaignScript.LEVELS[0].script == hg_script.resource_path
		YEZHU_ID:
			var yezhu_script: Script = Yezhu
			return CampaignScript.LEVELS.size() > 5 \
				and CampaignScript.LEVELS[5].id == "level6" \
				and CampaignScript.LEVELS[5].script == yezhu_script.resource_path
		JIANG_ID:
			var jiang_script: Script = Jiang
			return CampaignScript.LEVELS.size() > 1 \
				and CampaignScript.LEVELS[1].id == "level2" \
				and CampaignScript.LEVELS[1].script == jiang_script.resource_path
		KUAI_ID:
			var kuai_script: Script = Kuai
			return CampaignScript.LEVELS.size() > 6 \
				and CampaignScript.LEVELS[6].id == "level7" \
				and CampaignScript.LEVELS[6].script == kuai_script.resource_path
	return false

static func select_context(context: Variant, identity: Dictionary) -> Dictionary:
	if not trusted_identity(identity): return _bad("INSTALLED_IDENTITY_REQUIRED")
	var normalized: Dictionary = normalize_context(context)
	if not normalized.ok: return normalized
	if not _installed(normalized.profile_id): return _bad("INSTALLED_OFFICIAL_CATALOG_MISMATCH")
	return {"ok": true, "schema": SCHEMA, "profile_id": normalized.profile_id,
		"context": normalized.context, "content_version": identity.content_version,
		"engine_sha256": identity.engine_binary_sha256,
		"complete_world": false, "player_entry_enabled": false,
		"scope": "selection_only_no_world_or_steam_authorization"}

static func select_saved(context: Variant, content_version: Variant,
		engine_sha256: Variant, identity: Dictionary) -> Dictionary:
	if not trusted_identity(identity): return _bad("INSTALLED_IDENTITY_REQUIRED")
	if typeof(content_version) != TYPE_STRING or content_version != identity.content_version \
		or typeof(engine_sha256) != TYPE_STRING or engine_sha256 != identity.engine_binary_sha256:
		return _bad("INSTALLED_CONTENT_IDENTITY_MISMATCH")
	return select_context(context, identity)

static func capture_selection(campaign: Node, level: RefCounted, identity: Dictionary) -> Dictionary:
	if not is_instance_valid(campaign) or campaign.get_script() != CampaignScript or not is_instance_valid(level): return _bad("OFFICIAL_SOURCE_REQUIRED")
	if level.get_script() not in [Classic, Zhu, Huang, Yezhu, Jiang, Kuai, Lian, Gao, Daming]: return _bad("OFFICIAL_SCRIPT_IDENTITY")
	var selected: Dictionary = select_context(Policy.classify(campaign, level), identity)
	if not selected.ok: return selected
	var expected: Script = level_script(selected.profile_id)
	if expected == null or level.get_script() != expected: return _bad("OFFICIAL_SCRIPT_IDENTITY")
	return selected

static func install_flags(profile_id: String) -> Dictionary:
	# Internal return value, never read from a file or applied by this selector.
	# Session must snapshot/revalidate/rollback every returned Campaign field.
	match profile_id:
		GAO_ID: return {"ok": true, "flags": GAO_FLAGS.duplicate()}
		DAMING_ID: return {"ok": true, "flags": DAMING_FLAGS.duplicate()}
		LIAN_ID: return {"ok": true, "flags": LIAN_FLAGS.duplicate()}
		CLASSIC_ID: return {"ok": true, "flags": CLASSIC_FLAGS.duplicate()}
		ZHU_ID: return {"ok": true, "flags": ZHU_FLAGS.duplicate()}
		HG_ID: return {"ok": true, "flags": HG_FLAGS.duplicate()}
		YEZHU_ID: return {"ok": true, "flags": YEZHU_FLAGS.duplicate()}
		JIANG_ID: return {"ok": true, "flags": JIANG_FLAGS.duplicate()}
		KUAI_ID: return {"ok": true, "flags": KUAI_FLAGS.duplicate()}
	return _bad("OFFICIAL_PROFILE_UNKNOWN")

static func level_script(profile_id: String) -> Script:
	# Call only with a profile selected above; no ResourceLoader/load/fallback.
	match profile_id:
		GAO_ID: return Gao
		DAMING_ID: return Daming
		LIAN_ID: return Lian
		CLASSIC_ID: return Classic
		ZHU_ID: return Zhu
		HG_ID: return Huang
		YEZHU_ID: return Yezhu
		JIANG_ID: return Jiang
		KUAI_ID: return Kuai
	return null

static func is_official_campaign_profile(profile_id: String) -> bool:
	return profile_id in [ZHU_ID, HG_ID, YEZHU_ID, JIANG_ID, KUAI_ID, LIAN_ID, GAO_ID, DAMING_ID]

static func is_official_campaign_context(context: Variant) -> bool:
	var norm := normalize_context(context)
	return norm.ok and is_official_campaign_profile(norm.profile_id)

static func is_player_campaign_context(context: Dictionary) -> bool:
	return context in PLAYER_CAMPAIGN_CONTEXTS
