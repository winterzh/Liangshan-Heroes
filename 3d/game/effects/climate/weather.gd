extends Node3D
## Campaign weather only. There is no timer, particle simulation or per-drop update.
const Map=preload("res://maps/liangshan.gd")
const RAIN=preload("res://effects/climate/rain.gdshader")
const WILLOW=preload("res://effects/climate/willow.gdshader")
const MIST=preload("res://effects/climate/mist.gdshader")
const FIELD=preload("res://effects/wind/wind_field.png")
const DROPS:=[2304,4864,7424]
const LEAVES:=[0,87,138]
const START:=.42
var rain:MultiMeshInstance3D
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
	sites.assign([Vector3(32.,1.18,104.),Vector3(72.,1.39,86.),Vector3(53.,3.23,75.)])

## World origin at the NW sample, X east, Z south. One sample per metre,
## including the last row and column. Negative heights are lake bed.
func setup_region(heights:PackedFloat32Array,size:Vector2i) -> void:
	name="LakeWeather"
	hide()
	if size.x<2 or size.y<2 or heights.size()!=size.x*size.y:
		push_error("Weather needs a complete rectangular grid including its boundary.")
		return
	for part in [rain,willow,banks]:
		if part:
			part.free()
	rain=null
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

func _batch(label:String,shape:Mesh,shader:Shader,count:int) -> MultiMeshInstance3D:
	var mat:=ShaderMaterial.new()
	mat.shader=shader
	# Keep the same transparent order after the user toggles quality during pause.
	mat.render_priority=1 if shader==RAIN else 0
	mat.set_shader_parameter("terrain",terrain)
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

func sync(t:float,night:float,storm:float,wind:float,quality:int) -> void:
	if storm<=START or terrain==null:
		if visible:
			hide()
		return
	var q:=clampi(quality,0,2)
	var air:=Vector4(t,night,smoothstep(START,.94,storm),wind)
	if visible and level==q and air==last:
		return
	if q!=level:
		level=q
		if not rain:
			rain=_batch("SlantRain",QuadMesh.new(),RAIN,DROPS.back())
		rain.multimesh.visible_instance_count=DROPS[q]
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
	rain.material_override.set_shader_parameter("air",air)
	if q>=1:
		willow.material_override.set_shader_parameter("air",air)
	if q==2:
		haze.set_shader_parameter("air",air)
	if not visible:
		show()
