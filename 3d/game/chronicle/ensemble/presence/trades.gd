extends "res://chronicle/ensemble/presence/arms.gd"
## Commanders, trades and campaign variants. Shared chassis, distinct tasks.

func dispatch() -> void:
	accents()
	match phrase:
		"inspect","vow","watch","edge","current","signal","gate":single()
		"wheel","prowl","hammers","clash":paired()
		"axes":double_axe()
		"hunt","nock","fletch":archer()
		"oar","sentry","joust","hook","beard","spear":polearm()
		"ward","stave","powder":club()
		"edict","drum":orders()
		"fan":advice()
		"scroll","verse","scribe","pulse":reading()
		"bundle","wine","lamp","stone":carried()
		"basket","greet":labour()
		"stock","rope","wounded","dummy":convalesce()
		"fists":
			match key:
				"wu_song_mengzhou":_jade_guard()
				"jiang_menshen_fists":_gate_guard()
				_:boxing()

var drum_tier:=0

func orders() -> void:
	var drum:=phrase=="drum"
	var command:=beat(.256,.39,.506,.688)
	var tap:=beat(.178,.24,.258,.32)+beat(.36,.426,.448,.53)
	var easy:=beat(.037,.229,.602,.884)
	var sweep:=.13*check+.61*command+.26*resolve
	stance(.015*soothed+.012*command,.008+.004*check,2.+2.6*check-3.*command,
			4.-11.*sweep+5.*hand_sign*check,2.+7.*check-7.*command+3.*tap,
			hand_sign*(7.+11.*check-24.*resolve),1.1*soothed,.016)
	shoulder(-1.,5.*sweep,7.*sweep)
	shoulder(1.,3.*easy,-3.*resolve)
	var grip:=Vector3(-.224+.143*easy-.117*command,1.079+.202*sweep+.026*breath,
			.228+.209*command+.016*response)
	if drum:grip+=Vector3(-.068,.103*action,.096*check)
	var h:=arm(-1.,grip,36.+5.*command,-11.+8.*resolve,-12.*sweep)
	var aim:=Vector3(.29-.419*command,.769+.13*response-.294*command,.16+.287*sweep)
	prop("Ritual",TOKEN,h,orient(SCROLL,aim))
	if drum:
		const Drum=preload("res://chronicle/ensemble/drum77.gd")
		Drum.place(self,key,tap)
		var gap:=(.091+.061*easy+.006*breath)*(1.-tap)
		Drum.strike(self,key,gap,.78*(1.-tap),easy,drum_tier)
	else:
		var belt:=anchor("Hips",Vector3(.226,1.062,.106))
		var palm:=belt.lerp(h+Vector3(.084,.135,.009),check*.44)
		palm=palm.lerp(Vector3(.128,1.311,.381),resolve)
		arm(1.,palm,16.-9.*resolve,21.*resolve+7.*soothed,3.-8.*sweep)

func advice() -> void:
	var mystic:=key=="fan_rui"
	var warding:=.63*action+.37*carry
	var explain:=.68*resolve+.32*carry
	var cool:=sin(phase*4.)*(1.-.69*action)
	var answer:=sin(phase*4.-.75)
	var high:=.051*action if mystic else -.022*check
	stance(.018*sway,.011+.004*action,2.+2.*check-4.*resolve,
			-4.+10.*check-6.*resolve,4.+6.*check-8.*resolve,
			hand_sign*(14.*action-16.*glance+4.*soothed),1.5*sway,.025)
	shoulder(-1.,2.*cool,4.*warding)
	shoulder(1.,4.*resolve,6.*action)
	var hand:=Vector3(-.299+.107*warding,1.062+.039*cool+.104*warding+high,
			.251+.128*warding+.027*answer)
	var at:=arm(-1.,hand,33.+5.*check,-9.+9.*cool,-11.+6.*answer)
	var tip:=turn(17.+24.*cool+18.*warding,9.+16.*action,-9.*warding+12.*resolve)
	prop("Ritual",TOKEN,at,tip*orient(SCROLL,UP))
	var cue:=Vector3(.224,.998,.196)
	if mystic:
		cue=cue.lerp(Vector3(.202,1.449,.334),explain)
		cue+=Vector3(.068*action,.026*resolve,.073*check)
	else:
		cue=cue.lerp(Vector3(.185+.086*resolve,1.244,.383),explain)
		cue+=Vector3(-.078,.079,.037)*action
	arm(1.,cue,19.-14.*resolve+18.*check,12.+47.*resolve,-2.-16.*resolve,Vector3(.72,-1.23,-.41))

func reading() -> void:
	var pulse:=phrase=="pulse"
	var sing:=phrase=="verse"
	var scribe:=phrase=="scribe"
	var read:=beat(.057,.245,.451,.723)
	var sweep:=beat(.207,.381,.435,.639)
	var finish:=beat(.463,.628,.732,.895)
	var arc:=sin(phase*4.)*sweep
	var tap:=sin(phase*6.+.5)*action
	stance(.019*soothed,.008,1.+2.*read-2.*finish,
			3.+4.*check-9.*finish,3.+12.*read-7.*glance,
			hand_sign*(8.*check-12.*finish)+7.*sweep,1.7*sway,.019)
	shoulder(-1.,2.1*carry,4.*read)
	shoulder(1.,2.*finish,7.*read)
	var grip:=Vector3(-.229+.111*read,1.061+.17*read+.024*breath,.231+.096*carry)
	var axis:=Vector3(.449+.494*read,.76-.711*read,.113+.067*response)
	if scribe:
		grip.x-=.064*read
		axis.y+=.31*read
	if sing:
		grip.x-=.038*read
		grip.y+=.023*tap
		axis.y+=.19*carry
	if pulse:
		grip+=Vector3(.051*resolve,.043*resolve,.061*sweep)
		axis=Vector3(-.66,-.13,.48)
	axis=axis.normalized()
	var h:=arm(-1.,grip,31.+5.*read,-7.+14.*read,-7.-6.*action)
	prop("Ritual",TOKEN,h,orient(SCROLL,axis,RIGHT,FORWARD))
	var rest:=Vector3(.271+.027*sway,.961+.017*breath,.167)
	var press:=h+axis*(.164-.078*sweep)
	var stop:=Vector3(.023,.023,.009)
	var palm:=rest.lerp(press+stop,read)
	var curl:=16.+7.*sweep
	if scribe:
		palm=rest.lerp(h+Vector3(.274+.071*arc,.129-.092*sweep+.036*tap,.045),read)
		curl-=9.*sweep
	elif sing:
		palm=rest.lerp(Vector3(.204+.106*resolve,1.212+.127*resolve+.051*arc,.338),carry)
		curl-=9.*resolve
	elif pulse:
		var wrist:=anchor("Forearm.R",Vector3(-.361,.986,.111))
		palm=rest.lerp(wrist+Vector3(.049,.062+.005*tap,.016),read)
		curl=13.+7.*tap
	palm+=Vector3(.068,.042,.11)*sin(read*PI)
	arm(1.,palm,curl,14.+39.*read,-11.*sweep,Vector3(.77,-1.18,-.41))

func carried() -> void:
	var lamp:=phrase=="lamp"
	var wine:=phrase=="wine"
	var stone:=phrase=="stone"
	var q:=beat(.124,.32,.531,.712)
	var tilt:=beat(.251,.389,.456,.561)
	var offer:=beat(.462,.602,.703,.88)
	var pulse:=sin(phase*4.-.62)*action
	var impulse:=sin(phase*3.)*resolve
	var main:=.61*action+.39*carry
	var focus:=hand_sign*(11.*check-17.*glance)
	if lamp:focus-=13.*q
	if wine:focus+=9.*offer
	if stone:focus-=15.*action
	stance(.022*soothed-.013*action,.012+.007*check,2.+3.*check-3.*q,
			4.+8.*check-12.*offer,4.+8.*q-7.*glance,focus,1.8*sway,.026)
	shoulder(-1.,5.*main,7.*offer)
	shoulder(1.,2.*check,5.*q)
	var where:=Vector3(-.338+.142*main,.963+.287*main,.212+.151*main)
	var other:=small_arm(1.,.27*check)
	var orient_prop:=turn(.0,7.*sway,5.*soothed)
	var at:=TUBE_GRIP
	var fingers_open:=.0
	if lamp:
		where=Vector3(-.346-.108*check+.162*offer,1.139+.294*q+.041*breath,.277+.193*action)
		other=salute(other,carry*.81,1.16)
		orient_prop=turn(-9.*response,11.*sway,8.*pulse)
	elif wine:
		where+=Vector3(.106*tilt+.136*offer,.092*tilt+.033*offer,.097*offer)
		orient_prop=turn(-4.-21.*tilt+17.*offer,9.*sway,-17.*tilt+5.*response)
		other=other.lerp(Vector3(.172,.998,.227),carry)
		other=other.lerp(where+Vector3(.093,-.118,-.012),offer)
	elif stone:
		at=Vector3(-.367,.821,.163)
		where+=Vector3(-.086*check,.094*tilt+.043*pulse,-.018*resolve)
		orient_prop=turn(-9.+14.*pulse,23.*sway,5.*response)
		other=other.lerp(anchor("Hips",Vector3(.177,1.077,.14)),carry)
		fingers_open=.64*action
	else:
		where+=Vector3(.039*tilt,.017*impulse,.029*action)
		other=other.lerp(where+Vector3(.103,-.073,.031),q)
		other+=Vector3(.071,.041,.071)*sin(q*PI)
	var hand:=arm(-1.,where,38.-14.*fingers_open,5.+23.*q,-9.-9.*tilt)
	prop("Ritual",at,hand,orient_prop)
	arm(1.,other,16.+11.*tilt,13.+32.*action,-3.-11.*offer)

func labour() -> void:
	var basket:=phrase=="basket"
	var shift:=power*(.34*check+.66*action)
	var bow:=.41*check+.59*action if not basket else .0
	stance(.019*soothed,.014+.017*shift,5.+3.*shift if basket else 2.+11.*bow,
			6.*hand_sign*resolve,3.+6.*check-6.*glance,hand_sign*(13.*check-15.*glance),1.4*sway,.028)
	if basket:
		# His six changeable work meshes are hidden by Actor during Idle.
		prop("Hilt",bind.Hilt.origin,joint("Chest"),ID,.0001)
		vanish_after_load()
	else:
		var clasp:=Vector3(.0,1.249+.052*bow,.342+.037*bow)
		var r:=small_arm(-1.,.42)
		var l:=small_arm(1.,.39)
		arm(-1.,r.lerp(clasp+Vector3(-.048,.0,.0),carry),9.+34.*carry,-34.*carry,-14.*carry)
		arm(1.,l.lerp(clasp+Vector3(.047,.017,.023),carry),8.+12.*carry,48.*carry,-16.*carry)

func vanish_after_load() -> void:
	for side:float in SIDES:
		var lift:=action if side==hand_sign else resolve
		var take:=.59*carry+.41*lift
		shoulder(side,11.*lift-4.*check,-4.*lift)
		var point:=anchor("Chest",Vector3(.142*side,1.296+.093*lift,.158))
		var palm:=small_arm(side,.26).lerp(point,take)
		palm+=Vector3(.044*side,.0,.135)*sin(take*PI)
		arm(side,palm,13.+24.*take,side*(5.+17.*lift),-9.*take,Vector3(.84*side,-1.08,-.26))
	vanish()

func convalesce() -> void:
	var stock:=phrase=="stock"
	var hurt:=phrase=="wounded"
	var dummy:=phrase=="dummy"
	var tremor:=sin(phase*6.)*action
	var strain:=power*(.65*action+.35*check)
	var relief:=.46*resolve+.54*glance
	var weight:=.014+.012*strain
	var gaze:=hand_sign*(7.*check-13.*glance)
	if dummy:
		stance(.003*sway,.007,1.3*response,3.*soothed,1.*breath,4.*sway,.3,.024)
		for side:float in SIDES:arm(side,Vector3(side*.361,.926+.026*response,.143),24.)
		return
	stance(.021*soothed,weight,4.+4.*strain-3.*relief,3.*check-4.*resolve,
			7.+7.*strain-11.*relief,gaze,2.*sway,.027)
	if hurt:
		shoulder(hand_sign,4.*strain,6.*action)
		var hand:=salute(small_arm(1.,.37),.83+.154*action,1.239)
		hand+=Vector3(-.018,.008*tremor,.015)*check
		arm(1.,hand,12.+16.*strain,28.+9.*action,-7.*strain)
		arm(-1.,small_arm(-1.,.47*relief),16.+21.*strain,-11.*check,-7.*resolve)
		return
	for side:float in SIDES:
		shoulder(side,-3.*strain,4.*strain)
		var at:=anchor("Spine",Vector3(.065*side,1.141+.039*strain+.004*tremor*side,.263+.03*check))
		if stock:at+=Vector3(.01*side,-.036,.008)
		arm(side,at,24.+19.*strain,side*(16.+21.*strain),-9.*resolve,
				Vector3(.86*side,-1.11,-.58))

# 孟州的两套架势不轮流套一个左右镜像。双脚钉在原地，髋先移、肩再转，
# 腕随前臂回收。所有节拍都在循环接缝前收住，最后的呼吸贯穿首尾。
func _jade_guard() -> void:
	var watch:=beat(.019,.108,.16,.313)
	var gather:=beat(.091,.239,.302,.425)
	var slip:=beat(.299,.413,.453,.616)
	var draw:=beat(.328,.459,.478,.665)
	var rise:=beat(.58,.724,.773,.92)
	var reset:=beat(.64,.765,.809,.97)
	var shift:=.018-.067*gather+.044*slip-.024*rise
	var turn_in:=-16.+10.*gather-12.*slip+14.*rise
	stance(shift,.053+.049*gather+.026*slip+.017*rise,
			3.+5.6*gather+2.1*slip-1.3*rise,turn_in,
			.9+3.6*watch-2.2*slip+2.8*rise,-turn_in*.76+4.9*watch-2.2*soothed,
			-1.3+4.6*gather-5.6*slip+2.1*rise,.099,.024*draw,.116)
	# 左手虚拦再翻腕，右手护肋。肩胛只随身体略向前送，不同时耸起。
	shoulder(1.,-4.-2.3*gather+2.2*slip,1.7+4.3*draw)
	shoulder(-1.,-5.2+1.8*rise,-.6+3.8*reset)
	var screen:=Vector3(.158-.081*gather+.074*draw-.067*reset,
			1.28+.016*breath+.058*watch-.131*gather+.102*draw+.012*reset,
			.338+.019*sway-.039*gather+.141*draw-.055*reset)
	var guard:=Vector3(-.183-.041*gather+.129*draw+.019*reset,
			1.105+.109*gather+.204*draw+.127*reset+.014*response,
			.219+.056*gather+.108*draw+.062*reset)
	arm(1.,screen,32.+25.*gather,28.+41.*draw-21.*rise,-7.-13.*slip,Vector3(.29,-1.14,-.51))
	arm(-1.,guard,62.,-19.-23.*gather-41.*draw+4.*reset,-5.-7.*draw,Vector3(-.36,-1.26,-.57))
	fingers(1.,28.+37.*gather-11.*draw+14.*rise,9.+7.*gather)
	fingers(-1.,63.-18.*draw+9.*rise,17.-5.*draw)


func _gate_guard() -> void:
	var weigh:=beat(.034,.202,.239,.398)
	var press:=beat(.145,.282,.353,.51)
	var test:=beat(.359,.427,.446,.604)
	var turn_out:=beat(.546,.693,.78,.908)
	var settle:=beat(.623,.745,.823,.959)
	stance(-.016+.046*weigh-.039*test+.027*turn_out,.071+.052*weigh+.024*test-.015*turn_out,
			4.6+5.6*press-4.5*turn_out,8.+7.*weigh-15.*test+5.*turn_out,
			-1.9+5.*weigh-3.*turn_out,-6.-7.*weigh+10.*test+3.7*soothed,
			1.2+2.9*weigh-1.7*test,.119,.016*test,-.163)
	# 右拳下压，后手提起，稍顿后松指。回程比试探更慢。
	shoulder(-1.,-5.4-3.8*press+2.1*test,.9+6.8*test)
	shoulder(1.,-4.2+2.2*weigh-3.8*settle,.9+2.1*press-3.3*turn_out)
	var knuckles:=Vector3(-.203+.043*press-.079*test-.075*settle,
			1.203+.015*breath-.183*press+.107*test-.151*settle,
			.329-.044*weigh+.067*press+.118*test-.119*settle)
	var ward:=Vector3(.161+.043*weigh+.041*press-.056*test+.059*settle,
			1.152+.102*weigh+.122*test-.116*settle+.013*sway,
			.264+.052*press+.028*test-.046*settle)
	arm(-1.,knuckles,58.,-31.+32.*press-34.*test,-7.-11.*press,Vector3(-.43,-1.21,-.63))
	arm(1.,ward,52.,17.+27.*test+4.*sway,-10.+6.*turn_out,Vector3(.47,-1.05,-.77))
	fingers(-1.,61.-29.*press+11.*test-16.*settle,15.-7.*press)
	fingers(1.,62.-23.*turn_out,17.-6.*settle)


func boxing() -> void:
	var slip:=beat(.119,.296,.366,.507)
	var rise:=beat(.491,.592,.682,.865)
	stance(hand_sign*.041*(slip-rise),.029+.022*slip,4.+5.*slip-2.*rise,
			hand_sign*(7.+14.*slip-21.*rise),4.+5.*check-5.*glance,hand_sign*(9.*check-13.*resolve),
			hand_sign*(3.*slip-2.*rise),.062)
	for side:float in SIDES:
		var lead:=side==hand_sign
		var chamber:=slip if lead else rise
		var jab:=rise if lead else slip
		shoulder(side,4.*chamber,6.*jab)
		var goal:=Vector3(side*(.263-.089*carry+.043*jab),1.092+.206*carry+.061*chamber,
				.224+.204*jab+.062*carry)
		arm(side,goal,36.+29.*carry,side*(16.+38.*chamber),-14.+8.*jab)
		fingers(side,36.+29.*carry,16.*carry)
