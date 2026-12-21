extends RefCounted
## Two real mountain belts beyond the map. The upper silhouette is sampled at
## four times the density of the original wooded ring. Neighbouring sectors
## share their boundary coordinates and retain independent frustum culling.
const COLUMNS:=1856
const SECTORS:=8
const SPAN:=COLUMNS/SECTORS
const ROWS:=[.0,.12,.26,.46,.69,.85,.97,1.,.81,.28,.0]
const RIDGES:=[[-4.,130.,171.],[-6.,154.,206.]]
const ShaderResource=preload("res://shaders/divide77.gdshader")
static var sectors:Array[ArrayMesh]=[]
static var marches:Array[ArrayMesh]=[]
# 同一套外层地形按地域换山口和峰高，内层松林仍落在原来的实际顶点上。
const PASSES:={
	"level1":Vector2(.12,1.027),"level2":Vector2(.823,.819),
	"level3":Vector2(-1.25,.937),"level4":Vector2(-.63,.674),
	"level5":Vector2(2.076,.863),"level6":Vector2(1.318,1.132),
	"level7":Vector2(-2.31,.89),"level8":Vector2(.414,.765),
	"shuibo_baijing":Vector2(-1.137,.898),
}
var stone:ShaderMaterial

# Keep the shoreline and its first wooded row. The previous far ring could
# fill the entire 35-degree view when the camera reached a unit's shoulder.
static func shoulders(points:PackedVector3Array,n:int,rows:int,base:float,scale:float)->void:
	for row in range(9,rows-1):
		var t:=smoothstep(9.,16.,float(row))
		for j in n:
			var i:=row*n+j
			var angle:=TAU*float(j)/n
			var h:float=(points[i].y-base)/scale
			var envelope:=.79+.16*sin(3.*angle+1.91)+.17*cos(7.*angle-.65)
			var hill:=18.5*atan(h/21.3)+.265*h
			var height:=.441*hill*envelope+.418*sin(23.*angle+.31)+.247*cos(41.*angle)
			points[i].y=base+scale*lerpf(h,height,t)

static func _points(layer:int,noise:FastNoiseLite)->PackedVector3Array:
	var data:=PackedVector3Array()
	data.resize(ROWS.size()*COLUMNS)
	var radii:Array=RIDGES[layer]
	for i in COLUMNS:
		var a:=TAU*float(i)/COLUMNS
		var v:=Vector2(cos(a),sin(a))
		var at:=v*144.+Vector2(61.,-47.)*float(layer)
		var broad:=noise.get_noise_2dv(at*.34)
		var finger:=noise.get_noise_2dv(at*1.071)
		var peak:=noise.get_noise_2dv(at*6.125)
		var toe:=noise.get_noise_2dv(at*15.82)
		var ledge:=1.-absf(noise.get_noise_2dv(at*.724))
		var scale:=.339+.61*broad+.247*finger+.069*peak+.029*toe+.235*ledge*ledge
		var envelope:=.804+.227*cos(3.*a+2.4*layer)+.135*sin(6.*a+layer)
		var crown:=(16.2+10.5*layer)*(.385+clampf(scale,.04,1.12))*envelope
		var sway:=2.47*broad+2.85*finger+1.6*peak
		for row in ROWS.size():
			var u:=float(row)/(ROWS.size()-1)
			var rr:=lerpf(radii[1],radii[2],u)+sway
			var grain:=noise.get_noise_2dv((at+v*14.75*u)*2.5)
			var lift:=noise.get_noise_2dv((at+v*27.*u)*.74+Vector2(.51,2.11))
			var fan:=noise.get_noise_2dv((at+v*17.64*u)*1.97)
			var cuts:=1.-absf(fan)
			var spread:float=ROWS[row]*(1.-ROWS[row])
			var y:float=lerpf(radii[0],crown,ROWS[row])+grain*1.34+2.42*lift+fan*1.674
			y+=spread*(lift*7.93+fan*7.6+cuts*8.2-3.53)
			y-=smoothstep(.9,1.,u)*4.
			y-=smoothstep(.67,.85,u)*smoothstep(.0,1.,1.-u)*2.
			data[row*COLUMNS+i]=Vector3(v.x*rr,y,v.y*rr)
	return data

static func _spurs(belt:PackedVector3Array,layer:int)->void:
	# Two different ridge systems. Flutes fan out at their feet and pinch
	# together above the tree line. The base and back skirt stay submerged.
	# Work on a closed ring before splitting sectors, including normals.
	var before:=belt.duplicate()
	for i in COLUMNS:
		var theta:=TAU*float(i)/COLUMNS
		var fault:=theta+.094*cos(3.*theta+layer)+.024*sin(11.*theta-.81)
		var broad:=.5+.5*cos(5.*fault+1.6*layer)
		var pass_at:=.5+.5*sin(4.*theta-.7+layer)
		var bank:=1.-pow(pass_at,5.)*.19
		var crown:=(.42+1.24*broad) if layer==0 else (1.16+3.13*broad)
		var rise:=1.04+.118*layer+.068*broad
		for row in range(1,ROWS.size()-1):
			var base:=row*COLUMNS
			var k:=base+i
			var height:float=ROWS[row]
			var fan:=.048*(1.-height)*sin(13.*theta+.721*layer)
			var ribs:=sin((fault+fan)*22.+.36*layer)+.28*sin(67.*theta-.41*row)
			var gulley:=1.-smoothstep(.08,.61,absf(ribs))
			var flank:=before[base+(i+COLUMNS-1)%COLUMNS].y+before[base+(i+1)%COLUMNS].y
			var ridge:=before[base+(i+COLUMNS-3)%COLUMNS].y+before[base+(i+3)%COLUMNS].y
			var y:=before[k].y*.466+.178*flank+.089*ridge
			var exposed:=height*(crown-2.31*gulley+.634*ribs)
			belt[k].y=lerpf(y,(y*rise+exposed)*bank,smoothstep(.0,.52,height))

static func _prepare(destination:Array[ArrayMesh],campaign:bool)->void:
	var ridge_noise:=FastNoiseLite.new()
	ridge_noise.seed=47831
	ridge_noise.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	ridge_noise.frequency=.042
	ridge_noise.fractal_octaves=3
	var bands:=[_points(0,ridge_noise),_points(1,ridge_noise)]
	if campaign:
		_spurs(bands[0],0)
		_spurs(bands[1],1)
	for slice in SECTORS:
		var p:=PackedVector3Array()
		var n:=PackedVector3Array()
		var colours:=PackedColorArray()
		var triangles:=PackedInt32Array()
		for layer in bands.size():
			var points:PackedVector3Array=bands[layer]
			for j in ROWS.size():
				var ring:=COLUMNS*j
				for local in SPAN+1:
					var i:=(slice*SPAN+local)%COLUMNS
					var u:=ring+i
					var across:=points[ring+(i+1)%COLUMNS]-points[ring+(i+COLUMNS-1)%COLUMNS]
					var along:=points[mini(j+1,ROWS.size()-1)*COLUMNS+i]-points[maxi(j-1,0)*COLUMNS+i]
					var id:=p.size()
					var normal:=across.cross(along).normalized()
					n.append(normal)
					p.append(points[u])
					var tint:=Color(.81,.882,.85,.56 if layer==0 else .16)
					if campaign:
						# Steep faces show cooler slate. Broad corries lie in
						# partial skylight, without adding a shadow casting pass.
						var l:=points[ring+(i+COLUMNS-8)%COLUMNS].y
						var r:=points[ring+(i+8)%COLUMNS].y
						var shade:=smoothstep(-.12,3.45,l+r-2.*points[u].y)
						var flank:=1.-smoothstep(.23,.892,normal.y)
						var value:=1.036-.277*shade
						tint.r*=value*(1.-.093*flank)
						tint.g*=value
						tint.b*=value*(1.+.122*flank)
						tint.a+=.042*flank-.071*shade
					colours.append(tint)
					if j+1<ROWS.size() and local<SPAN:
						var b:=id+SPAN+1
						triangles.append_array(PackedInt32Array([id,b,id+1,id+1,b,b+1]))
		var arrays:=[]
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=p
		arrays[Mesh.ARRAY_NORMAL]=n
		arrays[Mesh.ARRAY_COLOR]=colours
		arrays[Mesh.ARRAY_INDEX]=triangles
		var piece:=ArrayMesh.new()
		piece.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		destination.append(piece)

func install(root:Node3D,center:Vector3,scale_factor:float,eye:Camera3D)->void:
	var country:=String(root.get_meta("ridge80",""))
	var campaign:=root.has_meta("ridge80")
	var pass_angle:Vector2=PASSES.get(country,Vector2(.0,.903 if campaign else 1.))
	var scenery:Array[ArrayMesh]=marches if campaign else sectors
	if scenery.is_empty():_prepare(scenery,campaign)
	stone=ShaderMaterial.new()
	stone.shader=ShaderResource
	stone.set_shader_parameter("granite",preload("res://materials/granite.png"))
	stone.set_shader_parameter("origin",center)
	stone.set_shader_parameter("span",scale_factor)
	var inner:MeshInstance3D=root.get_node("稜线")
	inner.material_override=stone
	for i in scenery.size():
		var wall:=MeshInstance3D.new()
		wall.name="远岫"+str(i)
		wall.mesh=scenery[i]
		wall.rotation.y=pass_angle.x
		wall.scale=Vector3(1.,pass_angle.y,1.)*scale_factor
		wall.position=center
		wall.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wall.material_override=stone
		root.add_child(wall)
	eye.far=maxf(eye.far,scale_factor*302.+12.)

func atmosphere(light,night:float,weather:float,flash:float)->void:
	if not stone:return
	# Preserve the first part of the ground fog curve. Keep enough transmission
	# at its far end for the trees to sit in the same mist as the ridges.
	var env:Environment=light.env
	var density:=lerpf(.489,.806,weather)
	var depth:=env.fog_depth_end-env.fog_depth_begin
	env.fog_density=density
	env.fog_depth_end=env.fog_depth_begin+depth*pow(density/.95,1./env.fog_depth_curve)
	var air:Color=light.env.fog_light_color.srgb_to_linear()
	stone.set_shader_parameter("aerial",Vector3(air.r,air.g,air.b)*light.env.fog_light_energy)
	stone.set_shader_parameter("solar",light.solar)
	stone.set_shader_parameter("moisture",Vector3(night,weather,flash))
