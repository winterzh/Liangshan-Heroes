extends RefCounted
## 五幕布景。只在进场时按关卡消息排布，交互机关和人物随战局层单独更新。
const Animal = preload("res://chronicle/fauna/body.gd")
var field
var rng:RandomNumberGenerator
const WATER := -.18
# 两厢排水接在北岸，向南收进街前暗沟。坐标避开固定防线最宽的一批货栈。
const WEST:=-3.27
const EAST:=29.88
const WEST_BOW:=2.814
const EAST_BOW:=1.774
const INLET:=-15.97
const DRAIN:=26.13
const AXIS:=(INLET+DRAIN)*.5
var act := 0
var chapter := 1
var choice := 0
var canals:Array=[]
var mobile := OS.has_feature("mobile")

func dress(host, theme:int, number:int, branch:int) -> void:
	field = host
	rng = host._rng
	act = theme
	chapter = number
	choice = branch
	# 渡船的两盏暖灯从上游逐渐靠近，随船一起换向。
	var point := Vector2(-13.5+(chapter%3)*1.7, -23.8+act*.51)
	var heading := 1.32 + .056*act
	if not (chapter in [3,7,10,11,12,13,14,15] or chapter == 2 and choice == 0):
		put("Ferry",point,1.51,heading,WATER)
		var prow := point + Vector2.DOWN.rotated(-heading)*2.32
		put("LampPair",prow,1.33,heading,WATER+.44)
		field._glow(prow,WATER+1.85)
		put("Light",prow,1.,0.,WATER+.115)
	if act < 3:
		bank()
		orchard()
	channels()
	if act==2:coping()
	if chapter==1:
		put("FirstRain",Vector2(-23.644,6.32),.86,.17)
	if chapter in [4,5,6]:
		put("HighCap",Vector2(-24.16,14.45),.653,1.921)
		put("FirstRain",Vector2(-23.87,13.43),.791,.28)
	if chapter in [10,11]:
		put("FirstRain",Vector2(-19.72,27.056),1.119,.988)
	if chapter==15:
		put("Picked",Vector2(-25.763,11.53),.776,1.32)
	match act:
		0: inn()
		1: stables()
		2: redoubt()
		3: flotilla()
		4: flagship()

func put(kind:String, p:Vector2, size := 1., yaw := .0, y := .0) -> void:
	field._place(kind,p,Vector3.ONE*size,yaw,y)

func flame(p:Vector2, size:float, lit := true) -> void:
	for j in 3:
		var q := p + Vector2(.15*j-.09,.286*(j-1))*size
		put("Blaze%d"%j,q,size*[1.28,1.64,1.34][j],.16*j,WATER+.51)
	if lit:field._glow(p,WATER+1.57,true)
	put("Light",p+Vector2(.21,.49),size,0.,WATER+.115)
	# 只给远侧两条船腾起体积烟，避免近岸浓烟掩住人物。
	if lit and p.y < -15. and field._smoke.size() < 2 and not mobile and DisplayServer.get_name() != "headless":
		var plume = load("res://chronicle/terrain/signal_fire.gd").new()
		plume.position = Vector3(p.x,.42,p.y)
		plume.phase = p.x*.15
		plume.axis = Vector2.RIGHT
		plume.origin_time = 0.
		if not field._smoke.is_empty():
			plume.texture = field._smoke[0].texture
		field.add_child(plume)
		field._smoke.append(plume)

func channels() -> void:
	# 浮桥台面低于脚圈。支流的中心线一直连接到主河中心线。
	if chapter in [3,12,14,15]:
		ford(Vector2(12.,.45),74.,1.72)
	if chapter == 15:
		ford(Vector2(12.,14.5),74.,1.72)
	if chapter in [10,11]:
		ford(Vector2(12.,7.5),74.,1.94)
	if chapter == 7:
		ford(Vector2(29.15,7.5),42.5,2.07)
		ford(Vector2(7.9,-2.),28.,2.12,true)
		put("Culvert",Vector2(7.68,12.55))
	if chapter == 2 and choice == 0:
		var drain:=Vector2(16.,7.55)
		while not field._clear_of_iron(drain,1.2) and drain.y>-6.:drain.y-=.65
		var reach:=drain.y+15.41
		ford(Vector2(16.,-16.+.5*reach),reach,2.12,true)
		put("Culvert",drain)
	if act < 3 and chapter != 3:
		for x:float in [WEST,EAST]:
			if chapter == 7 and x>0.:continue
			ford(Vector2(x,AXIS),DRAIN-INLET,2.27,true)
			put("Culvert",Vector2(x+bend(AXIS-DRAIN,x,true),DRAIN+.138),1.04)

# 水面、河床和种植线共用曲线。内渠保留丁字交口，西渠在路中央绕开机关，
# 东渠在营墙外拐向两个货垛的间隙。正的 a 沿上游方向。
static func bend(a:float,x:float,vertical:bool)->float:
	var d:=.229*sin(a*.475)+.137*sin(a*.932+.73)
	if vertical:
		if is_equal_approx(x,WEST):
			d+=1.11*(1.-smoothstep(4.61,11.85,absf(AXIS-a-7.5)))
			d-=WEST_BOW*smoothstep(7.84,14.322,a)
		elif is_equal_approx(x,EAST):d-=EAST_BOW*smoothstep(6.61,13.85,a)
		elif is_equal_approx(x,7.9):
			# 北岸两垛之间的水道宽两米，河床从丁字口上游缓缓收直。
			d=lerpf(d,.1,1.-smoothstep(2.6,4.8,absf(a+4.5)))
	return d

func _at_mouth(x:float)->bool:
	if chapter==3:return false
	if absf(x-(WEST-WEST_BOW))<2.25:return true
	if chapter==7:return absf(x-7.9)<2.15
	if chapter==2 and choice==0 and absf(x-16.)<2.09:return true
	return absf(x-(EAST-EAST_BOW))<2.25

func _crossings(vertical:bool,at:float)->Array:
	if not vertical:return [-14.,38.]
	# 中路从营门向内收拢；两侧驿路横穿水渠，桥位和路心对齐。
	var curve:float=[1.2,.0,-1.][act]
	return [-5.4,7.5+curve*(.228 if at<.0 else -.54),20.4]

func ford(center:Vector2, length:float, width:float, vertical := false) -> void:
	var angle := .5*PI if vertical else .0
	if act>=3:
		# 甲板本身无积水，冻结时刻也不会把接缝错认成会开关的机关。
		var n:=ceili(length/4.08)
		for i in n:
			var pos:=center+Vector2.RIGHT*(length*((i+.5)/n-.5))
			field._place("Joinery",pos,Vector3(length/n/4.08,1.,width*.53))
		return
	canals.append([center,length,width,vertical])
	field._damp(center,length,width,vertical)
	wetland(center,length,width,vertical)
	# 靠泊区与船员调头处保留齐水木排，不让干燥的拱板穿过船底。
	if length < 5.:return
	var start := center.y if vertical else center.x
	var along := Vector2.DOWN if vertical else Vector2.RIGHT
	for marker:float in _crossings(vertical,center.x):
		if absf(marker-start)>length*.5-1.12:continue
		if chapter==7 and vertical and center.x>0. and absf(marker-7.5)<2.:continue
		var p:=center+along*(marker-start)
		var offset:=bend(start-marker if vertical else marker-start,center.x,vertical)
		p+=Vector2(offset,.0) if vertical else Vector2(.0,offset)
		field._place("Bridge",p,Vector3(1.24,1.,width*.627),angle+.024*sin(.87*marker))

# 炮垒的排水沟沿实测岸线砌石。待所有支流写入后再读水深，丁字口留空。
func coping()->void:
	var masonry:=RandomNumberGenerator.new()
	masonry.seed=hash([chapter,choice,127])
	for line in canals:
		var center:Vector2=line[0]
		var length:float=line[1]
		var width:float=line[2]
		var vertical:bool=line[3]
		var axis:=Vector2.UP if vertical else Vector2.RIGHT
		var normal:=Vector2.RIGHT if vertical else Vector2.DOWN
		for side:float in [-1.,1.]:
			var a:=-.5*length+.197
			while a<.5*length-.25:
				var span:=minf(masonry.randf_range(.578,1.181),.5*length-a)
				var rise:=masonry.randf_range(.84,1.381)
				var edge:=(.427+masonry.randf_range(-.012,.018))*side*width
				var t:=a+.5*span
				a+=span
				var from:=center+axis*(t-span*.5)+normal*(edge+bend(t-span*.5,center.x,vertical))
				var to:=center+axis*(t+span*.5)+normal*(edge+bend(t+span*.5,center.x,vertical))
				var at:=(from+to)*.5
				if at.y< -14.92 or at.x>49.7:continue
				# 转角、交叉口、边桥、地刺和机关都留出净空。部分旧石已松脱。
				var tilt:=(to-from).normalized()
				var clear:=true
				for q:Vector2 in [at-tilt*span*.434,at,at+tilt*span*.434]:
					var column:=Vector2i((q-field.MAP_ORIGIN)*field.DENSITY)
					if not Rect2i(0,0,field.WIDTH,field.HEIGHT).has_point(column):
						clear=false
						break
					var value:Color=field._field.get_pixelv(column)
					if value.b>.63 or value.g>.322 or not field._clear_of_iron(q,.024):
						clear=false
						break
				if not clear or masonry.randf()<.071:continue
				field._place("Coping",at,Vector3(from.distance_to(to)-.027,rise,masonry.randf_range(.89,1.221)),-tilt.angle())
				# 紧贴脚下的水渍，不给后来的配石施加额外禁区。
				field._stamp(at-tilt.abs()*(span*.406),at+tilt.abs()*(span*.406),.439,false,.279)

func wetland(center:Vector2,length:float,width:float,vertical:bool) -> void:
	# 低矮岸草、湿石间断成簇。河中有空隙，能看出水流，也能看清贴地的预警。
	var along:=Vector2.UP if vertical else Vector2.RIGHT
	var across:=Vector2.RIGHT if vertical else Vector2.DOWN
	for sign_side:float in [-1.,1.]:
		var x:=-.49*length
		while x<.5*length:
			var a:=x
			x+=rng.randf_range(1.78,3.69) if mobile else rng.randf_range(1.032,2.63)
			var d:=bend(a,center.x,vertical)
			var p:=center+along*a+across*(d+sign_side*width*.386)
			var foot:float=p.y if vertical else p.x
			if _crossings(vertical,center.x).any(func(mx):return absf(foot-mx)<1.279):continue
			if not field._open(p,.54):continue
			var density:=rng.randi_range(2,5)
			for i in density:
				var k:=rng.randf_range(.47,1.051)
				var q:=p+along*rng.randfn(.0,.318)+across*rng.randfn(.0,.095)
				if i==0 or i==4:
					field._place("Stone",q,Vector3(.612,.429,.484)*k,rng.randf()*TAU,-.094*k)
				else:
					put("BankSedge" if i%2 else "Sedge",q,k,rng.randf()*TAU,-.032)
			if density>=4:
				var r:=p-across*(.29*sign_side)
				if act!=2 and absf(a)>.28*length and rng.randf()<.27:
					put("WaterLotus",r,.52,rng.randf()*TAU,.022)
				else:put("Bulrush",p,.504,rng.randf()*TAU,-.057)

func copse(kind:String,p:Vector2,k:float) -> void:
	put(kind,p,k,rng.randf()*TAU,-.041)
	field._stamp(p,p,1.67*k)
	for j in (6 if mobile else 11):
		var q:=p+Vector2.from_angle(j*2.396)*rng.randf_range(.22,1.74)*k
		var size:=k*rng.randf_range(.64,1.12)
		if j<2:put("Bush",q,size*.66,rng.randf()*TAU,-.114)
		elif j<5:put("Fern",q,size,rng.randf()*TAU,-.056)
		else:put("ReleafEdge",q,1.24*size,rng.randf()*TAU,.011)

func orchard() -> void:
	# 大树沿寨外或码头外沿成景。前景留出出阵处，不在通道里摆无碰撞的树干。
	if act==0:
		copse("BlushMaple",Vector2(-24.81,1.84),.96)
		copse("FieldElm",Vector2(-25.45,18.71),.78)
		copse("ShoreWillow",Vector2(-11.,-13.86),1.06)
		copse("BlushMaple",Vector2(4.95,-13.47),.883)
		copse("ShoreWillow",Vector2(34.3,-14.11),1.09)
		copse("BlushMaple",Vector2(48.95,16.23),.923)
	elif act==1:
		for p:Vector2 in [Vector2(-27.8,-4.6),Vector2(-26.26,18.),Vector2(-7.54,-14.16),Vector2(24.37,-14.49),Vector2(48.7,22.)]:
			copse("OldPine",p,.925)
			copse("WindPine",p+Vector2(2.,-1.46),.66)
		copse("ShoreWillow",Vector2(2.3,-13.91),1.12)
		for j in 46:
			var p:=Vector2(rng.randf_range(-24.,48.),rng.randf_range(-15.8,-12.91))
			if not _at_mouth(p.x):put("Bamboo",p,rng.randf_range(.58,1.05),rng.randf()*TAU)
	else:
		for pos:Vector2 in [Vector2(-17.4,-13.8),Vector2(17.,-14.),Vector2(49.,2.7),Vector2(-25.,20.6)]:
			copse("WindPine",pos,.923)
	for i in (75 if mobile else 138):
		var q:=Vector2(rng.randf_range(-23.66,48.),rng.randf_range(-12.4,26.72))
		var margin:=q.y<-9.6 or q.y>24.69 or q.x<-21.82 or q.x>45.5
		if not margin and act!=1:continue
		if not field._open(q,.19):continue
		var k:=rng.randf_range(.71,1.27)
		for j in rng.randi_range(3,8):
			var p:=q+Vector2(rng.randfn(.0,.44),rng.randfn(.0,.226))
			put("GrassEdge" if j%3 else "OrchardEdge",p,k,rng.randf()*TAU,-.024)
		if margin and i%3==0:put("Bush",q,k*.649,rng.randf()*TAU,-.164)

func bank() -> void:
	for i in (56 if mobile else 117):
		var p:=Vector2(rng.randf_range(-29.,49.),rng.randf_range(-15.78,-14.52))
		var size:=rng.randf_range(.53,.926)
		if _at_mouth(p.x):continue
		field._place("Stone",p,Vector3(.91,.56,.78)*size,rng.randf()*TAU,-.21*size)
		for k in 3:
			var q:=p+Vector2(rng.randfn(.0,.251),rng.randfn(.29,.287))
			put("Sedge" if k%2 else "BankSedge",q,size,rng.randf()*TAU,-.121)
	for i in 99:
		var p := Vector2(rng.randf_range(-32.,50.),rng.randf_range(-16.25,-15.3))
		if _at_mouth(p.x):continue
		put("Bulrush" if i%3 else "Stone",p,rng.randf_range(.48,1.3),rng.randf()*TAU,-.32)
		if not i%4:
			put("WaterLotus",p-Vector2.DOWN*rng.randf_range(1.25,4.1),1.02,rng.randf()*TAU,WATER+.03)
	for i in (83 if mobile else 149):
		var p := Vector2(rng.randf_range(-37.,48.),rng.randf_range(27.,37.))
		if i%3==0:p=Vector2(rng.randf_range(-35.,-24.),rng.randf_range(-12.,27.))
		put("Bush" if i%3 else "Fern",p,rng.randf_range(.61,1.33),rng.randf()*TAU,-.04)
	for i in 24:
		var p := Vector2(rng.randf_range(-44.,-35.),rng.randf_range(-12.,30.))
		put("Pine",p,rng.randf_range(.86,1.63),rng.randf()*TAU)
	var east:float = [51.,55.,50.][act]
	for i in 63:
		var z := rng.randf_range(-14.38,35.)
		if act == 0 and z > 4.48 and z < 12.23:continue
		if chapter == 7 and absf(z-7.5) < 1.49:continue
		var p := Vector2(east+rng.randf_range(.09,1.18),z)
		put("Reeds" if i%4 else "Stone",p,rng.randf_range(.65,1.21),rng.randf()*TAU,-.3)

func inn() -> void:
	for i in 5:
		var q := Vector2(-29.66,-8.+i*7.75)
		put("Tavern" if i%2 else "House",q,.96,PI*.5)
		put("Maple",q+Vector2(.69,3.89),.87,rng.randf()*TAU)
	for j in 9:
		put("House",Vector2(-21.77+j*8.6,33.4+(j%2)),.76,PI)
		put("Maple",Vector2(-17.41+j*8.6,32.24),.826,rng.randf()*TAU)
	for i in 23:
		var p := Vector2(-21.4+i*3.07,27.67)
		if chapter!=3 and minf(absf(p.x-WEST),absf(p.x-EAST))<1.52:continue
		if i%3:put(["Booth","Rice","Silk","Booth","Rice"][i%5],p,.86,PI)
		else:put("Maple",p+Vector2.DOWN*1.14,.678,rng.randf()*TAU)
	for i in 13:
		var p := Vector2(-24.86,-9.35+i*2.81)
		if i in [5,7]:
			put("Lantern",p,1.16)
			field._glow(p,1.67)
		elif i not in [4,6,10]:
			var style:String=["Rice","SilkBooth","Booth","RiverBooth","","","","","Festival","Silk","","Booth","Rice"][i]
			put(style,p,.83,1.57)
			if style in ["Festival","SilkBooth","RiverBooth"]:put("Age"+style,p,.83,1.57)
	for i in 24:
		var p := Vector2(-22.9+i*3.04,-12.84)
		if _at_mouth(p.x):continue
		if i%4==0 and i!=4:put("Lantern",p,1.19)
		else:put("Fence",p)
	put("Jetty",Vector2(53.6,7.4),1.01)
	put("Skiff",Vector2(54.55,11.35),1.21,.09,WATER)
	put("Craft",Vector2(-23.,-20.),1.23,1.05,WATER)
	flame(Vector2(-23.,-20.),.98)

func stables() -> void:
	for i in 24:
		put("Fence",Vector2(-22.55+i*3.,27.05))
		if not _at_mouth(-22.55+i*3.):put("Fence",Vector2(-22.55+i*3.,-12.34))
	for i in 13:
		if i!=6:put("Fence",Vector2(-24.1,-10.57+i*3.0),1.,PI*.5)
		if i%2:put("Tent",Vector2(-30.7,-10.7+i*3.16),1.,PI*.5)
	for i in (70 if mobile else 115):
		var p := Vector2(rng.randf_range(-33.,55.),rng.randf_range(29.64,37.))
		if i%4 == 0:p=Vector2(rng.randf_range(50.8,54.),rng.randf_range(-12.33,26.93))
		put("Pine" if i%3 else "Bamboo",p,rng.randf_range(.63,1.29),rng.randf()*TAU)
	var coats := {}
	var stable := load("res://models/fauna/horse.glb") as PackedScene
	for i in (3 if mobile else 5):
		var horse := Animal.new()
		field.add_child(horse)
		horse.setup(stable.instantiate(),"horse",2,i,false,.0,coats)
		horse.detail(1)
		horse.position = Vector3(-26.14-.68*(i%2),0.,.16+3.12*i)
		horse.rotation.y = 1.26+.31*sin(i*2.41)
		field._herd.append(horse)
		field._stamp(Vector2(horse.position.x-.3,horse.position.z-.173),Vector2(horse.position.x+.3,horse.position.z+.173),.992,false,.67)
	for p:Vector2 in [Vector2(-24.22,4.72),Vector2(-24.22,11.14),Vector2(48.7,26.57)]:
		put("Lantern",p)
		field._glow(p,1.43)

func redoubt() -> void:
	for i in 36:
		put("Wall",Vector2(i*2.-23.,27.68),.98)
		if i%5 == 0:put("Cannon",Vector2(i*2.-23.,27.68),.78,PI,1.84)
		if not _at_mouth(i*2.-23.):put("Fence",Vector2(i*2.-23.,-12.31),.68)
	for i in 26:
		put("Pine",Vector2(-27.4+2.86*i,rng.randf_range(34.1,36.9)),rng.randf_range(.62,1.09),rng.randf()*TAU)
	for i in 10:
		if i in [4,5]:continue
		var p := Vector2(-25.51,-8.04+3.44*i)
		put("Cannon",p,1.14,1.57)
		put("Crates",p-Vector2.RIGHT*1.83,.92)
		if i in [2,3,6]:field._glow(p,1.35)
	put("Barracks",Vector2(-31.75,8.4),1.17,PI*.5)
	for i in 15:
		put("Tent",Vector2(-21.+i*4.7,31.33),.937,PI)
		if i<11:put("Barrier",Vector2(53.33,-10.6+i*3.62),.99,PI*.5,WATER)
		put("Barrier",Vector2(i*3.74-17.,-19.14),.99,.0,WATER)
	for p:Vector2 in [Vector2(-25.12,-12.66),Vector2(48.5,-12.67),Vector2(48.9,28.52),Vector2(-25.3,28.14)]:
		put("Tower",p,.578)
		put("Pennant",p,.93,.0,3.49)
	put("ImperialBoat",Vector2(-25.,-20.24),1.38,1.65,WATER)

func boards() -> void:
	# 九段五列甲板超过寻路外沿 1.5 米。中路船槽铺齐木排。
	for i in 9:
		for j in 5:
			var p := Vector2(12.+(i-4)*74./9.,7.5+(j-2)*8.)
			if act == 3:field._place("Pontoon",p,Vector3(74./9./8.064,1.,8./8.106))
			else:put("Deck",p)

func _coil(p:Vector2,angle:float)->void:
	put("Spool",p,.967,angle)
	field._stamp(p,p,.86)

func flotilla() -> void:
	boards()
	# 浮桥受力处以双缆相连，靠泊开口留给装卸。桩位在寻路边界以外。
	for edge in 2:
		var z:float=-12.25 if edge==0 else 27.25
		for i in 13:
			var post:=Vector2(-24.63+i*6.1,z)
			put("RailPost",post)
			field._stamp(post,post,.54)
		for j in 12:
			if j==2+edge or j==8+2*edge:continue
			var p:=Vector2(-21.58+j*6.1,z)
			put("Hawser",p)
			if (j+edge)%3==1:_coil(p+Vector2(1.95,.46 if edge==0 else -.46),.41*j)
		for j in 7:
			var x:float=-24.68 if edge==0 else 48.68
			put("RailPost",Vector2(x,-10.8+6.1*j))
			if j<6:put("Hawser",Vector2(x,-7.75+6.1*j),1.,-.5*PI)
	for i in 12:
		for z:float in [-11.9,26.95]:
			var p := Vector2(-21.65+i*6.1,z)
			put(["Crates","Powder","Bales","BeamCart","Stores"][i%5],p,.76,.03*sin(i))
			if i%2 == 0:put("Lantern",p+Vector2.RIGHT*1.14,.92)
	for p:Vector2 in [Vector2(-29.,1.2),Vector2(-29.76,12.52),Vector2(-23.,-17.86),Vector2(-4.56,-17.47),Vector2(21.,-19.4),Vector2(43.,-17.3),Vector2(53.,4.2),Vector2(54.,17.6),Vector2(32.2,32.84),Vector2(1.44,33.2),Vector2(-18.44,32.2)]:
		var k := rng.randf_range(1.11,1.54)
		var angle := .42 if p.x < -25. or p.x > 49. else 1.73
		put("ImperialBoat",p,k,angle,WATER)
		flame(p,1.7*k)
		flame(p+Vector2.DOWN.rotated(-angle)*1.51*k,.96*k,false)
	_squadron([
		["Skiff",-24.,-25.16,.93,.81],["Craft",-17.5,-27.31,1.27,1.35],
		["Ferry",-6.5,-25.81,1.28,-1.19],["Craft",1.8,-29.7,1.11,1.12],
		["Skiff",6.6,-26.39,1.08,1.79],["Escort",18.,-28.91,1.33,1.23],
		["Skiff",34.2,-26.22,.92,-1.89],["Craft",40.1,-27.33,1.24,1.03]
	])

func _squadron(order:Array)->void:
	# 近岸是小艇和辎重，后排留两条开阔航道。坐标固定，不消耗玩法随机数。
	for row in order:
		put(row[0],Vector2(row[1],row[2]),row[3],row[4],WATER)

func flagship() -> void:
	boards()
	put("Hull",Vector2(12.,7.5))
	put("Mast",Vector2(-26.85,7.),1.09)
	put("Pennant",Vector2(-26.85,7.),1.41,.0,7.036)
	put("Tower",Vector2(-28.24,1.28),.874,PI*.5)
	put("Drum",Vector2(-26.1,2.04),1.25,1.14)
	put("Drum",Vector2(-26.46,12.78),1.15,1.57)
	for p:Vector2 in [Vector2(52.6,1.97),Vector2(52.6,13.21)]:
		put("Standard",p,.9)
		put("Pennant",p,1.23,.0,2.83)
		put("Cannon",p-Vector2.RIGHT*.97,1.12,1.57)
	for j in 10:
		for z:float in [-11.9,26.95]:
			var x := -21.32+j*7.42
			if (j+int(z>0))%3==1:_coil(Vector2(x+1.53,z),sin(j)*1.47)
			if j%2==0:put("Crates" if j%4 else "Stores",Vector2(x,z),.69)
			else:put("Lantern",Vector2(x,z),.86)
	_squadron([
		["Escort",-26.,-21.9,1.33,1.32],["Escort",-18.54,-19.79,1.16,1.05],
		["ImperialBoat",-11.42,-25.3,1.48,1.51],["Ferry",-7.69,-19.46,1.3,-1.36],
		["Craft",2.29,-22.35,1.12,1.05],["Escort",9.73,-23.05,1.46,1.26],
		["Skiff",14.36,-18.46,.98,-1.95],["ImperialBoat",21.5,-21.64,1.49,1.54],
		["Skiff",28.7,-22.61,1.05,-1.1],["Escort",38.,-19.3,1.23,1.07],
		["Escort",45.5,-22.53,1.46,1.49],["ImperialBoat",53.7,-19.52,1.28,2.03],
		["ImperialBoat",-26.,34.66,1.35,-1.46],["Craft",-17.07,36.54,1.15,-1.19],
		["Ferry",-9.97,32.5,1.36,.95],["Skiff",-3.1,34.3,1.06,.82],
		["Escort",7.3,36.06,1.43,-1.35],["ImperialBoat",15.75,33.7,1.39,-1.52],
		["Escort",24.53,34.74,1.31,-1.7],["Skiff",36.82,32.67,1.06,1.01],
		["Craft",42.7,34.04,1.16,-2.22],["ImperialBoat",49.7,36.77,1.39,-1.93]
	])
