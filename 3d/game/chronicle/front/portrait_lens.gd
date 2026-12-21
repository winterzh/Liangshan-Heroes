extends RefCounted
## 人物志与首页共用。只约束开场和复位，给待机时扫过脸前的兵器留出余量。
## 角度以度保存，林冲等别名在查表前统一。
const ANGLES:={
	"cai_fu":-9,"deng_fei":4,"dong_ping":12,"gu_dasao":13,
	"guan_dao":15,"guo_sheng":-11,"hu_sanniang":14,"hu_yanzhuo":12,
	"imperial":14,"jiang_thug":-12,"kong_ming":14,"li_gun":15,
	"li_ying":-10,"li_zhong":-11,"liang_gong":13,"linchong":10,
	"lu_fang":-10,"luan_tingyu":10,"ma_lin":12,"mei_zhan":10,
	"mu_hong":-39,"shi_jin":-13,"shi_qian":9,"shi_xiu":8,
	"shi_yong":-13,"sun_erniang":8,"sun_li":10,"sun_xin":4,
	"tao_zongwang":-12,"wang_wende":-10,"wang_ying":-10,"xiang_chong":13,
	"xuan_zan":-15,"xue_yong":-13,"yang_lin":-11,"yang_zhi":-19,
	"zheng_tianshou":30,"zou_run":-12,
}

static func opening_yaw(unit:String,fallback:float)->float:
	var key:="linchong" if unit=="lin_chong" else unit
	return deg_to_rad(float(ANGLES[key])) if ANGLES.has(key) else fallback

## 步行展示的静态镜头，按待机动作中兵器举至最高时的取景余量选取。
## 28° 垂直视野，返回视距与注视高度。调用处再应用造型实际缩放。
static func framing(unit:String)->Vector2:
	var key:=unit.get_file().trim_suffix(".glb").trim_suffix("_field").trim_suffix("_far")
	match key:
		"li_zhong","yang_lin","du_qian","wang_ying","lu_fang","guan_sheng","guo_sheng","song_wan","yu_baosi","lu_zhishen","zhu_tong","mu_hong":
			return Vector2(5.82,1.18)
		"linchong","lin_chong":
			return Vector2(5.78,1.15)
		"hao_siwen","xu_ning","zhou_tong","xie_bao","zhang_heng","gong_wang","ruan_xiaoqi","li_yun","cao_zheng","tong_meng","chen_da":
			return Vector2(5.45,1.105)
		"zou_yuan","han_tao","shan_tinggui","yang_xiong":
			return Vector2(5.2,1.045)
	return Vector2(4.93,.94)
