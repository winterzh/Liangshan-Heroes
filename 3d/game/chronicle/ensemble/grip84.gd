@tool
extends RefCounted
## 李逵两套造型共用握点。GLB 原钢面朝斧背，绕各自的柄转半周。
## 手指、手腕、木柄中心线和动画都留在原位。飞行解算在原网格空间进行。
static func palm(hand: int) -> Vector3:
	return Vector3(.37 if hand == 0 else -.37, .85, .142)

static func shaft(hand: int) -> Vector3:
	return Vector3(.11 if hand == 0 else -.11, -.48, .87).normalized()

static func roll(hand: int) -> Transform3D:
	var center := palm(hand)
	var spin := Basis(shaft(hand), PI)
	return Transform3D(spin, center - spin * center)

static func raw_edge(hand: int, jiangzhou: bool) -> Vector3:
	var axis := shaft(hand)
	return palm(hand) + axis * .431 + axis.cross(Vector3.RIGHT).normalized() * (.220201 if jiangzhou else .220)

static func strike(hand: int, jiangzhou: bool) -> Vector3:
	return roll(hand) * raw_edge(hand, jiangzhou)
