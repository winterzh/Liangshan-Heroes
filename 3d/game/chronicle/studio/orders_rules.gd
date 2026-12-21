extends RefCounted
const Book=preload("res://chronicle/studio/orders_data.gd")
var ui
var form:Book
var side:="win"
var index:=0

func _init(window)->void:
	ui=window
	form=ui.form

func locate(issue:Dictionary)->String:
	if issue.part in ["win_msg","lose_msg"]:return issue.part
	side=issue.part
	index=issue.row
	return issue.field if issue.get("field","")!="" else "ConditionType"

func _switch(key:String)->void:
	side=key
	_select(0)

func _select(i:int)->void:
	index=i
	ui.render("Conditions")

func _preset(code:String)->void:
	form.preset(code)
	_switch("win")

func _offer(code:String)->void:
	if form.value.has("win") or form.value.has("lose"):
		ui.confirm("套用预设",ui.words("替换当前胜利与失败条件？开局布兵、波次与通用消息都会保留。"),_preset.bind(code))
	else:_preset(code)

func _default()->void:
	form.value.erase(side)
	_select(0)

func _type_name(key:String)->String:
	var i:=Book.TYPES.find(key)
	return ui.words(Book.TYPE_NAMES[i]) if i>=0 else key

func _description(condition:Dictionary)->String:
	var key:String=condition.get("type","")
	var caption:=_type_name(key)
	if key in ["ref_alive","ref_dead"]:caption+="    "+condition.get("ref","")
	if key=="timer":caption+="    "+str(condition.get("t",60))+" "+ui.words("秒")
	return caption

func _update_list()->void:
	var conds:=form.rules(side)
	if index<conds.size():ui.at("Conditions").set_item_text(index,"%02d   %s"%[index+1,_description(conds[index])])
	ui.at("DefaultSide").disabled=not form.value.has(side)
	ui.at("RuleState").text=ui.words("当前按列表顺序判定")
	ui.changed()

func _mutate(delta:int)->void:
	var rows:=form.explicit(side)
	var next:=index+delta
	if next>=rows.size() or next<0:return
	var saved:Dictionary=rows.pop_at(index)
	if delta!=0:rows.insert(next,saved)
	_select(clampi(next,0,maxi(0,rows.size()-1)))

func _type_options()->Array:
	var result:=[]
	for key:String in Book.TYPES:result.append([key,_type_name(key)])
	return result

func _select_type(add:bool)->void:
	var current:Dictionary={} if add else form.rules(side)[index]
	ui.choose("新增条件" if add else "判定方式",_type_options(),current.get("type",""),func(key:String):
		if not add and key==current.get("type",""):return
		var rows:=form.explicit(side)
		if add:
			if rows.size()>=Book.MAX_CONDITIONS:return
			rows.append({})
			index=rows.size()-1
		var target:Dictionary=rows[index]
		target["type"]=key
		if key=="timer":target["t"]=target.get("t",60.)
		else:target.erase("t")
		if key in ["ref_dead","ref_alive"]:
			if not target.has("ref"):
				var name_ref:="boss" if side=="win" else "hall"
				if not form.refs.has(name_ref) and not form.refs.is_empty():name_ref=form.refs.keys()[0]
				target["ref"]=name_ref
		else:target.erase("ref")
		ui.render("Time" if key=="timer" else ("ConditionRef" if key in ["ref_dead","ref_alive"] else "ConditionType")))

func _preset_panel()->void:
	var top:Control=ui.panel(ui.page,Rect2(0,0,1024,98))
	ui.readout(top,"",ui.words("胜负预设"),Rect2(18,12,122,35),19,ui.GOLD,0)
	ui.button(top,"Defend","据守基地",Rect2(147,13,186,35),_offer.bind("defend"))
	ui.button(top,"Eliminate","歼灭敌军",Rect2(343,13,186,35),_offer.bind("destroy"))
	ui.button(top,"Survive","限时坚守 60 秒",Rect2(539,13,205,35),_offer.bind("hold"))
	ui.readout(top,"",ui.words("也可直接自定义条件"),Rect2(752,12,251,35),16,ui.JADE,2,HORIZONTAL_ALIGNMENT_RIGHT)
	ui.note(top,"任一条件满足即触发。同一时刻先判胜利，再判失败。同侧多项成立时，使用排在前面的消息。",Rect2(18,56,990,30))

func _list(conditions:Array)->void:
	var box:Control=ui.panel(ui.page,Rect2(0,111,340,437))
	var labels:=[ui.words("获胜")+"  "+str(form.rules("win").size()),ui.words("失败")+"  "+str(form.rules("lose").size())]
	ui.segment(box,"Outcome",["win","lose"],labels,side,Rect2(16,15,308,36),_switch)
	var rows:=[]
	for i in conditions.size():rows.append("%02d   %s"%[i+1,_description(conditions[i])])
	ui.listing(box,"Conditions",Rect2(16,64,308,193),rows,index,_select)
	ui.button(box,"UpCondition","上移",Rect2(16,270,96,34),_mutate.bind(-1)).disabled=index<=0
	ui.button(box,"DownCondition","下移",Rect2(122,270,96,34),_mutate.bind(1)).disabled=index+1>=rows.size()
	ui.button(box,"DropCondition","删除",Rect2(228,270,96,34),_mutate.bind(0),"remove").disabled=rows.is_empty()
	ui.button(box,"NewCondition","＋ 条件",Rect2(16,316,149,35),_select_type.bind(true),"primary").disabled=rows.size()>=Book.MAX_CONDITIONS
	ui.button(box,"DefaultSide","还原默认",Rect2(175,316,149,35),_default).disabled=not form.value.has(side)
	var hint:="当前按列表顺序判定" if form.value.has(side) else "当前采用本关默认条件"
	if conditions.is_empty():hint="本侧已关闭，还原默认后重新启用"
	ui.readout(box,"RuleState",ui.words(hint),Rect2(16,365,308,54),16,ui.JADE if not conditions.is_empty() else ui.GOLD,2,HORIZONTAL_ALIGNMENT_CENTER,true)

func _references()->void:
	var opts:=[]
	for key:String in form.refs:
		var item:Dictionary=form.refs[key]
		var unit_name:String=ui.person_name(item.unit.get("key",""))
		opts.append([key,key+"     "+unit_name+"   ·   "+str(item.label)])
	var previous:String=form.rules(side)[index].get("ref","")
	ui.choose("选择单位标记",opts,previous,func(ref:String):
		form.explicit(side)[index]["ref"]=ref
		ui.render("ConditionRef"))

func _field(box:Control,row:Dictionary)->void:
	var key:String=row.get("type","")
	ui.note(box,"判定方式",Rect2(18,16,108,35),ui.PAPER)
	ui.button(box,"ConditionType",_type_name(key),Rect2(135,16,515,35),_select_type.bind(false),"normal",17,true)
	match key:
		"ref_dead","ref_alive":
			ui.note(box,"单位标记",Rect2(18,67,108,35),ui.PAPER)
			ui.field(box,"ConditionRef",row.get("ref",""),Rect2(135,67,317,35),func(v:String):
				form.explicit(side)[index]["ref"]=v
				_update_list()
			,"如 hall 或 boss")
			var choose:Button=ui.button(box,"PickRef","从已标记单位选",Rect2(464,67,186,35),_references)
			choose.disabled=form.refs.is_empty()
			choose.tooltip_text=ui.words("先在布兵、兵组或增援中填写标记。") if choose.disabled else ui.words("仅已出场的单位参与该判定。")
		"timer":
			ui.note(box,"时限（秒）",Rect2(18,67,110,35),ui.PAPER)
			ui.number(box,"Time",row.get("t",60),Rect2(135,67,175,35),func(value):
				form.explicit(side)[index]["t"]=value
				_update_list()
			,0.,86400.,false)
			ui.note(box,"从正式开战时开始计时。",Rect2(330,67,321,35))
		_:
			var tip:String={"kill_all":"场上已无敌军即触发，不等待后续波次。",
				"survive_waves":"等到全部波次出完，且场上不再有敌军。",
				"no_army":"我军全部阵亡时触发。"}.get(key,"")
			ui.note(box,tip,Rect2(18,67,632,35),ui.JADE)
	var common_key:=side+"_msg"
	var fallback:="胜利！" if side=="win" else "战败……"
	ui.note(box,"本条消息",Rect2(18,114,114,35),ui.PAPER)
	ui.readout(box,"MessageHint",ui.words("使用单独消息" if row.has("msg") else "继承通用消息"),Rect2(135,114,327,35),16,ui.MUTED)
	ui.button(box,"InheritMsg","使用通用消息",Rect2(464,114,186,35),func():
		form.explicit(side)[index].erase("msg")
		ui.render("ConditionMsg")
	).disabled=not row.has("msg")
	var text:String=row.get("msg","")
	if not form.value.has(side):text=ui.words(text)
	var editor:TextEdit=ui.memo(box,"ConditionMsg",text,Rect2(18,158,632,86),func(v:String):
		var target:Dictionary=form.rules(side)[index]
		if v==str(target.get("msg","")):return
		form.explicit(side)[index]["msg"]=v
		ui.at("InheritMsg").disabled=false
		ui.at("MessageHint").text=ui.words("使用单独消息")
		_update_list()
	,fallback)
	# A custom fallback is authored content, even if it equals a UI key.
	if form.value.has(common_key):editor.placeholder_text=form.value[common_key]

func _common(box:Control,k:String,caption:String,fallback:String,x:int)->void:
	ui.note(box,caption,Rect2(x,295,219,31),ui.PAPER)
	ui.button(box,"Reset"+k,"重置",Rect2(x+235,294,74,31),func():
		form.value.erase(k)
		ui.render(k)
	).disabled=not form.value.has(k)
	ui.memo(box,k,form.value.get(k,""),Rect2(x,334,309,83),func(v:String):
		if v==str(form.value.get(k,"")):return
		form.value[k]=v
		ui.at("Reset"+k).disabled=false
		if k==side+"_msg" and ui.at("ConditionMsg"):ui.at("ConditionMsg").placeholder_text=v
		ui.changed()
	,fallback)

func paint()->void:
	var conditions:=form.rules(side)
	index=clampi(index,0,maxi(0,conditions.size()-1))
	_preset_panel()
	_list(conditions)
	var box:Control=ui.panel(ui.page,Rect2(354,111,670,437))
	if not conditions.is_empty():_field(box,conditions[index])
	else:
		ui.readout(box,"",ui.words("此侧没有判定条件"),Rect2(19,69,632,37),21,ui.GOLD,0,HORIZONTAL_ALIGNMENT_CENTER)
		ui.readout(box,"",ui.words("可添加条件，或点击还原默认。"),Rect2(19,118,632,35),17,ui.MUTED,2,HORIZONTAL_ALIGNMENT_CENTER)
	ui.title(box,"通用消息",18,253,632)
	_common(box,"win_msg","胜利消息","胜利！",18)
	_common(box,"lose_msg","失败消息","战败……",341)
