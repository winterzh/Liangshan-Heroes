extends RefCounted
## 公孙胜。掌心的姿态随角色原片段采样，四指逐节弯曲，拇指单独做对掌。
## The same controller follows gallery time, field time, direct seeks and LOD transfers.
const DIGITS:=["Index","Middle","Ring","Little","Thumb"]
const SOFT:=[Vector3(11,19,9),Vector3(17,27,11),Vector3(23,32,14),Vector3(30,37,17)]
const STRAIGHT:=[Vector3(1,4,3),Vector3(2,5,3),Vector3(6,11,5),Vector3(12,16,8)]
const SEAL:=[Vector3(3,5,3),Vector3(4,5,3),Vector3(66,87,46),Vector3(71,88,50)]
const HANDLE:=[Vector3(5.5,49,46),Vector3(8,65.8,44),Vector3(7,64,40),Vector3(4.5,44,39)]
const FIST:=[Vector3(57,80,43),Vector3(62,84,49),Vector3(67,85,48),Vector3(69,87,48)]
const SPLAY:=[2.6,.55,-.75,-3.6]
# Original sword centre and axis in the GLB. The handle is angled across
# the knuckles, with its thicker grip seated behind the metacarpals.
const PIVOT:=Vector3(-.369,.847,.157)
const SEAT:=Vector3(-.3546,.8486,.149)
const AXIS:=Vector3(.0,-.16,1.)
var rig:Skeleton3D
var bones:=PackedInt32Array()
var base:Array[Quaternion]=[]
var prior:Array[Quaternion]=[]
var actual:Array[Quaternion]=[]
var fade:=.0
# The hand seals are an extra rotation after native pose sampling. Preserve
# this small offset as well as the individual joints across interruptions.
var _entered_roll:=Vector2.ZERO
var _shown_roll:=Vector2.ZERO
var wrist:int
var support:int
var support_axis:Vector3
var source_support:Quaternion
var braced:=false
var item:int
var bind:Transform3D
var prop:Transform3D
var source_wrist:Transform3D
var source_prop:Transform3D
var changed:=false

func attach(skeleton:Skeleton3D)->void:
	rig=skeleton
	wrist=rig.find_bone("Hand.R")
	support=rig.find_bone("Hand.L")
	support_axis=rig.get_bone_global_rest(support).basis.inverse()*Vector3.FORWARD
	support_axis=support_axis.normalized()
	item=rig.find_bone("Ritual")
	bind=rig.get_bone_global_rest(wrist).orthonormalized()
	prop=rig.get_bone_global_rest(item).orthonormalized()
	for suffix in [".R",".L"]:
		for part in DIGITS:
			for segment in range(1,4):
				var id:=rig.find_bone("Digit%s%d%s"%[part,segment,suffix])
				assert(id>=0)
				bones.append(id)
				var q:=rig.get_bone_rest(id).basis.orthonormalized().get_rotation_quaternion()
				base.append(q)
				actual.append(q)
				prior.append(q)

func restore()->void:
	# No procedural rotation may be accumulated by an interrupted clip.
	if braced:
		rig.set_bone_pose_rotation(support,source_support)
		braced=false
	if changed:
		rig.set_bone_pose(wrist,source_wrist)
		rig.set_bone_pose(item,source_prop)
		changed=false

func transition(seconds:float)->void:
	fade=seconds
	if fade>.0:
		prior.assign(actual)
		_entered_roll=_shown_roll

func inherit(other)->void:
	fade=other.fade
	prior.assign(other.prior)
	_entered_roll=other._entered_roll
	_shown_roll=other._shown_roll

func _sword()->float:
	var grip:=rig.get_bone_pose(item)
	var raw:=bind*grip*prop.affine_inverse()
	var scale:=raw.basis.z.length()
	if scale<.001:return .0
	source_wrist=rig.get_bone_pose(wrist)
	source_prop=grip
	changed=true
	var turn:=Quaternion(AXIS.normalized(),raw.basis.z.normalized())
	# A small part of the authored blade swing comes from the wrist. Keep
	# that motion while the knuckles and handle rotate as one solid piece.
	var follow:=Quaternion.IDENTITY.slerp(turn,.82*smoothstep(.03,.8,scale))
	var pivot:=Transform3D(Basis(follow),bind.origin)
	rig.set_bone_pose(wrist,source_wrist*bind.affine_inverse()*pivot*Transform3D(bind.basis,Vector3.ZERO))
	var seated:=Transform3D(Basis(turn.inverse())*raw.basis,Vector3.ZERO)
	seated.origin=SEAT-seated.basis*PIVOT
	rig.set_bone_pose(item,bind.affine_inverse()*seated*prop)
	return smoothstep(.015,.68,scale)

func _joint(i:int,k:float,bend:float,fan:=.0,roll:=.0)->void:
	var mirror:=1. if i<15 else -1.
	var q:=Quaternion(Vector3.UP,deg_to_rad(roll*mirror))*Quaternion(Vector3.RIGHT,deg_to_rad(fan*mirror))*Quaternion(Vector3.BACK,deg_to_rad(bend))
	q=base[i]*q
	if k<1.:q=prior[i].slerp(q,k)
	actual[i]=q
	rig.set_bone_pose_rotation(bones[i],q)

static func _beat(u:float,a:float,b:float,c:float,d:float)->float:
	return smoothstep(a,b,u)*(1.-smoothstep(c,d,u))

func sample(actor)->void:
	restore()
	var k:=smoothstep(.0,1.,1.-actor.blending/fade) if fade>.0 and actor.blending>0. else 1.
	var u:=clampf(actor.elapsed/maxf(.01,actor.duration),.0,1.)
	var clip:String=actor.clip
	var idle:=clip=="Rest" or (clip=="Idle" and actor.presence!=null)
	var sword:=_sword()
	var reach:=_beat(u,.06,.31,.58,.93)
	var lock:=_beat(u,.086,.265,.662,.849) if idle else .0
	# Roll the wrist to present the joined fingers. The supporting palm
	# skirts the brass guard instead of pushing three tips through it.
	var brace:=_beat(u,.117,.199,.259,.331) if clip=="Cast" else .0
	_shown_roll=_entered_roll.lerp(Vector2(.0 if changed else lock,brace),k)
	if _shown_roll.x>.00001:
		if not changed:
			source_wrist=rig.get_bone_pose(wrist)
			source_prop=rig.get_bone_pose(item)
			changed=true
		rig.set_bone_pose_rotation(wrist,rig.get_bone_pose_rotation(wrist)*Quaternion(Vector3.UP,deg_to_rad(35.)*_shown_roll.x))
	if _shown_roll.y>.00001:
		source_support=rig.get_bone_pose_rotation(support)
		braced=true
		rig.set_bone_pose_rotation(support,source_support*Quaternion(support_axis,deg_to_rad(25.)*_shown_roll.y))
	var fast:=clip=="Run"
	for side in 2:
		var off:int=15*side
		var right:=side==0
		var take:=sword if right else .0
		var seal:=lock if right else .0
		var spread:=.0
		var fist:=.0
		var flow:=sin(u*TAU*(2. if idle else 1.)+side*1.5)
		if idle:
			if not right:spread=.73*lock
		elif clip in ["Walk","Run"]:
			fist=(.39 if fast else .12)+flow*.052
		elif clip in ["Hurt","Fall"]:
			fist=.34*reach
			spread=.47*smoothstep(.43,.94,u)
		elif clip in ["Cast","DragonSeal","Cloudburst","FrostWall"]:
			if right:
				# Close before the sword appears. Uncurl in the recovery.
				if clip=="Cast":take=maxf(take,_beat(u,.031,.145,.876,.997))
				else:take=maxf(take,_beat(u,.025,.178,.786,.985))
			elif clip in ["DragonSeal","Cast"]:
				seal=_beat(u,.183,.352,.77,.96)
			else:spread=.96*reach
		elif clip=="BeastCall":
			seal=reach if right else .0
			spread=.9*reach if not right else .0
		elif clip in ["BasicStrike","Attack"]:
			spread=reach if not right else .0
			seal=reach if right else .0
		for i in 4:
			var hinge:=off+3*i
			var rest:Vector3=SOFT[i]
			var lag:=sin(u*TAU*(2. if idle else 1.)+.26*i+side*1.5)
			rest+=Vector3(2.8,3.7,1.8)*lag
			if not right:rest+=Vector3(2.,1.,1.)
			var c:Vector3=rest.lerp(FIST[i],fist).lerp(STRAIGHT[i],spread)
			# Ring and little fingers fold before the two pointing fingers straighten.
			var link:=smoothstep(.17,1.,seal) if i<2 else smoothstep(.0,.88,seal)
			c=c.lerp(SEAL[i],link).lerp(HANDLE[i],take)
			var fan:float=SPLAY[i]*(1.+spread*1.61)*(1.-fist)
			if idle and not right:fan=lerpf(fan,SPLAY[i]*.52,lock)
			fan=lerpf(fan,[.21,.1,-.58,-1.15][i],seal)*(1.-take)
			_joint(hinge,k,c.x,fan)
			_joint(hinge+1,k,c.y)
			_joint(hinge+2,k,c.z)
		var oppose:=maxf(seal,fist)
		var z:=Vector3(9.+flow*2.,3.,5.).lerp(Vector3(-2.,2.,3.),spread)
		var x:=Vector3(-5.,-6.,-10.).lerp(Vector3(9.,1.,-7.),spread)
		z=z.lerp(Vector3(15.,-.5,1.),oppose).lerp(Vector3(17.,0.,-10.),take)
		x=x.lerp(Vector3(-37.,-21.,-16.),smoothstep(.21,1.,oppose)).lerp(Vector3(-11.,-24.,-29.),take)
		_joint(off+12,k,z.x,x.x)
		_joint(off+13,k,z.y,x.y)
		_joint(off+14,k,z.z,x.z)
