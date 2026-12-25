extends "res://chronicle/front/page.gd"
const LocalScenarios=preload("res://chronicle/scenarios/library.gd")
var entries: Array = []
var selected := 0
var detail: Control
var modes: Array = []

func build() -> void:
	match current:
		"quit":
			button("Back","返回",Rect2(924,326,139,64) if touch_ui else Rect2(925,336,130,40),home.back,"quiet",false,"Esc",null,17)
			label("暂别梁山泊？",Rect2(564,395,470,65),37,PAPER,1,HORIZONTAL_ALIGNMENT_CENTER)
			button("Stay","留在山寨",Rect2(553,488,232,74) if touch_ui else Rect2(590,495,198,43),home.back)
			button("ConfirmQuit","退出游戏",Rect2(815,488,232,74) if touch_ui else Rect2(812,495,198,43),home.emit_action.bind("quit",{}),"red")
			focus_key = "Stay"
			return
		"achievements":
			_achievements()
			return
		"history":
			_history()
			return
		"resume":
			header("继续战局","选取一份本地进度")
			entries = catalog.slots
		"scenario":
			header("自定义关卡","选择已保存的本地关卡")
			entries = data.get("scenarios",[]).duplicate()
			entries.append_array(LocalScenarios.entries())
			label("内置示例会另存副本。未完成的草稿可继续编辑。",Rect2(812,622,670,43),17,QUIET,2,HORIZONTAL_ALIGNMENT_LEFT,null,true)
			var tools_h:=61 if touch_ui else 44
			button("NewStudio","新建地图",Rect2(814,677,201,tools_h),_studio.bind("new"),"quiet",false,"",null,18)
			button("EditStudio","编辑地图",Rect2(1027,677,211,tools_h),_studio.bind("edit"),"flat",false,"",null,18)
			button("UnitStudio","单位与技能",Rect2(1250,677,231,tools_h),_studio.bind("units"),"flat",false,"",null,18)
			button("Rescan","重新读取列表",Rect2(814,743,293,65 if touch_ui else 52),refresh.bind("Slot_0"),"quiet",false,"",null,18)
	if entries.is_empty():
		label("尚无可继续的战局" if current=="resume" else "本地尚无可玩的自定义关卡",Rect2(164,396,1272,72),32,PAPER,0,HORIZONTAL_ALIGNMENT_CENTER)
		focus_key = "Back"
		return
	var pane := scroll("RegisterList",Rect2(90,173,649,635),entries.size()*68.)
	var found := false
	for i in entries.size():
		var row: Dictionary = entries[i]
		var title: String = catalog.slot_title(row) if current=="resume" else row.get("name","")
		var note: String = catalog.slot_note(row,false) if current=="resume" else row.get("description","")
		if current=="scenario" and row.has("file"):note=LocalScenarios.FOLDER
		if not found and row.get("valid",true):
			selected = i
			found = true
		var slot:=button("Slot_"+str(i),title,Rect2(3,i*68,615,65),_pick.bind(i),"row",false,note,pane)
		slot.tooltip_text=title+"\n"+catalog.slot_note(row) if current=="resume" else title
		if not touch_ui:slot.gui_input.connect(_slot_click.bind(i))
	detail = scroll("Detail",Rect2(811,182,677,431 if current=="scenario" else 494))
	button("Accept","读取进度" if current=="resume" else "进入关卡",Rect2(1149,743,332,52) if current=="scenario" and not touch_ui else Rect2(1149,742,332,65),_confirm,"red")
	_pick(selected)
	focus_key = "Slot_"+str(selected)

func _base()->void:
	if current=="quit":
		var r:=Rect2(526,322,548,256)
		body.draw_rect(r.grow(7),Color("07181738"))
		Ink.wash(body,r,Color("203d3d"),Color("132e32"),4.)
		Ink.hills(body,Rect2(554,342,330,104),Color("d3b87831"),Color("bd695231"))
		body.draw_line(Vector2(569,472),Vector2(1031,472),Color("b295654a"),1.,true)
		return
	super()

func paint() -> void:
	if current=="history":
		Ink.hills(body,Rect2(1100,159,372,131),Color("d4b98353"),Color("aa554745"))
		body.draw_line(Vector2(580,178),Vector2(580,713),Color("7e9d8c60"),1.4,true)
		footer_line(734.)
	elif current in ["resume","scenario"] and not entries.is_empty():
		body.draw_line(Vector2(760,179),Vector2(760,811),Color("7e9d8c60"),1.5,true)
		Ink.hills(body,Rect2(1043,452,419,171),Color("d3b87876"),Color("bd695262"))

func _slot_click(event:InputEvent,i:int)->void:
	if event is InputEventMouseButton and event.pressed and event.double_click and event.button_index==MOUSE_BUTTON_LEFT:
		if home.busy or (current=="resume" and not entries[i].get("valid",true)):return
		accept_event()
		_pick(i)
		_confirm()

func handle_key(event:InputEventKey)->bool:
	if current not in ["resume","scenario"] or entries.is_empty():return false
	if DesktopHost.shortcut(event) or event.alt_pressed:return false
	var owner:=get_viewport().gui_get_focus_owner()
	if owner and str(owner.name).begins_with("Slot_"):
		if event.keycode in [KEY_ENTER,KEY_KP_ENTER]:
			if owner==at("Slot_"+str(selected)):_confirm()
			else:return false
			return true
		var step:=0
		match event.keycode:
			KEY_DOWN:step=1
			KEY_UP:step=-1
			KEY_END:step=entries.size()
			KEY_HOME:step=-entries.size()
			_:return false
		_pick(clampi(selected+step,0,entries.size()-1))
		at("Slot_"+str(selected)).grab_focus()
		return true
	return false

func _pick(i: int) -> void:
	selected = i
	for j in entries.size():
		choose("Slot_"+str(j),i==j)
	clear_children(detail)
	var row: Dictionary = entries[i]
	var title: String = catalog.slot_title(row) if current=="resume" else row.get("name","")
	var note: String = row.get("note","") if current=="resume" else row.get("description","")
	if current=="scenario" and row.has("file"):
		# Keep the digest of what the player reviewed, never the path as game data.
		var book:=LocalScenarios.read_draft(row.file)
		row.editable=not book.is_empty()
		var report:={}
		row.valid=row.editable and not LocalScenarios.Schema.prepare(book.data,report).is_empty()
		if row.editable:
			if not row.valid:
				row.error=LocalScenarios.Schema.explain(report) if not report.is_empty() else "草稿尚未具备开战条件。请点「编辑地图」补全布兵、出兵口和目标。"
			row.stamp=book.stamp
			if not str(book.data.get("title","")).strip_edges().is_empty():title=book.data.title
			note=book.data.get("subtitle","")
		else:
			row.error="关卡数据不完整，或包含不支持的内容。"
	var valid: bool = row.get("valid",true)
	var dedicated:bool=current=="resume" and str(row.get("slot",""))=="classic"
	var caption:String=catalog.slot_note(row,false) if current=="resume" else "第 %02d 卷"%[i+1]
	if current=="scenario" and row.has("file"):caption+="    ·    "+row.file
	if dedicated:caption="经典 30 波    ·    "+caption
	if caption.is_empty():caption="本地进度"
	label(caption,Rect2(8,6,610,41),21,GOLD,2,HORIZONTAL_ALIGNMENT_LEFT,detail)
	var y := text_block(detail,title,5,68,614.,39,PAPER,1)
	y = text_block(detail,note,8,y+20,614.,21,QUIET)
	if dedicated:
		y=text_block(detail,"这份进度来自「保存并退出游戏」。它与快速存档和三个普通战局档位分开保存。",8,y+23,614.,20,JADE)
	if not valid:
		y = text_block(detail,row.get("error","这份进度无法读取。请尝试其他档位或备份。"),8,y+18,608.,20,Color("ffc49d"))
	detail.custom_minimum_size.y = y+15
	nodes.Accept.disabled = not valid
	if current=="scenario":
		nodes.EditStudio.disabled=not row.get("editable",true)
		nodes.UnitStudio.disabled=nodes.EditStudio.disabled

func _studio(which:String)->void:
	var request:={"return_to":{"page":"scenario"}}
	if which=="new":
		request["new"]=true
	elif not entries.is_empty():
		var row:Dictionary=entries[selected]
		if row.has("file"):
			if not row.get("editable",false):return
			var book:=LocalScenarios.read_draft(row.file,row.stamp)
			if book.is_empty():
				home.notice("文件已更改，请重新选取关卡。")
				return
			request.merge({"file":row.file,"stamp":row.stamp,"data":book.data})
		else:
			request["data"]=row.get("data",{})
		request["roster"]=which=="units"
	home.emit_action("studio",request)

func _confirm() -> void:
	var row: Dictionary = entries[selected]
	if not row.get("valid",true):
		return
	if current=="resume":
		home.emit_action("resume",{"slot":row.get("slot",selected),"backup":row.get("backup",false)})
	elif row.has("file"):
		var book:=LocalScenarios.read(row.file,row.stamp)
		if book.is_empty():
			home.notice("文件已更改，请重新选取关卡。")
			nodes.Accept.disabled=true
			row.valid=false
			return
		home.emit_action("launch",{"id":"scenario","name":book.data.get("title",row.name),"scenario_data":book.data})
	else:
		home.emit_action("launch",{"id":"scenario","name":row.get("name",""),"scenario_data":row.get("data",row)})

func _achievements() -> void:
	var list: Array = data.get("achievements",[])
	var count := 0
	for row in list:
		count += int(row.get("unlocked",false))
	header("成就","已达成  %d / %d"%[count,list.size()])
	if list.is_empty():
		label("通关记录与演义印可在聚义录中查看。",Rect2(225,357,1150,78),27,PAPER,0,HORIZONTAL_ALIGNMENT_CENTER)
		button("History","查看聚义录",Rect2(678,526,244,60),go.bind("chronicle"))
		focus_key = "History"
		return
	var filter := int(home.state.get("medal_filter",0))
	for i in 3:
		button("Filter"+str(i),["全部","已达成","未达成"][i],Rect2(97+i*166,144,151,63) if touch_ui else Rect2(97+i*166,157,151,43),_filter.bind(i),"tab",filter==i)
	var visible_entries := list.filter(func(x): return filter==0 or bool(x.get("unlocked",false))==(filter==1))
	var panel := scroll("Achievements",Rect2(90,219,1416,599),ceili(visible_entries.size()/2.)*136.)
	if visible_entries.is_empty():
		label("尚无已达成的成就" if filter==1 else "全部成就已达成",Rect2(1,194,1374,72),30,JADE,1,HORIZONTAL_ALIGNMENT_CENTER,panel)
	for i in visible_entries.size():
		var entry: Dictionary = visible_entries[i]
		var x := (i%2)*698.
		var y := floori(i/2.)*136.
		var unlocked: bool = entry.get("unlocked",false)
		var status := "已达成" if unlocked else "未达成"
		var total := maxi(1,int(entry.get("total",1)))
		var progress := total if unlocked else clampi(int(entry.get("progress",0)),0,total)
		if not unlocked and total>1:
			status = "%d / %d"%[progress,total]
		var title := str(entry.get("title",entry.get("name","")))
		label(title,Rect2(x+6,y+3,484,42),fit(words(title),482.,23),GOLD if unlocked else PAPER,0,HORIZONTAL_ALIGNMENT_LEFT,panel)
		label(status,Rect2(x+498,y+3,156,40),18,JADE if unlocked else QUIET,2,HORIZONTAL_ALIGNMENT_RIGHT,panel)
		var note := str(entry.get("description",entry.get("desc","")))
		var summary := label(note,Rect2(x+7,y+47,648,65),18,QUIET,2,HORIZONTAL_ALIGNMENT_LEFT,panel,true)
		summary.mouse_filter = MOUSE_FILTER_PASS
		summary.tooltip_text = words(note)
		rule(x+6,y+117,648,Color("496963a0"),panel)
		if progress>0:
			rule(x+6,y+117,648.*progress/total,JADE if unlocked else GOLD,panel)
	focus_key = "Filter"+str(filter)

func _filter(index: int) -> void:
	home.state.medal_filter = index
	refresh("Filter"+str(index))

func _history() -> void:
	modes = catalog.ORDER.duplicate()
	modes.append_array(["skirmish","skirmish_ai","custom_defense","scenario"])
	var plays := 0
	var clears := 0
	var kills := 0
	for key in catalog.history:
		var result: Dictionary = catalog.history[key]
		plays+=int(result.get("attempts",0))
		clears+=int(result.get("clears",0))
		kills+=int(result.get("kills",0))
		if key not in modes:
			modes.append(key)
	header("战绩","本地战局   %d 局     胜利   %d 局     歼敌   %d 人"%[plays,clears,kills])
	var pane := scroll("HistoryList",Rect2(92,169,466,548),modes.size()*64.)
	var first := ""
	for i in modes.size():
		var key: String = modes[i]
		var row: Dictionary = catalog.history.get(key,{})
		if first=="" and int(row.get("attempts",0))>0:
			first = key
		var summary := "未留战绩"
		if int(row.get("attempts",0))>0:
			summary = "%d 胜    /    %d 局"%[int(row.get("clears",0)),int(row.attempts)]
		button("History_"+key,catalog.mode_name(key),Rect2(0,i*64,432,62),_show_record.bind(key),"row",false,summary,pane,20)
	detail = scroll("Results",Rect2(629,164,860,545))
	button("Achievements","成就",Rect2(93,761,203,62),go.bind("achievements"))
	button("Chronicle","梁山聚义录",Rect2(313,761,237,62),go.bind("chronicle"))
	button("DefenseRecords","驻守战绩",Rect2(572,761,224,62),go.bind("defense_records"))
	button("Revisit","重返战场",Rect2(1227,758,270,65),_revisit,"red")
	var target: String = home.state.get("history_pick",first if first!="" else home.level)
	_show_record(target if target in modes else modes[0])
	focus_key = "History_"+str(home.state.history_pick)

func _show_record(key: String) -> void:
	home.state.history_pick = key
	for id in modes:
		choose("History_"+id,id==key)
	clear_children(detail)
	at("Results").scroll_vertical = 0
	var row: Dictionary = catalog.history.get(key,{})
	var attempts := int(row.get("attempts",0))
	var clears := int(row.get("clears",0))
	var title := str(catalog.mode_name(key))
	label(title,Rect2(4,15,822,73),fit(words(title),822.,41,1),GOLD,1,HORIZONTAL_ALIGNMENT_LEFT,detail)
	var replay := str(_destination(key))
	nodes.Revisit.disabled = replay==""
	nodes.Revisit.text = words("战前简报" if replay=="briefing" else "进入模式")
	if attempts<=0:
		label("尚未留下本地战绩",Rect2(6,154,758,60),25,QUIET,0,HORIZONTAL_ALIGNMENT_LEFT,detail)
		detail.custom_minimum_size.y = 242.
		return
	var metrics := [["胜利",str(clears)],["总局数",str(attempts)],["歼敌",str(int(row.get("kills",0)))],
			["胜率","%.1f%%"%(100.*clears/attempts)],["最高获胜难度",catalog.difficulty_label(str(row.get("best_difficulty","")))],
			["最快胜利",catalog.time_label(int(row.get("best_time",0)))]]
	for i in metrics.size():
		var x := 9.+(i%3)*271.
		var y := 127.+floorf(i/3.)*107.
		label(metrics[i][0],Rect2(x,y,250,31),18,QUIET,2,HORIZONTAL_ALIGNMENT_LEFT,detail)
		label(metrics[i][1],Rect2(x,y+30,250,55),30,PAPER,0,HORIZONTAL_ALIGNMENT_LEFT,detail)
		rule(x,y+90,235,Color("52776d"),detail)
	var last: Dictionary = row.get("last",{})
	var bottom := 362.
	if not last.is_empty():
		section("最近一局",6,bottom,774,detail)
		bottom+=54.
		var parts := PackedStringArray()
		if last.has("victory") or last.has("won"):
			parts.append(words("胜利" if last.get("won",last.get("victory",false)) else "战败"))
		if last.has("difficulty"):
			parts.append(words(catalog.difficulty_label(str(last.difficulty))))
		if last.has("elapsed"):
			parts.append(catalog.time_label(int(last.elapsed)))
		if last.has("kills"):
			parts.append("歼敌 %d 人"%int(last.kills))
		bottom = text_block(detail,"    ·    ".join(parts),9,bottom,797.,22,JADE)
		for field in ["stamp","note"]:
			bottom = text_block(detail,str(last.get(field,"")),9,bottom+12.,797.,19,QUIET)
	detail.custom_minimum_size.y = bottom+12.

func _destination(key: String) -> String:
	if key in catalog.ORDER:
		return "briefing"
	return {"skirmish":"defense","custom_defense":"custom","skirmish_ai":"duel","scenario":"scenario","twin_shoals_trial":"defense"}.get(key,"")

func _revisit() -> void:
	var key: String = home.state.history_pick
	if key in catalog.ORDER:
		home.level = key
	if key=="twin_shoals_trial":
		home.state.preset = -1
	go(_destination(key))
