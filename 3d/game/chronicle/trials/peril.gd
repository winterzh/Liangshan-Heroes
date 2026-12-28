extends RefCounted
## 闯关敌军面板与场地伤害分开换算。绝境还会缩短换招空档。
const ENEMY_SCALE:=[.80,1.,1.25]
const NORMAL:=.69
const HARD:=.85
const FACTOR:=NORMAL/.49
# 普通巨将的重招和菇毒合并封顶。地火、弩箭、地刺仍用原地形比例。
const GIANT_NORMAL:=.60
const ENEMY_LIFE:=1.5
const GIANT_LIFE:=4.

# 同人数、同兵种的普通档最终面板是基准。截令减血和护盾在缩放之后另算。
static func enemy_hp(base:float,tier:int,giant:=false)->float:
	var normal:=roundf(base*ENEMY_LIFE*(GIANT_LIFE if giant else 1.))
	return roundf(normal*ENEMY_SCALE[tier])

static func enemy_attack(normal:float,tier:int)->float:
	return normal*ENEMY_SCALE[tier]

static func giant_limit(tier:int)->float:
	return GIANT_NORMAL if tier==1 else limit(tier)

static func limit(tier:int)->float:
	return HARD if tier==2 else NORMAL

static func field(tier:int,base:float)->float:
	if tier==0:return base
	return minf(limit(tier),base*FACTOR)
