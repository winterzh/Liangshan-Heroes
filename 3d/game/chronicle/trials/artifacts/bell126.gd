extends Node3D
## 暮鼓晨钟、空谷三响、霹雳钉。只消费闯关符文确认过的埋设与引爆事件。
## 命中坐标固定。延迟只决定蓄势进度，不能用显示帧代替 burst。
const Board=preload("res://chronicle/trials/level.gd")
const Craft=preload("res://chronicle/effects/craft.gd")
const Bell=preload("res://chronicle/trials/artifacts/bell_foundry126.gd")
const Nail=preload("res://chronicle/trials/artifacts/thunderpin126.gd")
const METAL=preload("res://chronicle/trials/artifacts/bell_bronze126.gdshader")
const PAD=preload("res://chronicle/trials/artifacts/bell_imprint126.gdshader")
const CURRENT=preload("res://chronicle/trials/artifacts/thunderpin_arc126.gdshader")
const PITS=preload("res://materials/patina.png")
const GRAIN=preload("res://materials/hill_grain.png")
const UP:=Vector3.UP
const LIMIT:=72
const TAIL:=.654

class Impression:
	var point:Vector2
	var base:Vector3
	var caster:SagaUnit
	var side:Vector3
	var front_turn:=1.
	var delay:float
	var radius:float
	var seed:float
	var pin:bool
	var hanging:=false
	var clearance:=Vector3.ZERO
	var wet:=.0
	var age:=.0
	var flash:=-1.
	var abort:=.0

# 每种曲面只有一组实例。颜色留给原网格，四个实例量传蓄势、爆震、烧蚀和纹理起点。
class Tray:
	extends Craft.Pool
	func push(p:Vector3,axis:Basis,state:Color)->void:
		if count>=maximum:
			overflow+=1
			return
		mesh.set_instance_transform(count,Transform3D(axis,p))
		mesh.set_instance_custom_data(count,state)
		count+=1

static var _forms:={}
var _host
var _mobile:=false
var _active:Array[Impression]=[]
var _trays:Array[Tray]=[]
var _bell:Tray
var _simple:Tray
var _pin:Tray
var _low_pin:Tray
var _pad:Tray
var _metal:Tray
var _arc:Tray
var _lamps:Array[OmniLight3D]=[]
var _lit:=0

func bind(host)->void:
	_host=host
	_mobile=OS.has_feature("mobile") or RenderingServer.get_current_rendering_method()=="mobile"
	# 未携带这两位主将的队伍不需要构造法器。
	var room=host.get_parent()
	if room and "heroes" in room and ("lu_zhishen" in room.heroes or "qin_ming" in room.heroes):
		_prepare()

func _tray(label:String,form:Mesh,shader:Shader,capacity:int)->Tray:
	var tray:=Tray.new(self,form,shader,capacity)
	tray.group.name=label
	if shader!=CURRENT:tray.group.material_override.set_shader_parameter("grain",GRAIN)
	if shader==METAL:
		tray.group.material_override.set_shader_parameter("pits",PITS)
		for i in capacity:tray.mesh.set_instance_color(i,Color.WHITE)
	if shader==PAD:tray.group.material_override.render_priority=-2
	if shader==CURRENT:
		tray.group.extra_cull_margin=.47
		tray.group.material_override.render_priority=2
	_trays.append(tray)
	return tray

func _prepare()->void:
	if _bell or DisplayServer.get_name()=="headless":return
	if _forms.is_empty():
		var sheet:=PlaneMesh.new()
		sheet.size=Vector2.ONE*2.
		_forms={"simple":Bell.new().bell(false),"pin":Nail.new().pin(false),
			"flake":Bell.new().flake(),"arc":Nail.new().fork(),"pad":sheet}
		if not _mobile:
			_forms.bell=Bell.new().bell(true)
			_forms.stud=Nail.new().pin(true)
	_simple=_tray("远钟",_forms.simple,METAL,LIMIT)
	_simple.group.extra_cull_margin=.46
	_low_pin=_tray("远钉",_forms.pin,METAL,LIMIT)
	_low_pin.group.extra_cull_margin=.46
	_bell=_simple
	_pin=_low_pin
	if not _mobile:
		_bell=_tray("莲钟",_forms.bell,METAL,12)
		_bell.group.extra_cull_margin=.46
		_pin=_tray("雷钉",_forms.stud,METAL,12)
		_pin.group.extra_cull_margin=.46
		for tray in [_bell,_pin]:tray.group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		for i in 2:
			var light:=OmniLight3D.new()
			light.name="回光%d"%i
			light.hide()
			light.shadow_enabled=false
			light.light_indirect_energy=.0
			light.omni_attenuation=1.46
			add_child(light)
			_lamps.append(light)
	_pad=_tray("落印",_forms.pad,PAD,LIMIT)
	_metal=_tray("铜屑",_forms.flake,METAL,144)
	_arc=_tray("弧光",_forms.arc,CURRENT,112)

func manifest(kind:String,point:Vector2,data:Dictionary)->void:
	if not is_instance_valid(_host) or _host.released:return
	if kind not in ["bell","thunderpin","valley"] or not point.is_finite():return
	var phase:String=data.get("phase","")
	if phase not in ["plant","burst"] or not _host.cues.seen(point):return
	_prepare()
	if not _bell:return
	var pin:=kind=="thunderpin"
	var suspended:=kind=="valley"
	var caster:SagaUnit=data.get("caster")
	if phase=="burst":
		for mark in _active:
			if mark.pin==pin and mark.hanging==suspended and mark.flash<.0 and mark.point==point and mark.caster==caster:
				mark.flash=.0
				mark.age=mark.delay
				mark.abort=.0
				return
	if _active.size()>=LIMIT:return
	var m:=Impression.new()
	m.pin=pin
	m.hanging=suspended
	m.point=point
	m.caster=caster
	m.base=_host.region.world(point)
	# 复用本关浅渠的水深和桥面排除区。只查原落点一次，不跟着已走开的敌人。
	if _host.wading:
		m.wet=_host.wet_steps.depth(Vector2(m.base.x,m.base.z))
	m.radius=clampf(float(data.get("radius",54.))/Board.SCALE,.5,5.)
	m.delay=maxf(.034,float(data.get("delay",.5)))
	# 朝向只在落点瞬间选一次，留出正对镜头的脚踝。转动镜头不会带动铜钟或钉身。
	m.seed=float(posmod(hash(point),16381))/16381.
	var edge:Vector3=_host.eye.global_basis.x
	edge.y=.0
	edge=edge.normalized()
	m.side=edge.rotated(UP,(m.seed-.5)*.64)*(-1. if sin(m.seed*61.83)<0. else 1.)
	# 同一排两人的脚边可能只隔一米，优先将两件法器分挂两侧。
	var front:=m.base+m.side*.57
	var other:=m.base-m.side*.57
	var gap:=.74
	var spare:=.74
	if is_instance_valid(caster):
		var caster_at:Vector3=_host.region.world(caster.position)
		gap=minf(gap,caster_at.distance_squared_to(front))
		spare=minf(spare,caster_at.distance_squared_to(other))
	for seen in _active:
		if m.base.distance_squared_to(seen.base)>4.:continue
		var near:=seen.base+seen.side*.57
		gap=minf(gap,near.distance_squared_to(front))
		spare=minf(spare,near.distance_squared_to(other))
	if spare>gap:m.side=-m.side
	if suspended and is_instance_valid(caster):
		# 只在起手时避开主将的屏幕轮廓。转镜、换将和追击都不会带着钟飘走。
		var center:=m.base+UP*3.68
		var body:Vector3=_host.region.world(caster.position)+UP*1.35
		var dx:=edge.dot(center-body)
		var dy:float=absf(_host.eye.global_basis.y.dot(center-body))
		m.clearance=edge*(1. if dx>=0. else -1.)*clampf(1.84-absf(dx),.0,1.32)*(1.-smoothstep(1.62,2.98,dy))
	if pin and UP.cross(m.side).dot(_host.eye.global_basis.z)<.0:m.front_turn=-1.
	if phase=="burst":
		m.age=m.delay
		m.flash=.0
	_active.append(m)

func clear()->void:
	_active.clear()
	_lit=0
	for tray in _trays:tray.commit()
	for lamp in _lamps:lamp.hide()

func tick(dt:float)->void:
	if _active.is_empty() or not is_instance_valid(_host) or _host.released:return
	var low:bool=_mobile or _host.quality==0
	var overview:bool=_host.eye.radius>48.
	var count:=_active.size()
	var busy:=count>12 or overview
	# 单钟能看清开莲。人群中的光痕先收窄，越过远景阈值时不骤变大小。
	var density:=maxf(smoothstep(2.,14.,float(count)),smoothstep(37.,48.,_host.eye.radius))
	var detail:=0 if low or overview else (6 if busy else 12)
	var chips:=floori((74. if low else 144.)/count)
	var sparks:=56 if low else 112
	_lit=0
	for i in range(count-1,-1,-1):
		var m:=_active[i]
		if m.flash<.0 and (m.age>m.delay+.08 or not is_instance_valid(m.caster) or m.caster.hp<=.0):
			m.abort+=dt*7.
		if m.abort>=1. or m.flash>=TAIL:
			_active.remove_at(i)
			continue
		if _host.eye.contains_effect(m.base,m.base,m.radius,5.) and _host.cues.seen(m.point):
			var rich:=detail>0
			var scale:=lerpf(.971+.058*m.seed,.735+.122*m.seed,density)
			var t:=clampf(m.age/m.delay,.0,1.)
			var weight:=(1.-.54*density)*(1.-m.abort)
			var force:=exp(-13.*m.flash) if m.flash>=.0 else .0
			var burn:=maxf(m.abort,smoothstep(.021,.196,m.flash))
			# 同步炸开的法器平分剩余弧光，避免一排前几只占满整批。
			var budget:=_arc.count+ceili(float(sparks-_arc.count)/(i+1))
			if m.flash<.208:
				if rich:detail-=1
				if m.pin:_nail(m,t,scale,weight,force,burn,rich,budget)
				elif m.hanging:_suspended(m,t,weight,force,burn,rich)
				else:_bowl(m,t,scale,weight,force,burn,rich)
			if m.flash>=.0:
				if m.flash<.409:
					var span:=m.radius*(.86-.4*density)
					var state:=Color(1.,.048+m.flash*2.31,float(m.pin)+.4*m.wet,weight)
					_pad.push(m.base+UP*.092,Basis(UP,m.seed*TAU).scaled(Vector3(span,1.,span)),state)
				_break(m,weight,mini(chips,3 if busy else (5 if low else 10)),budget)
		m.age+=dt
		if m.flash>=.0:m.flash+=dt
	for i in range(_lit,_lamps.size()):_lamps[i].hide()
	for tray in _trays:tray.commit()

func _light(m:Impression,p:Vector3,energy:float)->void:
	energy*=1.-smoothstep(.059,.198,m.flash)
	if _lit>=_lamps.size() or energy<.09:return
	if _lit>0 and p.distance_squared_to(_lamps[0].position)<4.:return
	var light:=_lamps[_lit]
	_lit+=1
	light.position=p
	light.light_color=Color("79cbff") if m.pin else Color("ffb250")
	light.light_energy=energy
	light.omni_range=1.72+minf(energy,2.)*.49
	light.show()

# 空谷的三口钟与筑墙处重合。高悬在尘土上方，按各自的命中拍垂落，地面投印不漂移。
func _suspended(m:Impression,u:float,weight:float,force:float,burn:float,rich:bool)->void:
	var lift:=smoothstep(.0,.111,m.age)
	var left:=maxf(.0,m.delay-m.age)
	var drop:=1.-clampf(left/.176,.0,1.)
	var time:=maxf(.0,m.flash)
	var recoil:=sin(time*23.)*exp(-7.*time)
	var swing:=sin(m.age*9.7+m.seed*.81)*.132*(1.-drop)
	var tip:=swing-.111*drop+.34*recoil
	var scale:=(1.85-.225*m.clearance.length())*(.24+.76*lift)
	var fall:=drop*drop
	var height:=lerpf(2.82+.14*sin(m.age*13.+m.seed),.83,fall)+.62*recoil
	var base:=m.base+UP*height+m.side*(.12+tip*.67)+m.clearance*(1.-.92*fall)
	var pose:=Basis(m.side.cross(UP),tip)*Basis(UP,m.seed+.32*lift)
	if burn<1.:
		var tray:=_bell if rich else _simple
		tray.push(base,pose.scaled(Vector3.ONE*scale),Color(2.+u,force,-m.abort if m.abort>.0 else burn,m.seed))
	if m.flash<.0:
		var ring:=1.62+.23*lift+.36*drop
		_pad.push(m.base+UP*.096,Basis(UP,m.seed*TAU).scaled(Vector3.ONE*ring),Color(u,.0,.4*m.wet,weight))
	if rich:_light(m,base+UP*.51,(.51+u*.64+3.12*force)*lift)

func _bowl(m:Impression,u:float,size:float,weight:float,force:float,burn:float,rich:bool)->void:
	var side:=m.side
	var hinge:=side.cross(UP)
	var lift:=smoothstep(.0,.24+.13*m.seed,u)
	var tap:=smoothstep(.72,1.,u)
	var swing:=sin(9.4*u-.81+1.52*m.seed)*(.26-.117*u)+.054
	var t:=maxf(.0,m.flash)
	var recoil:=sin(26.*t)*exp(-6.1*t)
	# 钟身在脚旁回摆，最后压低内侧钟唇，使触地点对准埋设坐标。
	var offset:=lerpf(.596+.077*sin(5.64*u)+.105*swing,.423,tap)
	var at:=m.base+side*(size*(offset+.206*recoil))
	var rise:=lerpf(.116+.221*sin(PI*u)+.083*absf(swing)-.132*(1.-lift),.099,tap)
	var base:=at+UP*(size*rise+.161*recoil)
	var pose:=Basis(hinge,lerpf(swing,.233,tap)-.463*recoil)
	pose*=Basis(UP,.33+m.seed*.61+.52*(1.-lift))
	var span:=size*(.33+.67*lift)
	if burn<1.:
		var tray:=_bell if rich else _simple
		tray.push(base,pose.scaled(Vector3.ONE*span),Color(u,force*weight,-m.abort if m.abort>.0 else burn,m.seed))
	if m.flash<.0:
		var shadow:=at.lerp(m.base,.87*smoothstep(.61,1.,u))
		_pad.push(shadow+UP*.087,Basis(UP,m.seed*TAU).scaled(Vector3.ONE*1.19*size),Color(u,.0,.4*m.wet,weight))
	if rich:_light(m,at+UP*.38,(.23+.47*u*u+3.17*force)*weight)

func _nail(m:Impression,u:float,size:float,weight:float,force:float,burn:float,rich:bool,budget:int)->void:
	var impact:=.213+.053*m.seed
	var drop:=clampf(u/impact,.0,1.)
	var settle:=maxf(.0,u-impact)
	var tremor:=.132*sin(36.*settle)*exp(-11.*settle)
	var angle:=.697+.092*m.seed+tremor
	var shaft:=UP*cos(angle)+m.side*sin(angle)
	var right:=m.side.cross(UP)
	var spin:=m.seed*1.26-.53+1.04*(1.-drop)+tremor*1.34
	var pose:=Basis(right,shaft,right.cross(shaft))*Basis(UP,spin)
	var flight:=1.03*(1.-drop*drop)-.228+.057*sin(29.*settle)*exp(-11.*settle)
	flight-=.253*smoothstep(.0,.052,m.flash)
	var base:=m.base+shaft*(flight*size)
	var head:=base+shaft*(Nail.HEAD*size)
	var charge:=.32+.55*u+.13*cos(21.*u)
	if burn<1.:
		var tray:=_pin if rich else _low_pin
		tray.push(base,pose.scaled(Vector3.ONE*size),Color(charge,force*weight,-m.abort if m.abort>.0 else burn,m.seed))
	if m.flash<.0:
		_pad.push(m.base+UP*.089,Basis(UP,m.seed*TAU).scaled(Vector3.ONE*1.11*size),Color(u,.0,1.+.4*m.wet,weight))
		if drop<1. and _arc.count<budget:
			_trace(head,head+shaft*(.39+drop*.73),.084,weight*(.13+.51*drop),m.seed+u,true)
		elif drop>=1.:
			for i in (2 if rich else 1):
				if _arc.count>=budget:break
				# 低档只留入镜时朝前的一枝。转镜时仍守住钉帽和原地缝。
				var turn:=m.front_turn*((.85+.21*m.seed) if i==0 else (-1.71-.31*m.seed))
				var d:=m.side.rotated(UP,turn)
				var end:=m.base+d*((.43+.54*charge)*size)+UP*.086
				_trace(head,end,.096,weight*(.43+.48*charge),m.seed+2.1*u+i,true,i==1)
	elif m.flash<.114 and _arc.count<budget:
		_trace(head+shaft*(m.flash*5.8),m.base+UP*.073,.18,force*weight*1.36,m.seed+4.*m.flash,true)
	if rich:_light(m,head+UP*.133,(.173+.57*charge+3.83*force)*weight)

func _trace(a:Vector3,b:Vector3,width:float,intensity:float,seed:float,pin:bool,mirror:=false)->void:
	var z:=b-a
	if z.length_squared()<.0001:return
	var normal:=z.normalized()
	var guide:=UP.lerp(_host.eye.global_basis.z,.73) if pin else UP
	var x:=normal.cross(guide).normalized()
	if x.is_zero_approx():x=normal.cross(Vector3.RIGHT).normalized()
	if mirror:x=-x
	var y:=normal.cross(x)
	var reach:=minf(1.,z.length()*.79)
	_arc.push(a,Basis(x*reach,y*reach,z),Color(width,intensity,seed,float(pin)))

func _break(m:Impression,weight:float,n:int,budget:int)->void:
	var time:=m.flash
	if time<.234:
		var reach:=smoothstep(.0,.141,time)
		var k:=1.-smoothstep(.037,.234,time)
		var amount:=mini(n,5 if m.pin else 3)
		for i in amount:
			if _arc.count>=budget:break
			var direction:=m.side.rotated(UP,TAU*i/amount+.263*sin(17.*i+m.seed*3.6))
			var length:=m.radius*(.27+.411*reach)*(.79+.16*cos(5.*i+m.seed))
			var start:=m.base+UP*.13
			var end:=start+direction*length+UP*.049
			if not m.pin:
				start+=direction*(.19*length)
				end+=UP*(.18*k+.13*reach)
			_trace(start,end,.112 if m.pin else .104,k*weight,m.seed+time*3.4+i,m.pin,m.pin and i%2==1)
	for i in n:
		var angle:=2.39996323*i+TAU*m.seed
		var rand:=.5+.5*sin(4.71*angle+1.54)
		var spray:=m.wet>.19 and i%3==2
		var duration:=(.212+.149*rand) if spray else (.284+.217*rand)
		var age:=time-.012*(i%3)
		if age<.0 or age>duration+(.0 if spray else .127):continue
		var t:=minf(1.,age/duration)
		var bounce:=maxf(.0,(age-duration)/.127)
		var d:=Vector3(cos(angle),.0,sin(angle))
		var velocity:=d*m.radius*(.239+.17*rand+.083*sin(angle*2.91))
		var start:=m.side*.24 if m.pin else d*.27
		var lift:=.341 if m.pin else .167
		var thrust:=3.27*(.43+.67*rand)
		if spray:
			velocity*=.812
			lift=.016
			thrust*=.54+.24*m.wet
		var height:=(lift+thrust*t)*(1.-t)+.237*bounce*(1.-bounce)
		var p:=m.base+start+velocity*(t+.14*bounce)+UP*(.064+height)
		var roll:=Basis(UP,angle)*Basis(Vector3.RIGHT,angle+7.92*t+1.73*bounce)
		var size:=(.093+.163*rand)*(1.-bounce)*(.73+.27*weight)
		var hue:=(.572 if m.pin else .0)+rand*.417
		_metal.push(p,roll.scaled(Vector3.ONE*size),Color(1.-t,m.wet if spray else .0,.0,hue))
		if n>6 and i%4==0 and t>.046 and t<.61 and _arc.count<budget:
			var trail:=velocity+UP*(thrust*(1.-2.*t)-lift)
			_trace(p-trail*.133,p,.137,1.-t,m.seed+i*.38,m.pin and hue<.905)
