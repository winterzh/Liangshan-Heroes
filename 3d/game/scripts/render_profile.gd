extends RefCounted
## Player choices persist independently of the preset. All scales are native
## unless explicitly changed through AA or a player's scene-height limit.
## Use physical window pixels. The expanded 1600×900 canvas is in UI points.
const PC_HEIGHTS:=[2160,1920,1800,1600,1440,1280,1200,1080,900,720]
const TAAU:=.8333333

static func clean_height(value:Variant)->int:
	return value if value is int and value in PC_HEIGHTS else 0

static func pc_scale(pixels:Vector2i,limit:int,aa:int)->float:
	var base:=TAAU if aa==7 else 1.
	if limit<=0 or pixels.y<=0:return base
	# A manual height is a ceiling on the actual 3D buffer, never a
	# second downsample multiplied by the TAAU preset. Avoid rounding
	# a nominal 1080-line buffer down to 1079 with float32 division.
	return minf(base,(limit+.0001)/pixels.y)

static func pc_pixels(pixels:Vector2i,limit:int,aa:int)->Vector2i:
	var scale:=pc_scale(pixels,limit,aa)
	return Vector2i(Vector2(pixels)*scale)

const DEFAULTS:={"aa":0,"ev":0,"glow":100,"dof":0,"relief":0,"fog":0,"water":0,"mobile_scale":0}
const MINIMUM:={"ev":-10}
const MAXIMUM:={"aa":8,"ev":10,"glow":200,"dof":2,"relief":2,"fog":2,"water":2,"mobile_scale":3}

## The renderer always receives a base grade in 0..2. Custom is a UI state,
## derived only from graphics overrides. Window size and the PC render ceiling
## belong to the display and survive switching or recalling any grade.
const CUSTOM:=3
const NAMES:=["低画质","中画质","高画质","自定义"]

static func preset(grade:int)->Dictionary:
	var values:=DEFAULTS.duplicate()
	if grade==0:values.glow=0
	return values

static func selected(grade:int,values:Dictionary)->int:
	return grade if values==preset(grade) else CUSTOM

static func automatic(key:String,grade:int)->bool:
	match key:
		"relief":return true
		"fog":return grade>=2
		"water","dof":return grade>0
	return false

static func clean(values:Dictionary)->Dictionary:
	var safe:=DEFAULTS.duplicate()
	for key in DEFAULTS:
		if values.get(key) is int:
			safe[key]=clampi(values[key],MINIMUM.get(key,0),MAXIMUM[key])
	return safe

static func read(eye:Camera3D)->Dictionary:
	if eye and eye.is_inside_tree():
		var settings:=eye.get_node_or_null("/root/Settings")
		if settings and settings.get("graphics") is Dictionary:
			return clean(settings.graphics)
	return DEFAULTS.duplicate()

static func resolve(mode:int,preset:bool)->bool:
	return preset if mode==0 else mode==1

static func apply_aa(viewport:Viewport,requested:int,forward:bool,full:bool,mobile_scale:=0)->int:
	var aa:=requested if requested!=0 else (1 if full else 2)
	if not forward and aa in [1,6,7]:aa=2
	var msaa:=Viewport.MSAA_DISABLED
	match aa:
		3:msaa=Viewport.MSAA_2X
		4:msaa=Viewport.MSAA_4X
		5:msaa=Viewport.MSAA_8X
	var temporal:=aa in [6,7]
	var scaling:=Viewport.SCALING_3D_MODE_FSR2 if temporal else Viewport.SCALING_3D_MODE_BILINEAR
	const Touch=preload("res://scripts/touch_shell.gd")
	var scale_3d:=TAAU if aa==7 else Touch.scene_scale(viewport,mobile_scale)
	if viewport is Window and not Touch.enabled() and viewport.is_inside_tree() and viewport==viewport.get_tree().root:
		var store:=viewport.get_node_or_null("Settings")
		if store:scale_3d=pc_scale(viewport.size,clean_height(store.get("pc_height")),aa)
	# FSR 2 already accumulates camera jitter. Never stack it with TAA.
	if aa!=1 and viewport.use_taa:viewport.use_taa=false
	if viewport.msaa_3d!=msaa:viewport.msaa_3d=msaa
	if viewport.scaling_3d_mode!=scaling:viewport.scaling_3d_mode=scaling
	if not is_equal_approx(viewport.scaling_3d_scale,scale_3d):viewport.scaling_3d_scale=scale_3d
	viewport.screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA if aa==2 else Viewport.SCREEN_SPACE_AA_DISABLED
	if aa==1 and not viewport.use_taa:viewport.use_taa=true
	return aa
