extends "res://chronicle/stage.gd"
## 闯关有自己的场景布置和关卡进度，战场、角色、施法和三维特效与战役共用。
const Board=preload("res://chronicle/trials/level.gd")

var giant:SagaUnit
var field_sun:DirectionalLight3D
var expedition
var aim_sample:Dictionary={}
var stagger:=preload("res://chronicle/trials/broken_order.gd").new()
var _outlined:={}
var _hero_lamps:={}
var _rim:DirectionalLight3D
var _face:DirectionalLight3D
var _colors:MeshInstance3D
var _raised:=.0
var wading:=false
const LEADER_LIGHT:=1<<17

func _signal(run,dt:float)->void:
	var flag=run.army.formation
	var present:bool=flag.salvo and flag.caller and is_instance_valid(flag.caller.unit) and flag.caller.unit.hp>0.
	if present and not _colors:
		_colors=MeshInstance3D.new()
		_colors.mesh=cues.rituals.standard
		var silk:=ShaderMaterial.new()
		silk.shader=preload("res://chronicle/effects/vow.gdshader")
		silk.set_shader_parameter("hostile",true)
		silk.set_shader_parameter("dye",Color("d43117"))
		_colors.material_override=silk
		_colors.extra_cull_margin=.9
		_colors.layers=5
		add_child(_colors)
	if not is_instance_valid(_colors):return
	_raised=move_toward(_raised,1. if present else .0,dt*4.3)
	_colors.visible=_raised>0.
	if not _colors.visible:return
	if present:
		var actor:Figure=people.get(flag.caller.unit.entity_id)
		var p:Vector3=actor.position if actor else region.world(flag.caller.unit.position)
		_colors.position=p+Vector3(.615,.0,-.742)
	_colors.material_override.set_shader_parameter("age",clock)
	_colors.rotation=Vector3(.0,.14,-1.24*(1.-_raised))
	_colors.scale=Vector3.ONE*(.054+1.066*smoothstep(.0,.87,_raised))

func _hero_light(actor:Figure,id:int)->void:
	# 只照衣甲。换装和切换细节时重新绑定，地表与人群不跟着镜头变亮。
	if not is_instance_valid(_rim):
		_rim=DirectionalLight3D.new()
		_rim.light_cull_mask=LEADER_LIGHT
		_rim.light_color=Color("ffedc5")
		_rim.light_energy=2.18
		_face=DirectionalLight3D.new()
		_face.light_cull_mask=LEADER_LIGHT
		_face.light_color=Color("dfedff")
		_face.light_energy=1.59
		add_child(_rim)
		add_child(_face)
	_rim.rotation=Vector3(deg_to_rad(-18.),deg_to_rad(eye.yaw+144.),0.)
	_face.rotation=Vector3(deg_to_rad(-41.),deg_to_rad(eye.yaw-18.),0.)
	if _hero_lamps.get(id)==actor.body:return
	_hero_lamps[id]=actor.body
	for part:MeshInstance3D in actor.body.avatar.find_children("*","MeshInstance3D",true,false):
		part.layers|=LEADER_LIGHT
		part.lod_bias=2.12

func _in_fire(run,p:Vector2)->bool:
	for trap in run.room.traps:
		if trap.type==run.room.FIRE and trap.flame.visible and trap.area.contains(p):return true
	if run.boss:
		for fire in run.boss._fires:
			if fire[0].contains(p):return true
	return false

func _allies(run)->void:
	if not run:return
	for hero in run.heroes:
		var u=hero.unit
		if not is_instance_valid(u):continue
		var actor:Figure=people.get(u.entity_id)
		if not actor or not actor.body:continue
		_hero_light(actor,u.entity_id)
		var lit:=_in_fire(run,hero.p)
		var row:Dictionary=_outlined.get(u.entity_id,{})
		if row and row.body==actor.body:
			if row.foot!=actor.global_position:
				row.foot=actor.global_position
				row.hidden.set_shader_parameter("sole",row.foot)
			if row.lit!=lit:
				row.lit=lit
				row.mat.set_shader_parameter("through_fire",lit)
			continue
		# 持续绑定遮挡轮廓。成群骑兵与高处货垛也可能完全挡住主将。
		if actor.response and not actor.response._meshes.is_empty():continue
		var mat:=ShaderMaterial.new()
		mat.shader=preload("res://chronicle/trials/hero_front.gdshader")
		mat.render_priority=13
		var hidden:=ShaderMaterial.new()
		hidden.shader=preload("res://chronicle/trials/behind.gdshader")
		hidden.render_priority=14
		hidden.set_shader_parameter("mounted",u.is_cavalry)
		hidden.set_shader_parameter("sole",actor.global_position)
		mat.next_pass=hidden
		mat.set_shader_parameter("through_fire",lit)
		_outlined[u.entity_id]={"body":actor.body,"mat":mat,"lit":lit,"hidden":hidden,"foot":actor.global_position}
		for part in actor.body.avatar.find_children("*","MeshInstance3D",true,false):
			if not part.material_overlay:part.material_overlay=mat

var _fill:DirectionalLight3D
var _costume:Node
const GIANT_LIGHT:=1<<18

func _gilt(model:Figure)->void:
	# 只在外传终战为童贯的原幞头加鎏金冠。原人物换档、倒地时跟随所属骨架一并回收。
	var rig:=model.body.rig
	if not is_instance_valid(rig):return
	var head:=rig.find_bone(&"Head")
	if head<0:return
	var clip:=BoneAttachment3D.new()
	clip.name="Crest"
	rig.add_child(clip)
	clip.bone_name=&"Head"
	var jewel:Node3D=preload("res://models/edict126.glb").instantiate()
	clip.add_child(jewel)
	jewel.transform=rig.get_bone_global_rest(head).affine_inverse()
	var gilt:=ShaderMaterial.new()
	gilt.shader=preload("res://chronicle/trials/edict.gdshader")
	gilt.set_shader_parameter("grain",preload("res://materials/hill_grain.png"))
	for piece:MeshInstance3D in jewel.find_children("*","MeshInstance3D",true,false):
		piece.layers=5
		piece.material_override=gilt

func _illuminate(model:Figure)->void:
	if not is_instance_valid(_fill):
		_fill=DirectionalLight3D.new()
		_fill.light_cull_mask=GIANT_LIGHT
		_fill.light_energy=1.07
		_fill.light_color=Color("ffe3c2")
		add_child(_fill)
	_fill.rotation=Vector3(deg_to_rad(-25.),deg_to_rad(eye.yaw-21.),0.)
	if model.body and model.body!=_costume:
		_costume=model.body
		if model.u.key=="tong_guan":_gilt(model)
		for part:GeometryInstance3D in model.find_children("*","GeometryInstance3D",true,false):
			part.layers|=GIANT_LIGHT
			if part is MeshInstance3D:part.lod_bias=8.

func dimensions(u:SagaUnit)->Vector2:
	var dims:=super.dimensions(u)
	if u==giant:
		if u.key=="tong_guan":dims.y+=.087
		dims*=float(u.get_meta(&"trial_giant",1.))
	return dims

func _init()->void:
	staged=true

var bell_art
var silk_art
var storm_art
var kinetic_art
var generals_art
var star_art

func _manifestations()->void:
	if DisplayServer.get_name()=="headless":return
	bell_art=preload("res://chronicle/trials/artifacts/bell126.gd").new()
	silk_art=preload("res://chronicle/trials/artifacts/wine126.gd").new()
	storm_art=preload("res://chronicle/trials/artifacts/storm126.gd").new()
	generals_art=preload("res://chronicle/trials/artifacts/general126.gd").new()
	kinetic_art=preload("res://chronicle/trials/artifacts/kinetic126.gd").new()
	star_art=preload("res://chronicle/trials/stars/etchings.gd").new()
	for art in [bell_art,silk_art,storm_art,kinetic_art,generals_art,star_art]:
		add_child(art)
		art.bind(self)

func manifest(kind:String,point:Vector2,data:Dictionary)->void:
	if released:return
	match kind:
		"bell","thunderpin","valley":
			if bell_art:bell_art.manifest(kind,point,data)
		"bolt","dragon","quake":
			if storm_art:storm_art.manifest(kind,point,data)
		"wine","silkmark","jar":
			if silk_art:silk_art.manifest(kind,point,data)
		_:
			if kinetic_art:kinetic_art.manifest(kind,point,data)

func mount(room,seed_value:int)->void:
	quality=Settings.quality
	var board:=Board.new()
	if room!=null:board.blocks.assign(room.blocks)
	battle=SagaBattle.new()
	battle.level=board
	battle.options={"id":board.id(),"seed":seed_value}
	battle.release_model.connect(_on_death)
	stampede.bind(self)
	add_child(battle)
	pass_intro()
	# 按键由闯关暂停层和卡片统一路由，保留正常战斗指令与物理时钟。
	battle.hud.hide()
	battle.hud.process_mode=Node.PROCESS_MODE_DISABLED
	battle.overlay.hide()
	battle.set_process_input(false)
	battle.set_process_unhandled_input(false)
	battle.set_process_unhandled_key_input(false)
	battle.camera.set_process_input(false)
	battle.camera.set_process_unhandled_input(false)
	battle.set_process(false)
	region=Region.new()
	add_child(region)
	region.settlement=Region.Settlements.new()
	region.add_child(region.settlement)
	region.settlement.sightlines=region.sightlines
	var land:=Region.Land.new()
	region.field=land
	land.w=battle.map.w
	land.h=battle.map.h
	land.grid=battle.map.grid
	land.level=board.id()
	land.size=Vector2i(land.w*2+1,land.h*2+1)
	land.extent=Vector2(land.size-Vector2i.ONE)
	region.extent=land.extent
	land.heights.resize(land.size.x*land.size.y)
	land.coast.resize(land.size.x*land.size.y)
	land.coast.fill(40.)
	eye=Eye.new()
	add_child(eye)
	eye.setup(self,{})
	eye.set_process_input(false)
	eye.set_process_unhandled_input(false)
	beasts=Mounted.new()
	add_child(beasts)
	beasts.setup(self)
	props=Cargo.new()
	add_child(props)
	cues=Cues.new()
	add_child(cues)
	await cues.setup(self)
	_manifestations()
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
	marks.protect_party=true
	marks.stage=self
	marks.b=battle
	marks.eye=eye
	layer.add_child(marks)
	# 选中脚圈沿用战役的地表网格。压在危险区的描边上，仍由人物、兵器和木垛遮挡。
	insignia=Insignia.new()
	add_child(insignia)
	insignia.setup(self)
	insignia.multimesh.mesh.surface_get_material(0).render_priority=13
	ready_for_orders=true

func ford(ground)->void:
	var feet:=preload("res://chronicle/trials/ford_steps.gd").new()
	feet.prepare(self,ground)
	wet_steps=feet
	wading=true

func _tick(dt:float)->void:
	clock+=dt
	stampede.tick(dt)
	place_army(dt)
	if bell_art:bell_art.tick(dt)
	if silk_art:silk_art.tick(dt)
	if storm_art:storm_art.tick(dt)
	if kinetic_art:kinetic_art.tick(dt)
	if generals_art:generals_art.tick(dt)
	if star_art:star_art.tick(dt)
	cues.tick(dt)
	marks.queue_redraw()

# 备战只动镜头，不运行战斗、角色动画或特效时钟。镜头外的步骑和影子也要随新视锥重新提交。
func place_army(dt:float)->void:
	stagger.restore()
	if wading:
		wet_steps.begin(self,dt)
		beasts.footfalls=wet_steps if wet_steps.active else null
	if generals_art:generals_art.prime_motion()
	_place_people(dt)
	if expedition:
		_allies(expedition)
		_signal(expedition,dt)
	if is_instance_valid(giant) and giant.hp>0. and people.has(giant.entity_id):
		var model:Figure=people[giant.entity_id]
		var dent:float=model.response.contraction() if model.response else .0
		model.scale=Vector3(1.+.5*dent,1.-dent,1.+.5*dent)*float(giant.get_meta(&"trial_giant",1.))
		model.position.y=float(giant.get_meta(&"giant_lift",0.))
		_illuminate(model)
		if expedition:stagger.apply(model,expedition.boss,cues)
	beasts.sync(dt)
	insignia.sync()

# 只决定首次出现时的姿态。已经有冲锋、追击或行军动作时，Figure 使用其真实方向。
func deployment_direction(u:SagaUnit)->Vector2:
	if not expedition or not is_instance_valid(expedition.leader.unit):return Vector2.ZERO
	if u.faction==SagaUnit.FACTION_GUAN:
		var to_party:=u.position.direction_to(expedition.leader.unit.position)
		return to_party.rotated(.095*(fposmod(u.entity_id*.618034,1.)-.5))
	if not u.is_hero or expedition._step>1:return Vector2.ZERO
	var line:=Vector2.ZERO
	for row in expedition.enemies:
		if is_instance_valid(row.unit) and row.unit.hp>0.:
			line+=u.position.direction_to(row.unit.position)
	return line.normalized() if not line.is_zero_approx() else Vector2.RIGHT
