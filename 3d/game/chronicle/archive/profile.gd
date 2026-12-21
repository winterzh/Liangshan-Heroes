extends RefCounted
## A parseable prefix of a ConfigFile is still a partial write. Use one check
## for startup, staging, and rotating a good main profile into the backup.
const VERSION:=3
const LEGACY:=2
const FOOTER:="\n; LiangshanHeroes3D SHA256 "
const REQUIRED:=["records","support","options","medals"]

static func _complete(file:ConfigFile,sealed:bool)->bool:
	if not file.has_section("play"):return false
	var version:Variant=file.get_value("play","version",-1)
	if not version is int or version!=(VERSION if sealed else LEGACY):return false
	for key in REQUIRED:
		if not file.get_value("play",key,false) is Dictionary:return false
	var last:Variant=file.get_value("play","last",false)
	if not last is String or last.is_empty():return false
	for key in ["defense","last_defense"]:
		if sealed or file.has_section_key("play",key):
			if not file.get_value("play",key,false) is Dictionary:return false
	var medals:Dictionary=file.get_value("play","medals")
	for key in ["history","defense_history","stats","seen"]:
		if medals.has(key) and not medals[key] is Dictionary:return false
	for row in medals.get("seen",{}).values():
		if not row is Dictionary:return false
	return true

static func read(path:String,legacy:=true)->ConfigFile:
	if not FileAccess.file_exists(path):return null
	return _decode(FileAccess.get_file_as_string(path),legacy)

static func _decode(raw:String,legacy:bool)->ConfigFile:
	if raw.is_empty():return null
	# Search only the trailing record. A player-authored name may contain
	# the words in the footer as part of its quoted text.
	var end:=raw.rfind(FOOTER)
	var sealed:=end>=0
	if sealed:
		var content:=raw.left(end)
		if raw.substr(end)!=FOOTER+content.sha256_text()+"\n":return null
		raw=content
	elif not legacy:
		return null
	var file:=ConfigFile.new()
	if file.parse(raw)!=OK or not _complete(file,sealed):return null
	return file

static func recover(path:String)->ConfigFile:
	var file:=read(path)
	if file:return file
	# A power cut after the rotation may leave a fully validated staging file.
	# A partial staging file must never displace an intact backup.
	file=read(path+".writing",false)
	if file:return file
	return read(path+".bak")

static func stamp(path:String)->String:
	return FileAccess.get_sha256(path) if FileAccess.file_exists(path) else ""

static func write(path:String,file:ConfigFile,expected:String)->bool:
	if not _complete(file,true):return false
	var pending:=path+".writing"
	var backup:=path+".bak"
	if DirAccess.dir_exists_absolute(pending):return false
	var text:=file.encode_to_text()
	var bytes:=(text+FOOTER+text.sha256_text()+"\n").to_utf8_buffer()
	var output:=FileAccess.open(pending,FileAccess.WRITE)
	if not output:return false
	output.store_buffer(bytes)
	output.flush()
	var status:=output.get_error()
	output.close()
	if status!=OK:return false
	# Compare and parse the very same bytes read back from disk. Keep the
	# seal, schema and stale-primary checks independent of the source object.
	var staged:=FileAccess.get_file_as_bytes(pending)
	if staged!=bytes or not _decode(staged.get_string_from_utf8(),false):return false
	# Older launchers do not participate in the lock. Check again after
	# staging so that a changed primary isn't silently rolled back.
	if stamp(path)!=expected:return false
	var moved:=""
	if FileAccess.file_exists(path):
		# Only a complete primary can replace the backup. Preserve a damaged
		# primary separately so recovery never destroys the player's evidence.
		moved=backup if read(path) else path+".bad-"+str(Time.get_ticks_usec())
		if DirAccess.rename_absolute(path,moved)!=OK:return false
	if DirAccess.rename_absolute(pending,path)==OK:return true
	if moved!="" and not FileAccess.file_exists(path):DirAccess.copy_absolute(moved,path)
	return false
