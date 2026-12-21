extends "res://chronicle/ensemble/casting78.gd"
## 人物志的通用施法片段长约两秒。前段严格沿用战场出手，后段让人物送完
## 腰、臂和肘，再收回站姿。只在演武台使用，不延长战斗中的动作或判定。
# 从离手到展势的比例，躯干、右臂、左臂。轴向和持械限制与 Casting 一致。
const FINISH := [
	[THRUST, .20, Vector3(7,12,-3), Vector3(8,4,-6), Vector3(-13,8,18)],
	[CROSS, .26, Vector3(3,14,-5), Vector3(-14,3,7), Vector3(10,11,12)],
	[RIPOSTE, .28, Vector3(-5,-12,4), Vector3(16,14,17), Vector3(-9,3,1)],
	[CHOP, .19, Vector3(9,9,-5), Vector3(-23,5,-2), Vector3(-8,11,12)],
	[CRUSH, .20, Vector3(10,2,1), Vector3(-20,3,4), Vector3(-18,4,7)],
	[SPIN, .29, Vector3(-1,16,5), Vector3(1,17,19), Vector3(8,16,13)],
	[PALM, .25, Vector3(7,-13,-2), Vector3(-11,7,3), Vector3(15,5,-7)],
	[CLUTCH, .18, Vector3(-7,-10,4), Vector3(-13,4,20), Vector3(-8,0,16)],
	[FLING, .20, Vector3(8,16,3), Vector3(-14,10,-5), Vector3(-8,13,6)],
	[PIN, .24, Vector3(5,-9,-2), Vector3(12,1,-4), Vector3(-14,8,9)],
	[FAN, .32, Vector3(-4,-9,-3), Vector3(11,16,13), Vector3(-2,10,8)],
	[SIGHT, .34, Vector3(-2,-8,1), Vector3(-6,4,6), Vector3(4,2,18)],
	[ORDER, .23, Vector3(4,11,2), Vector3(11,15,10), Vector3(-13,5,3)],
	[BECKON, .31, Vector3(-5,-7,3), Vector3(11,5,19), Vector3(5,7,18)],
	[BELLOW, .32, Vector3(-10,-2,-2), Vector3(9,15,8), Vector3(12,14,10)],
	[CHANGE, .33, Vector3(7,12,4), Vector3(-8,14,4), Vector3(9,10,16)],
	[ROUSE, .36, Vector3(-6,11,-3), Vector3(20,12,11), Vector3(6,6,6)],
	[DRIVE, .22, Vector3(8,-9,-1), Vector3(-12,8,8), Vector3(4,3,-4)],
	[DIVE, .25, Vector3(9,11,-3), Vector3(3,1,-4), Vector3(-15,13,12)],
	[LEAP, .29, Vector3(-6,12,3), Vector3(17,9,6), Vector3(-11,12,15)],
	[SLIP, .24, Vector3(2,-14,7), Vector3(1,1,14), Vector3(8,16,-3)],
	[HIDE, .27, Vector3(7,10,-5), Vector3(10,1,17), Vector3(-13,2,6)],
	[STRIDE, .21, Vector3(4,-11,2), Vector3(-11,6,13), Vector3(16,5,-3)],
	[GUARD, .35, Vector3(-4,-11,-2), Vector3(5,4,4), Vector3(15,1,14)],
	[VEIL, .32, Vector3(3,9,2), Vector3(-11,4,-4), Vector3(-10,7,-6)],
	[CURE, .36, Vector3(-6,5,0), Vector3(13,9,12), Vector3(16,10,7)],
	[SIPHON, .29, Vector3(-5,10,-4), Vector3(12,1,6), Vector3(-11,0,18)],
	[WEAVE, .25, Vector3(3,-10,4), Vector3(-11,9,19), Vector3(15,5,8)],
	[WRITE, .31, Vector3(5,-11,-3), Vector3(-11,14,14), Vector3(6,1,1)],
	[STAMP, .19, Vector3(8,6,1), Vector3(-18,5,-4), Vector3(-4,11,9)],
	[CURSE, .28, Vector3(-4,-11,4), Vector3(6,2,8), Vector3(-12,14,18)],
	[SNARE, .26, Vector3(6,10,-2), Vector3(-13,1,2), Vector3(-12,4,-1)],
	[WALL, .29, Vector3(-7,4,3), Vector3(17,8,17), Vector3(21,13,10)],
	[WAVE, .37, Vector3(-3,11,-3), Vector3(8,17,14), Vector3(-6,17,12)],
	[STORM, .31, Vector3(7,-9,4), Vector3(-14,5,8), Vector3(14,7,13)],
	[ARC, .26, Vector3(-3,11,-2), Vector3(15,10,15), Vector3(-9,12,12)],
	[BELL, .25, Vector3(3,9,-1), Vector3(12,1,19), Vector3(-11,14,4)],
	[WHISTLE, .29, Vector3(-8,10,-3), Vector3(-4,13,5), Vector3(9,1,18)],
	[FLOURISH, .30, Vector3(3,15,5), Vector3(8,7,12), Vector3(-12,10,-2)],
	[SPILL, .32, Vector3(6,10,5), Vector3(-16,16,3), Vector3(-3,12,13)],
	[THUNDER, .21, Vector3(9,9,2), Vector3(-19,9,-4), Vector3(5,14,15)],
	[MUSTER, .34, Vector3(-4,-13,-5), Vector3(17,16,17), Vector3(-9,5,2)],
	[DIVIDE, .28, Vector3(-5,12,3), Vector3(6,20,5), Vector3(12,19,17)],
	[UNSEAL, .34, Vector3(-5,-2,0), Vector3(14,18,6), Vector3(11,19,2)],
]

var _id: String
var _finish: Array
var _pose: Array[Vector3] = []
var _power: float

func prepare(id: String) -> void:
	_id = id
	var entry: Array = SKILLS[id]
	_power = entry[1]
	for row in FINISH:
		if row[0] == entry[0]:
			_finish = row
			break
	# 缓存原动作离手当帧的三个旋转量，拖回时间线时不依赖上一帧的手位。
	if not is_instance_valid(_rig) or _finish.is_empty():return
	sample(id, 0, CONTACT, true, .0, CONTACT, 1.)
	_pose.assign([_torso,_right,_left])
	restore()

func _rest(index: int, p: float, delay: float) -> Vector3:
	var peak := float(_finish[1]) + delay
	var spring := smoothstep(.0, peak, p)
	var closing := smoothstep(peak + .052, .935 + delay, p)
	var end: Vector3 = _finish[index + 2]
	# 离手时的总力沿展势递减。高抬手臂先由胸腰卸力，再让肘与手腕跟上。
	return _pose[index].lerp(end * _power, spring) * (1. - closing)

func seek_pose(time: float, span: float) -> void:
	if time <= CONTACT or _pose.is_empty() or span <= .69:
		sample(_id, 0, time, time >= CONTACT, .0, time, span-time)
		return
	restore()
	var p := clampf((time - CONTACT) / (span - CONTACT), .0, 1.)
	if p >= .988 or not is_instance_valid(_rig):return
	_torso = _rest(0, p, -.032)
	_right = _rest(1, p, .0)
	_left = _rest(2, p, .009)
	_right.z = _rest(1, p, .039).z
	_left.z = _rest(2, p, .047).z
	_pose_bones()
