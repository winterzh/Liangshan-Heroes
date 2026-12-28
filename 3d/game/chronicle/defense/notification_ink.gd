extends RefCounted
## Battle HUD ornaments. The shapes and the frame counter share no game state.
## Each instance draws only when its geometry or its displayed value changes.

const Tally = preload("res://chronicle/interface/tally90.gd")

class Meter extends Label:
	var _start_usec := 0
	var _samples := 0
	var _accent := Color("9dc1b9")
	var _warming := true

	func _init() -> void:
		name = "FrameRate"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		process_mode = Node.PROCESS_MODE_ALWAYS
		custom_minimum_size = Vector2(83, 30)
		horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		add_theme_font_size_override("font_size", 16)
		add_theme_color_override("font_color", Color("fff4d9"))
		var ink := Tally.band()
		ink.content_margin_left = 19
		ink.content_margin_right = 8
		add_theme_stylebox_override("normal", ink)
		text = "FPS –"

	func _ready() -> void:
		Settings.fps_visibility_changed.connect(_show_fps)
		_show_fps(Settings.show_fps)

	func _show_fps(enabled: bool) -> void:
		visible = enabled
		set_process(enabled)
		_start_usec = 0
		text = "FPS –"
		_accent = Color("9dc1b9")

	func _process(_delta: float) -> void:
		var now := Time.get_ticks_usec()
		if _start_usec == 0 or now - _start_usec > 3000000:
			_start_usec = now
			_samples = 0
			_warming = true
			return
		if _warming:
			# The first rendered frame can include synchronous asset loading.
			_warming = false
			if now - _start_usec > 500000:
				_start_usec = now
				return
		_samples += 1
		var elapsed := now - _start_usec
		if elapsed < 650000:
			return
		var value := roundi(_samples * 1000000.0 / elapsed)
		_start_usec = now
		_samples = 0
		text = "FPS %d" % value
		_accent = Color("86e1bf") if value >= 50 else (Color("eac483") if value >= 30 else Color("f29275"))
		queue_redraw()

	func _draw() -> void:
		for i in range(3):
			var h := 5 + i * 3
			draw_rect(Rect2(7 + i * 3, floorf(size.y / 2.) + 5 - h, 2, h), _accent)


class Dispatch extends PanelContainer:
	var latest := true:
		set(value):
			if latest == value:
				return
			latest = value
			queue_redraw()

	func _init() -> void:
		name = "InfoToast"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ink := Tally.band()
		ink.content_margin_left = 41
		ink.content_margin_right = 13
		ink.content_margin_top = 7
		ink.content_margin_bottom = 7
		add_theme_stylebox_override("panel", ink)

	func _draw() -> void:
		# 卷边、绳扣与朱印仅点亮最新一封。旧信降低明度，保留正文的对比度。
		var paper := Color("f7d79c") if latest else Color("86a298")
		var backing := Color("b38b57") if latest else Color("4e756e")
		var seal := Color("c04729") if latest else Color("294749")
		var at := Vector2(21, roundf(size.y * .5))
		draw_set_transform(at, -.164)
		draw_rect(Rect2(-9,-6,18,14),Color("01060b9c"))
		draw_rect(Rect2(-8,-6,16,12),backing)
		draw_rect(Rect2(-8,-6,16,9),paper)
		draw_colored_polygon(PackedVector2Array([Vector2(-8,-5),Vector2(8,-5),Vector2(8,-3),Vector2(0,2),Vector2(-8,-3)]),backing.darkened(.265))
		draw_colored_polygon(PackedVector2Array([Vector2(-8,-6),Vector2(8,-6),Vector2(8,-4),Vector2(0,.54),Vector2(-8,-4)]),paper)
		draw_polyline(PackedVector2Array([Vector2(-8,-4),Vector2(0,.54),Vector2(8,-4)]),paper.lightened(.28),.934,true)
		draw_circle(Vector2(0,1.6),3.35,Color("25191091"),true,-1,true)
		draw_circle(Vector2(0,.96),3.01,seal,true,-1,true)
		draw_arc(Vector2(0,.96),2.428,-2.93,-.589,9,seal.lightened(.38),1.,true)
		draw_set_transform(Vector2.ZERO)
		if latest:
			draw_line(Vector2(2,7),Vector2(2,size.y-7),Color(paper,.912),1.6,true)


class Seal extends Control:
	func _init() -> void:
		custom_minimum_size = Vector2(21,24)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_set_transform(Vector2(10,roundf(size.y*.5)), -.1)
		var vermilion := StyleBoxFlat.new()
		vermilion.bg_color = Color("b95339")
		vermilion.set_corner_radius_all(3)
		draw_style_box(vermilion,Rect2(-9,-9,18,18))
		for y in [-4,0,4]:
			draw_line(Vector2(-5,y),Vector2(2 if y==4 else 5,y),Color("ffedce"),1.5,true)


class Entry extends PanelContainer:
	var body := Label.new()
	var _highlight := false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var pad := StyleBoxEmpty.new()
		pad.content_margin_left = 26
		pad.content_margin_right = 9
		pad.content_margin_top = 5
		pad.content_margin_bottom = 5
		add_theme_stylebox_override("panel", pad)
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.mouse_filter = Control.MOUSE_FILTER_IGNORE
		body.add_theme_font_size_override("font_size", 16)
		add_child(body)

	func render(value: String, recent: bool) -> void:
		if body.text == value and _highlight == recent:
			return
		body.text = value
		_highlight = recent
		body.add_theme_color_override("font_color", Color("fff0c9") if recent else Color("daebe2"))
		queue_redraw()

	func _draw() -> void:
		if _highlight:
			var bar := StyleBoxFlat.new()
			bar.bg_color = Color("47706965")
			bar.set_corner_radius_all(6)
			draw_style_box(bar,Rect2(Vector2.ZERO,size))
		var accent := Color("f5c378") if _highlight else Color("82b3a5")
		draw_line(Vector2(12,0),Vector2(12,11),Color("6da49b66"),1)
		if not _highlight:
			draw_line(Vector2(12,21),Vector2(12,size.y),Color("6da49b66"),1)
		draw_set_transform(Vector2(12,16), PI*.25)
		draw_rect(Rect2(-3,-3,6,6), accent, _highlight, -1.0 if _highlight else 1.0, true)


class TitleButton extends Button:
	func _init() -> void:
		custom_minimum_size = Vector2(31, 29)
		focus_mode = Control.FOCUS_NONE
		add_theme_font_size_override("font_size", 16)
		add_theme_color_override("font_color", Color("c5e8d7"))
		add_theme_color_override("font_hover_color", Color("fff4d8"))
		for state in ["normal","hover","pressed"]:
			var ink := StyleBoxFlat.new()
			ink.bg_color = Color("365e5c80") if state=="normal" else Color("548579bb")
			ink.set_corner_radius_all(6)
			ink.content_margin_left = 6
			ink.content_margin_right = 6
			add_theme_stylebox_override(state,ink)
