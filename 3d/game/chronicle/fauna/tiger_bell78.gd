extends MeshInstance3D
## 皇甫端的驯兽绳。绳子与原虎皮共用三根骨，铜铃沿胸前绳结悬垂。
## 物件只读动物自己的动画取样，不加物理节点或独立时钟。
const CACHE := [&"_tiger_bell_near", &"_tiger_bell_field", &"_tiger_bell_far"]
const BONES := [&"Chest", &"Neck", &"Poll"]
# tiger.glb 静止姿势的颈围，沿斜截面从胸口至颈背每 15 度取样。
const CENTER := Vector3(.0, .782, .717)
const DOWN := Vector3(.0, -.95, .312)
const OUT := Vector3(.0, .312, .95)
const RADII := [.228,.205,.171,.153,.151,.155,.162,.168,.175,.183,.191,.196,.197]
const KNOT := CENTER + DOWN * .24 + OUT * .019

var _chest := -1
var _rest:Transform3D
var _pendant:MeshInstance3D


class Casting:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var faces := PackedInt32Array()

	func put(p:Vector3, n:Vector3, c:Color, blend:=Vector3.ZERO) -> void:
		points.append(p)
		normals.append(n)
		colors.append(c.srgb_to_linear())
		if blend != Vector3.ZERO:
			bones.append_array(PackedInt32Array([0,1,2,0]))
			weights.append_array(PackedFloat32Array([blend.x,blend.y,blend.z,.0]))

	# 相邻截面共享顶点，环形截面也在接缝处共享法线。
	func join(a:int, b:int, count:int) -> void:
		var e1 := points[b] - points[a]
		var e2 := points[a+1] - points[a] + points[b+1] - points[b]
		var flip := e1.cross(e2).dot(normals[a]+normals[b]) > .0
		for i in count:
			var j := (i + 1) % count
			if points[a+i] != points[a+j]:
				faces.append_array(PackedInt32Array([a+i,a+j,b+i] if flip else [a+i,b+i,a+j]))
			if points[b+i] != points[b+j]:
				faces.append_array(PackedInt32Array([a+j,b+j,b+i] if flip else [a+j,b+i,b+j]))

	func finish(metal:bool) -> ArrayMesh:
		var data := []
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX] = points
		data[Mesh.ARRAY_NORMAL] = normals
		data[Mesh.ARRAY_COLOR] = colors
		data[Mesh.ARRAY_INDEX] = faces
		if not bones.is_empty():
			data[Mesh.ARRAY_BONES] = bones
			data[Mesh.ARRAY_WEIGHTS] = weights
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.roughness = .335 if metal else .69
		mat.metallic = .65 if metal else .057
		var result := ArrayMesh.new()
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
		result.surface_set_material(0, mat)
		return result

	# 剖面横轴为半径、纵轴为下垂距离。回折至内壁后再封口。
	func turn(profile:Array[Vector2], tones:Array, count:int) -> void:
		for i in profile.size():
			var p := profile[i]
			var tangent := (profile[mini(i+1,profile.size()-1)] - profile[maxi(0,i-1)]).normalized()
			var start := points.size()
			for j in count:
				var angle := TAU * j / count
				var radial := Vector3(cos(angle), .0, sin(angle))
				put(radial * p.x + Vector3.DOWN * p.y,
					radial * tangent.y + Vector3.UP * tangent.x, Color(tones[i]))
			if i > 0:join(start-count, start, count)


func bind_collar(rig:Skeleton3D) -> void:
	name = "CinnabarCord"
	layers = 5
	extra_cull_margin = 1.47
	skeleton = NodePath("..")
	var binding := Skin.new()
	for label in BONES:
		var idx := rig.find_bone(label)
		if idx < 0:
			hide()
			return
		var rest := rig.get_bone_global_rest(idx).affine_inverse()
		binding.add_bind(idx, rest)
		if label == &"Chest":
			_chest = idx
			_rest = rest
	skin = binding
	_pendant = MeshInstance3D.new()
	_pendant.name = "BronzeBell"
	_pendant.layers = layers
	_pendant.skeleton = NodePath("")
	add_child(_pendant)
	follow_pose("Idle", .0)


func detail(level:int, coat:ShaderMaterial) -> void:
	if not _pendant:return
	# 与场景内的毛皮材质同寿命。共享两个不可变网格，每只虎只持有自己的蒙皮与摆角。
	var slot:StringName = CACHE[level]
	if not coat.has_meta(slot):
		coat.set_meta(slot, [_cord(level), _bell(level)])
	var pair:Array = coat.get_meta(slot)
	mesh = pair[0]
	_pendant.mesh = pair[1]


func follow_pose(clip:String, phase:float) -> void:
	if not _pendant:return
	var chest := (get_parent() as Skeleton3D).get_bone_global_pose(_chest) * _rest
	var angle := phase * TAU
	var swing := .024 * sin(angle)
	var sway := .024 * cos(angle)
	match clip:
		"Walk":
			swing = .084 * sin(angle * 2. - .22)
			sway = .089 * sin(angle + .29)
		"Run":
			swing = .164 * sin(angle - .74)
			sway = .107 * cos(angle)
		"Attack", "Hurt", "Cast":
			swing = .202 * sin(angle - .51) * sin(PI * phase)
			sway = .095 * sin(angle)
	var tilt := chest.basis.orthonormalized()
	if clip != "Fall":
		tilt = Basis.IDENTITY.slerp(tilt, .32)
	_pendant.transform = Transform3D(tilt * Basis(Vector3.RIGHT, -.236+swing) * Basis(Vector3.BACK, sway), chest*KNOT)


static func _center(angle:float) -> Vector3:
	var t := acos(clampf(cos(angle), -1., 1.)) * (12. / PI)
	var i := mini(11, int(t))
	var distance := lerpf(RADII[i], RADII[i+1], t-i) + .012
	# 颈侧在前腿上方略收松，给奔跑时鼓起的肩肌留余量。
	distance += .012 * smoothstep(2., 6., t) * (1. - smoothstep(6., 9., t))
	return CENTER + (Vector3.RIGHT * sin(angle) + DOWN * cos(angle)) * distance


static func _cord(level:int) -> ArrayMesh:
	var rope := Casting.new()
	var count:int = [96,32,16][level]
	var sides:int = [9,6,4][level]
	var red := Color("f23523")
	var wine := Color("8e1117")
	for i in count:
		var angle := TAU * i / count
		var section := float(mini(i,count-i)) * 24. / count
		var center := _center(angle)
		var tangent := (_center(angle+.023)-_center(angle-.023)).normalized()
		var across := tangent.cross(OUT).normalized()
		var neck := smoothstep(2.22,4.48,section)
		var poll := neck * (.596 + .073 * smoothstep(7.,11.,section))
		var blend := Vector3(1.-neck,neck-poll,poll)
		var crimp := minf(absf(section-2.25),absf(section-7.5))
		for j in sides:
			var a := TAU * j / sides
			var n := across * cos(a) + OUT * sin(a)
			var lay := .5 + .5 * cos(3.*a-TAU*14.*i/count)
			var r := .023 + .004 * lay if level == 0 else .028
			var dye := wine.lerp(red,.23+.77*lay) if level == 0 else Color("e62a1a")
			if crimp < .31:
				dye = Color("ffcc71") if crimp < .1 else Color("a1632c")
				r = .031
			rope.put(center + n * r,n,dye,blend)
		if i > 0:rope.join((i-1)*sides,i*sides,sides)
	rope.join((count-1)*sides,0,sides)
	return rope.finish(false)


static func _bell(level:int) -> ArrayMesh:
	var brass := Casting.new()
	var segments:int = [16,10,6][level]
	# 穿绳钮、两道凸棱、外撇厚唇和可从下方看到的铃舌。
	var ring:int = [6,4,3][level]
	for i in segments:
		var a := TAU * i / segments
		var spoke := Vector3(.42,.0,.9075)*cos(a) + Vector3.UP*sin(a)
		for j in ring:
			var t := TAU * j / ring
			var n := spoke*cos(t) + Vector3(.9075,.0,-.42)*sin(t)
			brass.put(spoke*.027 + n*.0075 - Vector3.UP*.012, n, Color("e4a34b"))
		if i > 0:brass.join((i-1)*ring,i*ring,ring)
	brass.join((segments-1)*ring,0,ring)
	if level == 0:
		brass.turn([Vector2(0,.031),Vector2(.019,.031),Vector2(.024,.04),Vector2(.041,.048),
			Vector2(.053,.061),Vector2(.054,.068),Vector2(.051,.071),Vector2(.054,.098),
			Vector2(.061,.116),Vector2(.067,.12),Vector2(.064,.125),Vector2(.071,.135),
			Vector2(.072,.14),Vector2(.064,.144),Vector2(.046,.106),Vector2(0,.068)],
			["81532c","fac568","97632e","e5a44b","ffdc8a","dd913a","764121","e6a24d",
			"c98531","f9cf71","915621","f3b94c","ffe18c","bd7937","562f1a","2a180d"],segments)
	else:
		brass.turn([Vector2(0,.03),Vector2(.04,.044),Vector2(.056,.069),Vector2(.054,.104),
			Vector2(.074,.135),Vector2(.064,.144),Vector2(0,.071)],
			["835326","e7a344","ffd574","bc752f","ffda76","d99443","482814"],segments)
	brass.turn([Vector2(.007,.066),Vector2(.008,.129),Vector2(.018,.145),Vector2(.014,.158),Vector2(0,.163)],
		["482f21","5a3822","ba7834","e4b05a","563924"],segments)
	return brass.finish(true)
