extends "verse.gd"
var tunnel:=false
var sand:={}
var target:SagaUnit
var pierced:=false
var shorter:=false
var longer:=false
var count_draw:=0
var mine:SagaUnit
var sting:=Vector2.ZERO
var mark_pos:=Vector2.INF
var walked:=.0

func cast(slot:int,data:Dictionary)->void:
	if slot==Q:
		tunnel=true
		pierced=false
		shorter=false
		longer=false
		mine=null
		if has("地龙抄后") or has("旧穴归身"):zone("洞",data.origin,16.,208,"gold","mist")
		if has("伏沙长掠"):offer(Q,"伏沙长掠",maxi(2,ceili(u._charge_t*30.)),"蓄势")
	if slot==W:
		var field=fields(W,b._orbit_zones)
		if field.is_empty():return
		sand=field.back()
		mark_pos=p
		count_draw=0
		sand.original=sand.r
		sand.full=sand.dmg
		if has("卷沙藏尾"):
			sand.r*=.72
			if is_instance_valid(sand.art):sand.art.rad=sand.r
			zone("沙旋",p,58.,60,"gold","mist")
			b._add_ground_dot(p,58.,sand.dmg*1.7,2.,u,1,null,1.,.0,"rune")
	if slot==R:
		var ray=direction(data.origin,data.target)
		var tail=data.origin+ray*data.effect.len
		var group=targets(R,data)
		if has("毒棘开花"):
			var n=0
			for v in group:
				if not use_mark(v,"毒囊"):continue
				for s in [1.,-1.]:pierce(v.position,v.position+ray.orthogonal()*s*67.,15.,.48,1,v,"poison")
				n+=1
				if n==3:break
		if has("雁行石笋"):
			for s in [1.,-1.]:
				var end=tail+ray.rotated(s*.89)*77.
				ink("pikes",tail,11.,16,"gold",end)
				pierce(tail,end,14.,.52,4)
		if has("破沙截追") and near(p,69.).any(func(v):return ray.dot(v.position-p)>0.):
			snare_trace(p+ray*29.,ray.orthogonal(),43.,52,"断追","gold","pikes")

func before(slot:int,at:Vector2,_tgt,_r:float,_eff:Dictionary)->Dictionary:
	if slot==R and has("地龙抄后"):
		var hole=pick(patches("洞"),p,96.)
		if hole and b.map._segment_open(p,hole.pos):return {"origin":hole.pos}
	return {}

func order(cmd:String,_arg)->void:
	if cmd=="stop" and tunnel and has("冲尾停身"):shorter=true

func recast(slot:int,_at:Vector2)->void:
	if slot!=Q:return
	if u._charge_t>0. and take("伏沙长掠"):
		longer=true
		u._charge_t+=.5
		u._charge_dash+=86./u.CHARGE_SPEED
	elif take("旧穴归身"):
		beam(p,origins[Q],12,"gold")
		drift(origins[Q])

func hit(slot:int,v:SagaUnit,_damage:float)->void:
	if slot!=Q or not tunnel:return
	if marked(v,"蝎毒"):pierced=true
	mine=v
	if has("冲尾停身") and chief(v) and (shorter or u._charge_dir.dot(at_slot(Q)-v.position)<=24.):
		u._charge_dash=.0
		ink("mist",p,64.,17,"gold")
		for other in near(p,64.):slow(other,.58,.8)

func attack(v:SagaUnit,_d:float)->void:
	if pierced and sand and sand.t>0.:
		pierced=false
		gift(180)
	if target!=v:counters["三节"]=0
	target=v
	if has("三节尾钩") and count("三节",4):trip(v,.5)
	mark(v,"蝎毒",86,"poison")
	if use_mark(v,"空囊"):
		mark(v,"毒囊",143,"poison")
		venom(v)
	elif has("毒棘开花") and sand and sand.t>0. and not sand.get("sown",false) and live(v):
		if p.distance_to(v.position)<=sand.r and not marked(v,"毒囊"):
			sand.sown=true
			mark(v,"毒囊",120,"poison")
	if take("回身亮尾"):pierce(p,p-sting*90.,13.,.53,1,v,"poison")
	if has("贴岩磨针") and wall(p,29.) and count("岩",3):
		ink("stake",v.position,12.,18,"poison")
		strike(v,.53)

func fallen(v:SagaUnit)->void:
	if has("死蝎吐毒") and not v.is_hero and marked(v,"蝎毒"):
		var other=first_other(v.position,v,122.)
		if other:
			shoot(v.position,other,.4)
			venom(other,1.,.27)

func move(a:Vector2,d:float)->void:
	if not sand or sand.t<=0. or not has("沙纹识路") or d<=0.:return
	walked+=d
	if walked>=16.:
		trail(mark_pos,p,"沙痕",60,14.,"gold")
		mark_pos=p
		walked=.0
		var rows=patches("沙痕")
		if rows.size()>3:remove(rows.front())

func tick()->void:
	if tunnel and u._charge_t<=0. and u._charge_dash<=0.:
		tunnel=false
		sting=u._charge_dir
		if has("回身亮尾"):arm("回身亮尾",124)
		if has("过穴种蛊") and live(mine):mark(mine,"空囊",180)
		if has("旧穴归身"):offer(Q,"旧穴归身",60,"回穴")
		if longer:
			for s in [1.,-1.]:
				var edge=p+sting.orthogonal()*s*21.
				ink("stake",edge,13.,22,"gold")
				pierce(edge,edge+sting*47.,12.,.48,2)
	if sand and sand.t>0.:
		if age(W)==60 and has("卷沙藏尾"):
			sand.r=sand.original
			if is_instance_valid(sand.art):sand.art.rad=sand.r
		if sand.tick_t<.08 and has("沙眼斗蝎"):
			sand.focused=near(p,sand.r).size()==1
			sand.dmg=sand.full*(1.52 if sand.focused else 1.)
		if has("风眼收毒") and age(W)>0 and age(W)%60==0 and count_draw<3:
			for v in near(p,sand.r+25.):
				if marked(v,"蝎毒") and infantry(v):
					pull(p,39.,v)
					count_draw+=1
					break
	if now%4==0:
		for z in patches("沙痕"):
			for v in line(z.pos,z.end,z.r):
				if enters(z,v) and once("沙"+str(v.entity_id),60):slow(v,.55,.8)

func block(shot:SagaProjectile,to:Vector2)->bool:
	return shot_line(shot,to,"断追")
