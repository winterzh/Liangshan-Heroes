extends RefCounted
## Conservative bounds from the triangles used to draw the lake bed, including
## the non-uniform valley outside the chart. A wet triangle has at least one
## vertex no higher than a wave crest. Merge neighbouring patches in each row.
const CREST:=.22 # estuary.gdshader tops out at .168 m
const STRIDE:=2
var centers:=PackedVector3Array()
var radii:=PackedVector3Array()
# Broad bounds control visibility and cadence. Finer ones only crop pixels.
var _wet_centers:=PackedVector3Array()
var _wet_radii:=PackedVector3Array()
var _cells:Array[Rect2i]=[]
var _known:=PackedByteArray()
var _fog:=false
## The XZ cells are regular in the playable area. Outside the fort they
## widen to the rim. Group the actual box extents, never assume a uniform grid.
class ShoreGroup:
	var low:=Vector3.INF
	var high:=-Vector3.INF
	var center:Vector3
	var extent:Vector3
	var members:=PackedInt32Array()
	var visited:=false
var _groups:Array[ShoreGroup]=[]
var _group_for:=PackedInt32Array()
var _project:=PackedInt32Array()
var _last:=Transform3D()
var _projection:=Projection()
var _valid:=false
var _visible:=true
var _deferred:=false
var _hint:=-1
var _ignore:=false
var sliver:=false
var small:=false
var settled:=false
const ALL:=Rect2(0.,0.,1.,1.)
var coverage:=ALL
# Optional static ground proof. The exercise always takes the original path.
const Horizon79=preload("res://chronicle/defense/lake_horizon79.gd")
var capture_horizon:=false:
	set(value):
		if capture_horizon==value:return
		capture_horizon=value
		_valid=false
		_horizon=null
var _horizon:Horizon79
var _base_coverage:=ALL
# Desktop editor maps keep the full reflection whenever even one wet
# triangle might be visible. No cropping, throttling or fog assumptions.
var dry_only:=false
var campaign93:=false
var _dry_still:=false
var _dry_pose:=Transform3D()
var _dry_projection:=Projection()

func bind_horizon(ground:MeshInstance3D,water:MeshInstance3D)->bool:
	if not capture_horizon or not _horizon:return false
	_valid=false
	_dry_still=false
	return _horizon.bind(ground,water)

# Intersect each shore block with a plane just above the maximum crest.
# The land is a regular grid with a diagonal from NE to SW. Extrema of
# the submerged polygon occur either at a wet vertex or on a crossed edge.
func _shelf(points:PackedVector3Array,width:int,x0:int,x1:int,z0:int,z1:int)->Rect2:
	var low:=Vector2.INF
	var high:=-Vector2.INF
	var count:=0
	for z in range(z0,z1+1):
		for x in range(x0,x1+1):
			var p:=points[z*width+x]
			if p.y>CREST:continue
			var v:=Vector2(p.x,p.z)
			low=low.min(v)
			high=high.max(v)
			count+=1
	if count<(z1-z0+1)*(x1-x0+1):
		for z in range(z0,z1+1):
			for x in range(x0,x1+1):
				var i:=z*width+x
				var a:=points[i]
				# The three topological edges starting at this vertex.
				for k in 3:
					if (k==0 and x==x1) or (k>0 and z==z1) or (k==2 and x==x0):continue
					var b:=points[i+(1 if k==0 else (width if k==1 else width-1))]
					if (a.y<=CREST)==(b.y<=CREST):continue
					var p:=a.lerp(b,(CREST-a.y)/(b.y-a.y))
					var v:=Vector2(p.x,p.z)
					low=low.min(v)
					high=high.max(v)
	return Rect2(low,high-low).grow(.025)

func build(points:PackedVector3Array,width:int,rows:int,chart:Vector2i)->void:
	_valid=false
	_dry_still=false
	_horizon=null
	if capture_horizon:
		_horizon=Horizon79.new()
		_horizon.prepare(points,width,rows,chart,CREST)
	_fog=false
	_known.clear()
	_groups.clear()
	_deferred=false
	_hint=-1
	_group_for.clear()
	centers.clear()
	radii.clear()
	_wet_centers.clear()
	_wet_radii.clear()
	_cells.clear()
	var limit:=chart-Vector2i.ONE
	for z in range(0,rows-1,STRIDE):
		var end:=mini(rows-1,z+STRIDE)
		var run:=-1
		for x in range(0,width-1,STRIDE):
			var last:=mini(width-1,x+STRIDE)
			var wet:=false
			for y in range(z,end+1):
				for k in range(y*width+x,y*width+last+1):
					if points[k].y<=CREST:
						wet=true
						break
				if wet:break
			if wet and run<0:run=x
			if run<0 or (wet and last<width-1 and last-run<2*STRIDE):continue
			var a:=points[z*width+run]
			var b:=points[end*width+(last if wet else x)]
			var shore:=_shelf(points,width,run,(last if wet else x),z,end)
			var center:=shore.get_center()
			centers.append(Vector3((a.x+b.x)*.5,0.,(a.z+b.z)*.5))
			radii.append(Vector3((b.x-a.x)*.5+.18,CREST,(b.z-a.z)*.5+.18))
			_wet_centers.append(Vector3(center.x,0.,center.y))
			_wet_radii.append(Vector3(shore.size.x*.5,CREST,shore.size.y*.5))
			# Linear filtering of the fog texture can reach the neighbouring cell.
			var lo:=(Vector2i((Vector2(a.x,a.z)*.5).floor())-Vector2i.ONE).clamp(Vector2i.ZERO,limit)
			var hi:=(Vector2i((Vector2(b.x,b.z)*.5).ceil())+Vector2i.ONE).clamp(Vector2i.ZERO,limit)
			_cells.append(Rect2i(lo,hi-lo+Vector2i.ONE))
			run=-1
	_known.resize(centers.size())
	var tiles:={}
	for i in centers.size():
		var p:=centers[i]
		var cell:=Vector2i(floori(p.x/18.),floori(p.z/18.))
		if not tiles.has(cell):
			tiles[cell]=_groups.size()
			_groups.append(ShoreGroup.new())
		_group_for.append(tiles[cell])
		var block:=_groups[_group_for[i]]
		block.members.append(i)
		block.low=block.low.min(p-radii[i])
		block.high=block.high.max(p+radii[i])
	for block in _groups:
		block.center=(block.low+block.high)*.5
		block.extent=(block.high-block.low)*.5+Vector3.ONE*.002

func reveal(veil:PackedByteArray,width:int)->void:
	if dry_only or _cells.is_empty():return
	if not _fog:_valid=false
	_fog=true
	for i in _cells.size():
		if _known[i]:continue
		var rect:=_cells[i]
		for z in range(rect.position.y,rect.end.y):
			for k in range(z*width+rect.position.x,z*width+rect.end.x):
				if veil[k]>32:
					_known[i]=1
					_groups[_group_for[i]].visited=true
					_valid=false
					break
			if _known[i]:break

func dry(camera:Camera3D,wind:float,rain:float)->bool:
	if not dry_only or not _horizon or not _horizon.bound or _groups.is_empty():return false
	if not is_instance_valid(camera) or not camera.is_inside_tree():return false
	var pose:=camera.get_camera_transform()
	var projection:=camera.get_camera_projection()
	if campaign93:
		if _horizon.outside93(camera,pose,projection,_groups,_wet_centers,_wet_radii,wind,rain):
			if _dry_still:_horizon.reset()
			_dry_still=false
			return true
	# Never walk the horizon search during a pan. Reopen on the very first
	# change, including camera shake or a fractional change in the lens.
	if not _dry_still or pose!=_dry_pose or projection!=_dry_projection:
		if _dry_still:_horizon.reset()
		_dry_still=true
		_dry_pose=pose
		_dry_projection=projection
		return false
	var area:=_horizon.check(camera,pose,projection,_groups,_wet_centers,_wet_radii,ALL,true,wind,rain)
	return _horizon.ready and not area.has_area()

# Motion always requests the entire mirror and full update speed. Stop at
# the first wet box, then measure the complete area on the first settled
# frame. Never cache an approximate negative: every visible group is visited
# until one member passes the same six planes and sight test as the full path.
func _wet_in_frustum(i:int,planes:Array[Plane],all_water:bool)->bool:
	if not all_water and not _known[i]:return false
	var center:=centers[i]
	var half:=radii[i]
	for plane:Plane in planes:
		if plane.distance_to(center)>plane.normal.abs().dot(half):return false
	return true

func _group_in_frustum(block:ShoreGroup,planes:Array[Plane],all_water:bool)->bool:
	if not all_water and not block.visited:return false
	for plane:Plane in planes:
		if plane.distance_to(block.center)>plane.normal.abs().dot(block.extent):return false
	return true

func _first_water(planes:Array[Plane],all_water:bool)->bool:
	if _hint>=0 and _hint<centers.size() and _wet_in_frustum(_hint,planes,all_water) \
			and _group_in_frustum(_groups[_group_for[_hint]],planes,all_water):
		return true
	for block in _groups:
		if not _group_in_frustum(block,planes,all_water):continue
		for i in block.members:
			if _wet_in_frustum(i,planes,all_water):
				_hint=i
				return true
	_hint=-1
	return false

func in_view(camera:Camera3D,ignore_fog:=false,defer_area:=false)->bool:
	if dry_only:return true
	if not _horizon or not _horizon.bound or ignore_fog:
		return _project_water(camera,ignore_fog,defer_area)
	# Classify area and cadence on the broad view. Only the rectangle
	# submitted to the renderer may shrink after the independent proof.
	coverage=_base_coverage
	var seen:=_project_water(camera,false,defer_area)
	_base_coverage=coverage
	if not seen or not settled:
		_horizon.reset()
		return seen
	var narrow:=_horizon.check(camera,_last,_projection,_groups,_wet_centers,_wet_radii,_base_coverage)
	if not narrow.has_area():
		coverage=ALL
		return false
	var bounded:=coverage.intersection(narrow)
	if bounded.has_area():coverage=bounded
	return true

func _project_water(camera:Camera3D,ignore_fog:bool,defer_area:=false)->bool:
	var pose:=camera.get_camera_transform()
	var projection:=camera.get_camera_projection()
	# A few cm of shake, or the first fraction of a keyboard turn, can
	# uncover a narrow strip. Invalidate BOTH the broad frustum and the
	# proof on that frame, including a cached "no visible water" result.
	var exact:=ignore_fog or (_horizon!=null and _horizon.bound)
	var stable:=pose==_last if exact else pose.basis.is_equal_approx(_last.basis) and pose.origin.distance_squared_to(_last.origin)<.0036
	settled=_valid and _ignore==ignore_fog and stable and projection==_projection
	if settled and not _deferred:return _visible
	_deferred=false
	_ignore=ignore_fog
	_last=pose
	_projection=projection
	_valid=true
	_visible=false
	var planes:=camera.get_frustum()
	coverage=ALL
	sliver=false
	small=false
	var all_water:=ignore_fog or not _fog
	if defer_area and exact and not settled:
		_visible=_first_water(planes,all_water)
		_deferred=_visible
		return _visible
	var screen:=camera.get_viewport().get_visible_rect()
	var low:=Vector2.ONE
	var high:=Vector2.ZERO
	var world_to_clip:=projection*Projection(pose.affine_inverse())
	var dx:=world_to_clip.x
	var dy:=world_to_clip.y
	var dz:=world_to_clip.z
	var crest:=dy*CREST
	var limit:=screen.get_area()*.20499
	var area:=0.
	_project.clear()
	for group in _groups:
		if _group_in_frustum(group,planes,all_water):_project.append_array(group.members)
	for i in _project:
		if not _wet_in_frustum(i,planes,all_water):continue
		var center:=centers[i]
		var half:=radii[i]
		if not _visible:_hint=i
		_visible=true
		# A small, stationary corner of the screen can reuse the last planar
		# view for a few frames. The surface normals and ripples still animate.
		if camera.is_position_behind(center) or center.distance_squared_to(pose.origin)<2.*half.length_squared():
			return true
		# Project corners to homogeneous clip space. If the crest can
		# meet the near plane we deliberately keep the whole reflection.
		if area<limit:
			var wide:=world_to_clip*Vector4(center.x,0.,center.z,1.)
			var east:=dx*half.x
			var north:=dz*half.z
			if wide.w-absf(east.w)-absf(north.w)-absf(crest.w)<=camera.near:return true
			var a:=wide-east-north
			var b:=wide+east+north
			var c:=wide+east-north
			var d:=wide-east+north
			var p:=Vector2(a.x,a.y)/a.w
			var q:=Vector2(b.x,b.y)/b.w
			var r:=Vector2(c.x,c.y)/c.w
			var s:=Vector2(d.x,d.y)/d.w
			var lo:=p.min(q).min(r).min(s).max(-Vector2.ONE)
			var hi:=p.max(q).max(r).max(s).min(Vector2.ONE)
			var extent:=(hi-lo).max(Vector2.ZERO)
			area+=minf(extent.x*extent.y,.5*absf((q-p).cross(s-r)))*.25*screen.get_area()
		# Keep computing the crop even if the visible area already
		# demands a full-rate mirror. A broad river can fill just one side.
		var tile:=_wet_centers[i]
		var clip:=world_to_clip*Vector4(tile.x,0.,tile.z,1.)
		var x:=dx*_wet_radii[i].x
		var z:=dz*_wet_radii[i].z
		if clip.w-absf(x.w)-absf(z.w)-absf(crest.w)<=camera.near:return true
		var lt:=clip-x-z
		var rb:=clip+x+z
		var rt:=clip+x-z
		var lb:=clip-x+z
		for h:Vector4 in [lt-crest,lt+crest,rb-crest,rb+crest,rt-crest,rt+crest,lb-crest,lb+crest]:
			var uv:=Vector2(h.x,-h.y)*(.5/h.w)+Vector2(.5,.5)
			low=low.min(uv)
			high=high.max(uv)
		if area>=limit and low.x<=.065 and low.y<=.19 and high.x>=.935 and high.y>=.81:
			return true
	small=_visible and area<limit
	if _visible and screen.has_area():
		var cropped:=Rect2(low,high-low).intersection(ALL)
		if cropped.has_area():coverage=cropped
	sliver=_visible and area<screen.get_area()*.09999
	return _visible
