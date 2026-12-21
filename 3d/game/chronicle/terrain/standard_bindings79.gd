extends "res://chronicle/terrain/atelier.gd"
## Small fittings around the existing BannerPole. These belong to the same
## surface as the cloth so that visibility, wind, clouds and shadows agree.
const OXIDE:=Color("654c32")
const COPPER:=Color("a07747")
const HEMP:=Color("937046")
const SEAL:=Color("732b1d")

# Sweep a tapered cord with parallel transport, including the small loops
# around the mast. Hide both cut ends of the rigid lashings in the joints.
func _cord(path:PackedVector3Array,radii:PackedFloat32Array,dye:Color,tag:int,sides:=5) -> void:
	var rows:=[]
	var d:=(path[1]-path[0]).normalized()
	var tangent:=d.cross(Vector3.RIGHT if absf(d.x)<.8 else Vector3.UP).normalized()
	for j in path.size():
		d=(path[mini(j+1,path.size()-1)]-path[maxi(j-1,0)]).normalized()
		tangent=(tangent-d*d.dot(tangent)).normalized()
		var side:=tangent.cross(d)
		var ring:=PackedVector3Array()
		for k in sides:
			var angle:=TAU*k/sides
			ring.append(path[j]+(tangent*sin(angle)+side*cos(angle))*radii[mini(j,radii.size()-1)])
		rows.append(ring)
	grid(rows,dye,tag,true)

func _crown() -> void:
	# Two aged brass beads and embossed flutes on the old pear-shaped finial.
	turn(Vector3.ZERO,[[5.937,.078],[5.943,.099],[5.964,.103],[5.973,.092]],OXIDE,METAL,16)
	turn(Vector3.ZERO,[[6.095,.181],[6.102,.196],[6.121,.199],[6.129,.187]],OXIDE,METAL,16)
	turn(Vector3.ZERO,[[6.153,.189],[6.164,.207],[6.185,.211],[6.197,.191]],COPPER,METAL,16)
	for j in 8:
		var a:=TAU*j/8.+.14
		var axis:=Vector3(sin(a),0.,cos(a))
		var points_up:=PackedVector3Array()
		for p:Vector2 in [Vector2(6.178,.199),Vector2(6.204,.195),Vector2(6.281,.121),Vector2(6.326,.094)]:
			points_up.append(Vector3.UP*p.x+axis*p.y)
		_cord(points_up,PackedFloat32Array([.011,.016,.009,.003]),COPPER,METAL)
	for sign_x:float in [-1.,1.]:
		var end:=Vector3(-.252 if sign_x<0. else 1.527,5.838,0.)
		var cut:=PackedVector3Array()
		for dx:float in [-.096,-.087,-.028,.016,.035,.043]:
			cut.append(end+Vector3.RIGHT*(sign_x*dx))
		_cord(cut,PackedFloat32Array([.041,.059,.056,.063,.042,.001]),OXIDE,METAL,10)
		# Crossed lashings underneath the horizontal spar.
		var tie:=PackedVector3Array([Vector3(-.095,5.893,sign_x*.041),Vector3(-.061,5.873,sign_x*.119),
			Vector3(.049,5.799,sign_x*.122),Vector3(.092,5.762,sign_x*.06),Vector3(.059,5.733,0.)])
		_cord(tie,PackedFloat32Array([.015]),HEMP,CLOTH,6)

func _brackets() -> void:
	# Iron join strips and peened pins bridge each pair of the old hoops.
	# Keep these on the front and back, clear of the cloth on the right.
	for y:float in [.917,2.807,5.475]:
		var reach:=.143 if y<2. else (.207 if y<4. else .152)
		var r:=.119 if y<2. else .097
		for s:float in [-1.,1.]:
			var middle:=Vector3(.0,y+.049+reach*.5,s*r)
			block(middle,Vector3(.066,reach+.056,.014),OXIDE,METAL)
			for j:float in [-1.,1.]:
				var at:=middle+Vector3.UP*(j*reach*.5)
				var rivet:=PackedVector3Array([at,at+Vector3.BACK*(.012*s),at+Vector3.BACK*(.027*s)])
				_cord(rivet,PackedFloat32Array([.017,.021,.002]),COPPER,METAL,7)
	# Wind the halyard around the upper neck. The knot and short cut end
	# are on the outer side, well away from the loose flag.
	var winding:=PackedVector3Array()
	for i in 37:
		var a:=i*TAU/12.-1.57
		winding.append(Vector3(.079*sin(a),5.726+.065*i/36.,.079*cos(a)))
	_cord(winding,PackedFloat32Array([.012]),HEMP,CLOTH)
	_cord(PackedVector3Array([Vector3(-.071,5.773,.0),Vector3(-.111,5.748,.05),Vector3(-.128,5.683,.054),
		Vector3(-.119,5.616,.032),Vector3(-.104,5.551,.048)]),PackedFloat32Array([.014,.017,.012,.011,.002]),HEMP,CLOTH)

func _pendants() -> void:
	# The solid tassel is the inner bundle. The top of each strand enters
	# the tie at the neck. Flex only its loose end below the solid core.
	for s:float in [-1.,1.]:
		var x:=.629+s*.894
		turn(Vector3(x,5.437,.0),[[.002,.055],[.009,.062],[.024,.061],[.031,.055]],OXIDE,METAL,10)
		for i in 11:
			var a:=TAU*i/11.+.22*s
			var axis:=Vector3(sin(a),.0,cos(a))
			var at:=Vector3(x,5.142,.0)
			var span:=.103+.044*cos(4.87*i+1.116*s)+.021*sin(2.31*i)
			var side:=Vector3.RIGHT*(s*.019)
			var ends:=PackedVector3Array([at+axis*.049+Vector3.UP*.303,
				at+axis*.044+Vector3.UP*.256,at+axis*.071+Vector3.UP*.051,
				at+axis*.077,at+axis*.074+side*.35-Vector3.UP*span*.56,at+axis*.072+side-Vector3.UP*span])
			var dye:=HEMP if i==2 or i==8 else SEAL*(.911+.134*sin(3.3*i+s))
			_cord(ends,PackedFloat32Array([.009,.009,.008,.008,.006,.001]),dye,CLOTH,4)

func attach(buffers:Array) -> void:
	_crown()
	_brackets()
	_pendants()
	var vertices:PackedVector3Array=buffers[Mesh.ARRAY_VERTEX]
	var dirs:PackedVector3Array=buffers[Mesh.ARRAY_NORMAL]
	var uv:PackedVector2Array=buffers[Mesh.ARRAY_TEX_UV]
	var uv2:PackedVector2Array=buffers[Mesh.ARRAY_TEX_UV2]
	var indices:PackedInt32Array=buffers[Mesh.ARRAY_INDEX]
	var start:=vertices.size()
	var color:=PackedColorArray()
	color.resize(start)
	color.fill(Color.WHITE)
	color.append_array(colors)
	vertices.append_array(points)
	dirs.append_array(normals)
	for j in points.size():
		# UV2.x identifies ordinary cloth, streamers, rope and bronze.
		# UV2.y marks how far a tassel projects below its fixed bundle.
		var p:=points[j]
		var bronze:=floori(tags[j].x)==METAL
		var loose:=clampf((5.142-p.y)/.17,0.,1.) if not bronze and p.y<5.2 else .0
		uv.append(Vector2(p.x+.71*p.z,p.y))
		uv2.append(Vector2(3. if bronze else 2.,loose))
	for index in faces:
		indices.append(start+index)
	buffers[Mesh.ARRAY_VERTEX]=vertices
	buffers[Mesh.ARRAY_NORMAL]=dirs
	buffers[Mesh.ARRAY_TEX_UV]=uv
	buffers[Mesh.ARRAY_TEX_UV2]=uv2
	buffers[Mesh.ARRAY_COLOR]=color
	buffers[Mesh.ARRAY_INDEX]=indices
