extends RefCounted
## A held prop supplies a grip centre and an axis. Re-seat the wrist on
## that line without moving the weapon tip, straightening the elbow or
## transferring a released prop back to the hand. In battle this pass is
## already in the animation libraries. Only the gallery solves it live.
const POLE := [Vector3(-.367,.845,.148),Vector3(-.106,-.612,.785)]
const STAFF := [Vector3(-.368,.850,.148),Vector3(-.107,-.580,.806)]
const HILT := [Vector3(-.369,.849,.141),Vector3(-.080,-.610,.790)]
const HANDLE := [Vector3(-.370,.850,.142),Vector3(-.110,-.480,.870)]
const ROLL := [Vector3(-.370,.854,.145),Vector3(-.210,-.430,.826)]
const GRIPS := {
	"gongsun_sheng":[Vector3(-.369,.847,.157),Vector3.BACK],
	"lu_junyi":POLE, "lin_chong":POLE, "shi_wengong":POLE, "guan_sheng":POLE,
	"lu_zhishen":STAFF, "song_jiang":ROLL, "wu_yong":ROLL, "gao_qiu":ROLL,
	"liu_tang":HILT, "chao_gai":HILT, "yang_zhi":HILT, "dai_zong":HILT,
	"jiang_menshen":HILT, "hn_liu_tang":HILT, "hn_chao_gai":HILT,
	"hn_gongsun_sheng":HILT, "hn_wu_yong":HILT,
	"qin_ming":HANDLE, "hu_sanniang":HANDLE, "hu_yanzhuo":HANDLE, "wu_song":HANDLE,
	"li_kui":HANDLE, "li_kui_jiangzhou":HANDLE
}
const GROUPS := {
	"ritual":STAFF, "lu_junyi":POLE, "lin_chong":POLE, "mounted":POLE, "scholar":ROLL,
	"blade":HILT, "pair":HANDLE, "twin":HANDLE, "axes":HANDLE
}

# The front palm receives the shaft a little further toward the thumb.
const FRONT_POLE := [Vector3(.336,.854,.141),Vector3(.414,.106,-.904)]
const FRONT_STAFF := [Vector3(.332,.86,.141),Vector3(.402,.116,-.908)]
# Slide the right palm toward the supporting hand at the top of the
# overhead sweep. The staff, blade and combat time keep their original path.
static func roll_contact(reversed:float) -> Vector3:
	# Briefly uncurl the fingers and let the grip roll over their pads.
	var phase:=maxf(.0,sin(PI*reversed))
	return STAFF[0]+Vector3(.078,.001,.032)*sqrt(phase)

static func station(tag:String,t:float) -> float:
	if tag!="MountainSlam":return .0
	return -.177*smoothstep(.061,.281,t)*(1.-smoothstep(.64,.892,t))

static func braced(role:String,tag:String) -> bool:
	return role in ["lin_chong","lu_junyi"] or (role=="shi_wengong" and tag in ["Rest","BasicStrike","HalberdArc"]) or (role=="lu_zhishen" and tag in ["Attack","Idle","Walk","Run","Earthstrike","MountainSlam"])

# The fist turns around the handle before a cut, then unwinds while
# the weapon settles. Both ends keep the original stance. A long pole
# has a second support and needs elbow travel instead of the same roll.
static func purchase(role:String,tag:String,t:float) -> Vector2:
	if role in ["lin_chong","lu_junyi","shi_wengong"] or (role=="lu_zhishen" and tag=="Attack"):
		return Vector2(1.,.0)
	var end:=.0
	match tag:
		"Attack":
			if GRIPS.get(role,[]) in [HILT,HANDLE]:end=.80
		"BasicStrike":
			if role=="jiang_menshen":end=.667
		"MountainFall":end=1.033
		"AxeOrbit","TigerCall":end=.933
		"ThunderPair":end=.90
	if end<=.0:return Vector2.ZERO
	var roll:=1.37 if role=="liu_tang" else 1.13
	return Vector2(smoothstep(.015,.196,t)*smoothstep(.015,.208,end-t),roll)

static func _pulse(t:float,at:float,width:float) -> float:
	return 1.-smoothstep(.0,width,absf(t-at))

# The leading hand opens before the shaft crosses it, then closes after
# the catch. Positive Z here is extension, opposite to the wrapped grip.
static func _unfurl(role:String,tag:String,t:float) -> float:
	if role=="lu_zhishen":
		if tag=="Earthstrike":return _pulse(t,.583,.083)
		if tag=="MountainSlam":return _pulse(t,.650,.091)
	if role=="shi_wengong":
		if tag=="BasicStrike":return _pulse(t,.13,.081)+_pulse(t,.533,.091)
		if tag=="HalberdArc":return _pulse(t,.767,.092)
	return .0

# Local offsets in metres carry the palm around the wooden shaft when
# releasing or catching it. The elbow remains on its hinge circle.
static func _lead_clearance(role:String,tag:String,t:float) -> Vector3:
	if role=="lu_zhishen":
		if tag=="MountainSlam":return Vector3(.016,.074,-.028)*_pulse(t,.659,.102)
		if tag=="Earthstrike":return Vector3(.0184,.0172,.0017)*_pulse(t,.590,.102)
	if role=="shi_wengong" and tag=="BasicStrike":
		return Vector3(.0126,-.0014,.004)*_pulse(t,.126,.079)+Vector3(.024,.0225,-.0193)*_pulse(t,.532,.083)
	return Vector3.ZERO

static func guide(p,gait:="",reversed:=-1.,draw:=-1.,tag:="Rest",second:=-1.) -> void:
	var frame:Array=GRIPS.get(p.key,[]) if gait.is_empty() else GROUPS.get(gait,[])
	if frame.is_empty() or not p.pose.has("Ritual"):return
	var prep:=purchase(p.key,tag,second) if gait.is_empty() else Vector2.ZERO
	_solve(p,".R",frame,p.pose.Ritual,reversed,draw,false,1.,station(tag,second),prep)
	if reversed>=0.:
		var loose:=sqrt(maxf(.0,sin(PI*reversed)))
		for finger in ["Fingers.R","Thumb.R"]:
			var local:Basis=p.pose["Hand.R"].basis.inverse()*p.pose[finger].basis
			var pose:Basis=p.turn(.0,.0,23.) if finger=="Fingers.R" else p.turn(-26.,-18.,-13.)
			var final:=local.orthonormalized().slerp(pose,loose)
			if finger=="Thumb.R" and tag=="MountainSlam":
				final=final.slerp(p.turn(-18.,.0,.0),_pulse(second,.692,.080))
			p.pivot(finger,"Hand.R",final)
	# The second axe is skinned to the palm. Keep its centre in place.
	# The monk briefly turns over the supporting hand when lifting his staff.
	var role:String=gait if not gait.is_empty() else p.key
	if role=="ritual":role="lu_zhishen"
	if braced(role,tag if gait.is_empty() else "Run"):
		var contact:=1.
		# Entry and release are separate from the grip. The monk catches
		# the back of the staff. Do not clamp the station to its front.
		if role=="lu_zhishen" and tag=="Earthstrike":contact=smoothstep(.042,.131,second)*(1.-smoothstep(.555,.644,second))
		if role=="lu_zhishen" and tag=="MountainSlam":contact=smoothstep(.053,.142,second)*(1.-smoothstep(.644,.798,second))
		if role=="shi_wengong" and tag=="BasicStrike":contact=smoothstep(.034,.169,second)*(1.-smoothstep(.487,.623,second))
		if role=="shi_wengong" and tag=="HalberdArc":contact=smoothstep(.049,.158,second)*(1.-smoothstep(.755,.865,second))
		if contact<=.0:return
		var front:=FRONT_STAFF if role=="lu_zhishen" else FRONT_POLE
		var spring:Vector3=p.anchor("Hand.L",Vector3(.37,.85,.142))
		var direction:Vector3=p.pose.Ritual.basis*frame[1]
		var rear:Vector3=p.pose.Ritual*frame[0]
		var radial:=spring-rear-direction.normalized()*direction.normalized().dot(spring-rear)
		if role!="shi_wengong" or tag!="BasicStrike":
			spring-=radial*(1.-smoothstep(.015,.086,radial.length()))
		if role=="lin_chong" or (role=="shi_wengong" and tag=="HalberdArc"):direction=-direction
		var change:=Basis(Quaternion(front[1].normalized(),direction.normalized()))
		_solve(p,".L",front,Transform3D(change,spring-change*front[0]),-1.,-1.,true,contact,.0,Vector2.ZERO,_lead_clearance(role,tag,second))
		var previous:Basis=p.pose["Hand.L"].basis.inverse()*p.pose["Fingers.L"].basis
		var curl:=previous.orthonormalized().slerp(p.turn(.0,.0,-35.),contact)
		var spread:=_unfurl(role,tag,second)
		p.pivot("Fingers.L","Hand.L",curl.slerp(p.turn(.0,.0,34.),spread))
	elif gait.is_empty() and (p.key=="li_kui_jiangzhou" or (p.key=="lu_zhishen" and tag=="MountainSlam")):
		_solve(p,".L",[Vector3(.370,.85,.142),Vector3(.11,-.48,.87)],p.pose["Hand.L"],-1.,-1.)

static func _solve(p,side:String,frame:Array,item:Transform3D,reversed:float,draw:float,support:=false,contact:=1.,travel_point:=.0,prep:=Vector2.ZERO,clearance:=Vector3.ZERO) -> void:
	var hand:Transform3D=p.pose["Hand"+side]
	var q:Vector3=frame[0]
	var shaft:Vector3=frame[1].normalized()
	var centre:=hand*q
	var seat:=item*q
	var separation:=.0 if support else centre.distance_to(seat)
	if reversed>=0.:q=roll_contact(reversed)
	var span:=item.basis.x.length()
	if separation>=.024 or span<(.065 if draw>=0. else .96):return
	var grip:=hand.basis.orthonormalized()
	var axis:=grip*shaft
	var line:=(item.basis*shaft).normalized()
	seat+=travel_point*line
	var cosine:=axis.dot(line)
	var travel:=axis.cross(line)
	var axial:=travel.length_squared()<.0000001
	if axial and cosine<0.:return
	var normal:=line if axial else travel.normalized()
	var swing:=atan2(travel.length(),cosine)
	# The monk rolls the shaft into a reverse grip in three performances.
	# Follow the authored release window. Never pick a new side at 90 degrees.
	var follow:=(1.-smoothstep(.004,.024,separation))*contact
	if draw>=.0:follow=smoothstep(.167,.281,draw)*smoothstep(.13,.91,span)
	var radius:=minf(1.351,swing*(.956-.044*swing))*follow
	if prep.x>.0:radius=lerpf(radius,minf(2.55,swing*.991)*follow,prep.x)
	if support:radius=minf(2.24,swing*.98)*follow
	if reversed>=.0:
		# A timed roll keeps the palm moving across the shaft instead of
		# chasing its nearest direction through the perpendicular.
		radius=clampf(swing-PI*reversed,-1.388,.843)*follow
	var origin:Vector3=p.joint("UpperArm"+side)
	var elbow:Vector3=p.joint("Forearm"+side)
	var wrist:Vector3=p.joint("Hand"+side)
	var humerus:=elbow-origin
	var forearm:=wrist-elbow
	var offset:Vector3=q-p.bind["Hand"+side].origin
	var pivot:=centre.lerp(seat,follow*smoothstep(.78,.977,span))
	var lever:=pivot-origin
	var reach:=humerus.length()+forearm.length()-.00145
	if clearance!=Vector3.ZERO:reach-=.009*smoothstep(.004,.024,clearance.length())
	var tilt:=Basis(normal,radius)*grip
	var digit:Vector3=(p.bind["Fingers"+side].origin-p.bind["Hand"+side].origin).normalized()
	if side==".L" and not support:
		follow*=smoothstep(deg_to_rad(43.),deg_to_rad(63.),(grip*digit).angle_to(forearm))
		if follow<=0.:return
	var old_dir:=(wrist-origin).normalized()
	var next:=wrist
	var joint:=elbow
	var roll_axis:=tilt*shaft
	# First take up the unused degree of freedom around the handle.
	# This aligns the knuckles with the forearm while preserving the line.
	var fore_pivot:=(pivot-elbow).normalized()
	var polearm:=prep.x>.0 and prep.y==.0
	var weight:=prep.x*follow
	if weight>.0:tilt=Basis(roll_axis,prep.y*weight)*tilt
	var reach_axis:=tilt*digit
	var slide:=reach_axis.cross(fore_pivot).dot(roll_axis)
	var extent:=reach_axis.dot(fore_pivot)-reach_axis.dot(roll_axis)*fore_pivot.dot(roll_axis)
	tilt=Basis(roll_axis,lerpf(1.04,.76,.0 if polearm else prep.x)*slide*(1.306-.306*extent)*follow)*tilt
	if clearance!=Vector3.ZERO:
		pivot+=tilt*clearance
		lever=pivot-origin
	for step in 6:
		# Project onto the cone of reachable wrist positions without
		# lengthening either segment of the arm.
		var arm:=tilt*offset
		var limit:=(lever.length_squared()+arm.length_squared()-reach*reach)/(2.*lever.length()*arm.length())
		var bend:=arm.angle_to(lever)-acos(clampf(limit,-1.,1.))
		if bend>0.:
			var reduce:=arm.cross(lever)
			if reduce.length_squared()<=.00000001 or limit>1.:return
			tilt=Basis(reduce.normalized(),bend)*tilt
		next=pivot-tilt*offset
		var ray:=next-origin
		if ray.length()<=absf(humerus.length()-forearm.length())+.008:return
		var arm_dir:=ray.normalized()
		var pole:=Basis(Quaternion(old_dir,arm_dir))*(humerus-forearm)
		# The wrist constrains shoulder reach but the elbow can travel on
		# the remaining circle. Turn it toward the extended fingers' plane
		# before using up wrist flexion, without crossing the pole.
		var radial:=(pole-arm_dir*arm_dir.dot(pole)).normalized()
		var bias:=radial.cross(-(tilt*digit)).dot(arm_dir)
		var swivel:=lerpf(.803 if reversed>=0. else .396,1.073 if polearm else .845,prep.x)*bias*follow
		joint=p.hinge(origin,arm_dir,ray.length(),humerus.length(),forearm.length(),radial.rotated(arm_dir,swivel))
		if step==5:break
		# At full extension or across the body, prefer a relaxed wrist
		# over an exact shaft direction. Ease into the limit.
		var hand_dir:=tilt*digit
		var fore_dir:=(next-joint).normalized()
		var flex:=hand_dir.angle_to(fore_dir)
		var excess:=flex-deg_to_rad(lerpf(66. if reversed>=0. else 54.,64. if polearm else 63.,prep.x))
		if excess<=.0001:break
		var fraction:=.738*smoothstep(.0,deg_to_rad(11.),excess)
		tilt=Basis(hand_dir.cross(fore_dir).normalized(),excess*fraction*follow)*tilt
	var upper:Transform3D=p.pose["UpperArm"+side]
	var lower:Transform3D=p.pose["Forearm"+side]
	var proximal:=Basis(Quaternion(humerus.normalized(),(joint-origin).normalized()))
	var distal:=(next-joint).normalized()
	var turn:=Basis(Quaternion(forearm.normalized(),distal))
	var delta:=(tilt*grip.transposed()).get_rotation_quaternion()
	# Quaternion signs are arbitrary across adjacent samples. Use the
	# hemisphere of the identity before passing a fraction of the twist
	# to the forearm. Otherwise a steady spear flips the sleeve in mid-run.
	if delta.w<0.:delta=-delta
	var transfer:=Basis(distal,Vector3(delta.x,delta.y,delta.z).dot(distal)*.869)
	var drape:Transform3D=lower.affine_inverse()*p.pose["Sleeve"+side]
	p.post("UpperArm"+side,proximal*upper.basis,origin)
	p.post("Forearm"+side,transfer*turn*lower.basis,joint)
	p.post("Hand"+side,tilt,next)
	var change:Transform3D=p.pose["Hand"+side]*hand.affine_inverse()
	p.pose["Fingers"+side]=change*p.pose["Fingers"+side]
	p.pose["Thumb"+side]=change*p.pose["Thumb"+side]
	p.pose["Sleeve"+side]=p.pose["Forearm"+side]*drape
