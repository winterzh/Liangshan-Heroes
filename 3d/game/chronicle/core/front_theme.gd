extends RefCounted
## 标题页与图鉴共用的色板、纸上纹样、线绘图标。正文沿用游戏的本地化字体。
const INK := Color("12191a")
const PAPER := Color("f8ebce")
const GOLD := Color("e8c187")
const MUTED := Color("c2b496")
const LINE := Color("a9926b77")
const CINNABAR := Color("a03928")
const JADE := Color("314846")

static func title_font()->Font:
	return UITheme.locale_font()

static func box(bg: Color, border := Color.TRANSPARENT, side := 0.0, vertical := 0.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(0 if border.a == 0.0 else 1)
	s.content_margin_left = side
	s.content_margin_right = side
	s.content_margin_top = vertical
	s.content_margin_bottom = vertical
	return s


static func button(btn: Button, font_size := 18, flat := false) -> void:
	btn.custom_minimum_size.y = 42.0
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", PAPER)
	for state in ["font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		btn.add_theme_color_override(state, Color("ffe1a6"))
	btn.add_theme_stylebox_override("normal", box(Color.TRANSPARENT if flat else Color("121918be"), Color.TRANSPARENT if flat else LINE, 14, 3))
	btn.add_theme_stylebox_override("hover", box(Color("655436b5"), GOLD, 14, 3))
	btn.add_theme_stylebox_override("pressed", box(CINNABAR, GOLD, 14, 3))
	btn.add_theme_stylebox_override("hover_pressed", box(CINNABAR.lightened(.12), GOLD, 14, 3))
	btn.add_theme_stylebox_override("focus", box(Color.TRANSPARENT, GOLD))
	btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	btn.clip_text = true


static func search(field: LineEdit) -> void:
	field.custom_minimum_size.y = 44.
	field.add_theme_font_size_override("font_size", 17)
	field.add_theme_stylebox_override("normal", box(Color("0b1213bd"), LINE, 13, 4))
	field.add_theme_stylebox_override("focus", box(Color.TRANSPARENT, GOLD))
	field.add_theme_color_override("font_color", PAPER)
	field.add_theme_color_override("font_placeholder_color", MUTED)


static func action(btn: Button, featured := false, points := 19) -> void:
	button(btn, points)
	btn.clip_text = false
	btn.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if featured:
		btn.add_theme_stylebox_override("normal", box(CINNABAR, GOLD, 14, 4))
		btn.add_theme_stylebox_override("hover", box(CINNABAR.lightened(.14), PAPER, 14, 4))
		btn.add_theme_stylebox_override("focus", box(Color.TRANSPARENT, PAPER))
	btn.pressed.connect(func() -> void: Sfx.play("click", -2.0))


static func label(txt: String, points := 18, color := PAPER) -> Label:
	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.text = txt
	l.add_theme_font_size_override("font_size", points)
	l.add_theme_color_override("font_color", color)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


static func backdrop(parent: Control, alpha := .0) -> void:
	var bg:=ColorRect.new()
	bg.name="Waterfront"
	bg.color=Color(INK,.616)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if alpha > 0.0:
		var dim := ColorRect.new()
		dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dim.color = Color(INK, alpha)
		bg.add_child(dim)
		dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


static func shade(parent: Control, colors: Array, stops: Array, vertical := false) -> TextureRect:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array(stops)
	gradient.colors = PackedColorArray(colors)
	var paint := GradientTexture2D.new()
	paint.width = 4 if vertical else 512
	paint.height = 512 if vertical else 4
	paint.fill_to = Vector2.DOWN if vertical else Vector2.RIGHT
	paint.gradient = gradient
	var t := TextureRect.new()
	t.texture = paint
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(t)
	t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return t


class Glyph extends Control:
	var kind := ""
	var tint := Color.WHITE

	func _init(which: String, length: float, color: Color) -> void:
		kind = which
		tint = color
		custom_minimum_size = Vector2.ONE * length
		size = custom_minimum_size
		mouse_filter = MOUSE_FILTER_IGNORE
		size_flags_vertical = SIZE_SHRINK_CENTER
		size_flags_horizontal = SIZE_SHRINK_CENTER

	func stroke(points: Array, width := 1.55) -> void:
		var path := PackedVector2Array()
		for i in range(0, points.size(), 2):
			path.append(Vector2(points[i], points[i+1]))
		draw_polyline(path, tint, width, true)

	func _draw() -> void:
		var scale_factor := minf(size.x, size.y) / 24.0
		draw_set_transform(size*.5-Vector2.ONE*12.0*scale_factor, 0.0, Vector2.ONE*scale_factor)
		match kind:
			"flag":
				stroke([5,22,5,3,13,3,13,6,21,6,19,10,21,14,13,14,13,12,5,12])
				stroke([2,22,11,22])
				stroke([13,6,13,12],1.1)
			"resume":
				draw_arc(Vector2(12,12),9.5,-2.45,2.95,36,tint,1.6,true)
				stroke([4,1,4,7,10,7])
				stroke([12,6,12,12,17,14])
			"tower":
				stroke([2,21,22,21])
				stroke([4,21,5,9,3,8,3,3,7,3,7,6,10,6,10,3,14,3,14,6,17,6,17,3,21,3,21,8,19,9,20,21])
				stroke([5,10,19,10])
				stroke([10,21,10,16,12,14,14,16,14,21])
			"duel":
				stroke([3,21,19,5,21,3,20,7,6,21])
				stroke([3,3,7,4,12,10,10,12,4,7,3,3])
				stroke([14,16,20,22,22,20,16,14])
				stroke([2,14,10,22])
				stroke([14,22,22,14])
			"book":
				stroke([12,6,8,4,2,4,2,18,8,18,12,20,16,18,22,18,22,4,16,4,12,6,12,20])
				stroke([5,8,9,9]); stroke([15,9,19,8])
				stroke([5,12,9,13]); stroke([15,13,19,12])
			"more":
				for center in [Vector2(6,6),Vector2(18,6),Vector2(6,18),Vector2(18,18)]:
					draw_rect(Rect2(center-Vector2.ONE*3.5,Vector2.ONE*7), tint, false, 1.6, true)
			"full":
				for i in range(4):
					draw_set_transform(size*.5, PI*.5*i,Vector2.ONE*scale_factor)
					stroke([-9,-3,-9,-9,-3,-9],1.85)
			"settings":
				draw_arc(Vector2(12,12),7.45,0,TAU,36,tint,1.45,true)
				draw_arc(Vector2(12,12),3.0,0,TAU,24,tint,1.6,true)
				for i in range(8):
					var n := Vector2.from_angle(i*PI*.25)
					draw_line(Vector2(12,12)+n*7.5,Vector2(12,12)+n*10.5,tint,2.7,true)
			"exit":
				stroke([14,7,14,3,4,3,4,21,14,21,14,17])
				stroke([9,12,22,12]); stroke([17,7,22,12,17,17])
			"volume":
				stroke([3,9,7,9,12,5,12,19,7,15,3,15,3,9])
				draw_arc(Vector2(10,12),6.5,-.78,.78,12,tint,1.6,true)
				draw_arc(Vector2(10,12),10.5,-.78,.78,12,tint,1.6,true)
			"music":
				stroke([8,18,8,6,21,3,21,16],1.8)
				stroke([8,10,21,7],1.6)
				draw_circle(Vector2(5.4,18),3.35,tint,true,-1,true)
				draw_circle(Vector2(18.35,16),3.35,tint,true,-1,true)
			"wave":
				for i in range(5):
					var h := [3,7,10,6,3][i] as int
					stroke([3+4.5*i,12-h,3+4.5*i,12+h],2.1)
			"next", "previous":
				var x := 1 if kind == "next" else -1
				stroke([12-x*7,5,12+x*3,12,12-x*7,19,12-x*7,5],1.7)
				stroke([12+x*7,5,12+x*7,19],2.)
			"play":
				draw_colored_polygon(PackedVector2Array([Vector2(6,3),Vector2(21,12),Vector2(6,21)]),tint)
			"pause":
				stroke([8,4,8,20],3.6); stroke([16,4,16,20],3.6)
			"stop":
				draw_rect(Rect2(5,5,14,14),tint)
			"loop":
				stroke([3,13,3,8,5,6,20,6,16,2])
				stroke([21,11,21,16,19,18,4,18,8,22])
			"close":
				stroke([5,5,19,19]); stroke([5,19,19,5])
			"back":
				stroke([10,4,2,12,10,20]); stroke([2,12,22,12])
			"forward":
				stroke([13,5,20,12,13,19]); stroke([2,12,20,12])


static func icon_button(kind: String, tooltip: String, action: Callable, length := 44., flat := false) -> Button:
	var btn := Button.new()
	button(btn, 17, flat)
	btn.custom_minimum_size = Vector2.ONE * length
	Localize.bind_text(btn, tooltip, &"tooltip_text")
	var mark := Glyph.new(kind, length*.50, PAPER)
	btn.add_child(mark)
	mark.set_anchors_and_offsets_preset(Control.PRESET_CENTER,Control.PRESET_MODE_KEEP_SIZE)
	if action.is_valid():
		btn.pressed.connect(action)
	return btn
