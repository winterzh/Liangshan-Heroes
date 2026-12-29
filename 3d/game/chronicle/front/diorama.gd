extends SubViewportContainer
## 按需开启独立预览，沿用实战的模型选择、装束、骨架和动作。
const Cast = preload("res://chronicle/ensemble/cast.gd")
const Actor = preload("res://scripts/actor.gd")
const Performer = preload("res://chronicle/front/armature_display.gd")
const Profile = preload("res://scripts/render_profile.gd")
const ARTIFACT := "res://chronicle/front/artifact_display.gd"
const PoseFrame=preload("res://chronicle/front/pose_frame154.gd")
const CLIPS := Actor.CLIPS
const ORIGINALS := {"gongsun_sheng":"公孙胜","lin_chong":"林冲","liu_tang":"刘唐","guard":"朴刀手","imperial":"刀盾兵"}
static var _roles := {}
static var _costumes := {}
static var _motion_index := {}
static var _portrait_shader:Shader
signal turned(yaw: float)
var actor: Actor
var company: Performer
var artifact
var shared_shapes: Dictionary = {}
var clips: Array = []
var shot: Array = [4.84,.99,.78]
var pedestal: MeshInstance3D
var ring: MeshInstance3D
var lights: Array[DirectionalLight3D]=[]
var zoom := 1.
var pitch := .09
var orbit := false
var initial_yaw := .48
var paused := false
var eye: Camera3D
var pane: SubViewport
var _air:Environment
var yaw := .48
var motion := "Walk"
var dragging := false

static func supports(key: String) -> bool:
	return Cast.has_role(key) and ResourceLoader.exists("res://models/"+Cast.model_id(key,"",0)+".glb")

static func can_play(key: String, clip: String) -> bool:
	if clip=="" or not supports(key):
		return false
	if clip in CLIPS:
		return true
	if not clip in Actor.ROUTINES:
		return false
	var path:=Cast.model_id(key,"",0)
	if not _motion_index.has(path):
		# 读模型实际动作表。没有独立动作的技能不挂演示按钮。
		var avatar: Node=(load("res://models/"+path+".glb") as PackedScene).instantiate()
		var library:=avatar.find_children("*","AnimationPlayer",true,false)
		_motion_index[path]=library[0].get_animation_list() if library else PackedStringArray()
		avatar.free()
	return clip in _motion_index[path]

static func roles() -> Dictionary:
	if _roles.is_empty():
		for key in ORIGINALS:
			if supports(key):
				_roles[key] = ORIGINALS[key]
		for key in Cast.Catalogue.MEMBERS:
			if supports(key):
				_roles[key] = Cast.Catalogue.MEMBERS[key][5]
		for pair in Cast.Catalogue.COSTUMES:
			var item: String = Cast.Catalogue.COSTUMES[pair]
			var unit := String(pair).get_slice("/",0)
			# 共用装束路由的群演或召唤物并非本人的变装，不能误挂原人物的传记。
			var title := str(_roles.get(item,""))
			if item!=unit and title.contains("·") and title.get_slice("·",0)==_roles.get(unit,"") and not _costumes.has(item):
				_costumes[item] = unit
	return _roles

static func character(key: String) -> String:
	return _costumes.get(key,key)

static func can_present(key:String, definition:Dictionary) -> bool:
	return supports(key) or key in ["war_elephant","tiger_summon","dragon_summon"] or is_artifact(key,definition)

static func is_artifact(key:String, definition:Dictionary) -> bool:
	# 场景脚本按需加载，普通人物条目不创建地形。
	if not (definition.get("building",false) or definition.get("movement_profile","")=="water" \
			or key in ["siege_ram","siege_cata","treasure_cart","guan_zhanchuan"]):
		return false
	return load(ARTIFACT).supports(key,definition)

func present(key: String, action: String, start_angle: float, definition: Dictionary={}, variant:="") -> void:
	if not can_present(key,definition):
		return
	stretch = true
	mouse_filter = MOUSE_FILTER_STOP
	mouse_force_pass_scroll_events = false
	mouse_default_cursor_shape = CURSOR_DRAG
	pane = SubViewport.new()
	# 透明窗口会关闭人物材质的次表面散射。使用独立暗色背景，保留肤色层次。
	pane.transparent_bg = false
	pane.own_world_3d = true
	pane.handle_input_locally = false
	pane.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(pane)
	var world := WorldEnvironment.new()
	var air := Environment.new()
	_air = air
	air.background_mode = Environment.BG_COLOR
	air.background_color = Color("113235")
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color("c0d2e2")
	air.ambient_light_energy = .489
	air.tonemap_mode = Environment.TONE_MAPPER_AGX
	air.tonemap_agx_white=10.91
	air.tonemap_agx_contrast=1.48
	air.adjustment_enabled=true
	air.adjustment_saturation=.901
	world.environment = air
	pane.add_child(world)
	for pair in [[Vector3(-39.,-39.,0.),Color("ffe4bb"),2.1],[Vector3(-21.,148.,0.),Color("c7ede7"),1.65]]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = pair[0]
		sun.set_meta("origin",sun.rotation.y)
		lights.append(sun)
		sun.light_color = pair[1]
		sun.light_energy = pair[2] * (1.13 if pair[0].y<0. else .815)
		sun.light_specular = .88 if pair[0].y<0. else .54
		sun.shadow_enabled = pair[0].y<0.
		sun.directional_shadow_max_distance = 42. if is_artifact(key,definition) else 14.
		pane.add_child(sun)
	pedestal = MeshInstance3D.new()
	var plate := CylinderMesh.new()
	plate.height = .055
	plate.top_radius = .78
	plate.bottom_radius = .81
	plate.radial_segments = 64
	var finish := StandardMaterial3D.new()
	finish.albedo_color = Color("324440")
	finish.roughness = .84
	plate.material = finish
	pedestal.mesh = plate
	pedestal.position.y = -.033
	pane.add_child(pedestal)
	ring = MeshInstance3D.new()
	var trim := TorusMesh.new()
	trim.inner_radius = .71
	trim.outer_radius = .718
	var patina := StandardMaterial3D.new()
	patina.albedo_color = Color("987147")
	patina.metallic = .45
	patina.roughness = .72
	trim.material = patina
	ring.mesh = trim
	ring.position.y = -.005
	pane.add_child(ring)
	if is_artifact(key,definition):
		artifact = load(ARTIFACT).new()
		pane.add_child(artifact)
		artifact.setup(key,definition,shared_shapes)
		shot = artifact.shot
		finish.albedo_color = Color("24505b") if artifact.vessel else Color("344b43")
		finish.roughness = .36 if artifact.vessel else .84
		initial_yaw = .92 if artifact.vessel else .56
		pitch = .27
	else:
		company = Performer.new()
		pane.add_child(company)
		company.setup(key,definition,variant)
		actor = company.body
		clips = company.clips
		if actor:
			_motion_index[actor.key]=actor.available.duplicate()
		shot = company.shot
		if company.mount:
			initial_yaw = .79
			pitch = .16
	var factor:=float(shot[2])/.78
	pedestal.scale = Vector3(factor,1.,factor)
	ring.scale = Vector3(factor,1.,factor)
	eye = Camera3D.new()
	eye.fov = 31.
	pane.add_child(eye)
	eye.current = true
	_sync_graphics()
	Settings.settings_applied.connect(_sync_graphics)
	if clips:
		if action=="BasicStrike":action="Attack"
		play(action if action in clips else "Idle")
	turn(start_angle if start_angle>=0. else initial_yaw)

func _sync_graphics() -> void:
	if not is_inside_tree() or not is_instance_valid(pane):return
	var prefs := Profile.read(eye)
	# 图鉴使用独立小视口。跟随画质时沿用原来的 MSAA 4×，玩家指定后仅调整本视口。
	var aa:int = prefs.aa if prefs.aa != 0 else 4
	Profile.apply_aa(pane, aa, RenderingServer.get_current_rendering_method()=="forward_plus", true)
	_air.tonemap_exposure = 1.115*pow(2.,prefs.ev*.1)

func play(action: String) -> void:
	if company and action in clips:
		motion = action
		paused = false
		company.play(action)
		_frame()

func _base_shot() -> Vector2:
	var near_rider := company and company.mount and not company.display_mount
	var radius := 5. if near_rider else float(shot[0])
	var at := .99 if near_rider else float(shot[1])
	if company and (not company.mount or near_rider):
		if motion=="Idle" and actor:
			var frame:=preload("res://chronicle/front/portrait_lens.gd").framing(company.identity)
			var factor:=actor.avatar.scale.y
			radius=maxf(radius,frame.x*factor)
			at=maxf(at,frame.y*factor)
		if motion in ["Attack","Attack2","Cast","Fall"] or motion in Actor.ROUTINES:
			radius *= 1.16
		if motion in ["ZenCharge","AxeCharge","SpearRush","TigerCall","BloodFury","Cloudburst","ArrowRain"]:
			radius *= 1.08
		if motion=="Fall":
			at *= .73
	return Vector2(radius,at)

func _frame() -> void:
	if not eye:
		return
	var view:=_base_shot()
	if company and actor:
		# One composition for the entire clip. Long weapons clear the top
		# of the preview without making the lens follow every swing.
		var book:Dictionary=PoseFrame.RIDING if company.mount and company.display_mount else PoseFrame.FOOT
		if book.has(company.identity):
			view=book[company.identity].get(motion,view)
	var radius:=view.x
	var at:=view.y
	var focus := Vector3.UP*at
	if zoom<1. and company:
		focus.y += (1.-zoom)*at*.88
	radius *= zoom
	var incline:=maxf(pitch,asin(clampf((.067-focus.y)/radius,-1.,1.)))
	eye.position=focus+Vector3(-sin(yaw)*cos(incline),sin(incline),cos(yaw)*cos(incline))*radius
	eye.look_at(focus)
	for lamp in lights:
		lamp.rotation.y=float(lamp.get_meta("origin"))-yaw

func reset_view() -> void:
	zoom=1.
	pitch=.27 if artifact else (.16 if company.mount else .09)
	turn(initial_yaw)

func mounted(value:bool)->void:
	if company and company.mount and actor:
		company.show_mount(value)
		actor=company.body
		var factor:float=(shot[2] if value else .85)/.78
		pedestal.scale=Vector3(factor,1.,factor)
		ring.scale=Vector3(factor,1.,factor)
		zoom=1.
		_frame()

func portrait_view(key:String,flipped:bool)->void:
	# 章回回看只取实时人物胸像。用圆形窗收边，前景不接收鼠标。
	present(key,"Idle",.26 if not flipped else TAU-.26)
	if not actor:return
	if company.mount:
		company.show_mount(false)
		actor=company.body
	mouse_filter=MOUSE_FILTER_IGNORE
	pedestal.visible=false
	ring.visible=false
	var height:float=actor.avatar.scale.y
	var target:=Vector3.UP*(1.44*height)
	eye.position=target+Vector3(-sin(yaw)*2.32,.03,cos(yaw)*2.32)*height
	eye.look_at(target)
	if not _portrait_shader:
		_portrait_shader=Shader.new()
		_portrait_shader.code="""
shader_type canvas_item;
render_mode unshaded;
void fragment() {
	vec2 p = (UV - 0.5)*2.0;
	float r = length(p);
	vec3 subject = texture(TEXTURE,UV).rgb;
	float rim = smoothstep(0.942,0.952,r) * (1.0-smoothstep(0.958,0.966,r));
	float stroke = smoothstep(0.977,0.983,r) * (1.0-smoothstep(0.988,0.995,r));
	vec3 ink = subject * (1.0-0.23*smoothstep(0.67,0.93,r));
	ink = mix(ink,vec3(0.87,0.70,0.44),rim*0.77);
	float opacity = 1.0-smoothstep(0.954,0.966,r);
	COLOR = vec4(mix(ink,vec3(0.92,0.78,0.53),stroke),opacity + stroke*(0.50 + 0.21*p.y));
}
"""
	var cameo:=ShaderMaterial.new()
	cameo.shader=_portrait_shader
	material=cameo

func turn(angle: float) -> void:
	yaw = fposmod(angle,TAU)
	_frame()
	turned.emit(yaw)

func _gui_input(event: InputEvent) -> void:
	if DesktopHost.mac and event is InputEventMagnifyGesture:
		zoom=clampf(zoom/DesktopHost.magnification(event),.44,1.57)
		_frame()
		accept_event()
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		dragging = event.pressed
		accept_event()
	elif event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		if event.pressed:
			zoom=clampf(zoom*(.898 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1.114),.44,1.57)
			_frame()
		accept_event()
	elif event is InputEventMouseMotion and dragging:
		pitch=clampf(pitch+event.relative.y*.009,-.12,1.23)
		turn(yaw+event.relative.x*.016)
		accept_event()

func _process(dt: float) -> void:
	if not is_visible_in_tree():
		return
	var tick:=minf(dt,.08)
	if orbit and not dragging:
		turn(yaw+tick*.41)
	if not paused:
		if company:
			company.advance(tick)
		if artifact:
			artifact.advance(tick)
