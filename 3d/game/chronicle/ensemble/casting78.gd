extends RefCounted
## Human_02 通用 Cast 的局部手势。沿用原来的上身动作、武器和表情，
## 只在角色采样后短暂改姿，下一次采样或换动作前还原。
const March = preload("res://chronicle/ensemble/motion74.gd")
const Settle = preload("res://chronicle/ensemble/cast_settle81.gd")
const CONTACT := .43

# 预备姿态的时刻、离手后缓冲时长、腰胸/右臂/左臂各自的蓄势与发力。
# 躯干的三个数是前倾、右肩前送、向右侧倾。臂的三个数是抬臂、打开、翻肘。
# 全用度。骑姿、长柄、双兵器和弓手的实际幅度在装配时单独约束。
const THRUST := [.248, .113, Vector3(-2,-6,2),Vector3(5,7,-1),
	Vector3(-6,3,10),Vector3(5,0,-4), Vector3(4,1,-5),Vector3(-5,4,11)]
const CROSS := [.215, .14, Vector3(-3,-8,2),Vector3(2,8,-3),
	Vector3(6,6,8),Vector3(-4,0,3), Vector3(-6,0,-3),Vector3(4,5,10)]
const RIPOSTE := [.185, .117, Vector3(2,5,-3),Vector3(-2,-7,2),
	Vector3(-4,0,-5),Vector3(5,7,11), Vector3(5,5,9),Vector3(-3,1,-4)]
const CHOP := [.26, .105, Vector3(-5,-4,3),Vector3(5,5,-2),
	Vector3(10,3,11),Vector3(-8,1,-4), Vector3(3,2,2),Vector3(-4,6,9)]
const CRUSH := [.227, .146, Vector3(-5,1,-1),Vector3(5,-1,1),
	Vector3(9,4,12),Vector3(-8,2,4), Vector3(7,4,10),Vector3(-7,2,6)]
const SPIN := [.174, .151, Vector3(2,-7,-2),Vector3(-2,8,3),
	Vector3(-3,1,-3),Vector3(4,8,13), Vector3(3,1,-2),Vector3(1,8,12)]
const PALM := [.254, .106, Vector3(-4,5,1),Vector3(5,-6,0),
	Vector3(4,6,10),Vector3(-3,2,-2), Vector3(-4,0,12),Vector3(7,2,-4)]
const CLUTCH := [.189, .148, Vector3(4,5,-2),Vector3(-4,-7,3),
	Vector3(6,1,-4),Vector3(-5,6,14), Vector3(3,4,4),Vector3(5,1,9)]
const FLING := [.241, .105, Vector3(-3,-7,3),Vector3(4,8,1),
	Vector3(10,5,12),Vector3(-4,0,-3), Vector3(1,2,-4),Vector3(-4,6,9)]
const PIN := [.262, .104, Vector3(0,-4,-1),Vector3(3,5,2),
	Vector3(-1,4,9),Vector3(6,1,-5), Vector3(3,0,-2),Vector3(0,3,5)]
const FAN := [.213, .131, Vector3(2,4,-1),Vector3(-2,-6,-2),
	Vector3(-3,0,-4),Vector3(4,7,12), Vector3(5,1,6),Vector3(2,5,7)]
const SIGHT := [.255, .124, Vector3(1,4,-2),Vector3(-2,-3,1),
	Vector3(2,2,12),Vector3(-3,5,6), Vector3(2,1,8),Vector3(4,0,-3)]
const ORDER := [.227, .154, Vector3(-3,-5,-2),Vector3(3,6,1),
	Vector3(8,1,4),Vector3(5,5,9), Vector3(2,1,-4),Vector3(-4,3,7)]
const BECKON := [.193, .167, Vector3(4,2,1),Vector3(-5,-3,-2),
	Vector3(-6,1,-4),Vector3(7,7,11), Vector3(-4,1,-4),Vector3(9,5,8)]
const BELLOW := [.23, .138, Vector3(4,-1,-1),Vector3(-5,1,0),
	Vector3(3,1,-5),Vector3(-6,8,12), Vector3(3,1,-5),Vector3(-6,8,12)]
const CHANGE := [.254, .158, Vector3(4,5,-3),Vector3(-4,-6,3),
	Vector3(-4,0,-5),Vector3(7,6,13), Vector3(3,1,-4),Vector3(-4,7,12)]
const ROUSE := [.205, .125, Vector3(3,3,-1),Vector3(-3,-4,1),
	Vector3(-5,3,6),Vector3(9,2,9), Vector3(2,2,-3),Vector3(-4,4,6)]
const DRIVE := [.212, .115, Vector3(-3,-4,2),Vector3(4,4,-1),
	Vector3(4,5,7),Vector3(-4,1,4), Vector3(-4,2,-3),Vector3(5,2,8)]
const DIVE := [.248, .109, Vector3(3,6,-2),Vector3(5,-5,2),
	Vector3(4,2,-3),Vector3(-6,6,11), Vector3(-3,3,3),Vector3(4,3,4)]
const LEAP := [.208, .118, Vector3(5,-3,2),Vector3(-4,5,-3),
	Vector3(-6,2,6),Vector3(8,5,11), Vector3(-8,4,5),Vector3(3,1,-3)]
const SLIP := [.18, .111, Vector3(1,-4,-3),Vector3(3,6,3),
	Vector3(3,2,-2),Vector3(-5,4,9), Vector3(-4,3,7),Vector3(6,0,-2)]
const HIDE := [.237, .163, Vector3(-2,4,-2),Vector3(4,-5,2),
	Vector3(6,6,9),Vector3(-4,0,-4), Vector3(0,4,8),Vector3(5,0,-5)]
const STRIDE := [.19, .127, Vector3(2,4,2),Vector3(3,-5,-1),
	Vector3(5,0,4),Vector3(-6,3,9), Vector3(-5,3,7),Vector3(6,0,-2)]
const GUARD := [.19, .166, Vector3(2,4,1),Vector3(-3,-4,-1),
	Vector3(-4,4,7),Vector3(3,0,-4), Vector3(-3,5,8),Vector3(8,1,12)]
const VEIL := [.218, .161, Vector3(-3,-4,-2),Vector3(2,5,1),
	Vector3(7,4,10),Vector3(0,1,-5), Vector3(6,5,9),Vector3(2,1,-3)]
const CURE := [.169, .171, Vector3(2,-2,2),Vector3(-3,3,-1),
	Vector3(-4,1,-4),Vector3(4,4,7), Vector3(-3,1,-3),Vector3(7,3,4)]
const SIPHON := [.215, .156, Vector3(3,-4,2),Vector3(-3,5,-2),
	Vector3(2,6,8),Vector3(6,1,-4), Vector3(6,5,6),Vector3(-3,0,9)]
const WEAVE := [.201, .162, Vector3(-1,6,-1),Vector3(1,-6,2),
	Vector3(6,1,-3),Vector3(-3,4,11), Vector3(-3,4,9),Vector3(5,1,2)]
const WRITE := [.244, .128, Vector3(-2,5,1),Vector3(3,-4,-2),
	Vector3(8,0,3),Vector3(-4,6,10), Vector3(-2,4,7),Vector3(3,1,-3)]
const STAMP := [.242, .136, Vector3(-3,-2,-1),Vector3(4,3,1),
	Vector3(8,1,8),Vector3(-5,1,-5), Vector3(2,3,4),Vector3(-2,4,6)]
const CURSE := [.257, .151, Vector3(3,4,-3),Vector3(-1,-5,2),
	Vector3(-2,3,8),Vector3(7,1,-5), Vector3(2,2,-2),Vector3(-3,5,8)]
const SNARE := [.19, .147, Vector3(-2,-5,1),Vector3(4,5,-2),
	Vector3(5,6,9),Vector3(-4,1,-4), Vector3(4,4,7),Vector3(-5,1,-4)]
const WALL := [.199, .158, Vector3(4,-5,-2),Vector3(-4,5,1),
	Vector3(-7,3,4),Vector3(8,5,12), Vector3(-5,3,3),Vector3(7,7,9)]
const WAVE := [.18, .139, Vector3(-2,-4,3),Vector3(4,4,-2),
	Vector3(3,1,-3),Vector3(1,7,11), Vector3(5,1,-4),Vector3(3,5,8)]
const STORM := [.249, .159, Vector3(-4,5,-2),Vector3(4,-4,2),
	Vector3(9,5,11),Vector3(-6,2,4), Vector3(7,2,6),Vector3(4,6,10)]
const ARC := [.211, .112, Vector3(3,-5,2),Vector3(-2,6,-1),
	Vector3(-3,3,-3),Vector3(8,4,11), Vector3(3,1,4),Vector3(-4,6,9)]

# 招式同时强调器物的重量和主要发力方向。引兽、竖旗、双枪和旋棍各有起伏。
const BELL := [.193, .149, Vector3(-2,-6,2),Vector3(3,5,-1),Vector3(1,7,14),Vector3(7,2,3),Vector3(-5,1,2),Vector3(1,7,8)]
const WHISTLE := [.237, .153, Vector3(3,-3,2),Vector3(-5,7,0),Vector3(-7,5,2),Vector3(0,8,6),Vector3(8,0,13),Vector3(-3,6,8)]
const FLOURISH := [.204, .13, Vector3(-2,-9,-2),Vector3(2,9,2),Vector3(-3,6,13),Vector3(8,3,6),Vector3(2,6,7),Vector3(-6,2,-3)]
const SPILL := [.254, .124, Vector3(-3,-6,2),Vector3(4,5,4),Vector3(4,5,5),Vector3(-5,7,-4),Vector3(7,1,12),Vector3(-2,8,3)]
const THUNDER := [.27, .109, Vector3(-4,-3,-2),Vector3(5,3,3),Vector3(11,4,11),Vector3(-8,2,0),Vector3(-2,6,1),Vector3(5,3,13)]
const MUSTER := [.174, .16, Vector3(2,8,0),Vector3(-3,-7,-3),Vector3(-1,3,3),Vector3(9,7,10),Vector3(2,1,4),Vector3(-2,1,11)]
const DIVIDE := [.227, .128, Vector3(2,-6,3),Vector3(-3,5,0),Vector3(6,0,10),Vector3(-2,9,3),Vector3(-5,0,3),Vector3(7,8,10)]
const UNSEAL := [.208, .154, Vector3(3,0,1),Vector3(-4,2,0),Vector3(3,0,12),Vector3(6,10,2),Vector3(1,1,12),Vector3(5,9,-4)]

# 手势和力度逐技能指定，可选的第三项是冲锋交接给 Attack 的缓冲时长。
# 没有列出的动作直接交还原播放器。
const SKILLS := {
	"yan_shun_q": [BECKON, .92], "yan_shun_w": [ORDER, .9], "yan_shun_r": [CHANGE, 1.],
	"li_ying_w": [WAVE, .9], "li_ying_e": [FAN, .91],
	"yan_qing_q": [HIDE, .71], "yan_qing_w": [SLIP, .94], "yan_qing_r": [VEIL, .95],
	"xuan_zan_q": [CRUSH, .94], "xuan_zan_w": [DRIVE, .95, .103], "xuan_zan_r": [ORDER, .99],
	"ou_peng_q": [PIN, .86], "ou_peng_w": [DIVE, .98, .095], "ou_peng_r": [SIPHON, .87],
	"ling_cannon": [STAMP, .85], "wei_fire": [STORM, .88],
	"hua_shot": [SIGHT, .89],
	"gongsun_thunder": [STORM, .93],
	"li_berserk": [CHOP, .99],
	"wu_kick": [LEAP, .9],
	"lin_charge": [DRIVE, .9], "lin_storm": [CROSS, .92], "li_whirl": [SPIN, .85], "li_rage": [RIPOSTE, .98],
	"du_qian_q": [DRIVE, 1., .113], "du_qian_w": [SPIN, .92], "du_qian_r": [CRUSH, 1.],
	"xue_yong_q": [GUARD, .75], "xue_yong_e": [HIDE, .81], "xue_yong_r": [SNARE, .99],
	"li_zhong_q": [WALL, .93], "li_zhong_w": [DIVE, .95, .102], "li_zhong_r": [PALM, 1.],
	"zhou_tong_q": [RIPOSTE, .86], "zhou_tong_r": [FAN, .99],
	"du_xing_q": [SIPHON, .75], "du_xing_w": [SLIP, .93], "du_xing_e": [GUARD, .87], "du_xing_r": [DIVE, .98],
	"zou_yuan_q": [CURSE, .78], "zou_yuan_w": [WEAVE, .89], "zou_yuan_r": [CHANGE, .96],
	"zou_run_q": [SIGHT, .81], "zou_run_e": [HIDE, .88], "zou_run_r": [CLUTCH, .96],
	"cai_fu_q": [CRUSH, .87], "cai_fu_w": [STAMP, .81], "cai_fu_e": [ARC, .91], "cai_fu_r": [SPIN, .98],
	"cai_qing_q": [PIN, .88], "cai_qing_w": [SIGHT, .92], "cai_qing_r": [VEIL, .83],
	"li_yun_q": [SIPHON, .8], "li_yun_w": [BELLOW, .93], "li_yun_r": [VEIL, .96],
	"jiao_ting_q": [PALM, .99], "jiao_ting_w": [DRIVE, .9, .099], "jiao_ting_e": [CLUTCH, .97], "jiao_ting_r": [CRUSH, 1.],
	"shi_yong_q": [SPIN, .84], "shi_yong_w": [FLING, .93], "shi_yong_r": [BECKON, .98],
	"bao_xu_q": [RIPOSTE, .79], "bao_xu_w": [CLUTCH, .93], "bao_xu_r": [DIVE, .95],
	"fan_rui_q": [FAN, .7], "fan_rui_w": [SIPHON, .82], "fan_rui_e": [CURSE, .88], "fan_rui_r": [CHANGE, .99],
	"kong_ming_q": [DIVE, .92, .102], "kong_ming_w": [ARC, .86], "kong_ming_e": [PIN, .92], "kong_ming_r": [BELLOW, .99],
	"kong_liang_q": [SNARE, .82], "kong_liang_w": [SLIP, .89], "kong_liang_e": [GUARD, .91], "kong_liang_r": [DRIVE, .99, .108],
	"ma_lin_q": [THRUST, .89], "ma_lin_w": [PALM, .89], "ma_lin_r": [DIVE, .98, .104],
	"chen_da_q": [CHOP, .92], "chen_da_w": [SIPHON, .73], "chen_da_e": [GUARD, .88], "chen_da_r": [DIVE, .99],
	"yang_chun_w": [WEAVE, .8], "yang_chun_e": [GUARD, .78], "yang_chun_r": [CURSE, .95],
	"zheng_tianshou_q": [CURSE, .79], "zheng_tianshou_w": [STAMP, .88], "zheng_tianshou_e": [SNARE, .89], "zheng_tianshou_r": [CRUSH, .95],
	"mu_chun_q": [CLUTCH, .89], "mu_chun_w": [LEAP, .79, .089], "mu_chun_e": [GUARD, .84], "mu_chun_r": [ROUSE, .99],
	"cao_zheng_q": [PALM, .8], "cao_zheng_w": [CURSE, .82], "cao_zheng_r": [SIPHON, .95],
	"song_wan_q": [CRUSH, .93], "song_wan_w": [CHANGE, .87], "song_wan_r": [THRUST, .98],
	"xiao_rang_q": [WRITE, .96], "xiao_rang_w": [CURE, .77], "xiao_rang_e": [WAVE, .88], "xiao_rang_r": [ROUSE, .9],
	"pei_xuan_q": [CURSE, .78], "pei_xuan_e": [STAMP, .88], "pei_xuan_r": [ORDER, .99],
	"jiang_jing_w": [PIN, .82], "jiang_jing_e": [SNARE, .81], "jiang_jing_r": [STORM, .9],
	"an_daoquan_q": [PIN, .85], "an_daoquan_w": [GUARD, .76], "an_daoquan_e": [CURE, .85], "an_daoquan_r": [WEAVE, .97],
	"huangfu_duan_q": [VEIL, .72], "huangfu_duan_w": [BELL, .91], "huangfu_duan_r": [CURE, .96],
	"jin_dajian_q": [PIN, .87], "jin_dajian_w": [ARC, .89], "jin_dajian_e": [SNARE, .81], "jin_dajian_r": [ROUSE, .97],
	"hou_jian_q": [FAN, .76], "hou_jian_w": [CURE, .8], "hou_jian_e": [WEAVE, .92], "hou_jian_r": [STAMP, .98],
	"tao_zongwang_q": [FLING, .75], "tao_zongwang_w": [CRUSH, .96], "tao_zongwang_r": [ROUSE, .94],
	"song_qing_q": [PIN, .79], "song_qing_w": [ORDER, .8], "song_qing_e": [WAVE, .91], "song_qing_r": [GUARD, .98],
	"yue_he_q": [FAN, .79], "yue_he_w": [LEAP, .88], "yue_he_r": [STORM, .97],
	"chai_jin_q": [CHOP, .83], "chai_jin_r": [GUARD, .91],
	"zhu_tong_q": [WAVE, .95], "zhu_tong_w": [RIPOSTE, .9], "zhu_tong_r": [CHANGE, .98],
	"suo_chao_q": [BELLOW, .91], "suo_chao_w": [CURSE, .84], "suo_chao_r": [FLING, 1.],
	"shi_jin_q": [THRUST, .91], "shi_jin_w": [LEAP, .97], "shi_jin_r": [FLOURISH, .98],
	"mu_hong_q": [CRUSH, .95], "mu_hong_w": [FLING, .96], "mu_hong_e": [CROSS, .93],
	"lei_heng_q": [CROSS, .95], "lei_heng_w": [WHISTLE, .89], "lei_heng_r": [BELLOW, 1.],
	"yang_xiong_q": [SIPHON, .83], "yang_xiong_w": [SPIN, .88], "yang_xiong_r": [STAMP, .99],
	"xie_zhen_q": [FAN, .86], "xie_zhen_w": [WALL, .88], "xie_zhen_e": [CURSE, .8], "xie_zhen_r": [WAVE, .99],
	"xie_bao_q": [DRIVE, .94, .11], "xie_bao_w": [SPIN, .91], "xie_bao_r": [THRUST, 1.],
	"zhu_wu_w": [SLIP, .75], "zhu_wu_e": [GUARD, .89], "zhu_wu_r": [CURSE, .99],
	"wu_yong_q": [PIN, .79], "wu_yong_w": [VEIL, .86], "wu_yong_r": [WEAVE, .99], "wu_fire": [STAMP, .87],
	"chao_rally": [ORDER, .93],
	"liu_tang_q": [ROUSE, .88], "liu_tang_w": [CROSS, .97], "liu_tang_r": [CHOP, 1.], "liu_cleave": [RIPOSTE, .93],
	"yang_zhi_q": [STRIDE, .86], "yang_zhi_w": [CRUSH, .91], "yang_zhi_r": [THRUST, .95],
	"dai_zong_q": [DRIVE, .89, .093], "dai_zong_w": [STRIDE, .94], "dai_zong_r": [SLIP, 1.], "dai_dash": [LEAP, .85],
	"shi_xiu_q": [FAN, .86], "shi_xiu_w": [CROSS, .95], "shi_xiu_r": [ROUSE, .98], "shi_xiu_path": [ORDER, .68],
	"lu_sweep": [CROSS, .9],
	"shi_en_q": [RIPOSTE, .81], "shi_en_w": [ROUSE, .85], "shi_en_r": [CROSS, .92],
	"huang_xin_q": [BELLOW, .81], "huang_xin_w": [SIPHON, .89], "huang_xin_e": [CURSE, .86], "huang_xin_r": [SNARE, .94],
	"sun_li_q": [FLING, .95], "sun_li_w": [DIVE, .84], "sun_li_r": [MUSTER, .97],
	"hao_siwen_q": [STAMP, .84], "hao_siwen_w": [SNARE, .89], "hao_siwen_r": [SPIN, .97],
	"deng_fei_q": [SPIN, .88], "deng_fei_w": [WAVE, .91], "deng_fei_e": [ORDER, .95], "deng_fei_r": [CLUTCH, 1.],
	"yang_lin_q": [FLING, .79], "yang_lin_e": [HIDE, .93], "yang_lin_r": [PIN, .95],
	"lu_fang_q": [CRUSH, .9], "lu_fang_w": [ORDER, .95], "lu_fang_r": [DRIVE, 1., .103],
	"guo_sheng_q": [FLING, .97], "guo_sheng_w": [RIPOSTE, .91], "guo_sheng_r": [SPIN, 1.],
	"wang_ying_q": [PALM, .91], "wang_ying_w": [STORM, .89], "wang_ying_e": [ROUSE, .95],
	"xiang_chong_q": [SNARE, .81], "xiang_chong_w": [PIN, .91], "xiang_chong_e": [STRIDE, .87], "xiang_chong_r": [ROUSE, .97],
	"li_gun_q": [PIN, .9], "li_gun_w": [BELLOW, .87], "li_gun_r": [FLING, .99],
	"duan_jingzhu_q": [CROSS, .89, .111], "duan_jingzhu_w": [ROUSE, .93], "duan_jingzhu_r": [SPIN, .99],
	"ruan_brother_q": [DIVE, .91, .098], "ruan_brother_w": [WAVE, .86], "ruan_brother_e": [VEIL, .75], "ruan_brother_r": [CHANGE, .95],
	"zhang_shun_q": [CURSE, .81], "zhang_shun_w": [DIVE, .95, .091], "zhang_shun_r": [HIDE, .89], "zhang_drag": [CLUTCH, .92],
	"li_jun_q": [WAVE, .81], "li_jun_e": [CROSS, .94], "li_jun_r": [CRUSH, 1.],
	"zhang_heng_q": [WEAVE, .87], "zhang_heng_w": [SNARE, .92], "zhang_heng_e": [WAVE, .94], "zhang_heng_r": [BELLOW, .98],
	"ruan_xiaowu_q": [RIPOSTE, .89], "ruan_xiaowu_w": [CHOP, .94],
	"ruan_xiaoqi_q": [THRUST, .84], "ruan_xiaoqi_w": [ROUSE, .85], "ruan_xiaoqi_r": [CHOP, .98],
	"tong_wei_q": [ARC, .87], "tong_wei_w": [WEAVE, .81], "tong_wei_e": [SIPHON, .85], "tong_wei_r": [PIN, .99],
	"tong_meng_q": [ARC, .94], "tong_meng_w": [CHANGE, .86], "tong_meng_e": [SNARE, .91], "tong_meng_r": [BECKON, .99],
	"meng_kang_q": [SPIN, .82], "meng_kang_w": [SIGHT, .85], "meng_kang_r": [STORM, .99],
	"shan_flood": [WAVE, .93],
	"bai_sheng_q": [FAN, .78], "bai_sheng_w": [SNARE, .89], "bai_sheng_r": [PIN, .92], "bai_drug": [FLING, .74],
	"zhu_gui_q": [SPILL, .79], "zhu_gui_w": [SNARE, .84], "zhu_gui_r": [BECKON, .94],
	"zhu_fu_q": [WRITE, .89], "zhu_fu_w": [CURSE, .83], "zhu_fu_e": [VEIL, .81], "zhu_fu_r": [WEAVE, .96],
	"li_li_q": [FAN, .83], "li_li_w": [STAMP, .87], "li_li_r": [UNSEAL, .91],
	"sun_xin_q": [PIN, .82], "sun_xin_w": [GUARD, .88], "sun_xin_r": [SIPHON, .97],
	"gu_dasao_q": [WALL, .86], "gu_dasao_w": [SLIP, .91], "gu_dasao_e": [CROSS, .93], "gu_dasao_r": [STORM, .99],
	"zhang_qing_cai_w": [FAN, .92], "zhang_qing_cai_e": [STAMP, .8], "zhang_qing_cai_r": [BELLOW, .95],
	"sun_erniang_w": [FLING, .81], "sun_erniang_e": [GUARD, .86], "sun_erniang_r": [SNARE, .97],
	"wang_dingliu_q": [SNARE, .89], "wang_dingliu_w": [GUARD, .78], "wang_dingliu_e": [ARC, .86], "wang_dingliu_r": [CHANGE, .93],
	"yu_baosi_q": [CLUTCH, .91], "yu_baosi_w": [SPIN, .84], "yu_baosi_e": [STRIDE, .88], "yu_baosi_r": [WALL, .99],
	"shi_qian_q": [PIN, .89], "shi_qian_e": [HIDE, .94], "shi_qian_r": [ORDER, .96],
	"xu_ning_q": [THRUST, .93], "xu_ning_w": [ROUSE, .88], "xu_ning_e": [DRIVE, .95, .109], "xu_ning_r": [CRUSH, 1.], "xu_drill": [CROSS, .91],
	"tang_long_q": [CLUTCH, .86], "tang_long_w": [SLIP, .92], "tang_long_r": [SPIN, .99],
	"lu_junyi_q": [SPIN, .95], "lu_junyi_w": [STAMP, .74], "lu_junyi_r": [THRUST, 1.],
	"guan_sheng_q": [WALL, .93], "guan_sheng_e": [PIN, .87], "guan_sheng_r": [WAVE, 1.],
	"qin_ming_q": [THUNDER, .9], "qin_ming_w": [STAMP, .92], "qin_ming_r": [STORM, 1.],
	"dong_ping_q": [THRUST, .89], "dong_ping_w": [SLIP, .94], "dong_ping_r": [DIVIDE, .97],
	"hu_whips": [CROSS, .9],
}

const BONES := [
	&"Spine", &"Chest", &"Neck",
	&"UpperArm.R", &"Forearm.R", &"Hand.R",
	&"UpperArm.L", &"Forearm.L", &"Hand.L",
]
const PARENTS := [-1, 0, 1, -1, 3, 4, -1, 6, 7]

var _rig: Skeleton3D
var _joints := PackedInt32Array()
var _native: Array[Quaternion] = []
var _limit := 0
var _posed := false
var _torso_gain := 1.
var _right_gain := .62
var _left_gain := .84
var _elbow_gain := .92
var _serial := -1
var _torso := Vector3.ZERO
var _right := Vector3.ZERO
var _left := Vector3.ZERO
var _old_torso := Vector3.ZERO
var _old_right := Vector3.ZERO
var _old_left := Vector3.ZERO
var _balance: Settle
var _balance_role := ""

func _init(rig: Skeleton3D, model: String, mounted: bool, aboard: bool) -> void:
	if not rig: return
	var role := model.get_file().trim_suffix("_field").trim_suffix("_far")
	role = {"gongsun":"gongsun_sheng", "linchong":"lin_chong", "liutang":"liu_tang"}.get(role, role)
	var kit: Array = March.GROUPS.get(March.leader(role), [])
	if kit.is_empty() or kit[0] in ["none", "bound", "basket"]: return
	if not mounted and not aboard: _balance_role = role
	var style: String = kit[0]
	# 长兵和弓只翻肘。两个握点、背负物、弓弦和箭随同一个胸椎变换。
	if style in March.BRACED or style in ["bow", "mounted", "cudgel"]:
		_right_gain = .0
		_left_gain = .0
		_torso_gain = .55 if style == "bow" else .81
		_elbow_gain = .79
	elif style in ["axes", "pair", "twin"]:
		_right_gain = .47
		_left_gain = .47
	elif style == "fists":
		_right_gain = 1.
		_left_gain = 1.
	elif style in ["scholar", "daoist", "carried"]:
		_right_gain = .55
		_left_gain = .72
		_elbow_gain = .8
	# 已有的持缰解算和盾臂优先。马背上也限制胸椎摆幅。
	if mounted:
		_torso_gain *= .58
		_right_gain *= .55
		_elbow_gain *= .81
	elif aboard:
		_torso_gain *= .82
	_limit = 6 if mounted or style == "shield" else BONES.size()
	rebind(rig)

# 同一装束切换 LOD 时保留正在淡出的动作量，不沿用上一具骨架的索引或姿势。
func rebind(rig: Skeleton3D) -> void:
	restore()
	_balance = null
	_rig = null
	_joints.clear()
	if not rig or _limit == 0: return
	for slot in _limit:
		var joint := rig.find_bone(BONES[slot])
		if joint < 0: return
		var parent: int = PARENTS[slot]
		if parent >= 0 and rig.get_bone_parent(joint) != _joints[parent]: return
		_joints.append(joint)
	_native.resize(_limit)
	_rig = rig

# 还原实际混合帧，不能用 rest 代替。导入动作中省略的常量通道不会自行复位。
func restore() -> void:
	# 新层读取的是通用手势之后的姿态。按与施加相反的顺序撤回。
	if _balance: _balance.restore()
	if not _posed: return
	_posed = false
	if not is_instance_valid(_rig): return
	for slot in _joints.size():
		_rig.set_bone_pose_rotation(_joints[slot], _native[slot])

func settle(id: String, clip: String, time: float, contact: float, span: float, fade: float) -> void:
	if not is_instance_valid(_rig) or _balance_role.is_empty(): return
	var cue: Array = Settle.CUES[id]
	if cue[0] != _balance_role or cue[1] != clip: return
	if not _balance: _balance = Settle.new(_rig)
	_balance.sample(cue, time, contact, span, fade)

# 整组动作用同一离手点。腰先发力，手臂接力，肘部稍晚回弹。
static func _beat(t: float, peak: float, brake: float, lead: float) -> Vector2:
	var gather := peak - lead
	var hit := CONTACT - lead
	var send := smoothstep(gather, hit, t)
	var ease := smoothstep(hit, hit + brake, t)
	var rebound := .13 * ease * (1. - smoothstep(hit + brake, .665, t))
	return Vector2(smoothstep(.0, gather, t) * (1. - send) + rebound, send * (1. - ease))

static func _arm_pose(a: Vector3, b: Vector3, swing: Vector2, elbow: Vector2) -> Vector3:
	var pose := a * swing.x + b * swing.y
	pose.z = a.z * elbow.x + b.z * elbow.y
	return pose

func sample(id: String, serial: int, time: float, released: bool, fade: float, elapsed: float, remaining: float) -> void:
	if not is_instance_valid(_rig): return
	if _posed: restore()
	if serial != _serial:
		_old_torso = _torso
		_old_right = _right
		_old_left = _left
		_serial = serial
	var card: Array = SKILLS[id]
	var motion: Array = card[0]
	var force: float = card[1]
	var t := maxf(CONTACT, time) if released else minf(CONTACT, time)
	# 结算晚时，剩余片段会比回弹短。让偏移在原片段退出前平滑归零。
	if released: force *= smoothstep(.0, .062, remaining)
	# 冲锋到点即进入原有持械蓄力。让这层预备动作提前做完并回到
	# 通用 Cast 的原始姿势，交接时双手便不会因偏移突然撤除而跳动。
	if card.size() > 2:
		var handoff: float = CONTACT - card[2]
		force *= 1. - smoothstep(handoff, CONTACT, t)
		t = minf(CONTACT, t * CONTACT / handoff)
	var trunk := _beat(t, motion[0], motion[1], .026) * force
	var reach := _beat(t, motion[0], motion[1], .008) * force
	var bend := _beat(t, motion[0], motion[1], -.009) * force
	# 连续施法只保留上一招最后的偏移，按原播放器剩余混合时间消退。
	var mix := smoothstep(.0, elapsed + fade, elapsed) if fade > .0001 else 1.
	_torso = _old_torso.lerp(motion[2] * trunk.x + motion[3] * trunk.y, mix)
	_right = _old_right.lerp(_arm_pose(motion[4], motion[5], reach, bend), mix)
	_left = _old_left.lerp(_arm_pose(motion[6], motion[7], reach, bend), mix)
	if (t <= .0 and mix >= 1.) or t >= .665: return
	_pose_bones()

func _pose_bones() -> void:
	for slot in _joints.size():
		_native[slot] = _rig.get_bone_pose_rotation(_joints[slot])
	_posed = true

	# 按混合后的实际骨轴施力。枢轴是 Spine、Chest，盆骨和根节点不参加。
	var spine := _rig.get_bone_global_pose(_joints[0])
	var chest := _rig.get_bone_global_pose(_joints[1])
	var neck := _rig.get_bone_global_pose(_joints[2])
	_arm(3, -1., _right, _right_gain, chest.origin)
	if _joints.size() == 9: _arm(6, 1., _left, _left_gain, chest.origin)
	var ang := _torso * (PI / 180. * _torso_gain)
	var turn := (Quaternion(Vector3.UP, ang.y) * Quaternion(Vector3.RIGHT, ang.x)
			* Quaternion(Vector3.BACK, ang.z)).normalized()
	var low := Quaternion.IDENTITY.slerp(turn, .31)
	_rotate(0, spine, low)
	_rotate(1, chest, low.inverse() * turn)
	_rotate(2, neck, Quaternion.IDENTITY.slerp(turn.inverse(), .68))

# 肩腕连线是肘关节绕行的轴。先转上臂与前臂的方向，再在腕部抵消
# 前臂的净旋转。肘尖沿圆弧移动，肩腕距离与握持朝向保持不变。
func _arm(slot: int, side: float, pose: Vector3, gain: float, chest: Vector3) -> void:
	var shoulder := _rig.get_bone_global_pose(_joints[slot])
	var elbow := _rig.get_bone_global_pose(_joints[slot + 1])
	var wrist := _rig.get_bone_global_pose(_joints[slot + 2])
	var upper := elbow.origin - shoulder.origin
	var lower := wrist.origin - elbow.origin
	var span := wrist.origin - shoulder.origin
	if span.length_squared() < .01 or minf(upper.length_squared(), lower.length_squared()) < .001: return
	var axis := span.normalized()
	var outward := Vector3.RIGHT * side
	# 近乎伸直时逐渐减小绕肘角，屈臂贴身时禁止继续向肋部收拢。
	var swivel := clampf(axis.cross(upper).dot(outward) / .075, -1., 1.)
	if pose.z < .0:
		swivel *= smoothstep(.17, .265, (elbow.origin - chest).dot(outward))
	var twist := Quaternion(axis, deg_to_rad(pose.z * _elbow_gain * swivel))
	var a := Quaternion(upper.normalized(), (twist * upper).normalized())
	var b := Quaternion(lower.normalized(), (twist * lower).normalized())
	# 单手持物与空手允许整臂小幅抬送。只向体外打开，靠近身体时减小摆幅。
	var swing := Quaternion.IDENTITY
	if gain > .0:
		var room := smoothstep(.115, .27, (wrist.origin - chest).length())
		swing = Quaternion(Vector3.RIGHT, -deg_to_rad(pose.x * gain * room))
		var open_axis := (swing * axis).cross(outward)
		if open_axis.length_squared() > .0001:
			var angle := deg_to_rad(pose.y * gain * open_axis.length())
			swing = Quaternion(open_axis.normalized(), angle) * swing
	_rotate(slot, shoulder, swing * a)
	_rotate(slot + 1, elbow, a.inverse() * b)
	_rotate(slot + 2, wrist, b.inverse())

func _rotate(slot: int, before: Transform3D, turn: Quaternion) -> void:
	var frame := before.basis.orthonormalized().get_rotation_quaternion()
	var local := _native[slot] * frame.inverse() * turn * frame
	_rig.set_bone_pose_rotation(_joints[slot], local.normalized())

# 播放器按片段倍速消耗混合时间，冲锋、受击时有时两帧就完成。
# 只在通用施法退出的短窗口内跟随真实采样。除持缰手外双手同步，
# 手持物继续从手骨继承，原轨道、根骨、腿和动作打点均保持原样。
class Handoff:
	const LINKS := [
		&"Spine", &"Chest", &"Neck",
		&"Clavicle.R", &"UpperArm.R", &"Forearm.R", &"Hand.R",
		&"Clavicle.L", &"UpperArm.L", &"Forearm.L", &"Hand.L",
	]
	var _rig: Skeleton3D
	var _joints := PackedInt32Array()
	var _native: Array[Quaternion] = []
	var _from: Array[Quaternion] = []
	var _posed := false
	var _left := .0
	var _power := 1.35
	var _reins := false
	var seated := false
	var weight := .0
	var rein_weight := .0
	# 77 版弓身在左手，弦心蒙在胸骨下的独立控制骨，箭尾随右手。
	# 与 string77 的导入坐标一致。只移动弦心，不改箭的显隐或离弦时机。
	const CROSSING := Vector3(.378 + .031 * .579, .858 + .157 * .92050485, .144 - .157 * .39073113)
	const TAIL := Vector3(-.379, .871, .157)
	var _bow := false
	var _silk := -1
	var _shaft := -1
	var _on_bow := Vector3.ZERO
	var _on_string := Vector3.ZERO
	var _on_arrow := Vector3.ZERO
	var _position := Vector3.ZERO

	func _init(rig: Skeleton3D, target: String, mounted: bool, bow: bool, guided: bool, recoil: float) -> void:
		# 受击时坐骑停止解算持缰手。蓄势时持缰手仍由坐骑驱动。
		_bow = bow and not mounted
		_reins = mounted and guided and target == "Hurt"
		seated = mounted and target in ["Idle", "Run"]
		var count := 7 if mounted and target != "Hurt" else LINKS.size()
		_from.resize(count)
		_native.resize(count)
		rebind(rig)
		if not _rig: return
		for i in count:
			_from[i] = rig.get_bone_pose_rotation(_joints[i])
		_left = .201
		if seated:
			_left = .156
		elif target == "Attack":
			_left = .24
			_power = .92
		elif target == "Run":
			_left = .224
			_power = 1.52
		elif target == "Hurt":
			# 施法有时遮住受击的前半段，按剩余时长收势。弓臂伸得远，
			# 保留足够缓冲，避免在短受击中甩弓。骑乘另有回鞍衔接。
			if _reins: _left = .24
			elif _bow: _left = clampf(recoil, .194, .22)
			else: _left = minf(recoil, .194)

	func rebind(rig: Skeleton3D) -> void:
		_rig = null
		_joints.clear()
		if not rig: return
		for i in _from.size():
			var joint := rig.find_bone(LINKS[i])
			if joint < 0: return
			_joints.append(joint)
		_rig = rig
		if _bow:
			_silk = rig.find_bone(&"Hilt")
			_shaft = rig.find_bone(&"Ritual")
			if _silk < 0 or _shaft < 0 or rig.get_bone_parent(_silk) != _joints[1]:
				_silk = -1
				return
			_on_bow = rig.get_bone_global_rest(_joints[10]).affine_inverse() * CROSSING
			_on_string = rig.get_bone_global_rest(_silk).affine_inverse() * CROSSING
			_on_arrow = rig.get_bone_global_rest(_shaft).affine_inverse() * TAIL

	func _string() -> void:
		_position = _rig.get_bone_pose_position(_silk)
		var arrow := _rig.get_bone_global_pose(_shaft)
		var relaxed := _rig.get_bone_global_pose(_joints[10]) * _on_bow
		var target := relaxed.lerp(arrow * _on_arrow, smoothstep(.54, .845, arrow.basis.z.length()))
		var offset := target - _rig.get_bone_global_pose(_silk) * _on_string
		var delta := _rig.get_bone_global_pose(_joints[1]).basis.inverse() * offset
		_rig.set_bone_pose_position(_silk, _position + delta)

	# 下一次采样前保留上个显示帧，撤回这一层，避免重复进入原生混合。
	func restore() -> void:
		if not _posed: return
		_posed = false
		if not is_instance_valid(_rig): return
		if _silk >= 0: _rig.set_bone_pose_position(_silk, _position)
		for i in _joints.size():
			_from[i] = _rig.get_bone_pose_rotation(_joints[i])
			_rig.set_bone_pose_rotation(_joints[i], _native[i])

	func follow(dt: float, reaction: float) -> bool:
		if not is_instance_valid(_rig) or dt >= _left: return false
		# 旧帧贡献随剩余时间衰减。按时间比求本步权重，远景跳帧时
		# 不延长过渡，收尾也不会无限趋近于目标。
		weight = 1. - pow(1. - dt / _left, _power)
		_left -= dt
		# 短促受击中，持缰手随身体吃力，不完全松手后再瞬间抓回。
		# 连续受击或长时间眩晕时，回到受击动作本身。
		if reaction > _left + .016: _reins = false
		rein_weight = 1. - exp(-.96 * dt) if _reins else weight
		# 骑姿的最终目标来自 Seat.sit。接回马鞍时，躯干和右臂一起跟随。
		if not seated: _blend()
		return true

	func finish_seat() -> void:
		if seated and is_instance_valid(_rig): _blend()

	func _blend() -> void:
		for i in _joints.size():
			var joint := _joints[i]
			# 坐骑可能在远景人物跳帧时单独刷新。重复使用同一采样，
			# 不把本帧过渡结果当作下一帧未经修饰的右臂。
			if not _posed: _native[i] = _rig.get_bone_pose_rotation(joint)
			var blend := weight if i < 7 else rein_weight
			_rig.set_bone_pose_rotation(joint, _from[i].slerp(_native[i], blend).normalized())
		if _silk >= 0: _string()
		_posed = true
