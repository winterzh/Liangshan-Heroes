extends RefCounted
## Camera-relative guides for the last two chapters. The stage owns the
## weather, ships, fire and sight. No hit regions or orders live here.

const Marks := preload("res://chronicle/passes.gd")

static func paint(pen,b,eye)->void:
	if b.phase!=SagaBattle.Phase.FIGHT or not b.mission:return
	var level=b.level
	if level.id()=="level8":
		_city(pen,b,eye,level)
	elif level.id()=="level5":
		_lake(pen,b,eye,level)

# Draw on the water plane. Using the terrain at the far side of a shoal
# would make the drummer's range and the ignition distance look shorter.
static func _water(pen,eye,at:Vector2,radius:float,color:Color,width:float,count:=48)->void:
	var points:=PackedVector2Array()
	for i in count+1:
		var pixel:Vector2=eye.pixel(at+Vector2.from_angle(TAU*i/count)*radius,.08,true)
		if pixel.x < -50000.:
			Marks._stroke(pen,points,color,width)
			points.clear()
		else:points.append(pixel)
	Marks._stroke(pen,points,color,width)

static func _link(pen,first:Vector2,second:Vector2,color:Color)->void:
	if first.x < -50000. or second.x < -50000.:return
	if first.distance_squared_to(second)<24.*24.:return
	var inset:=first.direction_to(second)*11.
	pen.draw_dashed_line(first+inset,second-inset,Color(pen.INK,.82),3.6,7.,true,true)
	pen.draw_dashed_line(first+inset,second-inset,color,1.7,7.,true,true)

static func _meter(pen,pos:Vector2,value:float,color:Color)->void:
	var box:=Rect2((pos-Vector2(23.,0.)).round(),Vector2(46.,6.))
	if not pen.bounds.encloses(box):return
	pen.draw_rect(box,Color(pen.INK,.92))
	box=box.grow(-1.)
	box.size.x*=clampf(value,0.,1.)
	if box.size.x>0.:pen.draw_rect(box,color)

static func _city(pen,b,eye,level)->void:
	if not level.signaled and not level.gate_open and not level.rescued:
		_suspicion(pen,b,eye,level)
	if level.signaled and not level.gate_open and b.selection.any(func(u):return u.key in level.FIELD_KEYS):
		var gate:Vector2=b.map.cell_to_world(level.GATE_APPROACH)
		var pos:Vector2=eye.pixel(gate,.1)
		if pen.bounds.grow(180.).has_point(pos):
			var state:Dictionary=level.coordination_state(b)
			var ready:bool=state.leader and state.crew>=3
			pen._ring(gate,180.,Color(pen.ALLY if ready else pen.GOLD,.82),2.)
			if level._guarded(b,level.GATE_APPROACH,level.GATE_GUARD_RADIUS,true):
				pen._ring(gate,level.GATE_GUARD_RADIUS,Color(pen.ENEMY,.82),1.6)
	if level.signal_left>0.:
		var tower:Vector2=b.map.cell_to_world(level.TOWER_CELL)
		Marks._timer(pen,eye.pixel(tower,5.8),level.signal_left,level.signal_left/level.FIRE_DIVERT_DURATION,pen.GOLD)
	if level.tower_silence_left>0.:
		for arrow in level.towers:
			if not level.alive(arrow) or not pen.stage.in_sight(arrow,true):continue
			_meter(pen,eye.project_unit(arrow,.1)+Vector2(0.,10.),level.tower_silence_left/level.FIRE_TOWER_SILENCE,pen.COOL)
	if not level.rescued:return
	if level.pursuit_warned and not level.pursuit_sent and level.pursuit_t>0.:
		Marks._timer(pen,eye.pixel(b.map.cell_to_world(level.PRISON_CHECK),.1),level.pursuit_t,level.pursuit_t/9.,pen.ENEMY)
	if not level.gate_open:return
	var goal:Vector2=b.map.cell_to_world(level.EXIT_CELL)
	var dot:Vector2=eye.pixel(goal,.08)
	if not pen.bounds.grow(230.).has_point(dot):return
	# The receiving area stops at row 45. Draw the clipped arc and chord so
	# that a position just north of it never looks like a valid extraction.
	var arc:=asin(clampf((level.EXIT_MIN_ROW*GameMap.CELL-goal.y)/level.EXIT_RADIUS,-1.,1.))
	var edges:=PackedVector2Array()
	for i in 57:
		var p:Vector2=eye.pixel(goal+Vector2.from_angle(lerpf(arc,PI-arc,i/56.))*level.EXIT_RADIUS,.08)
		if p.x < -50000.:return
		edges.append(p)
	edges.append(edges[0])
	Marks._stroke(pen,edges,pen.ALLY,2.)
	pen._text(dot,Localize.text("接应地"),pen.ALLY,16)

static func _suspicion(pen,b,eye,level)->void:
	var caution:=[]
	var refuge:=false
	for actor in level.spies:
		if not level.alive(actor):continue
		var state:StringName=level.spy_cover_state(actor)
		var feet:Vector2=eye.project_unit(actor)+Vector2(0,11.)
		if state in [&"exposed",&"recovering"]:
			refuge=true
			var recovery:=float(actor.get_meta("daming_recover",0.))
			if recovery>0.:_meter(pen,feet,recovery/level.COVER_RECOVERY,pen.ALLY)
			else:_meter(pen,feet,1.,pen.ENEMY)
		elif state==&"suspicious" or actor in b.selection:
			caution.append(actor)
			if state==&"suspicious":
				refuge=true
				var fraction:float=float(actor.get_meta("daming_suspicion",0.))/level.SUSPICION_LIMIT
				_meter(pen,feet,fraction,pen.GOLD if fraction<.5 else pen.ENEMY)
	if refuge:
		var home:Vector2=b.map.cell_to_world(level.SAFEHOUSE)
		var center:Vector2=eye.pixel(home,.08)
		if pen.bounds.grow(115.).has_point(center):
			pen._ring(home,level.SAFEHOUSE_RADIUS,pen.ALLY,2.)
			pen._text(center,Localize.text("蔡福家"),pen.ALLY,16)
	if caution.is_empty():return
	for guard in b.units:
		if guard.faction!=1 or guard.is_building or guard.is_worker or not level._effective(guard):continue
		if not pen.stage.in_sight(guard,true):continue
		for actor in caution:
			if guard.position.distance_squared_to(actor.position)>230.*230.:continue
			if not b.map._segment_open(actor.position,guard.position):continue
			var close:bool=guard.position.distance_to(actor.position)<level.PATROL_DETECT_RADIUS
			pen._ring(guard.position,level.PATROL_DETECT_RADIUS,Color(pen.ENEMY,.85 if close else .49),2. if close else 1.4,32)
			break

static func _ritual(pen,b,eye)->void:
	var priest=b.find_unit("gongsun_sheng")
	if not is_instance_valid(priest) or not pen.stage.is_officiating(priest):return
	var head:Vector2=eye.project_unit(priest,1.1)
	if not pen.bounds.grow(150.).has_point(head):return
	var base:Vector3=eye.unit_anchor(priest)
	var t:float=b.mission._progress
	var scale_m:float=eye.meters_to_pixels(1.,base)
	var rise:=smoothstep(.0,.55,t)
	var strength:=rise*(1.-smoothstep(1.82,2.,t))
	# Short strokes follow the raised sleeve around the officiant. They are
	# only a progress cue, with angular speed tied to the scene's wind.
	for lane in 4:
		var prev:=Vector2.ZERO
		for i in 25:
			var s:=i/24.
			var theta:float=TAU*(lane*.25+s*.37)+t*(3.+pen.stage.wind)
			var r:float=.64+rise*.23+.56*s+.16*sin(theta*2.+t)
			var pos:=base+Vector3(r*cos(theta),.12+.24*lane+s*(.64+rise),r*sin(theta))
			if eye.is_position_behind(pos):break
			var dot:Vector2=eye.unproject_position(pos)
			if i>0 and (dot.distance_to(head)>.46*scale_m or (pos-base).dot(eye.global_basis.z)>0.):
				var pulse:=sin(s*PI)*strength
				var color:=Color(Color("dbf7e2") if lane%2 else Color("bceef2"),.74*pulse)
				pen.draw_line(prev,dot,color,clampf(scale_m*.027,.9,3.)*pulse+.4,true)
			prev=dot

static func _lake(pen,b,eye,level)->void:
	if b.mission.active_action_id=="gao_wind":_ritual(pen,b,eye)
	var admiral=level.flagship
	if not level.flagship_disabled and level.alive(admiral) and pen.stage.in_sight(admiral,true):
		_water(pen,eye,admiral.position,level.DRUM_AURA_RADIUS,Color(pen.ENEMY,.67),2.)
	if level.fireboat in b.selection and level._can_select_fireboat(b):
		var boat=level.fireboat
		var targets:Array=level._fire_targets(boat,b)
		var escort:Array=level._fire_escorts(b,boat)
		var ready:=not targets.is_empty() and escort.size()==2
		var tint:Color=pen.GOLD if ready else Color("f79356c4")
		_water(pen,eye,boat.position,level.FIRE_ZONE_RADIUS,tint,2.9 if ready else 2.)
		var pos:Vector2=eye.project_unit(boat,.35)
		for ship in escort:
			_link(pen,pos,eye.project_unit(ship,.35),pen.ALLY)
		for ship in targets:
			if not pen.stage.in_sight(ship,true):continue
			_water(pen,eye,ship.position,maxf(16.,ship.radius+6.),tint,2.6,24)
	if level.burn_left>0.:
		for ship in level.burn_targets:
			if level.alive(ship) and pen.stage.in_sight(ship,true):
				_meter(pen,eye.project_unit(ship,.24)+Vector2(0.,13.),level.burn_left/level.FIRE_BURN_DURATION,pen.ENEMY)
	if level.capture_lost:return
	if level.landed and level.alive(level.prisoner):
		var person=level.prisoner
		var waiting:bool=level.prisoner_waiting_for_escort(b,person)
		pen._ring(person.position,level.PRISONER_ESCORT_RADIUS,Color(pen.ENEMY if waiting else pen.ALLY,.77),1.8)
		pen._ring(b.map.cell_to_world(level.PRISONER_HANDOVER),100.,pen.ALLY,2.)
		var link:Array=person.get_meta(SagaUnit.SHORE_ESCORT_ORDER,[])
		for ally in b.units_near(person.position,level.PRISONER_ESCORT_RADIUS):
			if link.size()==3 and level._is_shore_guard(ally) and ally.get_meta(SagaUnit.SHORE_ESCORT_ORDER,[])==link:
				_link(pen,eye.project_unit(person,.6),eye.project_unit(ally,.6),pen.ALLY)
	elif level.recovered and not level.landed and level.alive(level.carrier):
		# The manual flag is a smaller target than the automatic disembark area.
		var quay:Vector2=b.map.cell_to_world(level.LANDING_WATER)
		var center:Vector2=eye.pixel(quay,.08,true)
		if pen.bounds.grow(175.).has_point(center):
			_water(pen,eye,quay,80.,Color(pen.ALLY,.84),2.1)
			var flag:Dictionary=b.mission.actions.get("gao_land",{})
			# Standard already labels hovered or highlighted flags.
			var hot:Vector2=eye.pixel(quay,.1)-eye.FLAG_RISE
			if pen.story.goal.get("flag","")!="gao_land" and is_instance_valid(flag.get("marker")) and not flag.marker.show_caption and flag.marker._locator_highlight<=0. \
				and hot.distance_to(pen.pointer)>=44. and b.mission.active_action_id!="gao_land" and flag.marker._progress_step==0:
				pen._text(hot-Vector2(0,21),Localize.text("押送艇：主码头交接"),pen.ALLY,15)
	elif level.flagship_disabled and not level.recovered and is_instance_valid(admiral) and pen.stage.in_sight(admiral,true):
		_water(pen,eye,admiral.position,160. if level.port_sealed else 200.,pen.COOL,1.9)
		if level.scuttle_auto_t>0.:
			_meter(pen,eye.project_unit(admiral,.1)+Vector2(0.,18.),level.scuttle_auto_t/3.5,pen.COOL)
