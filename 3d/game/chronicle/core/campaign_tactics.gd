extends RefCounted
## Pure record operations. No account lookup, I/O, RNG or battle side effects.
## Entries are keyed by the registered level ID, not the chronological slot.
const BASE := {
	"level2":"dock_guard", "level3":"north_mine", "level4":"hook_line",
	"level8":"south_gate", "level5":"outer_harbor",
}
# A clear is permanent evidence for the first reward. Keep the second reward
# even when a later victory replaces the best single-run list.
const REWARDS := {
	"level6":{"clear":"lin_guard", "target":"level3", "goal":"stealth_rescue", "special":"lu_escort", "destination":"level8"},
	"level1":{"clear":"chao_rally", "target":"level2", "goal":"wine_scheme", "special":"disguise", "destination":"level2"},
	"level7":{"clear":"wu_advance", "target":"level8", "goal":"signature_fists", "special":"wu_intercept", "destination":"level8"},
	"level2":{"clear":"south_camp", "target":"level3", "goal":"bailong_meeting", "special":"old_friends", "destination":"level3"},
	"level3":{"clear":"flank_supply", "target":"level4", "goal":"zhu_inside", "special":"shi_scout", "destination":"level8"},
	"level4":{"clear":"reserve_hooks", "target":"level4", "goal":"lhm_training", "special":"pincer", "destination":"level4"},
	"level8":{"clear":"shore_guard", "target":"level5", "goal":"daming_signal", "special":"fire_wind", "destination":"level5"},
	"level5":{"clear":"split_shores", "target":"level5", "goal":"gao_lure", "special":"naval_ambush", "destination":"level5"},
}
const CONTRACTS := {
	"level1":{"version":3, "ids":["merchant_cover", "wine_scheme", "no_bloodshed", "all_safe"]},
	"level2":{"version":2, "ids":["li_kui_first", "free_both", "bailong_meeting", "named_survive"]},
	"level3":{"version":2, "ids":["zhu_capture", "zhu_inside", "zhu_seven"]},
	"level4":{"version":2, "ids":["lhm_training", "lhm_hooks", "lhm_han", "lhm_hu"]},
	"level5":{"version":3, "ids":["gao_lure", "gao_fire", "gao_land", "gao_capture"]},
	"level6":{"version":4, "ids":["stealth_rescue", "ambush_cleared", "pine_road_open"]},
	"level7":{"version":2, "ids":["three_bowls", "drunken_provocation", "signature_fists", "spare_and_restore"]},
	"level8":{"version":2, "ids":["daming_infiltration", "daming_signal", "daming_response"]},
}
const FOREST_V3 := ["stealth_rescue", "spare_escorts", "break_checkpoint"]
const FOREST_V2 := ["hidden_intercept", "spare_escorts", "care_and_escort"]


static func goal_ids(level_id: String, version: int) -> Array:
	if not CONTRACTS.has(level_id):
		return []
	if level_id == "level6" and version == 2:
		return FOREST_V2
	if level_id == "level6" and version == 3:
		return FOREST_V3
	if level_id == "level1" and version == 2:
		return CONTRACTS[level_id].ids
	if version == CONTRACTS[level_id].version:
		return CONTRACTS[level_id].ids
	return []


# The most recent verified version and the best victory can differ. Only
# persist the extra version when necessary, so a later low-score win cannot
# silently reinterpret an older list of goals.
static func best_version(record: Dictionary) -> int:
	return int(record.get("best_goal_version", record.get("contract_version", 1)))


static func set_best_version(record: Dictionary, version: int) -> void:
	if version == int(record.get("contract_version", 1)):
		record.erase("best_goal_version")
	else:
		record.best_goal_version = version


static func record_goal_ids(level_id: String, record: Dictionary) -> Array:
	var known := goal_ids(level_id, best_version(record))
	if known.is_empty() and CONTRACTS.has(level_id):
		# Historic records without a version still have to pass the original
		# allowlist. They cannot independently establish a special tactic.
		return CONTRACTS[level_id].ids
	return known


static func valid_flags(level_id: String, record: Dictionary) -> bool:
	if record.has("best_goal_version"):
		var v: Variant = record.best_goal_version
		var latest: Variant = record.get("contract_version", 1)
		if typeof(v) not in [TYPE_INT, TYPE_FLOAT] or typeof(latest) not in [TYPE_INT, TYPE_FLOAT] \
				or not is_finite(float(v)) or v != floor(float(v)) or v < 1 or v > latest:
			return false
	if record.has("earned_tactic"):
		if not REWARDS.has(level_id) or typeof(record.earned_tactic) != TYPE_STRING \
				or record.earned_tactic != REWARDS[level_id].special or typeof(record.get("cleared")) != TYPE_BOOL or not record.cleared:
			return false
	if record.has("gao_escort_memory"):
		if level_id != "level5" or typeof(record.gao_escort_memory) != TYPE_BOOL:
			return false
	return true


# A few historic profiles store the full seal and matching counts without
# serializing an ID array. Expand only a recognized, complete version. Never
# fill holes in a partial list, infer from a chapter unlock, or combine lists.
static func sealed_ids(level_id: String, record: Dictionary) -> Array:
	if typeof(record.get("cleared")) != TYPE_BOOL or not record.cleared \
			or typeof(record.get("story_complete")) != TYPE_BOOL or not record.story_complete:
		return []
	var ids: Variant = record.get("best_goal_ids", [])
	if typeof(ids) not in [TYPE_ARRAY, TYPE_PACKED_STRING_ARRAY] or not ids.is_empty():
		return []
	if not valid_flags(level_id, record): return []
	for value in [record.get("contract_version"), record.get("best_done"), record.get("story_total", record.get("best_total"))]:
		if typeof(value) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(value)) or value != floor(float(value)): return []
	var known := goal_ids(level_id, best_version(record))
	if known.size() != record.best_done or known.size() != record.get("story_total", record.get("best_total")): return []
	return known.duplicate()


static func _valid_goals(level_id: String, version: int, ids: Variant, done: int, total: int) -> bool:
	var known := goal_ids(level_id, version)
	if known.is_empty() or known.size() != total or typeof(ids) not in [TYPE_ARRAY, TYPE_PACKED_STRING_ARRAY] or ids.size() != done:
		return false
	var seen := {}
	for id in ids:
		if typeof(id) != TYPE_STRING or not known.has(id) or seen.has(id):
			return false
		seen[id] = true
	return true


# Read evidence before the best-score comparison, including the non-winning
# side of a cloud merge. Do not infer goals from unlocked chapter numbers.
static func inherit_record(level_id: String, dst: Dictionary, src: Dictionary) -> void:
	if not REWARDS.has(level_id) or typeof(src.get("cleared")) != TYPE_BOOL or not src.cleared:
		return
	var reward: Dictionary = REWARDS[level_id]
	if src.has("best_goal_version") and valid_flags(level_id, src):
		dst.best_goal_version = best_version(src)
	if (typeof(src.get("earned_tactic")) == TYPE_STRING and src.earned_tactic == reward.special) \
			or (level_id == "level2" and typeof(src.get("jiangzhou_rescue_memory")) == TYPE_BOOL and src.jiangzhou_rescue_memory):
		dst.earned_tactic = reward.special
	if level_id == "level5" and typeof(src.get("gao_escort_memory")) == TYPE_BOOL and src.gao_escort_memory:
		dst.gao_escort_memory = true
	if not valid_flags(level_id, src): return
	for value in [src.get("contract_version", 1), src.get("best_done", 0), src.get("story_total", src.get("best_total", 0))]:
		if typeof(value) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(value)) or value != floor(float(value)): return
	var version := best_version(src)
	var ids: Variant = src.get("best_goal_ids", [])
	var seal := sealed_ids(level_id, src)
	if not seal.is_empty():
		ids = seal
		dst.best_goal_ids = seal
	var total := int(src.get("story_total", src.get("best_total", 0)))
	var done := int(src.get("best_done", 0))
	if not _valid_goals(level_id, version, ids, done, total):
		return
	var goal := "hidden_intercept" if level_id == "level6" and version == 2 else String(reward.goal)
	if ids.has(goal):
		dst.earned_tactic = reward.special
	if level_id == "level5" and ids.has("gao_capture"):
		dst.gao_escort_memory = true


static func credit_victory(level_id: String, record: Dictionary, result: Dictionary) -> void:
	if result.get("core_cleared") != true:
		return
	inherit_record(level_id, record, {"cleared":true, "contract_version":result.get("contract_version", 1),
		"best_goal_ids":result.get("done_ids", []), "best_done":result.get("story_done", 0),
		"story_total":result.get("story_total", 0)})


static func valid_sortie(level_id: String, events: Array, next_id: int) -> bool:
	var selected := ""
	var squad := {}
	var porters := {}
	var western := {}
	var reserve := {}
	var vanguard := {}
	var shore := {}
	for event: String in events:
		if event.begins_with("campaign_tactic:"):
			if selected != "": return false
			selected = event.trim_prefix("campaign_tactic:")
			if selected.is_empty(): return false
		else:
			for prefix: String in ["zhu_advance_", "jiang_porter_", "jiang_west_", "lhm_reserve_", "daming_first_", "group_in_", "group_out_", "gao_line_"]:
				if not event.begins_with(prefix): continue
				var id := event.trim_prefix(prefix)
				if not id.is_valid_int() or str(id.to_int()) != id or id.to_int() <= 0 or id.to_int() >= next_id: return false
				match prefix:
					"zhu_advance_": squad[id] = true
					"jiang_porter_": porters[id] = true
					"jiang_west_": western[id] = true
					"lhm_reserve_": reserve[id] = true
					"daming_first_": vanguard[id] = true
					"gao_line_": shore[id] = true
					"group_in_", "group_out_":
						if level_id!="level8": return false
	var spent := events.has("campaign_tactic_spent")
	if not shore.is_empty() and selected not in ["shore_guard","split_shores"]:return false
	if not reserve.is_empty() and selected!="reserve_hooks":return false
	if not vanguard.is_empty() and selected!="wu_advance":return false
	if events.has("lhm_flanks_closed") and (not spent or selected!="pincer"):return false
	if events.has("daming_shortcut_active") and (not spent or selected!="shi_scout"):return false
	if not porters.is_empty() and selected != "disguise": return false
	if not western.is_empty() and selected != "chao_rally": return false
	if not squad.is_empty() and selected != "south_camp": return false
	if events.has("zhu_scout_delay") and (selected != "old_friends" or not spent): return false
	match selected:
		"": return not spent
		"outer_harbor":return level_id=="level5" and not spent
		"shore_guard":return level_id=="level5" and shore.size()==4
		"split_shores":return level_id=="level5" and shore.size()==6
		"fire_wind":return level_id=="level5" and (not spent or events.has("gao_fire_lit"))
		"naval_ambush":return level_id=="level5" and (not spent or events.has("fleet_in_ambush"))
		"hook_line":return level_id=="level4" and not spent
		"flank_supply":return level_id=="level4" and (not spent or events.has("lhm_supply_0") or events.has("lhm_supply_1"))
		"reserve_hooks":return level_id=="level4" and reserve.size()==2
		"pincer":return level_id=="level4" and spent==events.has("lhm_flanks_closed")
		"south_gate":return level_id=="level8" and not spent
		"wu_advance":return level_id=="level8" and vanguard.size()==2
		"wu_intercept":return level_id=="level8" and (not spent or events.has("daming_pursuit"))
		"lu_escort","shi_scout":return level_id=="level8"
		"dock_guard": return level_id == "level2" and not spent
		"disguise": return level_id == "level2" and porters.size() == 3
		"chao_rally": return level_id == "level2" and western.size() == 2
		"lin_guard": return level_id == "level3"
		"north_mine": return level_id == "level3" and not spent
		"south_camp": return level_id == "level3" and squad.size() == 6
		"old_friends": return level_id == "level3" and (not spent or events.has("zhu_feint_happened"))
	return false


static func options(level_id: String, records: Dictionary) -> Array[String]:
	var available: Array[String] = []
	if not BASE.has(level_id):
		return available
	available.append(BASE[level_id])
	for source in REWARDS:
		var record: Dictionary = records.get(source, {})
		if not record.get("cleared", false):
			continue
		var reward: Dictionary = REWARDS[source]
		if level_id == reward.target:
			available.append(reward.clear)
		if level_id == reward.destination and record.get("earned_tactic") == reward.special:
			available.append(reward.special)
	return available
