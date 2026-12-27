extends Control
## 只读当前头像的状态。独立于底栏容器，增减状态不会挤动头像、生命条和命令卡。

const Readout = preload("res://chronicle/interface/status_readout84.gd")
const StatusArt = preload("res://chronicle/interface/status_art89.gd")
const JADE := Color("75dcaf")
const VERMILION := Color("fa856d")
const VARIABLE := Color("f1be66")
const EDGE := Color("071517")
const TRACK := Color("334140")
const ARC_STEPS := 160.0
const PAD := 2.
const GAP := 6.
const CONTROL := {"stun":true, "taunt":true, "hex":true, "silence":true, "root":true, "disarm":true}
const SAMPLE_STEP := 1.0 / 30.0
const TOUCH_TIP_MS := 4000

var _hud
var _subject := 0
var _rows: Array[Dictionary] = []
var _sample_in := 0.
var _paint_key := []
var _legacy_spans := {}
var _side := 34.
var _first := 0
var _capacity := 0
var _count := 0
var _chosen: Control
var _tip_id := ""
var _tip_key := []
var _tip_until := 0
var _pointer := Vector2.INF
var _last_press := 0
var _last_touch := false


func _ready() -> void:
	name = "PortraitStates"
	StatusArt.prepare()
	_hud = get_parent()
	hide()
	set_process_input(false)
	focus_mode = FOCUS_NONE
	mouse_filter = MOUSE_FILTER_STOP
	mouse_force_pass_scroll_events = false
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_exited.connect(func():
		if _tip_until == 0: dismiss())


func dismiss() -> void:
	if _tip_id.is_empty():
		return
	_hud.hide_skill_tip(self)
	_tip_id = ""
	_tip_key.clear()
	_tip_until = 0
	set_process_input(false)
	queue_redraw()


func _input(event: InputEvent) -> void:
	# 手指离开后仍留出阅读时间。点其他位置只收起提示，不吞掉下一条命令。
	if (event is InputEventScreenTouch or event is InputEventMouseButton) and event.pressed:
		if not get_global_rect().has_point(event.position):
			dismiss()


func _visible_actor(actor: SagaUnit) -> SagaUnit:
	if actor == null and is_instance_valid(_hud.battle) and is_instance_valid(_hud.battle._inspect_unit):
		actor = _hud.battle._inspect_unit
	if is_instance_valid(actor) and (_hud._bottom_collapsed or not _hud._bottom_panel.is_visible_in_tree()
			or _hud._pause_root.visible or _hud._end_root.visible or _hud._intro_root.visible):
		return null
	return actor


func _read_rows(actor: SagaUnit) -> Array[Dictionary]:
	return Readout.rows(actor)


func _time_label(_row: Dictionary) -> String:
	return ""


func sync(actor: SagaUnit, delta := 0.) -> void:
	actor = _visible_actor(actor)
	var key := actor.get_instance_id() if is_instance_valid(actor) and actor.hp > 0. else 0
	if _subject != key:
		dismiss()
		_subject = key
		_chosen = null
		_first = 0
		_sample_in = 0.
		_paint_key.clear()
		_legacy_spans.clear()
		_rows.clear()
		if not key:
			_count = 0
			hide()
	if not key:
		return
	# 单位切换立即读取，持续时间只来自战斗逻辑。常驻状态不必逐帧重画。
	_sample_in -= delta
	var sampled := _sample_in <= 0.
	if sampled:
		_rows = _keep_places(_read_rows(actor))
		_sample_in = 0.10
		for row in _rows:
			if row.seconds <= 0.0:
				continue
			_sample_in = SAMPLE_STEP
			# 旧档的个别计时器没有记录初始值，保留首次看到的剩余时长。
			if row.span <= 0.0:
				var legacy_key := String(row.id) + "/" + String(row.skill)
				row.span = maxf(row.seconds, float(_legacy_spans.get(legacy_key, 0.0)))
				_legacy_spans[legacy_key] = row.span
	if _rows.is_empty():
		if visible:
			dismiss()
			_first = 0
			_count = 0
			_legacy_spans.clear()
			_paint_key.clear()
			hide()
		return
	var before := get_global_rect()
	_place(actor)
	var moved := before != get_global_rect()
	if sampled or moved or not visible:
		show()
		var stamp := [_first, _side, _rows.size(), _count]
		for i in range(_first, _first + _count):
			var row := _rows[i]
			stamp.append_array([row.id, row.kind, row.positive, row.skill, row.stacks, roundi(_fraction(row) * ARC_STEPS), _time_label(row)])
		if stamp != _paint_key:
			_paint_key = stamp
			queue_redraw()
	if not _tip_id.is_empty():
		if _hud._tip_owner != self or (_tip_until > 0 and Time.get_ticks_msec() >= _tip_until):
			dismiss()
		elif sampled or moved:
			_refresh_tip()


# 状态清单按来源归类。战斗中若短暂的沉默排在酒效前面，会挤走正在读的图标。
# 能留下的图标沿用原格，后来者填空或排到末尾。每次都使用新行的数值和时间。
func _keep_places(fresh: Array[Dictionary]) -> Array[Dictionary]:
	var shared := mini(_rows.size(), fresh.size())
	var start := 0
	while start < shared and _rows[start].id == fresh[start].id:
		start += 1
	if start == shared:
		return fresh
	var by_id := {}
	for i in range(start, fresh.size()):
		by_id[fresh[i].id] = i
	var ordered := fresh.duplicate()
	var vacancies := PackedInt32Array()
	for i in range(start, fresh.size()):
		if i < shared and by_id.has(_rows[i].id):
			ordered[i] = fresh[by_id[_rows[i].id]]
			by_id.erase(_rows[i].id)
		else:
			vacancies.append(i)
	var empty := 0
	for i in range(start, fresh.size()):
		if by_id.has(fresh[i].id):
			ordered[vacancies[empty]] = fresh[i]
			empty += 1
	return ordered


func _place(actor: SagaUnit) -> void:
	var touch: bool = _hud.touch_ui
	_side = 49. if touch else 38.
	var x: float = _hud._port_holder.get_global_rect().get_center().x
	if _hud._roster.visible:
		# 单位多时只在换人或重建队列时查一次。横向跟随当前金框，纵向始终留在整排血条外。
		if not is_instance_valid(_chosen) or _chosen.is_queued_for_deletion():
			_chosen = null
			for icon in _hud._sel_grid.get_children():
				if not icon.is_queued_for_deletion() and icon.unit == actor:
					_chosen = icon
					break
		x = (_chosen if _chosen else _hud._roster).get_global_rect().get_center().x
	var safe: Vector4 = _hud._logical_safe_insets()
	var bottom: float = _hud.command_panel_top() - .5
	if touch and _hud._touch_groups.visible:
		bottom = minf(bottom, _hud._touch_groups.get_global_rect().position.y - GAP)
	var left := maxf(safe.x + GAP, _hud.minimap.get_global_rect().end.x + GAP)
	var right := get_viewport_rect().size.x - safe.z - GAP
	var h := _side + 2. * PAD
	# 编队按钮和自动镜头比头像更靠上，出击键与短命令提示居中。
	for node in [_hud._autocam_btn, _hud._hero_bar, _hud._order_hint, _hud._eject_float,
			_hud.start_btn, _hud._skill_rail, _hud._inventory_popup, _hud._info_panel]:
		if not is_instance_valid(node) or not node.is_visible_in_tree():
			continue
		var rect: Rect2 = node.get_global_rect()
		if rect.position.y >= bottom or rect.end.y <= bottom - h:
			continue
		if node == _hud._autocam_btn or node == _hud._hero_bar:
			left = maxf(left, rect.end.x + GAP)
		elif rect.position.x - GAP - left >= 2. * (_side + PAD):
			right = minf(right, rect.position.x - GAP)
		else:
			bottom = minf(bottom, rect.position.y - GAP)
	# PC 和大部分平板横屏能容下十余个效果。只在真正放不下时留出翻页键。
	# 用完整一行限制起点，最后一页可缩短点击区，翻页本身始终留在同一位置。
	_arrange(x, left, right, bottom, safe.y + GAP, h)


func _arrange(x: float, left: float, right: float, bottom: float, top: float, h: float) -> void:
	var cap := clampi(floori((right - left - 2. * PAD) / _side), 2, 16)
	var paged := _rows.size() > cap
	_capacity = cap - 1 if paged else cap
	_first = floori(float(mini(_first,_rows.size()-1))/_capacity)*_capacity if paged else 0
	_count = mini(_capacity, _rows.size() - _first)
	var width := _side * mini(cap, _rows.size()) + 2. * PAD
	size = Vector2(_side*(_count+int(paged))+2.*PAD, h)
	var anchor := x - _side * (.5+float(paged)) - PAD
	var origin := clampf(anchor, left, maxf(left, right - width))
	position = Vector2(origin, maxf(top, bottom - h)).round()


func _cell(slot: int) -> Rect2:
	var index := slot
	if _rows.size()>_capacity:
		index = 0 if slot==_count else slot+1
	return Rect2(PAD + index * _side, PAD, _side, _side)


func _page(step: int) -> void:
	if _rows.size() <= _capacity:
		return
	dismiss()
	var pages := ceili(float(_rows.size())/_capacity)
	_first = posmod(floori(float(_first)/_capacity)+step,pages)*_capacity
	_count = mini(_capacity, _rows.size()-_first)
	size.x = (_count+1)*_side+2.*PAD
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouse or event is InputEventScreenTouch or event is InputEventScreenDrag):
		return
	accept_event()
	if event is InputEventScreenDrag or _rows.is_empty():
		return
	_pointer = global_position + event.position
	var slot := floori((event.position.x - PAD) / _side)
	if _rows.size()>_capacity:
		slot = _count if slot==0 else (slot-1 if slot<=_count else -1)
	if event is InputEventMouseMotion:
		if not _hud.touch_ui:
			_inspect(slot, false)
		return
	if not event.pressed:
		return
	if event is InputEventMouseButton and event.button_index != MOUSE_BUTTON_LEFT:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_page(1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1)
		return
	var touch := event is InputEventScreenTouch
	# Android 可能在同一次按压先后送达触屏和模拟鼠标事件，不要一次翻两页。
	if _hud.touch_ui and (touch or event.device == InputEvent.DEVICE_ID_EMULATION):
		var now := Time.get_ticks_msec()
		if _last_press and _last_touch != touch and now - _last_press < 80:
			return
		_last_press = now
		_last_touch = touch
	if slot == _count and _rows.size() > _capacity:
		_page(1)
	else:
		_inspect(slot, _hud.touch_ui or touch)


func _inspect(slot: int, pinned: bool) -> void:
	if slot < 0 or slot >= _count:
		dismiss()
		return
	var row := _rows[_first + slot]
	_tip_until = Time.get_ticks_msec() + TOUCH_TIP_MS if pinned else 0
	set_process_input(pinned)
	if _tip_id != row.id:
		_tip_id = row.id
		queue_redraw()
		_refresh_tip()


func _refresh_tip() -> void:
	for i in _count:
		var row := _rows[_first + i]
		if row.id != _tip_id:
			continue
		var anchor := _cell(i)
		anchor.position += global_position
		if _tip_until == 0 and not anchor.has_point(_pointer):
			break
		var foot := Readout.timing(row)
		var stamp := [anchor, row.id, row.skill, row.positive, row.title, row.detail, foot]
		if stamp != _tip_key:
			_tip_key = stamp
			_hud.show_skill_tip(self, anchor, row.title, row.detail, foot,
				VARIABLE if row.id == "wu_wine" else (UITheme.JADE if row.positive else UITheme.DANGER), _texture(row))
		return
	dismiss()


func _texture(row: Dictionary) -> Texture2D:
	return StatusArt.icon(row)


# 读逻辑时钟。暂停、慢速、刷新、切换头像和恢复战局都不会让外圈自行走动。
static func _fraction(row: Dictionary) -> float:
	if row.seconds <= 0.0 or row.span <= 0.0:
		return 1.0
	return clampf(float(row.seconds) / float(row.span), 0.0, 1.0)


func _draw() -> void:
	for slot in _count:
		var row := _rows[_first + slot]
		var cell := _cell(slot)
		var center := cell.get_center()
		var radius := _side * 0.5 - 3.35
		# 三碗不过岗的两项增减会各自重掷。用固定的琥珀色标明波动，
		# 避免转为减速时看起来像加速，也避免每隔一会儿红绿交替闪动。
		var ink := VARIABLE if row.id == "wu_wine" else (JADE if row.positive else VERMILION)
		var timed: bool = row.seconds > 0.0 and row.span > 0.0
		var width := (2.54 if timed else 1.35) if _side < 40.0 else (2.96 if timed else 1.71)
		if timed:
			ink = ink.lightened(.16)
		else:
			ink = ink.darkened(.12)
		if not row.positive and CONTROL.has(row.id):
			_control_seal(center, radius)
		_rim(center, radius)
		UITheme.disk(self, _texture(row), cell.grow(-4.15 - width * 0.5))
		# 从正上方顺时针消退。暗环留在原位，亮端点标出时限。
		var fraction := _fraction(row)
		var start := -PI * 0.5 + TAU * (1.0 - fraction)
		draw_arc(center, radius, start, PI * 1.5, maxi(3, ceili(56 * fraction)), ink, width, true)
		if fraction < 0.995:
			var tip := center + Vector2.from_angle(start) * radius
			draw_circle(tip, width * 0.72, ink.lightened(0.50), true, -1.0, true)
		if row.id == _tip_id:
			# 悬停只点亮四角。完整金边与计时环重叠时，很难辨认还有多久。
			for k in 4:
				var mid := TAU*(k+.5)/4.
				draw_arc(center, radius + 2.54, mid-.288, mid+.288, 11, UITheme.PAPER_DARK, 1.45, true)
		# 数字仅用于层数或剩余次数，时长留给悬停/轻触说明。
		if row.stacks > 0:
			_stack(cell, str(row.stacks))
	if _count < _rows.size():
		var more := _cell(_count)
		_rim(more.get_center(), _side * 0.5 - 3.35)
		var text := "+%d" % (_rows.size() - _count) if _first == 0 else "%d/%d" % [
			floori(float(_first) / _capacity) + 1, ceili(float(_rows.size()) / _capacity)]
		_number(more, text, 0.64, UITheme.PAPER_DARK, HORIZONTAL_ALIGNMENT_CENTER)


# 行动受限用朱印四角，即使仅剩一小截红环仍可辨认。角标固定且不闪，
# 不为新状态重排原来的图标，避免鼠标正查看的说明换成另一项。
func _control_seal(center: Vector2, radius: float) -> void:
	var side := radius + 2.0
	var stamp := Rect2(center - Vector2.ONE * side, Vector2.ONE * (side * 2.0))
	UITheme.surface(self, stamp, Color("8f301de6"), 5, 1, Color("481914"))
	var span := side - 2.0
	for sign_x:float in [-1.,1.]:
		for sign_y:float in [-1.,1.]:
			var at := center + Vector2(sign_x, sign_y) * span
			var edge := PackedVector2Array([at - Vector2(sign_x*4.5, 0.), at - Vector2(sign_x,sign_y), at - Vector2(0., sign_y*4.5)])
			draw_polyline(edge, Color("ffcf84"), 1.51, true)


func _rim(center: Vector2, radius: float) -> void:
	draw_circle(center + Vector2(0, 1.4), radius + 2.5, Color("03080b80"), true, -1.0, true)
	draw_circle(center, radius + 2.0, EDGE, true, -1.0, true)
	draw_arc(center, radius, 0.0, TAU, 56, TRACK, 1.85, true)


func _stack(cell: Rect2, text: String) -> void:
	var font := UITheme.locale_font()
	var points := roundi(_side * 0.32)
	var glyph := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, points)
	var height := float(points) + 3.
	var label := Vector2(maxf(height, ceilf(glyph.x) + 5.), height)
	var at := (cell.end - label + Vector2(0., 1.)).round()
	UITheme.surface(self, Rect2(at, label), Color("101e21fa"), roundi(height * 0.32), 1, Color("b79968"))
	var baseline := (height + font.get_ascent(points) - font.get_descent(points)) * 0.5
	draw_string(font, at + Vector2(0., roundf(baseline)), text, HORIZONTAL_ALIGNMENT_CENTER, label.x, points, UITheme.PAPER)


func _number(cell: Rect2, text: String, line: float, ink: Color, align: HorizontalAlignment) -> void:
	var font := UITheme.locale_font()
	var at := Vector2(cell.position.x, cell.position.y + roundf(line * _side))
	var points := roundi(_side * (.38 if text.length() < 4 else .30))
	draw_string_outline(font, at, text, align, _side, points, 4, Color("031315"))
	draw_string(font, at, text, align, _side, points, ink)
