extends RefCounted
## 一局共用的三格行装。兵器只在合适的好汉手中生效，护具全队受益。
## 每人单独掷雷，既不推进抽符文的随机序列，也不动战场的攻击和暴击序列。
const LIMIT:=3
const AXE:="axe"
const HAMMER:="hammer"
const HEART:="heart"
const BRACER:="bracer"
const MAIL:="mail"
const BOOTS:="boots"
const NAMES:={AXE:"开山斧",HAMMER:"引雷锤",HEART:"护心镜",BRACER:"疾风腕",MAIL:"倒刺甲",BOOTS:"踏云靴"}
const ROLE:={AXE:"近战",HAMMER:"远程",HEART:"全队",BRACER:"全队",MAIL:"全队",BOOTS:"全队"}
const EFFECT:={AXE:"普攻分裂",HAMMER:"连锁闪电",HEART:"气血上限",BRACER:"攻击速度",MAIL:"普攻反伤",BOOTS:"移动速度"}
const ROLLS:=10
const JUMP:=80.
const TRACKS:={
	HAMMER:[["闪电伤害",24,4,4," 点"],["连锁人数",3,1,2," 人"],["每跳衰减",30,-5,4,"%"]],
	AXE:[["附加分裂伤害",0,2,4," 点"],["分裂比例",16,4,4,"%"],["分裂距离",2.,.4,3," 米"]],
	HEART:[["气血上限",20,10,4," 点"]],
	BRACER:[["攻击速度",3,2,4,"%"]],
	MAIL:[["反弹比例",6,2,4,"%"]],
	BOOTS:[["移动速度",2,1,4,"%"]]
}
const SOURCES:=["gear_hammer","gear_axe","gear_mail"]
var equipped:Array[String]=[]
var available:Array[String]=[]
var levels:={}
var history:Array=[]
var last:=""
var users:={}
var ledger:={}
var _dice:={}

func setup(seed_value:int,keys:Array)->void:
	equipped.clear()
	available.clear()
	levels.clear()
	history.clear()
	last=""
	users.clear()
	ledger.clear()
	_dice.clear()
	for key:String in keys:
		var weapon:=HAMMER if Defs.UNITS[key].get("ranged",false) else AXE
		if weapon not in available:available.append(weapon)
		users[key]=weapon
		var rng:=RandomNumberGenerator.new()
		rng.seed=seed_value^key.hash()^0x3645d
		_dice[key]=rng
		ledger[key]={"rolls":0,"arcs":0,"chains":0,"bolts":0,"splits":0,"thorns":0,"lost":.0,"damage":{AXE:.0,HAMMER:.0,MAIL:.0}}
	available.append_array([HEART,BRACER,MAIL,BOOTS])

func fits(id:String,key:String)->bool:
	return id not in [AXE,HAMMER] or users.get(key)==id

func unit_names(id:String)->String:
	if id not in [AXE,HAMMER]:return "全队"
	var names:=PackedStringArray()
	for key in users:
		if fits(id,key):names.append(Defs.UNITS[key].name)
	return "、".join(names)

func rank(id:String)->int:
	if not levels.has(id):return 0
	var v:Vector3i=levels[id]
	return 1+v.x+v.y+v.z

func stage(id:String,lane:int)->int:
	var v:Vector3i=levels.get(id,Vector3i.ZERO)
	return v[lane]

func value(id:String,lane:=0,extra:=0)->float:
	var row:Array=TRACKS[id][lane]
	return float(row[1])+float(row[2])*(stage(id,lane)+extra)

func amount(id:String,lane:=0,extra:=0)->String:
	var v:=value(id,lane,extra)
	return (str(roundi(v)) if is_equal_approx(v,roundf(v)) else "%.1f"%v)+str(TRACKS[id][lane][4])

func ceiling(id:String,lane:int)->String:
	var entry:Array=TRACKS[id][lane]
	var limit:=amount(id,lane,entry[3]-stage(id,lane))
	return ("最低 " if entry[2]<0 else "最高 ")+limit

func detail(id:String)->String:
	match id:
		HAMMER:return "远程普攻命中有 10%% 几率引雷。首击 %s，最多连击 %s。每跳最远 5 米，伤害递减 %s。不增加普攻伤害。"%[amount(id),amount(id,1),amount(id,2)]
		AXE:return "近战攻击 +2。普攻波及目标身后 100° 扇形、%s内至多 3 人，各受 %s 普攻伤害%s。"%[amount(id,2),amount(id,1),"，另加 "+amount(id) if stage(id,0)>0 else ""]
		HEART:return "全队气血上限增加 %s。进关和升级时保留气血比例。"%amount(id)
		BRACER:return "全队攻速提高 %s。只加快普攻，不缩短招式冷却。"%amount(id)
		MAIL:return "挨敌人普攻时，向出手者反弹实际损失气血的 %s。护盾吸收的伤害不计算。"%amount(id)
		BOOTS:return "全队移速提高 %s。闪避距离和冷却不变。"%amount(id)
	return ""

func brief(id:String)->String:
	match id:
		HAMMER:return "10%% 引雷，首击 %s，最多 %s。"%[amount(id),amount(id,1)]
		AXE:return "攻击 +2，身后 %s内分裂 %s。"%[amount(id,2),amount(id,1)]
		MAIL:return "反弹 %s 普攻伤害。"%amount(id)
	return EFFECT[id]+" +"+amount(id)

# 上阵与强化共用一次机会。选择结果只在过关时写入，下关创建战斗单位时读入。
func eligible(id:String,lane:int)->bool:
	if id not in available:return false
	if lane<0:return lane==-1 and id not in equipped and equipped.size()<LIMIT
	return id in equipped and lane<TRACKS[id].size() and stage(id,lane)<TRACKS[id][lane][3]

func actions()->Array:
	var rows:=[]
	for id:String in available:
		if eligible(id,-1):
			rows.append({"id":id,"lane":-1,"label":"装备"+NAMES[id],"note":brief(id)})
		for lane in TRACKS[id].size():
			if not eligible(id,lane):continue
			var label:String=TRACKS[id][lane][0]
			rows.append({"id":id,"lane":lane,"label":label,"note":amount(id,lane)+"  →  "+amount(id,lane,1)})
	return rows

func choose(floor_num:int,id:String,lane:int)->bool:
	if floor_num<1 or floor_num>14 or (history and history[-1].floor_num>=floor_num):return false
	if id.is_empty():
		if lane!=-2:return false
	else:
		if not eligible(id,lane):return false
		if lane==-1:
			equipped.append(id)
			levels[id]=Vector3i.ZERO
		else:
			var v:Vector3i=levels[id]
			v[lane]+=1
			levels[id]=v
		last=id
	history.append({"floor_num":floor_num,"id":id,"lane":lane,"rank":rank(id)})
	return true

func stats(u:SagaUnit)->void:
	if HEART in equipped:u.max_hp+=value(HEART)
	if BRACER in equipped:u.atkspeed_mult*=1.+value(BRACER)*.01
	if BOOTS in equipped:u.base_speed*=1.+value(BOOTS)*.01
	if AXE in equipped and not u.is_ranged and fits(AXE,u.key):u.atk+=2.

func record(key:String,source:String,amount_lost:float)->void:
	var row:Dictionary=ledger[key]
	var id:=source.trim_prefix("gear_")
	row.lost+=amount_lost
	row.damage[id]+=amount_lost

func struck(run,u:SagaUnit,attacker:SagaUnit,loss:float)->void:
	if MAIL not in equipped or loss<=0. or not is_instance_valid(attacker) or attacker.hp<=0.:return
	if attacker.faction==u.faction or not ledger.has(u.key):return
	ledger[u.key].thorns+=1
	attacker.take_damage(loss*value(MAIL)*.01,u,false,false,"gear_mail")
	if is_instance_valid(attacker):run.battle.spawn_impact(attacker.position,false,attacker)

func hit(run,u:SagaUnit,primary:SagaUnit)->void:
	if not is_instance_valid(u) or not is_instance_valid(primary) or u.hp<=0. or not users.has(u.key):return
	var tally:Dictionary=ledger[u.key]
	if u.is_ranged and HAMMER in equipped and users[u.key]==HAMMER:
		tally.rolls+=1
		var dice:RandomNumberGenerator=_dice[u.key]
		if dice.randi_range(1,100)<=ROLLS:_lightning(run,u,primary,tally)
	elif not u.is_ranged and AXE in equipped and users[u.key]==AXE:
		var targets:Array=run.battle.secondary_arc(u,primary,value(AXE,1)*.01,value(AXE,2)*16.,value(AXE),3,"gear_axe")
		if targets:
			tally.arcs+=1
			tally.splits+=targets.size()
			u._show_trait("wu_drunkgod","cleave",targets[0])

# 击杀箭也能引雷。主目标已倒下时，落点附近无人便停止，不能隔着整张图电到另一翼。
func _lightning(run,u:SagaUnit,primary:SagaUnit,tally:Dictionary)->void:
	var b:SagaBattle=run.battle
	var point:=primary.position
	var pool:=b.units.duplicate()
	if primary.hp<=0. and b._nearest_foe_to(point,1,{},JUMP,pool)==null:return
	var contacts:=[]
	var render=run.glyphs.scene
	var eff:={"dmg":value(HAMMER),"jumps":int(value(HAMMER,1)),"jump":JUMP,"falloff":1.-value(HAMMER,2)*.01,
		"_ability_id":"gear_hammer","_art_replaced":render!=null}
	b._do_chain_nuke(u,eff,1.,point,1,pool,b._abilities.qin_ming_q,contacts)
	if contacts.is_empty():return
	tally.chains+=1
	tally.bolts+=contacts.size()
	if render:render.manifest("bolt",point,{"caster":u,"contacts":contacts,"hammer":true})
