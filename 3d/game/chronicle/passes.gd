extends RefCounted
## Battlefield cues for the two land campaigns. Only the chapter owns orders
## and timers. All points here are projected by the live perspective camera.

static func paint(pen,b,eye)->void:
	if b.phase!=SagaBattle.Phase.FIGHT or not b.mission:return
	var level=b.level
	if level.id()=="level3":
		_manor(pen,b,eye,level)
		return
	for i in level.waves.size():
		var wave:Dictionary=level.waves[i]
		if wave.warned and not wave.sent:
			_warning(pen,b,eye,level,i,maxf(.0,float(wave.time)-level.elapsed))
	if level.broken_count>0:_chain(pen,b,eye,level)
	if level._hook_line_start.is_finite():_formation(pen,b,eye,level)

static func _stroke(pen,points:PackedVector2Array,color:Color,width:float)->void:
	if points.size()<2:return
	pen.draw_polyline(points,Color(pen.INK,color.a*.8),width+2.6,true)
	pen.draw_polyline(points,color,width,true)

static func _timer(pen,p:Vector2,seconds:float,portion:float,color:Color)->void:
	# Numeric ring stays legible at both ends of the zoom range. Its center
	# is offset above the terrain, never part of a mission flag's hit area.
	var at:Vector2=(p-Vector2(0,60)).round()
	if not pen.bounds.grow(-22.).has_point(at):return
	_stroke(pen,PackedVector2Array([p,at+Vector2(0,18)]),color,1.6)
	pen.draw_circle(at,19.,Color(pen.INK,.94),true,-1.,true)
	pen.draw_arc(at,16.,0.,TAU,44,Color(color,.25),2.5,true)
	pen.draw_arc(at,16.,-PI*.5,-PI*.5+TAU*clampf(portion,.0,1.),44,color,2.5,true)
	pen.draw_string(UITheme.locale_font(),at+Vector2(-15,6),str(ceili(seconds)),HORIZONTAL_ALIGNMENT_CENTER,30.,16,pen.IVORY)

static func _warning(pen,b,eye,level,lane:int,seconds:float)->void:
	# Only the advertised lane and direction are public. Never project a
	# hidden horse's actual position or guide the player to a hidden unit.
	var center:Vector2=b.map.cell_to_world(level.LANES[lane])
	var pt:Vector2=eye.pixel(center,.10)
	if not pen.bounds.grow(96.).has_point(pt):return
	var color:Color=pen.GOLD if seconds>6. else pen.ENEMY
	var approach:Vector2=center.direction_to(b.map.cell_to_world(level.RIDER_POSTS[lane]))
	var head:Vector2=eye.pixel(center+approach*32.,.10)
	if head.x< -50000.:return
	var dir:Vector2=head.direction_to(pt)
	var side:=dir.orthogonal()*7.
	var shift:=fposmod(-level.elapsed*30.,21.)
	for i in 3:
		var tip:=pt-dir*(12.+21.*i+shift)
		_stroke(pen,PackedVector2Array([tip-dir*8.+side,tip,tip-dir*8.-side]),color,2.4)
	_timer(pen,pt,seconds,seconds/level.WAVE_WARN_LEAD,color)

static func _chain(pen,b,eye,level)->void:
	for primary in level.riders:
		if not level.alive(primary) or primary._stun_t<=1.4 or not pen.stage.in_sight(primary,true):continue
		if not b.mission.has_event("lhm_first_%d" % primary.entity_id):continue
		var pt:Vector2=eye.project_unit(primary,.80)
		if not pen.bounds.grow(100.).has_point(pt):continue
		var fade:=clampf((primary._stun_t-1.4)/.8,0.,1.)
		var color:=Color(pen.GOLD,fade)
		pen.draw_arc(pt,16.+12.*(1.-fade),0.,TAU,32,color,2.6,true)
		for other in level.riders:
			if not level.alive(other) or not pen.stage.in_sight(other,true):continue
			if not b.mission.has_event("lhm_pair_%d_%d" % [primary.entity_id,other.entity_id]):continue
			var end:Vector2=eye.project_unit(other,.80)
			if end.x< -50000.:continue
			pen.draw_dashed_line(pt,end,Color(pen.INK,.85*fade),4.,6.,true,true)
			pen.draw_dashed_line(pt,end,color,2.3,6.,true,true)
			pen.draw_circle(end,5.,color,true,-1.,true)

static func _formation(pen,b,eye,level)->void:
	if not pen.bounds.has_point(pen.pointer):return
	# Only occupied sample points have a pip. Routes are checked on release.
	var start:Vector2=b.to_logic(level._hook_line_start)
	var finish:Vector2=b.to_logic(level._hook_line_end)
	var color:Color=pen.ENEMY if level._hook_line_preview.is_empty() else pen.GOLD
	var samples:=clampi(ceili(start.distance_to(finish)/32.),1,100)
	var points:=PackedVector2Array()
	for i in samples+1:
		var p:Vector2=eye.pixel(start.lerp(finish,float(i)/samples),.10)
		if p.x< -50000.:
			_stroke(pen,points,color,2.5)
			points.clear()
		else:points.append(p)
	_stroke(pen,points,color,2.5)
	for slot in level._hook_line_preview:
		var dot:Vector2=eye.pixel(slot,.10)
		if not pen.bounds.has_point(dot):continue
		pen.draw_circle(dot,8.,pen.INK,true,-1.,true)
		pen.draw_circle(dot,5.5,color,true,-1.,true)

static func _manor(pen,b,eye,level)->void:
	for pair in level.ram_escorts:
		var foot=pair[0]
		var ram=pair[1]
		if not is_instance_valid(foot) or not is_instance_valid(ram):continue
		if not (foot.selected or ram.selected):continue
		if not (pen.stage.in_sight(foot,true) and pen.stage.in_sight(ram,true)):continue
		var start:Vector2=eye.project_unit(foot,.07)
		var end:Vector2=eye.project_unit(ram,.07)
		if minf(start.x,end.x)< -50000.:continue
		pen.draw_dashed_line(start,end,Color(pen.ALLY,.8),1.7,5.,true,true)
	if level.main_breached or level._side_gate_is_open(b):return
	if level.defense_state=="watch" and level.defense_elapsed>0.:
		var main:Vector2=eye.pixel(b.map.cell_to_world(level.MAIN_GATE),.1)
		_timer(pen,main,level.FEINT_PRESSURE_SECONDS-level.defense_elapsed,level.defense_elapsed/level.FEINT_PRESSURE_SECONDS,pen.GOLD)
	elif level.defense_state=="feint" and level._has_feint_guards(b.mission):
		var left:float=level._feint_seconds_until_return(b)
		if left<=0.:return
		var side:Vector2=eye.pixel(b.map.cell_to_world(level.SIDE_GATE),.1)
		var bonus:float=level.EXTRA_SECONDS if b.mission.has_event(level.EXTRA_FEINT) else 0.
		_timer(pen,side,left,left/(level.FEINT_WINDOW_SECONDS+bonus),pen.ALLY if left>4. else pen.ENEMY)
