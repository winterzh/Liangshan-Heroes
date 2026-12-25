extends Node3D
## Presentation host for all playable maps. Only SagaBattle runs orders and modifies gameplay.
signal action(key:String,options:Dictionary)
const Cues=preload("res://chronicle/effects/signals.gd")
var cues:Cues
const Insignia=preload("res://chronicle/defense/insignia.gd")
var insignia:Insignia
const Grounding=preload("res://chronicle/effects/grounding.gd")
var grounding:Grounding
const Vanguard=preload("res://chronicle/defense/vanguard.gd")
var vanguard:=Vanguard.new()
const Region=preload("res://chronicle/terrain/region.gd")
const Figure=preload("res://chronicle/figure.gd")
const Eye=preload("res://chronicle/overlook.gd")
const Overlay=preload("res://chronicle/standard.gd")
const Mounted=preload("res://chronicle/fauna/mounted.gd")
var beasts:Mounted
var stampede:=preload("res://chronicle/effects/stampede94.gd").new()
const WetSteps = preload("res://effects/climate/steps85.gd")
var wet_steps := WetSteps.new()
const Cargo=preload("res://chronicle/terrain/props.gd")
const Appearance=preload("res://chronicle/scenarios/appearance.gd")
var props:Cargo
const FORTS:="res://chronicle/terrain/strongholds.gd"
var args:Dictionary={}
var studio_test:=false
var options:Dictionary={}
var restore_state:Dictionary={}
var restore_problem:=""
var battle:SagaBattle
var region:Region
const Wetland=preload("res://chronicle/terrain/frogs81.gd")
var marsh:Wetland
const Sparrows=preload("res://chronicle/terrain/sparrows90.gd")
var sparrows:Sparrows
var eye:Eye
var forts
var marks:Overlay
var layer:CanvasLayer
var field:=Node3D.new()
var people:Dictionary={}
var outskirts:=preload("res://chronicle/defense/outskirts93.gd").new()
var retired:Array[Figure]=[]
var quality:=1
var sight:ImageTexture
var sight_pixels:Image
var veil:=PackedByteArray()
var fog_counter:=0.
var wind:=.0
var rain:=.0
var night:=.0
var lightning:=.0
var clock:=.0
var released:=false
var ready_for_orders:=false
const Baijing=preload("res://chronicle/terrain/baijing80.gd")
var tour:Baijing
const Season=preload("res://chronicle/terrain/season.gd")
var season:=Season.new()
var controls:=true
var view_data:Dictionary={}
var selected:Dictionary={}
var drill

## Keep the same shader objects the terrain and effects actually use.
static func exercise_shaders()->Array[Shader]:
	const Fire=preload("res://chronicle/terrain/signal_fire.gd")
	const Shots=Cues.Flights
	const Rites=Cues.Rituals
	const Area=Rites.Area
	return [Fire.SMOKE,Fire.CINDERS,Fire.SPARK,Shots.HEAD,Shots.TAIL,Shots.Arrow.SHADE,
		Area.Circle,Area.Pennant,Area.Gust,Area.Pigment,Area.Wildfire,Rites.Ink,Rites.Facets,Rites.Halo,Insignia.PAINT,
		Region.WOOD,Region.FLAG,Region.Landscape.LEAVES,Region.Land.GROUND,Region.Landscape.WATER]

# Tools can still construct a complete Stage synchronously. When the player
# enters from a menu the host owns the loading surface and releases control
# only after the first render. No physics step is spent building the map.
var staged:=false

func _ready() -> void:
	if not staged:assemble()

func assemble(gate=null) -> void:
	quality=clampi(int(args.get("quality",Settings.quality)),0,2)
	battle=SagaBattle.new()
	if studio_test:battle.set_meta(&"studio_test",true)
	battle.options=options.duplicate(true)
	var saved_board:Variant=restore_state.get("map")
	# 存档的地形和可通行格以旧局为准，避免旧的六十格战场套用新出生点。
	battle.original_defense_layout=saved_board is Dictionary and saved_board.get("size")==Vector2i(60,60)
	battle.change_page.connect(_route)
	battle.release_model.connect(_on_death)
	stampede.bind(self)
	battle.session_over.connect(_end)
	add_child(battle)
	var hud_mode:=battle.hud.process_mode
	if gate:
		battle.hud.process_mode=Node.PROCESS_MODE_DISABLED
		await gate.checkpoint(46,"复原战局与镜头" if not restore_state.is_empty() else "勘定地形")
	var chapter:=battle.level.id()
	if not restore_state.is_empty():
		pass_intro()
		var archive=preload("res://chronicle/archive/snapshot.gd").new(battle)
		if not archive.restore(restore_state):
			restore_problem=archive.problem if archive.problem!="" else "载入战场时出现异常。"
			print("SAVE FAILED ",restore_problem)
			return
		restore_state={}
		clock=battle.effect_clock
	vanguard.setup(self)
	_make_sight()
	eye=Eye.new()
	add_child(eye)
	region=Region.new()
	add_child(region)
	if gate:await gate.checkpoint(48,"勘定地形")
	await region.setup(battle.map,chapter,eye,sight,quality,gate)
	if gate:await gate.checkpoint(86,"渲染水面与光影")
	if region.active:region.settlement.sight_pixels=sight_pixels
	if region.active:marsh=Wetland.install(region)
	if battle.fog:region.field.basin.reveal(veil,battle.map.w)
	battle.map.sample_scenery.changed.connect(region.set_story_object_state)
	for key in battle.map.sample_scenery.story:
		region.set_story_object_state(key,battle.map.sample_scenery.story[key])
	var camera_data:=args.merged(view_data,true)
	var walk:=chapter==Baijing.ID and region.field.editable and battle.map.w==104 and battle.map.h==92
	if walk:
		var opening:=Baijing.pose(0)
		# 编辑器可自行移动开局镜头，旧存档的朝向和距离也始终优先。
		camera_data.merge({"dist":opening.dist,"yaw":opening.yaw,"pitch":opening.pitch})
	eye.setup(self,camera_data)
	if region.active and region.field.defense:outskirts.begin(eye,region.field)
	if region.active and is_instance_valid(battle.hud.minimap):
		battle.hud.minimap.install_relief(region.field)
	if gate:await gate.checkpoint(88,"布置阵营")
	if ResourceLoader.exists(FORTS):
		var script:Script=load(FORTS)
		if script and script.can_instantiate():
			forts=script.new()
			add_child(forts)
			forts.setup(region,battle)
		forts.stampede=stampede
		sparrows=Sparrows.install(self)
	if gate:await gate.checkpoint(90,"预热技能特效")
	beasts=Mounted.new()
	add_child(beasts)
	beasts.setup(self)
	var roster93:Array[String]=[]
	if not vanguard.enabled:roster93=beasts.prime_roster()
	props=Cargo.new()
	add_child(props)
	props.setup(self)
	cues=Cues.new()
	add_child(cues)
	await cues.setup(self,gate)
	if not roster93.is_empty():
		await beasts.prime_skins(roster93,cues.staging,gate!=null)
	if gate:await gate.checkpoint(95,"将士就位")
	field.name="行军"
	add_child(field)
	if DisplayServer.get_name()!="headless" and RenderingServer.get_current_rendering_method()=="forward_plus":
		grounding=Grounding.new()
		field.add_child(grounding)
		grounding.setup(self)
		grounding.visible=quality>0
	layer=CanvasLayer.new()
	layer.layer=4
	add_child(layer)
	marks=Overlay.new()
	marks.stage=self
	marks.b=battle
	marks.eye=eye
	layer.add_child(marks)
	if chapter=="wind_exercise":
		drill=load("res://chronicle/exercise/orders.gd").new()
		battle.hud.add_child(drill)
		drill.setup(self)
	if battle.outposts or not battle.touch_orders:
		insignia=Insignia.new()
		add_child(insignia)
		insignia.setup(self)
		# This parent places the bodies first. Its Battle child then samples
		# the pointer on those poses. Draw the rings with that same sample.
		if not battle.touch_orders:battle.desktop_hover_ready.connect(insignia.sync)
	Settings.settings_applied.connect(_update_options)
	season.setup(chapter,args,Settings.atmosphere)
	if walk:
		tour=Baijing.new()
		add_child(tour)
		tour.setup(self)
	var sightseeing:=walk and not studio_test and battle.level.intro_lines().is_empty()
	if (sightseeing or args.has("fight")) and battle.phase!=SagaBattle.Phase.FIGHT:pass_intro()
	if args.has("clean"):
		battle.hud.hide()
		layer.hide()
	if gate:
		await gate.checkpoint(96,"将士就位")
		show()
	_tick(.0)
	if region.active and region.lighting.forward and not DesktopHost.mobile and not Engine.get_main_loop().has_meta(&"bake_valley80"):
		region.casters=region.Casters.new()
		region.casters.install(self,region.geo.materials)
	if gate:
		await gate.first_view()
		battle.hud.process_mode=hud_mode
	ready_for_orders=true
	print("STAGE ",chapter," chart ",battle.map.w,"×",battle.map.h," forces ",battle.units.size()," view ",eye.state())

func _route(key:String,request:Dictionary)->void:
	if not released:action.emit(key,request)

func _end(clear:bool,report:Dictionary)->void:
	_route("result",{"won":clear,"record":report})

func _update_options()->void:
	if not ready_for_orders or released:return
	var changed:=not args.has("quality") and Settings.quality!=quality
	if changed:quality=Settings.quality
	if changed or (region.active and region.lighting.options!=Settings.graphics):
		region.set_quality(quality)
		if grounding:grounding.visible=quality>0
		_sync_air()
	if season.enabled!=Settings.atmosphere:
		season.enabled=Settings.atmosphere
		_update_weather()
		_sync_air()

func pass_intro()->void:
	for n in 64:
		if battle.phase!=SagaBattle.Phase.INTRO:break
		battle.hud._advance_intro()
	if battle.phase==SagaBattle.Phase.DEPLOY:battle.hud._on_start_pressed()

func _make_sight()->void:
	var w:=battle.map.w
	var h:=battle.map.h
	veil.resize(w*h)
	veil.fill(255)
	if battle.fog:_update_sight()
	_publish_sight(Image.create_from_data(w,h,false,Image.FORMAT_R8,veil))

func _publish_sight(image:Image)->void:
	# Both render consumers use the same immutable R8 snapshot. Avoid blocking
	# the submission queue to retrieve an image that originated on the CPU.
	sight_pixels=image
	if sight:sight.update(image)
	else:sight=ImageTexture.create_from_image(image)
	if is_instance_valid(region) and region.active:region.settlement.sight_pixels=image

func _update_sight()->void:
	var changed:=false
	for j in battle._vision.size():
		var a:int=battle._vision[j]
		var k:=255 if a>=2 else (140 if a==1 else 32)
		if k!=veil[j]:veil[j]=k;changed=true
	if sight and changed:
		_publish_sight(Image.create_from_data(battle.map.w,battle.map.h,false,Image.FORMAT_R8,veil))
		region.field.basin.reveal(veil,battle.map.w)

func in_sight(u:SagaUnit,interacting:=false) -> bool:
	if u.garrisoned or u.story_outcome in ["retreated","embarked"] or u.story_assistance_hidden():return false
	if u.hp<=0. and u.story_outcome.is_empty():return false
	if u.is_resource:
		return u.res_left>0. and (not battle.fog or battle.is_explored_world(u.position))
	if u.faction==SagaUnit.FACTION_GUAN:
		if u._invis_t>0. or u.hidden_in_reeds:return false
		if battle.fog:
			if u.is_building and not interacting:return battle.is_explored_world(u.position)
			return battle.is_visible_world(u.position)
	return true

func is_officiating(u:SagaUnit) -> bool:
	if battle.level.id()=="wind_exercise":
		return u==battle.level.master and battle.level.step==0 and battle.level.channel>=.0
	return u.key=="gongsun_sheng" and battle.mission!=null and battle.mission.active_action_id=="gao_wind" and battle.mission._progress>0.

func dimensions(u:SagaUnit) -> Vector2:
	if u._form_t<=0. and not (u.is_cavalry or u.is_building or u.is_resource) and u.movement_profile!="water" and u.key not in ["tiger_summon","dragon_summon","treasure_cart","siege_ram","siege_cata"] \
			and not battle.options.has("scenario_data"):
		return Vector2(.52,2.) if u.is_hero else Vector2(.42,1.75)
	if is_instance_valid(beasts) and (beasts.animal(u) or beasts.mounted(u)):return beasts.dimensions(u)
	if is_instance_valid(props) and props.handles(u):return props.dimensions(u)
	if is_instance_valid(forts) and forts.handles(u):return forts.dimensions(u)
	if u.is_resource:return Vector2(1.48,3.)
	if u.is_building and not Appearance.person(u):return Vector2(maxf(1.,u.radius/15.),3.2)
	if u.movement_profile=="water":return Vector2(1.5,2.3)
	return Vector2(.52,2.) if u.is_hero else Vector2(.42,1.75)

func _on_death(unit:SagaUnit) -> void:
	if people.has(unit.entity_id):
		var model:Figure=people[unit.entity_id]
		model.fall()
		retired.append(model)
		people.erase(unit.entity_id)

func _place_people(dt:float) -> void:
	var alpha:=Engine.get_physics_interpolation_fraction()
	var budget:=4
	var bounds:=outskirts if battle.units.size()>=56 and outskirts.begin(eye,region.field) else null
	var live:={}
	var shade:bool=grounding!=null and quality>0
	if shade:grounding.begin(eye.global_position,battle.units.size())
	for u:SagaUnit in battle.units:
		if not is_instance_valid(u) or u.is_queued_for_deletion():continue
		if u.is_resource or (u.is_building and not Appearance.person(u)) or u._dying or props.handles(u):continue
		if beasts.animal(u):
			if beasts.shape(u) and people.has(u.entity_id):
				beasts.to_beast(u,people[u.entity_id])
			continue
		if u.movement_profile=="water" and not u.is_hero:continue
		if is_instance_valid(forts) and forts.handles(u) and u.movement_profile!="water":continue
		live[u.entity_id]=true
		var model:Figure=people.get(u.entity_id)
		if not model or model.u!=u:
			if model:model.queue_free()
			model=Figure.new()
			people[u.entity_id]=model
			field.add_child(model)
			model.setup(u,self)
			if stampede.tracks.has(u.entity_id):model.shoved(stampede.tracks[u.entity_id])
			if Mounted.HERO_FORMS.has(u.key):beasts.to_human(u,model)
		if model.step(dt,alpha,budget>0,bounds):
			budget-=1
			if vanguard.enabled and model.lod>0:vanguard.visible_fit(model.body.key)
		if wet_steps.active:wet_steps.person(model)
		if shade:grounding.place(model)
	if shade:grounding.finish()
	for id in people.keys():
		if not live.has(id):
			people[id].queue_free()
			people.erase(id)
	for j in range(retired.size()-1,-1,-1):
		if retired[j].settle(dt):
			retired[j].queue_free()
			retired.remove_at(j)

func _process(dt:float) -> void:
	if ready_for_orders and not released:_tick(dt)

func _landmark(targets:PackedVector3Array,ids:PackedInt64Array,u:SagaUnit)->void:
	var aboard:=u.movement_profile=="water"
	if not aboard and is_instance_valid(forts) and forts.handles(u):return
	var sparring:=battle.level.id()=="level7" and u.key in ["wu_song","jiang_menshen"]
	# 抬腿、腾跃、收步的落脚点会离开战斗圆心数米。取本帧模型，不从下一个物理步猜位置。
	var foot:=eye.display_anchor(u) if sparring else region.world(stampede.position(u,u.position),aboard)
	var chest:=foot+Vector3.UP*(1.62 if aboard else 1.19)
	# 贴地观景时，远处人质的透视孔会把屋脊切开。保留主动选择和镜头附近的己方英雄。
	if not u.selected and not u.inspected and not (sparring and battle.level.st==battle.level.SHOWDOWN):
		var axis:=eye.global_basis.z
		var depth:float=axis.dot(eye.global_position-chest)
		if axis.y<.47 and eye.radius<32.:
			# 转镜时近处的友方英雄仍占用大半个取景宽度。只保护焦点附近已显形的
			# 同伴，远处背景、俘虏和雾里的敌人不能让檐瓦与林冠开孔。
			var near_by:=clampf(eye.radius*.608,3.2,8.64)
			if u.faction!=SagaUnit.FACTION_LIANG or not u.is_hero or chest.distance_squared_to(eye.focus)>near_by*near_by or depth>eye.radius+3.2:
				return
		elif depth>eye.radius+maxf(4.,eye.radius*.34):
			return
	targets.append(chest)
	ids.append(u.entity_id)

# 接招时让开两人之间的狭长区域。只取此前已经过视野筛选的玩家和对手。
# 沿途落点跟着显示坐标，不泄露雾里敌人。负编号不会与战场单位或押送地点相撞。
func _duel_space(targets:PackedVector3Array,ids:PackedInt64Array)->void:
	var l=battle.level
	if l.st!=l.SHOWDOWN or not is_instance_valid(l.wu) or not is_instance_valid(l.menshen):return
	var wi:=ids.find(l.wu.entity_id)
	var ji:=ids.find(l.menshen.entity_id)
	if wi<0 or ji<0:return
	var a:=targets[wi]
	var b:=targets[ji]
	if a.distance_squared_to(b)>7.3*7.3:return
	for i in range(1,6):
		targets.append(a.lerp(b,float(i)/6.))
		ids.append(-100-i)


func _update_weather() -> void:
	var ritual:=.0
	if battle.mission:
		if battle.mission.events.has("gongsun_wind"):
			ritual=1.
		elif battle.mission.active_action_id=="gao_wind":
			ritual=smoothstep(0.,2.,battle.mission._progress)
	if battle.level.id()=="wind_exercise":ritual=battle.level.wind_power()
	season.sample(battle.effect_clock,ritual)
	wind=season.wind
	rain=season.rain
	night=season.night


func _sync_air() -> void:
	var air_time:=clock if battle.phase in [SagaBattle.Phase.INTRO,SagaBattle.Phase.DEPLOY] else season.time
	# The battle clock advances in 30 Hz steps. Waves, cloth, airborne drops
	# and vegetation instead follow the same display time as boats and wakes.
	var motion_time:=clock
	if (get_tree().paused or battle.phase==SagaBattle.Phase.END) and region.motion.time>=0.:
		motion_time=region.motion.time
	region.sync(air_time,eye.focus,wind,rain,night,lightning,season.pose,season.enabled,motion_time)


func _tick(dt:float) -> void:
	clock+=dt
	vanguard.tick(dt)
	eye.tick(dt)
	stampede.tick(dt)
	fog_counter-=dt
	if battle.fog and fog_counter<=0.:
		fog_counter=.11
		_update_sight()
	_update_weather()
	# 快活林没有船台和水上角色，可先解姿势，再为当帧建筑和树冠留出视线。
	var duel:=battle.level.id()=="level7"
	if duel:
		wet_steps.begin(self,dt)
		_place_people(dt)
	var targets:=PackedVector3Array()
	var ids:=PackedInt64Array()
	for u:SagaUnit in battle.selection:
		if is_instance_valid(u) and in_sight(u):
			_landmark(targets,ids,u)
		if targets.size()>=12:break
	var forest:=battle.level.id()=="level6"
	for u:SagaUnit in battle.units:
		if not is_instance_valid(u) or u.selected or u.is_resource:continue
		if u.is_hero or u.is_captive or u.is_noncombat or (forest and u.story_outcome==""):
			if in_sight(u) and eye.contains(u.position,32.):_landmark(targets,ids,u)
		if targets.size()>=22:break
	if forest and battle.phase==SagaBattle.Phase.FIGHT:
		targets.append(region.world(marks.forest_goal())+Vector3.UP*.58)
		ids.append(-1)
	if duel:_duel_space(targets,ids)
	region.sightlines.track(targets,ids,dt/maxf(.05,Engine.time_scale),1.28 if duel else 1.)
	_sync_air()
	if marsh:marsh.tick(self,region.motion.time)
	if sparrows:sparrows.tick(self,region.motion.time)
	if region.harbour:region.harbour.rite(battle.level,clock,wind,quality)
	if is_instance_valid(forts):forts.sync(clock,dt,wind)
	if not duel:
		wet_steps.begin(self,dt)
		_place_people(dt)
	beasts.footfalls = wet_steps if wet_steps.active else null
	beasts.sync(dt)
	props.sync(dt)
	cues.tick(dt)
	if insignia and (dt==.0 or battle.touch_orders or not battle.is_processing()):insignia.sync()
	marks.queue_redraw()

func prepare_exit()->void:
	if released or not vanguard.enabled:return
	ready_for_orders=false
	battle.sealed=true
	process_mode=Node.PROCESS_MODE_DISABLED
	await vanguard.drain(get_tree())

func release()->void:
	if released:return
	released=true
	vanguard.release()
	ready_for_orders=false
	get_tree().paused=false
	Engine.time_scale=1.
	if is_instance_valid(battle):
		battle.sealed=true
		battle.process_mode=Node.PROCESS_MODE_DISABLED
		battle._release_custom_cursor_resources()
	if is_instance_valid(cues):cues.process_mode=Node.PROCESS_MODE_DISABLED
	if is_instance_valid(eye):eye.release()
	if is_instance_valid(beasts):beasts.release()
	if is_instance_valid(props):props.release()
	if is_instance_valid(forts):forts.release()
	marsh=null
	sparrows=null
	if is_instance_valid(region):region.release()
	if is_instance_valid(field) and not field.is_inside_tree():field.free()
	people.clear()
	retired.clear()
	set_process(false)
