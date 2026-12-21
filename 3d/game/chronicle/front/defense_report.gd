extends "res://chronicle/front/page.gd"
## 只展示战局结算时冻结的本机快照；击杀与治疗不由技能面板倒推。
const Plan = preload("res://chronicle/front/defense_plan.gd")
const Returns = preload("res://chronicle/defense/returns.gd")
const Rules = preload("res://chronicle/core/defs.gd")
const Chart=preload("res://chronicle/front/defense_chart.gd")
const Book=preload("res://chronicle/defense/chronology.gd")
var chart:Chart
const Controls=preload("res://chronicle/core/settings.gd")
const CORAL := Color("ffad93")
var games:Array
var index:=0
var bracket:=""
var record:Dictionary
var report:Dictionary
var heroes:Dictionary
var chosen:=""
var art:Node

static func recent(row:Dictionary) -> Array:
	var result:Array=[]
	var seen:Dictionary={}
	if row.get("recent") is Array:
		for entry in row.recent:
			if not entry is Dictionary or entry.is_empty():continue
			var run:=str(entry.get("run",""))
			if run!="" and seen.has(run):continue
			if run!="":seen[run]=true
			result.append(entry)
			if result.size()==5:break
	if result.is_empty() and row.get("last") is Dictionary and not row.last.is_empty():
		result.append(row.last)
	return result

static func won(entry:Dictionary) -> bool:
	return bool(entry.get("won",entry.get("victory",false)))

static func snapshot(entry:Dictionary) -> Dictionary:
	return entry.get("report",{}) if entry.get("report") is Dictionary else {}

static func _short(value:float) -> String:
	var amount:=maxf(0.,value)
	if amount>=1000000.:return "%.1fM"%(floorf(amount/100000.+.5)/10.)
	if amount>=1000.:return "%.1fk"%(floorf(amount/100.+.5)/10.)
	return str(roundi(amount))

func build() -> void:
	header("驻守战报")
	art=get_node_or_null("/root/Art")
	bracket=home.state.get("defense_record","classic30")
	games=recent(data.get("defense_history",{}).get(bracket,{}))
	if games.is_empty():
		label("尚无场次明细。",Rect2(201,376,1200,76),27,QUIET,2,HORIZONTAL_ALIGNMENT_CENTER)
		focus_key="Back"
		return
	index=clampi(int(home.state.get("defense_report_index",0)),0,games.size()-1)
	record=games[index]
	report=snapshot(record)
	if report.get("heroes") is Dictionary:
		for hero_key in report.heroes:
			if hero_key is String and hero_key!="" and report.heroes[hero_key] is Dictionary:
				heroes[hero_key]=report.heroes[hero_key]
	chosen=home.state.get("defense_report_hero","")
	if not heroes.has(chosen):chosen=""
	_title()
	_roster()
	var traceable:bool=Book.available(report)
	if traceable and home.state.get("defense_show_chart",false) and chosen=="":
		chart=Chart.new()
		chart.name="DefenseChart"
		chart.position=Vector2(566,161)
		chart.size=Vector2(932,548)
		body.add_child(chart)
		chart.setup(report)
		var saved:=int(home.state.get("defense_chart_lock",-1))
		if saved>=0:chart.move(saved-chart.cursor)
		chart.lock_changed.connect(func(point:int):home.state.defense_chart_lock=point)
	elif chosen=="":_overview()
	else:_hero_detail()
	button("Guide","驻守军令",Rect2(93,760,232,62),home.defense_guide,"flat",false,"F1")
	var note:="选择英雄查看技能和物品贡献。"
	if heroes.is_empty():note="本场没有英雄明细。"
	elif chosen!="":note="技能和物品贡献已计入个人统计，无需重复相加。"
	if traceable:
		button("Timeline","战局总览" if chart else "战况回看",Rect2(342,760,225,62),_toggle_chart,"tab",chart!=null)
		if chart:
			var ends:="跳到续战或终局" if report.has("legacy_since") else "跳到开局或终局"
			note="↑ ↓ "+words("逐波")+"　"+("PgUp / PgDn "+words("跳十波")+"　" if chart.n>12 else "")+"Home / End "+words(ends)
		if chart and touch_ui:
			var steps:=[-chart.n,-10,-1,1,10,chart.n]
			var labels:=["|‹","−10","−1","+1","+10","›|"]
			for i in steps.size():
				button("Scrub"+str(i),labels[i],Rect2(584.+i*100.,758.,92.,65.),chart.move.bind(steps[i]))
		else:
			label(note,Rect2(594,761,590,60),18,QUIET)
	else:
		label(note,Rect2(356,761,817,60),20,QUIET)
	button("BackRecords","返回战绩",Rect2(1205,758,286,64),home.back,"red")
	focus_key="Overview" if chosen=="" else "Hero_"+chosen

func _title() -> void:
	var title:=Plan.name_for(bracket)
	if bracket=="custom":title=str(record.get("title",report.get("title",title)))
	var visible_title:=game_title(title,349.,24,0) if bracket=="custom" else title
	var heading_item:=label(visible_title,Rect2(455,62,355,58),24,PAPER,0)
	if bracket=="custom":
		heading_item.auto_translate_mode=Node.AUTO_TRANSLATE_MODE_DISABLED
		heading_item.text=visible_title
	heading_item.mouse_filter=MOUSE_FILTER_PASS
	heading_item.tooltip_text=title
	label(str(record.get("stamp","")),Rect2(821,65,211,53),19,QUIET)
	if games.size()>1:
		button("Newer","较新",Rect2(1045,58,94,62) if touch_ui else Rect2(1045,66,94,48),_move.bind(-1),"flat",false,"",null,18).disabled=index==0
		label("%d / %d"%[index+1,games.size()],Rect2(1144,65,69,52),19,QUIET,2,HORIZONTAL_ALIGNMENT_CENTER)
		button("Older","较早",Rect2(1219,58,94,62) if touch_ui else Rect2(1219,66,94,48),_move.bind(1),"flat",false,"",null,18).disabled=index+1>=games.size()

func paint() -> void:
	if games.is_empty():return
	body.draw_line(Vector2(532,167),Vector2(532,700),Color("73908773"),1.5,true)
	footer_line(731.)

func _move(delta:int) -> void:
	var destination:=index+delta
	if destination<0 or destination>=games.size():return
	home.state.defense_show_chart=false
	home.state.erase("defense_chart_lock")
	home.state.defense_report_index=destination
	home.state.defense_report_hero=""
	refresh("Overview")

func _toggle_chart()->void:
	home.state.defense_show_chart=chart==null
	home.state.defense_report_hero=""
	refresh("Timeline")

func handle_key(event:InputEventKey) -> bool:
	if chart:
		match event.keycode:
			KEY_UP:chart.move(-1);return true
			KEY_DOWN:chart.move(1);return true
			KEY_PAGEUP:chart.move(-10);return true
			KEY_PAGEDOWN:chart.move(10);return true
			KEY_HOME:chart.move(-chart.n);return true
			KEY_END:chart.move(chart.n);return true
	if games.size()<=1:return false
	match event.keycode:
		KEY_LEFT:_move(-1)
		KEY_RIGHT:_move(1)
		_:return false
	return true

func _hero_before(a:String, b:String) -> bool:
	var kills_a:=int(heroes[a].get("kills",0))
	var kills_b:=int(heroes[b].get("kills",0))
	if kills_a!=kills_b:return kills_a>kills_b
	var damage_a:=float(heroes[a].get("damage",0.))
	var damage_b:=float(heroes[b].get("damage",0.))
	if damage_a!=damage_b:return damage_a>damage_b
	return a<b

func _select(id:String) -> void:
	home.state.defense_show_chart=false
	home.state.defense_report_hero=id
	refresh("Overview" if id=="" else "Hero_"+id)

func _cell(slot:Button, caption:String, area:Rect2, px:int, tone:Color, left:=false) -> void:
	var align:=HORIZONTAL_ALIGNMENT_LEFT if left else HORIZONTAL_ALIGNMENT_CENTER
	var item:=label(caption,area,px,tone,0,align,slot)
	item.mouse_filter=MOUSE_FILTER_IGNORE

func _roster() -> void:
	var result:=words("胜利" if won(record) else "战败")
	var total:=int(record.get("waves",report.get("waves",0)))
	var phase:=int(record.get("wave",report.get("wave",0)))
	var waves:=words("第 %d / %d 波")%[phase,total] if total>0 else words("战局总览")
	var kills:=int(record.get("kills",report.get("kills",0)))
	var time_label:=Plan.clock(float(record.get("elapsed",report.get("time",0))))
	var summary:=button("Overview","",Rect2(91,166,418,102),_select.bind(""),"tab",chosen=="")
	var text_tone:=JADE if chosen=="" else PAPER
	var result_tone:=JADE if won(record) else CORAL
	_cell(summary,result,Rect2(11,10,119,83),37,result_tone)
	_cell(summary,waves,Rect2(147,7,254,42),24,text_tone,true)
	_cell(summary,words("歼敌 %d     ·     %s")%[kills,time_label],Rect2(147,53,250,39),19,text_tone,true)
	summary.tooltip_text=words("战局总览")
	section("出战好汉",94,280,197)
	if heroes.is_empty():
		label("本局未留英雄战绩",Rect2(106,344,388,45),21,QUIET)
		return
	label("击杀",Rect2(303,282,80,35),18,QUIET,2,HORIZONTAL_ALIGNMENT_CENTER)
	label("伤害",Rect2(392,282,102,35),18,QUIET,2,HORIZONTAL_ALIGNMENT_CENTER)
	var ids:=heroes.keys()
	ids.sort_custom(_hero_before)
	var pane:=scroll("HeroList",Rect2(92,325,432,385),ids.size()*64.)
	for i in ids.size():
		var id:=String(ids[i])
		var row:Dictionary=heroes[id]
		var selected:=chosen==id
		var slot:=button("Hero_"+id,"",Rect2(0,i*64.,408,61),_select.bind(id),"row",selected,"",pane)
		var name_text:=str(row.get("name",catalog.display(id)))
		name_text=words(name_text)
		var face:=portrait(id,Rect2(30,9,43,43),slot)
		var start:=88. if face else 31.
		_cell(slot,name_text,Rect2(start,3,204.-start,54),21,PAPER,true)
		_cell(slot,str(int(row.get("kills",0))),Rect2(211,3,80,54),20,PAPER)
		_cell(slot,_short(float(row.get("damage",0.))),Rect2(300,3,102,54),20,Color("fff1ce") if selected else GOLD)
		slot.tooltip_text=name_text+"    "+words("伤害")+" "+String.num(float(row.get("damage",0.)),2)

func _pair(list:Control, x:float, y:float, caption:String, value:String, tone:=PAPER, width:=274.) -> void:
	var number_width:=clampf(ceilf(Ink.face(0).get_string_size(words(value),HORIZONTAL_ALIGNMENT_LEFT,-1,20).x)+6.,58.,144.)
	var title:=label(caption,Rect2(x,y,width-8.-number_width,37),19,QUIET,2,HORIZONTAL_ALIGNMENT_LEFT,list)
	if width<274.:
		title.mouse_filter=MOUSE_FILTER_PASS
		title.tooltip_text=words(caption)+"    "+value
	label(value,Rect2(x+width-number_width,y,number_width,37),20,tone,0,HORIZONTAL_ALIGNMENT_RIGHT,list)

func _overview() -> void:
	var pane:=scroll("ReportDetails",Rect2(566,161,939,550))
	if report.is_empty():
		section("战局总览",5,7,891,pane)
		var end:=text_block(pane,str(record.get("note","")),9.,70.,883.,22,PAPER)
		if record.has("hall"):
			end=text_block(pane,words("忠义堂耐久 %d%%")%int(record.hall),9.,end+12.,881.,22,PAPER)
		end=text_block(pane,"这局只保存了战果摘要，没有分路、采办和英雄明细。",9.,end+35.,884.,21,QUIET)
		pane.custom_minimum_size.y=end+18.
		return
	var lanes:Dictionary=report.get("lanes",{})
	var forts:Dictionary=report.get("forts",{})
	section("寨防耐久",3,0,894,pane)
	if report.has("legacy_since"):
		var legacy:=label("旧版存档，分路和经营自续战起统计",Rect2(281,0,621,38),19,GOLD,2,HORIZONTAL_ALIGNMENT_RIGHT,pane)
		legacy.tooltip_text=words("续战时间")+"    "+Plan.clock(float(report.legacy_since))
		legacy.mouse_filter=MOUSE_FILTER_PASS
	# 只展示此局实际结算的关隘，旧战报和双滩不补一个失守的水寨关。
	var positions:=[0,2,3,1] if forts.has("ford") else [0,2,1]
	var step:=229. if forts.has("ford") else 311.
	var span:=209. if forts.has("ford") else 274.
	for i in positions.size():
		var fort:int=positions[i]
		var x:=6.+i*step
		var has_value:=forts.has(Returns.IDS[fort])
		var hp:=clampi(int(forts.get(Returns.IDS[fort],0)),0,100)
		var tone:=JADE if hp>50 else (GOLD if hp>0 else CORAL)
		var status:=str(hp)+"%" if hp>0 else words("失守")
		_pair(pane,x,40,Returns.NAMES[fort],status if has_value else "—",tone,span)
		Ink.panel(pane,Rect2(x,81,span,5),Color("365856"))
		if hp>0:Ink.panel(pane,Rect2(x,81,hp*span*.01,5),tone)
	var ships:=int(report.get("recalled_ships",0))
	section("三路战况    ·    歼敌 / 来敌",3,106,388 if ships>0 else 894,pane)
	if ships>0:
		var note:=label(words("战船返航 %d 艘，不计入歼敌。")%ships,Rect2(401,106,502,38),19,JADE,2,HORIZONTAL_ALIGNMENT_RIGHT,pane)
		var recalled:=PackedStringArray()
		for lane in Plan.LANES:
			var count:=int(lanes.get(lane,{}).get("retreated",0))
			if count>0:recalled.append(words(lane)+" × "+str(count))
		note.mouse_filter=MOUSE_FILTER_PASS
		note.tooltip_text=words(Plan.ESCORT_NOTE)+"\n"+"    ".join(recalled)
	for i in Plan.LANES.size():
		var lane:String=Plan.LANES[i]
		var counts:Dictionary=lanes.get(lane,{})
		_pair(pane,6.+i*311.,146,lane,"%d / %d"%[int(counts.get("dead",0)),int(counts.get("in",0))])
	var extra:=_shore_details(pane)
	section("经营与战损",3,194+extra,894,pane)
	var pop:Dictionary=report.get("population",{})
	var stats:=[
		["采金入库",_value("earned_gold")],["伐木入库",_value("earned_wood")],["击败敌将",_value("boss")],
		["留存金",_value("gold")],["留存木",_value("wood")],["我军阵亡",_value("fallen")],
		["竣工",_value("built")],["研究",_value("tech")],["招募",_value("trained")],
		["修复耐久",_value("repaired")],["触发 / 设陷",_value("triggered")+" / "+_value("placed")],["英雄重返",_value("revived")],
		["在役 / 上限","%d / %d"%[int(pop.get("active",0)),int(pop.get("cap",0))]],["预占人口",str(int(pop.get("queued",0)))],["山寨等级",_value("age")]
	]
	for i in stats.size():
		_pair(pane,6.+i%3*311.,235.+extra+floorf(i/3.)*42.,stats[i][0],stats[i][1])
	rule(6,450+extra,897,Color("54716c"),pane)
	var mode:=words("敌军 ×%.1f      英雄 ×%.1f      %s")%[float(report.get("scale",1.)),float(report.get("hero_scale",1.)),words("自动指挥" if report.get("auto",false) else "手动指挥")]
	label(mode,Rect2(5,462+extra,892,42),20,JADE,2,HORIZONTAL_ALIGNMENT_LEFT,pane)
	if report.has("seed"):
		label(words("战局种子")+"    "+str(report.seed),Rect2(5,504+extra,893,36),19,QUIET,2,HORIZONTAL_ALIGNMENT_LEFT,pane)
	pane.custom_minimum_size.y=543.+extra
	if Book.available(report):
		rule(6,554+extra,897,Color("54716c"),pane)
		_pair(pane,6,566+extra,"歼敌赏金",_value("bounty"))
		_pair(pane,317,566+extra,"换入金",_value("bought_gold"))
		_pair(pane,628,566+extra,"换入木",_value("bought_wood"))
		pane.custom_minimum_size.y=615.+extra

func _shore_details(pane:Control)->float:
	if not report.get("shore") is Dictionary:return 0.
	var data:Dictionary=report.shore
	var keys:=[]
	for key in Returns.POST_KEYS:
		if Returns.shore_count(data,key)>0:keys.append(key)
	if keys.is_empty():return 0.
	section("岸防调度",3,194,203,pane)
	var wide:=650./keys.size()
	for i in keys.size():
		var column:int=Returns.POST_KEYS.find(keys[i])
		label(Returns.POST_COLUMNS[column],Rect2(247+i*wide,194,wide-4.,38),19,GOLD,2,HORIZONTAL_ALIGNMENT_CENTER,pane)
	for lane in 3:
		var y:=237.+lane*37.
		label(Plan.LANES[lane],Rect2(6,y,233,35),19,QUIET,2,HORIZONTAL_ALIGNMENT_LEFT,pane)
		for i in keys.size():
			var amount:=Returns.shore_count(data,keys[i],lane)
			label(str(amount) if amount else "—",Rect2(247+i*wide,y,wide-4.,35),20,PAPER if amount else QUIET,0,HORIZONTAL_ALIGNMENT_CENTER,pane)
	var height:=text_block(pane,words("候补敌塔在空位出现时补上。未上岸的撤军与返航战船均不计歼敌或赏金。"),6.,352.,889.,18,QUIET)
	return height-194.+11.

func _value(field:String) -> String:
	return str(roundi(float(report.get(field,0.))))

func _hero_detail() -> void:
	var row:Dictionary=heroes[chosen]
	var name_text:=str(row.get("name",catalog.display(chosen)))
	label(name_text,Rect2(568,158,348,66),37,GOLD,1)
	var state:=PackedStringArray()
	if int(row.get("level",0))>0:state.append(words("等级 %d")%int(row.level))
	if row.has("standing"):state.append(words("在阵" if row.standing else "阵亡"))
	label("    ·    ".join(state),Rect2(929,165,336,52),21,JADE if row.get("standing",true) else CORAL)
	if catalog.units.has(chosen):
		button("ReadHero","查阅图鉴",Rect2(1291,156,195,62) if touch_ui else Rect2(1291,166,195,51),home.open_book.bind(chosen,false))
	var metrics:=[["击杀","kills"],["伤害","damage"],["承伤","taken"],["治疗","healing"]]
	for i in metrics.size():
		var x:=574.+i*232.
		var key:String=metrics[i][1]
		var display:=str(roundi(float(row[key]))) if row.has(key) else "—"
		label(metrics[i][0],Rect2(x,236,211,33),19,QUIET)
		var stat:=label(display,Rect2(x,270,210,51),30,JADE if key=="healing" else PAPER,0)
		if row.has(key):
			stat.tooltip_text=words(metrics[i][0])+"   "+String.num(float(row[key]),3)
			stat.mouse_filter=MOUSE_FILTER_PASS
		rule(x,327,203)
	var pane:=scroll("HeroDetails",Rect2(565,346,943,361))
	section("技能贡献",7,0,276,pane)
	label("技能等级",Rect2(370,0,119,39),18,QUIET,2,HORIZONTAL_ALIGNMENT_CENTER,pane)
	label("占个人伤害",Rect2(509,0,263,39),18,QUIET,2,HORIZONTAL_ALIGNMENT_CENTER,pane)
	label("伤害",Rect2(780,0,120,39),18,QUIET,2,HORIZONTAL_ALIGNMENT_RIGHT,pane)
	var skill_damage:Dictionary=row.get("skill_damage",{})
	var total:=float(row.get("damage",0.))
	var unit:Dictionary=Rules.UNITS.get(chosen,{})
	var slots:Array=unit.get("abilities",[]).duplicate()
	if slots.is_empty() and unit.get("ability","")!="":slots.append(unit.ability)
	for aid in skill_damage:
		if not slots.has(aid):slots.append(aid)
	var y:=46.
	for i in slots.size():
		var id:=String(slots[i])
		var skill:Dictionary=Rules.ABILITIES.get(id,{})
		# 与 battle._is_active_ability 一致，兼具主动效果或单列伤害的被动技也有统计。
		var tracked:bool=not bool(skill.get("passive",false)) or skill.get("effect",{}).has("active_kind") \
			or bool(skill.get("stats_damage",false)) or skill_damage.has(id)
		var action:="command_"+str(i)
		var key:=int(settings.get("keybinds",{}).get(action,Controls.DEFAULT_KEYBINDS.get(action,KEY_NONE)))
		var shortcut:=OS.get_keycode_string(key) if key!=KEY_NONE else str(i+1)
		var slot:=label(shortcut,Rect2(4,y,53,46),20,GOLD,0,HORIZONTAL_ALIGNMENT_CENTER,pane)
		slot.tooltip_text=words("技能栏第 %d 格")%[i+1]+"    "+shortcut
		slot.mouse_filter=MOUSE_FILTER_PASS
		_icon(pane,id,"skill",61.,y+4.)
		label(str(skill.get("name",id)),Rect2(114,y,252,46),20,PAPER,2,HORIZONTAL_ALIGNMENT_LEFT,pane)
		var rank:=_rank(row,i)
		var grade:=str(rank) if rank>0 else words("未学" if rank==0 else "—")
		label(grade,Rect2(370,y,119,46),19,QUIET,2,HORIZONTAL_ALIGNMENT_CENTER,pane)
		var amount:=maxf(0.,float(skill_damage.get(id,0.)))
		if tracked:
			var factor:=clampf(amount/total,0.,1.) if total>0. else 0.
			Ink.panel(pane,Rect2(509,y+20,186,6),Color("395954"))
			if factor>0.:
				Ink.panel(pane,Rect2(509,y+20,maxf(2.,186.*factor),6),JADE)
			label("%.1f%%"%(factor*100.) if total>0. else "—",Rect2(702,y,85,46),18,QUIET,2,HORIZONTAL_ALIGNMENT_RIGHT,pane)
			var detail:=label(str(roundi(amount)),Rect2(795,y,105,46),21,PAPER,0,HORIZONTAL_ALIGNMENT_RIGHT,pane)
			detail.tooltip_text=String.num(amount,3)
			detail.mouse_filter=MOUSE_FILTER_PASS
		else:
			label("被动效果，未单独计伤",Rect2(509,y,390,46),18,QUIET,2,HORIZONTAL_ALIGNMENT_RIGHT,pane)
		y+=54.
	var item_stats:Dictionary=row.get("item_stats",{})
	if not item_stats.is_empty():
		y+=4.
		section("物品贡献",7,y,303,pane)
		y+=41.
		var ids:=item_stats.keys()
		ids.sort()
		for key in ids:
			var item:Dictionary=item_stats[key]
			_icon(pane,key,"item",13.,y+4.)
			label(str(item.get("name",Rules.ITEMS.get(key,{}).get("name",key))),Rect2(67,y,225,46),20,PAPER,2,HORIZONTAL_ALIGNMENT_LEFT,pane)
			for i in 3:
				var kind: String=["damage","healing","kills"][i]
				var caption: String=["伤害","治疗","击杀"][i]
				var value:=str(roundi(float(item.get(kind,0.))))
				var stat:=label(words(caption)+"   "+value,Rect2(300+i*204,y,188,46),20,
					JADE if kind=="healing" else PAPER,2,HORIZONTAL_ALIGNMENT_RIGHT,pane)
				stat.tooltip_text=words(caption)+"   "+String.num(float(item.get(kind,0.)),3)
				stat.mouse_filter=MOUSE_FILTER_PASS
			y+=54.
	if slots.is_empty() and item_stats.is_empty():
		y=text_block(pane,"本场没有技能或物品明细。",9.,y+12.,885.,21,QUIET)
	pane.custom_minimum_size.y=y+5.

func _rank(row:Dictionary, index_in_slots:int) -> int:
	var values:Variant=row.get("rank_by_slot")
	if values is Array and index_in_slots<values.size():
		return int(values[index_in_slots])
	if values is Dictionary:return int(values.get(index_in_slots,values.get(str(index_in_slots),-1)))
	return -1

func _icon(parent:Control, key:String, kind:String, x:float, y:float) -> void:
	if not art:return
	var image:Texture2D
	if kind=="skill":
		image=art.ability_icon_texture(art.ability_icon_path(key))
	else:
		image=art.item_texture(key)
	if image==null:return
	var face:=Control.new()
	face.mouse_filter=MOUSE_FILTER_IGNORE
	parent.add_child(face)
	Ink.at(face,Rect2(x,y,38,38))
	face.draw.connect(_draw_face.bind(face,image))
