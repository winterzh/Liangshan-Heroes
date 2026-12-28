extends Control
## 战局暂停时的设置面板。主菜单用 front/preferences.gd，共用 Settings。
## add_child(SettingsPanel.new()) 即弹全屏覆盖层；返回/Esc 自销毁并保存。
## 若调用方需在关闭后做事（如重新显示暂停菜单），设 on_close 回调。

const Front := preload("res://chronicle/core/front_theme.gd")
const DesktopInk := preload("res://chronicle/interface/desktop_skin.gd")
const GraphicsOptions := preload("res://chronicle/interface/graphics_options.gd")
const Phrases := preload("res://chronicle/front/phrases.gd")

var gauntlet := false
var _pc := false

var _scroll:ScrollContainer
const PCOptions=preload("res://chronicle/interface/desktop_options.gd")
var _nav:BoxContainer
var _panes:Array[VBoxContainer]=[]
var _index:=0
var _offsets:Dictionary={}
var _saved:=false
var _fullscreen:CheckButton
var _heads: Array[Label] = []
var on_close := Callable()
var _capture_action := ""
var _capture_button: Button = null
var _key_buttons: Dictionary = {}
var _key_overview: Label


func _ready() -> void:
	theme = UITheme.shared()
	process_mode = Node.PROCESS_MODE_ALWAYS   # 暂停态(Esc 菜单)下仍可操作
	z_index = 300  # Keep this modal above battle toasts, inventory and skill tips.
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	if preload("res://scripts/touch_shell.gd").enabled():
		var mobile = load("res://chronicle/front/touch_battle_settings.gd").new()
		mobile.name = "TouchSettings"
		mobile.data.gauntlet = gauntlet
		add_child(mobile)
		return
	_build()


func _build() -> void:
	_pc = DesktopHost.supported and get_parent().get("touch_ui")!=true
	_scroll=ScrollContainer.new()
	_nav=HBoxContainer.new() if _pc else VBoxContainer.new()
	var dim := ColorRect.new()
	dim.color = Color("041a1fa8")
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(dim)
	var body := VBoxContainer.new()
	body.name = "SettingsCard"
	body.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	body.offset_left = -622.
	body.offset_right = 622.
	body.offset_top = -355.
	body.offset_bottom = 355.
	body.add_theme_constant_override("separation", 18)
	if _pc:
		PCOptions.panel(body)
	else:
		body.draw.connect(UITheme.sheet.bind(body,34.))
	add_child(body)

	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 14)
	body.add_child(bar)
	var title := Front.label("", 36, Front.GOLD)
	title.add_theme_font_override("font", Front.title_font())
	Localize.bind_text(title, "设置")
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	bar.add_child(title)
	# 任意语言都能找回切换器。
	var language_label := Front.label("Language / 语言 / 言語 / 언어", 15, Front.MUTED)
	language_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	bar.add_child(language_label)
	var languages := Localize.create_selector()
	UITheme.action_style(languages)
	languages.add_theme_font_size_override("font_size",17)
	languages.custom_minimum_size.x = 175.
	bar.add_child(languages)
	var back := Button.new()
	back.name = "SaveAndReturn"
	UITheme.action_style(back,true)
	back.add_theme_font_size_override("font_size",18)
	Localize.bind_text(back,"保存并返回" if _pc else "←  返回（保存）")
	back.custom_minimum_size = Vector2(205, 46)
	back.tooltip_text = "Esc"
	back.pressed.connect(close)
	bar.add_child(back)
	if _pc:
		PCOptions.bar_line(bar,title,language_label,languages,back)
	var divider := ColorRect.new()
	divider.color = Color("95b49e68")
	divider.custom_minimum_size.y = 1.
	body.add_child(divider)
	var columns := HBoxContainer.new()
	columns.size_flags_vertical = SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", 42)
	body.add_child(columns)
	_nav.add_theme_constant_override("separation", 8)
	_nav.custom_minimum_size.x = 228.
	if _pc:
		PCOptions.tabs(body,columns,_nav)
	else:
		columns.add_child(_nav)

	_scroll.name = "SettingsScroll"
	_scroll.size_flags_horizontal = SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = DesktopHost.supported
	columns.add_child(_scroll)
	var p := VBoxContainer.new()
	p.size_flags_horizontal = SIZE_EXPAND_FILL
	p.add_theme_constant_override("separation", 10)
	if _pc:
		p.add_theme_constant_override("separation",0)
		p.size_flags_vertical=SIZE_EXPAND_FILL
	_scroll.add_child(p)

	_head(p, "音频")
	_row(p, "背景音乐", _slider(Settings.bgm, 0.0, 1.0, func(v: float) -> void: Settings.set_bgm(v)))
	var effects := _slider(Settings.sfx, 0.0, 1.0, func(v: float) -> void: Settings.set_sfx(v))
	var knob := effects.get_child(0) as HSlider
	knob.drag_ended.connect(func(changed: bool) -> void:
		if changed:
			Sfx.play("select"))
	_row(p, "音效", effects)
	_row(p, "全部静音", _check(Settings.muted, func(on: bool) -> void: Settings.set_muted(on)))

	_head(p, "游戏")
	if _pc:
		var quick := _check(Settings.cast_on_release, func(on: bool) -> void: Settings.cast_on_release = on)
		quick.name = "CastOnRelease"
		quick.tooltip_text = Localize.text("按住技能键瞄准，松键施法")
		_row(p, "松键施法", quick)
		var steer := _check(Settings.hold_to_move, func(on: bool) -> void: Settings.hold_to_move = on)
		steer.name = "HoldToMove"
		steer.tooltip_text = Localize.text("在空地按住右键，拖动调整移动目标")
		_row(p, "按住右键移动", steer)
		var attack := _check(Settings.quick_amove, func(on: bool) -> void: Settings.quick_amove = on)
		attack.name = "QuickAMove"
		attack.tooltip_text = Localize.text("按下攻移键直接前往光标位置，指向敌人则集火")
		_row(p, "快捷攻移", attack)
	# 与首页和触屏菜单共享档位，返回时由当前战场恢复。
	_row(p, "游戏速度", _seg([["×0.5", 0.5], ["×0.8", 0.8], ["×1.0", 1.0], ["×1.2", 1.2], ["×1.5", 1.5]], Settings.game_speed, func(v) -> void:
		Settings.game_speed = v
		if not get_tree().paused:
			Engine.time_scale = v))
	if gauntlet:
		_row(p, "", _note("与正常模式共用游戏速度。移动、攻击、招式冷却和敌军增援会一起变速。"))
		_row(p, "", _note("在「核心键位」里可调整施招、闪避、饮药与换将按键。"))
	else:
		# 第四档「全托管」+ 自动镜头仅在驻守战「AI友好模式」下可用；未开则只给前三档（无/弱/强）。
		var micro_opts: Array = [["无", 0], ["弱", 1], ["强", 2]]
		var micro_cur: int = int(Settings.auto_micro_level)
		if Campaign.ai_friendly:
			micro_opts.append(["全托管", 3])
		elif micro_cur >= 3:
			micro_cur = 2   # 关掉AI友好模式后，原「全托管」档在面板上回落显示为「强托管」
		_row(p, "本局英雄托管", _seg(micro_opts, micro_cur, func(v) -> void: Settings.auto_micro_level = int(v)))
		if Campaign.ai_friendly:
			_row(p, "", _note("全托管接手经营、建造、招募和作战。可单独开关战场上的「自动镜头」。"))
		else:
			_row(p, "", _note("本局调整只对当前战局生效。下次手动驻守的托管档位可在选局时设置。"))
		_row(p, "行军阵型", _seg([["松散", "loose"], ["方阵", "box"], ["横列", "line"]], Settings.formation_mode, func(v) -> void: Settings.formation_mode = String(v)))
	var atmosphere := _check(Settings.atmosphere, func(on: bool) -> void:
		Settings.atmosphere = on
		Settings.settings_applied.emit())
	atmosphere.name = "Atmosphere"
	if not _pc:
		_row(p,Phrases.WEATHER,atmosphere)
		Localize.bind_render(atmosphere.get_parent().get_child(0),func()->String:return Phrases.localized(Localize,Phrases.WEATHER))
	_fullscreen = _check(Settings.is_fullscreen(), Settings.set_fullscreen) as CheckButton
	_fullscreen.name = "Fullscreen"
	if not _pc:_row(p, "全屏", _fullscreen)
	get_window().size_changed.connect(_sync_fullscreen,CONNECT_DEFERRED)
	if _pc:Settings.pc_window_changed.connect(_sync_fullscreen)

	_head(p, "镜头")
	_row(p, "边缘滚屏", _check(Settings.edge_scroll, func(on: bool) -> void: Settings.edge_scroll = on))
	var impulse := _check(Settings.camera_shake, func(on: bool) -> void: Settings.camera_shake = on)
	impulse.name = "camera_shake"
	_row(p, "镜头震动", impulse)
	_row(p, "镜头速度", _slider(Settings.cam_speed, 0.3, 2.5, func(v: float) -> void: Settings.cam_speed = v))
	_row(p, "缩放灵敏度", _slider(Settings.zoom_sens, 0.3, 2.5, func(v: float) -> void: Settings.zoom_sens = v))

	_head(p, "画面" if _pc else "显示")
	if _pc:
		var resolution:=preload("res://chronicle/interface/pc_resolution.gd").new()
		_row(p,"三维分辨率",resolution)
		var row:=resolution.get_parent()
		resolution.custom_minimum_size=Vector2(248,27)
		var output:=preload("res://chronicle/interface/pc_window.gd").new()
		output.custom_minimum_size=Vector2(172,27)
		output.size_flags_vertical=Control.SIZE_SHRINK_CENTER
		resolution.output=output
		row.add_child(output)
		resolution._refresh()
		_row(p,"全屏",_fullscreen)
		_row(p,Phrases.WEATHER,atmosphere)
	var quality := preload("res://chronicle/interface/quality_picker87.gd").new()
	quality.custom_requested.connect(GraphicsOptions.open.bind(self,quality))
	_row(p,"三维画质",quality)
	quality.custom_minimum_size=Vector2(248,27)
	if DesktopHost.windows and Settings.get("auto_frame_pacing") is bool:
		_row(p, "自动降低显示延迟", _check(Settings.get("auto_frame_pacing"), func(on: bool) -> void: Settings.set("auto_frame_pacing", on)))
		_row(p, "", _note("菜单或战斗因垂直同步持续卡顿时临时关闭同步，可能出现画面撕裂"))
	# Old packaged Settings instances may predate this field; keep standard and hide this row.
	var effects_value: Variant = Settings.get("effects_quality")
	if effects_value is String and effects_value in ["standard", "reduced"]:
		_row(p, "特效细节", _seg([["标准", "standard"], ["精简", "reduced"]], effects_value, func(v) -> void: Settings.set("effects_quality", String(v))))
		_row(p, "", _note("精简装饰粒子与拖尾，保留技能提示和命中反馈"))
	var fps := _check(Settings.show_fps, func(on: bool) -> void: Settings.show_fps = on)
	fps.name = "show_fps"
	_row(p, "显示帧率", fps)
	_row(p, "伤害飘字", _check(Settings.show_damage, func(on: bool) -> void: Settings.show_damage = on))
	_row(p, "血条常显", _check(Settings.show_healthbars, func(on: bool) -> void: Settings.show_healthbars = on))
	_row(p, "技能冷却数字", _check(Settings.show_cooldown, func(on: bool) -> void: Settings.show_cooldown = on))
	if not gauntlet:
		_row(p, "命令队列线", _check(Settings.show_command_queue, func(on: bool) -> void: Settings.show_command_queue = on))
		_row(p, "攻击目标线", _check(Settings.show_target_lines, func(on: bool) -> void: Settings.show_target_lines = on))
	_row(p, "攻击范围圈", _check(Settings.show_range_rings, func(on: bool) -> void: Settings.show_range_rings = on))
	if not gauntlet:
		_row(p, "战场快捷键提示", _check(Settings.show_control_help,func(on: bool): Settings.show_control_help = on))
		var hint_policy := load("res://chronicle/core/battle_hint_policy.gd")
		var restore_hints := Button.new()
		restore_hints.name = "RestoreContextualHintsBtn"
		UITheme.action_style(restore_hints)
		if _pc:DesktopInk.action(restore_hints)
		Localize.bind_text(restore_hints, "恢复情境提示")
		Localize.bind_text(restore_hints,"重新显示双兵营和战役任务旗的操作提醒。",&"tooltip_text")
		restore_hints.custom_minimum_size = Vector2(160, 34)
		restore_hints.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		restore_hints.pressed.connect(func() -> void:
			if hint_policy != null:
				hint_policy.reset_all()
			Localize.bind_text(restore_hints, "已恢复情境提示"))
		_row(p, "兵营与任务旗", restore_hints)
	if _pc:
		var advanced := Button.new()
		advanced.name = "Advanced"
		DesktopInk.action(advanced)
		Localize.bind_render(advanced, func() -> String: return Phrases.localized(Localize, "高级画面"))
		advanced.custom_minimum_size = Vector2(124, 26)
		advanced.add_theme_font_size_override("font_size", 14)
		advanced.size_flags_vertical = SIZE_SHRINK_CENTER
		advanced.pressed.connect(GraphicsOptions.open.bind(self, advanced))
		if gauntlet:
			_row(p, "画面细节", advanced)
		else:
			p.get_child(-1).add_child(advanced)

	if not gauntlet:
		_head(p, "默认对战（1v1）")
		_row(p, "难度", _seg([["简单", "easy"], ["普通", "normal"], ["困难", "hard"]], Campaign.ai_difficulty, func(v) -> void: Campaign.ai_difficulty = v))
		_row(p, "胜利条件", _seg([["征服", "conquest"], ["斩首", "regicide"]], "regicide" if Campaign.victory_mode == "regicide" else "conquest", func(v) -> void: Campaign.victory_mode = v))

	_head(p, "核心键位")
	p.add_child(_keybind_grid())
	var reset_keys := Button.new()
	UITheme.action_style(reset_keys)
	if _pc:DesktopInk.action(reset_keys)
	Localize.bind_text(reset_keys,"恢复默认键位")
	reset_keys.custom_minimum_size = Vector2(150, 34)
	if _pc:
		reset_keys.custom_minimum_size = Vector2(130, 28)
		reset_keys.add_theme_font_size_override("font_size", 14)
	reset_keys.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	reset_keys.pressed.connect(func() -> void:
		Settings.reset_keybinds()
		_refresh_key_buttons())
	p.add_child(reset_keys)

	_head(p, "键位一览", false)
	_key_overview = Label.new()
	_key_overview.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_key_overview.custom_minimum_size = Vector2(1 if _pc else 720, 0)
	_key_overview.add_theme_font_size_override("font_size", 14 if _pc else 17)
	_key_overview.add_theme_color_override("font_color", UITheme.PAPER)
	p.add_child(_key_overview)

	if _pc:
		_panes=PCOptions.place_rows(p,_heads)
		# Reparenting rows disconnects the earlier language bindings.
		var scale_picker:=find_child("PCResolution",true,false)
		Localize.bind_render(scale_picker.get_parent().get_child(0),func()->String:return Phrases.localized(Localize,"三维分辨率"))
		var weather_title:=atmosphere.get_parent().get_child(0)
		Localize.bind_render(weather_title,func()->String:return Phrases.localized(Localize,Phrases.WEATHER))
		for control in [weather_title,atmosphere]:
			Localize.bind_render(control,func()->String:return Phrases.localized(Localize,Phrases.WEATHER_HELP),&"tooltip_text")
		Localize.bind_render(_nav.get_child(3),func()->String:return Phrases.localized(Localize,"画面"))
		PCOptions.resize_nav(_nav)
		_show_page(1 if gauntlet else 0)
		Localize.language_changed.connect(_refresh_layout)
	else:
		_scroll.get_v_scroll_bar().value_changed.connect(_sync_sections)
		_sync_sections.call_deferred()
	# PC 分页会重新挂载控件，tree_exiting 会清除先前的语言绑定。
	Localize.bind_render(_key_overview, _keybind_text)


func _refresh_layout(_locale:String)->void:
	_finish_key_capture()
	PCOptions.layout(get_node("SettingsCard"))
	PCOptions.resize_nav(_nav)


func _show_page(index:int)->void:
	if index<0 or index>=_panes.size():return
	_offsets[_index]=_scroll.scroll_vertical
	_index=index
	for i in _panes.size():
		_panes[i].visible=i==index
		_nav.get_child(i).set_pressed_no_signal(i==index)
	_scroll.scroll_vertical=0
	if _offsets.get(index,0)>0:_recall.call_deferred(index)


func _recall(index:int)->void:
	if _index==index and is_inside_tree():_scroll.scroll_vertical=_offsets.get(index,0)


func close() -> void:
	if _saved:return
	_saved=true
	if has_node("TouchSettings"):get_node("TouchSettings").apply_settings()
	Settings.save()
	Campaign.save_prefs()
	if on_close.is_valid():
		on_close.call()
	queue_free()


func _sync_fullscreen() -> void:
	if _saved or not is_inside_tree() or not is_instance_valid(_fullscreen): return
	var enabled:bool = Settings.fullscreen
	if enabled != _fullscreen.button_pressed:
		_fullscreen.set_pressed_no_signal(enabled)
		Localize.bind_text(_fullscreen, "开" if enabled else "关")


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and \
			(event.keycode == KEY_F11 or (event.alt_pressed and event.keycode == KEY_ENTER)):
		_sync_fullscreen.call_deferred()
	if has_node("AdvancedGraphics"): return
	if _pc and _capture_action.is_empty() and event is InputEventKey and event.pressed and event.keycode in [KEY_PAGEDOWN,KEY_PAGEUP]:
		_scroll.scroll_vertical+=roundi(_scroll.size.y*.84)*(1 if event.keycode==KEY_PAGEDOWN else -1)
		get_viewport().set_input_as_handled()
		return
	if _pc and _capture_action.is_empty() and event is InputEventKey and event.pressed and not event.echo and event.ctrl_pressed and event.keycode==KEY_TAB:
		for i in _heads.size():
			if _nav.get_child(i).button_pressed:
				get_viewport().set_input_as_handled()
				var next := _nav.get_child(posmod(i+(-1 if event.shift_pressed else 1),_heads.size())) as Button
				next.grab_focus()
				next.pressed.emit()
				return
	if _capture_action == "" or not (event is InputEventKey and event.pressed and not event.echo):
		return
	get_viewport().set_input_as_handled()
	if event.keycode == KEY_ESCAPE:
		_finish_key_capture()
	elif event.ctrl_pressed or event.meta_pressed or event.shift_pressed or event.alt_pressed:
		_capture_button.text = Localize.text("请按单键")
	elif Settings.rebind_key(_capture_action, event.keycode):
		_finish_key_capture()
		_refresh_key_buttons()
	else:
		_capture_button.text = Localize.text("该键已保留")


func _unhandled_input(event: InputEvent) -> void:
	if has_node("AdvancedGraphics") or _capture_action != "":
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close()


func _head(parent: VBoxContainer, title: String, anchor := true) -> void:
	var heading := Front.label("", 22, Front.GOLD)
	heading.custom_minimum_size.y = 49
	if _pc:
		heading.custom_minimum_size.y = 32
		heading.add_theme_font_size_override("font_size",17)
	Localize.bind_text(heading, title)
	parent.add_child(heading)
	if anchor:
		var nav := Button.new()
		_style_seg(nav)
		nav.add_theme_font_size_override("font_size",18)
		nav.clip_text = true
		nav.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		nav.toggle_mode = true
		nav.custom_minimum_size.y = 50
		if _pc:
			PCOptions.tab(nav)
		Localize.bind_text(nav, title)
		_nav.add_child(nav)
		_heads.append(heading)
		nav.pressed.connect(func() -> void:
			Sfx.play("page", -3.)
			if _pc:
				_finish_key_capture()
				_show_page(nav.get_index())
			else:
				_scroll.scroll_vertical = roundi(heading.position.y)
				_sync_sections())


func _sync_sections(_value := 0.) -> void:
	var selected := 0
	for i in _heads.size():
		if _heads[i].position.y <= _scroll.scroll_vertical + 6.:
			selected = i
	var rail := _scroll.get_v_scroll_bar()
	if rail.max_value - rail.page > 0 and rail.value >= rail.max_value - rail.page - .5:
		selected = _heads.size()-1
	for i in _heads.size():
		_nav.get_child(i).set_pressed_no_signal(i == selected)


func _row(parent: VBoxContainer, label_text: String, control: Control) -> void:
	if _pc:
		PCOptions.field(parent,label_text,control,_heads.size()-1)
		return
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14)
	hb.custom_minimum_size.y = 44.
	var l := Label.new()
	Localize.bind_text(l,label_text)
	l.custom_minimum_size = Vector2(240, 0)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", 18)
	l.add_theme_color_override("font_color", UITheme.PAPER)
	hb.add_child(l)
	hb.add_child(control)
	parent.add_child(hb)


## 数值滑条 + 实时数值标签。hi<=1 显示百分比；否则显示倍率（×）。
func _slider(value: float, lo: float, hi: float, cb: Callable) -> Control:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	var sl := HSlider.new()
	sl.min_value = lo
	sl.max_value = hi
	sl.step = 0.05
	sl.value = value
	sl.custom_minimum_size = Vector2(378, 34)
	if _pc:
		sl.custom_minimum_size=Vector2(174,29)
		sl.size_flags_horizontal=SIZE_EXPAND_FILL
	for state in ["slider","grabber_area","grabber_area_highlight"]:
		var tint := Color("345651") if state=="slider" else Color("7cba9f") if state=="grabber_area" else UITheme.JADE
		var rail := UITheme.glass(tint,4,0,Color.TRANSPARENT)
		rail.content_margin_top = 3.
		rail.content_margin_bottom = 3.
		sl.add_theme_stylebox_override(state,rail)
	hb.add_child(sl)
	var vl := Label.new()
	vl.custom_minimum_size = Vector2(56, 0)
	vl.add_theme_font_size_override("font_size", 15)
	vl.add_theme_color_override("font_color", UITheme.PAPER_DARK)
	vl.text = ("%d%%" % int(round(value * 100.0))) if hi <= 1.0 else ("%.1f×" % value)
	hb.add_child(vl)
	sl.value_changed.connect(func(v: float) -> void:
		vl.text = ("%d%%" % int(round(v * 100.0))) if hi <= 1.0 else ("%.1f×" % v)
		cb.call(v))
	return hb


## 灰色小字说明（占控件位，配合空 label 行做整行提示）
func _note(text: String) -> Control:
	var l := Label.new()
	Localize.bind_text(l,text)
	l.add_theme_font_size_override("font_size", 14 if _pc else 15)
	l.add_theme_color_override("font_color", UITheme.PAPER_MUTED)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(460, 0)
	return l


func _check(value: bool, cb: Callable) -> Control:
	var c := CheckButton.new()
	UITheme.action_style(c)
	if _pc:DesktopInk.action(c)
	c.add_theme_font_size_override("font_size",17)
	c.custom_minimum_size.x = 130.
	c.button_pressed = value
	Localize.bind_text(c, "开" if value else "关")
	c.toggled.connect(func(on: bool) -> void:
		Localize.bind_text(c, "开" if on else "关")
		cb.call(on))
	return c


## 数字输入框（SpinBox）：lo..hi、step 步进，可点箭头也可直接键入，实时回调。
func _num(value: float, lo: float, hi: float, step: float, cb: Callable) -> Control:
	var sb := SpinBox.new()
	sb.min_value = lo
	sb.max_value = hi
	sb.step = step
	sb.value = value
	sb.custom_minimum_size = Vector2(130, 38)
	sb.add_theme_font_size_override("font_size", 18)
	sb.value_changed.connect(func(v: float) -> void: cb.call(v))
	return sb


## 分段单选按钮的醒目配色：选中=金底深字(粗边)，未选=暗底灰字。让「当前选中项」一眼可辨。
func _style_seg(b: Button) -> void:
	var norm := UITheme.glass(Color("203f41"),9,0,Color("89bdaa57"))
	norm.content_margin_left = 10
	norm.content_margin_right = 10
	var hover := norm.duplicate()
	hover.bg_color = Color("345e59")
	var sel := UITheme.glass(Color("a1daba"),9,0,Color("cef1ca7c"))
	sel.content_margin_left = 10
	sel.content_margin_right = 10
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_stylebox_override("normal", norm)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", sel)
	b.add_theme_stylebox_override("hover_pressed", sel)
	b.add_theme_stylebox_override("focus", UITheme.glass(Color.TRANSPARENT,9,0,UITheme.PAPER_DARK))
	b.pressed.connect(func() -> void: Sfx.play("click", -2.0))
	b.add_theme_color_override("font_color", UITheme.PAPER_MUTED)
	b.add_theme_color_override("font_hover_color", UITheme.PAPER)
	b.add_theme_color_override("font_pressed_color", UITheme.INK)
	b.add_theme_color_override("font_hover_pressed_color", UITheme.INK)


## 分段单选：[[显示文字, 值], ...]，高亮 current 对应项；点击互斥高亮并回调。
func _seg(options: Array, current: Variant, cb: Callable) -> Control:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	var btns: Array = []
	for opt in options:
		var b := Button.new()
		Localize.bind_text(b,String(opt[0]))
		b.toggle_mode = true
		b.button_pressed = (opt[1] == current)
		b.custom_minimum_size = Vector2(99, 41)
		b.add_theme_font_size_override("font_size", 17)
		_style_seg(b)   # 选中=醒目金底深字，未选=暗底灰字，一眼区分
		if _pc:
			DesktopInk.choice(b)
			b.custom_minimum_size=Vector2(66,27)
			b.add_theme_font_size_override("font_size",14)
			b.size_flags_horizontal=SIZE_EXPAND_FILL
		btns.append(b)
		hb.add_child(b)
	for i in range(options.size()):
		var b: Button = btns[i]
		var val: Variant = options[i][1]
		b.pressed.connect(func() -> void:
			for bb in btns:
				(bb as Button).button_pressed = false
			b.button_pressed = true
			cb.call(val))
	return hb


func _keybind_grid() -> Control:
	var specs := [
		["移动", "move"], ["跟随", "follow"],
		["攻击移动", "amove"], ["停止", "stop"],
		["原地据守", "hold"], ["巡逻", "patrol"],
		["切换姿态", "stance"], ["英雄托管", "auto"],
		["命令槽 1", "command_0"], ["命令槽 2", "command_1"],
		["命令槽 3", "command_2"], ["命令槽 4", "command_3"],
		["物品槽 1", "item_0"], ["物品槽 2", "item_1"],
		["物品槽 3", "item_2"], ["物品槽 4", "item_3"],
		["物品槽 5", "item_4"], ["物品槽 6", "item_5"],
		["告警/基地", "alert"],
		["切换成员", "subgroup"], ["闲置工人", "idle_worker"],
		["拆除", "demolish"], ["选中基地", "base"],
	]
	if gauntlet:
		specs = [
			["移动", "move"], ["攻击移动", "amove"],
			["停止", "stop"], ["原地据守", "hold"],
			["招式 1", "command_0"], ["招式 2", "command_1"],
			["招式 3", "command_2"], ["招式 4 · 绝招", "command_3"],
			["闪避", "alert"], ["饮药", "item_0"],
			["换将", "subgroup"], ["查阅招式", "item_4"],
		]
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 3 if _pc else 5)
	for spec in specs:
		if spec[1] in ["move", "follow", "base"] and Settings.key_for(spec[1]) == KEY_NONE:
			continue
		var label := Label.new()
		Localize.bind_text(label,String(spec[0]))
		label.custom_minimum_size = Vector2(100, 34)
		if _pc:
			label.custom_minimum_size.y=26
			label.add_theme_font_size_override("font_size",14)
			label.size_flags_horizontal=SIZE_EXPAND_FILL
			label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_color_override("font_color", UITheme.PAPER)
		grid.add_child(label)
		var action := String(spec[1])
		var button := Button.new()
		UITheme.action_style(button)
		button.text = _key_label_compat(action)
		if _pc:DesktopInk.action(button)
		button.custom_minimum_size = Vector2(86, 26 if _pc else 34)
		if _pc:button.add_theme_font_size_override("font_size",14)
		var legacy_item_key := action.begins_with("item_") and not Settings.has_method("item_key_labels")
		button.disabled = legacy_item_key
		Localize.bind_text(button,"点击后按下单键，冲突键自动交换。Esc 取消。",&"tooltip_text")
		if not legacy_item_key:
			button.pressed.connect(_begin_key_capture.bind(action, button))
		grid.add_child(button)
		_key_buttons[action] = button
	return grid


func _begin_key_capture(action: String, button: Button) -> void:
	_finish_key_capture()
	_capture_action = action
	_capture_button = button
	button.text = Localize.text("请按键…")
	button.grab_focus()


func _finish_key_capture() -> void:
	if _capture_action != "" and is_instance_valid(_capture_button):
		_capture_button.text = _key_label_compat(_capture_action)
	_capture_action = ""
	_capture_button = null


func _refresh_key_buttons() -> void:
	for action in _key_buttons:
		var button: Button = _key_buttons[action]
		if is_instance_valid(button):
			button.text = _key_label_compat(action)
	if is_instance_valid(_key_overview):
		_key_overview.text = _keybind_text()


func _keybind_text() -> String:
	if gauntlet:
		return (Localize.text("F1 / F2 跟随好汉　方向键移镜　滚轮缩放　Esc 暂停或取消瞄准")
			+ "\n" + Localize.text("键位与正常模式共用，改键时冲突的按键会自动交换。"))
	var command_keys := Settings.command_key_labels()
	var item_keys := _item_key_labels_compat()
	var lines := [
		Localize.text("编队：Ctrl/⌘+数字 设组　数字 选组　Shift+数字 并入"),
		Localize.text("Ctrl/⌘+F1-F4 记录镜头　Shift+F1-F4 跳转镜头"),
		Localize.format_text("%s 攻击移动　%s 停止　%s 原地据守　%s 巡逻　%s 切换姿态", [Settings.key_label("amove"), Settings.key_label("stop"), Settings.key_label("hold"), Settings.key_label("patrol"), Settings.key_label("stance")]),
		Localize.format_text("%s 英雄技能/命令　F1-F8 按头像选英雄", " / ".join(command_keys)),
		Localize.format_text("%s 当前英雄物品栏", " / ".join(item_keys)),
		Localize.format_text("%s 跳最近告警/回起始视角　%s 切换成员　%s 切闲置工人", [Settings.key_label("alert"), Settings.key_label("subgroup"), Settings.key_label("idle_worker")]),
		Localize.format_text("%s 拆除　Esc 菜单 / 取消", Settings.key_label("demolish")),
		Phrases.localized(Localize, "方向键平移　滚轮运镜"),
		Localize.format_text("%s 切换英雄托管　Shift + %s 切换全体托管",[Settings.key_label("auto"),Settings.key_label("auto")]),
	]
	if _pc:
		var shortcuts := PackedStringArray()
		for row in Phrases.camera_shortcuts(Settings.keybinds):
			shortcuts.append(row.cap + " " + Phrases.localized(Localize, row.action))
		if not shortcuts.is_empty():lines.append("　".join(shortcuts))
	elif KEY_END not in Settings.keybinds.values():
		lines.append(Localize.text("End 恢复镜头角度与远近"))
	if KEY_F9 in Settings.keybinds.values():
		lines.append(Localize.text("Ctrl + S 快速存档　F9 已分配，读档请用「战局存读」"))
	else:
		lines.append(Localize.text("Ctrl + S 快速存档　F9 确认载入快速档"))
	if Settings.key_for("move") != KEY_NONE:
		lines.append(Localize.format_text("%s 只移动　%s 跟随　Shift+%s 上一人　Ctrl+%s 下一兵种", [
			Settings.key_label("move"), Settings.key_label("follow"), Settings.key_label("subgroup"), Settings.next_type_key_label()]))
		lines.append(Localize.text("Ctrl+左键选同类 · Alt+右键让工人进驻"))
	if Settings.key_for("base") != KEY_NONE:
		lines.append(Settings.key_label("base") + "  " + Localize.text("选中基地"))
	return DesktopHost.hint("\n".join(lines))


func _item_key_labels_compat() -> Array:
	if Settings.has_method("item_key_labels"):
		var labels = Settings.call("item_key_labels")
		if labels is Array and labels.size() >= 6:
			return labels
	return ["Z", "X", "C", "V", "B", "N"]


func _key_label_compat(action: String) -> String:
	if action.begins_with("item_") and not Settings.has_method("item_key_labels"):
		var slot := action.trim_prefix("item_").to_int()
		var labels := _item_key_labels_compat()
		return String(labels[slot]) if slot >= 0 and slot < labels.size() else ""
	return Settings.key_label(action)
