extends Node
## No Steam, file migration or writes outside the runner's test profile.
const Intent := preload("res://scripts/run_campaign_progress_intent.gd")
const ProgressProjection := preload("res://scripts/run_campaign_progress_projection.gd")
const Tactics := preload("res://scripts/campaign_tactics.gd")
const Token := "aabbccddeeff00112233445566778899"
var checks: Array = []
var last_intent := {}


func check(value: bool, label: String) -> void:
	checks.append({"test":label, "passed":value})
	if not value:
		print("TACTIC_TEST_FAILED ", label)


func fresh(owner := "123") -> ConfigFile:
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "owner", owner)
	cfg.set_value("progress", "schema", 2)
	cfg.set_value("progress", "unlocked", 9)
	cfg.set_value("progress", "records", {})
	cfg.set_value("pref", "unrelated", {"keep":11})
	return cfg


func finish_run(cfg: ConfigFile, level_id: String, ids: Array, win := true, owner := "123") -> Dictionary:
	var context := {"mode":"campaign", "level_id":level_id, "waves":0}
	var normalized := Intent.Profiles.normalize_context(context)
	var scope := {"owner":owner, "content_version":"offline_qa", "engine_sha256":"a".repeat(64)}
	var expected := {"ok":true, "context":context, "profile_id":normalized.profile_id, "scope":scope}
	var contract: Dictionary = Intent.CONTRACTS[level_id]
	var result := {"core_cleared":win, "story_complete":win and ids.size() == contract.ids.size(),
		"story_done":ids.size(), "story_total":contract.ids.size(), "done_ids":ids,
		"contract_version":contract.version}
	last_intent = {"schema":Intent.SCHEMA, "token":Token, "context":context,
		"profile_id":normalized.profile_id, "owner":owner, "content_version":scope.content_version,
		"engine_sha256":scope.engine_sha256, "victory":win, "result":result, "credit":{"kind":"uncredited"}}
	return ProgressProjection.project(last_intent, Token, expected, cfg)


func check_seed(kind: String) -> void:
	var saved := ConfigFile.new()
	check(saved.load(Campaign.SAVE_PATH) == OK, kind + " original loads")
	var prior: Dictionary = saved.get_value("progress", "records", {}).get("level2", {})
	var record := Campaign.level_record("level2")
	var special := kind in ["meeting", "complete"]
	check(prior.get("cleared", false) and not prior.has("earned_tactic"), kind + " pre-tactics victory")
	check(record.best_goal_ids == prior.best_goal_ids and record.story_complete == (kind == "complete"), kind + " preserve goals")
	check(Campaign.has_jiangzhou_rescue_record(record) == (kind == "complete"), kind + " six safe memory")
	var expected := ["north_mine", "south_camp"]
	if special: expected.append("old_friends")
	check(Tactics.options("level3", Campaign.records) == expected, kind + " available on first load")
	var replay := finish_run(saved, "level2", [], true, "")
	check(replay.ok and not replay.new_story_seal and Intent.cfg_dominates(saved, last_intent), kind + " durable intent")
	var text := saved.encode_to_text()
	var reloaded := ConfigFile.new()
	check(reloaded.parse(text) == OK, kind + " config roundtrip")
	var restored := Campaign._normalized_records(reloaded.get_value("progress", "records", {}))
	check(Tactics.options("level3", restored) == expected and restored.level2 == record, kind + " replay retains exact achievements")
	var sync: Dictionary = SteamCloud._merged_campaign({"records":restored}, {"records":{"level2":prior}})
	check(sync.records.level2 == record, kind + " offline and sync agree")


func _ready() -> void:
	var report := OS.get_environment("LSH_ACCEPT_REPORT").replace("\\", "/").simplify_path()
	if not report.begins_with("D:/CodexTemp/") or OS.get_environment("STEAM_DISABLED") != "1" or not OS.get_user_data_dir().replace("\\", "/").begins_with(report.get_base_dir() + "/profile/"):
		get_tree().quit(2)
		return
	var seed_case := OS.get_environment("LSH_TACTIC_SEED")
	if not seed_case.is_empty(): check_seed(seed_case)
	var full := fresh()
	var all_ids := {}
	for level_id in Campaign.STORY_ORDER:
		var id := String(level_id)
		var reward: Dictionary = Tactics.REWARDS[id]
		var empty := fresh()
		var snapshot := empty.encode_to_text()
		var missed := finish_run(empty, id, [reward.goal], false)
		check(missed.ok and not missed.progress_required and empty.encode_to_text() == snapshot, id + " loss is inert")
		var goals: Array = Intent.CONTRACTS[id].ids.duplicate()
		goals.erase(reward.goal)
		var higher := finish_run(empty, id, goals)
		check(higher.ok and higher.record.cleared and not higher.record.has("earned_tactic"), id + " regular only")
		check(Tactics.options(reward.target, higher.records).has(reward.clear), id + " normal destination")
		var stamp := empty.encode_to_text()
		var earned := finish_run(empty, id, [reward.goal])
		check(earned.ok and not earned.new_story_seal and not earned.record.story_complete and earned.record.best_goal_ids == goals, id + " lower score preserves best")
		check(earned.record.get("earned_tactic") == reward.special and Tactics.options(reward.destination, earned.records).has(reward.special), id + " earns special despite lower score")
		check(Intent.cfg_dominates(empty, last_intent), id + " recovery includes reward")
		var without := ConfigFile.new()
		without.parse(stamp)
		check(not Intent.cfg_dominates(without, last_intent), id + " score alone cannot acknowledge special")
		stamp = empty.encode_to_text()
		var again := finish_run(empty, id, [reward.goal])
		check(again.ok and empty.encode_to_text() == stamp, id + " idempotent")
		check(not finish_run(empty, id, [reward.goal], true, "456").ok and empty.encode_to_text() == stamp, id + " cross-owner refused")
		var best := finish_run(empty, id, Intent.CONTRACTS[id].ids)
		check(best.ok and best.new_story_seal and best.record.story_complete and best.record.earned_tactic == reward.special, id + " seal requires one full win")
		check(empty.get_value("pref", "unrelated") == {"keep":11}, id + " prefs preserved")
		var first := finish_run(full, id, [reward.goal])
		check(first.ok and first.record.cleared and first.record.earned_tactic == reward.special, id + " both in one victory")
	var counts := [0,0,0,3,4,4,5,5]
	for i in range(8):
		var level_id: String = Campaign.STORY_ORDER[i]
		var options := Tactics.options(level_id, full.get_value("progress", "records"))
		check(options.size() == counts[i] and Tactics.options(level_id, {}).size() == int(i >= 3), level_id + " counts")
		for key in options:
			check(not all_ids.has(key), "unique " + key)
			all_ids[key] = true
	check(all_ids.size() == 21, "21 tactics")
	check(not Campaign.has_jiangzhou_rescue_record(full.get_value("progress", "records").level2), "temple alone is not six heroes")
	var zhu := {"schema":2, "unlocked":9, "records":{"level3":{"cleared":true, "story_complete":false, "contract_version":2,
		"best_done":2, "story_total":3, "best_goal_ids":["zhu_capture","zhu_seven"]}}}
	var inside := zhu.duplicate(true)
	inside.records.level3.best_goal_ids = ["zhu_inside"]
	inside.records.level3.best_done = 1
	for pair in [[zhu, inside], [inside, zhu]]:
		var merged: Dictionary = SteamCloud._merged_campaign(pair[0], pair[1])
		var rec: Dictionary = merged.records.level3
		check(rec.best_done == 2 and rec.best_goal_ids == zhu.records.level3.best_goal_ids and not rec.story_complete and rec.get("earned_tactic") == "shi_scout", "merge extracts first, no invented seal")
		check(SteamCloud._merged_campaign(merged, pair[1]) == merged, "repeated sync stable")
		var tied := zhu.duplicate(true)
		tied.records.level3.best_done = 1
		tied.records.level3.best_goal_ids = ["zhu_capture"]
		var same: Dictionary = SteamCloud._merged_campaign(tied, inside) if pair[0] == zhu else SteamCloud._merged_campaign(inside, tied)
		check(same.records.level3.best_done == 1 and same.records.level3.get("earned_tactic") == "shi_scout", "tied records keep special")
	var legacy := fresh()
	var old := {"cleared":true, "story_complete":true, "contract_version":2,
		"best_done":3, "story_total":3, "best_goal_ids":Tactics.FOREST_V2.duplicate()}
	legacy.set_value("progress", "records", {"level6":old})
	var forest := finish_run(legacy, "level6", [])
	check(forest.ok and forest.record.story_complete and forest.record.best_goal_ids == old.best_goal_ids and forest.record.earned_tactic == "lu_escort" and Intent.cfg_dominates(legacy, last_intent), "legacy forest seal survives replay")
	# A previously committed intent may outlive the binary that created it.
	var pending:=last_intent.duplicate(true)
	pending.result={"contract_version":3,"core_cleared":true,"story_complete":true,
		"story_done":3,"story_total":3,"done_ids":Tactics.FOREST_V3.duplicate()}
	var binding:={"ok":true,"context":pending.context,"profile_id":pending.profile_id,
		"scope":{"owner":pending.owner,"content_version":pending.content_version,"engine_sha256":pending.engine_sha256}}
	var journal:=fresh()
	var recovered:=ProgressProjection.project(pending,Token,binding,journal)
	check(recovered.ok and recovered.record.story_complete and recovered.record.earned_tactic=="lu_escort" and Intent.cfg_dominates(journal,pending),"pending old forest victory verifies as v3")
	check(not Intent.validate(pending,Token,binding,false).ok,"fresh battle cannot submit an old claim")
	var repeated:=ProgressProjection.project(pending,Token,binding,journal)
	check(repeated.ok and not repeated.new_story_seal and recovered.record==repeated.record,"repeat old journal remains idempotent")
	pending.result.done_ids[2]="pine_road_open"
	check(not Intent.validate(pending,Token,binding).ok,"cross-version forest goal cannot enter an old journal")
	var pine_v3 = old.duplicate(true)
	pine_v3.contract_version=3
	pine_v3.best_goal_ids=Tactics.FOREST_V3.duplicate()
	var slot=fresh()
	slot.set_value("progress","records",{"level6":pine_v3})
	var latest=finish_run(slot,"level6",["ambush_cleared","pine_road_open"])
	check(latest.ok and latest.record.story_complete and latest.record.best_goal_ids==pine_v3.best_goal_ids and Tactics.best_version(latest.record)==3 and latest.record.contract_version==4 and latest.record.earned_tactic=="lu_escort","v3 full victory and stealth reward survive a different v4 clear")
	var west_only=pine_v3.duplicate(true)
	west_only.best_goal_ids=["break_checkpoint"]
	west_only.best_done=1
	west_only.story_complete=false
	check(not Campaign._normalize_record(west_only,"level6").has("earned_tactic"),"old checkpoint is not an interception")
	check(not Tactics.valid_sortie("level2",["campaign_tactic:disguise","jiang_porter_5"],10),"reject truncated porter list")
	check(not Tactics.valid_sortie("level2",["campaign_tactic:dock_guard","jiang_west_5","jiang_west_6"],10),"reject foreign deployment state")
	old.best_goal_ids = ["spare_escorts"]
	old.best_done = 1
	old.story_complete = false
	check(not Campaign._normalize_record(old, "level6").has("earned_tactic"), "sparing guards is not stealth")
	var seal := {"cleared":true, "story_complete":true, "contract_version":2,"story_total":4,"best_done":4}
	check(Campaign._normalize_record(seal, "level2").get("earned_tactic") == "old_friends", "matching complete seal")
	seal.contract_version = 917
	check(not Campaign._normalize_record(seal, "level2").has("earned_tactic"), "unknown historic version")
	seal.contract_version = 2
	seal.best_goal_ids = ["free_both"]
	check(not Campaign._normalize_record(seal, "level2").has("earned_tactic"), "do not fill contradictory list")
	check(not Campaign._normalize_record({"cleared":true}, "level2").has("earned_tactic"), "unknown route is not a meeting")
	check(Campaign._normalize_record({"cleared":true,"jiangzhou_rescue_memory":true}, "level2").get("earned_tactic") == "old_friends", "legacy rescue sufficient")
	check(not Tactics.valid_flags("level2", {"cleared":true,"earned_tactic":"shi_scout"}), "reject foreign reward")
	var gao := fresh()
	finish_run(gao, "level5", ["gao_lure", "gao_fire", "gao_land"])
	var escort := finish_run(gao, "level5", ["gao_capture"])
	check(escort.record.get("gao_escort_memory") == true and escort.record.get("earned_tactic") == "naval_ambush" and not escort.record.story_complete, "separate capture credit cannot be lost on low score")
	var only_escort := finish_run(fresh(), "level5", ["gao_capture"])
	check(only_escort.record.gao_escort_memory and not only_escort.record.has("earned_tactic"), "capture is not a lure")
	var rescue := fresh()
	var successful := finish_run(rescue, "level2", ["bailong_meeting", "named_survive"])
	var alternate := finish_run(rescue, "level2", ["li_kui_first", "free_both", "named_survive"])
	check(successful.ok and alternate.ok and alternate.record.earned_tactic == "old_friends" and Campaign.has_jiangzhou_rescue_record(alternate.record) and not alternate.record.story_complete, "meeting then higher direct victory")
	var plain := fresh()
	finish_run(plain, "level2", ["bailong_meeting"])
	var variant := finish_run(plain, "level2", ["free_both", "named_survive"])
	check(variant.record.earned_tactic == "old_friends" and not Campaign.has_jiangzhou_rescue_record(variant.record), "separate rescue events cannot manufacture six safe memory")
	var invalid := fresh()
	var bad := finish_run(invalid, "level2", ["bailong_meeting", "bailong_meeting"])
	check(not bad.ok and invalid.get_value("progress","records").is_empty(), "duplicate goal rejected")
	var passed := checks.all(func(item): return item.passed)
	var f := FileAccess.open(report, FileAccess.WRITE)
	f.store_string(JSON.stringify({"passed":passed,"checks":checks}, "\t")); f.close()
	print("TACTICS ", passed, " ", checks.size())
	get_tree().quit(0 if passed else 1)
