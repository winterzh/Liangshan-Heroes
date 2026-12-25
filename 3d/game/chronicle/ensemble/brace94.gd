extends "mengzhou_pose79.gd"

## A chest hit transfers to the shoulder girdle, then the neck and wrists
## settle. The actor's feet and its navigation radius never leave the ground.
func apply(f,slide)->void:
	if not f.body or not is_instance_valid(f.body.rig) or not f.visible:return
	var age:float=slide.age
	var duration:float=slide.duration
	if age>=duration+.154:return
	_use(f.body.rig)
	if _idx("Chest")<0 or _idx("Spine")<0:return
	var dir:=_rig.global_basis.inverse()*Vector3(slide.dir.x,.0,slide.dir.y)
	dir.y=.0
	if dir.length_squared()<.001:return
	dir=dir.normalized()
	var axis:=Y.cross(dir)
	var attack:=smoothstep(.0,.062,age)
	var tail:=smoothstep(.0,.154,age-duration)
	var skid:=clampf(age/duration,.0,1.)
	var brake:=smoothstep(.62,.962,skid)
	var spring:=sin(PI*tail)
	var heft:=.76+.19*fposmod(slide.id*.382,1.)
	if f.mounted or f.aboard:heft*=.69
	if not f.special.is_empty() or f.u._lunge>.0:heft*=.45
	var wave:=attack*(1.-tail)*heft
	var bend:=wave*(.334-.112*skid-.182*brake)-.075*spring*heft
	_mix=1.
	# 普通 Hurt 总是沿自身朝向倾斜。侧面来虎时先收掉这部分偏转，
	# 保留原来的屈膝、髋部和盾牌动作，再按冲击方向把力送进脊柱。
	if not f.mounted and not f.aboard and f.special.is_empty() and f.u._lunge<=.0 and _idx("Head")>=0 and _idx("Hips")>=0:
		var align_weight:=smoothstep(.0,.051,age)*(1.-smoothstep(.146,.316,age))*(1.-tail)
		if align_weight>.001 and f.body.clip in ["Hurt","Idle","Walk","Run"]:
			var spine:=_at("Spine").origin
			var top:=_at("Head").origin
			var root:=_at("Hips").origin
			var upright:=root+Y*(top.y-root.y)
			var unwind:=_swing(top-spine,upright-spine).get_rotation_quaternion()
			var weight:=minf(.924,.39/maxf(.001,unwind.get_angle()))*align_weight
			_roll("Spine",Basis(Quaternion.IDENTITY.slerp(unwind,weight)))
	_roll("Spine",Basis(axis,.427*bend))
	_roll("Chest",Basis(axis,.573*bend)*Basis(Y,.081*dir.x*wave))
	if _idx("Neck")>=0:
		_roll("Neck",Basis(axis,(-.191+.197*smoothstep(.062,.159,age)-.073*brake)*wave))
	if f.mounted or f.aboard or not f.special.is_empty() or f.u._lunge>.0:return
	for side:String in ["R","L"]:
		var clav:="Clavicle."+side
		var arm:="UpperArm."+side
		var fore:="Forearm."+side
		var sign_x:=-1. if side=="R" else 1.
		var lead:=.82+.14*sign_x*dir.x
		if _idx(clav)>=0:_roll(clav,Basis(Z,sign_x*.075*wave*lead))
		if _idx(arm)>=0:_roll(arm,Basis(axis,.215*wave*lead-.048*spring))
		if _idx(fore)>=0:_roll(fore,Basis(X,.124*wave*lead))
