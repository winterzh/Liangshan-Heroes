extends RefCounted
## Keep buildable meadow, fringe woodland and shoals free of cosmetic clipping.
## Capturing the CPU transforms before geo.finish avoids a MultiMesh readback.
## Always address the authored cell. Resources and combatants are never indexed.
const Crown=preload("res://scripts/crown77.gd")
const CLEARABLE:=[
	"Orchard","Sedge","Releaf","Bulrush","Grass","Reeds","Stone","Pine","PineInk","Bamboo","Maple","MapleInk",
	"Willow","WillowInk","Trail","Rig","Moorage","BankSedge"
]
const PREVIEW:=-1
const BURY:=2.16 # 施工下压的深度也用于草木根心范围。
var patches:Array[MultiMesh]=[]
var originals:Array=[]
var attributes:Dictionary={}
var buffers:Dictionary={}
var edits:Dictionary={}
var batches:Dictionary={}
var stems:Dictionary={}
var furniture:Dictionary={}
var claims:Dictionary={}
var refs:Dictionary={}
var contacts79

func _cell(p:Vector3) -> Vector2i:
	return Vector2i(floori(p.x*.5),floori(p.z*.5))

func track_static(node:Node3D) -> void:
	var c:=_cell(node.global_position)
	if not furniture.has(c):furniture[c]=[]
	furniture[c].append(node)

func capture(geo,land) -> void:
	for key:String in geo.batches:
		var batch:Array=geo.batches[key]
		if batch[0] not in CLEARABLE:continue
		var slot:=patches.size()
		var items:Array=batch[1]
		batches[key]=slot
		patches.append(null)
		originals.append(items)
		for j in items.size():
			var tf:Transform3D=items[j]
			var c:=_cell(tf.origin)
			if c.x<0 or c.y<0 or c.x>=land.w or c.y>=land.h:continue
			if not stems.has(c):stems[c]=[]
			stems[c].append(Vector2i(slot,j))

func connect_batches(geo) -> void:
	for patch:MultiMeshInstance3D in geo.patches:
		var key:=String(patch.name)
		if batches.has(key):patches[batches[key]]=patch.multimesh
	batches.clear()

func _encode(packet:PackedFloat32Array,j:int,t:Transform3D) -> void:
	# MultiMesh 3D 按行打包，最后一列是位移，随后是可选的四个自定义分量。
	packet[j]=t.basis.x.x
	packet[j+1]=t.basis.y.x
	packet[j+2]=t.basis.z.x
	packet[j+3]=t.origin.x
	packet[j+4]=t.basis.x.y
	packet[j+5]=t.basis.y.y
	packet[j+6]=t.basis.z.y
	packet[j+7]=t.origin.y
	packet[j+8]=t.basis.x.z
	packet[j+9]=t.basis.y.z
	packet[j+10]=t.basis.z.z
	packet[j+11]=t.origin.z

func _initial(slot:int,stride:int) -> PackedFloat32Array:
	var poses:Array=originals[slot]
	var packet:=PackedFloat32Array()
	packet.resize(poses.size()*stride)
	for i in poses.size():
		_encode(packet,i*stride,poses[i])
		if stride==16:
			var tint:Color=attributes[slot][i]
			packet[i*stride+12]=tint.r
			packet[i*stride+13]=tint.g
			packet[i*stride+14]=tint.b
			packet[i*stride+15]=tint.a
	return packet

func _publish() -> void:
	# 在开启时域渲染的 4.6.3 上，首次单实例写入可能清零同批其余变换。
	# 仅对有变动的批次建立 CPU 副本，每次移格合并一包；不读回显存。
	for slot:int in edits:
		var changes:Dictionary=edits[slot]
		if changes.is_empty():continue
		var mesh:=patches[slot]
		var stride:=16 if mesh.use_custom_data else 12
		var packet:PackedFloat32Array=buffers[slot] if buffers.has(slot) else _initial(slot,stride)
		var crown=mesh.get_meta(Crown.PLACEMENT) if mesh.has_meta(Crown.PLACEMENT) else null
		for index:int in changes:
			var t:Transform3D=originals[slot][index]
			if changes[index]:
				t.basis=Basis.IDENTITY.scaled(Vector3.ONE*.0001)
				t.origin.y-=BURY
			_encode(packet,index*stride,t)
			if crown:crown.poses[index]=t
		buffers[slot]=packet
		mesh.buffer=packet
		if crown and crown.parallel:crown.parallel.buffer=packet
		if mesh.has_meta(&"craft80_parts"):
			for child:MultiMesh in mesh.get_meta(&"craft80_parts"):child.buffer=packet
	edits.clear()

func _cover(c:Vector2i,blocked:bool) -> void:
	if contacts79:contacts79.invalidate(c)
	for pair:Vector2i in stems.get(c,[]):
		if not patches[pair.x]:continue
		if not edits.has(pair.x):edits[pair.x]={}
		var changes:Dictionary=edits[pair.x]
		if not changes.erase(pair.y):changes[pair.y]=blocked
	for node:Node3D in furniture.get(c,[]):
		if is_instance_valid(node):node.visible=not blocked

func _alter(corner:Vector2i,half:int,change:int,commit:=true) -> void:
	for y in range(-half,half+1):
		for x in range(-half,half+1):
			var c:=corner+Vector2i(x,y)
			var n:int=refs.get(c,0)
			if n==0 and change>0:_cover(c,true)
			if n+change<=0:
				refs.erase(c)
				_cover(c,false)
			else:
				refs[c]=n+change
	if commit:
		_publish()
		if contacts79:contacts79.refresh(refs)

func clear(id:int) -> void:
	if not claims.has(id):return
	var site:Vector3i=claims[id]
	claims.erase(id)
	_alter(Vector2i(site.x,site.y),site.z,-1)

func occupy(id:int,c:Vector2i,half:int) -> void:
	var site:=Vector3i(c.x,c.y,half)
	if claims.has(id):
		var previous:Vector3i=claims[id]
		if previous==site:return
		# 一次移格只有最终状态会显示。地物变换照常更新，影图延至新位置确定再上传。
		_alter(Vector2i(previous.x,previous.y),previous.z,-1,false)
	claims[id]=site
	_alter(c,half,1)

func preview(report:Dictionary) -> void:
	if not report.get("visible",false) or not report.valid or report.trap:
		clear(PREVIEW)
		return
	occupy(PREVIEW,report.cell,report.half)
