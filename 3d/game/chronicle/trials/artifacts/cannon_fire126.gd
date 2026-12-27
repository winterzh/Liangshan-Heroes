extends RefCounted
## 凌振的火线同时炸响。炮口后坐时硝烟留在原处，三列引药各自明暗起伏。
const Move=preload("res://chronicle/trials/artifacts/general_move126.gd")
const Cannon=preload("res://chronicle/trials/artifacts/cannon126.gd")
const UP:=Vector3.UP
const GOLD:=Color("ffce64")
const HOT:=Color("fff1cb")
const RED:=Color("e34716")
const COAL:=Color("433636")

static func _flash(v,dust,cast:Move,actor,age:float)->void:
	if age<-.51 or age>.55:return
	var base:=cast.origin+cast.dir*2.41+UP*3.3
	var tip:=Move.socket(actor,&"Ritual",Cannon.MUZZLE,base)
	if age<.0:
		var charge:=smoothstep(-.51,-.052,age)
		v.glow(tip,.61,GOLD,charge*.86,1.45)
		v.puff(tip,.49,GOLD,charge*.91,0,age+.51)
		return
	if cast.muzzles.is_empty():cast.muzzles.append(tip)
	var t:=age/.55
	var hot:=1.-smoothstep(.043,.284,t)
	var muzzle:=cast.muzzles[0].lerp(tip,hot)
	var blast:=cast.dir+UP*.08
	var front:=muzzle+blast*(1.18+3.47*t)
	if hot>.001:
		v.puff(muzzle,1.29,HOT,hot,0,t)
		v.glow(muzzle,.98,GOLD,hot,1.51)
		v.ribbon(muzzle,front,1.26,GOLD,hot,3,t)
		for i in 6:
			var fin:=cast.side.rotated(blast.normalized(),i*2.4)
			var skew:=blast*(.65+sin(i*4.03)*.39)+fin*.53
			v.ribbon(muzzle,muzzle+skew*(.91+t*3.27),.34,GOLD,hot,3,t+i*.19)
	for i in 3:
		var axis:=blast*(1.13+.41*i)+cast.side*sin(i*2.4)*.79
		var p:=cast.muzzles[0]+axis*(.24+t*(2.-t))+UP*(1.07*t*t)
		dust.cloud(p,Vector3.ONE*(.74+t*1.43),COAL,.86*(1.-smoothstep(.28,1.,t)),t+i*.22,hot)

static func _lane(v,dust,host,cast:Move,lane:int,t:float,light:bool)->void:
	var start:=cast.marks[lane]
	var delta:=cast.ends[lane]-start
	var distance:=delta.length()
	if distance<.08:return
	var n:=clampi(ceili(distance/1.51),2,36)
	var step:=distance/n
	var dir:=delta/distance
	var side:=dir.cross(UP)
	var width:=cast.radii[lane]
	var seed:=cast.seed*9.13+lane*31.641
	# 药槽位置在整段燃烧中固定。不同药量决定初燃高度、拖烟方向和余火保持时间。
	for i in n:
		var stamp:=seed+float(i)*2.39467
		var at:=start+dir*((i+.5+.243*sin(stamp*4.79))*step)
		if not host.eye.contains(Vector2(at.x,at.z)*Move.Board.SCALE,76.):continue
		var q:=.5+.5*sin(stamp*3.58+1.23*cos(stamp*2.213))
		var r:=.5+.5*cos(stamp*2.17+1.11*sin(stamp*4.81))
		var fuel:=.19+.81*q*q
		var phase:=t*(.87+.54*r)+.23*q
		var heat:=1.-smoothstep(.21+.23*fuel,.71+.27*q,t)
		var breath:=1.-smoothstep(.33,1.,t)
		var lateral:=side*(sin(stamp*1.77)*width*.49)
		var root:=at+lateral+UP*.115
		var drift:=dir*(.24+.79*r)+side*(.41*cos(stamp))
		var skirt:=at+UP*.153+lateral*.39
		var span:=dir*step*(.61+.26*r)
		var tint:=RED.lerp(GOLD,q*.31)
		if not light:
			var ash:=skirt+UP*(.25+.52*t)
			v.ribbon(ash-span,ash+drift*(.62+t*.82),width*(.74+.42*q),COAL,breath*.63,1,phase)
		v.ribbon(skirt-span,skirt+span+drift*.37,width*(.69+.43*r),RED,(.52+.36*fuel)*heat,3,phase)
		if i%3==int(seed+floori(i/3.)*1.657)%3:
			var cloud:=root+drift*t+UP*(.28+t*(.91+q))
			dust.cloud(cloud,Vector3(1.,.69,1.)*(1.27+1.38*t+.85*q),COAL,.83*breath,phase,.56*heat)
			dust.shade(skirt,dir,4.1,width*1.21,.81*breath,1.)
		if heat<.005:continue
		var rise:=(.26+1.69*fuel)*(.77+.36*sin(phase*7.92+stamp))
		var room:=Move.clearance(host,root+UP*.83) if q>.34 else 1.
		rise*=.52+.48*room
		var lip:=root+UP*rise+drift*(.33+t*1.49)
		v.ribbon(root,lip,width*(.43+.47*fuel),tint,heat,3,phase)
		if q>.34:
			v.glow(root+UP*.19,.67+q,GOLD,heat*.57*room,1.24)
			if not light:
				var prong:=lip+side*(.35+r*.24)+UP*(.77*r-.5)
				v.ribbon(root.lerp(skirt,.68),prong,.57,RED,heat*.93,3,phase+.3)
		if light and (i%2)!=0:continue
		var spur:=drift+side*(q-.5)
		var spark:=root+spur*t+UP*(.17+fuel*.81+t*(1.-t)*(2.+5.1*r))
		v.line(spark,spark+(spur+UP)*(.065+.103*q),.028+.018*q,GOLD.lerp(HOT,r*.37),heat,1.21)

static func draw(v,dust,host,cast:Move,actor,age:float,light:bool)->void:
	if age<-.51 or age>.6:return
	_flash(v,dust,cast,actor,age)
	if age<.0:return
	for i in cast.ends.size():_lane(v,dust,host,cast,i,age/.6,light)
