extends "res://chronicle/core/liangshan_height.gd"
const Config := preload("res://chronicle/core/campaign_environment.gd")
var style := ""

func _profile(p: Vector2) -> float:
	return Config.height_profile(style,p,width-1,height-1)
