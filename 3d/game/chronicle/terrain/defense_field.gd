extends Node3D
## The Liangshan field is shared by the historical preset and user-defined
## defense waves. Nothing placed here writes occupancy or supplies path data.
const Land=preload("res://chronicle/terrain/landform.gd")
const T=Land.T
const Plots=preload("res://chronicle/terrain/plots.gd")
const Approach=preload("res://chronicle/terrain/approach.gd")
const Causeways=preload("res://chronicle/terrain/defense_causeways.gd")
const Festival=preload("res://chronicle/terrain/festival.gd")
const Landscape=preload("res://scripts/landscape.gd")
const FRONT:=["山前大路","鸭嘴滩","金沙滩"]
const SHORE_ARRIVAL:=[Vector2i(18,1),Vector2i(35,32),Vector2i(18,50)]
const SHORE_WATCH:=[Vector2i(23,20),Vector2i(31,36),Vector2i(14,44)]
const COASTAL:=[T.MARSH,T.REEDS,T.SHORE]
const FERRY_HINTS:={
	Vector2i(13,49):[Vector2.ZERO,.992],
	Vector2i(20,50):[Vector2(-1.176,2.455),1.636],
	Vector2i(37,31):[Vector2(4.13,-6.11),.109],
	Vector2i(34,53):[Vector2(.0,-.334),1.353]
}
var village
var land:Land
var geo:Landscape
var plots:=Plots.new()
var standards:Festival
var sentries:Approach
var beacons:Array[MeshInstance3D]=[]
var quays:Array[Vector2i]=[]
var landing_signs:Array[MeshInstance3D]=[]
var berths:Dictionary={}
var lines:Array=[]
var route_meters:Array[Vector2]=[]
var gate_meters:Array[Vector2]=[]
var ARRIVAL:Array=SHORE_ARRIVAL
var WATCH:Array=SHORE_WATCH
var expanded:=false

func _post(kind:String,at:Vector2,angle:float,k:=1.,lift:=.0) -> MeshInstance3D:
	var p:=land.position(at)+Vector3.UP*lift
	var body:MeshInstance3D=village._part(kind,p,angle,Vector3.ONE*k,false,self)
	plots.track_static(body)
	land.shadow(at,1.173*k,.219)
	village._reserve(Vector2i((at*.5).floor()),0)
	return body


func _lane(points:PackedVector2Array,start:float,round_bends:=true) -> void:
	# Courtyard, forest road and soft landing meet on the same metre mesh.
	# Nearest route distance and longitudinal wear are interpolated in UV.
	# No additional texture or per-frame path query is required.
	var trail:=PackedVector2Array([points[0]])
	for j in range(1,points.size()-1):
		var q:=points[j]
		if not round_bends:
			trail.append(q)
			continue
		for p:Vector2 in [points[j-1],points[j+1]]:
			var k:=minf(.293,2.83/maxf(.001,q.distance_to(p)))
			trail.append(q.lerp(p,k))
	trail.append(points[points.size()-1])
	var station:=start
	for j in range(1,trail.size()):
		var a:=trail[j-1]
		var b:=trail[j]
		var minimum:=Vector2i((a.min(b)-Vector2.ONE*4.62).floor()).max(Vector2i.ZERO)
		var maximum:=Vector2i((a.max(b)+Vector2.ONE*4.62).ceil()).min(land.size-Vector2i.ONE)
		for z in range(minimum.y,maximum.y+1):
			for x in range(minimum.x,maximum.x+1):
				var p:=Vector2(x,z)
				var at:=Geometry2D.get_closest_point_to_segment(p,a,b)
				var distance:=p.distance_to(at)
				var index:=z*land.size.x+x
				if distance<land.course[index].x:
					land.course[index]=Vector2(distance,station+a.distance_to(at))
		station+=a.distance_to(b)

func _courses() -> void:
	land.course.resize(land.size.x*land.size.y)
	land.course.fill(Vector2(5.,.0))
	if expanded:
		Causeways.trace(self)
		return
	_lane(PackedVector2Array([
		Vector2(37,-2),Vector2(37,13),Vector2(43,23),Vector2(39,35),
		Vector2(67,35),Vector2(69,53),Vector2(65,65)
	]),.0)
	_lane(PackedVector2Array([Vector2(37,65),Vector2(75,65)]),36.)
	_lane(PackedVector2Array([Vector2(37,65),Vector2(37,95)]),82.)

func _clear_ways() -> void:
	# Main-road bend and open landing aprons. Reeds, ornamental willows and
	# stones stay clear even when the map is repainted for a custom match.
	for y in land.h:
		for x in land.w:
			var c:=Vector2i(x,y)
			var tile:=land.terrain(c)
			if tile==T.ROAD or tile==T.DOCK or tile==T.PLAZA:
				village._reserve(c,0)
			if tile==T.DOCK and not expanded:quays.append(c)
			if expanded and land.course[(y*2+1)*land.size.x+x*2+1].x<4.96:
				village._reserve(c,0)
			if tile==T.ROAD or tile in COASTAL:
				# A little of the ordinary ground-wear mask, stronger on the
				# bearing lanes and more broken on wet or sandy shoulders.
				var p:=land.center(c)
				var track:=land.sample(land.tracks,p)
				var stain:=clampf(.54+land.noise.get_noise_2dv(p*.483),.0,1.)
				var wet:=1.-smoothstep(.0,4.371,land.near_water(p))
				var marks:=land.marks.get_pixelv(c)
				if tile==T.ROAD:
					marks.r=maxf(marks.r,.229+.453*stain)
					marks.b=maxf(marks.b,.147+.583*(1.-stain))
					if not expanded and c.x<33 and c.y<20:
						marks.a=maxf(marks.a,smoothstep(-2.,-.4,track)*.531*stain)
				elif tile==T.SHORE:
					marks.b=maxf(marks.b,stain*.831)
				marks.g=maxf(marks.g,.873*wet*stain)
				land.marks.set_pixelv(c,marks)
	if expanded:return
	for y in range(28,36):
		for x in range(32,39):village._reserve(Vector2i(x,y),0)
	for y in range(44,52):
		for x in range(16,21):village._reserve(Vector2i(x,y),0)
	for y in range(0,6):
		for x in range(16,21):village._reserve(Vector2i(x,y),0)

func _milestones() -> void:
	# All three labels are solid double-sided plaques on the verge, never
	# substitutions for the arrows, forecast or tactical commands of the HUD.
	var places:=[Vector2(31.69,7.67),Vector2(75.083,71.256),Vector2(31.658,98.82)]
	for i in FRONT.size():
		var at:Vector2=places[i]
		var point:=land.position(at)
		if i==2:
			point.y=Land.BOARD
		if point.y<.069:
			point.y=.062
		var angle:float=[.736,-1.463,.397][i]
		var sign:MeshInstance3D=village._part("NoticePost",point,angle,Vector3.ONE*1.195,false,self)
		var title:String=FRONT[i]
		var columns:=PackedStringArray()
		for character in title:columns.append(character)
		for side:float in [-1.,1.]:
			village._inscribe(sign,"\n".join(columns),Vector3(.0,1.271,.112*side),
				.212 if i==0 else .26,Color("ebce97"),.0 if side>0. else PI)
		if i==2 or land.at_m(at)==T.WATER:
			geo.place("Rig",point,.93,PI*.5)
		village._reserve(Vector2i((at*.5).floor()),0)
		land.shadow(at,.93,.361)
		plots.track_static(sign)
		landing_signs.append(sign)
		route_meters.append(land.center(ARRIVAL[i]))

func _shoulders() -> void:
	# Stone fragments break up the long straight outlines of the northern
	# road and collect at changes in direction. Their scale stays below heels.
	village._shape("Trail")
	var sites:=[
		[Vector2(33.872,5.07),1.611],[Vector2(34.31,14.943),1.966],
		[Vector2(42.181,15.62),1.987],[Vector2(45.41,25.74),1.335],
		[Vector2(43.168,31.872),1.846],[Vector2(39.212,38.22),.012],
		[Vector2(46.669,38.171),.097],[Vector2(54.861,31.726),.072],
		[Vector2(62.232,31.887),-.141],[Vector2(69.912,32.566),-.593],
		[Vector2(64.927,48.797),1.695],[Vector2(71.622,51.096),1.846],
		[Vector2(70.428,54.738),1.336],[Vector2(71.191,70.391),-.213],
		[Vector2(70.071,59.343),.271],[Vector2(41.522,91.866),.153],
		[Vector2(32.395,91.726),.083],[Vector2(32.728,93.211),-.219]
	]
	for item:Array in sites:
		var p:Vector2=item[0]
		if land.at_m(p) in [T.CLIFF,T.DOCK,T.WATER] or land.normal_at(p).y<.92:continue
		var k:=.583+.203*sin(p.x*4.129+p.y*.291)
		geo.place("Trail",land.position(p)-Vector3.UP*.016,k,item[1])
		land.shadow(p,.713,.179)
	# Timber threshold and a low rest for bundles at the northern border.
	_post("Rig",Vector2(31.576,9.841),1.396,.94)
	_post("Timber",Vector2(31.011,9.912),1.403,.728,-.017)
	_post("Rig",Vector2(42.628,3.28),1.497,.981)
	village._reserve(Vector2i(15,4))
	village._reserve(Vector2i(21,1))

func _moorings() -> void:
	if quays.is_empty():return
	for c in quays:
		var p:=land.center(c)
		geo.place("Boardwalk",Vector3(p.x,Land.BOARD,p.y),1.,PI if ((c.x*3+c.y*5)&1) else .0)
		village._reserve(c,0)
	village.deck_area+=quays.size()
	# All posts lie on the outer lip of the T, leaving all nineteen full tiles
	# for disembarking soldiers. The southern marker has its own pair of piles.
	for spec:Array in [
		[33.972,94.775,1.571],[40.066,96.218,1.571],
		[32.147,101.921,.0],[41.113,101.924,.0],
		[42.039,99.465,1.571],[31.916,100.652,1.571]
	]:
		geo.place("Moorage",Vector3(spec[0],Land.BOARD,spec[1]),1.,spec[2])
	geo.place("Rig",Vector3(32.786,Land.BOARD,94.723),.889,1.546)
	geo.place("Rig",Vector3(41.371,Land.BOARD,95.342),.873,1.402)
	# Stakes on the east bank are in the shallows beyond the arrival cells.
	for q:Vector2 in [Vector2(77.214,60.294),Vector2(77.929,69.581),Vector2(78.684,72.259)]:
		geo.place("Moorage",Vector3(q.x,maxf(.054,land.ground(q)),q.y),.811,1.57)
	village._lamp(self,Vector3(31.873,Land.BOARD+1.68,98.844),1.846)

func _camps() -> void:
	# The two authored dry patches on the far shore predate wave selection.
	# They are mooring camps only. No flags, bosses or counts are inferred here.
	for row in [22,46]:
		var c:=Vector2i(57,row)
		if land.terrain(c)!=T.SHORE:continue
		village._reserve(c,2)
		var p:=land.center(c)
		var angle:=-1.384 if row==22 else -1.824
		_post("Booth",p+Vector2(-1.344,-1.971),angle,1.159,-.021)
		_post("Pavilion",p+Vector2(1.453,1.51),angle,.876,-.034)
		_post("Rig",p+Vector2(-3.411,1.967),angle,.927)
		_post("Supplies",p+Vector2(-1.723,1.621),angle,.819,-.009)
		_post("Timber",p+Vector2(1.831,-2.167),angle,1.18,-.032)
		land.shadow(p,4.428,.143)

func _valid_hull(p:Vector2,angle:float,k:float) -> bool:
	var along:=Vector2(sin(angle),cos(angle))*k
	var beam:=Vector2(along.y,-along.x)
	for probe:Vector2 in [Vector2(.0,1.993),Vector2(.0,-2.018),Vector2(.779,1.129),Vector2(.779,-1.129),Vector2(-.779,1.129),Vector2(-.779,-1.129)]:
		var at:=p+along*probe.y+beam*probe.x
		if land.at_m(at)!=T.WATER or land.sample(land.bed,at)>-.071:return false
	return true

func ferry(c:Vector2i,raw:float) -> bool:
	# A stale legacy boat marker must not trigger the settlement's generic hull.
	if expanded:return true
	if not FERRY_HINTS.has(c):return false
	var hint:Array=FERRY_HINTS[c]
	var k:=clampf(raw/73.,.747,.931)
	var at:=land.center(c)
	var centre:Vector2=at+hint[0]
	var p:=centre
	var angle:float=hint[1]
	var best:=INF
	# A dock cell can be the authored mooring anchor. Move only the decorative
	# hull, using all six water probes so a stern cannot clip the landing.
	for turn:float in [.0,.238,-.316,PI*.5]:
		var orientation:float=hint[1]+turn
		for y in range(-7,8):
			for x in range(-7,8):
				var delta:=Vector2(x,y)*.439
				var score:=delta.length_squared()+absf(turn)*1.361
				if score>=best:continue
				var point:=centre+delta
				if not _valid_hull(point,orientation,k):continue
				best=score
				p=point
				angle=orientation
		if is_zero_approx(best):break
	var boat:MeshInstance3D=village._part("Ferry",Vector3(p.x,.0,p.y),angle,Vector3.ONE*k,false,self)
	var phase:=float(c.x)*1.39+float(c.y)*.474
	village.fleet.append([boat,phase])
	_fasten(c,boat,phase)
	village._reserve(Vector2i((p*.5).floor()),1)
	berths[c]={"anchor":at,"water":p,"angle":angle,"scale":k,"clear":is_finite(best)}
	return true


func _fasten(c:Vector2i,boat:MeshInstance3D,phase:float) -> void:
	if quays.is_empty():return
	var p:=Vector3.ZERO
	if c==Vector2i(13,49):p=Vector3(31.916,Land.BOARD+.949,100.652)
	elif c==Vector2i(20,50):p=Vector3(41.827,Land.BOARD+.953,101.924)
	elif c==Vector2i(37,31):p=Vector3(77.214,maxf(.054,land.ground(Vector2(77.214,60.294)))+.771,60.294)
	elif c==Vector2i(34,53):
		var at:=Vector2(66.366,107.209)
		var base:=Vector3(at.x,maxf(.051,land.ground(at)),at.y)
		geo.place("Moorage",base,.776,1.414)
		p=base+Vector3.UP*.737
	else:
		return
	_moor(boat,p,phase)

# 两滩旧局和三路新局的系缆共用船体坐标，风浪改变船头时缆绳随动。
func _moor(boat:MeshInstance3D,p:Vector3,phase:float) -> void:
	var along:=boat.basis.z.normalized()
	var forward:=along.dot(p-boat.position)>.0
	var post:=Vector3(.0,.619,1.61) if forward else Vector3(.0,.635,-1.566)
	var line:MeshInstance3D=village._part("Towline",p,.0,Vector3.ONE,false,self)
	line.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	line.visibility_range_end=64. if expanded else 38.
	var item:=[boat,p,line,post,boat.rotation.y,phase,boat.scale.x]
	lines.append(item)
	_tie(item)

func _tie(item:Array) -> void:
	var boat:MeshInstance3D=item[0]
	var fixed:Vector3=item[1]
	var line:MeshInstance3D=item[2]
	var cleat:Vector3=item[3]
	var reach:=boat.transform*cleat-fixed
	var length:=reach.length()
	if length<.084:
		line.hide()
		return
	var tangent:=reach/length
	var across:=Vector3.UP.cross(tangent).normalized()
	if across.is_zero_approx():across=Vector3.RIGHT
	line.basis=Basis(across,tangent.cross(across),reach)
	line.show()

func _surface(xz:Vector2,phase:float) -> float:
	# The same three wave components as the lake and its contact pass.
	return .53*sin(xz.x*1.72-phase*1.35+sin(.98*xz.y))+.29*sin(xz.x*.83+xz.y*2.53-phase*1.77)+.18*cos(xz.y*.71+xz.x*3.6-phase*2.31)

func _buoyancy(t:float,wind:float) -> void:
	var phase:=t*1.07+wind*.39
	var swell:=.021+wind*.147
	for item:Array in lines:
		var boat:MeshInstance3D=item[0]
		var yaw:float=item[4]+sin(.817*t+item[5])*(.008+wind*.019)
		var along:=Vector2(sin(yaw),cos(yaw))
		var across:=Vector2(along.y,-along.x)
		var p:=Vector2(boat.position.x,boat.position.z)
		var run:float=item[6]*1.357
		var beam:float=item[6]*.567
		var bow:=_surface(p+along*run,phase)*swell
		var stern:=_surface(p-along*run,phase)*swell
		var left:=_surface(p-across*beam,phase)*swell
		var right:=_surface(p+across*beam,phase)*swell
		boat.position.y=.181*(bow+stern)+.234*(left+right)+.17*swell*_surface(p,phase)
		boat.rotation=Vector3(atan2(stern-bow,2.*run)*.72,yaw,atan2(right-left,2.*beam)*.41)
		_tie(item)

func panel(c:Vector2i,p:Vector3,angle:float) -> bool:
	var shade:=sin(c.x*2.738+c.y*5.942)
	geo.place("StoneFoot",p,1.,angle+(PI if shade<.0 else .0),Vector3(1.,1.+shade*.116,1.))
	var index:=WATCH.find(c)
	if index<0:return false
	geo.place("WatchSeat",p,1.,angle)
	beacons[index]=village._part("WatchFire",p+Vector3.UP*2.446,angle,Vector3.ONE,false,self)
	return true

func setup(host) -> void:
	village=host
	land=host.land
	geo=host.geo
	expanded=Causeways.applies(land)
	if expanded:
		geo.joinery.command_roofs=true
		ARRIVAL=Causeways.Roads.CAMPS
		WATCH=Causeways.WATCH
	beacons.resize(FRONT.size())
	for key in ["StoneFoot","WatchSeat","Corner"]:
		village._shape(key)
	if not expanded:
		for key in ["Boardwalk","Rig","Moorage"]:village._shape(key)
	standards=Festival.new()
	standards.name="忠义堂旗阵"
	add_child(standards)
	_courses()
	_clear_ways()
	if expanded:
		Causeways.new().dress(self)
		preload("res://chronicle/terrain/defense_wharf.gd").dress(self)
		return
	_milestones()
	_shoulders()
	_moorings()
	_camps()

func observe(battle:SagaBattle,region,t:float,wind:float,night:float) -> void:
	if not sentries:
		sentries=Approach.new()
		sentries.name="哨墙与冲锋"
		add_child(sentries)
		sentries.setup(self)
	sentries.observe(battle,region,t,wind,night)

func weather(t:float,wind:float,rain:float,eye:=Vector3.ZERO,standard_phase:=-1.) -> void:
	standards.sync(t,wind,rain,village.sightlines,eye,standard_phase)
	if not lines.is_empty():_buoyancy(t,wind)
