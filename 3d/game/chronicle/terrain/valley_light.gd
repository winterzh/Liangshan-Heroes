extends RefCounted
## A bake belongs to one immutable landscape. A historic save, procedural
## scenario or editor revision with a different bed must never inherit it.
const CHARTS:=["level1","level2","level3","level4","level5","level6","level7","level8","skirmish","skirmish_ai","wind_exercise","shuibo_baijing"]
const PATH:="res://materials/valley/"
const VERSION:=1

static func fingerprint(field)->String:
	var hasher:=HashingContext.new()
	hasher.start(HashingContext.HASH_SHA256)
	hasher.update(("%d/%s/%d/%d/"%[VERSION,field.level,field.w,field.h]).to_utf8_buffer())
	hasher.update(field.bed.to_byte_array())
	hasher.update(field.grid.to_byte_array())
	if field.editable:hasher.update(field.editable_signature.to_utf8_buffer())
	return hasher.finish().hex_encode()

static func bind(field)->bool:
	field.material.set_shader_parameter("valley_baked",false)
	field.material.set_shader_parameter("valley_transfer",null)
	if field.level not in CHARTS:return false
	var filename:String=PATH+field.level+".res"
	if not ResourceLoader.exists(filename):return false
	var map:=load(filename) as Texture2D
	if not map or map.get_meta("bed","")!=fingerprint(field):return false
	field.material.set_shader_parameter("valley_transfer",map)
	field.material.set_shader_parameter("valley_baked",true)
	return true
