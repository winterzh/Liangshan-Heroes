extends "mengzhou_pose79.gd"

## 孟州酒望。只读现场动作进度，端碗占用上身，压腕和抹嘴可在迈步中收完。
## 动作提交、喝酒收益、转身和接招均由原战役处理。地方坐标 +Z 为面向。
const MOUTH := Vector3(.0,.009,.097)
const RIM := .097
const SUPPORT := Vector3(-.110,-.0985,-.010)
const WAKE := .454
const FINISH := 1.014
var _started := -1.
var _last := -1.
var _action := ""
var _ware:MeshInstance3D
var age := -1.
var gap := INF
var grip := INF


static func _porcelain()->ArrayMesh:
	# Section starts at the recessed foot, climbs to a rolled lip, then
	# follows the interior back to the bottom. Millimetres, rim at y=0.
	const POINTS := [
		Vector2(.0,-64), Vector2(29,-64), Vector2(30,-69),
		Vector2(35,-69), Vector2(36,-68), Vector2(36,-62),
		Vector2(52,-57), Vector2(66,-48), Vector2(80,-34),
		Vector2(91,-17), Vector2(96,-6), Vector2(97,-1),
		Vector2(96,.8), Vector2(94,1), Vector2(92,-1),
		Vector2(90,-8), Vector2(85,-18), Vector2(74,-33),
		Vector2(61,-45), Vector2(48,-53), Vector2(33,-57),
		Vector2(.0,-58)]
	const GLAZE := ["775139","916649","6a4225","a37955","986b44","4e7967",
			"86a497","a3bda8","dbe0be","bdd6be","3c6a65","88572c",
			"dbaf69","dfc999","91b3a2","bed7c5","acc7b0","a4bca5",
			"64877c","47665d","485341","584123"]
	const SIDES := 56
	var tool:=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var clay:=StandardMaterial3D.new()
	clay.vertex_color_use_as_albedo=true
	clay.roughness=.247
	clay.metallic=.031
	tool.set_material(clay)
	for i in POINTS.size():
		var at:Vector2=POINTS[i]
		var tangent:Vector2=(POINTS[mini(POINTS.size()-1,i+1)]-POINTS[maxi(0,i-1)]).normalized()
		var tone:=Color(GLAZE[i]).srgb_to_linear()
		for j in SIDES:
			var a:=TAU*j/SIDES
			var ray:=Vector3(cos(a),.0,sin(a))
			var fluting:float=sin(13.*a+at.y*.071)+.53*cos(21.*a-at.y*.023)
			var radius:float=at.x+.445*fluting*smoothstep(35.,66.,at.x)*smoothstep(6.,25.,-at.y)
			var colour:=tone*(1.+.056*fluting+.021*sin(5.*a+.174*at.y))
			colour.a=1.
			tool.set_color(colour)
			tool.set_normal(ray*tangent.y-Y*tangent.x)
			tool.add_vertex((ray*radius+Y*at.y)*.001)
		if i==0:continue
		for j in SIDES:
			var k:=(i-1)*SIDES+j
			var h:=(i-1)*SIDES+(j+1)%SIDES
			# Godot windings are clockwise. Do not draw degenerate pole caps.
			if i>1:
				tool.add_index(k)
				tool.add_index(h)
				tool.add_index(k+SIDES)
			if i+1<POINTS.size():
				tool.add_index(h)
				tool.add_index(h+SIDES)
				tool.add_index(k+SIDES)
	return tool.commit()


func restore()->void:
	super.restore()
	if is_instance_valid(_ware):_ware.visible=false


func end()->void:
	_started=-1.
	_action=""
	age=-1.
	gap=INF
	grip=INF
	if is_instance_valid(_ware):_ware.visible=false


func apply(f,dt:float,alpha:float)->void:
	var b=f.u.battle
	var m=b.mission
	if not m or f.u._stun_t>.0 or f.u._cast_t>.0 or not f.special.is_empty() or f.u._lunge>.0:
		end()
		return
	var span:float=f.get_physics_process_delta_time()
	var offset:=alpha*span if dt>.0 else .0
	var clock:float=b.effect_clock
	var id:String=m.active_action_id
	if clock<_last or clock-_last>.25:end()
	_last=clock
	if id.begins_with("drink_") and m._actor==f.u and m._progress>.0:
		_action=id
		_started=clock-float(m._progress)+span
	elif _action.is_empty():return
	elif not m.has_event(_action):
		end()
		return
	age=maxf(.0,clock-_started+offset)
	if age>=FINISH:
		end()
		return
	_use(f.body.rig)
	if not is_instance_valid(_ware):
		_ware=MeshInstance3D.new()
		_ware.name="CeladonCup"
		_ware.mesh=_porcelain()
		f.add_child(_ware)
	_shoulder()


func _shoulder()->void:
	var t:=age
	var reach:=smoothstep(.0,.164,t)
	var handover:=smoothstep(.667,.964,t)
	var raise:=smoothstep(.054,.317,t)
	var draw:=smoothstep(.493,.755,t)
	var toss:=smoothstep(.238,.458,t)*(1.-smoothstep(.46,.633,t))
	var turn:=smoothstep(.134,.31,t)*(1.-smoothstep(.464,.748,t))
	var wipe:=smoothstep(.546,.737,t)*(1.-smoothstep(.76,1.008,t))
	_mix=reach*(1.-smoothstep(.75,FINISH,t))
	# The chest opens a little before the neck extends. The raised rim pivots
	# at the lower lip while the forearm takes the weight at the foot ring.
	_roll("Spine",Basis(X,-.069*toss))
	_roll("Chest",Basis(Z,.081*turn)*Basis(Y,.165*turn-.142*wipe)*Basis(X,.086-.181*toss))
	_roll("Neck",Basis(X,.038-.158*toss)*Basis(Y,-.09*turn))
	_roll("Head",Basis(Y,-.149*turn+.138*wipe)*Basis(X,-.292*toss+.087*wipe-.004))
	var head:=_at("Head")
	var face:=head.basis*_rest("Head").basis.inverse()
	var mouth:=head.origin+face*MOUTH
	var tilt:=Basis(Y,-.083*turn)*Basis(X,-.829*toss)
	var rim:=mouth+face*Vector3(.0,-.002,.004)
	var rest:=Vector3(-.285,1.177,.33)
	var bowl:=rest.lerp(rim+tilt*Z*RIM,raise*(1.-draw))
	bowl.z+=.079*sin(PI*raise)+.119*sin(PI*draw)
	# Spin the grip around the bowl as the elbow opens. Maintaining the
	# forearm line keeps the wrist neutral rather than cocking it upward.
	var wind:=-.694+.916*smoothstep(.132,.298,t)-.142*toss-.838*smoothstep(.497,.659,t)
	var grip_angle:=Basis(X,.107)*Basis(Z,1.76)
	var axis:=tilt*Basis(Y,wind)
	var hand:=axis*grip_angle
	_mix=reach*(1.-handover)
	_limb("UpperArm.R","Forearm.R","Hand.R",bowl+axis*SUPPORT,Vector3(-1.,-.304,-.141))
	_bend_joint("Hand.R",hand*_rest("Hand.R").basis)
	# During a blend the wrist is not yet at the target. Resolve the
	# digits in the actual wrist frame to avoid a half-turn at release.
	var partial:=_at("Hand.R").basis*_rest("Hand.R").basis.inverse()
	_bend_joint("Fingers.R",partial*Basis(Z,-.295)*_rest("Fingers.R").basis)
	if _idx("Thumb.R")>=0:
		_bend_joint("Thumb.R",partial*Basis(Y,-.799)*Basis(Z,.756)*_rest("Thumb.R").basis)
	# Withdraw the cup with the actual palm even when the range caps the arm.
	var palm:=_at("Hand.R")
	var frame:=palm.basis*_rest("Hand.R").basis.inverse()
	var basis:=frame*grip_angle.inverse()
	var centre:=palm.origin-basis*SUPPORT
	gap=mouth.distance_to(centre-basis*Basis(Y,-wind)*Z*RIM)
	grip=centre.distance_to(bowl)
	_ware.global_transform=_rig.global_transform*Transform3D(basis,centre)
	var cover:=smoothstep(.094,.168,t)*(1.-smoothstep(.652,.751,t))
	_ware.visible=cover>.01
	if _ware.visible:_ware.transparency=1.-cover
	# His free arm counterbalances, then crosses after the cup has cleared.
	_mix=reach*(1.-smoothstep(.81,FINISH,t))
	var opposite:=Vector3(.202+.026*toss,1.051-.021*toss,.259-.024*toss)
	var swipe:=mouth+Vector3(lerpf(-.078,.17,smoothstep(.681,.883,t)),-.028,.068)
	var elbow:=Vector3(.385,-.761,-.83).lerp(Vector3(.61,-.85,.045),wipe)
	_hand("L",opposite.lerp(swipe,wipe),elbow,.116)
