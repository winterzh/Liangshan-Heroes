extends RefCounted
## 三条陆路与布兵共用路点。只在地形建网前运行一次，不占格，也不读下一波。
const Land=preload("res://chronicle/terrain/landform.gd")
const T=Land.T
const Roads=preload("res://chronicle/defense/three_roads.gd")
# 东墙、两关之间的南墙、山前关西侧。烽台只替换既有墙板。
const WATCH:=[Vector2i(31,36),Vector2i(23,44),Vector2i(14,44)]
const INNER:=[
	[Vector2i(18,32)],
	[Vector2i(27,40),Vector2i(24,37),Vector2i(21,35)],
	[Vector2i(18,32)]
]
const SIDES:=[-1.,1.,-1.]
const VERGE:=[T.GRASS,T.PLAIN,T.FOREST,T.DRYHILL,T.MARSH,T.REEDS,T.SHORE]
# 各模型实际接地半宽和半深。营帐按绳桩避让，按两侧帐脚贴坡。
const FEET:={
	"Pavilion":Vector2(1.895,1.528),"Booth":Vector2(.853,.493),
	"GuardDrum":Vector2(.556,.452),"Supplies":Vector2(.955,.636),
	"Timber":Vector2(.242,.518),"Rig":Vector2(.477,.08)
}

var field
var land:Land
var sites:Array[Vector3]=[]

static func applies(surface:Land) -> bool:
	return surface.w==Roads.SIZE.x and surface.h==Roads.SIZE.y

static func trace(host) -> void:
	var terrain:Land=host.land
	for i in Roads.TRAILS.size():
		var points:=PackedVector2Array()
		for cell:Vector2 in Roads.TRAILS[i]:
			points.append(terrain.center(Vector2i(cell)))
		host.route_meters.append(terrain.center(Roads.CAMPS[i]))
		host.gate_meters.append(points[-1])
		for cell:Vector2i in INNER[i]:
			points.append(terrain.center(cell))
		# 折点和门槛都保留格心，车辙在地面网格的 UV 中连续变化。
		host._lane(points,13.27*i,false)

func dress(host) -> void:
	field=host
	land=host.land
	field.village._shape("Trail")
	for i in Roads.TRAILS.size():
		var path:Array=Roads.TRAILS[i]
		var origin:=land.center(Roads.CAMPS[i])
		var heading:Vector2=(path[1]-path[0]).normalized()
		# 水陆衔接处有真实的干湿边界，路签和营房均由地形取高。
		_sign(i,origin,heading)
		_camp(i,origin,heading)
		_verge(i,path)
		field.village._reserve(Roads.CAMPS[i],6)
		field.village._reserve(Vector2i(path[-1]),3)

func _dry(p:Vector2,radius:float) -> bool:
	# 支点不能落在水里或压住道路。地形取样沿用渲染时的三角面。
	if land.at_m(p) not in VERGE or land.ground(p)<.12:return false
	for axis:Vector2 in [Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT]:
		var foot:=p+axis*radius
		if land.at_m(foot) not in VERGE or land.ground(foot)<.067:return false
	return true

func _sign(index:int,origin:Vector2,heading:Vector2) -> void:
	var across:=Vector2(heading.y,-heading.x)*float(SIDES[index])
	var best:=INF
	var point:=Vector2.ZERO
	# 两面题字。先找路肩平处，优先面向本路来军和默认俯视镜头。
	for side:float in [1.,-1.]:
		for depth:float in [14.,12.,16.,18.,10.,20.]:
			for offset:float in [5.02,5.71,4.51,6.28]:
				var q:=origin+heading*depth+across*offset*side
				if not _dry(q,.39):continue
				var slope:=1.-land.normal_at(q).y
				var score:=absf(depth-14.)+absf(offset-5.02)+slope*16.+(1.6 if side<.0 else .0)
				if score<best:
					best=score
					point=q
	if not is_finite(best):return
	var angle:float=[.317,-.532,.691][index]
	var post:MeshInstance3D=field._post("NoticePost",point,angle,1.257,-.025)
	var title:String=field.FRONT[index]
	post.name=title+"路牌"
	var columns:=PackedStringArray()
	for character in title:columns.append(character)
	for side:float in [-1.,1.]:
		field.village._inscribe(post,"\n".join(columns),Vector3(.0,1.271,.112*side),
			.212 if index==0 else .26,Color("ebce97"),.0 if side>0. else PI)
	field.landing_signs.append(post)
	sites.append(Vector3(point.x,point.y,.81))
	field.village._reserve(Vector2i((point*.5).floor()))

func _camp(index:int,origin:Vector2,heading:Vector2) -> void:
	# 帐、棚和行军物资分置两翼，留出中军的三格布兵区及整条出营通道。
	var wing:=Vector2(heading.y,-heading.x)*float(SIDES[index])
	_pitch(index,origin,-heading,"Pavilion",.815,2.275)
	_pitch(index,origin,wing,"Booth",.953,1.532)
	_pitch(index,origin,-wing,"Pavilion",.697,1.975)
	_pitch(index,origin,wing-heading,"GuardDrum",.846,.816)
	_pitch(index,origin,-wing-heading,"Supplies",.907,1.127)
	_pitch(index,origin,wing+heading*.59,"Timber",1.136,.793)
	_pitch(index,origin,-wing+heading*.59,"Rig",1.051,.742)

func _bed(p:Vector2,facing:Vector2,foot:Vector2) -> Vector4:
	var wide:=Vector2(facing.y,-facing.x)*foot.x
	var deep:=facing*foot.y
	var rise_x:=(land.ground(p+wide)-land.ground(p-wide))*.5
	var rise_z:=(land.ground(p+deep)-land.ground(p-deep))*.5
	var center:=land.ground(p)
	var low:=.0
	var high:=.0
	for x:float in [-1.,1.]:
		for z:float in [-1.,1.]:
			var gap:=land.ground(p+wide*x+deep*z)-center-rise_x*x-rise_z*z
			low=minf(low,gap)
			high=maxf(high,gap)
	return Vector4(rise_x/foot.x,rise_z/foot.y,low,high-low)

func _pitch(index:int,origin:Vector2,direction:Vector2,kind:String,k:float,radius:float) -> void:
	var point:=Vector2.ZERO
	var cost:=INF
	var unit:=direction.normalized()
	var foot:Vector2=FEET[kind]*k
	var bed:=Vector4.ZERO
	# 有限、确定的圆周取样。绕开河湾，避免单一场景偏移量把营帐架到水上。
	for distance:float in [9.51,10.13,8.84,10.77,8.31,11.35]:
		for turn in range(-8,9):
			var angle:=turn*.146
			var offset:=unit.rotated(angle)*distance
			var p:=origin+offset
			# 中心到 7×7 方格的外缘正好七米，连营帐两侧的绳桩也留在界外。
			if maxf(absf(offset.x),absf(offset.y))<7.015+radius:continue
			var c:=Vector2i((p*.5).floor())
			if field.village.keep_clear.has(c):continue
			var near:=false
			for placed in sites:
				if Vector2(placed.x,placed.y).distance_to(p)<radius+placed.z+.316:
					near=true
					break
			if near or not _dry(p,radius):continue
			var slope:=1.-land.normal_at(p).y
			if slope>.041:continue
			var fit:=_bed(p,-offset.normalized(),foot)
			var score:=absf(angle)*1.74+absf(distance-9.39)*.69+slope*58.-land.near_water(p)*.176+fit.w*16.
			if score<cost:
				cost=score
				point=p
				bed=fit
	if not is_finite(cost):return
	var toward:=(origin-point).normalized()
	var yaw:=atan2(toward.x,toward.y)
	var body:MeshInstance3D=field._post(kind,point,yaw,k,bed.z-.019)
	body.set_meta("defense_camp",index)
	var right:=Vector3(toward.y,bed.x,-toward.x).normalized()
	var front:=Vector3(toward.x,bed.y,toward.y).normalized()
	var normal:=front.cross(right).normalized()
	body.basis=Basis(right,normal,right.cross(normal)).scaled(Vector3.ONE*k)
	land.shadow(point,radius*1.43,.256)
	sites.append(Vector3(point.x,point.y,radius))

func _verge(index:int,path:Array) -> void:
	# 细碎石列沿行军方向压进地表，避开营门、主路、水岸和高坡。
	var station:=index*11
	for segment in range(1,path.size()):
		var start:=land.center(Vector2i(path[segment-1]))
		var end:=land.center(Vector2i(path[segment]))
		var along:=(end-start).normalized()
		var shoulder:=Vector2(along.y,-along.x)
		var distance:=start.distance_to(end)
		var samples:=maxi(1,roundi(distance/6.8))
		for j in samples:
			station+=1
			var p:=start.lerp(end,(j+.51)/samples)
			if p.distance_to(field.route_meters[index])<15. or p.distance_to(field.gate_meters[index])<7.:continue
			var offset:=3.811+.534*cos(station*1.229)
			p+=shoulder*offset*(-1. if station%2 else 1.)
			if land.at_m(p) not in VERGE or land.normal_at(p).y<.935 or land.ground(p)<.084:continue
			var k:=.616+.194*sin(station*3.71)
			field.geo.place("Trail",land.position(p)-Vector3.UP*.023,k,-along.angle()+.131*sin(station))
			land.shadow(p,.741,.168)
