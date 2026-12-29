extends "verse.gd"
## 一次破隐只认原普攻的伤害点。铜钱、纸刃、平行短刃不走普通攻击入口。
var ties:=[]
var silent:=false
var still:=0
var clasp:=Vector2.ZERO
var ambush:=-1
var tokens:=0
var knives:=0
var isolated:={}

func paths(at:Vector2,eff:Dictionary)->Array:
	var result=[]
	var ray=direction(p,at)
	for angle in ([-.18,.18] if has("双钩探营") else [.0]):
		var dir=ray.rotated(angle)
		var check_wall=has("钩檐走线")
		var z=_trace(p,dir,eff.len,.0,[],{}) if check_wall else {"pos":p+dir*eff.len,"wall":false}
		var side=dir.orthogonal()
		if angle<0.:side=-side
		var row={"a":p,"z":z.pos,"r":10. if angle!=.0 else eff.width*.5,"dir":dir,"wall":z.wall,"side":side,"angle":angle,"main":ray}
		result.append(row)
	return result

func catches(rows:Array)->Array:
	var taken=[]
	for row in rows:
		for v in line(row.a,row.z,row.r):
			if row.angle!=.0 and row.main.cross(v.position-p)*signf(row.angle)<3.:continue
			if v.entity_id in taken:continue
			taken.append(v.entity_id)
			if row.angle!=.0:
				row.z=v.position
				row.wall=false
				break
		if row.wall and has("钩檐走线"):
			var tip=_trace(row.z,row.side,32.,.0,[],{}).pos
			row.tip=tip
			for v in line(row.z,tip,row.r):
				if v.entity_id not in taken and b.map._segment_open(row.z,v.position):
					taken.append(v.entity_id)
					break
	return taken

func before(slot:int,at:Vector2,_tgt,_r:float,eff:Dictionary)->Dictionary:
	var e=eff.duplicate()
	if slot==Q:
		ties=paths(at,e)
		if has("双钩探营") or has("钩檐走线"):
			e.rune_line=catches(ties)
	if slot==R and has("鬼手转灯"):
		var foot=first_other(p,null,185.)
		if foot:
			e.heroes_only=false
			e.wave_ids=[foot.entity_id]
			for x in b.units:
				if live(x) and x.faction!=u.faction and x.is_hero:e.wave_ids.append(x.entity_id)
	return {"effect":e}

func cast(slot:int,data:Dictionary)->void:
	var group=targets(slot,data)
	if slot==Q:
		for v in group:arm("缠刃"+str(v.entity_id),153)
		var officers=group.filter(chief)
		if has("一线偷令") and officers.size()==1:mark(officers.front(),"令牌",90,"gold")
		for row in ties:
			var z=trail(row.a,row.z,"暗径",90,12.,"ink")
			z.skip=ids(group)
			z.dir=row.dir
			if row.has("tip"):beam(row.z,row.tip,14,"jade")
	if slot==E:
		clasp=p
		silent=true
		still=0
		ambush=-1
		if has("旧衣藏踪"):fake(p,1.5,2)
		if has("隐迹回梁"):ink("stake",p,13.,208,"jade")
	if slot==R:
		if has("鬼步归途"):
			for z in patches("暗径"):
				var hit=group.filter(func(v):return live(v) and distance(v.position,z.pos,z.end)<37.)
				if hit:
					shoot(z.end if hit.front().position.distance_to(z.pos)<z.pos.distance_to(z.end)*.5 else z.pos,hit.front(),.57)
					break
		if has("盗印分赃"):
			var cost=mini(2,tokens)
			tokens-=cost
			knives+=cost
			if knives:show("盗印分赃",0,knives)
			if tokens:show("一线偷令",0,tokens)
			else:icons.erase("一线偷令")
		if has("万索齐收"):
			for z in patches("暗径"):
				if distance(p,z.pos,z.end)>103.:continue
				remove(z)
				var mid=z.pos.lerp(z.end,.5)
				beam(z.pos,mid,15,"ink")
				beam(z.end,mid,15,"ink")
				echo(mid,57.,.55)
				break
		if has("鬼手转灯"):
			for v in group:
				if is_instance_valid(v) and not v.is_hero and v.hp<=0.:
					links(v.position,126.,2,.52,v,"fire")
					break

func event(key:String,data:Dictionary)->void:
	if key=="ambush":ambush=data.target_unit.entity_id

func _break_cloak()->void:
	if not silent:return
	silent=false
	u.rune_reach=.0
	if has("隐迹回梁"):offer(E,"隐迹回梁",60,"回飞爪")

func recast(slot:int,_at:Vector2)->void:
	if slot==E and take("隐迹回梁") and b.map.is_open_world(clasp,u.movement_profile):
		beam(p,clasp,12,"ink")
		u.position=clasp

func hurt(v,_d:float,_id:String,basic:bool)->void:
	if basic and live(v) and v.is_ranged and has("割断弓弦"):arm("射手"+str(v.entity_id),136)

func block(shot:SagaProjectile,_to:Vector2)->bool:
	return live(shot.shooter) and use_mark(shot.shooter,"断弦")

func attack(v:SagaUnit,_amount:float)->void:
	var ray=direction(p,landed_at)
	if ambush==v.entity_id:
		ambush=-1
		_break_cloak()
		if use_mark(v,"缠刃"):
			gift()
			if has("盗印分赃") and tokens==0 and chief(v) and not marked(v,"令牌"):
				tokens=1
				show("盗印分赃",0,1)
		if has("纸人借刀"):pierce(p,p-ray*82.,19.,.57,3,v,"ink")
	if has("过索拔刀"):
		for z in patches("暗径"):
			if distance(landed_at,z.pos,z.end)<37. and not z.get("used",false):
				z.used=true
				var off=z.dir.orthogonal()*15.
				pierce(p+off,landed_at+off+z.dir*53.,12.,.48,2,v,"ink")
				break
	if knives:
		for i in knives:later(i*5+1,home_attack.bind(v,p,135.,.37))
		knives=0
		icons.erase("盗印分赃")
	if use_mark(v,"令牌"):
		tokens+=1
		show("一线偷令",0,tokens)
	if p.distance_to(landed_at)<69.:
		if use_mark(v,"射手"):mark(v,"断弦",156,"gold")
		if has("空手留钱") and count("铜钱",3):
			var bank=patches("铜钱")
			if bank.size()>=3:remove(bank.front())
			zone("铜钱",landed_at,17.,178,"gold","coin")
	if has("孤身掏心") and not near(v.position,3.*M,v) and absf(facing(v).dot(ray))<.7:
		var id=v.entity_id
		isolated[id]=isolated.get(id,0)+1
		if isolated[id]%3==0:
			var a=v.position-facing(v)*33.
			beam(a,v.position,10,"steel")
			strike(v,.62)

func move(_a:Vector2,d:float)->void:
	if d>.25 and silent:
		still=0
		u.rune_reach=.0

func tick()->void:
	if silent:
		if u._invis_t<=0. and u._invis_strike_pending<=0.:_break_cloak()
		elif has("屏息掩灯") and u.position.distance_to(last_pos)<.25:
			still+=1
			if still==30:u.rune_reach=M
	if has("飞檐留步"):
		for z in patches("暗径"):
			if z.get("snared",false):continue
			for v in line(z.pos,z.end,z.r):
				if v.entity_id not in z.skip:
					slow(v,.55,1.2)
					z.snared=true
					break
	for z in patches("铜钱"):
		if now-z.at>8 and p.distance_to(z.pos)<26.:
			var v=closest(z.pos,184.)
			if v:
				shoot(z.pos,v,.49)
				remove(z)
