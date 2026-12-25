extends RefCounted
## A small, independently animated pair of upper and lower lids. The actor
## supplies all time. The simulation's clock and random streams are untouched.

# Interval scale, lid speed scale. Clothing aliases share the same character
# rhythm but have independently fitted orbital geometry.
const RHYTHM:={
	"shi_en_recovery":Vector2(.913,1.126),
	"yan_shun":Vector2(1.04,.931),"shi_qian":Vector2(.846,1.12),"yue_he":Vector2(.956,1.09),
	"gongsun":Vector2(1.23,1.13), "linchong":Vector2(1.11,.97), "liutang":Vector2(.98,.94),
	"wu_yong":Vector2(1.09,1.06), "song_jiang":Vector2(1.02,1.07), "gao_qiu":Vector2(.94,1.11),
	"chao_gai":Vector2(1.08,1.09), "lu_junyi":Vector2(1.13,1.05), "wu_song":Vector2(.97,.94),
	"shi_wengong":Vector2(1.19,.91), "lu_zhishen":Vector2(.99,1.05), "hua_rong":Vector2(1.16,.91),
	"li_kui":Vector2(.92,.96), "yang_zhi":Vector2(1.06,.93), "dai_zong":Vector2(.91,.94),
	"hu_sanniang":Vector2(.95,.97), "hu_yanzhuo":Vector2(1.09,1.07),
	"guan_sheng":Vector2(1.21,1.10), "qin_ming":Vector2(1.03,.96), "jiang_menshen":Vector2(.96,1.09),
	# 身份决定平均间隔和动眼速度。同场人物各自错开首眨与偶发的双眨。
	"chai_jin":Vector2(1.17,1.08), "li_ying":Vector2(1.12,.98), "zhu_tong":Vector2(1.08,1.12),
	"dong_ping":Vector2(.95,.91), "zhang_qing":Vector2(1.19,.93), "xu_ning":Vector2(1.14,1.04),
	"suo_chao":Vector2(.89,.92), "shi_jin":Vector2(.97,.95), "mu_hong":Vector2(1.03,1.09),
	"lei_heng":Vector2(.94,1.01), "li_jun":Vector2(1.15,1.06), "ruan_brother":Vector2(1.07,1.02),
	"zhang_heng":Vector2(.97,1.04), "ruan_xiaowu":Vector2(1.04,.95), "zhang_shun":Vector2(1.11,.96),
	"ruan_xiaoqi":Vector2(.92,.90), "yang_xiong":Vector2(1.05,1.08), "shi_xiu":Vector2(1.12,.93),
	"xie_zhen":Vector2(1.16,.98), "xie_bao":Vector2(1.04,.92), "yan_qing":Vector2(1.09,.9)
}
const OUTFITS:={
	"bound_shi_qian":"shi_qian","zhu_wounded_shi_qian":"shi_qian","shi_qian_lantern":"shi_qian",
	"yue_he_officer":"yue_he",
	"chai_jin_officer":"chai_jin", "hn_ruan_xiaoer":"ruan_brother",
	"hn_ruan_xiaowu":"ruan_xiaowu", "hn_ruan_xiaoqi":"ruan_xiaoqi",
	"song_jiang_bound":"song_jiang", "song_jiang_rescued":"song_jiang",
	"gao_qiu_captured":"gao_qiu", "hn_wu_yong":"wu_yong", "hn_gongsun_sheng":"gongsun",
	"wu_song_mengzhou":"wu_song", "hn_chao_gai":"chao_gai", "daming_bound_lu_junyi":"lu_junyi",
	"daming_rescued_lu_junyi":"lu_junyi", "lin_chong_bound":"linchong",
	"lin_chong_prisoner":"linchong", "li_kui_jiangzhou":"li_kui", "hn_liu_tang":"liutang",
	"dai_zong_bound":"dai_zong", "dai_zong_rescued":"dai_zong",
	"jiang_menshen_fists":"jiang_menshen", "ruan_xiaoer":"ruan_brother",
	"bound_qin_ming":"qin_ming", "zhu_wounded_qin_ming":"qin_ming",
	"bound_shi_xiu":"shi_xiu", "zhu_wounded_shi_xiu":"shi_xiu"
}
const ACTIVE:=["Idle","Rest","Walk","Run"]
const FRINGES:=["wu_song_mengzhou","jiang_menshen_fists","shi_en_recovery"]
static func has_fringe(id:String)->bool:
	return id in FRINGES or id in SITTINGS.FACE
const FOLDER:="res://models/eyelids/"
# 人物志的呼吸、注视与瞬目叠加。普通战场的简化模型不提交眼睑和睫毛。
const SITTINGS=preload("res://chronicle/ensemble/sittings91.gd")
const MANNER:={
	"song_jiang":.264,"wu_yong":.238,"gongsun":.209,"linchong":.137,"li_kui":.186,
	"wu_song":.162,"lu_zhishen":.186,"hua_rong":.21,"liutang":.227,"chao_gai":.183,
	"ruan_xiaoer":.159,"ruan_xiaowu":.247,"ruan_xiaoqi":.141,"lu_junyi":.121,"gao_qiu":.249,
	"qin_ming":.134,"guan_sheng":.287,"hu_yanzhuo":.225,"dai_zong":.131,"hu_sanniang":.256,
	"shi_jin":.139,"zhang_shun":.114,"yan_qing":.173,"chai_jin":.211,"yang_zhi":.23}
var repose:=.0
var phase91:=.0

var windows:Array[Vector4]=[]
var cycle:=.0
var time:=.0
var amount:=.0
var model:MeshInstance3D
var anchor:BoneAttachment3D
var lashes:MeshInstance3D
var grooming:MeshInstance3D
var _hair:=-1
var _skin:MeshInstance3D
var _surface:=-1
var _geometry:ArrayMesh
var _field:=false
var _from:=.0
var _action:=""
var _glances:Array[Vector3]=[]
var _look_mm:=.0
var _return_mm:=.0

static func supports(key:String) -> bool:
	if key.ends_with("_field") or key.ends_with("_far"):return false
	var id:=key.get_file()
	return id in RHYTHM or id in OUTFITS

static func _noise(seed_value:String, i:int) -> float:
	# Decorrelate adjacent digits in the name hash, without touching rand*.
	var n:=(seed_value+":"+str(i)).hash()&0xffffffff
	n=((n^(n>>16))*0x45d9f3b)&0xffffffff
	n=((n^(n>>16))*0x45d9f3b)&0xffffffff
	return float((n^(n>>16))&65535)/65536.

func _pulse(at:float, scale:float, hold:float) -> void:
	var shut:=at+.077*scale
	var rise:=shut+hold
	windows.append(Vector4(at,shut,rise,rise+.136*scale))

func _schedule(id:String, slot:String) -> void:
	var identity:String=OUTFITS.get(id,id)
	var r:Vector2=RHYTHM[identity]
	var seed_value:=identity+"|"+slot
	var first:=1.51+1.78*_noise(seed_value,0)
	var at:=first
	var pair:=2+int(_noise(seed_value,1)*5.)
	for i in 8:
		var speed:=r.y*(.94+.14*_noise(seed_value,3+i*3))
		_pulse(at,speed,.023+.017*_noise(seed_value,4+i*3))
		# Brief fixations at rest. The first two are offset between actors.
		# Leave both sides of the loop quiet, including at double blinks.
		var onset:=at*(.29+.096*_noise(seed_value,41)) if i==0 else at-1.713+.492*_noise(seed_value,50+i)
		var span:=minf(.621+.37*_noise(seed_value,64+i),at-onset-.18)
		var sign_x:=-1. if _noise(seed_value,81+i)<.5 else 1.
		if span>.44 and (i==0 or _noise(seed_value,93+i)>.31):
			_glances.append(Vector3(onset,span,sign_x*(.628+.502*_noise(seed_value,110+i))))
		if pair==i:_pulse(at+.357*speed,speed*.86,.019)
		at+=(2.84+2.15*_noise(seed_value,5+i*3))*r.x
	cycle=maxf(at-first,windows[-1].w+.96)

func setup(actor:Node3D, rig:Skeleton3D, key:String, field:bool) -> bool:
	var id:=key.get_file()
	var file:=FOLDER+id+".res"
	if not rig or rig.find_bone("Head")<0 or not ResourceLoader.exists(file):return false
	_geometry=load(file) as ArrayMesh
	if not _geometry or _geometry.get_blend_shape_count()<1:return false
	_field=field
	var actor_name:=SITTINGS.owner(id)
	if not field and SITTINGS.FACE.has(actor_name):
		repose=MANNER.get(actor_name,.13+.093*_noise(actor_name,192))
		phase91=_noise(actor_name,193)*TAU
	for item:MeshInstance3D in rig.get_parent().find_children("*","MeshInstance3D",true,false):
		if not item.mesh or not item.skin:continue
		for i in item.mesh.get_surface_count():
			var mat:=item.mesh.surface_get_material(i)
			if mat and mat.resource_name=="Complexion":
				_skin=item
				_surface=i
				break
		if _skin:break
	if not _skin:return false
	var slot:=String(actor.get_parent().name) if field and actor.get_parent() else ""
	_schedule(id,slot)
	# Keep props outside the imported avatar so dress-up, skin audits and the
	# original ArrayMesh's bind table are unmodified. The external attachment
	# follows the final posed Head including mounts and preview overrides.
	anchor=BoneAttachment3D.new()
	anchor.name="LidSocket"
	actor.add_child(anchor)
	anchor.external_skeleton=anchor.get_path_to(rig)
	anchor.use_external_skeleton=true
	anchor.bone_name=&"Head"
	model=MeshInstance3D.new()
	model.name="Eyelids"
	model.visible=false
	model.skeleton=NodePath("")
	model.mesh=_geometry
	model.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	anchor.add_child(model)
	if not field and has_fringe(id):
		var path:=FOLDER+"lashes/"+id+".res"
		if ResourceLoader.exists(path):fit_lashes(load(path) as ArrayMesh)
	if not field and id in SITTINGS.FACE:
		var locks:="res://models/comb91/"+id+".res"
		if ResourceLoader.exists(locks):fit_groom(load(locks) as ArrayMesh)
	return true

func fit_groom(mesh:ArrayMesh) -> bool:
	if not mesh or _field:return false
	if _hair<0:
		for i in _skin.mesh.get_surface_count():
			if _skin.mesh.surface_get_material(i).resource_name=="Hair and whiskers":
				_hair=i
				break
	if _hair<0:return false
	if not grooming:
		grooming=MeshInstance3D.new()
		grooming.name="Comb"
		# 下巴、长髯和鬓角的权重逐段来自原须发。举头或颔首时，
		# 末梢留给 Beard、Chest 等原有骨位，不刚性跟着额头转。
		grooming.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		anchor.get_parent().add_child(grooming)
		grooming.skeleton=grooming.get_path_to(_skin.get_node(_skin.skeleton))
		grooming.skin=_skin.skin
	grooming.mesh=mesh
	refit91()
	return true

func refit91()->void:
	# 展台首次着装时眼睛已有细微开合，未必会回到完全睁开的状态。
	if model:model.material_override=_skin.get_active_material(_surface)
	if lashes:lashes.material_override=_skin.get_active_material(_hair)
	if not grooming:return
	# 外置部件不参与换装遍历。复合原模型到 Actor 的局部变换链，
	# 在展台、骑乘和披枷等身高倍率下仍与原蒙皮相合。
	var parent:Node3D=_skin
	var relative:=Transform3D.IDENTITY
	while parent and parent!=grooming.get_parent():
		relative=parent.transform*relative
		parent=parent.get_parent() as Node3D
	grooming.transform=relative
	grooming.material_override=_skin.get_active_material(_hair)
	grooming.layers=_skin.layers

func fit_lashes(mesh:ArrayMesh) -> bool:
	if _field or not mesh or mesh.get_blend_shape_count()!=_geometry.get_blend_shape_count():return false
	for i in _skin.mesh.get_surface_count():
		if _skin.mesh.surface_get_material(i).resource_name=="Hair and whiskers":
			_hair=i
			break
	if _hair<0:return false
	if not lashes:
		lashes=MeshInstance3D.new()
		lashes.name="Lashes"
		lashes.skeleton=NodePath("")
		lashes.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		anchor.add_child(lashes)
	lashes.mesh=mesh
	lashes.material_override=_skin.get_active_material(_hair)
	lashes.layers=_skin.layers
	return true

func openness_at(seconds:float) -> float:
	var at:=fposmod(seconds,cycle)
	for span:Vector4 in windows:
		if at<span.x:return 1.
		if at<span.y:return 1.-smoothstep(span.x,span.y,at)
		if at<=span.z:return .0
		if at<span.w:return smoothstep(span.z,span.w,at)
	return 1.

func apply(value:float) -> void:
	var level:=clampf(value,.0,1.)
	# The gallery applies character wardrobe overrides after actor setup.
	# Once the hair shader is present, open eyes need no per-frame updates.
	if lashes and not lashes.material_override is ShaderMaterial:
		lashes.material_override=_skin.get_active_material(_hair)
	if grooming and not grooming.material_override is ShaderMaterial:
		grooming.material_override=_skin.get_active_material(_hair)
	if level<.002:
		if amount>.0:
			model.hide()
			if lashes:
				for i in _geometry.get_blend_shape_count():lashes.set_blend_shape_value(i,.0)
		amount=.0
		return
	var changed:=not is_equal_approx(amount,level)
	if amount==.0:
		# Portrait and field wardrobe overrides run after Actor.setup.
		model.material_override=_skin.get_active_material(_surface)
	if changed:
		var count:=_geometry.get_blend_shape_count()
		var step:=level*count
		for i in count:
			var weight:=maxf(.0,1.-absf(step-float(i+1)))
			model.set_blend_shape_value(i,weight)
			if lashes:lashes.set_blend_shape_value(i,weight)
	amount=level
	model.layers=_skin.layers
	model.transparency=_skin.transparency
	model.visible=_skin.is_visible_in_tree()

func look_at_time(seconds:float) -> float:
	var at:=fposmod(seconds,cycle)
	for g:Vector3 in _glances:
		var t:=at-g.x
		if t<.0:return .0
		if t<g.y:
			var fixation:=smoothstep(.0,.114,t)*(1.-smoothstep(g.y-.159,g.y,t))
			var settle:=1.-.074*smoothstep(.123,.231,t)
			return g.z*fixation*settle
	return .0

func _set_gaze(mm:float)->void:
	if absf(_look_mm-mm)<.0001:return
	_look_mm=mm
	_skin.set_instance_shader_parameter(&"glance81_mm",mm)

func change(clip:String, instant:bool) -> void:
	if instant or not _field or _action=="Fall":
		time=.0
		apply(.0)
		_set_gaze(.0)
	_return_mm=_look_mm
	_from=amount
	_action=clip

func relaxed91(clip:String,seconds:float)->float:
	if repose==.0 or clip not in ["Idle","Rest"]:return .0
	# Make both harmonics periodic at the scheduling seam.
	var turn:=TAU*seconds/cycle
	return repose+.021*sin(7.*turn+phase91)+.012*cos(13.*turn+phase91)+.038*absf(look_at_time(seconds))

func _sample(clip:String, cursor:float, length:float) -> void:
	if clip in ["Idle","Rest"]:
		_set_gaze(look_at_time(time))
	elif _look_mm!=.0:
		_set_gaze(_return_mm*(1.-smoothstep(.0,.084,cursor)))
	if clip=="Fall":
		# Settle once, then stay shut. Respect frame stepping in the gallery.
		var end:=minf(.67,length*.94)
		apply(maxf(_from,smoothstep(end-.133,end,cursor)))
	elif clip in ACTIVE:
		var open:=openness_at(time)
		apply(1.-open*(1.-relaxed91(clip,time)))
	elif amount>.0:
		# Keep the gaze clear through a strike, cast or reaction.
		apply(_from*(1.-smoothstep(.0,.057,cursor)))

func seek(clip:String, cursor:float, length:float) -> void:
	time=cursor
	_return_mm=.0
	_action=clip
	_from=.0
	_sample(clip,cursor,length)

func advance(clip:String, cursor:float, length:float, dt:float) -> void:
	time=fposmod(time+dt,cycle)
	_sample(clip,cursor,length)
