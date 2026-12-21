extends CanvasLayer
## 由本地赏景入口在独立用户目录中打开，不走玩家进度或战役菜单。
## 相机和昼夜都来自驻守战。只有环境和镜头继续更新。
const Season=preload("res://chronicle/terrain/season.gd")
const Orbit=preload("res://chronicle/orbit79.gd")
const Ink79=preload("res://ui/ink.gd")
const TITLES:=["忠义堂","湖边树林","山门","松梢","水岸","夜堂"]
const HELP:="1 忠义堂    2 湖边树林    3–6 换景      [ ] 或拖动环视    \\ 复位    滚轮推拉      T 昼夜    R 雨晴    H 隐藏    Esc 退出"

var scene
var season:=Season.new()
var _app
var _live:=false
var _guide_on:=true
var failed:=false
var _orbit:=Orbit.new()
var _curtain:=ColorRect.new()
var _hint:=Label.new()
var _views:Array=[]
var _index:=-1
var _time:=.0
var _motion:=.0
var _distance:=.0
var _heading:=.0
var _pitch:=.0
var _target_distance:=.0
var _moving:=false
var _change_scene:=false
var _exit:=false

func _ready()->void:
	layer=126
	process_mode=Node.PROCESS_MODE_ALWAYS
	get_window().focus_exited.connect(_orbit.stop)
	add_child(_curtain)
	_curtain.color=Color("0b1417")
	_curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var welcome:=Label.new()
	_curtain.add_child(welcome)
	welcome.add_theme_font_override("font",Ink79.face(0))
	welcome.add_theme_font_size_override("font_size",24)
	welcome.add_theme_color_override("font_color",Color("dbccab"))
	welcome.text="梁山泊   ·   入景"
	welcome.set_anchors_and_offsets_preset(Control.PRESET_CENTER)

func _input(event:InputEvent)->void:
	if event is InputEventKey or event is InputEventMouse:
		get_viewport().set_input_as_handled()
		_command(event)

func _process(dt:float)->void:
	if not _live or _app.stopping:return
	if _exit:
		_close()
		return
	_advance(clampf(dt,.0,.1))

func _close()->void:
	_live=false
	if _app.stopping:return
	get_tree().paused=false
	_app.finish.call_deferred(int(failed))

func _fail(why:String)->void:
	push_error("梁山赏景 · "+why)
	failed=true
	_exit=true

func _guide()->void:
	# Keep the controls above any paused battle or menu input.
	get_parent().move_child(self,-1)
	add_child(_hint)
	_hint.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_hint.text=HELP
	_hint.add_theme_font_override("font",Ink79.face(0))
	_hint.add_theme_font_size_override("font_size",15)
	_hint.add_theme_color_override("font_color",Color("efe3c6"))
	var bg:=StyleBoxFlat.new()
	bg.bg_color=Color(.029,.055,.057,.79)
	bg.set_corner_radius_all(3)
	bg.set_content_margin_all(9.)
	_hint.add_theme_stylebox_override("normal",bg)
	_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_hint.position+=Vector2(16.,-14.)
	_hint.visible=_guide_on

func _go(i:int)->void:
	_orbit.stop()
	_index=i
	var pose:Array=_views[i]
	_distance=pose[2]
	_target_distance=_distance
	_pitch=pose[3]
	_heading=pose[4]
	_time=pose[5]
	_motion=_time
	season.forced_rain=-1.
	_change_scene=true
	_moving=true
	get_window().title="水浒英雄传 3D  ·  "+str(TITLES[i])

func _command(event:InputEvent)->void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_ESCAPE:
		_exit=true
		return
	if _index<0 or _exit:return
	if event is InputEventKey:
		if not event.pressed:
			_orbit.release(event)
			return
		if event.echo or event.ctrl_pressed or event.alt_pressed or event.shift_pressed or event.meta_pressed:return
		var turn:=Orbit.code(event)
		if turn==KEY_BACKSLASH or event.keycode==KEY_END:
			# 保留当前时辰、雨势和机位，只复位观察角度与镜头距离。
			_orbit.stop()
			_target_distance=_views[_index][2]
			_pitch=_views[_index][3]
			_heading=_views[_index][4]
			_moving=true
			return
		if turn in Orbit.KEYS:
			_orbit.press(turn,_heading)
			return
	if event is InputEventKey and event.pressed and not event.echo:
		var code:int=event.keycode
		if code>=KEY_1 and code<=KEY_6:_go(code-KEY_1)
		elif code>=KEY_KP_1 and code<=KEY_KP_6:_go(code-KEY_KP_1)
		elif code==KEY_H:_hint.visible=not _hint.visible
		elif code==KEY_T:
			var hour:=fposmod(_time,Season.WATCH)
			_time=394. if hour<320. or hour>883. else (677. if hour<529. else 31.)
		elif code==KEY_R:
			season.forced_rain=.0 if season.rain>.15 else .734
	elif event is InputEventMouseMotion and (event.button_mask&(MOUSE_BUTTON_MASK_LEFT|MOUSE_BUTTON_MASK_RIGHT))!=0:
		_orbit.stop()
		_heading=wrapf(_heading-event.relative.x*.21,-180.,180.)
		_pitch=clampf(_pitch+event.relative.y*.17,.0,76.)
		_moving=true
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index not in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:return
		var direction:float=-1. if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1.
		var steps:float=event.factor if event.factor>0. else 1.
		_target_distance=clampf(_target_distance*pow(1.125,direction*steps),3.4,56.)

func _lens()->void:
	var pose:Array=_views[_index]
	var center:=Vector2(pose[0],pose[1])
	var eye=scene.eye
	var ok:bool=eye.recall({"x":center.x,"z":center.y,"dist":_distance,"yaw":_heading,"pitch":_pitch})
	if not ok:
		_fail("相机未能切换")
		return
	# Refresh selection occlusion and character visibility on a cut without
	# moving the battle clock. Ordinary orbit and dolly use the same RTS lens.
	if _change_scene:scene._tick(.0)
	if pose.size()==7:
		var target:=Vector3(center.x,scene.region.ground(center)+pose[6],center.y)
		var point:Vector3=eye.global_position+(target-eye.focus)
		point.y=maxf(point.y,scene.region.ground(Vector2(point.x,point.z))+1.2)
		eye.focus=target
		eye.global_position=point
		eye.look_at(target,Vector3.UP)
	_moving=false
	_change_scene=false

func _advance(delta:float)->void:
	if _orbit.active():
		_heading=_orbit.advance(_heading,delta)
		_moving=true
	if _distance!=_target_distance:
		_distance=lerpf(_distance,_target_distance,1.-exp(-15.*delta))
		if absf(_distance-_target_distance)<.002:_distance=_target_distance
		_moving=true
	if _moving:_lens()
	_time+=delta
	_motion+=delta
	# A separate presentation clock keeps cloth and ripples continuous when
	# the sun is moved to a new watch. No step of SagaBattle is simulated.
	season.sample(_time,.0)
	scene.region.sync(_time,scene.eye.focus,season.wind,season.rain,season.night,.0,season.pose,true,_motion)
	scene.forts.sync(_motion,.0,season.wind)

func settle(count:int)->void:
	for i in count:
		if _app.stopping or _exit:return
		_advance(1./60.)
		await get_tree().process_frame

func run(app,first:int,tips:bool)->void:
	if not await prepare(app,first,tips):
		_close()
		return
	_live=true

func prepare(app,first:int,tips:bool)->bool:
	_app=app
	_guide_on=tips
	# Let the curtain draw before loading the skirmish. No level UI flashes.
	await get_tree().process_frame
	await get_tree().process_frame
	if app.stopping or _exit:return false
	var setup:={"id":"skirmish","defense_waves":60,"reveal_map":true,"seed":260917,
		"auto_micro_level":0,"ai_friendly":false,"auto_camera":false}
	if not app.launch(setup):
		_fail("驻守战载入失败")
		return false
	scene=app.screen
	scene.pass_intro()
	for i in 8:
		await get_tree().process_frame
		if app.stopping or _exit:return false
	var battle=scene.battle
	if not is_instance_valid(battle.level.hall):
		_fail("缺少忠义堂")
		return false
	var h:Vector2=battle.level.hall.position/16.
	_views=[
		[h.x-.1,h.y+1.9,11.,3.,-29.,394.,1.66],
		[20.15,15.3,7.9,10.,105.,.0,1.92],
		[h.x,h.y+1.8,18.9,12.,.0,401.,2.64],
		[18.3,15.2,7.3,7.,142.,409.,1.97],
		[20.3,15.55,6.5,9.,-48.,31.,1.68],
		[h.x,h.y+2.,11.5,16.,-23.,677.]]
	battle._set_selection([])
	scene.layer.hide()
	battle.hud.hide()
	battle.camera.hold_manual_view()
	if not scene.eye.recall({"x":h.x,"z":h.y,"dist":33.,"pitch":45.,"yaw":5.}):
		_fail("初始镜头无效")
		return false
	for i in 5:
		await get_tree().process_frame
		if app.stopping or _exit:return false
	get_tree().paused=true
	scene.set_process(false)
	season.setup("skirmish",{},true)
	_guide()
	_go(clampi(first,1,TITLES.size())-1)
	await settle(12)
	if app.stopping or _exit:return false
	_curtain.hide()
	print("VISIT79 ",_index+1," ",TITLES[_index]," frozen=",battle.time_played," quality=",scene.quality)
	return true
