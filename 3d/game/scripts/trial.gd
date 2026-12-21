extends Node
## Opt-in release benchmark. Every frame is rendered and the normal physics,
## UI, sound mixer and events stay active. Disk and image readbacks follow sampling.
const Game=preload("res://scripts/encounter.gd")
const LOG_DIR:="user://metrics/"
var app:Node
var game:Game
var view:RID
var active:=false
var running:=false
var trial_name:=""
var window_sec:=12.
var warmup_sec:=4.
var start_us:=0
var previous_us:=0
var begin_tick:=-1
var damage0:=0
var revived0:=0
var triggered:=-1
var ignition:=-1
var next_order:=0
var campaign:=false
var record:={}
var rows:Array[Array]=[]
var first_population:={}
var max_video:=0.
var min_shown:=10000
var max_shown:=0
var max_hits:=0
var min_hits:=10000

func setup(node:Node,screen:Game,params:Dictionary) -> void:
	app=node
	game=screen
	view=game.get_viewport().get_viewport_rid()
	trial_name=str(params.get("trial","local")).validate_filename().substr(0,84)
	if trial_name.is_empty() or trial_name.begins_with("."):
		trial_name="local"
	window_sec=clampf(float(params.get("seconds",12)),1.,180.)
	warmup_sec=clampf(float(params.get("warmup",4)),.5,45.)
	campaign=not game.b.benchmark and not params.has("observe")
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(LOG_DIR))!=OK:
		push_error("Cannot create isolated measurement folder.")
		node.finish.call_deferred(2)
		return
	if Settings.startup_display_sample:Settings.startup_display_sample.release()
	RenderingServer.viewport_set_measure_render_time(view,true)
	var windows:=DisplayServer.window_get_size()
	var viewport:=game.get_viewport()
	var stamp:=Engine.get_version_info()
	record={
		"version":ProjectSettings.get_setting("application/config/version"),"engine":stamp.string,"debug":OS.is_debug_build(),
		"backend":RenderingServer.get_current_rendering_method(),"api":RenderingServer.get_current_rendering_driver_name(),
		"device":RenderingServer.get_video_adapter_name(),"cpu":OS.get_processor_name(),"name":trial_name,
		"window":[windows.x,windows.y],"scale_3d":viewport.scaling_3d_scale,
		"vsync":DisplayServer.window_get_vsync_mode(),"quality":game.quality,"hud":game.hud.visible,
		"benchmark":game.b.benchmark,"campaign":campaign,"warmup_sec":warmup_sec,
		"target_seconds":window_sec,"audio":AudioServer.get_driver_name(),
		"camera":[game.cam.point.x,game.cam.point.y,game.cam.distance,game.cam.tilt,game.cam.yaw],
		"taa":viewport.use_taa,"ssao":game.world.env.ssao_enabled,"ssil":game.world.env.ssil_enabled,
		"shadow":game.world.sun.directional_shadow_max_distance,"tick_hz":Engine.physics_ticks_per_second
	}
	process_priority=285
	active=true

func _process(_dt:float) -> void:
	if not active:
		return
	if not is_instance_valid(game) or game.released:
		set_process(false)
		return
	var s:=game.b
	if not running:
		if s.tick<roundi(warmup_sec*30.):
			return
		var px:=DisplayServer.window_get_size()
		record["pixels"]=[int(px.x),int(px.y)]
		_root_count(true)
		record["initial_roster"]=first_population
		damage0=s.damage_events
		revived0=s.replenished
		begin_tick=s.tick
		next_order=s.tick+11
		running=true
		print("START ",trial_name," at ",s.tick)
		var marker:=FileAccess.open(LOG_DIR+trial_name+".ready",FileAccess.WRITE)
		if marker:
			marker.store_line(str(OS.get_process_id()))
			marker.close()
		start_us=Time.get_ticks_usec()
		previous_us=start_us
		return
	var now:=Time.get_ticks_usec()
	var elapsed:=(now-start_us)*.000001
	var frame_us:=now-previous_us
	previous_us=now
	var gpu:=RenderingServer.viewport_get_measured_render_time_gpu(view)
	var cpu:=RenderingServer.viewport_get_measured_render_time_cpu(view)
	var calls:=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var prim:=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	var step:=s.tick
	min_hits=mini(s.last_fighting,min_hits)
	max_hits=maxi(s.last_fighting,max_hits)
	if rows.size()%30==0:
		_root_count(false)
		max_video=maxf(max_video,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)/1048576.)
	rows.append([now-start_us,frame_us,step,s.mission.stage,s.damage_events,s.last_fighting,calls,prim,gpu,cpu])
	if elapsed>=window_sec or (campaign and s.mission.ended()):
		active=false
		_complete(elapsed)
		return
	if campaign and not s.mission.ended():
		if triggered!=s.mission.stage and step>=next_order:
			triggered=s.mission.stage
			game.primary()
			next_order=step+21
		elif s.mission.can_ignite(s):
			if ignition<0:
				ignition=step+37
			if step>=ignition:
				game.primary()
				next_order=step+24
		elif triggered==s.mission.stage:
			next_order=step+13

func _root_count(first:bool) -> void:
	var on_screen:=0
	var detail:=[0,0,0]
	for v in game.proxies:
		if first:
			first_population[v.unit.kind]=first_population.get(v.unit.kind,0)+1
		if v.visible and game.cam.is_position_in_frustum(v.position+Vector3.UP*v.height*.58):
			on_screen+=1
			if v.current_lod in [0,1,2]:
				detail[v.current_lod]+=1
	if first:
		record["lod_start"]=detail
	min_shown=mini(min_shown,on_screen)
	max_shown=maxi(max_shown,on_screen)

func _dist(col:int,scale:=1.) -> Dictionary:
	var x:=PackedFloat64Array()
	var sum:=.0
	x.resize(rows.size())
	for i in rows.size():
		x[i]=rows[i][col]*scale
		sum+=x[i]
	x.sort()
	var n:=x.size()
	return {"avg":sum/n,"median":x[n/2],"p95":x[ceili(.95*n)-1],"p99":x[ceili(.99*n)-1],"max":x[n-1]}

func _complete(seconds:float) -> void:
	var s:=game.b
	var n:=rows.size()
	var late:=0
	var slow:=0
	for item in rows:
		late+=int(item[1]>16667)
		slow+=int(item[1]>33333)
	var info:={"fps":n/seconds,"frame_ms":_dist(1,.001),"gpu_view_ms":_dist(8),"cpu_view_ms":_dist(9),
		"calls":_dist(6),"primitives":_dist(7),"video_alloc_mib":max_video,"frames":n,"seconds":seconds,
		"above_16_67ms":late,"above_33_33ms":slow,"tick_range":[begin_tick,s.tick],"hz":(s.tick-begin_tick)/seconds,
		"hits":s.damage_events-damage0,"revivals":s.replenished-revived0,"stage":s.mission.stage,"fighting":[min_hits,max_hits],
		"centers_in_frustum":[min_shown,max_shown]}
	record.merge(info,true)
	print("TRIAL ",trial_name," ",record.pixels," %.2f fps, med %.3f ms, p95 %.3f ms, p99 %.3f ms, GPU %.3f ms | %d frames "%[info.fps,info.frame_ms.median,info.frame_ms.p95,info.frame_ms.p99,info.gpu_view_ms.avg,n],info.centers_in_frustum," hits ",info.hits," stage ",info.stage)
	var prefix:=LOG_DIR+trial_name
	var d:=FileAccess.open(prefix+".json",FileAccess.WRITE)
	var csv:=FileAccess.open(prefix+".csv",FileAccess.WRITE)
	if not csv or not d:
		app.finish.call_deferred(3)
		return
	d.store_string(JSON.stringify(record,"\t")+"\n")
	d.close()
	csv.store_line("wall_us,frame_us,tick,stage,cumulative_hits,fighting,calls,primitives,viewport_gpu_ms,viewport_render_cpu_ms")
	for row in rows:
		csv.store_line("%d,%d,%d,%d,%d,%d,%d,%d,%.5f,%.5f"%row)
	csv.close()
	await RenderingServer.frame_post_draw
	var img:=game.get_viewport().get_texture().get_image()
	if record.pixels!=[img.get_width(),img.get_height()]:
		push_error("Window and screenshot dimensions differ %s / %s"%[record.pixels,img.get_size()])
		app.finish.call_deferred(4)
		return
	var err:=img.save_png(prefix+".png")
	print("VERIFY ",img.get_size()," ",error_string(err))
	app.finish.call_deferred(err)
