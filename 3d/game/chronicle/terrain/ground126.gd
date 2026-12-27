extends RefCounted
## 马场、街道和战役大图使用同一套按米采样的表面，母材保留各幅地图的气候和用色。
static func apply(material:ShaderMaterial)->void:
	material.set_shader_parameter("loam126",preload("res://materials/ground126_loam.png"))
	material.set_shader_parameter("slate126",preload("res://materials/ground126_slate.png"))
	material.set_shader_parameter("sward126",preload("res://materials/ground126_sward.png"))
