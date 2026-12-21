extends Control
## Native high-DPI drawing in logical canvas coordinates. Rectangles are also the input contract.
const Ink=preload("res://ui/ink.gd")
const Unit=preload("res://scripts/logic/force.gd")
const State=preload("res://scripts/logic/battle_state.gd")
const Mission=preload("res://scripts/logic/mission.gd")
const Orders=preload("res://scripts/battle_orders.gd")
const Formation=preload("res://scripts/logic/formation.gd")
const Mini=preload("res://ui/tactical_map.gd")
const Markers=preload("res://ui/markers.gd")
const Archive=preload("res://scripts/logic/archive.gd")
const MATTE:=Color("0e282af8")
const RIM:=Color("c8a975")
const PALE:=Color("cbdcd2")
const VERDIGRIS:=Color("87e6c5")
const MUTED:=Color("9fbaad")
const RED:=Color("a03825")
const HINTS:={"gongsun":["落雷伤敌 40，减速一半，持续 2.5 秒","雨落 6 秒，削减生命并使敌方招式有两成落空"],
	"linchong":["两秒内减伤 35%，受近战时反击并击退对手"],
	"liutang":["九秒内攻击增强三成","横扫周围，造成 50 点伤害"]}
const JOBS:={"watch":"警戒","hold":"坚守","move":"行军","engage":"攻进","attack":"追击"}
var host:Node3D
var b:State
var orders:Orders
var mini:=Mini.new()
var markers:=Markers.new()
var faces:={}
var spots:Array=[]
var hover_hint:=""
var old_tick:=-1
var cursor_shape:=Input.CURSOR_ARROW
var mission_rect:Rect2
var notice_rect:Rect2
var channel_rect:Rect2
var hint_rect:Rect2
var compact:=false
var reserved:=0
var font_cache:={}
var sign:=preload("res://ui/seal.svg")
var width_cache:={}
var quiet:=false

func setup(parent:Node3D) -> void:
	host=parent
	b=host.b
	orders=host.orders
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	for key in Unit.UNITS:
		faces[key]=Ink.portrait_texture(key)
	mini.setup(self,b,host.cam)
	markers.setup(self,host)
	set_process(false)

func effect(e:Dictionary) -> void:
	markers.effect(e)

func hit(p:Vector2) -> String:
	for i in range(spots.size()-1,-1,-1):
		if spots[i][1].has_point(p):
			return spots[i][0]
	return ""

func spot(key:String,area:Rect2,hint:="") -> void:
	spots.append([key,area,hint])
	if area.has_point(orders.cursor):
		hover_hint=hint

func advance() -> void:
	if not visible:
		return
	if b.tick!=old_tick:
		old_tick=b.tick
		mini.update_sight()
	markers.show_bars=Input.is_key_pressed(KEY_SHIFT)
	queue_redraw()
	var key:=hit(orders.cursor)
	var shape:=Input.CURSOR_POINTING_HAND if key not in ["","block"] else (Input.CURSOR_CROSS if orders.targeting!="" else Input.CURSOR_ARROW)
	if shape!=cursor_shape:
		Input.set_default_cursor_shape(shape)
		cursor_shape=shape

func _exit_tree() -> void:
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)

func caption(label:String,area:Rect2,px:int,color:=Ink.PAPER,style:=0,shadow:=false,align:=HORIZONTAL_ALIGNMENT_CENTER) -> void:
	if label.is_empty():
		return
	var font:=Ink.face(style)
	var key:=px*10+style
	if not font_cache.has(key):
		font_cache[key]=(font.get_ascent(px)-font.get_descent(px))*.5
	var origin:=Vector2(area.position.x,area.get_center().y+font_cache[key]).round()
	if shadow:
		draw_string_outline(font,origin,label,align,area.size.x,px,5,Color("122122",color.a*.77))
	draw_string(font,origin,label,align,area.size.x,px,color)

func left(label:String,area:Rect2,px:int,color:=Ink.PAPER,style:=0) -> void:
	caption(label,area,px,color,style,false,HORIZONTAL_ALIGNMENT_LEFT)

func card(area:Rect2,bg:=MATTE,border:=RIM) -> void:
	Ink.frame(self,area,bg,border,area.size.y>400.)
	spot("block",area)

func diamond(p:Vector2,radius:float,c:Color,fill:=true) -> void:
	var points:=PackedVector2Array([p+Vector2.UP*radius,p+Vector2.RIGHT*radius,p+Vector2.DOWN*radius,p+Vector2.LEFT*radius,p+Vector2.UP*radius])
	if fill:
		draw_colored_polygon(points.slice(0,4),c)
	else:
		draw_polyline(points,c,1.7,true)

func button(key:String,label:String,r:Rect2,hint:="",red:=false,disabled:=false,px:=18,shortcut:="",chosen:=false) -> void:
	var over:=r.has_point(orders.cursor) and not disabled
	var held:=over and orders.held_button==key
	var face:=RED if red else Color("245553")
	var edge:=Ink.BRASS if red else Color("59877c")
	var tone:=Ink.MILK if red or over else Ink.PAPER
	var key_tone:=Ink.PAPER if red else Ink.GOLD
	if disabled:
		face=Color("1d3233")
		edge=Color("415652")
		tone=Color("96a79c")
		key_tone=tone
	elif chosen:
		face=Color("d3af72")
		edge=Ink.PAPER
		tone=Ink.DARK
		key_tone=Ink.INK
	if over:
		edge=Ink.GOLD
		face=face.darkened(.19) if held else face.lightened(.16)
	Ink.wash(self,r,face.lightened(.018 if disabled else .07),face.darkened(.11))
	Ink.outline(self,r,edge,4.,1.55 if over else 1.)
	var content:=r
	if held:
		content.position.y+=1.
	if shortcut!="":
		var key_width:=24.+maxi(0,shortcut.length()-1)*8.
		var key_box:=Rect2(content.position.x+9,content.get_center().y-12.,key_width,24)
		Ink.keycap(self,key_box,shortcut,key_tone,16 if compact else 15,Color("f9e4ae82") if chosen and not disabled else Color("071c2152"))
		content.position.x+=key_width+10.
		content.size.x-=key_width+17.
	caption(label,content,px,tone)
	spot("block" if disabled else key,r,hint)

func _meter(r:Rect2,amount:float,color:Color) -> void:
	var fraction:=clampf(amount,0.,1.)
	draw_rect(r,Color("475e5b"))
	if fraction<=0.:
		return
	draw_rect(Rect2(r.position,Vector2(r.size.x*fraction,r.size.y)),color)
	var end:=Vector2(r.position.x+r.size.x*fraction,r.get_center().y)
	draw_line(end-Vector2(0,r.size.y*.5),end+Vector2(0,r.size.y*.5),Color("fff0c4de"),1.4,true)

func _mission() -> void:
	var m:=b.mission
	mission_rect=Rect2(22,20,466,113)
	card(mission_rect)
	if b.benchmark:
		left("梁山演兵  ·  %d 人"%b.benchmark,Rect2(40,31,416,42),26,Ink.GOLD)
		left("交锋 %d     命中 %d     补位 %d"%[b.last_fighting,b.damage_events,b.replenished],Rect2(41,79,420,36),18,PALE,2)
		return
	Ink.wash(self,Rect2(38,36,32,78),RED.lightened(.06),RED,3.)
	Ink.outline(self,Rect2(41,39,26,72),Color("daab74"),2.)
	var name_tag:String=Mission.STAGES[m.stage]
	for i in 2:
		caption(name_tag[i],Rect2(39,43+i*31,30,32),22,Ink.PAPER,1)
	left("风 火 梁 山 泊",Rect2(84,27,218,26),17,Ink.GOLD,0)
	for k in 5:
		var p:=Vector2(330+k*31,39)
		if k:
			draw_line(p-Vector2(22,0),p-Vector2(9,0),RIM if k<=m.stage else Color("56766d"),1.3,true)
		diamond(p,4.5,Ink.GOLD if k<=m.stage else Color("88a196"),k<=m.stage)
		if k==m.stage:
			diamond(p,8.5,Ink.GOLD,false)
	var task_area:=Rect2(36,30,267,88)
	var home_over:bool=task_area.has_point(orders.cursor) and not host.menu
	left(Mission.OBJECTIVES[m.stage],Rect2(83,49,229,42),25,Ink.GOLD if home_over else Ink.MILK)
	spot("home",task_area,"Tab  查看任务地点")
	var text:=m.label(b)
	if m.requested and m.channel_start<0 and m.stage!=Mission.Stage.APPROACH:
		text="前往途中"
	var unavailable:=m.channel_start>=0 or m.ended()
	var hint:="请等待当前行动完成" if m.channel_start>=0 else "E  下令任务部队前进或举火"
	button("primary",text,Rect2(315,54,154,39),hint,true,unavailable,19,"E")
	left(m.hint(b),Rect2(83,94,394,27),18 if compact else 17,PALE,2)
	if m.channel_start>=0:
		_meter(Rect2(34,125,442,3),m.progress(b.tick),Ink.GOLD)

func _resources() -> void:
	var x:=size.x-483
	card(Rect2(x,20,461,59))
	reserved=b.population(true)
	for i in 3:
		var dx:=x+32.+103.*i
		var tint:Color=[Color("f0c97e"),Color("b6d496"),Color("85cebf")][i]
		draw_circle(Vector2(dx,49.),14.,Color(tint,.15),true,-1.,true)
		draw_arc(Vector2(dx,49.),14.,0.,TAU,34,Color(tint,.8),1.1,true)
		caption(["金","木","兵"][i],Rect2(dx-12.,35.,24,27),17,tint,0)
		left([str(b.gold),str(b.wood),"%d/%d"%[reserved,State.CAP]][i],Rect2(dx+21.,32,77,34),19,Ink.PAPER,2)
	spot("block",Rect2(x+7,26,309,48),"忠义堂每 12 秒补给 16 金、9 木，兵数包含招募队列")
	var secs:=floori(b.tick/30.)
	draw_line(Vector2(x+319,34),Vector2(x+319,65),MUTED)
	button("pause","%02d:%02d"%[floori(secs/60.),secs%60],Rect2(x+331,32,68,35),"空格  暂停或继续",false,false,17,"",host.paused)
	button("menu","令",Rect2(x+407,32,40,35),"Esc  菜单与操作",true,false,19)

func _roster() -> void:
	for i in Unit.HEROES.size():
		var u:=b.get_kind(Unit.HEROES[i])
		var selected:=u.uid in b.selected_ids
		if u.embarked:
			var vessel:=b.get_kind("fireboat" if b.mission.stage==Mission.Stage.APPROACH else "escort2")
			selected=vessel.uid in b.selected_ids
		var rect:=Rect2(22,155+i*83,76,76)
		var key:="hero"+str(i)
		var over:=rect.has_point(orders.cursor) and u.hp>0.
		var edge:=Ink.MILK if over else (Ink.GOLD if selected else Color("7a9079"))
		var tone:=Color("614535") if selected else MATTE
		card(rect,tone.lightened(.12) if over else tone,edge)
		Ink.portrait(self,faces[u.kind],Rect2(rect.position+Vector2(5,3),Vector2(66,66)),selected,u.hp>0.)
		_meter(Rect2(rect.position+Vector2(5,68),Vector2(66,5)),u.hp/u.max_hp,VERDIGRIS)
		if selected:
			var p:=rect.get_center()+Vector2(42,0)
			diamond(p,7.,Ink.GOLD)
			diamond(p,3.,RED)
		if u.embarked or not u.active():
			var ribbon:=Rect2(rect.position+Vector2(2,42),Vector2(72,25))
			draw_rect(ribbon,Color("162b2ddb"))
			caption("在船" if u.embarked else "阵亡",ribbon,15,Ink.PAPER,2)
		if u.uid in b.groups.get(i+1,[]):
			var badge:=Rect2(rect.position-Vector2(1,1),Vector2(22,24))
			Ink.keycap(self,badge,str(i+1),Ink.MILK if selected else Ink.PAPER,16,RED if selected else MATTE)
		spot(key if u.hp>0. else "block",rect,"%s   %d / %d   追随主将"%[u.title,ceili(u.hp),u.max_hp] if u.hp>0. else u.title+"已阵亡")

func _unit() -> void:
	var u:=orders.lead()
	var x:=roundf(size.x*.5-499.)
	var y:=size.y-146.
	var r:=Rect2(x,y,594.,124.)
	card(r)
	if not u:
		left("点选主将，或拖动鼠标框选部队",Rect2(x+24,y+17,550,40),23,Ink.GOLD)
		left("右键行军或迎敌    ·    Ctrl + 数字编队    ·    F1 军令",Rect2(x+24,y+65,551,31),17,PALE,2)
		return
	var portrait:=Rect2(x+13,y+12,100,100)
	var over:=portrait.has_point(orders.cursor)
	Ink.wash(self,portrait,Color("43655f") if u.side==0 else RED,Ink.DARK,3.)
	Ink.portrait(self,faces[u.kind],portrait.grow(-2),u.hero)
	Ink.outline(self,portrait,Ink.MILK if over else RIM,3.)
	spot("focus",portrait,"C  镜头跟随")
	var many:=b.selected_ids.size()>1
	var name_tag:=u.title
	if many:
		name_tag+="  等 %d 名"%b.selected_ids.size()
	var tone:=Ink.GOLD if u.side==0 else Color("ff8e62")
	left(name_tag,Rect2(x+130,y+8,284,35),24 if name_tag.length()<9 else 19,tone)
	var readout:="%d / %d"%[ceili(u.hp),u.max_hp]
	_meter(Rect2(x+132,y+48,159,6),u.hp/u.max_hp,VERDIGRIS if not u.side else Color("fa6d40"))
	left(readout,Rect2(x+302,y+36,113,30),16,Ink.MILK,2)
	var state:String=b.mission.label(b) if u.channel_end>b.tick else JOBS.get(u.order,"")
	var stats:="攻 %d    防 %d    击败 %d   ·   %s"%[u.power,u.armor,u.kills,state]
	if u.building:
		stats="营寨 · "+("每十二秒征收金木" if u.kind=="hall" else "招募朴刀手")
	left(stats,Rect2(x+132,y+58,281,27),17 if compact else 16,PALE,2)
	var bonus:="阵法加持  ·  行速提升 15%" if u.boost>1. else ("按住 Shift 追加路径" if not u.side else "红旗为官军")
	if u.next_orders.size():
		bonus="排队命令  × %d"%u.next_orders.size()
	if u.ship and u.kind=="fireboat" and not b.available(u):
		bonus="刘唐登船后可举火"
	left(bonus,Rect2(x+132,y+85,281,25),17 if compact else 16,Ink.GOLD if u.boost>1. else MUTED,2)
	if u.hero:
		var list:Array=Unit.SKILLS[u.kind]
		for i in list.size():
			var cd:=maxf(0.,(float(u.cds[i])-b.tick)/Unit.TICK_RATE)
			var label:=str(list[i][0])
			if cd>0.:
				label+=" %d秒"%ceili(cd)
			var active:=orders.targeting=="skill" and orders.skill_id==i and orders.caster_id==u.uid
			var box:=Rect2(x+418,y+14+i*51,160,45)
			var busy:=u.channel_end>b.tick or u.stun_until>b.tick or u.skill_until>b.tick
			var hint:="%s，冷却 %d 秒"%[HINTS[u.kind][i],list[i][1]]
			if busy and cd<=0.:
				hint="主将正在行动，暂不能施展"
			button(["q","f"][i],label,box,hint,false,cd>0. or busy,16 if cd>0. else 19,["Q","F"][i],active)
			if cd>0.:
				_meter(Rect2(box.position+Vector2(4,41),Vector2(152,3)),1.-cd/float(list[i][1]),Ink.GOLD)
		if list.size()==1:
			button("focus","跟随",Rect2(x+418,y+65,160,45),"镜头跟随领队",false,false,18,"C",host.cam.following==u.uid)
	elif u.side==0:
		button("focus","跟随",Rect2(x+418,y+14,160,45),"镜头跟随领队",false,false,18,"C",host.cam.following==u.uid)
		button("watch","警戒",Rect2(x+418,y+65,160,45),"在附近主动迎敌",false,u.building or not b.available(u),18,"R",u.order=="watch")
	else:
		caption("官 军",Rect2(x+414,y+28,156,66),30,Color("fa957a"),1)

func _recruit(key:String,label:String,rect:Rect2,shortcut:String) -> void:
	var cost:Array=Unit.COST[key]
	var people:int=Unit.UNITS[key][9]
	var hint:="%d 金  ·  %d 木  ·  %d 秒  ·  %d 人"%[cost[0],cost[1],cost[2],people]
	var reason:=""
	if b.benchmark or b.mission.ended():
		reason="当前无法招募"
	elif key=="guard" and not b.get_kind("barracks").active():
		reason="步军营已失"
	elif b.gold<cost[0] or b.wood<cost[1]:
		reason="金木不足"
	elif b.mission.stage<=Mission.Stage.BOARD and b.wood-cost[1]<60:
		reason="码头须预留 60 木"
	elif reserved+people>State.CAP:
		reason="兵额已满"
	elif b.recruits.size()>=6:
		reason="队列已满"
	if reason!="":
		hint=reason+"    |    "+hint
	button(key,label,rect,hint,false,reason!="",19,shortcut)

func _commands() -> void:
	var x:=size.x-635.
	var y:=size.y-146.
	var area:=Rect2(x,y,613,124)
	card(area)
	var available:=false
	var holding:=true
	for id in b.selected_ids:
		var u:=b.get_unit(id)
		if b.available(u) and not u.building and not u.locked:
			available=true
			holding=holding and u.order=="hold" and u.channel_end<=b.tick
	var empty:="请先选中可行军的部队"
	button("engage","攻进",Rect2(x+15,y+14,114,44),"点选地面，行进途中主动迎敌" if available else empty,false,not available,19,"G",orders.targeting=="engage")
	button("hold","坚守",Rect2(x+137,y+14,114,44),"就地停步，攻击范围内的目标" if available else empty,false,not available,19,"X",holding and orders.targeting=="")
	button("form",Formation.NAMES[b.formation],Rect2(x+259,y+14,114,44),"切换方阵、横列、雁行、纵队。右键拖动指定朝向",false,false,19,"T")
	left("招  募",Rect2(x+19,y+70,64,30),18,Ink.GOLD)
	_recruit("guard","朴刀手",Rect2(x+88,y+65,135,44),"B")
	_recruit("warship","战船",Rect2(x+231,y+65,143,44),"N")
	draw_line(Vector2(x+389,y+16),Vector2(x+389,y+107),Color("506a62"))
	if b.recruits.is_empty():
		caption("左键点选    右键下令",Rect2(x+397,y+15,205,30),16,PALE,2)
		caption("滚轮运镜",Rect2(x+397,y+46,205,30),16,PALE,2)
		var hot:=Rect2(x+397,y+78,205,29)
		caption("F1    查看军令",hot,17,Ink.MILK if hot.has_point(orders.cursor) else Ink.GOLD,2)
		spot("menu",hot)
	else:
		var q:Dictionary=b.recruits[0]
		left("招募  ·  %s   %d秒"%[Unit.UNITS[q.kind][0],ceili(q.left/30.)],Rect2(x+403,y+15,199,31),17,Ink.GOLD,2)
		_meter(Rect2(x+403,y+54,188,4),1.-q.left/float(q.total),Ink.GOLD)
		for i in b.recruits.size():
			var rec:Dictionary=b.recruits[i]
			button("cancel"+str(i),"兵" if rec.kind=="guard" else "船",Rect2(x+402+32*i,y+72,29,31),"取消招募"+Unit.UNITS[rec.kind][0]+"并返还金木",false,false,16)

func _notice() -> void:
	notice_rect=Rect2()
	channel_rect=Rect2()
	if host.menu:
		return
	var msg:=""
	if orders.targeting=="skill":
		msg=Unit.SKILLS[b.get_unit(orders.caster_id).kind][orders.skill_id][0]+"    ·    左键施展     右键取消"
	elif orders.targeting=="engage":
		msg="攻进    ·    左键指定目标     右键取消"
	elif b.note_until>b.tick and not b.mission.ended():
		msg=b.last_note
	# 任务读条贴近操作栏，消息在它上方单独占一行。提示不拦截战场手势。
	var bottom:=size.y-164.
	if b.mission.channel_start>=0:
		var m:=b.mission
		var progress:=m.progress(b.tick)
		channel_rect=Rect2(size.x*.5-156,bottom-51.,312,51)
		Ink.wash(self,channel_rect,Color("183e3fe8"),Color("0d2023fa"),6.)
		Ink.outline(self,channel_rect,RIM,6.)
		var label:="%s     %.1f 秒"%[m.label(b),(1.-progress)*m.channel_ticks/Unit.TICK_RATE]
		caption(label,channel_rect.grow_individual(0,0,0,-7),20,Ink.MILK)
		_meter(Rect2(channel_rect.position+Vector2(12,41),Vector2(288,4)),progress,Ink.GOLD)
		bottom=channel_rect.position.y-8.
	if msg!="" and not host.shot_actor:
		var px:=20 if compact else 18
		var w:=maxf(310.,Ink.face(2).get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x+76.)
		notice_rect=Rect2((size.x-w)*.5,bottom-42.,w,42)
		Ink.wash(self,notice_rect,Color("163333ed"),Color("10272bec"),7.)
		for d in [-1,1]:
			diamond(notice_rect.get_center()+Vector2(d*(w*.5-17.),0),4.,Ink.GOLD)
		caption(msg,notice_rect,px,Ink.PAPER,2)
	if host.paused:
		button("pause","暂停中   ·   空格继续",Rect2(size.x*.5-128,25,256,44),"暂停时仍可下令",true)

func _hint() -> void:
	hint_rect=Rect2()
	if hover_hint=="" or orders.pressing or orders.drag_on_map:
		return
	var px:=19 if compact else 17
	var length:=Ink.face(2).get_string_size(hover_hint,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x+34.
	var p:=orders.cursor+Vector2(14,-49)
	if p.y<10.:
		p.y=orders.cursor.y+31.
	p.x=clampf(p.x,15.,size.x-length-15.)
	hint_rect=Rect2(p,Vector2(length,38))
	for area:Rect2 in [channel_rect,notice_rect]:
		if area.has_area() and hint_rect.intersects(area.grow(7.)):
			hint_rect.position.y=area.position.y-46.
	Ink.wash(self,hint_rect,Color("1e3b3dfe"),Color("10282afe"))
	Ink.outline(self,hint_rect,RIM)
	caption(hover_hint,hint_rect,px,Ink.MILK,2)

func _menu() -> void:
	draw_rect(get_rect(),Color("06181bb5"))
	spots.clear()
	hover_hint=""
	spot("block",get_rect())
	var ended:=b.mission.ended()
	var won:=b.mission.stage==Mission.Stage.WON
	var box:=Rect2((size-Vector2(830,623))*.5,Vector2(830,623))
	var x:=box.position.x
	var y:=box.position.y
	card(box,Color("10292bfe"))
	var title:="水 泊 军 令"
	if ended:
		title="风 起 梁 山 泊" if won else "梁 山 失 守"
	draw_texture_rect(sign,Rect2(x+42,y+36,52,52),false)
	left(title,Rect2(x+108,y+31,442,60),38,Ink.GOLD,1)
	if ended:
		Ink.hills(self,Rect2(x+482,y+19,297,105),Color("d2ba8482"),Color("c2784970"))
		left(b.mission.reason,Rect2(x+45,y+98,739,44),24,Ink.MILK)
		Ink.rule(self,Vector2(x+43,y+160),744.,Color(RIM,.69))
		var stats:=[["战斗用时","%.1f 秒"%(b.tick/30.)],["击败官军",str(b.total_kills)],["举火波及","%d 艘"%b.mission.first_burns],["风势蔓延","%d 艘"%b.mission.next_burns]]
		for k in 4:
			var px:=x+44+k*188
			if k:
				draw_line(Vector2(px-4,y+189),Vector2(px-4,y+258),Color(RIM,.46),1.2,true)
			caption(stats[k][0],Rect2(px,y+178,179,36),18,PALE,2)
			caption(stats[k][1],Rect2(px,y+215,179,49),31,Ink.GOLD)
		Ink.rule(self,Vector2(x+43,y+282),744.,Color(RIM,.69))
		for i in 3:
			var u:=b.get_kind(Unit.HEROES[i])
			var px:=x+45+251*i
			Ink.portrait(self,faces[u.kind],Rect2(px,y+317,92,92),true,u.hp>0.)
			left(u.title,Rect2(px+105,y+324,123,34),23,Ink.GOLD)
			left("击败  %d"%u.kills,Rect2(px+105,y+363,120,34),18,PALE,2)
		var ending:="此役告捷" if won else "守住忠义堂，刘唐与接应船须平安归港。"
		caption(ending,Rect2(x+33,y+438,760,42),25 if won else 19,Ink.GOLD if won else Ink.PAPER,1 if won else 2)
	else:
		button("menu","返回战场",Rect2(x+575,y+38,209,48),"",true,false,20,"Esc")
		Ink.rule(self,Vector2(x+43,y+99),744.,Color(RIM,.69))
		var lines:=[
			["E","执行任务，靠近官船后再举火"],["Tab  /  C","查看目标  /  跟随部队"],
			["左键","点选、框选，双击同类"],["右键","移动、攻击，拖动定队形朝向"],
			["Shift","加选或追加命令，显示生命"],["Ctrl + 数字","记录编队，双按数字定位"],
			["Q  /  F","主将技能，右键取消指定"],["G / X / R","攻进  /  坚守  /  警戒"],
			["WASD","平移镜头"],["滚轮","调整镜头远近"],
			["P / Home","自由观察  /  复位"],["空格  /  H","暂停指挥  /  隐藏界面"]]
		for i in lines.size():
			var px:=x+46+381*(i%2)
			var py:=y+114+floori(i/2.)*41
			var key_box:=Rect2(px,py,100,30)
			Ink.keycap(self,key_box,lines[i][0],Ink.GOLD,16,Color("041c1e55"))
			left(lines[i][1],Rect2(px+112,py,259,30),18 if compact else 17,Ink.PAPER,2)
		Ink.rule(self,Vector2(x+43,y+366),744.,Color(RIM,.69))
		var options:=[["quality","画质  ·  "+["流畅","均衡","精细"][host.quality]],["cinema","祭风近景  "+("开" if host.cinema else "关")],
			["mute","声音  "+("关" if host.muted else "开")],["edge","边缘移屏  "+("开" if host.cam.edge_pan else "关")]]
		for i in 4:
			button(options[i][0],options[i][1],Rect2(x+43+188*i,y+393,174,44),"",false,false,17)
		button("save","保存进度",Rect2(x+43,y+455,174,44),"保留上一份备份",false,b.benchmark>0,18,"F5")
		if host.menu_note!="":
			left(host.menu_note,Rect2(x+244,y+454,540,48),17,Ink.GOLD,2)
		else:
			left("T  换阵      B  招募步军      N  建造战船      L  任务镜头",Rect2(x+238,y+454,546,48),17,PALE,2)
	Ink.rule(self,Vector2(x+43,y+514),744.,Color(RIM,.69))
	var positions:=[["restart","重新挑战"],["load","读取进度"],["gallery","人物志"],["exit","退出游戏"]]
	for i in 4:
		var unavailable:=i==1 and not Archive.exists()
		button(positions[i][0],positions[i][1],Rect2(x+43+188*i,y+532,174,53),"尚无战役进度" if unavailable else "",ended and i==0,unavailable,19,"F9" if i==1 else "")

func _draw() -> void:
	if not host or not b:
		return
	compact=get_window().size.x<=1120
	spots.clear()
	hover_hint=""
	var casting:bool=host.shot_actor and host.shot_t>.15 and not host.paused
	markers.draw()
	if not casting:
		_mission()
		_resources()
		if not b.benchmark:
			_roster()
		mini.draw(Rect2(28.,size.y-225.,197.,197.),not b.benchmark and not b.mission.ended())
		_unit()
		_commands()
	_notice()
	if host.menu:
		_menu()
	_hint()
