extends Node2D
## 第5关视觉样板。地形通行由 liangshan_layout 在 bake 前设置；此处只渲染。
## 现有树木图集 + 固定光向投影；无需新增外部美术。

var _map: GameMap
var _battle: Node
var _trees: Array[ScenerySprite] = []
var _guard_posts: Array[ScenerySprite] = []
var _ground_shadows: Array = []
# Static props never move during the level. Keep their terrain-conforming
# contact patches and source-texture casts as cached meshes instead of replaying
# six CanvasItem commands for every tree/prop whenever scenery redraws.
var _ground_shadow_contact_mesh: ArrayMesh
var _ground_shadow_cast_meshes: Array = []
var _banks: Array = []
var _visibility_tick := 0.0
const Entrance := preload("res://scripts/liangshan_entrance.gd")
const Layout := preload("res://scripts/liangshan_layout.gd")
const CampaignFlagOverlay := preload("res://scripts/campaign_flag_overlay.gd")
const WorldShadow := preload("res://scripts/world_shadow.gd")
const StaticDrawBatch := preload("res://scripts/static_scenery_draw_batch.gd")
static var _recent_banks: Array[Dictionary] = []
static var _recent_coast_surfaces: Array[Dictionary] = []
var _bank_draw_batch: StaticDrawBatch
const EnvironmentArt := preload("res://scripts/campaign_environment_art.gd")
var _entrance: Node2D
var _sprites: Array[Node2D] = []
var _fog_node_probes: Dictionary[int, FogNodeProbe] = {}
var _fog_probe_map_size := Vector2i.ZERO
const REED_STALKS := 8
var _reed_rng := RandomNumberGenerator.new()
var _reed_stems := PackedVector2Array()
var _reed_leaves := PackedVector2Array()
var _reed_heads := PackedVector2Array()
var _reed_stem_anchors := PackedVector2Array()
var _reed_leaf_anchors := PackedVector2Array()
var _reed_head_anchors := PackedVector2Array()
var _reed_cells := PackedVector2Array()
var _reed_mesh: ArrayMesh
var _reed_visibility_signature := -1
var _reed_probe_cells := PackedInt32Array()
var _reed_probe_count := -1
var _reed_probe_map_size := Vector2i.ZERO
var _canopy_nodes: Array[ScenerySprite] = []
var _canopy_positions := PackedVector2Array()
var _canopy_rects: Array[Rect2] = []
var _canopy_first: Array[Vector2i] = []
var _canopy_last: Array[Vector2i] = []
var _canopy_depths := PackedInt32Array()
var _canopy_cache_count := -1
var _routed_reed_count := 0
const STATIC_CONTACT_SEGMENTS := 12
const HALL_CELL := Vector2i(16,30)
const BANK_SIDES := [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]


func setup(game_map: GameMap) -> void:
	setup_original_decor(game_map, game_map.decor)


## Fixed visual factory input only; gameplay map.decor is never changed.
## Gao retains four old decorative boat nodes after filtering gameplay decor.
func setup_original_decor(game_map: GameMap, visual_decor: Array) -> void:
	_map = game_map
	_battle = _map.get_parent().get_parent()
	var level_id := _active_campaign_level_id()
	name = "LiangshanVisualSample"
	process_priority = 1000  # 单位物理和特效位置更新之后，再同步绘制高度。
	_setup_coast_material()
	# 使用局部 RNG，不能消耗战斗随机序列。
	var rng := RandomNumberGenerator.new()
	rng.seed = 5088120
	var tree_routes := ["tree_broad", "tree_young", "willow_old"]
	var tree_art: Dictionary[String, Dictionary] = {}
	for y in range(_map.h):
		for x in range(_map.w):
			var terrain := _map.t_at(x, y)
			var core := terrain == GameMap.T.FOREST and (x*73+y*157+x*y*19)%31<7
			var edge := terrain == GameMap.T.GRASS and (x * 31 + y * 13) % 11 == 0 and _near_forest(x, y)
			if core or edge:
				var p := _map.cell_to_world(Vector2i(x, y))
				p += Vector2(rng.randf_range(-7, 7), rng.randf_range(-7, 7))
				var kind: String = ["tree1", "tree", "tree1", "tree2"][rng.randi_range(0, 3)]
				var tex := Art.object_texture(kind)
				var tree_route: String = tree_routes[posmod(x*17+y*29,tree_routes.size())]
				if not tree_art.has(tree_route):
					var routed_tree := EnvironmentArt.object(level_id, tree_route)
					var metrics := EnvironmentArt.calibrated_visual_metrics("object", level_id, tree_route)
					tree_art[tree_route] = {
						"texture": routed_tree if not metrics.is_empty() else null,
						"foot": float(metrics.get("foot", 0.91)),
					}
				var art := tree_art[tree_route]
				if art.texture != null:
					tex = art.texture
				if tex == null:
					continue
				var size := rng.randf_range(90.0, 138.0) if core else rng.randf_range(48.0, 78.0)
				var tree_foot: float = art.foot
				var tree := _add_sprite(tex, p, size, tree_foot, true)
				tree.set_meta("campaign_environment_route",tree_route)
				tree.modulate = Color(rng.randf_range(0.83, 0.98), rng.randf_range(0.90, 1.0), 0.85)
				_trees.append(tree)
				_ground_shadows.append({"p": p, "tex": tex, "s": size, "foot": tree_foot, "alpha": 0.22})
			_cache_banks(x, y, terrain)
			if terrain == GameMap.T.REEDS and (x*17+y*31)%3!=0:
				_cache_reeds(x,y)
	_build_reed_mesh()
	# 从旧装饰列表复制视觉，原列表本身保持不变。
	for d in visual_decor:
		var tex: Texture2D = null
		var flag_rect: Array = []
		var routed_flag := false
		var decor_foot := 0.8
		if d.size()>3:
			# Blank source flag and runtime lettering are an atomic pair. Until the
			# accepted source SHA has a calibrated rect, keep the current banner.
			var candidate := EnvironmentArt.static_flag(level_id,String(d[3]))
			var measured = EnvironmentArt.calibrated_text_rect("static_flag",level_id,
				String(d[3]),"default",String(d[3]))
			if candidate!=null and measured is Array and measured.size()==4:
				tex=candidate
				flag_rect=measured
				var flag_metrics := EnvironmentArt.calibrated_visual_metrics("static_flag",level_id,String(d[3]))
				if not flag_metrics.is_empty():
					decor_foot=float(flag_metrics.get("foot",decor_foot))
					routed_flag=true
		if tex==null: tex=Art.terrain_texture(d[0])
		if tex == null:
			continue
		var p := _map.cell_to_world(d[1])
		var size: float = d[2]
		var decor_sprite := _add_sprite(tex, p, size, decor_foot, false)
		if d.size()>3:
			decor_sprite.set_meta("campaign_environment_static_flag",String(d[3]))
			if routed_flag:
				decor_sprite.set_meta("campaign_environment_route",String(d[3]))
		# 四元 decor 是未来的可选旗号地点 marker。现有三元通用 banner 保持无字；
		# 这里不从贴图名或阵营自动猜旗文。
		if d.size() > 3:
			_add_flag_overlay(String(d[3]), p, size, decor_foot, String(d[0]), level_id,flag_rect,routed_flag)
		if d[0] not in ["boat", "bridge"]:
			_ground_shadows.append({"p": p, "tex": tex, "s": size, "foot": decor_foot, "alpha": 0.22})
	# The hall's Unit remains the gameplay collider/health owner. Render its exact
	# accepted bitmap here, in the same static depth/shadow route as the stockade,
	# so transparent padding is never passed through the legacy building canvas.
	if level_id=="level5":
		var hall_tex := EnvironmentArt.object(level_id,"zhongyi_hall")
		var hall_metrics := EnvironmentArt.calibrated_visual_metrics("object",level_id,"zhongyi_hall")
		if hall_tex!=null and not hall_metrics.is_empty():
			var hall_p := _map.cell_to_world(_map.get_meta("liangshan_hall_cell",HALL_CELL))
			var hall_size := GameMap.building_visual_px(GameMap.footprint_half_for(58.0))
			var hall_foot := float(hall_metrics.get("foot",0.78))
			var hall_sprite := _add_sprite(hall_tex,hall_p,hall_size,hall_foot,false)
			hall_sprite.set_meta("campaign_environment_route","zhongyi_hall")
			_ground_shadows.append({"p":hall_p,"tex":hall_tex,"s":hall_size,
				"foot":hall_foot,"alpha":0.25,"route":"zhongyi_hall"})
	_entrance = Entrance.new()
	# 哨楼脚点在既有墙格上，不在院内凭空增加可穿行建筑。
	var gate_cell: Vector2i = Layout.gate_for(_map)
	var east_gate_cell: Vector2i = Layout.east_gate_for(_map)
	for cell in [gate_cell+Vector2i(-3,0),east_gate_cell+Vector2i(0,3)]:
		var p := _map.cell_to_world(cell)
		var tex := EnvironmentArt.object(level_id,"watchtower")
		var tower_metrics := EnvironmentArt.calibrated_visual_metrics("object",level_id,"watchtower")
		if tex==null or tower_metrics.is_empty(): tex=Art.terrain_texture("tower")
		var tower_size := 216.0 if not tower_metrics.is_empty() else 104.0
		var tower_foot := float(tower_metrics.get("foot",0.86))
		var tower := _add_sprite(tex,p,tower_size,tower_foot,false)
		tower.set_meta("campaign_environment_route","watchtower")
		tower.modulate = Color(0.88,0.86,0.75)
		_guard_posts.append(tower)
		_ground_shadows.append({"p":p,"tex":tex,"s":tower_size,"foot":tower_foot,"alpha":0.20})
	add_child(_entrance)
	_entrance.setup(_map)
	_build_ground_shadow_meshes()
	queue_redraw()


func _coast_shader_inputs() -> Dictionary:
	# Mask generation uses only grid cells, dimensions, the authored edge rules
	# selected by environment_style and the natural surface switch.
	var reuse := OS.get_name() == "Windows"
	var key := [_map.w, _map.h, _map.environment_style, _map.natural_surface_enabled, _map.grid]
	if reuse:
		for i in range(_recent_coast_surfaces.size()):
			if _recent_coast_surfaces[i].key == key:
				var hit: Dictionary = _recent_coast_surfaces.pop_at(i)
				_recent_coast_surfaces.append(hit)
				return hit.inputs
	var inputs := _map.natural_surface_maps()
	inputs["land_texture"] = ImageTexture.create_from_image(inputs.land)
	inputs["weights_texture"] = ImageTexture.create_from_image(inputs.weights)
	inputs.erase("land")
	inputs.erase("weights")
	if reuse:
		# Retain only immutable shader inputs. Map nodes and per-map materials keep
		# their usual lifetime, and editing a grid cannot mutate the saved key.
		key[4] = _map.grid.duplicate()
		if _recent_coast_surfaces.size() == 3:
			_recent_coast_surfaces.pop_front()
		_recent_coast_surfaces.append({"key": key, "inputs": inputs})
	return inputs


func _setup_coast_material() -> void:
	var surface_data := _coast_shader_inputs()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scripts/liangshan_coast.gdshader")
	mat.set_shader_parameter("land_mask", surface_data.land_texture)
	mat.set_shader_parameter("surface_weights", surface_data.weights_texture)
	mat.set_shader_parameter("map_size", Vector2(_map.w, _map.h))
	mat.set_shader_parameter("natural_surface_enabled", _map.natural_surface_enabled)
	mat.set_shader_parameter("natural_blend_min_px", float(surface_data.blend_min_px))
	mat.set_shader_parameter("natural_blend_max_px", float(surface_data.blend_max_px))
	mat.set_shader_parameter("natural_warp_px", float(surface_data.warp_px))
	mat.set_shader_parameter("natural_seed", float(int(surface_data.seed) % 4096))
	_map.set_meta("natural_surface_contract", {
		"enabled": _map.natural_surface_enabled,
		"class_counts": surface_data.class_counts.duplicate(),
		"protected_cells": surface_data.protected_cells,
		"weight_sha256": surface_data.weight_sha256,
		"land_sha256": surface_data.land_sha256,
		"blend_min_px": surface_data.blend_min_px,
		"blend_max_px": surface_data.blend_max_px,
		"warp_px": surface_data.warp_px,
		"seed": surface_data.seed,
	})
	if _map.height_field != null:
		mat.set_shader_parameter("height_enabled", true)
		mat.set_shader_parameter("height_map", _map.height_field.texture)
		mat.set_shader_parameter("elevation_scale", _map.height_field.MAX_HEIGHT)
	var water := Art.terrain_texture("water") as AtlasTexture
	var shore := Art.terrain_texture("shore") as AtlasTexture
	var grass := Art.terrain_texture("grass2") as AtlasTexture
	# 江州和大名府以铺砌广场作为硬质底材，其余关卡继续用土路底材。
	var hard_key := "plaza" if _map.environment_style in ["level2", "level8"] else "road"
	var hard := Art.terrain_texture(hard_key) as AtlasTexture
	var dry := Art.terrain_texture("dryhill") as AtlasTexture
	var field := Art.terrain_texture("field") as AtlasTexture
	var active_level_id := _active_campaign_level_id()
	var routed_surfaces := {
		"surface_forest_earth":["surface_forest_texture","use_surface_forest_texture"],
		"surface_dry_earth":["surface_dry_texture","use_surface_dry_texture"],
		"surface_wet_bank":["surface_wet_texture","use_surface_wet_texture"],
		"surface_compacted_stone":["surface_hard_texture","use_surface_hard_texture"],
		"surface_field":["surface_field_texture","use_surface_field_texture"],
	}
	var routed_surface_evidence := {}
	for surface_key in routed_surfaces:
		var binding: Array = routed_surfaces[surface_key]
		var routed: Texture2D = EnvironmentArt.surface(active_level_id,surface_key)
		var enabled := routed!=null
		mat.set_shader_parameter(binding[1],enabled)
		if enabled: mat.set_shader_parameter(binding[0],routed)
		routed_surface_evidence[surface_key]={"allowed_path":EnvironmentArt.surface_path(active_level_id,surface_key),"loaded":enabled,"sampling_mode":"map_clamped" if enabled else "atlas_tile_uv","repeat_enabled":false if enabled else true}
	var surface_contract: Dictionary = _map.get_meta("natural_surface_contract",{}).duplicate(true)
	surface_contract["campaign_level_id"]=active_level_id
	surface_contract["routed_surfaces"]=routed_surface_evidence
	_map.set_meta("natural_surface_contract",surface_contract)
	mat.set_shader_parameter("terrain_atlas", water.atlas)
	mat.set_shader_parameter("terrain_atlas2", dry.atlas)
	for pair in [["water_region", water], ["shore_region", shore],
		["grass_region", grass], ["road_region", hard]]:
		var region: Rect2 = pair[1].region
		var size: Vector2 = pair[1].atlas.get_size()
		mat.set_shader_parameter(pair[0], Vector4(region.position.x / size.x, region.position.y / size.y,
			region.size.x / size.x, region.size.y / size.y))
	for pair in [["dry_region", dry], ["field_region", field]]:
		var region: Rect2 = pair[1].region
		var size: Vector2 = pair[1].atlas.get_size()
		mat.set_shader_parameter(pair[0], Vector4(region.position.x / size.x, region.position.y / size.y,
			region.size.x / size.x, region.size.y / size.y))
	# 各关只调同一组现有地表贴图的综合色，不写回地图数据，也不改变高度。
	var terrain_tints: Array
	match _map.environment_style:
		"level1": # 黄泥冈：炎热黄土和枯草。
			terrain_tints = [Color(0.70,0.74,0.56),Color(0.92,0.84,0.66),Color(0.72,0.75,0.57),Color(0.90,0.82,0.66),Color(0.82,0.78,0.57)]
		"level2": # 江州：灰褐城地，江岸略湿。
			terrain_tints = [Color(0.68,0.70,0.60),Color(0.82,0.75,0.62),Color(0.66,0.72,0.62),Color(0.78,0.76,0.70),Color(0.72,0.71,0.56)]
		"level3": # 独龙冈：庄田、土路和寨墙。
			terrain_tints = [Color(0.66,0.74,0.56),Color(0.84,0.77,0.61),Color(0.68,0.73,0.58),Color(0.82,0.76,0.63),Color(0.78,0.79,0.51)]
		"level4": # 连环马伏地：芦苇、湿草和田埂。
			terrain_tints = [Color(0.62,0.72,0.55),Color(0.78,0.73,0.60),Color(0.63,0.72,0.57),Color(0.78,0.73,0.62),Color(0.73,0.76,0.52)]
		"level6": # 野猪林：暗绿林地和偏干的山道。
			terrain_tints = [Color(0.56,0.65,0.49),Color(0.78,0.70,0.55),Color(0.60,0.66,0.52),Color(0.75,0.68,0.56),Color(0.67,0.69,0.48)]
		"level7": # 快活林：城外土路和市口院地。
			terrain_tints = [Color(0.66,0.72,0.55),Color(0.84,0.75,0.59),Color(0.67,0.71,0.57),Color(0.83,0.76,0.63),Color(0.75,0.75,0.51)]
		"level8": # 大名府：夜色会在上层继续压暗，先保持砖土可辨。
			terrain_tints = [Color(0.67,0.69,0.61),Color(0.79,0.72,0.62),Color(0.63,0.68,0.61),Color(0.76,0.75,0.72),Color(0.70,0.70,0.57)]
		_: # 梁山：湿润草岸。
			terrain_tints = [Color(0.64,0.73,0.58),Color(0.80,0.77,0.64),Color(0.69,0.75,0.61),Color(0.82,0.78,0.67),Color(0.74,0.76,0.57)]
	for i in range(5):
		mat.set_shader_parameter(["grass_tint","dry_tint","wet_tint","hard_tint","field_tint"][i], terrain_tints[i])
	_map.material = mat


func _active_campaign_level_id() -> String:
	# 自由驻守复用梁山泊已验收的环境素材时，只覆盖美术路由；关卡ID、存档和玩法仍是skirmish。
	var liangshan_art_id := String(_map.get_meta("liangshan_art_level_id", ""))
	if not liangshan_art_id.is_empty(): return liangshan_art_id
	if not _map.environment_style.is_empty(): return _map.environment_style
	if _battle!=null and _battle.get("level")!=null and _battle.level!=null:
		return String(_battle.level.id())
	return ""


func _near_forest(x: int, y: int) -> bool:
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			if _map.t_at(x + dx, y + dy) == GameMap.T.FOREST:
				return true
	return false


func _cache_reeds(x: int, y: int) -> void:
	# 短苇丛批量画在地面层，水道与士兵上半身始终可读；不用几百个逐帧节点。
	_reed_rng.seed = 5088120+x*131+y*317
	var world_p := _map.cell_to_world(Vector2i(x,y))
	var p := _map.project(world_p)
	_reed_cells.append(world_p)
	# Keep the dense line mesh. Only four authored anchor clumps may add a routed
	# bitmap, so accepted art cannot turn hundreds of reed cells into Nodes.
	if _routed_reed_count<4:
		var routes := ["reeds_short","reeds_tall","reeds_bent","reeds_seeded"]
		var route_key: String = routes[_routed_reed_count]
		var routed := EnvironmentArt.object(_active_campaign_level_id(),route_key)
		var reed_metrics := EnvironmentArt.calibrated_visual_metrics("object",_active_campaign_level_id(),route_key)
		if routed!=null and not reed_metrics.is_empty():
			var reed_foot := float(reed_metrics.get("foot",0.90))
			var reed := _add_sprite(routed,world_p,70.0,reed_foot,false)
			reed.set_meta("campaign_environment_route",route_key)
			_ground_shadows.append({"p":world_p,"tex":routed,"s":70.0,"foot":reed_foot,"alpha":0.12})
		_routed_reed_count+=1
	for i in range(REED_STALKS):
		var foot := p+Vector2(_reed_rng.randf_range(-18,18),_reed_rng.randf_range(-7,7))
		var top := foot+Vector2(_reed_rng.randf_range(-5,5),-_reed_rng.randf_range(12,26))
		_reed_stems.append(foot)
		_reed_stems.append(top)
		var leaf := foot.lerp(top,0.52)
		_reed_leaves.append(leaf)
		_reed_leaves.append(leaf+Vector2(-6,-5))
		_reed_leaves.append(leaf)
		_reed_leaves.append(leaf+Vector2(6,-6))
		if i%2==0:
			_reed_heads.append(top)
			_reed_heads.append(top+Vector2(1,-4))
	# Every vertex in this clump shares one anchor for fog visibility.
	var anchors := PackedVector2Array()
	anchors.resize(REED_STALKS * 4)
	anchors.fill(world_p)
	_reed_stem_anchors.append_array(anchors.slice(0, REED_STALKS * 2))
	_reed_leaf_anchors.append_array(anchors)
	_reed_head_anchors.append_array(anchors.slice(0, REED_STALKS))


func _build_reed_mesh() -> void:
	# Keep the same line order and colors while allocating each mesh buffer once.
	var vertex_count := _reed_stems.size() + _reed_leaves.size() + _reed_heads.size()
	if vertex_count == 0:
		return
	var vertices := PackedVector3Array()
	var colors := PackedColorArray()
	vertices.resize(vertex_count)
	colors.resize(vertex_count)
	var fog_ready := _fog_visibility_ready()
	var revealed: Dictionary[Vector2, bool] = {}
	var offset := 0
	for group in [[_reed_stems,_reed_stem_anchors,Color(0.40,0.43,0.25,0.9)],
		[_reed_leaves,_reed_leaf_anchors,Color(0.39,0.46,0.26,0.8)],
		[_reed_heads,_reed_head_anchors,Color(0.58,0.53,0.36,0.9)]]:
		var points: PackedVector2Array = group[0]
		var anchors: PackedVector2Array = group[1]
		var base_color: Color = group[2]
		var color := base_color
		var previous_anchor := Vector2.INF
		for i in range(points.size()):
			# Vertices in a clump share one anchor and color.
			if fog_ready:
				var anchor := anchors[i]
				if anchor != previous_anchor:
					previous_anchor = anchor
					if not revealed.has(anchor):
						revealed[anchor] = _fog_anchor_revealed(anchor, 28.0)
					color = base_color
					if not revealed[anchor]:
						color.a = 0.0
			var point := points[i]
			vertices[offset + i] = Vector3(point.x, point.y, 0.0)
			colors[offset + i] = color
		offset += points.size()
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = colors
	_reed_mesh = ArrayMesh.new()
	_reed_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_LINES,arrays)
	_reed_visibility_signature = _current_reed_visibility_signature()
	queue_redraw()


func _fog_visibility_ready() -> bool:
	return _battle != null and bool(_battle.fog) \
		and _battle._vision.size() == _map.w * _map.h


func _fog_anchor_revealed(anchor: Vector2, rise_px: float) -> bool:
	if not _fog_visibility_ready():
		return true
	if not _battle.is_explored_world(anchor):
		return false
	# 平面迷雾只能盖住脚点所在格；直立物件的树冠、门楼和旗尖会向屏幕
	# 上方伸出。把其视觉顶部反投影回世界，再要求该处也已探索。
	var top_probe := anchor + GameMap.ISO_INV.basis_xform(Vector2(0,-rise_px))
	return _battle.is_explored_world(top_probe)


class FogNodeProbe:
	var position: Vector2
	var clearance: float
	var foot: int
	var top: int


func _prepare_fog_node_probes() -> void:
	var size := Vector2i(_map.w, _map.h)
	if size != _fog_probe_map_size:
		_fog_node_probes.clear()
		_fog_probe_map_size = size


func _fog_node_revealed(node: Node2D, vision: PackedByteArray) -> bool:
	if vision.is_empty():
		return true
	var anchor := node.position
	var clearance := float(node.get_meta("fog_clearance_px", 64.0))
	var id := node.get_instance_id()
	var probe: FogNodeProbe = _fog_node_probes.get(id)
	if probe == null or probe.position != anchor or probe.clearance != clearance:
		probe = FogNodeProbe.new()
		probe.position = anchor
		probe.clearance = clearance
		var foot := _map.world_to_cell(anchor)
		var top := _map.world_to_cell(anchor + GameMap.ISO_INV.basis_xform(Vector2(0, -clearance)))
		probe.foot = foot.y * _map.w + foot.x
		probe.top = top.y * _map.w + top.x
		_fog_node_probes[id] = probe
	return vision[probe.foot] != 0 and vision[probe.top] != 0


func _prepare_reed_probes() -> void:
	var map_size := Vector2i(_map.w, _map.h)
	var reed_count := _reed_cells.size()
	if _reed_probe_count == reed_count and _reed_probe_map_size == map_size:
		return
	_reed_probe_count = reed_count
	_reed_probe_map_size = map_size
	_reed_probe_cells.resize(reed_count * 2)
	var top_offset := GameMap.ISO_INV.basis_xform(Vector2(0, -28.0))
	var mw := _map.w
	var mh := _map.h
	for i in range(reed_count):
		var p := _reed_cells[i]
		var fc := _map.world_to_cell(p)
		var tc := _map.world_to_cell(p + top_offset)
		_reed_probe_cells[i * 2] = fc.y * mw + fc.x if (fc.x >= 0 and fc.y >= 0 and fc.x < mw and fc.y < mh) else -1
		_reed_probe_cells[i * 2 + 1] = tc.y * mw + tc.x if (tc.x >= 0 and tc.y >= 0 and tc.x < mw and tc.y < mh) else -1


func _current_reed_visibility_signature() -> int:
	if not _fog_visibility_ready():
		return -1
	_prepare_reed_probes()
	var vision: PackedByteArray = _battle._vision
	var signature := 17
	var n := _reed_probe_count
	for i in range(n):
		var fi := _reed_probe_cells[i * 2]
		var ti := _reed_probe_cells[i * 2 + 1]
		var bit := 1 if (fi >= 0 and ti >= 0 and vision[fi] != 0 and vision[ti] != 0) else 0
		signature = posmod(signature * 31 + bit, 2147483629)
	return signature


func _refresh_fog_visibility() -> void:
	_prepare_fog_node_probes()
	var vision: PackedByteArray = _battle._vision if _fog_visibility_ready() else PackedByteArray()
	for sprite in _sprites:
		if is_instance_valid(sprite):
			var vis := _fog_node_revealed(sprite, vision)
			if sprite.visible != vis:
				sprite.visible = vis
	if is_instance_valid(_entrance):
		for part in _entrance.get_children():
			if part is Node2D:
				var vis := _fog_node_revealed(part, vision)
				if part.visible != vis:
					part.visible = vis
	var reed_signature := _current_reed_visibility_signature()
	if reed_signature != _reed_visibility_signature:
		_build_reed_mesh()


func fog_visibility_summary() -> Dictionary:
	var unexplored := 0
	var visible_unexplored := 0
	if _fog_visibility_ready():
		_prepare_fog_node_probes()
		var vision: PackedByteArray = _battle._vision
		var nodes: Array = _sprites.duplicate()
		if is_instance_valid(_entrance):
			for part in _entrance.get_children():
				if part is Node2D:
					nodes.append(part)
		for node in nodes:
			if is_instance_valid(node) and not _fog_node_revealed(node, vision):
				unexplored += 1
				if node.visible:
					visible_unexplored += 1
	return {"fog_ready": _fog_visibility_ready(), "unexplored_scenery": unexplored,
		"visible_unexplored_scenery": visible_unexplored,
		"reed_visibility_signature": _reed_visibility_signature}


func _shadow_texture_info(tex: Texture2D) -> Dictionary:
	# `draw_texture_rect()` applies an AtlasTexture's source region itself. Mesh
	# drawing receives the backing page instead, so retain the same region in UV.
	var atlas := tex as AtlasTexture
	if atlas != null and atlas.atlas != null:
		var size := atlas.atlas.get_size()
		if size.x > 0.0 and size.y > 0.0:
			# Canvas AtlasTexture clips at its source rectangle. A raw mesh with
			# linear filtering otherwise samples the neighbouring atlas tile along
			# a cast quad's outer edge, creating a visible diagonal seam. Half a
			# source texel reproduces the clipped edge without changing geometry.
			var inset := Vector2(0.5 / size.x, 0.5 / size.y)
			return {"texture": atlas.atlas,
				"uv": Rect2(atlas.region.position / size + inset, atlas.region.size / size - inset * 2.0),
				"content": Rect2(atlas.margin.position / atlas.get_size(), atlas.region.size / atlas.get_size())}
	return {"texture": tex, "uv": Rect2(Vector2.ZERO, Vector2.ONE), "content": Rect2(Vector2.ZERO, Vector2.ONE)}


func _append_mesh_quad(vertices: PackedVector3Array, uvs: PackedVector2Array,
		colors: PackedColorArray, indices: PackedInt32Array, transform: Transform2D,
		rect: Rect2, uv_rect: Rect2, color: Color) -> void:
	var first := vertices.size()
	for raw_point in [rect.position, Vector2(rect.end.x, rect.position.y), rect.end,
		Vector2(rect.position.x, rect.end.y)]:
		var point: Vector2 = raw_point
		var transformed: Vector2 = transform * point
		vertices.append(Vector3(transformed.x, transformed.y, 0.0))
	uvs.append_array(PackedVector2Array([
		uv_rect.position, Vector2(uv_rect.end.x, uv_rect.position.y), uv_rect.end,
		Vector2(uv_rect.position.x, uv_rect.end.y),
	]))
	for _i in range(4):
		colors.append(color)
	indices.append_array(PackedInt32Array([first, first + 1, first + 2, first, first + 2, first + 3]))


func _append_contact_fans(vertices: PackedVector3Array, colors: PackedColorArray,
		indices: PackedInt32Array, anchor: Vector2, ground: Transform2D, size: float) -> void:
	var transform := Transform2D(0.0, anchor) * ground
	var color := Color(0.04, 0.08, 0.06, 0.21 * 0.25)
	for layer in range(WorldShadow.FULL_CONTACT_LAYERS):
		var radius := size * 0.19 * (1.20 - float(layer) * 0.16)
		var first := vertices.size()
		var center := transform * WorldShadow.CONTACT_OFFSET
		vertices.append(Vector3(center.x, center.y, 0.0))
		colors.append(color)
		for segment in range(STATIC_CONTACT_SEGMENTS):
			var angle := TAU * float(segment) / float(STATIC_CONTACT_SEGMENTS)
			var point := transform * (WorldShadow.CONTACT_OFFSET + Vector2(cos(angle), sin(angle)) * radius)
			vertices.append(Vector3(point.x, point.y, 0.0))
			colors.append(color)
		for segment in range(STATIC_CONTACT_SEGMENTS):
			indices.append_array(PackedInt32Array([first, first + 1 + segment,
				first + 1 + posmod(segment + 1, STATIC_CONTACT_SEGMENTS)]))


func _make_shadow_mesh(vertices: PackedVector3Array, colors: PackedColorArray,
		indices: PackedInt32Array, uvs := PackedVector2Array()) -> ArrayMesh:
	if vertices.is_empty() or indices.is_empty():
		return null
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	if not uvs.is_empty():
		arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _build_ground_shadow_meshes() -> void:
	_ground_shadow_contact_mesh = null
	_ground_shadow_cast_meshes.clear()
	var contact_vertices := PackedVector3Array()
	var contact_colors := PackedColorArray()
	var contact_indices := PackedInt32Array()
	var cast_groups: Dictionary = {}
	for raw in _ground_shadows:
		var shadow: Dictionary = raw
		var tex := shadow.tex as Texture2D
		if tex == null:
			continue
		var anchor: Vector2 = shadow.p - Vector2.ONE * _map.height_at(shadow.p)
		var ground: Transform2D = _map.ground_basis(shadow.p)
		var size: float = shadow.s
		_append_contact_fans(contact_vertices, contact_colors, contact_indices, anchor, ground, size)
		var info := _shadow_texture_info(tex)
		var texture: Texture2D = info.texture
		if texture == null:
			continue
		var key := texture.get_rid().get_id()
		if not cast_groups.has(key):
			cast_groups[key] = {"texture": texture, "quads": []}
		var rect := Rect2(-size * 0.5, -size * float(shadow.foot), size, size)
		# Match AtlasTexture canvas padding instead of stretching its sampled cell.
		var content: Rect2 = info.content
		rect = Rect2(rect.position + content.position * rect.size, content.size * rect.size)
		var cast := Transform2D(Vector2(1.0, 0.0), WorldShadow.CAST_SHEAR, WorldShadow.CAST_OFFSET)
		cast_groups[key].quads.append({"transform": Transform2D(0.0, anchor) * ground * GameMap.ISO_INV * cast,
			"rect": rect, "uv": info.uv, "alpha": float(shadow.alpha)})
	_ground_shadow_contact_mesh = _make_shadow_mesh(contact_vertices, contact_colors, contact_indices)
	for group in cast_groups.values():
		var vertices := PackedVector3Array()
		var uvs := PackedVector2Array()
		var colors := PackedColorArray()
		var indices := PackedInt32Array()
		for raw_quad in group.quads:
			var quad: Dictionary = raw_quad
			var alpha: float = quad.alpha
			_append_mesh_quad(vertices, uvs, colors, indices, quad.transform, (quad.rect as Rect2).grow(1.0),
				quad.uv, Color(0.03, 0.06, 0.04, alpha * 0.35))
			_append_mesh_quad(vertices, uvs, colors, indices, quad.transform, quad.rect, quad.uv,
				Color(0.03, 0.06, 0.04, alpha * 0.65))
		var mesh := _make_shadow_mesh(vertices, colors, indices, uvs)
		if mesh != null:
			_ground_shadow_cast_meshes.append({"mesh": mesh, "texture": group.texture, "anchors": group.quads.size()})


func _ensure_ground_shadow_meshes() -> void:
	# CampaignScenery overrides setup(), so build lazily from _draw after either
	# subclass has finished filling the inherited anchor list.
	if _ground_shadows.is_empty() or (_ground_shadow_contact_mesh != null and not _ground_shadow_cast_meshes.is_empty()):
		return
	_build_ground_shadow_meshes()


func shadow_batch_summary() -> Dictionary:
	var uses_batch := WorldShadow.scenery_batch_enabled() and _ground_shadow_contact_mesh != null \
		and not _ground_shadow_cast_meshes.is_empty()
	return {"anchors": _ground_shadows.size(), "uses_mesh_batch": uses_batch,
		"contact_mesh": _ground_shadow_contact_mesh != null,
		"cast_texture_groups": _ground_shadow_cast_meshes.size(),
		"draw_submissions": 1 + _ground_shadow_cast_meshes.size() if uses_batch else _ground_shadows.size() * 6,
		"route": "static_mesh" if uses_batch else "legacy_local_outline"}


func _draw_legacy_ground_shadows() -> void:
	for shadow in _ground_shadows:
		var p: Vector2 = shadow.p - Vector2.ONE * _map.height_at(shadow.p)
		var ground: Transform2D = _map.ground_basis(shadow.p)
		var s: float = shadow.s
		WorldShadow.draw_scenery_shadow(self, shadow.tex, p, s, float(shadow.foot), float(shadow.alpha), ground)


func _add_sprite(tex: Texture2D, p: Vector2, size: float, foot: float, tree: bool) -> ScenerySprite:
	var sprite := ScenerySprite.new()
	sprite.tex = tex
	sprite.size = size
	sprite.foot = foot
	sprite.is_tree = tree
	sprite.position = p
	sprite.set_meta("fog_clearance_px",maxf(24.0,size*maxf(0.35,foot-0.22)))
	sprite.z_as_relative = false
	sprite.z_index = clampi(1 + int(_map.project(p).y), 1, 3400)
	add_child(sprite)
	_sprites.append(sprite)
	_map.sync_render_position(sprite)
	return sprite


func _add_flag_overlay(marker: String, p: Vector2, size: float, foot: float, decor_key: String,
		level_id: String, normalized_rect: Array = [], text_only := false) -> void:
	var overlay := CampaignFlagOverlay.new()
	if not overlay.configure_static_marker(marker,size,foot,level_id,decor_key,
			normalized_rect,text_only):
		return
	overlay.position = p
	overlay.set_meta("fog_clearance_px",maxf(24.0,size*maxf(0.35,foot-0.22)))
	overlay.z_as_relative = false
	overlay.z_index = clampi(2 + int(_map.project(p).y), 1, 3400)
	add_child(overlay)
	_sprites.append(overlay)
	_map.sync_render_position(overlay)


func _cache_banks(x: int, y: int, terrain: int) -> void:
	if terrain == GameMap.T.WATER or terrain == GameMap.T.ROAD or terrain == GameMap.T.DOCK:
		return
	var terrace_land := terrain == GameMap.T.GRASS or terrain == GameMap.T.FOREST
	for side in BANK_SIDES:
		var neighbour := _map.t_at(x + side.x, y + side.y)
		var coast := neighbour == GameMap.T.WATER
		var terrace := terrace_land and (neighbour == GameMap.T.MARSH or neighbour == GameMap.T.REEDS)
		if not coast and not terrace:
			continue
		var origin := Vector2(x, y) * GameMap.CELL
		var a := origin
		var b := origin
		if side == Vector2i(1, 0):
			a += Vector2(GameMap.CELL, 0)
			b += Vector2(GameMap.CELL, GameMap.CELL)
		elif side == Vector2i(0, 1):
			a += Vector2(0, GameMap.CELL)
			b += Vector2(GameMap.CELL, GameMap.CELL)
		elif side == Vector2i(-1, 0):
			b += Vector2(0, GameMap.CELL)
		else:
			b += Vector2(GameMap.CELL, 0)
		_banks.append({"a": _map.project(a), "b": _map.project(b),
			"front": side.x + side.y > 0, "coast": coast, "tone": (x * 17 + y * 31) % 4})


func _draw() -> void:
	if _map == null:
		return
	draw_set_transform_matrix(GameMap.ISO_INV)
	if _reed_mesh!=null:
		draw_mesh(_reed_mesh,null)
	if StaticDrawBatch.enabled():
		if _bank_draw_batch == null:
			_bank_draw_batch = _build_bank_batch()
		if _bank_draw_batch.valid:
			_bank_draw_batch.draw(self)
		else:
			_draw_banks(self)
	else:
		_draw_banks(self)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	if WorldShadow.scenery_batch_enabled():
		_ensure_ground_shadow_meshes()
		if _ground_shadow_contact_mesh != null and not _ground_shadow_cast_meshes.is_empty():
			draw_mesh(_ground_shadow_contact_mesh, null)
			for entry in _ground_shadow_cast_meshes:
				draw_mesh(entry.mesh, entry.texture)
		else:
			# A missing cached resource must never silently drop shadows. This branch
			# is also useful when an incomplete art database is opened in the editor.
			_draw_legacy_ground_shadows()
	else:
		_draw_legacy_ground_shadows()
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _build_bank_batch() -> StaticDrawBatch:
	# Each row contains projected endpoints and all flags used by _draw_banks.
	# A batch retains only these inputs and meshes, never its scene or map.
	var key := _banks if OS.has_feature("windows") else []
	var reused := StaticDrawBatch.find_cached(_recent_banks, key) as StaticDrawBatch
	if reused != null:
		return reused
	var batch := StaticDrawBatch.new()
	_draw_banks(batch)
	batch.finish()
	StaticDrawBatch.remember(_recent_banks, key, batch)
	return batch


func static_bank_batch_summary() -> Dictionary:
	return _bank_draw_batch.summary() if _bank_draw_batch != null else {"valid": false, "draw_submissions": 0}


## One geometry recipe for the original commands and the ordered mesh cache.
## Reeds, shadows and depth-sorted child sprites retain their existing routes.
func _draw_banks(canvas) -> void:
	for bank in _banks:
		var a: Vector2 = bank.a
		var b: Vector2 = bank.b
		var depth := 3.0 if bank.coast else 5.0
		if bank.front:
			# 不画等宽亮边，避免把自然坡岸画成一圈水泥路缘。
			var ridge := PackedVector2Array()
			var foot := PackedVector2Array()
			for i in range(6):
				var p := a.lerp(b, float(i) / 5.0)
				var wobble := sin(p.x * 0.47 + p.y * 0.21) * 1.1
				ridge.append(p + Vector2(0, wobble))
				foot.append(p + Vector2(0, depth + wobble + sin(p.x * 0.19) * 0.7))
			var polygon := ridge.duplicate()
			var colors := PackedColorArray()
			var top := Color(0.29, 0.29, 0.17, 0.68)
			var bottom := Color(0.12, 0.18, 0.12, 0.48)
			for i in range(ridge.size()):
				colors.append(top)
			for i in range(foot.size() - 1, -1, -1):
				polygon.append(foot[i])
				colors.append(bottom)
			canvas.draw_polygon(polygon, colors)
			canvas.draw_polyline(foot, Color(0.08, 0.13, 0.10, 0.22), 1.4, true)
			if bank.tone == 1:
				canvas.draw_line(ridge[1], ridge[3], Color(0.54, 0.53, 0.33, 0.25), 1.0, true)
		elif bank.coast:
			canvas.draw_line(a, b, Color(0.12, 0.20, 0.17, 0.35), 1.6, true)
		if bank.coast and bank.tone == 2:
			var offset := Vector2(0, depth + 4.0) if bank.front else Vector2(0, -3)
			canvas.draw_line(a.lerp(b, 0.20) + offset, a.lerp(b, 0.75) + offset, Color(0.50, 0.65, 0.59, 0.13), 1.0, true)


## 不留完整不透明树冠盖住可通行林地里的士兵。仅作视觉避让。
func _process(delta: float) -> void:
	if _map.height_field != null:
		_sync_elevated_nodes()
	_visibility_tick += delta
	if _visibility_tick < 0.10 or _battle == null:
		return
	_visibility_tick = 0.0
	_refresh_fog_visibility()
	_refresh_canopy_visibility()


const CANOPY_CELL_SIZE := 96.0
const CANOPY_BODY_SIZE := Vector2(24, 40)


func _prepare_canopy_cache() -> void:
	var total := _trees.size() + _guard_posts.size()
	if _canopy_cache_count == total:
		return
	_canopy_cache_count = total
	_canopy_nodes.resize(total)
	_canopy_positions.resize(total)
	_canopy_rects.resize(total)
	_canopy_first.resize(total)
	_canopy_last.resize(total)
	_canopy_depths.resize(total)
	var idx := 0
	for tree in _trees:
		_fill_canopy_cache_entry(idx, tree)
		idx += 1
	for post in _guard_posts:
		_fill_canopy_cache_entry(idx, post)
		idx += 1


func _fill_canopy_cache_entry(idx: int, tree: ScenerySprite) -> void:
	_canopy_nodes[idx] = tree
	_canopy_positions[idx] = tree.position
	var tree_screen := _map.project(tree.position)
	var canopy := Rect2(tree_screen + Vector2(-tree.size * 0.37, -tree.size * 0.87), Vector2(tree.size * 0.74, tree.size * 0.82))
	_canopy_rects[idx] = canopy
	_canopy_first[idx] = _canopy_cell(canopy.position - CANOPY_BODY_SIZE - Vector2.ONE)
	_canopy_last[idx] = _canopy_cell(canopy.end + Vector2.ONE)
	_canopy_depths[idx] = tree.z_index


func _refresh_canopy_visibility() -> void:
	if _trees.is_empty() and _guard_posts.is_empty():
		return
	_prepare_canopy_cache()
	var bodies: Array[Rect2] = []
	var depths := PackedInt32Array()
	var body_cells: Dictionary[Vector2i, Array] = {}
	var min_cx := 2147483647
	var max_cx := -2147483648
	var min_cy := 2147483647
	var max_cy := -2147483648
	for unit in _battle.units:
		if not is_instance_valid(unit) or unit.hp <= 0 or unit.is_building or not unit.visible:
			continue
		var body := Rect2(_map.project(unit.position) + Vector2(-12, -38), CANOPY_BODY_SIZE)
		var cell := _canopy_cell(body.position)
		if cell.x < min_cx: min_cx = cell.x
		if cell.x > max_cx: max_cx = cell.x
		if cell.y < min_cy: min_cy = cell.y
		if cell.y > max_cy: max_cy = cell.y
		var bucket: Variant = body_cells.get(cell)
		if bucket == null:
			body_cells[cell] = [bodies.size()]
		else:
			(bucket as Array).append(bodies.size())
		bodies.append(body)
		depths.append(unit.z_index)
	var has_bodies := not body_cells.is_empty()
	for i in range(_canopy_cache_count):
		var tree := _canopy_nodes[i]
		if not is_instance_valid(tree):
			continue
		if not has_bodies:
			if not is_equal_approx(tree.modulate.a, 1.0):
				tree.modulate.a = 1.0
			continue
		if tree.position != _canopy_positions[i] or tree.z_index != _canopy_depths[i]:
			_fill_canopy_cache_entry(i, tree)
		var first := _canopy_first[i]
		var last := _canopy_last[i]
		var fade := false
		if last.x >= min_cx and first.x <= max_cx and last.y >= min_cy and first.y <= max_cy:
			fade = _canopy_overlaps_units_bounds(_canopy_rects[i], _canopy_depths[i],
				maxi(first.x, min_cx), mini(last.x, max_cx),
				maxi(first.y, min_cy), mini(last.y, max_cy),
				body_cells, bodies, depths)
		var alpha := 0.40 if fade else 1.0
		if not is_equal_approx(tree.modulate.a, alpha):
			tree.modulate.a = alpha


func _canopy_cell(position: Vector2) -> Vector2i:
	return Vector2i((position / CANOPY_CELL_SIZE).floor())


func _canopy_overlaps_units(canopy: Rect2, depth: int, body_cells: Dictionary[Vector2i, Array],
		bodies: Array[Rect2], depths: PackedInt32Array) -> bool:
	if body_cells.is_empty():
		return false
	# Each body is indexed by its top-left corner. Search one body size
	# past the top-left edge, with a pixel of padding for cell boundaries.
	var first := _canopy_cell(canopy.position - CANOPY_BODY_SIZE - Vector2.ONE)
	var last := _canopy_cell(canopy.end + Vector2.ONE)
	return _canopy_overlaps_units_bounds(canopy, depth, first.x, last.x, first.y, last.y, body_cells, bodies, depths)


func _canopy_overlaps_units_bounds(canopy: Rect2, depth: int, x0: int, x1: int, y0: int, y1: int,
		body_cells: Dictionary[Vector2i, Array], bodies: Array[Rect2], depths: PackedInt32Array) -> bool:
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var entries: Variant = body_cells.get(Vector2i(x, y))
			if entries == null:
				continue
			for index: int in entries:
				if depths[index] < depth and canopy.intersects(bodies[index]):
					return true
	return false


func _notification(what: int) -> void:
	if what == NOTIFICATION_POST_ENTER_TREE and is_instance_valid(_map):
		# A restored scenery tree is first built detached. Canvas entry can
		# resend the logical transform, so apply the elevation once after mounting.
		_sync_static_elevation()


func _sync_static_elevation() -> void:
	for sprite in _sprites:
		_map.sync_render_position(sprite)
	if is_instance_valid(_entrance):
		for part in _entrance._gate_parts + _entrance._side_gate_parts + _entrance._wall_parts:
			_map.sync_render_position(part)


func _sync_elevated_nodes() -> void:
	for unit in _battle.units:
		if is_instance_valid(unit):
			_map.sync_render_position(unit)
	if is_instance_valid(_battle.fx_root):
		for effect in _battle.fx_root.get_children():
			if effect is Node2D:
				_map.sync_render_position(effect)


func draw_unit_shadow(unit: Node2D, death_f: float) -> void:
	# Compatibility entry point for older scenery callers. Unit now invokes the
	# shared renderer directly, so campaign scenery cannot add a second shadow.
	var tex: Texture2D
	if unit.is_building:
		tex = Art.building_texture(unit.key)
	elif unit.setup_def.has("campaign_object"):
		tex = Art.campaign_object_texture(String(unit.setup_def.campaign_object), String(unit.get_meta("ship_state", "default")), unit.animation_direction)
	else:
		tex = Art.unit_texture(unit.key, unit.visual_art_variant(), unit.animation_direction)
	if tex == null and unit.is_building:
		tex = Art.terrain_texture(unit.key)
	var directional := Art.campaign_object_uses_directional_source(String(unit.setup_def.campaign_object), String(unit.get_meta("ship_state", "default")), unit.animation_direction) if unit.setup_def.has("campaign_object") else Art.unit_anim_uses_directional_source(unit._anim_key(), "idle", unit.animation_direction, unit.visual_art_variant())
	WorldShadow.draw_unit(unit, death_f, tex, directional)


static func _draw_contact(canvas: Node2D, radius: float, alpha: float) -> void:
	WorldShadow.draw_contact(canvas, radius, alpha)


static func _draw_cast(canvas: Node2D, tex: Texture2D, rect: Rect2, origin: Vector2, alpha: float, flip := false, ground := Transform2D.IDENTITY) -> void:
	WorldShadow.draw_cast(canvas, tex, rect, origin, alpha, flip, ground)


class ScenerySprite extends Node2D:
	var tex: Texture2D
	var size := 100.0
	var foot := 0.8
	var is_tree := false

	func _draw() -> void:
		draw_set_transform_matrix(GameMap.ISO_INV)
		draw_texture_rect(tex, Rect2(-size * 0.5, -size * foot, size, size), false)
		draw_set_transform_matrix(Transform2D.IDENTITY)
