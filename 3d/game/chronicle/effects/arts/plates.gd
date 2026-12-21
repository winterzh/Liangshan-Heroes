extends RefCounted
## Follow a live damage pool, never the duration of its cast animation. The
## material of a refreshed shield belongs to the amount which won the max().
const Craft = preload("res://chronicle/effects/craft.gd")
const Surface = preload("res://chronicle/effects/arts/plates.gdshader")
const UP = Vector3.UP
const HIT := .32
const BREAK := .52
const BOOK := {
	"an_daoquan_w":[1,Color("91e6b2"),"莲瓣护面向受击处合拢，破盾时药叶飘散"],
	"chai_jin_r":[2,Color("f3b459"),"铁券分节承伤，丹印在裂开的券片间闪过"],
	"chen_da_e":[3,Color("a7c8da"),"钢刺随盾面受力竖起，崩断时飞出铁屑"],
	"du_xing_e":[4,Color("ffd773"),"铃纹受击后向外传出两道同心余波"],
	"hu_yanzhuo_e":[5,Color("dcaf74"),"连环甲的锁扣在受力点依次返亮"],
	"kong_liang_e":[6,Color("ff892b"),"炉口沿护面升起炽痕，破盾时散出赤火"],
	"ou_peng_r":[7,Color("ffe6a5"),"护面逆向合羽，碎开时金羽失速翻落"],
	"song_qing_r":[8,Color("e8c287"),"契书摺痕沿扇面放射，碎纸随破盾吹开"],
	"sun_erniang_e":[9,Color("97dfff"),"冰晶沿经纬交织，破碎后溅开细冰"],
	"sun_xin_r":[10,Color("ef9e89"),"十二道刻痕围住心脉，受击时向心收紧"],
	"sun_xin_w":[11,Color("91a7ef"),"蓝色甲札层叠合拢，破盾时向两侧滑开"],
	"yang_chun_e":[12,Color("9cddcc"),"白鳞护面依次闪光，裂开的鳞片向外翻飞"],
	"zhu_fu_e":[13,Color("aac4bd"),"墨沿纸纹晕开，破裂时卷出纸屑"],
	"zhu_wu_e":[14,Color("dec092"),"阵线分八向承压，裂痕从阵心向外扩展"],
	"suo_chao_q":[15,Color("ffc36d"),"斧刃纹随自身护盾亮起，破盾后铁屑落地"],
}
const DEFAULT := [0,Color("b3d9ea"),""]
var pool: Craft.Pool
var shell: ArrayMesh
var live := {}
var hits := {}
var shown := 0
var last_facets := 0

# An open, curved pavilion shield. Adjacent slats share radius and curvature.
static func _mesh() -> ArrayMesh:
	var verts := PackedVector3Array()
	var uv := PackedVector2Array()
	var indices := PackedInt32Array()
	const W := 24
	const H := 10
	for j in H+1:
		var h := float(j)/H
		var z := (h-.5)*1.5
		for i in W+1:
			var t := float(i)/W
			var angle := (t-.5)*2.49
			var radius := sqrt(maxf(.0,1.-z*z*.59))
			verts.append(Vector3(sin(angle)*radius,z,cos(angle)*radius))
			uv.append(Vector2(t,h))
			if j<H and i<W:
				var n := i+j*(W+1)
				indices.append_array(PackedInt32Array([n,n+W+1,n+1,n+1,n+W+1,n+W+2]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=verts
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_INDEX]=indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

func setup(company) -> void:
	shell=_mesh()
	pool=Craft.Pool.new(company.art,shell,Surface,768)
	pool.group.name="Deflect"
	for unit in company.battle.units:
		if is_instance_valid(unit) and unit._shield>.0 and unit._shield_t>.0:
			live[unit.entity_id]=unit

func warmup(room: SubViewport, focus: Vector3) -> void:
	var batch:=Craft.Pool.new(room,shell,Surface,1)
	batch.put(focus,Basis.IDENTITY,Color.WHITE,1.,1.)
	batch.commit()

func granted(unit: SagaUnit) -> void:
	if unit._shield_t<=.0 or unit._shield<=.0:
		return
	live[unit.entity_id]=unit
	if hits.has(unit.entity_id) and hits[unit.entity_id].broken:
		hits.erase(unit.entity_id)

func struck(show, data: Dictionary) -> void:
	var unit: SagaUnit=data.unit
	if not is_instance_valid(unit) or not show.host.in_sight(unit) or unit.is_captive:
		return
	if not show.stage.eye.contains(unit.position,75.):
		return
	var axis:=Vector3.ZERO
	var source: SagaUnit=data.source if is_instance_valid(data.source) else null
	# Direction must not disclose a hidden attacker, even to a friendly target.
	if source and source!=unit and show.host.in_sight(source) and show.host.seen(source.position):
		var d:=source.position-unit.position
		if d.length_squared()>.01:
			axis=Vector3(d.x,.0,d.y).normalized()
	var old:Dictionary=hits.get(unit.entity_id,{})
	var power:float=data.amount
	if not old.is_empty() and is_equal_approx(float(old.at),show.battle.effect_clock):
		power+=float(old.amount)
	hits[unit.entity_id]={"at":show.battle.effect_clock,"axis":axis,"id":data.id,
		"amount":power,"broken":data.broken,"peak":data.peak}
	live[unit.entity_id]=unit

func tick(show, ahead: float) -> void:
	shown=0
	last_facets=0
	if live.is_empty() and pool.shown==0 and pool.dropped==0:
		return
	var now:float=show.battle.effect_clock+ahead
	for key in live.keys():
		var unit: SagaUnit=live[key] if is_instance_valid(live[key]) else null
		if not unit or unit.hp<=.0 or unit._dying or unit.is_queued_for_deletion() or unit.is_captive or unit.story_outcome!="":
			live.erase(key)
			hits.erase(key)
			continue
		var hit:Dictionary=hits.get(key,{})
		var clock:=-1.
		if not hit.is_empty():
			clock=(now-float(hit.at))/(BREAK if hit.broken else HIT)
			if clock>=1. or (not hit.broken and unit._shield<=.0):
				hits.erase(key)
				hit={}
				clock=-1.
		var protected:=unit._shield_t>.0 and unit._shield>.0
		if not protected and hit.is_empty():
			live.erase(key)
			continue
		if not show.host.in_sight(unit) or not show.stage.eye.contains(unit.position,75.):
			hits.erase(key)
			continue
		var fig=show.stage.people.get(key)
		var chest:Vector3
		var center:Vector3
		var forward:Vector3
		if is_instance_valid(fig) and fig.u==unit and fig.visible and fig.lod>=0:
			center=fig.global_position
			chest=fig.joint("Chest")
			forward=Vector3(sin(fig.heading),.0,cos(fig.heading))
		else:
			var beast=show.stage.beasts.herd.get(key)
			if not beast or beast.u!=unit or not beast.sight or not beast.model.visible:
				continue
			center=beast.model.global_position
			chest=center+UP*(1.38 if beast.model.kind=="dragon" else .88)
			forward=beast.model.global_basis.z.normalized()
		if unit.faction==SagaUnit.FACTION_GUAN and (not show.host.seen(unit.position) or \
				not show.host.seen(Vector2(center.x,center.z)*16.)):
			hits.erase(key)
			continue
		if protected:shown+=1
		var broken:bool=not hit.is_empty() and hit.broken
		var row:Array=BOOK.get(hit.id if broken else unit._shield_ability,DEFAULT)
		var tint:Color=row[1]
		var health:=clampf(unit._shield/maxf(unit._shield_peak,unit._shield),.0,1.) if protected else .0
		var strength:=.0
		var hero:bool=unit.is_hero
		var facing:=forward
		if not hit.is_empty():
			strength=sqrt(clampf(float(hit.amount)/maxf(.1,float(hit.peak)),.02,1.))
			if hit.axis!=Vector3.ZERO:
				facing=hit.axis
		var size:=clampf(unit.radius/16.+.105,.62,1.37)
		if unit.is_cavalry:size=maxf(size,1.06)
		var basis:=Basis(Vector3.UP,atan2(facing.x,facing.z)).scaled(Vector3.ONE*size)
		var sway:=sin(now*2.78+float(unit.entity_id%59)*.43)
		var level:=.62+.05*sway if hero else .47+.032*sway
		if protected and hit.is_empty():level*=smoothstep(.0,.32,unit._shield_t)
		var origin:=chest-UP*.14
		var slot:=pool.count
		pool.put(origin,basis,Color(tint,level),float(row[0]),health)
		if pool.count>slot:
			pool.mesh.set_instance_custom_data(slot,Color(float(row[0]),health,clock+2. if broken else clock,strength))
		if not hit.is_empty() and clock>=.0:
			_scatter(show.v,origin,facing,size,int(row[0]),tint,clock,broken,strength,hero)
	pool.commit()

func _scatter(v, p:Vector3, d:Vector3, size:float, kind:int, tint:Color, t:float, broken:bool, power:float, hero:bool) -> void:
	var point:=p+d*size
	var side:=UP.cross(d)
	var pulse:=1.-smoothstep(.0,.38,t)
	var alpha:=1.-smoothstep(.22,1.,t)
	v.new_stroke(false)
	v.glow(point,.14+.21*power,tint,pulse,2.08)
	var n:=(7 if broken else 3) if hero else (3 if broken else 1)
	for i in n:
		var theta:=float(i)*2.39996+.62*kind
		var ray:=side*cos(theta)+UP*sin(theta)
		var travel:=(ray*.88+UP*.48+d*.49)*(1. if broken else .52)*(.87+.31*sin(theta*3.))
		var at:=point+travel*t-UP*t*t*(1.02 if broken else .38)
		if broken and hero and i<4 and t<.93:
			var part:String={1:"leaf",6:"chunk",7:"feather",8:"paper",9:"crystal",13:"paper"}.get(kind,"scale")
			v.item(part,at,travel.normalized(),.14+.11*power,tint,alpha,(i+1)*.65+t*6.1)
		var mode:=3 if kind==6 else (7 if kind==9 else 0)
		v.ribbon(at,at+(travel-UP*(1.7*t))*.17,.064+.042*power,tint,alpha,mode,t)
		last_facets+=1
