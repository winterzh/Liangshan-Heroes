extends RefCounted
## 与战场使用同一台相机。只绘制一个方向提示和至多一个当前可做的决定。
const Scene = preload("res://chronicle/core/field_scene.gd")
const Arrival = preload("res://chronicle/core/field_arrival.gd")
const Thresholds = preload("res://chronicle/interface/doorstep90.gd")
const WineArt = preload("res://chronicle/interface/status_art89.gd")
const TAVERNS := {"drink_0":0, "drink_1":1, "drink_2":2, "drink_3":15, "provoke":31}
const Mobile = preload("res://scripts/touch_shell.gd")
const DARK := Color("102524ee")
const BRIGHT := Color("204440f5")
const CINNABAR := Color("722d20f5")
const BORDER := Color("d2ab63")
const ACTION := Color("98e4bf")
const PANEL_INSET := 4.0

var command := Rect2()
var direction := Rect2()
var verb := ""
var goal: Dictionary = {}
var stamp := -1
var _people: Array[Rect2] = []
var _blocked: Array[Rect2] = []
var _ink: StyleBoxFlat
var _normal: StyleBoxFlat
var _hover: StyleBoxFlat
var _risk: StyleBoxFlat
var _risk_hover: StyleBoxFlat
var _thresholds: Thresholds


func _style(fill: Color, edge: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(1)
	box.set_corner_radius_all(6)
	box.shadow_color = Color(0.0, 0.0, 0.0, 0.4)
	box.shadow_size = 3
	return box


func _init() -> void:
	_ink = _style(Color("0b2122df"), Color("203a3b9f"))
	_ink.shadow_size = 1
	_normal = _style(DARK, ACTION)
	_hover = _style(BRIGHT, Color("e7f7c9"))
	_risk = _style(CINNABAR, BORDER)
	_risk_hover = _style(Color("933925fa"), Color("ffdfa0"))


func clear() -> void:
	command = Rect2()
	direction = Rect2()
	verb = ""
	goal = {}
	stamp = -1
	_people.clear()
	_blocked.clear()


func start(m) -> void:
	stamp = m._generation
	goal = Scene.guide(m)
	m.battle.hud.reserve_story_controls(_blocked)
	_blocked.append(m._panel.get_global_rect().grow(5.0))


static func _at_site(m, key: String, data: Dictionary, spot: Vector2, reach: float):
	if Arrival.policy(key) == Arrival.MANUAL:
		return null
	for u in m.battle.units:
		if is_instance_valid(u) and data.actors.has(u.key) and m._valid_action_actor(u, data) \
				and u.position.distance_to(spot) <= reach and m.battle.map._segment_open(u.position, spot, u.movement_profile):
			return u
	return null


# Give the current objective a quiet, readable line above its participants.
# Handle bodies separately: the cart labels are arranged after the mission pass.
func reserve(head: Vector2, foot: Vector2) -> void:
	var top := Vector2(head.x - 31.0, head.y - 30.0)
	_people.append(Rect2(top, Vector2(62.0, maxf(48.0, foot.y - top.y + 6.0))))


func _caption(pen, anchor: Vector2, name: String, hue: Color, px: int) -> void:
	var font := UITheme.locale_font()
	var span := font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var limit := minf(352.0, pen.bounds.size.x * 0.53)
	px = maxi(13, mini(px, floori(px * limit / maxf(span, 1.0))))
	var size := Vector2(ceilf(font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x) + 18.0, px + 11.0)
	var safe: Rect2 = pen.bounds.grow_individual(-12.0, -48.0, -12.0, -8.0)
	var slot := Rect2()
	for offset in [0, -1, -2, -3, 3, 4, -4]:
		var corner := anchor + Vector2(-size.x * 0.5, -size.y - 25.0 + int(offset) * (size.y + 3.0))
		corner.x = clampf(corner.x, safe.position.x, safe.end.x - size.x)
		var box := Rect2(corner.round(), size)
		if not _fits(pen, safe, box) or direction.intersects(box):
			continue
		var clear := true
		for body in _people:
			if body.intersects(box):
				clear = false
				break
		if not clear:
			continue
		for label: Rect2 in pen.labels:
			if label.grow(3.0).intersects(box):
				clear = false
				break
		if clear:
			slot = box
			break
	if not slot.has_area():
		pen._text(anchor - Vector2(0, 24), name, hue, px, false)
		return
	var origin := slot.get_center()
	if absf(origin.y - anchor.y) > 63.0:
		pen.draw_line(origin, anchor + anchor.direction_to(origin) * 17.0, Color(hue, 0.53), 1.1, true)
	pen.draw_style_box(_ink, slot)
	var bottom := Vector2(slot.position.x + 6.0, slot.end.y - 1)
	pen.draw_line(bottom, bottom + Vector2(size.x - 12.0, 0), Color(hue, 0.74), 1.0)
	pen.draw_string(font, Vector2(slot.position.x + 9, roundf(origin.y + px * 0.34)), name, HORIZONTAL_ALIGNMENT_LEFT, -1, px, hue.lightened(0.11))
	pen.labels.append(slot)


func finish_sites() -> void:
	if is_instance_valid(_thresholds):
		_thresholds.finish()


func _inn_seal(pen, badge: Vector2, dot: Vector2, glyph: int, number: int,
		hue: Color, hot: bool, progress: int, touch: bool) -> void:
	var r := 18.0 if touch else 14.75
	var back := Color("0d1919")
	var mark := Color("ecc077") if not hot else Color("fff4ca")
	var axis := dot.direction_to(badge)
	var stem := badge - axis * r
	pen.draw_line(dot, stem, Color(back, 0.92), 3.65, true)
	pen.draw_line(dot, stem, hue, 1.23, true)
	pen.draw_circle(dot, 3.5, back, true, -1.0, true)
	pen.draw_circle(dot, 2.16, hue, true, -1.0, true)
	pen.draw_circle(badge + Vector2(0,1.4), r+2.65, Color("03101284"), true, -1.0, true)
	pen.draw_circle(badge, r+1.58, back, true, -1.0, true)
	var box := Rect2(badge-Vector2(r,r), Vector2.ONE*(r*2.0))
	UITheme.disk(pen, WineArt.cell(glyph), box.grow(-1.31))
	pen.draw_arc(badge, r, 0., TAU, 48, mark, 1.62 if hot else 1.17, true)
	if progress > 0:
		pen.draw_arc(badge, r+2.94, -PI*.5, -PI*.5 + TAU*progress/32., 48, hue, 2.71, true)
	# 牌号与玩家点选的序号一致，令下方的酒势图案和计时弧保持清晰。
	var chip := (badge + Vector2(-.836,-.769)*r).round()
	var px := 13 if touch else 11
	pen.draw_circle(chip, px*.667, back, true, -1., true)
	pen.draw_arc(chip, px*.666, 0., TAU, 28, Color(mark,.83), .985, true)
	pen.draw_string(UITheme.locale_font(),chip+Vector2(-px,roundf(px*.341)),str(number),HORIZONTAL_ALIGNMENT_CENTER,2*px,px,mark)
	pen.labels.append(box.grow(3.))


func paint_flag(pen, key: String, a: Dictionary) -> void:
	var marker = a.marker
	var m = pen.b.mission
	if a.done or not is_instance_valid(marker) or not marker.visible:
		return
	var spot: Vector2 = marker.position
	var dot: Vector2 = pen.eye.pixel(spot, 0.1)
	if not pen.bounds.has_point(dot):
		return
	var badge: Vector2 = dot - pen.eye.FLAG_RISE
	var hot: bool = badge.distance_to(pen.pointer) < 44.0 or marker._locator_highlight > 0.0
	var direct: bool = goal.get("flag", "") == key
	var active: bool = m.active_action_id == key or marker._progress_step > 0
	var hauling: bool = key.begins_with("force_") and pen.b.level.id() == "level1" and bool(pen.b.level.auto_haul)
	if hauling and not (hot or direct or active):
		# 正在自动运车时保留位置和可点旗面，只展开正在关注的车。
		pen.flags[key] = {"pixel":badge, "point":spot}
		pen.draw_line(dot, badge, Color(pen.GOLD, 0.44), 1.0)
		pen.draw_circle(badge, 4.5, DARK, true, -1.0, true)
		pen.draw_arc(badge, 4.5, 0.0, TAU, 16, Color(pen.GOLD, 0.9), 1.3, true)
		return
	var radius := Arrival.radius(key, a)
	var actor = _at_site(m, key, a, spot, radius)
	var wait := ""
	if not active and is_instance_valid(actor):
		wait = Arrival.wait_reason(pen.b, key, actor)
	var ready := is_instance_valid(actor) and wait.is_empty()
	var hue: Color = pen.ALLY if active or ready else pen.GOLD
	var bright: bool = hot or active or direct or ready
	var touch: bool = pen.b.touch_orders != null
	pen.flags[key] = {"pixel":badge, "point":spot}
	if TAVERNS.has(key) and pen.b.level.id() == "level7":
		if key == "provoke" and not active:
			hue = Color("ffb176")
		if not pen.b.is_armed():
			if not is_instance_valid(_thresholds):
				_thresholds = Thresholds.new()
				_thresholds.bind(pen)
			_thresholds.mark(key, spot, radius, hue, hot or active)
		_inn_seal(pen, badge, dot, TAVERNS[key], marker.number, hue, hot, marker._progress_step, touch)
		if bright or not wait.is_empty() or marker.show_caption or m.actions.size() <= 3:
			var title := Localize.text(a.label if wait.is_empty() or hot else wait)
			_caption(pen, badge, title, hue, 18 if touch else 15)
		return
	var zone: bool = Arrival.policy(key) != Arrival.MANUAL or a.get("parallel", false)
	if zone and (bright or is_instance_valid(actor)) and not pen.b.is_armed():
		pen._ring(spot, radius, Color(hue, 0.86 if hot or active else 0.57), 1.9 if bright else 1.35, 44)
	else:
		pen._ring(spot, 16.0 + marker._locator_highlight * 8.0, hue, 2.1 if hot else 1.35, 24)
	pen.draw_line(dot, badge, Color(pen.INK, 0.85), 4.0)
	pen.draw_line(dot, badge, hue, 1.4)
	var diamond := PackedVector2Array([badge + Vector2(0,-14), badge + Vector2(15,0), badge + Vector2(0,14), badge + Vector2(-15,0), badge + Vector2(0,-14)])
	pen.draw_colored_polygon(diamond, DARK)
	pen.draw_polyline(diamond, hue, 2.0 if bright else 1.5, true)
	pen.draw_string(UITheme.locale_font(), badge + Vector2(-13,5), str(marker.number), HORIZONTAL_ALIGNMENT_CENTER, 26.0, 14, hue)
	if active and marker._progress_step > 0:
		pen.draw_arc(badge, 19.0, -PI * 0.5, -PI * 0.5 + TAU * marker._progress_step / 32.0, 32, hue, 3.0, true)
	if bright or not wait.is_empty() or marker.show_caption or m.actions.size() <= 3:
		var text := Localize.text(a.label if wait.is_empty() or hot else wait)
		if active and marker._progress_step > 0:
			text += "  %d%%" % roundi(marker._progress_step * 100.0 / 32.0)
		if direct or hot or active or not wait.is_empty():
			_caption(pen, badge, text, hue, 19 if touch else 15)
		else:
			pen._text(badge - Vector2(0, 23), text, hue, 19 if touch else 15)
	pen.labels.append(Rect2(badge - Vector2(16, 16), Vector2(32, 36)))


static func _safe(pen) -> Rect2:
	var end: Vector2 = pen.bounds.end
	end.y = minf(end.y, pen.b.hud.command_panel_top())
	var start := Vector2(108, 100)
	end -= Vector2(71, 54)
	if pen.b.touch_orders:
		var pad := Mobile.safe(pen.get_viewport())
		start = Vector2(145 + pad.x, 155 + pad.y)
		end -= Vector2(96 + pad.z, 80)
	return Rect2(start, (end - start).max(Vector2.ONE))


static func _dir(pen, safe: Rect2, at: Vector2, pixel: Vector2) -> Vector2:
	if pixel.x > -50000.0:
		return (pixel - safe.get_center()).normalized()
	# Behind the camera unprojection is undefined. Use its ground-plane basis.
	var forward: Vector3 = -pen.eye.global_transform.basis.z
	var delta: Vector3 = pen.eye.region.world(at) - pen.eye.global_position
	forward.y = 0.0
	delta.y = 0.0
	return Vector2(delta.dot(pen.eye.global_transform.basis.x), -delta.dot(forward.normalized())).normalized()


func _edge(pen, safe: Rect2, pixel: Vector2) -> void:
	var dir := _dir(pen, safe, goal.at, pixel)
	if dir.is_zero_approx():
		return
	var size := safe.size * 0.5
	var scale := minf(size.x / maxf(0.0001, absf(dir.x)), size.y / maxf(0.0001, absf(dir.y)))
	var center := (safe.get_center() + dir * scale).round()
	var touch: bool = pen.b.touch_orders != null
	var radius := 22.0 if touch else 15.0
	var margin := radius + (12.0 if touch else 4.0)
	# 沿同一条射线向场地内侧收，让出右侧技能栏和临时战报。
	var diameter := Vector2.ONE * margin * 2.0
	while scale >= 64.0:
		center = (safe.get_center() + dir * scale).round()
		var candidate := Rect2(center - diameter * 0.5, diameter)
		if _uncovered(candidate):
			direction = candidate
			break
		scale -= margin
	if not direction.has_area():
		return
	var hover := direction.has_point(pen.pointer)
	var col: Color = ACTION if hover else pen.GOLD
	pen.draw_circle(center, radius, BRIGHT if hover else DARK, true, -1.0, true)
	pen.draw_arc(center, radius, 0, TAU, 40, col, 1.5, true)
	var axis := dir.orthogonal()
	pen.draw_colored_polygon(PackedVector2Array([center + dir * radius * 0.72, center - dir * radius * 0.42 + axis * radius * 0.45, center - dir * radius * 0.18, center - dir * radius * 0.42 - axis * radius * 0.45]), col)
	pen.labels.append(direction)
	var title := Localize.text(goal.title)
	if hover and not touch and KEY_Y not in Settings.keybinds.values():
		title += "   Y"
	var px := 19 if touch else 14
	var width := UITheme.locale_font().get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	if width > safe.size.x - 6.0:
		return
	var label := center - Vector2(0, radius + 10)
	if dir.y < -0.4:
		label.y = center.y + radius + px + 9
	label.x = clampf(label.x, safe.position.x + width * 0.5, safe.end.x - width * 0.5)
	if _uncovered(Rect2(label - Vector2(width * 0.5, px), Vector2(width, px + 5))):
		pen._text(label, title, col, px, hover)


func _site(pen, safe: Rect2) -> void:
	if goal.is_empty():
		return
	var pixel: Vector2 = pen.eye.pixel(goal.at, 0.15)
	var touch: bool = pen.b.touch_orders != null
	if not safe.grow_individual(28.0, 0.0, 28.0, 24.0).has_point(pixel) or not _uncovered(Rect2(pixel - Vector2.ONE * 8, Vector2.ONE * 16)):
		_edge(pen, safe, pixel)
		return
	if goal.has("flag") or goal.get("external", false):
		return
	var color: Color = pen.GOLD
	var title := Localize.text(goal.title)
	if goal.has("total"):
		title += "  %d/%d" % [goal.count, goal.total]
		if goal.count >= goal.total:
			color = ACTION
	if goal.has("seconds"):
		title += "  %ds" % goal.seconds
		if goal.seconds <= 5:
			color = pen.ENEMY
	if float(goal.get("range", 0.0)) > 0.0:
		pen._ring(goal.at, goal.range, Color(color, 0.75), 1.7)
	if goal.get("progress", 0.0) > 0.0:
		pen.draw_arc(pixel, 18, -PI * 0.5, -PI * 0.5 + TAU * goal.progress, 36, ACTION, 3.0, true)
	else:
		pen.draw_circle(pixel, 5, DARK, true, -1.0, true)
		pen.draw_arc(pixel, 5, 0.0, TAU, 18, color, 1.5, true)
	_caption(pen, pixel, title, color, 19 if touch else 15)


func _uncovered(rect: Rect2) -> bool:
	for other in _blocked:
		if other.intersects(rect):
			return false
	return true


func _fits(pen, area: Rect2, r: Rect2) -> bool:
	if not area.encloses(r) or not _uncovered(r):
		return false
	for mark: Dictionary in pen.flags.values():
		if r.grow(19.0).has_point(mark.pixel):
			return false
	return true


func _decision(pen, d: Dictionary) -> void:
	var p: Vector2 = pen.eye.pixel(d.at, 0.1)
	if not pen.bounds.has_point(p):
		return
	var touch: bool = pen.b.touch_orders != null
	var px := 20 if touch else 15
	var font := UITheme.locale_font()
	var label := Localize.text(d.title)
	var enabled: bool = not d.id.is_empty()
	var size := Vector2(ceilf(font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x) + (44.0 if enabled else 22.0), 52.0 if touch else 32.0)
	if size.x > pen.bounds.size.x - 28.0:
		return
	var area: Rect2 = pen.bounds.grow(-12.0)
	area.end.y = minf(area.end.y, pen.b.hud.command_panel_top() - 9.0)
	if touch:
		var safe := Mobile.safe(pen.get_viewport())
		area = area.grow_individual(-safe.x, -safe.y, -safe.z, 0.0)
	var offset := 134 if touch else 113
	var rect := Rect2()
	var side := size.x / 2.0 + 46.0
	for step: Vector2 in [Vector2(0, -offset), Vector2(0, 67 if touch else 51), Vector2(side, -37), Vector2(-side, -37),
			Vector2(-side, -offset), Vector2(side, -offset), Vector2(-side, 64), Vector2(side, 64),
			Vector2(0, -offset - size.y - 6)]:
		var r := Rect2((p + step - size * 0.5).round(), size)
		if not _fits(pen, area, r) or direction.intersects(r):
			continue
		var clear := true
		for body in _people:
			if body.intersects(r):
				clear = false
				break
		for other: Rect2 in pen.labels:
			if other.grow(PANEL_INSET).intersects(r):
				clear = false
				break
		if not rect.has_area() or clear:
			rect = r
		if clear:
			break
	if not rect.has_area():
		return
	var hover := enabled and rect.has_point(pen.pointer)
	var style: StyleBoxFlat = _hover if hover else _normal
	if d.risk:
		style = _risk_hover if hover else _risk
	if not enabled:
		style = _normal
	var hue: Color = pen.IVORY if enabled else pen.GOLD
	var center := rect.get_center()
	var extent := center.direction_to(p)
	var near := center + extent * minf(size.x * 0.5 / maxf(absf(extent.x), 0.001), size.y * 0.5 / maxf(absf(extent.y), 0.001))
	var base := near + extent * 7.0
	pen.draw_colored_polygon(PackedVector2Array([near - extent.orthogonal() * 6, near + extent.orthogonal() * 6, base]), style.border_color)
	pen.draw_style_box(style, rect)
	if enabled:
		command = rect
		verb = d.id
		var dot := center - Vector2(size.x * 0.5 - 16.0, 0)
		pen.draw_colored_polygon(PackedVector2Array([dot + Vector2(-3,-5), dot + Vector2(4,0), dot + Vector2(-3,5)]), style.border_color)
	var left := 28.0 if enabled else 11.0
	pen.draw_string(font, rect.position + Vector2(left, size.y * 0.5 + px * 0.36).round(), label, HORIZONTAL_ALIGNMENT_LEFT, -1, px, hue)
	pen.labels.append(rect)


# 这是施恩自己的助战指令。固定在他的队伍头像一侧，避免武松短步
# 或敌人转向时，玩家正要按下的按钮横跨战场。
func _toast(pen, enabled: bool) -> bool:
	var bar: GridContainer = pen.b.hud._hero_bar
	if not is_instance_valid(bar) or not bar.is_visible_in_tree():
		return false
	var chip := Rect2()
	for portrait in bar.get_children():
		if portrait is Control and portrait.visible and portrait.hero == pen.b.level.shi:
			chip = portrait.get_global_rect()
			break
	if not chip.has_area():
		return false
	var touch: bool = pen.b.hud.touch_ui
	var px := 18 if touch else 15
	var height := 53. if touch else 36.
	var label := Localize.text("施恩 · 递酒助威")
	var font := UITheme.locale_font()
	var span := font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	var limit := clampf(pen.bounds.size.x*.228,166.,274.)
	if span > limit:
		px = maxi(13, floori(px * limit / span))
		span = font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	var size := Vector2(ceilf(span)+height+16.,height)
	var safe: Rect2 = pen.bounds.grow(-5.)
	var candidates := [
		Vector2(chip.end.x+9.,chip.get_center().y-size.y*.5),
		Vector2(chip.end.x+9.,chip.end.y-size.y),
		Vector2(chip.position.x+1.,chip.end.y+11.)
	]
	var rect := Rect2()
	for anchor: Vector2 in candidates:
		var r := Rect2(anchor.round(),size)
		if safe.encloses(r) and _uncovered(r):
			rect = r
			break
	if not rect.has_area():
		return false
	_blocked.append(rect.grow(4.))
	pen.labels.append(rect)
	command = rect
	var hot := enabled and rect.has_point(pen.pointer)
	var style: StyleBoxFlat = (_hover if hot else _normal) if enabled else _ink
	if enabled:
		verb = pen.b.level.SHI_CHEER_BUTTON
	var mark := rect.position + Vector2.ONE*height*.5
	var tint := Color("fff1cc") if enabled else Color("bbc7bc")
	var radius := height*.5-3.5
	pen.draw_style_box(style,rect)
	UITheme.disk(pen,WineArt.cell(3),Rect2(mark-Vector2.ONE*radius,Vector2.ONE*radius*2.))
	if not enabled:
		var left: float = pen.b.level.shi_cheer_cd
		var remaining: float = clampf(left / pen.b.level.CHEER_COOLDOWN, .0, 1.)
		pen.draw_circle(mark, radius, Color("000d12a6"), true,-1.,true)
		pen.draw_arc(mark, radius, -PI*.5, -PI*.5+TAU*remaining, 48, BORDER, 1.78, true)
		var seat := mark+Vector2(-radius, roundf(px*.367))
		pen.draw_string(font, seat, str(ceili(left)), HORIZONTAL_ALIGNMENT_CENTER, radius*2., px, pen.IVORY)
	else:
		pen.draw_arc(mark,radius,.0,TAU,48,style.border_color,1.31,true)
	var origin := rect.position+Vector2(height+3.,roundf(height*.5+px*.362))
	pen.draw_string(font,origin,label,HORIZONTAL_ALIGNMENT_LEFT,-1,px,tint)
	return true


func finish(pen) -> void:
	var m = pen.b.mission
	if m._expanded or pen.b.is_armed() or pen.b.phase != pen.b.Phase.FIGHT or pen.b.level.id() == "level6":
		return
	var d := Scene.choice(m)
	var fixed := false
	var l = pen.b.level
	if l.id() == "level7" and l.st in [l.STEP_DRILL, l.SHOWDOWN] and is_instance_valid(l.shi) and l.shi.hp > .0 and is_instance_valid(l.wu) and l.wu.hp > .0:
		if d.get("id","") == l.SHI_CHEER_BUTTON:
			fixed = _toast(pen,true)
		elif l.shi_cheer_cd > .0:
			fixed = _toast(pen,false)
	var safe := _safe(pen)
	_site(pen, safe)
	if not d.is_empty() and not fixed:
		_decision(pen, d)
	# 押俘尚未下令时仍可回忠义堂收兵。每个场景只绘制眼前的一项决定。
	if pen.b.level.id() == "level5" and pen.b.level.core_ready and not command.has_area() and d.get("id", "") != "gao_end":
		var alternative := Scene.choice(m, true)
		if not alternative.is_empty():
			_decision(pen, alternative)


func point_key(pen, at: Vector2, flag_select: bool) -> String:
	var b = pen.b
	var m = b.mission
	if m == null or m._generation != stamp or not pen.is_visible_in_tree() or b.phase != b.Phase.FIGHT \
			or b.is_armed() or b.get_tree().paused or m._expanded or b.hud.covers_order_point(at):
		return ""
	if m._panel.get_global_rect().has_point(at):
		return ""
	var prefix := str(stamp) + "/"
	if command.has_area() and command.has_point(at):
		return prefix + ("wait/" if verb.is_empty() else "do/" + verb)
	if direction.has_point(at):
		return prefix + "goto/" + String(goal.get("flag", goal.get("title", "")))
	if pen.forest_handle.has_point(at):
		return prefix + "forest"
	if not flag_select:
		return ""
	var distance := 24.0 if b.touch_orders else 15.0
	var key := ""
	for id: String in pen.flags:
		var d: float = pen.flags[id].pixel.distance_to(at)
		if d <= distance and Scene.live(m, id):
			distance = d
			key = id
	return prefix + "pick/" + key if not key.is_empty() else ""


func focus(pen) -> void:
	var b = pen.b
	if not goal.is_empty() and not b.is_armed() and b.mission._generation == stamp:
		b.camera.hold_manual_view()
		b.center_camera_cell(b.map.world_to_cell(goal.at))


func release(pen, at: Vector2, down: String) -> void:
	if down.is_empty() or down != point_key(pen, at, true):
		return
	var b = pen.b
	var m = b.mission
	var key := down.get_slice("/", 2)
	match down.get_slice("/", 1):
		"do":
			Scene.confirm(m, key)
		"forest":
			pen.touch_forest(at)
		"goto":
			focus(pen)
		"pick":
			Scene.select_role(m, key)
