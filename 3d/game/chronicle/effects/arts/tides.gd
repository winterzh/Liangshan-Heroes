extends RefCounted
## 同一道浪从后坡抬起，过峰后向前翻，再向内折出浪唇下的空腔。
## 横截面、离水飞沫共用一张网格，顺流方向与曲率由每次施法决定。
const Craft = preload("res://chronicle/effects/craft.gd")
const Surface = preload("res://chronicle/effects/board_ground.gd")
const Silks = preload("res://chronicle/effects/arts/silks.gd")
const SHADE = preload("res://chronicle/effects/arts/tides.gdshader")
const SECTIONS := 96
const BEADS := 80
const LIMIT := 48
var crest_alpha := 1.
var shelter := .0
const PROFILE := [
	Vector2(-1.,0.), Vector2(-.83,.026), Vector2(-.66,.081), Vector2(-.51,.183),
	Vector2(-.39,.355), Vector2(-.30,.552), Vector2(-.203,.757), Vector2(-.126,.871),
	Vector2(-.046,.956), Vector2(.052,1.), Vector2(.143,.984), Vector2(.221,.922),
	Vector2(.268,.817), Vector2(.285,.681), Vector2(.221,.742), Vector2(.15,.798),
	Vector2(.073,.779), Vector2(.018,.704), Vector2(-.017,.563), Vector2(-.001,.396),
	Vector2(.067,.252), Vector2(.19,.137), Vector2(.379,.069), Vector2(.658,.023),
	Vector2(1.,0.)
]
const DRIP := [Vector3.UP, Vector3.RIGHT, Vector3.BACK, Vector3.LEFT, Vector3.FORWARD, Vector3.DOWN]
var _pool: Craft.Pool
var _paint: ShaderMaterial
var _light
var _field_sun:DirectionalLight3D

static func _form() -> ArrayMesh:
	var points := PackedVector3Array()
	var derivs := PackedVector3Array()
	var paths := PackedVector2Array()
	var sections := PackedVector2Array()
	var faces := PackedInt32Array()
	var stride := PROFILE.size()
	for i in SECTIONS+1:
		var t := float(i)/SECTIONS
		for j in stride:
			var p: Vector2 = PROFILE[j]
			var d: Vector2 = PROFILE[mini(stride-1,j+1)]-PROFILE[maxi(0,j-1)]
			points.append(Vector3(t*2.-1.,p.y,p.x))
			derivs.append(Vector3(d.x,d.y,0.).normalized())
			paths.append(Vector2(t,float(j)/(stride-1)))
			sections.append(p)
	# 浪唇折回时，同一像素可见多层半透明截面。沿整条浪脊依次画
	# 前滩、内壁、背坡和浪唇，避免邻接断面交错压住白沫形成梳齿。
	var layers := range(stride-2,12,-1)
	layers.append_array(range(13))
	for j: int in layers:
		for i in SECTIONS:
			var k := i*stride+j
			faces.append_array(PackedInt32Array([k,k+1,k+stride,k+stride,k+1,k+stride+1]))
	# 每滴在本地高点脱离，六顶点沿速度拉长。长轴和飞行弧线由同一时钟求出。
	for i in BEADS:
		var base := points.size()
		var bias := Vector2(fposmod(.4283+i*.618034,1.),fposmod(.239+i*.754878,1.))
		var u := (i+.13+.74*bias.y)/BEADS
		for corner: Vector3 in DRIP:
			points.append(corner)
			derivs.append(corner)
			paths.append(Vector2(u,2.))
			sections.append(bias)
		for j in 4:
			var a := base+1+j
			var b := base+1+(j+1)%4
			faces.append_array(PackedInt32Array([base,b,a,base+5,a,b]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = derivs
	arrays[Mesh.ARRAY_TEX_UV] = paths
	arrays[Mesh.ARRAY_TEX_UV2] = sections
	arrays[Mesh.ARRAY_INDEX] = faces
	var form := ArrayMesh.new()
	form.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	# 螺旋会越过原始截面的后坡，包围盒须含最远浪脚和最高飞沫。
	form.custom_aabb = AABB(Vector3(-1.36,-2.,-7.),Vector3(2.72,5.,14.))
	return form

func setup(root) -> void:
	_pool = Craft.Pool.new(root,_form(),SHADE,LIMIT)
	_pool.group.name = "Tides"
	_pool.group.extra_cull_margin = 4.
	_paint = _pool.group.material_override as ShaderMaterial
	Surface.bind_surface(_paint,root.stage)
	_paint.set_shader_parameter("grain",Silks._weave())
	_light = root.host.region.lighting
	# 闯关由布景持有定向光，战役由昼夜系统计算太阳方向。
	if _light==null and "field_sun" in root.host:_field_sun=root.host.field_sun

func warmup(room: SubViewport, focus: Vector3) -> void:
	var table := Craft.Pool.new(room,_pool.mesh.mesh,SHADE,1)
	table.group.material_override = _paint
	table.put(focus,Basis.from_scale(Vector3(.74,.46,.53)),Color.WHITE,1.,.19)
	table.commit()

func begin() -> void:
	_pool.count = 0

func commit() -> void:
	if _pool.count>0:
		if is_instance_valid(_light):_paint.set_shader_parameter("sun_dir",_light.solar)
		elif is_instance_valid(_field_sun):_paint.set_shader_parameter("sun_dir",_field_sun.global_basis.z)
	_pool.commit()

# x 轴为半长或半径，y 为峰高，z 为半宽。弯曲量和时间使用实例的完整浮点通道。
func _put(kind: float, at: Vector3, forward: Vector3, span: float, width: float, height: float, bend: float, age: float, seed: float, tint: Color, alpha: float) -> void:
	if minf(width,span)<.01 or alpha<.004:return
	var index := _pool.count
	var frame := Basis(Vector3.UP.cross(forward)*span,Vector3.UP*maxf(.04,height),forward*width)
	_pool.put(at,frame,Color(tint,clampf(alpha,0.,1.) * crest_alpha),kind,age)
	if index<_pool.count:
		_pool.mesh.set_instance_custom_data(index,Color(kind+shelter,age,bend,seed))

func whorl(at: Vector3, first: Vector3, radius: float, width: float, height: float, twist: float, age: float, seed: float, tint: Color, alpha: float) -> void:
	_put(0.,at,first,radius,width,height,twist,age,seed,tint,alpha)

func breaker(at: Vector3, forward: Vector3, span: float, width: float, height: float, bow: float, age: float, seed: float, tint: Color, alpha: float) -> void:
	_put(1.,at,forward,span,width,height,bow,age,seed,tint,alpha)

func crescent(at: Vector3, forward: Vector3, radius: float, half_angle: float, width: float, height: float, age: float, seed: float, tint: Color, alpha: float) -> void:
	_put(5.,at,forward,radius,width,height,half_angle,age,seed,tint,alpha)

func surge(at: Vector3, radius: float, width: float, height: float, age: float, seed: float, tint: Color, alpha: float) -> void:
	_put(2.,at,Vector3.BACK,radius,width,height,0.,age,seed,tint,alpha)

# 浅流绕开涡心。漏斗另有下陷水眼和向内飞转的漩线。
func eddy(at: Vector3, first: Vector3, radius: float, height: float, funnel: bool, age: float, seed: float, tint: Color, alpha: float) -> void:
	_put(4. if funnel else 3.,at,first,radius,radius,height,0.,age,seed,tint,alpha)
