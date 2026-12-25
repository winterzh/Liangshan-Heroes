extends RefCounted
## 树麻雀的关节姿态。米制，+Z 面向喙尖。展翼是 Blender 绑定姿势。
## 肩抬起先于腕翻转，指部初级飞羽在回程时向身后并拢。
const SOURCE := "res://models/sparrow90.glb"
const BODY := Vector3(.0,.043,.0)
const CROP := Vector3(.0,.06,.02)
const TAIL := Vector3(.0,.044,-.032)
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
var root:Node3D
var rig:Skeleton3D
var mesh:MeshInstance3D
var bind:Array[Transform3D]=[]
var indices:Dictionary={}
var _clock:=-1.
var _folded:=-1.
var _vanes:=PackedInt32Array()
var _shut:Array[Transform3D]=[]
var _glide:Array[Transform3D]=[]


static func cloth(sight:Texture2D=null,extent:=Vector2(128.,128.))->ShaderMaterial:
	var plume:=ShaderMaterial.new()
	plume.shader=preload("res://chronicle/terrain/passer90.gdshader")
	plume.set_shader_parameter("chart_extent",extent)
	if sight:plume.set_shader_parameter("sight",sight)
	return plume


func attach(parent:Node3D,shape:PackedScene,pigment:ShaderMaterial,shade:=Vector3.ONE)->void:
	root=shape.instantiate() as Node3D
	parent.add_child(root)
	rig=root.find_child("Skeleton3D",true,false) as Skeleton3D
	mesh=root.find_child("TreeSparrow90",true,false) as MeshInstance3D
	mesh.material_override=pigment
	mesh.set_instance_shader_parameter(&"brood",shade)
	mesh.custom_aabb=AABB(Vector3(-.145,-.083,-.134),Vector3(.29,.287,.246))
	mesh.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	for i in rig.get_bone_count():
		bind.append(rig.get_bone_global_rest(i))
		indices[rig.get_bone_name(i)]=i
	# 绑定姿态展翼。把每根飞羽卷到胸侧需要不同的腕上落点和转角。
	# 只在起落时改变局部关节，站立或振翅时由肩、腕和掌三处带动。
	var extra:Dictionary=mesh.get_meta(&"extras",{})
	if extra.has("fold90"):
		var plumes:Dictionary=JSON.parse_string(extra.fold90)
		for key:String in plumes:
			var state:Array=plumes[key]
			var j:int=indices[key]
			var inverse:=bind[rig.get_bone_parent(j)].affine_inverse()
			var q:=Quaternion(state[3],state[4],state[5],state[6]).normalized()
			var tip:=Transform3D(Basis(q)*bind[j].basis,Vector3(state[0],state[1],state[2]))
			_vanes.append(j)
			_glide.append(rig.get_bone_rest(j))
			_shut.append(inverse*tip)
	pose(.0,.0,.0,.0,.0,.0,.0,.0)


func _tuck(amount:float)->void:
	if absf(amount-_folded)<.00001:return
	_folded=amount
	for n in _vanes.size():
		rig.set_bone_pose(_vanes[n],_glide[n].interpolate_with(_shut[n],amount))


func _post(key:StringName,shift:Transform3D)->void:
	var j:int=indices[key]
	rig.set_bone_global_pose(j,shift*bind[j])


static func about(p:Vector3,r:Basis,goal:Vector3)->Transform3D:
	return Transform3D(r,goal-r*p)


func _side(side:float,suffix:String,body:Transform3D,spread:float,stroke:float,beat:float,legs:float)->void:
	var upstroke:=.5+.5*cos(stroke)
	var lift:=beat*sin(stroke)
	var tip:=beat*sin(stroke-.553)
	var socket:=Vector3(.013*side,.054,.01)
	var wrist:=Vector3(.049*side,.053,.016)
	var fan:=Vector3(.045*side,.053,.011)
	var shoulder:=Basis(Z,side*(.071*spread+lift*.961))*Basis(X,beat*.153*cos(stroke-.42))
	shoulder*=Basis(Y,-.117*spread*beat*upstroke*side)
	var arm:=body*about(socket,shoulder,socket)
	_post("Wing"+suffix,arm)
	var leading:=Basis(Z,(.063*spread+tip*1.16-.246*beat*upstroke)*side)
	leading*=Basis(Y,side*.286*upstroke*spread*beat)*Basis(X,beat*.209*cos(stroke-.4))
	var hand:=about(wrist,body.basis*leading,arm*wrist)
	_post("Primary"+suffix,hand)
	var palm:=Basis(Quaternion(shoulder).slerp(Quaternion(leading),.744))
	_post("Fan"+suffix,about(fan,body.basis*palm,hand*fan))
	# Feet remain at the seed patch while the breast leans forward. In
	# flight the tarsi swing behind the rump and all four toes fold in.
	var knee:=Vector3(.0084*side,.026,-.006)
	var toe:=Vector3(.0081*side,.0032,.0041)
	var knee_at:=body*knee
	var toe_at:=toe.lerp(body*Vector3(.0086*side,.028,-.028),legs)
	var axis:=toe_at-knee_at
	var target:=Basis(Quaternion((toe-knee).normalized(),axis.normalized()))
	var link:=(toe-knee).normalized()
	var length:=axis.length()/toe.distance_to(knee)-1.
	var stretch:=Basis(X+link*(link.x*length),Y+link*(link.y*length),Z+link*(link.z*length))
	_post("Heel"+suffix,about(knee,target*stretch,knee_at))
	_post("Toe"+suffix,about(toe,Basis(X,-legs*1.728),toe_at))


func pose(t:float,peck:float,scan:float,dip:float,spread:float,stroke:float,beat:float,legs:float,
		incline:=.0,bank:=.0)->void:
	var lean:=-.116+peck*.919+spread*.31+incline
	var center:=BODY+Vector3(.0,.00074*sin(t*8.64)-.0117*peck-.0052*dip,.006*peck+.0011*dip)
	var body:=about(BODY,Basis(Z,bank)*Basis(X,lean),center)
	_post("Breast",body)
	var raise_head:=.081+.514*peck-.486*spread-.61*incline
	var watch:=Basis(Y,scan)*Basis(Z,-.136*scan)*Basis(X,raise_head)
	_post("Head",body*about(CROP,watch,CROP+Vector3(.0,-.001*peck,.002*peck)))
	var flick:=.042*sin(t*5.3+.71)+.18*dip+.16*spread
	_post("Tail",body*about(TAIL,Basis(X,flick),TAIL))
	_tuck(1.-smoothstep(.0,.98,spread))
	_side(1.,"L",body,spread,stroke,beat,legs)
	_side(-1.,"R",body,spread,stroke,beat,legs)
	_clock=t
