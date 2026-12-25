extends RefCounted
## Broad phase for the *visual* test only. Before a hidden infantryman's
## interpolated XZ needs a terrain lookup, reject it if no possible ground Y
## can pass either of Overlook.contains_actor's first two tests. Keep the
## entire old shadow allowance, the wide pixel margin and camera shake.
const Land=preload("res://chronicle/terrain/landform.gd")
const SCALE:=Land.SCALE
const SLACK:=14.
var _chart:Land
var _top:=.0
var _planes:=PackedVector3Array()
var _pose:=Transform3D()
var _origin:=Vector3.ZERO
var _lens:=Projection()
var _size:=Vector2.ZERO
var _fov:=.0
var _keyed:=false
var active:=false

func begin(camera:Camera3D,land:Land)->bool:
	active=false
	if not land.defense or land.editable or land.exercise_shore:return false
	if camera.projection!=Camera3D.PROJECTION_PERSPECTIVE:return false
	if _chart!=land:
		if land.heights.is_empty():return false
		# Region.ground clamps this basin to zero. The rest is piecewise
		# linear, except for the docks, so the vertex maximum bounds every ray.
		_chart=land
		_top=Land.BOARD
		for y in land.heights:_top=maxf(y,_top)
		_top+=.8
		_keyed=false
	var pose:=camera.get_camera_transform()
	var origin:=camera.global_position
	var lens:=camera.get_camera_projection()
	var size:=camera.get_viewport().get_visible_rect().size
	if _keyed and _pose==pose and _origin==origin and _lens==lens and _size==size and _fov==camera.fov:
		active=true
		return true
	if size.x<1. or size.y<1. or not is_finite(_top):return false
	if not pose.is_finite() or not pose.basis.is_equal_approx(camera.global_basis):return false
	if lens.z.w!= -1. or lens.z.x!=.0 or lens.z.y!=.0 or lens.w.x!=.0 or lens.w.y!=.0:return false
	if lens.x.x<=.0 or lens.y.y<=.0 or lens.x.y!=.0 or lens.y.x!=.0:return false
	_pose=pose
	_origin=origin
	_lens=lens
	_size=size
	_fov=camera.fov
	_keyed=true
	_planes.clear()
	var height:=tan(deg_to_rad(_fov)*.5)
	var angle:=Vector2(height*size.x/size.y,height)
	var slack:=SLACK+origin.distance_to(pose.origin)+.16
	var forward:=-pose.basis.z
	_half_plane(forward,slack)
	for i in 2:
		var slope:=maxf(angle[i],(1.+252./size[i])/lens[i][i])
		# |side| <= slope * (depth + allowance) + allowance.
		# For the padded screen test depth >= 0, with no far limit.
		var plane:=slope*forward
		var extra:=slack*(1.+slope)
		_half_plane(plane+pose.basis[i],extra)
		_half_plane(plane-pose.basis[i],extra)
	active=true
	return true

func _half_plane(n:Vector3,extra:float)->void:
	var constant:=extra-n.dot(_origin)+maxf(.0,n.y*_top)
	_planes.append(Vector3(n.x,n.z,constant*SCALE))

func outside(point:Vector2)->bool:
	var p:=Vector3(point.x,point.y,1.)
	for plane in _planes:
		if plane.dot(p)<.0:return true
	return false
