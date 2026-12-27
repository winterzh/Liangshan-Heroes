extends RefCounted
## 同一套孔距用于铺在地面的机匣和从孔里升起的钢刃。八节匣板沿长轴排列，两端收窄。
const Atelier=preload("res://chronicle/terrain/atelier.gd")
const Smith=preload("res://chronicle/terrain/defense_art.gd")
const SECTIONS:=8
const PITCH:=.69
const END:=PITCH*3.
const RADIUS:=1.06
const QUARREL:=.94
const SHOT_COUNT:=SECTIONS*2
const STRIKE:=15
const RETRACT:=24

# 炉圈与栅条齐高，灯芯、焦炭在下。标记 18~21 只改变表面，不参与触发和判定。
const CAST:=18
const BAND:=19
const EMBERS:=20
const CINDER:=21

static func firepit()->ArrayMesh:
	var kit:=Smith.new()
	var steel:=Color("4e4c4a")
	var brass:=Color("986038")
	var soot:=Color("241a18")
	# 外缘分三次收口，积灰槽的内侧有一道被踩亮的嵌铜。
	kit.turn(Vector3.ZERO,[[-.04,1.174],[.032,1.172],[.045,1.15],[.045,1.098],[.017,1.08],[.013,.002]],soot,CAST,48)
	kit.turn(Vector3.ZERO,[[.031,1.113],[.053,1.108],[.069,1.082],[.071,1.012],[.065,.994],[.041,.98]],brass,BAND,48)
	kit.turn(Vector3.ZERO,[[.042,.997],[.071,.986],[.082,.948],[.079,.894],[.021,.867]],steel,CAST,48)
	kit.turn(Vector3.ZERO,[[.021,.936],[.023,.001]],soot,EMBERS,48)
	# 火床不是橙色排灯。晶面暗炭露在红炽的火隙间。
	var rng:=RandomNumberGenerator.new()
	rng.seed=130917
	for i in 59:
		var pos:=Vector2.from_angle(2.4*i+rng.randfn(.0,.104))*sqrt((i+.13)/59.)*.853
		var r:=rng.randf_range(.042,.129)
		var h:=rng.randf_range(.019,.041)
		var foot:=Vector3(pos.x,.016,pos.y)
		kit.turn(foot,[[.0,r],[h*.708,r*.819],[h,r*.379],[h+.006,.002]],soot,CINDER,5,rng.randf_range(.69,1.34),.269)
	for j in [-1.,1.]:
		kit._hewn(Vector3(.0,.049,.527*j),Vector3(1.561,.021,.048),.006,soot,CAST,Basis.IDENTITY,false)
	for i in range(-5,6):
		var x:=i*.158
		var depth:=sqrt(.948*.948-x*x)
		var temper:=steel*(.874+.145*cos(i*14.39))
		kit._hewn(Vector3(x,.066,.0),Vector3(.081,.056,depth*2.),.012,temper,CAST,Basis.IDENTITY,false)
	# 槽内的铆头低于顶面，不覆盖脚底的选择圈。
	for i in 12:
		var foot:=Basis(Vector3.UP,TAU*(i+.5)/12.)*Vector3(0.,.068,1.049)
		kit.turn(foot,[[.0,.049],[.007,.044],[.011,.039]],soot,CAST,8)
		kit.turn(foot,[[.004,.034],[.017,.031],[.024,.009],[.024,.001]],Color("c4894b"),BAND,6)
	return kit.finish()

static func socket(i:int,sign_z:float)->Vector3:
	return Vector3((i-3.5)*PITCH,.0,sign_z*(.321 if i in [0,7] else .456))

static func casing(bow:bool)->ArrayMesh:
	var kit:=Smith.new()
	var stone:=Color("55493d")
	var bronze:=Color("ad7940")
	# 铺在水沟上时能看见下层承重木和两头的铁箍，浅水仍从横梁下穿过。
	var length:=PITCH*SECTIONS
	var rail:=.863 if bow else .995
	for side:float in [-1.,1.]:
		kit._hewn(Vector3(.0,-.053,side*.481),Vector3(length+.069,.161,.274),.027,kit.TEA,kit.WOOD)
		var end:=Vector3(side*(length-.147)*.5,.011,.0)
		kit._hewn(end,Vector3(.176,.081,rail*1.728),.017,Color("473829"),kit.WOOD)
		for z:float in [-.701,.701]:
			kit._hewn(end+Vector3(.0,.025,z*rail),Vector3(.182,.052,.183),.01,Color("52463a"),kit.METAL)
			kit.turn(end+Vector3(.0,.046,z*rail),[[.0,.047],[.018,.039],[.023,.001]],bronze,kit.METAL,6)
		kit._hewn(Vector3(.0,.003,rail*side),Vector3(6.*PITCH+.093,.068,.084),.011,kit.TEA,kit.WOOD)
	for i in SECTIONS:
		var center:=Vector3((i-3.5)*PITCH,.013,.0)
		var half:float=.658 if i==0 or i==SECTIONS-1 else (.835 if bow else .966)
		kit._hewn(center,Vector3(PITCH-.021,.071,half*2.),.015,stone,kit.STONE,Basis.IDENTITY,false)
		kit._hewn(center+Vector3.UP*.024,Vector3(PITCH-.055,.056,half*1.79),.012,Color("535755")*(1.+.074*cos(i*11.6)),22,Basis.IDENTITY,false)
		for s:float in [-1.,1.]:
			var foot:=socket(i,s)
			var inlay:=center+Vector3(0.,.055,(half-.091)*s)
			kit._hewn(inlay,Vector3(PITCH-.024,.054,.137),.011,Color("7f5533"),kit.METAL,Basis.IDENTITY,false)
			kit.block(inlay+Vector3(.0,.004,-s*.104),Vector3(PITCH-.064,.012,.056),Color("701f19"),kit.WOOD)
			for x:float in [-.212,.212]:
				kit.turn(inlay+Vector3(x,.017,0.),[[.0,.057],[.021,.052],[.031,.013]],bronze,kit.METAL,6)
			if bow:
				kit.block(foot+Vector3.UP*.065,Vector3(.467,.023,.23),Color("201c19"),kit.STONE)
				for j:float in [-1.,1.]:
					kit._hewn(foot+Vector3(.0,.078,j*.112),Vector3(.474,.049,.041),.009,bronze,kit.METAL,Basis.IDENTITY,false)
				kit.block(foot+Vector3.UP*.087,Vector3(.291,.024,.036),kit.ASH,kit.WOOD)
				kit.turn(foot+Vector3(.118,.0,.0),[[.076,.079],[.104,.051],[.11,.001]],Color("abafb1"),kit.METAL,4)
			else:
				kit.turn(foot,[[.043,.254],[.079,.249],[.091,.222],[.088,.16],[.069,.121]],Color("373232"),kit.METAL,16)
				kit.turn(foot,[[.087,.214],[.094,.2],[.102,.173],[.096,.142],[.072,.127]],Color("93592e"),kit.METAL,16)
				# 锁孔的钢嘴收在铜口内，升刃仍以同一个 socket() 定位。
				kit.turn(foot,[[.069,.133],[.086,.128],[.093,.115],[.072,.097]],Color("62635e"),kit.METAL,12)
				kit.turn(foot,[[.067,.132],[.069,.001]],Color("141517"),kit.STONE,12)
	for i in 2:
		var z:=.076 if i==0 else -.076
		kit.block(Vector3(.0,.079,z),Vector3(length-.14,.024,.029),bronze,kit.METAL)
	return kit.finish()

static func _lance(kit,foot:Vector3,index:int,side:float)->void:
	# 叶形枪头由四条刃脊相交，同一钢面的亮边与暗面随光线移动。
	var axis:=Basis(Vector3.UP,side*.43+.27*sin(index*2.17))
	var length:=.88+.133*cos(index*4.1+side*.81)
	var handle:=Color("50372c")
	kit.turn(foot,[[-.17,.091],[length-.12,.086],[length,.07]],handle,kit.WOOD,9)
	kit.turn(foot,[[length-.23,.091],[length-.205,.105],[length-.05,.099],[length,.073]],Color("774936"),kit.METAL,10)
	for offset in [-.193,-.135,-.077]:
		kit.turn(foot,[[length+offset-.017,.103],[length+offset,.116],[length+offset+.016,.102]],kit.GILT,kit.METAL,10)
	var low:=foot+Vector3.UP*(length-.052)
	var middle:=foot+Vector3.UP*(length+.204)
	var point:=foot+Vector3.UP*(length+.91)
	var iron:=[Color("97a7af"),Color("c9d2d3"),Color("7891a1"),Color("dfe4e1")]
	var facets:=[Vector3(.189,0.,.0),Vector3(.0,.0,.062),Vector3(-.189,0.,.0),Vector3(.0,.0,-.062)]
	for j in 4:
		var a:Vector3=axis*facets[j]
		var b:Vector3=axis*facets[(j+1)%4]
		kit.panel(low+a*.29,middle+a,middle+b,low+b*.29,iron[j]*.78,kit.METAL)
		kit.panel(middle+a,point+a*.016,point+b*.016,middle+b,iron[j],kit.METAL)
		if j%2==0:
			kit.beam(middle+a,point,.017,.021,Color("fef3dc"),kit.METAL)

static func bank(stage,position:Vector3)->Node3D:
	var race:=Node3D.new()
	race.position=position+Vector3.UP*.063
	for row in 2:
		var kit:=Atelier.new()
		for i in SECTIONS:
			var sign_z:=1. if (i+row)%2==1 else -1.
			_lance(kit,socket(i,sign_z),i,sign_z)
		var iron:=MeshInstance3D.new()
		iron.mesh=kit.finish()
		iron.material_override=stage.get_parent().field._shades.Racks
		race.add_child(iron)
	race.hide()
	stage.add_child(race)
	return race

static func lift(bank_node:Node3D,step:int)->void:
	bank_node.visible=step<RETRACT
	if not bank_node.visible:return
	for i in 2:
		# 枪杆在地表以下伸缩。出刃、回震、收刃各用独立的行程，枪头不发生形变。
		var t:=float(step)-i*.65
		var raised:=smoothstep(-1.74,1.6,t)*(1.-smoothstep(13.,22.,t))
		var shock:=.115*sin(clampf(t-1.,0.,6.)*PI/3.)*(1.-smoothstep(2.,7.,t))
		bank_node.get_child(i).position.y=-1.98*(1.-raised)+shock
