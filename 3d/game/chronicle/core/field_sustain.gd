extends RefCounted
## 普通战场中不在闯关名册的英雄。每行依次为基础攻击、天赋名、触发条件、门槛、回复百分数、冷却秒数、技能图标。
## 天赋只观察已经生效的攻击和移动，不施法、不掷骰、不生成额外伤害。进度保存在本单位的战斗行。
enum { EVERY, PRESS, ANSWER, REVENGE, HURT, CAST, CRIT, CHANGE, LOW, FAR, STRIDE, CROWD, EXECUTE, EVADE }
const TABLE:={
	"huang_xin":[51,"镇山定魄",CAST,1,3,8,"huang_xin_q"],
	"sun_li":[55,"鞭鸣定心",CRIT,1,2,6,"sun_li_e"],
	"hao_siwen":[49,"玄甲留气",HURT,4,3,7,"hao_siwen_e"],
	"shan_tinggui":[56,"圣水回澜",CHANGE,3,3,7,"shan_tinggui_w"],
	"xiao_rang":[50,"落笔成章",CAST,1,3,7,"xiao_rang_q"],
	"pei_xuan":[46,"断狱追书",PRESS,4,3,8,"pei_xuan_w"],
	"ou_peng":[55,"金翅逐风",STRIDE,7,2,6,"ou_peng_w"],
	"yang_lin":[52,"暗镖回手",CAST,1,3,7,"yang_lin_q"],
	"jiang_jing":[45,"珠算归元",EVERY,5,3,7,"jiang_jing_q"],
	"lu_fang":[55,"对戟还锋",REVENGE,1,3,7,"lu_fang_e"],
	"fan_rui":[52,"掩雾摄魄",CAST,1,3,8,"fan_rui_q"],
	"xiang_chong":[53,"飞盾换势",CHANGE,2,3,7,"xiang_chong_q"],
	"li_gun":[52,"星火续锋",PRESS,5,4,8,"li_gun_e"],
	"tong_wei":[50,"翻江吐息",LOW,3,4,7,"tong_wei_q"],
	"hou_jian":[47,"穿针引线",CHANGE,2,2,6,"hou_jian_q"],
	"chen_da":[52,"跳涧夺势",STRIDE,5,3,8,"chen_da_r"],
	"song_qing":[50,"设筵留盏",CAST,1,3,7,"song_qing_q"],
	"gong_wang":[57,"花斑围猎",CROWD,3,3,6,"gong_wang_q"],
	"cao_zheng":[46,"操刀解牛",EXECUTE,1,3,6,"cao_zheng_r"],
	"song_wan":[50,"云里回身",CROWD,2,3,7,"song_wan_q"],
	"du_qian":[52,"摸天借力",HURT,5,4,7,"du_qian_e"],
	"shi_en":[48,"快活回拳",ANSWER,1,3,6,"shi_en_q"],
	"zhou_tong":[52,"月刃回旋",CRIT,1,2,6,"zhou_tong_w"],
	"du_xing":[49,"鬼面折冲",STRIDE,6,3,8,"du_xing_w"],
	"zou_yuan":[55,"独角困斗",LOW,4,4,7,"zou_yuan_e"],
	"zou_run":[49,"撞阵回身",ANSWER,1,3,7,"zou_run_q"],
	"zhu_gui":[54,"旱地惊雷",CAST,1,3,8,"zhu_gui_q"],
	"cai_fu":[52,"铁臂行刑",EXECUTE,1,4,8,"cai_fu_q"],
	"li_li":[54,"催命连环",FAR,3,3,7,"li_li_q"],
	"li_yun":[54,"青眼踏夜",PRESS,4,3,8,"li_yun_e"],
	"shi_yong":[53,"石将镇心",CRIT,1,3,7,"shi_yong_e"],
	"sun_xin":[51,"护身还击",REVENGE,1,3,7,"sun_xin_w"],
	"wang_dingliu":[45,"水面疾行",STRIDE,7,3,8,"wang_dingliu_q"],
	"yu_baosi":[53,"护旗不退",CROWD,3,4,8,"yu_baosi_q"],
	"bai_sheng":[50,"暗丸藏酒",CAST,1,3,7,"bai_sheng_q"],
	"duan_jingzhu":[55,"蹄风回雪",STRIDE,8,3,8,"duan_jingzhu_q"],
	# 名册外的剧情英雄和军中将领。
	"gao_qiu":[51,"太尉督阵",EVERY,5,3,9,"guan_barrage"],
	"chao_gai":[51,"天王压阵",CROWD,3,4,8,"chao_rally"],
	"cai_jiu":[45,"急诏护身",LOW,2,3,8,"song_rally"],
	"zhu_long":[51,"长房守寨",PRESS,4,3,7,"jd_lance"],
	"zhu_hu":[52,"虎踞庄门",REVENGE,1,3,7,"li_brawn"],
	"zhu_biao":[50,"走马穿杨",FAR,4,4,8,"hua_pin"],
	"luan_tingyu":[56,"铁棒破围",CROWD,3,4,8,"luan_smash"],
	"zhu_zhaofeng":[63,"祝家死守",HURT,5,3,9,"song_lead"],
	"lu_qian":[48,"反手藏锋",ANSWER,1,3,8,"wu_blades"],
	"jiang_menshen":[53,"拳响回气",PRESS,3,3,9,"jiang_smash"],
	"zhang_tuanlian":[50,"刀下夺势",EXECUTE,1,3,7,"li_axes"],
	"shi_wengong":[63,"连枪饮风",EVERY,4,3,9,"shi_spear"],
	"wang_huan":[51,"老骥伏枥",LOW,3,4,8,"jd_lance"],
	"xu_jing":[49,"长枪锁敌",PRESS,4,3,7,"jd_lance"],
	"wang_wende":[51,"驰骑换气",STRIDE,6,3,8,"jd_charge"],
	"mei_zhan":[53,"三尖回马",CHANGE,2,3,8,"jd_lance"],
	"zhang_kai":[77,"箭引长风",FAR,3,3,8,"guan_barrage"],
	"yang_wen":[49,"横槊拒敌",REVENGE,1,3,7,"jd_lance"],
	"li_congji":[51,"破阵还军",STRIDE,7,3,8,"jd_charge"],
	"xiang_yuanzhen":[73,"飞矢连营",PRESS,3,3,8,"guan_barrage"],
	"jing_zhong":[49,"列阵持戈",HURT,4,3,8,"jd_lance"],
	"duan_pengju":[51,"奔骑踏营",CROWD,2,3,8,"jd_charge"],
	"tong_guan":[56,"鼓震军心",EVERY,5,3,10,"tong_drums"],
	"wen_da":[51,"迎锋再战",ANSWER,1,3,8,"jd_lance"],
}
const FALLBACK:=[0,"久战回气",EVERY,5,3,8,"song_rally"]
# 黄泥冈、江州和快活林会换掉招式。按实际携带的技能辨认，避免同一英雄在其他章节也被替换。
# 第一列是原版天赋用到的招式，第二列的末项必须出现在本场技能槽内。
const SPECIAL_KITS:={
	"wu_yong":["wu_yong_q",[0,"藏锋养神",EVADE,1,3,7,"wu_yong_e"]],
	"gongsun_sheng":["gong_blackrain",[0,"劈风吐纳",CAST,1,3,8,"ruan_xiaowu_w"]],
	"ruan_xiaoer":["ruan_brother_q",[0,"截浪回身",CAST,1,4,8,"ruan_xiaowu_q"]],
	"ruan_xiaoqi":["ruan_xiaoqi_r",[0,"枪定水寨",PRESS,3,4,8,"ruan_xiaoqi_q"]],
	"yang_zhi":["yang_zhi_r",[0,"护纲连刀",PRESS,3,4,8,"yang_zhi_q"]],
	"yan_shun":["yan_shun_q",[0,"虎啸振胆",CAST,1,3,8,"yan_shun_w"]],
	"zhang_heng":["zhang_heng_e",[0,"收网还气",CAST,1,3,8,"zhang_heng_w"]],
	"zhang_shun":["zhang_shun_q",[0,"扑浪回气",CAST,1,3,8,"zhang_shun_w"]],
	"wu_song":["wu_wine",[0,"直拳调息",CAST,1,3,7,"mengzhou_punch"]],
}
const METER:=16.
const STEPS:=30

static func entry(key:String)->Array:
	return TABLE.get(key,FALLBACK)

static func special(key:String,slots:Array)->Array:
	if not SPECIAL_KITS.has(key):return []
	var kit:Array=SPECIAL_KITS[key]
	var has_replacement:=false
	for slot in slots:
		if slot.id==kit[0]:return []
		if slot.id==kit[1][6]:has_replacement=true
	return kit[1] if has_replacement else []

static func condition(row:Array,skill:String)->String:
	var n:int=row[3]
	match row[2]:
		EVERY:return "普攻命中 %d 次"%n
		PRESS:return "连续普攻命中同一敌人 %d 次"%n
		ANSWER:return "被敌方普攻打伤后，4 秒内普攻命中"
		REVENGE:return "被普攻打伤后，4 秒内普攻命中最近的出手者"
		HURT:return "被敌方普攻打伤 %d 次"%n
		CAST:return "施放「%s」后，5 秒内普攻命中"%skill
		CRIT:return "普攻打出暴击"
		CHANGE:return "普攻连续换目标 %d 次"%n
		LOW:return "气血不足一半时普攻命中 %d 次"%n
		FAR:return "在 5 米外普攻命中 %d 次"%n
		STRIDE:return "累计行进 %d 米后普攻命中"%n
		CROWD:return "身边 5 米内有至少 %d 名敌人时普攻命中"%n
		EXECUTE:return "普攻击败敌人"
		EVADE:return "闪避敌方普攻后，4 秒内普攻命中"
	return ""

static func describe(row:Array,skill:String)->String:
	return "%s，回复 %d%% 气血。每 %d 秒一次。"%[condition(row,skill),row[4],row[5]]

static func _count(state:Dictionary,n:int)->bool:
	state.count=state.get("count",0)+1
	return state.count>=n

static func _ready(h:Dictionary,now:int)->bool:
	return h.unit.hp>0. and h.state.get("until",0)<=now

static func _grant(h:Dictionary,now:int)->void:
	var row:Array=h.extra
	var u=h.unit
	h.state.clear()
	if u.hp<=0. or u.hp>=u.max_hp:return
	h.state.until=now+row[5]*STEPS
	u.heal(u.max_hp*row[4]*.01,u,"hero_gift")

static func cast(h:Dictionary,now:int,id:String)->void:
	if h.extra[2]==CAST and id==h.extra[6] and _ready(h,now):
		h.state.window=now+5*STEPS

static func evaded(h:Dictionary,now:int)->void:
	if h.extra[2]==EVADE and _ready(h,now):h.state.window=now+4*STEPS

static func move(h:Dictionary,now:int)->void:
	if h.extra[2]!=STRIDE:return
	var p:Vector2=h.unit.position
	var delta:=p.distance_to(h.state.get("origin",p))
	h.state.origin=p
	if not _ready(h,now) or delta>METER*2.:return
	h.state.walked=minf(h.extra[3]*METER,h.state.get("walked",0.)+delta)

static func struck(h:Dictionary,attacker,now:int)->void:
	if not _ready(h,now):return
	match h.extra[2]:
		ANSWER,REVENGE:
			h.state.answer=attacker.entity_id
			h.state.window=now+4*STEPS
		HURT:
			if _count(h.state,h.extra[3]):_grant(h,now)

static func hit(h:Dictionary,target,critical:bool,now:int,field)->void:
	if not _ready(h,now):return
	var row:Array=h.extra
	var n:int=row[3]
	var state:Dictionary=h.state
	var u=h.unit
	var id:int=target.entity_id
	var success:=false
	match row[2]:
		EVERY:success=_count(state,n)
		PRESS:
			if state.get("target",-1)!=id:state.count=0
			state.target=id
			success=_count(state,n)
		ANSWER,CAST,EVADE:success=state.get("window",-1)>now
		REVENGE:success=state.get("window",-1)>now and state.get("answer",-1)==id
		CRIT:success=critical
		CHANGE:
			if state.get("target",id)==id:state.count=0
			else:success=_count(state,n)
			state.target=id
		LOW:
			if u.hp<u.max_hp*.5:success=_count(state,n)
		FAR:
			if u.position.distance_to(target.position)>=5.*METER:success=_count(state,n)
		STRIDE:success=state.get("walked",0.)>=n*METER
		CROWD:success=field._near(u.position,5.*METER,target,u.faction).size()+(1 if u.position.distance_to(target.position)<=5.*METER else 0)>=n
		EXECUTE:success=target.hp<=0.
	if success:_grant(h,now)

static func status(h:Dictionary,now:int)->Dictionary:
	var row:Array=h.extra
	var state:Dictionary=h.state
	var cooldown:int=state.get("until",0)-now
	var timer:int=state.get("window",0)-now
	var duration:=float(row[5])
	var label:="冷却中" if cooldown>0 else ""
	var stacks:int=state.get("count",0)
	if timer>0 and cooldown<=0:
		label="反击时机" if row[2]==REVENGE else "下次普攻可回复"
		cooldown=timer
		duration=5. if row[2]==CAST else 4.
	if row[2]==STRIDE:stacks=floori(state.get("walked",0.)/METER)
	return {"stacks":stacks,"label":label,"seconds":cooldown/30. if cooldown>0 else -1.,"span":duration}
