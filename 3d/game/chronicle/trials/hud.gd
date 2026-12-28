extends Control
## 画布只消费战场状态。按钮始终复用，冷却变化时保留按下的目标。
const Ink=preload("res://ui/ink.gd")
const Story=preload("res://chronicle/trials/voyage.gd")
const Vignette=preload("res://chronicle/trials/vignette.gd")
const RuneMark=preload("res://chronicle/trials/rune_mark.gd")
const DARK:=Color("0d2728")
const TINT:=Color("b8d5c8")
const JADE:=Color("91e2bc")
const GOLD:=Color("f0cd8a")
const IVORY:=Color("fff2d6")
const TOUCH=preload("res://scripts/touch_shell.gd")
const GUARDS=preload("res://chronicle/trials/expedition_boss.gd").GUARDS
var host
var folio:=preload("res://chronicle/trials/folio.gd").new()
var loadout:=preload("res://chronicle/trials/loadout.gd").new()
var profile:=""
var status:=""
var goal:=""
var title:=""
var detail:=""
var commands:Array=[]
var buttons:Array[Button]=[]
var popup:=Control.new()
var dialog:Dictionary={}
var hint:=""
var hint_until:=0
var hint_floor:=0
var hint_live:=false
var pause_button:Button
var _fps_label:=preload("res://chronicle/defense/notification_ink.gd").Meter.new()
var pursue_button:Button
var _pursued:={}
var desktop:=true

const Tally=preload("res://chronicle/interface/tally90.gd")
const DesktopInk=preload("res://chronicle/interface/desktop_skin.gd")
const Book=preload("res://chronicle/trials/roster.gd")
const Room=preload("res://chronicle/trials/rooms.gd")
const Buffs=preload("res://chronicle/trials/buffs.gd")
var touch_ui:bool:
	get:return not desktop
var buffs:=Buffs.new()
var collection:=Buffs.new()
var _ledger:Button
var _tip_owner
var _effect_tip:={}
const MAP_RECT:=Rect2(10,759,250,132)
const PANEL_TOP:=748.
const TOP:=54.
var minimap:=Control.new()
var portraits:Array[Button]=[]
var _band:=Tally.band()
var _hover:=-1
var _hover_at:=0
var _dragging:=false
var _held:=-1
var _inspected:=-1
var battlefield:=Rect2(0,0,1600,900)
var label_boxes:Array[Rect2]=[]
var _top_left:=Vector2.ZERO
var _top_right:=Vector2.ZERO
var _foot:=0.
var _deck:=Rect2(271,749,881,148)
var _tools:=Rect2(1159,749,437,148)

func setup(stage)->void:
	host=stage
	desktop=not TOUCH.enabled()
	size=Vector2(1600,900)
	mouse_filter=MOUSE_FILTER_IGNORE
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	auto_translate_mode=Node.AUTO_TRANSLATE_MODE_DISABLED
	pause_button=Ink.button(self,"暂停与设置",Rect2(1477,6,116,46),host.pause_run,17)
	if desktop:pause_button.tooltip_text="暂停与系统设置   Esc"
	Tally.tile(pause_button)
	pause_button.name="Pause"
	_fps_label.z_index=250
	_fps_label.grow_horizontal=Control.GROW_DIRECTION_BEGIN
	add_child(_fps_label)
	pause_button.visibility_changed.connect(_position_fps)
	pursue_button=Ink.jade_button(self,"追击",Rect2(92,60,72,42),_pursue,18,true)
	pursue_button.name="Pursue"
	pursue_button.hide()
	pursue_button.button_down.connect(func():_pursued=host.run.run.army.priority())
	if desktop:pursue_button.tooltip_text="点名追击当前先锋或令官"
	minimap.name="Minimap"
	minimap.mouse_filter=MOUSE_FILTER_STOP
	minimap.mouse_default_cursor_shape=CURSOR_CROSS
	minimap.clip_contents=true
	Ink.at(minimap,MAP_RECT)
	add_child(minimap)
	minimap.gui_input.connect(_map_input)
	minimap.draw.connect(_map_draw)
	if desktop:minimap.tooltip_text="左键移镜 · 右键行军"
	for i in host.heroes.size():
		var face:=Ink.button(self,"",Rect2(8,56+i*80,72,72),_select.bind(i))
		face.name="Hero"+str(i)
		Tally.portrait(face)
		face.draw.connect(_hero_draw.bind(face,i))
		face.mouse_entered.connect(face.queue_redraw)
		face.mouse_exited.connect(face.queue_redraw)
		portraits.append(face)
	for i in 8:
		var area:=Rect2(686.+i*115.,758,112,130)
		if i>=4:area=Rect2(1168+(i%2)*211,805+44*((i-4)/2),207,41)
		var btn:=Ink.button(self,"",area,_issue.bind(i))
		btn.name="Command"+str(i)
		btn.draw.connect(_draw_command.bind(btn,i))
		btn.mouse_entered.connect(_focus_command.bind(i,true))
		btn.mouse_exited.connect(_focus_command.bind(i,false))
		if not desktop and i<4:btn.gui_input.connect(_inspect.bind(i))
		btn.hide()
		buttons.append(btn)
	loadout.setup(self)
	collection.collection=true
	add_child(buffs)
	add_child(collection)
	collection.name="ChosenRunes"
	_ledger=Ink.button(self,"",Rect2(0,0,53,46),_open_ledger)
	_ledger.name="OpenRunes"
	_ledger.mouse_entered.connect(collection.queue_redraw)
	_ledger.mouse_exited.connect(collection.queue_redraw)
	if desktop:_ledger.tooltip_text="查看本局符文、招式和行装"
	_ledger.hide()
	add_child(popup)
	popup.name="Choices"
	popup.mouse_filter=MOUSE_FILTER_STOP
	popup.size=size
	popup.draw.connect(_shade)
	popup.hide()
	get_viewport().size_changed.connect(_layout_field,CONNECT_DEFERRED)
	_layout_field.call_deferred()

# 弹窗沿用居中的 1600×900 设计稿。战斗栏随实际安全区贴边，
# 不重设 HUD 原点，以免破坏世界投影、瞄准和地图输入的坐标换算。
func _layout_field()->void:
	if not is_inside_tree():return
	var pad:=TOUCH.safe(get_viewport())
	var first:=((Vector2(pad.x,pad.y)-position)/scale).round()
	var last:=((get_viewport_rect().size-Vector2(pad.z,pad.w)-position)/scale).round()
	battlefield=Rect2(first,last-first)
	_top_left=first
	_top_right=Vector2(last.x-size.x,first.y)
	_foot=last.y-size.y
	pause_button.position=Vector2(1477,6)+_top_right
	_position_fps()
	pursue_button.position=Vector2(92,60)+first
	minimap.position=MAP_RECT.position+Vector2(first.x,_foot)
	for i in portraits.size():portraits[i].position=Vector2(8,56+i*80)+first
	_deck.position.y=749.+_foot
	_tools.position=Vector2(1159.+_top_right.x,749.+_foot)
	for i in buttons.size():
		buttons[i].position=Vector2(686.+i*115.,758.+_foot) if i<4 else _tools.position+Vector2(9+(i%2)*211,56+44*((i-4)/2))
	loadout.place(_tools.position)
	queue_redraw()

func _position_fps()->void:
	# 战场中给暂停按钮、守将血条留出位置。弹层出现时仍贴安全区右上角。
	_fps_label.size=_fps_label.get_combined_minimum_size().max(Vector2(93,32))
	_fps_label.position=_top_right+Vector2(size.x-10.-_fps_label.size.x,59. if pause_button.visible else 10.)

func _status_rect()->Rect2:
	var w:=clampf(Ink.face(2).get_string_size(status,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x+54.,300.,770.)
	return Rect2(800.-w*.5,8.+_top_left.y,w,44)

func _notice()->Rect2:
	var sim=host.run.run
	if sim.phase==sim.Phase.READY and host.run.aim==host.run.FREE:
		# 借用未开战的读条位置，给两翼的兵和点选留出空间。任务条长时向右让位。
		var line:String=Story.OPEN[sim.floor_no-1]
		var width:=ceilf(Ink.face(0).get_string_size(line,HORIZONTAL_ALIGNMENT_CENTER,-1,23).x)+78.
		var left:=maxf(800.-roundf(width*.5),_objective().end.x+14.)
		var right:float=_fps_label.position.x-8. if _fps_label.visible else battlefield.end.x-10.
		if not _show_cast() and left+width<right:
			return Rect2(left,59.+_top_left.y,width,44.)
		return Rect2(800.-roundf(width*.5),111.+_top_left.y,width,46.)
	if sim.boss and not sim.boss.warnings.is_empty():return Rect2()
	if hint!="" and hint_floor==sim.floor_no and (sim.elapsed if hint_live else Time.get_ticks_msec())<hint_until:
		var w:=minf(1220.,Ink.face(2).get_string_size(hint,HORIZONTAL_ALIGNMENT_CENTER,-1,22).x+54.)
		return Rect2(800.-w*.5,111.+_top_left.y,w,47)
	return Rect2()

func _tip_area()->Rect2:
	if host.run.aim!=host.run.FREE or _hover<0 or _hover>=mini(4,commands.size()):return Rect2()
	if Time.get_ticks_msec()-_hover_at<180 or _meta(commands[_hover]).is_empty():return Rect2()
	var button:=buttons[_hover]
	var content:=str(_meta(commands[_hover]).detail)
	if button.get_meta("tip_text","")!=content or not button.has_meta("tip_lines"):
		button.set_meta("tip_text",content)
		button.set_meta("tip_lines",_paragraph(content,Vector2(448,270),18))
	var copy:Dictionary=button.get_meta("tip_lines")
	var amount:=maxf(48.,copy.step*copy.lines.size())
	return Rect2(button.get_rect().get_center().x-240.,658.+_foot-amount,480.,84.+amount)

func _blocked_labels()->Array[Rect2]:
	var boxes:Array[Rect2]=[Rect2(_top_left+Vector2(8,6),Vector2(285,42)),_status_rect(),_objective(),
		Rect2(_top_right+Vector2(1200,4),Vector2(268,49)),pause_button.get_rect(),
		minimap.get_rect().grow(5),_deck,_tools]
	if _fps_label.visible:boxes.append(_fps_label.get_rect())
	if _show_cast():boxes.append(cast_bar())
	for face in portraits:boxes.append(face.get_rect())
	if buffs.visible:boxes.append(buffs.get_rect())
	if collection.visible:boxes.append(collection.get_rect().grow_individual(56.,2.,3.,2.))
	if _effect_tip:boxes.append(_effect_tip.rect)
	for extra in [_notice(),_tip_area()]:
		if extra.has_area():boxes.append(extra)
	return boxes

func blocks_field(at:Vector2)->bool:
	if not dialog.is_empty():return true
	for box in _blocked_labels():
		if box.has_point(at):return true
	return false

func _open_ledger()->void:
	host.run.open_book()

func _select(i:int)->void:
	if not host.stopped and not host._leaving:host.select_hero(i)

func _pursue()->void:
	if host.stopped or host._leaving or host.run.aim!=host.run.FREE:return
	var sim=host.run.run
	var target:Dictionary=sim.army.priority()
	if not target or target!=_pursued or not is_instance_valid(target.unit) or target.unit.hp<=0.:return
	host._steer=false
	host._tracking=true
	host.run.issue("lock",target)

func hover_reach()->float:
	if not Settings.show_range_rings or not desktop or host.run.aim!=host.run.FREE:return .0
	if _hover<0 or _hover>=mini(commands.size(),4):return .0
	var card:=_meta(commands[_hover])
	return float(card.get("reach",.0))*16. if not card.get("passive",false) else .0

func _focus_command(i:int,over:bool)->void:
	buttons[i].queue_redraw()
	if not desktop:return
	if over:
		buffs.dismiss()
		collection.dismiss()
		_hover=i
		_hover_at=Time.get_ticks_msec()
	elif _hover==i:_hover=-1

func _inspect(event:InputEvent,i:int)->void:
	if not event is InputEventScreenTouch and not (event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT):return
	if event.pressed:
		_held=i
		_inspected=-1
		_hover_at=Time.get_ticks_msec()
	elif _held==i:
		_held=-1
		_hover=-1

func bar(heading:String,description:String,rows:Array)->void:
	title=heading
	detail=description
	commands=rows
	var sim=host.run.run
	loadout.sync(sim.arts.gear)
	for i in portraits.size():
		var face:=portraits[i]
		var hero:Dictionary=sim.heroes[i]
		var state:=[hero.hp,hero.max_hp,hero.id==sim.leader.id,sim.growth.level]
		if state!=face.get_meta("hero",[]):
			face.set_meta("hero",state)
			face.queue_redraw()
	for i in buttons.size():
		var btn:=buttons[i]
		btn.visible=i<rows.size() and dialog.is_empty()
		if i>=rows.size():continue
		var row:Array=rows[i]
		btn.disabled=row.size()>2 and not row[2]
		var visual:=[row[0],btn.disabled,_active(row),_icon(row,4),_meta(row)]
		if visual!=btn.get_meta("last",[]):
			btn.set_meta("last",visual)
			btn.queue_redraw()

func _meta(row:Array)->Dictionary:
	return row[5] if row.size()>5 and row[5] is Dictionary else {}

func _issue(i:int)->void:
	if _inspected==i:return
	if not host.stopped and not host._leaving and i<commands.size() and not buttons[i].disabled:
		var act:Callable=commands[i][1]
		act.call()

func _active(row:Array)->bool:
	return row.size()>3 and row[3]

func _icon(row:Array,i:int)->String:
	return str(row[i]) if row.size()>i else ""

func _draw_command(btn:Button,i:int)->void:
	if i>=commands.size():return
	var row:Array=commands[i]
	var lines:=str(row[0]).split("\n")
	var caption:=lines[0]
	var sub:=lines[1] if lines.size()>1 else ""
	var over:=btn.is_hovered() and not btn.disabled
	var active:=_active(row)
	var meta:=_meta(row)
	if i>=4:
		var area:=Rect2(Vector2.ZERO,btn.size)
		var tone:=TINT if btn.disabled else IVORY
		Tally.keycap(btn,area,JADE,active,over,btn.button_pressed)
		var separator:=caption.rfind(" ")
		var key:=caption.left(separator) if separator>=0 else ""
		var title_x:=16.
		if desktop and not key.is_empty():
			var span:=clampf(UITheme.locale_font().get_string_size(key,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+12.,43.,62.)
			UITheme.cap(btn,Rect2(8,roundf(area.size.y*.5-13.),span,26),key,GOLD,15)
			title_x=span+12.
		var name_text:=caption.substr(separator+1)
		var width:=66. if i==5 else 49.
		Ink.type_in(btn,name_text,Rect2(title_x,0,width,area.size.y),_fit(name_text,width-1.,19,0),tone,0)
		var x:=title_x+width+3.
		var room:=area.size.x-x-7.
		Ink.type_in(btn,sub,Rect2(x,0,room,area.size.y),_fit(sub,room-2.,17),JADE if not btn.disabled else Color("91a3a0"),2)
		return
	var center:=Vector2(btn.size.x*.5,40)
	var passive:bool=meta.get("index",i)<0
	var rank:=int(meta.get("rank",1))
	var left:=float(meta.get("left",0))
	if left>0. and sub.ends_with("秒"):sub=str(meta.get("desc",""))
	var icon_id:=_icon(row,4)
	if icon_id=="guan_sheng_w" and rank>0:sub="蓄势" if left>0 else "水刀就绪"
	var icon:Texture2D=Art.lookup("skills",icon_id)
	if over or active:
		btn.draw_circle(center,39.,Color(GOLD if active else JADE,.23),true,-1.,true)
	btn.draw_circle(center,35.,Color("04191de0"),true,-1.,true)
	if icon:
		UITheme.disk(btn,icon,Rect2(center-Vector2(32,32),Vector2(64,64)))
	Tally.rim(btn,center,36.,active or over or passive)
	if active or over:btn.draw_arc(center,34.,0.,TAU,60,GOLD if active else JADE,1.4,true)
	if rank==0:
		btn.draw_circle(center,32.,Color("041319a8"),true,-1.,true)
		btn.draw_arc(center+Vector2(0,-3),7.,PI,TAU,20,IVORY,2.4,true)
		btn.draw_rect(Rect2(center+Vector2(-10,-3),Vector2(20,15)),IVORY)
		btn.draw_circle(center+Vector2(0,3),2.3,Color("1b3234"),true,-1.,true)
		btn.draw_line(center+Vector2(0,4),center+Vector2(0,8),Color("1b3234"),2.)
	elif left>0. and (not passive or meta.id=="guan_sheng_w"):
		var remaining:=clampf(left/maxf(1.,float(meta.get("cd",0))),0.,1.)
		var arc:=1.5*PI-TAU*remaining
		btn.draw_circle(center,32.,Color("04131966"),true,-1.,true)
		btn.draw_arc(center,16.,arc,1.5*PI,48,Color("030a0fc2"),31.9,true)
		btn.draw_arc(center,32.,-.5*PI,arc,56,Color("aad8cf"),2.7,true)
		if Settings.show_cooldown:
			var value:=str(ceili(left/30.))
			var origin:=center+Vector2(-32,10)
			btn.draw_string_outline(UITheme.locale_font(),origin,value,HORIZONTAL_ALIGNMENT_CENTER,64,27,4,Color("061012df"))
			btn.draw_string(UITheme.locale_font(),origin,value,HORIZONTAL_ALIGNMENT_CENTER,64,27,IVORY)
	elif btn.disabled and not passive:
		btn.draw_circle(center,32.,Color("06101288"),true,-1.,true)
	btn.draw_rect(Rect2(center+Vector2(-18,26),Vector2(36,11)),Color("091711de"))
	for j in 3:Ink.diamond(btn,center+Vector2(11*(j-1),31),4.,GOLD if j<rank else Color("546463"))
	if passive:
		UITheme.cap(btn,Rect2(75,0,37,21),"被动",GOLD,13)
	elif desktop:
		var key:=str(meta.get("key",caption.get_slice(" ",0)))
		var span:=clampf(UITheme.locale_font().get_string_size(key,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+9.,26.,54.)
		UITheme.cap(btn,Rect2(109-span,0,span,23),key,IVORY,15)
	var move:=DesktopInk.short_skill(str(meta.get("name",caption)),5)
	Ink.type_in(btn,move,Rect2(0,76,112,27),_fit(move,102.,18,2),IVORY)
	Ink.type_in(btn,sub,Rect2(0,103,112,24),_fit(sub,104.,16),GOLD if active else TINT)

func _tip()->void:
	var bounds:=_tip_area()
	if not bounds.has_area():return
	var row:Array=commands[_hover]
	var meta:=_meta(row)
	var p:=bounds.position
	Tally.plate(self,bounds,true)
	var icon:=Art.lookup("skills",_icon(row,4))
	if icon:UITheme.disk(self,icon,Rect2(p+Vector2(14,9),Vector2(35,35)))
	Ink.type_in(self,meta.name,Rect2(p+Vector2(59,9),Vector2(236,35)),21,GOLD,0,HORIZONTAL_ALIGNMENT_LEFT)
	var grade:="%d 阶"%meta.rank+("　%d 级进阶"%meta.next if meta.next else "　已满阶")
	if meta.rank==0:grade="%d 级解锁　·　一阶预览"%meta.next
	Ink.type_in(self,grade,Rect2(p+Vector2(297,9),Vector2(166,35)),16,JADE,2,HORIZONTAL_ALIGNMENT_RIGHT)
	_print_lines(self,buttons[_hover].get_meta("tip_lines"),Rect2(p+Vector2(16,43),Vector2(448,bounds.size.y-84.)),IVORY,false)
	var base:="被动" if meta.index<0 else "冷却 %.1f 秒" % (meta.cd/30.)
	if meta.id=="guan_sheng_w":base="被动　冷却 %.1f 秒" % (meta.cd/30.)
	if meta.index>=0 and meta.reach>0:base+="　射程 %.1f 米" % meta.reach
	match meta.get("target",""):
		"point":base+="　指定位置"
		"enemy":base+="　指定单位" if meta.id=="hu_sanniang_r" else "　指定敌军"
		"self":base+="　即时施放"
	Ink.type_in(self,base,Rect2(p+Vector2(16,bounds.size.y-37.),Vector2(448,30)),16,JADE,2,HORIZONTAL_ALIGNMENT_LEFT)

func notify_player(message:String)->void:
	var sim=host.run.run
	hint=message
	hint_floor=sim.floor_no
	hint_live=sim.phase==sim.Phase.FIGHT
	# 开战前瞄准无效的反馈读界面时钟。战报持续 54 个战斗步，查阅或暂停不计时。
	hint_until=sim.elapsed+54 if hint_live else Time.get_ticks_msec()+1800

func _process(delta:float)->void:
	pursue_button.visible=host and host.started and not host._leaving and not host.stopped and dialog.is_empty() and host.run.aim==host.run.FREE and host.run.run.phase==host.run.run.Phase.FIGHT and not host.run.run.army.priority().is_empty()
	if host and host.started and not host._leaving and dialog.is_empty() and not host.stopped:
		var actor=host.run.run.leader.get("unit")
		if not is_instance_valid(actor):actor=null
		# 普攻命中晚于本步指令栏采样。绘制前只读实际槽钟，让刀光和被动暗面同帧出现。
		if actor and actor.key=="guan_sheng" and commands.size()>1 and _icon(commands[1],4)=="guan_sheng_w":
			var meta:=_meta(commands[1])
			var ticks:int=host.run.run.cooldown_ticks(actor,1)
			if meta.left!=ticks:
				meta.left=ticks
				buttons[1].queue_redraw()
		buffs.sync(actor,delta)
		collection.sync(actor,delta)
		_ledger.visible=collection.visible
		if _ledger.visible:
			_ledger.position=collection.position-Vector2(53.,0.)
			_ledger.size=Vector2(53.,collection.size.y)
	if _held>=0 and Time.get_ticks_msec()-_hover_at>=420:
		_inspected=_held
		_hover=_held
	queue_redraw()

func hide_skill_tip(owner)->void:
	if owner==_tip_owner:
		_tip_owner=null
		_effect_tip={}

func show_skill_tip(owner,anchor:Rect2,heading:String,body:String,foot:String,tint:Color,icon:Texture2D)->void:
	_hover=-1
	_tip_owner=owner
	var copy:=_paragraph(body,Vector2(424,246),19)
	var height:=maxf(35.,copy.step*copy.lines.size())+76.
	# 计时环和触屏点击都用状态条局部坐标，弹窗由设计画布承接。
	var center:float=anchor.get_center().x-owner.global_position.x+owner.position.x
	var left:=clampf(center-229.,battlefield.position.x+10.,battlefield.end.x-468.)
	var top:float=minf(owner.position.y,_deck.position.y-94.)-height-7.
	var box:=Rect2(left,top,458.,height)
	var note:="本局符印" if owner==collection else foot
	_effect_tip={"rect":box,"title":heading,"copy":copy,"foot":note,"tint":tint,"icon":icon}

func _draw_effect_tip()->void:
	if _effect_tip.is_empty():return
	var tip:=_effect_tip
	var bounds:Rect2=tip.rect
	var p:=bounds.position
	Tally.plate(self,bounds,true)
	if tip.has("gear"):loadout.Icons.icon(self,tip.gear,Rect2(p+Vector2(13,6),Vector2(46,46)))
	elif tip.icon:UITheme.disk(self,tip.icon,Rect2(p+Vector2(14,10),Vector2(38,38)))
	Ink.type_in(self,tip.title,Rect2(p+Vector2(62 if tip.icon or tip.has("gear") else 17,10),Vector2(181,38)),_fit(tip.title,180.,22,0),GOLD,0,HORIZONTAL_ALIGNMENT_LEFT)
	Ink.type_in(self,tip.foot,Rect2(p+Vector2(243,10),Vector2(197,38)),_fit(tip.foot,196.,17),tip.tint,2,HORIZONTAL_ALIGNMENT_RIGHT)
	_print_lines(self,tip.copy,Rect2(p+Vector2(17,54),Vector2(424,bounds.size.y-76.)),IVORY,false)

func _fit(value:String,width:float,px:int,kind:=2)->int:
	var length:=Ink.face(kind).get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	return clampi(floori(px*width/maxf(1.,length)),14,px)

func _draw()->void:
	if not host or not host.started or not dialog.is_empty():return
	host.run.paint(self)
	var sim=host.run.run
	_header(sim)
	Tally.plate(self,minimap.get_rect().grow(5),true)
	Tally.plate(self,_deck)
	Tally.plate(self,_tools)
	Tally.rule(self,677,765+_foot,881+_foot)
	minimap.queue_redraw()
	draw_set_transform(Vector2(0,_foot),0.,Vector2.ONE)
	_profile(sim.leader)
	draw_set_transform(Vector2.ZERO,0.,Vector2.ONE)
	_tip()
	_draw_effect_tip()
	var ribbon:=_notice()
	if not ribbon.has_area():return
	if sim.phase==sim.Phase.READY and host.run.aim==host.run.FREE:
		Ink.wash(self,ribbon,Color("071d21ec"),Color("071e21d9"),16.)
		Ink.outline(self,ribbon,Color("dbbd8199"),16.)
		Ink.type_in(self,Story.OPEN[sim.floor_no-1],ribbon,23,IVORY,0)
		for sign_x in [-1.,1.]:Ink.diamond(self,ribbon.get_center()+Vector2(sign_x*(ribbon.size.x*.5-25),0),4.5,GOLD)
	else:
		Ink.frame(self,ribbon,DARK,Color("917854"))
		Ink.type_in(self,hint,ribbon,_fit(hint,ribbon.size.x-30.,22),IVORY)

func cast_bar()->Rect2:
	return Rect2(601.,58.+_top_left.y,398.,47.)

func _show_cast()->bool:
	if not host or not host.started:return false
	var sim=host.run.run
	return sim.boss and not sim.boss.warnings.is_empty() or sim.army and sim.army.formation.left>0

func _objective()->Rect2:
	var width:=Ink.face(2).get_string_size(goal,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x
	return Rect2(92+_top_left.x,60+_top_left.y,clampf(width+112.,194.,498. if _show_cast() else 758.),42.)

func _header(sim)->void:
	var act:int=(sim.floor_no-1)/3
	draw_set_transform(_top_left,0.,Vector2.ONE)
	draw_style_box(_band,Rect2(8,6,285,42))
	Ink.type_in(self,"%s · %s"%[Story.WATCH[act],Story.ACTS[act]],Rect2(16,6,141,42),20,GOLD,0)
	for i in 5:
		var p:=Vector2(170+25*i,27)
		if i>0:draw_line(p-Vector2(21,0),p-Vector2(4,0),Color("9f946e"),1.2)
		Ink.diamond(self,p,7. if i==act else 4.,GOLD if i<=act else Color("728c84"))
		if i==act:Ink.diamond(self,p,3.5,Color("af4226"))
	var mission:=_objective()
	mission.position-=_top_left
	draw_style_box(_band,mission)
	if not pursue_button.visible:
		Ink.type_in(self,"目标",Rect2(96,60,66,42),18,GOLD,0)
		Tally.rule(self,164,68,94)
	Ink.type_in(self,goal,mission.grow_individual(-86,0,-17,0),_fit(goal,mission.size.x-104.,19),JADE,2,HORIZONTAL_ALIGNMENT_LEFT)
	draw_set_transform(Vector2.ZERO,0.,Vector2.ONE)
	var bounds:=_status_rect()
	draw_style_box(_band,bounds)
	Ink.type_in(self,status,bounds,_fit(status,bounds.size.x-45.,20),IVORY)
	if sim.boss:Tally.plate(self,Rect2(_top_right+Vector2(1200,4),Vector2(268,49)),true)
	draw_set_transform(_top_right,0.,Vector2.ONE)
	_progress(sim)
	draw_set_transform(Vector2.ZERO,0.,Vector2.ONE)

func _progress(sim)->void:
	if sim.boss:
		var chief:Dictionary=sim.enemies[0]
		UITheme.disk(self,Art.ui_portrait_texture(chief.model),Rect2(1209,8,40,40))
		Tally.rim(self,Vector2(1229,28),22.)
		if chief.get("waiting",false):
			Ink.type_in(self,chief.label+" · 尚未出阵",Rect2(1254,5,202,47),18,GOLD,0)
			return
		var life:="%s    %d / %d"%[chief.label,ceili(chief.hp),chief.max_hp]
		Ink.type_in(self,life,Rect2(1254,5,202,32),_fit(life,199.,18,0),IVORY,0)
		draw_rect(Rect2(1260,36,189,6),Color("4f2924"))
		draw_rect(Rect2(1260,36,189.*clampf(chief.hp/chief.max_hp,0.,1.),6),Color("e16f43"))
		Ink.diamond(self,Vector2(1354,39),4.,GOLD)
	else:
		var upcoming:int=sim.floor_no/3
		for i in GUARDS.size():
			var p:=Vector2(1238.+50.*i,28.)
			var r:=20. if i==upcoming else 17.
			draw_circle(p,r+3.,Color("0a1718ce"),true,-1.,true)
			UITheme.disk(self,Art.ui_portrait_texture(GUARDS[i][0]),Rect2(p-Vector2.ONE*r,Vector2.ONE*2.*r),Color.WHITE if i==upcoming else Color("99aaa5"))
			Tally.rim(self,p,r+2.6,i==upcoming)
			if i<upcoming:
				draw_circle(p,r,Color("0c2529ae"))
				draw_polyline(PackedVector2Array([p+Vector2(-8,0),p+Vector2(-2,6),p+Vector2(9,-7)]),JADE,2.7,true)

func _hero_draw(face:Button,i:int)->void:
	if not host.started:return
	var sim=host.run.run
	var h:Dictionary=sim.heroes[i]
	var current:bool=h.id==sim.leader.id
	var p:=face.size*.5
	face.draw_circle(p,36.,UITheme.GLASS,true,-1.,true)
	UITheme.disk(face,Art.ui_portrait_texture(h.key),Rect2(3,3,66,66),Color.WHITE if h.hp>0 else Color("777c7b"))
	Tally.rim(face,p,36.,current or face.is_hovered())
	face.draw_arc(p,32.6,0.,TAU,64,GOLD if current else JADE,1.8 if current else .87,true)
	if current:Ink.diamond(face,Vector2(71,36),5.,GOLD)
	Tally.health(face,Rect2(8,65,56,5),h.hp/maxf(h.max_hp,.1))
	if desktop:UITheme.cap(face,Rect2(0,0,25,20),"F"+str(i+1),IVORY,13)
	if h.hp<=0:UITheme.cap(face,Rect2(4,39,64,22),"倒下",TINT,14)

func _profile(h:Dictionary)->void:
	if profile.is_empty():return
	var mid:=Vector2(343,823)
	draw_circle(mid,58.,Color("294b4a"),true,-1.,true)
	UITheme.disk(self,Art.ui_portrait_texture(profile),Rect2(288,768,110,110))
	Tally.rim(self,mid,58.)
	_passive(h,mid+Vector2(0,53))
	var growth=host.run.run.growth
	Ink.type_in(self,h.label,Rect2(414,758,117,38),25,GOLD,0,HORIZONTAL_ALIGNMENT_LEFT)
	UITheme.cap(self,Rect2(286,762,57,25),"%d 级"%growth.level,GOLD,15)
	Ink.type_in(self,Book.ROSTER[profile][1],Rect2(527,761,129,36),17,TINT,0,HORIZONTAL_ALIGNMENT_RIGHT)
	Tally.health(self,Rect2(414,800,243,6),h.hp/maxf(h.max_hp,.1))
	var health:="气血 %d/%d"%[ceili(h.hp),h.max_hp]
	Ink.type_in(self,health,Rect2(414,809,134,26),_fit(health,134.,18),JADE,2,HORIZONTAL_ALIGNMENT_LEFT)
	var need:int=growth.needed()
	var xp:="经验 %d/%d"%[growth.xp,need] if need>0 else "已满级"
	Ink.type_in(self,xp,Rect2(553,809,104,26),_fit(xp,104.,15),GOLD,2,HORIZONTAL_ALIGNMENT_RIGHT)
	draw_rect(Rect2(414,833,243,3),Color("54483b"))
	draw_rect(Rect2(414,833,243.*growth.xp/need if need>0 else 243.,3),GOLD)
	var stats:="攻击 %d    射程 %.1f 米    击破 %d"%[roundi(h.damage),h.reach,host.run.run.kills]
	Ink.type_in(self,stats,Rect2(414,835,249,25),_fit(stats,246.,16),IVORY,2,HORIZONTAL_ALIGNMENT_LEFT)
	var hint_line:=detail.get_slice("\n",0 if host.run.run.phase==host.run.run.Phase.READY or not "\n" in detail else 1)
	Ink.type_in(self,hint_line,Rect2(414,861,249,25),_fit(hint_line,248.,16),TINT,2,HORIZONTAL_ALIGNMENT_LEFT)

# 主将头像下沿的蓄势钉随实战状态更新，不冒充主动招式等级。
func _passive(h:Dictionary,mid:Vector2)->void:
	if not is_instance_valid(h.unit):return
	var count:=3
	var n:=0
	match h.key:
		"lin_chong":n=h.unit._lin_spear_stacks
		"song_jiang":
			count=h.unit.slot_max_charges(1)
			n=h.unit.slot_charges(1)
		"wu_song":
			count=h.unit._drunk_god_max_stacks
			n=h.unit._drunk_god_stacks
		"qin_ming":
			if not 3 in host.run.run.arts._runes.get(h.key,[]):return
			n=h.state.charge
		_:return
	for i in count:
		var p:=mid+Vector2(13.*(i-(count-1)*.5),0)
		draw_circle(p,5.8,Color("071614"),true,-1.,true)
		draw_circle(p,3.8,GOLD if i<n else Color("50716b"),true,-1.,true)
		if i<n:draw_circle(p-Vector2(.6,1.),1.8,IVORY,true,-1.,true)

func _map_point(p:Vector2)->Vector2:
	return (p-Room.MIN_P)*MAP_RECT.size/(Room.MAX_P-Room.MIN_P)

func _map_input(event:InputEvent)->void:
	if host.stopped or host._leaving:return
	if event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_LEFT:
			_dragging=event.pressed
		elif event.button_index==MOUSE_BUTTON_RIGHT and event.pressed:
			host.map_order(_map_target(event.position))
			minimap.accept_event()
			return
		else:return
	elif event is InputEventMouseMotion:
		_dragging=_dragging and bool(event.button_mask&MOUSE_BUTTON_MASK_LEFT)
	elif event is InputEventScreenTouch:
		_dragging=event.pressed
	elif not event is InputEventScreenDrag:return
	if _dragging:
		host.move_camera(_map_target(event.position))
		minimap.accept_event()

func _map_target(at:Vector2)->Vector2:
	return Room.MIN_P+at.clamp(Vector2.ZERO,MAP_RECT.size)/MAP_RECT.size*(Room.MAX_P-Room.MIN_P)

func _map_draw()->void:
	if not host.started:return
	var sim=host.run.run
	var room=sim.room
	var ground:Color=[Color("66704c"),Color("597256"),Color("778261"),Color("796444"),Color("6c785b")][room.theme]
	var c:=minimap
	Ink.wash(c,Rect2(Vector2.ZERO,c.size),ground.lightened(.12),ground.darkened(.19),1.)
	var path:=PackedVector2Array()
	for p in room.road:path.append(_map_point(p))
	if path.size()>1:
		c.draw_polyline(path,Color("594e33b0"),11.,true)
		c.draw_polyline(path,Color("bba37c"),8.,true)
	for wall:Rect2 in room.blocks:
		var area:=Rect2(_map_point(wall.position),wall.size*c.size/(Room.MAX_P-Room.MIN_P))
		c.draw_rect(area.grow(.7),Color("927f5b"))
		c.draw_rect(area,Color("403b33"))
	for trap in room.traps:
		Ink.diamond(c,_map_point(trap.p),3.5 if trap.area.mesh.visible else 2.5,Color("ff9753") if trap.area.mesh.visible else Color("e8b577"))
	var army=sim.army
	for gate in army.entries:
		var post:=_map_point(army.GATES[gate])
		var radius:float=5.+army._signal/8.
		c.draw_circle(post,radius,Color("8d30138c"),true,-1.,true)
		c.draw_arc(post,radius,0.,TAU,24,Color("ffaf6a"),2.,true)
	if army.approaching():
		var post:=_map_point(army.dispatch)
		Ink.diamond(c,post,9.,DARK)
		Ink.diamond(c,post,7.,GOLD)
		Ink.diamond(c,post,4.,Color("8a2818"))
	if (army._officer or army.approaching()) and sim.route==1:
		var relay:=_map_point(army.rendezvous)
		var start:=_map_point(army._officer.p if army._officer else army.dispatch)
		c.draw_dashed_line(start,relay,DARK,3.,5.)
		c.draw_dashed_line(start,relay,GOLD,1.6,5.)
		Ink.diamond(c,relay,4.,GOLD)
	# 相机地面足迹来自安全区和真实透视射线。超出地图部分由控件自身裁剪。
	var frame:=PackedVector2Array()
	var first:=battlefield.position+Vector2(0,TOP)
	var last:=battlefield.end-Vector2(0,900.-PANEL_TOP)
	for corner in [first,Vector2(last.x,first.y),last,Vector2(first.x,last.y)]:
		var p:Vector2=host.ground_at(get_global_transform_with_canvas()*corner)
		if p.is_finite():frame.append(_map_point(p))
	if frame.size()==4:
		c.draw_colored_polygon(frame,Color("f8e9be18"))
		frame.append(frame[0])
		c.draw_polyline(frame,Color("252217ac"),3.1,true)
		c.draw_polyline(frame,Color("ffecb2"),1.45,true)
	for ally in sim.summons:
		if ally.hp>0:c.draw_circle(_map_point(ally.p),2.2,JADE)
	for e in sim.enemies:
		if e.hp<=0 or e.get("waiting",false):continue
		var p:=_map_point(e.p)
		var r:=4.7 if e.boss else 2.7 if e.get("officer",false) else 1.75
		c.draw_circle(p,r+.9,Color("4c1c11"),true,-1.,true)
		c.draw_circle(p,r,Color("ff7557"),true,-1.,true)
	for orb in sim.care.orbs:
		if orb.fly>0:continue
		var at:=_map_point(orb.p)
		c.draw_circle(at,5.,Color("0a3828"),true,-1.,true)
		c.draw_arc(at,4.8,0.,TAU,24,Color("bae69b"),1.15,true)
		c.draw_line(at-Vector2(2.9,0.),at+Vector2(2.9,0.),Color("8bffb2"),1.85,true)
		c.draw_line(at-Vector2(0.,2.9),at+Vector2(0.,2.9),Color("8bffb2"),1.85,true)
	if army.priority():
		var flag:=_map_point(army.priority().p)
		Ink.diamond(c,flag,8.5,DARK)
		Ink.diamond(c,flag,6.8,GOLD)
		Ink.diamond(c,flag,3.3,Color("af3021"))
	if sim.focus and sim.focus.hp>0 and not sim.focus.get("waiting",false):
		c.draw_arc(_map_point(sim.focus.p),7.5,0.,TAU,24,IVORY,1.4,true)
	for h in sim.heroes:
		if h.hp<=0:continue
		var p:=_map_point(h.p)
		c.draw_circle(p,5.3,DARK,true,-1.,true)
		c.draw_circle(p,4.,Color("64ffbc"),true,-1.,true)
		if h.id==sim.leader.id:c.draw_arc(p,5.3,0.,TAU,24,IVORY,1.5,true)
	if sim.point.is_finite():
		c.draw_arc(_map_point(sim.point),4.,0.,TAU,16,JADE,1.3,true)

func _forked()->bool:
	return not host.forks.is_empty() and host._previous.is_empty()

func open(heading:String,sub:String,items:Array)->void:
	close()
	buffs.sync(null)
	collection.sync(null)
	dialog={"title":heading,"subtitle":sub,"items":items}
	popup.show()
	pause_button.hide()
	pursue_button.hide()
	minimap.hide()
	_dragging=false
	_hover=-1
	_held=-1
	_inspected=-1
	for face in portraits:face.hide()
	for btn in buttons:btn.hide()
	_ledger.hide()
	loadout.visible(false)
	if not host._result and host._previous.is_empty():
		folio.open(self)
		return
	var count:=items.size()
	var span:=minf(419.,1440./maxi(count,1))
	for i in count:
		var btn:=Ink.button(popup,"",Rect2(811.-span*count*.5+span*i,330.,span-22,358),host.respond.bind(i))
		btn.name="Choice"+str(i)
		btn.set_meta("paragraph",_paragraph(str(items[i][1]),btn.size-Vector2(42.,253.),22))
		btn.mouse_entered.connect(btn.queue_redraw)
		btn.mouse_exited.connect(btn.queue_redraw)
		btn.draw.connect(_card.bind(btn,i))
	if not host._previous.is_empty():
		var settings:=Ink.jade_button(popup,"系统设置",Rect2(648,713,304,70),host.open_settings,26,true)
		settings.name="Settings"
	else:
		var inspect:=Ink.jade_button(popup,"本局一览",Rect2(1288,103,178,53),review_result,20)
		inspect.name="Review"
	popup.queue_redraw()

func review_result()->void:
	if not host._result or not host.stopped or folio.enabled():return
	folio.open(self)

func close()->void:
	folio.leave()
	loadout.visible(not commands.is_empty())
	pause_button.show()
	minimap.show()
	for face in portraits:face.show()
	for i in buttons.size():buttons[i].visible=i<commands.size()
	dialog={}
	popup.hide()
	clear_choices()

func clear_choices()->void:
	# 触屏抬指会在同一输入事件内再转发一次鼠标释放。立即摘掉按钮会使
	# 视口查询已离树的节点。先隐藏并让出名称，帧末由引擎回收。
	for btn in popup.get_children():
		if btn.is_queued_for_deletion():continue
		btn.hide()
		btn.name="Closed"+str(btn.get_instance_id())
		btn.mouse_filter=Control.MOUSE_FILTER_IGNORE
		btn.queue_free()

func route_changed()->void:
	for child in popup.get_children():child.queue_redraw()
	popup.queue_redraw()

func _shade()->void:
	if dialog.is_empty():return
	if folio.enabled():
		folio.paint()
		return
	var sim=host.run.run
	popup.draw_rect(Rect2(-3000,-1500,7600,3900),Color("031819c9"))
	# 两端的灯船和月影为卷首呼应，中央留给任务和本次抉择。
	var dy:=763.
	Ink.hills(popup,Rect2(-70,dy-108.,645,105),Color("569c9046"),Color("efae656b"))
	Ink.hills(popup,Rect2(1022,dy-94.,650,90),Color("41796e64"),Color.TRANSPARENT)
	Vignette.boat(popup,Vector2(230,dy),.88,Color("061d23"))
	Vignette.boat(popup,Vector2(1391,dy),.55,Color("112828"))
	var heading:String=dialog.title
	var top:=78.
	Ink.type_in(popup,heading,Rect2(184,top,1232,74),_fit(heading,1200.,49,1),GOLD,1)
	Ink.rule(popup,Vector2(556,top+79.),488.,Color("debb79ad"))
	var lines:PackedStringArray=dialog.subtitle.split("\n")
	var center:=240.
	var height:=minf(43.,145./maxi(1,lines.size()))
	for i in lines.size():
		var area:=Rect2(86.,center+(i-lines.size()*.5)*height,1428.,height)
		var accent:bool=i==0 and host._result
		Ink.type_in(popup,lines[i],area,_fit(lines[i],1390.,25 if accent else 23),JADE if accent else IVORY)
	if not host._previous.is_empty():
		Ink.type_in(popup,"可在系统设置中调整画面、声音和游戏速度",Rect2(300,790,1000,44),20,TINT)
		return
	var foot:="%s　·　阵图  %08d"%[host.Book.LEVELS[host.challenge],host.run_seed]
	foot=sim.arts.summary()+"　·　行装 %d　·　抉择 %d 秒　·　"%[sim.arts.gear.equipped.size(),roundi(host.reading_msec*.001)]+foot
	if not sim.trail.is_empty():_log_route(sim,dy-26.)
	Ink.type_in(popup,foot,Rect2(257,dy+14.,1086,48),_fit(foot,1080.,20),TINT)

func _log_route(sim,y:float)->void:
	var i:=0
	for n in Story.BRANCHES:
		var cx:=800.+(i-2)*219.
		if i>0:Ink.rule(popup,Vector2(cx-130.,y),41.,Color(GOLD,.6))
		var done:bool=sim.trail.has(n)
		var success:bool=sim.outcomes.get(n,-1)>=0
		var caption:String=Story.ACTS[i]
		if done:caption=Story.BRANCHES[n][sim.trail[n]][0]+(" · 成" if success else " · 失")
		Ink.type_in(popup,caption,Rect2(cx-91.,y-21.,182,42),23,JADE if success else Color("ffb08b") if done else TINT,0)
		i+=1

# 不依赖平台字库的中文分词。测量、分行和实际绘制使用同一份字符串，
# 即使一个词比整行更长，也不给 draw_string 传入会截断文字的宽度。
static func _lines(body:String,width:float,px:int)->PackedStringArray:
	var result:=PackedStringArray()
	var font:=Ink.face(2)
	for paragraph:String in body.split("\n"):
		var tail:=paragraph
		while font.get_string_size(tail,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>width:
			var lo:=1
			var hi:=tail.length()
			while lo<hi:
				var n:=(lo+hi+1)/2
				if font.get_string_size(tail.left(n),HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>width:hi=n-1
				else:lo=n
			var cut:=lo
			for i in range(lo,maxi(1,lo*2/3),-1):
				if tail[i-1] in "，。；、：！？ ":
					cut=i
					break
			while cut>1 and cut<tail.length() and (tail[cut] in "，。；、：！？）》」%秒" or tail[cut-1] in "（《「+" or (tail[cut-1].is_valid_int() and tail[cut].is_valid_int())):
				cut-=1
			result.append(tail.left(cut))
			tail=tail.substr(cut)
		result.append(tail)
	return result

static func _paragraph(body:String,area:Vector2,preferred:int)->Dictionary:
	var font:=Ink.face(2)
	var px:=preferred
	var lines:PackedStringArray
	var step:float
	while true:
		step=ceilf(font.get_height(px))+2.
		lines=_lines(body,area.x-4.,px)
		if lines.size()*step<=area.y or px<=12:break
		px-=1
	if lines.size()>1 and not "\n" in body:
		var width:=area.x-4.-px
		while width>area.x*.55:
			var shorter:=_lines(body,width,px)
			if shorter.size()>lines.size():break
			if lines[0].right(1) in "，。；、：！？":break
			width-=px
			lines=shorter
	return {"lines":lines,"px":px,"step":step}

static func _print_lines(c:Control,copy:Dictionary,area:Rect2,tint:Color,center:=true)->void:
	var font:=Ink.face(2)
	var top:=area.position.y+maxf(0.,(area.size.y-copy.lines.size()*copy.step)*.42)
	for line:String in copy.lines:
		var start:=area.position.x
		if center:start+=(area.size.x-font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,copy.px).x)*.5
		c.draw_string(font,Vector2(start,top+font.get_ascent(copy.px)).round(),line,HORIZONTAL_ALIGNMENT_LEFT,-1,copy.px,tint)
		top+=copy.step

func _card(btn:Button,i:int)->void:
	if dialog.is_empty():return
	var row:Array=dialog.items[i]
	var r:=Rect2(Vector2.ZERO,btn.size)
	var hot:=btn.is_hovered() or btn.button_pressed
	var base:=Color("1e4845") if hot else Color("123536")
	Ink.frame(btn,r,base,GOLD if hot else Color("b29665"),true)
	if hot:Ink.outline(btn,r.grow(-6.),GOLD,7.,2.5)
	var mid:=r.size.x*.5
	var width:=r.size.x-42.
	var p:=Vector2(mid,81)
	Ink.hills(btn,Rect2(20,39,r.size.x-40,90),Color("75bba9b4"),Color("e78653") if i==1 else Color.TRANSPARENT)
	if i==1:
		Vignette.boat(btn,p+Vector2(0,49),.79,Color("0a262b"))
	else:
		var portraits:Array=host.heroes if i==0 else ["hua_rong","lu_zhishen","hu_sanniang"]
		for j in portraits.size():
			var center:=p+Vector2((j-(portraits.size()-1)*.5)*73.,0)
			var radius:=48. if i==0 else 41.
			UITheme.disk(btn,Art.ui_portrait_texture(portraits[j]),Rect2(center-Vector2.ONE*radius,Vector2.ONE*radius*2.))
			btn.draw_arc(center,radius,0.,TAU,48,GOLD,1.6,true)
	var text:String=row[0]
	Ink.type_in(btn,text,Rect2(21,142,width,46),_fit(text,width,30,0),GOLD,0)
	Ink.rule(btn,Vector2(38,192),r.size.x-76,Color("b99d6b80"))
	var copy:Dictionary=btn.get_meta("paragraph")
	_print_lines(btn,copy,Rect2(21,204,width,r.size.y-253.),IVORY)
	if desktop:
		Ink.keycap(btn,Rect2(mid-19,r.size.y-45,38,29),str(i+1),IVORY,19,Color("0a292b"))
	else:
		Ink.diamond(btn,Vector2(mid,r.size.y-29),6.,GOLD)
