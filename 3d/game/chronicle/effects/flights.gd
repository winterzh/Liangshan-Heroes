extends Node3D
## Purely presentational. Follow the simulation's existing projectile nodes, including
## those recreated by a checkpoint. Vertices are shared across every shot in the pass.
const HEAD=preload("res://chronicle/effects/flight.gdshader")
const Appearance=preload("res://chronicle/scenarios/appearance.gd")
const TAIL=preload("res://chronicle/effects/contrail.gdshader")
const LIMIT:=512
const COLORS:={"arrow":Color("ffdc94"),"boulder":Color("997a52"),"bomb":Color("ff662a"),
	"fireball":Color("ff852b"),"magic":Color("a595ff"),"gong_gold":Color("ffcb40")}
class PathSample:
	var projectile:SagaProjectile
	var past:Vector2
	var current:Vector2
	var spin:float
	var last_spin:float
	var phase:float
	var last_phase:float
	var start_height:float
	var seen:=false
	var kind:String
	var tint:Color
	var style:float
	var radius:float
	var length:float
	var after:float
	var brightness:float
	var arrow:Arrow
const Arrow=preload("res://chronicle/effects/ordinary.gd")
var host
var shafts:MultiMesh
var landings:Array[Arrow]=[]
var heads:MultiMesh
var trails:MultiMesh
var paths:Array[PathSample]=[]
var visible_count:=0

func _batch(mesh:Mesh,shade:Shader)->MultiMesh:
	var group:=MultiMeshInstance3D.new()
	group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	group.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	var batch:=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_colors=shade!=Arrow.SHADE
	batch.use_custom_data=true
	batch.mesh=mesh
	batch.instance_count=LIMIT
	batch.visible_instance_count=0
	group.multimesh=batch
	var material:=ShaderMaterial.new()
	material.shader=shade
	# 火矢和弩箭沿用原材质。这个开关只属于普通箭的实例批次。
	if shade==Arrow.SHADE:material.set_shader_parameter("ordinary_shot",true)
	group.material_override=material
	add_child(group)
	return batch

static func _taper()->ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# 一次批次里分出主尾和一条短支流。普通箭和石弹只需要主尾。
	for strip in 2:
		var sides:=8 if strip==0 else 4
		for row in 5:
			for j in sides:
				for v in [Vector2(0,0),Vector2(1,0),Vector2(0,1),Vector2(0,1),Vector2(1,0),Vector2(1,1)]:
					var uv:=Vector2((j+v.x)/sides,(row+v.y)*.2)
					var dir:=Vector3(cos(uv.x*TAU),sin(uv.x*TAU),.0)
					st.set_uv(uv+Vector2(2.*strip,0.))
					st.set_normal(dir)
					st.add_vertex(dir*(.08+.92*uv.y)+Vector3(0,0,uv.y-1.))
	st.index()
	return st.commit()

func setup(presenter)->void:
	host=presenter
	var body:=SphereMesh.new()
	body.radius=1.
	body.height=2.
	body.radial_segments=12
	body.rings=7
	heads=_batch(body,HEAD)
	trails=_batch(_taper(),TAIL)
	var source:=Arrow.MODEL.instantiate()
	var head:=source.find_child("FlightArrow",true,false) as MeshInstance3D
	shafts=_batch(head.mesh,Arrow.SHADE)
	source.free()

func track(p:SagaProjectile)->void:
	var sample:=PathSample.new()
	sample.projectile=p
	paths.append(sample)
	p.arrived.connect(_landed.bind(sample),CONNECT_ONE_SHOT)

func _landed(trail:PathSample)->void:
	if landings.size()>=LIMIT or (trail.seen and not trail.arrow):return
	var p:=trail.projectile
	if not is_instance_valid(p) or not is_instance_valid(p.target):return
	if not trail.seen and p.visual_kind()!="arrow":return
	if not host.seen(p.target.position) or not host.stage.eye.contains(p.target.position,140.):return
	if not Arrow.contact_visible(host,p.target):return
	# A restored shot can collide on the battle's first step, before this
	# presenter gets its first physics callback. No simulated step is needed.
	if not trail.seen:_enter(trail,p)
	var arrow:=trail.arrow
	arrow.landed=Engine.get_physics_frames()
	arrow.victim=p.target
	arrow.end=p.target.position
	arrow.stop=Arrow.target_at(host,p.target)
	landings.append(arrow)

# All visible shots returned in the same units for inspection. The two
# batches use different source pivots, centre and nock respectively.
func visible_transform(index:int)->Transform3D:
	if index<heads.visible_instance_count:return heads.get_instance_transform(index)
	var pose:=shafts.get_instance_transform(index-heads.visible_instance_count)
	pose.basis.z*=.5*Arrow.LENGTH
	pose.origin+=pose.basis.z
	return pose

func _enter(rec:PathSample,p:SagaProjectile)->void:
	rec.kind=p.visual_kind()
	rec.tint=COLORS.get(rec.kind,COLORS.arrow).srgb_to_linear()
	rec.past=p.position
	rec.last_phase=rec.phase
	rec.spin=p._spin
	rec.last_spin=p._spin
	rec.start_height=host.region.world(p.launch_point).y+p.launch_height
	if is_instance_valid(p.shooter) and p.shooter.is_building:
		var key:=Appearance.of(p.shooter)
		if key=="altar_tower":rec.start_height+=2.23-p.launch_height
		elif key=="caltrop_tower":rec.start_height+=1.38-p.launch_height
		if is_instance_valid(host.stage.forts):
			var site=host.stage.forts.sites.get(p.shooter.entity_id)
			if is_instance_valid(site):rec.start_height+=site.pad_rise
	rec.seen=true
	match rec.kind:
		"arrow":
			rec.arrow=Arrow.new()
			rec.arrow.release(host,p,rec.start_height,rec.tint)
		"boulder":
			rec.style=1.
			rec.radius=.41
			rec.length=.39
			rec.after=1.46
			rec.brightness=.35
		"bomb":
			rec.style=4.
			rec.radius=.236
			rec.length=.238
			rec.after=1.12
			rec.brightness=.81
		"magic":
			rec.style=3.
			rec.radius=.183
			rec.length=.395
			rec.after=2.12
			rec.brightness=.97
		"gong_gold":
			rec.style=5.
			rec.radius=.134
			rec.length=.416
			rec.after=2.18
			rec.brightness=.84
		_:
			rec.style=2.
			rec.radius=.196
			rec.length=.289
			rec.after=1.79
			rec.brightness=.88

func _physics_process(dt:float)->void:
	for i in range(landings.size()-1,-1,-1):
		if landings[i].landed<Engine.get_physics_frames():landings.remove_at(i)
	for i in range(paths.size()-1,-1,-1):
		var trail:=paths[i]
		var p:=trail.projectile
		if not is_instance_valid(p) or p.is_queued_for_deletion() or not is_instance_valid(p.target):
			paths.remove_at(i)
			continue
		trail.past=trail.current
		trail.current=p.position
		trail.last_phase=trail.phase
		trail.last_spin=trail.spin
		trail.spin=p._spin
		trail.phase=clampf(1.-p.position.distance_to(p.target.position)/maxf(p._dist0,1.),0.,1.)
		if not trail.seen:_enter(trail,p)
		if trail.arrow:trail.arrow.advance=p.speed*dt

func tick()->void:
	var count:=0
	var spheres:=0
	var mix_time:=Engine.get_physics_interpolation_fraction()
	for trail in paths:
		if not trail.seen:continue
		var p:=trail.projectile
		if not is_instance_valid(p) or p.is_queued_for_deletion() or not is_instance_valid(p.target):continue
		var point:=trail.past.lerp(trail.current,mix_time)
		if not host.seen(point) or not host.stage.eye.contains(point,140.):continue
		if trail.arrow:
			if trail.arrow.draw(host,p,mix_time,shafts,count-spheres,trails,count):count+=1
			if count==LIMIT:break
			continue
		var phase:=lerpf(trail.last_phase,trail.phase,mix_time)
		var lob:=trail.kind in ["boulder","bomb"]
		var rise:=(18.+p._dist0*.1)/16. if lob else minf(.68,p._dist0*.0026)
		var stop:Vector3=host.region.world(p.target.position,p.target.movement_profile=="water")
		stop.y+=1.19 if p.target.is_building else .86
		var at:Vector3=host.region.world(point)
		at.y=maxf(at.y+.32,lerpf(trail.start_height,stop.y,phase)+sin(PI*phase)*rise)
		var gradient:float=(stop.y-trail.start_height+PI*cos(PI*phase)*rise)*16./maxf(p._dist0,1.)
		var dir:=Vector3(p._dir.x,gradient,p._dir.y).normalized()
		var right:=Vector3.UP.cross(dir).normalized()
		if right.is_zero_approx():continue
		var axis:=Basis(right,dir.cross(right),dir)
		var zoom:=clampf(host.stage.eye.global_position.distance_to(at)/40.,.84,2.2)
		var radius:=trail.radius*zoom
		var size:=trail.length*sqrt(zoom)
		var spin:=lerpf(trail.last_spin,trail.spin,mix_time)
		var core:=axis.rotated(right,spin) if trail.kind=="boulder" else axis
		var state:=Color(trail.style,fposmod(spin,TAU),trail.brightness,1.)
		heads.set_instance_transform(spheres,Transform3D(core*Basis.from_scale(Vector3(radius,radius,size)),at))
		heads.set_instance_color(spheres,trail.tint)
		heads.set_instance_custom_data(spheres,state)
		spheres+=1
		var width:=radius*.85
		var length:=trail.after*sqrt(zoom)*smoothstep(.0,1.,phase*p._dist0/28.)
		var tail:=Transform3D(axis*Basis.from_scale(Vector3(width,width,maxf(.01,length))),at-dir*size*.54)
		trails.set_instance_transform(count,tail)
		trails.set_instance_color(count,trail.tint)
		trails.set_instance_custom_data(count,state)
		count+=1
		if count==LIMIT:break
	for arrow in landings:
		if count==LIMIT:break
		if arrow.impact(host,shafts,count-spheres,trails,count):count+=1
	if heads.visible_instance_count!=spheres:heads.visible_instance_count=spheres
	if shafts.visible_instance_count!=count-spheres:shafts.visible_instance_count=count-spheres
	if count!=visible_count:
		trails.visible_instance_count=count
		visible_count=count
