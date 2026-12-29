extends RefCounted
## 一局共用的三格行装。兵器只在合适的好汉手中生效，护具全队受益。
## 每人单独掷雷，既不推进抽符文的随机序列，也不动战场的攻击和暴击序列。
const LIMIT:=3
const Recovery=preload("res://chronicle/trials/recovery.gd")
const Board=preload("res://chronicle/trials/level.gd")
const AXE:="axe"
const HAMMER:="hammer"
const HEART:="heart"
const BRACER:="bracer"
const MAIL:="mail"
const BOOTS:="boots"
const SABRE:="sabre"
const JADE:="jade"
const PEARL:="pearl"
const HOURGLASS:="hourglass"
const DRAINS:=[SABRE,PEARL]
const HEALING:=[SABRE,JADE,PEARL]
const NAMES:={AXE:"开山斧",HAMMER:"引雷锤",HEART:"护心镜",BRACER:"疾风腕",MAIL:"倒刺甲",BOOTS:"踏云靴",
	SABRE:"饮血刀",JADE:"回春玉",PEARL:"聚灵珠",HOURGLASS:"流光漏"}
const ROLE:={AXE:"近战",HAMMER:"远程",HEART:"全队",BRACER:"全队",MAIL:"全队",BOOTS:"全队",
	SABRE:"全队",JADE:"全队",PEARL:"全队",HOURGLASS:"全队"}
const EFFECT:={AXE:"普攻分裂",HAMMER:"连锁闪电",HEART:"气血上限",BRACER:"攻击速度",MAIL:"普攻反伤",BOOTS:"移动速度",
	SABRE:"普攻吸血",JADE:"持续回血",PEARL:"招式吸血",HOURGLASS:"冷却缩减"}
const ROLLS:=10
const JUMP:=5.*Board.SCALE
const HAMMER_TARGET_SCALE:=2.5
const AXE_SPREAD:=150.
const TRACKS:={
	HAMMER:[["闪电附伤",8,3,4," 点"],["连锁人数",3,1,2," 人"],["每跳衰减",30,-5,4,"%"]],
	AXE:[["斧刃攻击",2,2,4," 点"],["分裂人数",3,1,3," 人"],["分裂距离",5.,1.,3," 米"]],
	HEART:[["气血上限",20,10,4," 点"]],
	BRACER:[["攻击速度",20,10,4,"%"]],
	MAIL:[["反弹比例",30,20,4,"%"]],
	BOOTS:[["移动速度",5,5,4,"%"]],
	HOURGLASS:[["冷却缩减",10,10,4,"%"]],
	SABRE:[["普攻吸血",8,2,4,"%"],["残血额外吸血",4,2,4,"%"]],
	JADE:[["每秒回血",.25,.05,4,"%"],["脱战额外回血",0,.1,4,"%"]],
	PEARL:[["招式吸血",8,2,4,"%"],["对将额外吸血",4,2,4,"%"]]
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
var tier:=1

func setup(seed_value:int,keys:Array,difficulty:=1)->void:
	tier=difficulty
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
		ledger[key]={"rolls":0,"arcs":0,"chains":0,"bolts":0,"splits":0,"thorns":0,"lost":.0,
			"damage":{AXE:.0,HAMMER:.0,MAIL:.0},"healed":{SABRE:.0,JADE:.0,PEARL:.0}}
	available.append_array([HEART,BRACER,MAIL,BOOTS,SABRE,JADE,PEARL,HOURGLASS])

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
	return v.x if id in DRAINS else v[lane]

# 吸血两行预览共用一条强化进度，一次选择同时提升两项。
func upgrade_count(id:String)->int:
	return 1 if id in DRAINS else TRACKS[id].size()

func upgrade_label(id:String,lane:int)->String:
	return "两项吸血" if id in DRAINS else TRACKS[id][lane][0]

func upgrade_value(id:String,lane:int,extra:=0)->String:
	var base:=amount(id,lane,extra)
	return base+" + "+amount(id,1,extra) if id in DRAINS else base

func cooldown_factor()->float:
	return (100.-value(HOURGLASS))*.01 if HOURGLASS in equipped else 1.

func value(id:String,lane:=0,extra:=0)->float:
	var row:Array=TRACKS[id][lane]
	var v:=float(row[1])+float(row[2])*(stage(id,lane)+extra)
	# 每阶人数独立取整。原来 3、4、5 人变为 8、10、13 人，不能先把每次强化取整。
	if id==HAMMER and lane==1:return roundf(v*HAMMER_TARGET_SCALE)
	return Recovery.scale(v,tier) if id in HEALING else v

func amount(id:String,lane:=0,extra:=0)->String:
	var v:=value(id,lane,extra)
	return String.num(v,3).trim_suffix(".0")+str(TRACKS[id][lane][4])

func ceiling(id:String,lane:int)->String:
	var entry:Array=TRACKS[id][lane]
	var limit:=amount(id,lane,entry[3]-stage(id,lane))
	return ("最低 " if entry[2]<0 else "最高 ")+limit

func detail(id:String)->String:
	match id:
		HAMMER:return "远程普攻每次命中有 %d%% 几率引雷，连射逐箭判定。首击为攻击力加 %s，最多连击 %s。每跳最远 5 米，伤害递减 %s。"%[ROLLS,amount(id),amount(id,1),amount(id,2)]
		AXE:return "近战攻击 +%s。普攻向前劈开 %d°，波及目标周围 %s内至多 %s。每人承受一次含斧刃加成的普通攻击，单独计算护甲。"%[amount(id),int(AXE_SPREAD),amount(id,2),amount(id,1)]
		HEART:return "全队气血上限增加 %s。进关和升级时保留气血比例。"%amount(id)
		BRACER:return "全队攻速提高 %s。只加快普攻，不缩短招式冷却。"%amount(id)
		MAIL:return "挨敌人普攻时，向出手者反弹实际损失气血的 %s。护盾吸收的伤害不计算。"%amount(id)
		BOOTS:return "全队移速提高 %s。闪避距离和冷却不变。"%amount(id)
		HOURGLASS:return "全队招式冷却与充能时间缩短 %s。包括潮涌偃月。普攻间隔、闪避与药品不变。"%amount(id)
		SABRE:return "普攻按实际伤害吸血 %s，气血低于 35%% 时额外吸血 %s。两项同时强化。与聚灵珠只能选一件。"%[amount(id),amount(id,1)]
		JADE:
			var bonus:="可强化脱战回血，连续 5 秒未造成或受到伤害时生效。" if stage(id,1)==0 else "连续 5 秒未造成或受到伤害，每秒额外回复 %s。"%amount(id,1)
			return "每秒回复自身 %s 气血。"%amount(id)+bonus+"可与吸血装备同用。"
		PEARL:return "招式按实际伤害吸血 %s，对先锋、巨将额外吸血 %s。两项同时强化。与饮血刀只能选一件。"%[amount(id),amount(id,1)]
	return ""

func brief(id:String)->String:
	match id:
		HAMMER:return "%d%% 引雷，首击为攻击力加 %s，最多 %s。"%[ROLLS,amount(id),amount(id,1)]
		AXE:return "攻击 +%s，%s内至多分裂 %s。"%[amount(id),amount(id,2),amount(id,1)]
		MAIL:return "反弹 %s 普攻伤害。"%amount(id)
		HOURGLASS:return "招式冷却与充能缩短 "+amount(id)+"。"
		SABRE,PEARL:return EFFECT[id]+" "+amount(id)+("，残血" if id==SABRE else "，对将")+" +"+amount(id,1)+"。"
		JADE:return "每秒回复 "+amount(id)+" 气血。"
	return EFFECT[id]+" +"+amount(id)

func conflict(id:String)->String:
	if id in DRAINS:
		for other:String in DRAINS:
			if other!=id and other in equipped:return NAMES[other]
	return ""

# 上阵与强化共用一次机会。选择结果只在过关时写入，下关创建战斗单位时读入。
func eligible(id:String,lane:int)->bool:
	if id not in available:return false
	if lane<0:return lane==-1 and id not in equipped and equipped.size()<LIMIT and conflict(id).is_empty()
	return id in equipped and lane<upgrade_count(id) and stage(id,lane)<TRACKS[id][lane][3]

func actions()->Array:
	var rows:=[]
	for id:String in available:
		if eligible(id,-1):
			rows.append({"id":id,"lane":-1,"label":"装备"+NAMES[id],"note":brief(id)})
		for lane in upgrade_count(id):
			if not eligible(id,lane):continue
			rows.append({"id":id,"lane":lane,"label":upgrade_label(id,lane),
				"note":upgrade_value(id,lane)+"  →  "+upgrade_value(id,lane,1)})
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
	u.skill_cd_mult=cooldown_factor()
	if HEART in equipped:u.max_hp+=value(HEART)
	if BRACER in equipped:u.atkspeed_mult*=1.+value(BRACER)*.01
	if BOOTS in equipped:u.base_speed*=1.+value(BOOTS)*.01
	if AXE in equipped and not u.is_ranged and fits(AXE,u.key):u.atk+=value(AXE)

func record(key:String,source:String,amount_lost:float)->void:
	var row:Dictionary=ledger[key]
	var id:=source.trim_prefix("gear_")
	row.lost+=amount_lost
	row.damage[id]+=amount_lost

# 只消费核心战斗已扣掉的气血。护盾、过量伤害、召唤、分裂、反伤和装备引雷都不进吸血账。
func drain(h:Dictionary,victim:Dictionary,damage:float,source:String,basic:bool)->void:
	var u:SagaUnit=h.unit
	if damage<=0. or not is_instance_valid(u) or u.hp<=0.:return
	var id:=SABRE if basic else PEARL
	if id not in equipped:return
	if not basic and source not in Defs.UNITS[h.key].abilities:return
	var bonus:bool=u.hp<u.max_hp*.35 if basic else (victim.get("officer",false) or victim.get("boss",false))
	var rate:=value(id)+(value(id,1) if bonus else 0.)
	ledger[h.key].healed[id]+=u.heal(damage*rate*.01,u,"gear_"+id)

func rest(run)->void:
	if JADE not in equipped or run._step%30:return
	for h in run.living(run.heroes):
		var u:SagaUnit=h.unit
		if u.hp>=u.max_hp:continue
		var rate:=value(JADE)
		if run._step-h.state.get("engaged",0)>=150:rate+=value(JADE,1)
		ledger[h.key].healed[JADE]+=u.heal(u.max_hp*rate*.01,u,"gear_jade")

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
		# 斧刃已计入主攻面板。每个副目标独立结算一次，不继承暴击，也不再叠加斧刃。
		var targets:Array=run.battle.secondary_arc(u,primary,1.,value(AXE,2)*Board.SCALE,"gear_axe",
			int(value(AXE,1)),AXE_SPREAD,u.position)
		if targets:
			tally.arcs+=1
			tally.splits+=targets.size()
			if run.glyphs.scene:run.glyphs.scene.manifest("cleave",primary.position,{"caster":u,"targets":targets})

# 击杀箭也能引雷。主目标已倒下时，落点附近无人便停止，不能隔着整张图电到另一翼。
func _lightning(run,u:SagaUnit,primary:SagaUnit,tally:Dictionary)->void:
	var b:SagaBattle=run.battle
	var point:=primary.position
	var pool:=b.units.duplicate()
	if primary.hp<=0. and b._nearest_foe_to(point,1,{},JUMP,pool)==null:return
	var contacts:=[]
	var render=run.glyphs.scene
	var eff:={"dmg":u.basic_attack_power()+value(HAMMER),"jumps":int(value(HAMMER,1)),"jump":JUMP,"falloff":1.-value(HAMMER,2)*.01,
		"_ability_id":"gear_hammer","_art_replaced":render!=null}
	b._do_chain_nuke(u,eff,1.,point,1,pool,b._abilities.qin_ming_q,contacts)
	if contacts.is_empty():return
	tally.chains+=1
	tally.bolts+=contacts.size()
	if render:render.manifest("bolt",point,{"caster":u,"contacts":contacts,"hammer":true,"gear":true})
