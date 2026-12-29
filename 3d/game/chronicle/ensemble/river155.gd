extends RefCounted
## Pre-fitted Human_02 clips. Bind the game's original action names to
## immutable Animation resources, with no per-spawn copying of keyframes.
const STORE:="res://animations/river155/"
const SIG:=&"river155"
const ROUTES:=STORE+"routes.res"
static var _models:Dictionary
static var _paths:Dictionary

static func _open()->bool:
	if not _models.is_empty():return true
	if not ResourceLoader.exists(ROUTES):return false
	var routes:=load(ROUTES) as AnimationLibrary
	if not routes or not routes.has_meta(SIG):return false
	_models=routes.get_meta(SIG)
	_paths=routes.get_meta(&"paths")
	return true

static func source_files(role:String)->PackedStringArray:
	var list:=PackedStringArray()
	if _open() and role in _paths:
		for label:String in _paths[role]:list.append(STORE+label+".res")
	return list

static func bind(model:String,imported:AnimationLibrary)->AnimationLibrary:
	if not _open() or model not in _models:return null
	var entries:Dictionary=_models[model]
	var sources:={}
	var bundle:=AnimationLibrary.new()
	for tag:String in entries:
		var ref:String=entries[tag]
		var label:=ref.get_base_dir()
		if not sources.has(label):
			var path:=STORE+label+".res"
			if not ResourceLoader.exists(path):return null
			sources[label]=load(path)
		var pack:=sources[label] as AnimationLibrary
		if not pack or not pack.has_animation(ref.get_file()):return null
		var action:=pack.get_animation(ref.get_file())
		if tag=="Rest":
			bundle.set_meta(&"field_rest",action)
			continue
		var base:String=action.get_meta(&"stroke155","") if tag=="Attack2" else tag
		if not imported.has_animation(base) or not is_equal_approx(imported.get_animation(base).length,action.length):
			push_error("Incompatible motion on "+model+"/"+tag)
			return null
		bundle.add_animation(tag,action)
	# Keep shared banks resident for the lifetime of their users only. The
	# resource loader already deduplicates identical paths across companies.
	bundle.set_meta(&"_river_banks",sources.values())
	return bundle
