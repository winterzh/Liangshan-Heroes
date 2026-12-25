extends RefCounted
## PC battle panels. Keep actual Button nodes and signal ownership in the battle HUD.
const Ink=preload("res://ui/ink.gd")
const Seal=preload("res://ui/seal.svg")
const PAPER:=Color("f7eedb")
const GOLD:=Color("e5c58f")
const TEAL:=Color("9fe0c5")
const SOFT:=Color("bfd2cb")
const RUST:=Color("a5412e")

static func sheet(host:Control,margin:=23.,stamp:=true)->void:
	var r:=Rect2(Vector2.ZERO,host.size).grow(margin)
	UITheme.surface(host,r,Color("122d30fc"),4,16,Color("97bca52f"))
	host.draw_rect(Rect2(r.position,Vector2(3,r.size.y)),Color("72978254"))
	host.draw_line(r.position+Vector2(5,1),r.position+Vector2(5,r.size.y-1),Color("cba6665e"),1.,true)
	if stamp:
		host.draw_texture_rect(Seal,Rect2(3,7,23,23),false)
		host.draw_line(Vector2(0,41),Vector2(host.size.x,41),Color("d1ce9e4a"),1.,true)

static func box(bg:Color,edge:Color=Color.TRANSPARENT,side:=false)->StyleBoxFlat:
	var b:=StyleBoxFlat.new()
	b.bg_color=bg
	b.border_color=edge
	b.set_corner_radius_all(2)
	b.content_margin_left=12.
	b.content_margin_right=12.
	b.content_margin_top=2.
	b.content_margin_bottom=2.
	if side:b.border_width_left=3
	else:b.border_width_bottom=1
	return b

static func preferences_theme()->Theme:
	# Only override the home menu popups. The custom painted buttons keep
	# their own typeface and spacing. Use the same opaque ink as the HUD.
	var result:=Theme.new()
	var shared:=UITheme.shared()
	result.set_stylebox("panel","TooltipPanel",shared.get_stylebox("panel","TooltipPanel"))
	result.set_color("font_color","TooltipLabel",PAPER)
	result.set_font_size("font_size","TooltipLabel",14)
	return result

static func choices(menu:PopupMenu)->void:
	var panel:=UITheme.panel_style(Color("10282a"),Color("648579"),1,4)
	panel.set_content_margin_all(5.)
	panel.shadow_color=Color("00000073")
	panel.shadow_size=5
	menu.add_theme_stylebox_override("panel",panel)
	menu.add_theme_stylebox_override("hover",box(Color("315951"),GOLD,true))
	menu.add_theme_color_override("font_color",PAPER)
	menu.add_theme_color_override("font_hover_color",Color.WHITE)
	menu.add_theme_font_size_override("font_size",14)

static func action(button:Button,primary:=false,quiet:=false)->void:
	var normal:=RUST if primary else (Color.TRANSPARENT if quiet else Color("294b49"))
	var halo:=Color("ba533a") if primary else Color("39645c")
	var muted:=Color("1d3637")
	button.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	button.focus_mode=Control.FOCUS_ALL
	button.add_theme_stylebox_override("normal",box(normal,Color("a1c1ae1e") if quiet else Color.TRANSPARENT))
	button.add_theme_stylebox_override("hover",box(halo))
	button.add_theme_stylebox_override("pressed",box(halo.darkened(.18)))
	button.add_theme_stylebox_override("disabled",box(muted))
	button.add_theme_stylebox_override("focus",box(Color.TRANSPARENT,GOLD,true))
	for key in ["font_color","font_focus_color","font_hover_color","font_pressed_color"]:
		button.add_theme_color_override(key,PAPER)
	button.add_theme_color_override("font_disabled_color",Color("8fa5a0"))

static func choice(button:Button,rail:=false)->void:
	action(button,false,rail)
	var selected:=box(Color("27564f"),GOLD if rail else TEAL,rail)
	if not rail:selected.border_width_bottom=2
	button.add_theme_stylebox_override("pressed",selected)
	button.add_theme_stylebox_override("hover_pressed",selected)
	button.add_theme_color_override("font_pressed_color",GOLD if rail else TEAL)
	button.add_theme_color_override("font_hover_pressed_color",PAPER)
	button.add_theme_color_override("font_color",SOFT)
	if rail:button.alignment=HORIZONTAL_ALIGNMENT_LEFT

static func menu(vb:VBoxContainer,title:Label,resume:Button,settings:Button,fullscreen:Button)->void:
	vb.custom_minimum_size.x=296. if Localize.is_wide_locale() else 238.
	vb.add_theme_constant_override("separation",3)
	title.custom_minimum_size.y=45.
	title.add_theme_font_override("font",Ink.face(0))
	title.add_theme_font_size_override("font_size",21)
	# Resume and the flow-owned save buttons retain their exact relative positions.
	var first_leave:=resume.get_index()+1
	for child in vb.get_children():
		if child.name in [&"OpenJournal",&"SaveExercise",&"LoadExercise",&"SaveClassicExit"]:
			first_leave=maxi(first_leave,child.get_index()+1)
	vb.move_child(settings,first_leave)
	vb.move_child(fullscreen,first_leave+1)
	var feedback:=vb.get_node_or_null("CopyBattleFeedback")
	if feedback:vb.move_child(feedback,first_leave+2)
	for child in vb.get_children():
		if not child is Button:continue
		var btn:=child as Button
		var primary:=btn==resume
		action(btn,primary,not primary)
		btn.custom_minimum_size=Vector2(199,35 if primary else 30)
		btn.add_theme_font_size_override("font_size",16 if primary else 15)
		btn.clip_text=true
		for key in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_disabled_color"]:
			btn.add_theme_color_override(key,Color.TRANSPARENT)
		btn.draw.connect(_menu_text.bind(btn,primary,btn==settings,btn==fullscreen))

static func _menu_text(btn:Button,primary:bool,settings:bool,fullscreen:bool)->void:
	var caption:=btn.text.strip_edges()
	var hint:=""
	if settings:caption=caption.trim_prefix("⚙").strip_edges()
	if fullscreen:caption=caption.trim_prefix("⛶").strip_edges()
	for suffix in ["(Esc)","(F11)","Ctrl + S","F9","（Esc）","（F11）"]:
		if caption.ends_with(suffix):
			caption=caption.trim_suffix(suffix).strip_edges()
			hint=suffix.strip_edges().trim_prefix("(").trim_suffix(")").trim_prefix("（").trim_suffix("）")
			break
	var width:=btn.size.x-26.
	var color:=PAPER if primary or btn.has_focus() or btn.is_hovered() else SOFT
	if btn.disabled:color=Color("85a096")
	if not hint.is_empty():
		var span:=ceilf(Ink.face(2).get_string_size(hint,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x)+13.
		var area:=Rect2(btn.size.x-12.-span,(btn.size.y-19.)*.5,span,19.)
		btn.draw_rect(area,Color("071b224f"))
		Ink.type_in(btn,hint,area,13,PAPER if primary else GOLD,2)
		width-=span+8.
	var px:=16 if primary else 15
	var font:=Ink.face(2)
	while px>13 and font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>width:px-=1
	Ink.type_in(btn,caption,Rect2(13,0,width,btn.size.y),px,color,2,HORIZONTAL_ALIGNMENT_LEFT)

static func confirm(vb:VBoxContainer,title:Label,detail:Label,cancel:Button,accept:Button)->void:
	vb.custom_minimum_size.x=422. if Localize.is_wide_locale() else 369.
	vb.add_theme_constant_override("separation",10)
	title.custom_minimum_size.y=44.
	title.add_theme_font_override("font",Ink.face(0))
	title.add_theme_font_size_override("font_size",21)
	detail.add_theme_font_size_override("font_size",15)
	detail.add_theme_constant_override("line_spacing",4)
	detail.add_theme_color_override("font_color",SOFT)
	for button in [cancel,accept]:
		action(button,button==accept)
		button.custom_minimum_size.y=33.
		button.add_theme_font_size_override("font_size",15)

static func short_skill(raw:String, capacity:=6)->String:
	# Long compound Chinese move names keep the distinguishing technique on the bar.
	# Use the full name in the hover card, and leave unrelated translations untouched.
	# Seven ideographs fit a regular PC cell. The phone rail can shrink to four.
	if raw.length()<=capacity:return raw
	match raw:
		"醉神大闹快活林","醉神大鬧快活林":return raw.right(5) if capacity>=5 else raw.left(4)
		"八十万禁军教头","八十萬禁軍教頭","登州马军幻阵","登州馬軍幻陣":return raw.right(4)
	if raw.length()>5 and raw.contains("·"):
		var lead:=raw.get_slice("·",0).strip_edges()
		var move:=raw.get_slice("·",1).strip_edges()
		if move.length()>=2 and move.length()<=5:return move
		if lead.length()>=2 and lead.length()<=5:return lead
	return raw
