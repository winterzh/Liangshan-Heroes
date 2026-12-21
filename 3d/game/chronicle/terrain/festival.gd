extends Node3D
## Draw the three authored standards from the original decor anchors. The viewport
## paints type once. Each flag is a curved, double-sided 3D cloth with free tails.
const Ink=preload("res://ui/ink.gd")
const SurfaceMotion=preload("res://chronicle/terrain/surface_motion.gd")
const Bindings=preload("res://chronicle/terrain/standard_bindings79.gd")
const LOOM=preload("res://chronicle/terrain/loom.gdshader")
const IDS:=["liangshan_hilltop_standard","zhongyi_hall_standard_west","zhongyi_hall_standard_east"]
const TITLES:=["替天行道","山东呼保义","河北玉麒麟"]

class Inscription extends Node2D:
	var face:Font
	var words:Array
	func _draw() -> void:
		for i in words.size():
			var text:String=words[i]
			var size:=139 if text.length()==4 else 117
			var row:=593./text.length()
			var baseline:=(face.get_ascent(size)-face.get_descent(size))*.5
			for j in text.length():
				var y:=63.+row*(j+.5)+baseline
				draw_string(face,Vector2(256.*i,y),text[j],HORIZONTAL_ALIGNMENT_CENTER,256.,size,Color.WHITE)

var hall:=Vector2i(18,30)
var anchors:Dictionary={}
var atlas:SubViewport
var mesh:ArrayMesh
var fabrics:Array[ShaderMaterial]=[]
var poles:Array[MeshInstance3D]=[]
var wind_report:=Vector3.INF

func _page() -> SubViewport:
	var sheet:=SubViewport.new()
	sheet.name="绣字"
	sheet.size=Vector2i(768,720)
	sheet.disable_3d=true
	sheet.transparent_bg=true
	sheet.gui_disable_input=true
	sheet.render_target_update_mode=SubViewport.UPDATE_ONCE
	add_child(sheet)
	var letters:=Inscription.new()
	letters.face=Ink.face(1)
	letters.words=TITLES
	sheet.add_child(letters)
	return sheet

func _piece() -> ArrayMesh:
	var vertices:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var uv:=PackedVector2Array()
	var uv2:=PackedVector2Array()
	var indices:=PackedInt32Array()
	# Keep the characteristic silhouette at tactical zoom. The outer strips
	# are individually cut, the short ones bracketing the longer streamers.
	var cuts:=[
		[.0,1.,.0,1.,38,33],
		[.008,.048,1.,1.122,2,6],[.053,.081,1.,1.067,1,4],
		[.912,.947,1.,1.05,1,4],[.952,.992,1.,1.148,2,7]
	]
	for i in cuts.size():
		var item:Array=cuts[i]
		var cols:int=item[4]
		var rows:int=item[5]
		var first:=vertices.size()
		for y in rows+1:
			for x in cols+1:
				var u:=lerpf(item[0],item[1],float(x)/cols)
				var v:=lerpf(item[2],item[3],float(y)/rows)
				vertices.append(Vector3(.129+1.31*u,5.712-3.584*v,.0))
				normals.append(Vector3.BACK)
				uv.append(Vector2(u,v))
				uv2.append(Vector2(1. if i>0 else 0.,.0))
				if x<cols and y<rows:
					var a:=first+x+y*(cols+1)
					var b:=a+cols+1
					indices.append_array(PackedInt32Array([a,a+1,b+1,a,b+1,b]))
		# Sparse frays share the exact hem vertices, including in gusts.
		# The edge stays intact everywhere else, with no transparent shell.
		var loose:=[4,7,11,12,17,21,24,27,31,32] if i==0 else [i%cols]
		for edge:int in loose:
			var root:=first+rows*(cols+1)+edge
			var t:=.45+.25*sin(edge*4.13+i)
			var point:=uv[root].lerp(uv[root+1],t)
			point.y+=.0048+.0031*cos(edge*3.89+i*1.52)
			indices.append_array(PackedInt32Array([root,root+1,vertices.size()]))
			vertices.append(Vector3(.129+1.31*point.x,5.712-3.584*point.y,.0))
			normals.append(Vector3.BACK)
			uv.append(point)
			uv2.append(Vector2(1.,1.))
	var buffers:=[]
	buffers.resize(Mesh.ARRAY_MAX)
	buffers[Mesh.ARRAY_VERTEX]=vertices
	buffers[Mesh.ARRAY_NORMAL]=normals
	buffers[Mesh.ARRAY_TEX_UV]=uv
	buffers[Mesh.ARRAY_TEX_UV2]=uv2
	buffers[Mesh.ARRAY_INDEX]=indices
	Bindings.new().attach(buffers)
	var cloth:=ArrayMesh.new()
	cloth.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,buffers)
	return cloth

func standard(village,c:Vector2i,p:Vector3,key:String) -> bool:
	var col:=IDS.find(key)
	if col<0:return false
	if not atlas:
		atlas=_page()
		mesh=_piece()
	var large:=col==0
	var scale_by:=1.271 if large else .931
	var heading:=-.208 if large else (.124 if col==1 else -.145)
	# The original projected east flag is directly over the walkable
	# stairs in 3D. Keep its authored cell, but flank the portico with
	# the actual posts, outside the stone threshold and the east path.
	if not large:
		var at:Vector2=village.land.center(hall)+Vector2(-5.987 if col==1 else 4.574,6.713)
		p=village.land.position(at)
	var foot:=Vector2i(floori(p.x*.5),floori(p.z*.5))
	anchors[key]={"authored":c,"projected":foot,"world":p}
	var post:MeshInstance3D=village._part("BannerPole",p,heading,Vector3.ONE*scale_by,false,self)
	village.defense.plots.track_static(post)
	village.land.shadow(Vector2(p.x,p.z),.963*scale_by,.209)
	village._reserve(foot,0)
	var sewn:=MeshInstance3D.new()
	sewn.name=TITLES[col]
	sewn.mesh=mesh
	sewn.extra_cull_margin=1.29
	sewn.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	post.add_child(sewn)
	poles.append(post)
	var dye:=ShaderMaterial.new()
	dye.shader=LOOM
	dye.set_shader_parameter("scroll",atlas.get_texture())
	dye.set_shader_parameter("extent",village.land.extent)
	dye.set_shader_parameter("sight",village.geo.sight)
	dye.set_shader_parameter("column",float(col))
	dye.set_shader_parameter("ground_dye",Color("b28c45") if large else Color("8c3027"))
	dye.set_shader_parameter("braid",Color("724e27") if large else Color("b08442"))
	dye.set_shader_parameter("letters",Color("241d13") if large else Color("d4b784"))
	sewn.material_override=dye
	fabrics.append(dye)
	return true

func sync(t:float,wind:float,rain:float,sightlines,_eye:Vector3,standard_phase:=-1.) -> void:
	# 旗杆与布面在近处逐像素让出视线，移动镜头时不切断整组投影。
	var phase:=standard_phase if standard_phase>=0. else SurfaceMotion.standard_at(t,wind)
	var weather:=Vector3(phase,wind,rain)
	for fabric in fabrics:
		sightlines.apply(fabric)
		if weather!=wind_report:
			fabric.set_shader_parameter("cloth_phase",phase)
			if weather.y!=wind_report.y:fabric.set_shader_parameter("wind",wind)
			if weather.z!=wind_report.z:fabric.set_shader_parameter("rain",rain)
	wind_report=weather
