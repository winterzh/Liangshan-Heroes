extends Node3D
## 只消费结算帧提供的逻辑坐标。连雷按命中顺序逐段呈现，余震沿八道原裂翻起。
const Cloud=preload("res://chronicle/trials/artifacts/storm_cloud126.gd")
const Ground=preload("res://chronicle/trials/artifacts/storm_ground126.gd")
var cloud:Cloud
var ground:Ground
var _host
var _low:=false

func bind(host)->void:
	_host=host
	_low=host.quality==0 or OS.has_feature("mobile") or RenderingServer.get_current_rendering_method()=="mobile"
	var room=host.get_parent()
	if room and "heroes" in room:
		if "gongsun_sheng" in room.heroes:
			cloud=Cloud.new(self,host,_low)
			cloud.warm()
		if "lu_zhishen" in room.heroes:ground=Ground.new(self,host,_low)

func manifest(kind:String,point:Vector2,data:Dictionary)->void:
	if not is_instance_valid(_host) or _host.released or not point.is_finite():return
	match kind:
		"dragon","bolt":
			if not cloud:cloud=Cloud.new(self,_host,_low)
			cloud.strike(kind,point,data)
		"quake":
			if not ground:ground=Ground.new(self,_host,_low)
			ground.strike(point,data)

func tick(dt:float)->void:
	if dt<=.0 or not is_instance_valid(_host) or _host.released:return
	if cloud:cloud.tick(dt)
	if ground:ground.tick(dt)
