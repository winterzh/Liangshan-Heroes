extends Button
## Battle orders use the same silhouettes and the same hit boxes on every
## touch device. The translated word stays a native Button label, so text
## measurement, ellipsis, touch dispatch and the accessibility name agree.

var command := ""
var number := -1
var gold := Color("e7b970")
var face := Color("f7ecd3")
var shade := Color("13212a")


func configure(source: String, wash: Color, large := true) -> void:
	command = source
	custom_minimum_size = Vector2(96,72) if large else Vector2(72,68)
	focus_mode = Control.FOCUS_NONE
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	gold = Color("f4bf72").lerp(wash.lightened(.59),.34)
	add_theme_font_size_override(&"font_size",22 if large else 18)
	for prop in [&"font_color",&"font_pressed_color",&"font_hover_color",&"font_hover_pressed_color"]:
		add_theme_color_override(prop,face)
	var ink := Color("101e21").lerp(wash,.264 if large else .119)
	shade = Color(ink.darkened(.63),.782)
	for state in [&"normal",&"pressed",&"hover",&"hover_pressed"]:
		var down: bool = state==&"pressed" or state==&"hover_pressed"
		var skin := StyleBoxFlat.new()
		skin.bg_color = Color(ink.lerp(wash,.374 if down else (.087 if state==&"hover" else 0.)),.963)
		skin.border_color = gold if down else Color(wash.lerp(face,.295),.837)
		skin.set_border_width_all(1)
		skin.set_corner_radius_all(6)
		skin.content_margin_top = 31.
		skin.content_margin_bottom = 3.
		skin.content_margin_left = 4.
		skin.content_margin_right = 4.
		skin.shadow_size = 2
		skin.shadow_offset = Vector2(0,2)
		skin.shadow_color = Color(0.,.019,.021,.31)
		add_theme_stylebox_override(state,skin)
	Localize.bind_render(self,_caption)


func _caption() -> String:
	var label: String = Localize.format_text(command, number) if number>=0 else Localize.text(command)
	# The old one-codepoint prefix survives in the locale keys, never as
	# an OS emoji. Don't discard the first letter of a plain translation.
	if label.begins_with(command.left(1)):
		label = label.substr(1).trim_prefix("\ufe0f").strip_edges()
	return label


func change(source: String, count := -1) -> void:
	if command == source and number == count:
		return
	command = source
	number = count
	text = _caption()
	queue_redraw()


func _ink(path: PackedVector2Array, color: Color, width := 1.55) -> void:
	draw_polyline(path,color,width,true)


func _solid(path: PackedVector2Array, color: Color) -> void:
	draw_colored_polygon(path,color)
	draw_polyline(path + PackedVector2Array([path[0]]),color,.76,true)


func _sword(direction: float, steel: Color) -> void:
	var u := Vector2(direction,-1.)
	var v := Vector2(1.,direction)
	_ink([u*-12.,u*-5.],gold,2.3)
	draw_circle(u*-11.,1.58,gold,true,-1.,true)
	_solid([u*-4.-v*1.56,u*7.7-v*1.19,u*12.,u*8.5+v*.877,u*-4.+v*1.56],steel)
	_ink([u*-5.5-v*3.78,u*-4.31,u*-5.5+v*3.78],gold,1.7)


func _crest() -> void:
	var shield := PackedVector2Array([Vector2(0,-12),Vector2(10,-9),Vector2(9.1,1.5),
		Vector2(6,6.7),Vector2(0,12),Vector2(-6,6.7),Vector2(-9.1,1.5),Vector2(-10,-9),Vector2(0,-12)])
	_ink(shield,face,1.95)
	if command=="⛨进攻":
		_solid([Vector2(-5,-.8),Vector2(0,-7),Vector2(5,-.8),Vector2(1.1,-2),
			Vector2(1.1,5),Vector2(-1.1,5),Vector2(-1.1,-2)],gold)
	elif command=="⛨据守":
		for x in [-3.,0.,3.]:_ink([Vector2(x,-5.1),Vector2(x,3.8-absf(x)*.66)],gold,1.59)
		_ink([Vector2(-5,-1.7),Vector2(5,-1.7)],gold)
	elif command=="⛨避战":
		_ink([Vector2(4,-5),Vector2(-2.8,1.6),Vector2(-2.8,-3.7)],gold,2.)
		_ink([Vector2(-2.8,1.6),Vector2(2.4,1.6)],gold,2.)
	else:
		_solid([Vector2(0,-7),Vector2(4.1,-2),Vector2(0,5.1),Vector2(-4.1,-2)],gold)


func _draw() -> void:
	var mid := size.x*.5
	var offset := 1.15 if is_pressed() else 0.
	var origin := Vector2(mid,21.+offset)
	# Short engraved shoulders bracket the symbol without occupying the
	# line below, even for the longer Russian and Spanish captions.
	for x in [-1.,1.]:
		var near := Vector2(mid+x*19.,origin.y)
		var far := Vector2(mid+x*(mid-8.),origin.y)
		draw_line(near,far,Color(gold,.245),1.,true)
		draw_line(near,near+Vector2(x*4.,0.),Color(gold,.456),1.,true)
	draw_set_transform(origin,0.,Vector2.ONE)
	match command.left(1):
		"⚔":
			_sword(-1.,face.lerp(gold,.37))
			_ink([Vector2(-6,6),Vector2(7,-7)],shade,6.)
			_sword(1.,face)
		"■":
			_ink([Vector2(-6,-10),Vector2(6,-10),Vector2(10,-6),Vector2(10,6),Vector2(6,10),
				Vector2(-6,10),Vector2(-10,6),Vector2(-10,-6),Vector2(-6,-10)],face,1.78)
			draw_rect(Rect2(-5,-5,10,10),gold,true,-1.,true)
		"⛨":
			_crest()
		"✕":
			# Carpenter's mallet and a small broken beam.
			_ink([Vector2(-10,9),Vector2(5,-6)],gold,3.4)
			_solid([Vector2(-2,-8),Vector2(3,-12),Vector2(12,-3),Vector2(7,1)],face)
			_ink([Vector2(-1,9),Vector2(3,9),Vector2(5,6),Vector2(7,9),Vector2(12,9)],face,1.8)
			_ink([Vector2(-11,-7),Vector2(-7,-4)],gold)
			_ink([Vector2(-13,-1),Vector2(-9,-.42)],gold)
		"⨯":
			draw_arc(Vector2.ZERO,10.9,.0,TAU,36,gold,1.6,true)
			_ink([Vector2(-4.7,-4.7),Vector2(4.7,4.7)],face,2.22)
			_ink([Vector2(-4.7,4.7),Vector2(4.7,-4.7)],face,2.22)
		"🚪":
			_ink([Vector2(-9,9),Vector2(-9,-7),Vector2(9,-7),Vector2(9,9)],face,2.)
			_ink([Vector2(-13,-7),Vector2(0,-11),Vector2(13,-7)],gold,1.8)
			for y in [-3.,3.]:
				_ink([Vector2(-5,y),Vector2(0,y+5),Vector2(5,y)],gold,2.3)
		"🪄","🚫":
			# Split tally, with the order seal at its centre.
			_ink([Vector2(-6,-7),Vector2(0,-12),Vector2(6,-7),Vector2(6,8),
				Vector2(0,11),Vector2(-6,8),Vector2(-6,-7)],face,1.87)
			_solid([Vector2(-3,-1),Vector2(0,-5),Vector2(3,-1),Vector2(0,3)],gold)
			for side in [-1.,1.]:
				_ink([Vector2(side*9,-5),Vector2(side*9,6)],gold)
			if command.begins_with("🚫"):
				_ink([Vector2(-11,11),Vector2(11,-11)],shade,4.47)
				_ink([Vector2(-11,11),Vector2(11,-11)],Color("ff9572"),2.22)
	draw_set_transform(Vector2.ZERO,0.,Vector2.ONE)
