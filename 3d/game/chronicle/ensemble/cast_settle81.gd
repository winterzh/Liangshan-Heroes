extends RefCounted
## 战斗施法的卸力层。只读已混合的姿势和当前片段时钟，重采样与回看不需要上一帧。
## 双手、弦心、兵器与胸骨的整条世界轨迹不变。这里只转动骨轴，不伸缩骨段。

# 预备重心、回劲峰值（各自阶段的比例）、卸力时长上限（秒）。
const COMMAND := Vector3(.56, .25, .369)
const FAN := Vector3(.52, .34, .344)
const CLOUD := Vector3(.47, .36, .443)
const SPEAR := Vector3(.61, .22, .336)
const BOW := Vector3(.55, .19, .374)
const CRUSH := Vector3(.51, .21, .396)
const TWIN := Vector3(.59, .28, .371)

# 明确匹配原角色、原片段。右臂、左臂的出力比例，腰转、点头和顾盼的角度。
const CUES := {
	"song_rally": ["song_jiang", "Rally", COMMAND, .87, .62, Vector3(3.2, 2.6, -2.2)],
	"song_banner": ["song_jiang", "Banner", CLOUD, .53, .92, Vector3(-3.7, 2.3, 2.4)],
	"song_fire": ["song_jiang", "FireOrder", COMMAND, 1., .53, Vector3(4.4, 3.5, -2.5)],
	"song_lead": ["song_jiang", "Edict", FAN, .72, .87, Vector3(-2.8, 3.1, 1.2)],

	"gong_blackrain": ["gongsun_sheng", "Cloudburst", CLOUD, .75, .94, Vector3(-3.3, 3.5, 2.3)],
	"gong_icewall": ["gongsun_sheng", "FrostWall", FAN, .72, .81, Vector3(2.9, 2.2, -1.1)],
	"gong_slow": ["gongsun_sheng", "BeastCall", COMMAND, .56, .9, Vector3(-3.2, 2.3, 2.6)],
	"gong_dragon": ["gongsun_sheng", "DragonSeal", CLOUD, 1., .69, Vector3(4.5, 3.2, -3.1)],

	"lin_thrust": ["lin_chong", "SpearRush", SPEAR, .88, .43, Vector3(3.7, 2.1, -1.2)],
	"lin_sweep": ["lin_chong", "SpearGuard", COMMAND, .49, .67, Vector3(-2.1, 1.5, 1.8)],
	"lin_counter": ["lin_chong", "SpearCounter", SPEAR, .65, .46, Vector3(-2.7, 1.5, 2.1)],
	"lin_finish": ["lin_chong", "SpearFinish", CRUSH, .95, .64, Vector3(4.3, 3.3, -2.4)],
	"lin_chrono": ["lin_chong", "Challenge", CLOUD, .63, .85, Vector3(-4.2, -2.1, 2.6)],

	"wu_yong_q": ["wu_yong", "Cast", FAN, .57, .89, Vector3(-2.7, 1.9, 2.1)],
	"wu_yong_w": ["wu_yong", "Cast", CLOUD, .89, .44, Vector3(3.2, 1.7, -2.4)],
	"wu_yong_r": ["wu_yong", "Cast", COMMAND, .84, .72, Vector3(-3.2, 3.2, 1.6)],
	"wu_fire": ["wu_yong", "Cast", COMMAND, .91, .46, Vector3(3.5, 3.1, -2.2)],

	"hua_blink": ["hua_rong", "SkyStep", TWIN, .56, .72, Vector3(-2.9, 1.8, 2.5)],
	"hua_rain": ["hua_rong", "ArrowRain", BOW, .91, .34, Vector3(3.1, 2.7, -1.4)],
	"hua_pin": ["hua_rong", "PinShot", BOW, .82, .26, Vector3(2.6, 1.7, -.8)],
	"hua_blade": ["hua_rong", "FarShot", BOW, 1., .32, Vector3(3.8, 2.4, -1.6)],

	"lu_zhishen_q": ["lu_zhishen", "Earthstrike", CRUSH, 1., .81, Vector3(4.6, 3.8, -1.7)],
	"lu_zhishen_w": ["lu_zhishen", "ZenCharge", CLOUD, .61, .79, Vector3(-2.7, -2.3, 1.3)],
	"lu_zhishen_r": ["lu_zhishen", "MountainSlam", CRUSH, .89, 1., Vector3(-4.2, 4.4, 2.2)],

	"wu_tigers": ["wu_song", "TigerCall", COMMAND, .64, .96, Vector3(-4.1, -2.8, 2.6)],
	"wu_wine": ["wu_song", "WineBowl", CLOUD, .47, .73, Vector3(2.7, 2.8, -1.6)],
	"wu_blades": ["wu_song", "TwinBlades", TWIN, .98, .76, Vector3(4.2, 2.3, -3.1)],
	"wu_drunkgod": ["wu_song", "DrunkenGod", CLOUD, .78, .94, Vector3(-4.5, -3.2, 3.1)],

	"li_axes": ["li_kui", "AxeOrbit", TWIN, 1., .86, Vector3(4.8, 3.6, -2.9)],
	"li_charge": ["li_kui", "AxeCharge", SPEAR, .82, .93, Vector3(-3.3, 2.7, 1.7)],
	"li_fury": ["li_kui", "BloodFury", CRUSH, .91, 1., Vector3(-4.3, -3.7, 2.8)],
}

const BONES := [
	&"Spine", &"Chest", &"Neck",
	&"Clavicle.R", &"UpperArm.R", &"Forearm.R", &"Hand.R",
	&"Clavicle.L", &"UpperArm.L", &"Forearm.L", &"Hand.L",
]
const PARENTS := [-1, 0, 1, 1, 3, 4, 5, 1, 7, 8, 9]
var _rig: Skeleton3D
var _idx := PackedInt32Array()
var _raw: Array[Quaternion] = []
var active := false

func _init(rig: Skeleton3D) -> void:
	if not rig: return
	for slot in BONES.size():
		var joint := rig.find_bone(BONES[slot])
		if joint < 0: return
		var parent: int = PARENTS[slot]
		if parent >= 0 and rig.get_bone_parent(joint) != _idx[parent]: return
		_idx.append(joint)
	_raw.resize(BONES.size())
	_rig = rig

func restore() -> void:
	if not active: return
	active = false
	if not is_instance_valid(_rig): return
	for i in _idx.size():
		_rig.set_bone_pose_rotation(_idx[i], _raw[i])

# 在原动作两侧各留一段无偏移的离手窗口。肩胛先卸力，肘与腕顺次跟上。
# 重心只回摆一次，首尾和每次换向速度都为零。出招时没有这次回摆。
static func _wave(t: float, peak: float, spring: float) -> float:
	if t < peak: return smoothstep(.0, peak, t)
	var turn := .79 + peak * .21
	if t < turn: return lerpf(1., spring, smoothstep(peak, turn, t))
	return spring * (1. - smoothstep(turn, 1., t))

func sample(cue: Array, time: float, contact: float, span: float, fade: float) -> void:
	restore()
	if not is_instance_valid(_rig): return
	var beat: Vector3 = cue[2]
	var prepare := time < contact
	var duration := contact - .035 if prepare else minf(beat.z, span - contact - .033)
	var t := time if prepare else time - contact - .018
	if t <= .0 or t >= duration or duration <= .08: return
	t /= duration
	var weight := smoothstep(.0, time + fade, time) if fade > .0001 else 1.
	var peak := beat.x if prepare else beat.y
	var spring := .0 if prepare else -.18
	var strength := weight * (-.49 if prepare else 1.)
	var core := strength * _wave(t, peak, spring)
	var shoulder := strength * _wave(t, peak + .056, spring)
	var elbow := strength * _wave(t, peak + .132, spring)
	var wrist := strength * _wave(t, peak + .225, spring)
	var neck := strength * _wave(t, peak + .179, spring)
	for i in _idx.size():
		_raw[i] = _rig.get_bone_pose_rotation(_idx[i])
	active = true
	# 腰绕实际胸骨连线扭转，胸骨以同幅度抵消。保持接在胸骨上的弦心和器物。
	var degrees: Vector3 = cue[5]
	var axis := _rig.get_bone_pose_position(_idx[1]).normalized()
	if not axis.is_zero_approx():
		var twist := Quaternion(axis, deg_to_rad(degrees.x * core))
		_write(0, _raw[0] * twist)
		_write(1, twist.inverse() * _raw[1])
	var nod := Quaternion(Vector3.RIGHT, deg_to_rad(degrees.y * neck))
	var look := Quaternion(Vector3.UP, deg_to_rad(degrees.z * (neck - .32 * core)))
	_write(2, _raw[2] * look * nod)
	_arm(3, -1., cue[3], shoulder, elbow, wrist)
	_arm(7, 1., cue[4], shoulder, elbow, wrist)

func _arm(slot: int, side: float, power: float, shoulder: float, elbow: float, wrist: float) -> void:
	# 全部轴向在各自的父骨局部求解。锁骨绕锁骨根到腕心的连线，肘绕肩腕连线。
	# 两根转轴都穿过同一腕心，因此无需拉长骨段或在快动作中追赶目标。
	var upper := _raw[slot + 1]
	var lower := _raw[slot + 2]
	var collar := _rig.get_bone_pose_position(_idx[slot + 1])
	var humerus := _rig.get_bone_pose_position(_idx[slot + 2])
	var ulna := _rig.get_bone_pose_position(_idx[slot + 3])
	var span := humerus + lower * ulna
	var reach := collar + upper * span
	if minf(reach.length_squared(), span.length_squared()) < .01 or ulna.length_squared() < .001: return
	var shoulder_axis := reach.normalized()
	var elbow_axis := span.normalized()
	var fore_axis := ulna.normalized()
	# 武器横穿身前时肘平面会翻面。按力臂连续衰减，伸直和贴肋都平滑过渡。
	var inverse := _raw[slot].inverse()
	var towards := inverse * Vector3.DOWN
	var down := shoulder_axis.cross(collar).dot(towards)
	var drop := down / sqrt(.070 * .070 + down * down)
	var outside := inverse * (Vector3.RIGHT * side)
	var lever := elbow_axis.cross(humerus).dot(upper.inverse() * outside)
	var flare := lever / sqrt(.077 * .077 + lever * lever)
	if elbow < .0:
		var edge := (collar + upper * humerus).dot(outside)
		flare *= smoothstep(.045, .305, edge)
	var a := Quaternion(shoulder_axis, deg_to_rad(4.8 * shoulder * drop * power))
	var b := Quaternion(elbow_axis, deg_to_rad(8.4 * elbow * flare * power))
	# 旋前/旋后由前臂和手腕分担，最终手掌方向严格还原。袖口随小臂，
	# 手指、箭、枪杆、双斧则继续使用原动作的握持姿势。
	var delta := ((upper * lower).inverse() * a * upper * b * lower).normalized()
	var along := Vector3(delta.x, delta.y, delta.z).dot(fore_axis)
	var roll := deg_to_rad(3.1 * side * power * wrist) - .95 * along
	var c := Quaternion(fore_axis, roll)
	_write(slot, _raw[slot] * a)
	_write(slot + 1, upper * b)
	_write(slot + 2, lower * c)
	_write(slot + 3, (delta * c).inverse() * _raw[slot + 3])

func _write(slot: int, q: Quaternion) -> void:
	_rig.set_bone_pose_rotation(_idx[slot], q.normalized())
