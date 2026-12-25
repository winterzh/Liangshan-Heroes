extends RefCounted
## Shared photographic response for figure and landscape. Values are in linear light.
var env:Environment
var sun:DirectionalLight3D
var camera:Camera3D
var lens:CameraAttributesPractical
var portrait:=false
var forward:=false
var quality:=1
var shade_distance:=0.
var focus_distance:=-1.
var solar:=Vector3.ZERO
var last_sun:=Vector3.ZERO
var sky_tick:=-1
var sky_phase:=Vector2(-1.,-1.)
var sky:ShaderMaterial
var previous_close:=false
const Profile=preload("res://scripts/render_profile.gd")
var options:=Profile.DEFAULTS.duplicate()
var effective_aa:=0
var ev_multiplier:=1.
var relief_enabled:=true
var reflection_enabled:=true
var valley_size:=Vector2.ZERO
var _last_eye:=Vector3.INF

func valley(size:Vector2) -> void:
	valley_size=size
	# Keep deep timber and green foliage distinct in the same shadow. The
	# amber colour of timber should come from bounce and material response.
	env.tonemap_agx_white=12.84
	env.tonemap_agx_contrast=1.618
	env.ssao_light_affect=.196
	env.ssao_detail=1.54
	env.ssil_intensity=1.76
	env.volumetric_fog_albedo=Color("d9dfdf")
	env.volumetric_fog_anisotropy=.695
	env.volumetric_fog_temporal_reprojection_amount=.826
	env.fog_aerial_perspective=.481
	env.fog_sun_scatter=.244
	sun.light_volumetric_fog_energy=1.67
	sun.shadow_normal_bias=.193

func track_clouds(eye:Vector3) -> void:
	# A survey with the clock stopped can still move several dozen metres.
	# Update the distant cloud dome sparsely, independent of the ground map.
	if eye.distance_squared_to(_last_eye)<6.25:return
	_last_eye=eye
	sky.set_shader_parameter("cloud_eye",eye-Vector3(valley_size.x*.5,0.,valley_size.y*.5))

func setup(environment:Environment,direct:DirectionalLight3D,eye:Camera3D,studio:=false) -> void:
	env=environment
	sun=direct
	camera=eye
	portrait=studio
	forward=RenderingServer.get_current_rendering_method()=="forward_plus"
	sky=env.sky.sky_material
	lens=CameraAttributesPractical.new()
	camera.attributes=lens
	env.tonemap_mode=Environment.TONE_MAPPER_AGX
	env.tonemap_agx_white=11.15 if studio else 11.76
	env.tonemap_agx_contrast=1.503 if studio else 1.548
	env.tonemap_exposure=1.11 if studio else 1.125
	# Sky irradiance follows the sun, cloud deck and wet horizon. Keep a
	# neutral floor for sheltered units, even when the moon is occluded.
	env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution=.418 if studio else .615
	env.ambient_light_color=Color("a9c9ed")
	env.ambient_light_energy=.379 if studio else .4
	env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	env.ssao_radius=.226 if portrait else .833
	env.ssao_intensity=2.732 if portrait else 3.17
	env.ssao_power=1.32 if studio else 1.43
	env.ssao_detail=1.15 if studio else 1.42
	env.ssao_light_affect=.243 if studio else .22
	env.ssao_sharpness=.894
	env.ssil_radius=.58 if studio else 1.92
	env.ssil_intensity=1.08 if studio else 1.43
	env.ssil_sharpness=.89
	env.glow_normalized=true
	env.glow_strength=.905
	env.glow_intensity=.185 if studio else .208
	env.glow_hdr_threshold=1.375 if studio else 1.51
	env.glow_hdr_scale=1.15
	env.glow_bloom=.021
	env.glow_blend_mode=Environment.GLOW_BLEND_MODE_ADDITIVE
	env.adjustment_enabled=true
	env.adjustment_saturation=.888 if studio else .929
	env.adjustment_contrast=1.036 if studio else 1.02
	env.volumetric_fog_density=.0038 if studio else .00203
	env.volumetric_fog_albedo=Color("d3dfdf")
	env.volumetric_fog_anisotropy=.53
	env.volumetric_fog_length=34. if studio else 76.
	env.volumetric_fog_detail_spread=2.38
	env.volumetric_fog_ambient_inject=.31
	env.volumetric_fog_gi_inject=0.
	env.volumetric_fog_sky_affect=.32
	env.volumetric_fog_temporal_reprojection_amount=.79
	env.fog_light_color=Color("75979d")
	env.fog_sun_scatter=.183
	env.fog_aerial_perspective=.346
	env.fog_light_energy=.731
	sun.shadow_opacity=.908 if studio else .965
	sun.shadow_blur=1.478 if studio else 1.36
	sun.shadow_bias=.025 if portrait else .019
	sun.shadow_normal_bias=.36 if portrait else .265
	sun.directional_shadow_pancake_size=12. if portrait else 43.
	sun.directional_shadow_split_1=.34
	sun.directional_shadow_split_2=.41
	sun.directional_shadow_split_3=.69
	sun.light_volumetric_fog_energy=1.32 if studio else 1.22
	if studio:
		env.fog_depth_begin=5.3
		env.fog_depth_end=59.
		env.fog_depth_curve=.926
		env.fog_density=.93
		sun.light_color=Color("ffe9cd")
		sun.light_energy=2.026
		sun.rotation_degrees=Vector3(-35.,-48.,0.)
		sun.directional_shadow_max_distance=10.
		sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		sun.directional_shadow_blend_splits=true
		solar=sun.global_basis.z
		sky.set_shader_parameter("solar",solar)
		set_quality(2)

func set_quality(level:int) -> void:
	quality=clampi(level,0,2)
	if forward and not DesktopHost.mobile:
		# The shadow atlas is global. Restore the original size on every switch
		# out of low, including the gallery and a return to the home screen.
		var atlas:=int(ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/size",4096))
		var short_depth:=bool(ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/16_bits",true))
		RenderingServer.directional_shadow_atlas_set_size(mini(2048,atlas) if quality==0 else atlas,short_depth)
	var full:=quality>=2 and forward
	var medium:=quality>=1 and forward
	var viewport:=camera.get_viewport()
	options=Profile.read(camera)
	# A face may fill the entire window. Accumulate the subpixel beard
	# and moving lashes in the gallery, leaving the campaign preset alone.
	var portrait_aa:=portrait and medium
	effective_aa=Profile.apply_aa(viewport,options.aa,forward,full or portrait_aa,options.mobile_scale)
	ev_multiplier=pow(2.,options.ev*.1)
	env.tonemap_exposure=(1.11 if portrait else 1.125)*ev_multiplier
	env.glow_intensity=(.185 if portrait else .208)*options.glow*.01
	relief_enabled=Profile.resolve(options.relief,Profile.automatic("relief",quality))
	reflection_enabled=Profile.resolve(options.water,Profile.automatic("water",quality))
	viewport.use_debanding=quality>0
	env.ssao_enabled=medium
	env.ssil_enabled=full
	env.glow_enabled=options.glow>0 and (quality>0 or Settings.quality==0)
	env.volumetric_fog_enabled=forward and Profile.resolve(options.fog,full)
	sun.light_angular_distance=1.426 if full else 0.
	if portrait:
		var temporal:=effective_aa in [1,6,7] and medium
		# Non-temporal AA leaves the soft penumbra sampling pattern
		# visible on the skin. Use a wider filtered contact shadow there.
		sun.light_angular_distance=3.6 if temporal else 0.
		sun.shadow_blur=1.478 if temporal or not medium else 1.872
	else:
		# Keep the number of cascades constant during a wheel stroke. Even the
		# low preset needs a separate lane for eye-level foreground shadows.
		sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if quality==2 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		sun.directional_shadow_blend_splits=true
		_battle_shadows([35.,54.,78.][quality])
	var pcf:=[RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW,RenderingServer.SHADOW_QUALITY_SOFT_LOW,RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM]
	RenderingServer.directional_soft_shadow_filter_set_quality(pcf[2 if portrait_aa else quality])
	focus_distance=-1.

func _battle_shadows(near_extent:float)->void:
	# Along a level street, focus and visibility are unrelated. Preserve the
	# existing fine cascade boundaries in metres, not fractions of a longer view.
	# The outer cascade stops moving well before the wheel reaches eye height.
	var horizon:float=[34.,46.,60.][quality]
	shade_distance=maxf(horizon,near_extent)
	var near_plane:=maxf(.001,camera.near)
	var scale:=(near_extent-near_plane)/(shade_distance-near_plane)
	var fade_m:=maxf(.875*near_extent,horizon*.65)
	sun.directional_shadow_max_distance=shade_distance
	sun.directional_shadow_fade_start=fade_m/shade_distance
	if quality==2:
		var valley_sun:=valley_size.x>0.
		sun.directional_shadow_split_1=(.227 if valley_sun else .265)*scale
		sun.directional_shadow_split_2=(.433 if valley_sun else .487)*scale
		sun.directional_shadow_split_3=maxf((.708 if valley_sun else .711)*scale,(15.6-near_plane)/(shade_distance-near_plane))
	else:
		sun.directional_shadow_split_1=.493*scale

func focus(distance:float,closeup:bool) -> void:
	if absf(focus_distance-distance)<.032 and previous_close==closeup:
		return
	focus_distance=distance
	previous_close=closeup
	if portrait:
		# Near faces and helmet rims need sub-centimetre shadows. Keep the
		# second range for the dais and nearby willow as the lens moves.
		shade_distance=maxf(10.,distance+4.)
		# At skin distance the first cascade has a tiny world footprint.
		# A grazing ear then resolves the depth comparison kernel itself.
		# Move the depth test a fraction of a texel, keeping the contact
		# normal, filter width, shadow resolution and combat cameras intact.
		sun.shadow_bias=lerpf(.393,.046,smoothstep(1.34,4.26,distance))
		sun.directional_shadow_max_distance=shade_distance
		sun.directional_shadow_split_1=clampf((distance+1.32)/shade_distance,.242,.695)
	else:
		# Keep contact occlusion local in a close view. Avoid a dark halo
		# around a head against a distant wall as the lens comes in.
		var wide:=smoothstep(6.,34.,distance)
		if valley_size.x>0.:
			# 军阵中的暗部只贴住脚底、墙脚和瓦缝。大范围的色彩反弹
			# 交给 SSIL 与烘焙地表，避免相邻士卒间出现整片黑晕。
			env.ssao_radius=lerpf(.276,.672,wide)
			env.ssao_intensity=lerpf(2.56,3.37,wide)
		else:
			env.ssao_radius=lerpf(.304,.814,wide)
			env.ssao_intensity=lerpf(2.41,3.23,wide)
		env.ssil_radius=lerpf(.851,2.134,wide)
		var near_extent:=maxf(15.,distance*[1.24,1.40,1.53][quality]+3.5)
		_battle_shadows(near_extent)
		# Extending sunlight must not spread the same fog slices over more metres.
		env.volumetric_fog_length=clampf(near_extent,37.,136.)
	var blur:=forward and Profile.resolve(options.dof,Profile.automatic("dof",quality)) and (portrait or (closeup and distance<11.))
	lens.dof_blur_far_enabled=blur
	lens.dof_blur_near_enabled=blur
	if blur:
		lens.dof_blur_far_distance=distance+maxf(.31,distance*(.14 if portrait else .27))
		lens.dof_blur_far_transition=maxf(1.6,distance*(1.35 if portrait else .87))
		lens.dof_blur_near_distance=maxf(.15,distance-maxf(.32,distance*.173))
		lens.dof_blur_near_transition=maxf(1.3,distance*.45)
		lens.dof_blur_amount=lerpf(.084,.053,smoothstep(1.58,4.91,distance)) if portrait else .017*(1.-smoothstep(9.,11.,distance))

func atmosphere(t:float,night:float,storm:float,flash:float,pose:=Vector3.ZERO,effects:=true) -> void:
	var cloud:=smoothstep(.0,.97,storm)
	var field:=pose.x>0.
	if not field:
		pose=Vector3(33.5+4.5*cos(t*.026),-117.+sin(t*.018)*18.,.47)
	var haze:=pose.z if effects else 0.
	var low:=1.-smoothstep(20.,49.,pose.x)
	var dark:=smoothstep(.18,.93,night)
	var warm:=maxf(low*.481,smoothstep(.07,.39,night)*(1.-smoothstep(.42,.71,night)))
	# At a low solar angle long penumbrae and a bright horizontal mist
	# can erase the foot of a unit. Retain a tighter core as day fades.
	var grazing:=smoothstep(.56,.978,low)*(1.-dark)*(1.-cloud)
	var daylight:=Color("fff2dc").lerp(Color("ffbd7f"),warm)
	var daylight_energy:=lerpf(2.783,3.261,low)+.271*grazing
	sun.light_color=daylight.lerp(Color("9dc4f8"),dark).lerp(Color("dce7ee"),cloud*(.84-.48*dark))
	sun.light_energy=daylight_energy*(1.-.655*dark-.111*night)*(1.-.694*cloud)+flash*3.06
	var valley_light:=valley_size.x>0.
	sun.rotation_degrees=Vector3(-pose.x,pose.y+(15. if valley_light else 0.),.0)
	sun.shadow_opacity=clampf(.943-.193*cloud-.072*dark,.5,1.)
	sun.shadow_blur=(1.388 if quality==2 else 1.634)+cloud*.94+dark*.31-.279*grazing
	if forward and quality==2:sun.light_angular_distance=lerpf(1.426,.921,grazing)
	solar=sun.global_basis.z
	env.ambient_light_color=Color("89b9f4").lerp(Color("96b8e7"),dark).lerp(Color("a7c5d7"),cloud*.586)
	env.ambient_light_energy=.465+.059*dark+.267*flash+.137*cloud+.037*low
	env.ambient_light_sky_contribution=clampf(.408-.178*dark-.073*cloud,.12,.86)
	env.tonemap_exposure=(1.125+.236*night+.098*cloud)*ev_multiplier
	env.fog_light_color=Color("97b9cb").lerp(Color("ebc4a7"),warm*.604).lerp(Color("536f94"),dark).lerp(Color("90aaba"),cloud*.73)
	var camera_range:=focus_distance if focus_distance>0. else camera.position.y
	env.fog_depth_begin=maxf(5.,camera_range*(.892-.205*haze)-storm*2.5)
	env.fog_depth_end=env.fog_depth_begin+133.-cloud*39.-haze*38.
	env.fog_depth_curve=1.247
	env.fog_sky_affect=.082+storm*.117
	env.volumetric_fog_density=(.000713+.00123*haze*(1.-.298*grazing)+.00409*cloud)*lerpf(1.,.576,smoothstep(35.,109.,camera_range))
	env.volumetric_fog_ambient_inject=.41+.249*cloud
	env.volumetric_fog_enabled=forward and Profile.resolve(options.fog,Profile.automatic("fog",quality) and effects)
	env.adjustment_saturation=.924-.04*cloud-.019*dark
	env.adjustment_contrast=1.04-.021*dark-.006*cloud
	if valley_light:
		var clear:=(1.-cloud)*(1.-dark)
		var light:=daylight.lerp(Color("fff4e0"),.16)
		sun.light_color=sun.light_color.lerp(light,clear)
		# 日间用暖色侧光勾出檐瓦和人物轮廓。阴雨时保留透云的方向光，
		# 檐下木料和士卒则依靠较冷的天光辨形。月色与灯笼独立。
		sun.light_energy*=1.+.223*clear+.068*cloud
		sun.shadow_opacity=minf(1.,sun.shadow_opacity+.044*clear)
		sun.shadow_blur+=.174*cloud-.232*clear
		if forward and quality==2:
			sun.light_angular_distance=lerpf(.86,.61,grazing)+.58*cloud
		# Neutral cool sky, ochre bounce from the ground. A cloud passing
		# across the courtyard may mask the beam without staining either.
		env.ambient_light_color=Color("a1bfdf").lerp(Color("98bdeb"),dark).lerp(Color("b2c4cf"),cloud*.62)
		env.ambient_light_sky_contribution=.546-.218*dark-.124*cloud
		env.ambient_light_energy=.488+.096*dark+.267*flash+.176*cloud+.033*low
		env.tonemap_exposure*=1.-.019*clear+.033*dark+.021*cloud
		# 战术镜头抬高时让近处兵阵保有反差，雾仍然从焦点附近向远山叠加。
		# 降至水面后，前景薄雾由贴着滩岸的局部雾体承接。
		var survey:=smoothstep(12.,40.,camera_range)
		var depth_shift:=camera_range*survey*(.062+.108*clear)
		env.fog_depth_begin+=depth_shift
		env.fog_depth_end+=depth_shift*.46
		env.fog_light_color=env.fog_light_color.lerp(Color("aec3c8"),clear*.43)
		env.fog_light_energy=.701+.053*cloud-.062*dark
		env.volumetric_fog_density*=1.+.388*clear*(1.-.85*survey)
		env.adjustment_saturation=.891-.038*cloud+.01*dark
		env.adjustment_contrast=1.032-.018*dark-.012*cloud
		track_clouds(camera.global_position)
	# 更新天穹会重算辐照度。缓慢移动的云层只需低频更新，日照和镜头保持连续。
	var tick:=floori(t*5.) if effects else 0
	var air:=Vector2(night,storm)
	if tick==sky_tick and sky_phase.distance_squared_to(air)<.0004 and last_sun.distance_squared_to(solar)<.00025:
		return
	sky_tick=tick
	sky_phase=air
	last_sun=solar
	sky.set_shader_parameter("solar",solar)
	sky.set_shader_parameter("night",night)
	sky.set_shader_parameter("storm",storm)
	sky.set_shader_parameter("drift",float(tick)*.00039)
