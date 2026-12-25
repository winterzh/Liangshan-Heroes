extends Control
const Ink=preload("res://ui/ink.gd")
const StudioPhrases=preload("res://chronicle/core/studio_phrases.gd")
const Phrases=preload("res://chronicle/front/phrases.gd")
const Atlas=preload("res://chronicle/studio/atlas.gd")
const Chart=preload("res://chronicle/studio/chart.gd")
const Touch=preload("res://scripts/touch_shell.gd")
const Slate=preload("res://chronicle/studio/touch_desk.gd")
const TouchWords=preload("res://chronicle/studio/touch_words.gd")
const TouchEntry=preload("res://chronicle/studio/touch_entry.gd")
const Shelf=preload("res://chronicle/studio/shelf.gd")
const Books=preload("res://chronicle/scenarios/library.gd")
const Book=preload("res://chronicle/studio/roster_book.gd")
const GOLD:=Color("ecca8c")
const PAPER:=Color("faf0d9")
const DARK:=Color("0c2123")
const DEEP:=Color("122d30")
const JADE:=Color("8ddcbc")
const MUTED:=Color("aac3ba")
const EDGE:=Color("42605b")
const ALERT:=Color("ffb798")
const LEFT:=266.
const RIGHT:=270.
const HEAD:=58.
const FOOT:=36.
var nodes:={}
var desk:Control
var palette:Control
var inspector:Control
var board:Chart
var atlas:Atlas
var catalogue:Book
var dialog:Control
var sheet:Control
var cancel_action:Callable
var modal:Control
var active_color:={}

func words(value:String)->String:
	return DesktopHost.hint(Phrases.localized(get_node_or_null("/root/Localize"),value))

func at(key:String)->Control:
	return nodes.get(key)

func _name(widget:Control,key:String)->void:
	if key!="":
		widget.name=key
		nodes[key]=widget
	widget.auto_translate_mode=Node.AUTO_TRANSLATE_MODE_DISABLED

func panel(host:Node,r:Rect2,key:="",block:=false)->Control:
	var ctrl:=Control.new()
	ctrl.mouse_filter=Control.MOUSE_FILTER_STOP if block else Control.MOUSE_FILTER_IGNORE
	_name(ctrl,key)
	host.add_child(ctrl)
	Ink.at(ctrl,r)
	return ctrl

func clear(host:Control)->void:
	for key in nodes.keys():
		if not is_instance_valid(nodes[key]) or host.is_ancestor_of(nodes[key]):
			nodes.erase(key)
			active_color.erase(key)
	for child in host.get_children():
		host.remove_child(child)
		child.queue_free()

func label(host:Control,key:String,value:String,r:Rect2,px:=16,tone:=PAPER,style:=2,align:=HORIZONTAL_ALIGNMENT_LEFT,wrap:=false)->Label:
	var caption:=words(value) if key.is_empty() else value
	if not wrap and not caption.is_empty():
		px=_fit_size(caption,Ink.face(style),px,r.size.x-1.)
	var line:=Ink.label(host,caption,px,r,tone,style,align)
	_name(line,key)
	line.clip_text=true
	if wrap:line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	else:line.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	line.size=r.size
	return line

func _fit_size(caption:String,font:Font,px:int,room:float)->int:
	while px>14 and font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>room:
		px-=1
	return px

func title(host:Control,value:String,x:float,y:float,w:float)->void:
	var cap:=words(value)
	var width:=minf(w,Ink.face(0).get_string_size(cap,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+12.)
	label(host,"",value,Rect2(x,y,width,27),18,GOLD,0)
	if w>width+2:
		Ink.panel(host,Rect2(x+width,y+14,w-width,1),EDGE)

func _style(node:Button,tone:String)->void:
	var col:=PAPER
	var shade:=Color("204245")
	var outline:=Color("506f68")
	var lit:=Color("345852")
	if tone=="plain":
		shade=Color("173638")
		outline=Color("294749")
		col=MUTED
	if tone=="flat":
		shade=Color.TRANSPARENT
		outline=Color.TRANSPARENT
	if tone=="active":
		shade=Color("bfa474")
		col=DARK
		lit=Color("efd49b")
		outline=Color("f3d294")
	if tone=="jade":
		shade=Color("21554e")
		lit=Color("307265")
		outline=Color("599880")
		col=Color("d8ffea")
	if tone=="red":
		shade=Color("893c30")
		outline=Color("c97958")
		lit=Color("ab4d39")
	if tone=="gold":
		col=GOLD
		outline=Color("897959")
	for pair in [["normal",shade,outline],["hover",lit,outline.lightened(.24)],["pressed",lit.darkened(.1),GOLD],["disabled",Color("152e31"),Color("264044")],["focus",Color.TRANSPARENT,GOLD]]:
		var box:=Ink.box(pair[1],pair[2],1,2)
		for side in [0,1,2,3]:box.set_content_margin(side,2.)
		if Touch.enabled():
			if str(node.name).begins_with("Tile"):box.content_margin_left=36.
			if str(node.name).begins_with("Pick_"):box.content_margin_right=36.
		node.add_theme_stylebox_override(pair[0],box)
	for key in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
		node.add_theme_color_override(key,col)
	node.add_theme_color_override("font_disabled_color",Color("68827b"))

func button(host:Control,key:String,value:String,r:Rect2,cb:Callable,tone:="normal",px:=16,hint:="")->Button:
	var node:=Button.new()
	_name(node,key)
	var full:=words(value)
	var face:=Ink.face(2)
	var reserve:=39. if key.begins_with("Tile") or key.begins_with("Pick_") else 6.
	var space:=r.size.x-reserve
	node.text=full
	if not full.is_empty() and face.get_string_size(full,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>space:
		var small:=StudioPhrases.compact(get_node_or_null("/root/Localize"),value)
		if face.get_string_size(small,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x<face.get_string_size(full,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x:
			node.text=small
		px=_fit_size(node.text,face,px,space)
	node.clip_text=true
	node.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	node.add_theme_font_override("font",Ink.face(2))
	node.add_theme_font_size_override("font_size",px)
	_style(node,tone)
	node.focus_mode=Control.FOCUS_ALL
	node.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	node.tooltip_text=words(hint) if hint!="" else full
	if full!=node.text and hint!="":node.tooltip_text=full+"\n"+node.tooltip_text
	host.add_child(node)
	Ink.at(node,r)
	if cb.is_valid():node.pressed.connect(cb)
	return node

func chosen(key:String,on:bool,tone:="plain")->void:
	var b:=at(key) as Button
	if not b:return
	if active_color.get(key)==on:return
	active_color[key]=on
	_style(b,"active" if on else tone)

func _field(node:Control)->void:
	node.add_theme_stylebox_override("normal",Ink.box(Color("0a2025"),EDGE,1,2))
	node.add_theme_stylebox_override("focus",Ink.box(Color.TRANSPARENT,GOLD,1,2))
	node.add_theme_font_override("font",Ink.face(2))
	node.add_theme_font_size_override("font_size",16)
	node.add_theme_color_override("font_color",PAPER)
	node.add_theme_color_override("caret_color",GOLD)
	node.add_theme_color_override("font_placeholder_color",Color("78948d"))
	node.add_theme_color_override("selection_color",Color("336864"))

func text_field(host:Control,key:String,value:String,hint:String,r:Rect2,cap:=80)->LineEdit:
	var node:=LineEdit.new()
	_name(node,key)
	node.max_length=cap
	node.placeholder_text=words(hint)
	node.text=value
	node.expand_to_text_length=false
	node.clear_button_enabled=true
	node.add_theme_constant_override("minimum_character_width",1)
	_field(node)
	for part in ["normal","focus"]:
		var box:=node.get_theme_stylebox(part)
		box.content_margin_left=7
		box.content_margin_right=7
		box.content_margin_top=1
		box.content_margin_bottom=1
	host.add_child(node)
	Ink.at(node,r)
	if Touch.enabled():TouchEntry.bind_field(node)
	return node

func number(host:Control,key:String,val:float,lo:float,hi:float,r:Rect2,step:=1.)->SpinBox:
	var n:=SpinBox.new()
	_name(n,key)
	n.min_value=lo
	n.max_value=hi
	n.step=step
	n.value=val
	var input:=n.get_line_edit()
	_field(input)
	input.alignment=HORIZONTAL_ALIGNMENT_CENTER
	input.add_theme_constant_override("minimum_character_width",1)
	input.select_all_on_focus=true
	host.add_child(n)
	Ink.at(n,r)
	if Touch.enabled():TouchEntry.bind_field(n,true)
	return n

func combo(host:Control,key:String,items:Array,selected:int,r:Rect2,callback:=Callable())->OptionButton:
	var node:=OptionButton.new()
	_name(node,key)
	_style(node,"plain")
	node.add_theme_font_override("font",Ink.face(2))
	node.add_theme_font_size_override("font_size",16)
	node.fit_to_longest_item=false
	node.clip_text=true
	node.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	var menu:=node.get_popup()
	menu.prefer_native_menu=false
	menu.add_theme_stylebox_override("panel",Ink.box(DEEP,EDGE,1,1))
	menu.add_theme_color_override("font_color",PAPER)
	menu.add_theme_color_override("font_hover_color",GOLD)
	menu.add_theme_font_override("font",Ink.face(2))
	menu.add_theme_font_size_override("font_size",16)
	menu.add_theme_constant_override("v_separation",20 if Touch.enabled() else 6)
	for option in items:node.add_item(words(str(option)))
	if selected>=0 and selected<items.size():node.select(selected)
	if callback.is_valid():node.item_selected.connect(callback)
	host.add_child(node)
	Ink.at(node,r)
	return node

func scroll(host:Control,key:String,r:Rect2,h:float)->Control:
	var node:=ScrollContainer.new()
	_name(node,key)
	node.follow_focus=true
	node.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	node.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_AUTO
	node.mouse_force_pass_scroll_events=false
	host.add_child(node)
	Ink.at(node,r)
	var body:=panel(node,Rect2(0,0,r.size.x-17,h))
	body.custom_minimum_size=Vector2(r.size.x-17.,h)
	var bar:=node.get_v_scroll_bar()
	bar.add_theme_stylebox_override("scroll",Ink.box(DARK,EDGE,1,1))
	for name_style in ["grabber","grabber_highlight","grabber_pressed"]:
		bar.add_theme_stylebox_override(name_style,Ink.box(Color("719187"),Color.TRANSPARENT,0,1))
	return body

func clear_dialog()->void:
	if is_instance_valid(dialog):
		clear(dialog)
		dialog.hide()
		dialog.queue_free()
	dialog=null
	sheet=null
	cancel_action=Callable()
	if board:board.grab_focus()

func _outside()->void:
	if cancel_action.is_valid():cancel_action.call()
	else:clear_dialog()

func popup(caption:String,wide:float,tall:float,escape:=Callable())->Control:
	if is_instance_valid(dialog):clear_dialog()
	board.finish()
	var veil:=ColorRect.new()
	veil.color=Color("020b0dc7")
	veil.mouse_force_pass_scroll_events=false
	desk.add_child(veil)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dialog=veil
	cancel_action=escape
	sheet=panel(veil,Rect2(((desk.size-Vector2(wide,tall))*.5).round(),Vector2(wide,tall)),"Dialog",true)
	var area:=sheet
	if Touch.enabled():Slate.center_dialog(self)
	area.draw.connect(func():
		Ink.frame(area,Rect2(Vector2.ZERO,area.size),DEEP,Color("ae9465"),true)
		Ink.diamond(area,Vector2(31,36),5,GOLD)
		area.draw_line(Vector2(22,64),Vector2(wide-22,64),EDGE,1.))
	label(area,"",caption,Rect2(46,12,wide-144.,45),24,GOLD,0)
	button(area,"CloseDialog","取消",Rect2(wide-92.,20,68,31),_outside,"plain",15,"" if Touch.enabled() else "Esc")
	return area
