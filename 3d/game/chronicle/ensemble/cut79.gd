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
var _pommel:Vector3
var _upper_rot:Quaternion
var _elbow_rot:Quaternion
var _wrist_rot:Quaternion
var _applied:=false
var _axe:=false
var long_hilt:=false
var _spine:=-1
var _back_rot:Quaternion


static func bind(actor):
	var rig:Skeleton3D=actor.body.rig
	if not rig:return null
	var role:String=actor.body.key.get_file().trim_suffix("_field").trim_suffix("_far")
	if role=="liutang":role="liu_tang"
	var lead:=Motion.leader(role)
	var kit:Array=Motion.GROUPS.get(lead,[])
	if kit.is_empty():return null
	if kit[0]=="ritual" or (kit[0]=="cudgel" and actor.body.contact155>.0):
		var sweep=new()
		sweep._rig=rig
		sweep._spine=rig.find_bone(&"Spine")
		return sweep if sweep._spine>=0 else null
	if not EDGES.has(kit[0]):return null
	var edge:Vector3=EDGES[kit[0]]
	if lead in ["liu_tang","li_jun","guan_zhanzi"]:edge=LONG_EDGE
	if role in ["li_kui","li_kui_jiangzhou","suo_chao"]:edge=Grip.strike(1,role!="li_kui")
	if role=="shi_qian_lantern":edge=Vector3(-.365,.605,.268)
	if role in ["lao_duguan","zhu_zhaofeng"]:edge=Vector3(-.420,.764,.367)
	var stroke=new()
	stroke._axe=role in ["li_kui","li_kui_jiangzhou"]
	stroke.long_hilt=edge==LONG_EDGE
	stroke._upper=rig.find_bone(&"UpperArm.R")
	stroke._elbow=rig.find_bone(&"Forearm.R")
	stroke._wrist=rig.find_bone(&"Hand.R")
	stroke._knife=rig.find_bone(&"Ritual")
	if mini(mini(stroke._upper,stroke._elbow),mini(stroke._wrist,stroke._knife))<0:return null
	if rig.get_bone_parent(stroke._knife)!=stroke._wrist:return null
	var bind_pose:=rig.get_bone_global_rest(stroke._knife).affine_inverse()
	stroke._edge=bind_pose*edge
	if kit[0] in ["blade","shield"] and role not in ["guan_dao","liang_dao"]:
		# 制式刀柄尾距掌心 16 厘米，长柄取同一截，短柄朴刀够不到护腕。
		stroke._pommel=bind_pose*(Vector3(-.369,.849,.141)-Vector3(-.08,-.61,.79).normalized()*.16)
	stroke._rig=rig
	return stroke


func restore()->void:
	if not _applied:return
	_applied=false
	if not is_instance_valid(_rig):return
	if _spine>=0:
		_rig.set_bone_pose_rotation(_spine,_back_rot)
		return
	_rig.set_bone_pose_rotation(_upper,_upper_rot)
	_rig.set_bone_pose_rotation(_elbow,_elbow_rot)
	_rig.set_bone_pose_rotation(_wrist,_wrist_rot)


func _steer(index:int,arm:Vector3,point:Vector3,limit:float,weight:float)->void:
	if minf(arm.length_squared(),point.length_squared())<.0001:return
	var q:=Quaternion(arm.normalized(),point.normalized())
	var angle:=q.get_angle()
	q=Quaternion.IDENTITY.slerp(q,weight*minf(1.,limit/maxf(.0001,angle)))
	_turn(index,q)


func _turn(index:int,q:Quaternion)->void:
	var axis:=_rig.get_bone_global_pose(index).basis.orthonormalized().get_rotation_quaternion()
	_rig.set_bone_pose_rotation(index,(_rig.get_bone_pose_rotation(index)*axis.inverse()*q*axis).normalized())


# 贴近低位目标时，手腕单独压得过深会让柄尾穿进袖口。
# 只松开这部分折角，由肘部接过转动，刀腹仍指向原先切入的位置。
func _ease_grip(chest:Vector3,elbow:Vector3,grip:Vector3)->void:
	if _pommel==Vector3.ZERO or chest.y>=1.05 or chest.z>=1.44:return
	var blade:=_rig.get_bone_global_pose(_knife)
	var back:=(elbow-grip).normalized()
	var tail:=(blade*_pommel-grip).normalized()
	var pressure:=back.dot(tail)
	if pressure<=.39:return
	var axis:=back.cross(tail)
	if axis.length_squared()<.000001:return
	var low:=(1.-smoothstep(.95,1.05,chest.y))*(1.-smoothstep(1.22,1.44,chest.z))
	var angle:=(acos(.39)-acos(clampf(pressure,-1.,1.)))*smoothstep(.39,.43,pressure)*low
	var release:=Quaternion(axis.normalized(),angle)
	var bite:=(blade*_edge-grip)*.51
	_turn(_wrist,release)
	_steer(_elbow,grip-elbow+release*bite,grip-elbow+bite,.34,1.)


# 禅杖双手握持。正横转向骑手时仅从腰背微调挥杖平面，两手和杖头一同转动，
# 不让杖刃从鞍座与骑手之间擦过。迎击和追击保留原本的落点。
func _sweep(f,offset:float)->void:
	var foe=f.u._pending_target
	if not is_instance_valid(foe) or not foe.is_cavalry or not "people" in f.stage:return
	var rider=f.stage.people.get(foe.entity_id)
	if not is_instance_valid(rider) or not rider.visible or not rider.body or not rider.body.rig:return
	var rig:Skeleton3D=rider.body.rig
	var toward:Vector3=(rider.position-f.position).slide(Vector3.UP).normalized()
	var forward:=rig.global_basis.z.normalized()
	var across:=1.-smoothstep(.04,.38,absf(toward.dot(forward)))
	if across<=.0:return
	# 人物与坐骑分批刷新，读到的膝关节可能还未贴上马镫。
	# 鞍侧大腿的中段位于马身中心前约六厘米，横扫只取其水平方向。
	var pivot:=_rig.get_bone_global_pose(_spine).origin
	var mark:=_rig.to_local(rider.position+forward*.061)
	var action:=smoothstep(-.197,-.016,offset)*(1.-smoothstep(.023,.196,offset))
	if action<=.0:return
	_back_rot=_rig.get_bone_pose_rotation(_spine)
	_applied=true
	# 原动作命中时自脊柱朝本地 +Z 挥出。以出手轴为准，避免追逐摆动中的杖头。
	_steer(_spine,Vector3.BACK,(mark-pivot).slide(Vector3.UP),.064,across*action)


func apply(f,progress:float,contact:float,target_local:Vector3)->void:
	if _applied:restore()
	var offset:=progress-contact
	if absf(offset)>.235 or f.body.rig!=_rig:return
	if _spine>=0:
		_sweep(f,offset)
		return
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
	if span<.001:return
	# 贴身或目标压低时，切入前和收刀后不再追着身后的目标反拧前臂。
	# 只收短瞄准窗口，原动作、命中时刻和普通身位的刀路均不变。
	var close:=1.-smoothstep(.96,1.44,chest.z)*smoothstep(.77,1.05,chest.y)
	var through:=smoothstep(-.164,-.041,offset)*(1.-smoothstep(.0,.114,offset))
	drive*=lerpf(1.,through,close)
	if drive<=.0:return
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
	# 上臂穿过瞄准轴时，弯肘平面左右翻转。贴身时先把修正降到零，
	# 再经过共线点。普通距离沿用原来的外下方肘向。
	var bend:=lerpf(1.,smoothstep(.01,.18,side.length()),close)
	if side.length_squared()<.0001:side=Vector3(-.7,-.65,0.).slide(axis)
	var dist:=clampf(reach.length(),absf(a-b)+.009,a+b-.003)
	var along:=(dist*dist+a*a-b*b)/maxf(.001,2.*dist)
	var arc:=axis*along+side.normalized()*sqrt(maxf(.0,a*a-along*along))
	_upper_rot=_rig.get_bone_pose_rotation(_upper)
	_elbow_rot=_rig.get_bone_pose_rotation(_elbow)
	_wrist_rot=_rig.get_bone_pose_rotation(_wrist)
	_applied=true
	if bend>.0:_steer(_upper,upper,arc,.7,drive*bend)
	var adjusted:=_rig.get_bone_global_pose(_elbow).origin
	var live:=_rig.get_bone_global_pose(_wrist).origin.lerp(_rig.get_bone_global_pose(_knife)*_edge,fraction)
	# 落点越靠近肘或腕，朝向越不可靠。避免相邻帧把同一次挥击压向两侧。
	var fore_aim:=goal-adjusted
	_steer(_elbow,live-adjusted,fore_aim,1.07,drive*smoothstep(.0,.33,fore_aim.length()))
	# 手腕在最后一小段顺势压锋。持棍时目标若突然压低身形，
	# 仍允许肘部保留原来的斜挥弧线，避免僵直地把前臂摆到肩后。
	var grip:=_rig.get_bone_global_pose(_wrist).origin
	var at:=_rig.get_bone_global_pose(_knife)*_edge
	var hand_aim:=goal-grip
	_steer(_wrist,at-grip,hand_aim,.42,drive*drive*smoothstep(.0,.24,hand_aim.length()))
	_ease_grip(chest,adjusted,grip)
