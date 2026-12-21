extends RefCounted
## The battle uses logical pixels. Heights and buildings use metres in Godot XZ.
## Cell bounds are half-open. A diagonal runs from (x+1,z) to (x,z+1).
const N := 60
const TILE := 32.
const SCALE := 16.
const SIDE := 120
const STRIDE := SIDE+1
const EDGE := N*TILE
const HALL := Vector2i(18,30)
const EAST_GATE := Vector2i(31,32)
const GATE := Vector2i(18,44)
const WIND := Vector2i(29,38)
const LANDING := Vector2i(20,49)
const SKIFF := Vector2i(22,52)
const SAFE := Vector2i(32,50)
const CHAIN := [Vector2i(40,43),Vector2i(44,43),Vector2i(40,45),Vector2i(44,45),Vector2i(42,44)]
const FRONT := Vector2i(39,44)
const BRIDGE := Rect2i(37,31,7,3)
const JETTY := Rect2i(19,49,3,2)
const ALTAR := 2.19
# Three shallow slabs, shared by rendering, walking and screen picking.
const RISER := .041
const SLAB := .114
const DAIS_TOP := ALTAR+.083
const DAIS_RADII := [2.24,2.388,2.536]
const GROUND_BRIDGE := 1.73
const DOCK_Y := .49
const WALLS := [
	Rect2i(5,20,27,1), Rect2i(5,21,1,23), Rect2i(5,44,11,1), Rect2i(21,44,11,1),
	Rect2i(31,21,1,9), Rect2i(31,35,1,9)
]
# Footprint in cells, visual mesh, orientation. The data drives navigation, terrain and scenery.
const ROOMS := [
	[Rect2i(16,29,5,3),"Hall",0],
	[Rect2i(24,28,4,3),"Barracks",-90],
	[Rect2i(9,30,3,2),"Tavern",15],
	[Rect2i(9,35,3,2),"House",9],
	[Rect2i(12,23,3,2),"House",-7],
	[Rect2i(16,23,3,2),"House",6],
	[Rect2i(20,23,3,2),"Tavern",0],
	[Rect2i(12,39,3,2),"House",0],
	[Rect2i(7,39,3,2),"House",-10],
	[Rect2i(23,40,3,2),"House",-11],
	[Rect2i(25,23,3,2),"House",8],
	[Rect2i(12,46,3,2),"Tavern",10],
	[Rect2i(26,45,3,2),"House",7],
	[Rect2i(48,27,3,2),"House",4],
	[Rect2i(51,34,4,3),"Barracks",0],
	[Rect2i(49,20,3,2),"House",-15],
	[Rect2i(53,26,3,2),"Tavern",-6],
]
const TOWERS := [
	Vector2i(5,20),Vector2i(31,20),Vector2i(5,44),Vector2i(31,44),
	Vector2i(15,44),Vector2i(21,44),Vector2i(31,29),Vector2i(31,35)
]
# Road centre lines in metres with half-width.
const ROADS := [
	[Vector2(37,62),Vector2(37,90),2.7],
	[Vector2(37,89),Vector2(41,99),2.25],
	[Vector2(27,96),Vector2(54,96),1.09],
	[Vector2(37,69),Vector2(63,65),2.24],
	[Vector2(63,65),Vector2(94,65),2.32],
	[Vector2(94,65),Vector2(106,62),2.2],
	[Vector2(106,62),Vector2(114,45),1.63],
	[Vector2(44,68),Vector2(59,77),1.61],
	[Vector2(59,76),Vector2(57,66),1.39],
	[Vector2(38,83),Vector2(59,77),1.33],
	[Vector2(21,67),Vector2(38,69),1.46],
	[Vector2(25,70),Vector2(28,78),1.02],
	[Vector2(17,75),Vector2(25,70),.94],
	[Vector2(27,53),Vector2(28,69),1.45],
	[Vector2(26,53),Vector2(54,52),1.3],
	[Vector2(45,53),Vector2(45,68),1.37],
	[Vector2(54,64),Vector2(51,61),1.14],
	[Vector2(66,65),Vector2(69,41),1.44],
	[Vector2(69,41),Vector2(56,26),1.34],
	[Vector2(56,26),Vector2(53,13),1.21],
	[Vector2(94,65),Vector2(103,42),1.52]
]
var land := AStarGrid2D.new()
var water := AStarGrid2D.new()
var block_land := PackedByteArray()
var block_sea := PackedByteArray()
var surface := PackedFloat32Array()
var roads := PackedFloat32Array()
var shore := PackedFloat32Array()
var woods: Array[Vector2i] = []
var texture_noise := FastNoiseLite.new()
var walk_cells: Array[Vector2i] = []
var sail_cells: Array[Vector2i] = []
var nav_calls := 0
var rng := RandomNumberGenerator.new()

static func at(c: Vector2i) -> Vector2:
	return (Vector2(c)+Vector2(.5,.5))*TILE

# All five chained warships are moored. If the front rank was destroyed,
# move the rendezvous one cell west of the next surviving rank.
static func fire_station(first_column:int) -> Vector2:
	if first_column>=N:return at(FRONT)
	return at(Vector2i(maxi(FRONT.x,first_column-1),FRONT.y))

static func grid(p: Vector2) -> Vector2i:
	return Vector2i((p/TILE).floor())

static func meters(c: Vector2i) -> Vector2:
	return at(c)/SCALE

static func center(rect: Rect2i) -> Vector2:
	return Vector2(rect.position)*2.+Vector2(rect.size)

static func valid(c: Vector2i) -> bool:
	return c.x>=0 and c.y>=0 and c.x<N and c.y<N

static func bound(p: Vector2) -> Vector2:
	return p.clamp(Vector2.ONE*.01,Vector2.ONE*(EDGE-.01))

static func river_x(z: float) -> float:
	return 81.+(sin(.109*z)*2.62+sin(.056*z)*3.94)*smoothstep(4.,23.,absf(z-65.))

static func coast(x: float, z: float) -> float:
	var end := 102.4-19.6*smoothstep(51.,77.,x)-5.3*smoothstep(79.,90.,x)
	end += 1.31*sin(x*.181+.43)+1.08*sin(x*.31)+.45*sin(.97*x+.14*z)
	end=lerpf(end,100.8+.34*sin(x*.73),1.-smoothstep(3.,13.,absf(x-45.)))
	# Reed-free turn at the eastern mouth. Use the same bank for the mesh and the chart.
	end -= 4.64*(1.-smoothstep(.78,6.75,absf(x-73.22)))
	var channel := absf(x-river_x(z))-3.45-.64*sin(z*.24)
	return minf(end-z,channel)

static func path_distance(p: Vector2) -> float:
	var best := 50.
	for seg in ROADS:
		var a: Vector2 = seg[0]
		var b: Vector2 = seg[1]
		if p.x<minf(a.x,b.x)-6. or p.y<minf(a.y,b.y)-6. or p.x>maxf(a.x,b.x)+6. or p.y>maxf(a.y,b.y)+6.:
			continue
		var q := Geometry2D.get_closest_point_to_segment(p,a,b)
		best = minf(best,q.distance_to(p)-float(seg[2]))
	best=minf(best,p.distance_to(meters(WIND))-3.05)
	best=minf(best,((p-Vector2(37,66))*Vector2(.56,1.)).length()-3.98)
	return best

func _init() -> void:
	texture_noise.seed = 10879
	texture_noise.frequency = .061
	texture_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	texture_noise.fractal_octaves = 4
	rng.seed = 108
	surface.resize(STRIDE*STRIDE)
	roads.resize(surface.size())
	shore.resize(surface.size())
	for z in STRIDE:
		for x in STRIDE:
			var p := Vector2(x,z)
			var j := z*STRIDE+x
			var land_distance := coast(x,z)
			var road_distance := path_distance(p)
			shore[j]=land_distance
			roads[j]=road_distance
			surface[j]=shape(p,land_distance,road_distance)
	_build_navigation()

func shape(p: Vector2, d: float, trail: float) -> float:
	var x := p.x
	var z := p.y
	var n := texture_noise.get_noise_2d(x,z)
	var crumple := texture_noise.get_noise_2d(.278*x+5.,.278*z-14.)
	var hill := 16.7*exp(-pow((x-20.)/19.,2.)-pow((z-13.)/16.,2.))
	hill+=9.2*exp(-pow((x-4.)/8.,2.)-pow((z-52.)/39.,2.))
	hill+=7.4*exp(-pow((x-48.)/17.,2.)-pow((z-24.)/14.,2.))
	hill+=10.3*exp(-pow((x-103.)/26.,2.)-pow((z-9.)/17.,2.))
	hill*=1.+.36*n+.17*crumple
	hill*=smoothstep(.0,7.,maxf(40.-z,12.-x)) if x<66. else 1.
	var incline := 1.11+1.49*smoothstep(93.,58.,z)+.66*smoothstep(69.,33.,z)
	var terrain := incline + hill + n*(.105+.24*smoothstep(.05,3.5,trail))+crumple*.18
	terrain = lerpf(terrain,3.06,1.-smoothstep(5.,10.,(p-Vector2(37,61)).length()))
	terrain = lerpf(terrain,ALTAR,1.-smoothstep(3.65,6.35,p.distance_to(meters(WIND))))
	var bank := .17*d+.046*n
	terrain=lerpf(bank,terrain,smoothstep(1.,12.,d))
	if d<0.:
		terrain=maxf(-4.85,.25*d+minf(.0,d*.03)*sin(x*.21+z*.24)+.094*n)
	var a := absf(z-65.)
	var dx := absf(x-81.)
	if a<5.9 and dx<13. and dx>=5.55:
		terrain=lerpf(terrain,GROUND_BRIDGE,(1.-smoothstep(2.9,5.9,a))*(1.-smoothstep(7.,13.,dx))*smoothstep(5.55,6.98,dx))
	if x>33. and x<49. and z>93. and z<101.:
		terrain=lerpf(terrain,DOCK_Y-.035,(1.-smoothstep(3.,8.,absf(x-41.)))*smoothstep(93.,98.,z))
	return terrain

func _build_navigation() -> void:
	for chart: AStarGrid2D in [land,water]:
		chart.region = Rect2i(0,0,N,N)
		chart.cell_size = Vector2.ONE*TILE
		chart.offset = Vector2.ONE*TILE*.5
		chart.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		chart.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
		chart.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
		chart.update()
	block_land.resize(N*N)
	block_sea.resize(N*N)
	for z in N:
		for x in N:
			var cell := Vector2i(x,z)
			var p := meters(cell)
			var i := (z*2+1)*STRIDE+2*x+1
			var solid := shore[i]<1.08 or surface[i]>6.5
			var no_hull := shore[i]>-1.32
			if BRIDGE.has_point(cell) or JETTY.has_point(cell):
				solid=false
				no_hull=true
			for wall in WALLS:
				if wall.has_point(cell):
					solid=true
			for room in ROOMS:
				if room[0].has_point(cell):
					solid=true
			if surface[i]>3.58 and roads[i]>.68 and (normal_at(p).y<.82 or surface[i]>4.96):
				solid=true
			if roads[i]<.24 and (z<20 and absf(p.x-54.)<9. or x>32 and x<38):
				solid=false
			var growth := .49+.33*texture_noise.get_noise_2d(p.x*1.72+229.,p.y*1.72)-.015*maxf(0.,surface[i]-12.)
			var grove := z<20 or x<5 or (x>32 and z<28) or (x>45 and z<38) or (z>44 and (x<11 or x>28))
			var cluster := Rect2i(7,23,3,5).has_point(cell) or Rect2i(13,33,3,5).has_point(cell) or Rect2i(27,33,3,3).has_point(cell)
			if (grove or cluster) and shore[i]>1.38 and roads[i]>2.38 and rng.randf()<growth and not _construction(cell):
				woods.append(cell)
				solid=true
			block_land[z*N+x]=int(solid)
			block_sea[z*N+x]=int(no_hull)
			if solid:
				land.set_point_solid(cell)
			else:
				walk_cells.append(cell)
				if roads[i]>.5:
					land.set_point_weight_scale(cell,1.09)
			if no_hull:
				water.set_point_solid(cell)
			else:
				sail_cells.append(cell)
	_keep_connected(Vector2i(23,34),false)
	_keep_connected(SKIFF,true)

func _keep_connected(start: Vector2i, sea: bool) -> void:
	# Suppress tiny detached pockets on cliffs or behind the shallow arch of the bridge.
	var reachable := PackedByteArray()
	reachable.resize(N*N)
	assert(can(start,sea))
	var q: Array[Vector2i]=[start]
	reachable[start.y*N+start.x]=1
	var i:=0
	while i<q.size():
		var c:=q[i]
		i+=1
		for dir: Vector2i in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var k:=c+dir
			if can(k,sea) and not reachable[k.y*N+k.x]:
				q.append(k)
				reachable[k.y*N+k.x]=1
	var pool: Array[Vector2i]=sail_cells if sea else walk_cells
	var nav:=water if sea else land
	for c in pool:
		if not reachable[c.y*N+c.x]:
			nav.set_point_solid(c)
			if sea:
				block_sea[c.y*N+c.x]=1
			else:
				block_land[c.y*N+c.x]=1
	pool.assign(q)

func _construction(c: Vector2i) -> bool:
	for rect in WALLS:
		if rect.grow(1).has_point(c):
			return true
	for room in ROOMS:
		if room[0].grow(1).has_point(c):
			return true
	return false

func can(c: Vector2i, sea: bool) -> bool:
	return valid(c) and (block_sea[c.y*N+c.x] if sea else block_land[c.y*N+c.x])==0

func nearby(p: Vector2, sea: bool, radius: int = 15) -> Vector2i:
	var c := grid(bound(p))
	if can(c,sea):
		return c
	var best := Vector2i(-1,-1)
	var dist := INF
	for r in range(1,radius+1):
		for k in range(-r,r+1):
			for off in [Vector2i(k,-r),Vector2i(k,r),Vector2i(-r,k),Vector2i(r,k)]:
				var next: Vector2i=c+off
				if can(next,sea):
					var d := at(next).distance_squared_to(p)
					if d<dist:
						best=next
						dist=d
		if best.x>=0 and dist<(TILE*r)*(TILE*r):
			break
	return best

func line_free(a: Vector2, b: Vector2, sea: bool) -> bool:
	# Exact supercover grid walk. A ray through a corner touches both neighbours.
	var c := grid(a)
	var end := grid(b)
	if not can(c,sea) or not can(end,sea):
		return false
	if c==end:
		return true
	var d := b-a
	var sx := int(signf(d.x))
	var sy := int(signf(d.y))
	var tx := ((c.x+(1 if sx>0 else 0))*TILE-a.x)/d.x if sx!=0 else INF
	var ty := ((c.y+(1 if sy>0 else 0))*TILE-a.y)/d.y if sy!=0 else INF
	var dx := TILE/absf(d.x) if sx!=0 else INF
	var dy := TILE/absf(d.y) if sy!=0 else INF
	for i in N*2+2:
		if c==end:
			return true
		if absf(tx-ty)<.000001 and c.x!=end.x and c.y!=end.y:
			if not can(c+Vector2i(sx,0),sea) or not can(c+Vector2i(0,sy),sea):
				return false
			c+=Vector2i(sx,sy)
			tx+=dx
			ty+=dy
		elif (tx<ty and c.x!=end.x) or c.y==end.y:
			c.x+=sx
			tx+=dx
		else:
			c.y+=sy
			ty+=dy
		if not can(c,sea):
			return false
	return false

func route(a: Vector2, b: Vector2, sea: bool) -> PackedVector2Array:
	nav_calls+=1
	var start:=grid(a)
	var end:=nearby(b,sea)
	var out:=PackedVector2Array()
	if end.x<0 or not can(start,sea):
		return out
	var goal:=b if grid(b)==end else at(end)
	if line_free(a,goal,sea):
		out.append(goal)
		return out
	var points: PackedVector2Array = (water if sea else land).get_point_path(start,end,true)
	if points.size()<2:
		return out
	var origin := a
	var k := 1
	while k<points.size():
		var last := k
		while last+1<points.size() and line_free(origin,points[last+1],sea):
			last+=1
		origin=points[last]
		out.append(origin)
		k=last+1
	if out.size() and goal.distance_squared_to(out[-1])>1. and line_free(out[-1],goal,sea):
		out.append(goal)
	return out

func field(data: PackedFloat32Array, p: Vector2) -> float:
	var x := clampf(p.x,0.,SIDE-.0001)
	var z := clampf(p.y,0.,SIDE-.0001)
	var i := int(z)*STRIDE+int(x)
	var a := x-int(x)
	var b := z-int(z)
	if a+b<=1.:
		return data[i]*(1.-a-b)+data[i+1]*a+data[i+STRIDE]*b
	return data[i+1]*(1.-b)+data[i+STRIDE]*(1.-a)+data[i+STRIDE+1]*(a+b-1.)

func height_at(p: Vector2) -> float:
	return field(surface,p)

func ground(p: Vector2) -> float:
	var d:=p.distance_squared_to(meters(WIND))
	if d<6.5:
		for i in DAIS_RADII.size():
			if d<=DAIS_RADII[i]*DAIS_RADII[i]:
				return DAIS_TOP-i*RISER
	if p.x>=74. and p.x<=88. and p.y>=62. and p.y<=68.:
		return GROUND_BRIDGE
	if p.x>=38. and p.x<=44. and p.y>=98. and p.y<=102.:
		return DOCK_Y
	return maxf(0.,height_at(p))

func normal_at(p: Vector2) -> Vector3:
	return Vector3(height_at(p-Vector2.RIGHT)-height_at(p+Vector2.RIGHT),2.,
		height_at(p-Vector2.DOWN)-height_at(p+Vector2.DOWN)).normalized()

func world(pos: Vector2, sea := false) -> Vector3:
	var p:=pos/SCALE
	return Vector3(p.x,0. if sea else ground(p),p.y)
