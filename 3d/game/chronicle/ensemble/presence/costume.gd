extends RefCounted
## Reversible adjustments for the exhibition and the same gesture in battle. The source ArrayMesh,
## Skin, imported tracks and skeleton stay shared and untouched.
const TWIN:=["wu_song","yan_qing"]
const SHAFT:=Vector3(-.106,-.612,.785)
const GRIP:=Vector3(-.367,.845,.148)
var model:MeshInstance3D
var original:Mesh
var display:ArrayMesh
var surfaces:Array[Material]=[]
var modified:=0
var active:=false
var combined:=false
var pole_silk:=false
var baked:=false
static var variants:Dictionary={}

## Only the exact field models produced by tools/bake_rest_fit77.gd. Near
## models, story outfits and the gallery keep their original fit algorithm.
# 公孙胜的三档模型直接使用独立指骨。旧版双指换皮不能套在新骨架上。
const FITTED:=["ensemble/hua_rong","ensemble/wu_song",
	"ensemble/liang_qiang","ensemble/guan_gong","ensemble/liang_gong",
	"ensemble/guan_qi","ensemble/liang_ma","ensemble/guan_jingqi"]
const FIT_ROOT:="res://models/rest77/"

static func preset(name:String)->String:
	if not (name.ends_with("_field") or name.ends_with("_far")):return ""
	if name.trim_suffix("_field").trim_suffix("_far") not in FITTED:return ""
	return FIT_ROOT+name+".res"

func _use_preset(key:String,token:String)->bool:
	var src:=token.get_slice("::",0)
	if not src.begins_with("res://models/") or not src.ends_with(".glb"):return false
	var name:=src.trim_prefix("res://models/").trim_suffix(".glb")
	var path:=preset(name)
	if path.is_empty() or not ResourceLoader.exists(path):return false
	var mesh:=ResourceLoader.load(path,"ArrayMesh") as ArrayMesh
	if not mesh or mesh.resource_name!="Rest77_"+key or mesh.get_surface_count()!=1:return false
	if mesh.get_meta(&"source_model","")!=name or mesh.get_meta(&"modified",0)<=0:return false
	if mesh.get_meta(&"source_uid","")!=ResourceUID.id_to_text(ResourceLoader.get_resource_uid(src)):return false
	if mesh.surface_get_array_len(0)!=original.surface_get_array_len(0) \
			or mesh.surface_get_array_index_len(0)!=original.surface_get_array_index_len(0):return false
	display=mesh
	baked=true
	modified=mesh.get_meta(&"modified")
	return true

func setup(root:Node3D,key:String,archer:=false,pike:=false,field:=false) -> void:
	if key not in TWIN and key not in ["gongsun_sheng","lu_junyi"] and not archer and not pike:return
	for mesh:MeshInstance3D in root.find_children("*","MeshInstance3D",true,false):
		if not mesh.skin or mesh.skin.get_bind_count()!=40:continue
		model=mesh
		break
	if not model:return
	pole_silk=pike and field
	original=model.mesh
	combined=original.get_surface_count()==1
	if combined and key=="gongsun_sheng" and not (original.surface_get_format(0)&Mesh.ARRAY_FORMAT_TEX_UV2):return
	for i in original.get_surface_count():surfaces.append(model.get_surface_override_material(i))
	var token:=original.resource_path
	if field and not token.is_empty() and token in variants:
		var resident=variants[token]
		if resident==null:return
		display=resident.get_ref()
		if display:
			baked=display.resource_path.begins_with(FIT_ROOT)
			if baked:modified=display.get_meta(&"modified")
			return
	if field and combined and _use_preset(key,token):
		variants[token]=weakref(display)
		return
	var extras:Variant=model.get_meta(&"extras",{})
	var articulated:bool=extras is Dictionary and (extras as Dictionary).get("plume77",0)==1
	var binds:Dictionary={}
	for i in model.skin.get_bind_count():binds[String(model.skin.get_bind_name(i))]=i
	if not binds.has("Ritual"):return
	display=ArrayMesh.new()
	for i in original.get_surface_count():
		var data:=original.surface_get_arrays(i)
		var material:=original.surface_get_material(i)
		var kind:=material.resource_name
		if pike:
			if kind=="Ink and hide":
				# On newer pikes only Hilt owns the silk. The red socket must stay rigid.
				if not articulated:_plume(data,binds)
				_belt(data,binds)
		elif archer:
			if kind in ["Ink and hide","Antique gilt","Flax","Forged iron"]:
				# The skeleton's metacarpals share the bow material even in the portrait.
				_archery(data,binds,key=="skeleton" and kind=="Ink and hide")
			if kind=="Ink and hide":_belt(data,binds)
		elif key=="gongsun_sheng":
			if combined or kind=="Warm skin":_seal(data,binds)
		elif kind in ["Ink and hide","Antique gilt","Forged iron"]:
			if key in TWIN:_sheath(data,binds,kind)
			else:_staff(data,binds,kind)
			if kind=="Ink and hide":_belt(data,binds)
		var flags:int=original.surface_get_format(i)&Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
		display.add_surface_from_arrays(original.surface_get_primitive_type(i),data,[],{},flags)
		display.surface_set_material(i,material)
	if modified==0:display=null
	if field and not token.is_empty():variants[token]=weakref(display) if display else null

func show(value:bool) -> void:
	if active==value or not display or not is_instance_valid(model):return
	model.mesh=display if value else original
	# A saved mesh has no material dependencies. Keep faction dyes on each
	# instance and restore a bare model's original override (null) on exit.
	for i in surfaces.size():
		var material:=surfaces[i]
		if value and baked and not material:material=original.surface_get_material(i)
		model.set_surface_override_material(i,material)
	active=value

static func _root(parent:PackedInt32Array,i:int) -> int:
	while parent[i]!=i:
		parent[i]=parent[parent[i]]
		i=parent[i]
	return i

func _seal(data:Array,bones:Dictionary) -> void:
	# Human_02 has a grouped finger curl. Leave the two forward fingers
	# on the palm for a sword seal; ring finger and pinky retain their curl.
	var points:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var joints:PackedInt32Array=data[Mesh.ARRAY_BONES]
	var weights:PackedFloat32Array=data[Mesh.ARRAY_WEIGHTS]
	var count:=joints.size()/points.size()
	var faces:PackedInt32Array=data[Mesh.ARRAY_INDEX]
	# Find connected components only inside the curl weights. A watertight
	# hand joins all four fingers at the web. A flood across that web
	# would uncurl the entire hand and depend on the triangle ordering.
	var parent:=PackedInt32Array()
	parent.resize(points.size())
	parent.fill(-1)
	var seeds:=PackedInt32Array()
	var digits:=PackedInt32Array()
	var curl:int=bones["Fingers.R"]
	# Edge collapse leaves a faint skinning bridge across the web.
	var band:=.20 if combined else .0
	for i in points.size():
		if points[i].x>-.27 or points[i].y>.902:continue
		for sub in count:
			var j:=i*count+sub
			if weights[j]<=band or joints[j]!=curl:continue
			parent[i]=i
			digits.append(i)
			if points[i].z>=.142:seeds.append(i)
			break
	if seeds.is_empty():return
	for k in range(0,faces.size(),3):
		var a:=faces[k]
		var b:=faces[k+1]
		var c:=faces[k+2]
		if parent[a]>=0:
			if parent[b]>=0:parent[_root(parent,b)]=_root(parent,a)
			if parent[c]>=0:parent[_root(parent,c)]=_root(parent,a)
		elif parent[b]>=0 and parent[c]>=0:parent[_root(parent,c)]=_root(parent,b)
	var chosen:=PackedByteArray()
	chosen.resize(points.size())
	for seed in seeds:chosen[_root(parent,seed)]=1
	for i in digits:
		if chosen[_root(parent,i)]==0:continue
		for sub in count:
			var j:=i*count+sub
			if weights[j]>.0 and joints[j]==bones["Fingers.R"]:
				joints[j]=bones["Hand.R"]
				var straighten:=smoothstep(.0,.043,.83-points[i].y)
				points[i].x-=.029*straighten
				points[i].y-=.014*straighten
				modified+=1
	data[Mesh.ARRAY_BONES]=joints
	data[Mesh.ARRAY_VERTEX]=points

func _palm(data:Array,hand:int,shared_palm:=false) -> PackedByteArray:
	# Field LODs merge skin, grip and weapon in a single surface. Keep the
	# closed palm and thumb islands on the wrist. The bow handle occupies
	# a separate, much smaller island within the same bounds.
	var palm:=PackedByteArray()
	if not (combined or shared_palm):return palm
	var points:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var faces:PackedInt32Array=data[Mesh.ARRAY_INDEX]
	var joints:PackedInt32Array=data[Mesh.ARRAY_BONES]
	var count:=joints.size()/points.size()
	palm.resize(points.size())
	# On revised rigs, hand and thumb geometry comes from the full
	# portrait. It may span several bones. Keep those islands off the
	# string and holsters, irrespective of pose or vertex order.
	var uv:PackedVector2Array=data[Mesh.ARRAY_TEX_UV]
	if uv.size()==points.size():
		var detailed:=false
		for i in points.size():
			# Only the Warm skin island identifies the palm. Straps and blades
			# share the packed PBR chart and still have to follow their prop.
			if absf(uv[i].x-4.12)<.02 and absf(uv[i].y+7.384)<.02:
				palm[i]=2
				detailed=true
		if detailed:return palm
	for i in points.size():
		if joints[i*count]!=hand:continue
		var p:=points[i]
		if p.y<.805 or p.y>.985 or p.z<.07 or p.z>.202:continue
		palm[i]=1 if p.distance_squared_to(Vector3(.378,.858,.144))<.017*.017 else 2
	# Spread the largest extent across each connected island. A vertex outside
	# the hand box identifies the weapon. Tiny islands are the wrapping.
	var changed:=true
	while changed:
		changed=false
		for i in range(0,faces.size(),3):
			var a:=faces[i]
			var b:=faces[i+1]
			var c:=faces[i+2]
			if palm[a]==palm[b] and palm[a]==palm[c]:continue
			var flag:=0 if not (palm[a] and palm[b] and palm[c]) else 2
			palm[a]=flag
			palm[b]=flag
			palm[c]=flag
			changed=true
	return palm

func _archery(data:Array,bones:Dictionary,shared_palm:=false) -> void:
	# The held arrow is absent in a string check. Reuse its independent
	# joint for the bow so that pronation does not dictate the bow plane.
	var points:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var joints:PackedInt32Array=data[Mesh.ARRAY_BONES]
	var weights:PackedFloat32Array=data[Mesh.ARRAY_WEIGHTS]
	var n:=joints.size()/points.size()
	var hand:int=bones["Hand.L"]
	var ritual:int=bones["Ritual"]
	var palm:=_palm(data,hand,shared_palm)
	for i in points.size():
		if not palm.is_empty() and palm[i]==2:continue
		for slot in n:
			var j:=i*n+slot
			if weights[j]==0.:continue
			if joints[j]==hand:
				joints[j]=ritual
				modified+=1
			elif joints[j]==ritual:
				points[i]=Vector3(.378,.858,.144)
				modified+=1
	data[Mesh.ARRAY_BONES]=joints
	data[Mesh.ARRAY_VERTEX]=points

func _belt(data:Array,bones:Dictionary) -> void:
	# Seat the bottom rim of the belt clear of the robe's pleats.
	var points:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var joints:PackedInt32Array=data[Mesh.ARRAY_BONES]
	var n:=joints.size()/points.size()
	var pelvis:int=bones["Hips"]
	for i in points.size():
		if joints[i*n]!=pelvis or points[i].y<1.023 or points[i].y>1.11:continue
		var q:=1.-smoothstep(1.025,1.071,points[i].y)
		points[i]+=Vector3(points[i].x*.09,.003,points[i].z*.082)*q
	data[Mesh.ARRAY_VERTEX]=points

func _plume(data:Array,bones:Dictionary) -> void:
	# The lance and the small vermilion cords were originally a single
	# rigid item. A progressive weighting keeps the knots on the socket.
	var points:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var joints:PackedInt32Array=data[Mesh.ARRAY_BONES]
	var weights:PackedFloat32Array=data[Mesh.ARRAY_WEIGHTS]
	var colors:PackedColorArray=data[Mesh.ARRAY_COLOR]
	var n:=joints.size()/points.size()
	var hilt:int=bones["Hilt"]
	var lance:int=bones["Ritual"]
	var knot:=GRIP+SHAFT.normalized()*1.094
	for i in points.size():
		if joints[i*n]!=lance or weights[i*n]<.99:continue
		if colors[i].r<colors[i].g*5.:continue
		var stream:=smoothstep(.025,.113,knot.y-points[i].y)
		if stream<=.0:continue
		joints[i*n+1]=hilt
		weights[i*n]=1.-stream
		weights[i*n+1]=stream
		colors[i].r*=.67
		modified+=1
	data[Mesh.ARRAY_BONES]=joints
	data[Mesh.ARRAY_WEIGHTS]=weights
	data[Mesh.ARRAY_COLOR]=colors

func _sheath(data:Array,bones:Dictionary,kind:String) -> void:
	# Park the existing paired blades at two distinct depths behind the
	# shoulders, and darken the steel under a lacquered travelling cover.
	var points:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var normals:PackedVector3Array=data[Mesh.ARRAY_NORMAL]
	var indices:PackedInt32Array=data[Mesh.ARRAY_BONES]
	var weights:PackedFloat32Array=data[Mesh.ARRAY_WEIGHTS]
	var colors:PackedColorArray=data[Mesh.ARRAY_COLOR]
	var count:=indices.size()/points.size()
	var palm:=_palm(data,bones["Hand.L"])
	for side:float in [-1.,1.]:
		var bone:int=bones["Hand.L" if side>0. else "Ritual"]
		var grip:=Vector3(.37*side,.85,.142)
		var direction:=Vector3(-.56*side,-.827,-.089).normalized()
		var from:=Vector3(.11*side,-.48,.87).normalized()
		var refer:=Vector3.RIGHT
		var initial:=Basis(from.cross(refer).normalized(),from,Vector3.ZERO)
		initial.z=initial.x.cross(initial.y)
		var last:=Basis(Vector3.BACK.cross(direction).normalized(),direction,Vector3.ZERO)
		last.z=last.x.cross(last.y)
		var axes:=last*initial.transposed()
		var anchor:=Vector3(.229*side,1.478,-.162-.017*side)
		for i in points.size():
			if indices[i*count]!=bone or weights[i*count]<.99:continue
			if combined and palm[i]==2:continue
			var station:=(points[i]-grip).dot(from)
			points[i]=anchor+axes*(points[i]-grip)
			normals[i]=(axes*normals[i]).normalized()
			indices[i*count]=bones["Chest"]
			if kind=="Forged iron" and not colors.is_empty():
				colors[i]=Color("835433").srgb_to_linear() if station<.194 or station>.721 else Color("4f3430").srgb_to_linear()
			modified+=1
	data[Mesh.ARRAY_VERTEX]=points
	data[Mesh.ARRAY_NORMAL]=normals
	data[Mesh.ARRAY_BONES]=indices
	data[Mesh.ARRAY_COLOR]=colors
	data[Mesh.ARRAY_TANGENT]=null

func _staff(data:Array,bones:Dictionary,kind:String) -> void:
	# Lu Junyi's exhibition uses a capped training staff. The two-handed
	# combat lance reappears on any action clip.
	var points:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var joints:PackedInt32Array=data[Mesh.ARRAY_BONES]
	var weights:PackedFloat32Array=data[Mesh.ARRAY_WEIGHTS]
	var colors:PackedColorArray=data[Mesh.ARRAY_COLOR]
	var count:=joints.size()/points.size()
	var axis:=SHAFT.normalized()
	for i in points.size():
		if joints[i*count]!=bones["Ritual"] or weights[i*count]<.99:continue
		var p:=points[i]-GRIP
		var station:=p.dot(axis)
		if station<.991 and (p-axis*station).length()<.028:continue
		var lateral:=p-axis*station
		if kind=="Forged iron":
			points[i]=GRIP+axis*(1.14+.077*clampf((station-1.147)/.322,.0,1.))+lateral*.43
			if not colors.is_empty():colors[i]=Color("a57a44").srgb_to_linear()
		elif kind=="Ink and hide" and station>.875:
			points[i]=GRIP+axis*station+lateral.limit_length(.021)
			if not colors.is_empty():colors[i]=Color("76452a").srgb_to_linear()
		modified+=1
	data[Mesh.ARRAY_VERTEX]=points
	data[Mesh.ARRAY_COLOR]=colors
