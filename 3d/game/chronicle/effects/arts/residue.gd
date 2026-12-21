extends RefCounted
## 视觉寿命逐条绑定 _ground_dots，跟随、半秒跳伤与加载均不另设定时器。
## 郝思文 W 只跟实际受击者。三个名为 fire_dot 的逻辑区不应一律烧橙火。
const Ground = preload("res://chronicle/effects/arts/residue.gdshader")
const SURROGATES := ["fan_rui_q","jin_dajian_e","zheng_tianshou_e"]
const BOOK := {
	"guan_barrage":[0,"ea984a","箭孔边保留零星暗火与余烬"],
	"hua_rain":[1,"eba94d","灼痕和余火标出实箭落地后的续伤范围"],
	"chai_jin_q":[2,"c974ff","砸痕裂隙中仍有紫焰随伤害节奏跳动"],
	"suo_chao_w":[3,"ff732b","斧形烙痕双钩间断吐火"],
	"yang_xiong_r":[4,"bd5199","狱门留下裂开的焦炭与余焰"],
	"xie_zhen_e":[5,"b3dc62","绿毒液聚在浅坑，泡沫依次破开"],
	"hao_siwen_w":[6,"a5e5ff","碎冰沿实际受击者的双脚攀升，随其移动"],
	"wei_dingguo_q":[7,"ff762a","黑油沿地面漫开，边缘轮流冒火"],
	"pei_xuan_q":[8,"cc6ecb","两张朱封下的墨痕留在原地"],
	"ou_peng_q":[9,"f3c960","金色飞羽缓慢掠过碎甲的落点"],
	"fan_rui_r":[10,"df62ae","双角残影留在暗火与燃灰间"],
	"kong_ming_w":[11,"ffa539","三股灵火仍在地表环绕莲心"],
	"kong_liang_q":[12,"f06e26","焦黑锁扣沿弧形热痕交替返红"],
	"hou_jian_e":[13,"d08bef","紫丝在结扣之间往复收紧"],
	"zhang_qing_cai_r":[14,"9cde6c","破荚落点持续冒出分层毒瘴"],
	"fan_rui_q":[15,"a899da","绿蛊在紫雾间穿行，地面不再冒出无关的烈火"],
	"jin_dajian_e":[16,"f7c273","齿轮沿铁轨交替咬合，擦出金属火星"],
	"zheng_tianshou_e":[17,"8d92f4","银针沿暗脉回闪，荧光持续汇向中心"],
}
const GLOW := Color("ffd288")
const ASH := Color("312921")
const UP := Vector3.UP
var live: Array[Patch] = []

class Patch:
	var id: String
	var row: Dictionary
	var apparatus: RefCounted
	var ring: MeshInstance3D
	var ink: ShaderMaterial
	var shown := false
	var kind: int
	var tone: Color
	var phase: float
	var span: float
	var radius: float
	var anchor: Vector3

func _disk(host, extent: float, type: int, dye: Color) -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = Ground
	paint.render_priority = -4
	paint.set_shader_parameter("slopes",host.heights)
	paint.set_shader_parameter("extent",extent)
	paint.set_shader_parameter("kind",type)
	paint.set_shader_parameter("tone",dye)
	return paint

func _form(art, at: Vector3, shader: ShaderMaterial, radius: float) -> MeshInstance3D:
	var field := MeshInstance3D.new()
	field.position = at
	field.mesh = art.sheet
	field.material_override = shader
	field.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	field.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	field.custom_aabb = AABB(Vector3(-radius,-26.,-radius),Vector3(2.*radius,52.,2.*radius))
	field.layers = 2
	return field

func warmup(art, room: SubViewport, focus: Vector3) -> void:
	var paint := _disk(art.host, .7, 2, GLOW)
	room.add_child(_form(art, focus, paint, .7))

func _adopt(show, row: Dictionary, id: String) -> void:
	var p := Patch.new()
	p.id = id
	p.row = row
	p.radius = float(row.r)/16.
	p.kind = BOOK[id][0]
	p.tone = Color(BOOK[id][1])
	var fx: Dictionary = show.battle.ability_def(id).effect
	p.span = maxf(float(row.t),float(fx.get("dot_dur",fx.get("dur",.01))))
	p.anchor = show.art._at(row.pos)
	p.phase = fposmod(p.anchor.x*.454+p.anchor.z*.81,TAU)
	if p.kind == 6:
		if not row.get("single_target",false):return
	else:
		if p.radius <= .0:return
		if p.kind == 16:
			# An emplacement has no saved firing direction. Its bearing is
			# fixed to the terrain, independent of where its caster walks.
			var start: Vector2 = row.pos - Vector2.from_angle(p.phase)*16.
			p.apparatus = show.build(id,"release",null,start,row.pos,1,{"radius":row.r})
			p.apparatus.duration=p.span
		p.ink = _disk(show.host,p.radius,p.kind,p.tone)
		p.ring = _form(show.art,p.anchor,p.ink,p.radius)
		p.ring.hide()
		show.art.add_child(p.ring)
	live.append(p)

func restore(show) -> void:
	var surrogates := {}
	for row: Dictionary in show.battle._ground_dots:
		var id: String = row.get("ability_id","")
		if not BOOK.has(id) or not show.handles(id) or row.t<=0.:continue
		_adopt(show,row,id)
		if id in SURROGATES:surrogates[id] = float(show.battle.ability_def(id).effect.dur)
	if surrogates.is_empty():return
	# 凌振旧炮与樊瑞影蛊均可能同帧落在一点，半径 120、时长 5 秒。
	# 新档优先找已隐藏的原生火场，旧档按铺设顺序让普通火场也占住自己的节点。
	var nodes: Array = show.battle.fx_root.get_children()
	var claimed := {}
	for row: Dictionary in show.battle._ground_dots:
		if row.t<=0.:continue
		var id: String = row.get("ability_id","")
		var substitute := surrogates.has(id)
		if not substitute and not id.is_empty() and show.battle.ability_def(id).get("effect",{}).get("kind","") != "fire_dot":continue
		var best := -1
		var distance := INF
		for i in nodes.size():
			var fx = nodes[i]
			if claimed.has(i) or not fx.has_method("effect_name") or fx.effect_name() != "GroundFireFx":continue
			if not substitute and not fx.visible:continue
			if substitute and not is_equal_approx(fx.dur,surrogates[id]):continue
			if fx.position.distance_to(row.pos)>.05 or absf(fx.rad-row.r)>.05:continue
			var delta := absf(fx.t-row.t)
			if delta>.07:continue
			if substitute and fx.visible:delta += 1.
			if delta < distance:
				distance = delta
				best = i
		if best < 0:continue
		claimed[best] = true
		if not substitute:continue
		var fire = nodes[best]
		show._replace(fire)
		# _spawn_ground_fire 紧随地火添加一次爆闪，存档保留节点顺序。
		# 只处理成对的爆闪，避免拿到同位置其他招式的独立爆闪。
		if best+1 >= nodes.size():continue
		var flash = nodes[best+1]
		if flash.has_method("effect_name") and flash.effect_name()=="FlameburstFx" \
				and flash.position.distance_to(fire.position)<=.05 and absf(flash.rad-fire.rad)<=.05 \
				and absf((flash.dur-flash.t)-(fire.dur-fire.t))<=.07:
			show._replace(flash)

func _registered(row: Dictionary) -> bool:
	for p in live:
		if is_same(p.row,row):return true
	return false

func _present(rows: Array, p: Patch) -> bool:
	if float(p.row.t)<=.0:return false
	for row in rows:
		if is_same(row,p.row):return true
	return false

func _sync_rows(show, rows: Array) -> void:
	# 物理步过滤到期项时会重建数组，存续的行仍是原字典。按引用逐行确认
	# 未变的前缀，跳过不由此处绘制的区域。相同内容的新行不能继承旧贴片。
	var matched := 0
	var first := rows.size()
	for i in rows.size():
		var row: Dictionary = rows[i]
		if matched < live.size() and is_same(live[matched].row,row):
			if float(row.t) > .0:
				matched += 1
				continue
		elif not BOOK.has(str(row.get("ability_id",""))) or float(row.t) <= .0:
			continue
		first = i
		break
	if matched == live.size() and first == rows.size():
		return
	# 删除、替换或换序后，仅未确认的部分需要重新查找。仍核对完整列表，
	# 避免重复引用同一行时多建贴片，或误删已经调换位置的贴片。
	for i in range(live.size()-1,matched-1,-1):
		var p := live[i]
		if not _present(rows,p):
			if p.ring:
				p.ring.hide()
				p.ring.queue_free()
			live.remove_at(i)
	for i in range(first,rows.size()):
		var row: Dictionary = rows[i]
		var id := str(row.get("ability_id",""))
		if BOOK.has(id) and float(row.t)>.0 and not _registered(row) and show.handles(id):
			_adopt(show,row,id)

func tick(show, ahead: float) -> void:
	var rows: Array = show.battle._ground_dots
	if live.is_empty() and rows.is_empty():return
	_sync_rows(show,rows)
	for p in live:
		var at: Vector2=p.row.pos
		var frost := p.kind==6
		var base: Vector3 = show.art._at(at) if frost else p.anchor
		p.shown = show.host.seen(at) and show.stage.eye.contains_effect(base,base,.76 if frost else p.radius,60.)
		if frost:
			var victim=p.row.get("follow")
			p.shown = p.shown and is_instance_valid(victim) and victim.hp>.0 and show.host.in_sight(victim)
		else:
			p.ring.visible=p.shown
		if not p.shown:continue
		var left:=maxf(.0, float(p.row.t)-ahead)
		var age:=maxf(.0,p.span-left)
		var pulse:=1.-smoothstep(.0,.22,fposmod(float(p.row.tick)-float(p.row.tick_t)+ahead,float(p.row.tick)))
		var fade:=(.54+.46*smoothstep(.0,.14,age))*(.35+.65*smoothstep(.0,.27,left))
		if frost:
			_ice(show.v,p,base,age,pulse,fade)
		else:
			p.ink.set_shader_parameter("clock",Vector3(age,pulse,fade))
			_detail(show,p,age,pulse,fade)

func _ice(v, p: Patch, base: Vector3, age: float, pulse: float, fade: float) -> void:
	for i in 3:
		var d:Vector3 = v.axis(.37+.41*age+i*TAU/3.)
		var point:Vector3 = base+d*.42+UP*(.19+.19*absf(sin(2.3*age+i*1.48)))
		v.item("crystal",point,d*.32+UP,.39+pulse*.14,p.tone,fade*.91,age+i)
		v.puff(point,.35+.32*pulse,p.tone,fade*.64,7,age*.71+i)

func _detail(show, p: Patch, age: float, pulse: float, fade: float) -> void:
	var v = show.v
	# The moving machinery stays tied to the damage clock, including when a
	# player restores during the trap. Never layer a second set of gear wheels.
	if p.apparatus:
		p.apparatus.age=age
		show.paint(p.apparatus)
		return
	var count := clampi(roundi(p.radius*.7),3,9)
	if p.kind==11:count=3
	var scale := clampf(p.radius*.25,.61,1.18)
	var drift: Vector3 = Vector3(.2,.0,-.12)
	for i in count:
		var seed := p.phase+i*2.39996
		var phase := fposmod(seed+age*(.86+.22*sin(13.*seed)),1.)
		var d:Vector3=v.axis(seed)
		var offset:=d*(.23+.56*fposmod(i*.621+p.phase,1.))
		if p.kind==11:offset=Vector3(cos(i*TAU/3.+age),.0,sin(i*TAU/3.+age))*.35
		var pos:Vector3=v.ground(p.anchor+offset*p.radius,.09)
		if not show.host.seen(Vector2(pos.x,pos.z)*16.):continue
		var rise:=sin(PI*phase)
		var a:=fade*rise
		match p.kind:
			0,1:
				# Shafts are separate physical weapons. Only stir embers at their roots.
				v.puff(pos+UP*(phase*.47)+drift*phase,.25+.31*phase,p.tone,a*(.41+.49*pulse),3,phase)
			2,3,4,7,10,11,12:
				var dye:=p.tone
				if p.kind==11:dye=[GLOW,Color("f67223"),Color("f5ddd0")][i]
				var length:=(.25+.82*rise+.31*pulse)*scale
				var tip:=pos+UP*length+drift*rise+d*.17
				v.ribbon(pos,tip,(.57+.51*rise)*scale,dye,a*.95,3,phase)
				if p.kind==7 or p.kind==4:
					v.puff(tip+drift*.2,.67+phase,ASH,a*.33,1,phase)
				elif pulse>.14:
					v.puff(tip,.26,dye,pulse*a,0,phase)
			5,14,15:
				var smoke := Color("605180") if p.kind==15 else p.tone.lerp(Color("506225"),.51)
				var ceiling:=1.23 if p.kind==15 else .66
				v.puff(pos+drift*phase+UP*(ceiling*phase),scale*(1.34+1.96*phase),smoke,a*.74,1,phase)
				var spot:=pos+UP*(.23+.26*rise)+d*.16
				if p.kind==15:
					var wing:=spot+UP*(.59+.21*pulse)+drift*sin(phase*TAU)*1.7
					v.item("leaf",wing,UP+d*sin(phase*TAU),.41,Color("9bea4d"),a,phase*TAU)
					v.glow(wing,.43,Color("aafb63"),a*.8,1.71)
					v.ribbon(wing,wing+UP*.33-d*.38,.19,Color("9bea4d"),a*.85,4,phase)
				else:
					v.puff(spot,(.28+.36*pulse)*scale,p.tone,a,2,phase)
			8,13:
				var knot:Vector3=v.ground(p.anchor,.2)
				v.ribbon(knot,pos+UP*rise*.31,.08+.09*rise,p.tone,a*.92,4 if p.kind==8 else 6,phase)
			9:
				v.item("feather",pos+UP*(.2+.41*rise)+drift*phase,d+UP*.42,scale*.8,p.tone,a,phase*TAU)
			17:
				var pin:Vector3=v.ground(p.anchor+offset*(.94-.77*phase)*p.radius,.18)
				v.item("needle",pin,d+UP*.39,.72,p.tone,a,phase)
				v.glow(pin,.38,p.tone,a,1.13)
