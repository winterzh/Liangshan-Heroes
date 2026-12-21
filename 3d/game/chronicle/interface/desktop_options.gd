extends RefCounted
## 对局内设置页。左上印章与键位页使用同一套 PC 字体和纸墨配色。
const Surface=preload("res://chronicle/interface/desktop_skin.gd")
const Ink=preload("res://ui/ink.gd")
const MARGIN:=18.
const CARD_H:=404.
const TAB_H:=30.
const TAB_FONT:=15

static func card_width()->float:
	return 876. if Localize.is_wide_locale() else 734.

static func layout(body:VBoxContainer)->void:
	var w:=card_width()*.5
	body.offset_left=-w
	body.offset_right=w
	body.offset_top=-CARD_H*.5
	body.offset_bottom=CARD_H*.5

static func panel(body:VBoxContainer)->void:
	layout(body)
	body.add_theme_constant_override("separation",7)
	body.draw.connect(paper.bind(body))

static func paper(body:Control)->void:
	Surface.sheet(body,MARGIN,false)
	body.draw_texture_rect(Surface.Seal,Rect2(0,4,21,21),false)
	var edge:=Vector2(body.size.x,body.size.y)
	body.draw_line(Vector2(-7,-13),Vector2(62,-13),Color("c8aa7359"),1.,true)
	body.draw_line(edge-Vector2(63,-12),edge+Vector2(7,12),Color("c8aa7359"),1.,true)

static func bar_line(bar:HBoxContainer,title:Label,lang_label:Label,languages:OptionButton,back:Button)->void:
	bar.add_theme_constant_override("separation",10)
	var pad:=Control.new()
	bar.add_child(pad)
	bar.move_child(pad,0)
	pad.custom_minimum_size.x=19.
	title.add_theme_font_override("font",Ink.face(0))
	title.add_theme_font_size_override("font_size",22)
	Localize.bind_text(lang_label,"语言")
	lang_label.add_theme_font_size_override("font_size",14)
	Surface.action(languages)
	Surface.action(back,true)
	languages.custom_minimum_size=Vector2(135,30)
	languages.add_theme_font_size_override("font_size",14)
	languages.fit_to_longest_item=false
	back.custom_minimum_size=Vector2(132,30)
	back.add_theme_font_size_override("font_size",15)

static func tabs(host:VBoxContainer,columns:HBoxContainer,nav:BoxContainer)->void:
	host.add_child(nav)
	host.move_child(nav,2)
	nav.custom_minimum_size=Vector2(0,TAB_H)
	nav.add_theme_constant_override("separation",2)
	columns.add_theme_constant_override("separation",0)
	columns.size_flags_vertical=Control.SIZE_EXPAND_FILL

static func tab(b:Button)->void:
	Surface.choice(b)
	b.add_theme_stylebox_override("normal",Surface.box(Color.TRANSPARENT,Color("85ad8a35")))
	var selected:=Surface.box(Color("234943"),Surface.GOLD)
	selected.border_width_bottom=2
	for mode in ["pressed","hover_pressed"]:b.add_theme_stylebox_override(mode,selected)
	b.add_theme_color_override("font_pressed_color",Surface.GOLD)
	b.add_theme_color_override("font_hover_pressed_color",Surface.PAPER)
	b.custom_minimum_size=Vector2(0,TAB_H)
	b.add_theme_font_size_override("font_size",TAB_FONT)
	b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	b.alignment=HORIZONTAL_ALIGNMENT_CENTER

static func resize_nav(nav:BoxContainer)->void:
	for node:Button in nav.get_children():
		var caption:=node.text
		var width:=Ink.face(0).get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,TAB_FONT).x
		node.size_flags_stretch_ratio=clampf((width+42.)/91.,.89,2.6)
		node.tooltip_text=caption+"   ·   Ctrl + Tab"

static func place_rows(sheet:VBoxContainer,heads:Array[Label])->Array[VBoxContainer]:
	var pages:Array[VBoxContainer]=[]
	var page:VBoxContainer
	var flags:GridContainer
	var code:=-1
	for child:Control in sheet.get_children():
		if child is Label and child in heads:
			code+=1
			child.hide()
			page=VBoxContainer.new()
			page.name="Section"+str(code)
			page.add_theme_constant_override("separation",3 if code==3 else 5)
			page.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			page.size_flags_vertical=Control.SIZE_EXPAND_FILL
			if code in [0,2,4]:page.alignment=BoxContainer.ALIGNMENT_CENTER
			sheet.add_child(page)
			pages.append(page)
		elif page:
			if code==3 and child.get_meta("type","")=="flag":
				if not flags:
					flags=GridContainer.new()
					flags.columns=2
					flags.add_theme_constant_override("h_separation",29)
					flags.add_theme_constant_override("v_separation",2)
					flags.size_flags_horizontal=Control.SIZE_EXPAND_FILL
					page.add_child(flags)
				child.reparent(flags,false)
			else:
				child.reparent(page,false)
	# Keep quality selectors together, then pairs of toggles and a full-width reset row.
	if flags:
		var graphics:=flags.get_parent()
		graphics.move_child(flags,-2)
	return pages

static func divider(row:HBoxContainer,soft:=false)->void:
	row.draw_line(Vector2(0.,row.size.y),row.size,Color("80aaa416" if soft else "80aaa42b"),1.,true)

static func field(parent:VBoxContainer,caption:String,control:Control,index:int)->void:
	if caption=="":
		if index==3:
			# 参数解释随悬停出现，始终保持图像与战斗开关同页。
			var before:=parent.get_child(-1)
			for part:Control in before.get_children():
				Localize.bind_text(part,control.text,&"tooltip_text")
				for item:Control in part.get_children():Localize.bind_text(item,control.text,&"tooltip_text")
			control.free()
		else:
			control.custom_minimum_size=Vector2.ZERO
			control.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			control.add_theme_color_override("font_color",Color("9bbfb2"))
			parent.add_child(control)
		return
	var hb:=HBoxContainer.new()
	hb.add_theme_constant_override("separation",10)
	var short:=index in [0,2,4]
	hb.custom_minimum_size.y=47. if short else (28. if index==3 else 32.)
	hb.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var flag:=control is CheckButton
	if index==3 and flag:
		hb.set_meta("type","flag")
	var name:=Label.new()
	Localize.bind_text(name,caption)
	name.add_theme_font_override("font",Ink.face(2))
	name.add_theme_font_size_override("font_size",15)
	name.add_theme_color_override("font_color",Surface.PAPER)
	name.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	name.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	name.size_flags_horizontal=Control.SIZE_EXPAND_FILL if control is BaseButton else Control.SIZE_FILL
	if not control is BaseButton:name.custom_minimum_size.x=174.
	hb.add_child(name)
	hb.add_child(control)
	control.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	control.size_flags_horizontal=Control.SIZE_SHRINK_END if control is BaseButton else Control.SIZE_EXPAND_FILL
	if flag:
		control.custom_minimum_size=Vector2(82,26)
		control.add_theme_font_size_override("font_size",14)
		name.mouse_filter=Control.MOUSE_FILTER_STOP
		name.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		name.gui_input.connect(_toggle.bind(control))
	elif control is Button:
		control.add_theme_font_size_override("font_size",14)
		control.custom_minimum_size=Vector2(124,26)
	name.mouse_filter=Control.MOUSE_FILTER_STOP
	hb.draw.connect(divider.bind(hb,index==3))
	parent.add_child(hb)

static func _toggle(event:InputEvent,btn:CheckButton)->void:
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and not btn.disabled:
		btn.grab_focus()
		btn.button_pressed=not btn.button_pressed
		btn.get_viewport().set_input_as_handled()
