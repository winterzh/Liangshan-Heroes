extends SubViewport
## A reduced-resolution planar reflection. The mirror sees layer one only.
var camera: Camera3D
var source: Camera3D
var level: float
var active := true
var throttle := 1
var sky_source:Environment
var sky_bounce:Environment
var water_material:ShaderMaterial
const FULL:=Rect2(0.,0.,1.,1.)
# estuary.gdshader has a maximum UV deflection at full wind and rain
# below .052 on X and .169 on Y. Include filtering and camera jitter.
const OVERSCAN:=Vector2(.065,.19)
# At wind <= .5, rain <= .45 the absolute UV offsets are below .0354
# and .1171. Leave more than four texels around a 670 x 446 reflection.
const SHELTER:=Vector2(.042,.129)
var _sheltered:=false
var uncropped_width:=512
var rect:=FULL
var requested:=FULL
var stable_frames:=0
var crop_allowed:=true
var last_submission:=-1
var last_size:=Vector2i.ZERO
var _projection:=Vector3.ZERO
var _submitted_pixels:=Rect2i()

func setup(view: Camera3D, water: MeshInstance3D, material: ShaderMaterial) -> void:
	source = view
	level = water.global_position.y
	world_3d = view.get_world_3d()
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	disable_3d = false
	mesh_lod_threshold = 3.0
	size = Vector2i(512,288)
	camera = Camera3D.new()
	camera.cull_mask = 1
	add_child(camera)
	camera.current = true
	water.layers = 2
	water_material=material
	material.set_shader_parameter("mirror", get_texture())
	material.set_shader_parameter("mirrored", true)

# The water uses a distorted, low-resolution color image. Lighting and
# atmospheric depth must match the main world. Screen-space occlusion and
# reprojection are specific to the main view, especially when skipping frames.
func use_horizon(env:Environment)->void:
	sky_source=env
	sky_bounce=env.duplicate(false)
	sky_bounce.ssil_enabled=false
	sky_bounce.ssao_enabled=false
	sky_bounce.ssr_enabled=false
	sky_bounce.volumetric_fog_enabled=false
	sky_bounce.glow_enabled=false
	camera.environment=sky_bounce

func _match_horizon()->void:
	if sky_bounce.ambient_light_color!=sky_source.ambient_light_color:sky_bounce.ambient_light_color=sky_source.ambient_light_color
	if sky_bounce.ambient_light_sky_contribution!=sky_source.ambient_light_sky_contribution:sky_bounce.ambient_light_sky_contribution=sky_source.ambient_light_sky_contribution
	if sky_bounce.tonemap_exposure!=sky_source.tonemap_exposure:sky_bounce.tonemap_exposure=sky_source.tonemap_exposure
	if sky_bounce.adjustment_contrast!=sky_source.adjustment_contrast:sky_bounce.adjustment_contrast=sky_source.adjustment_contrast
	if sky_bounce.adjustment_saturation!=sky_source.adjustment_saturation:sky_bounce.adjustment_saturation=sky_source.adjustment_saturation
	if sky_bounce.ambient_light_energy!=sky_source.ambient_light_energy:sky_bounce.ambient_light_energy=sky_source.ambient_light_energy
	if sky_bounce.fog_light_color!=sky_source.fog_light_color:sky_bounce.fog_light_color=sky_source.fog_light_color
	if sky_bounce.fog_density!=sky_source.fog_density:sky_bounce.fog_density=sky_source.fog_density
	if sky_bounce.fog_light_energy!=sky_source.fog_light_energy:sky_bounce.fog_light_energy=sky_source.fog_light_energy
	if sky_bounce.fog_depth_begin!=sky_source.fog_depth_begin:sky_bounce.fog_depth_begin=sky_source.fog_depth_begin
	if sky_bounce.fog_depth_end!=sky_source.fog_depth_end:sky_bounce.fog_depth_end=sky_source.fog_depth_end
	if sky_bounce.fog_depth_curve!=sky_source.fog_depth_curve:sky_bounce.fog_depth_curve=sky_source.fog_depth_curve
	if sky_bounce.fog_sky_affect!=sky_source.fog_sky_affect:sky_bounce.fog_sky_affect=sky_source.fog_sky_affect

func configure(width:int)->void:
	uncropped_width=width
	requested=FULL
	stable_frames=0

func frame_water(uv:Rect2,settled:bool,calm:=false)->void:
	if not active or not crop_allowed or not settled or uv==FULL:
		requested=FULL
		stable_frames=0
		return
	# After a gust, stay on the wider margin until the camera moves.
	# Changing weather must never resize the reflection back and forth.
	_sheltered=calm and uncropped_width>=640 and (stable_frames==0 or _sheltered)
	stable_frames+=1
	# Avoid reallocating a render target on every frame of a camera move.
	if stable_frames<8:return
	var top:=Vector2(uv.position.x,1.-uv.end.y)
	var padding:=SHELTER if _sheltered else OVERSCAN
	var box:=Rect2(top-padding,uv.size+2.*padding).intersection(FULL)
	requested=box if box.has_area() and box.get_area()<.72 else FULL

func _window(base:Vector2i)->Rect2i:
	var grid:=Vector2(base)
	var origin:=(requested.position*grid/8.).floor()*8.
	var limit:=(requested.end*grid/8.).ceil()*8.
	origin=origin.max(Vector2.ZERO)
	limit=limit.min(grid)
	return Rect2i(Vector2i(origin),Vector2i(limit-origin))

func _frame(base:Vector2i,pixels:Rect2i)->void:
	var grid:=Vector2(base)
	var cropped:=Rect2(Vector2(pixels.position)/grid,Vector2(pixels.size)/grid)
	# Tracking a hero changes the view transform every frame, but often
	# leaves the off-axis projection and the pixel footprint untouched.
	var projection:=Vector3(source.fov,source.near,source.far)
	if _submitted_pixels==pixels and last_size==base and _projection==projection:return
	_projection=projection
	_submitted_pixels=pixels
	if rect!=cropped or last_size!=base:
		rect=cropped
		last_size=base
		size=pixels.size
		water_material.set_shader_parameter("reflected_window",Vector4(rect.position.x,rect.position.y,rect.size.x,rect.size.y))
	if rect!=FULL:
		# Keep the pixel footprint of the full-resolution mirror. The crop is
		# off-axis, so never pivot the camera toward the centre of the water.
		var vertical:=2.*source.near*tan(deg_to_rad(.5*source.fov))
		var center:=rect.get_center()-Vector2(.5,.5)
		var offset:=vertical*center*Vector2(grid.x/grid.y,-1.)
		camera.set_frustum(vertical*rect.size.y,offset,source.near,source.far)
	else:
		camera.set_perspective(source.fov,source.near,source.far)

func sync(refresh:=false) -> void:
	if not active:
		if render_target_update_mode!=SubViewport.UPDATE_DISABLED:render_target_update_mode=SubViewport.UPDATE_DISABLED
		return
	var frame:=Engine.get_process_frames()
	var skip:=not refresh and frame%throttle!=0
	if skip and not sky_bounce and (rect==FULL or requested!=FULL):return
	var screen:Vector2=source.get_viewport().get_visible_rect().size
	var base:=Vector2i(uncropped_width,maxi(96,roundi(uncropped_width*screen.y/maxf(1.,screen.x))))
	var pixels:=_window(base)
	# At the fort, a lost terrain proof may widen or shift a partial
	# view without returning to FULL. Never sample beyond the old window.
	# Compare integer texels to avoid spurious refreshes at a rounded UV.
	if skip and sky_bounce and base==last_size and _submitted_pixels.encloses(pixels):return
	render_target_update_mode=SubViewport.UPDATE_ONCE
	last_submission=frame
	_frame(base,pixels)
	var tr := source.get_camera_transform() if sky_bounce else source.global_transform
	var pos := tr.origin
	pos.y = 2.0*level-pos.y
	var upside_down := Vector3(1.,-1.,1.)
	var reflected:=Transform3D(Basis(tr.basis.x*upside_down,-tr.basis.y*upside_down,tr.basis.z*upside_down),pos)
	if camera.global_transform!=reflected:camera.global_transform=reflected
	if sky_bounce:_match_horizon()
	elif camera.environment!=source.environment:camera.environment=source.environment

func release() -> void:
	active=false
	render_target_update_mode=SubViewport.UPDATE_DISABLED
	if camera:
		camera.current=false
		camera.environment=null
	water_material=null
	sky_source=null
	sky_bounce=null
	source=null
