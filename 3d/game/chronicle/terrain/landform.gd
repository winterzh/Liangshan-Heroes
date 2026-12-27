extends RefCounted
## One visual height sample per metre. No pathfinding or collision writes.
## Terrain values mirror the chart enumeration. A chart cell spans two metres.
enum T {WATER,SHORE,MARSH,REEDS,GRASS,ROAD,FOREST,HALL,DRYHILL,CLIFF,TOWN,PLAZA,FIELD,PLAIN,DOCK}
const SCALE:=16.
const BOARD:=.354
const RIM:=18
const ShoreHills=preload("res://chronicle/terrain/shore_hills.gd")
var outer:ShoreHills
var strips:=RIM
const Chart=preload("res://chronicle/terrain/soil_chart87.gd")
const GROUND=Chart.Ground
const WET:=[T.SHORE,T.MARSH,T.REEDS]
const CITY:=[T.TOWN,T.PLAZA,T.HALL]
var grid:PackedInt32Array
var w:int
var h:int
var size:Vector2i
var extent:Vector2
var level:String
var editable:=false
var editable_signature:=""
var exercise_shore:RefCounted
var theme:String
var salt:int
var humid:=false
var fort:=false
var defense:=false
var walls:Dictionary={}
var counts:=PackedInt32Array()
var depth:ImageTexture
const BASIN_MARGIN:=40
var basin_depth:ImageTexture
var material:ShaderMaterial
var hill_shape:ArrayOccluder3D
var baked_ambient:=false
var heights:=PackedFloat32Array()
var bed:=PackedFloat32Array()
var coast:=PackedFloat32Array()
var tracks:=PackedFloat32Array()
var course:=PackedVector2Array()
# 驻守战地表的植被、踩实和枯落层。与岸线合用原有顶点色，不改通行格和高度。
var verge84:=PackedVector3Array()
var tufts91:=PackedVector2Array()
var root_shade:=PackedFloat32Array()
var noise:=FastNoiseLite.new()
var network:=Image.new()
var soil:=Image.new()
var marks:=Image.new()
var reflective_zone:=Rect2()
var basin:=preload("res://chronicle/defense/lake_view.gd").new()

func terrain(c:Vector2i) -> int:
	if c.x<0 or c.x>=w or c.y<0 or c.y>=h:
		return -1
	return grid[c.y*w+c.x]

func at_m(p:Vector2) -> int:
	return terrain(Vector2i((p*.5).floor()))

func center(c:Vector2i) -> Vector2:
	return Vector2(c)*2.+Vector2.ONE

func river(c:Vector2i) -> bool:
	return terrain(c)==T.WATER

func position(p:Vector2) -> Vector3:
	return Vector3(p.x,ground(p),p.y)

func sample(field:PackedFloat32Array,p:Vector2) -> float:
	# Interpolate on the exact triangles submitted to the renderer.
	var point:=p.clamp(Vector2.ZERO,extent)
	var x:=mini(floori(point.x),size.x-2)
	var z:=mini(floori(point.y),size.y-2)
	var i:=x+z*size.x
	var a:=point.x-x
	var b:=point.y-z
	if a+b<=1.:
		return field[i]*(1.-a-b)+field[i+1]*a+field[i+size.x]*b
	return field[i+1]*(1.-b)+field[i+size.x]*(1.-a)+field[i+size.x+1]*(a+b-1.)

func ground(p:Vector2) -> float:
	if exercise_shore:return exercise_shore.ground(p)
	if at_m(p)==T.DOCK:
		return BOARD
	return sample(heights,p)

func normal_at(p:Vector2) -> Vector3:
	if at_m(p)==T.DOCK:
		return Vector3.UP
	var dx:=Vector2(.5,0)
	var dz:=Vector2(0,.5)
	return Vector3(ground(p-dx)-ground(p+dx),1.,ground(p-dz)-ground(p+dz)).normalized()

func near_water(p:Vector2) -> float:
	return sample(coast,p)

func shadow(p:Vector2,radius:float,darkness:float) -> void:
	for y in range(maxi(0,floori(p.y-radius)),mini(size.y,ceili(p.y+radius+1.))):
		for x in range(maxi(0,floori(p.x-radius)),mini(size.x,ceili(p.x+radius+1.))):
			var a:=smoothstep(radius*.214,radius,Vector2(x,y).distance_to(p))
			root_shade[x+size.x*y]*=1.-darkness*(1.-a)

func _gradient(data:PackedFloat32Array) -> void:
	# Chamfer distance in metres. Saturation outside the immediate neighbourhood
	# bounds the elevation gain on large maps and keeps coast contours local.
	for pass_no in 2:
		var step:=1 if pass_no==0 else -1
		for row in h:
			var y:=row if step>0 else h-1-row
			for col in w:
				var x:=col if step>0 else w-1-col
				var i:=x+y*w
				if data[i]==0.:
					continue
				var v:=data[i]
				if col>0:
					v=minf(v,data[i-step]+2.)
				if row>0:
					var prev:=i-step*w
					v=minf(v,data[prev]+2.)
					if x>0:
						v=minf(v,data[prev-1]+2.82843)
					if x+1<w:
						v=minf(v,data[prev+1]+2.82843)
				data[i]=v

func _signed_distance(kind:int) -> PackedFloat32Array:
	var outer:=PackedFloat32Array()
	var inner:=PackedFloat32Array()
	outer.resize(grid.size())
	inner.resize(grid.size())
	for i in grid.size():
		if grid[i]==kind:
			inner[i]=16.
		else:
			outer[i]=16.
	_gradient(outer)
	_gradient(inner)
	for i in grid.size():
		outer[i]=1.-inner[i] if grid[i]==kind else outer[i]-1.
	return outer

func _fortifications(chart) -> void:
	# city ramparts, explicit stockade polylines and the Liangshan court
	# all follow the actual blocked cells. Road openings remain clear.
	fort=bool(chart.get_meta("liangshan_rts_court",false))
	defense=fort and level in ["skirmish","custom_defense"]
	for line in chart.get_meta("campaign_wall_segments",[]):
		if line.size()<2:
			continue
		for j in range(1,line.size()):
			var p:=Vector2(line[j-1])
			var q:=Vector2(line[j])
			var steps:=maxi(1,roundi(p.distance_to(q)))
			for i in range(steps+1):
				var cell:=Vector2i(p.lerp(q,float(i)/steps).round())
				if terrain(cell)==T.CLIFF:
					walls[cell]=absf(p.x-q.x)<absf(p.y-q.y)
	if not fort and level!="level8":
		return
	for y in h:
		for x in w:
			var p:=Vector2i(x,y)
			if terrain(p)!=T.CLIFF:
				continue
			if fort and not (((x==5 or x==31) and y>=20 and y<=44) or ((y==20 or y==44) and x>=5 and x<=31)):
				continue
			var along:=int(terrain(p+Vector2i.LEFT)==T.CLIFF)+int(terrain(p+Vector2i.RIGHT)==T.CLIFF)
			var across:=int(terrain(p+Vector2i.UP)==T.CLIFF)+int(terrain(p+Vector2i.DOWN)==T.CLIFF)
			walls[p]=across>along

func _fields(chart) -> void:
	network=Image.create(w,h,false,Image.FORMAT_RGBA8)
	soil=Image.create(w,h,false,Image.FORMAT_RGBA8)
	marks=Image.create(w,h,false,Image.FORMAT_RGBA8)
	marks.fill(Color(0,0,0,0))
	counts.resize(15)
	var first:=true
	for z in h:
		for x in w:
			var t:=grid[z*w+x]
			counts[t]+=1
			if t==T.WATER:
				if first:
					reflective_zone=Rect2(Vector2(x,z)*2.,Vector2(2,2))
					first=false
				else:
					reflective_zone=reflective_zone.expand(Vector2(x,z)*2.).expand(Vector2(x+1,z+1)*2.)
			network.set_pixel(x,z,Color(float(t==T.ROAD),float(t==T.PLAZA or t==T.TOWN or (t==T.HALL and (theme=="town" or defense))),
				float(t==T.FIELD),float(t==T.FOREST)))
			soil.set_pixel(x,z,Color(1. if t in [T.MARSH,T.REEDS] else (.48 if t==T.SHORE else .0),
				float(t==T.CLIFF and not walls.has(Vector2i(x,z)) and level!="level3"),
				float(t==T.DRYHILL),float(t==T.PLAZA)))
	humid=counts[T.WATER]>0
	for decor in chart.decor:
		if decor.size()<4 or decor[0]!="campaign_environment_overlay":
			continue
		var cell:=Vector2i(decor[1])
		if terrain(cell)<0:
			continue
		var route:=String(decor[3])
		var a:=marks.get_pixelv(cell)
		if "wheel" in route or "cart" in route or "foot" in route:
			a.r=1.
		elif "mud" in route or "wet" in route or "ditch" in route:
			a.g=1.
		elif "slab" in route or "brick" in route or "stones" in route or "gravel" in route:
			a.b=1.
		else:
			a.a=1.
		marks.set_pixelv(cell,a)

func _cell_lift(c:Vector2i,t:int,rock:float,shore:float) -> float:
	var p:=center(c)
	var broad:=noise.get_noise_2dv(p*.37)
	var small:=noise.get_noise_2dv(p*1.14)
	var height:=.813+.221*broad+.087*small
	match t:
		T.WATER:
			return -.443+.214*shore+.109*small
		T.DOCK:
			return BOARD
		T.SHORE:
			return .207+.061*small
		T.MARSH:
			return .134+.036*small
		T.REEDS:
			if theme=="marsh" and level!="level6" or level=="level4":
				return .171+.043*broad+.022*small
			height=.711+.092*broad
		T.CLIFF:
			if walls.has(c) or level=="level3":
				height=.80 if level!="level3" else 1.17
			else:
				var mass:=minf(10.,maxf(.0,-rock))
				height+=mass*(.551+.442*broad)+.731+.263*small
		T.FOREST:
			height+=.26+.28*broad+.118*small
		T.DRYHILL:
			height+=.06+.237*broad
		T.HALL,T.PLAZA,T.TOWN:
			height=.797+.021*broad
		T.ROAD:
			height=.756+.128*broad+.031*small
		T.FIELD,T.PLAIN:
			height=.777+.092*broad+.048*small
	if fort and c.x>=5 and c.x<=31 and c.y>=20 and c.y<=44:
		height=lerpf(height,.8,.87)
	return lerpf(.298+.034*small,height,smoothstep(.1,4.1,shore))

func _hummocks() -> void:
	# Concentrating a forest's extra lift at a one-metre grid vertex used
	# to make the raised edges of reed beds look like sharp terraces. Soften
	# their slopes on the dry side. Leave cliffs, walls and the courtyard alone.
	var low:=bed.duplicate()
	var m:=size.x
	for z in range(1,size.y-1):
		for x in range(1,size.x-1):
			var k:=z*m+x
			low[k]=(bed[k-1]+2.*bed[k]+bed[k+1])*.25
	for z in range(2,size.y-2):
		for x in range(2,size.x-2):
			if x>=8 and x<=66 and z>=38 and z<=92:continue
			var k:=z*m+x
			if coast[k]<3.732:continue
			var t:=at_m(Vector2(x,z))
			if t==T.CLIFF or t==T.DOCK:continue
			var soft:=(low[k-2*m]+4.*low[k-m]+6.*low[k]+4.*low[k+m]+low[k+2*m])*.0625
			var fade:=smoothstep(3.732,5.24,coast[k])
			bed[k]=lerpf(bed[k],soft,fade*.846)
			heights[k]=bed[k]

func _lagoon() -> void:
	# Round the defense basin and the chapter-five waterfront. Blur a signed distance,
	# never heights, occupied cells or movement masks. A 9-tap binomial
	# across one logical cell preserves narrow spits and boat channels.
	const WEIGHTS:=[1.,8.,28.,56.,70.,56.,28.,8.,1.]
	var band:=PackedFloat32Array()
	band.resize(coast.size())
	for z in size.y:
		for x in size.x:
			var total:=.0
			for j in 9:
				total+=coast[z*size.x+clampi(x+j-4,0,size.x-1)]*float(WEIGHTS[j])
			band[z*size.x+x]=total/256.
	for z in size.y:
		for x in size.x:
			var k:=x+z*size.x
			var before:=coast[k]
			if absf(before)>3.67 or heights[k]!=bed[k]:continue
			# 留住第五幕码头、寨墙和城门底座。纵深不改航道中心和陆队通行面。
			if not defense:
				var tile:=Vector2i(x>>1,z>>1)
				if terrain(tile) in [T.DOCK,T.CLIFF,T.HALL] or walls.has(tile):continue
			var total:=.0
			for j in 9:
				total+=band[clampi(z+j-4,0,size.y-1)*size.x+x]*float(WEIGHTS[j])
			var p:=Vector2(x,z)
			var tide:=total/256.
			# Local inlets and low sand ridges break long straight runs.
			var swell:=noise.get_noise_2dv(p*.681+Vector2(35.,-51.))
			var seam:=noise.get_noise_2dv(p*1.923)
			var grain:=noise.get_noise_2dv(p*3.796)
			if not defense:
				tide+=.839*swell+.322*seam+.107*grain
			else:
				tide+=.657*swell+.179*seam+.061*grain
			tide=clampf(tide,before-.812,before+.812)
			# Exact centres must remain on their authored side. Clamp over
			# a band so isolated cells do not leave spikes in the depth mesh.
			if before>.0:tide=maxf(tide,.414*before)
			elif before<.0:tide=minf(tide,.467*before)
			var wet:=tide<.0
			var slope:=(.341 if wet else .223)+.042*seam+.031*grain
			var beach:=tide*slope
			var inland:=smoothstep(.813,3.649,absf(before)) if not wet else smoothstep(.883,2.813,absf(before))
			var level_m:=lerpf(beach,bed[k],inland)
			if x%2==1 and z%2==1:
				level_m=minf(level_m,-.141) if wet else maxf(.097,level_m)
			# 第五幕沿用原水深分区抽签，避免只改一个湾就把远处松林与荷丛也重排。
			if defense or absf(before)<.843:coast[k]=lerpf(tide,before,inland)
			heights[k]=level_m
			bed[k]=level_m

func _surface(chart) -> void:
	var wet:=_signed_distance(T.WATER)
	var roads:=_signed_distance(T.ROAD)
	var cliffs:=_signed_distance(T.CLIFF)
	var lifts:=PackedFloat32Array()
	lifts.resize(grid.size())
	for y in h:
		for x in w:
			var i:=y*w+x
			lifts[i]=_cell_lift(Vector2i(x,y),grid[i],cliffs[i],wet[i])
	var n:=size.x*size.y
	heights.resize(n)
	bed.resize(n)
	tracks.resize(n)
	coast.resize(n)
	root_shade.resize(n)
	root_shade.fill(1.)
	var bath:=PackedByteArray()
	bath.resize(n)
	for z in size.y:
		var top:=maxi(0,(z-1)>>1)*w
		var bottom:=mini(h-1,z>>1)*w
		for x in size.x:
			var left:=maxi(0,(x-1)>>1)
			var right:=mini(w-1,x>>1)
			var a:=top+left
			var b:=top+right
			var c:=bottom+left
			var d:=bottom+right
			var index:=x+z*size.x
			var p:=Vector2(x,z)
			var value:=(lifts[a]+lifts[b]+lifts[c]+lifts[d])*.25
			var water:=(wet[a]+wet[b]+wet[c]+wet[d])*.25
			var margin:=(roads[a]+roads[b]+roads[c]+roads[d])*.25
			var micro:=noise.get_noise_2dv(p*3.11)
			var deck:=grid[a]==T.DOCK or grid[b]==T.DOCK or grid[c]==T.DOCK or grid[d]==T.DOCK
			var authored:=float(chart.height_at(p*SCALE))/SCALE
			value+=authored*smoothstep(-.2,1.55,water)
			value+=micro*lerpf(.011,.049,smoothstep(-1.,1.7,margin))
			if absf(water)<.64 and humid:
				value=clampf(value,-.091,.093)+.154*micro
			if deck:
				value=BOARD
			heights[index]=value
			bed[index]=value
			if deck:
				var inland:=false
				for cell in [a,b,c,d]:
					if grid[cell]!=T.DOCK and grid[cell]!=T.WATER:
						inland=true
				bed[index]=BOARD-.038 if inland else -.649
			tracks[index]=clampf(margin,-6.,6.)
			coast[index]=water
	if defense and humid:
		_lagoon()
		_hummocks()
	elif level=="level5" and humid and not editable:
		_lagoon()
	for index in n:
		bath[index]=clampi(roundi(-bed[index]*102.),0,255)
	depth=ImageTexture.create_from_image(Image.create_from_data(size.x,size.y,false,Image.FORMAT_R8,bath))

func setup(chart,level_id:String) -> void:
	w=chart.w
	h=chart.h
	grid=chart.grid.duplicate()
	assert(w>0 and h>0 and grid.size()==w*h)
	size=Vector2i(w*2+1,h*2+1)
	extent=Vector2(w*2,h*2)
	level=level_id
	theme=chart.theme
	if editable:
		# A board inscription casts no shadow. Preserve the same ground transfer when
		# only the wording changes, including the automatic orientation sentinel.
		var shapes:Array=[]
		for record:Array in chart.decor:
			if record.size()>4 and record[0] in ["placard","notice_post"]:
				shapes.append(record.slice(0,3 if float(record[3])<.0 else 4))
			else:shapes.append(record)
		editable_signature=JSON.stringify([theme,shapes],"",true,true).sha256_text()
	salt=level.hash()&0x7fffffff
	noise.seed=salt
	noise.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency=.131
	noise.fractal_octaves=4
	_fortifications(chart)
	_fields(chart)
	if chart.has_meta("exercise_shore"):
		exercise_shore=chart.get_meta("exercise_shore")
		_original_shore()
	else:
		_surface(chart)
	# 战役只细分战场以外的山麓。内圈沿用各幕既有表面、桥高与通行格。
	var campaign_rim:=not defense and (editable or level in ["level1","level2","level3","level4","level5","level6","level7","level8"]) and not DesktopHost.mobile
	if ((defense and humid) or campaign_rim) and not exercise_shore:
		outer=ShoreHills.new()
		outer.setup(extent,salt,RIM,coast,size)
		if campaign_rim:outer.campaign(level,theme)
		strips=ShoreHills.STRIPS

func _original_shore()->void:
	var samples:=size.x*size.y
	heights=exercise_shore.surface.duplicate()
	bed=heights.duplicate()
	tracks=exercise_shore.roads.duplicate()
	coast=exercise_shore.shore.duplicate()
	root_shade.resize(samples)
	root_shade.fill(1.)
	for cell in exercise_shore.woods:
		shadow(exercise_shore.meters(cell),1.4,.32)
	var depth_data:=PackedByteArray()
	depth_data.resize(samples)
	for i in samples:
		depth_data[i]=clampi(roundi(-bed[i]*102.),0,255)
	depth=ImageTexture.create_from_image(Image.create_from_data(size.x,size.y,false,Image.FORMAT_R8,depth_data))

func _axis(x:int,length:int,span:float) -> float:
	var k:=maxi(-x,x-length+1)
	if k<=0:
		return float(x)
	var d:=k+float(k*k)*span
	if outer and k>1:d=outer.distances[k]
	return -d if x<0 else length-1+d

func apron(side:int,along:int,strip:int) -> Vector3:
	# Put distant props on the same irregular vertices as the valley's outer mesh.
	var horizontal:=side%2==0
	var length:=size.x if horizontal else size.y
	var span:=size.y if horizontal else size.x
	var i:=-strip if side<2 else span-1+strip
	var lateral:=clampi(along,0,length-1)
	var offset:=_axis(i,span,maxf(.184,extent.length()*.00127))
	var p:=Vector2(lateral,offset) if horizontal else Vector2(offset,lateral)
	var edge:=p.clamp(Vector2.ZERO,extent)
	var index:=roundi(edge.x)+roundi(edge.y)*size.x
	return Vector3(p.x,_outskirts(p,index,p.distance_to(edge)),p.y)

func _outskirts(p:Vector2,k:int,distance:float) -> float:
	if outer and distance>outer.distances[1]+.001:
		return outer.height(p,distance,coast[k],bed[k])
	# Carry a dry ridge into the background when the edge cell is land.
	# Clamped bathymetry beyond a land cell is zero. Submerging that entire
	# border would create a rectangular strip of white surf behind the town.
	var n:=noise.get_noise_2dv(p*.411)
	var broad:=noise.get_noise_2dv(p*.149)
	var lean:=smoothstep(6.,36.,distance)
	var ridge:=1.409+.764*n+(.726+.563*broad)*lean*(7.757+4.86*n+3.927*broad)
	if humid:
		var edge:=coast[k]
		var grain:=minf(4.739,distance*.457)
		var skew:=Vector2(n,broad)*grain
		var water:=sample(coast,p.clamp(Vector2.ZERO,extent)+skew)
		# The open lake continues naturally beyond deep-water edge samples.
		var shoreline:=lerpf(edge,water,.29)+n*minf(distance*.07,1.668)
		if edge<=.0:
			ridge=lerpf(-2.649,ridge,smoothstep(-2.691,.732,shoreline+.713*lean))
		elif edge<3.74:
			ridge=lerpf(.154,ridge,smoothstep(-.179,2.67,shoreline))
	return lerpf(bed[k],ridge,smoothstep(.0,8.621,distance))

func _exercise_masks() -> Image:
	if level!="wind_exercise" or not exercise_shore or DesktopHost.mobile or not course.is_empty():
		return null
	# Check the finished maps, including restored boards. Only combine channels
	# that share both the grid and the UVs. Keep the original RGBA8 samples.
	for value in marks.get_data():
		if value!=0:return null
	var data:=network.get_data()
	var cover:=soil.get_data()
	for i in range(0,data.size(),4):
		if data[i+2]!=0 or data[i+3]!=0 or cover[i+2]!=0 or data[i+1]!=cover[i+3]:
			return null
		data[i+2]=cover[i]
		data[i+3]=cover[i+1]
	return Image.create_from_data(w,h,false,Image.FORMAT_RGBA8,data)

func _basin_depth(pos:PackedVector3Array,width:int,rows:int) -> ImageTexture:
	# The outer banks are non-uniform strips beyond the playable grid.
	# Rasterise their actual triangles once, keeping the original depth
	# map (used by buildings, boats and the other campaigns) unchanged.
	var pixels:=size+Vector2i.ONE*(BASIN_MARGIN*2)
	var data:=PackedByteArray()
	data.resize(pixels.x*pixels.y)
	var columns:=PackedInt32Array()
	var weights:=PackedFloat32Array()
	columns.resize(pixels.x)
	weights.resize(pixels.x)
	var col:=0
	for x in pixels.x:
		var px:=float(x-BASIN_MARGIN)
		while col<width-2 and pos[col+1].x<=px:col+=1
		columns[x]=col
		weights[x]=clampf((px-pos[col].x)/(pos[col+1].x-pos[col].x),0.,1.)
	var row:=0
	for z in pixels.y:
		var pz:=float(z-BASIN_MARGIN)
		while row<rows-2 and pos[(row+1)*width].z<=pz:row+=1
		var top:=row*width
		var b:=clampf((pz-pos[top].z)/(pos[top+width].z-pos[top].z),0.,1.)
		for x in pixels.x:
			var i:=top+columns[x]
			var a:=weights[x]
			var y:=pos[i].y
			if a+b>1.:
				y=pos[i+1].y*(1.-b)+pos[i+width].y*(1.-a)+pos[i+width+1].y*(a+b-1.)
			elif a+b>0.:
				y=y*(1.-a-b)+pos[i+1].y*a+pos[i+width].y*b
			# Signed R8, -3 m through +0.75 m. Filtering across the waterline
			# must preserve dry elevations to find where the swash ends.
			data[z*pixels.x+x]=clampi(roundi(51.-68.*y),0,255)
	return ImageTexture.create_from_image(Image.create_from_data(pixels.x,pixels.y,false,Image.FORMAT_R8,data))

func mesh(fog:Texture2D) -> MeshInstance3D:
	# Non-uniform outside strips keep the far valley continuous without increasing
	# the vertex count of the playable rectangle.
	var width:=size.x+2*strips
	var rows:=size.y+2*strips
	var pos:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var road_shade:=PackedVector2Array()
	var lane:=PackedVector2Array()
	var habitat:=PackedVector2Array()
	if not tufts91.is_empty():habitat.resize(width*rows)
	var fringes:=PackedColorArray()
	if not course.is_empty():
		lane.resize(width*rows)
		fringes.resize(width*rows)
	var indices:=PackedInt32Array()
	pos.resize(width*rows)
	normals.resize(width*rows)
	road_shade.resize(width*rows)
	indices.resize((width-1)*(rows-1)*6)
	var padding:=maxf(.184,extent.length()*.00127)
	for row in rows:
		for col in width:
			var x:=col-strips
			var z:=row-strips
			var i:=col+row*width
			var k:=clampi(x,0,size.x-1)+clampi(z,0,size.y-1)*size.x
			var p:=Vector2(_axis(x,size.x,padding),_axis(z,size.y,padding))
			var rim:=p.distance_to(p.clamp(Vector2.ZERO,extent))
			var height:=bed[k]
			if rim>0.:
				height=_outskirts(p,k,rim)
			pos[i]=Vector3(p.x,height,p.y)
			if not lane.is_empty():
				lane[i]=Vector2(lerpf(course[k].x,5.,smoothstep(.0,8.,rim)),course[k].y)
				var shore:=coast[k]+rim
				if outer and rim>2.:
					# The new bank can be several strips out from a deep edge.
					shore=lerpf(shore,height*4.1,smoothstep(2.,5.,rim))
				var cover:=Vector3.ZERO if verge84.is_empty() else verge84[k]*(1.-smoothstep(.0,2.5,rim))
				fringes[i]=Color(clampf(.5+.102*shore,.0,1.),cover.x,cover.y,1.-cover.z)
			elif not habitat.is_empty():
				habitat[i]=tufts91[k]*(1.-smoothstep(.0,2.5,rim))
			road_shade[i]=Vector2(lerpf(tracks[k],4.,smoothstep(.0,5.,rim)),root_shade[k])
			if row<rows-1 and col<width-1:
				var offset:=(row*(width-1)+col)*6
				indices[offset]=i
				indices[offset+1]=i+1
				indices[offset+2]=i+width
				indices[offset+3]=i+1
				indices[offset+4]=i+1+width
				indices[offset+5]=i+width
	if humid and (defense or outer!=null):
		basin_depth=_basin_depth(pos,width,rows)
	if humid and (defense or basin.dry_only or (exercise_shore!=null and not DesktopHost.mobile)):
		basin.build(pos,width,rows,Vector2i(w,h))
	for z in rows:
		for x in width:
			var i:=x+width*z
			var dz:=pos[mini(z+1,rows-1)*width+x]-pos[maxi(z-1,0)*width+x]
			var dx:=pos[mini(x+1,width-1)+z*width]-pos[maxi(x-1,0)+z*width]
			normals[i]=dz.cross(dx).normalized()
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=pos
	arrays[Mesh.ARRAY_NORMAL]=normals
	if not lane.is_empty():
		arrays[Mesh.ARRAY_TEX_UV]=lane
		arrays[Mesh.ARRAY_COLOR]=fringes
	elif not habitat.is_empty():
		arrays[Mesh.ARRAY_TEX_UV]=habitat
	arrays[Mesh.ARRAY_TEX_UV2]=road_shade
	arrays[Mesh.ARRAY_INDEX]=indices
	var model:=ArrayMesh.new()
	model.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	# Keep the optional, zoom-dependent terrain occlusion buffer on Vulkan.
	# D3D12 camera cuts can lose the device after a near/far transition.
	# The ordinary depth test, terrain mesh and shadow casters stay identical.
	if defense and not DesktopHost.mobile and DisplayServer.get_name()!="headless" and \
			RenderingServer.get_current_rendering_method()=="forward_plus" and RenderingServer.get_current_rendering_driver_name()=="vulkan":
		# Preserve the actual diagonal and the irregular strip around the lake.
		# Pass the CPU arrays directly, before the temporary data goes away.
		hill_shape=ArrayOccluder3D.new()
		hill_shape.set_arrays(pos,indices)
	material=ShaderMaterial.new()
	var combined:=_exercise_masks()
	material.shader=Chart.landscape(level,editable,not lane.is_empty(),combined!=null)
	material.set_shader_parameter("extent",extent)
	baked_ambient=preload("res://chronicle/terrain/valley_light.gd").bind(self)
	material.set_shader_parameter("defense",not lane.is_empty())
	material.set_shader_parameter("seedbed91",not habitat.is_empty())
	material.set_shader_parameter("riverside91",level=="level2" and not editable)
	material.set_shader_parameter("fen93",level=="level4" and not editable)
	material.set_shader_parameter("sight",fog)
	if combined:
		material.set_shader_parameter("exercise_masks",true)
		material.set_shader_parameter("routes",ImageTexture.create_from_image(combined))
	else:
		material.set_shader_parameter("routes",ImageTexture.create_from_image(network))
		material.set_shader_parameter("cover",ImageTexture.create_from_image(soil))
		material.set_shader_parameter("details",ImageTexture.create_from_image(marks))
	material.set_shader_parameter("silt",preload("res://materials/earth/silt.png"))
	material.set_shader_parameter("thatch",preload("res://materials/earth/thatch.png"))
	material.set_shader_parameter("shale",preload("res://materials/earth/shale.png"))
	preload("res://chronicle/terrain/ground126.gd").apply(material)
	material.set_shader_parameter("grain",preload("res://materials/hill_grain.png"))
	material.set_shader_parameter("arid",1. if level=="level1" else (.31 if level=="level4" else 0.))
	material.set_shader_parameter("wooded",1. if level=="level6" else 0.)
	var result:=MeshInstance3D.new()
	result.name="山川与街衢"
	result.mesh=model
	result.material_override=material
	result.layers=2
	if (defense or basin.dry_only) and not DesktopHost.mobile and (width-1)*(rows-1)>6000:
		if DisplayServer.get_name()!="headless" and RenderingServer.get_current_rendering_method()=="forward_plus" and not Engine.get_main_loop().has_meta(&"bake_valley80"):
			preload("res://chronicle/terrain/ground_depth87.gd").split_shadows(result,pos,normals,width,rows)
	return result
