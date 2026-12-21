extends RefCounted
## 编辑、场景校验和 3D 摆放共用的一份纯数据目录。不在这里加载任何网格。
## 存盘仍使用 [编号, [列, 行], 尺寸]。可选第 4 项为绕 +Y 的角度，省略表示自动。
## 仅题字牌可有第 5 项。题字存在时第 4 项必填，-1 表示自动，0 表示明确指定原向。
## 门前通常朝 +Z（图上向下），90° 朝右。桥梁和城墙的长边沿局部 X。
const STANDARD:=64.
const METRES_PER_CELL:=2.
const AUTO:=-1.
const MAX_ANGLE:=359.
const _CAPTIONS:={"placard":6,"notice_post":4}
const _DECK:=["bridge","arch","deck_arch","timber_bridge","jetty","quay","boardwalk"]
const _NORTH:=["daming_gate","daming_city_wall","daming_leaf"]
const _NATURE:=["林木","草木","湿地","山石"]
const _ROLES:={"garrison":"barracks","siege":"siege_workshop","shipyard":"shipyard",
	"arrow":"arrow_tower","thunder":"thunder_tower"}
## 落点保留在模型原点。树冠、踏步、门基和营房附属物会令外轮廓中心偏离落点。
## 单位为本地米，按图纸旋转，单独陈列的门扇已经在渲染层从铰位移到中心。
const _CENTRES:={
	"banner":Vector2(.8,.14),"pine":Vector2(-.26,-.45),"pine_ink":Vector2(-.26,-.45),
	"town_house":Vector2(0.,.14),"house":Vector2(0.,.14),"court_home":Vector2(0.,.14),
	"scaffold":Vector2(0.,.54),"treasure_cart":Vector2(0.,-.31),"stage":Vector2(0.,.51),
	"garrison":Vector2(0.,.28),"siege":Vector2(0.,.39),"shipyard":Vector2(0.,1.67),
	"thunder":Vector2(0.,.2),"gate_seat":Vector2(0.,.35),"moorage":Vector2(.36,.04),
	"lotus_lamp":Vector2(-.29,0.),"pear_lamp":Vector2(-.29,0.),
	"supplies":Vector2(.07,.3),"worksite":Vector2(.02,.2),
	"court_maple":Vector2(-1.64,-.22),"field_elm":Vector2(.04,-.19),
	"pine_tree":Vector2(-.15,.01),"old_pine":Vector2(-.21,-.5),
	"maple":Vector2(-.03,-.18),"maple_ink":Vector2(.03,-.13),"crag":Vector2(-.15,.04),
}
## 单行依次为编号、中文名、主网格、未乘倍率的宽/深（米）、检索词、可选倍率、可选短称。
## GLB 取本地 X/Z 包围盒，含屋檐、树冠和船舵。程序件与组合件取装配后外轮廓的近似跨度。
## 这里仅提示可见范围。铺路、通行、水域、阻挡与资源仍由场景地形和战斗单位决定。
const _ROWS:={
	"常用":[
		["tower","箭楼","Tower",4.26,4.09,"哨塔 瞭望 烽火台",.915],
		["banner","军旗","Standard",2.19,.69,"旌旗 旗杆 飘旗",.911],
		["tent","营帐","Pavilion",4.65,3.67,"军帐 帐篷",.876],
		["boat","木船","Ferry",2.36,4.51,"渡船 乌篷船 水泊",.931],
		["bridge","拱桥","Arch",7.35,2.43,"石桥 过河 随栈桥地形调平"],
		["rocks","山石","Crag",3.8,3.8,"石堆 群石 碎石",.881],
		["pine","青松","PineInk",6.63,4.51,"松树 墨松",.937],
		["town_house","民居","House",7.11,5.49,"农家 房屋 村庄 住宅",.739],
		["scaffold","刑台","Dais",6.15,4.65,"法场 木台",.773],
		["treasure_cart","宝车","PackedCart",1.26,2.02,"生辰纲 货车 辎重",1.213],
		["gold_mine","矿石","Lode",3.79,3.62,"金矿 矿脉",.96],
		["palisade","木栅","Barrier",3.72,1.52,"拒马 栅栏"],
	],
	"民居":[
		["house","村舍","House",7.11,5.49,"民居 村屋 房屋 农家"],
		["tavern","村头酒馆","Tavern",7.23,5.55,"酒店 客栈 酒家"],
		["court_home","城中宅院","CourtHome",6.1,5.7,"大名府 民居 宅第 城市住宅"],
		["store_wing","商宅厢房","StoreWing",5.89,1.83,"大名府 侧屋 店铺 住宅"],
		["doorway","瓦檐小门","Doorway",3.01,1.35,"村门 衣架 门廊"],
	],
	"市肆":[
		["cuiyun","翠云楼","Cuiyun",7.19,6.55,"大名府 酒楼 高楼 元宵"],
		["tea_house","茶楼","TeaHouse",6.34,5.8,"茶肆 茶馆 城市 茶坊"],
		["silk_house","绸缎庄","SilkHouse",6.42,5.74,"绸庄 布庄 城市 商铺"],
		["shop","沿街货摊","Shop",2.89,2.07,"集市 黄棚 摊贩"],
		["fine_shop","青棚商铺","FineShop",2.89,2.07,"市场 货摊 商亭"],
		["festival","元宵灯棚","Festival",2.89,2.07,"灯市 节庆 花灯 摊位"],
		["silk_booth","绸布摊","SilkBooth",3.07,2.41,"绸缎 彩棚 布摊"],
		["river_booth","河街摊","RiverBooth",3.06,2.41,"沿河 市集 市肆"],
		["booth","木棚摊位","Booth",2.26,1.52,"集市 货棚"],
		["barter","百货铺","Barter",2.89,2.38,"市集 货物 布匹"],
		["stall_keeper","招呼摊主","StallKeeper",1.02,.85,"市民 街坊 店家 货郎 小贩"],
		["town_pair","议价客商","TownPair",2.12,.85,"市民 街坊 交谈 还价 双人"],
		["spectators","看戏街坊","Spectators",3.,.85,"市民 百姓 观众 戏台 三人"],
	],
	"军备":[
		["barracks","营房","Barracks",8.68,6.65,"兵营 军营 营舍"],
		["garrison","驻军兵营","Barracks",8.68,7.2,"驻守 军营 操练",.729],
		["siege","攻城器械营","Barracks",8.68,7.44,"军营 工坊 器械坊",.729,"器械营"],
		["shipyard","造船营","Barracks",8.68,10.02,"船坞 船厂 水军 军营",.729],
		["arrow","箭塔","Tower",4.26,4.09,"驻守 弓箭 望楼",.936],
		["thunder","雷塔","Tower",4.26,4.49,"霹雳 雷火 驻守",1.048],
		["barrier","拒马","Barrier",3.72,1.52,"木栅 障碍 拦马桩"],
		["checkpoint","路卡","Checkpoint",2.4,.69,"关卡 箭挡 栅栏"],
		["guard_drum","战鼓","GuardDrum",1.56,.94,"守军 鼓架 军鼓"],
		["storm_bell","警钟","StormBell",2.61,.93,"钟架 号令 铜钟"],
		["watch_fire","烽火盆","WatchFire",.71,.71,"火盆 篝火 哨所"],
		["trap_logs","滚木阵","trap_logs",1.97,1.75,"陷阱 滚木"],
		["trap_pit","陷坑","trap_pit",1.92,1.92,"陷阱 地刺"],
		["trap_oil","火油阵","trap_oil",1.92,1.92,"陷阱 火油罐"],
	],
	"城防":[
		["gate","城门","Gate",11.47,3.83,"寨门 山门 双扇 门楼 梁山"],
		["stockade_gate","驻守寨门","Gate",11.47,3.83,"城门 重门 双扇 铁门 门楼"],
		["daming_gate","大名府城门","Gate",11.47,3.83,"城楼 双扇 关门",1.,"府城门"],
		["gaol_gate","牢城门","GaolGate",4.46,2.63,"狱门 牢门 双扇"],
		["wall","寨墙","Wall",2.,1.24,"木墙 栅墙 山寨"],
		["city_wall","砖城墙","CityWall",2.,2.18,"城垣 垛口 石墙"],
		["daming_city_wall","大名府城墙","CityWall",2.,2.03,"砖石 城垣 垛口",1.,"府城墙"],
		["gaol_wall","牢城墙","GaolWall",2.,1.65,"狱墙 围墙"],
		["gaol","大牢","Gaol",6.23,4.22,"牢房 监牢 大名府 牢城"],
		["leaf","寨门单扇","Leaf",.98,.2,"城门 门板 木门"],
		["daming_leaf","府城门扇","Leaf",.98,.3,"大名府 城门 单扇 门板"],
		["gaol_leaf","牢门单扇","GaolLeaf",1.27,.29,"狱门 门板 门扇"],
		["gate_iron","重门单扇","GateIron",4.18,.5,"铁门 城门 单扇 门板"],
		["gate_seat","寨门基座","GateSeat",10.25,2.84,"门墩 重门 门基"],
	],
	"庙堂":[
		["hall","忠义堂","Hall",11.68,7.96,"聚义厅 梁山 大殿 主寨",.883],
		["altar","五雷坛","Altar",3.59,3.59,"祭坛 法坛 道坛 五雷",1.241],
		["sanctum","白龙庙","Sanctum",3.66,3.66,"江州 庙宇 神庙 祠堂"],
		["stage","江州法场","Stage",6.35,4.9,"江州 刑台 斩台 劫法场"],
		["pavilion","点将台","Pavilion",4.65,3.67,"将台 帅帐 营帐 军帐"],
		["yamen","江州府衙","Yamen",6.61,6.18,"衙门 官署 州府"],
		["spirit_table","五雷法坛","SpiritTable",3.59,3.59,"香案 祭坛 风铃"],
		["offerings","祭品","Offerings",1.19,.89,"供桌 祭祀 供品"],
		["torch","火把架","Torch",.41,.43,"火炬 火盆"],
		["lotus_lamp","莲花灯","LotusLamp",.95,.4,"花灯 大名府 元宵"],
		["pear_lamp","梨形灯","PearLamp",.95,.4,"灯笼 元宵 花灯"],
	],
	"水运":[
		["imperial_boat","官军战船","ImperialBoat",2.28,5.74,"楼船 旗舰 水战 官船"],
		["escort","护航战船","Escort",2.12,5.54,"水军 盾船 战舰"],
		["craft","水军帆船","Craft",1.91,4.56,"快船 渔船 水战"],
		["ferry","乌篷渡船","Ferry",2.36,4.56,"渡口 摆渡 木船 舟"],
		["skiff","火船","Skiff",1.48,4.29,"草船 火攻 柴草"],
		["jetty","大码头","Jetty",6.64,4.33,"渡口 木台 泊位"],
		["quay","岸边埠头","Quay",2.024,2.036,"码头 栈桥 木台"],
		["timber_bridge","木长桥","Bridge",14.51,6.99,"木桥 栈桥 通道"],
		["boardwalk","木栈道","Boardwalk",2.,2.,"栈桥 码头 水道"],
		["moorage","系船桩","Moorage",1.01,.36,"缆绳 泊位 码头 缆桩"],
		["arch","石拱桥","Arch",7.35,2.43,"石桥 弧顶 桥梁"],
		["deck_arch","平面石桥","DeckArch",7.35,2.43,"石桥 栈桥 平桥"],
		["cradle","船架","Cradle",2.05,2.59,"船台 托架 枕木"],
		["rig","绞盘架","Rig",1.18,.32,"吊架 缆绳 木架"],
	],
	"工料":[
		["lode","金矿脉","Lode",3.79,3.62,"矿石 金矿"],
		["outcrop","露天矿","Outcrop",3.94,3.81,"矿石 岩脉 金矿"],
		["stone_task","采石堆","StoneTask",.76,.77,"采石 作业 石料"],
		["wood_task","伐木堆","WoodTask",1.07,.48,"伐木 作业 木材"],
		["joiners_task","木工台","JoinersTask",1.01,.52,"作业 木工 刨台"],
		["mending_task","修缮台","MendingTask",1.01,.57,"作业 维修 建造"],
		["timber","木料堆","Timber",.6,1.14,"原木 木材 圆木"],
		["foundation","地基","Foundation",4.1,4.09,"施工 工地 基础"],
		["worksite","施工木架","Worksite",4.23,4.59,"工地 脚手架 建造"],
		["stone_pad","石坪","StonePad",2.02,2.02,"地砖 石座 石台"],
		["supplies","辎重堆","Supplies",2.13,1.19,"粮草 屯货 军需"],
		["granary","粮仓","Granary",3.78,2.95,"谷仓 仓库 储粮"],
		["stockyard","满载粮仓","Stockyard",3.78,3.24,"仓库 麻袋 谷仓"],
		["wheelwright","车作棚","Wheelwright",6.65,1.47,"吊架 匠作 车轮 工坊"],
		["rig_wheel","车轮","RigWheel",.19,.65,"轮毂 木轮 辐条"],
		["drying_rack","晾晒架","DryingRack",1.75,.64,"晒架 布匹"],
		["smoke_pots","烟罐","SmokePots",1.18,.57,"陶罐 烟火"],
		["standard","旗杆","Standard",.54,.54,"军旗 立杆"],
		["placard","木告示牌","Placard",1.93,.27,"路牌 招牌 木牌"],
		["notice_post","告示柱","NoticePost",.88,.5,"路标 告示牌 招贴"],
	],
	"林木":[
		["pine_tree","山松","Pine",3.29,2.46,"松树 青松"],
		["pine_ink","水墨松","PineInk",6.63,4.51,"青松 松树 墨松"],
		["wind_pine","迎风松","WindPine",3.29,2.66,"风松 松树 山松"],
		["old_pine","老松","OldPine",5.8,3.77,"古树 苍松 松树"],
		["willow","垂柳","Willow",4.27,4.37,"杨柳 柳树"],
		["willow_ink","水墨柳","WillowInk",4.34,4.49,"墨柳 柳树 垂柳"],
		["shore_willow","岸柳","ShoreWillow",4.25,4.34,"湖岸 水柳 垂柳"],
		["bamboo","翠竹","Bamboo",2.31,2.21,"竹林 竹子"],
		["maple","秋枫","Maple",4.39,4.39,"红枫 枫树"],
		["maple_ink","水墨枫","MapleInk",4.22,4.31,"枫树 墨枫"],
		["court_maple","庭枫","CourtMaple",4.98,3.22,"忠义堂 庭院 枫树"],
		["blush_maple","丹枫","BlushMaple",4.31,4.14,"红枫 枫树"],
		["field_elm","田野榆树","FieldElm",4.3,4.28,"榆树 村树"],
	],
	"草木":[
		["grass","青草","Grass",.57,.47,"草地 草丛"],
		["millet","粟苗","Millet",2.04,.53,"田垄 庄稼 谷物 农田"],
		["orchard","果园地被","Orchard",.54,.57,"花草 果树地被"],
		["releaf","落叶枯枝","Releaf",.43,.34,"果园 断枝 地被"],
		["bush","灌木","Bush",.91,.99,"矮树 灌丛"],
		["drift","贴地野花","Drift",.36,.37,"白花 花丛 草地"],
		["fern","山蕨","Fern",.96,.75,"蕨类 林下草"],
		["litter","枯叶","Litter",.38,.4,"落叶 腐叶"],
		["snag","朽木","Snag",1.12,.33,"枯枝 倒木"],
		["sward","草簇","Sward",.42,.53,"草皮 草甸"],
	],
	"湿地":[
		["reeds","芦苇","Reeds",.89,.92,"苇丛 芦荡 湖岸"],
		["lotus","荷叶","Lotus",1.31,1.08,"莲花 荷花 水生"],
		["bulrush","香蒲","Bulrush",.82,.87,"蒲草 水草"],
		["sedge","莎草","Sedge",.58,.5,"湿草 沼泽 水草"],
		["bank_sedge","岸莎草","BankSedge",.41,.49,"水岸 湖边 浅滩"],
	],
	"山石":[
		["crag","山岩","Crag",2.28,2.32,"岩石 石片 山体"],
		["stone","溪石","Stone",1.44,1.2,"石头 山石 碎岩"],
		["cliff","断崖岩壁","Crag",5.,2.25,"悬崖 山体 石片 峭壁 山脊"],
		["gravel","碎石滩","Stone",2.,1.45,"碎岩 山石 石片 河岸"],
		["trail","踏脚石","Trail",1.78,.72,"石径 石路 山道"],
	],
}

static var _entries:Dictionary=_index()
# 允许文字、数字、标点、符号及字内的组合标记，只允许普通空格类作为间隔。
# 不把换行、方向控制和零宽字符等不可见内容写进路牌。
static var _plain_caption:=RegEx.create_from_string(r"\A(?:[\p{L}\p{N}\p{P}\p{S}]\p{M}*|\p{Zs})*\z")
static var _blank_caption:=RegEx.create_from_string(r"\A\p{Zs}*\z")

static func _index()->Dictionary:
	var result:={}
	for group:String in _ROWS:
		for row:Array in _ROWS[group]:
			var key:String=row[0]
			var title:String=row[1]
			var mesh:String=row[2]
			var base:=float(row[6]) if row.size()>6 else 1.
			var size:=Vector2(float(row[3]),float(row[4]))*(base/METRES_PER_CELL)
			var centre:Vector2=_CENTRES.get(key,Vector2.ZERO)
			var natural:bool=key in ["pine","rocks"] or (group in _NATURE and key!="trail")
			var item:={
				"key":key,"group":group,"title":title,"short":row[7] if row.size()>7 else title,
				"keywords":" ".join([title,key,mesh,group,row[5]]),
				"caption_limit":caption_limit(key),
				"mesh":mesh,"role":_ROLES.get(key,""),"base":base,"size":size,
				"offset":centre*(base/METRES_PER_CELL),
				"natural":natural,"north":key in _NORTH,"deck":key in _DECK,
			}
			assert(not result.has(key),"景物重名 "+key)
			item.make_read_only()
			result[key]=item
	result.make_read_only()
	return result

static func titles()->Dictionary:
	var out:={}
	for key:String in _entries:out[key]=_entries[key].title
	out.make_read_only()
	return out

static func groups()->Array[String]:
	var out:Array[String]=[]
	out.assign(_ROWS.keys())
	return out

static func records()->Array[Dictionary]:
	var out:Array[Dictionary]=[]
	out.assign(_entries.values())
	return out

static func entry(key:String)->Dictionary:
	return _entries.get(key,{})

static func known(key:Variant)->bool:
	return key is String and _entries.has(key)

static func caption_limit(key:String)->int:
	return _CAPTIONS.get(key,0)

static func caption_blank(text:String)->bool:
	return text.is_empty() or _blank_caption.search(text)!=null

static func valid_caption(key:String,caption:Variant)->bool:
	var limit:=caption_limit(key)
	if limit==0 or not caption is String or caption.length()>limit:return false
	for token in ["[","]","<",">","/","\\"]:
		if caption.contains(token):return false
	# 空串供编辑器清除题字。存盘时不允许留下空的第 5 项。
	return caption.is_empty() or _plain_caption.search(caption)!=null

static func offset(key:String,raw:=STANDARD,angle:=AUTO)->Vector2:
	if not known(key):return Vector2.ZERO
	var centre:Vector2=_entries[key].offset
	return centre.rotated(-deg_to_rad(maxf(0.,angle)))*(raw/STANDARD)

static func footprint(key:String,raw:=STANDARD,angle:=AUTO)->Vector2:
	if not known(key):return Vector2.ZERO
	var size:Vector2=_entries[key]["size"]*(raw/STANDARD)
	# 自动朝向由地形、邻近道路或种子决定，未落点时提示本地尺寸。
	if angle<=.0:return size
	var radians:=deg_to_rad(angle)
	var c:=absf(cos(radians))
	var s:=absf(sin(radians))
	return Vector2(c*size.x+s*size.y,s*size.x+c*size.y)

static func _span(value:float)->String:
	return "<0.01" if value>0. and value<.01 else String.num(value,2)

static func hint(key:String,raw:=STANDARD,angle:=AUTO)->String:
	if not known(key):return ""
	var size:=footprint(key,raw,angle)
	var label:="旋转前" if angle<.0 else "占地"
	return "%s约 %s × %s 格"%[label,_span(size.x),_span(size.y)]
