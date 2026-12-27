extends RefCounted

# One persistent wet-weather batch. Positions are written at contact, so the
# wake belongs to the ground even when the unit turns or changes LOD.
const SPRAY = preload("res://effects/climate/steps85.gdshader")
const T = GameMap.T
const CAP := 160
const RANGE2 := 39.0 * 39.0
const FOOT := [&"Foot.L", &"Foot.R"]
const HOOF := [&"Fore3.L", &"Fore3.R", &"Hind3.L", &"Hind3.R"]

class Contact:
	var stamp := -1
	var rig_id := -1
	var point := Vector3.ZERO
	var bones := PackedInt32Array()
	var pivot := PackedVector3Array()
	var previous := PackedFloat32Array()
	var dipped := PackedByteArray()
	var ready := PackedFloat32Array()
	var falling := PackedByteArray()

	func bind(skeleton: Skeleton3D, mount: bool) -> void:
		rig_id = skeleton.get_instance_id()
		for name in (HOOF if mount else FOOT):
			var id := skeleton.find_bone(name)
			if id < 0:
				bones.clear()
				return
			bones.append(id)
			var rest := skeleton.get_bone_global_rest(id)
			var down := Vector3(0., -rest.origin.y, .022 if mount else .041)
			pivot.append(rest.basis.inverse() * down)
			previous.append(0.)
			ready.append(0.)
			dipped.append(1)
			falling.append(0)

var active := false
var local
var _dry := false
var _shower_level := 0.
var amount := 0
var hooves := 0
var types := PackedInt32Array([0,0,0,0])
var _pool: MultiMeshInstance3D
var _sheet: MultiMesh
var _surface: ShaderMaterial
var _last := -10.0
var _index := 0
var _live := 0
var _time := 0.
var _frame := 0
var _chart
var _eye := Vector3.ZERO
var _visits := {}

static func _mesh() -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var index := PackedInt32Array()
	# Two broken, shallow sheets and twelve ballistic drops with closed volume.
	for row in 2:
		var start := v.size()
		for n in 25:
			var angle := TAU * float(n) / 24.
			var side := Vector2.from_angle(angle)
			for edge in 2:
				v.append(Vector3(side.x, .001 * edge, side.y))
				uv.append(Vector2(float(row), float(edge)))
				uv2.append(side)
			if n == 24:
				break
			var i := start + n * 2
			index.append_array(PackedInt32Array([i, i+1, i+2, i+2, i+1, i+3]))
	var bead := [Vector3.UP, Vector3.RIGHT, Vector3.BACK, Vector3.LEFT, Vector3.FORWARD, Vector3.DOWN]
	for n in 12:
		var start := v.size()
		var side := Vector2.from_angle(2.399963 * n + .25)
		for point: Vector3 in bead:
			v.append(point)
			uv.append(Vector2(2.0, float(n)))
			uv2.append(side)
		for k in 4:
			var a := start + 1 + k
			var b := start + 1 + ((k + 1) % 4)
			index.append_array(PackedInt32Array([start, a, b, start+5, b, a]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	arrays[Mesh.ARRAY_INDEX] = index
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return result

func _open(climate) -> void:
	_pool = climate._batch("SoleSpray", _mesh(), SPRAY, CAP)
	# A spell can soak one patch while the global weather node is hidden.
	_pool.reparent(climate.get_parent(),false)
	_sheet = _pool.multimesh
	_sheet.visible_instance_count = 0
	_surface = _pool.material_override
	_surface.render_priority = 1
	_surface.set_shader_parameter("lake_present", climate.lake_present)
	if climate.shelter:
		_surface.set_shader_parameter("rooftops", climate.shelter.texture)

func begin(s, dt: float) -> void:
	_frame += 1
	var moisture = s.region.climate
	_dry = not is_instance_valid(moisture) or not moisture.visible or s.rain <= .42
	active = dt > 0. and is_instance_valid(moisture) and (not _dry or local != null) \
		and s.battle.phase == s.battle.Phase.FIGHT and not s.battle.sealed
	if not active:
		if _live > 0 and is_instance_valid(_pool) and (_dry and not local):
			_sheet.visible_instance_count = 0
			_live = 0
			_index = 0
			_visits.clear()
		if _live > 0 and s.battle.phase != s.battle.Phase.FIGHT:
			_sheet.visible_instance_count = 0
			_live = 0
			_index = 0
		return
	_eye = s.eye.global_position
	_chart = s.battle.map
	_time = s.clock
	if not is_instance_valid(_pool):
		_open(moisture)
		_surface.set_shader_parameter("sight",s.region.geo.sight)
		_surface.set_shader_parameter("extent",s.region.field.extent)
	var air: Vector4 = moisture.last
	var liquid: Vector4 = moisture.liquid
	if local:
		air = Vector4(s.region.motion.time,s.night,1.,s.wind)
		liquid.x = s.region.motion.drift
		liquid.w = s.rain
	_shower_level = smoothstep(.42,.94,s.rain)
	_surface.set_shader_parameter("air", air)
	_surface.set_shader_parameter("liquid", liquid)
	_advance_traces()

func _advance_traces() -> void:
	_surface.set_shader_parameter("step_time", _time)
	if _live > 0 and _time - _last > .64:
		_sheet.visible_instance_count = 0
		_live = 0
		_index = 0
	if _frame % 64 == 0:
		for id in _visits.keys():
			if _frame - _visits[id].stamp > 32:
				_visits.erase(id)

func person(model) -> void:
	if not model.visible or model.mounted or model.aboard or model.speed < 7.5 or model.lod < 0 \
			or model.body.clip not in ["Walk","Run"] or model.position.distance_squared_to(_eye) > RANGE2:
		return
	_sample(model.u.entity_id,model.body.rig,model.position,model.speed,model.heading,false)

func mount(entry) -> void:
	var body = entry.model
	if entry.speed < 7.5 or body.kind not in ["horse","camel","elephant"] or body.last_action not in ["Walk","Run"] \
			or body.position.distance_squared_to(_eye) > RANGE2:
		return
	_sample(entry.u.entity_id,body.rig,body.position,entry.speed,entry.heading,true)

func _sample(id: int, rig: Skeleton3D, position: Vector3, speed: float, heading: float, mount_kind: bool) -> void:
	if not rig:
		return
	if _dry and local.cover(Vector2(position.x,position.z)) < .03:
		return
	var contact: Contact = _visits.get(id)
	if not contact or contact.rig_id != rig.get_instance_id():
		contact = Contact.new()
		contact.bind(rig,mount_kind)
		_visits[id] = contact
	var new_stride := contact.stamp != _frame-1 or position.distance_squared_to(contact.point) > 2.25
	contact.point = position
	contact.stamp = _frame
	for i in contact.bones.size():
		var sole := rig.get_bone_global_pose(contact.bones[i]) * contact.pivot[i]
		var last := contact.previous[i]
		contact.previous[i] = sole.y
		if new_stride:
			contact.dipped[i] = int(sole.y < .039)
			contact.falling[i] = 0
			continue
		if sole.y >= .051:
			contact.dipped[i] = 0
		if sole.y < last - .002:
			contact.falling[i] = 1
		if contact.dipped[i] != 0 or contact.falling[i] == 0 or _time < contact.ready[i]:
			continue
		if sole.y > .034 and (sole.y < last or last > .069):
			continue
		contact.dipped[i] = 1
		contact.falling[i] = 0
		contact.ready[i] = _time + .175
		var p := rig.global_transform * sole
		_stamp(p, heading, speed, mount_kind, (id * 13 + i * 29 + amount * 7) % 97)

func _stamp(p: Vector3, heading: float, speed: float, horse: bool, salt: int) -> void:
	var wet := _shower_level
	if local:
		wet = maxf(wet,local.cover(Vector2(p.x,p.z)))
	if wet < .015:
		return
	var cell: Vector2i = _chart.world_to_cell(Vector2(p.x,p.z) * 16.)
	var tile: int = _chart.grid[cell.y * _chart.w + cell.x]
	var substrate := 0
	match tile:
		T.HALL, T.TOWN, T.PLAZA, T.DOCK: substrate = 1
		T.SHORE, T.MARSH, T.WATER, T.REEDS: substrate = 2
		T.GRASS, T.FOREST, T.FIELD: substrate = 3
	_place_trace(p, heading, speed, horse, salt, substrate, wet)

func _place_trace(p: Vector3, heading: float, speed: float, horse: bool, salt: int, substrate: int, wet: float) -> void:
	var power := clampf(.53 + speed * .005, .54, 1.18) + (.39 if horse else .0)
	_sheet.set_instance_transform(_index, Transform3D(Basis(Vector3.UP,heading),p))
	_sheet.set_instance_custom_data(_index, Color(_time, float(substrate)+wet*.25, power, float(salt)/97.))
	_index = (_index+1) % CAP
	_last = _time
	if _live < CAP:
		_live += 1
		_sheet.visible_instance_count = _live
	amount += 1
	hooves += int(horse)
	types[substrate] += 1
