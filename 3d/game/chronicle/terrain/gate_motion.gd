extends RefCounted
## 驻守三关。通行权完全在 GameMap；这里的回落延迟只用于门扇避让过关队尾。
const GateKit=preload("res://chronicle/terrain/defense_art.gd")
const HINGE_X:=4.174
const HINGE_REAR:=.428
const OPEN_YAW:=1.50
const REAR_PLAQUE_Y:=3.045
const PANEL_WIDTH:=2.334
const FRONT_Z:=4.696
const FOLD_AXIS:=.137
const SCREEN_YAW:=1.459
const OPEN_SECONDS:=.473
const RETURN_SECONDS:=.694
const HOLD_SECONDS:=.47

var _amount:=.0
var _hold:=.0
var _first:=true
var _sampled:=-1
var _passing:=false
var rise:=.0
var guide:MeshInstance3D

func _inset(yaw:float)->float:
	# 先在轴套长孔内退让约四厘米再转动，避免宽扇最外缘在合缝处相互穿插。
	return HINGE_X-HINGE_REAR*sin(yaw)*smoothstep(.0,.42,yaw)

func _ramp(yaw:float)->float:
	return sin(minf(1.,yaw/1.24)*PI*.5)

func mount(site,seat:MeshInstance3D)->void:
	# 山前关面向下坡，内侧较槛石高；水寨和东山关的坡折方向又不同。
	# 只在装配时沿门底弧线测一次高差，为这道门定制升轴和承轨。绝不改变地形。
	var house:MeshInstance3D=site.house
	var origin:=house.global_position
	for i in range(1,13):
		var yaw:=OPEN_YAW*i/12.
		var c:=cos(yaw)
		var s:=sin(yaw)
		var inset:=_inset(yaw)
		for sign_x:float in [-1.,1.]:
			for j in 13:
				var length:=HINGE_X*j/12.
				var x:=sign_x*(inset-length*c)
				var z:=HINGE_REAR*(c-1.)-length*s
				var at:=house.to_global(Vector3(x,0.,z))
				var floor_y:float=site.chart.ground(Vector2(at.x,at.z))
				rise=maxf(rise,((floor_y-origin.y)/house.scale.y-.034)/_ramp(yaw))
	if rise>.001:rise=ceilf((rise+.064)*40.)/40.
	house.position.y=rise*house.scale.y
	seat.position.y=-rise
	for leaf in site.doors:leaf.position.y=-rise
	for j in site.barriers.size():
		site.barriers[j].position.y-=rise
		site.origins[j]=site.barriers[j].transform
	var part:="GateGuide"+str(roundi(rise*1000.))
	if not site.chart.geo.library.has(part):
		site.chart.geo.library[part]=GateKit.new().gate_guides(rise)
	guide=site._part(part,house,Vector3.DOWN*rise)

func advance(site,dt:float)->void:
	# 战斗网格每个物理帧更新一次。高刷新率下只插值门扇，不重复收集附近部队。
	var frame:=Engine.get_physics_frames()
	if frame!=_sampled or site.get_tree().paused or dt<=.0:
		var gate:SagaUnit=site.unit
		_passing=gate.map.passage_open(gate)
		_sampled=frame
	_hold=HOLD_SECONDS if _passing else maxf(.0,_hold-dt)
	var target:=1. if _passing or _hold>.0 else .0
	# 读档时英雄可能已经在门洞里。临界位置往返时从当前角度平滑转向。
	var next:=target if _first else move_toward(_amount,target,dt/(OPEN_SECONDS if target>.0 else RETURN_SECONDS))
	_first=false
	if _amount==next:return
	_amount=next
	var yaw:=OPEN_YAW*smoothstep(.0,1.,_amount)
	site.gate_angle=yaw
	# 主门向寨内开，绕背面铁合页而非门板中心转动。门环与损伤均在子网格上。
	var inset:=_inset(yaw)
	var behind:=HINGE_REAR*(cos(yaw)-1.)
	var level:=rise*(_ramp(yaw)-1.)
	for i in 2:
		var leaf:MeshInstance3D=site.doors[i]
		leaf.position=Vector3(-inset if i==0 else inset,level,behind)
		leaf.rotation.y=yaw if i==0 else PI-yaw
	# 前沿四块低栅先开后合。左右各两节反向折叠，铰链向前错开，避开门墩与来敌。
	var angle:=SCREEN_YAW*smoothstep(.0,.85,_amount)
	for side in 2:
		var sign_x:=-1. if side==0 else 1.
		var hinge:=Vector3(sign_x*2.*PANEL_WIDTH,.0,FRONT_Z)
		var span:=Vector3(-sign_x*PANEL_WIDTH,.0,.0)
		var axis:=Vector3.BACK*FOLD_AXIS
		var outside:=Basis(Vector3.UP,-sign_x*angle)
		var inside:=Basis(Vector3.UP,sign_x*angle)
		var elbow:=hinge+outside*(span+axis)
		_panel(site,0 if side==0 else 3,hinge+outside*(span*.5),-sign_x*angle)
		_panel(site,1 if side==0 else 2,elbow+inside*(span*.5-axis),sign_x*angle)

func _panel(site,index:int,p:Vector3,yaw:float)->void:
	var panel:MeshInstance3D=site.barriers[index]
	var rest:Transform3D=site.origins[index]
	p.y=rest.origin.y
	var slope:=rest.basis.get_euler().z
	if not is_zero_approx(yaw):
		# 地面横坡在门栅转向时随之变成纵坡。按每片的新朝向取三点，
		# 保留折栅原有铰链轨迹和以 X 轴表现的战损，不靠中心高度硬抬两端。
		var at:Vector3=site.house.to_global(p)
		var tangent:Vector3=site.house.global_basis*(Basis(Vector3.UP,yaw)*Vector3.RIGHT*.913)
		var step_xz:=Vector2(tangent.x,tangent.z)
		var pos:=Vector2(at.x,at.z)
		var floor_y:float=site.chart.ground(pos)
		var low:float=site.chart.ground(pos-step_xz)
		var high:float=site.chart.ground(pos+step_xz)
		var height:float=site.house.scale.y
		var across:=clampf(atan2(high-low,1.826*height),-.28,.28)
		var align:=smoothstep(.0,.42,absf(yaw))
		var grade:=lerpf(floor_y,(low+high)*.5,.482)
		p.y+=align*(grade-at.y)/height
		slope=lerpf(slope,across,align)
	panel.position=p
	panel.rotation=Vector3(panel.rotation.x,yaw,slope)
