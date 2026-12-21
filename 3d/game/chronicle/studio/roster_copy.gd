extends Control
## Copy a map-local skill. No changes enter the book until confirmation.
signal confirmed(id:String,unit:String)
signal canceled()

const Book = preload("res://chronicle/studio/roster_book.gd")
const UI = preload("res://chronicle/studio/roster_ink.gd")
const Ink = preload("res://ui/ink.gd")
const PANEL := Vector2(632,383)
const SLOT_NAMES := ["主技能","Q","W","E","R"]

var book:Book
var source:String
var owner_key:String
var field:LineEdit
var skill_name:LineEdit
var selected:Array[int]=[]
var _slots:Dictionary={}
var _hint:Label
var _confirm:Button
var _enabled:=false


func open(records:Book,skill:String,unit:String) -> void:
	book=records
	source=skill
	owner_key=unit
	mouse_filter=MOUSE_FILTER_STOP
	Ink.panel(self,Rect2(Vector2.ZERO,size),Color("041417be"))
	var page:=UI.area(self,"Sheet",Rect2(((size-PANEL)*.5).floor(),PANEL))
	Ink.panel(page,Rect2(Vector2.ZERO,PANEL),UI.DARK,UI.GOLD,1)
	UI.title(page,"Title",UI.text("复制为新技能"),Rect2(24,13,264,37),23,UI.GOLD,0)
	UI.title(page,"Source",source,Rect2(297,16,311,32),16,UI.MUTED,2,HORIZONTAL_ALIGNMENT_RIGHT)
	Ink.panel(page,Rect2(24,59,584,1),UI.LINE)
	UI.title(page,"IdLabel",UI.text("新技能代号"),Rect2(24,76,158,34),16)
	field=UI.input(page,"Id",Rect2(187,76,421,34),book.next_skill_id(),UI.text("新技能代号"))
	field.max_length=160 # Let long pasted IDs fail visibly instead of silently taking their prefix.
	UI.title(page,"NameLabel",UI.text("技能名称"),Rect2(24,120,158,34),16)
	var suggested:=UI.text("%s · 副本") % book.title(Book.SPELLS,source).left(110)
	skill_name=UI.input(page,"Name",Rect2(187,120,421,34),suggested,UI.text("技能名称"))
	skill_name.max_length=128
	var target:=UI.text("未装备")
	var available:=book.skill_slots(owner_key,source)
	if not available.is_empty():
		target=book.title(Book.UNITS,owner_key)+"   ·   "+owner_key
	UI.title(page,"UnitLabel",UI.text("当前单位"),Rect2(24,164,158,34),16)
	UI.title(page,"Unit",target,Rect2(188,164,420,34),17,UI.JADE)
	_slots[-1]=UI.button(page,"Only",UI.text("仅复制"),Rect2(24,209,155,35),_toggle.bind(-1))
	var x:=187.
	for index in available:
		var width:=152. if index==0 else 59.
		var label:String=UI.text(SLOT_NAMES[index]) if index==0 else SLOT_NAMES[index]
		_slots[index]=UI.button(page,"Slot%d"%index,label,Rect2(x,209,width,35),_toggle.bind(index))
		x+=width+8.
	_hint=UI.title(page,"Hint","",Rect2(24,252,584,61),16,UI.MUTED)
	_hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	_hint.max_lines_visible=2
	_hint.mouse_filter=MOUSE_FILTER_PASS
	Ink.panel(page,Rect2(24,319,584,1),UI.LINE)
	UI.button(page,"Cancel",UI.text("取消")+"  Esc",Rect2(285,333,132,34),func():canceled.emit())
	_confirm=UI.button(page,"Confirm",UI.text("复制并编辑"),Rect2(428,333,180,34),_submit,"primary")
	_enabled=true
	for control in [field,skill_name]:
		control.text_changed.connect(_refresh.unbind(1))
		control.text_submitted.connect(_submit.unbind(1))
	_toggle(-1)
	field.grab_focus()
	field.select_all()


func _toggle(index:int) -> void:
	if index==-1:selected.clear()
	elif index in selected:selected.erase(index)
	else:selected.append(index)
	for slot in _slots:
		var active:=selected.is_empty() if slot==-1 else selected.has(slot)
		var button:Button=_slots[slot]
		button.toggle_mode=true
		button.set_pressed_no_signal(active)
		UI.accent(button,"on" if active else "")
	_refresh()


func _refresh(failure:="") -> void:
	if not _enabled:return
	var issue:=failure if failure!="" else book.skill_id_issue(field.text)
	if issue=="" and (not Book.Check.prose(skill_name.text,128) or skill_name.text.strip_edges().is_empty()):
		issue="名称须为 1 至 128 字的纯文本。"
	_confirm.disabled=issue!=""
	var message:=issue
	if message=="":
		if _slots.size()==1:message="复制后可在单位的技能配置中装备。"
		elif selected.is_empty():message="默认仅复制。点选技能位，可同时替换当前单位的原技能。"
		elif selected.size()==1 and selected[0]==0 and book.row(Book.UNITS,owner_key).has("abilities"):
			message="仅替换主技能，战斗中优先使用技能组。"
		else:message="只替换当前单位选中的技能位，其他单位保持原样。"
	_hint.text=UI.text(message)
	_hint.tooltip_text=_hint.text
	_hint.add_theme_color_override("font_color",UI.RED if issue!="" else UI.MUTED)


func _submit() -> void:
	if not _enabled:return
	# The last IME edit can still be pending when Return is pressed.
	_refresh()
	if _confirm.disabled:return
	if not book.clone_skill(source,field.text,skill_name.text,owner_key,selected):
		_refresh(book.error)
		return
	_enabled=false
	confirmed.emit(field.text,owner_key if not selected.is_empty() else "")
