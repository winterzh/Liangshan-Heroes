extends Node3D
## Living battlefield. Physics ticks are independent of camera, graphics quality and animation LOD.
const Map=preload("res://maps/liangshan.gd")
const State=preload("res://scripts/logic/battle_state.gd")
const Mission=preload("res://scripts/logic/mission.gd")
const Unit=preload("res://scripts/logic/force.gd")
const Archive=preload("res://scripts/logic/archive.gd")
const World=preload("res://scripts/field_world.gd")
const Camera=preload("res://scripts/command_camera.gd")
const Proxy=preload("res://scripts/field_unit.gd")
const Orders=preload("res://scripts/battle_orders.gd")
const Hud=preload("res://ui/battle_hud.gd")
var ritual=preload("res://effects/ritual.gd").new()
var fx=preload("res://effects/events.gd").new()
var audio:Node
var args:={}
var map:Map
var b:State
var world:World
var cam:Camera
var hud:Hud
var orders:=Orders.new()
var proxies:Array[Proxy]=[]
var menu:=false
var paused:=false
var muted:=false
var cinema:=true
var quality:=1
var released:=false
var manual:=false
var clock:=0.
var previous_clock:=0.
var hold_camera:=false
var shot_t:=0.
var shot_restore:={}
var shot_actor:=0
var shot_pulse:=.0
var stage_time:=0.
var flash:=.0
var end_wait:=0.
var frames:=0
var last_state:={}
var menu_note:=""
var sun_clock:=0.
var wind:=.0
var storm:=.0

func _ready() -> void:
	quality=clampi(int(args.get("quality",1)),0,2)
	var count:=clampi(int(args.get("bench",0)),0,600)
	manual=args.has("manual")
	cinema=not args.has("tactical")
	muted=args.has("mute")
	map=Map.new()
	cam=Camera.new()
	add_child(cam)
	cam.setup(map)
	if count:
		cam.parse({"x":41.5,"z":70.3,"dist":35.,"pitch":64.,"yaw":0.})
	cam.parse(args)
	var data:={}
	if args.has("resume") and not count:
		data=Archive.resume(map)
	if data.is_empty():
		b=State.new()
		b.setup(map,count)
		if args.has("resume"):
			b.note("找不到可用进度，已重开此役。",4.)
	else:
		b=data.state
		cam.restore(data.view)
		b.note("已取回上次备份。" if data.backup else "已读入梁山泊进度。")
	if args.has("reveal"):
		b.sight.reveal=true
		b.sight.update(b.units)
	sun_clock=float(args.get("weather_time",0.))
	world=World.new()
	world.style=args.get("style","day")
	add_child(world)
	world.setup(map,b.sight,cam,quality)
	orders.setup(self,b,cam)
	var layer:=CanvasLayer.new()
	add_child(layer)
	hud=Hud.new()
	layer.add_child(hud)
	hud.setup(self)
	hud.visible=not args.has("clean")
	clock=b.tick/30.
	previous_clock=clock
	_attach_units()
	add_child(fx)
	fx.setup(self)
	add_child(ritual)
	ritual.setup(map.world(Map.at(Map.WIND)),false)
	sync_frame(0.,1.)
	if args.has("go"):
		primary()
	print("Encounter ready | ",b.units.size()," units | ",b.tick," ticks | quality ",world.shading)

func _attach_units() -> void:
	while proxies.size()<b.units.size():
		var holder:=Proxy.new()
		add_child(holder)
		holder.setup(b.units[proxies.size()],world)
		proxies.append(holder)

func proxy(id:int) -> Proxy:
	return proxies[id-1] if id>0 and id<=proxies.size() else null

func _physics_process(_delta:float) -> void:
	if frames>1 and not (manual or paused or menu or released):
		advance()

func advance() -> void:
	b.advance()
	_attach_units()
	dispatch()

func dispatch() -> void:
	for event:Dictionary in b.events:
		match event.type:
			"wind":
				if hold_camera and cinema and cam.following==event.uid:
					start_shot(event.uid)
			"wind_done":
				hold_camera=false
			"chapter":
				stage_time=b.tick/30.
				if event.other==Mission.Stage.APPROACH and cam.following==b.get_kind("liutang").uid:
					cam.following=b.get_kind("fireboat").uid
			"flare":
				cam.following=0
				cam.frame_at(event.p+Vector2(93.,-12.),27.)
				cam.tilt=.603
				flash=.69
			"thunder": flash=1.
			"win","loss":
				orders.cancel()
				end_wait=.92
		hud.effect(event)
		fx.on_event(event)
		if audio:
			audio.cue(event)
	b.events.clear()

func primary() -> void:
	if b.benchmark or b.mission.ended():
		return
	var stage:=b.mission.stage
	var who:=b.mission.who(b)
	var ignite:=b.mission.can_ignite(b)
	if not b.primary():
		return
	release_shot()
	if not ignite:
		cam.following=who.uid
		cam.fly=false
		cam.elevation=0.
		cam.tilt=clampf(cam.tilt,.47,.99)
		cam.frame_at(who.pos,[20.,24.,31.,34.,29.][stage])
		if stage==Mission.Stage.WIND and cinema:
			hold_camera=true
	dispatch()

func start_shot(uid:int) -> void:
	shot_restore=cam.checkpoint()
	shot_actor=uid
	shot_t=0.
	shot_pulse=0.

func release_shot() -> void:
	hold_camera=false
	if shot_actor:
		cam.desired=clampf(shot_restore.distance,17.,42.)
		cam.tilt=shot_restore.tilt
		cam.yaw=shot_restore.yaw
		cam.elevation=shot_restore.lift
		shot_actor=0
		shot_restore={}

func _shot(dt:float) -> void:
	if not shot_actor:
		return
	if cam.following!=shot_actor or (b.mission.channel_start<0 and b.mission.wind_tick<0):
		release_shot()
		return
	shot_t+=dt
	var phase:=clampf((clock-float(b.mission.channel_start if b.mission.channel_start>=0 else b.mission.wind_tick-60)/30.),0.,4.)
	var k:=smoothstep(.0,.48,phase)*(1.-smoothstep(1.95,2.92,phase))
	cam.tilt=lerpf(shot_restore.tilt,.153,k)
	cam.yaw=lerp_angle(shot_restore.yaw,-.09+.327*phase,k)
	cam.desired=lerpf(shot_restore.distance,5.36,k)
	cam.elevation=lerpf(shot_restore.lift,.36,k)
	if phase>=2.95:
		release_shot()

func _process(dt:float) -> void:
	if released:
		return
	frames+=1
	if end_wait>0.:
		end_wait=maxf(0.,end_wait-dt)
		if end_wait<=0.:
			menu=true
			hud.show()
	if not b.events.is_empty():
		dispatch()
	sync_frame(minf(dt,.09),1. if manual or paused or menu else Engine.get_physics_interpolation_fraction())

func sync_frame(dt:float,alpha:float) -> void:
	clock=maxf(0.,(float(b.tick)-1.+alpha)/30.)
	var elapsed:=maxf(0.,clock-previous_clock)
	previous_clock=clock
	_shot(dt)
	cam.advance(dt,b,not menu and not manual)
	var m:=b.mission
	var cast:=.0
	var elapsed_wind:=clock-m.wind_tick/30. if m.wind_tick>=0 else -1.
	if m.stage==Mission.Stage.WIND and m.channel_start>=0:
		var intensity:=clock-m.channel_start/30.
		cast=smoothstep(.03,.94,intensity)
	elif elapsed_wind>=0.:
		cast=1.-smoothstep(.01,1.56,elapsed_wind)
	wind=maxf(cast,(.724+.15*sin(clock*1.63)) if elapsed_wind>=0. else .093+.073*sin(clock))
	storm=maxf(cast*.795,.75*(1.-smoothstep(1.8,14.,elapsed_wind)) if elapsed_wind>=0. else 0.)
	if not b.conditions.is_empty():
		storm=maxf(storm,.38)
	flash=maxf(0.,flash-elapsed*3.6)
	var center:=cam.focus
	var leader:=orders.lead()
	if leader and not leader.building and leader.pos.distance_squared_to(cam.point*Map.SCALE)<48.*48.:
		center=map.world(leader.pos,leader.ship)
	world.update_environment(clock+sun_clock,storm,cast,wind,flash,center,false,clock)
	var phase:=clock-m.channel_start/30. if m.stage==Mission.Stage.WIND and m.channel_start>=0 else (2.+elapsed_wind if elapsed_wind>=0. else -1.)
	ritual.sync(phase,quality,clock,wind,b.sight.value(Map.at(Map.WIND))/255.)
	var changed:=0
	for view:Proxy in proxies:
		var id:=view.unit.uid
		var picked:=1 if id in b.selected_ids else (2 if id==orders.hover else 0)
		changed+=view.sync(b,alpha,clock,elapsed,picked,changed<3 or view.is_hero)
		if shot_actor==id:
			view.footprint.hide()
	fx.advance(clock,elapsed)
	hud.advance()

func action(key:String) -> void:
	match key:
		"pause":
			paused=not paused
			orders.cancel()
			if paused:
				hud.show()
		"menu":
			if b.mission.ended():
				return
			orders.cancel()
			menu=not menu
			menu_note=""
			hud.show()
		"restart","gallery":
			get_parent().open.call_deferred("viewer" if key=="gallery" else "battle")
		"save":
			var error:=Archive.save(b,cam.checkpoint())
			menu_note="已保存此役进度。" if error==OK else "保存失败 · "+error_string(error)
			b.note(menu_note,2.8)
		"load":
			if Archive.resume(map).is_empty():
				menu_note="暂无可读的战场进度。"
				b.note(menu_note)
			else:
				get_parent().open.call_deferred("resume")
		"quality":
			quality=(quality+1)%3
			world.set_quality(quality)
			save_options()
		"cinema":
			cinema=not cinema
			if not cinema:
				release_shot()
			b.note("祭风近景已"+("开启" if cinema else "关闭"))
			save_options()
		"fly":
			release_shot()
			cam.fly=not cam.fly
			cam.elevation=0.
			b.note("自由镜头 · PageUp / PageDown 升降" if cam.fly else "镜头随地势升降")
		"edge":
			cam.edge_pan=not cam.edge_pan
		"mute":
			muted=not muted
			b.note("静音" if muted else "已开启声音")
			save_options()
		"reset_view":
			release_shot()
			cam.fly=false
			cam.elevation=0.
			cam.following=0
			cam.yaw=-.376
			cam.tilt=.838
			cam.desired=33.
		"exit": get_parent().finish.call_deferred()

func save_options() -> void:
	args.quality=quality
	if cinema:
		args.erase("tactical")
	else:
		args.tactical="1"
	if muted:
		args.mute="1"
	else:
		args.erase("mute")

func _input(e:InputEvent) -> void:
	if released or not hud:
		return
	orders.handle(e)

func _notification(what:int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and orders:
		orders.cancel()

func release() -> void:
	released=true
	world.mirror.release()
