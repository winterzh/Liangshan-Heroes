extends Node3D

const Actor = preload("res://scripts/actor.gd")
const Gallery = preload("res://ui/gallery.gd")
const Cast = preload("res://chronicle/ensemble/cast.gd")
const Diorama = preload("res://chronicle/front/diorama.gd")
const Repertoire = preload("res://chronicle/front/repertoire.gd")
const Roster = preload("res://chronicle/exercise/roster.gd")
var skill_kit: Array = []
var technique := -1
var rearmed := false
var source_clips: Array = []
var display_state := {}
const Study=preload("res://chronicle/exercise/study.gd")
var study: Study
var gestures := preload("res://chronicle/exercise/studio_gesture78.gd").new()
var framing:=false
var normal_angles:=Vector2.ZERO
var target_yaw:=.0
var target_pitch:=.0
var manual_orbit:=false
var lens_shift:=.071
var target_shift:=.071
const PortraitLens=preload("res://chronicle/front/portrait_lens.gd")
const Lens=preload("res://chronicle/interface/folio_lens.gd")
const ALIASES := {"lin_chong":"linchong","liu_tang":"liutang","gongsun_sheng":"gongsun"}

var ritual=preload("res://effects/ritual.gd").new()
var args := {}
var actor: Actor
var available: Array[String] = []
var all_roles: Array[String] = []
var return_to := {}
var leaving := false
var hero := "gongsun"
var hud: Gallery
var yaw := 0.0
var pitch := 0.0
var radius := 4.8
var focal_height := .83
var goal_radius := 4.8
var goal_height := .83
var orbit := false
var closeup := false
var stone_mat: ShaderMaterial
var air_time:=.0
var surface_clock:=preload("res://chronicle/terrain/surface_motion.gd").new()
var wind := 0.0
var cinema := false
var right_drag := false
var left_drag := false
const Handset=preload("res://scripts/touch_shell.gd")
var _fingers:={}
var _multi:=false
var sky_material: ShaderMaterial
var landscape: Landscape
const Landscape = preload("res://scripts/landscape.gd")
const Reflection = preload("res://scripts/reflection.gd")
var mirror: Reflection
var lighting=preload("res://scripts/lighting.gd").new()
var sky_env: Environment
var sun: DirectionalLight3D
var cam: Camera3D

func _ready() -> void:
	get_viewport().mesh_lod_threshold = 0.0
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	sky_env = env
	sky_material = ShaderMaterial.new()
	sky_material.shader = preload("res://shaders/scroll_sky.gdshader")
	env.sky.sky_material = sky_material
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("dbe6ef")
	env.ambient_light_energy = 0.39
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 4.4
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.light_color = Color("fff0d8")
	sun.light_energy = 1.47
	sun.rotation_degrees = Vector3(-37, -47, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 7.5
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 0.5
	add_child(sun)
	var rim := DirectionalLight3D.new()
	rim.light_color = Color("a6d9fc")
	rim.light_volumetric_fog_energy = .39
	rim.light_energy = 1.589
	rim.light_specular = .565
	rim.rotation_degrees = Vector3(-24, 136, 0)
	add_child(rim)
	# Cool diffuse light scattered from the lake. Keep the light in the
	# world as the user orbits. It adds no shadow pass or volumetric beam.
	var fill:=DirectionalLight3D.new()
	fill.name="LakeFill"
	fill.light_color=Color("cee3e9")
	fill.rotation_degrees=Vector3(5.,46.,.0)
	fill.light_specular=.15
	fill.light_volumetric_fog_energy=.0
	fill.light_energy=.252
	add_child(fill)
	stone_mat = ShaderMaterial.new()
	stone_mat.shader = preload("res://shaders/stone.gdshader")
	for i in 3:
		var stage := MeshInstance3D.new()
		var stone := CylinderMesh.new()
		stone.top_radius = 1.38 + i*.078
		stone.bottom_radius = 1.40 + i*.078
		stone.height = .127
		stone.radial_segments = 96
		stone.material = stone_mat
		stage.mesh = stone
		stage.position.y = -.0635-i*.127
		add_child(stage)
	landscape = Landscape.new()
	add_child(landscape)
	preload("res://scripts/ranges.gd").build(landscape,Vector3(0.,-.41,0.),.353)
	landscape.gallery()
	add_child(ritual)
	ritual.setup(Vector3.ZERO,true)
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 6.9
	env.fog_depth_end = 58.
	env.fog_density = .89
	env.fog_depth_curve = .81
	env.fog_aerial_perspective = .34
	env.fog_sky_affect = .05
	env.fog_light_color = Color("b1cec5")
	env.fog_light_energy = .97
	env.fog_height = .09
	env.fog_height_density = 0.
	cam = Camera3D.new()
	cam.fov = 28.0
	cam.near = 0.025
	add_child(cam)
	mirror = Reflection.new()
	add_child(mirror)
	mirror.setup(cam,landscape.lake,landscape.water_mat)
	lighting.setup(env,sun,cam,true)
	sync_graphics()
	Settings.settings_applied.connect(sync_graphics)
	for entry in Gallery.RECORDS:
		if ResourceLoader.exists("res://models/%s.glb" % entry):
			available.append(entry)
	all_roles.assign(available)
	if not args.has("clean"):
		for role in Diorama.roles():
			if role in Cast.Catalogue.MEMBERS:
				all_roles.append(role)
		if args.get("gallery_return") is Dictionary:
			return_to = args.gallery_return.duplicate(true)
			args.erase("gallery_return")
		if args.get("gallery_state") is Dictionary:
			display_state=args.gallery_state.duplicate(true)
			args.erase("gallery_state")
	var requested: String = display_state.get("hero",args.get("model","gongsun"))
	hero = ALIASES.get(requested,requested)
	if not hero in all_roles and not Diorama.supports(hero):
		hero = "gongsun"
	yaw = deg_to_rad(float(args.get("yaw",23.)))
	if not args.has("clean") and not args.has("yaw"):
		yaw=PortraitLens.opening_yaw(hero,yaw)
	pitch = deg_to_rad(float(args.get("pitch",6.)))
	orbit = args.has("orbit")
	if not display_state.is_empty():
		yaw=display_state.get("yaw",yaw)
		pitch=display_state.get("pitch",pitch)
		orbit=display_state.get("orbit",false)
	cinema = args.has("clean")
	normal_angles=display_state.get("normal_angles",Vector2(yaw,pitch))
	manual_orbit=display_state.get("manual_orbit",false)
	_show_actor(hero)
	var tag: String = args.get("clip","Idle")
	if not cinema and return_to.get("page")=="codex":
		var book: Dictionary = return_to.get("book_state",{}).get("state",{})
		if book.get("codex_preview",false) or book.get("codex_tab",-1)==6:
			tag = str(book.get("codex_action","Idle"))
		else:
			tag = "Idle"
	if not cinema and tag=="Attack":tag=basic_clip()
	if tag in actor.available:
		actor.play(tag,true,true)
	if args.has("time"):
		actor.seek(float(args.time))
		actor.paused = true
	if not cinema:
		var layer := CanvasLayer.new()
		add_child(layer)
		hud = Gallery.new()
		layer.add_child(hud)
		hud.setup(self)
		var opening_skill:=str(args.get("gallery_ability",""))
		args.erase("gallery_ability")
		if not display_state.is_empty():
			hud.restore(display_state)
			var skill:int=display_state.get("technique",-1)
			if skill>=0:
				preview_skill(skill)
			elif display_state.get("clip","Idle") in actor.available:
				set_clip(actor.available.find(display_state.clip))
			closeup=display_state.get("closeup",false)
		elif not opening_skill.is_empty():
			for entry:Dictionary in skill_kit:
				if entry.id==opening_skill:
					preview_skill(entry.slot)
					if framing:
						yaw=target_yaw
						pitch=target_pitch
						framing=false
					break
	_reset_view()
	goal_radius = float(args.get("dist",goal_radius))
	goal_height = float(args.get("at",goal_height))
	if not display_state.is_empty():
		goal_radius=display_state.get("radius",goal_radius)
		goal_height=display_state.get("height",goal_height)
	lens_shift=target_shift
	if hud:get_viewport().size_changed.connect(_reframe)
	radius = goal_radius
	focal_height = goal_height
	_camera()

func _reframe()->void:
	if not manual_orbit and not orbit and not closeup:
		_reset_view()

func _clear_skill()->void:
	gestures.clear()
	if not study:return
	study.clear()
	if not manual_orbit and not orbit:
		framing=false
		pitch=normal_angles.y
		yaw=normal_angles.x

func _show_actor(which:String) -> void:
	_clear_skill()
	rearmed=false
	technique=-1
	_wear(which)
	source_clips=actor.available.duplicate()
	if not args.has("clean"):skill_kit=Roster.skills(which)

func _wear(which:String) -> void:
	gestures.clear()
	if actor:
		remove_child(actor)
		actor.queue_free()
	actor = gestures.new_actor("" if args.has("clean") else which)
	add_child(actor)
	actor.setup(Cast.model_id(which,"",0))
	if not args.has("clean"):
		# AnimationTree transitions by name. This array belongs to this preview only.
		actor.available = Repertoire.ordered(actor.available)
	Cast.dress(actor,which,"",1 if which.begins_with("guan_") else 0,0)
	actor.preview_loop = true
	if not args.has("clean"):
		if actor.has_method("set_presence"):
			actor.call("set_presence",Roster.identity(which),true)
	print("Model ",which," | Bones ",actor.rig.get_bone_count()," | Clips ",actor.player.get_animation_list())

func remember() -> Dictionary:
	var state := {"hero":hero, "clip":actor.clip, "technique":technique,
		"yaw":yaw, "pitch":pitch, "radius":goal_radius, "height":goal_height,
		"closeup":closeup,"orbit":orbit,"manual_orbit":manual_orbit,"normal_angles":normal_angles}
	if hud:
		state.merge(hud.remember())
	return state

func primary() -> void:
	if leaving:return
	if get_parent().has_method("start_exercise"):
		leaving=true
		var back:={"gallery":remember(),"return_to":return_to.duplicate(true)}
		if get_parent().has_method("_open_drill"):
			back.model=hero
			get_parent()._on_action("wind",back)
		else:
			get_parent().start_exercise.call_deferred(hero,back)
	else:
		get_parent().open.call_deferred("battle")

func exercise_aborted(message:String)->void:
	leaving=false
	if hud and hud.commit_button and not message.is_empty():
		hud.commit_button.tooltip_text=Localize.text(message)

func resume() -> void:
	if leaving:return
	if preload("res://chronicle/exercise/record.gd").exists() and get_parent().has_method("resume_exercise"):
		_resume_saved.call_deferred()
	elif preload("res://scripts/logic/archive.gd").exists():
		get_parent().open.call_deferred("resume")

func _resume_saved()->void:
	if not is_inside_tree() or leaving:return
	leaving=true
	var app=get_parent()
	var back:={"gallery":remember(),"return_to":return_to.duplicate(true)}
	if app.has_method("_load_drill"):
		app._on_action("load_exercise",back)
		return
	if not app.resume_exercise(back):
		leaving=false
		if hud and hud.resume_button:
			hud.resume_button.text="不可读"
			hud.resume_button.tooltip_text="进度无法读取，旧档仍保留。"

func sync_graphics() -> void:
	if not is_inside_tree() or leaving:return
	var preset := clampi(int(args.get("quality", Settings.quality)),0,2)
	if lighting.quality != preset or lighting.options != Settings.graphics:
		lighting.set_quality(preset)
	lighting.focus(radius,true)
	# 首页与人物志使用不同的相机驱动。反射开关与实际材质都应跟随画质改动。
	mirror.active = lighting.reflection_enabled
	landscape.water_mat.set_shader_parameter("mirrored",mirror.active)

func release() -> void:
	_clear_skill()
	if Settings.settings_applied.is_connected(sync_graphics):
		Settings.settings_applied.disconnect(sync_graphics)
	mirror.release()

func open_biography(unit:String)->void:
	if leaving or not get_parent().has_method("home"):return
	leaving=true
	# 若从图鉴出来，改看当前角色的生平，保留原先通向主页或战役的返回栈。
	# 直接进入人物志则只保存一次观察位置，避免图鉴和人物志反复嵌套。
	var request:=return_to.duplicate(true) if return_to.get("page")=="codex" else {
		"page":"codex","gallery_back":{"model":hero,"gallery_state":remember(),"return_to":return_to.duplicate(true)}}
	var book:Dictionary=request.get("book_state",{})
	var state:Dictionary=book.get("state",{})
	state.merge({"codex_id":unit,"codex_tab":-1,"codex_lore":true,"codex_preview":false,
		"codex_return_lore":true,"codex_search":"","codex_trail":[],"codex_chapter":"","codex_owner":""},true)
	for field in ["codex_scroll","codex_reading","codex_action"]:state.erase(field)
	book.state=state
	book.focused="Biography"
	request.book_state=book
	get_parent().home.call_deferred(request)

func go_back() -> void:
	if leaving:
		return
	leaving = true
	if get_parent().has_method("home"):
		get_parent().home.call_deferred(return_to.duplicate(true))
	else:
		get_parent().open.call_deferred("home")

func preview_skill(slot:int) -> void:
	for entry in skill_kit:
		if entry.slot!=slot:continue
		var unit:=Roster.identity(hero)
		var equipped:String=ALIASES.get(unit,unit)
		if not rearmed and equipped!=hero and Diorama.supports(equipped):
			_wear(equipped)
			rearmed=true
		var tag:=gestures.begin(actor,entry,hero)
		if tag not in actor.available:return
		technique=slot
		actor.paused=false
		actor.play(tag,true,true)
		gestures.seek(actor,0.)
		if not study:
			study=Study.new()
			add_child(study)
		study.begin(entry,unit)
		study.sync(actor)
		var ground:bool=entry.data.get("effect",{}).get("kind","") in ["echo","fissure","ice_wall","black_rain","fire_dot","orbit_axes","charge","ward","chrono","sector_nuke","fire_line","fire_trail"] or entry.id in ["lu_zhishen_e","li_jun_q","zhang_heng_e"]
		var reach:bool=study.studio.kind in ["bolt","hook","charge","sector_nuke","line_nuke","pull","swap","blink","blink_shot"]
		var opening:=Lens.opening(unit,entry.id,tag,ground,reach)
		target_yaw=deg_to_rad(opening.x)
		target_pitch=deg_to_rad(opening.y)
		if not manual_orbit and not orbit:
			framing=true
		closeup=false
		_reset_view()
		if hud:
			hud.sync()
		return

func basic_clip() -> String:
	return "BasicStrike" if "BasicStrike" in source_clips and hero!="tong_guan" else "Attack"

func play_motion(clip:String) -> void:
	set_clip(source_clips.find(clip))

func set_clip(index: int) -> void:
	if index<0 or index>=source_clips.size():
		return
	_clear_skill()
	if rearmed:
		_wear(hero)
		rearmed=false
	technique=-1
	var tag:String=source_clips[index]
	actor.play(basic_clip() if tag=="Attack" and not cinema else tag,true)
	actor.paused = false
	closeup = false
	_reset_view()
	if hud:
		hud.sync()

func change_actor(index: int) -> void:
	if index<0 or index>=available.size() or available[index]==hero:
		return
	hero = available[index]
	if not manual_orbit and not orbit and not args.has("clean") and not args.has("yaw"):
		normal_angles.x=PortraitLens.opening_yaw(hero,deg_to_rad(23.))
		yaw=normal_angles.x
	_show_actor(hero)
	actor.play("Idle",true,true)
	_reset_view()
	if hud:
		hud.sync()

func _reset_view() -> void:
	target_shift=.071
	if not args.has("clean") and not closeup:
		var ability:=str(study.active) if technique>=0 and study else ""
		var opening:=PortraitLens.opening_yaw(hero,deg_to_rad(23.))
		var angle:=Vector2(target_yaw,target_pitch) if technique>=0 else Vector2(opening,deg_to_rad(6.))
		var room:=Vector2.ONE
		# 普攻与待机也会举刀、横移。与技能演示共用当前面板的可见区域。
		if hud and hud.controls and hud.shelf.has_area() and hud.size.x>0. and hud.size.y>0.:
			# HUD 与镜头使用同一逻辑画布。触控安全边距已计入右栏和播放条位置。
			room=Vector2(hud.shelf.position.x,hud.controls.position.y)/hud.size
		var frame:=Lens.solve(actor,angle,get_viewport().get_visible_rect().size.aspect(),ability,room)
		if frame.x>0.:
			goal_radius=frame.x
			goal_height=frame.y
			target_shift=frame.z
			return
	goal_radius = 4.15 if cinema else 4.94
	goal_height = .93 if cinema else .84
	var model:String=ALIASES.get(Roster.identity(hero),Roster.identity(hero)) if rearmed else hero
	if model=="gongsun" and (actor.clip=="Cast" or actor.clip in Actor.ROUTINES):
		goal_radius = 5.54 if cinema else 6.46
		goal_height = 1.23 if cinema else 1.05
	if model=="linchong":
		goal_radius = 5.0 if cinema else 5.59
		if actor.clip in ["Attack","Cast","Hurt"] or actor.clip in Actor.ROUTINES:
			goal_radius += .38
			goal_height = 1.0
	if model in Cast.Catalogue.MEMBERS:
		var scale_factor := float(Cast.Catalogue.MEMBERS[model][0])
		goal_radius *= scale_factor
		goal_height = .88*scale_factor
		if model=="lu_zhishen" and actor.clip in Actor.ROUTINES:
			goal_radius += 1.48 if actor.clip=="ZenCharge" else .98
			goal_height = 1.11 if actor.clip=="ZenCharge" else 1.04
	if not cinema and technique>=0:
		goal_radius=maxf(goal_radius,5.81)
		goal_height=maxf(goal_height,1.02)
		if model in ["hua_rong","wu_song","gongsun","yan_qing"] and actor.clip!="Attack":
			goal_radius=maxf(goal_radius,6.42)
			goal_height=maxf(goal_height,1.13)
	if actor.clip == "Fall":
		goal_radius = 4.96
		goal_height = .75
	if closeup:
		goal_height = 1.51
		if model in Cast.Catalogue.MEMBERS:
			goal_height *= float(Cast.Catalogue.MEMBERS[model][0])
		goal_radius = 1.81

func toggle_zoom() -> void:
	closeup = not closeup
	_reset_view()
	if hud:
		hud.sync()

func toggle_orbit() -> void:
	framing=false
	manual_orbit=true
	orbit = not orbit
	if hud:
		hud.sync()

func toggle_playback() -> void:
	actor.paused = not actor.paused

func scrub(progress: float) -> void:
	actor.paused = true
	gestures.seek(actor,progress * actor.duration)
	if study and study.visible:study.sync(actor)

func _process(delta: float) -> void:
	var dt := minf(delta,.08)
	if orbit:
		yaw += dt*.36
	var edit := get_viewport().gui_get_focus_owner() is LineEdit
	if not cinema and not edit and (Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_S)):
		manual_orbit=true
		framing=false
	if framing and not orbit:
		yaw=lerp_angle(yaw,target_yaw,1.-exp(-11.*dt))
		pitch=lerpf(pitch,target_pitch,1.-exp(-11.*dt))
		if absf(angle_difference(target_yaw,yaw))+absf(pitch-target_pitch)<.0005:
			framing=false
	if not edit and (Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)):
		yaw -= 1.8*dt
	if not edit and (Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)):
		yaw += 1.8*dt
	if not edit and ((not hud and Input.is_key_pressed(KEY_W)) or Input.is_key_pressed(KEY_UP)):
		pitch = minf(1.18,pitch+1.32*dt)
	if not edit and (Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)):
		pitch = maxf(-.23,pitch-1.32*dt)
	gestures.advance(actor,dt*(hud.pace if hud else 1.))
	if study and study.visible:
		study.sync(actor)
	var t := actor.elapsed
	ritual.sync(t if actor.clip=="Cast" and hero=="gongsun" else -1.,lighting.quality)
	wind = smoothstep(.28,.94,t)*(1.-smoothstep(1.65,2.,t)) if actor.clip=="Cast" and hero=="gongsun" else 0.
	stone_mat.set_shader_parameter("ritual",wind)
	if not actor.paused:
		air_time+=dt*(hud.pace if hud else 1.)
	surface_clock.advance(air_time,wind)
	landscape.gust(wind,.0,air_time,.0,surface_clock.drift)
	var spring := 1.0-exp(-11.*dt)
	radius = lerpf(radius,goal_radius,spring)
	focal_height = lerpf(focal_height,goal_height,spring)
	lens_shift=lerpf(lens_shift,target_shift,spring)
	_camera()

func _camera() -> void:
	var horizontal := Vector3(cos(yaw),0.,-sin(yaw))
	var point := Vector3.UP*focal_height
	if not cinema:
		point -= horizontal*radius*lens_shift
	var slope := maxf(pitch,asin(clampf((.066-focal_height)/radius,-1.,1.)))
	cam.position = point + Vector3(sin(yaw)*cos(slope),sin(slope),cos(yaw)*cos(slope))*radius
	cam.look_at(point)
	lighting.focus(radius,true)
	landscape.canopy.observe(cam.global_position)
	mirror.sync()

func restore_pose() -> void:
	manual_orbit=false
	normal_angles=Vector2(.4,.1)
	if not args.has("clean"):
		normal_angles.x=PortraitLens.opening_yaw(hero,normal_angles.x)
	framing=false
	orbit=false
	yaw = target_yaw if technique>=0 else normal_angles.x
	pitch = target_pitch if technique>=0 else .1
	closeup = false
	_reset_view()
	if hud:hud.sync()

func _touch_event(event:InputEvent)->bool:
	if event is InputEventScreenTouch and not event.pressed and _fingers.has(event.index):
		_fingers.erase(event.index)
		if _fingers.is_empty():_multi=false
		return true
	if not event is InputEventScreenDrag or not _fingers.has(event.index):return false
	var before:Vector2=_fingers[event.index]
	_fingers[event.index]=event.position
	var motion:Vector2=event.position-before
	if motion.is_zero_approx():return true
	if orbit:toggle_orbit()
	framing=false
	manual_orbit=true
	if _fingers.size()==1:
		if not _multi:
			yaw-=motion.x*.008
			pitch=clampf(pitch+motion.y*.006,-.23,1.26)
	elif _fingers.size()==2:
		var pair:=_fingers.keys()
		var other:Vector2=_fingers[pair[1] if pair[0]==event.index else pair[0]]
		var span:=maxf(before.distance_to(other),18.)
		var ratio:=span/maxf(event.position.distance_to(other),18.)
		var center_y:float=(event.position.y+other.y)*.5/get_viewport().get_visible_rect().size.y
		var old:=goal_radius
		goal_radius=clampf(old*ratio,.65,maxf(10.5,old))
		goal_height=clampf(goal_height+(old-goal_radius)*(.5-center_y)*.49+motion.y*.00036*goal_radius,.07,2.36)
	return true

func _notification(what:int)->void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT or what==NOTIFICATION_APPLICATION_PAUSED:
		_fingers.clear()
		_multi=false
		left_drag=false
		right_drag=false

func _input(event: InputEvent) -> void:
	if leaving:return
	if hud and Handset.enabled():
		if _touch_event(event):
			get_viewport().set_input_as_handled()
			return
		if event is InputEventMouse and event.device==InputEvent.DEVICE_ID_EMULATION:
			return
	if hud and hud.handle_input(event):
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and not event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			right_drag = false
		if event.button_index == MOUSE_BUTTON_LEFT:
			left_drag = false
	if event is InputEventMouseMotion and (right_drag or left_drag):
		if left_drag:
			manual_orbit=true
			framing=false
			yaw -= event.relative.x*.008
			pitch = clampf(pitch+event.relative.y*.006,-.23,1.26)
		else:
			goal_height = clampf(goal_height+event.relative.y*.00072*radius,.04,2.3)
		get_viewport().set_input_as_handled()

func _zoom_subject(factor:float,point:Vector2)->void:
	var old:=goal_radius
	goal_radius=clampf(goal_radius*factor,.65,maxf(10.5,goal_radius))
	goal_height=clampf(goal_height+(old-goal_radius)*(.5-point.y/get_viewport().get_visible_rect().size.y)*.49,.07,2.36)

func _unhandled_input(event: InputEvent) -> void:
	if DesktopHost.mac and event is InputEventMagnifyGesture:
		if hud and hud.visible and hud.over_panel(event.position):return
		_zoom_subject(1./DesktopHost.magnification(event),event.position)
		get_viewport().set_input_as_handled()
		return
	if hud and Handset.enabled():
		if event is InputEventScreenTouch and event.pressed:
			if hud.visible and hud.over_panel(event.position):return
			if hud.search.has_focus():hud.search.release_focus()
			if event.double_tap and _fingers.is_empty():restore_pose()
			_fingers[event.index]=event.position
			if _fingers.size()>1:_multi=true
			get_viewport().set_input_as_handled()
			return
		if event is InputEventMouse and event.device==InputEvent.DEVICE_ID_EMULATION:return
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT:
				left_drag = event.button_index == MOUSE_BUTTON_LEFT
				right_drag = not left_drag
				if orbit:
					toggle_orbit()
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
				_zoom_subject(.89 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1.125,event.position)
	if event is InputEventKey and event.pressed and not event.echo:
		if hud and hud.search.has_focus():
			return
		if event.ctrl_pressed or event.alt_pressed or event.meta_pressed:
			return
		var key: int = event.keycode
		if key in Roster.CODES:
			preview_skill(Roster.CODES.find(key))
			get_viewport().set_input_as_handled()
			return
		if key>=KEY_1 and key<=KEY_7:
			set_clip(key-KEY_1)
		elif key in [KEY_8,KEY_9,KEY_0,KEY_MINUS]:
			var slot: int = [KEY_8,KEY_9,KEY_0,KEY_MINUS].find(key)
			if hud:hud.play_technique(slot)
			else:set_clip(7+slot)
		match key:
			KEY_SPACE: toggle_playback()
			KEY_O: toggle_orbit()
			KEY_F: toggle_zoom()
			KEY_HOME: restore_pose()
			KEY_BRACKETLEFT, KEY_BRACKETRIGHT:
				actor.paused = true
				gestures.seek(actor,actor.elapsed+(-1. if key==KEY_BRACKETLEFT else 1.)/30.)
				if study and study.visible:study.sync(actor)
			KEY_H:
				if hud:
					cinema = not cinema
					hud.visible = not cinema
					_reset_view()
			KEY_TAB:
				if not available.is_empty():
					change_actor(posmod(available.find(hero)+(-1 if event.shift_pressed else 1),available.size()))
			KEY_ENTER, KEY_KP_ENTER: primary()
			KEY_F9: resume()
			KEY_ESCAPE:
				if cinema and hud:
					cinema = false
					hud.show()
					_reset_view()
				else:
					go_back()
