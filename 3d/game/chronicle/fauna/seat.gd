extends RefCounted
## Human_02 saddle layer. Work from the current saddle transform and the live arm pose,
## never from the origin of the moving unit or a fixed world height.
const Cast=preload("res://chronicle/ensemble/cast.gd")
const Hands=preload("res://chronicle/terrain/porter.gd")
const Animal=preload("res://chronicle/fauna/body.gd")
const Actor=preload("res://scripts/actor.gd")
const ACTIVE:=["Idle","Walk","Run"]
# Top of the actual tread relative to Saddle. Metres, Y up, Z forward.
const TREAD:={"horse":Vector3(.474,-.625,.144),"camel":Vector3(.471,-.625,.144),
	"elephant":Vector3(.639,-.501,.161)}

static func _feet(rig:Skeleton3D,saddle:Transform3D,kind:String,sign:float,phase:float,pace:float) -> void:
	var side:=".L" if sign>.0 else ".R"
	var thigh:=rig.find_bone("Thigh"+side)
	var calf:=rig.find_bone("Calf"+side)
	var foot:=rig.find_bone("Foot"+side)
	if mini(thigh,mini(calf,foot))<0:return
	var hip:=rig.get_bone_global_pose(thigh).origin
	var a:=rig.get_bone_rest(calf).origin.length()
	var b:=rig.get_bone_rest(foot).origin.length()
	var wide:=kind=="elephant"
	var contact:Vector3=TREAD[kind]
	contact.x*=sign
	# Rotate about the ball of the boot. The upper body stays upright as the
	# horse banks, but the tread and sole share the saddle's roll and pitch.
	var pitch:=-.049+pace*.041*sin(phase-.61)
	var toe:=Quaternion(Vector3.UP,sign*.189)*Quaternion(Vector3.RIGHT,pitch)
	var scale_ratio:=rig.global_basis.y.length()/maxf(.01,saddle.basis.y.length())
	var ball:=Vector3(.0,-rig.get_bone_global_rest(foot).origin.y+.0008,.099)
	var goal:=rig.to_local(saddle*(contact-toe*ball*scale_ratio))
	var dir:=(goal-hip).normalized()
	var dist:=clampf(hip.distance_to(goal),absf(a-b)+.015,a+b-.011)
	# Turn the knee clear of the flank and leather suspension. The wide
	# elephant platform already brings both feet outward.
	var pole:=Vector3(sign*(1.082 if wide else 1.14),.02,1.)
	var normal:=(pole-dir*pole.dot(dir)).normalized()
	var along:=(a*a+dist*dist-b*b)/(2.*dist)
	var knee:=hip+along*dir+normal*sqrt(maxf(.0001,a*a-along*along))
	var ankle:=hip+dir*dist
	Hands._point(rig,thigh,knee-hip,1.)
	Hands._point(rig,calf,ankle-knee,1.)
	var home:=rig.get_bone_global_rest(foot).basis.orthonormalized().get_rotation_quaternion()
	var parent:=rig.get_bone_global_pose(calf).basis.orthonormalized().get_rotation_quaternion()
	var bank:=(rig.global_basis.orthonormalized().transposed()*saddle.basis.orthonormalized()).get_rotation_quaternion()
	rig.set_bone_pose_rotation(foot,(parent.inverse()*bank*toe*home).normalized())
	var spread:=sign*(.68 if wide else .501)
	var lift:=-.69+.049*sin(phase*2.+sign*.41)*pace
	Cast._turn(rig,"Skirt"+side,Quaternion(Vector3.RIGHT,lift)*Quaternion(Vector3.BACK,spread))
	Cast._turn(rig,"Hem"+side,Quaternion(Vector3.RIGHT,.537-.062*sin(phase+.56)*pace))

static func _guide(actor,target:Vector3,angle:float) -> float:
	var rig:Skeleton3D=actor.body.rig
	var upper:=rig.find_bone("UpperArm.L")
	var lower:=rig.find_bone("Forearm.L")
	var wrist:=rig.find_bone("Hand.L")
	var base:=rig.get_bone_global_pose(upper).origin
	var a:=rig.get_bone_rest(lower).origin.length()
	var b:=rig.get_bone_rest(wrist).origin.length()
	var reach:=Vector3(-.104,-.363+.074*sin(angle-.52),.89).normalized()
	var center:=rig.to_local(target)-reach*Hands.PALM
	var dir:=(center-base).normalized()
	var d:=clampf(center.distance_to(base),absf(a-b)+.012,a+b-.007)
	# During a strike keep the leading hand within anatomical reach. The reins
	# follow its real contact point, while the off arm and clavicle retain the clip.
	if actor.body.clip not in ACTIVE:
		target=rig.to_global(base+dir*d+reach*Hands.PALM)
	var pole:=Vector3(.58+.106*cos(angle),-.802,-.716)
	var across:=(pole-dir*dir.dot(pole)).normalized()
	var along:=(a*a+d*d-b*b)/(2.*d)
	var elbow:=base+along*dir+across*sqrt(maxf(.00001,a*a-along*along))
	Hands._point(rig,upper,elbow-base,1.)
	Hands._point(rig,lower,base+dir*d-elbow,1.)
	Hands._point(rig,wrist,reach,1.)
	Hands._point(rig,rig.find_bone("Fingers.L"),Vector3(-.932,-.237,-.116),1.)
	return palm(actor).distance_to(target)

static func sit(actor,mount:Animal,phase:float,pace:float,gait:=-1.) -> float:
	if not is_instance_valid(actor) or not is_instance_valid(actor.body):return -1.
	var rider=actor.body
	if rider.clip=="Fall":return -1.
	var saddle:=mount.joint("Saddle")
	var center:=saddle.origin
	var height:=Cast.seat_height(rider)*float(rider.scale.y)
	rider.position=actor.to_local(center)-Vector3.UP*height
	var gallop:=.0
	var swing:=Vector3.ZERO
	if mount.kind=="horse" and rider.clip in ACTIVE:
		gallop=float(mount.last_action=="Run") if gait<.0 else gait
		# Sample in skeleton space. World slope/heading are already present
		# in the tread transform and must not be counted a second time.
		if gallop>.0001:
			var socket:=mount.rig.find_bone("Saddle")
			var rest:=mount.rig.get_bone_global_rest(socket)
			var moving:=mount.rig.get_bone_global_pose(socket)
			swing=(moving.basis*rest.basis.transposed()).orthonormalized().get_euler()
			swing.y=clampf(moving.origin.y-rest.origin.y,-.064,.064)
	# Keep the identical stirrup and weapon constraints across a LOD
	# change. Only the bridle mesh is culled at a distance.
	Cast.ride(rider,phase,pace,gallop,swing,true)
	var t:=phase*TAU
	var handoff=actor.get("_handoff")
	var rig:Skeleton3D=rider.rig
	for sign in [-1.,1.]:
		_feet(rig,saddle,mount.kind,sign,t,pace)
	Cast._turn(rig,"RobeFront",Quaternion(Vector3.RIGHT,-1.26+.045*sin(t-.47)*pace))
	Cast._turn(rig,"RobeFrontEnd",Quaternion(Vector3.RIGHT,.662-.061*sin(t-1.2)*pace))
	Cast._turn(rig,"RobeBack",Quaternion(Vector3.RIGHT,.957+.039*sin(t-.69)*pace))
	Cast._turn(rig,"RobeBackEnd",Quaternion(Vector3.RIGHT,-.491-.051*sin(t-1.18)*pace))
	# Authored performances already place both arms on the held object or drum.
	# Mounted.bridle follows the actual palm, so there is no fixed rein target
	# to solve in this branch. Preserve the pose just as the far model does.
	if rider.clip not in Actor.CLIPS or rider.clip=="Hurt":
		return .0
	# Support the shoulders before bending the elbows. The lead wrist follows the
	# nodding head by a small amount. The outer hand lags the shoulder in a gallop.
	var forward:=mount.global_basis.z.normalized()
	var left:=mount.global_basis.x.normalized()
	var torso:=rig.global_basis.get_scale().y
	var grip:=center+(left*.102+forward*(.398+pace*.023*cos(t-.42))
			+Vector3.UP*(.361+(.012+.031*pace)*sin(2.*t-.843)))*torso
	if rider.clip not in ACTIVE:
		return _guide(actor,grip,t)
	var hand:=center+(-left*(.392+.036*sin(t-.71))
			+forward*(.274+.041*sin(t-.177)*pace)
			+Vector3.UP*(.281+(.018+.047*pace)*cos(2.*t-1.4)))*torso
	if gallop>.0001:
		var bit:=mount.joint("Guide.L").origin-center
		var rein:=left*.128+forward*(.466+.026*sin(t-.64))
		rein+=Vector3.UP*(.323+.17*clampf(bit.y,-.11,.13)-swing.y*.38)
		grip=grip.lerp(center+rein*torso,gallop)
		var weapon:=-left*(.419+.022*sin(t-.47))+forward*(.371+.043*sin(t-.54))
		weapon+=Vector3.UP*(.248+.053*sin(t-1.81)-swing.y*.27)
		hand=hand.lerp(center+weapon*torso,gallop)
	Hands.place(actor,-1.,hand,false)
	# 通用施法退出时，胸肩与右手一同追随鞍侧姿势。左手仍按本帧马头持缰。
	if handoff:handoff.finish_seat()
	return _guide(actor,grip,t)

static func palm(actor) -> Vector3:
	return Hands.bone(actor,"Hand.L")*(Vector3.UP*Hands.PALM)

static func drop(actor,mount:Animal,elapsed:float) -> void:
	if not is_instance_valid(actor) or not is_instance_valid(actor.body):return
	if actor.unseat:actor.unseat.place(actor.body,mount,elapsed)
