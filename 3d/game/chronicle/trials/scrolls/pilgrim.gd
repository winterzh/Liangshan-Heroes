extends "chapter.gd"
## 禅杖借落脚点回响，黑雨、冰墙与兽潮可以重摆战线。后卷编号 4～7。
const CARDS:={
	"lu_zhishen":[
		["lu_zhishen_q","空谷三响","劈出地裂后四秒内闪避，\n三口钟沿主裂从远到近震回。\n每个敌人只中一次。","闪身鸣钟"],
		["lu_zhishen_w","声振两山","运禅后首杖埋钟。\n五秒内普攻另一个敌人，\n两处同时震响。","换敌双震"],
		["lu_zhishen_e","步步生莲","余震击晕敌人时脚下生莲。\n两秒后，阵内回复 8% 气血。\n每四秒至多一次。","守阵回血"],
		["lu_zhishen_r","猛虎回头","闪避后三秒内放回音，\n旧位也会震响，再把两处\n附近的小兵拉向中间。","回身聚敌"]
	],
	"gongsun_sheng":[
		["gong_blackrain","翻云覆雨","从黑雨中闪出，\n落脚处再降三秒黑雨。\n每次施法只能分出一片雨。","移步分雨"],
		["gong_icewall","冰雷合璧","冰墙两端先落雷，\n再合击墙心，定住小兵一秒。\n每个敌人只中一次。","冰封雷锁"],
		["gong_slow","万兽回山","兽群奔到尽头后折返，\n朝你此时的位置再冲一次。\n横移能改变回冲方向。","走位引兽"],
		["gong_dragon","游龙吐焰","金龙在场时，黑雨、冰墙、\n兽潮各能引金龙向落点\n附近的敌人喷一次龙焰。","龙随法动"]
	]
}
const TIMERS:={
	"lu_zhishen":[[4,"valley_until",120],[5,"two_until",150],[6,"lotus_until",60],[7,"back_until",90]],
	"gongsun_sheng":[[4,"cloud_until",240],[6,"returning_until",30],[7,"breath_until",450,"breaths"]]
}

const LOTUS_SIZE:=92.
const BREATHS:=["gong_blackrain","gong_icewall","gong_slow"]
const Board=preload("res://chronicle/trials/level.gd")

func cast(g,_run,h:Dictionary,data:Dictionary)->void:
	var u:SagaUnit=h.unit
	var s:Dictionary=h.state
	var from:Vector2=data.origin
	var p:Vector2=data.target
	var dir:=from.direction_to(p)
	if dir.is_zero_approx():dir=Vector2.LEFT if u.face_left else Vector2.RIGHT
	match data.id:
		"lu_zhishen_q":
			if g._has(h,4):
				s.valley_until=g.time+120
				s.valley_origin=from
				s.valley_delta=dir*data.effect.len
		"lu_zhishen_w":
			if g._has(h,5):
				s.two_until=g.time+150
				s.two_start=-1
		"lu_zhishen_r":
			if g._has(h,7) and s.get("back_until",0)>g.time:
				s.back_until=0
				var a:Vector2=s.back_from
				# 只在闪避原点打一次小回音。收束时绕开墙体和巨将。
				g._after(5,h,g._echo.bind(u,a,119.,52.,.41,"stomp"))
				g._after(12,h,g._pull.bind(from.lerp(a,.5),minf(193.,118.+from.distance_to(a)*.5),74.,u,"chains"))
		"gong_blackrain":
			if g._has(h,4) and s.has("rain"):
				s.cloud_until=g.time+roundi(s.rain.dot.t*30.)
		"gong_icewall":
			if g._has(h,5):
				var ridge:Dictionary=g.b.ice_geometry(u,data.effect,data.rank,p)
				var end:Vector2=ridge.dir*ridge.half_len
				var struck:={}
				for i in [-1,1,0]:
					_plant(g,h,ridge.center+end*i,58.,15 if i else 30,true,struck)
		"gong_slow":
			if g._has(h,6):
				# 主兽群排在百兽归巢追加的四群之前。按当前技能的真实行程而非动画片长折返。
				for pack in g.b._gong_lines:
					if pack.caster!=u or pack.ability_id!="gong_slow" or pack.traveled>0. or pack.origin!=from:continue
					var steps:=maxi(1,ceili(pack.length/pack.speed*30.))
					s.returning_until=g.time+steps
					var turn:Vector2=pack.origin+pack.dir*pack.length
					g._after(steps,h,_wheel.bind(u,turn,from,data.rank))
					break
		"gong_dragon":
			if g._has(h,7):
				s.breath_until=g.time+450
				s.breaths=3
				s.scales=BREATHS.duplicate()
	if h.key=="gongsun_sheng" and s.get("breath_until",0)>g.time and data.id in s.scales:
		var dragon:=_dragon(g,u)
		var targets:Array=g._near(p,125.)
		if not dragon or targets.is_empty():return
		s.scales.erase(data.id)
		s.breaths=s.scales.size()
		g.b.spawn_projectile(dragon,targets[0],dragon.atk*1.15,false,68.,1.,0.,0,"rune")

func _dragon(g,u:SagaUnit)->SagaUnit:
	for other in g.b.units:
		if g._living(other) and other.faction==u.faction and other.summon_kind=="dragon" and other.summoner_entity in [0,u.entity_id]:
			return other
	return null

func _wheel(u:SagaUnit,at:Vector2,origin:Vector2,rank:int)->void:
	if not is_instance_valid(u) or u.hp<=0. or u.encounter==null:return
	var b:SagaBattle=u.battle
	var dest:=u.position if u.position.distance_to(at)>1. else origin
	var e:Dictionary=b._abilities.gong_slow.effect.duplicate(true)
	e.merge({"_ability_id":"rune","push_ranks":[60.,72.,85.],"dmg_ranks":[22.,32.,42.],
		"beast_count":5,"len":minf(386.,at.distance_to(dest)+24.)},true)
	b._do_beast_stampede(u,e,1.,rank,dest,1,at)

func _plant(g,h:Dictionary,p:Vector2,r:float,delay:int,pin:bool,seen:Dictionary)->void:
	var u:SagaUnit=h.unit
	g._present("thunderpin" if pin else "valley","plant",u,p,r,delay/30.)
	g._after(delay,h,_strike.bind(u,p,r,pin,seen,not pin))

func _strike(u:SagaUnit,p:Vector2,r:float,pin:bool,seen:Dictionary,valley:=false)->void:
	if not is_instance_valid(u) or u.hp<=0. or u.encounter==null:return
	var g=u.encounter.glyphs
	g._present("thunderpin" if pin else ("valley" if valley else "bell"),"burst",u,p,r)
	if not pin and g.scene and g.scene.eye.contains(p,20.):
		Sfx.play_at("sk_monastery",g.b.view_point(p,1.2),-11.,.018,150)
	for enemy in g._near(p,r):
		if seen.has(enemy.entity_id):continue
		seen[enemy.entity_id]=true
		enemy.take_damage(37. if pin else 41.,u,false,false,"rune")
		if not g._living(enemy):continue
		if not enemy.is_hero and not enemy.uninterruptible:
			if pin:enemy.apply_root(1.)
			else:enemy.apply_stun(.45)
		g.b.spawn_impact(enemy.position,true,enemy)

func evade(g,run,h:Dictionary,p:Vector2)->void:
	var u:SagaUnit=h.unit
	var s:Dictionary=h.state
	if u.position.distance_squared_to(p)<1.:return
	if h.key=="lu_zhishen":
		if g._has(h,7):
			s.back_until=g.time+90
			s.back_from=p
		if s.get("valley_until",0)>g.time:
			s.valley_until=0
			var seen:={}
			for i in 3:
				var at:Vector2=s.valley_origin+s.valley_delta*(.83-.33*i)
				at=Board.logic(run.room.clamp_point(Board.meters(at)))
				_plant(g,h,at,72.,8+8*i,false,seen)
	elif h.key=="gongsun_sheng" and s.get("cloud_until",0)>g.time and s.has("rain"):
		var dot:Dictionary=s.rain.dot
		if dot.t<=0. or dot.pos.distance_to(p)>dot.r or dot.pos.distance_to(u.position)<=dot.r:return
		s.cloud_until=0
		g.b._spawn_black_rain(u.position,dot.r,dot.per*6.,3.,u,1,null,dot.attack_slow,dot.attack_miss,"rune")
		g.b._ground_dots.back().split_rain=true

func hit(g,_run,h:Dictionary,foe:SagaUnit,_damage:float,_id:String,basic:bool)->void:
	if not basic or h.key!="lu_zhishen" or not is_instance_valid(foe):return
	var s:Dictionary=h.state
	if s.get("two_until",0)<=g.time:return
	var u:SagaUnit=h.unit
	if s.two_start<0:
		s.two_start=foe.entity_id
		s.two_at=foe.position
		g._present("bell","plant",u,foe.position,83.,(s.two_until-g.time)/30.)
	elif s.two_start!=foe.entity_id:
		s.two_until=0
		var seen:={}
		for p in [s.two_at,foe.position]:
			g._after(1,h,_strike.bind(u,p,83.,false,seen))

func bash(g,_run,h:Dictionary)->void:
	if not g._has(h,6) or not g._once(h.state,"lotus_cd",120):return
	var u:SagaUnit=h.unit
	h.state.lotus_until=g.time+60
	if g.scene:
		g._place(h,u.position,LOTUS_SIZE,60,true)
		g.markers.back().ring.shader.set_shader_parameter("bloom",true)
		g.markers.back().linger=6
		g.scene.manifest("lotus",u.position,{"caster":u,"radius":LOTUS_SIZE})
	g._after(60,h,_bloom.bind(u,u.position))

func _bloom(u:SagaUnit,p:Vector2)->void:
	if not is_instance_valid(u) or u.hp<=0. or u.encounter==null:return
	var run=u.encounter
	for ally in run.living(run.heroes):
		if p.distance_to(ally.unit.position)<=LOTUS_SIZE:
			ally.unit.heal(ally.unit.max_hp*.08,u,"rune")

func tick(g,_run,h:Dictionary)->void:
	if h.key!="gongsun_sheng":return
	var s:Dictionary=h.state
	if s.get("breath_until",0)>g.time and s.breaths>0 and g.time%3==0 and not _dragon(g,h.unit):
		s.breath_until=0
		s.breaths=0
	if s.get("cloud_until",0)>g.time and (not s.has("rain") or s.rain.dot.t<=0.):s.cloud_until=0
