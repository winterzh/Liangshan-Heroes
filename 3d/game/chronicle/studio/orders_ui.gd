extends Control
## Window, field styles and keyboard routing shared by the four editor pages.
const Ink=preload("res://ui/ink.gd")
const Touch=preload("res://scripts/touch_shell.gd")
const Slate=preload("res://chronicle/studio/touch_desk.gd")
const TouchEntry=preload("res://chronicle/studio/touch_entry.gd")
const Phrases=preload("res://chronicle/front/phrases.gd")
const Book=preload("res://chronicle/studio/orders_data.gd")
const StudioPhrases=preload("res://chronicle/core/studio_phrases.gd")
const SIZE:=Vector2(1080.,744.)
const DEEP:=Color("122d30")
const BOTTOM:=Color("0b2225")
const GOLD:=Color("ecca8c")
const PAPER:=Color("faf0d9")
const JADE:=Color("8ddcbc")
const MUTED:=Color("adc6bc")
const EDGE:=Color("42605b")
const ALERT:=Color("ffab8c")
var form:Book
var sheet:Control
var page:Control
var nodes:Dictionary={}
var modal:Control
var restore_key:=""
var choices:Array=[]
var matched:Array=[]
var choose_action:Callable
var choice_index:Variant
var dismissed:=false
var shortcuts:=false

func words(value:String)->String:
	return Phrases.localized(get_node_or_null("/root/Localize"),value)

# Only abbreviate fixed captions. Names and prose authored by the player
# are passed in raw and can be inspected in full by hovering.
func short_label(source:String,width:float)->String:
	var full:=words(source)
	if not StudioPhrases.SHORT.has(source):return full
	var font:=Ink.face(2)
	if font.get_string_size(full,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x<=width:return full
	return StudioPhrases.compact(get_node_or_null("/root/Localize"),source)

func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_STOP
	mouse_force_pass_scroll_events=false
	auto_translate_mode=Node.AUTO_TRANSLATE_MODE_DISABLED
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sheet=Control.new()
	sheet.name="OrderBook"
	sheet.mouse_filter=Control.MOUSE_FILTER_IGNORE
	sheet.size=SIZE
	add_child(sheet)
	sheet.draw.connect(_paint)
	resized.connect(_place)
	_place()
	get_viewport().gui_focus_changed.connect(_stay_inside)

func _stay_inside(target:Control)->void:
	if dismissed or not shortcuts or not is_visible_in_tree():return
	if modal:
		if not modal.is_ancestor_of(target):focus.call_deferred("Search" if nodes.has("Search") else "Keep")
	elif not sheet.is_ancestor_of(target):focus.call_deferred("Apply")

func _place()->void:
	if Touch.enabled():
		Slate.fit(self,sheet,SIZE)
		queue_redraw()
		return
	var zoom:=minf(1.,minf(size.x/(SIZE.x+24.),size.y/(SIZE.y+24.)))
	sheet.scale=Vector2.ONE*maxf(.1,zoom)
	sheet.position=((size-SIZE*sheet.scale)*.5).round()
	queue_redraw()

func _draw()->void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("041114b8"))

func _paint()->void:
	Ink.frame(sheet,Rect2(Vector2.ZERO,SIZE),DEEP,Color("bc9b67"),true)
	sheet.draw_line(Vector2(27,77),Vector2(1053,77),Color("627163"),1.)
	sheet.draw_line(Vector2(27,660),Vector2(1053,660),Color("627163"),1.)
	Ink.diamond(sheet,Vector2(40,43),6.,GOLD)
	Ink.diamond(sheet,Vector2(40,43),3.,DEEP)

func zone(parent:Control,r:Rect2)->Control:
	var area:=Control.new()
	area.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(area)
	Ink.at(area,r)
	return area

func panel(parent:Control,r:Rect2,shade:=Color("10292cc9"))->Control:
	var area:=zone(parent,r)
	Ink.panel(area,Rect2(Vector2.ZERO,r.size),shade,EDGE,1)
	return area

func _flush(host:Control)->void:
	if not is_instance_valid(host):return
	for key in nodes.keys():
		if not is_instance_valid(nodes[key]) or host.is_ancestor_of(nodes[key]):nodes.erase(key)
	host.hide()
	host.queue_free()

func new_page()->void:
	_flush(page)
	page=zone(sheet,Rect2(28,94,1024,548))
	page.name="Content"

func _tag(host:Control,node:Control,key:String,r:Rect2)->void:
	node.name=key
	node.auto_translate_mode=Node.AUTO_TRANSLATE_MODE_DISABLED
	node.mouse_force_pass_scroll_events=false
	host.add_child(node)
	Ink.at(node,r)
	nodes[key]=node

func at(key:String)->Control:
	return nodes.get(key)

func focus(key:String)->void:
	if not is_inside_tree() or dismissed:return
	var target:=at(key)
	if not is_instance_valid(target) or not target.is_visible_in_tree():return
	if modal and not modal.is_ancestor_of(target):return
	if target.focus_mode!=Control.FOCUS_NONE:target.grab_focus()

func _register(host:Control,key:String,node:Control)->void:
	if key!="":
		node.name=key
		nodes[key]=node

func readout(host:Control,key:String,value:String,r:Rect2,px:=16,tone:=PAPER,style:=2,align:=HORIZONTAL_ALIGNMENT_LEFT,wrap:=false)->Label:
	var font:=Ink.face(style)
	if not wrap:
		while px>14 and font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>r.size.x:px-=1
	var label:=Ink.label(host,value,px,r,tone,style,align)
	label.auto_translate_mode=Node.AUTO_TRANSLATE_MODE_DISABLED
	label.clip_text=true
	if wrap:
		label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	else:
		label.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		if font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>r.size.x:
			label.tooltip_text=value
			label.mouse_filter=Control.MOUSE_FILTER_PASS
	_register(host,key,label)
	return label

func title(host:Control,value:String,x:float,y:float,w:float)->void:
	var caption:=words(value)
	var text_w:=minf(w,Ink.face(0).get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x+7.)
	readout(host,"",caption,Rect2(x,y,text_w,32),19,GOLD,0)
	var length:=w-text_w-7.
	if length>9.:Ink.panel(host,Rect2(x+text_w+7.,y+16.,length,1.),EDGE)

func note(host:Control,value:String,r:Rect2,tone:=MUTED)->Label:
	var note_label:=readout(host,"",short_label(value,r.size.x),r,16,tone,2)
	var full:=words(value)
	if full!=note_label.text:
		note_label.tooltip_text=full
		note_label.mouse_filter=Control.MOUSE_FILTER_PASS
	return note_label

func _rim(bg:Color,outline:Color)->StyleBoxFlat:
	var box:=Ink.box(bg,outline,1,4)
	box.content_margin_left=9
	box.content_margin_right=9
	box.content_margin_top=3
	box.content_margin_bottom=3
	return box

func style_button(btn:Button,kind:String)->void:
	var active:=kind in ["active","primary"]
	var danger:=kind=="remove"
	var fg:=ALERT if danger else (GOLD if kind=="active" else PAPER)
	var edge:=Color("85584d") if danger else (Color("c9a568") if active else Color("41665f"))
	var bg:=Color("412c29") if danger else (Color("215f51") if kind=="primary" else (Color("31544a") if active else Color("1a4140")))
	if kind=="flat":
		edge=Color.TRANSPARENT
		bg=Color.TRANSPARENT
	for pair in [["normal",bg],["hover",bg.lightened(.10) if kind!="flat" else Color("234843")],["pressed",bg.lightened(.15)],["disabled",Color("10282b")]]:
		var state:String=pair[0]
		var rim:=_rim(pair[1],EDGE if state=="disabled" else edge)
		rim.content_margin_left=5
		rim.content_margin_right=5
		btn.add_theme_stylebox_override(state,rim)
	btn.add_theme_stylebox_override("focus",_rim(Color.TRANSPARENT,JADE))
	btn.add_theme_color_override("font_color",fg)
	btn.add_theme_color_override("font_hover_color",GOLD)
	btn.add_theme_color_override("font_pressed_color",GOLD)
	btn.add_theme_color_override("font_focus_color",fg)
	btn.add_theme_color_override("font_disabled_color",Color("7a9289"))

func button(host:Control,key:String,value:String,r:Rect2,action:Callable,kind:="normal",px:=16,raw:=false)->Button:
	var btn:=Button.new()
	btn.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	btn.clip_text=true
	btn.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	btn.text=value if raw else short_label(value,r.size.x-12.)
	if not raw and btn.text!=words(value):btn.tooltip_text=words(value)
	var face:=Ink.face(2)
	while px>14 and face.get_string_size(btn.text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>r.size.x-12.:px-=1
	if btn.tooltip_text=="" and face.get_string_size(btn.text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>r.size.x-12.:btn.tooltip_text=btn.text
	btn.add_theme_font_override("font",face)
	btn.add_theme_font_size_override("font_size",px)
	style_button(btn,kind)
	_tag(host,btn,key,r)
	btn.pressed.connect(action)
	return btn

func _style_field(control:Control)->void:
	control.add_theme_font_override("font",Ink.face(2))
	control.add_theme_font_size_override("font_size",16)
	control.add_theme_stylebox_override("normal",_rim(BOTTOM,EDGE))
	control.add_theme_stylebox_override("focus",_rim(Color("10282c"),GOLD))
	control.add_theme_color_override("font_color",PAPER)
	control.add_theme_color_override("font_placeholder_color",Color("8ea9a0"))
	control.add_theme_color_override("caret_color",JADE)
	control.add_theme_color_override("selection_color",Color("37685e"))

func field(host:Control,key:String,value:String,r:Rect2,action:Callable,prompt:="")->LineEdit:
	var entry:=LineEdit.new()
	entry.text=value
	entry.placeholder_text=words(prompt)
	entry.clear_button_enabled=true
	entry.add_theme_constant_override("minimum_character_width",1)
	_style_field(entry)
	_tag(host,entry,key,r)
	entry.text_changed.connect(action)
	if Touch.enabled():TouchEntry.bind_field(entry)
	return entry

func memo(host:Control,key:String,value:String,r:Rect2,action:Callable,prompt:="")->TextEdit:
	var entry:=TextEdit.new()
	entry.text=value
	entry.placeholder_text=words(prompt)
	entry.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY
	entry.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	entry.scroll_fit_content_height=false
	_style_field(entry)
	_tag(host,entry,key,r)
	entry.text_changed.connect(func():action.call(entry.text))
	if Touch.enabled():TouchEntry.bind_field(entry)
	return entry

# Keep an invalid edit local and visible instead of clamping it on focus loss.
# Fractional seconds survive the round trip. Only +/- steps round by one second.
func number(host:Control,key:String,value:Variant,r:Rect2,action:Callable,lo:float,hi:float,whole:=true)->LineEdit:
	var display:=str(value)
	if value is float and value==floorf(value):display=str(int(value))
	var entry:=field(host,key,display,Rect2(r.position,r.size-Vector2(70.,0.)),func(raw:String):
		var token:=raw.strip_edges()
		var number_ok:=token.is_valid_int() if whole else token.is_valid_float()
		if not number_ok:
			action.call(raw)
		elif whole:
			action.call(token.to_int())
		else:
			action.call(token.to_float()))
	entry.clear_button_enabled=false
	if Touch.enabled():TouchEntry.bind_field(entry,true,"%s – %s"%[String.num(lo,4),String.num(hi,4)])
	for state in ["normal","focus"]:
		var border:=entry.get_theme_stylebox(state)
		border.content_margin_left=4.
		border.content_margin_right=4.
	entry.alignment=HORIZONTAL_ALIGNMENT_CENTER
	for step in [-1,1]:
		var inc:int=step
		var x:=r.end.x-(33. if inc>0 else 68.)
		button(host,key+("More" if inc>0 else "Less"),"+" if inc>0 else "−",Rect2(x,r.position.y,33.,r.size.y),func():
			var n:=clampf(entry.text.to_float()+inc,lo,hi)
			entry.text=str(int(n)) if whole or n==floorf(n) else str(n)
			entry.text_changed.emit(entry.text)
		,"normal",18)
	return entry

func switch(host:Control,key:String,label:String,current:bool,r:Rect2,action:Callable)->Button:
	var state:="   "+words("开" if current else "关")
	var available:=r.size.x-12.-Ink.face(2).get_string_size(state,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x
	var caption:=short_label(label,available)+state
	var btn:=button(host,key,caption,r,func():action.call(not current),"active" if current else "normal",16,true)
	btn.tooltip_text=words(label)+state
	return btn

func segment(host:Control,key:String,values:Array,captions:Array,chosen:Variant,r:Rect2,action:Callable)->void:
	var w:=floorf((r.size.x-4.*(values.size()-1))/values.size())
	for i in values.size():
		var option:Variant=values[i]
		button(host,key+str(i),captions[i],Rect2(r.position+Vector2(i*(w+4.),0.),Vector2(w,r.size.y)),func():action.call(option),"active" if option==chosen else "normal")

func listing(host:Control,key:String,r:Rect2,rows:Array,index:int,on_pick:Callable)->ItemList:
	var items:=ItemList.new()
	items.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	items.max_columns=1
	items.fixed_column_width=floori(r.size.x)-44
	items.add_theme_font_override("font",Ink.face(2))
	items.add_theme_font_size_override("font_size",16)
	items.add_theme_constant_override("item_margin",8)
	items.add_theme_constant_override("v_separation",15 if Touch.enabled() else 8)
	items.add_theme_color_override("font_color",PAPER)
	items.add_theme_color_override("font_selected_color",GOLD)
	items.add_theme_color_override("font_hovered_color",JADE)
	items.add_theme_stylebox_override("panel",_rim(BOTTOM,EDGE))
	items.add_theme_stylebox_override("selected",_rim(Color("28584f"),Color("629986")))
	items.add_theme_stylebox_override("selected_focus",_rim(Color("28584f"),Color("629986")))
	items.add_theme_stylebox_override("focus",_rim(Color.TRANSPARENT,JADE))
	_tag(host,items,key,r)
	for line in rows:items.add_item(line)
	if index>=0 and index<rows.size():
		items.select(index)
		items.ensure_current_is_visible()
	if on_pick.is_valid():items.item_selected.connect(on_pick)
	return items

func _dialog(width:float,height:float,heading:String)->Control:
	var owner:=get_viewport().gui_get_focus_owner()
	restore_key=owner.name if owner and sheet.is_ancestor_of(owner) else ""
	modal=Control.new()
	modal.name="Choices"
	modal.size=SIZE
	modal.mouse_filter=Control.MOUSE_FILTER_STOP
	modal.mouse_force_pass_scroll_events=false
	sheet.add_child(modal)
	Ink.panel(modal,Rect2(Vector2.ZERO,SIZE),Color("020f13dc"))
	var size_box:=Vector2(width,height)
	var box:=zone(modal,Rect2((SIZE-size_box)*.5,size_box))
	box.draw.connect(func():Ink.frame(box,Rect2(Vector2.ZERO,size_box),DEEP,Color("b69967")))
	readout(box,"",words(heading),Rect2(24,15,width-48,36),23,GOLD,0)
	Ink.panel(box,Rect2(24,61,width-48.,1.),EDGE)
	return box

func close_dialog()->void:
	if not modal:return
	_flush(modal)
	modal=null
	choices=[]
	matched=[]
	choose_action=Callable()
	focus.call_deferred(restore_key)

func confirm(title_line:String,question:String,action:Callable)->void:
	var box:=_dialog(552,236,title_line)
	readout(box,"",question,Rect2(24,67,504,92),17,PAPER,2,HORIZONTAL_ALIGNMENT_LEFT,true)
	button(box,"Keep","返回",Rect2(274,172,113,37),close_dialog)
	button(box,"Proceed","确认",Rect2(400,172,126,37),func():
		close_dialog()
		action.call()
	,"remove")
	focus.call_deferred("Keep")

# Rows carry a concrete value and a pure display string. Even a draft may only
# resolve a chosen portrait via Art's built-in dictionary, never a supplied path.
func choose(heading:String,rows:Array,current:Variant,action:Callable)->void:
	choices=rows
	choice_index=current
	choose_action=action
	var box:=_dialog(590.,570.,heading)
	var search:=field(box,"Search","",Rect2(24,76,542,36),_filter,"搜索名称或标记")
	search.text_submitted.connect(func(_t:String):_take())
	search.gui_input.connect(func(event:InputEvent):
		if event is InputEventKey and event.pressed and event.keycode==KEY_DOWN:
			focus("ChoicesList")
			search.accept_event())
	var items:=listing(box,"ChoicesList",Rect2(24,124,542,365),[],-1,Callable())
	items.item_activated.connect(func(_i:int):_take())
	readout(box,"ChoiceCount","",Rect2(26,506,232,36),16,MUTED)
	button(box,"Keep","返回",Rect2(308,506,118,36),close_dialog)
	button(box,"Choose","选用",Rect2(438,506,128,36),_take,"primary")
	_filter("")
	focus.call_deferred("Search")

func _filter(query:String)->void:
	var items:ItemList=at("ChoicesList")
	items.clear()
	matched=[]
	var cursor:=0
	for row:Array in choices:
		if not query.strip_edges().is_empty() and str(row[1]).findn(query.strip_edges())<0:continue
		if typeof(row[0])==typeof(choice_index) and row[0]==choice_index:cursor=matched.size()
		matched.append(row[0])
		items.add_item(row[1])
	if not matched.is_empty():
		items.select(cursor)
		items.ensure_current_is_visible()
	at("Choose").disabled=matched.is_empty()
	at("ChoiceCount").text=words("没有匹配项") if matched.is_empty() else words("匹配")+"  "+str(matched.size())

func _take()->void:
	var list:ItemList=at("ChoicesList")
	if not list.is_anything_selected():return
	var value:Variant=matched[list.get_selected_items()[0]]
	var run:=choose_action
	close_dialog()
	run.call(value)

func _move_focus(direction:int)->void:
	var controls:Array[Control]=[]
	for node:Control in nodes.values():
		if not is_instance_valid(node) or node.focus_mode==Control.FOCUS_NONE or not node.is_visible_in_tree():continue
		if node is BaseButton and node.disabled:continue
		if modal and not modal.is_ancestor_of(node):continue
		controls.append(node)
	if controls.is_empty():return
	var idx:=controls.find(get_viewport().gui_get_focus_owner())
	controls[posmod(idx+direction,controls.size())].grab_focus()

func _input(event:InputEvent)->void:
	if dismissed or not shortcuts or not is_visible_in_tree():return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			back()
		elif event.keycode==KEY_TAB:
			get_viewport().set_input_as_handled()
			_move_focus(-1 if event.shift_pressed else 1)
		elif DesktopHost.shortcut(event) and event.keycode in [KEY_ENTER,KEY_KP_ENTER]:
			get_viewport().set_input_as_handled()
			if not modal:apply()
			elif nodes.has("Choose"):_take()

func _unhandled_input(event:InputEvent)->void:
	if not dismissed and shortcuts and is_visible_in_tree() and (event is InputEventKey or event is InputEventMouse):
		get_viewport().set_input_as_handled()

func back()->void:
	close_dialog()

func apply()->void:
	pass
