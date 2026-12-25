extends RefCounted

# A chart is stretched independently along each axis. Do the geometry in
# battle coordinates and apply both axes only when emitting screen points.
const INK := Color("101f24e0")
const CLEAR := Color("8ae6f7")
const WALK := Color("ffcf78")
const BLOCKED := Color("ff805e")

static func preview(chart, at: Vector2, ratio: Vector2) -> Dictionary:
	var b = chart.battle
	if not b.pointing_spell() or ratio.x <= .0 or ratio.y <= .0:
		return {}
	var item: bool = b._item_armed != ""
	var caster = b._item_caster if item else b._ability_caster
	if not is_instance_valid(caster) or caster.hp <= .0:
		return {}
	var raw: Dictionary = b._aim_spec()
	if raw.is_empty():
		return {}
	var point := (at / ratio).clamp(Vector2.ZERO,chart.size/ratio-Vector2.ONE*.01)
	var src: Vector2 = caster.position
	var foe = null
	var single: bool = raw.get("target","point") == "unit"
	if single:
		foe = b._map_cast_unit(point,ratio,raw)
		if not is_instance_valid(foe):
			return {"shape":"miss","goal":point}
		point = foe.position
	var reach: float = b.item_cast_range(raw) if item else b.ability_cast_range(caster,raw)
	var walk := is_finite(reach) and src.distance_to(point) > reach
	var origin := point.move_toward(src,reach) if walk else src
	var spec: Dictionary = raw if item else b._scaled_ability(raw,b._hero_rb(caster),b._hero_db(caster))
	var rank := 1
	if not item and b._ability_slot >= 0 and b._ability_slot < caster.slot_count():
		rank = maxi(1, int(caster.ability_slots[b._ability_slot].rank))
	var form: Dictionary
	if single or not chart.field_guide:
		var radius := maxf(.0, float(spec.get("radius",spec.get("effect",{}).get("radius",.0))))
		form = {"shape":"area","at":point,"radius":radius}
	else:
		form = chart.field_guide.guide(caster,spec,rank,origin,point)
	form["goal"] = point
	form["source"] = src
	form["origin"] = origin
	form["walk"] = walk
	form["single"] = single
	return form

static func _outline(chart, path: PackedVector2Array, col: Color) -> void:
	if path.size() < 2:
		return
	chart.draw_polyline(path,INK,3.2,true)
	chart.draw_polyline(path,col,1.35,true)

static func _oval(chart, center: Vector2, radius: float, ratio: Vector2, col: Color) -> void:
	var path := PackedVector2Array()
	for i in 37:
		path.append((center+Vector2.from_angle(i*TAU/36.)*radius)*ratio)
	_outline(chart,path,col)

static func _under_finger(chart, target: Vector2, color: Color) -> void:
	# At normal touch size the thumb covers the entire centre of a spell.
	# Keep both axes visible outside its pad, including against the frame.
	for axis: Vector2 in [Vector2.RIGHT, Vector2.DOWN]:
		for side: float in [-1., 1.]:
			var extent: float = axis.dot(chart.size-target if side>.0 else target)
			if extent<10.:continue
			var end := target + axis*side*(extent-2.)
			var start := target + axis*side*minf(17.,extent*.55)
			chart.draw_line(start,end,INK,2.8,true)
			chart.draw_line(start,end,Color(color,.78),1.2,true)
			var wing := axis.orthogonal()*3.
			_outline(chart,PackedVector2Array([end-wing,end-axis*side*3.,end+wing]),color)


static func paint(chart, at: Vector2, ratio: Vector2, finger := false) -> void:
	var form := preview(chart,at,ratio)
	if form.is_empty():
		return
	var aim: Vector2 = form.goal * ratio
	if finger:
		_under_finger(chart,aim,BLOCKED if form.shape=="miss" else (WALK if form.walk else CLEAR))
	if form.shape == "miss":
		for dir: Vector2 in [Vector2(3.3,3.3),Vector2(3.3,-3.3)]:
			_outline(chart,PackedVector2Array([aim-dir,aim+dir]),BLOCKED)
		return
	var start: Vector2 = form.origin
	var tone := WALK if form.walk else CLEAR
	if form.walk:
		var src: Vector2 = form.source * ratio
		chart.draw_dashed_line(src,start*ratio,INK,3.,3.)
		chart.draw_dashed_line(src,start*ratio,WALK,1.2,3.)
		chart.draw_circle(start*ratio,2.9,INK,true,-1.,true)
		chart.draw_circle(start*ratio,1.7,WALK,true,-1.,true)
	match form.shape:
		"strip":
			var d: Vector2 = form.dir
			var a: Vector2 = form.start
			var z: Vector2 = a + d*form.length
			var w := d.orthogonal()*float(form.half)
			_outline(chart,PackedVector2Array([(a+w)*ratio,(z+w)*ratio,(z-w)*ratio,(a-w)*ratio,(a+w)*ratio]),tone)
			if form.get("arrows",true) and form.length*ratio.x>7.:
				var arrow: Vector2 = (d*ratio).normalized()*3.0
				var tip := (a.lerp(z,.7))*ratio
				var side := arrow.orthogonal()*.73
				_outline(chart,PackedVector2Array([tip-arrow+side,tip,tip-arrow-side]),tone)
		"sector":
			var arc: Dictionary = form.arc
			var fan := PackedVector2Array([start*ratio])
			for i in 17:
				var point: Vector2 = start + arc.dir.rotated(arc.half_angle*(i*.125-1.))*arc.reach
				fan.append(point * ratio)
			fan.append(start*ratio)
			_outline(chart,fan,tone)
		"jump":
			chart.draw_dashed_line(start*ratio,form.landing*ratio,tone,1.3,3.)
			if form.radius>0.:_oval(chart,form.landing,form.radius,ratio,tone)
		"area","ward":
			if form.single:
				chart.draw_dashed_line(start*ratio,aim,tone,1.15,3.)
			if form.radius*minf(ratio.x,ratio.y)>2.1:
				_oval(chart,form.at,form.radius,ratio,tone)
	if form.has("landing"):
		aim = form.landing*ratio
	elif form.shape=="ward":
		aim = form.at*ratio
	var radius := 5.0 if form.single else 3.0
	chart.draw_arc(aim,radius,.0,TAU,20,INK,3.,true)
	chart.draw_arc(aim,radius,.0,TAU,20,tone,1.45,true)
	chart.draw_circle(aim,1.1,tone,true,-1.,true)
