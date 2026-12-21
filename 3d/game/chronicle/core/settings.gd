extends Node
## 全局设置（Autoload: Settings）。音频/游戏速度/画面/镜头/显示等偏好，
## 持久化到 user://chronicle_preferences.cfg。须排在 Sfx/Music 之前加载——开机先建好音频总线。

const PATH := "user://chronicle_preferences.cfg"
signal keybinds_changed
signal settings_applied
const DEFAULT_KEYBINDS := {
	"amove": KEY_A, "stop": KEY_S, "hold": KEY_H, "patrol": KEY_P,
	"stance": KEY_G, "auto": KEY_T,
	"command_0": KEY_Q, "command_1": KEY_W, "command_2": KEY_E, "command_3": KEY_R,
	"item_0": KEY_Z, "item_1": KEY_X, "item_2": KEY_C,
	"item_3": KEY_V, "item_4": KEY_B, "item_5": KEY_N,
	"alert": KEY_SPACE, "subgroup": KEY_TAB,
	"idle_worker": KEY_PERIOD, "demolish": KEY_DELETE,
	"move": KEY_M, "follow": KEY_F, "base": KEY_HOME,
}
var bgm := 0.8
var sfx := 0.9
var muted := false
# —— 游戏 ——
var game_speed := 1.0       # 战斗节奏倍率：0.5 慢 / 1.0 正常 / 1.5 快
var atmosphere := true      # 日照、雨雾与昼夜变化，不影响战斗判定
# 菜单里的手动驻守偏好不随自动指挥、战中接管或读档改变。
var manual_micro_level := 0
var auto_micro_level := 2   # 英雄托管档位：0 无托管(去掉T/触屏按钮、全部取消) / 1 弱托管(只守附近~15格) / 2 强托管(全图) / 3 全托管(彻底挂机，仅驻守战AI友好模式下可用)
var formation_mode := "loose" # 群体行军：loose 保持相对站位 / box 方阵 / line 横列
var keybinds: Dictionary = DEFAULT_KEYBINDS.duplicate()
# —— 镜头 ——
var edge_scroll := true     # 屏幕边缘滚屏
var cam_speed := 1.0        # 镜头平移速度倍率
var quick_amove := false     # PC 攻移热键直接对鼠标所在处下令，面板按钮仍可预瞄。
var hold_to_move := false     # PC 空地右键按住后，拖动可调整这一队的落点。
var cast_on_release := false   # PC 英雄指向技能。仅从键盘开始的瞄准响应松键。
var zoom_sens := 1.0        # 缩放灵敏度
# —— 显示 ——
var effects_quality := "standard" # 装饰细节：standard / reduced；不改变技能与战斗逻辑
var auto_frame_pacing := true
var startup_display_sample: RefCounted
var show_damage := true      # 伤害飘字
var show_healthbars := true  # 血条常显
var show_cooldown := true    # 技能冷却倒计时数字
var show_command_queue := true # 选中单位的当前路径/Shift队列
var show_target_lines := true  # 选中单位攻击目标线
var show_range_rings := true   # 活动单位/建筑的攻击范围圈
var show_control_help := false # 战斗右下角操作提示；默认关闭，需要时从信息抽屉开启


func _ready() -> void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	_load()
	if not OS.has_feature("mobile") and DisplayServer.get_name()!="headless":
		get_window().size_changed.connect(_resize_pc_scene,CONNECT_DEFERRED)
	observe_menu_display()
	apply_audio()


func observe_menu_display() -> void:
	if DisplayServer.get_name() != "Windows": return
	if not auto_frame_pacing:
		if startup_display_sample: startup_display_sample.release()
		startup_display_sample = null
		return
	if not startup_display_sample:
		startup_display_sample = preload("res://chronicle/core/battle_frame_pacing.gd").new()
	startup_display_sample.observe_startup(get_window())


func _exit_tree() -> void:
	if startup_display_sample != null: startup_display_sample.release()


## 应用音量：音乐/音效各自播放器的音量乘子 + Master 静音。
## 不再运行时建子总线（部分安卓音频驱动在战斗音乐+密集音效同时走自建总线时会崩溃）。
func apply_audio() -> void:
	Music.set_user_vol(bgm, muted)
	Sfx.set_master_muted(muted)
	Sfx.user_vol = sfx
	AudioServer.set_bus_mute(0, muted)   # Master 静音 = 全静音


func set_bgm(v: float) -> void:
	bgm = v
	apply_audio()


func set_sfx(v: float) -> void:
	sfx = v
	apply_audio()


func set_muted(on: bool) -> void:
	muted = on
	apply_audio()


func save() -> void:
	if _settings_config().save(PATH) != OK:
		return
func _settings_config() -> ConfigFile:
	var c := ConfigFile.new()
	c.set_value("audio", "bgm", bgm)
	c.set_value("audio", "sfx", sfx)
	c.set_value("audio", "muted", muted)
	c.set_value("game", "speed", game_speed)
	c.set_value("game", "atmosphere", atmosphere)
	c.set_value("game", "auto_micro", manual_micro_level)
	c.set_value("game", "formation", formation_mode)
	for action in DEFAULT_KEYBINDS:
		c.set_value("keys", action, int(keybinds.get(action, DEFAULT_KEYBINDS[action])))
	c.set_value("cam", "edge", edge_scroll)
	c.set_value("cam", "speed", cam_speed)
	c.set_value("cam", "zoom", zoom_sens)
	c.set_value("control", "cast_on_release", cast_on_release)
	c.set_value("control", "hold_to_move", hold_to_move)
	c.set_value("control", "quick_amove", quick_amove)
	c.set_value("show", "effects_quality", effects_quality)
	c.set_value("show", "auto_frame_pacing", auto_frame_pacing)
	c.set_value("show", "damage", show_damage)
	c.set_value("show", "hpbar", show_healthbars)
	c.set_value("show", "cooldown", show_cooldown)
	c.set_value("show", "command_queue", show_command_queue)
	c.set_value("show", "target_lines", show_target_lines)
	c.set_value("show", "range_rings", show_range_rings)
	c.set_value("show", "control_help", show_control_help)
	for key in graphics:c.set_value("render",key,graphics[key])
	c.set_value("render","quality",quality)
	c.set_value("render","fullscreen",fullscreen)
	if not OS.has_feature("mobile"):
		c.set_value("render","pc_height",pc_height)
		if pc_window!=Vector2i.ZERO:c.set_value("render","pc_window",pc_window)
	return c


func _load() -> void:
	var c := ConfigFile.new()
	if c.load(PATH) != OK:
		return
	_load_config(c)
	var values:={}
	for key in RenderProfile.DEFAULTS:
		values[key]=c.get_value("render",key,RenderProfile.DEFAULTS[key])
	graphics=RenderProfile.clean(values)
	quality=clampi(int(c.get_value("render","quality",1)),0,2)
	fullscreen=bool(c.get_value("render","fullscreen",false))
	pc_height=RenderProfile.clean_height(c.get_value("render","pc_height",0))
	if OS.has_feature("windows"):pc_window=DesktopWindow.clean(c.get_value("render","pc_window",Vector2i.ZERO))


func _load_config(c: ConfigFile) -> void:
	bgm = float(c.get_value("audio", "bgm", bgm))
	sfx = float(c.get_value("audio", "sfx", sfx))
	muted = bool(c.get_value("audio", "muted", muted))
	game_speed = float(c.get_value("game", "speed", game_speed))
	if game_speed < 1.0:
		game_speed = 1.0   # 旧档「慢=0.8」迁移到新档位最低速 1.0（新：慢1.0/中1.2/快1.5）
	atmosphere = bool(c.get_value("game", "atmosphere", atmosphere))
	var saved_mode := int(c.get_value("game", "auto_micro", 0))
	manual_micro_level = saved_mode if saved_mode in [0, 1, 2] else 0
	auto_micro_level = manual_micro_level
	formation_mode = String(c.get_value("game", "formation", formation_mode))
	if formation_mode not in ["loose", "box", "line"]:
		formation_mode = "loose"
	_load_keybinds(c)
	edge_scroll = bool(c.get_value("cam", "edge", edge_scroll))
	cam_speed = float(c.get_value("cam", "speed", cam_speed))
	zoom_sens = float(c.get_value("cam", "zoom", zoom_sens))
	var release: Variant = c.get_value("control", "cast_on_release", false)
	cast_on_release = release is bool and release
	var steer: Variant = c.get_value("control", "hold_to_move", false)
	hold_to_move = steer is bool and steer
	var fast: Variant = c.get_value("control", "quick_amove", false)
	quick_amove = fast is bool and fast
	var saved_effects: Variant = c.get_value("show", "effects_quality", "standard")
	auto_frame_pacing = bool(c.get_value("show", "auto_frame_pacing", true))
	effects_quality = saved_effects if saved_effects is String and saved_effects in ["standard", "reduced"] else "standard"
	show_damage = bool(c.get_value("show", "damage", show_damage))
	show_healthbars = bool(c.get_value("show", "hpbar", show_healthbars))
	show_cooldown = bool(c.get_value("show", "cooldown", show_cooldown))
	show_command_queue = bool(c.get_value("show", "command_queue", show_command_queue))
	show_target_lines = bool(c.get_value("show", "target_lines", show_target_lines))
	show_range_rings = bool(c.get_value("show", "range_rings", show_range_rings))
	show_control_help = bool(c.get_value("show", "control_help", show_control_help))


func _load_keybinds(c: ConfigFile) -> void:
	# 旧全军/F2 绑定不再导入；其他动作曾换到 F2 时恢复默认。
	# 恢复键可能仍被交换链中的另一动作占用，沿冲突链恢复，保留无关自定义。
	keybinds = DEFAULT_KEYBINDS.duplicate()
	var restore: Array[String] = []
	var used := {}
	var requested := {}
	for action in DEFAULT_KEYBINDS:
		requested[int(c.get_value("keys", action, DEFAULT_KEYBINDS[action]))] = true
	for action in DEFAULT_KEYBINDS:
		var key := int(c.get_value("keys", action, DEFAULT_KEYBINDS[action]))
		if not can_bind_key(key):
			restore.append(action)
			key = DEFAULT_KEYBINDS[action]
		# 旧配置可能已用 M / F / Home。只借用原绑定空出的键，不能抢走后续动作的自定义键。
		if action in ["move", "follow", "base"] and used.has(key) and key == DEFAULT_KEYBINDS[action]:
			for fallback in DEFAULT_KEYBINDS.values():
				if not requested.has(fallback) and not used.has(fallback):
					key = fallback
					break
		keybinds[action] = key
		if used.has(key):
			restore.append(action)
		used[key] = true
	var restored := {}
	while not restore.is_empty():
		var action: String = restore.pop_front()
		if restored.has(action): continue
		restored[action] = true
		var key: int = DEFAULT_KEYBINDS[action]
		keybinds[action] = key
		for other in DEFAULT_KEYBINDS:
			if other != action and int(keybinds[other]) == key:
				restore.append(other)


func key_for(action: String) -> int:
	return int(keybinds.get(action, DEFAULT_KEYBINDS.get(action, KEY_NONE)))


func key_matches(event: InputEventKey, action: String) -> bool:
	return event.keycode != KEY_NONE and event.keycode == key_for(action)


func key_label(action: String) -> String:
	return OS.get_keycode_string(key_for(action))


## 兵种切换的译文自带 Ctrl+ 前缀。S 改作切人后，Ctrl+S 仍由快速存档接收。
static func type_key_after_ctrl(code: int) -> String:
	return ("Alt+" if code == KEY_S else "") + OS.get_keycode_string(code)


func next_type_key_label() -> String:
	return type_key_after_ctrl(key_for("subgroup"))


func keycap_label(action:String) -> String:
	match key_for(action):
		KEY_COMMA:return ","
		KEY_PERIOD:return "."
		KEY_SLASH:return "/"
		KEY_SEMICOLON:return ";"
		KEY_BACKSPACE:return Localize.text("退格") if Localize.locale.begins_with("zh") else "BS"
		KEY_SPACE:return Localize.text("空格") if Localize.locale.begins_with("zh") else "Spc"
		KEY_DELETE:return "Del"
		KEY_INSERT:return "Ins"
		KEY_PAGEUP:return "PgUp"
		KEY_PAGEDOWN:return "PgDn"
		KEY_BRACKETLEFT:return "["
		KEY_BRACKETRIGHT:return "]"
		KEY_BACKSLASH:return "\\"
	return key_label(action)


func command_key_labels() -> Array:
	return [key_label("command_0"), key_label("command_1"), key_label("command_2"), key_label("command_3")]


func item_key_labels() -> Array:
	return [key_label("item_0"), key_label("item_1"), key_label("item_2"),
		key_label("item_3"), key_label("item_4"), key_label("item_5")]


func item_slot_for_event(event: InputEventKey) -> int:
	for i in range(6):
		if key_matches(event, "item_%d" % i):
			return i
	return -1


func can_bind_key(key: int) -> bool:
	# F11 is handled before battle input. F9 deliberately yields to a custom binding.
	if key == KEY_F11:
		return false
	if key == KEY_NONE or key == KEY_ESCAPE or key in [KEY_CTRL, KEY_SHIFT, KEY_ALT, KEY_META]:
		return false
	if (key >= KEY_0 and key <= KEY_9) or (key >= KEY_KP_0 and key <= KEY_KP_9):
		return false   # 数字键固定留给编队
	if key in [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_EQUAL, KEY_MINUS, KEY_KP_ADD, KEY_KP_SUBTRACT]:
		return false   # 镜头移动/缩放保留键
	if key >= KEY_F1 and key <= KEY_F8:
		return false   # F1-F8 固定留给英雄；带修饰键的 F1-F4 留给镜头位置
	return true


## 绑定到已占用按键时交换两项，保证所有核心命令始终可达。
func rebind_key(action: String, key: int) -> bool:
	if not DEFAULT_KEYBINDS.has(action) or not can_bind_key(key):
		return false
	var old := key_for(action)
	for other in DEFAULT_KEYBINDS:
		if other != action and key_for(other) == key:
			keybinds[other] = old
			break
	keybinds[action] = key
	keybinds_changed.emit()
	return true


func reset_keybinds() -> void:
	keybinds = DEFAULT_KEYBINDS.duplicate()
	keybinds_changed.emit()

const RenderProfile=preload("res://scripts/render_profile.gd")
var graphics:=RenderProfile.DEFAULTS.duplicate()

const DesktopWindow=preload("res://chronicle/core/desktop_window.gd")
var pc_window:=Vector2i.ZERO
signal pc_window_changed

# A saved size applies to the normal launch only. Ignore an explicit engine
# size or an unsuitable display. Never substitute a smaller saved option.
func restore_pc_window()->void:
	if pc_window==Vector2i.ZERO or DisplayServer.get_name()!="Windows":return
	var win:=get_window()
	if win.mode!=Window.MODE_WINDOWED:return
	var project_size:=Vector2i(ProjectSettings.get_setting("display/window/size/window_width_override",0),
		ProjectSettings.get_setting("display/window/size/window_height_override",0))
	if win.size!=project_size:return
	DesktopWindow.apply(win,pc_window)

func select_pc_window(pixels:Vector2i)->bool:
	if DisplayServer.get_name()!="Windows" or preload("res://scripts/touch_shell.gd").enabled():return false
	if not DesktopWindow.apply(get_window(),pixels):return false
	pc_window=pixels
	fullscreen=false
	save()
	pc_window_changed.emit()
	return true

var pc_height:=0
signal pc_resolution_changed

func _resize_pc_scene(force:=false)->void:
	if (pc_height==0 and not force) or preload("res://scripts/touch_shell.gd").enabled():return
	var win:=get_window()
	if not win or win.size.y<1 or win.mode==Window.MODE_MINIMIZED:return
	var aa:=int(graphics.aa) if RenderingServer.get_current_rendering_method()=="forward_plus" else 0
	var scale:=RenderProfile.pc_scale(win.size,pc_height,aa)
	if not is_equal_approx(win.scaling_3d_scale,scale):win.scaling_3d_scale=scale

func set_pc_height(height:int)->void:
	set_graphics(graphics,height)

func set_graphics(values:Dictionary,height:int=pc_height)->void:
	var next:=RenderProfile.clean(values)
	var requested:=RenderProfile.clean_height(height)
	var resize:=pc_height!=requested
	var repaint:=graphics!=next
	if not resize and not repaint:return
	graphics=next
	pc_height=requested
	save()
	if resize:_resize_pc_scene(true)
	if repaint:settings_applied.emit()
	if resize or repaint:pc_resolution_changed.emit()

var quality:=1
var fullscreen:=false
const OPTIONS:=["quality","fullscreen","bgm","sfx","muted","game_speed","atmosphere","auto_micro_level","formation_mode","keybinds","cast_on_release","hold_to_move","quick_amove","edge_scroll","cam_speed","zoom_sens","effects_quality","auto_frame_pacing","show_damage","show_healthbars","show_cooldown","show_command_queue","show_target_lines","show_range_rings","show_control_help"]
func options()->Dictionary:
	var data:={}
	for k in OPTIONS:data[k]=get(k)
	data.auto_micro_level=manual_micro_level
	return data.duplicate(true)

func update(values:Dictionary)->void:
	for k in OPTIONS:
		if not values.has(k):continue
		if k=="keybinds" and values[k] is Dictionary:
			for action in DEFAULT_KEYBINDS:
				keybinds[action]=int(values[k].get(action,DEFAULT_KEYBINDS[action]))
		elif typeof(get(k))==typeof(values[k]):set(k,values[k])
		elif get(k) is float and values[k] is int:set(k,float(values[k]))
		elif get(k) is int and values[k] is float:set(k,int(values[k]))
	if values.has("auto_micro_level"):
		manual_micro_level=clampi(auto_micro_level,0,2)
		auto_micro_level=manual_micro_level
	quality=clampi(quality,0,2)
	game_speed=clampf(game_speed,.1,1.5)
	if DisplayServer.get_name()!="headless":
		set_fullscreen(fullscreen)
	apply_audio()
	keybinds_changed.emit()
	settings_applied.emit()
	save()

func is_fullscreen()->bool:
	return DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN,DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]
func set_fullscreen(on:bool)->void:
	if OS.has_feature("android"):return
	fullscreen=on
	if is_fullscreen()!=on:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)
		pc_window_changed.emit()

func toggle_fullscreen()->void:
	set_fullscreen(not is_fullscreen())
	save()

func _input(event:InputEvent)->void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_F11 or event.alt_pressed and event.keycode==KEY_ENTER:
			toggle_fullscreen()
			get_viewport().set_input_as_handled()

## Scale decoration only. Timings, meshes used for targeting, player commands,
## status markers and the deterministic simulation use the same event stream.
func decoration_density()->float:
	return .42 if effects_quality=="reduced" else 1.
