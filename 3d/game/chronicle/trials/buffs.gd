extends "res://chronicle/interface/status_panel84.gd"
## 两排共用正常战场的状态图、计时环、层数、翻页、鼠标与触屏检查。
## 左侧只放此刻在生效的状态，右侧存放本局带来的符印，常驻效果不伪造秒数。
const Ledger=preload("res://chronicle/trials/arts.gd")
const Stamps=preload("res://chronicle/trials/seals.gd")
const Ink=preload("res://ui/ink.gd")
const Tally=preload("res://chronicle/interface/tally90.gd")
const RuneMark=preload("res://chronicle/trials/rune_mark.gd")
const URGENT:=["stun","hex","taunt","root","silence","disarm","trial_spores"]
var collection:=false
var _archive:Array[Dictionary]=[]
var _archive_owner:=0
var _gift_icon:AtlasTexture

func _visible_actor(actor:SagaUnit)->SagaUnit:
	return actor if _hud.dialog.is_empty() and not _hud.host.stopped else null

func _place(_actor:SagaUnit)->void:
	var deck:Rect2=_hud._deck
	var tools:Rect2=_hud._tools
	var left:=deck.position.x+8.
	var right:=tools.end.x-7.
	_side=56. if _hud.touch_ui else 48.
	var height:=_side+2.*PAD+22.
	if collection:
		_side=51. if _hud.touch_ui else 42.
		height=_side+2.*PAD
		left=tools.position.x+64.
	else:right=tools.position.x-13.
	_arrange(right if collection else left,left,right,deck.position.y-9.,_hud.battlefield.position.y,height)

func _texture(row:Dictionary)->Texture2D:
	if row.id=="trial_innate":
		if not _gift_icon:
			_gift_icon=preload("res://chronicle/trials/gear_icons.gd").medallion("gift")
		return _gift_icon
	if row.get("insignia",false):
		var icon:=Art.lookup("skills",row.skill)
		if icon:return icon
	return super._texture(row)

func _time_label(row:Dictionary)->String:
	if collection:return ""
	if row.get("ready",false):return "待发"
	if row.seconds<=0.:return ""
	var tenths:=maxi(1,ceili(row.seconds*10.-.0001))
	if tenths<=30:return "%.1f"%(tenths*.1)
	return str(ceili(tenths*.1))

func _keep_places(fresh:Array[Dictionary])->Array[Dictionary]:
	var stable:=super._keep_places(fresh)
	if collection or not _tip_id.is_empty():return stable
	# 锁定中的说明不挪位置。松开后下一次采样才把新控制放到最左边。
	var position:=0
	for key in URGENT:
		for i in range(position,stable.size()):
			if stable[i].id!=key:continue
			if i!=position:
				var row:Dictionary=stable.pop_at(i)
				stable.insert(position,row)
			position+=1
			break
	if position>0 and _first>0 and fresh.any(func(row):return row.id in URGENT and not _rows.any(func(old):return old.id==row.id)):
		_first=0
	return stable

func _padlock(cell:Rect2)->void:
	var at:=cell.position+Vector2(8.,9.)
	draw_circle(at,9.2,Color("431814"),true,-1.,true)
	draw_circle(at,8.2,Color("b03721"),true,-1.,true)
	var white:=Color("ffe8a6")
	draw_arc(at+Vector2.UP,3.36,PI,TAU,15,white,1.72,true)
	draw_rect(Rect2(at+Vector2(-4.7,-.7),Vector2(9.4,5.66)),white)
	draw_line(at+Vector2.DOWN*.63,at+Vector2.DOWN*3.72,Color("66201a"),1.57,true)

func _draw()->void:
	if collection:
		var bounds:=Rect2(-55,-2,size.x+58.,size.y+4.)
		Tally.plate(self,bounds,true)
		var hot:bool=_hud._ledger.is_hovered()
		Ink.type_in(self,"符文",Rect2(-53,0,53,size.y),17,Color("fff4d2") if hot else Color("edcca0"))
		if hot:draw_line(Vector2(-45.,size.y-7.),Vector2(-8.,size.y-7.),Color("d2b277"),1.)
	super._draw()
	for i in _count:
		var row:=_rows[_first+i]
		var slot:=_cell(i)
		if collection:
			if row.id!="trial_innate":RuneMark.draw(self,RuneMark.style(row.title),slot.get_center()+Vector2.ONE*(_side*.261),_side*.19)
			continue
		if not row.positive and CONTROL.has(row.id):_padlock(slot)
		var seconds:=_time_label(row)
		if seconds.is_empty():continue
		var box:=Rect2(slot.position.x+2.,slot.end.y-1.,_side-4.,22.)
		var ink:=VARIABLE if row.id=="wu_wine" else (JADE if row.positive else VERMILION)
		if row.get("ready",false):ink=Color("f8cc73")
		UITheme.surface(self,box,Color("061b1df2"),6,1,ink.darkened(.45))
		Ink.type_in(self,seconds,box,17,ink.lightened(.28))

func _item(id:String,source:Array,left:=-1,duration:=0,amount:=0)->Dictionary:
	return {"id":"trial_"+id,"skill":source[0],"title":source[1],"detail":source[2],"positive":true,
		"seconds":left/30. if left>0 else -1.,"span":duration/30.,"stacks":amount,"kind":"passive","insignia":true}

func _collection(hero:Dictionary,art)->Array[Dictionary]:
	# 新房间会新建作战单位。战斗中已有符印不会变化，同一主将可复用清单。
	var current:int=hero.unit.get_instance_id()
	if _archive_owner==current:return _archive
	_archive_owner=current
	_archive=[]
	for id in art._runes[hero.key]:
		_archive.append(_item("glyph"+str(id),Ledger.card(hero.key,id)))
	var gift:Array=art.talents.GIFTS[hero.key]
	var title:="%s   ·   天赋 %d 阶"%[gift[0],art.talents.ranks[hero.key]]
	_archive.append(_item("innate",[gift[3],title,art.talents.describe(hero.key)]))
	for record in art.masteries.list_for(hero.key):
		_archive.append(_item(record.slot,record.row))
	for id in art.seals.chosen:_archive.append(_item("seal"+str(id),art.seals.page(id)))
	for id in art._team:_archive.append(_item("boon"+str(id),Ledger.BOONS[id]))
	return _archive

# 只有实际扣血才会累积。计时和层数直接取战斗状态，不另跑界面时钟。
func _reactions(rows:Array[Dictionary],run,hero:Dictionary)->void:
	var g=run.glyphs
	var s:Dictionary=hero.state
	var clock:int=g.time
	if hero.key=="lu_zhishen" and 3 in run.arts._runes[hero.key]:
		var count:=mini(g.QUAKE_HITS,int(s.get("taken",0)))
		var wait:=int(s.get("quake",0))-clock
		if count>0 or wait>0:
			var title:="醉打山门"
			var tip:="已受伤 %d/%d 次。护盾全挡时不计。"%[count,g.QUAKE_HITS]
			if wait>0:
				title+=" · 调息"
				tip+="调息时也能累积。攒满后，等调息结束再受伤就能反震。"
			elif count>=g.QUAKE_HITS:
				title+=" · 待发"
				tip+="下次受伤会震晕近敌。"
			else:tip+="再受伤 %d 次会震晕近敌。"%(g.QUAKE_HITS-count)
			var quake:=_item("quake",[Ledger.card(hero.key,3)[0],title,tip],wait,g.QUAKE_COOLDOWN,count)
			quake.ready=wait<=0 and count>=g.QUAKE_HITS
			rows.append(quake)
	var reload_steps:=int(s.get("lure",0))-clock
	if Stamps.LURE in run.arts.seals.chosen and reload_steps>0:
		var shot:int=reload_steps-g.LURE_COOLDOWN+g.LURE_STEPS
		var skill:String=run.arts.seals.page(Stamps.LURE)[0]
		if shot>0:
			var row:=_item("lure",[skill,"引火烧身 · 落炮","离开红心，留下追兵。红心会炸掉自己 4% 气血，外圈只伤敌。"],shot,g.LURE_STEPS)
			row.positive=false
			row.kind="damage"
			rows.append(row)
		else:
			rows.append(_item("lure",[skill,"引火烧身 · 调息","炮弹已落地。调息结束后，下次受伤会再次引炮。"],reload_steps,g.LURE_COOLDOWN-g.LURE_STEPS))

func _read_rows(actor:SagaUnit)->Array[Dictionary]:
	var run=_hud.host.run.run
	var hero:Dictionary=run.leader
	var art=run.arts
	# 关闭战场面板会清空当前显示行。只借出行记录，避免同时清掉同一主将的常驻符印缓存。
	if collection:return _collection(hero,art).duplicate()
	var rows:=super._read_rows(actor)
	var clock:int=run.glyphs.time
	var s:Dictionary=hero.state
	var glyphs:Array=Ledger.GLYPHS[hero.key][1] if Ledger.GLYPHS.has(hero.key) else []
	if hero.key=="hua_rong" and actor.hua_lock_active():
		rows.append(_item("pin_left",["hua_pin","五连珠","锁定目标尚存，连续射击不受射程限制。"],-1,0,actor._hua_lock_shots))
	if hero.key=="qin_ming" and s.has("jump_total") and clock<s.jump_until:
		rows.append(_item("qin_chain",["qin_ming_q","霹雳连枝","本招实际跳雷人数。引雷锤不计入。"],s.jump_until-clock,57,s.jump_total))
	# 常规状态栏已经选出当前生效的最强减伤。只补上变招名和图标，不重复列较弱的旗阵。
	for row in rows:
		if row.id!="reduction":continue
		for tag in [run.glyphs.LOTUS_GUARD,run.glyphs.BOND_GUARD]:
			var effect:Dictionary=actor._damage_reduction_sources.get(tag,{})
			if not effect or not is_equal_approx(effect.amount,actor._damage_reduction) or not is_equal_approx(effect.t,row.seconds):continue
			var source:Array=Ledger.GLYPHS.lu_zhishen[1][2] if tag==run.glyphs.LOTUS_GUARD else Ledger.BOONS[Ledger.Boon.BOND]
			row.skill=source[0]
			row.title=source[1]
			row.insignia=true
			break
	if s.get("spores",0)>clock:
		var warning:="回复降低 65%%。再中重招追加 %d%% 气血上限的伤害。中毒后出招，命中收招中的守将可解毒。旧招余伤无效，饮药也可解毒。"%roundi(run.spore_penalty()*100.)
		if run.challenge>0:warning="回复降低 65%%。再中重招追加最多 %d%% 气血，合计至多 %d%%。趁守将收招用新招式命中，或饮药解毒。"%[roundi(run.spore_penalty()*100.),roundi(run.Peril.giant_limit(run.challenge)*100.)]
		var toxin:=_item("spores",["","菇毒",warning],s.spores-clock,210)
		toxin.positive=false
		toxin.insignia=false
		toxin.kind="damage"
		rows.append(toxin)
	_reactions(rows,run,hero)
	for mark:Array in s.get("star_icons",{}).values():
		var left:int=mark[1]-clock if mark[1]>=0 else -1
		if mark[1]>=0 and left<=0:continue
		var source:Array
		if mark[0]>=0:source=Ledger.card(hero.key,mark[0])
		else:
			var innate:Array=art.talents.GIFTS[hero.key]
			source=[innate[3],innate[0]+" · 调息",art.talents.describe(hero.key)]
		rows.append(_item("star"+str(mark[0]),source,left,mark[2],mark[3]))
	var stacks:int=s.get("wine_stacks",s.get("far_hits",0))
	var gift_duration:=180 if hero.key=="lu_zhishen" else 120
	var gift_left:=int(s.get("meditation",s.get("blade_return",0)))-clock
	if stacks>0 or gift_left>0:
		var gift:Array=art.talents.GIFTS[hero.key]
		var progress:String=gift[0]
		if stacks>0:progress+="   %d / %d"%[stacks,5 if hero.key=="wu_song" else 6]
		elif hero.key=="lu_zhishen":progress+="   ·   调息"
		else:progress+="   ·   普攻待发"
		rows.append(_item("gift_progress",[gift[3],progress,art.talents.describe(hero.key)],gift_left,gift_duration,stacks))
	if run.challenge>0 and run.army.borrowed in [1,2]:
		var amount:=roundi(100.*run.care.amount(run.care.RATION))
		var reward:="躲开机关或敌阵，让三名追兵中招，全队回复 %d%% 气血，每波限一次。"%amount
		if not run.army.sealed_medicine:
			reward+="借阵得粮 %d/%d 波，集齐得一瓶药。"%[run.army.catches,run.army.CLAIM[run.challenge]] if run.army.catches<run.army.CLAIM[run.challenge] else "本关借阵已达标。"
		rows.append(_item("spoils",["song_lead","借阵夺粮",reward],-1,0,run.army.borrowed))
	if hero.immune>0:
		rows.append(_item("dodge",["hua_blink","闪避","短时间内避开伤害。"],hero.immune,13))
	if s.get("arrow_until",0)>clock:
		rows.append(_item("arrow",Ledger.BOONS[Ledger.Boon.ARROW],s.arrow_until-clock,120))
	if s.get("thread_until",0)>clock:
		rows.append(_item("thread",Ledger.BOONS[Ledger.Boon.THREAD],s.thread_until-clock,Ledger.THREAD_STEPS))
	if s.get("thunder_until",0)>clock:
		rows.append(_item("thunder",Ledger.BOONS[Ledger.Boon.THUNDER],s.thunder_until-clock,Ledger.THUNDER_STEPS))
	if Ledger.Boon.RESERVE in art._team and clock>=s.get("reserve_at",Ledger.RESERVE_STEPS):
		rows.append(_item("reserve",Ledger.BOONS[Ledger.Boon.RESERVE]))
	if s.get("beat_until",0)>clock:
		rows.append(_item("beat",Ledger.BOONS[Ledger.Boon.RHYTHM],s.beat_until-clock,60))
	if s.get("toast_until",0)>clock:
		rows.append(_item("toast",Ledger.BOONS[Ledger.Boon.TOAST],s.toast_until-clock,60))
	if s.get("six",0)>0:rows.append(_item("six",Ledger.BOONS[Ledger.Boon.FULMINATE],-1,0,s.six))
	if s.get("mileage",.0)>=192.:rows.append(_item("chase",Ledger.BOONS[Ledger.Boon.CHASE]))
	if s.get("collect",0)>clock:
		rows.append(_item("jar",art.seals.page(Stamps.WINE),s.collect-clock,60))
	if s.get("after",0)>clock:
		var main:Dictionary=hero.info.skills[hero.info.first]
		rows.append(_item("chain",[main.id,"势如破竹","击杀使"+main.name+"提前一秒就绪。"],s.after-clock,90))
	if s.get("crit_gate",0)>clock:
		rows.append(_item("crit_gate",[hero.info.skills[3].id,"绝艺 · 调息","下次可由普攻暴击触发。"],s.crit_gate-clock,360))
	if s.get("wind",0)>clock:rows.append(_item("parry",glyphs[2],s.wind-clock,120))
	if s.get("snow",0)>clock:rows.append(_item("snow",glyphs[3],s.snow-clock,90))
	if s.get("ambush",0)>clock:
		if s.get("fog",0)>clock:
			rows.append(_item("fog",["wu_yong_w","借刀杀人 · 调息","结束后，智珠的伏击时限内再次受击可引爆困雾。"],s.fog-clock,120))
		else:rows.append(_item("ambush",glyphs[3],s.ambush-clock,180))
	if s.get("renew",0)>clock:
		var other:Dictionary=hero.info.skills[hero.info.second]
		rows.append(_item("renew",[other.id,"归元 · 调息","调息结束后，施放"+other.name+"可再次回血并解除减速。"],s.renew-clock,180))
	if run.glyphs.bond_ready>clock and run.glyphs.bond_ready-clock<=60:
		rows.append(_item("bond",["song_banner","同袍 · 调息","倒计时结束后，全队下一次施法可以再次触发同袍。"],run.glyphs.bond_ready-clock,60))
	if s.get("spill",0)>clock:rows.append(_item("spill",glyphs[2],s.spill-clock,180))
	if s.get("storm",0)>clock:rows.append(_item("storm",glyphs[1],s.storm-clock,90))
	if hero.key=="li_kui" and s.get("axes",0)>clock and s.has("cross_targets"):
		var aimed:int=s.cross_targets.size()
		var detail:="本次已向 %d 人掷斧。每半秒扫过一片新方向，移到下一队旁边能多打几人。"%aimed
		rows.append(_item("cross",["li_axes","夺命十字",detail],s.axes-clock,run.glyphs.CROSS_STEPS,aimed))
	if hero.key=="qin_ming" and s.get("charge",0)>0:rows.append(_item("charge",glyphs[3],-1,0,s.charge))
	for effect in Ledger.Library.timers(hero.key):
		var left:=int(s.get(effect[1],0))-clock
		if left<=0 or not effect[0] in art._runes[hero.key]:continue
		var count:=int(s.get(effect[3],0)) if effect.size()>3 else 0
		if effect.size()>3 and count<=0:continue
		rows.append(_item("scroll"+str(effect[0]),Ledger.card(hero.key,effect[0]),left,effect[2],count))
	if Ledger.Boon.BACKWATER in art._team and actor.hp<actor.max_hp*.4:
		rows.append(_item("backwater",Ledger.BOONS[Ledger.Boon.BACKWATER]))
	return rows
