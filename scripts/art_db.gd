extends Node
const CampaignArt := preload("res://scripts/campaign_art.gd")
const SkirmishFrameAlignment := preload("res://scripts/skirmish_frame_alignment.gd")
const PortraitAtlasRegions := preload("res://scripts/portrait_atlas_regions.gd")
## 美术资源管理（Autoload: Art）。
## 把 Imagen 生成的整张图集放进 assets/ 即自动切片使用；缺图时返回 null，
## 单位/地块会用代码绘制的占位图形代替，随时可以无缝换皮。

const UNITS_SHEET := "res://assets/units_sheet.png"        # 4x4 单位图集
const TERRAIN_SHEET := "res://assets/terrain_sheet.png"    # 4x4 地形图集
const PORTRAITS_SHEET := "res://assets/portraits_sheet.png" # 3x3 头像图集

# 各图集的网格布局（key -> 第几列第几行），必须与 ART_PROMPTS.md 中的提示词一致
const UNIT_CELLS := {
	"song_jiang": Vector2i(0, 0), "wu_yong": Vector2i(1, 0),
	"lin_chong": Vector2i(2, 0), "hua_rong": Vector2i(3, 0),
	"liang_dao": Vector2i(0, 1), "liang_qiang": Vector2i(1, 1),
	# liang_gong 不再走 units_sheet 旧格(那张带白光描边)——改回退到新画的逐帧走图(干净)，与马军同路
	"liang_banner": Vector2i(3, 1),
	"guan_dao": Vector2i(0, 2), "guan_qiang": Vector2i(1, 2),
	"guan_gong": Vector2i(2, 2), "guan_qi": Vector2i(3, 2),
	"gao_qiu": Vector2i(0, 3), "guan_banner": Vector2i(1, 3),
	"boat": Vector2i(2, 3), "drummer": Vector2i(3, 3),
}
const TERRAIN_CELLS := {
	"water": Vector2i(0, 0), "shore": Vector2i(1, 0), "marsh": Vector2i(2, 0), "reeds": Vector2i(3, 0),
	"grass": Vector2i(0, 1), "grass2": Vector2i(1, 1), "road": Vector2i(2, 1), "forest": Vector2i(3, 1),
	"hall": Vector2i(0, 2), "tower": Vector2i(1, 2), "palisade": Vector2i(2, 2), "banner": Vector2i(3, 2),
	"tent": Vector2i(0, 3), "rocks": Vector2i(1, 3), "boat": Vector2i(2, 3), "bridge": Vector2i(3, 3),
}
const PORTRAIT_CELLS := {
	"song_jiang": Vector2i(0, 0), "wu_yong": Vector2i(1, 0), "gao_qiu": Vector2i(2, 0),
	"lin_chong": Vector2i(0, 1), "hua_rong": Vector2i(1, 1), "narrator": Vector2i(2, 1),
	"lu_zhishen": Vector2i(0, 2), "wu_song": Vector2i(1, 2), "li_kui": Vector2i(2, 2),
}

# ---- 第二批图集（五幕战役新增）：见 ART_PROMPTS.md ----
const UNITS2_SHEET := "res://assets/units2.png"        # 梁山新好汉 4x4
const UNITS3_SHEET := "res://assets/units3.png"        # 敌将/特殊/目标 4x4
const TERRAIN2_SHEET := "res://assets/terrain2.png"    # 丘陵/城镇/村庄 4x4
const PORTRAITS2_SHEET := "res://assets/portraits2.png" # 新登场人物 3x3
const PORTRAITS3_SHEET := "res://assets/portraits3.png" # 第6-8幕新登场人物 3x3
const BUILDINGS_SHEET := "res://assets/buildings.png"   # 遭遇战可建造建筑 2x2
const OBJECTS_SHEET := "res://assets/objects.png"       # 资源点物件 2x2（金矿+三种树）

const BUILDING_CELLS := {
	"barracks": Vector2i(0, 0), "arrow_tower": Vector2i(1, 0),
	"house": Vector2i(0, 1), "depot": Vector2i(1, 1),
}

# 新防御塔 2x2 图集（霹雳炮/五雷法坛/拒马 + 备用）。无图则程序化塔身兜底。
const BUILDINGS2_SHEET := "res://assets/buildings2.png"
const BUILDING2_CELLS := {
	"thunder_tower": Vector2i(0, 0), "altar_tower": Vector2i(1, 0), "caltrop_tower": Vector2i(0, 1),
}

# 杂项建筑 2x2 图集（集市/攻城作坊 + 2 备用）。无图则程序化兜底。
const BUILDINGS3_SHEET := "res://assets/buildings3.png"
const BUILDING3_CELLS := {
	"market": Vector2i(0, 0), "siege_workshop": Vector2i(1, 0),
}

const OBJECT_CELLS := {
	"gold_mine": Vector2i(0, 0), "tree": Vector2i(1, 0),
	"tree1": Vector2i(0, 1), "tree2": Vector2i(1, 1),
}

# 陷阱 2x2 图集（喽啰 E 一次性机关）。无图返回 null（程序化 TrapMarkerFx 兜底）。
const TRAPS_SHEET := "res://assets/traps.png"
const TRAP_CELLS := {
	"trap_logs": Vector2i(0, 0), "trap_pit": Vector2i(1, 0), "trap_oil": Vector2i(0, 1),
}

# 立桩贴图 2x2（治疗桩/死神桩/毒桩 + 1 备用格）。无图则 WardFx 退回程序化发光图腾。
const WARDS_SHEET := "res://assets/wards.png"
const POISON_WARD_TEXTURE := "res://assets/fx/poison_ward_20261015/poison_ward.png"
const GONGSUN_GOLD_LIGHT_TEXTURE := "res://assets/fx/gongsun_gold_light_20261017/gold_light.png"
const WARD_CELLS := {
	"heal": Vector2i(0, 0), "death": Vector2i(1, 0), "poison": Vector2i(0, 1),
}

# 技能V2道具 2x2（钩镰枪头/红锦套索/换位玉符/缠绕藤蔓）。无图则 BoltFx 等退回程序化光球。
const KIT2_SHEET := "res://assets/fx_kit2.png"
const KIT2_CELLS := {
	"hook": Vector2i(0, 0), "bolt": Vector2i(1, 0), "swap": Vector2i(0, 1), "root": Vector2i(1, 1),
}

# 弹道/环绕物皮肤 2x2（bolt_art/orbit_art 字段引用：李逵板斧/毒镖/玄冰珠/噩梦黑焰）。
const ITEMS_SHEET := "res://assets/fx_items.png"
const ITEM_CELLS := {
	"axe": Vector2i(0, 0), "poison": Vector2i(1, 0), "ice": Vector2i(0, 1), "dark": Vector2i(1, 1),
}

# 竞技场批量技能视觉 4x4 图集。由 tools/generate_ability_fx.gd 生成，缺图仍走程序化兜底。
const ABILITY_PROJECTILES_SHEET := "res://assets/fx_ability_projectiles.png"
const ABILITY_IMPACTS_SHEET := "res://assets/fx_ability_impacts.png"
const ABILITY_PROJECTILE_CELLS := {
	"hammer": Vector2i(0, 0), "axe": Vector2i(1, 0), "stone": Vector2i(2, 0), "dagger": Vector2i(3, 0),
	"arrow": Vector2i(0, 1), "spear": Vector2i(1, 1), "fire_orb": Vector2i(2, 1), "ice_shard": Vector2i(3, 1),
	"poison_vial": Vector2i(0, 2), "thunder_orb": Vector2i(1, 2), "shadow_orb": Vector2i(2, 2), "water_drop": Vector2i(3, 2),
	"rune": Vector2i(0, 3), "claw": Vector2i(1, 3), "chain": Vector2i(2, 3), "banner": Vector2i(3, 3),
}
const ABILITY_IMPACT_CELLS := {
	"ground_crack": Vector2i(0, 0), "heavy_slam": Vector2i(1, 0), "fire_burst": Vector2i(2, 0), "ice_burst": Vector2i(3, 0),
	"poison_splash": Vector2i(0, 1), "thunder_hit": Vector2i(1, 1), "blood_hit": Vector2i(2, 1), "dust_ring": Vector2i(3, 1),
	"shadow_burst": Vector2i(0, 2), "water_splash": Vector2i(1, 2), "holy_flash": Vector2i(2, 2), "leaf_snare": Vector2i(3, 2),
	"armor_crack": Vector2i(0, 3), "roar": Vector2i(1, 3), "hex_puff": Vector2i(2, 3), "speed_wind": Vector2i(3, 3),
}

# 防御塔朝向 3x3 图集：中心(1,1)=底座/头像，外围 8 格=八方向开火帧。
# 命名 res://assets/tower_<short>.png。无图则 building_texture 退回 BUILDING_CELLS / 程序化。
const TOWER_DIR_SHEETS := {
	"arrow_tower": "res://assets/tower_arrow.png",
	"thunder_tower": "res://assets/tower_thunder.png",
	"altar_tower": "res://assets/tower_altar.png",
	"caltrop_tower": "res://assets/tower_caltrop.png",
}

const UNIT2_CELLS := {
	"chao_gai": Vector2i(0, 0), "gongsun_sheng": Vector2i(1, 0), "liu_tang": Vector2i(2, 0), "ruan_brother": Vector2i(3, 0),
	"bai_sheng": Vector2i(0, 1), "li_kui": Vector2i(1, 1), "dai_zong": Vector2i(2, 1), "zhang_shun": Vector2i(3, 1),
	"yan_shun": Vector2i(0, 2), "shi_xiu": Vector2i(1, 2), "xu_ning": Vector2i(2, 2), "tang_long": Vector2i(3, 2),
	"gou_lian": Vector2i(0, 3), "zhu_keke": Vector2i(1, 3), "zhu_gong": Vector2i(2, 3), "zhu_qi": Vector2i(3, 3),
}
const UNIT3_CELLS := {
	"yang_zhi": Vector2i(0, 0), "jun_han": Vector2i(1, 0), "yu_hou": Vector2i(3, 0),
	"lao_duguan": Vector2i(0, 1), "guan_zhanzi": Vector2i(1, 1), "guan_laozi": Vector2i(2, 1), "lian_huan_ma": Vector2i(3, 1),
	"hu_yanzhuo": Vector2i(0, 2), "han_tao": Vector2i(1, 2), "peng_qi": Vector2i(1, 2), "treasure_cart": Vector2i(2, 2),
	"guan_jingqi": Vector2i(0, 3),
	# 复用既有官军兵作祝家庄客/牢子的视觉近似（无专属格时回退）
}
const TERRAIN2_CELLS := {
	"dryhill": Vector2i(0, 0), "cliff": Vector2i(1, 0), "plaza": Vector2i(2, 0), "town": Vector2i(3, 0),
	"field": Vector2i(0, 1), "plain": Vector2i(1, 1),
	"pine": Vector2i(0, 2), "white_poplar": Vector2i(1, 2), "scaffold": Vector2i(2, 2), "town_house": Vector2i(3, 2),
	"dock": Vector2i(0, 3), "zhu_gate": Vector2i(1, 3), "zhu_hall": Vector2i(2, 3), "village_palisade": Vector2i(3, 3),
}
const PORTRAIT2_CELLS := {
	"chao_gai": Vector2i(0, 0), "yang_zhi": Vector2i(1, 0), "bai_sheng": Vector2i(2, 0),
	"cai_jiu": Vector2i(0, 1), "shi_xiu": Vector2i(1, 1), "hu_sanniang": Vector2i(2, 1),
	"xu_ning": Vector2i(0, 2), "hu_yanzhuo": Vector2i(1, 2), "tang_long": Vector2i(2, 2),
}
const PORTRAIT3_CELLS := {
	"zhang_qing": Vector2i(0, 0), "jiang_menshen": Vector2i(1, 0), "shi_en": Vector2i(2, 0),
	"lu_qian": Vector2i(0, 1), "dong_chao": Vector2i(1, 1), "xue_ba": Vector2i(2, 1),
	"zhang_tuanlian": Vector2i(0, 2), "gong_wang": Vector2i(1, 2), "ding_desun": Vector2i(2, 2),
}
const PORTRAITS4_SHEET := "res://assets/portraits4.png" # 据守模式·地方英雄 3x3（原本没脸的敌将）
const PORTRAIT4_CELLS := {
	"luan_tingyu": Vector2i(0, 0), "han_tao": Vector2i(1, 0), "peng_qi": Vector2i(2, 0),
	"zhu_long": Vector2i(0, 1), "zhu_hu": Vector2i(1, 1), "zhu_biao": Vector2i(2, 1),
	"zhu_zhaofeng": Vector2i(0, 2), "shi_wengong": Vector2i(1, 2),
}
const PORTRAITS5_SHEET := "res://assets/portraits5.png" # 据守模式·官军/庄兵兵种立绘 3x3
const PORTRAIT5_CELLS := {
	"guan_dao": Vector2i(0, 0), "guan_gong": Vector2i(1, 0), "guan_qi": Vector2i(2, 0),
	"guan_jingqi": Vector2i(0, 1), "guan_zhanzi": Vector2i(1, 1), "jiang_thug": Vector2i(2, 1),
	"zhu_qi": Vector2i(0, 2), "zhu_gong": Vector2i(1, 2), "zhu_keke": Vector2i(2, 2),
}
const PORTRAITS6_SHEET := "res://assets/portraits6.png" # 驻守战·十节度使头像 3x3
const PORTRAIT6_CELLS := {
	"wang_huan": Vector2i(0, 0), "xu_jing": Vector2i(1, 0), "wang_wende": Vector2i(2, 0),
	"mei_zhan": Vector2i(0, 1), "zhang_kai": Vector2i(1, 1), "yang_wen": Vector2i(2, 1),
	"li_congji": Vector2i(0, 2), "xiang_yuanzhen": Vector2i(1, 2), "jing_zhong": Vector2i(2, 2),
}
const PORTRAITS7_SHEET := "res://assets/portraits7.png" # 驻守战·童贯/水火二将/凌振/闻达 头像 3x3
const PORTRAIT7_CELLS := {
	"duan_pengju": Vector2i(0, 0), "tong_guan": Vector2i(1, 0), "ling_zhen": Vector2i(2, 0),
	"wei_dingguo": Vector2i(0, 1), "shan_tinggui": Vector2i(1, 1), "wen_da": Vector2i(2, 1),
}
const PORTRAITS8_SHEET := "res://assets/portraits8.png" # 重画批·梁山好汉+配角 头像 3x3
const PORTRAIT8_CELLS := {
	"dai_zong": Vector2i(0, 0), "liu_tang": Vector2i(1, 0), "ruan_brother": Vector2i(2, 0),
	"zhang_shun": Vector2i(0, 1), "yan_shun": Vector2i(1, 1), "gou_lian": Vector2i(2, 1),
	"gong_ren": Vector2i(0, 2), "yu_hou": Vector2i(1, 2), "lao_duguan": Vector2i(2, 2),
}
const PORTRAITS9_SHEET := "res://assets/portraits9.png" # 重画批·江州牢子/连环马/朴刀/长枪/猛虎 头像 3x3(填5格)
const PORTRAIT9_CELLS := {
	"guan_laozi": Vector2i(0, 0), "lian_huan_ma": Vector2i(1, 0), "liang_dao": Vector2i(2, 0),
	"liang_qiang": Vector2i(0, 1), "tiger_summon": Vector2i(1, 1),
}

# ── 一百单八将补全批（portraits10..18，3×3 灰底头像，见 ART_REQUEST_108.md §5）──
const PORTRAITS10_SHEET := "res://assets/portraits10.png"
const PORTRAIT10_CELLS := {
	"lu_junyi": Vector2i(0, 0), "guan_sheng": Vector2i(1, 0), "qin_ming": Vector2i(2, 0),
	"chai_jin": Vector2i(0, 1), "li_ying": Vector2i(1, 1), "zhu_tong": Vector2i(2, 1),
	"dong_ping": Vector2i(0, 2), "suo_chao": Vector2i(1, 2), "shi_jin": Vector2i(2, 2),
}
const PORTRAITS11_SHEET := "res://assets/portraits11.png"
const PORTRAIT11_CELLS := {
	"mu_hong": Vector2i(0, 0), "lei_heng": Vector2i(1, 0), "li_jun": Vector2i(2, 0),
	"zhang_heng": Vector2i(0, 1), "ruan_xiaowu": Vector2i(1, 1), "ruan_xiaoqi": Vector2i(2, 1),
	"yang_xiong": Vector2i(0, 2), "xie_zhen": Vector2i(1, 2), "xie_bao": Vector2i(2, 2),
}
const PORTRAITS12_SHEET := "res://assets/portraits12.png"
const PORTRAIT12_CELLS := {
	"yan_qing": Vector2i(0, 0), "zhu_wu": Vector2i(1, 0), "huang_xin": Vector2i(2, 0),
	"sun_li": Vector2i(0, 1), "xuan_zan": Vector2i(1, 1), "hao_siwen": Vector2i(2, 1),
	"xiao_rang": Vector2i(0, 2), "pei_xuan": Vector2i(1, 2), "ou_peng": Vector2i(2, 2),
}
const PORTRAITS13_SHEET := "res://assets/portraits13.png"
const PORTRAIT13_CELLS := {
	"deng_fei": Vector2i(0, 0), "yang_lin": Vector2i(1, 0), "jiang_jing": Vector2i(2, 0),
	"lu_fang": Vector2i(0, 1), "guo_sheng": Vector2i(1, 1), "an_daoquan": Vector2i(2, 1),
	"huangfu_duan": Vector2i(0, 2), "wang_ying": Vector2i(1, 2), "bao_xu": Vector2i(2, 2),
}
const PORTRAITS14_SHEET := "res://assets/portraits14.png"
const PORTRAIT14_CELLS := {
	"fan_rui": Vector2i(0, 0), "kong_ming": Vector2i(1, 0), "kong_liang": Vector2i(2, 0),
	"xiang_chong": Vector2i(0, 1), "li_gun": Vector2i(1, 1), "jin_dajian": Vector2i(2, 1),
	"ma_lin": Vector2i(0, 2), "tong_wei": Vector2i(1, 2), "tong_meng": Vector2i(2, 2),
}
const PORTRAITS15_SHEET := "res://assets/portraits15.png"
const PORTRAIT15_CELLS := {
	"meng_kang": Vector2i(0, 0), "hou_jian": Vector2i(1, 0), "chen_da": Vector2i(2, 0),
	"yang_chun": Vector2i(0, 1), "zheng_tianshou": Vector2i(1, 1), "tao_zongwang": Vector2i(2, 1),
	"song_qing": Vector2i(0, 2), "yue_he": Vector2i(1, 2), "mu_chun": Vector2i(2, 2),
}
const PORTRAITS16_SHEET := "res://assets/portraits16.png"
const PORTRAIT16_CELLS := {
	"cao_zheng": Vector2i(0, 0), "song_wan": Vector2i(1, 0), "du_qian": Vector2i(2, 0),
	"xue_yong": Vector2i(0, 1), "li_zhong": Vector2i(1, 1), "zhou_tong": Vector2i(2, 1),
	"du_xing": Vector2i(0, 2), "zou_yuan": Vector2i(1, 2), "zou_run": Vector2i(2, 2),
}
const PORTRAITS17_SHEET := "res://assets/portraits17.png"
const PORTRAIT17_CELLS := {
	"zhu_gui": Vector2i(0, 0), "zhu_fu": Vector2i(1, 0), "cai_fu": Vector2i(2, 0),
	"cai_qing": Vector2i(0, 1), "li_li": Vector2i(1, 1), "li_yun": Vector2i(2, 1),
	"jiao_ting": Vector2i(0, 2), "shi_yong": Vector2i(1, 2), "sun_xin": Vector2i(2, 2),
}
const PORTRAITS18_SHEET := "res://assets/portraits18.png"
const PORTRAIT18_CELLS := {
	"gu_dasao": Vector2i(0, 0), "zhang_qing_cai": Vector2i(1, 0), "sun_erniang": Vector2i(2, 0),
	"wang_dingliu": Vector2i(0, 1), "yu_baosi": Vector2i(1, 1), "shi_qian": Vector2i(2, 1),
	"duan_jingzhu": Vector2i(0, 2),
}

var _units_tex: Texture2D
var _terrain_tex: Texture2D
var _portraits_tex: Texture2D
var _units2_tex: Texture2D
var _units3_tex: Texture2D
var _terrain2_tex: Texture2D
var _portraits2_tex: Texture2D
var _portraits3_tex: Texture2D
var _portraits4_tex: Texture2D
var _portraits5_tex: Texture2D
var _portraits6_tex: Texture2D
var _portraits7_tex: Texture2D
var _portraits8_tex: Texture2D
var _portraits9_tex: Texture2D
var _portraits10_tex: Texture2D
var _portraits11_tex: Texture2D
var _portraits12_tex: Texture2D
var _portraits13_tex: Texture2D
var _portraits14_tex: Texture2D
var _portraits15_tex: Texture2D
var _portraits16_tex: Texture2D
var _portraits17_tex: Texture2D
var _portraits18_tex: Texture2D
var _buildings_tex: Texture2D
var _buildings2_tex: Texture2D
var _buildings3_tex: Texture2D
var _objects_tex: Texture2D
var _traps_tex: Texture2D
var _wards_tex: Texture2D
var _poison_ward_tex: Texture2D
var _gongsun_gold_light_tex: Texture2D
var _kit2_tex: Texture2D
var _items_tex: Texture2D
var _ability_projectiles_tex: Texture2D
var _ability_impacts_tex: Texture2D
var _tower_tex := {}   # 塔 key -> 3x3 朝向贴图(或 null)，惰性加载
var _cache := {}
var _terrain_img: Image
var _avg_cache := {}
var _anim_cache := {}
var _generic_directional_path_cache := {}


func _ready() -> void:
	_units_tex = _try_load(UNITS_SHEET)
	_terrain_tex = _try_load(TERRAIN_SHEET)
	_portraits_tex = _try_load(PORTRAITS_SHEET)
	_units2_tex = _try_load(UNITS2_SHEET)
	_units3_tex = _try_load(UNITS3_SHEET)
	_terrain2_tex = _try_load(TERRAIN2_SHEET)
	_portraits2_tex = _try_load(PORTRAITS2_SHEET)
	_portraits3_tex = _try_load(PORTRAITS3_SHEET)
	_portraits4_tex = _try_load(PORTRAITS4_SHEET)
	_portraits5_tex = _try_load(PORTRAITS5_SHEET)
	_portraits6_tex = _try_load(PORTRAITS6_SHEET)
	_portraits7_tex = _try_load(PORTRAITS7_SHEET)
	_portraits8_tex = _try_load(PORTRAITS8_SHEET)
	_portraits9_tex = _try_load(PORTRAITS9_SHEET)
	_portraits10_tex = _try_load(PORTRAITS10_SHEET)
	_portraits11_tex = _try_load(PORTRAITS11_SHEET)
	_portraits12_tex = _try_load(PORTRAITS12_SHEET)
	_portraits13_tex = _try_load(PORTRAITS13_SHEET)
	_portraits14_tex = _try_load(PORTRAITS14_SHEET)
	_portraits15_tex = _try_load(PORTRAITS15_SHEET)
	_portraits16_tex = _try_load(PORTRAITS16_SHEET)
	_portraits17_tex = _try_load(PORTRAITS17_SHEET)
	_portraits18_tex = _try_load(PORTRAITS18_SHEET)
	_buildings_tex = _try_load(BUILDINGS_SHEET)
	_buildings2_tex = _try_load(BUILDINGS2_SHEET)
	_buildings3_tex = _try_load(BUILDINGS3_SHEET)
	_objects_tex = _try_load(OBJECTS_SHEET)
	_traps_tex = _try_load(TRAPS_SHEET)
	_wards_tex = _try_load(WARDS_SHEET)
	_poison_ward_tex = _try_load(POISON_WARD_TEXTURE)
	_gongsun_gold_light_tex = _try_load(GONGSUN_GOLD_LIGHT_TEXTURE)
	_kit2_tex = _try_load(KIT2_SHEET)
	_items_tex = _try_load(ITEMS_SHEET)
	_ability_projectiles_tex = _try_load(ABILITY_PROJECTILES_SHEET)
	_ability_impacts_tex = _try_load(ABILITY_IMPACTS_SHEET)


func _try_load(path: String) -> Texture2D:
	if _prefetched_opening_textures.has(path):
		return _prefetched_opening_textures[path]
	if ResourceLoader.exists(path):
		return load(path)
	return null


# 内容包美术覆盖：把 res://content/art/<key>.png 当作该 key 的贴图（优先于内置图集）。
# 让换皮/加新单位无需改 art_db 的图集常量——丢一张同名 png 即可。无文件则返回 null（走内置）。
const CONTENT_ART_DIR := "res://content/art"
var _content_tex := {}

# 运行时美术别名（场景编辑器「新建单位」时让新 key 借用某现有单位的贴图/动画）。
# 仅本场战斗有效；Battle 每局开场先清空，再由 scenario.apply_overrides 填入。
var _runtime_alias := {}
var environment_buildings: Dictionary = {}
var _unit_lookup_frame := -1
var _frame_unit_textures: Dictionary = {}
var _frame_unit_animations: Dictionary = {}
var _frame_directional_sources: Dictionary = {}
# Ordinary lookups reference Art's persistent sprite sources. The alias setter
# starts a fresh set on battle setup. A mounted Windows Steam pack can also
# reuse variant lookups and missing art for the lifetime of that battle.
var _packed_unit_art := OS.get_name() == "Windows" and OS.has_feature("steam")
var _battle_unit_textures: Dictionary = {}
var _battle_unit_animations: Dictionary = {}
var _battle_directional_sources: Dictionary = {}

func set_runtime_alias(d: Dictionary) -> void:
	_runtime_alias = d.duplicate() if d != null else {}
	clear_resolved_unit_art()


func clear_resolved_unit_art() -> void:
	_unit_lookup_frame = -1
	_battle_unit_textures.clear()
	_battle_unit_animations.clear()
	_battle_directional_sources.clear()


func _refresh_unit_lookups() -> void:
	var frame := Engine.get_process_frames()
	if _unit_lookup_frame == frame:
		return
	_unit_lookup_frame = frame
	_frame_unit_textures.clear()
	_frame_unit_animations.clear()
	_frame_directional_sources.clear()

func _ra(key: String) -> String:
	return String(_runtime_alias.get(key, key))

func _content_override(key: String) -> Texture2D:
	if _content_tex.has(key):
		return _content_tex[key]
	var t := _try_load(CONTENT_ART_DIR + "/" + key + ".png")
	_content_tex[key] = t
	return t


func _atlas(tex: Texture2D, cell: Vector2i, grid: int, cache_key: String) -> Texture2D:
	if tex == null:
		return null
	if _cache.has(cache_key):
		return _cache[cache_key]
	var cs := float(tex.get_width()) / float(grid)
	var at := AtlasTexture.new()
	at.atlas = tex
	at.region = Rect2(cell.x * cs, cell.y * cs, cs, cs)
	# Keep linear sampling inside this cell. Without filter_clip, the one-pixel
	# edge of a neighbouring portrait/terrain cell can bleed into the silhouette
	# when the atlas is scaled by the camera.
	at.filter_clip = true
	_cache[cache_key] = at
	return at


# 无专属美术的 key → 借用一张合适的现成图，免得 HUD 头像画成空白黄圈。
#  • *_bound：被擒的英雄沿用本体脸  • 公人/战船：借同阵营官军立绘
#  • 无基础素材的道具保留聚义厅兜底；战役专用变体先于此表解析。
# 集市、法场、庄门已有独立建筑/地形格，使用自身 key，避免 UI 被旧占位覆盖。
const ART_ALIAS := {
	"lin_chong_bound": "lin_chong", "song_jiang_bound": "song_jiang", "dai_zong_bound": "dai_zong",
	"gong_ren": "yu_hou",
	"tavern": "hall", "signboard": "hall",
	"jiangtai": "hall", "dongchang_yamen": "hall",
}

# 世界内走图别名：暂无专属逐帧走图的地方将领/兵种 → 借同型官军立绘渲染，
# 免得战场上画成「圆圈/三角」占位。HUD 头像不受影响（这些将领多有专属头像，portrait 优先）。
# 按兵种归类：骑→guan_qi、弓→guan_gong、步→guan_dao；投石车→treasure_cart(战车样)。
## 现已为全部战斗单位（含 14 祝家庄/官军小兵 + 呼延灼/扈三娘 + 投石车）生成专属走+打逐帧，
## 不再借同型官军立绘——SPRITE_ALIAS 清空（保留常量以便日后临时借图）。
const SPRITE_ALIAS := {}


## HUD 选区图标/面板头像统一取图：脸→走图→建筑→物件→地形，并先过别名表。
## 全空才返回 null（此时调用方画占位首字，而非黄圈）。这条链覆盖建筑/资源/特殊单位，
## 是消灭「黄色圈圈头像」的单一来源。
const IDENTITY_PORTRAIT_VARIANTS := {"dong_chao_escort": "dong_chao", "xue_ba_escort": "xue_ba"}
const CHAPTER_PORTRAITS := {"hn_gongsun_sheng": "res://assets/characters/gongsun_sheng_merchant_20261017/portrait.png", "hn_wu_yong": "res://assets/characters/wu_yong_merchant_20261017/portrait.png", "hn_chao_gai": "res://assets/characters/chao_gai_merchant_20261017/portrait.png", "hn_ruan_xiaoer": "res://assets/characters/ruan_xiaoer_merchant_20261016/portrait.png", "hn_ruan_xiaowu": "res://assets/characters/ruan_xiaowu_merchant_20261016/portrait.png", CampaignArt.SHI_EN_RECOVERY_VARIANT: "res://assets/characters/shi_en_recovering_20261015/portrait.png", "hn_ruan_xiaoqi": "res://assets/characters/ruan_xiaoqi_merchant_20261016/portrait.png", "hn_liu_tang": "res://assets/characters/liu_tang_merchant_20261016/portrait.png"}
var _chapter_portrait_cache: Dictionary = {}

## 图鉴、战斗面板与英雄栏共用入口。先核对人物身份，防止变体借到别人的脸。
func ui_portrait_texture(key: String, variant := "") -> Texture2D:
	if variant == GONGSUN_LATER_VARIANT:
		if key != "gongsun_sheng": return null
		if not _chapter_portrait_cache.has(variant):
			_chapter_portrait_cache[variant] = _try_load(GONGSUN_LATER_PORTRAIT)
		return _chapter_portrait_cache[variant]
	var owner := CampaignArt.portrait_owner(variant)
	if not owner.is_empty():
		if String(ART_ALIAS.get(key, key)) != owner: return null
		if CHAPTER_PORTRAITS.has(variant):
			if not _chapter_portrait_cache.has(variant):
				_chapter_portrait_cache[variant] = _try_load(CHAPTER_PORTRAITS[variant])
			return _chapter_portrait_cache[variant]
		return portrait_texture(key)
	# 平民、建筑和物件仍可使用自己的专用图标。
	if not variant.is_empty(): return avatar_texture(key, variant)
	var portrait := portrait_texture(key)
	return portrait if portrait != null else avatar_texture(key)

## 保留战役变体原图查询，用于素材预览与来源契约；游戏界面用 ui_portrait_texture。
func avatar_texture(key: String, variant := "") -> Texture2D:
	if variant == GONGSUN_LATER_VARIANT: return ui_portrait_texture(key, variant)
	if variant == CampaignArt.SHI_EN_RECOVERY_VARIANT or not CampaignArt.native_wounded_owner(variant).is_empty():
		return unit_texture(key, variant, "se")
	if IDENTITY_PORTRAIT_VARIANTS.has(variant):
		return portrait_texture(key) if IDENTITY_PORTRAIT_VARIANTS[variant] == key else null
	if not variant.is_empty():
		var bound_owner := CampaignArt.programmatic_bound_owner(variant)
		if not bound_owner.is_empty():
			if key != bound_owner: return null
			variant = ""
		else:
			var generic_object := CampaignArt.generic_object_alias(variant)
			if not generic_object.is_empty():
				if key != generic_object: return null
				return terrain_texture(generic_object)
	if not variant.is_empty():
		var variant_tex := _campaign_texture(CampaignArt.still_path(variant))
		if variant_tex != null: return variant_tex
	if environment_buildings.has(key): return terrain_texture(environment_buildings[key])
	# The RTS gate is drawn by LiangshanEntrance; this render is for UI only.
	if key == "stockade_gate": return _try_load("res://assets/ui/stockade_gate_20260926.png")
	var rk: String = ART_ALIAS.get(key, key)
	var t := portrait_texture(rk)
	if t == null: t = unit_texture(rk)
	if t == null: t = building_texture(rk)
	if t == null: t = object_texture(rk)
	if t == null: t = terrain_texture(rk)
	return t


## Ordinary armed bodies only. Explicit story appearances retain their own routes.
## Unlisted actions retain existing art while further action review continues.
const ORDINARY_CHARACTER_FAMILIES := {
	"gongsun_sheng": {"idle": "character_traits_v2_gongsun_sheng_daily", "walk": "character_traits_v2_gongsun_sheng_daily", "attack": "character_traits_v2_gongsun_sheng_daily", "hurt": "character_traits_v2_gongsun_sheng_daily", "death": "character_traits_v2_gongsun_sheng_daily"},
	"ruan_xiaowu": {"idle": "character_traits_v2_ruan_xiaowu_canon", "walk": "character_traits_v2_ruan_xiaowu_canon", "attack": "character_traits_v2_ruan_xiaowu_canon", "hurt": "character_traits_v2_ruan_xiaowu_canon", "death": "character_traits_v2_ruan_xiaowu_canon"},
	"liu_tang": {"idle": "character_traits_v2_liu_tang_ne_hold", "walk": "character_traits_v2_liu_tang_ne_hold", "attack": "character_traits_v2_liu_tang_ne_hold", "hurt": "character_traits_v2_liu_tang_ne_hold", "death": "character_traits_v2_liu_tang_ne_hold"},
	"ruan_xiaoqi": {"idle": "character_traits_v2_ruan_xiaoqi_canon", "walk": "character_traits_v2_ruan_xiaoqi_gait_20261016", "attack": "character_traits_v2_ruan_xiaoqi_canon", "hurt": "character_traits_v2_ruan_xiaoqi_canon", "death": "character_traits_v2_ruan_xiaoqi_canon"},
	"zhang_tuanlian": {"idle": "character_traits_v2_zhang_tuanlian_officer", "walk": "character_traits_v2_zhang_tuanlian_officer", "attack": "character_traits_v2_zhang_tuanlian_officer", "hurt": "character_traits_v2_zhang_tuanlian_officer", "death": "character_traits_v2_zhang_tuanlian_officer"},
	"shi_en": {"idle": "character_traits_v2_shi_en_canon", "walk": "character_traits_v2_shi_en_canon", "attack": "character_traits_v2_shi_en_canon", "hurt": "character_traits_v2_shi_en_canon", "death": "character_traits_v2_shi_en_canon"},
	"wu_song": {
		"idle": "character_traits_v5_wu_song_gait", "walk": "character_traits_v5_wu_song_gait",
		"attack": "character_traits_v7_wu_song_combat", "hurt": "character_traits_v7_wu_song_combat", "death": "character_traits_v8_wu_song_death"
	},
	"lin_chong": {
		"idle": "character_traits_v5_lin_chong_gait", "walk": "character_traits_v5_lin_chong_gait", "death": "character_traits_v10_lin_chong_death", "hurt": "character_traits_v12_lin_chong_hurt"
	}
}

const GONGSUN_LATER_VARIANT := "gongsun_sheng_later_ritual"
const GONGSUN_LATER_PORTRAIT := "res://assets/characters/art_full_20260916/gongsun_sheng_portrait_20260916.png"

func _gongsun_later_frames(key: String, state: String) -> Array:
	# Preserve the later ritual costume until its separate source-based redraw.
	# This retention is not a new canon qualification of the old sprite or kit.
	if key != "gongsun_sheng" or state not in ["idle", "walk", "attack", "death"]: return []
	var cache_key := "gongsun_later|" + state
	if not _anim_cache.has(cache_key):
		_anim_cache[cache_key] = _load_generic_directional_frames("res://assets/anim/gongsun_sheng_%s.png" % state)
	return _anim_cache[cache_key]

func _ordinary_character_frames(key: String, state: String, direction: String, variant: String) -> Array:
	if not variant.is_empty() or direction not in CampaignArt.DIRECTIONS:
		return []
	var path := _ordinary_character_path(key, state, direction)
	if path.is_empty(): return []
	var cache_key := "ordinary_character|" + path
	if not _anim_cache.has(cache_key):
		_anim_cache[cache_key] = _load_generic_directional_frames(path)
	return _anim_cache[cache_key]

func _ordinary_character_path(key: String, state: String, direction: String) -> String:
	var family: Dictionary = ORDINARY_CHARACTER_FAMILIES.get(key, {})
	return "res://assets/anim/%s_%s_%s.tres" % [family[state], state, direction] if family.has(state) else ""


## Jiang Zhong's reviewed white-shirt/yellow-beard family also supplies his
## ordinary appearance. Keep the stored variant, stats and chapter outcomes intact.
func _canonical_character_variant(key: String, variant: String) -> String:
	return "jiang_menshen_fists" if key == "jiang_menshen" and variant.is_empty() else variant


func unit_texture(key: String, variant := "", direction := "") -> Texture2D:
	var persistent := _packed_unit_art or variant.is_empty()
	if not persistent:
		_refresh_unit_lookups()
	var cache := _battle_unit_textures if persistent else _frame_unit_textures
	var lookup := [key, variant, direction]
	var texture: Texture2D = cache.get(lookup)
	if texture != null or (_packed_unit_art and cache.has(lookup)):
		return texture
	texture = _resolve_unit_texture(key, variant, direction)
	if texture != null or _packed_unit_art:
		cache[lookup] = texture
	return texture


func _resolve_unit_texture(key: String, variant: String, direction: String) -> Texture2D:
	if variant == GONGSUN_LATER_VARIANT:
		var later := _gongsun_later_frames(key, "idle")
		return null if later.is_empty() else later[0]
	variant = _canonical_character_variant(key, variant)
	var ordinary := _ordinary_character_frames(key, "idle", "se" if direction.is_empty() else direction, variant)
	if not ordinary.is_empty(): return ordinary[0]
	if not CampaignArt.native_body_owner(variant).is_empty():
		var native_direction: String = "se" if direction.is_empty() else direction
		var native_frames := unit_anim_frames(key, "idle", native_direction, variant)
		return null if native_frames.is_empty() else native_frames[0]
	if not variant.is_empty():
		var bound_owner := CampaignArt.programmatic_bound_owner(variant)
		if not bound_owner.is_empty():
			if key != bound_owner: return null
			variant = ""
		else:
			var generic_object := CampaignArt.generic_object_alias(variant)
			if not generic_object.is_empty():
				if key != generic_object: return null
				return terrain_texture(generic_object)
	if not variant.is_empty():
		# 旧两参调用继续以SE作为静态预览；世界内绘制会显式传当前方向。
		var variant_direction: String = "se" if direction.is_empty() else direction
		if variant_direction in CampaignArt.DIRECTIONS:
			var variant_frames := unit_anim_frames(key, "idle", variant_direction, variant)
			if not variant_frames.is_empty() and campaign_variant_has_direction(variant, variant_direction):
				return variant_frames[0]
		var variant_tex := _campaign_texture(CampaignArt.still_path(variant))
		if variant_tex != null: return variant_tex
	key = _ra(key)                     # 运行时别名（场景新建单位借图）
	var ov := _content_override(key)   # 内容包覆盖优先
	if ov != null:
		return ov
	if key == "guan_zhanchuan":
		return campaign_object_texture("official_warship","default",direction if direction in CampaignArt.DIRECTIONS else "se")
	key = SPRITE_ALIAS.get(key, key)   # 无专属走图的将领/兵种借同型官军立绘
	if direction in CampaignArt.DIRECTIONS and unit_anim_uses_directional_source(key, "idle", direction):
		var directional_idle := unit_anim_frames(key, "idle", direction)
		if not directional_idle.is_empty():
			return directional_idle[0]
	if _units_tex != null and UNIT_CELLS.has(key):
		return _atlas(_units_tex, UNIT_CELLS[key], 4, "u_" + key)
	if _units2_tex != null and UNIT2_CELLS.has(key):
		return _atlas(_units2_tex, UNIT2_CELLS[key], 4, "u2_" + key)
	if _units3_tex != null and UNIT3_CELLS.has(key):
		return _atlas(_units3_tex, UNIT3_CELLS[key], 4, "u3_" + key)
	# 回退：仅有逐帧行走图、无静态图集格的单位（喽啰、梁山马军）取走循环「立定帧」当图标，
	# 否则 HUD 头像/选择栏会画成占位圆圈。世界内渲染不受影响（那里始终用动画帧、从不用此回退）。
	var wf := unit_anim_frames(key, "walk", direction if direction in CampaignArt.DIRECTIONS else "")
	if not wf.is_empty():
		return wf[1 % wf.size()]
	# Directionless icon callers can use an exact SE idle when legacy art is absent.
	if direction.is_empty():
		var exact_idle := _load_generic_directional_frames(_resolve_generic_directional_path(key, "idle", "se"))
		if not exact_idle.is_empty(): return exact_idle[0]
	return null


## 新毒桩优先独立原图；heal/death及旧毒桩回退仍走wards.png。均无图时返回null。
func gongsun_gold_light_texture() -> Texture2D:
	return _gongsun_gold_light_tex

func ward_texture(style: String) -> Texture2D:
	if ward_is_upright(style):
		return _poison_ward_tex
	if _wards_tex == null or not WARD_CELLS.has(style):
		return null
	return _atlas(_wards_tex, WARD_CELLS[style], 2, "ward_" + style)

## 新毒桩为独立直立原图；旧治疗/死亡图集和无图回退保持原空间。
func ward_is_upright(style: String) -> bool:
	return style == "poison" and _poison_ward_tex != null


## 技能V2道具贴图（hook/bolt/swap/root）。无图返回 null（调用方程序化兜底）。
func kit2_texture(style: String) -> Texture2D:
	if _kit2_tex == null or not KIT2_CELLS.has(style):
		return null
	return _atlas(_kit2_tex, KIT2_CELLS[style], 2, "kit2_" + style)


## 弹道/环绕物皮肤贴图（axe/poison/ice/dark）。无图返回 null（调用方程序化兜底）。
func item_texture(style: String) -> Texture2D:
	if _items_tex == null or not ITEM_CELLS.has(style):
		return null
	return _atlas(_items_tex, ITEM_CELLS[style], 2, "item_" + style)


## 竞技场批量技能弹体贴图。style 见 ABILITY_PROJECTILE_CELLS；无图返回 null。
func ability_projectile_texture(style: String) -> Texture2D:
	if _ability_projectiles_tex == null or not ABILITY_PROJECTILE_CELLS.has(style):
		return null
	return _atlas(_ability_projectiles_tex, ABILITY_PROJECTILE_CELLS[style], 4, "aproj_" + style)


## 竞技场批量技能命中贴图。style 见 ABILITY_IMPACT_CELLS；无图返回 null。
func ability_impact_texture(style: String) -> Texture2D:
	if _ability_impacts_tex == null or not ABILITY_IMPACT_CELLS.has(style):
		return null
	return _atlas(_ability_impacts_tex, ABILITY_IMPACT_CELLS[style], 4, "aimp_" + style)


func building_texture(key: String) -> Texture2D:
	if environment_buildings.has(key): return terrain_texture(environment_buildings[key])
	key = _ra(key)                     # 运行时别名
	var ov := _content_override(key)   # 内容包覆盖优先
	if ov != null:
		return ov
	var tw := tower_sheet(key)         # 防御塔：3x3 朝向表的中心格当底座/图标
	if tw != null:
		return _atlas(tw, Vector2i(1, 1), 3, "twr_%s_c" % key)
	if _buildings_tex != null and BUILDING_CELLS.has(key):
		return _atlas(_buildings_tex, BUILDING_CELLS[key], 2, "b_" + key)
	if _buildings2_tex != null and BUILDING2_CELLS.has(key):
		return _atlas(_buildings2_tex, BUILDING2_CELLS[key], 2, "b2_" + key)
	if _buildings3_tex != null and BUILDING3_CELLS.has(key):
		return _atlas(_buildings3_tex, BUILDING3_CELLS[key], 2, "b3_" + key)
	return null


## 防御塔 3x3 朝向图集（惰性加载）。无图返回 null。
func tower_sheet(key: String) -> Texture2D:
	key = _ra(key)
	if not _tower_tex.has(key):
		_tower_tex[key] = _try_load(TOWER_DIR_SHEETS[key]) if TOWER_DIR_SHEETS.has(key) else null
	return _tower_tex[key]


## 防御塔朝向贴图：cell=3x3 中的格 (col,row)，(1,1)=中心底座。无 3x3 表则返回 null（在世界画程序化转向）。
func tower_dir_texture(key: String, cell: Vector2i) -> Texture2D:
	var tx := tower_sheet(key)
	if tx == null:
		return null
	return _atlas(tx, cell, 3, "twrd_%s_%d_%d" % [key, cell.x, cell.y])


## 陷阱贴图（喽啰 E）。无图返回 null（TrapMarkerFx 程序化兜底）。
func trap_texture(key: String) -> Texture2D:
	if _traps_tex != null and TRAP_CELLS.has(key):
		return _atlas(_traps_tex, TRAP_CELLS[key], 2, "trap_" + key)
	return null


## 资源点物件贴图（金矿/林木）。key ∈ gold_mine/tree/tree1/tree2。无图返回 null（Unit 退回程序化）。
func object_texture(key: String) -> Texture2D:
	if _objects_tex != null and OBJECT_CELLS.has(key):
		return _atlas(_objects_tex, OBJECT_CELLS[key], 2, "o_" + key)
	return null


func terrain_texture(key: String) -> Texture2D:
	if _terrain_tex != null and TERRAIN_CELLS.has(key):
		return _atlas(_terrain_tex, TERRAIN_CELLS[key], 4, "t_" + key)
	if _terrain2_tex != null and TERRAIN2_CELLS.has(key):
		return _atlas(_terrain2_tex, TERRAIN2_CELLS[key], 4, "t2_" + key)
	return null


# 无专属图集格的英雄，可放一张独立头像图（assets/portrait_<key>.png）——优先于图集与回退链。
const STANDALONE_PORTRAITS := {
	"ruan_xiaowu": "res://assets/characters/ruan_xiaowu_canon_20261016/portrait.png",
	"liu_tang": "res://assets/characters/liu_tang_pudao_20261016/portrait.png",
	"ruan_xiaoqi": "res://assets/characters/ruan_xiaoqi_canon_20261016/portrait.png",
	"zhang_tuanlian": "res://assets/characters/zhang_tuanlian_officer_20261015/portrait.png",
	"cai_jiu": "res://assets/characters/officer_portraits_20260927/cai_jiu.png",
	"shi_wengong": "res://assets/characters/officer_portraits_20260927/shi_wengong.png",
	# aligned 批按实际在用模型校准服装/头饰；原先批次继续保留为来源。
	"lu_junyi": "res://assets/characters/hero_portraits_commanders_20260926/lu_junyi.png",
	"guan_sheng": "res://assets/characters/hero_portraits_aligned_20260926/guan_sheng.png",
	"qin_ming": "res://assets/characters/hero_portraits_aligned_20260926/qin_ming.png",
	"hu_yanzhuo": "res://assets/characters/hu_yanzhuo_direction4_20261003/portrait.png",
	# 新增四名核心英雄的独立头像，沿用统一纸纹与工笔厚涂风格。
	"wu_yong": "res://assets/characters/hero_portraits_20260926/wu_yong.png",
	"hua_rong": "res://assets/characters/hero_portraits_aligned_20260926/hua_rong.png",
	"yang_zhi": "res://assets/characters/hero_portraits_aligned_20260926/yang_zhi.png",
	"li_kui": "res://assets/characters/hero_portraits_aligned_20260926/li_kui.png",
	"dong_chao": "res://assets/characters/art_full_20260915/dong_chao.png",
	"xue_ba": "res://assets/characters/art_full_20260915/xue_ba.png",
	# 陆谦半身头像参考已完成四向：瘦脸短须、蓝灰官袍与帽上铜饰。
	"lu_qian": "res://assets/characters/supporting_portraits_20260926/lu_qian.png",
	# 祝朝奉保留四向中的年长宽脸、灰白胡须和褐袍，与陆谦保持身份差异。
	"zhu_zhaofeng": "res://assets/characters/supporting_portraits_20260926/zhu_zhaofeng.png",
	"guan_zhanzi": "res://assets/characters/guan_zhanzi_direction4_20260915/portrait.png",
	"song_jiang": "res://assets/characters/codex_portraits_20260913/song_jiang.png",
	"lin_chong": "res://assets/characters/codex_portraits_20260913/lin_chong.png",
	"sun_li": "res://assets/characters/mounted_portraits_20260926/sun_li.png",
	"hu_sanniang": "res://assets/characters/mounted_portraits_20260926/hu_sanniang.png",
	# 四人同源北宋工笔厚涂头像：独立图优先于旧灰底图集，保持身份差异与图鉴阅读一致。
	"chao_gai": "res://assets/characters/art_full_20260916/chao_gai_portrait_20260916.png",
	"lu_zhishen": "res://assets/characters/art_full_20260916/lu_zhishen_portrait_20260916.png",
	"wu_song": "res://assets/characters/art_full_20260916/wu_song_portrait_20260916.png",
	"gongsun_sheng": "res://assets/characters/gongsun_sheng_daily_20261017/portrait.png",
	"shi_en": "res://assets/characters/shi_en_canon_20261015/portrait.png",
	"jiang_menshen": "res://assets/characters/jiang_menshen_canon_20261015/portrait.png",
	# 2026-12-14 补全 11 枚无专属头像战斗单位（全库 187/187 单位头像 100% 覆盖）
	"liang_gong": "res://assets/characters/unit_portraits_20261214/liang_gong.png",
	"liang_ma": "res://assets/characters/unit_portraits_20261214/liang_ma.png",
	"lou_luo": "res://assets/characters/unit_portraits_20261214/lou_luo.png",
	"jun_han": "res://assets/characters/unit_portraits_20261214/jun_han.png",
	"guan_musket": "res://assets/characters/unit_portraits_20261214/guan_musket.png",
	"guan_bomber": "res://assets/characters/unit_portraits_20261214/guan_bomber.png",
	"camel_rider": "res://assets/characters/unit_portraits_20261214/camel_rider.png",
	"war_elephant": "res://assets/characters/unit_portraits_20261214/war_elephant.png",
	"siege_cata": "res://assets/characters/unit_portraits_20261214/siege_cata.png",
	"siege_ram": "res://assets/characters/unit_portraits_20261214/siege_ram.png",
	"dragon_summon": "res://assets/characters/unit_portraits_20261214/dragon_summon.png",
}
var _standalone_portraits := {}


func _measured_portrait(key: String) -> Texture2D:
	if not PortraitAtlasRegions.REGIONS.has(key): return null
	var cache_key := "portrait_region|" + key
	if _cache.has(cache_key): return _cache[cache_key]
	var spec: Array = PortraitAtlasRegions.REGIONS[key]
	var atlas := _try_load(String(spec[0]))
	if atlas == null: return null
	var region: Rect2 = spec[1]
	if not Rect2(Vector2.ZERO, atlas.get_size()).encloses(region): return null
	var texture := AtlasTexture.new()
	texture.atlas = atlas
	texture.region = region
	texture.filter_clip = true
	_cache[cache_key] = texture
	return texture


func portrait_texture(key: String) -> Texture2D:
	if key == "guan_zhanchuan": return campaign_object_texture("official_warship","default","se")
	key = _ra(key)                  # 运行时别名
	key = ART_ALIAS.get(key, key)   # 被擒英雄等沿用本体脸
	if STANDALONE_PORTRAITS.has(key):   # 独立头像图（有就用）
		if not _standalone_portraits.has(key):
			_standalone_portraits[key] = _try_load(STANDALONE_PORTRAITS[key])
		if _standalone_portraits[key] != null:
			return _standalone_portraits[key]
	# Legacy AI sheets have uneven panel boundaries; uniform thirds include neighbours.
	var measured := _measured_portrait(key)
	if measured != null: return measured
	if _portraits_tex != null and PORTRAIT_CELLS.has(key):
		return _atlas(_portraits_tex, PORTRAIT_CELLS[key], 3, "p_" + key)
	if _portraits2_tex != null and PORTRAIT2_CELLS.has(key):
		return _atlas(_portraits2_tex, PORTRAIT2_CELLS[key], 3, "p2_" + key)
	if _portraits3_tex != null and PORTRAIT3_CELLS.has(key):
		return _atlas(_portraits3_tex, PORTRAIT3_CELLS[key], 3, "p3_" + key)
	if _portraits4_tex != null and PORTRAIT4_CELLS.has(key):
		return _atlas(_portraits4_tex, PORTRAIT4_CELLS[key], 3, "p4_" + key)
	if _portraits5_tex != null and PORTRAIT5_CELLS.has(key):
		return _atlas(_portraits5_tex, PORTRAIT5_CELLS[key], 3, "p5_" + key)
	if _portraits6_tex != null and PORTRAIT6_CELLS.has(key):
		return _atlas(_portraits6_tex, PORTRAIT6_CELLS[key], 3, "p6_" + key)
	if _portraits7_tex != null and PORTRAIT7_CELLS.has(key):
		return _atlas(_portraits7_tex, PORTRAIT7_CELLS[key], 3, "p7_" + key)
	if _portraits8_tex != null and PORTRAIT8_CELLS.has(key):
		return _atlas(_portraits8_tex, PORTRAIT8_CELLS[key], 3, "p8_" + key)
	if _portraits9_tex != null and PORTRAIT9_CELLS.has(key):
		return _atlas(_portraits9_tex, PORTRAIT9_CELLS[key], 3, "p9_" + key)
	if _portraits10_tex != null and PORTRAIT10_CELLS.has(key):
		return _atlas(_portraits10_tex, PORTRAIT10_CELLS[key], 3, "p10_" + key)
	if _portraits11_tex != null and PORTRAIT11_CELLS.has(key):
		return _atlas(_portraits11_tex, PORTRAIT11_CELLS[key], 3, "p11_" + key)
	if _portraits12_tex != null and PORTRAIT12_CELLS.has(key):
		return _atlas(_portraits12_tex, PORTRAIT12_CELLS[key], 3, "p12_" + key)
	if _portraits13_tex != null and PORTRAIT13_CELLS.has(key):
		return _atlas(_portraits13_tex, PORTRAIT13_CELLS[key], 3, "p13_" + key)
	if _portraits14_tex != null and PORTRAIT14_CELLS.has(key):
		return _atlas(_portraits14_tex, PORTRAIT14_CELLS[key], 3, "p14_" + key)
	if _portraits15_tex != null and PORTRAIT15_CELLS.has(key):
		return _atlas(_portraits15_tex, PORTRAIT15_CELLS[key], 3, "p15_" + key)
	if _portraits16_tex != null and PORTRAIT16_CELLS.has(key):
		return _atlas(_portraits16_tex, PORTRAIT16_CELLS[key], 3, "p16_" + key)
	if _portraits17_tex != null and PORTRAIT17_CELLS.has(key):
		return _atlas(_portraits17_tex, PORTRAIT17_CELLS[key], 3, "p17_" + key)
	if _portraits18_tex != null and PORTRAIT18_CELLS.has(key):
		return _atlas(_portraits18_tex, PORTRAIT18_CELLS[key], 3, "p18_" + key)
	return null


## 逐帧动画图集接口（混合动画的“逐帧”一侧）。
## 约定：assets/anim/<key>_<state>.png 为一条横向帧带（每帧为正方形），state ∈ idle/walk/attack。
## 四向资源使用 assets/anim/<key>_<state>_<se|sw|ne|nw>.png；也接受同名
## SpriteFrames .tres（default 动画，正方形 Texture2D 帧）。PNG 优先，旧无方向文件兼容回退。
## 选图顺序为：精确四向动作 > 旧同动作帧带 > 同方向idle。这样不会用一张
## 四向站姿遮住本来存在的走路/攻击动画；只有真正没有该动作时才保持四向站姿。
func campaign_tribute_cart_texture(direction: String) -> Texture2D:
	if direction not in CampaignArt.DIRECTIONS: return null
	var path := "res://assets/anim/tribute_ground_cart_20261017_idle_%s.tres" % direction
	var cache_key := "tribute_ground_prop|" + path
	if not _anim_cache.has(cache_key): _anim_cache[cache_key] = _load_generic_directional_frames(path)
	var frames: Array = _anim_cache[cache_key]
	return null if frames.is_empty() else frames[0]


func unit_anim_frames(key: String, state: String, direction := "", variant := "") -> Array:
	var persistent := _packed_unit_art or variant.is_empty()
	if not persistent:
		_refresh_unit_lookups()
	var cache := _battle_unit_animations if persistent else _frame_unit_animations
	var lookup := [key, state, direction, variant]
	if cache.has(lookup):
		return cache[lookup]
	var frames := _resolve_unit_anim_frames(key, state, direction, variant)
	if not frames.is_empty() or _packed_unit_art:
		cache[lookup] = frames
	return frames


func _resolve_unit_anim_frames(key: String, state: String, direction: String, variant: String) -> Array:
	if variant == GONGSUN_LATER_VARIANT:
		return [] if not direction.is_empty() and direction not in CampaignArt.DIRECTIONS else _gongsun_later_frames(key, state)
	if key == "jiang_menshen" and variant.is_empty() and direction.is_empty(): direction = "se"
	variant = _canonical_character_variant(key, variant)
	if not direction.is_empty() and direction not in CampaignArt.DIRECTIONS:
		return []
	var push_path := CampaignArt.native_tribute_push_path(key, variant, state, direction)
	if not push_path.is_empty():
		var push_cache_key := "native_tribute|" + push_path
		if not _anim_cache.has(push_cache_key):
			_anim_cache[push_cache_key] = _load_generic_directional_frames(push_path)
		return _anim_cache[push_cache_key]
	var wine_path := CampaignArt.native_wine_carry_path(key, variant, state, direction)
	if not wine_path.is_empty():
		var wine_cache_key := "native_wine|" + wine_path
		if not _anim_cache.has(wine_cache_key):
			_anim_cache[wine_cache_key] = _load_generic_directional_frames(wine_path)
		return _anim_cache[wine_cache_key]
	var ordinary := _ordinary_character_frames(key, state, direction, variant)
	if not ordinary.is_empty(): return ordinary
	var native_owner := CampaignArt.native_body_owner(variant)
	if not native_owner.is_empty():
		if key != native_owner: return []
		var native_path := CampaignArt.native_body_path(variant, state, direction)
		if native_path.is_empty(): return []
		# Canvas draw commands retain a texture RID, not the temporary resource.
		# Keep native frames alive between draws, including stationary captives.
		var native_cache_key := "native_body|" + native_path
		if not _anim_cache.has(native_cache_key):
			_anim_cache[native_cache_key] = _load_generic_directional_frames(native_path)
		return _anim_cache[native_cache_key]
	if not variant.is_empty():
		var bound_owner := CampaignArt.programmatic_bound_owner(variant)
		if not bound_owner.is_empty():
			if key != bound_owner: return []
			variant = ""
	if not variant.is_empty():
		# 战役variant必须给出合法方向；不再把空/非法方向悄悄改成SE。
		if direction not in CampaignArt.DIRECTIONS:
			return []
		var variant_path := CampaignArt.animation_path(variant, state, direction)
		if not variant_path.is_empty():
			var variant_cache_key := "campaign|%s|%s|%s" % [variant, state, direction]
			if _anim_cache.has(variant_cache_key): return _anim_cache[variant_cache_key]
			var variant_tex := _campaign_texture(variant_path)
			# 剧情NPC只有有依据的姿态时，保持本期造型，不能切回后期武器/甲胄。
			# 终态缺图交给绘制层用本期造型做程序化倒地，不能借通用英雄
			# 的另一套服装，也不能把仍存活的 down 当作死亡。
			if variant_tex == null and state not in ["idle", "death", "down"]:
				variant_tex = _campaign_texture(CampaignArt.animation_path(variant, "idle", direction))
			if variant_tex != null:
				var result: Array = []
				var frame_size := variant_tex.get_height()
				if frame_size > 0 and variant_tex.get_width() % frame_size == 0:
					for i in range(variant_tex.get_width() / frame_size):
						var frame := AtlasTexture.new()
						frame.atlas = variant_tex
						frame.region = Rect2(i * frame_size, 0, frame_size, frame_size)
						frame.filter_clip = true
						result.append(frame)
				_anim_cache[variant_cache_key] = result
				return result
			if state in ["death", "down"]:
				return [] # Keep this negative lookup out of the generic cache.
	key = _ra(key)                     # 运行时别名（场景新建单位借动画）
	key = SPRITE_ALIAS.get(key, key)   # 无专属走图的将领/兵种借同型官军逐帧
	var directional_ck := ""
	if direction in CampaignArt.DIRECTIONS:
		directional_ck = "unit|%s|%s|%s" % [key, state, direction]
		if _anim_cache.has(directional_ck):
			return _anim_cache[directional_ck]
		var directional_path := _resolve_generic_directional_path(key, state, direction)
		var directional_frames := _load_generic_directional_frames(directional_path)
		if not directional_frames.is_empty():
			SkirmishFrameAlignment.annotate(directional_frames, key, state, direction)
			_anim_cache[directional_ck] = directional_frames
			return directional_frames
	var ck := "legacy|%s|%s" % [key, state]
	if _anim_cache.has(ck):
		var cached_legacy: Array = _anim_cache[ck]
		if not cached_legacy.is_empty():
			if not directional_ck.is_empty():
				_anim_cache[directional_ck] = cached_legacy
			return cached_legacy
		# 旧动作确认不存在后，继续查同方向 idle 的最后回退。
		if not directional_ck.is_empty() and state not in ["idle", "death", "down"]:
			var cached_idle_path := _resolve_generic_directional_path(key, "idle", direction)
			var cached_idle_frames := _load_generic_directional_frames(cached_idle_path)
			if not cached_idle_frames.is_empty():
				SkirmishFrameAlignment.annotate(cached_idle_frames, key, "idle", direction)
				_anim_cache[directional_ck] = cached_idle_frames
				return cached_idle_frames
		if not directional_ck.is_empty():
			_anim_cache[directional_ck] = cached_legacy
		return cached_legacy
	var frames: Array = []
	var path := "res://assets/anim/%s_%s.png" % [key, state]
	if ResourceLoader.exists(path):
		var tex: Texture2D = load(path)
		var h := tex.get_height()
		var n := maxi(1, int(round(float(tex.get_width()) / float(h))))
		for i in range(n):
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(i * h, 0, h, h)
			at.filter_clip = true
			frames.append(at)
	_anim_cache[ck] = frames
	if not directional_ck.is_empty():
		if not frames.is_empty():
			_anim_cache[directional_ck] = frames
			return frames
		# 精确四向与旧同动作都缺失时，才允许四向 idle 作为最后回退。
		# death/down 仍严格隔离，不允许站立姿态冒充终态。
		if state not in ["idle", "death", "down"]:
			var idle_path := _resolve_generic_directional_path(key, "idle", direction)
			var idle_frames := _load_generic_directional_frames(idle_path)
			if not idle_frames.is_empty():
				SkirmishFrameAlignment.annotate(idle_frames, key, "idle", direction)
				_anim_cache[directional_ck] = idle_frames
				return idle_frames
		# 定向负查也落缓存；绝大多数旧素材不会因此每帧重复访问ResourceLoader。
		_anim_cache[directional_ck] = frames
	return frames


## A living prisoner has a dedicated pose, never idle/death or an aliased hero.
## Only the reviewed Han Tao body owns this route; campaign outfits remain isolated.
func unit_captured_frames(key: String, direction: String, variant := "") -> Array:
	if key != "han_tao" or not variant.is_empty() or direction not in CampaignArt.DIRECTIONS:
		return []
	var cache_key := "captured|%s|%s" % [key, direction]
	if _anim_cache.has(cache_key): return _anim_cache[cache_key]
	var path := _resolve_generic_directional_path(key, "captured", direction)
	var frames := _load_generic_directional_frames(path)
	_anim_cache[cache_key] = frames
	return frames


func _generic_directional_path(key: String, state: String, direction: String) -> String:
	if direction not in CampaignArt.DIRECTIONS:
		return ""
	return "res://assets/anim/%s_%s_%s.png" % [key, state, direction]


func _resolve_generic_directional_path(key: String, state: String, direction: String) -> String:
	if direction not in CampaignArt.DIRECTIONS:
		return ""
	var cache_key := "%s|%s|%s" % [key, state, direction]
	if _generic_directional_path_cache.has(cache_key):
		return String(_generic_directional_path_cache[cache_key])
	var path := _generic_directional_path(key, state, direction)
	# Keep legacy PNGs as provenance while these reviewed batches use native
	# atlas sequences. All other units retain their existing PNG-first routing.
	if key in ["guan_zhanzi", "siege_cata", "zhu_qi", "zhu_gong", "zhu_keke", "gou_lian", "lian_huan_ma", "xu_ning", "han_tao"]:
		var authored_path := path.get_basename() + ".tres"
		if _prepare_directional_frames(authored_path):
			_generic_directional_path_cache[cache_key] = authored_path
			return authored_path
	if not ResourceLoader.exists(path):
		# Native transparent cutouts retain their original pixels. SpriteFrames
		# resources provide frame order and AtlasTexture padding at draw time.
		path = path.get_basename() + ".tres"
		if not _prepare_directional_frames(path):
			path = ""
	_generic_directional_path_cache[cache_key] = path
	return path


const ART_ICON_PATHS := {
	"liu_tang_q": "res://assets/ui/liu_tang_pudao_skills_20261016/liu_tang_q.png",
	"ruan_xiaowu_q": "res://assets/ui/ruan_xiaowu_skills_20261016/ruan_xiaowu_q.png",
	"ruan_xiaowu_w": "res://assets/ui/ruan_xiaowu_skills_20261016/ruan_xiaowu_w.png",
	"ruan_xiaowu_e": "res://assets/ui/ruan_xiaowu_skills_20261016/ruan_xiaowu_e.png",
	"ruan_xiaowu_r": "res://assets/ui/ruan_xiaowu_skills_20261016/ruan_xiaowu_r.png",
	"liu_tang_w": "res://assets/ui/liu_tang_pudao_skills_20261016/liu_tang_w.png",
	"liu_tang_e": "res://assets/ui/liu_tang_pudao_skills_20261016/liu_tang_e.png",
	"liu_tang_r": "res://assets/ui/liu_tang_pudao_skills_20261016/liu_tang_r.png",
	"ruan_xiaoqi_q": "res://assets/ui/ruan_xiaoqi_spear_skills_20261016/ruan_xiaoqi_q.png",
	"ruan_xiaoqi_w": "res://assets/ui/ruan_xiaoqi_spear_skills_20261016/ruan_xiaoqi_w.png",
	"ruan_xiaoqi_e": "res://assets/ui/ruan_xiaoqi_spear_skills_20261016/ruan_xiaoqi_e.png",
	"ruan_xiaoqi_r": "res://assets/ui/ruan_xiaoqi_spear_skills_20261016/ruan_xiaoqi_r.png",
	"shi_en_q": "res://assets/ui/shi_en_staff_skills_20261015/shi_en_q.png",
	"shi_en_w": "res://assets/ui/shi_en_staff_skills_20261015/shi_en_w.png",
	"shi_en_e": "res://assets/ui/shi_en_staff_skills_20261015/shi_en_e.png",
	"shi_en_r": "res://assets/ui/shi_en_staff_skills_20261015/shi_en_r.png",
	"song_rally": "res://assets/ui/skills_v2/song_rally_v2.png",
	"song_banner": "res://assets/ui/skills_v2/song_banner_v2.png",
	"song_fire": "res://assets/ui/skills_v2/song_fire_v2.png",
	"song_lead": "res://assets/ui/skills_v2/song_lead_v2.png",
	"lin_thrust": "res://assets/ui/skills_v2/lin_thrust_v2.png",
	"lin_sweep": "res://assets/ui/skills_v2/lin_sweep_v2.png",
	"lin_predator": "res://assets/ui/skills_v2/lin_predator_v2.png",
	"lin_chrono": "res://assets/ui/skills_v2/lin_chrono_v2.png",
	"hua_blink": "res://assets/ui/skills_v2/hua_blink_v2.png",
	"hua_rain": "res://assets/ui/skills_v2/hua_rain_v2.png",
	"hua_pin": "res://assets/ui/skills_v2/hua_pin_v2.png",
	"hua_blade": "res://assets/ui/skills_v2/hua_blade_v2.png",
	"li_axes": "res://assets/ui/skills_v2/li_axes_v2.png",
	"li_charge": "res://assets/ui/skills_v2/li_charge_v2.png",
	"li_brawn": "res://assets/ui/skills_v2/li_brawn_v2.png",
	"li_fury": "res://assets/ui/skills_v2/li_fury_v2.png",
	"gong_blackrain": "res://assets/ui/skills_v2/gong_blackrain_v2.png",
	"gong_icewall": "res://assets/ui/skills_v2/gong_icewall_v2.png",
	"gong_slow": "res://assets/ui/skills_v2/gong_slow_v2.png",
	"gong_dragon": "res://assets/ui/skills_v2/gong_dragon_v2.png",
	"wu_tigers": "res://assets/ui/skills_v2/wu_tigers_v2.png",
	"wu_wine": "res://assets/ui/skills_v2/wu_wine_v2.png",
	"wu_blades": "res://assets/ui/skills_v2/wu_blades_v2.png",
	"wu_drunkgod": "res://assets/ui/skills_v2/wu_drunkgod_v2.png",
	# 2026-12-14 全战役与核心名将技能古铜圆徽补全（100 枚专属新图 + 经典单技能别名复用）
	"lu_zhishen_q": "res://assets/ui/skills_v2/lu_zhishen_q_v2.png",
	"lu_zhishen_w": "res://assets/ui/skills_v2/lu_zhishen_w_v2.png",
	"lu_zhishen_e": "res://assets/ui/skills_v2/lu_zhishen_e_v2.png",
	"lu_zhishen_r": "res://assets/ui/skills_v2/lu_zhishen_r_v2.png",
	"wu_yong_q": "res://assets/ui/skills_v2/wu_yong_q_v2.png",
	"wu_yong_w": "res://assets/ui/skills_v2/wu_yong_w_v2.png",
	"wu_yong_e": "res://assets/ui/skills_v2/wu_yong_e_v2.png",
	"wu_yong_r": "res://assets/ui/skills_v2/wu_yong_r_v2.png",
	"bai_sheng_q": "res://assets/ui/skills_v2/bai_sheng_q_v2.png",
	"bai_sheng_w": "res://assets/ui/skills_v2/bai_sheng_w_v2.png",
	"bai_sheng_e": "res://assets/ui/skills_v2/bai_sheng_e_v2.png",
	"bai_sheng_r": "res://assets/ui/skills_v2/bai_sheng_r_v2.png",
	"ruan_brother_q": "res://assets/ui/skills_v2/ruan_brother_q_v2.png",
	"ruan_brother_w": "res://assets/ui/skills_v2/ruan_brother_w_v2.png",
	"ruan_brother_e": "res://assets/ui/skills_v2/ruan_brother_e_v2.png",
	"ruan_brother_r": "res://assets/ui/skills_v2/ruan_brother_r_v2.png",
	"mengzhou_punch": "res://assets/ui/skills_v2/mengzhou_punch_v2.png",
	"mengzhou_step": "res://assets/ui/skills_v2/mengzhou_step_v2.png",
	"mengzhou_kick": "res://assets/ui/skills_v2/mengzhou_kick_v2.png",
	"mengzhou_breath": "res://assets/ui/skills_v2/mengzhou_breath_v2.png",
	"dai_zong_q": "res://assets/ui/skills_v2/dai_zong_q_v2.png",
	"dai_zong_w": "res://assets/ui/skills_v2/dai_zong_w_v2.png",
	"dai_zong_e": "res://assets/ui/skills_v2/dai_zong_e_v2.png",
	"dai_zong_r": "res://assets/ui/skills_v2/dai_zong_r_v2.png",
	"zhang_shun_q": "res://assets/ui/skills_v2/zhang_shun_q_v2.png",
	"zhang_shun_w": "res://assets/ui/skills_v2/zhang_shun_w_v2.png",
	"zhang_shun_e": "res://assets/ui/skills_v2/zhang_shun_e_v2.png",
	"zhang_shun_r": "res://assets/ui/skills_v2/zhang_shun_r_v2.png",
	"yan_shun_q": "res://assets/ui/skills_v2/yan_shun_q_v2.png",
	"yan_shun_w": "res://assets/ui/skills_v2/yan_shun_w_v2.png",
	"yan_shun_e": "res://assets/ui/skills_v2/yan_shun_e_v2.png",
	"yan_shun_r": "res://assets/ui/skills_v2/yan_shun_r_v2.png",
	"zhang_heng_q": "res://assets/ui/skills_v2/zhang_heng_q_v2.png",
	"zhang_heng_w": "res://assets/ui/skills_v2/zhang_heng_w_v2.png",
	"zhang_heng_e": "res://assets/ui/skills_v2/zhang_heng_e_v2.png",
	"zhang_heng_r": "res://assets/ui/skills_v2/zhang_heng_r_v2.png",
	"shi_xiu_q": "res://assets/ui/skills_v2/shi_xiu_q_v2.png",
	"shi_xiu_w": "res://assets/ui/skills_v2/shi_xiu_w_v2.png",
	"shi_xiu_e": "res://assets/ui/skills_v2/shi_xiu_e_v2.png",
	"shi_xiu_r": "res://assets/ui/skills_v2/shi_xiu_r_v2.png",
	"hu_sanniang_q": "res://assets/ui/skills_v2/hu_sanniang_q_v2.png",
	"hu_sanniang_w": "res://assets/ui/skills_v2/hu_sanniang_w_v2.png",
	"hu_sanniang_e": "res://assets/ui/skills_v2/hu_sanniang_e_v2.png",
	"hu_sanniang_r": "res://assets/ui/skills_v2/hu_sanniang_r_v2.png",
	"sun_li_q": "res://assets/ui/skills_v2/sun_li_q_v2.png",
	"sun_li_w": "res://assets/ui/skills_v2/sun_li_w_v2.png",
	"sun_li_e": "res://assets/ui/skills_v2/sun_li_e_v2.png",
	"sun_li_r": "res://assets/ui/skills_v2/sun_li_r_v2.png",
	"xu_ning_q": "res://assets/ui/skills_v2/xu_ning_q_v2.png",
	"xu_ning_w": "res://assets/ui/skills_v2/xu_ning_w_v2.png",
	"xu_ning_e": "res://assets/ui/skills_v2/xu_ning_e_v2.png",
	"xu_ning_r": "res://assets/ui/skills_v2/xu_ning_r_v2.png",
	"tang_long_q": "res://assets/ui/skills_v2/tang_long_q_v2.png",
	"tang_long_w": "res://assets/ui/skills_v2/tang_long_w_v2.png",
	"tang_long_e": "res://assets/ui/skills_v2/tang_long_e_v2.png",
	"tang_long_r": "res://assets/ui/skills_v2/tang_long_r_v2.png",
	"lu_junyi_q": "res://assets/ui/skills_v2/lu_junyi_q_v2.png",
	"lu_junyi_w": "res://assets/ui/skills_v2/lu_junyi_w_v2.png",
	"lu_junyi_e": "res://assets/ui/skills_v2/lu_junyi_e_v2.png",
	"lu_junyi_r": "res://assets/ui/skills_v2/lu_junyi_r_v2.png",
	"chai_jin_q": "res://assets/ui/skills_v2/chai_jin_q_v2.png",
	"chai_jin_w": "res://assets/ui/skills_v2/chai_jin_w_v2.png",
	"chai_jin_e": "res://assets/ui/skills_v2/chai_jin_e_v2.png",
	"chai_jin_r": "res://assets/ui/skills_v2/chai_jin_r_v2.png",
	"yue_he_q": "res://assets/ui/skills_v2/yue_he_q_v2.png",
	"yue_he_w": "res://assets/ui/skills_v2/yue_he_w_v2.png",
	"yue_he_e": "res://assets/ui/skills_v2/yue_he_e_v2.png",
	"yue_he_r": "res://assets/ui/skills_v2/yue_he_r_v2.png",
	"shi_qian_q": "res://assets/ui/skills_v2/shi_qian_q_v2.png",
	"shi_qian_w": "res://assets/ui/skills_v2/shi_qian_w_v2.png",
	"shi_qian_e": "res://assets/ui/skills_v2/shi_qian_e_v2.png",
	"shi_qian_r": "res://assets/ui/skills_v2/shi_qian_r_v2.png",
	"guan_sheng_q": "res://assets/ui/skills_v2/guan_sheng_q_v2.png",
	"guan_sheng_w": "res://assets/ui/skills_v2/guan_sheng_w_v2.png",
	"guan_sheng_e": "res://assets/ui/skills_v2/guan_sheng_e_v2.png",
	"guan_sheng_r": "res://assets/ui/skills_v2/guan_sheng_r_v2.png",
	"qin_ming_q": "res://assets/ui/skills_v2/qin_ming_q_v2.png",
	"qin_ming_w": "res://assets/ui/skills_v2/qin_ming_w_v2.png",
	"qin_ming_e": "res://assets/ui/skills_v2/qin_ming_e_v2.png",
	"qin_ming_r": "res://assets/ui/skills_v2/qin_ming_r_v2.png",
	"yang_zhi_q": "res://assets/ui/skills_v2/yang_zhi_q_v2.png",
	"yang_zhi_w": "res://assets/ui/skills_v2/yang_zhi_w_v2.png",
	"yang_zhi_e": "res://assets/ui/skills_v2/yang_zhi_e_v2.png",
	"yang_zhi_r": "res://assets/ui/skills_v2/yang_zhi_r_v2.png",
	"hu_yanzhuo_q": "res://assets/ui/skills_v2/hu_yanzhuo_q_v2.png",
	"hu_yanzhuo_w": "res://assets/ui/skills_v2/hu_yanzhuo_w_v2.png",
	"hu_yanzhuo_e": "res://assets/ui/skills_v2/hu_yanzhuo_e_v2.png",
	"hu_yanzhuo_r": "res://assets/ui/skills_v2/hu_yanzhuo_r_v2.png",
	"zhang_qing_q": "res://assets/ui/skills_v2/zhang_qing_q_v2.png",
	"zhang_qing_w": "res://assets/ui/skills_v2/zhang_qing_w_v2.png",
	"zhang_qing_e": "res://assets/ui/skills_v2/zhang_qing_e_v2.png",
	"zhang_qing_r": "res://assets/ui/skills_v2/zhang_qing_r_v2.png",
	"guan_barrage": "res://assets/ui/skills_v2/guan_barrage_v2.png",
	"guan_charge": "res://assets/ui/skills_v2/guan_charge_v2.png",
	"guan_valor": "res://assets/ui/skills_v2/guan_valor_v2.png",
	"guan_rally": "res://assets/ui/skills_v2/guan_rally_v2.png",
	"chao_rally": "res://assets/ui/skills_v2/chao_rally_v2.png",
	"shi_xiu_path": "res://assets/ui/skills_v2/shi_xiu_path_v2.png",
	"luan_smash": "res://assets/ui/skills_v2/luan_smash_v2.png",
	"guan_fury": "res://assets/ui/skills_v2/guan_fury_v2.png",
	# 经典模式/战役单技能别名复用对应专属古铜圆徽
	"wu_fire": "res://assets/ui/skills_v2/song_fire_v2.png",
	"lu_sweep": "res://assets/ui/skills_v2/lu_zhishen_e_v2.png",
	"dai_dash": "res://assets/ui/skills_v2/dai_zong_q_v2.png",
	"zhang_stone": "res://assets/ui/skills_v2/zhang_qing_q_v2.png",
	"zhang_drag": "res://assets/ui/skills_v2/zhang_shun_w_v2.png",
	"xu_drill": "res://assets/ui/skills_v2/xu_ning_q_v2.png",
	"bai_drug": "res://assets/ui/skills_v2/bai_sheng_w_v2.png",
	"liu_cleave": "res://assets/ui/liu_tang_pudao_skills_20261016/liu_tang_q.png",
	"li_berserk": "res://assets/ui/skills_v2/li_fury_v2.png",
	"gongsun_thunder": "res://assets/ui/skills_v2/qin_ming_w_v2.png",
	"hu_whips": "res://assets/ui/skills_v2/hu_yanzhuo_w_v2.png",
	"wu_kick": "res://assets/ui/skills_v2/mengzhou_kick_v2.png",
	"tong_drums": "res://assets/ui/skills_v2/guan_rally_v2.png",
	"jd_charge": "res://assets/ui/skills_v2/guan_charge_v2.png",
	"jd_valor": "res://assets/ui/skills_v2/guan_valor_v2.png",
	"jd_lance": "res://assets/ui/skills_v2/luan_smash_v2.png",
}


var _prefetched_opening_textures: Dictionary[String, Texture2D] = {}
var _gao_opening_art_requested := false
var _menu_surface_requests: Dictionary[String, bool] = {}

# Estimate mipmapped RGBA bytes for prefetched frames the battle has yet to request.
const CLASSIC_PREFETCH_TEXTURE_BUDGET := 320 * 1024 * 1024
var _classic_prefetch_owner_id := 0
var _classic_prefetch_wave := -1
var _classic_prefetch_active := false
var _classic_prefetch_paths: Dictionary[String, String] = {}
var _classic_prepared_frames: Dictionary[String, Dictionary] = {}
var _classic_texture_users: Dictionary[Texture2D, int] = {}
var _classic_prepared_bytes := 0

# Only the packed Windows BC7 imports are eligible for cross-battle reuse.
# Two 2508² base-only sheets and six 1254² mip chains total <25 MiB.
# Keep the backing pixels in the shared opening cache, never the battle's
# SpriteFrames, queue, owner, or direction-specific AtlasTexture objects.
const CLASSIC_SHARED_SHEETS := {
	"res://assets/characters/art_full_20260916/guan_dao_hurt_direction4.png": 2508,
	"res://assets/characters/art_full_20260916/guan_gong_hurt_direction4.png": 2508,
	"res://assets/characters/siege_cata_direction4_20261004/idle.png": 1254,
	"res://assets/characters/siege_cata_direction4_20261004/raise.png": 1254,
	"res://assets/characters/siege_cata_direction4_20261004/recover.png": 1254,
	"res://assets/characters/siege_cata_direction4_20261004/release.png": 1254,
	"res://assets/characters/siege_cata_direction4_20261004/walk_a.png": 1254,
	"res://assets/characters/siege_cata_direction4_20261004/walk_b_v2.png": 1254,
}


func ability_icon_path(ability_id: String) -> String:
	return String(ART_ICON_PATHS.get(ability_id, ""))


func ability_icon_texture(path: String) -> Texture2D:
	if _prefetched_opening_textures.has(path):
		return _prefetched_opening_textures[path]
	return load(path) as Texture2D


## The opening cast starts facing southeast. Load the frames that the normal
## animation lookup will use on the first draw while the loading view is active.
func request_campaign_opening_frames(level_id: String) -> Dictionary[String, String]:
	var variants: Array[String] = []
	var paths: Dictionary[String, String] = {}
	if level_id == "level1":
		for key: String in CampaignArt.HUANGNIGANG_MERCHANTS:
			variants.append("hn_" + key)
		# 黄泥冈开场杨志押送队立即行军，提前预载杨志与新四向押送/卖酒单位常用朝向避免首步解码卡顿。
		for uk1: String in ["yang_zhi", "jun_han", "lao_duguan", "yu_hou", "bai_sheng"]:
			for dir_y: String in ["se", "nw"]:
				for st_y: String in ["idle", "walk"]:
					var yp := _generic_directional_path(uk1, st_y, dir_y)
					paths[yp if ResourceLoader.exists(yp) else yp.get_basename() + ".tres"] = "entry_action"
	elif level_id == "level2":
		for uk2: String in ["li_kui", "dai_zong", "zhang_shun", "zhang_heng", "guan_laozi"]:
			for dir2: String in ["se", "sw"]:
				for st2: String in ["idle", "walk"]:
					paths[_generic_directional_path(uk2, st2, dir2)] = "entry_action"
	elif level_id == "level3":
		variants.assign(CampaignArt.NATIVE_BOUND_VARIANTS.keys())
		var path := _ordinary_character_path("lin_chong", "idle", "se")
		paths[path] = "ordinary_character|" + path
		for uk3: String in ["yan_shun", "shi_xiu", "luan_tingyu", "liang_dao", "liang_qiang", "liang_gong"]:
			for dir3: String in ["se", "sw"]:
				for st3: String in ["idle", "walk"]:
					paths[_generic_directional_path(uk3, st3, dir3)] = "entry_action"
	elif level_id == "level4":
		for uk4: String in ["liang_dao", "liang_qiang", "liang_ma", "siege_ram"]:
			for dir4: String in ["se", "sw"]:
				for st4: String in ["idle", "walk"]:
					paths[_generic_directional_path(uk4, st4, dir4)] = "entry_action"
	elif level_id == "level5":
		var liu_idle := _ordinary_character_path("liu_tang", "idle", "se")
		paths[liu_idle] = "ordinary_character|" + liu_idle
		paths["res://assets/anim/gongsun_sheng_idle.png"] = "gongsun_later|idle"
		for key in ["wu_yong", "lou_luo"]:
			if _anim_cache.has("unit|%s|idle|se" % key):
				continue
			var path := _generic_directional_path(key, "idle", "se")
			if not ResourceLoader.exists(path):
				path = path.get_basename() + ".tres"
			# Let normal lookup apply its direction checks and frame alignment.
			paths[path] = "validated|" + path
		for uk5: String in ["liang_dao", "liang_qiang", "liang_gong", "liang_ma", "guan_musket", "siege_ram"]:
			for dir5: String in ["se", "sw"]:
				for st5: String in ["idle", "walk"]:
					paths[_generic_directional_path(uk5, st5, dir5)] = "entry_action"
	for variant in variants:
		var path := CampaignArt.native_body_path(variant, "idle", "se")
		paths[path] = "native_body|" + path
	# These first movement orders otherwise decode several full sheets at
	# once in Unit._draw. Let the normal lookup select and annotate frames.
	var leader: String = {"level1":"chao_gai", "level2":"chao_gai", "level3":"song_jiang",
			"level4":"song_jiang", "level5":"song_jiang", "level8":"wu_yong"}.get(level_id, "")
	if not leader.is_empty() and _packed_unit_art:
		for direction: String in CampaignArt.DIRECTIONS:
			var path: String
			if level_id == "level1":
				path = CampaignArt.native_body_path("hn_chao_gai", "walk", direction)
				if _anim_cache.has("native_body|" + path): continue
			else:
				if _anim_cache.has("unit|%s|walk|%s" % [leader, direction]): continue
				var png := _generic_directional_path(leader, "walk", direction)
				path = png if ResourceLoader.exists(png) else png.get_basename() + ".tres"
			paths[path] = "entry_action"
	if level_id == "level6":
		for direction: String in CampaignArt.DIRECTIONS:
			for state: String in ["walk", "attack", "hurt", "death"]:
				paths["res://assets/campaign/anim/lu_zhishen_rescue_%s_%s.png" % [state, direction]] = "entry_action"
			for st_esc: String in ["attack", "hurt", "death"]:
				paths["res://assets/campaign/anim/dong_chao_escort_%s_%s.png" % [st_esc, direction]] = "entry_action"
				paths["res://assets/campaign/anim/xue_ba_escort_%s_%s.png" % [st_esc, direction]] = "entry_action"
		# 野猪林开场林冲与董超/薛霸沿林道行进，提前预载护送队 SE/NW 站走帧消除首步停顿。
		for escort_v: String in ["lin_chong_prisoner", "dong_chao_escort", "xue_ba_escort"]:
			for dir_e: String in ["se", "nw"]:
				for st_e: String in ["idle", "walk"]:
					paths[CampaignArt.animation_path(escort_v, st_e, dir_e)] = "entry_action"
	elif level_id == "level7":
		for direction: String in CampaignArt.DIRECTIONS:
			paths["res://assets/campaign/anim/jiang_menshen_fists_death_%s.png" % direction] = "entry_action"
			paths["res://assets/campaign/anim/jiang_menshen_fists_attack_%s.png" % direction] = "entry_action"
		for dir7: String in ["se", "sw"]:
			for st7: String in ["idle", "walk", "attack"]:
				paths[_generic_directional_path("jiang_thug", st7, dir7)] = "entry_action"
	if level_id == "level8":
		if _packed_unit_art:
			# The first exchange at the gate shares one large hurt atlas across
			# four directions. Decode it alongside the opening assets, not on hit.
			for direction: String in CampaignArt.DIRECTIONS:
				if not _anim_cache.has("unit|guan_dao|hurt|%s" % direction):
					paths["res://assets/anim/guan_dao_hurt_%s.tres" % direction] = "entry_action"
			for action in ["guan_dao_attack_sw", "guan_dao_death_sw"]:
				paths["res://assets/anim/%s.png" % action] = "entry_action"
		for direction: String in CampaignArt.DIRECTIONS:
			paths[_generic_directional_path("liang_gong", "attack", direction)] = "entry_action"
			paths[_generic_directional_path("liang_dao", "attack", direction)] = "entry_action"
		for dir8: String in ["se", "sw"]:
			paths[_generic_directional_path("liang_qiang", "attack", dir8)] = "entry_action"
		for dir8m: String in ["sw", "nw"]:
			for st8m: String in ["idle", "walk", "attack"]:
				paths[_generic_directional_path("guan_musket", st8m, dir8m)] = "entry_action"
	var requests: Dictionary[String, String] = {}
	for path in paths:
		if path.is_empty() or _anim_cache.has(paths[path]) or not ResourceLoader.exists(path):
			continue
		if ResourceLoader.load_threaded_request(path) == OK:
			requests[path] = paths[path]
	return requests


# Pin the ResourceLoader entries only for this battle. Unused directions
# leave with it, while frames actually drawn follow the ordinary Art caches.
func retain_entry_actions(battle: Node, actions: Array[Resource]) -> void:
	if not actions.is_empty():
		battle.tree_exiting.connect(func(): actions.clear(), CONNECT_ONE_SHOT)


func cache_prepared_opening_frames(cache_key: String, resource: Resource) -> void:
	if resource == null or _anim_cache.has(cache_key):
		return
	var frames := _decode_directional_frames(resource)
	if not frames.is_empty():
		_anim_cache[cache_key] = frames


func request_huangnigang_opening_portraits() -> Array[String]:
	var requests: Array[String] = []
	for key: String in CampaignArt.HUANGNIGANG_MERCHANTS:
		var path: String = CHAPTER_PORTRAITS["hn_" + key]
		if _prefetched_opening_textures.has(path) or not ResourceLoader.exists(path):
			continue
		if ResourceLoader.load_threaded_request(path, "Texture2D") == OK:
			requests.append(path)
	return requests


func cache_prepared_opening_texture(path: String, texture: Texture2D) -> void:
	if texture != null:
		_prefetched_opening_textures[path] = texture


## Keep the requested art alive through the picker button. An actual launch
## still collects its own request and passes the art through the usual caches.
func prefetch_huangnigang_preview(preview: Array[Resource]) -> void:
	var frames := request_campaign_opening_frames("level1")
	var paths := request_huangnigang_opening_portraits()
	paths.append_array(frames.keys())
	for path in paths:
		_retain_opening_preview.call_deferred(path, preview)


func _retain_opening_preview(path: String, preview: Array[Resource]) -> void:
	var resource := await _collect_menu_request(path)
	if resource != null:
		preview.append(resource)


## Keep one outstanding request and drain it even if the picker closes.
## Check at most one imported texture per rendered frame.
func prefetch_scenery_preview(level_id: String, active: Callable) -> bool:
	var environment := load("res://scripts/campaign_environment.gd")
	for path: String in environment.opening_scenery_texture_paths(level_id):
		if AppLifecycle.quit_started() or not active.call():
			return false
		var texture := ResourceLoader.get_cached_ref(path) as Texture2D
		if texture == null:
			if ResourceLoader.load_threaded_request(path, "Texture2D") != OK:
				continue
			texture = (await _collect_menu_request(path)) as Texture2D
			if AppLifecycle.quit_started() or not active.call():
				return false
		if texture != null and CampaignEnvironmentArt.prepare_png_calibration(texture):
			await RenderingServer.frame_post_draw
	return true


## Five shared terrain textures can be reused by later battles in this process.
func prefetch_menu_surfaces(level_ids: Array) -> void:
	if OS.get_name() != "Windows" or DisplayServer.get_name() == "headless" or AppLifecycle.quit_started():
		return
	# The picker has rendered. Read the minimap atlas before competing texture uploads start.
	_prepare_terrain_image()
	for level_id: String in level_ids:
		for path in CampaignEnvironmentArt.surface_texture_paths(level_id):
			if _prefetched_opening_textures.has(path) or _menu_surface_requests.has(path):
				continue
			if ResourceLoader.load_threaded_request(path, "Texture2D") == OK:
				_menu_surface_requests[path] = true
				_collect_menu_surface.call_deferred(path)


func _collect_menu_surface(path: String) -> void:
	var texture := (await _collect_menu_request(path)) as Texture2D
	cache_prepared_opening_texture(path, texture)
	_menu_surface_requests.erase(path)


func _collect_menu_request(path: String) -> Resource:
	var status := ResourceLoader.load_threaded_get_status(path)
	while status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await get_tree().process_frame
		status = ResourceLoader.load_threaded_get_status(path)
	# A successful request owns one reference even if a launch requests it too.
	return ResourceLoader.load_threaded_get(path) if status != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE else null


func discard_battle_opening_requests(paths: Array[String]) -> void:
	for path in paths:
		_collect_menu_request.call_deferred(path)


func prefetch_gao_opening_art() -> void:
	if _gao_opening_art_requested or DisplayServer.get_name() == "headless":
		return
	_gao_opening_art_requested = true
	var paths: Dictionary[String, String] = {}
	if OS.get_name() == "Windows":
		for key in ["wu_yong", "song_jiang", "liu_tang"]:
			paths[STANDALONE_PORTRAITS[key]] = ""
		paths[GONGSUN_LATER_PORTRAIT] = ""
		var wu_walk := _generic_directional_path("wu_yong", "walk", "se")
		if not ResourceLoader.exists(wu_walk):
			paths[wu_walk.get_basename() + ".tres"] = "unit|wu_yong|walk|se"
		for ability_id in ["liu_tang_q", "liu_tang_w", "liu_tang_e", "liu_tang_r"]:
			paths[ability_icon_path(ability_id)] = ""
	var actions_by_unit := {"liu_tang": ["walk", "attack"], "wu_yong": ["attack"]}
	for key: String in actions_by_unit:
		var family: Dictionary = ORDINARY_CHARACTER_FAMILIES.get(key, {})
		for state: String in actions_by_unit[key]:
			for direction: String in CampaignArt.DIRECTIONS:
				var stem := _generic_directional_path(String(family.get(state, key)), state, direction)
				if not family.has(state) and ResourceLoader.exists(stem):
					continue
				var path := stem.get_basename() + ".tres"
				paths[path] = "ordinary_character|" + path if family.has(state) else "unit|%s|%s|%s" % [key, state, direction]
	if OS.get_name() == "Windows":
		# These turns first appear as the official fleet approaches the harbor.
		for direction in ["nw", "sw"]:
			paths[CampaignArt.object_direction_path("official_warship", "default", direction)] = ""
	if not paths.is_empty():
		_prefetch_opening_art.call_deferred(paths)


func _prefetch_opening_art(paths: Dictionary[String, String]) -> void:
	for path in paths:
		# Do not hold up the first scene frame or start another request on exit.
		await get_tree().process_frame
		if AppLifecycle.quit_started():
			return
		var prepared_key := "validated|" + path
		if _anim_cache.has(prepared_key) or _anim_cache.has(paths[path]) or not ResourceLoader.exists(path):
			continue
		var is_texture := paths[path].is_empty()
		var resource_type := "Texture2D" if is_texture else "SpriteFrames"
		if ResourceLoader.load_threaded_request(path, resource_type) != OK:
			continue
		var status := ResourceLoader.load_threaded_get_status(path)
		while status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await get_tree().process_frame
			status = ResourceLoader.load_threaded_get_status(path)
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			var resource := ResourceLoader.load_threaded_get(path)
			if is_texture:
				cache_prepared_opening_texture(path, resource as Texture2D)
				continue
			var frames := _decode_directional_frames(resource)
			if not frames.is_empty() and not _anim_cache.has(paths[path]):
				_anim_cache[prepared_key] = frames
				clear_resolved_unit_art()


## Classic defense gives the background loader the actual upcoming unit types.
## Keep the ordinary animation lookup in charge of art selection and alignment.
func prefetch_classic_defense_art(battle: Node, wave: int) -> void:
	var owner := battle.get_instance_id()
	if (_classic_prefetch_owner_id == owner and _classic_prefetch_wave == wave) \
			or DisplayServer.get_name() == "headless" or AppLifecycle.quit_started():
		return
	if _classic_prefetch_owner_id != owner:
		_release_classic_prefetch_frames()
		_classic_prefetch_owner_id = owner
		battle.tree_exiting.connect(_clear_classic_prefetch.bind(owner), CONNECT_ONE_SHOT)
	_classic_prefetch_wave = wave
	_classic_prefetch_paths.clear()
	var keys := {}
	var enemies := {}
	for unit_v in battle.units:
		if not is_instance_valid(unit_v):
			continue
		var unit: Unit = unit_v
		if unit.hp <= 0.0 or not unit.art_variant.is_empty():
			continue
		if unit.faction == Unit.FACTION_GUAN and not unit.is_building:
			enemies[unit.key] = true
		if unit.is_hero or (unit.faction == Unit.FACTION_LIANG and not unit.is_building and not unit.is_resource):
			keys[unit.key] = true
	for lane: Dictionary in battle.level.next_wave_forecast(battle.enemy_count_mult()):
		for key: String in lane.groups:
			enemies[key] = true
	# A single opening attack can trigger hurt sprites for several enemy types.
	_queue_classic_animations(enemies, "hurt")
	keys.merge(enemies)
	for state: String in ["walk", "attack", "idle", "hurt", "death"]:
		_queue_classic_animations(keys, state)
	if not _classic_prefetch_active:
		_classic_prefetch_active = true
		_drain_classic_prefetch.call_deferred()


func _queue_classic_animations(keys: Dictionary, state: String) -> void:
	for key: String in keys:
		if not _canonical_character_variant(key, "").is_empty():
			continue
		var alias_key := _ra(key)
		var generic_key: String = SPRITE_ALIAS.get(alias_key, alias_key)
		for direction: String in CampaignArt.DIRECTIONS:
			var ordinary := _ordinary_character_path(key, state, direction)
			if not ordinary.is_empty():
				_classic_prefetch_paths[ordinary] = "ordinary_character|" + ordinary
				continue
			var png := _generic_directional_path(generic_key, state, direction)
			var tres := png.get_basename() + ".tres"
			var prefer_tres := generic_key in ["guan_zhanzi", "siege_cata", "zhu_qi", "zhu_gong", "zhu_keke", "gou_lian", "lian_huan_ma", "xu_ning", "han_tao"]
			var native := tres
			if not prefer_tres and ResourceLoader.exists(png):
				native = png
			elif not ResourceLoader.exists(tres) and ResourceLoader.exists(png):
				native = png
			_classic_prefetch_paths[native] = "unit|%s|%s|%s" % [generic_key, state, direction]


func _clear_classic_prefetch(owner: int) -> void:
	if _classic_prefetch_owner_id == owner:
		_classic_prefetch_owner_id = 0
		_classic_prefetch_wave = -1
		_classic_prefetch_paths.clear()
		_release_classic_prefetch_frames()


func _drain_classic_prefetch() -> void:
	while not _classic_prefetch_paths.is_empty() and not AppLifecycle.quit_started():
		await get_tree().process_frame
		if _classic_prefetch_paths.is_empty() or AppLifecycle.quit_started():
			break
		if _classic_prepared_bytes >= CLASSIC_PREFETCH_TEXTURE_BUDGET:
			continue
		var path: String = _classic_prefetch_paths.keys()[0]
		var cache_key := _classic_prefetch_paths[path]
		_classic_prefetch_paths.erase(path)
		if _classic_prepared_frames.has(path) or _anim_cache.has(cache_key) \
				or _anim_cache.has("validated|" + path) or not ResourceLoader.exists(path):
			continue
		var owner := _classic_prefetch_owner_id
		var type_hint := "SpriteFrames" if path.ends_with(".tres") else "Texture2D"
		if ResourceLoader.load_threaded_request(path, type_hint) != OK:
			continue
		var resource := await _collect_menu_request(path)
		if owner != _classic_prefetch_owner_id or AppLifecycle.quit_started() or _anim_cache.has(cache_key):
			continue
		var frames := _decode_directional_frames(resource)
		if frames.is_empty():
			continue
		_stage_classic_prefetch_frames(path, frames)
	_classic_prefetch_active = false


func _stage_classic_prefetch_frames(path: String, frames: Array) -> void:
	var textures: Dictionary[Texture2D, bool] = {}
	for frame: Texture2D in frames:
		var texture: Texture2D = frame
		while texture is AtlasTexture:
			texture = texture.atlas
		if texture != null:
			textures[texture] = true
	var added_bytes := 0
	for texture: Texture2D in textures:
		if not _classic_texture_users.has(texture):
			added_bytes += _classic_texture_bytes(texture)
	if _classic_prepared_bytes + added_bytes > CLASSIC_PREFETCH_TEXTURE_BUDGET:
		return
	for texture: Texture2D in textures:
		if _packed_unit_art and not _classic_texture_users.has(texture):
			_share_classic_sheet(texture)
		_classic_texture_users[texture] = int(_classic_texture_users.get(texture, 0)) + 1
	_classic_prepared_frames[path] = {"frames": frames, "textures": textures.keys()}
	_classic_prepared_bytes += added_bytes


func _share_classic_sheet(texture: Texture2D) -> void:
	var path := texture.resource_path
	var side: int = CLASSIC_SHARED_SHEETS.get(path, 0)
	if side == 0 or _prefetched_opening_textures.has(path):
		return
	if texture is CompressedTexture2D and texture.get_load_path().ends_with(".bptc.ctex") \
			and texture.get_width() == side and texture.get_height() == side:
		cache_prepared_opening_texture(path, texture)


func _classic_texture_bytes(texture: Texture2D) -> int:
	return ceili(texture.get_width() * texture.get_height() * 16.0 / 3.0)


func _take_classic_prefetch_frames(path: String) -> Array:
	var prepared := _classic_prepared_frames[path]
	_classic_prepared_frames.erase(path)
	for texture: Texture2D in prepared.textures:
		var remaining := _classic_texture_users[texture] - 1
		if remaining > 0:
			_classic_texture_users[texture] = remaining
		else:
			_classic_texture_users.erase(texture)
			_classic_prepared_bytes -= _classic_texture_bytes(texture)
	return prepared.frames


func _release_classic_prefetch_frames() -> void:
	_classic_prepared_frames.clear()
	_classic_texture_users.clear()
	_classic_prepared_bytes = 0


func _prepare_directional_frames(path: String) -> bool:
	if not ResourceLoader.exists(path):
		return false
	var frames := _load_generic_directional_frames(path)
	if frames.is_empty():
		return false
	# Path resolution already decoded these frames. Keep them until the
	# normal animation lookup claims them, then let its own cache own them.
	_anim_cache["validated|" + path] = frames
	return true


func _load_generic_directional_frames(path: String) -> Array:
	if path.is_empty():
		return []
	var prepared_key := "validated|" + path
	if _anim_cache.has(prepared_key):
		var prepared: Array = _anim_cache[prepared_key]
		_anim_cache.erase(prepared_key)
		return prepared
	if _classic_prepared_frames.has(path):
		return _take_classic_prefetch_frames(path)
	return _decode_directional_frames(load(path))


func _decode_directional_frames(source: Resource) -> Array:
	if source is Texture2D:
		return _slice_anim_strip(source)
	if source is SpriteFrames and source.has_animation(&"default"):
		var frames: Array = []
		for i in range(source.get_frame_count(&"default")):
			var frame: Texture2D = source.get_frame_texture(&"default", i)
			if frame == null or frame.get_height() <= 0 or frame.get_width() != frame.get_height():
				return []
			var draw_scale: Variant = frame.get_meta("draw_scale", 1.0)
			if not (draw_scale is float or draw_scale is int): return []
			if not is_finite(float(draw_scale)) or float(draw_scale) < 0.25 or float(draw_scale) > 4.0: return []
			frames.append(frame)
		return frames
	return []


func _slice_anim_strip(tex: Texture2D) -> Array:
	var frames: Array = []
	if tex == null or tex.get_height() <= 0:
		return frames
	var h := tex.get_height()
	var n := maxi(1, int(round(float(tex.get_width()) / float(h))))
	for i in range(n):
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(i * h, 0, h, h)
		at.filter_clip = true
		frames.append(at)
	return frames


## 与 unit_anim_frames 使用同一选择顺序，只回答最终帧是否来自真实方向文件。
## 绘制层据此决定是否允许旧式水平镜像。
func unit_anim_uses_directional_source(key: String, state: String, direction: String, variant := "") -> bool:
	var persistent := _packed_unit_art or variant.is_empty()
	if not persistent:
		_refresh_unit_lookups()
	var cache := _battle_directional_sources if persistent else _frame_directional_sources
	var lookup := [key, state, direction, variant]
	if cache.has(lookup):
		return cache[lookup]
	var directional := _resolve_directional_source(key, state, direction, variant)
	if directional or persistent:
		cache[lookup] = directional
	return directional


func _resolve_directional_source(key: String, state: String, direction: String, variant: String) -> bool:
	if variant == GONGSUN_LATER_VARIANT: return false
	variant = _canonical_character_variant(key, variant)
	if direction not in CampaignArt.DIRECTIONS:
		return false
	if not CampaignArt.native_tribute_push_path(key, variant, state, direction).is_empty():
		return not unit_anim_frames(key, state, direction, variant).is_empty()
	if not CampaignArt.native_wine_carry_path(key, variant, state, direction).is_empty():
		return not unit_anim_frames(key, state, direction, variant).is_empty()
	if not _ordinary_character_frames(key, state, direction, variant).is_empty(): return true
	if not CampaignArt.native_body_owner(variant).is_empty():
		return not unit_anim_frames(key, state, direction, variant).is_empty()
	if not variant.is_empty():
		var bound_owner := CampaignArt.programmatic_bound_owner(variant)
		if not bound_owner.is_empty():
			if key != bound_owner: return false
			variant = ""
	if not variant.is_empty():
		var variant_path := CampaignArt.animation_path(variant, state, direction)
		if not variant_path.is_empty():
			if ResourceLoader.exists(variant_path):
				return true
			if state not in ["idle", "death", "down"] \
					and ResourceLoader.exists(CampaignArt.animation_path(variant, "idle", direction)):
				return true
			if state in ["death", "down"]:
				return false
	key = _ra(key)
	key = SPRITE_ALIAS.get(key, key)
	# 必须与 unit_anim_frames 的实际选图顺序一致，否则绘制层会错把旧动作
	# 当成四向图禁止镜像，或把四向图再次水平翻转。
	if not _resolve_generic_directional_path(key, state, direction).is_empty():
		return true
	var legacy_ck := "legacy|%s|%s" % [key, state]
	if _anim_cache.has(legacy_ck):
		var legacy_frames: Array = _anim_cache[legacy_ck]
		if not legacy_frames.is_empty():
			return false
	elif ResourceLoader.exists("res://assets/anim/%s_%s.png" % [key, state]):
		return false
	return state not in ["idle", "death", "down"] \
		and not _resolve_generic_directional_path(key, "idle", direction).is_empty()


var _campaign_tex_cache: Dictionary = {}

func _campaign_texture(path: String) -> Texture2D:
	if path.is_empty(): return null
	if _campaign_tex_cache.has(path): return _campaign_tex_cache[path]
	var tex: Texture2D = _prefetched_opening_textures.get(path)
	if tex == null:
		# 不缓存不存在的文件：开发期新增图导入后可以立即被下一次查询发现。
		if not ResourceLoader.exists(path): return null
		tex = load(path) as Texture2D
	if tex != null: _campaign_tex_cache[path] = tex
	return tex

func campaign_variant_has_direction(variant: String, direction: String) -> bool:
	if variant.is_empty() or direction not in CampaignArt.DIRECTIONS:
		return false
	if not CampaignArt.native_body_owner(variant).is_empty():
		return not _load_generic_directional_frames(CampaignArt.native_body_path(variant, "idle", direction)).is_empty()
	var path := CampaignArt.animation_path(variant, "idle", direction)
	return not path.is_empty() and ResourceLoader.exists(path)

## 精确动作存在判断；复用纹理缓存，绝不以idle回退冒充双人动作。
func campaign_variant_has_animation(variant: String, state: String, direction: String) -> bool:
	if variant.is_empty() or direction not in CampaignArt.DIRECTIONS: return false
	var push_path := CampaignArt.native_tribute_push_path(CampaignArt.native_body_owner(variant), variant, state, direction)
	if not push_path.is_empty(): return not _load_generic_directional_frames(push_path).is_empty()
	var wine_path := CampaignArt.native_wine_carry_path("bai_sheng", variant, state, direction)
	if not wine_path.is_empty(): return not _load_generic_directional_frames(wine_path).is_empty()
	if not CampaignArt.native_body_owner(variant).is_empty():
		var authored_states: Array = ["idle", "walk"] if not CampaignArt.native_wounded_owner(variant).is_empty() else ["idle"]
		if variant == CampaignArt.SHI_EN_RECOVERY_VARIANT: authored_states = ["idle", "walk", "hurt", "death"]
		if variant in ["hn_ruan_xiaoqi", "hn_liu_tang", "hn_ruan_xiaowu", "hn_ruan_xiaoer", "hn_chao_gai", "hn_wu_yong", "hn_gongsun_sheng"]: authored_states = ["idle", "walk", "attack", "hurt", "death"]
		return state in authored_states and not _load_generic_directional_frames(CampaignArt.native_body_path(variant, state, direction)).is_empty()
	var path := CampaignArt.animation_path(variant, state, direction)
	var texture := _campaign_texture(path)
	return texture != null and texture.get_height() > 0 and texture.get_width() % texture.get_height() == 0

func _campaign_object_directional_texture(key: String, state: String, direction: String) -> Texture2D:
	if direction not in CampaignArt.DIRECTIONS:
		return null
	var texture := _campaign_texture(CampaignArt.object_direction_path(key, state, direction))
	if texture != null:
		return texture
	# 高俅座船拆出专用美术前，继续继承原官船资源，避免旧存档/缺图显示断裂。
	if key == "gao_flagship":
		return _campaign_texture(CampaignArt.object_direction_path("official_warship", state, direction))
	return null


## 方向资源可选：缺图时严格走旧的状态资源，保证既有战役和旧素材不变。
func campaign_object_texture(key: String, state := "default", direction := "") -> Texture2D:
	var directional := _campaign_object_directional_texture(key, state, direction)
	if directional != null:
		return directional
	return _campaign_object_fallback_texture(key, state, direction)


## Sprite drawing needs the texture and the mirror decision from the same lookup.
func campaign_object_art(key: String, state: String, direction: String) -> Dictionary:
	var directional := _campaign_object_directional_texture(key, state, direction)
	if directional != null:
		return {"texture": directional, "directional": true}
	return {"texture": _campaign_object_fallback_texture(key, state, direction), "directional": false}


func _campaign_object_fallback_texture(key: String, state: String, direction: String) -> Texture2D:
	var legacy := _campaign_texture(CampaignArt.object_path(key, state))
	if legacy != null:
		return legacy
	# 新增船型可以只提供真四向资源。旧调用没有传方向时固定取 SE，
	# 仅作为旧接口的稳定预览，不把普通官船或水平镜像当成该船型。
	if direction.is_empty() and key in ["official_vanguard"]:
		var default_directional := _campaign_object_directional_texture(key, state, "se")
		if default_directional != null:
			return default_directional
	if key == "gao_flagship":
		return _campaign_texture(CampaignArt.object_path("official_warship", state))
	return null


## 只在实际加载到单独方向文件时才允许绘制层关闭旧式左右镜像。
func campaign_object_uses_directional_source(key: String, state := "default", direction := "") -> bool:
	return _campaign_object_directional_texture(key, state, direction) != null


## 只看该 object key 自己的真四向文件；不把 Art 的兼容回退误当成可安全写旗文的资源。
## official_vanguard 与 gao_flagship 都必须有自己的文件，普通官船不能借它们的旗文。
func campaign_object_has_exact_directional_source(key: String, state := "default", direction := "") -> bool:
	if direction not in CampaignArt.DIRECTIONS:
		return false
	return _campaign_texture(CampaignArt.object_direction_path(key, state, direction)) != null


## 某地形贴图的平均色（地形过渡混合与小地图用）；无图时返回 fallback
func _prepare_terrain_image() -> void:
	if _terrain_img == null and _terrain_tex != null:
		_terrain_img = _terrain_tex.get_image()
		if _terrain_img != null:
			_terrain_img.convert(Image.FORMAT_RGBA8)


func terrain_avg_color(key: String, fallback: Color) -> Color:
	if _terrain_tex == null or not TERRAIN_CELLS.has(key):
		return fallback
	if _avg_cache.has(key):
		return _avg_cache[key]
	_prepare_terrain_image()
	if _terrain_img == null:
		return fallback
	var cs := _terrain_img.get_width() / 4
	var cell: Vector2i = TERRAIN_CELLS[key]
	var sum := Vector3.ZERO
	var n := 0
	for y in range(cell.y * cs + 8, (cell.y + 1) * cs - 8, 12):
		for x in range(cell.x * cs + 8, (cell.x + 1) * cs - 8, 12):
			var c := _terrain_img.get_pixel(x, y)
			if c.a > 0.5:
				sum += Vector3(c.r, c.g, c.b)
				n += 1
	var avg := fallback if n == 0 else Color(sum.x / n, sum.y / n, sum.z / n)
	_avg_cache[key] = avg
	return avg
