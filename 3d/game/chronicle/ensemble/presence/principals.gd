extends "res://chronicle/ensemble/presence/posture.gd"
## Ten exhibition sequences. t is one closed cycle, independent of the
## animation player's sample rate. Coordinates are in Human_02 metres.
const TOKEN:=Vector3(-.37,.854,.145)
const SCROLL:=Vector3(-.21,-.43,.826)
const SHAFT:=Vector3(-.106,-.612,.785)
const SHAFT_GRIP:=Vector3(-.367,.845,.148)
const MOON:=Vector3(-.107,-.58,.806)
const BOW:=Vector3(.378,.858,.144)
const BOW_STRING:=Vector3(.01795,.0,-.157)
var key:=""
var t:=.0

func beat(a:float,b:float,c:float,d:float) -> float:
	return smoothstep(a,b,t)*(1.-smoothstep(c,d,t))

func vanish() -> void:
	var grip:Vector3=bind.Ritual.origin
	prop("Ritual",grip,anchor("Hand.R",grip),ID,.0001)

func feather() -> void:
	var rub:=beat(.085,.234,.389,.588)
	var stroke:=beat(.241,.416,.52,.74)
	var thought:=beat(.055,.18,.28,.463)
	var nod:=beat(.381,.49,.526,.61)
	var listen:=beat(.45,.649,.775,.993)
	var fan:=sin(phase*5.-.3)*(.35+.65*listen+.32*(1.-rub))
	var follow:=sin(phase*5.-.8)
	stance(.021*sway,.008,1.+2.*thought,-6.+8.*listen,5.*thought+4.*nod-6.*listen,
			10.-18.*thought+9.*listen,1.2*soothed,.009)
	shoulder(1.,3.*rub,9.*rub)
	shoulder(-1.,fan*2.,2.2*listen)
	var at:=Vector3(-.304-.061*rub+.028*follow,1.104+.044*fan+.064*listen,.316+.032*fan)
	var h:=arm(-1.,at,34.,-9.+11.*follow,-12.+7.*fan)
	var aim:=turn(21.+26.*fan-8.*rub,12.+6.*sway,-2.+7.*rub)
	prop("Ritual",TOKEN,h,aim*orient(SCROLL,UP))
	var detailed:=key=="wu_yong"
	var path:=Vector3(.041-.013*stroke,1.534-.094*stroke,.15+.037*stroke)
	if detailed:
		path=Vector3(.036-.002*stroke,1.515-.073*stroke,.142+.055*stroke)
	var chin:=anchor("Head",path)
	var low:=Vector3(.192+.046*sway,1.011+.027*response,.223+.038*soothed)
	var hand:=low.lerp(chin,rub)+Vector3(.053,.0,.147)*sin(rub*PI)
	var palm_turn:=8.-27.*rub+6.*stroke
	if detailed:palm_turn-=5.*rub+9.*stroke
	arm(1.,hand,9.+20.*rub+6.*stroke,palm_turn,-8.-12.*rub,Vector3(.75,-1.46,-.32))
	if detailed and rub>.0:
		# 先绕腕内转，再让前臂和肘追到新的掌心方向。指骨不平移。
		var place:=beat(.108,.221,.373,.526)
		var local_head:Basis=pose.Head.basis
		var attitude:=turn((12.8-4.8*stroke)*place,7.6*place,3.3*place)
		var fixed:Basis=local_head*attitude*local_head.transposed()*pose["Hand.L"].basis
		var matched:=hand+local_head*Vector3(.001,-.0078,-.0104+.011*stroke)*place
		arm(1.,matched,9.+20.*rub+6.*stroke,palm_turn,-8.-12.*rub,Vector3(.75,-1.46,-.32),fixed)
	pivot("Beard","Head",turn(-10.*stroke-1.3*response,2.*sway,5.*stroke-1.2*sway))

func counsel() -> void:
	var ponder:=beat(.04,.191,.311,.465)
	var inhale:=beat(.233,.341,.448,.7)
	var up:=beat(.284,.524,.748,.962)
	var accept:=beat(.647,.702,.744,.808)
	stance(.012-.035*up,.007+.004*ponder,2.6+3.2*ponder-5.8*up,6.1-10.*up,
			4.+9.5*ponder-16.*up+4.*accept,-7.-8.*ponder+22.*up,-1.5*soothed,.019)
	for side:float in SIDES:shoulder(side,2.6*inhale-3.*ponder,-10.+2.*up)
	var at:=anchor("Hips",Vector3(-.045,.947+.037*inhale,-.264-.013*up))
	var hand:=arm(-1.,at,36.,-18.+4.*soothed,-6.,Vector3(-.55,-1.28,-.55))
	var cover:=Vector3(.073,.079-.02*inhale,-.022)
	if key=="song_jiang":cover+=Vector3(.029,.023,-.037)
	arm(1.,hand+cover,21.+13.*inhale,21.+8.*sway,1.,Vector3(.49,-1.29,-.55))
	var axis:=Vector3(-.27-.18*up,-.866,-.26-.027*soothed)
	prop("Ritual",TOKEN,hand,orient(SCROLL,axis))
	var knot:=TOKEN-SCROLL.normalized()*.087
	prop("Hilt",knot,anchor("Ritual",knot),turn(-8.+3.*soothed,6.-8.*up,12.+3.5*sway))

func seal() -> void:
	var gather:=beat(.062,.273,.633,.869)
	var hold:=beat(.218,.364,.417,.536)
	var sweep:=beat(.334,.471,.512,.744)
	var release:=beat(.512,.638,.692,.823)
	var nod:=beat(.079,.196,.25,.37)
	stance(.014-.037*sweep,.008+.008*hold,1.8+2.*gather-5.*release,-6.+13.*sweep,
			4.+6.*nod-11.*release,-4.+8.*sway+6.*release,1.4*soothed,.026)
	shoulder(-1.,4.*hold,8.*release)
	shoulder(1.,3.*gather,7.*gather)
	var at:=Vector3(-.232+.112*gather+.129*sweep,1.038+.284*gather+.109*hold+.049*release,
			.226+.088*gather+.103*release+.019*breath)
	var point:=arm(-1.,at,19.+43.*gather,3.-21.*gather,-4.-28.*gather,
			Vector3(-.39,-1.61,-.38))
	var fold:=Vector3(.204+.035*sway,1.083+.028*response,.228)
	var support:=point+Vector3(.134-.061*gather,-.112,.036)
	arm(1.,fold.lerp(support,gather)+Vector3(.032,-.054,.021)*sin(gather*PI),
			16.+15.*gather,19.+47.*gather,-18.*gather)
	vanish()

func lance(master:=false) -> void:
	var prepare:=beat(.031,.154,.203,.329)
	var level:=beat(.172,.364,.483,.639)
	var slide:=beat(.272,.385,.716,.88)
	var test:=beat(.419,.497,.543,.689)
	var high:=beat(.537,.706,.786,.964)
	stance(-.019+.032*level-.021*high,.018+.019*level,3.2*level-2.*high,
			-6.+10.*prepare+17.*level-8.*high,1.+11.*prepare+9.*level-7.*high,
			6.-15.*prepare+18.*test-12.*high,1.1*soothed,.046)
	shoulder(1.,3.*high,6.*slide)
	shoulder(-1.,2.*level,9.*test)
	var lower:=Vector3(-.339-.047*level+.062*slide,1.044-.077*prepare+.066*level-.041*high,
			.303+.016*breath+.056*test)
	var axis:=Vector3(.67+.32*level-.167*high,.732-.509*level+.12*high,.064+.137*test-.039*sway)
	if master:
		lower+=Vector3(.062+.14*level,-.022+.242*level,.016)
		axis=Vector3(.724+.238*level-.082*high,.61-.96*level+.09*high,.102+.14*level-.028*high)
	axis=axis.normalized()
	var grip:=arm(-1.,lower,34.-8.*prepare,-9.+13.*level,-16.+9.*test)
	prop("Ritual",SHAFT_GRIP,grip,orient(SHAFT,axis,RIGHT,FORWARD))
	var spacing:=.527-.114*slide+.104*level-.031*high
	arm(1.,grip+axis*spacing,34.-15.*prepare-7.*test,14.+8.*slide,9.-23.*high)

func monk() -> void:
	var shrug:=beat(.082,.224,.243,.36)
	var shoulder_roll:=beat(.205,.312,.36,.542)
	var answer:=beat(.448,.551,.593,.763)
	var glance:=beat(.424,.618,.747,.927)
	stance(-.023+.056*answer,.026+.017*shoulder_roll,1.+5.*shoulder_roll-3.*answer,
			6.-17.*glance,13.*shoulder_roll-7.*glance,-9.+32.*glance,4.*shrug-5.*answer,.058)
	shoulder(-1.,12.*shrug-8.*answer,-9.*shrug+12.*shoulder_roll)
	shoulder(1.,-7.*shrug+17.*answer,6.*shrug-5.*answer)
	# Both crescent points keep their distance to the ground. Small lever
	# motion above a fixed shoe allows the right shoulder to settle forward.
	var aim:=Vector3(-.048+.065*answer+.029*sway,1.,-.155+.03*shrug)
	var roll:=orient(MOON,aim,RIGHT,FORWARD)
	var horizon:=(roll*MOON.normalized()).y*1.11
	horizon+=absf((roll*MOON.cross(RIGHT).normalized()).y)*.121
	var root:=Vector3(-.426,.0,.402)
	var at:=root+aim*(horizon+.002)
	var hand:=arm(-1.,at,38.-10.*answer,-12.*shrug,-12.*answer)
	prop("Ritual",Vector3(-.368,.85,.148),hand,roll)
	var belt:=anchor("Hips",Vector3(.296,1.026,.094))
	var fore:=Vector3(.434+.091*answer,1.078+.157*answer,.196+.106*answer)
	arm(1.,belt.lerp(fore,answer),22.+25.*answer,17.+32.*answer,-14.*shrug,
			Vector3(1.,-.47,-.66))

func brawler() -> void:
	var brace:=beat(.031,.163,.234,.364)
	var close:=beat(.092,.238,.684,.892)
	var spread:=beat(.249,.421,.503,.63)
	var turn_l:=beat(.436,.581,.657,.776)
	var turn_r:=beat(.577,.692,.746,.866)
	stance(.009-.036*turn_l+.033*turn_r,.024+.022*brace+.016*turn_l,
			1.6+4.*brace-7.*spread,-7.+12.*spread+18.*turn_l-14.*turn_r,
			4.+9.*brace-12.*spread,3.-14.*turn_l+19.*turn_r,1.76*sway,.057)
	for side:float in SIDES:
		var next:=turn_l if side>0. else turn_r
		var echo:=turn_r if side>0. else turn_l
		var wide:=beat(.256+side*.014,.431+side*.018,.511+side*.019,.652+side*.023)
		next*=1.-.76*wide
		echo*=1.-.55*wide
		shoulder(side,7.*wide-3.*next,9.*brace-6.*wide+4.*next)
		var at:=Vector3((.354-.188*brace+.261*wide-.177*next)*side,
				.922+.339*brace+.413*wide+.411*next+.126*echo+.013*breath,
				.165+.207*brace+.075*wide+.255*next+.084*echo)
		arm(side,at,9.+49.*close,side*(8.+61.*brace+41.*wide+33.*next),
				-7.-7.*next,Vector3(.63*side,-1.1,-.48))
		fingers(side,12.+64.*close,16.*close)
	var gourd:=Vector3(-.274,.943,-.052)
	prop("Hilt",gourd,anchor("Hips",gourd+Vector3(.054,.0,-.008)),pose.Hips.basis*turn(6.+2.*sway,.0,-7.+3.*spread))

func cuff() -> void:
	var fold:=beat(.032,.202,.586,.843)
	var brush:=beat(.19,.293,.531,.682)
	var slide:=beat(.28,.415,.442,.583)
	var pass_again:=beat(.428,.479,.497,.583)
	var chin:=beat(.085,.25,.477,.626)
	var glance:=beat(.473,.66,.755,.944)
	stance(.027-.052*glance,.011,1.+2.*fold,7.-14.*glance,1.+15.*chin-9.*glance,
			-3.-8.*chin+19.*glance,-2.2*fold,.022)
	shoulder(1.,4.*fold,5.*slide)
	shoulder(-1.,1.6*brush,16.*brush)
	var left:=Vector3(.322+.027*sway,.902+.022*breath,.144)
	arm(1.,left.lerp(Vector3(-.015,1.235+.019*slide,.389),fold),
			4.+9.*slide,9.+32.*fold-18.*slide,-6.-14.*slide)
	var cuff_local:=Vector3(.35-.025*slide,1.021+.076*slide-.058*pass_again,.105)
	var fabric:=anchor("Forearm.L",cuff_local)+Vector3(.0,.06,.06)
	var loose:=Vector3(-.313-.025*sway,.93+.028*response,.17+.022*breath)
	var near:=loose.lerp(Vector3(-.143,1.172,.329),fold)
	arm(-1.,near.lerp(fabric,brush),8.+17.*brush-6.*slide,-9.-59.*brush,-8.+11.*fold)

func double_axe() -> void:
	var tense:=beat(.078,.143,.18,.315)
	var heave:=beat(.431,.531,.578,.691)
	var size_up:=beat(.631,.752,.813,.958)
	stance(-.023+.05*heave,.032+.021*tense+.013*size_up,4.+4.*tense-5.*heave,
			3.-17.*tense+14.*heave,6.+12.*tense-8.*heave,6.-25.*tense+13.*heave,3.*sway,.068)
	for side:float in SIDES:
		var h:=t if side<0. else fposmod(t-.321,1.)
		var heft:=smoothstep(.145,.267,h)*(1.-smoothstep(.291,.426,h))
		var roll:=smoothstep(.251,.315,h)*(1.-smoothstep(.391,.487,h))
		var ring:=sin(TAU*(h-.145)*4.)*roll
		shoulder(side,7.*heft-6.*roll,4.*heft+5.*size_up)
		var at:=Vector3(side*(.398+.074*heft+.081*size_up),
				.952+.323*heft+.02*ring+.132*size_up,.218+.151*heft+.091*size_up)
		var weapon:=turn(-34.-39.*heft-17.*size_up+13.*ring,side*(9.+12.*roll),side*(4.-14.*heft))
		var hand:=arm(side,at,35.+6.*roll,0.,0.,Vector3(.88*side,-1.,-.61),weapon)
		if side<0.:prop("Ritual",GRIP_R,hand,weapon)

func longbow(hua:=true) -> void:
	var raise:=beat(.044,.234,.679,.895)
	var test:=beat(.207,.31,.644,.741)
	var draw:=beat(.299,.416,.456,.5)
	var settle:=beat(.508,.581,.612,.641)
	var sight:=beat(.523,.656,.726,.876)
	stance(.017-.038*test,.011,2.+2.3*raise-4.*sight,-9.+8.*test,
			3.+10.*raise-19.*sight,12.-16.*test+11.*sight,1.8*test,.028)
	shoulder(1.,4.*raise,6.*draw)
	shoulder(-1.,1.+2.*test,9.*test)
	var bind_dress:=turn(67.,.0,.0) if hua else ID
	var q:=turn(-7.+8.*raise,21.+22.*raise,-14.+14.*raise-7.*sight)*bind_dress.inverse()
	var left:=Vector3(.364-.122*raise,.982+.187*raise+.022*draw+.019*breath,.274+.159*raise)
	var shaft:=arm(1.,left,32.+8.*raise,6.+17.*raise,-2.-11.*raise,
			Vector3(1.03,-1.,-.71),ID,BOW)
	prop("Ritual",BOW,shaft,q)
	var cross:=BOW+bind_dress*BOW_STRING
	var recoil:=sin(phase*32.)*beat(.486,.507,.523,.556)
	var knot:=anchor("Ritual",cross)-Vector3(.84,.0,.51)*(.112*draw+.036*settle+.009*recoil)
	if hua:prop("Hilt",cross,knot,q)
	var loose:=Vector3(-.324-.018*sway,.929+.018*response,.172+.013*breath)
	var gather:=loose.lerp(Vector3(-.123,1.122,.241),raise)
	arm(-1.,gather.lerp(knot-Vector3(.029,.017,.012),test),11.+17.*test,
			-11.-43.*raise,-.5+14.*test)
