extends Control
## 实战和人物志共用的技能图标。能读取图谱原画时优先原画，否则按招式和效果选取纹样。
# 技能 id → 矢量图标种类。花荣神射四式各有专属图标；其余英雄按招式归类，整张命令卡都图标化。
const ICON_TOKENS := {
	"gong_blackrain":"cloudburst", "gong_icewall":"ice_barrier", "wu_wine":"wine_bowl", "li_fury":"twin_axe", "li_axes":"twin_axe",
		"hua_blink":"wing", "gong_slow":"k_beast", "hua_shot": "bow", "hua_rain": "rain", "hua_pin": "pin", "hua_eye": "eye", "hua_blade": "snipe",
	"song_rally": "banner", "song_banner": "banner", "song_fire": "fire", "song_lead": "star",
	"lin_thrust": "spear", "lin_sweep": "k_shield", "lin_predator": "star", "lin_chrono": "spear",
	"lin_charge": "spear", "lin_storm": "blade", "lin_drill": "star",
	"li_berserk": "axe", "li_whirl": "axe", "li_rage": "axe", "li_brawn": "star",
	"wu_fire": "fire", "gongsun_thunder": "thunder", "bai_drug": "drug", "zhang_drag": "wave",
}

var _art_icon_id := ""
var _art_icon_tex: Texture2D = null
# 按效果 kind 回退的技能图标：400+ 生成技能没有专属 token 时用它，避免一律「名称首字」（信息噪声）。
const KIND_ICON := {
	"smite": "k_burst", "line_nuke": "spear", "sector_nuke": "spear", "fissure": "k_burst", "echo": "k_burst", "knockback": "k_burst",
	"bolt": "k_bolt", "hook": "k_hook", "pull": "k_hook", "swap": "k_swap",
	"blink": "wing", "charge": "spear", "haste": "wing", "atkspeed": "wing",
	"global_nuke": "thunder", "chain_nuke": "thunder",
	"fire_dot": "fire", "fire_line": "fire", "fire_trail": "fire", "black_rain": "cloudburst",
	"shield": "k_shield", "ice_wall": "ice_barrier", "self_buff": "star", "passive": "star",
	"rally": "banner", "heal_wave": "k_heal", "summon": "k_summon", "ward": "k_summon",
	"chrono": "k_clock", "slow_aura": "wave", "debuff": "k_skull", "hex": "k_skull",
		"weapon_toggle": "saber", "drag": "wave", "drunk_buff": "drug", "drunk_god": "drug", "orbit_axes": "axe",
		"hua_pin_target": "pin", "hua_snipe": "snipe", "lin_guard": "k_shield", "lin_duel": "spear",
	"channel": "k_aim", "invis": "k_ghost", "transform": "k_beast",
}

func _ability_art_icon(ability_id: String) -> Texture2D:
	if ability_id == _art_icon_id:
		return _art_icon_tex
	_art_icon_id = ability_id
	_art_icon_tex = null
	var art = get_node_or_null("/root/Art")
	if not art:return null
	var path: String = art.ability_icon_path(ability_id)
	# 原生大图与本作 arts 图标已生成 mipmap，缩进实战按钮时一同采样。
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if (path.begins_with("res://chronicle/cards/arts/") or path.begins_with("res://chronicle/cards/sigils78/") or path.begins_with("res://assets/ui/skills_v2/") or path.begins_with("res://assets/ui/ruan_xiaowu_skills_20261016/") or path.begins_with("res://assets/ui/liu_tang_pudao_skills_20261016/") or path.begins_with("res://assets/ui/shi_en_staff_skills_20261015/") or path.begins_with("res://assets/ui/ruan_xiaoqi_spear_skills_20261016/")) else CanvasItem.TEXTURE_FILTER_PARENT_NODE
	if path != "":
		_art_icon_tex = art.ability_icon_texture(path)
	return _art_icon_tex

## 在徽记方块内画矢量技能图标。token 见 ICON_TOKENS；ink=亮描线，ac=技能色描线（未学则压暗）。
func _draw_ability_icon(token: String, ir: Rect2, col: Color, lit: bool) -> void:
	var cx := ir.position.x + ir.size.x * 0.5
	var cy := ir.position.y + ir.size.y * 0.45
	var sc := ir.size.x / 52.0
	# 整张矢量图标绕中心按盒子缩放（连线宽一起）；sc=1 即恒等变换，桌面渲染零变化。
	if sc != 1.0:
		draw_set_transform(Vector2(cx, cy) * (1.0 - sc), 0.0, Vector2(sc, sc))
	var a := 0.96 if lit else 0.5
	var ink := Color(1, 0.98, 0.9, a)
	var ac := Color(col.r, col.g, col.b, a)
	match token:
		"cloudburst":
			# 黑雨的云、斜雨线与花荣的箭簇分开。
			var mid:=Vector2(cx,cy)
			for seed in [Vector3(-8.,-4.,6.7),Vector3(.0,-8.,8.4),Vector3(8.,-4.,6.)]:
				draw_circle(mid+Vector2(seed.x,seed.y),seed.z,ac,true,-1.,true)
			draw_line(mid+Vector2(-11.,1.),mid+Vector2(11.,1.),ink,2.,true)
			for j in [-1,0,1]:
				var head:=mid+Vector2(float(j)*8.+2.5,4.)
				draw_line(head,head+Vector2(-4.,9.+(3. if j==0 else .0)),ink,2.9,true)
		"wine_bowl":
			var mid:=Vector2(cx,cy)
			var gold:=Color(1.,.75,.37,a)
			draw_colored_polygon(PackedVector2Array([mid+Vector2(-17.,-3.),mid+Vector2(16.,-3.),
					mid+Vector2(12.,6.),mid+Vector2(5.,11.),mid+Vector2(-6.,11.),mid+Vector2(-13.,6.)]),ac)
			draw_line(mid+Vector2(-6.,13.),mid+Vector2(6.,13.),ink,3.,true)
			draw_line(mid+Vector2(-16.,-3.),mid+Vector2(16.,-3.),ink,3.,true)
			draw_line(mid+Vector2(-11.,2.),mid+Vector2(10.,2.),gold,2.2,true)
			draw_arc(mid+Vector2(-5.,-13.),6.,.06,1.65,10,gold,2.4,true)
			draw_circle(mid+Vector2(7.,-10.),2.4,gold,true,-1.,true)
		"twin_axe":
			var mid:=Vector2(cx,cy)
			for side in [-1.,1.]:
				var h:=Vector2(8.*side,-8.)
				var d:=Vector2(side,-1.).normalized()
				var n:=Vector2(side,1.).normalized()
				draw_line(mid+h-d*27.,mid+h+d*5.,ink,2.8,true)
				var shape:=PackedVector2Array([mid+h+d*4.,mid+h+n*7.+d*8.,mid+h+n*11.+d*3.,
					mid+h+n*12.-d*5.,mid+h+n*9.-d*10.,mid+h-d*3.])
				draw_colored_polygon(shape,Color(1.,.41,.17,a))
				draw_polyline(shape.slice(1,5),ink,1.85,true)
		"ice_barrier":
			for j in [-1,0,1]:
				var at:=Vector2(cx+10.*j,cy+10.)
				var crown:=at+Vector2(3.*j,-31. if j==0 else -23.)
				draw_colored_polygon(PackedVector2Array([at+Vector2(-5.,3.),crown,at+Vector2(5.,3.)]),ac)
				draw_line(at+Vector2(-4.,.0),crown,ink,2.2,true)
			draw_line(Vector2(cx-15.,cy+13.),Vector2(cx+15.,cy+13.),ink,2.1,true)
		"bow":   # 百步穿杨：弓 + 搭箭右射
			draw_arc(Vector2(cx - 11, cy), 15.0, -1.15, 1.15, 18, ac, 3.0)
			draw_line(Vector2(cx - 11 + 15.0 * cos(-1.15), cy + 15.0 * sin(-1.15)), Vector2(cx - 11 + 15.0 * cos(1.15), cy + 15.0 * sin(1.15)), ink, 1.2)
			draw_line(Vector2(cx - 11, cy), Vector2(cx + 13, cy), ink, 2.2)
			draw_colored_polygon(PackedVector2Array([Vector2(cx + 18, cy), Vector2(cx + 11, cy - 4.5), Vector2(cx + 11, cy + 4.5)]), ink)
			draw_line(Vector2(cx - 11, cy), Vector2(cx - 16, cy - 4), ac, 1.6)
			draw_line(Vector2(cx - 11, cy), Vector2(cx - 16, cy + 4), ac, 1.6)
		"snipe":   # 百步穿杨：贯穿靶心的长箭，区别于旧“拔刀换武”图标
			draw_arc(Vector2(cx + 6, cy), 12.0, 0.0, TAU, 24, ac, 2.2)
			draw_arc(Vector2(cx + 6, cy), 5.0, 0.0, TAU, 18, ink, 1.5)
			draw_line(Vector2(cx - 18, cy), Vector2(cx + 17, cy), ink, 2.6)
			draw_colored_polygon(PackedVector2Array([Vector2(cx + 20, cy), Vector2(cx + 12, cy - 5), Vector2(cx + 12, cy + 5)]), ink)
			for sa in [0.0, PI * 0.5, PI, PI * 1.5]:
				var sd := Vector2(cos(sa), sin(sa))
				draw_line(Vector2(cx + 6, cy) + sd * 14.0, Vector2(cx + 6, cy) + sd * 18.0, ac, 1.6)
		"rain":  # 箭雨：三支斜向下落的箭
			for i in range(3):
				var ox := (float(i) - 1.0) * 11.0 + 2.0
				var tp := Vector2(cx + ox - 5, cy - 15)
				var bp := Vector2(cx + ox + 4, cy + 14)
				draw_line(tp, bp, ink, 2.0)
				var d := (bp - tp).normalized()
				var pp := d.orthogonal()
				draw_colored_polygon(PackedVector2Array([bp + d * 4.0, bp - d * 3.0 + pp * 3.5, bp - d * 3.0 - pp * 3.5]), ink)
				draw_line(tp, tp - d * 4.0 + pp * 3.0, ac, 1.4)
				draw_line(tp, tp - d * 4.0 - pp * 3.0, ac, 1.4)
		"pin":   # 定身神箭：大箭穿环
			draw_arc(Vector2(cx + 4, cy), 11.0, 0.0, TAU, 22, ac, 2.4)
			draw_line(Vector2(cx - 17, cy - 6), Vector2(cx + 15, cy + 6), ink, 2.6)
			var dd := (Vector2(cx + 15, cy + 6) - Vector2(cx - 17, cy - 6)).normalized()
			var op := dd.orthogonal()
			draw_colored_polygon(PackedVector2Array([Vector2(cx + 15, cy + 6) + dd * 5.0, Vector2(cx + 15, cy + 6) - dd * 3.5 + op * 4.0, Vector2(cx + 15, cy + 6) - dd * 3.5 - op * 4.0]), ink)
			for i in range(5):
				draw_circle(Vector2(cx - 12.0 + float(i) * 6.0, cy - 15.0), 1.8, ac)
		"eye":   # 小李广（神射被动）：靶心
			draw_arc(Vector2(cx, cy), 14.0, 0.0, TAU, 26, ac, 2.0)
			draw_arc(Vector2(cx, cy), 8.0, 0.0, TAU, 20, ink, 1.6)
			draw_circle(Vector2(cx, cy), 3.0, ac)
		"fire":  # 火攻：火苗
			draw_colored_polygon(PackedVector2Array([Vector2(cx, cy - 16), Vector2(cx + 10, cy + 2), Vector2(cx + 5, cy + 13), Vector2(cx - 5, cy + 13), Vector2(cx - 10, cy + 2)]), ac)
			draw_colored_polygon(PackedVector2Array([Vector2(cx, cy - 6), Vector2(cx + 5, cy + 4), Vector2(cx, cy + 12), Vector2(cx - 5, cy + 4)]), ink)
		"banner":  # 替天行道：旗
			draw_line(Vector2(cx - 9, cy - 16), Vector2(cx - 9, cy + 16), ink, 2.0)
			draw_colored_polygon(PackedVector2Array([Vector2(cx - 9, cy - 15), Vector2(cx + 14, cy - 10), Vector2(cx - 9, cy - 1)]), ac)
		"wing":  # 神行：三道速度气流
			for i in range(3):
				var yy := cy - 9.0 + float(i) * 9.0
				draw_arc(Vector2(cx + 4, yy), 12.0 - float(i) * 1.5, deg_to_rad(150), deg_to_rad(265), 14, ac if i == 1 else ink, 2.0)
		"blade":  # 横扫：刀光弧 + 火花
			draw_arc(Vector2(cx - 4, cy + 4), 17.0, deg_to_rad(-75), deg_to_rad(25), 18, ink, 3.0)
			draw_line(Vector2(cx + 9, cy - 12), Vector2(cx + 15, cy - 16), ac, 1.6)
			draw_line(Vector2(cx + 11, cy - 8), Vector2(cx + 17, cy - 10), ac, 1.4)
		"spear":  # 冲锋：枪
			draw_line(Vector2(cx - 15, cy + 14), Vector2(cx + 11, cy - 12), ink, 2.4)
			draw_colored_polygon(PackedVector2Array([Vector2(cx + 16, cy - 16), Vector2(cx + 7, cy - 13), Vector2(cx + 12, cy - 7)]), ink)
		"axe":   # 黑旋风：板斧
			draw_line(Vector2(cx - 10, cy + 15), Vector2(cx + 6, cy - 12), ink, 2.2)
			draw_arc(Vector2(cx + 4, cy - 8), 12.0, deg_to_rad(-60), deg_to_rad(80), 16, ac, 6.0)
		"thunder":  # 五雷：闪电
			draw_colored_polygon(PackedVector2Array([Vector2(cx + 2, cy - 16), Vector2(cx - 8, cy + 2), Vector2(cx - 1, cy + 2), Vector2(cx - 6, cy + 16), Vector2(cx + 9, cy - 4), Vector2(cx + 2, cy - 4)]), ac)
		"drug":  # 蒙汗药：酒葫芦
			draw_circle(Vector2(cx, cy + 5), 11.0, ac)
			draw_circle(Vector2(cx, cy - 8), 5.0, ac)
			draw_line(Vector2(cx - 3, cy - 13), Vector2(cx + 3, cy - 13), ink, 2.0)
		"wave":  # 浪里拖人：水波
			for i in range(3):
				draw_arc(Vector2(cx, cy - 8.0 + float(i) * 9.0), 14.0, deg_to_rad(20), deg_to_rad(160), 16, ac if i == 1 else ink, 2.0)
		"saber":  # 拔刀·换刀（大招）：单刀 + 双向小箭暗示切换
			draw_colored_polygon(PackedVector2Array([Vector2(cx - 12, cy + 14), Vector2(cx + 14, cy - 12), Vector2(cx + 17, cy - 9), Vector2(cx - 9, cy + 16)]), ink)
			draw_line(Vector2(cx - 16, cy + 10), Vector2(cx - 7, cy + 18), ac, 2.6)   # 护手
			draw_line(Vector2(cx - 12, cy + 14), Vector2(cx - 17, cy + 19), ac, 3.4)  # 刀柄
			draw_line(Vector2(cx - 4, cy - 9), Vector2(cx - 12, cy - 9), ac, 1.6)     # 切换小箭
			draw_colored_polygon(PackedVector2Array([Vector2(cx - 14, cy - 9), Vector2(cx - 10, cy - 12), Vector2(cx - 10, cy - 6)]), ac)
		"star":  # 被动：四芒星
			draw_colored_polygon(PackedVector2Array([Vector2(cx, cy - 15), Vector2(cx + 4, cy - 4), Vector2(cx + 15, cy), Vector2(cx + 4, cy + 4), Vector2(cx, cy + 15), Vector2(cx - 4, cy + 4), Vector2(cx - 15, cy), Vector2(cx - 4, cy - 4)]), ink)
			draw_circle(Vector2(cx, cy), 3.0, ac)
		"k_burst":  # 爆发/震击：放射星芒
			for i in range(8):
				var ba := float(i) * TAU / 8.0
				draw_line(Vector2(cx, cy) + Vector2(cos(ba), sin(ba)) * 5.0, Vector2(cx, cy) + Vector2(cos(ba), sin(ba)) * 15.0, ac, 2.4)
			draw_circle(Vector2(cx, cy), 4.0, ink)
		"k_bolt":  # 单体弹：带尾迹的飞镖
			draw_line(Vector2(cx - 15, cy + 6), Vector2(cx + 9, cy - 6), ac, 2.0)
			draw_colored_polygon(PackedVector2Array([Vector2(cx + 16, cy - 10), Vector2(cx + 6, cy - 8), Vector2(cx + 11, cy - 1)]), ink)
			draw_line(Vector2(cx - 15, cy + 6), Vector2(cx - 18, cy + 9), ac, 1.4)
		"k_hook":  # 钩镰/钩拉：倒钩
			draw_line(Vector2(cx - 11, cy - 14), Vector2(cx - 11, cy + 5), ink, 2.4)
			draw_arc(Vector2(cx - 1, cy + 5), 10.0, deg_to_rad(90), deg_to_rad(300), 16, ac, 2.6)
			draw_colored_polygon(PackedVector2Array([Vector2(cx - 1, cy - 5), Vector2(cx - 5, cy), Vector2(cx + 3, cy)]), ink)
		"k_swap":  # 换位：两道对旋弧箭
			draw_arc(Vector2(cx, cy), 12.0, deg_to_rad(20), deg_to_rad(160), 16, ac, 2.4)
			draw_arc(Vector2(cx, cy), 12.0, deg_to_rad(200), deg_to_rad(340), 16, ink, 2.4)
			draw_colored_polygon(PackedVector2Array([Vector2(cx + 12, cy), Vector2(cx + 7, cy - 5), Vector2(cx + 7, cy + 3)]), ac)
			draw_colored_polygon(PackedVector2Array([Vector2(cx - 12, cy), Vector2(cx - 7, cy + 5), Vector2(cx - 7, cy - 3)]), ink)
		"k_shield":  # 护盾/冰墙：盾牌
			draw_colored_polygon(PackedVector2Array([Vector2(cx, cy - 15), Vector2(cx + 13, cy - 9), Vector2(cx + 11, cy + 8), Vector2(cx, cy + 16), Vector2(cx - 11, cy + 8), Vector2(cx - 13, cy - 9)]), ac)
			draw_colored_polygon(PackedVector2Array([Vector2(cx, cy - 9), Vector2(cx + 7, cy - 5), Vector2(cx + 6, cy + 5), Vector2(cx, cy + 10), Vector2(cx - 6, cy + 5), Vector2(cx - 7, cy - 5)]), ink)
		"k_heal":  # 治疗：十字
			draw_rect(Rect2(cx - 4, cy - 13, 8, 26), ac)
			draw_rect(Rect2(cx - 13, cy - 4, 26, 8), ac)
		"k_summon":  # 召唤/图腾：兽爪印
			draw_circle(Vector2(cx, cy + 5), 8.0, ac)
			for i in range(3):
				draw_circle(Vector2(cx - 8 + float(i) * 8.0, cy - 8), 3.2, ink)
		"k_clock":  # 定身/时空：钟面指针
			draw_arc(Vector2(cx, cy), 14.0, 0.0, TAU, 26, ac, 2.2)
			draw_line(Vector2(cx, cy), Vector2(cx, cy - 9), ink, 2.0)
			draw_line(Vector2(cx, cy), Vector2(cx + 7, cy + 2), ink, 2.0)
		"k_skull":  # 减益/诅咒/变形：骷髅
			draw_circle(Vector2(cx, cy - 2), 11.0, ac)
			draw_rect(Rect2(cx - 5, cy + 7, 10, 6), ac)
			draw_circle(Vector2(cx - 4, cy - 3), 2.4, ink)
			draw_circle(Vector2(cx + 4, cy - 3), 2.4, ink)
		"k_aim":  # 引导/炮击：准星
			draw_arc(Vector2(cx, cy), 13.0, 0.0, TAU, 26, ac, 2.0)
			draw_line(Vector2(cx - 17, cy), Vector2(cx - 6, cy), ink, 2.0)
			draw_line(Vector2(cx + 6, cy), Vector2(cx + 17, cy), ink, 2.0)
			draw_line(Vector2(cx, cy - 17), Vector2(cx, cy - 6), ink, 2.0)
			draw_line(Vector2(cx, cy + 6), Vector2(cx, cy + 17), ink, 2.0)
			draw_circle(Vector2(cx, cy), 2.4, ac)
		"k_ghost":  # 隐身：幽灵
			draw_colored_polygon(PackedVector2Array([Vector2(cx - 10, cy + 14), Vector2(cx - 10, cy - 4), Vector2(cx, cy - 15), Vector2(cx + 10, cy - 4), Vector2(cx + 10, cy + 14), Vector2(cx + 5, cy + 9), Vector2(cx, cy + 14), Vector2(cx - 5, cy + 9)]), ac)
			draw_circle(Vector2(cx - 4, cy - 3), 2.2, ink)
			draw_circle(Vector2(cx + 4, cy - 3), 2.2, ink)
		"k_beast":  # 变身：兽首獠牙
			draw_colored_polygon(PackedVector2Array([Vector2(cx - 12, cy - 10), Vector2(cx, cy - 4), Vector2(cx + 12, cy - 10), Vector2(cx + 8, cy + 6), Vector2(cx, cy + 14), Vector2(cx - 8, cy + 6)]), ac)
			draw_colored_polygon(PackedVector2Array([Vector2(cx - 5, cy + 4), Vector2(cx - 2, cy + 12), Vector2(cx + 1, cy + 4)]), ink)
			draw_colored_polygon(PackedVector2Array([Vector2(cx + 5, cy + 4), Vector2(cx + 2, cy + 12), Vector2(cx - 1, cy + 4)]), ink)
	if sc != 1.0:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
