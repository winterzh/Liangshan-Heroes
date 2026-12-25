extends "res://chronicle/front/page.gd"
const Plan = preload("res://chronicle/front/defense_plan.gd")
const RouteMap = preload("res://chronicle/front/defense_map.gd")
const Returns = preload("res://chronicle/defense/returns.gd")
const VISIBLE := 12
var plan: Plan
var request: Dictionary
var index := 0
var wave: Dictionary
var chart: RouteMap

func build() -> void:
	request=home.state.get("defense_request",{})
	plan=Plan.new(request)
	header("驻守简报","" if plan.mode=="custom" else plan.heading)
	if plan.mode=="custom":
		var title:=game_title(plan.heading,821.,20)
		var caption:=label(title,Rect2(482,65,827,53),20,QUIET)
		caption.auto_translate_mode=Node.AUTO_TRANSLATE_MODE_DISABLED
		caption.text=title
		caption.tooltip_text=plan.heading
		caption.mouse_filter=MOUSE_FILTER_PASS
	if plan.total<1:
		label("没有可预览的波次，请返回选择战局。",Rect2(172,365,1260,77),29,GOLD,0,HORIZONTAL_ALIGNMENT_CENTER)
		focus_key="Back"
		return
	index=clampi(int(home.state.get("defense_wave",0)),0,plan.total-1)
	wave=plan.forecast(index)
	chart=RouteMap.new()
	chart.setup(body,Rect2(92,169,518,289),words,wave)
	_opening()
	_intelligence()
	_timeline()
	button("Guide","驻守军令",Rect2(92,759,278,62),home.defense_guide,"flat",false,"F1")
	button("Adjust","返回调整",Rect2(389,759,194,62),home.back,"quiet")
	var hint: String="首波时间为备战时长，后续时间为两波之间的间隔。"
	if request.get("defense_rotation",false) and plan.mode.begins_with("classic"):
		hint="前三波每波只攻一关，之后分攻两关，每十波三路齐攻。"
	if plan.mode=="trial":hint="固定试炼不受常规倍率影响。守住忠义堂，击退八波官军。"
	if plan.mode=="random":hint="每次出征重新抽取来敌。图中旗号仅标明固定投石车。"
	if wave.boats>0:hint=Plan.ESCORT_NOTE
	var detail:=label(Plan.CROWD_NOTE if plan.crowded else hint,Rect2(607,750,586,80),18,GOLD if plan.crowded else QUIET,2,HORIZONTAL_ALIGNMENT_LEFT,null,true)
	if plan.crowded:
		detail.tooltip_text=words(hint)
		detail.mouse_filter=MOUSE_FILTER_PASS
	button("Launch","开始试炼" if plan.mode=="trial" else "开始驻守",Rect2(1210,759,288,62),_launch,"red",false,"",null,24)
	focus_key="Launch"

func _opening() -> void:
	var fields:=[["初始金钱","start_gold"],["初始木材","start_wood"],["人口上限","pop_cap"],["英雄上限","hero_cap"]]
	var widths:Array[float]=[]
	var total:=0.
	var even:=true
	for field in fields:
		var title:=words(field[0])
		var width:=maxf(76.,ceilf(Ink.face(2).get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x))+10.
		widths.append(width)
		total+=width
		even=even and width<=130.
	var x:=99.
	for i in fields.size():
		var span:=130. if even else widths[i]+(520.-total)/4.
		label(fields[i][0],Rect2(x,469,span-8.,33),18,QUIET)
		var amount:=int(plan.opening[fields[i][1]])
		label("不限" if i==3 and amount==0 else str(amount),Rect2(x,503,span-8.,42),29,GOLD,0)
		x+=span

func _intelligence() -> void:
	label(words("第 %d / %d 波")%[index+1,plan.total],Rect2(661,158,331,59),33,GOLD,1)
	var term:=words("备战" if index==0 else "间隔")
	label("%s %s %s    ·    %s  %s"%[term,Plan.seconds(wave.delay),words("秒"),words("预计出兵"),Plan.clock(wave.at)],
		Rect2(982,166,514,43),19,PAPER,2,HORIZONTAL_ALIGNMENT_RIGHT)
	var pane:=scroll("Intel",Rect2(655,222,850,232))
	var y:=0.
	if wave.fixed:
		y=text_block(pane,String(wave.message),8.,y,801.,21,JADE)+8.
	else:
		y=text_block(pane,words("基础兵力 %d 人。官军兵种和出兵口随局抽取，下方只列已知的投石车。")%int(wave.unscaled),8.,y,805.,21,JADE)+9.
		var extra: Array[String]=[]
		if wave.commander>0.:extra.append(words("敌将出现概率 %d%%")%roundi(wave.commander*100.))
		if wave.elephant>0.:extra.append(words("战象出现概率 %d%%")%roundi(wave.elephant*100.))
		if not extra.is_empty():
			y=text_block(pane,"    ·    ".join(extra),8.,y,801.,20,PAPER)+10.
	var lane_width:=151.
	var captions:=PackedStringArray()
	for lane_index in Plan.LANES.size():
		var caption:=words(Plan.LANES[lane_index])
		if wave.get("three_roads",false):
			var fort:=Returns.IDS.find(Returns.LANE_GATES[lane_index])
			caption+="  →  "+words(Returns.NAMES[fort])
		captions.append(caption)
		var length:=Ink.face(0).get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x
		lane_width=clampf(ceilf(length)+6.,lane_width,258.)
	for lane in 3:
		var groups: Dictionary=wave.groups[lane]
		if groups.is_empty():continue
		var pieces:=PackedStringArray()
		for id in groups:
			var key:=str(lane)+"/"+String(id)
			var title:=words(catalog.display(id))
			if wave.ranks.has(key):
				for rank in wave.ranks[key]:
					var tag:=words("无主动技") if int(rank)==0 else words("技能 %d 级")%int(rank)
					var count:=int(wave.ranks[key][rank])
					var detail:=" ("+tag+") ×%d" if locale and locale.is_wide_locale() else "（"+tag+"）×%d"
					pieces.append(title+detail%count)
			else:
				pieces.append(title+" ×%d"%int(groups[id]))
		var direction:=label(captions[lane],Rect2(8,y,lane_width,30),21,GOLD,0,HORIZONTAL_ALIGNMENT_LEFT,pane)
		if wave.get("three_roads",false):
			direction.mouse_filter=MOUSE_FILTER_PASS
			direction.tooltip_text=captions[lane]
		y=text_block(pane,"    ".join(pieces),15.+lane_width,y,790.-lane_width,20,PAPER)+10.
	if wave.fixed and wave.total==0:
		y=text_block(pane,"本波没有伏兵，利用间隙修整。",8.,y,802.,22,PAPER)+4.
	if wave.supports>0:
		y=text_block(pane,words("本波含 %d 座固定支援建筑，不计入清敌目标。")%wave.supports,8.,y,802.,19,QUIET)+4.
	if plan.shore and plan.shore.warnings:
		for note in plan.shore.warnings:
			y=text_block(pane,words(note),8.,y,802.,19,QUIET)+4.
		if plan.shore.reserves.max()>0:
			var stats:=words("营位 %d/%d/%d")%plan.shore.tower_caps
			stats+="    ·    "+words("候补 %d")%plan.shore.reserves.reduce(func(a,n):return a+n,0)
			y=text_block(pane,stats,8.,y,802.,19,GOLD)+4.
	pane.custom_minimum_size.y=y+2.
	rule(660,463,830)
	var orders: String=words("手动指挥")+" · "+manual_order()
	if request.get("ai_friendly",false):
		orders="自动指挥 · 自动镜头" if request.get("auto_camera",false) else "自动指挥 · 手动镜头"
	var scale: String=words("敌方 ×%s    英雄 ×%s")%[Plan.seconds(plan.scale),Plan.seconds(plan.hero_scale)]
	if plan.mode=="trial":scale="固定倍率"
	var line:=words(orders)+"      "+words(scale)
	if request.get("reveal_map",false):line+="    ·    "+words("全图可见")
	var summary:=label(line,Rect2(663,473,824,34),fit(line,815.,20,2,1),GOLD)
	summary.tooltip_text=line
	summary.mouse_filter=MOUSE_FILTER_PASS
	var brief: String="喽啰 5 名自动采集，朴刀手 2 名守寨。保住忠义堂，击退最后一波残敌。"
	if wave.get("three_roads",false):
		brief=words("开局在矿旁建仓库，耗木 %d。")%int(Defs.UNITS.depot.cost_wood)
		brief+=words("喽啰分头采金伐木，朴刀手两人守寨。") if plan.mode not in ["random","classic60"] else words("金矿储量增至 18000，喽啰分头采金伐木。")
	elif plan.mode in ["random","classic60"]:
		brief="金矿储量增至 18000，开局由 5 名喽啰采集。保住忠义堂，击退最后一波残敌。"
	label(brief,Rect2(663,512,827,41),19,PAPER)

func _timeline() -> void:
	var first:=clampi(index-floori(VISIBLE*.5),0,maxi(0,plan.total-VISIBLE))
	var end:=mini(plan.total,first+VISIBLE)
	var rows: Array=[]
	var size_peak:=1
	for n in range(first,end):
		var info: Dictionary=plan.forecast(n)
		var count:=int(info.total if info.fixed else info.unscaled)
		size_peak=maxi(size_peak,count)
		rows.append([n,count])
	var caption:=words("兵力走势" if wave.fixed else "基础兵力")
	label(caption,Rect2(98,555,160,44),21,GOLD,0)
	var jump:=input("Jump",str(index+1),Rect2(98,604,116,69) if touch_ui else Rect2(98,612,126,46))
	if touch_ui:jump.virtual_keyboard_type=LineEdit.KEYBOARD_TYPE_NUMBER
	jump.max_length=6
	jump.clear_button_enabled=false
	jump.alignment=HORIZONTAL_ALIGNMENT_CENTER
	jump.text_submitted.connect(_jump)
	button("Seek","跳至",Rect2(223,604,81,69) if touch_ui else Rect2(236,612,75,46),func():_jump(jump.text))
	if not touch_ui:label("←  →    切换波次",Rect2(98,665,209,39),18,QUIET)
	button("Previous","‹",Rect2(310,581,72,114) if touch_ui else Rect2(323,602,53,76),_select.bind(index-1),"quiet",false,"",null,38).disabled=index==0
	button("Next","›",Rect2(1432,581,72,114) if touch_ui else Rect2(1447,602,53,76),_select.bind(index+1),"quiet",false,"",null,38).disabled=index+1==plan.total
	var w:=minf(146.,(1040. if touch_ui else 1050.)/maxi(1,rows.size()))
	for i in rows.size():
		var n: int=rows[i][0]
		var count: int=rows[i][1]
		var bar:=button("Wave"+str(n),"",Rect2(386+i*w,565,w-4.,141),_select.bind(n),"quiet")
		bar.draw.connect(_draw_bar.bind(bar,n,count,size_peak))
		bar.tooltip_text="%s   ·   %s  %s"%[Plan.clock(plan.cumulative[n]),caption,count]

func _draw_bar(bar: Button, n: int, count: int, peak: int) -> void:
	var active:=n==index
	var width:=minf(42.,bar.size.x*.56)
	var h:=maxf(3.,60.*count/peak)
	var color:=GOLD if active else JADE if n<index else Color("83a79a")
	var r:=Rect2((bar.size.x-width)*.5,96.-h,width,h)
	Ink.wash(bar,r,color,color.darkened(.46),minf(3.,h*.25))
	Ink.type_in(bar,str(count),Rect2(0,r.position.y-30.,bar.size.x,28.),fit(str(count),bar.size.x-4,19,2),PAPER,2)
	if active:
		Ink.swash(bar,Rect2(4,103,bar.size.x-8,32),RED)
	Ink.type_in(bar,str(n+1),Rect2(0,100,bar.size.x,38),19,GOLD if active else QUIET,0)

func _jump(text: String) -> void:
	if not text.strip_edges().is_valid_int():
		home.notice("请输入波次序号。")
		return
	_select(text.to_int()-1)

func _select(n: int) -> void:
	var next:=clampi(n,0,plan.total-1)
	home.state.defense_wave=next
	refresh("Wave"+str(next))

func handle_key(event: InputEventKey) -> bool:
	if plan.total<1 or get_viewport().gui_get_focus_owner() is LineEdit:return false
	match event.keycode:
		KEY_LEFT:_select(index-1)
		KEY_RIGHT:_select(index+1)
		KEY_PAGEUP:_select(index-VISIBLE)
		KEY_PAGEDOWN:_select(index+VISIBLE)
		KEY_HOME:_select(0)
		KEY_END:_select(plan.total-1)
		_:return false
	return true

func _launch() -> void:
	home.emit_action("launch",request)

func paint() -> void:
	body.draw_line(Vector2(632,177),Vector2(632,538),Color("73908762"),1.3,true)
	Ink.rule(body,Vector2(92,551),1412.,Color(Ink.BRASS,.46))
	footer_line(729.)
