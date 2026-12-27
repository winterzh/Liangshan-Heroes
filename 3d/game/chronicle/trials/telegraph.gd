extends RefCounted
## 同一个形状提供命中测试、贴地着色和边线。
const Board=preload("res://chronicle/trials/level.gd")
const Floor=preload("res://chronicle/trials/warning.gdshader")
var a:Vector2
var b:Vector2
var dir:=Vector2.RIGHT
var radius:=1.
var angle:=.0
var hole:=.0
var length:=.0
var mesh:MeshInstance3D
var shader:ShaderMaterial

func setup(parent:Node3D,start:Vector2,end:Vector2,r:float,direction:=Vector2.RIGHT,half_angle:=.0,inner:=.0)->void:
	a=start
	b=end
	length=a.distance_to(b)
	radius=r
	dir=a.direction_to(b) if length>.001 else direction.normalized()
	angle=half_angle
	hole=inner
	shader=ShaderMaterial.new()
	shader.shader=Floor
	shader.render_priority=10
	shader.set_shader_parameter("aim",dir)
	shader.set_shader_parameter("reach",length)
	shader.set_shader_parameter("radius",radius)
	shader.set_shader_parameter("inner",hole)
	shader.set_shader_parameter("half_angle",angle)
	var plane:=PlaneMesh.new()
	plane.size=(b-a).abs()+Vector2.ONE*(radius*2.+.66)
	mesh=MeshInstance3D.new()
	mesh.mesh=plane
	mesh.material_override=shader
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mesh)
	place(a)

# 两道同时命中的正交长线保留各自的伤害范围，交点只铺色一次，内侧不画假安全线。
func cross_with(other)->void:
	shader.set_shader_parameter("cross_width",other.radius)
	other.shader.set_shader_parameter("cross_width",radius)
	other.shader.set_shader_parameter("cut_center",true)

func place(start:Vector2)->void:
	b+=start-a
	a=start
	var center:=(a+b)*.5+Board.OFFSET
	mesh.position=Vector3(center.x,.138,center.y)

# 冲锋扫过的路段不再有危险。保留同一块网格，缩短胶囊直至收招。
func advance(start:Vector2)->void:
	a=start
	length=a.distance_to(b)
	shader.set_shader_parameter("reach",length)
	place(start)

func progress(spent:int,span:int,track:=false)->void:
	shader.set_shader_parameter("elapsed",spent/30.)
	shader.set_shader_parameter("progress",float(spent)/maxi(1,span))
	shader.set_shader_parameter("lock_on",track)

func contains(p:Vector2)->bool:
	var dist:=p.distance_to(Geometry2D.get_closest_point_to_segment(p,a,b)) if length>.001 else a.distance_to(p)
	if dist>radius or dist<hole:return false
	return angle<=0. or dist<.001 or absf(dir.angle_to(p-a))<=angle

func retire()->void:
	if is_instance_valid(mesh):
		mesh.hide()
		mesh.queue_free()
	mesh=null
	shader=null
