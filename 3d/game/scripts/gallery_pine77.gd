extends RefCounted
## A wind-trained lake pine for the portrait platform. Distances in metres.
## Stone, flare, wood and sprays share one opaque surface at every camera radius.
## COLOR.a is a discrete material tag, never opacity. Cache geometry only.
const BARK := Color(.081,.055,.037,1.)
const ROCK := Color(.099,.105,.079,0.)
const DARK := Color(.018,.049,.038,.5)
const LIGHT := Color(.052,.111,.065,.5)
const LEADER := [
	Vector4(.016,-.126,.024,.457),Vector4(.002,.115,.015,.403),
	Vector4(-.014,.32,.024,.349),Vector4(-.061,.589,.060,.319),
	Vector4(-.149,.867,.082,.299),Vector4(-.193,1.179,.044,.287),
	Vector4(-.136,1.509,-.018,.266),Vector4(-.047,1.838,-.08,.25),
	Vector4(-.009,2.133,-.04,.232),Vector4(-.081,2.451,.072,.212),
	Vector4(-.315,2.792,.114,.189),Vector4(-.50,3.121,.063,.162),
	Vector4(-.535,3.469,-.043,.14),Vector4(-.41,3.838,-.118,.117),
	Vector4(-.196,4.149,-.16,.094),Vector4(-.081,4.495,-.081,.081),
	Vector4(-.192,4.925,-.007,.068),Vector4(-.30,5.256,.043,.052),
	Vector4(-.165,5.582,.091,.036),Vector4(.104,5.847,.082,.017)]

static var _tree: ArrayMesh
var _pos := PackedVector3Array()
var _normal := PackedVector3Array()
var _color := PackedColorArray()
var _uv := PackedVector2Array()
var _index := PackedInt32Array()
var _rng := RandomNumberGenerator.new()
var _tips := RandomNumberGenerator.new()
var _bark := FastNoiseLite.new()

func plant(geo,origin:Vector3) -> void:
	if not _tree:
		_tree = _build()
	var shade := ShaderMaterial.new()
	shade.shader = preload("res://shaders/gallery_pine77.gdshader")
	shade.set_shader_parameter("rock",preload("res://materials/granite.png"))
	shade.set_shader_parameter("bark",preload("res://materials/heartwood.png"))
	geo.materials["LakePine"] = shade
	var trunk := MeshInstance3D.new()
	trunk.name = "LakePine"
	trunk.mesh = _tree
	trunk.material_override = shade
	trunk.extra_cull_margin = .2
	trunk.transform = Transform3D(Basis(Vector3.UP,deg_to_rad(-23.)),origin)
	geo.add_child(trunk)
	geo.draw_stats["LakePine"] = 1
	# Low sedges in damp fissures, using the existing grass patch. Leave
	# part of the rock bare so that the woody flare remains visible.
	for tuft:Vector4 in [Vector4(-1.01,0.,.39,.62),Vector4(-1.1,0.,.19,.91),
			Vector4(-.76,0.,.57,.51),Vector4(.78,0.,.53,.62),Vector4(.89,0.,.41,.76),
			Vector4(1.07,0.,-.27,.65),Vector4(-.51,0.,-.65,.78),Vector4(.13,0.,-.84,.54)]:
		var p := _center(tuft)
		p.y = _bed(p)-.023
		geo.place("Grass",trunk.transform*p,tuft.w,p.z*7.)

func _build() -> ArrayMesh:
	_rng.seed = 7791
	_tips.seed = 79274
	_bark.seed = 7489
	_bark.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_bark.frequency = 1.27
	_bark.fractal_octaves = 3
	_outcrop()
	_roots()
	_wood(LEADER,48,3)
	# Different attachment heights and lengths. The longest boughs sweep out
	# over the lake, the sheltered limbs are shorter and turn back upwards.
	_limb(7,Vector3(-1.89,2.41,.45),-.19,.94)
	_limb(8,Vector3(.94,2.64,-.98),.24,.86)
	_limb(9,Vector3(-.72,2.82,1.22),.14,.79)
	_limb(10,Vector3(-1.32,3.39,-1.81),-.23,.81)
	_limb(11,Vector3(1.16,3.64,.64),.17,.89)
	_limb(12,Vector3(-2.22,3.84,.14),.32,.95)
	_limb(13,Vector3(.72,4.38,-1.44),.27,.87)
	_limb(14,Vector3(.71,4.52,1.54),-.29,.86)
	_limb(14,Vector3(-1.37,4.58,.68),-.19,.85)
	_limb(15,Vector3(1.61,4.96,-.22),.18,.83)
	_limb(16,Vector3(-1.48,5.25,-.72),.19,.77)
	_limb(16,Vector3(.21,5.44,.96),-.27,.74)
	_limb(17,Vector3(-.69,5.68,.72),.23,.63)
	_limb(17,Vector3(.43,5.72,-.68),-.19,.65)
	_spray(_center(LEADER[-1]),Vector3.RIGHT,.75)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _pos
	arrays[Mesh.ARRAY_NORMAL] = _normal
	arrays[Mesh.ARRAY_TEX_UV] = _uv
	arrays[Mesh.ARRAY_COLOR] = _color
	arrays[Mesh.ARRAY_INDEX] = _index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

func _vertex(p:Vector3,n:Vector3,c:Color,uv:=Vector2.ZERO) -> void:
	_pos.append(p)
	_normal.append(n)
	_color.append(c)
	_uv.append(uv)

func _tri(a:int,b:int,c:int) -> void:
	_index.append(a)
	_index.append(b)
	_index.append(c)

func _tint(c:Color,amount:float) -> Color:
	return Color(c.r*amount,c.g*amount,c.b*amount,c.a)

func _bed(p:Vector3) -> float:
	# The root splines use this very same weathered surface, including the
	# fall-off at the wet lip. The outer ring disappears into the water.
	var r2 := pow(p.x/1.54,2.)+pow(p.z/1.131,2.)
	var fissure := .023*sin(p.x*4.16+p.z*2.81)+.017*cos(p.z*7.2-p.x*2.5)
	return .062-.107*r2-.354*r2*r2+fissure

func _outcrop() -> void:
	const SIDES := 48
	_vertex(Vector3.UP*_bed(Vector3.ZERO),Vector3.UP,ROCK)
	# Include one submerged contour underneath the two longest root tips.
	for j in range(1,12):
		for i in SIDES:
			var a := TAU*float(i)/SIDES
			var r := float(j)*.104*(1.+.042*sin(a*4.)+.025*cos(a*7.+.5))
			var p := Vector3(1.54*cos(a),0.,1.131*sin(a))*r
			p.y = _bed(p)
			var x := _bed(p+Vector3.LEFT*.02)-_bed(p+Vector3.RIGHT*.02)
			var z := _bed(p+Vector3.FORWARD*.02)-_bed(p+Vector3.BACK*.02)
			var n := Vector3(x,.04,z).normalized()
			var k := _pos.size()
			_vertex(p,n,_tint(ROCK,.54+.45*smoothstep(.14,.64,r)))
			var next := k+1 if i+1<SIDES else k+1-SIDES
			if j==1:
				_tri(0,k,next)
			else:
				_tri(k-SIDES,k,next-SIDES)
				_tri(next-SIDES,k,next)

func _roots() -> void:
	for i in 9:
		var a := TAU*float(i)/9.+_rng.randf_range(-.157,.157)
		var direction := Vector3(cos(a)*1.54,0.,sin(a)*1.131)
		var sideways := direction.cross(Vector3.UP).normalized()
		var length := _rng.randf_range(.68,.985)
		var bend := _rng.randf_range(-.17,.17)
		var width := _rng.randf_range(.118,.187)
		var path := []
		for j in 9:
			var t := float(j)/8.
			var p := direction*lerpf(.146,length,t)+sideways*(bend*sin(t*6.)+.038*cos(t*8.7+a))
			p.y = _bed(p)+.335*pow(1.-t,5.)+.07*(1.-t)-.064*smoothstep(.7,1.,t)
			path.append(Vector4(p.x,p.y,p.z,width*lerpf(1.,.061,pow(t,.84))))
		_wood(path,13,1)
		if i%3!=1:
			var fork := [_joint(_center(path[4]),.049)]
			for j in range(1,5):
				var p := _center(path[4+j])+sideways*((.071 if i%2 else -.074)*j)
				p.y = _bed(p)+.018-.072*smoothstep(2.,4.,j)
				fork.append(_joint(p,.046-.01*j))
			_wood(fork,8,1)

func _center(v:Vector4) -> Vector3:
	return Vector3(v.x,v.y,v.z)

func _joint(p:Vector3,radius:float) -> Vector4:
	return Vector4(p.x,p.y,p.z,radius)

func _wood(knots:Array,sides:int,steps:int) -> void:
	# Parallel-transported rings follow each curve without a camera-facing
	# seam. The irregular ridges drift along the grain instead of forming
	# straight vertical stripes. Seal the ends, including those under foliage.
	var path: Array[Vector4] = []
	for j in knots.size()-1:
		var v: Vector4 = knots[j]
		path.append(v)
		for k in range(1,steps):
			path.append(v.cubic_interpolate(knots[j+1],knots[maxi(0,j-1)],knots[mini(j+2,knots.size()-1)],float(k)/steps))
	path.append(knots[-1])
	var span := sides+1
	var base := _pos.size()
	var phase := _rng.randf_range(-PI,PI)
	var u := _rng.randf()
	var side := Vector3.RIGHT
	var loops := 2. if sides>30 else 1.
	for j in path.size():
		var p := _center(path[j])
		var before := path[maxi(0,j-1)]
		var after := path[mini(j+1,path.size()-1)]
		var delta := _center(after)-_center(before)
		var tangent := delta.normalized()
		var slope := clampf((before.w-after.w)/maxf(delta.length(),.001),-.45,.6)
		if absf(side.dot(tangent))>.97:
			side = Vector3.BACK
		side = side.slide(tangent).normalized()
		var across := side.cross(tangent)
		u += .47*p.distance_to(_center(before))
		for i in span:
			var f := float(i)/sides
			var a := TAU*f
			var ray := side*cos(a)+across*sin(a)
			var rib := sin(3.*a+phase+u*1.37)+.72*cos(5.*a-2.32*u)+.55*sin(9.*a+u*4.82)
			var r := path[j].w*(1.+.032*rib)
			var n := (ray+tangent*slope).normalized()
			var shade := (.77+.23*smoothstep(.0,.65,p.y))*(.95+.039*rib)
			if sides>30:
				r += .077*(1.-smoothstep(.08,.81,p.y))*pow(.5+.5*cos(9.*a),2.)
				# Scaly plates and two old, overgrown branch collars. Noise
				# is sampled in 3D so that no ridges meet at the UV seam.
				var flake := _bark.get_noise_3d(ray.x*1.79,p.y*1.18,ray.z*1.79)
				var scar := pow((p.y-1.13)/.27,2.)+8.7*(1.-cos(a-2.19))
				var spur := pow((p.y-1.68)/.22,2.)+11.3*(1.-cos(a-.31))
				var roll := exp(-pow((scar-.67)*1.9,2.))+.82*exp(-pow((spur-.71)*2.,2.))
				r += path[j].w*(.184*flake+.139*roll-.081*exp(-scar*4.))
				shade *= clampf(1.+.71*flake+.078*roll-.62*exp(-scar*4.),.37,1.39)
			var k := _pos.size()
			_vertex(p+ray*r,n,_tint(BARK,shade),Vector2(u,loops*f+.037*sin(2.*a+u*3.)))
			if j>0 and i>0:
				_tri(k-span-1,k-span,k-1)
				_tri(k-span,k,k-1)
	if sides>30:
		for j in path.size():
			var start := base+j*span
			for i in span:
				var arc := _pos[start+(i+1)%sides]-_pos[start+(i+sides-1)%sides]
				var rise := _pos[base+mini(j+1,path.size()-1)*span+i]-_pos[base+maxi(j-1,0)*span+i]
				_normal[start+i] = rise.cross(arc).normalized()
	for j:int in [0,path.size()-1]:
		var start := base+j*span
		var m := _pos.size()
		var p := _center(path[j])
		var n := (p-_center(path[1 if j==0 else j-1])).normalized()
		_vertex(p,n,_color[start],_uv[start])
		for i in sides:
			if j==0:
				_tri(m,start+i+1,start+i)
			else:
				_tri(m,start+i,start+i+1)

func _limb(j:int,tip:Vector3,bow:float,scale:float) -> void:
	var base := _center(LEADER[j])
	var dir := (tip-base).slide(Vector3.UP).normalized()
	var side := dir.cross(Vector3.UP)
	var width := minf(.111,LEADER[j].w*.62)
	var path := [_joint(base,width)]
	for i in range(1,6):
		var t := float(i)/5.
		var p := base.lerp(tip,t)+side*(bow*sin(t*PI)+.042*sin(t*TAU))
		p.y += -(.135+.051*cos(j))*scale*sin(t*PI)+.079*sin(t*TAU*1.42+.36*j)*sin(t*PI)
		path.append(_joint(p,width*lerpf(1.,.168,t)))
	_wood(path,12,2)
	_spray(tip,dir,scale)
	for i in range(2,5):
		var sign_side := 1. if (i+j)%2 else -1.
		var at := _center(path[i])
		var spread := (dir*_rng.randf_range(.23,.68)+side*sign_side).normalized()
		var reach := scale*_rng.randf_range(.42,.87)
		var end := at+spread*reach+Vector3.UP*_rng.randf_range(.19,.42)
		var mid := at.lerp(end,.57)+dir*.064-Vector3.UP*.054
		_wood([_joint(at,width*.43),_joint(mid,width*.287),_joint(end,.009)],8,2)
		_spray(end,spread,scale*_rng.randf_range(.84,1.12))
		# A shorter spur below the terminal spray breaks the rows into
		# irregular, overlapping layers, without tiny moving alpha edges.
		if i==3 or (i+j)%3!=0:
			var off := spread.cross(Vector3.UP)*sign_side
			var bud := mid+off*(scale*.281)+Vector3.UP*_rng.randf_range(.074,.19)
			_wood([_joint(mid,.017),_joint(bud,.008)],6,1)
			_spray(bud,off,scale*_rng.randf_range(.52,.94),true)

func _spray(at:Vector3,forward:Vector3,size:float,spur:=false) -> void:
	# Branchlets fan out sideways in the direction of growth. Shorter
	# alternating shoots leave splits between the different foliage pads.
	var forks := 2 if spur else _tips.randi_range(3,4)
	var shade := _tips.randf_range(.76,1.08)
	for i in forks:
		var turn := lerpf(-1.31,1.31,float(i)/(forks-1))+_tips.randf_range(-.28,.28)
		var dir := forward.rotated(Vector3.UP,turn)
		var side := dir.cross(Vector3.UP)
		var reach := size*_tips.randf_range(.29,.606)
		var lift := size*_tips.randf_range(.043,.274)
		var end := at+dir*reach+Vector3.UP*lift
		var elbow := at.lerp(end,.48)+side*_tips.randf_range(-.05,.05)-Vector3.UP*.047
		_wood([_joint(at,.014),_joint(elbow,.009),_joint(end,.006)],4,1)
		for j in (2 if spur else 3):
			var t := 1.-float(j)*.439
			var p := elbow.lerp(end,t)
			var hand := -1. if (i+j)%2 else 1.
			var stem := dir.rotated(Vector3.UP,hand*_tips.randf_range(.12,.87))
			var r := size*_tips.randf_range(.143,.257)
			_needles(p,stem,r,shade*(.81+.19*t))

func _needles(at:Vector3,dir:Vector3,r:float,shade:float) -> void:
	# A soft core of shaded short needles with a few longer, irregular
	# fascicles at its edge. Each bundle is a solid, not an alpha card.
	var side := dir.cross(Vector3.UP)
	var base := _pos.size()
	var mid := at+dir*(.19*r)
	var tint := _tint(DARK.lerp(LIGHT,_tips.randf_range(.27,.82)),shade)
	var hue := _tint(tint,1.21)
	var deep := _tint(DARK,shade)
	_vertex(mid+Vector3.UP*r*.51,Vector3.UP,hue)
	_vertex(mid-Vector3.UP*r*.39,Vector3.DOWN,deep)
	var turn := _tips.randf_range(-PI,PI)
	for i in 7:
		var a := float(i)*TAU/7.+turn
		var ray := dir*cos(a)+side*(.75*sin(a))
		var n := (ray+Vector3.UP*.37).normalized()
		var p := mid+r*(ray*_tips.randf_range(.81,1.18)+Vector3.UP*_tips.randf_range(-.142,.28))
		_vertex(p,n,_tint(tint,_tips.randf_range(.76,1.16)))
		var j := base+2+(i+1)%7
		_tri(base,base+2+i,j)
		_tri(base+1,j,base+2+i)
	for i in _tips.randi_range(2,4):
		var k := _pos.size()
		var axis := dir.rotated(Vector3.UP,_tips.randf_range(-1.83,1.83))
		var start := mid+r*axis*_tips.randf_range(.22,.61)+Vector3.UP*r*.184
		var root := axis.cross(Vector3.UP)*r*.139
		var n := (Vector3.UP+axis*.43).normalized()
		var end := start+r*(axis*_tips.randf_range(.49,1.07)+Vector3.UP*_tips.randf_range(.31,.86))
		_vertex(start-root,n,tint)
		_vertex(start+root,n,tint)
		_vertex(start+Vector3.DOWN*r*.17,axis,deep)
		_vertex(end,n,hue)
		_tri(k,k+1,k+2)
		_tri(k,k+3,k+1)
		_tri(k+1,k+3,k+2)
		_tri(k+2,k+3,k)
