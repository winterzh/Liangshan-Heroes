extends RefCounted

const DARK := Color("142e30")
const INK := Color("19353a")
const RED := Color("983728")
const PAPER := Color("f7eed9")
const GOLD := Color("e3c18a")
const MILK := Color("fffaed")
const ASH := Color("365754")
const GLAZE := Color("285c5a")
const LACQUER := Color("10282bf5")
const BRASS := Color("cfa96f")
const CELADON := Color("9ccfc0")
static var book: SystemFont
static var brush: SystemFont
static var sans: SystemFont
static var grain: ImageTexture
static var portraits: Dictionary = {}

static func face(style := 0) -> SystemFont:
	if not book:
		book = SystemFont.new()
		book.font_names = PackedStringArray(["Noto Serif SC", "Source Han Serif SC", "SimSun", "Songti SC", "STSong"])
		book.font_weight = 650
		brush = SystemFont.new()
		brush.font_names = PackedStringArray(["KaiTi", "STKaiti", "Kaiti SC", "Noto Serif SC", "SimSun"])
		sans = SystemFont.new()
		sans.font_names = PackedStringArray(["Microsoft YaHei UI", "Microsoft YaHei", "Noto Sans SC", "PingFang SC", "SimHei"])
		sans.font_weight = 500
	return [book, brush, sans][style]

static func box(bg: Color, border: Color = Color.TRANSPARENT, thickness := 0, rounding := 0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(thickness)
	style.set_corner_radius_all(rounding)
	style.anti_aliasing = rounding > 0
	return style

static func at(item: Control, rect: Rect2) -> void:
	item.position = rect.position
	item.size = rect.size

static func layer(parent: Node) -> Control:
	var canvas := CanvasLayer.new()
	parent.add_child(canvas)
	var panel := Control.new()
	canvas.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return panel

static func label(parent: Control, caption: String, px: int, rect: Rect2, color: Color = INK, type := 0, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var el := Label.new()
	el.text = caption
	el.add_theme_font_override("font", face(type))
	el.add_theme_font_size_override("font_size", px)
	el.add_theme_color_override("font_color", color)
	el.horizontal_alignment = align
	el.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	el.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(el)
	at(el, rect)
	return el

static func panel(parent: Control, rect: Rect2, color: Color, outline: Color = Color.TRANSPARENT, width := 0) -> Panel:
	var node := Panel.new()
	node.add_theme_stylebox_override("panel", box(color, outline, width))
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(node)
	at(node,rect)
	return node

static func button(parent: Control, caption: String, rect: Rect2, click: Callable, px := 20, type := 0) -> Button:
	var btn := Button.new()
	btn.text = caption
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_override("font", face(type))
	btn.add_theme_font_size_override("font_size", px)
	for option in ["normal", "pressed", "hover", "hover_pressed", "disabled", "focus"]:
		btn.add_theme_stylebox_override(option, StyleBoxEmpty.new())
	btn.add_theme_color_override("font_color", PAPER)
	btn.add_theme_color_override("font_pressed_color", MILK)
	btn.add_theme_color_override("font_hover_color", GOLD)
	btn.add_theme_color_override("font_hover_pressed_color", GOLD)
	btn.add_theme_color_override("font_disabled_color", Color(PAPER,0.38))
	btn.pressed.connect(click)
	parent.add_child(btn)
	at(btn, rect)
	return btn

static func jade_button(parent: Control, caption: String, rect: Rect2, click: Callable, px := 22, red := false) -> Button:
	var btn := button(parent,caption,rect,click,px)
	var main := RED if red else GLAZE
	btn.add_theme_stylebox_override("normal",box(main, GOLD, 1, 3))
	btn.add_theme_stylebox_override("hover",box(main.lightened(.09), MILK, 1, 3))
	btn.add_theme_stylebox_override("pressed",box(main.darkened(.16), GOLD, 2, 3))
	btn.add_theme_stylebox_override("disabled",box(Color("3d5253"),Color("899583"),1,3))
	btn.add_theme_color_override("font_hover_color", MILK)
	return btn

# 将同一张细纹蒙在漆面和印泥上。独立的固定种子不改变战局或动画的随机数。
static func _grain() -> ImageTexture:
	if grain:
		return grain
	var rng := RandomNumberGenerator.new()
	rng.seed = 7013
	var img := Image.create(192,96,false,Image.FORMAT_RGB8)
	for y in img.get_height():
		var fiber := rng.randf_range(-.018,.018)
		for x in img.get_width():
			var v := rng.randf_range(.84,1.) + fiber
			img.set_pixel(x,y,Color(v,v,v))
	grain = ImageTexture.create_from_image(img)
	return grain

static func _cut(r: Rect2, k: float) -> PackedVector2Array:
	var a := r.position
	var b := r.end
	return PackedVector2Array([
		a+Vector2(k,0),Vector2(b.x-k,a.y),Vector2(b.x,a.y+k),b-Vector2(0,k),
		b-Vector2(k,0),Vector2(a.x+k,b.y),Vector2(a.x,b.y-k),a+Vector2(0,k)])

static func outline(item: CanvasItem, r: Rect2, edge: Color, cut := 4., line_width := 1.15) -> void:
	var points := _cut(r,cut)
	points.append(points[0])
	item.draw_polyline(points,edge,line_width,true)

static func wash(item: CanvasItem, r: Rect2, top: Color, base: Color, cut := 4.) -> void:
	var points := _cut(r,cut)
	var uv := PackedVector2Array()
	var tint := PackedColorArray()
	for v in points:
		var p := (v-r.position)/r.size
		uv.append(p)
		tint.append(top.lerp(base,p.y))
	item.draw_polygon(points,tint,uv,_grain())

# 内层回纹只落在四角，避免把狭窄的行切成密集的小格。
static func frame(item: CanvasItem, r: Rect2, base := LACQUER, edge := BRASS, big := false) -> void:
	var k := 11. if big else 7.
	item.draw_colored_polygon(_cut(Rect2(r.position+Vector2(1,4),r.size),k),Color("05151665"))
	wash(item,r,base.lightened(.05),base.darkened(.06),k)
	outline(item,r,edge,k,1.3)
	outline(item,r.grow(-4.),Color(edge,.36),k-2.)
	var length := 31. if big else 16.
	for d in [Vector2.ONE,Vector2(-1,1),Vector2(-1,-1),Vector2(1,-1)]:
		var p: Vector2 = r.get_center()-r.size*.5*d
		var hook := PackedVector2Array([
			p+Vector2(length,4)*d,p+Vector2(k+2.,4)*d,
			p+Vector2(k+2.,k+2.)*d,p+Vector2(4,k+2.)*d,p+Vector2(4,length)*d])
		item.draw_polyline(hook,edge,1.3,true)
		if big:
			item.draw_polyline(PackedVector2Array([
				p+Vector2(39,9)*d,p+Vector2(20,9)*d,p+Vector2(20,20)*d,
				p+Vector2(9,20)*d,p+Vector2(9,39)*d]),Color(edge,.66),1.3,true)

static func diamond(item: CanvasItem, p: Vector2, reach: float, color: Color) -> void:
	item.draw_colored_polygon(PackedVector2Array([
		p+Vector2.LEFT*reach,p+Vector2.UP*reach,p+Vector2.RIGHT*reach,p+Vector2.DOWN*reach]),color)

static func rule(item: CanvasItem, p: Vector2, width: float, tint: Color, center := .5) -> void:
	var mid := p+Vector2.RIGHT*width*center
	item.draw_line(p,mid-Vector2(10,0),tint,1.3,true)
	item.draw_line(mid+Vector2(10,0),p+Vector2.RIGHT*width,tint,1.3,true)
	diamond(item,mid,4.4,tint)
	for side in [-1,1]:
		diamond(item,mid+Vector2(9*side,0),2.4,tint)

static func type_in(item: CanvasItem, value: String, r: Rect2, px: int, color: Color, style := 2, align := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var font := face(style)
	var start := Vector2(r.position.x,r.get_center().y+(font.get_ascent(px)-font.get_descent(px))*.5).round()
	item.draw_string(font,start,value,align,r.size.x,px,color)

static func keycap(item: CanvasItem, r: Rect2, shortcut: String, tint := GOLD, px := 15, back := Color("071c216c")) -> void:
	item.draw_colored_polygon(_cut(r,2.5),back)
	outline(item,r,Color(tint,tint.a*.55),2.5,1.)
	type_in(item,shortcut,r,px,tint)

static func portrait(item: CanvasItem, texture: Texture2D, r: Rect2, chosen: bool, alive := true) -> void:
	var light := Color("e3bc7b") if chosen else Color("9bb8a6")
	item.draw_circle(r.get_center(),r.size.x*.46,Color(light,.23),true,-1.,true)
	item.draw_arc(r.get_center(),r.size.x*.46,2.76,6.61,38,Color(light,.75),1.4,true)
	item.draw_texture_rect(texture,r,false,Color.WHITE if alive else Color("797b78"))

# 原图未带缩略层。保留导入设置，只为小尺寸菜单头像在内存里生成缩略层。
static func portrait_texture(id: String) -> Texture2D:
	if not portraits.has(id):
		var source: Texture2D = load("res://ui/portraits/%s.png"%id)
		var pixels := source.get_image()
		if pixels and not pixels.has_mipmaps() and pixels.generate_mipmaps()==OK:
			portraits[id] = ImageTexture.create_from_image(pixels)
		else:
			portraits[id] = source
	return portraits[id]

# 一笔横扫，边缘断续的飞白随笔画一起缩放。
static func swash(item: CanvasItem, r: Rect2, tint: Color) -> void:
	var spine := PackedVector2Array()
	for p in [Vector2(.04,.09),Vector2(.6,.015),Vector2(1.,.06),Vector2(.958,.22),
			Vector2(.995,.24),Vector2(.94,.72),Vector2(.978,.76),Vector2(.93,.92),
			Vector2(.57,.96),Vector2(.018,.97),Vector2(.041,.85),Vector2(0.,.83),
			Vector2(.026,.42),Vector2(.005,.38)]:
		spine.append(r.position+r.size*p)
	item.draw_colored_polygon(spine,tint)
	for y in [.05,.145,.82,.963]:
		var p := r.position+Vector2(0,r.size.y*y)
		item.draw_line(p+Vector2(r.size.x*.045,0),p+Vector2(r.size.x*.988,-1.7),Color(tint,tint.a*.72),1.2,true)

# 远山收在几道水纹里，山脚留白随画幅横向淡出。
static func hills(item: CanvasItem, rect: Rect2, ink: Color, sun: Color) -> void:
	var origin := rect.position
	var span := rect.size
	item.draw_circle(origin+span*Vector2(.69,.4),span.y*.30,sun,true,-1.,true)
	for layer in 3:
		var points := PackedVector2Array()
		var colors := PackedColorArray()
		for i in 102:
			var t := i/101.
			var profile := sin(PI*t)
			var y := .89-profile*(.32-.088*layer+.14*sin(t*15.+4.*layer)+.077*sin(t*32.+layer)+.04*sin(t*51.)+.017*sin(i*2.))
			points.append(origin+Vector2(t,y)*span)
			colors.append(Color(ink,ink.a*profile*(.28+layer*.16)))
		points.append(origin+span)
		points.append(origin+Vector2(0,span.y))
		colors.append(Color(ink,0.))
		colors.append(Color(ink,0.))
		item.draw_polygon(points,colors)
	for i in 6:
		var start := origin+span*Vector2(.18+.05*i,.94+.037*i)
		item.draw_line(start,start+Vector2(span.x*(.62-.08*i),0),Color(ink,ink.a*.22),1.1,true)
	for bird in [Vector3(.5,.33,.086),Vector3(.595,.23,.064),Vector3(.402,.398,.045)]:
		var p := origin+span*Vector2(bird.x,bird.y)
		var w: float = span.x*bird.z
		item.draw_colored_polygon(PackedVector2Array([
			p+Vector2(-.55,-.18)*w,p+Vector2(-.25,-.16)*w,p+Vector2(0,-.04)*w,
			p+Vector2(.21,-.23)*w,p+Vector2(.5,-.27)*w,p+Vector2(.27,-.17)*w,
			p+Vector2(.0,.08)*w,p+Vector2(-.25,-.08)*w]),ink)
