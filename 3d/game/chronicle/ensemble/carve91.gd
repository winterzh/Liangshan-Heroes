@tool
extends RefCounted
## 绑定坐标系的微雕工具。正式角色只在导入时执行，游戏运行时没有逐顶点循环。
## 以 mm 布置局部支撑的椭球笔触。嘴唇、下颌、胡须和额发服从同一映射。
## 每一笔同时计算雅可比矩阵，折痕两侧沿用原来的分裂法线和切线。
const Ledger=preload("res://chronicle/ensemble/sittings91.gd")
const TAGS:=["Complexion","Hair and whiskers","Warm skin"]
const OFFSET:=1420.
const BAND:=13.
const COUNT:=30

class Stroke:
	var center:Vector3
	var radius:Vector3
	var move:Vector3

var bands:Array=[]
var style:Array
var seen:=0
var moved:=0
var max_travel:=.0
var min_jacobian:=1.
var label:=""
var orbital_error:=.0
var error:=""
var used:={}
var face_count:=0

func _paint(center:Vector3,radius:Vector3,move:Vector3):
	var tool:=Stroke.new()
	tool.center=center
	tool.radius=Vector3.ONE/(radius*radius)
	tool.move=move
	var lo:=maxi(0,floori((center.y-radius.y-OFFSET)/BAND))
	var hi:=mini(COUNT-1,floori((center.y+radius.y-OFFSET)/BAND))
	for i in range(lo,hi+1):bands[i].append(tool)


func _prepare(id:String):
	label=Ledger.owner(id)
	style=Ledger.FACE[label]
	assert(style.size()==22)
	var eye:float=style[0]
	var nose:float=style[1]
	var lip:float=style[2]
	var age:float=style[19]
	var chin:float=style[4]
	var fat:float=style[6]
	for i in COUNT:bands.append([])
	# 下巴和口轮匝肌各自有厚度，略抬过长的下庭。后颈、衣领与发冠无位移。
	_paint(Vector3(0.,lip-42.,63.),Vector3(78.,53.,58.),
			Vector3(.18*style[10],chin,1.28+.23*style[3]))
	_paint(Vector3(0.,lip-19.,75.),Vector3(39.,22.,32.),Vector3(.08*style[17],.24*chin,.93))
	_paint(Vector3(0.,lip-9.,89.),Vector3(23.,7.,14.),Vector3(0.,.04*chin,-.718))
	_paint(Vector3(0.,lip+1.,91.),Vector3(31.,9.,19.),Vector3(0.,.14*chin,.67))
	# 鼻背一笔只走两眼之间。鼻尖与鼻翼的影响范围不延伸到下眼睑。
	var safe_y:=eye-10.8
	_paint(Vector3(0.,eye-4.,85.),Vector3(12.4,28.,26.),
			Vector3(style[10]*.34,-.29,.472*style[7]+.81))
	_paint(Vector3(.0,nose-.92,103.),Vector3(22.,minf(safe_y-nose+.92,18.),31.),
			Vector3(style[10],style[8],style[7]))
	_paint(Vector3(.0,eye+23.,82.),Vector3(30.,14.,36.),Vector3(.17*style[13],.35*style[11],.42*style[14]))
	for side:float in [-1.,1.]:
		var tilt:float=side*style[13]
		var smirk:float=side*style[17]
		_paint(Vector3(15.4*side,nose-9.,88.),Vector3(14.,13.,26.),
				Vector3(side*style[9],.48*style[8]+.21*tilt,.56*style[7]+.48))
		_paint(Vector3(6.2*side,lip+11.,88.),Vector3(6.7,8.9,14.),
				Vector3(.34*side,-.39,.53+.16*age))
		_paint(Vector3(27.*side,lip+.7,82.),Vector3(29.,18.,34.),
				Vector3(side*style[15],style[16]+smirk,-1.07+.39*smirk))
		# 咬肌与颧弓分开，颊下略收，不把整张脸统一挤成锥形。
		_paint(Vector3(58.*side,lip-9.,31.),Vector3(46.,41.,62.),
				Vector3(side*(style[3]+.36*smirk),chin*.71,1.53+.33*fat))
		_paint(Vector3(44.*side,lip-25.,51.),Vector3(32.,23.,33.),
				Vector3(.81*side,.77+.43*chin,.94))
		_paint(Vector3(49.*side,eye-33.,58.),Vector3(34.,22.,44.),
				Vector3(side*(style[5]+.26*tilt),.82+.37*tilt,1.38+.46*fat))
		_paint(Vector3(39.*side,lip+13.,63.),Vector3(31.,27.,41.),
				Vector3(side*(.66*fat+.49),.38+smirk*.39,fat))
		_paint(Vector3(30.*side,lip+8.,77.),Vector3(9.,18.,20.),
				Vector3(-side*(.52*age+.2),-.38,-.73*age))
		# 上眶缘只牵动眉峰，睑缘、眼球、睫毛仍共用原先的开合曲线。
		_paint(Vector3(19.*side,eye+20.,70.),Vector3(26.,11.1,32.),
				Vector3(-.42*side,style[11]+tilt*.84,style[14]))
		_paint(Vector3(43.*side,eye+24.,61.),Vector3(29.,14.4,38.),
				Vector3((.84+style[12]*.61)*side,style[12]+tilt,style[14]*.72))
		_paint(Vector3(58.*side,eye+18.,46.),Vector3(19.,8.8,34.),
				Vector3(.87*side,style[12]*.84,.39*style[14]))
		_paint(Vector3(26.*side,eye+42.,70.),Vector3(37.,32.,37.),
				Vector3(.62*side,.37,1.17+.31*fat))
		# 两鬓受光、颌须随口角偏斜。距嘴角远的须梢单独微调。
		_paint(Vector3(22.*side,lip-54.,85.),Vector3(29.,49.,44.),
				Vector3((1.26+1.36*style[20])*side,.71*chin+.73*smirk,1.36))
		_paint(Vector3(12.*side,lip-88.,108.),Vector3(27.,59.,49.),
				Vector3(.94*smirk+.7*side,.44*chin,1.13+smirk))


func _apply(xyz:PackedVector3Array,nor:PackedVector3Array,tan:PackedFloat32Array,
		tag:String)->int:
	var eye:float=style[0]
	var tally:=0
	var is_face:=tag=="Complexion"
	var is_hair:=tag=="Hair and whiskers"
	for i in xyz.size():
		var point:=xyz[i]*1000.
		if point.y<=OFFSET or point.y>=1753. or point.z< -32. or point.z>158. or absf(point.x)>107.:continue
		if not is_hair and point.y<1544.:continue
		var band:=floori((point.y-OFFSET)/BAND)
		if bands[band].is_empty():continue
		var shift:=Vector3.ZERO
		var jac:=Basis.IDENTITY
		for stroke:Stroke in bands[band]:
			var d:=point-stroke.center
			var metric:=d*stroke.radius
			var t:=1.-d.dot(metric)
			if t<=0.:continue
			shift+=stroke.move*(t*t)
			var edge:=stroke.move*(-4.*t)
			jac.x+=edge*metric.x
			jac.y+=edge*metric.y
			jac.z+=edge*metric.z
		var gap:=shift.length_squared()
		if gap<.0000001:continue
		if is_face and absf(point.x)>13. and absf(point.x)<58. and absf(point.y-eye)<8.7 and point.z>46.:
			orbital_error=maxf(orbital_error,sqrt(gap))
		var factor:=jac.determinant()
		min_jacobian=minf(min_jacobian,factor)
		if factor<.238 or gap>99.:
			error="%s: bad stroke at %s det %.4f shift %s"%[label,point,factor,shift]
			return -1
		max_travel=maxf(max_travel,sqrt(gap))
		# 法线从逆转置返回，切向沿正向雅可比。UV 镜像的第四个符号保留。
		var n:=(jac.inverse().transposed()*nor[i]).normalized()
		var t0:=jac*Vector3(tan[4*i],tan[4*i+1],tan[4*i+2])
		var t1:=(t0-n*t0.dot(n)).normalized()
		if t1.length_squared()<.92 or n.length_squared()<.92:
			error="degenerate normal "+label+": "+str(i)
			return -1
		xyz[i]+=shift*.001
		nor[i]=n
		tan[4*i]=t1.x
		tan[4*i+1]=t1.y
		tan[4*i+2]=t1.z
		tally+=1
	return tally


func carve(node:MeshInstance3D,id:String)->bool:
	if not Ledger.FACE.has(Ledger.owner(id)):
		error="missing identity "+id
		return false
	var mesh:=node.mesh as ArrayMesh
	if not mesh or mesh.shadow_mesh or not node.skin or mesh.get_blend_shape_count():
		error="unexpected close mesh "+id
		return false
	_prepare(id)
	var entries:Array=mesh.get("_surfaces")
	for k in mesh.get_surface_count():
		var tag:String=mesh.surface_get_material(k).resource_name
		if tag not in TAGS:continue
		var attrs:=mesh.surface_get_arrays(k)
		var surface:Dictionary=entries[k]
		var xyz:PackedVector3Array=attrs[Mesh.ARRAY_VERTEX]
		var normal:PackedVector3Array=attrs[Mesh.ARRAY_NORMAL]
		var tangent:PackedFloat32Array=attrs[Mesh.ARRAY_TANGENT]
		seen+=xyz.size()
		if tag=="Complexion":face_count=xyz.size()
		if xyz.size()!=normal.size() or xyz.size()*4!=tangent.size():
			error="bad tangent "+id
			return false
		var number:=_apply(xyz,normal,tangent,tag)
		if number<0:return false
		moved+=number
		used[tag]=number
		if not number:continue
		attrs[Mesh.ARRAY_VERTEX]=xyz
		attrs[Mesh.ARRAY_NORMAL]=normal
		attrs[Mesh.ARRAY_TANGENT]=tangent
		var temp:=ArrayMesh.new()
		temp.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,attrs,[],{},mesh.surface_get_format(k))
		var replacement:Dictionary=temp.get("_surfaces")[0]
		if replacement.vertex_count!=surface.vertex_count or replacement.format!=surface.format or \
				replacement.skin_data!=surface.skin_data or replacement.index_data!=surface.index_data:
			error="incompatible stream "+id+" "+tag
			return false
		for item:String in ["vertex_data","bone_aabbs","aabb"]:
			surface[item]=replacement[item]
	if used.get("Complexion",0)<maxi(870,roundi(face_count*.24)) or orbital_error>.0006:
		error="orbital seat or complexion error "+id+" %.5f "%orbital_error+str(used)
		return false
	var result:=ArrayMesh.new()
	result.resource_name=mesh.resource_name
	result.lightmap_size_hint=mesh.lightmap_size_hint
	result.custom_aabb=mesh.custom_aabb
	result.set("_surfaces",entries)
	if result.get_surface_count()!=mesh.get_surface_count():
		error="surfaces lost "+id
		return false
	result.set_meta(&"carving91",{"id":id,"changes":used,"face_count":face_count,"length":max_travel,
		"independence":min_jacobian,"eyelids":orbital_error})
	node.mesh=result
	return true
