extends "res://chronicle/front/page.gd"
const Plan = preload("res://chronicle/front/defense_plan.gd")
const Report = preload("res://chronicle/front/defense_report.gd")
var tab:=1
var replay:Dictionary
var records:Dictionary
var games:Array

func build() -> void:
	header("驻守战绩","各类驻守分别记录，点选最近的战局可查看详细战报。")
	records=data.get("defense_history",{})
	replay=Plan.replay_request(data.get("last_defense",{}))
	var preset:=int(home.state.get("preset",30))
	var seed:=Plan.key_from(replay) if not replay.is_empty() else Plan.key_for(preset)
	tab=maxi(0,Plan.MODES.find(home.state.get("defense_record",seed)))
	for i in Plan.MODES.size():
		var key:String=Plan.MODES[i]
		var item:Dictionary=records.get(key,{})
		var subtitle:=words("尚无记录")
		if int(item.get("attempts",0))>0:
			subtitle=words("%d 胜  /  %d 局")%[int(item.get("clears",0)),int(item.attempts)]
		button("Mode_"+key,Plan.name_for(key),Rect2(93,167+i*91,474,86),_open.bind(i),"row",i==tab,subtitle,null,23)
	_detail(Plan.MODES[tab])
	button("Prepare","调整开局",Rect2(94,757,242,64),_configure)
	button("Guide","驻守军令",Rect2(355,757,277,64),home.defense_guide,"quiet",false,"F1")
	if replay.is_empty():
		label("开始一局驻守后，可按上次的配置再战。",Rect2(701,763,789,49),20,QUIET,2,HORIZONTAL_ALIGNMENT_RIGHT)
	else:
		var title:=Plan.name_for(Plan.key_from(replay))
		if Plan.key_from(replay)=="custom":title=replay.custom_config.name
		var last_title:=game_title(title,396.,20) if Plan.key_from(replay)=="custom" else words(title)
		var last:=label(words("上局")+"   "+last_title,Rect2(697,765,472,51),20,PAPER,2,HORIZONTAL_ALIGNMENT_RIGHT)
		last.mouse_filter=MOUSE_FILTER_PASS
		last.tooltip_text=title
		button("Replay","按上局配置再战",Rect2(1196,757,302,64),_replay,"red",false,"",null,23)
	focus_key="Mode_"+Plan.MODES[tab]

func _detail(key:String) -> void:
	var row:Dictionary=records.get(key,{})
	games=Report.recent(row)
	var attempts:=int(row.get("attempts",0))
	var wins:=int(row.get("clears",0))
	var peak:=int(row.get("best_wave",0))
	label(Plan.name_for(key),Rect2(641,156,554,60),38,GOLD,1)
	if attempts<=0 and games.is_empty():
		label("尚未留下本地战绩",Rect2(649,329,790,57),25,QUIET)
		label("守住忠义堂，击退全部来敌。",Rect2(649,397,790,48),21,PAPER)
		return
	if not games.is_empty():
		button("Report","最近一局战报",Rect2(1236,153,245,62) if touch_ui else Rect2(1236,159,245,53),_report.bind(0),"tab")
	var metrics:=[
		["胜利 / 总局数","%d / %d"%[wins,attempts]],
		["胜率","%.1f%%"%(100.*wins/attempts) if attempts>0 else "—"],
		["累计歼敌",str(int(row.get("kills",0)))],["最高波次",str(peak) if peak>0 else "—"]]
	for i in metrics.size():
		var x:=646.+i*214.
		label(metrics[i][0],Rect2(x,231,192,34),19,QUIET)
		label(metrics[i][1],Rect2(x,267,194,44),29,PAPER,0)
		rule(x,316,183)
	var best: String=Plan.clock(float(row.get("best_time",0))) if wins>0 and int(row.get("best_time",0))>0 else "—"
	label(words("最快胜利")+"     "+best,Rect2(647,324,338,44),20,PAPER)
	if wins>0 and row.has("best_hall"):
		label(words("获胜时忠义堂最高耐久    %d%%")%int(row.best_hall),Rect2(997,324,479,44),19,QUIET,2,HORIZONTAL_ALIGNMENT_RIGHT)
	section("最近战局",640,378,168)
	if games.is_empty():
		label("旧战绩没有保存场次明细。",Rect2(649,488,802,50),22,QUIET)
		return
	for field in [["战斗日期",811,166],["战局",981,171],["波次",1158,114],["歼敌",1277,92],["用时",1374,93]]:
		label(field[0],Rect2(field[1],381,field[2],34),18,QUIET,2,HORIZONTAL_ALIGNMENT_CENTER)
	for i in games.size():
		_match_line(i,games[i])

func _match_line(i:int, row:Dictionary) -> void:
	var result:=Report.won(row)
	var detail:=Report.snapshot(row)
	var title:=str(row.get("title",detail.get("title",Plan.name_for(Plan.MODES[tab]))))
	if Plan.MODES[tab]!="custom":title=words(title)
	var stamp:=str(row.get("stamp",""))
	var total:=int(row.get("waves",detail.get("waves",0)))
	var wave_no:=int(row.get("wave",detail.get("wave",0)))
	var wave_label:="%d / %d"%[wave_no,total] if total>0 else "—"
	var kills:=str(int(row.get("kills",detail.get("kills",0))))
	var time_label:=Plan.clock(float(row.get("elapsed",detail.get("time",0))))
	var button_id:="Recent_"+str(i)
	var slot:=button(button_id,"",Rect2(639,418+i*62,858,60) if touch_ui else Rect2(639,423+i*57,858,54),_report.bind(i),"row")
	var outcome:=words("胜利" if result else "战败")
	slot.tooltip_text="   ".join([outcome,stamp,title,wave_label,words("歼敌")+" "+kills,time_label])
	_cell(slot,outcome,12,93,21,JADE if result else Color("ffad93"))
	_cell(slot,stamp if stamp!="" else "—",116,225,18,QUIET)
	_cell(slot,game_title(title,166.,19) if Plan.MODES[tab]=="custom" else title,342,171,19,PAPER)
	_cell(slot,wave_label,519,114,19,PAPER)
	_cell(slot,kills,638,92,19,PAPER)
	_cell(slot,time_label,735,93,19,PAPER)
	_cell(slot,"›",826,25,28,GOLD)

func _cell(slot:Button, value:String, x:float, width:float, px:int, tone:Color) -> void:
	var cell:=label(value,Rect2(x,3,width,54 if touch_ui else 47),px,tone,2,HORIZONTAL_ALIGNMENT_CENTER,slot)
	cell.mouse_filter=MOUSE_FILTER_IGNORE
	cell.auto_translate_mode=Node.AUTO_TRANSLATE_MODE_DISABLED
	cell.text=value

func _open(index:int) -> void:
	home.state.defense_record=Plan.MODES[index]
	refresh("Mode_"+Plan.MODES[index])

func _report(index:int) -> void:
	if index<0 or index>=games.size():return
	home.state.defense_record=Plan.MODES[tab]
	home.state.defense_show_chart=false
	home.state.erase("defense_chart_lock")
	home.state.defense_report_index=index
	home.state.defense_report_hero=""
	go("defense_report")

func _configure() -> void:
	var selected:int=Plan.PRESETS[tab]
	var target:="custom" if selected==-2 else "defense"
	if target=="defense":home.state.preset=selected
	home.revisit(target,"Defense_"+str(selected) if target=="defense" else "")

func _replay() -> void:
	if not replay.is_empty():home.emit_action("launch",replay)

func paint() -> void:
	body.draw_line(Vector2(599,175),Vector2(599,699),Color("73908773"),1.5,true)
	footer_line(731.)
