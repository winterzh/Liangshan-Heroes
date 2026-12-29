extends Node3D
## 原有兵器、印符和衣带合批。每一条牵引都取自结算过的两端，不驱动角色或产生额外命中。
const Cannon=preload("res://chronicle/trials/artifacts/cannon126.gd")
const Impact=preload("res://chronicle/trials/artifacts/impact126.gd")
const Fallout=preload("res://chronicle/trials/artifacts/general_fallout126.gd")
const Board=preload("res://chronicle/trials/level.gd")
const Link=preload("res://chronicle/effects/arts/hook84.gd")
const UP:=Vector3.UP
const BRONZE:=Color("dfa358")
const STEEL:=Color("91a1ad")
const GILT:=Color("ffda8d")
const GREEN:=Color("4cc7a6")
const SNOW:=Color("cefbff")
const BLUE:=Color("579de9")
const INK:=Color("385668")
const RED:=Color("dc5033")
const LIVE_LIMIT:=84
var _host
var _dust:=Fallout.new()
var _cannon:=Cannon.new()
var _impact:=Impact.new()
var _live:Array[Motion]=[]
var _marks:Dictionary={}
var _clock:=.0
var _jade:=preload("res://chronicle/trials/artifacts/blood_orbs139.gd").new()
var _orb_clock:=.0
var _show_orbs:=false
var _chains:=0
var _links:=0
var _begin_count:=0

class Motion:
	var kind:String
	var id:int
	var mark:int
	var begin:float
	var flight:float
	var seed:float
	var a:Vector3
	var z:Vector3
	var center:Vector3
	var dir:Vector3
	var featured:=false

func bind(host)->void:
	_host=host
	host.cues.rituals.company.add_fittings.connect(_submit)

func _new(kind:String,id:int,span:float,point:Vector3)->Motion:
	if _live.size()>=LIVE_LIMIT:_live.pop_front()
	var m:=Motion.new()
	m.begin=_host.battle.effect_clock
	m.flight=span
	m.kind=kind
	m.id=id
	m.center=point
	m.seed=float(posmod(id*113+roundi(m.begin*30.)*387,911))/911.
	_live.append(m)
	_begin_count+=1
	return m

func _make_mark(target:SagaUnit,owner:SagaUnit,p:Vector2,duration:float)->void:
	if target.hp<=.0 or not _host.in_sight(target,true):return
	var id:=target.entity_id
	var emblem:Motion=_marks.get(id)
	if not emblem:
		emblem=Motion.new()
		_marks[id]=emblem
	emblem.kind="registry"
	emblem.id=id
	emblem.mark=owner.entity_id
	emblem.flight=duration
	emblem.begin=_host.battle.effect_clock
	emblem.seed=fposmod(.172*id,1.)
	emblem.a=_host.region.world(p)
	emblem.z=Vector3(-9.,.0,.0)

func manifest(kind:String,p:Vector2,data:Dictionary)->void:
	if _host.released or not p.is_finite():return
	var at:Vector3=_host.region.world(p)
	var who:SagaUnit=data.caster
	match kind:
		"cleave":
			# 只给真实副目标留刃痕。保存落刀位置，致命一击也能完整播完。
			if not _host.cues.seen(p) or not who._trait_visible():return
			for victim:SagaUnit in data.targets:
				if not is_instance_valid(victim) or not victim._trait_visible():continue
				var hit:Vector3=_host.region.world(victim.position)
				if not _host.eye.contains_effect(at,hit,1.5,3.,2.):continue
				var cut:=_new(kind,victim.entity_id,.34,at)
				cut.a=at+UP*1.09
				cut.z=hit+UP*(1.55 if victim.is_cavalry else 1.01)
				cut.dir=(hit-at).slide(UP).normalized()
				if cut.dir.is_zero_approx():cut.dir=Vector3.RIGHT
		"lotus":
			var flower:=_new(kind,who.entity_id,2.4,at)
			flower.z=Vector3(data.radius/Board.SCALE,.0,.0)
		"supplies":
			_new(kind,who.entity_id,.69,at)
		"whirl":
			var curl:=_new(kind,who.entity_id,data.delay,at)
			curl.z=Vector3(data.radius/Board.SCALE,.0,.0)
		"thread","wake":
			var z:Vector3=_host.region.world(data.end)
			if at.distance_squared_to(z)<.04 or not _host.eye.contains_effect(at,z,1.8,3.,2.):return
			var slash:=_new(kind,who.entity_id,.42 if kind=="wake" else .36,at)
			slash.a=at+UP*(.27 if kind=="wake" else .96)
			slash.z=z+UP*(.57 if kind=="wake" else 1.14)
			slash.dir=(slash.z-slash.a).normalized()
		"registry":
			if is_instance_valid(data.target):_make_mark(data.target,who,p,data.delay)
		"summons":
			if _marks.has(data.id):_marks[data.id].z.x=_host.battle.effect_clock
		"halberd":
			var z:Vector3=_host.region.world(data.end)
			if at.distance_squared_to(z)<.04:return
			var m:=_new(kind,who.entity_id,.29,at)
			m.a=at+UP*1.05
			m.z=z+UP*.80
			m.dir=(m.z-m.a).normalized()
		"chains","stone","retreat","gust","phoenix":
			var sectors:=0
			var budget:=6 if _host.quality>0 else 4
			for row in data.contacts:
				var u:SagaUnit=row.unit
				if not is_instance_valid(u) or u.hp<=0. or not _host.in_sight(u,true):continue
				var dir:Vector2=row.origin.direction_to(row.at)
				if row.origin.distance_squared_to(row.at)<1.:continue
				# 复用百兽奔袭的落脚插值、偏步与拖痕。连续牵引采用刚才的显示位置。
				_host.battle.stampede_contact.emit(u,row.origin,row.at,dir,470.)
				var slide=_host.stampede.active(u)
				if not slide:continue
				slide.duration=clampf(.107+slide.meters*.023,.132,.238)
				var m:=_new(kind,u.entity_id,slide.duration+.128,at)
				m.mark=who.entity_id
				m.a=_host.region.world(slide.start)
				m.z=_host.region.world(slide.stop)
				m.dir=Vector3(dir.x,.0,dir.y)
				var sector:=posmod(roundi(dir.angle()*budget/TAU),budget)
				if (sectors & (1<<sector))==0:
					m.featured=true
					sectors|=1<<sector
			if kind=="stone":_new("beads",who.entity_id,.46,at)
			if kind in ["retreat","phoenix"]:_new("fire" if kind=="phoenix" else "shock",who.entity_id,.55,at)
		"powder":
			var shell:=_new(kind,who.entity_id,data.delay,at)
			shell.a=_host.region.world(data.start)
		"hatchets","guard","stomp","stride","crush","fuse","counter","undertow":
			var flash:=_new(kind,who.entity_id,.561 if kind in ["stomp","stride","crush","fuse"] else .405,at)
			flash.z=Vector3(data.radius/Board.SCALE,0.,.0)

func _body(id:int):
	var model=_host.people.get(id)
	return model if is_instance_valid(model) and model.visible and is_instance_valid(model.u) and model.u.hp>.0 else null

func _sigil(v,m:Motion,actor,t:float,light:bool)->void:
	var spent:=t*m.flight
	var k:=smoothstep(.0,.11,spent)*(1.-smoothstep(.91,1.,t))
	if k<.01:return
	var p:Vector3=actor.global_position
	var height:float=_host.dimensions(actor.u).y
	var camera:Basis=_host.eye.global_basis
	var swing:=sin(5.13*spent+TAU*m.seed)
	var flare:=tuft((_clock-m.z.x-.05)*3.8)
	var wide:=clampf(_host.eye.radius/26.,1.,1.59)
	var at:=p+UP*clampf(height*.78,.69,3.21)+camera.x*(.33+.033*swing)+camera.z*.32
	var height_k:=wide*(.76+.17*flare)*(.52+.48*k)
	var pose:=Basis(-camera.x,camera.z,camera.y).rotated(camera.x,.14+.19*swing).rotated(UP,.19*cos(spent*4.29+TAU*m.seed))
	v.prop("paper",at,pose.scaled(Vector3.ONE*height_k),Color("fff4cc"),k*.96)
	v.prop("coin",at+pose.z*height_k*.306+pose.y*.036,pose.scaled(Vector3.ONE*height_k*.31),GREEN,k)
	if not light:
		var foot:=at+pose.z*.209*height_k
		var knot:=foot-pose.x*.156+pose.y*.061
		v.cord(foot,knot,.054,RED,k,t)
		v.cord(knot,knot-pose.z*(height_k*.55)+pose.x*(.11*swing),.054,RED,k,t+.21)
	if flare>.012:
		v.puff(at,1.08*height_k,GILT,k*flare,0,flare)
		v.glow(at,.63*height_k,GREEN,k*flare,.88)

func tuft(x:float)->float:
	var a:=maxf(.0,1.-absf(x))
	return a*a

func _pull(v,m:Motion,t:float,light:bool)->void:
	var model=_body(m.id)
	if not model:return
	var age:=t*m.flight
	var knee:=smoothstep(.0,.09,age)
	var k:=(1.-smoothstep(.46,.95,t))
	var p:Vector3=model.global_position+UP*clampf(_host.dimensions(model.u).y*.595,.47,1.67)
	var side:=UP.cross(m.dir)
	var shade:=clampf(m.seed,.1,.9)
	if m.kind=="chains":
		# 内圈收紧时链环不穿过主人。只让各方向最靠外的一条链延伸到斧柄。
		var actor=_body(m.mark)
		if not actor:return
		var own:Vector3=actor.global_position+UP*.82
		var hand:=own.move_toward(p,.44)
		var n:=hand.distance_to(p)
		var anchor:=hand.move_toward(p,maxf(.0,n-.12))
		var bent:=side*(.67-1.34*m.seed)*(.18+.54*knee)-UP*(.09+.33*t)
		if m.featured and n>.38 and _chains<(5 if light else 9):
			_chains+=1
			var chain_start:=hand.lerp(anchor,smoothstep(.43,.78,t))
			Link.chain(v,chain_start,anchor,bent,.85 if light else .74,shade,STEEL,k,14 if light else 21)
			v.item("hook",anchor,(p-own).normalized(),.64,BRONZE,k,1.37+shade)
			_links+=1
		elif n>.47:
			var arc:=hand.lerp(anchor,.5)+bent*.61
			v.cord(hand,arc,.042,BRONZE.darkened(.54),.47*k,t)
			v.cord(arc,anchor,.039,STEEL.darkened(.59),.45*k,t)
		v.glow(anchor,.39,GILT,.84*(1.-knee),1.21)
	elif m.kind=="stone":
		var head:=m.center+UP*.32
		var a:=p+side*.096
		var bend:Vector3=a.lerp(head,.52)+UP*(.29+.54*shade)*k+side*((.12+.52*shade)*k)
		v.cord(a,bend,.057,INK,k*.84,t)
		v.cord(bend,head,.057,GREEN,k*.71,t)
		if m.featured:
			v.item("coin",bend,m.dir,.44,GILT,.87*k,1.1+t*PI)
			v.ribbon(a,head,.236,GREEN,.42*k,4,t)
	elif m.featured:
		var start:=m.a+UP*.36
		var ink:=GILT if m.kind=="phoenix" else SNOW
		var tail:=RED if m.kind=="phoenix" else BLUE
		v.ribbon(start,p,.31,tail,.63*k,4,t)
		v.ribbon(start+side*.118,p+side*.17+UP*.29,.109,ink,.76*k,3,t)
		if m.kind!="gust":
			var kink:Vector3=p.lerp(start,.46)+side*.21+UP*.24
			v.line(start,kink,.045,ink,k,1.38)
			v.line(kink,p,.043,ink,k,1.02)

func _pike(v,m:Motion,t:float,light:bool)->void:
	# 命中在第一步，戟影在同一拍贯穿。枪缨和背光稍后收回。
	var tail:=1.-smoothstep(.31,1.,t)
	var l:=m.a.distance_to(m.z)
	var d:=m.dir
	var n:=UP.cross(d).normalized()
	var tip:=m.a+d*minf(l,l*(.311+1.23*t))
	var span:=minf(l,4.72)
	var pos:=tip-d*span*.406
	v.item("halberd",pos,d,span,Color("fff2cd"),tail,-.78+t*.49,.72)
	_dust.shade(pos,d,span*1.14,.6,tail*.57)
	# 锋芒只留在戟头，余光从枪纂往回收，避免整条命中轴盖住枪身。
	var base:=tip-d*span*.82
	var trail:=m.a.lerp(base,smoothstep(.15,.94,t))
	if base.distance_squared_to(trail)>.1:
		v.ribbon(trail,base,.26,BRONZE,tail*.29,3,t)
	v.glow(tip,.73,GILT,tail*.5,1.42)
	for i in (1 if light else 3):
		var joint:=pos+d*(.81+.092*i)
		var knot:=joint-d*1.12+n*(.117+i*.122)*sin(t*4.+i*.57)
		var end:=joint-d*(2.19+.17*i)-UP*(.16+.51*t)+n*.35*sin(t*4.+i*.52+1.)
		v.ribbon(joint,knot,.111,RED,tail,2,t)
		v.ribbon(knot,end,.089,RED,tail*.76,2,t)
	v.burst(tip,d,.77,GILT,t,4 if light else 8,0)

func _cleave(v,m:Motion,t:float,light:bool)->void:
	# 从主击分出一束冷钢和金色刃光。短促的斜切与碎屑留在受击者身上。
	var side:=UP.cross(m.dir)
	var bend:=(side*(.32+.17*m.seed)+UP*.31)*minf(1.,m.a.distance_to(m.z)*.47)
	var head:=lerpf(.35,1.,smoothstep(.0,.24,t))
	var tail:=smoothstep(.15,.83,t)
	var fade:=1.-smoothstep(.23,.78,t)
	if fade>.01:
		var steps:=3 if light else 5
		var prev:=m.a.lerp(m.z,tail)+bend*4.*tail*(1.-tail)
		for i in range(1,steps+1):
			var f:=lerpf(tail,head,float(i)/steps)
			var p:=m.a.lerp(m.z,f)+bend*4.*f*(1.-f)
			var width:=.35+.65*sin(PI*f)
			v.ribbon(prev,p,.55*width,GILT,.86*fade,3,m.seed+t)
			v.line(prev,p,.067*width,Color("fff7d9"),.96*fade,1.42)
			prev=p
	var sharp:=1.-smoothstep(.18,.84,t)
	var blade:=(side*.87+UP*.83+m.dir*.52).normalized()
	var tip:=m.z+blade*(.47+.81*smoothstep(.0,.33,t))
	var heel:=m.z-blade*(.72-.85*smoothstep(.31,.84,t))
	v.ribbon(heel,tip,.42,BRONZE,sharp,3,m.seed+t)
	v.line(heel,tip,.079,SNOW,sharp,1.49)
	v.glow(m.z,.68,GILT,sharp*.83,1.32)
	v.burst(m.z,m.dir,1.31,GILT,t,3 if light else 6,0)

func _crosscut(v,m:Motion,t:float,light:bool)->void:
	# 刀刃先行，金丝随后绷直。闪避则沿实际走过的路向两侧分水。
	var side:=UP.cross(m.dir).normalized()
	var head:=lerpf(.18,1.,1.-pow(maxf(0.,1.-t/.48),2.))
	var tail:=smoothstep(.18,.92,t)
	var fade:=1.-smoothstep(.32,.94,t)
	var start:=m.a.lerp(m.z,tail)
	var tip:=m.a.lerp(m.z,head)
	var steps:=6 if light else 10
	if m.kind=="thread":
		v.cord(start,tip,.052,GILT,fade,t)
		var prev:=start
		for j in range(1,steps+1):
			var f:=float(j)/steps
			var wave:=sin(PI*f)*minf(start.distance_to(tip)*.21,.63)*fade
			var bend:=side*sin(TAU*(f-t*1.3))+UP*cos(TAU*(f-t*1.3))
			var p:=start.lerp(tip,f)+bend*wave
			v.ribbon(prev,p,.12+.17*f,BRONZE,.74*fade,4,t+f)
			v.line(prev,p,.031,GILT,.87*fade,1.1)
			prev=p
		var pivot:=tip-m.dir*.53
		v.item("dagger",pivot,m.dir,1.87,SNOW,fade,.97+TAU*t,1.38)
		v.glow(pivot+m.dir*.45,.69,GILT,.66*fade,1.49)
		if t>=.24:v.burst(m.z,m.dir,1.43,GILT,(t-.24)/.76,4 if light else 8)
		return
	var reach:=minf(m.a.distance_to(m.z)*.3,1.)
	for sign_i:float in [-1.,1.]:
		var flank:=side*sign_i
		var prev:=m.a
		for j in range(1,steps+1):
			var f:=float(j)/steps
			var crest:=sin(f*PI)
			var distance:=(.18+1.23*t)*(1.-f)+(.62+.83*t)*crest
			var rise:=(.37+.17*sign_i+.44*t)*crest
			var p:=m.a.lerp(m.z,f)+(flank*distance+UP*rise)*reach
			var k:=fade*(.19+.81*crest)
			v.ribbon(prev,p,.27+.65*crest,BLUE,.75*k,3,t+f)
			v.ribbon(prev+UP*.13,p+UP*.13,.21+.31*crest,GREEN,k,4,t+f)
			v.line(prev+UP*.21,p+UP*.21,.046,SNOW,k,1.3)
			if j%3==1:
				v.burst(p,UP+flank,.64+.52*crest,SNOW,t,3 if light else 6)
				_dust.cloud(p-UP*.27,Vector3(1.,.57,.81)*(.69+t),Impact.WATER,.56*k,m.seed+f,.43*k)
			prev=p

func _whirl(v,m:Motion,t:float,light:bool)->void:
	var fade:=(1.-smoothstep(.82,1.,t))
	var center:=m.center+UP*.18
	var steps:=7 if light else 12
	for i in 3:
		var phase:=TAU*i/3.+m.seed+3.85*t
		var prev:Vector3=center+v.axis(phase)*m.z.x*(1.-.75*t)
		for j in range(1,steps+1):
			var f:=float(j)/steps
			var dir:Vector3=v.axis(phase+2.55*f)
			var next:=center+dir*m.z.x*(1.-.75*t)*(1.-.92*f)+UP*(.72*f*t)
			var k:=fade*sin(PI*(.08+.88*f))
			v.ribbon(prev,next,.34+.88*f,BLUE,.62*k,3,t+f)
			v.ribbon(prev+UP*.12,next+UP*.12,.18+.44*f,GREEN,.89*k,4,t+f)
			v.line(prev+UP*.16,next+UP*.16,.041,SNOW,.88*k,1.2)
			if j%4==2:
				_dust.cloud(next,Vector3(1.43,.48,1.43),Impact.WATER,.56*k,m.seed+.71*f,.34*k)
				v.burst(next,UP-dir,.68,SNOW,t,3 if light else 5)
			prev=next
	v.glow(center+UP*(.1+.58*t),1.13+1.29*t,SNOW,t*fade,1.31)

func _shell(v,m:Motion,t:float,light:bool)->void:
	var caster:Dictionary=_host.expedition._by_id.get(m.id,{})
	if caster.is_empty() or not is_instance_valid(caster.unit) or caster.unit.hp<=0.:return
	_cannon.prepare(v)
	var h:=maxf(2.,m.a.distance_to(m.center)*.37)
	var start:=m.a+UP*2.81
	var finish:=m.center+UP*.32
	var at:Vector3=_cannon._bow(start,finish,h,t)
	var dir:Vector3=(finish-start+UP*(h*4.*(1.-2.*t))).normalized()
	var fuse:=at-dir*.388
	var knot:=fuse-dir*.163+UP*.087
	v.item(Cannon.SHELL,at,dir,.748,STEEL,1.,t*TAU+m.seed)
	v.cord(fuse,knot,.065,BRONZE,1.,t)
	v.glow(knot,.49,GILT,1.,1.67)
	_dust.shade(at,dir,.91+.14*at.y,.78+.13*at.y,.8/(1.+.37*at.y))
	var n:=4 if light else 6
	var tip:=knot
	for j in n:
		var f:=float(j+1)/n
		var prev:=maxf(.0,t-(.175*f+.026)/m.flight)
		var tail:Vector3=_cannon._bow(start,finish,h,prev)
		v.ribbon(tip,tail,.26+.16*f,Cannon.SPARK.lerp(Cannon.EMBER,f),.81*(1.-f*f),3,t+.061*j)
		if j%2==0:_dust.cloud(tail,Vector3.ONE*(.48+f*.6),Cannon.SMOKE,.5-f*.34,t+.16*j,.49*(1.-f))
		tip=tail

func _claw(v,m:Motion,t:float,light:bool)->void:
	var look:=Vector3(.84,.0,.54)
	var out:=UP.cross(look)
	var strength:=1.-smoothstep(.42,1.,t)
	var span:=m.z.x*.77
	var count:=6 if light else 9
	var reach:=clampf(.23+3.14*t,.0,1.)
	# 三撇爪痕贴近猛虎扑入的位置，只在反扑触发时出现。
	for lane in [-1.,.0,1.]:
		var from:=m.center+out*float(lane)*.38
		var last:=Vector3.ZERO
		for j in count+1:
			var k:=lerpf(maxf(.0,(t-.41)*1.57),reach,float(j)/count)
			var arc:=4.*k*(1.-k)
			var p:=from+look*(span*(2.*k-1.))+out*(.633*arc-.31*k)+UP*(.21+1.43*arc)
			if j>0:
				v.ribbon(last,p,.076+.322*arc,BRONZE,.94*strength,3,t+lane*.17)
				v.line(last,p,.021+.065*arc,GILT,strength*arc,1.13)
			last=p
		v.glow(last,.49,GILT,strength,1.25)

# 金莲始终扎在触发余震的位置。边缘借用友方计时盘，花瓣在第六十步合拢。
func _lotus(v,m:Motion,t:float,light:bool)->void:
	var age:=t*m.flight
	var born:=smoothstep(.0,.23,age)
	var bloom:=smoothstep(.04,1.9,age)
	var collect:=smoothstep(1.97,2.33,age)
	var light_up:=smoothstep(1.86,2.,age)*(1.-smoothstep(2.,2.36,age))
	var fade:=born*(1.-smoothstep(2.03,2.37,age))
	var at:=m.center+UP*.162
	v.item("lotus",at+UP*(.104+.36*collect),Vector3.RIGHT,1.6*born+.43*bloom,GILT,fade)
	var amount:=6 if light else 10
	for i in amount:
		var phase:=m.seed*TAU+float(i)*2.39996
		var age_i:=maxf(.0,age-.19*(.5+.5*cos(phase)))
		var a:=TAU*float(i)/amount+.16*sin(phase+age*.58)+.09*age_i
		var dir:=Vector3(cos(a),0.,sin(a))
		var open:=smoothstep(.0,.56,age_i)
		var dist:=m.z.x*(.32+.31*open+.156*bloom-.69*collect+.047*sin(phase))
		var base:=at+dir*dist+UP*(.21+.18*sin(phase+age*2.76)+.79*collect)
		var opening:=dir+UP*(.48+.67*(1.-bloom)+.21*sin(phase+age*2.2))
		var hue:=GILT.lerp(SNOW,.27+.24*sin(phase))
		v.item("petal",base,opening,(.79+.134*sin(phase))*open,hue,fade*open,phase+age)
		if not light:
			var p:=base-dir*.32+UP*.31
			v.item("leaf",base-dir*.43,dir+UP*.15,.71*open,GREEN,fade*.82*open,a*.43)
			v.glow(p,.236+.21*light_up,GILT,fade*.66,1.5)
	v.glow(at+UP*.48,1.7+.46*light_up,GREEN,fade*.27+light_up*.54,1.22)

func _recovery(v,m:Motion,t:float,light:bool)->void:
	var actor=_body(m.id)
	if not actor:return
	var rise:float=1.-pow(1.-t,2.)
	var a:=smoothstep(.0,.14,t)*(1.-smoothstep(.58,.98,t))
	var count:=4 if light else 7
	for i in count:
		var rad:=TAU*float(i)/count+rise*1.17
		var dir:=Vector3(cos(rad),0.,sin(rad))
		var point:Vector3=actor.global_position+dir*(.98-.43*t)+UP*(.13+rise*(1.45+.29*sin(3.*rad)))
		v.item("leaf",point,dir*.7+UP,.48,GREEN.lerp(GILT,.29),a,rad+t)
		v.glow(point,.27,GREEN,a*.67,1.37)

func _pulse(v,m:Motion,t:float,light:bool)->void:
	if m.kind=="counter":
		_claw(v,m,t,light)
		return
	var at:=m.center+UP*.103
	var n:=5 if light else 8
	var k:=1.-smoothstep(.32,.96,t)
	var r:=m.z.x
	var sharp:=1.-smoothstep(.041,.39,t)
	var spread:=1.-pow(maxf(.0,1.-2.2*t),2.)
	var deck:bool=_host.expedition.room.theme>=3
	var wet:bool=_host.wading and _host.wet_steps.depth(Vector2(at.x,at.z))>.1
	var age:=m.flight*t
	if deck:_impact.prepare(v)
	match m.kind:
		"undertow":
			for i in n:
				var dir:Vector3=v.axis(TAU*i/n+m.seed)
				var top:=at+dir*(r*.72*spread)+UP*(.33+sin(PI*t)*(1.23+.57*sin(i*4.2)))
				var foot:=at+dir*(r*.42*spread)
				v.ribbon(foot,top,.66,GREEN,.71*k,3,t)
				v.burst(top,dir+UP,.92,SNOW,t,4 if light else 7)
				_dust.cloud(foot+UP*.3,Vector3(1.8,.95,1.8),Impact.WATER,k*.67,m.seed+i*.151,.37*k)
			v.glow(at+UP*.4,2.53,SNOW,sharp,1.49)
		"beads":
			for i in n:
				var dir:Vector3=v.axis(i*TAU/n+t*1.39)
				var gem:=at+dir*(3.56*pow(1.-t,2.)+.19)+UP*(.12+.92*sin(PI*t))
				v.item("coin",gem,dir,.73,GILT,k,PI*.52+TAU*t)
				v.ribbon(gem+dir*.82,gem,.143,GREEN,.71*k,4,t)
				_dust.shade(gem,dir,.63,.56,.79*k)
			v.glow(at,1.37,GREEN,.7*sin(PI*t),1.13)
		"guard":
			# 翻出四面硬盾，弧形包边朝外，盾下要有落影。
			for i in 4:
				var dir:Vector3=v.axis((i+.5)*PI*.5+.39*spread)
				var pivot:=at+dir*(1.08+spread*1.81)+UP*(.75+.32*sin(t*PI))
				var tilt:=.83-.64*spread
				var pose:=Basis(dir.cross(UP),dir*cos(tilt)+UP*sin(tilt),UP*cos(tilt)-dir*sin(tilt))
				v.prop("shield",pivot,pose.scaled(Vector3.ONE*(1.49+.38*sin(t*PI))),BRONZE,k)
				_dust.shade(pivot,dir,1.34,1.64,k*.84)
				v.glow(pivot+dir*.24,.87,SNOW,.7*sharp,1.35)
		"hatchets":
			for i in 4:
				var dir:Vector3=v.axis(i*PI*.5+1.76*t)
				var z:=at+dir*(r*(1.-t)*.79)+UP*(.83+sin(PI*t)*.38)
				v.item("axe",z,dir,1.93,BRONZE,k,t*PI)
				v.ribbon(z+dir*1.57,z,.248,BRONZE,k*.71,4,t)
				_dust.shade(z,dir,2.18,.854,.72*k)
			v.burst(at,UP,1.58,GILT,t,9)
		"shock","fire","stomp","crush","fuse","stride":
			var arcane:=m.kind in ["shock","stride"]
			var burning:=m.kind in ["fire","fuse"]
			var size:=r if r>.0 else 6.75
			var steam:=Impact.WATER if wet else (Cannon.SMOKE if burning else Impact.DUST)
			var tint:=SNOW if arcane else GILT
			var heat:=Cannon.EMBER if burning else (BLUE if arcane else BRONZE)
			if not wet:_dust.shade(at,Vector3.RIGHT,size*(.65+.72*spread),size*(.53+.67*spread),.63*k,1. if burning else .32)
			v.glow(at+UP*.44,2.14,tint,sharp,1.42)
			for i in n:
				var a:float=i*TAU/n+m.seed
				var dir:Vector3=v.axis(a)
				var salt:=sin(a*3.77+m.seed*TAU)
				var lane:=dir*size*(.52+.21*salt)
				var front:=at+lane*spread
				var at_cloud:=front+UP*(.14+.41*spread+t*(.83+.22*salt))
				var w:=maxf(.6,size*(.26+.13*spread+.057*salt))
				_dust.cloud(at_cloud,Vector3(w,w*(.46+.32*spread),w),steam,k*(.57 if burning else .428),m.seed+i*.141+t*.46,sharp*(1. if burning else .18))
				Impact.fragment(v,at,lane,.47+.16*salt,age,.33+.057*salt,.76+.39*salt,a*2.,deck,wet)
				if not light:Impact.fragment(v,at+dir*.26,lane*.82,.28-.06*salt,age,.26-.05*salt,.52-.17*salt,a,deck,wet)
				if burning:
					var spark:=front+UP*(.24+(1.17+.54*salt)*sin(t*PI))
					v.ribbon(front,spark,.37+.087*salt,heat,k*.87,3,t)
					v.puff(spark,.57,tint,k*.84,3,t)
					if m.kind=="fire" and not light:v.item("feather",spark+UP*.36,(UP+dir).normalized(),.97,RED,k,t*TAU)
				elif arcane:
					var elbow:=at.lerp(front,.56)+dir.cross(UP)*(.33*salt)+UP*.14
					v.line(at+UP*.29,elbow,.053,BLUE,sharp,1.28)
					v.line(elbow,front,.04,SNOW,sharp,1.38)
				else:
					v.ribbon(at+dir*.29,front+UP*.12,.217,BRONZE,k*.62,3,t)
					v.glow(front,.31,GILT,sharp,1.34)

func clear()->void:
	_live.clear()
	_marks.clear()
	_dust.commit()

func tick(dt:float)->void:
	var run=_host.expedition
	if run and not _host.released and (_show_orbs or not run.care.orbs.is_empty()):
		var current:float=run.elapsed/30.
		_orb_clock=clampf(_orb_clock+dt,current,current+1./30.)
		_jade.update(_host,_orb_clock)
		_show_orbs=not run.care.orbs.is_empty() and run.phase<run.Phase.WON
	if _live.is_empty() and _marks.is_empty():return
	if _host.released or not run or run.phase>=run.Phase.WON:
		clear()
		return
	var now:float=_host.battle.effect_clock
	_clock=clampf(maxf(now,_clock+dt),now,now+1./30.)

func _submit(v)->void:
	if _live.is_empty() and _marks.is_empty() and not _show_orbs:return
	var run=_host.expedition
	if not run or _host.released:return
	var light:bool=OS.has_feature("mobile") or _host.quality<=0 or _host.eye.radius>47.
	_dust.prepare(self,_host,light)
	var mix_before:float=v.mix
	var lamp_before:bool=v.lamp_eligible
	v.lamp_eligible=false
	v.set_mix(.0)
	if _show_orbs:_jade.submit(v,_dust,_orb_clock,light)
	_chains=0
	for id in _marks.keys():
		var stamp:Motion=_marks[id]
		var caster=_body(stamp.mark)
		var actor=_body(id)
		var t:=(_clock-stamp.begin)/stamp.flight
		if t>=1. or not run._by_id.has(id) or not run._by_id.has(stamp.mark):
			_marks.erase(id)
		elif caster and actor and _host.eye.contains(actor.u.position,76.):_sigil(v,stamp,actor,t,light)
	for i in range(_live.size()-1,-1,-1):
		var m:=_live[i]
		var t:=(_clock-m.begin)/m.flight
		if t>=1.:
			_live.remove_at(i)
			continue
		if m.kind=="halberd":_pike(v,m,t,light)
		elif m.kind=="cleave":_cleave(v,m,t,light)
		elif m.kind in ["thread","wake"]:_crosscut(v,m,t,light)
		elif m.kind=="whirl":_whirl(v,m,t,light)
		elif m.kind=="powder":_shell(v,m,t,light)
		elif m.kind=="lotus":
			if _host.expedition._by_id.has(m.id):_lotus(v,m,t,light)
		elif m.kind=="supplies":_recovery(v,m,t,light)
		elif m.kind in ["stone","chains","retreat","phoenix","gust"]:_pull(v,m,t,light)
		else:_pulse(v,m,t,light)
	_dust.commit()
	v.set_mix(mix_before)
	v.lamp_eligible=lamp_before
