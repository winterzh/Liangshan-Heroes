extends RefCounted
## 小件跟随建筑原点和局部朝向，保持出兵口、道路和建造范围。
## 仅给有足够纵深的背檐补上相应工种的器物，水面和陡坡留空。
const T=preload("res://chronicle/terrain/landform.gd").T
const FILE:="eaves91"
const SEATS:={"level2":"Wayside","level3":"Targets","level4":"Targets","level5":"Fisher","level8":"Wayside","skirmish":"Targets"}


static func mount(site)->void:
	var region=site.chart
	var field=region.field
	if not field or field.editable or not SEATS.has(field.level):return
	if site.key not in ["hall","barracks"]:return
	var role:String=SEATS[field.level]
	var hall:bool=site.key=="hall"
	var house:MeshInstance3D=site.house
	var variant:bool=site.unit.faction==0
	var where:=Vector3.ZERO
	if hall:
		if not field.defense:
			preload("res://chronicle/terrain/courtyard79.gd").mount(house,region)
			if variant:
				preload("res://chronicle/terrain/armstand79.gd").mount(house,region)
		where=Vector3(-1.131 if variant else .992,.0,-3.272)
		if not variant:role="Targets" if role=="Wayside" else "Wayside"
		if field.level=="level3":role="Wayside" if variant else "Targets"
		if field.level=="level4" and variant:role="Targets"
		if field.defense:role="Wayside"
	else:
		where=Vector3(1.207 if variant else -1.143,.0,-3.024)
		if not variant or field.level in ["level8","level3"]:role="Targets"
		if field.level=="level4" and variant:role="Wayside"
	var root:=house.to_global(where)
	var x:=house.global_basis.x
	var z:=house.global_basis.z
	var lo:=INF
	var hi:=-INF
	for side:Vector2 in [Vector2(-1.35,-.238),Vector2(1.35,-.238),Vector2(-1.35,.173),
			Vector2(1.35,.173),Vector2.ZERO]:
		var pt:=root+x*side.x+z*side.y
		var p:=Vector2(pt.x,pt.z)
		if field.at_m(p) in [-1,T.WATER,T.DOCK,T.CLIFF]:return
		var g:float=region.ground(p)
		lo=minf(g,lo)
		hi=maxf(g,hi)
	if hi-lo>.171:return
	if not region.geo.library.has(role):region.geo.load_library(FILE)
	# Water barrels and the rear stools have legs extending below the base.
	# Match the lower support rather than leaving the uphill foot floating.
	where.y=(lerpf(lo,hi,.248)-root.y)/house.scale.y
	var fit:=MeshInstance3D.new()
	fit.name=role
	fit.mesh=region.geo.library[role]
	fit.transform=Transform3D(Basis(Vector3.UP,PI),where)
	fit.material_override=region.wood
	fit.set_instance_shader_parameter("craft80",7.)
	fit.extra_cull_margin=.113
	house.add_child(fit)
	site.carvings.append(fit)
