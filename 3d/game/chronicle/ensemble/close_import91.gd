@tool
extends "res://chronicle/ensemble/axe_import84.gd"
## 专用角色细雕在打包前完成。李逵先保留原有双斧握位导入链，再加工头部。
const Chisel=preload("res://chronicle/ensemble/carve91.gd")

func _post_import(scene:Node)->Object:
	var file:=get_source_file().get_file()
	if FACES.has(file) and not super._post_import(scene):return null
	for node:MeshInstance3D in scene.find_children("*","MeshInstance3D",true,false):
		if not node.skin:continue
		var chisel:=Chisel.new()
		if chisel.carve(node,file.get_basename()):return scene
		push_error("角色雕刻失败 "+file+" "+chisel.error)
		return null
	push_error("找不到绑定部件 "+file)
	return null
