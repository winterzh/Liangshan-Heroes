extends RefCounted
## Human_02's rest directions are part of the skin. All planning here is in
## model metres (+Z forward, +X actor's left). No bone length or scale changes.
const UP:=Vector3.UP
const FORWARD:=Vector3.BACK
const RIGHT:=Vector3.RIGHT
const ID:=Basis.IDENTITY
const SIDES:=[-1.,1.]
const GRIP_R:=Vector3(-.37,.85,.142)
const GRIP_L:=Vector3(.37,.85,.142)
var rig:Skeleton3D
var bind:Dictionary={}
var names:Array[String]=[]
var parents:Array[String]=[]
var pose:Dictionary={}
# Keep authored local components. Decomposing last frame's Transform3D on
# each restore slowly inflates unkeyed joints during a long gallery visit.
var positions:=PackedVector3Array()
var rotations:Array[Quaternion]=[]
var sizes:=PackedVector3Array()
var posed:=false
var left_hand:=Vector3.ZERO
var right_hand:=Vector3.ZERO
var left_elbow:=Vector3.ZERO
var right_elbow:=Vector3.ZERO
var reach_error:=.0
var heel_error:=.0
var soothed:=.0
var phase:=.0
var breath:=.0
var sway:=.0
var response:=.0

func setup(skeleton:Skeleton3D) -> bool:
	rig=skeleton
	for i in rig.get_bone_count():
		var name:=String(rig.get_bone_name(i))
		names.append(name)
		var parent:=rig.get_bone_parent(i)
		parents.append(String(rig.get_bone_name(parent)) if parent>=0 else "")
		bind[name]=rig.get_bone_global_rest(i).orthonormalized()
	positions.resize(names.size())
	rotations.resize(names.size())
	sizes.resize(names.size())
	var articulated:=names.size()==70 and bind.has("DigitIndex1.R") and bind.has("DigitThumb3.L")
	return (names.size()==40 or articulated) and bind.has("Sleeve.R") and bind.has("Ritual")

func restore() -> void:
	if not posed or not is_instance_valid(rig):return
	for i in names.size():
		rig.set_bone_pose_position(i,positions[i])
		rig.set_bone_pose_rotation(i,rotations[i])
		rig.set_bone_pose_scale(i,sizes[i])
	posed=false

func commit(weight:=1.) -> void:
	# Skin matrices map rest-space positions directly. Resolve in parent
	# order, with unkeyed bones carried rigidly by their nearest posed parent.
	for i in names.size():
		var name:=names[i]
		var parent:=parents[i]
		var parent_skin:Transform3D=pose[parent] if parent!="" else Transform3D.IDENTITY
		if not pose.has(name):pose[name]=parent_skin
		var world:Transform3D=pose[name]*bind[name]
		var local:Transform3D=world if parent=="" else (parent_skin*bind[parent]).affine_inverse()*world
		positions[i]=rig.get_bone_pose_position(i)
		rotations[i]=rig.get_bone_pose_rotation(i)
		sizes[i]=rig.get_bone_pose_scale(i)
		rig.set_bone_pose(i,local if weight>=1. else rig.get_bone_pose(i).interpolate_with(local,weight))
	posed=true

static func turn(x:float,y:float,z:float) -> Basis:
	return Basis.from_euler(Vector3(x,y,z)*(PI/180.))

static func align(a:Vector3,b:Vector3) -> Basis:
	return Basis(Quaternion(a.normalized(),b.normalized()))

static func frame(axis:Vector3,side:Vector3) -> Basis:
	var y:=axis.normalized()
	var z:=side.cross(y).normalized()
	return Basis(y.cross(z),y,z)

static func orient(src:Vector3,dest:Vector3,src_side:=RIGHT,dest_side:=RIGHT) -> Basis:
	return frame(dest,dest_side)*frame(src,src_side).transposed()

func post(name:String,target:Basis,at:Vector3) -> void:
	var base:Transform3D=bind[name]
	pose[name]=Transform3D(target,at-target*base.origin)

func pivot(name:String,parent:String,relative:Basis,slide:=Vector3.ZERO) -> void:
	var base:Transform3D=bind[name]
	var axes:Transform3D=pose[parent]
	post(name,axes.basis*relative,axes*base.origin+slide)

func prop(name:String,anchor:Vector3,where:Vector3,attitude:Basis,k:=1.) -> void:
	var rotation:=attitude.scaled(Vector3.ONE*k)
	pose[name]=Transform3D(rotation,where-rotation*anchor)

func anchor(joint:String,marker:Vector3) -> Vector3:
	return pose[joint]*marker

func joint(name:String) -> Vector3:
	return pose[name]*bind[name].origin

func begin(t:float,phase_offset:float) -> void:
	restore()
	pose.clear()
	reach_error=.0
	heel_error=.0
	phase=t*TAU
	sway=sin(phase+phase_offset)
	breath=sin(phase*2.+phase_offset*.45)
	response=sin(phase*2.+phase_offset*.45-.71)
	soothed=sin(phase+phase_offset-.49)
	pose["Root"]=Transform3D.IDENTITY

func stance(bias:float,dip:float,lean:float,twist:float,nod:float,look:float,tilt:=.0,stance_width:=.0,shift:=.0,guard_depth:=.0) -> void:
	# Shift the weight between fixed feet. The pelvis leads, the neck then
	# gathers the turn. Neck/head rotations use degrees in the neutral frame.
	var slide:=Vector3(bias+.006*sway,-.006-dip+.0016*breath,shift+.003*response)
	pivot("Hips","Root",turn(.0,twist*.15,-bias*18.),slide)
	pivot("Spine","Hips",turn(lean*.55,twist*.37,tilt*.356+bias*26.))
	pivot("Chest","Spine",turn(lean*.45-.91*breath,twist*.48+.86*sway,tilt*.426+bias*18.),UP*.0032*breath)
	pivot("Neck","Chest",turn(nod*.305,look*.328,tilt*.098))
	pivot("Head","Neck",turn(nod*.695+.57*response,look*.672+1.58*soothed,tilt*.408-.72*sway))
	pivot("Beard","Head",turn(-1.12*response,.51*sway,1.4*soothed))
	pivot("Hair","Head",turn(2.6*response,.86*sway,.86*soothed))
	pivot("HairEnd","Hair",turn(3.5*sin(phase*2.-.4),2.*soothed,1.11*sway))
	pivot("Knot","Hips",turn(1.8*response,3.6*soothed,-1.52*sway))
	pivot("RobeFront","Hips",turn(-3.24-dip*64.-.92*soothed,1.4*sway,bias*28.))
	pivot("RobeFrontEnd","RobeFront",turn(2.96+1.291*response,-1.5*soothed,.67*sway))
	pivot("RobeBack","Hips",turn(2.06+1.6*response,1.11*sway,bias*34.))
	pivot("RobeBackEnd","RobeBack",turn(-1.24+1.4*soothed,1.3*response,.76*sway))
	for side:float in SIDES:
		var suffix:=".L" if side>0. else ".R"
		var thigh:="Thigh"+suffix
		var shin:="Calf"+suffix
		var foot:="Foot"+suffix
		# 拳架以前后步接住重心。前掌指向对手，后足略外开，脚跟固定。
		var offset:=Vector3(side*stance_width,.0005,side*(stance_width*.526+guard_depth))
		var target:Vector3=bind[foot].origin+offset
		var axis:Vector3=pose.Hips*bind[thigh].origin
		var a:Vector3=bind[shin].origin-bind[thigh].origin
		var b:Vector3=bind[foot].origin-bind[shin].origin
		var direction:=(target-axis).normalized()
		var span:=minf(axis.distance_to(target),a.length()+b.length()-.00015)
		var knee:=hinge(axis,direction,span,a.length(),b.length(),Vector3(side*.257,-.04,1.))
		var ankle:=axis+direction*span
		post(thigh,align(a,knee-axis),axis)
		post(shin,align(b,ankle-knee),knee)
		var pivot_angle:=side*(8.+stance_width*60.)-95.*guard_depth
		post(foot,turn(.0,pivot_angle,.0),ankle)
		heel_error=maxf(heel_error,ankle.distance_to(target))
		pivot("Skirt"+suffix,"Hips",turn(-2.6-dip*37.,1.3*soothed,side*(2.12+stance_width*46.)+bias*47.))
		pivot("Hem"+suffix,"Skirt"+suffix,turn(1.37*soothed,.84*side*sway,1.1*side))
		shoulder(side,.0,.0)

func shoulder(side:float,lift:float,reach:float) -> void:
	var name:="Clavicle.L" if side>0. else "Clavicle.R"
	pivot(name,"Chest",turn(0.,-side*(reach+1.28*response),side*(lift+1.16*breath)))

static func hinge(base:Vector3,direction:Vector3,d:float,a:float,b:float,pole:Vector3) -> Vector3:
	var along:=(a*a+d*d-b*b)/(2.*d)
	var spread:=pole-direction*pole.dot(direction)
	if spread.length_squared()<.0001:spread=direction.cross(RIGHT)
	return base+direction*along+spread.normalized()*sqrt(maxf(.0,a*a-along*along))

func arm(side:float,goal:Vector3,curl:float,roll:=.0,bend:=.0,pole:=Vector3.ZERO,
		fixed:=Basis(),marker:=Vector3.ZERO) -> Vector3:
	var suffix:=".L" if side>0. else ".R"
	var clav:="Clavicle"+suffix
	var upper:="UpperArm"+suffix
	var lower:="Forearm"+suffix
	var hand:="Hand"+suffix
	var shoulder_at:Vector3=pose[clav]*bind[upper].origin
	var humerus:Vector3=bind[lower].origin-bind[upper].origin
	var forearm:Vector3=bind[hand].origin-bind[lower].origin
	if marker==Vector3.ZERO:marker=GRIP_L if side>0. else GRIP_R
	var knuckles:Vector3=marker-bind[hand].origin
	var locked:=fixed!=ID
	# With a locked bow/haft the wrist target is already known. For a free
	# hand, fold the palm length into the second link using the wrist angle.
	var wrist_angle:=deg_to_rad(bend)
	var a:=humerus.length()
	var b:=forearm.length()
	var c:=knuckles.length()
	var link:=b if locked else sqrt(b*b+c*c+2.*b*c*cos(wrist_angle))
	var to:Vector3=goal-fixed*knuckles if locked else goal
	var axis:=(to-shoulder_at).normalized()
	var length:=clampf(to.distance_to(shoulder_at),absf(a-link)+.043,a+link-.003)
	if pole==Vector3.ZERO:
		pole=Vector3(.722*side,-.947,-.631)
	var elbow:=hinge(shoulder_at,axis,length,a,link,pole)
	var ray:=(shoulder_at+axis*length-elbow).normalized()
	var elbow_dir:=(elbow-shoulder_at).normalized()
	var lateral:=Vector3(side,.0,.0)
	# Keep the bend axis perpendicular through side extensions. A hard
	# X/Z switch introduces both a grip error and a one-frame wrist snap.
	var reference:=RIGHT.lerp(FORWARD*side,smoothstep(.65,.95,absf(ray.x)))
	var hinge_axis:=(reference-ray*reference.dot(ray)).normalized()
	var correction:=.0 if locked else atan2(c*sin(wrist_angle),b+c*cos(wrist_angle))
	var lower_dir:=ray.rotated(hinge_axis,-correction)
	var wrist:=elbow+lower_dir*b
	var finger_axis:=ray.rotated(hinge_axis,wrist_angle-correction)
	var wrist_twist:=Basis(finger_axis,deg_to_rad(roll))
	var grip:=fixed if locked else wrist_twist*orient(knuckles,finger_axis,lateral,lateral+FORWARD*.29)
	var lower_twist:=Basis(lower_dir,deg_to_rad(roll*.41))
	post(upper,align(humerus,elbow_dir),shoulder_at)
	# When the forearm turns upright its rest direction is nearly reversed.
	# Preserve the elbow plane there instead of choosing a shortest-axis roll.
	post(lower,lower_twist*orient(forearm,lower_dir,lateral,lateral+FORWARD*.29),elbow)
	post(hand,grip,wrist)
	var point:=wrist+grip*knuckles
	reach_error=maxf(reach_error,point.distance_to(goal))
	if side>0.:
		left_hand=point
		left_elbow=elbow
	else:
		right_hand=point
		right_elbow=elbow
	fingers(side,curl)
	# Hang the undersleeve under gravity. The fabric lags the forearm turn.
	var sleeve:="Sleeve"+suffix
	var attached:Transform3D=pose[lower]
	var drape:=Vector3(.045*side,-.29,-.194)
	var hanging:=Vector3(side*.045+.014*soothed,-.343,-.071-.039*response)
	var sleeve_q:=align(attached.basis*drape,hanging)
	var settle:=ID.slerp(sleeve_q,.66)
	post(sleeve,settle*attached.basis,attached*bind[sleeve].origin+Vector3(.004*side,-.004,.008*soothed))
	return point

func fingers(side:float,curl:float,thumb:=.0) -> void:
	var suffix:=".L" if side>0. else ".R"
	pivot("Fingers"+suffix,"Hand"+suffix,turn(1.74*response,.0,-side*curl))
	pivot("Thumb"+suffix,"Hand"+suffix,turn(4.+curl*.074,-side*(curl*.115+thumb),-side*(curl*.049+thumb*.52)))
