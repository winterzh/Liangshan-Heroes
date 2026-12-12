extends SceneTree
## Headless review of the data and first layout of the Windows scouting buttons.

const Trials := preload("res://scripts/trial_challenges.gd")
const TOTALS := [
	[0, 10, 0], [0, 0, 13], [17, 0, 0], [0, 8, 9],
	[5, 16, 0], [0, 4, 14], [8, 10, 6], [5, 18, 8],
]

var failures := 0


func _init() -> void:
	_run.call_deferred()


func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ", label)


func _run() -> void:
	if OS.get_environment("STEAM_DISABLED") != "1" or OS.get_environment("LSH_TRIAL_QA") != "1":
		quit(2)
		return
	var campaign := root.get_node("Campaign")
	var panel = load("res://scripts/defense_wave_forecast.gd")
	check(panel != null and panel.can_instantiate(), "scouting panel loads")
	var previous: Variant = campaign.custom_config
	var script = load("res://scripts/levels/custom_defense.gd")
	if script == null or not script.can_instantiate():
		quit(1)
		return
	var cfg := Trials.twin_shoals_config()
	var original := cfg.duplicate(true)
	campaign.custom_config = cfg
	var level = script.new()
	check(level.has_trial_forecast() and level.next_wave_forecast(1.0).is_empty(), "hidden during intro")
	level._started = true
	check(level.presence_wave_total() == TOTALS.size(), "fixed length")
	for i in TOTALS.size():
		level._wave = i
		var fronts: Array = level.next_wave_forecast(1.0)
		check(fronts.size() == 3, "three routes")
		for lane in fronts.size():
			var front: Dictionary = fronts[lane]
			var count := 0
			for value in front.groups.values():
				count += int(value)
			check(front.cell == level.GATES[lane] and front.name == level.LANE_NAMES[lane], "route identity")
			check(count == TOTALS[i][lane], "wave %d route %d total" % [i + 1, lane])
			check(front.groups.get("siege_cata", 0) == (cfg.waves[i].cata if i % 3 == lane else 0), "siege route")
			front.groups.clear()
		check(level.next_wave_forecast(1.0) != fronts, "caller cannot modify forecast source")
	level._wave = TOTALS.size()
	check(level.next_wave_forecast(1.0).is_empty(), "no ninth wave")
	check(cfg == original, "original wave plan unchanged")
	for variant in ["ordinary", "modified", "empty"]:
		var other := original.duplicate(true)
		match variant:
			"ordinary": other.erase("trial_id")
			"modified": other.waves[0].groups[0][1] = 99
			"empty": other.waves = []
		campaign.custom_config = other
		var custom = script.new()
		custom._started = true
		check(not custom.has_trial_forecast() and custom.next_wave_forecast(1.0).is_empty(), variant)
	campaign.custom_config = previous
	if failures == 0:
		await _check_first_advice(panel)
	if failures == 0:
		print("TRIAL_SCOUT_PASS")
	quit(0 if failures == 0 else 1)


# Going straight to an advice wave after no advice used to measure wrapped
# text at zero width. Catch the oversized panel before its periodic refresh.
func _check_first_advice(panel_script: Script) -> void:
	var battle = load("res://scripts/battle.gd").new()
	battle.phase = battle.Phase.FIGHT
	battle.level = load("res://scripts/levels/skirmish.gd").new()
	battle.level._started = true
	battle.level._wavelist_cache = battle.level.WAVES.duplicate(true)
	var panel = panel_script.new()
	root.add_child(panel)
	for number in [1, 12, 24]:
		battle.level._wave = number - 1
		panel.refresh(battle, Rect2(417, 8, 735, 40), true)
		for frame in range(5):
			await process_frame
			check(panel.visible and panel.size.y <= 160.0, "compact first layout, wave %d" % number)
		check(panel._advice.visible == (number != 1), "wave-specific advice")
	battle.level._wave = 30
	panel.refresh(battle, Rect2(417, 8, 735, 40), true)
	check(not panel.visible, "retire after final wave")
	panel.free()
	battle.free()
