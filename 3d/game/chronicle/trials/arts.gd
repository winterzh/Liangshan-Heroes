extends RefCounted
## 只保存变招、选项和局内成长。技能、指令顺序、目标、冷却与说明均取自当前战场。
const Library=preload("res://chronicle/trials/scrolls/library.gd")
const Stars=preload("res://chronicle/trials/stars/catalog.gd")
const Masteries=preload("res://chronicle/trials/masteries.gd")
const Seals=preload("res://chronicle/trials/seals.gd")
const Growth=preload("res://chronicle/trials/growth.gd")
const OPENING_ATTACK:=preload("res://chronicle/core/hero_traits.gd").OPENING_ATTACK
const CROSS_RADIUS:=200.
var growth:=Growth.new()
const GLYPHS:={
	"lin_chong":["突进点将，连刺同一人回血",[
		["lin_chrono","豹影连环","点将后连出两枪追刺对手。\n对手倒下，改刺附近敌人。"],
		["lin_thrust","风雪山神庙","破阵突刺同时刺向四面。\n每名敌人只中一枪。"],
		["lin_sweep","回风架势","架枪后四秒内，\n受击时反刺来敌。\n每半秒可反刺一次。"],
		["lin_predator","回风饮雪","普攻命中三次，刷新突刺。\n三秒内用突刺命中，\n附近好汉回复 6% 气血。"]
	]],
	"hua_rong":["闪身拉开距离，落箭封路",[
		["hua_blink","凌空连珠","闪身后边走边射五箭，\n每箭都算普攻。\n敌人倒下，自动改射近敌。"],
		["hua_rain","追风逐雁","箭雨连下三轮。\n后两轮追着附近敌人落下。"],
		["hua_blink","惊弦","放出定身神箭或百步穿杨，\n凌空闪立刻可用。"],
		["hua_blade","一箭双雕","普攻命中后，向附近两人\n各补一箭。副箭能引雷、吸血，\n不能再触发追射。"]
	]],
	"lu_zhishen":["地裂控敌，越入重围回音越强",[
		["lu_zhishen_q","八方地裂","主裂震晕，七道短裂\n扫向侧后，稍后再震。\n八路地裂都能通行。"],
		["lu_zhishen_r","暮鼓晨钟","回音命中时留下暗钟，\n半秒后在敌人脚下爆震。"],
		["lu_zhishen_w","金刚护体","余震击晕时护住附近好汉，\n持续两秒。自己回 6% 血，\n每三秒可回复一次。"],
		["lu_zhishen_e","醉打山门","受伤五次便震晕近敌。\n每两秒可触发一次。"]
	]],
	"hu_sanniang":["套索擒敌，换位卷起双刀",[
		["hu_sanniang_w","天罗地网","红锦套索多套四名敌人。\n半秒后在身边\n补一招飞索打将。"],
		["hu_sanniang_r","镜花水月","乾坤挪移一秒后，\n双方原位各落一道飞索。\n守将蓄势时只落索不换位。"],
		["hu_sanniang_q","同仇敌忾","飞索打将每命中一敌，\n附近好汉回复 3% 气血，\n最多回复 24%。"],
		["hu_sanniang_w","红绫断魂","红锦套索命中留下索印，\n四秒内普攻带印的敌人，\n引爆索印，震伤四周。"]
	]],
	"gongsun_sheng":["黑雨扰敌，冰墙分阵，金龙吐火",[
		["gong_blackrain","雷云索命","黑雨跟着敌人移动。\n敌人倒下时炸雷，\n再追下一个。"],
		["gong_slow","百兽归巢","兽潮从四面合围，\n把小兵卷进黑雨。\n没有雨时，聚向落点。"],
		["gong_dragon","墨龙出潭","黑雨中每三次普攻命中，\n从雨中引出一道连雷，\n追击附近三敌。"],
		["gong_icewall","雷池护体","受击时震退近敌，\n黑雨冷却缩短一秒。\n每两秒可触发一次。"]
	]],
	"song_jiang":["号令疗伤，纵火立旗守阵",[
		["song_fire","星火燎原","火攻命中时在敌人脚下\n再点起一片火。\n每个敌人只引燃一次。"],
		["song_banner","八方聚义","号令众将或替天行道时，\n每人脚下多立一旗。\n双将靠拢，忠义两旗齐备。"],
		["song_lead","及时雨","好汉气血跌至三成时，\n免费施放一次号令众将。\n每关一次。"],
		["song_rally","火箭传令","每次立旗，旗边燃起烈火，\n火攻冷却缩短两秒。"]
	]],
	"wu_yong":["连锁聚敌，智珠穿阵",[
		["wu_yong_q","落子成阵","智珠分三路穿过敌阵，\n在落点把近敌拉到一处。"],
		["wu_yong_e","收放自如","智珠飞出半秒后倒卷而回，\n再次穿过沿途敌人。"],
		["wu_yong_r","连坐之计","锁链命中留下三秒印记。\n普攻带印者，\n其他带印者也会受击。"],
		["wu_yong_w","借刀杀人","放出智珠后六秒内，\n受击可引爆迷魂困雾，\n刷新智珠。每四秒一次。"]
	]],
	"wu_song":["双虎夹击，醉神挡刀叠攻",[
		["wu_tigers","群虎出林","多召两只猛虎。\n武松距猎物五步内，\n虎群伤害的 6% 化为气血。"],
		["wu_blades","快活林","饮酒后双刀立即可用。\n醉中挥刀，再连斩两次。"],
		["wu_wine","泼酒成河","饮酒后六秒内，\n每半秒在脚下泼酒，\n震伤沿途敌人。"],
		["wu_drunkgod","醉卧反擒","醉中挨打时震晕近敌，\n自己回复 4% 气血。\n每两秒可触发一次。"]
	]],
	"li_kui":["双斧绕身，蓄力冲阵，暴走饮血",[
		["li_axes","夺命十字","主动施放双斧回旋，\n十字斧锋随你旋转三秒。\n扫到的敌人各多挨一斧。"],
		["li_fury","黑旋风","冲锋后化作斧刃风暴，\n追砍周围敌人两秒。"],
		["li_brawn","逢三开山","每三次普攻命中，\n自动再掷一轮双斧回旋。\n手动出招才会获得减伤。"],
		["li_charge","铁索曳魂","主动施放双斧回旋时，\n拉近周围小兵。\n接斧时再震伤一圈敌人。"]
	]],
	"qin_ming":["连雷逐敌，雷霆轰击全场",[
		["qin_ming_r","雷火归宗","连枝击中首名敌人后，\n朝同一处再劈两道落雷。"],
		["qin_ming_w","雷公巡山","落雷后雷云跟随秦明，\n在身边接连劈下四道雷。"],
		["qin_ming_q","霹雳钉","连枝命中处各埋一枚雷钉，\n半秒后爆震伤敌。"],
		["qin_ming_e","天雷地网","落雷后三次普攻带电，\n命中时额外引出霹雳连枝。"]
	]]
}
var masteries:=Masteries.new()
var seals:=Seals.new()
var gear:=preload("res://chronicle/trials/gear.gd").new()
var talents:=preload("res://chronicle/trials/talents.gd").new()
enum Boon { POWER, VITALITY, STRIDE, SCRIPT, LEECH, HASTE, BOND, LAST_STAND, BREAK, BREATH,
	GEESE, BANNER, STARS, ARROW, BACKWATER, SHELL, CINDER, CHASE, FULMINATE, REPLY, TOAST, RHYTHM,
	THREAD, THUNDER, RESERVE, WAKE, WHIRL, ESCAPE }
const THREAD_STEPS:=60
const THUNDER_STEPS:=120
const RESERVE_STEPS:=75
const BOONS := [
	["lin_predator","破甲锥","全队攻击提高 18%。",{"attack":0.18}],
	["song_lead","铁布衫","全队气血上限提高 25%。",{"hp":0.25}],
	["wu_yong_e","草上飞","全队移速提高 12%，攻速提高 10%。",{"speed":0.12,"haste":0.10}],
	["gong_dragon","天书残页","全队招式伤害提高 28%。",{"skill":0.28}],
	["li_brawn","饮血诀","全队伤敌时回复伤害的 3%。每人每秒最多回复气血上限的 2%。",{"leech":0.03}],
	["qin_ming_e","惊雷鼓","全队加快出招，攻速提高 20%。",{"haste":0.20}],
	["song_banner","同袍","施放招式时，全队减伤 45%，持续一秒。全队每三秒可触发一次。",{}],
	["wu_tigers","绝境反扑","受伤后气血不足一半，刷新 Q 和 W 并回复两成气血。每人每关一次。",{}],
	["hua_pin","破绽","每第三次普攻使敌人短暂眩晕，首领则受到额外伤害。",{}],
	["lu_zhishen_w","气贯丹田","每第五次普攻回复自身 6% 气血，并缩短 Q 和 W 各一秒冷却。",{}],
	["hua_blink","雁行步","闪避后两秒内，移速提高 25%，攻速提高 35%。",{}],
	["lin_chrono","斩将夺旗","击破先锋或令官，全队立刻恢复闪避，大招冷却缩短两秒。",{}],
	["qin_ming_q","七星引雷","每七次普攻命中，引雷连击至多三人。首击为攻击的八成，逐次衰减。",{}],
	["hua_rain","弦上箭","施法后四秒内，首次普攻追加一箭。若目标倒下则改射附近敌人。远程追箭能引雷、吸血。",{}],
	["li_fury","背水一战","气血低于四成时，造成的伤害提高 35%。",{}],
	["lin_sweep","金蝉脱壳","闪避躲过伤害，获得三秒护盾，吸收气血上限的 12%。每次闪避限一次。",{}],
	["song_fire","火中取栗","从红区闪到安全地带，在起点留下一片地火，持续三秒。每次闪避都能引追兵入火。",{}],
	["lin_thrust","回马枪","每移动满 12 米，下次普攻朝敌人掷一柄长戟，沿途各造成 45 点伤害。",{}],
	["ling_zhen_q","六子连珠","每用普攻或自身招式击败六人，在最后一人脚下埋炮，半秒后炸开。炮击不计数。",{}],
	["qin_ming_w","乘隙落雷","首次普攻先锋、旗官或令官时引雷。守将每次收招时也能触发一次，首击为攻击的 1.4 倍。",{}],
	["wu_wine","庆功酒","施放大招后，脚下留一坛酒。两秒后炸开，圈内友将恢复 12% 气血，敌人受伤。",{}],
	["hua_blink","行云流水","两秒内连出两种不同的主动招式，闪避冷却缩短 1.5 秒。每两招结算一次。",{}],
	["hu_sanniang_w","牵丝飞刃","两秒内换目标普攻，飞刃划过两次命中之间的连线，沿途造成攻击 55% 的伤害。",{}],
	["qin_ming_q","伏雷听令","连续两次普攻同一人，四秒内出招在他脚下引雷。若他已倒下，雷落在附近敌人身上。首击为攻击的 1.2 倍，最多连击三人。",{}],
	["lin_sweep","藏锋待发","两秒半没有普攻命中，下一次普攻会震伤目标和周围敌人，额外造成一次攻击的伤害。",{}],
	["wu_blades","踏浪斩","闪避时斩过沿途敌人，造成攻击 90% 的伤害，并使其减速 40%，持续两秒。",{}],
	["gong_blackrain","碧玉生涡","吸到血球时，血球原处卷回附近小兵。半秒后水涡炸开，造成拾取者攻击 1.5 倍的伤害。",{}],
	["wu_wine","破围酒","用掉一瓶伤药，所有在场好汉立即恢复闪避，震退身边的小兵并造成 18 点伤害。",{}]
]
var _seen:={}
var _keys:Array = []
var _info:Dictionary = {}
var _runes:Dictionary = {}
var _team:Array = []
var _total:Dictionary = {}
var _state:Dictionary = {}
var _rng := RandomNumberGenerator.new()

const Board=preload("res://chronicle/trials/level.gd")

static func profile(key:String)->Dictionary:
	if not Stars.ROSTER.has(key):return {}
	var unit:Dictionary=Defs.UNITS[key]
	var identity:Array=Stars.ROSTER[key]
	var skills:=[]
	for i in unit.abilities.size():
		var id:String=unit.abilities[i]
		var ad:Dictionary=Defs.ABILITIES[id]
		var eff:Dictionary=ad.effect
		var passive:=bool(ad.get("passive",false)) and not eff.has("active_kind")
		var target:="self"
		if ad.targeted:target="enemy" if ad.get("target","point")=="unit" else "point"
		var delay:float=ad.cd_ranks[0] if ad.has("cd_ranks") else ad.cd
		var label:="被动" if passive else ("点选目标" if target=="enemy" else ("指定位置" if target=="point" else "立即施放"))
		var initial:=int(Growth.RANKS[i][0]==1)
		skills.append({"id":id,"title":ad.name,"name":ad.name,"key":"QWER"[i],"icon":id,"passive":passive,
			"ult":i==3,"target":target,"index":-1 if passive else i,"desc":label,
			"cd":roundi(delay*30.),"reach":float(eff.get("cast_range",0.))/Board.SCALE,"rank":initial,
			"next":Growth.RANKS[i][initial],"detail":_skill_detail(id,1,[])})
	# 普通招式的奖励只绑定真实可按的招式，保留原本键位。柴进只有一门普通主动。
	var moves:=[]
	for i in 4:
		if not skills[i].passive:moves.append(i)
	var primary:int=moves[0]
	var secondary:int=moves[1]
	var finish:=3 if not skills[3].passive else (2 if key=="mu_hong" else -1)
	var runes:=[]
	var origin:Array=GLYPHS[key][1]+Library.cards(key) if GLYPHS.has(key) else []
	for row in origin+Stars.EXTRA[key]:
		var opening:String=row[2]
		if row[0]=="wu_tigers":opening=opening.replace("五步内","5 米内")
		runes.append({"icon":row[0],"title":row[1],"detail":opening.replace("\n",""),"opening":opening})
	var intro:String="%s   ·   %s   ·   %s"%[identity[3],identity[1],"远程" if unit.get("ranged",false) else "近战"]
	return {"key":key,"name":identity[0],"intro":intro,"skills":skills,"commands":skills,
		"first":primary,"second":secondary,"blood":primary if secondary==3 else secondary,"finish":finish,
		"hp":unit.hp,"damage":float(OPENING_ATTACK[key]),"reach":unit.range/Board.SCALE,"runes":runes}

static func card(key:String,index:int)->Array:
	if GLYPHS.has(key):
		if index<4:return GLYPHS[key][1][index]
		if index<8:return Library.cards(key)[index-4]
		index-=8
	return Stars.EXTRA[key][index]

static func normal_profile(key:String)->Dictionary:
	return profile(key)

func slots(h:Dictionary)->Array:
	return _info[h.key].commands

func describe(key:String)->void:
	for i in 4:
		var skill:Dictionary=_info[key].commands[i]
		skill.rank=growth.rank(i)
		skill.next=growth.next_rank(i)
		# 锁定时展示一阶预览，不能让 0 阶读到数组末尾的满阶数值。
		skill.detail=_skill_detail(skill.id,maxi(1,skill.rank),_runes[key])

static func _metres(distance:float)->String:
	return ("%.1f"%(distance/Board.SCALE)).trim_suffix(".0")+" 米"

static func _percent(fraction:float)->String:
	return Defs._fmt_num(fraction*100.)+"%"

static func _skill_detail(id:String,rank:int,runes:Array)->String:
	var detail:=_skill_effect(id,rank,runes)
	if id in ["wu_yong_w","wu_yong_r","hu_sanniang_q","qin_ming_w"]:
		detail+="守将红区招式无法打断。"
	elif id in ["lu_zhishen_q","hu_sanniang_w","lin_chrono","hua_pin"]:
		detail+="\n守将红区招式无法打断。"
	elif id=="hu_sanniang_r":
		detail+="\n守将蓄势时只受伤，不换位。"
	elif id in ["wu_tigers","gong_dragon"]:
		detail+="\n守将蓄势冲阵时，所受召唤物伤害减半。"
	return detail

# 射程和冷却由战场在卡片底部实时填写。正文只标招式实际覆盖的长度、半径和位移。
static func _skill_effect(id:String,rank:int,runes:Array)->String:
	var ad:Dictionary=Defs.ABILITIES[id]
	var e:Dictionary=ad.effect
	var critical:=Defs.native_critical(id,e)
	if critical or (e.kind=="passive" and e.has("atk_add") and id not in ["lin_predator","li_brawn","song_lead"]):
		var stats:=PackedStringArray()
		if e.has("atk_add"):stats.append("攻击 +%d"%roundi(Defs.passive_attack(id,e)*rank))
		if e.has("hp_add"):stats.append("气血上限 +%d"%(e.hp_add*rank))
		if e.has("atkspeed_add"):stats.append("攻速 +"+_percent(e.atkspeed_add*rank))
		if e.has("speed_mult"):stats.append("移速 +"+_percent(e.speed_mult*rank))
		if e.has("bash_chance"):stats.append("普攻有 %s 几率眩晕目标 %s 秒"%[_percent(e.bash_chance),Defs._fmt_num(e.bash_dur)])
		if e.has("range_add"):stats.append("射程 +"+_metres(e.range_add*rank))
		if e.has("on_hit_dmg"):stats.append("每击另加 %d 伤害"%(e.on_hit_dmg*rank))
		if e.has("evasion"):stats.append("闪避 "+_percent(e.evasion*rank))
		if e.has("lifesteal"):stats.append("吸血 "+_percent(e.lifesteal))
		if not critical:return "，".join(stats)+"。"
		var line:=Defs.HeroTraits.critical_text(id,rank)+"。"
		return line if stats.is_empty() else line+"\n"+"，".join(stats)+"。"
	var i:=rank-1
	var scale:=.6+.4*rank
	var damage:=Defs._fmt_num(e.dmg_ranks[i] if e.has("dmg_ranks") else float(e.get("dmg",0.))*scale)
	match id:
		"guan_sheng_w":
			return "冷却就绪后，下一刀攻击力 +%d。\n水浪横扫前方 %d°、%s内的敌人。\n每人受到一次物理伤害，分别计算护甲。"%[e.tide_bonus*rank,e.tide_angle,_metres(e.tide_reach)]
		"lin_thrust":
			var thrust:="向四面各刺一枪，每人只中一枪。" if 1 in runes else "朝指定方向刺出一枪。"
			return thrust+"\n枪长 %s，伤害 %s，击退步卒最多 %s。\n骑兵和武将改为降低 %d 点护甲，持续 %d 秒。"%[
				_metres(e.len),damage,_metres(e.push_ranks[i]),e.def_down_ranks[i],e.def_down_dur]
		"lin_sweep":
			return "架枪 %d 秒，减伤 %s。首次近身受击时反刺，\n造成 %d 点伤害，击退最多 %s并震晕 %s 秒。"%[
				e.dur,_percent(e.reduction_ranks[i]),e.counter_dmg_ranks[i],_metres(e.counter_push),Defs._fmt_num(e.counter_stun_ranks[i])]
		"lin_predator":
			return "攻击提高 %d 点。连击同一目标积攒枪势。\n枪势维持 %d 秒，对骑兵每击叠 %d 层。\n满 %d 层追加 %d 点伤害，按实际伤害的 %s 回血。"%[
				Defs.passive_attack(id,e)*rank,e.stack_dur,e.cavalry_stacks,e.max_stacks,e.bonus_ranks[i],_percent(e.heal_frac_ranks[i])]
		"lin_chrono":
			return "突进单挑敌将 %d 秒，减伤 %s，攻速提高 %s。\n期间目标阵亡，回复 %s 气血并刷新前两招。"%[
				e.dur_ranks[i],_percent(e.reduction_ranks[i]),_percent(e.atkspeed_ranks[i]-1.),_percent(e.heal_pct_ranks[i])]
		"hua_blink":
			return "朝落点闪身，最远 %s。落地后 %d 秒内，\n闪避率提高 %s，移速提高 %s。"%[
				_metres(e.len),e.buff_dur,_percent(e.evasion_ranks[i]),_percent(e.move_ranks[i]-1.)]+("\n闪身后连射五箭，每箭都算普攻。" if 0 in runes else "")
		"hua_rain":
			return "箭雨半径 %s，造成 %s 点伤害。\n减速 %s，持续 %d 秒。箭簇钉地 %d 秒，\n共造成 %s 点灼伤。"%[
				_metres(ad.radius),damage,_percent(1.-e.slow),e.slow_dur,e.dot_dur,Defs._fmt_num(e.dot_total*scale)]+("再追击附近敌人两轮。" if 1 in runes else "")
		"hua_pin":
			return "全图点选一名敌人，造成 %s 点伤害并定身 %s 秒。\n随后 %d 次普攻优先追射该敌人，无视距离。"%[
				damage,Defs._fmt_num(e.root_ranks[i]),e.lock_shots]
		"hua_blade":
			return "蓄力 %d 秒，一箭击杀小兵。\n对武将按其气血上限造成 %s 伤害，\n随后 %d 秒内每秒再造成 %s 伤害。"%[
				ad.cast_windup,_percent(e.hero_burst_ranks[i]),e.dot_dur,_percent(e.hero_dot_ranks[i])]
		"lu_zhishen_q":
			if 0 in runes:
				return "主裂长 %s，伤害 %s，震晕 %s 秒。\n侧后七道短裂造成四成伤害，重叠只命中一次。\n地裂不封路，0.7 秒后再震。"%[
					_metres(e.len),damage,Defs._fmt_num(e.stun)]
			return "向前劈出 %s长的地裂，封路 %d 秒。\n沿途敌人受到 %s 点伤害，震晕 %s 秒，\n减速 %s 持续 %d 秒。"%[
				_metres(e.len),e.wall_dur,damage,Defs._fmt_num(e.stun),_percent(1.-e.slow),e.slow_dur]
		"lu_zhishen_w":
			return "凝神运杖，攻击提高 %d 点，持续 %d 秒。"%[roundi(e.atk_add*scale),e.dur]
		"lu_zhishen_e":
			return "普攻有 %s 几率震晕目标 %.1f 秒。"%[_percent(e.bash_chance),Defs.passive_bash_duration(id,e,rank)]
		"lu_zhishen_r":
			return "震晕周围 %s内的敌人 %s 秒并减速。\n每人受到 %s 点基础伤害。每多命中一人，\n所有目标多受 %s 点伤害，最多叠加六次。"%[
				_metres(ad.radius),Defs._fmt_num(e.stun),damage,Defs._fmt_num(e.echo*scale)]
		"gong_blackrain":
			return "黑雨半径 %s，持续 %d 秒，每秒造成 %d 点伤害。\n雨中敌军攻速降低 %s，普攻有 %s 几率落空。"%[
				_metres(ad.radius),e.dur_ranks[i],e.dps_ranks[i],_percent(1.-e.attack_slow_ranks[i]),_percent(e.attack_miss_ranks[i])]+("\n雨云追随附近敌人。" if 0 in runes else "")
		"gong_icewall":
			return "横扫 %s，空地结冰封路 %d 秒。\n命中造成 %s 点伤害，减速 %s，持续 %d 秒。\n站着人的地方可能留出缺口。"%[
				_metres(e.len_ranks[i]),e.dur_ranks[i],damage,_percent(1.-e.slow),e.slow_dur]
		"gong_slow":
			return "兽群向前奔袭 %s，造成 %s 点伤害。\n击退最多 %s，减速 %s 持续 %d 秒。"%[
				_metres(e.len),damage,_metres(e.push_ranks[i]),_percent(1.-e.slow),e.slow_dur]+("\n另有四路兽群合围黑雨，无雨时合围落点。" if 1 in runes else "")
		"gong_dragon":
			return "召唤金龙吐火助战 %d 秒，火焰可溅射。\n金龙的气血和攻击均为公孙胜的 %s。"%[e.dur,_percent(e.copy_mult[i])]
		"wu_tigers":
			return "召唤 %d 只猛虎助战 %d 秒，再次施放会替换虎群。\n每只虎的气血为武松的 %s，攻击为 %s。"%[
				4 if 0 in runes else e.count,e.dur,_percent(e.copy_hp_mult[i]),_percent(e.copy_atk_mult[i])]
		"wu_wine":
			return "饮酒后 %d 秒内，移速与攻速分别随机变化。\n波动范围为原值的 %s 至 %s。"%[e.dur,_percent(e.lo[i]),_percent(e.hi[i])]
		"wu_blades":
			return "横扫周围 %s内的敌人，造成 %s 点伤害。\n护甲降低 %d 点，持续 %d 秒。致盲 %d 秒，\n期间普攻必定落空。"%[
				_metres(ad.radius),damage,e.def_down[i],e.def_down_dur,e.blind]+("醉中再连斩两次。" if 1 in runes else "")
		"wu_drunkgod":
			return "普攻附带 %s 分裂。主动免疫物理伤害 %d 秒。\n每次有效普攻提高 %d 点攻击，最多 %d 层。\n结束时将挡下伤害的一半转为气血。"%[
				_percent(e.cleave_ranks[i]),e.dur_ranks[i],e.bonus[i],e.max_stacks]
		"li_axes":
			var orbit:="双斧绕身 %d 秒，每 %s 秒伤敌一次。\n周围 %s内的敌人受到 %s 点伤害并减速。\n主动施放时自身减伤 %s，持续 %d 秒。"%[
				e.dur,Defs._fmt_num(e.tick),_metres(ad.radius),damage,_percent(e.self_reduction),e.self_reduction_dur]
			if 0 in runes:orbit+="\n十字斧锋扫到 %s，每人追加一记普攻伤害。"%_metres(CROSS_RADIUS)
			return orbit
		"li_charge":
			return "蓄力 %d 秒后向前冲锋，最远 %s。\n蓄力和冲锋期间免疫物理伤害。\n沿途造成 %s 点伤害，减速 %s 持续 %d 秒。"%[
				e.windup,_metres(e.dist),damage,_percent(1.-e.slow),e.slow_dur]
		"li_brawn":
			return "气血上限提高 %d 点，攻击提高 %d 点。\n普攻吸血 %s，有 %s 几率向身边投斧。\n周围 %s内的敌人各受一次普攻伤害。"%[
				e.hp_add*rank,Defs.passive_attack(id,e)*rank,_percent(e.lifesteal),_percent(e.axe_chance),_metres(e.axe_radius)]
		"li_fury":
			return "暴走 %d 秒，攻击提高 %d 点。\n普攻按实际打掉的气血与护盾吸血 %s。"%[e.dur,roundi(e.atk_add*scale),_percent(e.lifesteal)]
		"hu_sanniang_q","qin_ming_w":
			var strike:="飞索" if id=="hu_sanniang_q" else "落雷"
			return "%s半径 %s，造成 %s 点伤害。\n震晕 %s 秒。"%[strike,_metres(ad.radius),damage,Defs._fmt_num(e.stun)]
		"hu_sanniang_w":
			return "套住一名敌人，造成 %s 点伤害并震晕 %s 秒。\n护甲降低 %d 点，持续 %d 秒。"%[
				damage,Defs._fmt_num(e.stun),e.def_down,e.def_down_dur]+("\n额外套住至多四人，半秒后在身边补一招飞索打将。" if 0 in runes else "")
		"hu_sanniang_r":
			return "与一名敌人或友军换位。\n换入敌人时造成 %s 点伤害并震晕 %s 秒。"%[damage,Defs._fmt_num(e.stun)]
		"qin_ming_q":
			return "先劈离落点最近的敌人，造成 %s 点伤害。\n每次跳向 %s内尚未命中的敌人，\n伤害递减 %s，最多击中 %d 人。"%[
				damage,_metres(e.jump),_percent(1.-e.falloff),e.jumps]+("首击处再落两道雷。" if 0 in runes else "")
		"qin_ming_e":
			return "普攻命中时，追加 %d 点伤害。"%(e.on_hit_dmg*rank)
		"qin_ming_r":
			return "雷霆轰击全场敌人，造成 %s 点伤害，\n减速 %s 持续 %s 秒。"%[damage,_percent(1.-e.slow),Defs._fmt_num(e.slow_dur)]
		"song_rally":
			return "为周围 %s内的友军回复 %s 点气血，\n攻击提高 %s，持续 %d 秒。与大招共用一段冷却。"%[
				_metres(ad.radius),Defs._fmt_num(e.heal*scale),_percent(e.atk_mult_ranks[i]-1.),e.dur]
		"song_banner":
			return "可存 %d 面旗，轮流立忠旗、义旗，同色不叠加。\n旗阵半径 %s，持续 %d 秒。\n好汉减伤 %s，召唤物减伤 %s。\n忠旗每秒回血 %d 点，义旗提高攻速 %s。"%[
				ad.max_charges,_metres(e.ward_radius),e.dur_ranks[i],_percent(e.hero_reduction_ranks[i]),_percent(e.troop_reduction_ranks[i]),e.heal_ranks[i],_percent(e.atkspeed_ranks[i]-1.)]
		"song_fire":
			return "点燃落点周围 %s的地面，持续 %d 秒。\n火场中的敌人每秒受到 %d 点伤害。"%[_metres(ad.radius),e.dur_ranks[i],e.dps]
		"song_lead":
			return "攻击提高 %d 点，气血上限提高 %d 点。\n每秒回血 %d 点，%s内友军移速提高 %s。\n主动为全场好汉回血 %d 点并解除控制，\n与首招共用一段冷却。"%[
				Defs.passive_attack(id,e)*rank,e.hp_add*rank,e.regen*rank,_metres(ad.radius),_percent(e.speed_aura_ranks[i]-1.),e.active_heal_ranks[i]]
		"wu_yong_q":
			return "智珠向前穿行 %s，造成 %s 点伤害，\n减速 %s 持续 %d 秒。"%[
				_metres(e.len),damage,_percent(1.-e.slow),e.slow_dur]+("\n智珠分三路，在落点聚拢小兵。" if 0 in runes else "")+("\n半秒后智珠倒卷而回。" if 1 in runes else "")
		"wu_yong_w":
			return "迷雾笼罩周围 %s，造成 %s 点伤害。\n沉默 %d 秒。"%[_metres(ad.radius),damage,e.silence]
		"wu_yong_e":
			return "有 %s 几率闪避敌人的普攻。"%_percent(e.evasion*rank)
		"wu_yong_r":
			return "在落点布下半径 %s的锁阵，维持 %d 秒。\n阵内敌人持续眩晕。"%[_metres(e.radius_ranks[i]),e.dur]
	return Defs.ability_desc(id,rank)

func setup(run_seed:int,heroes:Array,difficulty:=1)->void:
	_rng.seed = run_seed ^ 0x7A1619
	_keys = heroes.duplicate()
	gear.setup(run_seed,heroes,difficulty)
	talents.setup(heroes,difficulty)
	_info.clear()
	_seen.clear()
	_seen[""]={}
	_runes.clear()
	_team.clear()
	seals.chosen.clear()
	masteries.learned.clear()
	_total = {"attack":1.0,"hp":1.0,"speed":1.0,"haste":1.0,"skill":1.0,"leech":0.0}
	for key in _keys:
		_seen[key]={}
		_info[key] = profile(key)
		_runes[key] = []
		describe(key)
	seals.info=_info
	reset()

func reset()->void:
	_state.clear()
	for key in _keys:
		_state[key] = masteries.fresh(key)

func hero(key:String)->Dictionary:
	return _info[key]

func stats(_key:String)->Dictionary:
	return _total

func summary()->String:
	var n := 0
	for key in _keys:
		n += _runes[key].size()
	if masteries.learned.is_empty():
		return "变招 %d · 祝福 %d · 战印 %d"%[n,_team.size(),seals.chosen.size()]
	return "变招%d 进阶%d 祝福%d 战印%d"%[n,masteries.learned.size(),_team.size(),seals.chosen.size()]

func opening(host,done:Callable)->void:
	_choose_first(host,0,done)

func _choose_first(host,i:int,done:Callable)->void:
	if i>=_keys.size():
		done.call()
		return
	var key:String=_keys[i]
	var cards:Array=[]
	for index in 8:
		var rune:Dictionary=_info[key].runes[index]
		cards.append([rune.title,rune.opening,_gain.bind(host,key,index,_choose_first.bind(host,i+1,done)),rune.icon,
			{"hero":key,"glyph":index,"opening":true}])
	host.choice("%s · 起手变招"%_info[key].name,"八枚符文任选一枚，本局生效。",cards)

func _gain(host,key:String,index:int,done:Callable)->void:
	if key.is_empty():
		_team.append(index)
		for attr in BOONS[index][3]:
			_total[attr] += BOONS[index][3][attr]
	else:
		_runes[key].append(index)
		describe(key)
	host.sound("coin")
	done.call()

func _take(pool:Array):
	return pool.pop_at(_rng.randi_range(0,pool.size()-1))

func finale(host,done:Callable)->void:
	var key:String = _keys[0]
	masteries.offer(host,key,_info[key],_keys.size()==1,14,_state[key],_draw.bind(host,14,done))

func reward(host,floor_num:int,boss:bool,done:Callable)->void:
	var draw_next:=_draw.bind(host,floor_num,done)
	if boss:
		seals.offer(host,floor_num,draw_next)
		return
	if floor_num in [7,10]:
		var key:String = _keys[1 if floor_num==10 and _keys.size()>1 else 0]
		masteries.offer(host,key,_info[key],_keys.size()==1,floor_num,_state[key],draw_next)
		return
	draw_next.call()

func boon(id:int,owner:="")->Array:
	var row:Array=BOONS[id].duplicate()
	var ref:Dictionary=_info.get(owner if owner!="" else _keys[0],{})
	if not ref:return row
	if id in [Boon.BREATH,Boon.LAST_STAND]:
		var label:="前两门主动" if owner=="" and _keys.size()>1 else "%s和%s"%[ref.skills[ref.first].name,ref.skills[ref.second].name]
		row[2]=row[2].replace("Q 和 W",label)
	if id==Boon.TOAST and ref.finish!=3:
		var detail:String="暴击后（每十二秒一次）" if ref.finish<0 else "施放"+ref.skills[ref.finish].name+"后"
		row[2]=row[2].replace("施放大招后",detail)
	if id==Boon.BANNER and ref.finish!=3:
		row[2]=row[2].replace("大招冷却","暴击绝艺间隔" if ref.finish<0 else ref.skills[ref.finish].name+"冷却")
	return row

func _draw(host,floor_num:int,done:Callable)->void:
	# 起手一枚，决战前十四次三选一。最小专属池有十六枚，末次仍能给两枚不同的。
	var cards:Array=[]
	for key in _keys:
		for i in _deal(key,floor_num,2 if _keys.size()==1 else 1):
			var rune:Dictionary=_info[key].runes[i]
			cards.append([_info[key].name+"·"+rune.title,rune.detail,
				_gain.bind(host,key,i,done),rune.icon,{"hero":key,"glyph":i}])
	var idx:int=_deal("",floor_num,1).front()
	var row:Array=boon(idx)
	cards.append([row[1],row[2],_gain.bind(host,"",idx,done),row[0],{"boon":idx}])
	host.choice("第 %d 关 · 抽取符文"%floor_num,"全队 %d 级   /   三选一，同一招的不同符文可叠加。"%growth.level,cards)

# 只排除已拿到的符文。未选的看完一轮后可重抽，换轮时尽量避开上关刚亮过的。
func _deal(key:String,floor_num:int,count:int)->Array:
	var pool:=range(BOONS.size() if key.is_empty() else _info[key].runes.size())
	var owned:Array=_team if key.is_empty() else _runes[key]
	for i in owned:pool.erase(i)
	var seen:Dictionary=_seen[key]
	var result:=[]
	for slot in count:
		var fresh:=pool.filter(func(i):return not seen.has(i))
		if fresh.is_empty():
			fresh=pool.filter(func(i):return seen[i]<floor_num-1)
			if fresh.is_empty():fresh=pool.duplicate()
			seen.clear()
			for i in result:seen[i]=floor_num
		var chosen:int=_take(fresh)
		seen[chosen]=floor_num
		pool.erase(chosen)
		result.append(chosen)
	return result

func inspect(host,done:Callable)->void:
	# 变招、当前招式、全队收益和行装共用一本册子。翻页不经过奖励回调。
	host.choice("本局招式",summary(),[["返回战场","继续闯关",done]])
