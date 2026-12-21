extends RefCounted
const Book=preload("res://chronicle/studio/orders_data.gd")
var ui
var form:Book
var part:="groups"
var group_index:=0
var reinforcement_index:=0

func _init(window)->void:
	ui=window
	form=ui.form

func locate(issue:Dictionary)->String:
	if issue.part=="gap":return "Gap"
	if issue.part=="delay":return "Delay"
	part="reinforce" if issue.part=="reinforce" else "groups"
	if part=="groups":group_index=issue.row
	else:reinforcement_index=issue.row
	return issue.field if issue.get("field","")!="" else "GroupCount"

func _numbers(cell:Variant)->String:
	if not cell is Array or cell.size()<2:return "—"
	return "(%d, %d)"%[cell[0],cell[1]]

func _target()->String:
	var d:=form.value
	if d.has("target"):return _numbers(d.target)
	if form.refs.has("hall"):return "hall   "+ui.words("基地")
	return ui.words("开局镜头中心")

func _wave_name(i:int)->String:
	var wave:Dictionary=form.waves()[i]
	var n:=form.strength(wave)
	return "%02d    %s%s"%[i+1,ui.words("出场")+" %d"%n,"     "+str(wave.get("msg","")).replace("\n"," ").left(36)]

func _pick_wave(index:int)->void:
	ui.wave_index=index
	group_index=0
	reinforcement_index=0
	ui.render("WaveList")

func _wave_action(action:String,delta:=0)->void:
	var rows:=form.roster("waves",form.value)
	var current:int=ui.wave_index
	var next:=current+delta
	match action:
		"add":
			if rows.size()>=Book.MAX_WAVES:return
			var added:={"msg":"","groups":[]}
			if form.value.has("wave_gap"):added["delay"]=form.value.wave_gap
			rows.append(added)
			next=rows.size()-1
			part="groups"
		"copy":
			if rows.size()>=Book.MAX_WAVES:return
			next=current+1
			rows.insert(next,form.copy_wave(current))
		"drop":
			rows.remove_at(current)
			next=clampi(current,0,maxi(0,rows.size()-1))
		"move":
			if next<0 or next>=rows.size():return
			var row:Dictionary=rows.pop_at(current)
			rows.insert(next,row)
	_pick_wave(next)

func _request_drop()->void:
	var i:int=ui.wave_index
	var wave:Dictionary=form.waves()[i]
	if form.strength(wave)>0 or wave.get("msg","")!="" or wave.has("reinforce"):
		ui.confirm("删除波次",ui.words("删除第 %d 波及其全部兵组和增援？原有胜负条件会保留。")%(i+1),_wave_action.bind("drop"))
	else:_wave_action("drop")

func _global()->void:
	var settings:=form.value
	var mode:String=settings.get("wave_mode","clear")
	var top:Control=ui.panel(ui.page,Rect2(0,0,1024,99))
	ui.note(top,"出兵方式",Rect2(18,13,88,35),ui.PAPER)
	ui.segment(top,"WaveMode",["clear","timed"],["清场后","定时叠加"],mode,Rect2(109,13,225,35),func(v:String):
		settings["wave_mode"]=v
		ui.render("WaveMode"+str(int(v=="timed"))))
	ui.note(top,"出兵阵营",Rect2(382,13,90,35),ui.PAPER)
	ui.segment(top,"WaveFaction",["GUAN","LIANG"],["官军","梁山"],str(settings.get("wave_faction","GUAN")).to_upper(),Rect2(475,13,201,35),func(v:String):
		settings["wave_faction"]=v
		ui.render("WaveFaction"+str(int(v=="LIANG"))))
	ui.note(top,"默认间隔（秒）",Rect2(718,13,125,35),ui.PAPER)
	ui.number(top,"Gap",settings.get("wave_gap",8),Rect2(846,13,160,35),func(v):
		settings["wave_gap"]=v
		if ui.wave_index>0 and ui.at("Delay") and not form.waves()[ui.wave_index].has("delay"):
			ui.at("Delay").text=str(v)
		ui.changed()
	,0.,86400.,false)
	var story:="前一波出兵后立即倒计时，即使场上仍有敌人。" if mode=="timed" else "场上敌军清零后，才开始下一波的倒计时。"
	ui.note(top,story,Rect2(18,56,596,31))
	ui.readout(top,"Target",ui.words("进攻目标")+"    "+_target(),Rect2(650,56,356,31),16,ui.JADE,2,HORIZONTAL_ALIGNMENT_RIGHT)

func _left(rows:Array)->void:
	var left:Control=ui.panel(ui.page,Rect2(0,112,262,436))
	ui.title(left,ui.words("波次")+"   "+str(rows.size()),15,9,232)
	var captions:=[]
	for i in rows.size():captions.append(_wave_name(i))
	ui.listing(left,"WaveList",Rect2(14,51,234,273),captions,ui.wave_index,_pick_wave)
	ui.button(left,"AddWave","＋ 一波",Rect2(14,338,113,34),_wave_action.bind("add"),"primary").disabled=rows.size()>=Book.MAX_WAVES
	var duplicate:Button=ui.button(left,"CopyWave","复制",Rect2(135,338,113,34),_wave_action.bind("copy"))
	duplicate.disabled=rows.is_empty() or rows.size()>=Book.MAX_WAVES
	duplicate.tooltip_text=ui.words("复制波次并自动分配新的单位标记")
	ui.button(left,"UpWave","上移",Rect2(14,384,73,34),_wave_action.bind("move",-1)).disabled=ui.wave_index==0
	ui.button(left,"DownWave","下移",Rect2(94,384,73,34),_wave_action.bind("move",1)).disabled=ui.wave_index+1>=rows.size()
	ui.button(left,"DropWave","删除",Rect2(174,384,74,34),_request_drop,"remove").disabled=rows.is_empty()

func paint()->void:
	var rows:=form.waves()
	ui.wave_index=clampi(ui.wave_index,0,maxi(0,rows.size()-1))
	_global()
	_left(rows)
	var right:Control=ui.panel(ui.page,Rect2(274,112,750,436))
	if rows.is_empty():
		ui.readout(right,"",ui.words("暂无波次"),Rect2(25,138,700,40),22,ui.GOLD,0,HORIZONTAL_ALIGNMENT_CENTER)
		ui.readout(right,"",ui.words("需要持续进攻或按时支援时，在左侧添加一波。"),Rect2(25,195,700,36),17,ui.MUTED,2,HORIZONTAL_ALIGNMENT_CENTER)
		return
	var wave:Dictionary=rows[ui.wave_index]
	var rf:=form.troops(wave)
	var groups:Array=wave.get("groups",[])
	group_index=clampi(group_index,0,maxi(0,groups.size()-1))
	reinforcement_index=clampi(reinforcement_index,0,maxi(0,rf.size()-1))
	_header(right,wave)
	ui.segment(right,"WavePart",["groups","reinforce"],[ui.words("出兵组")+"  "+str(groups.size()),ui.words("增援")+"  "+str(rf.size())],part,Rect2(17,104,278,34),func(option:String):
		part=option
		ui.render("WavePart"+str(int(option=="reinforce"))))
	if part=="groups":
		ui.button(right,"AddGroup","＋ 添加兵组",Rect2(579,104,153,34),_add,"primary").disabled=groups.size()>=Book.Schema.MAX_WAVE
		_rows(right,wave,groups,161)
	else:
		ui.button(right,"ClearReinforce","清空增援",Rect2(437,104,121,34),_clear,"remove").disabled=not wave.get("reinforce") is Dictionary
		ui.button(right,"PlaceReinforce","在地图放增援",Rect2(570,104,162,34),ui.place_reinforcements,"primary").disabled=rf.size()>=Book.Schema.MAX_WAVE
		ui.note(right,"增援提示",Rect2(17,158,96,34),ui.PAPER)
		var contingent=wave.get("reinforce")
		var text:String=contingent.get("msg","") if contingent is Dictionary else ""
		ui.field(right,"ReinforceMsg",text,Rect2(114,158,618,34),func(t:String):
			if not wave.get("reinforce") is Dictionary:
				wave["reinforce"]={"units":[]}
				ui.at("ClearReinforce").disabled=false
			wave.reinforce["msg"]=t
			ui.changed()
		,"增援抵达时显示")
		_rows(right,wave,rf,207)

func _header(box:Control,wave:Dictionary)->void:
	ui.readout(box,"WaveName",ui.words("第 %d 波")%(ui.wave_index+1),Rect2(18,11,119,36),21,ui.GOLD,0)
	ui.readout(box,"Strength","%d / 512"%form.strength(wave),Rect2(142,11,105,36),16,ui.JADE)
	ui.note(box,"延时（秒）",Rect2(303,11,106,36),ui.PAPER)
	var delay:=form.delay(ui.wave_index)
	ui.number(box,"Delay",wave.get("delay",delay),Rect2(405,11,158,35),func(num):
		wave["delay"]=num
		ui.at("Inherit").disabled=false
		ui.changed()
	,0.,86400.,false)
	var inherit:Button=ui.button(box,"Inherit","首波默认 5 秒" if ui.wave_index==0 else "使用默认间隔",Rect2(579,11,153,35),func():
		wave.erase("delay")
		ui.render("Delay"))
	inherit.disabled=not wave.has("delay")
	ui.note(box,"出兵提示",Rect2(17,57,96,34),ui.PAPER)
	ui.field(box,"WaveMsg",wave.get("msg",""),Rect2(114,57,618,34),func(t:String):
		wave["msg"]=t
		ui.at("WaveList").set_item_text(ui.wave_index,_wave_name(ui.wave_index))
		ui.changed()
	,"本波出兵时显示")

func _clear()->void:
	var wi:int=ui.wave_index
	ui.confirm("清空增援",ui.words("清空第 %d 波的全部增援和增援提示？")%(wi+1),func():
		form.waves()[wi].erase("reinforce")
		reinforcement_index=0
		ui.render("PlaceReinforce"))

func _add()->void:
	var wave:Dictionary=form.waves()[ui.wave_index]
	var groups:=form.roster("groups",wave)
	if groups.size()>=Book.Schema.MAX_WAVE:return
	var count:=clampi(Book.Schema.MAX_WAVE-form.strength(wave),1,4)
	var group:={"key":"guan_dao" if str(form.value.get("wave_faction","GUAN")).to_upper()=="GUAN" else "liang_dao","n":count}
	var gates:Dictionary=form.value.get("gates",{})
	if gates.has("E"):group["gate"]="E"
	elif not gates.is_empty():group["gate"]=gates.keys()[0]
	groups.append(group)
	group_index=groups.size()-1
	ui.render("ChooseUnit")

func _row_text(index:int,unit:Dictionary)->String:
	var main:String=ui.person_name(unit.get("key",""))
	var mark:String=unit.get("ref","")
	if part=="groups":
		var qty=unit.get("n",1)
		main+=" × "+(str(int(qty)) if qty is float and qty==floorf(qty) else str(qty))
		var gate=unit.get("gate")
		main+="    "+(gate if gate is String else (_numbers(gate) if gate is Array else ""))
	else:
		main+="    "+_numbers(unit.get("cell"))
	if mark!="":main+="   · "+mark
	return "%02d   %s"%[index+1,main]

func _refresh(unit:Dictionary)->void:
	var i:=group_index if part=="groups" else reinforcement_index
	ui.at("Rows").set_item_text(i,_row_text(i,unit))
	ui.at("WaveList").set_item_text(ui.wave_index,_wave_name(ui.wave_index))
	var count:=form.strength(form.waves()[ui.wave_index])
	ui.at("Strength").text="%d / 512"%count
	ui.at("Strength").add_theme_color_override("font_color",ui.ALERT if count>512 else ui.JADE)
	ui.changed()

func _pick(i:int)->void:
	if part=="groups":group_index=i
	else:reinforcement_index=i
	ui.render("Rows")

func _move(rows:Array,delta:int)->void:
	var i:=group_index if part=="groups" else reinforcement_index
	if i<0 or i>=rows.size() or i+delta<0 or i+delta>=rows.size():return
	var unit:Dictionary=rows.pop_at(i)
	if delta==0:
		_pick(maxi(0,mini(i,rows.size()-1)))
	else:
		rows.insert(i+delta,unit)
		_pick(i+delta)

func _rows(box:Control,wave:Dictionary,rows:Array,y:int)->void:
	var i:=group_index if part=="groups" else reinforcement_index
	var names:=[]
	for idx in rows.size():names.append(_row_text(idx,rows[idx]))
	ui.listing(box,"Rows",Rect2(17,y,278,366-y),names,i,_pick)
	ui.button(box,"RowUp","上移",Rect2(17,383,86,34),_move.bind(rows,-1)).disabled=i==0
	ui.button(box,"RowDown","下移",Rect2(113,383,86,34),_move.bind(rows,1)).disabled=i+1>=rows.size()
	ui.button(box,"DropRow","删除",Rect2(209,383,86,34),_move.bind(rows,0),"remove").disabled=rows.is_empty()
	if rows.is_empty():
		var hint:="添加兵组后，可选择兵种、人数和出兵口。" if part=="groups" else "在地图上指定增援位置后，可在这里调整角色、阵营和标记。"
		ui.readout(box,"",ui.words(hint),Rect2(326,y,377,366-y),17,ui.MUTED,2,HORIZONTAL_ALIGNMENT_CENTER,true)
		return
	var unit:Dictionary=rows[i]
	var can_edit:bool=ui.can_edit_person()
	ui.note(box,"兵种",Rect2(319,y,74,35),ui.PAPER)
	var unit_name:String=ui.person_name(unit.get("key",""),236. if can_edit else 325.)
	ui.button(box,"ChooseUnit",unit_name,Rect2(395,y,248 if can_edit else 337,35),_choose_unit.bind(unit),"normal",16,true).tooltip_text=ui.person_name(unit.get("key",""))+"   "+unit.get("key","")
	if can_edit:ui.button(box,"EditUnit","编辑",Rect2(651,y,81,35),ui.edit_person.bind(unit))
	if part=="groups":
		ui.note(box,"人数",Rect2(319,y+51,74,35),ui.PAPER)
		ui.number(box,"GroupCount",unit.get("n",1),Rect2(395,y+51,143,35),func(v):
			unit["n"]=v
			_refresh(unit)
		,1.,Book.Schema.MAX_GROUP)
		ui.note(box,"每组最多 200 人",Rect2(557,y+51,177,35))
		ui.note(box,"出兵口",Rect2(319,y+102,74,35),ui.PAPER)
		var gate=unit.get("gate")
		ui.button(box,"Gate",_gate_name(gate),Rect2(395,y+102,337,35),_choose_gate.bind(unit),"normal",16,true)
		_ref(box,unit,y+153)
		ui.note(box,"每组标记仅指向出场的第一人。",Rect2(319,378,408,36))
	else:
		ui.note(box,"阵营",Rect2(319,y+51,74,35),ui.PAPER)
		ui.segment(box,"Side",["LIANG","GUAN"],["梁山","官军"],str(unit.get("faction","LIANG")).to_upper(),Rect2(395,y+51,337,35),func(v):
			unit["faction"]=v
			ui.render("Side"+str(int(v=="GUAN"))))
		_ref(box,unit,y+102)
		ui.readout(box,"Cell",ui.words("增援坐标")+"    "+_numbers(unit.get("cell")),Rect2(319,378,408,36),16,ui.JADE)
	if form.strength(wave)>512:ui.at("Strength").add_theme_color_override("font_color",ui.ALERT)

func _ref(box:Control,unit:Dictionary,y:int)->void:
	var links:=form.linked(unit)
	ui.note(box,"标记",Rect2(319,y,74,35),ui.PAPER)
	var entry:LineEdit=ui.field(box,"UnitRef",unit.get("ref",""),Rect2(395,y,196,35),func(text:String):
		form.rename(unit,links,text)
		_refresh(unit)
		var on:bool=text=="boss"
		ui.at("Boss").text=ui.words("撤销首领" if on else "标为首领")
		ui.style_button(ui.at("Boss"),"active" if on else "normal")
	,"可选，供条件引用")
	var marked:bool=unit.get("ref","")=="boss"
	ui.button(box,"Boss","撤销首领" if marked else "标为首领",Rect2(601,y,131,35),func():
		entry.text="" if entry.text=="boss" else "boss"
		entry.text_changed.emit(entry.text)
	,"active" if marked else "normal").tooltip_text=ui.words("使用 boss 作为本单位的唯一标记")

func _choose_unit(unit:Dictionary)->void:
	var roles:=form.combat if part=="groups" else form.all
	ui.choose("选择兵种",ui.roster_choices(roles),unit.get("key",""),func(key:String):
		unit["key"]=key
		ui.render("ChooseUnit"))

func _gate_name(value:Variant)->String:
	if value==null:return ui.words("开局镜头中心")
	if value is Array:return ui.words("指定格")+"    "+_numbers(value)
	var cell=form.value.get("gates",{}).get(value)
	return str(value)+"    "+(_numbers(cell) if cell is Array else ui.words("尚未放置"))

func _choose_gate(unit:Dictionary)->void:
	var current=unit.get("gate")
	var options:=[[null,_gate_name(null)]]
	if current is Array:options.append([current,_gate_name(current)])
	var gates:Dictionary=form.value.get("gates",{})
	for key in gates:options.append([key,_gate_name(key)])
	for key in Book.GATES:
		if not gates.has(key):options.append([key,_gate_name(key)])
	ui.choose("选择出兵口",options,current,func(gate):
		if gate==null:unit.erase("gate")
		else:unit["gate"]=gate
		ui.render("Gate"))
