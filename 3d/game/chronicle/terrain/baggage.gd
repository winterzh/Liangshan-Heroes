extends "res://chronicle/terrain/works.gd"
## 黄泥冈的实物。坐标为米，+Z 行进，独立轮轴以 X 为轴。
## 提梁两端各悬一只箱笼，合为一担。车、车轮、货件分开以允许交接。
const WHEEL:=5.18/16.
const TRACK:=.546
const GRIP:=Vector3(.293,.699,-1.117)
const SHOULDER:=.17
const PENDANT:=Vector3(0.,-.073,.789)
const DROP:=.965
const BOX_HEIGHT:=.386
const HEMP:=Color("c09e67")
const RATTAN:=Color("986d40")
const BRASS:=Color("c39a55")
const BLUE:=Color("3b545b")
const RUSSET:=Color("904231")
const IRON:=Color("47403a")
const SIDES:=[-1.,1.]

func _rod(a:Vector3,b:Vector3,r:float,tint:Color,tag:=CLOTH,n:=5) -> void:
	var axis:=(b-a).normalized()
	if axis.length_squared()<.5:
		return
	var x:=axis.cross(Vector3.UP if absf(axis.y)<.96 else Vector3.RIGHT).normalized()
	var z:=x.cross(axis)
	var foot:=PackedVector3Array()
	var head:=PackedVector3Array()
	for i in n:
		var point:=r*(x*sin(TAU*i/n)+z*cos(TAU*i/n))
		foot.append(a+point)
		head.append(b+point)
	grid([foot,head],tint,tag,true)

func _tie(p:Vector3,r:float,tint:=HEMP,t:=CLOTH) -> void:
	turn(p,[[-.72*r,.2*r],[-.5*r,.88*r],[0.,r],[.62*r,.86*r],[.76*r,.13*r]],tint,t,6)

func _loop_x(edges:Array,hue:Color,tag:int,n:=24) -> void:
	var rows:=[]
	for edge in edges:
		var ring:=PackedVector3Array()
		for i in n:
			var a:=TAU*i/n
			ring.append(Vector3(edge[0],cos(a)*edge[1],sin(a)*edge[1]))
		rows.append(ring)
	grid(rows,hue,tag,true)

func wheel() -> ArrayMesh:
	_loop_x([[-.043,.26],[-.044,.297],[-.033,.316],[.033,.316],[.044,.297],[.043,.26],[-.043,.26]],ELM,WOOD)
	_loop_x([[-.041,.307],[-.039,WHEEL],[.039,WHEEL],[.041,.307]],IRON,METAL)
	for j in 12:
		var a:=TAU*j/12.
		var spoke:=Vector3(0.,cos(a),sin(a))
		beam(spoke*.045,spoke*.27,.024,.031,ASH*(.92+.059*sin(3.*j)))
		for s:float in SIDES:
			_tie(spoke*.285+Vector3.RIGHT*.044*s,.009,GILT,METAL)
	_loop_x([[-.11,.002],[-.11,.047],[-.059,.067],[0.,.081],[.059,.067],[.11,.047],[.11,.002]],TEA,WOOD,12)
	for s:float in SIDES:
		_loop_x([[s*.07,.064],[s*.094,.059],[s*.119,.046],[s*.12,.011]],BRASS,METAL,12)
	return finish()

func carriage() -> ArrayMesh:
	_rod(Vector3(-.598,0,0),Vector3(.598,0,0),.041,DARK,WOOD,9)
	for i in 7:
		var x:=(i-3)*.136
		block(Vector3(x,.128,.012),Vector3(.132,.046,1.221),ASH*(.898+.092*cos(3.52*i)))
	for s:float in SIDES:
		var x:=s*.417
		block(Vector3(x,.067,.004),Vector3(.114,.099,1.364),TEA)
		for side:float in SIDES:
			var z:=.563*side
			block(Vector3(x,.302,z),Vector3(.068,.42,.065),ELM)
			block(Vector3(x,.479,z),Vector3(.079,.031,.075),BRASS,METAL)
			block(Vector3(x,.206,z),Vector3(.084,.053,.079),DARK,METAL)
		beam(Vector3(x,.389,-.617),Vector3(x,.389,.617),.052,.063,ELM)
		beam(Vector3(-.48,.276,.583*s),Vector3(.48,.276,.583*s),.08,.122,ELM)
		beam(Vector3(-.493,.379,.583*s),Vector3(.493,.379,.583*s),.064,.062,ASH)
		for j in 7:
			block(Vector3(x,.273,.139*(j-3)),Vector3(.035,.22,.059),ELM*(.936+.083*cos(2.95*j)))
		var grip:=GRIP*Vector3(s,1,1)
		var bend:=Vector3(.318*s,.646,-.913)
		beam(Vector3(.33*s,.039,-.33),bend,.057,.073,ELM)
		beam(Vector3(.338*s,.115,-.55),Vector3(.33*s,.447,-.739),.038,.046,TEA)
		var axis:=(grip-bend).normalized()
		_rod(bend-axis*.022,grip+axis*.116,.029,ELM,WOOD,10)
		_rod(grip-axis*.102,grip+axis*.103,.032,RATTAN,CLOTH,9)
		for j in 10:
			var step:=grip+axis*(j-5)*.019
			_rod(step,step+axis*.015,.034,HEMP if j%3 else FLAX,CLOTH,9)
		for j:float in SIDES:
			_rod(grip+axis*(.095*j),grip+axis*(.11*j),.035,DARK,WOOD,9)
		_tie(grip+axis*.122,.041,TEA,WOOD)
		for j in 3:
			_rod(Vector3(x-.052,.397+.017*j,-.572),Vector3(x+.052,.397+.017*j,-.572),.008,HEMP)
	beam(Vector3(-.422,.303,-.581),Vector3(.422,.303,-.581),.055,.066,TEA)
	return finish()

func rest() -> ArrayMesh:
	for s:float in SIDES:
		beam(Vector3(s*.392,.122,-.511),Vector3(s*.382,-.245,-.593),.06,.068,TEA)
		block(Vector3(s*.382,-.243,-.593),Vector3(.076,.059,.077),DARK,METAL)
	return finish()

func _wickery(p:Vector3,r:float,h:float) -> void:
	turn(p,[[0.,r*.75],[h*.23,r*.85],[h*.84,r*.99],[h,r],[h,r*.89],[h*.58,r*.8]],
			Color("b08350"),CLOTH,20,1.,.017)
	for j in 6:
		var f:=(j+1)/7.
		var rho:=r*(.807+.204*f+.04*sin(f*PI))
		turn(p,[[h*f-.006,rho],[h*f+.006,rho+.001]],RATTAN if j%2 else HEMP,CLOTH,18)
	for i in 12:
		var step:=Vector3(sin(TAU*i/12.),0.,cos(TAU*i/12.))*r
		_rod(p+step*.848+Vector3.UP*h*.122,p+step*1.019+Vector3.UP*h,.0075,ELM,WOOD,4)
	turn(p,[[h*.927,r], [h*.96,r*1.063],[h*1.022,r*1.044],[h*1.044,r*.956],[h*.98,r*.914]],FLAX,CLOTH,20)

func _date(p:Vector3,k:float,tone:float,heading:=.0) -> void:
	var axis:=Basis(Vector3.UP,heading)
	var rows:=[]
	for pair:Vector2 in [Vector2(-.017,.008),Vector2(-.006,.021),Vector2(.009,.019),Vector2(.017,.012),Vector2(.019,.001)]:
		var row:=PackedVector3Array()
		for j in 7:
			var a:=TAU*j/7.
			row.append(p+axis*Vector3(sin(a)*pair.y,pair.x,cos(a)*pair.y*1.436)*k)
		rows.append(row)
	var dye:=Color("782d1c").lerp(Color("a05a28"),clampf(.532+.453*cos(heading*2.),.0,1.))
	grid(rows,dye*tone,CLOTH,true,PackedFloat32Array([.46,.812,1.,1.109,.891]))

func _dates(p:Vector3) -> void:
	_wickery(p,.231,.303)
	turn(p,[[.28,.215],[.324,.211],[.358,.129],[.372,.001]],Color("502515"),CLOTH,16,1.,.022)
	for ring in 5:
		var count:int=[1,6,13,19,25][ring]
		for j in count:
			var a:=TAU*j/count+ring*1.626
			var r:=.049*ring+.005*cos(j*4.114)
			var h:=.38-.052*pow(r/.196,2.)+.006*sin(17.5*a)
			var size:=.953+.104*cos(3.62*j+ring)
			var hue:=.957+.248*sin(4.02*j+ring*2.11)
			_date(p+Vector3(r*sin(a),h,r*cos(a)),size,hue,a+1.57+.514*sin(1.85*j))
	for s:float in SIDES:
		for k:float in SIDES:
			_rod(p+Vector3(s*.213,.274,.079*k),p+Vector3(s*.262,.385,0),.009,FLAX)

func date_cart() -> ArrayMesh:
	for s:float in SIDES:
		_dates(Vector3(.0,.153,s*.259))
		for i in 4:
			var z:=(i-1.5)*.248
			_rod(Vector3(s*.309,.213,z-.116),Vector3(s*.298,.213,z+.116),.064,Color("977d4b"),CLOTH,8)
			for j in 3:
				_rod(Vector3(s*.302,.214,z-.048+j*.024),Vector3(s*.302,.214,z-.035+j*.024),.071,HEMP,CLOTH,8)
		_rod(Vector3(s*.3,.277,-.521),Vector3(s*.3,.276,.511),.014,RATTAN)
	return finish()

func discarded() -> ArrayMesh:
	_dates(Vector3(.083,.0,.027))
	_dates(Vector3(.477,.012,-.307))
	for j in 21:
		var a:=j*2.4
		var radius:=.249+j*.017
		_date(Vector3(radius*sin(a),.017,radius*cos(a)),.844+.171*cos(j*2.54),.926+.231*sin(j*4.041),a)
	return finish()

func _cloth_box(p:Vector3,hx:float,hz:float,h:float,tint:Color) -> void:
	# Rounded corners, sagging canvas and bunches at the tie. A real hollow-folded skin.
	var rows:=[]
	for k:Vector3 in [Vector3(.76,.0,.01),Vector3(.956,.074,.007),Vector3(1.,.167,.014),
			Vector3(1.,.718,.012), Vector3(.974,.89,.027),Vector3(.892,.948,.037),
			Vector3(.73,.995,.03),Vector3(.27,1.065,.028),Vector3(.01,1.063,0.)]:
		var line:=PackedVector3Array()
		for j in 32:
			var a:=j*TAU/32.
			var radius:=(k.x+k.z*cos(9.*a+.676*k.y))*pow(pow(sin(a),6.)+pow(cos(a),6.),-1./6.)
			var y:=k.y*h+k.z*.347*sin(8.*a+.13)*maxf(0.,k.y-.1)
			line.append(p+Vector3(sin(a)*radius*hx,y,cos(a)*radius*hz))
		rows.append(line)
	grid(rows,tint,CLOTH,true,PackedFloat32Array([.74,.86,.932,.986,1.06,1.072,1.012,.944,.83]))

func _bound(p:Vector3,hx:float,hz:float,h:float,cloth:Color) -> void:
	_cloth_box(p,hx,hz,h,cloth)
	for s:float in SIDES:
		var x:=hx*s*.539
		var a:=p+Vector3(x,h*1.043,-hz*.82)
		var b:=p+Vector3(x,h*1.043,hz*.82)
		for side:float in SIDES:
			var c:=p+Vector3(x,.919*h,side*hz*.988)
			_rod(p+Vector3(x,.0,side*hz*.993),c,.013,HEMP)
			_rod(c,a if side<.0 else b,.013,HEMP)
		_rod(a,b,.014,HEMP)
		var d:=p+Vector3(s*hx*1.009,h*.95,.0)
		_rod(p+Vector3(s*hx,.0,.0),d,.015,HEMP)
		_rod(d,p+Vector3(.0,h*1.083,.0),.016,HEMP)
	_tie(p+Vector3.UP*h*1.067,.034)
	var seal:=p+Vector3(hx*.117,h*1.082,.0)
	block(seal,Vector3(.12,.016,.094),RUSSET,CLOTH,Basis(Vector3.UP,.077))
	block(seal+Vector3.UP*.012,Vector3(.052,.011,.051),BRASS,METAL)

func packed(double:bool) -> ArrayMesh:
	if double:
		_bound(Vector3(.0,.149,-.243),.349,.232,.48,BLUE)
		_bound(Vector3(.0,.149,.237),.356,.231,.516,Color("716043"))
	else:
		_bound(Vector3(.0,.149,.0),.316,.367,.426,BLUE)
	# Front and back edges of the covering are tucked into the frame.
	for s:float in SIDES:
		var z:=.414*s
		var h:=.774 if double else .621
		_rod(Vector3(.419,.289,z),Vector3(-.341,h,z*.579),.018,FLAX)
		_rod(Vector3(-.419,.289,z),Vector3(.341,h,z*.579),.018,FLAX)
	return finish()

func yoke() -> ArrayMesh:
	var prior:=Vector3.ZERO
	for j in 11:
		var t:=(j-5)*.2
		var p:=Vector3(.0,-.082*t*t,.862*t)
		if j:
			beam(prior,p,.059,.037,Color("ad814c"))
		prior=p
	for s:float in SIDES:
		var p:=Vector3(0.,PENDANT.y,PENDANT.z*s)
		_tie(p,.045,TEA,WOOD)
		for j in 4:
			var z:=s*(.141+.021*j)
			_rod(Vector3(0.,.0,z),Vector3(0.,.0,z+.018*s),.037,DARK if j%2 else RATTAN,CLOTH,8)
	_rod(Vector3(.0,.0,-.113),Vector3(.0,.0,.113),.041,ELM,CLOTH,9)
	return finish()

func pendant(wine:bool) -> ArrayMesh:
	var p:=Vector3.DOWN*DROP
	if wine:
		_wine(p,false)
	else:
		_bound(p,.248,.213,.376,Color("856245"))
		for s:float in SIDES:
			block(p+Vector3(.0,.044,.182*s),Vector3(.541,.049,.058),TEA)
			block(p+Vector3(.239*s,.031,.0),Vector3(.05,.059,.452),ELM)
	for s:float in SIDES:
		for k:float in SIDES:
			var foot:=p+Vector3(.263*s,.086,.187*k) if not wine else p+Vector3(.17*s,.385,.122*k)
			var corner:=p+Vector3(.262*s,.386,.198*k) if not wine else foot
			if not wine:
				_rod(foot,corner,.011,HEMP)
			if wine:
				_rod(corner,Vector3(.0,-.016,.0),.01,HEMP)
	if wine:
		_tie(Vector3(0.,-.054,.0),.029,RATTAN)
	return finish()

func harness() -> ArrayMesh:
	for s:float in SIDES:
		for k:float in SIDES:
			_rod(Vector3(.262*s,BOX_HEIGHT-DROP,.198*k),Vector3(.0,-.016,.0),.01,HEMP)
	_tie(Vector3(0.,-.054,.0),.029,RATTAN)
	return finish()

func _wine(p:Vector3,open:bool) -> void:
	# Stave profile is narrower at the base and gently convex in section.
	turn(p,[[.0,.153],[.06,.176],[.291,.203],[.411,.219],[.421,.202],[.38,.198],[.063,.146]],
			Color("976342"),WOOD,16,1.,.024)
	for i in 16:
		var axis:=Vector3(sin(TAU*i/16.),0.,cos(TAU*i/16.))
		_rod(p+axis*.18+Vector3.UP*.047,p+axis*.223+Vector3.UP*.407,.004,TEA,WOOD,4)
	for h:float in [.071,.315,.392]:
		var r:=.181+h*.127
		turn(p,[[h-.013,r-.002],[h-.011,r],[h+.011,r],[h+.013,r-.001]],
				IRON if h<.38 else BRASS,METAL,16)
	if open:
		turn(p,[[.359,.203],[.36,.001]],Color("794d29"),METAL,16)
	else:
		_lid(p+Vector3.UP*.418)
	for s:float in SIDES:
		turn(p+Vector3(s*.209,.329,.0),[[.0,.034],[.166,.026],[.166,.001]],ELM,WOOD,6)
		_tie(p+Vector3(s*.209,.474,.0),.032,BRASS,METAL)

func _lid(p:Vector3) -> void:
	turn(p,[[.0,.224],[.023,.224],[.042,.211],[.042,.001]],Color("ad8153"),WOOD,16)
	block(p+Vector3.UP*.067,Vector3(.172,.046,.046),TEA)

func wine(open:bool) -> ArrayMesh:
	for s:float in SIDES:
		block(Vector3(.22*s,.016,.0),Vector3(.081,.111,.629),TEA)
	for j in 5:
		block(Vector3(.0,.076,.122*(j-2)),Vector3(.642,.061,.118),ASH*(.89+.117*sin(j)))
	_wine(Vector3.UP*.105,open)
	if open:
		_lid(Vector3(.032,.039,-.58))
	return finish()

func bowls() -> ArrayMesh:
	for s:float in SIDES:
		block(Vector3(.205*s,.083,.0),Vector3(.07,.231,.524),TEA)
	block(Vector3(.0,.21,.0),Vector3(.731,.052,.568),ELM)
	for j in 2:
		for i in 3:
			var p:=Vector3((i-1)*.227,.236,(j-.5)*.237)
			turn(p,[[.0,.041],[.011,.039],[.034,.072],[.085,.103],[.087,.097],[.069,.087],[.024,.039],[.018,.001]],
					Color("bbc5ae") if (i+j)%2 else Color("607e76"),CLOTH,12)
			if not j:
				turn(p,[[.061,.085],[.062,.001]],Color("88602f"),METAL,12)
	return finish()
