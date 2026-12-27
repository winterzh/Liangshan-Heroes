extends "res://chronicle/terrain/defense_art.gd"
## 五幕沿岸的固定构件，沿用本作营造库的材质、榫头、车架、鼓和器皿。
## 船体局部 X 指向船首，原点为甲板中央，铺板上表面严格贴合战斗平面。
const LACQUER := Color("9f3324")
const COPPER := Color("cc9553")
const COAL := Color("302e2c")

func wine_store() -> ArrayMesh:
	for s:float in SIDES:
		beam(Vector3(s*.69,.112,-.56),Vector3(s*.69,.112,.56),.14,.21,TEA)
	for i in 6:
		block(Vector3(0,.233,(i-2.5)*.184),Vector3(1.94,.092,.179),ASH)
	for x in 3:
		for z:float in SIDES:
			var p := Vector3((x-1)*.59,.278,.263*z)
			var color := Color("73432b") if x != 1 else Color("42615b")
			turn(p,[[0.,.13],[.13,.205],[.441,.25],[.538,.226],[.65,.148],[.688,.149],[.69,.001]],color,CLOTH,12)
			turn(p,[[.643,.16],[.685,.193],[.742,.15],[.772,.01]],LACQUER,CLOTH,9)
			turn(p,[[.668,.173],[.694,.177]],HEMP,CLOTH,10)
			block(p+Vector3(0,.414,z*.237),Vector3(.214,.214,.019),LACQUER,CLOTH,Basis(Vector3.BACK,.785))
	return finish()

# 渠墙上沿微凸，水面以下保留侧壁。胚石和向水的一圈青苔交给五金材质按高度处理。
func coping()->ArrayMesh:
	_hewn(Vector3(.0,-.031,.0),Vector3(1.,.207,.236),.024,Color("797465"),24,Basis.IDENTITY,false)
	return finish()

func hawser()->ArrayMesh:
	# 压在浮筒上的旧缆。两层各自下垂，绳头绕过沿江的木桩。
	const SPAN:=6.1
	for layer in 2:
		var start:=Vector3.ZERO
		for i in 14:
			var t:=i/13.
			var h:float=.731-.275*layer-(.269-.066*layer)*4.*t*(1.-t)
			var point:=Vector3((t-.5)*SPAN,h,.022*cos(PI*t)+.011*layer)
			if i:_rod(start,point,.044 if layer==0 else .028,HEMP*(.96+.058*sin(i*.81)) if layer==0 else RATTAN,CLOTH,6)
			start=point
	return finish()

func mooring_post()->ArrayMesh:
	var p:=Vector3.ZERO
	_hewn(p+Vector3.UP*.064,Vector3(.578,.142,.494),.025,TEA)
	turn(p,[[.054,.175],[.257,.171],[.849,.148],[.908,.144],[.92,.006]],ASH,WOOD,9)
	for y:float in [.365,.436,.67,.743,.804]:
		turn(p,[[y-.023,.163],[y,.19],[y+.031,.166]],HEMP if y>.52 else RATTAN,CLOTH,9)
	turn(p,[[.854,.156],[.9,.158],[.929,.141],[.932,.11]],COPPER,METAL,9)
	return finish()

func spool()->ArrayMesh:
	# 三匝半螺旋盘绳，收尾压过外圈，再落回甲板。
	var last:=Vector3.ZERO
	for i in 63:
		var t:=float(i)/62.
		var a:=TAU*3.53*t
		var radius:=.146+.408*t
		var next:=Vector3(cos(a)*radius,.056+.008*sin(1.81*a),sin(a)*radius*.91)
		if i:_rod(last,next,.056,HEMP*(.94+.082*sin(a*1.228)),CLOTH,6)
		last=next
	for p:Vector3 in [Vector3(-.425,.124,-.31),Vector3(.195,.177,-.215),Vector3(.681,.058,-.036),Vector3(.913,.055,.15)]:
		_rod(last,p,.051,HEMP,CLOTH,6)
		last=p
	return finish()

# 货垛共用一块足尺托板，货架只跟随碰撞矩形变换，不额外占走位空间。
func _pallet() -> void:
	for sign_x:float in SIDES:
		block(Vector3(sign_x*.63,.065,.0),Vector3(.14,.13,1.09),TEA)
	for j in 5:
		block(Vector3(.0,.162,(j-2)*.227),Vector3(1.86,.079,.215),ASH*(.969+.061*(j%3)))

func stores() -> ArrayMesh:
	_pallet()
	for j in 3:
		for sign_z:float in SIDES:
			var i := j-1
			var size := 1.19+.18*sin(4.2*j+sign_z)
			var p:=Vector3(i*.565,.203,sign_z*.247+.024*i)
			_corn_sack(p,size,HEMP*(.863+.06*j+.095*sign_z))
	_corn_sack(Vector3(-.267,.835,.047),.896,Color("bc8d57"))
	return finish()

func split_hamper()->ArrayMesh:
	# 箱底铺旧木板，撑开的篾条与断绳给菌盖让出缺口。
	_pallet()
	_hewn(Vector3(.0,.247,.0),Vector3(1.71,.111,1.087),.046,Color("49301e"),STONE)
	for j in 18:
		var angle:=TAU*j/18.
		var normal:=Vector3(cos(angle),0.,sin(angle))
		var foot:=Vector3(.839*normal.x,.208,.533*normal.z)
		var rise:=.176+.217*(.5+.5*cos(3.69*j))
		var vertex:=foot+normal*(.105+.103*sin(j*2.173))+Vector3.UP*rise
		beam(foot,vertex,.175,.034,TEA.lerp(ASH,.32+.26*sin(j*3.112)))
		for k in 2:
			var line:=foot+Vector3.UP*(.038+.083*k)
			var next:=(j+1)*TAU/18.
			var tip:=Vector3(.853*cos(next),line.y,.567*sin(next))
			if j in [3,4] and k==1:continue
			_rod(line,tip,.025,HEMP,CLOTH,6)
	for s:float in SIDES:
		_rod(Vector3(.738*s,.322,.395),Vector3(.843*s,.18,.638),.044,HEMP,CLOTH,8)
	return finish()

func bales() -> ArrayMesh:
	_pallet()
	for half:float in SIDES:
		var p:=Vector3(half*.452,.476,.003)
		var color:=Color("576e6a") if half>0. else Color("9d754d")
		_hewn(p,Vector3(.854,.542,1.035),.097,color,CLOTH)
		for j:float in SIDES:
			var z:=.233*j
			var x:=.213*j
			for i:float in SIDES:
				_rod(p+Vector3(i*.422,-.224,z),p+Vector3(i*.414,.22,z),.021,HEMP)
				_rod(p+Vector3(i*.414,.22,z),p+Vector3(i*.351,.28,z),.021,HEMP)
				_rod(p+Vector3(x,-.232,i*.514),p+Vector3(x,.217,i*.514),.022,HEMP)
				_rod(p+Vector3(x,.217,i*.514),p+Vector3(x,.276,i*.458),.022,HEMP)
			_rod(p+Vector3(-.361,.28,z),p+Vector3(.361,.28,z),.021,HEMP)
			_rod(p+Vector3(x,.277,-.47),p+Vector3(x,.277,.47),.022,HEMP)
		_tie(p+Vector3(-.207,.311,.233),.041,HEMP)
	for i in 2:_spool(Vector3(.421+.057*i,.787,-.213+.396*i),1.09,HEMP if i==0 else LACQUER)
	return finish()

func powder() -> ArrayMesh:
	_pallet()
	for i in 3:
		var p:=Vector3((i-1)*.577,.206,.198-.357*(i%2))
		var h:=.742-.055*(i%2)
		turn(p,[[.0,.231],[h*.44,.278],[h*.92,.23],[h,.23],[h,.001]],Color("734e37"),WOOD,12)
		for y:float in [.071,.325,.575]:
			var r:=.266 if y!=.325 else .285
			turn(p,[[y-.013,r],[y+.043,r]],Color("434647"),METAL,12)
		for j in 3:
			block(p+Vector3(.0,h+.009,(j-1)*.119),Vector3(.421-.097*absf(j-1),.022,.112),ASH*.83)
		block(p+Vector3(.0,h+.028,.0),Vector3(.149,.02,.149),LACQUER,CLOTH,Basis(Vector3.UP,PI*.25))
	for sign_x:float in SIDES:
		for j in 3:
			turn(Vector3(sign_x*.537+.087*sin(j*4.2),.386 if j==2 else .296,-.32+.093*cos(j*3.2)),
				[[-.082,.041],[.0,.099],[.073,.065],[.097,.007]],COAL,METAL,9)
	return finish()

func timber_cart() -> ArrayMesh:
	_pallet()
	for sign_x:float in SIDES:
		for sign_z:float in SIDES:
			block(Vector3(sign_x*.63,.459,sign_z*.492),Vector3(.092,.832,.087),TEA)
	for j in 3:
		for i in 4-j:
			var c:=Vector3(.0,.298+.205*j,(i-1.5+.5*j)*.221)
			var end:=Vector3(.895-.049*sin(i*4.73+j),.0,.0)
			_closed(c-end,c+end,.107,ELM*(.995+.189*sin(3.41*i+.51*j)),WOOD,8,true)
			for sign_x:float in SIDES:
				var a:=c+end*sign_x
				_closed(a,a+Vector3(.014*sign_x,.0,.0),.088,ASH,WOOD,8,true)
	for sign_x:float in SIDES:
		for k in 3:
			var p:=Vector3(sign_x*.553+.031*k,.0,.0)
			for sign_z:float in SIDES:
				_rod(p+Vector3(0,.193,sign_z*.44),p+Vector3(0,.342,sign_z*.44),.018,HEMP)
				_rod(p+Vector3(0,.342,sign_z*.44),p+Vector3(0,.806,sign_z*.21),.018,HEMP)
			_rod(p+Vector3(0,.806,-.215),p+Vector3(0,.806,.215),.018,HEMP)
	return finish()

func seam() -> ArrayMesh:
	# 两舟接缝上是窄条压板，深槽铜钉与登舟索不高出脚圈。
	for z:float in SIDES:
		block(Vector3(.0,.015,.245*z),Vector3(4.08,.019,.367),TEA*.791)
		block(Vector3(.0,.015,.456*z),Vector3(4.08,.021,.044),GILT*.729,METAL)
		for x:float in SIDES:
			var p:=Vector3(1.64*x,.023,.245*z)
			block(p,Vector3(.185,.019,.428),COAL,METAL)
			for j:float in SIDES:
				block(p+Vector3(0.,.014,.117*j),Vector3(.085,.007,.067),GILT,METAL)
	for j in 9:
		var p:=Vector3((j-4)*.337,.027,.0)
		_hewn(p,Vector3(.319,.021,.684),.005,ASH*(.796+.109*sin(j*5.49)),23,Basis.IDENTITY,false)
		for sign_z:float in SIDES:
			var site:=p+Vector3(.0,.008,.226*sign_z)
			turn(site,[[.0,.047],[.005,.043],[.007,.017]],DARK,METAL,8)
			turn(site,[[.003,.029],[.009,.024],[.012,.001]],Color("806040"),METAL,6)
	return finish()

func crates() -> ArrayMesh:
	for side:float in SIDES:
		var p := Vector3(side*.482,.0,.0)
		_hewn(p+Vector3.UP*.43,Vector3(.91,.85,1.13),.03,ELM)
		for j in 6:
			block(p+Vector3(.0,.868,(j-2.5)*.18),Vector3(.893,.05,.169),ASH*(.89+.038*j))
		for s:float in SIDES:
			block(p+Vector3(.0,.46,.551*s),Vector3(.932,.892,.061),TEA)
			block(p+Vector3(.285*s,.899,.0),Vector3(.086,.057,1.16),DARK,METAL)
			for t:float in SIDES:
				block(p+Vector3(.285*s,.48,.586*t),Vector3(.086,.89,.047),DARK,METAL)
				_tie(p+Vector3(.285*s,.788,.623*t),.044,GILT,METAL)
		block(p+Vector3.UP*.907,Vector3(.26,.026,.26),LACQUER,CLOTH,Basis(Vector3.UP,.785))
	return finish()

func fence() -> ArrayMesh:
	for s:float in SIDES:
		var p := Vector3(s*1.48,0,0)
		turn(p,[[-.49,.108],[1.19,.087],[1.32,.016]],ELM,WOOD,8)
		for j in 2:
			var h := .37 + j*.57
			turn(p,[[h-.114,.121],[h+.086,.12]],HEMP,CLOTH,9)
	for j in 2:
		block(Vector3(.0,.37+j*.57,.104),Vector3(2.98,.118,.098),ASH)
	beam(Vector3(-1.45,.32,.16),Vector3(1.45,.984,.16),.072,.094,ELM)
	return finish()

func battery() -> ArrayMesh:
	for s:float in SIDES:
		var x := s*.434
		_hewn(Vector3(x,.384,-.19),Vector3(.228,.445,1.86),.013,TEA)
		block(Vector3(x,.733,.041),Vector3(.22,.437,.613),LACQUER)
		var origin := Vector3(x*1.51,.455,0.)
		for j in 12:
			var a := Vector3(0.,sin(TAU*j/12.),cos(TAU*j/12.))
			var b := Vector3(0.,sin(TAU*(j+1)/12.),cos(TAU*(j+1)/12.))
			beam(origin+a*.413,origin+b*.413,.113,.081,IRON,METAL)
			beam(origin,origin+a*.404,.059,.072,ASH)
	_closed(Vector3(-.827,.455,0),Vector3(.827,.455,0),.104,COPPER,METAL,12,true)
	var p := Vector3(0.,.886,-.739)
	var axis := Vector3(0.,.22,1.)
	_closed(p,p+axis*2.04,.322,COAL,METAL,16,true)
	for s:float in [.12,.31,1.48,1.71,1.99]:
		_rod(p+axis*s,p+axis*(s+.069),.349,COPPER,METAL,16)
	_closed(p+axis*2.04,p+axis*2.059,.199,Color("131819"),METAL,16)
	return finish()

func dragoon_lamp() -> ArrayMesh:
	turn(Vector3.ZERO,[[.0,.051],[1.535,.039],[1.6,.007]],TEA,WOOD,9)
	block(Vector3(0.,1.44,.0),Vector3(1.27,.062,.06),GILT,METAL)
	for s:float in SIDES:
		var p := Vector3(s*.486,1.063,0.)
		_lantern(p)
		turn(p,[[-.19,.163],[.0,.219],[.171,.159]],Color("f49839"),LAMP,14,1.,.058)
	return finish()

func culvert()->ArrayMesh:
	# 铺石下的暗渠。石条和生铁箅只高出地面几厘米，脚圈可越过。
	block(Vector3(.0,.004,.0),Vector3(2.14,.019,1.31),Color("172829"),STONE)
	for s:float in SIDES:
		for i in 3:
			var dye:=Color("887f69") if i==1 else Color("807965")
			block(Vector3((i-1)*.722,.001,s*.689),Vector3(.711,.11,.152),dye,STONE)
			block(Vector3((i-1)*.722,.056,s*.691),Vector3(.672,.013,.116),dye.lightened(.05),STONE)
		block(Vector3(s*1.054,.0,.0),Vector3(.14,.122,1.218),Color("797765"),STONE)
		block(Vector3(s*.961,.024,.0),Vector3(.053,.051,1.235),Color("624833"),METAL)
		block(Vector3(.0,.033,s*.389),Vector3(1.934,.023,.072),Color("514b39"),METAL)
	for i in 13:
		var x:=(i-6)*.149
		block(Vector3(x,.034,.0),Vector3(.067,.04,1.244),Color("474c44"),METAL)
		for s:float in SIDES:
			if i%3==0:turn(Vector3(x,.053,s*.391),[[0.,.025],[.009,.024],[.015,.008]],COPPER,METAL,7)
	return finish()

func footway() -> ArrayMesh:
	# 八块横木压住两边的梁，短绳缠住板头。顶面不盖脚圈。
	for s:float in SIDES:
		block(Vector3(.66*s,-.076,.0),Vector3(.174,.168,2.63),TEA)
	for j in 8:
		var x:=(j-3.5)*.232
		var z:=.034*cos(j*2.84)
		var timber:=ELM if j in [0,7] else ASH*(.772+.235*sin(j*1.776))
		block(Vector3(x,-.071,z),Vector3(.217,.195,2.389+.069*sin(j*4.16)),timber)
		for side:float in SIDES:
			block(Vector3(x,.031,side*1.036),Vector3(.065,.013,.078),COPPER,METAL)
	for s:float in SIDES:
		block(Vector3(.821*s,.027,.0),Vector3(.068,.016,2.293),TEA)
		for u:float in SIDES:
			for j in 3:
				var z:=u*(.854+.058*j)
				block(Vector3(.725*s,.031,z),Vector3(.418,.014,.036),HEMP,CLOTH)
			block(Vector3(.814*s,.024,1.084*u),Vector3(.111,.024,.134),DARK,METAL)
	return finish()

func passage() -> ArrayMesh:
	# 两面信旗落在同一条门槛上，门内不设横梁，避免遮挡出关的快马和药车。
	for j in 6:
		block(Vector3((j-2.5)*.226,-.046,.0),Vector3(.218,.128,4.42),LACQUER)
	for side:float in SIDES:
		block(Vector3(.616*side,.019,.0),Vector3(.062,.012,4.46),COPPER,METAL)
		var base := Vector3(.0,.0,side*2.14)
		turn(base,[[.0,.184],[.216,.161],[.311,.124],[.323,.001]],COAL,STONE,8)
		turn(base,[[.285,.083],[2.23,.066],[2.36,.013]],LACQUER,WOOD,10)
		for h:float in [.329,1.61,2.05]:
			turn(base,[[h,.093],[h+.066,.093]],COPPER,METAL,8)
		block(base+Vector3(.0,1.62,side*.221),Vector3(.082,.087,.641),TEA)
		_lantern(base+Vector3(.0,1.21,side*.453))
		for j in 2:
			var start := Vector3(.478-j*.43,.027,.0)
			beam(start,start+Vector3(-.457,.0,side*.701),.109,.012,Color("ffe1a3"),METAL)
	return finish()

func deck() -> ArrayMesh:
	# 一块楼船甲板。七十四米舰体分九段五列，共用一套榫接铺板。
	# 顶板彼此严丝合缝，接缝由甲板材质按像素覆盖率收边，避免隔着亚像素缝隙看到舱底。
	const HALF := 37./9.
	for j in 20:
		var z := (j-9.5)*.4
		var start := -HALF
		for i in 3:
			var end := HALF if i==2 else -1.365+2.73*i+.73*sin(j*2.39+i*.927)
			var tint := Color("9f6c46")*(.911+.091*sin(j*j*7.113+i*1.697+j*i*4.228))
			block(Vector3(.5*(start+end),-.056,z),Vector3(end-start,.112,.4),tint)
			start=end
	for s:float in SIDES:
		for x:float in [-2.71,.0,2.71]:
			block(Vector3(x,.005,s*3.84),Vector3(.127,.019,.086),TEA)
	block(Vector3(0.,-.153,.0),Vector3(HALF*2.,.083,8.),TEA)
	return finish()

func bollard() -> ArrayMesh:
	# 甲板上可借以躲避的绞缆桩。盘绳连续绕过柱体，在两端压住绳股。
	_hewn(Vector3(.0,.078,.0),Vector3(1.46,.158,1.36),.024,TEA)
	for x:float in SIDES:
		for z:float in SIDES:
			_tie(Vector3(.591*x,.163,.552*z),.068,COPPER,METAL)
	turn(Vector3.ZERO,[[.15,.585],[.24,.598],[.33,.422],[1.038,.38],[1.126,.497],[1.193,.479],[1.193,.001]],LACQUER,WOOD,12)
	turn(Vector3.ZERO,[[.209,.61],[.26,.585]],COPPER,METAL,12)
	turn(Vector3.ZERO,[[1.11,.51],[1.173,.508],[1.205,.403]],COPPER,METAL,12)
	_closed(Vector3(-.72,.979,.0),Vector3(.72,.979,.0),.082,TEA,WOOD,9,true)
	var start := Vector3(.49,.379,.0)
	for j in 64:
		var a := TAU*(j+1)/16.
		var end := Vector3(.49*cos(a),.379+.0074*(j+1),.49*sin(a))
		_rod(start,end,.07,RATTAN,CLOTH,6)
		start=end
	return finish()

func pontoon() -> ArrayMesh:
	# 八米一节，九节五列并舟。每一节有自己的横梁、木钉和吃水浮筒。
	for j in 10:
		var x := (j-4.5)*.816
		_closed(Vector3(x,-.526,-4.17),Vector3(x,-.526,4.17),.394,TEA,WOOD,9,true)
	for j in 21:
		var z := (j-10)*.386
		var joint := .3+1.48*sin(float(j)*4.17)
		for s:float in SIDES:
			var tone := .867+.097*cos(j*j*1.19+s*3.718+j)
			var length := 4.032-joint*s
			block(Vector3(joint+.5*length*s,-.09,z),Vector3(length,.18,.386),ASH*tone)
	for s:float in SIDES:
		var x := s*3.861
		block(Vector3(x,-.019,.0),Vector3(.192,.046,8.044),TEA)
		for j in 10:
			_tie(Vector3(x,-.014,(j-4.5)*.78),.039,COPPER,METAL)
		for j in 4:
			var z := s*4.078
			var t := (j-1.5)*2.02
			for u in 3:
				var start := Vector3(t+u*.073,.014,z*.934)
				_rod(start,start+Vector3(.04,-.276,s*.316),.034,HEMP)
	return finish()

func mast() -> ArrayMesh:
	# 收拢的帆绕横桁悬挂，不把一面不透明帆布横在行军区。
	turn(Vector3.ZERO,[[0.,.412],[.38,.39],[.679,.255],[6.7,.134],[7.,.037]],TEA,WOOD,13)
	for j in 9:
		var h := .21+.75*j
		var r := lerpf(.28,.157,j/9.)
		turn(Vector3.UP*h,[[.0,r],[.105,r]],COPPER,METAL,11)
	_closed(Vector3(0,5.76,-3.35),Vector3(0,5.76,3.35),.097,ELM,WOOD,9,true)
	for j in 3:
		var y := 5.62-j*.263
		_closed(Vector3(.158,y,-2.965),Vector3(.158,y,2.965),.153,CREAM if j else LACQUER,CLOTH,11,true)
	for j in 7:
		var z := (j-3)*.903
		_rod(Vector3(.284,5.78,z),Vector3(.284,4.996,z),.031,RATTAN)
		_rod(Vector3(.284,4.996,z),Vector3(-.044,5.032,z),.031,RATTAN)
	for s:float in SIDES:
		_rod(Vector3(.0,6.37,0.),Vector3(0.,5.768,s*3.23),.027,HEMP)
		_rod(Vector3(.0,5.7,s*3.07),Vector3(0.,.195,s*5.562),.03,RATTAN)
	return finish()
