class_name RTSCamera
extends Node2D
const EDGE := 30.0          # 边缘滚屏触发像素
const PANEL_H_FULL := 158.0     # 底部面板展开高度
const PANEL_H_COLLAPSED := 92.0 # 无选中时矮条：小地图 + 提示
## 当前底部面板高度（像素）。SagaHUD 在收起/展开时改写；镜头边缘滚屏与点击判定每帧读取。
static var PANEL_H := PANEL_H_FULL

var pan_speed := 750.0
var _mid_drag := false
# 自动镜头（AI友好模式·全员托管）：接管时关闭边缘滚屏，但玩家显式操作(方向键/滚轮/拖拽)仍可临时夺回
var auto_driving := false
const USER_HOLD := 2.5      # 玩家显式操控后，自动镜头让位的保持秒数
var _user_input_t := 0.0


## 玩家近期是否在显式操控镜头（方向键/缩放键/滚轮/拖拽/手势）——供自动镜头让位。
func user_controlling() -> bool:
	return _user_input_t > 0.0
var _shake := 0.0          # 当前屏震强度（像素），逐帧衰减
var _shake_ph := 0.0       # 抖动相位
# 触摸：双指捏合缩放 / 双指平移
var touch_mode := false
var _touches := {}         # index -> 当前位置
var _pinch_d := 0.0        # 上一帧双指间距
var _pinch_mid := Vector2.ZERO


## 路线定位也是主动移镜，和拖拽一样暂时停下自动跟拍。
func hold_manual_view() -> void:
	_user_input_t = USER_HOLD


var zoom:=Vector2.ONE*1.1
var limit_left:=0
var limit_top:=0
var limit_right:=0
var limit_bottom:=0
var offset:=Vector2.ZERO
var viewport_bridge:Node
func clamp_to_limits()->void:
	if viewport_bridge:viewport_bridge.goto_legacy(position,zoom.x)

func force_update_scroll()->void:
	clamp_to_limits()

func view_center()->Vector2:
	return position

func _process(dt:float)->void:
	_user_input_t=maxf(0.,_user_input_t-dt)
	_shake=maxf(0.,_shake-dt*19.)
func add_shake(amount: float) -> void:
	_shake = minf(maxf(_shake, amount), 9.0)
