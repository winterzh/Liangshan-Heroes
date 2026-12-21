extends RefCounted
## 人物志召唤阵。只读技能数量，进场、站位与动画统一由主角的播放游标驱动。
## 以初始镜头的舞台方位排阵。旋转观察时每个演员保持世界坐标。
const Actor = preload("res://scripts/actor.gd")
const Cast = preload("res://chronicle/ensemble/cast.gd")
const Animal = preload("res://chronicle/fauna/body.gd")
const HUMANOID := ["eidolon", "skeleton", "treant"]
const LATERAL := Vector3(.88294759, .0, -.46947156)
const FRONT := Vector3(.46947156, .0, .88294759)
const HEADING := .48869219

var company: Array[Actor] = []
var anchors: Array[Vector3] = []
var category := ""
var shown := 0

func prepare(parent: Node3D, kind: String, total: int) -> void:
	category = kind
	if kind not in HUMANOID:
		return
	for i in total:
		var pawn := Actor.new()
		parent.add_child(pawn)
		pawn.setup(Cast.model_id(kind, "", 0), false)
		Cast.dress(pawn, kind, "", 0, 0)
		pawn.paused = true
		pawn.hide()
		company.append(pawn)

func clear() -> void:
	shown = 0
	anchors.clear()
	category = ""
	for pawn in company:
		pawn.hide()
		pawn.queue_free()
	company.clear()

# 头排先落、第二排从肩外侧入场。第五只妖兽跃过同伴后方，避免正中挡住本体。
func _place(i: int, total: int, t: float) -> Vector3:
	var side := 1. if i % 2 == 0 else -1.
	var arrival := smoothstep(.0, .52, t)
	var lunge := sin(smoothstep(.47, .91, t) * PI)
	var across := .68
	var depth := -.30
	var height := .009
	if total >= 4:
		across = .56 if i < 2 else .88
		depth = .20 if i < 2 else -.54
	if category == "familiar":
		across = .82 - .10 * sin(t * TAU)
		height = .55 + .34 * sin(t * PI) + .042 * cos(t * 4. * PI + i)
	elif category == "monkey":
		height += (.15 if i < 2 else .21) * pow(sin(t * PI * 1.78), 4.)
		depth += .076
	elif category == "serpent":
		across += .082 * sin(2.55 * TAU * t + float(i))
	elif category == "spirit":
		across += .08 * sin(t * PI)
		if i == 4:
			across = .47
			depth = -.93
			height += .42 * sin(PI * t)
		else:
			depth -= .06
	elif category in HUMANOID:
		depth -= .17 if total > 2 else .0
		across += .035
	across += (.0 if category == "familiar" else .055) * lunge
	depth += -.18 * (1. - arrival) + .115 * lunge
	return LATERAL * (side * across) + FRONT * depth + Vector3.UP * height

func sample(herd: Array[Animal], t: float, contact: float) -> void:
	anchors.clear()
	shown = 0
	var total := company.size() + herd.size()
	if total == 0:
		return
	var alive := clampf((t - contact) / maxf(1. - contact, .01), .0, 1.)
	for i in total:
		var left := .033 * i
		var phase := clampf((alive - left) / (1. - left), .0, 1.)
		var reveal := smoothstep(.0, .17, phase) * (1. - smoothstep(.81, .986, phase))
		var mark := _place(i, total, phase)
		anchors.append(Vector3(mark.x, .018, mark.z))
		var turn := 1. if i % 2 == 0 else -1.
		var yaw := HEADING + turn * (.29 + .10 * sin(phase * TAU))
		var human := i < company.size()
		var pawn: Node3D = company[i] if human else herd[i - company.size()]
		pawn.position = mark
		pawn.rotation.y = yaw
		pawn.visible = reveal > .005
		if not pawn.visible:
			continue
		shown += 1
		if human:
			var body := company[i]
			var size := .37 if total > 2 else (.46 if category == "treant" else .49)
			body.scale = Vector3.ONE * size * reveal
			body.play("Attack", false, true)
			body.seek(body.duration * smoothstep(.06, .94, phase))
			continue
		var animal := herd[i - company.size()]
		var k := .48
		var clip := "Attack"
		var cursor := maxf(.0, phase - .15) * 1.1
		match category:
			"spirit":
				k = .318 if i != 4 else .30
				clip = "Run"
				cursor = .94 * phase
			"serpent":
				k = .456
				cursor = phase * .95
				animal.rotation.y = yaw + .23 * sin(phase * TAU * 1.61 + i)
			"monkey":
				k = .425
				cursor = phase * .93
			"familiar":
				k = .402
				clip = "Run"
				cursor = 1.19 * phase
				animal.rotation.z = turn * .16 * cos(phase * TAU)
			"tiger","beast":
				k = .501 if category == "tiger" else .534
				if category == "beast":
					animal.rotation.y = HEADING + turn * (.58 - .23 * sin(phase * PI))
		animal.scale = Vector3.ONE * k * reveal
		animal.sample(clip, cursor)
