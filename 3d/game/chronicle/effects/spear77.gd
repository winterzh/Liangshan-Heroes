extends RefCounted
## 林冲的枪锋、擦地扬尘和金属火星。只接收已结算事件，不重算命中或保存战斗对象。
const Brush=preload("res://chronicle/effects/strokes.gd")
const Craft=preload("res://chronicle/effects/craft.gd")
const Breath=preload("res://chronicle/effects/breath.gdshader")
const Steelwork=preload("res://chronicle/effects/spear77.gdshader")
const STEEL:=Color("b1cbd6")
const EDGE:=Color("fff4d8")
const BRASS:=Color("eaa251")
const DASH:=.16
const LIMIT:=24
enum {THRUST,GUARD,COUNTER,STACK,FINISH,RUSH}

class Stroke:
	var kind:int
	var actor:int
	var start:Vector2
	var end:Vector2
	var born:float
	var life:float
	var seed:float
	var last:=Vector3.INF
	var sample:float
	var claimed:=false
	var height:=1.07
	var wind:WeakRef

class Duel:
	var source:WeakRef
	var left:WeakRef
	var right:WeakRef
	var left_foot:=Vector2.INF
	var right_foot:=Vector2.INF

var _owner:WeakRef
var _badges:Dictionary[int,WeakRef]={}
var strokes:Array[Stroke]=[]
var duels:Array[Duel]=[]
var dust:Craft.Pool

func setup(presenter)->void:
	_owner=weakref(presenter)

# 沿用原有画笔的寿命、随身定位、死亡及视野回收。只替换本次实例的带面着色。
func _paint(art,form:int,p:Vector2,tint:Color,life:float,size:float,target=null,lift:=.0,axis:=Vector3.FORWARD,power:=1.,count:=1):
	var mark=art.host.paint(form,p,tint,life,size,target,lift,axis,power,count)
	if not mark:return null
	var mat:ShaderMaterial=mark.mat
	mat.shader=Steelwork
	mat.set_shader_parameter("form",form)
	mat.set_shader_parameter("ink",tint)
	mat.set_shader_parameter("length_s",mark.life)
	mat.set_shader_parameter("scale_m",size)
	mat.set_shader_parameter("vector",axis)
	mat.set_shader_parameter("heat",power)
	mat.set_shader_parameter("number",float(count))
	mat.set_shader_parameter("roll",fposmod(p.x*.33+p.y*.17,TAU))
	return mark

# 只认同一拍已收到 rush 的起落对，不覆盖其他英雄或读档中的通用闪现。
func claim_blink(fx)->bool:
	var art=_owner.get_ref()
	if not art:return false
	for s in strokes:
		if s.kind!=RUSH or s.claimed or art.stage.clock-s.born>.2:continue
		if s.start.is_equal_approx(fx.start_w) and s.end.is_equal_approx(fx.end_w):
			s.claimed=true
			return true
	return false

func duel(fx)->bool:
	var art=_owner.get_ref()
	if not art or not is_instance_valid(fx.source) or not is_instance_valid(fx.target):return false
	if fx.source.key!="lin_chong":return false
	var d:=Duel.new()
	d.source=weakref(fx)
	duels.append(d)
	_duel_marks(art,d)
	return true

func _duel_marks(art,d:Duel)->bool:
	var fx=d.source.get_ref()
	var left=d.left.get_ref() if d.left else null
	var right=d.right.get_ref() if d.right else null
	if not fx or fx.is_queued_for_deletion() or fx.t<=.0 or not is_instance_valid(fx.source) or not is_instance_valid(fx.target) or fx.source.hp<=.0 or fx.target.hp<=.0:
		for mark in [left,right]:
			if mark:mark.queue_free()
		return false
	var a:SagaUnit=fx.source
	var b:SagaUnit=fx.target
	var show_a:bool=art.host.in_sight(a)
	var show_b:bool=art.host.in_sight(b)
	if show_a and not left:
		left=_paint(art,Brush.DUEL,a.position,Color("f4bf69"),fx.t,1.36,a)
		if left:
			d.left=weakref(left)
			d.left_foot=Vector2.INF
	if show_b and not right:
		right=_paint(art,Brush.DUEL,b.position,Color("e47049"),fx.t,1.43,b)
		if right:
			d.right=weakref(right)
			d.right_foot=Vector2.INF
	if show_a and left:d.left_foot=_plant(art,left,a,d.left_foot)
	if show_b and right:d.right_foot=_plant(art,right,b,d.right_foot)
	# 对手离开视野后保留上次目视朝向，不用枪锋暴露行踪。
	if show_a and show_b:
		var dir:=a.position.direction_to(b.position)
		if not dir.is_zero_approx():
			if left:left.mat.set_shader_parameter("vector",Vector3(dir.x,.0,dir.y))
			if right:right.mat.set_shader_parameter("vector",Vector3(-dir.x,.0,-dir.y))
	return true

# 点将的两枚枪锋伸出脚边约 1.8 米。按各自脚下的坡面只修正高度，
# 水平朝向与投影尺寸不动。脚步停住后不必重复采地形。
func _plant(art,mark,unit:SagaUnit,previous:Vector2)->Vector2:
	const R:=1.84
	var figure=art.stage.people.get(unit.entity_id)
	var foot:Vector3=figure.global_position if is_instance_valid(figure) else art.host.region.world(unit.position)
	var p:=Vector2(foot.x,foot.z)
	if p.distance_squared_to(previous)<.01:return previous
	var east:float=art._at((p+Vector2.RIGHT*R)*16.).y
	var west:float=art._at((p+Vector2.LEFT*R)*16.).y
	var south:float=art._at((p+Vector2.DOWN*R)*16.).y
	var north:float=art._at((p+Vector2.UP*R)*16.).y
	var dx:=clampf((east-west)/(2.*R),-.5,.5)
	var dz:=clampf((south-north)/(2.*R),-.5,.5)
	mark.basis=Basis(Vector3(1.,dx,.0),Vector3.UP,Vector3(.0,dz,1.))
	mark.lift=clampf(maxf(east+west,south+north)*.5-foot.y-.054,.0,.26)
	return p

func _add(art,kind:int,actor:int,p:Vector2,to:Vector2,life:float,height:=1.07)->Stroke:
	if strokes.size()>=LIMIT:strokes.pop_front()
	var s:=Stroke.new()
	s.kind=kind
	s.actor=actor
	s.start=p
	s.end=to
	s.born=art.stage.clock
	s.life=life
	s.height=height
	s.seed=fposmod(actor*.73+p.x*.29+to.y*.21+s.born*2.3,TAU)
	strokes.append(s)
	return s

func event(key:String,unit:SagaUnit,p:Vector2,data:Dictionary)->bool:
	if unit.key!="lin_chong" or not _owner:return false
	var art=_owner.get_ref()
	if not art:return false
	var body=art.stage.people.get(unit.entity_id)
	var to:Vector2=data.target
	var id:=unit.entity_id
	match key:
		"ability":
			match String(data.id):
				"lin_thrust":
					# 破阵的终点由战斗层按固定枪程修正，近身点选也使用该终点。
					var thrust:=_add(art,THRUST,id,p,to,.72)
					_thrust(art,thrust)
				"lin_sweep":
					var life:=maxf(.01,unit._lin_guard_t)
					var facing:=Vector3.FORWARD
					if is_instance_valid(body):facing=Vector3(sin(body.heading),.0,cos(body.heading))
					_paint(art,Brush.STAND,p,Color("a3c2cb"),life,1.03,unit,.0,facing)
					_add(art,GUARD,id,p,p,life)
				"lin_chrono":
					# 点将先发出 rush，后发出 ability。只留一次突进。
					pass
				_:return false
		"rush":
			if is_instance_valid(body):body.rush(p,DASH)
			_thrust(art,_add(art,RUSH,id,p,data.end,.86))
		"counter":
			if is_instance_valid(body):body.counter("lin_counter",to)
			var counter:=_add(art,COUNTER,id,p,to,.68)
			_thrust(art,counter)
			_impact(art,counter,.96)
		"spear_stack":
			# 点将提速后两击可短于提示寿命。新层数或满势结算立刻撤掉同一人的旧读数。
			if _badges.has(id):
				var previous=_badges[id].get_ref()
				_badges.erase(id)
				if previous:
					previous.hide()
					previous.queue_free()
			if data.proc and is_instance_valid(body):body.counter("lin_finish",to)
			var victim:SagaUnit=data.victim
			if not is_instance_valid(victim) or victim.garrisoned or victim.story_outcome in ["retreated","embarked"]:return true
			if victim.hp>.0 and not art.host.in_sight(victim):return true
			if victim.faction==SagaUnit.FACTION_GUAN and (victim._invis_t>.0 or victim.hidden_in_reeds):return true
			var height:=1.57 if victim.is_cavalry else 1.07
			var strike:=_add(art,FINISH if data.proc else STACK,id,p,to,.55 if data.proc else .22,height)
			if data.proc:_impact(art,strike,1.19)
			else:
				var badge=_paint(art,Brush.STACK,to,STEEL,.66,.9,victim,height+.79,Vector3.FORWARD,1.,data.stacks)
				if badge:_badges[id]=weakref(badge)
		_:return false
	return true

func _impact(art,s:Stroke,size:float)->void:
	if not art.host.seen(s.end):return
	var dir:=s.start.direction_to(s.end)
	var axis:=Vector3.FORWARD if dir.is_zero_approx() else Vector3(dir.x,.0,dir.y)
	var mark=_paint(art,Brush.SPARK,s.end-dir*4.6,BRASS,.35,size,null,s.height,axis)
	if mark and s.kind==FINISH:s.wind=weakref(mark)

func _thrust(art,s:Stroke)->void:
	var host=art.host
	var p:=s.start
	var to:=s.end
	if not host.seen(p) or p.distance_squared_to(to)<1.:return
	var end:=to
	if host.battle.fog:
		# 不用整段枪影跨越一格未知地形。
		var n:=clampi(ceili(p.distance_to(to)/8.),1,96)
		end=p
		for i in range(1,n+1):
			var q:=p.lerp(to,float(i)/n)
			if not host.seen(q):break
			end=q
	if p.distance_squared_to(end)<1.:return
	var delta:Vector3=art._at(end,1.)-art._at(p,1.)
	var rush:=s.kind==RUSH
	var power:=2. if rush else (1. if s.kind==COUNTER else .0)
	var mark=_paint(art,Brush.THRUST,p,BRASS if rush else STEEL,.32 if rush else .38,1.,null,.78 if rush else 1.08,delta,power)
	if mark and not rush:s.wind=weakref(mark)

func tick()->void:
	if strokes.is_empty() and duels.is_empty() and _badges.is_empty() and (not dust or dust.shown==0):return
	var art=_owner.get_ref()
	if not art:
		strokes.clear()
		duels.clear()
		_badges.clear()
		dust=null
		return
	for id in _badges.keys():
		if not _badges[id].get_ref():_badges.erase(id)
	for i in range(duels.size()-1,-1,-1):
		if not _duel_marks(art,duels[i]):duels.remove_at(i)
	var now:float=art.stage.clock
	for i in range(strokes.size()-1,-1,-1):
		var s:=strokes[i]
		var age:=maxf(.0,now-s.born)
		if age>=s.life:
			strokes.remove_at(i)
			continue
		var figure=art.stage.people.get(s.actor)
		if is_instance_valid(figure) and is_instance_valid(figure.u):
			if s.kind==GUARD and (figure.u._lin_guard_used or figure.u._lin_guard_t<=.0):
				strokes.remove_at(i)
				continue
			if figure.is_visible_in_tree() and figure.body and art.host.in_sight(figure.u):
				_edge(art,s,figure.body.rig,age)
			else:s.last=Vector3.INF
		if s.kind in [THRUST,RUSH,COUNTER,FINISH]:_wake(art,s,age)
		if s.kind in [COUNTER,STACK,FINISH]:_sparks(art,s,age)
	if dust:dust.commit()

func _scale(art,at:Vector3)->float:
	return clampf(art.stage.eye.global_position.distance_to(at)/21.,1.,1.78)

# 取实体枪网格上的握点与刃尖，和演武场 study.gd 相同的绑定空间。
func _edge(art,s:Stroke,rig:Skeleton3D,age:float)->void:
	const GRIP:=Vector3(-.367,.845,.148)
	const SHAFT:=Vector3(-.106,-.612,.785)
	var bone:=rig.find_bone("Ritual")
	if bone<0:return
	var pose:=rig.global_transform*rig.get_bone_global_pose(bone)*rig.get_bone_global_rest(bone).affine_inverse()
	var tip:=pose*(GRIP+SHAFT.normalized()*1.469)
	var shaft:=(pose.basis*SHAFT).normalized()
	if not art.host.seen(Vector2(tip.x,tip.z)*16.):
		s.last=Vector3.INF
		return
	var power:=1.-smoothstep(.1,minf(.32,s.life),age)
	if s.kind==GUARD:power=(.39+.61*pow(.5+.5*cos(age*8.),7.))*smoothstep(.0,.14,s.life-age)
	if s.kind==STACK:power*=.54
	if power<.01:return
	var tint:=BRASS if s.kind in [RUSH,FINISH] else STEEL
	var zoom:=_scale(art,tip)
	if s.wind:
		var mark=s.wind.get_ref()
		if mark:mark.mat.set_shader_parameter("blade",tip-mark.global_position)
	art._line(tip-shaft*.44,tip,.046*zoom,tint,1.06,.68*power)
	art._line(tip-shaft*.21,tip+shaft*.079,.024*zoom,EDGE,1.61,power)
	art._orb(tip,EDGE,.094*zoom*power,1.73,.84)
	# 光只沿真枪刃口掠过。侧向短反光与杆身垂直，迎面挑刺也能看见。
	var crosswise:=shaft.cross(art.stage.eye.global_basis.z).normalized()
	var glint:=sin(minf(1.,age/.23)*PI)*power
	if glint>.08:
		var spot:=tip-shaft*.24*(1.-glint)
		for side in [-1.,1.]:
			art._line(spot+crosswise*(.25*zoom*glint*side),spot,.024*zoom,EDGE,1.6,glint*.78)
	# 时间常数固定，帧率变化时拖影不随每帧位移量缩短。
	if s.last.is_finite() and tip.distance_squared_to(s.last)<12.:
		var tail:=tip.move_toward(s.last,1.31)
		if art.host.seen(Vector2(tail.x,tail.z)*16.):
			art._line(tail,tip,.087*zoom,tint,.8,power*.69)
			art._line(tail-shaft*.19,tip-shaft*.17,.046*zoom,tint,.61,power*.35)
		s.last=s.last.lerp(tip,1.-exp(-21.*maxf(.0,age-s.sample)))
	else:s.last=tip
	s.sample=age

func _sparks(art,s:Stroke,age:float)->void:
	if not art.host.seen(s.end) or not art.stage.eye.contains(s.end,48.):return
	var minor:=s.kind==STACK
	var count:=(4 if minor else 13)+int(art.host.quality)*(1 if minor else 4)
	var at:Vector3=art._at(s.end,s.height)
	var zoom:=_scale(art,at)
	var dir:=s.start.direction_to(s.end)
	var forward:=Vector3(dir.x,.0,dir.y)
	var side:=Vector3(-dir.y,.0,dir.x)
	var t:=age+.028
	if not minor:
		# 从受击表面爆出的窄亮口，随碎屑冷却。略偏向来枪一侧以免被躯干全遮住。
		at-=forward*.29
		var intensity:=1.-smoothstep(.055,.258,t)
		art._orb(at,EDGE,.205*intensity*zoom,1.84,.83)
		art._line(at-forward*(.74*intensity),at,.064*zoom,EDGE,1.5,intensity)
		art._line(at-Vector3.UP*(.41*intensity),at+Vector3.UP*(.53*intensity),.037*zoom,BRASS,1.38,intensity)
	for i in count:
		var a:=s.seed+2.39996*i
		var k:=.5+.5*sin(a*3.1)
		var life:=(.11+.11*k) if minor else (.23+.2*k)
		if t>=life:continue
		var v:=(forward*(-1.4+5.67*k)+side*(sin(a)*4.74)+Vector3.UP*(1.48+4.33*cos(a)))*(.62 if minor else 1.)
		var hot:=1.-smoothstep(.052,life,t)
		var head:=at+v*t-Vector3.UP*(6.6*t*t)
		if head.y<at.y-1.:continue
		if art.host.battle.fog and not art.host.seen(Vector2(head.x,head.z)*16.):continue
		var tail:=head-(v-Vector3.UP*(13.2*t))*minf(t,.057+.054*k)
		var width:=(.013+.013*k if minor else .015+.017*k)*zoom
		var copper:=Color("dd652f").lerp(BRASS,hot*(.4+.6*k))
		art._line(tail,head,width,copper.lerp(EDGE,hot*.21),1.34,hot)
		if not minor and i%3==0:art._orb(head,EDGE,.051*zoom*hot,1.7,hot)

func _wake(art,s:Stroke,age:float)->void:
	var dir:=s.start.direction_to(s.end)
	var length:=s.start.distance_to(s.end)/16.
	var dash:=s.kind==RUSH
	var finish:=s.kind==FINISH
	var beat:=DASH if dash else (.145 if s.kind==THRUST else .105)
	var count:=clampi(ceili(length*(1.11+.53*art.host.quality)),6,32)
	if length<.15:
		if not dash:return
		dir=Vector2.RIGHT
	if finish:count=4
	# 抬脚与顿枪处成对掀起蓬尘，中间留出被枪风分开的细沟。
	var extra:=8 if dash else (2 if finish else 4)
	count+=extra
	for i in count:
		var final_pair:=i>=count-extra
		var u:=float(i)/float(count-extra)
		if final_pair:u=1. if i<count-extra/2 or finish else .0
		# 和人物及前锋同步做二次减速，落点处才产生制动尘。
		var t:=age+.012-(.0 if finish else beat*(1.-sqrt(1.-u)))
		if t<=.0:continue
		var a:=s.seed+float(i)*2.39996
		var k:=.5+.5*cos(a*3.7)
		var duration:=(.44+.23*k) if dash else (.36+.22*k)
		if finish:duration*=.83
		var phase:=t/duration
		if phase>=1.:continue
		var side:=1. if i%2 else -1.
		var drift:=(1.-exp(-5.*t))*(6.+8.*k)*(1.36 if dash or final_pair else 1.)
		var p:=s.start.lerp(s.end,u)+dir.orthogonal()*side*(1.9+2.9*k+drift)
		p+=dir*((6.3 if final_pair else 2.4)*sin(a)+t*(4.+11.*k))
		if not art.host.seen(p) or not art.stage.eye.contains(p,62.):continue
		var point:Vector3=art._at(p,.05+(.19+.36*k)*sqrt(phase))
		_puff(art,point,phase,a,k)
		if t<.19 and (dash or i%3==0):
			var from:=point-Vector3(dir.x,.0,dir.y)*minf(.86,t*8.7)
			art._line(from,point,.034,BRASS if dash else STEEL,.27,.57*(1.-t/.19))
		if t<.39 and i%3!=1:
			var chip:Vector3=art._at(p,.031+maxf(.0,(1.31+2.33*k)*t-8.7*t*t))
			var size:=(.048+.102*k)*(1.-smoothstep(.19,.39,t))
			var turn:=Basis(Vector3(dir.x,.0,dir.y),a+t*(14.+k*12.))*Basis(Vector3.UP,a)*Basis.from_scale(Vector3(1.,.62,1.37)*size)
			var earth:=Color("4f3626").lerp(Color("886841"),k)
			if i%2==0:art.crystals.put(chip,turn.scaled(Vector3.ONE*.57),earth,1.,.0)
			else:art.rocks.put(chip,turn,earth,1.,.0)

# 复用裂地扬尘的噪声着色器，逐粒按可见格提交。无需另起发射器或计时节点。
func _puff(art,at:Vector3,phase:float,spin:float,k:float)->void:
	if not dust:
		var sheet:=QuadMesh.new()
		sheet.size=Vector2(2.57,1.78)
		dust=Craft.Pool.new(art,sheet,Breath,76)
	if dust.count>=dust.maximum:return
	var alpha:=smoothstep(.0,.094,phase)*(1.-smoothstep(.34,1.,phase))
	var index:=dust.count
	dust.put(at,Basis.IDENTITY,Color(.54+k*.45,.77+.23*k,.38,alpha),phase,spin)
	dust.mesh.set_instance_custom_data(index,Color(phase,spin,1.,.0))
