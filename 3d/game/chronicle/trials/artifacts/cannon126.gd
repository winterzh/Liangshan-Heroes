extends RefCounted
## 连环炮的中弹从凌振手中发射，左右两门借用战役轮炮。其余守将点杀由侧炮接令。
## 发射时记住炮口，炮身后坐、人物转身和下一个鼓点都不再牵动已出膛的铁弹。
const Move=preload("res://chronicle/trials/artifacts/general_move126.gd")
const Carving=preload("res://chronicle/effects/arts/relics.gd")
const Guns=preload("res://chronicle/effects/arts/archers.gd")
const Impact=preload("res://chronicle/trials/artifacts/impact126.gd")
const SHELL:="trial_shell126"
const UP:=Vector3.UP
const STEEL:=Color("36455a")
const EMBER:=Color("f25c21")
const SPARK:=Color("ffda87")
const FUSE:=Color("ffbc58")
const SMOKE:=Color("49392f")
const FLIGHT:=.5
const SCALE:=.86
const MUZZLE:=Vector3(-.462,.354,.864)
var _guns:=Guns.new()
var dust

func prepare(v)->void:
	if v.sources.has(SHELL):return
	# 铁壳合缝、铜箍和火门共用一个表面。前端沿 +Z，引信落在尾盖后方。
	var body:=Carving.Carver.new()
	var iron:=Carving.Enamel.new("25313d",.12,.68,.39)
	var cap:=Carving.Enamel.new("465561",.16,.79,.3)
	body.turn(Vector3.ZERO,Vector3.BACK,[
		Vector2(0,-.5),Vector2(.089,-.5),Vector2(.099,-.471),Vector2(.103,-.402),
		Vector2(.19,-.383),Vector2(.336,-.302),Vector2(.419,-.20),Vector2(.46,-.086),
		Vector2(.466,-.059),Vector2(.485,-.05),Vector2(.485,.041),Vector2(.469,.048),
		Vector2(.462,.112),Vector2(.414,.246),Vector2(.322,.362),Vector2(.18,.444),Vector2(0,.483)],
		[iron,body.glint,body.bronze,body.gold,cap,iron,iron,cap,body.glint,body.bronze,body.gold,iron,iron,iron,cap,iron],16)
	for i in 8:
		var p:=Vector3(cos(i*PI*.25),sin(i*PI*.25),.0)
		body.bead(p*.484,p,.033,.026,body.glint,6)
	v.sources[SHELL]=body.finish(SHELL)

func _bow(start:Vector3,goal:Vector3,height:float,t:float)->Vector3:
	return start.lerp(goal,t)+UP*(height*4.*t*(1.-t))

func _pitch(reach:float,rise:float,height:float)->float:
	# 炮耳随仰角升高，三次修正后炮口与抛物线初始切向一致。
	var angle:=.141
	for pass_id in 3:
		var hinge:=SCALE*(.82+maxf(.0,angle-.13)*.62)
		angle=atan2(4.*height+rise-hinge,maxf(.048,reach))
	return angle

func _volley(v,cast:Move,launch:Vector3,goal:Vector3,height:float,age:float,seed:float,light:bool)->void:
	var delta:=goal-launch
	var t:=clampf(1.+age/FLIGHT,.0,1.)
	var at:=_bow(launch,goal,height,t)
	var tangent:=delta+UP*(4.*height*(1.-2.*t))
	var axis:=tangent.normalized()
	if axis.is_zero_approx():axis=cast.dir
	var width:=.691 if cast.marks.size()==1 else .619
	if light:width*=1.083
	if age<.0:
		var roll:=8.3*t+seed*TAU
		v.item(SHELL,at,axis,width,STEEL,1.,roll)
		dust.shade(at,cast.dir,1.37+at.y*.14,1.23+at.y*.11,.68/(1.+at.y*.291))
		var fuse:=at-axis*width*.49
		var knot:=fuse-axis*.19+cast.side*(.084*sin(roll))
		v.cord(fuse,knot,.064,Color("b17742"),1.,seed+t)
		v.glow(knot,.38+.063*cos(roll*4.),SPARK,.9,1.41)
		v.puff(knot,.51,FUSE,.94,3,t+seed)
	# 余烟的每一段取同一条抛物线的历史坐标，收尾只追到已经命中的地面。
	var end:=clampf(t-.023,.0,1.)
	var begin:=maxf(.0,1.+age/FLIGHT-clampf(3.5/maxf(7.,tangent.length()),.121,.31))
	if end<=begin:return
	var tail:=_bow(launch,goal,height,begin)
	var span:=4 if light else 7
	var fade:=1.-smoothstep(.0,.078,age)
	for i in span:
		var s:=float(i+1)/span
		var p:=_bow(launch,goal,height,lerpf(begin,end,s))
		var weight:float=fade*(.18+.79*s)
		v.ribbon(tail,p,.33+.24*s,EMBER.lerp(SPARK,s*s),weight,3,seed+t)
		if i%2==0:
			var wisp:=p+UP*(.21*(1.-s))
			dust.cloud(wisp,Vector3.ONE*(.69+.45*(1.-s)),SMOKE,(1.-s)*.58*fade,seed+t+.12*s)
		tail=p

func _blast(v,cast:Move,index:int,point:Vector3,age:float,seed:float,light:bool)->void:
	var t:=age/.807
	var radius:=cast.radii[index]
	var p:=point+UP*.145
	var drift:=(point-cast.origin).normalized()
	var open:=1.-pow(1.-clampf(t*2.73,.0,1.),3.)
	var wet:=cast.wet_marks[index]>0
	if not wet:
		dust.shade(p,drift,radius*(.55+.97*open),radius*(.42+.78*open),.85*(1.-smoothstep(.49,1.028,age)),1.)
	if t>=1.:return
	var flash:=1.-smoothstep(.015,.27,t)
	var smoke:=smoothstep(.0,.133,t)*(1.-smoothstep(.379,1.,t))
	var flames:=1.-smoothstep(.123,.476,t)
	# 初触即崩开铁壳，横喷的热烟和斜抛弹片留出中心，脚圈与下一击的警戒线仍可见。
	v.glow(p+UP*.25,2.29,SPARK,flash,1.79)
	dust.cloud(p+UP*(.329+.284*open),Vector3(1.21,1.,1.21)*(1.23+1.63*open),SMOKE,
		.842*(1.-smoothstep(.037,.284,t)),seed*1.71+t,.62+.46*flash)
	for i in (5 if light else 8):
		var angle:=seed*TAU+i*2.39996
		var bias:=sin(i*3.87+seed)
		var out:=Vector3(cos(angle),.0,sin(angle))
		var lane:=out+drift*.164
		var edge:=p+lane*radius*open*(.38+.118*bias)
		var plume:=edge+UP*(.23+open*(.52-.25*bias)+t*(1.17-.62*bias))+drift*t*.59
		var span:=Vector3(1.,1.19-.34*bias,1.)*(.89+open*.844+t*1.04)
		var lift:=.17+float(i%3)*.068
		var fuel:=(.69+.143*bias)*(1.-smoothstep(lift*.47,lift+.198,t))
		var soot:=Color("9db9bf") if wet else SMOKE
		if wet:span*=Vector3(.82,1.12,.82)
		dust.cloud(plume,span,soot,smoke*(.42 if wet else .69),seed+t*1.31+i*.78,fuel*(.86 if wet else 1.))
		if i%2==1:
			var spray:=edge+lane*open*.64+UP*(.142+open*.129)
			var size:=.49+1.448*open+t*1.04
			dust.cloud(spray,Vector3(1.,.51,1.)*size,Impact.WATER if wet else Color("a17858"),
				smoke*(.31 if wet else .67),seed+t+i*.54)
		if wet:
			var jet:=p+lane*.492
			Impact.fragment(v,jet,lane*2.68,.39+.113*bias,age,.421+.081*bias,1.57+.63*bias,angle,false,true)
		if flash>.0:
			var tip:=p+lane*(.13+open*1.77)+UP*(.22+open*(1.06+.81*bias))
			v.ribbon(p.lerp(tip,.32),tip,.173,EMBER,flames*.87,3,t+seed)
			v.line(p.lerp(tip,.52),tip,.046,SPARK,flash,1.63)
	_guns._scatter_shards(v,p,t,1.19,5 if light else 9,seed,drift)

func _emplace(host,cast:Move)->void:
	# 追踪期间炮车驻定，两翼各指向自己的炮圈，只转动炮口。
	for i in cast.marks.size():
		if i==0 and cast.index==2:
			cast.bases.append(cast.origin)
			continue
		var s:=-1. if i==0 or (cast.marks[i]-cast.target).dot(cast.deploy_side)<.0 else 1.
		var mount:=cast.origin
		var score:=-1.
		for shift:Vector2 in [Vector2(3.21,.78),Vector2(3.38,-1.17),Vector2(3.51,2.74),
				Vector2(3.45,-3.24),Vector2(4.8,-.32),Vector2(4.86,2.79)]:
			var at:=cast.origin+cast.deploy_side*(shift.x*s)+cast.deploy_dir*shift.y+UP*.034
			var room:=Move.clearance(host,at+UP*.91)
			if not Move.free_ground(host,at,1.14):room*=.203
			if room>score:
				score=room
				mount=at
			if score>=.999:break
		cast.bases.append(mount)

func draw(v,host,cast:Move,actor,age:float,light:bool)->void:
	if age>1.03:return
	if cast.bases.is_empty():_emplace(host,cast)
	var load_time:=maxf(.1,(cast.due-cast.start)/30.-FLIGHT)
	var ready:=clampf(1.+(age+FLIGHT)/load_time,.0,1.)
	var raise:=smoothstep(.0,.76,ready)
	var locked:=not cast.muzzles.is_empty()
	var fired:=age+FLIGHT
	var kick:=clampf(fired/.48,.0,1.)
	var recoil:float=_guns._kick(kick)
	var opacity:=smoothstep(.0,.25,ready)*(1.-smoothstep(-.284,.105,age))
	if fired<.0 and opacity<.005:return
	for i in cast.marks.size():
		var point:=cast.marks[i]
		var seed:=fposmod(cast.seed+i*.4142,1.)
		if age>=.105:
			_blast(v,cast,i,point,age,seed,light)
			continue
		var hand:=i==0 and cast.index==2
		var base:=cast.bases[i]
		var alpha:=opacity
		var goal:=point+UP*.28
		var side:=cast.side
		var height:float
		var aim:Vector3
		var mouth:Vector3
		if hand:
			var fallback:=cast.origin+cast.dir*1.96+UP*2.89
			mouth=Move.socket(actor,&"Ritual",MUZZLE,fallback)
			var fixed:=cast.muzzles[i] if locked else mouth
			height=clampf((fixed.y-goal.y)*.25+(goal-fixed).slide(UP).length()*.097,1.43,4.46)
			aim=(goal-fixed+UP*(4.*height)).normalized()
		else:
			var toward:=(point-base).slide(UP)
			var range_m:=toward.length()
			var dir:=toward.normalized() if range_m>.0001 else cast.dir
			side=dir.cross(UP)
			height=clampf(1.92+range_m*.113,2.39,4.85)
			var pitch:=lerpf(.141,_pitch(range_m,goal.y-base.y,height),raise)
			aim=dir*cos(pitch)+UP*sin(pitch)
			alpha*=Move.clearance(host,base+UP*.91)
			dust.shade(base-dir*.29,dir,3.56,2.39,alpha*.58)
			for q:float in [-1.,1.]:
				dust.shade(base+side*q*SCALE*.68,dir,1.37,.68,alpha*.69)
			mouth=_guns._carriage(v,base,dir,side,pitch,SCALE,.0,recoil,alpha)
		if fired<.0:
			var ember:=mouth if hand else _guns._vent(mouth,aim,side,SCALE)
			var tip:=ember+UP*(.53*(1.-ready))-aim*(.15*(1.-ready))
			v.cord(ember,tip,.058,Color("ab6e3c"),alpha,ready)
			v.glow(tip,.24+.31*ready,SPARK,alpha,1.58)
			v.puff(tip+UP*.15,.28+.32*ready,SMOKE,.58*alpha,1,ready+i*.173)
			continue
		if not locked:cast.muzzles.append(mouth+aim*(recoil*.31*SCALE if not hand else .0))
		var start:=cast.muzzles[i]
		if kick<1.:
			if hand:
				var pressure:=1.-smoothstep(.0,.329,kick)
				v.glow(mouth,.83,SPARK,pressure,1.39)
				v.ribbon(mouth,mouth+aim*(.29+kick*2.31),.47,FUSE,pressure,3,kick)
			else:_guns._muzzle_flash(v,mouth,aim,side,kick,SCALE)
			var gas:=start+aim*(.07+kick*1.04)+UP*(kick*.42)
			dust.cloud(gas,Vector3.ONE*(.71+kick*1.31),Color("6f6459"),
				.73*(1.-smoothstep(.07,.846,kick)),seed+kick,1.-smoothstep(.0,.258,kick))
		if age<.08:_volley(v,cast,start,goal,height,age,seed,light)
		if age>=.0:_blast(v,cast,i,point,age,seed,light)
