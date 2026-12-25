extends RefCounted
const Land=preload("res://chronicle/terrain/landform.gd")
const T=Land.T
const Groundcover=preload("res://chronicle/terrain/understory.gd")
const Landscape=preload("res://scripts/landscape.gd")
var field:Land
var geo:Landscape
var rng:=RandomNumberGenerator.new()
var clear:Dictionary
var trunks:Dictionary={}
var dense:=false
var dusty:=false
var town:=false

func _s(lo:float,hi:float) -> float:
	return rng.randf_range(lo,hi)

func _tuft(name:String,p:Vector2,k:float,lift:float) -> void:
	geo.place(name,field.position(p)+Vector3.UP*lift,k,_s(0.,TAU))

func _near_road(p:Vector2) -> bool:
	return field.sample(field.tracks,p)<1.41

func _tree(c:Vector2i,p:Vector2,t:int) -> void:
	if field.defense and c.x>=6 and c.x<=30 and c.y>=21 and c.y<=43:
		# Only harvestable actor trees grow in the buildable courtyard.
		return
	if clear.has(c) or _near_road(p):
		return
	var coast:=field.near_water(p)
	var high:=t==T.CLIFF
	var natural:=t==T.FOREST or high
	var wet:=coast<5.3 or t==T.MARSH
	var weight:=.0
	if natural:
		weight=.62 if dense else (.192 if dusty else .428)
		if high:
			weight=.292 if dense else (.046 if dusty else .151)
	elif wet and t!=T.REEDS:
		weight=.083
	elif t==T.GRASS:
		weight=.032 if dense else (.009 if dusty else .013)
		if field.fort:
			weight=.006 if c.x in range(6,31) and c.y in range(21,44) else .096
	elif t==T.TOWN and town:
		weight=.008 if field.level!="level7" else .025
	elif t==T.DRYHILL and dusty:
		weight=.0036
	if weight==.0 or rng.randf()>weight:
		return
	# A broad break in the southern wood keeps the escort path visible.
	if dense and c.y>=23 and c.y<=30 and c.x<=24:
		if absf(p.y-(48.+8.*sin(p.x*.078)))<4.07 or rng.randf()<.69:
			return
	if dense and (absf(p.y-41.)<5.96 or (p.x>61. and p.x<83. and absf(p.y-28.)<4.65)):
		return
	if field.level=="level7" and (absf(p.y-39.)<6.4 or c.x>43 and absf(p.y-39.)<10.):
		return
	if town and not natural and not wet and field.sample(field.tracks,p)<4.6:
		return
	var normal:=field.normal_at(p)
	if normal.y<.647 or field.ground(p)<.105:
		return
	for d in [Vector2i.LEFT,Vector2i.UP,Vector2i(-1,-1),Vector2i(1,-1)]:
		var key:=c+Vector2i(d)
		if trunks.has(key) and p.distance_squared_to(trunks[key])<3.13:
			return
	trunks[c]=p
	var pick:=rng.randf()
	var species:="Pine"
	if wet or town and not natural:
		species="Willow" if pick<.61 else ("Bamboo" if pick<.91 else "Maple")
	elif dusty:
		species="Pine" if pick<.92 else "Bamboo"
	elif dense:
		species="Pine" if pick<.729 else ("Bamboo" if pick<.94 else "Maple")
	elif field.level=="level3":
		species="Bamboo" if pick<.204 else ("Maple" if pick<.31 else "Pine")
	else:
		species="Maple" if pick<.193 else ("Bamboo" if pick<.392 else "Pine")
	var k:=_s(.787,1.419) if natural else _s(.699,.981)
	if dense:
		k*=1.169
	var detail:=.041 if dense else (.109 if wet or not natural else .023)
	if species!="Bamboo" and not high and rng.randf()<detail:
		species+="Ink"
		k*=.912
	_tuft(species,p,k,-.063-.295*(1.-normal.y))
	# The fort registers removable trees in a refreshable contact atlas.
	if not field.defense:field.shadow(p,1.714*k,.256)
	if natural and rng.randf()<.37:
		var foot:=p+Vector2(_s(-.62,.62),_s(-.62,.62))
		_tuft("Stone",foot,_s(.33,.88),-.113)

func _wetland(p:Vector2,t:int,crowded:bool) -> void:
	if crowded:
		return
	if t==T.WATER:
		var depth:=field.near_water(p)
		if depth< -2.45:
			return
		if rng.randf()<.218:
			var spread:=_s(.61,1.21)
			var angle:=_s(0.,TAU)
			if not field.defense or field.ground(p)<-.116:
				geo.place("Lotus",Vector3(p.x,.006,p.y),spread,angle)
		return
	var coverage:=2 if t==T.REEDS else (1 if rng.randf()<.66 else 0)
	if field.level=="level4" and t==T.REEDS:
		coverage=1
	var dry:=dusty or dense
	for i in coverage:
		var delta:=Vector2(_s(-.319,.319),_s(-.329,.329))
		var q:=p+delta
		var k:=_s(.522,.94) if t==T.REEDS else _s(.39,.693)
		if dry:
			k*=.773
		_tuft("Reeds",q,k,-.055)
	if rng.randf()<.116:
		_tuft("Stone",p,_s(.368,.971),-.091)

func _cliffs(p:Vector2) -> void:
	if field.level=="level3":
		return
	if rng.randf()<.249:
		var k:=_s(.93,2.632)
		var q:=field.position(p)-Vector3.UP*.56*k
		geo.place("Crag",q,k,_s(.0,TAU),Vector3(1.,_s(1.06,1.64),.87))
	if rng.randf()<.452:
		_tuft("Stone",p,_s(.612,1.436),-.217)

func _fields(p:Vector2) -> void:
	if _near_road(p):
		return
	# Natural breaks leave the edges of cultivation clear.
	if field.noise.get_noise_2dv(p*1.66)<-.14:
		return
	var normal:=Vector2(.477,.879)
	var along:=p.dot(normal)
	var aisle:=(roundf(along*8.411/TAU)+.75)*TAU/8.411
	var q:=p+normal*(aisle-along-.375)
	if field.at_m(q)==T.FIELD:
		geo.place("Millet",field.position(q)-Vector3.UP*.031,_s(.77,1.16),.497)

func _riparian() -> void:
	# Follow the newly rounded zero contour. Clumps vary along the actual
	# shoreline and can root in shallow water, including the road shoulders.
	# The central entrance, dock boards and boat fairway remain open.
	rng.seed=field.salt+942385
	for z in range(1,field.size.y-1):
		for x in range(1,field.size.x-1):
			var i:=z*field.size.x+x
			if absf(field.coast[i])>1.457:continue
			var p:=Vector2(x,z)
			if field.at_m(p)==T.DOCK or (absf(p.x-37.)<5.846 and p.y>91. and p.y<102.7):continue
			if p.x<63.4 and p.y>=40. and p.y<=89.8:continue
			if p.distance_squared_to(Vector2(77.214,60.294))<2.168:continue
			var grade:=field.noise.get_noise_2dv(p*.877+Vector2(-131.,34.))
			var granite:=field.noise.get_noise_2dv(p*.563+Vector2(83.,61.))
			var open_road:=field.sample(field.tracks,p)<.633
			var apron:=p.x<79.2 and p.x>65. and absf(p.y-65.)<3.847
			var bearing:=field.course[i].x
			var trodden:=apron or (open_road and bearing<1.636)
			var chance:=.413+.396*grade+.118*granite
			var clump:=rng.randf()<chance*(.096 if trodden else 1.)
			var stone:=rng.randf()<.169+.186*granite
			if not clump and not stone:continue
			if trodden and bearing<1.113:continue
			var count:=rng.randi_range(2,5)
			for j in count:
				var q:=p+Vector2(_s(-.672,.672),_s(-.541,.541))
				var v:=field.position(q)
				if v.y<-.184 or v.y>.419 or field.at_m(q)==T.DOCK:continue
				var k:=_s(.647,1.249)
				if stone and (not clump or j<2):
					var scale_by:=k*(.531 if j==0 and granite>.28 and not trodden else _s(.115,.362))
					geo.place("Stone",v-Vector3.UP*.177*scale_by,scale_by,_s(.0,TAU),Vector3(1.131,_s(.581,.879),.961))
					continue
				if not clump:continue
				var tall:=not trodden and grade>-.238 and v.y<.173 and j<3
				if open_road:k*=.696
				if trodden:k*=.563
				if tall:
					_tuft("Bulrush",q,k,-.022)
				elif v.y>-.053:
					_tuft("Sedge",q,k*1.573,-.018)

func _fringe() -> void:
	if field.outer:
		field.outer.dress(field,geo)
		return
	# Darker bands frame the battlefield. All of them are beyond the playable grid.
	for side in 4:
		var span:=field.size.x if side%2==0 else field.size.y
		for strip in [3,5,7,9]:
			for lane in range(1,span-1,3):
				var point:=field.apron(side,lane+rng.randi_range(-1,1),strip)
				if field.level=="level7" and not field.editable and side==3 and lane>13 and lane<67 and strip<9:
					continue
				if point.y<.129:
					continue
				var p:=Vector2(point.x,point.z)
				var shade:=field.noise.get_noise_2dv(p*.518)
				var q:=rng.randf()
				if point.y<.513 and q<.76:
					geo.place("Reeds",point-Vector3.UP*.049,_s(.68,1.338),_s(.0,TAU))
				elif q<.367+.416*shade+(.173 if dense or town else .0):
					var k:=_s(.673,1.441)
					var tree:="Pine" if rng.randf()<.72 else ("Maple" if not dusty else "Bamboo")
					if dusty and strip<5:
						continue
					if town and strip==3 and field.level in ["level2","level8"] and lane%15==1 and point.y>.682:
						geo.place("House",point-Vector3.UP*.142,.723,PI*.5*side)
					else:
						geo.place(tree,point-Vector3.UP*.129,k,_s(.0,TAU))
				elif q>.83:
					var k:=_s(.793,2.753)
					geo.place("Crag",point-Vector3.UP*k*.364,k,_s(.0,TAU),Vector3(.942,_s(.742,1.433),1.09))

func plant(land:Land,library:Landscape,keep_clear:Dictionary) -> void:
	field=land
	geo=library
	rng.seed=field.salt+8525
	clear=keep_clear
	if field.defense:
		for name:String in Groundcover.LAYERS:geo.library[name]=Groundcover.new().tuft(name)
	dense=field.level=="level6"
	dusty=field.level=="level1"
	town=field.theme=="town"
	for y in field.h:
		for x in field.w:
			var c:=Vector2i(x,y)
			var t:=field.terrain(c)
			var p:=field.center(c)+Vector2(_s(-.74,.74),_s(-.74,.74))
			var reserved:=clear.has(c)
			if t==T.WATER:
				_wetland(p,t,reserved)
				continue
			if t in [T.DOCK,T.HALL,T.ROAD,T.PLAZA] or field.walls.has(c):
				continue
			if t in [T.MARSH,T.REEDS,T.SHORE]:
				_wetland(p,t,reserved)
			if t==T.CLIFF:
				_cliffs(p)
			if t==T.FIELD and not reserved:
				_fields(p)
			_tree(c,p,t)
			if t in [T.TOWN,T.FIELD] or field.at_m(p)==T.DOCK:
				continue
			for j in (2 if t in [T.GRASS,T.FOREST,T.PLAIN,T.DRYHILL] else 1):
				var q:=field.center(c)+Vector2(_s(-.987,.987),_s(-.987,.987))
				var m:=field.noise.get_noise_2dv(q*.85)
				if m<-.38 or field.sample(field.tracks,q)<.33:
					continue
				if dusty and rng.randf()<.35:
					continue
				var k:=_s(.358,1.04)*(.822 if reserved else 1.)
				if not field.defense:
					_tuft("Grass",q,k*(1.+.4*m),-.026)
					continue
				if field.ground(q)<.028:continue
				var bank:=field.near_water(q)<2.86 or t in [T.REEDS,T.SHORE,T.MARSH]
				var foliage:="Sedge" if bank else "Orchard"
				var orchard:=x>=6 and x<15 and y>=22 and y<43
				if orchard and j==1 and m>.0:foliage="Releaf"
				var altitude:=.008 if foliage=="Releaf" else -.006
				var size:=k*(1.18+.392*m)
				if bank:size*=.746
				_tuft(foliage,q,size,altitude)
				if m>.033 and not reserved and rng.randf()<.716:
					var drift:=Vector2.from_angle(_s(.0,TAU))*_s(.321,.536)
					var additional:=q+drift
					if field.ground(additional)>.034 and field.sample(field.tracks,additional)>.516:
						_tuft(foliage,additional,size*_s(.527,.844),altitude)
			if not reserved and rng.randf()<(.17 if dusty else .043):
				_tuft("Stone",p,_s(.27,.642),-.084)
	_fringe()
	if field.defense:_riparian()
	elif field.level in ["level1","level6"]:
		preload("res://chronicle/terrain/pathside.gd").new().plant(field,geo,clear)
