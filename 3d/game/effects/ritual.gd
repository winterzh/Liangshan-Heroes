extends Node3D
## The ceremony is a function of the clip or simulation clock. No timers, hit callbacks or saves.
const LIBRARY=preload("res://effects/wind/wind.glb")
const EDDY=preload("res://effects/wind/wind_field.png")
const BRONZE=preload("res://effects/wind/bronze.gdshader")
const PATINA=preload("res://materials/patina.png")
const SILK=preload("res://materials/hemp.png")
const SCROLL=preload("res://effects/wind/scroll.gdshader")
const VOW=preload("res://effects/wind/vow.gdshader")
const SCONCES=preload("res://effects/wind/sconces.gdshader")
const CRESSET=preload("res://effects/wind/cresset.gdshader")
const GUST=preload("res://effects/wind/gust.gdshader")
const LEAF=preload("res://effects/wind/leaf.gdshader")
const MOTE=preload("res://effects/wind/mote.gdshader")
const TAIL:=2.95
const LEAVES:=[18,30,42]
const MOTES:=[58,105,147]
var gallery:=false
var active:=false
var phase:=-1.
var impulse:=0.
var air:Node3D
var hearth:ShaderMaterial
var flame:ShaderMaterial
var bronze:ShaderMaterial
var scroll:ShaderMaterial
var vow:ShaderMaterial
var rim:OmniLight3D
var bounce:OmniLight3D
var lamps:Array[OmniLight3D]=[]
var drifts:Array[GPUParticles3D]=[]
var ambient:Array[ShaderMaterial]=[]
var quality:=-1
var last_ambient:=-1.
var last_wind:=-1.
var last_sight:=-1.

func setup(origin:Vector3,studio:=false) -> void:
	name="WindCeremony"
	position=origin
	gallery=studio
	air=Node3D.new()
	air.name="RisingWind"
	add_child(air)
	air.hide()
	var library:=LIBRARY.instantiate()
	var surfaces:={}
	for part:MeshInstance3D in library.find_children("*","MeshInstance3D",true,false):
		surfaces[part.name]=part.mesh
	library.free()
	if not gallery:
		var torches:=_form(self,"Sconces",surfaces.Sconces,SCONCES)
		torches.visibility_range_end=57.
		torches.visibility_range_end_margin=6.
		hearth=torches.material_override
		_braziers()
		var trim:=_form(self,"BronzeAndSilk",surfaces.Fittings,BRONZE)
		trim.visibility_range_end=34.
		trim.visibility_range_end_margin=2.
		trim.lod_bias=.82
		bronze=trim.material_override
		bronze.set_shader_parameter("patina",PATINA)
		bronze.set_shader_parameter("silk",SILK)
		ambient.assign([hearth,flame,bronze])
		for z in [-1.76,1.76]:
			for x in [-1.99,1.99]:
				lamps.append(_lamp(self,"Torch",Vector3(x,1.565,z),Color("ff9a45"),2.23,.48))
	var scrolls:=_form(air,"Vapours",surfaces.Scroll,SCROLL)
	scroll=scrolls.material_override
	scroll.set_shader_parameter("reach",.86 if gallery else 1.12)
	var inlay:=_form(air,"Inlay",surfaces.Vow,VOW)
	inlay.scale=Vector3.ONE if gallery else Vector3(1.61,1.,1.61)
	vow=inlay.material_override
	_particles("LacquerLeaves",surfaces.Folio,LEAF,true)
	_particles("GiltAsh",QuadMesh.new(),MOTE,false)
	var front:=Vector3.BACK if gallery else Vector3(.71,0.,.704)
	var right:=Vector3(front.z,0.,-front.x)
	rim=_lamp(air,"CloudGlow",-front*1.24-right*1.72+Vector3.UP*2.61,Color("bce4ff"),4.87,.88)
	bounce=_lamp(air,"BronzeGlow",front*1.35+right*.72+Vector3.UP*1.31,Color("ffca90"),3.07,.21)

func _braziers() -> void:
	var boxes:=MultiMesh.new()
	boxes.transform_format=MultiMesh.TRANSFORM_3D
	boxes.use_custom_data=true
	var volume:=BoxMesh.new()
	volume.size=Vector3(.64,1.12,.64)
	boxes.mesh=volume
	boxes.instance_count=4
	for i in range(4):
		var anchor:=Vector3(-1.99 if i%2==0 else 1.99,1.369,-1.76 if i<2 else 1.76)
		boxes.set_instance_transform(i,Transform3D(Basis.IDENTITY,anchor))
		boxes.set_instance_custom_data(i,Color(.15+i*.22,0.,0.,1.))
	var source:=MultiMeshInstance3D.new()
	source.multimesh=boxes
	source.name="Cressets"
	source.layers=2
	source.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	source.extra_cull_margin=1.63
	source.visibility_range_end=57.
	source.visibility_range_end_margin=6.
	flame=_shader(CRESSET)
	flame.set_shader_parameter("eddy",EDDY)
	source.material_override=flame
	add_child(source)

func _shader(shader:Shader) -> ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=shader
	return mat

func _form(parent:Node3D,key:String,mesh:Mesh,shader:Shader) -> MeshInstance3D:
	var part:=MeshInstance3D.new()
	part.name=key
	part.mesh=mesh
	var mat:=_shader(shader)
	if shader!=BRONZE:
		mat.set_shader_parameter("eddy",EDDY)
	part.material_override=mat
	part.layers=2
	part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.extra_cull_margin=14. if shader==SCROLL else .92
	part.lod_bias=3.
	parent.add_child(part)
	return part

func _lamp(parent:Node3D,key:String,p:Vector3,tint:Color,distance:float,haze:float) -> OmniLight3D:
	var lamp:=OmniLight3D.new()
	lamp.name=key
	lamp.position=p
	lamp.light_color=tint
	lamp.light_energy=0.
	lamp.omni_range=distance
	lamp.light_volumetric_fog_energy=haze
	lamp.light_specular=.48
	lamp.shadow_enabled=false
	lamp.distance_fade_enabled=true
	lamp.distance_fade_begin=20.
	lamp.distance_fade_length=9.
	parent.add_child(lamp)
	return lamp

func _particles(key:String,mesh:Mesh,shader:Shader,maple:bool) -> void:
	var stream:=GPUParticles3D.new()
	stream.name=key
	stream.layers=2
	stream.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stream.local_coords=true
	stream.emitting=false
	stream.amount=LEAVES[1] if maple else MOTES[1]
	stream.lifetime=24.
	stream.fixed_fps=0
	stream.explosiveness=1.
	stream.interpolate=false
	stream.visibility_aabb=AABB(Vector3(-5.,-1.,-5.),Vector3(21.,7.,12.))
	stream.draw_pass_1=mesh
	var drift:=_shader(GUST)
	drift.set_shader_parameter("maple",maple)
	drift.set_shader_parameter("hearths",not gallery and not maple)
	drift.set_shader_parameter("reach",.98 if gallery else 1.25)
	stream.process_material=drift
	var tint:=_shader(shader)
	tint.set_shader_parameter("center",global_position)
	stream.material_override=tint
	if maple:
		stream.draw_order=GPUParticles3D.DRAW_ORDER_VIEW_DEPTH
	drifts.append(stream)
	air.add_child(stream)

func _fire(seconds:float,wind:float,level_changed:bool,sight:float) -> void:
	# Even the small incense plume freezes when the simulation pauses.
	if last_ambient==seconds and last_wind==wind and last_sight==sight and not level_changed:
		return
	last_ambient=seconds
	last_wind=wind
	for mat in ambient:
		mat.set_shader_parameter("seconds",seconds)
		mat.set_shader_parameter("wind",wind)
		if sight!=last_sight:
			mat.set_shader_parameter("sight",sight)
	if level_changed:
		flame.set_shader_parameter("quality",quality)
	last_sight=sight
	for i in lamps.size():
		var light:=lamps[i]
		light.visible=quality>0 and sight>.8
		var t:=seconds*(1.04+.21*(.15+.22*i))
		light.light_energy=.34+.076*sin(t*9.4+i*2.71)+.042*sin(t*17.2+i)+.15*wind

func stop() -> void:
	if not active:
		return
	phase=-1.
	impulse=0.
	active=false
	air.hide()
	for stream in drifts:
		stream.emitting=false
		stream.speed_scale=0.

func sync(seconds:float,level:=1,ambient_time:=0.,wind:=0.,sight:=1.) -> void:
	var changed:=quality!=clampi(level,0,2)
	quality=clampi(level,0,2)
	if not gallery:
		_fire(ambient_time,wind,changed,sight)
	var duration:=2. if gallery else TAIL
	if seconds<=0. or seconds>=duration:
		stop()
		return
	if seconds==phase and active and not changed:
		return
	var first:=not active
	phase=seconds
	var t:=phase
	var lift:=smoothstep(.12,.99,t)
	var crest:=smoothstep(.04,.79,t)*(1.-smoothstep(1.72 if gallery else 1.91,duration,t))
	# The first two peaks follow the wrists. The last one belongs to the wind_done cue.
	impulse=smoothstep(.78,1.02,t)*(1.-smoothstep(1.02,1.26,t))
	impulse+=.73*smoothstep(1.29,1.54,t)*(1.-smoothstep(1.54,1.72,t))
	if not gallery:
		impulse+=.84*smoothstep(1.92,2.04,t)*(1.-smoothstep(2.04,2.43,t))
	for mat:ShaderMaterial in [scroll,vow]:
		mat.set_shader_parameter("phase",t)
		mat.set_shader_parameter("force",crest)
		mat.set_shader_parameter("lift",lift)
		mat.set_shader_parameter("impulse",impulse)
	for stream in drifts:
		var drift:ShaderMaterial=stream.process_material
		drift.set_shader_parameter("phase",t)
		drift.set_shader_parameter("force",crest)
		var tint:ShaderMaterial=stream.material_override
		tint.set_shader_parameter("glint",impulse)
	rim.light_energy=crest*(3.23+3.47*impulse)*(.64 if gallery else 1.)
	bounce.light_energy=crest*(.98+.34*impulse)*(.48 if gallery else 1.)
	if first or changed:
		active=true
		air.show()
		drifts[0].amount=LEAVES[quality]
		drifts[1].amount=MOTES[quality]
		for stream in drifts:
			stream.speed_scale=1.
			stream.restart()
			stream.emitting=true
