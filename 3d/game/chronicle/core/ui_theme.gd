class_name UITheme
extends RefCounted
## 全项目 UI 视觉基线：深墨、旧纸、暗木、哑铜、少量朱砂。
## 只负责控件外观，不改变控件尺寸、数据、交互或玩法状态色。

const INK := Color("0a1d21")
const INK_SOFT := Color("153639")
const WOOD := Color("235256")
const WOOD_LIGHT := Color("39706c")
const COPPER := Color("80a69b75")
const COPPER_LIGHT := Color("ddbd83")
const PAPER := Color("fffaeb")
const PAPER_MUTED := Color("bfd6cc")
const PAPER_DARK := Color("f6d596")
const VERMILION := Color("ad4432")
const COMPLETE := Color("82e0ba")
const WARNING := Color("ffd08a")
const DANGER := Color("ff9a83")
const JADE := Color("7fdfbd")
const GLASS := Color("10292ce9")
const GLASS_HOVER := Color("335e5aef")

const PANEL := Color(0.046, 0.112, 0.117, 0.96)
const PANEL_SOFT := Color(0.102, 0.183, 0.178, 0.96)
const PANEL_DISABLED := Color(0.056, 0.083, 0.09, 0.88)

static func system_text()->SystemFont:
	var f:=SystemFont.new()
	f.font_names=PackedStringArray(["Microsoft YaHei UI","Noto Sans CJK SC","Microsoft YaHei","SimHei","Malgun Gothic","Yu Gothic UI","Segoe UI"])
	return f

static var _locale_font: FontVariation
static var _shared_theme: Theme
static var _compact_label_layouts: Dictionary = {}
static var _finish := {}
static var _circle_uv := PackedVector2Array()
static var _circle_colors := PackedColorArray()


## 战场上的小面板共享绘制资源，圆形头像直接裁原贴图，不生成额外纹理。
static func glass(bg := GLASS, radius := 13, shadow := 6, line := Color("a6cdbc4a")) -> StyleBoxFlat:
	var style := _box(bg, line, 1 if line.a>0. else 0, radius, Vector4.ZERO)
	style.shadow_size = shadow
	style.shadow_color = Color("08171660")
	style.shadow_offset = Vector2(0,2)
	style.corner_detail = 7
	return style


static func surface(target: CanvasItem, area: Rect2, bg := GLASS, radius := 12, shadow := 0, line := Color.TRANSPARENT) -> void:
	if not area.has_area():
		return
	var key := [bg,radius,shadow,line]
	if not _finish.has(key):
		if _finish.size()>128:
			_finish.clear()
		_finish[key] = glass(bg,radius,shadow,line)
	target.draw_style_box(_finish[key], area)


class SkillMedallion extends Control:
	var texture:Texture2D
	func _init(image:Texture2D)->void:
		texture=image
		texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		mouse_filter=MOUSE_FILTER_IGNORE
	func _draw()->void:
		var radius:=minf(size.x,size.y)*.5
		UITheme.disk(self,texture,Rect2(size*.5-Vector2.ONE*radius,Vector2.ONE*(2.*radius)))


static func is_sigil(texture: Texture2D) -> bool:
	return texture is AtlasTexture and texture.resource_path.begins_with("res://chronicle/cards/sigils78/")


static var _medal90:=PackedVector2Array()


static func disk(target: CanvasItem, texture: Texture2D, area: Rect2, tint := Color.WHITE) -> void:
	if texture==null or not area.has_area():
		return
	if _circle_uv.is_empty():
		for i in 52:
			_circle_uv.append(Vector2(.5,.5)+Vector2.from_angle(TAU*i/52.)*.5)
			_circle_colors.append(Color.WHITE)
	var polygon := PackedVector2Array()
	var overlays := PackedColorArray()
	var source := texture
	var uv_coords := _circle_uv
	# 小尺寸时用画心，不让原画中的铜框叠在冷却圈下方产生跳点。
	# 保留大尺寸的完整纹样和其他图集的原始坐标。
	if area.size.x<=84. and texture.resource_path.begins_with("res://chronicle/cards/arts/"):
		if _medal90.is_empty():
			for uv in _circle_uv:_medal90.append(Vector2(.5,.5)+(uv-Vector2(.5,.5))*.854)
		uv_coords=_medal90
	elif texture is AtlasTexture and texture.atlas:
		source = texture.atlas
		uv_coords = PackedVector2Array()
		for uv in _circle_uv:
			uv_coords.append((texture.region.position+uv*texture.region.size)/source.get_size())
	for uv in _circle_uv:
		polygon.append(area.position+area.size*uv)
		if tint!=Color.WHITE:
			overlays.append(tint)
	target.draw_polygon(polygon,_circle_colors if tint==Color.WHITE else overlays,uv_coords,source)
	if is_sigil(texture):
		# 金属包边只画在新绘印记内侧，外缘留给战斗中的冷却和焦点环。
		var center:=area.get_center()
		var radius:=minf(area.size.x,area.size.y)*.5
		var gauge:=clampf(radius*.056,.82,2.35)
		if radius>3.*gauge:
			target.draw_arc(center,radius-gauge,0.,TAU,56,Color("29190dee")*tint,gauge*2.,true)
			target.draw_arc(center,radius-.62*gauge,0.,TAU,56,Color("a78049")*tint,gauge,true)
			target.draw_arc(center,radius-.62*gauge,-2.92,-.82,21,Color("ffe5a8")*tint,gauge,true)
			target.draw_arc(center,radius-.62*gauge,.31,1.73,17,Color("ddbb77")*tint,gauge*.74,true)


static func health_color(fraction: float) -> Color:
	return JADE if fraction>.5 else WARNING if fraction>.23 else DANGER


## 在小头像上保留暗色空槽和明确的生命余量。濒死单位至少留两像素。
static func health_strip(target: CanvasItem, area: Rect2, fraction: float) -> void:
	var value := clampf(fraction,0.,1.)
	var track := Rect2(area.position.round(),area.size.round())
	target.draw_rect(track.grow(1.),Color("031011"))
	target.draw_rect(track,Color("374847"))
	if value>0.:
		var filled := clampf(roundf(track.size.x*value),2.,track.size.x)
		target.draw_rect(Rect2(track.position,Vector2(filled,track.size.y)),health_color(value))


static func meter(target: CanvasItem, area: Rect2, fraction: float) -> void:
	var filled := clampf(fraction,0.,1.)
	surface(target,area,Color("041715d9"),3)
	if filled>.001:
		var live := health_color(filled)
		surface(target,Rect2(area.position,Vector2(area.size.x*filled,area.size.y)),live,3)


static func cap(target: CanvasItem, area: Rect2, value: String, tone := PAPER, px := 12, bg := Color("091c20e9")) -> void:
	surface(target,area,bg,5,0,Color("cfe5ce3b"))
	draw_compact_label(target,locale_font(),area.position+Vector2(0.,(area.size.y+px*.74)*.5),value,area.size.x,px,tone)


static func action_style(button: Button, active := false) -> void:
	var base := Color("a43d2e") if active else Color("2a5152")
	for pair in [["normal",base],["hover",base.lightened(.11)],["pressed",base.darkened(.12)],["disabled",PANEL_DISABLED]]:
		var sb := glass(pair[1],10,0,Color("c1dec834"))
		sb.content_margin_left = 12
		sb.content_margin_right = 12
		sb.content_margin_top = 5
		sb.content_margin_bottom = 5
		button.add_theme_stylebox_override(pair[0],sb)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


## 使用容器自身尺寸绘制，外沿不改变按键焦点顺序和存档界面原有节点层级。
static func sheet(host: Control, padding := 30.) -> void:
	var area := Rect2(Vector2.ZERO,host.size).grow(padding)
	surface(host,area,Color("102b2ef8"),21,18,Color("a1ceb762"))
	var tip := Vector2(host.size.x*.5,-padding+1.)
	host.draw_line(tip-Vector2(42,0),tip+Vector2(42,0),Color("eac788"),2.,true)
	# 水面与远山用薄线刻画，正文区域留净。
	for side in [-1,1]:
		var p := Vector2(area.position.x+19. if side==1 else area.end.x-19.,area.position.y+26.)
		for layer in 3:
			var path := PackedVector2Array()
			for i in 36:
				var t := i/35.
				var wave := sin(t*TAU+layer*.47)*4.+sin(t*TAU*2.+.9)*1.3
				path.append(p+Vector2(t*side*74.,layer*4.+wave*sin(PI*t)))
			host.draw_polyline(path,Color("91d4bb43"),1.,true)


static func shared() -> Theme:
	if _shared_theme == null:
		_shared_theme = _build_theme()
	return _shared_theme


static func apply_canvas_layer(layer: CanvasLayer) -> void:
	var common := shared()
	for child in layer.get_children():
		if child is Control:
			(child as Control).theme = common


static func panel_style(bg := PANEL, border := COPPER, width := 1, radius := 11) -> StyleBoxFlat:
	return _box(bg, border, width, radius, Vector4(10, 7, 10, 7))


static func paper_style() -> StyleBoxFlat:
	var style := _box(Color("d9ccb0"), Color("684b2c"), 2, 2, Vector4(18, 14, 18, 14))
	style.shadow_color = Color(0, 0, 0, 0.52)
	style.shadow_size = 10
	return style


static func _box(bg: Color, border: Color, width: int, radius: int, margins: Vector4) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(width)
	style.set_corner_radius_all(radius)
	style.content_margin_left = margins.x
	style.content_margin_top = margins.y
	style.content_margin_right = margins.z
	style.content_margin_bottom = margins.w
	return style


static func _build_theme() -> Theme:
	var t := Theme.new()
	t.default_font = locale_font()
	t.default_font_size = 15

	# 通用文字层级。
	t.set_color("font_color", "Label", PAPER)
	t.set_color("font_shadow_color", "Label", Color(0, 0, 0, 0.25))
	t.set_constant("shadow_offset_x", "Label", 0)
	t.set_constant("shadow_offset_y", "Label", 1)
	t.set_color("font_color", "RichTextLabel", PAPER)
	t.set_color("default_color", "RichTextLabel", PAPER)

	# 深墨面板与低调哑铜描边。
	var panel := panel_style()
	t.set_stylebox("panel", "Panel", panel)
	t.set_stylebox("panel", "PanelContainer", panel)
	t.set_stylebox("panel", "PopupPanel", panel)
	var tooltip := panel_style(Color("0b2225fb"), COPPER, 1, 10)
	tooltip.shadow_color = Color(0, 0, 0, 0.55)
	tooltip.shadow_size = 6
	t.set_stylebox("panel", "TooltipPanel", tooltip)
	t.set_color("font_color", "TooltipLabel", PAPER)
	t.set_font_size("font_size", "TooltipLabel", 14)

	# 所有普通按钮共享同一轮廓，只让功能状态色在局部覆盖。
	var button_normal := _box(Color("254a4c"), Color("a5c8b833"), 1, 9, Vector4(12, 6, 12, 6))
	var button_hover := _box(Color("356861"), Color("a5d9bf96"), 1, 9, Vector4(12, 6, 12, 6))
	var button_pressed := _box(Color("16373b"), Color("9bcebc54"), 1, 9, Vector4(12, 7, 12, 5))
	var button_disabled := _box(PANEL_DISABLED, Color("59757070"), 1, 9, Vector4(12, 6, 12, 6))
	var button_focus := _box(Color.TRANSPARENT, COPPER_LIGHT, 1, 9, Vector4(12, 6, 12, 6))
	for kind in ["Button", "OptionButton", "MenuButton"]:
		t.set_stylebox("normal", kind, button_normal)
		t.set_stylebox("hover", kind, button_hover)
		t.set_stylebox("pressed", kind, button_pressed)
		t.set_stylebox("hover_pressed", kind, button_pressed)
		t.set_stylebox("disabled", kind, button_disabled)
		t.set_stylebox("focus", kind, button_focus)
		t.set_color("font_color", kind, PAPER)
		t.set_color("font_hover_color", kind, Color("fff3d6"))
		t.set_color("font_pressed_color", kind, PAPER_DARK)
		t.set_color("font_disabled_color", kind, Color("95ada8"))
		t.set_color("font_focus_color", kind, PAPER)

	# 输入区保持暗底，不出现默认亮蓝控件。
	var input_normal := _box(Color("16110d"), Color("5f4b32"), 1, 2, Vector4(9, 6, 9, 6))
	var input_focus := _box(Color("1f1812"), COPPER_LIGHT, 1, 2, Vector4(9, 6, 9, 6))
	var input_read_only := _box(PANEL_DISABLED, Color("413526"), 1, 2, Vector4(9, 6, 9, 6))
	for kind in ["LineEdit", "TextEdit"]:
		t.set_stylebox("normal", kind, input_normal)
		t.set_stylebox("focus", kind, input_focus)
		t.set_stylebox("read_only", kind, input_read_only)
		t.set_color("font_color", kind, PAPER)
		t.set_color("font_uneditable_color", kind, PAPER_MUTED)
		t.set_color("font_placeholder_color", kind, Color(0.62, 0.56, 0.46, 0.72))
		t.set_color("caret_color", kind, PAPER_DARK)
		t.set_color("selection_color", kind, Color(0.55, 0.40, 0.22, 0.58))

	for kind in ["CheckButton", "CheckBox"]:
		t.set_color("font_color", kind, PAPER)
		t.set_color("font_hover_color", kind, Color("fff3d6"))
		t.set_color("font_pressed_color", kind, PAPER_DARK)
		t.set_color("font_disabled_color", kind, Color(0.48, 0.43, 0.35, 0.9))

	# 列表、树与进度条。
	var list_panel := _box(Color(0.055, 0.043, 0.033, 0.88), Color("4d3d2a"), 1, 2, Vector4(5, 5, 5, 5))
	for kind in ["ItemList", "Tree"]:
		t.set_stylebox("panel", kind, list_panel)
		t.set_color("font_color", kind, PAPER)
		t.set_color("font_selected_color", kind, Color("fff3d6"))
		t.set_color("guide_color", kind, Color(0.42, 0.34, 0.24, 0.5))
	var progress_bg := _box(Color("120e0b"), Color("4d3d2a"), 1, 2, Vector4.ZERO)
	var progress_fill := _box(COPPER, COPPER_LIGHT, 0, 2, Vector4.ZERO)
	t.set_stylebox("background", "ProgressBar", progress_bg)
	t.set_stylebox("fill", "ProgressBar", progress_fill)
	t.set_color("font_color", "ProgressBar", PAPER)

	# 滚动条避免使用默认蓝色高亮。
	var scroll := _box(Color("0a2024aa"), Color.TRANSPARENT, 0, 4, Vector4(5,5,5,5))
	var grab := _box(Color("81a89b"), COPPER, 0, 4, Vector4(5,5,5,5))
	var grab_hover := _box(COPPER_LIGHT, COPPER_LIGHT, 0, 2, Vector4.ZERO)
	var grab_pressed := _box(PAPER_DARK, PAPER_DARK, 0, 2, Vector4.ZERO)
	for kind in ["VScrollBar", "HScrollBar"]:
		t.set_stylebox("scroll", kind, scroll)
		t.set_stylebox("grabber", kind, grab)
		t.set_stylebox("grabber_highlight", kind, grab_hover)
		t.set_stylebox("grabber_pressed", kind, grab_pressed)

	return t


static func locale_font() -> FontVariation:
	if _locale_font == null:
		_locale_font = FontVariation.new()
		_locale_font.base_font = system_text()
	return _locale_font


static func apply_language_font(locale: String) -> void:
	var font := locale_font()
	_compact_label_layouts.clear()
	font.variation_face_index = 0
	ThemeDB.fallback_font = font


## Custom-drawn command cards have a fixed footprint. Preserve a readable font
## and mark clipped names explicitly; the hover/long-press card keeps full text.
static func draw_compact_label(canvas: CanvasItem, font: Font, position: Vector2, text: String,
		width: float, font_size: int, color: Color, shadow_offset := Vector2.ZERO,
		shadow_color := Color.TRANSPARENT) -> void:
	var layout: Array
	if font == _locale_font:
		var key := [text, width, font_size]
		layout = _compact_label_layouts.get(key, [])
		if layout.is_empty():
			layout = _fit_compact_label(font, text, width, font_size)
			if _compact_label_layouts.size() >= 512:
				_compact_label_layouts.clear()
			_compact_label_layouts[key] = layout
	else:
		layout = _fit_compact_label(font, text, width, font_size)
	if shadow_color.a > 0.0:
		canvas.draw_string(font, position + shadow_offset, layout[0], HORIZONTAL_ALIGNMENT_CENTER, width, layout[1], shadow_color)
	canvas.draw_string(font, position, layout[0], HORIZONTAL_ALIGNMENT_CENTER, width, layout[1], color)


static func _fit_compact_label(font: Font, text: String, width: float, font_size: int) -> Array:
	var actual_size := font_size
	var text_width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, actual_size).x
	while actual_size > 11 and text_width > width:
		actual_size -= 1
		text_width = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, actual_size).x
	var shown := text
	if text_width > width:
		while not shown.is_empty() and font.get_string_size(shown + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, actual_size).x > width:
			shown = shown.left(shown.length() - 1)
		shown += "…"
	return [shown, actual_size]
