extends RefCounted
## 宋江·火攻连营。以技能确认释放为撞地零时刻，火石只沿战场 Y 轴落下。
## 预兆依赖原有抬手序号，落地后只读取表现时钟。这里不结算伤害或写入随机流。
const STONE=preload("res://models/effects/bolide77.glb")
const CRUST=preload("res://chronicle/effects/bolide77.gdshader")
const SHOCK=preload("res://chronicle/effects/bolide77_mark.gdshader")
const WAKE=preload("res://chronicle/effects/wake77.gdshader")
const POOL:=116
const EMBER:=Color("ff7f29")
const SPARK:=Color("ffe79c")
const GOLDEN:=2.39996323
const END:=.896
const DROP:=.40
var art
var host
var mesh:Mesh
var slag:ShaderMaterial
var eddies:Texture3D
var debris:MultiMesh
var batch_node:MultiMeshInstance3D
var count:=0
var pending:Dictionary={}
var strikes:Array[Strike]=[]
var falls:=0
var landed:=0

class Strike:
	var u:SagaUnit
	var serial:int
	var entity:int
	var p:Vector2
	var r:float
	var hit:=-1.
	var root:Node3D
	var rock:MeshInstance3D
	var plume:MeshInstance3D
	var wake:ShaderMaterial
	var floor_fx:ShaderMaterial
	var pad:MeshInstance3D
	var light:OmniLight3D

func _crust(chip:bool)->ShaderMaterial:
	var paint:=ShaderMaterial.new()
	paint.shader=CRUST
	paint.set_shader_parameter("eddies",eddies)
	paint.set_shader_parameter("chip",chip)
	return paint

func _fragments(parent:Node,limit:int)->MultiMesh:
	var batch:=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_custom_data=true
	batch.mesh=art.bead
	batch.instance_count=limit
	batch.visible_instance_count=0
	var draw:=MultiMeshInstance3D.new()
	draw.name="FallingCinders"
	draw.layers=2
	draw.multimesh=batch
	draw.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	draw.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	draw.material_override=_crust(true)
	if limit>1:
		batch_node=draw
		batch_node.hide()
	parent.add_child(draw)
	return batch

func setup(group)->void:
	art=group
	host=art.host
	var source:=STONE.instantiate()
	var body:MeshInstance3D=source if source is MeshInstance3D else source.find_children("*","MeshInstance3D",true,false)[0]
	mesh=body.mesh
	source.free()
	eddies=host.region.settlement.flow()
	slag=_crust(false)
	debris=_fragments(art,POOL)
	# 读档先恢复战斗队列，随后才连接表现信号。仅补回仍有效的前摇，
	# 包括倒计时刚好归零、尚待下一个物理步结算的那一帧。
	for pc in host.battle._pending_casts:
		var caster=pc.get("caster")
		if not is_instance_valid(caster) or caster.hp<=.0 or caster._cast_serial!=pc.get("serial",-1):continue
		var slot:=int(pc.get("slot",-1))
		if slot<0 or slot>=caster.ability_slots.size() or caster.ability_slots[slot].id!="song_fire":continue
		if pc.get("lp") is Vector2 and pc.lp.is_finite():
			windup(caster,{"id":"song_fire","target":pc.lp})

func _piece(parent:Node,form:Mesh,shade:Material,shadow:bool=false)->MeshInstance3D:
	var body:=MeshInstance3D.new()
	body.mesh=form
	body.material_override=shade
	body.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	body.layers=2
	if not shadow:body.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(body)
	return body

func _visual(shot:Strike,parent:Node,point:Vector3,illuminate:bool)->void:
	shot.root=Node3D.new()
	shot.root.name="FireFromHeaven"
	shot.root.position=point
	parent.add_child(shot.root)
	shot.rock=_piece(shot.root,mesh,slag,true)
	shot.wake=ShaderMaterial.new()
	shot.wake.shader=WAKE
	shot.wake.set_shader_parameter("eddies",eddies)
	shot.wake.render_priority=2
	shot.plume=_piece(shot.root,BoxMesh.new(),shot.wake)
	shot.floor_fx=ShaderMaterial.new()
	shot.floor_fx.shader=SHOCK
	shot.floor_fx.render_priority=-2
	shot.floor_fx.set_shader_parameter("slopes",host.heights)
	shot.pad=_piece(shot.root,art.sheet,shot.floor_fx)
	_fit_pad(shot)
	if illuminate:
		shot.light=OmniLight3D.new()
		shot.light.light_color=Color("ff8233")
		shot.light.shadow_enabled=false
		shot.light.light_indirect_energy=.0
		shot.root.add_child(shot.light)

func _fit_pad(shot:Strike)->void:
	shot.floor_fx.set_shader_parameter("extent",shot.r)
	shot.pad.custom_aabb=AABB(Vector3(-shot.r,-26.,-shot.r),Vector3(2.*shot.r,52.,2.*shot.r))

func warmup(room:SubViewport,focus:Vector3)->void:
	var strike:=Strike.new()
	strike.r=1.35
	_visual(strike,room,focus,false)
	strike.floor_fx.set_shader_parameter("age",-.12)
	strike.wake.set_shader_parameter("center",focus)
	var pieces:=_fragments(room,1)
	pieces.set_instance_custom_data(0,Color(.7,.5,.0,.0))
	pieces.set_instance_transform(0,Transform3D(Basis.IDENTITY,focus))
	pieces.visible_instance_count=1

func windup(u:SagaUnit,data:Dictionary)->void:
	if data.id!="song_fire":return
	var def:Dictionary=host.battle.ability_def("song_fire")
	if def.get("effect",{}).get("kind","")!="fire_dot":return
	def=host.battle._scaled_ability(def,host.battle._hero_rb(u),1.)
	var strike:=Strike.new()
	strike.entity=u.entity_id
	strike.u=u
	strike.serial=u._cast_serial
	strike.p=data.target
	strike.r=clampf(float(def.get("radius",100.))/16.,.66,39.)
	pending[u.entity_id]=strike
	strikes.append(strike)

func release(u:SagaUnit,data:Dictionary)->void:
	if data.id!="song_fire" or data.kind!="fire_dot":return
	var strike:Strike=pending.get(u.entity_id)
	if not strike or strike.serial!=u._cast_serial:
		strike=Strike.new()
		strike.entity=u.entity_id
		strike.serial=u._cast_serial
		strikes.append(strike)
	pending.erase(u.entity_id)
	strike.p=data.target
	# 抬手中途可能更新本局倍率，撞地时以战斗实际结算范围为准。
	var radius:=clampf(float(data.radius)/16.,.66,39.)
	if strike.r!=radius:
		strike.r=radius
		if strike.pad:_fit_pad(strike)
	strike.hit=host.stage.clock
	strike.u=null

func _discard(i:int,s:Strike)->void:
	if is_instance_valid(s.root):s.root.queue_free()
	if pending.get(s.entity)==s:pending.erase(s.entity)
	strikes.remove_at(i)

func tick(ahead:float)->void:
	count=0
	falls=0
	landed=0
	for i in range(strikes.size()-1,-1,-1):
		var s:=strikes[i]
		var age:float
		if s.hit<.0:
			if not is_instance_valid(s.u) or s.u._cast_serial!=s.serial or s.u.hp<=.0 or not host.battle.is_cast_pending(s.u,-1):
				_discard(i,s)
				continue
			age=-art.until_release(s.u,ahead)
		else:
			age=host.stage.clock-s.hit
			if age>END:
				_discard(i,s)
				continue
		var show:bool=host.seen(s.p) and host.stage.eye.contains(s.p,210.+16.*s.r) and (s.hit>=.0 or host.in_sight(s.u))
		if not show:
			if s.root:s.root.hide()
			continue
		var base:Vector3=art._at(s.p)
		if not s.root:_visual(s,art,base,falls+landed<2)
		s.root.show()
		s.root.position=base
		if age<.0:falls+=1
		else:landed+=1
		_draw(s,base,age)
	if debris.visible_instance_count!=count:
		debris.visible_instance_count=count
		batch_node.visible=count>0

func _draw(s:Strike,base:Vector3,age:float)->void:
	var scale_m:=clampf(s.r*.191,.75,1.36)
	var falling:=age<.0
	var descent:=clampf(1.+age/DROP,.0,1.)
	var y:=scale_m*(.877+10.15*(1.-descent)*(.99+.42*descent))
	var local:=Vector3.UP*y
	s.floor_fx.set_shader_parameter("age",age)
	s.rock.visible=age<.087
	if s.rock.visible:
		var breakage:=1.-smoothstep(.0,.09,age)
		var tilt:=Basis(Vector3(.62,-.17,.66).normalized(),age*3.1)
		s.rock.transform=Transform3D(tilt.scaled_local(Vector3.ONE*scale_m*maxf(.02,breakage)),local*breakage)
	s.plume.visible=age<.687
	if s.plume.visible:
		s.plume.scale=(Vector3(4.6,7.86,4.6) if falling else Vector3(12.3,6.24,12.3))*scale_m
		s.plume.position=local+Vector3.UP*(2.61*scale_m) if falling else Vector3.UP*(2.23*scale_m)
		s.wake.set_shader_parameter("center",base+local if falling else base)
		s.wake.set_shader_parameter("age",age)
		s.wake.set_shader_parameter("scale_m",scale_m)
		s.wake.set_shader_parameter("samples",[12,18,25][host.quality] if not OS.has_feature("mobile") else 11)
	if s.light:
		var flash:=1.-smoothstep(.012,.233,age)
		s.light.visible=age<.24
		s.light.position=local if falling else Vector3.UP*1.48
		s.light.omni_range=scale_m*(6.24 if falling else 7.62)
		s.light.light_energy=(3.32+1.72*descent) if falling else 8.14*flash
	if falling:_air(base+local,age,scale_m)
	else:_breakup(base,age,scale_m)

func _air(center:Vector3,t:float,m:float)->void:
	for i in 27:
		var a:=GOLDEN*i
		var k:=fposmod(t*5.56+.7549*i,1.)
		var offset:=Vector3(cos(a),.0,sin(a))
		var q:=center+(offset*(1.02+.58*k+.26*sin(i*8.4))+Vector3.UP*(5.29*k-.16))*m
		var c:=SPARK if i%3 else EMBER
		art._line(q+Vector3.UP*(.36+.36*k)*m,q,(.014+.021*(1.-k))*m,c,1.71,.77*(1.-k))
		art._orb(q,c,.08*m*(1.-k),1.31)

func _breakup(base:Vector3,t:float,m:float)->void:
	# Fast fragments reach the advancing fire line. Larger, heavier pieces
	# take a higher arc and tumble back into the burning soil.
	for i in 49:
		var seed:=fposmod(i*.76138+.171,1.)
		var light:=i>=23
		var a:=i*GOLDEN+.57
		var dir:=Vector3(cos(a),.0,sin(a))
		var age:=t-.049*seed
		if age<=.0:continue
		var life:=(.19 if light else .39)+(.21 if light else .42)*fposmod(i*.44395,1.)
		var k:=age/life
		if k>=1.:continue
		var lift:=(.27+1.2*seed) if light else (.46+2.27*seed)
		var reach:=2.56+2.82*fposmod(i*.36559,1.)
		var p:=base+dir*reach*m*(.065+.916*k)
		var loc:=Vector2(p.x,p.z)*16.
		if not host.seen(loc):continue
		var floor_y:float=art._at(loc).y
		p.y=lerpf(base.y+.45*m,floor_y,k)+4.*k*(1.-k)*lift*m
		if light:
			var tail:=p-(dir*reach+Vector3.UP*4.*(1.-2.*k)*lift)*m*.075
			art._line(tail,p,(.038+.047*seed)*(1.-k),SPARK,1.96,1.-k)
			art._orb(p,EMBER,.12*m*(1.-k),1.33)
		elif count<POOL:
			var axis:=Basis(Vector3(dir.x,.73,dir.z).normalized(),k*8.4+a)
			var size:=m*(.073+.176*seed)*(1.-smoothstep(.79,1.,k))
			var shape:=Vector3(1.38,.64,1.12)*size
			debris.set_instance_transform(count,Transform3D(axis.scaled_local(shape),p))
			debris.set_instance_custom_data(count,Color(1.-k*.87,seed,.0,.0))
			count+=1
