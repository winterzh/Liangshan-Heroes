extends Node3D
## Simulation-owned burn times rebuild the visible effects at any save point.
const Unit=preload("res://scripts/logic/force.gd")
const State=preload("res://scripts/logic/battle_state.gd")
const Proxy=preload("res://scripts/field_unit.gd")
const Media=preload("res://effects/battle/media.gd")
const PLUME=preload("res://effects/battle/plume.gdshader")
const EMBERS=preload("res://effects/battle/embers.gdshader")
const SPARK=preload("res://effects/battle/glint.gdshader")
const BRAND=preload("res://effects/battle/windborne.gdshader")
const SPRAY=preload("res://effects/battle/spray.gdshader")
const WAKE=preload("res://effects/battle/wake.gdshader")
const T:=Unit.TICK_RATE
const MAX_BOATS:=24
const EXTENT:=Vector3(5.06,4.79,3.92)
var game
var media:Media
var wake:MultiMesh
var ink:ShaderMaterial
var glint:ShaderMaterial
var cell:=0.
var origin:=Vector2.ZERO
var fires:={}
var trail_speed:={}
var visible_fires:=0
var spread:={}
var bow_wave:={}
var update_id:=0
var ships:Array[Proxy]=[]
var linked:=0

func setup(host,shared:Media) -> void:
	game=host
	media=shared
	var lake:MeshInstance3D=game.world.geo.lake
	var surface:=lake.mesh as PlaneMesh
	cell=surface.size.x/(surface.subdivide_width+1.)
	origin=Vector2(lake.position.x,lake.position.z)-surface.size*.5
	# Exact water grid alignment keeps thin foam attached to the displaced waves.
	var tile:=PlaneMesh.new()
	tile.size=Vector2.ONE*cell*16.
	tile.subdivide_width=15
	tile.subdivide_depth=15
	ink=Media.paint(WAKE,{"eddies":media.noise,"sight":media.vision,"depth_field":game.world.geo.terrain_map})
	ink.render_priority=-5
	var wakes:=Media.batch(tile,ink,MAX_BOATS,true)
	wakes.extra_cull_margin=.3
	add_child(wakes)
	wake=wakes.multimesh
	glint=Media.paint(SPARK)
	glint.render_priority=2

func _fire(u:Unit) -> Dictionary:
	if u.uid in fires:
		return fires[u.uid]
	var phase:=fmod(317.34*u.uid,26.4)
	var small:=float(u.kind=="fireboat")
	var soot:=Media.paint(PLUME,{"eddies":media.noise,"phase":phase,"half_extent":EXTENT,"small":small})
	var volume:=MeshInstance3D.new()
	volume.name="Cinders%d"%u.uid
	var box:=BoxMesh.new()
	box.size=EXTENT*2.
	volume.mesh=box
	volume.material_override=soot
	volume.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(volume)
	var flare:=Media.paint(EMBERS,{"phase":phase,"small":small})
	var sparks:=Media.particles(158,flare,glint,AABB(Vector3(-4.,-1.,-4.),Vector3(13.,11.,9.)))
	add_child(sparks)
	var lamp:=Media.lamp(Color("ff812e"),5.63)
	add_child(lamp)
	var f:={"volume":volume,"soot":soot,"embers":sparks,"trail":flare,"lamp":lamp,"phase":phase}
	fires[u.uid]=f
	return f

func _update_fire(view:Proxy,forward:Vector2,age:float,fade:float,heat:float,t:float) -> void:
	var u:=view.unit
	var f:=_fire(u)
	var pos:=view.position
	var small:=u.kind=="fireboat"
	f.stamp=update_id
	var q:int=game.quality
	var strength:float=.46+game.world.wind*.51
	var gust:=Vector2(.836,-.191)*strength
	var base:=pos+Vector3.UP*((.48 if small else .595)+view.hull.position.y*(.41 if small else .67))
	base.y=maxf(-.07,base.y) if view.visible else -.07
	var shift:=Vector3(gust.x*2.12,4.24,gust.y*2.12)
	var volume:MeshInstance3D=f.volume
	volume.position=base+shift
	volume.visible=true
	volume.layers=1 if q>0 else 2
	for mat:ShaderMaterial in [f.soot,f.trail]:
		mat.set_shader_parameter("age",age)
		mat.set_shader_parameter("forward",forward)
		mat.set_shader_parameter("air",gust)
		mat.set_shader_parameter("heat",heat)
		mat.set_shader_parameter("fade",fade)
	var shade:ShaderMaterial=f.soot
	shade.set_shader_parameter("center_shift",shift)
	shade.set_shader_parameter("keel",view.hull.basis.transposed())
	shade.set_shader_parameter("budget",[2.77,5.136,7.741][q])
	shade.set_shader_parameter("night",game.world.night)
	var sparks:GPUParticles3D=f.embers
	sparks.visible=heat>.015
	sparks.position=base
	sparks.amount_ratio=[.38,.71,1.][q]
	var lamp:OmniLight3D=f.lamp
	var phase:float=f.phase
	lamp.visible=heat>.02
	lamp.position=base+Vector3(.028,1.24,.25+.493*sin(5.*t+phase))
	lamp.light_energy=heat*(3.77+1.29*sin(13.832*t+phase)+.711*cos(22.376*t))*(1.47 if small else 1.)
	visible_fires+=1

func _brands(b:State,u:Unit,age:float,burn:int) -> void:
	var m:=b.mission
	var source:=m.burn_center
	if burn>=m.first_burns:
		var distance:=INF
		for i in m.first_burns:
			var other:=b.get_unit(m.burned[i])
			var d:=other.pos.distance_squared_to(u.pos)
			if d<distance:
				distance=d
				source=other.pos
	if not b.sight.visible(source):
		return
	if not spread.has(u.uid):
		var rise:=Media.paint(BRAND,{"phase":float(u.uid)})
		var spray:=Media.particles(111,rise,glint,AABB(Vector3(-17.,-1.,-17.),Vector3(34.,8.,34.)))
		add_child(spray)
		spread[u.uid]={"sprite":spray,"material":rise}
	var f:Dictionary=spread[u.uid]
	f.stamp=update_id
	var p:=b.terrain.world(source,true)+Vector3.UP*.717
	var sprite:GPUParticles3D=f.sprite
	sprite.amount_ratio=[.39,.74,1.][game.quality]
	sprite.position=p
	sprite.visible=true
	f.material.set_shader_parameter("age",age)
	f.material.set_shader_parameter("delta",b.terrain.world(u.pos,true)+Vector3.UP-p)

func _spray(view:Proxy,heading:Vector2,speed:float,scale_by:float,time:float,key:int) -> void:
	if not bow_wave.has(key):
		var mat:=Media.paint(SPRAY)
		var splash:=Media.particles(139,mat,glint,AABB(Vector3(-3.,-.3,-3.),Vector3(6.,1.6,6.)))
		splash.layers=2
		add_child(splash)
		bow_wave[key]={"sprite":splash,"material":mat}
	var data:Dictionary=bow_wave[key]
	data.stamp=update_id
	var sprite:GPUParticles3D=data.sprite
	sprite.visible=true
	sprite.position=view.position+Vector3.UP*view.hull.position.y*.71
	sprite.amount_ratio=[.27,.61,1.][game.quality]
	var mat:ShaderMaterial=data.material
	mat.set_shader_parameter("phase",float(view.unit.uid))
	mat.set_shader_parameter("scale_by",scale_by)
	mat.set_shader_parameter("night",game.world.night)
	mat.set_shader_parameter("motion",speed)
	mat.set_shader_parameter("clock",time)
	mat.set_shader_parameter("forward",heading)

func advance(time:float,dt:float) -> void:
	var b:State=game.b
	var mission:=b.mission
	visible_fires=0
	update_id+=1
	var sprays:=0
	var count:=0
	while linked<game.proxies.size():
		var proxy:Proxy=game.proxies[linked]
		if proxy.unit.ship:
			ships.append(proxy)
		linked+=1
	for view:Proxy in ships:
		var u:=view.unit
		if not b.sight.visible(u.pos):
			continue
		var small:=u.kind=="fireboat"
		var heading:=Vector2(sin(view.turn_angle),cos(view.turn_angle))
		var age:=time-float(mission.fire_tick)/T
		var sink_at:=mission.fire_tick if small and u.removed else u.died_at
		var sink:=clampf((time-float(sink_at)/T)/3.,.0,1.) if sink_at>=0 else .0
		var heat:=.0
		var burn:=mission.burned.find(u.uid)
		var charred_boat:=mission.fire_tick>=0 and (small or burn>=0)
		# Detached smoke outlives the sinking proxy, but cannot reveal hidden positions.
		if not view.visible and not (charred_boat and sink>=1. and game.cam.is_position_in_frustum(view.position+Vector3.UP*3.6)):
			continue
		if charred_boat:
			if burn>=mission.first_burns:
				age-=1.
			var end:float=mission.fire_tick/float(T)+2.931 if small else u.fire_until/float(T)
			if u.died_at>=0:
				end=minf(end,u.died_at/float(T)+1.96)
			var left:=end-time
			var charred:=smoothstep(.0,1.814,maxf(.0,age))
			view.hull.set_instance_shader_parameter("scorch",charred)
			if age>=.0 and left>-3.2:
				var flash:=1.1 if small else 1.
				heat=smoothstep(-.16,.313,age)*smoothstep(.0,1.11,left)*flash
				heat*=1.-smoothstep(.48,.94,sink)
				var fade:=smoothstep(-3.2,.19,left)
				_update_fire(view,heading,age,fade,heat,time)
				if not small and age<1.31:
					_brands(b,u,age,burn)
		if count>=MAX_BOATS or sink>=1.:
			continue
		var pos:=Vector2(view.position.x,view.position.z)
		var anchor:Vector2=origin+((pos-origin)/cell).round()*cell
		var d:=pos-anchor
		var speed:=clampf(u.gait/u.speed,.0,1.) if u.active() else .0
		var previous:float=trail_speed.get(u.uid,speed)
		speed=lerpf(previous,speed,1.-exp(-dt*(8.9 if previous<speed else 1.88)))
		trail_speed[u.uid]=speed
		var scale_by:=.719 if small else (.827 if u.kind=="warship" else 1.)
		if speed>.15 and sprays<[2,4,7][game.quality] and view.position.distance_squared_to(game.cam.position)<42.*42.:
			_spray(view,heading,speed,scale_by,time,sprays)
			sprays+=1
		wake.set_instance_transform(count,Transform3D(Basis.IDENTITY,Vector3(anchor.x,0.,anchor.y)))
		wake.set_instance_custom_data(count,Color(d.x,d.y,heading.x,heading.y))
		wake.set_instance_color(count,Color(speed,clampf(heat,.0,1.),sink,scale_by))
		count+=1
	for f:Dictionary in fires.values():
		if f.stamp!=update_id and f.volume.visible:
			f.volume.visible=false
			f.lamp.visible=false
			f.embers.visible=false
	for pool:Dictionary in [spread,bow_wave]:
		for f:Dictionary in pool.values():
			if f.stamp!=update_id and f.sprite.visible:
				f.sprite.visible=false
	wake.visible_instance_count=count
	if count:
		ink.set_shader_parameter("clock",time)
		ink.set_shader_parameter("air_time",media.wave_time)
		ink.set_shader_parameter("wind",game.world.wind)
		ink.set_shader_parameter("night",game.world.night)
