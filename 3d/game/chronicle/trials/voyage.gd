extends RefCounted
## 本作闯关外传，五位守将在关底出阵。
const ACTS := ["破门","猎骑","夺炮","焚营","斩帅"]
const WATCH := ["日暮","初更","夜半","四更","破晓"]
const TITLES := ["快活林外","酒肆截令","蒋门神","林间追骑","夺马关","史文恭",
	"炮垒突围","黑火药库","凌振","火牛阵","赤焰营","魏定国","帅营前哨","中军夺印","童贯"]
const OPEN := [
	"雨后怪菇破土，守将误食，个个身高丈余。先破快活林！",
	"两路军令，只能截下一道。趁令官还没报信，拿下他！",
	"蒋门神一脚踏塌酒肆。等他腾空，再从落点闪开。",
	"骑兵从两翼冲来。贴着红线外沿绕行，把追兵引进机关！",
	"截下骑营军令。史文恭已提着画戟等在关前。",
	"画戟所指就是龙车来路。横移避开，趁他收势还击。",
	"炮声有远有近。别在同一片地上停得太久。",
	"炮垒藏着两路引信，先斩令官，断他一臂。",
	"凌振扛起两门大炮。红圈锁定后再离开弹着点。",
	"旗后藏着火铳手。让过第一轮火线，再切入后排。",
	"截下火令。魏定国正在营中试刀。",
	"魏定国刀过留焰。避开刀锋，也别走回火里。",
	"五军齐集，帅旗下的菇冠比人还高。",
	"最后两道军令，决定童贯的阵势。杀进中军！",
	"童贯吞下最后一株巨菇。听鼓避阵，趁他收招时斩将！"
]
const LIMITS:={2:[24,20],5:[22,16],8:[19,17],11:[17,17],14:[16,15]}
const BRANCHES := {
	2:[["断酒","破盾斩倒酒保，限时 24 秒","蒋门神收招多露一秒破绽"],["夺杖","截杀弓手，限时 20 秒","蒋门神出阵时少一成半气血"]],
	5:[["斩马","突入马队斩旗手，限时 22 秒","史文恭无法回马连冲"],["折戟","追斩轻骑，限时 16 秒","龙车变窄，冲锋后多喘息一秒"]],
	8:[["熄引","破盾斩倒火药使，限时 19 秒","凌振的炮弹不再追踪落点"],["夺炮","斩杀火铳手，限时 17 秒","拆掉两侧炮，保留正中一炮"]],
	11:[["断油","破盾斩倒运油官，限时 17 秒","刀下余火只烧一秒"],["夺炬","骑兵护送传令官，限时 17 秒","十字火线只剩一道"]],
	14:[["破鼓","破盾斩倒擂鼓官，限时 16 秒","合围时内圈安全区扩大一半"],["夺印","突袭中军快马，限时 15 秒","童贯狂暴后无法追加追命炮"]]
}
const AFTER_BOSS:=[
	"酒缸碎了一地。北边马蹄声急，史文恭出营了。",
	"画戟折断，关门大开。山谷里却滚起了炮声。",
	"凌振的炮口哑了，魏定国已经点燃火把。",
	"烈火渐熄。最后一株巨菇就藏在童贯帐中。",
	"帅旗落地，五将尽破。快活林又听得见鸟叫了。"]

static func logbook(run)->String:
	return "第 %d 关 · %s　　首领 %d / 5　　击破 %d"%[run.floor_no,TITLES[run.floor_no-1],run.bosses,run.kills]

static func ending(_run)->String:
	return AFTER_BOSS[4]

const TIPS:={
	"leap":"等落点停止追踪再侧移，留意落地后的余震",
	"line":"横穿红线，到最近的空当反击",
	"rush":"侧移避开龙车，别沿着冲刺方向跑",
	"return":"回马戟原路折返，等他冲过再追",
	"sweep":"贴身绕到背后，避开扇面",
	"mark":"红圈锁定后再走，别把落点留给同伴",
	"cross":"走到两条火线之间，留意地面余火",
	"ring":"进到内圈，别急着追击",
	"barrage":"沿炮阵窄边撤出，别冲进下一处落点",
	"burst":"第二鼓先撤出内圈，给第三鼓留出横移的位置",
	"wings":"第三鼓朝首领侧身斜切，钻进两扇红区之间"}

static func defeat(run)->String:
	var hit:String=run.last_hit
	if hit=="lure":return "败于引火烧身。受伤后 1.2 秒内走出红色内圈，外圈仍能炸敌。"
	if hit=="giant_fire" or hit=="trap_fire":return "倒在余火里。绕开还在燃烧的地面，等火熄了再回头。"
	if hit=="trap":return "倒在机关上。沿红线外侧绕行，把追兵引进机关。"
	if hit=="trial_formation":
		if run.fell_to_salvo:return "败于旗阵。第三击落地前用「追击」斩旗，震晕守军并重置闪避。"
		return "败于先锋阵法。先离开红区，再点追击，斩先锋破阵。"
	if hit.begins_with("giant_"):
		var key:=hit.trim_prefix("giant_")
		if TIPS.has(key):return "败于%s。%s。"%[run.Boss.NAMES[key],TIPS[key]]
	if hit=="blade":
		if run.salve:return "被近身击倒。还有伤药，下次趁包围未合，先「饮药」再撤。"
		return "被近身击倒。沿阵边侧移，等追兵排成一线再回击。"
	if hit=="arrows":return "被远射击倒。绕过前排，点名射手，别站在原地对射。"
	if hit=="chief":return "倒在巨将的普攻下。打完一轮就拉开，等他出招落空再近身。"
	if run.boss and not run.enemies.is_empty() and not run.enemies[0].waiting:return run.boss.hint
	if run.salve:return "还有伤药。气血见底前按「饮药」，沿外圈拉开追兵。"
	if run.heroes.size()>1:return "先破远程，换将避开包围。"
	return "先破远程，沿阵边绕行，把追兵引入机关。"

static func feats(run)->String:
	var parts:=PackedStringArray()
	if run.outcomes:parts.append("截令 %d / %d"%[run.outcomes.values().filter(func(value):return value>=0).size(),run.outcomes.size()])
	if run.flags:parts.append("斩旗 %d / %d"%[run.routed,run.flags])
	if run.diverted:parts.append("借阵与机关伤敌 %d 人次"%(run.outplayed+run.diverted))
	else:parts.append("借机关伤敌 %d 人次"%run.outplayed)
	if run.drums:parts.append("三鼓全避 %d / %d"%[run.dodged,run.drums])
	return "　·　".join(parts)
