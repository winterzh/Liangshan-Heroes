extends Node3D
## Two draw batches handle every visible impact, stride and projectile on the field.
const Media=preload("res://effects/battle/media.gd")
const Map=preload("res://maps/liangshan.gd")
const State=preload("res://scripts/logic/battle_state.gd")
const Unit=preload("res://scripts/logic/force.gd")
const Proxy=preload("res://scripts/field_unit.gd")
const IMPACT=preload("res://effects/battle/impact.gdshader")
const SHOT=preload("res://effects/battle/flight.gdshader")
enum Kind { IRON, GOLD, PARRY, LIGHTNING, CRIMSON, SPLASH, DUST, FALL }
const PULSES:=144
const TRAILS:=48
const T:=Unit.TICK_RATE
const AGE:=[.47,.47,.47,.47,.47,.62,.75,1.06]
var game
var bursts:=[]
var pulsing:MultiMesh
var flight:MultiMesh
var dust:ShaderMaterial
var last_step:=-1
var missed:=0

static func _fan() -> ArrayMesh:
	var pos:=PackedVector3Array()
	var uv:=PackedVector2Array()
	var random:=PackedVector2Array()
	var tris:=PackedInt32Array()
	for i in 17:
		var offset:=pos.size()
		for v in [Vector2(-1.,-1.),Vector2(-1.,1.),Vector2(1.,1.),Vector2(1.,-1.)]:
			pos.append(Vector3(v.x,v.y,.0))
			uv.append(v*.5+Vector2.ONE*.5)
			random.append(Vector2(i,fposmod(13.155*i,28.343)))
		for idx in [0,1,2,0,2,3]:
			tris.append(offset+idx)
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=pos
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_TEX_UV2]=random
	arrays[Mesh.ARRAY_INDEX]=tris
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

func setup(host,media:Media) -> void:
	game=host
	dust=Media.paint(IMPACT,{"eddies":media.noise})
	dust.render_priority=1
	var cloud:=Media.batch(_fan(),dust,PULSES)
	cloud.extra_cull_margin=3.48
	add_child(cloud)
	pulsing=cloud.multimesh
	var paint:=Media.paint(SHOT)
	paint.render_priority=2
	var shot:=QuadMesh.new()
	shot.size=Vector2.ONE*2.
	var bolts:=Media.batch(shot,paint,TRAILS)
	bolts.extra_cull_margin=2.68
	add_child(bolts)
	flight=bolts.multimesh

func burst(kind:int,pos:Vector3,heading:Vector2,start:float,salt:float,strength:float) -> void:
	if bursts.size()>=PULSES:
		if kind==Kind.DUST:
			return
		bursts.pop_front()
		missed+=1
	var tr:=Transform3D(Basis(Vector3.UP,atan2(heading.x,heading.y)),pos)
	var data:=Color(kind,start,fposmod(salt*1.731,29.44),strength)
	bursts.append([start+AGE[kind],tr,data,Vector2(pos.x,pos.z)*Map.SCALE])

func on_event(e:Dictionary) -> void:
	if e.type not in ["hit","death","counter","sweep"]:
		return
	var b:State=game.b
	var u:=b.get_unit(e.uid)
	if not u or not b.sight.visible(e.p):
		return
	var p:=b.terrain.world(e.p,u.ship)
	if game.cam.position.distance_squared_to(p)>94.*94. or game.cam.is_position_behind(p):
		return
	var now:=float(e.tick)/T
	var key:float=u.uid*1.332+e.tick
	if e.type=="death":
		if u.ship:
			for i in 6:
				var offset:=Vector2.from_angle(i*1.067)
				burst(Kind.SPLASH,p+Vector3(offset.x,0.,offset.y),offset,now+.25*i,key+i,1.61)
		else:
			burst(Kind.FALL,p,u.heading,now+.39,key,1.2)
		return
	if e.type=="sweep":
		for i in 6:
			var heading:=Vector2.from_angle(i*TAU/6.)
			burst(Kind.DUST,p+Vector3(heading.x,.0,heading.y)*1.76,heading,now+.061+i*.026,key+i,.63)
		return
	if e.type=="counter":
		burst(Kind.PARRY,p+Vector3.UP,u.heading,now,key,1.87)
		return
	var kind:String=e.extra.kind
	if kind in ["dot","flame"]:
		return
	var other:=b.get_unit(e.other)
	var facing:=u.pos.direction_to(other.pos) if other else u.heading
	var mode:=Kind.PARRY if u.guard_until>b.tick else Kind.IRON
	if kind=="gold":
		mode=Kind.GOLD
	elif kind=="thunder":
		mode=Kind.LIGHTNING
	elif kind=="sweep" or kind=="counter":
		mode=Kind.CRIMSON
	var size:=clampf(.61+sqrt(e.extra.value)*.097,.73,1.67)
	var reach:=.38
	if u.ship:
		reach=.68+.48*absf(facing.dot(u.heading))
		burst(Kind.SPLASH,p+Vector3(facing.x,0.,facing.y)*(reach+.61),facing,now,key*.36,.81)
	elif u.building:
		reach=4.78 if u.kind=="hall" else 3.83
	p+=Vector3(facing.x*reach,.834+fposmod(key*.277,.41),facing.y*reach)
	burst(mode,p,facing,now,key,size)

func _stride(now:float) -> void:
	var b:State=game.b
	if last_step==b.tick or game.world.storm>.53:
		return
	last_step=b.tick
	var stride:int=[10,8,7][game.quality]
	var max_distance:float=[24.,32.,43.][game.quality]
	var budget:int=[6,10,18][game.quality]
	for view:Proxy in game.proxies:
		var u:=view.unit
		if u.ship or u.building or u.gait<16. or (u.uid+b.tick)%stride!=0 or not view.visible or not u.active():
			continue
		if view.position.distance_squared_to(game.cam.position)>max_distance*max_distance:
			continue
		var cell:=Map.grid(u.pos)
		if Map.BRIDGE.has_point(cell) or Map.JETTY.has_point(cell) or view.position.y<.13:
			continue
		var side:=1. if (u.uid+b.tick)%(stride*2)==0 else -1.
		var boot:=u.heading.orthogonal()*side*.158-u.heading*.171
		var power:float=clampf(u.gait/91.,.41,1.)*(1.-game.world.storm)
		burst(Kind.DUST,view.position+Vector3(boot.x,.033,boot.y),u.heading,now,u.uid+now,power)
		budget-=1
		if budget<=0:
			break

func _projectiles(t:float) -> void:
	var b:State=game.b
	var n:=0
	for shot:Dictionary in b.projectiles:
		var u:=b.get_unit(shot.attacker)
		var target:=b.get_unit(shot.to)
		if not u or not target or not target.active() or not b.sight.visible(target.pos) or not b.sight.visible(shot.p):
			continue
		var phase:=clampf((t*T-shot.start)/float(shot.finish-shot.start),.0,1.)
		var a:=b.terrain.world(shot.p,u.ship)+Vector3.UP*(1.53 if u.ship else 1.39)
		var to:=target.previous.lerp(target.pos,clampf(t*T-b.tick+1.,.0,1.))
		var z:=b.terrain.world(to,target.ship)+Vector3.UP*(1.043 if not target.building else 2.17)
		var d:=a.distance_to(z)
		var h:=clampf(d*(.087 if shot.gold else .179),.17,2.88)
		var full:=a.lerp(z,phase)+Vector3.UP*(4.*phase*(1.-phase)*h)
		if not b.sight.visible(Vector2(full.x,full.z)*Map.SCALE):
			continue
		var velocity:=z-a+Vector3.UP*((1.-2.*phase)*4.*h)
		if velocity.length_squared()<.001:
			continue
		var up:=Vector3.RIGHT if absf(velocity.normalized().y)>.99 else Vector3.UP
		flight.set_instance_transform(n,Transform3D(Basis.looking_at(-velocity,up),full))
		var opacity:=smoothstep(-.1,.08,phase)*(1.-smoothstep(.93,1.11,phase))
		var trace:=minf(d*.47,1.92 if shot.gold else 1.49)
		flight.set_instance_custom_data(n,Color(float(shot.gold),trace,opacity,phase))
		n+=1
		if n>=TRAILS:
			break
	flight.visible_instance_count=n

func advance(t:float) -> void:
	_stride(t)
	var b:State=game.b
	var count:=0
	for i in range(bursts.size()-1,-1,-1):
		var item:Array=bursts[i]
		if t>item[0]:
			bursts.remove_at(i)
			continue
		if t<item[2].g or not b.sight.visible(item[3]):
			continue
		pulsing.set_instance_transform(count,item[1])
		pulsing.set_instance_custom_data(count,item[2])
		count+=1
	pulsing.visible_instance_count=count
	if count:
		dust.set_shader_parameter("clock",t)
		dust.set_shader_parameter("wind",game.world.wind)
		dust.set_shader_parameter("night",game.world.night)
	_projectiles(t)
