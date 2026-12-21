extends RefCounted
## QA only. Read the back-end timestamps the renderer has already completed.
## No additional passes, readbacks of scene textures, or CPU/GPU sync calls.
## Stock Godot 4.6.3 exposes raw GPU nanoseconds and CPU microseconds for
## these markers. Cross-check the primary difference with the Viewport API.
var device:RenderingDevice
var first_label:String
var last_label:String
var reflection_start:String
var reflection_end:String
var sky_begin:String
var sky_end:String
var sky:=-1.
var sky_cpu:=-1.
var previous:=-1
var stamp:=-1
var primary:=-1.
var water:=-1.
var water_cpu:=-1.
var read_main:=0
var read_water:=0

func setup(view:RID,mirror:RID,cloud:RID=RID())->void:
	device=RenderingServer.get_rendering_device()
	first_label="vp_begin_"+str(view.get_id())
	last_label="vp_end_"+str(view.get_id())
	if cloud.is_valid():
		sky_begin="vp_begin_"+str(cloud.get_id())
		sky_end="vp_end_"+str(cloud.get_id())
	if mirror.is_valid():
		reflection_start="vp_begin_"+str(mirror.get_id())
		reflection_end="vp_end_"+str(mirror.get_id())

func sample()->void:
	stamp=-1
	sky=-1.
	sky_cpu=-1.
	primary=-1.
	water=-1.
	water_cpu=-1.
	if not device:return
	var tag:=device.get_captured_timestamps_frame()
	if tag==previous:return
	previous=tag
	stamp=tag
	var sky_start:=-1
	var sky_submit:=-1
	var main_begin:=-1
	var water_begin:=-1
	var submit_begin:=-1
	for i in device.get_captured_timestamps_count():
		var item:=device.get_captured_timestamp_name(i)
		if not sky_begin.is_empty() and item==sky_begin:
			sky_start=device.get_captured_timestamp_gpu_time(i)
			sky_submit=device.get_captured_timestamp_cpu_time(i)
		elif item==sky_end and sky_start>=0:
			sky=(device.get_captured_timestamp_gpu_time(i)-sky_start)*.000001
			sky_cpu=(device.get_captured_timestamp_cpu_time(i)-sky_submit)*.001
		elif item==first_label:
			main_begin=device.get_captured_timestamp_gpu_time(i)
		elif item==last_label and main_begin>=0:
			primary=(device.get_captured_timestamp_gpu_time(i)-main_begin)*.000001
			read_main+=1
		elif not reflection_start.is_empty() and item==reflection_start:
			water_begin=device.get_captured_timestamp_gpu_time(i)
			submit_begin=device.get_captured_timestamp_cpu_time(i)
		elif item==reflection_end and water_begin>=0:
			water=(device.get_captured_timestamp_gpu_time(i)-water_begin)*.000001
			water_cpu=(device.get_captured_timestamp_cpu_time(i)-submit_begin)*.001
			read_water+=1
