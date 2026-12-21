extends RefCounted
## 仅处理固定战场的 Drift。原有四季、风摆、湿度仍由 thicket79.gdshader 计算。
## 预览和建造只改高度、缩放，根的 xz、age 和 sheltered 在本局始终不变。
const FULL := &"bud81_full"
const SOURCE := &"bud81_source"
const BUD_FACES := 114
const MIN_FACES := 4096 # 同一块额外一次绘制至少节约这么多基础三角面。

static func _fixed(geo:Node3D,layer:String) -> bool:
	if layer not in ["Thicket79","Underwood80"] or Engine.get_main_loop().has_meta(FULL):return false
	if OS.has_feature("mobile") or RenderingServer.get_current_rendering_method()!="forward_plus":return false
	var node:Node=geo
	for path:String in ["res://scripts/landscape.gd","res://chronicle/terrain/region.gd","res://chronicle/stage.gd"]:
		if not node is Node3D or (node as Node3D).transform!=Transform3D.IDENTITY:return false
		var script:Script=node.get_script()
		if not script or script.resource_path!=path:return false
		node=node.get_parent()
	# 非标准舞台、编辑器及可能整体移动的父级均走完整网格。
	return not node is Node3D

static func closed(p:Vector3,tint:Color) -> bool:
	if not (tint.r>=.0 and tint.r<=1. and tint.g>=.0 and tint.g<=1.):return false
	var x:=p.x*12.335
	var z:=p.z*5.617
	var seed:=x-z-floorf(x-z)
	# GDScript 标量是双精度。按两个乘积绝对值之和留出 16 倍 fp32
	# 舍入误差，涵盖常量、乘减和融合乘加，抵消时也不低估 fract 的风险。
	var error:=(absf(x)+absf(z)+1.)*.000001
	var mature:=(.26+.193*tint.r)*(1.-.39*tint.g)
	return error<.05 and seed<1.-error and seed>mature+error+.002

static func _mesh(source:ArrayMesh,faces:int,buds:int) -> ArrayMesh:
	if not source or source.get_surface_count()!=1 or source.get_blend_shape_count() or source.shadow_mesh:return null
	if source.surface_get_primitive_type(0)!=Mesh.PRIMITIVE_TRIANGLES:return null
	# 4.6.3 原生表面包直接保留顶点流、法线、颜色、UV2 和 AABB。重建
	# surface_get_arrays 的浮点数组会让压缩法线再次量化，故只替换索引。
	if not source.has_method("_get_surfaces"):return null
	var surfaces:Array=source.get("_surfaces")
	if surfaces.size()!=1:return null
	var s:Dictionary=surfaces[0]
	if s.has("lods") or not s.has("index_data") or s.get("index_count",0)!=faces*3:return null
	var src:PackedByteArray=s.index_data
	var arrays:=source.surface_get_arrays(0)
	if src.size()!=faces*6 or arrays[Mesh.ARRAY_TEX_UV]==null:return null
	var uv:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
	for v:Vector2 in uv:
		if not is_finite(v.y) or absf(v.y-3.8)<.02:return null
	var dst:=PackedByteArray()
	for j in range(0,src.size(),6):
		var a:=uv[src.decode_u16(j)].y>3.8
		if (uv[src.decode_u16(j+2)].y>3.8)!=a or (uv[src.decode_u16(j+4)].y>3.8)!=a:return null
		if not a:dst.append_array(src.slice(j,j+6))
	if dst.size()!=(faces-buds)*6:return null
	s.index_data=dst
	s.index_count=(faces-buds)*3
	var out:=ArrayMesh.new()
	out.set("_surfaces",surfaces)
	if out.get_surface_count()!=1 or out.get_aabb()!=source.get_aabb():return null
	if out.surface_get_array_index_len(0)!=s.index_count:return null
	out.set_meta(SOURCE,source)
	return out

static func meshes(geo:Node3D,layer:String,library:Dictionary) -> Array:
	if not _fixed(geo,layer):return []
	var basic:=_mesh(library.Drift as ArrayMesh,184,BUD_FACES)
	if not basic:return []
	var detail:=_mesh(library.DriftNear as ArrayMesh,498,204)
	return [basic,detail] if detail else []

static func parts(batch:Array) -> Array:
	var poses:Array=batch[0]
	var tints:Array=batch[1]
	var shut:=[[],[],true]
	var full:=[[],[]]
	for j in poses.size():
		var tf:Transform3D=poses[j]
		var group:=shut if closed(tf.origin,tints[j]) else full
		group[0].append(tf)
		group[1].append(tints[j])
	if full[0].is_empty():return [shut]
	if shut[0].size()*BUD_FACES<MIN_FACES:return [batch]
	return [full,shut]
