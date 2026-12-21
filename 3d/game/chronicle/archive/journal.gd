extends RefCounted
## Local-only checkpoints. Never decode objects or accept a filename from the payload.
const ROOT:="user://march"
const CLASSIC:="classic"
const EXERCISE:="exercise"
const SLOTS:=["quick","one","two","three"]
const CAP:=67108864
const SIGNATURE:="LS3DRUN1"
const SCHEMA:=1

static func digest(bytes:PackedByteArray)->PackedByteArray:
	var hasher:=HashingContext.new()
	hasher.start(HashingContext.HASH_SHA256)
	hasher.update(bytes)
	return hasher.finish()

static func file_for(slot:String,backup:=false)->String:
	if slot not in SLOTS and slot not in [CLASSIC,EXERCISE]:return ""
	return ROOT+"/"+slot+".bin"+(".bak" if backup else "")

static func load_file(path:String)->Dictionary:
	if path=="" or not FileAccess.file_exists(path):return {}
	var f:=FileAccess.open(path,FileAccess.READ)
	if not f or f.get_length()<64 or f.get_length()>CAP+44:return {}
	if f.get_buffer(8).get_string_from_ascii()!=SIGNATURE:return {}
	var size:=f.get_32()
	if size<20 or size+44!=f.get_length():return {}
	var check:=f.get_buffer(32)
	var raw:=f.get_buffer(size)
	f.close()
	if raw.size()!=size or digest(raw)!=check:return {}
	var record:Variant=bytes_to_var(raw)
	if not record is Dictionary or record.get("schema")!=SCHEMA:return {}
	for key in ["meta","camera","options","world"]:
		if not record.get(key) is Dictionary:return {}
	if not record.get("run") is String or record.run.is_empty():return {}
	if not record.meta.has_all(["id","title","stamp","timestamp","elapsed","note"]):return {}
	if record.meta.id!=record.options.get("id"):return {}
	# Scenarios can select an internal level name, distinct from the menu mode.
	if record.meta.id in ["skirmish","custom_defense"] and record.world.get("level")!=record.meta.id:return {}
	for name in ["id","title","stamp","note"]:
		if not record.meta[name] is String:return {}
	for name in ["timestamp","elapsed"]:
		var v:Variant=record.meta[name]
		if not (v is float or v is int) or not is_finite(float(v)) or v<0:return {}
	if not record.world.get("root") is Dictionary or record.world.root.get("time_played")!=record.meta.elapsed:return {}
	return record

const Gate=preload("res://chronicle/archive/write_gate.gd")

static func write(slot:String,record:Dictionary,rejected_digest:="")->bool:
	if (record.get("options",{}).get("id","")=="wind_exercise")!=(slot==EXERCISE):return false
	var path:=file_for(slot)
	if path.is_empty():return false
	if DirAccess.make_dir_recursive_absolute(ROOT)!=OK or not Gate.claim(path):return false
	var ok:=_write_locked(slot,path,record,rejected_digest)
	Gate.release(path)
	return ok

static func _write_locked(slot:String,path:String,record:Dictionary,rejected_digest:String)->bool:
	record.schema=SCHEMA
	var raw:=var_to_bytes(record)
	if raw.is_empty() or raw.size()>CAP:return false
	var temp:=path+".pending"
	var f:=FileAccess.open(temp,FileAccess.WRITE)
	if not f:return false
	f.store_buffer(SIGNATURE.to_ascii_buffer())
	f.store_32(raw.size())
	f.store_buffer(digest(raw))
	f.store_buffer(raw)
	f.flush()
	var result:=f.get_error()
	f.close()
	if result!=OK or load_file(temp).is_empty():return false
	var bak:=file_for(slot,true)
	if FileAccess.file_exists(path):
		if (rejected_digest=="" or FileAccess.get_sha256(path)!=rejected_digest) and not load_file(path).is_empty():
			if DirAccess.rename_absolute(path,bak)!=OK:return false
		else:
			# Keep an unreadable primary alongside any last good backup.
			if DirAccess.rename_absolute(path,path+".bad-"+str(Time.get_ticks_usec()))!=OK:return false
	if DirAccess.rename_absolute(temp,path)==OK:return true
	if FileAccess.file_exists(bak) and not FileAccess.file_exists(path):
		DirAccess.copy_absolute(bak,path)
	return false

static func list_slots()->Array:
	var rows:=[]
	for i in SLOTS.size():
		var slot:String=SLOTS[i]
		for backup in [false,true]:
			var path:=file_for(slot,backup)
			if not FileAccess.file_exists(path):continue
			var data:=load_file(path)
			var label:="快速存档" if i==0 else "战局 %d"%i
			if backup:label+=" · 上一次"
			var row:Dictionary=data.get("meta",{"title":"无法读取","timestamp":0,"elapsed":0.,"stamp":"","note":"此档保留，可尝试上次的备份。"}).duplicate()
			row.title=label+" · "+str(row.title)
			row.slot=slot
			row.backup=backup
			row.valid=not data.is_empty()
			rows.append(row)
	rows.sort_custom(func(a,c):return a.timestamp>c.timestamp)
	return rows
