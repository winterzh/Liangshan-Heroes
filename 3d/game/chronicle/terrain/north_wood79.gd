extends RefCounted
## Secondary stands in the north cove. A trunk can be removed by a construction
## claim like the original brush. None of these stems creates a resource actor.
const Land=preload("res://chronicle/terrain/landform.gd")
const Grove=preload("res://scripts/landscape.gd")
const Garden=preload("res://chronicle/terrain/rock_garden79.gd")
const TREES:=["Pine","PineInk","Willow","WillowInk","Maple","MapleInk","Bamboo"]
const T=Land.T
var geo:Grove
var field:Land
var taken:Dictionary={}
var seeds:=RandomNumberGenerator.new()
var keep:Dictionary

static func dress(region)->void:
	var forest:=new()
	forest.geo=region.geo
	forest.field=region.field
	forest.keep=region.settlement.keep_clear
	forest.seeds.seed=region.field.salt+9172
	forest._separate()
	if forest.field.level!="skirmish" or not region.settlement.defense.expanded:return
	forest._shore()
	forest._screen()

func _mark(p:Vector2)->void:
	var code:=Vector2i((p*.3333333).floor())
	if not taken.has(code):taken[code]=[]
	taken[code].append(p)

func _room(p:Vector2,distance:float)->bool:
	var code:=Vector2i((p*.3333333).floor())
	for z in range(code.y-1,code.y+2):
		for x in range(code.x-1,code.x+2):
			var key:=Vector2i(x,z)
			if not taken.has(key):continue
			for pos:Vector2 in taken[key]:
				if p.distance_squared_to(pos)<distance*distance:return false
	return true

func _separate()->void:
	# A marsh, a cliff and the incidental pebbles used to roll independently
	# for the same cell sample. Resolve coincident points after the legacy RNG
	# stream ends, preserving both the objects and their plot ownership.
	var used:Dictionary={}
	for batch:Array in geo.batches.values():
		var kind:String=batch[0]
		if kind not in TREES and kind!="Crag":continue
		for i in batch[1].size():
			var tf:Transform3D=batch[1][i]
			var p:=Vector2(tf.origin.x,tf.origin.z)
			if kind!="Crag":
				if used.get(p,"")=="tree" and field.outer and (p.x<0. or p.y<0. or p.x>field.extent.x or p.y>field.extent.y):
					var edge:=p.clamp(Vector2.ZERO,field.extent)
					var offset:=p.distance_to(edge)
					var side:=1 if p.x<0. else (0 if p.y<0. else (3 if p.x>field.extent.x else 2))
					var lane:=roundi(edge.x if side%2==0 else edge.y)
					for j in range(2,field.outer.distances.size()):
						if absf(field.outer.distances[j]-offset)>.01:continue
						var loc:=field.apron(side,lane+2,j)
						if loc.y>.36:
							tf.origin=loc-Vector3.UP*.15
							batch[1][i]=tf
							p=Vector2(loc.x,loc.z)
						break
				used[p]="tree"
				_mark(p)
			elif not used.has(p):used[p]="ridge"
	for batch:Array in geo.batches.values():
		if batch[0]!="Stone":continue
		for i in batch[1].size():
			var tf:Transform3D=batch[1][i]
			var p:=Vector2(tf.origin.x,tf.origin.z)
			if used.has(p) and Rect2(Vector2.ZERO,field.extent).has_point(p):
				var cell:=Vector2i((p*.5).floor())
				var radius:=.34+.45*tf.basis.x.length()
				var delta:=(field.center(cell)-p).angle()+.851
				for j in 12:
					var q:=p+radius*Vector2.from_angle(delta+j*2.39996)
					if Vector2i((q*.5).floor())!=cell or used.has(q) or not _room(q,.28):continue
					var y:=field.ground(q)-field.ground(p)
					tf.origin+=Vector3(q.x-p.x,y,q.y-p.y)
					batch[1][i]=tf
					p=q
					break
			used[p]="stone"

func _stem(kind:String,p:Vector2,k:float,distance:float)->void:
	var cell:=Vector2i((p*.5).floor())
	if keep.has(cell) or field.terrain(cell) not in [T.CLIFF,T.FOREST,T.DRYHILL,T.GRASS,T.MARSH]:return
	if field.normal_at(p).y<.71 or field.ground(p)<.24:return
	if Garden.path_distance(p)<.97+.151*k or not _room(p,distance):return
	var lean:=seeds.randf_range(-.13,.13)
	var y:=field.ground(p)-.039-.312*(1.-field.normal_at(p).y)
	geo.place(kind,Vector3(p.x,y,p.y),k,seeds.randf_range(0.,TAU),Vector3(1.+lean,1.,.98-lean))
	_mark(p)

func _shore()->void:
	# The ridge above the footpath catches the western sun. Keep the lower
	# gaps open to the water and cluster bamboo around the rocky shoulders.
	for tree in [[12.03,20.91,1.56],[16.88,19.92,2.13],[19.63,20.95,1.46],
			[23.12,21.72,1.52],[25.82,17.44,1.74],[28.64,22.72,1.92],
			[36.86,14.76,1.98],[40.15,20.9,1.68],[10.69,15.32,1.31],
			[18.88,13.43,1.47],[30.09,12.34,1.68],[33.09,20.82,1.57]]:
		_stem("Pine",Vector2(tree[0],tree[1]),tree[2],1.62)
	for p in [Vector2(12.71,21.14),Vector2(19.24,19.76),Vector2(25.72,20.26),
			Vector2(29.86,17.14),Vector2(33.56,11.96),Vector2(39.61,13.15)]:
		for i in 6:
			var q:Vector2=p+Vector2.from_angle(i*2.4)*seeds.randf_range(.49,1.81)
			_stem("Bamboo",q,seeds.randf_range(.76,1.73),.876)
	# Low ground outside the walkable yard closes the visual gap between
	# the stake wall and the hillside when looking out past the Hall.
	for i in 32:
		var x:=seeds.randf_range(18.,64.)
		var z:=seeds.randf_range(33.,38.4)
		_stem("Bamboo" if i%4 else "Pine",Vector2(x,z),seeds.randf_range(1.,1.98),1.21)

func _screen()->void:
	if not field.outer:return
	# Follow real apron vertices, including the reflected terrain. Leave
	# breaks at the water openings and a varied skyline beyond the lake.
	for side in [0,1]:
		for lane in range(2,68,2):
			for strip in range(5,15,2):
				var point:=field.apron(side,lane+seeds.randi_range(-1,1),strip)
				if point.y<.18:continue
				var p:=Vector2(point.x,point.z)
				var wet:=point.y<.72
				if not _room(p,1.74 if wet else 2.21):continue
				var clump:=field.noise.get_noise_2dv(p*.577)
				if seeds.randf()>.515+.42*clump:continue
				var kind:="Bamboo" if wet else "Pine"
				if not wet and seeds.randf()<.27:kind="Maple"
				geo.place(kind,point-Vector3.UP*.122,seeds.randf_range(.81,1.742),seeds.randf_range(.0,TAU))
				_mark(p)
