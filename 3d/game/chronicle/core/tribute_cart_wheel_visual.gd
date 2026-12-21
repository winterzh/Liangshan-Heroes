extends RefCounted

static func owns_registration(unit)->bool:
	return is_instance_valid(unit) and unit.key in ["chao_gai","wu_yong","gongsun_sheng","liu_tang","ruan_xiaoer","ruan_xiaowu","ruan_xiaoqi"] and unit.art_variant=="hn_"+unit.key and is_instance_valid(unit.map)

static func enabled(unit)->bool:
	return owns_registration(unit) and unit._campaign_tribute_push_active()

static func phase_delta(unit,actual_delta:Vector2,_body_size:float)->float:
	return actual_delta.length()/5.18 if enabled(unit) else .0
