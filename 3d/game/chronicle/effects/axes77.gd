extends RefCounted
## 李逵双斧。模型原点是重心，正 X 指向刃口，正 Y 指向斧头。
## 只接收既有的旋转、飞行和结算信号，不对任何单位造成伤害。
const AXE=preload("res://models/effects/axes77.glb")
const Shaft=preload("res://chronicle/effects/ordinary.gd")
const CAP:=160
const EDGE:=Vector3(.2321,.0483,.0)
const STEEL:=Color("fff1d6")
const HEAT:=Color("ff903d")
const GRIT:=Color("8e6444")
const RED:=Color("bd3618")
const PALMS:=["Hand.L","Hand.R"]
var art
var host
var models:MultiMesh
var batch_node:MultiMeshInstance3D
var count:=0
var casts:Dictionary={}
var impacts:Array=[]
var lit:Dictionary={}
var zoom:=.0
var ahead:=.0

func setup(owner_fx)->void:
	art=owner_fx
	host=art.host
	var root:=AXE.instantiate()
	var blade:MeshInstance3D=root if root is MeshInstance3D else root.find_children("*","MeshInstance3D",true,false)[0]
	models=_batch(art,blade.mesh,CAP)
	root.free()

func _batch(parent:Node,mesh:Mesh,n:int)->MultiMesh:
	var draw:=MultiMeshInstance3D.new()
	draw.name="TwinAxes"
	draw.layers=2
	draw.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	var group:=MultiMesh.new()
	group.transform_format=MultiMesh.TRANSFORM_3D
	group.mesh=mesh
	group.instance_count=n
	group.visible_instance_count=0
	draw.multimesh=group
	if n>1:
		batch_node=draw
		batch_node.hide()
	parent.add_child(draw)
	return group

func warmup(room:SubViewport,focus:Vector3)->void:
	var preview:=_batch(room,models.mesh,1)
	preview.set_instance_transform(0,Transform3D(Basis.IDENTITY,focus))
	preview.visible_instance_count=1

func track(fx,id:int)->void:
	# Fix the origin once. A moving attacker cannot reel an axe back midair.
	var u=fx.caster
	var palms:=PackedVector3Array()
	for hand in PALMS:
		if is_instance_valid(u) and host.in_sight(u) and fx.elapsed<.056:
			palms.append(art._joint(u,hand))
		else:palms.append(art._at(fx.position+Vector2(0,8),1.24))
	casts[id]=palms
	fx.blade_contact.connect(_contact.bind(id))

func clear(id:int)->void:
	casts.erase(id)

func begin(substep:float)->void:
	ahead=substep
	count=0
	zoom=smoothstep(8.,40.,host.stage.eye.radius)

func _visible(q:Vector3)->bool:
	var p:=Vector2(q.x,q.z)*16.
	return host.seen(p) and host.stage.eye.contains(p,66.)

func _pose(direction:Vector3,phase:float,bank:float)->Basis:
	var side:=direction.cross(Vector3.UP).normalized()
	if side.is_zero_approx():side=Vector3.FORWARD
	return Basis(direction,side.cross(direction),side)*Basis(Vector3.RIGHT,bank)*Basis(Vector3.BACK,phase)

func _put(at:Vector3,b:Basis,size:float)->void:
	if count>=CAP or size<.045:return
	models.set_instance_transform(count,Transform3D(b.scaled_local(Vector3.ONE*size),at))
	count+=1

func _orbit_point(center:Vector2,hand:Vector3,angle:float,age:float,life:float,r:float)->Vector3:
	var f:=smoothstep(.0,.216,age)*smoothstep(.0,.257,life-age)
	var xz:=Vector2.from_angle(angle)
	var p:Vector3=art._at(center+xz*(r*16.),1.21+.25*sin(angle+age*3.55))
	return hand.lerp(p,f)+Vector3.UP*(.37*sin(PI*f))

func orbit(fx,age:float)->void:
	var u:SagaUnit=fx.target
	if not host.in_sight(u) or not host.stage.eye.contains(u.position,fx.rad+132.):return
	# 掌骨已经插值，冲锋时物理位置会领先最多一整步。两把斧、切线和短尾
	# 共用本帧显示脚点。无在场模型时沿用物理中心，地面判定盘单独跟随战斗层。
	var center:=u.position
	var figure=host.stage.people.get(u.entity_id)
	if is_instance_valid(figure) and figure.u==u and figure.is_visible_in_tree():
		var foot:Vector3=figure.global_position
		center=Vector2(foot.x,foot.z)*16.
	var t:=minf(age+ahead,fx.dur)
	var r:=maxf(.45,fx.rad/16.)
	var f:=smoothstep(.0,.114,t)*smoothstep(.0,.128,fx.dur-t)
	for i in 2:
		var hand:Vector3=art._joint(u,PALMS[i])
		var a:float=fx._spin+PI*i+9.*ahead
		var p:=_orbit_point(center,hand,a,t,fx.dur,r)
		if not _visible(p):continue
		var prev:=_orbit_point(center,hand,a-.04,t-.00444,fx.dur,r)
		var dir:=prev.direction_to(p)
		if dir.is_zero_approx():continue
		var axis:=_pose(dir,t*16.3+i*2.71,.46+.24*sin(t*6.))
		var size:=lerpf(1.32,1.92,zoom)*(.37+.63*f)
		_put(p,axis,size)
		# Short paired streaks follow the curvature. The axe edge leads the glint.
		var edge:=p+axis*(EDGE*size)
		art._orb(edge,STEEL,(.048+.079*zoom)*f,1.36,.85)
		var tail:=p
		for j in range(1,8):
			var delta:=.0114*j
			if delta>=t:break
			var trail:=_orbit_point(center,hand,a-9.*delta,t-delta,fx.dur,r)
			if not _visible(trail):break
			var fall:=(1.-j/8.)*f
			art._line(trail,tail,(.066+.044*zoom)*fall,HEAT,.72,fall*.59)
			var offset:=Vector3.UP*.083
			art._line(trail+offset,tail+offset,(.032+.033*zoom)*fall,STEEL,1.1,fall*.77)
			tail=trail

func _target(u:SagaUnit)->Vector3:
	return Shaft.chest(host,u.entity_id,Shaft.target_at(host,u))

func _arc(start:Vector3,end:Vector3,k:float)->Vector3:
	var high:=clampf(.27+start.distance_to(end)*.177,.4,1.56)
	return start.lerp(end,k)+Vector3.UP*(4.*high*k*(1.-k))

func brawn(fx,id:int)->void:
	if not casts.has(id) or not is_instance_valid(fx.caster) or not host.in_sight(fx.caster):return
	var k:=clampf((fx.elapsed+ahead)/maxf(.032,fx.dur),.0,1.)
	var palms:PackedVector3Array=casts[id]
	for i in fx.hits.size():
		if count>=CAP:break
		var u=fx.hits[i].get("target")
		if not is_instance_valid(u) or u.hp<=.0 or not host.in_sight(u):continue
		var start:=palms[i%2]
		var end:=_target(u)
		var p:=_arc(start,end,k)
		if not _visible(p):continue
		var dir:=_arc(start,end,k-.01).direction_to(p)
		if dir.is_zero_approx():continue
		var side:=1. if i%2==0 else -1.
		var tilt:=side*(.21+.23*sin(i*4.))
		var roll:=(k-1.)*TAU*(1. if start.distance_to(end)<4.55 else 2.)
		var axis:=_pose(dir,-roll,tilt)
		var size:=lerpf(1.13,1.68,zoom)*(.57+.43*smoothstep(.0,.1,k))
		var center:=p-axis*(EDGE*size)*smoothstep(.7,1.,k)
		_put(center,axis,size)
		var tip:=center+axis*(EDGE*size)
		art._orb(tip,STEEL,.065+.052*zoom,1.08)
		var tail:=center
		for j in range(1,5):
			var ratio:=k-.052*j
			if ratio<=.0:break
			var prev:=_arc(start,end,ratio)
			if not _visible(prev):break
			var fall:=1.-j*.2
			art._line(prev,tail,(.071+.047*zoom)*fall,HEAT,.63,.77*fall)
			tail=prev

func _contact(u:SagaUnit,index:int,id:int)->void:
	if not casts.has(id) or not host.in_sight(u) or not host.seen(u.position) or impacts.size()>=CAP:return
	var target:=_target(u)
	var origin:Vector3=casts[id][index%2]
	var dir:=_arc(origin,target,.99).direction_to(target)
	if dir.is_zero_approx():return
	var side:=1. if index%2==0 else -1.
	impacts.append([u,target,_pose(dir,.0,side*(.21+.23*sin(index*4.))),host.stage.clock])

func finish()->void:
	for id in lit.keys():
		if host.stage.clock-lit[id]>=.66:lit.erase(id)
	for i in range(impacts.size()-1,-1,-1):
		var hit:Array=impacts[i]
		var t:float=(host.stage.clock-hit[3])/.157
		if t>=1.:
			impacts.remove_at(i)
			continue
		var u=hit[0]
		var p:Vector3=hit[1]
		if not _visible(p) or (is_instance_valid(u) and not Shaft.contact_visible(host,u)):continue
		var b:Basis=hit[2]
		var size:=lerpf(1.13,1.68,zoom)*(1.-smoothstep(.2,.82,t))
		_put(p-b*(EDGE*size)-b.x*.19*t,b,size)
		for j in 7:
			var a:=j*2.39996
			var v:=b*Vector3(-.21-.34*absf(sin(a*5.)),cos(a)*.61,sin(a)*.61)
			var q:=p+v*t-Vector3.UP*(.28*t*t)
			art._line(q-v*.29,q,.039,STEEL if j%2 else HEAT,1.74,1.-t)
	if models.visible_instance_count!=count:
		models.visible_instance_count=count
		batch_node.visible=count>0

func charge(u:SagaUnit)->void:
	var v:Vector2=u._charge_dir
	var dir:=Vector3(v.x,.0,v.y)
	var t:float=host.stage.clock
	var run:=u.dashing()
	var side:=Vector2(-v.y,v.x)
	var lateral:=Vector3(side.x,.0,side.y)
	var pressure:=1.-clampf(u._charge_t,.0,1.)
	var traveled:=.0
	if run:
		var fx:Dictionary=art.battle.ability_def("li_charge").effect
		traveled=maxf(.0,float(fx.dist)-u._charge_dash*SagaUnit.CHARGE_SPEED)
	var figure=host.stage.people.get(u.entity_id)
	var rig:Skeleton3D
	var jiangzhou:=false
	if is_instance_valid(figure) and figure.visible and figure.body:
		var model:String=figure.body.key.get_file()
		if model.begins_with("li_kui"):
			rig=figure.body.rig
			jiangzhou=model.begins_with("li_kui_jiangzhou")
	for j in 2:
		var signum:=float(1-2*j)
		var idx:=rig.find_bone(&"Hand.L" if j==0 else &"Ritual") if rig else -1
		var tip:Vector3
		# 把热色压在两把斧的实际刃弧上。借招者只用掌心的火星。
		if idx>=0:
			var skin:=rig.global_transform*rig.get_bone_global_pose(idx)*rig.get_bone_global_rest(idx).affine_inverse()
			var sweep:=.5+.26*sin(t*11.4+j*2.16)
			tip=_rim(skin,signum,sweep,jiangzhou)
			if not _visible(tip):continue
			var last:=_rim(skin,signum,sweep-.23,jiangzhou)
			for n in 4:
				var q:=_rim(skin,signum,sweep-.115+.115*n,jiangzhou)
				art._line(last,q,(.037+.019*zoom)*(.56+.44*pressure),HEAT,.92,.58+.29*pressure)
				last=q
		else:tip=art._joint(u,PALMS[j])
		art._orb(tip,STEEL,.042+.064*pressure,1.05,.55+.21*pressure)
		if traveled>.0:
			var outwards:=lateral*signum
			if is_instance_valid(figure) and (tip-figure.global_position).dot(outwards)<.0:outwards=-outwards
			for i in 4:
				var phase:=i*2.39+j*1.47
				var timer:=traveled*6.41/SagaUnit.CHARGE_SPEED-i*.237-j*.096
				if timer<.0:continue
				var f:=fposmod(timer,1.)
				var eject:=outwards*(.48+.27*sin(phase))+Vector3.UP*(.39+.31*cos(phase))
				var fall:=dir*(1.14+.26*cos(phase))+Vector3.UP*.91
				var p:=tip+eject*f-fall*f*f
				if not _visible(p):continue
				var tail:=(eject-2.*f*fall)*minf(f,.068)
				art._line(p-tail,p,.028+.012*zoom,HEAT.lerp(RED,f),1.03,.87*sin(PI*f))
		for i in 5:
			var seed:=i*2.39996+j*1.21
			var k:=fposmod(t*3.13+seed,1.)
			var point:=u.position+side*signum*(4.+(7.+4.*sin(seed))*k)-v*(4.+(11.+minf(traveled,32.))*k)
			if not host.seen(point):continue
			var pos:Vector3=art._at(point,4.*k*(1.-k)*(.08+pressure*(.17+.09*cos(seed))))
			var size:=(.062+.091*pressure)*(1.-k)*(.89+.17*sin(seed))
			art.rocks.put(pos,Basis(lateral,seed+k*5.)*Basis.from_scale(Vector3(1.1,.72,1.47)*size),GRIT,1.,.0)

func ignite(u:SagaUnit)->void:
	lit[u.entity_id]=host.stage.clock

# The held pair stays equipped for normal strikes during the three-second
# orbit. Workshop.axe() in shape77_arms.py forged the new pair. Jiangzhou
# still carries the earlier paired() profile from ensemble/props.py.
func _rim(pose:Transform3D,side:float,v:float,jiangzhou:bool)->Vector3:
	var axis:=Vector3(side*.11,-.48,.87).normalized()
	var edge:=axis.cross(Vector3.RIGHT).normalized()
	var q:=2.*v-1.
	var along:=.431+(.1485 if jiangzhou else .1484)*q
	var outward:=.161-.063*cos(v*TAU) if jiangzhou else .220-.040*q*q
	return pose*(Vector3(.37*side,.85,.142)+axis*along+edge*outward)

func fury(figure)->void:
	var rig:Skeleton3D=figure.body.rig if figure.body else null
	if not rig:return
	# Follow the loaded GLB, including while an LOD or costume swap is queued.
	var model:String=figure.body.key.get_file()
	var jiangzhou:=model.begins_with("li_kui_jiangzhou")
	var segments:=9 if jiangzhou else 10
	if model.ends_with("_field"):segments=7 if jiangzhou else 6
	elif model.ends_with("_far"):segments=4
	var half_step:=.5/segments if segments%2==1 else .0
	var t:float=host.stage.clock
	var u:SagaUnit=figure.u
	var flash:=1.-smoothstep(.09,.66,t-float(lit.get(u.entity_id,t-1.)))
	var strength:=smoothstep(.0,.36,u._temp_atk_add_t)
	var rhythm:=pow(maxf(.0,.5+.5*sin(t*9.4)),3.)
	for j in 2:
		var idx:=rig.find_bone(&"Hand.L" if j==0 else &"Ritual")
		if idx<0:continue
		var skin:=rig.global_transform*rig.get_bone_global_pose(idx)*rig.get_bone_global_rest(idx).affine_inverse()
		var side:=1. if j==0 else -1.
		var tip:=_rim(skin,side,.5-half_step,jiangzhou)
		if half_step>.0:tip=tip.lerp(_rim(skin,side,.5+half_step,jiangzhou),.5)
		if not _visible(tip):continue
		var last:=_rim(skin,side,.0,jiangzhou)
		var width:=(.043+zoom*.029)*strength
		for m in range(1,segments+1):
			var q:=_rim(skin,side,float(m)/segments,jiangzhou)
			art._line(last,q,width*2.42,RED,1.23,.47)
			art._line(last,q,width,HEAT,1.76+flash,.95)
			last=q
		art._orb(tip,RED,(.134+.13*rhythm+.26*flash)*strength,1.14,.69)
		var foot:Vector3=figure.position
		for i in (13 if flash>.0 else 5):
			var k:=fposmod(t*1.79+i*.38196+j*.5,1.)
			var a:=k*4.44+TAU*i/13.
			var dir:=Vector3(cos(a),.0,sin(a))
			if i<5:
				var p:=tip+dir*(.041+.157*k)+Vector3.UP*k*.48
				art._line(p-(dir*.42+Vector3.UP)*.092,p,.047,RED.lerp(HEAT,k),1.3,strength*sin(k*PI))
			else:
				# Sparks turn in from the feet toward the axe. Two samples
				# define their travel, independent of frame rate and pause.
				var base:=foot+dir*(.81+.59*flash)
				var curl:=Vector3(-dir.z,.16,dir.x)*side*.54
				var h:=maxf(.0,k-.142)
				var p:=base.lerp(tip,k)+curl*sin(PI*k)
				var prev:=base.lerp(tip,h)+curl*sin(PI*h)
				if _visible(p):art._line(prev,p,.063,RED.lerp(HEAT,k),1.84,flash*sin(k*PI))

# From the old BloodFx event keep the start, ground centre and lifetime.
# Hot filings skim toward the black whirlwind, below his raised arms.
func rush(p:Vector2,phase:float,r:float)->void:
	var radius:=clampf(r*.31,15.,40.)
	for i in 19:
		var seed:=fposmod(i*.7732+.13,1.)
		var k:=clampf((phase-seed*.19)/.81,.0,1.)
		if k<=.0 or k>=1.:continue
		var a:=2.39996*i+k*1.32
		var edge:=Vector2.from_angle(a)
		var q:=p+edge*radius*(1.-k*.79)*(.67+.37*seed)
		if not host.seen(q):continue
		var point:Vector3=art._at(q,.083+(.39+.53*seed)*k*k)
		var speed:=Vector3(-edge.y-edge.x*.61,k*1.47,edge.x-edge.y*.61)
		var amp:=sin(PI*k)
		var tint:=Color("ca341b").lerp(HEAT,k*.71)
		art._line(point-speed*(.147+.12*seed),point,.041+.021*zoom,tint,1.42,amp)
		art._orb(point,tint,(.05+.033*zoom)*amp,1.28)
