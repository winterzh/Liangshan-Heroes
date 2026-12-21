extends RefCounted
## 本地关卡只在选中时解析，战局只能读取已通过完整校验的内容。
const Schema=preload("res://chronicle/scenarios/schema.gd")
const FOLDER:="user://scenarios"
const MAX_BYTES:=1048576
const Bounded=preload("res://chronicle/core/bounded_json.gd")
const MAX_DEPTH:=Bounded.MAX_DEPTH

static func _folder()->DirAccess:
	var parent:=DirAccess.open("user://")
	if not parent or not parent.dir_exists("scenarios") or parent.is_link("scenarios"):return null
	return DirAccess.open(FOLDER)

static func _local(folder:DirAccess,file:String)->bool:
	return folder!=null and file.is_valid_filename() and file.get_extension().to_lower()=="json" \
		and not file.get_basename().is_empty() and not folder.is_link(file) and folder.file_exists(file)

static func entries()->Array:
	var rows:=[]
	var folder:=_folder()
	if folder:
		for file in folder.get_files():
			if _local(folder,file):
				rows.append({"file":file,"name":file.get_basename(),"description":file})
	return rows

static func _bounded(bytes:PackedByteArray)->bool:
	return Bounded.check(bytes)

static func read(file:String,expected:="")->Dictionary:
	return _read(file,expected,false)

static func read_draft(file:String,expected:="")->Dictionary:
	return _read(file,expected,true)

static func _read(file:String,expected:String,editing:bool)->Dictionary:
	if not _local(_folder(),file):return {}
	var stream:=FileAccess.open(FOLDER.path_join(file),FileAccess.READ)
	if not stream:return {}
	var size:=stream.get_length()
	if size<=0 or size>MAX_BYTES:return {}
	var bytes:=stream.get_buffer(size)
	stream.close()
	if bytes.size()!=size:return {}
	var hash:=HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(bytes)
	var stamp:=hash.finish().hex_encode()
	if expected!="" and expected!=stamp:return {}
	return decode(bytes,editing,stamp)

static func decode(bytes:PackedByteArray,editing:bool,stamp:="")->Dictionary:
	if bytes.is_empty() or bytes.size()>MAX_BYTES or not _bounded(bytes):return {}
	if bytes.size()>=3 and bytes[0]==239 and bytes[1]==187 and bytes[2]==191:bytes=bytes.slice(3)
	var text:=bytes.get_string_from_utf8()
	if text.to_utf8_buffer()!=bytes or text.contains("\\u0000"):return {}
	var parser:=JSON.new()
	if parser.parse(text)!=OK:return {}
	var data:=Schema.draft(parser.data) if editing else Schema.prepare(parser.data)
	if data.is_empty():return {}
	return {"data":data,"stamp":stamp}
