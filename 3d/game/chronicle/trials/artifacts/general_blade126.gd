extends RefCounted
## 用相邻两帧实际刃尖与刃根围出一段刀光。每段两个三角形，在同一次实例提交中绘制。
const Move=preload("res://chronicle/trials/artifacts/general_move126.gd")
const Craft=preload("res://chronicle/effects/craft.gd")
const Glance=preload("res://chronicle/trials/artifacts/general_steel126.gdshader")
const POINTS:=[Vector3(-.456,.28,1.0745),Vector3(-.523,-.0535,1.3003)]
const TONES:=[Color("dce9e4"),Color("f6d899")]
const LIFETIME:=.117
var fan:Craft.Pool

func _prepare(root:Node)->void:
	if fan:return
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p:Vector3 in [Vector3.ZERO,Vector3.RIGHT,Vector3.BACK]:
		st.set_normal(Vector3.UP)
		st.add_vertex(p)
	fan=Craft.Pool.new(root,st.commit(),Glance,32)

func _axes(a:Vector3,b:Vector3,c:Vector3)->Basis:
	var along:=b-a
	var across:=c-a
	var up:=across.cross(along)
	return Basis(along,up.normalized(),across)

func _piece(a:Vector3,b:Vector3,c:Vector3,older:float,newer:float,tint:Color)->void:
	var axes:=_axes(a,b,c)
	if axes.determinant()<=.001:return
	fan.put(a,axes,tint,older,newer)

static func record(cast:Move,tip:Vector3,base:Vector3,now:float,light:bool)->void:
	if not cast.edge.is_empty() and now-cast.edge[-1].w<(.019 if light else .01):return
	cast.edge.append(Vector4(tip.x,tip.y,tip.z,now))
	cast.heel.append(base)

func carry(current:Move,previous:Move)->void:
	# 同一杆戟转身。两次出招的时间原点不同，采样记为从开战起的绝对秒数。
	if not previous or current.kind!="return" or previous.kind!="rush":return
	current.edge=previous.edge
	current.heel=previous.heel
	previous.edge=PackedVector4Array()
	previous.heel=PackedVector3Array()

func draw(root:Node,v,cast:Move,actor,age:float,light:bool)->void:
	var driving:=cast.index==1 and cast.kind in ["rush","return"]
	if not driving and (cast.index>1 or cast.kind not in ["leap","sweep"]):return
	var jump:=cast.kind=="leap"
	var end:=.025 if jump else .238
	if not driving and (age<(-.745 if jump else -.407) or age>end+LIFETIME):return
	var now:=cast.stamp
	if not driving and age<end and is_instance_valid(actor) and actor.visible:
		var tip:=Move.socket(actor,&"Ritual",POINTS[cast.index],Vector3.ZERO)
		if tip==Vector3.ZERO:return
		record(cast,tip,tip.lerp(actor.joint("Hand.R"),.693 if cast.index==0 else .379),now,light)
	while not cast.edge.is_empty() and now-cast.edge[0].w>LIFETIME:
		cast.edge.remove_at(0)
		cast.heel.remove_at(0)
	if cast.edge.size()<2:return
	_prepare(root)
	for i in range(1,cast.edge.size()):
		var a:=cast.edge[i-1]
		var b:=cast.edge[i]
		var p:=Vector3(a.x,a.y,a.z)
		var q:=Vector3(b.x,b.y,b.z)
		var seconds:=maxf(.001,b.w-a.w)
		var length:=p.distance_to(q)
		var power:=smoothstep(3.1,15.4,length/seconds)
		if power<.005 or length>3.36:continue
		var older:=(now-a.w)/LIFETIME
		var newer:=(now-b.w)/LIFETIME
		var tint:=Color(Color("dbeaff") if driving else TONES[cast.index],power)
		var l:=cast.heel[i-1]
		var r:=cast.heel[i]
		# 反向三角形使用同一对时刻，在着色器中复原 UV 的朝向。
		_piece(p,q,l,older,newer,tint)
		_piece(r,l,q,older+2.,newer,tint)
		if i==cast.edge.size()-1:
			v.puff(q,.52,tint,.61*(1.-newer),0,now)

func commit()->void:
	if fan and (fan.count>0 or fan.shown>0):fan.commit()
