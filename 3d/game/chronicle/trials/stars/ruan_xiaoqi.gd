extends "verse.gd"
var still:=0
var brace:=false
var straight:=false
var mark_id:=-1
var focus_since:=-1
var led:=-1
var more:=0
var armor:=0
var chain:=0
var wound:=0
var hole:={}
var lead:=false

func event(key:String,data:Dictionary)->void:
	if key=="windup" and data.id==skills[Q]:
		straight=false
		if has("静水挺枪"):offer(Q,"静水挺枪",ceili(data.duration*30.),"蓄枪")

func recast(slot:int,_at:Vector2)->void:
	if slot==Q and u._cast_t>0. and take("静水挺枪"):
		straight=true
		u._cast_t+=.5

func before(slot:int,_at:Vector2,_tgt,r:float,eff:Dictionary)->Dictionary:
	if slot==Q and straight:
		var e=eff.duplicate()
		e.rune_allow=ids(line(p,p+forward()*109.,12.))
		return {"r":114.,"effect":e}
	if slot==R and has("力压江心") and near(p,77.).size()>=4:arm("外环",6)
	return {}

func cast(slot:int,data:Dictionary)->void:
	var ray=forward()
	var group=targets(slot,data)
	var range0:float=data.radius
	if slot==Q:
		take("静水挺枪")
		if straight:
			beam(p,p+ray*109.,15,"steel")
			var line_group=line(p,p+ray*109.,12.)
			if line_group:strike(line_group.front(),.72)
			straight=false
		if has("横枪守渡"):snare_trace(p+ray*35.,ray.orthogonal(),44.,75,"枪线","gold","pikes")
		if has("三股分水"):
			var seen=ids(group)
			for angle in [-.64,.64]:
				var end=p+ray.rotated(angle)*77.
				beam(p,end,10,"steel")
				for v in line(p,end,16.):
					if v.entity_id in seen:continue
					strike(v,.34)
					seen.append(v.entity_id)
		if has("船帮拦浪"):
			for v in side_pair(p,ray,77.):pull(p+ray*34.,24.,v)
	if slot==W:
		more=0
		armor=0
		led=-1
		if has("先发夺人"):arm("先发夺人",60)
		for title in ["独船拦截","破舟追兵"]:
			if has(title):arm(title,180)
	if slot!=R:return
	if focus_since>=0 and now-focus_since>=90 and mark_id in ids(group):gift()
	if has("岸边打桩"):
		for v in group.filter(infantry):
			if wall(v.position,32.):slow(v,.47,1.3)
			elif p.distance_to(v.position)>range0*.66:
				var dir=direction(p,v.position)
				for i in 8:
					var side=Vector2.from_angle(i*PI*.25)
					if wall(v.position+side*37.,26.):
						dir=side
						break
				push(v,dir,31.)
	if has("见血封舟"):
		for v in group:
			if not live(v):continue
			hole[v.entity_id]=direction(p,v.position)
			mark(v,"枪孔",90)
	if has("收枪带橹"):
		var soldiers=group.filter(infantry)
		soldiers.sort_custom(func(a,c):return p.distance_to(a.position)>p.distance_to(c.position))
		if soldiers:pull(p,16.,soldiers[0])
	if take("外环"):
		ink("ring",p,87.,13,"frost")
		for v in near(p,87.):
			if v not in group:slow(v,.53,.37)

func _lock(v:SagaUnit)->void:
	if mark_id!=v.entity_id:
		mark_id=v.entity_id
		focus_since=now
		chain=0
		if led!=mark_id:more=0

func attack(v:SagaUnit,_d:float)->void:
	_lock(v)
	var dir=direction(p,landed_at)
	if take("筋开三节"):pierce(landed_at,landed_at+dir*87.,17.,.65,1,v)
	chain+=1
	if has("筋开三节") and chain%3==0:arm("筋开三节",135)
	if take("独船拦截") and chief(v):
		led=v.entity_id
		more=3
	elif more>0:more-=1
	u.rune_reach=M if more>0 else .0
	if lead:
		drift(p+dir*19.)
		lead=false
	if age(W)<180:
		if v.hp<=0. and take("破舟追兵"):lead=true
		if has("以攻为守") and count("盾",2):
			armor=mini(2,armor+1)
			shield(.024*armor,1.6)
	if take("铁肩卸箭") and infantry(v):
		var start=v.position
		push(v,dir,37.)
		for z in patches("枪线"):
			if not crosses(start,v.position,z.pos,z.end,5.):continue
			push(v,dir,34.)
			beam(z.pos,z.end,12,"gold")
			remove(z)
			break
	if take("随潮壮骨"):arc(p,dir,72.,.58,79.,v)
	if marked(v,"枪孔") and absf(hole[v.entity_id].cross(dir))>.55:
		use_mark(v,"枪孔")
		soften(v,4.,2.)
		strike(v,.45)

func order(name:String,_arg)->void:
	if name in ["stop","hold"]:
		lead=false
		focus_since=-1
		mark_id=-1

func hurt(v,_d:float,_id:String,basic:bool)->void:
	if basic and live(v) and has("铁肩卸箭"):
		wound=wound+1 if v.is_ranged else 0
		if wound>=2:
			arm("铁肩卸箭",150)
			wound=0

func guard(_v,_d:float,broken:bool,_id:String)->void:
	if broken:
		armor=0
		if has("铁肩卸箭"):arm("铁肩卸箭",150)

func fallen(v:SagaUnit)->void:
	if has("随潮壮骨") and v.faction!=u.faction and v.position.distance_to(p)<164.:
		zone("落点",v.position,18.,58,"ink","mark")

func move(a:Vector2,d:float)->void:
	if has("扎步如磐"):
		if d>.42:
			still=0
			brace=false
			icons.erase("扎步如磐")
		else:
			still+=1
			if still==30:
				brace=true
				show("扎步如磐",0,1)
	if d<=.1 or d>20.:return
	for z in patches("落点"):
		if distance(z.pos,a,p)<z.r and once("跨",120):
			arm("随潮壮骨",120)
			remove(z)
			break

func tick()->void:
	var focused=h.directive.focus.get("unit")
	if live(focused):_lock(focused)
	if age(W)>=180:more=0
	if not more:u.rune_reach=.0
	for z in patches("枪线"):
		var group=line(z.pos,z.end,13.).filter(infantry)
		if group:
			push(group.front(),forward(),34.)
			remove(z)
	if ready("先发夺人"):
		var v=first_other(p,null,59.)
		if v:
			take("先发夺人")
			beam(p,v.position)
			strike(v,.68)

func block(shot:SagaProjectile,to:Vector2)->bool:
	if brace and shot.target==u and p.distance_to(to)<33.:
		brace=false
		icons.erase("扎步如磐")
		return true
	return false
