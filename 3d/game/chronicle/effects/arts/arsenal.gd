extends RefCounted
## 兵器长轴 +Z，单面开刃朝 +X。纹色权重存在 COLOR.a，金属度和粗糙度存在 UV2。
const KEYS := [
	"jian", "dao", "dagger", "spear", "halberd", "glaive", "axe", "hammer", "mace", "staff",
	"club", "whip", "hook", "arrow", "dart", "bolt", "shield", "link", "needle", "fork", "cannon",
]

enum {
	EDGE, SILVER, STEEL, BLUE, IRON, BLACK, LIGHT_GOLD, GOLD, BRONZE, PATINA,
	OAK, GRAIN, HEART, LACQUER, HIDE, CORD, VERMILION, WINE, JADE, IVORY, QUILL,
}

# sRGB，染色权重，金属度，粗糙度。刃口留白，铜胎暗处偏暖，缨线可染色。
const FINISH := [
	[Color("eefaff"), .10, .90, .18], [Color("c1d5dd"), .14, .87, .25],
	[Color("889fb2"), .21, .83, .32], [Color("52687c"), .28, .80, .36],
	[Color("344150"), .22, .74, .42], [Color("202831"), .18, .65, .48],
	[Color("ffe5a0"), .12, .84, .23], [Color("dfa450"), .17, .81, .32],
	[Color("925328"), .14, .72, .39], [Color("456b67"), .26, .48, .52],
	[Color("a56035"), .11, .00, .52], [Color("ce8850"), .10, .00, .47],
	[Color("75402a"), .09, .00, .56], [Color("762e23"), .18, .06, .34],
	[Color("432822"), .13, .00, .66], [Color("c59c6c"), .38, .00, .64],
	[Color("cf3922"), .55, .00, .56], [Color("771f27"), .48, .00, .62],
	[Color("29978c"), .44, .10, .20], [Color("f0e7cf"), .24, .00, .53],
	[Color("6a5243"), .19, .00, .61],
]

# 从 +Z 看逆时针。x 是该断面左右界内的比例，y 是相对厚度。
const FULLER := [
	Vector2(1,0), Vector2(.88,.52), Vector2(.61,1), Vector2(.56,.77),
	Vector2(.44,.77), Vector2(.39,1), Vector2(.12,.52), Vector2(0,0),
	Vector2(.12,-.52), Vector2(.39,-1), Vector2(.44,-.77), Vector2(.56,-.77),
	Vector2(.61,-1), Vector2(.88,-.52),
]
const SINGLE := [
	Vector2(1,0), Vector2(.82,.49), Vector2(.29,1), Vector2(.23,.79),
	Vector2(.13,.83), Vector2(.07,1), Vector2(0,.73), Vector2(0,-.73),
	Vector2(.07,-1), Vector2(.13,-.83), Vector2(.23,-.79), Vector2(.29,-1), Vector2(.82,-.49),
]
const RIDGE := [
	Vector2(1,0), Vector2(.84,.43), Vector2(.56,.85), Vector2(.5,1),
	Vector2(.44,.85), Vector2(.16,.43), Vector2(0,0), Vector2(.16,-.43),
	Vector2(.44,-.85), Vector2(.5,-1), Vector2(.56,-.85), Vector2(.84,-.43),
]
const DIAMOND := [Vector2(1,0), Vector2(.5,1), Vector2(0,0), Vector2(.5,-1)]
const OCTAGON := [
	Vector2(1,.55), Vector2(.78,1), Vector2(.22,1), Vector2(0,.55),
	Vector2(0,-.55), Vector2(.22,-1), Vector2(.78,-1), Vector2(1,-.55),
]
const SWORD := [EDGE, SILVER, STEEL, BLUE, STEEL, STEEL, EDGE, EDGE, SILVER, STEEL, BLUE, STEEL, STEEL, EDGE]
const SABRE := [EDGE, SILVER, STEEL, BLUE, STEEL, SILVER, BLUE, STEEL, STEEL, BLUE, STEEL, STEEL, EDGE]
const POINT := [EDGE, STEEL, SILVER, BLUE, SILVER, EDGE, EDGE, STEEL, SILVER, BLUE, SILVER, EDGE]
const BRASS := [LIGHT_GOLD, GOLD, BRONZE, GOLD, LIGHT_GOLD, GOLD, BRONZE, GOLD]

static func build(key:String) -> ArrayMesh:
	var f := Forge.new()
	match key:
		"jian": _jian(f)
		"dao": _dao(f)
		"dagger": _dagger(f)
		"spear": _spear(f)
		"halberd": _halberd(f)
		"glaive": _glaive(f)
		"axe": _axe(f)
		"hammer": _hammer(f)
		"mace": _mace(f)
		"staff": _staff(f)
		"club": _club(f)
		"whip": _whip(f)
		"hook": _hook(f)
		"arrow": _arrow(f)
		"dart": _dart(f)
		"bolt": _bolt(f)
		"shield": _shield(f)
		"link": _link(f)
		"needle": _needle(f)
		"fork": _fork(f)
		"cannon": _cannon(f)
		_: return ArrayMesh.new()
	return f.bake()

class Forge:
	var pos := PackedVector3Array()
	var norm := PackedVector3Array()
	var colors := PackedColorArray()
	var pbr := PackedVector2Array()
	var ids := PackedInt32Array()
	var base := PackedColorArray()
	var finish := PackedVector2Array()

	func _init() -> void:
		for swatch:Array in FINISH:
			var rgb:Color = swatch[0]
			base.append(Color(rgb.srgb_to_linear(), swatch[1]))
			finish.append(Vector2(swatch[2], swatch[3]))

	func bake() -> ArrayMesh:
		var lo := pos[0]
		var hi := lo
		for p:Vector3 in pos:
			lo = lo.min(p)
			hi = hi.max(p)
		var mid := (lo + hi) * .5
		var scale := 1. / (hi.z - lo.z)
		var uv := PackedVector2Array()
		uv.resize(pos.size())
		for i in pos.size():
			pos[i] = (pos[i] - mid) * scale
			uv[i] = Vector2(pos[i].x + .5, pos[i].z + .5)
		var data := []
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX] = pos
		data[Mesh.ARRAY_NORMAL] = norm
		data[Mesh.ARRAY_COLOR] = colors
		data[Mesh.ARRAY_TEX_UV] = uv
		data[Mesh.ARRAY_TEX_UV2] = pbr
		data[Mesh.ARRAY_INDEX] = ids
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
		return mesh

	func _vertex(p:Vector3, n:Vector3, metal:int) -> void:
		pos.append(p)
		norm.append(n)
		colors.append(base[metal])
		pbr.append(finish[metal])

	# 构造时按外法线右手序，写入索引时一次翻成 Godot 顺时针正面。
	func _face(a:int, b:int, c:int) -> void:
		ids.append(a)
		ids.append(c)
		ids.append(b)

	func _tri(a:Vector3, b:Vector3, c:Vector3, metal:int) -> void:
		var n := (b - a).cross(c - a)
		if n.length_squared() < 1.0e-22:
			return
		n = n.normalized()
		var start := pos.size()
		_vertex(a, n, metal)
		_vertex(b, n, metal)
		_vertex(c, n, metal)
		_face(start, start + 1, start + 2)

	func _quad(a:Vector3, b:Vector3, c:Vector3, d:Vector3, metal:int) -> void:
		if a == b or b == c:
			_tri(a, c, d, metal)
			return
		if c == d or a == d:
			_tri(a, b, c, metal)
			return
		var n := (c - a).cross(d - b).normalized()
		var start := pos.size()
		_vertex(a, n, metal)
		_vertex(b, n, metal)
		_vertex(c, n, metal)
		_vertex(d, n, metal)
		_face(start, start + 1, start + 2)
		_face(start, start + 2, start + 3)

	func _cap(ring:PackedVector3Array, metal:int, front:bool) -> void:
		if ring[0] == ring[1]:
			return
		var mid := Vector3.ZERO
		for p:Vector3 in ring:
			mid += p
		mid /= float(ring.size())
		for i in ring.size():
			var j := (i + 1) % ring.size()
			if front:
				_tri(mid, ring[i], ring[j], metal)
			else:
				_tri(mid, ring[j], ring[i], metal)

	func _join(a:PackedVector3Array, b:PackedVector3Array, paints:Array) -> void:
		for i in a.size():
			var j := (i + 1) % a.size()
			_quad(a[i], a[j], b[j], b[i], paints[i % paints.size()])

	# 沿 +Z 放样。每一站给出左界、右界、轴向位置、半厚度，刃尖允许收成单点。
	func carve(rows:Array, section:Array, paints:Array, frame:=Basis.IDENTITY, at:=Vector3.ZERO) -> void:
		var last := PackedVector3Array()
		for row:Vector4 in rows:
			var ring := PackedVector3Array()
			for q:Vector2 in section:
				var p := Vector3(lerpf(row.x, row.y, q.x), row.w * q.y, row.z)
				ring.append(at + frame * p)
			if last.is_empty():
				_cap(ring, paints[0], false)
			else:
				_join(last, ring, paints)
			last = ring
		_cap(last, paints[0], true)

	# 旋成体剖线交替给出轴位和半径。圆车件共享周向法线，棱面、木纹、尖端各自切开。
	func turn(path:Array, paints:Array, sides:=8, at:=Vector3.ZERO, axis:=Vector3.BACK,
			aspect:=Vector2.ONE, phase:=0., facets:=false) -> void:
		var z := axis.normalized()
		var y := z.cross(Vector3.UP if absf(z.x) > .98 else Vector3.RIGHT).normalized()
		var x := y.cross(z)
		var radii := PackedVector3Array()
		var normals := PackedVector3Array()
		for j in sides:
			var theta := TAU * j / sides + phase
			radii.append(x * (cos(theta) * aspect.x) + y * (sin(theta) * aspect.y))
			normals.append(x * (cos(theta) / aspect.x) + y * (sin(theta) / aspect.y))
		var last := PackedVector3Array()
		for k in range(0, path.size(), 2):
			var h:float = path[k]
			var r:float = path[k + 1]
			var ring := PackedVector3Array()
			for radial:Vector3 in radii:
				ring.append(at + z * h + radial * r)
			if k == 0:
				_cap(ring, paints[0], false)
				last = ring
				continue
			var metal:int = paints[(k >> 1) - 1]
			var dh:float = h - path[k - 2]
			var dr:float = r - path[k - 1]
			if metal == OAK:
				_join(last, ring, [HEART, OAK, GRAIN, OAK, HEART, GRAIN, OAK, OAK])
			elif facets or r == 0. or path[k - 1] == 0.:
				_join(last, ring, [metal])
			else:
				var start := pos.size()
				for i in sides:
					var n := (normals[i] * dh - z * dr).normalized()
					_vertex(last[i], n, metal)
					_vertex(ring[i], n, metal)
				for i in sides:
					var a := start + 2 * i
					var b := start + 2 * ((i + 1) % sides)
					_face(a, b, b + 1)
					_face(a, b + 1, a + 1)
			last = ring
		_cap(last, paints[-1], true)

	# 椭圆吊环、刀环与两侧带直边的锻焊链环。绕丝截面沿路径法线转向。
	func loop(at:Vector3, rx:float, rz:float, wire:float, metal:int, steps:=16, sides:=6,
			straight:=false, frame:=Basis.IDENTITY) -> void:
		var start := pos.size()
		var count := steps + 2 if straight else steps
		var curve := rx if straight else rz
		for i in count:
			var lower := straight and i > (steps >> 1)
			var a := TAU * (i - 1 if lower else i) / steps
			var dz := (curve - rz) if lower else (rz - curve)
			var core := Vector3(rx * cos(a), 0., curve * sin(a) + dz)
			var radial := Vector3(cos(a) / rx, 0., sin(a) / curve).normalized()
			for j in sides:
				var t := TAU * j / sides
				var n := radial * cos(t) + Vector3.UP * sin(t)
				_vertex(at + frame * (core + wire * n), frame * n, metal)
		for i in count:
			var a := start + i * sides
			var b := start + ((i + 1) % count) * sides
			for j in sides:
				var k := (j + 1) % sides
				_face(a + j, a + k, b + k)
				_face(a + j, b + k, b + j)

	# 斜缠握把，间隔处缩入，端部收平贴住铜箍。
	func grip(a:float, b:float, r:float, wraps:int, cloth:int, shade:int) -> void:
		var last := PackedVector3Array()
		var pitch := (b - a) / wraps
		for i in 2 * wraps + 1:
			var ring := PackedVector3Array()
			var radius := r if i % 2 else r * .88
			var tilt := .33 * pitch if i > 0 and i < 2 * wraps else 0.
			for j in 8:
				var theta := TAU * j / 8.
				ring.append(Vector3(radius * cos(theta), radius * sin(theta), a + pitch * .5 * i + tilt * cos(theta)))
			if i == 0:
				_cap(ring, shade, false)
			else:
				_join(last, ring, [cloth if i % 2 else shade])
			last = ring
		_cap(last, shade, true)

	func stud(at:Vector3, depth:float, r:float, stone:=JADE) -> void:
		turn([-depth - .4*r,.46*r, -depth - .17*r,r, depth + .17*r,r, depth + .4*r,.46*r],
			[stone, GOLD, stone], 8, at, Vector3.UP)

	func band(z:float, r:float, w:float, metal:=GOLD) -> void:
		turn([z-.5*w,.79*r, z-.29*w,r, z+.29*w,r, z+.5*w,.79*r], [BRONZE, metal, LIGHT_GOLD])

	# 马尾向后垂开，六束各有不同长度，近根处被同一束箍压紧。
	func tassel(z:float, span:float, reach:float) -> void:
		for i in 6:
			var bend := Basis(Vector3.BACK, TAU*i/6.)
			var tip := span * (.81 + .095 * ((i * 5) % 3))
			var radius := reach * (1. if i % 2 else .78)
			carve([
				Vector4(radius, radius, -tip, 0.),
				Vector4(.58*radius, 1.13*radius, -.68*tip, .19*reach),
				Vector4(.24*reach, .77*reach, -.23*tip, .26*reach),
				Vector4(.08*reach, .38*reach, .0, .14*reach),
			], DIAMOND, [VERMILION, WINE, WINE, VERMILION], bend, Vector3(0,0,z))

# 青锋剑。两道脊把暗槽夹在中间，护手两翼略向剑尖翻起。
static func _jian(f:Forge) -> void:
	f.turn([-.5,.021, -.492,.039, -.478,.042, -.468,.028, -.451,.022],
		[LIGHT_GOLD, BRONZE, GOLD, PATINA], 10)
	f.grip(-.456, -.275, .023, 7, PATINA, BLACK)
	f.band(-.453, .026, .018)
	f.band(-.277, .026, .019)
	for i in 2:
		var wing := Basis(Vector3.BACK, PI*i) * Basis(Vector3.UP, PI*.5)
		f.carve([
			Vector4(-.024,.025,.0,.021), Vector4(-.018,.014,.048,.017),
			Vector4(-.027,.006,.084,.013), Vector4(-.045,-.017,.104,.009),
			Vector4(-.047,-.042,.108,.006),
		], OCTAGON, BRASS, wing, Vector3(0,0,-.251))
	f.turn([-.26,.032, -.229,.047, -.208,.038, -.2,.037],
		[BRONZE, GOLD, LIGHT_GOLD], 8, Vector3.ZERO, Vector3.BACK, Vector2(1.,.45))
	f.stud(Vector3(0,0,-.249), .022, .019)
	f.carve([
		Vector4(-.036,.036,-.213,.013), Vector4(-.034,.034,-.116,.012),
		Vector4(-.029,.029,.311,.009), Vector4(-.022,.022,.428,.007),
		Vector4(0.,0.,.5,0.),
	], FULLER, SWORD)

# 雁翎长刀。铜环首、覆钵护手，厚背在前段起翘，刃缘留白。
static func _dao(f:Forge) -> void:
	f.loop(Vector3(0,0,-.458), .038, .033, .009, GOLD, 12)
	f.turn([-.432,.016, -.418,.029, -.402,.026, -.397,.019], [BRONZE, GOLD, LIGHT_GOLD])
	f.grip(-.404, -.224, .022, 6, LACQUER, HIDE)
	f.turn([-.241,.022, -.233,.031, -.22,.073, -.211,.079, -.202,.071, -.197,.034, -.17,.036],
		[GOLD, IRON, BRONZE, LIGHT_GOLD, BLUE, GOLD], 12, Vector3.ZERO, Vector3.BACK, Vector2(1.,.81))
	f.carve([
		Vector4(-.034,.031,-.182,.014), Vector4(-.035,.036,.032,.013),
		Vector4(-.036,.044,.212,.012), Vector4(-.039,.043,.31,.011),
		Vector4(-.049,.031,.38,.01), Vector4(-.058,.005,.437,.008),
		Vector4(-.069,-.029,.474,.005), Vector4(-.079,-.079,.5,0.),
	], SINGLE, SABRE)
	for z:float in [-.142,-.112]:
		f.stud(Vector3(-.021,0,z), .013, .006, GOLD)

# 短匕。刃腹饱满，夹钢尖与短护指，尾锤以八棱切面收底。
static func _dagger(f:Forge) -> void:
	f.turn([-.5,.0, -.467,.047, -.439,.058, -.416,.041, -.404,.029],
		[STEEL, BLUE, GOLD, BRONZE], 8, Vector3.ZERO, Vector3.BACK, Vector2(1.,.84), PI/8., true)
	f.grip(-.417, -.149, .036, 5, WINE, HIDE)
	f.band(-.396, .039, .026)
	f.turn([-.164,.034, -.14,.052, -.12,.105, -.103,.116, -.087,.068, -.065,.057],
		[GOLD, BLUE, LIGHT_GOLD, IRON, BRONZE], 8, Vector3.ZERO, Vector3.BACK, Vector2(1.,.49), 0., true)
	f.stud(Vector3(0,0,-.11), .051, .031, VERMILION)
	f.carve([
		Vector4(-.05,.05,-.084,.021), Vector4(-.048,.048,-.012,.02),
		Vector4(-.069,.069,.094,.022), Vector4(-.072,.072,.173,.022),
		Vector4(-.053,.053,.292,.016), Vector4(0.,0.,.5,0.),
	], RIDGE, [EDGE,SILVER,BLUE,IRON,STEEL,EDGE,EDGE,STEEL,BLUE,IRON,SILVER,EDGE])

# 枪、戟、偃月刀和钢叉的长柄，尾铁、木质和缠握区共用尺度。
static func _pole(f:Forge, top:float, wood:int, cord:int) -> void:
	f.turn([-.5,.0, -.466,.018, -.447,.019, -.441,.016, -.434,.016, top,.013],
		[STEEL, IRON, GOLD, BRONZE, wood])
	f.grip(-.338, -.211, .018, 4, cord, HIDE)
	f.band(top-.006, .02, .016)

static func _spear(f:Forge) -> void:
	_pole(f, .257, OAK, LACQUER)
	f.tassel(.274, .122, .049)
	f.turn([.247,.014, .259,.025, .27,.027, .28,.022, .304,.016, .319,.018],
		[WINE, GOLD, LIGHT_GOLD, IRON, STEEL])
	f.carve([
		Vector4(-.012,.012,.304,.012), Vector4(-.03,.03,.33,.012),
		Vector4(-.034,.034,.352,.011), Vector4(-.022,.022,.414,.009),
		Vector4(0.,0.,.5,0.),
	], RIDGE, POINT)

# 方天戟。每片月牙用上下两根横枝接入戟身，保留叉口内的透空。
static func _halberd(f:Forge) -> void:
	_pole(f, .188, LACQUER, PATINA)
	f.turn([.175,.015, .197,.025, .212,.024, .227,.017, .345,.015, .359,.021, .371,.014],
		[IRON, GOLD, BRONZE, BLUE, GOLD, LIGHT_GOLD])
	for i in 2:
		var side := Basis(Vector3.BACK, PI*i)
		f.carve([
			Vector4(.041,.041,.158,0.), Vector4(.057,.073,.198,.009),
			Vector4(.067,.1,.257,.012), Vector4(.069,.104,.292,.012),
			Vector4(.066,.095,.329,.011), Vector4(.054,.075,.363,.009),
			Vector4(.033,.033,.404,0.),
		], SINGLE, SABRE, side)
		for j in 2:
			var root := Vector3(0,0,.227+.094*j)
			var crossbar := side * Basis(Vector3.UP, PI*.5)
			f.carve([
				Vector4(-.019,.019,.008,.015), Vector4(-.01,.01,.043,.01),
				Vector4(-.014,.014,.077,.01),
			], OCTAGON, BRASS, crossbar, root)
	f.carve([
		Vector4(-.012,.012,.36,.011), Vector4(-.028,.028,.383,.01),
		Vector4(-.019,.019,.426,.009), Vector4(0.,0.,.5,0.),
	], RIDGE, POINT)
	f.stud(Vector3(0,0,.228), .015, .013)
	f.stud(Vector3(0,0,.321), .014, .011)

# 偃月刀。刀背肩部带倒刺，吞口两侧嵌玉，刀腹加深。
static func _glaive(f:Forge) -> void:
	_pole(f, .157, PATINA, LACQUER)
	f.tassel(.176, .091, .045)
	f.turn([.143,.015, .159,.026, .171,.025, .184,.035, .201,.038, .214,.027],
		[BRONZE, GOLD, PATINA, GOLD, BRONZE], 8, Vector3.ZERO, Vector3.BACK, Vector2(1.,.76), 0., true)
	f.stud(Vector3(0,0,.193), .026, .016)
	f.carve([
		Vector4(-.023,.022,.2,.013), Vector4(-.031,.034,.243,.014),
		Vector4(-.022,.061,.268,.014), Vector4(-.04,.074,.29,.014),
		Vector4(-.041,.08,.343,.013), Vector4(-.046,.067,.395,.012),
		Vector4(-.054,.04,.438,.01), Vector4(-.064,-.003,.471,.007),
		Vector4(-.082,-.082,.5,0.),
	], SINGLE, [EDGE,SILVER,LIGHT_GOLD,PATINA,GOLD,STEEL,IRON,STEEL,GOLD,PATINA,LIGHT_GOLD,STEEL,EDGE])
	f.carve([
		Vector4(-.064,-.064,.235,0.), Vector4(-.059,-.04,.266,.007),
		Vector4(-.051,-.027,.292,.009), Vector4(-.039,-.035,.311,.005),
	], DIAMOND, [STEEL,EDGE,STEEL,BLUE])
	f.stud(Vector3(-.011,0,.299), .014, .007, LIGHT_GOLD)

# 板斧。偏曲木柄穿过斧眼，刃底下垂，斧背是配重的八角铁墩。
static func _axe(f:Forge) -> void:
	f.turn([-.5,.023, -.491,.04, -.47,.043, -.458,.032], [GOLD, BLUE, BRONZE])
	f.grip(-.47, -.257, .035, 6, HIDE, HEART)
	f.carve([
		Vector4(-.032,.032,-.27,.027), Vector4(-.02,.045,-.114,.028),
		Vector4(-.022,.044,.042,.029), Vector4(-.038,.039,.224,.032),
		Vector4(-.041,.046,.441,.036),
	], OCTAGON, [OAK,GRAIN,OAK,HEART,OAK,HEART,GRAIN,OAK])
	f.band(.185, .054, .038)
	f.turn([.201,.042, .236,.061, .394,.065, .425,.055, .434,.048],
		[BRONZE, IRON, STEEL, GOLD], 10)
	f.turn([-.141,.046, -.129,.058, -.102,.057, -.071,.046, -.024,.059],
		[SILVER, BLUE, GOLD, IRON], 8, Vector3(0,0,.32), Vector3.RIGHT, Vector2(1.,1.25), PI/8., true)
	f.carve([
		Vector4(.192,.192,.068,0.), Vector4(.165,.226,.124,.015),
		Vector4(.122,.261,.209,.023), Vector4(.026,.277,.257,.035),
		Vector4(.015,.283,.342,.046), Vector4(.028,.273,.401,.037),
		Vector4(.134,.253,.445,.021), Vector4(.223,.223,.5,0.),
	], SINGLE, [EDGE,STEEL,BLUE,IRON,BLUE,GOLD,IRON,GOLD,BLUE,IRON,BLUE,STEEL,EDGE])
	f.stud(Vector3(0,0,.32), .061, .042, BRONZE)
	f.stud(Vector3(.112,0,.33), .042, .021, GOLD)

# 横锤两端镦宽，有倒角的打击面、束腰铜箍和贯穿锤心的楔帽。
static func _hammer(f:Forge) -> void:
	f.turn([-.5,.036, -.487,.053, -.46,.057, -.446,.039, -.171,.037,
			.106,.042, .179,.064, .22,.067, .477,.049, .493,.047, .5,.033],
		[BRONZE, GOLD, IRON, HEART, OAK, BLUE, GOLD, IRON, BRONZE, LIGHT_GOLD])
	f.grip(-.451, -.167, .046, 6, LACQUER, HIDE)
	f.band(-.163, .048, .032)
	var at := Vector3(0,0,.335)
	f.turn([-.252,.119, -.231,.143, -.177,.143, -.157,.13, -.144,.113, -.117,.113,
			-.095,.147, .095,.147, .117,.113, .144,.113, .157,.13, .177,.143, .231,.143, .252,.119],
		[SILVER, BLUE, STEEL, GOLD, BLACK, BRONZE, IRON, BRONZE, BLACK, GOLD, STEEL, BLUE, SILVER],
		8, at, Vector3.RIGHT, Vector2(1.,1.), PI/8., true)
	f.turn([-.142,.068, -.119,.085, -.105,.092, .105,.092, .119,.085, .142,.068],
		[LIGHT_GOLD, GOLD, BRONZE, GOLD, LIGHT_GOLD], 4, at, Vector3.UP, Vector2.ONE, 0., true)
	f.stud(at, .143, .045, PATINA)

# 狼牙棒。锥齿交错排在鼓腹上，根部铜套的方向与每颗齿一致。
static func _mace(f:Forge) -> void:
	f.turn([-.5,.016, -.488,.036, -.465,.041, -.45,.027, .032,.032, .054,.051,
			.079,.056, .104,.086, .143,.094, .369,.094, .408,.083, .429,.071, .445,.039, .5,0.],
		[GOLD, IRON, BRONZE, OAK, BRONZE, GOLD, IRON, BLUE, IRON, BLUE, GOLD, BRONZE, STEEL], 10)
	f.grip(-.449, -.233, .031, 5, HIDE, HEART)
	f.band(-.233, .035, .026)
	for row in 4:
		var z := .137 + .078*row
		for j in 6:
			var a := (2*j + row) * PI/6.
			var spoke := Vector3(cos(a), sin(a), 0.)
			f.turn([.082,.023, .102,.024, .159,0.], [BRONZE, SILVER],
				5, Vector3(0,0,z), spoke, Vector2.ONE, 0., true)

# 浑铁禅杖。正端厚铲，两边削薄。尾端是开口朝后的月牙，铜环穿过铲颈。
static func _staff(f:Forge) -> void:
	f.turn([-.392,.014, -.372,.028, -.355,.028, -.34,.017, .244,.017, .256,.029,
			.272,.032, .3,.024, .328,.041, .345,.042],
		[STEEL, BRONZE, GOLD, IRON, GOLD, BRONZE, BLUE, GOLD, PATINA], 10)
	f.grip(-.127, .056, .021, 5, LACQUER, HIDE)
	f.carve([
		Vector4(-.022,.022,.312,.017), Vector4(-.046,.046,.344,.018),
		Vector4(-.084,.084,.367,.016), Vector4(-.089,.089,.386,.014),
		Vector4(-.084,.084,.463,.009), Vector4(-.063,.063,.49,.005),
		Vector4(-.03,.03,.5,.002),
	], FULLER, [EDGE,STEEL,BLUE,IRON,BLUE,STEEL,EDGE,EDGE,STEEL,BLUE,IRON,BLUE,STEEL,EDGE])
	f.stud(Vector3(0,0,.352), .017, .014, GOLD)
	f.carve([
		Vector4(.5,.5,-.116,0.), Vector4(.437,.476,-.105,.006),
		Vector4(.396,.436,-.072,.01), Vector4(.373,.415,-.039,.012),
		Vector4(.367,.411,0.,.015), Vector4(.373,.415,.039,.012),
		Vector4(.396,.436,.072,.01), Vector4(.437,.476,.105,.006), Vector4(.5,.5,.116,0.),
	], SINGLE, SABRE, Basis(Vector3.UP, PI*.5))
	for s:float in [-1.,1.]:
		f.loop(Vector3(.041*s,0,.272), .022, .032, .005, GOLD, 10, 5, false, Basis(Vector3.RIGHT, .41*s))

# 熟木长棍两端反向车出金箍，中央防滑缠线与握杆齐宽。
static func _club(f:Forge) -> void:
	f.turn([-.5,.015, -.494,.022, -.479,.022, -.474,.019, -.439,.019, -.434,.022,
			-.421,.022, -.416,.016, -.36,.016, .36,.016, .416,.016, .421,.022,
			.434,.022, .439,.019, .474,.019, .479,.022, .494,.022, .5,.015],
		[LIGHT_GOLD, GOLD, BRONZE, PATINA, BRONZE, GOLD, LIGHT_GOLD, LACQUER,
			OAK, LACQUER, LIGHT_GOLD, GOLD, BRONZE, PATINA, BRONZE, GOLD, LIGHT_GOLD])
	f.grip(-.11, .11, .018, 6, HIDE, HEART)

# 钢鞭。九节渐细铁脊，节首有深浅相间的台阶，末节锻出短尖。
static func _whip(f:Forge) -> void:
	f.turn([-.5,.012, -.485,.034, -.458,.039, -.44,.021, -.266,.021,
			-.247,.046, -.237,.063, -.225,.063, -.211,.032],
		[LIGHT_GOLD, BLUE, GOLD, HEART, IRON, BRONZE, GOLD, LIGHT_GOLD])
	f.grip(-.443, -.265, .025, 5, LACQUER, WINE)
	var path := [-.214,.028]
	var paints := []
	for j in 9:
		var z := -.214 + j * .074
		var r := .041 - .0021 * j
		path.append_array([z+.009,r, z+.018,.96*r, z+.074,.62*r])
		paints.append_array([SILVER, GOLD if j % 3 == 0 else BLUE, STEEL if j % 2 else IRON])
	path.append_array([.5,.0])
	paints.append(SILVER)
	f.turn(path, paints, 6, Vector3.ZERO, Vector3.BACK, Vector2.ONE, PI/6., true)

# 钩镰枪。枪锋仍在前方，向右伸出的镰刃朝柄根弯回，尾端留有穿索眼。
static func _hook(f:Forge) -> void:
	f.loop(Vector3(0,0,-.461), .026, .031, .008, STEEL, 12)
	f.turn([-.438,.011, -.421,.021, -.406,.021, -.395,.016, .221,.017,
			.237,.025, .255,.024, .332,.026, .345,.021, .362,.016],
		[BLUE, GOLD, IRON, OAK, BRONZE, GOLD, BLUE, LIGHT_GOLD, IRON])
	f.grip(-.336, -.212, .019, 4, HIDE, HEART)
	f.carve([
		Vector4(-.013,.013,.346,.013), Vector4(-.033,.033,.369,.011),
		Vector4(-.021,.021,.426,.008), Vector4(0.,0.,.5,0.),
	], RIDGE, POINT)
	f.carve([
		Vector4(-.324,-.271,.005,.018), Vector4(-.329,-.281,.046,.016),
		Vector4(-.318,-.271,.083,.014), Vector4(-.297,-.244,.109,.012),
		Vector4(-.261,-.209,.124,.009), Vector4(-.174,-.174,.132,0.),
	], SINGLE, SABRE, Basis(Vector3.UP, PI*.5))
	f.stud(Vector3(0,0,.294), .026, .018, GOLD)

# 长弓箭。分开的箭筈夹弦，三羽间隔 120 度，铜套下压住箭杆。
static func _arrow(f:Forge) -> void:
	f.turn([-.477,.012, -.452,.013, -.442,.01, -.223,.01, -.208,.012,
			-.198,.01, .304,.009, .32,.014, .344,.014, .357,.012],
		[IVORY, WINE, GRAIN, VERMILION, WINE, OAK, BRONZE, GOLD, BLUE], 6)
	for i in 2:
		f.carve([Vector4(.004,.011,-.5,.005), Vector4(.002,.013,-.473,.007)],
			DIAMOND, [IVORY], Basis(Vector3.BACK, PI*i))
	for i in 3:
		f.carve([
			Vector4(.011,.011,-.447,0.), Vector4(.007,.038,-.427,.003),
			Vector4(.007,.04,-.399,.003), Vector4(.007,.031,-.306,.003),
			Vector4(.009,.009,-.214,0.),
		], DIAMOND, [IVORY,QUILL,QUILL,IVORY], Basis(Vector3.BACK, TAU*i/3.))
	f.carve([
		Vector4(-.012,.012,.343,.011), Vector4(-.046,.046,.365,.013),
		Vector4(-.033,.033,.396,.011), Vector4(0.,0.,.5,0.),
	], RIDGE, POINT)

# 燕尾镖。短柄、穿绳眼，两侧薄翼往后掠，重心在厚钢镖头。
static func _dart(f:Forge) -> void:
	f.loop(Vector3(0,0,-.42), .068, .062, .018, GOLD, 12, 5)
	f.turn([-.373,.023, -.34,.043, -.309,.039, -.163,.035, -.139,.054, -.105,.048],
		[BRONZE, GOLD, WINE, BRONZE, LIGHT_GOLD])
	f.grip(-.319, -.164, .043, 3, VERMILION, WINE)
	for i in 2:
		f.carve([
			Vector4(.209,.209,-.237,0.), Vector4(.127,.184,-.123,.012),
			Vector4(.022,.147,-.061,.019), Vector4(.033,.116,-.004,.015),
			Vector4(.062,.062,.089,0.),
		], DIAMOND, [SILVER,BLUE,STEEL,EDGE], Basis(Vector3.BACK, PI*i))
	f.carve([
		Vector4(-.038,.038,-.125,.029), Vector4(-.097,.097,-.04,.035),
		Vector4(-.083,.083,.103,.031), Vector4(0.,0.,.5,0.),
	], FULLER, SWORD)
	f.stud(Vector3(0,0,-.022), .034, .024, JADE)

# 弩矢。平尾双羽、粗杆，窄四棱透甲头带两道束铁。
static func _bolt(f:Forge) -> void:
	f.turn([-.5,.016, -.492,.02, -.447,.02, -.436,.017, -.261,.017, -.249,.019,
			-.236,.017, .231,.016, .248,.026, .268,.027, .279,.022, .302,.026, .319,.024],
		[SILVER, BLUE, BRONZE, HEART, WINE, GOLD, OAK, IRON, GOLD, BLUE, IRON, SILVER], 6)
	for i in 2:
		f.carve([
			Vector4(.013,.053,-.435,.004), Vector4(.013,.049,-.375,.004),
			Vector4(.014,.034,-.289,.003), Vector4(.016,.016,-.252,0.),
		], DIAMOND, [CORD,QUILL,IVORY,QUILL], Basis(Vector3.BACK, PI*i))
	f.carve([
		Vector4(-.027,.027,.307,.026), Vector4(-.043,.043,.34,.042),
		Vector4(-.034,.034,.394,.033), Vector4(.0,.0,.5,.0),
	], DIAMOND, [SILVER,BLUE,SILVER,STEEL])

# 圆盾。弧形木胎、立体包边与中心鼓钉，背面弯入以容纳握柄。
static func _shield(f:Forge) -> void:
	f.turn([-.051,.0, -.072,.286, -.12,.456, -.128,.483, -.112,.5, -.067,.5,
			-.057,.477, -.063,.45, -.055,.428, .0,.282, .05,.145, .063,.137,
			.085,.134, .099,.098, .13,.082, .149,.05, .15,.0],
		[HEART, OAK, BRONZE, GOLD, IRON, GOLD, BRONZE, LIGHT_GOLD, LACQUER,
			WINE, LIGHT_GOLD, BRONZE, GOLD, BLUE, STEEL, GOLD], 24, Vector3.ZERO, Vector3.UP)
	# 菱形铜叶顺盾面坡度压入木胎，边缘十二颗铆钉。
	for i in 12:
		var frame := Basis(Vector3.UP, i*TAU/12.)
		var slope := Basis(Vector3.RIGHT, Vector3.UP, Vector3(0,-.365,1.))
		var reach := .404 if i % 2 == 0 else .313
		f.carve([
			Vector4(-.019,.019,.134,.011), Vector4(-.044,.044,.208,.018),
			Vector4(-.014,.014,reach-.04,.009), Vector4(.0,.0,reach,.0),
		], DIAMOND, [GOLD,BRONZE,BRONZE,GOLD] if i % 2 == 0 else [STEEL,BLUE,STEEL,IRON],
			frame * slope, Vector3(0,.1,0))
		var rim := frame * Vector3(.0,-.067,.451)
		f.turn([.0,.018, .018,.019, .031,.009], [IRON,SILVER], 6, rim, Vector3.UP)
	for s:float in [-1.,1.]:
		f.turn([-.144,.023, -.079,.03, -.057,.05], [BRONZE, GOLD],
			8, Vector3(0,0,.137*s), Vector3.UP)
	f.turn([-.161,.022, -.134,.026, .134,.026, .161,.022], [GOLD,HIDE,GOLD], 8, Vector3(0,-.138,0))

# 链环保留两侧平直段，只在一侧有锻焊的接缝。
static func _link(f:Forge) -> void:
	# 熏黑的熟铁与包住焊口的两道铜线。余下的长边保持素面，远处不会整链泛白。
	f.loop(Vector3.ZERO, .199, .431, .069, IRON, 16, 8, true)
	f.turn([-.099,.062, -.078,.074, -.065,.078, -.04,.078, .038,.078,
			.057,.078, .07,.074, .091,.062],
		[BLUE, BRONZE, GOLD, BLACK, GOLD, BRONZE, BLUE], 8, Vector3(-.199,0,0))

static func _needle(f:Forge) -> void:
	f.turn([-.5,.0, -.482,.024, -.452,.028, -.429,.016, -.403,.016, -.395,.02,
			-.373,.02, -.361,.012, .193,.01, .366,.007, .5,.0],
		[GOLD, JADE, GOLD, WINE, BRONZE, GOLD, SILVER, STEEL, SILVER, EDGE], 6)
	for i in 2:
		f.carve([
			Vector4(.009,.009,-.453,.0), Vector4(.006,.038,-.426,.004),
			Vector4(.006,.046,-.413,.004), Vector4(.018,.018,-.386,.0),
		], DIAMOND, [VERMILION,WINE], Basis(Vector3.BACK, PI*i))

# 三股钢叉。中股长，旁股向外分肩，在根部各自带一个倒钩。
static func _fork(f:Forge) -> void:
	_pole(f, .207, OAK, HIDE)
	f.turn([.196,.015, .213,.025, .247,.027, .262,.021, .276,.019],
		[BRONZE, BLUE, STEEL, GOLD])
	f.carve([
		Vector4(-.016,.016,.259,.015), Vector4(-.019,.019,.328,.013),
		Vector4(-.023,.023,.378,.013), Vector4(0.,0.,.5,0.),
	], RIDGE, POINT)
	for i in 2:
		var side := Basis(Vector3.BACK, i*PI)
		f.carve([
			Vector4(.008,.021,.225,.012), Vector4(.012,.053,.249,.014),
			Vector4(.051,.078,.286,.014), Vector4(.068,.088,.321,.011),
			Vector4(.071,.094,.374,.012), Vector4(.075,.075,.457,.0),
		], DIAMOND, [SILVER,BLUE,STEEL,EDGE], side)
		f.carve([
			Vector4(.043,.043,.314,.0), Vector4(.057,.077,.344,.008),
			Vector4(.075,.081,.367,.006),
		], DIAMOND, [BLUE,EDGE,STEEL,SILVER], side)
	f.stud(Vector3(0,0,.239), .026, .015, PATINA)

# 凌振火炮。剖线从尾钮延至炮口，折回真实内膛，最深处封底。
static func _cannon(f:Forge) -> void:
	f.turn([-.5,.034, -.484,.054, -.451,.054, -.432,.04, -.417,.105,
			-.384,.127, -.371,.13, -.347,.13, -.335,.12, -.144,.111,
			-.133,.121, -.111,.121, -.099,.108, .058,.097, .065,.107,
			.084,.107, .093,.094, .382,.074, .406,.074, .428,.089,
			.482,.092, .5,.09, .5,.065, .488,.061, -.269,.061, -.288,.0],
		[GOLD, BRONZE, LIGHT_GOLD, IRON, BLUE, BRONZE, GOLD, BRONZE, IRON,
			BRONZE, GOLD, BRONZE, BLUE, BRONZE, GOLD, BRONZE, IRON, PATINA, BRONZE,
			GOLD, LIGHT_GOLD, STEEL, BLUE, BLACK, BLACK], 16)
	# 两侧炮耳只嵌入外壁，避免横轴穿入内膛。火门位于膛底上方。
	for s:float in [-1.,1.]:
		f.turn([.077,.055, .103,.055, .113,.036, .144,.036, .153,.041, .173,.041, .18,.033],
			[IRON, BLUE, IRON, GOLD, BRONZE, SILVER], 10, Vector3(0,0,-.033), Vector3.RIGHT*s)
	f.turn([.102,.025, .126,.026, .135,.022, .135,.009, .106,.009, .102,.0],
		[BRONZE, GOLD, LIGHT_GOLD, BLACK, BLACK], 8, Vector3(0,0,-.252), Vector3.UP)
	for i in 8:
		var frame := Basis(Vector3.BACK, TAU*i/8.)
		f.carve([
			Vector4(.087,.098,.087,.009), Vector4(.083,.098,.129,.018),
			Vector4(.079,.094,.152,.011), Vector4(.079,.079,.277,0.),
		], DIAMOND, [GOLD,BRONZE,BRONZE,LIGHT_GOLD], frame)
