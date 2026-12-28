extends RefCounted
## 夺印继承击败的首领招式。每阵只能取一式，队内共享选择，触发进度各自计算。
const PAGES := [
	["蒋门神","闪避变招",[
		["lu_zhishen_q","落步千钧","闪避落地震地，击晕近处小兵一秒。闪避冷却延长半秒。"],
		["lin_sweep","金刚反掌","闪避无敌时挡下攻击，向四周还击一掌，立即重置 Q 招。每次闪避限一次。"],
		["wu_wine","醉里藏身","闪避后原地留一坛酒，两秒后破坛。回来接酒可给圈内好汉回复 12% 气血。"]
	]],
	["史文恭","连招心法",[
		["lin_chrono","回马连环","两秒内交替使出 Q 和 W，先用的招式缩短两秒冷却。"],
		["hua_pin","三箭破阵","连续三次普攻同一目标，送出一道穿阵戟。打断连击可重新积攒。"],
		["li_charge","破釜沉舟","W 冷却或充能缩至 0.7 秒，每次施放消耗 12% 气血上限，气血不足时封招。"]
	]],
	["凌振","轰天炮法",[
		["ling_zhen_q","追命花炮","普攻集火。每四次普攻在敌脚下埋炮，半秒后爆炸。把敌人留在炮圈里。"],
		["qin_ming_w","步步惊雷","游走追击。每移动满 6 米，下一次普攻在目标周围爆破。闪避与突进也计入。"],
		["song_fire","引火烧身","走位炸群。受伤后 1.2 秒落炮，每两秒一次。外圈也能炸敌，自己留在红圈会损失 4% 气血。"]
	]],
	["魏定国","御火之术",[
		["wu_blades","浴火重生","每人每关一次。濒死时以火焰击退身边小兵，恢复两成气血，禁用本关剩余伤药。"],
		["gong_blackrain","火上浇油","每次施放 W，点燃周围三步内的敌人，持续三秒。再次施放刷新时间。"],
		["li_fury","焚身诀","气血越少伤害越高，最多翻倍。每次出招耗当前气血一成，最低保留一点。"]
	]]
]
# 顺序与上方逐页的三选一一致。
enum { STOMP, PARRY, WINE, COMBO, PIKE, BLOOD, SHELL, STRIDE, LURE, PHOENIX, BRAND, FURY }
var chosen:Array[int]=[]
var info:={}

func page(id:int,owner:="")->Array:
	var row:Array=PAGES[id/3][2][id%3].duplicate()
	if info.is_empty():return row
	var ref:Dictionary=info.get(owner,info.values().front())
	var pair:bool=owner=="" and info.size()>1
	var first:String="首个主动招式" if pair else ref.skills[ref.first].name
	var second:String="第二个主动招式" if pair else ref.skills[ref.second].name
	match id:
		PARRY:row[2]=row[2].replace(" Q 招",first)
		COMBO:row[2]=row[2].replace(" Q 和 W","前两门主动招式" if pair else first+"和"+second)
		BLOOD:row[2]=row[2].replace("W ","次招（柴进为重锤）" if pair else ref.skills[ref.blood].name)
		BRAND:row[2]=row[2].replace(" W",second)
	return row

func offer(host,floor_num:int,done:Callable)->void:
	var offset:=floor_num-3
	var leaf:Array=PAGES[offset/3]
	var options:=[]
	for id in range(offset,offset+3):
		var row:=page(id)
		options.append([row[1],row[2],_claim.bind(host,id,done),row[0],{"seal":id}])
	host.choice("夺印 · "+leaf[0],leaf[1]+"　／　取一式传给全队，本局持续生效。",options)

func _claim(host,id:int,done:Callable)->void:
	chosen.append(id)
	host.sound("coin")
	done.call()
