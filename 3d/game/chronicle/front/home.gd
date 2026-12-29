extends Control
## 宿主只需提供快照并接收 action。见本目录 CONTRACT.md。
signal action(which: String, options: Dictionary)
const Ink = preload("res://ui/ink.gd")
const Catalog = preload("res://chronicle/front/catalog.gd")
const Landing = preload("res://chronicle/front/landing.gd")
const Showcase = preload("res://chronicle/front/showcase.gd")
const Diorama = preload("res://chronicle/front/diorama.gd")
const Touch = preload("res://scripts/touch_shell.gd")
const TouchSurface = preload("res://chronicle/front/touch_surface.gd")
const FIRST_ROLE := &"liangshan_opening_role"
const PAGES := {
	"home":"landing","campaign":"campaign","briefing":"campaign","chronicle":"campaign","ending":"campaign",
	"resume":"register","scenario":"register","achievements":"register","quit":"register",
	"defense":"skirmish","duel":"skirmish","economy":"defense_manual","custom":"custom",
	"defense_briefing":"defense_briefing","defense_records":"defense_records","defense_report":"defense_report",
	"settings":"preferences","audio":"audio","codex":"codex","trials":"trials",
	"history":"register","recollection":"campaign"
}
const SETTINGS := {
	"quality":1,"fullscreen":false,"bgm":.68,"sfx":.8,"muted":false,"game_speed":1.,
	"auto_micro_level":1,"formation_mode":"box","atmosphere":true,"edge_scroll":true,"cam_speed":1.,"camera_shake":true,
	"zoom_sens":1.,"cast_on_release":false,"hold_to_move":false,"quick_amove":false,"auto_frame_pacing":true,"effects_quality":"standard","show_damage":true,
	"show_fps":true,"show_healthbars":false,"show_cooldown":true,"show_command_queue":true,"show_target_lines":true,
	"show_range_rings":true,"show_control_help":false,"ai_difficulty":"normal","victory_mode":"conquest","keybinds":{}
}
var data: Dictionary = {}
var catalog := Catalog.new()
var page := "home"
var history: Array[String] = []
var _return_focus: Array[String] = []
var _return_level: Array[String] = []
var level := ""
var hero := ""
var roster: Array[String] = []
var prefs: Dictionary = {}
var settings := SETTINGS.duplicate(true)
var state := {}
var active: Control
var exhibit: Node3D
var busy := false
var released := false
var bed := AudioStreamPlayer.new()
var click := AudioStreamPlayer.new()
var music: Node
var info: Label
var notice_time := 0.
var _next_focus := ""
var touch_surface: TouchSurface
const FramePacing=preload("res://chronicle/core/battle_frame_pacing.gd")
var _menu_pacing:FramePacing
var _display_checked:=false
var _watch_display:=false

func setup(snapshot: Dictionary) -> void:
	data = snapshot.duplicate(true)
	var tree := Engine.get_main_loop() as SceneTree
	var saved := tree.root.get_node_or_null("Settings") if tree else null
	var campaign := tree.root.get_node_or_null("Campaign") if tree else null
	if saved and saved.has_method("options"):
		settings.merge(saved.call("options"),true)
	if campaign and campaign.has_method("preferences"):
		prefs = campaign.call("preferences")
		if not data.has("records"):
			data.records = campaign.records.duplicate(true)
		if not data.has("remembered"):
			data.remembered = {}
			for id in Catalog.ORDER:
				data.remembered[id] = campaign.remembered_support(id)
	settings.merge(data.get("settings",{}),true)
	prefs.merge(data.get("prefs",{}),true)
	for key in ["ai_difficulty","victory_mode"]:
		if data.get("settings",{}).has(key) and not data.get("prefs",{}).has(key):
			prefs[key] = settings[key]
		settings[key] = prefs.get(key,settings[key])
	catalog.setup(data)
	level = data.get("level",catalog.recommended())
	if level not in Catalog.ORDER:
		level = catalog.recommended()
	page = data.get("page","home")
	if data.get("preset") in [20,30,60,0,-1]:
		state.preset=int(data.preset)
	if not PAGES.has(page):
		page = "home"
	if page=="codex" and data.get("book_state") is Dictionary:
		var resume: Dictionary = data.book_state
		state = resume.get("state",{}).duplicate(true)
		history.assign(resume.get("history",[]))
		_return_focus.assign(resume.get("focus",[]))
		_return_level.assign(resume.get("levels",[]))
		if resume.get("defense_prefs") is Dictionary:
			prefs.merge(resume.defense_prefs,true)
		_next_focus = str(resume.get("focused","Model"))
	_choose_opening(tree)

func _choose_opening(tree:SceneTree)->void:
	roster.clear()
	var models:=Diorama.roles()
	for key in catalog.stars:
		if key in models:
			roster.append(key)
	roster.sort_custom(func(a,b):return _seat(a)<_seat(b))
	if roster.is_empty():roster.append("gongsun_sheng")
	var remembered:=str(tree.root.get_meta(FIRST_ROLE,"")) if tree else ""
	var initial:String=data.get("model",remembered)
	hero={"gongsun":"gongsun_sheng","linchong":"lin_chong","liutang":"liu_tang"}.get(initial,initial)
	if hero not in roster:
		# 不动战役、待机动作使用的随机序列，冷启动只抽一次。
		var rng:=RandomNumberGenerator.new()
		rng.randomize()
		hero=roster[rng.randi_range(0,roster.size()-1)]
	if tree:tree.root.set_meta(FIRST_ROLE,hero)

func _seat(key:String)->int:
	var data_row:Variant=catalog.stars[key]
	return int(data_row[0]) if data_row is Array else int(data_row.get("rank",999))

func model_id()->String:
	return {"gongsun_sheng":"gongsun","lin_chong":"linchong","liu_tang":"liutang"}.get(hero,hero)

func _ready() -> void:
	if level=="":
		setup({})
	if Touch.enabled():
		touch_surface = TouchSurface.new()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	if not data.get("no_preview",false):
		exhibit = Showcase.new()
		exhibit.args = {"clean":1,"model":model_id(),"quality":settings.quality,"dist":4.79,"at":.964}
		add_child(exhibit)
		present()
	add_child(bed)
	add_child(click)
	music = get_node_or_null("/root/Music")
	if music and music.has_method("enter_menu"):
		music.enter_menu()
	else:
		bed.stream = load("res://audio/mountain.wav")
	click.stream = preload("res://audio/touch.wav")
	info = Ink.label(self,"",20,Rect2(0,0,680,48),Ink.MILK,2,HORIZONTAL_ALIGNMENT_CENTER)
	info.add_theme_stylebox_override("normal",Ink.box(Ink.DARK,Ink.BRASS,1,4))
	info.z_index = 40
	info.hide()
	info.set_anchors_preset(PRESET_CENTER_TOP)
	if touch_surface:
		info.size = Vector2(900,62)
		info.add_theme_font_size_override("font_size",24)
		info.mouse_filter = MOUSE_FILTER_IGNORE
	_position_notice()
	resized.connect(_position_notice)
	get_window().size_changed.connect(_follow_window,CONNECT_DEFERRED)
	var window_settings:=get_node_or_null("/root/Settings")
	if window_settings and window_settings.has_signal("pc_window_changed"):
		# A return from battle must not inherit the old menu's timing trial.
		if exhibit and window_settings.has_method("observe_menu_display"):window_settings.observe_menu_display(true)
		window_settings.connect("pc_window_changed",_follow_window)
		window_settings.connect("pc_resolution_changed",_follow_window,CONNECT_DEFERRED)
		window_settings.connect("settings_applied",_follow_window,CONNECT_DEFERRED)
		_follow_window.call_deferred()
	_mount_page()

func _follow_window() -> void:
	if released or not is_inside_tree():return
	var store:=get_node_or_null("/root/Settings")
	if store==null:return
	if exhibit and store.has_method("observe_menu_display"):
		_watch_display=DesktopHost.supports_frame_pacing() and store.auto_frame_pacing
		var sample=store.startup_display_sample
		if not _watch_display or not sample or not sample.matches(get_window()):
			release_display()
		store.observe_menu_display()
	if settings.fullscreen==store.fullscreen:return
	settings.fullscreen=store.fullscreen
	if page=="settings" and is_instance_valid(active):
		active.sync_fullscreen()

func _position_notice() -> void:
	var pad := Touch.safe(get_viewport()) if touch_surface else Vector4.ZERO
	info.position = Vector2((size.x+pad.x-pad.z-info.size.x)*.5,pad.y+9.)

func present() -> void:
	if is_inside_tree():get_tree().root.set_meta(FIRST_ROLE,hero)
	if exhibit:
		exhibit.present(hero)

func _mount_page() -> void:
	if released:
		return
	if touch_surface:touch_surface.reset()
	if active:
		active.hide()
		remove_child(active)
		active.queue_free()
	var script: Script = Landing if page=="home" else load("res://chronicle/front/"+PAGES[page]+".gd")
	active = script.new()
	active.name = String(PAGES[page]).capitalize().replace(" ","")
	active.mount(self)
	add_child(active)
	if _next_focus!="" and active.nodes.has(_next_focus):
		active.focus_key = _next_focus
	_next_focus = ""
	if exhibit:
		exhibit.set_process(page=="home")
		if is_instance_valid(exhibit.actor):
			exhibit.actor.visible=page=="home"
	_sync_audio()

func go(where: String, chapter := "") -> void:
	if busy or released or not PAGES.has(where):
		return
	info.hide()
	if where=="codex" and page=="home":
		# 首页进入图鉴先读生平。章节、招式演示和人物志返回仍按各自书签定位。
		var last:String=state.get("codex_id","")
		for key in state.keys():
			if String(key).begins_with("codex_"):state.erase(key)
		if catalog.stars.has(last):state.codex_id=last
	if where=="settings":
		for key in ["ai_difficulty","victory_mode"]:
			settings[key] = prefs.get(key,settings[key])
	if where=="home":
		history.clear()
		_return_focus.clear()
		_return_level.clear()
	elif page!=where:
		var focused := get_viewport().gui_get_focus_owner()
		var saved := ""
		if is_instance_valid(focused) and is_instance_valid(active) and active.is_ancestor_of(focused):
			saved = String(focused.name)
		_return_focus.append(saved)
		_return_level.append(level if page in ["campaign","briefing","chronicle"] else "")
		history.append(page)
	if chapter in Catalog.ORDER:
		level = chapter
	page = where
	_mount_page()

func refresh(key := "") -> void:
	_next_focus = key
	_mount_page()

## 军令、图鉴、战绩与开局之间可以交叉跳转。回到已有页面时一起还原焦点栈，避免反复绕圈。
func revisit(where:String, target:="", chapter:="") -> void:
	if busy or released or not PAGES.has(where):return
	var index:=history.rfind(where)
	if index<0:
		_next_focus=target
		go(where,chapter)
		return
	info.hide()
	page=where
	_next_focus=target if target!="" else _return_focus[index]
	var previous:=_return_level[index]
	if chapter in Catalog.ORDER:level=chapter
	elif previous in Catalog.ORDER:level=previous
	history.resize(index)
	_return_focus.resize(index)
	_return_level.resize(index)
	_mount_page()

func defense_guide() -> void:
	# 从编辑、简报或战绩直接查对应章节，普通入口沿用上次的阅读位置。
	var chapters:={"custom":12,"defense_briefing":13,"defense_records":14,"defense_report":14}
	if chapters.has(page):
		state.manual_topic=chapters[page]
		state.manual_search=""
	revisit("economy")

func back() -> void:
	if busy or released or (active and active.back()):
		return
	info.hide()
	if page=="home":
		go("quit")
		return
	var from_report:=page=="defense_report"
	page = history.pop_back() if not history.is_empty() else "home"
	_next_focus = _return_focus.pop_back() if not _return_focus.is_empty() else ""
	if from_report and page=="defense_records":
		_next_focus="Recent_"+str(state.get("defense_report_index",0))
	var previous: String = _return_level.pop_back() if not _return_level.is_empty() else ""
	if previous in Catalog.ORDER:
		level = previous
	_mount_page()

func open_book(key: String, biography := true, chapter := "", motion:="") -> void:
	state.codex_id = key
	state.codex_chapter = chapter
	state.codex_owner = key if chapter!="" else ""
	state.codex_lore = biography
	state.erase("codex_scroll")
	state.codex_return_lore = biography
	state.codex_preview = motion!=""
	if motion!="":
		state.codex_action = motion
	state.codex_trail = []
	state.codex_search = ""
	state.codex_tab = 0 if catalog.stars.has(key) else 1
	go("codex")

func _sync_audio() -> void:
	bed.volume_db = linear_to_db(maxf(.0001,float(settings.bgm)))-13.
	click.volume_db = linear_to_db(maxf(.0001,float(settings.sfx)))-10.
	if music:
		music.set_gallery_focus(page=="audio",true)
		music.set_user_vol(float(settings.bgm),bool(settings.muted))
	if settings.muted or page=="audio" or released:
		bed.stop()
		click.stop()
	elif bed.stream and not bed.playing:
		bed.play()

func tap() -> void:
	if not settings.muted and not released and page!="audio":
		click.play()

func apply_settings(reset_hints := false) -> void:
	_sync_audio()
	if exhibit:
		exhibit.args.quality = int(settings.quality)
		exhibit.sync_graphics()
	var result := settings.duplicate(true)
	if reset_hints:
		result.reset_hints = true
	action.emit("settings",result)

func emit_action(which: String, options: Dictionary = {}) -> void:
	if released or busy or (which=="classic" and Touch.enabled()):
		return
	if which=="launch" and options.get("id")=="custom_defense" and options.get("custom_config") is Dictionary:
		var issue:=CustomConfig.deployment_issue(options.custom_config)
		if not issue.is_empty():
			# Every custom route, including saved designs and the last-match shortcut,
			# must give the player a way to correct the exact stat before departure.
			if page=="defense_briefing" and not history.is_empty() and history.back()=="custom":
				back()
			var from_editor:=page=="custom"
			var existing:=state.has("draft")
			if not from_editor:revisit("custom")
			active.call("locate_deployment",options.custom_config,issue,from_editor,existing)
			return
	if which!="settings":
		busy = true
	var request := options.duplicate(true)
	if which=="gallery" and page=="codex" and not request.has("gallery_state"):
		var snapshot := {}
		var focused:=get_viewport().gui_get_focus_owner()
		var origin:="Model"
		if focused and active.is_ancestor_of(focused):
			origin=str(focused.name)
		var defense_prefs:={}
		for key in ["scale_on","enemy_mult","hero_mult","hero_mult_touched","defense_waves",
				"defense_rand_waves","defense_random","defense_interval","ai_friendly","auto_camera","reveal_map","defense_rotation","campaign_difficulty"]:
			if prefs.has(key):defense_prefs[key]=prefs[key]
		for key in state:
			if String(key).begins_with("codex_") or String(key).begins_with("skill_") \
					or String(key).begins_with("manual_") or String(key).begins_with("defense_") \
					or key in ["tactics","history_pick","preset","draft","custom_received"]:
				snapshot[key] = state[key]
		request.return_to = {"level":level,"page":"codex","book_state":{
			"state":snapshot.duplicate(true),"history":history.duplicate(),"focused":origin,
			"defense_prefs":defense_prefs,
			"focus":_return_focus.duplicate(),"levels":_return_level.duplicate()}}
	action.emit(which,request)

func notice(message: String) -> void:
	info.text = active.words(message) if is_instance_valid(active) else message
	info.visible = message!=""
	notice_time = 4.5

func report_error(message: String) -> void:
	busy = false
	if exhibit and not _watch_display:_follow_window.call_deferred()
	notice(message)

func release_display(leave:=false)->void:
	if leave:_watch_display=false
	if _menu_pacing:
		_menu_pacing.release()
		_menu_pacing=null
	_display_checked=false

func _update_menu_display()->void:
	if busy or released or not is_visible_in_tree():return
	var window:=get_window()
	if _menu_pacing:
		_menu_pacing.update(window,true,true)
		return
	if _display_checked or not window.has_focus():return
	var sample=Settings.startup_display_sample
	if not sample or sample._measuring:return
	_display_checked=true
	var probe:=FramePacing.new()
	if probe.prepare_menu(window,sample):_menu_pacing=probe

func _process(delta: float) -> void:
	if _watch_display:_update_menu_display()
	if touch_surface:touch_surface.coast(delta)
	if notice_time>0.:
		notice_time -= delta
		if notice_time<=0.:
			info.hide()

func _input(event: InputEvent) -> void:
	if touch_surface and not released and not busy and is_instance_valid(active) and is_visible_in_tree():
		var viewport := get_viewport()
		if touch_surface.handle(active,event):
			viewport.set_input_as_handled()
			return
	if released or not event is InputEventKey or not event.pressed or event.echo:
		return
	if busy:
		get_viewport().set_input_as_handled()
		return
	# Settings owns F11 and Alt+Enter. Pick the result up after its input
	# handler, including when the two window modes use the same pixel size.
	if event.keycode==KEY_F11 or (event.alt_pressed and event.keycode==KEY_ENTER):
		if page=="settings" and active.handle_key(event):
			get_viewport().set_input_as_handled()
			return
		_follow_window.call_deferred()
		return
	if event.keycode==KEY_F1 and page in ["defense","defense_briefing","defense_records","defense_report","custom"]:
		get_viewport().set_input_as_handled()
		defense_guide()
		return
	if active.handle_key(event):
		get_viewport().set_input_as_handled()
	elif event.keycode==KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		back()

func release() -> void:
	if released:
		return
	released = true
	release_display()
	if touch_surface:touch_surface.reset()
	bed.stop()
	click.stop()
	if is_instance_valid(music):
		music.set_gallery_focus(false)
	if exhibit:
		exhibit.release()
		exhibit.set_process(false)
	set_process(false)
	set_process_input(false)

func _exit_tree() -> void:
	release()
