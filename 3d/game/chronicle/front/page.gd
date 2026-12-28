extends Control
## 一页只能挂在总入口下。页面不持有模拟对象，不处理存档。
const Ink = preload("res://ui/ink.gd")
const Touch = preload("res://scripts/touch_shell.gd")
const Phrases = preload("res://chronicle/front/phrases.gd")
const PAGE := Vector2(1600,900)
const BACK := Color("122d30fb")
const INK := Color("152f32")
const PAPER := Color("faf0d9")
const GOLD := Color("ecca8c")
const QUIET := Color("bfd6cc")
const JADE := Color("8ddcbc")
const RED := Color("a63723")
const SEAL := preload("res://ui/seal.svg")
var home: Control
var body := Control.new()
var catalog
var data: Dictionary
var prefs: Dictionary
var settings: Dictionary
var current := ""
var focus_key := ""
var nodes: Dictionary = {}
var compact := false
var touch_ui := false
var touch_phone := false
var heading := ""
var subheading := ""
var locale: Node

func mount(owner_node: Control) -> void:
	home = owner_node
	touch_ui = Touch.enabled()
	touch_phone = touch_ui and Touch.phone()
	locale = home.get_node_or_null("/root/Localize")
	data = home.data
	catalog = home.catalog
	settings = home.settings
	prefs = home.prefs
	current = home.page

func manual_order() -> String:
	var level:=clampi(int(settings.get("auto_micro_level",0)),0,2)
	return words(["托管关闭","弱托管","强托管"][level])

func words(source: String) -> String:
	return DesktopHost.hint(Phrases.localized(locale,source))

func fit(value: String, width: float, px: int, face := 0, minimum := 15) -> int:
	var font := Ink.face(face)
	var length := font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	if length<=width:return px
	var size_px:=clampi(floori(width*px/maxf(1.,length)),minimum,px)
	while size_px>minimum and font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px).x>width:
		size_px-=1
	return size_px

# Allocate a common font size first, then let longer translations borrow spare space.
func line_widths(captions:Array,total:float,preferred:int,face:int,minimum:=14)->Array:
	var font:=Ink.face(face)
	var widths:Array=[]
	var used:=0.
	for point in range(preferred,minimum-1,-1):
		widths.clear()
		used=0.
		for caption in captions:
			var width:=ceilf(font.get_string_size(str(caption),HORIZONTAL_ALIGNMENT_LEFT,-1,point).x)+16.
			widths.append(width)
			used+=width
		if used<=total:break
	var pad:=maxf(0.,floorf((total-used)/captions.size()))
	var scale:=minf(1.,total/maxf(used,1.))
	var remain:=total
	for i in widths.size():
		widths[i]=floorf(widths[i]*scale)+pad if i+1<widths.size() else remain
		remain-=float(widths[i])
	return widths

func draw_name(target:Button,caption:String,area:Rect2,px:int,tone:Color,face:int,alignment:=HORIZONTAL_ALIGNMENT_CENTER)->void:
	var point:=fit(caption,area.size.x-1.,px,face,14)
	var visible_name:=game_title(caption,area.size.x,point,face)
	Ink.type_in(target,visible_name,area,point,tone,face,alignment)

# Keep the distinguishing suffix on custom games and named copies.
func game_title(value:String, width:float, px:int, face:=2) -> String:
	if fit(value,width,px,face,1)==px:return value
	var lo:=1
	var hi:=value.length()-1
	var short:="…"
	while lo<=hi:
		var count:=(lo+hi)>>1
		var tail:=mini(8,ceili(count*.35))
		var candidate:=value.left(count-tail)+"…"+value.right(tail)
		if fit(candidate,width,px,face,1)==px:
			short=candidate
			lo=count+1
		else:hi=count-1
	return short

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	body.mouse_filter = MOUSE_FILTER_IGNORE
	body.size = PAGE
	add_child(body)
	body.draw.connect(_base)
	resized.connect(_center)
	get_window().size_changed.connect(_center)
	_center()
	build()
	_focus.call_deferred()

func safe_area() -> Rect2:
	if not touch_ui:return Rect2(Vector2.ZERO,size)
	var pad := Touch.safe(get_viewport())
	var available := size - Vector2(pad.x+pad.z,pad.y+pad.w)
	return Rect2(Vector2(pad.x,pad.y),available.max(Vector2.ONE))

# Fit the paper, excluding only the unpainted desktop border. Preserve a single
# coordinate system for chapter markers, input regions and custom-drawn charts.
func fit_sheet(region: Rect2) -> void:
	var usable := safe_area().grow(-6.)
	var k := maxf(.1,minf(usable.size.x/region.size.x,usable.size.y/region.size.y))
	body.scale = Vector2.ONE*k
	body.position = (usable.get_center()-region.get_center()*k).round()

func _center() -> void:
	if touch_ui:
		fit_sheet(Rect2(54,40,1492,820) if current!="home" else Rect2(Vector2.ZERO,PAGE))
	else:
		body.position = ((size-PAGE)*.5).round()
		compact = get_window().size.x<=1120 or get_window().size.y<=630
	queue_redraw()
	body.queue_redraw()

func _focus() -> void:
	if not is_inside_tree() or touch_ui:
		return
	if nodes.has(focus_key) and is_instance_valid(nodes[focus_key]) and nodes[focus_key].is_visible_in_tree():
		nodes[focus_key].grab_focus()

func build() -> void:
	pass

func back() -> bool:
	return false

func handle_key(_event: InputEventKey) -> bool:
	return false

func _draw() -> void:
	if current!="home":
		draw_rect(Rect2(Vector2.ZERO,size),Color("081c2086"))

func _base() -> void:
	if current!="home":
		var folio:=Rect2(58,47,1484,806)
		for i in [15.,8.,4.]:
			body.draw_rect(Rect2(folio.position+Vector2(0,5),folio.size).grow(i),Color("05171c1e"))
		folio_wash(folio,Color("203c3d"),Color("102a2e"))
		# The heading and chapter details sit on a single roll, with a narrow binding edge.
		body.draw_rect(Rect2(58,47,4,806),Color("071e23a2"))
		body.draw_line(Vector2(63,49),Vector2(63,850),Color("d1b77c33"),1.,true)
		body.draw_texture_rect(SEAL,Rect2(92,73,34,34),false)
		Ink.type_in(body,heading,Rect2(141,61,326,57),fit(heading,320,35,1),GOLD,1,HORIZONTAL_ALIGNMENT_LEFT)
		if subheading!="":
			Ink.type_in(body,subheading,Rect2(484,64,829,53),fit(subheading,825,22 if touch_ui else 19,2),QUIET,2,HORIZONTAL_ALIGNMENT_LEFT)
		body.draw_line(Vector2(92,130),Vector2(1505,130),Color("bed2bf54"),1.,true)
		body.draw_line(Vector2(92,130),Vector2(144,130),Color("c2a676"),2.,true)
	paint()

func paint() -> void:
	pass

func folio_wash(r:Rect2,top:Color,bottom:Color)->void:
	# Keep noise from the seal-size ink texture below body text contrast on a full sheet.
	Ink.wash(body,r,top,bottom,2.)
	var a:=Color(top,.91)
	var b:=Color(bottom,.91)
	body.draw_polygon(PackedVector2Array([r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)]),
		PackedColorArray([a,a,b,b]))

func footer_line(y:=740.)->void:
	body.draw_line(Vector2(92,y),Vector2(1505,y),Color("86a69655"),1.,true)

func header(title: String, detail := "") -> void:
	heading = words(title)
	subheading = words(detail)
	button("Back","返回",Rect2(1338,56,172,67) if touch_ui else Rect2(1350,70,160,40),
		home.back,"flat" if touch_ui else "quiet",false,"Esc",null,19)
	body.queue_redraw()

func at(key: String) -> Control:
	return nodes.get(key)

func refresh(key := "") -> void:
	home.refresh(key)

func go(where: String) -> void:
	home.go(where)

func portrait(key: String, area: Rect2, parent: Control = null) -> Control:
	var art := get_node_or_null("/root/Art")
	if not art or key in ["","narrator"]:
		return null
	var texture := art.call("ui_portrait_texture",key) as Texture2D
	if texture==null:
		return null
	var face := Control.new()
	face.mouse_filter = MOUSE_FILTER_IGNORE
	(parent if parent else body).add_child(face)
	Ink.at(face,area)
	face.draw.connect(_draw_face.bind(face,texture))
	return face

func skill_timing(skill: Dictionary) -> String:
	var seconds := String.num(float(skill.get("cd",0)),2).trim_suffix(".0")+" s"
	if skill.get("passive",false):
		if skill.get("effect",{}).has("tide_bonus"):
			var tiers:=PackedStringArray()
			for cd in skill.get("cd_ranks",[skill.cd]):
				tiers.append(String.num(float(cd),2).trim_suffix(".0"))
			return words("被动")+" · "+"/".join(tiers)+" s"
		if skill.get("effect",{}).has("active_kind"):
			return words("被动")+" + "+seconds
		return words("被动")
	return words("冷却")+"  "+seconds

func _draw_face(target: Control, image: Texture2D) -> void:
	if UITheme.is_sigil(image):
		target.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		UITheme.disk(target,image,Rect2(Vector2.ZERO,target.size))
		return
	var mid := target.size*.5
	var radius := minf(mid.x,mid.y)
	UITheme.disk(target,image,Rect2(Vector2.ZERO,target.size))
	target.draw_arc(mid,radius+3.,-PI*.84,PI*.84,60,Color("dabc8599"),1.6,true)

func scroll(key: String, r: Rect2, inner_height := 0.) -> Control:
	var box := ScrollContainer.new()
	box.name = key
	nodes[key] = box
	body.add_child(box)
	Ink.at(box,r)
	box.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	box.follow_focus = not touch_ui
	if touch_ui:box.scroll_deadzone = 13
	var bar := box.get_v_scroll_bar()
	bar.custom_minimum_size.x = 13.
	var track := Ink.box(Color("0b2226"),Color("395950"),1,4)
	track.set_content_margin_all(6.)
	bar.add_theme_stylebox_override("scroll",track)
	bar.add_theme_stylebox_override("scroll_focus",track)
	var handle := Ink.box(Color("8cada0"),Color.TRANSPARENT,0,4)
	handle.set_content_margin_all(6.)
	bar.add_theme_stylebox_override("grabber",handle)
	bar.add_theme_stylebox_override("grabber_highlight",Ink.box(Ink.BRASS,Color.TRANSPARENT,0,4))
	bar.add_theme_stylebox_override("grabber_pressed",Ink.box(GOLD,Color.TRANSPARENT,0,4))
	var content := Control.new()
	content.custom_minimum_size = Vector2(r.size.x-22,inner_height)
	box.add_child(content)
	return content

func clear_children(node: Node) -> void:
	for c in node.get_children():
		nodes.erase(String(c.name))
		node.remove_child(c)
		c.queue_free()

func label(value: String, area: Rect2, px := 21, color := PAPER, style := 2,
		align := HORIZONTAL_ALIGNMENT_LEFT, parent: Control = null, wrap := false) -> Label:
	var holder := body if not parent else parent
	var translated := words(value)
	if touch_ui and not wrap and area.size.y>=33.:
		px = maxi(px,22 if touch_phone else 21)
	var defense:=current in ["defense","defense_briefing","defense_records","defense_report","economy","custom"]
	if defense and compact and not wrap and area.size.y>=34.:
		px=maxi(px,20)
	var point := px if wrap else fit(translated,area.size.x,px,style,mini(px,16))
	var el := Ink.label(holder,translated,point,area,color,style,align)
	if point<px:
		el.tooltip_text = translated
		if defense and not wrap and Ink.face(style).get_string_size(translated,HORIZONTAL_ALIGNMENT_LEFT,-1,point).x>area.size.x:
			el.mouse_filter=MOUSE_FILTER_PASS
	el.clip_text = true
	if wrap:
		el.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		el.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		el.add_theme_constant_override("line_spacing",5)
	else:
		el.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	el.size = area.size
	return el

func text_block(parent: Control, value: String, x: float, y: float, width: float, px := 20,
		color := PAPER, face := 2) -> float:
	if value.is_empty():
		return y
	if touch_ui:px = maxi(px,24 if touch_phone else 22)
	var font := Ink.face(face)
	var height := font.get_multiline_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,width-2,px).y
	var lines := maxi(1,ceili(height/font.get_height(px)))
	var h := ceilf(height+lines*6.+2.)
	var el := label(value,Rect2(x,y,width,h),px,color,face,HORIZONTAL_ALIGNMENT_LEFT,parent,true)
	el.clip_text = false
	el.size.y = el.get_combined_minimum_size().y
	return y+el.size.y

func rule(x: float, y: float, length: float, color := Color("54716c"), parent: Control = null) -> void:
	Ink.panel(parent if parent else body,Rect2(x,y,length,1.4),color)

func section(text: String, x: float, y: float, width: float, parent: Control = null) -> Label:
	var el := label(text,Rect2(x+14,y,width-14,38),21,GOLD,0,HORIZONTAL_ALIGNMENT_LEFT,parent)
	Ink.panel(parent if parent else body,Rect2(x,y+11,3,16),Color("de7655"))
	return el

func _desktop_button(key:String, area:Rect2, kind:String, caption:String, px:int)->Rect2:
	if current in ["home","codex"] or kind in ["entry","row"]:
		return area
	var height:=45. if kind=="red" else 39.
	if compact:height+=4.
	var width:=area.size.x
	if area.position.y>=733. and width>212. and kind in ["red","flat"]:
		var margin:=92. if kind=="red" or key=="Guide" else 44.
		var target:=Ink.face(0).get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x+margin
		width=minf(width,maxf(target,ceilf(width*.84)))
	var result:=Rect2(Vector2.ZERO,Vector2(width,minf(height,area.size.y)))
	result.position=(area.get_center()-result.size*.5).round()
	if kind=="red" and area.end.x>=1470.:result.position.x=area.end.x-width
	if kind=="flat" and area.position.x<=106.:result.position.x=area.position.x
	return result

func button(key: String, value: String, r: Rect2, click: Callable, kind := "flat",
		chosen := false, note := "", parent: Control = null, px := 21) -> Button:
	var holder := body if not parent else parent
	var caption:=words(value)
	# Empty captions are charts, hand-painted tiles or portrait targets.
	if touch_ui:
		if kind!="entry" and r.size.y>=44.:px = maxi(px,25 if touch_phone else 23)
		if note in ["Esc","ESC","Enter","F1","回车","空格"]:note = ""
	elif current not in ["home","codex"] and kind!="entry" and caption not in ["","‹","›"]:
		if kind=="row":px=mini(px,22)
		elif kind=="red":px=mini(px,22)
		else:px=mini(px,20)
		r=_desktop_button(key,r,kind,caption,px)
	# Apply the fixed bounds before assigning the caption. A long translation
	# would otherwise enlarge the hit target into the neighbouring control.
	var btn := Ink.button(holder,"",r,_activate.bind(click))
	btn.name = key
	btn.focus_mode = Control.FOCUS_ALL
	btn.clip_text = true
	btn.text = caption
	var detail:=words(note)
	if kind=="row":
		var span:=r.size.x-44.
		if fit(btn.text,span,px,2 if detail=="" else 0,1)<15 or (detail!="" and fit(detail,span,17,2,1)<15):
			btn.tooltip_text=btn.text+("\n"+detail if detail!="" else "")
	elif kind!="entry":
		var width:=r.size.x-18.
		if detail!="":width-=maxf(31.,detail.length()*12.+14.)+8.
		if fit(btn.text,width,px,0,1)<15:
			btn.tooltip_text=btn.text
	btn.set_meta("chosen",chosen)
	btn.set_meta("note",detail)
	btn.set_meta("kind",kind)
	btn.set_meta("px",px)
	for prop in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color","font_disabled_color","font_focus_color"]:
		btn.add_theme_color_override(prop,Color.TRANSPARENT)
	btn.draw.connect(_paint_button.bind(btn))
	btn.focus_entered.connect(btn.queue_redraw)
	btn.focus_exited.connect(btn.queue_redraw)
	if not touch_ui and current not in ["home","codex"] and kind!="entry":
		btn.mouse_entered.connect(_roll.bind(btn,1.))
		btn.mouse_exited.connect(_roll.bind(btn,0.))
	nodes[key] = btn
	return btn

func _roll(btn:Button,target:float)->void:
	if btn.disabled or not btn.is_inside_tree():return
	var old:Tween=btn.get_meta("fade") if btn.has_meta("fade") else null
	if old and old.is_valid():old.kill()
	var move:=btn.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	btn.set_meta("fade",move)
	move.tween_method(_shade.bind(btn),float(btn.get_meta("glow",0.)),target,.105)

func _shade(amount:float,btn:Button)->void:
	if not is_instance_valid(btn):return
	btn.set_meta("glow",amount)
	btn.queue_redraw()

func _activate(click: Callable) -> void:
	if home.busy or not is_visible_in_tree():
		return
	home.tap()
	click.call()

func choose(key: String, value: bool) -> void:
	if is_instance_valid(at(key)):
		at(key).set_meta("chosen",value)
		at(key).queue_redraw()

func _paint_button(btn: Button) -> void:
	var r := Rect2(Vector2.ZERO,btn.size)
	var style: String = btn.get_meta("kind")
	var px: int = btn.get_meta("px")
	var chosen: bool = btn.get_meta("chosen")
	var note: String = btn.get_meta("note")
	var over := not btn.disabled and (bool(btn.get_meta("touch_held",false)) if touch_ui else btn.is_hovered())
	var held := over and (touch_ui or btn.button_pressed)
	var focused := not touch_ui and btn.has_focus() and not btn.disabled
	if style=="entry":
		_draw_entry(btn,r,over,focused,held)
		return
	var pulse:=1. if held and touch_ui else (float(btn.get_meta("glow",0.)) if not btn.disabled else 0.)
	var tone:=PAPER if not btn.disabled else Color("92a6a1")
	var dy:=1. if held else 0.
	if style=="row":
		if chosen or over or pulse>.001 or focused:
			var accent:=Color("317063") if chosen else Color("648f83")
			var tint:=Color(accent,(.6 if chosen else .09)+pulse*.17)
			_fade_across(btn,r,tint,Color(tint,.09 if chosen else 0.))
			var spot:=GOLD if chosen else JADE
			if chosen or focused:
				btn.draw_rect(Rect2(1,4,3,r.size.y-8),spot)
			if chosen:tone=Color("f6d9a1")
		else:
			btn.draw_line(Vector2(17,r.end.y-1),Vector2(r.end.x-17,r.end.y-1),Color("87b5a92e"),1.,true)
		var offset:=18.+pulse*3.
		var span:=r.size.x-offset-15.
		if note=="":
			Ink.type_in(btn,btn.text,Rect2(offset,dy,span,r.size.y),fit(btn.text,span,px,2),tone,2,HORIZONTAL_ALIGNMENT_LEFT)
		else:
			Ink.type_in(btn,btn.text,Rect2(offset,3+dy,span,r.size.y*.5),fit(btn.text,span,px),tone,0,HORIZONTAL_ALIGNMENT_LEFT)
			var note_px:=19 if current in ["defense","defense_records"] else 17
			if touch_ui:note_px = 20
			Ink.type_in(btn,note,Rect2(offset,r.size.y*.49+dy,span,r.size.y*.43),fit(note,span,note_px,2),PAPER if chosen else QUIET,2,HORIZONTAL_ALIGNMENT_LEFT)
	else:
		var width:=r.size.x-12.
		var left:=6.
		if style=="red":
			var lacquer:=Color("a23b29") if not btn.disabled else Color("2a4243")
			lacquer=lacquer.darkened(.12) if held else lacquer.lightened(pulse*.13)
			Ink.wash(btn,r,lacquer.lightened(.035),lacquer.darkened(.055),2.)
			btn.draw_line(Vector2(4,1),Vector2(r.end.x-4,1),Color("f0ba827a"),1.,true)
			if not btn.disabled:
				tone=Color("fff5dc")
		elif style=="switch":
			var active:=chosen and not btn.disabled
			var track:=Color("66c1a5") if active else Color("486962")
			var knob:=Color("16342e") if active else PAPER
			var outer:=Vector2(19,r.get_center().y+dy)
			if btn.disabled:track=Color("334948")
			var border:=Color(GOLD,pulse*.7)
			btn.draw_line(outer,outer+Vector2(21,0),track,20.)
			for end in [outer,outer+Vector2(21,0)]:
				btn.draw_circle(end,10.,track,true,-1.,true)
			var center:=outer+Vector2(21 if active else 0,0)
			btn.draw_circle(center,7.,knob if not btn.disabled else tone,true,-1.,true)
			btn.draw_arc(center,11.,0.,TAU,30,border,1.,true)
			width-=61.
			left+=61.
			if active:tone=JADE
			elif not btn.disabled:tone=QUIET
		elif style=="quiet":
			if not btn.disabled:tone=GOLD if over or focused else QUIET
			if pulse>.001:
				var gap:=r.size.x*.5*(1.-.74*pulse)
				btn.draw_line(Vector2(gap,r.end.y-1),Vector2(r.end.x-gap,r.end.y-1),Color(GOLD,pulse*.65),1.,true)
		elif style=="tab":
			var fill:=Color("4c8677") if chosen else Color("75a899")
			btn.draw_rect(r,Color(fill,(.37 if chosen else .073)+pulse*.12))
			if chosen:
				btn.draw_line(Vector2(0,r.end.y-1),Vector2(r.end.x,r.end.y-1),JADE,2.,true)
				if not btn.disabled:tone=Color("bdf6d7")
			elif not btn.disabled:tone=PAPER if over else QUIET
		else:
			var ink:=Color("315450") if not btn.disabled else Color("203c3a")
			ink=ink.darkened(.1) if held else ink.lightened(pulse*.09)
			btn.draw_rect(r,ink)
			if chosen:btn.draw_rect(Rect2(0,r.size.y-2,r.size.x,2),GOLD)
		if note!="":
			var w:=maxf(29.,Ink.face(2).get_string_size(note,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+12.)
			var cap:=Rect2(r.size.x-w-10,r.get_center().y-11+dy,w,23)
			btn.draw_rect(cap,Color("081f244d"))
			Ink.type_in(btn,note,cap,15,PAPER if style=="red" else GOLD,2)
			width-=w+6.
		var face:=0 if style=="red" or style=="flat" else 2
		var align:=HORIZONTAL_ALIGNMENT_LEFT if style=="switch" else HORIZONTAL_ALIGNMENT_CENTER
		Ink.type_in(btn,btn.text,Rect2(left,dy,width,r.size.y),fit(btn.text,width,px,face),tone,face,align)
	if focused and not over and style!="row":
		var focus_color:=PAPER if style=="red" else GOLD
		for side in [-1,1]:
			var x:=r.get_center().x+(r.size.x*.5-4)*float(side)
			btn.draw_line(Vector2(x,r.get_center().y-7),Vector2(x,r.get_center().y+7),Color(focus_color,.82),1.6,true)

func _fade_across(target:CanvasItem,r:Rect2,edge:Color,tail:Color)->void:
	target.draw_polygon(PackedVector2Array([r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)]),
		PackedColorArray([edge,tail,tail,edge]))

func _draw_entry(_btn: Button, _r: Rect2, _over: bool, _focused: bool, _held: bool) -> void:
	pass

func input(key: String, value: String, r: Rect2, prompt := "", parent: Control = null, limit := 96) -> LineEdit:
	var field := LineEdit.new()
	field.name = key
	field.max_length = limit
	field.text = value
	field.placeholder_text = words(prompt)
	field.clear_button_enabled = true
	_edit_theme(field)
	(parent if parent else body).add_child(field)
	Ink.at(field,r)
	nodes[key] = field
	if touch_ui and r.position.y>280.:
		touch_text(field,prompt if prompt!="" else "跳至")
	return field

func touch_text(field: Control, title: String) -> void:
	field.virtual_keyboard_enabled = false
	field.set_meta("touch_text",_edit_text.bind(field,words(title)))

func _edit_text(field: Control, title: String) -> void:
	if has_node("TouchText") or not field.editable or not is_visible_in_tree():return
	var editor = load("res://chronicle/front/touch_text.gd").new()
	editor.name = "TouchText"
	editor.target = field
	editor.heading = title
	add_child(editor)

func _edit_theme(field: LineEdit) -> void:
	field.add_theme_font_override("font",Ink.face(2))
	field.add_theme_font_size_override("font_size",24 if touch_ui else 20)
	field.add_theme_color_override("font_color",PAPER)
	field.add_theme_color_override("font_placeholder_color",Color("93ada2"))
	field.add_theme_color_override("caret_color",GOLD)
	field.add_theme_color_override("selection_color",Color("977136"))
	for style in ["normal","focus","read_only"]:
		var frame := Ink.box(Color("0a2227"),GOLD if style=="focus" else Color("728c7b"),1,3)
		frame.content_margin_left = 12
		frame.content_margin_right = 12
		frame.content_margin_top = 4
		frame.content_margin_bottom = 4
		field.add_theme_stylebox_override(style,frame)

func number(key: String, value: float, lo: float, hi: float, step: float, r: Rect2, change: Callable,
		parent: Control = null) -> SpinBox:
	var n := SpinBox.new()
	n.name = key
	n.min_value = lo
	n.max_value = hi
	n.step = step
	n.value = value
	n.update_on_text_changed = true
	n.alignment = HORIZONTAL_ALIGNMENT_CENTER
	if touch_ui:
		n.get_line_edit().virtual_keyboard_enabled = false
		n.set_meta("touch_number",_edit_number.bind(n))
	_edit_theme(n.get_line_edit())
	n.value_changed.connect(change)
	n.add_theme_constant_override("buttons_width",28)
	(parent if parent else body).add_child(n)
	Ink.at(n,r)
	nodes[key] = n
	return n

func _edit_number(n: SpinBox) -> void:
	if has_node("TouchAmount") or not n.editable or not is_visible_in_tree():return
	var editor = load("res://chronicle/front/touch_amount.gd").new()
	editor.name = "TouchAmount"
	editor.target = n
	add_child(editor)

func slider(key: String, value: float, lo: float, hi: float, step: float, r: Rect2, change: Callable,
		parent: Control = null) -> HSlider:
	var s := HSlider.new()
	s.name = key
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.value = value
	s.scrollable = false
	s.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var track := Ink.box(Color("50726a"),Color.TRANSPARENT,0,2)
	track.set_content_margin_all(5. if touch_ui else 3.)
	s.add_theme_stylebox_override("slider",track)
	for prop in ["grabber_area","grabber_area_highlight"]:
		s.add_theme_stylebox_override(prop,Ink.box(GOLD,Color.TRANSPARENT,0,2))
	if touch_ui:
		for prop in ["grabber","grabber_highlight","grabber_disabled"]:
			var empty := PlaceholderTexture2D.new()
			empty.size = Vector2(24,24)
			s.add_theme_icon_override(prop,empty)
		s.draw.connect(_draw_thumb.bind(s))
	s.value_changed.connect(change)
	(parent if parent else body).add_child(s)
	Ink.at(s,r)
	nodes[key] = s
	return s

func _draw_thumb(s: HSlider) -> void:
	var ratio := 1.-s.ratio if s.is_layout_rtl() else s.ratio
	var center := Vector2(12.+(s.size.x-24.)*ratio,s.size.y*.5)
	var r := minf(16.,s.size.y*.45)
	s.draw_circle(center,r+1.,INK,true,-1.,true)
	s.draw_circle(center,r,GOLD if s.editable else QUIET,true,-1.,true)
	s.draw_circle(center,r*.47,INK,true,-1.,true)
