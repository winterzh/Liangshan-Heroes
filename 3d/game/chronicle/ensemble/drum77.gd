extends RefCounted
## Officer drums. Rigid attachment and two contact poses are baked into
## selected Human_02 channels. No per-frame IK in a fight.
const LEAD:={"gao_qiu":Vector3(.309,1.094,.143),"tong_guan":Vector3(.219,1.067,.214)}
const HEIGHT:={"gao_qiu":Vector3(.339,1.221,.17842),"tong_guan":Vector3(.269,1.194,.25448)}
const PALM:=Vector3(.378,.861,.145)
const TARGET:={"gao_qiu":Vector3(.167,1.001,.333),"tong_guan":Vector3(.163,1.011,.348)}
const SIZE:={"gao_qiu":.767,"tong_guan":.704}

static func place(p,role:String,dip:float=.0) -> Transform3D:
	var q:Basis=p.turn(18.+dip*2.6,.0,-4.)*p.turn(.0,-59. if role=="gao_qiu" else -23.,.0)
	var mount:Transform3D=p.pose.Hips
	p.prop("Hilt",LEAD[role],mount*(TARGET[role]+Vector3(.0,-.004*dip,.003*dip)),mount.basis*q,SIZE[role])
	return p.pose.Hilt

static func strike(p,role:String,altitude:float,draw:float,accent:float=.0,tier:int=0) -> void:
	var shell:Transform3D=p.pose.Hilt
	var mark:Vector3=shell*HEIGHT[role]
	var base:Basis=shell.basis.orthonormalized()
	var normal:=base.y
	# Hold the contact point as the glove is simplified at distance.
	# Correct only near contact to avoid a wrist jump when marching.
	var lift:float=[.01822,.01796,.01682][tier] if role=="gao_qiu" else [.0207,.0213,.0206][tier]
	var grip:=mark+normal*(altitude+lift)+Vector3(.016+.077*draw,.0,-.005-.019*draw)
	var finger:=Vector3(-.769,.0,.642)
	finger=((finger-normal*normal.dot(finger)).normalized()-normal*.147).normalized()
	var up:=normal.rotated(finger,deg_to_rad(-16.-draw*18.))
	var rest:Vector3=PALM-p.bind["Hand.L"].origin
	var fixed:Basis=p.orient(rest,finger,Vector3.RIGHT,up)
	p.arm(1.,grip,1.5+draw*14.,(19. if role=="gao_qiu" else 113.)+2.*accent,.0,Vector3(1.,.67,.76),fixed,PALM)
	# Share pronation across the upper sleeve. The fingers, elbow and
	# wrist remain fixed while the inside pleat unrolls above the drum.
	var shoulder:Vector3=p.joint("UpperArm.L")
	var axis:Vector3=(p.joint("Forearm.L")-shoulder).normalized()
	var twist:=Basis(axis,deg_to_rad(50. if role=="gao_qiu" else 13.))
	p.post("UpperArm.L",twist*p.pose["UpperArm.L"].basis,shoulder)
	# Pull the inner cuff back along its existing elbow hinge.
	var loose:Transform3D=p.pose["Sleeve.L"]
	var tension:=1.-smoothstep(.022,.11,altitude)
	var tuck:=Basis(Vector3.RIGHT,deg_to_rad(16.*tension))
	p.post("Sleeve.L",tuck*loose.basis,p.joint("Sleeve.L")+Vector3(.006,.013,-.018)*tension)

static func overlay(base:Animation,upper:Animation) -> Animation:
	if not base or not upper or not is_equal_approx(base.length,upper.length):
		return base
	var result:=Animation.new()
	result.length=base.length
	result.step=base.step
	result.loop_mode=base.loop_mode
	for i in base.get_track_count():
		if upper.find_track(base.track_get_path(i),base.track_get_type(i))<0:
			base.copy_track(i,result)
	for i in upper.get_track_count():
		upper.copy_track(i,result)
	return result

static func apply(role:String,model:String,library:AnimationLibrary,imported:AnimationLibrary,book:AnimationLibrary) -> void:
	if not book or role not in LEAD:return
	var tier:="_field" if model.ends_with("_field") else ("_far" if model.ends_with("_far") else "")
	for clip:StringName in book.get_animation_list():
		var name:=String(clip)
		if not name.ends_with(tier) or (tier.is_empty() and (name.ends_with("_field") or name.ends_with("_far"))):continue
		var tag:=name.trim_suffix(tier) if not tier.is_empty() else name
		var base:Animation
		if library.has_animation(tag):base=library.get_animation(tag)
		elif imported.has_animation(tag):base=imported.get_animation(tag)
		elif tag=="Rest":
			base=load("res://animations/rest/"+role+".res") as Animation
		if not base:continue
		var fitted:=overlay(base,book.get_animation(name))
		# Rest belongs to Field. Cache the correction with the model's
		# library without registering a second competing playback channel.
		if tag=="Rest":
			library.set_meta(&"field_rest",fitted)
			continue
		if library.has_animation(tag):library.remove_animation(tag)
		library.add_animation(tag,fitted)
