extends RefCounted
## 从 Human_02 握刀手的原始曲线取出劈砍方向，在短暂的劈入段适配对方的身高和坡差。
## 坐标来自各组兵器实际蒙皮的刃尖，均相对绑定姿势。全程保留握柄和双脚位置。
const Grip = preload("res://chronicle/ensemble/grip84.gd")
const Motion=preload("res://chronicle/ensemble/motion74.gd")
const EDGES:={
	"blade":Vector3(-.447,.387,.937),
	"shield":Vector3(-.447,.387,.937),
	"twin":Vector3(-.453,.546,.864),
	"cudgel":Vector3(-.473,.359,.909),
	"pair":Vector3(-.449,.474,.806),
	"oar":Vector3(-.517,-.055,1.292),
	"axes":Vector3(-.433,.672,.687),
	"scholar":Vector3(-.385,.730,.435),
	"carried":Vector3(-.367,.690,.212)
}
const LONG_EDGE:=Vector3(-.456,.284,1.068)
var _rig:Skeleton3D
var _upper: int
var _elbow: int
var _wrist: int
var _knife: int
var _edge:Vector3
var _upper_rot:Quaternion
var _elbow_rot:Quaternion
var _wrist_rot:Quaternion
var _applied:=false
var _axe:=false


static func bind(actor):
	var rig:Skeleton3D=actor.body.rig
	if not rig:return null
	var role:String=actor.body.key.get_file().trim_suffix("_field").trim_suffix("_far")
	if role=="liutang":role="liu_tang"
	var lead:=Motion.leader(role)
	var kit:Array=Motion.GROUPS.get(lead,[])
	if kit.is_empty() or not EDGES.has(kit[0]):return null
	var edge:Vector3=EDGES[kit[0]]
	if lead in ["liu_tang","li_jun","guan_zhanzi"]:edge=LONG_EDGE
	if role in ["li_kui","li_kui_jiangzhou"]:edge=Grip.strike(1,role=="li_kui_jiangzhou")
	if role=="shi_qian_lantern":edge=Vector3(-.365,.605,.268)
	if role in ["lao_duguan","zhu_zhaofeng"]:edge=Vector3(-.420,.764,.367)
	var stroke=new()
	stroke._axe=role in ["li_kui","li_kui_jiangzhou"]
	stroke._upper=rig.find_bone(&"UpperArm.R")
	stroke._elbow=rig.find_bone(&"Forearm.R")
	stroke._wrist=rig.find_bone(&"Hand.R")
	stroke._knife=rig.find_bone(&"Ritual")
	if mini(mini(stroke._upper,stroke._elbow),mini(stroke._wrist,stroke._knife))<0:return null
	if rig.get_bone_parent(stroke._knife)!=stroke._wrist:return null
	stroke._edge=rig.get_bone_global_rest(stroke._knife).affine_inverse()*edge
	stroke._rig=rig
	return stroke


func restore()->void:
	if not _applied:return
	_applied=false
	if not is_instance_valid(_rig):return
	_rig.set_bone_pose_rotation(_upper,_upper_rot)
	_rig.set_bone_pose_rotation(_elbow,_elbow_rot)
	_rig.set_bone_pose_rotation(_wrist,_wrist_rot)


func _steer(index:int,arm:Vector3,point:Vector3,limit:float,weight:float)->void:
	if minf(arm.length_squared(),point.length_squared())<.0001:return
	var q:=Quaternion(arm.normalized(),point.normalized())
	var angle:=q.get_angle()
	q=Quaternion.IDENTITY.slerp(q,weight*minf(1.,limit/maxf(.0001,angle)))
	var axis:=_rig.get_bone_global_pose(index).basis.orthonormalized().get_rotation_quaternion()
	_rig.set_bone_pose_rotation(index,(_rig.get_bone_pose_rotation(index)*axis.inverse()*q*axis).normalized())


func apply(f,progress:float,contact:float,target_local:Vector3)->void:
	if _applied:restore()
	var offset:=progress-contact
	if absf(offset)>.235 or f.body.rig!=_rig:return
	var chest:=_rig.to_local(f.body.to_global(target_local))
	if not chest.is_finite() or chest.z<.15:return
	var shoulder:=_rig.get_bone_global_pose(_upper).origin
	var elbow:=_rig.get_bone_global_pose(_elbow).origin
	var wrist:=_rig.get_bone_global_pose(_wrist).origin
	var tip:=_rig.get_bone_global_pose(_knife)*_edge
	var length:=tip.distance_to(wrist)
	if length<.18:return
	# 攻击者与目标相向冲锋时落点在刃腹，保持握手在面前，避免短距反折。
	var drive:=smoothstep(-.216,-.003,offset)*(1.-smoothstep(.005,.222,offset))
	var facing:=Vector3(chest.x,0.,chest.z).normalized()
	var goal:=chest-facing*(.085 if length>.48 else .064)
	goal.y+=.044
	if _axe:
		# 让下刃劈在近侧肩颈，避免把整个斧头插入胸腔。
		goal+=Vector3.UP*.077-facing*.058
	# 刃口主接触区。棍梢和刀尖尽量停在身体前半部，近体时先收肘，
	# 只有目标已经挤进了臂弯才沿兵器向内换接触点。
	var span:=goal.distance_to(shoulder)
	var edge_limit:=lerpf(.51,.92,smoothstep(.39,.98,span/length))
	var fraction:=clampf((span-.368)/length,edge_limit,.992)
	var bite:=wrist.lerp(tip,fraction)
	var upper:=elbow-shoulder
	var fore:=bite-elbow
	var a:=upper.length()
	var b:=fore.length()
	if minf(a,b)<.045:return
	# 取原动作肘部所在的弯曲平面。用肩到肘、肘到刃腹这两个定长段扣住接触点。
	var reach:=goal-shoulder
	var axis:=reach.normalized()
	var side:=upper.slide(axis)
	if side.length_squared()<.0001:side=Vector3(-.7,-.65,0.).slide(axis)
	var dist:=clampf(reach.length(),absf(a-b)+.009,a+b-.003)
	var along:=(dist*dist+a*a-b*b)/maxf(.001,2.*dist)
	var arc:=axis*along+side.normalized()*sqrt(maxf(.0,a*a-along*along))
	_upper_rot=_rig.get_bone_pose_rotation(_upper)
	_elbow_rot=_rig.get_bone_pose_rotation(_elbow)
	_wrist_rot=_rig.get_bone_pose_rotation(_wrist)
	_applied=true
	_steer(_upper,upper,arc,.7,drive)
	var adjusted:=_rig.get_bone_global_pose(_elbow).origin
	var live:=_rig.get_bone_global_pose(_wrist).origin.lerp(_rig.get_bone_global_pose(_knife)*_edge,fraction)
	_steer(_elbow,live-adjusted,goal-adjusted,1.07,drive)
	# 手腕在最后一小段顺势压锋。持棍时目标若突然压低身形，
	# 仍允许肘部保留原来的斜挥弧线，避免僵直地把前臂摆到肩后。
	var grip:=_rig.get_bone_global_pose(_wrist).origin
	var at:=_rig.get_bone_global_pose(_knife)*_edge
	_steer(_wrist,at-grip,goal-grip,.42,drive*drive)
