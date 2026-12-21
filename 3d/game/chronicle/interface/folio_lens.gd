extends RefCounted
## 与 tools/folio_fit.gd 共用 28° 纵向视野。先容纳两个纵向极值，再约束横移，
## 防止辅助读数或时间轴盖住长兵器。玩家旋转后仍保留原手动方向。
const Profiles=preload("res://chronicle/interface/lens_profiles.gd")
const Studio=preload("res://chronicle/interface/studio_profiles78.gd")
const Company=preload("res://chronicle/interface/studio_company78.gd")
const TAN28:=.4986560057
const UPPER:=TAN28*.45
const LOWER:=TAN28*.344
const LEFT:=TAN28*.194
const RIGHT:=TAN28*.303

# 展示机位先看左右手持械侧，再让开高举的袖口、弓臂和护手。共享招式按人物另选角。
# 数值为方位和俯角（度）。改动后用 studio_fit78 与 studio_herd_fit78 重采边界。
const STAGING := {
	"xiao_rang_q":Vector2(33,21), "zhu_wu_w":Vector2(42,11), "an_daoquan_q":Vector2(42,11),
	"hu_sanniang_r":Vector2(34,11), "zhang_qing_r":Vector2(-52,32),
	"wu_tigers":Vector2(12,11), "lu_zhishen_r":Vector2(52,27), "shi_spear":Vector2(54,32),
	"hua_rain":Vector2(-47,36), "ling_zhen_q":Vector2(-46,11), "ling_zhen_e":Vector2(-24,11),
	"wei_dingguo_w":Vector2(-50,6), "han_tao_w":Vector2(52,16),
	"gong_wang_q":Vector2(-60,27), "gong_wang_w":Vector2(52,16), "gong_wang_r":Vector2(20,11),
}
const FEATURED := {
	"yang_wen":{"jd_lance":Vector2(-24,11)},
	"duan_pengju":{"jd_charge":Vector2(52,16),"jd_valor":Vector2(72,6)},
	"wang_wende":{"jd_charge":Vector2(44,16),"jd_valor":Vector2(52,16)},
	"zhang_kai":{"guan_barrage":Vector2(36,16)},
}

static func opening(unit:String,skill:String,clip:String,ground:bool,reach:bool)->Vector2:
	if skill in STAGING:return STAGING[skill]
	if unit in FEATURED and skill in FEATURED[unit]:return FEATURED[unit][skill]
	var side:=58. if reach or skill in ["hua_blade","lin_thrust","lin_predator","hua_pin","song_fire","song_banner","gong_icewall"] else 28.
	if unit in ["xiang_chong","li_gun"] and clip=="Cast":side=-34.
	return Vector2(side,27. if ground else 11.)

static func solve(actor:Node3D,angles:Vector2,aspect:float,skill:String,room:=Vector2.ONE)->Vector3:
	var yaw:=roundi(rad_to_deg(angles.x))
	var pitch:=roundi(rad_to_deg(angles.y))
	var index:="%s/%s/%d/%d"%[actor.key,actor.clip,yaw,pitch]
	# 角度相同的 Cast 仍可能有不同枪尖极值。只在选招或窗口改变时查表，
	# 普通动作和未列出的镜头继续复用原取景参数。
	var extents:Array=Studio.PLANES.get(index+"/"+skill,[]) if not skill.is_empty() else []
	if extents.is_empty():extents=Profiles.PLANES.get(index,[])
	if extents.is_empty():return Vector3.ZERO
	var span:=clampf(aspect,4./3.,16./9.)
	var w:=inverse_lerp(4./3.,16./9.,span)
	var up:=float(extents[0])*.001+.012
	var down:=float(extents[1])*.001+.012
	var left:=lerpf(extents[4],extents[2],w)*.001+.02
	var right:=lerpf(extents[5],extents[3],w)*.001+.02
	# 招式会带进英雄以外的角色。只在初次取景合并各自的边界，逐帧随兽群
	# 的进退改变焦距会让视野来回跳。经典手动环绕与缩放仍由玩家接管。
	var company:Array=Company.PLANES.get(index+"/"+skill,[]) if not skill.is_empty() else []
	if company:
		up=maxf(up,float(company[0])*.001+.024)
		down=maxf(down,float(company[1])*.001+.024)
		left=maxf(left,lerpf(company[4],company[2],w)*.001+.031)
		right=maxf(right,lerpf(company[5],company[3],w)*.001+.031)
	# 百步穿杨的枝干和巨箭在人物模型之外。给左侧断口留出纵深，避开生平底纹。
	if skill=="hua_blade":left=maxf(left,1.91+LEFT*span*1.59)
	var lower:=minf(LOWER,TAN28*maxf(.21,room.y-.515))
	var edge:=minf(RIGHT,TAN28*maxf(.19,room.x-.514))
	# 支撑值按原始边缘投影。收窄时，给在舞台轴心后方的枪尾和龙尾留出纵深。
	down+=(LOWER-lower)*1.5
	right+=(RIGHT-edge)*span*1.5
	var focus:=maxf((up+down)/(UPPER+lower),(left+right)/((LEFT+edge)*span))
	var scale:float=actor.avatar.scale.y
	var minimum:=4.84*scale if skill.is_empty() else 5.83*scale
	var anchor:=.068
	match skill:
		"gong_dragon","gong_slow","gong_rain","gong_wall","wu_tigers","hua_rain":
			minimum=maxf(minimum,6.87)
		"hua_blade":
			minimum=maxf(minimum,7.61)
			anchor=.155
		"hua_pin":
			minimum=maxf(minimum,7.04)
			anchor=.107
		"lu_zhishen_q","lu_zhishen_r","lu_zhishen_e":
			minimum=maxf(minimum,7.12)
	focus=maxf(focus,minimum)
	# 保持角色中心，不能为了容纳向外长出的兵器将人挤到视窗两端。
	var min_shift:=.0 if company else .027
	focus=maxf(focus,maxf(left/(LEFT*span+.118),right/(edge*span-min_shift)))
	var ideal:=(up-down-(UPPER-lower)*focus)*.5
	var mid:=clampf(ideal,up-UPPER*focus,lower*focus-down)
	var height:=mid/cos(angles.y)
	var dist:=focus-height*sin(angles.y)
	var shift:=clampf(dist*anchor,left-LEFT*span*focus,edge*span*focus-right)
	return Vector3(dist,height,shift/dist)
