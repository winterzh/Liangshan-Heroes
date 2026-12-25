extends RefCounted
## Local scenic library for the two city acts. No tile, building, navigation,
## fog, mission, save data or visibility state in the chart is ever written.
const Land=preload("res://chronicle/terrain/landform.gd")
const Street=preload("res://chronicle/terrain/riverstreet93.gd")
const Kit=preload("res://chronicle/terrain/atelier.gd")
const T=Land.T
const DOOR:=Vector2i(19,20)
const WICKET:=Vector2i(33,39)
const GAOL:=Vector2i(17,16)
const LIGHT_LINES:={
	Vector2i(27,12):Vector2i(23,10),
	Vector2i(33,20):Vector2i(37,15),
	Vector2i(27,27):Vector2i(23,31),
	Vector2i(34,33):Vector2i(38,30)
}
const SHOPS:={
	Vector2i(11,10):"SilkHouse",Vector2i(23,10):"TeaHouse",Vector2i(45,11):"CourtHome",
	Vector2i(45,23):"SilkHouse",Vector2i(13,27):"TeaHouse",Vector2i(23,31):"CourtHome",
	Vector2i(38,30):"TeaHouse"
}
const HINGE:=1.194
const SIGNAL_OFFSET:=Vector3(0.,7.588,.821)
var land:Land
var town
var source:WeakRef
var live_gate:=false
var northern:=false
var parcels:Dictionary={}
var sites:Dictionary={}
var chains:Array=[]
var annexes:Array=[]

func prepare(host,chart) -> void:
	town=host
	land=host.land
	northern=land.level=="level8"
	# Each act gets its own Landscape. These keys shadow only local defaults.
	# Stage, Sanctum, Gate and Leaf retain the existing actor's local sockets.
	host.geo.load_library("landmarks/shops")
	host.geo.load_library("landmarks/daming" if northern else "landmarks/river")
	if northern and chart.has_method("is_dynamic_blocked"):
		source=weakref(chart)
		live_gate=chart.is_dynamic_blocked(DOOR) or chart.is_dynamic_blocked(WICKET)

func admitted() -> bool:
	# The authoritative footprint opens on admission. Story "open" may arrive
	# later, when the hostages are freed. Also handles restoring either interval.
	if not source:return false
	var chart=source.get_ref()
	if not is_instance_valid(chart):return false
	if not live_gate:live_gate=chart.is_dynamic_blocked(WICKET) or chart.is_dynamic_blocked(DOOR)
	return live_gate and not chart.is_dynamic_blocked(DOOR)

func wall(c:Vector2i,p:Vector3,yaw:float) -> bool:
	if not northern:return false
	var court:=c.x>=15 and c.x<=21 and c.y>=13 and c.y<=20
	var module:="GaolWall" if court else "CityWall"
	var width:=1.002
	if court and c.y==DOOR.y and absi(c.x-DOOR.x)==1:
		# End the return before the hinges, instead of laying the wall
		# through the moving leaves on a one-cell-wide entrance.
		width=.847
		p.x+=signi(c.x-DOOR.x)*.154
	town.geo.place(module,p,1.,yaw,Vector3(width,1.,1.))
	return true

func _claim(c:Vector2i) -> void:
	parcels[c]=true
	town._reserve(c,0)

func building(c:Vector2i,key:String,p:Vector3) -> bool:
	var kind:=""
	var yaw:float=town._face(c)
	if northern:
		match key:
			"cuiyun_tower":
				kind="Cuiyun"
				yaw=.0
			"zhu_hall":
				if c!=GAOL:return false
				kind="Gaol"
				# The old point marked the southeast corner of a 2x3 HALL.
				# Its actual centre leaves (18,16), (19,16) and (19,15) clear.
				p=land.position(land.center(c)-Vector2(1.,2.))
				yaw=PI*.5
			"daming_shop_house":
				kind=SHOPS.get(c,"CourtHome")
			_:return false
	else:
		if key=="zhu_hall":
			kind="Yamen"
			yaw=.0
		elif key=="town_house":
			var row:=(c.x*7+c.y*5)%6
			kind=["CourtHome","TeaHouse","SilkHouse","CourtHome","TeaHouse","SilkHouse"][row]
			if c==Vector2i(15,15) or c==Vector2i(40,19):kind="TeaHouse"
			if c==Vector2i(42,15) or c==Vector2i(20,16):kind="SilkHouse"
		else:
			return false
	var node:MeshInstance3D=town._part(kind,p-Vector3.UP*.018,yaw,Vector3.ONE,true)
	node.set_meta("landmark_module",kind)
	sites[c]=node
	var start:=c-Vector2i(1,2 if kind=="Gaol" else 1)
	for x in (2 if kind=="Gaol" else 3):
		for y in 3:_claim(start+Vector2i(x,y))
	land.shadow(Vector2(p.x,p.z),3.71 if kind!="Gaol" else 2.724,.489)
	match kind:
		"Cuiyun":
			town.tower=node
			town._inscribe(node,"翠 云 楼",Vector3(0.,2.683,2.734),.409)
			town._lamp(node,Vector3(.0,2.327,2.894),3.23)
			town._lamp(node,Vector3(-1.847,5.262,2.412),2.63)
		"Gaol":
			town._lamp(node,Vector3(-.84,2.073,1.93),1.73)
		"Yamen":
			town._inscribe(node,"江 州",Vector3(.0,2.788,2.219),.373)
			town._lamp(node,Vector3(.0,2.294,2.427),2.76)
		"SilkHouse","TeaHouse":
			town._inscribe(node,"绸" if kind=="SilkHouse" else "茶",Vector3(1.646,2.321,2.789),.304)
			town._lamp(node,Vector3(-.793,1.924,2.318),2.31)
		"CourtHome":
			town._lamp(node,Vector3(.142,1.527,2.35),1.852)
	return true

func jail(c:Vector2i,p:Vector3) -> bool:
	if not northern or c!=DOOR:return false
	# Brass handles project beyond the leaf. Fold each fully against its jamb
	# to keep the full two-metre logical corridor clear at chest height.
	town.gate_limit=PI*.5
	var frame:MeshInstance3D=town._part("GaolGate",p,.0,Vector3.ONE,true)
	sites[c]=frame
	for side:float in [-1.,1.]:
		town._inscribe(frame,"牢 城",Vector3(.0,2.477,side*1.003),.299,town.GOLD,PI if side<0. else .0)
		var leaf:MeshInstance3D=town._part("GaolLeaf",Vector3(side*HINGE,.0,.0),PI if side>0. else .0,Vector3.ONE,false,frame)
		town.shutters.append(leaf)
	town._lamp(frame,Vector3(-1.24,1.915,1.19),2.06)
	town._reserve(c,0)
	return true

func booth(c:Vector2i,p:Vector3,yaw:float) -> void:
	var kind:="SilkBooth" if c.y in [20,33] else "RiverBooth"
	var node:MeshInstance3D=town._part(kind,p,yaw,Vector3.ONE,true)
	sites[c]=node
	town._inscribe(node,"灯",Vector3(0.,2.366,1.259),.259)
	town._lamp(node,Vector3(.14,2.117,.615),2.188)
	land.shadow(Vector2(p.x,p.z),1.93,.309)
	town._reserve(c)

func _lantern_line(booth_mesh:MeshInstance3D,house:MeshInstance3D) -> void:
	# The existing shop rack and the corresponding roof beam carry the line.
	# All lamps hang vertically even when the roof is much higher than the rack.
	var corner:=(house.transform.affine_inverse()*booth_mesh.position).sign()
	var beam:Vector3
	match String(house.get_meta("landmark_module")):
		"Cuiyun":beam=Vector3(-2.806,6.548,2.478)
		"CourtHome":beam=Vector3(2.817*corner.x,4.052,-.619)
		_:beam=Vector3(2.449*corner.x,5.12,2.201 if corner.z>0. else -2.096)
	var end:=house.transform*beam
	var side:=(booth_mesh.transform.affine_inverse()*end).x
	var start:=booth_mesh.transform*Vector3(1.19 if side>=0. else -1.19,4.079,.783)
	var length:=start.distance_to(end)
	if length<3. or length>18.:return
	var sag:=clampf(length*.055,.362,.719)
	var n:=clampi(roundi(length/1.506),4,9)
	var cord:=Kit.new()
	var count:=0
	var prev:=Vector3.ZERO
	var low:=INF
	for j in range(1,n*4+1):
		var t:=float(j)/(n*4)
		var p:=(end-start)*t-Vector3.UP*(4.*sag*t*(1.-t))
		cord.beam(prev,p,.025,.025,Kit.TEA,Kit.CLOTH)
		prev=p
		if j%4==0 and j<n*4:
			count+=1
			var at:=start+p
			low=minf(low,at.y-land.ground(Vector2(at.x,at.z))-.742)
			town.geo.place("LotusLamp" if count%2 else "PearLamp",at,.967,float(j)*.113)
			if count==n/2:
				# A single warm pool among the hanging lanterns on each crossing.
				town._lamp(town,at-Vector3.UP*.324,2.816)
	var span:=MeshInstance3D.new()
	span.name="HangingCord"
	span.mesh=cord.finish()
	span.material_override=town.wood
	span.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	span.position=start
	town.add_child(span)
	chains.append({"from":start,"to":end,"count":count,"clearance":low})

func _vacant(c:Vector2i) -> bool:
	return not parcels.has(c) and land.terrain(c)==T.HALL

func _annex(c:Vector2i,span:Vector2i) -> void:
	var along:=span.x>=span.y
	var point:=land.center(c)+Vector2(span-Vector2i.ONE)
	var orientation:=.0 if along else PI*.5
	var center:=land.position(point)
	var whole:=span==Vector2i(3,3)
	var kind:="CourtHome" if whole else "StoreWing"
	var k:=Vector3.ONE if whole else Vector3(maxi(span.x,span.y)/3.,1.,float(mini(span.x,span.y)))
	if whole:orientation=town._face(c+Vector2i.ONE)
	if not northern and span.x*span.y==3 and Street.TABLE.has(Vector2i(point)):
		if not town.geo.library.has("SlatedYard"):town.geo.load_library("riverstreet93")
		kind="SlatedYard"
		orientation=Street.TABLE[Vector2i(point)]*PI*.5
	var node:MeshInstance3D=town._part(kind,center,orientation,k,true)
	if kind=="SlatedYard":Street.dress(node)
	node.set_meta("landmark_module",kind)
	for y in span.y:
		for x in span.x:_claim(c+Vector2i(x,y))
	land.shadow(point,3.343 if whole else 1.623,.345)
	annexes.append({"origin":c,"span":span,"node":node})

func finish() -> void:
	# Fill the otherwise invisible blocked strips left over by overlapping
	# rectangles of the authored market blocks. Never touch an open tile.
	var spare:Array[Vector2i]=[]
	for y in land.h:
		for x in land.w:
			var c:=Vector2i(x,y)
			if _vacant(c):spare.append(c)
	for shape:Vector2i in [Vector2i(3,3),Vector2i(3,2),Vector2i(2,3),Vector2i(2,2),
			Vector2i(3,1),Vector2i(1,3),Vector2i(2,1),Vector2i(1,2),Vector2i.ONE]:
		for c in spare:
			if not _vacant(c):continue
			var fits:=true
			for v in shape.y:
				for u in shape.x:
					if not _vacant(c+Vector2i(u,v)):
						fits=false
						break
				if not fits:break
			if fits:_annex(c,shape)
	if northern:
		for key:Vector2i in LIGHT_LINES:
			var target:Vector2i=LIGHT_LINES[key]
			if sites.has(key) and sites.has(target):
				_lantern_line(sites[key],sites[target])
