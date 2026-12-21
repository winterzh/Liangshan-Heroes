extends RefCounted
## Keep the next visible companies in the ResourceLoader cache. Reading a
## forecast must never cause a random plan to be generated on the render thread.
const Receipt=preload("res://chronicle/defense/load_receipt.gd")
const Opening=preload("res://chronicle/defense/opening74.gd")
const Motion=preload("res://chronicle/ensemble/motion74.gd")
const Cast=preload("res://chronicle/ensemble/cast.gd")
const Costume=preload("res://chronicle/ensemble/presence/costume.gd")
const GUARD:=["song_jiang","hua_rong","lin_chong","gongsun_sheng","li_kui","wu_song"]
const BESTIARY:=["tiger","dragon","horse"]
const ENDING:=".glb"
const FOLDER:="res://models/"
var b
var stage
var enabled:=false
var preparing:=false
var sampled:=false
var queued:Array[String]=[]
var wanted:Dictionary={}
var store:Dictionary={}
var in_flight:Dictionary={}
var absent:Dictionary={}
var known_wave:=-3
var elapsed:=.0
var last_quality:=-1
var count:=0
var loaded:=0

func setup(host)->void:
	stage=host
	b=host.battle
	enabled=DisplayServer.get_name()!="headless" and b.level.has_method("next_wave_index")
	if not enabled:return
	_plan()
	# Give the existing loader slot first chance to finish the mount while
	# terrain is built. Never wait on disk for a preview.
	preparing=true
	if Opening.HORSE in queued:
		queued.erase(Opening.HORSE)
		queued.push_front(Opening.HORSE)
	_pump()

func _cache(asset:String,priority:bool=false)->void:
	_request(FOLDER+asset+ENDING,priority)

# A unit that has appeared on screen will soon switch from its short
# standing pose to Rest. Move only its current tier ahead of predictions.
func visible_fit(model:String)->void:
	if not enabled:return
	var path:=Costume.preset(model)
	if path.is_empty() or store.has(path) or in_flight.has(path):return
	if path in queued:
		queued.erase(path)
		queued.push_front(path)
	else:_request(path,true)

func _request(path:String,priority:bool)->void:
	if wanted.has(path) or absent.has(path):return
	wanted[path]=true
	if store.has(path) or in_flight.has(path):return
	if not ResourceLoader.exists(path):
		absent[path]=true
		return
	if priority:queued.push_front(path)
	else:queued.push_back(path)

func _actor(role:String,priority:=false,near:=false)->void:
	if role=="war_elephant":role="man_rider"
	if not Cast.has_role(role):return
	for detail in [2,1]:
		var model:=Cast.model_id(role,"",detail)
		_cache(model,priority)
		# Queue fitted meshes in the same bounded loader as the troop's GLB.
		# A forecast change releases both once their wave leaves the map.
		var variant:=Costume.preset(model)
		if not variant.is_empty():_request(variant,false)
	if near:_cache(Cast.model_id(role,"",0))

## The GLB contains neither the personal combat choreography nor the field
## idle. Read these through the same loader slot only once training begins.
## A canceled order drops its references at the next forecast.
func _animations(role:String,priority:bool)->void:
	if role not in GUARD:return
	if Motion.leader(role).is_empty():return
	for path in Motion.source_files(role):_request(path,priority)

func _plan()->void:
	last_quality=stage.quality
	known_wave=b.level.next_wave_index()
	elapsed=.81
	wanted.clear()
	queued.clear()
	# The current wave and the next two are enough, even in a 999-wave game.
	var plan:Array=b.level.planned_waves()
	if not plan.is_empty():
		var start:=maxi(0,b.level.presence_wave()-1)
		for i in range(start,mini(plan.size(),start+3)):
			for entry in plan[i].groups:
				var key:String=entry[0]
				_actor(key,i==known_wave)
				if key=="camel_rider":_cache("fauna/camel")
				if key=="war_elephant":_cache("fauna/elephant")
	for u in b.units:
		if not is_instance_valid(u) or u.is_resource or u.hp<=0.:continue
		if u.is_building:
			for trainee in u._train_queue:
				_actor(trainee,true)
				_animations(trainee,true)
		elif not u.is_summon:
			_actor(u.key,false,u.selected and u.is_hero and last_quality>0)
			if u.is_hero:_animations(u.key,false)
	for species in BESTIARY:_cache("fauna/"+species)
	for name in GUARD:_actor(name)
	for path in store.keys():
		if not wanted.has(path):store.erase(path)

func _pump()->void:
	for path in in_flight.keys():
		var state:=Receipt.poll(in_flight,path)
		if state==ResourceLoader.THREAD_LOAD_IN_PROGRESS:continue
		in_flight.erase(path)
		if state==ResourceLoader.THREAD_LOAD_LOADED:
			var scene:=ResourceLoader.load_threaded_get(path)
			if scene and wanted.has(path):store[path]=scene
			loaded+=1
		elif state==ResourceLoader.THREAD_LOAD_FAILED:
			absent[path]=true
	# Keep one loader slot. The main renderer and game continue while it works.
	if not queued.is_empty() and in_flight.is_empty():
		var next:String=queued.pop_front()
		if ResourceLoader.has_cached(next):
			var cached:=ResourceLoader.get_cached_ref(next)
			if cached:store[next]=cached;return
		var err:=ResourceLoader.load_threaded_request(next,"PackedScene" if next.ends_with(ENDING) else "",false)
		if err==OK:
			in_flight[next]=true
			count+=1
		else:
			absent[next]=true

func tick(dt:float)->void:
	if not enabled:return
	elapsed-=dt
	if elapsed<=.0 or last_quality!=stage.quality or known_wave!=b.level.next_wave_index():_plan()
	if not in_flight.is_empty() or not queued.is_empty():_pump()
	if preparing:
		var room:SubViewport=stage.cues.staging
		if not is_instance_valid(room) or stage.cues.preload_frames<=1:
			preparing=false
			return
		if not sampled:
			Opening.prepare(stage,room)
			sampled=true
		if store.has(Opening.HORSE):
			Opening.cavalry(stage,room,store[Opening.HORSE])
			preparing=false

## Called only after the stage has been frozen. Let the single pending GLB
## finish while the render thread is still processing frames. Never start the
## rest of a 999-wave forecast or synchronously wait on the renderer here.
func drain(tree:SceneTree)->void:
	if not enabled:return
	queued.clear()
	if not in_flight.is_empty():
		while not in_flight.is_empty():
			_pump()
			await tree.process_frame
	release()
	await tree.process_frame

func release()->void:
	if not enabled:return
	enabled=false
	# A quickload can replace the stage before the next render pass. Move
	# outstanding ownership to the host, which also drains during shutdown.
	if not in_flight.is_empty():
		var host:Node=stage.get_parent() if is_instance_valid(stage) and stage is Node else null
		if host and host.has_method("retire_forecast"):
			host.retire_forecast(in_flight.duplicate())
		else:
			for path in in_flight:
				if ResourceLoader.load_threaded_get_status(path) in [ResourceLoader.THREAD_LOAD_IN_PROGRESS,ResourceLoader.THREAD_LOAD_LOADED]:
					ResourceLoader.load_threaded_get(path)
	queued.clear()
	in_flight.clear()
	wanted.clear()
	store.clear()
