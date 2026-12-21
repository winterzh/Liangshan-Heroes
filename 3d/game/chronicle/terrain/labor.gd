extends Node3D
## Consume the displayed worker's clip after Figure.step. No animation seek,
## resource changes, state transitions or additional orders are performed.
const Approach=preload("res://chronicle/terrain/approach.gd")
const Media=preload("res://effects/battle/media.gd")
const Draft=preload("res://chronicle/terrain/defense_plan.gd")
const DEBRIS=preload("res://chronicle/terrain/chips.gdshader")
const LIMITS:=[10,31,56]
# Kind, rig-space point, contact keys at 30 Hz, furniture, reach, local top.
# Coordinates derive from the shared Ritual skin in blender/ensemble/defense_work.py.
const TASKS:={
	"FellTree":[0,Vector3(-.379,1.424,.321),[7.],"WoodTask",1.063,.824],
	"MineGold":[1,Vector3(-.379,1.387,.38),[7.],"StoneTask",.868,.372],
	"Build":[2,Vector3(-.379,1.183,.297),[9.,16.],"JoinersTask",.925,.891],
	"Repair":[3,Vector3(-.379,1.236,.173),[10.,21.],"MendingTask",.948,1.236]
}
class Job extends RefCounted:
	var clip:=""
	var prop:MeshInstance3D
	var target:=-1
	var frame:=-1.
	var seen:=0
	var born:=.0
	var angle:=.0
	var point:=Vector3.ZERO
	var base:=Vector3.INF
	var terrain:=.0

class Flecks extends RefCounted:
	var pose:=Transform3D.IDENTITY
	var time:=.0
	var data:=Color.WHITE

var stage
var land
var jobs:Dictionary={}
var bursts:Array[Flecks]=[]
var batch:MultiMesh
var now:=.0
var tick:=0
var events:Dictionary={}
var range_sq:=.0
var active_count:=0

func setup(host) -> void:
	stage=host
	land=host.region.field
	var material:=Media.paint(DEBRIS,{"sight":stage.region.geo.sight,"extent":stage.region.extent})
	var node:=Media.batch(Approach.cluster(9,0),material,LIMITS[2])
	node.name="木屑与碎石"
	node.extra_cull_margin=2.807
	add_child(node)
	batch=node.multimesh

func _station(job:Job,node:SagaUnit,where:Vector3,spec:Array) -> void:
	# Actors can legally work one cell from a tree or outside a building footprint.
	# A trestle, timber section or loose stone fills that visible reach gap.
	job.base=where
	var a:=Vector2(where.x,where.z)
	var b:=node.position/16.
	var forward:Vector2=(b-a).normalized()
	if forward.is_zero_approx():forward=Vector2.DOWN
	var contact:=a+forward*float(spec[4])
	var room:bool=a.distance_squared_to(b)>1.496*1.496
	if node.key=="gold_mine":room=a.distance_squared_to(b)>1.814*1.814
	if node.is_building and not node.is_resource:
		var spans:Vector2=Draft.SILLS.get(node.key,Vector2(2.42,2.42))
		if node.key=="hall":spans=Vector2(3.933,2.533)
		if node.key=="stockade_gate":
			spans=Vector2(1.261,4.791) if node.get_meta("liangshan_gate_id","")=="east" else Vector2(4.791,1.261)
		var offset:=(contact-b).abs()-spans
		room=maxf(offset.x,offset.y)>.046
	job.angle=atan2(forward.x,forward.y)
	job.point=Vector3(contact.x,where.y+float(spec[5]),contact.y)
	if not room:
		if job.prop:
			job.prop.hide()
			job.prop.queue_free()
			job.prop=null
		return
	job.terrain=land.ground(contact)
	var k:=clampf((job.point.y-job.terrain)/maxf(.237,spec[5]),.671,1.383)
	if not job.prop:
		job.prop=MeshInstance3D.new()
		job.prop.name=spec[3]
		job.prop.mesh=stage.region.settlement._shape(spec[3])
		# Low hand-held work surfaces must not dissolve over another
		# worker's chest silhouette. The floor material keeps fog and rain.
		job.prop.material_override=stage.region.draft.decking
		job.prop.visibility_range_end=42.
		add_child(job.prop)
		stage.region.geo.joinery.attach(job.prop,spec[3])
	job.prop.rotation.y=job.angle
	job.prop.position=Vector3(contact.x,job.terrain,contact.y)
	var compact:=int(spec[0])>=2
	job.prop.scale=Vector3(.794 if compact else 1.,k,.932 if compact else 1.)

func _strike(worker:SagaUnit,rig:Skeleton3D,job:Job,spec:Array) -> void:
	if bursts.size()>=LIMITS[stage.region.quality]:return
	var joint:=rig.find_bone("Ritual")
	if joint<0:return
	var frame:=rig.get_bone_global_pose(joint)*rig.get_bone_global_rest(joint).affine_inverse()
	var tip:Vector3=spec[1]
	var p:=rig.to_global(frame*tip)
	if not p.is_finite() or p.distance_squared_to(job.point)>1.742*1.742:return
	var xz:=Vector2(p.x,p.z)
	if stage.battle.fog and not stage.battle.is_visible_world(xz*16.):return
	var floor_y:float=land.ground(xz)
	p.y=maxf(p.y,floor_y+.024)
	var dust:=Flecks.new()
	dust.pose=Transform3D(Basis(Vector3.UP,job.angle),p)
	dust.time=now
	dust.data=Color(.0,float(spec[0]),fposmod(worker.entity_id*3.134+now*6.73,11.),p.y-floor_y)
	bursts.append(dust)
	events[job.clip]=int(events.get(job.clip,0))+1

func _finish(id:int) -> void:
	var job:Job=jobs[id]
	if job.prop:
		job.prop.hide()
		job.prop.queue_free()
	jobs.erase(id)

func begin(t:float) -> void:
	tick+=1
	now=t
	var far_m:float=[17.,29.,41.][stage.region.quality]
	range_sq=far_m*far_m

func visit(worker:SagaUnit) -> void:
	if worker.faction!=SagaUnit.FACTION_LIANG or worker.garrisoned or worker.hp<=.0 or worker._dying:return
	var figure=stage.people.get(worker.entity_id)
	if not is_instance_valid(figure) or not figure.visible or not figure.body:return
	if stage.region.camera.global_position.distance_squared_to(figure.global_position)>range_sq:return
	var clip:String=figure.body.clip
	if clip not in TASKS:return
	var spec:Array=TASKS[clip]
	var node:SagaUnit=worker._gather_node if int(spec[0])<2 else worker._build_site
	if not is_instance_valid(node) or node.is_queued_for_deletion():return
	if clip=="MineGold" and node._gold_miner!=worker:return
	if not stage.in_sight(node,true):return
	if stage.battle.fog and not stage.battle.is_visible_world(node.position):return
	var id:=worker.entity_id
	var job:Job=jobs.get(id)
	if job and (job.target!=node.entity_id or job.clip!=clip):
		_finish(id)
		job=null
	if not job:
		job=Job.new()
		job.clip=clip
		job.target=node.entity_id
		job.born=now
		jobs[id]=job
	# Later arrivals can displace a working unit by more than a metre.
	# Keep the work surface under the tool and the feet on the actual point.
	# Animation heading has precedence over the brief sideways shove, without
	# changing the order, unit's movement, animation time or hit logic.
	if job.base.distance_squared_to(figure.global_position)>.000529:
		_station(job,node,figure.global_position,spec)
	var align:=smoothstep(.0,.128,now-job.born)
	figure.heading=lerp_angle(figure.heading,job.angle,align)
	figure.body.rotation.y=figure.heading
	job.seen=tick
	if job.prop:
		var adjust:=.136*(1.-smoothstep(.0,.169,now-job.born))
		job.prop.position.y=job.terrain-adjust
	var current:float=figure.body.elapsed*30.
	if job.frame>=.0 and figure.body.rig:
		for cue:float in spec[2]:
			if (job.frame<cue or job.frame>current) and current>=cue:
				_strike(worker,figure.body.rig,job,spec)
	job.frame=current

func finish() -> void:
	for id:int in jobs.keys():
		if jobs[id].seen!=tick:_finish(id)
	active_count=0
	for j in range(bursts.size()-1,-1,-1):
		var event:=bursts[j]
		var p:=event.pose.origin
		var age:=now-event.time
		var fogged:bool=stage.battle.fog and not stage.battle.is_visible_world(Vector2(p.x,p.z)*16.)
		if age>1.176 or age<.0 or fogged:
			bursts.remove_at(j)
			continue
		event.data.r=age
		batch.set_instance_transform(active_count,event.pose)
		batch.set_instance_custom_data(active_count,event.data)
		active_count+=1
	batch.visible_instance_count=active_count

func release() -> void:
	jobs.clear()
	bursts.clear()
	stage=null
	land=null
	batch=null
