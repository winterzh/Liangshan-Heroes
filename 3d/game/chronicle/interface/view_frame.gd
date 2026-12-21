extends RefCounted
## 战场标记和小地图各持有一份观察记录。用实际投影判断，不按帧数跳过镜头运动或震屏。
var _camera_id:=0
var _pose:=Transform3D.IDENTITY
var _lens:=Projection.IDENTITY
var _viewport:=Rect2()

func changed(camera:Camera3D)->bool:
	var id:=camera.get_instance_id()
	var pose:=camera.get_camera_transform()
	var lens:=camera.get_camera_projection()
	var viewport:=camera.get_viewport().get_visible_rect()
	if id==_camera_id and pose==_pose and lens==_lens and viewport==_viewport:return false
	_camera_id=id
	_pose=pose
	_lens=lens
	_viewport=viewport
	return true
