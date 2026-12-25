extends "res://chronicle/ensemble/gestures83.gd"
## 手掌、扇柄和军令仍由原动画确定。新骨位在已弯曲的手形上给增量，
## 随动画时间采样。捋须的拇指与食指先接触，其余三指沿着须梢依次放开。
const EASE:=[Vector3(-2.,-12.,-9.),Vector3(-1.,-5.,-5.),Vector3(1.,-1.,-1.),Vector3(4.,4.,1.)]
const TOUCH:=[Vector3(-6.,-15.,-10.),Vector3(1.,-3.,-2.),Vector3(-1.,-1.,-1.),Vector3(1.,2.,1.)]
const OPEN:=[Vector3(-7.,-15.,-14.),Vector3(-4.,-9.,-12.),Vector3(-2.,-7.,-11.),Vector3(1.,-4.,-6.)]
const LAG:=[.0,.008,.016,.024]
# 令牌并非圆杆。宽面朝向、掌心中心和四指角度按各自右掌标定。
const EDICT:=Vector3(-.370,.854,.145)
const CORD:=Vector3(-.210,-.430,.826)
const SONG:=[Vector3(-.33453,.83745,.15146),
		Basis(Vector3(.84066,-.36647,-.39872),Vector3(.34204,.93012,-.13373),Vector3(.41987,-.02396,.90727)),
		[-11.27,-3.56,.88,2.96,3.71]]
const GAO:=[Vector3(-.32942,.83682,.15526),
		Basis(Vector3(.88991,-.11332,-.44183),Vector3(.03902,.98401,-.17380),Vector3(.45446,.13742,.88011)),
		[-17.64,-8.79,-.26,-3.89,6.11]]
# 由展示动作求一次令牌与手的刚体关系。战场共享三档骨架的离线结果，
# 避免切换精度时换握姿。原始战斗和行军轨道保持不变。
static func set_tablet(p)->void:
	var song:bool=p.key=="song_jiang"
	if not song and p.key!="gao_qiu":return
	var guide:Array=SONG if song else GAO
	var surface:Basis=guide[1].orthonormalized()
	var grip:Transform3D=p.pose["Hand.R"]*Transform3D(surface,guide[0]-surface*EDICT)
	p.pose.Ritual=grip
	if song:
		var knot:=EDICT-CORD.normalized()*.087
		var next:=knot+Vector3(.029,.003,.008)
		var swing:=Basis(Vector3.BACK,.167)*Basis(Vector3.RIGHT,.32)
		p.prop("Hilt",knot,grip*next,swing*p.pose.Hilt.basis)


func _chain(index:int,weight:float,angles:Vector3,spread:float,roll:float)->void:
	_joint(index,weight,angles.x,spread,roll)
	_joint(index+1,weight,angles.y,.0,0.)
	_joint(index+2,weight,angles.z,.0,0.)


func sample(actor)->void:
	restore()
	var k:=smoothstep(.0,1.,1.-actor.blending/fade) if fade>.0 and actor.blending>0. else 1.
	var u:=clampf(actor.elapsed/maxf(.01,actor.duration),.0,1.)
	var clip:String=actor.clip
	var idle:=clip=="Rest" or (clip=="Idle" and actor.presence!=null)
	var key:String=actor.key.get_file()
	var plaque:Array=SONG if key=="song_jiang" else GAO
	var plated:=1. if idle and key!="wu_yong" else .0
	var time:=u
	if idle and key=="gao_qiu":time-=.034*sin(TAU*u)+.0002*sin(2.*TAU*u)
	var strike:=.0
	if clip not in ["Idle","Rest","Walk","Run","Hurt","Fall"]:
		strike=_beat(time,.037,.227,.619,.956)
	var gesture:=.0
	var pressure:=.0
	if idle:
		match key:
			"wu_yong":
				gesture=_beat(time,.077,.191,.466,.625)
				pressure=_beat(time,.188,.247,.379,.492)
			"song_jiang":
				gesture=_beat(time,.062,.223,.304,.453)
				pressure=_beat(time,.256,.437,.582,.893)
			"gao_qiu":
				gesture=_beat(time,.151,.219,.268,.317)+_beat(time,.344,.413,.464,.533)
				pressure=_beat(time,.33,.413,.494,.581)
	var rhythm:=sin(TAU*time*2.) if idle else sin(TAU*time)
	for i in 4:
		var turn:Vector3=EASE[i]
		var fan:float=SPLAY[i]*.48
		var roll:=.0
		var drift:=sin(TAU*(time*2.-LAG[i]))*.77
		if idle and key=="wu_yong":
			var take:=_beat(time-LAG[i],.172,.241,.354,.427)
			var slide:=_beat(time+.67*LAG[i],.311,.431,.474,.624)
			turn=turn.lerp(OPEN[i],gesture).lerp(TOUCH[i],take)
			turn+=Vector3(-1.,-5.,-3.)*(1.-float(i)/5.)*slide
			turn+=Vector3(2.,1.,-.71)*pressure
			if i==0:
				turn.x+=4.72*_beat(time,.247,.282,.306,.341)+4.43*_beat(time,.347,.379,.414,.477)
				turn.y+=3.01*_beat(time,.24,.278,.307,.382)
			if i==1:
				turn.x+=8.71*_beat(time,.169,.225,.259,.313)-4.45*_beat(time,.291,.32,.333,.362)
				turn.y+=3.48*_beat(time,.19,.228,.273,.317)
			fan+=SPLAY[i]*(.193*gesture+.247*take+.21*slide)
			roll=(2.3-float(i)*1.47)*gesture
			if i==0:roll+=6.5*_beat(time,.256,.283,.304,.35)
			if i==1:roll+=6.*_beat(time,.199,.226,.249,.292)
		elif idle and key=="song_jiang":
			var close:=_beat(time-LAG[i],.068,.186,.306,.476)
			turn=turn*.42+Vector3(1.6,1.3,.76)*close-Vector3(.8,1.7,1.2)*(pressure+.3*rhythm)
			fan*=.29
		elif idle and key=="gao_qiu":
			# The flat strike already contacts the drum skin. Fingers tense
			# during the approach and trail the wrist on the way up.
			turn=(turn*.42+Vector3(1.,.77,-.43)*drift)*(1.-gesture)
			fan*=.51*(1.-gesture)
		else:
			turn=turn.lerp(Vector3(1.,2.,1.),strike)
			fan*=.8*(1.-strike)
			if clip=="Fall":
				turn=turn.lerp(OPEN[i],smoothstep(.1,.8,time))
				drift*=1.-smoothstep(.0,.33,time)
		turn+=Vector3(.41,.78,.51)*drift*(1.-gesture)
		_chain(15+3*i,k,turn,fan,roll)
		# The right hand keeps the same contact points on fan or tablet.
		var squeeze:=.51*rhythm+pressure*.91+strike*.7
		var flex:=Vector3(.17,.34,.18)*squeeze
		flex.x+=float(plaque[2][i])*plated
		_chain(3*i,k,flex,.0,.0)
	var thumb:=Vector3(-2.7,-3.6,-1.5)
	if key=="wu_yong":
		thumb+=Vector3(2.,5.3,1.7)*pressure
		if idle:thumb.x+=6.51*_beat(time,.186,.225,.25,.316)
	else:thumb*=.29*(1.-gesture)
	_chain(27,k,thumb,1.6*gesture if key=="wu_yong" else 0.,(12.9 if key=="wu_yong" else .97)*pressure)
	var thenar:=Vector3(.17,.3,.21)*(.4*rhythm+pressure)
	thenar.x+=float(plaque[2][4])*plated
	_chain(12,k,thenar,.0,.0)
