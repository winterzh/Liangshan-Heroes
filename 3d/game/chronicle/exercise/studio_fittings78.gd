extends RefCounted
## 实战主体分别由地火、旗阵、飞斧、实箭和阻挡格驱动。
## 演武台没有这些对象，只按当前游标重建实物。手边光效、灰烬、霜锋仍由 Chief 绘制。

const UP := Vector3.UP
const PHI := 2.39996323
const FIRE := Color("ff7624")
const COAL := Color("783326")
const BRIGHT := Color("ffdc82")
const STEEL := Color("dfeff8")
const IRON := Color("46525a")
const FROST := Color("a8e7f5")
const DEEP := Color("3d8fbc")
const GRIP := Vector3(-.071, .0, -.344)
const BALANCE := Vector3(.003, .0, .191)
const EDGE := Vector3(.211, .0, .342)

# relics.stone 的七段矿脉与上部断面。裂火随岩石滚动，透出明亮的内层。
const SEAM := [
	Vector3(.4492,.0008,-.0336), Vector3(.2248,.2661,.032), Vector3(-.1209,.3824,.1048),
	Vector3(-.3993,.1585,.1328), Vector3(-.3972,-.1561,.102), Vector3(-.1213,-.3824,.031),
	Vector3(.2241,-.2638,-.019),
]
const RIM := [
	Vector3(.3541,.1124,.345), Vector3(.1631,.2566,.3911), Vector3(-.0836,.2905,.4025),
	Vector3(-.2306,.1134,.3706), Vector3(-.1781,-.0889,.3194), Vector3(.0405,-.2019,.2875),
	Vector3(.2489,-.0846,.2989),
]


func draw(v, e, u:float)->void:
	match e.id:
		"song_fire":
			if e.phase in ["cast","release"]:_fire(v,e,u)
		"song_banner":
			if e.phase=="release":_standards(v,e,u)
		"li_axes":
			if e.phase=="release":_orbit(v,e,u)
		"li_brawn":
			if e.phase=="passive" and e.trigger=="axes":_throw(v,e,u)
		"hua_rain":
			if e.phase in ["flight","release"]:_rain(v,e,u)
		"hua_pin":
			if e.phase in ["flight","release"]:_pin(v,e,u)
		"gong_icewall":
			if e.phase=="release":_ice(v,e,u)


# 以释放为零时刻，石底恰好触地。落石不追随正在挥动的手。
func _fire(v,e,u:float)->void:
	var falling:bool=e.phase=="cast"
	var age:float=e.age-e.duration if falling else e.age
	var base:Vector3=v.ground(e.target)
	var radius:float=e.r
	var descent:=clampf(1.+age/.40,.0,1.)
	var crust:=1.-smoothstep(.0,.19,age)
	var hot:=smoothstep(.0,.14,u) if falling else crust
	if crust>.001 and hot>.0:
		var size:=.77*crust
		var height:=.426*size+2.83*(1.-descent)*(.73+.61*descent)
		var centre:=base+UP*height
		var spin:=Basis(Vector3(.62,-.17,.66).normalized(),age*3.1+.31)
		var frame:=spin.scaled_local(Vector3.ONE*size)
		v.prop("stone",centre,frame,COAL,hot)
		for i in SEAM.size():
			var p:Vector3=centre+frame*SEAM[i]
			var q:Vector3=centre+frame*SEAM[(i+1)%SEAM.size()]
			v.line(p,q,.035*size,FIRE,hot,1.32)
			if i%2==0:
				v.line(p,centre+frame*RIM[i],.021*size,BRIGHT,hot,1.47)
			# 火被气流拉回石身后方，裂口附近短而浓，上端偏暗。
			var flank:Vector3=v.axis(TAU*float(i)/7.)
			var root:=centre+(flank*.322-UP*.21)*size
			var tip:=centre+(flank*.24+UP*(.97+.41*descent+.19*sin(24.*age+i)))*size
			v.ribbon(root,tip,.39*size,FIRE,.85*hot,3,age*2.7+.16*i)
		v.glow(centre-UP*.31*size,.6*size,BRIGHT,.73*hot,1.19)
		if falling:
			var near:=smoothstep(.63,1.,descent)*hot
			v.puff(base+UP*.06,.96,FIRE,.54*near,3,descent)
	if falling:return
	var fade:=1.-smoothstep(.74,1.,u)
	var swell:=1.-pow(1.-clampf(age/.32,.0,1.),2.)
	# 热石裂成六块，先向外弹开，落回火床后仍可见一小截炭黑断面。
	for i in 6:
		var salt:=fposmod(i*.618+.32,1.)
		var d:Vector3=v.axis(i*TAU/6.+.31*salt)
		var flight:=clampf(age/(.29+.23*salt),.0,1.)
		var bounce:=clampf((age-.29-.23*salt)/.17,.0,1.)
		var lift:=(.26+.29*salt)*4.*flight*(1.-flight)+.22*bounce*(1.-bounce)
		var p:=base+d*radius*(.12+(.36+.33*salt)*flight+.05*bounce)
		var size:=.28+.14*salt
		p+=UP*(lift+.115*size)
		v.item("chunk",p,d,size,COAL,fade,TAU*flight+.22*sin(i))
		if flight<1.:v.glow(p+UP*.04,.2,BRIGHT,fade*(1.-flight),1.24)
	# 分层铺在台面上。先是贴地扩散的火舌，再由每块燃烧点向上抽出火苗。
	var drift:=Vector3(.16,0.,.045)
	for i in 14:
		var distance:=sqrt((i+.27)/14.)
		var d:Vector3=v.axis(i*PHI+e.seed)
		var spread:=smoothstep(.0,.35,swell-.59*distance)
		if spread<=.0:continue
		var p:=base+d*(radius*.89*distance*swell)+UP*.027
		var phase:=age*1.16+float(i)*.381966
		var pulse:=.5+.5*sin(phase*10.1+sin(i*4.3))
		var reach:=(.85-.3*distance+.25*pulse)*spread*fade
		var flame:=p+drift*(.57+pulse)+UP*reach+d*.077*sin(phase*7.)
		var alpha:=spread*fade
		v.ribbon(p-d*.35,p+d*.19+UP*.06,.5,FIRE,.69*alpha,3,phase*.69)
		v.ribbon(p,flame,.32+.14*pulse,FIRE,.9*alpha,3,phase)
		if i%3==0:
			v.glow(p+UP*.085,.29,BRIGHT,.59*alpha,1.07)
			v.ribbon(p,flame.lerp(p,.49),.184,BRIGHT,.72*alpha,3,phase+.28)


# 旗杆在 banner 局部横轴约 -.295 处。让布向同一侧受风，展开时杆脚不走位。
func _standards(v,e,u:float)->void:
	var wind:Vector3=(e.side*.91+e.dir*.43).normalized()
	var front:=UP.cross(wind)
	var fade:=1.-smoothstep(.84,1.,u)
	for i in 2:
		var age:float=e.age-.114*i
		if age<=.0:continue
		var rise:=smoothstep(.0,.23,age)
		var unfurl:=smoothstep(.052,.327,age)
		var flick:=sin(age*17.+.53*i)
		var opening:=rise*(1.+.043*sin(age*19.)*exp(-age*3.8))
		var height:=(1.82 if i==0 else 1.49)*opening
		var length_f:=(1.19 if i==0 else 1.04)*(.114+.886*unfurl)
		var foot:Vector3=e.target-wind*(.61*i)+front*(.078*i)
		var pole:Vector3=(UP+wind*(.044-.085*i+.013*flick)).normalized()
		var edge:=wind.rotated(UP,.116*flick+.24*(1.-unfurl))
		var face:=pole.cross(edge).normalized()
		var across:=face.cross(pole)
		var pose:=Basis(across*length_f,face*(.87+.16*flick),pole*height)
		var root:=foot-UP*.038
		var centre:=root+pose*Vector3(.295,.0,.5)
		var hue:=Color(.078,.56,1.20) if i==0 else Color(1.09,.91,.12)
		var alpha:=fade*smoothstep(.0,.083,age)
		v.prop("banner",centre,pose,hue,alpha)
		# 铜脚扎入土中，压住两块倾斜的石楔。系带自上箍分成两条细穗。
		for s:float in [-1.,1.]:
			var peg:=foot+across*(.064*s)+UP*.013
			v.item("chunk",peg,(front+across*.39*s).normalized(),.227,Color("806657"),alpha,s*.33)
			var knot:=root+pole*height*(.849+.012*s)
			var bend:=knot+front*.052+across*(.146*unfurl)+pole*(.034*flick)
			var end:=bend+across*(.165*unfurl)+front*.063*s-pole*(.084+.043*sin(23.*age+s))
			v.ribbon(knot,bend,.037,hue,alpha,6,age)
			v.ribbon(bend,end,.022,hue,alpha,6,age)
		var tip:=root+pole*height
		v.line(tip-pole*.10*rise,tip,.023,BRIGHT,alpha,1.06)


# 斧刃沿 +X、柄沿 +Z。飞行围绕偏向斧头的重心，起收时改由缠绳握把定位。
func _blade(direction:Vector3,phase:float,bank:float,size:float)->Basis:
	if direction.is_zero_approx():direction=Vector3.BACK
	var normal:=direction.cross(UP if absf(direction.y)<.9995 else Vector3.RIGHT).normalized()
	var plane:=Basis(direction,normal.cross(direction),normal)
	plane=plane*Basis(Vector3.RIGHT,bank)*Basis(Vector3.BACK,phase)
	return Basis(plane.x,-plane.z,plane.y).scaled_local(Vector3.ONE*size)


func _axe(v,anchor:Vector3,pose:Basis,pivot:Vector3,alpha:float)->void:
	var centre:=anchor-pose*pivot
	v.prop("axe",centre,pose,IRON,alpha)
	var edge:=centre+pose*EDGE
	var heel:=centre+pose*Vector3(.206,.0,.258)
	var toe:=centre+pose*Vector3(.182,.0,.445)
	v.line(heel,edge,.015,STEEL,alpha,1.06)
	v.line(edge,toe,.012,BRIGHT,.81*alpha,1.07)


func _orbit(v,e,u:float)->void:
	var t:float=e.age
	var remaining:float=e.duration-t
	var spread:=smoothstep(.0,.216,t)*smoothstep(.0,.176,remaining)
	var lift:=.35*sin(PI*spread)
	var alpha:=smoothstep(.0,.079,u)*(1.-smoothstep(.90,1.,u))
	for i in 2:
		var palm:Vector3=e.left if i==0 else e.hand
		var a:=9.*t+PI*i
		var outward:Vector3=v.axis(a)
		var tangent:=Vector3(-sin(a),.24*cos(a+3.55*t),cos(a)).normalized()
		var height:=1.21+.25*sin(a+3.55*t)
		# 斧头经过前景时沉腕，后侧越肩而过，保留头部轮廓。
		height-=.26*pow(maxf(.0,outward.dot(Vector3(.6,.0,.8))),6.)
		var ring:Vector3=e.pos+outward*e.r+UP*height
		var p:=palm.lerp(ring,spread)+UP*lift
		var pose:=_blade(tangent,16.3*t+2.71*i,.46+.24*sin(6.*t),.59+.27*spread)
		_axe(v,p,pose,GRIP.lerp(BALANCE,smoothstep(.0,.61,spread)),alpha)


func _throw(v,e,u:float)->void:
	for i in 2:
		var k:=clampf((u-.115*i)/.77,.0,1.)
		var sign_side:=1. if i==0 else -1.
		var palm:Vector3=e.left if i==0 else e.hand
		var target:Vector3=e.target-e.side*(.49*sign_side)+UP*(.91-.21*i)
		var travel:=target-palm
		var high:=.241+.053*i
		var p:=palm.lerp(target,k)+UP*(4.*high*k*(1.-k))
		var heading:Vector3=(travel+UP*(4.*high*(1.-2.*k))).normalized()
		var pose:=_blade(heading,-TAU*k,.32*sign_side,.68+.084*sin(k*PI))
		var pivot:=GRIP.lerp(BALANCE,smoothstep(.0,.24,k)).lerp(EDGE,smoothstep(.78,1.,k))
		var fade:=smoothstep(.0,.086,k)*(1.-smoothstep(.969,1.,k))
		_axe(v,p,pose,pivot,fade)
		var prior:=maxf(.0,k-.15)
		var tail:=palm.lerp(target,prior)+UP*(4.*high*prior*(1.-prior))
		v.ribbon(tail,p,.107,FIRE,.62*fade,0,k)


# 首批沿用 Fletching77 的 13 个落点、盐值与延迟，和 Chief 的首排箭根烟完全重合。
# 第二批压缩在小场地，箭头先入土，箭尾在固定插入点上衰减摆动。
# 定身只发一箭。靶上簇成扇面的五支小翎沿用实战的锁定提示，表示随后普攻的次数。
func _pin(v,e,u:float)->void:
	var eye:=Color("a7ebde")
	var mark:Vector3=e.target+UP*e.aim_height
	var start:Vector3=e.left+UP*.083+e.dir*.104
	if e.phase=="flight":
		var travel:=1.-(1.-u)*(1.-u)
		var tip:Vector3=start.lerp(mark,travel)+UP*(.021*sin(PI*travel))
		var axis:Vector3=(mark-start+UP*(.021*PI*cos(PI*travel))).normalized()
		var lift:=smoothstep(.0,.064,u)
		v.item("arrow",tip-axis*.396,axis,.792,STEEL,lift,u*.33,1.48)
		v.line(tip-axis*(.86+.41*travel),tip-axis*.6,.034,eye,.92*lift,1.17)
		v.glow(tip,.129,eye,lift,1.64)
		return
	var dying:=1.-smoothstep(.68,1.,u)
	var flight:=1.-smoothstep(.035,.41,u)
	var aim:Vector3=(mark-start-UP*(.021*PI)).normalized()
	if flight>.01:
		v.item("arrow",mark-aim*.396,aim,.792,STEEL,flight,.33,1.48)
		v.glow(mark,.201,eye,flight,1.67)
	var shots:=clampi(int(e.fx.get("lock_shots",5)),0,9)
	var along:=Vector3(.529,0.,-.848)
	for i in shots:
		var step:=float(i)
		var open:=smoothstep(.016+.035*step,.112+.035*step,u)
		var angle:=(step-.5*float(shots-1))*.343
		var shaft:=(-UP*cos(angle)-along*sin(angle)).normalized()
		var point:=mark+UP*(.19+.044*sin(6.*u+.29*step))-shaft*.286
		v.item("arrow",point-shaft*.207,shaft,.414,eye,dying*open,.32,2.44)
		v.glow(point,.078,eye,dying*open,1.2)


func _rain(v,e,u:float)->void:
	var cast:bool=e.phase=="flight"
	var age:float=(u-1.)*.495 if cast else e.age
	if cast and u<.57:
		var rising:Vector3=(Vector3(.137,.72,1.)+UP*u*.14).normalized()
		var stem:Vector3=e.left+rising*(-.24+u*3.07)
		var bright:=smoothstep(.025,.115,u)*(1.-smoothstep(.34,.57,u))
		v.item("arrow",stem+rising*.39,rising,.78,STEEL,bright,u*.46,1.48)
		v.line(stem-rising*(.11+u*.67),stem,.033,BRIGHT,bright,1.15)
	var spin:=fposmod((e.target.x*.147+e.target.z*.272)*16.,TAU)
	var opacity:=smoothstep(.0,.17,u) if cast else 1.-smoothstep(.79,1.,u)
	for i in 22:
		var seed:=fposmod(sin(float(i+2)*15.017+spin)*145.813,1.)
		var twist:=fposmod(cos(1.7+i*23.114-spin)*198.221,1.)
		var delay:=.0 if i==0 else .071*seed
		var theta:=i*PHI+spin
		var radius:float=sqrt(float(i)/13.)*e.r*.917
		if i>=13:
			var j:=i-13
			theta=(j+3)*PHI+.76+spin+.071*twist
			radius=sqrt((j+.38)/9.)*e.r*.985
			delay=.096+.398*seed+.073*twist
		var t:=age-delay
		if t<-.311:continue
		var foot:Vector3=e.target+v.axis(theta)*radius
		var h:=Vector2(.923,.386).rotated(.34*(seed-.5)+.21*sin(spin))*(2.16+1.25*twist)
		var velocity:=Vector3(h.x,-9.13-1.92*twist,h.y)
		var falling:=minf(.0,t)
		var direction:Vector3=(velocity+Vector3.DOWN*(9.81*falling)).normalized()
		var tip:=foot+velocity*falling+Vector3.DOWN*(4.905*falling*falling)
		if t>=.0:
			var swing:=sin(91.*t)*exp(-13.*t)*(.071+.047*seed)
			direction=(direction+Vector3(swing,.0,-.33*swing)).normalized()
			tip+=velocity.normalized()*((.076+.033*seed)*smoothstep(.0,.017,t))
		var size:=.67+.126*seed
		var alpha:=opacity*smoothstep(-.311,-.264,t)
		v.item("arrow",tip-direction*(size*.5),direction,size,STEEL,alpha,TAU*seed,1.48)
		if t<.0:
			var nock:=tip-direction*size
			v.line(nock-direction*(.23+.16*twist),nock,.009,BRIGHT,.43*alpha,.78)


# 两排六棱晶柱错开半步，宽度与高度分别生长，脚下埋一段以封住接缝。
func _ice(v,e,u:float)->void:
	var step:float=e.len/9.
	var fade:=1.-smoothstep(.79,1.,u)
	for row in 2:
		for i in 9-row:
			var slot:=i-4.+row*.5
			var local:float=e.age-absf(slot)*.126/4.5
			if local<=.0:continue
			var rise:=smoothstep(.0,.175,local)*fade
			if rise<=.0:continue
			var seed:=fposmod(.618034*i+.277*row+e.seed,1.)
			var tip:=smoothstep(.0,3.9,absf(slot))
			var height:=(.95+.21*tip+.3*seed)*(.64 if row==1 else 1.)
			height*=1.-.31*smoothstep(.1,3.5,-slot)
			var lean:Vector3=e.side*(slot*.023+.131*(seed-.5))+e.dir*(.27*row-.11)
			var spine:Vector3=(UP+lean).normalized()
			var front:Vector3=spine.cross(e.side).normalized()
			var broad:=front.cross(spine)
			var reach:=height*rise
			var root:Vector3=e.target+e.side*(slot*step)+e.dir*((row-.5)*.238+.043*sin(5.*i))
			var across:=step*(4.34+seed*.39)*sqrt(rise)
			var length_f:=reach+.124*rise
			var pose:=Basis(broad*across,front*(across*.91),spine*length_f)
			var centre:=root+spine*(reach-.5*length_f)
			var tint:=DEEP.lerp(FROST,.48+.47*seed-.22*row)
			var alpha:=smoothstep(.0,.055,local)*fade
			v.prop("crystal",centre,pose,tint,alpha)
			if row==0 and i%2==0:
				var point:=root+spine*reach
				var ridge:=point-spine*(length_f*.27)+front*(across*.119)
				v.line(ridge,point,.016,FROST,alpha*(1.-smoothstep(.18,.54,local)),1.13)
