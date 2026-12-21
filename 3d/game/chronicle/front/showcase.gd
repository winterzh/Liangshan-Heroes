extends "res://scripts/viewer.gd"
## 首页与人物志共用三维布景，镜头构图、拖动和缩放由首页控制。
const HomeLens=preload("res://chronicle/front/portrait_lens.gd")
var home_yaw:=.34
var home_pitch:=.085
var distance:=1.
var actor_scale:=1.
var anchor_x:=.59
var subject:=""
const Groves=preload("res://scripts/grove_culling.gd")
var groves:Groves

func _ready()->void:
	super()
	if not OS.has_feature("mobile") and get_viewport().mesh_lod_threshold==0.:
		groves=Groves.new()
		groves.partition(landscape)
		groves.observe(cam,mirror.level)
	set_process_input(false)
	set_process_unhandled_input(false)

func _camera()->void:
	yaw=home_yaw
	pitch=home_pitch
	var aspect:=get_viewport().get_visible_rect().size.aspect()
	var right:=Vector3(cos(yaw),0.,-sin(yaw))
	var arm:=Vector3(sin(yaw)*cos(pitch),sin(pitch),cos(yaw)*cos(pitch))
	var shift:=radius*2.*tan(deg_to_rad(cam.fov)*.5)*aspect*(anchor_x-.5)
	var target:=Vector3.UP*focal_height-right*shift
	cam.position=target+arm*radius
	cam.look_at(target)
	lighting.focus(radius,true)
	if groves:groves.observe(cam,mirror.level)
	mirror.sync()

func present(unit:String)->void:
	var model:String=ALIASES.get(unit,unit)
	if hero!=model:
		if model not in available:
			available.append(model)
		change_actor(available.find(model))
	if actor and subject!=unit:
		subject=unit
		actor_scale=actor.avatar.scale.y
		if actor.has_method("set_presence"):
			actor.call("set_presence",unit,true)
		reset_view()
		radius=goal_radius
		focal_height=goal_height
	_camera()

func reset_view()->void:
	home_yaw=HomeLens.opening_yaw(subject,.34)
	home_pitch=.085
	distance=1.
	_adjust()

func rotate_subject(change:Vector2)->void:
	home_yaw=wrapf(home_yaw-.009*change.x,-PI,PI)
	home_pitch=clampf(home_pitch+.005*change.y,-.1,1.17)

func zoom_subject(closer:bool)->void:
	distance=clampf(distance*(.895 if closer else 1./.895),.416,1.24)
	_adjust()

func pinch(factor:float)->void:
	distance=clampf(distance/maxf(.01,factor),.416,1.24)
	_adjust()

func _adjust()->void:
	var frame:=HomeLens.framing(subject)
	var close:=maxf(0.,1.-distance)
	goal_radius=frame.x*distance*actor_scale
	goal_height=(lerpf(frame.y,.94,minf(close*2.,1.))+close*.96)*actor_scale
