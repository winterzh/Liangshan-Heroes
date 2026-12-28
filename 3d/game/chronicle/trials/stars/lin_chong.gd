extends "verse.gd"
## 枪势复用原生普攻计数；只在实际触发重击的事件上消费，追击与分裂不递增。
var spear:={}
var barrier:={}
var screen:={}
var rival
var flag:={}
var guard_face:=Vector2.ZERO
var borrowed:=0
var damaged:=false
var duel_start:=Vector2.ZERO
var stored:=-1
var left_once:=false

func _stack(v,seconds:=4.)->void:
	if not live(v):return
	if u._lin_spear_target_id!=v.get_instance_id():u._lin_spear_stacks=0
	u._lin_spear_target_id=v.get_instance_id()
	u._lin_spear_stacks=mini(2,u._lin_spear_stacks+1)
	u._lin_spear_t=seconds
	u._status_spans["lin_predator"]=seconds
	b.spawn_lin_spear_stack(u,v,u._lin_spear_stacks,false)

func cast(slot:int,data:Dictionary)->void:
	var a:Vector2=data.origin
	var ray:=direction(a,data.target)
	match slot:
		Q:
			var contacts:Array=data.contacts.duplicate()
			contacts.sort_custom(func(l,r):return a.distance_squared_to(l.at)<a.distance_squared_to(r.at))
			for hit_info in contacts:
				var v=hit_info.unit
				if not live(v):continue
				if chief(v):
					mark(v,"雪",110,"steel")
					if has("踏雪留枪"):
						if spear:remove(spear)
						spear=zone("营枪",free_at(hit_info.at,hit_info.at+ray*27.),26.,90,"steel","stake")
			if has("枪谱首式") and contacts:mark(contacts.back().unit,"墨",145,"ink")
			var end:=free_at(a,a+ray*float(data.effect.len))
			if has("枪倚营墙") and (a.distance_to(end)+6.<data.effect.len or wall(end)):
				for s in [-1.,1.]:pierce(end,end+ray.orthogonal()*s*70.,15.,.56)
			if has("回马扫雪"):later(9,_sweep.bind(a,end,ray,hits[Q].duplicate()))
		W:
			damaged=false
			guard_face=Vector2.ZERO
			arm("反架",60)
			if has("枪挑辕门"):later(60,_fence)
		R:
			rival=data.target_unit
			duel_start=p
			left_once=false
			if has("雪中追印") and marked(rival,"雪"):arm("雪中追印",15)
			if has("三势开门") and u._lin_spear_stacks>=2:
				u._lin_spear_stacks=0
				u._lin_spear_t=0.
				u._lin_spear_target_id=0
				var pushed:=0
				for v in near(p,139.,rival):
					if infantry(v) and v.position.distance_to(p)>46.:
						push(v,v.position-p,43.)
						pushed+=1
						if pushed>=3:break
			if has("旧营疑兵"):
				var decoy:=clone(a,2.,.12,.17)
				if decoy:
					var foot:=near(a,126.,rival).filter(infantry)
					for v in foot.slice(0,2):v.apply_taunt(decoy,2.)

func _sweep(a:Vector2,end:Vector2,ray:Vector2,old:Array)->void:
	beam(end,a,8,"steel")
	for v in line(a,end,46.):
		if v not in old:
			push(v,ray.orthogonal()*signf(ray.orthogonal().dot(v.position-a)),24.)
			strike(v,.33)

func _fence()->void:
	if damaged:return
	var ray:=forward() if guard_face.is_zero_approx() else guard_face
	var mid:=p+ray*38.
	barrier=zone("枪栏",mid-ray.orthogonal()*52.,9.,75,"steel","wall",mid+ray.orthogonal()*52.)
	barrier.left=3
	barrier.ray=ray

func defend(_v:SagaUnit,amount:float,_id:String)->float:
	if ready("反架"):damaged=true
	return amount

func order(name:String,arg)->void:
	if has("反身架枪") and name in ["move","amove"] and ready("反架") and guard_face.is_zero_approx():
		guard_face=direction(p,run.Board.logic(arg))

func counter_dir(ray:Vector2)->Vector2:
	return guard_face if not guard_face.is_zero_approx() and ready("反架") else ray

func hit(slot:int,foe:SagaUnit,_amount:float)->void:
	if slot!=W:return
	if has("拨雪抬枪") and foe._def_down_t>0.:
		var ray:=counter_dir(direction(p,foe.position))
		pierce(foe.position,foe.position+ray*86.,20.,.69,1,foe)
	if has("借势传枪"):
		arm("借势传枪",120)
		borrowed=0

func attack(foe:SagaUnit,_damage:float)->void:
	if use_mark(foe,"墨"):_stack(foe)
	if stored!=foe.entity_id and take("教头点拨"):_stack(foe)
	if ready("借势传枪") and allies(p).size()==1:
		borrowed+=1
		if borrowed>=2 and take("借势传枪"):_stack(foe)

func ally_hit(actor:SagaUnit,foe:SagaUnit,_source:String,basic:bool)->void:
	if basic and actor.is_hero and take("借势传枪"):_stack(foe)

func event(key:String,data:Dictionary)->void:
	if key!="spear_stack" or not data.proc or not is_instance_valid(data.victim):return
	var v:SagaUnit=data.victim
	var ray:=direction(p,v.position)
	if has("盘枪守夜"):
		var mid:=p+ray*25.
		screen=zone("枪屏",mid-ray.orthogonal()*46.,4.,75,"steel","wall",mid+ray.orthogonal()*46.)
	if has("三枪问路") and v.hp<=0.:
		for other in cone(p,ray,168.,28.):
			_stack(other,3.)
			break
	if has("教头点拨"):
		stored=v.entity_id
		arm("教头点拨",120)
	if has("背水立枪") and near(p,80.).size()>=3:pierce(p,p-ray*78.,27.,.69)

func block(shot:SagaProjectile,to:Vector2)->bool:
	if shot.target==u and take("雪中追印"):return true
	if screen and now<screen.until and crosses(shot.position,to,screen.pos,screen.end):
		remove(screen)
		return true
	return false

func tick()->void:
	if spear and spear.until>now and inside(p,spear):
		for v in near(p,258.):
			if v.is_ranged:
				remove(spear)
				pierce(p,v.position,18.,1.1,6)
				break
	if barrier and barrier.until>now:
		for v in line(barrier.pos,barrier.end,barrier.r):
			if not infantry(v) or not enters(barrier,v):continue
			push(v,barrier.ray,52.)
			barrier.left-=1
			if barrier.left<=0:
				remove(barrier)
				break
	if has("单骑守营") and not left_once and live(rival) and age(R)<150 and p.distance_to(duel_start)>=64. and p.distance_to(rival.position)>64.:
		left_once=true
		flag=zone("单骑",duel_start,27.,90,"gold","stake")
	if flag and flag.until>now and inside(p,flag):
		remove(flag)
		arm("单骑守营",120)
	if u.temp_speed<1. and take("单骑守营"):u.clear_slow()
