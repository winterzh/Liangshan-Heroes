extends RefCounted
## Local battle history. A run keeps its key when reloading any of its four slots.
## Count its best outcome and peak kill count once, while showing the most recent finish.
const Sortie=preload("res://chronicle/defense/sortie.gd")
const GRADES:=["","easy","normal","hard"]
const GOALS:=[
	["wins","百战建功","正式战局累计胜利 %d 局。",[10,50,100]],
	["kills","替天行道","正式战局累计歼敌 %d 人。",[1000,10000,100000]],
	["defense","水泊坚壁","固定波次据守累计胜利 %d 局。",[10,50]],
	["ai","运筹帷幄","正式 AI 对战累计胜利 %d 局。",[1,10]]
]

static func _map(input)->Dictionary:
	return input if input is Dictionary else {}

static func history(book:Dictionary)->Dictionary:
	var clean:={}
	for key in _map(book.get("history")):
		var row:=_map(book.history[key])
		if row.is_empty():continue
		clean[key]=row.duplicate(true)
		clean[key].last=_map(clean[key].get("last"))
	return clean

static func defense_history(book:Dictionary)->Dictionary:
	return history({"history":book.get("defense_history",{})})

static func _award(id:String,title:String,description:String,n:int,total:=1)->Dictionary:
	return {"id":id,"title":title,"description":description,"progress":clampi(n,0,total),
		"total":total,"unlocked":n>=total}

static func medals(book:Dictionary,levels:Array,records:Dictionary)->Array:
	var result:=[]
	var stats:=_map(book.get("stats"))
	var wins:=0
	var seals:=0
	for level in levels:
		var key:String=level.id
		var name:String=level.title
		var row:=_map(records.get(key))
		var won:=int(bool(row.get("cleared",false)))
		var seal:=int(won>0 and bool(row.get("story_complete",false)))
		wins+=won
		seals+=seal
		result.append(_award("clear_"+key,name,"通关「%s」。"%name,won))
		result.append(_award("seal_"+key,"演义印 · "+name,"在同一局中完成「%s」全部原著目标并获胜。"%name,seal))
	result.append(_award("eight","八幕功成","通关全部八幕战役。",wins,levels.size()))
	result.append(_award("book","忠义全书","集齐八幕演义印。",seals,levels.size()))
	for n in [30,60]:
		var key:="fixed_%d"%n
		result.append(_award(key,"固守梁山 · %d波"%n,"完成固定 %d 波据守。"%n,int(stats.get(key,0))))
	for goal in GOALS:
		for n in goal[3]:
			result.append(_award("%s_%d"%[goal[0],n],"%s · %d"%[goal[1],n],goal[2]%n,int(stats.get(goal[0],0)),n))
	return result

static func describe(stage,won:bool,report:Dictionary,camp)->Dictionary:
	var b=stage.battle
	var opts:Dictionary=stage.options
	var key:=str(opts.id)
	var source:String=b.level.get_script().resource_path
	var line:={"victory":won,"elapsed":maxi(1,roundi(b.time_played)),"kills":maxi(0,b.kills),
		"stamp":Time.get_datetime_string_from_system(false,true).left(16),
		"note":str(b.level.display_title())}
	var ranked:=""
	var waves:=0
	var index:int=camp.index_for_id(key)
	if index>=0 and b.level.id()==key and source==camp.LEVELS[index].script:
		ranked="story"
		line.difficulty=opts.get("campaign_difficulty","normal")
		if int(report.get("story_total",0))>0:
			line.note+="    演义目标 %d/%d"%[int(report.get("story_done",0)),int(report.story_total)]
	elif key=="skirmish":
		waves=int(opts.get("defense_rand_waves",0)) if bool(opts.get("defense_random",false)) else int(opts.get("defense_waves",0))
		var fixed:=not bool(opts.get("defense_random",false))
		line.note+="    %s %d 波"%["固定" if fixed else "随机",waves]
		if source==camp.SKIRMISH_SCRIPT and fixed and waves in [20,30,60]:ranked="defense"
	elif key=="skirmish_ai":
		line.difficulty=opts.get("ai_difficulty","normal")
		var practice:bool=bool(opts.get("rts_training_intel",false)) or (b.level.has_method("is_training_match") and b.level.is_training_match())
		if source==camp.SKIRMISH_AI_SCRIPT and not practice:ranked="ai"
		line.note+="    "+("斩首" if opts.get("victory_mode")=="regicide" else "征服")
		if practice:line.note+=" · 训练情报"
	elif key=="custom_defense" and Sortie.trial(opts.get("custom_config",{})):
		key="twin_shoals_trial"
	if Sortie.active(opts):
		line.bracket=Sortie.bracket(opts)
		if report.get("defense") is Dictionary:line.report=report.defense.duplicate(true)
		line.title=Sortie.caption(opts)
		line.won=won
		line.wave=int(b.level.presence_wave())
		line.waves=int(b.level.presence_wave_total())
		line.hall=preload("res://chronicle/defense/chronology.gd").health(b.level.hall)
		line.scale=b.enemy_count_mult()
		line.auto=bool(b.ai_friendly)
		line.note+="    守至 %d/%d 波"%[line.wave,line.waves]
	if ranked.is_empty():line.note+="    仅计战绩"
	return {"mode":key,"ranked":ranked,"waves":waves,"line":line}

static func post(book:Dictionary,event:Dictionary)->void:
	var session:String=event.session
	record(book,event.info,session)
	if session=="" or not book.get("seen",{}).has(session):return
	var closed:Dictionary=book.seen[session]
	closed.finished=event.finished
	if event.info.line.has("bracket"):
		closed.settlements=int(closed.get("settlements",0))+1

static func record(book:Dictionary,match_info:Dictionary,session:String)->void:
	var key:String=match_info.mode
	var line:Dictionary=match_info.line
	var victory:bool=line.victory
	var ranked:String=match_info.ranked
	var plays:=_map(book.get("history"))
	var row:=_map(plays.get(key))
	var seen:=_map(book.get("seen"))
	var previous:=_map(seen.get(session)) if session!="" else {}
	var won_before:=bool(previous.get("won",false))
	var first_win:=victory and not won_before
	var additional:=maxi(0,int(line.kills)-int(previous.get("kills",0)))
	var receipt:=previous.duplicate()
	receipt.won=victory or won_before
	receipt.kills=maxi(int(line.kills),int(previous.get("kills",0)))
	_tally(row,line,previous.is_empty(),first_win,additional)
	plays[key]=row
	book.history=plays
	if line.has("bracket"):
		var defense:=_map(book.get("defense_history"))
		var tier:=_map(defense.get(line.bracket))
		# An older profile can have only the most recent row.
		var recent:Array=tier.get("recent",[]) if tier.get("recent") is Array else []
		if recent.is_empty() and not _map(tier.get("last")).is_empty():recent.append(tier.last)
		var list:Array=[]
		var copy:=line.duplicate(true)
		if session!="":copy.run=session
		list.append(copy)
		for event in recent:
			if not event is Dictionary or event.is_empty():continue
			if session!="" and event.get("run","")==session:continue
			list.append(event)
			if list.size()>=5:break
		tier.recent=list
		# 0.5 只有全局战绩。由旧手动档首次转入分档时记一次完整战果，
		# 全局和奖章仍只记增量。预览版已有分档，以结算标记或最近记录识别。
		var counted:bool=previous.get("bracket","")==line.bracket
		if not previous.is_empty() and not previous.has("bracket") and int(tier.get("attempts",0))>0:
			counted=previous.has("finished") or _map(tier.get("last")).get("run","")==session
			for event in recent:
				if event is Dictionary and event.get("run","")==session:counted=true
		var tier_won:=counted and bool(previous.get("tier_won",won_before))
		var tier_peak:=int(previous.get("tier_kills",previous.get("kills",0))) if counted else 0
		_tally(tier,copy,not counted,victory and not tier_won,maxi(0,int(line.kills)-tier_peak))
		receipt.bracket=line.bracket
		receipt.tier_won=tier_won or victory
		receipt.tier_kills=maxi(tier_peak,int(line.kills))
		tier.best_wave=maxi(int(tier.get("best_wave",0)),int(line.wave))
		if victory:tier.best_hall=maxi(int(tier.get("best_hall",0)),int(line.hall))
		defense[line.bracket]=tier
		book.defense_history=defense
	if session!="":
		seen[session]=receipt
		book.seen=seen
	if ranked=="":return
	var stats:=_map(book.get("stats"))
	stats.kills=int(stats.get("kills",0))+additional
	if first_win:
		stats.wins=int(stats.get("wins",0))+1
		if ranked in ["defense","ai"]:stats[ranked]=int(stats.get(ranked,0))+1
		if ranked=="defense":stats["fixed_%d"%int(match_info.waves)]=1
	book.stats=stats

static func _tally(row:Dictionary,line:Dictionary,fresh:bool,first_win:bool,additional:int)->void:
	row.attempts=int(row.get("attempts",0))+int(fresh)
	row.kills=int(row.get("kills",0))+additional
	row.clears=int(row.get("clears",0))+int(first_win)
	row.last=line.duplicate()
	if line.victory:
		var grade:=str(line.get("difficulty",""))
		if GRADES.find(grade)>GRADES.find(row.get("best_difficulty","")):row.best_difficulty=grade
		row.best_time=mini(int(row.get("best_time",line.elapsed)),int(line.elapsed))
