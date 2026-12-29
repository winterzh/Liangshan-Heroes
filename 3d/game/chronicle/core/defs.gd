class_name Defs
const HeroTraits=preload("res://chronicle/core/hero_traits.gd")
## 敌方圆形、环形危险区从亮起到判定的速率。各档先取原时长，再换算一次。
const CIRCLE_SPEED:=1.2

static func circle_steps(steps:int)->int:
	return maxi(1,roundi(steps/CIRCLE_SPEED))

## 全战役单位与技能中央注册表。关卡按 key 引用；技能用数据化 effect 描述，
## 由 SagaBattle._do_ability 统一结算，无需为每个技能写分支。

# 单位定义。字段：name,hp,atk,cd(出手间隔),range(像素),speed,
# ranged,cavalry,hero,bonus_cav,aura("atk"/"speed"),aura_r,aura_p,building,ability,radius,
# 以及关卡用标签：objective/captive/noncombat/scout/porter/elite_guard。
const UNITS := {
	# ---- 通用troops / 梁山主将（第5关及复用） ----
	"song_jiang": {"name": "宋江", "hp": 280, "atk": 18, "cd": 0.9, "range": 26, "speed": 78,
		"hero": true, "aura": "atk", "aura_r": 210, "aura_p": 1.25, "radius": 13, "ability": "song_rally",
		"abilities": ["song_rally", "song_banner", "song_fire", "song_lead"],
		"hero_trainable": true, "pop": 3, "cost_gold": 160, "cost_wood": 40, "train_time": 38.0, "trained_at": "hall", "min_age": 1},
	"wu_yong": {"name": "吴用", "hp": 150, "atk": 11, "cd": 1.2, "range": 200, "speed": 78,
		"ranged": true, "hero": true, "aura": "speed", "aura_r": 170, "aura_p": 1.15, "radius": 12, "ability": "wu_fire", "abilities": ["wu_yong_q", "wu_yong_w", "wu_yong_e", "wu_yong_r"], "hero_trainable": true, "pop": 3, "cost_gold": 190, "cost_wood": 40, "train_time": 40, "trained_at": "hall", "min_age": 1},
	"lin_chong": {"name": "林冲", "hp": 320, "atk": 24, "cd": 0.8, "range": 30, "speed": 88,
		"hero": true, "bonus_cav": 1.0, "radius": 13, "ability": "lin_sweep",
		"abilities": ["lin_thrust", "lin_sweep", "lin_predator", "lin_chrono"],
		"hero_trainable": true, "pop": 3, "cost_gold": 156, "cost_wood": 32, "train_time": 38.0, "trained_at": "hall", "min_age": 1},
	"hua_rong": {"name": "花荣", "hp": 180, "atk": 16, "cd": 0.9, "range": 230, "speed": 82,
		"ranged": true, "hero": true, "radius": 12, "ability": "hua_shot",
		"abilities": ["hua_blink", "hua_rain", "hua_pin", "hua_blade"],
		"hero_trainable": true, "pop": 3, "cost_gold": 152, "cost_wood": 44, "train_time": 36.0, "trained_at": "hall", "min_age": 1},
	# 兵种价 2026-07 rebalance：英雄(150-200金)战力远超同价兵堆 → 全线降兵价约 35% 对齐性价比；
	# 攻城械(后期兵)改以木为主，给后期积压的木头一个刚性去向。英雄价与复活价保持不动。
	"liang_dao": {"name": "朴刀手", "hp": 110, "atk": 12, "cd": 1.0, "range": 24, "speed": 72,
		"pop": 1, "cost_gold": 25, "cost_wood": 8, "train_time": 16.0, "trained_at": "barracks"},
	"liang_qiang": {"name": "长枪手", "hp": 115, "atk": 10, "cd": 1.1, "range": 30, "speed": 66, "bonus_cav": 2.2,
		"pop": 1, "cost_gold": 24, "cost_wood": 14, "train_time": 17.0, "trained_at": "barracks"},
	"liang_gong": {"name": "弓手", "hp": 65, "atk": 10, "cd": 1.4, "range": 185, "speed": 74, "ranged": true, "radius": 10,
		"pop": 1, "cost_gold": 24, "cost_wood": 14, "train_time": 16.0, "trained_at": "barracks"},
	"guan_dao": {"name": "官军刀盾兵", "hp": 85, "atk": 9, "cd": 1.0, "range": 24, "speed": 64},
	"guan_gong": {"name": "官军弓手", "hp": 55, "atk": 7, "cd": 1.4, "range": 165, "speed": 64, "ranged": true, "radius": 10},
	"guan_qi": {"name": "官军骑兵", "hp": 200, "atk": 13, "cd": 1.0, "range": 26, "speed": 112,
		"cavalry": true, "radius": 13, "weapon_profile": "spear"},
	"gao_qiu": {"name": "高俅", "hp": 1830, "atk": 51, "cd": 0.8, "range": 30, "speed": 95,
		"hero": true, "cavalry": true, "aura": "atk", "aura_r": 200, "aura_p": 1.2, "radius": 15,
		"ability": "guan_charge",
		"abilities": ["guan_barrage", "guan_charge", "guan_valor", "guan_rally"]},
	"hall": {"name": "聚义厅", "hp": 1500, "atk": 0, "building": true, "radius": 58, "drop_off": true, "is_main_base": true,
		"produces": ["lou_luo", "song_jiang", "lin_chong", "hua_rong", "li_kui", "gongsun_sheng", "wu_song"], "is_altar": true,
		"researches": ["tech_age2", "tech_age3", "tech_gather"], "garrison_cap": 10},

	# ---- 召唤物（技能产出，不可训练；血/攻在召唤时按等级覆盖） ----
	"tiger_summon": {"name": "猛虎", "hp": 150, "atk": 15, "cd": 0.95, "range": 26, "speed": 116,
		"cavalry": true, "radius": 13, "pop": 0, "xp": 18},
	"dragon_summon": {"name": "金龙", "hp": 165, "atk": 12, "cd": 1.1, "range": 190, "speed": 96,
		"ranged": true, "proj_kind": "fireball", "splash": 50.0,
		"radius": 18, "pop": 0, "xp": 30, "summon_kind": "dragon"},

	# ---- 第1关 智取生辰纲 ----
	"chao_gai": {"name": "晁盖", "hp": 300, "atk": 19, "cd": 0.85, "range": 28, "speed": 80,
		"hero": true, "aura": "atk", "aura_r": 180, "aura_p": 1.25, "radius": 13, "ability": "chao_rally"},
	"gongsun_sheng": {"name": "公孙胜", "hp": 165, "atk": 12, "cd": 1.2, "range": 200, "speed": 78,
		"ranged": true, "hero": true, "aura": "speed", "aura_r": 175, "aura_p": 1.15, "radius": 12, "ability": "gongsun_thunder",
		"proj_kind": "fireball",
		"abilities": ["gong_blackrain", "gong_icewall", "gong_slow", "gong_dragon"],
		"hero_trainable": true, "pop": 3, "cost_gold": 168, "cost_wood": 56, "train_time": 40.0, "trained_at": "hall", "min_age": 1},
	"liu_tang": {"name": "刘唐", "hp": 210, "atk": 22, "cd": 0.8, "range": 26, "speed": 86, "hero": true, "radius": 13, "ability": "liu_cleave", "abilities": ["liu_tang_q", "liu_tang_w", "liu_tang_e", "liu_tang_r"], "hero_trainable": true, "pop": 3, "cost_gold": 175, "cost_wood": 34, "train_time": 40, "trained_at": "hall", "min_age": 1},
	"ruan_brother": {"name": "阮氏好汉", "hp": 130, "atk": 14, "cd": 0.9, "range": 26, "speed": 92, "radius": 11, "abilities": ["ruan_brother_q", "ruan_brother_w", "ruan_brother_e", "ruan_brother_r"], "hero_trainable": true, "pop": 3, "cost_gold": 188, "cost_wood": 36, "train_time": 40, "trained_at": "hall", "min_age": 1},
	"bai_sheng": {"name": "白胜", "hp": 70, "atk": 8, "cd": 1.1, "range": 24, "speed": 96, "radius": 10, "scout": true, "ability": "bai_drug", "abilities": ["bai_sheng_q", "bai_sheng_w", "bai_sheng_e", "bai_sheng_r"], "hero_trainable": true, "pop": 3, "cost_gold": 165, "cost_wood": 30, "train_time": 38, "trained_at": "hall", "min_age": 1},
	"yang_zhi": {"name": "杨志", "hp": 360, "atk": 23, "cd": 0.8, "range": 30, "speed": 90, "hero": true, "radius": 14, "elite_guard": true, "abilities": ["yang_zhi_q", "yang_zhi_w", "yang_zhi_e", "yang_zhi_r"], "hero_trainable": true, "pop": 3, "cost_gold": 170, "cost_wood": 34, "train_time": 40, "trained_at": "hall", "min_age": 1},
	"yu_hou": {"name": "虞候", "hp": 95, "atk": 11, "cd": 1.0, "range": 26, "speed": 70, "radius": 11},
	"jun_han": {"name": "军汉", "hp": 80, "atk": 9, "cd": 1.1, "range": 24, "speed": 64, "radius": 10, "porter": true},
	"lao_duguan": {"name": "老都管", "hp": 70, "atk": 4, "cd": 1.4, "range": 24, "speed": 58, "radius": 10, "noncombat": true},
	"treasure_cart": {"name": "生辰纲宝车", "hp": 900, "atk": 0, "building": true, "radius": 20, "objective": true},

	# ---- 第2关 江州劫法场 ----
	"li_kui": {"name": "李逵", "hp": 320, "atk": 21, "cd": 0.75, "range": 28, "speed": 80, "hero": true, "radius": 13, "ability": "li_berserk",
		"abilities": ["li_axes", "li_charge", "li_brawn", "li_fury"],
		"hero_trainable": true, "pop": 3, "cost_gold": 148, "cost_wood": 24, "train_time": 36.0, "trained_at": "hall", "min_age": 1},
	"dai_zong": {"name": "戴宗", "hp": 200, "atk": 15, "cd": 0.9, "range": 26, "speed": 150,
		"hero": true, "aura": "speed", "aura_r": 180, "aura_p": 1.15, "radius": 12, "ability": "dai_dash", "abilities": ["dai_zong_q", "dai_zong_w", "dai_zong_e", "dai_zong_r"], "hero_trainable": true, "pop": 3, "cost_gold": 175, "cost_wood": 34, "train_time": 40, "trained_at": "hall", "min_age": 1},
	"zhang_shun": {"name": "张顺", "hp": 210, "atk": 16, "cd": 0.85, "range": 26, "speed": 88, "hero": true, "radius": 12, "ability": "zhang_drag", "abilities": ["zhang_shun_q", "zhang_shun_w", "zhang_shun_e", "zhang_shun_r"], "hero_trainable": true, "pop": 3, "cost_gold": 190, "cost_wood": 34, "train_time": 40, "trained_at": "hall", "min_age": 1},
	"yan_shun": {"name": "燕顺", "hp": 190, "atk": 16, "cd": 0.85, "range": 28, "speed": 78, "hero": true, "radius": 12, "abilities": ["yan_shun_q", "yan_shun_w", "yan_shun_e", "yan_shun_r"], "hero_trainable": true, "pop": 3, "cost_gold": 175, "cost_wood": 40, "train_time": 40, "trained_at": "hall", "min_age": 1},
	"guan_zhanzi": {"name": "刽子手", "hp": 130, "atk": 14, "cd": 1.1, "range": 26, "speed": 60, "radius": 12},
	# 攻城投石车：射程很远、移速慢；对箭楼 ×3 伤害(仅箭楼，其余建筑/单位无加成)，约 5 下拆一座箭楼。
	"siege_cata": {"name": "投石车", "hp": 260, "atk": 47, "cd": 3.0, "range": 280, "speed": 32, "ranged": true,
		"radius": 16, "vs_tower": 3.0, "vs_hero": 0.3, "xp": 30.0,
		"pop": 3, "cost_gold": 100, "cost_wood": 75, "train_time": 30.0, "trained_at": "siege_workshop", "min_age": 3},
	# 撞车：硬克制攻城——对一切建筑 ×8 巨伤、护甲厚抗箭，但对人只挠痒(atk低)且移速慢，必须有兵护着推。
	"siege_ram": {"name": "撞车", "hp": 380, "atk": 6, "cd": 2.0, "range": 30, "speed": 30,
		"radius": 16, "vs_building": 8.0, "vs_hero": 0.3, "xp": 26.0,
		"pop": 3, "cost_gold": 70, "cost_wood": 90, "train_time": 26.0, "trained_at": "siege_workshop", "min_age": 3},
	"guan_laozi": {"name": "江州牢子", "hp": 80, "atk": 9, "cd": 1.05, "range": 24, "speed": 62, "radius": 11},
	"cai_jiu": {"name": "蔡九知府", "hp": 260, "atk": 12, "cd": 1.0, "range": 26, "speed": 70,
		"hero": true, "aura": "atk", "aura_r": 180, "aura_p": 1.2, "radius": 13},
	"scaffold": {"name": "法场刑台", "hp": 1200, "atk": 0, "building": true, "radius": 46},
	"song_jiang_bound": {"name": "宋江", "hp": 200, "atk": 0, "building": true, "radius": 13, "captive": true},
	"dai_zong_bound": {"name": "戴宗", "hp": 150, "atk": 0, "building": true, "radius": 12, "captive": true},

	# ---- 第3关 三打祝家庄 ----
	"shi_xiu": {"name": "石秀", "hp": 230, "atk": 19, "cd": 0.85, "range": 26, "speed": 86, "hero": true, "radius": 12, "ability": "shi_xiu_path", "abilities": ["shi_xiu_q", "shi_xiu_w", "shi_xiu_e", "shi_xiu_r"], "hero_trainable": true, "pop": 3, "cost_gold": 194, "cost_wood": 36, "train_time": 40, "trained_at": "hall", "min_age": 1},
	"zhu_long": {"name": "祝龙", "hp": 1200, "atk": 51, "cd": 0.85, "range": 30, "speed": 108, "cavalry": true, "hero": true, "radius": 13},
	"zhu_hu": {"name": "祝虎", "hp": 320, "atk": 20, "cd": 0.9, "range": 28, "speed": 106, "cavalry": true,
		"hero": true, "aura": "atk", "aura_r": 180, "aura_p": 1.2, "radius": 13},
	"zhu_biao": {"name": "祝彪", "hp": 800, "atk": 39, "cd": 1.1, "range": 210, "speed": 96, "ranged": true, "hero": true, "radius": 12},
	"luan_tingyu": {"name": "栾廷玉", "hp": 1400, "atk": 56, "cd": 1.0, "range": 30, "speed": 80, "hero": true, "radius": 13, "ability": "luan_smash",
		"abilities": ["luan_smash", "guan_charge", "guan_valor", "guan_fury"]},
	"zhu_zhaofeng": {"name": "祝朝奉", "hp": 670, "atk": 28, "cd": 1.4, "range": 28, "speed": 60, "hero": true, "radius": 12},
	"hu_sanniang": {"name": "扈三娘", "hp": 420, "atk": 42, "cd": 0.8, "range": 26, "speed": 112, "cavalry": true, "hero": true, "radius": 13, "abilities": ["hu_sanniang_q", "hu_sanniang_w", "hu_sanniang_e", "hu_sanniang_r"], "hero_trainable": true, "pop": 3, "cost_gold": 200, "cost_wood": 45, "train_time": 40, "trained_at": "hall", "min_age": 1},
	"zhu_keke": {"name": "祝家庄客", "hp": 95, "atk": 11, "cd": 1.0, "range": 24, "speed": 66},
	"zhu_gong": {"name": "祝家弓手", "hp": 60, "atk": 9, "cd": 1.4, "range": 180, "speed": 64, "ranged": true, "radius": 10},
	"zhu_qi": {"name": "祝家马军", "hp": 200, "atk": 13, "cd": 1.0, "range": 26, "speed": 110, "cavalry": true, "radius": 13},
	"zhu_gate": {"name": "祝家庄门", "hp": 1600, "atk": 0, "building": true, "radius": 22},

	# ---- 第4关 大破连环马 ----
	"lian_huan_ma": {"name": "连环马", "hp": 300, "atk": 15, "cd": 1.0, "range": 26, "speed": 118, "cavalry": true, "radius": 13},
	"gou_lian": {"name": "钩镰枪手", "hp": 105, "atk": 11, "cd": 1.1, "range": 30, "speed": 68, "bonus_cav": 3.5},
	"xu_ning": {"name": "徐宁", "hp": 210, "atk": 20, "cd": 0.85, "range": 30, "speed": 80, "hero": true, "bonus_cav": 2.0, "radius": 13, "ability": "xu_drill", "abilities": ["xu_ning_q", "xu_ning_w", "xu_ning_e", "xu_ning_r"], "hero_trainable": true, "pop": 3, "cost_gold": 175, "cost_wood": 36, "train_time": 40, "trained_at": "hall", "min_age": 1},
	"hu_yanzhuo": {"name": "呼延灼", "hp": 780, "atk": 53, "cd": 0.8, "range": 30, "speed": 110, "cavalry": true,
		"hero": true, "aura": "atk", "aura_r": 190, "aura_p": 1.2, "radius": 15, "ability": "hu_yanzhuo_q",
		"abilities": ["hu_yanzhuo_q", "hu_yanzhuo_w", "hu_yanzhuo_e", "hu_yanzhuo_r"], "hero_trainable": true, "pop": 3, "cost_gold": 205, "cost_wood": 60, "train_time": 43, "trained_at": "hall", "min_age": 1},
	"tang_long": {"name": "汤隆", "hp": 160, "atk": 12, "cd": 1.2, "range": 160, "speed": 78, "ranged": true, "hero": true, "radius": 12, "abilities": ["tang_long_q", "tang_long_w", "tang_long_e", "tang_long_r"], "hero_trainable": true, "pop": 3, "cost_gold": 190, "cost_wood": 40, "train_time": 40, "trained_at": "hall", "min_age": 1},
	"han_tao": {"name": "韩滔", "hp": 450, "atk": 42, "cd": 0.9, "range": 26, "speed": 114, "cavalry": true, "hero": true, "radius": 13, "abilities": ["han_tao_q", "han_tao_w", "han_tao_e", "han_tao_r"], "hero_trainable": true, "pop": 3, "cost_gold": 205, "cost_wood": 54, "train_time": 44, "trained_at": "hall", "min_age": 1},
	"peng_qi": {"name": "彭玘", "hp": 450, "atk": 42, "cd": 0.9, "range": 26, "speed": 114, "cavalry": true, "hero": true, "radius": 13, "abilities": ["peng_qi_q", "peng_qi_w", "peng_qi_e", "peng_qi_r"], "hero_trainable": true, "pop": 3, "cost_gold": 190, "cost_wood": 50, "train_time": 42, "trained_at": "hall", "min_age": 1},
	"jiangtai": {"name": "中军帅旗", "hp": 1600, "atk": 0, "building": true, "radius": 40},

	# ---- 第5关 可选增强 ----
	"guan_zhanchuan": {"name": "官军战船", "hp": 220, "atk": 14, "cd": 1.8, "range": 200, "speed": 70, "ranged": true, "radius": 16},
	"guan_jingqi": {"name": "官军精骑", "hp": 175, "atk": 16, "cd": 0.9, "range": 26, "speed": 100,
		"cavalry": true, "radius": 13, "weapon_profile": "spear"},

	# ---- 第6关 大闹野猪林（鲁智深救林冲）----
	"lu_zhishen": {"name": "鲁智深", "hp": 540, "atk": 28, "cd": 0.78, "range": 30, "speed": 86,
		"hero": true, "radius": 14, "weapon_profile": "iron_staff", "ability": "lu_sweep", "abilities": ["lu_zhishen_q", "lu_zhishen_w", "lu_zhishen_e", "lu_zhishen_r"], "hero_trainable": true, "pop": 3, "cost_gold": 190, "cost_wood": 55, "train_time": 40, "trained_at": "hall", "min_age": 1},
	"lin_chong_bound": {"name": "林冲", "hp": 240, "atk": 0, "building": true, "radius": 13, "captive": true},
	"dong_chao": {"name": "董超", "hp": 150, "atk": 14, "cd": 0.95, "range": 26, "speed": 70, "radius": 11, "elite_guard": true},
	"xue_ba": {"name": "薛霸", "hp": 150, "atk": 14, "cd": 0.95, "range": 26, "speed": 70, "radius": 11, "elite_guard": true},
	"lu_qian": {"name": "陆谦", "hp": 870, "atk": 39, "cd": 0.9, "range": 28, "speed": 90, "hero": true, "radius": 12,
		"aura": "atk", "aura_r": 170, "aura_p": 1.15},
	"gong_ren": {"name": "防送公人", "hp": 85, "atk": 9, "cd": 1.05, "range": 24, "speed": 66, "radius": 10},

	# ---- 第7关 醉打蒋门神（武松快活林）----
	"wu_song": {"name": "武松", "hp": 360, "atk": 23, "cd": 0.78, "range": 28, "speed": 86,
		"hero": true, "radius": 13, "ability": "wu_kick",
		"abilities": ["wu_tigers", "wu_wine", "wu_blades", "wu_drunkgod"],
		"hero_trainable": true, "pop": 3, "cost_gold": 160, "cost_wood": 32, "train_time": 40.0, "trained_at": "hall", "min_age": 1},
	"shi_en": {"name": "施恩", "hp": 210, "atk": 15, "cd": 0.95, "range": 26, "speed": 80, "hero": true, "radius": 12, "abilities": ["shi_en_q", "shi_en_w", "shi_en_e", "shi_en_r"], "hero_trainable": true, "pop": 3, "cost_gold": 190, "cost_wood": 36, "train_time": 40, "trained_at": "hall", "min_age": 1},
	"jiang_menshen": {"name": "蒋门神", "hp": 1870, "atk": 53, "cd": 0.88, "range": 30, "speed": 76,
		"hero": true, "aura": "atk", "aura_r": 160, "aura_p": 1.1, "radius": 16, "ability": "jiang_smash", "elite_guard": true},
	"jiang_thug": {"name": "蒋家打手", "hp": 95, "atk": 11, "cd": 1.0, "range": 24, "speed": 66, "radius": 11},
	"zhang_tuanlian": {"name": "张团练", "hp": 1000, "atk": 42, "cd": 0.9, "range": 28, "speed": 96, "cavalry": false, "hero": true, "radius": 13},
	"tavern": {"name": "酒望", "hp": 100000, "atk": 0, "building": true, "radius": 18, "noncombat": true},
	"signboard": {"name": "蒋家招牌", "hp": 800, "atk": 0, "building": true, "radius": 20, "objective": true},

	# ---- 第8关 东昌府·飞石没羽箭（招安张清）----
	"zhang_qing": {"name": "张清", "hp": 690, "atk": 37, "cd": 1.1, "range": 235, "speed": 96,
		"ranged": true, "hero": true, "radius": 12, "ability": "zhang_stone", "abilities": ["zhang_qing_q", "zhang_qing_w", "zhang_qing_e", "zhang_qing_r"], "hero_trainable": true, "pop": 3, "cost_gold": 200, "cost_wood": 40, "train_time": 42, "trained_at": "hall", "min_age": 1},
	"gong_wang": {"name": "龚旺", "hp": 315, "atk": 37, "cd": 0.9, "range": 26, "speed": 110, "cavalry": true, "hero": true, "radius": 13, "abilities": ["gong_wang_q", "gong_wang_w", "gong_wang_e", "gong_wang_r"], "hero_trainable": true, "pop": 3, "cost_gold": 200, "cost_wood": 55, "train_time": 42, "trained_at": "hall", "min_age": 1},
	"ding_desun": {"name": "丁得孙", "hp": 315, "atk": 37, "cd": 0.95, "range": 28, "speed": 80, "hero": true, "radius": 12, "abilities": ["ding_desun_q", "ding_desun_w", "ding_desun_e", "ding_desun_r"], "hero_trainable": true, "pop": 3, "cost_gold": 205, "cost_wood": 42, "train_time": 42, "trained_at": "hall", "min_age": 1},
	"dongchang_yamen": {"name": "东昌府衙", "hp": 1600, "atk": 0, "building": true, "radius": 40},

	# ---- 据守模式·新增地方英雄（曾头市教师·史文恭）----
	"shi_wengong": {"name": "史文恭", "hp": 2130, "atk": 63, "cd": 0.82, "range": 30, "speed": 92,
		"hero": true, "cavalry": true, "aura": "atk", "aura_r": 190, "aura_p": 1.2, "radius": 15, "ability": "shi_spear"},

	# ---- 自由「遭遇战」模式：经营 / 建造 / 资源 ----
	# 工人：采集金/木、建造；也能弱战斗。经济字段：worker/pop/cost_gold/cost_wood/build_time/trained_at。
	"lou_luo": {"name": "喽啰", "hp": 60, "atk": 5, "cd": 1.3, "range": 22, "speed": 70, "radius": 10,
		"worker": true, "pop": 1, "cost_gold": 20, "cost_wood": 0, "train_time": 14.0, "trained_at": "hall"},
	# 资源点（建筑形态，不可攻击）：res_kind=gold/wood，res_amount=储量
	"gold_mine": {"name": "金矿", "hp": 100000, "atk": 0, "building": true, "radius": 26,
		"noncombat": true, "res_kind": "gold", "res_amount": 6000},
	"tree": {"name": "林木", "hp": 100000, "atk": 0, "building": true, "radius": 13,
		"noncombat": true, "res_kind": "wood", "res_amount": 1800},
	# 梁山据守战的既有寨门：本体由 liangshan_entrance 绘制，这里只提供可攻击生命与 5×5 封口占地。
	# 不是玩家可建建筑；被官军攻破后释放门洞，避免“有墙却能直接穿门”。
	"stockade_gate": {"name": "寨门", "hp": 1350, "atk": 0, "building": true, "radius": 48, "sight": 0},

	# 可建造建筑：buildable=true，cost_gold/cost_wood/build_time；produces/provides_pop/drop_off
	"barracks": {"name": "兵营", "hp": 900, "atk": 0, "building": true, "radius": 30, "buildable": true, "build_order": 1,
		"cost_gold": 110, "cost_wood": 55, "build_time": 28.0,
		"produces": ["liang_dao", "liang_qiang", "liang_gong", "liang_ma"],
		"researches": ["tech_weapon", "tech_armor"]},
	"liang_ma": {"name": "梁山马军", "hp": 210, "atk": 15, "cd": 0.95, "range": 26, "speed": 112, "cavalry": true, "radius": 13,
		"pop": 2, "cost_gold": 42, "cost_wood": 30, "train_time": 22.0, "trained_at": "barracks", "min_age": 2},
	"arrow_tower": {"name": "箭楼", "hp": 700, "atk": 51, "cd": 1.3, "range": 215, "speed": 0, "ranged": true,
		"building": true, "radius": 20, "buildable": true, "build_cat": "tower", "build_order": 2, "cost_gold": 65, "cost_wood": 30, "build_time": 24.0,
		"garrison_cap": 5, "min_age": 1},
	# 霹雳炮：群伤炮塔——慢射速、落点小范围溅射（克密集小兵）。proj_kind=bomb 抛射炸弹视觉。
	"thunder_tower": {"name": "霹雳炮", "hp": 650, "atk": 66, "cd": 2.2, "range": 200, "speed": 0, "ranged": true,
		"building": true, "radius": 20, "buildable": true, "build_cat": "tower", "build_order": 7, "cost_gold": 95, "cost_wood": 45, "build_time": 26.0,
		"splash": 75.0, "proj_kind": "bomb", "min_age": 1},
	# 五雷法坛：紫雷球——优先索敌英雄、对英雄 2× 伤害（克对方大将）。
	"altar_tower": {"name": "五雷法坛", "hp": 600, "atk": 39, "cd": 1.6, "range": 235, "speed": 0, "ranged": true,
		"building": true, "radius": 20, "buildable": true, "build_cat": "tower", "build_order": 8, "cost_gold": 100, "cost_wood": 45, "build_time": 26.0,
		"proj_kind": "magic", "bonus_hero": 2.0, "target_priority": "hero", "min_age": 1},
	# 拒马（绊马坑）：控场塔——伤害很低，命中减速 ~55%/1.3s，拖住敌人挨别的塔火力。
	"caltrop_tower": {"name": "拒马", "hp": 700, "atk": 15, "cd": 1.1, "range": 180, "speed": 0, "ranged": true,
		"building": true, "radius": 20, "buildable": true, "build_cat": "tower", "build_order": 9, "cost_gold": 60, "cost_wood": 30, "build_time": 20.0,
		"slow_mult": 0.45, "slow_dur": 1.3, "min_age": 1},
	"house": {"name": "民居", "hp": 480, "atk": 0, "building": true, "radius": 20, "buildable": true, "build_order": 3,
		"cost_gold": 0, "cost_wood": 40, "build_time": 16.0, "provides_pop": 10},
	"depot": {"name": "仓库", "hp": 560, "atk": 0, "building": true, "radius": 20, "buildable": true, "build_order": 4,
		"cost_gold": 0, "cost_wood": 60, "build_time": 18.0, "drop_off": true},
	"market": {"name": "集市", "hp": 650, "atk": 0, "building": true, "radius": 22, "buildable": true, "build_order": 5,
		"cost_gold": 0, "cost_wood": 100, "build_time": 22.0, "trades": true, "min_age": 1},
	"siege_workshop": {"name": "攻城作坊", "hp": 820, "atk": 0, "building": true, "radius": 28, "buildable": true, "build_order": 6,
		"cost_gold": 110, "cost_wood": 55, "build_time": 30.0, "min_age": 1,
		"produces": ["siege_cata", "siege_ram"]},

	# ===== 驻守战·官军新兵种 =====
	# 火枪手：攻高、攻速慢、射程略远（高单发压制，怕近身/快骑切入）
	"guan_musket": {"name": "官军火枪手", "hp": 70, "atk": 24, "cd": 2.4, "range": 240, "speed": 60, "ranged": true, "radius": 11},
	# 投弹手：很小范围 AoE（splash 半径小），怕被风筝/被骑兵贴脸
	"guan_bomber": {"name": "官军投弹手", "hp": 82, "atk": 18, "cd": 2.2, "range": 150, "speed": 60, "ranged": true, "splash": 30.0, "radius": 11},
	# 战象：巨兽重骑，血厚攻高但慢——属骑兵，被长枪/钩镰/林冲克制
	"war_elephant": {"name": "战象", "hp": 800, "atk": 26, "cd": 1.4, "range": 32, "speed": 66, "cavalry": true, "radius": 20},
	# 驼骑：沙漠骆驼快骑，机动骚扰——属骑兵，被长枪/钩镰/林冲克制
	"camel_rider": {"name": "骆驼骑兵", "hp": 200, "atk": 14, "cd": 1.0, "range": 26, "speed": 124, "cavalry": true, "radius": 13},

	# ===== 驻守战·官军地方大将（敌方英雄；faction 由波次指定为官军）=====
	# 十节度使（朝廷征调的各路节度使，与梁山为敌）
	"wang_huan": {"name": "王焕", "hp": 1730, "atk": 51, "cd": 1.0, "range": 30, "speed": 92, "hero": true, "radius": 15,
		"aura": "atk", "aura_r": 175, "aura_p": 1.15, "ability": "jd_lance", "abilities": ["jd_lance", "jd_valor"]},
	"xu_jing": {"name": "徐京", "hp": 1530, "atk": 49, "cd": 1.0, "range": 30, "speed": 96, "hero": true, "radius": 14,
		"ability": "jd_lance", "abilities": ["jd_lance", "jd_valor"]},
	"wang_wende": {"name": "王文德", "hp": 1500, "atk": 51, "cd": 0.95, "range": 28, "speed": 116, "hero": true, "cavalry": true, "radius": 14,
		"ability": "jd_charge", "abilities": ["jd_charge", "jd_valor"]},
	"mei_zhan": {"name": "梅展", "hp": 1500, "atk": 53, "cd": 0.9, "range": 28, "speed": 100, "hero": true, "radius": 14,
		"ability": "jd_lance", "abilities": ["jd_lance", "jd_valor"]},
	"zhang_kai": {"name": "张开", "hp": 1270, "atk": 46, "cd": 1.7, "range": 200, "speed": 88, "ranged": true, "hero": true, "radius": 12,
		"ability": "guan_barrage", "abilities": ["guan_barrage", "jd_valor"]},
	"yang_wen": {"name": "杨温", "hp": 1500, "atk": 49, "cd": 1.0, "range": 30, "speed": 94, "hero": true, "radius": 14,
		"ability": "jd_lance", "abilities": ["jd_lance", "jd_valor"]},
	"li_congji": {"name": "李从吉", "hp": 1530, "atk": 51, "cd": 0.95, "range": 28, "speed": 112, "hero": true, "cavalry": true, "radius": 14,
		"ability": "jd_charge", "abilities": ["jd_charge", "jd_valor"]},
	"xiang_yuanzhen": {"name": "项元镇", "hp": 1270, "atk": 46, "cd": 1.6, "range": 205, "speed": 90, "ranged": true, "hero": true, "radius": 12,
		"ability": "guan_barrage", "abilities": ["guan_barrage", "jd_valor"]},
	"jing_zhong": {"name": "荆忠", "hp": 1470, "atk": 49, "cd": 1.0, "range": 30, "speed": 92, "hero": true, "radius": 14,
		"ability": "jd_lance", "abilities": ["jd_lance", "jd_valor"]},
	"duan_pengju": {"name": "段鹏举", "hp": 1530, "atk": 51, "cd": 0.95, "range": 28, "speed": 116, "hero": true, "cavalry": true, "radius": 14,
		"ability": "jd_charge", "abilities": ["jd_charge", "jd_valor"]},
	# 特殊官军大将
	"tong_guan": {"name": "童贯", "hp": 2530, "atk": 56, "cd": 0.9, "range": 30, "speed": 96, "hero": true, "radius": 16,
		"aura": "atk", "aura_r": 210, "aura_p": 1.2, "ability": "tong_drums", "abilities": ["tong_drums", "guan_fury", "jd_valor"]},
	"ling_zhen": {"name": "凌振", "hp": 930, "atk": 46, "cd": 2.6, "range": 235, "speed": 60, "ranged": true, "hero": true, "radius": 13,
		"proj_kind": "fireball", "splash": 38.0, "ability": "ling_zhen_q", "abilities": ["ling_zhen_q", "ling_zhen_w", "ling_zhen_e", "ling_zhen_r"], "hero_trainable": true, "pop": 3, "cost_gold": 200, "cost_wood": 60, "train_time": 42, "trained_at": "hall", "min_age": 1},
	"wei_dingguo": {"name": "魏定国", "hp": 1070, "atk": 42, "cd": 2.0, "range": 200, "speed": 84, "ranged": true, "hero": true, "radius": 12,
		"ability": "wei_dingguo_q", "abilities": ["wei_dingguo_q", "wei_dingguo_w", "wei_dingguo_e", "wei_dingguo_r"], "hero_trainable": true, "pop": 3, "cost_gold": 205, "cost_wood": 55, "train_time": 44, "trained_at": "hall", "min_age": 1},
	"shan_tinggui": {"name": "单廷珪", "hp": 1200, "atk": 44, "cd": 1.0, "range": 30, "speed": 92, "hero": true, "radius": 14,
		"ability": "shan_tinggui_q", "abilities": ["shan_tinggui_q", "shan_tinggui_w", "shan_tinggui_e", "shan_tinggui_r"], "hero_trainable": true, "pop": 3, "cost_gold": 200, "cost_wood": 60, "train_time": 44, "trained_at": "hall", "min_age": 1},
	"wen_da": {"name": "闻达", "hp": 1600, "atk": 51, "cd": 1.0, "range": 30, "speed": 92, "hero": true, "radius": 15,
		"aura": "atk", "aura_r": 170, "aura_p": 1.12, "ability": "jd_lance", "abilities": ["jd_lance", "jd_valor"]},
	# __ABILITY_UNITS_HERE__
	# __ABILITY_GEN_UNITS_START__
	"lu_junyi": {"name": "卢俊义", "hp": 360, "atk": 30, "cd": 0.85, "range": 28, "speed": 105, "radius": 13, "hero": true, "abilities": ["lu_junyi_q", "lu_junyi_w", "lu_junyi_e", "lu_junyi_r"], "hero_trainable": true, "pop": 3, "cost_gold": 200, "cost_wood": 60, "train_time": 42, "trained_at": "hall", "min_age": 1, "star": 2},
	"guan_sheng": {"name": "关胜", "hp": 480, "atk": 32, "cd": 0.95, "range": 30, "speed": 108, "radius": 13, "hero": true, "cavalry": true, "abilities": ["guan_sheng_q", "guan_sheng_w", "guan_sheng_e", "guan_sheng_r"], "hero_trainable": true, "pop": 3, "cost_gold": 200, "cost_wood": 55, "train_time": 42, "trained_at": "hall", "min_age": 1, "star": 5},
	"qin_ming": {"name": "秦明", "hp": 180, "atk": 14, "cd": 1.15, "range": 220, "speed": 80, "radius": 13, "hero": true, "ranged": true, "proj_kind": "magic", "abilities": ["qin_ming_q", "qin_ming_w", "qin_ming_e", "qin_ming_r"], "hero_trainable": true, "pop": 3, "cost_gold": 195, "cost_wood": 45, "train_time": 40, "trained_at": "hall", "min_age": 1, "star": 7},
	"chai_jin": {"name": "柴进", "hp": 680, "atk": 28, "cd": 1, "range": 30, "speed": 95, "radius": 13, "hero": true, "abilities": ["chai_jin_q", "chai_jin_w", "chai_jin_e", "chai_jin_r"], "hero_trainable": true, "pop": 3, "cost_gold": 200, "cost_wood": 65, "train_time": 42, "trained_at": "hall", "min_age": 1, "star": 10},
	"li_ying": {"name": "李应", "hp": 240, "atk": 34, "cd": 0.9, "range": 230, "speed": 100, "radius": 13, "hero": true, "ranged": true, "proj_kind": "arrow", "abilities": ["li_ying_q", "li_ying_w", "li_ying_e", "li_ying_r"], "hero_trainable": true, "pop": 3, "cost_gold": 185, "cost_wood": 45, "train_time": 40, "trained_at": "hall", "min_age": 1, "star": 11},
	"zhu_tong": {"name": "朱仝", "hp": 620, "atk": 30, "cd": 0.95, "range": 30, "speed": 100, "radius": 13, "hero": true, "cavalry": true, "abilities": ["zhu_tong_q", "zhu_tong_w", "zhu_tong_e", "zhu_tong_r"], "hero_trainable": true, "pop": 3, "cost_gold": 195, "cost_wood": 60, "train_time": 41, "trained_at": "hall", "min_age": 1, "star": 12},
	"dong_ping": {"name": "董平", "hp": 320, "atk": 30, "cd": 0.78, "range": 28, "speed": 110, "radius": 13, "hero": true, "cavalry": true, "abilities": ["dong_ping_q", "dong_ping_w", "dong_ping_e", "dong_ping_r"], "hero_trainable": true, "pop": 3, "cost_gold": 180, "cost_wood": 36, "train_time": 40, "trained_at": "hall", "min_age": 1, "star": 15},
	"suo_chao": {"name": "索超", "hp": 480, "atk": 26, "cd": 0.85, "range": 28, "speed": 88, "radius": 14, "hero": true, "abilities": ["suo_chao_q", "suo_chao_w", "suo_chao_e", "suo_chao_r"], "hero_trainable": true, "pop": 3, "cost_gold": 185, "cost_wood": 38, "train_time": 42, "trained_at": "hall", "min_age": 1, "star": 19},
	"shi_jin": {"name": "史进", "hp": 300, "atk": 30, "cd": 0.78, "range": 28, "speed": 92, "radius": 13, "hero": true, "abilities": ["shi_jin_q", "shi_jin_w", "shi_jin_e", "shi_jin_r"], "hero_trainable": true, "pop": 3, "cost_gold": 190, "cost_wood": 38, "train_time": 42, "trained_at": "hall", "min_age": 1, "star": 23},
	"mu_hong": {"name": "穆弘", "hp": 520, "atk": 30, "cd": 1, "range": 28, "speed": 80, "radius": 14, "hero": true, "abilities": ["mu_hong_q", "mu_hong_w", "mu_hong_e", "mu_hong_r"], "hero_trainable": true, "pop": 3, "cost_gold": 195, "cost_wood": 40, "train_time": 44, "trained_at": "hall", "min_age": 1, "star": 24},
	"lei_heng": {"name": "雷横", "hp": 420, "atk": 26, "cd": 1, "range": 28, "speed": 95, "radius": 13, "hero": true, "abilities": ["lei_heng_q", "lei_heng_w", "lei_heng_e", "lei_heng_r"], "hero_trainable": true, "pop": 3, "cost_gold": 176, "cost_wood": 44, "train_time": 40, "trained_at": "hall", "min_age": 1, "star": 25},
	"li_jun": {"name": "李俊", "hp": 640, "atk": 24, "cd": 1.1, "range": 28, "speed": 86, "radius": 13, "hero": true, "abilities": ["li_jun_q", "li_jun_w", "li_jun_e", "li_jun_r"], "hero_trainable": true, "pop": 3, "cost_gold": 196, "cost_wood": 56, "train_time": 42, "trained_at": "hall", "min_age": 1, "star": 26},
	"zhang_heng": {"name": "张横", "hp": 320, "atk": 28, "cd": 0.85, "range": 26, "speed": 92, "radius": 13, "hero": true, "abilities": ["zhang_heng_q", "zhang_heng_w", "zhang_heng_e", "zhang_heng_r"], "hero_trainable": true, "pop": 3, "cost_gold": 192, "cost_wood": 40, "train_time": 40, "trained_at": "hall", "min_age": 1, "star": 28},
	"ruan_xiaowu": {"name": "阮小五", "hp": 300, "atk": 30, "cd": 0.8, "range": 26, "speed": 110, "radius": 13, "hero": true, "abilities": ["ruan_xiaowu_q", "ruan_xiaowu_w", "ruan_xiaowu_e", "ruan_xiaowu_r"], "hero_trainable": true, "pop": 3, "cost_gold": 198, "cost_wood": 34, "train_time": 40, "trained_at": "hall", "min_age": 1, "star": 29},
	"ruan_xiaoqi": {"name": "阮小七", "hp": 240, "atk": 14, "cd": 1.1, "range": 28, "speed": 80, "radius": 13, "hero": true, "ranged": false, "weapon_profile": "spear", "abilities": ["ruan_xiaoqi_q", "ruan_xiaoqi_w", "ruan_xiaoqi_e", "ruan_xiaoqi_r"], "hero_trainable": true, "pop": 3, "cost_gold": 186, "cost_wood": 30, "train_time": 40, "trained_at": "hall", "min_age": 1, "star": 31},
	"yang_xiong": {"name": "杨雄", "hp": 660, "atk": 26, "cd": 1.1, "range": 28, "speed": 88, "radius": 13, "hero": true, "abilities": ["yang_xiong_q", "yang_xiong_w", "yang_xiong_e", "yang_xiong_r"], "hero_trainable": true, "pop": 3, "cost_gold": 200, "cost_wood": 58, "train_time": 42, "trained_at": "hall", "min_age": 1, "star": 32},
	"xie_zhen": {"name": "解珍", "hp": 220, "atk": 14, "cd": 1.1, "range": 200, "speed": 80, "radius": 13, "hero": true, "ranged": true, "proj_kind": "fireball", "abilities": ["xie_zhen_q", "xie_zhen_w", "xie_zhen_e", "xie_zhen_r"], "hero_trainable": true, "pop": 3, "cost_gold": 180, "cost_wood": 40, "train_time": 40, "trained_at": "hall", "min_age": 1, "star": 34},
	"xie_bao": {"name": "解宝", "hp": 480, "atk": 28, "cd": 1, "range": 26, "speed": 100, "radius": 13, "hero": true, "abilities": ["xie_bao_q", "xie_bao_w", "xie_bao_e", "xie_bao_r"], "hero_trainable": true, "pop": 3, "cost_gold": 190, "cost_wood": 44, "train_time": 40, "trained_at": "hall", "min_age": 1, "star": 35},
	"yan_qing": {"name": "燕青", "hp": 320, "atk": 30, "cd": 0.8, "range": 26, "speed": 118, "radius": 13, "hero": true, "abilities": ["yan_qing_q", "yan_qing_w", "yan_qing_e", "yan_qing_r"], "hero_trainable": true, "pop": 3, "cost_gold": 195, "cost_wood": 38, "train_time": 40, "trained_at": "hall", "min_age": 1, "star": 36},
	"zhu_wu": {"name": "朱武", "hp": 240, "atk": 16, "cd": 1, "range": 180, "speed": 84, "radius": 13, "hero": true, "ranged": true, "proj_kind": "magic", "abilities": ["zhu_wu_q", "zhu_wu_w", "zhu_wu_e", "zhu_wu_r"], "hero_trainable": true, "pop": 3, "cost_gold": 185, "cost_wood": 42, "train_time": 40, "trained_at": "hall", "min_age": 1, "star": 37},
	"huang_xin": {"name": "黄信", "hp": 600, "atk": 30, "cd": 1, "range": 26, "speed": 105, "radius": 13, "hero": true, "cavalry": true, "abilities": ["huang_xin_q", "huang_xin_w", "huang_xin_e", "huang_xin_r"], "hero_trainable": true, "pop": 3, "cost_gold": 175, "cost_wood": 48, "train_time": 42, "trained_at": "hall", "min_age": 1, "star": 38},
	"sun_li": {"name": "孙立", "hp": 520, "atk": 34, "cd": 0.9, "range": 26, "speed": 110, "radius": 13, "hero": true, "cavalry": true, "abilities": ["sun_li_q", "sun_li_w", "sun_li_e", "sun_li_r"], "hero_trainable": true, "pop": 3, "cost_gold": 200, "cost_wood": 50, "train_time": 42, "trained_at": "hall", "min_age": 1, "star": 39},
	"xuan_zan": {"name": "宣赞", "hp": 620, "atk": 30, "cd": 1, "range": 26, "speed": 108, "radius": 13, "hero": true, "cavalry": true, "abilities": ["xuan_zan_q", "xuan_zan_w", "xuan_zan_e", "xuan_zan_r"], "hero_trainable": true, "pop": 3, "cost_gold": 185, "cost_wood": 52, "train_time": 42, "trained_at": "hall", "min_age": 1, "star": 40},
	"hao_siwen": {"name": "郝思文", "hp": 560, "atk": 26, "cd": 1, "range": 26, "speed": 105, "radius": 13, "hero": true, "cavalry": true, "abilities": ["hao_siwen_q", "hao_siwen_w", "hao_siwen_e", "hao_siwen_r"], "hero_trainable": true, "pop": 3, "cost_gold": 180, "cost_wood": 46, "train_time": 42, "trained_at": "hall", "min_age": 1, "star": 41},
	"xiao_rang": {"name": "萧让", "hp": 200, "atk": 14, "cd": 1.1, "range": 220, "speed": 80, "radius": 13, "hero": true, "ranged": true, "proj_kind": "magic", "abilities": ["xiao_rang_q", "xiao_rang_w", "xiao_rang_e", "xiao_rang_r"], "hero_trainable": true, "pop": 3, "cost_gold": 170, "cost_wood": 30, "train_time": 38, "trained_at": "hall", "min_age": 1, "star": 46},
	"pei_xuan": {"name": "裴宣", "hp": 230, "atk": 16, "cd": 1, "range": 210, "speed": 82, "radius": 13, "hero": true, "ranged": true, "proj_kind": "magic", "abilities": ["pei_xuan_q", "pei_xuan_w", "pei_xuan_e", "pei_xuan_r"], "hero_trainable": true, "pop": 3, "cost_gold": 180, "cost_wood": 32, "train_time": 40, "trained_at": "hall", "min_age": 1, "star": 47},
	"ou_peng": {"name": "欧鹏", "hp": 220, "atk": 26, "cd": 0.7, "range": 210, "speed": 100, "radius": 13, "hero": true, "ranged": true, "proj_kind": "arrow", "abilities": ["ou_peng_q", "ou_peng_w", "ou_peng_e", "ou_peng_r"], "hero_trainable": true, "pop": 3, "cost_gold": 195, "cost_wood": 40, "train_time": 42, "trained_at": "hall", "min_age": 1, "star": 48},
	"deng_fei": {"name": "邓飞", "hp": 520, "atk": 24, "cd": 1, "range": 26, "speed": 100, "radius": 13, "hero": true, "abilities": ["deng_fei_q", "deng_fei_w", "deng_fei_e", "deng_fei_r"], "hero_trainable": true, "pop": 3, "cost_gold": 185, "cost_wood": 45, "train_time": 40, "trained_at": "hall", "min_age": 1, "star": 49},
	"yang_lin": {"name": "杨林", "hp": 420, "atk": 28, "cd": 0.9, "range": 26, "speed": 110, "radius": 13, "hero": true, "abilities": ["yang_lin_q", "yang_lin_w", "yang_lin_e", "yang_lin_r"], "hero_trainable": true, "pop": 3, "cost_gold": 190, "cost_wood": 42, "train_time": 40, "trained_at": "hall", "min_age": 1, "star": 51},
	"jiang_jing": {"name": "蒋敬", "hp": 220, "atk": 14, "cd": 1, "range": 210, "speed": 80, "radius": 13, "hero": true, "ranged": true, "proj_kind": "magic", "abilities": ["jiang_jing_q", "jiang_jing_w", "jiang_jing_e", "jiang_jing_r"], "hero_trainable": true, "pop": 3, "cost_gold": 190, "cost_wood": 40, "train_time": 40, "trained_at": "hall", "min_age": 1, "star": 53},
	"lu_fang": {"name": "吕方", "hp": 460, "atk": 30, "cd": 0.9, "range": 28, "speed": 110, "radius": 13, "hero": true, "cavalry": true, "abilities": ["lu_fang_q", "lu_fang_w", "lu_fang_e", "lu_fang_r"], "hero_trainable": true, "pop": 3, "cost_gold": 195, "cost_wood": 45, "train_time": 40, "trained_at": "hall", "min_age": 1, "star": 54},
	"guo_sheng": {"name": "郭盛", "hp": 520, "atk": 34, "cd": 1, "range": 30, "speed": 100, "radius": 13, "hero": true, "cavalry": true, "abilities": ["guo_sheng_q", "guo_sheng_w", "guo_sheng_e", "guo_sheng_r"], "hero_trainable": true, "pop": 3, "cost_gold": 200, "cost_wood": 50, "train_time": 41, "trained_at": "hall", "min_age": 1, "star": 55},
	"an_daoquan": {"name": "安道全", "hp": 200, "atk": 14, "cd": 1.1, "range": 200, "speed": 80, "radius": 13, "hero": true, "ranged": true, "proj_kind": "magic", "abilities": ["an_daoquan_q", "an_daoquan_w", "an_daoquan_e", "an_daoquan_r"], "hero_trainable": true, "pop": 3, "cost_gold": 180, "cost_wood": 35, "train_time": 39, "trained_at": "hall", "min_age": 1, "star": 56},
	"huangfu_duan": {"name": "皇甫端", "hp": 210, "atk": 14, "cd": 1.1, "range": 200, "speed": 80, "radius": 13, "hero": true, "ranged": true, "proj_kind": "magic", "abilities": ["huangfu_duan_q", "huangfu_duan_w", "huangfu_duan_e", "huangfu_duan_r"], "hero_trainable": true, "pop": 3, "cost_gold": 185, "cost_wood": 40, "train_time": 40, "trained_at": "hall", "min_age": 1, "star": 57},
	"wang_ying": {"name": "王英", "hp": 560, "atk": 30, "cd": 1.2, "range": 28, "speed": 100, "radius": 13, "hero": true, "cavalry": true, "abilities": ["wang_ying_q", "wang_ying_w", "wang_ying_e", "wang_ying_r"], "hero_trainable": true, "pop": 3, "cost_gold": 205, "cost_wood": 55, "train_time": 42, "trained_at": "hall", "min_age": 1, "star": 58},
	"bao_xu": {"name": "鲍旭", "hp": 480, "atk": 30, "cd": 0.9, "range": 28, "speed": 100, "radius": 13, "hero": true, "abilities": ["bao_xu_q", "bao_xu_w", "bao_xu_e", "bao_xu_r"], "hero_trainable": true, "pop": 3, "cost_gold": 200, "cost_wood": 48, "train_time": 41, "trained_at": "hall", "min_age": 1, "star": 60},
	"fan_rui": {"name": "樊瑞", "hp": 200, "atk": 14, "cd": 1.15, "range": 195, "speed": 80, "radius": 13, "hero": true, "ranged": true, "proj_kind": "magic", "abilities": ["fan_rui_q", "fan_rui_w", "fan_rui_e", "fan_rui_r"], "hero_trainable": true, "pop": 3, "cost_gold": 185, "cost_wood": 40, "train_time": 40, "trained_at": "hall", "min_age": 1, "star": 61},
	"kong_ming": {"name": "孔明", "hp": 210, "atk": 14, "cd": 1.1, "range": 190, "speed": 80, "radius": 13, "hero": true, "ranged": true, "proj_kind": "fireball", "abilities": ["kong_ming_q", "kong_ming_w", "kong_ming_e", "kong_ming_r"], "hero_trainable": true, "pop": 3, "cost_gold": 190, "cost_wood": 42, "train_time": 41, "trained_at": "hall", "min_age": 1, "star": 62},
	"kong_liang": {"name": "孔亮", "hp": 340, "atk": 30, "cd": 0.95, "range": 26, "speed": 112, "radius": 13, "hero": true, "abilities": ["kong_liang_q", "kong_liang_w", "kong_liang_e", "kong_liang_r"], "hero_trainable": true, "pop": 3, "cost_gold": 195, "cost_wood": 36, "train_time": 40, "trained_at": "hall", "min_age": 1, "star": 63},
	"xiang_chong": {"name": "项充", "hp": 330, "atk": 28, "cd": 0.9, "range": 26, "speed": 110, "radius": 13, "hero": true, "abilities": ["xiang_chong_q", "xiang_chong_w", "xiang_chong_e", "xiang_chong_r"], "hero_trainable": true, "pop": 3, "cost_gold": 190, "cost_wood": 34, "train_time": 40, "trained_at": "hall", "min_age": 1, "star": 64},
	"li_gun": {"name": "李衮", "hp": 320, "atk": 28, "cd": 0.92, "range": 26, "speed": 110, "radius": 13, "hero": true, "abilities": ["li_gun_q", "li_gun_w", "li_gun_e", "li_gun_r"], "hero_trainable": true, "pop": 3, "cost_gold": 192, "cost_wood": 36, "train_time": 40, "trained_at": "hall", "min_age": 1, "star": 65},
	"jin_dajian": {"name": "金大坚", "hp": 190, "atk": 13, "cd": 1.15, "range": 200, "speed": 78, "radius": 13, "hero": true, "ranged": true, "proj_kind": "magic", "abilities": ["jin_dajian_q", "jin_dajian_w", "jin_dajian_e", "jin_dajian_r"], "hero_trainable": true, "pop": 3, "cost_gold": 188, "cost_wood": 44, "train_time": 41, "trained_at": "hall", "min_age": 1, "star": 66},
	"ma_lin": {"name": "马麟", "hp": 360, "atk": 28, "cd": 0.95, "range": 26, "speed": 108, "radius": 13, "hero": true, "abilities": ["ma_lin_q", "ma_lin_w", "ma_lin_e", "ma_lin_r"], "hero_trainable": true, "pop": 3, "cost_gold": 194, "cost_wood": 38, "train_time": 40, "trained_at": "hall", "min_age": 1, "star": 67},
	"tong_wei": {"name": "童威", "hp": 560, "atk": 20, "cd": 1.1, "range": 26, "speed": 90, "radius": 13, "hero": true, "abilities": ["tong_wei_q", "tong_wei_w", "tong_wei_e", "tong_wei_r"], "hero_trainable": true, "pop": 3, "cost_gold": 196, "cost_wood": 48, "train_time": 42, "trained_at": "hall", "min_age": 1, "star": 68},
	"tong_meng": {"name": "童猛", "hp": 300, "atk": 26, "cd": 0.95, "range": 26, "speed": 108, "radius": 13, "hero": true, "abilities": ["tong_meng_q", "tong_meng_w", "tong_meng_e", "tong_meng_r"], "hero_trainable": true, "pop": 3, "cost_gold": 194, "cost_wood": 40, "train_time": 41, "trained_at": "hall", "min_age": 1, "star": 69},
	"meng_kang": {"name": "孟康", "hp": 230, "atk": 30, "cd": 1, "range": 200, "speed": 95, "radius": 13, "hero": true, "ranged": true, "proj_kind": "arrow", "abilities": ["meng_kang_q", "meng_kang_w", "meng_kang_e", "meng_kang_r"], "hero_trainable": true, "pop": 3, "cost_gold": 200, "cost_wood": 60, "train_time": 42, "trained_at": "hall", "min_age": 1, "star": 70},
	"hou_jian": {"name": "侯健", "hp": 300, "atk": 22, "cd": 1, "range": 26, "speed": 100, "radius": 13, "hero": true, "abilities": ["hou_jian_q", "hou_jian_w", "hou_jian_e", "hou_jian_r"], "hero_trainable": true, "pop": 3, "cost_gold": 180, "cost_wood": 40, "train_time": 38, "trained_at": "hall", "min_age": 1, "star": 71},
	"chen_da": {"name": "陈达", "hp": 340, "atk": 26, "cd": 0.95, "range": 26, "speed": 110, "radius": 13, "hero": true, "abilities": ["chen_da_q", "chen_da_w", "chen_da_e", "chen_da_r"], "hero_trainable": true, "pop": 3, "cost_gold": 185, "cost_wood": 45, "train_time": 40, "trained_at": "hall", "min_age": 1, "star": 72},
	"yang_chun": {"name": "杨春", "hp": 240, "atk": 30, "cd": 1.05, "range": 210, "speed": 90, "radius": 13, "hero": true, "ranged": true, "proj_kind": "arrow", "abilities": ["yang_chun_q", "yang_chun_w", "yang_chun_e", "yang_chun_r"], "hero_trainable": true, "pop": 3, "cost_gold": 200, "cost_wood": 60, "train_time": 42, "trained_at": "hall", "min_age": 1, "star": 73},
	"zheng_tianshou": {"name": "郑天寿", "hp": 300, "atk": 22, "cd": 1, "range": 26, "speed": 105, "radius": 13, "hero": true, "abilities": ["zheng_tianshou_q", "zheng_tianshou_w", "zheng_tianshou_e", "zheng_tianshou_r"], "hero_trainable": true, "pop": 3, "cost_gold": 185, "cost_wood": 45, "train_time": 40, "trained_at": "hall", "min_age": 1, "star": 74},
	"tao_zongwang": {"name": "陶宗旺", "hp": 600, "atk": 24, "cd": 1, "range": 26, "speed": 90, "radius": 14, "hero": true, "abilities": ["tao_zongwang_q", "tao_zongwang_w", "tao_zongwang_e", "tao_zongwang_r"], "hero_trainable": true, "pop": 3, "cost_gold": 195, "cost_wood": 55, "train_time": 42, "trained_at": "hall", "min_age": 1, "star": 75},
	"song_qing": {"name": "宋清", "hp": 200, "atk": 14, "cd": 1.1, "range": 190, "speed": 82, "radius": 13, "hero": true, "ranged": true, "proj_kind": "magic", "abilities": ["song_qing_q", "song_qing_w", "song_qing_e", "song_qing_r"], "hero_trainable": true, "pop": 3, "cost_gold": 180, "cost_wood": 40, "train_time": 38, "trained_at": "hall", "min_age": 1, "star": 76},
	"yue_he": {"name": "乐和", "hp": 210, "atk": 15, "cd": 1.1, "range": 185, "speed": 84, "radius": 13, "hero": true, "ranged": true, "proj_kind": "fireball", "abilities": ["yue_he_q", "yue_he_w", "yue_he_e", "yue_he_r"], "hero_trainable": true, "pop": 3, "cost_gold": 185, "cost_wood": 45, "train_time": 40, "trained_at": "hall", "min_age": 1, "star": 77},
	"mu_chun": {"name": "穆春", "hp": 360, "atk": 30, "cd": 0.9, "range": 26, "speed": 100, "radius": 13, "hero": true, "abilities": ["mu_chun_q", "mu_chun_w", "mu_chun_e", "mu_chun_r"], "hero_trainable": true, "pop": 3, "cost_gold": 195, "cost_wood": 38, "train_time": 42, "trained_at": "hall", "min_age": 1, "star": 80},
	"cao_zheng": {"name": "曹正", "hp": 300, "atk": 16, "cd": 1, "range": 28, "speed": 86, "radius": 13, "hero": true, "abilities": ["cao_zheng_q", "cao_zheng_w", "cao_zheng_e", "cao_zheng_r"], "hero_trainable": true, "pop": 3, "cost_gold": 180, "cost_wood": 52, "train_time": 40, "trained_at": "hall", "min_age": 1, "star": 81},
	"song_wan": {"name": "宋万", "hp": 600, "atk": 22, "cd": 1.1, "range": 26, "speed": 80, "radius": 13, "hero": true, "abilities": ["song_wan_q", "song_wan_w", "song_wan_e", "song_wan_r"], "hero_trainable": true, "pop": 3, "cost_gold": 175, "cost_wood": 46, "train_time": 40, "trained_at": "hall", "min_age": 1, "star": 82},
	"du_qian": {"name": "杜迁", "hp": 640, "atk": 26, "cd": 1.1, "range": 26, "speed": 82, "radius": 13, "hero": true, "abilities": ["du_qian_q", "du_qian_w", "du_qian_e", "du_qian_r"], "hero_trainable": true, "pop": 3, "cost_gold": 178, "cost_wood": 48, "train_time": 41, "trained_at": "hall", "min_age": 1, "star": 83},
	"xue_yong": {"name": "薛永", "hp": 320, "atk": 28, "cd": 0.85, "range": 26, "speed": 100, "radius": 13, "hero": true, "abilities": ["xue_yong_q", "xue_yong_w", "xue_yong_e", "xue_yong_r"], "hero_trainable": true, "pop": 3, "cost_gold": 200, "cost_wood": 40, "train_time": 42, "trained_at": "hall", "min_age": 1, "star": 84},
	"li_zhong": {"name": "李忠", "hp": 460, "atk": 24, "cd": 1, "range": 26, "speed": 90, "radius": 13, "hero": true, "abilities": ["li_zhong_q", "li_zhong_w", "li_zhong_e", "li_zhong_r"], "hero_trainable": true, "pop": 3, "cost_gold": 176, "cost_wood": 42, "train_time": 40, "trained_at": "hall", "min_age": 1, "star": 86},
	"zhou_tong": {"name": "周通", "hp": 380, "atk": 28, "cd": 0.9, "range": 26, "speed": 110, "radius": 13, "hero": true, "cavalry": true, "abilities": ["zhou_tong_q", "zhou_tong_w", "zhou_tong_e", "zhou_tong_r"], "hero_trainable": true, "pop": 3, "cost_gold": 196, "cost_wood": 44, "train_time": 42, "trained_at": "hall", "min_age": 1, "star": 87},
	"du_xing": {"name": "杜兴", "hp": 320, "atk": 27, "cd": 0.95, "range": 26, "speed": 115, "radius": 13, "hero": true, "abilities": ["du_xing_q", "du_xing_w", "du_xing_e", "du_xing_r"], "hero_trainable": true, "pop": 3, "cost_gold": 200, "cost_wood": 36, "train_time": 40, "trained_at": "hall", "min_age": 1, "star": 89},
	"zou_yuan": {"name": "邹渊", "hp": 360, "atk": 31, "cd": 1, "range": 26, "speed": 100, "radius": 13, "hero": true, "abilities": ["zou_yuan_q", "zou_yuan_w", "zou_yuan_e", "zou_yuan_r"], "hero_trainable": true, "pop": 3, "cost_gold": 205, "cost_wood": 40, "train_time": 42, "trained_at": "hall", "min_age": 1, "star": 90},
	"zou_run": {"name": "邹润", "hp": 300, "atk": 26, "cd": 1, "range": 28, "speed": 110, "radius": 13, "hero": true, "abilities": ["zou_run_q", "zou_run_w", "zou_run_e", "zou_run_r"], "hero_trainable": true, "pop": 3, "cost_gold": 200, "cost_wood": 38, "train_time": 40, "trained_at": "hall", "min_age": 1, "star": 91},
	"zhu_gui": {"name": "朱贵", "hp": 620, "atk": 24, "cd": 1.2, "range": 26, "speed": 88, "radius": 14, "hero": true, "abilities": ["zhu_gui_q", "zhu_gui_w", "zhu_gui_e", "zhu_gui_r"], "hero_trainable": true, "pop": 3, "cost_gold": 205, "cost_wood": 50, "train_time": 42, "trained_at": "hall", "min_age": 1, "star": 92},
	"zhu_fu": {"name": "朱富", "hp": 180, "atk": 14, "cd": 1.2, "range": 205, "speed": 80, "radius": 12, "hero": true, "ranged": true, "proj_kind": "magic", "abilities": ["zhu_fu_q", "zhu_fu_w", "zhu_fu_e", "zhu_fu_r"], "hero_trainable": true, "pop": 3, "cost_gold": 195, "cost_wood": 34, "train_time": 40, "trained_at": "hall", "min_age": 1, "star": 93},
	"cai_fu": {"name": "蔡福", "hp": 540, "atk": 22, "cd": 1.15, "range": 26, "speed": 86, "radius": 14, "hero": true, "abilities": ["cai_fu_q", "cai_fu_w", "cai_fu_e", "cai_fu_r"], "hero_trainable": true, "pop": 3, "cost_gold": 200, "cost_wood": 46, "train_time": 42, "trained_at": "hall", "min_age": 1, "star": 94},
	"cai_qing": {"name": "蔡庆", "hp": 210, "atk": 29, "cd": 1, "range": 200, "speed": 95, "radius": 12, "hero": true, "ranged": true, "proj_kind": "arrow", "abilities": ["cai_qing_q", "cai_qing_w", "cai_qing_e", "cai_qing_r"], "hero_trainable": true, "pop": 3, "cost_gold": 205, "cost_wood": 36, "train_time": 42, "trained_at": "hall", "min_age": 1, "star": 95},
	"li_li": {"name": "李立", "hp": 190, "atk": 16, "cd": 1.2, "range": 200, "speed": 80, "radius": 12, "hero": true, "ranged": true, "proj_kind": "magic", "abilities": ["li_li_q", "li_li_w", "li_li_e", "li_li_r"], "hero_trainable": true, "pop": 3, "cost_gold": 200, "cost_wood": 36, "train_time": 42, "trained_at": "hall", "min_age": 1, "star": 96},
	"li_yun": {"name": "李云", "hp": 410, "atk": 30, "cd": 1, "range": 26, "speed": 108, "radius": 13, "hero": true, "abilities": ["li_yun_q", "li_yun_w", "li_yun_e", "li_yun_r"], "hero_trainable": true, "pop": 3, "cost_gold": 190, "cost_wood": 40, "train_time": 40, "trained_at": "hall", "min_age": 1, "star": 97},
	"jiao_ting": {"name": "焦挺", "hp": 420, "atk": 28, "cd": 1, "range": 26, "speed": 104, "radius": 13, "hero": true, "abilities": ["jiao_ting_q", "jiao_ting_w", "jiao_ting_e", "jiao_ting_r"], "hero_trainable": true, "pop": 3, "cost_gold": 190, "cost_wood": 42, "train_time": 40, "trained_at": "hall", "min_age": 1, "star": 98},
	"shi_yong": {"name": "石勇", "hp": 620, "atk": 30, "cd": 1.05, "range": 26, "speed": 94, "radius": 13, "hero": true, "abilities": ["shi_yong_q", "shi_yong_w", "shi_yong_e", "shi_yong_r"], "hero_trainable": true, "pop": 3, "cost_gold": 200, "cost_wood": 50, "train_time": 42, "trained_at": "hall", "min_age": 1, "star": 99},
	"sun_xin": {"name": "孙新", "hp": 600, "atk": 28, "cd": 1, "range": 28, "speed": 110, "radius": 13, "hero": true, "cavalry": true, "abilities": ["sun_xin_q", "sun_xin_w", "sun_xin_e", "sun_xin_r"], "hero_trainable": true, "pop": 3, "cost_gold": 200, "cost_wood": 50, "train_time": 42, "trained_at": "hall", "min_age": 1, "star": 100},
	"gu_dasao": {"name": "顾大嫂", "hp": 360, "atk": 24, "cd": 1, "range": 28, "speed": 100, "radius": 13, "hero": true, "abilities": ["gu_dasao_q", "gu_dasao_w", "gu_dasao_e", "gu_dasao_r"], "hero_trainable": true, "pop": 3, "cost_gold": 190, "cost_wood": 44, "train_time": 40, "trained_at": "hall", "min_age": 1, "star": 101},
	"zhang_qing_cai": {"name": "张青", "hp": 240, "atk": 16, "cd": 1, "range": 200, "speed": 80, "radius": 13, "hero": true, "ranged": true, "proj_kind": "magic", "abilities": ["zhang_qing_cai_q", "zhang_qing_cai_w", "zhang_qing_cai_e", "zhang_qing_cai_r"], "hero_trainable": true, "pop": 3, "cost_gold": 190, "cost_wood": 36, "train_time": 40, "trained_at": "hall", "min_age": 1, "star": 102},
	"sun_erniang": {"name": "孙二娘", "hp": 230, "atk": 15, "cd": 1.1, "range": 210, "speed": 80, "radius": 13, "hero": true, "ranged": true, "proj_kind": "magic", "abilities": ["sun_erniang_q", "sun_erniang_w", "sun_erniang_e", "sun_erniang_r"], "hero_trainable": true, "pop": 3, "cost_gold": 190, "cost_wood": 36, "train_time": 40, "trained_at": "hall", "min_age": 1, "star": 103},
	"wang_dingliu": {"name": "王定六", "hp": 230, "atk": 18, "cd": 1, "range": 220, "speed": 96, "radius": 13, "hero": true, "ranged": true, "proj_kind": "magic", "abilities": ["wang_dingliu_q", "wang_dingliu_w", "wang_dingliu_e", "wang_dingliu_r"], "hero_trainable": true, "pop": 3, "cost_gold": 200, "cost_wood": 40, "train_time": 42, "trained_at": "hall", "min_age": 1, "star": 104},
	"yu_baosi": {"name": "郁保四", "hp": 480, "atk": 30, "cd": 1.05, "range": 26, "speed": 100, "radius": 13, "hero": true, "abilities": ["yu_baosi_q", "yu_baosi_w", "yu_baosi_e", "yu_baosi_r"], "hero_trainable": true, "pop": 3, "cost_gold": 200, "cost_wood": 46, "train_time": 42, "trained_at": "hall", "min_age": 1, "star": 105},
	"shi_qian": {"name": "时迁", "hp": 330, "atk": 26, "cd": 1, "range": 26, "speed": 100, "radius": 13, "hero": true, "abilities": ["shi_qian_q", "shi_qian_w", "shi_qian_e", "shi_qian_r"], "hero_trainable": true, "pop": 3, "cost_gold": 190, "cost_wood": 40, "train_time": 42, "trained_at": "hall", "min_age": 1, "star": 107},
	"duan_jingzhu": {"name": "段景住", "hp": 360, "atk": 30, "cd": 0.95, "range": 28, "speed": 110, "radius": 13, "hero": true, "cavalry": true, "abilities": ["duan_jingzhu_q", "duan_jingzhu_w", "duan_jingzhu_e", "duan_jingzhu_r"], "hero_trainable": true, "pop": 3, "cost_gold": 200, "cost_wood": 50, "train_time": 44, "trained_at": "hall", "min_age": 1, "star": 108},
	# __ABILITY_GEN_UNITS_END__
}

# 陷阱（喽啰 E 子菜单）：一次性地面机关。布在必经之路，敌人进 trigger_r 即触发一次后消失。
# 由 SagaBattle._traps + _trap_pass 结算；art_db TRAP_CELLS / 程序化绘制。
# effect.kind: aoe(落点范围物理伤) / stun(范围眩晕+微伤) / fire(地面长燃 DoT，复用 _spawn_ground_fire)
const TRAPS := {
	"trap_logs": {"name": "滚木礌石", "cost_gold": 40, "cost_wood": 20, "trigger_r": 70.0, "arm_t": 1.0,
		"color": Color("9c6b3a"), "effect": {"kind": "aoe", "dmg": 120.0, "radius": 90.0}},
	"trap_pit": {"name": "陷坑", "cost_gold": 35, "cost_wood": 18, "trigger_r": 60.0, "arm_t": 1.0,
		"color": Color("6b5a3a"), "effect": {"kind": "stun", "dur": 2.0, "dmg": 15.0, "radius": 80.0}},
	"trap_oil": {"name": "火油", "cost_gold": 50, "cost_wood": 25, "trigger_r": 65.0, "arm_t": 1.0,
		"color": Color("ff7a2a"), "effect": {"kind": "fire", "total": 150.0, "dur": 6.0, "radius": 95.0}},
}

# 物品注册表：出生/复活补给和未来商店、掉落共用同一物品实例系统。
# 字段约定：
# name/desc/color/icon/max_stack；stats 固定属性；stats_pct 百分比属性；
# active={target:self|point|unit, unit_team, range, radius, cooldown, cast_time, consume, effect={...}}；
# passive={unique_group,power,stats,stats_pct,triggers={on_attack/on_hit/on_damaged/on_kill/
# low_hp/periodic:{...}}}，也可用 passive 数组组合多个被动。
const ITEMS := {
	"health_potion": {"name": "血瓶", "desc": "立即恢复 200＋最大生命值的20%，不超过生命上限。使用后消耗。满血时不消耗。",
		"icon": "res://assets/ui/items/health_potion.svg", "color": Color("d95a50"), "max_stack": 6,
		"active": {"target": "self", "cooldown": 0.0, "cast_time": 0.0, "consume": true, "requires_missing_hp": true,
			"effect": {"target": "self", "heal": 200.0, "heal_max_hp_pct": 0.2}}},
}

# 技能定义：name,cd,targeted,radius,color,desc(UI), 以及 effect(数据化结算描述)。
# effect.kind: rally(治疗+攻击buff队友) / haste(队友移速) / smite(范围伤敌,可附slow,可cav加成,可self自身buff)
#              / debuff(减速+削攻于敌) / drag(拖入水+伤害) / path(交给关卡处理)
const ABILITIES := {
	"song_rally": {"name": "替天行道", "cd": 8.0, "targeted": false, "radius": 300.0, "color": Color("ffd24a"),
		"desc": "号令群雄：周围梁山兵\n回血{v}、攻击+30%/45%/60%（8秒）\n施放后 R 主动进入与 Q 等长的冷却（R 被动仍常驻）",
		"effect": {"kind": "rally", "heal": 42.0, "atk_mult_ranks": [1.30, 1.45, 1.60], "dur": 8.0}},
	"wu_fire": {"name": "锦囊火计", "cd": 9.0, "targeted": true, "weak_global": true, "radius": 95.0, "color": Color("ff7a2a"),
		"desc": "火攻：指定处腾起烈焰\n地面燃烧5秒，累计130灼伤", "effect": {"kind": "fire_dot", "dmg": 130.0, "dur": 5.0}},
	"lin_sweep": {"name": "回马枪", "cd": 7.0, "cd_ranks": [7.0, 7.0, 6.0], "targeted": false, "radius": 120.0, "color": Color("9fc8ff"),
		"desc": "架枪2秒，获得35%/45%/55%减伤\n首次近身受击反刺：55/80/105伤害、击退70并眩晕1/1.3/1.6秒",
		"effect": {"kind": "lin_guard", "dur": 2.0, "reduction_ranks": [0.35, 0.45, 0.55],
			"counter_radius": 120.0, "counter_dmg_ranks": [55.0, 80.0, 105.0], "counter_push": 70.0,
			"counter_stun_ranks": [1.0, 1.3, 1.6]}},
	"hua_shot": {"name": "百步穿杨", "cd": 6.0, "targeted": true, "radius": 48.0, "color": Color("a0e8c0"),
		"desc": "神箭破空，落点周围的敌军受到{v}伤害。", "effect": {"kind": "smite", "dmg": 50.0}},
	"chao_rally": {"name": "替天聚义", "cd": 9.0, "targeted": false, "radius": 200.0, "color": Color("ffd24a"),
		"desc": "晁盖号令七星，为自身和周围友军恢复 {v} 点生命，并使其攻击提高55%，持续8秒。", "effect": {"kind": "rally", "heal": 40.0, "atk_mult": 1.55, "dur": 8.0}},
	"gongsun_thunder": {"name": "五雷天罡", "cd": 8.0, "targeted": true, "radius": 95.0, "color": Color("8fd3ff"),
		"desc": "引五雷轰落，落点周围敌军受{v}伤害，移速降低50%，持续2.5秒。", "effect": {"kind": "smite", "dmg": 40.0, "slow": 0.5, "slow_dur": 2.5}},
	"liu_cleave": {"name": "朴刀扫击", "cd": 5.0, "targeted": false, "radius": 38.0, "color": Color("956c43"),
		"desc": "游戏招式：以朴刀扫击近身敌军，造成30伤害，使其移速降低50%，持续3秒。", "effect": {"kind": "smite", "dmg": 30.0, "slow": 0.5, "slow_dur": 3.0, "fixed_geometry": true}},
	"bai_drug": {"name": "蒙汗药酒", "cd": 19.0, "targeted": true, "radius": 110.0, "color": Color("b8e060"),
		"desc": "白胜泼出蒙汗药酒，大幅降低范围内敌军的移速和攻击力，持续 {v} 秒。", "effect": {"kind": "debuff", "slow": 0.25, "atk_mult": 0.4, "dur": 18.0}},
	"li_berserk": {"name": "排头砍去", "cd": 6.0, "targeted": false, "radius": 95.0, "color": Color("ff5544"),
		"desc": "黑旋风一斧撼地：身边官军\n受{v}伤害并眩晕3秒；自身狂暴", "effect": {"kind": "smite", "dmg": 26.0, "stun": 3.0, "self_atk": 1.4, "self_dur": 5.0}},
	"dai_dash": {"name": "神行甲马", "cd": 8.0, "targeted": false, "radius": 200.0, "color": Color("9ce0a0"),
		"desc": "作神行法：周围梁山兵\n移速+50%（8秒）", "effect": {"kind": "haste", "speed_mult": 1.5, "dur": 8.0}},
	"zhang_drag": {"name": "浪里拖人", "cd": 6.0, "targeted": true, "radius": 60.0, "color": Color("5fbfe0"),
		"desc": "旋流对范围内的敌军造成 {v} 点伤害，近水且路径畅通时还会将其拖向水边。", "effect": {"kind": "drag", "dmg": 55.0}},
	"shi_xiu_path": {"name": "指路·遇白杨转弯", "cd": 4.0, "targeted": false, "radius": 0.0, "color": Color("ffd866"),
		"desc": "石秀展开盘陀路图，以白杨枝指点转弯处。", "effect": {"kind": "path"}},
	"luan_smash": {"name": "铁棒横扫", "cd": 6.0, "targeted": false, "radius": 110.0, "color": Color("d0a060"),
		"desc": "（敌）栾廷玉铁棒横扫", "effect": {"kind": "smite", "dmg": 30.0, "slow": 0.5, "slow_dur": 3.0}},
	"hu_whips": {"name": "双鞭横扫", "cd": 10.0, "targeted": false, "radius": 120.0, "color": Color("d08050"),
		"desc": "（敌）呼延灼双鞭横扫", "effect": {"kind": "smite", "dmg": 32.0, "slow": 0.6, "slow_dur": 2.0}},
	"xu_drill": {"name": "钩镰枪法", "cd": 6.0, "targeted": false, "radius": 115.0, "color": Color("ffd24a"),
		"desc": "钩镰枪贴地横扫，对周围敌人造成 {v} 点伤害，对骑兵伤害翻倍。", "effect": {"kind": "smite", "dmg": 34.0, "cav_bonus": 2.0}},

	# ---- 官军大将·1v1 对战四技能组（敌方英雄用；复用现有 effect kind，名号官军化）----
	"guan_charge": {"name": "策马冲阵", "cd": 6.0, "targeted": false, "radius": 105.0, "color": Color("ff9a3a"),
		"desc": "（敌）官军大将原地发劲，对周围敌手造成 {v} 点伤害并使其减速，短时大幅提高自身攻击力。",
		"effect": {"kind": "smite", "dmg": 24.0, "slow": 0.4, "slow_dur": 1.5, "self_atk": 1.35, "self_dur": 5.0}},
	"guan_valor": {"name": "宿将之威", "passive": true, "cd": 0.0, "targeted": false, "radius": 0.0, "color": Color("d0a060"),
		"desc": "（敌）被动·宿将之威\n生命+、攻击+", "effect": {"kind": "passive", "atk_add": 4.0, "hp_add": 80.0}},
	"guan_fury": {"name": "困兽死战", "cd": 16.0, "targeted": false, "radius": 0.0, "color": Color("ff3322"),
		"desc": "（敌）困兽犹斗，6 秒内普攻威力大增，击中对手可吸血。",
		"effect": {"kind": "self_buff", "atk_add": 26.0, "lifesteal": 1.2, "dur": 6.0}},
	"guan_rally": {"name": "督战擂鼓", "cd": 11.0, "targeted": false, "radius": 200.0, "color": Color("ffd24a"),
		"desc": "（敌）大招·督战擂鼓\n周围官军回血、攻击+50%（8 秒）",
		"effect": {"kind": "rally", "heal": 36.0, "atk_mult": 1.5, "dur": 8.0}},
	"guan_barrage": {"name": "万箭压制", "cd": 7.0, "targeted": true, "radius": 100.0, "color": Color("cfd6dd"),
		"desc": "（敌）指定处万箭压制\n一次 {v} 伤害，箭簇钉地再灼 3 秒",
		"effect": {"kind": "smite", "dmg": 30.0, "dot_total": 18.0, "dot_dur": 3.0}},

	# ---- 第6关 大闹野猪林：鲁智深 ----
	"lu_sweep": {"name": "禅杖横扫", "cd": 5.0, "targeted": false, "radius": 120.0, "color": Color("e0c25a"),
		"desc": "花和尚抡杖横扫，对周围敌军造成 {v} 点伤害并使其减速。自身攻击提高45%，持续6秒。",
		"effect": {"kind": "smite", "dmg": 36.0, "slow": 0.35, "slow_dur": 2.5, "self_atk": 1.45, "self_dur": 6.0}},
	# ---- 第7关 醉打蒋门神：武松 / 蒋门神 ----
	"wu_kick": {"name": "玉环步·鸳鸯脚", "cd": 4.0, "targeted": false, "radius": 108.0, "color": Color("c8b0e8"),
		"desc": "醉步连环踢，周围敌军受{v}伤害，移速减半2秒。自身攻击提高35%，普攻吸血40%，持续5秒。",
		"effect": {"kind": "smite", "dmg": 34.0, "slow": 0.5, "slow_dur": 2.0, "self_atk": 1.35, "self_dur": 5.0, "self_lifesteal": 0.4, "self_lifesteal_dur": 5.0}},
	"jiang_smash": {"name": "泰山压顶", "cd": 5.0, "targeted": false, "radius": 122.0, "color": Color("d0703a"),
		"desc": "（敌）蒋门神挥拳横扫，对周围敌军造成 {v} 点伤害并使其减速。", "effect": {"kind": "smite", "dmg": 30.0, "slow": 0.5, "slow_dur": 2.0}},
	"shi_spear": {"name": "方天画戟·横扫", "cd": 5.0, "targeted": false, "radius": 125.0, "color": Color("b8c0d0"),
		"desc": "（敌）史文恭挥戟横扫，对周围敌军造成 {v} 点伤害，使其眩晕1.5秒并减速。", "effect": {"kind": "smite", "dmg": 34.0, "stun": 1.5, "slow": 0.5, "slow_dur": 2.0}},
	# ---- 第8关 东昌府·飞石没羽箭：张清（飞石由关卡逻辑驱动，被招安后玩家可用）----
	"zhang_stone": {"name": "飞石打将", "cd": 4.0, "targeted": true, "radius": 50.0, "color": Color("cfd6dd"),
		"desc": "飞石砸向敌阵，对落点周围的敌人造成 {v} 点伤害，短时间内大幅降低其移动速度。", "effect": {"kind": "smite", "dmg": 50.0, "slow": 0.08, "slow_dur": 1.6}},

	# ---- 自由模式·英雄技能组（每英雄 3 主动 + 1 被动；伤害随技能等级缩放）----
	# 宋江：指挥支援
	"song_banner": {"name": "忠义双旗", "cd": 7.0, "max_charges": 2, "charge_recovery": 7.0, "targeted": true,
		"weak_global": true, "radius": 130.0, "color": Color("ffd24a"),
		"desc": "最多储存 2 点能量，逐点恢复；依次插下蓝色「忠」旗与黄色「义」旗\n两旗均持续 5/7/9 秒：英雄减伤 20%/30%/40%，小兵与召唤物减伤 50%/65%/80%\n忠旗每秒回血 20/25/30；义旗攻速 +50%/+70%/+90%",
		"effect": {"kind": "ward", "ward_mode": "banner", "ward_style": "banner", "ward_radius": 130.0,
			"dur_ranks": [5.0, 7.0, 9.0], "hero_reduction_ranks": [0.20, 0.30, 0.40],
			"troop_reduction_ranks": [0.50, 0.65, 0.80], "heal_ranks": [20.0, 25.0, 30.0],
			"atkspeed_ranks": [1.50, 1.70, 1.90], "banner_variants": ["loyalty", "righteous"], "pulse": 1.0}},
	"song_fire": {"name": "火攻连营", "cd": 7.0, "targeted": true, "weak_global": true, "radius": 100.0, "color": Color("ff7a2a"),
		"desc": "指定处腾起烈焰\n地面每秒 20 灼伤，持续 5/8/10 秒(随等级)",
		"effect": {"kind": "fire_dot", "dps": 20.0, "dur_ranks": [5.0, 8.0, 10.0], "dmg": 100.0, "dur": 5.0}},
	"song_lead": {"name": "替天行道·仁义", "passive": true, "cd": 17.0, "cd_ranks": [17.0, 15.0, 13.0], "targeted": false, "radius": 170.0, "color": Color("ffd24a"),
		"desc": "被动·仁义之名：攻击+{v} / 生命+50 / 每秒回血3 / 常驻全军移速光环 +5%/10%/15%(随本技能等级)\n仗义疏财：宋江在场，全军击杀赏金 +25%\n主动·号令众将：全图友方英雄回血 90/140/190，并清除减速、定身、眩晕和沉默；施放后 Q 也进入冷却",
		"effect": {"kind": "passive", "atk_add": 3.0, "hp_add": 50.0, "regen": 3.0,
			"speed_aura_ranks": [1.05, 1.10, 1.15], "active_kind": "rally_heroes",
			"active_heal_ranks": [90.0, 140.0, 190.0], "cleanse_command_control": true}},
	# 林冲：近战突击
	"lin_charge": {"name": "豹影冲锋", "cd": 7.0, "targeted": false, "radius": 92.0, "color": Color("e0a24a"),
		"desc": "枪锋如豹爪横扫，周围敌军受{v}伤害，移速降低40%，持续1.5秒。自身攻击提高40%，持续5秒。", "effect": {"kind": "smite", "dmg": 23.0, "slow": 0.6, "slow_dur": 1.5, "self_atk": 1.4, "self_dur": 5.0}},
	"lin_storm": {"name": "横扫千军", "cd": 11.0, "targeted": false, "radius": 122.0, "color": Color("7fb0ff"),
		"desc": "大范围横扫·震地\n官军受 {v} 伤害并眩晕 3 秒", "effect": {"kind": "smite", "dmg": 25.0, "stun": 3.0}},
	"lin_drill": {"name": "禁军教头", "passive": true, "cd": 0.0, "targeted": false, "radius": 0.0, "color": Color("c0a0ff"),
		"desc": "精研枪法，每升一级，攻击提高4点，普攻对骑兵的伤害倍率也随之提高。", "effect": {"kind": "passive", "atk_add": 4.0, "bonus_cav": 1.0}},
	# 花荣：神射
	"hua_rain": {"name": "箭雨", "cd": 7.0, "targeted": true, "weak_global": true, "radius": 100.0, "color": Color("a0e8c0"),
		"desc": "箭雨覆盖：一次 {v} 伤害\n箭簇钉地再灼 3 秒；命中减速 50%，持续 3 秒",
		"effect": {"kind": "smite", "dmg": 28.0, "dot_total": 21.0, "dot_dur": 3.0, "slow": 0.5, "slow_dur": 3.0}},
	"hua_pin": {"name": "定身神箭·五连珠", "cd": 6.0, "targeted": true, "target": "unit", "unit_team": "enemy",
		"combat_only": true, "weak_global": true, "radius": 0.0, "color": Color("8fd3ff"),
		"desc": "无限射程单体神箭：造成 24/34/43 伤害并定身 2/2.5/3 秒\n接下来五次普攻优先射击该目标，且无视攻击距离",
		"effect": {"kind": "hua_pin_target", "dmg_ranks": [24.0, 34.0, 43.0],
			"root_ranks": [2.0, 2.5, 3.0], "lock_shots": 5}},
	"hua_eye": {"name": "小李广", "passive": true, "cd": 0.0, "targeted": false, "radius": 0.0, "color": Color("a0e8c0"),
		"desc": "箭术精进，每升一级，攻击提高3点，射程增加30。", "effect": {"kind": "passive", "atk_add": 3.0, "range_add": 30.0}},
	"hua_blade": {"name": "百步穿杨", "cd": 15.0, "cd_ranks": [15.0, 14.0, 12.0], "cast_windup": 1.0,
		"targeted": true, "target": "unit", "unit_team": "enemy", "combat_only": true, "weak_global": true,
		"radius": 0.0, "color": Color("ffd86a"),
		"desc": "蓄力 1 秒射击单个目标；秒杀非敌将单位\n敌将受最大生命 20%/25%/30% 伤害，并在 5 秒内每秒再受最大生命 3%/4%/5% 伤害",
		"effect": {"kind": "hua_snipe", "hero_burst_ranks": [0.20, 0.25, 0.30],
			"hero_dot_ranks": [0.03, 0.04, 0.05], "dot_dur": 5.0, "dot_tick": 1.0, "cast_range": 760.0}},
	# 李逵：狂战
	"li_whirl": {"name": "黑旋风", "cd": 7.0, "targeted": false, "radius": 110.0, "color": Color("ff5544"),
		"desc": "双斧旋起黑风，周围敌军受{v}伤害。自身攻击提高30%，持续4秒。", "effect": {"kind": "smite", "dmg": 28.0, "self_atk": 1.3, "self_dur": 4.0}},
	"li_rage": {"name": "嗜血狂斩", "cd": 8.0, "targeted": false, "radius": 95.0, "color": Color("ff3322"),
		"desc": "血溅四方：身边官军受 {v} 伤害\n自身嗜血回血（6秒）", "effect": {"kind": "smite", "dmg": 23.0, "self_atk": 1.3, "self_dur": 6.0, "self_lifesteal": 0.5, "self_lifesteal_dur": 6.0}},
	"li_brawn": {"name": "蛮力", "passive": true, "stats_damage": true, "cd": 0.0, "targeted": false, "radius": 0.0, "color": Color("ff7766"),
		"desc": "被动·黑铁筋骨\n生命+、攻击吸血；普攻50%概率\n向120范围所有官军各投一斧（普攻伤害）",
		"effect": {"kind": "passive", "hp_add": 120.0, "lifesteal": 0.15, "atk_add": 2.0,
			"axe_chance": 0.50, "axe_radius": 120.0, "axe_art": "axe"}},

	# ===== 英雄技能改版（林冲/花荣/李逵）=====
	# 林冲 Q：窄直线破阵。普通兵被推退，骑兵/武将不退、改为露出破绽（削甲）。
	"lin_thrust": {"name": "丈八·破阵突刺", "cd": 7.0, "targeted": true, "radius": 260.0, "color": Color("c0a0ff"),
		"desc": "固定260射程窄线贯穿，造成45/65/85伤害\n普通兵击退60/80/100；骑兵与武将削甲2/4/6，持续5秒",
		"effect": {"kind": "line_nuke", "dmg_ranks": [45.0, 65.0, 85.0], "len": 260.0, "width": 48.0,
			"fixed_geometry": true,
			"lin_break": true, "push_ranks": [60.0, 80.0, 100.0], "def_down_ranks": [2.0, 4.0, 6.0], "def_down_dur": 5.0}},
	# 林冲 E：稳定枪势替代随机吸血；骑兵每刀叠两层，保留鲜明克骑定位。
	"lin_predator": {"name": "八十万禁军教头", "passive": true, "cd": 0.0, "targeted": false, "radius": 0.0, "color": Color("c8e0ff"),
		"desc": "被动：攻击+{v}；连续攻击同一目标叠枪势（4秒，最多3层）\n满层本次攻击+35/55/75伤害，并按实际伤害35%/45%/55%回血；骑兵每击叠2层",
		"effect": {"kind": "passive", "atk_add": 3.0, "lin_spear": true, "stack_dur": 4.0, "max_stacks": 3,
			"bonus_ranks": [35.0, 55.0, 75.0], "heal_frac_ranks": [0.35, 0.45, 0.55], "cavalry_stacks": 2}},
	# 林冲 R：只点敌将；目标在点将持续期内死亡即结算，不要求林冲亲自补刀。
	"lin_chrono": {"name": "豹子头·点将", "cd": 15.0, "cd_ranks": [15.0, 14.0, 12.0], "targeted": true,
		"target": "unit", "unit_team": "enemy", "combat_only": true, "hero_only": true, "radius": 0.0, "color": Color("ffd06a"),
		"desc": "520范围只点敌方武将，突进单挑5/6/7秒\n林冲减伤30%/40%/50%、攻速+40%/60%/80%；目标期间死亡则回血30%/40%/50%并刷新Q/W",
		"effect": {"kind": "lin_duel", "cast_range": 520.0, "dur_ranks": [5.0, 6.0, 7.0],
			"reduction_ranks": [0.30, 0.40, 0.50], "atkspeed_ranks": [1.40, 1.60, 1.80],
			"heal_pct_ranks": [0.30, 0.40, 0.50], "dash_gap": 34.0}},
	# 花荣 Q·凌空闪：闪现落地后进入 5 秒身法强化，不再造成沿途范围伤害
	"hua_blink": {"name": "凌空闪·穿云箭", "cd": 12.0, "cd_ranks": [12.0, 9.0, 7.0], "targeted": true, "radius": 330.0, "color": Color("a0e8c0"),
		"desc": "闪现至落点；落地后 5 秒内获得 30%/60%/90% 闪避\n并提升 30%/40%/50% 移动速度",
		"effect": {"kind": "blink_shot", "len": 330.0, "width": 72.0, "buff_dur": 5.0,
			"evasion_ranks": [0.30, 0.60, 0.90], "move_ranks": [1.30, 1.40, 1.50]}},
	# 李逵 Q·双斧回旋：两柄板斧绕身旋飞，持续扫伤减速
	"li_axes": {"name": "双斧回旋", "cd": 6.0, "targeted": false, "radius": 120.0, "color": Color("ff7744"),
		"desc": "两柄板斧绕身旋飞 3 秒，仅造成少量伤害并减速\n自身获得50%减伤，持续5秒；配合蛮力冲入敌阵普攻",
		"effect": {"kind": "orbit_axes", "dmg": 4.8, "slow": 0.5, "slow_dur": 1.0, "dur": 3.0, "tick": 0.5,
			"self_reduction": 0.50, "self_reduction_dur": 5.0, "orbit_art": "axe"}},
	# 李逵 W·莽撞冲锋（矢量·单击方向）：原地蓄力 1 秒，朝指向猛冲，撞伤沿途
	"li_charge": {"name": "莽撞冲锋", "cd": 7.0, "targeted": true, "radius": 210.0, "color": Color("ff9a3a"),
		"desc": "选定方向蓄力 1 秒后猛冲，期间物理免疫\n撞翻沿途官军，受 {v} 伤害并减速",
		"effect": {"kind": "charge", "dmg": 36.0, "windup": 1.0, "dist": 210.0, "width": 56.0,
			"slow": 0.4, "slow_dur": 1.0, "phys_immune": true}},
	# 李逵 R·嗜血暴走（主动）：5 秒内 +30 攻击、150% 吸血
	"li_fury": {"name": "嗜血暴走", "cd": 17.0, "targeted": false, "radius": 0.0, "color": Color("ff2a1a"),
		"desc": "大招·黑旋风嗜血暴走\n5 秒内 攻击 +30、吸血 150%",
		"effect": {"kind": "self_buff", "atk_add": 30.0, "lifesteal": 1.5, "dur": 5.0}},

	# ===== 入云龙·公孙胜 =====
	# Q·黑雨：低伤害压制天气；核心是压低攻速并令普攻概率落空，与宋江纯伤害地火分工。
	"gong_blackrain": {"name": "黑雨", "cd": 11.0, "cd_ranks": [11.0, 9.0, 8.0], "targeted": true,
		"radius": 100.0, "color": Color("6a4fb0"),
		"desc": "400距离内指定战阵降下黑雨（倍率3施法距离480），基础半径100（倍率3为120），持续6/7/8秒\n每秒2/3/4伤害，降低敌军15%/20%/25%攻速，并使其普攻有20%/30%/40%概率落空",
		"effect": {"kind": "black_rain", "follow": false, "cast_range": 400.0,
			"radius_growth": 0.25, "cast_range_growth": 0.25,
			"dps_ranks": [2.0, 3.0, 4.0], "dur_ranks": [6.0, 7.0, 8.0],
			"attack_slow_ranks": [0.85, 0.80, 0.75], "attack_miss_ranks": [0.20, 0.30, 0.40]}},
	# W·冰墙：墙长、伤害与留场时间均随等级成长；撞上墙线的敌军会被重度减速。
	"gong_icewall": {"name": "冰墙", "cd": 11.0, "cd_ranks": [11.0, 9.0, 8.0],
		"targeted": true, "radius": 60.0, "color": Color("9fd8ff"),
		"desc": "320距离内朝指向凝出冰墙，伤害20/35/50\n墙长150/180/210，阻路5/6/7秒；命中减速50%持续2秒",
		"effect": {"kind": "ice_wall", "cast_range": 320.0, "scale_cast_range": false,
			"dmg_ranks": [20.0, 35.0, 50.0], "range": 320.0,
			"len_ranks": [150.0, 180.0, 210.0], "dur_ranks": [5.0, 6.0, 7.0],
			"slow": 0.50, "slow_dur": 2.0}},
	# E·百兽奔袭：机制仍是直线击退控场，表现改为复用一张猛兽素材组成兽群冲锋。
	"gong_slow": {"name": "百兽奔袭", "cd": 11.0, "cd_ranks": [11.0, 11.0, 11.0],
		"targeted": true, "radius": 60.0, "color": Color("c98245"),
		"desc": "召来兽群沿固定 320 长直线奔袭，造成 25/40/55 伤害\n将敌军推退 120/150/180，并减速 30% 持续 2 秒\n英雄倍率只小幅增加宽度（倍率3为168）；弹道速度为自身移速的 500%",
		"effect": {"kind": "beast_stampede", "cast_range": 320.0, "len": 320.0, "width": 120.0,
			"scale_radius": false, "scale_len": false, "scale_cast_range": false, "width_growth": 0.50,
			"dmg_ranks": [25.0, 40.0, 55.0], "push_ranks": [120.0, 150.0, 180.0],
			"slow": 0.70, "slow_dur": 2.0, "beast_count": 7, "proj_speed_mult": 5.0}},
	# R·画龙点睛：恢复原版召龙及原数值；金龙远程吐火并带 50 范围溅射。
	"gong_dragon": {"name": "画龙点睛", "cd": 17.0, "targeted": false, "radius": 0.0, "color": Color("ffd24a"),
		"desc": "大招·点睛唤龙\n召一条远程吐火金龙助战（血/攻为本体 100%/150%/200%）\n吐火带小范围溅射·持续 15 秒",
		"effect": {"kind": "summon", "unit": "dragon_summon", "count": 1, "summon_kind": "dragon", "copy_caster": true,
			"copy_mult": [1.0, 1.5, 2.0], "dur": 15.0}},

	# ===== 行者·武松 =====
	# Q·驱使猛虎：场上最多双虎，重放整组替换；每只为旧版单虎生命的75%、攻击的70%。
	"wu_tigers": {"name": "驱使猛虎", "cd": 14.0, "cd_ranks": [14.0, 12.0, 11.0],
		"targeted": false, "radius": 0.0, "color": Color("e8a23c"),
		"desc": "召出两只大型猛虎助战 16 秒，重放整组替换\n每只生命为本体 60%/82.5%/105%，攻击为本体 63%/84%/105%",
		"effect": {"kind": "summon", "unit": "tiger_summon", "count": 2, "summon_kind": "tiger",
			"copy_caster": true, "copy_hp_mult": [0.60, 0.825, 1.05], "copy_atk_mult": [0.63, 0.84, 1.05],
			"visual_scale": 1.25, "replace_existing": true, "dur": 16.0}},
	# W·三碗不过岗：保留醉酒的正负随机收益，缩短冷却并固定持续 20 秒。
	"wu_wine": {"name": "三碗不过岗", "cd": 21.0, "targeted": false, "radius": 0.0, "color": Color("ffcf66"),
		"desc": "大碗饮酒·醉态飘忽\n20 秒内移动/攻速独立随机起落（随等级浮动更大）",
		"effect": {"kind": "drunk_buff", "lo": [0.9, 0.7, 0.7], "hi": [1.3, 1.5, 1.8], "dur": 20.0}},
	# E·双镔铁戒刀：横扫周围少量伤害并削甲 2/4/6
	"wu_blades": {"name": "双镔铁戒刀", "cd": 7.0, "targeted": false, "radius": 110.0, "color": Color("cdd6df"),
		"desc": "双刀横扫·周围官军受 {v} 伤害\n削甲 2/4/6 并致盲 3 秒（攻击必失）",
		"effect": {"kind": "smite", "dmg": 36.0, "def_down": [2.0, 4.0, 6.0], "def_down_dur": 8.0, "blind": 3.0}},
	# R·醉神大闹快活林：学会后普攻常驻分裂；主动期间物免、每次有效平攻叠攻并在结束时转血。
	"wu_drunkgod": {"name": "醉神大闹快活林", "cd": 28.0, "cd_ranks": [28.0, 24.0, 21.0],
		"targeted": false, "radius": 0.0, "color": Color("ffce4a"),
		"desc": "被动：学会后普攻常驻 50%/65%/80% 分裂\n主动：物理免疫 8/10/12 秒；每次有效普攻 +10/12/15 攻，最多5层；结束时挡下伤害的50%转为回血",
		"effect": {"kind": "drunk_god", "bonus": [10.0, 12.0, 15.0], "dur_ranks": [8.0, 10.0, 12.0],
			"max_stacks": 5, "cleave_ranks": [0.50, 0.65, 0.80]}},

	# ===== 驻守战·官军地方大将 技能（敌方用；全部复用现有 effect kind，名号官军化）=====
	"jd_lance": {"name": "节度横扫", "cd": 6.0, "targeted": false, "radius": 118.0, "color": Color("d0a050"),
		"desc": "（敌）挥动兵器横扫，对身边敌手造成 {v} 点伤害，使其眩晕并减速。",
		"effect": {"kind": "smite", "dmg": 30.0, "stun": 1.4, "slow": 0.5, "slow_dur": 2.0}},
	"jd_charge": {"name": "策马踏阵", "cd": 6.0, "targeted": false, "radius": 110.0, "color": Color("ff9a3a"),
		"desc": "（敌）战马原地重踏，对周围敌手造成 {v} 点伤害并使其减速，骑将的攻击力短时大增。",
		"effect": {"kind": "smite", "dmg": 26.0, "slow": 0.45, "slow_dur": 1.6, "self_atk": 1.4, "self_dur": 5.0}},
	"tong_drums": {"name": "童贯督战", "cd": 11.0, "targeted": false, "radius": 220.0, "color": Color("ffd24a"),
		"desc": "（敌）童贯擂鼓，自己和周围友军恢复 {v} 点气血，攻击力提高 60%，持续 9 秒。",
		"effect": {"kind": "rally", "heal": 50.0, "atk_mult": 1.6, "dur": 9.0}},
	"ling_cannon": {"name": "轰天雷·火炮", "cd": 12.0, "targeted": true, "radius": 120.0, "color": Color("ff7a2a"),
		"desc": "（敌）凌振火炮轰击\n指定处炸开烈焰，每秒 28 灼伤·持续 5 秒",
		"effect": {"kind": "fire_dot", "dps": 28.0, "dur": 5.0, "dmg": 140.0}},
	"wei_fire": {"name": "神火·焚天", "cd": 13.0, "targeted": true, "radius": 105.0, "color": Color("ff5522"),
		"desc": "（敌）神火将魏定国布火阵\n指定处腾起神火，每秒 24 灼伤·持续 6 秒",
		"effect": {"kind": "fire_dot", "dps": 24.0, "dur": 6.0, "dmg": 144.0}},
	"shan_flood": {"name": "圣水·水淹", "cd": 11.0, "targeted": true, "radius": 110.0, "color": Color("5fbfe0"),
		"desc": "（敌）圣水将引水倒灌，对落点附近的对手造成 {v} 点伤害并使其大幅减速。",
		"effect": {"kind": "smite", "dmg": 36.0, "slow": 0.3, "slow_dur": 4.0}},
	"jd_valor": {"name": "宿将之威", "passive": true, "cd": 0.0, "targeted": false, "radius": 0.0, "color": Color("d0a060"),
		"desc": "（敌）被动·宿将之威\n久经沙场，生命 +、攻击 +",
		"effect": {"kind": "passive", "atk_add": 4.0, "hp_add": 90.0}},
	# __ABILITY_ABILITIES_HERE__
	# __ABILITY_GEN_ABIL_START__
	"lu_junyi_q": {"name": "枪走龙蛇", "cd": 7, "targeted": false, "radius": 250, "color": Color("ffd24a"), "desc": "银枪绕身横扫，每半秒对周围敌人造成 {v} 点伤害并使其减速。", "effect": {"kind": "orbit_axes", "dmg": 30, "slow": 0.7, "slow_dur": 1.5, "dur": 3, "tick": 0.5}},
	"lu_junyi_w": {"name": "疗伤金创", "cd": 18, "targeted": true, "radius": 220, "color": Color("a0e8c0"), "desc": "玉麒麟于阵中钉下一根金创疗伤桩，立在原地不断为四周弟兄回血——桩在血不止，可随大军前推再插。", "effect": {"kind": "ward", "ward_mode": "heal", "ward_style": "heal", "ward_radius": 220, "pulse": 1.0, "heal_ranks": [14, 20, 28], "dur_ranks": [14, 16, 18]}},
	"lu_junyi_e": {"name": "棍棒天下", "cd": 0, "targeted": false, "radius": 0, "color": Color("ffd24a"), "passive": true, "desc": "卢俊义棍棒枪法俱为天下无双，出手时有几率施出致命重击。", "effect": {"kind": "passive", "crit_chance": 0.08, "crit_mult": 1.8}},
	"lu_junyi_r": {"name": "万军取首", "cd": 28, "targeted": true, "radius": 70, "color": Color("ff3322"), "desc": "刀光齐落，对落点周围敌人造成 {v} 点伤害并使其短暂眩晕。随后 3 秒内，自身普攻可吸血。", "effect": {"kind": "smite", "dmg": 110, "stun": 0.6, "self_lifesteal": 0.8, "self_lifesteal_dur": 3}},
	"wu_yong_q": {"name": "智珠破阵", "cd": 7, "targeted": true, "radius": 0, "color": Color("8fd3ff"), "desc": "智多星掐指放出一颗流转的智珠，沿线贯穿敌阵，所过者受创 {v} 并迟滞。", "effect": {"kind": "line_nuke", "dmg": 45, "len": 300, "width": 40, "slow": 0.6, "slow_dur": 2}},
	"wu_yong_w": {"name": "迷魂困雾", "cd": 8, "targeted": false, "radius": 240, "color": Color("6a4fb0"), "desc": "周身骤起一团乱雾，迷障近敌耳目，受创 {v} 且片刻无法施法。", "effect": {"kind": "smite", "dmg": 40, "silence": 2}},
	"wu_yong_e": {"name": "神出鬼没", "cd": 0, "targeted": false, "radius": 0, "color": Color("a0e8c0"), "passive": true, "desc": "吴用行踪诡谲虚实难测，临敌时常令对手扑空，凭空避开来袭。", "effect": {"kind": "passive", "evasion": 0.1}},
	"wu_yong_r": {"name": "锁链连环", "cd": 28, "targeted": true, "radius": 0, "color": Color("ff7a2a"), "desc": "吴用布下连环锁阵，持续 {v} 秒。阵内敌军持续眩晕。", "effect": {"kind": "chrono", "dur": 4, "radius_ranks": [180, 200, 220]}},
	"guan_sheng_q": {"name": "怒涛冲霄", "cd": 7, "targeted": true, "radius": 180, "color": Color("9fd8ff"), "desc": "大刀关胜引动潜流，于落点掀起冲天怒涛，敌众被掀翻昏厥并受创 {v}。", "effect": {"kind": "smite", "dmg": 45, "stun": 1.4, "slow": 0.6, "slow_dur": 2}},
	"guan_sheng_w": {"name": "潮涌偃月", "cd": 4.0, "cd_ranks": [4.0, 3.0, 2.0], "targeted": false, "radius": 0, "color": Color("ffd24a"), "passive": true, "desc": "冷却就绪后，下次普攻攻击力 +{v}，水浪横扫前方 {angle}°、{range} 米内的敌人。", "effect": {"kind": "passive", "tide_bonus": 10.0, "tide_reach": 160.0, "tide_angle": 100.0}},
	"guan_sheng_e": {"name": "标定要津", "cd": 9, "targeted": true, "radius": 32, "color": Color("a0e8c0"), "desc": "于战场要津暗下标记，关胜身随刀走、瞬移占据有利之位。", "effect": {"kind": "blink", "dist": 220, "dmg": 30.0}},
	"guan_sheng_r": {"name": "幽冥战舸", "cd": 31, "targeted": true, "radius": 250, "color": Color("9fd8ff"), "desc": "召来一艘幽冥战舸破浪压境，撞翻一片敌军、重创 {v} 并将其昏厥镇住。", "effect": {"kind": "smite", "dmg": 90, "stun": 1.5, "slow": 0.5, "slow_dur": 3}},
	"qin_ming_q": {"name": "霹雳连枝", "cd": 3, "targeted": true, "radius": 0, "color": Color("8fd3ff"), "desc": "霹雳火掷出一道连枝惊雷，在敌群间逐个跳跃弹射，每跳威力递减，初击 {v}。", "effect": {"kind": "chain_nuke", "dmg": 30, "jumps": 5, "jump": 200, "falloff": 0.85}},
	"qin_ming_w": {"name": "落雷殛敌", "cd": 5, "targeted": true, "radius": 50, "color": Color("8fd3ff"), "desc": "凝空一道焦雷直劈落点之敌，轰然炸裂、致创 {v} 并震得对手呆立。", "effect": {"kind": "smite", "dmg": 50, "stun": 0.6}},
	"qin_ming_e": {"name": "电芒缠身", "cd": 0, "targeted": false, "radius": 0, "color": Color("8fd3ff"), "passive": true, "desc": "电芒缠绕狼牙棒，普攻命中时对该目标追加伤害。", "effect": {"kind": "passive", "on_hit_dmg": 10}},
	"qin_ming_r": {"name": "雷霆之怒", "cd": 31, "targeted": false, "radius": 0, "color": Color("8fd3ff"), "desc": "雷霆轰顶，对全图敌军造成 {v} 点伤害并使其减速，驻防在建筑内的部队除外。", "effect": {"kind": "global_nuke", "dmg": 40, "slow": 0.7, "slow_dur": 1.5}},
	"hu_yanzhuo_q": {"name": "风雷双鞭", "cd": 7, "targeted": true, "radius": 120, "color": Color("8fd3ff"), "desc": "双鞭砸落，对范围内敌人造成 {v} 点伤害，眩晕 0.8 秒，同时缴械 2.5 秒使其无法普攻。", "effect": {"kind": "smite", "dmg": 45, "stun": 0.8, "disarm": 2.5}},
	"hu_yanzhuo_w": {"name": "横扫千军", "cd": 0, "targeted": false, "radius": 0, "color": Color("ffd24a"), "passive": true, "desc": "双鞭普攻命中时对目标追加伤害，连环马阵的攻击光环随技能等级增强。", "effect": {"kind": "passive", "on_hit_dmg": 12, "aura_power_ranks": [1.14, 1.22, 1.30]}},
	"hu_yanzhuo_e": {"name": "连环护甲", "cd": 12, "targeted": false, "radius": 250, "color": Color("a0e8c0"), "desc": "以连环马阵法护住周遭弟兄，为其披上一层可挡刀枪的甲气，吸伤 {v}。", "effect": {"kind": "shield", "shield": 150, "dur": 6, "allies": true, "radius": 250}},
	"hu_yanzhuo_r": {"name": "神威鞭法", "cd": 28, "targeted": false, "radius": 0, "color": Color("ff3322"), "desc": "呼延灼神威贯顶，双鞭之力暴涨，平攻大增 {v} 并大口吸取敌血，持续一阵。", "effect": {"kind": "self_buff", "atk_add": 30, "lifesteal": 0.4, "dur": 8}},
	"chai_jin_q": {"name": "幽火重锤", "cd": 7, "targeted": true, "radius": 100, "color": Color("6a4fb0"), "desc": "小旋风掷出一记缠着幽火的重锤，砸晕敌众、致创 {v}，余烬尚要灼烧片刻。", "effect": {"kind": "smite", "dmg": 40, "stun": 1.2, "dot_total": 40, "dot_dur": 3}},
	"chai_jin_w": {"name": "饮血之魂", "cd": 0, "targeted": false, "radius": 0, "color": Color("ff3322"), "passive": true, "desc": "柴进刀刃附有索命之魂，每次砍杀都将敌血回补己身。", "effect": {"kind": "passive", "lifesteal": 0.5}},
	"chai_jin_e": {"name": "夺命一击", "cd": 0, "targeted": false, "radius": 0, "color": Color("ffd24a"), "passive": true, "desc": "出手之间暗藏夺命杀招，时而一击致命，造成成倍重创。", "effect": {"kind": "passive", "crit_chance": 0.1, "crit_mult": 2}},
	"chai_jin_r": {"name": "丹书铁券", "cd": 31, "targeted": false, "radius": 0, "color": Color("6a4fb0"), "desc": "凭祖传丹书铁券护身，柴进周身罩起一层化解致命之伤的魂甲，吸伤 {v}。", "effect": {"kind": "shield", "shield": 250, "dur": 6, "allies": false}},
	"li_ying_q": {"name": "寒霜飞爪", "cd": 0, "targeted": false, "radius": 0, "color": Color("9fd8ff"), "passive": true, "desc": "扑天雕箭如寒霜，凡中箭者周身冻凝、步履迟滞难行。", "effect": {"kind": "passive", "on_hit_slow": 0.6, "on_hit_slow_dur": 1.5}},
	"li_ying_w": {"name": "罡风扑面", "cd": 9, "targeted": true, "radius": 150, "color": Color("9fd8ff"), "desc": "振翅卷起罡风，对落点周围的敌人造成 {v} 点伤害，将其向外掀退并眩晕 {v} 秒。", "effect": {"kind": "knockback", "dmg": 20, "push": 120, "radius": 150, "stun": 1}},
	"li_ying_e": {"name": "乱箭攒射", "cd": 8, "targeted": false, "radius": 0, "color": Color("a0e8c0"), "desc": "李应张弓朝前方泼出一片箭雨，扇面之内敌众皆受箭创 {v}。", "effect": {"kind": "sector_nuke", "dmg": 35, "range": 280, "arc": 60, "slow": 0.7, "slow_dur": 1.5}},
	"li_ying_r": {"name": "百步穿杨", "cd": 0, "targeted": false, "radius": 0, "color": Color("ffd24a"), "passive": true, "desc": "扑天雕箭术精湛，射程和攻击力提高，普攻更易暴击，暴击伤害也随之提高。", "effect": {"kind": "passive", "atk_add": 5, "crit_chance": 0.08, "crit_mult": 1.8, "range_add": 20}},
	"zhu_tong_q": {"name": "苍龙吐焰", "cd": 7, "targeted": false, "radius": 0, "color": Color("ff7a2a"), "desc": "美髯公催动龙威朝前喷出一道烈焰，扇面之敌尽被灼烧、受创 {v}。", "effect": {"kind": "sector_nuke", "dmg": 40, "range": 280, "arc": 50}},
	"zhu_tong_w": {"name": "龙尾拍击", "cd": 7, "targeted": true, "target": "unit", "radius": 0, "color": Color("ffd24a"), "desc": "美髯公甩动龙尾追击选定的敌人，命中造成 {v} 点伤害并将其击晕 1.8 秒。", "effect": {"kind": "bolt", "dmg": 35, "stun": 1.8, "proj_speed": 520}},
	"zhu_tong_e": {"name": "龙血之躯", "cd": 0, "targeted": false, "radius": 0, "color": Color("a0e8c0"), "passive": true, "desc": "朱仝身负龙血，生命上限提高，伤势也恢复得更快。", "effect": {"kind": "passive", "regen": 3, "hp_add": 80}},
	"zhu_tong_r": {"name": "神龙化身", "cd": 31, "targeted": false, "radius": 0, "color": Color("ff7a2a"), "desc": "美髯公化身巨龙 16 秒，生命上限、攻击力和攻速一并提高。", "effect": {"kind": "transform", "dur": 16, "form": {"atk_mult": 1.6, "hp_mult": 1.4, "atk_cd_mult": 0.85, "radius": 18.0, "tint": Color(1.2, 0.95, 0.7)}}},
	"lu_zhishen_q": {"name": "倒拔垂杨", "cd": 9, "targeted": true, "radius": 0, "color": Color("8a5a2a"), "desc": "花和尚奋力一杖砸地，劈出一道贯穿地裂——沿途官军受创 {v} 并被掀晕，裂沟更拱起一道阻路石墙，将去路硬生生截断数息。", "effect": {"kind": "fissure", "dmg": 45, "len": 320, "width": 40, "stun": 1.2, "slow": 0.5, "slow_dur": 2, "wall_dur": 4}},
	"lu_zhishen_w": {"name": "运禅蓄力", "cd": 6, "targeted": false, "radius": 0, "color": Color("ffd24a"), "desc": "花和尚凝神运杖，自身攻击提高 {v} 点，持续5秒。", "effect": {"kind": "self_buff", "atk_add": 40, "lifesteal": 0, "dur": 5}},
	"lu_zhishen_e": {"name": "余震撼地", "cd": 0, "targeted": false, "radius": 0, "color": Color("ff7a2a"), "passive": true, "desc": "花和尚挥动禅杖，普攻有几率震晕击中的目标。", "effect": {"kind": "passive", "bash_chance": 0.2, "bash_dur": 0.8}},
	"lu_zhishen_r": {"name": "禅杖回音", "cd": 31, "targeted": false, "radius": 280, "color": Color("8a5a2a"), "desc": "禅杖撼地，震晕周围敌军并使其减速。每人受一次伤害，基础为 {v}，击中敌人越多，伤害越高。", "effect": {"kind": "echo", "dmg": 55, "echo": 16, "stun": 1.2, "slow": 0.5, "slow_dur": 1.5}},
	"dong_ping_q": {"name": "双枪贯刺", "cd": 5, "targeted": true, "radius": 60, "color": Color("8fd3ff"), "desc": "掷出双枪贯穿落点，刺中者重创并迟滞 {v} 移速。", "effect": {"kind": "smite", "dmg": 50, "slow": 0.5, "slow_dur": 2}},
	"dong_ping_w": {"name": "幻身遁影", "cd": 8, "targeted": true, "radius": 100.0, "color": Color("a0c8ff"), "desc": "虚晃一枪化作幻影瞬移至指定处，避开围杀。", "effect": {"kind": "blink", "dist": 260, "dmg": 30.0}},
	"dong_ping_e": {"name": "枪诀疾驰", "cd": 0, "targeted": false, "radius": 100.0, "color": Color("9fd8ff"), "passive": true, "desc": "枪法愈练愈疾，被动提升移速、攻速与攻击。", "effect": {"kind": "passive", "speed_mult": 0.05, "atkspeed_add": 0.1, "atk_add": 3}},
	"dong_ping_r": {"name": "百枪分身", "cd": 28, "targeted": false, "radius": 100.0, "color": Color("8fd3ff"), "desc": "枪影重重，董平裂出 3 名与本体一般无二的双枪分身（承本体三~五成战力、半透蓝影现形），真假难辨乱敌阵脚。", "effect": {"kind": "summon", "summon_kind": "phantom", "count": 3, "copy_caster": true, "copy_mult": [0.3, 0.4, 0.5], "dur": 18, "unit": "tiger_summon"}},
	"zhang_qing_q": {"name": "没羽神石", "cd": 6, "targeted": true, "radius": 0, "color": Color("c0d8ff"), "desc": "没羽箭遥掷一记神石破空直飞，砸中路径上第一个敌人造成 {v} 巨伤并砸晕 1.6 秒——可被走位闪避。", "effect": {"kind": "bolt", "homing": false, "dmg": 60, "stun": 1.6, "proj_speed": 640, "len": 560, "width": 44}},
	"zhang_qing_w": {"name": "没羽飞石", "cd": 9, "targeted": true, "radius": 40, "color": Color("8fd3ff"), "desc": "掷出没羽飞石，对落点周围的敌人造成 {v} 点伤害并眩晕 {v} 秒。", "effect": {"kind": "smite", "dmg": 55, "stun": 1.8}},
	"zhang_qing_e": {"name": "纵身一跃", "cd": 8, "targeted": true, "radius": 100.0, "color": Color("a0e8c0"), "desc": "纵身跃向指定地点，落地时对周围敌人造成 {v} 点伤害。", "effect": {"kind": "blink", "dist": 220, "dmg": 30.0}},
	"zhang_qing_r": {"name": "月华隐踪", "cd": 28, "targeted": false, "radius": 330, "color": Color("c0d8ff"), "desc": "月华铺路，使周围友军的移动速度提高 50%，持续 {v} 秒。", "effect": {"kind": "haste", "speed_mult": 1.5, "dur": 12}},
	"yang_zhi_q": {"name": "豹突奔袭", "cd": 8, "targeted": false, "radius": 100.0, "color": Color("ffd24a"), "desc": "青面兽领军疾进，自身和周围友军获得 {v} 移速，持续8秒。", "effect": {"kind": "haste", "speed_mult": 1.45, "dur": 8}},
	"yang_zhi_w": {"name": "震地碎", "cd": 6, "targeted": false, "radius": 180, "color": Color("ff7a2a"), "desc": "重刀顿地，四周之敌震伤、眩晕并减速。", "effect": {"kind": "smite", "dmg": 45, "stun": 1.4, "slow": 0.5, "slow_dur": 2}},
	"yang_zhi_e": {"name": "重锤", "cd": 0, "targeted": false, "radius": 100.0, "color": Color("ffd24a"), "passive": true, "desc": "杨志重刀在手，攻击提高 {v} 点。普攻有几率震晕目标。", "effect": {"kind": "passive", "bash_chance": 0.18, "bash_dur": 0.9, "atk_add": 3}},
	"yang_zhi_r": {"name": "破甲锁敌", "cd": 19, "targeted": true, "radius": 40, "color": Color("ff7a2a"), "desc": "杨志瞄准甲缝重劈，伤及指定地点周围的敌军，并降低其护甲，持续 {v} 秒。", "effect": {"kind": "smite", "dmg": 30, "def_down": 8, "def_down_dur": 15}},
	"xu_ning_q": {"name": "枪气冲波", "cd": 6, "targeted": true, "radius": 100.0, "color": Color("8fd3ff"), "desc": "金枪荡出一道贯地枪气，沿线伤敌并减速。", "effect": {"kind": "line_nuke", "dmg": 45, "len": 300, "width": 80, "slow": 0.5, "slow_dur": 1.5}},
	"xu_ning_w": {"name": "钩镰激励", "cd": 8, "targeted": false, "radius": 250, "color": Color("ffd24a"), "desc": "传授钩镰枪法，为周围友军恢复 {v} 点生命，并暂时提升其攻击力。", "effect": {"kind": "rally", "heal": 20, "atk_mult": 1.3, "dur": 25}},
	"xu_ning_e": {"name": "钩镰穿击", "cd": 9, "targeted": true, "radius": 100.0, "color": Color("a0c8ff"), "desc": "短暂蓄力后挺枪突进，撞伤沿途敌人并使其减速。", "effect": {"kind": "charge", "dmg": 50, "windup": 0.3, "dist": 300, "width": 70, "slow": 0.5, "slow_dur": 1.5}},
	"xu_ning_r": {"name": "天崩枪威", "cd": 28, "targeted": false, "radius": 220, "color": Color("ff7a2a"), "desc": "枪劲震荡四方，对周围敌人造成伤害并使其眩晕 {v} 秒。", "effect": {"kind": "smite", "dmg": 40, "stun": 2.5}},
	"suo_chao_q": {"name": "急锋叱喝", "cd": 8, "targeted": false, "radius": 180, "color": Color("ff3322"), "desc": "急先锋一声暴喝，逼周围之敌撇下一切与他死战 2 秒，震伤并自披一层硬甲护盾。", "effect": {"kind": "smite", "dmg": 10, "taunt": 2.0, "self_shield": 70, "self_shield_dur": 4.0}},
	"suo_chao_w": {"name": "战饥追命", "cd": 8, "targeted": true, "radius": 30, "color": Color("ff7a2a"), "desc": "急先锋挥斧烙地，灼伤落点附近的敌人并使其减速。斧印持续灼烧范围内的敌军。", "effect": {"kind": "smite", "dmg": 15, "dot_total": 80, "dot_dur": 8, "slow": 0.6, "slow_dur": 8}},
	"suo_chao_e": {"name": "反旋斩", "cd": 0, "targeted": false, "radius": 100.0, "color": Color("ffd24a"), "passive": true, "desc": "大斧旋身回斩，被动赋予暴击与额外攻击。", "effect": {"kind": "passive", "crit_chance": 0.12, "crit_mult": 1.6, "atk_add": 2}},
	"suo_chao_r": {"name": "掷斧斩首", "cd": 21, "targeted": true, "target": "unit", "radius": 0, "color": Color("ff3322"), "desc": "急先锋掷出大斧，追击选定的敌人，命中时造成 {v} 点伤害。", "effect": {"kind": "bolt", "dmg": 120, "proj_speed": 560, "bolt_art": "axe"}},
	"dai_zong_q": {"name": "神行冲撞", "cd": 9, "targeted": true, "radius": 100.0, "color": Color("8fd3ff"), "desc": "踏甲马疾风千里直撞目标，沿途冲伤并减速。", "effect": {"kind": "charge", "dmg": 55, "windup": 0.4, "dist": 600, "width": 60, "slow": 0.5, "slow_dur": 1.5}},
	"dai_zong_w": {"name": "推山阔步", "cd": 8, "targeted": false, "radius": 100.0, "color": Color("a0e8c0"), "desc": "戴宗踏风疾行，自身和周围友军获得 {v} 移速，持续6秒。", "effect": {"kind": "haste", "speed_mult": 1.5, "dur": 6}},
	"dai_zong_e": {"name": "巨力重击", "cd": 0, "targeted": false, "radius": 100.0, "color": Color("ffd24a"), "passive": true, "desc": "神行步法提高移速。普攻命中时附加 {v} 点伤害，并有几率震晕目标。", "effect": {"kind": "passive", "bash_chance": 0.17, "bash_dur": 1, "on_hit_dmg": 10, "speed_mult": 0.04}},
	"dai_zong_r": {"name": "神行夺魄", "cd": 35, "targeted": true, "radius": 100.0, "color": Color("8fd3ff"), "desc": "戴宗施展神行术闪至指定地点，对落点周围敌军造成 {v} 点伤害并使其减速。", "effect": {"kind": "blink", "dist": 600, "dmg": 90, "slow": 0.5, "slow_dur": 1.5, "radius": 40}},
	"liu_tang_q": {"name": "振奋抢攻", "cd": 7, "targeted": false, "radius": 0, "color": Color("956c43"), "desc": "游戏招式：握紧朴刀抢攻，自身攻速提高50%、攻击提高30%，持续9秒。", "effect": {"kind": "atkspeed", "atkspeed": 1.5, "dur": 9, "self_atk": 1.3, "fixed_geometry": true}},
	"liu_tang_w": {"name": "朴刀横扫", "cd": 8, "targeted": false, "radius": 38, "color": Color("956c43"), "desc": "游戏招式：以朴刀横扫近身敌军，造成伤害 {v}。", "effect": {"kind": "smite", "dmg": 50, "fixed_geometry": true}},
	"liu_tang_e": {"name": "江湖身手", "cd": 0, "targeted": false, "radius": 0, "color": Color("956c43"), "passive": true, "desc": "游戏被动：江湖历练使刀法熟练，攻击随技能等级提高2 / 4 / 6。", "effect": {"kind": "passive", "atk_add": 2}},
	"liu_tang_r": {"name": "进步重劈", "cd": 21, "targeted": false, "radius": 40, "color": Color("956c43"), "desc": "游戏招式：进步重劈近身敌军，造成伤害 {v}，使其移速降低50%，持续3秒。", "effect": {"kind": "smite", "dmg": 100, "slow": 0.5, "slow_dur": 3, "fixed_geometry": true}},
	"shi_jin_q": {"name": "无界棍", "cd": 6, "targeted": true, "radius": 100.0, "color": Color("ffd24a"), "desc": "九纹龙抡棍贯出一线棍气，沿途重击并减速。", "effect": {"kind": "line_nuke", "dmg": 50, "len": 320, "width": 80, "slow": 0.5, "slow_dur": 1.5}},
	"shi_jin_w": {"name": "腾跃", "cd": 5, "targeted": true, "radius": 100.0, "color": Color("a0e8c0"), "desc": "借棍一点腾身跃起，瞬移至指定处突袭或脱身。", "effect": {"kind": "blink", "dist": 240, "dmg": 30.0}},
	"shi_jin_e": {"name": "金箍精通", "cd": 0, "targeted": false, "radius": 100.0, "color": Color("ffd24a"), "passive": true, "desc": "棍法纯熟，被动获暴击、吸血与额外攻击。", "effect": {"kind": "passive", "crit_chance": 0.1, "crit_mult": 1.8, "lifesteal": 0.5, "atk_add": 3}},
	"shi_jin_r": {"name": "齐天分身", "cd": 28, "targeted": false, "radius": 100.0, "color": Color("ffd24a"), "desc": "棍影化身召出群猴助战，围成棍阵乱打来敌。", "effect": {"kind": "summon", "summon_kind": "monkey", "count": 4, "copy_caster": true, "copy_mult": [0.3, 0.4, 0.5], "dur": 16, "unit": "tiger_summon"}},
	"mu_hong_q": {"name": "天石崩坠", "cd": 7, "targeted": true, "radius": 180, "color": Color("ff7a2a"), "desc": "撼天巨力震落乱石砸向落点，伤敌并眩晕 {v} 秒。", "effect": {"kind": "smite", "dmg": 45, "stun": 1.4}},
	"mu_hong_w": {"name": "投掷", "cd": 8, "targeted": true, "radius": 100.0, "color": Color("ffd24a"), "desc": "穆弘双臂一收，将前方一线的敌人拽向自己，造成伤害并将其震晕。", "effect": {"kind": "pull", "dmg": 50, "len": 300, "width": 80, "pull_dist": 200, "stun": 1}},
	"mu_hong_e": {"name": "拔树横扫", "cd": 7, "targeted": true, "radius": 100.0, "color": Color("a0e8c0"), "desc": "连根拔树横扫一线，沿途之敌尽数砸伤减速。", "effect": {"kind": "line_nuke", "dmg": 40, "len": 280, "width": 90, "slow": 0.5, "slow_dur": 1.5}},
	"mu_hong_r": {"name": "撼天巨化", "cd": 0, "targeted": false, "radius": 100.0, "color": Color("ff7a2a"), "passive": true, "desc": "没遮拦体魄愈壮，被动巨增攻击、血量与攻击距离。", "effect": {"kind": "passive", "atk_add": 5, "hp_add": 140, "range_add": 10}},
	"lei_heng_q": {"name": "野斧横飞", "cd": 5, "targeted": true, "radius": 0, "color": Color("ff7a2a"), "desc": "向阵前掷出旋斧贯穿一线，劈伤{v}并放缓敌势。", "effect": {"kind": "line_nuke", "dmg": 40, "len": 200, "width": 36, "slow": 0.7, "slow_dur": 1.5}},
	"lei_heng_w": {"name": "唤虎引豹", "cd": 21, "targeted": false, "radius": 0, "color": Color("a0e8c0"), "desc": "插翅虎啸聚林中猛兽两头助阵，共逐官军。", "effect": {"kind": "summon", "unit": "tiger_summon", "count": 2, "summon_kind": "beast", "hp": [260, 320, 380], "atk": [18, 22, 26], "dur": 35}},
	"lei_heng_e": {"name": "野性本能", "cd": 0, "targeted": false, "radius": 0, "color": Color("ffd24a"), "passive": true, "desc": "插翅虎凭野性本能出手更快，自身的生命恢复速度也随之提高。", "effect": {"kind": "passive", "atkspeed_add": 0.12, "regen": 1}},
	"lei_heng_r": {"name": "震天怒吼", "cd": 28, "targeted": true, "radius": 60, "color": Color("ff3322"), "desc": "雷横发出震天虎吼，震伤落点附近的敌人，并使其眩晕 {v} 秒。", "effect": {"kind": "smite", "dmg": 120, "stun": 2}},
	"li_jun_q": {"name": "怒涛冲击", "cd": 6, "targeted": true, "radius": 50, "color": Color("9fd8ff"), "desc": "卷起一道急流冲砸目标，伤{v}、久缓其行并破其护甲。", "effect": {"kind": "smite", "dmg": 50, "slow": 0.55, "slow_dur": 4, "def_down": 3, "def_down_dur": 4}},
	"li_jun_w": {"name": "巨鲨甲", "cd": 0, "targeted": false, "radius": 0, "color": Color("ffd24a"), "passive": true, "desc": "混江龙皮糙肉厚如鲨甲，气血雄厚、伤口自愈。", "effect": {"kind": "passive", "hp_add": 120, "regen": 3}},
	"li_jun_e": {"name": "猛锚横扫", "cd": 4, "targeted": false, "radius": 130, "color": Color("8fd3ff"), "desc": "抡起船锚横扫四周，劈伤{v}并削去敌甲。", "effect": {"kind": "smite", "dmg": 36, "def_down": 3, "def_down_dur": 6}},
	"li_jun_r": {"name": "翻江倒海", "cd": 28, "targeted": false, "radius": 320, "color": Color("6a4fb0"), "desc": "混江龙以身为漩搅动满江波涛：周遭敌军越多、浪头砸得越狠（每多一敌回响加伤），重创 {v} 并久震。", "effect": {"kind": "echo", "dmg": 70, "echo": 14, "stun": 1.8, "slow": 0.5, "slow_dur": 2}},
	"ruan_brother_q": {"name": "踏浪斩", "cd": 6, "targeted": true, "radius": 0, "color": Color("9fd8ff"), "desc": "化作一道水线疾掠而过，沿途劈伤{v}。", "effect": {"kind": "charge", "dmg": 45, "windup": 0.3, "dist": 300, "width": 40}},
	"ruan_brother_w": {"name": "顺水推舟", "cd": 7, "targeted": true, "radius": 30, "color": Color("8fd3ff"), "desc": "顺势一推化作激流撞击目标，伤{v}并震晕。", "effect": {"kind": "smite", "dmg": 55, "stun": 1.4}},
	"ruan_brother_e": {"name": "形随水变", "cd": 9, "targeted": false, "radius": 0, "color": Color("a0e8c0"), "desc": "身形如水般凝聚劲力，短时内平攻大增、攻击吸血。", "effect": {"kind": "self_buff", "atk_add": 14, "lifesteal": 0.4, "dur": 10}},
	"ruan_brother_r": {"name": "化形分身", "cd": 28, "targeted": true, "radius": 0, "color": Color("ffd24a"), "desc": "水中映出另一个自己并肩厮杀，承袭本体之力。", "effect": {"kind": "summon", "summon_kind": "copy", "count": 1, "copy_caster": true, "copy_mult": [0.6, 0.75, 0.9], "dur": 30, "unit": "dragon_summon"}},
	"zhang_heng_q": {"name": "水镜分身", "cd": 21, "targeted": false, "radius": 0, "color": Color("9fd8ff"), "desc": "水面映出两道虚影，真假难辨一同搏杀。", "effect": {"kind": "summon", "summon_kind": "copy", "count": 2, "copy_caster": true, "copy_mult": [0.3, 0.4, 0.5], "dur": 30, "unit": "tiger_summon"}},
	"zhang_heng_w": {"name": "渔网缚敌", "cd": 8, "targeted": true, "radius": 30, "color": Color("a0e8c0"), "desc": "张横撒网，对落点附近的敌军造成 {v} 点伤害并使其眩晕 {v} 秒。", "effect": {"kind": "smite", "dmg": 20, "stun": 2}},
	"zhang_heng_e": {"name": "急流拍岸", "cd": 5, "targeted": false, "radius": 110, "color": Color("8fd3ff"), "desc": "拍起急浪洗刷四周，伤{v}并冲薄敌甲。", "effect": {"kind": "smite", "dmg": 40, "def_down": 4, "def_down_dur": 5}},
	"zhang_heng_r": {"name": "海妖之歌", "cd": 31, "targeted": true, "radius": 0, "color": Color("6a4fb0"), "desc": "唱起摄魂船歌，范围内敌军昏沉入眠、动弹不得。", "effect": {"kind": "chrono", "dur": 5, "radius_ranks": [300, 330, 360]}},
	"ruan_xiaowu_q": {"name": "朴刀截击", "cd": 4, "targeted": false, "radius": 38, "color": Color("82705b"), "desc": "游戏招式：以朴刀截击近身敌军，造成伤害 {v}，使其移速降低50%，持续3秒。", "effect": {"kind": "smite", "dmg": 45, "slow": 0.5, "slow_dur": 3, "fixed_geometry": true}},
	"ruan_xiaowu_w": {"name": "贴身劈砍", "cd": 6, "targeted": false, "radius": 38, "color": Color("82705b"), "desc": "游戏招式：在原地以朴刀短促劈砍近身敌军，造成伤害 {v}。", "effect": {"kind": "smite", "dmg": 30, "fixed_geometry": true}},
	"ruan_xiaowu_e": {"name": "避锋身法", "cd": 0, "targeted": false, "radius": 0, "color": Color("82705b"), "passive": true, "desc": "游戏被动：凭步法避开普攻，闪避率随等级为10% / 20% / 30%。", "effect": {"kind": "passive", "evasion": 0.1}},
	"ruan_xiaowu_r": {"name": "重手刀法", "cd": 0, "targeted": false, "radius": 0, "color": Color("82705b"), "passive": true, "desc": "沉腕压刀，偶尔劈出威力极大的重斩。", "effect": {"kind": "passive", "crit_chance": 0.15, "crit_mult": 2.2}},
	"zhang_shun_q": {"name": "暗影契约", "cd": 5, "targeted": false, "radius": 100, "color": Color("6a4fb0"), "desc": "张顺挥出墨浪凝成的水鞭，对周围敌军造成 {v} 点伤害。", "effect": {"kind": "smite", "dmg": 50}},
	"zhang_shun_w": {"name": "浪里扑食", "cd": 7, "targeted": true, "radius": 0, "color": Color("9fd8ff"), "desc": "张顺踏浪猛冲，对沿途敌军造成 {v} 点伤害并使其移速降低 40%，持续 2 秒。", "effect": {"kind": "charge", "dmg": 40, "windup": 0.2, "dist": 280, "width": 36, "slow": 0.6, "slow_dur": 2}},
	"zhang_shun_e": {"name": "蚀魂", "cd": 0, "targeted": false, "radius": 0, "color": Color("a0e8c0"), "passive": true, "desc": "蚀魂之力提高张顺的攻击力，普攻命中时吸血。", "effect": {"kind": "passive", "atk_add": 3, "lifesteal": 0.4}},
	"zhang_shun_r": {"name": "浪影潜形", "cd": 28, "targeted": false, "radius": 0, "color": Color("8fd3ff"), "desc": "张顺借浪疾行，短时间内提高移速、攻速和攻击力。", "effect": {"kind": "atkspeed", "atkspeed": 1.5, "dur": 8, "speed_mult": 1.3, "self_atk": 1.3}},
	"ruan_xiaoqi_q": {"name": "迎面挺枪", "cd": 5, "targeted": false, "radius": 40, "color": Color("956c43"), "desc": "游戏招式：以笔管枪攒刺近身敌军，造成伤害 {v}。", "effect": {"kind": "smite", "dmg": 48, "fixed_geometry": true}},
	"ruan_xiaoqi_w": {"name": "临阵抢攻", "cd": 8, "targeted": false, "radius": 0, "color": Color("956c43"), "desc": "游戏招式：握枪抢攻，自身攻速提高25%，持续6秒。", "effect": {"kind": "atkspeed", "atkspeed": 1.25, "dur": 6, "fixed_geometry": true}},
	"ruan_xiaoqi_e": {"name": "水军筋骨", "cd": 0, "targeted": false, "radius": 0, "color": Color("956c43"), "passive": true, "desc": "游戏被动：水军练就强健筋骨，生命上限随技能等级提高80 / 160 / 240。", "effect": {"kind": "passive", "hp_add": 80}},
	"ruan_xiaoqi_r": {"name": "截路重刺", "cd": 31, "targeted": false, "radius": 44, "color": Color("956c43"), "desc": "游戏招式：奋力挺枪截住近身敌军，造成伤害 {v}，使其失衡2秒。", "effect": {"kind": "smite", "dmg": 130, "stun": 2, "fixed_geometry": true}},
	"yang_xiong_q": {"name": "吞噬", "cd": 9, "targeted": false, "radius": 0, "color": Color("ffd24a"), "desc": "病关索气吞山河，短时内平攻大涨、攻击重重吸血。", "effect": {"kind": "self_buff", "atk_add": 8, "lifesteal": 0.5, "dur": 12}},
	"yang_xiong_w": {"name": "焦土", "cd": 9, "targeted": false, "radius": 100, "color": Color("ff7a2a"), "desc": "脚下燃起焦土随身炙烤，灼伤近敌并迟滞其行。", "effect": {"kind": "orbit_axes", "dmg": 14, "dur": 10, "tick": 0.5, "slow": 0.8, "slow_dur": 1}},
	"yang_xiong_e": {"name": "炼狱之刃", "cd": 0, "targeted": false, "radius": 0, "color": Color("ff3322"), "passive": true, "desc": "刀锋淬以业火，攻击附带灼伤，偶尔将敌震得目眩。", "effect": {"kind": "passive", "on_hit_dmg": 10, "bash_chance": 0.15, "bash_dur": 0.6}},
	"yang_xiong_r": {"name": "末日审判", "cd": 35, "targeted": true, "radius": 40, "color": Color("6a4fb0"), "desc": "杨雄降下末日判令，重创并沉默落点附近的敌人。业火留在原地，持续灼伤其中的敌军。", "effect": {"kind": "smite", "dmg": 60, "dot_total": 240, "dot_dur": 12, "silence": 12}},
	"shi_xiu_q": {"name": "飞斧旋舞", "cd": 5, "targeted": true, "radius": 0, "color": Color("ff7a2a"), "desc": "拼命三郎掷出旋斧扫向前方扇面，劈伤{v}并放缓众敌。", "effect": {"kind": "sector_nuke", "dmg": 40, "range": 200, "arc": 60, "slow": 0.7, "slow_dur": 1.5}},
	"shi_xiu_w": {"name": "盲目斧风", "cd": 6, "targeted": false, "radius": 120, "color": Color("ffd24a"), "desc": "石秀抡斧卷起乱风，对周围敌军造成 {v} 点伤害并致盲。致盲期间，普攻必定落空。", "effect": {"kind": "smite", "dmg": 36, "blind": 2}},
	"shi_xiu_e": {"name": "狂热", "cd": 0, "targeted": false, "radius": 0, "color": Color("8fd3ff"), "passive": true, "desc": "拼命三郎双斧疾舞，攻速随技能等级提高14% / 28% / 42%。", "effect": {"kind": "passive", "atkspeed_add": 0.14}},
	"shi_xiu_r": {"name": "血战之志", "cd": 28, "targeted": false, "radius": 300, "color": Color("ff3322"), "desc": "石秀一声战吼，自身和周围友军攻速提高60%，石秀自身的攻击也提高30%，持续7秒。", "effect": {"kind": "atkspeed", "atkspeed": 1.6, "dur": 7, "allies": true, "radius": 300, "self_atk": 1.3}},
	"xie_zhen_q": {"name": "两头吞吐", "cd": 7, "targeted": true, "radius": 0, "color": Color("ff7a2a"), "desc": "两头蛇一口冰一口火\n朝前喷出扇形毒焰，{v}伤害并减速", "effect": {"kind": "sector_nuke", "dmg": 38, "range": 200, "arc": 60, "slow": 0.55, "slow_dur": 2.5}},
	"xie_zhen_w": {"name": "寒蛇冰径", "cd": 7, "targeted": true, "radius": 0, "color": Color("9fd8ff"), "desc": "寒蛇化作冰墙，升起时对沿线敌人造成 {v} 点伤害并使其减速，随后暂时阻路。", "effect": {"kind": "ice_wall", "dmg": 30, "range": 150, "len": 160, "dur": 3}},
	"xie_zhen_e": {"name": "毒液灼骨", "cd": 6, "targeted": true, "radius": 70, "color": Color("a0e8c0"), "desc": "泼出毒蛇涎液\n落点官军{v}伤害，黏地续灼并迟缓", "effect": {"kind": "smite", "dmg": 28, "dot_total": 24, "dot_dur": 4, "slow": 0.6, "slow_dur": 3}},
	"xie_zhen_r": {"name": "双头烈焰阵", "cd": 23, "targeted": true, "radius": 60, "color": Color("ff5522"), "desc": "两头蛇朝指向喷出一线长焰焚尽来路\n地火沿直线延烧 8 秒，踏者每秒受灼", "effect": {"kind": "fire_line", "dps": 22, "dur": 8, "len": 340, "patch_r": 60}},
	"xie_bao_q": {"name": "穿地刺突", "cd": 7, "targeted": true, "radius": 60, "color": Color("d0a060"), "desc": "双尾蝎蓄势遁地，向前猛冲，对沿途敌人造成 {v} 点伤害并使其减速。", "effect": {"kind": "charge", "dmg": 36, "windup": 0.4, "dist": 160, "width": 60, "slow": 0.5, "slow_dur": 2}},
	"xie_bao_w": {"name": "风沙蔽天", "cd": 8, "targeted": false, "radius": 110, "color": Color("c8a850"), "desc": "双尾蝎卷起随身移动的沙暴，每半秒对近敌造成 {v} 点伤害并使其减速。", "effect": {"kind": "orbit_axes", "dmg": 14, "slow": 0.55, "slow_dur": 1.5, "dur": 5, "tick": 0.5}},
	"xie_bao_e": {"name": "蝎尾余毒", "cd": 0, "targeted": false, "radius": 0, "color": Color("6a4fb0"), "passive": true, "desc": "被动·尾针淬毒\n每次劈砍附带蚀骨毒伤并拖慢敌身", "effect": {"kind": "passive", "on_hit_dmg": 10, "on_hit_slow": 0.7, "on_hit_slow_dur": 1.5}},
	"xie_bao_r": {"name": "穿地突刺", "cd": 21, "targeted": true, "radius": 0, "color": Color("e0a040"), "desc": "双尾蝎催动地龙，石脊沿直线破土而出，对沿途敌人造成 {v} 点伤害并将其震晕。", "effect": {"kind": "line_nuke", "dmg": 40, "len": 300, "width": 56, "stun": 1.4}},
	"yan_qing_q": {"name": "烟障迷踪", "cd": 7, "targeted": true, "radius": 90, "color": Color("8a8a9a"), "desc": "撒出迷烟，对范围内的敌人造成 {v} 点伤害，使其减速、沉默并致盲。致盲时普攻必定落空。", "effect": {"kind": "smite", "dmg": 18, "silence": 2.5, "blind": 2.5, "slow": 0.6, "slow_dur": 2.5}},
	"yan_qing_w": {"name": "燕青闪步", "cd": 4, "targeted": true, "radius": 40, "color": Color("9fd8ff"), "desc": "浪子向指定地点闪身，对落点周围的敌人造成 {v} 点伤害。", "effect": {"kind": "blink", "dist": 170, "dmg": 40, "radius": 40}},
	"yan_qing_e": {"name": "背剑暗算", "cd": 0, "targeted": false, "radius": 0, "color": Color("6a4fb0"), "passive": true, "desc": "身法飘忽，出剑刁钻。提高闪避率、普攻暴击率和暴击伤害。", "effect": {"kind": "passive", "crit_chance": 0.1, "crit_mult": 1.8, "evasion": 0.1}},
	"yan_qing_r": {"name": "隐入烟尘", "cd": 21, "targeted": false, "radius": 0, "color": Color("6a4fb0"), "desc": "隐入烟尘，最多 {v} 秒，期间敌人无法锁定。普攻或施法会现形，以普攻破隐可造成额外伤害。", "effect": {"kind": "invis", "dur": 8, "strike_bonus": 80}},
	"zhu_wu_q": {"name": "破法点穴", "cd": 0, "targeted": false, "radius": 0, "color": Color("a0e8c0"), "passive": true, "desc": "朱武出指如刀，普攻命中时造成额外伤害并吸取生命。", "effect": {"kind": "passive", "on_hit_dmg": 12, "lifesteal": 0.4}},
	"zhu_wu_w": {"name": "踏罡步斗", "cd": 5, "targeted": true, "radius": 32, "color": Color("9fd8ff"), "desc": "依阵图踏罡换位\n一步遁出落于指定阵眼", "effect": {"kind": "blink", "dist": 200, "dmg": 30.0}},
	"zhu_wu_e": {"name": "八阵护身", "cd": 8, "targeted": false, "radius": 0, "color": Color("ffd24a"), "desc": "布奇门遁甲护身\n结一道挡灾护罡，吸{v}伤害", "effect": {"kind": "shield", "shield": 180, "dur": 6}},
	"zhu_wu_r": {"name": "夺魂神机", "cd": 22, "targeted": true, "radius": 80, "color": Color("6a4fb0"), "desc": "朱武算准敌军命门，降下惊雷，对落点附近的敌人造成 {v} 点伤害并将其震晕。", "effect": {"kind": "smite", "dmg": 120, "stun": 1.6}},
	"huang_xin_q": {"name": "镇山慑魄", "cd": 7, "targeted": true, "radius": 80, "color": Color("6a4fb0"), "desc": "镇三山一声厉喝，对落点周围敌军造成{v}点伤害，削弱护甲并减速。", "effect": {"kind": "smite", "dmg": 22, "def_down": 6, "def_down_dur": 6, "slow": 0.6, "slow_dur": 3}},
	"huang_xin_w": {"name": "吸髓夺神", "cd": 6, "targeted": true, "radius": 55, "color": Color("8a3a6a"), "desc": "锁喉夺魄，对落点周围敌军造成{v}点伤害，随后短时间内普攻附带吸血。", "effect": {"kind": "smite", "dmg": 48, "self_lifesteal": 1, "self_lifesteal_dur": 4}},
	"huang_xin_e": {"name": "黑甜噩梦", "cd": 8, "targeted": true, "target": "unit", "radius": 0, "color": Color("4a3a6a"), "desc": "掷一道梦魇黑焰缠上一将（单体指向）：{v} 伤并昏睡 2.2 秒僵立无措——点谁谁睡。", "effect": {"kind": "bolt", "dmg": 20, "stun": 2.2, "proj_speed": 440, "bolt_art": "dark"}},
	"huang_xin_r": {"name": "锁魂噩缚", "cd": 25, "targeted": true, "radius": 60, "color": Color("3a2a5a"), "desc": "十指扣魂，对落点周围敌军造成{v}点伤害，并使其眩晕、沉默。", "effect": {"kind": "smite", "dmg": 90, "stun": 2.6, "silence": 2.6}},
	"sun_li_q": {"name": "病尉迟掷鞭", "cd": 7, "targeted": true, "target": "unit", "radius": 0, "color": Color("d08050"), "desc": "钢鞭裹混沌之力掷向一将（单体指向）\n{v} 伤害·缠身眩晕 1.8 秒", "effect": {"kind": "bolt", "dmg": 40, "stun": 1.8, "proj_speed": 480}},
	"sun_li_w": {"name": "裂地突阵", "cd": 6, "targeted": true, "radius": 45, "color": Color("8a5fb0"), "desc": "瞬步突阵，钢鞭裂地，对落点周围敌军造成{v}点伤害并减速。", "effect": {"kind": "blink", "dist": 160, "dmg": 32, "slow": 0.55, "slow_dur": 2.5}},
	"sun_li_e": {"name": "混世悍力", "cd": 0, "targeted": false, "radius": 0, "color": Color("d0a060"), "passive": true, "desc": "被动·尉迟蛮力\n钢鞭乱劈时有重击暴伤，并吮血回身", "effect": {"kind": "passive", "crit_chance": 0.12, "crit_mult": 1.7, "lifesteal": 0.5}},
	"sun_li_r": {"name": "登州马军幻阵", "cd": 26, "targeted": false, "radius": 0, "color": Color("9a6fd0"), "desc": "幻分数骑同形而战\n召出三道分身助阵{v}秒，齐冲乱敌", "effect": {"kind": "summon", "unit": "tiger_summon", "count": 3, "summon_kind": "rider", "copy_caster": true, "copy_mult": [0.5, 0.55, 0.6], "dur": 22}},
	"xuan_zan_q": {"name": "顿马踏阵", "cd": 7, "targeted": false, "radius": 110, "color": Color("d0a060"), "desc": "勒马顿蹄，对身边敌人造成 {v} 点伤害并眩晕 {v} 秒。", "effect": {"kind": "smite", "dmg": 26, "stun": 1.6}},
	"xuan_zan_w": {"name": "郡马冲撞", "cd": 7, "targeted": true, "radius": 60, "color": Color("ff5522"), "desc": "纵马直冲敌阵，对沿途敌人各造成 {v} 点撞击伤害并使其减速。", "effect": {"kind": "charge", "dmg": 45, "windup": 0.4, "dist": 260, "width": 64, "slow": 0.5, "slow_dur": 2}},
	"xuan_zan_e": {"name": "铁骑反击", "cd": 0, "targeted": false, "radius": 0, "color": Color("c0a060"), "passive": true, "desc": "郡马筋骨强健，最大生命值提高。普攻命中时额外造成 {v} 点伤害。", "effect": {"kind": "passive", "hp_add": 120, "on_hit_dmg": 10}},
	"xuan_zan_r": {"name": "千骑奔腾", "cd": 23, "targeted": false, "radius": 220, "color": Color("ffd24a"), "desc": "号令全军纵马狂奔\n周围梁山兵移速暴涨{v}秒，踏平来路", "effect": {"kind": "haste", "speed_mult": 1.7, "dur": 6}},
	"hao_siwen_q": {"name": "霜爆破阵", "cd": 7, "targeted": true, "radius": 100, "color": Color("9fd8ff"), "desc": "井木犴呼出寒星\n落点炸开{v}冰伤，霜气漫地大减官军步速", "effect": {"kind": "smite", "dmg": 32, "slow": 0.5, "slow_dur": 3}},
	"hao_siwen_w": {"name": "寒冰锁体", "cd": 7, "targeted": true, "target": "unit", "radius": 0, "color": Color("9fd8ff"), "desc": "掷出玄冰珠冻缚一将（单体指向）：{v} 伤、冰枷缠足 1.8 秒动弹不得（仍可反击）、余寒续冻刺骨。", "effect": {"kind": "bolt", "dmg": 24, "dot_total": 30, "dot_dur": 3, "root": 1.8, "proj_speed": 430, "bolt_art": "ice"}},
	"hao_siwen_e": {"name": "玄机护气", "cd": 0, "targeted": false, "radius": 0, "color": Color("a0e8c0"), "passive": true, "desc": "被动·星宿护体\n气血绵长自愈不息，筋骨愈发坚厚", "effect": {"kind": "passive", "regen": 4, "hp_add": 100}},
	"hao_siwen_r": {"name": "极寒冰封原", "cd": 28, "targeted": false, "radius": 150, "color": Color("9fd8ff"), "desc": "寒冰绕身连环炸裂，每次对周围敌军造成{v}点伤害并大幅减速。", "effect": {"kind": "orbit_axes", "dmg": 18, "slow": 0.45, "slow_dur": 1.5, "dur": 5, "tick": 0.5}},
	"han_tao_q": {"name": "百胜枪贯阵", "cd": 5, "targeted": true, "radius": 0, "color": Color("3a3a4a"), "desc": "百胜将一枪荡出\n前方直线官军尽数{v}贯穿、势不可挡", "effect": {"kind": "line_nuke", "dmg": 40, "len": 180, "width": 60, "slow": 0.5, "slow_dur": 1.5}},
	"han_tao_w": {"name": "聚魂蓄锐", "cd": 0, "targeted": false, "radius": 0, "color": Color("6a4fb0"), "passive": true, "desc": "煞气凝于枪尖，提升自身攻击力，普攻命中时对目标追加伤害。", "effect": {"kind": "passive", "atk_add": 4, "on_hit_dmg": 8}},
	"han_tao_e": {"name": "煞气慑敌", "cd": 7, "targeted": true, "radius": 100, "color": Color("4a3a5a"), "desc": "周身煞气压顶\n落点官军{v}伤害·甲胄崩裂胆气尽丧", "effect": {"kind": "smite", "dmg": 22, "def_down": 7, "def_down_dur": 6}},
	"han_tao_r": {"name": "群魂索命阵", "cd": 23, "targeted": false, "radius": 170, "color": Color("3a2a4a"), "desc": "群魂扑向四方，对周围敌人造成 {v} 点伤害，使其短暂眩晕并减速。", "effect": {"kind": "smite", "dmg": 32, "slow": 0.5, "slow_dur": 2.5, "stun": 0.8}},
	"peng_qi_q": {"name": "钩镰拖钩", "cd": 7, "targeted": true, "radius": 24, "color": Color("9a6a3a"), "desc": "甩出钩镰枪贯线而出，链条铮铮——钩中第一个敌人便 {v} 伤拖回身前，短暂踉跄任你处置。", "effect": {"kind": "hook", "dmg": 50, "len": 320, "width": 26, "stun": 0.8, "proj_speed": 540}},
	"peng_qi_w": {"name": "缠斗腐毒", "cd": 5, "targeted": false, "radius": 90, "color": Color("6a8f3a"), "desc": "周身瘴毒翻滚，近身者每跳受{v}腐伤并被拖滞。", "effect": {"kind": "orbit_axes", "dmg": 18, "slow": 0.7, "slow_dur": 0.4, "dur": 4, "tick": 0.5}},
	"peng_qi_e": {"name": "厚甲横肉", "cd": 0, "targeted": false, "radius": 100.0, "color": Color("888888"), "passive": true, "desc": "身强体健，每级增加 {v} 点生命上限，并持续回复生命。", "effect": {"kind": "passive", "hp_add": 120, "regen": 1.5}},
	"peng_qi_r": {"name": "分筋断尸", "cd": 21, "targeted": true, "radius": 30, "color": Color("ff3322"), "desc": "钩镰交剪，对落点周围敌人造成 {v} 点伤害并使其眩晕 2 秒。自身普攻获得 3 秒吸血效果。", "effect": {"kind": "smite", "dmg": 90, "stun": 2, "self_lifesteal": 0.8, "self_lifesteal_dur": 3}},
	"shan_tinggui_q": {"name": "圣水雷环", "cd": 5, "targeted": true, "radius": 240, "color": Color("8fd3ff"), "desc": "激水化雷扩成一环，环过处{v}伤并裹足难行。", "effect": {"kind": "smite", "dmg": 36, "slow": 0.6, "slow_dur": 1.5}},
	"shan_tinggui_w": {"name": "圣水连雷", "cd": 8, "targeted": true, "radius": 0, "color": Color("8fd3ff"), "desc": "圣水将军引水为引、纵雷而出：雷光在敌群间逐个弹跳，每跳递减，初击 {v}。", "effect": {"kind": "chain_nuke", "dmg": 34, "jumps": 5, "jump": 180, "falloff": 0.85}},
	"shan_tinggui_e": {"name": "涌动疾雷", "cd": 0, "targeted": false, "radius": 100.0, "color": Color("8fd3ff"), "passive": true, "desc": "雷气贯体，每级被动增攻速并略提移速。", "effect": {"kind": "passive", "atkspeed_add": 0.12, "speed_mult": 1.06}},
	"shan_tinggui_r": {"name": "风暴之眼", "cd": 28, "targeted": false, "radius": 120, "color": Color("8fd3ff"), "desc": "雷暴随身游走，每次落雷对周围敌军造成 {v} 点伤害并使其减速。", "effect": {"kind": "orbit_axes", "dmg": 30, "slow": 0.7, "slow_dur": 0.5, "dur": 6, "tick": 0.8}},
	"wei_dingguo_q": {"name": "黏油神火", "cd": 4, "targeted": true, "radius": 110, "color": Color("ff7a2a"), "desc": "向指定地点泼油，对命中的敌人造成 {v} 点伤害并使其减速。地面油火持续灼伤其中的敌人。", "effect": {"kind": "smite", "dmg": 30, "dot_total": 40, "dot_dur": 4, "slow": 0.7, "slow_dur": 1.5}},
	"wei_dingguo_w": {"name": "烈焰爆裂", "cd": 8, "targeted": true, "radius": 120, "color": Color("ff7a2a"), "desc": "火球在落点炸开，对周围敌人造成 {v} 点伤害，将其震退并减速。", "effect": {"kind": "knockback", "dmg": 40, "push": 120, "radius": 120, "slow": 0.6, "slow_dur": 1.5}},
	"wei_dingguo_e": {"name": "火萤流", "cd": 11, "targeted": false, "radius": 100.0, "color": Color("ff7a2a"), "desc": "火萤绕身，定时在脚下点燃地火。移动可铺成火径，身处火中的敌人持续受伤。", "effect": {"kind": "fire_trail", "dps_ranks": [14, 18, 22], "dur_ranks": [5, 6, 7], "drop": 0.3, "patch_dur": 2.0, "patch_r": 50}},
	"wei_dingguo_r": {"name": "火索擒拿", "cd": 21, "targeted": true, "radius": 24, "color": Color("ff3322"), "desc": "甩出火索，将沿途敌人拉向自己，造成 {v} 点伤害并眩晕 {v} 秒。", "effect": {"kind": "pull", "dmg": 60, "len": 260, "width": 24, "pull_dist": 200, "stun": 2.5}},
	"xiao_rang_q": {"name": "圣手挥毫", "cd": 6, "targeted": true, "radius": 60, "color": Color("ffd24a"), "desc": "凝神蓄笔一挥而下，正气化光成线贯敌，沿途{v}伤。", "effect": {"kind": "line_nuke", "dmg": 55, "len": 300, "width": 60}},
	"xiao_rang_w": {"name": "灵泉回真", "cd": 8, "targeted": false, "radius": 200, "color": Color("a0e8c0"), "desc": "书符引灵泉普润，范围友军回{v}血并短时增攻。", "effect": {"kind": "rally", "heal": 90, "atk_mult": 1.2, "dur": 6}},
	"xiao_rang_e": {"name": "致盲圣光", "cd": 8, "targeted": true, "radius": 150, "color": Color("ffd24a"), "desc": "萧让挥笔迸出圣光，对范围内的敌军造成 {v} 点伤害，将其向四周击退并减速。", "effect": {"kind": "knockback", "dmg": 30, "push": 140, "radius": 150, "slow": 0.6, "slow_dur": 1.5}},
	"xiao_rang_r": {"name": "化灵神笔", "cd": 28, "targeted": false, "radius": 240, "color": Color("ffd24a"), "desc": "笔走龙蛇灵化全军，范围友军大幅增攻速与移速。", "effect": {"kind": "atkspeed", "atkspeed": 1.5, "allies": true, "radius": 240, "speed_mult": 1.2, "dur": 8}},
	"pei_xuan_q": {"name": "禁言判咒", "cd": 8, "targeted": true, "radius": 30, "color": Color("6a4fb0"), "desc": "落下判词封口，{v}伤并久久禁声，持续侵蚀心神。", "effect": {"kind": "smite", "dmg": 30, "silence": 3, "dot_total": 50, "dot_dur": 5}},
	"pei_xuan_w": {"name": "智慧之刃", "cd": 0, "targeted": false, "radius": 100.0, "color": Color("8fd3ff"), "passive": true, "desc": "铁面孔目以律为刃，提升自身攻击力，普攻命中时额外造成 {v} 点伤害。", "effect": {"kind": "passive", "on_hit_dmg": 12, "atk_add": 3}},
	"pei_xuan_e": {"name": "一言定谳", "cd": 9, "targeted": true, "target": "unit", "radius": 0, "color": Color("6a4fb0"), "desc": "铁面孔目当庭点名定谳（单体指向）：判词化墨直贯其口，{v} 伤并禁声 4 秒不得施法。", "effect": {"kind": "bolt", "dmg": 40, "silence": 4, "proj_speed": 520, "bolt_art": "dark"}},
	"pei_xuan_r": {"name": "满堂封口", "cd": 31, "targeted": false, "radius": 0, "color": Color("6a4fb0"), "desc": "铁面孔目当堂拍案封禁——【全图】敌将 {v} 伤并长久哑然不能施法，任他天涯海角一体禁声。", "effect": {"kind": "global_nuke", "dmg": 40, "heroes_only": true, "silence": 5}},
	"ou_peng_q": {"name": "金翅噬甲", "cd": 7, "targeted": true, "radius": 120, "color": Color("a0e8c0"), "desc": "金羽破甲，对落点周围的敌人造成 {v} 点伤害并降低防御。留在羽阵中的敌人持续受伤。", "effect": {"kind": "smite", "dmg": 30, "def_down": 3, "def_down_dur": 6, "dot_total": 30, "dot_dur": 6}},
	"ou_peng_w": {"name": "金翅掠袭", "cd": 6, "targeted": true, "radius": 60, "color": Color("9fd8ff"), "desc": "摩云金翅俯身掠地疾冲一线，沿途之敌 {v} 撞伤、翼风扫得踉跄难行。", "effect": {"kind": "charge", "dmg": 40, "windup": 0.3, "dist": 300, "width": 60, "slow": 0.4, "slow_dur": 1.5}},
	"ou_peng_e": {"name": "双星连击", "cd": 0, "targeted": false, "radius": 100.0, "color": Color("9fd8ff"), "passive": true, "desc": "金翅疾振，攻速提高。普攻命中时对主目标额外造成 {v} 点伤害。", "effect": {"kind": "passive", "atkspeed_add": 0.12, "on_hit_dmg": 8}},
	"ou_peng_r": {"name": "时光回溯", "cd": 28, "targeted": false, "radius": 100.0, "color": Color("9fd8ff"), "desc": "逆抚光阴护住己身，化出{v}护盾抵御一切伤害数息。", "effect": {"kind": "shield", "shield": 220, "dur": 5}},
	"deng_fei_q": {"name": "连珠链弹", "cd": 8, "targeted": false, "radius": 90, "color": Color("ff7a2a"), "desc": "周身迸射铁弹幕，近敌每跳遭{v}伤并被滞步。", "effect": {"kind": "orbit_axes", "dmg": 16, "slow": 0.8, "slow_dur": 0.3, "dur": 5, "tick": 0.4}},
	"deng_fei_w": {"name": "齿轮囚笼", "cd": 8, "targeted": true, "radius": 100, "color": Color("888888"), "desc": "铁齿轮在落点迸开，周围敌军受到{v}点伤害，被击退并短暂眩晕。", "effect": {"kind": "knockback", "dmg": 20, "push": 100, "radius": 100, "stun": 0.5}},
	"deng_fei_e": {"name": "火眼信炮", "cd": 11, "targeted": false, "radius": 100.0, "color": Color("ff7a2a"), "desc": "火眼狻猊纵观全场，一炮轰落全图敌军各受{v}伤。", "effect": {"kind": "global_nuke", "dmg": 40, "heroes_only": false}},
	"deng_fei_r": {"name": "钩索擒将", "cd": 21, "targeted": true, "radius": 24, "color": Color("ff7a2a"), "desc": "甩出长钩拖近沿线敌军，使其各受{v}点伤害并陷入眩晕。", "effect": {"kind": "pull", "dmg": 60, "len": 340, "width": 24, "pull_dist": 340, "stun": 1.5}},
	"yan_shun_q": {"name": "唤啸双虎", "cd": 8, "targeted": false, "radius": 100.0, "color": Color("a0e8c0"), "desc": "锦毛虎长啸召出两头猛兽随阵厮杀，伴战许久。", "effect": {"kind": "summon", "unit": "tiger_summon", "count": 2, "summon_kind": "tiger", "hp": [260, 320, 380], "atk": [22, 26, 30], "dur": 40}},
	"yan_shun_w": {"name": "虎啸号令", "cd": 9, "targeted": false, "radius": 220, "color": Color("ffd24a"), "desc": "一声虎吼壮全军胆气，范围友军增攻并回{v}血。", "effect": {"kind": "rally", "heal": 40, "atk_mult": 1.3, "dur": 8}},
	"yan_shun_e": {"name": "野性嗜血", "cd": 0, "targeted": false, "radius": 100.0, "color": Color("ff3322"), "passive": true, "desc": "兽血贲张，普攻获得固定 40% 吸血。每级提高攻击力和暴击率。", "effect": {"kind": "passive", "atk_add": 3, "lifesteal": 0.4, "crit_chance": 0.06}},
	"yan_shun_r": {"name": "化身猛虎", "cd": 28, "targeted": false, "radius": 100.0, "color": Color("ff7a2a"), "desc": "锦毛虎现兽形真身 14 秒：平攻大涨、出手如风、身法迅疾，扑咬撕裂势不可挡（变身·到期还原）。", "effect": {"kind": "transform", "dur": 14, "form": {"atk_mult": 1.5, "atk_cd_mult": 0.6, "speed_mult": 1.35, "radius": 15.0, "tint": Color(1.35, 0.85, 0.6)}}},
	"yang_lin_q": {"name": "飞镖手里剑", "cd": 6, "targeted": true, "radius": 30, "color": Color("8fd3ff"), "desc": "暗掷飞镖锁喉，{v}伤并令敌将一瞬眩晕。", "effect": {"kind": "smite", "dmg": 45, "stun": 0.6}},
	"yang_lin_w": {"name": "暗袭杀机", "cd": 0, "targeted": false, "radius": 100.0, "color": Color("444466"), "passive": true, "desc": "豹子身手，被动附暴击且时而一击重创使其踉跄。", "effect": {"kind": "passive", "crit_chance": 0.1, "crit_mult": 1.8, "bash_chance": 0.12, "bash_dur": 0.5}},
	"yang_lin_e": {"name": "影行潜踪", "cd": 8, "targeted": true, "radius": 100.0, "color": Color("444466"), "desc": "锦豹子闪身突袭，对落点周围敌军造成{v}点伤害。", "effect": {"kind": "blink", "dist": 300, "dmg": 30}},
	"yang_lin_r": {"name": "追踪标记", "cd": 21, "targeted": false, "radius": 240, "color": Color("ffd24a"), "desc": "锦豹子扬旗催阵，提高自身和周围友军的移动速度。", "effect": {"kind": "haste", "speed_mult": 1.25, "dur": 12}},
	"ling_zhen_q": {"name": "轰天连炮", "cd": 9, "targeted": true, "radius": 110, "color": Color("ff7a2a"), "desc": "凌振架炮引导，连番轰击落点战场：每半秒落弹一轮，每轮 {v} 伤并减速逃敌——引导中不能动，被眩晕/沉默即止。", "effect": {"kind": "channel", "dur": 3.0, "tick": 0.5, "dmg": 22, "slow": 0.5, "slow_dur": 1.2}},
	"ling_zhen_w": {"name": "机关定身", "cd": 7, "targeted": true, "radius": 80, "color": Color("8fd3ff"), "desc": "机括猛然合拢，对范围内的敌人造成 {v} 点伤害并眩晕 {v} 秒。", "effect": {"kind": "smite", "dmg": 20, "stun": 1.6}},
	"ling_zhen_e": {"name": "引爆轰身", "cd": 9, "targeted": true, "radius": 70, "color": Color("ff3322"), "desc": "引爆落点的火药，对周围敌人造成 {v} 点伤害，并使其沉默 3 秒。", "effect": {"kind": "smite", "dmg": 70, "silence": 3}},
	"ling_zhen_r": {"name": "架设神炮", "cd": 28, "targeted": true, "radius": 40, "color": Color("ff7a2a"), "desc": "轰天雷在落点架起一门神炮：自行锁定最近官军连珠轰击 {v}——阵地战的看家火力。", "effect": {"kind": "ward", "ward_mode": "attack", "ward_style": "death", "ward_radius": 280, "pulse": 0.5, "dmg_ranks": [24, 32, 42], "ward_dur": 10}},
	"jiang_jing_q": {"name": "神算珠", "cd": 0, "targeted": false, "radius": 0, "color": Color("6a4fb0"), "passive": true, "desc": "神算子运筹于算珠，每击附带玄奥真气，额外法伤 {v}。", "effect": {"kind": "passive", "on_hit_dmg": 12}},
	"jiang_jing_w": {"name": "心算崩击", "cd": 6, "targeted": true, "radius": 100, "color": Color("6a4fb0"), "desc": "推演敌阵破绽，一算定崩，范围法伤 {v}。", "effect": {"kind": "smite", "dmg": 50}},
	"jiang_jing_e": {"name": "星界囚牢", "cd": 8, "targeted": true, "radius": 40, "color": Color("9fd8ff"), "desc": "蒋敬布下星牢，立即对范围内的敌军造成 {v} 点伤害，并使其眩晕 2 秒。", "effect": {"kind": "smite", "dmg": 40, "stun": 2}},
	"jiang_jing_r": {"name": "神算月蚀", "cd": 28, "targeted": false, "radius": 0, "color": Color("6a4fb0"), "desc": "蒋敬掐指通天，月蚀降临，全场敌将同遭天算，法伤 {v}。", "effect": {"kind": "global_nuke", "dmg": 50, "heroes_only": true}},
	"lu_fang_q": {"name": "群势压顶", "cd": 6, "targeted": true, "radius": 110, "color": Color("ffd24a"), "desc": "小温侯横扫方天画戟，落点周围敌军各受{v}点伤害并减速。", "effect": {"kind": "smite", "dmg": 45, "slow": 0.6, "slow_dur": 2}},
	"lu_fang_w": {"name": "趁势猛攻", "cd": 8, "targeted": false, "radius": 130, "color": Color("a0e8c0"), "desc": "鼓舞袍泽乘胜追击，范围友军回血 {v} 并增攻 5 秒。", "effect": {"kind": "rally", "heal": 60, "atk_mult": 1.3, "dur": 5}},
	"lu_fang_e": {"name": "临阵骁勇", "cd": 0, "targeted": false, "radius": 0, "color": Color("ff3322"), "passive": true, "desc": "小温侯挥戟迎战，普攻自带40%吸血。", "effect": {"kind": "passive", "lifesteal": 0.4}},
	"lu_fang_r": {"name": "单挑", "cd": 21, "targeted": false, "radius": 0, "color": Color("ff3322"), "desc": "吕方纵马挺戟冲阵，对沿途敌军各造成{v}点伤害并减速。", "effect": {"kind": "charge", "dmg": 100, "windup": 0.3, "dist": 130, "width": 36, "slow": 0.5, "slow_dur": 2}},
	"guo_sheng_q": {"name": "画戟投枪", "cd": 6, "targeted": true, "radius": 0, "color": Color("ffd24a"), "desc": "赛仁贵掷戟如电，贯穿一线之敌，伤 {v} 钉敌减速。", "effect": {"kind": "line_nuke", "dmg": 55, "len": 220, "width": 34, "slow": 0.5, "slow_dur": 1.5}},
	"guo_sheng_w": {"name": "神戟回击", "cd": 5, "targeted": false, "radius": 0, "color": Color("ff7a2a"), "desc": "戟锋前扫一记神威回击，扇面斩伤 {v} 并迟滞来敌。", "effect": {"kind": "sector_nuke", "dmg": 45, "range": 120, "arc": 120, "slow": 0.5, "slow_dur": 1.5}},
	"guo_sheng_e": {"name": "铁壁", "cd": 0, "targeted": false, "radius": 0, "color": Color("a0e8c0"), "passive": true, "desc": "执戟稳守，每级使闪避普攻的几率提高10个百分点。", "effect": {"kind": "passive", "evasion": 0.1}},
	"guo_sheng_r": {"name": "血斗之环", "cd": 28, "targeted": true, "radius": 160, "color": Color("ff3322"), "desc": "白戟列成血环，对环内敌军造成{v}点伤害，将他们向外震退并击晕。", "effect": {"kind": "knockback", "dmg": 50, "push": 90, "radius": 160, "stun": 1.5}},
	"an_daoquan_q": {"name": "毒手点穴", "cd": 7, "targeted": true, "radius": 0, "color": Color("a0e8c0"), "desc": "神医反用医术点敌经脉，一线封穴，伤 {v} 并重缓其行。", "effect": {"kind": "line_nuke", "dmg": 40, "len": 200, "width": 30, "slow": 0.5, "slow_dur": 2.5}},
	"an_daoquan_w": {"name": "救命浅坟", "cd": 9, "targeted": false, "radius": 120, "color": Color("ffd24a"), "desc": "施回春续命之术，为范围友军罩上 {v} 护体真气并解去缠身控制减益（神医解控），垂死可救。", "effect": {"kind": "shield", "shield": 180, "dur": 5, "allies": true, "radius": 120, "dispel": "debuffs"}},
	"an_daoquan_e": {"name": "影波", "cd": 5, "targeted": false, "radius": 0, "color": Color("9fd8ff"), "desc": "神医先为自己疗伤，药波随即在附近将士间弹跳，对敌军造成 {v} 点伤害，为友军恢复气血。", "effect": {"kind": "heal_wave", "dmg": 40, "heal": 40, "jumps": 6, "jump": 150}},
	"an_daoquan_r": {"name": "编织", "cd": 28, "targeted": true, "radius": 220, "color": Color("6a4fb0"), "desc": "安道全暗运歧黄之毒交织战场，大范围持续削敌护甲。", "effect": {"kind": "smite", "dmg": 10, "def_down": 3, "def_down_dur": 12}},
	"huangfu_duan_q": {"name": "苦修", "cd": 7, "targeted": true, "radius": 50, "color": Color("6a4fb0"), "desc": "紫髯伯以驯兽鞭笞缚敌，伤 {v}、迟其步并破其甲 4 秒。", "effect": {"kind": "smite", "dmg": 30, "slow": 0.5, "slow_dur": 4, "def_down": 2, "def_down_dur": 4}},
	"huangfu_duan_w": {"name": "神驹召唤", "cd": 16, "targeted": false, "radius": 0, "color": Color("a0e8c0"), "desc": "皇甫端善相马驯兽，唤来山林猛兽两头助阵厮杀。", "effect": {"kind": "summon", "unit": "tiger_summon", "count": 2, "summon_kind": "tiger", "hp": [300, 360, 420], "atk": [22, 26, 30], "dur": 35}},
	"huangfu_duan_e": {"name": "天恩", "cd": 0, "targeted": false, "radius": 0, "color": Color("a0e8c0"), "passive": true, "desc": "通晓兽性亦解人病，自身气血绵绵自复，每秒回血 {v}。", "effect": {"kind": "passive", "regen": 4}},
	"huangfu_duan_r": {"name": "神手回春", "cd": 28, "targeted": false, "radius": 300, "color": Color("ffd24a"), "desc": "皇甫端施展回春妙手，为周围友军各恢复 {v} 点气血，并短时提高其攻击力。", "effect": {"kind": "rally", "heal": 160, "atk_mult": 1.2, "dur": 4}},
	"wang_ying_q": {"name": "烈焰冲击", "cd": 6, "targeted": true, "radius": 60, "color": Color("ff7a2a"), "desc": "矮脚虎一掌拍出烈焰，轰伤 {v} 并震晕敌将 1.6 秒。", "effect": {"kind": "smite", "dmg": 50, "stun": 1.6}},
	"wang_ying_w": {"name": "燎原之火", "cd": 7, "targeted": true, "radius": 90, "color": Color("ff3322"), "desc": "矮脚虎把火油泼上落点，地面烈焰久燃不熄——5 秒累计灼伤 {v}，站在火里的官军插翅难逃。", "effect": {"kind": "fire_dot", "dmg": 90, "dur": 5}},
	"wang_ying_e": {"name": "嗜血术", "cd": 9, "targeted": false, "radius": 130, "color": Color("ff3322"), "desc": "为范围友军灌注狂血，出手如风、奔走如电，攻速移速大涨。", "effect": {"kind": "atkspeed", "atkspeed": 1.5, "dur": 12, "allies": true, "radius": 130, "speed_mult": 1.2}},
	"wang_ying_r": {"name": "多重施法", "cd": 0, "targeted": false, "radius": 0, "color": Color("ffd24a"), "passive": true, "desc": "矮脚虎出手狠辣，普攻更易暴击，暴击时吸取少量气血。", "effect": {"kind": "passive", "crit_chance": 0.12, "crit_mult": 1.5}},
	"hu_sanniang_q": {"name": "飞索打将", "cd": 6, "targeted": true, "radius": 50, "color": Color("8fd3ff"), "desc": "红锦套索罩住落点周围的敌人，造成 {v} 点伤害并使其眩晕 1.6 秒。", "effect": {"kind": "smite", "dmg": 50, "stun": 1.6}},
	"hu_sanniang_w": {"name": "红锦套索", "cd": 8, "targeted": true, "target": "unit", "radius": 0, "color": Color("ff5a7a"), "desc": "掷出红锦套索直取一将（单体指向）：索到便 {v} 伤、缚身眩晕 1.4 秒、卸其护甲 8 秒。", "effect": {"kind": "bolt", "dmg": 30, "stun": 1.4, "def_down": 3, "def_down_dur": 8, "proj_speed": 460, "bolt_art": "lasso"}},
	"hu_sanniang_e": {"name": "复仇光环", "cd": 0, "targeted": false, "radius": 0, "color": Color("ff3322"), "passive": true, "desc": "一丈青双刀蓄势，自身攻击力提高 {v} 点。", "effect": {"kind": "passive", "atk_add": 4}},
	"hu_sanniang_r": {"name": "乾坤挪移", "cd": 21, "targeted": true, "target": "unit", "unit_team": "any", "radius": 0, "color": Color("9fd8ff"), "desc": "扈三娘索法通神，与目标瞬间互换位置（敌我皆可点）——可把敌将换进阵中围杀 {v}，也可把残血袍泽换出险地。", "effect": {"kind": "swap", "dmg": 50, "stun": 0.9, "cast_range": 480}},
	"bao_xu_q": {"name": "静电残影", "cd": 4, "targeted": false, "radius": 90, "color": Color("8fd3ff"), "desc": "鲍旭挥剑，带电残影当即炸开，对周围敌军造成 {v} 点伤害。", "effect": {"kind": "smite", "dmg": 45}},
	"bao_xu_w": {"name": "电磁旋涡", "cd": 9, "targeted": true, "radius": 0, "color": Color("8fd3ff"), "desc": "鲍旭以雷力将前方一线敌军拉向自己，造成 {v} 点伤害并眩晕 1.5 秒。", "effect": {"kind": "pull", "dmg": 20, "len": 200, "width": 40, "pull_dist": 150, "stun": 1.5}},
	"bao_xu_e": {"name": "超负荷", "cd": 0, "targeted": false, "radius": 0, "color": Color("8fd3ff"), "passive": true, "desc": "周身雷电过载，平攻附带电击额外伤 {v} 并迟滞其行。", "effect": {"kind": "passive", "on_hit_dmg": 10, "on_hit_slow": 0.6, "on_hit_slow_dur": 1}},
	"bao_xu_r": {"name": "球状闪电", "cd": 21, "targeted": true, "radius": 110, "color": Color("8fd3ff"), "desc": "鲍旭化作一团滚雷掠地飞袭，骤现敌阵、落点炸伤 {v} 并减速。", "effect": {"kind": "blink", "dist": 400, "dmg": 60, "slow": 0.6, "slow_dur": 1.5, "radius": 110}},
	"fan_rui_q": {"name": "影蛊毒雾", "cd": 5, "targeted": true, "radius": 120, "color": Color("6a4fb0"), "desc": "樊瑞挥扇布下蛊雾，雾中的敌军每秒受到 {v} 点伤害。", "effect": {"kind": "fire_dot", "dps": 14, "dur": 5, "dmg": 20}},
	"fan_rui_w": {"name": "摄魂咒", "cd": 7, "targeted": true, "radius": 110, "color": Color("6a4fb0"), "desc": "摄魂咒驱散范围内敌军的增益并使其减速，令其所受伤害提高三成，持续 6 秒。咒击基础伤害为 {v}。", "effect": {"kind": "smite", "dmg": 30, "amp": 0.3, "amp_dur": 6, "slow": 0.4, "slow_dur": 2, "dispel": "buffs"}},
	"fan_rui_e": {"name": "幽冥放逐", "cd": 6, "targeted": true, "radius": 90, "color": Color("8a5fd0"), "desc": "幽冥之门猛然合拢，击伤落点周围敌军，使其眩晕 {v} 秒。", "effect": {"kind": "smite", "dmg": 40, "stun": 1.4}},
	"fan_rui_r": {"name": "魔王降世", "cd": 21, "targeted": true, "radius": 160, "color": Color("ff3322"), "desc": "混世魔王现形，邪火洗地：重创、减速并持续焚魂。", "effect": {"kind": "smite", "dmg": 60, "slow": 0.5, "slow_dur": 4, "dot_total": 120, "dot_dur": 5}},
	"kong_ming_q": {"name": "火凤俯冲", "cd": 7, "targeted": true, "radius": 60, "color": Color("ff7a2a"), "desc": "孔明展开火翼向前猛冲，灼伤沿途敌军并使其减速。", "effect": {"kind": "charge", "dmg": 45, "windup": 0.4, "dist": 180, "width": 60, "slow": 0.6, "slow_dur": 2}},
	"kong_ming_w": {"name": "三昧灵火", "cd": 6, "targeted": true, "radius": 110, "color": Color("ff9a3a"), "desc": "三色灵火在落点迸发，击伤周围敌军，随后在地面盘旋，持续灼烧火中的敌人。", "effect": {"kind": "smite", "dmg": 30, "dot_total": 80, "dot_dur": 4}},
	"kong_ming_e": {"name": "赤乌天炎", "cd": 7, "targeted": true, "radius": 0, "color": Color("ff7a2a"), "desc": "引一线赤日烈焰前射，贯穿灼伤一线之敌。", "effect": {"kind": "line_nuke", "dmg": 40, "len": 200, "width": 50}},
	"kong_ming_r": {"name": "凤鸣超新星", "cd": 22, "targeted": false, "radius": 160, "color": Color("ff3322"), "desc": "毛头星化炎日凝丹，骤然炸裂，灼遍四方并震慑敌军。", "effect": {"kind": "smite", "dmg": 55, "stun": 2}},
	"kong_liang_q": {"name": "焦炼锁链", "cd": 6, "targeted": true, "radius": 100, "color": Color("ff7a2a"), "desc": "孔亮甩出火链，击伤并震晕落点周围敌军。锁链留下的热痕持续灼烧其中的敌人。", "effect": {"kind": "smite", "dmg": 35, "stun": 1.2, "dot_total": 50, "dot_dur": 3}},
	"kong_liang_w": {"name": "残影连斩", "cd": 7, "targeted": true, "radius": 120, "color": Color("ff9a3a"), "desc": "独火星化残影瞬掠，落点一片刀光斩尽群敌。", "effect": {"kind": "blink", "dist": 200, "dmg": 40, "radius": 120}},
	"kong_liang_e": {"name": "烈焰护体", "cd": 8, "targeted": false, "radius": 0, "color": Color("ff7a2a"), "desc": "周身腾起火罩，化作护盾抵御来犯。", "effect": {"kind": "shield", "shield": 160, "dur": 5}},
	"kong_liang_r": {"name": "炎魂残烬", "cd": 19, "targeted": true, "radius": 50, "color": Color("ff3322"), "desc": "留火为引，纵身长驱猛冲，烬火扫荡一线之敌。", "effect": {"kind": "charge", "dmg": 50, "windup": 0.2, "dist": 240, "width": 50}},
	"xiang_chong_q": {"name": "缚兽镖", "cd": 7, "targeted": true, "radius": 80, "color": Color("a0e8c0"), "desc": "掷出索镖将敌缚于原地，昏厥动弹不得。", "effect": {"kind": "smite", "dmg": 30, "stun": 1.6}},
	"xiang_chong_w": {"name": "穿云箭", "cd": 6, "targeted": true, "radius": 0, "color": Color("ffd24a"), "desc": "蓄力一记劲射，箭破长空贯穿一线之敌。", "effect": {"kind": "line_nuke", "dmg": 55, "len": 220, "width": 36}},
	"xiang_chong_e": {"name": "疾风步", "cd": 8, "targeted": false, "radius": 0, "color": Color("a0e8c0"), "desc": "御风疾行，身法暴涨如飞。", "effect": {"kind": "haste", "speed_mult": 1.5, "dur": 4}},
	"xiang_chong_r": {"name": "八臂连珠", "cd": 21, "targeted": false, "radius": 0, "color": Color("ffd24a"), "desc": "八臂哪吒连珠急击，短时间内攻速大增，攻击力提高40%。", "effect": {"kind": "atkspeed", "atkspeed": 1.7, "dur": 6, "self_atk": 1.4}},
	"li_gun_q": {"name": "火龙箭", "cd": 5, "targeted": true, "radius": 0, "color": Color("ff7a2a"), "desc": "射出一道火龙之箭，烈焰直线席卷敌阵。", "effect": {"kind": "line_nuke", "dmg": 45, "len": 220, "width": 40}},
	"li_gun_w": {"name": "烈焰天罡", "cd": 7, "targeted": true, "radius": 90, "color": Color("ff9a3a"), "desc": "落点天罡烈焰骤起，灼伤并震慑其中之敌。", "effect": {"kind": "smite", "dmg": 40, "stun": 1.5}},
	"li_gun_e": {"name": "焚心", "cd": 0, "targeted": false, "radius": 0, "color": Color("ff7a2a"), "passive": true, "desc": "心火不熄，攻速和移速随技能等级提高。", "effect": {"kind": "passive", "atkspeed_add": 0.14, "speed_mult": 1.04}},
	"li_gun_r": {"name": "天火神雷", "cd": 24, "targeted": true, "target": "unit", "radius": 0, "color": Color("ff3322"), "desc": "飞天大圣引天火神雷直贯一将（单体指向）：雷光追身而至，重创 {v}——躲无可躲的点名绝杀。", "effect": {"kind": "bolt", "dmg": 120, "proj_speed": 620}},
	"jin_dajian_q": {"name": "镜钢激光", "cd": 6, "targeted": true, "radius": 60, "color": Color("8fd3ff"), "desc": "玉臂匠以磨镜钢反射烈光灼敌，强光致其睁眼难视、屡射不中。", "effect": {"kind": "smite", "dmg": 35, "blind": 2.5}},
	"jin_dajian_w": {"name": "追魂火箭", "cd": 5, "targeted": true, "radius": 70, "color": Color("ff9a3a"), "desc": "金大坚的火箭俯冲而下，轰击指定地点，伤及落点周围的敌军。", "effect": {"kind": "smite", "dmg": 45}},
	"jin_dajian_e": {"name": "机关械阵", "cd": 7, "targeted": true, "radius": 130, "color": Color("8fd3ff"), "desc": "布下机关械阵，铁械纵横绞杀踏入之敌。", "effect": {"kind": "fire_dot", "dps": 16, "dur": 5, "dmg": 15}},
	"jin_dajian_r": {"name": "重整军械", "cd": 21, "targeted": false, "radius": 0, "color": Color("ffd24a"), "desc": "一夜赶造，军械重整，机关连发攻势如潮。", "effect": {"kind": "atkspeed", "atkspeed": 1.8, "dur": 6, "self_atk": 1.5}},
	"ma_lin_q": {"name": "铁笛乱刺", "cd": 6, "targeted": true, "radius": 0, "color": Color("ffd24a"), "desc": "铁笛仙连环突刺，一线之敌尽遭剑笛点穴。", "effect": {"kind": "line_nuke", "dmg": 40, "len": 180, "width": 44}},
	"ma_lin_w": {"name": "盾撞", "cd": 7, "targeted": true, "radius": 120, "color": Color("8fd3ff"), "desc": "马麟将圆盾砸向指定地点，震伤并击退周围敌军，使其减速。", "effect": {"kind": "knockback", "dmg": 35, "push": 120, "radius": 120, "slow": 0.6, "slow_dur": 2}},
	"ma_lin_e": {"name": "幸运一击", "cd": 0, "targeted": false, "radius": 0, "color": Color("ffd24a"), "passive": true, "desc": "笛声暗藏杀机，平攻偶有幸运重击震慑敌人。", "effect": {"kind": "passive", "bash_chance": 0.18, "bash_dur": 0.8, "on_hit_dmg": 8}},
	"ma_lin_r": {"name": "滚地惊雷", "cd": 21, "targeted": true, "radius": 60, "color": Color("8fd3ff"), "desc": "马麟挟雷声向前冲锋，双刀绕着战鼓翻飞，撞伤沿途敌军并使其减速。", "effect": {"kind": "charge", "dmg": 55, "windup": 0.3, "dist": 260, "width": 60, "slow": 0.5, "slow_dur": 2}},
	"tong_wei_q": {"name": "蛟龙出水", "cd": 7, "targeted": true, "radius": 90, "color": Color("9fd8ff"), "desc": "出洞蛟破水而起，掀浪击敌，定身昏厥。", "effect": {"kind": "smite", "dmg": 40, "stun": 1.5}},
	"tong_wei_w": {"name": "妖法易形", "cd": 8, "targeted": true, "radius": 80, "color": Color("6a4fb0"), "desc": "施一道妖法乱敌心智，使其封口缄声、步履迟滞。", "effect": {"kind": "smite", "dmg": 25, "silence": 2, "slow": 0.5, "slow_dur": 2}},
	"tong_wei_e": {"name": "噬魂", "cd": 7, "targeted": false, "radius": 0, "color": Color("6a4fb0"), "desc": "吞噬敌魂滋养己身，一段时间内攻击大幅吸血。", "effect": {"kind": "self_buff", "atk_add": 0, "lifesteal": 1.2, "dur": 6}},
	"tong_wei_r": {"name": "断魂指", "cd": 23, "targeted": true, "radius": 30, "color": Color("ff3322"), "desc": "童威一指断魂，对落点小范围内的敌军造成 {v} 点伤害。", "effect": {"kind": "smite", "dmg": 130}},
	"tong_meng_q": {"name": "翻江雷", "cd": 6, "targeted": true, "radius": 0, "color": Color("8fd3ff"), "desc": "翻江蜃唤出一道连环水雷，逐敌弹击层层击晕。", "effect": {"kind": "chain_nuke", "dmg": 35, "jumps": 4, "jump": 120, "falloff": 0.8, "stun": 0.3}},
	"tong_meng_w": {"name": "妖蜃幻形", "cd": 8, "targeted": true, "target": "unit", "unit_team": "enemy", "radius": 0, "color": Color("6a4fb0"), "desc": "蜃气对一名敌人造成 {v} 点伤害并使其变形 2.5 秒，期间沉默、缴械且大幅减速。", "effect": {"kind": "smite", "dmg": 25, "hex": 2.5}},
	"tong_meng_e": {"name": "锁蛟枷", "cd": 7, "targeted": true, "radius": 60, "color": Color("9fd8ff"), "desc": "锁蛟枷砸落，对落点附近的敌军造成 {v} 点伤害并使其眩晕 {v} 秒。", "effect": {"kind": "smite", "dmg": 50, "stun": 2}},
	"tong_meng_r": {"name": "群蛇阵", "cd": 22, "targeted": true, "radius": 90, "color": Color("a0e8c0"), "desc": "童猛在身边唤出四条灵蛇。灵蛇从远处喷吐火球，溅伤目标周围的敌军。", "effect": {"kind": "summon", "unit": "dragon_summon", "count": 4, "summon_kind": "serpent", "hp": [80, 120, 160], "atk": [14, 18, 22], "dur": 20}},
	"meng_kang_q": {"name": "连珠火箭", "cd": 5, "targeted": false, "radius": 110, "color": Color("ff7a2a"), "desc": "玉幡竿身藏火铳，绕身倾泻火箭如雨，持续灼烧周遭近敌，每跳伤 {v}。", "effect": {"kind": "orbit_axes", "dmg": 14, "dur": 3, "tick": 0.35, "slow": 0.85, "slow_dur": 0.4}},
	"meng_kang_w": {"name": "追命导弹", "cd": 7, "targeted": true, "radius": 70, "color": Color("ffb347"), "desc": "锁定一处放出追命火弹，命中炸开 {v} 点伤并震晕来敌。", "effect": {"kind": "smite", "dmg": 55, "stun": 1.4}},
	"meng_kang_e": {"name": "高射散花", "cd": 0, "targeted": false, "radius": 0, "color": Color("ffd24a"), "passive": true, "desc": "孟康加快射速，普攻命中时对目标额外造成 {v} 点伤害。", "effect": {"kind": "passive", "on_hit_dmg": 9, "atkspeed_add": 0.1}},
	"meng_kang_r": {"name": "天降神火", "cd": 22, "targeted": true, "radius": 150, "color": Color("ff5a1a"), "desc": "玉幡竿唤下漫天神火，火雨持续灼烧指定区域内的敌军。", "effect": {"kind": "black_rain", "dps_ranks": [18, 22, 26], "dur_ranks": [5, 6, 7], "dmg": 50, "dur": 6}},
	"hou_jian_q": {"name": "麻沸散弹", "cd": 6, "targeted": true, "radius": 80, "color": Color("6a4fb0"), "desc": "麻沸药囊首击造成 {v} 点伤害，随后在敌军间弹跳，伤害逐次递减，每次命中都能震晕敌人。", "effect": {"kind": "chain_nuke", "dmg": 30, "jumps": 4, "jump": 90, "falloff": 0.9, "stun": 0.9}},
	"hou_jian_w": {"name": "巫祝回春", "cd": 7, "targeted": false, "radius": 130, "color": Color("a0e8c0"), "desc": "侯健默念祷词，立即为周围友军各恢复 {v} 点气血。", "effect": {"kind": "rally", "heal": 22, "atk_mult": 1, "dur": 4}},
	"hou_jian_e": {"name": "恶咒缠身", "cd": 7, "targeted": true, "radius": 90, "color": Color("8a3ffb"), "desc": "侯健以咒线结阵，先对阵中敌军造成 {v} 点伤害，留在阵中的敌军还会持续受伤。", "effect": {"kind": "smite", "dmg": 20, "dot_total": 80, "dot_dur": 4}},
	"hou_jian_r": {"name": "死神之眼", "cd": 28, "targeted": true, "radius": 260, "color": Color("ff3322"), "desc": "通臂猿立起一尊噬魂木桩，原地飞快连珠射击射程内最近的官军，存续 8 秒间箭无虚发。", "effect": {"kind": "ward", "ward_mode": "attack", "ward_style": "death", "ward_radius": 260, "pulse": 0.4, "dmg_ranks": [22, 30, 40], "ward_dur": 8}},
	"chen_da_q": {"name": "穿地枪", "cd": 6, "targeted": true, "radius": 80, "color": Color("c08a3a"), "desc": "跳涧虎的枪锋破土而出，对落点周围敌军造成 {v} 点伤害并使其眩晕。", "effect": {"kind": "smite", "dmg": 50, "stun": 1.6}},
	"chen_da_w": {"name": "夺气一击", "cd": 5, "targeted": true, "radius": 60, "color": Color("8fd3ff"), "desc": "陈达枪锋上挑，对落点周围敌军造成 {v} 点伤害并使其短暂沉默。", "effect": {"kind": "smite", "dmg": 38, "silence": 1.6}},
	"chen_da_e": {"name": "倒竖甲刺", "cd": 8, "targeted": false, "radius": 0, "color": Color("b5b5b5"), "desc": "周身甲刺反竖，结起护体硬壳吸伤 {v}，挡下迎面攻势。", "effect": {"kind": "shield", "shield": 160, "dur": 4}},
	"chen_da_r": {"name": "暗影夺命", "cd": 23, "targeted": true, "radius": 70, "color": Color("3a2a55"), "desc": "遁入暗影掠至猎物身侧，骤起致命一击，落点重创 {v} 并减速。", "effect": {"kind": "blink", "dist": 260, "dmg": 110, "slow": 0.5, "slow_dur": 2, "radius": 70}},
	"yang_chun_q": {"name": "分梢箭", "cd": 0, "targeted": false, "radius": 0, "color": Color("a0e8c0"), "passive": true, "desc": "白花蛇的分梢箭射得更远，普攻命中时对目标额外造成 {v} 点伤害。", "effect": {"kind": "passive", "on_hit_dmg": 8, "range_add": 12}},
	"yang_chun_w": {"name": "灵蛇穿珠", "cd": 6, "targeted": true, "radius": 80, "color": Color("6fd86a"), "desc": "放出灵蛇于敌群间游走啮咬，逐跳吞噬，每跳伤 {v}。", "effect": {"kind": "chain_nuke", "dmg": 36, "jumps": 5, "jump": 95, "falloff": 1}},
	"yang_chun_e": {"name": "鳞甲护身", "cd": 9, "targeted": false, "radius": 0, "color": Color("7fe0d0"), "desc": "白鳞凝成护体软甲，吸收来袭伤害 {v}，临阵不溃。", "effect": {"kind": "shield", "shield": 200, "dur": 5}},
	"yang_chun_r": {"name": "石化凝睇", "cd": 25, "targeted": false, "radius": 200, "color": Color("9fb0c0"), "desc": "蛇瞳睁开，对杨春四周的敌军造成 {v} 点伤害，使其眩晕并减速。", "effect": {"kind": "smite", "dmg": 48, "stun": 2, "slow": 0.5, "slow_dur": 3}},
	"zheng_tianshou_q": {"name": "锁魂咒", "cd": 6, "targeted": true, "radius": 70, "color": Color("6a4fb0"), "desc": "白面郎君落下魂锁，对范围内的敌军造成 {v} 点伤害，使其眩晕并减速。", "effect": {"kind": "smite", "dmg": 40, "stun": 1.8, "slow": 0.5, "slow_dur": 2}},
	"zheng_tianshou_w": {"name": "役鬼成军", "cd": 7, "targeted": false, "radius": 0, "color": Color("5a3f8a"), "desc": "郑天寿召来两名持刀役鬼助战，每名役鬼的攻击力为 {v}。", "effect": {"kind": "summon", "unit": "tiger_summon", "count": 2, "summon_kind": "eidolon", "hp": [120, 150, 180], "atk": [18, 24, 30], "dur": 12}},
	"zheng_tianshou_e": {"name": "子夜阴脉", "cd": 8, "targeted": true, "radius": 160, "color": Color("4a2f6a"), "desc": "郑天寿用银针布下阴脉，阵中的敌军每秒受到 {v} 点伤害。", "effect": {"kind": "fire_dot", "dps": 16, "dur": 5, "dmg": 8}},
	"zheng_tianshou_r": {"name": "黑煞天坑", "cd": 29, "targeted": true, "radius": 150, "color": Color("1f1430"), "desc": "郑天寿撕开黑煞天坑，使坑内敌军持续眩晕。", "effect": {"kind": "chrono", "dur": 4, "radius_ranks": [130, 160, 190]}},
	"tao_zongwang_q": {"name": "黏胶污泥", "cd": 5, "targeted": true, "radius": 90, "color": Color("9a8a3a"), "desc": "九尾龟甩出黏胶污泥糊住敌军，伤 {v}、减速并削其护甲。", "effect": {"kind": "smite", "dmg": 30, "slow": 0.55, "slow_dur": 3, "def_down": 3, "def_down_dur": 4}},
	"tao_zongwang_w": {"name": "掘地裂沟", "cd": 8, "targeted": true, "radius": 0, "color": Color("a0a060"), "desc": "九尾龟抡起铁锹贯线掘地：沿线之敌 {v} 伤震翻，掘出的土垄挡路 3.5 秒——断后路的活城墙。", "effect": {"kind": "fissure", "dmg": 38, "len": 300, "width": 40, "stun": 1.0, "slow": 0.5, "slow_dur": 2, "wall_dur": 3.5}},
	"tao_zongwang_e": {"name": "倒竖背甲", "cd": 0, "targeted": false, "radius": 0, "color": Color("6f6f4a"), "passive": true, "desc": "背甲倒竖卸去来势，体魄愈坚，增血 {v}、回血加速且常有硬甲弹开攻击。", "effect": {"kind": "passive", "hp_add": 120, "regen": 2, "evasion": 0.08}},
	"tao_zongwang_r": {"name": "战意如潮", "cd": 21, "targeted": false, "radius": 0, "color": Color("ff7a2a"), "desc": "越战越勇杀意翻涌，出手骤疾且平攻大增，自身攻击力升至 {v} 倍。", "effect": {"kind": "atkspeed", "atkspeed": 1.7, "dur": 8, "self_atk": 1.5}},
	"song_qing_q": {"name": "命断飞符", "cd": 5, "targeted": true, "radius": 70, "color": Color("ffd24a"), "desc": "铁扇子掷出止行飞符，对落点周围的敌军造成 {v} 点伤害，并使其减速。", "effect": {"kind": "smite", "dmg": 36, "slow": 0.45, "slow_dur": 2.5}},
	"song_qing_w": {"name": "命数敕令", "cd": 7, "targeted": true, "radius": 80, "color": Color("e0b84a"), "desc": "一道敕令对范围内的敌军造成 {v} 点伤害，使其沉默 2 秒并削减护甲。", "effect": {"kind": "smite", "dmg": 18, "silence": 2, "def_down": 4, "def_down_dur": 3}},
	"song_qing_e": {"name": "净世炎息", "cd": 4, "targeted": false, "radius": 130, "color": Color("a0e8c0"), "desc": "铁扇送出暖焰，立即为周围友军各恢复 {v} 点气血，并短时提高其攻击力。", "effect": {"kind": "rally", "heal": 26, "atk_mult": 1.1, "dur": 4}},
	"song_qing_r": {"name": "虚妄之诺", "cd": 26, "targeted": false, "radius": 150, "color": Color("fff0b0"), "desc": "宋清许下护身之诺，为周围友军各施一层可吸收 {v} 点伤害的护盾。", "effect": {"kind": "shield", "shield": 240, "dur": 5, "allies": true, "radius": 150}},
	"yue_he_q": {"name": "霰珠齐喷", "cd": 5, "targeted": true, "radius": 0, "color": Color("ff7a2a"), "desc": "铁叫子喷出一面火霰扇，正前敌军尽数中弹，近身者更被震退，伤 {v}。", "effect": {"kind": "sector_nuke", "dmg": 40, "range": 150, "arc": 60, "slow": 0.55, "slow_dur": 2, "push_range": 64, "push": 40}},
	"yue_he_w": {"name": "火爆酥饼", "cd": 7, "targeted": true, "radius": 70, "color": Color("ffb347"), "desc": "塞一枚火爆酥饼蹬地腾跃，落处轰开 {v} 伤并震得敌阵迟滞。", "effect": {"kind": "blink", "dist": 220, "dmg": 45, "slow": 0.5, "slow_dur": 1.8, "radius": 70}},
	"yue_he_e": {"name": "连珠铁哨", "cd": 0, "targeted": false, "radius": 0, "color": Color("ffd24a"), "passive": true, "desc": "铁哨连吹催阵，出手如连珠般密，攻速提升并附加 {v} 灼伤。", "effect": {"kind": "passive", "atkspeed_add": 0.14, "on_hit_dmg": 7}},
	"yue_he_r": {"name": "天火长轰", "cd": 25, "targeted": true, "radius": 150, "color": Color("ff5a1a"), "desc": "唤来连绵火弹自天倾落指定战场，烈焰长燃灼烤群敌，每息 {v}。", "effect": {"kind": "black_rain", "follow": false, "dps_ranks": [22, 28, 34], "dur_ranks": [4, 4.5, 5], "dmg": 10, "dur": 4.5}},
	"gong_wang_q": {"name": "蜂群破阵", "cd": 5, "targeted": true, "radius": 0, "color": Color("6a4fb0"), "desc": "花项虎驱出虫蜂沿直线啮敌穿阵，贯穿一线敌军，伤 {v}。", "effect": {"kind": "line_nuke", "dmg": 42, "len": 200, "width": 70}},
	"gong_wang_w": {"name": "噤声咒", "cd": 7, "targeted": true, "radius": 130, "color": Color("5a3f8a"), "desc": "一道噤声咒压住敌阵，使范围内将士失声难施法，伤 {v}。", "effect": {"kind": "smite", "dmg": 30, "silence": 3}},
	"gong_wang_e": {"name": "灵魂虹吸", "cd": 6, "targeted": true, "radius": 90, "color": Color("a04fb0"), "desc": "魂索缠住落点周围的敌人，造成 {v} 点伤害并减速。自身普攻暂时获得高额吸血。", "effect": {"kind": "smite", "dmg": 28, "slow": 0.55, "slow_dur": 2.5, "self_lifesteal": 0.8, "self_lifesteal_dur": 4}},
	"gong_wang_r": {"name": "群妖出巡", "cd": 28, "targeted": false, "radius": 0, "color": Color("8a3ffb"), "desc": "唤出五只妖灵，各有 {v} 点攻击力，现身后自行追击敌人。", "effect": {"kind": "summon", "unit": "tiger_summon", "count": 5, "summon_kind": "spirit", "hp": [90, 110, 130], "atk": [22, 28, 34], "dur": 10}},
	"ding_desun_q": {"name": "烈焰怒喝", "cd": 7, "targeted": false, "radius": 110, "color": Color("ff7a2a"), "desc": "一声烈焰怒喝，对周围敌人造成 {v} 点伤害，击退并减速。", "effect": {"kind": "knockback", "dmg": 44, "push": 120, "radius": 110, "slow": 0.6, "slow_dur": 1.5}},
	"ding_desun_w": {"name": "燃魂飞标", "cd": 0, "targeted": false, "radius": 100.0, "color": Color("ff5522"), "passive": true, "desc": "火淬飞标，常驻提升攻速。普攻命中时额外造成 {v} 点伤害。", "effect": {"kind": "passive", "on_hit_dmg": 11, "atkspeed_add": 0.05}},
	"ding_desun_e": {"name": "搏命狂血", "cd": 9, "targeted": false, "radius": 100.0, "color": Color("ff3322"), "desc": "丁得孙翻腕亮出双标，攻速提高 70%，攻击力提高 30%，持续 {v} 秒。", "effect": {"kind": "atkspeed", "atkspeed": 1.7, "dur": 6, "self_atk": 1.3}},
	"ding_desun_r": {"name": "舍身突阵", "cd": 19, "cd_ranks": [19, 16, 14], "targeted": true, "radius": 80, "color": Color("ff3322"), "desc": "交标蓄势后直冲敌阵，对沿途敌人各造成 {v} 点伤害并使其减速。", "effect": {"kind": "charge", "dmg": 120, "windup": 0.3, "dist": 240, "width": 70, "slow": 0.55, "slow_dur": 2}},
	"mu_chun_q": {"name": "擒拿摔打", "cd": 7, "targeted": true, "radius": 60, "color": Color("ffd24a"), "desc": "穆春甩出拳布，将前方一线敌军拽向自己，造成 {v} 点伤害并使其眩晕。", "effect": {"kind": "pull", "dmg": 50, "len": 220, "width": 60, "pull_dist": 200, "stun": 1}},
	"mu_chun_w": {"name": "踏壁腾跃", "cd": 9, "targeted": true, "radius": 80, "color": Color("a0e8c0"), "desc": "穆春蹬地向前猛冲，对沿途撞到的敌军造成 {v} 点伤害并使其眩晕。", "effect": {"kind": "charge", "dmg": 46, "windup": 0.2, "dist": 260, "width": 80, "stun": 0.8}},
	"mu_chun_e": {"name": "并肩助拳", "cd": 11, "targeted": false, "radius": 100.0, "color": Color("a0e8c0"), "desc": "穆春鼓气助阵，自身一段时间内平攻加重并附吸血。", "effect": {"kind": "self_buff", "atk_add": 5, "lifesteal": 0.6, "dur": 7}},
	"mu_chun_r": {"name": "怒拳如雨", "cd": 21, "cd_ranks": [21, 18, 15], "targeted": false, "radius": 100.0, "color": Color("ffd24a"), "desc": "小遮拦放开手脚，连珠快拳暴起，攻速骤增刀刀凶狠。", "effect": {"kind": "atkspeed", "atkspeed": 1.8, "dur": 6, "self_atk": 1.4}},
	"cao_zheng_q": {"name": "幽冥爆", "cd": 5, "targeted": true, "radius": 120, "color": Color("6a4fb0"), "desc": "曹正掷出阴煞之力轰然炸裂，焚伤落点周遭敌军 {v}。", "effect": {"kind": "smite", "dmg": 50, "slow": 0.65, "slow_dur": 1.5}},
	"cao_zheng_w": {"name": "朽骨咒", "cd": 8, "targeted": true, "radius": 90, "color": Color("6a4fb0"), "desc": "朽骨咒对落点周围敌军造成 {v} 点伤害，削减护甲，使其减速并短暂沉默。", "effect": {"kind": "smite", "dmg": 28, "def_down": 6, "def_down_dur": 4, "slow": 0.55, "slow_dur": 3, "silence": 1.5}},
	"cao_zheng_e": {"name": "镇魂阵", "cd": 0, "targeted": false, "radius": 100.0, "color": Color("6a4fb0"), "passive": true, "desc": "曹正立阵安魂，元气绵绵自复，气血缓缓回升。", "effect": {"kind": "passive", "regen": 3, "hp_add": 60}},
	"cao_zheng_r": {"name": "放血引魂", "cd": 18, "cd_ranks": [18, 15, 12], "targeted": false, "radius": 0, "color": Color("6a4fb0"), "desc": "操刀鬼先为自己补血，再放出一道跳跃的血光，掠过友军为其疗伤，击中敌军造成 {v} 点伤害。", "effect": {"kind": "heal_wave", "dmg": 60, "heal": 60, "jumps": 5, "jump": 160}},
	"song_wan_q": {"name": "震地顿踏", "cd": 7, "targeted": false, "radius": 130, "color": Color("ffd24a"), "desc": "云里金刚重重顿足，震晕周围敌军并造成 {v} 点伤害。", "effect": {"kind": "smite", "dmg": 36, "stun": 1.4}},
	"song_wan_w": {"name": "魂魄附身", "cd": 9, "targeted": false, "radius": 100.0, "color": Color("8fd3ff"), "desc": "枪魂附身，宋万的普攻暂时增强，击中敌人时可吸血。", "effect": {"kind": "self_buff", "atk_add": 4, "lifesteal": 0.3, "dur": 8}},
	"song_wan_e": {"name": "天地法度", "cd": 0, "targeted": false, "radius": 100.0, "color": Color("8fd3ff"), "passive": true, "desc": "云里金刚气血愈盛，生命上限提高，普攻命中时造成额外伤害。", "effect": {"kind": "passive", "hp_add": 100, "on_hit_dmg": 6}},
	"song_wan_r": {"name": "裂地天罡", "cd": 21, "cd_ranks": [21, 18, 15], "targeted": true, "radius": 60, "color": Color("ffd24a"), "desc": "金刚奋力劈地，一道地裂直贯而出洞穿当路敌阵 {v}。", "effect": {"kind": "line_nuke", "dmg": 90, "len": 320, "width": 90, "slow": 0.5, "slow_dur": 2.5}},
	"du_qian_q": {"name": "怒撞冲阵", "cd": 7, "targeted": true, "radius": 70, "color": Color("ff7a2a"), "desc": "摸着天挟万钧之势猛冲而出，把当路敌军尽数撞翻 {v}。", "effect": {"kind": "charge", "dmg": 48, "windup": 0.4, "dist": 260, "width": 70, "stun": 0.9}},
	"du_qian_w": {"name": "践踏碾压", "cd": 9, "targeted": false, "radius": 100, "color": Color("ff7a2a"), "desc": "杜迁猛踏大地，震波随身而行，每次对周围敌军造成 {v} 点伤害并减速。", "effect": {"kind": "orbit_axes", "dmg": 16, "slow": 0.6, "slow_dur": 1, "dur": 4, "tick": 0.5}},
	"du_qian_e": {"name": "暴怒之躯", "cd": 0, "targeted": false, "radius": 100.0, "color": Color("ff3322"), "passive": true, "desc": "杜迁体魄强健、身手灵活，生命上限和生命恢复速度提高，更容易闪避普攻。", "effect": {"kind": "passive", "hp_add": 120, "regen": 2, "evasion": 0.06}},
	"du_qian_r": {"name": "擂捶镇杀", "cd": 22, "cd_ranks": [22, 19, 16], "targeted": true, "radius": 60, "color": Color("ff3322"), "desc": "杜迁擂鼓般砸下铁拳，对落点周围的敌军造成 {v} 点伤害并使其眩晕。", "effect": {"kind": "smite", "dmg": 110, "stun": 2.6}},
	"xue_yong_q": {"name": "折光护身", "cd": 8, "targeted": false, "radius": 100.0, "color": Color("9fd8ff"), "desc": "薛永舞棍折光，短时间内攻击力提高 {v} 点，普攻命中时吸血。", "effect": {"kind": "self_buff", "atk_add": 6, "lifesteal": 0.2, "dur": 8}},
	"xue_yong_w": {"name": "灵刃透甲", "cd": 0, "targeted": false, "radius": 100.0, "color": Color("9fd8ff"), "passive": true, "desc": "病大虫专挑甲缝出手，攻击力提高，普攻命中时对目标造成额外伤害。", "effect": {"kind": "passive", "on_hit_dmg": 10, "atk_add": 3}},
	"xue_yong_e": {"name": "潜形伏击", "cd": 9, "targeted": true, "radius": 50, "color": Color("6a4fb0"), "desc": "薛永踏烟瞬移，对落点附近的敌军造成 {v} 点伤害并使其减速。", "effect": {"kind": "blink", "dist": 280, "dmg": 60, "radius": 50, "slow": 0.6, "slow_dur": 1.5}},
	"xue_yong_r": {"name": "灵纹陷阱", "cd": 19, "cd_ranks": [19, 16, 14], "targeted": true, "radius": 120, "color": Color("6a4fb0"), "desc": "病大虫引爆灵纹，对指定区域内的敌军造成 {v} 点伤害，降低其移速和护甲。", "effect": {"kind": "smite", "dmg": 80, "slow": 0.45, "slow_dur": 3.5, "def_down": 5, "def_down_dur": 3}},
	# 原著第二十九回只述学过小枪棒；下列名称、范围和数值是近战的游戏设计。
	"shi_en_q": {"name": "拦路棒", "cd": 7, "targeted": false, "radius": 36, "color": Color("956c43"), "desc": "游戏招式：横棒拦打身边敌军，造成伤害 {v}，使其移速降至75%，持续1秒。", "effect": {"kind": "smite", "dmg": 30, "slow": 0.75, "slow_dur": 1, "fixed_geometry": true}},
	"shi_en_w": {"name": "趁势抢攻", "cd": 9, "targeted": false, "radius": 0, "color": Color("956c43"), "desc": "游戏招式：握棒抢攻，自身攻速提高25%，持续4秒。", "effect": {"kind": "atkspeed", "atkspeed": 1.25, "dur": 4, "fixed_geometry": true}},
	"shi_en_e": {"name": "枪棒身法", "cd": 0, "passive": true, "targeted": false, "radius": 0, "color": Color("956c43"), "desc": "游戏被动：以步法避让来击，闪避率随技能等级增加10% / 20% / 30%。", "effect": {"kind": "passive", "evasion": 0.1}},
	"shi_en_r": {"name": "横扫逼退", "cd": 18, "cd_ranks": [18, 15, 12], "targeted": false, "radius": 44, "color": Color("956c43"), "desc": "游戏招式：横棒扫开身边敌军，造成伤害 {v}，击退24距离并使其失衡0.4秒。", "effect": {"kind": "knockback", "dmg": 70, "push": 24, "stun": 0.4, "fixed_geometry": true}},
	"li_zhong_q": {"name": "寒冰断墙", "cd": 7, "targeted": true, "radius": 0, "color": Color("9fd8ff"), "desc": "打虎将竖起冰墙封路，冰墙升起时对沿线敌军造成 {v} 点伤害并减速。", "effect": {"kind": "ice_wall", "dmg": 36, "range": 120, "len": 180, "dur": 4}},
	"li_zhong_w": {"name": "滚雪冲撞", "cd": 9, "targeted": true, "radius": 70, "color": Color("9fd8ff"), "desc": "李忠裹身成团滚雪猛撞，把当头之敌撞个仰面朝天 {v}。", "effect": {"kind": "charge", "dmg": 46, "windup": 0.3, "dist": 260, "width": 70, "stun": 1.2}},
	"li_zhong_e": {"name": "并力同搏", "cd": 0, "targeted": false, "radius": 100.0, "color": Color("9fd8ff"), "passive": true, "desc": "打虎将与同袍并肩搏杀，出拳带寒、刀刀更沉。", "effect": {"kind": "passive", "on_hit_dmg": 9, "on_hit_slow": 0.85, "on_hit_slow_dur": 1}},
	"li_zhong_r": {"name": "虎拳轰天", "cd": 21, "cd_ranks": [21, 18, 15], "targeted": true, "radius": 80, "color": Color("ff7a2a"), "desc": "李忠一记虎拳震退落点周围的敌军，造成 {v} 点伤害，并使其眩晕、减速。", "effect": {"kind": "knockback", "dmg": 100, "push": 160, "radius": 80, "stun": 1.6, "slow": 0.5, "slow_dur": 2}},
	"zhou_tong_q": {"name": "月华一击", "cd": 5, "targeted": true, "radius": 50, "color": Color("8fd3ff"), "desc": "小霸王引落一弯月刃，对落点周围的敌军造成 {v} 点伤害并使其眩晕。", "effect": {"kind": "smite", "dmg": 52, "stun": 1}},
	"zhou_tong_w": {"name": "回旋月刃", "cd": 0, "targeted": false, "radius": 100.0, "color": Color("8fd3ff"), "passive": true, "desc": "周通回刀如弯月，攻击力、普攻暴击率和暴击伤害提高。", "effect": {"kind": "passive", "atk_add": 3, "crit_chance": 0.08, "crit_mult": 1.6}},
	"zhou_tong_e": {"name": "月色相助", "cd": 0, "targeted": false, "radius": 100.0, "color": Color("8fd3ff"), "passive": true, "desc": "周通策马踏出月白蹄印，移动速度、攻击速度和攻击力常驻提高。", "effect": {"kind": "passive", "atk_add": 2, "speed_mult": 1.08, "atkspeed_add": 0.06}},
	"zhou_tong_r": {"name": "月蚀乱箭", "cd": 19, "cd_ranks": [19, 16, 14], "targeted": false, "radius": 220, "color": Color("8fd3ff"), "desc": "月箭在敌军间弹射，首击造成 {v} 点伤害，此后逐次递减，每次命中都使敌人短暂眩晕。", "effect": {"kind": "chain_nuke", "dmg": 30, "jumps": 7, "jump": 180, "falloff": 0.92, "stun": 0.4}},
	"tang_long_q": {"name": "钩镰试锋", "cd": 7, "targeted": true, "radius": 24, "color": Color("b0b0c0"), "desc": "打造钩镰枪的巧匠亲自试锋：钩头贯线飞出，钩中第一个敌人 {v} 伤拖回身前——自家兵器自家最熟。", "effect": {"kind": "hook", "dmg": 45, "len": 300, "width": 26, "stun": 0.7, "proj_speed": 520}},
	"tang_long_w": {"name": "勾镰索", "cd": 7, "targeted": true, "radius": 32, "color": Color("b0b0c0"), "desc": "抛出铁索勾住远处，汤隆借力疾冲，撞伤沿途之敌。", "effect": {"kind": "blink", "along_path": true, "dist": 200, "dmg": 30}},
	"tang_long_e": {"name": "反应重甲", "cd": 0, "targeted": false, "radius": 0, "color": Color("8a8f9a"), "passive": true, "desc": "披上亲手锻造的重甲，提升生命上限并持续回复生命。", "effect": {"kind": "passive", "hp_add": 90, "regen": 3}},
	"tang_long_r": {"name": "飞轮锯", "cd": 21, "targeted": false, "radius": 150, "color": Color("ff7a2a"), "desc": "祭出大锯轮绕身狂转，持续切割并迟滞周围敌军。", "effect": {"kind": "orbit_axes", "dmg": 30, "slow": 0.6, "slow_dur": 1.5, "dur": 6, "tick": 0.5}},
	"du_xing_q": {"name": "残影摄魂", "cd": 6, "targeted": true, "radius": 120, "color": Color("6a4fb0"), "desc": "鬼面骤现，对指定区域内的敌军造成 {v} 点伤害并使其减速。", "effect": {"kind": "smite", "dmg": 45, "slow": 0.5, "slow_dur": 2}},
	"du_xing_w": {"name": "虚空步", "cd": 5, "targeted": true, "radius": 32, "color": Color("8fd3ff"), "desc": "鬼脸儿穿过虚空，一闪而至，对落点附近的敌军造成 {v} 点伤害。", "effect": {"kind": "blink", "dist": 200, "dmg": 30.0}},
	"du_xing_e": {"name": "回响震", "cd": 8, "targeted": false, "radius": 0, "color": Color("9fd8ff"), "desc": "虚空之力凝成护体气罩，吸收一段伤害。", "effect": {"kind": "shield", "shield": 160, "dur": 6}},
	"du_xing_r": {"name": "星界突袭", "cd": 19, "targeted": true, "radius": 120, "color": Color("6a4fb0"), "desc": "踏星界长距突进，落点炸开 {v} 重伤并迟滞群敌。", "effect": {"kind": "blink", "dist": 260, "dmg": 90, "radius": 120, "slow": 0.5, "slow_dur": 1.5}},
	"zou_yuan_q": {"name": "镜影摄魄", "cd": 5, "targeted": true, "radius": 200, "color": Color("6a4fb0"), "desc": "出林龙映出敌影，范围内敌军受 {v} 伤且步履凝滞。", "effect": {"kind": "smite", "dmg": 30, "slow": 0.5, "slow_dur": 3}},
	"zou_yuan_w": {"name": "幻形分身", "cd": 7, "targeted": false, "radius": 0, "color": Color("a0e8c0"), "desc": "幻化两道魔影助战，复刻本体一部分战力。", "effect": {"kind": "summon", "unit": "tiger_summon", "summon_kind": "image", "count": 2, "copy_caster": true, "copy_mult": [0.3, 0.35, 0.4], "dur": 20}},
	"zou_yuan_e": {"name": "恶魔之变", "cd": 0, "targeted": false, "radius": 0, "color": Color("ff3322"), "passive": true, "desc": "出林龙显出魔角赤鳞，被动提高攻击力、攻击速度和攻击距离。", "effect": {"kind": "passive", "atk_add": 4, "range_add": 60, "atkspeed_add": 0.1}},
	"zou_yuan_r": {"name": "魔血逆转", "cd": 28, "targeted": false, "radius": 0, "color": Color("ff3322"), "desc": "催动魔血贪噬，短时内平攻暴涨、吸敌之血还己。", "effect": {"kind": "self_buff", "atk_add": 8, "lifesteal": 1.2, "dur": 8}},
	"zou_run_q": {"name": "疾风连射", "cd": 7, "targeted": false, "radius": 0, "color": Color("ffd24a"), "desc": "独角龙凝神聚起箭影，短时间内大幅提高自身攻击速度。", "effect": {"kind": "atkspeed", "atkspeed": 1.6, "dur": 5}},
	"zou_run_w": {"name": "灼魂箭", "cd": 0, "targeted": false, "radius": 0, "color": Color("ff7a2a"), "passive": true, "desc": "独角龙近身出招，普攻命中时浮现阴火箭影，对目标造成额外伤害。", "effect": {"kind": "passive", "on_hit_dmg": 10}},
	"zou_run_e": {"name": "骷髅潜行", "cd": 6, "targeted": false, "radius": 0, "color": Color("a0e8c0"), "desc": "独角龙掠过时留下一串枯骨残影，短时间内大幅提高移速。", "effect": {"kind": "haste", "speed_mult": 1.4, "dur": 6}},
	"zou_run_r": {"name": "焚天骷髅军", "cd": 24, "targeted": false, "radius": 0, "color": Color("ff7a2a"), "desc": "召出数名焚火骷髅弓手，齐射助阵一段时辰。", "effect": {"kind": "summon", "unit": "tiger_summon", "summon_kind": "skeleton", "ranged_reach": 185, "count": 4, "hp": [120, 150, 180], "atk": [18, 22, 26], "dur": 18}},
	"zhu_gui_q": {"name": "焦土烈火", "cd": 6, "targeted": true, "radius": 150, "color": Color("ff7a2a"), "desc": "朱贵点燃一片焦土，火中的敌军每秒受到 {v} 点伤害。", "effect": {"kind": "fire_dot", "dps": 14, "dur": 6, "dmg": 20}},
	"zhu_gui_w": {"name": "恶念深渊", "cd": 8, "targeted": true, "radius": 180, "color": Color("6a4fb0"), "desc": "凿开恶念之坑，范围敌军受伤、迟滞且被封口噤声。", "effect": {"kind": "smite", "dmg": 30, "slow": 0.55, "slow_dur": 3, "silence": 2.5}},
	"zhu_gui_e": {"name": "枯萎光环", "cd": 0, "targeted": false, "radius": 0, "color": Color("6a4fb0"), "passive": true, "desc": "朱贵凝聚枯萎之气，提升自身攻击力和生命上限。", "effect": {"kind": "passive", "atk_add": 3, "hp_add": 80}},
	"zhu_gui_r": {"name": "地狱之门", "cd": 28, "targeted": false, "radius": 260, "color": Color("ff3322"), "desc": "洞开地狱之门集结友军，范围回血并加成攻击。", "effect": {"kind": "rally", "heal": 120, "atk_mult": 1.3, "dur": 8}},
	"zhu_fu_q": {"name": "判命一笔", "cd": 5, "targeted": true, "radius": 0, "color": Color("6a4fb0"), "desc": "笑面虎挥墨成锋，直线笔走龙蛇，贯穿之敌受 {v} 伤并迟滞。", "effect": {"kind": "line_nuke", "dmg": 45, "len": 280, "width": 60, "slow": 0.5, "slow_dur": 1.5}},
	"zhu_fu_w": {"name": "鬼影缠身", "cd": 7, "targeted": true, "radius": 120, "color": Color("6a4fb0"), "desc": "朱富放出墨鬼，对范围内敌军造成 {v} 点伤害，使其减速并陷入沉默。", "effect": {"kind": "smite", "dmg": 40, "silence": 3, "slow": 0.5, "slow_dur": 2}},
	"zhu_fu_e": {"name": "墨涌护体", "cd": 8, "targeted": false, "radius": 200, "color": Color("9fd8ff"), "desc": "墨气翻涌，为周围友军罩上吸伤护盾。", "effect": {"kind": "shield", "shield": 160, "dur": 6, "allies": true, "radius": 200}},
	"zhu_fu_r": {"name": "锁魂咒", "cd": 19, "targeted": true, "radius": 0, "color": Color("ff3322"), "desc": "朱富挥出墨链，首击造成 {v} 点伤害，随后逐敌弹射，伤害逐次递减，每击都使敌人眩晕。", "effect": {"kind": "chain_nuke", "dmg": 30, "jumps": 4, "jump": 240, "falloff": 0.85, "stun": 1}},
	"cai_fu_q": {"name": "裂地", "cd": 6, "targeted": true, "radius": 160, "color": Color("ff7a2a"), "desc": "铁臂膊一掌震裂地面，对落点周围的敌军造成 {v} 点伤害并使其眩晕。", "effect": {"kind": "smite", "dmg": 40, "stun": 1.4}},
	"cai_fu_w": {"name": "天谴敕令", "cd": 7, "targeted": false, "radius": 200, "color": Color("8fd3ff"), "desc": "诵动天谴敕令，周身炸开雷光重创近敌。", "effect": {"kind": "smite", "dmg": 36}},
	"cai_fu_e": {"name": "霹雳风暴", "cd": 5, "targeted": true, "radius": 0, "color": Color("8fd3ff"), "desc": "召来霹雳连环跳跃，逐个劈击并迟滞敌人。", "effect": {"kind": "chain_nuke", "dmg": 30, "jumps": 4, "jump": 220, "falloff": 0.9, "slow": 0.5, "slow_dur": 1}},
	"cai_fu_r": {"name": "脉冲新星", "cd": 18, "targeted": false, "radius": 100, "color": Color("ff3322"), "desc": "周身雷光一波波脉冲外涌，持续灼伤并迟滞群敌。", "effect": {"kind": "orbit_axes", "dmg": 28, "slow": 0.6, "slow_dur": 1, "dur": 7, "tick": 0.6}},
	"cai_qing_q": {"name": "夺命弹", "cd": 6, "targeted": true, "radius": 0, "color": Color("ff3322"), "desc": "一枝花引弓射出红缨长箭，贯穿一线敌军，造成 {v} 点伤害并减速。", "effect": {"kind": "line_nuke", "dmg": 45, "len": 260, "width": 50, "slow": 0.5, "slow_dur": 2}},
	"cai_qing_w": {"name": "亡魂追命弹", "cd": 7, "targeted": true, "target": "unit", "radius": 0, "color": Color("6a4fb0"), "desc": "一枝花射出缠绕黑焰的追命箭，追击一名敌人，造成 {v} 点伤害并使其减速。", "effect": {"kind": "bolt", "dmg": 45, "slow": 0.55, "slow_dur": 2.5, "proj_speed": 470, "bolt_art": "dark"}},
	"cai_qing_e": {"name": "快枪手", "cd": 0, "targeted": false, "radius": 0, "color": Color("ffd24a"), "passive": true, "desc": "一枝花箭法精绝，普攻附加伤害，暴击率和暴击伤害提高。", "effect": {"kind": "passive", "crit_chance": 0.1, "crit_mult": 1.5, "on_hit_dmg": 8}},
	"cai_qing_r": {"name": "破帷", "cd": 21, "targeted": false, "radius": 0, "color": Color("ff3322"), "desc": "一枝花撕开绯色帷幕，短时间内攻击力提高，普攻命中时吸血。", "effect": {"kind": "self_buff", "atk_add": 7, "lifesteal": 0.6, "dur": 8}},
	"li_li_q": {"name": "夺命阴风", "cd": 5, "targeted": true, "radius": 120, "color": Color("6a4fb0"), "desc": "催命判官放出阴风夺其魂气，敌受 {v} 伤且步履凝滞。", "effect": {"kind": "smite", "dmg": 30, "slow": 0.5, "slow_dur": 3}},
	"li_li_w": {"name": "摄魂印", "cd": 7, "targeted": true, "radius": 140, "color": Color("6a4fb0"), "desc": "李立烙下摄魂印，对范围内敌军造成 {v} 点伤害并削弱其护甲。", "effect": {"kind": "smite", "dmg": 35, "def_down": 3, "def_down_dur": 6}},
	"li_li_e": {"name": "墓守斗篷", "cd": 0, "targeted": false, "radius": 0, "color": Color("8a8f9a"), "passive": true, "desc": "李立披上墓守斗篷，提升生命上限和闪避率，并持续恢复生命。", "effect": {"kind": "passive", "hp_add": 90, "evasion": 0.08, "regen": 2}},
	"li_li_r": {"name": "石像鬼", "cd": 28, "targeted": false, "radius": 0, "color": Color("ff3322"), "desc": "唤出两尊石像鬼俯冲助战，一段时辰内随判官索命。", "effect": {"kind": "summon", "unit": "dragon_summon", "summon_kind": "familiar", "count": 2, "hp": [160, 200, 240], "atk": [20, 24, 28], "dur": 25}},
	"li_yun_q": {"name": "暗噬", "cd": 6, "targeted": true, "target": "unit", "radius": 0, "color": Color("3a2f6a"), "desc": "青眼虎掷出暗影毒囊追击一名敌人，造成 {v} 点伤害，使其大幅减速并短暂眩晕。", "effect": {"kind": "bolt", "dmg": 50, "slow": 0.5, "slow_dur": 3, "stun": 0.6, "proj_speed": 480, "bolt_art": "dark"}},
	"li_yun_w": {"name": "夺魄威", "cd": 8, "targeted": false, "radius": 200, "color": Color("5a4a8a"), "desc": "身周敌军被青眼虎的杀气慑住，受 {v} 伤并被噤声无法施技。", "effect": {"kind": "smite", "dmg": 28, "silence": 3}},
	"li_yun_e": {"name": "夜行猎手", "cd": 0, "targeted": false, "radius": 0, "color": Color("2e2752"), "passive": true, "desc": "惯于夜里行猎，被动提升移速与攻速。", "effect": {"kind": "passive", "speed_mult": 1.06, "atkspeed_add": 0.12}},
	"li_yun_r": {"name": "黑天罩", "cd": 28, "targeted": false, "radius": 170, "color": Color("1b1638"), "desc": "青眼虎唤来夜幕，随身而行，持续伤害夜幕中的敌军。", "effect": {"kind": "black_rain", "follow": true, "dps_ranks": [16, 20, 24], "dur_ranks": [8, 10, 12], "dmg": 40, "dur": 10}},
	"jiao_ting_q": {"name": "撼山掌", "cd": 6, "targeted": true, "radius": 90, "color": Color("8a6a3a"), "desc": "没面目一掌拍裂大地，把落点敌军震飞推开，受 {v} 伤并眩晕。", "effect": {"kind": "knockback", "dmg": 42, "push": 120, "radius": 90, "stun": 0.8}},
	"jiao_ting_w": {"name": "滚石躯", "cd": 7, "targeted": true, "radius": 60, "color": Color("9c7a44"), "desc": "蜷身化作磐石滚撞而出，沿途撞击敌军 {v} 伤并迟滞。", "effect": {"kind": "charge", "dmg": 46, "windup": 0.4, "dist": 230, "width": 60, "slow": 0.55, "slow_dur": 2}},
	"jiao_ting_e": {"name": "磁牵手", "cd": 8, "targeted": true, "radius": 50, "color": Color("7a5a30"), "desc": "焦挺借巧劲将前方一线敌军拉向自己，造成 {v} 点伤害并使其眩晕。", "effect": {"kind": "pull", "dmg": 34, "len": 230, "width": 55, "pull_dist": 200, "stun": 0.8}},
	"jiao_ting_r": {"name": "附岩煞", "cd": 26, "targeted": false, "radius": 240, "color": Color("6a4a28"), "desc": "焦挺催动岩印，碎石绕身碾转，持续伤害身周的敌军。", "effect": {"kind": "black_rain", "follow": true, "dps_ranks": [22, 28, 34], "dur_ranks": [6, 7, 8], "dmg": 20, "dur": 7}},
	"shi_yong_q": {"name": "破晓旋", "cd": 7, "targeted": false, "radius": 110, "color": Color("ffc04a"), "desc": "石将军旋锤震晕身周敌军，造成 {v} 点伤害。随后短时间内普攻可吸血。", "effect": {"kind": "smite", "dmg": 44, "stun": 0.8, "self_lifesteal": 0.6, "self_lifesteal_dur": 3}},
	"shi_yong_w": {"name": "流光锤", "cd": 7, "targeted": true, "radius": 60, "color": Color("ffd87a"), "desc": "掷出流光巨锤贯穿一线，沿途敌军受 {v} 伤并迟滞。", "effect": {"kind": "line_nuke", "dmg": 48, "len": 240, "width": 70, "slow": 0.5, "slow_dur": 2}},
	"shi_yong_e": {"name": "辉耀身", "cd": 0, "targeted": false, "radius": 0, "color": Color("ffe6a0"), "passive": true, "desc": "石勇锤上辉光流转，普攻暴击率和暴击伤害提高，命中时吸血。", "effect": {"kind": "passive", "crit_chance": 0.1, "crit_mult": 1.6, "lifesteal": 0.3}},
	"shi_yong_r": {"name": "曦光降", "cd": 30, "targeted": false, "radius": 260, "color": Color("ffe27a"), "desc": "曦光普照战阵，范围友军大量回血并攻击大增，持续 {v} 秒。", "effect": {"kind": "rally", "heal": 120, "atk_mult": 1.4, "dur": 8}},
	"sun_xin_q": {"name": "雾矢", "cd": 5, "targeted": true, "radius": 50, "color": Color("4a6a8a"), "desc": "小尉迟射出一缕阴煞雾矢，命中敌军 {v} 伤并迟滞。", "effect": {"kind": "smite", "dmg": 46, "slow": 0.5, "slow_dur": 2}},
	"sun_xin_w": {"name": "幽护甲", "cd": 7, "targeted": false, "radius": 200, "color": Color("5a7aa0"), "desc": "为身周友军罩上幽冥护甲，吸收伤害，持续 {v} 秒。", "effect": {"kind": "shield", "shield": 200, "dur": 6, "allies": true, "radius": 200}},
	"sun_xin_e": {"name": "霜咒", "cd": 0, "targeted": false, "radius": 0, "color": Color("7a9ac0"), "passive": true, "desc": "孙新以霜咒加持兵刃，提升自身攻速，普攻命中时使敌军减速。", "effect": {"kind": "passive", "on_hit_slow": 0.6, "on_hit_slow_dur": 1.5, "atkspeed_add": 0.1}},
	"sun_xin_r": {"name": "借命时", "cd": 35, "targeted": false, "radius": 0, "color": Color("3a5a80"), "desc": "临危借命，自身罩上厚重亡魂之盾抵御重创，持续 {v} 秒。", "effect": {"kind": "shield", "shield": 260, "dur": 6}},
	"gu_dasao_q": {"name": "藤牢", "cd": 7, "targeted": true, "radius": 60, "color": Color("5aa050"), "desc": "顾大嫂催生一道荆藤墙阻路，墙体升起时对沿线敌军造成 {v} 点伤害并使其减速。", "effect": {"kind": "ice_wall", "dmg": 30, "range": 60, "len": 120, "dur": 4}},
	"gu_dasao_w": {"name": "踏青遁", "cd": 9, "targeted": true, "radius": 32, "color": Color("a0e8c0"), "desc": "借林莽掩护远遁至指定处，神出鬼没。", "effect": {"kind": "blink", "dist": 360, "dmg": 30.0}},
	"gu_dasao_e": {"name": "唤庄客", "cd": 9, "targeted": false, "radius": 80, "color": Color("70b860"), "desc": "唤出庄客喽兵助阵厮杀，持续 {v} 秒。", "effect": {"kind": "summon", "unit": "tiger_summon", "count": 2, "summon_kind": "treant", "hp": [220, 300, 380], "atk": [18, 24, 30], "dur": 25}},
	"gu_dasao_r": {"name": "天罚降", "cd": 28, "targeted": false, "radius": 0, "color": Color("3a7a40"), "desc": "号令天罚，全图敌军皆受 {v} 自然之力惩戒。", "effect": {"kind": "global_nuke", "dmg": 30, "heroes_only": false}},
	"zhang_qing_cai_q": {"name": "毒刺", "cd": 0, "targeted": false, "radius": 0, "color": Color("6a4fb0"), "passive": true, "desc": "菜园子箭头淬毒，平攻附带毒伤并使敌减速。", "effect": {"kind": "passive", "on_hit_dmg": 10, "on_hit_slow": 0.7, "on_hit_slow_dur": 2}},
	"zhang_qing_cai_w": {"name": "瘴毒风", "cd": 7, "targeted": true, "radius": 60, "color": Color("7a5fc0"), "desc": "放出一道瘴毒恶风贯穿敌阵，沿线 {v} 伤并大幅迟滞。", "effect": {"kind": "line_nuke", "dmg": 40, "len": 240, "width": 70, "slow": 0.5, "slow_dur": 3}},
	"zhang_qing_cai_e": {"name": "布毒桩", "cd": 11, "targeted": true, "radius": 220, "color": Color("5a3fa0"), "desc": "菜园子栽下毒桩，接连向射程内最近的敌军发射毒箭，命中时造成伤害并减速。", "effect": {"kind": "ward", "ward_mode": "poison", "ward_style": "poison", "ward_radius": 220, "pulse": 0.5, "dmg_ranks": [14, 20, 26], "slow": 0.5, "slow_dur": 1.5, "dur_ranks": [14, 16, 18]}},
	"zhang_qing_cai_r": {"name": "万毒爆", "cd": 30, "targeted": false, "radius": 300, "color": Color("4a2f90"), "desc": "菜园子引爆毒云，对周围敌军造成 {v} 点伤害。毒云留在原地，持续伤害其中的敌军。", "effect": {"kind": "smite", "dmg": 32, "dot_total": 120, "dot_dur": 8}},
	"sun_erniang_q": {"name": "寒锋灼", "cd": 0, "targeted": false, "radius": 0, "color": Color("9fd8ff"), "passive": true, "desc": "母夜叉飞刀凝寒，射程更远、命中附带冰焰灼伤。", "effect": {"kind": "passive", "range_add": 30, "on_hit_dmg": 12}},
	"sun_erniang_w": {"name": "碎冰镖", "cd": 7, "targeted": true, "radius": 110, "color": Color("8fd3ff"), "desc": "掷出寒镖击中目标四散碎裂，范围敌军 {v} 伤并迟滞。", "effect": {"kind": "smite", "dmg": 42, "slow": 0.55, "slow_dur": 2.5}},
	"sun_erniang_e": {"name": "寒衾护", "cd": 8, "targeted": false, "radius": 180, "color": Color("bfeaff"), "desc": "以寒衾裹护身周友军，结冰为盾吸收伤害，持续 {v} 秒。", "effect": {"kind": "shield", "shield": 180, "dur": 6, "allies": true, "radius": 180}},
	"sun_erniang_r": {"name": "彻骨咒", "cd": 32, "targeted": true, "radius": 200, "color": Color("6fc0ff"), "desc": "孙二娘在指定处降下彻骨冰咒，持续 {v} 秒。范围内的敌军被冻结，无法行动。", "effect": {"kind": "chrono", "dur": 4, "radius_ranks": [160, 180, 200]}},
	"wang_dingliu_q": {"name": "电缚", "cd": 6, "targeted": true, "radius": 50, "color": Color("8fd3ff"), "desc": "王定六放出电流，缠住落点周围的敌军，造成 {v} 点伤害并使其减速。", "effect": {"kind": "smite", "dmg": 44, "slow": 0.5, "slow_dur": 3}},
	"wang_dingliu_w": {"name": "磁场障", "cd": 8, "targeted": false, "radius": 200, "color": Color("7ac0ff"), "desc": "王定六激发磁力，使施放时身边的友军攻速大增，持续 {v} 秒。", "effect": {"kind": "atkspeed", "atkspeed": 1.6, "dur": 6, "allies": true, "radius": 200}},
	"wang_dingliu_e": {"name": "电魅", "cd": 7, "targeted": true, "radius": 80, "color": Color("9fe0ff"), "desc": "王定六引爆电魅，对指定区域内的敌军造成 {v} 点雷电伤害。", "effect": {"kind": "smite", "dmg": 48}},
	"wang_dingliu_r": {"name": "分身闪", "cd": 30, "targeted": false, "radius": 0, "color": Color("6fb0ff"), "desc": "迅捷如电分出一具镜像化身同战，持续 {v} 秒。", "effect": {"kind": "summon", "unit": "tiger_summon", "count": 1, "summon_kind": "clone", "copy_caster": true, "copy_mult": [0.6, 0.7, 0.8], "atk": [18, 22, 26], "dur": 16}},
	"yu_baosi_q": {"name": "卷虚", "cd": 7, "targeted": true, "radius": 90, "color": Color("6a4fb0"), "desc": "郁保四卷起旋涡，把沿线敌军拉向自己，造成 {v} 点伤害并使其眩晕。", "effect": {"kind": "pull", "dmg": 36, "len": 220, "width": 90, "pull_dist": 200, "stun": 0.8}},
	"yu_baosi_w": {"name": "离子壳", "cd": 8, "targeted": false, "radius": 90, "color": Color("8a6fd0"), "desc": "在身上罩一层灼能护壳，绕身旋转不断灼烧近敌，持续数秒。", "effect": {"kind": "orbit_axes", "dmg": 18, "slow": 0.7, "slow_dur": 1, "dur": 6, "tick": 0.5}},
	"yu_baosi_e": {"name": "疾涌", "cd": 7, "targeted": false, "radius": 160, "color": Color("a0e8c0"), "desc": "脚下迸发疾涌之力，身周友军移速骤升，持续 {v} 秒。", "effect": {"kind": "haste", "speed_mult": 1.45, "dur": 5}},
	"yu_baosi_r": {"name": "镜兵墙", "cd": 30, "targeted": true, "radius": 60, "color": Color("5a3fa0"), "desc": "郁保四竖旗列阵，镜兵墙升起时对沿线敌军造成 {v} 点伤害并使其减速，随后阻路数秒。", "effect": {"kind": "ice_wall", "dmg": 34, "range": 80, "len": 200, "dur": 5}},
	"bai_sheng_q": {"name": "弹丸连珠", "cd": 5, "targeted": true, "radius": 60, "color": Color("a0e8c0"), "desc": "白胜弹出一颗石子，首击造成 {v} 点伤害，弹射时伤害逐次递减，命中的敌军都会减速。", "effect": {"kind": "chain_nuke", "dmg": 30, "jumps": 4, "jump": 110, "falloff": 0.8, "slow": 0.6, "slow_dur": 2}},
	"bai_sheng_w": {"name": "蒙汗网阵", "cd": 8, "targeted": true, "radius": 130, "color": Color("6a4fb0"), "desc": "白胜撒下蒙汗药网，对范围内敌军造成 {v} 点伤害，使其眩晕 {v} 秒并减速。", "effect": {"kind": "smite", "dmg": 38, "stun": 1.3, "slow": 0.5, "slow_dur": 2}},
	"bai_sheng_e": {"name": "白日窜走", "cd": 10.0, "targeted": false, "radius": 100.0, "color": Color("ffd24a"), "passive": true, "desc": "白日鼠身轻足快，穿林越垄如履平地，平添移速与闪避，难被锁住。", "effect": {"kind": "passive", "speed_mult": 0.06, "evasion": 0.07}},
	"bai_sheng_r": {"name": "穿云一弹", "cd": 25, "targeted": true, "radius": 90, "color": Color("8fd3ff"), "desc": "白胜屏息蓄力，弹出一记贯穿长射，沿线洞穿敌阵造成 {v} 重伤并震慑减速。", "effect": {"kind": "line_nuke", "dmg": 120, "len": 420, "width": 70, "slow": 0.5, "slow_dur": 2.5}},
	"shi_qian_q": {"name": "飞檐走刃", "cd": 6, "targeted": true, "radius": 0, "color": Color("6a4fb0"), "desc": "时迁掷出系绳短刃划出一道暗径，沿线敌人受 {v} 伤并被绊索缠住 1.2 秒动弹不得（仍可反击）。", "effect": {"kind": "line_nuke", "dmg": 40, "len": 360, "width": 56, "root": 1.2}},
	"shi_qian_w": {"name": "孤影绝杀", "cd": 10.0, "targeted": false, "radius": 100.0, "color": Color("ff3322"), "passive": true, "desc": "鼓上蚤出刃夺血，普攻命中时造成额外伤害并吸血。", "effect": {"kind": "passive", "on_hit_dmg": 12, "lifesteal": 0.4}},
	"shi_qian_e": {"name": "化形散身", "cd": 11, "targeted": false, "radius": 0, "color": Color("9fd8ff"), "desc": "时迁隐身至多 {v} 秒，敌军无法锁定。普攻或施法会现形，破隐的普攻造成额外伤害。", "effect": {"kind": "invis", "dur": 7, "strike_bonus": 60}},
	"shi_qian_r": {"name": "百鬼夜行", "cd": 28, "targeted": false, "radius": 0, "color": Color("8fd3ff"), "desc": "时迁擂鼓，鬼刃同时袭向全图敌将，造成 {v} 点伤害并使其减速。", "effect": {"kind": "global_nuke", "dmg": 50, "heroes_only": true, "slow": 0.6, "slow_dur": 3}},
	"duan_jingzhu_q": {"name": "回风斩", "cd": 7, "targeted": true, "radius": 90, "color": Color("ff7a2a"), "desc": "策马挥刀掠阵，沿途敌军各受一次{v}点伤害并减速。", "effect": {"kind": "charge", "dmg": 55, "windup": 0.3, "dist": 280, "width": 80, "slow": 0.6, "slow_dur": 1.5}},
	"duan_jingzhu_w": {"name": "疾隼连击", "cd": 8, "targeted": false, "radius": 0, "color": Color("ffd24a"), "desc": "金毛犬刀势如隼扑食，短时间内提高自身攻速和攻击力。", "effect": {"kind": "atkspeed", "atkspeed": 1.6, "dur": 5, "self_atk": 1.4}},
	"duan_jingzhu_e": {"name": "牧马刀骨", "cd": 10.0, "targeted": false, "radius": 100.0, "color": Color("ff3322"), "passive": true, "desc": "牧马刀法提高普攻暴击率和暴击伤害，普攻骑兵时额外增伤。", "effect": {"kind": "passive", "crit_chance": 0.1, "crit_mult": 1.6, "bonus_cav": 0.2}},
	"duan_jingzhu_r": {"name": "舞刀绝阵", "cd": 26, "targeted": false, "radius": 150, "color": Color("ff7a2a"), "desc": "段景住纵马旋身舞刀成阵，刀光绕身不息，持续绞杀近旁众敌 {v} 并拖滞其步。", "effect": {"kind": "orbit_axes", "dmg": 30, "slow": 0.6, "slow_dur": 1, "dur": 5, "tick": 0.5}},
	# __ABILITY_GEN_ABIL_END__
}


# 科技升级（在建筑里研究，完成后给玩家全局加成；每项一次）
const TECHS := {
	"tech_weapon": {"name": "锻造·利刃", "cost_gold": 130, "cost_wood": 60, "time": 30.0,
		"desc": "常备军攻击 +20%（英雄除外）", "effect": {"atk_mult": 1.2}},
	"tech_armor": {"name": "甲胄·坚铠", "cost_gold": 100, "cost_wood": 110, "time": 30.0,
		"desc": "常备军生命 +25%（英雄除外）", "effect": {"hp_mult": 1.25}},
	"tech_gather": {"name": "精耕·钱粮", "cost_gold": 80, "cost_wood": 80, "time": 24.0,
		"desc": "采集效率 +30%", "effect": {"gather_mult": 1.3}},
	# 时代进阶（聚义厅研究，单向）：解锁后期单位/建筑并给全军加成
	"tech_age2": {"name": "聚义·壮大", "cost_gold": 200, "cost_wood": 120, "time": 40.0,
		"desc": "进「聚义」时代：解锁马军，全军生命 +10%（含英雄）；英雄/箭楼/集市在草莽时代已可用", "effect": {"advance_age": 2, "hp_mult": 1.1}},
	"tech_age3": {"name": "替天行道·鼎盛", "cost_gold": 350, "cost_wood": 220, "time": 55.0, "min_age": 2,
		"desc": "进「替天行道」时代：攻城作坊可训练投石车/撞车，全军攻击 +10%（含英雄）", "effect": {"advance_age": 3, "atk_mult": 1.1}},
}


static func get_unit(key: String) -> Dictionary:
	return UNITS.get(key, {})


# 内容包：把 res://content/units.json、abilities.json 合并进本场的 defs/abilities。
# 字段级覆盖（改某单位的 hp）或整条新增（加全新单位/技能）。无文件 = 不变（向后兼容）。
# 由 SagaBattle 在复制 _defs/_abilities 之后、spawn 之前调用一次。换皮/加内容无需改本表。
const CONTENT_DIR := "res://content"

static func apply_content_pack(defs: Dictionary, abilities: Dictionary) -> void:
	_merge_json(CONTENT_DIR + "/units.json", defs)
	_merge_json(CONTENT_DIR + "/abilities.json", abilities)

static func _merge_json(path: String, into: Dictionary) -> void:
	if not FileAccess.file_exists(path):
		return
	merge_into(into, JSON.parse_string(FileAccess.get_file_as_string(path)))

## 把 overrides 合并进 into（字段级覆盖 / 整条新增）。嵌套值深拷贝——
## 这样战斗里改 _defs 不会污染来源(如场景 JSON、内容包)。场景编辑器的单位/技能 override 也走它。
static func merge_into(into: Dictionary, overrides) -> void:
	if not (overrides is Dictionary):
		return
	for k in overrides:
		var v = overrides[k]
		if into.has(k) and into[k] is Dictionary and v is Dictionary:
			for f in v:
				var fv = v[f]
				into[k][f] = (fv.duplicate(true) if (fv is Dictionary or fv is Array) else fv)
		else:
			into[k] = (v.duplicate(true) if (v is Dictionary or v is Array) else v)


# 护甲值（defense）总表：每点 −约5% 普攻伤害。所有 64 个战斗单位/英雄均非 0（逐一审查定值，
# 镜像单位对称、boss 最硬 8、弓手/工人最脆 1）。未列入者按角色兜底（armor_for）。建筑/资源/非战斗=0。
const ARMOR := {
	"song_jiang": 6, "wu_yong": 4, "lin_chong": 7, "hua_rong": 5, "liang_dao": 3, "liang_qiang": 3,
	"liang_gong": 1, "guan_dao": 3, "guan_gong": 1, "guan_qi": 4, "gao_qiu": 8, "tiger_summon": 3,
	"dragon_summon": 2, "chao_gai": 6, "gongsun_sheng": 4, "liu_tang": 5, "ruan_brother": 2, "bai_sheng": 1,
	"yang_zhi": 7, "yu_hou": 2, "jun_han": 2, "li_kui": 6, "dai_zong": 4, "zhang_shun": 4,
	"yan_shun": 4, "guan_zhanzi": 2, "siege_cata": 1, "siege_ram": 5, "guan_laozi": 2, "cai_jiu": 5, "shi_xiu": 5,
	"zhu_long": 6, "zhu_hu": 6, "zhu_biao": 4, "luan_tingyu": 7, "zhu_zhaofeng": 4, "hu_sanniang": 5,
	"zhu_keke": 2, "zhu_gong": 1, "zhu_qi": 4, "lian_huan_ma": 5, "gou_lian": 3, "xu_ning": 5,
	"hu_yanzhuo": 8, "tang_long": 3, "han_tao": 5, "peng_qi": 5, "guan_zhanchuan": 2, "guan_jingqi": 4,
	"lu_zhishen": 7, "dong_chao": 3, "xue_ba": 3, "lu_qian": 4, "gong_ren": 2, "wu_song": 6,
	"shi_en": 4, "jiang_menshen": 8, "jiang_thug": 2, "zhang_tuanlian": 5, "zhang_qing": 6, "gong_wang": 5,
	"ding_desun": 4, "shi_wengong": 8, "lou_luo": 1, "liang_ma": 4,
	# 驻守战新增·兵种 + 官军大将
	"guan_musket": 2, "guan_bomber": 2, "war_elephant": 8, "camel_rider": 4,
	"wang_huan": 8, "xu_jing": 7, "wang_wende": 7, "mei_zhan": 7, "zhang_kai": 5,
	"yang_wen": 7, "li_congji": 7, "xiang_yuanzhen": 5, "jing_zhong": 7, "duan_pengju": 7,
	"tong_guan": 8, "ling_zhen": 4, "wei_dingguo": 5, "shan_tinggui": 6, "wen_da": 8,
}


## 取单位护甲：def 内显式 defense 优先 → ARMOR 表 → 按角色兜底（保证战斗单位非 0）。
static func armor_for(key: String, def: Dictionary) -> float:
	if def.has("defense"):
		return float(def["defense"])
	if ARMOR.has(key):
		return float(ARMOR[key])
	if bool(def.get("building", false)) or bool(def.get("is_resource", false)) \
			or bool(def.get("noncombat", false)) or bool(def.get("captive", false)) or bool(def.get("objective", false)):
		return 0.0
	if float(def.get("atk", 0)) <= 0.0:
		return 0.0
	if bool(def.get("hero", false)):
		return 5.0
	if bool(def.get("cavalry", false)):
		return 4.0
	if bool(def.get("ranged", false)):
		return 1.0
	if float(def.get("bonus_cav", 1.0)) > 1.0:
		return 3.0
	return 3.0


## 技能说明按当前等级缩放主数值：把描述里的 {v} 占位符替换为 base*(0.6+0.4*rank)
## ——与 SagaBattle._do_ability 的 sc 一致（伤害/回血随技能等级放大）。rank<=0 按 1 级预览。
static func _fmt_num(v: float) -> String:
	# 保留 1.25 倍攻速、0.55 秒眩晕和 82.5% 继承等实际值。
	return String.num(v, 3).trim_suffix(".0")


static func _pick_rank(arr: Array, rank: int) -> float:
	if arr.is_empty():
		return 0.0
	return float(arr[clampi(rank - 1, 0, arr.size() - 1)])


## 原生被动按闯关普通档折算一次。主动加攻和自编战局指定的增量仍取原值。
static func passive_attack(aid:String,eff:Dictionary)->float:
	var amount:=float(eff.get("atk_add",0.))
	var native:Dictionary=ABILITIES.get(aid,{})
	if not native.get("passive",false) or amount!=float(native.effect.get("atk_add",0.)):return amount
	return HeroTraits.FLAT_ATTACK.get(aid,amount*HeroTraits.FLAT_SCALE)

static func passive_bash_duration(aid:String,eff:Dictionary,rank:int)->float:
	var base:=float(eff.get("bash_dur",.6))
	if aid=="lu_zhishen_e" and base==float(ABILITIES.lu_zhishen_e.effect.bash_dur):
		return base+.2*(clampi(rank,1,3)-1)
	return base

## 自编战局修改过暴击数值时，仍按编辑器中的加成计算和显示。
static func native_critical(aid:String,eff:Dictionary)->bool:
	if not HeroTraits.CRITICAL.has(aid):return false
	var base:Dictionary=ABILITIES[aid].effect
	return eff.get("crit_chance")==base.get("crit_chance") and eff.get("crit_mult")==base.get("crit_mult")

static func ability_desc(aid: String, rank: int, local: Dictionary = {}) -> String:
	var ad: Dictionary = local if not local.is_empty() else ABILITIES.get(aid, {})
	var raw_desc := String(ad.get("desc", ""))
	var desc := Localize.text(raw_desc)
	if desc.find("{v}") == -1:
		return desc
	var eff: Dictionary = ad.get("effect", {})
	var kind := String(eff.get("kind", ""))
	var r := maxi(rank, 1)
	var sc := 0.6 + 0.4 * float(r)
	if aid in ["lin_predator","song_lead"] and kind=="passive":
		return desc.replace("{v}",_l3p(passive_attack(aid,eff)))
	# 双占位符技能（如张横 W 的伤害和眩晕）：8 语顺序均为 1=伤害、2=控制秒数。
	if desc.count("{v}") >= 2 and eff.has("dmg"):
		var first_val := _fmt_num(float(eff["dmg"]) * sc)
		var sec_raw := float(eff.get("stun", eff.get("root", eff.get("dur", 0.0))))
		var i1 := desc.find("{v}")
		desc = desc.substr(0, i1) + first_val + desc.substr(i1 + 3)
		return desc.replace("{v}", _fmt_num(sec_raw))
	# 文本显式指向时长/倍率/移速百分比时，展示对应真实数值而非 dmg/heal。
	if "{v}秒" in raw_desc or "{v} 秒" in raw_desc:
		var dur_v := float(eff.get("stun", 0.0))
		if dur_v <= 0.0:
			dur_v = float(eff.get("root", 0.0))
		if dur_v <= 0.0:
			dur_v = float(eff.get("def_down_dur", 0.0))
		if dur_v <= 0.0:
			dur_v = float(eff.get("dur", 0.0))
		if dur_v > 0.0:
			return desc.replace("{v}", _fmt_num(dur_v))
	if "{v} 时" in raw_desc:
		var chrono_dur := float(eff.get("dur", 0.0))
		if chrono_dur > 0.0:
			return desc.replace("{v}", _fmt_num(chrono_dur) + "s")
	if "{v} 倍" in raw_desc and float(eff.get("self_atk", 0.0)) > 0.0:
		return desc.replace("{v}", _fmt_num(float(eff["self_atk"])))
	if "{v} 移速" in raw_desc:
		if float(eff.get("speed_mult", 0.0)) > 1.0:
			return desc.replace("{v}", "+%d%%" % int(round((float(eff["speed_mult"]) - 1.0) * 100.0)))
		if float(eff.get("slow", 0.0)) > 0.0:
			return desc.replace("{v}", "%d%%" % int(round(float(eff["slow"]) * 100.0)))
	# 持续场的结算以每秒伤害为先。没有每秒字段的旧技能仍显示整段累计伤害。
	if kind in ["fire_dot", "black_rain"]:
		if eff.has("dps_ranks"):
			return desc.replace("{v}", _fmt_num(_pick_rank(eff["dps_ranks"], r)))
		if eff.has("dps"):
			return desc.replace("{v}", _fmt_num(float(eff["dps"])))
	# 主数值：伤害/治疗，其次护盾/攻强/炮台/召唤/被动真实效果。
	var base := float(eff.get("dmg", eff.get("heal", 0.0)))
	if base > 0.0:
		return desc.replace("{v}", _fmt_num(base * sc))
	match kind:
		"shield":
			base = float(eff.get("shield", 0.0)) * sc
		"self_buff":
			base = float(eff.get("atk_add", 0.0)) * sc
		"ward":
			base = _pick_rank(eff.get("dmg_ranks", []), r) if eff.has("dmg_ranks") else float(eff.get("dmg", 0.0))
		"summon":
			base = _pick_rank(eff.get("atk", []), r) if eff.get("atk") is Array else float(eff.get("dur", 0.0))
		"passive":
			var scale := 1.0 if "每级" in raw_desc else float(r)
			if eff.has("tide_bonus"):
				base = float(eff.tide_bonus) * r
				desc = desc.replace("{angle}", _fmt_num(eff.tide_angle)).replace("{range}", _fmt_num(eff.tide_reach / 16.0))
			elif float(eff.get("on_hit_dmg", 0.0)) > 0.0:
				base = float(eff["on_hit_dmg"]) * scale
			elif float(eff.get("hp_add", 0.0)) > 0.0:
				base = float(eff["hp_add"]) * scale
			elif float(eff.get("atk_add", 0.0)) > 0.0:
				base = passive_attack(aid,eff) * scale
			elif float(eff.get("regen", 0.0)) > 0.0:
				base = float(eff["regen"]) * scale
		_:
			base = float(eff.get("dur", 0.0)) if not ("伤" in raw_desc) else 0.0
	return desc.replace("{v}", _fmt_num(base))


## 图鉴用：技能 1/2/3 级主数值速览。主动伤害/回血 ×(0.6+0.4·级)；被动加成 ×级；特殊字段单列。
static func _rank_numbers(values: Array, factor := 1.0, offset := 0.0) -> String:
	var parts := PackedStringArray()
	for value in values:
		parts.append(_fmt_num((float(value) - offset) * factor))
	return "/".join(parts)


static func _l3a(base: float) -> String:   # 主动：×1.0 / ×1.4 / ×1.8
	return "%s/%s/%s" % [_fmt_num(base), _fmt_num(base * 1.4), _fmt_num(base * 1.8)]


static func _l3p(base: float) -> String:   # 被动：×1 / ×2 / ×3
	return "%s/%s/%s" % [_fmt_num(base), _fmt_num(base * 2.0), _fmt_num(base * 3.0)]


## 这些字段与单位的常驻属性重建、命中判定同源。暴击字段为额外加成。
static func _passive_modifiers(eff: Dictionary,aid: String="") -> String:
	var stats := PackedStringArray()
	if eff.has("atkspeed_add"):
		stats.append(Localize.format_text("攻速+%s%%", _l3p(float(eff.atkspeed_add) * 100.)))
	if eff.has("speed_mult"):
		var speed := float(eff.speed_mult)
		stats.append(Localize.format_text("移速+%s%%", _l3p((speed - 1. if speed >= 1. else speed) * 100.)))
	if eff.has("crit_chance"):
		stats.append(Localize.format_text("暴击率+%s%%", _l3p(float(eff.crit_chance) * 100.)))
	if eff.has("crit_mult"):
		stats.append(Localize.format_text("暴击倍率+%s", _l3p(float(eff.crit_mult))))
	if eff.has("evasion"):
		stats.append(Localize.format_text("闪避+%s%%", _l3p(float(eff.evasion) * 100.)))
	if eff.has("on_hit_dmg"):
		stats.append(Localize.format_text("命中附伤 %s", _l3p(float(eff.on_hit_dmg))))
	if eff.has("on_hit_slow"):
		stats.append(Localize.format_text("命中减速 %s%% · %ss", [_fmt_num((1. - float(eff.on_hit_slow)) * 100.), _fmt_num(float(eff.get("on_hit_slow_dur", 1.)))]))
	if eff.has("bash_chance"):
		var duration:=_fmt_num(passive_bash_duration(aid,eff,1))
		if passive_bash_duration(aid,eff,3)!=passive_bash_duration(aid,eff,1):
			duration+="/"+_fmt_num(passive_bash_duration(aid,eff,2))+"/"+_fmt_num(passive_bash_duration(aid,eff,3))
		stats.append(Localize.format_text("击晕概率 %s%% · %ss", [_fmt_num(float(eff.bash_chance) * 100.), duration]))
	if eff.has("speed_aura_ranks"):
		stats.append(Localize.format_text("移速光环+%s%%", _rank_numbers(eff.speed_aura_ranks, 100., 1.)))
	if eff.has("active_heal_ranks"):
		stats.append(Localize.format_text("主动回血 %s", _rank_numbers(eff.active_heal_ranks)))
	return "　".join(stats)


static func ability_levels(aid: String, local: Dictionary = {}) -> String:
	var ad: Dictionary = local if not local.is_empty() else ABILITIES.get(aid, {})
	if ad.is_empty():
		return ""
	var eff: Dictionary = ad.get("effect", {})
	if eff.has("tide_bonus"):
		return Localize.format_text("攻+%s　", _l3p(eff.tide_bonus)) + Localize.text("冷却") + " " + _rank_numbers(ad.get("cd_ranks", [ad.cd])) + " s"
	var kind := String(eff.get("kind", ""))
	var extra := ""
	if eff.has("dot_total"):
		extra += Localize.format_text("　续 %ss 共 %s", [_fmt_num(eff.get("dot_dur", 3.0)), _l3a(float(eff["dot_total"]))])
	if eff.has("def_down"):
		var dd = eff["def_down"]
		extra += (Localize.format_text("　削甲 %d/%d/%d", [int(dd[0]), int(dd[1]), int(dd[2])])) if (dd is Array and (dd as Array).size() >= 3) else (Localize.format_text("　削甲 %d", int(dd)))
	if eff.has("blind"):
		extra += Localize.format_text("　致盲 %ss(攻击必失)", _fmt_num(eff["blind"]))
	if float(eff.get("silence", 0.0)) > 0.0:
		extra += Localize.format_text("　噤声 %ss(禁敌施法)", _fmt_num(eff["silence"]))
	if float(eff.get("amp", 0.0)) > 0.0:
		extra += Localize.format_text("　易伤 +%d%%/%ss", [roundi(float(eff["amp"]) * 100.0), int(float(eff.get("amp_dur", 6.0)))])
	if float(eff.get("root", 0.0)) > 0.0:
		extra += Localize.format_text("　缠绕 %ss(定身可反击)", _fmt_num(eff["root"]))
	if float(eff.get("disarm", 0.0)) > 0.0:
		extra += Localize.format_text("　缴械 %ss(不能普攻)", _fmt_num(eff["disarm"]))
	if float(eff.get("taunt", 0.0)) > 0.0:
		extra += Localize.format_text("　嘲讽 %ss(强制攻击自己)", _fmt_num(eff["taunt"]))
	if String(eff.get("dispel", "")) == "buffs":
		extra += Localize.text("　驱散(清敌增益)")
	elif String(eff.get("dispel", "")) == "debuffs":
		extra += Localize.text("　净化(解友减益)")
	if float(eff.get("hex", 0.0)) > 0.0:
		extra += Localize.format_text("　变形 %ss(沉默+缴械+减速)", _fmt_num(eff["hex"]))
	match kind:
		"bolt":
			var _bl := Localize.text("直线弹(可躲)") if (eff.has("homing") and not bool(eff["homing"])) else Localize.text("单体追踪弹")
			return "%s %s%s" % [_bl, _l3a(float(eff.get("dmg", 0.0))), extra]
		"channel":
			var _ct := int(float(eff.get("dur", 3.0)) / maxf(0.1, float(eff.get("tick", 0.5))))
			return Localize.format_text("引导%ss·每%ss轰一轮 %s（约%d轮）%s", [_fmt_num(eff.get("dur", 3.0)), _fmt_num(eff.get("tick", 0.5)), _l3a(float(eff.get("dmg", 0.0))), _ct, extra])
		"invis":
			var _ib := float(eff.get("strike_bonus", 0.0))
			var _isb := (Localize.format_text("　破隐首击+%s", _l3a(_ib))) if _ib > 0.0 else ""
			return Localize.format_text("隐身%ss(不可被索敌/指向·出手即现形)%s%s", [_fmt_num(eff.get("dur", 8.0)), _isb, extra])
		"transform":
			var fm: Dictionary = eff.get("form", {})
			var fps := PackedStringArray()
			if fm.has("atk_mult"): fps.append(Localize.format_text("攻×%.2f", float(fm["atk_mult"])))
			if fm.has("hp_mult"): fps.append(Localize.format_text("血×%.2f", float(fm["hp_mult"])))
			if fm.has("atk_cd_mult"): fps.append(Localize.format_text("攻速×%.2f", (1.0 / maxf(0.1, float(fm["atk_cd_mult"])))))
			if fm.has("speed_mult"): fps.append(Localize.format_text("移速×%.2f", float(fm["speed_mult"])))
			return Localize.format_text("变身%ss·%s（到期还原）%s", [_fmt_num(eff.get("dur", 15.0)), " ".join(fps), extra])
		"hook":
			return Localize.format_text("钩中拖回·伤 %s　钩程 %d%s", [_l3a(float(eff.get("dmg", 0.0))), int(float(eff.get("len", 300.0))), extra])
		"swap":
			var sw := Localize.text("与目标瞬间换位(敌我皆可点)")
			if float(eff.get("dmg", 0.0)) > 0.0:
				sw += Localize.format_text("　换敌伤 %s", _l3a(float(eff["dmg"])))
			return sw + extra
		"passive":
			var ps := ""
			if float(eff.get("atk_add", 0.0)) > 0.0: ps += Localize.format_text("攻+%s　", _l3p(passive_attack(aid,eff)))
			if float(eff.get("hp_add", 0.0)) > 0.0: ps += Localize.format_text("血+%s　", _l3p(float(eff["hp_add"])))
			if float(eff.get("range_add", 0.0)) > 0.0: ps += Localize.format_text("射程+%s　", _l3p(float(eff["range_add"])))
			if float(eff.get("regen", 0.0)) > 0.0: ps += Localize.format_text("回血+%s/s　", _l3p(float(eff["regen"])))
			if float(eff.get("bonus_cav", 0.0)) > 0.0: ps += Localize.format_text("克骑加成+%.1f/%.1f/%.1f　", [float(eff["bonus_cav"]), float(eff["bonus_cav"]) * 2.0, float(eff["bonus_cav"]) * 3.0])
			if float(eff.get("lifesteal", 0.0)) > 0.0: ps += Localize.format_text("吸血%d%%(固定)　", roundi(float(eff["lifesteal"]) * 100.0))
			var fr: Array = eff.get("cav_ls_frac_ranks", [])
			if fr.size() == 3:
				ps += Localize.format_text("打骑%d%%几率吸血%d/%d/%d%%", [int(float(eff.get("cav_ls_chance", 0.0)) * 100.0), roundi(float(fr[0]) * 100.0), roundi(float(fr[1]) * 100.0), roundi(float(fr[2]) * 100.0)])
			if bool(eff.get("lin_spear", false)):
				var lb: Array = eff.get("bonus_ranks", [35, 55, 75])
				var lh: Array = eff.get("heal_frac_ranks", [0.35, 0.45, 0.55])
				ps += Localize.format_text("同目标3层触发+%d/%d/%d伤·按实际伤害回%d/%d/%d%%·骑兵每击2层　", [
					int(lb[0]), int(lb[1]), int(lb[2]), roundi(float(lh[0]) * 100.0), roundi(float(lh[1]) * 100.0), roundi(float(lh[2]) * 100.0)])
			var apr2: Array = eff.get("aura_power_ranks", [])
			if apr2.size() == 3:
				ps += Localize.format_text("攻击光环×%.2f/%.2f/%.2f　", [float(apr2[0]), float(apr2[1]), float(apr2[2])])
			if native_critical(aid,eff):
				ps+=HeroTraits.critical_text(aid)+"　"
				eff=eff.duplicate()
				eff.erase("crit_chance")
				eff.erase("crit_mult")
			var bonus := _passive_modifiers(eff,aid)
			if not bonus.is_empty():
				ps = ps.rstrip("　") + ("　" if not ps.is_empty() else "") + bonus
			return ps.rstrip("　").strip_edges()
		"slow_aura":
			var b := float(eff.get("slow", 0.1))
			return Localize.format_text("敌移速 −%d/−%d/−%d%%", [roundi(b * 100.0), roundi(b * 200.0), roundi(b * 300.0)])
		"rally":
			var heal := float(eff.get("heal", 0.))
			var duration := _fmt_num(float(eff.get("dur", 8.)))
			var mults := _rank_numbers(eff.get("atk_mult_ranks", [eff.get("atk_mult", 1.)]))
			var life := _fmt_num(heal) if aid == "mengzhou_breath" else _l3a(heal)
			return Localize.format_text("回血 %s · 攻×%s · %ss", [life, mults, duration])
		"shield":
			var pattern := "友军护盾 %s · %ss%s" if eff.get("allies", false) else "自身护盾 %s · %ss%s"
			return Localize.format_text(pattern, [_l3a(float(eff.get("shield", 100.))), _fmt_num(float(eff.get("dur", 8.))), extra])
		"atkspeed":
			var buffs := PackedStringArray()
			var title := "友军攻速×%s" if eff.get("allies", false) else "自身攻速×%s"
			buffs.append(Localize.format_text(title, _fmt_num(float(eff.get("atkspeed", 1.5)))))
			if eff.has("speed_mult"):
				buffs.append(Localize.format_text("移速×%.2f", float(eff.speed_mult)))
			if eff.has("self_atk"):
				buffs.append(Localize.format_text("自身攻击×%s", _fmt_num(float(eff.self_atk))))
			buffs.append(_fmt_num(float(eff.get("dur", 6.))) + "s")
			return " · ".join(buffs)
		"path":
			return Localize.text("旧招 · 标记山路")
		"hua_pin_target":
			return Localize.format_text("伤害 %s · 定身 %ss · 锁定%d箭",
				[_rank_numbers(eff.dmg_ranks), _rank_numbers(eff.root_ranks), int(eff.lock_shots)])
		"hua_snipe":
			return Localize.format_text("对敌将按最大生命计伤 %s%% · 每秒再伤%s%% · %ss",
				[_rank_numbers(eff.hero_burst_ranks, 100.), _rank_numbers(eff.hero_dot_ranks, 100.), _fmt_num(float(eff.dot_dur))])
		"blink_shot":
			return Localize.format_text("闪避+%s%% · 移速+%s%% · %ss",
				[_rank_numbers(eff.evasion_ranks, 100.), _rank_numbers(eff.move_ranks, 100., 1.), _fmt_num(float(eff.buff_dur))])
		"haste":
			return Localize.format_text("移速+%d%% / %ss(固定)", [int(round((float(eff.get("speed_mult", 1.0)) - 1.0) * 100.0)), _fmt_num(eff.get("dur", 7.0))])
		"debuff":
			return Localize.format_text("减速%d%%+降攻 / %ss(固定)", [roundi((1.0 - float(eff.get("slow", 1.0))) * 100.0), _fmt_num(float(eff.get("dur", 0.0)))])
		"line_nuke":
			if bool(eff.get("lin_break", false)):
				var ld: Array = eff.get("dmg_ranks", [45, 65, 85])
				var lp: Array = eff.get("push_ranks", [60, 80, 100])
				var la: Array = eff.get("def_down_ranks", [2, 4, 6])
				return Localize.format_text("伤%d/%d/%d·线长%d宽%d·普通兵推%d/%d/%d·骑兵/武将削甲%d/%d/%d", [
					int(ld[0]), int(ld[1]), int(ld[2]), int(eff.get("len", 300)), int(eff.get("width", 72)),
					int(lp[0]), int(lp[1]), int(lp[2]), int(la[0]), int(la[1]), int(la[2])])
			return Localize.format_text("贯穿伤害 %s%s", [_l3a(float(eff.get("dmg", 0.0))), extra])
		"chrono":
			if eff.has("radius_ranks"):
				var rr: Array = eff["radius_ranks"]
				return Localize.format_text("眩晕区域 %ss · 范围 %d/%d/%d", [_fmt_num(eff.get("dur", 10.0)), int(rr[0]), int(rr[1]), int(rr[2])])
			return Localize.format_text("眩晕区域 %ss", _fmt_num(eff.get("dur", 10.0)))
		"lin_guard":
			var lr: Array = eff.get("reduction_ranks", [0.35, 0.45, 0.55])
			var lcd: Array = eff.get("counter_dmg_ranks", [55, 80, 105])
			var ls: Array = eff.get("counter_stun_ranks", [1.0, 1.3, 1.6])
			return Localize.format_text("架枪%ss·减伤%d/%d/%d%%·首次近身反刺%d/%d/%d伤·晕%s/%s/%ss", [
				_fmt_num(eff.get("dur", 2.0)), roundi(float(lr[0]) * 100.0), roundi(float(lr[1]) * 100.0), roundi(float(lr[2]) * 100.0),
				int(lcd[0]), int(lcd[1]), int(lcd[2]), _fmt_num(ls[0]), _fmt_num(ls[1]), _fmt_num(ls[2])])
		"lin_duel":
			var ldu: Array = eff.get("dur_ranks", [5, 6, 7])
			var ldr: Array = eff.get("reduction_ranks", [0.30, 0.40, 0.50])
			var las: Array = eff.get("atkspeed_ranks", [1.40, 1.60, 1.80])
			var lhp: Array = eff.get("heal_pct_ranks", [0.30, 0.40, 0.50])
			return Localize.format_text("只点敌将·%d范围·%d/%d/%ds·减伤%d/%d/%d%%·攻速+%d/%d/%d%%·阵亡回%d/%d/%d%%并刷新Q/W", [
				int(eff.get("cast_range", 520)), int(ldu[0]), int(ldu[1]), int(ldu[2]),
				roundi(float(ldr[0]) * 100.0), roundi(float(ldr[1]) * 100.0), roundi(float(ldr[2]) * 100.0),
				roundi((float(las[0]) - 1.0) * 100.0), roundi((float(las[1]) - 1.0) * 100.0), roundi((float(las[2]) - 1.0) * 100.0),
				roundi(float(lhp[0]) * 100.0), roundi(float(lhp[1]) * 100.0), roundi(float(lhp[2]) * 100.0)])
		"self_buff":
			var boost := float(eff.get("atk_add", 0.))
			var drain := float(eff.get("lifesteal", 1.))
			var dur := _fmt_num(float(eff.get("dur", 5.)))
			if drain <= 0.:
				return Localize.format_text("攻击+%s · %ss", [_l3a(boost), dur])
			if boost <= 0.:
				return Localize.format_text("普攻吸血 %s%% · %ss", [_fmt_num(drain * 100.), dur])
			return Localize.format_text("攻+%s　吸血%d%%/%ss(固定)", [_l3a(boost), roundi(drain * 100.), dur])
		"orbit_axes":
			var orbit_text := Localize.format_text("每跳 %s ×%ss", [_l3a(float(eff.get("dmg", 0.0))), _fmt_num(eff.get("dur", 3.0))])
			if float(eff.get("self_reduction", 0.0)) > 0.0:
				orbit_text += Localize.format_text("·减伤%d%%/%ss", [roundi(float(eff["self_reduction"]) * 100.0),
					_fmt_num(eff.get("self_reduction_dur", eff.get("dur", 3.0)))])
			return orbit_text
		"drag":
			return Localize.format_text("伤害 %s · 近水时尝试向水边拖拽", _l3a(float(eff.get("dmg", 0.0))))
		"fire_dot", "black_rain":
			# 每秒伤害(dps 固定 / dps_ranks 随等级) · 持续(dur_ranks 随等级)
			var dps_s := ""
			if eff.has("dps_ranks"):
				var dr: Array = eff["dps_ranks"]
				dps_s = "%d/%d/%d" % [int(dr[0]), int(dr[1]), int(dr[2])]
			elif eff.has("dps"):
				dps_s = "%d" % int(float(eff["dps"]))
			if dps_s != "":
				var dur_s := Localize.format_text("%ss(固定)", _fmt_num(eff.get("dur", 5.0)))
				if eff.has("dur_ranks"):
					var du: Array = eff["dur_ranks"]
					dur_s = _rank_numbers(du) + "s"
				return Localize.format_text("每秒 %s · 持续 %s", [dps_s, dur_s])
			return Localize.format_text("%ss累计 %s", [_fmt_num(eff.get("dur", 5.0)), _l3a(float(eff.get("dmg", 0.0)))])
		"ice_wall":
			var iw_dmg := _l3a(float(eff.get("dmg", 0.0)))
			if eff.has("dmg_ranks"):
				var idr: Array = eff["dmg_ranks"]
				iw_dmg = "%d/%d/%d" % [int(idr[0]), int(idr[1]), int(idr[2])]
			var iw_dur := "%ss" % _fmt_num(eff.get("dur", 5.0))
			if eff.has("dur_ranks"):
				var idu: Array = eff["dur_ranks"]
				iw_dur = _rank_numbers(idu) + "s"
			return Localize.format_text("墙伤 %s　阻挡%s%s", [iw_dmg, iw_dur, extra])
		"beast_stampede":
			var bd: Array = eff.get("dmg_ranks", [0, 0, 0])
			var bp: Array = eff.get("push_ranks", [0, 0, 0])
			return Localize.format_text("伤害%d/%d/%d·推退%d/%d/%d·减速%d%%", [int(bd[0]), int(bd[1]), int(bd[2]),
				int(bp[0]), int(bp[1]), int(bp[2]), int(round((1.0 - float(eff.get("slow", 1.0))) * 100.0))])
		"weapon_toggle":
			return Localize.text("切近战/远程·近战吸血/击 20-40/30-50/40-60%")
		"drunk_buff":
			var lo: Array = eff.get("lo", [0.9, 0.7, 0.7])
			var hi: Array = eff.get("hi", [1.3, 1.5, 1.8])
			return Localize.format_text("移/攻速随机 ×%.1f~%.1f / ×%.1f~%.1f / ×%.1f~%.1f　%ss", [float(lo[0]), float(hi[0]), float(lo[1]), float(hi[1]), float(lo[2]), float(hi[2]), _fmt_num(eff.get("dur", 30.0))])
		"drunk_god":
			var bo: Array = eff.get("bonus", [10.0, 20.0, 30.0])
			var gd: Array = eff.get("dur_ranks", [eff.get("dur", 20.0), eff.get("dur", 20.0), eff.get("dur", 20.0)])
			var gc: Array = eff.get("cleave_ranks", [0.0, 0.0, 0.0])
			return Localize.format_text("被动分裂%d/%d/%d%%·主动物免%s/%s/%ss·每击+%d/%d/%d攻(最多%d层)·结束挡伤50%%转血", [
				roundi(float(gc[0]) * 100.0), roundi(float(gc[1]) * 100.0), roundi(float(gc[2]) * 100.0),
				_fmt_num(gd[0]), _fmt_num(gd[1]), _fmt_num(gd[2]), int(bo[0]), int(bo[1]), int(bo[2]), int(eff.get("max_stacks", 5))])
		"summon":
			if bool(eff.get("copy_caster", false)):
				var mtxt := Localize.text("血/攻同本体")
				if eff.has("copy_hp_mult") or eff.has("copy_atk_mult"):
					var hm: Array = eff.get("copy_hp_mult", [1.0, 1.0, 1.0])
					var am: Array = eff.get("copy_atk_mult", [1.0, 1.0, 1.0])
					mtxt = Localize.format_text("本体生命的%s%% · 攻击的%s%%", [_rank_numbers(hm, 100.), _rank_numbers(am, 100.)])
				elif eff.has("copy_mult"):
					var cm: Array = eff["copy_mult"]
					mtxt = Localize.format_text("血/攻=本体%d/%d/%d%%", [roundi(float(cm[0]) * 100.0), roundi(float(cm[1]) * 100.0), roundi(float(cm[2]) * 100.0)])
				var dtxt := "%ds" % int(float(eff.get("dur", 10.0)))
				if eff.has("dur_ranks"):
					var dr: Array = eff["dur_ranks"]
					dtxt = _rank_numbers(dr) + "s"
				return Localize.format_text("召%d只·%s·持续%s", [int(eff.get("count", 1)), mtxt, dtxt])
			var hp: Array = eff.get("hp", [])
			var atk: Array = eff.get("atk", [])
			var hs := ""
			for x in hp: hs += ("/" if hs != "" else "") + str(int(x))
			var ats := ""
			for x in atk: ats += ("/" if ats != "" else "") + str(int(x))
			return Localize.format_text("召%d只·血%s·攻%s", [int(eff.get("count", 1)), hs, ats])
		"ward":
			var _mode := String(eff.get("ward_mode", "attack"))
			var _durw := _fmt_num(eff.get("ward_dur", 8.0))
			if eff.has("dur_ranks"):
				var _drw: Array = eff["dur_ranks"]
				_durw = _rank_numbers(_drw)
			if _mode == "banner":
				var _hrr: Array = eff.get("hero_reduction_ranks", [0.2, 0.3, 0.4])
				var _trr: Array = eff.get("troop_reduction_ranks", [0.5, 0.65, 0.8])
				var _bhr: Array = eff.get("heal_ranks", [20.0, 25.0, 30.0])
				var _bar: Array = eff.get("atkspeed_ranks", [1.5, 1.7, 1.9])
				return Localize.format_text("2点充能/%s秒回1点·英雄减伤%d/%d/%d%%·兵/召减伤%d/%d/%d%%·忠回%d/%d/%d/s·义攻速+%d/%d/%d%%·存%ss", [
					_fmt_num(ad.charge_recovery),
					roundi(float(_hrr[0]) * 100.0), roundi(float(_hrr[1]) * 100.0), roundi(float(_hrr[2]) * 100.0),
					roundi(float(_trr[0]) * 100.0), roundi(float(_trr[1]) * 100.0), roundi(float(_trr[2]) * 100.0),
					int(_bhr[0]), int(_bhr[1]), int(_bhr[2]),
					roundi((float(_bar[0]) - 1.0) * 100.0), roundi((float(_bar[1]) - 1.0) * 100.0), roundi((float(_bar[2]) - 1.0) * 100.0), _durw])
			if _mode == "heal":
				var _hs := str(int(float(eff.get("heal", 0.0))))
				if eff.has("heal_ranks"):
					var _hr: Array = eff["heal_ranks"]
					_hs = "%d/%d/%d" % [int(_hr[0]), int(_hr[1]), int(_hr[2])]
				return Localize.format_text("立桩·每%ss回血%s · 范围%d · 存%ss", [_fmt_num(eff.get("pulse", 1.0)), _hs, int(eff.get("ward_radius", 200)), _durw])
			var _ds := str(int(float(eff.get("dmg", 0.0))))
			if eff.has("dmg_ranks"):
				var _dr: Array = eff["dmg_ranks"]
				_ds = "%d/%d/%d" % [int(_dr[0]), int(_dr[1]), int(_dr[2])]
			return Localize.format_text("立桩·每%ss射敌%s%s · 范围%d · 存%ss", [_fmt_num(eff.get("pulse", 1.0)), _ds, (Localize.text("·减速") if float(eff.get("slow", 0.0)) > 0.0 else ""), int(eff.get("ward_radius", 200)), _durw])
		"fissure":
			return Localize.format_text("贯穿 %s　震晕%ss · 裂墙阻路%ss%s", [_l3a(float(eff.get("dmg", 0.0))), _fmt_num(eff.get("stun", 0.0)), _fmt_num(eff.get("wall_dur", 4.0)), extra])
		"echo":
			return Localize.format_text("每目标 %s　每多一敌+%s · 震晕%ss", [_l3a(float(eff.get("dmg", 0.0))), _l3a(float(eff.get("echo", 0.0))), _fmt_num(eff.get("stun", 0.0))])
		"heal_wave":
			return Localize.format_text("弹跳%d次·伤敌%s／愈友%s", [int(eff.get("jumps", 5)), _l3a(float(eff.get("dmg", 0.0))), _l3a(float(eff.get("heal", 0.0)))])
		"fire_line", "fire_trail":
			var _dps := ""
			if eff.has("dps_ranks"):
				var _dr2: Array = eff["dps_ranks"]
				_dps = "%d/%d/%d" % [int(_dr2[0]), int(_dr2[1]), int(_dr2[2])]
			elif eff.has("dps"):
				_dps = str(int(float(eff["dps"])))
			var _durf := _fmt_num(eff.get("dur", 6.0))
			if eff.has("dur_ranks"):
				var _du: Array = eff["dur_ranks"]
				_durf = _rank_numbers(_du)
			return Localize.format_text("地火每秒 %s · 持续 %ss", [_dps, _durf])
		_:
			if eff.has("dmg"):
				return Localize.format_text("伤害 %s%s", [_l3a(float(eff["dmg"])), extra])
			return extra.strip_edges()
