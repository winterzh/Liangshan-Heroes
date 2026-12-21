extends Camera3D
## The command plane is XZ. Projection and picking both sample the terrain's rendered triangles.
const Map=preload("res://maps/liangshan.gd")
const Unit=preload("res://scripts/logic/force.gd")
const Shot=preload("res://scripts/shot_curve.gd")
var _wheel:=false
const INVALID:=Vector2(-1,-1)
var map:Map
var point:=Vector2(46.,70.)
var wanted:=Vector2(46.,70.)
var distance:=33.
var desired:=33.
var yaw:=-.376
var tilt:=.838
var focus:=Vector3.ZERO
var following:=0
var fly:=false
var elevation:=.0
var edge_pan:=false
var bank:=Vector2.ZERO
var last_pan:=0
var manual:=false

func setup(chart:Map) -> void:
	map=chart
	fov=42.
	near=.16
	far=242.
	current=true
	align()

func frame_at(logical:Vector2,dist:=0.,snap:=false) -> void:
	wanted=(logical/Map.SCALE).clamp(Vector2.ONE*1.5,Vector2.ONE*118.5)
	if dist>0.:
		desired=clampf(dist,3.5,105.)
	if snap:
		point=wanted
		distance=desired
		align()

func parse(args:Dictionary) -> void:
	_wheel=false
	yaw=deg_to_rad(float(args.get("yaw",rad_to_deg(yaw))))
	tilt=clampf(deg_to_rad(float(args.get("pitch",rad_to_deg(tilt)))),.064,1.51)
	desired=clampf(float(args.get("dist",distance)),3.5,108.)
	distance=desired
	wanted=Vector2(float(args.get("x",point.x)),float(args.get("z",point.y)))
	point=wanted
	elevation=float(args.get("lift",0.))
	align()

func align() -> void:
	if _wheel and not fly:
		tilt=deg_to_rad(Shot.elevation(distance))
		fov=Shot.lens(distance)
	var target_y:=map.ground(point)
	focus=Vector3(point.x,target_y+elevation+(Shot.height(distance) if _wheel and not fly else .85),point.y)
	var angle:=tilt
	var dir:=Vector3(sin(yaw),0.,cos(yaw))
	var off:=dir*cos(angle)+Vector3.UP*sin(angle)
	var pos:=focus+off*distance
	if not fly:
		# Elevate the eye just enough for the selected point to clear a ridge.
		for i in range(1,17):
			var portion:=i*.0625
			var sample:=focus.lerp(pos,portion)
			var floor_height:=map.ground(Vector2(sample.x,sample.z))+.351
			if sample.y<floor_height:
				pos.y+=(floor_height-sample.y)/portion
	else:
		pos.y=maxf(.31,pos.y)
	position=pos
	look_at(focus)

func orbit(delta:Vector2) -> void:
	yaw-=delta.x*.0056
	tilt=clampf(tilt+delta.y*.0051,.064,1.51)

func pan_drag(delta:Vector2) -> void:
	var d:=desired*tan(deg_to_rad(fov*.5))*2./get_viewport().get_visible_rect().size.y
	var across:=Vector2(cos(yaw),-sin(yaw))
	var away:=Vector2(sin(yaw),cos(yaw))
	wanted=(wanted-d*(across*delta.x+away*delta.y/maxf(.38,sin(tilt)))).clamp(Vector2.ONE,Vector2.ONE*119.)
	following=0
	point=wanted
	align()

func zoom(notches:float,cursor:Vector2) -> void:
	_wheel=not fly
	var before:=desired
	desired=clampf(desired*pow(.868,notches),3.5,105.)
	if following==0 and notches>0. and not fly:
		var hit:=pick(cursor)
		if hit!=INVALID:
			wanted=wanted.lerp(hit/Map.SCALE,minf(.32,1.-desired/before))

func advance(dt:float,state,allow_keys:=true) -> void:
	var movement:=Vector2.ZERO
	if allow_keys and not manual:
		movement.x=float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
		movement.y=float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))-float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
		if edge_pan and get_window().has_focus():
			var mouse:=get_viewport().get_mouse_position()
			var size:=get_viewport().get_visible_rect().size
			if Rect2(Vector2.ZERO,size).has_point(mouse):
				movement.x+=float(mouse.x>=size.x-4.)-float(mouse.x<4.)
				movement.y+=float(mouse.y>=size.y-4.)-float(mouse.y<4.)
		if fly:
			yaw+=1.56*dt*(float(Input.is_key_pressed(KEY_Z))-float(Input.is_key_pressed(KEY_V)))
			elevation=clampf(elevation+dt*6.*(float(Input.is_key_pressed(KEY_PAGEUP))-float(Input.is_key_pressed(KEY_PAGEDOWN))),-.71,36.)
	if movement.length_squared()>.01:
		following=0
		var delta:=desired*dt*(1.24 if Input.is_key_pressed(KEY_SHIFT) else .61)
		var dir:=movement.normalized()
		wanted+=Vector2(cos(yaw)*dir.x+sin(yaw)*dir.y,-sin(yaw)*dir.x+cos(yaw)*dir.y)*delta
		wanted=wanted.clamp(Vector2.ONE,Vector2.ONE*119.)
	elif following>0:
		var u:Unit=state.get_unit(following)
		if u and u.active() and (u.side==0 or state.sight.visible(u.pos)):
			wanted=u.pos/Map.SCALE
		else:
			following=0
	point=point.lerp(wanted,1.-exp(-dt*(12. if following else 7.6)))
	distance=lerpf(distance,desired,1.-exp(-dt*10.))
	align()

static func _face(eye:Vector3,dir:Vector3,corner:Vector3,a:Vector3,b:Vector3,factor:float) -> float:
	# The rendered triangles are right triangles in XZ. Include shared edges despite float round-off.
	var sx:=(a.y-corner.y)*factor
	var sz:=(b.y-corner.y)*factor
	var normal:=Vector3(-sx,1.,-sz)
	var divisor:=normal.dot(dir)
	if absf(divisor)<.0000001:
		return INF
	var t:=normal.dot(corner-eye)/divisor
	if t<0.:
		return INF
	var q:=(eye+dir*t-corner)*factor
	return t if q.x>=-.00008 and q.z>=-.00008 and q.x+q.z<=1.00008 else INF

func pick(screen:Vector2,limit:=true) -> Vector2:
	var eye:=project_ray_origin(screen)
	var dir:=project_ray_normal(screen).normalized()
	if dir.y>-.0001:
		return INVALID
	var stop:=eye.y/-dir.y
	var best:=stop
	# Resolve the two floating deck surfaces analytically, including the far edge.
	for deck in [[Map.BRIDGE,Map.GROUND_BRIDGE],[Map.JETTY,Map.DOCK_Y]]:
		var rect:Rect2i=deck[0]
		var t:float=(eye.y-deck[1])/-dir.y
		var v:=eye+dir*t
		if t>0. and t<best and Rect2(Vector2(rect.position)*2.,Vector2(rect.size)*2.).grow(.0001).has_point(Vector2(v.x,v.z)):
			best=t
	for i in Map.DAIS_RADII.size():
		var t:float=(eye.y-Map.DAIS_TOP+Map.RISER*i)/-dir.y
		var v:=eye+dir*t
		if t>0. and t<best and Vector2(v.x,v.z).distance_to(Map.meters(Map.WIND))<=Map.DAIS_RADII[i]:
			best=t
	# Clip the ray against the heightfield and traverse its 1m cells in front-to-back order.
	var first:=maxf(.0,(eye.y-24.)/-dir.y)
	var last:=minf(best,far)
	for i in [0,2]:
		var d:float=dir[i]
		var origin:float=eye[i]
		if absf(d)<.0000001:
			if origin<.0 or origin>Map.SIDE:
				first=INF
			continue
		var a:float=-origin/d
		var b:float=(Map.SIDE-origin)/d
		first=maxf(first,minf(a,b))
		last=minf(last,maxf(a,b))
	if first<last:
		var start:=eye+dir*(first+.00001)
		var x:=clampi(floori(start.x),0,Map.SIDE-1)
		var z:=clampi(floori(start.z),0,Map.SIDE-1)
		var sx:=int(signf(dir.x))
		var sz:=int(signf(dir.z))
		var dx:=1./absf(dir.x) if sx else INF
		var dz:=1./absf(dir.z) if sz else INF
		var tx:=((x+(1 if sx>0 else 0))-eye.x)/dir.x if sx else INF
		var tz:=((z+(1 if sz>0 else 0))-eye.z)/dir.z if sz else INF
		var cells:=map.surface
		for i in Map.SIDE*2+1:
			if first>last or x<0 or x>=Map.SIDE or z<0 or z>=Map.SIDE:
				break
			var index:=z*Map.STRIDE+x
			var a:=Vector3(x,cells[index],z)
			var b:=Vector3(x+1,cells[index+1],z)
			var c:=Vector3(x,cells[index+Map.STRIDE],z+1)
			var d:=Vector3(x+1,cells[index+Map.STRIDE+1],z+1)
			var high:=maxf(maxf(a.y,b.y),maxf(c.y,d.y))
			if high+.0001>=eye.y+dir.y*minf(last,minf(tx,tz)):
				best=minf(best,_face(eye,dir,a,b,c,1.))
				best=minf(best,_face(eye,dir,d,c,b,-1.))
				if best<last:
					break
			if tx<tz:
				first=tx
				x+=sx
				tx+=dx
			else:
				first=tz
				z+=sz
				tz+=dz
	var v:=eye+dir*best
	var point2:=Vector2(v.x,v.z)*Map.SCALE
	return INVALID if limit and not Map.valid(Map.grid(point2)) else point2

func checkpoint() -> Dictionary:
	return {"wheel":_wheel,"point":point,"yaw":yaw,"tilt":tilt,"distance":distance,"fly":fly,"lift":elevation,"follow":following}

func restore(data:Dictionary) -> void:
	if not data.has_all(["point","yaw","tilt","distance"]):
		return
	point=data.point
	wanted=point
	yaw=data.yaw
	_wheel=data.get("wheel",false)
	tilt=clampf(data.tilt,.0,1.51)
	distance=clampf(data.distance,3.5,105.)
	desired=distance
	fly=data.get("fly",false)
	elevation=data.get("lift",.0)
	following=data.get("follow",0)
	align()
