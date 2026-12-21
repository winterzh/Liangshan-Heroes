extends RefCounted
const Map=preload("res://maps/liangshan.gd")
const State=preload("res://scripts/logic/battle_state.gd")
const Unit=preload("res://scripts/logic/force.gd")
const Cam=preload("res://scripts/command_camera.gd")
const Mission=preload("res://scripts/logic/mission.gd")
const Orders=preload("res://scripts/battle_orders.gd")
const Proxy=preload("res://scripts/field_unit.gd")
const Ink=preload("res://ui/ink.gd")
const HUES:=[Color("74e4c3"),Color("ff6b43")]
const CHAPTERS:=["祭风台","主码头","举火水域","南泽","归港"]
var hud:Control
var host:Node3D
var b:State
var cam:Cam
var orders:Orders
var notes:Array=[]
var order_at:=-500
var order_p:=Vector2.ZERO
var order_red:=false
var show_bars:=false

func setup(owner:Control,scene:Node3D) -> void:
	hud=owner
	host=scene
	b=host.b
	cam=host.cam
	orders=host.orders

func effect(e:Dictionary) -> void:
	if e.type=="order" or e.type=="order_attack":
		order_at=b.tick
		order_p=e.p
		order_red=e.type=="order_attack"
	if e.type not in ["hit","miss","counter","ready","death"]:
		return
	if notes.size()>42 or not b.sight.visible(e.p):
		return
	var label:=""
	var u:=b.get_unit(e.uid)
	var color:Color=Color("fffacf") if u.side else Color("ffb278")
	match e.type:
		"hit":
			if e.extra.kind=="dot":
				return
			label="−"+str(roundi(e.extra.value))
		"miss": label="落空"
		"ready": label="已就绪"
		"counter": label="反击"
		"death":
			if not u.hero:
				return
			label=u.title+" 倒下了"
	var where:=b.terrain.world(e.p,u.ship)+Vector3.UP*(2.3 if u.ship else 1.95)
	notes.append([b.tick,where,label,color])

func point(p:Vector2,offset:=.11) -> Vector2:
	var v:=b.terrain.world(p)+Vector3.UP*offset
	return Cam.INVALID if cam.is_position_behind(v) else cam.unproject_position(v)

func _bar(proxy:Proxy) -> void:
	var u:=proxy.unit
	if not (u.active() and proxy.visible) or cam.is_position_behind(proxy.marker_pos):
		return
	var selected:=u.uid in b.selected_ids
	var over:=u.uid==orders.hover
	if not (u.hero or selected or over or u.ship or b.tick-u.hit_at<90 or show_bars or (u.building and u.hp<u.max_hp)):
		return
	var anchor:=cam.unproject_position(proxy.marker_pos).round()
	if not hud.get_rect().grow(6.).has_point(anchor):
		return
	var tagged:=over or u.hero or (selected and (u.ship or u.building))
	var w:=88. if u.building else (71. if u.hero or u.ship else clampf(900./cam.distance,13.,39.))
	var h:=5. if u.hero or u.ship or u.building else 3.
	var x:=anchor.x-floorf(w*.5)
	var y:=anchor.y-h-5.
	var tint:Color=HUES[u.side]
	if u.hp<u.max_hp*.23:
		tint=Color("ffab37")
	if tagged:
		var label:=u.title
		if b.tick<u.stun_until:
			label+=" · 晕"
		elif b.tick<u.fire_until:
			label+=" · 燃"
		elif b.tick<u.guard_until:
			label+=" · 御"
		elif b.tick<u.courage_until:
			label+=" · 勇"
		elif b.tick<u.soaked_until:
			label+=" · 雨"
		elif b.tick<u.haste_until:
			label+=" · 疾"
		elif u.boost>1. and over:
			label+=" · 阵"
		var tw:=maxf(w+4.,17.*label.length()+10.)
		var rect:=Rect2(anchor.x-tw*.5,y-25.,tw,24.)
		hud.draw_rect(rect,Color("133432d3") if not u.side else Color("752817dc"))
		hud.caption(label,rect,16,Ink.GOLD if u.hero else Ink.PAPER,2)
	hud.draw_rect(Rect2(x-2,y-2,w+4,h+4),Color("102225ec"))
	if selected:
		hud.draw_rect(Rect2(x-2,y-2,w+4,h+4),Color("ffebbc"),false,1.)
	hud.draw_rect(Rect2(x,y,w*u.hp/u.max_hp,h),tint)

func _path() -> void:
	if b.selected_ids.size()>18:
		return
	for id in b.selected_ids:
		var u:=b.get_unit(id)
		if not u or not b.available(u) or u.stopped() or u.order not in ["move","engage"]:
			continue
		var a:=point(u.pos)
		var end:=Vector2.ZERO
		for i in range(u.path_i,u.path.size()):
			end=point(u.path[i])
			if a!=Cam.INVALID and end!=Cam.INVALID and a.distance_squared_to(end)<4200000.:
				hud.draw_dashed_line(a,end,Color("ffe4a797"),1.35,7.)
			a=end
		if end!=Cam.INVALID:
			hud.diamond(end,5.,Color("ffe0aa"),false)
		for item in u.next_orders:
			var p:=point(item[1])
			if a!=Cam.INVALID and p!=Cam.INVALID and a.distance_squared_to(p)<4200000.:
				hud.draw_dashed_line(a,p,Color("ffe4a774"),1.3,6.)
				hud.diamond(p,4.,Ink.PAPER,false)
			a=p

func _circle(center:Vector2,radius:float,color:Color,weight:=2.) -> void:
	if center==Cam.INVALID:
		return
	var line:=PackedVector2Array()
	for i in 81:
		var p:=center+Vector2.from_angle(TAU*i/80.)*radius
		var s:=point(p)
		if s==Cam.INVALID or not Map.valid(Map.grid(p)):
			if line.size()>1:
				hud.draw_polyline(line,color,weight,true)
			line.clear()
		else:
			line.append(s)
	if line.size()>1:
		hud.draw_polyline(line,color,weight,true)

func _objective() -> void:
	var m:=b.mission
	if b.benchmark or m.ended() or m.channel_start>=0:
		return
	var where:=m.spot(b)
	var anchor:=point(where,2.68)
	if anchor==Cam.INVALID or not hud.get_rect().has_point(anchor):
		return
	var gold:=Color("ffda7e")
	var bob:=sin(b.tick*.102)*3.
	var x:=anchor.x
	var y:=anchor.y+bob
	var a:=point(where)
	if a!=Cam.INVALID:
		hud.draw_line(Vector2(x,y+10.),a,Color("ffcc697d"),2.,true)
		_circle(where,23.,Color("ffdf78ba"),2.2)
	hud.diamond(Vector2(x,y),11.,Ink.RED)
	hud.diamond(Vector2(x,y),11.,gold,false)
	hud.diamond(Vector2(x,y),4.,gold)
	var area:=Rect2(x-49,y-42,98,28)
	hud.draw_rect(area,Color("502822ed"))
	hud.caption(CHAPTERS[m.stage],area,17,gold)
	hud.spot("home",area,"转到当前任务地点")
	if m.stage==Mission.Stage.APPROACH and not m.can_ignite(b):
		_circle(b.get_kind("fireboat").pos,Mission.IGNITION_RADIUS,Color("f7bd69a3"))

func draw() -> void:
	if host.shot_actor and host.shot_t>.13:
		return
	_path()
	_objective()
	for proxy:Proxy in host.proxies:
		_bar(proxy)
	for k in range(notes.size()-1,-1,-1):
		var data:Array=notes[k]
		var delta:float=(b.tick-data[0])/24.
		if delta>1.:
			notes.remove_at(k)
			continue
		if not cam.is_position_behind(data[1]):
			var pos:=cam.unproject_position(data[1])
			var r:=Rect2(pos+Vector2(-75,-23.-43.*delta),Vector2(150.,30.))
			var alpha:=1.-smoothstep(.55,1.,delta)
			hud.caption(data[2],r,18,Color(data[3],alpha),2,true)
	if b.tick-order_at<20:
		var frac:=(b.tick-order_at)/20.
		_circle(order_p,8.+24.*(1.-frac),Color(HUES[int(order_red)],1.-frac),2.5)
	if orders.targeting=="skill":
		var caster:=b.get_unit(orders.caster_id)
		if not caster or not caster.active():
			orders.cancel()
		else:
			var rec:Array=Unit.SKILLS[caster.kind][orders.skill_id]
			var p:=cam.pick(orders.cursor)
			_circle(caster.pos,rec[3],Color("ffce82b6"),1.6)
			var ok:=p!=Cam.INVALID and b.sight.visible(p) and p.distance_to(caster.pos)<=float(rec[3])
			_circle(p,rec[2],Color("9cfff6") if ok else Color("ff8463"),3.)
	if orders.pressing==MOUSE_BUTTON_LEFT and orders.origin.distance_to(orders.cursor)>=7.:
		var selection:=Rect2(orders.origin,orders.cursor-orders.origin).abs()
		hud.draw_rect(selection,Color("85ffe02b"))
		hud.draw_rect(selection,Color("b5ffe9"),false,1.8)
	if orders.pressing==MOUSE_BUTTON_RIGHT and orders.origin.distance_to(orders.cursor)>12.:
		var back:=orders.cursor.direction_to(orders.origin)
		hud.draw_line(orders.origin,orders.cursor,Ink.GOLD,2.,true)
		for side in [-1.,1.]:
			hud.draw_line(orders.cursor,orders.cursor+back.rotated(side*.43)*17.,Ink.GOLD,2.,true)
