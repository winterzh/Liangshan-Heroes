extends RefCounted
## Prove which two windows enclose all possible water samples. The viewport
## keeps its projection, resolution, update policy and all four sun cascades.
## Without the optional native API, draw the ordinary full reflection.
const Basin=preload("res://chronicle/defense/lake_view.gd")
const Reflection=preload("res://scripts/reflection.gd")
const SHORE_API:=&"ls87_shoreline"
var _height:float
const LAKE_API:=&"ls87_bind_lake"
var supported:=RenderingServer.has_method(LAKE_API) and RenderingServer.has_method(SHORE_API)
var target:RID
var west:Vector4
var east:Vector4
var _pose:Transform3D
var _projection:Projection
var _reflection:Transform3D
var _lens:Projection
var _ready:=false
var enabled:=true

func restore()->void:
	if target.is_valid():
		RenderingServer.call(LAKE_API,target,_reflection,_lens,Vector4.ZERO,Vector4.ZERO)
		target=RID()
	_ready=false

func observe(basin:Basin,mirror:Reflection,wind:float,rain:float)->void:
	if not supported:return
	var restricted:=target.is_valid()
	if not mirror.active or mirror.rect!=Reflection.FULL:
		if _ready or restricted:restore()
		return
	var pending:=mirror.last_submission!=Engine.get_process_frames()
	if pending and not restricted:return
	var cam:=mirror.source
	var horizon:=basin._horizon
	var pose:=cam.get_camera_transform()
	var proj:=cam.get_camera_projection()
	var valid:=enabled and horizon!=null and horizon.bound and mirror.level==.0 and (cam.cull_mask&3)==3 and mirror.camera.cull_mask==1 and mirror.size.x>=400 and horizon._applicable(cam) and horizon._safe_sheet(cam,pose,wind,rain)
	# Include the last bound uniforms and the ones about to be sent by Region.
	var height:=Basin.CREST
	var sky:=mirror.sky_bounce
	valid=valid and sky!=null and not sky.volumetric_fog_enabled and not sky.ssao_enabled and not sky.ssil_enabled and not sky.ssr_enabled and not sky.glow_enabled
	if valid:
		var gust:=maxf(wind,float(horizon._surface.get_shader_parameter("wind")))
		var storm:=maxf(rain,float(horizon._surface.get_shader_parameter("rain")))
		height=ceilf((.021+.116*gust+.03*storm)*40.)*.025+.008
	if pending:
		# A cached full-sized image may still have unsampled gaps. A newly
		# visible water pixel must never read such a gap on a skipped frame.
		if valid and height<=_height and pose==_pose and proj==_projection:return
		mirror.sync(true)
	if not valid or mirror.rect!=Reflection.FULL:
		restore()
		return
	var tr:=mirror.camera.get_camera_transform()
	var lens:=mirror.camera.get_camera_projection()
	if _ready and height==_height and pose==_pose and proj==_projection and tr==_reflection and lens==_lens:return
	_height=height
	_ready=true
	_pose=pose
	_projection=proj
	_reflection=tr
	_lens=lens
	if proj.x.x<.74 or proj.y.y<.74 or proj.z.w!=-1. or proj.z.x!=.0 or proj.z.y!=.0 or proj.w.w!=.0 or lens.z.w!=-1. or lens.z.x!=.0 or lens.x.x<=.0 or not horizon.above_land(pose.origin):
		if restricted:restore()
		return
	var clip:=proj*Projection(pose.affine_inverse())
	var windows:PackedVector4Array=RenderingServer.call(SHORE_API,clip,horizon._vertices,horizon._width,height)
	if windows.size()!=2:
		if restricted:restore()
		return
	west=windows[0]
	east=windows[1]
	target=mirror.get_viewport_rid()
	RenderingServer.call(LAKE_API,target,tr,lens,west,east)
