extends RefCounted
## 箭雨以命中为时间原点。仰射离弦后前排才进入视野，结算前中断就不留落箭。
## 所有新轨迹均为画面采样，不碰战斗随机流。重载时仅凭着点、特效年龄和原生散布还原。
const Shaft=preload("res://chronicle/effects/ordinary.gd")
const FLETCH=preload("res://chronicle/effects/fletching77.gdshader")
const CAP:=384
const FIRST:=13
const EXTRA:=27
const ShotClock=preload("res://chronicle/ensemble/shot_clock.gd")
const DROP:=ShotClock.QUICK_FLIGHT
const STONE:=Color("9b7349")
const RIPPLE:=Color("b3d6cf")
const ANGLE:=2.39996323
var art
var host
var shafts:MultiMesh
var batch_node:MultiMeshInstance3D
var count:=0
var airborne:=0
var embedded:=0
var splashes:=0
var preparing:Dictionary={}
var shots:Dictionary={}
var drawing:Dictionary={}
var steps:Dictionary={}
const FLIGHT:=ShotClock.QUICK_FLIGHT

class Fall:
	var feet:=PackedVector3Array()
	var entry:=PackedVector3Array()
	var start:=PackedFloat32Array()
	var salt:=PackedFloat32Array()
	var wet:=PackedByteArray()

	func cluster(land,center:Vector2,r:float,scatter:Array)->void:
		var spin:=fposmod(center.x*.147+center.y*.272,TAU)
		for i in FIRST+EXTRA+scatter.size():
			var s:=fposmod(sin(float(i+2)*15.017+spin)*145.813,1.)
			var v:=fposmod(cos(1.7+i*23.114-spin)*198.221,1.)
			var offset:Vector2
			var delay:float
			if i<FIRST:
				# The lead arrow marks the actual click, the rest fan out to the perimeter.
				offset=Vector2.from_angle(i*ANGLE+spin)*sqrt(float(i)/FIRST)*r*.917
				delay=.0 if i==0 else .071*s
			elif i<FIRST+EXTRA:
				var j:=i-FIRST
				offset=Vector2.from_angle((j+3)*ANGLE+.76+spin+.071*v)*sqrt((j+.38)/EXTRA)*r*.985
				delay=.096+.398*s+.073*v
			else:
				var record:Dictionary=scatter[i-FIRST-EXTRA]
				offset=GameMap.ISO_INV.basis_xform(record.p).limit_length(r)
				delay=.158+float(record.delay)
			var p:=center+offset
			var at:Vector3=land.world(p)
			var water:bool=at.y<=.001 and land.field.ground(p/16.)<-.021
			if water:at.y=.0
			feet.append(at)
			wet.append(1 if water else 0)
			var horizontal:=Vector2(.923,.386).rotated(.34*(s-.5)+.21*sin(spin))*(11.2+5.3*v)+offset*.021
			entry.append(Vector3(horizontal.x,-32.8-7.6*v,horizontal.y))
			start.append(delay)
			salt.append(s)

func setup(owner_fx)->void:
	art=owner_fx
	host=art.host
	shafts=_batch(art,host.flights.shafts.mesh,CAP)
	# 读档时起手信号已经过去。待结算队列还包括抬手归零、下一步才命中的技能。
	for pc in host.battle._pending_casts:
		var unit=pc.get("caster")
		if not is_instance_valid(unit) or unit.hp<=.0 or unit._cast_serial!=pc.get("serial",-1):continue
		var slot:=int(pc.get("slot",-1))
		if slot<0 or slot>=unit.ability_slots.size():continue
		var skill:String=unit.ability_slots[slot].id
		if skill=="hua_rain" and pc.get("lp") is Vector2 and pc.lp.is_finite():
			windup(unit,{"id":skill,"target":pc.lp})
		elif skill=="hua_pin":
			var victim=pc.get("tgt")
			if not is_instance_valid(victim) or victim.hp<=.0 or victim.garrisoned or victim.story_outcome!="":continue
			var row:Dictionary=host.battle.ability_def(skill)
			windup(unit,{"id":skill,"target_unit":victim,"color":row.get("color",Color("8fd3ff"))})

func _batch(parent:Node,mesh:Mesh,capacity:int)->MultiMesh:
	var instance:=MultiMeshInstance3D.new()
	instance.name="ArrowFall"
	instance.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	instance.layers=2
	var group:=MultiMesh.new()
	group.transform_format=MultiMesh.TRANSFORM_3D
	group.use_custom_data=true
	group.mesh=mesh
	group.instance_count=capacity
	group.visible_instance_count=0
	instance.multimesh=group
	var mat:=ShaderMaterial.new()
	mat.shader=FLETCH
	instance.material_override=mat
	if capacity>1:
		batch_node=instance
		batch_node.hide()
	parent.add_child(instance)
	return group

func warmup(room:SubViewport,focus:Vector3)->void:
	var group:=_batch(room,shafts.mesh,1)
	group.set_instance_transform(0,Transform3D(Basis.IDENTITY,focus))
	group.set_instance_custom_data(0,Color(.5,.3,.0,.5))
	group.visible_instance_count=1

func windup(unit:SagaUnit,data:Dictionary)->void:
	if data.id=="hua_pin" and host.in_sight(unit):
		drawing[unit.entity_id]=[unit,unit._cast_serial,data.get("target_unit"),Vector3.INF,data.color]
		return
	if data.id!="hua_rain" or not host.in_sight(unit):return
	var rb:float=host.battle._hero_rb(unit)
	preparing[unit.entity_id]=[unit,unit._cast_serial,data.target,_preview(data.target,rb),rb]

func _preview(center:Vector2,rb:float)->Fall:
	var row:Dictionary=host.battle.ability_def("hua_rain")
	row=host.battle._scaled_ability(row,rb,1.)
	var volley:=Fall.new()
	volley.cluster(host.region,center,float(row.get("radius",100.)),[])
	return volley

func release(unit:SagaUnit,data:Dictionary)->void:
	if data.id=="hua_rain":
		preparing.erase(unit.entity_id)
	elif data.id=="hua_pin" and host.in_sight(unit):
		var pair:Array=drawing.get(unit.entity_id,[])
		drawing.erase(unit.entity_id)
		if pair.is_empty() or pair[1]!=unit._cast_serial:return
		var mark=pair[2]
		for i in range(host.pending.size()-1,-1,-1):
			var fx=host.pending[i]
			if not is_instance_valid(fx) or fx.effect_name()!="HuaTargetArrowFx" or fx.snipe:continue
			if fx.position+Vector2(.0,10.)!=unit.position:continue
			if is_instance_valid(mark) and not fx.end_w.is_equal_approx(mark.position):continue
			var palm:Vector3=pair[3] if pair[3].is_finite() else art._joint(unit,"Hand.L")
			shots[fx.get_instance_id()]=[palm,_breast(mark) if is_instance_valid(mark) else art._at(fx.end_w,1.17)]
			break
	elif data.id=="hua_blink":
		for i in range(host.pending.size()-1,-1,-1):
			var fx=host.pending[i]
			if not is_instance_valid(fx) or fx.effect_name()!="BlinkShotFx":continue
			if fx.end_w.is_equal_approx(unit.position) and fx.start_w.is_equal_approx(data.origin):
				steps[fx.get_instance_id()]=true
				break

func track(key:String,fx,id:int)->void:
	if key=="BlinkShotFx" and fx.feather_step:
		steps[id]=true
	elif key=="ArrowRainFx":
		var group:=Fall.new()
		group.cluster(host.region,fx.position,fx.rad,fx._arrows)
		shots[id]=group
	elif key=="HuaTargetArrowFx" and not fx.snipe and not shots.has(id):
		var base:Vector2=fx.position+Vector2(.0,10.)
		shots[id]=[art._at(base,1.31),art._at(fx.end_w,1.17)]

func clear(id:int)->void:
	shots.erase(id)
	steps.erase(id)

func begin(ahead:float)->void:
	count=0
	airborne=0
	embedded=0
	splashes=0
	for id in drawing.keys():
		var row:Array=drawing[id]
		var unit=row[0]
		var victim=row[2]
		if not is_instance_valid(unit) or not is_instance_valid(victim) or unit.hp<=.0 or victim.hp<=.0 or unit._cast_serial!=row[1] or not host.battle.is_cast_pending(unit,-1):
			drawing.erase(id)
			continue
		if not host.in_sight(unit) or not host.in_sight(victim):continue
		var left:float=art.until_release(unit,ahead)
		if left>FLIGHT:continue
		if not row[3].is_finite():row[3]=art._joint(unit,"Hand.L")
		_fly(row[3],_breast(victim),-left,row[4])
	for id in preparing.keys():
		var rec:Array=preparing[id]
		var u=rec[0]
		if not is_instance_valid(u) or u.hp<=.0 or u._cast_serial!=rec[1] or not host.battle.is_cast_pending(u,-1):
			preparing.erase(id)
			continue
		if host.in_sight(u) and host.seen(rec[2]) and host.stage.eye.contains(rec[2],280.):
			# 倍率可在起手后更改。只在变化时重采落点，命中后沿用原生箭雨的实际半径。
			var rb:float=host.battle._hero_rb(u)
			if rb!=rec[4]:
				rec[3]=_preview(rec[2],rb)
				rec[4]=rb
			_rain(rec[3],-art.until_release(u,ahead),4.)

func finish()->void:
	if shafts.visible_instance_count!=count:
		shafts.visible_instance_count=count
		batch_node.visible=count>0

func rain(id:int,fx,age:float)->void:
	if shots.has(id):_rain(shots[id],age,fx.t)

func _rain(fall:Fall,age:float,left:float)->void:
	var zoom:=smoothstep(9.,46.,host.stage.eye.radius)
	var fade:=smoothstep(.0,.24,left)
	for i in fall.feet.size():
		if count>=CAP:break
		var t:=age-fall.start[i]
		if t < -DROP:continue
		var water:=fall.wet[i]!=0
		if water and t>.32:continue
		var foot:=fall.feet[i]
		var ground:=Vector2(foot.x,foot.z)*16.
		if host.battle.fog and not host.seen(ground):continue
		var seed:=fall.salt[i]
		var speed:=fall.entry[i]
		var velocity:=speed+Vector3.DOWN*9.81*minf(t,.0)
		var forward:=velocity.normalized()
		var tip:=foot
		var depth:=.0
		var flare:=.0
		if t<.0:
			tip+=speed*t+Vector3.DOWN*4.905*t*t
			if host.battle.fog and not host.seen(Vector2(tip.x,tip.z)*16.):continue
			airborne+=1
			var stroke:=smoothstep(.0,.055,t+DROP)*smoothstep(.0,.042,-t)
			if stroke>.02:
				var tail:=tip-forward*(.84+zoom*.55)
				art._line(tail-forward*(1.17+.6*seed),tail,.012+.018*zoom,Color("efe6c1"),.28,stroke*.33)
		else:
			if t<.235:_scatter(foot,forward,t,seed,water,zoom)
			if water:
				splashes+=1
				if t>.08:continue
				depth=t*16.
			else:
				# The socket stops first. A short damped wag of the nock follows.
				var swing:=.137*sin(t*91.)*exp(-t*13.)*(.66+.48*seed)
				forward=(forward+Vector3(swing,.0,-.33*swing)).normalized()
				depth=(.086+.091*seed)*smoothstep(.0,.017,t)+(.98+.51*zoom)*(1.-fade)
				flare=pow(maxf(.0,1.-t/.18),2.)
				embedded+=1
			tip+=forward*depth
		var size:=(.98+.16*seed)+zoom*.56
		var girth:=(1.05+.18*seed)+zoom*2.58
		_write(tip,forward,girth,size,seed*TAU,Color(zoom,1. if t>=.0 else .0,flare,seed))

func _scatter(p:Vector3,d:Vector3,t:float,seed:float,water:bool,zoom:float)->void:
	var k:=t/.235
	var at:=p+Vector3.UP*.038
	var tint:=RIPPLE if water else STONE
	if water:
		art._curve(at,seed*TAU,.12+.65*k,tint,.0,.63*(1.-k),.37)
	for j in 3:
		var phase:=j*ANGLE+seed*6.34
		var v:=Vector3(cos(phase),.0,sin(phase))*(.17+.22*seed)+Vector3(d.x,.0,d.z)*.37
		var step:=at+v*k+Vector3.UP*(.3 if water else .13)*sin(PI*k)*(.6+.2*j)
		var scale:=(.086+zoom*.054)*(1.-k)
		if water:
			art._line(step,step+Vector3.UP*scale*1.7,scale*.38,tint,.57,.95-k*.85)
		else:
			art.rocks.put(step,Basis.from_scale(Vector3(1.32,.88,.95)*scale),tint,1.,.0)

func _write(tip:Vector3,heading:Vector3,girth:float,size:float,roll:float,accent:Color)->void:
	if count>=CAP:return
	var right:=Vector3.UP.cross(heading).normalized()
	if right.is_zero_approx():right=Vector3.RIGHT
	var axis:=Basis(right,heading.cross(right),heading)*Basis(Vector3.BACK,roll)
	shafts.set_instance_transform(count,Transform3D(axis.scaled_local(Vector3(girth,girth,size/Shaft.LENGTH)),tip-heading*size))
	shafts.set_instance_custom_data(count,accent)
	count+=1

func _breast(victim:SagaUnit)->Vector3:
	return Shaft.chest(host,victim.entity_id,Shaft.target_at(host,victim))

func pin(id:int,fx,age:float)->void:
	if not shots.has(id) or not host.seen(fx.end_w) or not host.seen(fx.position+Vector2(.0,10.)):return
	_fly(shots[id][0],shots[id][1],age,fx.col)

func _fly(start:Vector3,end:Vector3,t:float,color:Color)->void:
	if t>.34:return
	var k:=clampf(1.+t/FLIGHT,.0,1.)
	var span:=start.distance_to(end)
	var arrow:=start.lerp(end,k)
	var lift:=minf(.92,.036*span)
	arrow.y+=4.*lift*k*(1.-k)
	var axis:=(end-start+Vector3.UP*(4.*lift*(1.-2.*k))).normalized()
	if axis.is_zero_approx():return
	var foot:=Vector2(arrow.x,arrow.z)*16.
	if not host.seen(foot) or not host.stage.eye.contains(foot,104.):return
	var z:=smoothstep(7.,39.,host.stage.eye.radius)
	var heat:=1.-smoothstep(.038,.167,t)
	if heat>.0:
		var flash:=smoothstep(-.046,.0,t)*heat
		_write(arrow,axis,1.65+2.6*z,(1.16+.52*z)*heat,.0,Color(z,1.-heat,.93*flash,.6))
		if k<1.:art._line(arrow-axis*minf(span*k,2.01),arrow,.034+.012*z,color,.96,.47)
	if k>=1.:
		var f:=clampf(t/.34,.0,1.)
		for i in 8:
			var a:=i*ANGLE
			var pos:=end+Vector3(cos(a),sin(i*5.1)*.4,sin(a))*(.16+.56*f)
			art._line(end.lerp(pos,minf(.97,f+.27)),pos,.043,color,1.33,1.-f)
		art._plume(end,t*8.,.28+.78*f,color,.62,1.-f,1.16)

func locks(above:Vector3,n:int,pulse:float)->void:
	# A small fan of downward fletchings, one per remaining locked shot.
	var eye:Basis=host.stage.eye.global_basis
	var size:=lerpf(.34,.6,smoothstep(12.,37.,host.stage.eye.radius))
	for i in n:
		var angle:=(float(i)-.5*(n-1))*.343
		var dir:=(-eye.y*cos(angle)-eye.x*sin(angle)).normalized()
		var point:=above-dir*size*.71+Vector3.UP*(.048*sin(pulse*4.+.25*i))
		_write(point,dir,2.66*size/.42,size,.32,Color(.85,.0,.15,.76))
		art._orb(point,Color("a0e8c0"),size*.141,1.3)

func blink(fx,t:float)->void:
	var a:Vector2=fx.start_w
	var b:Vector2=fx.end_w
	if not host.seen(a) or not host.seen(b):return
	var heading:=a.direction_to(b)
	var side:=heading.orthogonal()
	var edge:=smoothstep(.0,.193,t)
	var fade:=1.-smoothstep(.103,.39,t)
	for s:float in [-1.,1.]:
		var prev:=Vector3.INF
		for i in 9:
			var k:=clampf(edge-.56+i*.07,.0,1.)
			var p:=a.lerp(b,k)+side*(s*(.18+.76*sin(PI*k))*16.)
			if not host.seen(p):
				prev=Vector3.INF
				continue
			var next:Vector3=art._at(p,.49+sin(PI*k)*.69)
			if prev.is_finite():art._line(prev,next,.066*(i/8.),fx.col,.72,fade*.57)
			prev=next
		var place:Vector3=art._at(a.lerp(b,edge),.81+sin(edge*PI)*.36)
		art._plume(place,heading.angle()+s*1.15,.77+.53*edge,fx.col,s*.29,fade*.78,.76)
	for i in 15:
		var k:=clampf((t-(.115 if i%2 else .0))/.301,.0,1.)
		if k<=.0 or k>=1.:continue
		var aim:=Vector2.from_angle(i*ANGLE)
		var p:=b if i%2 else a
		var q:=p+(aim*(.57+.53*k)-heading*.71*k)*16.
		if not host.seen(q):continue
		var tip:Vector3=art._at(q,.04+sin(PI*k)*(.49+.3*sin(i*4.)))
		var size:=.093+.046*sin(i*4.1)
		art._line(tip,tip+Vector3(aim.x,.65,aim.y)*size*2.38,.049,fx.col,.68,sin(PI*k))
