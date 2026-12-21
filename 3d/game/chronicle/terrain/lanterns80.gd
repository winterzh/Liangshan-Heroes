extends RefCounted
## 编辑器场景的夜灯。灯位随建筑的本地坐标系摆放，不为每根灯杆创建节点。
## 暮色、镜头和雾区只控制少量直射光，原有纸灯自发光和烘焙漫反射不变。
const WICK:=Color("ff9b48")
const SILK:=Color("ff8840")
const FLAME:=Color("ff792d")
const FALL:=1.68
const CELL:=16.
const COUNT:=[8,12,16]
const SHADOWS:=[0,1,2]
const SHADOW_OPACITY:=.74
const FADE_OUT:=.28
const FADE_IN:=.32

class Socket:
	var pose:Transform3D
	var ground:Vector3
	var outward:Vector3
	var radius:float
	var angle:float
	var power:float
	var tint:Color
	var weight:float
	var phase:float
	var score:float

class Slot:
	var light:=SpotLight3D.new()
	var current:Socket
	var goal:Socket
	var opacity:=.0
	var leaving:=.0
	var reveal:=.0
	var shade:=.0

var _cells:Dictionary={}
var _pool:Array[Slot]=[]
var _sleeping:=true
var _until_pick:=.0
var _last_eye:=Vector3.INF
var _last_focus:=Vector3.INF
var _last_sight:Image
var _last_projection:=Projection()
var _last_planes:Array[Plane]=[]
var _last_budget:=0
var _last_frame:=-1
var _mobile:=OS.has_feature("mobile")

# 模型里的 +Z 是门前。光心略低于灯罩，稍离开流苏，避开遮住整个锥体的灯底。
# 靠墙灯往街面偏，朝墙一侧只沿柱脚照下。架高、受光半径、能量随模型缩放。
func _add(root:Transform3D,at:Vector3,face:Vector3,power:float,weight:float,tint:=WICK,floor_y:=.0)->void:
	var lamp:=Socket.new()
	var along:=face.length()
	var away:=(root.basis*face).normalized()
	var pos:=root*at
	var h:=maxf(.24,(at.y-floor_y)*root.basis.y.length())
	var beam:=(Vector3.DOWN+away*along).normalized()
	lamp.pose=Transform3D(Basis.looking_at(beam,Vector3.FORWARD),pos)
	lamp.ground=pos+Vector3.DOWN*h+away*(along*h*.53)
	lamp.outward=away
	lamp.radius=clampf(2.61*h,.77,9.8)
	lamp.angle=69. if along<.1 else (62. if along<.5 else 55.)
	lamp.power=power*pow(h,FALL)
	lamp.tint=tint
	lamp.weight=weight
	lamp.phase=fposmod(pos.x*1.7+pos.z*3.2,TAU)
	var cell:=Vector2i(floori(pos.x/CELL),floori(pos.z/CELL))
	if not _cells.has(cell):_cells[cell]=[]
	_cells[cell].append(lamp)

func _pair(root:Transform3D,x:float,y:float,z:float,power:float,weight:=1.,floor_y:=.0)->void:
	for side:float in [-1.,1.]:
		var direction:=Vector3.BACK*signf(z)
		_add(root,Vector3(side*x,y-.23,z)+direction*.18,direction*.68,power,weight,SILK,floor_y)

func collect(kind:String,poses:Array)->void:
	for root:Transform3D in poses:
		match kind:
			# 立灯的模型原点在挂钩，离地 2.068 m。火把和炭盆则从地面量起。
			"LotusLamp","PearLamp":
				var lotus:=kind=="LotusLamp"
				_add(root,Vector3(0,-.665,0),Vector3.ZERO,2.12,1.08,SILK if lotus else WICK,-2.068)
			"Torch","WatchFire":
				var h:=1.88 if kind=="Torch" else 1.46
				_add(root,Vector3.UP*h,Vector3.ZERO,2.28,.99,FLAME)
			# 门楼两面分别有灯笼。灯锥背缘止于门扇前，不能用门洞中央一颗球灯替代。
			"Gate","DamingGate","GaolGate":
				for side:float in [-1.,1.]:
					if kind=="DamingGate":_pair(root,3.283,2.341,1.491*side,2.52,1.37)
					elif kind=="GaolGate":_pair(root,1.354,2.093,.971*side,1.92)
					else:_pair(root,3.013,2.246,1.143*side,2.33,1.28)
			"GateSeat":_pair(root,4.629,2.064,1.348,1.56,.82)
			"Hall":
				_pair(root,1.725,3.202,3.033,2.57,1.56,.37)
				_pair(root,3.598,3.202,3.033,1.74,1.04,.64)
			"Tavern":_pair(root,1.925,1.854,2.018,1.89)
			"Barracks":_pair(root,1.336,2.081,2.573,1.94,1.06,.17)
			"Yamen":_pair(root,1.778,2.354,2.084,2.16,1.17)
			"Gaol":_pair(root,.886,2.222,1.814,1.64)
			"Stage":_pair(root,2.418,2.279,-1.199,1.64,.87,.48)
			"Sanctum":
				for side:float in [-1.,1.]:
					var radial:=Vector3(side,0,1).normalized()
					_add(root,radial*1.289+Vector3.UP*1.475,radial*.56,1.83,1.13)
			"StormBell":
				var pos:=Vector3(1.264,1.965,.16)
				for side:float in [-1.,1.]:
					_add(root,Vector3(pos.x*side,pos.y,pos.z),Vector3.BACK*.24,1.52,.89)
			"Cuiyun":
				_pair(root,1.764,2.217,2.518,2.62,1.55,.14)
				# 二层照栏板，不把吊灯串的功率叠到街上。
				_pair(root,1.613,5.77,2.345,1.69,.8,3.99)
				for side:float in [-1.,1.]:
					for z:float in [-1.543,1.543]:
						_add(root,Vector3(2.96*side,1.99,z),Vector3.RIGHT*(side*.68),2.24,.99,SILK)
				_add(root,Vector3(-1.764,1.99,-2.697),Vector3.FORWARD*.68,2.12,1.,SILK)
			"TeaHouse","SilkHouse":
				for x:float in [-2.157,2.266]:
					_add(root,Vector3(x,1.672,2.52),Vector3.BACK*.54,2.,1.08)
				if kind=="TeaHouse":_pair(root,1.655,4.462,2.31,1.38,.64,2.94)
			"CourtHome":_pair(root,.831,1.652,2.684,1.67)
			# 相邻双灯合照一张摊案。缩短距离，限制近处器物的反光。
			"Shop","FineShop","Festival","Booth":
				var single:=kind=="Shop" or kind=="FineShop"
				_add(root,Vector3(.884 if single else .0,1.524,.86),Vector3.BACK*.29,1.49,1.16)
			"SilkBooth","RiverBooth":
				_pair(root,1.353,1.991,.912,1.54,1.09,.11)
			"Jetty":
				for side:float in [-1.,1.]:
					_add(root,Vector3(2.86*side-.313,1.705,-1.745),Vector3(-side*.31,0,.23),2.31,1.28)
			"Bridge":
				for x:float in [-6.74,6.74]:
					for side:float in [-1.,1.]:
						_add(root,Vector3(x,1.576,2.77*side),Vector3.FORWARD*(side*.425),1.94,1.14)
			"Wheelwright":_add(root,Vector3(3.008,1.77,3.646),Vector3.BACK*.27,1.63,.92)
			"Lode","Outcrop":_add(root,Vector3(-.845,.885,1.482),Vector3.BACK*.45,1.49,.9)

func _grow(host:Node3D,budget:int)->void:
	while _pool.size()<budget:
		var slot:=Slot.new()
		var light:=slot.light
		light.name="StreetLight80_%02d"%_pool.size()
		light.hide()
		light.light_bake_mode=Light3D.BAKE_DISABLED
		light.light_indirect_energy=.0
		light.light_volumetric_fog_energy=.095
		light.light_specular=.31
		light.spot_attenuation=FALL
		light.spot_angle_attenuation=1.17
		light.shadow_bias=.033
		light.shadow_normal_bias=.42
		light.shadow_opacity=SHADOW_OPACITY
		light.shadow_blur=1.33
		host.add_child(light)
		_pool.append(slot)

func _reveal(host,img:Image,socket:Socket)->float:
	# 与 settlements._lamp 相同。探索过的街道留少量固定光，不泄露移动的投影。
	var seen:float=host._visibility(img,socket.pose.origin)
	return 1. if seen>.8 else (.156 if seen>.32 else .0)

func _prefer(a:Socket,b:Socket)->bool:
	return a.score>b.score

func _in_view(socket:Socket,planes:Array[Plane])->bool:
	# 包围球覆盖整个灯锥。仅用于判断跨地点书签是否能立即交接。
	var extent:=socket.radius/cos(deg_to_rad(socket.angle))
	for plane:Plane in planes:
		if plane.distance_to(socket.pose.origin)>extent:return false
	return true

func _pick(host,img:Image,cam:Camera3D,eye:Vector3,focus:Vector3,budget:int,shadows:int)->bool:
	_until_pick=.128
	# Stage 在视野变化时发布新的 R8 快照。定机位读同一张图时不用重复排灯位。
	var projection:=cam.get_camera_projection()
	if not _sleeping and budget==_last_budget and img==_last_sight and eye==_last_eye and focus==_last_focus and projection==_last_projection:return false
	_last_sight=img
	_last_projection=projection
	_last_budget=budget
	var planes:=cam.get_frustum()
	var scale:=maxf(6.,eye.distance_to(focus)*.4)
	# 快速拉近时相机本身可移动几十米。焦点跨区且新旧灯都不可能出现在
	# 对方的视锥内时才按真正切镜处理，其他情况保留同一灯位并平滑过渡。
	var jump:=not _sleeping and _last_focus.distance_squared_to(focus)>24.*24.
	var retain:Dictionary={}
	if not _sleeping:
		for slot in _pool:
			if jump and slot.current and _in_view(slot.current,planes):jump=false
			if slot.goal:
				var casting:=slot.light.shadow_enabled and slot.goal==slot.current
				retain[slot.goal]=1.48 if casting else 1.19
	var options:Array[Socket]=[]
	var xz:=Vector2(eye.x,eye.z)
	for cell:Vector2i in _cells:
		var center:=(Vector2(cell)+Vector2.ONE*.5)*CELL
		if center.distance_squared_to(xz)>84.*84.:continue
		for socket:Socket in _cells[cell]:
			var pos:=socket.pose.origin
			var offset:=eye-pos
			var distance:=offset.length()
			if distance>=71.:continue
			# 已有灯离开画面多留一圈余量。边缘的灯优先级连续衰减，
			# 镜头轻微晃动不会让它在视锥边界反复掉出候选区。
			var edge:=.0
			for plane:Plane in planes:
				edge=maxf(edge,plane.distance_to(socket.ground))
			var stay:float=retain.get(socket,1.)
			if edge>socket.radius*(1.19 if stay>1. else .83):continue
			var seen:=_reveal(host,img,socket)
			if seen<=.0:continue
			# 远侧檐灯的光落在楼背面，预算优先留给朝向镜头的门廊、街面。
			var visible:=socket.outward.dot(offset)/maxf(distance,.01)
			var angle:=lerpf(.14,1.,smoothstep(-.62,-.05,visible))
			var radial:=socket.ground.distance_squared_to(focus)/(scale*scale)
			socket.score=socket.weight*angle*seen*(1.-smoothstep(45.,71.,distance))/(1.+radial)
			socket.score*=stay*(1.-.86*smoothstep(.0,socket.radius*1.19,edge))
			options.append(socket)
	options.sort_custom(_prefer)
	var winners:Dictionary={}
	for point in options:
		# 重叠摆放和紧挨的灯笼不要把一块地面照成白斑。
		var tight:=false
		for other:Socket in winners:
			if point.ground.distance_squared_to(other.ground)<1.35:
				tight=true
				break
		if not tight:winners[point]=true
		if winners.size()==budget:break
	if jump:
		for socket:Socket in winners:
			if _in_view(socket,_last_planes):
				jump=false
				break
	_last_planes=planes
	# 已选中的灯不随排序调换。新入镜灯位要等老灯完全淡出才接手。
	_grow(host,winners.size())
	for i in _pool.size():
		var slot:=_pool[i]
		# 投影只绑定固定灯槽，按画质设置。视野变化不重建阴影图分配。
		var cast:=i<shadows
		if slot.light.shadow_enabled!=cast:slot.light.shadow_enabled=cast
		if i>=budget:slot.goal=null
		elif slot.current and winners.erase(slot.current):slot.goal=slot.current
		elif slot.goal==slot.current:slot.goal=null
	for i in mini(budget,_pool.size()):
		var slot:=_pool[i]
		if slot.goal!=slot.current and slot.goal and not winners.erase(slot.goal):slot.goal=null
	for i in mini(budget,_pool.size()):
		var slot:=_pool[i]
		if slot.goal or winners.is_empty():continue
		slot.goal=winners.keys()[0]
		winners.erase(slot.goal)
	_last_eye=eye
	_last_focus=focus
	return _sleeping or jump

func _handover(slot:Slot,dt:float,cut:bool)->void:
	if slot.current!=slot.goal:
		if not cut and slot.current:
			# 投影槽必须连续落选超过一次重排周期才退出；折返直接沿原曲线回升。
			slot.leaving+=dt
			if slot.leaving<(.21 if slot.light.shadow_enabled else .09):return
		slot.opacity=.0 if cut else move_toward(slot.opacity,.0,dt/FADE_OUT)
		if slot.opacity>.0:return
		slot.current=slot.goal
		var socket:=slot.current
		if not socket:return
		slot.light.transform=socket.pose
		slot.light.light_color=socket.tint
		slot.light.spot_range=socket.radius
		slot.light.spot_angle=socket.angle
		slot.reveal=.0
		slot.shade=.0
	slot.leaving=.0
	if slot.current:slot.opacity=1. if cut else move_toward(slot.opacity,1.,dt/FADE_IN)

func _promote(slot:Slot,shadows:int)->void:
	# 从灯市走入窄巷时，画面可能只剩普通灯槽中的几盏。在旧投影完全
	# 退场后，原地接管余下的亮灯，保留亮度和色温，只渐入新的投影。
	var source:Slot
	for i in range(shadows,_pool.size()):
		var other:=_pool[i]
		if not other.current or other.goal!=other.current or other.reveal<=.8:continue
		if not source or other.current.score>source.current.score:source=other
	if not source:return
	slot.goal=source.current
	_handover(slot,.0,true)
	slot.opacity=source.opacity
	slot.reveal=source.reveal
	source.current=null
	source.goal=null
	source.opacity=.0
	source.light.hide()

func sync(host,time:float,eye:Vector3,focus:Vector3,night:float,storm:float)->void:
	if _cells.is_empty():return
	var gain:=smoothstep(.086,.768,night+storm*.31)*(1.-.08*storm)
	var img:Image=host.sight_pixels
	if gain<=.0 or not img or img.is_empty():
		if not _sleeping:
			for slot in _pool:slot.light.hide()
			_sleeping=true
		return
	var region=host.get_parent()
	var cam:Camera3D=region.camera
	if not is_instance_valid(cam) or not cam.is_inside_tree():return
	var tier:=clampi(region.quality,0,2)
	var budget:int=6 if _mobile else COUNT[tier]
	var shadows:int=0 if _mobile else SHADOWS[tier]
	# 灯位调度跟随镜头，暂停时可以平移。烛心的轻微起伏仍跟随场景时钟。
	# 交接采用相机的真实时间；同一显示帧可能因设置刷新再次 sync。
	# 最长一步 25 ms，低帧和快进也不能在一帧中耗尽淡出曲线。
	var frame:=Engine.get_process_frames()
	var dt:=.0 if frame==_last_frame else clampf(host.get_process_delta_time()/maxf(.05,Engine.time_scale),.0,.025)
	_last_frame=frame
	var travel:=maxf(_last_eye.distance_squared_to(eye),_last_focus.distance_squared_to(focus))
	var cut:=_sleeping
	_until_pick-=dt
	if cut or _until_pick<=.0 or travel>2.5*2.5 or budget!=_last_budget:
		cut=_pick(host,img,cam,eye,focus,budget,shadows)
	_sleeping=false
	for i in _pool.size():
		var slot:=_pool[i]
		_handover(slot,dt,cut)
		if i<shadows and not slot.current:_promote(slot,shadows)
		var socket:=slot.current
		if not socket:
			if slot.light.visible:slot.light.hide()
			continue
		var reveal:=_reveal(host,img,socket)
		# 未探索区立即止光。探索过的灯在余辉和全亮之间过渡，不给迷雾内单位投影。
		slot.reveal=reveal if cut or reveal<=.0 else move_toward(slot.reveal,reveal,dt*4.5)
		var distance:=eye.distance_to(socket.pose.origin)
		var strength:=slot.reveal*gain*smoothstep(.0,1.,slot.opacity)*(1.-smoothstep(51.,71.,distance))
		var light:=slot.light
		var enabled:=strength>(.00004 if light.visible else .00016)
		if light.visible!=enabled:light.visible=enabled
		if not light.visible:continue
		if light.shadow_enabled:
			slot.shade=.0 if reveal<=.8 else (1. if cut else move_toward(slot.shade,1.,dt*4.5))
			var shade:=SHADOW_OPACITY*smoothstep(.0,1.,slot.shade)
			if not is_equal_approx(light.shadow_opacity,shade):light.shadow_opacity=shade
		var pulse:=sin(4.18*time+socket.phase)+.46*sin(8.69*time-socket.phase)
		light.light_energy=socket.power*strength*(1.+pulse*(.042 if socket.tint==FLAME else .013))
