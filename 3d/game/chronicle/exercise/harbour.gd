extends "res://scripts/field_world.gd"
## 沿用梁山泊原型的村舍、寨门、码头、桥梁、三层祭台和林带。
## 光照、水面、雾、风与可交互单位由正式三维场景维护。
var ritual=preload("res://effects/ritual.gd").new()

func populate(host,shore:Map)->void:
	map=shore
	geo=host.geo
	camera=host.camera
	wood=host.wood
	hull=host.hull
	cloth=host.cloth
	fog_mask=geo.sight
	rng.seed=87190
	climate.free()
	climate=null
	_village(true)
	_forest()
	add_child(ritual)
	ritual.setup(map.world(Map.at(Map.WIND)))

func observe(eye:Vector3,_target:Vector3,dusk:float)->void:
	for node in lights:
		node.light_energy=float(node.get_meta("output",1.))*smoothstep(.07,.63,dusk)
		node.visible=node.light_energy>.02 and node.position.distance_to(eye)<74.

func rite(level,now:float,air:float,quality:int)->void:
	var elapsed:float=-1.
	if level.step==level.Phase.WIND and level.channel>=.0:elapsed=level.channel
	elif level.wind_at>=0. and level.elapsed-level.wind_at<.136:
		elapsed=2.+level.elapsed-level.wind_at
	stone.set_shader_parameter("ritual",smoothstep(.28,.94,elapsed)*(1.-smoothstep(1.65,2.,elapsed)))
	ritual.sync(elapsed,quality,now,air,1.)
