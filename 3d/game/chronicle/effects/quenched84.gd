extends RefCounted
## 嗜血暴走只给斧刃加热。斧身、铆钉、木柄和角色沿用原材质。
## 按实际导入的 GLB 选择切面，骨附件随脚底地形修正之后的最终骨架更新。
const Grip = preload("res://chronicle/ensemble/grip84.gd")
const FIRE=preload("res://shaders/quenched84.gdshader")
const BONES:=[&"Hand.L",&"Ritual"]
# blender/characters/shape77_arms.py Workshop.axe / profile
# (从斧背到刃口的分段、半刃长、半刃厚)。三档取原模型对应的截面。
const PROFILES:=[
	[Vector3(.44,.0528590,.0185543),Vector3(.57,.0616598,.0164649),
	Vector3(.66,.0714411,.0153949),Vector3(.75,.0828541,.0141644),
	Vector3(.80,.0927773,.0132921),Vector3(.866,.1101309,.0103867),
	Vector3(.965,.1390238,.0031623),Vector3(1.,.1484,.0007)],
	[Vector3(.53,.0581176,.0169957),Vector3(.73,.0800000,.0144726),
	Vector3(.817,.0968830,.0128061),Vector3(.942,.1324443,.0049057),Vector3(1.,.1484,.0007)],
	[Vector3(.25,.0561435,.0300040),Vector3(.55,.0598114,.0167220),
	Vector3(.79,.0905165,.0135025),Vector3(1.,.1484,.0007)]
]
static var _patterns:Dictionary={}
var blades:Array[MeshInstance3D]=[]
var trails:=[[],[]]
var _bones:=PackedInt32Array()
var _rig:Skeleton3D
var _jiangzhou:=false
var _tier:=0
var swing:=.0
var intensity:=.0
var airborne:=false
var rebound:=.0
var flight:=.0
const CATCH_TIME:=.32
var _model:MeshInstance3D
var _wielded:Skin
var _empty:Skin

static func _count(jz:bool,tier:int)->int:
	return [9,7,4][tier] if jz else [10,6,4][tier]

static func _point(jz:bool,side:float,q:float,cut:Vector3,face:float)->Vector3:
	var axis:=Vector3(.11*side,-.48,.87).normalized()
	var edge:=axis.cross(Vector3.RIGHT).normalized()
	var center:=Vector3(.37*side,.85,.142)+axis*.431
	var v:=cut.x
	if jz:
		# 江州斧沿用 blender/ensemble/props.py paired 的凹背和外翻龙角。
		return center+edge*(.207*v-.046+.063*v*cos(q*PI))+axis*(.1485*q*(.59+.41*v)) \
				+Vector3.RIGHT*face*(.005+.023*(1.-v))
	return center+axis*(.018*sin(v*PI)+cut.y*q)+edge*(-.062+.282*v-.040*v*v*v*q*q) \
			+edge.cross(axis)*face*cut.z*(1.-.22*q*q*q*q)

static func _pattern(jz:bool,tier:int,hand:int)->ArrayMesh:
	var id:=int(jz)*6+tier*2+hand
	if _patterns.has(id):return _patterns[id]
	var sides:=_count(jz,tier)
	var axis:=Vector3(.11 if hand==0 else -.11,-.48,.87).normalized()
	var normal:=Vector3.RIGHT if jz else axis.cross(Vector3.RIGHT).normalized().cross(axis)
	var cuts:Array=PROFILES[tier]
	if jz:
		cuts=[]
		var slices:int=[6,3,2][tier]
		for j in range(slices/2,slices+1):cuts.append(Vector3(float(j)/slices,.0,.0))
	var xyz:=PackedVector3Array()
	var coords:=PackedVector2Array()
	var triangles:=PackedInt32Array()
	# Forward and reverse facets share a thin cutting lip. A millimetre of
	# clearance follows the actual normals instead of offsetting toward the lens.
	for layer in 2:
		var face:=1. if layer==0 else -1.
		for k in cuts.size():
			var cut:Vector3=cuts[k if layer==0 else cuts.size()-k-1]
			for j in sides+1:
				var u:=float(j)/sides
				var p:=_point(jz,1. if hand==0 else -1.,2.*u-1.,cut,face)
				xyz.append(p+normal*(.0015*face))
				coords.append(Vector2(u,cut.x))
				if j==0 or (layer==0 and k==0):continue
				var a:=xyz.size()-1
				var b:=a-sides-1
				triangles.append_array(PackedInt32Array([a-1,b-1,b,b,a,a-1]))
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=xyz
	arrays[Mesh.ARRAY_TEX_UV]=coords
	arrays[Mesh.ARRAY_INDEX]=triangles
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	_patterns[id]=mesh
	return mesh

static func _plate(jz:bool,tier:int,hand:int)->MeshInstance3D:
	var layer:=MeshInstance3D.new()
	layer.name="TemperedEdge"
	layer.mesh=_pattern(jz,tier,hand)
	layer.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	layer.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var metal:=ShaderMaterial.new()
	metal.shader=FIRE
	layer.material_override=metal
	return layer

static func warmup(room:SubViewport,focus:Vector3)->void:
	var plate:=_plate(false,1,0)
	plate.position=focus
	room.add_child(plate)

func bind(rig:Skeleton3D,variant:bool,tier:int)->bool:
	_rig=rig
	_jiangzhou=variant
	_tier=tier
	for bone in BONES:
		var index:=rig.find_bone(bone)
		if index<0:return false
		_bones.append(index)
	return true

# 回旋的钢斧由战场 MultiMesh 绘制。只在离掌和接回时切换本实例的两处绑定。
# 原网格、手指与他人共用的 Skin 保持不动，单次离掌过程没有逐帧网格重建。
func _fit(f)->bool:
	if is_instance_valid(_model):return _empty!=null
	for part:MeshInstance3D in f.body.avatar.find_children("*","MeshInstance3D",true,false):
		if not part.skin or not part.skin.has_meta(&"left_axe78"):continue
		var slots:=[int(part.skin.get_meta(&"left_axe78")),-1]
		for i in part.skin.get_bind_count():
			if part.skin.get_bind_name(i)==&"Ritual":slots[1]=i
		if slots[1]<0:return false
		_model=part
		_wielded=part.skin
		_empty=_wielded.duplicate() as Skin
		for hand in 2:
			var center:=Grip.palm(hand)
			var collapse:=Basis.from_scale(Vector3.ONE*.0001)
			_empty.set_bind_pose(slots[hand],_wielded.get_bind_pose(slots[hand])*Transform3D(collapse,center-collapse*center))
		return true
	return false

func release(f)->bool:
	if airborne:return true
	if not _fit(f) or _model.skin!=_wielded:return false
	_model.skin=_empty
	airborne=true
	rebound=.0
	flight=.0
	for blade in blades:blade.hide()
	for trail in trails:trail.clear()
	return true

func retrieve(settle:=false)->void:
	if not airborne:return
	if is_instance_valid(_model) and _model.skin==_empty:_model.skin=_wielded
	airborne=false
	rebound=CATCH_TIME if settle else .0
	flight=.0
	for blade in blades:
		if is_instance_valid(blade):blade.show()

# Held and thrown meshes use different origins. Express the real heel of
# the hand and cutting direction in one sampled world-space transform.
func grasp(hand:int)->Transform3D:
	var joint:=_bones[hand]
	var pose:=_rig.global_transform*_rig.get_bone_global_pose(joint)*_rig.get_bone_global_rest(joint).affine_inverse()
	var shaft:=Grip.shaft(hand)
	var blade:=-shaft.cross(Vector3.RIGHT).normalized()
	return Transform3D(pose.basis*Basis(blade,shaft,blade.cross(shaft)),pose*Grip.palm(hand))

func hold_frame(hand:int)->Basis:
	return grasp(hand).basis.orthonormalized()

func _attach()->void:
	for hand in 2:
		var socket:=BoneAttachment3D.new()
		socket.name="Fury"+str(hand)
		_rig.add_child(socket)
		socket.bone_idx=_bones[hand]
		var blade:=_plate(_jiangzhou,_tier,hand)
		blade.transform=_rig.get_bone_global_rest(_bones[hand]).affine_inverse()*Grip.roll(hand)
		blade.visible=not airborne
		socket.add_child(blade)
		blades.append(blade)

func cool()->void:
	if blades.is_empty():return
	for blade in blades:
		var socket:=blade.get_parent()
		socket.hide()
		socket.queue_free()
	blades.clear()
	for trail in trails:trail.clear()
	swing=.0
	intensity=.0

func forge(f,age:float,left:float)->void:
	if blades.is_empty():_attach()
	# 挥砍到达动作的劈入区时提亮刀锋。吸血反馈另由实际回血事件触发。
	swing=.0
	if f.u._lunge>.0 and f.body.clip in ["BasicStrike","Attack","Attack2"]:
		var diff:float=f.body.elapsed/f.body.duration-f._contact_phase()
		swing=smoothstep(-.235,-.01,diff)*(1.-smoothstep(.027,.25,diff))
	intensity=smoothstep(.0,.31,left)
	var flash:=1.-smoothstep(.08,.56,age)
	for hand in 2:
		var blade:=blades[hand]
		blade.layers=5 if f._reflection else 4
		var strike:=swing if hand==1 else swing*.66
		var state:=Vector4(age,intensity,maxf(flash,strike),1. if hand==0 else -1.)
		(blade.material_override as ShaderMaterial).set_shader_parameter(&"temper",state)

static func edge_at(jz:bool,tier:int,side:float,part:float)->Vector3:
	var n:=_count(jz,tier)
	var index:=clampi(floori(part*n),0,n-1)
	var u:=2.*index/n-1.
	var cut:=Vector3(1.,.1484,.0007)
	var p:=_point(jz,side,u,cut,.0)
	var q:=_point(jz,side,u+2./n,cut,.0)
	return p.lerp(q,part*n-index)

func rim(hand:int,part:float)->Vector3:
	# VFX run before BoneAttachment3D receives skeleton_updated for this frame.
	var pose:=_rig.global_transform*_rig.get_bone_global_pose(_bones[hand])*blades[hand].transform
	return pose*edge_at(_jiangzhou,_tier,1. if hand==0 else -1.,part)
