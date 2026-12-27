extends RefCounted
## 起冲与回马各自留在真实经过的路径上。枪缨跟着史文恭的戟，扬尘只跟脚下的冲程。
const Move=preload("res://chronicle/trials/artifacts/general_move126.gd")
const Impact=preload("res://chronicle/trials/artifacts/impact126.gd")
const Tassel=preload("res://chronicle/trials/artifacts/charge_silk126.gd")
const Blade=preload("res://chronicle/trials/artifacts/general_blade126.gd")
const UP:=Vector3.UP
const PALE:=Color("fff3be")
const GILT:=Color("e2a74b")
const BLADE:=Color("cedee6")
const RED:=Color("ee351a")
const WINE:=Color("a3170c")
const GRIP:=Vector3(-.367,.845,.148)
const POINT:=Vector3(-.523,-.0535,1.3003)
var dust
var strands:Array[Tassel]=[Tassel.new(-1.),Tassel.new(1.)]

func reset()->void:
	for strand in strands:strand.reset()

func _spear(v,cast:Move,actor,age:float,speed:float,light:bool)->void:
	if cast.index!=1 or not is_instance_valid(actor) or not actor.visible:return
	var tip:=Move.socket(actor,&"Ritual",POINT,Vector3.ZERO)
	var grip:=Move.socket(actor,&"Ritual",GRIP,Vector3.ZERO)
	if tip.distance_squared_to(grip)<.64:return
	var knot:=tip.lerp(grip,.209)
	var stamp:=cast.stamp
	var turning:=cast.kind=="return"
	var since_turn:=stamp-cast.start/30.
	var carried:=1.-smoothstep(.0,.183,since_turn) if turning else .0
	var heat:=maxf(carried,smoothstep(-.83,-.095,age))*(1.-smoothstep(cast.duration,cast.duration+.137,age))
	var flash:=1.-smoothstep(.0,.24,absf(age))
	var sheen:=knot.lerp(tip,maxf(carried,smoothstep(-.62,-.036,age)))
	v.line(knot,sheen,.071,BLADE,heat,1.16)
	v.puff(sheen,.49+.72*flash,PALE,.77*heat,0,stamp)
	v.glow(tip,.3+.43*flash,GILT,.81*heat,1.29)
	# 回马沿用上一击的两束红缨。远景只合并相邻两节的绘制，切换镜头不重置绸带。
	var fade:=(1. if turning else smoothstep(-.82,-.448,age))*(1.-smoothstep(cast.duration+.012,cast.duration+.206,age))
	v.cord(knot.lerp(tip,.089),knot.lerp(grip,.032),.19,RED,fade,stamp)
	var hop:=2 if light else 1
	for strand in strands:
		strand.advance(knot,cast.dir,cast.side,stamp,speed)
		for i in range(hop,Tassel.SECTIONS+1,hop):
			var t:=float(i)/Tassel.SECTIONS
			var width:=(.421-.216*t)*(.9+.15*strand.sign_x)
			v.ribbon(strand.points[i-hop],strand.points[i],width,RED.lerp(WINE,t*.63),fade,6,stamp+.057*strand.sign_x)
	Blade.record(cast,tip,knot,stamp,light)

func _foot(seed:float,index:int,s:float)->float:
	return fposmod(index*.75791+s*.347+seed,1.)

func _wake(v,host,cast:Move,age:float,light:bool)->void:
	if age<=.0 or cast.reach<.04 or cast.duration<.01:return
	if cast.trail.is_empty():
		# 原地回望或变焦时保留每一脚的落点和介质，避免近远景切换时整排足迹跳动。
		var steps:=clampi(ceili(cast.reach/(1.96 if light else 1.44)),3,24)
		for index in steps:
			var pos:=cast.origin.lerp(cast.target,float(index)/steps)
			var flags:=0
			if host.wading:
				for s:float in [-1.,1.]:
					var foot:=pos+cast.side*s*(.53+.34*_foot(cast.seed,index,s))
					if host.wet_steps.depth(Vector2(foot.x,foot.z))>.1:flags|=1 if s<.0 else 2
			cast.trail.append(flags)
	var n:=cast.trail.size()
	var full:=cast.duration/n
	var lo:=maxi(0,floori((age-.611)/full))
	var hi:=mini(n,ceili(age/full))
	for i in range(lo,hi):
		var dt:=age-i*full
		var k:=fposmod(i*.618+cast.seed,1.)
		var t:=dt/.61
		var alpha:=smoothstep(.0,.051,t)*(1.-smoothstep(.163,.913,t))
		if alpha<=.001:continue
		var at:=cast.origin.lerp(cast.target,float(i)/n)
		for s:float in [-1.,1.]:
			var wet:=(cast.trail[i]&(1 if s<.0 else 2))!=0
			var tint:=Impact.WATER if wet else Impact.DUST
			var outer:=cast.side*s
			var planted:=s==(-1. if i%2 else 1.)
			var seed:=_foot(cast.seed,i,s)
			var foot:=at+outer*(.53+.34*seed)+UP*.129
			var slip:=outer*(1.12+.79*seed)-cast.dir*(1.49+.29*s)
			var wind:=slip*(1.91-t)*t+UP*(.113+t*(.69+.73*seed))
			var edge:=foot+wind
			if wet:
				if planted:dust.cloud(edge,Vector3(1.12,.68,1.12),tint,.32*alpha,seed+t)
				v.ribbon(foot,edge-cast.dir*.32,.61+.31*k,tint,.72*alpha,2,k+t)
			else:
				var volume:=Vector3(1.,.64+seed*.78,1.)*(1.41+1.73*t)
				dust.cloud(edge,volume,tint.lerp(Impact.EARTH,seed*.43),(.76 if planted else .439)*alpha,seed*3.1+t*.92)
				v.ribbon(foot+wind*.21,edge-cast.dir*(.37+seed*.54),.69+.38*k,tint,.61*alpha,1,k+t)
				if planted:dust.shade(foot-cast.dir*.133,cast.dir,2.11,.71,.49*alpha,1.)
			if planted or (wet and not light):
				Impact.fragment(v,foot,slip*(1.18+.13*k),.224+.216*k,dt,.264+.19*k,
					.191+.49*k,k*TAU,cast.deck,wet)

func _brake(v,cast:Move,sec:float,light:bool)->void:
	if sec<.0 or sec>.54:return
	var t:=sec/.54
	var weight:=1.-smoothstep(.132,1.,t)
	var tint:=Impact.WATER if cast.wet else Impact.DUST
	for s:float in [-1.,1.]:
		var toe:=cast.target+cast.side*.51*s+UP*.135
		var wind:=cast.dir*1.16+cast.side*s*.834
		var front:=toe+wind*(.19+t*(2.-t))+UP*(.22+.48*t)
		v.ribbon(toe,front,.853,tint,.76*weight,2 if cast.wet else 1,t)
		dust.cloud(front,Vector3(1.,.81,1.)*(1.46+1.76*t),tint,(.29 if cast.wet else .81)*weight,t+s*.485)
		if not cast.wet:dust.shade(toe,wind,2.36,.93,.57*weight,1.)
		for i in (2 if light else 4):
			var lane:=wind.rotated(UP,(.31*i-.42)*s)
			Impact.fragment(v,toe,lane*(.66+.26*i),.397-.047*i,sec,.247+.044*i,
				.218+.138*i,float(i)*1.44,cast.deck,cast.wet)

func draw(v,host,cast:Move,actor,age:float,light:bool)->void:
	if (age<-.84 and cast.kind!="return") or age>cast.duration+.61:return
	var braking:=age-cast.duration
	var speed:=smoothstep(-.052,.093,age)*(1.-smoothstep(-.026,.137,braking))
	if braking<.22:_spear(v,cast,actor,age,speed,light)
	if age<.0:
		var gather:=smoothstep(-.543,-.01,age)
		for s:float in [-1.,1.]:
			var p:=cast.origin+cast.side*.69*s+UP*.23
			var heel:=p-cast.dir*(.179+.63*gather)
			var tint:=Impact.WATER if cast.origin_wet else Impact.DUST
			dust.cloud(heel,Vector3(1.,.69,1.)*(.49+1.01*gather),tint,gather*(.27 if cast.origin_wet else .67),gather+s)
			if not cast.origin_wet:dust.shade(p,cast.dir,1.61,.83,.44*gather,1.)
		return
	_wake(v,host,cast,age,light)
	_brake(v,cast,braking,light)
	if speed<.001 or cast.reach<.21:return
	var center:=cast.origin.lerp(cast.target,clampf(age/maxf(.01,cast.duration),.0,1.))
	if braking<.0 and is_instance_valid(actor) and actor.visible:center=actor.global_position
	var swept:=clampf((center-cast.origin).dot(cast.dir),.0,5.71)
	if swept<.11:return
	for s:float in [-1.,1.]:
		var flank:=cast.side*s
		var brow:=center+UP*(1.49+.21*s)+cast.dir*.84+flank*.651
		var length:=swept*(1.+.107*s)
		var points:=4 if light else 7
		var prev:=brow
		for i in points:
			var t:=float(i+1)/points
			var peel:=flank*(1.29-.338*s)*t*(2.-t)
			var low:=UP*(.28*sin(PI*t)-t*t*(.63+.31*s))
			var next:=brow-cast.dir*length*t+(peel+low)*smoothstep(.0,2.17,length)
			var weight:=speed*(1.-t*.86)
			v.ribbon(prev,next,.137+.281*(1.-t),BLADE,weight*.86,0,age)
			if i<2:v.line(prev,next,.039,PALE,weight*.81,1.08)
			prev=next
