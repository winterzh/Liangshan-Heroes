extends Node3D
## Overloaded areas are still marked on the ground. The extra particles and
## local lights have separate budgets so a queue of fires cannot hide a ward.
const Circle=preload("res://chronicle/effects/circles.gdshader")
const Pennant=preload("res://chronicle/effects/vow.gdshader")
const Gust=preload("res://chronicle/effects/gust.gdshader")
const Pigment=preload("res://chronicle/effects/gust_ink.gdshader")
const Wildfire=preload("res://chronicle/effects/wildfire77.gdshader")
const Hearth=preload("res://chronicle/effects/arts/hearth.gd")
const MODES:={"WardFx":0,"BlackRainFx":1,"GroundFireFx":2,"ChronoFx":3,"PoisonCloudFx":3,"OrbitAxesFx":4}
# style 仍掌管跟随、寿命和视野。印纹只替换已有盘面的着色，与 circles.gdshader 同序。
enum Mark { DEFAULT, EYE, BATTERY, VENOM, SALVE, BASALT, ASH, NIGHT, GRIT, CHAIN, SONG, PIT, FROST, BARE }
const POSTS:={"hou_jian_r":Mark.EYE,"ling_zhen_r":Mark.BATTERY,"zhang_qing_cai_e":Mark.VENOM,"lu_junyi_w":Mark.SALVE}
const STORMS:={"meng_kang_r":Mark.BASALT,"yue_he_r":Mark.ASH,"li_yun_r":Mark.NIGHT,"jiao_ting_r":Mark.GRIT}
const BONDS:={"wu_yong_r":Mark.CHAIN,"zhang_heng_r":Mark.SONG,"zheng_tianshou_r":Mark.PIT,"sun_erniang_r":Mark.FROST}
const STORM_INK:={
	Mark.BASALT:Color("ff6427"),Mark.ASH:Color("ffac59"),
	Mark.NIGHT:Color("6197ab"),Mark.GRIT:Color("da9c58"),Mark.BARE:Color("beab97")
}
# 只给 OrbitAxesFx 的外缘选纹样。0 沿用李逵的铆钉环，编号与 circles.gdshader 一致。
const ORBIT_TRIMS:={
	"li_axes":0, "tang_long_r":1, "hao_siwen_r":2, "cai_fu_r":3, "yang_xiong_w":4,
	"deng_fei_q":5, "lu_junyi_q":6, "xie_bao_w":7, "peng_qi_w":8, "shan_tinggui_r":9,
	"meng_kang_q":10, "du_qian_w":11, "yu_baosi_w":12, "duan_jingzhu_r":13
}
var source
var owner_fx
var host
var style:=0
var mark:int=Mark.DEFAULT
var r:=.0
var start:=Vector2.ZERO
var disk:ShaderMaterial
var flag:MeshInstance3D
var flag_mat:ShaderMaterial
var illumination:OmniLight3D
var spray:GPUParticles3D
var spray_capacity:=0
var breeze:ShaderMaterial
var fire_slices:=0
var fire_row:Dictionary
var hazard:=false
var falling_star:=false
var hearth:Hearth
var col:Color
var name_fx:String
var active:=false
var lite:=false

func setup(art,fx,detail:bool,lamp:bool)->void:
	owner_fx=art
	host=art.host
	source=fx
	name_fx=fx.effect_name()
	style=MODES[name_fx]
	r=clampf(fx.rad/16.,.25,45.)
	start=fx.position
	col=fx.col
	lite=not detail
	# 只按具体节点的技能标识分流。同一帧不同施法者可能在同一点落阵。
	var signature:=str(fx.get_meta("_art_signature",""))
	match name_fx:
		"GroundFireFx":
			# 机关由房间时钟结算，仅借用原有地火的燃料、烟尘和相邻火场拼缝。
			hazard=fx.has_meta(&"hazard_fuel")
			if hazard:fire_row={"ability_id":str(fx.get_meta(&"hazard_fuel")),"t":fx.t,"foe":0}
			else:fire_row=Hearth.find_row(art,fx,signature)
			var id:=str(fire_row.get("ability_id",""))
			falling_star=id=="song_fire" or (id.is_empty() and signature=="song_fire")
			if Hearth.BOOK.has(id) and (hazard or art.company.handles(id)) and fx.rad>.0:
				hearth=Hearth.new()
				hearth.bind(fx,id)
				r=float(fx.rad)/16.
		"WardFx":
			if fx.center.x>=.0:start=fx.center
			if fx.banner_kind.is_empty():mark=POSTS.get(signature,Mark.DEFAULT)
		"BlackRainFx":
			if not signature.is_empty() and signature!="gong_blackrain":
				mark=STORMS.get(signature,Mark.BARE)
			col=STORM_INK.get(mark,Color("9fa6ff"))
		"ChronoFx":
			mark=BONDS.get(signature,Mark.DEFAULT)
	position=host.region.world(start)
	if style==0 and not fx.banner_kind.is_empty():
		flag=MeshInstance3D.new()
		flag.mesh=art.standard
		flag_mat=ShaderMaterial.new()
		flag_mat.shader=Pennant
		var blue:bool=fx.banner_kind=="loyalty"
		flag_mat.set_shader_parameter("loyal",blue)
		flag_mat.set_shader_parameter("dye",Color("265796") if blue else Color("e6b235"))
		flag.material_override=flag_mat
		flag.extra_cull_margin=.7
		flag.layers=5
		flag.position=host.region.world(fx.position)-position
		flag.rotation.y=.06
		add_child(flag)
	disk=ShaderMaterial.new()
	disk.shader=Hearth.Surface if hearth else Circle
	disk.render_priority=-3
	disk.set_shader_parameter("slopes",host.heights)
	disk.set_shader_parameter("extent",r)
	if hearth:
		hearth.prepare(disk)
		hearth.link(self)
	else:
		disk.set_shader_parameter("style",style)
		disk.set_shader_parameter("mark",mark)
		disk.set_shader_parameter("ink",col)
	if falling_star:disk.set_shader_parameter("starfall",true)
	if style==4:
		disk.set_shader_parameter("orbit_trim",ORBIT_TRIMS.get(signature,0))
	var ring:=MeshInstance3D.new()
	ring.layers=2
	ring.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	ring.material_override=disk
	ring.mesh=art.sheet
	ring.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.custom_aabb=AABB(Vector3(-r,-26.,-r),Vector3(2.*r,52.,2.*r))
	add_child(ring)
	if hearth and detail:hearth.fragments(self)
	# 专属桩、火雨与禁制已有实体和粒子，勿再挤占默认雨滴、升光的喷发名额。
	if detail and style<4 and mark==Mark.DEFAULT:_particles()
	if lamp and style in [1,2] and mark!=Mark.BARE:
		illumination=OmniLight3D.new()
		illumination.position.y=1.45
		illumination.omni_range=clampf(r*1.39,3.4,12.)
		illumination.light_color=Color("ff692e") if style==2 else Color("828af9")
		if mark!=Mark.DEFAULT:
			illumination.light_color=col
			illumination.omni_range=clampf(r*.78,2.4,9.5)
		illumination.shadow_enabled=false
		add_child(illumination)
	refresh()

static func warm_fire(room:SubViewport,art,focus:Vector3)->void:
	# Compile the real depth-reading particle pass in the private preview.
	# No simulation effect, light, battle RNG or slot in the live emitter pool.
	var fire=art.Area.new()
	fire.host=art.host
	fire.owner_fx=art
	fire.position=focus
	fire.start=Vector2(focus.x,focus.z)*16.
	fire.style=2
	fire.r=1.6
	room.add_child(fire)
	fire._particles()
	fire.breeze.set_shader_parameter("age",.49)
	Hearth.warm(room,art,focus)

func _fire_budget(paint:ShaderMaterial)->void:
	# Preserve the ground mark and emitter count in a crowd. Bound the cost
	# of sampling each volume, including after changing the live preset.
	var count:int=[5,8,12][host.quality]
	if DesktopHost.mobile:count=4
	if count!=fire_slices:
		fire_slices=count
		paint.set_shader_parameter("slices",count)

func _particles()->void:
	spray=GPUParticles3D.new()
	spray.layers=2
	spray.local_coords=true
	spray.lifetime=1.3
	spray.explosiveness=1.
	spray.randomness=.0
	spray.fixed_fps=60 if host.quality>0 else 30
	spray.use_fixed_seed=true
	spray.seed=19
	var k:=6. if style==1 else (2.7 if style==2 else .37)
	spray_capacity=clampi(int((18.+r*r*k)*(.63 if host.quality==0 else 1.)),18,292)
	if hearth:spray_capacity=maxi(14,roundi(spray_capacity*hearth.density))
	spray.amount=roundi(spray_capacity*Settings.decoration_density())
	spray.visibility_aabb=AABB(Vector3(-r-5.,-9.,-r-5.),Vector3(2.*r+10.,27.,2.*r+10.))
	spray.draw_order=GPUParticles3D.DRAW_ORDER_VIEW_DEPTH
	spray.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spray.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	var paint:=ShaderMaterial.new()
	if style==2:
		# One volume per particle. All fires share the settlement's 32³ flow.
		spray.draw_pass_1=BoxMesh.new()
		spray.interpolate=false
		paint.shader=Wildfire
		paint.set_shader_parameter("eddies",host.region.settlement.flow())
		_fire_budget(paint)
	else:
		spray.draw_pass_1=owner_fx.bead
		paint.shader=Pigment
		paint.set_shader_parameter("dust",col)
	paint.render_priority=1
	spray.material_override=paint
	breeze=ShaderMaterial.new()
	breeze.shader=Gust
	breeze.set_shader_parameter("slopes",host.heights)
	breeze.set_shader_parameter("origin",position)
	breeze.set_shader_parameter("extent",r*.98)
	breeze.set_shader_parameter("mode",style)
	if falling_star:breeze.set_shader_parameter("starfall",true)
	if hearth:hearth.prepare(breeze)
	breeze.set_shader_parameter("salt",fposmod(start.x*.756+start.y*.292,173.))
	spray.process_material=breeze
	add_child(spray)

# 判定圈不随骨架插值。敌人出雾时，真实位置与画面脚点都已可见才亮圈。
# 角色出画后模型可能停在上一帧，范围仍有部分在画面内，改查本帧插值点。
static func follower_visible(presenter,unit:SagaUnit)->bool:
	if not presenter.in_sight(unit):return false
	if unit.faction!=SagaUnit.FACTION_GUAN or not presenter.battle.fog:return true
	var model=presenter.stage.people.get(unit.entity_id)
	if is_instance_valid(model) and model.u==unit:
		if model.visible:
			var foot:Vector3=model.global_position
			return presenter.seen(Vector2(foot.x,foot.z)*16.)
		return presenter.seen(model.previous.lerp(model.newest,Engine.get_physics_interpolation_fraction()))
	if unit._form_t>0. and is_instance_valid(presenter.stage.beasts):
		var animal=presenter.stage.beasts.herd.get(unit.entity_id)
		if animal and animal.u==unit and animal.sight and animal.model.visible:
			var paw:Vector3=animal.model.global_position
			return presenter.seen(Vector2(paw.x,paw.z)*16.)
	return false

func refresh()->void:
	if hazard:fire_row.t=source.t
	if style==1 and source.has_meta(&"quiet_center"):disk.set_shader_parameter("quiet_center",source.get_meta(&"quiet_center"))
	if style==3 and source.has_meta(&"ice_cross"):disk.set_shader_parameter("ice_cross",source.get_meta(&"ice_cross"))
	if style==4 and source.has_meta(&"broadside"):disk.set_shader_parameter("broadside",source.get_meta(&"broadside"))
	if style==0 and source.has_meta(&"ward_serial") and start!=source.center:
		start=source.center
		position=host.region.world(start)
		if flag:flag.position=host.region.world(source.position)-position
	if style==2 and source.has_meta(&"moving_flame") and start!=source.position:
		start=source.position
		position=host.region.world(start)
	if style==4 or style==1:
		start=source.position
		position=host.region.world(start)
		if style==1 and source.has_meta(&"rain_axis"):
			var axis:Vector2=source.get_meta(&"rain_axis")
			var slope:Vector2=source.get_meta(&"rain_ratio")
			rotation.y=-axis.angle()
			scale=Vector3(slope.x,1.,slope.y)
		elif style==1 and not scale.is_equal_approx(Vector3.ONE):
			scale=Vector3.ONE
			rotation.y=0.
	var occupant:SagaUnit=null
	if style==4:
		# A withdrawn fighter can disappear one frame before its aura retires.
		# Validate the reference before assigning it to the typed occupant.
		if not is_instance_valid(source.target) or source.target.is_queued_for_deletion():
			active=false
			hide()
			return
		occupant=source.target
		start=occupant.position+source.get_meta(&"orbit_offset",Vector2.ZERO)
		position=host.region.world(start)
		if (source.has_meta("blades") or source.has_meta(&"saw")) and absf(r-source.rad/16.)>.006:
			r=source.rad/16.
			disk.set_shader_parameter("extent",r)
	elif style==1 and is_instance_valid(source.follow) and source.follow.hp>0.:occupant=source.follow
	if hearth:
		visible=hearth.in_view(self)
	else:
		visible=host.seen(start) and (follower_visible(host,occupant) if is_instance_valid(occupant) else style!=4) \
				and host.stage.eye.contains_effect(position,position,r,104.,12.5 if style==1 else 3.5)
	active=visible
	if hearth:hearth.update_rim(self)
	if not active:return
	var left:float=fire_row.t if hearth else source.t
	var age:float=maxf(.0,source.dur-left)
	var fade:=smoothstep(.0,.17,age)*(.29+.71*smoothstep(.0,.44,source.t))
	if mark!=Mark.DEFAULT:
		fade=(.74+.26*smoothstep(.0,.09,age))*(.41+.59*smoothstep(.0,.27,source.t))
	elif style==2:
		# At impact show the range immediately. Individual roots and patches
		# of soil ignite as the front reaches them, even without a spray slot.
		fade=(.71+.29*smoothstep(.0,.06,age))*(.29+.71*smoothstep(.0,.44,left))
		if hearth:hearth.refresh(self)
	disk.set_shader_parameter("age",age)
	disk.set_shader_parameter("fade",fade*float(source.get_meta(&"ring_opacity",1.)))
	if breeze:
		# These particles read their clock from the effect, not the emitter.
		# A live preference change must resize the custom GPU buffer too.
		var amount:=roundi(spray_capacity*Settings.decoration_density())
		if spray.amount!=amount:spray.amount=amount
		breeze.set_shader_parameter("age",age)
		breeze.set_shader_parameter("fade",fade)
		breeze.set_shader_parameter("origin",position)
		if style==2:
			_fire_budget(spray.material_override)
			breeze.set_shader_parameter("fire_wind",host.stage.wind)
	if illumination:
		illumination.light_energy=fade*_energy(age)
		if style==2:
			illumination.omni_range=clampf(r*1.39,3.4,12.)*lerpf(.41,1.,smoothstep(.0,.36,age))
			illumination.light_energy*=1.+.37*smoothstep(.0,.047,age)*(1.-smoothstep(.095,.38,age))
			if hearth:
				illumination.light_color=hearth.tint
				illumination.light_energy*=hearth.intensity
	if flag:
		flag_mat.set_shader_parameter("age",age)
		flag.scale.y=maxf(.012,smoothstep(.0,.23,age)*smoothstep(.0,.21,source.t))
	elif style==0 and mark==Mark.DEFAULT:
		owner_fx.crystals.put(position,Basis.from_scale(Vector3(.31,1.88,.31)),col,0.,.8)
		owner_fx.orbs.put(position+Vector3.UP*(2.+sin(age*4.)*.16),Basis.from_scale(Vector3.ONE*.58),col,2.,.71)

func _energy(age:float)->float:
	match mark:
		Mark.BASALT:return .91+.13*sin(age*7.16)+.08*cos(age*12.44)
		Mark.ASH:return .65+.14*cos(age*5.72)+.16*sin(age*9.32)
		Mark.NIGHT:return .16+.047*cos(age*3.17)
		Mark.GRIT:return .28+.09*sin(age*4.26)
	if style==2:return 1.9+.21*sin(age*13.)+.17*cos(age*23.)
	return .61+pow(maxf(.0,sin(age*2.4)),32.)*1.77
