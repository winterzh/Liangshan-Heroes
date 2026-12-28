extends "res://chronicle/front/page.gd"
const PC := preload("res://chronicle/interface/desktop_options.gd")
const GraphicsOptions := preload("res://chronicle/interface/graphics_options.gd")
const PANEL_H := 382.
const TABS := ["音频","游戏","画面","镜头","快捷键","语言  /  Language"]
const KEYS := {
	"amove":"攻击移动","stop":"停止","hold":"据守","patrol":"巡逻","stance":"切换姿态","auto":"托管",
	"command_0":"命令 1","command_1":"命令 2","command_2":"命令 3","command_3":"命令 4",
	"item_0":"物品 1","item_1":"物品 2","item_2":"物品 3","item_3":"物品 4","item_4":"物品 5","item_5":"物品 6",
	"alert":"最近警报","subgroup":"切换成员","idle_worker":"空闲工人","demolish":"拆除","move":"移动","follow":"跟随","base":"返回主寨"
}
var tab := 0
var capture := ""
var defaults: Dictionary
var values := {}

func _center() -> void:
	if touch_ui:
		super()
		return
	body.size = Vector2(PC.card_width(), PANEL_H)
	body.position = ((size-body.size)*.5).round()
	queue_redraw()
	body.queue_redraw()

func _base() -> void:
	if touch_ui:
		super()
		footer_line()
		return
	PC.paper(body)
	var w := body.size.x
	var lead := minf(w*.34, ceilf(Ink.face(0).get_string_size(heading,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x)+48.)
	Ink.type_in(body,heading,Rect2(29,0,lead-38.,30),fit(heading,lead-38.,22),GOLD,0,HORIZONTAL_ALIGNMENT_LEFT)
	Ink.type_in(body,subheading,Rect2(lead,0,w-lead-151.,30),fit(subheading,w-lead-151.,14,2,12),QUIET,2,HORIZONTAL_ALIGNMENT_LEFT)
	for y in [34.,PANEL_H-42.]:
		body.draw_line(Vector2(0,y),Vector2(w,y),Color("87aa9859"),1.,true)

func build() -> void:
	if not Settings.pc_resolution_changed.is_connected(_sync_profile):
		Settings.pc_resolution_changed.connect(_sync_profile)
	heading = words("设置")
	subheading = words("返回时自动保存。语言切换立即生效。")
	tab = clampi(home.state.get("preference_tab",0),0,TABS.size()-1)
	if touch_ui:
		_touch_preferences()
		return
	theme=PC.Surface.preferences_theme()
	defaults = data.get("default_keys",catalog.constant("settings","DEFAULT_KEYBINDS"))
	settings.keybinds.merge(defaults,false)
	var w := body.size.x
	button("Back","返回",Rect2(w-137,0,137,29),home.back,"quiet",false,"Esc",null,15)
	var captions := []
	for title in TABS: captions.append(words(title))
	var widths := line_widths(captions,w-(TABS.size()-1)*3.,PC.TAB_FONT,2)
	var x := 0.
	for i in TABS.size():
		var item := button("Tab"+str(i),TABS[i],Rect2(x,40,widths[i],PC.TAB_H),_switch.bind(i),"tab",i==tab,"",null,PC.TAB_FONT)
		item.tooltip_text = captions[i]+"   ·   Ctrl + Tab"
		x += widths[i]+3.
	var tips := button("Tips","恢复情境提示",Rect2(0,PANEL_H-33.,220,30),_tips,"quiet",false,"",null,14)
	tips.tooltip_text = words("重新显示双兵营和战役任务旗的操作提醒。")
	button("Apply","保存并返回",Rect2(w-202,PANEL_H-34.,202,32),home.back,"red",false,"",null,15)
	match tab:
		0: _sound()
		1: _play()
		2: _display()
		3: _camera()
		4: _keys()
		5: _language()
	focus_key = "Tab"+str(tab)

func _touch_preferences() -> void:
	header("设置","返回时自动保存。语言切换立即生效。")
	var battle := bool(data.get("battle_settings",false))
	var gauntlet := battle and bool(data.get("gauntlet",false))
	var sections := ["音频","游戏","画面","镜头","战场信息","语言  /  Language"]
	var captions := []
	for title in sections:captions.append(words(title))
	var widths := line_widths(captions,1412.-(sections.size()-1)*8.,25,2)
	var x := 93.
	for i in sections.size():
		button("Tab"+str(i),sections[i],Rect2(x,145,widths[i],71),_switch.bind(i),"tab",tab==i)
		x += widths[i]+8.
	if not gauntlet:button("Tips","恢复情境提示",Rect2(93,755,342,72),_tips)
	button("Apply","保存并返回",Rect2(1131,755,374,72),home.back,"red")
	match tab:
		0:
			_touch_slider("bgm","背景音乐",263.,0.,1.,.01)
			_touch_slider("sfx","音效",374.,0.,1.,.01)
			_touch_toggle("muted","静音",104.,498.)
			if not battle:button("Audio","音频馆",Rect2(1106,581,391,74),_audio)
		1:
			_touch_choices("game_speed","游戏速度",236.,Settings.SPEED_LABELS,Settings.SPEEDS)
			if gauntlet:
				label("闯关与正常模式共用速度倍率，移动、攻击、招式冷却和敌军增援都会随之变速。",Rect2(101,318,1394,60),24,QUIET)
				section("闯关操作",96.,405.,280.)
				rule(310.,424.,1195.,Color("80aaa449"))
				_touch_notes(["轻点空地移动，点敌人锁定追击。靠近后会自动攻击。",
					"长按招式查看说明。施放指向技时，先点招式，再点地面或目标。再点同一招可取消瞄准。",
					"双将同行时，轻点左侧头像或「换将」切换好汉。",
					"看见红色预警，及时点「闪避」躲开。「饮药」可为全队恢复气血。"])
				return
			var modes := [_switch_label(false),"弱托管","强托管"]
			var levels := [0,1,2]
			if battle and bool(data.get("friendly",false)):
				modes.append("全托管")
				levels.append(3)
			_touch_choices("auto_micro_level","本局英雄托管" if battle else "手动驻守托管",325.,modes,levels)
			_touch_choices("formation_mode","行军阵型",414.,["松散","方阵","横列"],["loose","box","line"])
			section("默认对战（1v1）",96.,490.,940.)
			rule(430,509,1075,Color("80aaa42b"))
			_touch_choices("ai_difficulty","对手难度",538.,["简单","普通","困难"],["easy","normal","hard"])
			_touch_choices("victory_mode","胜利条件",627.,["征服","斩首"],["conquest","regicide"])
		2:
			_touch_choices("quality","三维画质",250.,["低画质","中画质","高画质","自定义"],[0,1,2,3])
			_touch_choices("effects_quality","特效细节",352.,["标准","精简"],["standard","reduced"])
			_touch_toggle("atmosphere",Phrases.WEATHER,104.,454.)
			_touch_toggle("show_fps","显示帧率",821.,454.)
			rule(96.,555.,1409.,Color("80aaa449"))
			label("分辨率、抗锯齿、曝光、泛光、视差与水面反射",Rect2(105,588,910,80),23,QUIET)
			button("Advanced","高级画面",Rect2(1046,587,459,80),_advanced)
		3:
			_touch_slider("cam_speed","镜头速度",242.,.3,2.5,.1)
			_touch_slider("zoom_sens","缩放灵敏度",334.,.3,2.5,.1)
			_touch_toggle("camera_shake","镜头震动",104.,422.)
			rule(96.,511.,1409.,Color("80aaa449"))
			if gauntlet:
				_touch_notes(["轻点左下角小地图，或在小地图上拖动，查看战场各处。",
					"轻点左侧好汉头像，镜头会重新跟随这位好汉。",
					"外接键盘或鼠标时，镜头速度控制方向键移镜，缩放灵敏度控制滚轮缩放。"])
			else:
				_touch_notes(["单指拖动平移，双指捏合缩放。双指操作会取消当前单指手势。",
					"轻点己方选取，双击选同类。按住片刻再拖动可框选。",
					"轻点地面移动，点敌人攻击。长按可驻守的建筑进驻。",
					"按住技能或指令，拖到目标位置松开。"])
		4:
			var metrics := [
				["show_damage","伤害飘字"],["show_healthbars","血条常显"],["show_cooldown","冷却倒计时"]]
			if not gauntlet:
				metrics.append_array([["show_command_queue","指令队列"],["show_target_lines","攻击目标线"]])
			metrics.append(["show_range_rings","攻击范围圈"])
			for i in metrics.size():
				_touch_toggle(metrics[i][0],metrics[i][1],104.+(i%2)*717.,267.+floorf(i/2.)*145.)
		5:
			var languages: Array = locale.available_languages() if locale else [{"id":"zh_CN","label":"简体中文"}]
			var stride := minf(108.,475./ceilf(languages.size()/2.))
			for i in languages.size():
				var row: Dictionary = languages[i]
				var box := Rect2(94.+(i%2)*716.,249.+floorf(i/2.)*stride,693.,stride-15.)
				button("Lang_"+row.id,row.label,box,_language_selected.bind(row.id),"tab",row.id==(locale.locale if locale else "zh_CN"))

func _touch_notes(lines: Array) -> void:
	for i in lines.size():
		var row:=Rect2(105,519+i*48,1384,46) if tab==3 else Rect2(105,451+i*65,1384,56)
		label(lines[i],row,24,QUIET)

func _touch_slider(key: String, title: String, y: float, low: float, high: float, step: float) -> void:
	label(title,Rect2(101,y,310,78),26)
	values[key] = label("",Rect2(1361,y,134,78),26,GOLD,2,HORIZONTAL_ALIGNMENT_RIGHT)
	var control := slider(key,settings[key],low,high,step,Rect2(430,y,910,78),_slide.bind(key))
	control.accessibility_name = words(title)
	_range_text(key)

func _touch_toggle(key: String, title: String, x: float, y: float) -> void:
	button(key,title,Rect2(x,y,674,78),_toggle_setting.bind(key),"switch",bool(settings[key]))

# 保持焦点记录与既有 PC/触屏的设置项 ID，按低到高的次序排列。
static func choice_key(key: String, i: int) -> String:
	return key + str([3,4,0,1,2][i]) if key == "game_speed" else key + str(i)

func _touch_choices(key: String, title: String, y: float, names: Array, choices: Array) -> void:
	label(title,Rect2(101,y,310,72),25)
	var captions := []
	for v in names:captions.append(words(v))
	var widths := line_widths(captions,1075.-(names.size()-1)*10.,25,2)
	var x := 430.
	var current:Variant=Settings.selected_profile() if key=="quality" else settings[key]
	for i in names.size():
		var id := choice_key(key,i)
		button(id,names[i],Rect2(x,y,widths[i],72),_change.bind(key,choices[i],id),"tab",current==choices[i])
		x += widths[i]+10.

# 缩小实际最小高度，避免隐藏的默认字号撑大键位按钮，遮住下一行。
func button(key:String, value:String, r:Rect2, click:Callable, kind:="flat", chosen:=false,
		note:="", parent:Control=null, px:=15) -> Button:
	var result := super(key,value,r,click,kind,chosen,note,parent,px)
	result.add_theme_font_size_override("font_size",px)
	Ink.at(result,r)
	return result

func _switch(index: int) -> void:
	home.state.preference_tab = index
	refresh("Tab"+str(index))

func _tips() -> void:
	home.apply_settings(true)
	home.notice("已恢复兵营与任务旗的情境提示")

func _switch_label(enabled:bool)->String:
	# “关闭” can be the action to dismiss a window in the shared dictionary.
	if locale and locale.locale not in ["zh_CN","zh_TW"]:
		return "开" if enabled else "关"
	return "开启" if enabled else "关闭"

func sync_fullscreen() -> void:
	# F11 或 Alt+Enter 也能从高级弹窗里触发。只重绘开关，保留草稿与键盘焦点。
	var toggle := at("fullscreen") as Button
	if not toggle:return
	toggle.text = words(_switch_label(settings.fullscreen))
	choose("fullscreen",settings.fullscreen)

func _toggle_setting(key:String) -> void:
	_change(key,not bool(settings[key]),key)

func _switcher(key:String, name_text:String, x:float, y:float, width:float, hint:="") -> void:
	var caption := label(name_text,Rect2(x,y,width-115.,27),15,PAPER)
	var enabled := bool(settings[key])
	var toggle := button(key,_switch_label(enabled),Rect2(x+width-105.,y,105,27),_toggle_setting.bind(key),"switch",enabled,"",null,14)
	toggle.tooltip_text = caption.text if hint.is_empty() else words(hint)
	caption.mouse_filter = MOUSE_FILTER_STOP
	caption.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	caption.tooltip_text = toggle.tooltip_text
	caption.gui_input.connect(func(event:InputEvent):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			toggle.pressed.emit())

func _choices(key:String, name_text:String, y:float, labels:Array, choices:Array, reserve:=0.) -> void:
	var x := roundf(body.size.x*.274)
	label(name_text,Rect2(5,y,x-15,28),15,PAPER)
	var captions := []
	for v in labels: captions.append(words(v))
	var widths := line_widths(captions,body.size.x-x-(labels.size()-1)*6.-reserve,15,2)
	for i in labels.size():
		var id := choice_key(key,i)
		button(id,labels[i],Rect2(x,y,widths[i],28),_change.bind(key,choices[i],id),"tab",settings[key]==choices[i])
		x += widths[i]+6.

func _range(key:String, name_text:String, y:float, low:float, high:float, step:float) -> void:
	var x := roundf(body.size.x*.274)
	label(name_text,Rect2(5,y,x-15,30),15,PAPER)
	values[key] = label("",Rect2(body.size.x-74,y,68,30),15,GOLD,2,HORIZONTAL_ALIGNMENT_RIGHT)
	slider(key,settings[key],low,high,step,Rect2(x,y+1,body.size.x-x-83,28),_slide.bind(key))
	_range_text(key)

func _slide(value: float, key: String) -> void:
	settings[key] = value
	_range_text(key)
	if key in ["bgm","sfx"]:
		home._sync_audio()
		if touch_ui and data.get("battle_settings",false):return
		if key=="sfx" and not home.click.playing:
			home.tap()

func _range_text(key: String) -> void:
	values[key].text = "%d%%" % roundi(100.*settings[key]) if key in ["bgm","sfx"] else "× %.1f" % settings[key]

func _sync_profile()->void:
	if is_queued_for_deletion() or not is_inside_tree():return
	if settings.quality!=Settings.quality:
		settings.quality=Settings.quality
		home.apply_settings()
	if touch_ui and tab==2:
		for i in 4:choose("quality"+str(i),i==Settings.selected_profile())

func _change(key: String, value: Variant, focus: String) -> void:
	if key=="quality":
		if (value==3 and Settings.selected_profile()==3) or not Settings.set_preset(int(value)):
			_advanced()
		return
	settings[key] = value
	if key in ["victory_mode","ai_difficulty"]:
		prefs[key] = value
	if key in ["muted","fullscreen","auto_frame_pacing"]:
		home.apply_settings()
	refresh(focus)

func _sound() -> void:
	_range("bgm","背景音乐",92,0.,1.,.01)
	_range("sfx","音效",137,0.,1.,.01)
	_switcher("muted","静音",5,183,body.size.x-5.)
	rule(0,228,body.size.x,Color("80aaa42b"))
	button("Audio","音频馆",Rect2(body.size.x-151,245,151,30),_audio)

func _audio() -> void:
	home.apply_settings()
	go("audio")

func _play() -> void:
	_choices("game_speed","游戏速度",76,Settings.SPEED_LABELS,Settings.SPEEDS)
	_choices("auto_micro_level","手动驻守托管",107,[_switch_label(false),"弱托管","强托管"],[0,1,2])
	_choices("formation_mode","行军阵型",138,["松散","方阵","横列"],["loose","box","line"])
	var controls := [
		["cast_on_release","松键施法","按住技能键瞄准，松键施法"],
		["hold_to_move","按住右键移动","在空地按住右键，拖动调整移动目标"],
		["quick_amove","快捷攻移","按下攻移键直接前往光标位置，指向敌人则集火"]]
	var captions := []
	for row in controls: captions.append(words(row[1]))
	var gap := 17.
	var widths := line_widths(captions,body.size.x-5.-115.*controls.size()-gap*(controls.size()-1),15,2)
	var x := 5.
	for i in controls.size():
		var row: Array = controls[i]
		var width := float(widths[i])+115.
		_switcher(row[0],row[1],x,169.,width,row[2])
		x += width+gap
	label("默认对战（1v1）",Rect2(5,198,229,24),15,GOLD,0)
	rule(241,210,body.size.x-241.,Color("80aaa42b"))
	_choices("ai_difficulty","对手难度",225,["简单","普通","困难"],["easy","normal","hard"])
	_choices("victory_mode","胜利条件",256,["征服","斩首"],["conquest","regicide"])

func _display() -> void:
	var x:=roundf(body.size.x*.274)
	var res:=preload("res://chronicle/interface/pc_resolution.gd").new()
	label("三维分辨率",Rect2(5,81,x-15,28),15,PAPER)
	if DesktopHost.has_display():
		var mode:=preload("res://chronicle/interface/pc_window.gd").new()
		body.add_child(mode)
		Ink.at(mode,Rect2(body.size.x-174,81,173,28))
		nodes["PCWindow"]=mode
		res.output=mode
	else:
		res.output=label("",Rect2(body.size.x-174,81,173,28),14,QUIET,2,HORIZONTAL_ALIGNMENT_RIGHT)
	body.add_child(res)
	Ink.at(res,Rect2(x,81,body.size.x-x-186.,28))
	nodes["PCResolution"]=res
	label("三维画质",Rect2(5,119,x-15,28),15,PAPER)
	var quality:=preload("res://chronicle/interface/quality_picker87.gd").new()
	quality.custom_requested.connect(GraphicsOptions.open.bind(self,quality))
	body.add_child(quality)
	Ink.at(quality,Rect2(x,119,body.size.x-x,28))
	nodes["GraphicsQuality"]=quality
	var fps_width:=roundf(body.size.x*.31)
	_choices("effects_quality","特效细节",153,["标准","精简"],["standard","reduced"],fps_width+24.)
	_switcher("show_fps","显示帧率",body.size.x-fps_width,153.,fps_width)
	rule(0,187,body.size.x,Color("80aaa42b"))
	var toggles := [
		["fullscreen","全屏"],["auto_frame_pacing","自动降低显示延迟"],["atmosphere",Phrases.WEATHER],
		["show_damage","伤害飘字"],["show_healthbars","血条常显"],["show_cooldown","冷却倒计时"],
		["show_command_queue","指令队列"],["show_target_lines","攻击目标线"],
		["show_range_rings","攻击范围圈"],["show_control_help","战场快捷键提示"]
	]
	if not DesktopHost.windows:toggles.remove_at(1) # Windows swap-chain pacing only.
	var width := body.size.x*.5-17.
	for i in toggles.size():
		var help:=""
		match toggles[i][0]:
			"atmosphere":help=Phrases.WEATHER_HELP
			"auto_frame_pacing":help="菜单或战斗因垂直同步持续卡顿时临时关闭同步，可能出现画面撕裂"
		_switcher(toggles[i][0],toggles[i][1],5+(i%2)*(width+29.),191+floorf(i/2.)*29.,width,help)
	button("Advanced","高级画面",Rect2(body.size.x-413,PANEL_H-33.,200,30),_advanced)

func _advanced() -> void:
	GraphicsOptions.open(self,at("Advanced"))

func _camera() -> void:
	_switcher("edge_scroll","边缘滚屏",5,118,body.size.x-5.)
	_range("cam_speed","镜头速度",168,.3,2.5,.1)
	_range("zoom_sens","缩放灵敏度",218,.3,2.5,.1)
	_switcher("camera_shake","镜头震动",5,268,body.size.x-5.,"关闭镜头震动，保留武器碰撞、受击动作和声音。")

func _keys() -> void:
	label("选中指令后按下新键，重复键将对调。按 Esc 取消。",Rect2(4,76,body.size.x-178,25),14,QUIET)
	button("ResetKeys","恢复默认",Rect2(body.size.x-163,76,163,25),_reset_keys,"flat",false,"",null,14)
	var keys := defaults.keys()
	var cell := floorf((body.size.x+21.)/3.)
	for i in keys.size():
		var key: String = keys[i]
		var x := (i%3)*cell
		var y := 108+floori(i/3.)*28
		var caption := label(KEYS.get(key,key),Rect2(x+4,y,cell-116,22),14,PAPER)
		caption.tooltip_text = caption.text
		caption.mouse_filter = MOUSE_FILTER_PASS
		button("Key_"+key,OS.get_keycode_string(int(settings.keybinds[key])),Rect2(x+cell-108,y,87,22),_capture.bind(key),"tab",false,"",null,14)

func _reset_keys() -> void:
	settings.keybinds = defaults.duplicate(true)
	refresh("ResetKeys")

func _capture(key: String) -> void:
	if capture!="":
		var prev: Button = at("Key_"+capture)
		prev.text = OS.get_keycode_string(int(settings.keybinds[capture]))
		choose("Key_"+capture,false)
	capture = key
	at("Key_"+key).text = words("请按键…")
	choose("Key_"+key,true)

func handle_key(event: InputEventKey) -> bool:
	if has_node("AdvancedGraphics"):
		return event.keycode == KEY_ESCAPE or (event.ctrl_pressed and event.keycode == KEY_TAB)
	if capture=="":
		if event.ctrl_pressed and event.keycode==KEY_TAB:
			_switch(posmod(tab+(-1 if event.shift_pressed else 1),TABS.size()))
			return true
		return false
	var code := event.keycode
	if code==KEY_ESCAPE:
		refresh("Key_"+capture)
		return true
	var store := get_node_or_null("/root/Settings")
	if code==KEY_NONE or (store and not store.can_bind_key(code)) or event.ctrl_pressed or event.alt_pressed or event.meta_pressed or event.shift_pressed:
		home.notice("该键已保留，请按其他单键。")
		return true
	var previous: int = settings.keybinds[capture]
	for action in defaults:
		if int(settings.keybinds[action])==code and action!=capture:
			settings.keybinds[action] = previous
			break
	settings.keybinds[capture] = int(code)
	home.info.hide()
	refresh("Key_"+capture)
	if code==KEY_F9:
		home.notice("F9 已改作战斗命令。读快速档请打开暂停菜单的「战局存读」。")
	return true

func _language() -> void:
	var languages: Array = locale.available_languages() if locale else [{"id":"zh_CN","label":"简体中文"}]
	var w := (body.size.x-14.)*.5
	for i in languages.size():
		var row: Dictionary = languages[i]
		var x := (i%2)*(w+14.)
		var y := 99+floori(i/2.)*46
		button("Lang_"+row.id,row.label,Rect2(x,y,w,36),_language_selected.bind(row.id),"tab",row.id==(locale.locale if locale else "zh_CN"),"",null,16)

func _language_selected(id: String) -> void:
	if locale and locale.set_language(id):
		refresh("Lang_"+id)

func back() -> bool:
	if capture!="":
		refresh("Key_"+capture)
		return true
	home.apply_settings()
	return false
