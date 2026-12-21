extends SkeletonModifier3D
## Two supporting legs on the visible terrain. Sample the projected soles,
## then bend the original anatomical chains without lengthening either bone.
## The actor's clock, gameplay transform and attachment poses stay independent.

class Leg:
	var thigh:int
	var calf:int
	var foot:int
	var pivot:Vector3
	var back:Vector3
	var ball:Vector3
	var tip:Vector3
	var quarter:Vector3
	var width:Vector3
	var start:Transform3D
	var hinge:Transform3D
	var ankle:Transform3D
	var stop:Vector3
	var tilt:Basis
	var weight:float
	var upper:float
	var lower:float
	var normal_local:Vector3

	func bind(rig:Skeleton3D,suffix:String)->bool:
		thigh=rig.find_bone("Thigh"+suffix)
		calf=rig.find_bone("Calf"+suffix)
		foot=rig.find_bone("Foot"+suffix)
		if thigh<0 or calf<0 or foot<0 or rig.get_bone_parent(calf)!=thigh or rig.get_bone_parent(foot)!=calf:return false
		var bind_pose:=rig.get_bone_global_rest(foot)
		# Boot sole contact centre in the human bind model, 36 mm ahead of the ankle.
		var inverse:=bind_pose.basis.inverse()
		pivot=inverse*Vector3(.0,.0005-bind_pose.origin.y,.036)
		back=inverse*Vector3(.0,.0005-bind_pose.origin.y,-.074)
		ball=inverse*Vector3(.0,.0021-bind_pose.origin.y,.135)
		tip=inverse*Vector3(.0,.0068-bind_pose.origin.y,.154)
		quarter=inverse*Vector3(.0,.0006-bind_pose.origin.y,-.052)
		width=inverse*Vector3(.062,.0,.0)
		return absf(bind_pose.origin.y-.112)<.034

	func sample(rig:Skeleton3D,field,space:Transform3D,gain:float)->void:
		start=rig.get_bone_global_pose(thigh)
		hinge=rig.get_bone_global_pose(calf)
		ankle=rig.get_bone_global_pose(foot)
		upper=start.origin.distance_to(hinge.origin)
		lower=hinge.origin.distance_to(ankle.origin)
		var scale_y:=space.basis.y.length()
		var sole:=ankle*pivot
		var at:=space*sole
		var p:=Vector2(at.x,at.z)
		var lift:float=field.ground(p)-space.origin.y
		var dx:=Vector2(.106,.0)
		var dz:=Vector2(.0,.106)
		var slope:=Vector2(field.ground(p+dx)-field.ground(p-dx),field.ground(p+dz)-field.ground(p-dz))/.212
		# Bound the influence of abrupt changes such as the edge of a boardwalk.
		var surface:=1.-smoothstep(.69,1.23,slope.length())
		slope=slope.limit_length(.63)
		var normal:Vector3=(space.basis.transposed()*Vector3(-slope.x,1.,-slope.y)).normalized()
		var roll:=Quaternion(Vector3.UP,normal)
		weight=gain*surface
		tilt=Basis(Quaternion.IDENTITY.slerp(roll,weight))
		normal_local=tilt.y
		# Keep the authored distance from the sole to the floor through the
		# swing as well as the stance. Otherwise the rear toe strikes the hill.
		var dy:=clampf(lift/scale_y,-.36,.41)*weight
		# Blending between a trailing toe and a planted heel can otherwise
		# send the leather through even a perfectly flat part of the lane.
		var heel:=(ankle*back).y
		var front:=(ankle*ball).y
		var roll_gap:=absf((ankle.basis*width).y)
		var dip:=minf(sole.y-roll_gap,minf(heel,(ankle*quarter).y-.66*roll_gap))
		dip=minf(dip,minf(front-.97*roll_gap,(ankle*tip).y-.9*roll_gap))
		var seat:=clampf(-.0038-dip,.0,.046)*smoothstep(.0052,.011,-dip)*gain
		var air:=maxf(.0,sole.y-.045)
		var release:=air*air/(.056+air*air)
		var clearance:=dy*(1.-.57*release)+seat
		stop=sole+Vector3.UP*clearance+tilt*(ankle.origin-sole)+normal_local.slide(Vector3.UP)*air*.39

	func solve(rig:Skeleton3D,shift:float)->void:
		var hip:=start.origin+Vector3.UP*shift
		# A downhill stride can extend beyond the leg. Move the contact up the
		# slope instead of allowing the knee to pop straight or scaling a bone.
		var leg:=stop-hip
		var along:=leg.slide(normal_local)
		var height:=leg.dot(normal_local)
		var reach:=upper+lower-.00008
		var available:=sqrt(maxf(.0,reach*reach-height*height))
		var softness:=minf(.40*normal_local.cross(Vector3.UP).length(),available*.78)
		var extent:=along.length()
		var excess:=extent-(available-softness)
		if excess>.0 and extent>.0001:
			var shorter:=available-softness*exp(-excess/maxf(.0001,softness))
			leg=normal_local*height+along*(shorter/extent)
		if leg.length_squared()<.000001 or minf(upper,lower)<.001:return
		var axis:=leg.normalized()
		var length:=clampf(leg.length(),absf(upper-lower)+.0001,upper+lower-.0001)
		var bend:=(upper*upper-lower*lower+length*length)/(2.*length)
		var radius:=sqrt(maxf(.0,upper*upper-bend*bend))
		var first:=hinge.origin-start.origin
		var last:=ankle.origin-hinge.origin
		var before:=(ankle.origin-start.origin).normalized()
		var pole:=first.slide(before)
		if pole.length_squared()<.000001:pole=Vector3.BACK.slide(before)
		pole=Basis(Quaternion(before,axis))*pole.normalized()
		var knee:=hip+axis*bend+pole*radius
		var toe:=hip+axis*length
		var thigh_turn:=Basis(Quaternion(first.normalized(),(knee-hip).normalized()))
		var shin_turn:=Basis(Quaternion(last.normalized(),(toe-knee).normalized()))
		rig.set_bone_global_pose(thigh,Transform3D(thigh_turn*start.basis,hip))
		rig.set_bone_global_pose(calf,Transform3D(shin_turn*hinge.basis,knee))
		rig.set_bone_global_pose(foot,Transform3D(tilt*ankle.basis,toe))

var field
var left:=Leg.new()
var right:=Leg.new()
var gain:=1.
var root_joint:=-1

func attach(rig:Skeleton3D,terrain)->bool:
	if not rig or not left.bind(rig,".L") or not right.bind(rig,".R"):return false
	root_joint=rig.find_bone("Root")
	if root_joint<0:return false
	field=terrain
	rig.add_child(self)
	return true

func _process_modification_with_delta(_dt:float)->void:
	if gain<=.0 or not is_instance_valid(field) or not field.active or not is_visible_in_tree():return
	var rig:=get_skeleton()
	var space:=rig.global_transform
	if space.basis.y.length_squared()<.01:return
	left.sample(rig,field,space,gain)
	right.sample(rig,field,space,gain)
	var slope:=(left.normal_local+right.normal_local)*.5
	var shift:=-minf(.14,.181*absf(slope.x)+.124*absf(slope.z))
	if shift<.0:
		var root:=rig.get_bone_global_pose(root_joint)
		root.origin.y+=shift
		rig.set_bone_global_pose(root_joint,root)
	left.solve(rig,shift)
	right.solve(rig,shift)
