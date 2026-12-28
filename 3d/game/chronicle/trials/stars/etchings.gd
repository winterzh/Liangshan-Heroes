extends Node3D
## 立旗、牵索、留子等额外提示。弧线沿地表逐段采样，时钟来自关卡物理步。
## 不在可视化脚本中决定单位归属、碰撞或伤害。
const DYES:={"jade":"55f2c2","gold":"ffd373","steel":"b2eaff","fire":"ff9542","blood":"ff865d",
	"frost":"80d7ff","mist":"bddde4","thunder":"a7bcff","poison":"b4ec63","ink":"9fbbcd","violet":"de9ff4"}
const UP:=Vector3.UP
var host
var live:=[]
var mat:=StandardMaterial3D.new()
var solid:={}

func bind(arena)->void:
	host=arena
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo=true
	mat.render_priority=2

func _stone(dye:Color)->ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var upper:=[]
	var lower:=[]
	for i in 6:
		var a:=TAU*i/6.
		var r:=.193+.029*cos(i*17.)
		upper.append(Vector3(cos(a)*r,.074+.034*sin(a),sin(a)*r*.81))
		lower.append(Vector3(cos(a+.4)*.174,-.083+.022*cos(a),sin(a+.4)*.15))
	var cap:=Vector3(-.032,.18,.01)
	var bottom:=Vector3(.018,-.169,-.013)
	for i in 6:
		var j:=(i+1)%6
		for face in [[cap,upper[i],upper[j]],[upper[i],lower[i],upper[j]],[upper[j],lower[i],lower[j]],[lower[i],bottom,lower[j]]]:
			var normal:Vector3=(face[2]-face[0]).cross(face[1]-face[0]).normalized()
			var light:=.49+.4*normal.dot(Vector3(-.3,.81,-.4).normalized())
			for v in face:
				st.set_normal(normal)
				st.set_color(Color("263441").lerp(dye,light))
				st.add_vertex(v)
	var paint:=StandardMaterial3D.new()
	paint.cull_mode=BaseMaterial3D.CULL_DISABLED
	paint.vertex_color_use_as_albedo=true
	paint.metallic=.12
	paint.roughness=.63
	paint.emission_enabled=true
	paint.emission=dye
	paint.emission_energy_multiplier=.07
	st.set_material(paint)
	return st.commit()

func clear()->void:
	for row in live:
		if is_instance_valid(row.view):row.view.queue_free()
	live.clear()

func tick(_dt:float)->void:
	if live.is_empty():return
	if host.released or not host.expedition or host.expedition.phase>=host.expedition.Phase.WON:
		clear()
		return
	var time:int=host.expedition.glyphs.time
	for i in range(live.size()-1,-1,-1):
		var row:Dictionary=live[i]
		var left:int=row.end-time
		if left<=0 or not is_instance_valid(row.view) or not is_instance_valid(row.owner) or row.owner.hp<=0. \
				or (row.bound and (not is_instance_valid(row.unit) or row.unit.hp<=0.)):
			if is_instance_valid(row.view):row.view.queue_free()
			live.remove_at(i)
			continue
		if row.bound:row.view.position=host.region.world(row.unit.position)
		var alpha:=clampf(float(left)/minf(row.span*.53,9.),.0,1.)
		row.mesh.transparency=1.-alpha
		if row.token:
			row.token.position.y=.57+.08*sin((time-row.start)*.12)
			row.token.rotation.y=(time-row.start)*.042
		if row.span<=18:
			var t:=clampf(float(time-row.start)/row.span,.0,1.)
			row.view.scale=Vector3.ONE*(1.-.32*pow(1.-t,5.))

func _jewel(parent:Node3D,dye:Color,kind:String)->Node3D:
	var tag:=Node3D.new()
	parent.add_child(tag)
	tag.position.y=.57
	var token:=MeshInstance3D.new()
	var key:=kind+dye.to_html()
	if not solid.has(key) and kind=="stone":solid[key]=_stone(dye)
	if not solid.has(key):
		var gem:=CylinderMesh.new()
		gem.radial_segments=18 if kind=="coin" else 6
		gem.rings=1
		gem.top_radius=.20 if kind=="coin" else (.035 if kind=="stake" else .056)
		gem.bottom_radius=.043 if kind=="stake" else .17
		gem.height=.064 if kind=="coin" else (1.36 if kind=="stake" else .37)
		var paint:=StandardMaterial3D.new()
		paint.albedo_color=dye.darkened(.16)
		paint.metallic=.36
		paint.roughness=.28
		paint.emission_enabled=true
		paint.emission=dye
		paint.emission_energy_multiplier=.26
		if kind=="stake":
			paint.albedo_color=Color("6e452b")
			paint.emission_energy_multiplier=.05
		gem.material=paint
		solid[key]=gem
	token.mesh=solid[key]
	token.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tag.add_child(token)
	if kind=="coin":token.rotation.x=1.
	return tag

func _pike(st:SurfaceTool,foot:Vector3,side:Vector3,dye:Color)->void:
	var lateral:=side.cross(UP)
	var socket:=foot+UP*.94+side*.52
	var tip:=socket+UP*.48+side*.34
	var shaft:=lateral*.033
	_quad(st,foot-shaft,foot+shaft,socket+shaft,socket-shaft,Color("5d3020"),Color("bd8844"))
	_quad(st,foot-side*.032,foot+side*.032,socket+side*.032,socket-side*.032,Color("714028"),Color("c99845"))
	var mid:Vector3=socket.lerp(tip,.34)
	_quad(st,socket,mid+lateral*.109,tip,mid+UP*.045,Color("638391"),Color("eefaff"))
	_quad(st,socket,mid-lateral*.109,tip,mid+UP*.045,Color("bdc9c4"),Color("e2f9ff"))
	_quad(st,socket-shaft,socket+shaft,socket-lateral*.20-UP*.32,socket-lateral*.31-UP*.37,Color("d74427"),Color("8c2215bb"))
	_band(st,socket,tip,lateral,.018,dye)

func _quad(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3,dye:Color,fade:Color)->void:
	st.set_color(dye)
	st.add_vertex(a)
	st.add_vertex(b)
	st.set_color(fade)
	st.add_vertex(c)
	st.add_vertex(c)
	st.add_vertex(d)
	st.set_color(dye)
	st.add_vertex(a)

func _band(st:SurfaceTool,a:Vector3,b:Vector3,axis:Vector3,width:float,dye:Color)->void:
	var core:=width*axis
	var dim:=Color(dye,.0)
	var rim:=Color(dye,.38)
	var hot:=Color(dye.lightened(.32),.92)
	_quad(st,a-core,b-core,b+core,a+core,hot,Color(dye,.72))
	for side in [-1.,1.]:
		var out:Vector3=side*core
		_quad(st,a+out,b+out,b+out*5.,a+out*5.,rim,dim)

func draw_mark(kind:String,at:Vector2,r:float,frames:int,shade:String,end:Vector2,angle:float,follow,owner):
	if live.size()>=100 or host.released or not host.expedition:return null
	var view:=Node3D.new()
	add_child(view)
	var base:Vector3=host.region.world(at)
	view.position=base
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dye:=Color(DYES.get(shade,"fbd880"))
	var token=null
	var start_h:=.115
	if kind in ["orb","coin","seed","stone","stake"]:token=_jewel(view,dye,kind)
	if kind in ["rope","stroke","beam","wall","trail","pikes"] and end.is_finite() and at.distance_to(end)>.2:
		var normal:=at.direction_to(end).orthogonal()
		var side:=Vector3(normal.x,0,normal.y)
		var n:=clampi(ceili(at.distance_to(end)/12.),3,52)
		var height:=.88 if kind=="rope" else (.68 if kind in ["stroke","beam"] else .12)
		var a:=UP*height
		for i in range(1,n+1):
			var t:=float(i)/n
			var y:=height-(sin(t*PI)*.35 if kind=="rope" else .0)
			var z:Vector3=host.region.world(at.lerp(end,t))-base+UP*y
			var wide:=.022+(.025*sin(t*PI) if kind=="stroke" else .0)
			_band(st,a,z,side,wide,dye)
			if kind=="wall":
				var left:=.39+.22*sin(float(i-1)/n*PI)
				var right:=.39+.22*sin(t*PI)
				_quad(st,a,z,z+UP*right,a+UP*left,Color(dye,.21),Color(dye,.0))
				_band(st,a+UP*left,z+UP*right,side,.012,dye)
			if kind=="pikes" and i%2==1:_pike(st,z-UP*.11,side,dye)
			if kind=="rope" and i%2==0 and i<n:
				_quad(st,z-side*.145,z+side*.145,z+side*.1-UP*.30,z-side*.1-UP*.23,Color("ffcc65"),Color("db5635"))
			a=z
	else:
		if kind=="stake":
			_quad(st,UP*1.16,Vector3(.4,1.25,.05),Vector3(.4,.96,.05),UP*.86,Color("b7301b"),Color("ee7631"))
			_quad(st,Vector3(.4,1.25,.05),Vector3(.72,1.13,-.03),Vector3(.43,1.03,.04),Vector3(.4,.96,.05),Color("df4f1a"),Color("ffa139"))
			_band(st,UP*1.18,Vector3(.4,1.25,.05),UP,.014,dye)
		var sweep:=kind=="sweep" and end.is_finite()
		var mid:=at.direction_to(end).angle() if sweep else .0
		var half:=deg_to_rad(angle) if sweep else PI
		var segments:=clampi(ceili(2.*half*r/9.),20,94)
		var rad:=minf(r,10.) if token else r
		for i in segments:
			var t:=float(i)/segments
			var v:=Vector2.from_angle(mid+lerpf(-half,half,t))
			var z:=Vector2.from_angle(mid+lerpf(-half,half,float(i+1)/segments))
			var left:Vector3=host.region.world(at+v*rad)-base+UP*start_h
			var right:Vector3=host.region.world(at+z*rad)-base+UP*start_h
			var side:=Vector3(v.x,0,v.y)
			var w:=.022 if not sweep else .084*sin(PI*t)+.02
			if kind!="mark" or i%5!=0:_band(st,left,right,side,w,dye)
			if sweep or kind=="mist":
				var inner:=.57 if sweep else .16
				_quad(st,left,right,right*inner+UP*.07,left*inner+UP*.07,Color(dye,.19),Color(dye,.0))
			if kind=="mark" and i%5==0:
				_quad(st,left-side*.08,left+side*.08,left+side*.12+UP*.44,left+UP*.32,Color(dye,.93),Color(dye,.04))
	var mesh:=MeshInstance3D.new()
	st.set_material(mat)
	mesh.mesh=st.commit()
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.add_child(mesh)
	var now:int=host.expedition.glyphs.time
	live.append({"view":view,"start":now,"end":now+frames,"span":frames,"mesh":mesh,
		"token":token,"unit":follow,"bound":is_instance_valid(follow),"owner":owner})
	return view
