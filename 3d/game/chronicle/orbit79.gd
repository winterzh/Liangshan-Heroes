extends RefCounted
## 战场与本地赏景共用。输入层决定哪些组合键可用，环绕只读取经过的实时时间。
const KEYS:=[KEY_BRACKETLEFT,KEY_BRACKETRIGHT,KEY_BACKSLASH]
const STEP:=15.
const SECONDS:=.16
var held:int=KEY_NONE
var _start:=.0
var _goal:=.0
var _left:=.0


static func code(event:InputEventKey)->int:
	return event.keycode if event.keycode in KEYS else event.physical_keycode


func active()->bool:
	return held!=KEY_NONE or _left>.0


func stop()->void:
	held=KEY_NONE
	_left=.0


func release(event:InputEventKey)->void:
	if held==event.keycode or held==event.physical_keycode:held=KEY_NONE


func press(value:int,heading:float)->void:
	if value==held or value not in [KEY_BRACKETLEFT,KEY_BRACKETRIGHT]:return
	# 快速连按时保留尚未走完的角度，反向点按可抵消上一步。
	held=value
	_start=heading
	_goal=(_goal if _left>.0 else heading)+(-STEP if value==KEY_BRACKETLEFT else STEP)
	_left=SECONDS


func advance(heading:float,delta:float)->float:
	if _left>.0:
		var travel:=minf(_left,delta)
		_left-=travel
		delta-=travel
		# 起步速度为零，到达步长时的一阶导数与持续旋转一致。
		var u:=1.-_left/SECONDS
		heading=lerpf(_start,_goal,u*u*(2.-u))
	if held!=KEY_NONE and delta>.0:
		heading+=(-1. if held==KEY_BRACKETLEFT else 1.)*STEP/SECONDS*delta
	return heading
