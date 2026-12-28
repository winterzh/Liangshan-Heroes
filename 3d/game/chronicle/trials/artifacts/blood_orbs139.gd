extends RefCounted
## 血球的落点、吸附目标和收取时机只从战斗层读取。实体玉珠、金托、投影和叶片共享一条轨迹。
const Board=preload("res://chronicle/trials/level.gd")
const JADE:=Color("44e997")
const MINT:=Color("e2ffbf")
const GOLD:=Color("ffcf76")
const UP:=Vector3.UP
var _spheres:Array[MeshInstance3D]=[]
var _stone:SphereMesh
var _mount:TorusMesh

var _crown:ArrayMesh

# 同一朵莲托用于整关所有拾取物。瓣尖上翘，内外两层错位，折线分出暗面和金边。
func _golden_cup()->ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for layer in 2:
		var n:=7 if layer==0 else 5
		for j in n:
			var start:float=j*TAU/n+.81*layer
			for i in 7:
				for k in 4:
					for delta in [Vector2(0,0),Vector2(1,0),Vector2(0,1),Vector2(1,0),Vector2(1,1),Vector2(0,1)]:
						var t:float=(i+delta.x)/7.
						var edge:float=(k+delta.y)/2.-1.
						var wide:=pow(maxf(0.,sin(PI*pow(t,.84))),.68)
						var a:=start+edge*(PI/n)*(.036+.94*wide)
						var radius:=.065+(.616-.078*layer)*pow(t,.72)
						var y:float=-.56+.04*layer+(.41+.14*layer)*pow(t,1.67)
						y+=.048*(absf(edge)-.5)*wide
						var bronze:=Color("82370e").lerp(Color("ffc34e"),clampf(.09+.72*t+.23*edge,.0,1.))
						if absf(edge)>.95 or t>.98:bronze=Color("ffe49c")
						elif absf(edge)<.08:bronze=bronze.lerp(Color("ffcf6b"),.52)
						st.set_color(bronze)
						st.add_vertex(Vector3(radius*cos(a),y,radius*sin(a)))
	st.generate_normals()
	st.index()
	var surface:=StandardMaterial3D.new()
	surface.vertex_color_use_as_albedo=true
	surface.vertex_color_is_srgb=true
	surface.cull_mode=BaseMaterial3D.CULL_DISABLED
	surface.metallic=.38
	surface.roughness=.3
	surface.emission_enabled=true
	surface.emission=Color("a95211")
	surface.emission_energy_multiplier=.42
	st.set_material(surface)
	return st.commit()

func _create(host)->MeshInstance3D:
	if not _stone:
		_stone=SphereMesh.new()
		_stone.radial_segments=24
		_stone.rings=12
		_stone.radius=.47
		_stone.height=.94
		var mat:=ShaderMaterial.new()
		mat.shader=preload("res://chronicle/trials/artifacts/jade139.gdshader")
		_stone.material=mat
		_mount=TorusMesh.new()
		_mount.inner_radius=.353
		_mount.outer_radius=.458
		_mount.rings=28
		_mount.ring_segments=8
		var gold:=StandardMaterial3D.new()
		gold.albedo_color=GOLD
		gold.metallic=.51
		gold.roughness=.31
		gold.emission_enabled=true
		gold.emission=Color("865120")
		_mount.material=gold
		_crown=_golden_cup()
	var stone:=MeshInstance3D.new()
	stone.name="JadeOrb"
	stone.mesh=_stone
	stone.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var band:=MeshInstance3D.new()
	band.mesh=_mount
	band.position.y=-.25
	band.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stone.add_child(band)
	var crown:=MeshInstance3D.new()
	crown.mesh=_crown
	crown.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stone.add_child(crown)
	host.add_child(stone)
	return stone

func update(host,clock:float)->void:
	var run=host.expedition
	var orbs:Array=run.care.orbs
	while _spheres.size()<orbs.size():_spheres.append(_create(host))
	for i in _spheres.size():
		var ball:=_spheres[i]
		ball.visible=i<orbs.size() and run.phase<run.Phase.WON
		if not ball.visible:continue
		var item:Dictionary=orbs[i]
		var at:Vector2=Board.logic(item.p)
		ball.visible=host.eye.contains(at,90.)
		if not ball.visible:continue
		var offset:float=item.p.x*.41+item.p.y*.73
		var age:=maxf(.0,clock-item.born/30.)
		var birth:=smoothstep(.0,.17,age)
		var lift:=sin(PI*minf(1.,age/.38))
		var floating:=sin(clock*2.7+offset)
		var foot:Vector3=host.region.world(at)
		var origin:=foot+UP*(.40+.61*birth+.59*lift+.09*floating)
		var end:=origin
		var fraction:=.0
		if item.fly>0:
			var hero:Dictionary=run._by_id.get(item.target,{})
			if is_instance_valid(hero.get("unit")):
				end=host.region.world(hero.unit.position)+UP*1.11
				var frames:float=item.fly-1+clampf(clock*30.-run.elapsed,.0,1.)
				fraction=smoothstep(.0,1.,frames/run.care.FLIGHT)
		var scale_factor:=(.14+.86*birth)*(1.-.76*fraction)
		ball.position=origin.lerp(end,fraction)+UP*(sin(PI*fraction)*.51)
		ball.basis=Basis(UP,offset+clock*.61).scaled(Vector3.ONE*scale_factor)
		ball.set_meta(&"foot",foot)
		ball.set_meta(&"origin",origin)
		ball.set_meta(&"flow",fraction)

func submit(v,dust,clock:float,light:bool)->void:
	for ball in _spheres:
		if not ball.visible:continue
		var at:=ball.position
		var base:Vector3=ball.get_meta(&"foot")
		var phase:=clock*.9+base.z
		var f:float=ball.get_meta(&"flow")
		var alpha:=smoothstep(.12,.9,ball.basis.x.length())
		dust.shade(base,Vector3.RIGHT,1.63,1.42,.86*alpha)
		v.glow(base+UP*.14,1.69,JADE,.35*alpha,1.13)
		v.glow(at,1.88,JADE,.215*alpha,1.05)
		for j in 5:
			var facing:Vector3=v.axis(phase+j*TAU/5.)
			if light and j>1:continue
			var u:=fposmod(clock*.67+j*.381+base.x,1.)
			var spark:=base+facing*(.64+.18*u)+UP*(.36+1.54*u)
			v.glow(spark,.16+.07*sin(PI*u),MINT,alpha*sin(PI*u),1.58)
		if f>.0:
			var origin:Vector3=ball.get_meta(&"origin")
			var tail:=origin.lerp(at,.55)+UP*.16
			v.ribbon(tail,at,.41,JADE,sin(PI*f),4,f)
			v.line(tail,at,.083,MINT,sin(PI*f),1.56)
