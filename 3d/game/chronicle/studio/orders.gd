extends "res://chronicle/studio/orders_ui.gd"
## Full-page input shield. The parent owns the undo entry and removes this
## control after receiving exactly one result. No changes reach its scene early.
signal applied(data:Dictionary)
signal canceled()
signal reinforce(data:Dictionary,wave_index:int)
signal edit_unit(data:Dictionary,key:String,wave_index:int)

const Waves=preload("res://chronicle/studio/orders_waves.gd")
const Rules=preload("res://chronicle/studio/orders_rules.gd")
const TABS:=["general","intro","waves","rules"]
const HEADS:=["关卡参数","开场对话","波次与增援","胜负规则"]
var tab:="general"
var wave_index:=0
var line_index:=0
var waves
var rules
var notice:Dictionary={}
var waiting:=false

func open(data:Dictionary,initial_tab:String="general",index:int=0)->void:
	assert(is_inside_tree())
	if modal:close_dialog()
	_flush(page)
	for host in sheet.get_children():
		host.hide()
		host.queue_free()
	nodes.clear()
	dismissed=false
	shortcuts=true
	form=Book.new(data)
	tab=initial_tab if initial_tab in TABS else "general"
	wave_index=clampi(index,0,maxi(0,form.waves().size()-1))
	line_index=0
	waves=Waves.new(self)
	rules=Rules.new(self)
	readout(sheet,"",words("关卡设置"),Rect2(58,20,183,44),26,GOLD,0)
	for i in TABS.size():
		var name_tab:String=TABS[i]
		button(sheet,"Tab"+name_tab,HEADS[i],Rect2(245+i*163,24,155,38),func():go(name_tab),"flat",18)
	button(sheet,"Close","×",Rect2(988,22,47,40),back,"flat",23).tooltip_text=words("取消")+("" if Touch.enabled() else "   Esc")
	var status:=button(sheet,"Status","",Rect2(28,676,676,40),_locate,"flat")
	status.alignment=HORIZONTAL_ALIGNMENT_LEFT
	button(sheet,"Cancel","取消",Rect2(745,676,133,39),back)
	button(sheet,"Apply","应用设置",Rect2(891,676,161,39),apply,"primary",17).tooltip_text=words("应用设置")+("" if Touch.enabled() else "   Ctrl + Enter")
	render("Tab"+tab)

func go(target:String)->void:
	tab=target
	render("Tab"+tab)

func render(key:="")->void:
	if dismissed:return
	new_page()
	for name_tab in TABS:style_button(at("Tab"+name_tab),"active" if name_tab==tab else "flat")
	_check()
	match tab:
		"intro":_dialogue()
		"waves":waves.paint()
		"rules":rules.paint()
		_:_general()
	if key!="":focus.call_deferred(key)

func _check()->void:
	waiting=false
	if dismissed or not is_inside_tree():return
	notice=form.inspect()
	var status:Button=at("Status")
	var tone:=MUTED
	var caption:String
	if not notice.is_empty():
		tone=ALERT if notice.block else GOLD
		caption=words("请检查" if notice.block else "草稿")+"  ·  "+str(notice.text)
		status.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		status.tooltip_text=caption+"   "+words("点击定位问题")
	else:
		var data:=form.value
		caption=words("开场对话")+"  %d     "%data.get("intro",[]).size()+words("波次")+"  %d     "%form.waves().size()+words("合计出场")+"  %d"%form.count
		status.mouse_default_cursor_shape=Control.CURSOR_ARROW
		status.tooltip_text=""
	status.text=caption
	for state in ["font_color","font_focus_color","font_hover_color"]:status.add_theme_color_override(state,tone)

func changed()->void:
	if not waiting:
		waiting=true
		_check.call_deferred()

func _locate()->void:
	_check()
	if notice.is_empty():return
	tab=notice.tab
	var key:=""
	match tab:
		"intro":
			line_index=notice.index
			key="Line"+notice.part
		"waves":
			wave_index=notice.index
			key=waves.locate(notice)
		"rules":key=rules.locate(notice)
		_:key=notice.part
	render(key)

func back()->void:
	if dismissed:return
	if modal:
		close_dialog()
		return
	dismissed=true
	canceled.emit()

func _validate()->bool:
	if dismissed or modal:return false
	_check()
	if notice.get("block",false):
		_locate()
		return false
	dismissed=true
	return true

func apply()->void:
	if _validate():applied.emit(form.value.duplicate(true))

func place_reinforcements()->void:
	if form.waves().is_empty():return
	if _validate():reinforce.emit(form.value.duplicate(true),wave_index)

func edit_person(unit:Dictionary)->void:
	if _validate():edit_unit.emit(form.value.duplicate(true),unit.key,wave_index)

func can_edit_person()->bool:
	return not edit_unit.get_connections().is_empty()

func _named(parent:Control,key:String,value:String,prompt:String,r:Rect2,multiline:=false)->void:
	var target:=form.value
	var update:=func(raw:String):
		if raw==str(target.get(key,"")):return
		target[key]=raw
		if key=="deploy_hint" and at("ResetHint"):at("ResetHint").disabled=false
		changed()
	if multiline:memo(parent,key,value,r,update,prompt)
	else:field(parent,key,value,r,update,prompt)

func _general()->void:
	var data:=form.value
	var left:=panel(page,Rect2(0,0,501,548))
	var right:=panel(page,Rect2(515,0,509,548))
	title(left,"关卡资料",20,12,461)
	for row in [["title","标题",58,35,"关卡名称"],["subtitle","副题",106,57,"简述战场与目标"],["deploy_hint","部署提示",176,93,"" if data.has("deploy_hint") else "使用通用部署提示"]]:
		var k:String=row[0]
		note(left,row[1],Rect2(20,row[2],90,34),PAPER)
		_named(left,k,data.get(k,""),row[4],Rect2(113,row[2],368,row[3]),row[3]>35)
	button(left,"ResetHint","重置",Rect2(20,220,72,31),func():
		data.erase("deploy_hint")
		render("deploy_hint")
	).disabled=not data.has("deploy_hint")
	title(left,"开局设定",20,290,461)
	for item in [["economy","采集、建造与训练",20],["fog","战争迷雾",259]]:
		var k:String=item[0]
		switch(left,k,item[1],data.get(k,false),Rect2(item[2],337,222,36),func(flag:bool):
			data[k]=flag
			render(k))
	note(left,"起始时代",Rect2(20,391,96,34),PAPER)
	segment(left,"Age",[1,2,3],["一 · 草莽","二 · 聚义","三 · 替天行道"],int(data.get("start_age",3)),Rect2(113,391,368,34),func(age:int):
		data["start_age"]=age
		render("Age"+str(age-1)))
	var board:Dictionary=data.get("map",{})
	var layout:="%d × %d"%[board.get("w",60),board.get("h",60)]
	layout+="     "+words("开局布兵")+"  %d"%data.get("deploy",[]).size()
	layout+="     "+words("出兵口")+"  %d"%data.get("gates",{}).size()
	readout(left,"MapSummary",layout,Rect2(20,449,461,28),16,JADE)
	note(left,"地图、进攻目标与布兵位置可在战场上调整。",Rect2(20,486,461,30))
	title(right,"经营起点",20,12,469)
	var i:=0
	for k:String in Book.STOCK:
		var id:=k
		var x:=20+(i%2)*243
		var y:=58+floori(i/2.)*50
		note(right,Book.STOCK[k],Rect2(x,y,84,35),PAPER)
		number(right,k,data.get(k,0),Rect2(x+88,y,138,35),func(v):
			data[id]=v
			changed()
		,0.,99999.)
		i+=1
	title(right,"战场消息",20,165,469)
	for row in [["start_msg","开战消息",211,"开战时显示"],["wave_gap_msg","波间消息",300,"前一波清场后显示"],["top_status","顶部状态",389,"没有波次时显示"]]:
		var k:String=row[0]
		note(right,row[1],Rect2(20,row[2],95,35),PAPER)
		_named(right,k,data.get(k,""),row[3],Rect2(116,row[2],373,76),true)
	var help:="按时叠加的波次不会显示波间消息。" if data.get("wave_mode","clear")=="timed" else "设置波次后，顶部自动显示进度与歼敌数。"
	note(right,help,Rect2(20,484,469,34),JADE)

func roster_choices(keys:Array)->Array:
	var list:=[]
	for key:String in keys:
		var name_text:=person_name(key)
		list.append([key,name_text+"      "+key])
	return list

func person_name(key:String,width:=0.)->String:
	if not form.names.has(key):return key
	if form.value.get("units",{}).get(key,{}).has("name"):return form.names[key]
	return short_label(form.names[key],width) if width>0. else words(form.names[key])

func _contents()->Array:
	return form.value.get("intro",[])

func _speaker(item:Dictionary)->String:
	# Keep the canonical dialogue unchanged on disk. Only the built-in
	# narrator and the unmodified name of the selected actor are localized.
	var who:String=item.get("who","旁白")
	var key:String=item.get("key","narrator")
	if key=="narrator" and who=="旁白":return words(who)
	if form.names.has(key) and form.names[key]==who:return person_name(key)
	return who

func _row_text(i:int)->String:
	var item:Dictionary=_contents()[i]
	return "%02d   %s    %s"%[i+1,_speaker(item),str(item.get("text","")).replace("\n","  ").left(60)]

func _line_action(key:String,delta:int=0)->void:
	var lines:=form.roster("intro",form.value)
	var target:=line_index+delta
	match key:
		"add":
			if lines.size()>=Book.MAX_LINES:return
			lines.append({"who":"旁白","key":"narrator","text":""})
			line_index=lines.size()-1
		"copy":
			if lines.is_empty() or lines.size()>=Book.MAX_LINES:return
			lines.insert(line_index+1,lines[line_index].duplicate(true))
			line_index+=1
		"delete":
			lines.remove_at(line_index)
			line_index=maxi(0,mini(line_index,lines.size()-1))
		"move":
			if target<0 or target>=lines.size():return
			var line:Dictionary=lines.pop_at(line_index)
			lines.insert(target,line)
			line_index=target
	render("Linetext" if key in ["add","copy"] else "Lines")

func _dialogue()->void:
	var left:=panel(page,Rect2(0,0,333,548))
	var right:=panel(page,Rect2(347,0,677,548))
	var lines:=_contents()
	title(left,words("开场对话")+"   "+str(lines.size()),16,12,301)
	var captions:=[]
	for i in lines.size():captions.append(_row_text(i))
	listing(left,"Lines",Rect2(15,57,303,376),captions,line_index,func(index:int):
		line_index=index
		render("Lines"))
	button(left,"NewLine","＋ 加一句",Rect2(15,447,147,35),_line_action.bind("add"),"primary").disabled=lines.size()>=Book.MAX_LINES
	button(left,"CopyLine","复制",Rect2(171,447,147,35),_line_action.bind("copy")).disabled=lines.is_empty() or lines.size()>=Book.MAX_LINES
	button(left,"LineUp","上移",Rect2(15,493,95,34),_line_action.bind("move",-1)).disabled=line_index==0
	button(left,"LineDown","下移",Rect2(119,493,95,34),_line_action.bind("move",1)).disabled=line_index+1>=lines.size()
	button(left,"DropLine","删除",Rect2(223,493,95,34),_line_action.bind("delete"),"remove").disabled=lines.is_empty()
	if lines.is_empty():
		readout(right,"",words("尚无开场对话"),Rect2(20,202,637,38),22,GOLD,0,HORIZONTAL_ALIGNMENT_CENTER)
		readout(right,"",words("添加第一句后，可设置说话人、头像与台词。"),Rect2(20,254,637,32),17,MUTED,2,HORIZONTAL_ALIGNMENT_CENTER)
		return
	line_index=clampi(line_index,0,lines.size()-1)
	var line:Dictionary=lines[line_index]
	title(right,words("台词")+"   %02d / %02d"%[line_index+1,lines.size()],20,12,637)
	note(right,"说话人",Rect2(20,57,72,35),PAPER)
	note(right,"头像键",Rect2(279,57,64,35),PAPER)
	field(right,"Linewho",_speaker(line),Rect2(93,57,165,35),func(text:String):
		line["who"]=text
		_preview())
	field(right,"Linekey",line.get("key","narrator"),Rect2(347,57,190,35),func(text:String):
		line["key"]=text
		_preview())
	button(right,"Portrait","选择角色",Rect2(546,57,111,35),_pick_speaker)
	memo(right,"Linetext",line.get("text",""),Rect2(20,107,637,170),func(text:String):
		if text==str(line.get("text","")):return
		line["text"]=text
		_preview()
	,"输入台词，支持换行")
	title(right,"开场预览",20,298,637)
	var stage:=panel(right,Rect2(20,341,637,186),Color("0b2225"))
	var disk:=Control.new()
	disk.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_tag(stage,disk,"PortraitDisk",Rect2(18,35,112,112))
	disk.draw.connect(_face.bind(disk))
	readout(stage,"PreviewWho","",Rect2(147,12,470,34),21,GOLD,0)
	var caption:=readout(stage,"PreviewText","",Rect2(147,49,470,122),17,PAPER,2,HORIZONTAL_ALIGNMENT_LEFT,true)
	caption.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	_preview()

func _preview()->void:
	if tab!="intro" or not at("Lines"):return
	var line:Dictionary=_contents()[line_index]
	at("PreviewWho").text="【"+_speaker(line)+"】"
	at("PreviewText").text=str(line.get("text",""))
	at("Lines").set_item_text(line_index,_row_text(line_index))
	at("PortraitDisk").queue_redraw()
	changed()

func _face(disk:Control)->void:
	if tab!="intro" or _contents().size()<=line_index:return
	var line:Dictionary=_contents()[line_index]
	var key:String=line.get("key","narrator")
	var id:String=form.value.get("sprite_alias",{}).get(key,key)
	var image:Texture2D=Art.lookup("portraits",id)
	if not image:image=Art.building_texture(key)
	if image:
		UITheme.disk(disk,image,Rect2(6,6,100,100))
		disk.draw_arc(Vector2(56,56),53.,-PI*.8,PI*.8,70,GOLD,1.8,true)
	else:
		disk.draw_circle(Vector2(56,56),47.,Color("28433f"))
		disk.draw_arc(Vector2(56,56),47.,0.,TAU,68,GOLD,1.2,true)
		disk.draw_string(Ink.face(1),Vector2(6,70),_speaker(line).left(1),HORIZONTAL_ALIGNMENT_CENTER,100.,45,GOLD)

func _pick_speaker()->void:
	var line:Dictionary=_contents()[line_index]
	var current:String=line.get("key","narrator")
	var keys:=form.all.duplicate()
	for k:String in Art.routes.get("portraits",{}):
		if k!="narrator" and k not in keys and Book.Check.name_key(k):keys.append(k)
	var choices_list:=roster_choices(keys)
	choices_list.push_front(["narrator",words("旁白")+"      narrator"])
	choose("选择对话角色",choices_list,current,func(key:String):
		var who:String=line.get("who","旁白")
		if who in ["","旁白",form.names.get(current,current)]:
			line["who"]="旁白" if key=="narrator" else form.names.get(key,key)
		line["key"]=key
		render("Linetext"))
