extends ColorRect
## One keyboard-accessible dialog for the front menu and paused battles.
const Surface=preload("res://chronicle/interface/desktop_skin.gd")
const Phrases=preload("res://chronicle/front/phrases.gd")
const Profile=preload("res://scripts/render_profile.gd")
const Ink=preload("res://ui/ink.gd")
const Touch=preload("res://scripts/touch_shell.gd")
const RowsResolution=preload("res://chronicle/interface/pc_resolution.gd")
const ROWS:={"aa":"抗锯齿","PCResolution":"三维分辨率","ev":"曝光补偿","glow":"高光泛光","dof":"近景景深","relief":"视差遮挡","fog":"体积光雾","water":"水面平面反射"}
const QualityPicker=preload("res://chronicle/interface/quality_picker87.gd")
var preset:QualityPicker
var draft_grade:=1
var _custom:Dictionary
var _syncing:=true
var resolution:RowsResolution
var trigger:Control
var sheet:Control
var draft:Dictionary
var ring:Array[Control]=[]
var fields:Dictionary={}
var finished:=false

static func open(host:Control,origin:Control=null)->void:
	if host.has_node("AdvancedGraphics"):return
	if Touch.enabled():
		var mobile=load("res://chronicle/front/touch_graphics.gd").new()
		mobile.name="AdvancedGraphics"
		host.add_child(mobile)
		return
	var overlay=load("res://chronicle/interface/graphics_options.gd").new()
	overlay.name="AdvancedGraphics"
	overlay.trigger=origin
	host.add_child(overlay)

func caption(source:String)->String:
	return Phrases.localized(Localize,source)

func _ready()->void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	color=Color("051213dd")
	mouse_filter=Control.MOUSE_FILTER_STOP
	mouse_force_pass_scroll_events=false
	z_index=10
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	draft=Settings.graphics.duplicate()
	draft_grade=Settings.quality
	_custom=Settings.custom_profile.duplicate(true)
	sheet=Control.new()
	sheet.name="Panel"
	add_child(sheet)
	var w:=592. if Localize.is_wide_locale() else 496.
	sheet.set_anchors_preset(Control.PRESET_CENTER)
	sheet.offset_left=-w*.5
	sheet.offset_right=w*.5
	sheet.offset_top=-185.
	sheet.offset_bottom=185.
	sheet.draw.connect(_paper)
	var title:=_label("Heading",caption("高级画面"),Rect2(33,1,w-100,31),21,Surface.GOLD)
	title.add_theme_font_override("font",Ink.face(0))
	_label("Escape","Esc",Rect2(w-45,2,45,30),14,Surface.SOFT).horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	var start:=w*.5-2.
	_label("TitleGraphicsPreset",caption("三维画质"),Rect2(3,45,start-9.,27.),14,Surface.GOLD)
	preset=QualityPicker.new()
	preset.staged=true
	preset.preview_requested.connect(_change_grade)
	_place(preset,"GraphicsPreset",Rect2(start,45,w-start,26))
	ring.append(preset)
	var i:=1
	for key in ROWS:
		var y:=45.+i*31.
		var hint:=_label("Title"+key,caption(ROWS[key]),Rect2(3,y,start-9.,27.),14,Surface.PAPER)
		var frame:=Rect2(start,y,w-start,26)
		if key=="PCResolution":
			resolution=RowsResolution.new()
			resolution.preview(Settings.pc_height,draft.aa)
			resolution.fsr_grid_changed.connect(func(aa:int)->void:
				draft.aa=aa
				fields.aa.select(aa)
				_update_profile())
			_place(resolution,key,frame)
			ring.append(resolution)
			i+=1
			continue
		if key=="ev" or key=="glow":
			_slider(key,frame)
		else:
			_choice(key,frame)
		fields[key].accessibility_name=hint.text
		i+=1
	_syncing=false
	_update_profile()
	var reset:=_button("Default","恢复画面默认",Rect2(0,340,w*.359,29),false)
	reset.pressed.connect(_reset)
	var back:=_button("Back","取消",Rect2(w*.379,340,w*.257,29),false)
	back.pressed.connect(_close)
	var apply:=_button("Apply","应用画面",Rect2(w*.652,340,w*.348,29),true)
	apply.pressed.connect(_apply)
	for j in ring.size():
		ring[j].focus_next=ring[j].get_path_to(ring[(j+1)%ring.size()])
		ring[j].focus_previous=ring[j].get_path_to(ring[j-1])
		ring[j].focus_neighbor_top=ring[j].focus_previous
		ring[j].focus_neighbor_bottom=ring[j].focus_next
	ring[0].grab_focus()

func _paper()->void:
	Surface.sheet(sheet,18.)
	var w:=sheet.size.x
	sheet.draw_line(Vector2(0,328),Vector2(w,328),Color("bda47361"),1.,true)
	for i in [1,3,5,7]:
		sheet.draw_rect(Rect2(0,43+i*31,w,30),Color("89c3ad0a"))

func _place(node:Control,id:String,frame:Rect2)->void:
	node.name=id
	sheet.add_child(node)
	node.position=frame.position
	node.size=frame.size

func _label(id:String,value:String,frame:Rect2,weight:int,ink:Color)->Label:
	var label:=Label.new()
	label.text=value
	label.add_theme_font_size_override("font_size",weight)
	label.add_theme_color_override("font_color",ink)
	label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_place(label,id,frame)
	return label

func _choice(id:String,frame:Rect2)->void:
	var select:=OptionButton.new()
	select.fit_to_longest_item=false
	Surface.action(select)
	select.add_theme_font_size_override("font_size",14)
	Surface.choices(select.get_popup())
	var names:=[caption("跟随画质"),caption("已开启"),caption("已关闭")]
	if id=="aa":
		names=[caption("跟随画质"),"TAA","FXAA","MSAA  2×","MSAA  4×","MSAA  8×","FSR 2   ·   ≤ 100%","FSR 2   ·   TAAU   ≤ 83%",caption("已关闭")]
	for value:String in names:select.add_item(value)
	select.selected=draft[id]
	select.item_selected.connect(func(index:int)->void:
		draft[id]=index
		if id=="aa":resolution.preview(resolution.height_limit,index)
		_update_profile())
	_place(select,id,frame)
	fields[id]=select
	ring.append(select)

func _slider(id:String,frame:Rect2)->void:
	var slider:=HSlider.new()
	slider.min_value=Profile.MINIMUM.get(id,0)
	slider.max_value=Profile.MAXIMUM[id]
	slider.step=1 if id=="ev" else 5
	slider.focus_mode=Control.FOCUS_ALL
	slider.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	var readout:=_label(id+"Value","",Rect2(frame.end.x-82.,frame.position.y,82.,26.),14,Surface.TEAL)
	readout.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	slider.value_changed.connect(func(v:float)->void:
		draft[id]=roundi(v)
		readout.text=("%+.1f EV"%(v*.1)) if id=="ev" else ("%d%%"%roundi(v))
		_update_profile())
	slider.value=draft[id]
	slider.value_changed.emit(slider.value)
	_place(slider,id,Rect2(frame.position,frame.size-Vector2(84.,0.)))
	fields[id]=slider
	ring.append(slider)

func _button(id:String,text_key:String,frame:Rect2,primary:bool)->Button:
	var b:=Button.new()
	b.text=caption(text_key)
	b.add_theme_font_size_override("font_size",14)
	Surface.action(b,primary)
	_place(b,id,frame)
	ring.append(b)
	return b

func _update_profile()->void:
	if _syncing:return
	var active:=Profile.selected(draft_grade,draft)
	if active==Profile.CUSTOM:
		_custom={"graphics":draft.duplicate(),"quality":draft_grade}
	var index:=preset.get_item_index(Profile.CUSTOM)
	preset.set_item_disabled(index,_custom.is_empty())
	var label:=caption("自定义")
	if not _custom.is_empty():label+="  ·  "+caption(Profile.NAMES[_custom.quality])
	preset.set_item_text(index,label)
	preset.show_profile(active)
	for key in ["aa","dof","relief","fog","water"]:
		var state:=caption("已开启" if Profile.automatic(key,draft_grade) else "已关闭")
		if key=="aa":state="TAA" if draft_grade==2 else "FXAA"
		fields[key].set_item_text(0,caption("跟随画质")+"  ·  "+state)

func _reset()->void:
	_change_grade(draft_grade)

func _change_grade(id:int)->void:
	_syncing=true
	if id==Profile.CUSTOM and not _custom.is_empty():
		draft_grade=_custom.quality
		draft=_custom.graphics.duplicate()
	elif id>=0 and id<=2:
		draft_grade=id
		draft=Profile.preset(id)
	resolution.preview(resolution.height_limit,draft.aa)
	for key in fields:
		var widget:Control=fields[key]
		if widget is OptionButton:widget.selected=draft[key]
		elif widget is HSlider:widget.value=draft[key]
	_syncing=false
	_update_profile()

func _apply()->void:
	Settings.set_graphics(draft,resolution.height_limit,draft_grade)
	_close()

func _close()->void:
	if finished:return
	finished=true
	if is_instance_valid(trigger) and trigger.is_visible_in_tree():trigger.grab_focus()
	queue_free()

func _input(event:InputEvent)->void:
	if finished or not is_visible_in_tree():return
	if event is InputEventKey and event.pressed:
		if event.keycode==KEY_ESCAPE and not event.echo:
			get_viewport().set_input_as_handled()
			_close()
		elif event.keycode==KEY_TAB and event.ctrl_pressed:
			get_viewport().set_input_as_handled()
