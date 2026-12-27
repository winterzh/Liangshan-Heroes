extends RefCounted
## 动作快照只保留米制几何与步号。狂暴连招会在同一物理步销毁上一招的危险区。
const Board=preload("res://chronicle/trials/level.gd")
# 与 expedition_boss._wind 的 19 步腾跃曲线一致。
const FLIGHT_STEPS:=19.
const APEX:=4.6
var serial:int
var kind:String
var index:int
var drum:int
var start:int
var due:int
var stamp:=.0
var duration:=.0
var origin:Vector3
var target:Vector3
var dir:Vector3
var side:Vector3
var deploy_dir:Vector3
var deploy_side:Vector3
var radius:float
var sector:=Vector2.ZERO
var reach:float
var seed:float
var marks:=PackedVector3Array()
var ends:=PackedVector3Array()
var radii:=PackedFloat32Array()
var wet_marks:=PackedByteArray()
var trail:=PackedByteArray()
var bases:=PackedVector3Array()
var muzzles:=PackedVector3Array()
var edge:=PackedVector4Array()
var heel:=PackedVector3Array()
var deck:bool
var origin_wet:bool
var wet:bool

static func world(p:Vector2)->Vector3:
	return Vector3(p.x+Board.OFFSET.x,.0,p.y+Board.OFFSET.y)

static func height(t:float)->float:
	return 4.*APEX*t*(1.-t)

static func free_ground(host,at:Vector3,margin:float)->bool:
	var room=host.expedition.room
	var p:=Vector2(at.x,at.z)-Board.OFFSET
	if p!=p.clamp(room.MIN_P+Vector2.ONE*margin,room.MAX_P-Vector2.ONE*margin):return false
	for wall:Rect2 in room.blocks:
		if wall.grow(margin).has_point(p):return false
	return true

static func clearance(host,mid:Vector3)->float:
	var space:=1.
	var depth:Vector3=host.eye.global_basis.z
	for hero in host.expedition.heroes:
		if hero.hp<=.0:continue
		var target:=world(hero.p)+Vector3.UP*.81
		space=minf(space,smoothstep(.24,1.78,(target-mid).slide(depth).length()))
	return .26+.74*space

static func socket(actor,bone:StringName,rest:Vector3,fallback:Vector3)->Vector3:
	if not is_instance_valid(actor) or not actor.visible or not actor.body:return fallback
	var rig:Skeleton3D=actor.body.rig
	if not is_instance_valid(rig):return fallback
	var i:=rig.find_bone(bone)
	if i<0:return fallback
	return rig.to_global(rig.get_bone_global_pose(i)*(rig.get_bone_global_rest(i).affine_inverse()*rest))

func _init(host,boss,step:int)->void:
	serial=boss._counter
	index=boss.index
	kind=boss.kind
	drum=boss.drum
	due=step+boss.left
	if boss.rush>0:due-=boss.rush_span-boss.rush
	start=due-boss.span
	origin=world(boss._origin)
	dir=Vector3(boss._aim.x,.0,boss._aim.y)
	if dir.is_zero_approx():dir=Vector3.LEFT
	side=dir.cross(Vector3.UP)
	deploy_dir=dir
	deploy_side=side
	deck=host.expedition.room.theme>=3
	origin_wet=host.wading and host.wet_steps.depth(Vector2(origin.x,origin.z))>.1
	seed=fposmod(origin.x*.33+origin.z*.71+serial*.618,1.)
	radius=boss.warnings[0].radius
	if kind=="sweep":sector=Vector2.from_angle(boss.warnings[0].angle)
	observe(host,boss)

func observe(host,boss)->void:
	if boss.rush>0:duration=boss.rush_span/30.
	if marks.size()>0 and target==world(boss._landing):return
	if kind in ["leap","mark","barrage"] and not boss._aim.is_zero_approx():
		dir=Vector3(boss._aim.x,.0,boss._aim.y)
		side=dir.cross(Vector3.UP)
	target=world(boss._landing)
	reach=target.distance_to(origin)
	wet=host.wading and host.wet_steps.depth(Vector2(target.x,target.z))>.1
	marks.clear()
	ends.clear()
	radii.clear()
	wet_marks.clear()
	for area in boss.warnings:
		marks.append(world(area.a))
		if index==2 and kind=="line":ends.append(world(area.b))
		radii.append(area.radius)
		wet_marks.append(1 if host.wading and host.wet_steps.depth(area.a+Board.OFFSET)>.1 else 0)
