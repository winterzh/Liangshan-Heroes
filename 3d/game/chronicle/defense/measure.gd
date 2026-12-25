extends Node
## Explicit opt-in from tools/sample.ps1. Export templates ignore --script, so
## guard both the entry point and this fixture against using a player's profile.
const Journal=preload("res://chronicle/archive/journal.gd")
const DIR:="user://metrics/"
var app
var stage
var b:SagaBattle
var n:=0
var duration:=10.
var warm:=4.
var record:Dictionary
var view:RID
var water_view:RID
var render_clock=preload("res://chronicle/defense/render_sample.gd").new()
var path:=""
var roster:Array[SagaUnit]=[]
var health:Dictionary={}
var struck:Dictionary={}
var hits:=0
var rows:Array=[]
var visible_range:=[2147483647,0]
var peak_video:=0.
var loaded_at:=-1
var opened:=0
var begin:=0
var prev:=0
var tick0:=0
var active:=false
var patrol:=false
var epic:=false
var spectator:RefCounted
var clock=preload("res://chronicle/defense/cost_sample.gd").new()
var last_wave:=-1
var visible_now:=0
var census:=Vector3i.ZERO
var max_mobile:=0
var last_count:=-1.

func _population()->void:
	census=Vector3i.ZERO
	for u:SagaUnit in b.units:
		if not is_instance_valid(u) or u.hp<=0. or u.is_building or u.is_resource:continue
		if u.faction==0:census.x+=1
		elif u.faction==1:census.y+=1
		else:census.z+=1
	max_mobile=maxi(max_mobile,census.x+census.y+census.z)
	last_count=b.time_played

func _composition()->Dictionary:
	var data:={}
	for u:SagaUnit in b.units:
		if not is_instance_valid(u) or u.hp<=0. or u.is_resource:continue
		var key:=str(u.faction)+"/"+u.key
		data[key]=data.get(key,0)+1
	return data

static func isolated()->bool:
	return OS.get_user_data_dir().replace("\\","/").contains("/.cache/measure/")

func setup(host,flags:Dictionary)->void:
	app=host
	if not isolated():return _fail("Use the project's isolated measurement directory")
	if flags.has("quality"):Settings.set_preset(clampi(int(flags.quality),0,2))
	Settings.edge_scroll=false
	Settings.auto_frame_pacing=false
	if Settings.startup_display_sample:Settings.startup_display_sample.release()
	var tag:=str(flags.defense_meter).validate_filename().substr(0,96)
	path=DIR+tag
	n=clampi(int(flags.get("total",0)),0,600)
	duration=clampf(float(flags.get("seconds",10)),1.,180.)
	warm=clampf(float(flags.get("warmup",4)),1.,45.)
	if tag.begins_with(".") or tag.is_empty() or n%2:return _fail("Choose a valid series name and an even head count")
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))!=OK:return _fail("No metrics folder")
	var replay:=not n and flags.has("wave_sample")
	epic=flags.has("epic_run")
	if epic and n:return _fail("A full campaign must start with its own army.")
	var automated:=epic or flags.has("wave_ai")
	if epic:duration=2320.
	process_mode=Node.PROCESS_MODE_ALWAYS
	add_child(clock)
	if replay:
		var row:=Journal.load_file(DIR+"wave.bin")
		if row.is_empty() or row.options.id!="skirmish" or not app.launch(row.options,row):return _fail("Invalid QA wave")
	else:
		var setup:={"id":"skirmish","seed":260917,"defense_waves":60 if epic or flags.has("long_game") else 30,
			"ai_friendly":automated,"auto_camera":false,"scale_on":false,"enemy_mult":1.,"hero_mult":1.}
		if not automated:setup.auto_micro_level=0
		if flags.has("unveil"):setup.reveal_map=true
		if not app.launch(setup):return _fail("Cannot initialize map")
	stage=app.screen
	b=stage.battle
	patrol=flags.has("patrol_view")
	if flags.has("crowd_view"):
		spectator=preload("res://chronicle/defense/watch_field.gd").new()
		spectator.observe(stage,0.)
	if patrol and not replay:return _fail("Moving view needs a real wave checkpoint")
	if patrol:
		b._autocam_enabled=false
		_patrol(0.)
	if n and not _field():return _fail("Not enough open ground in camera")
	var vp:=get_viewport()
	view=vp.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view,true)
	var env:Environment=stage.region.weather_env.environment
	var sun:DirectionalLight3D=stage.region.sun
	var dia:=[]
	for k in ["no_shadow","no_reflection","no_ssao","no_hud","no_climate","full_mirror","profile"]:
		if flags.has(k):dia.append(k)
	if "full_mirror" in dia and stage.region.mirror:stage.region.mirror.crop_allowed=false
	if "no_shadow" in dia:sun.shadow_enabled=false
	if "no_reflection" in dia and stage.region.mirror:
		stage.region.mirror.release()
		stage.region.mirror.queue_free()
		stage.region.mirror=null
		stage.region.geo.water_mat.set_shader_parameter("mirrored",false)
	if stage.region.mirror:
		water_view=stage.region.mirror.get_viewport_rid()
		RenderingServer.viewport_set_measure_render_time(water_view,true)
	var cloud_view:=RID()
	var deck=stage.region.get("clouds")
	if deck and deck.field:
		cloud_view=deck.field.get_viewport_rid()
		RenderingServer.viewport_set_measure_render_time(cloud_view,true)
	render_clock.setup(view,water_view,cloud_view)
	if "no_ssao" in dia:env.ssao_enabled=false
	if "no_hud" in dia:
		stage.layer.hide()
		b.hud.hide()
	if flags.has("profile"):b._prof_on=true
	if "no_climate" in dia:stage.region.climate.hide()
	record={"version":ProjectSettings.get_setting("application/config/version"),"engine":Engine.get_version_info().string,
		"debug":OS.is_debug_build(),"backend":RenderingServer.get_current_rendering_method(),
		"api":RenderingServer.get_current_rendering_driver_name(),"device":RenderingServer.get_video_adapter_name(),
		"cpu":OS.get_processor_name(),"name":tag,"audio":AudioServer.get_driver_name(),"quality":stage.quality,
		"hud":b.hud.visible,"benchmark":n,"patrol":patrol,"scenario":"wave" if replay else ("pairs" if n else "opening"),
		"diagnostic":dia,"warmup_sec":warm,"target_seconds":duration,"tick_hz":Engine.physics_ticks_per_second,
		"scale_3d":vp.scaling_3d_scale,"taa":vp.use_taa,"ssao":env.ssao_enabled,"ssil":env.ssil_enabled,
		"shadow":sun.directional_shadow_max_distance,"fog":b.fog,"start_time":b.time_played}
	var profile=stage.region.lighting
	record["graphics"]={"id":Settings.selected_profile(),"options":Settings.graphics.duplicate(),
		"effective_aa":profile.effective_aa,"glow":env.glow_enabled,"volume":env.volumetric_fog_enabled,
		"relief":profile.relief_enabled,"planar":profile.reflection_enabled,"sun_angle":sun.light_angular_distance,
		"cascades":sun.directional_shadow_mode,"lod":vp.mesh_lod_threshold,"effects":Settings.effects_quality}
	record.merge({"epic_run":epic,"watch":spectator!=null,"seed":str(b.run_seed),"wave_total":b.level.presence_wave_total(),
		"friendly_ai":b.options.get("ai_friendly",false),"full_map":b.options.get("reveal_map",false),"steps":[]})
	process_priority=310
	process_physics_priority=310
	opened=Time.get_ticks_usec()
	active=true

func _field()->bool:
	# Two adjacent open tiles per pair, using real units and normal orders.
	# Increase HP only, to keep every participant on screen for the entire window.
	for guard in b.units_of(0,"liang_dao"):
		guard.order_stop()
		guard.stance=SagaUnit.STANCE_PASSIVE
	var eye=stage.eye
	var center:=Vector2(37.,66.)
	eye.recall({"x":center.x,"z":center.y,"pitch":62.,"yaw":12.,"dist":57.})
	var plots:Array=[]
	for y in range(21,44):
		for x in range(6,30,2):
			var q:=Vector2i(x,y)
			if not b.map.is_open_cell(q) or not b.map.is_open_cell(q+Vector2i.RIGHT):continue
			var a:=b.map.cell_to_world(q)
			var z:=b.map.cell_to_world(q+Vector2i.RIGHT)
			if not eye.contains(a,-26.) or not eye.contains(z,-26.):continue
			plots.append([((a+z)/32.-center).distance_squared_to(Vector2.ZERO),a,z])
	plots.sort_custom(func(a,z):return a[0]<z[0])
	if plots.size()*2<n:
		print("Available pairs ",plots.size())
		return false
	for i in range(n/2):
		var pair:Array=plots[i]
		var u:=b.spawn_unit("liang_dao",0,pair[1])
		var v:=b.spawn_unit("guan_dao",1,pair[2])
		u.order_attack(v,false,true)
		v.order_attack(u,false,true)
		for actor:SagaUnit in [u,v]:
			actor._cd=fposmod(roster.size()*.618033989,1.)
			actor.max_hp=100000.
			actor.hp=actor.max_hp
			roster.append(actor)
	return true

func _physics_process(_dt:float)->void:
	if not active:return
	clock.mark_step()
	if not begin:return
	var party:Array=roster if n else b.units
	for u:SagaUnit in party:
		if not is_instance_valid(u) or u.is_resource:continue
		if u.hp<float(health.get(u.entity_id,u.hp)):
			struck[u.entity_id]=true
			hits+=1
		health[u.entity_id]=u.hp

func _count(save:=false)->int:
	var seen:=0
	var lod:=[0,0,0]
	var party:Array=roster if n else b.units
	for u:SagaUnit in party:
		if not is_instance_valid(u):continue
		var fig=stage.people.get(u.entity_id)
		if not is_instance_valid(fig) or not fig.is_visible_in_tree() or not is_instance_valid(fig.body):continue
		if not stage.eye.is_position_in_frustum(fig.global_position+Vector3.UP):continue
		seen+=1
		if fig.lod in [0,1,2]:lod[fig.lod]+=1
	if save:record.lod_start=lod
	if begin or save:
		visible_range[0]=mini(visible_range[0],seen)
		visible_range[1]=maxi(visible_range[1],seen)
		peak_video=maxf(peak_video,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)/1048576.)
	visible_now=seen
	return seen

# Sweep both entrances and the inner keep over one full cycle. The actor AI,
# fog, effects, animation and gameplay tick still run exactly as in the save.
func _patrol(elapsed:float)->void:
	var theta:=TAU*clampf(elapsed/duration,0.,1.)
	b.camera.hold_manual_view()
	stage.eye.recall({"x":46.+13.*cos(theta),"z":72.+9.*sin(theta),
		"dist":44.+8.*cos(theta*2.),"pitch":45.+10.*sin(theta),"yaw":35.5+64.*sin(theta)})

func _process(_dt:float)->void:
	if not active:return
	var now:=Time.get_ticks_usec()
	if spectator and b.phase==b.Phase.FIGHT:spectator.observe(stage,_dt)
	if not begin:
		clock.complete()
		if now-opened>int((warm+50.)*1e6):return _fail("Warmup timed out. Visible: "+str(_count()))
		if loaded_at<0:
			if n and _count()<n:return
			loaded_at=now
		if now-loaded_at<int(warm*1e6):return
		var px:=DisplayServer.window_get_size()
		record.pixels=[px.x,px.y]
		record.vsync=DisplayServer.window_get_vsync_mode()
		record.max_fps=Engine.max_fps
		record.initial_units=b.units.size()
		record.initial_composition=_composition()
		record.start_wave=b.level.presence_wave()
		_population()
		record.camera=stage.eye.state()
		record.reflection=stage.region.mirror!=null and stage.region.mirror.active
		record.patches=stage.region.field.basin.centers.size()
		if stage.region.mirror:
			record.reflected_size=str(stage.region.mirror.size)
			record.projected_water=str(stage.region.field.basin.coverage)
			record.reflected_window=str(stage.region.mirror.rect)
		record.reflection_stride=stage.region.mirror.throttle if stage.region.mirror else 0
		record.contact_seconds=(loaded_at-opened)/1e6
		if _count(true)<n:return _fail("A participant left the camera")
		tick0=b._ai_tick_frame
		var marker:=FileAccess.open(path+".ready",FileAccess.WRITE)
		if not marker:return _fail("Cannot create marker")
		marker.store_line(str(OS.get_process_id()))
		marker.close()
		print("START ",record.name," tick ",tick0," participants ",record.lod_start)
		begin=Time.get_ticks_usec()
		prev=begin
		return
	var wave:int=b.level.presence_wave()
	var transition:=wave!=last_wave
	if transition or b.time_played-last_count>=.24:
		_population()
		_count()
	if transition:
		last_wave=wave
		record.steps.append({"wave":wave,"time":b.time_played,"wall":(now-begin)*.000001,"from_frame":rows.size(),"units":b.units.size(),"roster":[census.x,census.y,census.z],"kills":b.kills})
		if epic:print("PROGRESS ",wave," ",snappedf(b.time_played,.01)," sec ",rows.size()," frames armies ",census," kills ",b.kills)
	# The backend can return delayed measurements. Retain raw water timings
	# alongside the current submission mask, without assuming a one-frame delay.
	var refresh:bool=water_view.is_valid() and is_instance_valid(stage.region.mirror) and stage.region.mirror.active and stage.region.mirror.last_submission==Engine.get_process_frames()
	var water_ms:=RenderingServer.viewport_get_measured_render_time_gpu(water_view) if water_view.is_valid() else -1.
	var water_cpu:=RenderingServer.viewport_get_measured_render_time_cpu(water_view) if water_view.is_valid() else -1.
	render_clock.sample()
	# The interval ends here, before this frame is drawn. The two signals
	# enclose the preceding render submission on the CPU time line. Preserve
	# unmatched rows and the submission count to detect invalid pairings.
	var first:int=clock.first_step if clock.first_step else clock.frame_start
	rows.append([now-begin,now-prev,b._ai_tick_frame,b.time_played,hits,struck.size(),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
		RenderingServer.viewport_get_measured_render_time_gpu(view),RenderingServer.viewport_get_measured_render_time_cpu(view),
		wave,now-clock.frame_start,clock.physics_cost,clock.ticks,clock.highest_step,visible_now,census.x,census.y,census.z,
		int(refresh),water_ms,water_cpu,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_CANVAS),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION),
		render_clock.stamp,render_clock.primary,render_clock.water,render_clock.water_cpu,
		render_clock.sky,render_clock.sky_cpu,clock.submissions,clock.before_draw-prev,
		clock.after_draw-clock.before_draw,first-clock.after_draw,clock.frame_start-first-clock.physics_cost])
	clock.complete()
	prev=now
	var elapsed:=(now-begin)*.000001
	if patrol:_patrol(elapsed)
	if elapsed>=duration or (epic and b.phase==b.Phase.END):
		active=false
		_count()
		_end(elapsed)

func _dist(col:int,scale:=1.)->Dictionary:
	var values:=PackedFloat64Array()
	var total:=.0
	for row in rows:
		var v:float=row[col]*scale
		values.append(v)
		total+=v
	values.sort()
	var size:=values.size()
	return {"avg":total/size,"median":values[size/2],"p95":values[ceili(.95*size)-1],
		"p99":values[ceili(.99*size)-1],"max":values[-1]}

func _end(seconds:float)->void:
	var late:=0
	var slow:=0
	for row in rows:
		late+=int(row[1]>16667)
		slow+=int(row[1]>33333)
	record.merge({"fps":rows.size()/seconds,"frame_ms":_dist(1,.001),"gpu_view_ms":_dist(8),"cpu_view_ms":_dist(9),
		"calls":_dist(6),"primitives":_dist(7),"video_alloc_mib":peak_video,"frames":rows.size(),"seconds":seconds,
		"above_16_67ms":late,"above_33_33ms":slow,"tick_range":[tick0,b._ai_tick_frame],"hz":(b._ai_tick_frame-tick0)/seconds,
		"hits":hits,"damaged":struck.size(),"stage":b.level.id(),"end_time":b.time_played,
		"centers_in_frustum":visible_range,"end_camera":stage.eye.state()})
	record.merge({"process_ms":_dist(11,.001),"physics_ms_per_frame":_dist(12,.001),"max_mobile":max_mobile,
		"end_wave":b.level.presence_wave(),"terminal":b.phase==b.Phase.END,"victory":b.won,"kills":b.kills,
		"end_composition":_composition(),"camera_trips":spectator.moves if spectator else 0,"time_scale":Engine.time_scale})
	var result:=FileAccess.open(path+".json",FileAccess.WRITE)
	var csv:=FileAccess.open(path+".csv",FileAccess.WRITE)
	if not result or not csv:return _fail("No output files")
	result.store_string(JSON.stringify(record,"\t")+"\n")
	result.close()
	csv.store_line("wall_us,frame_us,tick,scenario_seconds,hp_decreases,unique_damaged,calls,primitives,viewport_gpu_ms,viewport_render_cpu_ms,wave,scene_process_us,scene_physics_us,ticks,heaviest_tick_us,visible,friend,foe,other,planar_update,water_gpu_ms,water_cpu_ms,compiled_canvas,compiled_mesh,compiled_surface,compiled_draw,compiled_specialization,rd_frame,rd_view_ms,rd_water_ms,rd_water_cpu_ms,rd_cloud_ms,rd_cloud_cpu_ms,submissions,before_draw_us,draw_span_us,after_draw_us,physics_gap_us")
	for row in rows:csv.store_line("%d,%d,%d,%.4f,%d,%d,%d,%d,%.5f,%.5f,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%.5f,%.5f,%d,%d,%d,%d,%d,%d,%.6f,%.6f,%.6f,%.6f,%.6f,%d,%d,%d,%d,%d"%row)
	csv.close()
	print("SAMPLE ",record.name," fps %.2f P95 %.3f ms GPU %.3f ms hits %d damaged %d"%[record.fps,record.frame_ms.p95,record.gpu_view_ms.avg,hits,struck.size()])
	await RenderingServer.frame_post_draw
	var img:=get_viewport().get_texture().get_image()
	if record.pixels!=[img.get_width(),img.get_height()]:return _fail("Capture dimensions")
	app.finish.call_deferred(img.save_png(path+".png"))

func _fail(detail:String)->void:
	active=false
	push_error("Defense measurement: "+detail)
	app.finish.call_deferred(3)
