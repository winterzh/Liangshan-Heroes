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
const Surface=preload("res://chronicle/defense/aim_surface.gd")
const Sight=preload("res://chronicle/trials/stars/sight.gd")
var surface:Surface
var trial:=false
var label_tile:StyleBoxFlat

func _hidden()->void:
	if surface and not paper.is_visible_in_tree():surface.clear()

func finish()->void:
	if surface:surface.finish()

func receipt()->bool:
	if not surface or b.overlay.order_kind not in ["move","attack","amove"]:return false
	var point:=b.to_logic(b._click_fx_pos)
	var size:=13.5
	if b.overlay.order_kind=="attack":
		var actor=b.overlay.order_actor
		if not _can_mark(actor) or not actor.story_outcome.is_empty():return true
		point=actor.position
		size=clampf(paper.stage.dimensions(actor).x*24.,16.,76.)
	surface.receipt(point,size,b.overlay.order_kind,b._click_fx_t)
	return true


func setup(layer)->void:
	paper=layer
	b=layer.b
	eye=layer.eye
	trial=b.level.id()=="gauntlet"
	if is_instance_valid(layer.stage) and is_instance_valid(layer.stage.cues):
		surface=Surface.new()
		layer.add_child(surface)
		surface.bind(layer.stage)
		layer.visibility_changed.connect(_hidden)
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
	if surface:surface.begin()
	focus_reach=b.hud.card_reach() if is_instance_valid(b.hud) else .0
	if trial:focus_reach=paper.stage.aim_sample.get("hover",.0)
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
			return {"goal":point,"reach":reach,"kind":"item" if item else "ability","slot":int(wc.get("slot",-1)),"actor":target}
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

func _travelling(u:SagaUnit,cast:Dictionary,source:Vector2)->void:
	var slot:int=cast.slot
	var id:String=u.ability_slots[slot].id
	var spec:=b._scaled_ability(b.ability_def(id),b._hero_rb(u),b._hero_db(u))
	var point:Vector2=cast.goal
	var prev:=surface.intensity
	surface.intensity=.54
	surface.reticle(source,10.,Surface.HONEY,false)
	if is_instance_valid(cast.actor):
		surface.beam(source,point,Surface.HONEY)
		surface.reticle(point,maxf(14.,cast.actor.radius+5.),Surface.HONEY)
	else:
		var form:=guide(u,spec,u.ability_slots[slot].rank,source,point)
		_paint_guide(u,form,point,spec.get("effect",{}),Surface.HONEY,id)
	surface.intensity=prev

func orders(u:SagaUnit)->void:
	var walking:=not b._walk_casts.is_empty() or not b._walk_item_casts.is_empty()
	var cast:=approach(u) if walking else {}
	var forecast:bool=surface!=null and u==b._active and u.is_hero and b.selection.size()<=2 and cast.get("kind","")=="ability"
	if focus_reach>0.:
		if u==b._active:
			# Use the same caster position and range calculation as _aim().
			if surface:surface.radius(u.position,focus_reach)
			else:paper._ring(u.position,focus_reach,Color(WATER,.73),1.55,72)
	elif cast.is_empty() and Settings.show_range_rings and b.selection.size()<=2 and u.atk_range>48. and b._ability_armed=="" and b._item_armed=="":
		var hover:SagaUnit=b.overlay.hover_unit if is_instance_valid(b.overlay.hover_unit) else null
		var reach:=u.atk_range+u.radius
		if _can_mark(hover) and b._projected_enemy(hover):reach=u.strike_reach(hover)
		if surface:surface.radius(u.position,reach,Surface.IVORY,Vector2.INF,true)
		else:paper._ring(u.position,reach,Color(IVORY,.49),1.4,64)
	var origin:Vector2=eye.display_pixel(u,.1)
	var mask:=_footprint(u)
	# 追击时一条线足够。直路只见红线，有转弯才沿寻路节点折过去。
	var pursuit:=false
	var turns:=false
	var pinpoint:=false
	if Settings.show_target_lines and _can_mark(u._target):
		if surface and u.is_hero and b.selection.size()<=2:
			pursuit=u._state==SagaUnit.ST_CHASE and not u._patrolling
			turns=pursuit and Settings.show_command_queue and u._path.size()-maxi(0,u._path_i)>1 and b._walk_casts.is_empty() and b._walk_item_casts.is_empty()
			if not turns and b._ability_armed.is_empty() and b._item_armed.is_empty():
				surface.beam(u.position,u._target.position,Surface.DENY,false,.71)
		else:_dash(origin,eye.display_pixel(u._target,.35),Color(RED,.89),1.7,7.,mask)
	if trial and surface and u==b._active and paper.stage.expedition:
		var sim=paper.stage.expedition
		if sim.focus and _can_mark(sim.focus.unit) and (b._ability_armed.is_empty() or sim.focus.unit!=b.overlay.hover_unit):
			var flagged:SagaUnit=sim.focus.unit
			var pulse:bool=b.overlay.order_kind=="attack" and b.overlay.order_actor==flagged
			var reveal:=1.-smoothstep(.0,.17,b._click_fx_t) if pulse else 1.
			if reveal>0.:surface.put(Surface.FOCUS,flagged.position,flagged.position,clampf(paper.stage.dimensions(flagged).x*23.,16.,72.),Surface.DENY,.9*reveal)
		if sim.point.is_finite():
			pinpoint=true
			if b._click_fx_t<=.0:
				var end:Vector2=sim.Board.logic(sim.point)
				surface.reticle(end,10.,Surface.JADE,false,.82)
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
	var veiled:=not _route_known(u,cast)
	var junction:=false
	var handoff:=Vector2.INF
	var from:=u.position
	var click_only:=_preview_ground_click(u,cast)
	var first:=maxi(0,u._path_i)
	var limit:=first+1 if click_only else u._path.size()
	for i in range(first,limit):
		if veiled:break
		var dest:Vector2=u.mission_order_target if click_only else u._path[i]
		var entry:=Geometry.entry(from,dest,cast.goal,cast.reach) if not cast.is_empty() else Vector2.INF
		var finish:Vector2=eye.pixel(entry if entry.is_finite() else dest,.11)
		if forecast:
			if not b.is_armed():surface.beam(from,entry if entry.is_finite() else dest,Surface.HONEY,true,.79)
		elif pursuit and cast.is_empty():
			if turns and b._ability_armed.is_empty() and b._item_armed.is_empty():
				var last:=i==limit-1
				var stop:Vector2=u._target.position if last else dest
				surface.beam(from,stop,Surface.DENY,not last,.71 if last else .58)
		elif pinpoint and cast.is_empty() and u._state in [SagaUnit.ST_MOVE,SagaUnit.ST_AMOVE]:
			surface.beam(from,dest,Surface.JADE if u._state==SagaUnit.ST_MOVE else Surface.HONEY,true,.78)
		else:_dash(start,finish,Color(current,.78),1.45,6.,mask)
		start=finish
		if entry.is_finite():
			handoff=entry
			junction=detail and not b._touch_mode and _visible(start)
			break
		from=dest
	if _can_mark(intent):
		var end:Vector2=eye.display_pixel(intent,.58)
		_dash(start,end,Color(current,.68),1.4,5.,mask)
		start=end
		if u==b._active:_badge(end,icon,current)
	elif not forecast and start!=origin and not junction and _visible(start) and (not cast.is_empty() or not (pursuit or pinpoint)):
		paper.draw_circle(start,4.2,INK,true,-1.,true)
		paper.draw_circle(start,3.1,current,true,-1.,true)
	if u._patrolling:
		var a:Vector2=eye.pixel(u._patrol_a,.16)
		var z:Vector2=eye.pixel(u._patrol_b,.16)
		_dash(a,z,WATER,1.5,6.,mask)
		_badge(a,"巡",WATER)
		_badge(z,"巡",WATER)
	if not detail:return
	if forecast and not veiled:
		if not handoff.is_finite():handoff=cast.goal.move_toward(u.position,cast.reach)
		if not b.is_armed():_travelling(u,cast,handoff)
	elif not cast.is_empty() and not veiled:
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

# 以投影后的一串截面估算招式本体。长墙沿法线让位，圆形落点会把贴边的提示推到一旁。
func _reserve_aim(form:Dictionary)->Array[Rect2]:
	var gaps:Array[Rect2]=[]
	if form.is_empty():return gaps
	var dots:=[Vector2.ZERO]
	var span:=.0
	match form.shape:
		"strip":
			dots.clear()
			span=form.half
			for n in 9:dots.append(form.start+form.dir*(form.length*n/8.))
		"ward","area":
			dots[0]=form.at
			span=form.radius
		"jump":
			dots[0]=form.landing
			span=form.radius
		_:return gaps
	for p:Vector2 in dots:
		var at:Vector2=eye.pixel(p,.15)
		if not at.is_finite() or not paper.bounds.grow(128.).has_point(at):continue
		var edge:=Rect2(at,Vector2.ZERO)
		for i in 8:edge=edge.expand(eye.pixel(p+Vector2.from_angle(i*TAU/8.)*span,.15))
		gaps.append(edge.grow(5.))
	return gaps

func _bubble(pointer:Vector2,upper:String,lower:String,hue:Color,form:Dictionary={})->void:
	var f:Font=UITheme.locale_font()
	var w1:=f.get_string_size(upper,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x
	var w2:=f.get_string_size(lower,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x
	var box:=Vector2(ceili(maxf(w1,w2))+28,53 if not lower.is_empty() else 34)
	var edge:Vector2=paper.bounds.end
	var offset:=Vector2(23,24)
	var low:=Vector2(8,8)
	var high:=edge-box-low
	var position:Vector2=(pointer+offset).clamp(low,high)
	var busy:Array[Rect2]=[]
	if trial:
		var hud=paper.stage.get_parent().hud
		for area in hud._blocked_labels():
			busy.append(hud.get_global_transform_with_canvas()*area)
	elif is_instance_valid(b.hud) and is_instance_valid(b.hud.msg_box) and b.hud.msg_box.is_visible_in_tree():
		busy.append(b.hud.msg_box.get_global_rect())
	if paper.hover_bar.has_area():busy.append(paper.hover_bar.grow_individual(6.,25.,6.,15.))
	var gaps:=_reserve_aim(form)
	if not gaps.is_empty():gaps.append(Rect2(pointer-Vector2.ONE*33.,Vector2.ONE*66.))
	var best:=INF
	for shift in ([.0,28.,62.,93.] if not gaps.is_empty() else [.0]):
		if best<=shift*4.:break
		for turn in [Vector2(1,1),Vector2(-1,1),Vector2(1,-1),Vector2(-1,-1)]:
			var v:Vector2=pointer+(offset+Vector2.ONE*shift)*turn+box*(turn-Vector2.ONE)*.5
			var candidate:=Rect2(v.clamp(low,high),box)
			var cost:float=candidate.position.distance_to(v)*4.+shift*4.
			if candidate.grow(10.).has_point(pointer):cost+=24000.
			for zone in busy:cost+=candidate.grow(5.).intersection(zone).get_area()*2.
			for gap in gaps:cost+=candidate.intersection(gap).get_area()*.66
			if cost<best:
				position=candidate.position
				best=cost
			if cost==.0:break
	position=position.round()
	var rect:=Rect2(position,box)
	if not label_tile:
		label_tile=StyleBoxFlat.new()
		label_tile.bg_color=Color("0b2223eb")
		label_tile.set_border_width_all(1)
		label_tile.set_corner_radius_all(6)
		label_tile.shadow_size=3
		label_tile.shadow_color=Color("100f0991")
	label_tile.border_color=Color(hue,.63)
	paper.draw_style_box(label_tile,rect)
	paper.draw_line(position+Vector2(3,8),position+Vector2(3,box.y-8),hue,2.,true)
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

func _rune(caster:SagaUnit,slot:int)->bool:
	if not trial or not paper.stage.expedition:return false
	return slot in paper.stage.expedition.arts._runes.get(caster.key,[])

func _potential()->Array:
	# 只枚举已显形者。严禁让雾里的近邻或伏兵通过指示器泄露位置。
	var visible:=[]
	for actor in b.units:
		if b._projected_enemy(actor) and _can_mark(actor):visible.append(actor)
	return visible

func _chain(point:Vector2,effect:Dictionary,ink:int)->void:
	var pool:=_potential()
	var visited:={}
	var from:=point
	var reach:=INF
	var jumps:=mini(12,int(effect.get("jumps",4)))
	surface.reticle(point,10.,ink,false,.83)
	for i in jumps:
		var foe:=b._nearest_foe_to(from,SagaUnit.FACTION_GUAN,visited,reach,pool)
		if not is_instance_valid(foe):break
		visited[foe.get_instance_id()]=true
		var r:=maxf(13.,foe.radius+4.)
		var strength:=1.-.46*float(i)/maxi(1,jumps-1)
		var hue:=ink if i==0 else Surface.IRIS
		surface.put(Surface.LINK,from,foe.position,4.,hue,strength)
		if i==0:surface.reticle(foe.position,r,hue)
		else:surface.put(Surface.SHARD,foe.position,foe.position,r*.83,hue,.7*strength)
		from=foe.position
		reach=float(effect.get("jump",150.))

func _struck(form:Dictionary,p:Vector2,r:float,branches:int,flank:float)->bool:
	for i in branches:
		var turn:=TAU*i/branches if branches>1 else .0
		if branches==3:turn=[.0,-.37,.37][i]
		var direction:Vector2=form.dir.rotated(turn)
		var extent:float=form.length*(1. if i==0 else flank)
		if form.square:
			if b._in_capsule(form.start,direction,extent,form.half+r,p):return true
		else:
			var near:=Geometry2D.get_closest_point_to_segment(p,form.start,form.start+direction*extent)
			if near.distance_to(p)<=form.half+r:return true
	return false

func _strips(caster:SagaUnit,form:Dictionary,point:Vector2,effect:Dictionary,hue:int,travelling:String)->String:
	var ability:=b._ability_armed if travelling.is_empty() else travelling
	var branches:=int(effect.get("rays",1))
	var flank:=float(effect.get("flank_length",1.))
	match ability:
		"zhang_qing_q":
			if trial and caster.encounter!=null:
				var verse=caster.encounter.glyphs.verses.get(caster.key)
				if verse and verse.u==caster:
					for leg in verse.preview(form,_potential()):
						surface.line(leg,Surface.IRIS if leg.bounced else hue,.9)
						surface.reticle(leg.end,12. if leg.impact else 8.,Surface.HONEY if leg.impact else hue,false,.94)
					return ""
		"lin_thrust":
			if _rune(caster,1):branches=4
		"wu_yong_q":
			if _rune(caster,0):branches=3
		"gong_slow":
			if _rune(caster,1):
				var row:Dictionary=paper.stage.expedition._by_id.get(caster.entity_id,{})
				var cloud:Dictionary=row.get("state",{}).get("rain",{})
				var core:Vector2=cloud.dot.pos if not cloud.is_empty() and cloud.dot.t>.0 else point
				# 原招向前扫过，四支附加兽潮从外往里走。中心圆只表示半秒后牵引。
				surface.put(Surface.CONVERGE,core,core+Vector2.RIGHT*210.,float(effect.get("width",120.))*.5,Surface.IRIS,.92)
				surface.put(Surface.AREA,core,core,192.,Surface.IRIS,.49)
	if ability=="wu_yong_q" and branches==3:surface.put(Surface.AREA,point,point,120.,Surface.IRIS,.47)
	if ability=="gong_icewall" and trial and not b.fog:
		var origin:Vector2=form.start+form.dir*form.length*.5
		var cells:=b.ice_cells(origin,form.dir,form.length*.5)
		surface.line(form,hue,.58)
		for cell in cells:
			var at:=b.map.cell_to_world(cell)
			surface.put(Surface.ICE,at,at,GameMap.CELL*.455,Surface.IRIS,.955)
		return ""
	surface.line(form,hue,1.,branches,flank)
	if not travelling.is_empty() or not form.get("arrows",true):return ""
	# 方向点可以超出实际锋线。按真实判定只画一枚准星，未及目标时让琥珀双弧保持开口。
	if effect.get("kind","") in ["line_nuke","fissure","pull","beast_stampede"]:
		var victim=b.overlay.pointer_actor if trial else eye.pick_actor(paper.pointer)
		if _can_mark(victim) and b._projected_enemy(victim):
			var r:float=maxf(victim.radius+5.,12.)
			if not _struck(form,victim.position,victim.radius,branches,flank):
				surface.put(Surface.SHARD,victim.position,victim.position,r,Surface.HONEY,.83)
				return "只定方向，目标在招式之外"
			surface.reticle(victim.position,r,Surface.ALLY)
			return ""
	if not form.has("landing"):surface.reticle(point,9.6,hue,false,1.)
	return ""

func _unit_mark(caster:SagaUnit,target:SagaUnit,origin:Vector2,point:Vector2,area:float,hue:int)->void:
	var r:=maxf(14.,target.radius+5.) if is_instance_valid(target) else 14.
	if is_instance_valid(target):r=maxf(r,minf(70.,paper.stage.dimensions(target).x*22.))
	if hue!=Surface.DENY:surface.beam(origin,point,hue)
	surface.reticle(point,r,hue)
	if not is_instance_valid(target) or hue==Surface.DENY:return
	if area>r+10.:surface.put(Surface.AREA,point,point,area,hue,.57)
	if b._ability_armed=="hu_sanniang_w" and _rune(caster,0):
		var foes:=_potential()
		foes.erase(target)
		foes.sort_custom(func(a,c):return point.distance_squared_to(a.position)<point.distance_squared_to(c.position))
		for foe in foes.slice(0,4):
			if foe.position.distance_to(point)>192.:break
			surface.put(Surface.LINK,point,foe.position,4.,Surface.IRIS,.75)
			surface.put(Surface.SHARD,foe.position,foe.position,maxf(10.,foe.radius+2.),Surface.IRIS,.58)

func _paint_guide(caster:SagaUnit,form:Dictionary,point:Vector2,effect:Dictionary,hue:int,travelling:="")->String:
	var tip:=""
	match form.shape:
		"sector":
			surface.put(Surface.SECTOR,form.start,form.start+form.arc.dir*16.,form.arc.reach,hue,1.,form.arc.half_angle/PI)
		"strip":
			tip=_strips(caster,form,point,effect,hue,travelling)
		"jump":
			surface.beam(form.start,form.landing,hue)
			if form.radius>0.:surface.put(Surface.AREA,form.landing,form.landing,form.radius,hue)
		"ward","area":
			if effect.get("kind","")=="chain_nuke":
				_chain(point,effect,hue)
			elif form.radius>12.:
				surface.put(Surface.AREA,form.at,form.at,form.radius,hue)
				if form.shape=="ward":surface.reticle(form.at,12.,Surface.HONEY)
			else:surface.reticle(form.at,13.,hue,false)
	if form.has("landing"):surface.reticle(form.landing,14.,hue)
	return tip

func _aim(point:Vector2,order:Vector2)->void:
	var item:=not b._item_armed.is_empty()
	var caster:=b._item_caster if item else b._ability_caster
	if not is_instance_valid(caster) or not surface:return
	var def:=b.item_def(b._item_armed) if item else b.ability_def(b._ability_armed)
	var raw:Dictionary=def.get("active",{}) if item else def
	var reach:=b.item_cast_range(raw) if item else b.ability_cast_range(caster,raw)
	var spec:=raw if item else b._scaled_ability(raw,b._hero_rb(caster),b._hero_db(caster))
	var effect:Dictionary=spec.get("effect",{})
	var kind:=str(effect.get("active_kind",effect.get("kind","")))
	var rank:=1
	if not item and b._ability_slot<caster.slot_count():rank=int(caster.ability_slots[b._ability_slot].rank)
	var target:SagaUnit
	var sketch:Dictionary={}
	var hint:=""
	var legal:=true
	var unit_spell:bool=spec.get("target","point")=="unit"
	if unit_spell:
		var team:=str(spec.get("unit_team","enemy"))
		var hit=b.overlay.pointer_actor
		target=b._armed_unit_at(order,team) if b._touch_mode and not trial else b._armed_unit_at(order,team,true,hit if is_instance_valid(hit) else null)
		if not is_instance_valid(target):
			legal=false
			hint="请选择敌将" if spec.get("hero_only",false) else ("请选择友军" if team=="ally" else "请选择目标")
		else:
			point=target.position
			hint=b.cast_target_error(caster,target,spec)
			legal=hint.is_empty()
	elif not trial and not b.valid_cast_ground(paper.pointer,point):
		legal=false
		hint=Localize.text("没有有效目标")
	var source:=caster.position
	var dist:=source.distance_to(point)
	var beyond:=is_finite(reach) and dist>reach and legal
	var hue:=Surface.DENY if not legal else (Surface.HONEY if beyond else Surface.JADE)
	var tone:=RED if not legal else (GOLD if beyond else TEAL)
	var origin:=point.move_toward(source,reach) if beyond else source
	if is_finite(reach) and reach>0. and Settings.show_range_rings:
		surface.radius(source,reach,Surface.HONEY if beyond else Surface.JADE,point)
	if beyond:
		hint="超出范围，接近后施放"
		surface.beam(source,origin,Surface.HONEY,true)
		surface.reticle(origin,11.,Surface.HONEY,false)
	var area:=maxf(0.,float(spec.get("radius",effect.get("radius",0.))))
	if unit_spell:
		_unit_mark(caster,target,origin,point,area,hue)
		if is_instance_valid(target) and hint.is_empty() and b._touch_mode:hint=Localize.text(target.display_name)
	elif legal:
		var rule=null
		if trial and not item and caster.encounter!=null:
			rule=caster.encounter.glyphs.verses.get(caster.key)
			if rule and rule.u!=caster:rule=null
			if rule and rule.has_method("point_for"):point=rule.point_for(b._ability_slot,point)
			if rule and b._ability_slot==1 and rule.has_method("windup_shape"):
				effect=rule.windup_shape(effect)
				spec=spec.duplicate()
				spec.effect=effect
		var form:=guide(caster,spec,rank,origin,point)
		sketch=form
		var detail:=""
		var parts:=[]
		if rule and not b.fog and not beyond:
			parts=Sight.diagram(rule,b._ability_slot,point,form,effect)
		if parts.is_empty():detail=_paint_guide(caster,form,point,effect,hue)
		else:Sight.paint(parts,surface,b,hue)
		if not detail.is_empty():
			hint="走近后仍够不到目标" if beyond else detail
			tone=GOLD
		if kind=="ice_wall" and hint.is_empty():
			hint=("蓝格预计封路 %.1f 秒" if trial and not b.fog else "空地结冰 %.1f 秒")%float(form.duration)
		if kind=="charge" and hint.is_empty():hint="蓄势 %.1f 秒"%float(effect.get("windup",1.))
	elif point.is_finite():surface.reticle(point,13.,Surface.DENY,false)
	if b._touch_mode or not hint.is_empty():
		_bubble(paper.pointer,Localize.text(str(def.get("name",""))),hint,tone,sketch)

func target()->void:
	if b.get_tree().paused:return
	if trial:
		var sample:Dictionary=paper.stage.aim_sample
		if not sample.get("valid",false) or not surface:return
		var p:Vector2=sample.point
		if not b._ability_armed.is_empty():
			_aim(p,b.to_screen(p))
		elif sample.attack or sample.move:
			var picked:SagaUnit=b.overlay.hover_unit
			if sample.attack and is_instance_valid(picked) and b._projected_enemy(picked):
				surface.reticle(picked.position,picked.radius+5.,Surface.DENY)
			else:surface.reticle(p,14.,Surface.DENY if sample.attack else Surface.JADE,false)
		return
	if not b.is_armed() or not paper.bounds.has_point(paper.pointer):return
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
	if surface:
		var tone:=Surface.DENY if hue==RED else (Surface.IRIS if hue==WATER else Surface.JADE)
		surface.reticle(pos,14.,tone,is_instance_valid(actor) and not b._touch_mode)
	else:paper._ring(pos,17.,hue,2.,28)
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
