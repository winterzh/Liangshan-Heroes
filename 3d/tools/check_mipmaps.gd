extends SceneTree
## Read each texture's actual imported image. A changed .import setting alone
## cannot prove that a warm cache contains the requested levels.
var spec:="res://"
var checked:=0
var problems:=0

func _initialize()->void:
	# Exported remaps omit import parameters. Compare the PCK to its source.
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty():spec=args[0].replace("\\","/").trim_suffix("/")+"/"
	_scan(spec)
	print("Texture levels: ",checked," checked, ",problems," invalid.")
	quit(1 if problems or checked==0 else 0)

func _scan(folder:String)->void:
	for entry in DirAccess.get_files_at(folder):
		if not entry.ends_with(".import"):continue
		var path:=folder.path_join(entry)
		var settings:=ConfigFile.new()
		if settings.load(path)!=OK:
			_error(path,"metadata unreadable")
			continue
		if settings.get_value("remap","importer","")!="texture":continue
		if not settings.get_value("params","mipmaps/generate",false):continue
		_check("res://"+path.trim_prefix(spec).trim_suffix(".import"),int(settings.get_value("params","mipmaps/limit",-1)))
	for subdir in DirAccess.get_directories_at(folder):
		if not subdir.begins_with("."):_scan(folder.path_join(subdir))

func _check(path:String,limit:int)->void:
	checked+=1
	var texture:=ResourceLoader.load(path,"Texture2D",ResourceLoader.CACHE_MODE_IGNORE) as Texture2D
	var data:=texture.get_image() if texture else null
	if not data or data.is_empty():
		_error(path,"image not available")
		return
	var side:=maxi(data.get_width(),data.get_height())
	var levels:=0
	while side>1:
		side=side>>1
		levels+=1
	if limit>=0:levels=mini(levels,limit)
	if data.get_mipmap_count()<levels:
		_error(path,"expected %d mipmaps, found %d"%[levels,data.get_mipmap_count()])
	if path=="res://materials/complexion.png":
		print(path," ",data.get_size()," levels ",data.get_mipmap_count())

func _error(path:String,message:String)->void:
	problems+=1
	printerr("Import mismatch ",path," ",message)
