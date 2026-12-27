extends Camera3D
## Camera events are the only conversion between projected interface coordinates and the map.
## Keep the simulation's existing projected coordinates for authored event hit areas.
const SCALE := 16.0
const GROUND_REACH := 365.0
const MIN_RANGE := 3.4
const MAX_RANGE := 108.0
const Shot=preload("res://scripts/shot_curve.gd")
var stage
var battle
var region
var limit := Vector2.ONE
var center := Vector2.ZERO
var focus := Vector3.ZERO
var radius := 38.
var pitch := 43.
var yaw := 16.
var baseline := 42.0
var target_radius := 38.
var framing_height := .0
var _running:=false
var _dolly:=Shot.Glide.new()
var _rejoin:=Shot.Glide.new()
var _tilt_bias:=.0
var _start_distance:=.0
var _subject:=false
var _watch_hero:SagaUnit
var _watch_key:int=KEY_NONE
var _wheel_unit:SagaUnit
var _wheel_at:=Vector2.INF
var _opening:=Vector2(Shot.WIDE,Shot.DEFAULT_YAW)
var _return_t:=-1.
var _return_from:=Vector2.ZERO
const RETURN_SECONDS:=.235
const Orbit=preload("res://chronicle/orbit79.gd")
var _orbit:=Orbit.new()
var _shake_at := 0.0
var _trauma := .0
var _recoil_axis := Vector2.RIGHT
var _hit_age := 1.
var _beat_peak := .0
var _anchor := Vector2.INF
var _top := 0.0
var _frozen := true
var _zoom_out := 1.1
var _last_pan := Vector2.ZERO
var _edges := preload("res://chronicle/edge_scroll.gd").new()
var _effect_pose := Transform3D.IDENTITY
var _effect_lens := Projection.IDENTITY
var _effect_edges := Vector3.ZERO
var _effect_planes := PackedVector4Array()
var _effect_reach := PackedFloat32Array()

func setup(host, options:Dictionary) -> void:
	stage=host
	battle=host.battle
	region=stage.region
	limit=Vector2(battle.map.w,battle.map.h)*float(GameMap.CELL)/SCALE
	center=battle.to_logic(battle.camera.position)/SCALE
	var opening:Dictionary={
		"level6":[32.8,44.0,35.5],"level7":[34.,43.,33.],"level1":[44.,45.,-33.],
		"level2":[45.,47.,35.],"level5":[52.,47.,-33.],"wind_exercise":[30.,41.,-36.],"level8":[46.,47.,-48.],
		"skirmish_ai":[44.,50.,36.],"level4":[46.,49.,36.],"shuibo_baijing":[36.,35.,19.]
	}
	var pose:Array=opening.get(battle.level.id(),[Shot.WIDE,46.,Shot.DEFAULT_YAW])
	if battle.map.has_meta("three_roads"):pose=[46.,45.,6.]
	_opening=Vector2(pose[0],pose[2])
	if battle.level.id()=="level7":center.x=35.
	if battle.level.id()=="level6":center=Vector2(68.4,39.5)
	if options.has("x"):center.x=float(options.x)
	if options.has("z"):center.y=float(options.z)
	radius=clampf(float(options.get("dist",pose[0])),MIN_RANGE,MAX_RANGE)
	pitch=clampf(float(options.get("pitch",Shot.DOWN)),.0,79.)
	yaw=float(options.get("yaw",pose[2]))
	target_radius=radius
	baseline=42.
	battle.camera.viewport_bridge=self
	battle.viewport_bridge=self
	near=0.095
	far=460.
	fov=Shot.lens(radius)
	current=true
	_frozen=false
	reframe(0.)

func strike(origin:Vector2,aim:Vector2,strength:float)->void:
	if _frozen or not Settings.camera_shake or not contains(aim) or radius>78.:return
	# 同一刀的附伤和同时围攻只保留最强的一次。拉远指挥时渐隐。
	var power:=strength*(1.-smoothstep(38.,78.,radius))
	if _hit_age<.16 and power<=_beat_peak:return
	_beat_peak=power
	_trauma=power
	_hit_age=.0
	var line:=aim-origin
	var right:=Vector3(line.x,.0,line.y)
	_recoil_axis=Vector2(right.dot(global_basis.x),right.dot(global_basis.y)).normalized()
	if _recoil_axis.is_zero_approx():_recoil_axis=Vector2.RIGHT

func _impulse(dt:float)->void:
	_shake_at+=dt
	if not Settings.camera_shake:
		_trauma=.0
		h_offset=.0
		v_offset=.0
		return
	var shake:float=battle.camera._shake*.00052*radius
	h_offset=shake*sin(_shake_at*103.)
	v_offset=shake*cos(_shake_at*77.)
	if _hit_age>.23:return
	# 沿受力方向短促回弹。振幅按剩余冲量的平方衰减，镜头中心和指令坐标不变。
	var amp:=_trauma*_trauma*.0037*2.*radius*tan(deg_to_rad(fov)*.5)*Settings.decoration_density()
	var kick:=_recoil_axis*cos(_hit_age*95.)+.31*_recoil_axis.orthogonal()*sin(_hit_age*123.)
	h_offset+=amp*kick.x
	v_offset+=amp*kick.y
	var elapsed:=dt/maxf(.1,Engine.time_scale)
	_hit_age+=elapsed
	_trauma=maxf(.0,_trauma-7.9*elapsed)

func reframe(delta:float) -> void:
	if _frozen:return
	center=center.clamp(Vector2.ZERO,limit)
	var aim:=float(region.ground(center))+Shot.height(radius)+framing_height
	_top=aim if delta<=0. else lerpf(_top,aim,1.-exp(-15.*delta))
	focus=Vector3(center.x,_top,center.y)
	var v:=deg_to_rad(pitch)
	var h:=deg_to_rad(yaw)
	var arm:=Vector3(sin(h)*cos(v),sin(v),cos(h)*cos(v))*radius
	var pos:=focus+arm
	# On an uphill, keep the lens and the path to the subject above the surface.
	pos.y=maxf(pos.y,region.ground(Vector2(pos.x,pos.z))+1.20)
	if pitch<18.:
		for i in range(1,8):
			var f:=float(i)/8.
			var probe:=focus.lerp(pos,f)
			pos.y+=maxf(.0,region.ground(Vector2(probe.x,probe.z))+.24-probe.y)/f
	global_position=pos
	look_at(focus,Vector3.UP)
	_impulse(delta)
	_last_pan=battle.to_screen(center*SCALE)
	_zoom_out=baseline/radius
	battle.camera.position=_last_pan
	battle.camera.zoom=Vector2.ONE*_zoom_out

# Double-tapping a control group should reveal a party even when a straggler
# has crossed the map. Operate on the current lens once per recall. No changes
# to membership, active hero, game-world positions, or the player's zoom.
func party_center(members:Array,average:Vector2,leader:SagaUnit)->Vector2:
	if members.size()<2 or _frozen or battle.touch_orders or battle._touch_mode:return average
	var viewport:=get_viewport().get_visible_rect().size
	var span:=tan(deg_to_rad(fov)*.5)*radius*SCALE
	var size:=Vector2(.742*viewport.x/maxf(1.,viewport.y),.54/maxf(.55,sin(deg_to_rad(pitch))))*span
	var angle:=deg_to_rad(yaw)
	var compact:=true
	var offsets:=PackedVector2Array()
	for u:SagaUnit in members:
		var offset:Vector2=(u.position-average).rotated(angle)/size
		offsets.append(offset)
		if absf(offset.x)>1. or absf(offset.y)>1.:compact=false
	if compact:return average
	# Cache the count and sum of positions per small screen-relative cell.
	# Only occupied centres compete, using their 3 by 3 neighbourhood. This
	# keeps the cost linear for whole-army groups and an isolated tie stable.
	var bins:Dictionary[Vector2i,Vector3]={}
	var priority:=Vector2i.ZERO
	for i in members.size():
		var cell:=Vector2i((offsets[i]*1.85).round())
		var u:SagaUnit=members[i]
		if u==leader:priority=cell
		var entry:Vector3=bins.get(cell,Vector3.ZERO)
		bins[cell]=entry+Vector3(u.position.x,u.position.y,1.)
	var best:=Vector3.ZERO
	var preferred:=false
	for center_cell in bins:
		var total:=Vector3.ZERO
		for dx in range(-1,2):
			for dy in range(-1,2):
				total+=bins.get(center_cell+Vector2i(dx,dy),Vector3.ZERO)
		var delta:Vector2i=(priority-center_cell).abs()
		var favored:=maxi(delta.x,delta.y)<=1
		if total.z>best.z or (total.z==best.z and favored and not preferred):
			best=total
			preferred=favored
	# Refine around the winning party without rounding its outer ranks into
	# neighbouring cells. Use the actual distances only in this last pass.
	var aim:=Vector2(best.x,best.y)/maxf(best.z,1.)
	var local:=(aim-average).rotated(angle)/size
	var count:=0
	var point:=Vector2.ZERO
	for i in offsets.size():
		var delta:=(offsets[i]-local).abs()
		if maxf(delta.x,delta.y)<=1.:
			count+=1
			point+=members[i].position
	return point/float(count) if count>=int(best.z) and count>0 else aim

func goto_legacy(iso:Vector2,zoom:float) -> void:
	if _frozen:return
	_release_anchor()
	_return_t=-1.
	var pos:Vector2=battle.to_logic(iso)/SCALE
	if not pos.is_finite():return
	center=pos
	if absf(zoom-_zoom_out)>.0001:
		target_radius=clampf(baseline/maxf(.15,zoom),MIN_RANGE,MAX_RANGE)
		radius=target_radius
		_running=false
		pitch=Shot.elevation(radius)
		fov=Shot.lens(radius)
	reframe(0.)

func pixel(p:Vector2,up:=0.,water:=false) -> Vector2:
	var point:Vector3=region.world(p,water)
	point.y+=up
	if is_position_behind(point):return Vector2(-65535,-65535)
	return unproject_position(point)

# The pennant is a screen-space diamond. Units, terrain height and the hidden
# isometric presentation must never shift its clickable silhouette.
const FLAG_RISE:=Vector2(0,33)
func story_press(at:Vector2,pick:bool)->String:
	if _frozen or not is_instance_valid(stage.marks):return ""
	return stage.marks.story.point_key(stage.marks,at,pick)


func story_release(at:Vector2,down:String)->void:
	if not _frozen and is_instance_valid(stage.marks):
		stage.marks.story.release(stage.marks,at,down)


func pennant_distance(p:Vector2,cursor:Vector2)->float:
	if not cursor.is_finite() or not is_instance_valid(stage.marks) or not stage.layer.visible:return INF
	var base:=pixel(p,.1)
	var visible_rect:=get_viewport().get_visible_rect()
	visible_rect.size.y-=RTSCamera.PANEL_H
	if not visible_rect.has_point(base) or not visible_rect.has_point(cursor):return INF
	var local:=cursor-(base-FLAG_RISE)
	# A touch can land on the rim of the floating marker. Distance still
	# picks the nearest eligible flag, and ally selection remains higher priority.
	if battle.touch_orders and local.length_squared()<=32.*32.:return local.length_squared()
	if absf(local.x)+absf(local.y)<=19.:return local.length_squared()
	if absf(local.x)<=5. and local.y>=0. and local.y<=FLAG_RISE.y:return local.length_squared()
	return INF

func unit_anchor(u) -> Vector3:
	if is_instance_valid(stage.props) and stage.props.handles(u):
		return stage.props.anchor(u)
	return region.world(u.position,u.movement_profile=="water")

func project_unit(u,up:=.0) -> Vector2:
	var point:=unit_anchor(u)
	point.y+=up
	if is_position_behind(point):return Vector2(-65535,-65535)
	return unproject_position(point)

# The GLB, rings, desktop picker and marquee share this interpolated foot.
# Orders still refer to the selected actor and its current simulation position.
func display_anchor(u) -> Vector3:
	if u.movement_profile=="water":
		if is_instance_valid(stage.forts):
			var hull:Node3D=stage.forts.hull(u)
			if hull:return Vector3(hull.global_position.x,0.,hull.global_position.z)
	elif not u.is_resource:
		var fig=stage.people.get(u.entity_id)
		if is_instance_valid(fig) and fig.u==u and fig.visible:return fig.position
		if is_instance_valid(stage.beasts):
			var entry=stage.beasts.herd.get(u.entity_id)
			if entry and entry.u==u and entry.sight:return entry.model.position
		if is_instance_valid(stage.forts) and battle.options.has("scenario_data"):
			var ship:Node3D=stage.forts.hull(u)
			if ship:return ship.get_parent_node_3d().global_position
	return unit_anchor(u)

func display_pixel(u,up:=.0) -> Vector2:
	var point:=display_anchor(u)
	point.y+=up
	if is_position_behind(point):return Vector2(-65535,-65535)
	return unproject_position(point)

func meters_to_pixels(m:float,at:Vector3) -> float:
	var d:=maxf(.1,(at-global_position).dot(-global_basis.z))
	return m*get_viewport().get_visible_rect().size.y/(2.*tan(deg_to_rad(fov)*.5)*d)

func intersect(screen:Vector2) -> Vector2:
	# Intersect the projected ray against the same sampled elevations as units.
	# Bracketing the first crossing also works with cliffs and a shallow pitch.
	var origin:=project_ray_origin(screen)
	var ray:=project_ray_normal(screen)
	var ray_y:=-ray.y
	if ray_y<=.0001:return (center+Vector2(ray.x,ray.z)*160.)*SCALE
	var dir:=Vector2(ray.x,ray.z)
	var start:=Vector2(origin.x,origin.z)
	var top:=minf(GROUND_REACH,maxf(.1,(origin.y+2.)/ray_y))
	var prev:=maxf(0.,(origin.y-16.)/ray_y)
	var step:=clampf(top*.022,.38,2.4)
	var d:=minf(top,prev+step)
	while d<top and origin.y-d*ray_y>region.ground(start+dir*d):
		prev=d
		d=minf(top,d+step)
	for n in 11:
		var mid:=(prev+d)*.5
		if origin.y-mid*ray_y>region.ground(start+dir*mid):prev=mid
		else:d=mid
	return (start+dir*d)*SCALE

# intersect() must still return finite corners for the minimap when the
# horizon is visible. Only a ray which reached the surface can issue orders.
# Reuse the sampled point rather than marching the ray a second time.
func ground_reached(screen:Vector2,point:Vector2) -> bool:
	var ray:=project_ray_normal(screen)
	if ray.y>=-.0001:return false
	var bottom:=project_ray_origin(screen).y+ray.y*GROUND_REACH
	# Water orders hit the surface, not the bottom of a submerged channel.
	return bottom<=0. or bottom<=region.ground(point/SCALE)

func footprint() -> PackedVector2Array:
	var size:=get_viewport().get_visible_rect().size
	var bottom:=size.y-RTSCamera.PANEL_H
	var out:=PackedVector2Array()
	for p in [Vector2(0,10),Vector2(size.x,10),Vector2(size.x,bottom),Vector2(0,bottom)]:
		out.append(intersect(p))
	return out

func contains(p:Vector2,padding:=0.) -> bool:
	var viewport_size:=get_viewport().get_visible_rect().size
	viewport_size.y-=RTSCamera.PANEL_H
	return Rect2(Vector2.ZERO,viewport_size).grow(padding).has_point(pixel(p,.75))

# 镜头摇动、同帧拖动、界面折叠都可能改变边界。只复用投影和画面边界均未变化的裁剪面。
func _effect_frustum(padding:float,full_frame:=false)->void:
	var pose:=get_camera_transform()
	var lens:=get_camera_projection()
	var viewport:=get_viewport().get_visible_rect().size.max(Vector2.ONE)
	var panel:=RTSCamera.PANEL_H if not full_frame and is_instance_valid(stage) and is_instance_valid(stage.layer) and stage.layer.visible else .0
	var edges:=Vector3(1.+2.*padding/viewport.x,1.+2.*padding/viewport.y,1.+2.*(padding-panel)/viewport.y)
	if edges==_effect_edges and pose==_effect_pose and lens==_effect_lens:return
	_effect_edges=edges
	_effect_pose=pose
	_effect_lens=lens
	var clip:=lens*Projection(pose.affine_inverse())
	var x:=Vector4(clip.x.x,clip.y.x,clip.z.x,clip.w.x)
	var y:=Vector4(clip.x.y,clip.y.y,clip.z.y,clip.w.y)
	var w:=Vector4(clip.x.w,clip.y.w,clip.z.w,clip.w.w)
	var forward:=-pose.basis.z
	var depth:=Vector4(forward.x,forward.y,forward.z,-forward.dot(pose.origin))
	# 每个半空间的内侧取正。近远面用相机米制深度，镜头后方的端点无需投影到像素。
	_effect_planes=PackedVector4Array([
		w*edges.x+x, w*edges.x-x, w*edges.y-y, w*edges.z+y,
		depth-Vector4(0.,0.,0.,near), Vector4(0.,0.,0.,far)-depth,
	])
	_effect_reach.resize(_effect_planes.size())
	for i in _effect_planes.size():
		var plane:=_effect_planes[i]
		_effect_reach[i]=sqrt(plane.x*plane.x+plane.z*plane.z)

# a、b 为世界米坐标。圆形传两次圆心，线形传两端。extent 是地面半径，height 是上方高度。
# 只有 padding 用屏幕像素。逐面扩大视锥后裁剪整段，即使两端同时出框也能保留中段。
func contains_effect(a:Vector3,b:Vector3,extent:float,padding:=.0,height:=2.4)->bool:
	if not a.is_finite() or not b.is_finite():return false
	_effect_frustum(maxf(.0,padding))
	return _swept_inside(a,b,extent,height,maxf(.0,height))

# 将两端的竖直柱体作凸包。技能带两端等高；日影从身高逐渐收至地面，
# 只保留可能给画面投影的一侧，不向背光、向光两边同时扩大剔除范围。
func _swept_inside(a:Vector3,b:Vector3,extent:float,height:float,end_height:float)->bool:
	var start:=Vector4(a.x,a.y,a.z,1.)
	var end:=Vector4(b.x,b.y,b.z,1.)
	var point:=a==b
	var reach:=maxf(.0,extent)
	var above:=maxf(.0,height)
	var below:=minf(1.5,reach*.15) # 地面印纹随坡面起伏，圆心两侧的地面可能稍低。
	var enter:=.0
	var leave:=1.
	for i in _effect_planes.size():
		var plane:=_effect_planes[i]
		var margin:=reach*_effect_reach[i]+.0001
		var first:=plane.dot(start)+margin+maxf(plane.y*above,-plane.y*below)
		if point:
			if first<.0:return false
			continue
		var last:=plane.dot(end)+margin+maxf(plane.y*end_height,-plane.y*below)
		if first<.0:
			if last<.0:return false
			enter=maxf(enter,first/(first-last))
		elif last<.0:
			leave=minf(leave,first/(first-last))
		if enter>leave:return false
	return true

# 仅在阵营、迷雾、隐身许可后调用。底栏不是整块遮板，不能拿鼠标命中区来
# 剔除投影。镜头边缘的骑手和马匹共用这个结果，中心的部队仍走原有快速路径。
func contains_actor(at:Vector3,u:SagaUnit,animal:=false)->bool:
	if not at.is_finite():return false
	var target:=at+Vector3.UP*.75
	var viewport:=get_viewport().get_visible_rect().size
	if not is_position_behind(target):
		var area:=Rect2(Vector2.ZERO,viewport-Vector2.DOWN*RTSCamera.PANEL_H)
		if area.grow(120. if animal else 126.).has_point(unproject_position(target)):return true
	var sun:DirectionalLight3D=region.sun
	var relative:=global_position-at
	var depth:=relative.dot(global_basis.z)
	# 远景与背镜单位先按米制深度排除。投影只可能落在当前太阳阴影分区内。
	var limit_m:=sun.directional_shadow_max_distance if sun and sun.shadow_enabled else .0
	var large:=animal or u.is_cavalry or u.has_meta(&"trial_giant")
	var allowance:=23. if large else 14.
	if depth< -allowance or depth>maxf(36.,limit_m+allowance):return false
	# 隐在画面两侧、远离太阳投影范围的整排单位不需要取地形或查询坐骑。
	var half_y:=maxf(.0,depth+allowance)*tan(deg_to_rad(fov)*.5)
	if absf(relative.dot(global_basis.y))>half_y+allowance:return false
	if absf(relative.dot(global_basis.x))>half_y*viewport.x/maxf(1.,viewport.y)+allowance:return false
	var size:Vector2=stage.dimensions(u) if large else (Vector2(.52,2.) if u.is_hero else Vector2(.42,1.75))
	var reach:=size.x*(2.1 if large else 1.64)
	var tall:=size.y+(.41 if large else .32)
	if not animal:
		# 只读已有武器信息。_weapon_kind() 会写回战斗缓存。
		var pole:=u._weapon in [SagaUnit.WK.SPEAR,SagaUnit.WK.IRON_STAFF] or (not u.is_ranged and u.atk_range>=28.)
		if pole:tall+=.61
		if u._lunge>.0 or u._cast_t>.0:
			reach=maxf(reach,2.16 if pole else 1.3)
		elif pole:reach=maxf(reach,1.18)
	_effect_frustum(7.,true)
	if _swept_inside(at,at,reach,tall,tall):return true
	if limit_m<=.0 or depth>limit_m+allowance or not sun.visible:return false
	var toward:=sun.global_basis.z
	if toward.y<.08:return false
	var down:=-toward/toward.y
	var head:=at+Vector3.UP*tall
	# 地面先按原高度估计，再沿斜射线向坡下延长。岸边、台上和船头都从真实站位投影。
	var tip:=head+down*tall
	# 先以水下浅坡为最远可能受影面。只有光线方向命中视口时才采样地形。
	var long_tip:=tip+down*maxf(.5,tip.y+1.2)
	if not _swept_inside(at,long_tip,reach,tall,.27):return false
	# 第一处采样仍在斜坡上方时，向下游再取样。连续下坡尚无交点就保留
	# 已通过裁剪的长影上界，避免沿坡移动时下半段影子先于脚点消失。
	for i in 3:
		var drop:=tip.y-float(region.ground(Vector2(tip.x,tip.z)))
		if drop<.09:
			tip+=down*(.27+maxf(.0,drop))
			break
		tip=long_tip if i==2 else tip+down*drop
	if minf(depth,(global_position-tip).dot(global_basis.z))>limit_m+reach:return false
	return _swept_inside(at,tip,reach,tall,.27)

func pick(screen:Vector2,ground_point:Vector2) -> Vector2:
	var actor:=pick_actor(screen)
	return actor.position if actor else ground_point

func refresh_building(unit:SagaUnit)->void:
	if _frozen or not is_instance_valid(stage) or not is_instance_valid(stage.forts):return
	var site=stage.forts.sites.get(unit.entity_id)
	if site and site.unit==unit:site.refresh_solid()

# StaticBody3D does not need an unsafe direct-space query during mouse input.
# These boxes are also the source of its CollisionShape3D children. The relief
# mask deliberately lets a visible selected soldier show through the roof.
func _building_pick(start:Vector3,ray:Vector3)->Dictionary:
	var nearest:=INF
	var waiting:=INF
	var front:SagaUnit
	var plan:SagaUnit
	for site in stage.forts.sites.values():
		if not site.solid or not site.solid.permitted or site.blocked or not site.house.is_visible_in_tree():continue
		var u:SagaUnit=site.unit
		if not is_instance_valid(u) or u.hp<=0. or not stage.in_sight(u,true):continue
		var t:float=site.solid.hit(start,ray,far)
		if t>=nearest or t<near:continue
		if region.sightlines.hides(start+ray*t):continue
		if site.solid.occupied:
			nearest=t
			front=u
		elif t<waiting:
			waiting=t
			plan=u
	return {"front":front,"depth":nearest,"plan":plan if waiting<nearest else null}

func desktop_box_hit(rect:Rect2,u:SagaUnit)->bool:
	# Use the visible body axis, without the expanded click radius. A narrow
	# horizontal selection may cross a waist without including either end.
	if not stage.in_sight(u,true):return false
	var bottom:=display_anchor(u)
	var depth:float=(bottom-global_position).dot(-global_basis.z)
	var front:=near+.03
	if depth<=front or depth>far:return false
	var dimensions:Vector2=stage.dimensions(u)
	var top:=bottom+Vector3.UP*dimensions.y
	var head:float=(top-global_position).dot(-global_basis.z)
	if head<=front:top=bottom.lerp(top,(depth-front)/(depth-head))
	var a:=unproject_position(bottom)
	var b:=unproject_position(top)
	if not a.is_finite() or not b.is_finite():return false
	if rect.has_point(a) or rect.has_point(b):return true
	# Include the right and bottom strokes too. Clipping the parameter range
	# handles slanted projections and zero-width drags without extrapolation.
	var enter:=.0
	var leave:=1.
	for axis in 2:
		if maxf(a[axis],b[axis])<rect.position[axis] or minf(a[axis],b[axis])>rect.end[axis]:return false
		var d:float=b[axis]-a[axis]
		if d==.0:continue
		var first:float=(rect.position[axis]-a[axis])/d
		var last:float=(rect.end[axis]-a[axis])/d
		enter=maxf(enter,minf(first,last))
		leave=minf(leave,maxf(first,last))
		if leave<enter:return false
	return true

func pick_actor(screen:Vector2) -> SagaUnit:
	# Test projected capsules first. A roof must never swallow the soldier in front of it.
	var best_score:=INF
	var best:SagaUnit
	var forward:Vector3=-global_basis.z
	var origin:=global_position
	var front:=near+.03
	var height:=get_viewport().get_visible_rect().size.y
	var max_width:=height*.21
	var aperture:=2.*tan(deg_to_rad(fov)*.5)
	var min_width:=8.
	var desktop:bool=not battle._touch_mode
	if battle.touch_orders and battle._touch_mode:
		min_width=22. if preload("res://scripts/touch_shell.gd").phone() else 17.
	var defense:bool=(region.field.defense or region.field.exercise_shore!=null) and is_instance_valid(stage.forts)
	var start:=project_ray_origin(screen)
	var ray:=project_ray_normal(screen)
	var structures:=_building_pick(start,ray) if defense else {}
	var obstacle:float=structures.get("depth",INF)
	# A vertical capsule's entire axis lies at the same distance from the
	# vertical plane through the cursor ray. Looking down, every visible
	# point is at most as deep as the foot. The widest permitted screen
	# radius at that depth is a conservative bound, even for a tall roof.
	var side:=Vector3.ZERO
	if desktop and not battle.touch_orders and projection==PROJECTION_PERSPECTIVE \
			and keep_aspect==KEEP_HEIGHT and forward.y<=0. and height>=1.:
		side=ray.cross(Vector3.UP).normalized()
	# Shake translates the rendered camera parallel to its image plane.
	var margin:=.025+absf(h_offset)+absf(v_offset)
	var per_pixel:=aperture/maxf(1.,height)
	var widest:float=max_width*per_pixel
	for u:SagaUnit in battle.units:
		if not is_instance_valid(u) or u.hp<=0. or u.garrisoned:continue
		if defense and u.is_building and (not u.is_resource or u.key=="gold_mine") and not u.is_captive:continue
		if not stage.in_sight(u,true):continue
		# 触屏平时沿用原命中范围。平推时人物还没到判定终点，
		# 手指和鼠标都要能点中画面上正在滑动的身体。
		var use_foot:bool=desktop or stage.stampede.tracks.has(u.entity_id)
		var bottom:Vector3=display_anchor(u) if use_foot else region.world(u.position,u.movement_profile=="water")
		# Projecting across the camera plane sends the roof through the opposite side
		# of the viewport. Clip in view depth first, then measure the visible segment.
		var offset:=bottom-origin
		var foot_depth:=offset.dot(forward)
		if foot_depth<=front or foot_depth>far:continue
		var separation:=absf(side.dot(offset))
		if separation>foot_depth*widest+margin:continue
		var dims:Vector2=stage.dimensions(u)
		var w:=clampf(dims.x*height/(aperture*maxf(.1,foot_depth)),min_width,max_width)
		if separation>foot_depth*per_pixel*w+margin:continue
		var top:=bottom+Vector3.UP*dims.y
		var top_depth:float=(top-origin).dot(forward)
		if top_depth<=front:
			top=bottom.lerp(top,(foot_depth-front)/(foot_depth-top_depth))
		var a:=unproject_position(bottom)
		var b:=unproject_position(top)
		if not a.is_finite() or not b.is_finite():continue
		if not Rect2(a,b-a).abs().grow(w+.01).has_point(screen):continue
		var q:=Geometry2D.get_closest_point_to_segment(screen,a,b)
		var dist:=screen.distance_squared_to(q)
		if dist>w*w:continue
		if obstacle<INF:
			# Compare depths along this ray, not distance from the feet. A
			# projected capsule behind a wall may have zero screen-space error.
			var closest:=Geometry3D.get_closest_points_between_segments(start,start+ray*far,bottom,top)
			var lateral:=closest[0].distance_squared_to(closest[1])
			if lateral>dims.x*dims.x:continue
			var depth:float=(closest[0]-start).dot(ray)-sqrt(maxf(.0,dims.x*dims.x-lateral))
			if depth>=obstacle:continue
		# 两名士兵交错时，别让后排脚尖抢走前排躯干上的点击。
		# 保持胶囊宽度、墙体深度与建筑底座不变，距离相近时偏向躯干中心。
		var score:=dist/(w*w)
		if u.is_resource or u.is_building:
			score+=screen.distance_to(a)*.0012+.85
		else:
			score+=minf(.075,screen.distance_to(a.lerp(b,.5))*.0012)
		if score<best_score:
			best_score=score
			best=u
	if best:return best
	if not defense:return null
	return structures.plan if structures.plan else structures.front

func to_order(screen:Vector2,snap:=false) -> Vector2:
	var hit:=intersect(screen)
	if snap:hit=pick(screen,hit)
	return battle.to_screen(hit)

# A quick double F-key centres once. Keep the second press down to watch that
# hero. An explicit change of view always returns the camera to the player.
func watch_recalled(hero:SagaUnit,code:int)->void:
	if _frozen or battle._touch_mode or battle.touch_orders:return
	_orbit.stop()
	_release_anchor()
	_running=false
	target_radius=radius
	_watch_hero=hero
	_watch_key=code

func _stop_watch()->void:
	_watch_hero=null
	_watch_key=KEY_NONE

func _watch_step()->void:
	if _watch_key==KEY_NONE:return
	var unit:=_watch_hero
	if not is_instance_valid(unit) or unit.is_queued_for_deletion() or unit.hp<=0. or unit.garrisoned or not unit.story_outcome.is_empty() \
			or battle.sealed or battle.phase not in [battle.Phase.DEPLOY,battle.Phase.FIGHT] or get_tree().paused \
			or battle.selection.size()!=1 or battle.selection[0]!=unit or battle._touch_mode or not stage.in_sight(unit,true):
		_stop_watch()
		return
	var anchor:=display_anchor(unit)
	center=Vector2(anchor.x,anchor.z)
	battle.camera.hold_manual_view()

func _release_anchor()->void:
	_stop_watch()
	_anchor=Vector2.INF
	_subject=false
	_wheel_unit=null
	_wheel_at=Vector2.INF

func _wheel_valid()->bool:
	return is_instance_valid(_wheel_unit) and not _wheel_unit.is_queued_for_deletion() and _wheel_unit.hp>.0 \
			and stage.in_sight(_wheel_unit,true)

func _observe_wheel()->void:
	# Only the continuous wheel gesture may follow a soldier. Never move the lens
	# with a newly hidden target, a corpse, or a building behind the pawn.
	if not _wheel_valid():
		_release_anchor()
		return
	var p:=display_anchor(_wheel_unit)
	_anchor=Vector2(p.x,p.z).clamp(Vector2.ZERO,limit)

func _pan(amount:Vector2) -> void:
	_release_anchor()
	battle.camera.hold_manual_view()
	center+=amount.rotated(-deg_to_rad(yaw))

# Displacements are in canvas units. Use the battle lens and yaw instead of
# interpreting a finger drag as a displacement in the old isometric plane.
func pan_fingers(relative:Vector2)->void:
	if _frozen or relative.is_zero_approx():return
	var height:=maxf(1.,get_viewport().get_visible_rect().size.y)
	var meters:=2.*tan(deg_to_rad(fov)*.5)*radius/height
	var along:=maxf(.55,sin(deg_to_rad(pitch)))
	_pan(-Vector2(relative.x,relative.y/along)*meters*Settings.cam_speed)
	reframe(.0)

func _travel(to:float)->void:
	_stop_watch()
	battle.camera.hold_manual_view()
	if _return_t>=.0:
		_running=false
		_return_t=-1.
	var goal:=clampf(to,MIN_RANGE,MAX_RANGE)
	# Retarget from the current pose. A reversed wheel gesture can move the
	# destination back through the original distance while still in flight.
	if not _running:
		_dolly.reset()
		_rejoin.reset()
	if not _running or target_radius!=goal:
		_running=true
		_start_distance=radius
		_tilt_bias=pitch-Shot.elevation(radius)
	target_radius=goal

func zoom_about(point:Vector2,amount:float) -> void:
	# At the horizon a ground ray can land behind the visible combatant. Keep a
	# picked person's feet as the anchor, otherwise use the camera focal plane.
	var goal:=clampf(target_radius*exp(-.161*amount*Settings.zoom_sens),MIN_RANGE,MAX_RANGE)
	if goal==target_radius:return
	if amount>0.:
		var desktop:bool=not battle.touch_orders
		var locked:=desktop and _running and _wheel_at.distance_squared_to(point)<=144. and _wheel_valid()
		var target:SagaUnit=_wheel_unit if locked else pick_actor(point)
		if target and not target.is_building and not target.is_resource:
			_subject=true
			if desktop:
				_wheel_unit=target
				if not locked:_wheel_at=point
				_observe_wheel()
			else:
				_anchor=target.position/SCALE
		elif desktop or not (_running and _anchor.is_finite() and _subject):
			_release_anchor()
			var focus_plane:=project_position(point,radius)
			var probe:=Vector2(focus_plane.x,focus_plane.z)
			if pitch>24.:
				var off:=intersect(point)/SCALE-intersect(get_viewport().get_visible_rect().get_center())/SCALE
				probe=center+off.limit_length(radius*.98)
			_anchor=probe.clamp(Vector2.ZERO,limit)
	else:
		_release_anchor()
	_travel(goal)

func _key_zoom(amount:float)->void:
	_release_anchor()
	_travel(target_radius*exp(-1.6*amount*Settings.zoom_sens))

func _restore_lens()->void:
	# 只恢复开局的镜头，不召回出生点或读档时保存的观察位置。
	_orbit.stop()
	_release_anchor()
	_travel(_opening.x)
	_return_from=Vector2(pitch,yaw)
	_return_t=.0

func _can_orbit(window:Window)->bool:
	if _frozen or battle.sealed or battle.touch_orders or battle._touch_mode or get_tree().paused \
			or battle.phase not in [battle.Phase.DEPLOY,battle.Phase.FIGHT] \
			or not window.has_focus() or not window.visible or window.mode==Window.MODE_MINIMIZED:
		return false
	if battle.hud._pause_root and battle.hud._pause_root.is_visible_in_tree():return false
	var owner_control:=get_viewport().gui_get_focus_owner()
	return not (owner_control is LineEdit or owner_control is TextEdit)

func _orbit_press(event:InputEventKey)->bool:
	var code:int=Orbit.code(event)
	if code not in Orbit.KEYS or event.shift_pressed or not _can_orbit(get_window()):return false
	# 逻辑键与美式物理键位可能不同。玩家自订的战斗操作始终优先。
	var bindings:=Settings.keybinds.values()
	if code in bindings or event.keycode in bindings:return false
	if code==KEY_BACKSLASH:
		_restore_lens()
		return true
	if code==_orbit.held:return true
	_release_anchor()
	battle.camera.hold_manual_view()
	if _return_t>=.0:
		_return_t=-1.
		target_radius=radius
		_running=false
	_orbit.press(code,yaw)
	return true

func _orbit_tick(delta:float,window:Window)->void:
	if not _orbit.active():return
	if not _can_orbit(window) or Input.is_key_pressed(KEY_CTRL) or Input.is_key_pressed(KEY_ALT) or Input.is_key_pressed(KEY_META):
		_orbit.stop()
		return
	battle.camera.hold_manual_view()
	yaw=_orbit.advance(yaw,delta)

func _notification(what:int) -> void:
	if what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_PAUSED]:
		_orbit.stop()
		_release_anchor()
		_edges.reset()
	elif what in [NOTIFICATION_WM_WINDOW_FOCUS_IN,NOTIFICATION_APPLICATION_FOCUS_IN,NOTIFICATION_UNPAUSED]:
		_edges.reset()

func _input(event:InputEvent) -> void:
	# 在 GUI 接管键盘前先收放键，切换焦点时不让环绕卡住。
	if event is InputEventKey and not event.pressed:_orbit.release(event)
	if _watch_key!=KEY_NONE and event is InputEventKey and not event.pressed and event.keycode==_watch_key:_stop_watch()
	if _frozen or battle.sealed:return
	if event is InputEventMouseMotion:
		_edges.motion(event,get_viewport().get_visible_rect())

func _unhandled_input(event:InputEvent) -> void:
	if _frozen or battle.sealed or battle.phase in [battle.Phase.INTRO,battle.Phase.END]:return
	if DesktopHost.mac and (event is InputEventMagnifyGesture or event is InputEventPanGesture):
		if not _can_orbit(get_window()) or battle._dragging or get_viewport().gui_is_dragging():return
		if preload("res://chronicle/edge_scroll.gd").interactive(get_viewport().gui_get_hovered_control()):return
		_edges.reset()
		if event is InputEventMagnifyGesture:
			# 对数步长与滚轮运镜的指数曲线互逆，令变焦围绕光标和当前英雄展开。
			zoom_about(event.position,log(DesktopHost.magnification(event))/.161)
		else:
			pan_fingers(DesktopHost.pan_delta(event))
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			var scale_by:float=event.factor if event.factor>.0 else 1.
			zoom_about(event.position,scale_by if event.button_index==MOUSE_BUTTON_WHEEL_UP else -scale_by)
		else:return
		get_viewport().set_input_as_handled()
	if event is InputEventKey and event.pressed and not event.echo and not (event.ctrl_pressed or event.alt_pressed or event.meta_pressed):
		if _orbit_press(event):
			get_viewport().set_input_as_handled()
			return
		if event.keycode in [KEY_EQUAL,KEY_PLUS,KEY_KP_ADD,KEY_MINUS,KEY_KP_SUBTRACT] and event.keycode not in Settings.keybinds.values():
			_key_zoom(-.04 if event.keycode in [KEY_MINUS,KEY_KP_SUBTRACT] else .04)
			get_viewport().set_input_as_handled()
			return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_END and not Settings.keybinds.values().has(KEY_END):
		_restore_lens()
		get_viewport().set_input_as_handled()

func _edge_enabled() -> bool:
	if not Settings.edge_scroll or battle._dragging or battle._touch_mode or get_viewport().gui_is_dragging() \
			or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_mouse_button_pressed(MOUSE_BUTTON_MIDDLE) \
			or Input.is_key_pressed(KEY_ALT) or Input.is_key_pressed(KEY_META):
		return false
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):return true
	# Only an intentional turn from open ground can pan under a held right button.
	var guide = battle._hold_move
	return guide != null and guide.active and guide.valid(battle) \
		and not battle.hud.covers_order_point(guide.anchor) and not battle.hud.covers_order_point(guide.pointer)

func _edge_velocity(window:Window) -> Vector2:
	var vp:=get_viewport()
	var guide = battle._hold_move
	if guide==null or not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		return _edges.poll(window,vp)
	# Use the command's in-window pointer, never the desktop beyond the client.
	# A fast sweep can finish before the hold timer expires. Seed with the press
	# so a pointer already resting at the edge needs no second motion event.
	var client:=Rect2(Vector2.ZERO,Vector2(window.size))
	var canvas:=vp.get_visible_rect().size
	var to_client:=vp.get_final_transform()
	var pixel:Vector2=to_client*guide.pointer
	if not client.has_point(pixel):return Vector2.ZERO
	_edges.direction(to_client*guide.anchor,client,canvas)
	return _edges.velocity(pixel,client,canvas)

func _apply_pan(keys:Vector2,edge:Vector2,delta:float) -> void:
	# 键盘方向优先，鼠标与自动镜头共用原有手动接管计时器。
	var direction:=keys if keys!=Vector2.ZERO else edge
	if direction.length_squared()>.001:
		# Meter speed follows the visible span even at eye level. The old 11 m/s
		# floor crossed almost three screen widths per second in close-up.
		_pan(direction.limit_length(1.)*(radius*.79)*Settings.cam_speed*delta)

func tick(dt:float) -> void:
	if _frozen:return
	var delta:=minf(.1,dt/maxf(Engine.time_scale,.1))
	if battle.camera.position!=_last_pan or absf(battle.camera.zoom.x-_zoom_out)>.0001:
		goto_legacy(battle.camera.position,battle.camera.zoom.x)
	var window:=get_window()
	_orbit_tick(delta,window)
	if not battle.sealed and not get_tree().paused and battle.phase in [battle.Phase.DEPLOY,battle.Phase.FIGHT] \
			and window.has_focus() and window.visible and window.mode!=Window.MODE_MINIMIZED:
		if not (Input.is_key_pressed(KEY_CTRL) or Input.is_key_pressed(KEY_ALT) or Input.is_key_pressed(KEY_META) or get_viewport().gui_get_focus_owner() is LineEdit):
			var closer:=Input.is_key_pressed(KEY_EQUAL) or Input.is_key_pressed(KEY_KP_ADD)
			var farther:=Input.is_key_pressed(KEY_MINUS) or Input.is_key_pressed(KEY_KP_SUBTRACT)
			if closer!=farther:_key_zoom(delta if closer else -delta)
		var direction:=Vector2.ZERO if get_viewport().gui_get_focus_owner() is LineEdit else Vector2(float(Input.is_key_pressed(KEY_RIGHT))-float(Input.is_key_pressed(KEY_LEFT)),
				float(Input.is_key_pressed(KEY_DOWN))-float(Input.is_key_pressed(KEY_UP)))
		var edge:=Vector2.ZERO
		if _edge_enabled():
			edge=_edge_velocity(window)
		else:
			_edges.reset()
		_apply_pan(direction,edge,delta)
	else:
		_edges.reset()
	if _running:
		var old:=radius
		if battle.touch_orders:
			# Direct contact keeps the pinch path. The wheel acceleration is for
			# discrete PC notches, not a second low-pass on top of finger motion.
			radius=Shot.damp(radius,target_radius,delta)
			var span:=absf(_start_distance-target_radius)
			var remaining:=clampf(absf(radius-target_radius)/span,0.,1.) if span>.0001 else 1.
			pitch=clampf(Shot.elevation(radius)+_tilt_bias*remaining,.0,79.)
		else:
			radius=_dolly.travel(radius,target_radius,delta)
			# A bookmark or a story shot can start well above or below the wheel
			# curve. Ease this offset separately; do not spend it on the first notch.
			if _start_distance!=target_radius and _return_t<.0:
				_tilt_bias=_rejoin.advance(_tilt_bias,.0,delta,20.2,96.,.009)
			pitch=clampf(Shot.elevation(radius)+_tilt_bias,.0,79.)
		fov=Shot.lens(radius)
		if _return_t>=.0:
			_return_t+=delta
			var f:=smoothstep(.0,RETURN_SECONDS,_return_t)
			pitch=lerpf(_return_from.x,Shot.DOWN,f)
			yaw=rad_to_deg(lerp_angle(deg_to_rad(_return_from.y),deg_to_rad(_opening.y),f))
			if f>=1.:yaw=_opening.y
		if _subject and not battle.touch_orders:_observe_wheel()
		if _anchor.is_finite() and old>radius:
			# Never put the pointer on a distant ground plane as the lens levels out.
			var weight:=minf(1.,(old-radius)/maxf(.001,old-MIN_RANGE)) if _subject else 1.-radius/old
			center=center.lerp(_anchor,weight)
		var level:bool=battle.touch_orders or _tilt_bias==.0 or _start_distance==target_radius or _return_t>=.0
		if level and radius==target_radius and (_return_t<.0 or _return_t>=RETURN_SECONDS):
			_running=false
			_return_t=-1.
			_release_anchor()
	_watch_step()
	reframe(delta)

func recall(view:Dictionary)->bool:
	# Old bookmarks contain just a point. Never adopt an incomplete pose.
	if _frozen:return false
	for key in ["x","z","yaw","pitch","dist"]:
		if not (view.get(key) is float or view.get(key) is int) or not is_finite(float(view[key])):return false
	_orbit.stop()
	_release_anchor()
	_return_t=-1.
	center=Vector2(view.x,view.z)
	pitch=clampf(float(view.pitch),.0,79.)
	yaw=float(view.yaw)
	radius=clampf(float(view.dist),MIN_RANGE,MAX_RANGE)
	target_radius=radius
	_running=false
	_subject=false
	fov=Shot.lens(radius)
	reframe(0.)
	return true

func state()->Dictionary:
	return {"x":center.x,"z":center.y,"yaw":yaw,"pitch":pitch,"dist":radius}

func release()->void:
	_frozen=true
	_orbit.stop()
	_release_anchor()
	_edges.reset()
	if is_instance_valid(battle):
		battle.viewport_bridge=null
		battle.camera.viewport_bridge=null
	stage=null
	region=null
	battle=null
