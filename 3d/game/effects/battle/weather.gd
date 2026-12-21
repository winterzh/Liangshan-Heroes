extends Node3D
## A local rain volume and one five-fork lightning discharge share projected terrain materials.
const Media=preload("res://effects/battle/media.gd")
const State=preload("res://scripts/logic/battle_state.gd")
const Map=preload("res://maps/liangshan.gd")
const Unit=preload("res://scripts/logic/force.gd")
const DOWNPOUR=preload("res://effects/battle/downpour.gdshader")
const NEEDLES=preload("res://effects/battle/needles.gdshader")
const CLOUD=preload("res://effects/battle/squall.gdshader")
const FLOOR=preload("res://effects/battle/earth.gdshader")
const ARC=preload("res://effects/battle/flash.gdshader")
const T:=Unit.TICK_RATE
const VOLUME:=Vector3(9.58,5.,8.16)
var game
var media:Media
var shower:Node3D
var drops:GPUParticles3D
var rain:ShaderMaterial
var veil:ShaderMaterial
var puddle:MeshInstance3D
var wet:ShaderMaterial
var mist:MeshInstance3D
var spark:Node3D
var flash:ShaderMaterial
var charge:ShaderMaterial
var scar:MeshInstance3D
var branches:MeshInstance3D
var lamp:OmniLight3D
var forks:Array[OmniLight3D]=[]
var strike_time:=-1.
var strike_loc:=Vector2.ZERO
var rain_active:=false
var strike_active:=false
var rng:=RandomNumberGenerator.new()

func _shape(parent:Node3D,geometry:Mesh,mat:Material,reflect:=false) -> MeshInstance3D:
	var part:=MeshInstance3D.new()
	part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.layers=1 if reflect else 2
	part.mesh=geometry
	part.material_override=mat
	parent.add_child(part)
	return part

func setup(host,shared:Media) -> void:
	game=host
	media=shared
	shower=Node3D.new()
	shower.name="Rain"
	add_child(shower)
	shower.hide()
	spark=Node3D.new()
	spark.name="Discharge"
	add_child(spark)
	spark.hide()
	var tile:=PlaneMesh.new()
	tile.size=Vector2.ONE*16.
	tile.subdivide_width=15
	tile.subdivide_depth=15
	wet=Media.paint(FLOOR,{"terrain":media.height,"sight":media.vision,"eddies":media.noise,"lightning":false})
	charge=Media.paint(FLOOR,{"terrain":media.height,"sight":media.vision,"eddies":media.noise,"lightning":true})
	wet.render_priority=-6
	charge.render_priority=-3
	puddle=_shape(shower,tile,wet)
	scar=_shape(spark,tile,charge)
	for part in [puddle,scar]:
		part.extra_cull_margin=15.
	rain=Media.paint(DOWNPOUR,{"terrain":media.height,"sight":media.vision})
	drops=Media.particles(3860,rain,Media.paint(NEEDLES),AABB(Vector3(-11.,-9.,-9.),Vector3(21.,27.,19.)))
	drops.layers=2
	shower.add_child(drops)
	veil=Media.paint(CLOUD,{"eddies":media.noise,"half_extent":VOLUME})
	veil.render_priority=1
	var box:=BoxMesh.new()
	box.size=VOLUME*2.
	mist=_shape(shower,box,veil)
	flash=Media.paint(ARC)
	flash.render_priority=2
	branches=_shape(spark,null,flash,true)
	branches.extra_cull_margin=.8
	lamp=Media.lamp(Color("94d6ff"),8.75)
	spark.add_child(lamp)
	for i in 4:
		var glint:=Media.lamp(Color("6fbdff"),2.78)
		spark.add_child(glint)
		forks.append(glint)
	var hero:Unit=host.b.get_kind("gongsun")
	if hero and hero.skill_start>=0 and host.b.tick-hero.skill_start<=21 and hero.skill_name==Unit.SKILLS.gongsun[0][0] and Map.valid(Map.grid(hero.skill_target)):
		_strike(hero.skill_target,hero.skill_start,Unit.SKILLS.gongsun[0][2]/Map.SCALE)

func _ribbon(builder:SurfaceTool,start:Vector3,end:Vector3,width:float,delay:float,levels:int) -> void:
	# Midpoint displacement on progressively shorter segments preserves the long, broken silhouette.
	var points:=PackedVector3Array([start,end])
	for step in levels:
		var path:=PackedVector3Array([start])
		for i in range(1,points.size()):
			var a:=points[i-1]
			var b:=points[i]
			var shift:=Vector3(rng.randf_range(-1.,1.),rng.randf_range(-.29,.29),rng.randf_range(-1.,1.))
			var offset:=shift*a.distance_to(b)*(.152+.026*step)
			path.append(a.lerp(b,rng.randf_range(.35,.64))+offset)
			path.append(b)
		points=path
	var side:=[-1.,1.,-1.,-1.,1.,1.]
	for i in range(points.size()-1):
		var start_tangent:=(points[i+1]-points[maxi(0,i-1)]).normalized()
		var end_tangent:=(points[mini(i+2,points.size()-1)]-points[i]).normalized()
		var taper:=1.-smoothstep(.04,1.,float(i)/points.size())*.84 if levels<5 else 1.
		var strength:=width*rng.randf_range(.73,1.23)*taper
		for j in 6:
			var beginning:=j in [0,1,4]
			builder.set_normal(start_tangent if beginning else end_tangent)
			builder.set_uv(Vector2(side[j],0.))
			builder.set_uv2(Vector2(strength,delay))
			builder.add_vertex(points[i] if beginning else points[i+1])
	if levels>=5:
		for k in (5 if width>1. else 4):
			var p:=points[rng.randi_range(6,points.size()-4)]
			var reach:=rng.randf_range(.43,1.87)
			var limb:=Vector3(rng.randf_range(-1.6,1.6),-rng.randf_range(.6,1.6),rng.randf_range(-1.6,1.6))
			_ribbon(builder,p,p+limb*reach,.391*width,delay+rng.randf_range(.016,.062),4)

func _strike(point:Vector2,tick:int,radius:float) -> void:
	strike_time=float(tick)/T
	strike_loc=point
	rng.seed=270551+tick
	var here:Vector3=game.map.world(point)
	var center:=Vector2(here.x,here.z)
	var impacts:=PackedVector2Array()
	var top:=Vector3(rng.randf_range(-4.,3.),29.,rng.randf_range(-3.,4.))
	var trunk:=Vector3(.937,8.174,-.71)
	var builder:=SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	_ribbon(builder,top,trunk,1.26,.0,6)
	_ribbon(builder,trunk,Vector3.ZERO,1.17,.0,6)
	for i in 4:
		var bearing:=i*.5*PI+rng.randf_range(.13,.91)
		var p:=center+Vector2.from_angle(bearing)*radius*rng.randf_range(.41,.91)
		var foot:Vector3=game.map.world(p*Map.SCALE)
		_ribbon(builder,trunk,foot-here,.606,.018+.022*i,6)
		impacts.append((p-center)/radius)
		forks[i].position=foot+Vector3.UP*.724
	branches.mesh=builder.commit()
	branches.position=here
	lamp.position=here+Vector3.UP*1.67
	charge.set_shader_parameter("radius",radius)
	charge.set_shader_parameter("feet",impacts)
	charge.set_shader_parameter("center",center)
	scar.position=Vector3(roundf(center.x),.0,roundf(center.y))

func on_event(e:Dictionary) -> void:
	if e.type=="thunder":
		_strike(e.p,e.tick,float(e.extra)/Map.SCALE)

func _rain(field:Dictionary,t:float) -> void:
	var point:Vector2=field.p
	var where:Vector3=game.map.world(point)
	var center:=point/Map.SCALE
	var age:=maxf(.0,t-float(field.start)/T)
	var life:=float(field.end-field.start)/T
	var density:=smoothstep(-.176,.42,age)*(1.-smoothstep(life-.56,life,age))
	var radius:float=field.radius/Map.SCALE
	puddle.position=Vector3(roundf(center.x),.0,roundf(center.y))
	drops.position=where
	drops.amount_ratio=[.37,.671,1.][game.quality]
	mist.position=where+Vector3.UP*5.
	for mat:ShaderMaterial in [rain,wet,veil]:
		mat.set_shader_parameter("period",age)
		mat.set_shader_parameter("night",game.world.night)
		mat.set_shader_parameter("wind",game.world.wind)
		mat.set_shader_parameter("power",density)
		mat.set_shader_parameter("radius",radius)
	rain.set_shader_parameter("floor_y",where.y)
	rain.set_shader_parameter("center",center)
	wet.set_shader_parameter("center",center)
	wet.set_shader_parameter("air_time",media.wave_time)
	veil.set_shader_parameter("quality",float(game.quality))
	veil.set_shader_parameter("flash",game.flash)

func advance(t:float) -> void:
	var b:State=game.b
	rain_active=false
	for field:Dictionary in b.conditions:
		if field.type=="rain" and b.sight.visible(field.p):
			_rain(field,t)
			rain_active=true
			break
	shower.visible=rain_active
	var age:=maxf(.0,t-strike_time)
	strike_active=strike_time>=.0 and age<.681 and b.sight.visible(strike_loc)
	spark.visible=strike_active
	if strike_active:
		var energy:=1.-smoothstep(.018,.641,age)
		flash.set_shader_parameter("period",age)
		charge.set_shader_parameter("period",age)
		charge.set_shader_parameter("air_time",media.wave_time)
		charge.set_shader_parameter("power",energy)
		charge.set_shader_parameter("night",game.world.night)
		charge.set_shader_parameter("wind",game.world.wind)
		lamp.light_energy=11.11*energy*energy
		for i in forks.size():
			forks[i].light_energy=3.47*energy*energy*smoothstep(.0,.041,age-.022*i)
