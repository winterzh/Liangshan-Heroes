extends "verse.gd"
var old_bow:=Vector2.INF
var string:={}
var reverse:=Vector2.INF
var target_id:=-1
var feather
var rapid:=0
var loose:=0
var held
var drawing:=false
var locked:=false
var transfer:=false
var extra:=false
var focus_pos:=Vector2.INF

func before(slot:int,at:Vector2,_tgt,r:float,eff:Dictionary)->Dictionary:
	if slot!=W:return {}
	if has("依崖伏雨") and wall(at,r*.72):
		for j in 8:
			var ray:=Vector2.from_angle(TAU*j/8.)
			if not b.map.is_open_world(at+ray*r*.86):
				at=free_at(at,at-ray*r*.46)
				break
	if focus_pos.is_finite() and ready("引标") and at.distance_to(focus_pos)<112.:
		at=focus_pos
		take("引标")
	var radius:=r
	if has("单雁遮眼"):
		radius=r*.67
		zone("外围",at,r,82,"gold").left=2
	var mod:=eff.duplicate()
	if has("雁字成行"):
		mod.dmg*=.52
		mod.dot_total*=.52
	return {"at":at,"r":radius,"effect":mod}

func event(key:String,data:Dictionary)->void:
	if key!="windup" or data.id!=skills[R]:return
	held=data.target_unit
	drawing=true
	locked=false
	transfer=false
	extra=false
	if has("满月开弓"):offer(R,"满月开弓",ceili(data.duration*30.),"再按满弓")

func recast(slot:int,_at:Vector2)->void:
	if slot==R and drawing and u._cast_t>0. and take("满月开弓"):
		u._cast_t+=.5
		extra=true
		ink("ring",p,26.,15,"gold")

func fallen(v:SagaUnit)->void:
	if not (v==held and drawing and u._cast_t>0. and not locked and not transfer and has("弦留余韵")):return
	var ray:=direction(p,v.position)
	for next in cone(v.position,ray,190.,70.):
		if p.distance_to(next.position)>760. or not b.target_visible_to(u,next):continue
		for pc in b._pending_casts:
			if pc.caster==u and pc.slot==R and pc.tgt==v:
				pc.tgt=next
				pc.lp=next.position
				held=next
				transfer=true
				beam(p,pc.lp,ceili(u._cast_t*30.))
				return

func block(shot:SagaProjectile,to:Vector2)->bool:
	if not has("回头射雕") or locked or not drawing or u._cast_t<=0. or shot.target!=u:return false
	if p.distance_to(to)<34. and direction(p,shot.position).dot(direction(p,held.position) if live(held) else forward())>.0:
		locked=true
		return true
	return false

func _flash(a:Vector2)->void:
	var ray:=direction(a,p)
	if has("旧岸留弓"):
		old_bow=a
		arm("旧岸留弓",160)
		ink("stake",a,15.,160,"gold")
	if has("燕尾裁风"):string=zone("弓弦",a,6.,60,"gold","rope",p)
	if has("踏高望远") and near(p,128.).is_empty():arm("踏高望远",170)
	if has("倒射追风") and u._hua_lock_shots>0 and take("借闪"):
		reverse=a
		arm("倒射追风",120)
	if has("落脚生翎"):
		for side in [-1.,1.]:zone("地箭",p+ray.orthogonal()*side*29.,24.,125,"gold","stake")

func cast(slot:int,data:Dictionary)->void:
	match slot:
		Q:_flash(data.origin)
		W:
			var at:Vector2=data.target
			var ray:=direction(p,at)
			if has("隔雨透枝"):
				for v in near(at,data.radius):
					if v.entity_id==target_id and v._root_t>0.:
						var a:Vector2=v.position
						var end:=a+ray*94.
						variant(W,a.lerp(end,.5),{"radius":32.,"dmg":13.,"dot_total":8.})
						var patch:Dictionary=b._ground_dots.back()
						patch.strip_a=a
						patch.strip_b=end
						beam(a,end,45,"steel")
						break
			if has("雁字成行"):
				later(8,_rain.bind(at,ray,data.origin,false))
				later(16,_rain.bind(at,ray,data.origin,true))
		E:
			if not live(data.target_unit):return
			target_id=data.target_unit.entity_id
			feather=data.target_unit
			rapid=0
			loose=0
			arm("借闪",240)
		R:
			drawing=false
			take("满月开弓")
			if extra:
				for v in line(p,data.target,15.):
					if v!=data.target_unit and infantry(v):
						strike(v,.87)
						break

func _rain(at:Vector2,ray:Vector2,start_at:Vector2,last:bool)->void:
	var side:=ray.orthogonal()
	var shift:=signf((p-start_at).dot(side))
	var end:=at+ray*(52. if last else -52.)+side*(52.*(1. if shift>=0. else -1.) if last else -52.)
	variant(W,free_at(at,end),{"radius":61.,"dmg":12.,"dot_total":8.})

func hit(slot:int,v:SagaUnit,_damage:float)->void:
	if slot==R and has("铁羽飞花") and v.hp<=0. and not v.is_hero:
		for other in near(v.position,133.,v).slice(0,2):shoot(v.position,other,.63)

func fired(shot:SagaProjectile)->void:
	if shot.shooter!=u or not shot.damage_ability_id.is_empty() or not live(shot.target):return
	if take("旧岸留弓") and old_bow.distance_to(shot.target.position)<=u.atk_range:
		u.fire_followup(shot.target,old_bow,.62)
	if take("倒射追风"):pierce(p,reverse,17.,.6,3,null,"gold")
	if not shot.skill_attack and shot.target.entity_id==target_id and loose<5:loose+=1

func attack(foe:SagaUnit,_damage:float)->void:
	if take("踏高望远") and chief(foe):foe.apply_dmg_amp(.14,3.)
	if use_mark(foe,"尾羽"):echo(foe.position,53.,.78)
	if foe.entity_id!=target_id or rapid>=5:return
	rapid+=1
	var ray:=direction(p,foe.position)
	if has("一线串珠") and rapid%2==0:pierce(foe.position,foe.position+ray*64.,12.,.6,2,foe,"gold")
	if has("五羽留一") and rapid==5 and chief(foe):mark(foe,"尾羽",150,"gold")
	if has("红翎报信"):
		if not live(feather):feather=foe
		var start_at:Vector2=feather.position
		for v in line(start_at,start_at+ray*105.,22.):
			if v==feather or ray.dot(v.position-start_at)<=0.:continue
			feather=v
			break
		if live(feather):
			mark(feather,"翎",38,"blood")
			if rapid==5:
				focus_pos=feather.position
				arm("引标",180)
				ink("mark",focus_pos,26.,180,"blood")

func tick()->void:
	if drawing and u._cast_t<=0. and not b.is_cast_pending(u,R):
		drawing=false
		take("满月开弓")
	if string and string.until>now:
		for v in line(string.pos,string.end,8.):
			if infantry(v):
				push(v,string.pos-string.end,41.)
				remove(string)
				break
	for arrow in patches("地箭"):
		for v in near(arrow.pos,arrow.r):
			mark(v,"地翎",60,"gold")
			beam(v.position,v.position+direction(p,v.position)*39.,60)
			remove(arrow)
			break
	for outer in patches("外围"):
		for v in near(outer.pos,outer.r):
			if infantry(v) and v.position.distance_to(outer.pos)>outer.r*.67 and enters(outer,v):
				slow(v,.48,1.)
				shoot(outer.pos,v,.34)
				outer.left-=1
				if outer.left<=0:
					remove(outer)
					break
