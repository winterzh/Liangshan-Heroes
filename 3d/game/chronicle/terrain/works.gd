extends "res://chronicle/terrain/atelier.gd"
## Small true-volume landmarks for the campaign, reusable at any map extent.
const GRANITE:=Color("787467")
const FLAX:=Color("b69c71")
const MOSS:=Color("73725a")

func _barrel(p:Vector3,s:=1.) -> void:
	var oak:=[[.0,.176*s],[.133*s,.198*s],[.372*s,.206*s],[.571*s,.174*s],[.571*s,.001*s]]
	turn(p,oak,ASH,WOOD,12,1.,.018)
	for y:float in [.114,.44]:
		turn(p+Vector3.UP*y*s,[[0.,.207*s],[.036*s,.209*s]],DARK,METAL,12)

func _basket(p:Vector3,hue:Color) -> void:
	turn(p,[[-.042,.19],[.16,.246],[.323,.27],[.352,.231],[.084,.004]],FLAX,CLOTH,16,1.,.024)
	for y:float in [.097,.195,.285]:
		turn(p+Vector3.UP*y,[[.0,.222+y*.18],[.021,.223+y*.18]],ELM,WOOD,14)
	turn(p,[[.27,.23],[.335,.206],[.418,.012]],hue,STONE,9,1.,.159)

func _parcel(p:Vector3,r:float) -> void:
	var base:=p+Vector3.UP*r*.5
	block(base,Vector3(r*1.34,r,r*.966),ASH)
	for side:float in [-1.,1.]:
		for k:float in [-1.,1.]:
			block(base+Vector3(side*.553*r,0.,k*.49*r),Vector3(.102*r,1.09*r,.083*r),TEA)
		block(base+Vector3(0.,side*.427*r,0.),Vector3(1.404*r,.07*r,r*1.071),TEA)
		beam(base+Vector3(-.506*r,-.413*r,.506*r*side),base+Vector3(.505*r,.411*r,.506*r*side),r*.079,r*.051,TEA)

func supplies() -> ArrayMesh:
	_parcel(Vector3(.41,0.,.0),.536)
	_parcel(Vector3(.843,0.,.479),.421)
	_parcel(Vector3(.471,.553,.0),.365)
	_barrel(Vector3(-.379,0.,.173))
	_barrel(Vector3(-.822,0.,.239),.82)
	_basket(Vector3(-.104,0.,.621),Color("c5b471"))
	return finish()

func gold() -> ArrayMesh:
	# Outcrop courses converge around a dark adit with heavy timber lintels.
	var rng:=RandomNumberGenerator.new()
	rng.seed=53245
	for i in 23:
		var a:=.754+i*.217
		var r:=1.161+.285*sin(4.981*i)
		var base:=Vector3(sin(a)*r,-.369,cos(a)*r*.928-.157)
		var breadth:=rng.randf_range(.433,.766)
		var top:=rng.randf_range(1.299,2.062)-.532*cos(a)
		var rings:=[]
		for row in [Vector2(.0,1.1),Vector2(.487,1.),Vector2(.838,.882),Vector2(.973,.545),Vector2(1.,.02)]:
			var line:=PackedVector3Array()
			for k in 7:
				var yaw:=TAU*k/7.+i*.229
				var f:float=breadth*row.y*(1.+.157*sin(yaw*6.154+2.681*i))
				line.append(base+Vector3(sin(yaw)*f-base.x*row.x*.228,top*row.x+.064*sin(2.412*i+yaw)*row.x,cos(yaw)*f))
			rings.append(line)
		grid(rings,GRANITE*(.791+.183*sin(float(i)*5.146)),STONE,true)
		if i%2:
			var ore:Vector3=rings[2][0].lerp(rings[3][0],.542)
			turn(ore,[[-.137,.108],[.041,.179],[.159,.023]],Color("d6ae4b"),METAL,5,1.144,.157)
	block(Vector3(0,.522,.398),Vector3(1.871,1.711,.833),Color("242421"),STONE)
	for j in 6:
		block(Vector3((j-2.5)*.318,1.469,.011),Vector3(.31,.351,1.979),GRANITE*(.79+.179*cos(4.22*j)),STONE)
	for side:float in [-1.,1.]:
		beam(Vector3(side*.756,-.411,1.053),Vector3(side*.694,1.493,1.054),.184,.209,ELM)
		beam(Vector3(side*.679,.962,1.022),Vector3(side*.348,1.382,1.022),.103,.151,ASH)
		beam(Vector3(side*.753,-.329,1.052),Vector3(side*1.279,.457,.973),.107,.147,TEA)
	block(Vector3(0,1.493,1.052),Vector3(2.173,.218,.249),ELM)
	for j in 6:
		block(Vector3(.0,.003,1.011+.152*j),Vector3(1.15,.06,.142),TEA)
	# The warm metal vein is visible from the default RTS camera.
	for i in 15:
		var pos:=Vector3(.678*sin(3.715*i),1.578+.054*cos(5.716*i),.303+.573*sin(1.713*i))
		var n:=Basis(Vector3(1.,.73,.236).normalized(),.471*i)
		block(pos,Vector3(.215,.253,.154),Color("dca64c"),METAL,n)
	_lantern(Vector3(-.859,1.105,1.278))
	_basket(Vector3(.956,.016,1.458),Color("d7a347"))
	_basket(Vector3(1.374,.016,1.061),Color("c19042"))
	return finish()

func woodpile() -> ArrayMesh:
	for j in 2:
		for i in 3-j:
			var p:=Vector3(-.229+j*.092+i*.188,.083+j*.144,0.)
			beam(p+Vector3.FORWARD*.558,p+Vector3.BACK*.558,.164,.151,ASH)
			for side:float in [-1.,1.]:
				block(p+Vector3(0,0,.56*side),Vector3(.138,.127,.011),FLAX)
	for side:float in [-1.,1.]:
		block(Vector3(-.04,.312,side*.261),Vector3(.575,.023,.057),TEA)
	return finish()

func stage() -> ArrayMesh:
	for i in 5:
		for side:float in [-1.,1.]:
			var pos:=Vector3((i-2)*1.428,.0,side*1.39)
			turn(pos,[[-.267,.146],[.179,.131],[.254,.107]],GRANITE,STONE,8)
			turn(pos,[[.177,.101],[.569,.096]],ELM,WOOD,8)
		block(Vector3((i-2)*1.428,.459,.0),Vector3(.15,.165,3.274),TEA)
	for j in 12:
		block(Vector3(0,.581,(j-5.5)*.285),Vector3(6.137,.118,.277),ASH*(.893+.089*sin(4.713*j)))
	for side:float in [-1.,1.]:
		block(Vector3(0,.425,side*1.621),Vector3(6.15,.195,.173),RED)
		for other:float in [-1.,1.]:
			turn(Vector3(side*2.891,.64,other*1.489),[[0.,.091],[.839,.078],[.866,.096],[.957,.021]],TEA,WOOD,8)
		for y:float in [.925,1.332]:
			block(Vector3(side*2.89,y,.0),Vector3(.068,.068,3.224),ELM)
		for j in 8:
			block(Vector3(side*2.89,.986,(j-3.5)*.371),Vector3(.039,.657,.048),RED)
		turn(Vector3(side*2.825,-.057,-1.659),[[0.,.091],[3.026,.086],[3.087,.059]],ELM,WOOD,8)
		_lantern(Vector3(side*2.458,2.337,-1.6))
	for y:float in [.931,1.328,2.731]:
		block(Vector3(0.,y,-1.641),Vector3(5.972,.106,.111),TEA)
	for i in 13:
		var p:=Vector3((i-6)*.429,1.102,-1.632)
		block(p,Vector3(.086,.79,.088),ELM)
	block(Vector3(0.,2.737,-1.567),Vector3(1.509,.495,.145),RED)
	for j in 4:
		block(Vector3(0.,.071+.16*j,2.694-.26*j),Vector3(2.236,.176,.337),ASH)
	for side:float in [-1.,1.]:
		beam(Vector3(side*1.064,-.095,2.811),Vector3(side*1.064,.561,1.451),.091,.167,TEA)
	return finish()

func foundation() -> ArrayMesh:
	for s:float in [-1.,1.]:
		beam(Vector3(1.97*s,.048,-1.974),Vector3(1.97*s,.048,1.974),.041,.044,FLAX,CLOTH)
		beam(Vector3(-1.974,.048,1.97*s),Vector3(1.974,.048,1.97*s),.041,.044,FLAX,CLOTH)
		for r:float in [-1.,1.]:
			turn(Vector3(1.97*s,0.,1.97*r),[[-.386,.064],[.685,.064],[.713,.011]],ELM,WOOD,8)
			block(Vector3(1.97*s,.52,1.97*r),Vector3(.171,.11,.171),INDIGO,CLOTH)
		_parcel(Vector3(s*.763,.01,.693),.437)
	return finish()

func frame() -> ArrayMesh:
	for s:float in [-1.,1.]:
		for j in 4:
			var a:=Vector3((j-1.5)*1.312,.0,s*1.964)
			turn(a,[[-.295,.076],[2.721,.069],[2.74,.013]],ASH,WOOD,7)
			for h:float in [.52,1.431,2.623]:
				turn(a+Vector3.UP*h,[[.0,.088],[.094,.089]],TEA,WOOD,7)
			if j<3:
				beam(a+Vector3.UP*.41,a+Vector3(1.312,1.456,.0),.071,.084,ELM)
		for h:float in [.464,1.497,2.531]:
			block(Vector3(0.,h,s*1.96),Vector3(4.23,.096,.098),ELM)
			block(Vector3(s*1.96,h,0.),Vector3(.091,.097,4.23),ELM)
		for j in 3:
			block(Vector3(0,1.598,(1.667+.163*j)*s),Vector3(4.311,.097,.155),ASH)
		beam(Vector3(1.066+s*.231,.0,2.491),Vector3(1.066+s*.231,1.62,1.894),.061,.067,TEA)
	for i in 6:
		block(Vector3(1.066,.146+.237*i,2.438-.088*i),Vector3(.589,.063,.058),ASH)
	return finish()

func stairs() -> ArrayMesh:
	for i in 3:
		block(Vector3(0,.079+.156*i,.428-.268*i),Vector3(2.574,.166,.294),GRANITE,STONE)
	for side:float in [-1.,1.]:
		turn(Vector3(side*1.289,0.,.028),[[-.28,.127],[.439,.118],[.543,.069]],GRANITE,STONE)
		turn(Vector3(side*1.289,0.,.028),[[.496,.068],[1.181,.068]],ELM,WOOD)
		_lantern(Vector3(side*1.289,1.407,.029))
	return finish()

func quay() -> ArrayMesh:
	for j in 10:
		block(Vector3(0.,-.052,(j-4.5)*.202),Vector3(2.024,.104,.194),ASH*(.928+.084*cos(3.572*j)))
	for s:float in [-1.,1.]:
		block(Vector3(s*.746,-.14,.0),Vector3(.124,.137,2.036),ELM)
		for r:float in [-1.,1.]:
			turn(Vector3(s*.735,.0,r*.748),[[-1.677,.092],[-.08,.081]],TEA,WOOD,7)
	return finish()

func temple() -> ArrayMesh:
	for j in 3:
		turn(Vector3.UP*(.138*j),[[-.262,1.431-.138*j],[.14,1.431-.138*j],[.145,.021]],GRANITE,STONE,8)
	for i in 8:
		var yaw:=i*TAU/8.
		var p:=Vector3(sin(yaw),0,cos(yaw))
		turn(p,[[.423,.082],[2.397,.079]],RED,WOOD,9)
		turn(p,[[.391,.127],[.521,.129],[.613,.078]],GRANITE,STONE,8)
		turn(p,[[2.152,.084],[2.321,.161],[2.353,.151]],ELM,WOOD,8)
		var heap:=Vector3(0,3.423,0)
		beam(p*1.531+Vector3.UP*2.467,heap,.135,.154,Color("576059"),TILE)
		beam(p*1.746+Vector3.UP*2.492,p*1.464+Vector3.UP*2.386,.104,.129,Color("676b5e"),TILE)
	turn(Vector3.ZERO,[[2.313,.01],[2.334,1.574],[2.466,1.519],[2.734,.937],[3.431,.057]],Color("425351"),TILE,8)
	turn(Vector3.ZERO,[[3.4,.121],[3.539,.119],[3.597,.044],[3.721,.01]],GILT,METAL,8)
	turn(Vector3.ZERO,[[.39,.601],[.538,.654],[.64,.572],[.764,.728],[.865,.717],[.873,.005]],ELM,WOOD,8)
	block(Vector3(0.,2.222,1.034),Vector3(1.185,.372,.117),TEA)
	return finish()
