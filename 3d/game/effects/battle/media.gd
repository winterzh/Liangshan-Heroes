extends RefCounted
## Per-scene reusable render resources. The one static field feeds smoke, foam and sparks.
var noise:ImageTexture3D
var height:ImageTexture
var vision:ImageTexture
var surface:ShaderMaterial
var wave_time:=.0

func setup(map,mask:ImageTexture) -> void:
	vision=mask
	var chart:PackedFloat32Array=map.surface.duplicate()
	for region:Rect2i in [map.BRIDGE,map.JETTY,Rect2i(map.WIND-Vector2i.ONE*2,Vector2i.ONE*4)]:
		for z in range(region.position.y*2,region.end.y*2+1):
			for x in range(region.position.x*2,region.end.x*2+1):
				chart[z*map.STRIDE+x]=map.ground(Vector2(x,z))
	var heights:=Image.create_from_data(map.STRIDE,map.STRIDE,false,Image.FORMAT_RF,chart.to_byte_array())
	height=ImageTexture.create_from_image(heights)
	var rng:=RandomNumberGenerator.new()
	rng.seed=933441
	var slices:Array[Image]=[]
	var data:=PackedByteArray()
	data.resize(32*32*4)
	for z in 32:
		for pos in range(0,data.size(),4):
			data.encode_u32(pos,rng.randi())
		slices.append(Image.create_from_data(32,32,false,Image.FORMAT_RGBA8,data))
	noise=ImageTexture3D.new()
	var result:=noise.create(Image.FORMAT_RGBA8,32,32,32,false,slices)
	if result!=OK:
		push_error("Cannot allocate the battle turbulence field: "+error_string(result))

static func paint(shader:Shader,parameters:Dictionary={}) -> ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=shader
	for key in parameters:
		mat.set_shader_parameter(key,parameters[key])
	return mat

static func batch(mesh:Mesh,mat:Material,count:int,colours:=false,reflect:=false) -> MultiMeshInstance3D:
	var part:=MultiMeshInstance3D.new()
	part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.layers=1 if reflect else 2
	part.multimesh=MultiMesh.new()
	var multi:=part.multimesh
	multi.transform_format=MultiMesh.TRANSFORM_3D
	multi.use_custom_data=true
	multi.use_colors=colours
	multi.mesh=mesh
	multi.instance_count=count
	multi.visible_instance_count=0
	part.material_override=mat
	return part

static func particles(amount:int,process_shader:ShaderMaterial,fragment:ShaderMaterial,extent:AABB) -> GPUParticles3D:
	var ps:=GPUParticles3D.new()
	ps.visibility_aabb=extent
	ps.local_coords=true
	ps.process_material=process_shader
	ps.use_fixed_seed=true
	ps.seed=37202
	ps.explosiveness=1.
	ps.lifetime=10.
	ps.amount=amount
	ps.fixed_fps=0
	ps.interpolate=false
	ps.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ps.emitting=true
	var mesh:=QuadMesh.new()
	mesh.size=Vector2.ONE*2.
	mesh.material=fragment
	ps.draw_pass_1=mesh
	return ps

static func lamp(color:Color,radius:float) -> OmniLight3D:
	var glow:=OmniLight3D.new()
	glow.light_color=color
	glow.light_energy=0.
	glow.light_volumetric_fog_energy=.61
	glow.omni_range=radius
	glow.omni_attenuation=1.35
	glow.shadow_enabled=false
	return glow
