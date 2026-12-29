extends "verse.gd"
## 嘲讽名单与伤害名单分开，巨将可以被点名，自己的读条绝不被邀请打断。
var calls:=[]
var protected:=false
var absorbed:=false
var extra:=false
var brand:={}
var stored_fire:=0
var axe:={}
var tracking:SagaUnit

func before(slot:int,_at:Vector2,_tgt,r:float,eff:Dictionary)->Dictionary:
	if slot!=Q:return {}
	var group=near(p,r)
	var e=eff.duplicate()
	calls=group.filter(infantry)
	if has("只邀上将") and cone(p,forward(),r,42.).any(chief):
		var front=cone(p,forward(),r,52.)
		e.rune_allow=ids(front)
		calls=front.filter(infantry)
		for v in group:
			if forward().dot(v.position-p)<.0:push(v,v.position-p,35.)
	if has("阵前邀战"):
		calls=calls.slice(0,4)
		e.self_shield_dur+=calls.size()*.5
	e.rune_taunt=ids(calls)
	return {"effect":e}

func cast(slot:int,data:Dictionary)->void:
	if slot==Q:
		protected=targets(Q,data).size()>=3
		absorbed=false
		for v in targets(Q,data):
			if chief(v):mark(v,"邀战",63,"blood")
		if has("回旋护脊") and calls:arm("回旋护脊",60)
		if has("喝断长桥"):
			for v in calls.slice(0,2):approach(p,v,23.)
		if has("喝破重围"):
			var group=near(p,data.radius).filter(infantry)
			if group.size()>=4:
				for v in group.slice(2):
					var side=forward().orthogonal()
					push(v,side*(1. if (v.position-p).dot(side)>.0 else -1.),38.)
	if slot==W:
		var field=ability_zone(W,data.target,5.)
		if field.is_empty():return
		brand={"field":field,"until":now+240,"follow":null,"dir":direction(p,data.target),"named":false,"seen":{},"passed":0}
		if has("战饥催阵"):
			for v in calls:
				if live(v) and v._taunt_src==u and v._taunt_t>0.:
					brand.follow=v
					field.pos=v.position
					break
			if not brand.follow:
				for v in near(field.pos,field.r):
					if chief(v) and marked(v,"邀战"):
						brand.follow=v
						field.pos=v.position
						break
		if has("金斧划界"):
			field.r=18.
			_groove()
		if has("金斧判名"):brand.token=zone("判名",field.pos,15.,240,"blood","stake")
	if slot!=R:return
	take("候隙斩旗")
	axe={"start":p,"last":p,"fueled":false,"lit":false,"locked":extra,"tracked":tracking,"until":now+120}
	extra=false
	for z in b._bolts:
		if z.caster==u and z.eff.get("_ability_id")==skills[R]:axe.bolt=z

func _groove()->void:
	var field:Dictionary=brand.field
	field.strip_a=field.pos-brand.dir*91.
	field.strip_b=field.pos+brand.dir*91.
	if not brand.has("glow") or field.pos.distance_to(brand.glow)>.5:
		beam(field.strip_a,field.strip_b,15,"fire")
		brand.glow=field.pos

func guard(_foe,_d:float,broken:bool,id:String)->void:
	if id==skills[Q] and protected:
		absorbed=true
		if broken:_settle()

func _settle()->void:
	if protected and absorbed:gift()
	protected=false

func event(key:String,data:Dictionary)->void:
	if key=="windup" and data.id==skills[R] and has("候隙斩旗"):
		tracking=data.target_unit._target if live(data.target_unit) else null
		extra=false
		offer(R,"候隙斩旗",ceili(data.duration*30.),"蓄斧")

func recast(slot:int,_at:Vector2)->void:
	if slot==R and u._cast_t>0. and take("候隙斩旗"):
		u._cast_t+=.5
		extra=true
		ink("mark",p,23.,15,"fire")

func attack(v:SagaUnit,_d:float)->void:
	var ray=direction(p,landed_at)
	var burning=in_fire(landed_at) or (brand and inside(landed_at,brand.field)) or marked(v,"带火")
	if has("三餐磨斧"):
		if take("三餐磨斧"):pierce(p,p+ray*116.,21.,.51)
		stored_fire=stored_fire+1 if burning else 0
		if stored_fire>=3:
			arm("三餐磨斧",240)
			stored_fire=0
	if not critical:return
	if take("回旋护脊"):
		for other in arc(p,-ray,99.,.5,90.).slice(0,3):push(other,-ray,36.)
	if burning and has("见火旋劈"):
		if arc(p,ray,73.,.44,175.,v).is_empty():arm("见火旋劈",60)
	if chief(v) and p.distance_to(landed_at)<=64. and has("反刃贴身") and once("反柄",120):
		pierce(landed_at+ray*24.,p,18.,.64,1)

func defend(v:SagaUnit,amount:float,_id:String)->float:
	if live(v) and take("见火旋劈"):
		arc(p,direction(p,v.position),75.,.52)
		return amount*.75
	return amount

func fallen(v:SagaUnit)->void:
	if not brand or not has("饥火接薪") or brand.until<=now or brand.passed>=2 or v.faction==u.faction or v.is_hero:return
	if not inside(v.position,brand.field) and not marked(v,"带火"):return
	var other=first_other(v.position,v,123.)
	if not other:return
	mark(other,"带火",brand.until-now,"fire")
	brand.passed+=1
	var dur=(brand.until-now)/30.
	b._add_ground_dot(other.position,.0,brand.field.per*2.*dur,dur,u,1,other,1.,.0,"rune")
	b._ground_dots.back().single_target=true
	beam(v.position,other.position,11,"fire")

func _cross(at:Vector2)->void:
	var a:Vector2=axe.last
	if has("隔阵飞斧") and not axe.lit and brand and brand.until>now and distance(brand.field.pos,a,at)<42.:
		axe.lit=true
		var z=brand.field.pos+brand.dir*116.
		pierce(brand.field.pos,z,19.,.48,4,null,"fire")
		burn(brand.field.pos,37.,2.)
	if has("饱饮余烬") and not axe.fueled:
		for fire in b._ground_dots:
			if fire.foe!=1 or fire.t<=0. or not fire.get("ground_fire",false) or distance(fire.pos,a,at)>fire.r:continue
			fire.t=.0
			if is_instance_valid(fire.get("art")):fire.art.queue_free()
			axe.fueled=true
			break
	axe.last=at

func hit(slot:int,v:SagaUnit,_d:float)->void:
	if slot!=R or not axe:return
	_cross(v.position)
	if axe.fueled:echo(v.position,74.,.75)
	if axe.locked and axe.tracked==v._target:
		pierce(v.position,v.position+direction(axe.start,v.position)*101.,27.,.57,3,v)
	if has("斩旗回斧") and chief(v) and v.hp<=0.:pierce(v.position,axe.start,19.,.56,6,v,"blood")
	axe={}

func tick()->void:
	if protected and (u._shield<=0. or u._shield_ability!=skills[Q] or u._shield_t<=0.):_settle()
	if axe and axe.has("bolt") and axe.until>now and live(axe.bolt.tgt):_cross(axe.bolt.pos)
	if not brand or brand.until<=now:return
	var z:Dictionary=brand.field
	if live(brand.follow) and age(W)<60:z.pos=brand.follow.position
	if has("金斧划界"):
		if age(W)%12==0:brand.erase("glow")
		_groove()
	if brand.has("token") and not brand.named:brand.token.pos=z.pos
	for v in near(z.pos,155.):
		if inside(v.position,z):
			if has("金斧划界") and not brand.seen.has(v.entity_id):trip(v,.52)
			brand.seen[v.entity_id]=true
		elif not brand.named and has("金斧判名") and brand.seen.has(v.entity_id):
			brand.named=true
			remove(brand.token)
			mark(v,"带火",brand.until-now,"fire")
