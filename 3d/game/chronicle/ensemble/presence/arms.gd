extends "res://chronicle/ensemble/presence/principals.gd"
## Weapon masters, guards and scouts. All secondary grips are solved against
## the transformed prop, never a separately timed copy of its desired point.
const CUTLASS:=Vector3(-.08,-.61,.79)
const HILT_POINT:=Vector3(-.369,.849,.141)
const CLUB_GRIP:=Vector3(-.37,.842,.147)
const CLUB_LINE:=Vector3(-.126,-.544,.83)
const TUBE_GRIP:=Vector3(-.367,.84,.145)
const TUBE_LINE:=Vector3(-.106,-.557,.823)
const ARCHERS:=["hunt","nock","fletch"]
const STRUNG:=["hua_rong","liang_gong","guan_gong","zhu_gong","zhu_biao","zhang_kai","xiang_yuanzhen",
	"cai_qing","kong_ming","li_ying","ou_peng","xie_zhen","yang_chun","wang_dingliu","skeleton"]
var phrase:=""
var hand_sign:=1.
var power:=1.
var check:=.0
var action:=.0
var resolve:=.0
var glance:=.0
var carry:=.0

func accents() -> void:
	# Pause lengths and the lag between gaze, hands and weight change
	# independently. A restraint or heavy load shortens the useful arc.
	var pause:=(power-1.)*.23
	var delay:=hand_sign*.026
	check=beat(.038,.153+pause,.21+pause,.368+pause)
	action=beat(.137+pause,.329+delay,.442+pause,.635+delay)
	resolve=beat(.438+delay,.618-pause,.688+pause,.87+delay)
	glance=beat(.549+delay,.718+pause,.791+pause,.979)
	carry=beat(.055+delay,.233+pause,.676+pause,.931+delay)

func small_arm(side:float,lift:=.0,back:=.0) -> Vector3:
	var x:=.312+.027*response*side+.012*back
	var y:=.896+.018*breath+.164*lift
	var z:=.141+.12*lift-.193*back+.016*sway*side
	return Vector3(x*side,y,z)

func salute(low:Vector3,weight:float,height:=1.32) -> Vector3:
	var at:=anchor("Chest",Vector3(.047,height,.193))
	return low.lerp(at,weight)+Vector3(.08,.0,.151)*sin(PI*weight)

func single() -> void:
	var shield:=phrase=="gate" or key=="imperial"
	var watch:=phrase=="watch"
	var draw:=phrase=="inspect"
	var dash:=phrase=="signal"
	var fury:=phrase=="edge"
	var wave:=phrase=="current"
	var oath:=phrase=="vow"
	var strength:=power*(action*.61+carry*.39)
	var tuck:=.28*carry if watch else strength
	var vow:=action*.23+carry*.77 if oath else .0
	var peer:=action*.58+resolve*.42 if wave else .0
	var opening:=check*.67+resolve*.51 if fury else .0
	var snap:=action*.23+resolve*.77 if dash else .0
	var block:=beat(.139,.298,.447,.633) if shield else .0
	var work:=strength if draw else .0
	var crouch:=.006*strength+.011*opening+.012*block+.01*snap
	var gaze:=hand_sign*(10.*check-17.*glance+4.*soothed)
	if watch:gaze+=hand_sign*(12.*action+9.*check)
	if draw:gaze-=21.*work
	if dash:gaze+=9.*snap
	var wide:=.038+.008*hand_sign+.008*power
	stance(-.012+.016*sway+.022*action-.018*resolve,.015+crouch,
			2.+2.*check+6.*opening+4.*snap-4.*vow-3.*glance,
			-6.+10.*carry+7.*hand_sign*check-17.*resolve,
			3.+12.*work-6.*peer-8.*snap-5.*vow-3.*glance,gaze,1.3*sway+2.*opening,wide)
	shoulder(-1.,3.*tuck-3.*resolve,4.*work+4.*snap)
	shoulder(1.,6.*block+4.*peer+3.*snap,7.*vow+5.*snap)
	var at:=Vector3(-.368-.048*opening+.087*work-.068*resolve,1.003+.148*tuck+.094*opening-.064*peer,
			.239+.024*breath+.126*tuck+.054*block)
	if watch:at+=Vector3(-.036*check,.105*carry,.032*action)
	if fury:at+=Vector3(.021*action,.029*check,-.067*resolve)
	if dash:at+=Vector3(-.026*carry,-.021*action,-.1*snap)
	var blade:=Vector3(-.241-.18*hand_sign*soothed-.38*resolve+.89*work,
			-.459+.107*response+.62*tuck+.68*work+.421*opening,
			.844+.181*opening-.417*work)
	if key=="liu_tang":blade.y=maxf(blade.y,-.531)
	if watch:blade+=Vector3(-.281*action,.72*carry,-.164*check)
	if wave:blade+=Vector3(-.31*peer,-.37*peer,.097*peer)
	if dash:blade+=Vector3(-.25*snap,-.53*snap,.031*snap)
	if oath:blade+=Vector3(-.164*vow,.578*vow,-.28*vow)
	if shield:blade+=Vector3(-.281*block,.397*block,.011)
	var r:=arm(-1.,at,38.+6.*check,-9.+17.*tuck*hand_sign,-6.-11.*resolve)
	prop("Ritual",HILT_POINT,r,orient(CUTLASS,blade,RIGHT,Vector3(.817,.16,.243)))
	var l:=small_arm(1.,carry*.34,check*.36)
	var curl:=12.+9.*action+4.*resolve
	var roll:=11.+9.*soothed
	var hinge:=-7.+6.*breath
	if oath:
		l=salute(l,vow)
		curl+=27.*vow
		roll+=48.*vow
	elif draw:
		# Lay the free hand against the flat, never over the point.
		var where:=r+blade.normalized()*(.361+.117*resolve)
		l=l.lerp(where+Vector3(.058,.036,-.034),action)
		roll+=39.*work
	elif wave:
		var cool:=anchor("Head",Vector3(.124,1.717,.201))
		l=l.lerp(cool,peer)+Vector3(.045,.0,.116)*sin(peer*PI)
		curl-=11.*peer
		roll+=62.*peer
	elif fury:
		l=l.lerp(Vector3(.218,1.269,.304),carry)
		l+=Vector3(.03,.04,.117)*action
		curl+=29.*carry
		roll+=22.*carry
	elif watch:
		l=l.lerp(anchor("Hips",Vector3(.224,1.067,.132)),carry)
		curl+=8.*carry
	elif dash:
		l=l.lerp(Vector3(.242+.137*resolve,1.345+.108*action,.463-.119*resolve),carry)
		curl-=14.*snap
		roll+=27.*carry
	if shield:
		l=Vector3(.335-.163*block,1.052+.186*block+.024*breath,.343+.116*block)
		curl=37.
		roll=-18.-58.*block
		hinge=-14.*check
	arm(1.,l,curl,roll,hinge)

func paired() -> void:
	var light:=phrase=="prowl"
	var clash:=phrase=="clash"
	var beats:=phrase=="hammers"
	var whirl:=phrase=="wheel"
	var weight:=power*carry
	var lower:=.013*weight+.026*action if light else .009*check+.014*resolve
	var look:=hand_sign*(12.*check-18.*glance)
	if light:look+=hand_sign*(19.*action-9.*resolve)
	if clash:look+=hand_sign*(13.*resolve-9.*action)
	stance(.022*hand_sign*(check-resolve),.023+lower,2.8+1.8*check-5.*resolve+(7.*action if light else .0),
			hand_sign*(8.+12.*action-21.*resolve),2.+9.*check-7.*carry+4.*action,look,2.2*sway,.048)
	for side:float in SIDES:
		var lead:=side==hand_sign
		var lift:=action if lead else resolve
		var lag:=resolve if lead else action
		if clash:lift=lift*.53+carry*.47
		var swing:=lift*power
		var arc:=sin(phase*3.-side)*lift
		var aside:=weight*.033 if whirl else .0
		var high:=.0
		if beats:high=.077*lag
		if light:high=-.039*carry
		shoulder(side,5.*lift-2.*lag,6.*lift-4.*lag)
		var at:=Vector3(side*(.358+.055*lag+aside-.068*lift),.972+.249*swing+high+.014*breath,
				.239+.152*lift-.049*lag+.026*arc)
		if key=="qin_ming" and side>0.:
			# Check the right-hand mace, close the free hand, then release it.
			at=Vector3(.308-.136*carry+.129*resolve,1.023+.276*action+.035*resolve+.018*breath,
				.236+.103*action+.126*check-.063*resolve)
			var grasp:=21.+28.*action+8.*check-6.*resolve+3.8*sway
			arm(side,at,grasp,12.+12.*check+21.*resolve,-11.+3.*arc,Vector3(.94,-1.26,-.712))
			fingers(side,grasp,7.+8.*action)
			continue
		if clash:at.x-=side*.101*lift
		if light:at+=Vector3(.115*side*lag,.063*lift,.059*lift)
		var pitch:=-22.-45.*lift-12.*lag-6.*arc
		var yaw:=side*(10.+11.*lag+7.*arc)
		var tilt:=side*(3.-19.*lift)
		if whirl:
			pitch-=10.*weight
			yaw+=side*(7.*lag-6.*lift)
		if beats:
			pitch-=8.*lag
			tilt-=side*5.*lag
		if clash:
			tilt+=21.*side*lift
			yaw-=side*18.*lift
		if light:pitch+=4.*lag
		var weapon:=turn(pitch,yaw,tilt)
		var hand:=arm(side,at,34.+8.*check,.0,.0,Vector3(side*.84,-1.23,-.57),weapon)
		if side<0.:prop("Ritual",GRIP_R,hand,weapon)
	if key=="hu_sanniang":
		var ring:=Vector3(-.241,1.089,.021)
		prop("Hilt",bind.Hilt.origin,anchor("Hips",ring),pose.Hips.basis*turn(88.+3.*response,-47.,4.),.45)

func polearm() -> void:
	var paddle:=phrase=="oar"
	var planted:=phrase=="sentry" or phrase=="beard"
	var hook:=phrase=="hook"
	var joust:=phrase=="joust"
	var opening:=.342*check+.658*action
	var slide:=.351*action+.649*resolve
	var stroke:=power*(.61*action+.39*resolve)
	var go:=stroke if joust else .0
	var pull:=stroke if hook else .0
	var steer:=stroke if paddle else .0
	var left:=hand_sign<0.
	var focus:=hand_sign*(15.*check-13.*glance+5.*response)+7.*action
	var stoop:=.011*pull+.008*steer+.014*go
	var wide:=.036 if planted else .047
	if planted:focus+=hand_sign*13.*action
	if hook:focus-=14.*pull
	stance(.022*soothed+.019*(go-steer),.016+stoop,1.7+5.*go+3.*steer-4.*resolve,
			-6.+11.*opening-14.*resolve+5.*hand_sign,8.*pull+4.*opening-6.*glance,focus,
			1.7*sway+2.*steer,wide)
	shoulder(-1.,2.*slide-2.*go,5.*go-3.*pull)
	shoulder(1.,3.*check+2.*slide,6.*go+4.*steer)
	if planted:
		# Set the foot of the pike an inch outside the shoe line.
		var lean:=Vector3(-.102+.044*carry+.041*soothed,1.,-.146+.044*hand_sign*glance)
		var axis:=lean.normalized()
		var base:=Vector3(-.241,.002,.285)
		var grip:Vector3
		var station:=.219 if phrase=="beard" else .0
		if phrase=="beard":
			# The shaft passes across the thumb web. Seat the palm above
			# the dragon's lower ferrule while the left hand combs the beard.
			base.z+=.186
			var hold:=orient(Vector3(.118,-.555,.824).normalized(),axis,RIGHT,RIGHT)
			grip=arm(-1.,base+axis*(.931+station),17.+3.*opening,.0,.0,
					Vector3(-.33,-1.51,-.24),hold,Vector3(-.357,.8518,.141))
			fingers(-1.,17.+3.*opening,17.)
		else:
			grip=arm(-1.,base+axis*.931,33.+6.*opening,-4.+11.*carry,-3.-12.*slide)
		prop("Ritual",SHAFT_GRIP+SHAFT.normalized()*station,grip,orient(SHAFT,axis,RIGHT,FORWARD))
		var glove:=small_arm(1.,.16)
		if phrase=="beard":
			var comb:=beat(.111,.312,.457,.689)
			var stroke2:=beat(.321,.47,.613,.748)
			var chin:=anchor("Head",Vector3(.045,1.516-.119*stroke2,.168+.052*stroke2))
			glove=glove.lerp(chin,comb)+Vector3(.053,.0,.103)*sin(comb*PI)
			pivot("Beard","Head",turn(-13.*stroke2,2.*response,4.*stroke2))
		else:
			var belt:=anchor("Hips",Vector3(.206,1.072,.141))
			glove=glove.lerp(belt,carry).lerp(Vector3(.23,1.231,.255),.26*resolve)
		arm(1.,glove,9.+17.*action,13.-24.*action,-4.-8.*opening,Vector3(.76,-1.43,-.27))
		return
	var at:=Vector3(-.318-.052*action+.061*resolve,1.046+.068*opening-.03*slide,
			.309+.039*slide+.015*breath)
	var angle:=Vector3(.703+.242*action,.653-.268*opening+.133*glance,.061+.077*response)
	if paddle:
		at+=Vector3(-.031*check,.192*steer,.051*action)
		angle+=Vector3(.009,-.764*steer,.102*action)
	elif hook:
		at+=Vector3(.091*resolve,.041*pull,.043*action)
		angle+=Vector3(.09*action,-.417*pull,.139*check)
	elif joust:
		at+=Vector3(-.091*check+.074*go,-.016*go,-.131*opening-.024*go)
		angle+=Vector3(-.357*go,-.379*go,.555*go)
	else:
		at+=Vector3(.058*action,.014*check,.019*slide)
		angle+=Vector3(-.153*resolve,.157*resolve,.103*action)
	if left:angle.y-=.053*carry
	var line:=angle.normalized()
	var h:=arm(-1.,at,33.+5.*check,5.+9.*slide,-11.+7.*check)
	prop("Ritual",SHAFT_GRIP,h,orient(SHAFT,line,RIGHT,FORWARD))
	var spacing:=.514+.046*opening-.084*slide-.068*go
	arm(1.,h+line*spacing,34.-12.*opening,15.+11.*steer-7.*pull,-4.+9.*opening)

func club() -> void:
	var fire:=phrase=="powder"
	var raised:=phrase=="stave"
	var ward:=phrase=="ward"
	var main:=carry*power
	var inspect:=resolve if fire else check
	var pose_low:=carry*.012 if raised else .004*action
	stance(-.023+.041*resolve,.016+pose_low,2.+3.*check-3.*glance,
			-9.+11.*action-7.*resolve,3.+11.*inspect-8.*glance,
			hand_sign*(11.*check-18.*glance)-6.*inspect,1.8*response,.039)
	shoulder(-1.,4.*action-3.*resolve,4.*action)
	shoulder(1.,2.*resolve,8.*inspect)
	var centre:=Vector3(-.304-.064*action+.034*resolve,1.054+.096*carry+.024*breath,
			.268+.091*action+.018*soothed)
	var line:=Vector3(.651+.214*action,.672-.41*action,.097+.074*sway)
	if fire:
		centre+=Vector3(.027*inspect,.021*inspect,.058*inspect)
		line+=Vector3(.106,-.481*inspect,.137*inspect)
	elif raised:
		centre.y+=.074*main
		line.y-=.598*action+.117*check
	else:
		line+=Vector3(-.96+.088*action,.54*carry,.129*action)
		centre.y-=.082*resolve
	line=line.normalized()
	var h:=arm(-1.,centre,34.+5.*action,9.*hand_sign*resolve,-13.+8.*check)
	prop("Ritual",TUBE_GRIP if fire else CLUB_GRIP,h,orient(TUBE_LINE if fire else CLUB_LINE,line,RIGHT,FORWARD))
	if ward:
		var palm:=salute(small_arm(1.,.36),carry*.59)
		arm(1.,palm,12.+21.*resolve,7.+25.*check,-11.*resolve)
	else:
		var length:=.419+.132*beat(.167,.309,.426,.578)-.075*resolve
		var grip:=h+line*length
		if fire:grip.y-=.018
		arm(1.,grip,32.-13.*inspect,(9.+25.*resolve) if fire else -6.+15.*action,5.-8.*resolve)

func archer() -> void:
	var hunt:=phrase=="hunt"
	var care:=phrase=="fletch"
	var raised:=power*(.58*carry+.42*action)
	var reach:=beat(.083,.325,.477,.8) if hunt else beat(.139,.267,.561,.719)
	var string:=beat(.295,.412,.477,.606)
	var point:=hand_sign*(10.*check-13.*glance)
	if hunt:point+=17.*hand_sign*resolve
	stance(.019-.032*carry,.012+.011*action,2.6+2.*action-3.*glance,-8.+7.*check+9.*action,
			4.+8.*string-6.*resolve,point,1.5*response,.031)
	shoulder(1.,3.*action,4.*reach)
	shoulder(-1.,4.*reach,9.*string)
	var at:=Vector3(.371-.149*raised,.976+.176*raised+.023*breath,.274+.14*carry)
	var q:=turn(-8.+8.*reach,19.+27.*reach,-17.+16.*reach-9.*resolve)
	if hunt:
		q=turn(-14.+8.*check,31.+11.*raised,-21.-16.*resolve)
		at+=Vector3(.03*action,.078*resolve,.029*action)
	if care:
		q=turn(-8.+10.*raised,33.,-9.+12.*check)
		at+=Vector3(.01,.017*check,-.066*reach)
	var bow:=arm(1.,at,36.+5.*string,11.+17.*raised,-6.-7.*raised,Vector3(.99,-1.,-.71),ID,BOW)
	if key in STRUNG:
		# Earlier garrison archers were exported with the same relaxed bow
		# pitch and separate silk midpoint as Hua Rong.
		var dress:=turn(67.,.0,.0)
		var pull:=.03*string if phrase=="nock" else .0
		prop("Hilt",BOW+dress*BOW_STRING,bow+q*BOW_STRING-Vector3(.89,.0,.45)*pull,q*dress.transposed())
		prop("Ritual",BOW,bow,q*dress.transposed())
	else:
		prop("Ritual",BOW,bow,q)
	var other:=small_arm(-1.,.56*carry)
	var inspect:=bow+q*BOW_STRING+Vector3(-.024,.087*string-.028,-.009)
	if phrase=="nock" and key in STRUNG:inspect+=Vector3(-.027,-.087,-.014)*string
	if hunt:
		inspect=anchor("Head",Vector3(-.102,1.708,.208))
		other=other.lerp(inspect,reach)+Vector3(-.053,.0,.124)*sin(PI*reach)
	elif care:
		inspect=bow+q*(BOW_STRING+Vector3(.0,.09+.156*string,.0))
		other=other.lerp(inspect+Vector3(-.024,.0,-.013),reach)
	else:
		other=other.lerp(inspect,reach)
	arm(-1.,other,12.+9.*reach,-11.-33.*reach,-8.+13.*string,Vector3(-.81,-1.39,-.37))
