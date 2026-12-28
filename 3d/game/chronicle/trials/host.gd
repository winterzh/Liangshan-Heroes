extends Node3D
## 只有此入口持有闯关实例。暂停、重选、重试都不写即时战略战局。
signal action(which:String, options:Dictionary)
const Book=preload("res://chronicle/trials/roster.gd")
const Touch=preload("res://scripts/touch_shell.gd")
const Scenery=preload("res://chronicle/trials/scenery.gd")
const Arena=preload("res://chronicle/trials/arena.gd")
const Board=Arena.Board
const Expedition=preload("res://chronicle/trials/expedition.gd")
const Profile=preload("res://scripts/render_profile.gd")
const SettingsPanel=preload("res://chronicle/core/settings_panel.gd")
const HUD=preload("res://chronicle/trials/hud.gd")
const Shot=preload("res://scripts/shot_curve.gd")
const Orbit=preload("res://chronicle/orbit79.gd")
const CENTER:=Vector2(12,7)
# 近端仍需把对角的地砖留在相机前方，确保整圈机关的透视投影有定义。
const CLOSE:=23.
const FOLLOW:=30.5
var yaw:=Shot.DEFAULT_YAW
var radius:=FOLLOW
var _target:=FOLLOW
var _orbit:=Orbit.new()
var _dolly:=Shot.Glide.new()
const FAR:=108.
var _tracking:=true
var _edge_ready:=false
var _drag:=false
var _steer:=false
var _steer_at:=Vector2.ZERO
var _follow:=CENTER
var _framing:=1.
var _duel_weight:=.0
var _duel_center:=CENTER
var _duel_range:=FOLLOW
var _deployed:=Transform3D()
var _lens:=.0
const SOUNDS:={"hit":"hit","shot":"atk_bow","magic":"cast","coin":"levelup","win":"complete","lose":"fort_breach","click":"click",
	"horn":"sk_rally","drum":"fort_advance","cannon":"sk_stone","fire":"sk_fire"}
var arena:Arena
var field:=Scenery.new()
var eye:Arena.Eye
var hud:=HUD.new()
var run:=Expedition.new()
var heroes:Array
var run_seed:=0
var challenge:=1
var muted:=false
var stopped:=false
var started:=false
var _leaving:=false
var _previous:Dictionary={}
var _settings:SettingsPanel
var _step_credit:=0.
var _result:=false
var forks:Array=[]
var picked:=0
# 只记录本次界面停留时长，不写档，也不参与逻辑结算。
var reading_msec:=0
var _choice_at:=-1

func setup(request:Dictionary,silent:=false)->void:
	Engine.time_scale=Settings.game_speed
	muted=silent
	heroes=Book.party(request)
	challenge=Book.challenge(request)
	run_seed=int(request.get("seed",0))
	if not run_seed:
		var rng:=RandomNumberGenerator.new()
		rng.randomize()
		run_seed=rng.randi_range(1,99999999)
	add_child(field)
	field.position=Vector3(Board.OFFSET.x,0.,Board.OFFSET.y)
	var layer:=CanvasLayer.new()
	layer.layer=9
	add_child(layer)
	layer.add_child(hud)
	hud.setup(self)
	get_viewport().size_changed.connect(_fit)
	Settings.settings_applied.connect(_graphic_options)
	_graphic_options()
	_fit()
	if not muted:Music.enter_battle(get_instance_id(),"gauntlet","forest")
	run.setup(self,"maze",run_seed,heroes.duplicate())
	started=true
	print("GAUNTLET ",run_seed," ",heroes)

# 与战役共享用户选定的采样、渲染分辨率和画质。暂停中改动也立即可见。
func _graphic_options()->void:
	if _leaving or DisplayServer.get_name()=="headless":return
	var vp:=get_viewport()
	var forward:=RenderingServer.get_current_rendering_method()=="forward_plus"
	var options:=Profile.clean(Settings.graphics)
	Profile.apply_aa(vp,options.aa,forward,Settings.quality>=2 and forward,options.mobile_scale)
	vp.use_debanding=Settings.quality>0
	if is_instance_valid(arena):
		_lens=.0
		arena.quality=Settings.quality
		if is_instance_valid(arena.grounding):arena.grounding.visible=Settings.quality>0
	field.graphic_options(options,Settings.quality)
	if is_instance_valid(eye):field.reflect_lake(eye)

# 战役通用开场机位。窄屏留出上下操作区，刘海只影响界面安全区。
func _fit()->void:
	var vp:=get_viewport()
	var size:=vp.get_visible_rect().size
	if size.x<=0. or size.y<=0.:return
	var pad:=Touch.safe(vp)
	var area:=Rect2(pad.x,pad.y,size.x-pad.x-pad.z,size.y-pad.y-pad.w)
	var k:=maxf(.1,minf(area.size.x/1600.,area.size.y/900.))
	hud.scale=Vector2.ONE*k
	hud.position=(area.get_center()-hud.size*.5*k).round()
	_framing=size.y/(900.*k)
	_lens=.0
	_reframe()

func _reframe(dt:=.0)->void:
	if not is_instance_valid(eye):return
	var h:=deg_to_rad(yaw)
	var forward:=Vector2(sin(h),cos(h))
	var wide:=smoothstep(CLOSE,FOLLOW,radius)
	var overlook:=smoothstep(Shot.WIDE,FAR,radius)
	var lead:=Vector2.RIGHT*clampf((12.-_follow.x)*.18,-3.7,3.7) if _tracking else Vector2.ZERO
	var center:=(_follow+lead*wide).lerp(CENTER,overlook)+forward*(1.8*wide)
	# 保留战役的默认镜头朝向。用首领头顶、主将脚下在视轴上的投影留出上下操作区。
	var duel:=is_instance_valid(arena.giant) and arena.giant.hp>0. and _tracking
	var blend:=1.-exp(-5.*dt)
	_duel_weight=lerpf(_duel_weight,1. if duel else .0,blend)
	var dist:=radius
	if duel:
		var foe:=Board.meters(arena.giant.position)
		var mid:=_follow.lerp(foe,.52)
		if _duel_weight<.12:_duel_center=mid
		_duel_center=_duel_center.lerp(mid,1.-exp(-6.*dt))
		var height:=2.12*float(arena.giant.get_meta(&"trial_giant",1.))
		var top:=maxf(height-(foe-_duel_center).dot(forward),2.-(_follow-_duel_center).dot(forward))
		var low:=maxf((foe-_duel_center).dot(forward),(_follow-_duel_center).dot(forward))
		eye.framing_height=_duel_weight*((top-low)*.5-.065*(top+low))
		var across:=absf((foe-_follow).dot(forward.orthogonal()))
		var wanted:=clampf(maxf((top+low)*1.72+5.,across*1.16+9.),FOLLOW,72.)
		_duel_range=lerpf(_duel_range,wanted,1.-exp(-3.*dt))
	else:eye.framing_height=lerpf(eye.framing_height,.0,blend)
	if _duel_weight>.001:
		center=center.lerp(_duel_center,_duel_weight)
		dist=lerpf(radius,clampf(_duel_range*(radius/FOLLOW),CLOSE,FAR),_duel_weight)
	eye.center=center+Board.OFFSET
	eye.radius=dist
	eye.target_radius=dist
	eye.pitch=Shot.elevation(radius*Shot.WIDE/FOLLOW)
	eye.yaw=yaw
	eye.fov=rad_to_deg(2.*atan(tan(deg_to_rad(Shot.lens(radius))*.5)*_framing))
	eye.reframe(dt)
	field.reflect_lake(eye)
	if not stopped and run.run.phase==Expedition.Run.Phase.READY and arena.process_mode==Node.PROCESS_MODE_DISABLED:
		if _deployed!=eye.global_transform or _lens!=eye.fov:
			_deployed=eye.global_transform
			_lens=eye.fov
			arena.place_army(.0)

func _process(dt:float)->void:
	if not started or stopped or _leaving:return
	arena.battle._advance_click(dt)
	# 胜败已定，战斗树仍按原时机停住。翻页前的 24 步只推进表现层，
	# 让最后一击的收招、倒地和飘字按原本的游戏速度播完。
	if run._settle>0 and arena.process_mode==Node.PROCESS_MODE_DISABLED:
		arena._tick(dt)
	# 镜头输入用真实时间；战斗、动画与特效使用设置中的游戏速度。
	dt/=maxf(.1,Engine.time_scale)
	var dir:=Vector2(int(Input.is_key_pressed(KEY_RIGHT))-int(Input.is_key_pressed(KEY_LEFT)),
		int(Input.is_key_pressed(KEY_DOWN))-int(Input.is_key_pressed(KEY_UP)))
	var vp:=get_viewport()
	var p:=vp.get_mouse_position()
	var size:=vp.get_visible_rect().size
	if _edge_ready and Settings.edge_scroll and not Touch.enabled() and get_window().has_focus() and Rect2(Vector2.ZERO,size).has_point(p):
		dir+=Vector2(int(p.x>size.x-6.)-int(p.x<6.),int(p.y>size.y-6.)-int(p.y<6.))
	if not dir.is_zero_approx():
		move_camera(_follow+to_field(dir.normalized())*dt*radius*.6*Settings.cam_speed)
	if _steer and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and _steer_at.distance_to(p)>6.:
		var dest:=ground_at(p)
		if dest.is_finite() and not hud.blocks_field(hud.get_global_transform_with_canvas().affine_inverse()*p):
			run.issue("steer",dest)
			_steer_at=p
	yaw=_orbit.advance(yaw,dt)
	radius=_dolly.travel(radius,_target,dt)
	if _tracking:_follow=_follow.lerp(run.run.leader.p,1.-exp(-10.*dt))
	_reframe(dt*Engine.time_scale)
	_refresh_pointer()
	arena.marks.queue_redraw()

func _refresh_pointer()->void:
	var b:=arena.battle
	var mouse:=aim_pointer()
	var at:=hud.get_global_transform_with_canvas().affine_inverse()*mouse
	var prev=b.overlay.hover_unit
	b.overlay.hover_unit=null
	b.overlay.pointer_actor=null
	var p:=ground_at(mouse)
	var reach:float=hud.hover_reach()
	var inside:=mouse.is_finite() and get_viewport().get_visible_rect().has_point(mouse)
	var can_show:=inside and p.is_finite() and not hud.blocks_field(at) and not Touch.enabled()
	var sample:={"valid":can_show,"hover":reach,"attack":run.aim==Expedition.ATTACK,"move":run.aim==Expedition.WALK}
	if can_show:
		sample.point=run.cast_point(p)
		var hit:SagaUnit=run._pick(p,at).get("unit") if not sample.move else null
		if is_instance_valid(hit):
			b.overlay.pointer_actor=hit
			if b._ability_armed!="":
				var spec:=b._aim_spec()
				if spec.get("target","point")=="unit":
					var target:=b._armed_unit_at(b.to_screen(hit.position),spec.get("unit_team","enemy"),true,hit)
					if is_instance_valid(target) and b.cast_target_error(b._ability_caster,target,spec).is_empty():
						b.overlay.hover_unit=target
						run._clear_bad_target()
			elif not sample.attack or b._projected_enemy(hit):b.overlay.hover_unit=hit
	arena.aim_sample=sample
	if prev!=b.overlay.hover_unit and arena.insignia:arena.insignia.sync()

func move_camera(p:Vector2)->void:
	_tracking=false
	_follow=p.clamp(Expedition.Run.Rooms.MIN_P,Expedition.Run.Rooms.MAX_P)
	_reframe()

func map_order(p:Vector2)->void:
	run.issue("move",p)

func select_hero(i:int)->void:
	if i<0 or i>=run.run.heroes.size() or run.run.heroes[i].hp<=0:return
	run.control(i,true)

func binding(action_id:String)->int:
	return Settings.key_for(action_id)

func key_label(action_id:String)->String:
	return Settings.keycap_label(action_id)

func quick_amove()->bool:
	return Settings.quick_amove

func release_cast()->bool:
	return Settings.cast_on_release

func rings()->bool:
	return Settings.show_range_rings

func aim_pointer()->Vector2:
	var p:Vector2=arena.battle.overlay.pointer
	return p if p.is_finite() else get_viewport().get_mouse_position()

func cursor_order()->void:
	var p:=aim_pointer()
	var at:=hud.get_global_transform_with_canvas().affine_inverse()*p
	if hud.blocks_field(at):
		run.cancel_aim()
	else:
		run.click(ground_at(p),false,at)

func _notification(what:int)->void:
	if what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_PAUSED]:
		if started and (run.release_key!=KEY_NONE or not run._after_orders.is_empty()):run.suspend_input()
		_orbit.stop()

		_edge_ready=false
		_drag=false
		_steer=false

func _zoom(amount:float)->void:
	_target=clampf(_target*exp(-.161*amount*Settings.zoom_sens),CLOSE,FAR)

func to_field(dir:Vector2)->Vector2:
	return dir.rotated(-deg_to_rad(yaw))

func project(p:Vector2,height:=0.)->Vector2:
	var point:=Vector3(p.x+Board.OFFSET.x,height,p.y+Board.OFFSET.y)
	if eye.is_position_behind(point):return Vector2(-4096.,-4096.)
	return (eye.unproject_position(point)-hud.position)/hud.scale

func ground_at(pixel:Vector2)->Vector2:
	var start:=eye.project_ray_origin(pixel)
	var ray:=eye.project_ray_normal(pixel)
	if ray.y>=-.0001:return Vector2.INF
	var hit:=start-ray*(start.y/ray.y)
	return Vector2(hit.x,hit.z)-Board.OFFSET

func _unmount()->void:
	if not is_instance_valid(arena):return
	field.release_lake()
	arena.release()
	remove_child(arena)
	arena.queue_free()
	arena=null
	eye=null

func land(theme:int,blocks:Array,road:Array=[],props:Array=[])->void:
	hud.hint=""
	_step_credit=0.
	_duel_weight=0.
	_duel_range=FOLLOW
	_tracking=true
	_edge_ready=false
	_unmount()
	field.build(theme,blocks,road,props)
	arena=Arena.new()
	arena.field_sun=field._sun
	add_child(arena)
	arena.mount(run.run.room,run_seed+run.run.floor_no*4099)
	arena.marks.trial_hud=hud
	if field.shallows and DisplayServer.get_name()!="headless":
		arena.ford(field)
	eye=arena.eye
	run.run.attach(arena)
	_follow=run.run.leader.p
	_reframe()
	arena._tick(0.)
	_deployed=eye.global_transform
	_lens=eye.fov
	_freeze(true)

func _freeze(value:bool)->void:
	if not is_instance_valid(arena):return
	# 战斗结算早于下一次渲染，补交一次临终姿势和空的合批。手动暂停仍停在原帧。
	if value and arena.process_mode!=Node.PROCESS_MODE_DISABLED and run.run.phase>=Expedition.Run.Phase.WON:
		arena._tick(.0)
	arena.process_mode=Node.PROCESS_MODE_DISABLED if value else Node.PROCESS_MODE_INHERIT
	arena.marks.visible=not stopped

func profile(model:String)->void:
	hud.profile=model

func header(status:String,goal:String)->void:
	hud.status=status
	hud.goal=goal

func bar(title:String,detail:String,buttons:Array)->void:
	hud.bar(title,detail,buttons)

func sound(key:String)->void:
	if muted:return
	if key in ["hit","shot","magic"]:Music.note_contact(get_instance_id())
	if SOUNDS.has(key):Sfx.play(SOUNDS[key],-5.,.04,90)

func note(message:String)->void:
	hud.notify_player(message)

func paths(options:Array)->void:
	forks=options
	picked=0

func branch()->int:
	return picked

func pick_route(i:int)->void:
	if not stopped or _leaving or not _previous.is_empty() or i<0 or i>=forks.size():return
	picked=i
	hud.route_changed()
	sound("click")

func choice(title:String,subtitle:String,items:Array)->void:
	_orbit.stop()
	stopped=true
	_steer=false
	_drag=false
	_freeze(true)
	hud.open(title,subtitle,items)
	if not _result and _previous.is_empty() and not run.reading:_choice_at=Time.get_ticks_msec()

func finish(won:bool,title:String,detail:String)->void:
	_result=true
	if not muted:Music.finish_battle(get_instance_id(),won)
	choice(title,detail,[["再战此阵","同阵容与原始种子",_retry.bind(true)],["另闯新阵","重新生成关卡与符文",_retry.bind(false)],["重选好汉","返回好汉名册",_retire]])

func _record_choice()->void:
	if _choice_at>=0:
		reading_msec+=Time.get_ticks_msec()-_choice_at
		_choice_at=-1

func pause_run()->void:
	if _result or _leaving or not started or not _previous.is_empty():return
	_record_choice()
	_previous=hud.dialog.duplicate()
	_previous["paused"]=stopped
	run.suspend_input()
	choice("暂歇 · "+Book.caption(heroes),_pause_tip(),[["继续闯关","回到刚才的局面",_resume],["重开此阵","舍弃本局进度\n沿用原始种子",_retry.bind(true)],["重选好汉","舍弃本局进度\n回到选将页",_retire]])

func _pause_tip()->String:
	var tip:=Expedition.Story.logbook(run.run)+"　·　游戏速度 ×%.1f\n点地移动，点敌锁定。靠近后自动攻击，红色预警落下前闪避。" % Settings.game_speed
	if not Touch.enabled():
		tip+="\n%s / %s / %s / %s 施招　%s 闪避　%s 饮药　%s 换将　%s 查阅　滚轮缩放　\\ 复位"%[
			key_label("command_0"),key_label("command_1"),key_label("command_2"),key_label("command_3"),
			key_label("alert"),key_label("item_0"),key_label("subgroup"),key_label("item_4")]
	return tip

func open_settings()->void:
	if _leaving or not stopped or _previous.is_empty() or _settings:return
	hud.popup.hide()
	_settings=SettingsPanel.new()
	_settings.name="BattleSettings"
	_settings.gauntlet=true
	_settings.on_close=_settings_closed
	# 与战役共用整个视口，让触屏面板只扣除一次安全区。
	hud.get_parent().add_child(_settings)

func _settings_closed()->void:
	_settings=null
	if _leaving:return
	Engine.time_scale=Settings.game_speed
	hud.dialog.subtitle=_pause_tip()
	hud.popup.show()
	hud.popup.queue_redraw()

func _resume()->void:
	var state:=_previous
	_previous={}
	if state.paused:choice(state.title,state.subtitle,state.items)

func respond(index:int)->void:
	if _leaving or _settings or not stopped or hud.dialog.is_empty():return
	var items:Array=hud.dialog.items
	if index<0 or index>=items.size():return
	var callback:Callable=items[index][2]
	_record_choice()
	hud.close()
	stopped=false
	_freeze(run.run.phase!=run.run.Phase.FIGHT)
	sound("click")
	callback.call()

func _retry(same:bool)->void:
	_leave("gauntlet",{"heroes":heroes,"challenge":challenge,"seed":run_seed if same else 0})

func _retire()->void:
	_leave("home",{"page":"trials","gauntlet":{"heroes":heroes,"challenge":challenge}})

func _leave(destination:String,details:Dictionary)->void:
	if _leaving:return
	_leaving=true
	action.emit(destination,details)

func _physics_process(dt:float)->void:
	if not started or stopped or _leaving:return
	# Godot 的物理回调频率不随倍率改变，dt 已含 time_scale。每步始终结算 1/30 秒。
	_step_credit+=dt*30.
	while _step_credit>=1.-.000001 and not stopped and not _leaving:
		_step_credit=maxf(0.,_step_credit-1.)
		run.tick()
	if not stopped:_freeze(run.run.phase!=run.run.Phase.FIGHT)

func _input(event:InputEvent)->void:
	if _leaving or _settings or not started:return
	if event is InputEventMouse and not stopped:arena.battle.overlay.pointer=event.position
	if event is InputEventMouseMotion and not stopped:
		_edge_ready=true
		if _drag:
			var before:=ground_at(event.position-event.relative)
			var after:=ground_at(event.position)
			if before.is_finite() and after.is_finite():move_camera(_follow+before-after)
	if event is InputEventMouseButton and not event.pressed:
		if event.button_index==MOUSE_BUTTON_MIDDLE:_drag=false
		if event.button_index==MOUSE_BUTTON_RIGHT:_steer=false
	if event is InputEventKey and not event.pressed:
		_orbit.release(event)
		if not stopped and event.keycode!=KEY_NONE and (event.keycode==run.release_key or release_cast() and not run._after_orders.is_empty()):
			for slot in 4:
				if event.keycode!=binding("command_%d"%slot):continue
				var screen:=aim_pointer()
				var where:=hud.get_global_transform_with_canvas().affine_inverse()*screen
				if run.release_at(event.keycode,ground_at(screen),where,hud.blocks_field(where)):
					get_viewport().set_input_as_handled()
				break
	if event is InputEventKey and event.pressed and not event.echo:
		if event.alt_pressed or DesktopHost.shortcut(event) or event.keycode==KEY_F11:return
		if hud.folio.reviewing() and event.keycode in [KEY_ESCAPE,binding("item_4")]:
			hud.folio.restore()
		elif _result and not hud.folio.enabled() and event.keycode==binding("item_4"):
			hud.review_result()
		elif run.reading and _previous.is_empty() and event.keycode in [KEY_ESCAPE,binding("item_4")]:
			hud.close()
			stopped=false
			_freeze(run.run.phase!=run.run.Phase.FIGHT)
			run.close_book()
		elif event.keycode==KEY_ESCAPE:
			if not stopped and run.aim!=Expedition.FREE:run.cancel_aim()
			elif _result:_retire()
			elif not _previous.is_empty():respond(0)
			else:pause_run()
		elif stopped:
			if hud.folio.shortcut(event.keycode):pass
			elif event.keycode>=KEY_1 and event.keycode<=KEY_8:respond(event.keycode-KEY_1)
			elif event.keycode>=KEY_KP_1 and event.keycode<=KEY_KP_8:respond(event.keycode-KEY_KP_1)
			elif event.keycode in [KEY_LEFT,KEY_RIGHT]:pick_route(0 if event.keycode==KEY_LEFT else 1)
		elif not event.shift_pressed and Orbit.code(event) in Orbit.KEYS:
			if Orbit.code(event)==KEY_BACKSLASH:
				_orbit.stop()
				_dolly.reset()
				_tracking=true
				_follow=run.run.leader.p
				yaw=Shot.DEFAULT_YAW
				radius=FOLLOW
				_target=radius
				_reframe()
			else:_orbit.press(Orbit.code(event),yaw)
		else:
			_steer=false
			if event.keycode==binding("subgroup"):_tracking=true
			run.key(event.keycode)
		get_viewport().set_input_as_handled()

func _unhandled_input(event:InputEvent)->void:
	if not started or stopped or _leaving or _settings:return
	if DesktopHost.mac and event is InputEventMagnifyGesture:
		_zoom(log(DesktopHost.magnification(event))/.161)
		get_viewport().set_input_as_handled()
		return
	if not event is InputEventMouseButton or not event.pressed:return
	var at:Vector2=hud.get_global_transform_with_canvas().affine_inverse()*event.position
	if hud.blocks_field(at):return
	if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		var amount:float=event.factor if event.factor>0. else 1.
		_zoom(amount if event.button_index==MOUSE_BUTTON_WHEEL_UP else -amount)
	elif event.button_index==MOUSE_BUTTON_MIDDLE:
		_drag=true
	elif event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
		var p:=ground_at(event.position)
		if not p.is_finite():return
		var right:bool=event.button_index==MOUSE_BUTTON_RIGHT
		_steer_at=event.position
		_steer=right and Settings.hold_to_move and run.aim==Expedition.FREE
		run.click(p,right,at,{},true,event.double_click)
		if run.run.orders and run.run.orders.back()[0]!="move":_steer=false
	else:return
	get_viewport().set_input_as_handled()

func release()->void:
	if not started:return
	started=false
	_leaving=true
	Engine.time_scale=1.
	if run.has_method("release"):run.call("release")
	_previous.clear()
	hud.close()
	_unmount()
	if get_viewport().size_changed.is_connected(_fit):get_viewport().size_changed.disconnect(_fit)
