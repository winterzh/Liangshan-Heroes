extends Control
## 地图上的布兵、波次和单位手册共用此入口。调用方持有地图及外层撤销历史。
signal applied(data:Dictionary, unit_key:String)
signal canceled()

const Book = preload("res://chronicle/studio/roster_book.gd")
const CopyForm = preload("res://chronicle/studio/roster_copy.gd")
const Fields = preload("res://chronicle/studio/roster_fields.gd")
const UI = preload("res://chronicle/studio/roster_ink.gd")
const Ink = preload("res://ui/ink.gd")
const Touch = preload("res://scripts/touch_shell.gd")
const Slate = preload("res://chronicle/studio/touch_desk.gd")
const Words = preload("res://chronicle/studio/touch_words.gd")
const Display = preload("res://chronicle/front/diorama.gd")
const UNIT := Book.UNITS
const SKILL := Book.SPELLS
const FRAME := Vector2(1032,724)
const MODES := ["单位","技能","已修改"]
const SLOT_NAMES := ["Q","W","E","R"]

var book := Book.new()
var section := UNIT
var current := ""
var selected_unit := ""
var tab := 0
var mode := 0
var filter := ""
var finished := true
var _updating := false
var _origin := ""
var _current_query := ["","",""]
var _filter_keys := ["","",""]
var _pending := {}
var _controls := {}
var _frame:Control
var _head:Control
var _page:Control
var _status:Label
var _help:Label
var _search:LineEdit
var _filter:OptionButton
var _table:Tree
var _counter:Label
var _rows := {}
var _undo:Button
var _redo:Button
var _reset:Button
var _popup:Control
var _chooser:Tree
var _find:LineEdit
var _target := ""
var _trigger:Control
var _preview_meshes := {}


func open(data:Dictionary, unit_key:String="", ability_id:String="") -> void:
	finished = true
	if is_instance_valid(_frame):
		_trigger = null
		_filter = null
		_target = ""
		_rows.clear()
		UI.clear(self)
	book.setup(data)
	section = SKILL if ability_id!="" and book.exists(SKILL,ability_id) else UNIT
	selected_unit = unit_key if book.exists(UNIT,unit_key) else ""
	_origin = ""
	_pending.clear()
	_controls.clear()
	_current_query = ["","",""]
	_filter_keys = ["","",""]
	_popup = null
	tab = 0
	mode = 1 if section==SKILL else 0
	if section==SKILL:
		current = ability_id
		selected_unit = book.owner(current,selected_unit)
		if unit_key!="" and selected_unit==unit_key:_origin = unit_key
	else:
		if selected_unit=="":selected_unit = book.units[0]
		current = selected_unit
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	if not resized.is_connected(_fit):resized.connect(_fit)
	if not get_viewport().gui_focus_changed.is_connected(_contain_focus):
		get_viewport().gui_focus_changed.connect(_contain_focus)
	_frame = UI.area(self,"Ledger",Rect2(Vector2.ZERO,FRAME))
	_frame.draw.connect(_paper)
	_fit()
	_build()
	finished = false
	_catalogue(true)
	_render()
	if unit_key=="" and ability_id=="":_search.grab_focus()
	else:_table.grab_focus()
	if (unit_key!="" and not book.exists(UNIT,unit_key)) or (ability_id!="" and not book.exists(SKILL,ability_id)):
		_note("没有找到目标，已打开单位手册。",true)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("061216b8"))


func _fit() -> void:
	if not is_instance_valid(_frame):return
	if Touch.enabled():
		Slate.fit(self,_frame,FRAME)
		queue_redraw()
		return
	var ratio := minf(1.,minf((size.x-12.)/FRAME.x,(size.y-12.)/FRAME.y))
	_frame.scale = Vector2.ONE*maxf(.1,ratio)
	_frame.position = ((size-FRAME*_frame.scale)*.5).floor()
	queue_redraw()


func _paper() -> void:
	Ink.frame(_frame,Rect2(Vector2.ONE,FRAME-Vector2(2,2)),UI.DARK,Color("a18f66"),true)
	Ink.rule(_frame,Vector2(24,61),984,UI.GOLD,.268)
	Ink.rule(_frame,Vector2(24,649),984,Color("877c59"),.268)
	_frame.draw_line(Vector2(304,77),Vector2(304,634),UI.LINE)


func _build() -> void:
	UI.title(_frame,"Title",UI.text("单位与技能"),Rect2(24,15,262,35),26,UI.GOLD,0)
	UI.title(_frame,"Scope",UI.text("仅对当前地图生效"),Rect2(299,17,396,32),16,UI.MUTED)
	_undo = UI.button(_frame,"Undo",UI.text("撤销"),Rect2(709,17,81,32),_history.bind(false))
	_redo = UI.button(_frame,"Redo",UI.text("重做"),Rect2(797,17,81,32),_history.bind(true))
	_reset = UI.button(_frame,"Restore",UI.text("恢复原值"),Rect2(888,17,120,32),_restore)
	for i in MODES.size():
		UI.button(_frame,"Mode%d"%i,UI.text(MODES[i]),Rect2(24+i*88,76,86,34),_mode.bind(i))
	_search = UI.input(_frame,"Search",Rect2(24,120,262,33),"",UI.text("搜索姓名、技能或代号"))
	_search.clear_button_enabled = not Touch.enabled()
	_search.max_length = 128
	_search.text_changed.connect(_query)
	_search.text_submitted.connect(_submit_search)
	_table = UI.table(_frame,"List",Rect2(24,206,262,395))
	_table.item_selected.connect(_browse)
	_table.item_activated.connect(_activate)
	_counter = UI.title(_frame,"Counter","",Rect2(26,605,260,31),15,UI.MUTED)
	if Touch.enabled():
		_table.size.y=386
		_counter.position.x=82.
		_counter.size.x=144.
		_counter.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		UI.button(_frame,"ListUp","↑",Rect2(24,598,52,40),Slate.page.bind(_table,-1),"link",22)
		UI.button(_frame,"ListDown","↓",Rect2(234,598,52,40),Slate.page.bind(_table,1),"link",22)
	_head = UI.area(_frame,"Heading",Rect2(324,77,684,135))
	_page = UI.area(_frame,"Detail",Rect2(324,222,684,414))
	_status = UI.title(_frame,"Status","",Rect2(24,659,671,28),16,UI.JADE)
	_help = UI.title(_frame,"Hint","",Rect2(24,685,689,24),14,UI.MUTED)
	var strip_height := 43 if Touch.enabled() else 35
	UI.button(_frame,"Cancel",UI.text("取消")+"  Esc",Rect2(719,668,125,strip_height),_cancel)
	UI.button(_frame,"Apply",UI.text("应用到本关"),Rect2(854,668,154,strip_height),_apply,"primary",17)
	if Touch.enabled():
		for b in [_undo,_redo,_reset]:
			b.position.y=12.
			b.size.y=40.
		UI.button(_frame,"FieldsUp","↑",Rect2(579,668,59,43),_page_fields.bind(-1),"link",22)
		UI.button(_frame,"FieldsDown","↓",Rect2(647,668,59,43),_page_fields.bind(1),"link",22)


func _page_fields(direction:int) -> void:
	Slate.page(_page.get_node_or_null("Scroll"),direction)


func _contain_focus(control:Control) -> void:
	if finished or not is_visible_in_tree():return
	var area := _popup if is_instance_valid(_popup) else _frame
	if area!=control and not area.is_ancestor_of(control):
		_restore_focus.call_deferred()


func _restore_focus() -> void:
	if finished or not is_inside_tree() or not is_visible_in_tree():return
	if is_instance_valid(_popup):_find.grab_focus()
	else:_table.grab_focus()


func _input(event:InputEvent) -> void:
	if finished or not is_visible_in_tree() or not event is InputEventKey or not event.pressed:return
	if event.keycode==KEY_F5:
		get_viewport().set_input_as_handled()
	elif event.keycode==KEY_F and DesktopHost.shortcut(event) and not event.echo:
		var search := _find if is_instance_valid(_popup) else _search
		search.grab_focus()
		search.select_all()


func back() -> void:
	if finished:return
	if is_instance_valid(_popup):
		_hide_picker()
		return
	for target in [_filter]+_controls.values():
		if is_instance_valid(target) and target is OptionButton and target.get_popup().visible:
			target.get_popup().hide()
			return
	if _origin!="" and section==SKILL:
		_jump(UNIT,_origin,2)
		return
	_cancel()


func _cancel() -> void:
	if finished:return
	finished = true
	canceled.emit()


func _apply() -> void:
	if finished or is_instance_valid(_popup) or not _flush():return
	if not book.valid():
		_note(book.error,true)
		return
	finished = true
	applied.emit(book.data.duplicate(true),selected_unit if book.exists(UNIT,selected_unit) else "")


func _note(message:String="", fail:=false, formatted:=false) -> void:
	var u := book.changes(UNIT).size()
	var a := book.changes(SKILL).size()
	if message=="":message=Localize.format_text("本关已修改   单位 %d   ·   技能 %d",[u,a])
	elif not formatted:message=UI.text(message)
	_status.text = message
	_status.tooltip_text = _status.text
	_status.mouse_filter = Control.MOUSE_FILTER_PASS
	_status.add_theme_color_override("font_color",UI.RED if fail else UI.JADE)
	_undo.disabled = book.undo.is_empty() and _pending.is_empty()
	_redo.disabled = book.redo.is_empty() or not _pending.is_empty()
	_reset.disabled = not book.edited(section,current)
	var custom := current not in (Defs.UNITS if section==UNIT else Defs.ABILITIES)
	_reset.text = UI.text("移除此项" if custom else "恢复原值")
	_reset.tooltip_text = UI.text("删除自定义记录，可撤销。" if custom else "仅清除此条记录的本关改动，可撤销。")
	UI.accent(_reset,"danger" if custom and not _reset.disabled else "")


func _mode(index:int) -> void:
	if not _flush():return
	mode = index
	_catalogue(true)
	_select_first()


func _catalogue(reveal:=false) -> void:
	_updating = true
	for i in MODES.size():
		UI.accent(_frame.get_node("Mode%d"%i),"on" if mode==i else "off")
	if is_instance_valid(_filter):
		_frame.remove_child(_filter)
		_filter.queue_free()
	var choices := {"":"全部单位","used":"本关在用","天罡":"天罡","地煞":"地煞","英雄·大将":"英雄·大将","兵卒":"兵卒","建筑":"建筑","local":"自定义单位"}
	if mode==1:choices={"":"全部技能","used":"本关在用","active":"主动技能","passive":"被动技能","orphan":"未装备技能"}
	if mode==2:choices={"":"所有改动",UNIT:"改过的单位",SKILL:"改过的技能"}
	filter = _filter_keys[mode]
	_filter = UI.menu(_frame,"Filter",Rect2(24,163,262,33),choices,filter,_filtered)
	_search.text = _current_query[mode]
	_updating = false
	_refill(reveal)


func _filtered(value:String) -> void:
	if not _flush():
		for i in _filter.item_count:
			if _filter.get_item_metadata(i)==filter:_filter.select(i)
		return
	filter = value
	_filter_keys[mode] = value
	_refill()
	_select_first()


func _query(value:String) -> void:
	if _updating:return
	_current_query[mode]=value
	_refill()


func _submit_search(value:String) -> void:
	# 某些输入法会在同一帧确认汉字并发送回车，text_changed 可能稍后才分发。
	_query(value)
	_select_first()


func _included(kind:String,key:String) -> bool:
	match filter:
		"":return true
		"used":
			if kind==UNIT:return key in book.usage
			for unit in book.owners.get(key,[]):
				if unit in book.usage:return true
			return false
		"local":return key not in Defs.UNITS
		"passive":return book.row(kind,key).get("passive",false)
		"active":return not book.row(kind,key).get("passive",false)
		"orphan":return not book.owners.has(key)
		UNIT,SKILL:return filter==kind
	return kind==UNIT and book.group(key)==filter


func _caption(kind:String,key:String) -> String:
	if kind==UNIT and key in Bios.STAR:
		return "%03d  %s" % [book.rank_of(key),book.title(kind,key)]
	return book.title(kind,key)


func _secondary(kind:String,key:String) -> String:
	if kind==SKILL:
		var owner := book.owner(key,selected_unit)
		if owner!="":return book.title(UNIT,owner)
		return UI.text("未装备")
	if key in Bios.STAR:return UI.text(Bios.STAR[key][2])
	if Touch.enabled() and book.row(kind,key).get("captive",false):return Words.get_text("bound")
	if key not in Defs.UNITS:return UI.text("自定义")
	return UI.text(book.group(key))


func _matches(kind:String,key:String,needle:String) -> bool:
	if needle.is_empty():return true
	var item := book.row(kind,key)
	var words := [key,book.title(kind,key),item.get("name",""),_secondary(kind,key)]
	if kind==UNIT:
		if key in Bios.STAR:words.append_array(Bios.STAR[key])
		for id in book.bound(key):
			words.append(id)
			words.append(book.title(SKILL,id))
	else:
		var k:String = item.get("effect",{}).get("kind","")
		words.append(k)
		words.append(Fields.KINDS.get(k,""))
		words.append(UI.text(Fields.KINDS.get(k,"")))
		for who in book.owners.get(key,[]):
			words.append(who)
			words.append(book.title(UNIT,who))
	return " ".join(words).to_lower().contains(needle)


func _refill(reveal:=false) -> void:
	if finished or _updating:return
	_updating=true
	_rows.clear()
	_table.clear()
	var root := _table.create_item()
	var needle := _search.text.strip_edges().to_lower()
	var selected:TreeItem
	for kind in [UNIT,SKILL]:
		if (kind==UNIT and mode==1) or (kind==SKILL and mode==0):continue
		var keys := book.changes(kind) if mode==2 else (book.units if kind==UNIT else book.spells)
		for key in keys:
			if not _included(kind,key) or not _matches(kind,key,needle):continue
			var surname := _secondary(kind,key)
			if mode==2:
				surname = UI.text("单位") if kind==UNIT else (UI.text("技能")+" · "+surname)
			var item := UI.line(root,[kind,key],_caption(kind,key),surname,book.title(kind,key)+"   "+key,book.edited(kind,key))
			_rows[kind+"/"+key] = item
			if kind==section and current==key:selected = item
	if selected:
		selected.select(0)
		if reveal:_table.scroll_to_item(selected)
	_counter.text = Localize.format_text("共 %d 项",[_rows.size()])+("" if Touch.enabled() else DesktopHost.hint("     Ctrl + F")) if _rows else UI.text("没有匹配项，请更换筛选条件。")
	_updating=false


func _select_first() -> void:
	if not _rows:return
	var first := _table.get_root().get_first_child()
	first.select(0)
	_table.scroll_to_item(first)
	_browse()


func _browse() -> void:
	if _updating or not _table.get_selected():return
	var pair:Array = _table.get_selected().get_metadata(0)
	if pair[0]==section and pair[1]==current:return
	if not _flush():
		_updating=true
		var old:TreeItem=_rows.get(section+"/"+current)
		if old:old.select(0)
		else:_table.deselect_all()
		_updating=false
		return
	_open_record(pair[0],pair[1],0)


func _activate() -> void:
	_browse()
	if _pending:return
	if is_instance_valid(_controls.get("name")):_controls.name.grab_focus()


func _open_record(kind:String,key:String,index:int) -> void:
	section = kind
	current = key
	selected_unit = key if kind==UNIT else book.owner(key,selected_unit)
	_origin = ""
	tab = index
	_render()


func _jump(kind:String,key:String,index:=0) -> void:
	if not _flush() or not book.exists(kind,key):return
	mode = 0 if kind==UNIT else 1
	_filter_keys[mode]=""
	_current_query[mode]=""
	_open_record(kind,key,index)
	_catalogue(true)
	_table.grab_focus()


func _to_skill(id:String) -> void:
	var owner := selected_unit
	_jump(SKILL,id)
	if section==SKILL and current==id and owner==selected_unit:_origin = owner


func _history(forward:bool) -> void:
	if not _pending.is_empty():
		_pending.clear()
		_render()
		_note("已撤回未提交的输入。")
		return
	var change := book.step(forward)
	if change.is_empty():return
	_after_record(change.section,change.key)
	_note("已重做。" if forward else "已撤销。")


func _after_record(kind:String,key:String) -> void:
	if not book.exists(kind,key):
		kind = UNIT
		key = selected_unit if book.exists(UNIT,selected_unit) else book.units[0]
	_jump(kind,key,tab if kind==section else 0)


func _restore() -> void:
	_pending.clear()
	if book.restore(section,current):
		_after_record(section,current)
		_note("已撤回本项改动。")
	else:_note(book.error,true,true)


func _clone() -> void:
	if not _flush():return
	var key := book.clone_unit(current)
	if key=="":
		_note(book.error,true)
		return
	_jump(UNIT,key)
	_controls.name.grab_focus()
	_note(UI.text("已复制为 %s。可继续改名，应用后在本关布置。") % key,false,true)


func _copy_skill() -> void:
	if section!=SKILL or is_instance_valid(_popup) or not _flush():return
	_trigger = _head.get_node("CopySkill")
	var form := CopyForm.new()
	_popup = form
	UI.mount(_frame,form,"SkillCopy",Rect2(Vector2.ZERO,FRAME))
	form.canceled.connect(_hide_picker)
	form.confirmed.connect(_copy_done)
	form.open(book,current,selected_unit)
	_find = form.field


func _copy_done(id:String,unit:String) -> void:
	var previous := _origin
	_hide_picker()
	_jump(SKILL,id)
	_origin = unit if unit!="" else previous
	_controls.name.grab_focus()
	_note(UI.text("已复制并装备给 %s。") % book.title(UNIT,unit) if unit!="" else UI.text("已复制为独立技能，原技能保持不变。"),false,true)


func _tab(index:int) -> void:
	if not _flush():return
	tab = index
	_render()
	_head.get_node("Tab%d"%index).grab_focus()


func _render() -> void:
	_updating = true
	_controls.clear()
	_pending.clear()
	UI.clear(_head)
	UI.clear(_page)
	_updating = false
	_heading()
	_help.text = Words.get_text("field") if Touch.enabled() else UI.text("数字用原作逻辑单位，时间为秒。输入后按回车或移开焦点。")
	if section==UNIT:
		match tab:
			0:_groups(Fields.COMBAT)
			1:_groups(Fields.ECONOMY)
			2:_slots()
			3:_looks()
	else:
		match tab:
			0:_basics()
			1:_effects()
			2:_owners()
	if Touch.enabled():
		var sc:=_page.get_node_or_null("Scroll") as ScrollContainer
		var more:bool=sc!=null and sc.get_node("Content").custom_minimum_size.y>sc.size.y
		_frame.get_node("FieldsUp").visible=more
		_frame.get_node("FieldsDown").visible=more
		_help.size.x=544. if more else 689.
		_status.size.x=544. if more else 671.
	_help.tooltip_text = _help.text
	_help.mouse_filter = Control.MOUSE_FILTER_PASS
	_note()


func _image(key:String) -> Texture2D:
	if key=="":return null
	var tex := Art.lookup("portraits",key)
	return tex if tex else Art.building_texture(key)


func _heading() -> void:
	var unit := section==UNIT
	var d := book.row(section,current)
	var model := book.model(current) if unit else ""
	var art := _image(model) if unit else Art.lookup("skills",current)
	if art:UI.picture(_head,"Portrait",art,Rect2(2,2,84,84))
	else:
		Ink.panel(_head,Rect2(0,0,88,88),UI.INPUT,UI.LINE,1)
		UI.title(_head,"Monogram",book.title(section,current).left(1),Rect2(0,0,88,88),39,UI.GOLD,1,HORIZONTAL_ALIGNMENT_CENTER)
	# The rendered value also becomes the field's committed baseline.
	# Browsing localized defaults must never create a scenario override.
	var name_box := UI.input(_head,"Name",Rect2(103,2,271,39),book.title(section,current),UI.text("名称"),22)
	name_box.max_length = 128
	name_box.add_theme_font_override("font",Ink.face(0))
	name_box.add_theme_color_override("font_color",UI.GOLD)
	_text_field(name_box,"name")
	var info := UI.text(book.group(current)) if unit else UI.text("技能")
	var detail := ""
	if unit and current in Bios.STAR:detail = UI.text(Bios.STAR[current][2])
	if not unit:detail = UI.text(Fields.KINDS.get(d.get("effect",{}).get("kind",""),""))
	var available := 155. if unit else 134.
	if detail!="":info += "   "+detail
	var caption := info
	if detail!="" and Ink.face(2).get_string_size(info,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x>available:
		caption=detail
	var role := UI.title(_head,"Class",caption,Rect2(390,6,available,32),16,UI.JADE)
	role.tooltip_text=info
	role.mouse_filter=Control.MOUSE_FILTER_PASS
	if unit:
		var clone := UI.button(_head,"Clone",UI.compact("复制为新单位",129.),Rect2(548,4,135,34),_clone,"link")
		clone.tooltip_text=UI.text("复制为新单位")
	else:
		var duplicate_button := UI.button(_head,"CopySkill",UI.compact("复制为新技能",150.),Rect2(527,4,156,34),_copy_skill,"link")
		duplicate_button.tooltip_text=UI.text("复制为新技能")
	var where := str(book.usage.get(current,"")) if unit else ""
	if unit and model!="" and model!=current:where += "  "+UI.text("借用外观")+" · "+UI.text(Defs.UNITS[model].name)
	var info_width := 338.
	if not unit:
		var count:int = book.owners.get(current,[]).size()
		where = Localize.format_text("本关共用此技能的单位类型   %d",[count])
		if selected_unit!="":
			info_width=170.
			where = Localize.format_text("使用者   %d",[count])
			UI.button(_head,"Owner",UI.text("返回")+" · "+book.title(UNIT,selected_unit),Rect2(527,46,156,34),_jump.bind(UNIT,selected_unit,2),"link")
	UI.title(_head,"Key",current,Rect2(105,48,233,31),16,UI.MUTED)
	UI.title(_head,"Source",where,Rect2(345,48,info_width,31),15,UI.MUTED,2,HORIZONTAL_ALIGNMENT_RIGHT)
	var pages := Fields.UNIT_PAGES if unit else Fields.SPELL_PAGES
	var w := floorf(684./pages.size())
	for i in pages.size():
		UI.button(_head,"Tab%d"%i,UI.text(pages[i]),Rect2(i*w,100,w-3,34),_tab.bind(i),"on" if i==tab else "off",17)


func _scroll() -> Control:
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	sc.follow_focus=true
	UI.mount(_page,sc,"Scroll",Rect2(0,0,684,414))
	var body := UI.area(sc,"Content",Rect2(0,0,664,414))
	body.custom_minimum_size=Vector2(664,414)
	body.mouse_filter=Control.MOUSE_FILTER_PASS
	return body


func _group(body:Control,title:String,y:float) -> float:
	Ink.panel(body,Rect2(0,y+5,3,17),UI.GOLD)
	UI.title(body,"Header"+str(int(y)),title,Rect2(12,y,252,26),16,UI.GOLD,0)
	Ink.panel(body,Rect2(265,y+13,394,1),UI.LINE)
	return y+31.


func _pairs(body:Control,keys:Array,y:float) -> float:
	var i := 0
	var spacing := 47. if Touch.enabled() else 39.
	for key in keys:
		_field(body,key,Vector2((i%2)*341,y+floorf(i*.5)*spacing))
		i+=1
	return y+ceilf(keys.size()*.5)*spacing


func _groups(sections:Array) -> void:
	var body := _scroll()
	var y := 0.
	for group in sections:
		y = _group(body,UI.text(group[0]),y)
		y = _pairs(body,group[1],y)+8.
	body.custom_minimum_size.y = y


func _basics() -> void:
	var body := _scroll()
	var row := book.row(SKILL,current)
	var y := _group(body,UI.text("施放"),0.)
	y = _pairs(body,Fields.spell_fields(row),y)
	y = _group(body,UI.text("技能说明"),y+6.)
	var desc := TextEdit.new()
	desc.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	desc.text = str(row.get("desc",""))
	if not book.data.get(SKILL,{}).get(current,{}).has("desc"):
		desc.text = UI.text(desc.text)
	desc.placeholder_text = UI.text("输入技能说明")
	desc.add_theme_font_override("font",Ink.face(2))
	desc.add_theme_font_size_override("font_size",16)
	desc.add_theme_color_override("font_color",UI.PAPER)
	desc.add_theme_color_override("caret_color",UI.JADE)
	for state in ["normal","focus"]:
		var style := Ink.box(UI.INPUT,UI.LINE if state=="normal" else UI.JADE,1)
		style.set_content_margin_all(7.)
		desc.add_theme_stylebox_override(state,style)
	UI.mount(body,desc,"Description",Rect2(1,y,659,98))
	_text_field(desc,"desc")
	body.custom_minimum_size.y = y+104.
	_help.text = UI.text("技能改动会影响本关所有使用者。有分级冷却时，优先读取各等级的数值。")


func _effects() -> void:
	var body := _scroll()
	var row := book.row(SKILL,current)
	var kind := str(row.get("effect",{}).get("kind",""))
	UI.title(body,"KindLabel",UI.text("效果类型"),Rect2(1,0,106,34),16,UI.GOLD,0)
	var b := UI.button(body,"Kind",UI.text(Fields.KINDS.get(kind,kind))+"   ·   "+kind,Rect2(113,0,346,34),Callable(),"link")
	b.pressed.connect(_pick.bind("effect.kind",b))
	_controls["effect.kind"]=b
	UI.title(body,"KindHelp",UI.text("更换类型将重置参数"),Rect2(473,0,193,34),15,UI.MUTED)
	var fields := Fields.effects(row)
	var present := []
	var optional := []
	for p in fields:
		if book.get_value(section,current,p)!=null:present.append(p)
		else:optional.append(p)
	var y := 48.
	for pair in [["当前参数",present],["可选参数",optional]]:
		if pair[1].is_empty():continue
		y = _group(body,UI.text(pair[0]),y)
		y = _pairs(body,pair[1],y)+7.
	if fields.is_empty():
		UI.title(body,"None",UI.text("该效果由战斗规则控制，无额外数值。"),Rect2(0,65,665,45),16,UI.MUTED)
	body.custom_minimum_size.y = y
	_help.text = UI.text("分级数值以逗号分隔。未设置的参数留空。切换效果类型后可用撤销恢复。")
	if kind=="slow_aura":_help.text=UI.text("每级减速量最多为三分之一。光环范围取自基本属性中的技能范围。")
	if kind=="weapon_toggle":_help.text=UI.text("切换近战与远程。请同时勾选所属单位的「可拔刀」。")


func _owners() -> void:
	var body := _scroll()
	var list:Array = book.owners.get(current,[])
	var y := _group(body,UI.text("使用此技能的单位"),0.)
	for key in list:
		var b := UI.button(body,"Owner_"+key,_caption(UNIT,key)+"     ·     "+key,Rect2(0,y,660,34),_jump.bind(UNIT,key,2),"link")
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		y+=40.
	if list.is_empty():
		UI.title(body,"None",UI.text("目前没有单位装备此技能，仍可编辑或撤回它的改动。"),Rect2(2,y,662,42),16,UI.MUTED)
	body.custom_minimum_size.y = y
	_help.text = UI.text("选择单位，返回它的技能配置。")


func _field(body:Control,path:String,position:Vector2) -> void:
	var id := path.replace(".","_")
	var spec := Fields.types(book,section,current,path)
	var value:Variant = book.get_value(section,current,path)
	var source := Fields.caption(section==UNIT,path)
	var suffix := ""
	if path!="effect.banner_variants" and (value is Array or spec.has(TYPE_ARRAY) and not spec.has(TYPE_INT)):
		suffix=UI.text(" · 级")
	var width := 113. if Localize.locale in ["zh_CN","zh_TW"] else 146.
	var label := UI.compact(source,width,suffix)
	var cap := UI.title(body,"Label_"+id,label,Rect2(position,Vector2(width,39 if Touch.enabled() else 32)),16,UI.PAPER if value!=null else UI.MUTED)
	var hint := UI.text(source)+suffix+"   "+path
	if section==SKILL:
		var note := Book.Limits.note(path.get_slice(".",path.count(".")),str(book.get_value(SKILL,current,"effect.kind")))
		if note!="":hint+="\n"+UI.text(note)
	cap.tooltip_text=hint
	cap.mouse_filter=Control.MOUSE_FILTER_PASS
	var field_rect := Rect2(position+Vector2(width+1.,0),Vector2(318.-width,39 if Touch.enabled() else 32))
	var target:Control
	if path in ["trained_at","effect.unit"]:
		var detail := book.title(UNIT,str(value)) if value!=null and value!="" else UI.text("未指定")
		var pick := UI.button(body,id,detail+"   ›",field_rect,Callable(),"link")
		pick.pressed.connect(_pick.bind(path,pick))
		target = pick
	elif spec.has(TYPE_BOOL):
		var flag := UI.button(body,id,"",field_rect,Callable())
		flag.pressed.connect(_flag.bind(path,flag))
		_flag_style(flag,value==true)
		target = flag
	elif Fields.CHOICES.has(path) or spec.has(TYPE_STRING) and not spec.has(TYPE_COLOR):
		var options:Dictionary = Fields.CHOICES.get(path,{}).duplicate()
		if options.is_empty():
			for k in spec[TYPE_STRING]:options[k]=k
		if value==null and options.has(""):value=""
		target = UI.menu(body,id,field_rect,options,value,_choice.bind(path))
	else:
		var shown := Fields.display(value)
		var prompt := UI.text("未设置") if not spec.has(TYPE_ARRAY) else UI.text("按等级用逗号分隔")
		var box := UI.input(body,id,field_rect,shown,prompt)
		box.max_length = 99
		_text_field(box,path)
		target = box
		if shown!="":hint+="\n"+shown
	target.tooltip_text=hint
	_controls[path] = target


func _flag_style(b:Button,value:bool) -> void:
	b.text = "●   "+UI.text("开") if value else "○   "+UI.text("关")
	UI.accent(b,"on" if value else "toggle")


func _flag(path:String,trigger:Button) -> void:
	if not _flush():return
	var value:bool = book.get_value(section,current,path)!=true
	if _write(path,value):_flag_style(trigger,value)


func _choice(value:Variant,path:String) -> void:
	if _flush() and _write(path,value):return
	var field:OptionButton = _controls[path]
	var original:Variant=book.get_value(section,current,path)
	field.select(-1)
	for i in field.item_count:
		if field.get_item_metadata(i)==original:field.select(i)


func _text_field(field:Control,path:String) -> void:
	_controls[path] = field
	field.set_meta("committed",field.get("text"))
	if field is LineEdit:
		field.text_changed.connect(_changed.bind(path))
		field.text_submitted.connect(func(_s):_flush())
	elif field is TextEdit:
		field.text_changed.connect(func():_changed(field.text,path))
	field.focus_exited.connect(_leave.bind(field,path))
	if Touch.enabled():
		var part:=path.get_slice(".",path.count("."))
		var number:=part not in ["name","desc","abilities","color","tint","banner_variants"]
		var caption:String=UI.text(Fields.caption(section==UNIT,path)) if number else field.placeholder_text
		UI.TouchEntry.bind_field(field,number,caption,_leave.bind(field,path))


func _changed(value:String,path:String) -> void:
	if _updating or finished:return
	var field:Control = _controls[path]
	if value==field.get_meta("committed"):_pending.erase(path)
	else:_pending[path] = value
	field.add_theme_color_override("font_color",UI.GOLD if path=="name" else UI.PAPER)
	_note()


func _leave(field:Control,path:String) -> void:
	if _updating or finished or not is_inside_tree() or _controls.get(path)!=field:return
	_read_text(field,path)
	if _pending.has(path):_commit(path)


func _read_text(field:Control,path:String) -> void:
	if not field.has_meta("committed"):return
	var live:String = field.get("text")
	if live!=field.get_meta("committed"):_pending[path] = live
	else:_pending.erase(path)


func _flush() -> bool:
	if finished or _updating:return false
	# 焦点转移、提交、选择下一条均可能早于文本框的延后通知。
	for path in _controls:_read_text(_controls[path],path)
	for path in _pending.keys():
		if not _commit(path):
			var field:Control = _controls[path]
			field.grab_focus()
			return false
	return true


func _commit(path:String) -> bool:
	var field:Control = _controls[path]
	var raw:String = _pending[path]
	var result := Fields.parse(path,raw,Fields.types(book,section,current,path))
	if raw.strip_edges()=="" and path.begins_with("effect.") and path!="effect.kind":
		result = {"value":null}
	if result.has("error") or not _write(path,result.value):
		field.add_theme_color_override("font_color",UI.RED)
		_note(UI.text(Fields.caption(section==UNIT,path))+"   "+UI.text(str(result.get("error",book.error))),true,true)
		return false
	field.set_meta("committed",raw)
	_pending.erase(path)
	if path=="abilities":_refresh_slots()
	if path in ["effect.slow","effect.self_atk","effect.self_lifesteal"]:
		var pair := path+"_dur" if path!="effect.self_atk" else "effect.self_dur"
		if _controls.has(pair) and not _pending.has(pair) and _controls[pair] is LineEdit:
			var box:LineEdit = _controls[pair]
			box.text = Fields.display(book.get_value(section,current,pair))
			box.set_meta("committed",box.text)
	_note()
	return true


func _write(path:String,value:Variant) -> bool:
	if not book.edit(section,current,path,value):
		_note(book.error,true)
		return false
	if _rows.has(section+"/"+current):
		var entry:TreeItem = _rows[section+"/"+current]
		entry.set_text(0,_caption(section,current))
		entry.set_custom_color(0,UI.JADE if book.edited(section,current) else UI.PAPER)
	_note()
	return true


func _slots() -> void:
	for i in 5:
		var path := "ability" if i==0 else "slot%d"%(i-1)
		var y := 6.+i*56.+(11. if i else 0.)
		UI.title(_page,"SlotLabel%d"%i,UI.text("主技能") if i==0 else SLOT_NAMES[i-1],Rect2(0,y,72,37),16,UI.GOLD,0)
		UI.picture(_page,"Icon%d"%i,null,Rect2(77,y+1,35,35))
		UI.title(_page,"SkillName%d"%i,"",Rect2(126,y-6,254,26),17)
		UI.title(_page,"SkillKey%d"%i,"",Rect2(126,y+18,254,23),14,UI.MUTED)
		var choose := UI.button(_page,"Pick_"+path,"",Rect2(385,y+1,92,34),Callable(),"link")
		choose.pressed.connect(_pick.bind(path,choose))
		UI.button(_page,"Edit_"+path,UI.text("编辑技能"),Rect2(484,y+1,111,34),_edit_slot.bind(i))
		UI.button(_page,"Clear_"+path,UI.text("卸下"),Rect2(602,y+1,81,34),_assign.bind(path,""))
		if i==0:Ink.panel(_page,Rect2(0,54,684,1),UI.LINE)
	_refresh_slots()
	var y := _group(_page,UI.text("技能组代号"),304)
	var line := UI.input(_page,"AbilityIds",Rect2(0,y,684,34),Fields.display(book.get_value(UNIT,current,"abilities")),UI.text("最多四项，逗号分隔"))
	line.max_length=340
	_text_field(line,"abilities")
	UI.title(_page,"Order",UI.text("按 Q、W、E、R 依次装备。卸下后，后面的技能会依次前移。"),Rect2(1,374,682,30),15,UI.MUTED)
	_help.text = UI.text("主技能与技能组分别配置。改动技能会影响本关所有使用者。")


func _refresh_slots() -> void:
	var unit := book.row(UNIT,current)
	var equipped:Array = unit.get("abilities",[])
	var ids := [unit.get("ability","")]+equipped
	for i in 5:
		var path := "ability" if i==0 else "slot%d"%(i-1)
		var key:String = ids[i] if i<ids.size() else ""
		var label:Label = _page.get_node("SkillName%d"%i)
		label.text = UI.text("未装备") if key=="" else book.title(SKILL,key)
		var pixels := UI.fit_size(label.text,label.size.x,17)
		var wrap := Ink.face(2).get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels).x>label.size.x
		label.add_theme_font_size_override("font_size",pixels)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wrap else TextServer.AUTOWRAP_OFF
		label.max_lines_visible = 2 if wrap else 1
		label.size.y = 46. if wrap else 26.
		label.tooltip_text = label.text+("\n"+key if key!="" else "")
		label.mouse_filter = Control.MOUSE_FILTER_PASS
		label.add_theme_color_override("font_color",UI.PAPER if key!="" else UI.MUTED)
		var key_label:Label = _page.get_node("SkillKey%d"%i)
		key_label.text = key
		key_label.visible = not wrap
		key_label.mouse_filter = Control.MOUSE_FILTER_PASS
		key_label.tooltip_text = label.tooltip_text
		_page.get_node("Icon%d"%i).texture = Art.lookup("skills",key) if key!="" else null
		var pick:Button = _page.get_node("Pick_"+path)
		pick.text = UI.text("替换" if key!="" else "选择")
		pick.disabled = i>equipped.size()+1
		var edit:Button = _page.get_node("Edit_"+path)
		edit.disabled = key=="" or not book.exists(SKILL,key)
		edit.tooltip_text = label.text+"   "+key
		_page.get_node("Clear_"+path).disabled = key==""


func _edit_slot(index:int) -> void:
	if not _flush():return
	_to_skill(_page.get_node("SkillKey%d"%index).text)


func _looks() -> void:
	var key := book.model(current)
	var model:Dictionary = Defs.UNITS.get(key,{})
	var title := UI.text(str(model.get("name","未指定")))
	if key!="" and Display.can_present(key,model):
		var preview := Display.new()
		preview.shared_shapes = _preview_meshes
		UI.mount(_page,preview,"Preview",Rect2(0,4,359,370))
		preview.present(key,"Idle",.38,model)
		if Touch.enabled():
			UI.button(_page,"ViewOut","−",Rect2(0,374,69,40),_view_scale.bind(preview,1.14),"link",23)
			UI.title(_page,"Gesture",Words.get_text("orbit"),Rect2(73,374,212,40),15,UI.MUTED,2,HORIZONTAL_ALIGNMENT_CENTER)
			UI.button(_page,"ViewIn","+",Rect2(290,374,69,40),_view_scale.bind(preview,1./1.14),"link",23)
		else:
			UI.title(_page,"Gesture",UI.text("拖动旋转   ·   滚轮缩放"),Rect2(0,379,359,31),15,UI.MUTED,2,HORIZONTAL_ALIGNMENT_CENTER)
	else:
		Ink.panel(_page,Rect2(0,4,359,370),UI.INPUT,UI.LINE,1)
		UI.title(_page,"Unavailable",UI.text("此单位没有独立的三维预览"),Rect2(0,160,359,41),16,UI.MUTED,2,HORIZONTAL_ALIGNMENT_CENTER)
	var portrait := _image(key)
	if portrait:UI.picture(_page,"Portrait",portrait,Rect2(418,8,201,201))
	else:UI.title(_page,"NoPicture",UI.text("无独立立绘"),Rect2(401,90,253,40),17,UI.MUTED,2,HORIZONTAL_ALIGNMENT_CENTER)
	UI.title(_page,"Borrowed",title,Rect2(362,221,320,34),21,UI.GOLD,0,HORIZONTAL_ALIGNMENT_CENTER)
	UI.title(_page,"ModelKey",key,Rect2(362,256,320,27),15,UI.MUTED,2,HORIZONTAL_ALIGNMENT_CENTER)
	var select := UI.button(_page,"SelectArt",UI.text("选择立绘与模型"),Rect2(401,294,244,34),Callable(),"link")
	select.pressed.connect(_pick.bind(Book.ALIAS,select))
	if current in Defs.UNITS:
		var clear := UI.button(_page,"ClearArt",UI.text("恢复原始外观"),Rect2(401,336,244,34),_assign.bind(Book.ALIAS,""))
		clear.disabled = current not in book.data.get(Book.ALIAS,{})
	_help.text = UI.text("立绘与三维模型共用同一原型。更换外观不改战斗数值。")


func _view_scale(preview:Display,factor:float) -> void:
	preview.zoom=clampf(preview.zoom*factor,.44,1.57)
	preview.turn(preview.yaw)


func _pick(path:String,trigger:Control) -> void:
	if not _flush() or is_instance_valid(_popup):return
	_target = path
	_trigger = trigger
	_popup = UI.area(_frame,"Picker",Rect2(Vector2.ZERO,FRAME))
	_popup.mouse_filter = MOUSE_FILTER_STOP
	Ink.panel(_popup,Rect2(Vector2.ZERO,FRAME),Color("041417be"))
	var sheet := UI.area(_popup,"Sheet",Rect2(255,68,522,585))
	Ink.panel(sheet,Rect2(0,0,522,585),UI.DARK,UI.GOLD,1)
	var title := "选择技能"
	match path:
		"trained_at":title="选择训练地点"
		"effect.unit":title="选择召唤单位"
		"effect.kind":title="选择效果类型"
		Book.ALIAS:title="选择立绘与模型"
	UI.title(sheet,"Title",UI.text(title),Rect2(21,12,381,40),22,UI.GOLD,0)
	_find = UI.input(sheet,"Search",Rect2(20,60,482,34),"",UI.text("按姓名、技能或代号搜索"))
	_find.clear_button_enabled = not Touch.enabled()
	_find.max_length = 128
	_find.text_changed.connect(_filter_picker)
	_find.text_submitted.connect(_submit_pick)
	_chooser = UI.table(sheet,"List",Rect2(20,107,482,401))
	_chooser.item_activated.connect(_pick_confirm)
	if Touch.enabled():
		UI.button(sheet,"ChoicesUp","↑",Rect2(20,525,74,40),Slate.page.bind(_chooser,-1),"link",22)
		UI.button(sheet,"ChoicesDown","↓",Rect2(104,525,74,40),Slate.page.bind(_chooser,1),"link",22)
	UI.button(sheet,"Cancel",UI.text("返回")+"  Esc",Rect2(243,528,121,34),_hide_picker)
	UI.button(sheet,"Confirm",UI.text("选用"),Rect2(374,528,128,34),_pick_confirm,"primary")
	_filter_picker("")
	_find.grab_focus()


func _filter_picker(text:String) -> void:
	_chooser.clear()
	var root := _chooser.create_item()
	var query := text.strip_edges().to_lower()
	var first:TreeItem
	var selected:TreeItem
	var candidates := book.spells
	var kind := SKILL
	var assigned:Variant = ""
	if _target.begins_with("slot"):
		var slots:Array = book.row(UNIT,current).get("abilities",[])
		var index := _target.right(1).to_int()
		if index<slots.size():assigned=slots[index]
	else:assigned=book.get_value(section,current,_target)
	match _target:
		"effect.kind":candidates=Fields.KINDS.keys()
		"trained_at","effect.unit",Book.ALIAS:
			kind=UNIT
			candidates=book.units
	if _target=="trained_at" and query=="":
		first=UI.line(root,"",UI.text("无"),"",UI.text("不在任何建筑训练"))
		if assigned==null or assigned=="":selected=first
	for key in candidates:
		var caption := ""
		var side := ""
		if _target=="effect.kind":
			caption=UI.text(Fields.KINDS[key])
			if not (caption+" "+key+" "+str(Fields.KINDS[key])).to_lower().contains(query):continue
			side=key
		else:
			if _target=="trained_at" and not book.row(UNIT,key).get("building",false):continue
			if _target==Book.ALIAS and key not in Defs.UNITS:continue
			if not _matches(kind,key,query):continue
			caption=_caption(kind,key)
			side=key
			if _target==Book.ALIAS:caption=UI.text(Defs.UNITS[key].name)
		var item := UI.line(root,key,caption,side,caption+"  "+key,key==assigned)
		if first==null:first=item
		if key==assigned:selected=item
	if not selected:selected=first
	if selected:
		selected.select(0)
		_chooser.scroll_to_item(selected)
	var button:Button = _chooser.get_parent().get_node("Confirm")
	button.disabled = selected==null


func _pick_confirm() -> void:
	if not is_instance_valid(_chooser) or not _chooser.get_selected():return
	var key:String = _chooser.get_selected().get_metadata(0)
	var path := _target
	_hide_picker()
	_assign(path,key)


func _submit_pick(text:String) -> void:
	_filter_picker(text)
	_pick_confirm()


func _hide_picker() -> void:
	if not is_instance_valid(_popup):return
	var old := _popup
	_popup = null
	_frame.remove_child(old)
	old.queue_free()
	if is_instance_valid(_trigger) and _trigger.is_visible_in_tree():_trigger.grab_focus()


func _assign(path:String,key:String) -> void:
	if not _flush():return
	if path.begins_with("slot"):
		var index := path.right(1).to_int()
		var ids:Array = book.row(UNIT,current).get("abilities",[]).duplicate()
		if index>ids.size():return
		if key=="" and index<ids.size():ids.remove_at(index)
		elif index==ids.size():ids.append(key)
		else:ids[index]=key
		if not _write("abilities",ids):return
	elif not _write(path,key):return
	_render()
	_head.get_node("Tab%d"%tab).grab_focus()
