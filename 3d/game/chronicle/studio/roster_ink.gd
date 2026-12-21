extends RefCounted
const Ink = preload("res://ui/ink.gd")
const Touch = preload("res://scripts/touch_shell.gd")
const TouchEntry = preload("res://chronicle/studio/touch_entry.gd")
const StudioPhrases = preload("res://chronicle/core/studio_phrases.gd")
const DARK := Color("122d30")
const GOLD := Color("ecca8c")
const PAPER := Color("faf0d9")
const JADE := Color("8ddcbc")
const MUTED := Color("a1bdb5")
const LINE := Color("46655f")
const RED := Color("ffad91")
const INPUT := Color("0c2326")
const HOVER := Color("23504c")


static func text(key:String) -> String:
	return Localize.text(key) if key!="" else ""


static func compact(source:String, width:float, suffix:="") -> String:
	var caption := text(source)+suffix
	if not StudioPhrases.SHORT.has(source):return caption
	if Ink.face(2).get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x<=width:return caption
	return StudioPhrases.compact(Localize,source)+suffix


static func fit_size(caption:String, width:float, px:int, style:=2) -> int:
	var font := Ink.face(style)
	while px>14 and font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>width:
		px-=1
	return px


static func mount(host:Control, child:Control, id:String, rect:Rect2) -> void:
	child.name = id
	child.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	host.add_child(child)
	Ink.at(child,rect)


static func area(host:Control,id:String,rect:Rect2) -> Control:
	var node := Control.new()
	node.mouse_filter = Control.MOUSE_FILTER_PASS
	mount(host,node,id,rect)
	return node


static func title(host:Control,id:String,caption:String,rect:Rect2,px:=16,tint:=PAPER,style:=2,align:=HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	px = fit_size(caption,rect.size.x,px,style)
	var el := Ink.label(host,caption,px,rect,tint,style,align)
	el.name = id
	el.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	el.clip_text = true
	el.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	el.size = rect.size
	el.tooltip_text = caption
	if Ink.face(style).get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>rect.size.x:
		el.mouse_filter = Control.MOUSE_FILTER_PASS
	return el


static func _type(target:Control, px:=16, style:=2) -> void:
	target.add_theme_font_override("font",Ink.face(style))
	target.add_theme_font_size_override("font_size",px)
	target.add_theme_color_override("font_color",PAPER)
	target.add_theme_color_override("font_disabled_color",Color("789089"))
	target.add_theme_stylebox_override("focus",Ink.box(Color.TRANSPARENT,JADE,1,2))


static func accent(btn:Button, mode:String) -> void:
	var normal := Color("1b3b3d")
	var outline := LINE
	var tint := PAPER
	var over := HOVER
	match mode:
		"primary":
			normal = Color("dcb978")
			outline = GOLD
			tint = DARK
			over = Color("f1d79d")
		"on":
			normal = Color("28554d")
			outline = Color("7da894")
			tint = GOLD
			over = Color("30645b")
		"off":
			normal = Color.TRANSPARENT
			outline = Color.TRANSPARENT
			tint = MUTED
		"toggle":
			normal = INPUT
			tint = MUTED
		"danger":
			normal = Color("572e26")
			outline = Color("935a45")
			tint = Color("ffd8be")
			over = Color("764336")
		"link":tint = JADE
	btn.add_theme_stylebox_override("normal",Ink.box(normal,outline,1,2))
	btn.add_theme_stylebox_override("hover",Ink.box(over,JADE,1,2))
	btn.add_theme_stylebox_override("pressed",Ink.box(over.darkened(.1),GOLD,1,2))
	btn.add_theme_stylebox_override("disabled",Ink.box(Color("193336"),Color("344e49"),1,2))
	btn.add_theme_color_override("font_color",tint)
	btn.add_theme_color_override("font_focus_color",tint)
	btn.add_theme_color_override("font_hover_color",DARK if mode=="primary" else PAPER)
	btn.add_theme_color_override("font_pressed_color",tint)


static func button(host:Control,id:String,caption:String,rect:Rect2,action:Callable,mode:="",px:=16) -> Button:
	if Touch.enabled():caption=caption.trim_suffix("  Esc")
	var el := Button.new()
	el.text = caption
	el.clip_text = true
	el.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	el.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	el.tooltip_text = caption
	_type(el,fit_size(caption,rect.size.x-6.,px))
	accent(el,mode)
	mount(host,el,id,rect)
	if action.is_valid():el.pressed.connect(action)
	return el


static func input(host:Control,id:String,rect:Rect2,value:String,hint:="",px:=16) -> LineEdit:
	var el := LineEdit.new()
	el.text = value
	el.placeholder_text = hint
	el.tooltip_text = hint if hint!="" else value
	el.select_all_on_focus = true
	el.expand_to_text_length = false
	_type(el,px)
	el.add_theme_color_override("font_placeholder_color",MUTED)
	el.add_theme_color_override("caret_color",PAPER)
	el.add_theme_color_override("selection_color",Color("327468"))
	var style := Ink.box(INPUT,LINE,1,2)
	style.content_margin_left = 8
	style.content_margin_right = 6
	el.add_theme_stylebox_override("normal",style)
	mount(host,el,id,rect)
	if Touch.enabled():TouchEntry.bind_field(el)
	return el


static func menu(host:Control,id:String,rect:Rect2,items:Dictionary,selected:Variant,action:Callable) -> OptionButton:
	var el := OptionButton.new()
	el.fit_to_longest_item = false
	el.clip_text = true
	el.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_type(el,16)
	accent(el,"")
	el.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var popup := el.get_popup()
	popup.max_size = Vector2i(460,460)
	_type_menu(popup)
	for key in items:
		el.add_item("  "+text(items[key]))
		el.set_item_metadata(el.item_count-1,key)
		if key==selected:el.select(el.item_count-1)
	if selected==null:el.select(-1)
	mount(host,el,id,rect)
	el.item_selected.connect(func(i:int):action.call(el.get_item_metadata(i)))
	return el


static func _type_menu(popup:PopupMenu) -> void:
	popup.add_theme_stylebox_override("panel",Ink.box(DARK,LINE,1,2))
	popup.add_theme_stylebox_override("hover",Ink.box(HOVER))
	popup.add_theme_font_override("font",Ink.face(2))
	popup.add_theme_font_size_override("font_size",16)
	popup.add_theme_constant_override("v_separation",18 if Touch.enabled() else 9)
	popup.add_theme_color_override("font_color",PAPER)
	popup.add_theme_color_override("font_hover_color",GOLD)


static func table(host:Control,id:String,rect:Rect2) -> Tree:
	var t := Tree.new()
	t.hide_root = true
	t.hide_folding = true
	t.columns = 2
	t.select_mode = Tree.SELECT_ROW
	t.scroll_horizontal_enabled = false
	t.set_column_expand_ratio(0,6)
	t.set_column_expand_ratio(1,4)
	t.add_theme_stylebox_override("panel",Ink.box(Color("10292c")))
	t.add_theme_stylebox_override("hovered",Ink.box(HOVER))
	for style in ["selected","selected_focus","hovered_selected","hovered_selected_focus"]:
		var selected := Ink.box(Color("29564f"))
		selected.border_color = GOLD
		selected.border_width_left = 3
		t.add_theme_stylebox_override(style,selected)
	t.add_theme_constant_override("v_separation",8)
	t.add_theme_constant_override("h_separation",5)
	t.add_theme_constant_override("inner_item_margin_left",8)
	t.add_theme_constant_override("inner_item_margin_right",7)
	_type(t)
	t.add_theme_color_override("font_selected_color",GOLD)
	t.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mount(host,t,id,rect)
	return t


static func line(root:TreeItem, value:Variant, caption:String, extra:String, tip:String, changed:=false) -> TreeItem:
	var item := root.create_child()
	item.set_metadata(0,value)
	item.set_text(0,caption)
	item.set_text(1,extra)
	item.set_text_alignment(1,HORIZONTAL_ALIGNMENT_RIGHT)
	item.set_custom_color(0,JADE if changed else PAPER)
	item.set_custom_color(1,GOLD if changed else MUTED)
	item.set_custom_font_size(1,14)
	item.set_custom_minimum_height(34 if Touch.enabled() else 24)
	for i in 2:
		item.set_text_overrun_behavior(i,TextServer.OVERRUN_TRIM_ELLIPSIS)
		item.set_tooltip_text(i,tip)
	return item


static func picture(host:Control,id:String,texture:Texture2D,rect:Rect2) -> void:
	Ink.panel(host,rect.grow(2),INPUT,Color("8d815c"),1)
	var image := TextureRect.new()
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	image.texture = texture
	mount(host,image,id,rect)


static func clear(subject:Control) -> void:
	for item in subject.get_children():
		subject.remove_child(item)
		item.queue_free()
