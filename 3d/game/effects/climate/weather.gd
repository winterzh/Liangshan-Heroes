extends Node3D
## Campaign weather only. There is no timer, particle simulation or per-drop update.
const Map=preload("res://maps/liangshan.gd")
const Shelter=preload("res://effects/climate/shelter84.gd")
const CROWN=preload("res://effects/climate/crown84.gdshader")
const RAIN=preload("res://effects/climate/rain.gdshader")
const WILLOW=preload("res://effects/climate/willow.gdshader")
const MIST=preload("res://effects/climate/mist.gdshader")
const FIELD=preload("res://effects/wind/wind_field.png")
const DROPS:=[2304,4864,7424]
const LEAVES:=[0,87,138]
const START:=.42
var rain:MultiMeshInstance3D
var crown: MultiMeshInstance3D
var shelter: Shelter
var soil: ShaderMaterial
var basin_water: ShaderMaterial
var lake_present := true
var liquid := Vector4(-1.,0.,1.,0.)
var willow:MultiMeshInstance3D
var banks:Node3D
var haze:ShaderMaterial
var terrain:ImageTexture
var extent:=Vector2.ZERO
var sites:Array[Vector3]=[]
var level:=-1
var last:=Vector4.ZERO

func setup(world) -> void:
	# Store only the static relief, including the walkable decks and the stone altar.
	var map:Map=world.map
	var chart:=map.surface.duplicate()
	for rect:Rect2i in [Map.BRIDGE,Map.JETTY,Rect2i(Map.WIND-Vector2i.ONE*2,Vector2i.ONE*4)]:
		for z in range(2*rect.position.y,2*rect.end.y+1):
			for x in range(2*rect.position.x,2*rect.end.x+1):
				chart[z*Map.STRIDE+x]=map.ground(Vector2(x,z))
	setup_region(chart,Vector2i(Map.STRIDE,Map.STRIDE))
	bind_surface(world,world.geo.water_mat,world.loess)
	sites.assign([Vector3(32.,1.18,104.),Vector3(72.,1.39,86.),Vector3(53.,3.23,75.)])

## World origin at the NW sample, X east, Z south. One sample per metre,
## including the last row and column. Negative heights are lake bed.
func setup_region(heights:PackedFloat32Array,size:Vector2i) -> void:
	name="LakeWeather"
	hide()
	if size.x<2 or size.y<2 or heights.size()!=size.x*size.y:
		push_error("Weather needs a complete rectangular grid including its boundary.")
		return
	for part in [rain,crown,willow,banks]:
		if part:
			part.free()
	rain=null
	crown=null
	shelter=null
	soil=null
	basin_water=null
	liquid=Vector4(-1.,0.,1.,0.)
	lake_present=true
	willow=null
	banks=null
	haze=null
	level=-1
	extent=Vector2(size-Vector2i.ONE)
	terrain=ImageTexture.create_from_image(Image.create_from_data(size.x,size.y,false,Image.FORMAT_RF,heights.to_byte_array()))
	sites.clear()
	# Pick a low point in each sector. No assumptions about a particular map's lake.
	for anchor:Vector2 in [Vector2(.24,.73),Vector2(.73,.65),Vector2(.46,.29)]:
		var shore:=Vector3(.0,INF,.0)
		for dz in [-.11,.0,.11]:
			for dx in [-.11,.0,.11]:
				var at:=Vector2i(((anchor+Vector2(dx,dz))*extent).round())
				var y:=maxf(.0,heights[at.y*size.x+at.x])
				if y<shore.y:
					shore=Vector3(at.x,y,at.y)
		sites.append(shore+Vector3.UP*1.16)

func bind_surface(village: Node, water: ShaderMaterial, earth: ShaderMaterial = null) -> void:
	lake_present = water != null
	soil = earth
	basin_water = water
	shelter = Shelter.new()
	shelter.setup(extent, village, [earth,water])
	if water:
		var canyon: Variant = water.get_shader_parameter("canyon_lake")
		liquid.y = 1.0 if canyon == true else .0
		var scale_hint: Variant = water.get_shader_parameter("wave_scale")
		if scale_hint != null: liquid.z = maxf(.1,float(scale_hint))

# A tapering, open crown. The vertex shader pushes its irregular lip out under gravity.
func _crown() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 13:
		var plane := Vector2.from_angle(TAU * i / 12.)
		var point := float([.07,.72,.1,.93,.31,.02,.86,.13,.51,.06,.96,.13][i%12])
		for ring in 2:
			surface.set_uv(Vector2(i/12., ring))
			surface.add_vertex(Vector3(plane.x, point, plane.y))
		if i == 0: continue
		for index in [0,1,2,2,1,3]:
			surface.add_index((i-1)*2+index)
	# One tight triangle per ejected bead. The local ray is taken from an actual
	# tooth of the lip and the shader advances its centre along a ballistic path.
	for k in [1, 6, 10]:
		var radial := Vector2.from_angle(TAU * k / 12.)
		var speed := 1. + float(k) * .031
		var vertex := 26 + [1,6,10].find(k)*3
		for uv in [Vector2(-1.,-1.),Vector2(1.,-1.),Vector2(0.,1.)]:
			surface.set_uv(uv)
			surface.add_vertex(Vector3(radial.x, speed, radial.y))
		for j in 3: surface.add_index(vertex + j)
	return surface.commit()


func _batch(label:String,shape:Mesh,shader:Shader,count:int) -> MultiMeshInstance3D:
	var mat:=ShaderMaterial.new()
	mat.shader=shader
	# Keep the same transparent order after the user toggles quality during pause.
	mat.render_priority=1 if shader==RAIN or shader==CROWN else 0
	mat.set_shader_parameter("terrain",terrain)
	if shader == CROWN or shader == RAIN:
		mat.set_shader_parameter("lake_present",lake_present)
		if shelter: mat.set_shader_parameter("rooftops",shelter.texture)
	var batch:=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_custom_data=true
	batch.mesh=shape
	batch.instance_count=count
	var random:=RandomNumberGenerator.new()
	random.seed=7571+count
	for i in count:
		batch.set_instance_transform(i,Transform3D.IDENTITY)
		batch.set_instance_custom_data(i,Color(random.randf(),random.randf(),random.randf(),random.randf()))
	# The shader selects the nearest copies in a stationary, repeating volume.
	batch.custom_aabb=AABB(Vector3(-180.,-32.,-180.),Vector3(extent.x+360.,225.,extent.y+360.))
	var part:=MultiMeshInstance3D.new()
	part.name=label
	part.layers=2
	part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.multimesh=batch
	part.material_override=mat
	add_child(part)
	return part

func _leaf() -> ArrayMesh:
	# A bent lanceolate blade. The two halves meet on a raised central rib.
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 7:
		var u:=j/6.
		var arch:=sin(PI*u)
		var width:=.0004+.017*arch*(1.21-.46*u)
		for k in [-1,0,1]:
			surface.set_uv(Vector2(u,float(k)))
			surface.add_vertex(Vector3((u-.5)*.197,.017*arch-.006*absi(k)*arch,.026*u*u+k*width))
		if j>0:
			for k in 2:
				var base:=(j-1)*3+k
				for m in [0,3,1,1,3,4]:
					surface.add_index(base+m)
	surface.generate_normals()
	return surface.commit()

func _banks() -> void:
	banks=Node3D.new()
	banks.name="ShoreMist"
	add_child(banks)
	haze=ShaderMaterial.new()
	haze.shader=MIST
	haze.set_shader_parameter("eddy",FIELD)
	var sizes:=[Vector3(31.,3.4,12.),Vector3(37.,4.6,14.),Vector3(26.,3.1,10.)]
	for i in sites.size():
		var bank:=FogVolume.new()
		bank.shape=RenderingServer.FOG_VOLUME_SHAPE_ELLIPSOID
		bank.position=sites[i]
		bank.size=sizes[i]*Vector3(minf(1.,extent.x/96.),1.,minf(1.,extent.y/64.))
		bank.material=haze
		banks.add_child(bank)

func sync(t:float,night:float,storm:float,wind:float,quality:int,flow:=-1.) -> void:
	if storm<=START or terrain==null:
		if visible:
			hide()
		return
	var q:=clampi(quality,0,2)
	var air:=Vector4(t,night,smoothstep(START,.94,storm),wind)
	if visible and level==q and air==last and is_equal_approx(flow,liquid.x):
		return
	if q!=level:
		level=q
		if not rain:
			rain=_batch("SlantRain",QuadMesh.new(),RAIN,DROPS.back())
			crown=_batch("ImpactCrowns",_crown(),CROWN,3600)
		var rows := floori(sqrt(float(DROPS[q])*.5))
		rain.multimesh.visible_instance_count=DROPS[q]
		crown.multimesh.visible_instance_count=rows*rows
		for part: MultiMeshInstance3D in [rain,crown]:
			part.material_override.set_shader_parameter("wet_rows",rows)
		if q>=1 and not willow:
			willow=_batch("Willow",_leaf(),WILLOW,LEAVES.back())
		if willow:
			willow.multimesh.visible_instance_count=LEAVES[q]
			willow.visible=q>=1
		if q==2 and not banks:
			_banks()
		if banks:
			banks.visible=q==2
	last=air
	liquid.x = flow
	liquid.w = storm
	if soil: soil.set_shader_parameter("drop_time",t)
	if basin_water: basin_water.set_shader_parameter("drop_time",t)
	for part: MultiMeshInstance3D in [rain,crown]:
		part.material_override.set_shader_parameter("air",air)
		part.material_override.set_shader_parameter("liquid",liquid)
	if q>=1:
		willow.material_override.set_shader_parameter("air",air)
	if q==2:
		haze.set_shader_parameter("air",air)
	if not visible:
		show()
