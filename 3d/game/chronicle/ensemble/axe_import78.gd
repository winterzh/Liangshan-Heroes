@tool
extends EditorScenePostImport
## 两把板斧仍留在李逵的九个原始表面里。备用槽在静止时同样跟随 Hand.L，
## 人物志可以单独改它的逆绑定矩阵，不再在松手那一帧重建三十多万顶点。
## 只在 Godot 4.6.3 导入端转写骨号，保留所有 LOD、法线、索引、材质和颜色。
const METALS := ["Ink and hide", "Antique gilt", "Forged iron"]
const KEY := &"left_axe78"
const EMPTY := AABB(Vector3.ZERO, -Vector3.ONE)

func _post_import(scene: Node) -> Object:
	var path := get_source_file().get_file()
	for node: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		if not node.skin or node.skin.get_bind_count() != 40:continue
		if _partition(node, 540 if path == "li_kui_jiangzhou.glb" else 10290):
			return scene
		break
	push_error("双斧导入失败，检查骨位、材质、顶点格式和斧面数 " + path)
	return null

func _partition(node: MeshInstance3D, faces: int) -> bool:
	var mesh := node.mesh as ArrayMesh
	if not mesh or mesh.get_surface_count() != 9 or mesh.shadow_mesh or mesh.get_blend_shape_count():return false
	var source := node.skin
	var joints := {}
	for i in source.get_bind_count():joints[String(source.get_bind_name(i))] = i
	if not joints.has_all(["Hand.L", "Hilt", "Ritual"]):return false
	var hand: int = joints["Hand.L"]
	var spare: int = joints.Hilt
	var right: int = joints.Ritual
	var surfaces: Array = mesh.get("_surfaces")
	var left_faces := 0
	var right_faces := 0
	for k in surfaces.size():
		var surface: Dictionary = surfaces[k]
		var boxes: Array = surface.bone_aabbs
		if spare < boxes.size() and boxes[spare] != EMPTY:return false
		var material := mesh.surface_get_material(k)
		if not material or material.resource_name not in METALS:continue
		var count: int = surface.vertex_count
		var data: PackedByteArray = surface.skin_data
		if data.size() != count * 16 or mesh.surface_get_format(k) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS:return false
		var group := PackedByteArray()
		group.resize(count)
		# Godot 4 权重流为四个 u16 关节和四个归一化 u16 权重。
		for i in count:
			var offset := i * 16
			var joint := data.decode_u16(offset)
			for n in range(1, 4):
				if data.decode_u16(offset + 8 + 2 * n) and data.decode_u16(offset + 2 * n) in [hand, right, spare]:return false
			if joint != hand and joint != right:continue
			if data.decode_u16(offset + 8) != 65535:return false
			if joint == hand:
				data.encode_u16(offset, spare)
				group[i] = 1
			else:group[i] = 2
		var indices: PackedInt32Array = mesh.surface_get_arrays(k)[Mesh.ARRAY_INDEX]
		for j in range(0, indices.size(), 3):
			var part := group[indices[j]]
			if part != group[indices[j + 1]] or part != group[indices[j + 2]]:return false
			if part == 1:left_faces += 1
			if part == 2:right_faces += 1
		if group.has(1):
			if hand >= boxes.size() or boxes[hand] == EMPTY:return false
			while boxes.size() <= spare:boxes.append(EMPTY)
			boxes[spare] = boxes[hand]
			boxes[hand] = EMPTY
			surface.bone_aabbs = boxes
			surface.skin_data = data
	if left_faces != faces or right_faces != faces:return false
	var skin := source.duplicate() as Skin
	skin.set_bind_name(spare, source.get_bind_name(hand))
	skin.set_bind_bone(spare, source.get_bind_bone(hand))
	skin.set_bind_pose(spare, source.get_bind_pose(hand))
	skin.set_meta(KEY, spare)
	# 仅切换这份导入产物，原始 GLB、其余角色与两档战场 LOD 不动。
	var replacement := ArrayMesh.new()
	replacement.resource_name = mesh.resource_name
	replacement.lightmap_size_hint = mesh.lightmap_size_hint
	replacement.custom_aabb = mesh.custom_aabb
	replacement.set("_surfaces", surfaces)
	if replacement.get_surface_count() != mesh.get_surface_count():return false
	node.mesh = replacement
	node.skin = skin
	return true
