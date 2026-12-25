@tool
extends "res://chronicle/ensemble/close_import91.gd"
## Refit after the head bake. Retain the dual-axe remap, face Jacobian,
## campaign costumes, motion library and the two field LODs.
const Head=preload("res://chronicle/ensemble/planes92.gd")
const Hands=preload("res://chronicle/ensemble/knuckles92.gd")
const Faces=preload("res://chronicle/ensemble/sittings91.gd")

static func detail(item:MeshInstance3D,id:String)->String:
	var sculpt:=Faces.owner(id) in Head.NAMES
	var knuckles:=id in Hands.Atlas.ATLAS
	if not sculpt and not knuckles:return "unexpected target "+id
	if sculpt:
		var brush:=Head.new()
		if not brush.contour(item,id):return brush.error
	if knuckles:
		var palms:=Hands.new()
		if not palms.refit(item,id):return palms.error
	return ""

func _post_import(scene:Node)->Object:
	if not super._post_import(scene):return null
	var id:=get_source_file().get_file().get_basename()
	for item:MeshInstance3D in scene.find_children("*","MeshInstance3D",true,false):
		if not item.skin or not item.mesh.has_meta(&"carving91"):continue
		var error:=detail(item,id)
		if error.is_empty():return scene
		push_error("重塑失败 "+id+" "+error)
		return null
	push_error("角色缺少蒙皮 "+id)
	return null
