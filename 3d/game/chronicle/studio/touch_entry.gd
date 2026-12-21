extends CanvasLayer
## One transient entry sheet per tapped field. It remains under the owning
## control in the scene tree for modal focus checks, but above any clipped list.
const Ink=preload("res://ui/ink.gd")
const Words=preload("res://chronicle/studio/touch_words.gd")
const Slate=preload("res://chronicle/studio/touch_desk.gd")
const FILL:=Color("10292c")
const EDGE:=Color("51756c")
const PAPER:=Color("faf0d9")
const GOLD:=Color("ecca8c")
const TEAL:=Color("83d9bd")
var _target:Control
var _input_box:Control
var _root:Control
var _panel:Control
var _caption:Label
var _numeric:=false
var _multiline:=false
var _keyboard:=-1
var _replace:=true
var _closing:=false

static func bind_field(target:Control,numeric:=false,title:="",commit:=Callable())->void:
	target.set_meta("entry_numeric",numeric)
	if title!="":target.set_meta("entry_label",title)
	if commit.is_valid():target.set_meta("entry_commit",commit)
	if target.has_node("TouchOpen"):return
	# Programmatic focus, such as opening the roster catalogue, should not
	# summon an IME. Only the editing sheet requests a soft keyboard.
	if target is SpinBox:target.get_line_edit().virtual_keyboard_enabled=false
	else:target.virtual_keyboard_enabled=false
	var button:=Button.new()
	button.name="TouchOpen"
	button.focus_mode=Control.FOCUS_NONE
	button.mouse_filter=Control.MOUSE_FILTER_PASS
	for state in ["normal","focus","pressed","hover","disabled"]:
		button.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	target.add_child(button)
	if target is SpinBox:
		# Respect the native +/- buttons. The overlay opens the keypad only
		# over the editable portion, including under a different spin theme.
		var line:LineEdit=target.get_line_edit()
		line.item_rect_changed.connect(_cover.bind(button,line))
		_cover(button,line)
	else:
		if target is LineEdit:target.clear_button_enabled=false
		button.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	button.pressed.connect(_open.bind(target))

static func _cover(button:Control,line:LineEdit)->void:
	button.position=line.position
	button.size=line.size

static func _open(target:Control)->void:
	if not is_instance_valid(target) or not target.is_visible_in_tree() or target.has_node("TouchEntry"):return
	if not target.editable:return
	var sheet:=new()
	sheet.name="TouchEntry"
	sheet.layer=240
	target.add_child(sheet)
	sheet._show_editor(target)

func _show_editor(target:Control)->void:
	_target=target
	_numeric=target.get_meta("entry_numeric",false)
	_multiline=target is TextEdit
	_root=ColorRect.new()
	_root.name="Curtain"
	_root.color=Color("061414cb")
	_root.mouse_filter=Control.MOUSE_FILTER_STOP
	_root.mouse_force_pass_scroll_events=false
	_root.auto_translate_mode=Node.AUTO_TRANSLATE_MODE_DISABLED
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel=Control.new()
	_panel.name="Entry"
	_panel.size=Vector2(620,538) if _numeric else Vector2(960,292 if _multiline else 222)
	_root.add_child(_panel)
	_panel.draw.connect(_paper)
	var raw:String
	var heading:=str(target.get_meta("entry_label",""))
	if target is SpinBox:
		raw=String.num(target.value,6)
		Ink.label(_panel,"%s – %s"%[String.num(target.min_value,4),String.num(target.max_value,4)],
			18,Rect2(335,13,260,40),TEAL,2,HORIZONTAL_ALIGNMENT_RIGHT)
	else:
		raw=target.text
		if heading.is_empty():heading=target.placeholder_text
	if heading.is_empty():heading=Words.get_text("edit")
	_caption=Ink.label(_panel,heading,22,Rect2(24,13,305 if _numeric else 580,43),GOLD,0)
	_caption.clip_text=true
	_caption.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	if _multiline:
		var area:=TextEdit.new()
		area.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY
		area.text=raw
		area.virtual_keyboard_enabled=true
		_input_box=area
	else:
		var entry:=LineEdit.new()
		if target is LineEdit:entry.max_length=target.max_length
		entry.virtual_keyboard_enabled=not _numeric
		entry.text=raw
		entry.text_submitted.connect(_apply.unbind(1))
		entry.text_changed.connect(func(_s:String):_replace=false)
		entry.gui_input.connect(_on_editor_input)
		_input_box=entry
	_input_box.name="Value"
	_input_box.add_theme_font_override("font",Ink.face(2))
	_input_box.add_theme_font_size_override("font_size",29 if _numeric else (20 if _multiline else 25))
	_input_box.add_theme_color_override("font_color",PAPER)
	_input_box.add_theme_color_override("caret_color",TEAL)
	_input_box.add_theme_color_override("selection_color",Color("34665c"))
	for state in ["normal","focus"]:
		var style:=Ink.box(Color("091d22"),TEAL if state=="focus" else EDGE,1,3)
		style.set_content_margin_all(9.)
		_input_box.add_theme_stylebox_override(state,style)
	_panel.add_child(_input_box)
	Ink.at(_input_box,Rect2(24,69,_panel.size.x-48.,138 if _multiline else 65))
	if _numeric:_keypad()
	else:
		_button("Cancel",Localize.text("取消"),Rect2(638,10,136,48),_close)
		_button("Confirm",Localize.text("确认"),Rect2(784,10,152,48),_apply,true)
		_button("Paste",Words.get_text("paste"),Rect2(24,_panel.size.y-68.,161,50),_paste)
		_button("Clear",Words.get_text("clear"),Rect2(196,_panel.size.y-68.,161,50),_clear_value)
	_root.resized.connect(_place)
	_place()
	_input_box.grab_focus()
	if _input_box is LineEdit:
		_input_box.edit()
		_input_box.select_all()
	set_process(not _numeric and DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD))

func _paper()->void:
	Ink.frame(_panel,Rect2(Vector2.ZERO,_panel.size),FILL,GOLD,true)

func _button(id:String,text:String,r:Rect2,action:Callable,primary:=false)->void:
	var b:=Button.new()
	b.name=id
	b.text=text
	b.focus_mode=Control.FOCUS_NONE
	b.clip_text=true
	b.add_theme_font_override("font",Ink.face(2))
	var px:=25 if text.length()<=1 else 19
	while px>14 and Ink.face(2).get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>r.size.x-6.:px-=1
	b.add_theme_font_size_override("font_size",px)
	for state in ["normal","hover","pressed"]:
		var shade:=Color("287062") if primary else Color("1c3d40")
		if state!="normal":shade=shade.lightened(.1 if state=="hover" else .17)
		b.add_theme_stylebox_override(state,Ink.box(shade,TEAL if primary else EDGE,1,2))
		b.add_theme_color_override("font_color" if state=="normal" else "font_"+state+"_color",PAPER)
	_panel.add_child(b)
	Ink.at(b,r)
	b.pressed.connect(action)

func _keypad()->void:
	var keys:=["7","8","9","←","4","5","6","clear","1","2","3","paste","-","0",".",","]
	var ids:={"←":"Backspace","clear":"Clear","paste":"Paste","-":"Sign",".":"Decimal",",":"Comma"}
	for i in keys.size():
		var token:String=keys[i]
		var text:=Words.get_text(token) if token in ["clear","paste"] else token
		var rect:=Rect2(24.+(i%4)*145.,148.+floori(i/4.)*76.,136,67)
		_button(ids.get(token,"Digit"+token),text,rect,_key.bind(token))
	_button("Cancel",Localize.text("取消"),Rect2(24,464,241,54),_close)
	_button("Confirm",Localize.text("确认"),Rect2(274,464,321,54),_apply,true)

func _on_editor_input(event:InputEvent)->void:
	if event is InputEventScreenTouch or event is InputEventMouseButton:_replace=false

func _key(token:String)->void:
	if token=="paste":_paste();return
	if token=="clear":_clear_value();return
	var box:=_input_box as LineEdit
	var value:=box.text
	var lo:=box.caret_column
	var hi:=lo
	if _replace:
		lo=0
		hi=value.length()
	elif box.has_selection():
		lo=box.get_selection_from_column()
		hi=box.get_selection_to_column()
	if token=="←":
		if lo==hi:lo=maxi(0,lo-1)
		token=""
	var next:=value.left(lo)+token+value.substr(hi)
	if box.max_length>0 and next.length()>box.max_length:return
	box.text=next
	box.deselect()
	box.caret_column=lo+token.length()
	_replace=false

func _clear_value()->void:
	_input_box.text=""
	_replace=false
	_input_box.grab_focus()

func _paste()->void:
	var value:=DisplayServer.clipboard_get()
	if value=="":return
	_input_box.text=value
	if _input_box is LineEdit:
		_input_box.deselect()
		_input_box.caret_column=_input_box.text.length()
	_replace=false

func _apply()->void:
	if _closing or not is_instance_valid(_target):return
	# The confirmation button keeps focus on the editor. Commit any visible
	# composition before moving text into the owning form.
	if _input_box.has_method("apply_ime"):_input_box.call("apply_ime")
	if _closing:return
	var value:String=_input_box.text
	var target:=_target
	var commit:Callable=target.get_meta("entry_commit",Callable())
	if target is SpinBox:
		value=value.strip_edges()
		var n:=value.to_float()
		if not value.is_valid_float() or not is_finite(n) or n<target.min_value or n>target.max_value or (target.step>=1. and n!=floorf(n)):
			_caption.text="%s – %s"%[String.num(target.min_value,4),String.num(target.max_value,4)]
			_caption.add_theme_color_override("font_color",Color("ffad91"))
			return
		_close()
		target.value=n
		# 确认相同的数值也可能有意义，例如景物从自动朝向改为手动 0°。
		if commit.is_valid():commit.call()
		return
	_close()
	if target.text==value:return
	target.text=value
	if target is LineEdit:target.text_changed.emit(target.text)
	elif target is TextEdit:target.text_changed.emit()
	if commit.is_valid():commit.call()

func _close()->void:
	if _closing:return
	_closing=true
	if not _numeric and DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):DisplayServer.virtual_keyboard_hide()
	visible=false
	set_process_input(false)
	set_process(false)
	queue_free()

func _input(e:InputEvent)->void:
	if _closing or not e is InputEventKey or not e.pressed:return
	if e.keycode==KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if not e.echo:_close()
	elif e.keycode in [KEY_F5,KEY_F6,KEY_TAB] or (e.ctrl_pressed and e.keycode in [KEY_S,KEY_F,KEY_N,KEY_O]):
		get_viewport().set_input_as_handled()

func _place()->void:
	if _numeric:
		Slate.fit(_root,_panel,_panel.size,14.,1.4)
		return
	var area:=Slate.bounds(_root).grow(-16.)
	var physical_h:=get_window().size.y
	if _keyboard>0 and physical_h>0:
		area.size.y=minf(area.size.y,_root.size.y*(1.-float(_keyboard)/physical_h)-area.position.y-8.)
	var k:=clampf(minf(area.size.x/_panel.size.x,area.size.y/_panel.size.y),.45,1.32)
	_panel.scale=Vector2.ONE*k
	_panel.position=(area.position+Vector2((area.size.x-_panel.size.x*k)*.5,0)).round()

func _process(_dt:float)->void:
	var height:=DisplayServer.virtual_keyboard_get_height()
	if height!=_keyboard:
		_keyboard=height
		_place()
