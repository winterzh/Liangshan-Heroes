extends RefCounted
## Keep the existing material RID. Deployments, fog and weather hold references
## to this material, including through a live switch from Low to High.
const Valley=preload("res://chronicle/terrain/valley_light.gd")
const Ground=preload("res://chronicle/terrain/soil.gdshader")
const BANK="res://chronicle/terrain/soil_low87.gdshader"
const CLEAR="res://chronicle/terrain/soil_dry87.gdshader"
var blend:Shader
var dry:Shader
var current:ShaderMaterial
var original:Shader
const FILE="res://materials/valley/courtyard87-%s.res"

const HALL:="res://chronicle/terrain/soil_hall96.gdshader"
const FIELD:="res://chronicle/terrain/soil_chapter96.gdshader"
const JIANG:="res://chronicle/terrain/soil_jiangzhou93.gdshader"
const MENG:="res://chronicle/terrain/soil_mengzhou90.gdshader"
const FULL_GROUND:=[HALL,FIELD,JIANG,MENG,"res://chronicle/terrain/soil.gdshader"]


# Resolve once from the mesh attributes actually built, before setting any
# values. Packed exercise masks, saved custom charts and editor maps keep the
# flexible shader. All full-size variants use the same vertex positions.
static func landscape(level:String,editable:bool,lanes:bool,packed:bool)->Shader:
	if editable or packed:return Ground
	if lanes:return load(HALL) if level=="skirmish" else Ground
	match level:
		"level2":return load(JIANG)
		"level7":return load(MENG)
		"level1","level3","level4","level5","level6","level8","skirmish_ai":return load(FIELD)
	return Ground


func apply(field:RefCounted,low:bool)->void:
	var surface:=field.material as ShaderMaterial
	if field.level!="skirmish" or not surface or not surface.shader:return
	if not low:
		if surface==current:
			surface.set_shader_parameter("dry_earth87",null)
			surface.set_shader_parameter("dry_slope87",null)
			surface.shader=original
			original=null
			current=null
			dry=null
			blend=null
		return
	if surface.shader.resource_path not in [Ground.resource_path,HALL] or not field.baked_ambient or not field.defense or field.editable:return
	if DesktopHost.mobile or RenderingServer.get_current_rendering_method()!="forward_plus":return
	var rd:=RenderingServer.get_rendering_device()
	if not rd:return
	for format in [RenderingDevice.DATA_FORMAT_BC7_UNORM_BLOCK,RenderingDevice.DATA_FORMAT_BC7_SRGB_BLOCK]:
		if not rd.texture_is_format_supported_for_usage(format,RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT):return
	if not ResourceLoader.exists(FILE%"color") or not ResourceLoader.exists(FILE%"slope"):return
	var dye:=load(FILE%"color") as Texture2D
	var slope:=load(FILE%"slope") as Texture2D
	var key:=Valley.fingerprint(field)
	if not dye or not slope or dye.get_meta("bed","")!=key or slope.get_meta("bed","")!=key:return
	if dye.get_meta("projection",0)!=2 or slope.get_meta("projection",0)!=2:return
	blend=load(BANK) as Shader
	dry=load(CLEAR) as Shader
	if not blend or not dry:return
	current=surface
	original=surface.shader
	surface.shader=blend
	surface.set_shader_parameter("dry_earth87",dye)
	surface.set_shader_parameter("dry_slope87",slope)

func observe(height:float,storm:float,mirror:bool)->void:
	if not current:return
	# Both shaders return the same result across this short hysteresis.
	# Keep the full branch for the zoom transition and for every wet frame.
	var limit:=28.25 if current.shader==dry else 29.
	var clear:bool=height>=limit and storm<=.0 and not mirror and not current.get_shader_parameter("shower_count85")
	var active:=dry if clear else blend
	if current.shader!=active:current.shader=active
