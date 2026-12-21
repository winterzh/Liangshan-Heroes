extends ColorRect
## Temporary interface lives only while the match is paused.
const Journal=preload("res://chronicle/archive/journal.gd")
const TITLES:=["快速存档","战局一","战局二","战局三"]
var manager
var hud
var content:VBoxContainer
var summary:Label
var back:Button
var ask:HBoxContainer
var selected:=""
var which:=""
var older:=false
var entries:={}
var rows:VBoxContainer
var _touch:=false

static func shortcut_help()->String:
	var load_key:="请点快速档载入" if KEY_F9 in Settings.keybinds.values() else "F9   快速读档"
	return "Ctrl + S   快速存档     "+load_key

func setup(owner_flow,current_hud)->void:
	manager=owner_flow
	hud=current_hud
	_touch=is_instance_valid(hud) and "touch_ui" in hud and hud.touch_ui
	process_mode=Node.PROCESS_MODE_ALWAYS
	z_index=305
	name="MarchJournal"
	color=Color("06171ed4")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center:=CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if _touch:
		_inset(center)
		get_viewport().size_changed.connect(_inset.bind(center))
	var shell:=PanelContainer.new()
	center.add_child(shell)
	var theme_box:=UITheme.glass(Color("0c2629fb"),14,13,Color("bfa573a0"))
	theme_box.set_content_margin_all(25.)
	shell.add_theme_stylebox_override("panel",theme_box)
	content=VBoxContainer.new()
	content.custom_minimum_size.x=968. if _touch else 792.
	content.add_theme_constant_override("separation",15)
	shell.add_child(content)
	var heading:=HBoxContainer.new()
	content.add_child(heading)
	_line(heading,"战局存读",29,UITheme.PAPER_DARK)
	if not _touch:
		_line(heading,shortcut_help(),15,UITheme.PAPER_MUTED).horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	rows=VBoxContainer.new()
	rows.add_theme_constant_override("separation",8)
	content.add_child(rows)
	summary=_line(content,"",17,UITheme.PAPER_MUTED)
	if _touch:
		summary.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		summary.custom_minimum_size.y=51.
	ask=HBoxContainer.new()
	ask.add_theme_constant_override("separation",13)
	ask.alignment=BoxContainer.ALIGNMENT_END
	content.add_child(ask)
	back=_button(ask,"回到暂停",_back,"Back")
	_list()

func _inset(center:CenterContainer)->void:
	var safe:Vector4=hud._logical_safe_insets()
	center.offset_left=safe.x
	center.offset_top=safe.y
	center.offset_right=-safe.z
	center.offset_bottom=-safe.w

func _line(parent:Control,text:String,size:int,tint:Color)->Label:
	var label:=Label.new()
	label.text=text
	label.add_theme_font_override("font",UITheme.locale_font())
	label.add_theme_color_override("font_color",tint)
	label.add_theme_font_size_override("font_size",size)
	label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	parent.add_child(label)
	return label

func _button(parent:Control,title:String,pressed:Callable,id:String,primary:=false)->Button:
	var button:=Button.new()
	button.name=id
	button.text=title
	button.custom_minimum_size=Vector2(120.,60.) if _touch else Vector2(89.,39.)
	button.add_theme_font_size_override("font_size",20 if _touch else 17)
	UITheme.action_style(button,primary)
	# Android may still dispatch the emulated mouse release to the old row.
	# Rebuild the slot list only after that event has left the viewport.
	button.pressed.connect(pressed, CONNECT_DEFERRED if _touch else 0)
	parent.add_child(button)
	return button

func _list(result:="")->void:
	for c in rows.get_children():
		rows.remove_child(c)
		c.queue_free()
	entries={}
	for data in manager.slots():entries[data.slot+("_old" if data.backup else "")]=data
	for i in Journal.SLOTS.size():
		var slot:String=Journal.SLOTS[i]
		var row:Dictionary=entries.get(slot,{})
		var old:Dictionary=entries.get(slot+"_old",{})
		var band:=PanelContainer.new()
		var style:=UITheme.glass(UITheme.INK_SOFT,8,0)
		style.set_content_margin_all(11.)
		band.add_theme_stylebox_override("panel",style)
		rows.add_child(band)
		var grid:=HBoxContainer.new()
		grid.add_theme_constant_override("separation",10)
		band.add_child(grid)
		_line(grid,TITLES[i],18,UITheme.PAPER_DARK).custom_minimum_size.x=85.
		var detail:=VBoxContainer.new()
		detail.custom_minimum_size.x=394.
		detail.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		grid.add_child(detail)
		var title:="空位"
		var stamp:="可保存当前进度"
		if not row.is_empty():
			title=str(row.title).trim_prefix("快速存档 · ").trim_prefix("战局 %d · "%i)
			if row.get("id","") in ["skirmish","custom_defense"] and not str(row.get("note","")).is_empty():
				title=str(row.note)
			stamp="%s    %02d:%02d"%[str(row.stamp),int(row.elapsed)/60,int(row.elapsed)%60] if row.get("valid",false) else "请试用上一次的备份"
		var book:=_line(detail,title,18,UITheme.PAPER)
		book.clip_text=true
		book.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		book.tooltip_text=str(row.get("note",""))
		book.mouse_filter=Control.MOUSE_FILTER_PASS
		_line(detail,stamp,15,UITheme.PAPER_MUTED)
		_button(grid,"保存",confirm.bind(slot,"save",false),"Save"+slot).disabled=manager.reason()!=""
		_button(grid,"读取",confirm.bind(slot,"load",false),"Load"+slot).disabled=not row.get("valid",false)
		var backup:=_button(grid,"上一次",confirm.bind(slot,"load",true),"Backup"+slot)
		backup.disabled=not old.get("valid",false)
		if not old.is_empty():backup.tooltip_text=str(old.title)+"   "+str(old.stamp)+"\n"+str(old.get("note",""))
	_cancel()
	if result!="":
		summary.text=result
		summary.add_theme_color_override("font_color",UITheme.COMPLETE)

func _cancel()->void:
	which=""
	selected=""
	older=false
	for c in ask.get_children():
		if c!=back:
			ask.remove_child(c)
			c.queue_free()
	back.text="回到暂停"
	summary.text=manager.reason() if manager.reason()!="" else "每个位置保留上一次可读备份。"
	summary.add_theme_color_override("font_color",UITheme.PAPER_MUTED)
	back.grab_focus()

func confirm(slot:String,action:String,backup:bool)->void:
	_cancel()
	selected=slot
	which=action
	older=backup
	var title:String=TITLES[Journal.SLOTS.find(slot)]
	if action=="save" and not entries.has(slot):
		_act()
		return
	summary.add_theme_color_override("font_color",UITheme.WARNING)
	if action=="save":summary.text="保存到「%s」？当前档将转为备份。"%title
	else:summary.text="读取「%s%s」？当前尚未保存的进度将丢失。"%[title," · 上一次" if backup else ""]
	if _touch:
		# A phone has no hover to inspect the previous save. Identify the
		# exact record before loading or replacing it, including backup time.
		var source:Dictionary=entries.get(slot+("_old" if backup else ""),{})
		if source.get("valid",false):
			summary.text+="\n%s    %s"%[source.get("stamp",""),str(source.get("title","")).left(52)]
	back.text="取消"
	_button(ask,"确认保存" if action=="save" else "确认读取",_act,"Confirm",true)

func _act()->void:
	if which=="" or is_queued_for_deletion():return
	if which=="save":
		var result:Dictionary=manager.save_slot(selected)
		_list(result.message)
		if not result.ok:summary.add_theme_color_override("font_color",UITheme.DANGER)
		return
	var request:={"slot":selected,"backup":older}
	var stage=manager.scene()
	if stage:stage.action.emit("resume",request)

func _back()->void:
	if which!="":
		_cancel()
		return
	if is_instance_valid(hud):hud.show_pause()
	queue_free()

func _input(event:InputEvent)->void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_back()
