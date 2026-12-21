extends RefCounted
## 驻守战北岸林间小径。只绘制地表，行军、寻路和地图格均沿用原值。
const Garden=preload("res://chronicle/terrain/rock_garden79.gd")
const Causeways=preload("res://chronicle/terrain/defense_causeways.gd")
const ORIGIN:=Vector2(6.,10.)
const SIZE:=Vector2i(320,128)
const SCALE:=10.
const REACH:=1.25


static func _stencil()->Image:
	# Garden.path_distance 为到所有折线段的最短距离。逐段只写 1.25 m
	# 邻域，取最大覆盖度，避免在整张地形或每个片元上逐段找路。
	var bytes:=PackedByteArray()
	bytes.resize(SIZE.x*SIZE.y)
	bytes.fill(0)
	var radius:=Vector2.ONE*REACH
	for i in range(1,Garden.TRAIL.size()):
		var a:Vector2=Garden.TRAIL[i-1]
		var b:Vector2=Garden.TRAIL[i]
		var lo:=Vector2i(((a.min(b)-radius-ORIGIN)*SCALE).floor()).max(Vector2i.ZERO)
		var hi:=Vector2i(((a.max(b)+radius-ORIGIN)*SCALE).ceil()).min(SIZE)
		for y in range(lo.y,hi.y):
			for x in range(lo.x,hi.x):
				var spot:=ORIGIN+Vector2(x+.5,y+.5)/SCALE
				var nearest:=Geometry2D.get_closest_point_to_segment(spot,a,b)
				var dist:=spot.distance_to(nearest)
				if dist>=REACH:continue
				# 在两端逐渐收回草甸，边缘和踩踏纹理由土壤着色器细分。
				var fade:=smoothstep(7.32,8.94,spot.x)*(1.-smoothstep(35.12,36.81,spot.x))
				var k:=y*SIZE.x+x
				bytes[k]=maxi(bytes[k],roundi(255.*(1.-dist/REACH)*fade))
	var image:=Image.create_from_data(SIZE.x,SIZE.y,false,Image.FORMAT_R8,bytes)
	image.generate_mipmaps()
	return image


static func bind(field)->void:
	if not field.defense or field.level!="skirmish" or not Causeways.applies(field):return
	var bounds:=Vector4(ORIGIN.x,ORIGIN.y,SCALE/SIZE.x,SCALE/SIZE.y)
	field.material.set_shader_parameter("trail_distance79",ImageTexture.create_from_image(_stencil()))
	field.material.set_shader_parameter("trail_rect79",bounds)
