extends RefCounted
## 接地阴影只在土壤材质中取样。基座来自房屋体积，不给已隐藏的目标留下标记。
## 四分之一米网格。只有可见的建筑集合或施工阶段变化时重画，不逐帧读回纹理。
const Solid = preload("res://chronicle/terrain/solid_building.gd")
const SAMPLES := 4.
var size := Vector2i.ZERO
var texture: ImageTexture
var data := PackedByteArray()
var registered := {}
var changed := false
var visits := 0
var uploads := 0

func setup(land) -> void:
	size=Vector2i(land.extent*SAMPLES)
	data.resize(size.x*size.y)
	data.fill(0)
	texture=ImageTexture.create_from_image(_map())
	land.material.set_shader_parameter("foundations",texture)


func _map() -> Image:
	return Image.create_from_data(size.x,size.y,false,Image.FORMAT_R8,data)


func include_site(id: int, site, observed: bool) -> void:
	# 镜头穿过屋檐时 Estate.blocked 只收起灯和铭牌。实体仍在，
	# 地基跟随战场视野与施工状态，避免在墙角平移时整片阴影消失。
	if not observed or site.vessel or not site.visible or site.unit._pending_build:
		return
	var natural:bool=site.natural and site.key!="gold_mine"
	var grade:=0 if natural else (1 if site.build_step>=0 else 2)
	var row:Dictionary=registered.get(id,{})
	if row.is_empty() or row.source!=site.get_instance_id() or row.grade!=grade:
		row={"source":site.get_instance_id(),"grade":grade,"stamps":_base(site,grade)}
		registered[id]=row
		changed=true
	row.visited=visits


func _base(site,grade:int) -> Array:
	var point:=Vector2(site.position.x,site.position.z)
	if grade==0:
		# 资源树与装饰树不同，采尽后其遮蔽也应立即消失。
		return [[point,Vector2(.31,.31),.0,.973,.49]]
	var stamps:=[]
	var angle:float=site.house.rotation.y
	var scale:=Vector2.ONE
	if site.has_meta("shore_scale"):scale=site.get_meta("shore_scale")
	var profile:Array=Solid.PROFILES.get("barracks" if site.key=="siege_workshop" else site.key,[])
	var density:=.47 if grade==1 else .86
	for shape:Array in profile:
		if shape[0]>.37:continue
		var offset:=Vector2.ZERO
		if shape.size()>=6:offset=Vector2(shape[4],shape[5])*scale
		var half:=Vector2(shape[2],shape[3])*scale
		stamps.append([point+offset.rotated(-angle),half,angle,clampf(half.length()*.288,.527,1.54),density])
	if stamps.is_empty():
		var box:AABB=site.house.mesh.get_aabb()
		var base:=Vector2(box.size.x*site.house.scale.x,box.size.z*site.house.scale.z)*.37
		stamps.append([point,base,angle,clampf(base.length()*.24,.487,1.44),density*.89])
	if grade==2 and site.key in ["hall","barracks"] and site.house is MeshInstance3D:
		# 案架和外檐器具沿本地轴摆放。与主建筑一起显隐、移除及避草。
		for prop:String in ["Wayside","Fisher","Targets"]:
			var fit:=site.house.get_node_or_null(prop) as MeshInstance3D
			if not fit or not fit.is_inside_tree():continue
			var leg:=fit.to_global(Vector3(0.,0.,.065))
			var ext:=Vector2(1.43*fit.global_basis.x.length(),.33*fit.global_basis.z.length())
			stamps.append([Vector2(leg.x,leg.z),ext,angle,.508,.832])
	return stamps


func _shade(point:Vector2,half:Vector2,angle:float,spread:float,strength:float) -> void:
	var c:=cos(angle)
	var s:=sin(angle)
	var radius:=Vector2(absf(c)*half.x+absf(s)*half.y,absf(s)*half.x+absf(c)*half.y)+Vector2.ONE*spread
	var start:=Vector2i(((point-radius)*SAMPLES).floor()).max(Vector2i.ZERO)
	var limit:=Vector2i(((point+radius)*SAMPLES).ceil()).min(size)
	for y in range(start.y,limit.y):
		var v:=(y+.5)/SAMPLES-point.y
		for x in range(start.x,limit.x):
			var u:=(x+.5)/SAMPLES-point.x
			var dx:=maxf(.0,absf(c*u-s*v)-half.x)
			var dz:=maxf(.0,absf(s*u+c*v)-half.y)
			var falloff:=maxf(0.,1.-sqrt(dx*dx+dz*dz)/spread)
			var k:=x+y*size.x
			data[k]=maxi(data[k],roundi(255.*strength*falloff*falloff))


func finish() -> void:
	for id:int in registered.keys():
		if registered[id].visited!=visits:
			registered.erase(id)
			changed=true
	visits+=1
	if not changed:return
	changed=false
	data.fill(0)
	for item:Dictionary in registered.values():
		for patch:Array in item.stamps:
			_shade(patch[0],patch[1],patch[2],patch[3],patch[4])
	texture.update(_map())
	uploads+=1
