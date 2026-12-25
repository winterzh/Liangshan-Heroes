extends Node3D
## Pure view of one persistent building, vessel or resource. The battle owns its life.
const DeckWatch=preload("res://chronicle/terrain/deck_watch.gd")
const Garrison=preload("res://chronicle/terrain/garrison.gd")
const Draft=preload("res://chronicle/terrain/defense_plan.gd")
const SolidBuilding=preload("res://chronicle/terrain/solid_building.gd")
const Crown=preload("res://scripts/crown77.gd")
const GateMotion=preload("res://chronicle/terrain/gate_motion.gd")
const Region=preload("res://chronicle/terrain/region.gd")
const Ink=preload("res://ui/ink.gd")
const SignalFire=preload("res://chronicle/terrain/signal_fire.gd")
const RIGGING:={
	"Craft":Vector3(.0,2.895,.318),"Escort":Vector3(0,2.59,-1.96),
	"ImperialBoat":Vector3(.0,2.54,-2.05),"Skiff":Vector3(.0,2.035,-1.04)
}
const Appearance=preload("res://chronicle/scenarios/appearance.gd")
const ScenarioJoinery=preload("res://chronicle/terrain/scenario_joinery.gd")
const GOLD:=Color("efdaab")
const SHIP_CLASS:={
	"guan_zhanchuan":"ImperialBoat","gao_flagship":"ImperialBoat","imperial_warship":"ImperialBoat","official_vanguard":"ImperialBoat",
	"ruan_xiaoer_boat":"Escort","ruan_xiaowu_boat":"Escort","liu_tang_fireboat":"Skiff"
}
var chart:Region
var unit:SagaUnit
var key:=""
var beached:=false
var _boat_stand:MeshInstance3D
const KEEL_CLEARANCE:=.462
var kind:=""
var house:MeshInstance3D
var carvings:Array[MeshInstance3D]=[]
var solid:SolidBuilding
var title:Label3D
var labels:Array[Label3D]=[]
var kit:MeshInstance3D
var plinth:MeshInstance3D
var pad:MeshInstance3D
var pad_rise:=.0
var scaffold:MeshInstance3D
var lamp:OmniLight3D
var second_lamp:OmniLight3D
var activity:MeshInstance3D
var drive:MeshInstance3D
var at_rest:=Basis.IDENTITY
var turn_angle:=.0
var pennant:MeshInstance3D
var doors:Array[MeshInstance3D]=[]
var tallies:Array[MeshInstance3D]=[]
var watch:Garrison
var crew:DeckWatch
var occupied:=-1
var scars:Array[MeshInstance3D]=[]
var scar:MeshInstance3D:
	get:return scars[0] if not scars.is_empty() else null
var portal:GateMotion
var _leaf_rest:=.0
var fire:SignalFire
var vessel:=false
var natural:=false
var trunk:Mesh
var detailed_trunk:Mesh
var tree_close:=false
var scale_hint:=1.
var heading:=.0
var phase:=.0
var gate_angle:=.0
var delta_ship:=.0
var dimensions:=Vector2.ONE
var speed:=.0
var heat:=.0
var embers:=.0
var soot:=.0
var sinking:=.0
var dying:=-1.
var fire_skiff:=false
var _glide:=Vector2.ZERO
var _keel:=Vector2.ZERO
var _drift_yaw:=.0
var lift:=.0
var build_step:=-1
var reserved_plot:=false
var barriers:Array[MeshInstance3D]=[]
var origins:Array[Transform3D]=[]
var previous:=Vector2.ZERO
var stampede
var current:=Vector2.ZERO
var last_physics:=-1
var quality:=-1
var blocked:=false
var crop:=.0
var previous_crop:=-1.
var last_gather:=-9.

func _part(which:String,parent:Node3D,p:=Vector3.ZERO,k:=Vector3.ONE,yaw:=.0,mat:Material=null) -> MeshInstance3D:
	var node:=MeshInstance3D.new()
	node.mesh=chart.settlement._shape(which)
	node.name=which
	node.position=p
	node.rotation.y=yaw
	node.scale=k
	node.material_override=mat if mat else chart.wood
	parent.add_child(node)
	# 扇叶、轮毂、船索均挂在各自运动部件的局部原点。施工架随后会独立释放。
	var trims:Array[MeshInstance3D]=[]
	var near:=chart.geo.joinery.attach(node,which,key,trims)
	if near:trims.append(near)
	if which not in ["Worksite","Foundation","StonePad","Cradle"]:
		for detail in trims:
			detail.visible=not unit or (not unit.is_constructing and not unit._pending_build)
			carvings.append(detail)
	return node

func _main(model:String,k:=1.,yaw:=.0,mat:Material=null) -> void:
	kind=model
	house=_part(model,self,Vector3.ZERO,Vector3.ONE*k,yaw,mat)
	scale_hint=k
	var box:=house.mesh.get_aabb()
	dimensions=Vector2(maxf(box.size.x,box.size.z)*k*.428,box.end.y*k)

func _notice(text:String,p:Vector3,height:float,yaw:=.0,tint:=GOLD) -> Label3D:
	var label:=Label3D.new()
	label.text=text
	label.position=p
	label.rotation.y=yaw
	label.font=Ink.face(1)
	label.pixel_size=height/82.
	label.font_size=88
	label.outline_size=1
	label.double_sided=false
	label.modulate=tint
	label.visibility_range_end=49.
	label.visibility_range_end_margin=4.
	label.visibility_range_fade_mode=GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	label.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	house.add_child(label)
	labels.append(label)
	return label

func _light(p:Vector3) -> void:
	lamp=OmniLight3D.new()
	# 檐灯对梁柱的照明烘焙到构件。门前仍使用实时光，人物经过两侧时轮流受光。
	# 两侧灯只在桌面版堂前和关口使用。纸窗与静态檐灯光在所有平台共享。
	var pair:=kind in ["Hall","Gate"] and not DesktopHost.mobile
	if kind=="Hall":
		p+=Vector3(-2.384,-.23,.545) if pair else Vector3(.0,-.46,1.09)
	elif kind=="Gate":
		p+=Vector3(-2.927,-.128,.314) if pair else Vector3(.0,-.12,.81)
	elif kind=="Tavern":
		p+=Vector3(.0,-.19,.6)
	lamp.position=p
	lamp.omni_range=7.25 if key in ["hall","stockade_gate"] else 5.64
	lamp.omni_attenuation=1.143
	lamp.light_color=Color("ffa461")
	lamp.light_specular=.307
	lamp.light_volumetric_fog_energy=.25
	lamp.distance_fade_enabled=true
	# 让门灯一直照到战术镜头，远眺时再淡出。隐瞒建筑的逻辑保留在 step。
	lamp.distance_fade_begin=53.
	lamp.distance_fade_length=21.
	lamp.hide()
	house.add_child(lamp)
	if pair:
		lamp.omni_range=5.72 if kind=="Hall" else 4.86
		second_lamp=lamp.duplicate() as OmniLight3D
		second_lamp.position.x=-lamp.position.x
		house.add_child(second_lamp)

func _banner(base:Node3D,p:Vector3,colour:int,k:float) -> MeshInstance3D:
	var flag:=_part("Pennant",base,p,Vector3.ONE*k,.0,chart.cloth[colour])
	flag.extra_cull_margin=1.13
	if base==house and RIGGING.has(kind):flag.set_instance_shader_parameter("ship91",1.)
	return flag

func _mast(base:Node3D,p:Vector3,colour:int,k:float) -> MeshInstance3D:
	var mast:=_part("Standard",base,p,Vector3.ONE*k)
	_banner(mast,Vector3.UP*3.29,colour,1.)
	return mast

func _facing() -> float:
	# Doors face either the nearest street or, in a camp, the road to the front.
	var c:=Vector2i((unit.position/32.).floor())
	if key=="shipyard":
		var berth:Vector2i=unit.get_meta("production_berth",Vector2i(-1,-1))
		if berth.x>=0:
			var direction:=Vector2(berth-c)
			return atan2(direction.x,direction.y)
	if key=="tavern":
		return .0
	if chart.field.fort:
		return .0 if unit.faction==0 else PI
	return chart.settlement._face(c)

func _maritime() -> void:
	var name_key:String=SHIP_CLASS.get(key,"Craft")
	var scale_by:=1.
	match key:
		"gao_flagship": scale_by=clampf(unit.visual_scale,.997,1.327)
		"official_vanguard": scale_by=1.096
		"imperial_warship","guan_zhanchuan": scale_by=.876
		"zhang_shun_boat": scale_by=.937
		"ruan_xiaoqi_boat": scale_by=.974
	_main(name_key,scale_by,.0,chart.hull)
	pennant=_banner(house,RIGGING[kind],0 if unit.faction==1 else (2 if kind=="Skiff" else 1),.669 if kind=="Skiff" else .829)
	if key=="gao_flagship":
		_banner(house,Vector3(0,3.972,.318),2,.576)
	heading=.271*sin(phase) if unit.faction==1 else PI-.298*cos(phase)
	if unit.has_meta("fleet_heading"):heading=float(unit.get_meta("fleet_heading"))
	previous=unit.position
	current=previous
	house.rotation.y=heading
	dimensions.x*=.81

func man_deck(t:float,dt:float,can_change:bool)->bool:
	if not crew:
		crew=DeckWatch.new()
		crew.name="前桅瞭望"
		crew.hide()
		house.add_child(crew)
	return crew.at_sea(unit,chart.camera,t,dt,quality,speed,can_change)

func _grove() -> void:
	var tree:="MapleInk" if unit.entity_id%5==0 else "PineInk"
	var stockade:bool=chart.field.defense and chart.settlement.defense.expanded
	var seed_value:=unit.entity_id
	var spread:=.723+.081*cos(phase)
	var turn:=phase
	if stockade:
		# 新图的两片采伐林按地格匹配老松、直松和阔叶。读档、转镜头和
		# 个别树被采空后相邻树仍为同一对远近网格，不消耗战斗随机数。
		var c:=Vector2i((unit.position/32.).floor())
		seed_value=c.y*chart.field.w+c.x
		var variant:=posmod(c.x*3+c.y*5,8)
		tree="MapleInk" if variant<3 else ("PineInk" if variant<6 else "Pine")
		turn=fposmod(seed_value*2.39996,TAU)
		spread=.784+.106*cos(turn*2.73)
	# Some maps have no decorative trees of this species. Build its wind
	# material once and register it for the scene's later weather updates.
	if not chart.geo.materials.has(tree):
		var mat:=ShaderMaterial.new()
		mat.shader=preload("res://shaders/leaf.gdshader")
		mat.set_shader_parameter("rock",preload("res://materials/granite.png"))
		mat.set_shader_parameter("bark",preload("res://materials/heartwood.png"))
		if tree in ["Pine","PineInk"]:mat.set_shader_parameter("periderm",preload("res://materials/bark77.png"))
		mat.set_shader_parameter("softness",chart.geo.SOFT[tree])
		mat.set_shader_parameter("survey_woods",chart.field.defense)
		mat.set_shader_parameter("region",chart.geo.map_rect)
		mat.set_shader_parameter("sight",chart.geo.sight)
		mat.set_shader_parameter("fog_map",true)
		chart.geo.materials[tree]=mat
		if chart.clouds.field:chart.clouds._link(mat)
	_main(tree,spread,turn,chart.geo.materials[tree])
	trunk=house.mesh
	detailed_trunk=chart.geo.canopy.library.get(tree)
	var pair:Array=chart.geo.canopy.tree_pair(tree,seed_value)
	if not pair.is_empty():
		trunk=pair[0]
		detailed_trunk=pair[1]
		house.mesh=trunk
	chart.geo.canopy.Crown.enclose(house,trunk,detailed_trunk)
	house.position.y=-.07
	if stockade:
		# 木捆沿树根切向贴地。采空时随资源撤去，不在开局镜头下提前剔除。
		var offset:=Vector2(cos(turn),-sin(turn))*.609
		var floor_y:=chart.ground(Vector2(position.x,position.z)+offset)-position.y
		kit=_part("Timber",self,Vector3(offset.x,floor_y+.009,offset.y),Vector3.ONE*.768,turn)
		dimensions.y=trunk.get_aabb().end.y*spread
	else:
		kit=_part("Timber",self,Vector3(.136,.043,.491),Vector3.ONE*.787,-.71)
		kit.visibility_range_end=39.
	dimensions.x=.841
	dimensions.y-=.673
	crop=maxf(unit.res_left,float(unit.setup_def.get("res_amount",1.)))

func _threshold() -> void:
	# Align the outer marker with the actual impassable footprint, and
	# settle each section independently on the southern planking / east silt.
	for j in 4:
		var local:=Vector3((float(j)-1.5)*GateMotion.PANEL_WIDTH,.0,GateMotion.FRONT_Z)
		var p:=house.to_global(local)
		var a:=house.to_global(local-Vector3.RIGHT*.893)
		var b:=house.to_global(local+Vector3.RIGHT*.893)
		var y:=chart.ground(Vector2(p.x,p.z))
		var ya:=chart.ground(Vector2(a.x,a.z))
		var yb:=chart.ground(Vector2(b.x,b.z))
		var set_y:=lerpf(y,.5*(ya+yb),.428)
		local.y=(set_y-position.y)/house.scale.y
		var panel:=_part("Checkpoint",house,local)
		panel.rotation.z=clampf(atan2(yb-ya,1.786),-.189,.189)
		barriers.append(panel)
		origins.append(panel.transform)

func _passage() -> void:
	var stockade:=key=="stockade_gate"
	var east:bool=(stockade and unit.get_meta("liangshan_gate_id","")=="east") or chart.field.level=="level3"
	if stockade and chart.field.defense and unit.has_meta("liangshan_gate_id"):
		chart.geo.joinery.defense_gate(chart.geo.library)
		portal=GateMotion.new()
	_main("Gate",1. if stockade else .734,PI*.5 if east else .0)
	house.scale.y=1.042 if chart.field.level=="level8" else .948
	var text:="东山关" if east else "山前关"
	if stockade and unit.get_meta("liangshan_gate_id","")=="ford":text="水寨关"
	if not stockade:
		text="大名府" if chart.field.level=="level8" else ("偏 门" if unit.display_name.contains("偏门") else "祝家庄")
	for side:float in [-1.,1.]:
		var height:=GateMotion.REAR_PLAQUE_Y if portal and side<.0 else 2.761
		_notice(text,Vector3(0,height,1.299*side),.466,.0 if side>0. else PI)
		if stockade and chart.field.defense:
			doors.append(_part("GateIron",house,Vector3(side*GateMotion.HINGE_X,.0,.0),Vector3.ONE,PI if side>0 else .0))
		else:
			doors.append(_part("Leaf",house,Vector3(side*4.174,.0,.0),Vector3(4.277,1.282,1.913),PI if side>0 else .0))
	if stockade and chart.field.defense:
		var seat:=_part("GateSeat",house)
		_threshold()
		if portal:portal.mount(self,seat)
		for leaf in doors:
			var fracture:=_part("GateBreakLeaf",leaf)
			fracture.hide()
			scars.append(fracture)
		if unit.faction==SagaUnit.FACTION_LIANG:
			house.material_override=chart.draft.gate_timber
			for child in house.get_children():
				if child is MeshInstance3D:chart.geo.joinery.Craft.reskin(child,chart.draft.gate_timber)
			for fracture in scars:fracture.material_override=chart.draft.gate_timber
	_light(Vector3(0,2.293,1.374))
	dimensions.y=5.411*house.scale.y+house.position.y

func _raise_fort(facing:float,plaque:String) -> void:
	var plan:Array=Draft.ROOTS[key]
	_main(plan[0],plan[1],facing)
	for spec:Array in Draft.PARTS.get(key,[]):
		var node:=_part(spec[0],house,spec[1],Vector3.ONE*float(spec[2]),spec[3])
		node.visibility_range_end=spec[4]
		if spec[0]=="Cartouche":
			var face:Vector3=spec[1]+node.basis.z.normalized()*.042
			var words:="箭\n楼" if key=="arrow_tower" else "霹\n雳"
			_notice(words,face,.241,spec[3])
		if spec[0]=="RigWheel":
			node.rotation.z=.083 if spec[1].x<0. else -.135
			if spec[1].x>.0:
				drive=node
				at_rest=node.basis
	if Draft.MASTS.has(key):
		var mast:Array=Draft.MASTS[key]
		_mast(house,mast[0],mast[1],mast[2])
	if Draft.LAMPS.has(key):
		_light(Draft.LAMPS[key])
		if key=="altar_tower":lamp.light_color=Color("82b8e5")
	match key:
		"barracks","siege_workshop":
			title=_notice(plaque,Vector3(.0,2.374,3.099),minf(.315,1.3/maxi(1,plaque.length())))
		"altar_tower":
			title=_notice("五雷法坛",Vector3(.0,2.222,1.099),.239)
		"depot":
			title=_notice("粮",Vector3(-.89,1.154,.59),.229,.0,Color("493425"))
			_notice("草",Vector3(.89,1.154,.681),.229,.0,Color("493425"))
		"market":
			title=_notice("市",Vector3(.0,2.154,1.067),.247)
		"caltrop_tower":
			dimensions.y=3.215

func _occupancy() -> void:
	if unit.garrison_cap<=0 or not chart.field.defense or unit.is_constructing:return
	var count:=mini(unit.passengers.size(),unit.garrison_cap)
	if count==occupied:return
	occupied=count
	# A short row of separately tied tallies hangs from the occupied balcony.
	# No duplicate units are spawned. The HUD reports exact numbers.
	while tallies.size()<mini(count,10):
		var i:=tallies.size()
		var at:=Vector3((i-2)*.422,2.721,1.403)
		var angle:=.0
		if key=="hall":
			at=Vector3((2.298+.408*floori(i*.5))*(-1. if i%2 else 1.),1.079,2.798)
		elif i>=5:
			at=Vector3((i-7)*.422,2.718,-1.412)
			angle=PI
		var tally:=_part("KeeperTally",house,at,Vector3.ONE*.734,angle)
		tally.visibility_range_end=62.
		tallies.append(tally)
	for i in tallies.size():tallies[i].visible=i<count

func _passengers(t:float,dt:float,observed:bool) -> void:
	if not chart.draft or unit.faction!=SagaUnit.FACTION_LIANG or key not in ["arrow_tower","hall"]:return
	if not watch:
		if unit.is_constructing or unit.passengers.is_empty():return
		watch=Garrison.new()
		watch.clouds=chart.clouds
		watch.name="驻军"
		house.add_child(watch)
	watch.sync(unit,chart.camera,t,dt,quality,observed and build_step<0 and not blocked)

func _damage() -> void:
	if not chart.field.defense or unit.is_constructing or unit.max_hp<=.0:return
	var hp:=clampf(unit.hp/unit.max_hp,.0,1.)
	for fracture in scars:fracture.visible=hp<.53
	if not doors.is_empty():
		# Sag around the leaf's local axis without changing the hinge yaw.
		var angle:=(1.-smoothstep(.0,.67,hp))*.097
		if portal:angle*=1.-.94*smoothstep(.0,1.15,gate_angle)
		if not is_equal_approx(doors[0].rotation.z,-angle):
			doors[0].rotation.z=-angle
			doors[1].rotation.z=-angle
	if house.material_override in [chart.wood,chart.draft.scarred,chart.draft.gate_timber]:
		var damage:=1.-smoothstep(.098,.72,hp)
		if not is_equal_approx(soot,damage):
			soot=damage
			# Scorch uses the same weather and timber data as the fleets.
			if house.material_override!=chart.draft.gate_timber:
				house.material_override=chart.draft.scarred if damage>.0 else chart.wood
			house.set_instance_shader_parameter("scorch",damage)
			for detail in carvings:
				detail.material_override=house.material_override
				detail.set_instance_shader_parameter("scorch",damage)
				var fitting:=detail.get_parent() as MeshInstance3D
				if fitting and fitting!=house:
					fitting.material_override=house.material_override
					fitting.set_instance_shader_parameter("scorch",damage)
			for j in barriers.size():
				var panel:=barriers[j]
				panel.set_instance_shader_parameter("scorch",damage)
				panel.rotation.x=lerpf(.0,-.758 if j%2==0 else .325,damage*damage)
			for leaf in doors:
				leaf.material_override=house.material_override
				leaf.set_instance_shader_parameter("scorch",damage)
			for fracture in scars:
				fracture.set_instance_shader_parameter("scorch",damage)
			if portal:portal.guide.set_instance_shader_parameter("scorch",damage)

func _worksite() -> void:
	# A survey stake and ochre ghost do not imply a blocked footprint. The first
	# actual stroke raises the floor. Reaching the last frame reveals finish work.
	if not unit.is_constructing and not unit._pending_build:
		if build_step>=0:
			if plinth:
				plinth.queue_free()
				plinth=null
			if scaffold:
				scaffold.queue_free()
				scaffold=null
			if pad:
				pad.material_override=chart.wood
				for piece in pad.get_children():piece.show()
				pad.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			house.set_instance_shader_parameter("floor_limit",null)
			house.material_override=chart.wood
			house.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			for child:Node3D in house.get_children():child.show()
			house.show()
			build_step=-1
		return
	var ratio:=clampf(unit.build_progress/maxf(.001,unit.build_time),.0,1.)
	var tier:=0 if unit._pending_build else (1 if ratio<.33 else (2 if ratio<.82 else 3))
	if tier!=build_step:
		build_step=tier
		var span:=house.mesh.get_aabb().size*scale_hint
		var width:=clampf(span.x*.243,.87,1.47)
		var depth:=clampf(span.z*.262,.693,1.416)
		if not plinth:
			plinth=_part("Foundation",self,Vector3.ZERO,Vector3(width,1.,depth),house.rotation.y)
		if tier>0 and not scaffold:
			scaffold=_part("Worksite",self,Vector3.ZERO,Vector3(width,clampf(dimensions.y*.294,.484,1.798),depth),house.rotation.y)
		for child:Node3D in house.get_children():
			child.visible=tier>=3 and child is MeshInstance3D
		if pad:
			pad.material_override=chart.draft.waiting if tier==0 else chart.wood
			for piece in pad.get_children():piece.visible=tier>0
			pad.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if tier==0 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		house.material_override=chart.draft.waiting if tier==0 else chart.draft.in_progress
		house.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if tier==0 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		plinth.visible=tier<2
	if scaffold:scaffold.visible=tier>0 and ratio<.986
	var height:=lerpf(.136,house.mesh.get_aabb().end.y*scale_hint,smoothstep(.02,.965,ratio))
	house.set_instance_shader_parameter("floor_limit",lift+height)
	house.show()

func _estate() -> void:
	var facing:=_facing()
	var faction:=0 if unit.faction==1 else 1
	var plaque:=String(unit.get_meta("campaign_environment_runtime_text",unit.display_name)).split("·")[0].strip_edges()
	if chart.field.defense and key in Draft.ROOTS:
		_raise_fort(facing,plaque)
		var support:=Draft.footing(chart.field,key,position)
		if support.y>.0:
			pad_rise=support.w
			position.y+=pad_rise
			pad=_part("StonePad",self,Vector3.ZERO,Vector3(support.x,support.y,support.z),facing)
		_activity_flag()
		return
	match key:
		"tree":
			_grove()
		"gold_mine":
			_main("Lode" if chart.field.defense else "Outcrop",.947)
			_light(Vector3(-.79,1.194,1.573))
			dimensions=Vector2(1.658,2.124)
		"scaffold":
			_main("Stage")
			_notice("江州府",Vector3(0,2.737,-1.479),.274)
			_light(Vector3(-2.421,2.341,-1.221))
		"stockade_gate","zhu_gate":
			_passage()
		"tavern":
			if chart.field.level=="level2":
				_main("Sanctum",1.083)
				_notice("白龙庙",Vector3(0.,2.222,1.168),.256)
				_light(Vector3(.25,1.407,.813))
			else:
				_main("Tavern",.796,facing)
				var inns:=["野店","酒肆","饭庄","客舍"]
				var index:=clampi(roundi((unit.position.x/32.-16.5)/9.),0,3)
				var lift:=.0
				if chart.field.level=="level7" and not chart.field.editable:
					lift=chart.settlement.WineRoad.LINTEL
					chart.settlement.WineRoad.verandah(self,index)
				_notice(inns[index],Vector3(.0,2.729+lift,2.342),.332)
				_notice("酒",Vector3(3.007,2.89+lift,2.272),.503,.0,Color("622f24"))
				if lift>.0:
					kit=chart.settlement.WineRoad.serve(self,index)
				else:
					kit=_part("Supplies",house,Vector3(-1.764,.128,2.687),Vector3.ONE*.67)
				_light(Vector3(.0,1.963+lift,2.477))
		"signboard":
			_main("Placard",1.24)
			title=_notice(plaque,Vector3(0,1.316,.183),.332)
			kit=_part("Supplies",house,Vector3(.383,.031,-.632),Vector3.ONE*.73)
		"hall","dongchang_yamen":
			_main("Hall",.883 if key=="hall" else .754,facing)
			title=_notice(plaque,Vector3(0.,3.232,3.526),minf(.443,2.025/maxi(1,plaque.length())))
			_light(Vector3(.0,3.056,3.683))
			if key=="hall" and chart.field.defense:
				preload("res://chronicle/terrain/courtyard79.gd").mount(house,chart)
				preload("res://chronicle/terrain/armstand79.gd").mount(house,chart)
				_court_maple()
			if not chart.field.defense:_mast(house,Vector3(-4.671,.194,3.046),faction,.974)
		"barracks","siege_workshop","shipyard":
			_main("Barracks",.729,facing)
			if key=="shipyard":
				_part("Jetty",house,Vector3(.0,-.068,4.741),Vector3(.893,.846,.884))
			elif key=="siege_workshop":
				_part("Timber",house,Vector3(-1.993,.091,3.168),Vector3(1.322,1.271,1.631),1.59)
				_part("Supplies",house,Vector3(2.292,.093,3.177))
			else:
				_mast(house,Vector3(-3.449,.211,2.967),faction,.84)
			title=_notice(plaque,Vector3(0.,2.374,3.099),minf(.315,1.30/maxi(1,plaque.length())))
			_light(Vector3(0.,2.087,3.251))
		"arrow_tower","thunder_tower":
			_main("Tower",.936 if key=="arrow_tower" else 1.048,facing)
			_mast(house,Vector3(.0,5.212,.0),faction if key=="arrow_tower" else 2,.473)
			if key=="thunder_tower":
				_part("Supplies",house,Vector3(.0,.033,1.531),Vector3.ONE*.797)
		"altar_tower":
			_main("Sanctum",1.241,facing)
			_notice("五雷坛",Vector3(0.,2.222,1.099),.256)
			_light(Vector3(.0,1.219,.0))
			lamp.light_color=Color("80b9ee")
			_mast(house,Vector3(-1.452,.171,-.701),2,.872)
		"caltrop_tower":
			_main("Wall",1.048,facing)
			_part("Wall",house,Vector3(1.843,.0,-.31),Vector3.ONE,.325)
			_part("Wall",house,Vector3(-1.843,.0,-.31),Vector3.ONE,-.325)
			_mast(house,Vector3(.0,1.872,.0),faction,.653)
			dimensions=Vector2(2.33,3.942)
		"jiangtai":
			_main("Pavilion",1.121,facing)
			_mast(house,Vector3(-.354,.0,1.682),faction,1.368)
			dimensions.y=5.484
		"depot":
			_main("Pavilion",1.016,facing)
			kit=_part("Supplies",house,Vector3(.0,.052,1.487))
			_part("Timber",house,Vector3(-1.464,.092,1.63),Vector3.ONE*.921)
		"market":
			_main("FineShop",1.177,facing)
			kit=_part("Supplies",house,Vector3(.0,.0,1.063))
			_notice("市",Vector3(.0,2.154,1.067),.247)
			_light(Vector3(.752,1.731,.823))
		_:
			_main("House",.795,facing)
			_light(Vector3(.0,1.97,2.262))
	_activity_flag()

func _court_maple() -> void:
	if chart.field.level!="skirmish" or not chart.geo.materials.has("Maple"):return
	if unit.faction!=0 or house.scale.x<.87:return
	# Keep the woody stem on the already blocked west corner. Only the
	# crown extends across the yard. No extra obstacle or harvest target.
	var center:=chart.field.center(chart.settlement.defense.standards.hall)
	if center.distance_squared_to(Vector2(position.x,position.z))>1.:return
	var root:=Vector3(-5.221,0.,4.456)
	var point:=house.to_global(root)
	root.y=(chart.ground(Vector2(point.x,point.z))-point.y-.046)/house.scale.y
	var tree:=preload("res://chronicle/terrain/command_maple87.gd").new()
	chart.court_maple=tree
	tree.name="庭枫"
	tree.mesh=chart.geo.library["CourtMaple"]
	tree.material_override=chart.geo.materials["Maple"]
	tree.transform=Transform3D(Basis.IDENTITY.scaled(Vector3.ONE/house.scale),root)
	tree.extra_cull_margin=.81
	house.add_child(tree)
	preload("res://chronicle/terrain/maple_litter79.gd").lay(house,chart,root)

func _activity_flag() -> void:
	if unit.setup_def.has("produces") or unit.setup_def.has("researches"):
		var base:=Vector3(4.219,.192,3.114) if key=="hall" else Vector3(3.251,.096,2.882)
		activity=_mast(house,base,2,.692)
		activity.hide()

func refresh_solid()->void:
	if not solid:
		if not (chart.field.defense or chart.field.exercise_shore) or not is_instance_valid(unit) or not unit.is_building:return
		if (natural and key!="gold_mine") or unit.is_captive:return
		# Bind after the shore-post layout has applied its final yaw and scale.
		solid=SolidBuilding.new()
		add_child(solid)
		solid.setup(self)
	else:
		solid.refresh(self)

func setup(region:Region,u:SagaUnit) -> void:
	chart=region
	unit=u
	key=Appearance.of(u)
	name=key+"_"+str(u.entity_id)
	phase=fmod(7.263*u.entity_id+.632*float(key.length()),TAU)
	vessel=not u.is_building and (u.movement_profile=="water" or (key=="guan_zhanchuan" and Appearance.active(u.battle)))
	natural=u.is_resource
	position=chart.world(u.position,vessel)
	if vessel:
		_maritime()
		if u.movement_profile!="water":
			# In user maps the template still uses land orders. Never move its logic onto water.
			if not chart.geo.library.has("Cradle"):chart.geo.library["Cradle"]=ScenarioJoinery.new().cradle()
			_boat_stand=_part("Cradle",house,Vector3.DOWN*KEEL_CLEARANCE,Vector3(1.,1.,1.25))
	else:
		_estate()
		preload("res://chronicle/terrain/eaves91.gd").mount(self)
		preload("res://chronicle/terrain/riverstreet93.gd").mount(self)
	lift=position.y
	hide()
	update_detail()

func update_detail() -> void:
	if quality==chart.quality:
		return
	quality=chart.quality
	house.lod_bias=(1.46 if tree_close else [.262,.539,.849][quality]) if natural else [.428,.693,.931][quality]
	if house.has_meta(Crown.CASTER):house.get_meta(Crown.CASTER).refresh()
	for sign in labels:
		sign.visibility_range_end=[29.,47.,59.][quality]

func _site() -> void:
	if chart.draft and key in Draft.ROOTS:
		if not reserved_plot and not unit._pending_build:
			var cell:Vector2i=unit.get_meta("fcell",Vector2i((unit.position/32.).floor()))
			var half:int=unit.get_meta("fhalf",GameMap.footprint_half_for(unit.radius))
			chart.settlement.defense.plots.occupy(unit.entity_id,cell,half)
			reserved_plot=true
		_worksite()
		return
	if not unit.is_constructing and not unit._pending_build:
		if build_step>=0:
			if plinth:plinth.queue_free()
			if scaffold:scaffold.queue_free()
			house.show()
			build_step=-1
		return
	var ratio:=unit.build_progress/maxf(.001,unit.build_time)
	var tier:=0 if unit._pending_build else (1 if ratio<.61 else 2)
	if tier==build_step:
		return
	build_step=tier
	var k:=clampf(dimensions.x*.557,.867,2.268)
	if not plinth:
		plinth=_part("Foundation",self,Vector3.ZERO,Vector3(k,1.,k))
		plinth.rotation.y=house.rotation.y
	if tier>0 and not scaffold:
		scaffold=_part("Worksite",self,Vector3.ZERO,Vector3(k,maxf(.837,dimensions.y*.246),k))
		scaffold.rotation.y=house.rotation.y
	house.visible=tier==2
	if scaffold:scaffold.visible=tier>0
	plinth.visible=tier<2

func _special(t:float,dt:float,observed:bool) -> void:
	if not portal and not doors.is_empty():
		var yaw:=1.556 if unit.story_outcome=="retreated" else .0
		gate_angle=move_toward(gate_angle,yaw,dt*2.984)
		doors[0].rotation.y=gate_angle
		doors[1].rotation.y=PI-gate_angle
	if kit:
		if key=="depot":
			kit.visible=not unit.display_name.contains("已领取")
		elif key=="tree":
			if chart.draft:
				kit.visible=unit.res_left<crop and unit.res_left>crop*.081
				if observed and previous_crop>unit.res_left:last_gather=t
				previous_crop=unit.res_left
				var hit:=1.-smoothstep(.0,.471,t-last_gather) if observed else .0
				house.rotation.z=sin(t*21.683+phase)*hit*.029
				house.rotation.x=cos(t*16.399+phase)*hit*.011
			else:
				kit.visible=unit.res_left>crop*.201
		elif key=="tavern" and observed and chart.field.level=="level7":
			var taverns:Array=unit.battle.level.taverns
			for stall in taverns:
				if stall.u==unit:
					kit.visible=not stall.drunk
					break
	if title and key=="signboard":
		title.text="施恩酒肉店" if unit.display_name.contains("施恩") else String(unit.get_meta("campaign_environment_runtime_text","河阳风月"))
	if activity:
		activity.visible=observed and not unit.is_constructing and (not unit._train_queue.is_empty() or not unit._research_key.is_empty())
		activity.rotation.y=.313*sin(t*.76+phase)
		if drive and activity.visible:
			turn_angle=fposmod(turn_angle+dt*1.034,TAU)
			drive.basis=at_rest*Basis(Vector3.RIGHT,turn_angle)

func _respect_focus() -> void:
	# 仅在镜头穿入实物时收起铭牌和光源。门楼主体、门扇与地基一直留在场景中。
	if natural or vessel or kind in ["Stage","Placard"]:return
	var eye:=chart.camera.global_position
	blocked=eye.distance_squared_to(position)<121. and house.mesh.get_aabb().grow(-.106).has_point(house.to_local(eye))
	if blocked and portal and solid and gate_angle>.0:
		for box in solid.boxes:
			if box.has_point(eye):return
		blocked=false

func _sail(t:float,dt:float,wind:float) -> void:
	var angle:=heading
	var surge=stampede.active(unit) if stampede and not stampede.tracks.is_empty() else null
	var tick:=Engine.get_physics_frames()
	if tick!=last_physics:
		previous=current
		current=unit.position
		var motion:=current-previous
		var elapsed:=(tick-last_physics)/float(Engine.physics_ticks_per_second)
		# Forced separation is a broadside, not an order to steer into it.
		# Never infer yaw or engine wake speed from the instantaneous jump.
		if motion.length_squared()>1048576. or (surge and (motion.length_squared()>24.*24. or surge.age<=elapsed)):
			previous=current
			motion=Vector2.ZERO
		if surge:
			# After the impact the overlap solver may nudge a stationary hull
			# a few centimetres sideways. Only actual sailing sets a new course.
			motion=unit.motion_step if unit.walking_route() else Vector2.ZERO
		if motion.length_squared()>.000001:
			angle=atan2(motion.x,motion.y)
			delta_ship=angle
		elif last_physics<0:
			delta_ship=heading
		else:
			angle=delta_ship
		var rate:=clampf(motion.length()/maxf(.01,elapsed*unit.base_speed),.0,1.)
		speed=lerpf(speed,rate,1.-exp(-dt*(7.98 if rate>speed else 1.931)))
		last_physics=tick
	else:
		angle=delta_ship
	# The defense flotilla backs out of its straight berth, keeping its
	# heading while the wake reverses. Other campaign boats turn freely.
	if unit.has_meta("fleet_heading"):angle=float(unit.get_meta("fleet_heading"))
	var helm:float=surge.steer() if surge else 1.
	heading=lerp_angle(heading,angle,1.-exp(-dt*5.47*helm))
	var showing:=previous.lerp(current,Engine.get_physics_interpolation_fraction())
	position=chart.world(stampede.position(unit,showing) if stampede else showing,true)
	if _boat_stand:
		var at:=Vector2(position.x,position.z)
		beached=chart.field.at_m(at)!=Region.Land.T.WATER
		_boat_stand.visible=beached
		if beached:
			position.y=maxf(.0,chart.ground(at))+KEEL_CLEARANCE*scale_hint
			house.position.y=.0
			house.rotation=Vector3(.0,heading,.0)
			return
	var state:String=unit.get_meta("ship_state","")
	var level:=.0
	match state:
		"disabled": level=.678
		"flooding": level=.337
		"damaged": level=.087
	sinking=move_toward(sinking,level,dt*.614)
	var time:=1.483*t+phase
	house.position.y=(.026+wind*.069)*sin(time)-sinking*1.893
	var pitch:=.016*sin(time*1.263)+sinking*.23
	var heel:=(.023+.053*wind)*cos(time)+sinking*.537
	if surge:
		var u:float=clampf(surge.age/surge.duration,.0,1.)
		var slap:=sin(TAU*u)*(1.-u)*(1.-sinking)
		var force:Vector2=surge.dir
		pitch+=.062*slap*force.dot(Vector2(sin(heading),cos(heading)))
		heel-=.123*slap*force.dot(Vector2(cos(heading),-sin(heading)))
	house.rotation=Vector3(pitch,heading,heel)

func _flame(t:float,dt:float,wind:float,night:float,power:float,budget:bool,observed:bool) -> bool:
	heat=move_toward(heat,power,dt*(3.781 if power>heat else .971))
	embers=move_toward(embers,float(power>.001),dt*(2.108 if power>.001 else .37))
	if vessel:
		var burn:=maxf(soot,heat)
		if burn!=soot:
			soot=burn
			house.set_instance_shader_parameter("scorch",soot)
			for detail in carvings:detail.set_instance_shader_parameter(&"scorch",soot)
	if not budget or not observed or embers<=.001 or blocked:
		if fire:fire.hide()
		return false
	if not fire:
		fire=SignalFire.new()
		fire.texture=chart.settlement.flow()
		fire.phase=phase
		fire.small=kind=="Skiff"
		add_child(fire)
	fire.show()
	if vessel:
		fire.position=Vector3.UP*maxf(-.024,.523+house.position.y*.675)
		fire.axis=Vector2(sin(heading),cos(heading))
		fire.keel=house.basis.orthonormalized().transposed()
	else:
		var center:=Vector3(.064,dimensions.y*.621,.166)
		if kind in ["Hall","Barracks","House","Tavern"]:
			center+=house.basis.z.normalized()*dimensions.x*.206
		fire.position=center
	fire.sync(t,wind,night,heat,embers,quality)
	return true

func step(t:float,dt:float,wind:float,night:float,observed:bool,burn:bool,budget:bool) -> bool:
	update_detail()
	if detailed_trunk:
		var reach:=15.5*chart.geo.canopy.distance_factor+(1.45 if tree_close else .0)
		var close:=chart.geo.canopy.enabled and chart.camera.global_position.distance_squared_to(position+Vector3.UP*1.74)<reach*reach
		if close!=tree_close:
			tree_close=close
			var shape:=detailed_trunk if close else trunk
			var level:float=1.46 if close else [.262,.539,.849][quality]
			if kind in ["Pine","PineInk","MapleInk"] and not DesktopHost.mobile:
				chart.geo.canopy.Crown.swap(house,shape,level,close,chart.geo.canopy.blend_active)
			else:
				house.mesh=shape
				house.lod_bias=level
	if vessel:
		_sail(t,dt,wind)
	else:
		var before:=build_step
		_site()
		if before!=build_step:
			# 脚手架阶段只显示逐层升高的主体，完工再安装瓦口与雕梁。
			for detail in carvings:detail.visible=build_step<0
		if portal:portal.advance(self,dt)
		if observed and not natural:
			_occupancy()
			_damage()
		if not natural or key=="gold_mine":refresh_solid()
		_respect_focus()
		if unit.garrison_cap>0:_passengers(t,dt,observed)
		_special(t,dt,observed)
	if lamp:
		lamp.visible=not blocked and build_step<0 and observed and (night>.237 or key=="altar_tower") and quality>0
		if second_lamp:second_lamp.visible=lamp.visible
		if lamp.visible:
			var strength:=5.62 if key in ["hall","stockade_gate"] else 3.86
			if kind=="Hall":strength=2.42 if second_lamp else 3.18
			elif kind=="Gate":strength=3.37 if second_lamp else 2.34
			elif kind=="Tavern":strength=2.51
			var glow:=smoothstep(.207,.69,night)
			lamp.light_energy=(strength*night+.179*sin(t*2.416+phase))*glow+(.878 if key=="altar_tower" else 0.)
			if second_lamp:second_lamp.light_energy=(strength*night+.131*sin(t*2.182+phase+2.3))*glow
	for sign in labels:
		sign.visible=build_step<0 and observed and not blocked and not chart.sightlines.hides(sign.global_position)
	if natural:
		return false
	var power:=1. if burn else .0
	if not vessel and observed and not unit.is_constructing and unit.max_hp>.0:
		var hp:=unit.hp/unit.max_hp
		power=maxf(power,1.-smoothstep(.286,.692,hp))
	if power>.0 or embers>.001:
		return _flame(t,dt,wind,night,power,budget,observed)
	if fire:fire.hide()
	return false

func retire() -> void:
	fire_skiff=kind=="Skiff" and is_instance_valid(unit) and unit.story_outcome=="retreated" and unit.get_meta("ship_state","")=="disabled"
	if _boat_stand:_boat_stand.hide()
	dying=.0
	if not doors.is_empty():_leaf_rest=doors[0].position.y
	for j in barriers.size():origins[j]=barriers[j].transform
	if solid:solid.deactivate()
	if lamp:lamp.hide()
	if second_lamp:second_lamp.hide()
	for label in labels:label.hide()
	if activity:activity.hide()
	if watch:watch.hide()
	if crew:crew.stow()
	if natural and key=="tree":
		if kit:kit.show()
		if house:house.hide()
	unit=null

## 空船保留冲向船阵的余速。只移动已经解除碰撞的船壳，接火范围仍按点火那一刻结算。
func coast_to_fleet(targets:Array) -> void:
	_keel=Vector2(position.x,position.z)
	var nearest:=Vector2.INF
	for target in targets:
		if not is_instance_valid(target):continue
		var offset:Vector2=target.position/16.-_keel
		if offset.length_squared()<nearest.length_squared():nearest=offset
	if not nearest.is_finite() or nearest.length()<=2.8:return
	var bow:=Vector2(sin(heading),cos(heading))
	var turn:=bow.angle_to(nearest)
	if absf(turn)>1.05:return
	_drift_yaw=-clampf(turn,-.47,.47)
	var allowance:=minf(1.2,nearest.length()-2.8)
	_glide=bow.rotated(-_drift_yaw*.75)*allowance*lerpf(.38,1.,speed)


func vanish(t:float,dt:float,wind:float,night:float,fire_budget:=false) -> bool:
	dying+=dt
	var duration:=3.163 if vessel else (1.083 if natural else 1.752)
	var r:=smoothstep(.0,duration,dying)
	if vessel:
		sinking=lerpf(sinking,1.,r)
		house.position.y=-4.667*r
		house.rotation.z=.061+1.192*r
		house.rotation.x=.461*r
	else:
		if not doors.is_empty() and chart.field.defense:
			var give:=smoothstep(.0,.59,dying)
			for j in doors.size():
				doors[j].rotation.x=lerpf(.0,1.41 if j==0 else -1.364,give)
				doors[j].position.y=_leaf_rest-.168*give
			for j in barriers.size():
				barriers[j].rotation.x=lerpf((-.758 if j%2==0 else .325)*soot*soot,-1.64 if j%2==0 else 1.634,give)
				barriers[j].position.y=origins[j].origin.y-.103*give
			rotation.z=-.163*r
			position.y=lift-smoothstep(.292,1.752,dying)*(dimensions.y+1.19)
		else:
			rotation.z=.203*r
			position.y=lift-r*(dimensions.y+.439)
		if scaffold:scaffold.hide()
		if plinth:plinth.hide()
	if fire_skiff:
		# 刘唐已转到接应船，留下的船壳随水线下沉。不再承受伤害或挡路。
		if not _glide.is_zero_approx():
			var drift:=1.-pow(1.-minf(dying/.66,1.),2.)
			position.x=_keel.x+_glide.x*drift
			position.z=_keel.y+_glide.y*drift
			house.rotation.y=heading+_drift_yaw*drift
		speed*=exp(-dt*4.)
		var flare:=1.-smoothstep(.57,1.52,dying)
		if dying<1.6:
			_flame(t,dt,wind,night,flare,fire_budget,visible)
		elif fire:fire.hide()
	elif fire and fire.visible:
		var fade:=1.-r
		fire.sync(t,wind,night,heat*fade,fade,quality)
	return dying>=duration
