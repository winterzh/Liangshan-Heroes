extends RefCounted
## A view of one occurrence, owned only by the presentation layer. XZ and all
## lengths are in metres. A release never resolves its own target or damage.
var id: String
var hero: String
var kind: String
var phase: String
var trigger: String
var actor: SagaUnit
var mark: SagaUnit
var serial: int
var rank: int = 1
var aim_height := 1.12
var ward_id := -1
var follows := false
var landed := false
var link: Dictionary
var visible_stamp := -1
var drawn_tick := -1
var elapsed_from: float
var age: float
var duration: float
var span: float
var seed: float
var color: Color
var r: float
var len: float
var width: float
var pos: Vector3
var origin: Vector3
var target: Vector3
var dir: Vector3
var side: Vector3
var weapon_tip: Vector3
var weapon_grip: Vector3
var lost_trail := .0
var dash_unseen := false
var hand: Vector3
var left: Vector3
var end: Vector3
var points: Array[Vector3] = []
var heals: Array[bool] = []
var heights := PackedFloat32Array()
var origins := PackedVector3Array() # 与击退、拉拽落点同序的位移前脚点。未发生位移时两点重合。
var grips := PackedVector3Array() # 瞬时拉拽的束腰点跟随实际可见模型，轨迹仍以结算脚点为准。
var pull_units: Array[SagaUnit] = []
var longest_pull := -1
var fx: Dictionary
var artist: RefCounted
var sight_points: Array[Vector3] = []
var sight_heals: Array[bool] = []
var sight_heights := PackedFloat32Array()
var sight_origins := PackedVector3Array()
var hidden_at_start: bool
var remote := false
var studio := false
var emitter: Node
var aim: Vector2
var travel_length: float
var previous: Vector2
var fixed_pos: Vector3
var hook_anchor := Vector3.INF # 本帧交给钩镰画笔的挂点。未提交时不留上一帧坐标。
var hook_connected := true
var hook_caught := -1.

# 林冲丈八枪、吕方方天戟、徐宁钩镰枪都取实体兵刃的握点和纵轴。
func polearm(rig: Skeleton3D, display_scale := 1.) -> void:
	weapon_tip = Vector3.ZERO
	weapon_grip = Vector3.ZERO
	if not is_instance_valid(rig):
		return
	var bone := rig.find_bone(&"Ritual")
	if bone < 0:return
	var frame := rig.global_transform * rig.get_bone_global_pose(bone) * rig.get_bone_global_rest(bone).affine_inverse()
	var shaft := frame.basis * Vector3(-.106, -.612, .785).normalized() * 1.469
	if shaft.length_squared() >= .01:
		var grip := frame * Vector3(-.367,.845,.148)
		weapon_grip = grip / display_scale
		weapon_tip = (grip + shaft) / display_scale

func orient(vector: Vector2) -> void:
	if vector.length_squared() > .00001:
		dir = Vector3(vector.x, 0., vector.y).normalized()
	elif dir.is_zero_approx():
		dir = Vector3.RIGHT
	side = Vector3(-dir.z, 0., dir.x)

func planar(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z) * 16.
