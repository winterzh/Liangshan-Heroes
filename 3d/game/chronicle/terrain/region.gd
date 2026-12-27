extends Node3D
## Campaign view. All gameplay remains in the chart's 32-unit cells.
const Land=preload("res://chronicle/terrain/landform.gd")
const Landscape=preload("res://scripts/landscape.gd")
const Lighting=preload("res://scripts/lighting.gd")
const Reflection=preload("res://scripts/reflection.gd")
const Ranges=preload("res://scripts/ranges.gd")
const Weather=preload("res://effects/climate/weather.gd")
const Sightlines=preload("res://chronicle/terrain/sightlines.gd")
const Settlements=preload("res://chronicle/terrain/settlements.gd")
const Draft=preload("res://chronicle/terrain/defense_plan.gd")
const Flora=preload("res://chronicle/terrain/flora.gd")
const Litter81=preload("res://chronicle/terrain/litter81.gd")
const Banks=preload("res://chronicle/terrain/banks.gd")
const WOOD=preload("res://shaders/wood.gdshader")
const FLAG=preload("res://shaders/flag.gdshader")
const Horizon=preload("res://chronicle/terrain/horizon77.gd")
const Groves=preload("res://scripts/grove_culling.gd")
var groves:Groves
const TreeDepth=preload("res://chronicle/terrain/tree_depth81.gd")
var tree_depth:TreeDepth
const Casters=preload("res://chronicle/terrain/casters87.gd")
var casters:Casters
var lake_gap:=preload("res://chronicle/terrain/lake_gap87.gd").new()
const GroundDepth=preload("res://chronicle/terrain/ground_depth87.gd")
var ground_depth:GroundDepth
const CommandMaple=preload("res://chronicle/terrain/command_maple87.gd")
var court_maple:CommandMaple
var soil_chart:=preload("res://chronicle/terrain/soil_chart87.gd").new()
const Cover84=preload("res://chronicle/terrain/groundcover84.gd")
var cover84:Cover84
var divide:Horizon
var field:Land
var camera:Camera3D
var geo:Landscape
var climate:Weather
var lake_air
var lighting:Lighting
var mirror:Reflection
var relief:MeshInstance3D
var sun:DirectionalLight3D
var bounce:OmniLight3D
var veil_light:DirectionalLight3D
var settlement:Settlements
var harbour
var draft:Draft
var sightlines:=Sightlines.new()
var weather_env:WorldEnvironment
var quality:=1
var look_at_point:=Vector3.ZERO
var _seen_focus:Dictionary[ShaderMaterial,Vector3]={}
var wood:ShaderMaterial
var hull:ShaderMaterial
var _relief_surfaces:Array[ShaderMaterial]=[]
var cloth:Array[ShaderMaterial]=[]
var extent:=Vector2.ZERO
var clouds:=preload("res://chronicle/terrain/cloud_cover.gd").new()
var active:=false
var last_air:=Vector4(-1.,-1.,-1.,-1.)
var motion:=preload("res://chronicle/terrain/surface_motion.gd").new()
var last_flash:=-1.
var last_pose:=Vector3.ZERO
var last_effects:=true
var last_range:=-1.
# The chart's triangles do not deform. Several characters, targeting overlays
# and both ends of a health bar can request the same exact point in one frame.
var _surface:Dictionary[Vector2,Vector3]={}

func ground(meters:Vector2) -> float:
	# At the defence lake the clickable surface is the visible waterline,
	# not the submerged basin. Boats and shoreline orders share this ray.
	var y:=field.ground(meters)
	return maxf(.0,y) if field.defense else y

func normal_at(meters:Vector2) -> Vector3:
	return field.normal_at(meters)

func world(p:Vector2,ship:=false) -> Vector3:
	if not ship and _surface.has(p):return _surface[p]
	var meters:=p/Land.SCALE
	if ship:return Vector3(meters.x,0.,meters.y)
	var result:=Vector3(meters.x,ground(meters),meters.y)
	if _surface.size()>=4096:_surface.clear()
	_surface[p]=result
	return result

func _daylight() -> void:
	var env:=Environment.new()
	var sky:=ShaderMaterial.new()
	sky.shader=preload("res://shaders/scroll_sky.gdshader")
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	env.sky.sky_material=sky
	env.sky.radiance_size=Sky.RADIANCE_SIZE_64
	env.fog_enabled=true
	env.fog_mode=Environment.FOG_MODE_DEPTH
	env.fog_density=.95
	weather_env=WorldEnvironment.new()
	weather_env.environment=env
	add_child(weather_env)
	sun=DirectionalLight3D.new()
	sun.shadow_enabled=true
	sun.directional_shadow_blend_splits=true
	add_child(sun)
	lighting=Lighting.new()
	lighting.setup(env,sun,camera)
	if field.defense:lighting.valley(extent)
	bounce=OmniLight3D.new()
	bounce.omni_range=6.28
	bounce.light_volumetric_fog_energy=.0
	bounce.light_specular=.032
	bounce.light_cull_mask=4
	bounce.hide()
	add_child(bounce)
	# 天幕的冷色漫射来自太阳对侧，沿人物所在的第 3 层补入树下衣褶。
	# 不随视角旋转、不向地形、反射天空、雾或光照烘焙叠加能量。
	if not Engine.get_main_loop().has_meta(&"bake_valley80"):
		veil_light=DirectionalLight3D.new()
		veil_light.name="ClothSkylight"
		veil_light.light_cull_mask=4
		veil_light.sky_mode=DirectionalLight3D.SKY_MODE_LIGHT_ONLY
		veil_light.light_volumetric_fog_energy=.0
		veil_light.light_specular=.087
		veil_light.light_indirect_energy=.0
		veil_light.shadow_enabled=false
		veil_light.light_energy=.0
		add_child(veil_light)

func _apply_relief(enabled:bool)->void:
	for surface in _relief_surfaces:
		surface.set_shader_parameter("deep_relief",enabled)

func _gallery_relief()->void:
	# 图鉴展台没有战场光照控制器。独立地形工具也能在无设置节点时加载。
	if not is_inside_tree():return
	var settings:=get_node_or_null("/root/Settings")
	if not settings:return
	if not settings.settings_applied.is_connected(_gallery_relief):
		settings.settings_applied.connect(_gallery_relief)
	_apply_relief(Lighting.Profile.resolve(settings.graphics.relief,true))

func _material(shader:Shader,fog:Texture2D) -> ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=shader
	mat.set_shader_parameter("sight",fog)
	mat.set_shader_parameter("chart_extent",extent)
	if shader==WOOD:
		mat.set_shader_parameter("grain",preload("res://materials/hill_grain.png"))
		mat.set_shader_parameter("rock_data",preload("res://materials/granite.png"))
		mat.set_shader_parameter("wood_data",preload("res://materials/heartwood.png"))
		mat.set_shader_parameter("planking",preload("res://materials/ground126_pine.png"))
		if not DesktopHost.mobile:
			_relief_surfaces.append(mat)
			if active:
				# 车械和挑担在战场首次应用画质后才创建。
				mat.set_shader_parameter("deep_relief",lighting.relief_enabled)
			elif not lighting:_gallery_relief()
	return mat

func _lakeside() -> void:
	# Preserve each stem's origin, rotation, metadata and harvesting cell.
	# Replace the two geometries before any settlement or resource is built.
	geo.canopy.setup()
	var libraries:=["pines79","broadleaf79","court_maple79"] if DesktopHost.mobile else ["court_maple79"]
	for library in libraries:
		var source:Node=(load("res://models/%s.glb"%library) as PackedScene).instantiate()
		for mesh:MeshInstance3D in source.find_children("*","MeshInstance3D",true,false):
			var kind:=String(mesh.name)
			if kind.ends_with("Near"):
				geo.canopy.library[kind.trim_suffix("Near")]=mesh.mesh
			else:
				geo.library[kind]=mesh.mesh
		source.free()

func setup(chart,level_id:String,eye:Camera3D,fog:Texture2D,quality_level:int,gate=null) -> void:
	assert(is_inside_tree() and not active)
	_surface.clear()
	field=Land.new()
	field.editable=Settlements.ScenarioDecor.requested(chart)
	field.setup(chart,level_id)
	if gate:await gate.checkpoint(50,"勘定地形")
	extent=field.extent
	camera=eye
	_daylight()
	wood=_material(WOOD,fog)
	hull=_material(WOOD,fog)
	hull.set_shader_parameter("hull",true)
	for hue:Color in [Color("a1432d"),Color("236864"),Color("ac8245")]:
		var banner:=_material(FLAG,fog)
		banner.set_shader_parameter("dye",hue)
		cloth.append(banner)
	geo=Landscape.new()
	geo.name="地物"
	add_child(geo)
	geo.load_library("village")
	geo.load_library("harbour")
	if gate:await gate.checkpoint(52,"铺设村镇与渡口")
	geo.canopy.province="skirmish" if field.defense else field.level
	if not DesktopHost.mobile:
		geo.canopy.setup()
		geo.library.merge(geo.canopy.base_meshes,true)
	if field.defense:_lakeside()
	if not DesktopHost.mobile:
		geo.load_library("escarpment79")
		geo.rock_shader=preload("res://shaders/escarpment77.gdshader")
	geo.sight=fog
	geo.chunk_size=22.
	geo.forest_cells=field.defense or not DesktopHost.mobile
	geo.map_rect=Vector4(.0,.0,extent.x,extent.y)
	geo.terrain_map=field.depth
	geo.architecture=_material(WOOD,fog)
	geo.architecture.set_shader_parameter("block",true)
	settlement=Settlements.new()
	settlement.name="街市与村寨"
	add_child(settlement)
	settlement.sightlines=sightlines
	if gate:await gate.checkpoint(55,"铺设村镇与渡口")
	await settlement.setup(field,geo,chart,wood,hull,cloth,gate)
	if gate:await gate.checkpoint(59,"铺设村镇与渡口")
	if field.exercise_shore:
		harbour=load("res://chronicle/exercise/harbour.gd").new()
		add_child(harbour)
		harbour.populate(self,field.exercise_shore)
	if field.defense:
		draft=Draft.new()
		draft.name="营造预览"
		add_child(draft)
		draft.setup(self)
	if field.editable and not DesktopHost.mobile:
		preload("res://chronicle/terrain/ridge80.gd").note_author(self)
	if gate:await gate.checkpoint(61,"栽植林木")
	if not harbour:Flora.new().plant(field,geo,settlement.keep_clear)
	if field.level=="level7" and not field.editable:Settlements.WineRoad.plant(settlement)
	if settlement.defense and settlement.defense.expanded:
		Banks.new().plant(field,geo,settlement.keep_clear)
	if gate:await gate.checkpoint(65,"栽植林木")
	if field.defense:
		preload("res://chronicle/terrain/north_wood79.gd").dress(self)
		preload("res://chronicle/terrain/rock_garden79.gd").settle(self)
	elif not harbour and not DesktopHost.mobile:
		preload("res://chronicle/terrain/ridge80.gd").settle(self)
	if gate:await gate.checkpoint(67,"生成草石与远山")
	preload("res://chronicle/terrain/marsh90.gd").new().settle(field,geo)
	var contacts:=preload("res://chronicle/terrain/contact79.gd").new()
	if settlement.defense:
		preload("res://chronicle/terrain/meadow84.gd").plant(self,chart)
	if not harbour:
		preload("res://chronicle/terrain/sward91.gd").new().sow(self)
		if not field.editable:preload("res://chronicle/terrain/subplots93.gd").partition(geo)
	if settlement.defense:
		settlement.defense.plots.capture(geo,field)
		contacts.capture(field,geo,settlement.defense.plots)
		preload("res://chronicle/terrain/thicket79.gd").plant(self,chart)
	elif not harbour:
		contacts.capture(field,geo,null)
		preload("res://chronicle/terrain/underwood80.gd").dress(self,chart)
	if gate:await gate.checkpoint(70,"生成草石与远山")
	if not harbour:Litter81.dress(self,chart)
	if gate:await gate.checkpoint(72,"生成草石与远山")
	var origin:=Vector3(extent.x*.5,0.,extent.y*.5)
	if not harbour:
		var scale_factor:=maxf(.582,extent.length()/168.)
		if DesktopHost.mobile:
			Ranges.build(geo,origin,scale_factor)
		else:
			divide=Horizon.new()
			lighting.sky.set_shader_parameter("mountain_air",1.)
			Ranges.build(geo,origin,scale_factor,Horizon.shoulders)
			divide.install(geo,origin,scale_factor,camera)
	if gate:await gate.checkpoint(74,"生成草石与远山")
	geo.finish()
	if gate:await gate.checkpoint(77,"渲染水面与光影")
	if field.defense:
		for key in geo.materials:
			var dye:ShaderMaterial=geo.materials[key]
			if dye.shader==Landscape.LEAVES:dye.set_shader_parameter("survey_woods",true)
	if not DesktopHost.mobile:
		for kind in ["Crag","Stone"]:
			if geo.materials.has(kind):
				geo.materials[kind].set_shader_parameter("quarry_beds",true)
				geo.materials[kind].set_shader_parameter("ridge_climate",geo.get_meta("ridge_climate",Vector3.ZERO))
	if field.level=="wind_exercise" and harbour and not DesktopHost.mobile:
		groves=Groves.new()
		groves.partition(geo,false)
	geo.canopy.meadow.match_land(field.heights,field.size)
	if settlement.defense:
		settlement.defense.plots.connect_batches(geo)
		var herbs:=Flora.Groundcover.material(fog,extent)
		geo.materials["Groundcover"]=herbs
		if geo.draw_stats.has(Banks.KIND):
			geo.materials[Banks.KIND]=Flora.Groundcover.material(fog,extent)
		for patch:MultiMeshInstance3D in geo.patches:
			var kind:=String(patch.name).get_slice("_",0)
			if geo.canopy.meadow.edges.has(kind):continue
			if kind in Flora.Groundcover.LAYERS or kind==Banks.KIND:
				patch.material_override=geo.materials[Banks.KIND] if kind==Banks.KIND else herbs
				patch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			elif kind in ["Boardwalk","Moorage","Trail","StoneFoot"]:
				geo.joinery.Craft.reskin(patch,draft.decking)
			elif kind in ["Rig","Supplies","Timber"]:
				geo.joinery.Craft.reskin(patch,wood)
	if not field.defense and field.humid and field.outer and not DesktopHost.mobile:
		field.basin.campaign93=not field.editable
		# The editor's lake can reflect even in an unexplored cell. Only a
		# proof over the entire surface can suspend its full-quality mirror.
		field.basin.dry_only=true
	if (field.defense or field.basin.dry_only) and not DesktopHost.mobile:
		field.basin.capture_horizon=true
	relief=field.mesh(fog)
	if gate:await gate.checkpoint(80,"渲染水面与光影")
	preload("res://chronicle/terrain/soil80.gd").bind(field)
	if field.material is ShaderMaterial:
		field.material.set_shader_parameter("track_bed81",preload("res://materials/track81.png"))
		field.material.set_shader_parameter("track_ready81",true)
	contacts.bind(field)
	if settlement.defense:
		preload("res://chronicle/terrain/trail79.gd").bind(field)
	add_child(relief)
	if field.hill_shape and camera and camera.is_inside_tree() and not Engine.get_main_loop().has_meta(&"bake_valley80"):
		ground_depth=GroundDepth.new()
		ground_depth.install(relief,field.hill_shape,camera,field.basin)
	if gate:await gate.checkpoint(83,"渲染水面与光影")
	if DesktopHost.mobile:
		_relief_surfaces.assign([wood,hull,geo.architecture])
	elif draft:
		# 关门、受损建筑和栈道各自保留独立的视野与损毁材质。
		_relief_surfaces.append_array([draft.gate_timber,draft.scarred,draft.decking])
	_relief_surfaces.append(field.material)
	if field.humid:
		geo.water(maxf(88.,extent.length()*1.56),0.,extent*.5,1.)
		mirror=Reflection.new()
		add_child(mirror)
		mirror.setup(camera,geo.lake,geo.water_mat)
		if field.defense:
			geo.water_mat.set_shader_parameter("veil_reflections",true)
			mirror.use_horizon(weather_env.environment)
		if field.basin_depth:
			if contacts.atlas:
				geo.water_mat.set_shader_parameter("water_roots90",contacts.atlas)
				geo.water_mat.set_shader_parameter("water_roots_visible90",true)
			if geo.materials.has("Lotus"):geo.materials["Lotus"].set_shader_parameter("swell90",true)
			geo.water_mat.set_shader_parameter("canyon_lake",true)
			if field.basin.capture_horizon:field.basin.bind_horizon(relief,geo.lake)
			geo.water_mat.set_shader_parameter("basin_margin",float(Land.BASIN_MARGIN))
			geo.water_mat.set_shader_parameter("basin_depth",field.basin_depth)
	climate=Weather.new()
	add_child(climate)
	climate.setup_region(field.heights,field.size)
	climate.bind_surface(settlement,geo.water_mat,field.material)
	lake_air=preload("res://chronicle/terrain/lake_air79.gd").install(self)
	if not harbour and lighting.forward and not Engine.get_main_loop().has_meta(&"bake_valley80"):
		tree_depth=TreeDepth.new()
		tree_depth.install(geo)
		if field.defense and settlement.defense and not DesktopHost.mobile and (not mirror or mirror.level==0.):
			cover84=Cover84.new()
			cover84.capture(geo,settlement.defense.plots)
	clouds.setup(self)
	active=true
	set_quality(quality_level)

func set_landmarks(points:PackedVector3Array) -> void:
	# Positions have already passed the host's visibility checks, at chest height.
	sightlines.replace(points)

func set_story_object_state(key:String,value:String) -> void:
	if is_instance_valid(settlement):
		settlement.set_story_object_state(key,value)

func set_quality(value:int) -> void:
	quality=clampi(value,0,2)
	if not active:
		return
	if groves:groves.reset()
	geo.canopy.reset(quality)
	Litter81.set_quality(geo,quality)
	geo.joinery.set_quality(quality)
	soil_chart.apply(field,quality==0)
	var economical:=quality==0 and lighting.forward and not DesktopHost.mobile
	get_viewport().mesh_lod_threshold=3.31 if economical else [2.7,1.56,1.04][quality]
	lighting.set_quality(quality)
	_apply_relief(lighting.relief_enabled)
	if mirror:
		# An unbounded viewport must never sample an older restricted image.
		if lake_gap.target.is_valid():
			lake_gap.restore()
			mirror.last_size=Vector2i.ZERO
		mirror.active=lighting.reflection_enabled
		mirror.throttle=2 if quality==1 else 1
		mirror.configure(404 if quality==1 else 670)
		geo.water_mat.set_shader_parameter("mirrored",mirror.active)
	if field.defense:geo.materials["Groundcover"].set_shader_parameter("fade_at",[22.,37.,57.][quality])
	if geo.materials.has(Banks.KIND):geo.materials[Banks.KIND].set_shader_parameter("fade_at",Banks.FADE[quality])
	for item in geo.patches:
		var kind:=String(item.name).get_slice("_",0)
		# 水草整簇以真实茎叶投影。沿用水面批次的固定可视范围和材质的距离渐隐，
		# 不因近景切换而切断影子。保留移动端已有投影策略。
		if kind in ["Bulrush","Reeds","Lotus","BankSedge","Sedge"] and not DesktopHost.mobile:
			if field.defense or kind in ["Reeds","Lotus"]:
				item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED if quality==2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if geo.canopy.meadow.edges.has(kind):
			# The renderer measures the batch centre, the shader each root.
			# Allow the half diagonal of a 22 m patch plus terrain relief.
			item.visibility_range_end=geo.canopy.meadow.FADE[kind][quality]+17.
		elif kind in Flora.Groundcover.LAYERS:
			# Same 22 m tiles as meadow80. A blade at the near corner
			# still needs to finish its own fade when the batch centre is farther away.
			item.visibility_range_end=[22.,37.,57.][quality]+17.
		elif kind==Banks.KIND:
			# Keep the outermost root in a 22 m patch alive until its own fade completes.
			item.visibility_range_end=Banks.FADE[quality]+17.
		elif kind in ["Grass","Lotus","Millet","Reeds"]:
			var reach:float=[38.,57.,83.][quality] if kind=="Reeds" else [28.,43.,66.][quality]
			var leaf:=item.material_override as ShaderMaterial
			if leaf and leaf.shader==Landscape.LEAVES:
				# Begin after the old draw limit. Allow the last bent blade
				# in a shore patch to disappear before the GPU drops the batch.
				leaf.set_shader_parameter("shore_limit80",reach)
				item.visibility_range_end=reach+8.+item.get_aabb().size.length()*.5+1.45
			else:item.visibility_range_end=reach+17.
		elif kind in ["PineInk","WillowInk","MapleInk"]:
			item.lod_bias=[.23,.47,.76][quality]
	if settlement and settlement.scenery_plan:
		preload("res://chronicle/terrain/scenario_plant80.gd").set_quality(geo,quality)
	if cover84:cover84.reset()
	if casters:casters.refresh()
	last_air=Vector4(-1.,-1.,-1.,-1.)

func _focus_material(mat:ShaderMaterial,point:Vector3)->void:
	sightlines.apply(mat)
	# Avoid uploading the same uniforms again when only air and waves move.
	if _seen_focus.get(mat,Vector3.INF)!=point:
		_seen_focus[mat]=point
		mat.set_shader_parameter("focus",point)

func sync(t:float,focus:Vector3,wind:float,storm:float,night:float,flash:float,pose:=Vector3.ZERO,effects:=true,motion_time:=-1.) -> void:
	if not active:
		return
	look_at_point=focus
	var eye:=camera.global_position
	var distance:=eye.distance_to(focus)
	lighting.focus(distance,true)
	if ground_depth:ground_depth.observe(camera)
	if soil_chart.current:soil_chart.observe(eye.y,storm,lighting.reflection_enabled)
	if is_instance_valid(court_maple):
		court_maple.observe(eye,quality==0 and lighting.forward and not DesktopHost.mobile)
	if field.defense:lighting.track_clouds(eye)
	if groves:groves.observe(camera,.0,false,geo.canopy.distance_factor)
	geo.canopy.observe(eye)
	var animated:=motion_time if motion_time>=0. else t
	var moving:=motion.advance(animated,wind)
	var air:=Vector4(t,wind,storm,night)
	var changed:=last_air!=air or not is_equal_approx(last_flash,flash) or pose!=last_pose or effects!=last_effects
	var range_changed:=absf(distance-last_range)>.03
	if changed or range_changed:
		_apply_sun(t,night,storm,flash,pose,effects)
		# Include sub-3 cm motion when the moving air would have refreshed
		# the original lens cone. Leave it untouched when only air changes.
		range_changed=distance!=last_range
		last_range=distance
	if range_changed:
		wood.set_shader_parameter("lens_range80",distance)
		for flag_mat:ShaderMaterial in cloth:flag_mat.set_shader_parameter("lens_range80",distance)
		geo.architecture.set_shader_parameter("lens_range80",distance)
		if geo.materials.has("Courtyard79"):
			geo.materials["Courtyard79"].set_shader_parameter("lens_range80",distance)
		if geo.materials.has("Armstand79"):
			geo.materials["Armstand79"].set_shader_parameter("lens_range80",distance)
		if geo.materials.has("Ale90"):
			geo.materials["Ale90"].set_shader_parameter("lens_range80",distance)
		if geo.materials.has("Vendors90"):
			geo.materials["Vendors90"].set_shader_parameter("lens_range80",distance)
		if settlement.defense:
			for cloth in settlement.defense.standards.fabrics:
				cloth.set_shader_parameter("lens_range80",distance)
		if draft:
			draft.gate_timber.set_shader_parameter("lens_range80",distance)
			draft.scarred.set_shader_parameter("lens_range80",distance)
	if lake_air:lake_air.sync(animated,night,storm,lighting.solar,lighting.env.volumetric_fog_enabled)
	bounce.visible=quality>0 and distance<18.
	if bounce.visible:
		# Reflected light comes from the lit paving near the unit. Orbiting
		# the camera no longer drags a bright highlight across the face.
		var ground_side:=(lighting.solar*Vector3(1,0,1)).normalized()
		var foot:=focus-ground_side*2.04
		foot.y=ground(Vector2(foot.x,foot.z))+.67
		bounce.position=foot
		bounce.light_color=Color("edc299").lerp(Color("9cbbd5"),clampf(night+storm*.58,0.,1.))
		bounce.light_energy=.69*(1.-night*.84)*(1.-storm*.51)*(1.-smoothstep(9.,18.,distance))
	sightlines.update(camera)
	if tree_depth:tree_depth.update(camera,sightlines)
	sightlines.apply(wood)
	for flag_mat:ShaderMaterial in cloth:sightlines.apply(flag_mat)
	if draft:draft.visibility_update(storm,night)
	_focus_material(geo.architecture,focus)
	for mat:ShaderMaterial in geo.materials.values():_focus_material(mat,focus)
	if harbour:harbour.observe(eye,focus,night)
	else:settlement.sync(t,eye,focus,wind,storm,night,motion if motion_time>=0. else null)
	var renew:=false
	if mirror:
		var point:=Vector2(focus.x,focus.z)
		var was_active:=mirror.active
		if field.basin.dry_only:
			mirror.active=lighting.reflection_enabled and not field.basin.dry(camera,wind,storm)
		else:
			mirror.active=lighting.reflection_enabled and (field.basin.in_view(camera,false,true) if field.defense else field.reflective_zone.grow(12.+distance*.93).has_point(point))
		if field.defense:
			var coast:=field.basin
			mirror.frame_water(coast.coverage,coast.settled)
			if quality==1:
				mirror.throttle=2
				if coast.settled and coast.small:mirror.throttle=6 if coast.sliver else 4
			elif quality==2:
				mirror.throttle=2 if coast.settled and coast.small else 1
		elif field.exercise_shore and not DesktopHost.mobile and mirror.active:
			# A wave may still reflect in a fogged cell. Unlike the fort,
			# retain every frame, all mirror lighting and the full pixel grid.
			# During tracking or a near-plane crossing, keep the full frustum.
			var coast:=field.basin
			if coast.in_view(camera,true,true):
				var calm:=quality==2 and wind>=0. and wind<=.5 and storm>=0. and storm<=.45
				mirror.frame_water(coast.coverage,coast.settled,calm)
			else:
				mirror.frame_water(coast.ALL,false)
		if mirror.active!=was_active:geo.water_mat.set_shader_parameter("mirrored",mirror.active)
		renew=not was_active
	if mirror:
		mirror.sync(renew)
		if casters and field.defense:
			if quality==2:lake_gap.observe(field.basin,mirror,wind,storm)
			else:lake_gap.restore()
	if cover84:cover84.observe(camera)
	if not changed and not moving:return
	if changed:
		last_air=air
		last_flash=flash
		last_pose=pose
		last_effects=effects
		field.material.set_shader_parameter("wind",wind)
		field.material.set_shader_parameter("rain",storm)
		field.material.set_shader_parameter("air_time",t)
		for mat:ShaderMaterial in [wood,hull,geo.architecture]:
			mat.set_shader_parameter("night",night)
			mat.set_shader_parameter("rain",storm)
		for mat in cloth:
			mat.set_shader_parameter("wind",wind)
			mat.set_shader_parameter("rain",storm)
		geo.gust(wind,night,animated,storm,motion.drift if motion_time>=0. else -1.)
	else:
		# Only the movement uniforms change on a frame between two game ticks.
		geo.animate_surface(animated,motion.drift if motion_time>=0. else -1.)
	if field.level=="level7" or geo.library.has("Wayside"):
		wood.set_shader_parameter("market_air90",Vector2(animated,wind))
	if field.level=="level7" and not field.editable:
		if geo.materials.has("Ale90"):
			geo.materials["Ale90"].set_shader_parameter("market_air90",Vector2(animated,wind))
		if changed and geo.materials.has("Steamer90"):
			geo.materials["Steamer90"].set_shader_parameter("dusk90",night)
	for mat in cloth:mat.set_shader_parameter("air_time",animated)
	climate.sync(animated,night,storm,wind,quality,motion.drift if motion_time>=0. else -1.)

func _apply_sun(t:float,night:float,storm:float,flash:float,pose:Vector3,effects:bool) -> void:
	lighting.atmosphere(t,night,storm,flash,pose,effects)
	if veil_light:
		veil_light.rotation_degrees=Vector3(-54.,sun.rotation_degrees.y+162.,.0)
		veil_light.light_color=Color("c3dcf5").lerp(Color("9fb6da"),night)
		veil_light.light_energy=.708*(1.-night*.805)*(1.-storm*.441)
	clouds.sync(t,lighting.solar,storm,night,flash,effects)
	if field.defense:
		lighting.env.fog_depth_end+=7.5*(1.-storm*.57)
		lighting.env.fog_depth_curve=1.29
	elif field.level=="level6" and effects:
		lighting.env.fog_depth_end-=10.
		lighting.env.volumetric_fog_density+=.00061
	elif field.level=="level1":
		lighting.env.fog_light_color=lighting.env.fog_light_color.lerp(Color("d8c6a6"),(1.-night)*.46)
		lighting.env.adjustment_saturation=.876
	if divide:divide.atmosphere(lighting,night,storm,flash)


func release() -> void:
	if not active:
		return
	active=false
	lake_air=null
	if draft:
		draft.retire()
		draft=null
	lake_gap.restore()
	clouds.release()
	sightlines.release()
	if is_instance_valid(mirror):
		mirror.release()
		mirror.free()
		geo.water_mat.set_shader_parameter("mirror",null)
		mirror=null
	for child in get_children():
		child.free()
	groves=null
	tree_depth=null
	ground_depth=null
	casters=null
	cover84=null
	geo=null
	field=null
	camera=null
	lighting=null
	wood=null
	hull=null
	_seen_focus.clear()
	_relief_surfaces.clear()
	cloth.clear()
	last_air=Vector4(-1.,-1.,-1.,-1.)
