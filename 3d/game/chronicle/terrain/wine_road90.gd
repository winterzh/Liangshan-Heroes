extends RefCounted
## 快活林的陈设只读战役地图。摊面与摊主放在官道的固定摊位内，树篱和门前铺地只负责表现。
const Ground = preload("res://chronicle/terrain/landform.gd")
const LINTEL := .983
const SOURCE := "res://models/road90.glb"
const BUSINESS := {
	"inn":["Bao", "客", -.105], "wine":["Vintner", "酒", .083],
	"goods":["Dyer", "货", -.142], "dice":["Stones", "坊", .069],
	"money":["Changer", "兑", -.036], "tea":["Teashop", "茶", .08],
}
const SIDES := ["Millet","Cellar","Kitchen","Lodging"]
const FINISH := &"craft80"

# 檐下的掌柜避开秤盘、后帘、蒸屉和柜面。横向，前后，身高，转身，衣色。
const VENDORS := {
	"inn":[-.219,-1.296,.986,.039,4], "wine":[1.909,.642,1.024,-.635,0],
	"goods":[1.887,.217,.963,-.667,5], "dice":[1.879,.491,.991,-.637,3],
	"money":[1.935,.414,.989,-.735,2], "tea":[-.204,-1.312,.956,.031,1],
}


static func _porch(market) -> void:
	# 限本关的建筑库。主店与四家分店共享梁柱和灯位，庄园、
	# 图鉴和其他关卡仍用原酒楼。替换后合并网格也取同一组细部。
	var source := (load("res://models/porch90.glb") as PackedScene).instantiate()
	var kit = market.geo.joinery
	market.geo.library["Tavern"] = (source.get_node("Tavern") as MeshInstance3D).mesh
	kit._meshes["Tavern"] = (source.get_node("NearTavern") as MeshInstance3D).mesh
	var detail: Dictionary = kit.craft._load(kit.craft.paths["Tavern"])
	detail["Tavern"] = (source.get_node("AgeTavern") as MeshInstance3D).mesh
	source.free()


static func install(market) -> void:
	_porch(market)
	var ale:=ShaderMaterial.new()
	ale.shader=preload("res://chronicle/terrain/ale90.gdshader")
	ale.set_shader_parameter("chart_extent",market.land.extent)
	if market.geo.sight:ale.set_shader_parameter("sight",market.geo.sight)
	market.geo.materials["Ale90"]=ale
	if market.land.outer:
		for z in range(7,34):
			for x in range(60,69):
				market.land.outer.author_space[Vector2i(x,z)] = true
	var pack := load(SOURCE) as PackedScene
	var source := pack.instantiate()
	for piece: MeshInstance3D in source.find_children("*", "MeshInstance3D", true, false):
		market.geo.library["Mengzhou" + String(piece.name)] = piece.mesh
	source.free()


# 各蒸笼的屉面和壶嘴均按 Blender 的局部坐标安放。吊檐和演员会自然
# 遮住汽柱，雨天、慢放、暂停使用同一时钟。全部共用一个材质和一个立方体。
static func _steam(geo, parent: MeshInstance3D, at: Vector3, span: float, height: float) -> void:
	if not geo.materials.has("Steamer90"):
		var mist := ShaderMaterial.new()
		mist.shader = preload("res://chronicle/terrain/kitchen90.gdshader")
		mist.set_shader_parameter("grain",preload("res://materials/hill_grain.png"))
		mist.set_shader_parameter("extent",Vector2(geo.map_rect.z,geo.map_rect.w))
		if geo.sight:mist.set_shader_parameter("sight",geo.sight)
		geo.materials["Steamer90"] = mist
		geo.library["Basin90"] = BoxMesh.new()
	var steam := MeshInstance3D.new()
	steam.name = "Steam"
	steam.mesh = geo.library["Basin90"]
	steam.material_override = geo.materials["Steamer90"]
	steam.position = at + Vector3.UP * height*.5
	steam.scale = Vector3(span,height,span)
	steam.visibility_range_end = 30.
	steam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	steam.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	parent.add_child(steam)


static func verandah(estate, number: int) -> void:
	var key := "Mengzhou" + String(SIDES[number])
	if not estate.chart.geo.library.has(key):
		return
	var side: MeshInstance3D = estate._part(key, estate.house)
	side.set_instance_shader_parameter(FINISH, 7.0)
	estate.carvings.append(side)
	if number in [1,3]:
		# 官道在酒肆、客舍北面。另一侧保留朝南的进店目标。
		estate._notice("沽 酒" if number==1 else "客 舍",Vector3(.0,2.557+LINTEL,-3.366),.317,PI)
	if number==2:
		_steam(estate.chart.geo,side,Vector3(-2.218,1.272,2.695),1.184,1.072)
		_steam(estate.chart.geo,side,Vector3(2.931,1.114,.707),1.042,1.075)
		_steam(estate.chart.geo,side,Vector3(2.931,1.245,-.112),1.121,1.283)


# 沿途三碗。四家店保留案桌、碗、酒注与谷箩，只有碗内的三份酒受已饮标志控制。
# 靠街的一侧先给门洞和台阶留足进店宽度。按渲染地面摆平桌腿，碗口保持水平。
const TABLES:=[
	Vector3(-1.497,2.464,-.026), Vector3(1.11,.933,-2.637),
	Vector3(1.436,2.391,.05), Vector3(-.706,.617,-2.646)
]


static func _table(estate,index:int)->MeshInstance3D:
	var field:Ground=estate.chart.field
	var layout:Vector3=TABLES[index]
	if index%2==1:
		# 酒肆和客舍的北面已经有分酒台和账桌，托盘直接落在原桌面。
		var house:MeshInstance3D=estate.house
		var on_top:=layout-Vector3.UP*.75774
		return estate._part("MengzhouTrivet",estate,house.transform*on_top,house.scale,PI)
	var center:=Vector2(estate.position.x+layout.x,estate.position.z+layout.y)
	var height:=field.sample(field.bed,center)
	var frame:=Basis(Vector3.UP,layout.z)
	for dx:float in [-.446,.446]:
		for dz:float in [-.199,.199]:
			var leg:=frame*Vector3(dx,.0,dz)
			height=minf(height,field.sample(field.bed,center+Vector2(leg.x,leg.z))+.024)
	var bowl:=frame*Vector3(.153,.0,.156)
	height=minf(height,field.sample(field.bed,center+Vector2(bowl.x,bowl.z))+.003)
	return estate._part("MengzhouSampler" if index==0 else "MengzhouSidecar",estate,
			Vector3(layout.x,height-estate.position.y,layout.y),Vector3.ONE,layout.z)


static func serve(estate,index:int)->MeshInstance3D:
	var table:=_table(estate,index)
	var drinks:MeshInstance3D=estate._part("MengzhouAles",table)
	table.set_instance_shader_parameter(FINISH,7.)
	drinks.material_override=estate.chart.geo.materials.Ale90
	return drinks


static func booth(market, c: Vector2i, p: Vector3, angle: float, id: String) -> bool:
	if id == "inn" and c.x > 40:
		id = "tea"
	if not BUSINESS.has(id):
		return false
	var record: Array = BUSINESS[id]
	var key := "Mengzhou" + String(record[0])
	if not market.geo.library.has(key):
		return false
	var shop: MeshInstance3D = market._part(key, p, angle + float(record[2]), Vector3.ONE, true)
	shop.set_instance_shader_parameter(FINISH, 7.0)
	if id=="inn":
		_steam(market.geo,shop,Vector3(-.671,1.232,.12),1.014,1.039)
		_steam(market.geo,shop,Vector3(-.078,.97,.349),.81,.756)
	elif id=="tea":
		_steam(market.geo,shop,Vector3(-.881,1.256,.086),.392,.543)
		_steam(market.geo,shop,Vector3(.875,1.101,.037),.81,1.014)
	market._inscribe(shop, String(record[1]), Vector3(0.,2.351,1.262), .255)
	market._lamp(shop, Vector3(.91,1.941,1.127), 1.935)
	market.land.shadow(Vector2(p.x, p.z), 2.032, .395)
	market._reserve(c)
	var seats: Array = market.land.get_meta("booths90",[])
	seats.append(Vector3(p.x,shop.rotation.y,p.z))
	market.land.set_meta("booths90",seats)
	var staff: Array = VENDORS[id]
	var at: Vector3 = shop.transform * Vector3(staff[0],.0,staff[1])
	at.y = market.land.ground(Vector2(at.x,at.z))
	var basis := Basis(Vector3.UP, shop.rotation.y + float(staff[3])).scaled(Vector3.ONE * float(staff[2]))
	market.street_groups.append(["stall_keeper",Transform3D(basis,at),int(staff[4])])
	return true


# 每两米为一格。以下节点以四家酒望及铺面实际位置为起点。
# 交手区和人行道保持通畅，树丛安排在视觉纵深处，枝下给角色留空。
const YARDS := [Vector2(33,31), Vector2(51,45), Vector2(69,29), Vector2(87,43)]
const GROVES := [
	[18.3,30.1,1.06],[22.2,29.7,.76],[22.9,32.2,.59],[28.2,27.3,.81],
	[35.8,25.2,1.15],[38.9,27.6,.81],[40.63,29.56,.64],[42.3,26.4,.86],
	[44.6,26.5,.68],[51.4,31.7,.71],[53.8,30.3,.61],[49.2,29.4,.98],
	[61.3,26.6,.91],[62.9,27.7,.81],[69.4,23.8,1.19],[73.7,27.1,.88],
	[76.3,29.1,.66],[79.5,26.8,.96],[86.3,29.,.96],[88.6,27.2,.77],
	[15.74,46.81,.71],[19.31,49.6,.97],[26.23,46.31,.707],[28.05,48.63,.917],
	[29.61,45.6,.535],[33.9,49.8,.77],[41.95,46.3,.717],[43.9,48.5,.65],
	[46.1,50.1,.981],[53.7,50.5,1.01],[55.3,50.8,.697],[59.88,46.4,.773],
	[63.6,44.1,.521],[66.3,46.1,.715],[68.2,48.8,.981],[79.25,45.7,.682],
	[81.07,47.61,.927],[82.45,51.46,.869],[91.94,49.55,.882],[94.21,48.9,.689],
]


# 场地外网格的间距逐带拉长。取地形实际采用的对角线（非双线性），
# 车轮和撑脚共享同一接地约束。只在本关建图时求一次。
static func _east_bank(land, p: Vector3) -> float:
	var lane := floori(p.z)
	var t := p.z - lane
	var strip := 0
	var left: Vector3 = land.apron(3,lane,0)
	var right: Vector3 = land.apron(3,lane,1)
	while right.x < p.x and strip < 4:
		left=right
		strip+=1
		right=land.apron(3,lane,strip+1)
	var a := inverse_lerp(left.x,right.x,p.x)
	var below: Vector3 = land.apron(3,lane+1,strip)
	if a+t<=1.:
		return left.y*(1.-a-t)+a*right.y+below.y*t
	var last: Vector3 = land.apron(3,lane+1,strip+1)
	return right.y*(1.-t)+below.y*(1.-a)+last.y*(a+t-1.)


static func _wagon(geo,land) -> void:
	var pose := Transform3D(Basis(Vector3.UP,-1.428),Vector3(121.36,.0,39.63))
	const FEET := [Vector3(.264,-.0035,.82),Vector3(.264,-.0035,-.828),Vector3(-.821,-.043,.438),Vector3(-.821,-.043,-.438)]
	for i in 5:
		var delta := Vector4.ZERO
		for j in 4:
			var p: Vector3 = pose*FEET[j]
			delta[j]=_east_bank(land,p)-p.y
		var pitch := (delta.x+delta.y-delta.z-delta.w)/2.17
		var roll := (delta.y-delta.x)/1.648
		pose.origin.y+=(delta.x+delta.y)*.5-.264*pitch-.004*roll
		pose.basis=pose.basis*Basis(Vector3.BACK,pitch)*Basis(Vector3.RIGHT,roll)
	pose.origin.y-=.008
	var cart := MeshInstance3D.new()
	cart.mesh=geo.library["MengzhouPotCart"]
	cart.name=&"JarCart"
	cart.material_override=geo.architecture
	cart.transform=pose
	cart.set_instance_shader_parameter(FINISH,7.)
	geo.add_child(cart)


# 官道以东留出一道近墙和两层屋脊。取场地外缘本身的顶点，
# 无可见范围开关，不占战场格、不参与英雄的镜头切顶与战争迷雾。
static func _quarter(market) -> void:
	var geo = market.geo
	var land = market.land
	if not geo.library.has("MengzhouGatehouse"): return
	var tower_strip := 8 if land.outer else 5
	var house_strip := 6 if land.outer else 4
	var line := PI * -0.5
	# 院墙地脚跨过略有高差的接缝，檐口按前后坡度错落。
	for i in 9:
		var lane := 21+4*i
		var foot: Vector3 = land.apron(3,lane,3)
		foot.y -= .138
		var kind := String(["Masonry","LatticeWall","Gatehouse","LogWall","LatticeWall","Masonry","LogWall","Gatehouse","Masonry"][i])
		if kind=="Gatehouse": foot.y+=.105
		geo.place("Mengzhou"+kind,foot,1.,line,Vector3(1.002,.941 if i<2 else 1.,1.))
	for spec: Array in [
			["Pavilion",22,.971,.17,0],["TeaGarden",30,.871,-.069,1],
			["Pavilion",37,1.022,.094,0],["Pavilion",53,1.042,.027,1],
			["TeaGarden",60,.961,-.244,2]]:
		var anchor: Vector3 = land.apron(3,int(spec[1]),house_strip+int(spec[4]))
		geo.place("Mengzhou"+String(spec[0]),anchor-Vector3.UP*.19,spec[2],line+float(spec[3]))
	var spire: Vector3 = land.apron(3,45,tower_strip)
	geo.place("MengzhouDistantStupa",spire-Vector3.UP*.136,.952,line+PI/8.)
	# 间植松竹与柳树。树脚与外缘坡用同一高程，转过屋角仍看得到。
	for spec: Array in [
			["Willow",15,3,1.327],["Bamboo",18,2,.943],["Bamboo",20,1,.619],
			["MapleInk",25,1,1.116],["Bamboo",26,1,.569],["Bamboo",33,1,.487],["Bamboo",35,1,.606],
			["PineInk",40,5,1.32],["Bamboo",43,1,.754],["WillowInk",46,1,.817],
			["Bamboo",52,1,.685],["Bamboo",56,1,.771],["MapleInk",57,4,1.268],
			["Pine",64,4,1.49]]:
		var p: Vector3 = land.apron(3,spec[1],spec[2])
		geo.place(spec[0],p-Vector3.UP*.118,spec[3],float(spec[1])*1.689)
	geo.set_meta(&"market_tower90",spire)
	_wagon(geo,land)


static func plant(market) -> void:
	_quarter(market)
	var land = market.land
	var geo = market.geo
	var occupied := PackedVector2Array()
	for row: Array in geo.batches.values():
		if not String(row[0]) in ["Maple","MapleInk","Pine","PineInk","Bamboo","Willow","WillowInk"]:
			continue
		for tree: Transform3D in row[1]:
			occupied.append(Vector2(tree.origin.x, tree.origin.z))
	var rng := RandomNumberGenerator.new()
	rng.seed = land.salt + 901108
	for i in GROVES.size():
		var sample: Array = GROVES[i]
		var p := Vector2(sample[0], sample[1])
		var k := float(sample[2])
		var spare := true
		for trunk in occupied:
			if p.distance_squared_to(trunk) < 2.92:
				spare = false
				break
		if not spare:
			continue
		# 避开摊面和门廊，但允许树荫越过路边。每处保存固定树种。
		var kinds := ["Maple", "Bamboo", "Bamboo", "Pine", "MapleInk", "Bamboo", "Willow", "PineInk"]
		var tree := String(kinds[i % kinds.size()])
		var slope: Vector3 = land.normal_at(p)
		geo.place(tree, land.position(p)-Vector3.UP*(.075+.21*(1.-slope.y)), k, rng.randf()*TAU)
		land.shadow(p, 2.1*k, .319)
		occupied.append(p)
		if i % 3 == 0:
			for j in range(3):
				var q := p + Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(.43,1.355)
				var radius := rng.randf_range(.112,.413)
				geo.place("Stone",land.position(q)-Vector3.UP*(.12*radius),radius,rng.randf()*TAU)
				land.shadow(q, radius+.391,.143)
	_pasture(market)
	for p: Vector2 in YARDS:
		land.shadow(p,3.62,.45)
		land.shadow(p+Vector2(0.,1.97),1.32,.19)


# 低草沿官道逐渐压矮。围绕各摊和庭院留出可走的小径，林木间的长草才长出穗。
# 接入已有的分块批次，展开叶片和根部跟随地形都由 meadow77 处理。
static func _pasture(market) -> void:
	var land = market.land
	var anchors: Array = land.get_meta("booths90",[])
	var occupied := {}
	var rng := RandomNumberGenerator.new()
	rng.seed = land.salt + 902631
	var mobile := DesktopHost.mobile
	# 庭草原来只由驻守战登记。战役也只取已载入的一对远近网格。
	var orchard: bool = market.geo.canopy.meadow.edges.has("Orchard")
	if orchard:
		market.geo.library["Orchard"]=market.geo.canopy.meadow.edges["Orchard"]
	var roots := 0
	for edge: float in [-1., 1.]:
		for j in 112:
			var x := 14.63 + j*.703 + rng.randf_range(-.224,.224)
			var current := .882*cos(.253*x+edge*.57)+.326*sin(x*.893+edge)
			var bearing := Vector2.RIGHT.rotated(.315*sin(x*.695+edge))
			var center := Vector2(x,39.+edge*(4.816+current*.87+rng.randfn(.0,.386)))
			var patch := clampf(.69+.32*sin(x*.471+3.89*edge)+.328*cos(x*.173)+.18*current,.0,1.)
			if rng.randf()>.45+patch*.79:continue
			var k := rng.randi_range(6,13) if not mobile else rng.randi_range(3,7)
			for n in k:
				var p := center + bearing*rng.randfn(0.,.823)+bearing.orthogonal()*(edge*rng.randfn(.472,.674))
				if n%3==0:p.y+=edge*rng.randf_range(.383,3.415)
				if p.x<10. or p.x>93.:continue
				if land.at_m(p) not in [Ground.T.GRASS,Ground.T.DRYHILL,Ground.T.PLAIN,Ground.T.FOREST]:continue
				var verge: float = land.sample(land.tracks,p)
				if verge<.093:continue
				var tile := Vector2i((p*3.12).floor())
				if occupied.has(tile):continue
				var able := true
				for court: Vector2 in YARDS:
					var d := (p-court).abs()
					if d.x<3.06 and d.y<2.94 or d.x<1.529 and d.y<7.7:
						able=false
						break
					if court.y>40. and absf(p.y-court.y)<5.51:
						var xx := p.x-court.x
						if absf(xx-(-3.12 if court.x<60. else 3.12))<.841:able=false
				if not able:continue
				for at: Vector3 in anchors:
					var facing := Vector2(sin(at.y),cos(at.y))
					var local := p-Vector2(at.x,at.z)
					if absf(local.dot(facing.orthogonal()))<1.831 and absf(local.dot(facing)-.427)<1.673:
						able=false
						break
				if not able:continue
				var scale_by := rng.randf_range(.727,1.513)*(.822+.41*patch)
				var growth := (.55+.834*smoothstep(-.1,1.342,verge))*(.873+.367*patch)
				var feet: Vector3 = land.position(p)
				var yaw := rng.randf()*TAU
				var stretch := Vector3(scale_by*1.152,scale_by*growth,scale_by*.932)
				if mobile:
					stretch=Vector3.ONE*minf(stretch.y,scale_by)
					feet.y-=.023
				market.geo.place("Orchard" if orchard and n%3==1 else "Grass",feet,1.,yaw,stretch)
				if n==1 and verge>1.1:
					land.shadow(p,1.198*scale_by,.144)
				occupied[tile]=true
				roots+=1
	# 东市尽头，草丛沿院墙的背阴处分布。大车附近和两处门道留出脚印。
	for j in 71:
		var z := 17.422+.558*j
		var k := rng.randi_range(6,14) if not mobile else rng.randi_range(3,6)
		var depth := .872+.688*sin(z*.631)+.441*cos(z*1.43)
		for n in k:
			var p := Vector2(119.872-absf(rng.randfn(depth,.931)),z+rng.randfn(0,.656))
			var distance := minf(minf(absf(p.y-29.),absf(p.y-49.)),absf(p.y-39.63))
			var cover := smoothstep(114.6,119.73,p.x)*smoothstep(.619,2.165,distance)
			if cover < .043 or rng.randf()>.67+cover:continue
			var tile := Vector2i((p*3.224).floor())
			if occupied.has(tile):continue
			var kx := rng.randf_range(.741,1.334)*(1.+.469*cover)
			var ky := rng.randf_range(.754,1.16)*(.522+1.042*cover)
			var size := Vector3(kx,ky,kx)
			if mobile:size=Vector3.ONE*minf(kx,ky)
			market.geo.place("Orchard" if orchard and n%4==0 else "Grass",land.position(p)-Vector3.UP*.015,1.,rng.randf()*TAU,size)
			if n==1:land.shadow(p,1.654,.199)
			occupied[tile]=true
			roots+=1
	land.set_meta("meadow90",roots)


# 只在上传前编辑本幕着色器的副本，不改模拟、寻路、战争迷雾与地形碰撞。
# R 压实土，G 被踩亮的铺石。四分之一米一个样本，和场景中磨损的实际尺寸一致。
const DENSITY := 4.


static func _trail(mask: Image, a: Vector2, b: Vector2, radius: float, dust: float, stone: float) -> void:
	var edge := Vector2.ONE * (radius + .31)
	var lo := Vector2i(((a.min(b)-edge)*DENSITY).floor()).max(Vector2i.ZERO)
	var hi := Vector2i(((a.max(b)+edge)*DENSITY).ceil()).min(mask.get_size())
	var path := b-a
	var length_sq := maxf(.0001, path.length_squared())
	for y in range(lo.y,hi.y):
		for x in range(lo.x,hi.x):
			var p := (Vector2(x,y)+Vector2(.5,.5))/DENSITY
			var t := clampf(path.dot(p-a)/length_sq,.0,1.)
			var dist := p.distance_to(a+t*path)
			var grit := .112*sin(p.x*4.291+p.y*1.679)+.143*sin(p.y*3.07-p.x*.821)
			var amount := 1.0-smoothstep(radius*.34, radius+.083, dist+grit)
			if amount <= .0:
				continue
			var c := mask.get_pixel(x,y)
			c.r = maxf(c.r, amount*dust)
			c.g = maxf(c.g, amount*stone)
			mask.set_pixel(x,y,c)


static func streets(land, image: Image) -> void:
	image.resize(roundi(land.extent.x*DENSITY), roundi(land.extent.y*DENSITY), Image.INTERPOLATE_BILINEAR)
	for i in YARDS.size():
		var p: Vector2 = YARDS[i]
		_trail(image,p-Vector2(1.9,0.),p+Vector2(1.9,0.),3.01,1.,.197)
		_trail(image,p+Vector2(-2.1,1.4),p+Vector2(1.95,1.4),1.859,1.,.911)
		_trail(image,p+Vector2(.0,1.9),p+Vector2(.0,3.5),1.323,1.,.67)
		if p.y < 39.:
			_trail(image,p+Vector2(.0,2.9),Vector2(p.x-.825,37.45),1.77,1.,.192)
		else:
			var offset := -1. if i==1 else 1.
			var side := p+Vector2(offset*3.12,.782)
			_trail(image,p+Vector2(.0,2.864),side+Vector2(0,1.7),1.412,.975,.287)
			_trail(image,side+Vector2(0,1.7),Vector2(side.x+.517,40.141),1.673,1.,.073)
	var anchors: Array = land.get_meta("booths90",[])
	for booth: Vector3 in anchors:
		var p := Vector2(booth.x,booth.z)
		var front := Vector2(sin(booth.y),cos(booth.y))
		var across := front.orthogonal()
		_trail(image,p-1.26*across,p+1.26*across,1.84,1.,.113)
		_trail(image,p+front*.842-1.1*across,p+front*.842+1.1*across,1.524,1.,.55)
		_trail(image,p+front*.79,Vector2(p.x+front.x*3.31,clampf(p.y,37.2,40.76)),1.21,.932,.331)
