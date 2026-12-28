extends RefCounted
## 双方同名英雄共用底表，关卡单独指定的属性优先。闯关名册仍限原七十二将。
const Extra=preload("res://chronicle/core/field_sustain.gd")
## 一级单次普攻不包括被动、祝福、科技和行装。基础秒伤按无被动的攻击间隔计算，最低 45。
const OPENING_ATTACK:={
	"hu_yanzhuo":70,
	"hua_rong":63,
	"hu_sanniang":57,"han_tao":57,"peng_qi":57,
	"ding_desun":56,"dong_ping":56,"shi_jin":56,"li_ying":56,
	"ruan_xiaowu":55,"yan_qing":55,"lu_zhishen":55,"lu_junyi":55,"guo_sheng":55,
	"guan_sheng":54,"zhang_qing":54,"bao_xu":54,"mu_chun":54,
	"zhang_heng":53,"xue_yong":53,"zhu_tong":53,"kong_liang":53,"suo_chao":53,
	"lin_chong":52,"mu_hong":52,"xuan_zan":52,"meng_kang":52,"wu_song":52,
	"ma_lin":51,"cai_qing":51,"yang_zhi":51,"yang_chun":51,
	"chai_jin":50,"li_kui":50,"xie_bao":50,"jiao_ting":50,"liu_tang":50,
	"tong_meng":49,"lei_heng":49,"shi_qian":49,"wang_ying":55,
	"deng_fei":48,"tao_zongwang":48,"li_zhong":48,"gu_dasao":48,"yang_xiong":50,
	"xu_ning":47,"shi_xiu":47,"zheng_tianshou":47,"li_jun":50,"wei_dingguo":95,
	"song_jiang":46,"zhang_shun":46,"yan_shun":46,"ling_zhen":126,
	"dai_zong":45,"zhu_wu":45,"zhang_qing_cai":45,"ruan_brother":45,"yue_he":50,"sun_erniang":50,
	"ruan_xiaoqi":50,"xie_zhen":50,"an_daoquan":50,"huangfu_duan":50,"kong_ming":50,
	"qin_ming":52,"zhu_fu":55,"jin_dajian":52,
	"gongsun_sheng":55,"tang_long":55,"wu_yong":55,
}

## 指定间隔沿用到普通战场。没有条目的好汉仍按各自兵种表出手。
const INTERVAL:={"li_kui":.95,"hu_yanzhuo":.93,"shi_jin":.89}
## 指定每阶终值的技能不再乘倍率。其余原生固定加攻被动共用普通闯关的倍率。
const FLAT_ATTACK:={"dong_ping_e":2.}
const FLAT_SCALE:=2.

## 一次普攻只掷一次骰子。chance 是最终百分数，power 是含普攻本身的总倍率。
## 附带的减甲、扩散和吸血仅由实际命中的近战暴击触发，不能传给次目标。
const CRITICAL:={
	"lu_junyi_e":{"chance":[35,45,55],"power":[1.8,1.9,2],"shred":[1,2,3]},
	"chai_jin_e":{"chance":[10,11,12],"power":[4,5,6]},
	"li_ying_r":{"chance":[32,40,48],"power":[1.8,1.9,2]},
	"suo_chao_e":{"chance":[32,42,52],"power":[1.8,1.9,2],"arc":[12,18,24]},
	"shi_jin_e":{"chance":[35,45,55],"power":[1.8,1.8,1.8]},
	"ruan_xiaowu_r":{"chance":[10,12,15],"power":[4,5,6]},
	"yan_qing_e":{"chance":[35,45,55],"power":[1.8,1.9,2]},
	"yan_shun_e":{"chance":[31,37,43],"power":[1.8,1.8,1.8]},
	"wang_ying_r":{"chance":[35,50,65],"power":[1.8,1.8,1.8],"drain":[4,6,8]},
	"cai_qing_e":{"chance":[35,45,55],"power":[1.8,1.8,1.8]},
	"sun_li_e":{"chance":[30,40,50],"power":[1.8,1.9,2]},
	"yang_lin_w":{"chance":[35,45,55],"power":[1.8,1.9,2]},
	"zhou_tong_w":{"chance":[32,42,52],"power":[1.8,1.9,2]},
	"shi_yong_e":{"chance":[35,45,55],"power":[1.8,1.9,2]},
	"duan_jingzhu_e":{"chance":[30,40,50],"power":[1.8,1.9,2]},
}

static func critical_text(id:String,rank:=0)->String:
	var row:Dictionary=CRITICAL[id]
	var i:=clampi(rank,1,3)-1
	var line:="暴击率 %s%%，暴伤 %s 倍"%[_number(row.chance,i,rank),_number(row.power,i,rank)]
	if row.has("shred"):line+="。暴击后减甲 %s，持续 2 秒，不叠加"%_number(row.shred,i,rank)
	if row.has("arc"):line+="。暴击向后方至多 2 人扩散普通攻击的 %s%%"%_number(row.arc,i,rank)
	if row.has("drain"):line+="。暴击按实际伤害吸血 %s%%"%_number(row.drain,i,rank)
	return line

static func _number(values:Array,index:int,rank:int)->String:
	if rank>0 or values[0]==values[2]:return str(values[index])
	return "%s/%s/%s"%values

## 名称、基础回复比例、触发条件、图标。天赋不占 QWER 技能槽。
const GIFTS:={
	"lin_chong":["阵前夺魁",.06,"突刺击杀先锋，或在点将期间击杀该先锋，额外回复 %s 气血。","lin_chrono"],
	"lu_zhishen":["金刚定心",.05,"一道地裂或一次回音震晕至少 4 人，回复 %s 气血。每 6 秒一次。","lu_zhishen_q"],
	"wu_song":["酒壮豪胆",.01,"自己或猛虎每击杀一敌攒一层酒意。饮酒时每层回复 %s 气血，最多 5 层。","wu_wine"],
	"li_kui":["血战不退",.04,"气血低于一半时，普攻按实际伤害额外吸血 %s。","li_brawn"],
	"hua_rong":["六矢归心",.05,"连续 6 次普攻命中 5 米外的敌人，回复 %s 气血。近射命中会中断。","hua_pin"],
	"gongsun_sheng":["久旱甘霖",.01,"站在自己的黑雨里，每满 1 秒回复 %s 气血。","gong_blackrain"],
	"wu_yong":["智珠归元",.01,"智珠穿阵后半秒回气。每命中一敌回复 %s 气血，最多计 5 人。","wu_yong_q"],
	"hu_sanniang":["双刀回春",.05,"飞索打将同时套中至少 3 人，4 秒内下一次普攻命中回复 %s 气血。","hu_sanniang_q"],
	"qin_ming":["雷回百脉",.05,"一道霹雳连枝击中至少 4 人，回复 %s 气血。","qin_ming_q"],
	"song_jiang":["及时甘雨",.03,"亲自施放号令或大招时，全队存活好汉额外回复 %s 气血。","song_rally"],
	"lu_junyi":["麒麟回气",0.03,"一轮枪走龙蛇连续两次扫中同一敌人，回复 %s 气血。每轮限一次。","lu_junyi_q"],
	"guan_sheng":["青龙饮水",0.04,"瞬移后三秒内，偃月刀普攻命中刚受怒涛影响的敌人，回复 %s 气血。每次瞬移一次。","guan_sheng_q"],
	"hu_yanzhuo":["解甲归鞭",0.02,"连环护甲吸收三次敌方普攻后回复 %s 气血。每次开盾限一次。","hu_yanzhuo_q"],
	"chai_jin":["庄客接应",0.02,"铁券结束时，若至少挡下三次攻击，回复 %s 气血。","chai_jin_q"],
	"li_ying":["五刀归匣",0.04,"普攻先后命中三名不同的减速敌人，回复 %s 气血。六秒内一次。","li_ying_q"],
	"zhu_tong":["龙鳞护心",0.02,"尾击击中正在燃烧的敌人，回复 %s 气血。每次施放一次。","zhu_tong_q"],
	"dong_ping":["双锋归一",0.04,"闪身后三秒内，双枪命中至少三人或一名先锋，回复 %s 气血。","dong_ping_q"],
	"zhang_qing":["石落归囊",0.03,"八米外掷出的神石命中首名敌人，回复 %s 气血。每枚一次。","zhang_qing_q"],
	"yang_zhi":["宝刀不老",0.04,"击破本人削甲的敌人，或在四秒内连砍该巨将三刀，回复 %s 气血。八秒一次。","yang_zhi_q"],
	"xu_ning":["金枪回势",0.04,"冲锋中穿过三名小兵或一名骑兵，回复 %s 气血。每次冲锋一次。","xu_ning_q"],
	"suo_chao":["先锋夺势",0.03,"叱喝命中三名敌人且护盾挡过一击，护盾结束时回复 %s 气血。","suo_chao_q"],
	"dai_zong":["甲马歇脚",0.04,"跑满十二米后普攻或冲锋命中，八秒一次，回复 %s 气血。位移跳跃不计。","dai_zong_q"],
	"liu_tang":["赤发酣战",0.04,"抢攻期间连续三刀命中同一敌人，回复 %s 气血。每次抢攻限一次。","liu_tang_q"],
	"shi_jin":["九龙换气",0.03,"腾跃落点与起跳处相隔四米，落地后首棍命中，回复 %s 气血。每跃一次。","shi_jin_q"],
	"mu_hong":["巨木回生",0.03,"拔树横扫同时命中三名刚被拉过的敌人，回复 %s 气血。每次横扫一次。","mu_hong_q"],
	"lei_heng":["插翅归林",0.03,"同一野斧命中三人后，本体首次打中其中一人，回复 %s 气血。每斧一次。","lei_heng_q"],
	"li_jun":["江心换息",0.04,"同一人先后吃到怒涛与猛锚的削甲，回复 %s 气血。每八秒一次。","li_jun_q"],
	"ruan_brother":["分水养身",0.04,"踏浪途中过三敌，落脚后两秒内普攻命中，回复 %s 气血。每冲一次。","ruan_brother_q"],
	"zhang_heng":["船头渔获",0.03,"网住三人并在网内打出一次急流，回复 %s 气血。每网一次。","zhang_heng_q"],
	"ruan_xiaowu":["刀隙偷生",0.03,"闪避成功后两秒内贴身砍中来敌，回复 %s 气血。每六秒一次。","ruan_xiaowu_q"],
	"zhang_shun":["浪里回气",0.03,"潜形期间从两个方向命中同一人，回复 %s 气血。每次潜形一次。","zhang_shun_q"],
	"ruan_xiaoqi":["水寨定心",0.04,"保持三秒未换目标后用重刺命中该敌，回复 %s 气血。每次重刺一次。","ruan_xiaoqi_q"],
	"yang_xiong":["病体回阳",0.03,"焦土内第一次普攻击中正被灼烧的敌人，回复 %s 气血。每片一次。","yang_xiong_q"],
	"shi_xiu":["拼命夺息",0.03,"斧风致盲期间成功避开一次普攻，回复 %s 气血。每阵一次。","shi_xiu_q"],
	"xie_zhen":["寒热相济",0.03,"毒液覆盖的敌人被冰火双喷命中，回复 %s 气血。每喷一次。","xie_zhen_q"],
	"xie_bao":["沙下喘息",0.03,"穿越带毒目标后在风沙中命中第一刀，回复 %s 气血。每六秒一次。","xie_bao_q"],
	"yan_qing":["燕返调息",0.03,"普攻破隐后从目标另一侧离开两米，回复 %s 气血。每次隐身一次。","yan_qing_q"],
	"zhu_wu":["阵眼回元",0.03,"护身罡吸收一次伤害后，三秒内踏罡移动至少四米，回复 %s 气血。每盾一次。","zhu_wu_q"],
	"xuan_zan":["卸鞍小憩",0.04,"冲撞掠过三名敌军后以踏阵收步，回复 %s 气血。每次冲撞一次。","xuan_zan_q"],
	"han_tao":["战魂返营",0.03,"一枪贯过三人后再普攻击中其中一人，回复 %s 气血。每六秒一次。","han_tao_q"],
	"peng_qi":["钩下得生",0.03,"从五米外拖回一名敌人并在两秒内砍中，回复 %s 气血。每钩一次。","peng_qi_q"],
	"wei_dingguo":["踏火回营",0.03,"从自己的火径外绕回起点并普攻命中，回复 %s 气血。每八秒一次。","wei_dingguo_q"],
	"deng_fei":["铁轮归位",0.03,"齿轮击退后钩回同一目标，回复 %s 气血。每次齿轮一次。","deng_fei_q"],
	"yan_shun":["兽群回巢",0.03,"号令同时覆盖两虎或虎形本体和一虎，回复 %s 气血。每次号令一次。","yan_shun_q"],
	"ling_zhen":["稳住炮架",0.03,"连炮持续到第三轮且该轮命中，回复 %s 气血。每次架炮限一次。","ling_zhen_q"],
	"guo_sheng":["戟尾归元",0.03,"血环推出三人后用投枪命中其中一人，回复 %s 气血。每环一次。","guo_sheng_q"],
	"an_daoquan":["妙手自调",0.02,"影波先后命中友方和敌方各一次，本人也算友方，回复 %s 气血。每波一次。","an_daoquan_q"],
	"huangfu_duan":["兽医随诊",0.02,"身旁有受伤召唤兽时，第一次鞭中其对手，回复 %s 气血。每六秒一次。","huangfu_duan_q"],
	"wang_ying":["矮虎回火",0.03,"本次点火后，首记火场内普攻暴击时，回复 %s 气血。","wang_ying_q"],
	"bao_xu":["静电归身",0.03,"一把旋涡拉中两敌后，普攻命中其中一人，回复 %s 气血。每次旋涡一次。","bao_xu_q"],
	"kong_ming":["归巢余温",0.03,"俯冲穿过自己的灵火再普攻一次，回复 %s 气血。每次俯冲一次。","kong_ming_q"],
	"kong_liang":["烬火归元",0.03,"刀斩命中正被自己火链灼烧的人，回复 %s 气血。每次连斩一次。","kong_liang_q"],
	"jin_dajian":["巧匠歇手",0.03,"致盲的敌人普攻落空后，再用火箭命中他，回复 %s 气血。每枚一次。","jin_dajian_q"],
	"ma_lin":["笛声换气",0.03,"盾撞把敌人推至实墙附近后用乱刺命中，回复 %s 气血。每撞一次。","ma_lin_q"],
	"tong_meng":["蜃气调息",0.03,"同一水雷跳过三人且命中受控目标，回复 %s 气血。每条雷一次。","tong_meng_q"],
	"meng_kang":["甲板回风",0.03,"导弹击中四米外敌人，三秒内同一人又被普攻击中，回复 %s 气血。每弹一次。","meng_kang_q"],
	"yang_chun":["蛇蜕回春",0.03,"灵蛇完整跳过三名不同敌人，随后首发普攻命中，回复 %s 气血。每蛇一次。","yang_chun_q"],
	"zheng_tianshou":["阴阳换气",0.03,"役鬼首次打中处于阴脉中的敌人，回复 %s 气血。每次阴脉一次。","zheng_tianshou_q"],
	"tao_zongwang":["泥里养息",0.03,"一记裂沟命中三名沾泥的敌人，回复 %s 气血。每次掘沟一次。","tao_zongwang_q"],
	"yue_he":["歇哨回气",0.03,"跃过敌人后三秒内用霰珠击退至少两人，回复 %s 气血。每跃一次。","yue_he_q"],
	"ding_desun":["火里夺生",0.03,"半血以下开狂血，随后三次普攻命中，回复 %s 气血。每次狂血一次。","ding_desun_q"],
	"mu_chun":["缠手调息",0.03,"把人拉近后连续两次普攻同一人，回复 %s 气血。每次擒拿一次。","mu_chun_q"],
	"xue_yong":["伏击散瘀",0.03,"闪入自己的灵纹范围后普攻击中一人，回复 %s 气血。每次伏击一次。","xue_yong_q"],
	"li_zhong":["雪中热拳",0.03,"滚雪撞过两人后虎拳命中任一人，回复 %s 气血。每次滚雪一次。","li_zhong_q"],
	"tang_long":["收索回火",0.03,"钩回敌人后再借索移出三米，回复 %s 气血。每六秒一次。","tang_long_q"],
	"zhu_fu":["墨尽回甘",0.03,"墨盾挡伤后用判命一笔同时贯穿两人，回复 %s 气血。每盾一次。","zhu_fu_q"],
	"cai_qing":["花下凝神",0.03,"追命命中过去三秒被自己长箭穿过的敌人，回复 %s 气血。每支追命一次。","cai_qing_q"],
	"jiao_ting":["卸力吐纳",0.03,"四秒内推开又拉回同一敌兵，巨将只记命中，回复 %s 气血。每八秒一次。","jiao_ting_q"],
	"gu_dasao":["庄中接应",0.03,"踏青落在庄客或自己的藤墙附近后首次命中，回复 %s 气血。每次踏青一次。","gu_dasao_q"],
	"zhang_qing_cai":["采药尝新",0.03,"毒桩命中自己刚用毒箭击中的目标，回复 %s 气血。每座桩每八秒一次。","zhang_qing_cai_q"],
	"sun_erniang":["寒夜温酒",0.03,"寒衾吸收一次伤害后，碎冰镖至少击中两人，回复 %s 气血。每次护盾一次。","sun_erniang_q"],
	"shi_qian":["偷营得手",0.03,"普攻破隐命中被飞刃缠过的敌人，回复 %s 气血。每次隐身一次。","shi_qian_q"],
}

static func opening(key:String,original:float)->float:
	if OPENING_ATTACK.has(key):return OPENING_ATTACK[key]
	if Extra.TABLE.has(key):return Extra.TABLE[key][0]
	return original

static func field_title(key:String)->String:
	return GIFTS[key][0] if GIFTS.has(key) else Extra.entry(key)[1]

static func field_text(key:String,abilities:Dictionary={})->String:
	if not GIFTS.has(key):
		var row:=Extra.entry(key)
		return Extra.describe(row,abilities.get(row[6],{}).get("name","首招"))
	var gift:Array=GIFTS[key]
	var text:String=gift[2]%("%d%%"%roundi(float(gift[1])*100.))
	return text.replace("巨将","敌将").replace("先锋","敌将")
