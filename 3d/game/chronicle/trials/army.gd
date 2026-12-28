extends RefCounted
const Peril=preload("res://chronicle/trials/peril.gd")
## 每批实兵只部署一次。全数阵亡才放出守将，不用倒计时抹掉仍在作战的敌人。
const ROSTER:=[0,200,204,204,208,212,212,216,224,220,220,224,228,232,236,240]
# 普通档逐关底值。先确定军阶、人数与兵种，再按难度缩放最终面板。
const NORMAL_HP:=[0,101,110,119,127,135,143,149,155,161,168,175,182,189,196,204]
# 普通单将面板。远程小兵单独成长，远程军官沿用近战军官的折算比例。
const SOLDIER_ATK:=[12.5,30.]
const OFFICER_ATK:=[17.5,37.5]
const RANGED_SOLDIER_BASE:=7.0875
const RANGED_SOLDIER_GROWTH:=.51
const RANGED_OFFICER_SCALE:=.81
const BOW_RANGE_SCALE:=.70
const SOLO_WEIGHT:=.68
const BANNERS:=["刀盾阵","飞骑阵","强弓阵","火器阵","铁骑阵"]
const Board=preload("res://chronicle/trials/level.gd")
const Formation=preload("res://chronicle/trials/formation.gd")
const ORDERS:={
	2:[["guan_dao","酒保"],["guan_gong","弓手"]],
	5:[["guan_qi","骑营旗手"],["guan_qi","轻骑令官"]],
	8:[["guan_dao","火药使"],["guan_musket","火铳手"]],
	11:[["guan_dao","运油官"],["guan_musket","传令官"]],
	14:[["guan_dao","擂鼓官"],["guan_jingqi","中军快马"]]}
var formation:=Formation.new()
var column:=preload("res://chronicle/trials/column.gd").new()
var _tricks:=[]
const REGIMENTS:=[
	["jun_han","guan_dao","guan_gong"],["guan_dao","guan_qi","guan_gong"],
	["guan_dao","guan_gong","guan_musket"],["jun_han","guan_musket","guan_bomber"],
	["guan_dao","guan_jingqi","guan_musket"]]
const GATES:=[Vector2(5.,7.5),Vector2(-10.,-7.5),Vector2(4.,22.5),Vector2(38.,7.5),
	Vector2(26.,-7.),Vector2(26.,22.),Vector2(-18.,7.5)]
var wave:=0
var waves:=0
var total:=0
var defeated:=0
var deployed:=0
var _age:=0
var _arrival:=0
var _signal:=0
var entries:=[]
var _sizes:=[]
var dispatch:=Vector2.INF
var rendezvous:=Vector2.INF
var _style:=0
var _officer:={}
var _deadline:=0
var _rng:=RandomNumberGenerator.new()
var _boss_in:=0
var _orders:=[]
var _announced:=false
# 先锋有一份军粮。诱敌吃到本阵炮火或机关，另可夺粮一次。按波计数，不按生成的预警数。
var borrowed:=0
var supplies:=0
var distributed:=.0
# 三波各借敌阵伤三人，得一瓶能带到本关巨将战的药。已领过或浴火重生后不能再得。
const CLAIM:=[0,3,4]
const SILENCE:=[.0,3.,1.8]
var catches:=0
var sealed_medicine:=false

static func attack_at(n:int,officer:bool,pair:bool,tier:int,ranged:bool)->float:
	var power:float
	if ranged and not officer:
		power=RANGED_SOLDIER_BASE+RANGED_SOLDIER_GROWTH*(n-1)
	else:
		var ends:Array=OFFICER_ATK if officer else SOLDIER_ATK
		power=lerpf(ends[0],ends[1],(n-1)/14.)
		if ranged:power*=RANGED_OFFICER_SCALE
	return Peril.enemy_attack(power/SOLO_WEIGHT if pair else power,tier)

static func life_at(n:int,officer:bool,pair:bool,tier:int,cavalry:bool,courier:=false)->float:
	var mult:=3.6 if courier else (2.65 if officer else 1.)
	var hp:=roundf(float(NORMAL_HP[n])*(1.16 if pair else 1.)*mult)
	if cavalry:hp=roundf(hp*1.28)
	return Peril.enemy_hp(hp,tier)

func setup(run)->void:
	var n:int=run.floor_no
	total=ROSTER[n]-int(run.boss!=null)
	waves=6 if n<5 else (7 if n<11 else 8)
	_rng.seed=hash([run.run_seed,n,run.route,159])
	var rng:=RandomNumberGenerator.new()
	rng.seed=hash([run.run_seed,n,run.route,337])
	var former:=-1
	for i in waves:
		var trick:=rng.randi_range(0,Formation.TITLES.size()-1)
		if trick==former:trick=(trick+1)%Formation.TITLES.size()
		if i%2==0 or run.challenge==2:former=trick
		_tricks.append(trick)
		var act:=floori((n-1)/3.)
		_orders.append([act if i==0 or i==waves-1 else _rng.randi_range(0,mini(4,act+1)),_rng.randi_range(0,GATES.size()-1)])
	# 遭遇战轮番佯攻和增援。截令时前锋掩护较少，守将出阵前留一小队收尾。
	var shapes:=[
		[100,120,75,125,108,70,112,70],
		[100,71,121,81,133,94,114,75],
		[100,118,62,115,78,118,99,96]]
	var pattern:Array=shapes[n%3].slice(0,waves)
	if rng.randi_range(0,1):
		var first:int=1 if n%3==1 else 3
		var swap:int=pattern[first]
		pattern[first]=pattern[first+1]
		pattern[first+1]=swap
	var sum:=0
	for weight in pattern:sum+=weight
	var done:=0
	var sent:=0
	for weight in pattern:
		done+=weight
		var quota:=roundi(float(total*done)/sum)
		_sizes.append(quota-sent)
		sent=quota
	_muster(run)

func _gate(run,start:int,skip:=-1)->int:
	var best:=start
	var cost:=INF
	for i in GATES.size():
		var gate:int=(i+start)%GATES.size()
		if gate==skip:continue
		var gap:=INF
		for h in run.heroes:
			if h.hp>0.:gap=minf(gap,h.p.distance_to(GATES[gate]))
		var price:=maxf(.0,12.-gap)*6.+maxf(.0,gap-32.)
		if price<cost:
			best=gate
			cost=price
		if cost==.0:break
	return best

func _rally(run)->void:
	entries.clear()
	if wave==0:
		entries.assign([0,1])
		return
	var left:=_gate(run,_orders[wave][1])
	entries.append(left)
	if wave>=2 and (wave%3==0 or _rng.randi_range(0,1)==1):
		entries.append(_gate(run,(left+2)%GATES.size(),left))
	if wave==2 and run.floor_no in run.Story.BRANCHES:
		_dispatch(run)

func approaching()->bool:
	return wave==2 and dispatch.is_finite() and _signal>0

# 后三章西路令官藏在主阵侧后。按预告时的位置挑路，给玩家提前转向的时间。
# 寻找最近通行格时，格心也须留在两米安全边距内。
func _inside(run,p:Vector2)->bool:
	return p==p.clamp(run.room.MIN_P+Vector2.ONE*2.,run.room.MAX_P-Vector2.ONE*2.)

# 优先选择能直达且不与另一支队列重合的侧道。被挤到墙角时仍限制追击距离。
func _side_post(run,p:Vector2)->Vector2:
	var best:Vector2=run.ground(p.move_toward(Vector2(12.,7.5),18.))
	var score:=-INF
	var start:float=_orders[2][1]*.815
	var radius:float=19.+(run.floor_no-8)*.62
	var u:SagaUnit=run.leader.unit
	for i in 24:
		var spot:=p+Vector2.from_angle(start+TAU*i/24.)*radius
		var candidate:Vector2=run.ground(spot.clamp(run.room.MIN_P+Vector2.ONE*2.,run.room.MAX_P-Vector2.ONE*2.))
		if not _inside(run,candidate):continue
		var distance:=p.distance_to(candidate)
		var rank:float=-absf(distance-radius)*3.
		for entry in entries:
			var gate:Vector2=GATES[entry]
			var lane:=Geometry2D.get_closest_point_to_segment(candidate,p,gate)
			rank-=maxf(.0,15.-lane.distance_to(candidate))*2.
			rank-=maxf(.0,19.-candidate.distance_to(gate))
		for ally in run.living(run.heroes):
			rank-=maxf(.0,16.-ally.p.distance_to(candidate))*2.
		for trap in run.room.traps:
			if trap.area.contains(candidate):rank-=16.
		if u.map.body_open(u.position,Board.logic(candidate),u.movement_profile,u.radius):rank+=9.
		if rank<=score:continue
		best=candidate
		score=rank
	return best

func _dispatch(run)->void:
	# 从主将前方的侧道出发。西路有盾原地传信，东路绕阵奔向烽火台。
	var p:Vector2=run.leader.p
	var forward:=1. if p.x<12. else -1.
	var side:=1. if p.y<7.5 else -1.
	if absf(p.y-7.5)<2.:side=1. if (_orders[2][1]+run.route)%2==0 else -1.
	var bend:=Vector2(p.x+forward*(13. if run.route==0 else 10.),p.y+side*12.)
	var flanking:bool=run.route==0 and run.floor_no>=8
	dispatch=_side_post(run,p) if flanking else run.ground(bend)
	rendezvous=dispatch if run.route==0 else run.ground(Vector2(bend.x+forward*26.,7.5+side*13.))
	if run.route==1 and rendezvous.distance_to(dispatch)<11.:
		rendezvous=run.ground(Vector2(bend.x+forward*15.,7.5-side*10.))

func _send(run,e:Dictionary)->void:
	var u:SagaUnit=e.unit
	_officer=e
	_deadline=_age+30*int(run.Story.LIMITS[run.floor_no][run.route])
	e.label=ORDERS[run.floor_no][run.route][1]
	u.display_name=e.label
	e.marked=true
	if run.route==0:
		u.apply_shield(u.max_hp*.78,(_deadline-_age)/30.,"song_lead")
		u.order_hold_position()
	else:
		u.base_speed=minf(u.base_speed,(2.25+.048*run.floor_no)*Board.SCALE)
		u.stance=SagaUnit.STANCE_PASSIVE
		u.order_move(Board.logic(rendezvous))
	run.events.append(["courier",e.label])

func _delivered(run)->void:
	run.outcomes[run.floor_no]=-1
	_officer.marked=false
	_officer.delivered=true
	var u:SagaUnit=_officer.unit
	if is_instance_valid(u) and u.hp>0.:
		u.stance=SagaUnit.STANCE_AGGRO
		u.order_amove(run.leader.unit.position)
	run.events.append(["note","军令送达，守将未被削弱"])
	_officer={}

# 旗官在阵侧列阵。直抵玩家的兵线留给普通守军，绕行追击旗官时避开机关和死角。
func _battery_post(run,entry:Vector2)->Vector2:
	var p:Vector2=run.leader.p
	var pivot:Vector2=p.direction_to(entry)
	var lean:=1. if (_tricks[wave-1]+entries[0]+run.route)%2 else -1.
	var best:Vector2=run.ground(p.move_toward(entry,18.))
	var score:=-INF
	var u:SagaUnit=run.leader.unit
	for angle:float in [.33,-.33,.48,-.48,.72,-.72,1.25,-1.25,1.94,-1.94]:
		var spot:Vector2=p+pivot.rotated(angle*lean)*17.5
		var pos:Vector2=run.ground(spot.clamp(run.room.MIN_P+Vector2.ONE*2.,run.room.MAX_P-Vector2.ONE*2.))
		if not _inside(run,pos):continue
		var rank:float=-absf(p.distance_to(pos)-17.5)*3.-absf(angle)*2.
		for index in entries:
			var lane:=Geometry2D.get_closest_point_to_segment(pos,p,GATES[index])
			rank-=maxf(.0,5.5-lane.distance_to(pos))*2.
		for trap in run.room.traps:
			if trap.area.contains(pos):rank-=9.
		if u.map.body_open(u.position,Board.logic(pos),u.movement_profile,u.radius):rank+=8.
		if rank<=score:continue
		score=rank
		best=pos
	return best

func _muster(run)->void:
	if entries.is_empty():_rally(run)
	_style=_orders[wave][0]
	var n:int=run.floor_no
	var group:int=_sizes[wave]
	wave+=1
	borrowed=0
	var act:=floori((n-1)/3.)
	var split:bool=entries.size()>1
	var book:Array=REGIMENTS[_style]
	var banner:bool=n in run.Story.BRANCHES and wave==3
	if banner and not dispatch.is_finite():_dispatch(run)
	var battery:bool=n>=7 and not run.boss and (wave==5 or (wave==7 and run.challenge==2))
	var pair:bool=run.heroes.size()>1
	column.reserve(run)
	for i in group:
		var officer:bool=i==0 and (banner or wave%2==1 or run.challenge==2)
		# 强弓、火器阵里两支都是远程。新破阵留出前军，避免后半程每三人就有一个射手。
		var stride:=8 if run.challenge==1 and _style in [2,3] else 4
		var model:String=book[2] if i%7==6 else (book[1] if i%stride==2 else book[0])
		if officer:
			model=ORDERS[n][run.route][0] if banner else "guan_dao"
			if battery:model=["guan_musket","guan_gong","guan_dao"][act-2]
		elif banner and n in [5,11,14] and i%3==0:model="guan_qi"
		var side:bool=split and i%2==1
		var entry:Vector2=GATES[entries[1 if side else 0]]
		var k:=i/2 if split else i
		var toward:=entry.direction_to(Vector2(12.,7.5))
		var pos:=entry+toward.orthogonal()*(k%6-2.5)*1.65-toward*(k/6)*1.65
		pos=run.room.clamp_point(pos+Vector2.from_angle(_rng.randf()*TAU)*.06)
		if banner and i<5:
			pos=dispatch if i==0 else dispatch+Vector2.from_angle(PI*.5*i)*1.8
		if officer and battery:
			pos=_battery_post(run,entry)
		pos=column.slot(run,model,pos,toward,officer and banner)
		var hp:=life_at(n,officer,pair,run.challenge,model in ["guan_jingqi","guan_qi"],officer and banner)
		var atk:=attack_at(n,officer,pair,run.challenge,Defs.UNITS[model].get("ranged",false))
		var e:Dictionary=run.soldier(model,pos,hp,atk,officer)
		# 轻衣军汉使用弓手的轻甲，刀盾兵保留厚甲。试锋保留原破阵的首关兵线。
		if model=="jun_han" and not officer:
			e.unit.defense=Defs.armor_for("guan_gong",Defs.UNITS.guan_gong)
		if e.unit.is_ranged:
			e.unit.atk_cd*=1.4
			# 仅改闯关弓兵及同型令官、旗官的普攻射程。火枪、投弹和军阵预警各自保留原距离。
			if model=="guan_gong":e.unit.atk_range*=BOW_RANGE_SCALE
		e.unit.base_speed*=.83+.025*act
		e.unit.atk_cd*=1.18
		if officer and banner:
			_send(run,e)
		else:
			if officer and battery:
				var maneuver:int=[Formation.MORTAR,Formation.LINE,Formation.RING][act-2]
				formation.raise_flag(run,e,maneuver,true)
			elif officer and not formation.caller:
				formation.raise_flag(run,e,_tricks[wave-1])
			if not formation.holding(e):e.unit.order_amove(run.leader.unit.position)
		deployed+=1
	entries.clear()
	_arrival=_age
	_signal=0

func remaining()->int:return total-defeated

func priority()->Dictionary:
	return _officer if _officer else formation.caller

func _supply(run,cause:String,earned:bool=false)->void:
	var share:float=run.care.amount(run.care.RATION)
	if share<=0.:return
	var gain:=.0
	var recovered:=.0
	for h in run.living(run.heroes):
		var u:SagaUnit=h.unit
		if not is_instance_valid(u) or u.hp<=0.:continue
		var healed:=u.heal(u.max_hp*share,u,"provisions")
		recovered+=healed
		gain+=healed/u.max_hp
		if healed>0. and run.glyphs.scene:run.arena.manifest("supplies",u.position,{"caster":u})
	if gain>0.:
		supplies+=1
		distributed+=gain
		var label:="全队共回复" if run.heroes.size()>1 else "回复"
		cause+="　·　%s %d 点气血"%[label,maxi(1,roundi(recovered))]
	elif not earned:return
	run.events.append(["note",cause])

func divert(run,count:int)->void:
	if run.challenge==0 or borrowed>=3 or count<=0 or wave<=0:return
	if run.boss and not run.enemies[0].waiting:return
	borrowed=mini(3,borrowed+count)
	if borrowed!=3:return
	var needed:int=CLAIM[run.challenge]
	var counted:=not sealed_medicine and catches<needed
	var text:="借阵得粮"
	if counted:
		catches+=1
		if catches==needed:
			text+="　·　伤药 +1" if run.care.refill() else "　·　药囊已满"
		else:text+="  %d / %d 波"%[catches,needed]
	_supply(run,text,counted)

func _silence_bows(run)->bool:
	var duration:float=SILENCE[run.challenge]
	if duration<=0.:return false
	var stopped:=false
	for enemy in run.enemies:
		if enemy.boss or enemy.get("officer",false):continue
		var unit:SagaUnit=enemy.unit if is_instance_valid(enemy.unit) else null
		if unit and unit.is_ranged and unit.hp>0.:
			unit.apply_disarm(duration)
			stopped=true
	return stopped

func fallen(run,e:Dictionary)->void:
	defeated+=1
	if e.get("officer",false) and not e.get("delivered",false):
		var silenced:=_silence_bows(run)
		var report:="斩将夺粮"
		if silenced:report+="　·　射手停火 %s 秒"%String.num(SILENCE[run.challenge],1).trim_suffix(".0")
		_supply(run,report,silenced)
	if e==formation.caller:formation.fallen(run)
	if e==_officer and not run.outcomes.has(run.floor_no):
		run.outcomes[run.floor_no]=run.route
		run.events.append(["note",run.Story.BRANCHES[run.floor_no][run.route][2]])
		_officer={}

func result(run)->String:
	if run.floor_no in run.Story.BRANCHES:
		if run.outcomes.get(run.floor_no,-1)>=0:return "截令成功 · "+run.Story.BRANCHES[run.floor_no][run.route][2]
		return "令官已经报信，守将将以全盛之势出战。"
	return "%s已破。下一关有两条进军路线。"%run.Story.TITLES[run.floor_no-1]

func goal(run)->String:
	if _officer:return "%s  %.1f 秒　·　%s"%[_officer.unit.display_name,ceili(maxi(1,_deadline-_age)/3.)*.1,run.Story.BRANCHES[run.floor_no][run.route][0]]
	if approaching():return "%s将至　·　循金色信标截令　%.1f 秒"%[ORDERS[run.floor_no][run.route][1],ceili(_signal/3.)*.1]
	if _boss_in>0:return "%s将于 %.1f 秒后出阵"%[run.boss.title,ceili(_boss_in/3.)*.1]
	if formation.caller:return formation.goal()
	if _signal>0:return ("两翼夹击" if entries.size()>1 else "援兵将至")+"　·　%.1f 秒"%(ceili(_signal/3.)*.1)
	if run.floor_no in run.Story.BRANCHES and wave<3:return "突破前阵　·　第三波截杀令官"
	return "击破%s　·　已歼 %d / %d"%[BANNERS[_style],defeated,total]

func tick(run)->void:
	_age+=1
	formation.tick(run)
	# 先锋可能在本步击倒主将。追兵和新一波援军都须锁定存活的同伴。
	if not run.ensure_leader():return
	if _officer and _age>=_deadline:_delivered(run)
	for e in run.enemies:
		if e.boss or e.hp<=0. or not is_instance_valid(e.unit):continue
		if e==_officer:
			if _age%26==1 and run.route==1 and e.unit._state==SagaUnit.ST_IDLE and e.p.distance_to(rendezvous)>1.2:
				e.unit.order_move(Board.logic(rendezvous))
			continue
		if not formation.holding(e):column.advance(run,e,_age)
	if wave<waves:
		if _signal>0:
			_signal-=1
			if _signal==0:_muster(run)
		elif deployed-defeated<=5 or (_age-_arrival>(540 if run.challenge==1 else 450) and deployed-defeated<=(11 if run.challenge==1 else 18)):
			_rally(run)
			_signal=41 if run.challenge==2 else 54
			run.events.append(["sound","drum"])
	elif run.boss and remaining()==0 and run.enemies[0].waiting:
		if not _announced:
			_announced=true
			_boss_in=90
			run.events.append(["note","巨菇药力发作，"+run.boss.title+"拔地而起！"])
		_boss_in-=1
		if _boss_in==0:run.awaken()
