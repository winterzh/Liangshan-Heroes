extends Node3D
## 人物志分身共享当前演员的骨架。只读战场版已有的单面组网格和命名蒙皮，
## 不复刻动作播放器，也不让第二套时钟在暂停、拖动或倒放中追赶本体。

const UP := Vector3.UP
# 三人分身沿对角线错开，中央给英雄和真兵器留空。
const PALETTES := {
	"dong_ping_r": [3, Color("2669bc"), Color("a0eeff")],
	"sun_li_r": [3, Color("5445a2"), Color("d2c2ff")],
	"zhang_heng_q": [2, Color("1f78ad"), Color("bcfcff")],
	"ruan_brother_r": [1, Color("12667d"), Color("7cf2d9")],
	"zou_yuan_w": [2, Color("285b69"), Color("9af6be")],
	"wang_dingliu_r": [1, Color("2949b1"), Color("aadaff")],
}

# 蒙皮后的局部顶点保持原有体积和关节关系。只在各自的材质里转向、移位。
# 透明体正常参与深度测试，近侧兵器进入本体中央时再顺着镜头轴淡出。
const ECHO_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled;

uniform mat3 turn;
uniform vec4 offset_alpha;
uniform vec4 ink : source_color;
uniform vec4 glint : source_color;
uniform vec4 reveal;
varying float cut;
varying flat float center_slope;

void vertex(){
	cut=dot(vec4(VERTEX,1.),reveal);
	center_slope=MODELVIEW_MATRIX[3].x/min(-.1,MODELVIEW_MATRIX[3].z);
	VERTEX=turn*VERTEX+offset_alpha.xyz;
	NORMAL=normalize(turn*NORMAL);
}

void fragment(){
	float guard=smoothstep(.28,.52,abs(VERTEX.x-center_slope*VERTEX.z));
	float part=smoothstep(-.09,.09,cut)*guard;
	float edge=1.-smoothstep(.0,.105,abs(cut));
	vec3 n=normalize(NORMAL);
	float grazing=1.-clamp(dot(n,VIEW),.0,1.);
	float rim=grazing*grazing;
	float day=.51+.49*dot(n,vec3(-.45,.76,.47));
	// 战场网格保留逐顶点衣色。暗甲和皮革压暗，兵刃及绣边保留高光。
	float cloth=dot(COLOR.rgb,vec3(.2126,.7152,.0722));
	float shine=smoothstep(.16,.62,cloth);
	vec3 body=ink.rgb*(.38+.86*day+.46*shine)+COLOR.rgb*.18;
	ALBEDO=body+glint.rgb*(.061+.19*day*shine+.82*rim+.76*edge);
	ALPHA=offset_alpha.w*part*(.29+.19*shine+.26*rim+.17*edge);
}
"""

var _program: Shader
var _rig: Skeleton3D
var _skill := ""
var _copies: Array[MeshInstance3D] = []
var anchors: Array[Vector3] = []


func reset() -> void:
	anchors.clear()
	hide()
	if is_instance_valid(_rig) and _rig.tree_exiting.is_connected(reset):
		_rig.tree_exiting.disconnect(reset)
	_rig = null
	_skill = ""
	for copy in _copies:
		copy.hide()
		copy.queue_free()
	_copies.clear()


func _bind(rig: Skeleton3D, model: String, skill: String) -> void:
	reset()
	_rig = rig
	_skill = skill
	rig.tree_exiting.connect(reset)
	# 换将与换招不一定同一帧到达。过期的技能不能让下一位演员演出分身。
	var role := model.get_file()
	if role in ["ruan_xiaoer", "hn_ruan_xiaoer"]:
		role = "ruan_brother"
	if role != skill.left(-2):
		return
	var path := "res://models/" + model + "_field.glb"
	if not ResourceLoader.exists(path):
		return
	var scene := load(path) as PackedScene
	if not scene:
		return
	var state := scene.get_state()
	var mesh: Mesh
	var skin: Skin
	for i in state.get_node_count():
		if state.get_node_type(i) != &"MeshInstance3D":
			continue
		mesh = null
		skin = null
		for j in state.get_node_property_count(i):
			match state.get_node_property_name(i, j):
				&"mesh": mesh = state.get_node_property_value(i, j) as Mesh
				&"skin": skin = state.get_node_property_value(i, j) as Skin
		if mesh and skin:
			break
	if not mesh or not skin:
		return
	# 战场版与近景版有各自的绑定顺序，不能直接复用近景版 Skin 的数字索引。
	for i in skin.get_bind_count():
		if rig.find_bone(skin.get_bind_name(i)) < 0:
			return
	if not _program:
		_program = Shader.new()
		_program.code = ECHO_SHADER
	var row: Array = PALETTES[skill]
	for i in int(row[0]):
		var dye := ShaderMaterial.new()
		dye.shader = _program
		dye.set_shader_parameter(&"ink", row[1])
		dye.set_shader_parameter(&"glint", row[2])
		var copy := MeshInstance3D.new()
		copy.name = ["LeftEcho","RightEcho","FlankEcho"][i]
		copy.layers = 2
		copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		copy.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		copy.extra_cull_margin = 1.87
		copy.material_override = dye
		copy.mesh = mesh
		copy.skin = skin
		copy.hide()
		add_child(copy)
		copy.skeleton = copy.get_path_to(rig)
		_copies.append(copy)


func sync(actor: Node3D, active: String, u: float) -> int:
	anchors.clear()
	if active not in PALETTES or not is_instance_valid(actor) or not actor.is_inside_tree():
		if not _skill.is_empty():
			reset()
		return 0
	var rig := actor.get(&"rig") as Skeleton3D
	if not is_instance_valid(rig) or not rig.is_inside_tree() or rig.is_queued_for_deletion():
		reset()
		return 0
	if _skill != active or _rig != rig:
		_bind(rig, str(actor.get(&"key")), active)
	if _copies.is_empty() or u <= .0 or u >= 1. or not rig.is_visible_in_tree():
		hide()
		return 0
	# 横移轴沿演武台，纵深始终留在演员后侧。手动转动镜头也能保留中央空隙。
	var camera := get_viewport().get_camera_3d()
	var across := camera.global_basis.x if camera else Vector3(.883, .0, -.469)
	across.y = .0
	across = across.normalized()
	var depth := across.cross(UP)
	var shown := 0
	var base := rig.global_transform
	var inverse := base.affine_inverse()
	for i in _copies.size():
		var copy := _copies[i]
		copy.global_transform = base
		var sign_side := -1. if i % 2 == 0 else 1.
		var lag := .057 * i if active != "zhang_heng_q" else .0
		var t := clampf((u - lag) / (1. - lag), .0, 1.)
		var alpha := smoothstep(.0, .145, t) * (1. - smoothstep(.71, .995, t))
		copy.visible = alpha > .012
		if not copy.visible:
			continue
		shown += 1
		var emerge := smoothstep(.0, .29, t)
		var drift := sin(PI * t)
		var spread := .0
		var rear := .0
		var yaw := .0
		var size := .0
		var sweep := Vector4.ZERO
		match active:
			"dong_ping_r":
				# 双枪左右拨开，内侧枪锋先亮，分身在枪背之后向外站定。
				spread = [.51, .64, .94][i] + .19 * emerge
				rear = [.72, .91, 1.53][i] - .42 * emerge
				yaw = sign_side * (.14 + .39 * emerge) - (.21 if i == 2 else .0)
				size = .72 if i < 2 else .65
				sweep = Vector4(-sign_side, .16, .09, lerpf(-1.51, 1.57, emerge))
			"sun_li_r":
				# 骑阵由纵深处赶到，两翼错开半步，从肩背向下揭开重甲。
				var advance := smoothstep(.0, .57, t)
				spread = [.53, .76, .97][i] + .15 * advance
				rear = [1.12, 1.43, 1.98][i] - .72 * advance
				yaw = .26 - sign_side * (.34 - .19 * advance)
				size = .75 if i < 2 else .67
				sweep = Vector4(.12 * sign_side, 1., .0, lerpf(-2.34, .32, emerge))
			"zhang_heng_q":
				# 两道镜像在同一高度分水。镜片朝彼此转回，再一同沉入水线。
				spread = .61 + .41 * emerge - .12 * smoothstep(.67, 1., t)
				rear = .72 + .13 * sign_side
				yaw = .31 - sign_side * (.14 + .47 * drift)
				size = .75
				sweep = Vector4(.0, -1., .0, lerpf(-.17, 2.31, emerge * (1. - smoothstep(.68, 1., t))))
			"ruan_brother_r":
				# 单人侧身，与真身并肩。逆向的斜切线从刀下飞升至头顶。
				spread = .7 + .34 * emerge
				rear = .91 - .51 * drift
				yaw = .83 - .38 * emerge
				size = .86
				sweep = Vector4(.71, -.86, .29, lerpf(-1.16, 2.31, emerge))
			"zou_yuan_w":
				# 双叶异向翻出，先见刀尖，腰身旋回后两侧掩合。
				spread = .76 + .31 * drift
				rear = .89 + sign_side * .21 * drift
				yaw = .27 + sign_side * (1.21 - 1.46 * emerge + .26 * t)
				size = .76
				sweep = Vector4(.83 * sign_side, -.49, .21, lerpf(-1.43, 2.09, emerge))
			"wang_dingliu_r":
				# 镜弦骤然绷开，分身急闪一步后稍稍回收。
				var dash := smoothstep(.0, .153, t)
				spread = .53 + .67 * dash - .19 * smoothstep(.16, .44, t)
				rear = .75 - .32 * drift
				yaw = .71 - .39 * dash
				size = .8
				sweep = Vector4(-1., .0, .0, lerpf(-1.28, 1.28, dash))
		var pivot := base.origin + across * (sign_side * spread) - depth * rear
		anchors.append(pivot)
		var facing := Basis(UP, yaw) * base.basis.scaled(Vector3.ONE * size)
		var pose := inverse * Transform3D(facing, pivot)
		var dye := copy.material_override as ShaderMaterial
		dye.set_shader_parameter(&"turn", pose.basis)
		dye.set_shader_parameter(&"offset_alpha", Vector4(pose.origin.x, pose.origin.y, pose.origin.z, alpha))
		dye.set_shader_parameter(&"reveal", sweep)
	visible = shown > 0
	return shown
