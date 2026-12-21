extends Node3D
## Every site is a view of a placement_report or an existing SagaUnit. It never
## creates a unit, changes the map, orders a worker, or consumes the gameplay RNG.
const BUILD=preload("res://chronicle/terrain/workshop.gdshader")
const WASH=preload("res://chronicle/terrain/rubbing.gdshader")
const STAKES:=["trap_logs","trap_pit","trap_oil"]
# Parts after the root use its local transform, just as at the built site.
# The relative size of the ghost and the building never depends on screen zoom.
const SILLS:={
	"barracks":Vector2(2.791,2.683),
	"siege_workshop":Vector2(2.794,2.921),
	"house":Vector2(2.337,2.354),
	"market":Vector2(2.227,2.228),
	"depot":Vector2(2.679,2.089),
	"arrow_tower":Vector2(1.419,1.747),
	"thunder_tower":Vector2(1.537,2.418),
	"altar_tower":Vector2(1.923,1.864),
	"caltrop_tower":Vector2(2.546,1.027)
}
const ROOTS:={
	"barracks":["Barracks",.729],
	"siege_workshop":["Barracks",.729],
	"house":["House",.795],
	"market":["FineShop",1.372],
	"depot":["Granary",1.176],
	"arrow_tower":["Tower",.926],
	"thunder_tower":["Tower",1.038],
	"altar_tower":["Sanctum",1.241],
	"caltrop_tower":["Barrier",1.271]
}
# Shape, offset, scale, yaw and importance. The last value is a drawing distance,
# where zero marks a part of the silhouette at all distances.
const PARTS:={
	"barracks":[
		["GuardDrum",Vector3(-2.884,.034,3.013),.847,.113,0.],
		["Supplies",Vector3(1.969,.013,3.07),.744,.091,55.],
		["Rig",Vector3(2.431,.051,3.71),1.04,.0,51.]
	],
	"siege_workshop":[
		["Wheelwright",Vector3.ZERO,1.,.0,0.],
		["RigWheel",Vector3(1.46,.671,3.611),1.929,PI*.45,0.],
		["RigWheel",Vector3(-2.154,.631,3.897),1.833,PI*.543,51.],
		["Timber",Vector3(-3.1,.091,2.597),1.268,1.57,43.]
	],
	"house":[
		["DryingRack",Vector3(-1.854,.023,2.772),1.,-.117,51.],
		["SmokePots",Vector3(1.859,.031,2.631),1.136,.093,39.]
	],
	"market":[
		["Barter",Vector3.ZERO,1.,.0,0.],
		["Stockyard",Vector3(.0,.0,-2.458),.861,.0,46.]
	],
	"depot":[
		["Stockyard",Vector3.ZERO,1.,.0,0.],
		["Timber",Vector3(1.877,.028,-.349),.842,PI*.5,53.]
	],
	"arrow_tower":[
		["Rig",Vector3(-1.11,.072,1.529),1.056,.0,51.],
		["Cartouche",Vector3(.0,1.816,1.231),1.,.0,56.],
		["Cartouche",Vector3(.0,1.816,-1.231),1.,PI,56.]
	],
	"thunder_tower":[
		["StormBell",Vector3(.0,.0,1.741),.893,.0,0.],
		["ThunderCrown",Vector3(.0,5.646,.0),1.,.0,0.],
		["Cartouche",Vector3(-1.231,1.816,.0),1.,-PI*.5,56.],
		["Cartouche",Vector3(1.231,1.816,.0),1.,PI*.5,56.],
		["SmokePots",Vector3(.0,.0,2.14),1.067,.0,45.]
	],
	"altar_tower":[["SpiritTable",Vector3.ZERO,1.,.0,0.]]
}
# Separate optional topwork, erected only when the building is finished.
const MASTS:={
	"barracks":[Vector3(3.994,.0,3.424),1,.867],
	"siege_workshop":[Vector3(-3.543,.0,2.713),2,.741],
	"arrow_tower":[Vector3(.0,5.225,.0),1,.525],
	"thunder_tower":[Vector3(.0,5.217,.0),2,.674],
	"altar_tower":[Vector3(-1.534,.211,-.647),2,.879],
	"caltrop_tower":[Vector3(-1.693,.797,.0),1,.683]
}
const LAMPS:={
	"barracks":Vector3(.0,2.087,3.251),
	"siege_workshop":Vector3(2.713,1.925,3.491),
	"market":Vector3(.799,1.759,.947),
	"house":Vector3(.0,1.908,2.337),
	"altar_tower":Vector3(.0,1.498,.0),
	"thunder_tower":Vector3(.0,1.829,1.72)
}
var chart
var candidate:MeshInstance3D
var support:MeshInstance3D
var offered:=""
var accepted:ShaderMaterial
var rejected:ShaderMaterial
var waiting:ShaderMaterial
var in_progress:ShaderMaterial
var scarred:ShaderMaterial
var gate_timber:ShaderMaterial
var decking:ShaderMaterial
var shade:ShaderMaterial
var clock:=-1.
var shown:=false
var report_cell:=Vector2i(-1,-1)
var crowding:=1
var warming:Array[String]=[]
var cursor:=0
var valid:=false

func _ink(hue:Color,ghost:bool) -> ShaderMaterial:
	var material:=ShaderMaterial.new()
	material.shader=WASH if ghost else BUILD
	material.set_shader_parameter("ink",hue)
	if not ghost:
		material.set_shader_parameter("sight",chart.geo.sight)
		material.set_shader_parameter("extent",chart.extent)
	return material

func setup(region) -> void:
	chart=region
	accepted=_ink(Color("6fbca4"),true)
	rejected=_ink(Color("d66c4e"),true)
	rejected.set_shader_parameter("refused",true)
	waiting=_ink(Color("ceac6f"),true)
	in_progress=_ink(Color("bc9359"),false)
	scarred=chart.hull.duplicate()
	# The two player-owned gates have zero vision, even though their health,
	# identity and damage state remain known. Shade only their own timber as
	# known. Never brighten terrain, hidden units or their effects with them.
	gate_timber=chart.hull.duplicate()
	var known:=Image.create(1,1,false,Image.FORMAT_R8)
	known.fill(Color(.784,.784,.784))
	gate_timber.set_shader_parameter("sight",ImageTexture.create_from_image(known))
	# The quay is the walkable floor. It must never be removed by the
	# optional, whole-building camera obstruction test used by tall walls.
	decking=chart.wood.duplicate()
	warming.assign(["Foundation","Worksite","StonePad","KeeperTally","StoneTask","WoodTask","JoinersTask","MendingTask"])
	for stake:String in STAKES:warming.append(stake)
	for key:String in ROOTS:
		var base:String=ROOTS[key][0]
		if not chart.geo.library.has(base) and not warming.has(base):warming.append(base)
		for entry:Array in PARTS.get(key,[]):
			if not warming.has(entry[0]):warming.append(entry[0])
	hide()

func _warm_next() -> void:
	# Warm a single shared mesh during idle frames rather than generating an
	# entire compound on the first pointer event. Kept local to this battle.
	while cursor<warming.size():
		var kind:=warming[cursor]
		cursor+=1
		if chart.geo.library.has(kind):continue
		chart.settlement._shape(kind)
		break

func _piece(kind:String,base:Node3D,p:Vector3,k:float,yaw:float) -> MeshInstance3D:
	var mesh:=MeshInstance3D.new()
	mesh.mesh=chart.settlement._shape(kind)
	mesh.name=kind
	mesh.position=p
	mesh.rotation.y=yaw
	mesh.scale=Vector3.ONE*k
	mesh.lod_bias=.54
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	base.add_child(mesh)
	return mesh

static func footing(field,key:String,p:Vector3) -> Vector4:
	# Only sample inside the occupied cells. The pad is visual and must not
	# move the logic anchor, deform the terrain or change a pathfinding tile.
	if key not in SILLS:return Vector4.ZERO
	var footprint:Vector2=SILLS[key]
	var low:=p.y
	var high:=p.y
	for z in range(-2,3):
		for x in range(-2,3):
			if absi(x)<2 and absi(z)<2:continue
			var at:=Vector2(p.x,p.z)+Vector2(x,z)*footprint*.5
			var y:float=field.ground(at)
			low=minf(low,y)
			high=maxf(high,y)
	if high-low<.146:return Vector4.ZERO
	var rise:=clampf(high-p.y-.061,.0,1.36)
	var depth:=clampf(p.y+rise-low+.174,.328,2.48)
	return Vector4(footprint.x,depth,footprint.y,rise)

static func cluster(size:int,index:int) -> Vector3:
	# Several single-use tokens can legally share a square. Arrange their
	# models inside that square while their trigger positions remain identical.
	if size<2:return Vector3(.0,1.,.0)
	var width:=ceili(sqrt(float(size)))
	var rows:=ceili(float(size)/width)
	var row:=floori(float(index)/width)
	var tally:=mini(width,size-row*width)
	var spacing:=1.826/width
	return Vector3((index%width-(tally-1)*.5)*spacing,1./width,(row-(rows-1)*.5)*spacing)

func _stake(p:Vector3) -> void:
	var layout:=cluster(crowding,crowding-1)
	var point:=Vector2(p.x+layout.x,p.z+layout.z)
	var at:Vector3=chart.field.position(point)
	var up:Vector3=chart.normal_at(point)
	var x:=up.cross(Vector3(sin(-.22),.0,cos(-.22))).normalized()
	candidate.basis=Basis(x,up,x.cross(up)).scaled_local(Vector3(layout.y,.683+.317*layout.y,layout.y))
	candidate.position=at-position
	candidate.position.y=maxf(.0,at.y)-position.y

func _place(p:Vector3,key:String) -> void:
	var data:=footing(chart.field,key,p)
	position=p+Vector3.UP*data.w
	position.y=maxf(.0,position.y)
	if key in STAKES:_stake(p)
	if data.y>.0:
		if not support:support=_piece("StonePad",self,Vector3.ZERO,1.,.0)
		support.scale=Vector3(data.x,data.y,data.z)
		support.show()
		support.material_override=shade
	elif support:
		support.hide()

func _change(key:String) -> void:
	if candidate:
		candidate.free()
	shade=null
	offered=key
	if key in STAKES:
		candidate=_piece(key,self,Vector3.ZERO,1.,-.22)
		return
	var spec:Array=ROOTS[key]
	candidate=_piece(spec[0],self,Vector3.ZERO,spec[1],.0)
	for entry:Array in PARTS.get(key,[]):
		var part:=_piece(entry[0],candidate,entry[1],entry[2],entry[3])
		if entry[0]=="RigWheel":part.rotation.z=.083 if entry[1].x<.0 else -.135
	if MASTS.has(key):
		var pole:Array=MASTS[key]
		_piece("Standard",candidate,pole[0],pole[2],.0)

func sync(report:Dictionary,t:float,traps:Array) -> void:
	# The command bar, the ground footprint and this volume use the same cell
	# and validity rule. Moving onto UI immediately dismisses the volume.
	chart.settlement.defense.plots.preview(report)
	var key:String=report.get("key","")
	shown=bool(report.get("visible",false)) and (key in ROOTS or key in STAKES)
	if not shown:
		if visible:hide()
		if cursor<warming.size():_warm_next()
		return
	var cell:Vector2i=report.cell
	var updated:=key!=offered
	if updated:_change(key)
	var grouped:=1
	if key in STAKES:
		for trap:Dictionary in traps:
			if trap.owner==SagaUnit.FACTION_LIANG and trap.pos==report.pos:grouped+=1
	if updated or cell!=report_cell or grouped!=crowding:
		crowding=grouped
		_place(chart.world(report.pos),key)
		report_cell=cell
	valid=report.valid
	var tint:ShaderMaterial=accepted if valid else rejected
	if shade!=tint:
		shade=tint
		candidate.material_override=tint
		if support:support.material_override=tint
		for child:MeshInstance3D in candidate.get_children():
			child.material_override=tint
	clock=t
	shade.set_shader_parameter("phase",t)
	show()

func visibility_update(storm:float,night:float) -> void:
	for material:ShaderMaterial in [scarred,gate_timber,decking]:
		material.set_shader_parameter("rain",storm)
		material.set_shader_parameter("night",night)
	chart.sightlines.apply(gate_timber)
	chart.sightlines.apply(scarred)
	chart.sightlines.apply(in_progress)
	chart.sightlines.apply(waiting)

func retire() -> void:
	shade=null
	chart=null
	candidate=null
