extends Node
const Touch=preload("res://scripts/touch_shell.gd")
const Edition=preload("res://scripts/edition_switch.gd")
const Viewer=preload("res://scripts/viewer.gd")
const Encounter=preload("res://scripts/encounter.gd")
var audio=preload("res://audio/soundscape.gd").new()
var screen:Node
var args:={}
var stopping:=false
var mode:=""
var switching:=false
var waiting:={}
const Receipt=preload("res://chronicle/defense/load_receipt.gd")
var retiring:Array[Dictionary]=[]
const Departure=preload("res://chronicle/defense/departure.gd")
var departure:Departure
var preparing:=false
var _aborted:=false
const HOME:="res://chronicle/front/home.gd"
const STAGE:="res://chronicle/stage.gd"
const SCENARIOS:=["caoliaochang_raid","liangshan_defense","shuibo_baijing"]
var progress
var shared:Dictionary={}
var library:={}
const ExerciseBook=preload("res://chronicle/exercise/record.gd")
var exercise_return:={}
var exercise_micro:=0
var studio_session:RefCounted
var _back_pending:=false
var _back_frame:=-1
var _last_back_ms:=-1000
var _escape_ms:=-1000

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		var parts:=arg.trim_prefix("--").split("=",true,1)
		args[parts[0]]=parts[1] if parts.size()==2 else "1"
	if OS.has_feature("android"):
		get_tree().quit_on_go_back=false
		get_window().window_input.connect(_observe_mobile_key)
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_SENSOR_LANDSCAPE)
	else:
		get_window().min_size=Vector2i(960,540)
		Touch.preview(get_window())
	get_tree().auto_accept_quit=false
	print("Liangshan 3D | ",RenderingServer.get_video_adapter_name()," | ",OS.get_user_data_dir())
	add_child(audio)
	progress=get_node_or_null("/root/ContinueFlow")
	if args.has("visit79") and DesktopHost.windows and OS.get_user_data_dir().replace("\\","/").contains("/.cache/qa/visit79/"):
		# 只响应本地赏景入口，正式存档和桌面窗口偏好保持独立。
		Settings.edge_scroll=false
		Sfx.enabled=false
		args.mute="1"
		args.quality=2
		progress=null
		var tour:=preload("res://chronicle/terrain/visit79.gd").new()
		add_child(tour)
		tour.run.call_deferred(self,int(args.visit79),args.get("tips","1")!="0")
		return
	if not Touch.enabled() and not args.has("capture") and not args.has("bench") and not args.has("defense_meter"):
		Settings.restore_pc_window()
		if Settings.fullscreen:Settings.set_fullscreen(true)
	if OS.get_executable_path().get_file().get_basename().to_lower()=="yezhulin" and not args.has("page") and not args.has("gallery") and not args.has("battle"):
		if not args.has("chapter"):args.chapter="level6"
	if OS.get_executable_path().get_file().get_basename().to_lower()=="defense" and not args.has("page"):
		args.page="defense"
	if args.has("defense_meter") and preload("res://chronicle/defense/measure.gd").isolated():
		var meter:=preload("res://chronicle/defense/measure.gd").new()
		add_child(meter)
		args.fight="1"
		meter.setup(self,args)
		return
	if args.has("gauntlet"):
		_gauntlet({"heroes":Array(str(args.gauntlet).split(",",false)),"seed":int(args.get("seed",0)),
			"challenge":int(args.get("challenge",1))})
	elif args.has("chapter"):
		var key:=String(args.chapter)
		var request:={"id":key}
		for param in ["ai_difficulty","campaign_difficulty","victory_mode","choice","seed"]:
			if args.has(param):request[param]=args[param]
		if args.has("auto"):request.ai_friendly=true
		if key=="skirmish":
			if args.has("waves"):request.defense_waves=int(args.waves)
			if args.has("random"):
				request.defense_random=true
				request.defense_rand_waves=int(args.random)
				request.defense_interval=float(args.get("interval",25))
		if key=="twin_shoals_trial":
			request.id="custom_defense"
			request.custom_config=preload("res://chronicle/core/trial_challenges.gd").twin_shoals_config()
			request.fixed_scale=true
		elif key=="custom_defense":
			request.custom_config=load("res://chronicle/core/custom_config.gd").default_config()
		elif key in SCENARIOS:
			request.id="scenario"
			request.scenario_data=_scenario(key)
		if not await _open_match(request) and not stopping:home()
	elif args.has("trial") or args.has("bench"):
		open("resume" if args.has("resume") else "battle")
	elif args.has("resume") and ExerciseBook.exists():
		if not await _load_drill() and not stopping:home()
	elif args.has("resume"):
		open("resume")
	elif args.has("battle"):
		if not await _open_match({"model":str(args.get("model","linchong"))},{},true) and not stopping:home()
	elif args.has("gallery") or args.has("model") or args.has("clip"):
		open("viewer")
	else:
		home({"page":args.get("page","home")})
	if args.has("trial") and mode=="battle":
		var trial:=preload("res://scripts/trial.gd").new()
		add_child(trial)
		trial.setup(self,screen,args)
		return
	if args.has("capture"):
		for frame in int(args.get("frames",24)):
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img:=get_viewport().get_texture().get_image()
		var error:=img.save_png(args.capture)
		print("Capture ",img.get_size()," ",error_string(error))
		finish.call_deferred(error)

func _dismiss() -> void:
	audio.unbind_screen()
	if is_instance_valid(screen):
		screen.release()
		screen.set_process(false)
		remove_child(screen)
		screen.queue_free()
		screen=null
	get_tree().paused=false
	Engine.time_scale=1.

func _scenario(key:String) -> Dictionary:
	if key not in SCENARIOS:return {}
	var data:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://chronicle/scenarios/"+key+".json"))
	return data if data is Dictionary else {}

func _examples()->Array:
	var scenarios:=[]
	for key in SCENARIOS:
		var data:=_scenario(key)
		if not data.is_empty():scenarios.append({"name":data.title,"description":data.subtitle,"data":data})
	return scenarios

func studio(request:Dictionary)->void:
	_dismiss()
	mode="studio"
	Music.set_enabled(not args.has("mute"))
	var editor_args:=request.duplicate()
	editor_args["examples"]=_examples()
	if request.has("example"):editor_args["data"]=_scenario(request.example)
	screen=load("res://chronicle/studio/desk.gd").new()
	screen.action.connect(_on_action)
	add_child(screen)
	screen.setup(editor_args)

func _gauntlet(request:Dictionary)->void:
	_dismiss()
	mode="gauntlet"
	Art.set_runtime_alias({})
	Music.set_enabled(not args.has("mute"))
	screen=load("res://chronicle/trials/host.gd").new()
	screen.action.connect(_on_action)
	add_child(screen)
	screen.setup(request,args.has("mute"))

func _return_to_studio(warning:="")->void:
	if not studio_session:return
	_dismiss()
	var request:Dictionary=studio_session.restore()
	studio_session=null
	request["warning"]=warning
	studio(request)

func _test_scenario(request:Dictionary)->void:
	if mode!="studio" or studio_session:return
	studio_session=load("res://chronicle/studio/session.gd").new(request)
	if not await _open_match({"id":"scenario","scenario_data":request.data}) and not stopping:
		_return_to_studio("无法启动试玩，请检查地图、单位和规则。")

func home(request:Dictionary={}) -> void:
	if studio_session:
		_return_to_studio()
		return
	_dismiss()
	mode="home"
	Art.set_runtime_alias({})
	Music.set_enabled(not args.has("mute"))
	var data:={"scenarios":_examples(),"settings":Settings.options(),"default_keys":Settings.DEFAULT_KEYBINDS}
	data.last_defense=Campaign.last_defense.duplicate(true)
	data.prefs=Campaign.menu_preferences()
	if Campaign.has_meta("open_story_map_on_menu"):
		Campaign.remove_meta("open_story_map_on_menu")
		data.merge({"page":"campaign","level":Campaign.last_level},true)
	if progress:
		data.slots=progress.slots()
		data.history=progress.history()
		data.defense_history=progress.defense_history()
		data.defense_continue=progress.defense_continue()
		data.achievements=progress.achievements()
	data.merge(request,true)
	screen=load(HOME).new()
	screen.setup(data)
	screen.action.connect(_on_action)
	add_child(screen)
	print("HOME ",screen.page)

# Normal play uses the loading card. Automation and map tooling can still
# launch synchronously. Both entries build and commit exactly the same Stage.
class Entry:
	var pending:Node
	var saved:Dictionary
	var preferences:Dictionary
	var old_level:String
	var was_paused:bool
	var old_speed:float
	var old_micro:int
	var exercise:bool
	var restore:Dictionary
	var back:Dictionary

func _begin(request:Dictionary,restore:Dictionary,exercise:bool,back:Dictionary,staged:bool)->Entry:
	if stopping or (not restore.is_empty() and restore.get("world",{}).is_empty()):return null
	var ticket:=Entry.new()
	ticket.exercise=exercise
	ticket.restore=restore
	ticket.back=back
	ticket.was_paused=get_tree().paused
	ticket.old_speed=Engine.time_scale
	ticket.old_micro=Settings.auto_micro_level
	if not exercise:
		ticket.saved=Campaign.last_launch.duplicate(true)
		ticket.preferences=Campaign.preferences()
		ticket.old_level=Campaign.last_level
		if not Campaign.configure(request,false):return null
		if restore.is_empty():_dismiss()
	# Exercises and restored games may keep the menu alive until the new
	# scene is ready. Give the window back before the HUD takes its sample.
	if mode=="home" and is_instance_valid(screen) and screen.has_method("release_display"):
		screen.release_display(true)
	var pending:Node=load(STAGE).new()
	ticket.pending=pending
	pending.staged=staged
	pending.process_mode=Node.PROCESS_MODE_DISABLED if staged else Node.PROCESS_MODE_PAUSABLE
	if staged:pending.hide()
	pending.args=args.duplicate()
	if exercise:
		pending.options={"id":ExerciseBook.ID,"model":request.get("model","linchong")}
		if not restore.is_empty():pending.options.seed=restore.options.seed
		pending.args.fight="1"
	else:
		pending.options=Campaign.last_launch.duplicate(true)
		pending.studio_test=studio_session!=null
	if not restore.is_empty():
		pending.view_data=restore.get("camera",{}).duplicate(true)
		pending.restore_state=restore.world
		pending.args.fight="1"
	pending.action.connect(_on_action)
	add_child(pending)
	return ticket

func _complete(ticket:Entry)->bool:
	if not ticket:return false
	var pending:=ticket.pending
	if not pending.ready_for_orders or stopping:
		pending.release()
		remove_child(pending)
		pending.queue_free()
		if not ticket.exercise:
			if not ticket.saved.is_empty():Campaign.configure(ticket.saved,false)
			Campaign.last_level=ticket.old_level
			Campaign._apply(ticket.preferences)
		Settings.auto_micro_level=ticket.old_micro
		get_tree().paused=ticket.was_paused
		Engine.time_scale=ticket.old_speed
		if is_instance_valid(screen) and mode in ["campaign","exercise"]:screen.eye.make_current()
		return false
	if ticket.exercise:
		if mode!="exercise":exercise_micro=ticket.old_micro
		exercise_return=ticket.back.duplicate(true)
	if ticket.exercise or not ticket.restore.is_empty():_dismiss()
	screen=pending
	mode="exercise" if ticket.exercise else "campaign"
	screen.eye.make_current()
	screen.process_mode=Node.PROCESS_MODE_PAUSABLE
	Music.set_enabled(not args.has("mute"))
	Engine.time_scale=Settings.game_speed
	if ticket.exercise:
		if not ticket.restore.is_empty():
			if screen.battle.is_armed():Input.set_default_cursor_shape(Input.CURSOR_CROSS)
			screen.battle.msg("演武进度已接续。")
		return true
	if studio_session:
		var back_key:=preload("res://chronicle/studio/return_key.gd").new()
		screen.add_child(back_key)
		back_key.requested.connect(_on_action.bind("home",{}))
		return true
	if progress and not progress.bind_scene(screen,ticket.restore):
		home({"page":"resume"})
		screen.report_error("存档状态与本版不兼容，原档已保留。")
		return false
	if ticket.restore.is_empty() and not args.has("capture"):Campaign.confirm_launch()
	return true

func launch(request:Dictionary,restore:Dictionary={}) -> bool:
	return _complete(_begin(request,restore,false,{},false))

func start_exercise(model:String,back:Dictionary={},loaded:Dictionary={}) -> bool:
	return _complete(_begin({"model":model},loaded,true,back,false))

func resume_exercise(back:Dictionary={}) -> bool:
	for backup in [false,true]:
		var checkpoint:=ExerciseBook.read(backup)
		if not checkpoint.is_empty() and start_exercise(checkpoint.options.model,back,checkpoint):
			if backup:screen.battle.msg("上次进度无法恢复，已接续演武备份。")
			return true
	if mode=="exercise" and is_instance_valid(screen):
		screen.battle.msg("演武进度无法读取，当前战局已保留。")
	return false

func _leave_exercise()->void:
	var back:=exercise_return.duplicate(true)
	exercise_return.clear()
	Settings.auto_micro_level=exercise_micro
	if back.has("gallery"):
		args.model=back.gallery.hero
		args.gallery_state=back.gallery
		args.gallery_return=back.get("return_to",{})
		open("viewer")
	else:
		home(back.get("return_to",{"page":"home"}))

func _on_action(which:String,request:Dictionary) -> void:
	if stopping:return
	if which=="settings":
		Settings.update(request)
		if request.get("reset_hints",false):preload("res://chronicle/core/battle_hint_policy.gd").reset_all()
		Campaign._apply(request)
		Campaign.save_prefs()
		return
	if which=="result":
		if progress and not studio_session and mode!="exercise":progress.settle(screen,request)
		return
	if switching or preparing:return
	switching=true
	_navigate.call_deferred(which,request.duplicate(true))

# The previous screen stays intact while reading resources, including the
# gallery camera, editor selection or a paused game. Installing is atomic.
func _open_match(request:Dictionary,checkpoint:Dictionary={},exercise:=false,back:Dictionary={})->bool:
	if stopping or preparing:return false
	if DisplayServer.get_name()=="headless":
		return _complete(_begin(request,checkpoint,exercise,back,false))
	preparing=true
	_aborted=false
	var previous:Node=screen if mode in ["campaign","exercise"] else null
	var original_mode:=Node.PROCESS_MODE_INHERIT
	if is_instance_valid(previous):
		original_mode=previous.process_mode
		previous.process_mode=Node.PROCESS_MODE_DISABLED
	departure=Departure.new()
	if exercise:departure.configure_exercise(str(request.get("model","linchong")),not checkpoint.is_empty())
	else:departure.configure(request,checkpoint)
	add_child(departure)
	var ready_to_enter:bool=await departure.prepare()
	if stopping:
		preparing=false
		return false
	if not ready_to_enter:
		_aborted=true
		var note:String=departure.failure
		var loading:bool=departure.restoring or not (departure.exercise or departure.defense)
		if is_instance_valid(previous):previous.process_mode=original_mode
		_close_departure()
		if exercise:Settings.observe_menu_display()
		if not is_instance_valid(screen):return false
		var reason:=note if not note.is_empty() else ("已取消读取。" if loading else "已取消出征。")
		match mode:
			"viewer":screen.exercise_aborted(note)
			"home":screen.report_error(reason)
			"studio":
				studio_session=null
				screen.notice(reason,not note.is_empty())
			"exercise","campaign":screen.battle.msg(reason)
		return true
	var ticket:=_begin(request,checkpoint,exercise,back,true)
	if ticket:
		move_child(departure,-1)
		await ticket.pending.assemble(departure)
	var ok:=_complete(ticket)
	if not ok and is_instance_valid(previous) and previous==screen:previous.process_mode=original_mode
	_close_departure()
	return ok

func _close_departure()->void:
	if is_instance_valid(departure):
		departure.close()
		departure=null
	preparing=false

func _open_drill(request:Dictionary)->void:
	var back:={"return_to":request.get("return_to",{"page":"home"})}
	if request.has("gallery"):back.gallery=request.gallery
	if not await _open_match(request,{},true,back) and not stopping:
		if mode=="viewer":screen.exercise_aborted("无法进入本局，请检查关卡内容。")
		elif mode=="home":screen.report_error("无法进入本局，请检查关卡内容。")

func _load_drill(back:Dictionary={})->bool:
	for backup in [false,true]:
		if stopping:return false
		var checkpoint:=ExerciseBook.read(backup)
		if not checkpoint.is_empty() and await _open_match(checkpoint.options,checkpoint,true,back):
			if backup and not _aborted and mode=="exercise":screen.battle.msg("上次进度无法恢复，已接续演武备份。")
			return true
	if mode=="exercise" and is_instance_valid(screen):
		screen.battle.msg("演武进度无法读取，当前战局已保留。")
	return false

func _navigate(which:String,request:Dictionary) -> void:
	if stopping:return
	match which:
		"gauntlet":_gauntlet(request)
		"studio":studio(request)
		"test_scenario":await _test_scenario(request)
		"classic":
			if Edition.start():finish()
			else:screen.report_error("无法切换版本，请检查游戏目录中的数据包。")
		"home":
			if mode=="exercise":_leave_exercise()
			else:home(request)
		"load_exercise":
			if not await _load_drill(request if mode=="viewer" else exercise_return) and mode=="viewer" and not stopping:
				screen.exercise_aborted("进度无法读取，旧档仍保留。")
		"launch":
			if mode=="exercise" and request.get("id")==ExerciseBook.ID:
				await _open_match({"model":screen.battle.level.guest_id},{},true,exercise_return)
			elif not await _open_match(request) and mode=="home" and not stopping:screen.report_error("无法进入本局，请检查关卡内容。")
		"resume":
			var checkpoint:Dictionary=progress.load_run(request) if progress else {}
			if checkpoint.is_empty() or not await _open_match(checkpoint.options,checkpoint):
				if stopping:return
				var message:="存档无法读取，原来的战局已保留。"
				var earlier:bool=progress and progress.rejected_world(request,checkpoint)
				if mode=="home":
					if earlier:
						home({"page":"defense"})
						message="这份战局无法恢复，原档已保留。可改用上次的经典备份。"
					screen.report_error(message)
				elif mode=="campaign":
					if progress and is_instance_valid(progress.folder):progress.folder.summary.text=message
					else:screen.battle.msg(message)
		"gallery":
			args.gallery_return=request.get("return_to",{}).duplicate(true)
			if request.has("gallery_state"):args.gallery_state=request.gallery_state.duplicate(true)
			args.gallery_ability=str(request.get("ability",""))
			if request.has("model"):args.model=request.model
			open("viewer")
		"baijing":
			if not await _open_match({"id":"scenario","scenario_data":_scenario("shuibo_baijing")}) and mode=="home" and not stopping:
				screen.report_error("无法进入本局，请检查关卡内容。")
		"wind":
			await _open_drill(request)
		"quit":
			if studio_session:_return_to_studio()
			else:finish()
	switching=false

func open(which:String) -> void:
	if stopping:return
	if which=="home":
		home()
		return
	_dismiss()
	Music.set_enabled(false)
	mode=which
	if which=="resume":
		args.resume="1"
	else:
		args.erase("resume")
	screen=Viewer.new() if which=="viewer" else Encounter.new()
	screen.args=args
	add_child(screen)
	audio.bind_screen(screen,which,args.has("mute"))
	if library.is_empty() and waiting.is_empty() and not args.has("capture"):
		for hero in ["gongsun","linchong","liutang","guard","imperial"]:
			for suffix in ["_far","_field",""]:
				var path:="res://models/"+str(hero)+str(suffix)+".glb"
				if ResourceLoader.load_threaded_request(path,"PackedScene")==OK:
					waiting[path]=true

func retire_forecast(requests:Dictionary)->void:
	retiring.append(requests)

# A cancel may leave a large scene loading. Re-entering the same map
# takes over the original receipt instead of starting a competing reader.
func reclaim_request(path:String)->Variant:
	for queue in retiring:
		if not queue.has(path):continue
		var ticket:Variant=queue[path]
		queue.erase(path)
		return ticket
	return null

func _collect_requests()->void:
	for i in range(retiring.size()-1,-1,-1):
		Receipt.discard(retiring[i])
		if retiring[i].is_empty():retiring.remove_at(i)

func _process(_dt:float) -> void:
	if not retiring.is_empty():_collect_requests()
	if waiting.is_empty():
		return
	for path in waiting.keys():
		var status:=Receipt.poll(waiting,path)
		if status==ResourceLoader.THREAD_LOAD_LOADED:
			library[path]=ResourceLoader.load_threaded_get(path)
			waiting.erase(path)
		elif status==ResourceLoader.THREAD_LOAD_FAILED or status==ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			waiting.erase(path)
			push_warning("Unable to preload "+path)

func _observe_mobile_key(event:InputEvent)->void:
	# Some keyboards also deliver a native Escape before the deferred Android
	# navigation callback. A single physical action may dismiss only one layer.
	if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
		_escape_ms=Time.get_ticks_msec()

func _request_mobile_back()->void:
	var frame:=Engine.get_process_frames()
	if _back_pending or frame==_back_frame:return
	if OS.has_feature("android") and Time.get_ticks_msec()-_last_back_ms<220:return
	_back_frame=frame
	if preparing and not stopping and is_instance_valid(departure):
		departure.cancel()
		return
	_back_pending=true
	_mobile_back.call_deferred()

func _mobile_back()->void:
	_back_pending=false
	if preparing and not stopping and is_instance_valid(departure):
		departure.cancel()
		return
	if switching or stopping or not is_inside_tree():return
	_last_back_ms=Time.get_ticks_msec()
	if OS.has_feature("android") and _last_back_ms-_escape_ms<150:return
	Touch.back(get_window())

func _mobile_sleep()->void:
	if mode=="gauntlet" and is_instance_valid(screen):
		screen.pause_run()
		return
	if stopping or switching or not is_instance_valid(screen) or mode not in ["campaign","exercise"]:return
	var b=screen.battle
	if not is_instance_valid(b):return
	if b.touch_orders:b.touch_orders.reset()
	if not get_tree().paused and b.phase in [SagaBattle.Phase.FIGHT,SagaBattle.Phase.DEPLOY]:
		b._open_pause()

func _notification(what:int) -> void:
	if what==NOTIFICATION_WM_GO_BACK_REQUEST and Touch.enabled():
		_request_mobile_back()
	elif what==NOTIFICATION_APPLICATION_PAUSED and Touch.enabled():
		_mobile_sleep()
	elif what==NOTIFICATION_WM_CLOSE_REQUEST:
		if stopping:return
		if preparing:
			finish.call_deferred()
			return
		if switching:return
		if studio_session:_on_action("home",{})
		elif mode=="studio" and is_instance_valid(screen):screen.request_close.call_deferred()
		else:finish.call_deferred()

func finish(result:=0) -> void:
	if stopping:
		return
	stopping=true
	if is_instance_valid(departure):
		departure.cancel()
		# Let the loading coroutine finish handing off any outstanding tickets
		# before draining them. Never collect the same request twice.
		while preparing or (is_instance_valid(departure) and not departure.waiting.is_empty()):
			await get_tree().process_frame
	if screen:
		screen.set_process(false)
		screen.set_process_input(false)
		screen.set_process_unhandled_input(false)
		if screen.has_method("prepare_exit"):await screen.prepare_exit()
		screen.release()
	Music.shutdown()
	Sfx.shutdown()
	await audio.shutdown()
	if is_instance_valid(departure):departure.close()
	# Pausing the field must not stall delivery of pending resources.
	while not waiting.is_empty() or not retiring.is_empty():
		Receipt.discard(waiting)
		_collect_requests()
		await get_tree().process_frame
	if screen:
		screen.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().quit(result)
