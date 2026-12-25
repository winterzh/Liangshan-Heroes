extends RefCounted
## 以地图逻辑坐标为起点。所有标记投影到当前视角，不持有指令、不驱动模拟。
const GOLD:=Color("ffda89")
const RED:=Color("ff8163")
const TEAL:=Color("73e7bf")
const WATER:=Color("89ddf7")
const IVORY:=Color("fff1cc")
const INK:=Color("0e1e20")
const ROAD:=Color("8edac6bd")
const Geometry=preload("res://chronicle/defense/aim_geometry.gd")
const BADGES:={"move":"移","amove":"攻","gather":"采","build":"建","repair":"修","garrison":"驻",
	"patrol":"巡","attack":"击","follow":"随","ability":"技","item":"物"}
const STOPS:=[["_stun_t","眩晕"],["_hex_t","幻化"],["_silence_t","沉默"],["_disarm_t","缴械"],
	["_root_t","定身"],["_taunt_t","挑衅"],["_blind_t","目盲"],["_def_down_t","破甲"],["_attack_speed_slow_t","迟滞"]]
var paper
var b:SagaBattle
var eye
var flags:Dictionary={}
var income:Dictionary={}
var rehearsal:=false
var focus_reach:=.0

func setup(layer)->void:
	paper=layer
	b=layer.b
	eye=layer.eye
	if b.hud and b.hud.minimap:b.hud.minimap.field_guide = self
	rehearsal=b.level.has_method("defense_report")
	if rehearsal:b.defense_event.connect(_event)

func _event(key:String,p:Vector2,data:Dictionary)->void:
	if key!="income" or not Settings.show_damage or not is_instance_valid(data.depot):return
	var id:=str(data.depot.entity_id)+str(data.kind)
	var clock:=b.effect_clock
	var recent:Dictionary=income.get(id,{})
	var count:=int(data.amount)
	if not recent.is_empty() and clock-float(recent.stamp)<.38:
		count+=int(recent.count)
	income[id]={"p":p,"kind":data.kind,"count":count,"stamp":clock}

func begin()->void:
	flags.clear()
	focus_reach=b.hud.card_reach() if is_instance_valid(b.hud) else .0
	if not rehearsal:return
	var elapsed:=b.effect_clock
	for id in income.keys():
		var note:Dictionary=income[id]
		var life:float=elapsed-float(note.stamp)
		if life>=.95:
			income.erase(id)
			continue
		if not Settings.show_damage:continue
		var pt:Vector2=eye.pixel(note.p,2.1+life*.82)
		if not _visible(pt):continue
		var gold:bool=note.kind=="gold"
		var ink:=GOLD if gold else TEAL
		ink.a=minf(1.,(.95-life)*2.8)
		_string(pt+Vector2(12. if gold else -12.,0.),("金 +" if gold else "木 +")+str(note.count),ink,15)
	if not b._trap_armed.is_empty() or not b._build_armed.is_empty() or (is_instance_valid(b._active) and b._active.is_worker):
		var focus:Vector2=eye.intersect(paper.pointer)
		for trap in b._traps:
			if trap.owner!=SagaUnit.FACTION_LIANG or not eye.contains(trap.pos,40.):continue
			var nearest:bool=focus.distance_to(trap.pos)<45.
			if not nearest and b._trap_armed.is_empty():continue
			var ready:bool=trap.arm_t<=0.
			paper._ring(trap.pos,trap.trigger_r,Color(TEAL if ready else GOLD,.81 if nearest else .3),1.2,32)
			if nearest:
				var name:=str(Defs.TRAPS.get(trap.key,{}).get("name","机关"))
				paper._text(eye.pixel(trap.pos,.65),name+(" · 已布防" if ready else " · %.1f 秒"%trap.arm_t),GOLD,14,true)

func _visible(point:Vector2)->bool:
	return point.is_finite() and paper.bounds.grow(70.).has_point(point)

func _string(p:Vector2,title:String,color:Color,font_size:int)->void:
	if not _visible(p):return
	var font:Font=UITheme.locale_font()
	var pos:Vector2=(p-Vector2(font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x*.5,-font_size*.3)).round()
	paper.draw_string_outline(font,pos,title,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,3,Color(INK,color.a*.88))
	paper.draw_string(font,pos,title,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,color)

# 地表选择环会被身体自然遮住，Canvas 的行军线也应从脚边以外露出。
# 只裁去发令者所占的一段，保持落点、转折和整条路线的战术含义。
func _footprint(u:SagaUnit)->Rect2:
	if not eye is Camera3D or u.is_resource:return Rect2()
	var p:Vector3=eye.display_anchor(u)
	if eye.is_position_behind(p):return Rect2()
	var size:Vector2=paper.stage.dimensions(u)
	var half:=maxf(.768,size.x*1.32)
	if u.is_building:half=minf(half,2.75)
	var foot:Vector2=eye.unproject_position(p)
	var wide:float=eye.meters_to_pixels(half,p)+1.75
	var rise:float=wide*absf(eye.global_basis.z.y)+2.
	var point:=p+Vector3.UP*size.y
	var top:Vector2=foot if eye.is_position_behind(point) else eye.unproject_position(point)
	return Rect2(minf(foot.x,top.x)-wide,minf(top.y,foot.y-rise)-3.,
		absf(foot.x-top.x)+wide*2.,foot.y+rise-minf(top.y,foot.y-rise)+3.)

# Liang-Barsky 裁剪，返回在线段上的参数而非到直线的距离。
static func _span(a:Vector2,delta:Vector2,rect:Rect2)->Vector2:
	var low:=.0
	var high:=1.
	for d in 2:
		if absf(delta[d])<=.00001:
			if a[d]<rect.position[d] or a[d]>rect.end[d]:return Vector2.ZERO
			continue
		var x:float=(rect.position[d]-a[d])/delta[d]
		var y:float=(rect.end[d]-a[d])/delta[d]
		low=maxf(low,minf(x,y))
		high=minf(high,maxf(x,y))
		if high<=low:return Vector2.ZERO
	return Vector2(low,high)

func _trace(a:Vector2,z:Vector2,tint:Color,wide:float,spacing:float)->void:
	if a.distance_squared_to(z)<4.:return
	# 固定到达点一端，行走时不再因虚线总数改变而整条跳动。
	paper.draw_dashed_line(z,a,Color(INK,tint.a*.55),wide+1.55,spacing,false,true)
	paper.draw_dashed_line(z,a,tint,wide,spacing,false,true)

func _dash(a:Vector2,z:Vector2,tint:Color,wide:=1.5,spacing:=6.,mask:=Rect2())->void:
	# 相机近裁切面哨兵不连线。限制离屏虚线分段，防止仰角时产生上万段。
	if not a.is_finite() or not z.is_finite() or minf(a.x,z.x)<-50000.:return
	var reach:Rect2=paper.bounds.grow(64.)
	if not Rect2(a,z-a).abs().grow(1.).intersects(reach):return
	var delta:=z-a
	var edge:=_span(a,delta,reach)
	if edge.y<=edge.x:return
	var cut:=_span(a,delta,mask) if mask.has_area() else Vector2.ZERO
	if cut.y<=edge.x or cut.x>=edge.y or cut.y<=cut.x:
		_trace(a+delta*edge.x,a+delta*edge.y,tint,wide,spacing)
		return
	if cut.x>edge.x:_trace(a+delta*edge.x,a+delta*cut.x,tint,wide,spacing)
	if cut.y<edge.y:_trace(a+delta*cut.y,a+delta*edge.y,tint,wide,spacing)

func _badge(point:Vector2,symbol:String,hue:Color)->void:
	if not _visible(point):return
	var rect:=Rect2(point-Vector2(10,10),Vector2(20,20))
	paper.draw_rect(rect,Color(INK,.91))
	paper.draw_rect(rect,hue,false,1.3,true)
	_string(point,symbol,hue,13)

func _flag(point:Vector2,hue:Color)->void:
	if not _visible(point) or flags.has(point):return
	flags[point]=true
	var foot:=point.round()
	var peak:=foot-Vector2(0,33.)
	paper.draw_line(foot,peak,INK,4.,true)
	paper.draw_line(foot,peak,hue,2.,true)
	var tip:=PackedVector2Array([peak,peak+Vector2(21,5),peak+Vector2(12,9),peak+Vector2(19,14),peak+Vector2(0,13)])
	paper.draw_colored_polygon(tip,hue)
	tip.append(peak)
	paper.draw_polyline(tip,INK,1.2,true)
	paper.draw_circle(foot,3.,hue,true,-1.,true)

func _can_mark(u)->bool:
	return is_instance_valid(u) and u.hp>0. and paper.stage.in_sight(u,true)

# Walking to a cast occupies the current order, not a slot at the end of the
# Shift queue. Reject the previous order immediately, even before the next tick.
func approach(u:SagaUnit)->Dictionary:
	for index in 2:
		var item:=index==1
		var active:Array=b._walk_item_casts if item else b._walk_casts
		for wc in active:
			if wc.get("c")!=u:continue
			var stamp:=int(wc.get("serial",-1))
			if stamp>=0 and stamp!=u._order_serial:continue
			var target=wc.get("tgt")
			var point:Vector2=wc.get("point",Vector2.INF)
			if typeof(target)==TYPE_OBJECT:
				if not _can_mark(target):return {"veiled":true}
				point=target.position
			if not point.is_finite():continue
			var reach:float
			if item:
				if u.inventory==null:continue
				var slot:int=u.inventory.find_uid(int(wc.get("uid",0)))
				if slot<0:continue
				reach=b.item_cast_range(u.inventory.slot_def(slot).get("active",{}))
			else:
				var slot:=int(wc.get("slot",-1))
				if slot<0 or slot>=u.slot_count():continue
				reach=b.ability_cast_range(u,b.ability_def(u.ability_slots[slot].id))
			return {"goal":point,"reach":reach,"kind":"item" if item else "ability"}
	return {}

func queued_point(cmd:Dictionary)->Vector2:
	var actor=cmd.get("target",cmd.get("tgt"))
	if typeof(actor)==TYPE_OBJECT:return actor.position if _can_mark(actor) else Vector2.INF
	var point=cmd.get("pos",cmd.get("p",cmd.get("point")))
	return point if point is Vector2 else Vector2.INF

func _route_known(u:SagaUnit,cast:Dictionary)->bool:
	if cast.get("veiled",false):return false
	return u._state!=SagaUnit.ST_CHASE or _can_mark(u._target)

# 多选点地到未探索区域时，绕路和集合席位会暴露未知地基。只画到玩家实际点击的位置。
# 追加指令开始执行时会清除本次点地凭证，队列中的显式标记仍按原命令绘制。
func _preview_ground_click(u:SagaUnit,cast:Dictionary)->bool:
	if not b.fog or u._state!=SagaUnit.ST_MOVE or u._march_id<=0 or not u.selected \
			or not u.manual_order_active or not u.mission_order_active or not cast.is_empty():return false
	return u.mission_order_target.is_finite() and not b.is_explored_world(u.mission_order_target) and b.selection.has(u)

func _ordinal(point:Vector2,number:int,kind:String,color:Color)->void:
	# One small ordinal in place of two stacked labels. The outline remains
	# distinct in a monochrome screenshot of an attack and a normal move.
	if kind=="attack":
		var corners:=PackedVector2Array([point+Vector2.UP*13.,point+Vector2.RIGHT*13.,
			point+Vector2.DOWN*13.,point+Vector2.LEFT*13.])
		paper.draw_colored_polygon(corners,Color(INK,.91))
		corners.append(corners[0])
		paper.draw_polyline(corners,color,1.5,true)
	else:
		paper.draw_circle(point,10.,Color(INK,.91),true,-1.,true)
		paper.draw_arc(point,10.,0.,TAU,24,color,1.5,true)
		if kind=="amove":
			for side in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
				paper.draw_line(point+side*8.,point+side*14.,color,1.5,true)
	_string(point,str(number),color,13)

func _marker_room(point:Vector2,kind:String,reserved:Array[Rect2])->Vector2:
	# Don't pin off-camera orders to the viewport edge. A repeated patrol or
	# focus order can share a projected point, so allow a short horizontal run.
	var shape:=Rect2(point-Vector2(14.,14.),Vector2(28.,28.))
	if kind not in ["attack","move","amove"]:shape=shape.grow_side(SIDE_TOP,13.)
	if not point.is_finite() or not paper.bounds.encloses(shape):return Vector2.INF
	for x in [0.,28.,56.,-28.,-56.]:
		var box:=Rect2(shape.position+Vector2(x,0.),shape.size)
		if not paper.bounds.encloses(box):continue
		var free:=true
		for prev in reserved:
			if prev.intersects(box):
				free=false
				break
		if free:
			reserved.append(box)
			return point+Vector2(x,0.)
	return Vector2.INF

func orders(u:SagaUnit)->void:
	if focus_reach>0.:
		if u==b._active:
			# Use the same caster position and range calculation as _aim().
			paper._ring(u.position,focus_reach,Color(WATER,.73),1.55,72)
	elif Settings.show_range_rings and b.selection.size()<=2 and u.atk_range>48. and b._ability_armed=="" and b._item_armed=="":
		var foot:Vector3=eye.display_anchor(u)
		paper._ring(Vector2(foot.x,foot.z)*16.,u.atk_range,Color(IVORY,.49),1.4,64)
	var origin:Vector2=eye.display_pixel(u,.1)
	var mask:=_footprint(u)
	if Settings.show_target_lines and _can_mark(u._target):
		_dash(origin,eye.display_pixel(u._target,.35),Color(RED,.89),1.7,7.,mask)
	if not Settings.show_command_queue:return
	if u.has_rally and u.is_building:
		var col:=TEAL if u.rally_kind=="wood" else GOLD
		var rally:Vector2=eye.pixel(u.rally,.18)
		_dash(origin,rally,col,1.65,8.,mask)
		_flag(rally,col)
		paper._ring(u.rally,15.,col,1.5,20)
	if u.is_building:return
	var start:=origin
	var current:=TEAL
	var intent:SagaUnit=null
	var icon:=""
	match u._state:
		SagaUnit.ST_AMOVE:
			current=Color("f1a575")
		SagaUnit.ST_GATHER:
			intent=u._gather_node
			icon="采"
			current=GOLD
		SagaUnit.ST_RETURN:
			intent=u._drop
			icon="交"
			current=GOLD
		SagaUnit.ST_BUILD:
			intent=u._build_site
			icon="建"
		SagaUnit.ST_REPAIR:
			intent=u._build_site
			icon="修"
		SagaUnit.ST_GARRISON:
			intent=u._garrison_dest
			icon="驻"
		SagaUnit.ST_FOLLOW:
			intent=u._follow_target
			icon="随"
			current=WATER
	var detail:=u==b._active or b.selection.size()<=1 or (b._touch_mode and b.selection.size()<=2)
	var walking:=not b._walk_casts.is_empty() or not b._walk_item_casts.is_empty()
	var cast:=approach(u) if walking else {}
	var veiled:=not _route_known(u,cast)
	var junction:=false
	var from:=u.position
	var click_only:=_preview_ground_click(u,cast)
	var first:=maxi(0,u._path_i)
	var limit:=first+1 if click_only else u._path.size()
	for i in range(first,limit):
		if veiled:break
		var dest:Vector2=u.mission_order_target if click_only else u._path[i]
		var entry:=Geometry.entry(from,dest,cast.goal,cast.reach) if not cast.is_empty() else Vector2.INF
		var finish:Vector2=eye.pixel(entry if entry.is_finite() else dest,.11)
		_dash(start,finish,Color(current,.78),1.45,6.,mask)
		start=finish
		if entry.is_finite():
			junction=detail and not b._touch_mode and _visible(start)
			break
		from=dest
	if _can_mark(intent):
		var end:Vector2=eye.display_pixel(intent,.58)
		_dash(start,end,Color(current,.68),1.4,5.,mask)
		start=end
		if u==b._active:_badge(end,icon,current)
	elif start!=origin and not junction and _visible(start):
		paper.draw_circle(start,4.2,INK,true,-1.,true)
		paper.draw_circle(start,3.1,current,true,-1.,true)
	if u._patrolling:
		var a:Vector2=eye.pixel(u._patrol_a,.16)
		var z:Vector2=eye.pixel(u._patrol_b,.16)
		_dash(a,z,WATER,1.5,6.,mask)
		_badge(a,"巡",WATER)
		_badge(z,"巡",WATER)
	if not detail:return
	if not cast.is_empty() and not veiled:
		var aim:Vector2=eye.pixel(cast.goal,.32)
		_dash(start,aim,WATER,1.6,7.,mask)
		if junction:
			# The blue targeting leg branches off the walk.  Mark the actual
			# handoff point before drawing subsequent orders from that point.
			paper.draw_circle(start,6.5,INK,true,-1.,true)
			paper.draw_arc(start,5.,0.,TAU,20,WATER,2.,true)
		_badge(aim,BADGES[cast.kind],WATER)
	if u._queue.is_empty():return
	var marks:Array=[]
	var reserved:Array[Rect2]=[]
	var count:=0
	for cmd in u._queue:
		if not cmd is Dictionary:continue
		var kind:=str(cmd.get("kind",""))
		var point:=queued_point(cmd)
		if not point.is_finite():continue
		var c:Vector2=eye.pixel(point,.34)
		var color:=RED if kind in ["attack","amove"] else (WATER if kind=="patrol" else GOLD)
		var line_start:=start.move_toward(c,7.) if junction and count==0 else start
		_dash(line_start,c,Color(color,.82),1.4,7.,mask)
		count+=1
		if count<=24:
			if b._touch_mode:
				_badge(c,BADGES.get(kind,"·"),color)
				_string(c+Vector2(0,-18),str(count),color,12)
			else:
				var at:=_marker_room(c,kind,reserved)
				if at.is_finite():
					if at!=c:
						paper.draw_line(c,at,INK,3.,true)
						paper.draw_line(c,at,color,1.,true)
					marks.append([at,count,kind,color])
		start=c
	# Paint after *all* route segments: a later waypoint can pass straight
	# through the first one even if their individual paths never cross.
	for mark in marks:
		if mark[2] in ["attack","amove","move"]:_ordinal(mark[0],mark[1],mark[2],mark[3])
		else:
			_badge(mark[0],BADGES.get(mark[2],"·"),mark[3])
			_string(mark[0]+Vector2(0,-18),str(mark[1]),mark[3],12)

func _tile(c:Vector2i,tint:Color,fade:float)->void:
	var center:=b.map.cell_to_world(c)
	var poly:=PackedVector2Array()
	for dir in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
		var pixel:Vector2=eye.pixel(center+dir*(GameMap.CELL*.495),.11)
		if pixel.x< -50000. or not pixel.is_finite():return
		poly.append(pixel)
	if Geometry2D.triangulate_polygon(poly).size()!=6:return
	paper.draw_colored_polygon(poly,Color(tint,fade))
	poly.append(poly[0])
	paper.draw_polyline(poly,Color(tint,.55),1.,true)

func _bubble(pointer:Vector2,upper:String,lower:String,hue:Color)->void:
	var f:Font=UITheme.locale_font()
	var w1:=f.get_string_size(upper,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x
	var w2:=f.get_string_size(lower,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x
	var box:=Vector2(ceili(maxf(w1,w2))+28,53 if not lower.is_empty() else 34)
	var edge:Vector2=paper.bounds.end
	var position:=pointer+Vector2(22,21)
	if position.x+box.x>edge.x-10:position.x=pointer.x-box.x-24.
	if position.y+box.y>edge.y-10:position.y=pointer.y-box.y-22.
	position=position.clamp(Vector2(8,8),edge-box-Vector2(8,8)).round()
	var rect:=Rect2(position,box)
	paper.draw_rect(rect,Color(INK,.94))
	paper.draw_rect(rect,Color(hue,.55),false,1.)
	paper.draw_rect(Rect2(position,Vector2(3,box.y)),hue)
	paper.draw_string(f,position+Vector2(14,22),upper,HORIZONTAL_ALIGNMENT_LEFT,-1,16,hue)
	if not lower.is_empty():paper.draw_string(f,position+Vector2(14,42),lower,HORIZONTAL_ALIGNMENT_LEFT,-1,14,IVORY)

func _building()->void:
	var plan:=b.placement_report()
	if plan.is_empty():return
	if not plan.visible:
		if plan.reason==Localize.text("超出地图"):_bubble(paper.pointer,plan.reason,"",RED)
		return
	var spec:Dictionary=plan.spec
	var color:=TEAL if plan.valid else RED
	var cell:Vector2i=plan.cell
	var half:int=plan.half
	var width:=float(GameMap.CELL)*(half+.5)
	for y in range(-half,half+1):
		for x in range(-half,half+1):
			var c:=cell+Vector2i(x,y)
			var ok:=b.map.is_open_cell(c)
			_tile(c,color if ok else RED,.095 if ok else .33)
	var loop:=PackedVector2Array()
	var corners:=[Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]
	for i in 4:
		for step in range(half*2+1):
			var side:Vector2=corners[i].lerp(corners[(i+1)%4],float(step)/(half*2.+1.))
			var p:Vector2=eye.pixel(plan.pos+side*width,.14)
			if p.x>=-50000.:loop.append(p)
	if loop.size()==4*(half*2+1):
		loop.append(loop[0])
		paper.draw_polyline(loop,Color(INK,.8),4.,true)
		paper.draw_polyline(loop,color,2.,true)
	var reach:=float(spec.get("range",spec.get("trigger_r",0.)))
	if reach>0. and Settings.show_range_rings:
		paper._ring(plan.pos,reach,Color(color,.86),1.9,72)
		if plan.trap:
			var area:=float(spec.get("effect",{}).get("radius",0.))
			if area>0. and absf(area-reach)>1.:paper._ring(plan.pos,area,Color(GOLD,.63),1.4,60)
	var text:="%s   金 %d   木 %d"%[Localize.text(str(spec.get("name",plan.key))),plan.gold,plan.wood]
	var reason:=str(plan.reason)
	if plan.valid:
		reason="布防 %.1f 秒"%float(spec.get("arm_t",1.)) if plan.trap else "%d × %d 格   %d 人施工"%[plan.size.x,plan.size.y,plan.builders.size()]
		reason+="   Shift 连放"
	_bubble(paper.pointer,text,reason,color)

func _charge_limit(caster:SagaUnit,origin:Vector2,dir:Vector2,distance:float)->float:
	# Match the fixed-step dash against static map clearance. The wall can
	# still move or be destroyed between the preview and the windup.
	if not caster._uses_defense_rules():distance=maxf(distance,.18*560.)
	if b.fog and not b.is_visible_world(origin+dir*distance):return distance
	if distance<=0. or b.map.body_open(origin,origin+dir*distance,caster.movement_profile,caster.radius):
		return distance
	var travel:=maxf(.01,560.*Engine.time_scale/float(Engine.physics_ticks_per_second))
	var low:=0
	var high:=ceili(distance/travel)
	while high>low+1:
		var mid:=(low+high)>>1
		if b.map.body_open(origin,origin+dir*(travel*mid),caster.movement_profile,caster.radius):
			low=mid
		else:high=mid
	if b.fog:
		# The last *valid* step may still be in sight at the edge of the
		# shroud. Also check the failed step and its clearance footprint.
		var a:=origin+dir*(travel*low)
		var z:=origin+dir*minf(distance,travel*high)
		var pad:=Vector2.ONE*caster.radius if b.map.clearance and caster.movement_profile=="land" else Vector2.ZERO
		var lo:=b.map.world_to_cell(a.min(z)-pad)
		var hi:=b.map.world_to_cell(a.max(z)+pad)
		for y in range(lo.y,hi.y+1):
			for x in range(lo.x,hi.x+1):
				if not b.is_visible_world(b.map.cell_to_world(Vector2i(x,y))):return distance
	return travel*low

func _known_spot(requested:Vector2,actual:Vector2)->Vector2:
	# A blocked tile in the fog could disclose the location of an unseen
	# building. Keep the nominal tile until both destinations are in sight.
	if b.fog and (not b.is_visible_world(requested) or not b.is_visible_world(actual)):
		return b.map.cell_to_world(b.map.world_to_cell(requested))
	return actual

# The cursor is a direction for some casts and a destination for others.
# Return the centre/extent that can actually be used at the projected origin.
func guide(caster:SagaUnit,spec:Dictionary,rank:int,origin:Vector2,point:Vector2)->Dictionary:
	var effect:Dictionary=spec.get("effect",{})
	var kind:=str(effect.get("active_kind",effect.get("kind","")))
	var area:=maxf(0.,float(spec.get("radius",effect.get("radius",0.))))
	var dir:=Geometry.direction(origin,point,caster.face_left)
	if kind=="sector_nuke":
		return {"shape":"sector","start":origin,"arc":Geometry.sector(origin,point,effect,area,caster.face_left)}
	if kind=="blink" or kind=="blink_shot":
		var landing:Vector2
		var damage:=float(effect.get("dmg",0.))>0.
		if kind=="blink_shot":
			var route:=Geometry.blink_shot(b.map,origin,point,effect,area,caster.face_left,caster.movement_profile)
			landing=_known_spot(route.end,route.landing)
			# Older custom spells can still opt in to a damaging flight path.
			if damage:
				return {"shape":"strip","start":origin,"dir":route.dir,"length":route.length,
					"half":float(effect.get("width",42.))*.5,"square":true,"landing":landing}
			area=0.
		else:
			landing=Geometry.blink(b.map,origin,point,effect,caster.movement_profile)
			if b.fog and landing!=origin:landing=_known_spot(Geometry.blink_limit(origin,point,effect),landing)
			if damage and effect.get("along_path",false) and not landing.is_equal_approx(origin):
				return {"shape":"strip","start":origin,"dir":origin.direction_to(landing),
					"length":origin.distance_to(landing),"half":area,"square":false,"landing":landing}
		return {"shape":"jump","start":origin,"landing":landing,"radius":area if damage else 0.}
	if kind=="ward":
		return {"shape":"ward","at":_known_spot(point,Geometry.open_center(b.map,point,"land")),"radius":float(effect.get("ward_radius",200.))}
	if kind=="chrono" and effect.has("radius_ranks"):
		area=float(b._pick(effect.radius_ranks,rank))
	if kind=="ice_wall":
		var field:=b.ice_geometry(caster,effect,rank,point)
		var base:Vector2=field.center
		if not origin.is_equal_approx(caster.position):
			base=origin+dir*clampf(origin.distance_to(point),40.,float(effect.get("range",170.)))
		var right:Vector2=field.dir*field.half_len
		return {"shape":"strip","start":base-right,"dir":field.dir,"length":right.length()*2.,
			"half":24.,"square":true,"arrows":false,"duration":field.duration}
	if kind in ["line_nuke","beast_stampede","fissure","charge","pull","fire_line","hook","meteor"] \
			or (kind=="bolt" and not effect.get("homing",true)):
		var width_default:=48.
		var length_default:=area
		match kind:
			"beast_stampede":
				length_default=320.
				width_default=120.
			"fissure":
				length_default=320.
				width_default=40.
			"pull":width_default=70.
			"fire_line":length_default=300.
			"hook":
				length_default=300.
				width_default=26.
			"bolt":
				origin+=Vector2(0.,-10.)
				length_default=520.
				width_default=40.
			"meteor":
				origin+=dir*(caster.radius+40.)
				length_default=600.
				width_default=96.
			"charge":
				if origin.distance_to(point)>=.01:dir=origin.direction_to(point)
				width_default=54.
		var length:=float(effect.get("len",length_default))
		var half:=float(effect.get("width",width_default))*.5
		if kind=="charge":length=_charge_limit(caster,origin,dir,float(effect.get("dist",200.)))
		if kind=="fire_line":half=float(effect.get("patch_r",60.))
		return {"shape":"strip","start":origin,"dir":dir,"length":length,"half":half,
			"square":kind in ["line_nuke","beast_stampede","fissure","pull"]}
	return {"shape":"area","at":point,"radius":area}

func _dot(point:Vector2,tone:Color)->void:
	var at:Vector2=eye.pixel(point,.12)
	if not paper.bounds.has_point(at):return
	paper.draw_circle(at,4.1,INK,true,-1.,true)
	paper.draw_circle(at,2.5,tone,true,-1.,true)

func _paint_guide(form:Dictionary,tone:Color)->void:
	match form.shape:
		"sector":paper._sector_hint(form.start,form.arc,tone)
		"strip":
			if form.length>.01 and form.half>0.:
				paper._path_hint(form.start,form.start+form.dir*form.length,form.length,form.half,tone,form.square,form.get("arrows",true))
			else:
				paper._ring(form.start,12.,RED,2.,24)
		"jump":
			_dash(eye.pixel(form.start,.12),eye.pixel(form.landing,.12),Color(tone,.8),1.5,8.)
			if form.radius>0.:paper._ring(form.landing,form.radius,tone,2.,48)
		"ward","area":
			paper._ring(form.at,maxf(form.radius,14.),tone,2.,62)
			if form.shape=="ward":paper._ring(form.at,11.,GOLD,1.55,24)
			_dot(form.at,tone)
	if form.has("landing"):
		paper._ring(form.landing,14.,GOLD,2.,24)
		_dot(form.landing,GOLD)

func _aim(point:Vector2,order:Vector2)->void:
	var item:=not b._item_armed.is_empty()
	var caster:=b._item_caster if item else b._ability_caster
	if not is_instance_valid(caster):return
	var def:=b.item_def(b._item_armed) if item else b.ability_def(b._ability_armed)
	var raw:Dictionary=def.get("active",{}) if item else def
	var reach:=b.item_cast_range(raw) if item else b.ability_cast_range(caster,raw)
	var spec:=raw if item else b._scaled_ability(raw,b._hero_rb(caster),b._hero_db(caster))
	var effect:Dictionary=spec.get("effect",{})
	var kind:=str(effect.get("active_kind",effect.get("kind","")))
	var rank:=1
	if not item and b._ability_slot<caster.slot_count():rank=int(caster.ability_slots[b._ability_slot].rank)
	var target:SagaUnit
	var hint:=""
	var legal:=true
	var unit_spell:bool=spec.get("target","point")=="unit"
	if unit_spell:
		var team:=str(spec.get("unit_team","enemy"))
		var hit=b.overlay.pointer_actor
		target=b._armed_unit_at(order,team) if b._touch_mode else b._armed_unit_at(order,team,true,hit if is_instance_valid(hit) else null)
		if not is_instance_valid(target):
			legal=false
			hint="请选择敌将" if spec.get("hero_only",false) else ("请选择友军" if spec.get("unit_team")=="ally" else "请选择目标")
		else:
			point=target.position
			if spec.get("hero_only",false) and not target.is_hero:
				legal=false
				hint="只能选择敌将"
			elif spec.get("combat_only",false) and (target.is_building or target.is_resource or target.is_captive):
				legal=false
				hint="只能选择作战单位"
	elif not b.valid_cast_ground(paper.pointer,point):
		legal=false
		hint=Localize.text("没有有效目标")
	var source:=caster.position
	var dist:=source.distance_to(point)
	var beyond:=is_finite(reach) and dist>reach and legal
	var tone:=RED if not legal else (GOLD if beyond else WATER)
	var origin:=point.move_toward(source,reach) if beyond else source
	if is_finite(reach) and reach>0. and Settings.show_range_rings:
		paper._ring(source,reach,Color(WATER,.7),1.55,72)
	if beyond:
		hint="超出范围，接近后施放"
		_dash(eye.pixel(source,.28),eye.pixel(origin,.28),GOLD,1.65,6.,_footprint(caster))
		paper._ring(origin,10.,GOLD,1.7,22)
	var area:=maxf(0.,float(spec.get("radius",effect.get("radius",0.))))
	if unit_spell:
		_dash(eye.pixel(origin,.35),eye.pixel(point,.35),tone,1.85,6.,_footprint(caster))
		var r:=target.radius+5. if is_instance_valid(target) else 14.
		paper._ring(point,maxf(r,14.),tone,2.,26)
		if is_instance_valid(target):
			if hint=="" and b._touch_mode:hint=Localize.text(target.display_name)
			if area>r+10.:paper._ring(point,area,Color(tone,.61),1.75,56)
	elif legal:
		var form:=guide(caster,spec,rank,origin,point)
		_paint_guide(form,tone)
		if kind=="ice_wall" and hint.is_empty():hint="横向阻路  %.1f 秒"%float(form.duration)
		if kind=="charge" and hint.is_empty():hint="蓄势 %.1f 秒"%float(effect.get("windup",1.))
	# A target, a short-lived command card state and a redundant floating
	# name compete for the same space. Keep the prompt for actionable states.
	if b._touch_mode or not hint.is_empty():
		_bubble(paper.pointer,Localize.text(str(def.get("name",""))),hint,tone)

func target()->void:
	if not b.is_armed() or not paper.bounds.has_point(paper.pointer) or b.get_tree().paused:return
	if not b._touch_mode and b.get_viewport().gui_get_hovered_control()!=null:return
	if b._build_armed!="" or b._trap_armed!="":
		_building()
		return
	var snap:=b._touch_mode and not b._patrol_armed and b._field_order_armed!="move"
	var order:=b.pointer_point(paper.pointer,snap)
	var pos:=b.to_logic(order)
	if b._ability_armed!="" or b._item_armed!="":
		_aim(pos,order)
		return
	var text:=""
	var hue:=TEAL
	var actor=b.overlay.hover_unit
	if not _can_mark(actor):actor=null
	if not b._touch_mode and actor:pos=actor.position
	if b._repair_armed:
		var building:SagaUnit=b._damaged_building_at(order) if b._touch_mode else actor
		if is_instance_valid(building):
			text="维修 · "+Localize.text(building.display_name)
			hue=GOLD
		else:
			text="请选择受损的己方建筑"
			hue=RED
	elif b._garrison_armed:
		var destination:SagaUnit=b._garrisonable_at(order) if b._touch_mode else actor
		if is_instance_valid(destination):
			text="进驻 %d / %d"%[destination.passengers.size(),destination.garrison_cap]
		else:
			text="请选择可进驻的建筑"
			hue=RED
	elif b._patrol_armed:
		text="巡逻终点"
		if is_instance_valid(b._active):
			_dash(eye.pixel(b._active.position,.25),eye.pixel(pos,.25),WATER,1.5,6.,_footprint(b._active))
	elif b._amove_armed:
		hue=RED
		if b._touch_mode or not is_instance_valid(actor):text="攻击移动"
	elif b._field_order_armed=="follow":
		text="跟随友军"
		hue=WATER if b._touch_mode or is_instance_valid(actor) else RED
	elif b._field_order_armed=="move":text="移动"
	paper._ring(pos,17.,hue,2.,28)
	if not text.is_empty():_bubble(paper.pointer,text,"",hue)

func _brief(u:SagaUnit)->String:
	if u._hex_t>0.:return "幻化"
	for status in STOPS:
		if float(u.get(status[0]))>0.:return status[1]
	if u._charge_t>0.:return "蓄势 %.1f"%u._charge_t
	if u._channel_t>0.:return "引导 %.1f"%u._channel_t
	if u._invis_t>0.:return "隐身"
	if u._phys_immune_t>0. or u._charge_phys_immune:return "护身"
	if u._lin_guard_t>0.:return "架势"
	if u._drunk_t>0.:return "酒劲"
	if u._lin_spear_t>0. and u._lin_spear_stacks>0:return "枪势 %d"%u._lin_spear_stacks
	if u._shield_t>0. and u._shield>0.:return "护盾 %d"%ceili(u._shield)
	return ""

func _meter(head:Vector2,rate:float,hue:Color,span:=61.)->void:
	var pos:Vector2=(head+Vector2(-span*.5,1.)).round()
	paper.draw_rect(Rect2(pos-Vector2.ONE,Vector2(span+2,5)),Color(INK,.93))
	paper.draw_rect(Rect2(pos,Vector2(span*clampf(rate,0.,1.),3)),hue)

func caption(u:SagaUnit,head:Vector2,important:bool,focused:bool)->String:
	if not rehearsal:return ""
	if u.faction==SagaUnit.FACTION_GUAN and (b.fog and not b.is_visible_world(u.position)):return ""
	if u.is_resource:return ""
	var more:=""
	if u.has_meta("fleet"):
		return ["进泊","掩护","返航"][clampi(int(u.get_meta("fleet")),0,2)]
	if u.is_building and u.faction==SagaUnit.FACTION_LIANG:
		if u.is_constructing:
			more="待开工" if u._pending_build else "施工 %d%%"%floori(100.*u.build_progress/maxf(.01,u.build_time))
			if u.has_meta("awaiting_site"):more=Localize.text("工地拥堵")
			if not Settings.show_healthbars:_meter(head,u.build_progress/maxf(.01,u.build_time),GOLD)
		elif not u._research_key.is_empty():
			var tech:Dictionary=Defs.TECHS.get(u._research_key,{})
			var time:=float(tech.get("time",25.))
			_meter(head,1.-u._research_t/maxf(.01,time),WATER)
			if focused:more="%s %d秒"%[Localize.text(str(tech.get("name","研究"))),ceili(u._research_t)]
		elif not u._train_queue.is_empty():
			var key:String=u._train_queue[0]
			var time:=b.train_time_for(key)
			_meter(head,1.-u._train_t/maxf(.01,time),GOLD)
			if focused:
				more="%s %d秒"%[Localize.text(str(b._defs.get(key,{}).get("name","招募"))),ceili(u._train_t)]
				if u._train_queue.size()>1:more+=" +%d"%(u._train_queue.size()-1)
		if u.garrison_cap>0 and not u.passengers.is_empty():
			if focused:more+=(" " if not more.is_empty() else "")+"驻 %d/%d"%[u.passengers.size(),u.garrison_cap]
			elif not u.is_constructing:_string(head+Vector2(0,-17),"驻 %d"%u.passengers.size(),GOLD,13)
	if u._cast_t>0.:
		if u.is_hero or important:_meter(head,1.-u._cast_t/maxf(.01,u._cast_dur),GOLD if u.faction==0 else RED)
		for event in b._pending_casts:
			if event.get("caster")!=u:continue
			var slot:int=event.get("slot",-1)
			if slot>=0 and slot<u.slot_count():
				var title:=str(b.ability_def(u.ability_slots[slot].id).get("name","施法"))
				return Localize.text(title)
	elif u._charge_t>0.:
		var stats:Dictionary=b.ability_def(u._charge_ability_id).get("effect",{})
		_meter(head,1.-u._charge_t/maxf(.01,float(stats.get("windup",1.))),GOLD if u.faction==0 else RED)
	if u.is_worker and focused and more.is_empty():
		if u._carry_amt>0.:more=("金" if u._carry_kind=="gold" else "木")+str(ceili(u._carry_amt))
		elif u._state==SagaUnit.ST_REPAIR:more="维修"
		elif u._state==SagaUnit.ST_BUILD:more="建造"
		elif u._state==SagaUnit.ST_GATHER and is_instance_valid(u._gather_node):
			more="伐木" if u._gather_node.res_kind=="wood" else "采金"
	if not more.is_empty():return more
	if u.is_hero or important:
		var status:=_brief(u)
		if not status.is_empty():return status
		if u.hidden_in_reeds:return "隐蔽"
		if focused and not u.is_building:
			if u._patrolling:return "巡逻"
			if u._hold_order_active:return "据守"
			if u.is_hero and u.auto_micro and u.faction==0 and Settings.auto_micro_level>0:return "托管"
	return ""
