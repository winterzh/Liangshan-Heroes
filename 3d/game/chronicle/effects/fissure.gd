extends Node3D
## A terrain-conforming rupture. Passability is authored by the simulation, never by the mesh.
const Fault=preload("res://chronicle/effects/fault.gdshader")
const Shale=preload("res://chronicle/effects/shale.gdshader")
const Plough=preload("res://chronicle/effects/plough.gdshader")
const Breath=preload("res://chronicle/effects/breath.gdshader")
const SCALE:=16.
var source
var region
var stage
var start:=Vector2.ZERO
var heading:=Vector2.RIGHT
var crossway:=Vector2.DOWN
var span:=20.
var breadth:=2.5
var duration:=4.
var sweep:=.225
var size_factor:=1.
var echo:=false
var rand:=RandomNumberGenerator.new()
var timeline:=.0
var crust:ArrayMesh
var rock:ArrayMesh
var fissures:ShaderMaterial
var stones:ShaderMaterial
var ridge_count:=0
var fragment_count:=0
var broken_cells:=PackedVector2Array()
var leading:OmniLight3D
var quality:=1
var dust:GPUParticles3D
var debris:GPUParticles3D
var age:=.0

# The two streams are unindexed. Keep the original corner order and flat
# normals, including the two copies of the shared edge of each cut.
var _cuts:=PackedVector3Array()
var _cut_uv:=PackedVector2Array()
var _cut_tone:=PackedColorArray()
var _cut_at:=0
var _chips:=PackedVector3Array()
var _normals:=PackedVector3Array()
var _chip_uv:=PackedVector2Array()
var _chip_uv2:=PackedVector2Array()
var _chip_tone:=PackedColorArray()
var _chip_at:=0
var _base_ring:=PackedVector3Array()
var _mid_ring:=PackedVector3Array()
var _cap:=PackedVector3Array()
var _echo_rays:=0
var _echo_done:=0
var _echo_shards:=0
const MAX_SIDES:=9
const VERTICES_PER_SIDE:=15

static func spray(host,owner:Node3D,origin:Vector3,dir:Vector2,range_m:float,width_m:float,travel:float,ring:bool,shards:bool,power:=1.,dust_scale:=1.) -> GPUParticles3D:
	var process_mat:=ShaderMaterial.new()
	process_mat.shader=Plough
	process_mat.set_shader_parameter("heading",Vector3(dir.x,0.,dir.y))
	process_mat.set_shader_parameter("span",range_m)
	process_mat.set_shader_parameter("spread",width_m*.53)
	process_mat.set_shader_parameter("wave",travel)
	process_mat.set_shader_parameter("radius",range_m if ring else .0)
	process_mat.set_shader_parameter("relief",host.heights)
	process_mat.set_shader_parameter("limits",host.region.extent)
	process_mat.set_shader_parameter("splash",shards)
	var gp:=GPUParticles3D.new()
	gp.process_material=process_mat
	gp.one_shot=true
	gp.emitting=false
	gp.local_coords=false
	gp.explosiveness=1.
	gp.lifetime=1.55+travel
	gp.fixed_fps=60
	gp.draw_order=GPUParticles3D.DRAW_ORDER_VIEW_DEPTH
	gp.amount=clampi(ceili(range_m*(2.8+host.quality*1.7)*(1.9 if shards else 1.)*power),8,320)
	gp.amount=maxi(4,roundi(gp.amount*Settings.decoration_density()))
	var radius:=range_m+9.
	gp.visibility_aabb=AABB(Vector3(-radius,-8.,-radius),Vector3(radius*2.,22.,radius*2.))
	gp.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gp.layers=2
	if shards:
		gp.draw_pass_1=host.chip
		gp.material_override=host.chip_material
	else:
		var mat:=ShaderMaterial.new()
		mat.shader=Breath
		mat.render_priority=1
		mat.set_shader_parameter("size",minf(3.6,1.26+width_m*.69)*dust_scale)
		var quad:=QuadMesh.new()
		quad.material=mat
		gp.draw_pass_1=quad
	owner.add_child(gp)
	gp.global_position=origin
	gp.emitting=true
	return gp

func setup(host,driver) -> void:
	build_geometry(host,driver)
	install_geometry(host,driver)

func _begin_geometry(host,center:Vector2)->void:
	stage=host
	region=stage.region
	quality=stage.quality
	start=center/SCALE
	crust=null
	rock=null
	fragment_count=0
	ridge_count=0
	broken_cells.clear()

func _seed_geometry()->void:
	rand.seed=absi(int(start.x*817.0+start.y*301.+heading.x*73.))

# Detached echoes use simulation coordinates. No actor, hit list, particles
# or scene-tree membership are needed until install_geometry().
func begin_echo(host,center:Vector2,radius:float)->void:
	_begin_geometry(host,center)
	source=null
	echo=true
	heading=Vector2.RIGHT
	crossway=Vector2.DOWN
	breadth=2.5
	span=radius/SCALE
	sweep=.235 if span>4. else .07
	size_factor=clampf(span/6.,.3,1.)
	_seed_geometry()
	_echo_done=0
	_echo_rays=16 if span>=6. else 6
	_echo_shards=1 if _echo_rays==6 else 5
	_reserve(_echo_rays*_fork_limit(span),_echo_rays*_echo_shards)

# Complete rays in their original order so the local random stream and
# vertex sequence are identical regardless of how many frames were used.
func advance_echo(rays:int)->bool:
	if not echo or _echo_rays==0:return false
	if _echo_done==_echo_rays:return true
	var stop:=_echo_done+clampi(rays,0,_echo_rays-_echo_done)
	for i in range(_echo_done,stop):
		var dir:=Vector2.from_angle(TAU*i/_echo_rays+rand.randf_range(-.18,.18))
		var length:=span*rand.randf_range(.55,.98)
		_fork(start+dir*.3,dir,length,.26*size_factor,1 if quality>0 else 0)
		for j in _echo_shards:
			var p:=start+dir*rand.randf_range(.18,.98)*length
			_shard(p,dir,Vector2(.28,.19),rand.randf_range(.1,.43)*size_factor)
	_echo_done=stop
	if _echo_done<_echo_rays:return false
	_finish_meshes()
	return true

func build_geometry(host,driver)->void:
	if driver.effect_name()=="EchoSlamFx":
		begin_echo(host,driver.position,driver.rad)
		source=driver
		advance_echo(_echo_rays)
		return
	_begin_geometry(host,driver.position)
	source=driver
	echo=false
	sweep=.225
	size_factor=1.
	heading=driver.dir.normalized()
	crossway=heading.orthogonal()
	span=driver.length/SCALE
	breadth=driver.width/SCALE
	_seed_geometry()
	_linear()
	_finish_meshes()

func install_geometry(host,driver) -> void:
	source=driver
	stage=host
	region=host.region
	duration=driver.dur
	fissures=ShaderMaterial.new()
	fissures.shader=Fault
	fissures.render_priority=-2
	stones=ShaderMaterial.new()
	stones.shader=Shale
	for mat:ShaderMaterial in [fissures,stones]:
		mat.set_shader_parameter("speed",sweep)
		mat.set_shader_parameter("life",duration)
	if echo:fissures.set_shader_parameter("amplitude",.76)
	# 李俊的回音从石缝泛起泡沫。几何可提前计算，水色以本次实际命中的来源为准。
	var flooded:bool=echo and str(driver.get_meta("_art_signature",""))=="li_jun_r"
	var deck:bool=is_instance_valid(host.stage) and "expedition" in host.stage and host.stage.expedition!=null and host.stage.expedition.floor_no>=10
	if deck:stones.set_shader_parameter("earth",Color("ab7649"))
	if flooded:
		fissures.set_shader_parameter("undertow",true)
		stones.set_shader_parameter("undertow",true)
	_install(crust,fissures,false)
	if fragment_count>0:_install(rock,stones,true)
	if (not echo or span>5.) and duration-driver.t<.136:
		var p:=_point(start,.1)
		# 八路从脚下同时迸发。分摊尘粒数和直径，使叠在身前的总投影面积接近单裂。
		# 飞石仍沿各自裂隙抛出，不缩短主裂或侧裂的表现范围。
		var paths:=maxf(1.,float(driver.get_meta("_art_fissure_rays",1)))
		dust=spray(host,self,p,heading,span,breadth,sweep,echo,false,1./sqrt(paths),pow(paths,-.21))
		if flooded:
			var mist:=dust.draw_pass_1.surface_get_material(0) as ShaderMaterial
			mist.set_shader_parameter("umber",Color("496e7b"))
			mist.set_shader_parameter("light_tone",Color("cef6f7"))
		# 八方交汇处只留光和裂纹。碎屑从脚圈外翻起，保持外缘落点与生效范围。
		var clear:=minf(1.68,span*.32) if paths>1. else .0
		var front:=p+Vector3(heading.x,0.,heading.y)*clear
		debris=spray(host,self,front,heading,span-clear,breadth,sweep,echo,true,pow(paths,-.46))
		if deck:
			# 木甲板抛出细长的木屑，沿用原地裂的翻转、抛物和受光。
			if not host.has_meta(&"deck_splinter"):
				var splinter:=BoxMesh.new()
				splinter.size=Vector3(.46,.36,1.46)
				var pine:=host.chip_material.duplicate() as ShaderMaterial
				pine.set_shader_parameter("color_soil",Color("bc844b"))
				splinter.material=pine
				host.set_meta(&"deck_splinter",splinter)
			debris.draw_pass_1=host.get_meta(&"deck_splinter")
			debris.material_override=null
		if quality>0:
			leading=OmniLight3D.new()
			leading.omni_range=5.4
			leading.omni_attenuation=1.47
			leading.light_color=Color("91e4fa") if flooded else Color("ffae47")
			leading.shadow_enabled=false
			add_child(leading)
	sync()

func _install(surface:ArrayMesh,mat:ShaderMaterial,casts:bool)->void:
	var piece:=MeshInstance3D.new()
	piece.mesh=surface
	piece.layers=1 if casts else 2
	piece.material_override=mat
	piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if casts else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(piece)

# Size for the longest possible fork without consuming any random draws.
func _fork_limit(reach:float)->int:
	var count:=maxi(3,ceili(reach*2.6))
	if quality>0:count+=maxi(3,ceili(reach*.61*2.6))
	return count

func _reserve(segments:int,shards:int)->void:
	_cut_at=0
	_chip_at=0
	var corners:=segments*6
	_cuts.resize(corners)
	_cut_uv.resize(corners)
	_cut_tone.resize(corners)
	var vertices:=shards*MAX_SIDES*VERTICES_PER_SIDE
	_chips.resize(vertices)
	_normals.resize(vertices)
	_chip_uv.resize(vertices)
	_chip_uv2.resize(vertices)
	_chip_tone.resize(vertices)
	_base_ring.resize(MAX_SIDES)
	_mid_ring.resize(MAX_SIDES)
	_cap.resize(MAX_SIDES)

func _finish_meshes()->void:
	var data:=[]
	data.resize(Mesh.ARRAY_MAX)
	_cuts.resize(_cut_at)
	_cut_uv.resize(_cut_at)
	_cut_tone.resize(_cut_at)
	var up:=PackedVector3Array()
	up.resize(_cut_at)
	up.fill(Vector3.UP)
	data[Mesh.ARRAY_VERTEX]=_cuts
	data[Mesh.ARRAY_NORMAL]=up
	data[Mesh.ARRAY_TEX_UV]=_cut_uv
	data[Mesh.ARRAY_COLOR]=_cut_tone
	crust=ArrayMesh.new()
	crust.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	rock=ArrayMesh.new()
	if _chip_at>0:
		_chips.resize(_chip_at)
		_normals.resize(_chip_at)
		_chip_uv.resize(_chip_at)
		_chip_uv2.resize(_chip_at)
		_chip_tone.resize(_chip_at)
		data[Mesh.ARRAY_VERTEX]=_chips
		data[Mesh.ARRAY_NORMAL]=_normals
		data[Mesh.ARRAY_TEX_UV]=_chip_uv
		data[Mesh.ARRAY_TEX_UV2]=_chip_uv2
		data[Mesh.ARRAY_COLOR]=_chip_tone
		rock.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	# A prepared node keeps just the ArrayMeshes, never a second vertex store.
	data.clear()
	_cuts.clear()
	_cut_uv.clear()
	_cut_tone.clear()
	_chips.clear()
	_normals.clear()
	_chip_uv.clear()
	_chip_uv2.clear()
	_chip_tone.clear()
	_base_ring.clear()
	_mid_ring.clear()
	_cap.clear()

func _point(p:Vector2,raise:float)->Vector3:
	return Vector3(p.x,maxf(.0,region.ground(p))+raise,p.y)

func _progress(p:Vector2)->float:
	return clampf((p.distance_to(start) if echo else (p-start).dot(heading))/span,0.,1.)

func _cut(a:Vector2,b:Vector2,wa:float,wb:float,opacity:=1.)->void:
	var s:=(b-a).normalized().orthogonal()
	var left:=a-s*wa
	var right:=a+s*wa
	var end_left:=b-s*wb
	var end_right:=b+s*wb
	var k:=_cut_at
	_cuts[k]=_point(left,.048)
	_cuts[k+1]=_point(right,.048)
	_cuts[k+2]=_point(end_left,.048)
	_cuts[k+3]=_cuts[k+2]
	_cuts[k+4]=_cuts[k+1]
	_cuts[k+5]=_point(end_right,.048)
	_cut_uv[k]=Vector2(_progress(left),-1.)
	_cut_uv[k+1]=Vector2(_progress(right),1.)
	_cut_uv[k+2]=Vector2(_progress(end_left),-1.)
	_cut_uv[k+3]=_cut_uv[k+2]
	_cut_uv[k+4]=_cut_uv[k+1]
	_cut_uv[k+5]=Vector2(_progress(end_right),1.)
	var ink:=Color(1.,1.,1.,opacity)
	for i in range(k,k+6):_cut_tone[i]=ink
	_cut_at+=6

func _fork(origin:Vector2,dir:Vector2,reach:float,stroke:float,depth:int)->void:
	var n:=maxi(3,ceili(reach*2.6))
	var p:=origin
	var normal:=dir.orthogonal()
	for i in range(1,n+1):
		var f:=float(i)/n
		var next:=origin+dir*f*reach+normal*rand.randf_range(-.19,.19)*size_factor
		_cut(p,next,stroke*(1.14-f),stroke*(1.08-f),.86)
		if depth>0 and i==n/2:
			_fork(p,dir.rotated(rand.randf_range(.64,1.3)),reach*.61,stroke*.62,depth-1)
		p=next

func _face(a:Vector3,b:Vector3,c:Vector3)->void:
	var normal:=(c-a).cross(b-a).normalized()
	var k:=_chip_at
	_chips[k]=a
	_chips[k+1]=b
	_chips[k+2]=c
	_normals[k]=normal
	_normals[k+1]=normal
	_normals[k+2]=normal
	_chip_at+=3

func _shard(pos:Vector2,tangent:Vector2,radius:Vector2,height:float)->void:
	var n:=rand.randi_range(6,MAX_SIDES)
	var off:=rand.randf_range(.0,TAU)
	var normal:=tangent.orthogonal()
	var base:=_point(pos,.0)
	var lean:=tangent*rand.randf_range(-.28,.28)+normal*rand.randf_range(-.32,.32)
	lean*=height
	var top:=base+Vector3(lean.x,height,lean.y)
	var tint:=Color(rand.randf_range(.24,.93),rand.randf(),.0)
	var timing:=rand.randf()
	var slab:=rand.randf_range(.56,1.1)
	var skew:=rand.randf_range(-.27,.27)
	var frac:=_progress(pos)
	var maximum:=height*1.32+.15
	var uv:=Vector2(frac,0.)
	var uv2:=Vector2(base.y,timing)
	var tone:=Color(tint.r,tint.g,clampf(maximum/2.7,0.,1.),1.)
	for k in range(_chip_at,_chip_at+n*VERTICES_PER_SIDE):
		_chip_uv[k]=uv
		_chip_uv2[k]=uv2
		_chip_tone[k]=tone
	for i in n:
		var az:=TAU*float(i)/n+off+rand.randf_range(-.17,.17)
		var offset:=(tangent*cos(az)*radius.x+normal*sin(az)*radius.y)*rand.randf_range(.76,1.16)
		var delta:=Vector3(offset.x,0,offset.y)*slab
		_base_ring[i]=base+delta*.93-Vector3.UP*maxf(.22,height*.37)
		var shoulder:=base.lerp(top,rand.randf_range(.27,.62))+delta
		_mid_ring[i]=shoulder
		_cap[i]=top+delta*rand.randf_range(.32,.92)-Vector3.UP*height*(.25+skew*sin(az)+rand.randf_range(-.11,.15))
	for i in n:
		var j:=(i+1)%n
		_face(_base_ring[i],_mid_ring[i],_base_ring[j])
		_face(_mid_ring[i],_mid_ring[j],_base_ring[j])
		_face(_mid_ring[i],_cap[i],_mid_ring[j])
		_face(_cap[i],_cap[j],_mid_ring[j])
		_face(_cap[i],top,_cap[j])
	fragment_count+=1

func _linear()->void:
	var previous:=start
	var n:=maxi(5,ceili(span*2.9))
	var shards:=n if quality>0 else (n>>1)
	_reserve(n+ceili(n/3.)*_fork_limit(3.26),shards+3*source.cells.size())
	var width:=.39
	for i in range(1,n+1):
		var progress:=float(i)/n
		var point:=start+heading*progress*span+crossway*rand.randf_range(-.19,.19)
		var radius:=rand.randf_range(.25,.49)*(1.-smoothstep(.93,1.05,progress))
		_cut(previous,point,width,radius)
		var sign_side:=1. if i%2==0 else -1.
		if i%3==1:
			var fork_dir:=heading.rotated(rand.randf_range(.58,1.56)*sign_side)
			_fork(point,fork_dir,rand.randf_range(1.,3.26),rand.randf_range(.089,.19),1 if quality>0 else 0)
		if i%2==0 or quality>0:
			var spot:=point+crossway*rand.randf_range(.22,.58)*sign_side
			_shard(spot,heading,Vector2(rand.randf_range(.14,.45),rand.randf_range(.08,.28)),rand.randf_range(.09,.31))
		previous=point
		width=radius
	for cell:Vector2i in source.cells:
		var center:Vector2=stage.battle.map.cell_to_world(cell)/SCALE
		broken_cells.append(center)
		for j in range(3):
			var p:=center+heading*(j-1)*.51+crossway*rand.randf_range(-.33,.33)
			_shard(p,heading,Vector2(rand.randf_range(.49,.85),rand.randf_range(.4,.65)),rand.randf_range(.75,1.68))
		ridge_count+=1

func sync()->void:
	if not is_instance_valid(source):return
	age=clampf(duration-source.t,.0,duration)
	fissures.set_shader_parameter("age",age)
	stones.set_shader_parameter("age",age)
	if leading:
		var progress:=clampf(age/sweep,.0,1.)
		var p:=start if echo else start+heading*span*progress
		leading.position=_point(p,.91)
		leading.light_energy=5.9*(1.-smoothstep(sweep-.02,sweep+.34,age))
		leading.visible=leading.light_energy>.03
