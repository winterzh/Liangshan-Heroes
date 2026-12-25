@tool
extends RefCounted
## 二次雕刻仅在模型导入时执行。岛内按浮点坐标精确配对，不依赖顶点的排列。
## 重新分配指节权重时仍然继承原动画的四指和拇指弯曲。
const Atlas=preload("res://chronicle/ensemble/hands92.gd")
const DIGITS:=["Index","Middle","Ring","Little","Thumb"]
var error:=""
var travel:=.0
var least:=1.
var count:=0
var changed:=PackedInt32Array()


func _points(data:PackedByteArray)->PackedVector3Array:
	var a:=data.to_float32_array()
	var xyz:=PackedVector3Array()
	xyz.resize(a.size()/3)
	for k in xyz.size():xyz[k]=Vector3(a[3*k],a[3*k+1],a[3*k+2])
	return xyz


func _problem(reason:String)->bool:
	error=reason
	return false


func _bind(skeleton:Skeleton3D,skin:Skin,side:int,centres:PackedVector3Array)->PackedInt32Array:
	var suffix:=".R" if side<0 else ".L"
	var indices:=PackedInt32Array()
	for label:String in ["Hand","Fingers","Thumb"]:
		for j in skin.get_bind_count():
			if skin.get_bind_name(j)==StringName(label+suffix):
				indices.append(j)
				break
	if indices.size()!=3:return PackedInt32Array()
	var basis:=Basis(Vector3.RIGHT*side,Vector3.DOWN,Vector3.FORWARD*side)
	var parent:=-1
	for i in 15:
		var label:="Digit%s%d%s"%[DIGITS[i/3],i%3+1,suffix]
		if i%3==0:parent=skeleton.find_bone(("Thumb" if i>=12 else "Fingers")+suffix)
		if parent<0 or skeleton.find_bone(label)>=0:return PackedInt32Array()
		var socket:=Transform3D(basis,centres[i])
		var relative:=skeleton.get_bone_global_rest(parent).affine_inverse()*socket
		# Imported parents may contain minute non-unit scales. Keep rotations
		# rigid in the authored chain, then invert the resulting real bind.
		relative.basis=relative.basis.orthonormalized()
		var joint:=skeleton.add_bone(label)
		if joint<0:return PackedInt32Array()
		skeleton.set_bone_parent(joint,parent)
		skeleton.set_bone_rest(joint,relative)
		skeleton.reset_bone_pose(joint)
		indices.append(skin.get_bind_count())
		skin.add_named_bind(label,skeleton.get_bone_global_rest(joint).affine_inverse())
		parent=joint
	return indices


func _apply(skeleton:Skeleton3D,skin:Skin,attrs:Array,where:Dictionary,side:int,
		name:String,articulated:bool)->bool:
	var path:=ProjectSettings.globalize_path("res://../blender/characters/hands92/"+name).simplify_path()
	var f:=FileAccess.open(path,FileAccess.READ)
	if not f or f.get_buffer(4).get_string_from_ascii()!="P092":return _problem("binding "+name)
	var n:=f.get_32()
	var length:=f.get_32()
	if n not in [9815,9112] or length!=n*(60 if articulated else 48)+(180 if articulated else 0):
		return _problem("map length")
	if f.get_32()!=int(side>0) or f.get_32()!=int(articulated):return _problem("handedness")
	var data:=f.get_buffer(f.get_length()-20).decompress(length,FileAccess.COMPRESSION_DEFLATE)
	f.close()
	if data.size()!=length:return _problem("corrupt chart "+name)
	var offset:=0
	var joints:=PackedInt32Array()
	if articulated:
		joints=_bind(skeleton,skin,side,_points(data.slice(0,180)))
		if joints.size()!=18:return _problem("phalange count")
		offset+=180
	var orig:=_points(data.slice(offset,offset+n*12))
	var xyz:=_points(data.slice(offset+12*n,offset+24*n))
	var normals:=_points(data.slice(offset+24*n,offset+36*n))
	var stain:=_points(data.slice(offset+36*n,offset+48*n))
	var vertices:PackedVector3Array=attrs[Mesh.ARRAY_VERTEX]
	var surface:PackedVector3Array=attrs[Mesh.ARRAY_NORMAL]
	var tangents:PackedFloat32Array=attrs[Mesh.ARRAY_TANGENT]
	var colors:PackedColorArray=attrs[Mesh.ARRAY_COLOR]
	var bones:PackedInt32Array=attrs[Mesh.ARRAY_BONES]
	var weights:PackedFloat32Array=attrs[Mesh.ARRAY_WEIGHTS]
	if colors.size()!=vertices.size() or tangents.size()!=vertices.size()*4:return _problem("missing attributes")
	for i in n:
		var at:int=where.get(orig[i],-1)
		if at<0:return _problem("matching wrist "+str(orig[i]))
		where.erase(orig[i])
		changed.append(at)
		least=minf(least,surface[at].dot(normals[i]))
		travel=maxf(travel,xyz[i].distance_to(orig[i])*1000.)
		vertices[at]=xyz[i]
		var normal:=normals[i].normalized()
		surface[at]=normal
		var k:=at*4
		var t:=Vector3(tangents[k],tangents[k+1],tangents[k+2])
		t=t.slide(normal).normalized()
		if t.length_squared()<.99:return _problem("degenerate tangent")
		tangents[k]=t.x
		tangents[k+1]=t.y
		tangents[k+2]=t.z
		colors[at]*=Color(stain[i].x,stain[i].y,stain[i].z,1.)
		if articulated:
			for axis in 4:
				var ix:=i*4+axis
				bones[k+axis]=joints[data[offset+48*n+ix]]
				weights[k+axis]=data.decode_u16(offset+52*n+2*ix)/65535.
	count+=n
	attrs[Mesh.ARRAY_VERTEX]=vertices
	attrs[Mesh.ARRAY_NORMAL]=surface
	attrs[Mesh.ARRAY_TANGENT]=tangents
	attrs[Mesh.ARRAY_COLOR]=colors
	if articulated:
		attrs[Mesh.ARRAY_BONES]=bones
		attrs[Mesh.ARRAY_WEIGHTS]=weights
	return true


func refit(item:MeshInstance3D,id:String)->bool:
	var source:=item.mesh as ArrayMesh
	var skeleton:=item.get_node(item.skeleton) as Skeleton3D
	if not source or not skeleton or not item.skin or skeleton.get_bone_count()!=40 or item.skin.get_bind_count()!=40 or source.has_meta(&"palms92"):
		return _problem("base skeleton "+id)
	var skin:=item.skin.duplicate() as Skin
	var entry:Array=Atlas.ATLAS[id]
	var articulated:bool=entry[2]
	var entries:Array=source.get("_surfaces")
	for k in source.get_surface_count():
		if source.surface_get_material(k).resource_name!="Warm skin":continue
		var at:Dictionary=entries[k]
		var arrays:=source.surface_get_arrays(k)
		var lookup:={}
		var base_positions:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		for j in base_positions.size():
			var point:=base_positions[j]
			if absf(point.x)>.22 and point.y<1.02:lookup[point]=j
		for side in [-1,1]:
			if not _apply(skeleton,skin,arrays,lookup,side,entry[0 if side<0 else 1],articulated):return false
		if least<.5 or travel>1.31:return _problem("normal %.3f travel %.4f "%[least,travel]+id)
		var fresh:=ArrayMesh.new()
		fresh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},source.surface_get_format(k))
		var result:Dictionary=fresh.get("_surfaces")[0]
		if result.format!=at.format or result.index_data!=at.index_data or result.vertex_count!=at.vertex_count:
			return _problem("changed topology "+id)
		# Only replace colour bytes within the attribute stream. Preserve
		# authored alpha and both UV sets including baked sky exposure.
		var stream:PackedByteArray=at.attribute_data
		var updated:PackedByteArray=result.attribute_data
		if stream.size()!=updated.size() or stream.size()%base_positions.size():return _problem("UV stride")
		var stride:=stream.size()/base_positions.size()
		for i in changed:
			var j:=stride*i
			for channel in 3:stream[j+channel]=updated[j+channel]
		at.attribute_data=stream
		for tag:String in ["vertex_data","aabb","bone_aabbs"]:at[tag]=result[tag]
		if articulated:at.skin_data=result.skin_data
	var total:=70 if articulated else 40
	if not count or skeleton.get_bone_count()!=total or skin.get_bind_count()!=total:return _problem("bind count "+id)
	var output:=ArrayMesh.new()
	output.resource_name=source.resource_name
	output.custom_aabb=source.custom_aabb
	output.lightmap_size_hint=source.lightmap_size_hint
	output.set("_surfaces",entries)
	for key in source.get_meta_list():output.set_meta(key,source.get_meta(key))
	output.set_meta(&"palms92",{"id":id,"paired":count,"travel_mm":travel,"min_cos":least,"bind":total})
	item.mesh=output
	if articulated:
		skeleton.set_meta(&"palms92",id)
		item.skin=skin
	return true
