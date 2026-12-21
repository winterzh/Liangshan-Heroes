extends RefCounted
## Only the current game's scenario shelf is writable. Imports are plain text.
## The on-disk digest the player actually opened guards an in-place save.
const Books=preload("res://chronicle/scenarios/library.gd")
const Schema=preload("res://chronicle/scenarios/schema.gd")
const RESERVED:=["AUX","CON","PRN","NUL","CLOCK$","CONIN$","CONOUT$","LPT¹","LPT²","LPT³","COM¹","COM²","COM³"]

static func safe_title(source:String)->String:
	var clean:=""
	for ch in source.strip_edges():
		var code:=ch.unicode_at(0)
		if code<32 or code==127 or ch in ["/","\\",":","*","?","\"","<",">","|","%"]:
			clean+="_"
		else:
			clean+=ch
	clean=clean.strip_edges().left(86).strip_edges().rstrip(". ").lstrip(". ")
	if clean.is_empty():return "未命名关卡"
	var base:=clean.get_slice(".",0).strip_edges().to_upper()
	if base in RESERVED or (base.length()==4 and (base.begins_with("COM") or base.begins_with("LPT")) and base[3].is_valid_int()):
		clean="_"+clean
	return clean

static func next_file(title:String,copy:=false)->String:
	var folder:=Books._folder()
	var prefix:=safe_title(safe_title(title).left(68))
	if copy:prefix+=" · 副本"
	var next:=prefix+".json"
	var index:=2
	while folder and (folder.file_exists(next) or folder.is_link(next) or folder.dir_exists(next)):
		next=prefix+" ("+str(index)+").json"
		index+=1
	return next

static func encode(value:Variant)->Variant:
	if value is Color:
		var c:Color=value
		if c.r>1. or c.g>1. or c.b>1. or c.a>1.:return str(c)
		return c.to_html(true)
	if value is Dictionary:
		var data:={}
		for key in value:data[key]=encode(value[key])
		return data
	if value is Array:
		var rows:=[]
		for item in value:rows.append(encode(item))
		return rows
	return value

static func export_text(source:Dictionary)->String:
	var verified:=Schema.draft(source)
	if verified.is_empty():return ""
	var text:=JSON.stringify(encode(verified),"",false,true)
	var bytes:=text.to_utf8_buffer()
	if Books.decode(bytes,true).is_empty():return ""
	return text

static func parse(text:String)->Dictionary:
	if text.length()>Books.MAX_BYTES:return {}
	return Books.decode(text.to_utf8_buffer(),true).get("data",{})

static func error(note:String)->Dictionary:
	return {"ok":false,"message":note}

static func _match(folder:DirAccess,file:String,expected:String)->bool:
	if folder.is_link(file) or folder.dir_exists(file):return false
	if not folder.file_exists(file):return expected.is_empty()
	if expected.is_empty():return false
	return not Books.read_draft(file,expected).is_empty()

static func store(source:Dictionary,file:String,expected:="")->Dictionary:
	if not file.is_valid_filename() or file.get_extension().to_lower()!="json" or file.get_basename().strip_edges().is_empty():
		return error("关卡文件名无法使用。")
	if expected.is_empty() and safe_title(file.get_basename())!=file.get_basename():
		return error("请选择有效的本地关卡名。")
	var payload:=export_text(source)
	if payload.is_empty():return error("无法保存，检查内容、数字范围及文件大小。")
	var user:=DirAccess.open("user://")
	if not user or user.is_link("scenarios"):return error("本作的关卡目录不可用。")
	if not user.dir_exists("scenarios") and user.make_dir("scenarios")!=OK:
		return error("无法建立本地关卡目录。")
	var folder:=Books._folder()
	if not folder:return error("无法打开本地关卡目录。")
	if not _match(folder,file,expected):
		return error("同名文件已存在或文件内容有变化，请另存副本。")
	var nonce:="."+str(OS.get_process_id())+"-"+str(Time.get_ticks_usec())
	var scratch:=nonce+".part"
	var previous:=nonce+".previous"
	for name in [scratch,previous]:
		if folder.file_exists(name) or folder.is_link(name) or folder.dir_exists(name):
			return error("本地写入任务冲突，请重试。")
	var temp_path:=Books.FOLDER.path_join(scratch)
	var bytes:=payload.to_utf8_buffer()
	var writer:=FileAccess.open(temp_path,FileAccess.WRITE)
	if not writer:return error("无法写入关卡，请检查磁盘空间。")
	writer.store_buffer(bytes)
	writer.flush()
	var success:=writer.get_error()==OK
	writer.close()
	if not success or FileAccess.get_file_as_bytes(temp_path)!=bytes or not _match(folder,file,expected):
		folder.remove(scratch)
		return error("写入未完成或原文件已更改，原件保留。")
	var hash:=FileAccess.get_sha256(temp_path)
	if not expected.is_empty() and folder.rename(file,previous)!=OK:
		folder.remove(scratch)
		return error("原关卡可能正由另一窗口使用。")
	if not expected.is_empty() and FileAccess.get_sha256(Books.FOLDER.path_join(previous))!=expected:
		if not folder.file_exists(file):folder.rename(previous,file)
		folder.remove(scratch)
		return error("关卡已由其他进程修改，请重新读取或另存副本。")
	if folder.file_exists(file) or folder.is_link(file) or folder.rename(scratch,file)!=OK:
		if not expected.is_empty() and not folder.file_exists(file) and not folder.is_link(file):
			folder.rename(previous,file)
		if folder.file_exists(scratch):folder.remove(scratch)
		return error("未能完成保存，已保留之前的文件。")
	var book:=Books.read_draft(file,hash)
	if book.is_empty():
		if FileAccess.get_sha256(Books.FOLDER.path_join(file))==hash:
			folder.remove(file)
		if not expected.is_empty() and not folder.file_exists(file):folder.rename(previous,file)
		return error("保存后校验失败，已保留之前的文件。")
	if not expected.is_empty():folder.remove(previous)
	return {"ok":true,"stamp":book.stamp,"file":file,"playable":not Schema.prepare(book.data).is_empty()}
