extends RefCounted
## 水浒英雄闯关的输入、界面和房间切换。战斗模拟不持有宿主或控件。
const Run = preload("res://chronicle/trials/expedition_run.gd")
const Ink = preload("res://ui/ink.gd")
const Story = Run.Story
var host
var run := Run.new()
var _settle := 0
var _portrait := ""
var reading := false
var chapter:=""
var _after_orders:Array[Callable]=[]
var _bad_target:=""
var _confirmed_at:=Vector2.INF
var _confirmed_step:=-1

func setup(stage, _mode: String, run_seed: int, heroes: Array) -> void:
	host = stage
	run.setup(run_seed,heroes,stage.challenge)
	_show_room()
	run.arts.opening(host,_ready_to_play)

func _ready_to_play()->void:
	for h in run.heroes:run.glyphs.learn(h)
	_hud()

func release()->void:
	_after_orders.clear()
	run.glyphs.clear_pending()
	if run.army:run.army.formation.clear()
	if run.boss:run.boss.end_attack()

func _show_room() -> void:
	_settle = 0
	_after_orders.clear()
	cancel_aim()
	var place = run.room
	host.land(place.theme, place.blocks, place.road, place.props)
	_sync()

func tick() -> void:
	if _settle > 0:
		_settle -= 1
		if _settle == 0:
			_resolve()
		return
	var current: int = run.leader.id
	var verse=run.glyphs.verses.get(run.leader.key)
	if verse and verse.hold_slot>=0:
		var button=host.binding("command_%d"%verse.hold_slot)
		verse.holding_command=button!=KEY_NONE and Input.is_key_pressed(button)
	if verse and verse.watch_slot>=0:
		var sample=host.arena.aim_sample
		verse.aim_world=sample.point if aim==verse.watch_slot and sample.get("valid",false) else Vector2.INF
	run.tick()
	if run.leader.id != current or run.phase >= Run.Phase.WON:cancel_aim()
	if aim>=0 and run.battle._ability_armed=="":cancel_aim()
	if not _after_orders.is_empty():
		var pending:=_after_orders
		_after_orders=[]
		if run.phase<Run.Phase.WON:
			for instruction in pending:instruction.call()
	for event in run.events:
		match event[0]:
			"sound": host.sound(event[1])
			"note": host.note(event[1])
			"courier":host.note(_intercept(event[1]))
	run.events.clear()
	_sync()
	if run.phase >= Run.Phase.WON:_settle=24

func _sync()->void:
	_hud()

func _resolve() -> void:
	run.glyphs.clear_pending()
	if run.phase == Run.Phase.LOST or run.floor_no == Run.LAST:
		var won := run.phase == Run.Phase.WON
		var cleared := run.floor_no if won else run.floor_no - 1
		var seconds := run.elapsed / 30
		var report := "%d 关　·　首领 %d 人　·　歼敌 %d　·　交战 %d 分 %02d 秒" % [
			cleared, cleared / 3, run.kills, seconds / 60, seconds % 60]
		if won:
			report = Story.ending(run) + "\n" + report
		else:
			var hint:=Story.defeat(run)
			report = hint + "\n" + report
		report+="\n"+Story.feats(run)
		var ranks:=PackedStringArray()
		for skill in run.leader.info.skills:
			ranks.append("%s %d 阶"%[skill.name,skill.rank] if skill.rank>0 else skill.name+" 未解锁")
		report += "\n%s　·　%d 级　·　%s"%[run.leader.label,run.growth.level,"　".join(ranks)]
		host.finish(won, "巨菇之乱 · 五将尽破" if won else "止步第 %d 关 · %s" % [run.floor_no, Story.TITLES[run.floor_no-1]], report)
		return
	if run.floor_no == 14:
		run.arts.finale(host,_equip.bind(0))
		return
	host.paths(Story.BRANCHES.get(run.floor_no + 1, []))
	run.arts.reward(host, run.floor_no, run.boss != null, _route)

func _route() -> void:
	var branch: int = host.branch() if run.floor_no + 1 in Story.BRANCHES else 0
	host.paths([])
	_equip(branch)

func _equip(branch:int)->void:
	# 先锁定所选路线和符文，再独立整备一次。第十四关也可在决战前整备。
	var gear=run.arts.gear
	var options:=[]
	var n:int=run.floor_no
	for offer:Dictionary in gear.actions():
		options.append([offer.label,offer.note,_receive.bind(n,branch,offer.id,offer.lane),offer.id,offer])
	options.append(["本关不取","放弃本次整备",_receive.bind(n,branch,"",-2),"",{"id":"","lane":-2}])
	host.choice("第 %d 关 · 整备行装"%n,"取一件装备或强化一次，下一关生效。",options)

func _receive(n:int,branch:int,id:String,lane:int)->void:
	if run.floor_no!=n or not run.arts.gear.choose(n,id,lane):return
	if id!="":host.sound("coin")
	_enter(branch)

func _enter(branch: int) -> void:
	run.enter(run.next_room(branch), branch)
	_show_room()

const FREE := -1
const ATTACK := -2
const WALK := -3
var aim := FREE
var release_key := KEY_NONE

func cancel_aim()->void:
	_confirmed_at=Vector2.INF
	aim=FREE
	release_key=KEY_NONE
	_clear_bad_target()
	if is_instance_valid(run.battle):run.battle.cancel_armed()

func suspend_input()->void:
	# 失焦或暂停期间收不到成对的松键事件。保留已下达的行动和换将，撤回尚未进入的瞄准。
	cancel_aim()
	for i in range(_after_orders.size()-1,-1,-1):
		var cmd:=_after_orders[i]
		if cmd.get_method() in [&"control",&"issue"]:continue
		if cmd.get_method()==&"key" and cmd.get_bound_arguments()[0] in [host.binding("subgroup"),KEY_F1,KEY_F2]:continue
		_after_orders.remove_at(i)

func _clear_bad_target()->void:
	if not _bad_target.is_empty() and host.hud.hint==_bad_target:host.hud.hint=""
	_bad_target=""

# 换将是选区变更，立即更新技能栏。只有上一条战斗指令还在排队时才等这一步结算。
# 同一输入批中的 W → 换将 → R 必须交给各自的施法者。
func control(index:=-1,center:=false)->void:
	if _settle:return
	if not run.orders.is_empty() or not _after_orders.is_empty():
		_after_orders.append(control.bind(index,center))
		return
	if index<0:
		if run.heroes.size()!=2:return
		index=2-run.leader.id
	if index>=run.heroes.size() or run.heroes[index].hp<=0.:return
	cancel_aim()
	run._switch(run.heroes[index])
	host._tracking=true
	if center:
		host._follow=run.leader.p
		host._reframe()
	_hud()

func _spell_started()->void:
	# 正常战场在输入回调里就已起手。首招同帧解冻显示，伤害仍只由战场物理步结算。
	if run.phase!=Run.Phase.READY:return
	run.action("start")
	host._freeze(false)

func _prepare(i:int,keyboard:=false)->void:
	if _settle:return
	if not _after_orders.is_empty() or not run.orders.is_empty():
		_after_orders.append(_prepare.bind(i,keyboard))
		return
	var b=run.battle
	var h:=run.leader
	if not is_instance_valid(h.unit):return
	var skill:Dictionary=run.arts.slots(h)[i]
	if skill.rank<=0:
		host.note("%s · %d 级解锁"%[skill.name,skill.next])
		return
	var rule=run.glyphs.verses.get(h.key)
	if rule and not rule.again(i).is_empty() and h.unit._stun_t<=0. and h.unit._silence_t<=0.:
		var aim_at:Vector2=host.ground_at(host.aim_pointer())
		run.action("again",[i,run.Board.logic(aim_at) if aim_at.is_finite() else h.unit.position+rule.forward()*80.])
		cancel_aim()
		return
	if skill.passive:
		host.note(skill.name+" · 常驻被动")
		return
	if _short_of_blood(h.unit,i):
		host.note("破釜沉舟 · 气血须超过 12%")
		return
	if not b.can_command_spell(h.unit,i):
		var state:Dictionary=b.hero_command_state(h.unit,i)
		host.note(skill.name+" · "+_countdown(h.cd[i],state.label))
		return
	cancel_aim()
	var held:int=host.binding("command_%d"%i) if keyboard and host.release_cast() else KEY_NONE
	b._command_hotkey(i,false,held)
	if b._ability_armed!="":
		aim=i
		release_key=b._release_cast_key
	else:
		_spell_started()
	_hud()

func issue(action:String,arg)->void:
	if _settle:return
	if not _after_orders.is_empty():
		_after_orders.append(issue.bind(action,arg))
		return
	if action=="lock" and (not is_instance_valid(arg.get("unit")) or arg.unit.hp<=.0):return
	cancel_aim()
	run.action(action,arg)

func key(code: int, cursor:=Vector2.INF, hit:=Vector2.INF, blocked:=false, snapshot:={}) -> void:
	if _settle or code == KEY_NONE:return
	if cursor==Vector2.INF and code in [host.binding("amove"),host.binding("alert")]:
		var px:Vector2=host.aim_pointer()
		cursor=host.ground_at(px)
		hit=host.hud.get_global_transform_with_canvas().affine_inverse()*px
		blocked=host.hud.blocks_field(hit)
	if not _after_orders.is_empty():
		if code==host.binding("amove") and not blocked:snapshot=_capture_pick(cursor,hit,snapshot)
		_after_orders.append(key.bind(code,cursor,hit,blocked,snapshot))
		return
	for i in 4:
		if code == host.binding("command_%d" % i):
			_prepare(i,true)
			return
	cancel_aim()
	if code == host.binding("amove"):
		aim = ATTACK
		if host.quick_amove():
			if blocked or not cursor.is_finite():cancel_aim()
			else:click(cursor,false,hit,snapshot)
	elif code == host.binding("move"):
		aim = WALK
	elif code==host.binding("stance"):
		run.action("stance")
	elif code in [host.binding("stop"),host.binding("hold")]:
		run.action("hold" if code==host.binding("hold") else "stop")
	elif code == host.binding("alert"):
		run.action("dash",cursor if not preload("res://scripts/touch_shell.gd").enabled() else Vector2.INF)
	elif code == host.binding("subgroup"):
		control()
	elif code == host.binding("item_0"):
		run.action("salve")
	elif code == host.binding("item_4"):
		open_book()
	elif code in [KEY_F1,KEY_F2]:
		host.select_hero(code-KEY_F1)

# 快速按放可能发生在上一条移动指令结算之前。松键也要进同一队列，落点取松开那一刻。
func release_at(code:int,p:Vector2,at:Vector2,blocked:bool,snapshot:={})->bool:
	if _settle or code==KEY_NONE:return false
	if not _after_orders.is_empty():
		if not blocked:snapshot=_capture_pick(p,at,snapshot)
		_after_orders.append(release_at.bind(code,p,at,blocked,snapshot))
		return true
	if release_key!=code:return false
	release_key=KEY_NONE
	if blocked or not p.is_finite():cancel_aim()
	else:click(p,false,at,snapshot)
	return true

func open_book(section:="")->void:
	if reading or host.stopped or _settle>0 or host._leaving:return
	suspend_input()
	reading=true
	chapter=section
	run.arts.inspect(host,close_book)

func close_book() -> void:
	chapter=""
	reading = false
	_hud()

func _pick(p:Vector2,at:Vector2,walk:=false)->Dictionary:
	if at.is_finite():
		var hit=host.eye.pick_actor(host.hud.get_global_transform_with_canvas()*at)
		if is_instance_valid(hit) and run._by_id.has(hit.entity_id):
			var picked:Dictionary=run._by_id[hit.entity_id]
			# 左键和指向技能仍能选中巨将全身。右键或触屏撤离只在脚边索敌。
			if picked.hp>0. and hit.hp>0. and (not walk or not picked.boss):return picked
	var nearest:={}
	var least:=1.
	for row in run.enemies+run.heroes:
		if row.hp<=0. or not is_instance_valid(row.unit):continue
		var score:float=p.distance_to(row.p)/maxf(.92,row.unit.radius/16.)
		if score<least:
			nearest=row
			least=score
	return nearest

# F1/F2 会立刻移镜头。只对跨逻辑步回放的点击保存当时点中的对象，空地也须记住。
# 待执行的指令可能改变瞄准模式，分别保留普通拾取与忽略巨将上身的撤离拾取。
func _capture_pick(p:Vector2,at:Vector2,snapshot:Dictionary)->Dictionary:
	if snapshot or not p.is_finite():return snapshot
	var normal:=_pick(p,at)
	var walk:=_pick(p,at,true) if normal.get("boss",false) else normal
	return {"normal":normal,"walk":walk}

func _clicked(p:Vector2,at:Vector2,snapshot:Dictionary,walk:=false)->Dictionary:
	if not snapshot:return _pick(p,at,walk)
	var row:Dictionary=snapshot.walk if walk else snapshot.normal
	if row and is_instance_valid(row.unit) and row.unit.hp>0.:return row
	return {}

func cast_point(p:Vector2)->Vector2:
	return Run.Board.logic(p.clamp(Run.Rooms.MIN_P,Run.Rooms.MAX_P))

func click(p:Vector2,right:bool,at:=Vector2.INF,snapshot:={},mouse:=false,twice:=false)->void:
	if _settle or not p.is_finite():return
	if not _after_orders.is_empty():
		_after_orders.append(click.bind(p,right,at,_capture_pick(p,at,snapshot),mouse,twice))
		return
	# 鼠标在同一落点双击确认，第二下不能变成自由移动而取消刚起手的技能。
	var repeat:=not right and twice and aim==FREE and _confirmed_at.distance_squared_to(at)<81. and run.elapsed-_confirmed_step<=18
	_confirmed_at=Vector2.INF
	if repeat:return
	if right and aim!=FREE:
		cancel_aim()
		return
	if aim in [ATTACK,WALK]:
		var picked:=_clicked(p,at,snapshot) if aim==ATTACK else {}
		if picked and picked.team==1:run.action("lock",picked)
		else:run.action("amove" if aim==ATTACK else "move",p)
		cancel_aim()
		return
	var row:=_clicked(p,at,snapshot,aim==FREE and (right or preload("res://scripts/touch_shell.gd").enabled()))
	if aim>=0:
		var b=run.battle
		var spec:Dictionary=b._aim_spec()
		var unit=row.get("unit")
		var exact:bool=spec.get("target","point")=="unit"
		var pos:Vector2=unit.position if exact and is_instance_valid(unit) else cast_point(p)
		b._cast_armed_at(b.to_screen(pos),exact,unit)
		if b._ability_armed!="":
			if unit==run.leader.unit and spec.get("effect",{}).get("kind","")=="swap":
				_bad_target="换位请点选其他单位"
			else:_bad_target="请点先锋、令官或首领" if spec.get("hero_only",false) else "请点选有效目标"
			host.note(_bad_target)
			if b._release_cast_key!=KEY_NONE:cancel_aim()
			return
		_clear_bad_target()
		aim=FREE
		release_key=KEY_NONE
		if mouse:
			_confirmed_at=at
			_confirmed_step=run.elapsed
		_spell_started()
	elif row and row.team==1:run.action("lock",row)
	elif row and not right:control(row.id-1)
	else:run.action("move",p)

func _short_of_blood(u:SagaUnit,i:int)->bool:
	return i==run.arts.hero(u.key).blood and u.hp<=u.max_hp*.12 and run.arts.Seals.BLOOD in run.arts.seals.chosen

func _countdown(ticks: int, default_text: String) -> String:
	return "%.1f 秒" % (ceili(ticks/3.)*.1) if ticks > 0 else default_text

# 一关一条，只提示当前英雄已经学会且能对令官使用的招式。
func _intercept(name:String)->String:
	var hero:Dictionary=run.leader
	var hint:String=name+"在侧翼！点「追击」"
	if run.floor_no>5:return hint+"截令"
	match hero.key:
		"hu_sanniang":
			if hero.unit.ability_slots[3].rank>0:return hint+"，再与令官身旁的小兵换位"
			return hint+"，红锦套索留住令官"
		"wu_song":return hint+"，闪到前方截住他"
		"lu_zhishen":return hint+"，朝令官前方打出地裂"
		"qin_ming":return hint+"，往令官脚下落雷"
		"lin_chong":return hint+"，沿直线一枪贯穿护卫"
		"li_kui":return hint+"，蓄力冲穿前排"
		"hua_rong":return hint+"，优先钉住令官"
		"wu_yong":return hint+"，用智珠穿过护卫"
		"gongsun_sheng":return hint+"，用黑雨截住去路"
		"song_jiang":return hint+"，在他前方放火"
	return hint+"截令"

const REPLY_SLOTS:={"wu_song":[2],"song_jiang":[2],"wu_yong":[1,0],"qin_ming":[1,0,3],
	"hua_rong":[1,2,3],"hu_sanniang":[0,1,3],"lu_zhishen":[0,3],"li_kui":[0,1],
	"lin_chong":[0],"gongsun_sheng":[1,0,2]}

func _counter_hint(h:Dictionary)->String:
	# 只报此刻能按的键。选择已就绪且在当前距离有机会命中的主动招，排除喝酒、召唤和被动。
	if run.phase!=Run.Phase.FIGHT or not is_instance_valid(h.unit) or not is_instance_valid(run.boss._giant):return "招式命中解毒"
	var u:SagaUnit=h.unit
	var giant:SagaUnit=run.boss._giant
	var dist:=u.position.distance_to(giant.position)
	for slot:int in REPLY_SLOTS.get(h.key,[]):
		if not run.battle.can_command_spell(u,slot) or _short_of_blood(u,slot):continue
		var skill:Dictionary=h.info.skills[slot]
		var spec:Dictionary=run.battle._abilities[skill.id]
		var e:Dictionary=spec.effect
		var until:float=run.boss._exposed/30.
		var delay:=float(spec.get("cast_windup",0.))+float(e.get("windup",0.))
		if e.kind in ["fire_dot","black_rain"]:delay+=.5
		if e.kind=="orbit_axes":delay+=float(e.get("tick",.5))
		if e.get("proj_speed",0.)>0.:delay+=maxf(.0,dist-giant.radius-u.radius)/e.proj_speed
		if delay>=until:continue
		var reach:float=run.battle.ability_cast_range(u,spec)
		if not spec.targeted and skill.id!="qin_ming_r":reach=spec.radius
		elif e.has("len"):reach=minf(reach,float(e.len)+giant.radius)
		if reach>0. and dist>reach:continue
		var name:String=skill.name
		if not preload("res://scripts/touch_shell.gd").enabled():name=host.key_label("command_%d"%slot)+" "+name
		return name+"命中解毒"
	return "可饮药解毒" if run.salve else "招式命中解毒"

func _hud() -> void:
	var touch := preload("res://scripts/touch_shell.gd").enabled()
	var h := run.leader
	if _portrait != h.key:
		host.profile(h.key)
		_portrait = h.key
	var goal:String=run.army.goal(run)
	if run.army.formation.left>0 and goal==run.army.formation.goal():
		goal="斩旗震敌　·　刷新闪避　%d/3"%run.army.formation.launches if run.army.formation.salvo else "躲开红区　·　借阵法打追兵"
	if run.boss and not run.enemies[0].waiting:
		goal=run.boss.goal()
		if run.boss._exposed>0 and h.state.get("spores",0)>run.glyphs.time:
			var bonus:int=run.boss._bonus()
			var prefix:="未破阵" if bonus==0 else ("%s +%d%%"%[run.boss.opening_label(),bonus])
			goal="%s　%.1f 秒　·　%s"%[prefix,ceilf(run.boss._exposed/3.)*.1,_counter_hint(h)]
	var slots:Array=run.arts.slots(h)
	if aim >= 0:
		var choose:="点选位置" if slots[aim].target=="point" else "点选目标"
		if release_key!=KEY_NONE and not touch:choose="松开 "+host.key_label("command_%d"%aim)+" 施放"
		goal=slots[aim].name+"  ·  "+choose+("  ·  再点技能取消" if touch else "  ·  右键取消")
	elif aim != FREE:
		goal = ("攻击移动" if aim == ATTACK else "移动") + "  ·  指定位置"
	var foes := 0
	for e in run.enemies:
		if e.hp > 0 and not e.has("prop"):foes += 1
	var progress:="第 %d/%d 波　场上 %d　总兵力 %d"%[run.army.wave,run.army.waves,foes,run.army.ROSTER[run.floor_no]]
	host.header("第 %02d / 15 关　%s　　%s"%[run.floor_no,Story.TITLES[run.floor_no-1],progress],goal)
	var buttons:=[]
	for i in 4:
		var skill:Dictionary=slots[i].duplicate()
		skill.key=host.key_label("command_%d"%i)
		skill.left=h.cd[i]
		var available:bool=is_instance_valid(h.unit) and skill.rank>0 and not bool(skill.passive)
		var desc:String=skill.desc if skill.rank>0 else "%d 级解锁"%skill.next
		var queued:=false
		if skill.id=="guan_sheng_w" and is_instance_valid(h.unit):
			skill.cd=roundi(h.unit.slot_cd(i)*30.)
		if available:
			var u:SagaUnit=h.unit
			var state:Dictionary=run.battle.hero_command_state(u,i)
			queued=state.state in ["casting","approaching"]
			available=run.battle.can_command_spell(u,i)
			if _short_of_blood(u,i):desc="气血不足"
			elif not state.label.is_empty():desc=state.label
			elif u.slot_max_charges(i)>0:
				desc=("忠旗" if u.slot_cast_sequence(i)%2==0 else "义旗")+" ×%d"%u.slot_charges(i)
			skill.cd=roundi(u.slot_cd(i)*30.)
			var dist:float=run.battle.ability_cast_range(u,run.battle.ability_def(skill.id))
			skill.reach=dist/16. if is_finite(dist) else .0
		var verse=run.glyphs.verses.get(h.key)
		if skill.rank>0 and verse and is_instance_valid(h.unit) and not verse.again(i).is_empty():
			available=h.unit._stun_t<=0. and h.unit._silence_t<=0.
			desc=verse.again(i)
			skill.left=0
			skill.passive=false
		var label:="%s%s\n%s"%["" if touch else skill.key+" ",skill.name,_countdown(skill.left,desc)]
		buttons.append([label,_button.bind(i),available,aim==i or queued,skill.id,skill])
	var other: Dictionary = run.heroes[2-h.id] if run.heroes.size() == 2 else {}
	var blocked:bool=not is_instance_valid(h.unit) or h.unit._stun_t>0. or h.unit._root_t>0.
	var dash_tip:="向前疾行" if touch else "向鼠标闪避"
	if not is_instance_valid(h.unit):dash_tip="已倒下"
	elif blocked:dash_tip="眩晕中" if h.unit._stun_t>0. else "定身中"
	var care=run.care
	var medicine:String="全队+"+care.label(care.DRAUGHT)
	if run.army.sealed_medicine:medicine="本关禁药"
	elif care.bottles==0:medicine="已用尽"
	elif not run.salve:medicine=_countdown(care.remaining(run.elapsed),medicine)
	var specs := [
		["alert","闪避",_countdown(h.dash,dash_tip),h.dash==0 and not blocked],
		["item_0","饮药×%d"%care.bottles,medicine,run.salve],
		["subgroup","换将",other.label if other and other.hp > 0 else ("已倒下" if other else "单将"),other.get("hp",0)>0],
		["item_4","查阅","招式符文",true]]
	for spec in specs:
		var label: String = ("" if touch else host.key_label(spec[0])+" ")+spec[1]+"\n"+spec[2]
		buttons.append([label,key.bind(host.binding(spec[0])),spec[3],false,"",{}])
	var hints := ("点地行军，点敌追击" if touch else "右键行军或追击　%s 攻击移动" % host.key_label("amove"))
	hints += "\n" + ("点小地图查看战场" if touch else "方向键移镜　F1 / F2 跟随好汉")
	host.bar("%s　气血 %d / %d" % [h.label, ceili(h.hp), h.max_hp], hints, buttons)

func _button(i: int) -> void:
	if i == aim:cancel_aim()
	else:_prepare(i)

func _marker_visible(c:Control,at:Vector2,padding:float)->bool:
	# 目标贴近相机裁剪面时投影可能极大，绘制小箭头会丢失顶点精度。
	return at.is_finite() and Rect2(Vector2.ZERO,c.size).grow(padding).has_point(at)

func _pointer(c:Control,p:Vector2,dispatch:bool)->void:
	# 安全框按真实可见范围计算，旋转、超宽屏和手动移镜时方向仍跟随战场。
	var frame:Rect2=host.hud.battlefield.grow_individual(-111.,-133.,-38.,-202.)
	var at:Vector2=host.project(p,1.2)
	var color:=Color("ffe597") if dispatch else Color("ffc078")
	var ink:=Color("241612ee")
	var off:=not frame.has_point(at)
	if not off and not dispatch:return
	if off:
		var delta:Vector2=at-frame.get_center()
		if at.x< -4000.:delta=(p-host._follow).rotated(deg_to_rad(host.yaw))
		if delta.is_zero_approx():return
		var to:=delta.normalized()
		var side:=to.orthogonal()
		var ratio:=delta.abs()/frame.size
		at=frame.get_center()+delta*.5/maxf(ratio.x,ratio.y)
		var tip:=at+to*21.
		c.draw_colored_polygon(PackedVector2Array([tip,at+to*9.+side*10.,at+to*9.-side*10.]),ink)
		c.draw_colored_polygon(PackedVector2Array([tip-to*3.,at+to*10.+side*7.,at+to*10.-side*7.]),color)
	else:
		at=host.project(p,.14)
		at+=Vector2(0.,21.)
	Ink.diamond(c,at,13.,ink)
	Ink.diamond(c,at,11.,color)
	Ink.diamond(c,at,7.,Color("963f21"))
	if dispatch:
		var x:=Vector2(5.,0.)
		var y:=Vector2(0.,3.)
		c.draw_rect(Rect2(at-x-y,(x+y)*2.),color)
		c.draw_polyline(PackedVector2Array([at-x-y,at+Vector2.DOWN,at+x-y]),ink,1.25,true)
	else:Ink.diamond(c,at,3.,color)

# 单位位置取战役选中圈所用的同一只插值脚点。密集兵阵、巨将和火场中仍能看见落脚处。
func _footing(c:Control)->void:
	if run.phase!=Run.Phase.FIGHT or run.leader.hp<=0. or not is_instance_valid(run.leader.unit):return
	var u:SagaUnit=run.leader.unit
	var foot:Vector2=(host.eye.display_pixel(u,.078)-host.hud.position)/host.hud.scale
	if not _marker_visible(c,foot,15.):return
	var crowd:=.0
	for foe in run.enemies:
		if foe.hp<=0. or foe.get("waiting",false):continue
		var dist:float=foe.p.distance_squared_to(run.leader.p)
		if foe.boss:crowd+=4.*(1.-smoothstep(11.,46.,dist))
		elif dist<15.:crowd+=1.-smoothstep(4.,15.,dist)
		if crowd>3.99:break
	var weight:=smoothstep(1.15,3.86,crowd)
	if run.army.formation.left>0 or run.boss and not run.boss.warnings.is_empty():weight=maxf(weight,.7)
	var threatened:bool=run.threatens(run.leader)
	if threatened:weight=1.
	if weight<=.015:return
	var ink:=Color(.009,.103,.104,.94*weight)
	var jade:=Color(.365,1.,.865,.97*weight)
	var scale:=clampf(host.eye.meters_to_pixels(.54,host.eye.display_anchor(u))/host.hud.scale.x,10.,21.)
	for i in 4:
		var axis:=Vector2.from_angle((i+.5)*PI*.5)
		var tip:=foot+axis*scale*Vector2(1.,.78)
		var edge:=tip+axis*4.4
		var tangent:=axis.orthogonal()*4.2
		var tick:=PackedVector2Array([edge-tangent,tip,edge+tangent])
		c.draw_polyline(tick,ink,4.6,true)
		c.draw_polyline(tick,jade,2.2,true)
	if threatened:
		# 骑兵、旗帜或巨大首领挡住地面时，内收的两枚赤金尖仍贴在主将落脚点。
		for side:float in [-1.,1.]:
			var outer:=foot+Vector2((scale+6.)*side,.0)
			var point:=foot+Vector2((scale-3.)*side,.0)
			var a:=outer+Vector2.UP*4.4
			var z:=outer+Vector2.DOWN*4.4
			c.draw_polyline(PackedVector2Array([a,point,z]),Color("401006"),5.,true)
			c.draw_colored_polygon(PackedVector2Array([a,point,z]),Color("ff4b19"))
			c.draw_polyline(PackedVector2Array([a,point,z]),Color("ffdb85"),1.74,true)
	c.draw_circle(foot,3.85,ink,true,-1.,true)
	c.draw_circle(foot,2.23,Color(.84,1.,.95,weight),true,-1.,true)

func paint(c:Control)->void:
	run.army.formation.paint(c,host)
	var target:Dictionary=run.army.priority()
	if run.army.approaching():_pointer(c,run.army.dispatch,true)
	elif target:_pointer(c,target.p,target.get("marked",false))
	if run.boss and not run.enemies[0].waiting:run.boss.paint(c,host)
	_footing(c)
