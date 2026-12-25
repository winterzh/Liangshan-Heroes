extends StaticBody3D
## A read-only spatial counterpart of a defense footprint. Physics and pointer
## tests use the same unscaled boxes. Movement stays on the simulation grid.
## Extents are in metres in the frontage frame of a completed local model.
## A low sill, walls, eaves and ridge have different spans. Flags, flames,
## detached work furniture and the gate's collapsible advance screen are omitted.
const PROFILES:={
	# Each row gives bottom, top, horizontal half-width/depth and optional X/Z offset.
	"hall":[[-.17,.76,4.19,2.54],[.76,3.06,3.96,2.43],[.06,.64,1.91,.52,0.,2.96],
		[2.37,3.06,1.88,.37,0.,2.77],[3.06,3.68,5.15,3.51],
		[3.68,4.01,4.93,3.20],[4.01,4.54,4.59,2.88],[4.54,4.92,4.23,2.52],
		[4.92,5.22,4.08,2.18],[5.22,5.56,3.65,1.82],[5.56,6.08,3.31,1.17],
		[6.08,6.38,2.99,.63],[6.38,6.84,2.72,.17],[6.84,7.22,2.65,.08]],
	"stockade_gate":[[-.21,.56,5.16,1.54,0.,.22],[.56,3.12,5.02,1.28],
		[3.12,3.96,5.73,1.9],[3.96,4.55,4.87,.81],[4.55,5.13,4.43,.19]],
	"gold_mine":[[-.22,.51,1.85,1.79,-.03,-.07],[.51,1.42,1.56,1.48,.05,-.05],
		[1.42,1.91,1.04,1.,.04,-.44],[1.91,2.15,.42,.55,.09,-.32]],
	"barracks":[[-.17,.47,2.77,1.92],[.47,1.77,2.47,1.72],
		[1.77,2.44,3.16,2.35],[2.44,3.05,2.51,1.48],[3.05,3.64,1.72,.36]],
	"house":[[-.16,.47,2.39,1.84,0.,.19],[.47,1.61,2.03,1.45],
		[1.61,2.32,2.76,2.06],[2.32,2.97,2.76,1.04],[2.97,3.5,2.78,.25]],
	"market":[[-.14,.84,2.02,2.22],[.84,1.5,1.76,1.55,0.,-.53],
		[1.5,2.33,1.48,.97],[2.33,3.21,2.14,1.39,-.18,.04],[3.21,3.68,1.97,.61]],
	"depot":[[-.13,1.02,2.57,1.98],[1.02,2.,2.05,1.53],
		[2.,2.75,2.22,1.35,0.,-.36],[2.75,3.39,1.28,.61,-.72,-.45]],
	"arrow_tower":[[-.18,1.85,1.16,1.18],[1.85,2.92,1.36,1.36],[2.92,3.74,1.08,1.08],
		[3.74,4.48,1.97,1.89],[4.48,5.06,1.22,.93],[5.06,5.53,.68,.22]],
	"thunder_tower":[[-.18,2.,1.32,1.32],[.19,2.16,.65,.53,0.,1.81],[2.,3.09,1.53,1.52],
		[3.09,4.09,1.22,1.22],[4.09,5.,2.21,2.12],[5.,5.51,1.37,1.03],[5.51,6.17,1.02,.36]],
	"altar_tower":[[-.19,.62,1.78,1.78],[.62,2.11,1.32,1.32],
		[2.11,3.13,2.07,2.07],[3.13,3.87,1.34,1.34],[3.87,4.62,.24,.24]],
	"caltrop_tower":[[-.17,.48,2.36,1.01],[.48,1.71,2.34,.61],[1.71,2.13,2.25,.28]]
}

var local_boxes:Array[AABB]=[]
var boxes:Array[AABB]=[]
var pieces:Array[CollisionShape3D]=[]
var envelope:=AABB()
var permitted:=false
var occupied:=false
var cell:=Vector2i.ZERO
var half:=0
var _tier:=-3
var _work_frame:=false
var _platform:=false
var _portal:=false
var _leaf_pose:=Vector2.ZERO
var _fixed_envelope:=AABB()

func _shape(low:float,high:float,w:float,d:float,x:float,z:float,k:Vector2)->void:
	var start:=Vector3(x-w,low,z-d)
	var scale_by:=Vector3(k.x,k.y,k.x)
	local_boxes.append(AABB(start*scale_by,Vector3(2.*w,high-low,2.*d)*scale_by))

func setup(site)->void:
	name="BuildingVolume"
	input_ray_pickable=false
	collision_mask=0
	collision_layer=0
	var u=site.unit
	set_meta("entity_id",u.entity_id)
	cell=u.get_meta("fcell",Vector2i((u.position/32.).floor()))
	half=int(u.get_meta("fhalf",0 if u.is_resource else 1))
	# The building node is already at floor elevation, including its plinth.
	var center:Vector2=(Vector2(cell)+Vector2(.5,.5))*2.
	position=Vector3(center.x-site.position.x,0.,center.y-site.position.z)
	rotation.y=site.house.rotation.y
	var k:Vector2=site.get_meta("shore_scale",Vector2.ONE)
	var key:String=site.key
	var rows:Array=PROFILES.get("barracks" if key=="siege_workshop" else key,[])
	_portal=key=="stockade_gate" and site.portal!=null
	var raised:float=site.house.position.y if _portal else .0
	if _portal:
		# 门洞中经常有英雄，物理拾取、头顶标记与视线需能穿透真实的开口。
		# 保留门墩、抱柱、横梁和屋盖，下面两层原实心墙由活动门扇代替。
		for side:float in [-1.,1.]:
			_shape(-.21,.56,.71,1.54,side*4.45,.22,k)
			_shape(.56,2.42,.53,1.28,side*4.49,.0,k)
			_shape(-.12,raised+.028,.233,1.485,side*3.61,-3.11,k)
		_shape(2.42,3.12+raised,5.02,1.28,.0,.0,k)
		rows=rows.slice(2)
	for row:Array in rows:
		_shape(row[0]+raised,row[1]+raised,row[2],row[3],row[4] if row.size()>4 else 0.,row[5] if row.size()>5 else 0.,k)
	if key=="siege_workshop":_shape(.03,1.59,2.33,.49,.0,2.45,k)
	if rows.is_empty():
		var bounds:AABB=site.house.mesh.get_aabb()
		var r:=float(2*half+1)
		_shape(-.1,bounds.end.y*site.house.scale.y,minf(r,bounds.size.x*site.house.scale.x*.5),
			minf(r,bounds.size.z*site.house.scale.z*.5),0.,0.,Vector2.ONE)
	if is_instance_valid(site.pad):
		local_boxes.append(global_transform.affine_inverse()*site.pad.global_transform*site.pad.mesh.get_aabb())
	refresh(site)

func _leaves(site)->void:
	var frame:=global_transform.affine_inverse()*(site.house as MeshInstance3D).global_transform
	for leaf:MeshInstance3D in site.doors:
		var placed:=frame*leaf.transform
		var piece:=leaf.mesh.get_aabb()
		# 两扇之间约 1 cm 的门缝不可成为指针穿透闭合寨门的孔洞。
		piece.size.x+=.018
		# 斜开时，整扇门的轴对齐包围盒会凭空填住三角空隙。分段仍复用已有碰撞节点。
		piece.size.x*=.25
		for i in 4:
			_append(placed*piece)
			piece.position.x+=piece.size.x

func _append(box:AABB)->void:
	var i:=boxes.size()
	if pieces.size()<=i:
		var node:=CollisionShape3D.new()
		node.name="Tier"+str(i)
		node.shape=BoxShape3D.new()
		node.disabled=true
		add_child(node)
		pieces.append(node)
	var part:=pieces[i]
	part.position=box.get_center()
	(part.shape as BoxShape3D).size=box.size
	var world:=global_transform*box
	envelope=world if i==0 else envelope.merge(world)
	boxes.append(world)

func deactivate()->void:
	permitted=false
	occupied=false
	collision_layer=0
	for p in pieces:
		if not p.disabled:p.disabled=true

func refresh(site)->void:
	var u=site.unit
	if not is_instance_valid(u) or u.hp<=0. or not u.story_outcome.is_empty() or (u.is_resource and u.res_left<=0.):
		deactivate()
		return
	var ghost:bool=u._pending_build
	var active:bool=not ghost and u.get_meta("footprint_blocked",false)
	if not ghost and not active:
		deactivate()
		return
	# Never create a tall invisible roof during construction. The top follows
	# the same cut plane as workshop.gdshader to within 4 cm.
	var tier:=-1
	if ghost:
		tier=0
	elif u.is_constructing:
		var ratio:=clampf(u.build_progress/maxf(.001,u.build_time),.0,1.)
		tier=ceili(25.*lerpf(.136,site.house.mesh.get_aabb().end.y*site.scale_hint,smoothstep(.02,.965,ratio)))
	var work_frame:bool=tier>0 and is_instance_valid(site.scaffold) and site.scaffold.visible
	var platform:bool=tier>=0 and is_instance_valid(site.plinth) and site.plinth.visible
	var pose:=Vector2(site.gate_angle,site.doors[0].rotation.z) if _portal else Vector2.ZERO
	var swing:bool=_portal and not _leaf_pose.is_equal_approx(pose)
	var rebuilt:=tier!=_tier or work_frame!=_work_frame or platform!=_platform
	if rebuilt:
		_tier=tier
		_work_frame=work_frame
		_platform=platform
		boxes.clear()
		for source in local_boxes:
			var box:=source
			if tier>=0:
				var cut:=float(tier)*.04 if tier>0 else .136
				box.size.y=minf(box.size.y,cut-box.position.y)
				if box.size.y<.01:continue
			_append(box)
		if _portal and tier<0:_fixed_envelope=envelope
		if platform:
			_append(global_transform.affine_inverse()*site.plinth.global_transform*site.plinth.mesh.get_aabb())
		if work_frame:
			_append(global_transform.affine_inverse()*site.scaffold.global_transform*site.scaffold.mesh.get_aabb())
	if _portal and tier<0 and (rebuilt or swing):
		# 仅移动门叶上的碰撞分段，不重设门楼、墙身和门柱。
		boxes.resize(local_boxes.size())
		envelope=_fixed_envelope
		_leaf_pose=pose
		_leaves(site)
	if not rebuilt and permitted and active==occupied:
		return
	permitted=true
	occupied=active
	collision_layer=1 if active else 0
	for i in pieces.size():
		pieces[i].disabled=not active or i>=boxes.size()

func hit(origin:Vector3,direction:Vector3,limit:float)->float:
	if not permitted or envelope.intersects_ray(origin,direction)==null:return INF
	var nearest:=INF
	for box in boxes:
		var point=box.intersects_ray(origin,direction)
		if point==null:continue
		var distance:float=(point-origin).dot(direction)
		if distance>=0. and distance<limit:nearest=minf(nearest,distance)
	return nearest
