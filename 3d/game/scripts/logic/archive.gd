extends RefCounted
## A single local checkpoint plus a fallback. Never deserialise objects or execute saved scripts.
const Battle=preload("res://scripts/logic/battle_state.gd")
const Map=preload("res://maps/liangshan.gd")
const PATH:="user://liangshan_wind_v3.dat"
const MAGIC:="LSW3"
const LIMIT:=8*1024*1024

static func exists() -> bool:
	return FileAccess.file_exists(PATH) or FileAccess.file_exists(PATH+".prev")

static func digest(data:PackedByteArray) -> PackedByteArray:
	var hash:=HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(data)
	return hash.finish()

static func save(b:Battle,view:Dictionary={}) -> Error:
	if b.benchmark or b.mission.ended():
		return ERR_UNAVAILABLE
	var tmp:=PATH+".writing"
	var bytes:=var_to_bytes({"state":b.capture(),"view":view})
	if bytes.size()>LIMIT:
		return ERR_OUT_OF_MEMORY
	var file:=FileAccess.open(tmp,FileAccess.WRITE)
	if file==null:
		return FileAccess.get_open_error()
	file.store_buffer(MAGIC.to_ascii_buffer())
	file.store_buffer(digest(bytes))
	file.store_buffer(bytes)
	file.flush()
	var error:=file.get_error()
	file.close()
	if error!=OK:
		return error
	var dir:=DirAccess.open("user://")
	var local:=PATH.get_file()
	if FileAccess.file_exists(PATH) and not _read(PATH).is_empty():
		if FileAccess.file_exists(PATH+".prev"):
			error=dir.remove(local+".prev")
			if error!=OK:
				return error
		error=dir.rename(local,local+".prev")
		if error!=OK:
			return error
	elif FileAccess.file_exists(PATH):
		error=dir.remove(local)
		if error!=OK:
			return error
	return dir.rename(tmp.get_file(),local)

static func _read(path:String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file:=FileAccess.open(path,FileAccess.READ)
	if file==null or file.get_length()<=36 or file.get_length()>LIMIT+36:
		return {}
	if file.get_buffer(4).get_string_from_ascii()!=MAGIC:
		return {}
	var saved:=file.get_buffer(32)
	var bytes:=file.get_buffer(file.get_length()-36)
	if saved!=digest(bytes):
		return {}
	var result:Variant=bytes_to_var(bytes)
	if not result is Dictionary or not result.get("state") is Dictionary or not result.get("view") is Dictionary:
		return {}
	return result

static func resume(map:Map) -> Dictionary:
	for path in [PATH,PATH+".prev"]:
		var data:=_read(path)
		if data.is_empty():
			continue
		var next:=Battle.new()
		if next.restore(map,data.state):
			return {"state":next,"view":data.view,"backup":path!=PATH}
	return {}
