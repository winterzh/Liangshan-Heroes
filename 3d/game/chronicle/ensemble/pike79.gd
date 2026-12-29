extends RefCounted
## 徒步长枪普攻。保持掌心握点和原骨长，修正朝侧面出枪的姿势。
## 只消费已播放的骨骼与目标点，不查询射程，也不参与伤害结算。
const Motion = preload("res://chronicle/ensemble/motion74.gd")
const Plume = preload("res://chronicle/ensemble/plume77.gd")
const REAR := Vector3(-.367,.845,.148)
const FRONT := Vector3(.336,.854,.141)
# 从 Human_02 的 Ritual 蒙皮顶点沿枪轴投影，均在绑定姿态的米制坐标中。
const TIP := 1.469
# 以林冲手指握住前杆的姿态为基准，去掉枪身偏航和俯仰，保留掌心绕杆的转角。
const GUIDE := Basis(Vector3(.22017849,-.88996719,-.39934896),
	Vector3(.95539649,.27935494,-.09580341),Vector3(.19682189,-.36044263,.91177956))


class Arm:
	var upper:int
	var fore:int
	var palm:int
	var shoulder:int
	var side:float
	var root:Vector3
	var hinge:Vector3
	var wrist:Vector3
	var parent_pose:Basis
	var upper_pose:Basis
	var fore_pose:Basis
	var hand_pose:Basis
	var hand_rest:Basis
	var socket:Vector3
	var u_len:float
	var v_len:float
	var a:Quaternion
	var b:Quaternion
	var c:Quaternion

	func link(rig:Skeleton3D, suffix:String) -> bool:
		upper = rig.find_bone("UpperArm"+suffix)
		fore = rig.find_bone("Forearm"+suffix)
		palm = rig.find_bone("Hand"+suffix)
		if upper < 0 or fore < 0 or palm < 0:return false
		shoulder = rig.get_bone_parent(upper)
		if shoulder < 0 or rig.get_bone_parent(fore) != upper or rig.get_bone_parent(palm) != fore:
			return false
		side = 1. if suffix==".L" else -1.
		var rest := rig.get_bone_global_rest(palm)
		hand_rest = rest.basis
		socket = rest.affine_inverse() * (FRONT if side>0. else REAR)
		return true

	func read(rig:Skeleton3D) -> void:
		a = rig.get_bone_pose_rotation(upper)
		b = rig.get_bone_pose_rotation(fore)
		c = rig.get_bone_pose_rotation(palm)
		var start := rig.get_bone_global_pose(upper)
		var elbow := rig.get_bone_global_pose(fore)
		var end := rig.get_bone_global_pose(palm)
		parent_pose = rig.get_bone_global_pose(shoulder).basis.orthonormalized()
		root = start.origin
		hinge = elbow.origin
		wrist = end.origin
		upper_pose = start.basis.orthonormalized()
		fore_pose = elbow.basis.orthonormalized()
		hand_pose = end.basis.orthonormalized()
		u_len = root.distance_to(hinge)
		v_len = hinge.distance_to(wrist)

	func undo(rig:Skeleton3D) -> void:
		rig.set_bone_pose_rotation(upper,a)
		rig.set_bone_pose_rotation(fore,b)
		rig.set_bone_pose_rotation(palm,c)

	func station(base:Vector3, axis:Vector3) -> float:
		# 求可及球与枪杆的交点。支撑手沿杆滑动，肘关节仍留弯曲余量。
		var ray := base-root
		var reach := u_len+v_len-.011
		var along := ray.dot(axis)
		return sqrt(maxf(.0,reach*reach-ray.length_squared()+along*along))-along

	func place(rig:Skeleton3D, target:Vector3, desired:Basis, weight:float, tuck := false) -> void:
		var ray := target-root
		var distance := clampf(ray.length(),absf(u_len-v_len)+.009,u_len+v_len-.003)
		var direction := ray.normalized()
		if direction.is_zero_approx():direction = (wrist-root).normalized()
		# 肘关节在肩腕连线的垂直平面上绕转。保留原动作弯肘方向，发力时肘尖略沉。
		var along := (u_len*u_len-v_len*v_len+distance*distance)/(2.*distance)
		var bend := sqrt(maxf(.0,u_len*u_len-along*along))
		var normal := (hinge-root).slide(direction)
		# 后手收枪时肩腕线正好顺着旧大臂方向，直接投影会使肘尖在两帧间翻面。
		# 因此前肘下沉，后肘向体外张开，肘部的参照方向始终错开肩腕线。
		var outside := Vector3(.12,-.146,-.03) if side>0. else Vector3(-.32,-.065,-.12)
		# 第二手的后腕从杆内侧送出。肘尖沉向腰侧，避免枪尾扫过小臂。
		if tuck:outside = Vector3(-.153,-.32,-.111)
		outside = outside.slide(direction)
		normal = normal.lerp(outside,(.58 if side>0. else .92)*weight)
		if normal.length_squared()<.000001:normal = outside
		var elbow := root+direction*along+normal.normalized()*bend
		var end := root+direction*distance
		var first := Basis(Quaternion((hinge-root).normalized(),(elbow-root).normalized()))*upper_pose
		var second := Basis(Quaternion((wrist-hinge).normalized(),(end-elbow).normalized()))*fore_pose
		rig.set_bone_pose_rotation(upper,(parent_pose.transposed()*first).get_rotation_quaternion())
		rig.set_bone_pose_rotation(fore,(first.transposed()*second).get_rotation_quaternion())
		rig.set_bone_pose_rotation(palm,(second.transposed()*desired).get_rotation_quaternion())


var _rig:Skeleton3D
var _held:int
var _inverse:Transform3D
var _original:Transform3D
var _lead := Arm.new()
var _rear := Arm.new()
var _solo := false
var _normal_solo:=false
var _oar := false
var _pike := false
var _second_pike := false
var _applied := false


static func bind(figure):
	if not is_instance_valid(figure.body):return null
	var role:String = figure.body.key.get_file().trim_suffix("_field").trim_suffix("_far")
	if role=="linchong":role = "lin_chong"
	var group:Array = Motion.GROUPS.get(Motion.leader(role),[])
	if group.is_empty() or group[0] not in ["lin_chong","lu_junyi","lance","hook","oar"]:return null
	var rig:Skeleton3D = figure.body.rig
	if not is_instance_valid(rig):return null
	var result = new()
	result._held = rig.find_bone(&"Ritual")
	if result._held<0 or not result._rear.link(rig,".R") or not result._lead.link(rig,".L"):
		return null
	if rig.get_bone_parent(result._held)!=result._rear.palm:return null
	result._rig = rig
	# 徐宁、解宝等人原来的单臂提枪动作留给右手，另一臂维持原来的平衡姿势。
	result._solo = group[0] in ["hook","lance","oar"] and not figure.body.clip_lengths.has("BasicStrike")
	result._oar=group[0]=="oar" and figure.body.contact155>.0
	result._pike=group[0]!="oar"
	if result._oar:result._solo=false
	result._normal_solo=result._solo
	result._inverse = rig.get_bone_global_rest(result._held).affine_inverse()
	return result


func guided_return(clip:String) -> bool:
	return _oar and _applied and clip!="Attack2"

func restore() -> void:
	if not _applied:return
	_applied = false
	if not is_instance_valid(_rig):return
	_rig.set_bone_pose(_held,_original)
	if not _solo:
		_rear.undo(_rig)
		_lead.undo(_rig)


func _slide(grip:Vector3, line:Vector3, turn:Basis, sight:Vector3, drive:float, weight:float, front := .0) -> void:
	# 杆长与刃长固定。敌手贴近时让整根枪从掌心向后抽，枪尖停在胸骨前约六厘米。
	# 提前收杆，最后一段再送出去，避免在伤害帧前枪头已经整支穿过身体。
	# 缨结在握点前 1.094 m。退杆到底也须保留一手掌宽，防止手滑到枪刃上。
	var free := (sight-grip).dot(line)-.065-(1.-drive)*.459
	# 双手枪尾还有 93.1 cm 实杆。长距离或坡上、坡下的最后一刺可顺轴送杆，
	# 后手最多放出 12 cm 的余量，既不伸长手臂，也不让前手离开杆身。
	# The oarsman grips nearer the centre of the long shaft. He can
	# feed more handle through both hands without extending either arm.
	var feed := .0 if _solo else (.305 if _oar else .12)*drive
	# 后手贴腰时，抬枪刺向坡上目标可多送出一掌，枪尾仍有六十多厘米。
	if _second_pike:feed = .269*drive
	var draw := clampf(TIP-free,-feed,maxf(.0,.996-maxf(.0,front)))*weight
	var held := _rig.get_bone_global_pose(_held)
	held.origin = grip+turn*(held.origin-grip)-line*draw
	held.basis = turn*held.basis
	_rig.set_bone_pose(_held,_rig.get_bone_global_pose(_rear.palm).affine_inverse()*held)
	_applied = true


func apply(figure, progress:float, contact:float, target_local:Vector3) -> void:
	if _applied:restore()
	if not is_instance_valid(_rig) or figure.body.rig!=_rig:return
	if figure.body.clip not in ["Attack","BasicStrike","Attack2"]:return
	_solo=_normal_solo and figure.body.clip!="Attack2"
	_second_pike=_pike and figure.body.clip=="Attack2"
	var offset := progress-contact
	var weight := smoothstep(-.392,-.155,offset)*(1.-smoothstep(.134,.368,offset))
	if _oar and figure.body.clip=="Attack2":
		# Keep the overhand wind-up, then feed the shaft into the same chest contact.
		weight=smoothstep(-.274,-.012,offset)*(1.-smoothstep(.009,.221,offset))
	elif _second_pike:
		# 只接管刺入的一段，保留高架、低挑和钩回各自的起收势。
		weight=smoothstep(-.239,-.043,offset)*(1.-smoothstep(.022,.177,offset))
	# 松开瞄准后手臂开始回收，枪杆须继续沿掌心后抽。同步松开两者
	# 会让原来的长枪姿势把枪尖又送出去一次，贴身攻击尤其明显。
	var slide_weight := weight
	if _second_pike and offset>.0:slide_weight = 1.-smoothstep(.151,.436,offset)
	if slide_weight<=.0001:return
	var target := _rig.to_local(figure.body.to_global(target_local))
	if not target.is_finite():return
	var shaft := _rig.get_bone_global_pose(_held)*_inverse
	if shaft.basis.z.length_squared()<.1:return
	var grip := shaft*REAR
	var axis := (shaft.basis*Plume.AXIS).normalized()
	_original = _rig.get_bone_pose(_held)
	var drive := smoothstep(-.141,.002,offset)*(1.-smoothstep(.016,.211,offset))
	var sight := Vector3(clampf(target.x,-.64,.64),clampf(target.y,.69,1.58),maxf(.947,target.z))
	if _solo:
		# 单手勾刺的出拳原封保留。若对手已贴到掌边，转向肋部斜掠，
		# 避免整段刃身直穿背甲，或把红缨连同枪头一起抽到掌心里。
		var close := 1.-smoothstep(.275,.576,grip.distance_to(sight))
		sight += Vector3(.136,-.114,-.059)*close
		sight.z = maxf(sight.z,grip.z+.048)
		var aim := (sight-grip).normalized()
		if aim.is_zero_approx():return
		var steering := Basis(Quaternion.IDENTITY.slerp(Quaternion(axis,aim),weight))
		_slide(grip,steering*axis,steering,sight,drive,weight)
		return
	# 坡差会改变枪尖的俯仰。两只手本身的高度仍按肩高与臂长约束。
	sight.y = clampf(target.y,.60,1.875)
	_rear.read(_rig)
	_lead.read(_rig)
	# 前冲来自上臂与肘部。保留原动作的收肩、换步和背脊运动。
	var forward := clampf(target.z-TIP-.054,.286,.519)
	var rise := lerpf(_lead.root.y-.178,clampf(target.y,.97,1.265),.32)
	var advance := maxf(_rear.root.z+.065,lerpf(.186,forward,drive))
	var anchor := Vector3(lerpf(-.281,-.212,drive),rise,advance)
	if _second_pike:anchor.x = lerpf(-.369,-.343,drive)
	# 极近或大高差时，优先保持腕肘自然。限制只作用于姿态，攻击事件照常进行。
	var line := (sight-anchor).normalized()
	var support := Basis(Quaternion(Vector3.BACK,line))*GUIDE*_lead.hand_rest
	var span := _lead.station(anchor-support*_lead.socket,line)
	if span<.162:
		anchor -= line*minf(.194,.162-span)
		span = _lead.station(anchor-support*_lead.socket,line)
	span = clampf(span,.138,lerpf(.16,lerpf(.363,.239,drive),smoothstep(1.08,1.45,sight.z)))
	var turn := Quaternion(axis,line)
	var turning := Basis(Quaternion.IDENTITY.slerp(turn,weight))
	var planted := grip.lerp(anchor,weight)
	var lever := turning*(_rear.wrist-grip)
	var wrist_turn := Basis.IDENTITY
	if _second_pike:
		# 保持掌心不动，将手腕往枪轴外舒展，给袖口留出间隙。
		# 枪是右掌的子骨，放回枪身时须抵消这部分偏转。
		var bend := lever.cross(lever.slide(turning*axis))
		if bend.length_squared()>.00000001:
			var open := slide_weight*(2.-slide_weight)
			wrist_turn = Basis(bend.normalized(),.42*open)
	var right := wrist_turn*turning*_rear.hand_pose
	_rear.place(_rig,planted+wrist_turn*lever,right,weight,_second_pike)
	# Ritual 是右掌子骨，使用解算后的实杆位置，左手永远跟随握杆的那只手。
	var actual := _rig.get_bone_global_pose(_held)*_inverse
	var live := actual*REAR
	var correct := wrist_turn.transposed()
	var direction := (correct*(actual.basis*Plume.AXIS)).normalized()
	var left := _lead.hand_pose.slerp(support.orthonormalized(),weight)
	var old := _lead.wrist+_lead.hand_pose*_lead.socket-grip
	var station := lerpf(old.dot(axis),span,weight)
	var landing := live+direction*station+old.slide(axis)*(1.-weight)-left*_lead.socket
	_lead.place(_rig,landing,left,weight)
	_slide(live,direction,correct,sight,drive,slide_weight,station)
