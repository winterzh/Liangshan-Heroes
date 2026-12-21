extends RefCounted
## Desktop pasture, orchard floor, millet and litter use paired MultiMeshes.
## One shader per species, no scene nodes, uniforms or draws per blade.
const SURFACE=preload("res://shaders/meadow77.gdshader")
const SPECIES:={"Grass":0,"Orchard":1,"Millet":2,"Releaf":3}
const FADE:={"Grass":[27.,42.,64.],"Orchard":[22.,37.,57.],
	"Millet":[28.,43.,66.],"Releaf":[22.,37.,57.]}
# 黄泥冈枯草最多，连环马的泥滩次之。未成熟田穗与林荫保留少量青色。
const DRYNESS:={"level1":.96,"level3":.23,"level4":.51,"level7":.29,"level8":.17}
var edges:Dictionary={}
var shades:Dictionary={}
var dry_season:=.0

func setup(close:Dictionary,province:="")->void:
	if OS.has_feature("mobile"):return
	dry_season=float(DRYNESS.get(province,.0))
	var plants:=load("res://models/meadow80.glb").instantiate() as Node
	for key:String in FADE:
		var far_part:=plants.find_child(key+"Edge",true,false) as MeshInstance3D
		var close_part:=plants.find_child(key+"Close",true,false) as MeshInstance3D
		assert(far_part and close_part,"Missing paired grass mesh")
		edges[key]=far_part.mesh
		close[key]=close_part.mesh
	plants.free()

func material(key:String,sight:Texture2D,region:Vector4)->ShaderMaterial:
	if shades.has(key):return shades[key]
	var result:=ShaderMaterial.new()
	result.shader=SURFACE
	result.set_shader_parameter("species",SPECIES[key])
	result.set_shader_parameter("dry_season",dry_season)
	result.set_shader_parameter("region",region)
	if sight:
		result.set_shader_parameter("fog_map",true)
		result.set_shader_parameter("sight",sight)
	shades[key]=result
	return result

func reset(level:int,factor:float)->void:
	for kind:String in shades:
		var surface:ShaderMaterial=shades[kind]
		surface.set_shader_parameter("close_at",7.6*factor-.79)
		surface.set_shader_parameter("fade_at",FADE[kind][level])

# The land is rendered as two triangles per metre. Send the existing reference
# heights once, so the roots follow both halves of the same diagonal. No new
# terrain queries on the CPU while panning, clearing land or issuing orders.
func match_land(heights:PackedFloat32Array,span:Vector2i)->void:
	if shades.is_empty() or heights.size()!=span.x*span.y:return
	var data:=Image.create_from_data(span.x,span.y,false,Image.FORMAT_RF,heights.to_byte_array())
	var slope:=ImageTexture.create_from_image(data)
	for mat:ShaderMaterial in shades.values():
		mat.set_shader_parameter("soil",slope)
		mat.set_shader_parameter("use_soil",true)
