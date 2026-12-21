extends RefCounted
## 八种流动质地与麻绳共用一个实例批次。带体沿本地 +Z，点团用相同的包围盒裁出球体。
## 每帧只接收当前仍可见的笔触。暂停、回放和重载均不需要留存粒子时钟。
const Craft=preload("res://chronicle/effects/craft.gd")
const SHADE=preload("res://chronicle/effects/arts/silks.gdshader")
# Simultaneous volleys keep the first wave alive while the next is winding up.
const LIMIT:=2048
var shelter := .0
const PUFF_OFFSET:=8
const HEMP:=16.
var _pool:Craft.Pool
var _box:BoxMesh
var _grain:ImageTexture
var _tails:Array[Tip]=[]
var _bend_pad:=.0

class Tip:
	var slot:=-1
	var end:=Vector3.ZERO
	var axis:=Vector3.ZERO
	var data:=Color(.0,.0,.0,.0)
	var reach:=.0
	var frame:=Basis.IDENTITY
	var center:=Vector3.ZERO
	var width:=.0
	var left_width:=.0
	var side:=Vector3.ZERO

static func _weave()->ImageTexture:
	# 格点本身决定四通道取值，场景内所有笔触共享同一张可平铺的纹理。
	var data:=PackedByteArray()
	data.resize(64*64*4)
	for i in 64*64:
		var k:int=i+12653
		k=((k^(k>>16))*0x45d9f3b)&0xffffffff
		k=((k^(k>>16))*0x45d9f3b)&0xffffffff
		data.encode_u32(i*4,k^(k>>16))
	var plane:=Image.create_from_data(64,64,false,Image.FORMAT_RGBA8,data)
	plane.generate_mipmaps()
	return ImageTexture.create_from_image(plane)

func _batch(parent:Node,limit:int)->Craft.Pool:
	var batch:=Craft.Pool.new(parent,_box,SHADE,limit)
	batch.group.name="Silks"
	var paint:=batch.group.material_override as ShaderMaterial
	paint.set_shader_parameter("grain",_grain)
	return batch

func setup(root:Node3D)->void:
	_box=BoxMesh.new()
	_box.size=Vector3.ONE
	_box.subdivide_depth=4
	_grain=_weave()
	_pool=_batch(root,LIMIT)
	preload("res://chronicle/effects/board_ground.gd").bind_surface(_pool.group.material_override, root.stage)
	_tails.clear()
	for _index in PUFF_OFFSET:_tails.append(Tip.new())

func warmup(room:SubViewport,focus:Vector3)->void:
	var table:=_batch(room,PUFF_OFFSET*2)
	for i in PUFF_OFFSET:
		var center:=focus+Vector3.RIGHT*((i-3.5)*.41)
		table.put(center,Basis.from_scale(Vector3(.19,.19,.82)),Color.WHITE,float(i),.33)
		table.put(center+Vector3.UP*.4,Basis.from_scale(Vector3.ONE*.35),Color.WHITE,float(i+PUFF_OFFSET),.58)
	table.commit()

func ribbon(a:Vector3,b:Vector3,width:float,c:Color,alpha:=1.,mode:=0,phase:=.0)->void:
	var opacity:=clampf(c.a*alpha,.0,1.)
	if width<.002 or opacity<.003:return
	var delta:=b-a
	var span:=delta.length()
	if span<.003:return
	if _pool.count>=_pool.maximum:
		_pool.overflow+=1
		return
	var axis:=delta/span
	var side:=axis.cross(Vector3.RIGHT if absf(axis.y)>.96 else Vector3.UP).normalized()
	var frame:=Basis(side*width,axis.cross(side)*width,delta)
	# 仅在本次提交中识别首尾相接的折线。沿程纹理越过接点，保留首尾两端的收笔。
	var kind:=clampi(mode,0,7)
	var tail:Tip=_tails[kind]
	var offset:=.0
	var joint:=width
	if tail.slot>=0 and tail.end.distance_squared_to(a)<.000004 and axis.dot(tail.axis)>-.16:
		tail.data.a=1.
		_pool.mesh.set_instance_custom_data(tail.slot,tail.data)
		# 雷折与冰棱保留锐角。水、烟和斩痕用同一交点切线和宽度；
		# 把两端偏角写入实例基向量的剪切量，shader 直接还原，不需新绘制批次。
		if kind<5 or kind==6:
			var tangent:=(tail.axis+axis).normalized()
			joint=(width+tail.width)*.5
			var top:=tail.axis.cross(tail.side)
			var now:=axis.cross(side)
			tail.frame.y=(top+(tail.axis*tangent.dot(top)+tail.side*tangent.dot(tail.side))*.44)*joint
			frame.x=(side+(axis*tangent.dot(side)+now*tangent.dot(now))*.44)*joint
			_pool.mesh.set_instance_transform(tail.slot,Transform3D(tail.frame,tail.center))
			var prior:=tail.frame.z.length()
			# 合缝要求两轴点积大于 -.16，平分切线与原轴的差长小于 .84。
			# Hermite 最大系数为 1/4，另计转向后的截面半径 hypot(.5,.36)。
			var broad:=maxf(tail.left_width,maxf(width,tail.width))
			_bend_pad=maxf(_bend_pad,.22*maxf(prior,span)+.63*broad)
			offset=tail.data.b+minf(2.*prior/(tail.left_width+joint),48.)
		else:
			offset=tail.reach
	tail.frame=frame
	tail.center=a+delta*.5
	tail.left_width=joint
	tail.side=side
	tail.width=width
	tail.slot=_pool.count
	tail.end=b
	tail.axis=axis
	tail.data=Color(float(kind)+shelter,phase,offset,.0)
	tail.reach=offset+minf(span/width,48.)
	_pool.put(a+delta*.5,frame,Color(c,opacity),float(kind)+shelter,phase)
	if offset>.0:_pool.mesh.set_instance_custom_data(tail.slot,tail.data)

# 同一张渔网有多个交叉绳结，每段各自收口，不能借另一股绳的切线。
func cord(a:Vector3,b:Vector3,width:float,c:Color,alpha:float,phase:float)->void:
	var delta:=b-a
	if delta.length_squared()<.00004:return
	var axis:=delta.normalized()
	var side:=axis.cross(Vector3.RIGHT if absf(axis.y)>.96 else Vector3.UP).normalized()
	_pool.put(a+delta*.5,Basis(side*width,axis.cross(side)*width,delta),
			Color(c,clampf(alpha*c.a,.0,1.)),HEMP+shelter,phase)

func puff(p:Vector3,size:float,c:Color,alpha:=1.,mode:=1,phase:=.0)->void:
	var opacity:=clampf(c.a*alpha,.0,1.)
	if size<.003 or opacity<.003:return
	_pool.put(p,Basis.from_scale(Vector3.ONE*size),Color(c,opacity),float(PUFF_OFFSET+clampi(mode,0,7))+shelter,phase)

func commit()->void:
	# 只扩大本批的渲染边界。按四分之一米向上取整，避免微小摆动逐帧改边界。
	var pad:=ceilf(_bend_pad*4.)*.25
	if _pool.group.extra_cull_margin!=pad:_pool.group.extra_cull_margin=pad
	_bend_pad=.0
	_pool.commit()
	for tip in _tails:tip.slot=-1
