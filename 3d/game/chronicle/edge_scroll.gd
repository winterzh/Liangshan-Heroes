extends RefCounted
## 以桌面和客户区共用的像素坐标计算方向。只读鼠标，不捕获、不回拨，
## 也不依赖鼠标离开窗口后可能停留在最后一帧的视口坐标。
const BAND := 22.
const MIN_PIXELS := 14.
const MAX_PIXELS := 44.
var _client := Rect2()
var _canvas := Vector2.ZERO
var _previous := Vector2.INF
var _motion := false
var _active := false

func reset() -> void:
	_previous = Vector2.INF
	_motion = false
	_active = false

func motion(event: InputEventMouseMotion, canvas: Rect2) -> void:
	if event.device == InputEvent.DEVICE_ID_EMULATION or event.relative.is_zero_approx():
		return
	if canvas.has_point(event.position):
		_motion = true

static func thickness(client: Vector2, canvas: Vector2) -> float:
	var scale := minf(client.x / maxf(1.,canvas.x),client.y / maxf(1.,canvas.y))
	return minf(minf(client.x,client.y)*.2,clampf(BAND*scale,MIN_PIXELS,MAX_PIXELS))

static func interactive(control: Control) -> bool:
	# 普通面板、容器和标签可以占满整个底边。按钮、地图、军情时间线和
	# 滚动容器仍享有优先权。滚轮事件完全交给原 HUD 和 _unhandled_input。
	while is_instance_valid(control):
		if control is BaseButton or control is Range or control is ScrollContainer \
				or control is LineEdit or control is TextEdit or control is Tree or control is ItemList:
			return true
		if control.get_script() and control.has_method("_gui_input"):
			return true
		control = control.get_parent_control()
	return false

func direction(global: Vector2, client: Rect2, canvas: Vector2, hover: Control = null) -> Vector2:
	if not global.is_finite() or not client.has_area() or canvas.x <= 0. or canvas.y <= 0.:
		reset()
		return Vector2.ZERO
	if _client != client or _canvas != canvas:
		# 移动窗口、切换全屏或跨屏改变 DPI 时，不能把窗口移动当作鼠标移动。
		if _client.has_area():
			reset()
		_client = client
		_canvas = canvas
	var inside := client.has_point(global)
	# 开局或重获焦点时，指针可能还停在另一个显示器。只有从客户区开始
	# 的真实移动才可持续卷屏，允许一个采样步直接越过整段热区。
	if _motion or (_previous.is_finite() and global != _previous and (inside or client.has_point(_previous))):
		_active = true
	_motion = false
	_previous = global
	if not _active:
		return Vector2.ZERO
	var p := global - client.position
	var band := thickness(client.size,canvas)
	var v := Vector2.ZERO
	if p.x < band:v.x = -1.
	elif p.x >= client.size.x-band:v.x = 1.
	if p.y < band:v.y = -1.
	elif p.y >= client.size.y-band:v.y = 1.
	if v == Vector2.ZERO:
		return v
	# 出窗后 Godot 有时仍保留上个悬停控件，此时不能让陈旧控件挡住卷屏。
	if inside and interactive(hover):
		return Vector2.ZERO
	return v

# 保留命中带的开关含义。内侧用于小幅修正，推到窗沿或越界立即全速。
# 两个轴独立取值，经过内角时不会从平移突然跳到 45° 斜移。
func velocity(global: Vector2, client: Rect2, canvas: Vector2, hover: Control = null) -> Vector2:
	var axis:=direction(global,client,canvas,hover)
	if axis==Vector2.ZERO:return axis
	var span:=thickness(client.size,canvas)
	var p:=global-client.position
	var depth:=Vector2(minf(p.x,client.size.x-p.x),minf(p.y,client.size.y-p.y))
	var x:=lerpf(.18,1.,smoothstep(.0,.76,1.-depth.x/span))
	var y:=lerpf(.18,1.,smoothstep(.0,.76,1.-depth.y/span))
	return (axis*Vector2(x,y)).limit_length(1.)

func poll(window: Window, viewport: Viewport) -> Vector2:
	var canvas := viewport.get_visible_rect()
	var hovered := viewport.gui_get_hovered_control()
	if DisplayServer.get_name() == "Windows":
		var id := window.get_window_id()
		var origin := Vector2(DisplayServer.window_get_position(id))
		var size := Vector2(DisplayServer.window_get_size(id))
		return velocity(Vector2(DisplayServer.mouse_get_position()),Rect2(origin,size),canvas.size,hovered)
	return velocity(viewport.get_mouse_position(),canvas,canvas.size,hovered)
