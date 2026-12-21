extends Node3D
## 本帧可见的来兵。只消费已部署单位，不读下一波预报、不保存脚印。
const Land=preload("res://chronicle/terrain/landform.gd")
const T=Land.T
const Media=preload("res://effects/battle/media.gd")
const FOOT=preload("res://chronicle/terrain/steps.gdshader")
const PYRE=preload("res://chronicle/terrain/pyre.gdshader")
const LIMITS:=[26,73,125]
var posts:Array[MeshInstance3D]=[]
var fires:Array[MeshInstance3D]=[]
var glow:Array[OmniLight3D]=[]
var road:Array=[]
var feet:MultiMesh
var paint:ShaderMaterial
var tracks:Dictionary={}
var last_seen:Dictionary={}
var count:=0
var tick:=0
var alert:=0
var risks:=PackedInt32Array()
var gate_points:=PackedVector2Array()
var closing:=PackedFloat32Array()
var stage_quality:=1

static func cluster(n:int,first:int) -> ArrayMesh:
	var vertices:=PackedVector3Array()
	var indices:=PackedInt32Array()
	var uv:=PackedVector2Array()
	for i in n:
		var base:=vertices.size()
		var cols:=9 if i<first else 4
		var rows:=7 if i<first else 3
		for row in rows+1:
			var t:=float(row)/rows
			var r:=sin(PI*t)
			for col in cols:
				var a:=float(col)*TAU/cols
				vertices.append(Vector3(r*sin(a),-cos(PI*t),r*cos(a)))
				uv.append(Vector2(i,t))
				if row==rows:continue
				var p:=base+row*cols+col
				var q:=base+row*cols+(col+1)%cols
				if row>0:indices.append_array(PackedInt32Array([p,q+cols,q]))
				if row<rows-1:indices.append_array(PackedInt32Array([p,p+cols,q+cols]))
	var data:=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=vertices
	data[Mesh.ARRAY_NORMAL]=vertices
	data[Mesh.ARRAY_TEX_UV]=uv
	data[Mesh.ARRAY_INDEX]=indices
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	return mesh

func setup(field) -> void:
	posts=field.beacons
	road=field.FRONT
	risks.resize(road.size())
	# 原双关图没有逐路对应的门。大图每路以本路真实门槛为预警距离原点。
	for p:Vector2 in field.gate_meters:
		gate_points.append(p*Land.SCALE)
	closing.resize(gate_points.size())
	paint=Media.paint(FOOT,{"sight":field.geo.sight,"extent":field.land.extent})
	var batch:=Media.batch(cluster(11,3),paint,LIMITS[2])
	batch.name="蹄印与飞沫"
	batch.extra_cull_margin=2.16
	add_child(batch)
	feet=batch.multimesh
	var tongues:=cluster(14,6)
	for i in posts.size():
		var cup:=posts[i]
		var flame:=MeshInstance3D.new()
		flame.name=road[i]+"烽火"
		flame.mesh=tongues
		flame.material_override=Media.paint(PYRE,{"seed":i*3.171+.239})
		flame.extra_cull_margin=2.
		flame.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flame.position=cup.position+Vector3.UP*.997 if cup else Vector3.ZERO
		flame.hide()
		add_child(flame)
		fires.append(flame)
		var light:=Media.lamp(Color("ffad52"),4.814)
		light.position=Vector3.UP*.437
		light.light_volumetric_fog_energy=.236
		light.light_specular=.31
		light.distance_fade_enabled=true
		light.distance_fade_begin=38.
		light.distance_fade_length=21.
		flame.add_child(light)
		glow.append(light)

func _valid(b:SagaBattle,u:SagaUnit) -> bool:
	if not is_instance_valid(u) or u.is_queued_for_deletion():return false
	if u.faction!=SagaUnit.FACTION_GUAN or u.is_resource or u.is_building:return false
	if u._dying or u.hp<=.0 or u.garrisoned or not u.story_outcome.is_empty():return false
	if u._invis_t>.0 or u.hidden_in_reeds or u.story_assistance_hidden():return false
	return not b.fog or (u.fog_visible and b.is_visible_world(u.position))

func _step(u:SagaUnit,land:Land,eye:Camera3D,storm:float) -> void:
	if count>=LIMITS[stage_quality] or u.movement_profile!="land":return
	var animate:=maxf(u._move_blend,float(u._charge_dash>.0))
	if animate<.18:return
	var id:=u.entity_id
	var p:=u.position
	var q:=p/Land.SCALE
	var at:=land.position(q)
	var range_sq:=eye.global_position.distance_squared_to(at)
	var range_m:float=[32.,52.,74.][stage_quality]
	if range_sq>range_m*range_m or eye.is_position_behind(at):return
	var previous:Vector4=tracks.get(id,Vector4(p.x,p.y,.0,.0))
	var old:=Vector2(previous.x,previous.y)
	var heading:=Vector2(previous.z,previous.w)
	var movement:=p-old
	if movement.length_squared()>48.*48.:
		heading=Vector2.ZERO
	elif movement.length_squared()>.0004:
		heading=movement.normalized()
	last_seen[id]=tick
	tracks[id]=Vector4(p.x,p.y,heading.x,heading.y)
	if heading.is_zero_approx():return
	var tile:=land.at_m(q)
	var wet:=storm*.624
	if tile==T.WATER:wet=1.
	elif tile==T.SHORE:wet=maxf(wet,.452)
	elif tile in [T.REEDS,T.MARSH]:wet=maxf(wet,.819)
	elif tile==T.DOCK:wet=maxf(wet,.326)
	var mass:=.962 if u.is_cavalry or u.key in ["siege_ram","siege_cata"] else .267
	var power:=animate*(1.11-.318*float(tile in [T.PLAZA,T.DOCK,T.HALL]))
	var up:=land.normal_at(q)
	var direction:=Vector3(heading.x,.0,heading.y)
	var side:=up.cross(direction).normalized()
	var basis3:=Basis(side,up,side.cross(up))
	var phase:=fposmod(u._anim_t/PI+.123*sin(id*1.52),2.)
	feet.set_instance_transform(count,Transform3D(basis3,at))
	feet.set_instance_custom_data(count,Color(phase,power,wet,mass))
	count+=1

func observe(b:SagaBattle,region,t:float,wind:float,night:float) -> void:
	tick+=1
	count=0
	alert=0
	risks.fill(0)
	closing.fill(.0)
	stage_quality=region.quality
	var rain:=clampf(region.last_air.z,.0,1.)
	for u:SagaUnit in b.units:
		if not _valid(b,u) or not u.has_meta("defense_lane"):continue
		var index:=road.find(u.get_meta("defense_lane"))
		if index<0:continue
		risks[index]+=1
		if index<gate_points.size():
			# 只按本帧可见的来军升高烽火，不泄露未现身的波次或隐身单位。
			var travel:=u.position.distance_to(gate_points[index])/Land.SCALE
			closing[index]=maxf(closing[index],1.-smoothstep(5.,32.,travel))
		_step(u,region.field,region.camera,rain)
	for id:int in last_seen.keys():
		if last_seen[id]!=tick:
			tracks.erase(id)
			last_seen.erase(id)
	feet.visible_instance_count=count
	if count>0:
		paint.set_shader_parameter("wind",wind)
		paint.set_shader_parameter("clock",t)
	for i in fires.size():
		var lit:=risks[i]>0 and is_instance_valid(posts[i])
		var fire:=fires[i]
		if lit and b.fog:
			lit=b.is_visible_world(Vector2(fire.position.x,fire.position.z)*Land.SCALE)
		fire.visible=lit
		if not lit:continue
		alert|=1<<i
		var plume:=fire.material_override as ShaderMaterial
		plume.set_shader_parameter("wind",wind)
		plume.set_shader_parameter("night",night)
		plume.set_shader_parameter("clock",t)
		glow[i].visible=stage_quality>0
		glow[i].light_energy=2.927+.719*sin(t*14.387+i)+.477*sin(t*22.157)
		if i<closing.size():
			var rise:=closing[i]
			fire.scale=Vector3(1.+.14*rise,1.+.76*rise,1.+.14*rise)
			glow[i].light_energy*=1.+.35*rise
