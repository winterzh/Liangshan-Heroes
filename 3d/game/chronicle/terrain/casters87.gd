extends RefCounted
## Submit the original mesh to the shadow atlas with just its position math.
## A second instance RID refers to the same mesh / MultiMesh, so the renderer
## keeps the original LOD choice, plot edits, wind and all four cascades.
const WOOD=preload("res://shaders/wood.gdshader")
const LEAF=preload("res://shaders/leaf.gdshader")
const SOLID=preload("res://shaders/leaf_solid81.gdshader")
const TIMBER=preload("res://shaders/timber_cast87.gdshader")
const CANOPY=preload("res://shaders/canopy_cast87.gdshader")
const Crown=preload("res://scripts/crown77.gd")
const CommandMaple=preload("res://chronicle/terrain/command_maple87.gd")
const Canopy=preload("res://scripts/canopy.gd")
var timber:=ShaderMaterial.new()
var foliage:Dictionary[ShaderMaterial,ShaderMaterial]={}
var links:Array[Link]=[]

# A plain Node3D inherits changes to the gate hinges, terrain and visibility.
# It never enters a GeometryInstance traversal, hit test or actor pick.
class Link extends Node3D:
	var source:GeometryInstance3D
	var material:ShaderMaterial
	var shadow:RID
	var shared:RID
	var enabled:=true
	var active:=false
	func _enter_tree()->void:
		source=get_parent() as GeometryInstance3D
		shared=source.get_base()
		shadow=RenderingServer.instance_create2(shared,get_world_3d().scenario)
		RenderingServer.instance_set_visible(shadow,false)
		RenderingServer.instance_geometry_set_material_override(shadow,material.get_rid())
		RenderingServer.instance_geometry_set_cast_shadows_setting(shadow,RenderingServer.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
		RenderingServer.instance_set_transform(shadow,global_transform)
		set_notify_transform(true)
		source.set_meta(Crown.CASTER,self)
		refresh()

	func _notification(what:int)->void:
		if not shadow.is_valid():return
		if what==NOTIFICATION_TRANSFORM_CHANGED:
			RenderingServer.instance_set_transform(shadow,global_transform)
		elif what==NOTIFICATION_VISIBILITY_CHANGED:
			RenderingServer.instance_set_visible(shadow,active and is_visible_in_tree())

	func refresh()->void:
		if not shadow.is_valid():return
		# A fading crown uses two complementary masks. Let both original
		# materials draw until the last paired frame, even on a paused map.
		if not enabled or source.has_meta(Crown.LINK) or source.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
			restore()
			return
		if source.get_base()!=shared:
			shared=source.get_base()
			RenderingServer.instance_set_base(shadow,shared)
		RenderingServer.instance_set_layer_mask(shadow,source.layers)
		RenderingServer.instance_set_custom_aabb(shadow,source.custom_aabb)
		RenderingServer.instance_set_extra_visibility_margin(shadow,source.extra_cull_margin)
		RenderingServer.instance_geometry_set_lod_bias(shadow,source.lod_bias)
		RenderingServer.instance_geometry_set_visibility_range(shadow,source.visibility_range_begin,
			source.visibility_range_end,source.visibility_range_begin_margin,
			source.visibility_range_end_margin,source.visibility_range_fade_mode as RenderingServer.VisibilityRangeFadeMode)
		# Leave the scene property intact. Paired crowns copy it when a
		# transition begins. Only override the submission in the server.
		RenderingServer.instance_geometry_set_cast_shadows_setting(source.get_instance(),RenderingServer.SHADOW_CASTING_SETTING_OFF)
		active=true
		RenderingServer.instance_set_visible(shadow,is_visible_in_tree())

	func restore()->void:
		if not active:return
		active=false
		RenderingServer.instance_set_visible(shadow,false)
		if is_instance_valid(source):
			RenderingServer.instance_geometry_set_cast_shadows_setting(source.get_instance(),source.cast_shadow as RenderingServer.ShadowCastingSetting)

	func _exit_tree()->void:
		restore()
		if is_instance_valid(source):source.remove_meta(Crown.CASTER)
		if shadow.is_valid():
			RenderingServer.free_rid(shadow)
			shadow=RID()

func install(stage:Node3D,materials:Dictionary)->void:
	timber.shader=TIMBER
	var stands:Dictionary={}
	for kind in Canopy.TREES:
		if materials.has(kind):stands[materials[kind]]=true
	for shape:GeometryInstance3D in stage.find_children("*","GeometryInstance3D",true,false):
		if not shape is MeshInstance3D and not shape is MultiMeshInstance3D:continue
		if shape.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_ON or not shape.get_base().is_valid():continue
		if shape is MeshInstance3D and (shape.skin or shape.get_blend_shape_count()>0):continue
		if shape.has_meta(Crown.CASTER) or shape.material_overlay or shape.transparency>0.:continue
		if shape.visibility_parent or shape.ignore_occlusion_culling:continue
		var mat:=shape.material_override as ShaderMaterial
		if not mat or mat.next_pass:continue
		var caster:ShaderMaterial
		if mat.shader==WOOD:
			var trim:Variant=shape.get_instance_shader_parameter(&"joinery_range")
			if trim is Vector4 and trim.w>0.:continue
			caster=timber
		elif (shape is MultiMeshInstance3D or shape is CommandMaple) and (mat.shader==LEAF or mat.shader==SOLID):
			if shape.has_meta(Crown.CUTOUT):mat=shape.get_meta(Crown.CUTOUT)
			if not stands.has(mat) or mat.get_shader_parameter("shore_limit80") or mat.get_shader_parameter("lilypad"):continue
			var value:Variant=mat.get_shader_parameter("softness")
			if not value is float:continue
			if not foliage.has(mat):
				var branch:=ShaderMaterial.new()
				branch.shader=CANOPY
				for key in [&"softness",&"wind",&"air_time"]:
					var val:Variant=mat.get_shader_parameter(key)
					if val!=null:branch.set_shader_parameter(key,val)
				var softness:=float(value)
				var twisting:bool=mat.get_shader_parameter("fog_map")==true and not mat.get_shader_parameter("survey_woods") and softness>.041 and softness<.102
				branch.set_shader_parameter("seasonal_motion",twisting)
				foliage[mat]=branch
				materials["WindCast87_"+str(foliage.size())]=branch
			caster=foliage[mat]
		else:continue
		var link:=Link.new()
		link.material=caster
		shape.add_child(link)
		links.append(link)

func refresh()->void:
	for link in links:
		if is_instance_valid(link):link.refresh()
