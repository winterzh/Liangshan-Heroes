extends RefCounted
## A compact screen-space relief mask for visible actors and story markers.
## R = coverage. G = coverage × sqrt(camera_depth / MAX_DEPTH).
## Both channels are filtered together so an outline cannot cut into the background.
const HEIGHT:=78
const MAX_DEPTH:=176.
const MAX_TARGETS:=24
var points:=PackedVector3Array()
var bound:Dictionary={}
var mask:ImageTexture
var data:=PackedByteArray()
var current:PackedVector4Array=[]
var width:=0
var active:=false
var scale_screen:=Vector2.ZERO
var eye:Camera3D
var reproject:=true
var previous_eye:=Vector3.INF
var rendered:=0
# Follow an actor in world space rather than blurring a screen-space mask
# through a pan. Only the small area over that actor eases in and out.
const OPEN_TIME:=.119
const CLOSE_TIME:=.174
var _tracked:Dictionary={}
var _weight:=PackedFloat32Array()
var _filtered:=PackedFloat32Array()
var _shown:=PackedFloat32Array()
var _begun:=false
var _reach:=1.058

func replace(targets:PackedVector3Array)->void:
	points=targets
	_reach=1.058
	_tracked.clear()
	_weight.clear()
	_begun=false

func track(targets:PackedVector3Array,ids:PackedInt64Array,dt:float,spread:=1.)->void:
	_reach=1.058*spread
	if targets.is_empty() and _tracked.is_empty():
		if not points.is_empty():replace(targets)
		_begun=true
		return
	var step:=clampf(dt if dt>0. else 1./60.,.001,.046)
	var frame:Dictionary={}
	var gain:=PackedFloat32Array()
	# Selection and visibility are independent. Keep a stem from popping
	# when an on-screen hero changes position in the priority list.
	for i in targets.size():
		var key:=ids[i]
		var p:=targets[i]
		var previous:Vector4=_tracked.get(key,Vector4.ZERO)
		var strength:=minf(1.,previous.w+step/OPEN_TIME) if _begun else 1.
		frame[key]=Vector4(p.x,p.y,p.z,strength)
		gain.append(smoothstep(.0,1.,strength))
	_begun=true
	# Only retain the last disclosed position during release. In particular
	# do not query an enemy's new position through fog or after a kill.
	for key:int in _tracked:
		if frame.has(key):continue
		var p:Vector4=_tracked[key]
		p.w-=step/CLOSE_TIME
		if p.w<=.0:continue
		targets.append(Vector3(p.x,p.y,p.z))
		gain.append(smoothstep(.0,1.,p.w))
		frame[key]=p
		if gain.size()>=MAX_TARGETS*2:break
	points=targets
	_weight=gain
	_tracked=frame

func apply(material:ShaderMaterial) -> void:
	if not active or bound.has(material):
		return
	material.set_shader_parameter("landmark_mask",mask)
	material.set_shader_parameter("landmark_eye",eye.global_position)
	material.set_shader_parameter("landmark_enabled",true)
	bound[material]=true

func _off() -> void:
	if not active:
		return
	active=false
	current.clear()
	for material:ShaderMaterial in bound:
		material.set_shader_parameter("landmark_enabled",false)
		material.set_shader_parameter("landmark_mask",null)
	bound.clear()
	reproject=true

func release() -> void:
	_off()
	mask=null
	eye=null
	replace(PackedVector3Array())
	_filtered.clear()
	_shown.clear()

func _resize(screen:Vector2) -> void:
	var pixels:=clampi(roundi(HEIGHT*screen.aspect()),64,252)
	scale_screen=Vector2(pixels,HEIGHT)/screen
	if width==pixels:
		return
	_off()
	width=pixels
	data.resize(2*width*HEIGHT)
	data.fill(0)
	mask=ImageTexture.create_from_image(Image.create_from_data(width,HEIGHT,false,Image.FORMAT_RG8,data))
	reproject=true

func _project() -> PackedVector4Array:
	var stamps:=PackedVector4Array()
	var inverse:=eye.global_transform.affine_inverse()
	var right:=eye.global_basis.x
	_filtered=PackedFloat32Array()
	for i in points.size():
		var target:=points[i]
		if stamps.size()>=MAX_TARGETS*2:
			break
		if not target.is_finite():
			continue
		var depth:=-(inverse*target).z
		if depth<.534 or depth>MAX_DEPTH-1.:
			continue
		var here:=eye.unproject_position(target)*scale_screen
		var across:=eye.unproject_position(target+right*_reach)*scale_screen
		var r:=clampf(absf(across.x-here.x),1.99,28.)
		if here.x< -r or here.x>width+r or here.y< -1.705*r or here.y>HEIGHT+1.705*r:
			continue
		# Sub-pixel snapping prevents stationary idle motion from rebuilding a texture.
		_filtered.append(_weight[i] if i<_weight.size() else 1.)
		stamps.append(Vector4(snappedf(here.x,.075),snappedf(here.y,.075),snappedf(r,.075),snappedf(depth,.086)))
	return stamps

func _stamp(dot:Vector4,gain:float) -> void:
	var cx:=dot.x-.5
	var cy:=dot.y-.5
	var rx:=dot.z
	var ry:=rx*1.682
	var x1:=maxi(0,ceili(cx-rx))
	var x2:=mini(width-1,floori(cx+rx))
	var inverse_x:=1./(rx*rx)
	var inverse_y:=1./(ry*ry)
	var depth:=sqrt(dot.w/MAX_DEPTH)
	for y in range(maxi(0,ceili(cy-ry)),mini(HEIGHT-1,floori(cy+ry))+1):
		var dy:=(y-cy)*(y-cy)*inverse_y
		var index:=(y*width+x1)*2
		for x in range(x1,x2+1):
			var d:=dy+(x-cx)*(x-cx)*inverse_x
			if d<1.:
				var coverage:=roundi(255.*gain*(1.-smoothstep(.236,1.,d)))
				if coverage>data[index] or (coverage==255 and depth*255.>data[index+1]):
					data[index]=coverage
					data[index+1]=roundi(coverage*depth)
			index+=2

func update(camera:Camera3D) -> void:
	if points.is_empty():
		_off()
		return
	eye=camera
	var screen:=camera.get_viewport().get_visible_rect().size
	if screen.x<=1. or screen.y<=1.:
		_off()
		return
	_resize(screen)
	var stamps:=_project()
	if stamps.is_empty():
		_off()
		return
	if eye.global_position.distance_squared_to(previous_eye)>.001:
		for material:ShaderMaterial in bound:
			material.set_shader_parameter("landmark_eye",eye.global_position)
		previous_eye=eye.global_position
	active=true
	if not reproject and current==stamps and _shown==_filtered:
		return
	current=stamps
	_shown=_filtered
	reproject=false
	data.fill(0)
	for i in current.size():
		_stamp(current[i],_shown[i])
	mask.update(Image.create_from_data(width,HEIGHT,false,Image.FORMAT_RG8,data))
	rendered+=1

func hides(point:Vector3) -> bool:
	if not active or eye.is_position_behind(point):
		return false
	var uv:=Vector2i(eye.unproject_position(point)*scale_screen)
	if uv.x<0 or uv.x>=width or uv.y<0 or uv.y>=HEIGHT:
		return false
	var i:=2*(uv.x+width*uv.y)
	if data[i]<97:
		return false
	var depth:=float(data[i+1])/float(data[i])
	return -eye.to_local(point).z<depth*depth*MAX_DEPTH-.452
