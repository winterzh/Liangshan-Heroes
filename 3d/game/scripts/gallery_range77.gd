extends RefCounted
## Portrait stage only. The viewer builds the shared basin first. Keep the original
## material, shore height and radial layout, but give this small plateau its own
## horizon and place the copses on the *new* ground before Landscape.finish().
const SEA := -.41
const CACHE_SCALE := .353
static var _ridge: ArrayMesh
static var _pines := []

static func prepare(geo) -> void:
	var node := geo.get_node_or_null("稜线") as MeshInstance3D
	if not node or not node.mesh or not node.material_override is ShaderMaterial:
		return
	var mat := node.material_override as ShaderMaterial
	if not is_equal_approx(mat.get_shader_parameter("scale_factor"),CACHE_SCALE):
		return
	if not _ridge:
		var source := node.mesh.surface_get_arrays(0)
		var index: PackedInt32Array = source[Mesh.ARRAY_INDEX]
		var points: PackedVector3Array = source[Mesh.ARRAY_VERTEX]
		# Ranges emits rings, followed by triangles (0, ring_stride, 1), ...
		if index.size()<3 or index[1]<8 or points.size()%index[1]!=0:
			return
		var width := index[1]
		var rows := floori(float(points.size())/width)
		if rows<19:
			return
		_ridge = _foothills(points,source[Mesh.ARRAY_COLOR],width,rows)
	for key in geo.batches.keys():
		if geo.batches[key][0]=="Pine":
			geo.batches.erase(key)
	node.mesh = _ridge
	for tree:Array in _pines:
		geo.place("Pine",tree[0],1.,tree[1],tree[2])

static func _foothills(points:PackedVector3Array,colors:PackedColorArray,width:int,rows:int) -> ArrayMesh:
	# Two angular scales remove the small saw teeth but retain the basins. The
	# spurs at the lake run across (not parallel to) the high saddle behind.
	var h := PackedFloat32Array()
	h.resize(points.size())
	for i in points.size():
		h[i] = points[i].y-SEA
	for step:int in [1,2]:
		var smooth := h.duplicate()
		for row in range(1,rows-1):
			var start := row*width
			for i in width:
				var k := start+i
				var pair := h[start+(i+step)%width]+h[start+(i+width-step)%width]
				smooth[k] = .49*h[k]+.21*pair+.045*(h[k-width]+h[k+width])
		h = smooth
	for row in range(1,rows-1):
		var outer := smoothstep(10.,15.,row)
		var inland := smoothstep(1.,5.,row)
		for i in width:
			var k := row*width+i
			var a := TAU*float(i)/width
			var spur := .62*sin(a*6.+1.8+.176*row)+.38*sin(a*11.+.122*row)
			var fold := 1.+.102*sin(a*5.+.79)-.084*cos(a*9.+1.1)
			var rise := lerpf(.79+.39*spur,fold,outer)
			var delta := clampf(points[k].y-SEA-h[k],-.71,.71)
			var shoulder := .70+.33*cos(5.*a+3.2)+.37*sin(9.*a-.91)+.15*cos(13.*a+.45)
			var knoll := 1.-smoothstep(.28,4.6,absf(row-7.+1.2*spur))
			points[k].y = SEA+h[k]*rise+inland*(1.-outer)*(.18+.32*spur)+knoll*shoulder+.186*delta
			var haze := smoothstep(9.,12.,row)*(1.-smoothstep(13.,16.,row))
			var tint := Color(.55,.73,.68).lerp(Color(.94,1.16,1.29),outer)
			colors[k] *= tint.lerp(Color(1.21,1.42,1.6),haze)

	# Interleave an interpolated mid-point per arc. Circular indexing keeps
	# the silhouette, vertex normals and shadow right through the yaw seam.
	var span := width*2
	var size := rows*span
	var pos := PackedVector3Array()
	var shade := PackedColorArray()
	var normal := PackedVector3Array()
	var tri := PackedInt32Array()
	pos.resize(size)
	shade.resize(size)
	normal.resize(size)
	tri.resize((rows-1)*span*6)
	for row in rows:
		var base := row*width
		for i in width:
			var k := base+i
			var j := base+(i+1)%width
			pos[k*2] = points[k]
			pos[k*2+1] = points[k].cubic_interpolate(points[j],points[base+(i+width-1)%width],points[base+(i+2)%width],.5)
			shade[k*2] = colors[k]
			shade[k*2+1] = colors[k].lerp(colors[j],.5)
	for row in rows:
		var start := row*span
		for i in span:
			var k := start+i
			var j := start+(i+1)%span
			var across := pos[j]-pos[start+(i+span-1)%span]
			var along := pos[mini(row+1,rows-1)*span+i]-pos[maxi(row-1,0)*span+i]
			normal[k] = across.cross(along).normalized()
			if row<rows-1:
				tri[k*6] = k
				tri[k*6+1] = k+span
				tri[k*6+2] = j
				tri[k*6+3] = j
				tri[k*6+4] = k+span
				tri[k*6+5] = j+span
	_copses(pos,normal,span)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pos
	arrays[Mesh.ARRAY_NORMAL] = normal
	arrays[Mesh.ARRAY_COLOR] = shade
	arrays[Mesh.ARRAY_INDEX] = tri
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

static func _copses(pos:PackedVector3Array,normal:PackedVector3Array,span:int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77401
	_pines.clear()
	var used := {}
	for group in 65:
		var start := rng.randi_range(0,span-1)
		var path := rng.randi_range(4,11)
		var leader := rng.randf_range(.158,.332)
		var slope := rng.randf_range(-.32,.32)
		for k in rng.randi_range(3,9):
			var dx := rng.randi_range(-8,8)
			var row := clampi(path+roundi(slope*dx)+rng.randi_range(-1,1),3,13)
			var idx := row*span+(start+span+dx)%span
			var p := pos[idx]
			if used.has(idx) or normal[idx].y<.66 or p.y<SEA+.08 or p.y>SEA+2.78:
				continue
			used[idx] = true
			var size := leader*rng.randf_range(.63,1.23)
			var scale := Vector3(rng.randf_range(.82,1.19),rng.randf_range(.82,1.24),1.)
			_pines.append([p-Vector3.UP*.34*size,rng.randf_range(-PI,PI),scale*size])

static func islands(geo) -> void:
	var rng: RandomNumberGenerator = geo.rng
	var coast := RandomNumberGenerator.new()
	coast.seed = 7136
	# Consume exactly the earlier 34 * (2 + 5 * 3) draws on the stage RNG.
	# All additional variation is local so that lotus and reeds stay put.
	for j in 34:
		var a := (float(j)+coast.randf_range(-.47,.47))*TAU/34.
		var d := rng.randf_range(24.8,39.)
		var mass := rng.randf_range(.82,1.55)
		if j>=17 and j<=21:
			# Open stretch of water directly behind the hero in full view.
			d += 5.
			mass *= .74
		var center := Vector3(sin(a),0.,cos(a))*d
		var count := coast.randi_range(2,5)
		var grove := coast.randf()>.31
		for k in 5:
			var p := center+Vector3(rng.randf_range(-2.6,2.6),-1.23*mass,rng.randf_range(-2.,2.))
			var rock := mass*rng.randf_range(.67,1.14)
			if k>=count:
				continue
			geo.place("Crag",p,rock,a+k,Vector3(coast.randf_range(1.6,2.74),1.,coast.randf_range(1.12,1.85)))
			# Local centre of Crag's top surface lies at y~=1.25. Anchor each
			# root to its actual boulder, not the scale of the whole island.
			var root := p+Vector3.UP*rock*1.185
			if grove and root.y>SEA+.022 and coast.randf()>.24:
				var shape := Vector3(1.,coast.randf_range(.76,1.16),1.)
				geo.place("Pine" if j%6!=0 else "Maple",root,coast.randf_range(.18,.34)*mass,a*.88+k,shape)
