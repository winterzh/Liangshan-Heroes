extends RefCounted
## One sun projection per region. The texture is shared with the reflection
## pass. Moving the camera does not invalidate it or change a ground shadow.
const Shadow=preload("res://shaders/sun_screen.gdshader")
const RECEIVERS=[
	preload("res://shaders/finery.gdshader"),
	preload("res://shaders/lining77.gdshader"),
	preload("res://shaders/complexion.gdshader"),
	preload("res://shaders/cornea.gdshader"),
	preload("res://chronicle/ensemble/burnished.gdshader"),
	preload("res://chronicle/ensemble/field.gdshader")
]
var field:SubViewport
var projection:ShaderMaterial
var surfaces:Array[ShaderMaterial]=[]
var dresses:Dictionary={}
var mapping:=Vector4.ZERO
var size:=Vector2.ZERO
var stamp:=-1
var generation:=0
var direction:=Vector3.ZERO
var phase:=Vector3.ZERO
var enabled:=true
var cloak_dusk:=0.

func setup(host)->void:
	if DisplayServer.get_name()=="headless":return
	size=host.extent+Vector2(84.,84.)
	field=SubViewport.new()
	field.name="SkyOcclusion"
	field.disable_3d=true
	field.gui_disable_input=true
	field.render_target_update_mode=SubViewport.UPDATE_DISABLED
	field.size=Vector2i(clampi(ceili(size.x*1.18),168,384),clampi(ceili(size.y*1.18),168,384))
	host.add_child(field)
	projection=ShaderMaterial.new()
	projection.shader=Shadow
	projection.set_shader_parameter("field_metres",size)
	projection.set_shader_parameter("valley_air",host.field.defense)
	var screen:=ColorRect.new()
	screen.material=projection
	screen.size=Vector2(field.size)
	screen.mouse_filter=Control.MOUSE_FILTER_IGNORE
	field.add_child(screen)
	for receiver in [host.wood,host.hull,host.geo.architecture,host.field.material,host.geo.water_mat]:
		_link(receiver)
	for receiver in host.cloth:_link(receiver)
	if host.settlement and host.settlement.defense and host.settlement.defense.standards:
		for receiver in host.settlement.defense.standards.fabrics:_link(receiver)
	for receiver in host.geo.materials.values():_link(receiver)
	if host.draft:
		for receiver in [host.draft.decking,host.draft.gate_timber,host.draft.in_progress,host.draft.scarred]:
			_link(receiver)

func _link(receiver:ShaderMaterial)->void:
	if not receiver or receiver in surfaces:return
	receiver.set_shader_parameter("sky_pattern",field.get_texture())
	receiver.set_shader_parameter("sky_mapping",mapping)
	surfaces.append(receiver)

func clothe(mesh:MeshInstance3D)->void:
	if not field or mesh.mesh==null:return
	# Copy only the small material descriptor, once per shared material.
	# Skins, textures and the high-detail preview don't gain a second copy.
	for layer in mesh.mesh.get_surface_count():
		var source:=mesh.get_active_material(layer) as ShaderMaterial
		if not source or source.shader not in RECEIVERS:continue
		if not dresses.has(source):
			var bound:=source.duplicate(false) as ShaderMaterial
			_link(bound)
			bound.set_shader_parameter("cloak_dusk",cloak_dusk)
			dresses[source]=bound
		mesh.set_surface_override_material(layer,dresses[source])

func sync(t:float,solar:Vector3,rain:float,night:float,flash:float,effects:bool)->void:
	if not field:return
	# Only actor materials need low-light adaptation. Update on a change of
	# exposure, including when cloud projection itself is switched off.
	var dusk:=clampf(smoothstep(.28,.95,night)+.47*rain,.0,1.)*(1.-clampf(flash,.0,1.))
	if absf(dusk-cloak_dusk)>.013 or (dusk==0. and cloak_dusk!=0.):
		cloak_dusk=dusk
		for dress in dresses.values():dress.set_shader_parameter("cloak_dusk",cloak_dusk)
	if not effects or not enabled:
		if mapping.x>0.:
			mapping=Vector4.ZERO
			for receiver in surfaces:receiver.set_shader_parameter("sky_mapping",mapping)
			stamp=-1
		return
	var step:=floori(t*5.)
	var sky:=Vector3(rain,night,flash)
	if stamp==step and phase.distance_squared_to(sky)<.002 and direction.distance_squared_to(solar)<.00025:return
	stamp=step
	phase=sky
	direction=solar
	# Limit the projection close to the horizon, where scattered moonlight
	# already dominates. Keep the true slope throughout most of the day.
	var slope:=Vector2(solar.x,solar.z)/maxf(.26,solar.y)
	var frame:=Vector4(1./size.x,1./size.y,slope.x,slope.y)
	if mapping.distance_squared_to(frame)>.000002 or mapping.x<=0.:
		mapping=frame
		for receiver in surfaces:receiver.set_shader_parameter("sky_mapping",mapping)
	projection.set_shader_parameter("sky_direction",solar)
	projection.set_shader_parameter("climate",Vector4(float(stamp)*.00039,rain,night,clampf(flash,.0,1.)))
	field.render_target_update_mode=SubViewport.UPDATE_ONCE
	generation+=1

func release()->void:
	for surface in surfaces:
		surface.set_shader_parameter("sky_pattern",null)
		surface.set_shader_parameter("sky_mapping",Vector4.ZERO)
	surfaces.clear()
	dresses.clear()
	cloak_dusk=0.
	field=null
	projection=null
	stamp=-1
	mapping=Vector4.ZERO
