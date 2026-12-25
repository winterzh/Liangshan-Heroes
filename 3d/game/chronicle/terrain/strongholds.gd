extends Node3D
## Houses, strategic structures, crews' ships and resources. No mutation of combat state.
const Region=preload("res://chronicle/terrain/region.gd")
const Estate=preload("res://chronicle/terrain/estate.gd")
const Appearance=preload("res://chronicle/scenarios/appearance.gd")
var _aliases:Dictionary={}
var _scenario:=false
var _stages:Array[Estate]=[]
const Footings=preload("res://chronicle/terrain/footings.gd")
var footings:Footings
const Media=preload("res://effects/battle/media.gd")
const WAKE=preload("res://effects/battle/wake.gdshader")
const SPRAY=preload("res://effects/battle/spray.gdshader")
const GLINT=preload("res://effects/battle/glint.gdshader")
const ACTORS:=["song_jiang_bound","dai_zong_bound","lin_chong_bound","treasure_cart"]
const MAX_WAKES:=64
const SIGNALS:={
	"arrow_tower":[2.85,1.32,Color("ffcd94"),1.22],
	"thunder_tower":[2.85,1.37,Color("ff9155"),3.17],
	"altar_tower":[2.23,1.52,Color("a38ef4"),2.91],
	"caltrop_tower":[1.38,.81,Color("f3b564"),1.07]
}
var pulse:Array[OmniLight3D]=[]
var stage_lights:=0
var region:Region
var battle:SagaBattle
var sites:Dictionary={}
var stampede
var gone:Array[Estate]=[]
var tick:=0
var known:Dictionary={}
var wake:MultiMesh
var wave_mat:ShaderMaterial
var bow:Array[GPUParticles3D]=[]
var droplets:ShaderMaterial
var cell:=.0
var origin:=Vector2.ZERO
var count:=0
var visible_fires:=0
var splashes:=0
var night:=.0
var platform_y:=-1.
var armed:=false
var tide:=false

func handles(unit:SagaUnit) -> bool:
	if _scenario:
		var source:=Appearance.model(unit,_aliases)
		return source not in ACTORS and (unit.is_building or unit.is_resource or unit.movement_profile=="water" or source=="guan_zhanchuan")
	return unit.key not in ACTORS and (unit.is_building or unit.is_resource or unit.movement_profile=="water")

func hull(unit:SagaUnit) -> Node3D:
	var site:Estate=sites.get(unit.entity_id)
	return site.house if site and site.vessel and site.unit==unit and site.visible else null

func berth(unit:SagaUnit) -> Vector3:
	# Local deck coordinates, +Z forward. The rigging and mast occupy Z = .32.
	match Appearance.model(unit,_aliases):
		"gao_flagship","official_vanguard","imperial_warship","guan_zhanchuan":
			return Vector3(.0,.642,1.248)
		"ruan_xiaoer_boat","ruan_xiaowu_boat":
			return Vector3(.0,.497,1.206)
		"liu_tang_fireboat":
			return Vector3(.0,.38,1.287)
	return Vector3(.0,.508,1.112)

func platform(unit:SagaUnit) -> float:
	if _scenario:
		var p:=region.world(unit.position)
		for site in _stages:
			var local:=site.house.to_local(p)
			if absf(local.x)<=3.06 and absf(local.z)<=1.7:
				return site.position.y+.64-p.y
		return .0
	if platform_y<0. or unit.key not in ["song_jiang_bound","dai_zong_bound"]:
		return .0
	return platform_y-region.world(unit.position).y

func dimensions(unit:SagaUnit) -> Vector2:
	var site:Estate=sites.get(unit.entity_id)
	if site:
		return site.dimensions+Vector2(.0,site.pad_rise)
	return Vector2(maxf(unit.radius/16.,.784),3.122)

func _wake_setup() -> void:
	if not region.geo.lake:
		return
	var lake:=region.geo.lake
	var water:=lake.mesh as PlaneMesh
	cell=water.size.x/(water.subdivide_width+1.)
	origin=Vector2(lake.position.x,lake.position.z)-water.size*.5
	var tile:=PlaneMesh.new()
	tile.size=Vector2.ONE*cell*16.
	tile.subdivide_depth=15
	tile.subdivide_width=15
	wave_mat=Media.paint(WAKE,{"eddies":region.settlement.flow(),"sight":region.geo.sight,
		"depth_field":region.geo.terrain_map,"chart_extent":region.extent})
	wave_mat.render_priority=-5
	var patch:=Media.batch(tile,wave_mat,MAX_WAKES,true)
	patch.extra_cull_margin=.352
	add_child(patch)
	wake=patch.multimesh
	droplets=Media.paint(GLINT)
	droplets.render_priority=2

func _contact(p:Vector2,axis:Vector2,motion:Color) -> void:
	var anchor:=origin+((p-origin)/cell).round()*cell
	var offset:=p-anchor
	wake.set_instance_transform(count,Transform3D(Basis.IDENTITY,Vector3(anchor.x,.0,anchor.y)))
	wake.set_instance_custom_data(count,Color(offset.x,offset.y,axis.x,axis.y))
	wake.set_instance_color(count,motion)
	count+=1

func _moorings() -> void:
	if not region.settlement.defense or region.quality==0:return
	for entry:Array in region.settlement.fleet:
		if count>=MAX_WAKES:return
		var craft:MeshInstance3D=entry[0]
		var q:=craft.global_position
		if not craft.visible or region.camera.global_position.distance_squared_to(q)>51.*51.:continue
		if region.camera.is_position_behind(q):continue
		var p:=Vector2(q.x,q.z)
		if battle.fog and not battle.is_visible_world(p*16.):continue
		if not wake:_wake_setup()
		if not wake:return
		var yaw:=craft.rotation.y
		_contact(p,Vector2(sin(yaw),cos(yaw)),Color(.0,.0,.0,craft.scale.x*.913))

func _wake(site:Estate,t:float) -> void:
	if site.beached:return
	if not wake:
		_wake_setup()
	if not wake or count>=MAX_WAKES or not site.visible or site.sinking>=.96:
		return
	var p:=Vector2(site.position.x,site.position.z)
	var axis:=Vector2(sin(site.heading),cos(site.heading))
	if is_instance_valid(site.unit) and site.unit.has_meta("fleet_heading") and site.unit.get_meta("fleet",0)==2:axis=-axis
	var factor:=site.scale_hint
	if site.kind=="Craft":factor*=.817
	if site.kind=="Skiff":factor*=.719
	_contact(p,axis,Color(site.speed,site.heat,site.sinking,factor))
	if site.speed<.173 or site.sinking>.4 or splashes>=[2,4,7][region.quality]:
		return
	if region.camera.position.distance_squared_to(site.position)>42.*42.:
		return
	if splashes==bow.size():
		var splash:=Media.particles(139,Media.paint(SPRAY),droplets,AABB(Vector3(-3.1,-.3,-3.1),Vector3(6.2,1.66,6.2)))
		splash.layers=2
		add_child(splash)
		bow.append(splash)
	var sprite:=bow[splashes]
	splashes+=1
	sprite.show()
	sprite.position=site.position+Vector3.UP*site.house.position.y*.71
	var budget:=roundi(139.*[.279,.614,1.][region.quality]*Settings.decoration_density())
	if sprite.amount!=budget:sprite.amount=budget
	var material:=sprite.process_material as ShaderMaterial
	material.set_shader_parameter("phase",site.phase)
	material.set_shader_parameter("scale_by",factor)
	material.set_shader_parameter("night",night)
	material.set_shader_parameter("motion",site.speed)
	material.set_shader_parameter("clock",t)
	material.set_shader_parameter("forward",axis)


func _shore_site(site:Estate,u:SagaUnit) -> void:
	# 来袭塔只有一个逻辑格，沿滩布置的小台不能挡住码头系舟、相邻老塔和登岸者。
	# 仅在创建可见实体时检查邻格。地基深度仍按真实高差，模型与拾取区一起收窄。
	if u.faction!=SagaUnit.FACTION_GUAN or u.key not in SIGNALS or not battle.level.has_method("emplacement_status"):
		return
	var c:Vector2i=battle.map.world_to_cell(u.position)
	var lane:int=battle.level.LANE_NAMES.find(str(u.get_meta("defense_lane","")))
	if lane<0:return
	var span:=3.774
	if lane==2 or (lane==1 and (c.x>=38 or c.y<=25 or c.y>=38)):
		span=2.367
	for j in range(-1,2):
		for i in range(-1,2):
			if (i!=0 or j!=0) and battle.map.is_dynamic_blocked(c+Vector2i(i,j)):
				span=1.778
	var bounds:=site.house.mesh.get_aabb()
	var sill:Vector2=Estate.Draft.SILLS[u.key]
	var width:=maxf(maxf(bounds.size.x,bounds.size.z)*site.scale_hint,2.*maxf(sill.x,sill.y))
	var k:=minf(1.,span/width)
	var h:=lerpf(k,1.,.437)
	var yaw:float=[.0,-PI*.5,PI][lane]
	site.house.rotation.y=yaw
	site.house.scale*=Vector3(k,h,k)
	if site.pad:
		site.pad.rotation.y=yaw
		site.pad.scale*=Vector3(k,1.,k)
	site.dimensions*=Vector2(k,h)
	site.set_meta("shore_scale",Vector2(k,h))

func _signal(site:Estate,u:SagaUnit) -> void:
	# The tower owns its fire timer and facing. Illuminate the façade for the
	# existing 0.18 s only. Flight and impacts belong to the campaign effect layer.
	if stage_lights>=[0,4,7][region.quality] or site.blocked or site.build_step>=0:return
	if u.key not in SIGNALS or u._muzzle_t<=.0:return
	if region.camera.global_position.distance_squared_to(site.position)>54.*54.:return
	if stage_lights==pulse.size():
		var light:=Media.lamp(Color.WHITE,3.172)
		light.light_volumetric_fog_energy=.067
		light.light_specular=.327
		light.omni_attenuation=1.271
		add_child(light)
		pulse.append(light)
	var lamp:=pulse[stage_lights]
	stage_lights+=1
	var specification:Array=SIGNALS[u.key]
	var aim:=Vector2(u._tower_aim).normalized()
	var size:Vector2=site.get_meta("shore_scale",Vector2.ONE)
	lamp.position=site.position+Vector3(aim.x,0.,aim.y)*float(specification[1])*size.x+Vector3.UP*float(specification[0])*size.y
	lamp.light_color=specification[2]
	lamp.light_energy=smoothstep(.0,.179,u._muzzle_t)*float(specification[3])
	lamp.show()

func _known(u:SagaUnit) -> bool:
	if u.garrisoned or u.story_outcome=="embarked":
		return false
	if u.story_outcome=="retreated" and u.key!="zhu_gate":
		return false
	if u.hp<=.0 and u.story_outcome.is_empty():
		return false
	if u.is_resource:
		return u.res_left>.0 and (not battle.fog or battle.is_explored_world(u.position))
	if u.faction==SagaUnit.FACTION_GUAN:
		if u._invis_t>.0 or u.hidden_in_reeds:
			return false
		return battle.is_explored_world(u.position) if u.is_building else battle.is_visible_world(u.position)
	return true

func _remove(id:int,remnant:bool) -> void:
	var node:Estate=sites.get(id)
	if not node:
		return
	if node.reserved_plot and region.settlement.defense:
		region.settlement.defense.plots.clear(id)
	sites.erase(id)
	known.erase(id)
	if node.key=="scaffold":
		if _scenario:_stages.erase(node)
		platform_y=-1.
	if region.draft and node.build_step==0:remnant=false
	if remnant and node.visible:
		node.retire()
		if node.fire_skiff and tide:node.coast_to_fleet(battle.level.burn_targets)
		gone.append(node)
	else:
		node.hide()
		node.queue_free()

func _die(unit:SagaUnit) -> void:
	if armed and sites.has(unit.entity_id):
		var own_gate:=unit.key=="stockade_gate" and unit.faction==SagaUnit.FACTION_LIANG and region.field.defense
		_remove(unit.entity_id,own_gate or battle.is_visible_world(unit.position))

func setup(view:Region,game:SagaBattle) -> void:
	assert(is_inside_tree() and not armed)
	region=view
	battle=game
	_aliases=Appearance.table(game)
	_scenario=Appearance.active(game)
	tide=region.field.level in ["level5","wind_exercise"]
	footings=Footings.new()
	footings.setup(region.field)
	for leaves:ShaderMaterial in region.geo.canopy.meadow.shades.values():
		leaves.set_shader_parameter("bases91",footings.texture)
		leaves.set_shader_parameter("estates91",true)
	preload("res://chronicle/terrain/litter81.gd").set_foundations(region.geo,footings.texture)
	armed=true
	battle.release_model.connect(_die)
	sync(.0,.0,.0)

func sync(t:float,delta:float,wind:float) -> void:
	if not armed or not region.active:
		return
	tick+=1
	if region.draft:
		region.draft.sync(battle.placement_report(),t,battle._traps)
	var dt:=clampf(delta,.0,.118)
	night=maxf(.0,region.last_air.w)
	if region.settlement.defense:
		region.settlement.defense.observe(battle,region,t,wind,night)
	count=0
	splashes=0
	visible_fires=0
	stage_lights=0
	var fire_limit:int=[2,5,8][region.quality]
	var deck_budget:int=[1,2,3][region.quality]
	for u:SagaUnit in battle.units:
		if not is_instance_valid(u) or u.is_queued_for_deletion() or not handles(u):
			continue
		var id:=u.entity_id
		var site:Estate=sites.get(id)
		# 旧局满滩时，原塔可能留在岸外等位，稍后换格归队。及时释放旧地基。
		if site and (u.has_meta("shore_parked") or (u.has_meta("shore_reposted") and
				Vector2(site.position.x,site.position.z).distance_squared_to(u.position/16.) > .001)):
			_remove(id,false)
			site=null
		if site and (site.unit!=u or site.key!=(u.key if _aliases.is_empty() else Appearance.model(u,_aliases))):
			_remove(id,false)
			site=null
		if not _known(u):
			if site:
				if site.kind=="Skiff" and u.story_outcome=="retreated" and u.get_meta("ship_state","")=="disabled":
					_remove(id,battle.is_visible_world(u.position))
				else:
					known[id]=tick
					site.hide()
					if site.crew:site.crew.stow()
			continue
		if not site:
			site=Estate.new()
			add_child(site)
			site.stampede=stampede
			site.setup(region,u)
			_shore_site(site,u)
			sites[id]=site
			if site.key=="scaffold":
				platform_y=site.position.y+.64
				if _scenario:_stages.append(site)
		known[id]=tick
		if site.vessel and not site.visible:
			# Coming out of fog must not show a trail across the hidden route.
			site.previous=u.position
			site.current=u.position
			site.speed=.0
			site.delta_ship=site.heading
			site.last_physics=-1
		site.show()
		var observed:=not battle.fog or (u.faction==0 and not u.is_resource) or battle.is_visible_world(u.position)
		var fire:bool=tide and site.vessel and battle.level.burn_left>.0 and battle.level.burn_targets.has(u)
		var in_range:=region.camera.global_position.distance_squared_to(site.position)<87.*87.
		if site.step(t,dt,wind,night,observed,fire,visible_fires<fire_limit and in_range):
			visible_fires+=1
		if not site.vessel:footings.include_site(id,site,observed)
		if site.vessel and region.field.defense and u.key=="guan_zhanchuan" and not u.is_hero:
			if observed:
				if site.man_deck(t,dt,deck_budget>0):deck_budget-=1
			elif site.crew:site.crew.stow()
		if site.vessel and in_range:
			_wake(site,t)
		elif region.draft and observed and u.is_building and u._muzzle_t>.0:
			_signal(site,u)
	footings.finish()
	if region.climate and region.climate.visible and region.climate.shelter:
		region.climate.shelter.buildings(footings,sites)
	for id:int in known.keys():
		if known[id]!=tick:
			_remove(id,false)
	for i in range(gone.size()-1,-1,-1):
		var site:=gone[i]
		var p:=Vector2(site.position.x,site.position.z)*16.
		site.visible=not battle.fog or battle.is_visible_world(p)
		var light_hull:=site.fire_skiff and site.visible and visible_fires<fire_limit and region.camera.global_position.distance_squared_to(site.position)<87.*87.
		if site.vanish(t,dt,wind,night,light_hull):
			site.queue_free()
			gone.remove_at(i)
		elif site.vessel:
			if site.fire_skiff and site.fire and site.fire.visible:visible_fires+=1
			_wake(site,t)
	_moorings()
	if wake:
		wake.visible_instance_count=count
		if count:
			wave_mat.set_shader_parameter("clock",t)
			wave_mat.set_shader_parameter("air_time",t)
			wave_mat.set_shader_parameter("wind",wind)
			wave_mat.set_shader_parameter("night",night)
	for i in range(splashes,bow.size()):
		bow[i].hide()
	for i in range(stage_lights,pulse.size()):
		pulse[i].hide()

func release() -> void:
	armed=false
	if is_instance_valid(battle) and battle.release_model.is_connected(_die):
		battle.release_model.disconnect(_die)
	for part in get_children():
		part.free()
	platform_y=-1.
	_stages.clear()
	sites.clear()
	gone.clear()
	bow.clear()
	pulse.clear()
	known.clear()
	wake=null
	droplets=null
	wave_mat=null
	footings=null
	region=null
	battle=null
