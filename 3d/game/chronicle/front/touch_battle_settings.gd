extends Control
## The pause menu owns the game clock and the return callback. Reuse only the
## front-end settings controls, without entering the menu music or hero scene.
const Preferences = preload("res://chronicle/front/preferences.gd")
const Surface = preload("res://chronicle/front/touch_surface.gd")
const BattleHints = preload("res://chronicle/core/battle_hint_policy.gd")
const EDITABLE := ["bgm","sfx","muted","game_speed","atmosphere","quality","effects_quality",
	"cam_speed","zoom_sens","camera_shake","show_fps","show_damage","show_healthbars","show_cooldown","show_range_rings"]
const STRATEGY_ONLY := ["formation_mode","auto_micro_level","show_command_queue","show_target_lines"]
var surface := Surface.new()
var page := "settings"
var data := {"battle_settings":true}
var catalog
var settings := {}
var prefs := {}
var state := {}
var busy := false
var active: Control

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	settings = Settings.options()
	if data.get("gauntlet",false):
		state.preference_tab = 1
	else:
		data.friendly = Campaign.ai_friendly
		# In a battle we edit the current controller, not the saved manual preset.
		settings.auto_micro_level = clampi(Settings.auto_micro_level,0,3 if data.friendly else 2)
		prefs = {"ai_difficulty":Campaign.ai_difficulty,"victory_mode":Campaign.victory_mode}
		settings.merge(prefs,true)
	refresh()

func refresh(_key := "") -> void:
	surface.reset()
	if is_instance_valid(active):
		active.hide()
		remove_child(active)
		active.queue_free()
	active = Preferences.new()
	active.name = "Preferences"
	active.mount(self)
	add_child(active)

func _sync_audio() -> void:
	Settings.bgm = settings.bgm
	Settings.sfx = settings.sfx
	Settings.muted = settings.muted
	Settings.apply_audio()

func tap() -> void:
	if not settings.muted:Sfx.play("select")

func apply_settings(reset_hints := false) -> void:
	var graphics_changed: bool = settings.quality!=Settings.quality or settings.atmosphere!=Settings.atmosphere
	for key in EDITABLE:Settings.set(key,settings[key])
	if not data.get("gauntlet",false):
		for key in STRATEGY_ONLY:Settings.set(key,settings[key])
		Campaign.ai_difficulty = prefs.ai_difficulty
		Campaign.victory_mode = prefs.victory_mode
	_sync_audio()
	if graphics_changed:Settings.settings_applied.emit()
	if reset_hints and not data.get("gauntlet",false):BattleHints.reset_all()

func notice(_message: String) -> void:
	if active.at("Tips"):
		active.at("Tips").text = active.words("已恢复情境提示")
		active.choose("Tips",true)

func back() -> void:
	if busy:return
	busy = true
	surface.reset()
	get_parent().close()

func _input(event: InputEvent) -> void:
	if busy or not is_visible_in_tree() or active.has_node("AdvancedGraphics"):return
	var viewport := get_viewport()
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_ESCAPE:
			viewport.set_input_as_handled()
			back()
		elif active.handle_key(event):
			viewport.set_input_as_handled()
	elif surface.handle(active,event) or event is InputEventScreenTouch or event is InputEventScreenDrag:
		viewport.set_input_as_handled()
