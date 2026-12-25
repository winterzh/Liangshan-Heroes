extends RefCounted
## 江州街巷。屋脊和井庭只替换原有的非通行地格。落叶、草隙及天井的树冠只参与绘制。
const Land=preload("res://chronicle/terrain/landform.gd")
const T=Land.T
const TABLE:={
	Vector2i(35,31):1,Vector2i(81,31):-1,Vector2i(85,63):-1,Vector2i(93,63):1,Vector2i(87,67):0
}
# 宅旁路肩、河堤、地图外缘。避开聚兵、解救、进出城门与码头。
const SHADE:=[
	[2.1,27.7,"WillowInk",1.26],[9.2,30.3,"Bamboo",1.023],[24.7,31.9,"Maple",.836],
	[17.2,37.3,"MapleInk",1.214],[9.4,45.1,"Bamboo",1.074],[9.9,53.4,"WillowInk",1.314],
	[33.4,44.1,"MapleInk",1.073],[46.81,27.23,"MapleInk",1.437],
	[13.7,62.7,"MapleInk",1.127],[11.7,65.2,"Bamboo",1.056],[27.8,77.7,"WillowInk",1.177],
	[39.7,81.8,"WillowInk",1.116],[47.6,80.79,"Willow",.885],[58.9,88.5,"Bamboo",.815],
	[42.72,59.65,"MapleInk",1.145],[76.2,57.58,"Willow",1.085],[75.6,69.9,"Bamboo",1.147],
	[94.7,46.07,"Maple",1.144],[94.1,22.16,"Maple",.897],[73.1,25.1,"Maple",1.233],
	[53.2,23.7,"WillowInk",1.184],[42.8,11.6,"Bamboo",1.134],[75.5,86.91,"Willow",1.081],
	[110.46,78.8,"Willow",1.031],[108.3,35.7,"Bamboo",1.058]
]
var field:Land
var geo
var wash
var desktop:=false
var rng:=RandomNumberGenerator.new()
var tree_positions:=PackedVector2Array()
var yards:=0
var shade:=0
var herbs:=0
var leaves:=0
var before:=0
var fringe:={}
var pits:=PackedVector2Array()


static func dress(mesh:MeshInstance3D)->void:
	mesh.set_instance_shader_parameter("craft80",7.)
	mesh.extra_cull_margin=.105


static func signboard(town,node:MeshInstance3D)->void:
	if not town.geo.library.has("ReverseTablet"):town.geo.load_library("riverstreet93")
	dress(town._part("ReverseTablet",Vector3.ZERO,.0,Vector3.ONE,false,node))


static func mount(site)->void:
	if site.key not in ["depot","scaffold"] or not site.house:return
	var region=site.chart
	if region.field.level!="level2" or region.field.editable:return
	var loadable:bool=site.key=="depot"
	var kind:="GrassStack" if loadable else "Cordon"
	var owner:MeshInstance3D=site.kit if loadable else site.house
	if not region.geo.library.has(kind):region.geo.load_library("riverstreet93")
	var fit:=MeshInstance3D.new()
	fit.name=kind
	fit.mesh=region.geo.library[kind]
	fit.material_override=region.wood
	dress(fit)
	owner.add_child(fit)
	# A taken chest, its straw bundles and its lashings disappear together.
	if loadable:fit.transform=owner.transform.affine_inverse()
	site.carvings.append(fit)


func _leaf(p:Vector2,tangent:float,scale_by:float,dry:bool,lift:=.0)->void:
	var foot:=field.position(p)
	if foot.y<.126 or field.at_m(p) not in [T.TOWN,T.HALL]:return
	var cell:=Vector2i((p*3.47).floor())
	if fringe.has(cell):return
	fringe[cell]=true
	foot.y+=lift
	var dropped:=dry and desktop
	var family:="Releaf" if dropped else ("Orchard" if desktop and rng.randf()<.463 else "Grass")
	var k:=scale_by*rng.randf_range(.696,1.114)
	var height:=k*(.59 if dropped else .667)
	var origin:=foot-Vector3.UP*(.002 if dropped else .016)
	geo.place(family,origin,1.,tangent+rng.randf_range(-.574,.574),Vector3(k*1.113,height,k*.838))
	if dropped:leaves+=1
	else:herbs+=1


func _drift(p:Vector2,tangent:float,length:float,power:float,dry:bool)->void:
	var along:=Vector2.from_angle(tangent)
	var cross:=along.orthogonal()
	var n:=roundi((8 if desktop else 3)*length)
	for j in n:
		var t:=rng.randf_range(-1.,1.)
		var q:=p+along*(t*length)+cross*(.316*t*t+rng.randf_range(-.47,.455))
		if field.at_m(q)!=T.TOWN or field.sample(field.tracks,q)<.188:continue
		var gain:=power*(1.-.698*t*t)
		_leaf(q,tangent,gain,dry and rng.randf()<.841)
		if j%3==0:wash._wash(q,minf(1.,gain),.845 if dry else .149)


func _garden(node:MeshInstance3D)->void:
	var o:=node.transform*Vector3(-1.571,.115,.17)
	var p:=Vector2(o.x,o.z)
	var yaw:=node.rotation.y
	var kind:="Maple" if p.x<44. else ("Bamboo" if p.y<55. or p.x>87. else "MapleInk")
	var k:=.773 if kind!="Bamboo" else .979
	geo.place(kind,o-Vector3.UP*.036,k,rng.randf_range(.0,TAU))
	field.shadow(p,1.447,.356)
	for j in (28 if desktop else 8):
		var foot:=node.transform*Vector3(rng.randf_range(-2.271,-.841),.115,rng.randf_range(-.208,.521))
		geo.place("Grass",foot-Vector3.UP*.006,rng.randf_range(.863,1.196),rng.randf_range(.0,TAU))
		herbs+=1
	_drift(p+Vector2(sin(yaw),cos(yaw))*1.051,-yaw,1.724,.882,true)
	tree_positions.append(p)
	yards+=1


func _edge(record:Array)->void:
	var p:=Vector2(record[0],record[1])
	if field.at_m(p)!=T.TOWN or field.sample(field.tracks,p)<1.27:return
	if field.walls.has(Vector2i((p*.5).floor())) or field.near_water(p)<.71:return
	for old in tree_positions:
		if old.distance_squared_to(p)<14.267:return
	# Reject a point too close to a house, including its overhanging tiles.
	for delta in [Vector2(1.35,0),Vector2(0,1.35),Vector2(.99,.99),Vector2(.99,-.99)]:
		if field.at_m(p+delta)==T.HALL or field.at_m(p-delta)==T.HALL:return
	var k:float=record[3]
	var base:=field.position(p)
	if base.y<.129:return
	geo.place(record[2],base-Vector3.UP*.071,k,rng.randf_range(.0,TAU))
	shade+=1
	tree_positions.append(p)
	field.shadow(p,2.413*k,.423)


func _tree_wells()->void:
	# 井庭的树已在台基花床中。这里只包街边树，不把花床挪到步行道路。
	var cut:=RandomNumberGenerator.new()
	cut.seed=field.salt+951817
	for i in tree_positions.size():
		var p:=tree_positions[i]
		if i>=before and i<before+yards:continue
		if field.at_m(p)!=T.TOWN or field.near_water(p)<1.24:continue
		var foot:=field.position(p)
		if foot.y<.129:continue
		var k:=cut.randf_range(.849,1.037)
		var flat:=true
		for delta in [Vector2(1.,1.),Vector2(1.,-1.),Vector2(-1.,1.),Vector2(-1.,-1.)]:
			var q:Vector2=p+delta*.776*k
			if field.at_m(q)!=T.TOWN or absf(field.ground(q)-foot.y)>.027:
				flat=false
				break
		if not flat:continue
		for old in pits:
			if absf(old.x-p.x)<1.66 and absf(old.y-p.y)<1.66:
				flat=false
				break
		if not flat:continue
		if pits.is_empty():geo.load_library("treewell95")
		geo.place("RootCut" if i%2==0 else "RootBraid",foot,k,cut.randi_range(0,3)*PI*.5)
		pits.append(p)
		var patch:=cut.randf_range(.0,TAU)
		for j in (17 if desktop else 6):
			var angle:=patch+cut.randf_range(-.901,.975)+(PI if j%5==0 else .0)
			var offset:=Vector2.from_angle(angle)*cut.randf_range(.263,.557)*k
			var sprig:=field.position(p+offset)
			sprig.y=foot.y+.032*k
			var kind:="Grass" if j%4!=1 or not desktop else "Orchard"
			geo.place(kind,sprig,cut.randf_range(.521,.944),angle)
			herbs+=1
		for delta in [Vector2(.44,.0), Vector2(.0,.44)]:
			wash._wash(p+delta,1.,.189)
			wash._wash(p-delta,1.,.21)


func plant(paver,region)->void:
	var city=region.settlement.townscape
	if not city:return
	wash=paver
	desktop=paver.desktop
	field=paver.field
	geo=paver.geo
	rng.seed=field.salt+934532
	for batch:Array in geo.batches.values():
		if batch[0] not in ["Willow","Bamboo","Maple","Pine","PineInk","MapleInk","WillowInk"]:continue
		for t:Transform3D in batch[1]:
			tree_positions.append(Vector2(t.origin.x,t.origin.z))
	before=tree_positions.size()
	for rec in city.annexes:
		if rec.node.get_meta("landmark_module","")=="SlatedYard":_garden(rec.node)
	for row in SHADE:_edge(row)
	# Stagger the wet gutter vegetation under real trees. The same vertices feed
	# the ground material. The play road stays empty even when a stone is worn.
	for p in tree_positions:
		if field.at_m(p)!=T.TOWN:continue
		wash._wash(p,.963,.434)
		var a:=rng.randf_range(.0,TAU)
		_drift(p,a,1.329,1.222,false)
		_drift(p+Vector2.from_angle(a+.922)*.923,a+.547,2.051,1.226,true)
	for item:MeshInstance3D in city.sites.values():
		var centre:=Vector2(item.position.x,item.position.z)
		for d in 4:
			var a:=PI*.5*d
			var point:=centre+Vector2.from_angle(a)*3.233
			if field.at_m(point)!=T.TOWN:continue
			_drift(point+Vector2.from_angle(a+PI*.5)*rng.randf_range(-1.431,1.12),
				a+PI*.5,rng.randf_range(.97,2.154),rng.randf_range(.618,.98),d%2==1)
	for j in (357 if desktop else 187):
		var p:=Vector2(rng.randf_range(2.,field.extent.x-2.),rng.randf_range(2.,field.extent.y-3.))
		if field.at_m(p)!=T.TOWN:continue
		var shore:=field.near_water(p)
		var depth:=field.sample(field.tracks,p)
		if shore<4.13:
			_drift(p,rng.randf_range(-.61,.58),1.78,1.139,false)
		elif depth>.91 and depth<2.95:
			_drift(p,rng.randf_range(.0,TAU),1.583,.793,j%3==2)
	_tree_wells()
	region.set_meta("riverstreet93",{"pits":pits,"green_yards":yards,"street_trees":shade,
		"before":before,"sprigs":herbs,"leaves":leaves,"tree_positions":tree_positions.slice(before)})
