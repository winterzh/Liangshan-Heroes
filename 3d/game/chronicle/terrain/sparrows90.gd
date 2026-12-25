extends Node3D
## 第一家野店门旁的树麻雀。只根据我方角色的位置起落，不观察伏兵，也不占用
## 战斗对象、碰撞格和随机序列。四条起落线都绕出廊柱后才升到正脊上。
const Bird=preload("res://chronicle/terrain/flight90.gd")
const Land=preload("res://chronicle/terrain/landform.gd")
const UP:=Vector3.UP
# 起啄与换脚坐标相对店心，屋脊高按实机 Tavern 及 AgeTavern 的三角面测量。
const FEED:=[
	[Vector2(-1.061,3.016), Vector2(-.924,3.175),-.78,1.28,Vector3(1.09,1.04,.97)],
	[Vector2(-.685,3.817), Vector2(-.841,3.681),-.26,1.19,Vector3(.896,.932,.96)],
	[Vector2(-.245,3.237), Vector2(-.099,3.357),.19,1.31,Vector3(1.03,1.016,1.)],
	[Vector2(.411,3.681), Vector2(.258,3.839),.73,1.244,Vector3(.946,.86,.84)]
]
const RIDGE:=[5.81555,5.80843,5.80830,5.81367]
const ALARM:=Vector2(-.48,3.44)

class Visit:
	extends RefCounted
	var bird:Bird
	var spot:Array[Transform3D]=[]
	var perch:Transform3D
	var source:Transform3D
	var goal:Transform3D
	var trail:PackedVector3Array
	var crossed:=.0
	var duration:=.0
	var cant:=.0
	var offset:=.0
	var fly:=false
	var away:=false
	var heading:=.0
	var turns:=PackedFloat32Array()
	var returns:=0
	var starts:=0
	var rest:=.0
	var home_spin:=.0
	var calm:=.0
	var wing:=.0
	var index:=0

var visits:Array[Visit]=[]
var _origin:Vector3
var _land:Land
var _pigment:ShaderMaterial
var _last:=-1.
var _range:=-1.
var _rain:=-1.
var loc:Vector2
var danger:=false


static func install(stage):
	if DisplayServer.get_name()=="headless" or not stage.region.active or not is_instance_valid(stage.forts):return null
	var land:Land=stage.region.field
	if land.editable or land.level!="level7":return null
	var story=stage.battle.level
	if not ("taverns" in story) or story.taverns.is_empty():return null
	var inn:SagaUnit=story.taverns[0].u
	if not is_instance_valid(inn) or inn.position.distance_squared_to(Vector2(33.,31.)*16.)>4.:return null
	var site=stage.forts.sites.get(inn.entity_id)
	if not is_instance_valid(site) or not is_instance_valid(site.house) or not site.house.has_node("MengzhouMillet"):return null
	var art:=load(Bird.SOURCE) as PackedScene
	if not art:return null
	var flock:=new()
	flock.name="野店檐雀"
	flock._origin=site.house.global_position
	flock.loc=Vector2(flock._origin.x,flock._origin.z)
	flock._land=land
	stage.region.add_child(flock)
	flock._pigment=Bird.cloth(stage.sight,land.extent)
	for i in FEED.size():flock._spawn(art,i)
	flock._grain()
	return flock


func _pad(p:Vector2,yaw:float)->Transform3D:
	var d:=Vector2(.024,.0)
	var bed:=_land.bed
	var h:=_land.sample(bed,p)
	var slope:=_land.sample(bed,p-d)-_land.sample(bed,p+d)
	d=Vector2(.0,.024)
	var n:=Vector3(slope,.048,_land.sample(bed,p-d)-_land.sample(bed,p+d)).normalized()
	return Transform3D(Basis(Quaternion(UP,n))*Basis(UP,yaw),Vector3(p.x,h+.00027,p.y))


func _spawn(art:PackedScene,i:int)->void:
	var v:=Visit.new()
	var spec:Array=FEED[i]
	v.index=i
	v.bird=Bird.new()
	v.bird.attach(self,art,_pigment,spec[4])
	v.offset=1.08+1.371*i
	v.cant=1. if i%2 else -1.
	v.home_spin=atan2(spec[1].x-spec[0].x,spec[1].y-spec[0].y)
	var size:=Vector3.ONE*float(spec[3])
	for j in 2:
		var start:=_pad(loc+spec[j],v.home_spin-.68*v.cant+j*v.cant*1.434)
		start.basis=start.basis.scaled_local(size)
		v.spot.append(start)
	var top:=_origin+Vector3(spec[2],RIDGE[i]-.00578,.0)
	v.perch=Transform3D(Basis(UP,(1.495+.027*i)*v.cant)*Basis(Vector3.RIGHT,-.024),top)
	v.perch.basis=v.perch.basis.scaled_local(size)
	v.bird.root.global_transform=v.spot[0]
	v.rest=v.offset
	visits.append(v)


func _shy(stage)->bool:
	var grain:=loc+ALARM
	# 酒望的范围交互会在台阶以前停步，脚步声得先到檐下。
	var limit:=4.719 if danger else 3.894
	for u:SagaUnit in stage.battle.units:
		if not is_instance_valid(u) or u.faction!=0 or u.is_building or u.is_resource or u.garrisoned or u.hp<=.0:continue
		if grain.distance_squared_to(u.position/16.)<=limit*limit:return true
	return false


# 站立时只转头。换脚的摆向留在腾空期间，脚趾落到地面三角面才停。
func _feed(v:Visit,t:float)->void:
	var a:=t-v.rest
	var cycle:=2.52+.124*v.index
	var phase:=fposmod(a,cycle)
	var j:=floori(a/cycle)&1
	var hop:=smoothstep(cycle-.197,cycle-.022,phase)
	var rise:=4.*hop*(1.-hop)
	var press:=smoothstep(cycle-.342,cycle-.227,phase)*(1.-smoothstep(cycle-.21,cycle-.14,phase))
	var seat:=v.spot[j].interpolate_with(v.spot[1-j],hop)
	seat.origin+=UP*.082*rise
	v.bird.root.global_transform=seat
	var aim:=smoothstep(.24,.382,phase)*(1.-smoothstep(.428,.581,phase))
	var second:=smoothstep(.77,.91,phase)*(1.-smoothstep(.96,1.138,phase))
	if (floori(a/cycle)+v.index)%3!=1:aim+=second
	var alert:=(1.-smoothstep(.0,.122,v.calm-t)) if v.calm>.0 else .0
	aim*=1.-alert
	press=maxf(press,.763*smoothstep(.0,.69,alert)*(1.-smoothstep(.69,1.,alert)))
	var scan:=.36*sin(2.7*a)+.19*cos(5.831*a)
	scan+=.33*smoothstep(1.23,1.346,phase)*(1.-smoothstep(1.79,1.94,phase))
	v.bird.pose(t+v.offset,aim,(1.-aim)*(1.-alert)*scan,press,.0,.0,.0,.079*rise,.053*rise)


func _begin(v:Visit,t:float)->void:
	v.fly=true
	v.crossed=t
	v.duration=(1.19+.069*v.index)*(.92 if v.away else 1.)
	v.source=v.bird.root.global_transform
	v.goal=v.spot[0] if v.away else v.perch
	v.trail=PackedVector3Array()
	var p:=v.goal.origin if v.away else v.source.origin
	var high:=v.perch.origin
	var side:=v.cant
	var far:=4.42+.493*v.index
	# 正向升起先外摆，掠到屋檐上方时已高出瓦面。回程避开同伴、减速落脚。
	var a:=Vector3(p.x+.315*side,p.y+2.831+.387*v.index,_origin.z+far+1.072)
	var b:=Vector3(high.x-.946*side,high.y+2.62-.093*v.index,_origin.z+3.92)
	if v.away:
		a.x+=side*.345
		a.z+=1.03
		b.x-=side*.673
		v.returns+=1
	else:v.starts+=1
	v.trail=PackedVector3Array([high,b,a,p] if v.away else [p,a,b,high])
	# 垂直爬升的切线投影几乎为零，直接取 atan2 会把一次转弯压进一帧。
	# 以出发、升空和进脊时的实际航向引导转身，在越过檐口前完成侧倾。
	var g:=v.trail
	v.turns=PackedFloat32Array([v.source.basis.orthonormalized().get_euler().y])
	var keys:=[.114,.393,.897] if v.away else [.114,.687,.842]
	for k:float in keys:
		var d:=g[0].bezier_derivative(g[1],g[2],g[3],k)
		v.turns.append(atan2(d.x,d.z))
	v.turns.append(v.goal.basis.orthonormalized().get_euler().y)


func _air(v:Visit,t:float)->void:
	var clock:=(t-v.crossed)/v.duration
	if clock>=1.:
		v.away=not v.away
		v.fly=false
		v.rest=t
		v.calm=.0
		v.wing=.0
		v.bird.root.global_transform=v.goal
		if v.away:_roof(v,t)
		else:_feed(v,t)
		return
	var u:=clampf(clock,.0,1.)
	var g:=v.trail
	var f:=lerpf(u,smoothstep(.0,1.,u),.555)
	var p:=g[0].bezier_interpolate(g[1],g[2],g[3],f)
	var velocity:=g[0].bezier_derivative(g[1],g[2],g[3],f)
	var tilt:=atan2(velocity.y,Vector2(velocity.x,velocity.z).length())
	var mid:=.374 if v.away else .637
	if u<.226:v.heading=lerp_angle(v.turns[0],v.turns[1],smoothstep(.0,.226,u))
	elif u<mid:v.heading=lerp_angle(v.turns[1],v.turns[2],smoothstep(.226,mid,u))
	elif u<.769:v.heading=lerp_angle(v.turns[2],v.turns[3],smoothstep(mid,.769,u))
	else:v.heading=lerp_angle(v.turns[3],v.turns[4],smoothstep(.769,1.,u))
	var wing:=smoothstep(.0,.136,u)*(1.-smoothstep(.864,1.,u))
	var float_leg:=smoothstep(.035,.236,u)*(1.-smoothstep(.781,.962,u))
	var bank:=v.cant*.326*sin(PI*u)*sin(4.71*u)
	var gliding:=smoothstep(.367,.494,u)*(1.-smoothstep(.597,.71,u))
	var beat:=wing*(1.-.938*gliding)
	var pose:=Transform3D(Basis(UP,v.heading).scaled_local(v.goal.basis.get_scale()),p)
	v.bird.root.global_transform=pose
	var stroke:=(t-v.crossed)*TAU*(4.87+.214*v.index)-.38
	var pitch:=clampf(-tilt*.68,-.771,.811)*wing
	v.bird.pose(t+v.offset,.0,.0,.0,wing,stroke,beat,float_leg,pitch,bank)
	v.wing=wing


func _roof(v:Visit,t:float)->void:
	var s:=t+v.offset
	var gaze:=(.432*sin(s*1.13)+.29*sin(s*3.83))*(1.-exp(-5.*maxf(.0,t-v.rest)))
	v.bird.pose(s,.0,gaze,.0,.0,.0,.0,.0,.017*sin(s*3.34))


func tick(stage,now:float)->void:
	if _last>=.0 and now<=_last+.00001:return
	_last=now
	if _range!=stage.region.last_range:
		_range=stage.region.last_range
		_pigment.set_shader_parameter("lens_range80",_range)
	if _rain!=stage.rain:
		_rain=stage.rain
		_pigment.set_shader_parameter("wet",_rain)
	danger=_shy(stage)
	for v in visits:
		if not v.fly:
			if danger!=v.away:
				if v.calm==.0:
					v.calm=now+(.125+.047*v.index if danger else 3.33+.691*v.index)
				if now>=v.calm:_begin(v,now)
			else:v.calm=.0
		if v.fly:_air(v,now)
		elif v.away:_roof(v,now)
		else:_feed(v,now)

# 竹箩旁散开的谷粒，按实际铺地三角面取高。单一网格只绘制一次，不给每粒谷物建节点。
func _grain()->void:
	var verts:=PackedVector3Array()
	var uv:=PackedVector2Array()
	var rgba:=PackedColorArray()
	var normals:=PackedVector3Array()
	var indices:=PackedInt32Array()
	var ring:=PackedVector3Array()
	var connect:=PackedInt32Array()
	for row in 3:
		for j in 7:
			var theta:=TAU*j/7.
			var radius:float=[1.,.88,.29][row]
			var height:float=[-.137,.568,.971][row]
			ring.append(Vector3(cos(theta)*radius,height,sin(theta)*radius))
			var m:=j+row*7
			var n:=(j+1)%7+row*7
			if row<2:
				connect.append_array(PackedInt32Array([m,n,m+7,n,n+7,m+7]))
			elif j in [1,2,3,4,5]:connect.append_array(PackedInt32Array([14,m,n]))
	var paints:=[Color("ab7738"),Color("b78337"),Color("be9650"),Color("9b743e")]
	var rng:=RandomNumberGenerator.new()
	rng.seed=562704
	for i in 324:
		var scatter:=rng.randf()
		var angle:=rng.randf_range(-PI,PI)
		var index:=i%8
		var p:Vector2=loc+FEED[index>>1][index%2]+Vector2(sin(angle),cos(angle))*pow(scatter,1.554)*.316
		if i>196:
			var d:=pow(scatter,1.412)
			p=loc+Vector2(-1.302+.68*d,2.731+.586*d)+Vector2(sin(angle),cos(angle))*(.094+.178*d)*rng.randf()
		var length:=rng.randf_range(.00227,.00416)
		var foot:=Vector3(p.x,_land.sample(_land.bed,p)-.00026,p.y)
		var basis:=Basis(UP,rng.randf_range(.0,TAU)).scaled_local(Vector3(length*.84,length*.87,length*1.42))
		var color:Color=paints[rng.randi_range(0,3)].srgb_to_linear()
		for j:int in connect:indices.append(verts.size()+j)
		for q:Vector3 in ring:
			verts.append(foot+basis*q)
			normals.append(((basis*q).normalized()+UP*1.161).normalized())
			rgba.append(color)
			uv.append(Vector2(18.21,.0))
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=verts
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_COLOR]=rgba
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_INDEX]=indices
	var batch:=MeshInstance3D.new()
	batch.name="散粟"
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	batch.mesh=mesh
	batch.material_override=_pigment
	batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	batch.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	add_child(batch)
