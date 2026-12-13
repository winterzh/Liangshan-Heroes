# 开发日志

## 2026-12-13 第 1 批 · 永久战果与旧档

通关开放普通支援，指定目标与胜利同局才开放特殊支援。八幕共 16 项奖励与 5 项基础方案已登记。旧档按可证明的战果读取，败局不发奖，低分胜局能补奖，重放结算不重复记账。押堂战功与诱敌分开，两种撤离路线不拼出全员会合。战前选择与关卡效果在后续批次接入。

[记录与复验](../qa/campaign_routes_20261213/records.json)使用第 0 批的直撤、会合但未全员、全员会合胜局。三次独立启动各通过 155 项，含重复的 146 项通用检查。三份独立测试档均未改写。Windows 模拟云端按账号隔离，同账号两地记录在择优前各自提取战果。复核从账号 A 换到 B 再换回、低分内应开门独有战果与重复同步。纠正了旧云档测试在恢复结束前调用、只改内存归属和写入保护未解除的问题，生产账号与写入检查保持。真实平台同步、跨版本整包存档与后续战术实战另验。

## 2026-12-13 第 0 批 · 江州结算与对照样本

[改动前对照](../qa/campaign_routes_20261213/baseline.json)复现同一屏标题说白龙庙聚义、下方战报说未会合的矛盾。复核原 Windows 候选及三版历史包核心文件、44 阶段 680 项旧档和 606 秒长测证据。原包补测目标栏展开 7 语共 546 项，直看 28 张截图的提示区域。均为历史包对照，未用来验收本次源码。

本局标题与过场读取冻结的胜局目标。聚义录按可证明的往事选词，未证实李逵排头时不记其首功。七套词典 6316 项齐全。Windows Vulkan 1280×720 直撤与会合各 185 项通过，实查八语结算与舆图打开的聚义录，取消、超时返回、回车出征可用，第五幕原有 2 刀 2 枪 2 弓及六个初始格不变。模拟解缚、移位与提前到期仅用于分支检查。[江州验证](../qa/campaign_routes_20261213/jiangzhou.json)另列固定种子的实际交战，直撤 104.5 秒、会合 94.2 秒，后者四项演义目标全部完成。时间为加速测试里的游戏时钟。

实战重现花荣阵亡后码头读取已释放对象、自动登船反复报错。角色表统一在转换类型前检查实例，保留阵亡记录，不影响生还者离岸。界面矩阵在这次角色修复前运行，两条自动交战在修复后重跑。旧控制脚本在启动检查结束前下令、补给点往返和登船指令存在问题，已对齐真实旗标与码头按钮。最初一次南巷尝试营救失败，西侧直撤通过，南巷另在第 2 批复验。部分外语头像名沿用旧省略显示，列入聚义录专项。原生开发工程重扫源码较慢，后续冻结包另测，不据此判断玩家出征时间。

玩家可看到直撤记为扬帆离岸，白龙庙会合才记聚义。尚未加入战术支援或改动战斗平衡，真人试玩暂缓，未合 main、未发布 Steam。

## 2026-12-12 展开目标栏补测：简中通过，其余语言等待引擎

新增 UI 验收工具的 `--kind hints_expanded`，沿用固定 f5b1e82d… 包和隔离桌面，通过实际游戏内指针点击展开/收起目标栏，逐一显示、关闭并重读两类提示偏好。简中 78 项、4 张截图直审通过，0 报错/警告，候选五个核心文件前后哈希一致。最初测试脚本类型推断错误已修正；失败批保留，不计通过。[展开目标栏补测](../qa/battle_entry_timing_20261116/windows_expanded_hint_20261212.json)。

其余 7 语因其他项目连续占用引擎，等待 300 秒后退出，未执行、不计通过；已完成的原 32 组 UI 矩阵不受影响。玩家体感检验：展开目标查看任务时，提示仍清楚且能直接关闭；本轮只证实简中，不改运行时、不增加操作步骤。人工试玩仍由用户暂缓，未合 main、未上传 Steam。

## 2026-12-12 当前包长测、冷出征与压力基线收齐；人工冷跑暂缓

固定 f5b1e82d… Windows 包与 95e8c3dd 源码，未改运行时。宿主机开始时无 Godot/游戏进程、空闲约 9.6 GiB；隔离桌面 Vulkan 1280×720 六入口长测实际 606.043 秒、98 次切换，10 个完整分钟段，最高 P95 10.07 ms、P99 20.909 ms，0 报错/警告、10 项内存/资源回收门槛通过，199 次宿主采样未见其他引擎。外部 K32 内存采样避免在测量循环内同步启动 PowerShell。结论限本机本包的生命周期与帧时门槛，不声称所有硬件无泄漏/无卡顿。

五幕独立进程冷出征从实际简报出征点击到 Battle 首帧：第三幕 493.627 ms、第四幕 461.332 ms、第六幕 422.061 ms、第七幕 405.373 ms、第八幕 370.127 ms。它们不包含身份校验、菜单/舆图准备与阅读时间，也不是“五次取最优”。另在长测第八幕保留一次 346.497 ms 加载间隔、首帧 686.085 ms 的慢样本，不能用单次冷样本覆盖。

压力夹具用 96 名普通梁山士兵与真实经典 28–30 波兵组构造密集交战，明确跳过自然经济/波次等待；血量、伤害、AI 与 1×采样保持。三轮各 300 帧全部有至少 186 个活跃战斗单位且正在攻击；实测 193–208 个活跃单位，平均帧时 8.324–13.108 ms，最慢一轮 P95 24.093 ms、P99 34.271 ms。追加三轮带 CPU 计数器的诊断，未稳定复现最慢分位数；计数器和逐帧间隔不一一对应，不能据此断定具体函数瓶颈。压力基线不是全程稳定 60 FPS 的证明，也不与旧不同夹具直接作优化百分比比较。

[本包性能验收与保留观察项](../qa/battle_entry_timing_20261116/windows_frozen_performance_20261212.json)保留原始报告、逐帧数据、宿主采样、脚本与图像哈希；直接审阅五幕开战图与一张密集交战图。261 个真实玩家文件、候选五个核心文件哈希不变，无前台切换或鼠标接管。

玩家体感检验：现有候选在连续切换模式、五幕立即出征与 200 左右战斗单位交战下能保持功能运行；加载/密集交战的偶发长帧仍需亲手观察。已准备一键当前候选隔离试玩入口，只做哈希和环境预检，未替用户启动。用户回复“暂时没空试玩”，人工 5 分钟冷跑记为暂缓，不重复催促；D3-R 不关闭，未合 main、未上传 Steam。

## 2026-12-12 提示修复后同包旧档、状态和试炼重开复验

固定使用 f5b1e82d… PCK（运行时身份 d8c7d70d…，源码 18a01266），本轮未改生产运行时。三版 Windows 真 Vulkan 旧档矩阵一次完整跑通 44 阶段/680 项：Build 27310426 全八幕开局与经典波间/实交战，27290244 三组，27252273 旧战役升级提示/同幕重打与经典续玩。旧版实际 EXE/PCK 生成隔离测试档，新包暂停恢复、推进、重存、独立进程恢复；15 组种子档字节不变。实交战档保存于第 2 波、已有 1 次击杀且仍有 23 名敌人，使用正常招募/采集/攻击准备，未直接改伤害/波次。

同一冻结源码的八幕 335 个字段分类全部通过，LevelState 221 项、MissionState 121 项及独立重启 23 项通过。新增可复用 tools/run_windows_trial_replay.py 与 windows_trial_replay_probe.gd，默认 30 波/非随机/普通、非默认 60 波/随机/困难两套偏好各 190 项通过，检查进入前偏好不被改写、固定八波配置与手动 custom 模式、失败重打的新局、胜利返回菜单再进入。8 语胜败 16 张图直接审阅，另一偏好的 16 张逐像素一致。

[本包旧档、状态与重开验收](../qa/battle_entry_timing_20261116/windows_frozen_state_20261212.json)保留当前包、探针、报告与截图指纹。44 阶段和重开日志均 0 报错/警告，261 个真实玩家文件前后哈希一致，四份包的核心文件 SHA 全部不变。测试在隔离桌面和用户目录运行，没有控制前台鼠标。重开胜败由测试注入，仅证明流程与偏好保留，不代表自然通关或难度平衡；组件测试不冒充全八幕所有进度点验证。

玩家体感检验：受支持旧档升级后仍可继续、再存和重启；更旧的不兼容战役档有明确的同幕重打入口且保留原档；试炼失败可一次点击重开，不篡改其他模式设置。剩余同包独占 600 秒长测、冷出征/压力基线与开发者冷跑；D3-R 继续进行，未合 main、未上传 Steam。

## 2026-12-12 情境提示首显修复与当前包八语矩阵通过

本包 UI 验收发现真实问题：旧 HBoxContainer 内的换行 Label 在最终宽度分配前给出过大最小高度，繁中提示撑高遮住战场，英文关闭按钮落到屏幕外。scripts/battle_hint_policy.gd 改为先按最终宽度计算换行高度，再摆放提示徽记、正文和关闭按钮；沿用原样式、触发条件和独立偏好，不改玩法/存档字段。失败现场保留，未计为通过。

重新走标准集成和构建，当前候选 20261212_211556_bb3611c9（PCK f5b1e82d…、运行时身份 d8c7d70d…）：原生集成 225 项、包内 1756 项、身份 10+10 项、三份 DLL 实载通过。新增 tools/run_windows_ui_acceptance.py / windows_ui_acceptance_probe.gd，可按语言与场景复跑；独立桌面真 Vulkan 1280×720 共 32 组、91896 条断言通过（主要为界面几何组合检查，不等同于同数量的独立玩法），日志 0 报错/警告。八幕三档难度共 192 个布局、跨幕“下一关→简报→Esc→重进→Enter”、情境提示、试炼开场和侦报定位均覆盖。136 张截图中直接审阅 64 张，8 语提示首显采样 288 帧、高 38–56 像素。7 门外语 6311/6311 全覆盖。

[提示布局与本包八语验收](../qa/battle_entry_timing_20261116/windows_hint_layout_20261212.json)固定包、探针、报告和截图指纹。两兵营由夹具创建、跨幕胜利由测试注入；不声称自然建造/通关或难度平衡。隔离暂停下 40 次纯提示刷新保持 GameplayRNG、云设置和章节记录不变；测试没有切换前台或控制用户鼠标。

玩家体感检验：玩家首次选中可派遣英雄或具备双兵营时能看到紧凑可关闭的操作提示，不再被巨大提示面板遮住战场。b0d601b5 的旧档/状态/试炼重开成绩不转记为新包；D3-R 继续三版旧档、状态组件、试炼重开及长测/出征/压力复验，开发者冷跑独立待办。未合 main、未上传 Steam。

## 2026-12-12 当前候选三版旧档与状态审计通过

[本包旧档与状态审计](../qa/battle_entry_timing_20261116/windows_save_compatibility_refresh_20261212.json)：在冻结 PCK b0d601b5… 上完成 44 个阶段、680 项检查，覆盖 Build 27310426 八幕及经典波间/实交战、27290244 三组和 27252273 旧战役提示/经典续玩。旧版本真实程序生成测试档，新包暂停恢复后核对经济、单位数、进度与 GameplayRNG，再推进、保存、独立重启；15 组原始存档字节保持。改版前不支持续玩的战役档仍提示重打本幕，保留原档和章节记录，不声称可续玩。

补齐可复用的 tools/run_windows_save_compatibility.py 与包内探针。首批 27 个成功阶段和修正战斗准备后的 17 个阶段合并记账，失败准备批次留证，不计成功。手动实交战通过正常招募、采集和攻击产生击杀；全 AI 存档仍按现有规则拒绝。按钮调用真实回调，不能替代开发者冷跑。

修复旧 LevelState 测试夹具的十一担/七车、动态追兵、冲车护卫与新版野猪林字段，保留并新增错误引用、缺少双路进度等负例。冻结工程八幕 335 个字段分类通过，LevelState 221 项、MissionState 121 项和独立重启 23 项通过，0 引擎报错。未改运行时或存档协议。

玩家体感检验：确认受支持旧档升级后仍能继续作战并再次存档，过期战役档有明确的同幕重打入口；本轮强化防断档验收，无新增玩家操作。完整 8 语界面、600 秒长测及出征/压力基线、开发者 5 分钟冷跑仍待完成；未合 main、未上传 Steam。

## 2026-12-12 新候选冻结与 Steam 离线验收入口修复

从 34966a75 的运行时源码重新执行标准原生集成与候选构建。首次集成运行暴露旧测试夹具未经过启动恢复就调用统计发布的问题；修复 tools/steam_integration_suite.gd，等待真实 ContinueFlow 就绪，持久化测试通过 prepare/complete_campaign_startup 进入，并补齐恢复前禁止写入、必须扫描引用、校正数据不可读时保持待处理的负例。SDK 适配器分支使用独立夹具状态，持久化分支不绕过启动门禁。标准入口 225/225 通过，生产代码、奖励规则和存档结构未改。详见[Steam 测试入口修复](../qa/battle_entry_timing_20261116/windows_steam_qa_startup_20261212.json)。

新 Windows Steam Split 位于 .godot/steam_candidates/20261212_200733_b97ac81d/windows。包内检查 1756 项、源码与包内身份各 10 项、三份 DLL 实载均通过，真实玩家目录和运行时源码前后哈希一致；新包 Vulkan 试炼重开 186 项通过，16 张 8 语结算图与此前直审画面逐像素一致。玩家体感检验：保障已有的一键重开和配置保留在实际新包中继续可用，并恢复候选流程对重复奖励和统计重试退化的拦截能力。

[本轮冻结收据](../qa/battle_entry_timing_20261116/windows_candidate_refresh_20261212.json)：源码身份仍为 d041da5c…，PCK 改为 b0d601b5…；源码一致不能替代同包完整验收。D3-R 继续执行旧档矩阵、完整 8 语界面、600 秒独占长测与压力/出征基线，开发者 5 分钟冷跑独立待办。未合并 main，未上传 Steam。

清理本轮失败快照中 11811 份与成功快照 SHA-256 相同的重复文件，减少约 3.54 GiB 逻辑数据；5 份差异文件及报告/日志保留，当前候选五文件重新核对哈希一致。恢复映射和逐文件清单见冻结收据所链接的本机 retention.json。

## 2026-12-12 试炼结算与重开流程核验

没有发现需要修改游戏代码的问题。用现有 1199163f 对应 Windows 包，从主菜单进入双滩告急，触发测试用失败结算后点击「重打本关」，再触发测试用胜利结算并返回主菜单重新进入。默认偏好与「60 波、随机波次、困难」隔离偏好两轮各 186 项通过，试炼配置、模式和原有偏好均保留。

8 语胜败页共 16 张截图直审，按钮与标题无裁切、重叠或越界；7 门外语各 6311 条词典检查通过。玩家体感检验：失败后一次点击即可重开同一挑战，无须重复选模式；返回菜单后可正常再开。[Windows 试炼重开核验](../qa/battle_entry_timing_20261116/windows_trial_replay_20261212.json)。这是注入结算的操作专项，不能据此宣称自然通关、奖励验收或最新版本通过完整 A2。本轮仅补文档和证据，不改游戏、不合 main、不上传 Steam。

## 2026-12-12 《双滩告急》可点击侦报与经典模式遮挡修复

- 复用经典侦报和试炼实际波表，显示各路人数，悬停可核对兵种。仅当试炼标识和固定波次均匹配时启用。普通自定义、改表同名试炼、20 波、60 波与随机波次仍走原有文本预告。
- 定位时自动镜头按既有规则让位 2.5 个游戏秒，短暂显示地名和金圈。换波或到时清除。战术建议先按面板实际宽度换行，简中第 12 波首显高度由 592 降至 86 像素，8 语采样最高 109 像素。缩短六种外语的 120 秒备战提示。
- **玩家体感检验**　开场双击朴刀手，点击「鸭嘴滩 · 10」后不用重选，右键一次两人都向前移动。第四波分兵时能直接比较鸭嘴滩 8 人与金沙滩 9 人，再点任一处查看入口。
- 1280×720 Vulkan，8 语共 224 次点击定位。缩短波间等待后逐波比对实际兵种、人数与来路。另用经典第 12 波测试档副本从菜单续玩，定位后选择和视野未变，原记录与副本哈希一致。两次加速托管分别在第四波失守和第八波获胜。胜局结算显示歼敌 151 人，与全 8 波实际出兵总数一致。[Windows 侦报验收](../qa/battle_entry_timing_20261116/windows_trial_scouting_20261212.json)。

## 2026-12-12 《双滩告急》首波提示与第三幕立即出征

- **复现与修复**　试炼沿用了经典据守的 120 秒提示，与顶栏的 60 秒相冲突。现在从自定义波次读取首波时间，沿用顶栏的路线计算。自动开战后用关卡状态刷新顶栏，Windows 开场补上双击选同类、右键调防。战报保留系统波号，去掉正文重复编号，统一英、西、俄语路线名，缩短俄语第六波。
- **玩家体感检验**　在「驻守战 → 双滩告急」读完军令，立即知道还有 60 秒守鸭嘴滩。双击起始士兵选中两人，右键一次两人都移动。结束旁白约 59.9 秒后，10 名敌兵从鸭嘴滩出现，顶栏提示下一波改走金沙滩。
- **专项验证**　Windows 隔离桌面 1280×720 Vulkan，8 语开局截图直审，64 条战报逐条渲染检查。俄语第六波从 4 行缩为 3 行。经典 30 波和测试用 17 秒双路配置分别核对。第三幕重建包 8 次立即出征，另用修正包复测 1 次。[Windows 专项复测](../qa/battle_entry_timing_20261116/windows_twin_shoals_opening_20261212.json)

## 2026-12-12 D3-B：宿主机独占 600 秒六入口真 Vulkan 长测与冷出征/218 单位压力基线

纯验收在宿主机 0 并发 Godot/游戏进程、空闲内存 `9.73 GB` 的独占窗口，对 `D3-A` 冻结候选（`d50fe4fb`）完成全套稳定性与性能基线采集：1) **600 秒六入口 Vulkan Forward+ 长测** `passed: true` / `acceptance_eligible: true`（`actual=604.78s`、`17` 轮、`98` 次切换、0 警告、0 错误、0 孤儿节点，`max_minute_p95=6.91ms ≤ 16.7ms`、`max_minute_p99=9.25ms ≤ 33.3ms`，全 10 项内存/资源回收容差通过且无单调泄漏、`campaign.cfg` 零改写）；2) **5 幕独立冷出征基线（5/5 PASS）**：第 3 幕 `542.3ms`、第 4 幕 `468.8ms`、第 6 幕 `367.0ms`、第 7 幕 `534.1ms`、第 8 幕 `481.4ms`（全部 `< 0.59s`，显存贴图 `345–386 MiB`）；3) **经典 30 波 218 单位（151 敌）三波合围密集交战压力基线（3/3 PASS）**：3 轮 300 帧采样均值 `9.65–12.41ms`（热态 P95 `18.14–18.58ms`、P99 `21.60–27.61ms`，~`1,550` draw calls），实机战斗截图直审清晰稳定。至此 `D0 → D4` 全部 12 条原子队列清零。[Vulkan 长测与基线收据](../qa/battle_entry_timing_20261116/windows_vulkan_soak_d3b_20261212.json) 玩家体感检验：确认新候选包在长时多模式切换、半秒内冷出征以及 200+ 单位大规模决战场景下帧率稳健、0 泄露、0 崩溃，为开发者 5 分钟实机冷跑与后续发版决策提供扎实数据支撑。

## 2026-12-12 D3-A：冻结 Windows Steam Split 候选与全量跨版本存读档/8 语真 Vulkan 验收

纯验收（不夹带功能修改）从干净提交 `d50fe4fb` 经统一构建流程冻结 `Windows Steam Split` 候选包：`LiangshanHeroes.pck` `1,384,871,140` B（`1320.72 MiB`，53 处 `.gdignore` 0 泄露，选择性缓存预置跳过 110 份无引用旧缓存，3 枚原生 DLL SHA-256 一致，音频双状态保持工程全绿/商业素材 `pending_external_supply`）。包内探针 `1,756/1,756`（`179` 份脚本）与源码/打包内容身份探针 `10/10` + `10/10`、全 8 幕 `LevelState`（335 字段）与双进程 `MissionState`（144 项）、战斗控制/战役控制（35/35）与 7/7 外语（`6309/6309`）均全绿。孤立桌面真 Vulkan `1280×720` 跨版本存读档闭环 **44/44（499 项检查 0 报错）** 全绿，覆盖 Build `27310426` 全 8 幕 + 经典 30 波波间与实交战（30/30）、Build `27290244`（9/9）、Build `27252273` 方案 A 旧档拦截与经典 30 波续玩（5/5）；冻结 `.pck` 包内 8 语 `D1-A` / `D1-B` / `D4-A` 矩阵 **27/27 PASS** 且实机截图直审全绿（仅验收，未上传 Steam）。[候选验收收据](../qa/battle_entry_timing_20261116/windows_candidate_acceptance_d3a_20261212.json) 玩家体感检验：保障从三个已发布正式版升级的玩家在打包后的实际运行环境中完全不断档、8 语界面无裁切遮挡、全部新体验与既有玩法开箱稳定。

## 2026-12-11 D4-A：《梁山试炼·双滩告急》8 波固定挑战样板与 8 语真 Vulkan 验收

新增 `scripts/trial_challenges.gd`（8 波固定试炼、420 金 / 260 木 / 28 人口 / 2 英雄上限、`fixed_scale=true`、全 8 波显式 `cata` 与 `GATES[i%3]` 路线对齐、前一波换边预告），扩展 `scripts/levels/custom_defense.gd`（`ignores_defense_scale()`、内置试炼标题/副标题/开场军令本地化）、`scripts/battle.gd` 与 `scripts/unit.gd`（倍率隔离不改写菜单偏好）及 `scripts/menu.gd`（驻守选单左栏鎏金入口 `TwinShoalsTrialBtn`），并补齐 7 门外语 13 条新词条（`6309/6309`, 100.0%）。真 Vulkan `1280×720` 专项 33/33 PASS（0 报错），核验 8 语选单一屏无滚动、从 60 波+随机+最大倍率跨模式直入保持 `6,000` 金矿与 `1.0×` 敌我倍率且玩家偏好完好、`mode="custom"` 不写经典 30 波槽且不触发官方成就、全 8 波路线预告精确、胜败与自由重开闭环，以及 16 张 8 语选单与三路波次顶栏截图直审全绿（不自动立项第 2 张，静待 B 层外部数据决策）。玩家体感检验：玩家可在驻守界面一键开启 10–12 分钟紧凑双滩换边攻防挑战，顶栏实时预告下波进攻路线并支持随时重开，绝不受历史倍率或 60 波设置串扰。

## 2026-12-11 D2-C：双情绪 BGM 外部 OGG 成品优先、防合成串播、淡出暂停与云设置零回归

升级 `scripts/music.gd` 接入 `BattleAudioPresenter.load_bgm_manifest()`：`calm`/`battle` 双情绪池优先加载经审批的外部 OGG 曲目，双池命中时不启动后台合成线程；线程与主线程回调双层防串播守卫杜绝合成音频迟到写入外部曲池；`_sync_idle_playback()` 在淡出归零或静音时自动暂停闲置播放器节省 Vorbis 解码开销且杜绝双播；选曲独立 `_playlist_rng` 零触碰全局随机。隔离 Godot 真实 OGG 导入与双/单/空池回归 11/11 PASS，实库默认回退与 `Settings.cloud_text()` 零漂移通过，`--verbose` 退出 0 报错/0 泄露。双状态记账：D2-A/B/C 音频工程能力全部通过，正式商业音频素材交付保持 `pending_external_supply`（运行时继续安全合成兜底）。玩家体感检验：后续接入正式商用古风配乐时可即插即用、零串播、零多余解码开销。

## 2026-12-11 D2-B：六类高频音效 8+2 优先级通道、外部变体回退与 GameplayRNG 零污染

新增 `scripts/battle_audio_presenter.gd` 并改造 `scripts/sfx.gd`：沿用单 `Master` 总线 `POOL=10` 拆分为 8 路普通交战 `[0..7]` 与 2 路玩家指令/警报/完成专用优先通道 `[8..9]`；升级 `select`/`order`/`cant`/`alert`/`hit`/`complete`（含 `build_done` 复用）支持从 `assets/audio/manifest.json` 加载外部 WAV/OGG 多变体并在缺失时无缝回退既有合成；使用独立 `_audio_rng`/`_synth_rng` 彻底隔离全局 RNG 与 `GameplayRNG`。隔离 Godot 真实 WAV 导入与密集交战抗抢占 9/9 PASS，四组全战斗对照（禁用/静音/实播外部 WAV/缺失回退）权威玩法与 `capture_gameplay_rng()` 零差异，`--verbose` 活体退出 0 报错/0 泄露（双状态记账：SFX 工程能力通过，正式商业素材待供）。玩家体感检验：百人交战密集命中时，下令、警报与完工等关键指令音效稳定可闻不被刷掉。

## 2026-12-11 D2-A：建立音频授权台账、清单校验与 Steam 候选音频打包拦截

新增 `docs/AUDIO_PROVENANCE.md`、`assets/audio/manifest.json`（45 MiB 预算、`commercial_delivery_status="pending_external_supply"`）与 `tools/verify_audio_provenance.py`，扩展 `tools/build_steam_candidate.py`（放行 `assets/audio/` `.ogg`/`.wav`/`.import` 与 `manifest.json` 并接入 `validate_staged_audio()` 硬门禁）及 `export_presets.cfg`（全预设 `include_filter` 纳入 `assets/audio/manifest.json`）。`tools/test_audio_provenance.py` 3/3 PASS（覆盖缺失文件、缺 `.import`、哈希漂移、超预算、未审批/非生成式/仓库权限负例、未声明残留拦截，及隔离工程自制 WAV/OGG 真实 Godot 4.6.3 无头导入与 `ResourceLoader.load()` 验证），`test_build_steam_candidate.py` 6/6 PASS。玩家体感检验：为后续接入商用高品质音频铺设可审计的法务/体积/完整度门禁，杜绝错漏音频或包体暴涨。

## 2026-12-11 D1-B：战役任务旗面与双兵营情境操作提示（纯表现层 + 8 语水墨 UI）

新增纯表现层 `scripts/battle_hint_policy.gd` 并接入 `scripts/hud.gd`、`scripts/battle.gd`、`scripts/campaign_mission.gd`（只读 `has_eligible_pennant_for()`）与 `scripts/settings_panel.gd`（「恢复操作提示」），偏好独立落盘至 `user://battle_hints.cfg`（0 新增 `Battle`/`LevelState`/`MissionState`/`HUDState`/`Settings.cloud_text()` 字段）。仅在桌面非暂停实战上线 2 类最高回报提示（战役任务旗面右键派遣、双兵营双击选中与 Shift 批量排兵），同屏最多 1 条、自适应内容宽度、自动避让展开任务栏与 30 波侦报，真实操作完成或点 `[×]` 即永久消隐。7 门外语补齐 7 条词条（`6296/6296`, 100.0%）；真 Vulkan `1280×720` 36/36 PASS（0 报错，8 语全截图直审 0 重叠/0 截断/0 越界）。玩家体感检验：让首次接触战役任务旗和双兵营的新手在实战中顺眼学会最高频的两条提效操作，做完一次即退场绝不刷屏。

## 2026-12-11 D1-A：战役结算「下一关」接入目标幕完整战前简报与 8 语视觉修缮

改造 `scripts/battle.gd`、`scripts/menu.gd`、`scripts/campaign_briefing.gd`、`scripts/campaign_map_view.gd`（0 新增持久化字段）：战役胜利点「下一关」时通过 `_begin_campaign_reentry(level_id, true)` 先以目标幕为选定节点建立舆图底页（仅预取目标幕地表贴图），再打开完整 `CampaignBriefing` 并聚焦 `BriefingLaunch`；新增首帧与按住 Enter 防穿透守卫、Esc 返回舆图精准聚焦目标节点与取消加载防迟发；重试/降难重试保持 `show_briefing=false` 直进不打断。实机 `1280×720` 真 Vulkan 8 语截图直审同步发现并修复两处真实界面缺陷：宽语种（`en`/`de`/`ru`/`es`）卡片扩宽至 `1080px` 令 8 语全部 `needs_scroll=false` 消除难度栏底部裁切，且简报技能栏改为在本地副本执行 `level.apply_overrides()` 消除第 3 幕裸露 `mengzhou_*` 内部 ID。真 Vulkan `1280×720` 专项 37/37 PASS（0 报错）、`campaign_controls_regression_qa` 35/35 PASS、7/7 外语 100.0%。玩家体感检验：连续推进八幕战役时每关过渡都能先一屏看清下一幕好汉、技能与战机，回车即战、Esc 回舆图，8 种语言均无底部裁切与原始技能代号。

## 2026-12-11 D0-D：统一 build_steam_candidate.py .gdignore 过滤、选择性导入缓存与体积账单

改造 `tools/build_steam_candidate.py`：1) 新增 `discover_gdignore_dirs()` / `is_under_gdignore()` 动态排除全部 `.gdignore` 目录（实库 53 处目录 0 泄露，拦下 493 个 `613.32 MiB` 忽略原图；严守 `scripts/run_content_identity.gd` 的 `"import_ignore_is_exclusion":false` 契约不变）；2) 新增 `seed_referenced_imported_cache()` 仅预置 staged `*.import` 实际引用的导入缓存及配对 `.md5`，替换全目录 `copytree`；3) 新增 `load_identity_contracts()` 与 sparse 源守卫，完整/sparse 仓库均从 Git 校验并加载 `build_identity`/`probe_runner`，消除对临时目录依赖；4) 新增 `build_size_ledger()` 与 `--audit-inventory` 输出分类与 `>10 MiB` 分组体积账单。新增 `tools/test_build_steam_candidate.py` 6/6 PASS，`--audit-inventory` 实库验证 `gdignore_leaks=0, staged_runtime_files=6157, staged_source_mib=1505.68`。玩家体感检验：防止后续正式版打包将数百 MB 忽略参考图或陈旧缓存塞进 PCK 导致玩家 Steam 增量更新体积虚胖。

## 2026-12-11 D0-C：隔离自定义据守与工坊金矿 18,000 跨模式串扰

在 `scripts/levels/skirmish.gd` 将新局扩矿判定抽为无状态方法 `_uses_extended_gold()`，由 `scripts/levels/custom_defense.gd` 覆写返回 `false`（0 新增持久化字段、不篡改玩家菜单偏好）。Godot 无头 14/14 PASS（0 报错），覆盖 8 格隔离矩阵（全新/30 波/60 波/随机 20 波 × 本地/工坊自定义均得 `6,000`）与 4 项反向检查（20/30 波 `6,000`，60 波/随机 20 波 `18,000`）。玩家体感检验：防止玩家在玩过 60 波或随机据守后进入自定义或工坊据守地图时误获 3 倍金矿破坏关卡经济平衡。

## 2026-12-11 D0-B：修复 campaign_controls_regression_qa ContinueFlow 异步假失败

在 `tools/campaign_controls_regression_qa.gd` 新增基于 `ContinueFlow.can_launch()` 的状态机等待 `_await_continue_flow_ready()`（显式区分 `ready` / `startup_failed` / `error` / `timeout`），新增启动就绪、身份失败负例与超时负例 3 项断言（共 35 项）。Windows 源码直跑（不预设 `CAMPAIGN_QA`）连续 10/10 轮均 `rc=0`、`checks=35 failures=0`、0 报错。玩家体感检验：防止战役控制与押俘回归因异步假失败被跳过或误判，保障后续每轮迭代真实守住任务与押俘体验不退化。

## 2026-12-11 D0-A：登记 Build 27310426 双处存档来源与发布收据校验

在 `scripts/run_campaign_save_version.gd` 的 `APPROVED_WINDOWS_ORIGINS` 与 `classic_from_release` 双处登记 Build `27310426`（`content_version` + `split_engine_sha256`），新增 `tools/verify_save_origin_registry.py` 校验全部发布收据与源码来源表一致性（`checked_builds: ["27290244","27310426"]`，`errors: []`）。Godot 无头 `SaveVersion.resolve()` 18/18 PASS（0 报错），覆盖 27310426 全 8 幕与经典 30 波正例及 6 类错误身份负例拒绝。玩家体感检验：防止 Build `27310426` 玩家升级至下一正式版时出现八幕中途档或经典 30 波旧档断档。

## 2026-12-11 Windows Steam 正式版（Build 27310426）

从已合并同步的 `main` / `codex/sync-20260905-stable` 源码 `75ad8ab3` 冻结 Windows Steam Split 候选包（遵循 53 处 `.gdignore` 标记，`LiangshanHeroes.pck` `1,384,772,784` B，包内探针 `1,750/1,750` 与 3 DLL 实载短测通过，独立桌面真 Vulkan `1280×720` 全 8 幕 + 经典 30 波 + Build `27290244` 三组跨版本读档再保存重启 `18/18` / `253/253` 全绿），经 SteamPipe 预演 7 文件 SHA-1 核验后正式上传并切至 `default` 分支：Build `27310426`，Windows Depot `5088121`，清单 `2202650356560569256`（回滚基线 Build `27290244`）。SteamCMD `app_info` 回读、全新干净下载 7/7 文件 SHA-256 核对、900 帧隔离启动冒烟（退出码 0、0 报错）及四语补丁说明（Event ID `737064457493021364`，无登录 HTTP 200 四语逐项匹配）均已验收。 [Steam 补丁说明](https://store.steampowered.com/news/app/5088120/view/737064457493021364) [正式版收据](../qa/battle_entry_timing_20261116/windows_steam_release_27310426.json)

## 2026-12-11 第三幕立即出征复测（已暂停）

原定连续测 8 次。暂停时前 4 次已完成，第 5 次中断，后 3 次未启动。4 次均从简报立即出征、跳过对话并右键移动，实际位移已核验。收尾仅更新文档与验收记录。 [查看四次实测](../qa/battle_entry_timing_20261116/windows_kuaihuolin_immediate_sortie_20261211.json)

## 2026-12-11 Windows 快活林自选酒势

任务栏主按钮随未访问的酒望显示攻击、减伤、冷却或回复效果。右键任一未访问酒望即可派武松出发，左键仍可查看地点。首次实现会被存档检查拒绝。最终实现复用已有战役状态，并在保存时核对酒望按钮、所属关卡及回调参数。已复验次序 2→1→3→4，以及第二家保存退出、续玩后改去第三家。 [Windows 试玩及旧档记录](../qa/battle_entry_timing_20261116/windows_kuaihuolin_wine_choice_20261211.json)

## 2026-12-11 Windows 快活林战前简报

进入第三幕《醉打蒋门神》的简报后，Windows 版会利用阅读时间逐帧准备六处摊位和四处酒望的招牌。准备期间可立即出征或返回舆图。实战复验了从任务面板派武松去第一处酒望、获得烈酒攻击加成，以及从正式版旧档继续并打出破招。 [Windows 验收与计时](../qa/battle_entry_timing_20261116/windows_kuaihuolin_briefing_preview_20261211.json)

## 2026-12-11 Windows 快活林出征载入

第三幕《醉打蒋门神》在加载画面读取街市美术，并提前建好地图。六组 Windows 交替对照中，从点击出征到选中武松并发出有效移动指令，中位数从 700 毫秒降到 641 毫秒。已验证加载期间两种取消时机、重新出征、武松破招及旧档续玩。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_kuaihuolin_sortie_20261211.json)

## 2026-12-11 Windows 战役出征反馈与首条指令

Windows 战役简报点击“立即出征”后先绘制加载提示，再保存难度等设置。第三幕《醉打蒋门神》和第五幕《三打祝家庄》各做四组新旧包对照，逐次跳过对话、左键选中武松或宋江，再右键下令并确认人物移动。已更正先前文档把内部 level3 记为第三幕的表述。 [Windows 分幕计时与验收](../qa/battle_entry_timing_20261116/windows_story_sortie_feedback_20261211.json)

## 2026-12-11 Windows 启动校验与退出

Windows 启动校验发现游戏包在运行期间变更时，回车会选择退出，重新打开即可再次校验。初始只读检查和启动错误界面都能用窗口关闭按钮退出。已在导出包验证可恢复错误的重试、战役存档写入、第五幕《三打祝家庄》和经典 30 波旧档续玩。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_startup_identity_wait_20261211.json)

## 2026-12-11 Windows 驻守战模式入口

Windows 驻守战界面将倍率与配置放在左侧，三档预设和随机波次开战放在右侧。1280×720 下，八种语言的五个入口均可直接点击。之前首屏需要下滚才能找到随机开战和加载配置。 [验收记录](../qa/battle_entry_timing_20261116/windows_defense_picker_layout_20261211.json)

## 2026-12-11 Windows 八幕舆图首次打开

将八幕舆图首次用到的六张角色原画改为在 Windows 打包时解码。八组交替对照中，点击“开始战役”到舆图首帧的中位数由 316 降至 159 毫秒。选中《三打祝家庄》再出征，到战场首帧的整段用时由 935 降至 762 毫秒。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_campaign_map_portraits_20261211.json)

## 2026-12-11 Windows 小地图首帧与战役入口计时

Windows 菜单第一次绘制后提前读取地形贴图，小地图按地形种类复用颜色。八组新旧包交替测试中，《三打祝家庄》加载提示到战场首帧的中位数从 279.7 降到 263.8 毫秒，加载期间最长帧间隔从 131.0 降到 120.1 毫秒。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_minimap_entry_palette_20261211.json)

## 2026-12-11 Windows《三打祝家庄》出征长帧

《三打祝家庄》出征时先在加载画面准备地形、庄墙和场景，再挂载战斗。四组交替 Windows Vulkan 对照中，最长帧间隔中位数从 165.7 降至 135.2 毫秒。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_zhujiazhuang_sortie_20261211.json)

## 2026-12-11 Windows 工人交货后执行追加命令

工人采集时按 Shift 追加移动或改采另一种资源，现在会交完手里这趟货再按顺序执行。资源被采空或后续工地已消失时，工人可继续接下一条有效命令。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_worker_gather_queue_20261211.json)

## 2026-12-11 Windows 战役选关与聚义录翻页

从舆图切到卡片总览会直接选中正在看的那一幕，关闭简报回到原卡片，返回舆图保留刚看的章回。《梁山聚义录》支持方向键、翻页键和首尾键，退出后可继续用键盘操作舆图。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_campaign_chapter_navigation_20261211.json)

## 2026-12-11 Windows 闲置工人批量派工

Windows 按住 Shift 点击资源栏的闲置人数，或按 Shift 加闲置工人快捷键，可选中全部能接活的工人并保持镜头位置。普通点击与按键仍逐人定位。修正了被俘和已撤离工人计入闲置人数，以及刚派走一人后跳过下一人的问题。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_idle_worker_selection_20261211.json)

## 2026-12-11 Windows 小地图集结旗与新工人去向

Windows 小地图上选中兵营可见集结旗。双击兵营、右键小地图后，两座兵营补出的新兵均实走到旗旁。聚义厅集结到矿木标记会派新工人采集，点在资源旁的空地则前往该点。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_minimap_rally_20261211.json)

## 2026-12-11 Windows 双击兵营与编队补兵

经典 30 波可双击兵营选择同屏已建成的己方兵营，再按住 Shift 点兵种，给每座可训练的兵营各下一单。Shift 双击能把同类建筑加入当前选区。地图上工人与建筑重叠时仍优先选工人，点在工地上只选中该工地。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_barracks_double_click_20261211.json)

## 2026-12-11 Windows 主菜单键盘操作与一键续玩

Windows 主菜单支持用方向键与 Tab 选择六个模式入口，回车进入，列表随焦点滚动。新玩家默认选中「开始战役」。已有有效中途档时，启动核验后默认选中「继续上次战斗」。已用正式版 Build 27290244 的经典 30 波存档从主菜单按一次回车续回训练中的两座兵营。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_main_menu_keyboard_20261211.json)

## 2026-12-11 Windows 自定义列表逐级返回

修正了从自定义据守配置和自定义关卡返回时直接跳回主菜单的问题。在 Windows 包中验证了 Esc、左上角及列表底部的返回按钮，三种操作都会回到原入口。驻守战未提交的 47 波设置和滚动位置均保留。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_custom_picker_return_20261211.json)

## 2026-12-11 Windows《大闹野猪林》进场长帧

《大闹野猪林》在 Windows 出征加载时异步读取林地装饰共用图集，沿用便于取消的地图准备流程，在独立加载帧构建地图后再挂载战场。

同机 Windows Vulkan 新旧包各跑三次，加载期间最长帧间隔中位数 217.7 → 131.4 毫秒，从加载提示创建到战场首帧的时间中位数 257.1 → 218.4 毫秒。两包地图、装饰图集取样和初始人物位置一致。验过取消后重选出征、《智取生辰纲》正常启动和野猪林候选中途档独立续玩。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_yezhulin_entry_split_20261211.json)

## 2026-12-11 Windows 多兵营训练与分派

Windows 多选同类生产建筑时，普通训练命令按现有队列预计完成时间分派，优先出口可用的建筑。选中的建筑在研究时，可由其他可用建筑接单。Shift 点击或按训练热键，每座同类建筑各排一名普通单位，按成功座数显示反馈。面板显示同类建筑的总排队人数。

经典 30 波 Windows 候选 32 项通过，覆盖训练分派、两种批量输入、资源与人口、实际出兵及八语。Steam Build 27290244 存有正在训练长枪手的两兵营旧档可续玩并接单。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_group_training_20261211.json)

## 2026-12-11 Windows 取消施工与防误拆

Windows 选中己方工地后，可在命令卡点「取消施工」，全额退还资源并释放占地。空选右键或设置集结点时会保留工地，工人仍可右键续建。取消后施工队列只移除该工地，其他订单顺序保留。

经典 30 波原生 Windows 包复验 30 项通过，覆盖两种误拆旧行为、实际施工与退款、Shift 队列、Delete 和八语命令卡。Steam Build 27290244 的在建民居旧档可以继续并按原价取消。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_explicit_construction_cancel_20261211.json)

## 2026-12-11 Windows 快活林反击提示与命中范围

《醉打蒋门神》的破绽顶栏和人物提示现在按武松的技能冷却与距离给出反击指令。鸳鸯脚冷却时可改用迎面直拳，超出距离时先靠近。地面圈显示当前可用招式的实际反击范围。战报中的躲招提示改为播报破绽，避免与顶栏指令冲突。

迎面直拳和鸳鸯脚的破招奖励与技能的实际命中距离一致。实测包括两个越界距离、改键后的直拳、玉环步接鸳鸯脚的演义印、八语提示，以及 Steam Build 27290244 的破绽中途档。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_kuaihuolin_counter_readiness_20261211.json)

## 2026-12-11 Windows 野猪林警戒、拦棍和撤离范围

《大闹野猪林》的警戒圈、拦棍圈和西林口撤离圈，从实际规则半径投影到地面。顶栏显示拦棍倒计时与西林口到位人数，行刑阶段可以用「查看 · 大松树」定位林冲。

Windows Vulkan 复验包含旧圈外暴露、回头警戒、普通右键拦棍、双雄分别到达撤离区和八语到位人数。Steam Build 27290244 的林冲绑树中途档恢复原有倒计时，并用普通移动继续完成拦棍。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_yezhulin_tactical_ranges_20261211.json)

## 2026-12-11 Windows 高太尉火船目标预览与点火

《三败高太尉》选中准备好的火船时，爆炸范围与可直接命中的可见官船都会标在水面上。目标提示、预览和瞬爆使用同一批可见舰艇，优先连船，其次其他可见官船。火区无可见目标或少接应船时，点火会给出对应提示。

Windows Vulkan 导出包通过 35 项检查，包含实战点火、两艘接应船校验、1 秒延迟蔓延和八语提示。Steam Build 27290244 的备火中途档通过 11 项续玩检查，刘唐仍搭载原火船。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_gao_fireboat_targets_20261211.json)

## 2026-12-11 Windows 连环马钩镰布阵预览

《大破连环马》拖动钩镰阵线时会显示预计站位。松手时核对实际路径，可达站位足两处才下令，并按实际出发人数提示。不可达的士兵保留原命令，Esc 和暂停均会收起预览。

Windows 导出包通过 32 项检查，覆盖站位与下令一致、过短阵线提示、不可达地形和部分队员抵达。Steam Build 27290244 的双钩镰手行军档通过 10 项续玩检查，两人都续走到旧保存位置。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_lianhuanma_hook_line_preview_20261211.json)

## 2026-12-11 Windows 祝家庄佯攻与偏门时机

《三打祝家庄》会在战斗顶栏显示正门施压的 6 秒进度。守军调走后，偏门机会最多持续 25 秒。若正门失去压力，守军会在 10 秒后提前回防，顶栏和任务提示显示实际剩余时间。窗口结束时正在开门的孙立会继续原指令，开门时间恢复为 5 秒。

两个 Windows Vulkan 场景分别通过 37 项检查，覆盖及时开门、错过窗口后的原令续办和八语计时。Steam Build 27290244 的祝家庄佯攻中途档通过 11 项续玩检查，保留原计时及调动守军。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_zhujiazhuang_feint_timing_20261211.json)

## 2026-12-11 Windows 江州撤离跟随和原地待命

《江州劫法场》的宋江和戴宗现在优先跟随已接到玩家指令、正向码头或白龙庙行进的战斗单位。自动护卫从友方战斗单位中选取。按 S 原地等候，改令走完一段后自动跟随恢复。

Windows 冻结包通过 27 项交互检查，覆盖直奔码头、先绕向白龙庙、待命保护期后仍停住，以及用原有码头快捷指令送两名获救者登船。Steam Build 27290244 的江州半程解缚档通过 14 项续玩检查。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_jiangzhou_retreat_escort_20261211.json)

## 2026-12-11 Windows 战役旗标数字和定位提示

战场旗号加入深色底，任务定位会在提示中带出相同编号并短暂高亮现场旗标。Windows 上可右键旗面或数字牌下令。在 0.8、1.2、1.6 倍缩放下实测任务落点一致。

冻结包通过 23 项交互检查。另从 Steam Build 27290244 用暂停菜单存下《江州劫法场》的半程解缚，候选从主菜单续玩后保留 5、6 号旗标和戴宗的 0.36 秒进度，解除暂停后完成解缚，原存档哈希一致。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_campaign_flag_badges_20261211.json)

## 2026-12-11 Windows 战役旗圈办理进度

战役任务办理时，旗圈沿现有边缘填入进度。江州的宋江和戴宗各自显示进度，收起任务栏也看得见。并行任务离开办理范围会清除对应旗圈的进度。串行任务改令会立即清除。完成后原旗标收起。

冻结的 Windows Vulkan 包通过 19 项检查，包含进度并行、分别清除、改令中断以及按保留计时重画。任务存档组件在两个进程中通过 121 项与 23 项，复核了半程存档恢复与任务只结算一次。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_campaign_flag_progress_20261211.json)

## 2026-12-11 Windows 战役旗标右键下令

《江州劫法场》里戴宗旗面中心离任务中心约 37.2 个逻辑像素，原地面点击半径只有 24。Windows 上选中可办理任务的人物后，右键点可见旗面会按该旗标的任务中心下令。按原任务流程走位、到场和解缚。

冻结的 Vulkan 导出包通过 24 项交互检查，覆盖 0.8、1.2、1.6 倍缩放、旗旁攻击、旗圈中心、隐藏旗面、工人误点和 Shift 右键排队。晁盖从两处解缚范围之外出发救下戴宗，宋江的任务可另行办理。Steam Build 27290244 的经典驻守旧档通过 10 项续玩检查。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_campaign_pennant_orders_20261211.json)

## 2026-12-11 Windows《智取生辰纲》首次进场

六入口长测的约 334 毫秒长帧对应关卡 ID level1，关名是《智取生辰纲》。旧记录误写成了《大闹野猪林》，后者的 ID 是 level6。分段计时测得首次应用运纲关卡定义耗时约 234 毫秒，对应首次载入支持的各语种词库并注册运纲提示。Windows 出征加载界面现在跨帧准备词库和三组运纲提示，每次等待后核实发起这次出征的加载请求仍有效。关内常规注册保留既有路径，已准备相同文案时复用内容。

四次相同的 Windows Vulkan 冷出征中，原包和新包分别采样两次。从点击出征到战场首帧的最长帧间隔中位数为 333.2 → 106.6 毫秒，地图到 HUD 挂载用时中位数为 239.0 → 12.8 毫秒。点击到首帧总用时中位数为 468.2 → 489.9 毫秒。复验《大闹野猪林》按正常入口启动并能下令。八语转换的旧运纲提示一致，加载中取消 7 项检查通过。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_huangnigang_locale_entry_20261211.json)


## 2026-12-11 Windows 英雄贴图候选跨模式长测

使用英雄贴图 BC7 优化后冻结的 Windows EXE 与 PCK，按现有六入口路线持续进退。覆盖智取生辰纲、高太尉、演武场、经典 30 波、AI 对战和自定义驻守。每次进入后至少运行六秒正常战斗模拟。

实跑 603.8 秒，98 次完整进退，722/722 项检查通过。最差完整分钟 P95／P99 为 9.9／13.1 毫秒，通过帧时与资源门槛。199 次主机采样中，55 次观察到其他引擎进程。热启动基线后的进程私有内存变化 +37.3 MiB，贴图显存计数变化 -0.7 MiB。全部战斗节点按验收脚本释放，隔离配置存档字节一致。首次进入《智取生辰纲》时测到 333.8 毫秒帧间隔，其中地图挂载至 HUD 挂载记录间隔为 233.5 毫秒。

补测经典 30 波四次快速进退，分别在预读已排队、贴图已进入待用缓存时返回。36 项检查通过，旧战斗和预读缓存正常释放。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_combat_bc7_six_route_soak_20261211.json)


## 2026-12-11 Windows 英雄动作贴图首次加载

Windows Steam 候选构建时，从现有 SpriteFrames 引用提取公孙胜攻击、武松攻击及移动所需 26 张贴图，在隔离导出目录使用带 Mipmap 的 BC7 格式。源 PNG、动作帧顺序、图集区域、角色偏移和原始逻辑尺寸沿用现有资源。运行时的预读预算和存档规则沿用现有配置。

同机两轮新旧包冷读中，公孙胜西北向攻击首次查询耗时中位数 121.1 → 15.8 毫秒，武松东北向攻击 45.1 → 6.7 毫秒，武松西南向移动 69.8 → 12.8 毫秒。四轮经典 30 波压力场景交战帧时 P99 中位数 27.6 → 21.1 毫秒，最长帧中位数 111.5 → 56.7 毫秒。固定布置的备战 P99 为 13.5 → 12.6 毫秒，部分窗口观测到其他 Godot 进程。

96 和 160 像素原生渲染对照确认有损压缩出现像素差异，记录整张动作样张的色差统计及 112 组动作的图集参数比对。PCK 增加 30.0 MiB。Steam Build 27290244 的旧档续玩 10 项通过。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_combat_anim_bc7_20261211.json)


## 2026-12-11 Windows 经典驻守受击图集与预读预算

经典 30 波在预计来敌及场上官军中优先准备受击动作。四个方向共用的底层图集只计一次，保留任一方向时继续计入预读内存。全 Mipmap RGBA 的预读估算预算从 512 降为 320 MiB。

Windows Vulkan 在旧包和新包上分别跑了两轮相同的压力短测。备战末段等待使用的去重贴图估算由 347.8 降为 316.3 MiB。官军刀兵和弓手的八组受击动作覆盖 0 → 8 组。采样中首次显示这两种受击动作时的最慢帧，按两轮中位数由 112.6 变为 25.2 毫秒。交战帧时 P99 中位数 22.9 → 25.3 毫秒，最长帧中位数 112.6 → 100.4 毫秒。部分窗口观测到其他 Godot 进程。核对 112 组动作的素材和采样参数一致，Steam Build 27290244 的旧档续玩 10 项通过。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_classic30_shared_hurt_atlases_20261211.json)


## 2026-12-11 Windows 经典驻守动画预读

密集交战的慢帧集中在多段动画首次出现时。经典 30 波在备战时后台预读当前英雄和下一波兵种的动作，优先移动与攻击。每次只发出一个请求，已读等待使用的贴图按全 Mipmap RGBA 估算受 512 MiB 上限约束，退出战斗回收未用缓存。

同机 Windows Vulkan 导出包按旧、新、新、旧运行四轮压力场景，交战帧时 P99 中位数 32.7 → 23.7 毫秒，每轮最长间隔的中位数 174.1 → 108.6 毫秒。固定布置下测得的备战 P99 为 13.2 → 13.7 毫秒，备战最长帧的中位数 193.2 → 219.2 毫秒。短测期间观察到其他 Godot 进程。核对 96 组动作的纹理来源、帧顺序和图集取样参数一致。从 Steam Build 27290244 保存的第 12 波前旧档续玩通过 10 项，归属和存档副本的 SHA-256 均一致。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_classic30_animation_prefetch_20261211.json)


## 2026-12-11 Windows 密集战斗移动阻挡

经典 30 波压力场景峰值 186 个机动单位。移动时先排除邻格内身体距离不够的候选，再核对接触单位的生命、驻军、剧情和移动类型。冻结的 Windows 导出包与原实现逐项对照 24,000 次，结果一致。双方密集接触的查询耗时中位数从 28.79 降到 20.40 毫秒，每批 6,000 次，下降 29.1%。同机四段作战压力跑均正常刷出第 30 波，候选绘制帧时 P99 为 33.3–43.5 毫秒，基线为 31.9–32.3 毫秒。最后一段基线前观察到其他引擎进程，本轮证据支持局部查询节省，整场卡顿仍需继续定位。Steam Build 27290244 的经典驻守旧档共 9 项续玩检查通过，副本的两份记录哈希一致。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_classic30_body_checks_20261211.json)


## 2026-12-11 Windows 大名府潜入与撤退反馈

大名府内应在头像上显示盘查、暴露和复装状态。右键受查或暴露的内应头像可下令退回蔡福家，并保留城外部队的当前选中。任务栏复用闻达截杀倒计时，按待出动、截杀中、残敌仍在和击退切换，修正未举火强攻时的城门提示。在 Windows Vulkan 导出包用真实点击、路径移动、乔装恢复和截杀调度复验，共 32 项通过。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_daming_infiltration_feedback_20261211.json)


## 2026-12-11 Windows 经典 30 波侦报

经典 30 波从实际出兵表显示下一波各路人数和兵种，鼠标点击路线可定位。第 3、21 波补报金沙滩投石车，第 12 波提示分散对付投弹手，第 24 波提示在两路骑兵来向布置长枪或钩镰并留兵看守金沙滩。在冻结的 Windows 成品中使用 1280×720 原生 Vulkan 核对 30 波和八语下的四个关键波，共 77 项通过，第 12、24 波实发兵种与预告一致。Steam 正式 Build 27290244 的第 12 波准备期旧档通过新导出包跨进程续玩，原槽位哈希一致，侦报可立即定位。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_classic30_wave_forecast_20261211.json)


## 2026-12-10 Windows 战役重试和下一幕加载反馈

暂停重开、结算降难重试和下一幕使用已有出征加载流程，立即显示关卡名，加载可取消并返回对应幕舆图。Windows 正式 Build 27290244 与私有导出包用同样三条路径对照，加载提示最迟 14.5 毫秒出现。最长绘制空档由 114.6 变为 63.8 毫秒，平均场景就绪时间由 126.7 变为 122.6 毫秒。三条路径均可正常下令。实际结算复验覆盖记录保留、降难写入及下一幕接续。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_campaign_reentry_loading_20261210.json)


## 2026-12-10 Windows 选关和结算操作打磨

正式版在 1280×720 的八幕八语简报中，6 个组合的底部操作随正文被遮挡。现将「返回选关」和「立即出征」固定在屏幕底部，正文单独滚动并跟随键盘焦点。原生 Vulkan 复验 64 个组合均可见且点击有效，野猪林走通舆图出征和结算返回。经典 30 波的结算按钮已更正为「返回主菜单」。 [Windows 复验](../qa/battle_entry_timing_20261116/windows_campaign_briefing_footer_20261210.json)


## 2026-12-10 Windows 八幕战役 Steam 正式版

Steam Windows 正式分支已更新到 Build `27290244`，Windows 仓库 `5088121`，清单 `5812992227439895222`。从 Steam 全新下载后逐个核对了 7 个文件的 SHA-256，隔离启动退出码为 0。八幕正式试玩范围覆盖简报、出征和开局操作。旧战役中途档从对应幕重新出征，章节记录和演义印保留，经典 30 波旧档可以续玩。简中、繁中、英语、日语补丁说明已发布并逐语回读。 [Steam 补丁说明](https://store.steampowered.com/news/app/5088120/view/737064457493021202) [正式版收据](../qa/battle_entry_timing_20261116/windows_steam_release_27290244.json)


## 2026-12-10 Windows 八幕战役发版前独立试玩验收

用 Windows 冻结成品 1605051b 从舆图逐幕进简报，点击「立即出征」并实际下令，八幕开局验证通过。修复战前简报不可见和野猪林林冲押送期间误显示阵亡。正式 Build 27252273 的八幕中途档均正确提示重新出征，原槽位保持，经典 30 波旧档成功继续。包内检查 1748 项通过。六入口 Vulkan 长测实跑 605.791 秒、切换 98 次，P95／P99 为 11.699／16.579 毫秒。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_campaign_rework_review_1605051b.json)


## 2026-12-10 战役重塑大版本全矩阵验收、冻结拆包探针与 600 秒 Vulkan 长测全绿（C5，C0–C5 全线收官）

完成战役重塑主线最终阶段 **C5**（未动 `main`、未上传 Steam，至此 **C0 → C5 全部 12 项条目 100% 绿灯收官**，全部技术发布放行门槛均已达成）：
- **8 语词典与核心回归**：`tools/manage_locales.py status` 7/7 启用语种 **6,250/6,250（100.0%，`missing=0 extra=0 ph_mismatch=0 esc_nl=0`）**；`combat_controls_regression_qa.gd` **95/95 PASS**、`campaign_controls_regression_qa.gd`（`ContinueFlow` 结算后）**32/32 PASS**（均 0 引擎错误）。
- **8×8 Vulkan 全矩阵与 Build `27252273` 跨版本兼容复验**：`1280×720` 真 Vulkan Forward+ 5 段独立进程 **62/62 PASS（0 报错）**——`MissionState`（45 字段）与全 8 关 `LevelState.audit_declarations()` 全过、全部 64 屏 `CampaignBriefing`（8 幕 × 8 语）+ 8 语 `CampaignMapView` + 8 语 `CampaignChronicle` 几何巡检无溢出/无重叠（29/29）；全部 8 份 Build `27252273` 退役战役槽（`campaign_level6_v1` / `campaign_level1_v2` / `campaign_level7_v1` / `campaign_level2_v2` / `campaign_level3_v3` / `campaign_level4_v1` / `campaign_level8_v1` / `campaign_level5_v2`）方案 A 精准拦截返回 `CAMPAIGN_REWORK_SLOT_OBSOLETE` 且 `campaign.cfg` 8 幕通关与 **29/29 演义印** 100% 完好（4/4 + 19/19）；Build `27252273` `classic30` 官方跨版本双进程续玩恢复并推进 `+24` physics ticks（3/3 + 7/7）。
- **冻结 `Windows Steam Split` 候选包导出、包内探针与双模态冒烟**：基于 `7b8e97e3` 与 `HEAD` 官方 `build_identity.py` 在隔离目录完成冻结导出（`import` 74.79s、`export` 83.72s，均退出 `0`、0 报错、工作区 0 未跟踪 `.import` 或候选残留）：生成 `content_version` `source-v1:996942b9f934409fc19871c225a2b51010bc004381cd561dd38c743da5f28974`、`SPLIT_ID` `eaeb0fab0da823cbf202ef46601571d8bde132667e7bd50b477af9141c729a79`（`LiangshanHeroes.exe` `104,886,784` B SHA-256 `d172e407132282594f00322cf2fb648c43eeb408ab48d7d600f8b2c151e284a4`；`LiangshanHeroes.pck` `1,756,646,444` B SHA-256 `86f7f6d1f5faa0b8c2a19d7e8f62b2b56b9ae339541736bd0cc147dddaaccb7b`；3 枚原生 DLL 哈希与 `vendor/` 完全一致）；[steam_package_probe.gd](file:///d:/AI项目/水浒/开发工程/tools/steam_package_probe.gd) **1,748/1,748 PASS**（175 份打包脚本、8 语 6,250 词条、`mismatch_count=0`、109 传记与字体全过）；3 枚原生 DLL `exe_smoke`（`rc=0`，14.43s）与 `1280×720` Vulkan 离线冒烟（`rc=0`，10.97s）均 0 报错。
- **独占 600 秒六入口 Vulkan Forward+ 长测全绿**（`D:\CodexTemp\shuihu_c5_soak_20261210\out\campaign_mode_soak.json`）：在宿主机 0 并发 Godot/游戏进程、起步可用内存 `10.47 GB` 窗口实跑 `611.675` 秒（10 完整分钟、**35 次场景进出**，RTX 4060 Laptop GPU / Vulkan `1.4.357` Forward+），**281/281 检查项全过、退出码 `0`、0 警告、0 孤儿节点**、`campaign.cfg` 字节未变；各完整分钟最高 **P95/P99 为 `14.279 / 14.649 ms`**（门槛 `16.7 / 33.3 ms`，峰值 DrawCall `1,382`，最差单帧 `426.094 ms`）；热基线后 `working_set` `+29.2 MiB`、`private_bytes` `+30.4 MiB`、`godot_static` `+0.3 MiB`、`render_texture` `-0.7 MiB`、`render_buffer` `-1.3 MiB`、`render_video` `-2.0 MiB`、`object_count` `-11`、`resource_count` `+2`、`node_count` `0`，全项 `recovery_passed=true`、`monotonic_growth_detected=false`（`passed: true`, `acceptance_eligible: true`, `failures: []`；不代表真人首玩节奏或平衡结论）。

## 2026-12-10 章回事件路线舆图、展示型梁山聚义录与结算页升级（C4）

完成战役重塑主线 **C4**（未动 `main`、未上传 Steam；说明：本步尝试与 ChatGPT 复审外层交互时遇到 Cloudflare Turnstile 人机验证，严守规则未绕过并按既有锁定设计自主落地）：
- **展示型「梁山聚义录」与章回叙事表**（[campaign_chronicle.gd](file:///d:/AI项目/水浒/开发工程/scripts/campaign_chronicle.gd)）：100% 实时只读派生自 `Campaign.records`（0 新增存档字段、0 永久数值被动），逐幕展示 8 幕地域、演义印进度、章回事迹及留名好汉头像徽章（未通关时以玄铁暗色剪影呈现）。
- **北宋水墨八幕战役舆图**（[campaign_map_view.gd](file:///d:/AI项目/水浒/开发工程/scripts/campaign_map_view.gd)）：手绘北宋水墨路线画卷，8 枚固定 `86×86` 头像徽章节点沿路线错落排布（零长文案上画布，8 语天然零重叠），选中任意节点在宽幅底部卷宗栏展示完整标题/地域/核心目标/演义印并一键查看战前简报；支持键盘左右切幕/回车出征、`📜 梁山聚义录` 弹窗及 `▦ 卡片总览` 一键互切。
- **选关与结算页氛围升级**（[menu.gd](file:///d:/AI项目/水浒/开发工程/scripts/menu.gd)、[hud.gd](file:///d:/AI项目/水浒/开发工程/scripts/hud.gd)）：剧情模式默认直达山河舆图（完整保留 `_make_card()` 与 8 卡总览互切）；`HUD` 在 0 新增实例字段前提下为 8 幕胜利结算启用各幕专属章回主标题与跨幕叙事衔接文案，点击「战役地图」自动回到八幕舆图。
- **全套实机验收全绿**：7 门外语补齐 55 条，**6,250/6,250（100.0%，`missing=0 extra=0 ph_mismatch=0 esc_nl=0`）**；`campaign_controls` **32/32 PASS**；`1280×720` 真 Vulkan 8 语 `CampaignMapView`（8 节点 + `1240×166` 卷宗栏）、`CampaignChronicle` 与 `zh_CN/en/ru/de` 升级结算页（`tally_h 382–413px`、`actions_y=700`）**20/20 PASS（0 警告、0 报错）**。

## 2026-12-10 第 8 幕《三败高太尉》终幕重塑与真 Vulkan 全套验收（C3-8，八幕全部重塑闭环）

结合 ChatGPT Batch 2 协同评审完成战役重塑主线 **C3-8**（未动 `main`、未上传 Steam，至此全部 8 幕核心战役玩法重塑完成）：
- **第 8 幕《三败高太尉》水陆终战与火船擒高重塑**（[level5_gao_rts.gd](file:///d:/AI项目/水浒/开发工程/scripts/levels/level5_gao_rts.gd)、[run_official_restore_profile.gd](file:///d:/AI项目/水浒/开发工程/scripts/run_official_restore_profile.gd)、[run_campaign_legacy_data.gd](file:///d:/AI项目/水浒/开发工程/scripts/run_campaign_legacy_data.gd)、[run_campaign_level_state.gd](file:///d:/AI项目/水浒/开发工程/scripts/run_campaign_level_state.gd)、[run_level5_unit_contract.gd](file:///d:/AI项目/水浒/开发工程/scripts/run_level5_unit_contract.gd)、[run_unit_graph.gd](file:///d:/AI项目/水浒/开发工程/scripts/run_unit_graph.gd)、[run_unit_state.gd](file:///d:/AI项目/水浒/开发工程/scripts/run_unit_state.gd)、[campaign_mission.gd](file:///d:/AI项目/水浒/开发工程/scripts/campaign_mission.gd)）：
  - **快节奏波次、240 射程反白嫖与十节度使名将**：完整保留原生梁山 60×60 实景与 `refresh_restored_liu_return()`，三波压紧至 `55s/145s/250s` 并实装清波提前 `10s` 触发；官军战船与海鳅座船射程升至 `240`（高于岸上箭楼 `215`），我方开局 `hero_start_rank=1`、`hero_cap=6`；启用 5 名十节度使波次名将（王焕、梅展、张开、王文德、段鹏举）随三批陆军压境；第三批出发前摧毁东岸官军船坞直接减半护航舰队（`6→3`）。
  - **一键火船连锁焚舰与高俅督战鼓**：刘唐备火后解锁一键点燃按钮 `gao_ignite_now`（`14%` 瞬爆 + 减速 + `1.0s` 延迟非叠层连锁蔓延至多 4 艘邻近官船 + `7s` 25% 持续灼烧）；高俅海鳅座船配备 `+15%` 周边官船攻速的督战鼓光环（`DRUM_AURA_SOURCE=5801`，带战术范围圈）。
  - **25% 血座船搁浅与流畅自动擒高**：座船生命 `<=25%` 立即搁浅停航（`defeat_outcome="subdued"` 防爆发一击跳过），清开周边敌船后阮氏战船贴近自动封港、张顺贴近 `3.5s` 自动凿船擒高俅并引导返航主码头自动上岸，高俅岸上移速提至 `64` 押抵忠义堂迎来终幕大捷（100% 兼容 `campaign_controls_regression_qa` 全部押俘不变量）。升 `GAO_ID = "campaign_level5_v3"`（`level5_unit_graph_v2`/`level5_unit_state_v2`），将 `campaign_level5_v2` 登记入 `RETIRED_CAMPAIGN_PROFILES` 与 `HISTORICAL`。
- **全套实机验收全绿**：7 门外语补齐 103 条，**6,195/6,195（100.0%，`missing=0 extra=0 ph_mismatch=0 esc_nl=0`）**；`LevelState("level5")`（41 字段）与 `MissionState` PASS；4 路径与拆船坞减半/连锁焚舰对照 **22/22 PASS**；`campaign_controls` **32/32 PASS**；`1280×720` 真 Vulkan `v3` 两进程存读档（含火船灼烧/搁浅座船/5 名节度使恢复与 4/4 印落盘）**8/8 + 10/10 PASS（0 报错）**、Build `27252273` `v2` 方案 A 拦截与一键重开 **6/6 + 8/8 PASS（0 报错）**、8 语 UI 巡检 **13/13 PASS（0 报错）**。

## 2026-12-10 第 7 幕《智取大名府》重塑与真 Vulkan 全套验收（C3-7）

结合 ChatGPT Batch 2 协同评审完成战役重塑主线 **C3-7**（未动 `main`、未上传 Steam）：
- **第 7 幕《智取大名府》双线时间协同与翠云举火破防重塑**（[level8_daming_rts.gd](file:///d:/AI项目/水浒/开发工程/scripts/levels/level8_daming_rts.gd)、[run_official_restore_profile.gd](file:///d:/AI项目/水浒/开发工程/scripts/run_official_restore_profile.gd)、[run_campaign_level_state.gd](file:///d:/AI项目/水浒/开发工程/scripts/run_campaign_level_state.gd)、[run_level8_unit_contract.gd](file:///d:/AI项目/水浒/开发工程/scripts/run_level8_unit_contract.gd)、[run_unit_graph.gd](file:///d:/AI项目/水浒/开发工程/scripts/run_unit_graph.gd)、[run_unit_state.gd](file:///d:/AI项目/水浒/开发工程/scripts/run_unit_state.gd)）：
  - **城外稳守与西外营两波有限袭扰**：开局 6 兵与吴用/鲁智深/武松默认稳守（`hero_start_rank=1`、直进战斗与瘦身任务栏），给足 15–25s 城内潜入微操窗；西外营仅在 `45s`/`100s` 发动两波有限袭扰（严封 2 波），主动拔营即彻底断绝西路袭扰并独占富金矿。
  - **元宵 3 组灯巡与蔡福家重整乔装**：补回 3 组共 6 名元宵灯巡沿街巡防（`96px` 盘查 + `1.6s` 零帧率漂移疑心宽限），暴露后退回蔡福家安全屋停留 `3s` 即可重整乔装且不重置已完成阶段；外军亦可全程破门劫牢（零软锁）。
  - **翠云楼永久破防 + 9 秒预警大刀闻达主街截杀**：时迁火烧翠云楼永久瘫痪南门设防（`fortification_damage_mult 0.25→1.0`、血量降至 `700`）+ 城内箭楼熄火 `60s` + 调离巡防与预备队 `30s`；开枷即提前 9 秒预警大刀闻达（`defs.gd` `wen_da`，`620/26/96`）率 6 名骑步沿主街截杀，卢俊义与石秀自动跟随护卫冲出南门即刻凯旋。升 `DAMING_ID = "campaign_level8_v2"`（`level8_unit_graph_v2`/`level8_unit_state_v2`），将 `campaign_level8_v1` 登记入 `RETIRED_CAMPAIGN_PROFILES`。
- **全套实机验收全绿**：7 门外语补齐 121 条，**6,092/6,092（100.0%，`missing=0 extra=0 ph_mismatch=0 esc_nl=0`）**；`LevelState("level8")`（39 字段）与 `MissionState` PASS；4 路径与举火永久破防对照 **25/25 PASS**；`campaign_controls` **32/32 PASS**；`1280×720` 真 Vulkan `v2` 两进程存读档（含箭楼熄火/闻达预警/6 灯巡恢复与 3/3 印落盘）**8/8 + 10/10 PASS（0 报错）**、Build `27252273` `v1` 方案 A 拦截与一键重开 **6/6 + 8/8 PASS（0 报错）**、8 语 UI 巡检 **13/13 PASS（0 报错）**。

## 2026-12-10 第 6 幕《大破连环马》重塑与真 Vulkan 全套验收（C3-6）

结合 ChatGPT Batch 2 协同评审完成战役重塑主线 **C3-6**（未动 `main`、未上传 Steam）：
- **第 6 幕《大破连环马》兵种克制与三态破链重塑**（[level4_lianhuanma_rts.gd](file:///d:/AI项目/水浒/开发工程/scripts/levels/level4_lianhuanma_rts.gd)、[run_official_restore_profile.gd](file:///d:/AI项目/水浒/开发工程/scripts/run_official_restore_profile.gd)、[run_campaign_level_state.gd](file:///d:/AI项目/水浒/开发工程/scripts/run_campaign_level_state.gd)、[run_level4_unit_contract.gd](file:///d:/AI项目/水浒/开发工程/scripts/run_level4_unit_contract.gd)、[run_unit_graph.gd](file:///d:/AI项目/水浒/开发工程/scripts/run_unit_graph.gd)、[run_unit_state.gd](file:///d:/AI项目/水浒/开发工程/scripts/run_unit_state.gd)）：
  - **连环马三态模型（防递归清屏与无限晕锁）**：① 未破链连环马享 `70%` 铁索高减伤（`LINK_SOURCE=4705`），纯步弓硬冲收效甚微；② 钩镰手/徐宁首次破链触发一次性 `22%` 直伤 + `2.2s` 翻马眩晕，并**非递归**连锁拽翻附近至多 2 匹未破链邻骑（各 `12%` 直伤 + `2.0s` 眩晕）；③ 破链后永久剥离 `LINK_SOURCE=4705` 且免疫二次百分比破阵爆发，由刀弓与英雄集火收割。
  - **兵种定位、快节奏波次与即时缴获**：`gou_lian` 回归 `1` 人口专克骑兵，0 秒即可破链；可选 400 HP 教场木桩合击激活全军钩镰破阵强化（平地单人可破且提升翻马伤害）与 `lhm_training` 印；新增 40s 韩滔率 4 护卫中路前锋试探、`90s/155s` 南北连环马（清完北路东推提前 12s 触发南路）、拆辎重营即时缴获 `+140金/+80木` 并断援（消除 `+45s` 干等）。
  - **正面决战取代绕南跑图**：移除 110s 投石车绕南按钮与脚本，大营前增设 2 座箭楼 + 天目将彭玘 + 呼延灼构成正面强攻防线；升 `LIAN_ID = "campaign_level4_v2"`（`level4_unit_graph_v2`/`level4_unit_state_v2`），将 `campaign_level4_v1` 登记入 `RETIRED_CAMPAIGN_PROFILES`。
- **全套实机验收全绿**：7 门外语补齐 87 条，**5,971/5,971（100.0%，`missing=0 extra=0 ph_mismatch=0 esc_nl=0`）**；`LevelState("level4")`（39 字段）与 `MissionState` PASS；4 路径与混编钩镰 vs 纯硬冲对照 **22/22 PASS**（混编钩镰击杀 `2/6` 完胜纯硬冲 `0/6`，4/4 演义印全通）；`campaign_controls` **32/32 PASS**；`1280×720` 真 Vulkan `v2` 两进程存读档（含教场强化/破链 3 骑/彭玘/擒韩滔/断粮恢复与 4/4 印落盘）**8/8 + 10/10 PASS（0 报错）**、Build `27252273` `v1` 方案 A 拦截与一键重开 **6/6 + 8/8 PASS（0 报错）**、8 语 UI 巡检 **13/13 PASS（0 报错）**。

## 2026-12-10 第 5 幕《三打祝家庄》重塑与真 Vulkan 全套验收（C3-5）

结合 ChatGPT Batch 2 协同评审完成战役重塑主线 **C3-5**（未动 `main`、未上传 Steam）：
- **第 5 幕《三打祝家庄》非对称攻城与真实守军调度重塑**（[level3_zhujiazhuang_rts.gd](file:///d:/AI项目/水浒/开发工程/scripts/levels/level3_zhujiazhuang_rts.gd)、[run_official_restore_profile.gd](file:///d:/AI项目/水浒/开发工程/scripts/run_official_restore_profile.gd)、[run_campaign_legacy_data.gd](file:///d:/AI项目/水浒/开发工程/scripts/run_campaign_legacy_data.gd)、[run_campaign_level_state.gd](file:///d:/AI项目/水浒/开发工程/scripts/run_campaign_level_state.gd)、[run_unit_graph.gd](file:///d:/AI项目/水浒/开发工程/scripts/run_unit_graph.gd)、[run_unit_state.gd](file:///d:/AI项目/水浒/开发工程/scripts/run_unit_state.gd)）：
  - **真实守军调度（零人造钥匙）**：采纳 ChatGPT 建议取消机械前置任务，偏门开局由栾廷玉与庄客弓手重兵镇守（侧门守军 HP `1010`）；正门持续施压 6 秒真实调走栾廷玉与大部偏门守军南下协防（偏门守军 HP 骤降至 `155`），创造可重复触发的 25 秒空虚窗，令孙立内应开偏门耗时减半（`5.0s → 2.5s`）。
  - **三名差异化原著大将与提速开局**：启用 `defs.gd` 祝龙（正门坚守 `580/24/92`）、祝彪（南营 65s 领队奇袭 `460/22/94`）、栾廷玉（偏门与内院机动预备队 `680/28/84`）配合扈三娘；压紧 `train_clock 90→35s`、`raid_clock 150→65s`，开局即备 6 兵先遣小队与宋江/林冲 1 级武技（`hero_start_rank=1`），直进战斗与瘦身任务栏。
  - **破营救人双序直结（零长途护送）**：牢院近身清敌即自动解救全部七位好汉，摧毁祝家庄大营且七人脱困（无论先后顺序）立即凯旋结算，彻底消除 1440px 伤员空跑与宋江打卡。升 `ZHU_ID = "campaign_level3_v4"`（`level3_unit_graph_v2`/`level3_unit_state_v2`），将 `campaign_level3_v3` 登记入 `RETIRED_CAMPAIGN_PROFILES` 与 `HISTORICAL`。
- **全套实机验收全绿**：7 门外语补齐 108 条，**5,884/5,884（100.0%，`missing=0 extra=0 ph_mismatch=0 esc_nl=0`）**；`LevelState("level3")`（53 字段）与 `MissionState` PASS；4 路径与佯攻调兵对照 **22/22 PASS**；`campaign_controls` **32/32 PASS**；`1280×720` 真 Vulkan `v4` 两进程存读档（含佯攻窗/三将/擒扈三娘恢复与 3/3 演义印落盘）**9/9 + 11/11 PASS（0 报错）**、Build `27252273` `v3` 方案 A 拦截与一键重开 **6/6 + 8/8 PASS（0 报错）**、8 语 UI 几何巡检 **13/13 PASS（0 报错）**。

## 2026-12-10 第 4 幕《江州劫法场》重塑与真 Vulkan 全套验收（C3-4）

结合 ChatGPT 协同评审完成战役重塑主线 **C3-4**（未动 `main`、未上传 Steam）：
- **第 4 幕《江州劫法场》玩法重塑**（[level2_jiangzhou_rts.gd](file:///d:/AI项目/水浒/开发工程/scripts/levels/level2_jiangzhou_rts.gd)、[run_official_restore_profile.gd](file:///d:/AI项目/水浒/开发工程/scripts/run_official_restore_profile.gd)、[run_campaign_legacy_data.gd](file:///d:/AI项目/水浒/开发工程/scripts/run_campaign_legacy_data.gd)、[run_campaign_level_state.gd](file:///d:/AI项目/水浒/开发工程/scripts/run_campaign_level_state.gd)、[run_unit_graph.gd](file:///d:/AI项目/水浒/开发工程/scripts/run_unit_graph.gd)、[run_unit_state.gd](file:///d:/AI项目/水浒/开发工程/scripts/run_unit_state.gd)、[campaign_environment.gd](file:///d:/AI项目/水浒/开发工程/scripts/campaign_environment.gd)、[run_map_state.gd](file:///d:/AI项目/水浒/开发工程/scripts/run_map_state.gd)、[menu.gd](file:///d:/AI项目/水浒/开发工程/scripts/menu.gd)）：
  - **朴实 1 级武技与地图硬伤修复**：`hero_start_rank=1` 全员开局可用 1 级主动技（解放晁盖 `chao_rally`），彻底剥离燕顺双虎/变身、张顺暗影、张横水镜分身与时停，改为朴实刀枪/战吼/渔网武技；西补给棚左移至 `(10,22)` 脱离 170px 禁领圈开局即取，南巷箭台移至 `(31,35)` 距燕顺出生 `244px`，广场 8 处围观人群外移至屋檐外缘消除穿蜡像人墙。
  - **双路真抉择与北门三波有限骑步追兵**：李逵与燕顺并行就位 `3.95s`（李逵排头起事触发双斧战意爆发）+ 平行解缚宋戴；北门改为三波有限预警追兵（每波 2 骑 2 刀 2 弓、严封 3 波/18 人上限，拦报信官差 `+12s`），其中西巷承受 2 倍追击压力（每波 4 人含全部骑兵直扑西巷）迫使精锐断后，南巷虽有马军与箭台但可避开北门主力并夺取南补给棚。
  - **抗软锁自动跟随与单码头自动凯旋**：宋江、戴宗移速由 `50→64` 且待令时自动跟随就近护卫（玩家手控优先）；白龙庙会合半径放宽至 `165px` 且张顺、张横就近待令时主动迎候；取消双人分点登船与收队审批流，改为共享宽口径江边码头安全区（`160px`）自动登船，在世具名好汉收齐即自动凯旋（同时保留 `jiang_depart` 允许随时开船）。升 `JIANG_ID = "campaign_level2_v3"` 并将 `campaign_level2_v2` 登记入 `RETIRED_CAMPAIGN_PROFILES` 与 `HISTORICAL`；同步放宽 `menu.gd` 非 `standalone` 源码模式载入超时避免开发态 6,646 文件哈希误杀。
- **全套实机验收全绿**：7 门外语补齐 100 条，**5,776/5,776（100.0%，`missing=0 extra=0 ph_mismatch=0 esc_nl=0`）**；`LevelState("level2")`（42 字段）与 `MissionState` PASS；4 路径与双路线/技能策略对照 **33/33 PASS**（技能流 `1013 HP / 9 杀` vs 站撸 `823 HP / 4 杀`，4/4 演义印全通）；`campaign_controls` **32/32 PASS**；`1280×720` 真 Vulkan `v3` 两进程存读档（含 Wave 2 12 追兵恢复与 4/4 印落盘）**8/8 + 11/11 PASS（0 报错）**、Build `27252273` `v2` 方案 A 拦截与一键重开 **6/6 + 8/8 PASS（0 报错）**、8 语 UI 几何巡检 **13/13 PASS（0 报错）**。

## 2026-12-10 第 3 幕《醉打蒋门神》重塑与真 Vulkan 全套验收（C3-3）

结合 ChatGPT 协同评审完成战役重塑主线 **C3-3**（未动 `main`、未上传 Steam）：
- **第 3 幕《醉打蒋门神》玩法重塑**（[level7_kuaihuolin_short.gd](file:///d:/AI项目/水浒/开发工程/scripts/levels/level7_kuaihuolin_short.gd)、[run_official_restore_profile.gd](file:///d:/AI项目/水浒/开发工程/scripts/run_official_restore_profile.gd)、[run_campaign_level_state.gd](file:///d:/AI项目/水浒/开发工程/scripts/run_campaign_level_state.gd)、[run_unit_graph.gd](file:///d:/AI项目/水浒/开发工程/scripts/run_unit_graph.gd)、[run_unit_state.gd](file:///d:/AI项目/水浒/开发工程/scripts/run_unit_state.gd)、[run_visual_graph.gd](file:///d:/AI项目/水浒/开发工程/scripts/run_visual_graph.gd)、[run_level7_visual_state.gd](file:///d:/AI项目/水浒/开发工程/scripts/run_level7_visual_state.gd)、[campaign_mission.gd](file:///d:/AI项目/水浒/开发工程/scripts/campaign_mission.gd)）：
  - **紧凑进店与互斥三稳态酒势**：保留 60×38 实景酒肆与支路，将起步前移至 `(14,19)`（4 家饮酒+挑衅 `16.8s`、零喝直冲 `11.0s`）；三家酒望改为互斥稳态增益（烈酒 `+20%` 攻 / 缓酒 `-20%` 受创 / 醒神酒 `-20%` 冷却提速，第四家续碗回血），彻底移除 `0.64` 随机抽风移速并修通 `drunk==0` 全流程。
  - **「闹酒店」四打手混战 + 施恩外围助威**：启用 `defs.gd` `jiang_thug` 落地 4 名蒋家打手店前清场，新增「施恩 · 递酒助威」（阵外回武松 55 血 + 4s 提速，14s 冷却，绝不抢主角戏份）。
  - **真走位反击 Boss 战 + 击败即胜**：实装安全落点「玉环步」46px 双侧择优滑步与累计位移判定，兑现「稳住酒势」回血 70 + 6s 真 `+20%` 攻；蒋门神护架 40% 减伤、`4.0s` 节拍与半血一次性二阶段连招（`0.85s`/`0.80s` 预警），躲招破架后「鸳鸯脚」打出 `+55/+75` 破招重创；制服即当场立誓退店还施恩直结（彻底砍除 27s 施恩跑图）。升 `KUAI_ID = "campaign_level7_v2"` 并将 `campaign_level7_v1` 登记入 `RETIRED_CAMPAIGN_PROFILES`。
- **全套实机验收全绿**：7 门外语补齐 96 条，**5,676/5,676（100.0%，`missing=0 extra=0 ph_mismatch=0 esc_nl=0`）**；`LevelState("level7")`（41 字段）与 `MissionState` PASS；4 路径与策略对照 **20/20 PASS**（躲招反击 **胜·余血 366.5 / 15.9s / 4 破招** vs 纯站撸 **败·0 HP**；4/4 演义印通过 `Intent.validate_result()`）；`campaign_controls` **32/32 PASS**；`1280×720` 真 Vulkan `v2` 两进程存读档（ROAD + SHOWDOWN 恢复、4/4 印落盘）**9/9 + 11/11 PASS（0 报错）**、Build `27252273` `v1` 方案 A 拦截与一键重开 **6/6 + 8/8 PASS（0 报错）**、8 语 UI 巡检 **13/13 PASS（0 报错）**。

## 2026-12-10 第 2 幕《智取生辰纲》重塑与真 Vulkan 全套验收（C3-2）

结合 ChatGPT 协同评审完成战役重塑主线 **C3-2**（未动 `main`、未上传 Steam）：
- **第 2 幕《智取生辰纲》玩法重塑**（[level1_huangnigang_short.gd](file:///d:/AI项目/水浒/开发工程/scripts/levels/level1_huangnigang_short.gd)、[run_official_restore_profile.gd](file:///d:/AI项目/水浒/开发工程/scripts/run_official_restore_profile.gd)、[run_campaign_level_state.gd](file:///d:/AI项目/水浒/开发工程/scripts/run_campaign_level_state.gd)、[run_unit_graph.gd](file:///d:/AI项目/水浒/开发工程/scripts/run_unit_graph.gd)、[run_unit_state.gd](file:///d:/AI项目/水浒/开发工程/scripts/run_unit_state.gd)、[campaign_mission.gd](file:///d:/AI项目/水浒/开发工程/scripts/campaign_mission.gd)）：
  - **砍除 40s 死等与近坡快节奏入场**：15 人押队紧贴冈顶东侧入场（约 `8.0s` 歇担并触发杨志盘问），盘问通过后白胜从东侧近坡 `(35,26)` 约 `6.0s` 挑酒落担，并新增 `campaign_briefing()` 与精简任务栏。
  - **三级疑心 + 吴用主动话术消疑**：实装 `0–39 镇定 / 40–79 起疑 / 80–100 盘查 4.5s 补救窗`（不再碰线瞬败），并新增「吴用 · 借话消疑」（立降 30 疑心并解除盘查临界，10s 冷却）与「选中 · 吴用与白胜」快捷编组；败露后平滑切入破局强夺。
  - **并行自动装运 + 38s 药效渐退软压迫**：下药麻倒 15 人后立即并行自动取车/弃枣装车/不可逆交付西冈口（彻底消除 21 次串行点旗），7 车交付点收拢至西冈口 `(5..7, 17..23)` 消除第 7 车撤离圈偏差；配 38s 药效倒计时（10s 预警，0s 杨志与 2 虞候 5 军汉挣扎醒转追击，不交火出冈仍保无伤印）。
  - **强夺线朴实兵器技能与数值校准**：校准阮小五（`235/20/90`）对齐阮氏三雄，恢复七星与杨志朴实近战 1 级主动技（含晁盖 `chao_rally`、刘唐与阮氏刀枪技，0 仙侠召唤），并补 `allows_checkpoint_save()` 必败保护；升 `HG_ID = "campaign_level1_v3"` 并将 `campaign_level1_v2` 登记入 `RETIRED_CAMPAIGN_PROFILES`。
- **全套实机验收全绿**：7 门外语补齐 97 条，**5,580/5,580（100.0%，`missing=0 extra=0 ph_mismatch=0 esc_nl=0`）**；`LevelState("level1")`（50 字段）与 `MissionState` PASS；4 路径与策略对照 **25/25 PASS**（智取 17.0s 并行全运 4/4 演义印且余 19.8s 药效；醒转追击无软锁通；强夺开技 `1329 HP / 13.0s` 胜站撸 `1262 HP / 15.0s`）；`campaign_controls` **32/32 PASS**；`1280×720` 真 Vulkan `v3` 两进程存读档与 4/4 演义印落盘 **8/8 + 10/10 PASS（0 报错）**、Build `27252273` `v2` 方案 A 拦截与一键重开 **6/6 + 8/8 PASS（0 报错）**、8 语简报与战斗 HUD 几何巡检 **13/13 PASS（0 报错）**。

## 2026-12-10 极简战前简报 + 第 1 幕《大闹野猪林》样板重塑与真 Vulkan 全套验收（C2）

完成战役重塑主线 **C2**（阶段 2 样板闭环，未动 `main`、未上传 Steam）：
- **极简一屏战前简报与「推荐下一幕」入口**（新增 [campaign_briefing.gd](file:///d:/AI项目/水浒/开发工程/scripts/campaign_briefing.gd)、[menu.gd](file:///d:/AI项目/水浒/开发工程/scripts/menu.gd)）：
  - 选关页新增「推荐下一幕」快捷入口与推荐幕卡片高亮（与 `ContinueFlow`「继续上次战斗」区分，保留 8 幕自由点选），移除选关文案中无意义的 Windows 分支。
  - 点击章节或推荐按钮弹出纯信息一屏战前简报：展示主角与搭档头像、核心技能速览（自动读取 `Defs.ABILITIES`）、核心目标、主要威胁与战机、战败条件、可选演义印完成状态，以及三档战役难度即时切换（持久化至 `campaign.cfg` `[pref]`）与 `Esc`/`Enter` 快捷键。未重塑章节自动由 `LevelBase` 字段兜底渲染。
- **第 1 幕《大闹野猪林》样板重塑**（[level6_yezhulin.gd](file:///d:/AI项目/水浒/开发工程/scripts/levels/level6_yezhulin.gd)、[run_official_restore_profile.gd](file:///d:/AI项目/水浒/开发工程/scripts/run_official_restore_profile.gd)、[run_campaign_level_state.gd](file:///d:/AI项目/水浒/开发工程/scripts/run_campaign_level_state.gd)、[run_campaign_progress_intent.gd](file:///d:/AI项目/水浒/开发工程/scripts/run_campaign_progress_intent.gd)、[run_unit_graph.gd](file:///d:/AI项目/水浒/开发工程/scripts/run_unit_graph.gd)、[run_unit_state.gd](file:///d:/AI项目/水浒/开发工程/scripts/run_unit_state.gd)、[campaign_mission.gd](file:///d:/AI项目/水浒/开发工程/scripts/campaign_mission.gd)）：
  - **快节奏开局与真地形潜行**：`auto_start_after_intro()` 直进战斗、精简 2 句开场与瘦身任务栏；押送队由 `(37,20)` 直赴大松树 `(27,20)`（约 7.5–12s 触战），松林/芦丛真实缩减侦测半径至 `82px`（空地 `155px`），配中途董超回头警戒圈。
  - **恢复双雄完整四技能与留命真抉择**：恢复鲁智深完整 `Q/W/E/R` 技能组，拦棍触发 2 名陆谦眼线与董超/薛霸混战；董超、薛霸移除不可击杀锁，打至 `≤45%` 血量即弃械求饶并自动令鲁智深停手（留命获「留董超薛霸性命」演义印，刻意追斩则真死失印且零软锁）；清场后自动解缚，林冲转为完整四技能可操作英雄加入作战。
  - **林道破伏 + 双路突围直结**：中段伏兵（刀盾/弓手/伏兵队长）清场奖励双雄 `+25%` 气血；西口提供「正路破陆谦暗卡（可由林冲 R 点将单挑并获演义印）」与「南林小道绕行（仅 2 名巡哨）」双路线，双雄抵达西林口 `(4,20)` 立即胜利结算，彻底砍除瘸腿护送空走与强制歇脚。
  - **方案 A 存档升级与实测顺带修复**：升 `YEZHU_ID = "campaign_level6_v2"`（`level6_unit_graph_v2`/`level6_unit_state_v2`、演义契约 v3），将 `campaign_level6_v1` 注册进 `RETIRED_CAMPAIGN_PROFILES`；真 Vulkan 存读档实测顺带发现并修复两处隐藏缺陷——`campaign_mission.gd` 将 `_recheck_active` 移出 `_panel` 元数据（消除 `PRESENTATION_UNKNOWN_METADATA` 拦存）及 `run_slot_store.gd` `_validate_json_document()` 在 `SceneryJSON.normalize_json()` 前为已登记退休章节路由完整校验与 `CAMPAIGN_REWORK_SLOT_OBSOLETE` 返回。
- **8 语词典与全套真 Vulkan 验收全绿**：
  - 7 门外语补齐 95 条新增文案，`manage_locales.py status` 7/7 **5,483/5,483（100.0%，`missing=0 extra=0 ph_mismatch=0 esc_nl=0`）**。
  - `LevelState.audit_declarations("level6")`（29 字段）与 `MissionState.audit_declarations()`（45 字段）全过；第 1 幕 4 路径防软锁与策略对照 **28/28 PASS**（双雄开技能 vs 站撸留血 `860 vs 624`）；`campaign_controls_regression_qa` **32/32 PASS**。
  - `1280×720` 真 Vulkan Forward+：`campaign_level6_v2` 两进程存读档（Act 2 恢复、+24 tick、通关并落盘 3/3 演义印）**8/8 + 13/13 PASS（0 报错）**；Build `27252273` `campaign_level6_v1` 旧槽方案 A 拦截、保留 `campaign.cfg` 通关与演义印及「重新出征本幕」直达新版第 1 幕 **8/8 + 10/10 PASS（0 报错）**，`classic30` 两进程存读档与 Build `27252273` `SaveVersion.resolve()` 全绿；8 语选关/简报/第 1 幕战斗 HUD 几何巡检 **66/66 PASS（0 报错、0 越界、0 字面 `\n`）**。

## 2026-12-10 战役重塑阶段 1 底座止血、三档难度、幂等任务栏与方案 A 落地（C1-A + C1-B）

完成战役重塑主线 **C1-A** 与 **C1-B**（0 新增 `CampaignMission`/`HUD`/`Store.OPTIONS` 存档破坏性字段，未动 `main`、未上传 Steam）：
- **P0 跨关硬伤止血（C1-A）**：
  - [unit.gd](file:///d:/AI项目/水浒/开发工程/scripts/unit.gd)：修复 `can_learn()` 将单技能英雄唯一技能误判为 6 级大招的缺陷（解放晁盖等 1 级学技，同时保留 4 技能英雄 6 级解锁大招）；资源枯竭重寻传入自身引用以避险。
  - [battle.gd](file:///d:/AI项目/水浒/开发工程/scripts/battle.gd) & `level3/4/5/8`：新增 `_resource_safe_for_auto()` 过滤未探索迷雾与敌军火力圈内资源点，接入 `nearest_free_gold()`、`nearest_resource()` 与 `_eco_workers()`，并补齐经济关开局伐木安全兜底（大名府 6/6 与高太尉 4/4 开局农民 0 送死）。
  - `level1`–`level6` & [campaign.gd](file:///d:/AI项目/水浒/开发工程/scripts/campaign.gd)：清理非触摸交互的 `OS.get_name() == "Windows"` 玩法门控，使各平台战役行为一致。
- **战役基础设施与方案 A 落地（C1-B）**：
  - [campaign.gd](file:///d:/AI项目/水浒/开发工程/scripts/campaign.gd)、[level_base.gd](file:///d:/AI项目/水浒/开发工程/scripts/level_base.gd)、[battle.gd](file:///d:/AI项目/水浒/开发工程/scripts/battle.gd)：新增 `campaign_difficulty`（`easy` 0.78× 血/0.80× 攻、`normal` 1.0×、`hard` 1.25× 血/1.20× 攻），持久化于 `campaign.cfg` `[pref]` 且绝不污染 `Store.OPTIONS` 与据守战/1v1；修复 `_on_intro_done()` 中 `auto_start_after_intro()` 误覆盖战役任务栏的问题，并于单位阵亡/剧情结算后触发 `mission.recheck_state()`。
  - [campaign_mission.gd](file:///d:/AI项目/水浒/开发工程/scripts/campaign_mission.gd) & [run_campaign_mission_state.gd](file:///d:/AI项目/水浒/开发工程/scripts/run_campaign_mission_state.gd)：0 新增实例字段落地 `recheck_state()` 幂等防软锁重检、`set_action_parallel()` 多单位并发交互与 `compact_mission_panel()` 精简任务栏模式。
  - [hud.gd](file:///d:/AI项目/水浒/开发工程/scripts/hud.gd)：战败结算页新增「降低难度重试」按钮（困难→普通→简单，简单/胜利/据守战自动隐藏）。
  - [run_official_restore_profile.gd](file:///d:/AI项目/水浒/开发工程/scripts/run_official_restore_profile.gd)、[run_slot_store.gd](file:///d:/AI项目/水浒/开发工程/scripts/run_slot_store.gd)、[continue_flow.gd](file:///d:/AI项目/水浒/开发工程/scripts/continue_flow.gd)、[menu.gd](file:///d:/AI项目/水浒/开发工程/scripts/menu.gd)：落地**方案 A** `RETIRED_CAMPAIGN_PROFILES` 注册表、`CAMPAIGN_REWORK_SLOT_OBSOLETE` 清晰提示与「重新出征本幕」直达按钮，并补齐 `allows_checkpoint_save()` 必败检查点保护。
- **8 语词典与回归全绿**：7 门外语补齐 7 条新增文案，`tools/manage_locales.py status` 7/7 **5,388/5,388（100.0%，`missing=0 extra=0 ph_mismatch=0 esc_nl=0`）**；`MissionState` 与全 8 关 `LevelState.audit_declarations()`、阶段 1 专项 36/36、`campaign_controls_regression_qa` 32/32、`combat_controls_regression_qa` 95/95、`rts_hud_snapshot_qa` 38/38、`rts_foundation_regression_qa` 47/47、`rts_economy_rules_qa` 66/66、`input_controls_regression_qa` 122/122 与 `steam_presence_regression_qa` 115/115 全部通过。

## 2026-12-10 八幕战役重塑总计划落盘与队列切换（C0）

完成全八幕源码级体验审计并整合用户已拍板蓝图，正式将后续主线写入仓库文档（未动 `main`、未上传 Steam）：
- 新增 [CAMPAIGN_REWORK_PLAN_20261210.md](CAMPAIGN_REWORK_PLAN_20261210.md)，合并 5 条已锁定原则（先里后外 1→8 幕、冻结永久数值成长、优先复用 `defs.gd` 现成大将、方案 A 旧中途档处理、零外部真人试玩依赖）与八幕逐关源码体检改造清单。
- 将 [NIGHTLY_QUEUE.md](NIGHTLY_QUEUE.md) 归档 N1–N7 维护队列，切换为 `C0 → C5` 战役重塑执行队列，并同步 `docs/README.md`、`docs/DEVELOPMENT_PLAN.md`、`docs/PROJECT_STATUS.md` 与 `docs/SOURCE_SETUP.md`。

## 2026-12-10 Build 27250046/27252273 SPLIT_ID 纠偏、27 进程旧档兼容 270/270 与候选导出全绿（N7，长测待静默窗口）

推进队列 **N7**（未动 `main`、未上传 Steam），在实机运行已发布 Steam Build `27252273` EXE 落盘旧档时**发现并修复一处严重线上升版旧档兼容缺陷**，并完成 27 进程旧档闭环与新版冻结导出全套探针／冒烟：
- **发现并修复 Build `27250046` 与 `27252273` 的 `SPLIT_ID` 哈希格式缺陷**（[run_campaign_save_version.gd](file:///d:/AI项目/水浒/开发工程/scripts/run_campaign_save_version.gd)，提交 `d1b3810c`）：此前登记 `BUILD_27250046_SPLIT_ID`（`3e95335b...`）与发布记录中的 `27252273` `SPLIT_ID`（`0b922e2c...`）误按 `sha256("<exe_sha>:<pck_sha>")` 计算，而 `scripts/run_content_identity.gd` 运行时实际写入 `sha256("liangshan-windows-split-v1\n<exe_sha>\n<pck_sha>")`，导致从 Build `27250046` 或 `27252273` 升版的玩家旧档会触发 `WORLD_CORE_IDENTITY` 拒载。现已修正为实机真值：
  - `BUILD_27250046_SPLIT_ID` = `668232f6fe90baa9f2e9b61fdbb42581be101c495105332bbccb309a4cfe0046`
  - `BUILD_27252273_SPLIT_ID` = `997c5dd1cd9e67312f09d3ff1e8b9ad9f6830639d33f295f60b1ffa272c1abef`
- **Build `27252273` 9 模式 27 进程全绿闭环 + Build `27250046` 实机抽检**：使用 SteamCMD 隔离正式版 `D:\CodexTemp\lsh_steam_dl_27252273\install\LiangshanHeroes.exe`（`1280×720` Vulkan Forward+、`STEAM_DISABLED=1`、隔离档案）经菜单与暂停「保存并退出游戏」落盘 `level1`–`level8` 与 `classic30` 共 9 份首代旧档，再由 `d1b3810c` 经 18 个独立 Vulkan 进程逐一完成续玩恢复、Build `27252273` 身份与 `legacy=true` 校验、推进 `+24` 物理 tick、再存二代槽位与独立进程复读 `+24` tick，**9/9 模式、27/27 进程、270/270 检查项全绿 PASS（0 报错）**，结构化收据存至 `qa/battle_entry_timing_20261116/windows_build_27252273_compat_d1b3810c.json`；同步实机 2 进程验证 `D:\CodexTemp\lsh_steam_dl_27250046\install\LiangshanHeroes.exe` `level1` 恢复通过（`B27250046_OK=true`、`legacy=true`、`P1_RC=0`/`P2_RC=0`）。
- **新版冻结 `Windows Steam Split` 候选导出与全套包内验证**（隔离目录 `D:\CodexTemp\lsh_win_candidate_n7`，验证后已清理，工作区 0 未跟踪 `.import` 残留）：基于 `d1b3810c` 冻结 6,646 个运行时源文件，完成 `IMPORT_RC=0`（102.8s，3 地表 + 7 头像 Windows 压缩验证）、`EXPORT_RC=0`（82.7s）；`content_version` `source-v1:f80a7d14d4d5ce6ae49b72de35283576cc1795133972cc6076f4047ced542f6c`（7,177 文件 / 2,230,271,701 B），真实 `SPLIT_ID` `89183f236cb2c9fc339631dc352b65183475879585daae979a826d9679631ad0`；`LiangshanHeroes.exe`（`104,886,784` B SHA-256 `d172e407132282594f00322cf2fb648c43eeb408ab48d7d600f8b2c151e284a4`）、`LiangshanHeroes.pck`（`1,755,534,704` B SHA-256 `2e47afee58ca437eb565c18e0c185e813d09cade24a88076cf2c9f0b29103ee5`）；[steam_package_probe.gd](file:///d:/AI项目/水浒/开发工程/tools/steam_package_probe.gd) **1,742/1,742 PASS**，原生 3 DLL `exe_smoke` 实载哈希全过，`1280×720` Vulkan 离线冒烟 `VULKAN_SMOKE_RC=0`（10.18s，0 报错）。
- **独占 600 秒长测受宿主机并发阻塞（如实留证）**：在 0 并发起步窗口（空闲内存 `10.26 / 10.20 GB`）连续执行 2 轮 `tools/run_campaign_mode_soak.ps1`，第 1 轮稳定完成 7 次切换（`P95 14.175–14.354 ms`、0 警告、100% 释放），第 2 轮稳定完成 **6 个完整分钟 / 17 次切换**（`P95 14.070–14.306 ms`、`P99 14.390–15.642 ms`、0 警告、100% 释放），但两轮均在中途遭遇宿主机他项目（`盲盒` 与 `修仙分身`）持续自动拉起 Godot 进程引发磁盘/CPU 竞争，使源码态 6,646 文件哈希超过 `BATTLE_LOADING_TIMEOUT_MSEC=25s` 超时退出。按队列红线未强杀他项目进程且保留 2 轮原始证据（`D:\CodexTemp\shuihu_n7_soak_20261210\out`、`D:\CodexTemp\shuihu_n7_soak_20261210_run2\out`），待连续 10 分钟静默窗口单独补跑即可闭环 N7。

## 2026-12-09 140 敌群交战物理热路径零字段／零存档变动优化（N6）

完成队列 **N6**，在 0 新增 `Battle`/`Unit`/`GameMap`/`Level` 实例字段、0 玩法数值与存档格式改动的硬约束下，针对 140 敌群（166 总单位）交战剖析结果（基线 `unit_phys` 占 45.9%、`separation` 占 28.8%、`grid` 占 10.8%、`automicro`/`aura`/`Battle._process` 合计占 14.5%）落地 4 项比特级等价热路径优化（未动 `main`、未上传 Steam）：
- **群体分离平坦网格化**（[crowd_separation.gd](file:///d:/AI项目/水浒/开发工程/scripts/crowd_separation.gd)）：单移动配置场景按活跃桶边界建紧凑平坦整数数组 `flat_max`（`PackedInt64Array`）+ `flat_arrs`（范围 ≤ 8,192 格，超范围无缝回退字典），消除 3×3 内循环约 1,350 次/帧 `Vector2i` 字典哈希；以 `nav_x0`/`nav_y0` 标量数组替代 150 个 `Rect2` 分配与 `is_finite()`/`has_point()` 调用，并内联 `is_holding_ground()` 与单次 `indexes.get()` 查询。
- **地形移速查表与线段直通**（[game_map.gd](file:///d:/AI项目/水浒/开发工程/scripts/game_map.gd)）：新增 `const _SPEED_LIANG`/`_SPEED_GUAN` 64 位浮点数组（与 `INFO` `sl`/`sg` 逐项一致），消除每名移动单位每帧 `speed_mult_at()` → `t_world()` → `INFO[t]["sl"/"sg"]` 多层函数与字典查找；`_segment_open()` 射线步进内直调已验 `nav.is_point_solid` 并以精确 `0.03125` 替代 `/ 32`。
- **空间网格、阻挡、光环与托管扫描收紧**（[battle.gd](file:///d:/AI项目/水浒/开发工程/scripts/battle.gd)）：`_grid_build()` 对无高度场地图直算 `GameMap.ISO * upos` 且全循环静态类型化 `Unit` 访问；`can_unit_step()`、`_aura_pass()`、`_foe_within()` 在稀疏阵营桶（桶数 < 查询窗口格数）改走直接键过滤免除 3×3/7×7 字典空查与 `units_near()` 临时数组分配；`_auto_micro_pass()` 合并全托管双遍历并将 `frame_mod != ai_tick_phase` 提前至开销较大的任务/队列检查前；`Battle._process()` 以短路 `_has_alive_enemy()` 替代每渲染帧 `enemies_alive()` 全表计数；`_all_heroes_managed()`、`_summon_hunt_pass()`、`_hover_kind_at()`、`_nearest_foe_*()` 与 `_focus_target()` 统一类型化与平方距离筛选。
- **单位物理与朝向热路径减负**（[unit.gd](file:///d:/AI项目/水浒/开发工程/scripts/unit.gd)）：`_physics_process()` 仅在存在 `story_assist_partner`/`story_assist_owner` 时执行双节点重绘校验（免除普通单位每帧冗余 `_gameplay_rng_fault()` + 双 `is_instance_valid()`）；`_phys_body()` 单次缓存 `real_battle` 并跳过已归零计时器写回；`_follow_path()` 缓存 `path_size`/`cur_pos`；`_face_dir()` 内联四象限朝向判定并复用 `sdx = d.x - d.y`。
- **同机对照与比特级等价／回归全绿**：
  - 交错 3+3 轮真 Vulkan `1280×720` 对照（同机 vs `HEAD d4549ddd`，确定性 RNG 种子 + 同步弹道）：`march_140` 总耗时中位 `5094.8 → 4619.0 us/f`（**`-9.3%`**，静载对照 `4868.0 → 4021.8 us/f` **`-17.4%`**；`sep -10.4%`、`automicro -16.8%`、`aura -12.3%`、`unit -11.3%`），`clash_140` 总耗时中位 `5455.4 → 4827.7 us/f`（**`-11.5%`**，静载对照 `5999.9 → 4827.7 us/f` **`-19.5%`**；`sep -10.2%`、`automicro -17.1%`、`aura -15.5%`、`unit -14.4%`、`bproc -18.4%`），全部 6 轮 `march_140`（`a6c40aa78e7ca392`）与 `clash_140`（`e18dc66351f8bbe3`）状态摘要 100% 一致。
  - 420 帧完整战斗确定性比对 `det_equiv`（含全 15 地形 `speed_mult_at`、`can_unit_step` 与第 60/180/240/360/420 帧全体单位状态）7/7 SHA-256 比特级全同（`BIT_EXACT_MATCH=True`）；冻结回归 `crowd_buffer_qa.gd` **105/105 PASS**（82,872 位置校验 / 444 步）、`segment_navigation_qa.gd` **58/58 PASS**（81,000 次比对，`0.416×`）、`enemy_candidates_qa.gd` **PASS**、`combat_controls_regression_qa.gd` **95/95 PASS**、`rts_hud_snapshot_qa.gd` **38/38 PASS**；`level5`（含高度场）两进程真 Vulkan `1280×720` `ContinueFlow` 存读档 `+24` 物理帧闭环 `P1_RC=0`/`P2_RC=0`（0 报错）。

## 2026-12-09 剩余 7 幕战役 8 语真 Vulkan UI 干涉巡检、230 处转义换行与非简中悬浮条存档修复（N5）

完成队列 **N5**，在 `1280×720` 真 Vulkan Forward+ 隔离环境下对第 1、3、4、5、6、7、8 关共 7 幕战役 × 8 门语言（总计 **808 屏**，覆盖全部开场对白页、备战、战斗 HUD、展开任务栏及 48 项真实关卡快捷按钮、信息抽屉、建筑命令卡、祝家庄 9 态补员提示、暂停菜单及胜负结算页）完成全量几何与视觉巡检并落地修复（0 新增实例字段、0 存档格式变动，未动 `main`、未上传 Steam）：
- **修复 4 门新增语种 230 处字面 `\n` 缺陷与门禁加固**（`assets/localization/{ko,ru,de,es}.json`、[manage_locales.py](file:///d:/AI项目/水浒/开发工程/tools/manage_locales.py)）：修复 `ko`（77）、`ru`（34）、`de`（40）、`es`（79）词典中多行条目误存双反斜杠字面 `\n` 导致胜负结算页、技能悬浮说明与战败指引直接渲染 `\n` 字符的问题，并精简西语备战横幅文案避免 3 行截断；在 `tools/manage_locales.py status` 新增 `esc_nl` 严格门禁。
- **修复战斗 HUD、任务按钮与补员提示 5 处布局干涉**（[hud.gd](file:///d:/AI项目/水浒/开发工程/scripts/hud.gd)、[campaign_mission.gd](file:///d:/AI项目/水浒/开发工程/scripts/campaign_mission.gd)、[zhujiazhuang_recovery_hint.gd](file:///d:/AI项目/水浒/开发工程/scripts/zhujiazhuang_recovery_hint.gd)）：
  1. 为 `_res_idle` 设置紧凑无上下边距 `StyleBoxEmpty`，宽语桌面资源栏自适应 `16px` 字号与 `12px` 间距，`_layout_hero_bar()` 动态按 `_res_bar` 实际底缘留白且在闲置按钮显隐变化时联动刷新，根除经济关资源栏与 F1 英雄头像 `9px` 重叠及俄/德/西语顶栏截断。
  2. 为 `CampaignMission.add_level_button()` 补齐 `AUTOWRAP_WORD_SMART`，使 40–42 字符宽语关卡按钮在任务栏内自然折行无水平裁切。
  3. 将 `_layout_desktop_hero()` 无队列时的非英雄窄窗阈值由 `1400px` 放宽至 `1150px`（保持 `960×540` 紧凑模式与 `1920×1080` 宽屏队列行为不变），并新增 `_fit_info_name_font()` 按实际宽度自适应缩放单体名称字号，消除 `1280×720` 下西/俄/德/英语长建筑名截断与建筑命令卡底部半裁。
  4. 修复 `_update_intro_skip_button()` 中 `_intro_btn.reparent()` 触发 `tree_exiting` 丢失 `Localize` 绑定的边界；为 `ZhujiazhuangRecoveryHint` 补齐 `_ready()` 初始宽度与 `message.custom_minimum_size.x` 消除首帧竖向拉高。
- **顺带修复非简中语种带战报悬浮条存档被拦截缺陷**（[run_hud_messages_state.gd](file:///d:/AI项目/水浒/开发工程/scripts/run_hud_messages_state.gd)）：`capture()` 校验 `InfoToast/Text` 时此前仅比对中文源键导致 7 门非简中语种在消息悬浮条显示期内执行「保存并退出」被误拒（`HUD_TOAST_TEXT`）；现兼容 `Localize.current_text()` 渲染译文比对，保持原存档结构与篡改拦截不变。
- **实机复验全绿**：`python tools/manage_locales.py status` 7/7 语种 **5,381/5,381（100.0%，`missing=0 extra=0 ph_mismatch=0 esc_nl=0`）**；重跑 7 关 × 8 语 **808/808 屏真 Vulkan 复验 0 重叠、0 文本溢出、0 视口越界、0 字面 `\n`** 并抽检渲染截图；第三章《三打祝家庄》西语两进程真 Vulkan 存读档与 6 语实时切换闭环 `P1_RC=0` / `P2_RC=0`（0 报错）。临时巡检目录已清理。

## 2026-12-09 Steam Windows 正式版 Build 27252273（60 枚重绘成就图标入包 + Build 27250046 兼容）上线与四语公告回读

在用户明确授权（“github合并整理一下，文档更新下，推送到steam把”）后，登记 Build `27250046` 存档兼容身份（`bc2e91ed`，无头解析 `CAMPAIGN_OK=true LEGACY=true CLASSIC_OK=true`），完成 `main` 快进合并及 Steam Windows 正式版 **Build `27252273`** 全流程发布与回读：
- **冻结构建与全套包内验证**（隔离目录 `D:\CodexTemp\lsh_steam_release_20261209_r2`）：官方 7 文件 `Windows Steam Split` 导出 `import`/`gen_identity`/`export` 全退出 `0`、`steam_package_probe.gd` **1,742/1,742 PASS**、`exe_smoke`（3 枚原生 DLL 实载核验）与 `1280×720` Vulkan 离线冒烟均 `0` 报错，工作区 0 残留；`content_version` 为 `source-v1:71327419c3dc4228b1eaae8c80d277d745dcdebcd6092836812d53d7fbc1822e`，`SPLIT_ID` 为 `0b922e2c737469171847460ad4997b791edb15011717f3e8ce65085f3fdebd59`（`LiangshanHeroes.exe` `104,886,784` B SHA-256 `d172e407132282594f00322cf2fb648c43eeb408ab48d7d600f8b2c151e284a4`；`LiangshanHeroes.pck` `1,755,524,384` B SHA-256 `5a224ff71e616ceaeee91115b95012db00c6a49bada1b18d39db0b74e58cec08`）。
- **SteamPipe 预览、增量上传与 `default` 上线**：显式 7 文件 VDF Preview（`PREVIEW_RC=0`）逐项核对 7/7 根文件字节数与 SHA-1 完全匹配后增量上传（仅变更 `LiangshanHeroes.pck` 8.38 MB / 11 块），取得 **BuildID `27252273`**、Windows Depot `5088121` **ManifestID `7010446725003913873`**（回滚基线 Build `27250046` / Manifest `2135818665228629938`）；经 Steamworks 网页变更预览与手机 Steam Guard 批准切换 `default`，Steamworks 构建页与 SteamCMD `app_info_print` 双双回读确认 `default/public = 27252273`（未改动 `macos` 与 `steam-integration`）。
- **服务端全新下载与离线冒烟**：SteamCMD 隔离下载 `5088120`（`D:\CodexTemp\lsh_steam_dl_27252273`，`DL_RC=0`），`appmanifest` 回读 `27252273` / `7010446725003913873`，7/7 文件字节数与 SHA-256 与冻结发布包完全一致，下载版 `LiangshanHeroes.exe` 隔离离线 `1280×720` Vulkan 冒烟通过（`DL_SMOKE_RC=0`，9.39s，0 报错；本机 Steam 客户端下载与真人试玩另计）。
- **四语补丁说明公开回读**：发布「小型更新/补丁说明」并关联 Build `27252273`（Event ID `708916870625886245`），已逐页打开 `https://store.steampowered.com/news/app/5088120/view/708916870625886245` 的 `?l=schinese`、`?l=tchinese`、`?l=english`、`?l=japanese`，确认四语标题、副标题与正文全部渲染完整。

## 2026-12-09 重绘全部 30 项成就图标（60 张 256×256 北宋金漆水墨徽章）并发布至 Steamworks

按用户要求替换原有的极简线框成就图标，为全部 30 项成就逐一重绘独立的北宋水墨金漆绘徽章（30 张彩色解锁版 + 30 张暗玄铁灰锁定版，共 60 张 `256×256` RGBA PNG），并同步更新 Steamworks 与项目仓库（未改动玩法逻辑与构建分支）：
- **成套视觉设计**：八幕通关徽章各自绘制章节标志性战场景观（生辰纲黄泥冈车队、江州双斧破栅、祝家庄撞车破门、钩镰枪断连环马、梁山火船破高俅、野猪林禅杖断枷、快活林酒坛酒旗、大名府元宵烽火）；八幕演义印统一采用朱砂金漆圆印配各章高浮雕金纹；双终极成就（八幕功成／忠义全书）、据守 30/60 波及 10 项战绩里程碑按青铜 → 精银 → 御金逐级递进，全部 0 文字、0 乱码、外框齐平。
- **Steamworks 批量上传与发布（`stats` Rev 3）**：在 `批量导入/导出` 取消自动灰化并一次性上传全部 60 张 `<API_NAME>_ACHIEVED.png` / `_UNACHIEVED.png`（60/60 成功，0 报错），发布至 Steamworks（0 待发布差异），并于 `https://steamcommunity.com/id/gaojing666/achievements/5088120` 实机截图回读确认 5 项已解锁与 25 项未解锁新图标均已线上生效。
- **项目内图标同步**：同步替换 `assets/ui/achievements/ach_*.png`（全部 60 张均校验 `256×256 RGBA` 且 Godot 无头加载全过，后续下一次发版时自动随包进入游戏内成就面板）。

## 2026-12-09 Steamworks 8 语成就、Rich Presence 与商店页信息补全并公开发布

按用户要求为已上线的 8 语正式版（Build `27250046`）补齐 Steamworks 商店信息、30 项成就与好友状态本地化，全部公开发布并完成公开页面回读（未改动游戏二进制与构建分支）：
- **Steamworks 30 项成就补齐至 8 语（`stats` Rev 2 / `common` Rev 9）**：在成就后台开启全部 8 门语言（`english`、`schinese`、`tchinese`、`japanese`、`koreana`、`russian`、`german`、`spanish`），导出官方 CSV 模板并以游戏内 8 语词典（与 `SteamPanels._achievement_display` 同源）填满全部 30 项成就 × 8 语共 480 条名称与说明后批量导入，核验 **8/8 语种均为 `60 / 60`**。
- **Steamworks Rich Presence 扩展至 8 语（`localization` Rev 3）**：上传 8 语 `rich_presence.vdf`（映射 `english`/`schinese`/`tchinese`/`japanese`/`koreana`/`russian`/`german`/`spanish` 至 `%status_en%`…`%status_es%`），核验 8 门语言全部生效并与 `scripts/steam_presence.gd` 一致；已同批公开发布 Steamworks 技术配置（0 待发布差异）。
- **Steam 商店页 8 语支持与全量文案发布（Store Rev 10）**：在商店页基本信息中为 `koreana`、`russian`、`german`、`spanish` 补勾「界面」支持（共 8 语）；修正英文版过时的「仅支持简体中文」提示，并在原始 BBCode 模式下补全 `tchinese`、`japanese`、`koreana`、`russian`、`german`、`spanish` 全部 6 门语言的「概述（≤ 300 字符）」与「关于此游戏」；公开发布后逐页回读 `https://store.steampowered.com/app/5088120/` 的 `?l=english`/`korean`/`russian`/`german`/`spanish`/`japanese`/`tchinese`，确认 8 语支持表与各语言简介/正文均已线上生效。

## 2026-12-09 Steam Windows 正式版 Build 27250046（8 语大版本）发布上线与四语补丁说明回读

在用户明确授权（“授权合并 main 并发布这版 8 语 Steam 更新”）后，完成 `main` 快进合并（`48d0a2c2`）与 Steam Windows 正式版 **Build `27250046`** 全流程发布与回读：
- **冻结构建与全套包内验证**（隔离目录 `D:\CodexTemp\lsh_steam_release_20261209`）：官方 7 文件 `Windows Steam Split` 导出 `import`/`gen_identity`/`export` 全退出 `0`、`steam_package_probe.gd` **1,742/1,742 PASS**（8 语清单与 7×5,381 词典全包）、`exe_smoke`（3 枚原生 DLL 实载哈希核验）与 `1280×720` Vulkan 离线冒烟均 `0` 报错，工作区 0 残留；`content_version` 为 `source-v1:a72548fe50fc8e9fdf19d3c8c24475ba6e674622f72b6fb511340879364ca25e`，`SPLIT_ID` 为 `3e95335b84223765be47719be1e732e405f47eaa774cc42e84a159f2d7d9cd99`（`LiangshanHeroes.exe` `104,886,784` B SHA-256 `d172e407132282594f00322cf2fb648c43eeb408ab48d7d600f8b2c151e284a4`；`LiangshanHeroes.pck` `1,752,007,744` B SHA-256 `e3ae15bc76c327acd72d92171896aea4ab88e5c259cde5f77893a39d008daada`）。
- **SteamPipe 预览、增量上传与 `default` 上线**：显式 7 文件 VDF Preview（`PREVIEW_RC=0`）逐项核对 7/7 根文件字节数与 SHA-1 完全匹配后增量上传（仅变更 `LiangshanHeroes.pck` 14.18 MB / 18 块），取得 **BuildID `27250046`**、Windows Depot `5088121` **ManifestID `2135818665228629938`**（回滚基线 Build `27231033` / Manifest `8676499768117947517`）；经 Steamworks 网页变更预览与手机 Steam Guard 批准切换 `default`，Steamworks 构建页与 SteamCMD `app_info_print` 双双回读确认 `default/public = 27250046`（未改动 `macos` 与 `steam-integration`）。
- **服务端全新下载与离线冒烟**：SteamCMD 隔离下载 `5088120`（`D:\CodexTemp\lsh_steam_dl_27250046`，`DL_RC=0`），`appmanifest` 回读 `27250046` / `2135818665228629938`，7/7 文件字节数与 SHA-256 与冻结发布包完全一致，下载版 `LiangshanHeroes.exe` 隔离离线 `1280×720` Vulkan 冒烟通过（`DL_SMOKE_RC=0`，8.82s，0 报错；本机 Steam 客户端下载与真人试玩另计）。
- **四语补丁说明公开回读**：发布「小型更新/补丁说明」并关联 Build `27250046`（Event ID `708916870625886232`），已逐页打开 `https://store.steampowered.com/news/app/5088120/view/708916870625886232` 的 `?l=schinese`、`?l=tchinese`、`?l=english`、`?l=japanese`，确认四语标题、副标题与正文全部渲染完整。

## 2026-12-09 8 语新版独占 600 秒六入口 Vulkan Forward+ 长测全绿通过（N4）

在宿主机空闲窗口（起步可用内存 `8.95 GB`，0 并发 Godot/游戏进程，隔离 `APPDATA`/`LOCALAPPDATA`/`TEMP`/`TMP`、`STEAM_DISABLED=1`，NVIDIA GeForce RTX 4060 Laptop GPU / Vulkan `1.4.357`，未动 `main`、未上传 Steam）完成当前 8 语分支的独占 **600 秒六入口 Vulkan Forward+ 长测**全绿验收（`tools/run_campaign_mode_soak.ps1`）：
- **正式全绿收据（第 2 轮，`D:\CodexTemp\shuihu_n4_soak_20261209_run2\out\campaign_mode_soak.json`）**：实跑 `604.826` 秒、10 个完整分钟、**37 次进出**（战役 `level1` → 竞技场 → 遭遇战 → AI 对战 → 自定义据守 → 战役 `level5`），全部场景与关键节点 100% 释放，**退出码 `0`、0 警告、0 孤儿节点**、`campaign.cfg` 字节未变；各完整分钟最高 **P95／P99 为 `14.223 / 14.594 ms`**（门槛 `16.7 / 33.3 ms`，峰值 DrawCall `1,420`，最差单帧 `387.957 ms`）；热基线后 `working_set_bytes` `+25.4 MiB`、`private_bytes` `+29.3 MiB`、`godot_static_bytes` `+0.3 MiB`、`render_texture_bytes` `-0.7 MiB`、`render_buffer_bytes` `-1.3 MiB`、`render_video_bytes` `-2.0 MiB`、`object_count` `-11`、`resource_count` `+2`、`node_count` `0`，全项 `recovery_passed=true`、`monotonic_growth_detected=false`（`acceptance_eligible: true`, `runtime_checks_passed: true`, `passed: true`, `failures: []`；不代表真人首玩节奏或平衡结论）。
- **首轮实况如实保留**：第 1 轮（`D:\CodexTemp\shuihu_n4_soak_20261209_run1`）实跑 `610.870` 秒、36 次进出、P95／P99 `14.211 / 14.597 ms`、`runtime_checks_passed: true`、`failures: []`，但引擎退出瞬时输出偶发 `WARNING: ObjectDB instances leaked at exit` 未作放行收据；3 轮 `--verbose` 短程复现（最高 130.88 秒 / 8 次切换）及第 2 轮完整 600 秒长测均 0 泄漏、0 警告。
- **8 语版本技术发布门槛全部达成**：结合 N1（8 语好友状态 115/115）、N2（Build `27231033` 27 进程旧档兼容 261/261）与 N3（Windows Split 冻结导出 + 包内探针 1,742/1,742 + 离线冒烟），当前 `codex/sync-20260905-stable` 已具备完整技术发布放行收据，待用户明确授权后再执行 `main` 合并与 Steam 发布。

## 2026-12-09 8 语新版 Windows 候选包导出、包内探针与离线 Vulkan 冒烟（N3）

在隔离目录 `D:\CodexTemp\lsh_win_candidate_n3` 基于冻结构建流程（`Windows Steam Split` 预设，因本机 `git sparse-checkout` 排除 `tools/contracts/`，沿用 `build_steam_candidate.py` 同款白名单、Windows 贴图/头像重导入、`gen_build_identity.gd` 与 `steam_candidate_verification.py` 校验链路）完成 `5813247f` 8 语 Windows 候选包导出与实机冒烟（`STEAM_DISABLED=1`、隔离 `APPDATA`/`LOCALAPPDATA`/`TEMP`/`TMP`，未动 `main`、未上传 Steam，验证后已清理临时目录）：
- **冻结导出与工作区洁净度**：`import`（84.72s）、`gen_identity`（27.05s）、`export`（105.74s）全部退出码 `0`、0 报错（`EXPORT_RC=0`），工作区新增未跟踪 `.import` 及文件残留为 **0**；生成 `content_version` `source-v1:a63a6dda1c9d9dad75d5c6a67343470a80d1aeeea5e2d0aa93755247f51bfaf4`、`SPLIT_ID` `45c7248767b6478f50dadb25d7881072d85bc0fa53cfc8dc797491eb90086c37`。
- **7 文件产物清单与哈希（未入库）**：`LiangshanHeroes.exe`（`104,886,784` 字节，SHA-256 `d172e407132282594f00322cf2fb648c43eeb408ab48d7d600f8b2c151e284a4`）、`LiangshanHeroes.pck`（`1,752,045,440` 字节，SHA-256 `05ac72699478f2e3cd797ec72c35ed0c0ec5cde34666c05fb84b38699004dd68`）、`libgodotsteam.windows.template_release.x86_64.dll`（`3,961,344` 字节，SHA-256 `b7a6316bb866691d01d311e181b76b0fe0c38602913725d1589083bee1db7f26`）、`steam_api64.dll`（`319,128` 字节，SHA-256 `8de54d32508e216c9135b8bf025749243d44e404c1c22a8e5fe35acecabe7a9c`）、`steam_stats_reader.dll`（`393,728` 字节，SHA-256 `5a79a77b5b6e2cff21b285c785118352805a09d91876f89276af119ee1702517`）及两份许可证文件。
- **包内探针与双模态离线冒烟**：[steam_package_probe.gd](file:///d:/AI项目/水浒/开发工程/tools/steam_package_probe.gd) 核验 **1,742/1,742 PASS**（`manifest.json` SHA-256 `3678c93284035c970d567122ee088b650036bd3a8e971209c1cceac4cb7fc5e4`，`zh_CN`/`zh_TW`/`en`/`ja`/`ko`/`ru`/`de`/`es` 8 语完整切换，7 门外部词典各 `5,381/5,381` 且 `mismatch_count=0`，109 传记与章节引用、172 打包脚本与字体全部通过）；无头原生加载冒烟（`EXE_SMOKE_RC=0`，核验 3 枚原生 DLL 实载哈希一致）与 `1280×720` Vulkan `1.4.357` Forward+ 隔离离线窗口启动冒烟（`VULKAN_SMOKE_RC=0`，7.06s）均 **0 报错**。

## 2026-12-09 Steam Windows 正式版 Build 27231033 27 进程全模式旧档兼容闭环复验（N2）

使用 SteamCMD 隔离下载的线上正式版 Build `27231033`（`LiangshanHeroes.exe` SHA-256 `d172e407132282594f00322cf2fb648c43eeb408ab48d7d600f8b2c151e284a4`、`LiangshanHeroes.pck` SHA-256 `af4046427f298840047b715822948af83ae6f232a4761acf336ffaf34b6ae5a3`）与当前 8 语候选（`41fe5ace`），在 `STEAM_DISABLED=1`、独立隔离 `APPDATA`/`LOCALAPPDATA`/`TEMP`/`TMP` 及 `1280×720` Vulkan Forward+ 下完成 **9/9 模式（`level1`–`level8` + `classic30`）、27 个独立进程**的旧档兼容闭环复验（未动 `main`、未上传 Steam）：
- **进程组 1（9 个正式版 Build `27231033` 进程）**：逐一由正常主菜单进入八幕战役与 30 波经典驻守，推进开场并开战后经暂停菜单「保存并退出游戏」落盘首代槽位与本地生命周期记录（9/9 退出码 `0`），核验 `BUILD_27231033_CONTENT`（`source-v1:54763f0c19cc5720380b8cb6b0566cec9c0fe60231d330f714d6b7839e25eab3`）与 `BUILD_27231033_SPLIT_ID`（`004471a89ec9fb8af8c1b94f019311b9375a7823cadb5bf778a7001a3798f239`）。
- **进程组 2 & 3（18 个当前候选独立 Vulkan 进程）**：逐模式校验首代槽位 SHA-256、`ContinueFlow.request_continue()` 恢复、Build `27231033` 原始 `content_version`/`engine_binary_sha256` 保留、上下文与非空单位数量（`4`–`69` 单位）、解除暂停并实帧推进（`_ai_tick_frame` 各推进 `+24` tick）、再保存为二代槽位并由第 3 进程独立重读验证；**9/9 模式、261/261 检查项全绿 PASS**，0 脚本/引擎报错。结构化收据保存于 [windows_build_27231033_compat_41fe5ace.json](file:///d:/AI项目/水浒/开发工程/qa/battle_entry_timing_20261116/windows_build_27231033_compat_41fe5ace.json)。

## 2026-12-09 8 语 Steam 好友状态收尾、Build 27231033 旧档身份登记与夜间队列建立

完成 8 语 Steam 好友状态与 Build `27231033` 旧档身份登记收尾，并建立夜间自动推进队列（0 新增实例字段、未动 `main`、未上传 Steam）：
- **8 语好友状态与 Build 27231033 登记**：[steam_presence.gd](file:///d:/AI项目/水浒/开发工程/scripts/steam_presence.gd) 补齐 `ko`/`ru`/`de`/`es` 好友状态词条并支持从 `Localize.PackLoader.dictionary_for()` 读取惰性语言包标题；[steam_presence_regression_qa.gd](file:///d:/AI项目/水浒/开发工程/tools/steam_presence_regression_qa.gd) 升级至 8 语单语包校验；[run_campaign_save_version.gd](file:///d:/AI项目/水浒/开发工程/scripts/run_campaign_save_version.gd) 登记 Steam Windows 正式版 Build `27231033` 的 `BUILD_27231033_CONTENT` 与 `BUILD_27231033_SPLIT_ID`（覆盖八章与经典 30 波）。
- **验证脚本 8 语与稀疏检出适配**：同步修复 [verify_platform_exports.py](file:///d:/AI项目/水浒/开发工程/tools/verify_platform_exports.py)（替换已移除的 `catalog.json` 为 `manifest.json` + 7 门语言包）与 [run_rts_refinement_qa.py](file:///d:/AI项目/水浒/开发工程/tools/run_rts_refinement_qa.py)（在 `git sparse-checkout` 排除 `tools/contracts/` 时回退读取 `HEAD` 受控合同并保持同源 SHA 校验）；新增夜间任务队列 [NIGHTLY_QUEUE.md](file:///d:/AI项目/水浒/开发工程/docs/NIGHTLY_QUEUE.md)。
- **隔离实机验证**：`python tools/manage_locales.py status` 7/7 语种 **5,381/5,381（100.0%）**；私有隔离快照（`STEAM_DISABLED=1`、`CAMPAIGN_QA=1`）运行 `steam_presence_regression_qa.gd` **115/115 PASS**（`source_drift: []`、`checkout_drift: []`；注：同批附带运行的旧套件 `steam_cloud_regression_qa.gd` 因未适配新增的 `run_campaign_progress_gate.gd` 门禁返回未通过，与本轮 8 语好友状态无关）。

## 2026-12-08 全工程 UI 一致性收口（8 语宽版布局／标点 + 色板与返回规范）

围绕「UI 一致性」完成八语跨语言适配与跨界面视觉／返回规范收口（保持现有图标风格、0 新增实例字段、0 存档变更，未动 `main`、未上传 Steam）：
- **统一 8 语宽版布局与句末标点**：在 [localization.gd](file:///d:/AI项目/水浒/开发工程/scripts/localization.gd) 新增 `is_wide_locale()`（`en/ru/de/es` 等字母语系）与 `sentence_period()`（`zh_CN/zh_TW/ja` 用 `。`，其余用 `.`），替换 [campaign_mission.gd](file:///d:/AI项目/水浒/开发工程/scripts/campaign_mission.gd)、[codex.gd](file:///d:/AI项目/水浒/开发工程/scripts/codex.gd)、[hud.gd](file:///d:/AI项目/水浒/开发工程/scripts/hud.gd)、[zhujiazhuang_recovery_hint.gd](file:///d:/AI项目/水浒/开发工程/scripts/zhujiazhuang_recovery_hint.gd) 与 [steam_panels.gd](file:///d:/AI项目/水浒/开发工程/scripts/steam_panels.gd) 全部 5 处 `locale == "en"` 硬编码。
- **跨界面色板、间距与返回规范统一**：
  - [menu.gd](file:///d:/AI项目/水浒/开发工程/scripts/menu.gd)：子浮层背景统一 `UITheme.INK`、左上角返回按钮放开自动宽避免宽语裁切、清理驻守／1v1／更新页旧蓝灰文字色至 `UITheme` 暖纸色板、优化八幕战役卡片字号与边距（宽体欧语标题 `20px`）。
  - [settings_panel.gd](file:///d:/AI项目/水浒/开发工程/scripts/settings_panel.gd)：新增左上 `←  返回 (Esc)`（保留底部 `←  返回（保存）` 兼容既有 QA）、语言标签升级为 `Language / 语言 / 言語 / 언어`、固定 760px 宽与 220px 自动换行标签列消除切语跳动、为分段单选按钮补充左右 `10px` 内边距修复俄／德语宽词贴边。
  - [steam_panels.gd](file:///d:/AI项目/水浒/开发工程/scripts/steam_panels.gd)：显式应用 `UITheme.shared()`、`UITheme.INK`、`UITheme.PAPER_DARK`，补齐 `Esc` 关闭与 `←  返回 (Esc)` 按钮并改传源键支持实时切语。
  - [editor.gd](file:///d:/AI项目/水浒/开发工程/scripts/editor.gd)、[scenario_editor.gd](file:///d:/AI项目/水浒/开发工程/scripts/scenario_editor.gd)：顶栏返回按钮与图鉴统一为 `返回主菜单`。
- **隔离实机验证**：`manage_locales.py status` 7/7 100%；`1280×720` 真 Vulkan 多界面一致性专项 **25/25 PASS、20 屏 0 文本／视口溢出**（覆盖战役选关、驻守、设置、成就、图鉴、双编辑器），并复跑战斗 HUD／暂停菜单四语 8 屏 **0 重叠、0 溢出**。

## 2026-12-08 新增四语（韩／俄／德／西）真 Vulkan 1280×720 UI 干涉专项审计与修复

针对新增的 `ko`、`ru`、`de`、`es` 4 门语言，在 `1280×720` 真 Vulkan Forward+ 环境下逐屏渲染并审计主菜单、八幕战役选关、第二章实机战斗 HUD（含任务卡／英雄栏／资源条／提示栏／底栏）与暂停菜单共 16 屏（未动 `main`、未上传 Steam）：
- **发现并修复 3 处实机 UI 问题**：
  1. [menu.gd](file:///d:/AI项目/水浒/开发工程/scripts/menu.gd#L446-L447)：右上角全屏按钮缺少 `grow_horizontal = Control.GROW_DIRECTION_BEGIN`，导致西语 `⛶ Pantalla completa` 越出 `1280px` 右缘 `6px`；补齐后自动左向扩展并保持 `16px` 右边距。
  2. [ru.json](file:///d:/AI项目/水浒/开发工程/assets/localization/ru.json) 与 [de.json](file:///d:/AI项目/水浒/开发工程/assets/localization/de.json)：战斗 HUD 右下紧凑信息开关按钮在俄／德语下文本贴边（仅 `1px` 内边距）；分别精简为 `▲ Инфо`／`▼ Скрыть` 与 `▲ Infos`／`▼ Infos`。
  3. [de.json](file:///d:/AI项目/水浒/开发工程/assets/localization/de.json)：德语第二章标题 `Der Raub der Geburtstagsgeschenke` 在 `212px` 战役卡片内出现词中硬断行；调整为更地道简练的 `Der Raub des Tributzugs`。
- **修复后复验**：`tools/manage_locales.py status` 7/7 全部 `5,381/5,381 (100.0%)`；16 屏真 Vulkan 几何报告 `overlaps: []`、`text_overflows: []`、`vp_overflows: []` 全部清零，实机截图复看 `menu_es.png`、`campaign_de.png`、`hud_l2_ru.png` 均无重叠、无裁切。

## 2026-12-08 扩展韩语、俄语、德语、西班牙语 4 门全量语言包（支持 8 语）

基于新上线的清单驱动单语扁平词典架构，一次性扩展 4 门 Steam 策略高需求语种（未动 `main`、未上传 Steam）：
- **字形前置核验**：实测 `NotoSansCJK-Regular.ttc` 对韩文（`variation_face_index=1`）、俄语完整西里尔字母表及德／西语变音符号全部 **0 缺失**，无需额外打包字体。
- **4 门全量语言包落地**：通过并发分片翻译与逐条占位符／段落数严格校验，生成 [ko.json](file:///d:/AI项目/水浒/开发工程/assets/localization/ko.json)（926 KB）、[ru.json](file:///d:/AI项目/水浒/开发工程/assets/localization/ru.json)（1.25 MB）、[de.json](file:///d:/AI项目/水浒/开发工程/assets/localization/de.json)（944 KB）、[es.json](file:///d:/AI项目/水浒/开发工程/assets/localization/es.json)（933 KB），每门 5,381 条、0 英语回退；同步启用至 `assets/localization/manifest.json` 并更新 `tools/build_steam_candidate.py` 白名单。
- **修复查表优先级**（[localization.gd](file:///d:/AI项目/水浒/开发工程/scripts/localization.gd)）：`Localize.text()` 优先查 `_active_dict[source]` 再走 `_display_sources` 反向映射，修复跨语种译文与源键碰撞问题。
- **全量验证**：`tools/manage_locales.py status` 7/7 外部语种全部 **5,381/5,381（100.0%，0 缺失，0 占位符错配）**；Godot 8 语运行时专项 **55/55 PASS**（`QA8_RC=0`，含 109 人物传记段落一致、系统语言自动识别、8 语下拉框、8 语固定短语与云档校验）。

## 2026-12-08 多语言系统改造为清单驱动单语扁平词典（惰性加载 + 工具门禁）

将多语言底层从单文件嵌套 `catalog.json` 迁移为「`manifest.json` + 单语扁平 JSON 词典 + 惰性加载」模式（未动 `main`、未上传 Steam）：
- **词典拆分**：将 `assets/localization/catalog.json`（5,381 条）无损拆分为 `assets/localization/manifest.json`、`zh_TW.json`、`en.json`、`ja.json` 并附 `assets/localization/README.md`，移除旧 `catalog.json` 消除双份漂移。
- **运行时改造**：新增 `scripts/locale_pack_loader.gd`（支持 `reload_manifest`、惰性 JSON 解析、`fallback` 回退、`_char_map` 逐字转换与 `register_runtime_pack`）；升级 `scripts/localization.gd` 保持全部现有接口、`_bindings` 存档纯净度与 `TranslationServer` 同步，并将 `create_selector()`、`normalize_locale()`、`validate_cloud_text()` 改为清单驱动；同步更新 `scripts/run_campaign_presentation_state.gd`（`is_supported_locale`）与 `scripts/ui_theme.gd`（新增韩语 `ko` 字体面索引 `1`）。
- **工具与打包适配**：新增 `tools/manage_locales.py`（`status` 覆盖率与 `%s`/`%d` 占位符一致性门禁、`export --lang <xx>` 增量模板导出）；更新 `export_presets.cfg`（`assets/localization/*.json`）、`tools/build_steam_candidate.py` 与 `tools/steam_package_probe.gd`。
- **隔离实机验证**：`manage_locales.py status` 三语 **5,381/5,381（100.0%，0 缺失，0 占位符错误）**；Godot 多语言字典专项 **38/38 PASS**（`GODOT_QA_RC=0`，核验启动不加载未用词典、四语实时切换、动态韩语包回退英语与字体面切换）；`level1` Build `26921663` 真 Vulkan 两进程旧档闭环 **29/29 PASS**。

## 2026-12-08 Steam Windows 正式版 Build 27231033 发布上线与四语补丁说明回读

在用户明确授权后，完成 `main` 合并与 Steam Windows 正式版 Build `27231033` 全流程上线：
- **包内探针捕获并修复 22 条本地化键名**（提交 `e9202c68`）：官方 7 文件 `Windows Steam Split` 构建在 `steam_package_probe.gd`（1196/1197）捕获 `packed complete catalog translations: zh_TW` 失败，定位为此前新增的 22 条 HUD 与第二章词条误用了连字符 `zh-CN`/`zh-TW`；修正为标准下划线 `zh_CN`/`zh_TW` 后重跑构建，**1197/1197 PASS** 且 `exe_smoke` 三枚原生 DLL 实载核验全部通过。
- **SteamPipe 预览、增量上传与 `default` 上线**：显式 7 文件 VDF 预览（`PREVIEW_RC=0`）逐项核对根文件名、字节数与 SHA-1 全部一致；增量上传仅传输 `LiangshanHeroes.pck` 10.21 MB（13 块），生成 **BuildID `27231033`**、Windows Depot `5088121` **ManifestID `8676499768117947517`**（回滚基线 Build `26921663`）；经 Steamworks 网页变更预览与手机验证器确认切换至 `default`，Steamworks 构建页与 SteamCMD `app_info_print` 双双回读确认 `public/default = 27231033`。
- **服务端全新下载核验**：SteamCMD 隔离下载 `5088120`（`DL_RC=0`），7/7 文件字节数与 SHA-256 逐项匹配，下载版 `LiangshanHeroes.exe` 隔离离线 Vulkan 启动冒烟通过（`DL_SMOKE_RC=0`，`0` 报错；本机 Steam 客户端下载与真人试玩另计）。
- **四语补丁说明公开回读**：创建并发布「小型更新/补丁说明」（Event ID `680768739393670674`，关联 Build `27231033`），已逐页打开 `https://store.steampowered.com/news/app/5088120/view/680768739393670674` 的 `?l=schinese`、`?l=tchinese`、`?l=english`、`?l=japanese`，确认四语标题、副标题与正文全部渲染完整。

## 2026-12-08 候选 a84843b2 Windows 导出、离线冒烟与独占 600 秒长测全绿通过

在宿主机空闲窗口（起步空闲内存 `12.27 GB`，0 并发 Godot/游戏进程）基于 `a84843b2` 完成两项发布前收尾验收（未动 `main`、未上传 Steam）：
- **Windows Desktop 候选导出与离线冒烟**：导出 `LiangshanHeroes.exe`（`1,422,412,168` 字节，SHA-256 `C759242CC60841F4E5657A3499204D42428CD843265EAB132119986B242B3A69`，`EXPORT_RC=0`，因 `level7` 的 10 份 `.png.import` 已入库，导出后工作区零未跟踪残留）；隔离 `APPDATA` + `STEAM_DISABLED=1` 下 Vulkan Forward+ 离线启动冒烟 `EXE_SMOKE_RC=0`、`0` 报错。
- **独占 600 秒六入口 Vulkan Forward+ 长测全绿通过**（`tools/run_campaign_mode_soak.ps1`，`1280×720`，隔离档案 + `STEAM_DISABLED=1`，NVIDIA GeForce RTX 4060 Laptop GPU / Vulkan `1.4.357`）：
  - 实跑 `613.558` 秒，完成 **38 次场景进出**（战役 `level1` → 竞技场 → 遭遇战 → AI 对战 → 自定义据守 → 战役 `level5`），全部场景/HUD/单位节点 100% 释放，退出码 `0`，0 警告，0 孤儿节点，`campaign.cfg` 字节未变。
  - 各完整分钟最高 **P95／P99：`14.165 / 14.486 ms`**（远低于 `16.7 / 33.3 ms` 门槛）；热基线后 `render_texture_bytes` `-0.7 MiB`、`render_buffer_bytes` `-1.3 MiB`、`render_video_bytes` `-1.0 MiB`、`object_count` `-11`、`resource_count` `+2`、`node_count` `0`，全部指标 `recovery_passed=true`、`monotonic_growth_detected=false`（`acceptance_eligible: true`, `passed: true`, `failures: []`；不代表真人首玩节奏或平衡结论）。

## 2026-12-08 Steam 正式版 Build 26921663 旧档兼容登记与 27 进程闭环复验

完成线上正式版 Build `26921663` 的旧档兼容白名单登记与全模式隔离 Vulkan 实机复验（未动 `main`、未上传 Steam）：
- **兼容白名单登记**（[run_campaign_save_version.gd](file:///d:/AI项目/水浒/开发工程/scripts/run_campaign_save_version.gd)）：核验 Steam 安装目录 `LiangshanHeroes.exe`（SHA-256 `d172e407132282594f00322cf2fb648c43eeb408ab48d7d600f8b2c151e284a4`）与 `LiangshanHeroes.pck`（SHA-256 `17c4e36e768ba8f5657d254439a584e9db174a258630a6d1f47c352c642e8a4a`），提取并登记 `BUILD_26921663_CONTENT`（`source-v1:4355ff18cda6015c7338bedc95986e9550fa9636f240eb187bef75fbc6030765`）与 `BUILD_26921663_SPLIT_ID`（`fd0f6d20bb7768861df0fc45cc29a342e6e1df005e317f2234f2db57fd65dce1`），同步加入 `APPROVED_WINDOWS_ORIGINS` 与 `classic_from_release`。
- **补齐 `level7` 缺失的 10 份 `.png.import`**：首轮源码树复验在 `level7` 捕获 `SCENERY_FIXED_STATE_CHANGED`（`section: "map_display"`），根因为 `assets/campaign/environment/level7/` 下 10 张 PNG（`roadside_tavern_a..d.png`、`stall_*.png`）未入库 `.png.import` 导致源码树回退加载与正式包 `CompressedTexture2D` 不一致；执行 `Godot --headless --import` 补齐并入库后 `level7` 立即全绿。
- **27 进程全模式闭环验收（`STEAM_DISABLED=1`、隔离 `APPDATA`/`LOCALAPPDATA`/`TEMP`/`TMP`）**：
  - 进程组 1（9 个正式版 Build `26921663` 进程）：从正常主菜单逐一进入 `level1`–`level8` 与 `classic30`，跳过对话/开战后经暂停菜单「保存并退出游戏」落盘首代槽位与账本（9/9 退出码 `0`）。
  - 进程组 2 & 3（18 个当前候选独立 Vulkan 进程）：逐模式校验首代槽位 SHA-256、`ContinueFlow.request_continue()` 恢复、Build `26921663` 原始 `content_version`/`engine_binary_sha256` 保留、单位非空与 `_ai_tick_frame` 实帧推进、再保存为二代槽位，并由独立进程重读二代槽位验证通过。总计 **9/9 模式、261/261 检查项 PASS**（0 脚本报错）。
- **后续**：因本轮更新了 `run_campaign_save_version.gd`，发布前需重新导出 Windows 成品包，并在宿主机空闲窗口补跑完整 600 秒六入口全绿长测。

## 2026-12-08 候选 2e63a14e Windows 导出、离线冒烟与宿主机竞争下长测实况记录

在隔离目录完成 `2e63a14e` 的 Windows Desktop 正式导出与隔离离线启动冒烟（未动 `main`、未上传 Steam，已清理导出在 `assets/campaign/environment/level7/` 生成的 10 个未跟踪 `.png.import` 残留）：
- **Windows 候选包回执**：`LiangshanHeroes.exe`（`1,422,412,712` 字节，SHA-256 `B14F3131EABB057E9F4F178E6FEEA82DEBB44FC4B5764946A10015DB37B4D14F`，`EXPORT_RC=0`），隔离 Vulkan Forward+ 离线启动冒烟退出码 `0`（`EXE_SMOKE_RC=0`）。
- **源码树 600 秒六入口长测实况（如实保留，未作正式放行收据）**：受宿主机常驻高内存后台（`jkchess_hd` ~4.3 GB、`gold_alert` 两个 Python 进程 ~5.0 GB）造成的内存/磁盘 I/O 竞争影响，三轮源码树 600 秒长测均在中途触发 `menu.gd` 25 秒散文件 SHA-256 校验超时（`BATTLE_LOADING_TIMEOUT_MSEC`，源码模式 `prewarm=false` 每次进场重扫散文件，而导出成品走 `prewarm=true`）。其中第 2 轮（起步空闲内存 `5.65 GB`）前 6 分钟完成 **3 个完整六入口循环 + 第 4 轮第 1 关（共 19 次完整进出）**，全部 19 次场景/HUD/单位节点 100% 释放、0 警告、0 报错，第 1–6 分钟 P95／P99 稳定在 **`14.097–14.172 / 14.340–14.988 ms`**，工作集持平在 `1,214.6–1,215.3 MiB`，于第 7 分钟第 20 次切图 `building:arena` 超时中止。待宿主机高负载进程空闲后，再复跑独占 600 秒全绿长测及 Build `26921663` 旧档兼容验收。

## 2026-12-04 第二章江州劫法场起事快捷按钮与 HUD 悬浮提示细节打磨

继续打磨具体关卡微操手感与核心 HUD 交互提示（0 新增 `Battle`／`Unit`／`Level` 实例字段，完全兼容既有存档）：
- **第二章《江州劫法场》起事阶段快捷入口**（[level2_jiangzhou_rts.gd](file:///d:/AI项目/水浒/开发工程/scripts/levels/level2_jiangzhou_rts.gd) & [campaign_mission.gd](file:///d:/AI项目/水浒/开发工程/scripts/campaign_mission.gd)）：新增「选中 · 李逵与燕顺」（`jiang_select_ambush`，已登记至 `CampaignMission.LEVEL_BUTTON_IDS["level2"]`）。仅在开战后且尚未起事前显示，点击选中二人并将镜头定位至尚未就位者，不自动下令移动；按西街／南巷就位进度给出对应状态反馈，起事后自动隐藏。
- **HUD 资源条／小地图／选区图标提示打磨**（[hud.gd](file:///d:/AI项目/水浒/开发工程/scripts/hud.gd)）：为 `_res_label()` 补齐 `MOUSE_FILTER_PASS` 使资源条悬浮提示生效；为黄金、木材、闲置喽啰（标注快捷键 `.`）与小地图（标注左键定位／右键行军攻击）绑定四语 `tooltip_text`；为 `UnitIcon` 单体补齐实时生命值（`%s · 生命 %d/%d`）、为叠堆图标补齐点击筛选提示（`%s ×%d · 点击仅选此类`）。在 [catalog.json](file:///d:/AI项目/水浒/开发工程/assets/localization/catalog.json) 补齐 13 条简中／繁中／英语／日语词条（保持 CRLF）。
- **隔离实机验证（RTX 4060 · Vulkan Forward+ · `STEAM_DISABLED=1` · 隔离 `APPDATA`，未导出新成品包、未动 `main`、未上传 Steam）**：
  - 第二章与 HUD 微交互专项（含 `LevelState.audit_declarations("level2")`、四语切换、纯选人不自动移动、两路进度反馈、起事自动收起、`UnitIcon` 血量/叠堆提示）：**40/40 PASS**。
  - 第二章真实 Vulkan 两进程存读档闭环：进程 1 正常菜单进场、选中劫场双雄后 `ContinueFlow.request_save_exit(b)` 落盘退出（`L2_SAVE_RC=0`）；进程 2 独立重启 `ContinueFlow.request_continue(menu)` 恢复后按钮、资源/小地图提示、进度反馈与起事收起 **9/9 PASS**（`L2_RESTORE_RC=0`，0 泄漏）。
  - 既有优化等价性回归 **24/24 PASS**；HUD 打磨专项回归 **34/34 PASS**。

## 2026-12-04 交战物理热路径优化（群体分离／索敌／寻路网格）

继续针对 126 单位高密度交战的三大物理热点做零字段、零玩法变动的底层优化（0 新增 `Battle`／`Unit`／`Level` 实例字段，存档兼容）：
- [crowd_separation.gd](file:///d:/AI项目/水浒/开发工程/scripts/crowd_separation.gd)：新增单运动态（全陆军）快路径，跳过每格 `groups` 字典与 `PackedInt32Array` 转换；将 `is_noncombat` 压入 `flags` 位标志（`NONCOMBAT := 32`）消除内层对象属性读取；外提格长倒数与 `floori`。
- [unit.gd](file:///d:/AI项目/水浒/开发工程/scripts/unit.gd)：去除 `_physics_process()` 入口重复的 `_gameplay_rng_fault()` 调用；对无技能槽单位跳过 `_tick_ability_slots()`，对无花荣锁定的单位跳过 `hua_lock_active()`；在真实 `Battle` 上为 `target_visible_to`、`enemy_candidates_near` 与 `can_unit_step` 走直接调用/无雾短路，并在 `_acquire()` 中先做距方剔除再查 `get_meta` 与视野。
- [battle.gd](file:///d:/AI项目/水浒/开发工程/scripts/battle.gd) & [game_map.gd](file:///d:/AI项目/水浒/开发工程/scripts/game_map.gd)：`units_near`、`enemy_candidates_near`、`can_unit_step` 与 `_segment_open` 改用预计算倒数与 `ceili`/`floori`，减少除法与重复键查表。
- **隔离实机验证（RTX 4060 · Vulkan Forward+ · `STEAM_DISABLED=1` · 隔离 `APPDATA`）**：
  - 126 单位压测按未改动基线（`aura + automicro`）归一化对照：`separation` 降约 **6.6%**、`grid` 降约 **6.0%**、总物理耗时降约 **3.2%**。
  - 优化等价性回归 **24/24 PASS**；HUD 打磨专项回归 **34/34 PASS**。
  - 第 8 关真实 Vulkan 两进程存读档：进程 1 成功写入存档槽（`ok: true`, `generation: 1`, `file_sha256` 已落盘），进程 2 独立启动恢复 **14/14 PASS**（`RESTORE_RC=0`）。

## 2026-12-04 本体 HUD 逐帧性能打磨与英雄头像栏悬浮提示／复活倒计时优化

围绕本地本体性能长尾与桌面微操体验完成一轮低风险打磨（不新增 `Battle` / `Unit` / `Level` 实例字段，不改动存档结构与玩法数值）：
- **HUD 逐帧热点收敛**：新增 `Battle.hero_roster_matches_keys()` 零分配快路径与 `Battle.hero_revive_left()` 辅助方法，`Battle.hero_roster_slots()` 仅在存在阵亡英雄时扫描非空训练队列；`HUD._refresh_hero_bar()`、`HUD._rebuild_command_card_for()` 与 `_eject_float` 去除逐帧数组/字符串分配并复用 `active_unit()`；`HUD._refresh_resource_values()` 合并两次全单位扫描为单遍并改用缓存 + `Localize.bind_text()`（消除 4 Hz 闭包分配）；`UnitIcon`、`SkillButton`、`CmdButton`、`HeroSlotButton`、`TouchChip` 按 10–20 Hz 节流重绘并仅在尺寸/光标变化时写入，同时保留触屏长按即时响应；`Minimap._draw()` 将视口中心查询提至循环外。同机 Vulkan Forward+ 146 单位剖析下，`HUD._process()` 从 **181–210 us 降至 28.0 us（-85%～-87%）**，`Battle._process()` 稳定在 **71.0 us**。
- **英雄头像栏体验打磨**：为 `HeroChip` 新增桌面悬浮提示卡（显示英雄名、热键、生命值、等级、驻军／托管／阵亡／祭坛复活剩余秒数与交互提示，切回保存屏障时由 `_release_run_pointer_state()` 自动收起）；阵亡英雄在聚义厅／祭坛排队复活时，头像框转为暖金描边并实时显示「复活 %ds」倒计时。在 `assets/localization/catalog.json` 补齐 9 条四语词条（简中／繁中／英语／日语，保持原 CRLF 格式）。
- **隔离实机验证（全部 `STEAM_DISABLED=1`、隔离 `APPDATA`，未导出新成品包、未动 `main`、未上传 Steam）**：
  - HUD 打磨专项验证 **34/34 PASS**（四语切换、存活／驻军／托管／阵亡／复活中悬浮提示、快路径命中与阵亡失效、资源条单遍与语言切换、命令卡零分配快路径）。
  - 优化等价性回归 **24/24 PASS**。
  - 第 8 关真实 Vulkan Forward+ 两进程存读档闭环 **`SAVE_RC=0` / `RESTORE_RC=0`、14/14 PASS**（0 `UNKNOWN_LOCALIZATION_FIELD`、0 `HUD_*` 异常）。
  - 独占 95 秒六入口 Vulkan Forward+ 短程诊断（实跑 `98.699` 秒、7 次进出覆盖全部 6 个入口、`runtime_checks_passed: true`、`failures: []`）：完整分钟 **P95／P99 为 14.072／14.283 ms**、最差单帧 `140.569 ms`、0 孤儿节点，热基线后显存 `-2.0 MiB`、`object_count` `-11`、`node_count` `0`（属短程诊断，正式发布前仍需重新导出成品并跑完整 600 秒长测）。

## 2026-12-04 候选 d5e8675d 存档修复、第 8 关两进程 Vulkan 复验与 600 秒长测全绿通过

在第 8 关真实两进程 Vulkan 存读档复验中捕获并修复一处发布级存档回归（提交 `d5e8675d`）：先前优化 `Localize.bind_text()` 时写入 `Localize._bindings` 的缓存键被 `run_campaign_presentation_state.gd` 严格字段白名单拦截（`UNKNOWN_LOCALIZATION_FIELD`）。现已将缓存迁至独立 `_bind_text_cache` 字典，保持 `_bindings` 结构 100% 原始纯净，同时保留 60 Hz 零分配快路径。

基于 `d5e8675d` 完成三项隔离实机验证（全部使用隔离 `APPDATA`、`STEAM_DISABLED=1`，未上传 Steam、未动 `main`）：
- **第 8 关两进程真实 Vulkan 存读档闭环**：进程 1 正常菜单进场、核对「选中 · 柴进与乐和」四语实时切换与纯选人不自动移动、暂停后走正式 `ContinueFlow.request_save_exit()` 写槽退出（`RC1=0`）；进程 2 独立重启后 `ContinueFlow.request_continue()` 读档恢复，按钮、暴露提示、放行提示、入牢自动收起及「派时迁去举火」接续 **14/14 PASS**（`RC2=0`，0 泄漏）。
- **Windows 候选导出与离线冒烟**：导出 `LiangshanHeroes.exe`（`1,422,397,288` 字节，SHA-256 `1792DBAE35B6FF793E6BCEC6AAD29E8C8A0F752DB2EED099DC220CA2EE4E1E67`，退出码 `0`），隔离 Vulkan Forward+ 离线启动冒烟退出码 `0`。
- **独占 600 秒六入口 Vulkan Forward+ 长测全绿通过**（起步空闲内存 5.58 GB，实跑 `602.277` 秒、10 个完整分钟、31 次进出、退出码 `0`、0 警告、0 孤儿节点）：各分钟最高 **P95／P99 为 14.469／21.881 ms**（门槛 16.7／33.3 ms），全程最差单帧 `258.223 ms`；热基线后 `working_set_bytes` +43.7 MiB、`private_bytes` +42.8 MiB、`godot_static_bytes` +0.5 MiB、`render_texture_bytes` -0.7 MiB、`render_buffer_bytes` -1.3 MiB、`render_video_bytes` -2.0 MiB、`object_count` -11、`resource_count` +2、`node_count` 0、`campaign.cfg` 字节未变，全部指标 `recovery_passed=true`、`monotonic_growth_detected=false`（`acceptance_eligible: true`, `passed: true`, `failures: []`；真人首玩节奏/平衡体验仍另行记录）。

## 2026-12-04 第八章大名府新增「选中 · 柴进与乐和」任务栏快捷按钮

《智取大名府》开局与潜入阶段在任务栏新增「选中 · 柴进与乐和」（`daming_select_insiders`，已登记至 `CampaignMission.LEVEL_BUTTON_IDS["level8"]`），不新增任何关卡实例字段，保持旧档兼容：
- 仅在战斗开始后、尚未解救且柴进/乐和未全部进入牢院前显示；点击后同时选中在场内应并将镜头定位至距目标更远者，不自动下令移动。
- 按当前局势给出对应状态提示（暴露时提示退回蔡福家停留 3 秒重整乔装；牢院放行后提示带二人入内院再由时迁举火）；二人均进入牢院后按钮自动收起，无缝交由「派时迁去举火」接续。
- 已在 `assets/localization/catalog.json` 补齐 5 条四语词条（简中／繁中／英语／日语）。
- 源码树无头功能与声明审计回归 46/46 通过（含 `LevelState.audit_declarations("level8")`、四语实时切换、暴露/放行/入牢全状态流转，退出码 0；属源码树专项验证，真机渲染与发布前完整验收待后续打包一并执行）。

## 2026-12-04 悬停检测剔除、候选包导出与 600 秒六入口长测记录

提交 `0b67c80b` 在 `Battle._hover_kind_at()` 中增加等距 X 坐标（`pos.x - pos.y`）提前剔除，并清理了重新导入时在 `assets/campaign/environment/level7/` 生成的 10 个未跟踪 `.png.import` 文件。源码树等价性脚本 24/24 通过，146 单位空地悬停 `Battle._process` 从 175 us 再降至 98 us（较优化前 262–286 us 累计降约 65%）。

在隔离目录完成 `0b67c80b` 的 Windows Desktop 正式导出（`LiangshanHeroes.exe`，1,422,366,728 字节，SHA-256 `F564D1A2FF8736345301C2CBEB08FCFBD04A3DC2D3E6F646C342DC2BCCF4E639`），隔离离线启动冒烟退出码 0（未上传 Steam，未动 `main`）。

在独占引擎槽位运行 600 秒六入口 Vulkan Forward+ 长测（实际 617.3 秒、10 个完整分钟、34 次进出、隔离 `APPDATA`、`STEAM_DISABLED=1`）：
- 帧时与引擎内部指标全项通过：各完整分钟最差 P95／P99 为 14.245／14.718 ms（门槛 16.7／33.3 ms），全过程最差单帧 184.712 ms（较历史 304–340 ms 明显收敛），0 警告，0 孤儿节点；热基线后 `private_bytes` +28.9 MiB、`godot_static_bytes` +0.4 MiB、`render_texture_bytes` -0.7 MiB、`render_video_bytes` -2.0 MiB、`object_count` -10、`resource_count` +2 均通过收敛检查。
- 原始失败项如实保留：`working_set_bytes` 由热基线 1,035.7 MiB 回升至 1,521.2 MiB（+485.5 MiB，超过 128 MiB 门槛，且仍低于平稳的 `private_bytes` 2,018.6 MiB），导致该轮长测脚本总状态返回 FAIL，不作为正式发布放行收据，后续打包发布前需在物理内存空闲状态下复跑确认。

## 2026-12-04 入口文档同步与进场/交战长尾优化

已同步更新根目录 `README.md`、`CHANGELOG.md` 与 `docs/README.md`，对齐 Steam Windows 正式版 Build 26921663（源码 `6c84c543`）及 2026-11-25 发布的 Build 26918086 / 26915924 回执与公告链接。

在本地源码树（Godot 4.6.3 Windows Vulkan Forward+、隔离 `APPDATA`、`STEAM_DISABLED=1`）完成进场与实战热点剖析及低风险优化，不新增 `Battle` / `Unit` 实例字段，不改动玩法与存档格式：
- 进场长尾：`CampaignEnvironmentArt.surface()` 在 Windows 上保留 5 张共享地表贴图，避免切关/重开/续玩后同步重复解码 WebP；`AbilityVisuals.apply()` 增加有界纯缓存；`Battle._install_target_cursor()` 与 `Battle._build_dapple()` 复用静态 CPU `Image`。同机对照下，热切图 `prepare_entry_map` 从 322.4／323.4／215.6 ms（skirmish／level5／level1）降至 38.7／38.2／22.8 ms（-88%～-89%），`install_cursors` 从 3.0–3.5 ms 降至 0.01–0.02 ms，`AbilityVisuals.apply` 热耗时从 6.4 ms 降至 2.0–2.5 ms。
- 交战与渲染热循环：`LiangshanScenery` 缓存静态树冠包络与芦苇迷雾探测格索引并按单位包围盒裁剪，10 Hz 景物检查从 1.27 ms 降至 0.47 ms（-63%）；`CampaignScenery` 预计算单位屏幕坐标避免嵌套投影；`Battle._hover_kind_at()` 合并为单遍短路扫描（空地悬停 262–286 us → 160 us）；`Battle._grid_build()`、`_aura_pass()`、`Unit`（`_gameplay_rng_fault`、`TributeCartWheel` 短路、`_dust` 原地压缩、`_movement_watchdog`）及 `Localize.bind_text()` 去除高频分配与冗余重绘，126 单位压测单帧物理总耗时从 5.17 ms 降至 4.61 ms（-11%），level5 从 1.66 ms 降至 1.40 ms（-16%）。

源码树等价性脚本 24/24 通过；六模式 75 秒短程真实 Vulkan 诊断（6 次完整进出）最差分钟 P95／P99 为 14.124／14.404 ms、0 警告、0 孤儿节点，单轮热基线后显存/资源/节点零增长（短测不含正式 600 秒发布验收，导出成品与完整 10 分钟长测待打包发布前另行执行）。

## 2026-11-25 Windows 三关战役更新发布

Steam 正式分支已更新到 Windows Build 26921663。Windows depot 5088121 的清单为 5048782531594136459。从正式分支重新下载的七个文件与候选 6c84c543 的 SHA-256 全部一致，独立启动通过。现有 Steam 账号的统计和云存档读取通过。 [Steam 发布验收](../qa/battle_entry_timing_20261116/windows_steam_release_26921663.json)

小型更新公告已关联 Build 26921663。已公开核对简中、繁中、英语和日语的标题、五条正文和宣传图。 [Steam 公告](https://store.steampowered.com/news/app/5088120/view/680768104678031454?l=schinese)

黄泥冈可一键派待令货车走北坡。祝家庄可比较正攻与内应的用时和伤员结算。三败高太尉选中火船时会显示火攻范围。真人首玩招募按当前安排暂缓。 [本版技术验收](../qa/battle_entry_timing_20261116/windows_campaign_routes_6c84c543.json)


## 2026-11-25 Windows 三关战役候选验证

候选 6c84c543 已走通黄泥冈北坡交付、祝家庄正门和偏门，以及三败高太尉的火船范围。黄泥冈复验确认两个北坡按钮已登记，可保留已下达的命令，独立重启后能继续交齐七车共十一件，撤离结算演义 4/4。祝家庄两路均完成营救和收军，结算显示本局耗时和伤员去向，四语通过。高太尉实机画面核对火船效果半径，火船和实际移动命令经保存重启保留，举火后以撤离操作接续。

由当前正式 Build 26918086 创建的八章及经典 30 波存档通过 27 个 Windows Vulkan 隔离进程复验。六入口长测完成 89 次进场，最差完整分钟 P95／P99 为 56.528／174.705 毫秒，超出发布门槛。本轮最长一次进场帧间隔约 1189.9 毫秒。真人首玩招募按当前安排暂缓，目前暂无体验记录。 [战役候选验收](../qa/battle_entry_timing_20261116/windows_campaign_routes_6c84c543.json)

第八章首次保存成功后触及验收工具的退出时限。同一成品用全新隔离档案单独复测，正常退出与重启均通过。

同机六入口短测每包至少 120 秒。正式版 26918086 与本候选最差完整分钟 P99 分别为 149.696 和 190.572 毫秒，两轮采样均记录到另一个 Godot 进程。正式性能放行仍以完整长测为准。

同一 Windows 成品的独立长测完成 88 次进场。最差完整分钟 P95／P99 为 169.290／634.282 毫秒，仍超出发布门槛。最长一次进场帧间隔为 1871.7 毫秒。

第二轮竞技场的 1871.7 毫秒原始间隔中，有 1548.1 毫秒与测试脚本同步查询 Windows 内存的时段重叠。改用进程外内存采样后，同一 Windows 成品的六入口短测里，脚本读取一次缓存的最长耗时为 51.2 毫秒。最差完整分钟 P95／P99 仍为 93.384／205.374 毫秒。进程外采样的六入口长测完成 96 次进场，最差完整分钟 P95／P99 为 16.584／32.169 毫秒，达到门槛。最长进场帧间隔为 325.5 毫秒。启动前观察到空闲窗口，运行中 115 次观测里有 72 次出现其他引擎进程。


## 2026-11-25 Windows 操作更新发布

《水浒英雄传：八幕战役》Windows Build 26918086 已在 Steam 正式分支上线。Steamworks 回读 Windows depot 5088121 的清单为 7002951564687617430。从正式分支全新下载的七个文件与验收候选 3cb48869 的 SHA-256 全部一致，独立离线启动退出 0。

本版支持用任务栏和左键拖动布置钩镰队。在从已有战役存档续玩后，可以在战败时点一次回到原检查点，或结束本局。关闭战败选择窗口后仍可继续原存档。Build 26915924 的八章和经典 30 波存档均通过兼容验收。Steam 现有账号统计和云档读取成功，客户端自动更新了同步时间，战役进度、设置和语言数据与前次云档核验一致。 [Steam 发布验收](../qa/battle_entry_timing_20261116/windows_steam_release_26918086.json)


## 2026-11-25 Windows 战役操作候选六入口长测

候选 3cb48869 在 Windows Vulkan 隔离桌面跑了 606.3 秒，完成 98 次进场。按完整分钟统计，最差 P95／P99 为 7.629／11.440 毫秒，通过 16.7／33.3 毫秒门槛。该轮最大进场帧间隔 304.229 毫秒。 [六入口原生测量](../qa/battle_entry_timing_20261116/windows_checkpoint_six_entry_3cb48869.json)


## 2026-11-25 Windows 正式版 26915924 存档兼容

从 Steam 公开下载的 Build 26915924 在八章战役和经典 30 波分别生成存档。候选 3cb48869 逐场续玩、再保存及独立进程重读，27 个 Windows Vulkan 隔离进程共通过 317 项，原始槽位和运行账本的首代哈希一致。兼容名单核对该正式版的内容与 EXE／PCK 联合身份。

同一候选另有 125 项检查覆盖钩镰队鼠标布阵、四语提示和战败检查点。触发窗口关闭事件后，原存档仍可从新进程继续。结束本局后，终局槽位会阻止再次继续。 [Windows 验收记录](../qa/battle_entry_timing_20261116/windows_26915924_save_round_trip_3cb48869.json)


## 2026-11-25 Windows 检查点候选六入口帧时复测

对同一成品 e4489775 独立运行 604.3 秒，六入口 98 次实战及关键节点释放通过，战役进度保持字节一致。十个完整分钟的最差 P95／P99 为 5.86／7.63 毫秒，通过 16.7／33.3 毫秒的门槛。最长进场绘制间隔为黄泥冈的 138.60 毫秒。本次无运行错误或警告。 [复测记录](../qa/battle_entry_timing_20261116/windows_checkpoint_e4489775_retest_soak.json) · [首轮记录](../qa/battle_entry_timing_20261116/windows_checkpoint_e4489775_first_soak.json)

## 2026-11-25 Windows 检查点候选八章旧档验收

e4489775 从 Windows Steam Build 26873421 的原始八章存档逐章继续、移动、再保存，并用独立进程打开新一代保存。16 个隔离进程共通过 200 项，八章原件及其隔离首代副本的存档与账本均保持字节一致。 [八章旧档验收](../qa/battle_entry_timing_20261116/windows_checkpoint_e4489775_eight_legacy_saves.json)

Steam 发布指南已对齐冻结文件直接上传与 ZIP 两条入口。拆包版核对 EXE、PCK 和五个依赖及许可文件。 [Steam 发布指南](STEAM_RELEASE_GUIDE.md)

## 2026-11-25 Windows 检查点候选首次六入口长测

候选 e4489775 在 Windows Vulkan 1280×720 隔离进程中运行 602.1 秒。六入口 96 次实际交战及场景释放通过，战役进度字节一致，运行日志错误和警告均为零。

第 7 分钟 P95／P99 为 18.96／44.82 毫秒，超过 16.7／33.3 毫秒门槛。第 9 分钟 P99 为 35.33 毫秒。两分钟分别有 104 和 90 次超过 33.3 毫秒的绘制间隔发生在交战阶段。最长进场绘制间隔是经典驻守的 340.35 毫秒。本轮帧时验收未通过，独立验证旧档后再用同成品复测。 [首轮 Windows 长测](../qa/battle_entry_timing_20261116/windows_checkpoint_e4489775_first_soak.json)

## 2026-11-25 Windows 战败后从检查点重试

从已保存的战役继续后，如果本局败北，可点击「从检查点重试」恢复原槽位，或选择「结束本局并查看结算」。继续和重试使用同一组存档校验。完成本局结算后，已结束的存档仍会被拦截。

候选 e4489775 在 Windows Vulkan 960×540 的两个隔离进程共通过 88 项。关闭再启动后，两次触发受控战败，实际点击了检查点重试和结束本局。重试回到第 1 代保存的资源、队伍和据守命令，原槽位与战役进度摘要一致。结束后战败账本进入第 3 代，旧槽位保持，续玩被拦截且未发放奖励。四语按钮均通过。该专项使用离线进度，Steam 账号验收与六入口帧时另行验证。 [Windows 验收记录](../qa/campaign_cavalry_escort_20261116/windows_checkpoint_retry_e4489775.json)

## 2026-11-25 Windows 连环马鼠标布阵

任务栏「布阵 · 钩镰队」选中可用钩镰手，接着用鼠标左键拖出阵线。Esc 可取消，Alt 加右键拖动继续可用。暂停时取消未划出的阵线，已经下达的据守位置随存档恢复。

从正常出征进入 Windows Vulkan 960×540 窗口，实际点选与拖动、四语提示、暂停保存和独立进程续玩共 71 项通过。两种拖法给出相同的据守位置。首轮候选遗漏手势字段分类，保存被拒绝。复验候选 b4704ff6 将该字段标为临时输入，恢复后槽位摘要与保存时一致。 [Windows 验收记录](../qa/campaign_cavalry_escort_20261116/windows_mouse_formation_b4704ff6.json)

## 2026-11-25 Windows Steam 正式版 26915924

Steamworks 的正式分支 `default` 已回读为 Build 26915924，Windows Depot 5088121 的清单为 `6846342387370384249`。独立 SteamCMD 从公开分支重新下载安装，七个文件的 SHA-256 与发布源逐项一致。使用下载版 EXE 在隔离离线配置中启动，退出码为 0，日志错误 0。本次从已验收目录直接上传。

补丁说明关联 Build 26915924，已逐页核对简中、繁中、英语和日语公开公告的标题及正文。 [Steam 公告](https://store.steampowered.com/news/app/5088120/view/680768104678031405?l=schinese) · [发布验收](../qa/battle_entry_timing_20261116/windows_steam_release_26915924.json)

## 2026-11-25 Windows 成品续玩、Steam 读取与标准帧时复测

08d41e35 的 Windows 成品在独立验收窗口完成 97 次实战和进退。最差完整分钟 P95/P99 为 8.28/12.63 毫秒，标准帧时复测通过。首次标准长测的失败记录仍保留。

正式版 Build 26873421 的八章旧档各经过续玩、再保存、独立进程读取，新旧代存档验证通过。Steam 原生启动完成账号统计和云档读取，客户端按现有流程自动同步。战役进度、设置和语言与此前的云档收据一致，只有同步时间变化。 [本批验收](../qa/battle_entry_timing_20261116/windows_loading_08d41e35_release_checks.json)

## 2026-11-25 Windows 单调时钟候选首次标准长测

08d41e35 在六入口完成 97 次进退和实战，进度校验、关键节点释放均通过。十个完整分钟的最高 P95 为 11.15 毫秒。第 5 分钟 P99 为 34.44 毫秒，超过 33.3 毫秒门槛。该分钟 130 个超过门槛的绘制间隔中，102 个发生在实战阶段。最长 1v1 进场间隔约 420 毫秒，场景挂载后占主要部分。原始失败保留，同成品另行在不执行其他验证和构建的窗口复跑。 [首次长测](../qa/battle_entry_timing_20261116/windows_loading_wall_clock_08d41e35_standard_first.json)

## 2026-11-25 Windows 加载超时按实际经过时间计算

前一成品 d9e16809 完成六入口长测 97 次，最差完整分钟 P95/P99 9.69/22.35 毫秒。受控的暂停渲染试验结束时，加载仍未返回。 [前一成品长测](../qa/battle_entry_timing_20261116/windows_loading_recovery_d9e16809_standard.json)

新版 08d41e35 改用单调时钟。在隔离 Windows 成品中屏蔽渲染完成信号，1v1 在 25.018 秒提示返回选关。点击返回后可从同一难度页重新进入并执行右键移动，重复确认没有启动第二个加载流程。另有自定义驻守、1v1 和高太尉三入口共六次恢复后进场。新成品的完整帧时和八章旧档另行验收。 [实际超时记录](../qa/battle_entry_timing_20261116/windows_loading_wall_clock_08d41e35.json)

## 2026-11-25 Windows 进场对照与加载恢复

正式 Build 26873421 与候选 Build 26914334 在同机、1280×720、Vulkan、60 帧上限和隔离账号设置下完成 72 次操作。两版分别验证自定义驻守、1v1 和《三败高太尉》的加载反馈、首帧、开战与移动命令。自定义驻守首帧中位数 172.76 → 121.33 毫秒，高太尉 156.02 → 114.47 毫秒，1v1 84.70 → 100.28 毫秒。历次最长约 1.42 秒的自定义驻守停顿和 1v1 超时在本次短测中均未出现。 [对照收据](../qa/battle_entry_timing_20261116/windows_entry_release_candidate_pair_20261125.json)

Windows 候选 d9e16809 的加载界面可用取消按钮或 Esc 返回，25 秒后提示返回选关重试。实际 Windows 包验证了鼠标取消、Esc 返回、在 1v1 已准备的战场挂载前触发超时、四语提示及三个入口的再次进场和右键下令。超时回调由测试触发；记录保留完整帧时长测门槛。 [恢复收据](../qa/battle_entry_timing_20261116/windows_loading_recovery_d9e16809.json)

## 2026-11-25 Windows Steam 上传与正式分支确认

新 Windows 构建 26914334 已上传 App 5088120，Depot 5088121 的清单为 3706890338714832777，Steamworks 可见。Windows 菜单、八章战役和两种模式共 11 项启动通过。Steam 原生启动探针读回账号统计和云档。

同成品用原生帧设置复跑 610.2 秒，六入口 95 次实际交战与释放通过。最差完整分钟 P95／P99 为 52.59／141.30 毫秒，自定义驻守出现一次约 1.42 秒的进场绘制间隔。用户选择保留当前正式版，Steamworks 回读 default 为 Build 26873421。新版作为无分支构建保存在 Steamworks。

已验证并清理 14 个上传和原生启动验收使用的展开文件，单链接文件长度合计 3.46 GiB，另清理 209 个已退出测试的着色器缓存。保留 Windows ZIP、发布收据和原始验收数据。 [Windows 收尾记录](../qa/battle_entry_timing_20261116/windows_release_closeout_2449db1d.json)

## 2026-11-25 Windows 发布收尾

Windows 打包入口 `tools/build_steam_release_zip.py --frozen <冻结批次> --output <目录>` 接收已完成导入和导出的成品。校对冻结清单中的七个 EXE、PCK、库和许可文件，逐项读回新 ZIP 的 SHA-256，再生成打包收据。候选 2449db1d 的七个条目全部通过。

清理已结束的隔离测试中 28 个冗余硬链接和 C 盘 207 个空目录。硬链接目录项的逻辑大小共 6.91 GiB。保留独立测试报告、原始存档证据和现行商店素材。发布前标准长测完成 81 次进退后，1v1 有一次未进入战场并超时。原始失败证据保留，成品原生帧设置另行复验。 [Windows 收尾记录](../qa/battle_entry_timing_20261116/windows_release_closeout_2449db1d.json)

## 2026-11-25 Windows 地图正向投影

平地图直接使用等距矩阵，有高差的地图从当前高度场取样一次，保留原有向量换算顺序。同一 Windows Vulkan 成品中交替运行两种投影，3,816 个实战单位位置及地图边界坐标逐一相同。配对计时的中位降幅在有高差地图为 13.0–13.1%，平地图为 43.6–43.7%。这些数据衡量投影函数本身。

Windows 候选 2449db1d 在 1280×720 隔离窗口走六入口，19 次实际交战、返回及关键节点释放通过；3,816 个坐标与原公式逐一相同。原生包导入和导出通过，运行输入的差异集中在地图脚本。 [Windows 对照收据](../qa/battle_entry_timing_20261116/windows_map_projection_2449db1d.json)

## 2026-11-25 Windows 孙立绕行候选六入口十分钟验收

Windows 候选 9b48bd57 在 1280×720 Vulkan 隔离窗口运行 606.9 秒。六入口 97 次实际交战、关键节点释放和存档校验均通过。孤立节点 0，结束私有内存比首轮多 25.9 MiB。祝家庄绕行、续存和通关另有同一成品的专项验收。

最差完整分钟 P95／P99 为 17.75／51.88 毫秒，超出 16.7／33.3 毫秒的标准帧时门槛。超标分钟里大于 33.3 毫秒的帧间隔共 134 个，其中 105 个在交战中。进场最长帧间隔为 1v1的 548.8 毫秒。最长完整交战帧间隔为 124.2 毫秒，期间有 6 步物理更新。 [Windows 长测收据](../qa/battle_entry_timing_20261116/windows_zhu_north_9b48bd57_six_entry_soak.json)

## 2026-11-25 Windows 祝家庄孙立绕行北矿

北矿尚未占领、孙立位于矿区东侧时，点击「派孙立去偏门」会先向北绕行，再到偏门旗标。矿区已占领或孙立已绕过时，按当前位置直达旗标。下达派遣时保留玩家选中的部队，前线牵制和接应时机仍由玩家控制。

Windows 候选 9b48bd57 从正常战役入口侦察并用任务栏派遣。途中存档经独立进程继续，路线队列和存档摘要一致，继续后 14.9 游戏秒抵达。另一进程实际牵制、从偏门入庄、救出时迁及收军，413.7 游戏秒取得演义 3/3，包含四语结算。三次隔离离线进程共 43 项通过。通关脚本使用加速模拟。真人首玩与标准帧时门槛分别验收。 [Windows 路线和续玩收据](../qa/campaign_siege_20261116/windows_zhu_north_current_9b48bd57.json)

## 2026-11-25 Windows 原生帧设置六入口复查

同一候选 7261671c 使用成品原生帧设置，在 1280×720 Vulkan 隔离窗口运行 606.4 秒。六入口 97 次实际交战与关键节点释放通过，战役进度字节一致，结束孤立节点 0。

最差完整分钟 P95／P99 为 13.31／31.49 毫秒，0 个完整分钟超过标准帧时门槛。六入口标准长测的对应指标为 19.20／51.17 毫秒。完整分钟的交战阶段分别记录 260 和 548 个大于 33.3 毫秒的帧间隔。最长的完整交战间隔为 129.7 毫秒，期间有 7 步物理更新。 原生帧设置下，最长进场间隔为 289.8 毫秒。两种设置先后各实测一次，按运行记录核对帧时和阶段。原生帧设置一轮为独立诊断。 [Windows 同成品记录](../qa/battle_entry_timing_20261116/windows_reed_native_frames_7261671c_six_entry.json)

## 2026-11-25 Windows 驻守地形准备顺序对照

同一 Windows Vulkan 成品各用独立离线配置测试，比较等待贴图和准备地形的先后顺序。经典与自定义驻守的 12 次进退共通过 192 项，地图格、装饰、开场和镜头位置一致，返回菜单后战场节点均释放。

冷启动同帧选定开战时，从点击到战斗首帧的对照中位数，经典驻守为 565.3 → 647.6 毫秒，自定义驻守为 944.9 → 525.2 毫秒。两种设置各测两次。经典驻守的两对结果均变慢。自定义驻守的两对结果方向相反，串行组里有一次用时 1,345.4 毫秒。选关界面停留 400 毫秒的一组中，18 张贴图的累计等待均低于 0.34 毫秒，提前准备地形的分支未触发。维持现有选关预读流程，试验改动保留在本地候选。 [Windows 对照收据](../qa/battle_entry_timing_20261116/windows_entry_terrain_overlap_15228ef3.json)

## 2026-11-25 Windows 芦苇候选六入口十分钟验收

候选 7261671c 在 Windows Vulkan 1280×720 跑了 602.0 秒。六入口 96 次实际交战与关键节点释放通过，战役进度字节一致，孤立节点 0。收尾私有内存较首轮多 28.9 MiB。

最差完整分钟 P95／P99 为 19.20／51.17 毫秒，本轮未通过 16.7／33.3 毫秒的帧时门槛。超标的三个完整分钟出现 441 个大于 33.3 毫秒的帧间隔，其中 354 个发生在交战中。进场最长间隔为 1v1 的 454.6 毫秒，其中约 447.3 毫秒在场景挂载之后。自定义驻守另一次 418.7 毫秒间隔发生在挂载前。覆盖两段的 Windows 主线程 CPU 时间均为 375 毫秒。 [Windows 长测收据](../qa/battle_entry_timing_20261116/windows_reed_scenery_7261671c_six_entry_soak.json)

## 2026-11-25 Windows 梁山芦苇网格准备

梁山芦苇网格一次分配线段顶点和颜色缓冲。同一丛芦苇相邻顶点复用锚点的雾区结果。场景加载和运行中的网格重建沿用同一套可见性条件。

同地图各交替测 24 次。经典驻守无雾网格构建中位数 2.010 → 1.452 毫秒，部分迷雾时 5.521 → 3.283 毫秒。《三败高太尉》对应为 1.464 → 0.968 毫秒和 3.539 → 2.103 毫秒。两种地图的顶点、颜色及可见性签名相同。Windows 隔离窗口从普通菜单进入战斗，共 26 项通过。 [Windows 网格对照](../qa/battle_entry_timing_20261116/windows_reed_mesh_buffers_7261671c.json)

## 2026-11-25 Windows 梁山进场布景分段

30394b4e 分段复验三入口共 53 次，均完成战斗活动与关键节点释放。之前经典驻守的两次 400 毫秒级峰值这一轮未重现。自定义驻守首次进场有约 82.6 毫秒在等待石地贴图状态。三条路线重进的布景准备中位数分别为经典驻守 21.4 毫秒、自定义驻守 22.0 毫秒、《三败高太尉》18.6 毫秒。 [Windows 分段收据](../qa/battle_entry_timing_20261116/windows_entry_scenery_breakdown_30394b4e.json)

## 2026-11-25 Windows 战役跳过开场对话

Windows 战役的多页开场提供「跳过对话」。回车仍默认继续一页。跳过或读完后进入备战，玩家照常点「开战」。

候选 04a227d6 从普通菜单出征，在 960×540 验过简繁中、英语和日语按钮、回车翻页与实际点击跳过。另走完整对话和 20 关驻守开场，共通过 49 项。 [Windows 操作验收](../qa/battle_entry_timing_20261116/windows_dialogue_skip_04a227d6.json)

## 2026-11-25 Windows 经典驻守挂载前主线程采样

在同一 Windows 候选 30394b4e 的三入口短测里，全系统线程快照的采样耗时中位数为 11.54 毫秒。改查本局主线程后，采样中位数为 153 微秒，定向一轮 51 次进退均完成战斗活动和节点释放。

经典驻守第 28、31 次进退出现 439.0 和 412.3 毫秒绘制间隔，均在战场挂载前。两次从最后一次空闲更新信号到绘制前信号的间隔分别为 433.3 和 406.4 毫秒。区间内主线程 CPU 时间至少 375 和 359 毫秒。各有 27 和 26 个采样点处于执行状态，具体函数仍待定位。 [Windows 线程收据](../qa/battle_entry_timing_20261116/windows_main_thread_wait_30394b4e.json)

## 2026-11-25 Windows 刘唐火船定位

《三败高太尉》备好火船后，任务面板可点「选中 · 刘唐火船」。镜头定位当前火船，便于查看接应船到位情况和举火条件。已有命令保持，举火点和时机由玩家决定。

Windows 候选 30394b4e 在正式 Build 26752476 的备火旧档上验证 960×540 四语按钮、实际点选、普通右键航行、再保存和独立进程继续。正式 Build 26873421 的举火旧档进入后显示撤船入口。两份旧档及原运行账本字节一致，共通过 55 项。 [Windows 验收](../qa/campaign_fire_readiness_20261116/windows_gao_fireboat_30394b4e.json)

## 2026-11-25 Windows 钩镰队候选十分钟验收

候选 eb4964e6 的 Vulkan 长测持续 605.4 秒，六入口 98 次完成战斗活动和关键节点释放。最差完整分钟 P95／P99 为 7.82／14.53 毫秒，通过 16.7／33.3 毫秒门槛。结束私有内存较首轮增加 32.6 MiB，孤立节点为 0。

经典驻守的最长进场绘制间隔为 289.1 毫秒，其中 237.2 毫秒在战场挂载前。 上一帧绘制结束到下一次物理回调相隔 236.4 毫秒，覆盖该段的 Windows 样本记录主线程 CPU 时间 31.2 毫秒。按阶段划分，超过 33.3 毫秒的样本在挂载阶段 147 个、返回阶段 98 个、交战阶段 19 个、开战阶段 2 个。 [Windows 长测收据](../qa/battle_entry_timing_20261116/windows_hook_team_six_entry_eb4964e6.json)

## 2026-11-25 Windows 进场分段与渲染线程对照

Windows 候选 eb4964e6 在 Vulkan 隔离窗口分段复验 140.3 秒，六个入口完成 44 次交战与关键节点释放。《三败高太尉》本轮最长绘制间隔为 100.8 毫秒，点击到首帧最慢 178.1 毫秒。上轮约 1.4 秒的进场峰值未重现。

经典驻守首次进场出现 84.2 毫秒的挂载前绘制间隔。该段完整落在湿岸贴图等待内。资源完成后取回耗时 8 微秒。等待段包含帧间轮询，当前量测没有拆开资源工作线程与渲染等待。

用同一成品直接启动对照。Godot 4.6.3 的独立渲染线程在启动阶段记录 3 次空贴图更新错误，默认线程启动与窗口关闭无错误。当前继续使用默认渲染线程。十分钟验收另行进行。 [Windows 验收收据](../qa/battle_entry_timing_20261116/windows_loading_phases_eb4964e6.json)

## 2026-11-25 Windows 连环马钩镰队选中

十二骑尚未击溃且有至少两名可布阵的钩镰手时，任务面板可点「选中 · 钩镰队」。队伍原有命令与镜头保持，玩家按 Alt 拖动右键划出阵线。按钮只纳入能使用该阵线操作的钩镰手。

Windows 候选 eb4964e6 从普通出征入场，用初始两名钩镰手验证 960×540 四语按钮、实际点选和布阵、保存退出以及独立进程继续。两名钩镰手的据守位置和原保存摘要一致。另用受控状态核对人数不足和十二骑击溃时按钮收起，合计 47 项通过。 [Windows 战役验收](../qa/campaign_cavalry_escort_20261116/windows_hook_team_eb4964e6.json)

## 2026-11-25 祝家庄定位候选 Windows 六入口复验

Windows 候选 6de9015e 的六入口 Vulkan 长测持续 602.1 秒。96 次均进入战斗、完成活动并释放关键节点，隔离配置在测试前后均无战役进度文件。最差完整分钟 P95／P99 为 22.26／53.49 毫秒，未通过 16.7／33.3 毫秒门槛。收尾私有内存较首轮增加 41.6 MiB，孤立节点为 0。《三败高太尉》最慢一次从点击到战斗首帧约 1401 毫秒。 Windows CPU 抽样的系统时钟发生一次回拨，重叠时段未用于 CPU 对齐。 [Windows 长测收据](../qa/battle_entry_timing_20261116/windows_zhu_manor_six_entry_6de9015e.json)

《三败高太尉》最长一次出现约 1,035 毫秒绘制间隔，其中约 947 毫秒发生在战斗场景挂载前。覆盖该间隔的 Windows 样本里，主线程 CPU 时间约 94 毫秒。后续进场跟踪可先缩小挂载前的等待范围。

## 2026-11-25 Windows 祝家庄大营定位

祝家庄在打通任一庄门并发现大营后，任务栏提供「查看 · 祝家庄大营」。点击把镜头移到大营，当前队伍继续执行原命令。大营攻破后按钮随之收起。

Windows 候选 6de9015e 从正常菜单出征，实战先拔南营、再攻正门，在 288.1 游戏秒发现大营。四语与 960×540 窗口的实际点击、正常保存退出及独立重启继续共通过 64 项。恢复后于 115.6 游戏秒内实际攻破大营，原槽位摘要一致。 [Windows 战役验收](../qa/campaign_siege_20261116/windows_zhu_manor_locator_6de9015e.json)

同一 Windows 成品的偏门边界通过 22 项。测试预设大营曾被看见，并由夹具对偏门和大营施加伤害。正门关闭时，偏门破开即可定位雾中已发现的大营。实际点击经过四语核对，大营被毁后按钮收起。

## 2026-11-25 Windows 行军碰撞查询

对照沿用候选 b8d103a8 的六入口实战。三轮分别比较字段读取、邻格存储和仅取实际行军坐标。混合样本含 816 次受阻查询。实际路径样本的 1528 次查询结果一致。竞技场的邻格列表复用每次查询中位数 1.66 → 1.18 微秒。其他入口的实际路径对照耗时上升，当前使用既有碰撞查询。 [Windows 查询对照](../qa/battle_entry_timing_20261116/windows_body_query_comparison_b8d103a8.json)

## 2026-11-25 祝家庄候选六入口复验

Windows 候选 b8d103a8 的六入口 Vulkan 标准长测运行 603.8 秒，97 次实际交战与关键节点释放通过，战役进度字节一致。最差完整分钟 P95/P99 为 9.32/29.49 毫秒，达到门槛。收尾私有内存较首轮结束变化 +35.5 MiB，孤立节点为 0。

本轮第 24 次进场为高俅关，出现 328.4 毫秒绘制间隔，始于加载提示出现之后，结束于战场挂载之前。该次点击至战场首帧 462.6 毫秒。 [Windows 长测](../qa/battle_entry_timing_20261116/windows_zhu_b8d103a8_six_entry_soak.json)

六入口短测在同一单位状态交错比较 525 次。两个写法的网格、深度、可见性和位置一致。加深度检查的写法先跑时，配对耗时中位差为 +36 微秒，后跑时为 -39 微秒。差异随顺序改变，测试分支结束在原写法。 [Windows 配对对照](../qa/battle_entry_timing_20261116/windows_grid_depth_b8d103a8_pairs.json)

## 2026-11-25 祝家庄断援后的任务提示

祝家庄南营断援与正门攻破后，任务栏确认两项进展，提示攻破大营、救出时迁并护送他回前营。先拆南营时孙立照常到前营，正面强攻和偏门接应都可继续。

Windows 候选 b8d103a8 从正常菜单出征。实战在 116.2 游戏秒拔除南营，孙立到前营，随后于 248.7 秒攻破正门。通过付费建设、训练和下令完成，17 项覆盖进程身份、实际战况和两段任务栏的四语显示。四语目录新增一条。真人首玩仍待记录。 [Windows 验收记录](../qa/campaign_siege_20261116/windows_zhu_objective_state_b8d103a8.json)

## 2026-11-25 地图首绘候选与实战长帧

地图首绘候选 ab8842d3 在独立十分钟长测中完成 95 次实战活动和节点释放，进度文件字节一致。最差完整分钟 P95/P99 为 26.00/56.92 毫秒。高俅关最长绘制间隔为 337 毫秒。帧时超出原有门槛，候选保留在本地。超标分钟中，大于 33.3 毫秒的 669 个帧间隔有 499 个发生在实战阶段。后续帧时排查覆盖交战更新和地图进场。 [帧时记录](../qa/battle_entry_timing_20261116/windows_terrain_blend_frame_stages_ab8842d3.json)

## 2026-11-25 祝家庄北绕与 Windows 帧时复核

本机 Windows 候选 0a51ebfd 可从前营一键派孙立绕开北矿守军。实际跑完佯攻、偏门入庄、营救和收军，演义 3/3。途中保存和独立恢复共 24 项，存档字节一致。真人首玩和重玩待验。

原稳定成品复跑的最差完整分钟 P95/P99 为 14.70/33.34 毫秒，最长绘制间隔 421.4 毫秒。祝家庄同一候选调整清理程序前为 19.34/45.29 毫秒，调整后为 26.94/46.83 毫秒。本轮候选仍超出 16.7/33.3 毫秒门槛，代码保留在本地候选分支。

调整前的采样捕捉到清理进程 7 次整包读取。调整后读量累计 44.7 MiB，运行期间暂缓整包校验。最大的三次原稳定成品停顿出现在整包读取时段之外，仍需排查游戏本身的进场工作。 [Windows 验收记录](../qa/battle_entry_timing_20261116/windows_zhu_north_and_cleanup_io_20261125.json)

## 2026-11-25 Windows 梁山静态阴影复用

试验版在 Windows 用相同的投影位置、地表坡度、透明度和贴图区域复用静态阴影网格，每个进程最多保留三组网格。每次进场重新绑定本局的贴图。通过改变并恢复投影位置、透明度和图集区域验证重建与复用。

四个隔离 Windows 进程按旧、新、新、旧顺序运行 72 次进退。同地格对应的阴影顶点、颜色、UV、索引和图集来源一致。重进后对同一组布景输入单独计时，阴影构建中位数为经典驻守 3.68 → 0.70，自定义驻守 3.68 → 0.89，高俅 3.49 → 0.71 毫秒。实际点击至首帧中位数为经典驻守 100.90 → 100.76，自定义驻守 103.25 → 111.87，高俅 104.01 → 115.03 毫秒。经典驻守 40 秒独立轮次收尾，旧版和新版的私有字节较首轮结束分别增加 146.3 和 144.4 MiB。两版均超过该单模式短测的 128 MiB 门槛。含阴影变更探针的单模式短测为 +141.8 MiB，超过该短测使用的 128 MiB 门槛。 [Windows 对照收据](../qa/battle_entry_timing_20261116/windows_liangshan_shadow_geometry_7fe27151.json)

同一成品内交替重建及复用，共 27 次进退。复用与重建的点击至首帧配对中位差为经典驻守 -5.5，自定义驻守 +7.3，高俅 -9.5 毫秒。两成品对照中，新版一次经典驻守首次进场为 903.2 毫秒。阴影复用保留为本地试验，当前开发分支继续使用原绘制路径。

Steam 正式 Build 26873421 的八章旧档在试验候选中逐章继续、移动、再保存并独立启动读回。16 个 Windows 进程共 200 项通过，原首代存档和账本字节一致。

试验候选 7fe27151 的独立六入口长测跑了 604.3 秒，98 次交战和节点释放通过，战役进度字节一致。最差完整分钟 P95/P99 为 6.71/9.44 毫秒，标准长测门槛通过。私有字节比首轮结束变化 +23.8 MiB，结束时孤立节点 0。 [长测收据](../qa/battle_entry_timing_20261116/windows_shadow_geometry_7fe27151_six_entry_soak.json)

## 2026-11-25 Windows 快活林候选六入口长测及驻守分段

候选 c89f5e66 的 Windows Vulkan 标准长测持续 600.8 秒，六入口 97 次进入交战并通过关键节点释放检查，战役进度字节一致。最差完整分钟 P95/P99 为 13.48/25.43 毫秒，十分钟门槛通过。收尾私有字节比首轮结束多 31.0 MiB，孤立节点为 0。此次最长进场绘制间隔 164.75 毫秒，发生在首次进入黄泥冈，跨战场挂载到首帧。[长测收据](../qa/battle_entry_timing_20261116/windows_current_c89f5e66_six_entry_soak.json)

同一成品另用分段探针进行 152.1 秒短测，67 次均完成交战和退出。其中一次经典驻守的挂载前地图准备 147.4 毫秒，布景占 100.0 毫秒。同次最长绘制间隔 267.3 毫秒，主要时间在战场挂载后。高俅一次 183.6 毫秒间隔发生在挂载前，该次布景耗时 61.2 毫秒。探针首次编译可能增加首进开销，以上分段与标准长测独立记录。同一成品另做 13 次身份核验分段回读，核验中位数为 18.46 毫秒，其中本机 DLL 检查占 17.72 毫秒。分段在战场首帧后重复调用，用于定位校验开销。[分段收据](../qa/battle_entry_timing_20261116/windows_liangshan_entry_stages_c89f5e66.json)

## 2026-11-25 Windows 当前候选六入口十分钟验收

Windows 候选 4954bcb6 用 Vulkan Forward+ 跑了 605.8 秒。六入口 97 次均完成战斗活动并释放关键节点，战役进度字节一致。最差完整分钟 P95/P99 为 16.44/29.84 毫秒，十分钟门槛通过。收尾私有字节较首轮结束变化 +33.3 MiB，孤立节点 0。最长一次进场绘制间隔出现在经典驻守，为 354.5 毫秒。最长这次间隔的终点仍在战场挂载前，点击至战场首帧共 658.9 毫秒。 [Windows 长测收据](../qa/battle_entry_timing_20261116/windows_current_4954bcb6_six_entry_soak.json)

## 2026-11-25 Windows 快活林换步与反击提示

快活林的 PC 顶栏和任务栏在破绽内显示玉环步与鸳鸯脚的实际按键。按下玉环步后，提示转为实际换位。提前踢中会提示下一次的顺序，取得演义后继续显示普通反击。新提示按当前战况计算。

Windows 候选 c89f5e66 读回 Steam 正式版 Build 26873421 在实际躲招后保存的反击窗口。960×540 隔离窗口用 J、K 验证了顶栏四语完整可见、站在原地反击和后续自然取印。站立反击真实命中且未计入换位演义，随后武松实际踏步换位、接鸳鸯脚并让施恩接店，演义 2/4。原保存与账本字节一致，终局旧槽拦截通过，三个进程合计 67 项。四语目录重建为 5,330 条，新增四条文案。 [Windows 战役验收](../qa/campaign_counter_window_20261116/windows_kuaihuolin_footwork_c89f5e66.json)

## 2026-11-25 Windows 1v1 加载与地图挂载

Windows 的 1v1 难度确认后，先呈现加载提示，再在挂载前准备地图。场景挂载沿用原有的 HUD、开局部署和战斗初始化。两个版本按旧、新、新、旧顺序在四个隔离进程中对照，共有 97 次入口完成战斗活动和关键节点释放，进度字节一致。重进点击至加载提示的中位数 17.4 → 1.3 毫秒。重进点击至战场首帧中位数 79.2 → 80.5 毫秒，P95 86.4 → 96.7 毫秒。最长单次绘制间隔的中位数 60.9 → 59.8 毫秒，P95 66.9 → 71.3 毫秒。四次首进单列在收据里。

另在 960×540 隔离窗口用真实菜单按钮走了简单、普通、困难三个选项，均进入开战。新旧包的地图格、装饰、电脑工人数、开局资源和采集倍率逐项一致。竞技场的三种邻桶缓存在 555 个同状态物理步中位置相同，耗时未下降，继续使用现有分离算法。短对照覆盖 1v1 入口，六入口十分钟长测门槛仍独立。 [Windows 对照收据](../qa/battle_entry_timing_20261116/windows_1v1_loading_4954bcb6.json)

## 2026-11-25 Windows 连环马南路行军提示

Windows 连环马在投石车沿南路行军时显示「正在绕南侧」，停车或离开绕行路线后恢复待派遣指引；实际抵达后提示选中东侧投石车。行军提示从现有目标和排队指令推导，另保留生擒韩滔的选择。

候选 cc642b54 从 Steam Build 26752476 来源的旧档继续。实际点击绕行、停止、手动改道、四语提示、途中再保存与独立恢复在三个隔离 Windows 进程共通过 77 项。两辆原投石车抵达东侧，实际擒获韩滔后完成攻城，演义 4/4，终局旧槽正确拦截。原首代保存与账本字节一致。四语目录重建逐项一致，共 5,326 条，补回江州白龙庙和野猪林共八条源译文。 [Windows 战役验收](../qa/campaign_cavalry_escort_20261116/windows_lianhuanma_south_march_cc642b54.json)

## 2026-11-25 Windows 地形候选六入口长测

候选 a8933611 的六入口 Windows Vulkan 标准长测持续 605.2 秒，97 次均有战斗活动并释放关键节点，进度字节一致。最差完整分钟 P95/P99 为 18.84/38.29 毫秒，标准十分钟门槛未通过。结束时私有字节较首轮结束变化 +31.3 MiB，孤立节点 0。 第 2 分钟单独超标，交战中出现 66 次超过 33.3 毫秒的绘制间隔，涉及六种入口。竞技场一次 160.8 毫秒的间隔记录了 8 步物理更新，单位物理计时 62.8 毫秒，单位分离计时 35.0 毫秒。 最长进场绘制间隔为1v1 318.2 毫秒。点击到首帧的最慢一次为1v1 420.0 毫秒。 峰值绘制间隔的内部 293.3 毫秒采样窗记录主线程 CPU 281.2 毫秒。 [Windows 长测收据](../qa/battle_entry_timing_20261116/windows_terrain_mesh_a8933611_six_entry_long_soak.json)

## 2026-11-25 Windows 地形网格跨局复用

Windows 默认自然地表的地图尺寸、全部地格、地表主题和使用的图集身份一致时，复用上一次构建的地形网格。每个进程最多保留三份。修改地格、改图集区域或改用旧版逐格提交时重新走原绘制流程。

同机四个原生 Windows Vulkan 进程交错运行，新旧共 48 次进退。重进时场景就绪到战场首帧的中位数，经典驻守 23.2 → 16.1 毫秒，自定义驻守 24.0 → 16.7 毫秒，高俅 25.4 → 18.0 毫秒。对照逐一核对了地格、顶点、UV、顶点色和索引。另用定向窗口核对改格、图集坐标变化以及恢复旧绘制路径，共 7 项通过。

四进程对照中，从点击到首帧的重进中位数，经典驻守 110.2 → 111.2 毫秒，自定义驻守 112.3 → 117.9 毫秒，高俅 120.4 → 121.7 毫秒。另在同一个新成品进程中交替重建与复用，同一段就绪到首帧的中位数依次为 24.5 → 15.1、24.7 → 16.1、25.4 → 15.4 毫秒；各次点击到首帧见收据。

当前候选 a8933611 已对照 Steam 正式 Build 26873421 的高俅旧档，继续、移动、再保存和独立重读共 25 项通过，原档和测试副本的首代槽位、账本摘要一致。

此前成品 e4e45635 的三入口原生帧设置跟踪运行 122.8 秒、38 次。高俅一次 116.6 毫秒间隔的内部 109.2 毫秒采样窗记录主线程 CPU 109.4 毫秒，首帧绘制信号间隔 3.6 毫秒。自定义驻守一次 112.0 毫秒的间隔中，内部 90.6 毫秒采样窗只记录约 15.6 毫秒的主线程 CPU。此前 330 毫秒的个别停顿保留为长尾问题。 [Windows 原生验收收据](../qa/battle_entry_timing_20261116/windows_terrain_mesh_reuse_a8933611.json)

## 2026-11-25 Windows 模式加载提示与自定义驻守分段

同一成品 e4e45635 的四个 Windows 隔离进程各走两轮真实菜单按钮。改为先画加载提示，再开始身份校验后，竞技场提示首帧中位数 17.6 → 7.5 毫秒，1v1 普通 21.7 → 7.5 毫秒。竞技场从点击到战场首帧中位数 81.3 → 101.4 毫秒，1v1 普通 104.3 → 89.8 毫秒。当前 Windows 成品沿用原启动顺序。

十分钟标准长测自定义驻守最慢一次，加载提示在 2.18 毫秒画出，地图节点在 124.70 毫秒挂载，场景在 336.00 毫秒就绪，450.66 毫秒画出首帧。最后一个完整间隔持续 330.17 毫秒，跨 HUD 构建、部队部署及场景就绪至绘制。

另用保存的自定义预设做四次定向分段。首次包含本地探针脚本编译，约 346 毫秒。后三次的 HUD 构建为 9.9–14.6 毫秒，就绪到首帧为 22.5–28.0 毫秒。450.66 毫秒的极值来自独立的六入口成品长测。后续优先复现挂载后的长间隔。 [Windows 对照收据](../qa/battle_entry_timing_20261116/windows_entry_feedback_and_custom_mount_e4e45635.json)

## 2026-11-25 当前 Windows 候选六入口长测与八章续玩

候选 e4e45635 在 1280×720 Windows Vulkan 窗口跑了 602.8 秒。六入口实际下令并回收战场共 97 次，战役进度字节一致。最差完整分钟 P95/P99 为 12.63/23.92 毫秒，十分钟标准门槛通过。本轮标准长测沿用夹具的关闭垂直同步、无帧率上限设置，分入口首帧、慢帧和内存数据见收据。

使用 Steam 正式 Build 26873421 的八章旧档，各走菜单「继续上次战斗」、战场移动、暂停保存和独立启动重读。16 个隔离 Windows 进程共 200 项通过。新存档还原了再保存时的战场状态，八章原槽位、旧账本及其测试副本的第 1 代记录字节一致。

高俅关同一成品用两种帧设置各跑 165 秒，169 个共同逐秒状态一致。原生设置下最长完整绘制间隔 93.28 毫秒，52.44 毫秒落在上一帧绘制完成至本帧空闲信号之间，含 4 次物理回调，绘制信号间隔 11.50 毫秒。附近四个连续长帧中，Windows 计数的内部 322 毫秒采样窗记录了约 313 毫秒主线程 CPU 时间。计入完整相邻帧时，原生设置有 6 帧超过 50 毫秒，关闭垂直同步的一轮为 0 帧。该配对各只跑一次，用于区分阶段，随后按实测复查物理、空闲更新和进场首帧等待。 [Windows 验收收据](../qa/battle_entry_timing_20261116/windows_gao_draw_cpu_and_latest_saves_e4e45635.json)

## 2026-11-25 Windows 高俅关满血更新

单位受伤时才计算英雄被动和装备回血。定向原生检查覆盖满血、受伤、脱战补给、触及满血上限时的治疗记账和冷却持续推进，共 6 项通过。高俅首次交战前后相同的四名满血英雄，在配对回放中每物理步的回血查询工作省约 18–26 微秒。

两版各跑 165 秒 Windows Vulkan 一倍速水陆战，均完成 5 艘付费战船生产和 13 项运行检查。两版 170 个共同逐秒状态一致。各跑一次的 P95 为 12.93 → 12.62 毫秒，P99 为 17.31 → 15.89 毫秒。整段帧时使用独立样本，收益以配对查询计时为准。

原版最长已分段帧为 96.5 毫秒，包含 1 个物理步。绘制前后信号间隔为 85.3 毫秒。该分段是墙钟时间，保留用于对照系统调度和渲染器。 [Windows 验收收据](../qa/battle_entry_timing_20261116/windows_gao_regeneration_lookup_e4e45635.json)

## 2026-11-25 Windows 六入口、经典驻守续玩与模式选择

Windows 候选 bd2ebb7a 以正常游戏速度运行六入口 604.9 秒，97 次均实际下令并释放战场节点，战役进度字节一致。最差完整分钟 P95/P99 为 14.18/30.87 毫秒，十分钟门槛通过。最长进场绘制间隔为黄泥冈 283.4 毫秒，覆盖战场挂载和首帧。完整交战段的慢帧有 289 个，高俅关占 127 个。内存回落和分段见收据。

同一候选从正式 Build 26873421 的经典 30 波旧档继续。部队按指令实际移动，并收到第二波三名骑兵。暂停再保存后用另一进程读回，共 34 项通过。原第 1 代存档与账本字节一致。

Windows 驻守战和 1v1 选项页会把键盘焦点滚到屏内，初始分别为经典 30 波和普通难度。Tab 和 Shift+Tab 保持在当前页，按 Enter 开战后加载层接管焦点。1v1 指南关闭后返回原按钮。Windows 候选 30c666bc 在 960×540 隔离窗口经过 33 项检查，验证两种战斗实际打开、自定义配置和战役选关返回。 [Windows 验收收据](../qa/battle_entry_timing_20261116/windows_bd2ebb7a_soak_and_mode_picker.json)

## 2026-11-25 Windows 黄泥冈开场立绘导入优化

Windows 私有导出将七张黄泥冈商客立绘从 1254×1254 导入为 627×627，保留透明度、原图和多级纹理。成品 PCK 减少 11.20 MiB。96、192、320 像素共 42 组明暗背景合成对照中，RGB 通道最大平均差 0.293/255，单点通道最大差 5/255。

同包隔离对照按两轮反向顺序运行，首次点击出征到战场首帧为 296.8 → 264.1 毫秒、379.5 → 333.2 毫秒。重进四次中位数 74.0 → 84.2 毫秒。无损原始像素的开场人物帧增加约 49 MiB，首进没有测到改善，沿用原格式。

烘焙候选 bd2ebb7a 首次进场 267.2 毫秒，合计三次出征、行军和节点释放通过。正式 Build 26873421 的黄泥冈原档在候选中继续、再保存、独立重读共 25 项通过，原档和复制首代记录字节一致。本轮范围为单章隔离验收。 [Windows 开场与续档收据](../qa/battle_entry_timing_20261116/windows_huangnigang_opening_portraits.json)

## 2026-11-25 Windows 当前成品交战慢帧复查

同一 Windows 成品以正常游戏速度完成六入口分段测量。两轮短测各执行 21 和 21 次进出，无垂直同步与原生帧设置下，完整交战中的慢帧各 0 和 0 个。两轮按原生窗口运行，帧设置及每分钟数据随收据保存。

独立十分钟分段复测完成 97 次活动与释放，存档字节一致，完整分钟最高 P95/P99 10.713/14.753 毫秒。十分钟门槛通过。 本轮交战慢帧 0 个，其中 0 个有完整分段。

CAMPAIGN_SOAK_NATIVE_FRAME_SETTINGS=1 沿用成品的帧设置，用于诊断。CAMPAIGN_SOAK_PLAY_CPU_TRACE=1 与交战慢帧追踪同时启用时，附上单位和战场物理段计数。维护工具的两项原生检查分别验证默认配置及可控慢帧计数。 [Windows 分段收据](../qa/battle_entry_timing_20261116/windows_live_frame_phases_4c3e31fa.json)

## 2026-11-25 Windows 梁山地表贴图解码优化

Windows 私有导出副本的石地、林地和湿岸采用无损原始像素，成品增加约 33.2 MiB。三张贴图逐像素相同，石地单张原生加载中位数 84.1 → 9.1 毫秒。同包分段对照中，驻守战、自定义据守和高俅关的六次重进合并中位数 218.3 → 126.9 毫秒，贴图等待中位数 99.8 → 0.1 毫秒。

新 Windows 包通过旧版高俅关继续、再保存和独立重读共 25 项。六入口十分钟完成 97 次活动和节点释放，进度字节一致，最差完整分钟 P95/P99 为 16.035/37.751 毫秒。结束时私有内存较首轮多 31.9 MiB。十分钟门槛未通过，超标分钟的 98 个慢帧中有 69 个在交战阶段。 [Windows 地表贴图对照与成品收据](../qa/battle_entry_timing_20261116/windows_liangshan_surface_import_experiment.json)

## 2026-11-25 Windows 战场氛围着色器复用

本地 Windows 候选复用同一份着色器，每局独立维护材质和水面相位。同机两版各自运行 18 次进出，活动及节点释放全部通过。每版 12 次重进的氛围构建中位数 9.215 → 0.110 毫秒，点击到首帧中位数 180.1 → 165.9 毫秒。两种水面相位像素一致。校验拒绝被修改的着色器，下一场重建正确资源。

正式 Build 26873421 的黄泥冈旧档通过继续、再保存和另启进程重读，共 30 项，原档字节一致，水面相位精确读回。

驻守战第三次进场到首帧 286.6 → 326.9 毫秒。新版环境贴图等待累计 212.0 毫秒，分段见收据。候选短测结束时，工作集和私有内存比首轮结束多 137.9 和 137.7 MiB，超过 128 MiB 门槛。此前接近一秒的峰值未在两轮分段短测重现。独立成品内的石地贴图单独读取、WebP 解码中位数为 2.1 和 90.2 毫秒，解码所得与原生贴图逐像素一致。

独立十分钟验收中，六入口完成 95 次实际活动和节点释放，最差完整分钟 P95/P99 为 27.914/53.214 毫秒。工作集和私有内存比首轮结束多 155.1 和 154.3 MiB。帧时和内存均超出门槛，实现保留在本地 Windows 候选。 [Windows 进场及续档收据](../qa/battle_entry_timing_20261116/windows_shared_atmosphere_465328a2.json)

## 2026-11-25 黄泥冈四语优化后的六入口长测

当前 Windows 成品 `fb76edbd` 跑满 600.8 秒，六种入口实际操作 95/95 次，关键节点释放 95/95 次。空白档案在进退期间未生成战役进度文件。完整分钟的 P95 和 P99 最高分别为 16.469 和 36.321 毫秒，十分钟验收未通过。

1 个完整分钟超标，这些分钟的 116 个慢帧里，88 个发生在交战阶段。超过 33.3 毫秒的绘制间隔在挂载、开战、交战、返回阶段分别有 163、11、166、95 个。进场最长绘制间隔 302.0 毫秒，出现在驻守战，其中 107.4 毫秒跨过「场景就绪至战场首帧」阶段。点击至首帧的最长一次为驻守战 1014.7 毫秒。

工作集及私有内存比首轮结束变化 +28.3/+28.5 MiB，结束时孤立节点 0 个。黄泥冈重进到首帧中位数 120.11 → 90.68 毫秒，两版在独立轮次运行。本轮交战中，每千个绘制间隔的慢帧数以驻守战最高，为 5.35 个。最慢进场中，加载提示首帧至战场挂载经过 713.4 毫秒，挂载至战场首帧经过 298.1 毫秒。两轮最慢进场都出现在第 15 次进场的驻守战。同成品的氛围着色器实验中，独立轮次的重进氛围构建中位数 7.55 → 0.10 毫秒。重进点击至首帧中位数 84.59 → 76.72 毫秒，两轮各 14 次进退。两种水面相位的像素对照和各局材质状态通过，实验实现留在本地。此前候选的逐入口对照与各分钟数据见收据。 [六入口成品验收](../qa/battle_entry_timing_20261116/windows_candidate_fb76edbd_mode_soak_600.json)


## 2026-11-25 Windows 黄泥冈复用四语运输提示

Windows 黄泥冈首次进入时登记七星推车、交货和伤亡接力的四语提示。同一进程再次进关，八名人物的名称一致时复用已成功登记的提示。人物配置与别名照常按本局设置。

四个隔离 Windows 进程按旧、新、新、旧完成 55 次进退。重进关卡配置中位数 18.20 → 0.05 毫秒，点击到首帧中位数 115.81 → 84.65 毫秒，最长绘制间隔的中位数 72.07 → 50.99 毫秒。地表、布景和阴影按首进与重进对应比对，摘要一致。

四语提示在清空格式缓存后仍可跨语言读回。正式 Build 26873421 的黄泥冈旧档已通过继续、移动、再保存和独立重启，两个进程共 57 项通过，原档字节一致。六入口十分钟帧时仍待当前候选复验。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_huangnigang_fixed_transport_phrases_fb76edbd.json)


## 2026-11-25 当前 Windows 候选六入口十分钟验收

当前 Windows 成品 `9697a674` 跑满 603.0 秒，六种入口实际操作 95/95 次，关键节点释放 95/95 次。空白档案在进退期间未生成战役进度文件。完整分钟的 P95 和 P99 最高分别为 18.636 和 39.916 毫秒，十分钟验收未通过。

3 个完整分钟超标，这些分钟的 349 个慢帧里，264 个发生在交战阶段。超过 33.3 毫秒的绘制间隔在挂载、开战、交战、返回阶段分别有 165、14、534、95 个。进场最长绘制间隔 424.2 毫秒，出现在黄泥冈，其中 186.4 毫秒跨过「地图节点至 HUD」阶段。点击至首帧的最长一次为驻守战 981.0 毫秒。

工作集及私有内存比首轮结束变化 +29.5/+34.2 MiB，结束时孤立节点 0 个。另用江州演义 4/4 的实际进度副本进退 13 次，进场前和返回后均成功读回演义记录，原件与副本 SHA-256 一致。同机正式版和候选的首帧对照为独立轮次，逐入口数据及失败项见收据。 [六入口成品验收](../qa/battle_entry_timing_20261116/windows_candidate_9697a674_mode_soak_600.json)


## 2026-11-25 Windows 江州白龙庙快捷指令

宋江、戴宗获救后，Windows 任务栏可点击「送获救者去白龙庙」。指令只派当前待令且未到场的宋江和戴宗，保留正在行军、据守和手动选人的状态。张顺、张横继续由玩家指挥。四人到场才算会合，码头仍可直接撤离。

从 Steam 正式 Build 26873421 衍生的法场旧档继续，实走西巷。960×540 原生窗口验证简中、繁中、英文和日文。两次点击分别派出宋江和戴宗，中间用 S 解除戴宗的据守。途中从暂停菜单保存，独立启动后读回四人、原命令和路径。139.13 游戏秒四人会合，158.45 游戏秒完成撤离，演义 4/4。用自动化发出正常玩家指令。两个隔离离线进程共 42 项通过，原续玩档的字节一致。 [Windows 验收](../qa/campaign_pursuit_20261116/windows_jiang_bailong_shortcut_9697a674.json)


## 2026-11-25 Windows 野猪林护送行进状态

Windows 野猪林的相送队已有有效歇脚或出林路线时，任务栏显示正在前往的目的地和已到人数。停止或需要重新下令时，显示原到齐提示和未到齐同伴名单。正走原路时重复点击同一按钮，沿用原命令。

两版从 Steam 正式版 Build 26873421 生成的同一个强救解缚存档继续。1280×720 的原生窗口均展开任务栏，实点歇脚、用 S 停止，再下达出林令。旧版在途中继续提示右键。新版四语显示行进状态，停止后恢复等待提示，重复点同一目标和切换语言均保持原命令序号。测试档和原始档的记录字节一致。 [Windows 验收](../qa/campaign_escort_arrival_20261116/windows_yezhulin_escort_guidance_e7cddd8f.json)


## 2026-11-25 Windows 空间网格对照

同一份 Windows 成品在六种入口的暂停快照下，分别对照减少分桶查找、明确单位类型和跳过相同深度写入三种做法。每组反复重建现有格，比较有序单位查询、位置、可见性和深度。四项结果完全一致。投影、可见性和深度占逐单位计时窗口约 48%–71%。三种改写的局部收益随战场变化，未整合网格改写。 [对照收据](../qa/battle_entry_timing_20261116/windows_spatial_grid_trial_053a6611.json)


## 2026-11-25 Windows 野猪林强救续玩

Windows 成品 053a6611 从普通主菜单进入野猪林，在一倍速下提前现身并制住两名解差。解缚进行到 0.42 游戏秒时，从暂停菜单保存退出。独立启动后从主菜单恢复，读回同一存档字节、原角色、任务状态和解缚计时。续玩后原解缚和照伤自行结束，玩家再下一次出林令，原四人全部出林。本局 96.35 游戏秒结算基础胜利，演义 0/3。第三个进程从主菜单尝试继续，已结算旧槽被拒绝，原槽和已记进度的字节一致。三个隔离进程共通过 38 项。 [实窗验收](../qa/campaign_escort_arrival_20261116/windows_yezhulin_force_resume_053a6611.json)


## 2026-11-25 Windows 战斗慢帧分段

候选 ae664b39 用同一 Windows 成品跑两次约 132 秒的六入口分段诊断，各完成 21 次进退。两轮均关闭垂直同步。无帧率上限时，完整交战中 107 帧超过 33.3 毫秒。其中 60 帧的最长区间从物理信号到空闲信号，47 帧从空闲信号到绘制前信号。计入的物理工作以单位更新、分离和空间网格开销居前。限制 60 FPS 的一轮只有 1 帧超过 33.3 毫秒并被标在交战阶段，该帧横跨阶段边界。这轮同时观察到另一 Godot 进程。分段均为墙钟时间，两次短测不足以单独确定限帧效果或替代十分钟验收。 [分段记录](../qa/battle_entry_timing_20261116/windows_play_frame_phases_ae664b39.json)


## 2026-11-25 Windows 返回主菜单背景复用

本地 Windows 候选在主菜单首次创建时保留原背景贴图，结束一局后直接复用。

同一 Windows 成品中每种条件各取六入口的前两轮。仅保留背景时，菜单构建中位数由 38.74 降至 7.29 毫秒，返回到首帧由 58.26 降至 24.79 毫秒。

独立导出的前后两版均从暂停菜单点按返回确认，每版取六入口的前两轮。确认至菜单首帧中位数由 62.44 降至 35.16 毫秒。跨返回的绘制间隔超过 33.3 毫秒的次数由 12/12 降至 9/12，返回前纹理内存中位数变化 +6.56 MiB。Esc 取消返回确认、各入口战斗活动、场景释放和进度校对通过。菜单背景纹理像素摘要一致。

六入口长测 601.4 秒内完成 94 次活动和节点释放，战役进度字节一致。最差完整分钟 P95/P99 为 38.33/80.32 毫秒。十分钟验收未通过。有 5 个完整分钟超过门槛，超过 33.3 毫秒的采样有 787/932 个在战斗阶段。本次同步对照及验收记录。 [Windows 验收记录](../qa/battle_entry_timing_20261116/windows_menu_background_ae664b39.json)


## 2026-11-25 Windows 60 FPS 切换诊断

已整合的 Windows 选关候选在 1280×720 Vulkan 下限制 60 FPS，关闭垂直同步。132.4 秒内完成六入口共 21 次战斗活动、返回和节点释放，战役进度字节一致。战斗阶段记录的 7,579 帧均在 33.3 毫秒以内。超过 33.3 毫秒的采样有 35 个在进场、2 个在开战、21 个在返回。本次为独立短测，十分钟验收仍以原门槛为准。 [限帧记录](../qa/battle_entry_timing_20261116/windows_60fps_frame_diagnostic_053a6611.json)


## 2026-11-25 Windows 战役选关键盘焦点

进入战役选关时，焦点落在首个可执行按钮。界面显示继续按钮时，焦点优先落在继续按钮。Tab 和 Shift+Tab 移动焦点时，窗口会滚动到按钮。Enter 执行当前操作，Esc 关闭选关。

1280×720 的 Windows 成品对照复现第二排按钮焦点跑出屏幕。修复后每幕按钮在获焦时均完整可见，正反切换通过，Esc 关闭后可重新打开，Enter 从聚焦的高俅按钮进入战斗。点击高俅出征复验两次，地面和布景签名与上一版一致。载入正式 Build 26873421 的高俅存档后，从选关按 Enter 恢复原战斗。原始和私有测试存档的字节一致。

贴图加载顺序长测的同脚本对照中，上一版完成 95 次进退。无帧率上限、关闭垂直同步时，最差完整分钟 P95/P99 为 46.78/110.63 ms。两版均出现超标，帧时间问题继续跟踪。 [Windows 实窗验收](../qa/battle_entry_timing_20261116/windows_campaign_picker_focus_053a6611.json)


## 2026-11-25 Windows 出征贴图校验顺序

高俅、经典驻守和自定义驻守进入加载画面后，先校验已读完的布景贴图。所有剩余资源仍未完成时让出一帧，继续沿用既有像素校验和分批交还绘制的预算。

同一 Windows 成品中的四次高俅冷进场，每版两次，均读取相同的 18 项资源并校验相同的 15 张贴图。环境准备中位数 134.99 → 75.97 ms，点击至首帧 372.97 → 301.40 ms。另有四次主菜单预读石地和湿岸的同包对照。在该试验中，首帧 409.60 → 370.30 ms，首条移动 534.63 → 549.34 ms，点击时纹理内存增加 32 MiB。主菜单预读方案保留试验记录。

独立导出的 Windows 成品从实际选关点击出征，每版两次。加载画面到挂载中位数 253.07 → 195.97 ms，点击至首帧 467.98 → 402.65 ms，点击至绘制首条移动指令 633.27 → 580.27 ms，最长绘制间隔 214.90 → 197.84 ms。

实际选关的两组布景、阴影和地表签名一致。取消选关并重进通过。贴图仍在读取时处理关闭窗口请求，退出码为 0，未挂入战场，战役进度字节一致。正式 Build 26873421 的黄泥冈、高俅旧档通过继续、再保存与独立重读共 60 项。

六入口成品运行 602.1 秒，95 次活动和节点释放通过，进度字节一致。最差完整分钟 P95/P99 19.95/51.97 ms，私有内存较首轮结束变化 +33.7 MiB。十分钟验收未通过，原因见收据。

第 3、5、8 分钟超过帧时间门槛。这三个分钟内 1386 个超过 16.7 ms 的采样有 1267 个属于战斗阶段。记录包含阶段和模式计数，尚待同口径对照确认原因。

本次同步对照与验收记录，代码保存在本地候选分支。 [Windows 验收收据](../qa/battle_entry_timing_20261116/windows_ready_scenery_calibration_04c156b6.json)


## 2026-11-25 Windows 键位提示按需创建

Windows 保留键位提示面板，第一次显示时才创建提示文字。键位或语言在首次显示前改动时，首次显示直接使用最新值。提示面板继续避让战报与信息抽屉。

实际菜单出征后，Windows 成品在 960×540、1280×720、1920×1080 三种窗口参数下，通过四语抽屉开合、第一帧显示、键位更新、战报遮让和关闭后保持隐藏。1280×720 新旧版四语矩形在一像素内一致。

高俅关从实际选关快速第一次出征，同机 Vulkan 独立进程每版两次。底栏构建中位数 21.09 → 14.87 ms，HUD 构建 40.53 → 32.13 ms。点击至首帧 382.98 → 350.17 ms。黄泥冈实际实窗的 1280×720 单次对照中，点击至首帧为 345.61 和 370.42 ms。

Windows 正式 Build 26873421 的黄泥冈和高俅存档继续、再保存与独立重读共 60 项。黄泥冈以默认关闭设置实跑，高俅以已经保存的开启设置实跑。六入口成品运行 602.8 秒，共 97 次实际活动与场景释放。最差完整分钟 P95/P99 为 6.32/8.69 ms。十分钟验收通过。

本次随通过验收的 Windows 开发源码整合。 [Windows 验收收据](../qa/battle_entry_timing_20261116/windows_keyboard_help_first_display_fad60ea7.json)


## 2026-11-25 Windows 高俅 HUD 与小地图首绘

四个独立 Windows Vulkan 进程通过实际选关第一次进入高俅。原 HUD 构建中位数 38.44 ms，底栏占 21.48 ms。加载画面出帧后提前读取同一张地形图集，小地图首绘构建 6.17 → 2.89 ms，四次小地图像素摘要一致。点击出征至首帧的中位数为 364.37 → 381.06 ms。最长绘制间隔中位数为 162.04 → 167.32 ms。提前读取仅保留实验记录。 [Windows 复测收据](../qa/battle_entry_timing_20261116/windows_gao_hud_atlas_readback_cbf7db3b.json)


## 2026-11-25 Windows 梁山岸线绘制

梁山地图绘制开始时准备四个芦苇岸线轮廓，每格复用这些轮廓。高俅关同一地图绘制中位数由 9.85 降到 8.09 ms。共 7 组原地图及混合地形对照，112,610 个寻路检查点与原有逐格地形、地图元数据一致。

两个成品分别做 90 秒定点进场，重进挂载前的地图准备中位数为 28.12 → 27.00 ms，其中地形绘制为 10.24 → 8.59 ms。另以四个独立 Windows 进程完成高俅直接进场 68 次，重进点击到首帧中位数 194.92 → 191.42 ms，最长绘制间隔中位数 66.50 → 64.44 ms。

通过实际选关按钮分别直接进入高俅关。两个包都完成进场、部队指令和返回，两次相同路线的岸线、地表和布景签名均一致。

正式 Build 26873421 的黄泥冈和高俅旧档通过续玩、再保存及独立重读共 50 项。六入口验证运行 604.0 秒，97 次活动与释放检查通过，进度字节一致。最差完整分钟 P95/P99 为 8.13/14.29 ms，结束私有内存较首轮变化 +38.7 MiB。十分钟验收通过。四组单关成品对照中，岸线候选有一轮超过工作集和私有内存回落门槛。带地图探针的 90 秒短测也记录了内存回落超限。原始结果见收据。

本次随已验的 Windows 开发源码整合。 [Windows 验收收据](../qa/battle_entry_timing_20261116/windows_liangshan_shoreline_cbf7db3b.json)


## 2026-11-24 Windows 高俅地图高度场构建

地图先标记水格四角，再计算剩余格点的地面高度。CPU 采样值和 GPU 的 RF 高度纹理仍使用相同的高度值。隔离 Windows 进程对同一高俅 60×60 地图交替构建 12 次，耗时中位数 5.15 → 1.65 ms。含全水、全陆、混合水岸及八种战役高度配置的 13 组检查中，采样数据、纹理字节、平地缓存和点位投影全部一致。

两个成品分别做 90 秒定点进场，重进挂载前的地图准备中位数为 31.47 → 28.12 ms，其中布景为 20.24 → 16.88 ms。另以四个独立 Windows 进程完成高俅直接进场 68 次，重进点击到首帧中位数 192.20 → 192.97 ms，最长绘制间隔中位数 61.22 → 64.75 ms。

实际选关按钮上另检查直接出征和停留后出征，两版均完成进场、部队指令与返回。相同路线的布景、阴影和地表签名一致。首次直接出征时，两版均有三张地表贴图仍在请求。选关停留后，首进样本的三张地表贴图均已进入缓存。

正式 Build 26873421 的黄泥冈和高俅旧档通过续玩、再保存及独立重读共 50 项。六入口验证运行 603.2 秒，97 次活动与释放检查通过，进度字节一致。最差完整分钟 P95/P99 为 6.08/8.81 ms，结束私有内存较首轮变化 +22.2 MiB。十分钟验收通过。两版的单关短测均有工作集和私有内存回落超过门槛，保留单关原始记录。

本次随已验的 Windows 开发源码整合。 [Windows 验收收据](../qa/battle_entry_timing_20261116/windows_liangshan_height_636f089a.json)


## 2026-11-24 Windows 黄泥冈出征贴图预读

Windows 黄泥冈在加载画面首帧之后，沿用现有后台加载入口读取七辆枣车和一只枣筐。四个原生成品进程共 72 次进场，重进时从点击到战场首帧的中位数为 102.8 → 87.7 ms，最长绘制间隔中位数 73.1 → 58.3 ms。扩样后每版首次进场四次，点击到首帧中位数为 311.7 和 312.4 ms。

正式 Build 26873421 来源的黄泥冈档通过续玩、再保存和独立重读共 25 项。用实际出征按钮验证了八张贴图全部提交后台读取。完成读取后、挂载战场前关闭游戏，退出码为 0，进度字节一致。

六入口长测 603.8 秒，共 97 次进退。97/97 次战斗活动和关键节点释放通过，战役进度字节一致。最差完整分钟 P95/P99 为 6.55/14.39 ms，工作集和私有内存较首轮结束变化 +21.4、+20.1 MiB。本次十分钟门槛通过。六入口最长绘制间隔 164.0 ms，出现在 level1。黄泥冈最长为 164.0 ms，原包曾出现的 395.7 ms 单次事件仍作为历史记录。

另做四轮黄泥冈与经典驻守交替，私有内存收尾绝对值为原版 1746.0、1752.6 MiB、候选 1757.6、1765.5 MiB。相对各自热身样本为原版 +9.8、+147.3 MiB、候选 +154.5、+157.8 MiB。私有内存回落检查中，原版通过 1/2 轮，候选通过 0/2 轮。再让两版各完成 15 轮黄泥冈和经典驻守并在同一入口之后收尾，结束时私有内存为 1745.3 和 1765.1 MiB，较热身变化 +146.7 和 +158.4 MiB。两版在这组短测中都超过回落门槛。

此实现随已验的 Windows 开发源码整合。 [Windows 对照收据](../qa/battle_entry_timing_20261116/windows_huangnigang_opening_preload_c882e734.json)


## 2026-11-24 Windows 黄泥冈开场图集对照

Windows 将黄泥冈的七辆枣车和枣筐打成随战场加载的图集。四个原生进程按原版、图集、图集、原版顺序完成 72 次普通进场。重进最长绘制间隔中位数为 75.23 和 75.02 ms，点击至首帧中位数为 105.02 和 104.63 ms。首次进场各两次，点击至首帧中位数为 293.95 和 308.40 ms。现有耗时数据不足以采用图集，本轮保留实验和对照。

在 Vulkan 和 OpenGL Compatibility 逐项实读，两次进场的八张贴图像素、画面坐标、尺寸和开场状态一致。同场八个道具使用同一张图集，重进时创建了新的实例。正式 Build 26873421 的黄泥冈旧档继续、再存和独立重读共 25 项通过。Vulkan 像素读回试验的工作集、私有内存两项回落检查超出门槛，单独记录。

黄泥冈与经典驻守交替进退 116 次。两次原版结束时私有内存较热身分别变化 +144.4、+143.4 MiB，图集版分别变化 +11.3、+151.8 MiB。私有内存回落检查通过次数为原版 0/2、图集版 1/2。四轮结束时的私有内存绝对值为原版 1751.6、1742.0 MiB，图集版 1746.8、1755.6 MiB。四轮交替使用原生 Vulkan，像素读回另行测试。 [Windows 对照收据](../qa/battle_entry_timing_20261116/windows_huangnigang_opening_atlas_experiment_9da97d6b.json)

## Windows 黄泥冈开场贴图驻留实验

测试 Windows 黄泥冈八张开场车筐贴图的进程内复用。原包与实验包四组独立进程共 72 次进场，重进最长绘制间隔中位数从 78.1 降至 58.7 ms，点击至战场首帧中位数从 108.2 降至 88.0 ms。部署插桩中位数从 20.8 降至 4.0 ms。Vulkan 和 OpenGL 实读的八张贴图像素、位置与绘制顺序一致，正式 Build 26873421 来源的黄泥冈旧档继续、再存与独立重读共 25 项通过。

实验包六入口十分钟实跑 97 次，活动和节点释放均通过，最差完整分钟 P95/P99 为 6.75/11.82 ms。同机无像素读回的黄泥冈与经典驻守交替短测中，私有内存相对热身分别增加 141.7 和 376.2 MiB，两者回落未达门槛，实验包增幅更大。在测试入口进其他模式前清除强引用，私有内存仍增加 238.7 MiB，未达门槛。据此不采用本轮驻留实现。此前 395.7 ms 的黄泥冈峰值没有在原包的复跑中重现，原因未确认。 [Windows 对照收据](../qa/battle_entry_timing_20261116/windows_huangnigang_texture_residency_experiment_c3390bf6.json)


## 2026-11-24 连环马更新候选 Windows 六入口长测

连环马更新候选 6e134685 独立运行六入口 605.8 秒。实际活动 97/97，场景与关键节点释放 97/97。最差完整分钟 P95/P99 为 12.82/29.43 ms，达到十分钟门槛。最长进场绘制间隔 395.7 ms。这次峰值出现在黄泥冈第 13 次整体进场，记录主要落在 HUD 挂载至首个单位和首个单位至场景就绪之间。此前高俅进场超时在本轮未复现。 [Windows 六入口收据](../qa/battle_entry_timing_20261116/windows_candidate_6e134685_mode_soak_600.json)


## 2026-11-24 Windows 连环马投石车绕行与到位

未选投石车时，「投石车绕南侧」只派待令车辆，按 H 据守的车保留原令。明确选中车辆仍可重新派遣。到敌营东侧后，点「选中 · 东侧投石车」会选中到位车辆并移动镜头，玩家另下攻营指令。

旧候选从 Steam Build 26752476 来源的十一月旧档复现 H 据守被覆盖。新候选同档隔离复验，途中保存并独立重开，按原路线抵达。四语窄窗、实际点击、擒韩滔后攻营、演义 4/4 和终局旧槽拦截共 68 项通过。行军和结算使用四倍速自动指挥。 [Windows 验收收据](../qa/campaign_cavalry_escort_20261116/windows_lianhuanma_east_artillery_6e134685.json)


## 2026-11-24 Windows 选关续玩候选六入口复验

Windows 候选 990254a9 的六入口回归首轮完成 23 次进退。第 24 次进入高俅关时，120 秒内未切到战场，脚本与引擎未报错。带加载阶段采样的复跑完成 94 次与 604.0 秒，未复现进场超时。最差完整分钟 P95/P99 为 26.47/52.97 ms，门槛未通过。复跑期间同时有本地导出或独立战役验收。保留首轮失败，单次复跑不能排除间歇问题。 [Windows 六入口收据](../qa/battle_entry_timing_20261116/windows_picker_990254a9_six_entry_followup.json)


## 2026-11-24 Windows 战役选关直接续玩

八幕战役选关页直接显示上次保存的章节，点击后沿用原续玩流程及存档校验。暂停重开确认切换语言后继续显示本局进度和章节记录两段说明。960×540 隔离窗口从 Build 26873421 的大名府档继续、下令、再存和独立重读，两进程共 65 项通过。1280×720 新档另验无续玩入口、暂停重开、败后重打、胜后进下一幕及无预备场景的重开。胜负由验收夹具触发。 [Windows 验收收据](../qa/battle_entry_timing_20261116/windows_campaign_picker_continue_990254a9.json)


## 2026-11-24 高俅撤船与返港保留原令

PC 任务栏「撤出接应船」只派待令船只，「送刘唐返港」只派待令的原载船。据守、改道和已经在途的船继续执行原命令。只派一艘时直接报实际数量。没有待令船只时显示玩家绑定的停止键。两艘接应船实际到齐并压退官船后才计火攻。

同一份正式 Build 26873421 举火旧档验证了旧版的据守覆盖及修复后的分批撤离。Windows 成品 cb6b808f 以四语窄窗实际点按验证，分开派船，撤离与返港各途中存一次，再经独立进程读回原命令。原载船靠港后刘唐实际上岸。继续以正常付费生产、擒俘和押堂完成演义 4/4，重启后原结算槽正确拦截。六个候选进程合计 122 项通过，四语目录 5,312 项从源表完整重建。 [Windows 高俅验收](../qa/campaign_fire_readiness_20261116/windows_gao_naval_orders_cb6b808f.json)

## 2026-11-24 大名府撤伤员保留原令

PC 任务栏「送伤员出城」只派还未撤出且正在待令的伤员。绕路、据守、原撤离路线和护卫命令均保留。无人待令时提示玩家绑定的停止键。先清开退路，伤员须实际走到城外才能计入撤离。旧成品对照能复现覆盖据守和绕路。

Windows 候选 9e0fe884 从 Steam 正式 Build 26752476 来源的分批撤离旧档继续。在按 960×540 参数启动的隔离窗口里，四语都按实际改键显示 J。先停止石秀，再点按钮发出撤离令。途中再存，独立重启后沿原路线在 20.47 游戏秒走到接应地，自然完成强攻基础胜利，旧槽拦截通过。三个成品续玩进程与受控检查合计 75 项。 [大名府验收收据](../qa/campaign_wounded_selection_20261116/windows_daming_evacuation_preserves_orders_9e0fe884.json)

补齐快活林和高俅共 14 条已发行译文的来源。四语目录从源表严格重建后，5,310 条词条与成品使用的键值完全一致。

## 2026-11-24 Windows 八章旧档在地表优化候选上的复验

Windows 候选 9ab33518 逐章继续正式 Build 26873421 来源的八份开局档。通过原菜单续玩和小地图移动，从暂停菜单再存，独立重读时校对原人物、生命、位置、路径、军资、地形和任务。复用同一成品已完成的高俅两进程结果，另重验七章十四进程。八章合计 200 项通过，首代存档和账本逐份 SHA-256 复核一致。 [八章 Windows 续玩收据](../qa/battle_entry_timing_20261116/windows_current_public_26873421_campaign_migration_9ab33518.json)

## 2026-11-24 Windows 高俅出征地表遮罩复用

旧版高俅第 42 次整体进退中的两段相邻绘制间隔为 300.8 和 445.3 ms。插桩复跑 19 次进退，其中高俅三次，布景准备中位数 29.7 ms，地表材质 7.2 ms，HUD 15.0 ms，69 个单位生成合计 5.5 ms。插桩短测的内存回落超出阈值。原成品另跑 318.9 秒，51 次活动和释放通过。高俅最大 117.8 ms，主线程 CPU 夹取 93.8–125.0 ms。旧峰值在两轮均未复现。

Windows 按尺寸、网格、环境样式和自然地表开关复用两张纹理，最多三组。每局各自持有材质。Vulkan、OpenGL 的实际纹理读取与重新生成的字节相同，网格变化、样式和开关失效、淘汰和原持有者均通过。32 次交错同入口出征，重进点击至首帧中位数 144.5 → 136.4 ms，点击到挂载 72.0 → 65.3 ms。首次各四次，点击至首帧 427.0 → 421.8 ms。重进的首条右键到动作中位数 8.7 → 9.3 ms。取消出征、返回、重进、地表和布景对照通过。Steam 正式 Build 26873421 来源的高俅存档通过正常继续、再保存和独立重启。 [出征对照与旧档收据](../qa/battle_entry_timing_20261116/windows_gao_coast_mask_9ab33518.json)

Windows 候选 9ab33518 按等速运行 603.946 秒，实际活动 97/97，节点释放 97/97，最差完整分钟 P95/P99 为 6.105/12.472 ms，工作集和私有字节较首轮后 +20.8、+27.4 MiB。全轮最大进场间隔 207.6 ms。十分钟验收通过并纳入稳定开发分支。 [六入口长测](../qa/battle_entry_timing_20261116/windows_candidate_9ab33518_mode_soak_600.json)

## 2026-11-24 Windows 梁山岸线网格复用

原 337.347 ms 进场记录中，HUD 挂载到首个单位 127.037 ms，场景就绪至绘制前信号 131.504 ms，绘制前信号至首帧 4.331 ms。这些区间仍需单独追踪。

分项插桩确认日常重进的布景首绘开销主要在岸线构建。按完整投影端点和绘制标记复用岸线网格，Windows 保留三个有效条目。Vulkan 和 OpenGL Compatibility 的两种布局同图、键变化重建、淘汰与关闭批处理检查通过。成品在两份驻守预设交替进出 32 次。重进点击到首帧中位数 168.7 → 149.8 ms。两版首进各四次，点击到首帧中位数为 495.5 和 506.2 ms。分开的回调插桩测得重进布景首绘中位数 11.894 → 0.475 ms。 [画面和操作对照](../qa/battle_entry_timing_20261116/windows_liangshan_bank_reuse_4f66b9b7.json)

候选 4f66b9b7 的六入口长测运行 603.533 秒，实战和关键节点释放各 96/96。最差完整分钟 P95/P99 12.554/23.477 ms。工作集和私有字节较热身后变化 +20.6、+22.7 MiB。十分钟验收通过，全轮最大单次进场绘制间隔 445.3 ms。复用实现已纳入稳定开发分支。 [六入口长测](../qa/battle_entry_timing_20261116/windows_candidate_4f66b9b7_mode_soak_600.json)

## 2026-11-24 梁山台地复用在当前 Windows 整合版复验

当前开发候选 27f65984 与复用候选 78c249d8 以两份驻守预设交替进行 32 次实际菜单进出。重进点击到首帧中位数 164.3 → 152.3 ms，最长绘制间隔中位数 92.0 → 81.8 ms，就绪到绘制前中位数 42.6 → 31.3 ms。分开的插桩对照中，重进的梁山入口绘制回调中位数 10.842 → 0.470 ms，新候选仅首次构建，随后 15 次复用。Vulkan Forward+ 与 OpenGL Compatibility 的两种布局画面、缓存失效和关闭批处理路径通过。 [画面及进场对照](../qa/battle_entry_timing_20261116/windows_liangshan_terrace_reuse_78c249d8.json)

Windows 六入口长测 606.337 秒，战斗活动 96/96，关键节点释放 96/96。最差完整分钟 P95/P99 13.811/24.370 ms，工作集和私有字节较热身后分别变化 +34.8、+36.7 MiB，十分钟验收通过。自定义驻守进场重进最大 337.3 ms，全场最大进场间隔 337.3 ms。 实例画面、操作和十分钟门槛本轮均通过，复用实现纳入稳定开发分支。 [六入口长测](../qa/battle_entry_timing_20261116/windows_candidate_78c249d8_mode_soak_600.json)

## 2026-11-24 祝家庄送伤员回营保留原令

PC 任务栏「送伤员回前营」只派待令伤员。已有据守、绕路或归营令继续执行。路线暂时不通的人留在原处，提示按实际成功派遣人数显示。无人待令时显示玩家当前的停止键。

Windows 候选 27f65984 继续正式 Build 26752476 衍生的前营旧档。隔离夹具短暂标记一格不可通行，点击只派三名可达伤员，并保留绕路和据守。恢复通路后单独补派一人，明确停止另两人后再次派遣。暂停保存并独立重启，六名在途伤员按原路实际归营，宋江收军获七人全返演义，旧槽拦截通过。三个隔离离线成品进程共 66 项通过，四语提示与按 960×540 启动的窗口均已验证。 [Windows 验收收据](../qa/campaign_siege_20261116/windows_zhu_wounded_preserves_orders_27f65984.json)

## 2026-11-24 自定义驻守首帧 Canvas 回调细分

Windows 候选 9ddf9a11 在 1280×720 Vulkan Forward+ 短混测 332.755 秒，53 次实际进退和关键节点释放通过。9 次进入自定义驻守，最长绘制间隔 102.092 ms。此前的 379 和 718 ms 峰值在这次采样中未出现。

九次从场景就绪至绘制前信号均为 42.127–48.641 ms，首末 Canvas 绘制信号之间为 41.739–48.221 ms。每次都观察到梁山入口发出绘制信号至寨门信号的 11.287–13.972 ms，以及布景信号至下一个节点的 10.275–11.545 ms。这些是相邻信号的间隔。旧台地网格复用试验已通过画面对照，两个旧十分钟帧时门槛均未通过，补丁能干净应用到当前源码。 [Canvas 复测收据](../qa/battle_entry_timing_20261116/windows_custom_defense_canvas_profile_9ddf9a11.json)

## 2026-11-24 江州撤回保留后卫命令

PC 任务栏「撤回岸上好汉」只下令给待令的岸上队员。后卫继续据守或改道。没有待令人员时，提示显示玩家当前绑定的停止键。

Windows 候选 9ddf9a11 继续正式 Build 26752476 衍生的燕顺留岸档。实际点击保留据守、改道、原选区和镜头，改绑 J 后四语均显示 J。明确停止燕顺后再次召回，在途存档可独立重启，燕顺按原令登船。玩家另点开船，演义 4/4，旧槽与结算摘要通过后验。三个隔离离线成品进程共通过 52 项，窗口按 960×540 启动。 [Windows 验收收据](../qa/campaign_pursuit_20261116/windows_jiang_return_preserves_orders_9ddf9a11.json)

## 2026-11-24 Windows 自定义驻守长帧复测

旧候选 2ff9a3e5 的 718.215 ms 进场停顿中，从场景就绪至第一次绘制前信号为 367.334 ms，随后至首帧完成为 26.680 ms。候选 ea18f2cf 的隔离 Windows 单模式复测 29 次，最长 148.368 ms。六入口短混测共进退 35 次，其中自定义驻守 6 次，最长 378.872 ms。这次从场景就绪至绘制前信号耗时 226.515 ms，同区间 Windows 主线程 CPU 时间界限为 171.875–187.500 ms。原 718 ms 峰值尚未复现，现有采样定位到绘制前的区间，具体函数仍待细分。

单模式的关键节点释放通过 29/29，工作集和私有字节较热身后分别增加 150.5、153.7 MiB，均超出 128 MiB 回落门槛。混测释放通过 35/35，两项增量为 +21.8、+22.3 MiB。两组都以正常速度、1280×720 和 Vulkan Forward+ 运行。 [原生分段与 CPU 计数收据](../qa/battle_entry_timing_20261116/windows_custom_defense_tail_profile_ea18f2cf.json)

## 2026-11-24 黄泥冈一键集合

七车十一担交齐后，PC 任务栏可点「送待令同伴去西冈口」。只给尚未到达的待令同伴下移动令。据守、改道和已经到场的人保留原令。先行收队仍由西侧旗标办理。

Windows 候选 ea18f2cf 从 Steam Build 26873421 来源的七人到齐档继续。实际移出两人，分别据守和改道，再用鼠标点击集合，仅派仍待令的白胜。在途保存和独立重启后释放两人并发出集合令，八人到场获得演义 4/4。另一份原档按西侧旗标先行收队，完成核心胜利和演义 3/4。四语按钮和提示通过，按 960×540 窗口参数启动时按钮完整可用，已结算旧槽正确拦截。五个隔离离线成品进程共通过 115 项，路线布置及结算使用四倍速。 [Windows 验收收据](../qa/campaign_transport_groups_20261116/windows_huangnigang_quick_rally_ea18f2cf.json)

## 2026-11-24 Windows 黄泥冈货车指令整合候选六入口长测

Windows 候选 `2ff9a3e5` 实跑 606.031 秒，六入口 96 次进出。战斗活动 96/96，关键节点释放 96/96，战役进度字节一致。最差完整分钟 P95/P99 7.737/15.883 ms。十分钟验收通过。 结束菜单节点 74 个，较首轮结束 +0 个。孤立节点 0 个。工作集和私有字节分别较首轮结束 +23.9、+27.5 MiB。 六入口最大进场绘制间隔 718.2 ms，出现在 custom_defense，其中与「场景就绪至战场首帧」阶段重叠 394.0 ms。 本次使用隔离离线窗口与一倍速。 [十分钟成品收据](../qa/battle_entry_timing_20261116/windows_candidate_2ff9a3e5_mode_soak_600.json)

## 2026-11-24 黄泥冈批量出冈保留原指令

PC 任务栏「送已装货的车出冈」只派待令车辆。已在交付、手动改道和据守的货车继续原令。全车有令时，提示显示当前绑定的停止键。停止指定车辆后可重新派遣。

从 Steam Build 26873421 的本机成品跑出七车满载档，使用 Windows 候选 2ff9a3e5 继续。一次点击只派四辆，原交付、改道和据守未变。960×540 的按钮布局及改绑 J 后的四语提示通过。再保存并用独立进程恢复，按 J 释放两辆后再次派出，七车十一担实际交付，八人集合，演义 4/4。已结算旧槽被拦截，原槽摘要一致。4 个隔离离线 Windows 进程共通过 91 项，结算段使用四倍速。 [Windows 验收收据](../qa/campaign_transport_groups_20261116/windows_loaded_cart_order_preservation_2ff9a3e5.json)

## 2026-11-24 Windows 迷雾双版短测

同一夹具各执行一次六入口短测，每版 20 次进出。实战活动、关键节点释放和战役进度文件读回均通过。候选 7d5e25ef 两个完整分钟的最高 P95/P99 为 13.971/26.557 ms，开发基线 9017cb7e 为 23.788/45.348 ms。基线第二分钟超出 16.7/33.3 ms 门槛，本轮到此保留短测结果。此前候选十分钟验收未通过，迷雾试验仍留在本地试验分支。 [短测收据](../qa/battle_entry_timing_20261116/windows_fog_short_control_7d5e25ef.json)

## 2026-11-24 Windows 战争迷雾刷新复用

Windows 迷雾同步试验保留定向对照和完整帧时记录。

经典驻守、高俅关的原生同态对照通过 39 项。画面纹理、逻辑格、剩余时间与敌人显隐逐项一致。真实进出场的 99 次刷新中有 32 次复用视野。就地对照的整次刷新耗时中位数在视野来源同格时下降 89.7%–95.5%，跨格对照变化 -1.4% 至 +72.2%。跨格的正数表示节省，负数表示增加。 [原生视野对照](../qa/battle_entry_timing_20261116/windows_fog_refresh_7d5e25ef.json)

原生六入口候选 7d5e25ef 正常速度运行 605.188 秒，88/88 次交战及 88/88 次关键节点释放通过，战役进度字节一致。完整分钟最高 P95/P99 为 96.559/259.364 毫秒，十分钟验收未通过，见失败记录。 随后同机以相同夹具运行开发基线 130 秒，完整分钟最高 P95/P99 为 51.990/124.810 毫秒。 [六入口长测](../qa/battle_entry_timing_20261116/windows_candidate_7d5e25ef_mode_soak_600.json)

候选第 2 分钟的交战长帧覆盖全部六条路线，基线短对照的两个完整分钟均超标。实现和原生对照夹具保存在本地试验分支 `codex/windows-fog-refresh-20261124`。

## 2026-11-24 Windows 密集小队单位分离

Windows 战况中，48 至 63 个机动单位平均每个已占用的空间格超过 2.5 个单位时，使用既有批量分离算法。占位和通行边界用本次开发基线逐步对照。

原生成品竞技场六组 53 单位的实时站位，位置对照逐一相同。单次分离中位耗时下降 10.8%–40.4%。现行开发基线的 105 项位置与状态检查通过，合计 82,872 次坐标比较。两次原生竞技场进场用相同战况逐步比较 480 个物理步，位置和推挤后的状态均一致。其中 465 步触发新版分支，分离耗时中位数每步 1.561 → 1.287 毫秒。独立启动的两版战况摘要存在差异，原始对照见收据。 [位置与成品对照](../qa/battle_entry_timing_20261116/windows_compact_separation_9017cb7e.json)

Windows 候选 9017cb7e 正常速度运行 602.672 秒，六入口活动与关键节点释放均通过 95/95，存档字节一致。完整分钟最高 P95/P99 为 15.166/26.926 毫秒，十分钟验收通过。 同包首次长测也留档，完整分钟最大 P95/P99 为 38.207/91.390 毫秒。 紧接着用同一夹具跑开发基线的前两分钟，最高 P95/P99 为 10.768/27.308 毫秒。这组短对照用于复核帧时环境。 [六入口长测](../qa/battle_entry_timing_20261116/windows_candidate_9017cb7e_mode_soak_600.json) [首次长测](../qa/battle_entry_timing_20261116/windows_compact_separation_first_soak_9017cb7e_600.json)

## 2026-11-24 Windows 交战慢帧分段

开发基线 f76e44fd 与台地试验 d09f8f4f 各跑约四分钟，同样的六入口均进退 38 次。完整交战中的 35 个长帧里，34 个的最长区间位于开始绘制之前，其中 18 个落在物理信号到空闲信号，16 个落在空闲信号到绘制前。31 个长帧之间执行了至少两步物理更新。分段记录用于定位耗时。

另开分项计数。竞技场一帧 70.8 毫秒，物理区间 42.6 毫秒，其中单位逻辑 17.7 毫秒，单位分离 13.2 毫秒。经典驻守一帧 91.8 毫秒，物理区间 41.5 毫秒，其中单位逻辑 15.1 毫秒，空间网格 6.6 毫秒，战争迷雾 6.5 毫秒。分项在隔离原生窗口用现有 Battle 与 Unit 计数器测得。

独立 60.0 秒复验核对了原生验收脚本修正后的逐局物理步数。以前的移植脚本改写了快照键，导致活动收据打印进程累计值。修正后 10 局每局 355–365 步，均有实际交战并释放关键节点。 [Windows 分段收据](../qa/battle_entry_timing_20261116/windows_play_frame_phases_f76e44fd_d09f8f4f.json)


## 2026-11-24 Windows 梁山入口台地绘制复用

Windows 本地试验复用梁山台地网格。六入口验收未通过，候选结果保留。

两份预设在八个隔离 Windows 进程交替运行，共 32 次实际菜单进出。重进时点击到首帧中位数 188.0 → 175.9 毫秒，最长绘制间隔中位数 109.9 → 97.2 毫秒，就绪到开始绘制中位数 47.5 → 36.6 毫秒。第一组首进点击到首帧中位数 530.4 → 578.3 毫秒。另以相反顺序补跑 8 个独立进程，两组共 16 次首进的中位数为 511.1 → 489.8 毫秒，完整样本和各阶段见收据。 [新旧成品及渲染验证](../qa/battle_entry_timing_20261116/windows_liangshan_terrace_reuse_d09f8f4f.json)

另在实际预设入口给绘制回调计时，重进时梁山入口首绘中位数 13.11 → 0.61 毫秒。新版首次创建网格，之后 14 次复用。同为 Vulkan Forward+ 的 1280×720 单独渲染夹具验证两种布局的新建和复用画面像素一致。改动高度或图集区域会重新创建。关闭批处理时仍走原图元路径，淘汰缓存后仍在场的节点可以继续绘制。

六入口正常速度长测 603.328 秒，交战活动 95/95，关键节点释放 95/95，战役进度字节一致。完整分钟最大 P95/P99 16.479/38.952 毫秒。工作集和私有字节从首轮收尾到终点变化 +37.0、+42.5 MiB，孤立节点 0 个。十分钟验收未通过，见原始失败项。本轮自定义驻守最大单次进场间隔 329.1 毫秒。此前偶发长停顿继续单独观察。 [六入口长测](../qa/battle_entry_timing_20261116/windows_candidate_d09f8f4f_mode_soak_600.json) 同包首次长测 P95/P99 峰值分别为 20.682/57.679 毫秒，超过门槛。超标分钟的慢帧主要处于交战阶段。独立复测结果另记，保留两次完整数据。 [首次长测](../qa/battle_entry_timing_20261116/windows_terrace_first_soak_d09f8f4f_600.json)

首轮超标分钟有 159 个长于 33.3 毫秒的绘制间隔，其中 124 个在交战。复测超标分钟有 128 个，其中 95 个在交战。两次第 65 次自定义驻守的进场最长间隔分别为 109.6、128.3 毫秒。两轮都通过战役进度和关键节点释放核对。实现保存在本地试验分支 `codex/windows-terrace-experiment-20261124`。 Windows OpenGL Compatibility 的台地画面对照、缓存范围与淘汰检查同样通过，日志保留引擎关于 GLES3 2D MSAA 的提示。

## 2026-11-24 自定义驻守首帧绘制与主线程取样

使用候选 f76e44fd 成品跑两轮六入口十分钟。第一轮 95 次进退，第二轮 96 次，均进入交战、释放关键节点并保留战役进度字节。第 65 次自定义驻守分别测得 199.5 和 116.7 毫秒绘制间隔。第一轮场景就绪至开始绘制 123.5 毫秒，该段主线程累计执行时间按采样估计约 109–141 毫秒。

第二轮自定义驻守最长绘制间隔 235.8 毫秒，出现在第 95 次进场。场景就绪至开始绘制 77.2 毫秒，开始绘制至首帧完成 5.9 毫秒。期间观察到 237 个画布绘制信号，最大相邻观察间隔为 20.0 毫秒，介于 liangshan_entrance.gd 和 liangshan_gate.gd。第二轮记录 14 次内存采样，0 次自定义驻守最长绘制间隔与采样时段重叠。

新增可选环境变量 CAMPAIGN_SOAK_ENTRY_DRAW_LEVEL，按关卡 ID 记录首帧画布回调顺序。进场信号模式同时标注了同步采样的起止。绘制信号表示观察边界，各回调的独占耗时需要另测。两轮均在 1280×720 的隔离 Windows Vulkan Forward+ 窗口运行。第二轮有额外绘制信号观察，数值用于归因。历史 521.4 和 651.8 毫秒峰值保留在收据中。第二轮 16 次自定义驻守有 15 次最大相邻绘制间隔落在梁山入口与寨门之间。另从实际保存预设菜单对入口回调直接计时，16 次正常进退全部通过。重进时该回调中位数 11.74 毫秒，其中台地几何构建 11.42 毫秒。这组采样刻画的是常见首绘成本，两个历史超长间隔仍单独跟踪。 [Windows 绘制追踪](../qa/battle_entry_timing_20261116/windows_cycle11_draw_cpu_f76e44fd.json)


## 2026-11-24 自定义驻守 Windows 地图分段加载

Windows 从已保存预设开始自定义驻守时，在加载画面内准备地形、寻路和布景。预设数值仍在正局部署时应用。

按两组相反顺序在八个隔离 Windows 进程走原配置菜单，共 32 次。首进点击到首帧中位数从 459.4 到 436.2 毫秒。最长绘制间隔中位数首进从 234.6 到 154.8 毫秒，重进从 133.5 到 95.3 毫秒。重进总耗时中位数从 166.5 到 167.0 毫秒。重进从挂载到就绪的中位数从 86.3 到 46.8 毫秒，就绪至开始绘制从 41.2 到 42.5 毫秒。轮流选两份保存预设四次，核对了各自的初始金、技能半径和治疗值、波次数及首波时间。取消待挂入战场时地图和场景释放并恢复原帧率上限，可重新选关。自定义驻守、经典驻守、黄泥冈和高俅关的地形像素与地图摘要逐项一致。 [实际预设对照](../qa/battle_entry_timing_20261116/windows_custom_defense_prepared_map_f76e44fd.json)

成品 f76e44fd 六入口标准长测运行 601.901 秒，交战活动 94/94，关键节点释放 94/94。最差完整分钟 P95/P99 15.907/32.601 毫秒。结束时工作集和私有字节较首轮变化 +38.2 和 +45.0 MiB，孤立节点 0 个，十分钟验收通过。自定义驻守重进的本轮最长间隔 651.8 毫秒，六入口峰值 651.8 毫秒出现在自定义驻守。 [六入口长测](../qa/battle_entry_timing_20261116/windows_candidate_f76e44fd_mode_soak_600.json)

此前 521.4 毫秒峰值的就绪至开始绘制为 191.6 毫秒。旧候选的 56 次混合进退复跑中，该模式最大绘制间隔 153.3 毫秒，该次就绪至开始绘制 48.1 毫秒，开始绘制至画出首帧 3.8 毫秒。两种采样分别保留，偶发长停顿继续跟踪。两轮标准长测的最大间隔都落在第 11 轮第 65 次进场。新候选该次场景就绪到开始绘制 399.1 毫秒，开始绘制到首帧完成 21.9 毫秒。180 秒短测只覆盖到第 10 轮。实际预设菜单另做插桩重进，场景就绪至地图首次绘制回调中位数 0.2 毫秒，地图和布景各自绘制回调为 7.9 和 10.4 毫秒。

## 2026-11-24 高俅关 Windows 地图分段加载

Windows 选关开始高俅关时，在加载画面内准备梁山地形、寻路和布景。开场对白、部队和任务在场景挂载后初始化。

八个隔离 Windows 进程按两种交错顺序走原菜单，共 32 次出征。首进最长绘制间隔的中位数从 234.5 到 187.3 毫秒，重进从 134.5 到 95.1 毫秒。点击到战场首帧中位数首进从 438.1 到 442.6 毫秒，重进从 164.9 到 162.4 毫秒。每版 4 次首次、12 次重进，全部走完开场并发出右键移动。取消后地图和战场释放，恢复原帧率上限，再出征可正常开战。高俅关的地表像素、布景、阴影和静态寻路摘要一致，黄泥冈和经典驻守作为对照。Steam 正式 Build 26873421 的高俅关旧档完成继续、再保存和独立重启，共 25 项通过。 [出征对照与分段](../qa/battle_entry_timing_20261116/windows_gao_prepared_map_27e27e9f.json)

候选 27e27e9f 的六入口标准长测运行 600.810 秒，正常交战活动 96/96，节点完整释放 96/96。最差完整分钟 P95/P99 为 6.469/11.168 毫秒。结束时工作集和私有字节较首轮分别变化 +18.6 和 +23.6 MiB，孤立节点 0 个。十分钟验收通过。本轮高俅关重进最长间隔为 98.8 毫秒，黄泥冈重进为 87.2 毫秒。六入口峰值 521.4 毫秒，出现在自定义驻守。上一候选高俅关 664.4 毫秒和黄泥冈 520.7 毫秒仍作为偶发停顿的跟踪样本。自定义驻守峰值在第 65 次进场，场景就绪至开始绘制 191.6 毫秒，绘制开始至首帧完成 10.1 毫秒。该分段用于下一轮定位。 [六入口十分钟收据](../qa/battle_entry_timing_20261116/windows_candidate_27e27e9f_mode_soak_600.json)

另外，上一候选的两关复跑共 46 次进退。高俅关 158.7 毫秒的最长间隔，主线程累计执行时间按采样夹取得约 141–156 毫秒。该次复跑没有重现此前的两次峰值。上一候选的插桩重进样本中，地形与寻路、布景、HUD、部队部署的中位数分别为 11.7、27.9、14.7 和 6.7 毫秒。开局插桩脚本加载会增加整体等待。该插桩短测的工作集和私有字节回落超出门槛，判定保留在分段收据。

## 2026-11-24 黄泥冈 Windows 地图分段加载

Windows 从菜单开始黄泥冈时，加载画面先画出，随后在最后一帧加载画面前准备地形、寻路和场景物件。开场对白、部队和任务在场景挂载后按原入口初始化。

四个隔离 Windows 进程各走原菜单四次，共 16 次。首进点击到战场首帧的中位数为 457.5 → 378.0 毫秒。重进最长绘制间隔的中位数为 101.2 → 84.0 毫秒。每版两个首次样本、六个重进样本。各次均走完三页对白，并发出首条右键移动。加载期间替换菜单可释放地图和战斗场景，恢复原帧率限制，再次出征可开战。黄泥冈和经典驻守的初始地形、五套寻路网格、地表和单位摘要一致。Steam 正式 Build 26873421 的黄泥冈旧档通过继续、再保存和独立重启共 25 项检查。 [黄泥冈出征对照](../qa/battle_entry_timing_20261116/windows_huangnigang_prepared_map_fb1da805.json)

候选 fb1da805 的标准六入口长测运行 604.646 秒，实际战斗活动 95/95，节点释放 95/95。最差完整分钟 P95/P99 为 12.965/28.773 毫秒。结束工作集和私有字节较首轮分别变化 +34.1 和 +41.6 MiB，孤立节点 0 个。本轮黄泥冈首进与重复进场的最大绘制间隔分别为 154.4 和 520.7 毫秒。六入口总峰值 664.4 毫秒，出现在高俅关。验收通过。 [六入口十分钟收据](../qa/battle_entry_timing_20261116/windows_candidate_fb1da805_mode_soak_600.json)

另一次读取高度纹理和检查两个开场的短测里，候选结束工作集和私有字节分别高于首轮 139.0 和 139.8 MiB，超过 128 MiB 门槛。该短测与六入口标准长测各保留原判定。两次独立标准长测中，黄泥冈重进最长绘制间隔的中位数分别为 105.8 和 85.7 毫秒，单次峰值分别为 406.7 和 520.7 毫秒。新候选的峰值发生在地图已提前准备好的第八轮。它跨越 HUD、部队部署与首帧绘制，仍需区分各段的实际耗时。

## 2026-11-24 PC 本局信息复制与剪贴板占用反馈

暂停和结算的「复制本局信息」在 Windows 确认能读回时显示已复制。剪贴板被占用时显示「复制失败，点此重试」。原候选在占用时会误报成功。候选 acc67e63 通过独立不可见窗口站复测，受控占用时外部读回为空，按钮正确提示重试。解除占用后，暂停和结算四语共 8 次实际点击，Windows UTF-16 文本经换行归一后与对应本局信息逐份一致。两轮的交互桌面剪贴板序号和格式数量均一致。测试使用 1280×720 隔离原生窗口和受控战报，结算面板由验收场景打开。 [Windows 剪贴板验收收据](../qa/battle_entry_timing_20261116/windows_feedback_clipboard_retry_acc67e63.json)

## 2026-11-24 最新 Windows 候选六入口十分钟整合验收

候选 bdafa9ee 在 1280×720 Vulkan Forward+ 隔离 Windows 窗口以正常速度运行 600.995 秒，六入口共进退 95 次。实战活动 95/95，对应节点释放 95/95。战役进度字节一致。最差完整分钟 P95/P99 为 12.688/32.117 毫秒。收尾时工作集与私有字节较首轮分别变化 +33.5、+39.8 MiB，孤立节点 0 个。十分钟验收通过。黄泥冈单次进场最长绘制间隔为 406.7 毫秒。 [六入口长测收据](../qa/battle_entry_timing_20261116/windows_candidate_bdafa9ee_mode_soak_600.json)

上一候选 2656b5f0 的首轮和结束私有内存为 1879.4、2044.8 MiB。此次分别为 2003.6、2043.4 MiB。两次保留各自的门槛判定。

回查此前 13 份同分辨率 Vulkan 六入口十分钟收据。四次触发私有内存门槛的样本，从首轮返回到第一个完整分钟已增加 130.7–137.8 MiB。从第一个完整分钟到结束再增加 28.4–36.3 MiB。其余九次同一区间为 21.1–46.7 MiB。采样说明这四次的主要增量出现在首轮返回到第一分钟。第一个完整分钟可能仍在战斗中，原回收门槛继续按菜单返回的基线判定。

## 2026-11-24 最新 Windows 候选八章续玩回归

候选 bdafa9ee 用正式 Build 26873421 先前实机生成的八份开局档逐章继续。通过原小地图指令移动同一战场单位，再从暂停保存。独立进程读回新档，核对原部队、血量、位置、路径、军资、地形摘要和任务事件。16 个隔离离线 Windows 进程共通过 200 项，原始首代槽与首代账本逐份按 SHA-256 复核一致。 [八章隔离成品回归](../qa/battle_entry_timing_20261116/windows_current_public_26873421_campaign_migration_bdafa9ee.json)

## 2026-11-24 高俅关 PC 任务栏付费重募刘唐

载刘唐的船沉没后，PC 任务栏可点「付费重募刘唐」。忠义堂按正常费用排队，玩家可继续指挥已选中的部队。资源不足沿用训练提示。成功排队后收起按钮，训练完成才在岸上出阵。

Windows 候选 bdafa9ee 从正式 Build 26873421 来源的双船撤离档继续。按普通玩家指令迎敌，原载船被官船击沉，火攻战果保留。960×540 的四语按钮均处于可点击区域。保存待重募状态并独立重启，实际点击支付 175 金、34 木，原选择和镜头保持，额外触发仍只扣一次费用。在训练途中再存，独立重启后实际出阵一人并正常收兵，演义 3/4。再次继续时，已结算旧槽被拦截。四个隔离离线 Windows 成品进程共通过 68 项。战斗使用四倍速自动指令，资源不足单独用受控点击验证。 [Windows 验收收据](../qa/campaign_naval_recovery_20261116/windows_gao_recruit_liu_tang_bdafa9ee.json)

## 2026-11-24 高俅接应船沉没后的 Windows 续玩

从 Steam Build 26873421 来源的已撤船档正常继续，送仍载刘唐的阮小二船进入交战水域。官船在 585.95 游戏秒击沉原船，火攻撤离保留。原忠义堂支付 175 金、34 木，在重募排队时用暂停菜单保存。独立重启保留原队列、计时、资源和火攻战果，于 627.22 游戏秒观察到一名新刘唐出阵，随即正常收兵，演义 3/4。第三进程拒绝已结算旧槽，战役记录与存档指纹一致，关闭提示后返回主菜单。三次隔离离线 Windows 成品进程通过 41 项，使用四倍速自动下达正常玩家指令。 [Windows 验收收据](../qa/campaign_naval_recovery_20261116/windows_gao_late_loss_resume_2656b5f0.json)

## 2026-11-24 Windows 六入口内存采样对照

同机按旧、新、新、旧顺序启动四个隔离 Windows Vulkan Forward+ 进程，1280×720、正常速度。四次共 56 次实际进退，每次返回菜单测量进程私有字节、工作集和私有提交区大小。四次均完成实战动作与关键节点释放，结束孤立节点为 0，战役进度字节一致。

短测结束私有内存，5efd3fb0 为 2011.0、2022.9 MiB，2656b5f0 为 2010.8、2017.7 MiB。四次首次观察到 128 MiB 私有提交区的返回点依次为经典驻守、自定义驻守、经典驻守、高俅关。四次高俅首进的区间还各新增 8 个 32 MiB 私有提交区。采样粒度为相邻两次返回菜单间隔，分配归属仍待定位。

已有两次十分钟长测的结束私有内存约为 2053.9、2044.8 MiB，首轮返回时相差约 125.5 MiB。短测用于定位变化时点，2656b5f0 的原十分钟内存回落判定继续为未通过。 [Windows 内存采样与原长测对照](../qa/battle_entry_timing_20261116/windows_classic_defense_memory_checkpoints_2656b5f0.json)

## 2026-11-24 经典驻守分帧候选长测

Windows 候选 2656b5f0 在 1280×720 Vulkan Forward+ 一倍速离线运行 601.127 秒。六入口共进退 96 次，实战活动通过 96 次，关键节点释放 96 次。战役进度字节一致。完整分钟最大 P95/P99 为 7.577/12.763 毫秒。十分钟验收未通过。经典驻守 16 次进场的最长停顿为 109.1 毫秒。全轮最长进场绘制间隔为 211.5 毫秒，出现在黄泥冈。另从实际菜单验过 20 波、60 波及随机 1 和 999 波的选项、开战与第一条移动。 [六入口十分钟收据](../qa/battle_entry_timing_20261116/windows_candidate_2656b5f0_mode_soak_600.json)

## 2026-11-24 经典驻守加载帧

Windows 经典驻守复用原本最后一帧加载画面。地图与布景先在场景树外准备，同一棵地图随后挂入正局。实测这一帧仍显示加载提示，战斗随机状态与 HUD 在挂入后初始化。覆盖相同的 30 波、开局部队和经济，七个实际入口覆盖世界初始化和首条移动。地形像素、网格、地形格和高度逐项一致，经典驻守的三套初始通行网格和布景也一致。在地图已准备、战局尚未挂入时换回主菜单，待挂入地图和战局释放，144 FPS 设置恢复，随后可正常重新进入。

新旧版八个独立 Windows 进程按两组相反顺序共进行 32 次正常开战和返回。首进最长停顿中位数 198.5 → 149.2 毫秒，重进 134.8 → 91.7 毫秒。点击到首帧中位数首进 387.3 → 377.3 毫秒，重进 164.7 → 160.4 毫秒。隔离离线成品 1280×720 Vulkan Forward+，计时对照两版均为 60 FPS 上限。开发稳定分支采用 2656b5f0 的实现。 [经典驻守首帧与布局对照](../qa/battle_entry_timing_20261116/windows_classic_defense_prepared_map_2656b5f0.json)

## 2026-11-24 地形首绘候选六入口长测

Windows 候选 5efd3fb0 以 1280×720 Vulkan Forward+ 一倍速完成 602.211 秒隔离离线运行。六入口进退 96 次，实战活动通过 96 次，关键节点释放 96 次。战役进度字节一致。完整分钟最大 P95/P99 为 10.265/18.805 毫秒，均出现在第 9 分钟。十分钟验收通过。最长进场绘制间隔为 525.9 毫秒，出现在经典驻守。 [六入口十分钟收据](../qa/battle_entry_timing_20261116/windows_candidate_5efd3fb0_mode_soak_600.json)

## 2026-11-24 自定义驻守真实菜单与地形首绘

从「驻守战 → 加载自定义配置」打开实际保存的预设。八个独立 Windows 进程各做一次首进和三次重进，按旧、新、新、旧和新、旧、旧、新轮换。32 次均核对预设、正常开战、移动指令、返回和战役进度。最长停顿中位数首进 238.5 → 214.5 毫秒，重进 139.0 → 128.2 毫秒。点击至首帧中位数首进 441.6 → 427.1 毫秒，重进 171.7 → 160.8 毫秒。首进点击至战场挂载中位数为 198.3 → 209.6 毫秒。首进到首帧的最慢单次由 475.0 变为 519.0 毫秒，挂载前等待仍有波动。

Windows 成品试验让地形首绘复用同一纹理的图集分格，并在拼网格时复用每格的两组 UV 坐标。四个另外带探针的进程中，地图首绘回调中位数 12.09 → 7.45 毫秒。七个实际菜单入口的地形像素、网格、地形格碰撞和高度摘要均一致，同时覆盖原逐格绘制。像素对照隔离地形层，固定材质时间。渲染调整进入稳定分支，六入口长测结果已另行记录。 [配置菜单与地形首绘对照](../qa/battle_entry_timing_20261116/windows_custom_defense_terrain_first_draw_5efd3fb0.json)

## 2026-11-24 PC 六入口及黄泥冈进场复测

Windows 候选 49a27a43 以 1280×720 Vulkan Forward+ 一倍速实跑 602.079 秒。六入口 95 次进退，全部通过实战活动、节点释放和战役进度字节核对。最差完整分钟 P95/P99 为 11.048/20.365 毫秒。结束菜单孤立节点 0 个，工作集和私有字节较首轮结束增加 31.4、35.6 MiB。自定义驻守首进仍有一次 469.5 毫秒绘制间隔。

黄泥冈试验为任务和战报的 390 条四语短句复用同次登记中相同模板与参数类型的校验。四语翻译表共 27,416 条键值逐条对照一致，六种异常批次返回相同错误并保持登记的原子性。四个独立 Windows 进程交替跑黄泥冈时，本关定义阶段首进中位数 14.6 → 15.8 毫秒，重进 13.4 → 11.0 毫秒。点击至首帧的中位数分别为 726.6 → 891.6、127.8 → 137.5 毫秒。样本来自带阶段探针的隔离 Windows 离线成品。由于两种条件下首帧耗时都增加，本次保留原实现。 [十分钟验收](../qa/battle_entry_timing_20261116/windows_candidate_49a27a43_mode_soak_600.json) [黄泥冈四进程对照](../qa/battle_entry_timing_20261116/windows_huangnigang_phrase_format_c6f3c895.json)

## 2026-11-24 大名府 PC 开枷指令

大名府南门和牢院都打开后，PC 任务栏出现「派人开枷」。柴进和乐和已入牢时，从这两人中派待令者。强攻路线可派最近的可达待令友军。可见守军会阻止派遣。下令保留镜头、选中队伍和其他单位的命令，右键旗标仍可手动办理。

从 Steam 正式 Build 26873421 的受控乔装档出发，在旧候选分别打到火号和强攻的开枷前节点。Windows 候选 49a27a43 完成两条路线。火号线在途保存、独立重启后由原柴进开枷，两人撤出，演义 3/3。强攻线由就近枪兵开枷，两人撤出，核心胜利、演义 0/3。三次隔离离线进程共 62 项通过，火号线覆盖 960×540 四语。真人操作体验及 Steam 云档另验。 [Windows 大名府开枷验收](../qa/campaign_coordination_20261116/windows_daming_pc_unlock_49a27a43.json)

## 2026-11-24 江州 PC 解缚指令

江州打倒两名刽子手后，PC 任务栏新增「派人救宋江」「派人救戴宗」。每次点按派一名就近待令友军到对应旗标，仍需到场和完成原解缚过程。已在执行命令、据守或排队的队员保留原指令。重复点击不改令，S 可单独取消并重新派人，右键旗标仍可手动办理。

Steam 正式 Build 26873421 的江州开局档在旧候选实战打停行刑后保存。Windows 候选 5935f70f 继续此档，在 960×540 窗口验证四语按钮和两道在途命令。再保存及独立重启后，两人按原路线解缚，实际护送经白龙庙并登船，核心胜利及演义 4/4。先前边打边收队的回合完成核心，因具名好汉伤亡仅得 3/4，后续实跑先清码头再收队。三次通过的隔离离线进程共 51 项，Steam 前台与云存档另验。 [Windows 江州解缚验收](../qa/campaign_pursuit_20261116/windows_jiangzhou_pc_rescue_5935f70f.json)

## 2026-11-24 当前候选六入口十分钟验收

Windows 候选 dfe197b3 用 Vulkan Forward+ 以 1280×720、一倍速离线运行 601.167 秒。六入口 94 次进退全部有实际战斗活动、释放关键节点并保留进度原值。十分钟验收未通过。第 8 分钟 P95 为 20.701 毫秒，门槛为 16.7 毫秒。第 5 分钟的最高 P99 为 32.161 毫秒，在 33.3 毫秒门槛内。第 8 分钟，正常战斗的 9,549 个绘制间隔中有 843 个超过 16.7 毫秒，慢帧分布在多个入口的对战阶段。工作集和私有字节较首轮结束分别增加 29.8、37.0 MiB，内存回落通过，结束菜单孤立节点为零。进场峰值出现在自定义驻守重进。加载提示在 3.7 毫秒画出，随后最长绘制间隔为 754.1 毫秒，和地图节点至 HUD 的阶段重叠 283.7 毫秒，和场景就绪至战场首帧的阶段重叠 308.1 毫秒。 [十分钟验收收据](../qa/battle_entry_timing_20261116/windows_candidate_dfe197b3_mode_soak_600.json)

同一候选在独立诊断进程用阶段探针覆盖六入口 8 次进出。黄泥冈首次挂载至就绪为 144.6 毫秒，其中单位及道具部署 45.6 毫秒、HUD 构建 41.5 毫秒。同进程重进时部署 20.3 毫秒、HUD 构建 14.1 毫秒。单独把部署步骤拆开测量，以确认枣车、人物初始化及道具读盘各自的占用。 [分段诊断收据](../qa/battle_entry_timing_20261116/windows_candidate_dfe197b3_mount_stages.json)

在同一冻结包用四个独立进程交替诊断。黄泥冈七辆枣车和一只枣筐的资源路径、位置及尺寸一致。出征后一次加入八张后台纹理请求，部署中位数由 38.8 毫秒降至 14.9 毫秒，点击至首帧由 666.3 毫秒增至 708.2 毫秒，最长绘制间隔由 516.9 毫秒增至 532.0 毫秒。每组两次，时间含分段探针开销。本次方案未采用。 [预读对照收据](../qa/battle_entry_timing_20261116/windows_candidate_dfe197b3_cart_prefetch_trial.json)

## 2026-11-24 正式版与当前候选的七入口进场复测

正式 Build 26873421 和当前 Windows 候选 dfe197b3 各用两个独立进程，七个入口首进和重进共 56 次，均能下令并返回主菜单，战场节点均释放，隔离战役进度字节一致。以每版两次的中位数比较，14 组里 13 组战场首帧更快。黄泥冈首进首帧由 531.1 毫秒降至 445.3 毫秒，自定义驻守首进由 248.5 毫秒增至 262.6 毫秒。候选最长绘制间隔为 248.0 ms，出现在黄泥冈首进，覆盖场景挂载到就绪及首帧绘制。经典驻守首进有一次加载提示到 78.7 ms 才画出。两项分别追查战场初始化与确认后加载提示前的等待。本机隔离离线采样，启动检查就绪后同顺序复测。Steam 登录前台、真人操作体验及当前候选十分钟长测仍待验。 [成品进场收据](../qa/battle_entry_timing_20261116/windows_entry_compare_26873421_dfe197b3.json)

## 2026-11-24 快活林两条路线通关

从同一份正式版开场档验证零饮酒到店和四处饮酒到店。两路均通过实战反击、说清退店条件、施恩接店。零饮酒路线在接店途中保存，独立继续结算 3/4，四处饮酒路线结算 4/4。 [Windows 通关验收](../qa/campaign_counter_window_20261116/windows_kuaihuolin_pc_duel_terminal_dfe197b3.json)

## 2026-11-24 快活林饮酒与到店指令

快活林开打前，PC 任务栏可点「去下一家饮酒」或「到店挑衅」。前者每次只派武松走一处酒望，后者可跳过剩余酒望，武松到店办理后才引出蒋门神。停止和改道沿用原指令。 [Windows 验收收据](../qa/campaign_counter_window_20261116/windows_kuaihuolin_pc_road_dfe197b3.json)

## 2026-11-24 高俅押堂与结算

从同一候选的第 3 代返港档继续。刘唐按原令上岸，舰队实战打停座船，张顺接俘。PC 任务按钮派岸军和高俅同行，在途存为第 4 代。独立进程沿原令押堂，演义 4/4 入账，另一次重启拦截旧槽。 [Windows 结算验收](../qa/campaign_fire_readiness_20261116/windows_gao_pc_terminal_9289bd84.json)

## 2026-11-24 高俅火攻后的撤船与返港

举火后点击「撤出接应船」，阮小二、阮小五各驶向安全水域。两船到齐、压退附近官船后，才完成撤离。可再点「送刘唐返港」，让载他的原船靠回主码头；到场且登陆点安全才下船。 [Windows 验收收据](../qa/campaign_fire_readiness_20261116/windows_gao_pc_naval_retreat_9289bd84.json)

## 2026-11-24 经典驻守旧档跨版本

正式 Build 26873421 的经典驻守档在第 1 波可以保存。修复版本身份拦截后，候选 6164ba82 用同一原档继续、下达移动、等第 2 波实际进攻后再存，独立重开读回第 2 代。八章开局档也在同一成品复验。 [Windows 续玩验收](../qa/battle_entry_timing_20261116/windows_classic30_public_26873421_migration_6164ba82.json)

## 2026-11-24 从 Steam 正式版续玩八章

正式 Build 26873421 逐章用普通菜单开战保存。候选 11118952 逐章继续、下达小地图移动、等原单位实际移动后再存，最后由独立进程续玩第 2 代存档。24 个原生进程通过，八份第 1 代原档及八份账本的原始字节一致。 [八章 Windows 验收](../qa/battle_entry_timing_20261116/windows_current_public_26873421_campaign_migration_11118952.json)

## 2026-11-24 大名府火号指令

牢内接应到位后，PC 任务栏可直接派时迁前往翠云楼。按原行军在途保存，独立重开后实际举火。 [Windows 成品验收](../qa/campaign_coordination_20261116/windows_daming_send_fire_11118952.json)


## 大名府恢复乔装后接回火号路线

补验乔装恢复后到火号夺门、撤出二人和单次结算。独立重开确认旧槽拦截。 [Windows 成品验收](../qa/campaign_coordination_20261116/windows_daming_cover_to_victory_55c580d5.json)


## 2026-11-24 大名府潜入反馈

PC 角色面板显示即将识破、暴露返回、安全等候和实际恢复倒计时。已在成品验证保存和独立续玩。 [Windows 成品验收](../qa/campaign_coordination_20261116/windows_daming_disguise_55c580d5.json)


## 2026-11-24 黄泥冈寻路烘焙成品对照

补验当前 Windows 出征流程。每版四次的单独烘焙为 1.72 → 0.31 ms，五套寻路网格摘要一致。 [Windows 成品对照](../qa/battle_entry_timing_20261116/windows_compiled_nav_bake_93b2e9bd.json)


## 2026-11-24 祝家庄伤员撤离

接入伤员险情提示、时迁优先定位和收起任务时的顶部提示。修正旧档读取与 960×540 英语、日语按钮遮挡。Windows 成品 93b2e9bd 两个隔离进程合计通过 67 项。 [Windows 成品验收](../qa/campaign_siege_20261116/windows_zhu_evacuation_danger_93b2e9bd.json)


## 2026-11-24 祝家庄的偏门交接

祝家庄 PC 任务栏区分孙立赶路和旗标接应。正门已牵制守军时，提示同时说明需要维持压力。偏门可通行后改为「查看 · 偏门」，点击把镜头移到入口，队伍和原命令留在玩家手中。内应开门和器械破偏门都可显示入口。Windows 候选 2f60fd63 的三个隔离进程通过 72 项。孙立在途存档、重启后实际到场接应并开门，开门后再存及独立重启仍可点定位。四语读回和 960×540 定位按钮布局通过。强攻显示入口使用受控状态核对。

另走实战内应路线，在 452.75 游戏秒核心胜利，实际训练下单 51 次，演义 3/3。观察到正门牵制下的接应提示，偏门开后正门尚完整。使用正常经济与队伍指令，四倍速自动执行。首轮内应成功但撤离时迁阵亡，复验采取先清撤路再救人的打法。真人首玩与重玩待验。 [Windows 成品验收](../qa/campaign_siege_20261116/windows_zhu_side_handoff_2f60fd63.json)


## 2026-11-24 Windows 重开与下一关免重复校验

Windows 候选 a1bd61b0 的暂停重开、结算重打和下一关复用重新核对后的启动身份。每条入口各实测一次，点击至首帧暂停重开 5.16 → 0.16 秒、结算重打 5.08 → 0.14 秒、下一关 5.13 → 0.34 秒。取消重开仍回到同一局。重开后生成独立的新战斗，原进度未被改写。结算按钮使用受控胜负夹具。缺少预校验来源时原完整校验正常工作。 [实际按钮验收](../qa/battle_entry_timing_20261116/windows_campaign_reentry_a1bd61b0.json)

输入修复候选 48a6082d 的默认 Vulkan 六入口正常速度实跑 606.138 秒。97 次战斗活动及节点释放通过，战役进度字节一致。最差完整分钟 P95/P99 5.909/9.543 ms。工作集和私有字节较首轮结束分别变化 +33.0、+34.2 MiB，十分钟验收通过。前一 Vulkan 样本首轮和结束的私有字节为 1881.3、2041.1 MiB，本轮为 1999.8、2034.0 MiB。两轮结束读数接近，增量差异主要来自首轮基线。 [十分钟验收收据](../qa/battle_entry_timing_20261116/windows_candidate_48a6082d_mode_soak_600.json)


## 2026-11-24 战场桌面点选坐标

黄泥冈旧包收到实际左键事件时，战场读取了另一处即时指针位置，未选中点击目标。桌面战场现在用每个按键事件带来的位置处理左键按下和抬起，右键沿用同样的坐标换算。Windows 候选 48a6082d 在 1280×720 和 960×540 隔离窗口，用单击选中开场武将并直接右键下令。两种尺寸的 Shift 加选、再次点击移除、双击、拖框选择和 A 加左键攻击移动均通过。候选另走通六入口 12 次进出、实际战斗活动和节点释放，进度字节一致。测试包含窗口内事件和受控站位，实体键鼠体验另验。 [原生输入验收](../qa/battle_entry_timing_20261116/windows_pc_left_click_event_position_48a6082d.json)


## 2026-11-24 PC 编队镜头与 Vulkan 场景对照

PC 双按数字编队键现在把镜头对准当前选中的队员。驻军和已撤离成员不会把镜头拉走。没有可选队员时镜头留在原地。驻军出塔后可以用原编队键重新选中。同一窗口内按键夹具在旧包复现三个镜头偏差，Windows 候选 7e775856 通过对应检查。候选另走通六入口 12 次进出及现场活动，战役进度字节一致。 [原生编队复测](../qa/battle_entry_timing_20261116/windows_pc_control_group_camera_7e775856.json)

在候选 9c2b299d 的三个独立 Vulkan 短测中，保持高俅关先开、黄泥冈随后。现行画面在高俅首局观察到一批 8 个 32 MiB 私有提交区。切回梁山旧路径后，这批地址最早出现在切到黄泥冈的采样窗。同时切回黄泥冈旧路径，仍在这一交接时间窗看到 8 个。这两组对照包含画面和布局差异，采样无法区分退出原战场和挂载下一战场的先后归属。三组的 36 次进出、战斗活动、节点释放和档案检查通过。 [Vulkan 场景对照](../qa/battle_entry_timing_20261116/windows_candidate_9c2b299d_layout_vulkan_memory.json)


## 2026-11-24 Windows 十分钟渲染对照与八章旧档复验

同一 Windows 候选 9c2b299d 改由 D3D12 Forward+ 在隔离桌面按原门槛实跑 606.744 秒。六入口 97 次进出，节点释放 97 次，实际战斗活动 97 次。战役进度字节一致。最差完整分钟 P95/P99 为 7.503/11.859 ms。工作集和私有字节较首轮结束分别变化 +35.5、+32.9 MiB，通过原十分钟门槛。最长进场绘制间隔 248.6 ms。结果来自这台 RTX 4060 Laptop GPU，游戏默认渲染设置仍为 Vulkan Forward+。 [D3D12 长测收据](../qa/battle_entry_timing_20261116/windows_candidate_9c2b299d_d3d12_mode_soak_600.json)

同一候选用默认 Vulkan Forward+ 离线读取正式 Build 26752476 的八章原始开局存档。每章从主菜单继续，在暂停菜单保存退出，再用独立进程继续第 2 代存档。第 6 关另用受控战败验证终局写入和再启动拒绝旧槽。合计 18 个渲染进程通过，原有 8 份存档与 8 份运行账本的初始记录字节一致。初次隔离运行遇到着色器缓存目录创建错误，缩短验收临时目录后从原件重跑。本项覆盖本机离线续玩，Steam 云档和真人操作另验。 [八章旧档收据](../qa/battle_entry_timing_20261116/windows_candidate_9c2b299d_legacy_26752476.json)

同机另用默认 Vulkan 将梁山布景加载、像素校验和实际进场分开采样。在菜单用原生产逻辑加载、校验 15 张布景贴图，再走六入口原流程。菜单、预读后、校验后、高俅首进前后采样的 32 MiB 私有提交区数量依次为 20、19、19、19、27。高俅首进前后出现 8 个新地址，8 个在最后一场战斗中采样仍有提交。这次短测把持久增量缩小到实际高俅进场附近。采样无法判定具体分配模块。 [Vulkan 分段采样](../qa/battle_entry_timing_20261116/windows_candidate_9c2b299d_vulkan_scenery_memory.json)

## 2026-11-24 Windows 渲染后端内存对照与最新候选长测

最新 Windows 候选 9c2b299d 用默认 Vulkan Forward+ 在隔离桌面以 1280×720、一倍速实跑 600.9 秒。六入口 96 次进出，实际战斗活动 96 次，关键节点释放 96 次。战役进度字节一致。最差完整分钟的 P95/P99 为 7.43/10.90 ms。工作集和私有字节分别较首轮结束增加 161.2、159.8 MiB。工作集和私有字节均超过 128 MiB 回收门槛，十分钟验收未通过。最长单次进场绘制间隔 213.4 ms。 [十分钟验收收据](../qa/battle_entry_timing_20261116/windows_candidate_9c2b299d_mode_soak_600.json)

使用同一 Windows 成品 f6d0dbf5 做了 8 个隔离进程对照。每次六入口运行至少 70 秒，高俅按两种顺序排在第一或第六。每次都执行开战、实际战斗活动和返回菜单。高俅首局观察到的 32 MiB 私有提交区数，Vulkan 四个条件分别为 8、8、8、8，D3D12 Forward+ 和 OpenGL Compatibility 四个条件为 0、0、0、0。Vulkan 的四个条件覆盖两种进场顺序、关闭 4× MSAA 和将渲染设备的传输缓冲上限调至 32 MiB。改变抗锯齿或缓冲上限后，32 MiB 私有提交区仍出现。兼容渲染器明确报告当前不支持 2D MSAA。采样来自 RTX 4060 Laptop GPU 这台 Windows 电脑。结果定位到 Vulkan 路径与高俅首次进场的组合，具体分配模块和回收时机仍待确认。两种单参数变体为本机诊断。前次 f6d0dbf5 未通过的十分钟内存验收记录继续有效。 [渲染内存对照](../qa/battle_entry_timing_20261116/windows_candidate_f6d0dbf5_renderer_memory_split.json)

## 2026-11-24 收起信息抽屉时显示操作提示

战斗中在信息抽屉勾选「在主界面显示操作提示」，收起抽屉后会立即显示键鼠提示。再次打开抽屉会隐藏提示，关闭开关后收起仍保持隐藏。先前成品 f6d0dbf5 在 1280×720 四语下复现了勾选后收起仍隐藏。Windows 候选 9c2b299d 从原主菜单进入黄泥冈，在 960×540、1280×720、1920×1080 隔离窗口各验证简中、繁中、英语、日语。十二组提示均显示在窗口内，文本与当前语言和键位匹配。六入口短测 15 次进出均通过，战役进度字节一致。 [验收收据](../qa/battle_entry_timing_20261116/windows_keyboard_help_after_drawer_9c2b299d.json)

## 2026-11-24 Windows 地面图集候选十分钟复测

Windows 开发候选 f6d0dbf5 用 Vulkan Forward+ 1280×720 实跑 606.4 秒，六入口共进出 97 次。战斗活动 97/97，关键节点释放 97/97。十分钟验收未通过。工作集和私有字节各增加 162.6 MiB，超过 128 MiB 回收门槛。完整分钟中最高 P95/P99 为 6.19/8.58 ms。战役进度字节一致，结束菜单节点 74 个，孤立节点 0 个。最长进场绘制间隔为 226.3 ms，出现在经典驻守。测试使用隔离 Windows 离线档案。 [逐分钟收据](../qa/battle_entry_timing_20261116/windows_candidate_f6d0dbf5_mode_soak_600.json)

107.1 秒短测对同一成品采样了 119 次。第一次挂载高俅战场时，在同一个约一秒的采样区间出现 8 个各 32 MiB 的私有提交区，短测最后一次采样仍全部存在。两次长短测的首轮基线相差约 135 MiB，结束时私有字节分别为 2039 和 2024 MiB。分配归属和可回收性仍待验证。 [内存分段收据](../qa/battle_entry_timing_20261116/windows_candidate_f6d0dbf5_memory_step.json)

## 2026-11-24 黄泥冈进场长帧与图集预读

采用原出征路径的 Windows 对照包从挂载到场景就绪的中位数是 144.8 ms，就绪到首个绘制前信号 43.4 ms，首次绘制前后信号间隔 11.9 ms。同包细分探针测得布景初始化 40.1 ms，HUD 挂入 38.1 ms，单位部署 23.4 ms。单是 HUD 底栏构建就占 20.1 ms。分段探针在挂载前有额外编译耗时，成品耗时比较沿用原场景。

黄泥冈七个地面小景共享图集。后台准备这一份资源后，同包各三轮的首次用图耗时 21.9 → 0.6 ms，地图布景摆放 23.6 → 2.5 ms。两份独立导出包的所有对照均核对了七个小景的路线、位置、裁切和尺寸。

原场景的独立成品对照，直接出征每版四轮，点击到首帧 397.6 → 356.5 ms，到首个移动指令 519.9 → 455.6 ms，最长绘制间隔 214.1 → 186.2 ms。音乐就绪后每版两轮，点击到首帧 371.7 → 353.3 ms，到首个移动指令 505.2 → 472.6 ms，最长绘制间隔 211.8 → 180.5 ms。以上均报告中位数。Windows 开发候选 f6d0dbf5 采用这项调整。

图集尚在后台读取时触发退出，进程返回 0，战场未挂入，战役进度保持一致。六入口短测 94.8 秒，15 次进出均通过，进度文件校验一致。测试使用隔离桌面的 Windows 离线成品。 [Windows 验收收据](../qa/battle_entry_timing_20261116/windows_ground_atlas_attach_f6d0dbf5.json)

## 2026-11-24 Windows 黄泥冈地表预读复测

在 Windows 出征的逐资源观察中，前两次直接出征累计等待地表贴图中位数 187.1 ms。同包对照各四次，菜单首帧后后台读取干土和林地两张共用贴图，使点击时已缓存的贴图由 0 张变为 2 张，地表组等待 108.1 → 0.1 ms。该指标按实际收集顺序计时，动画与头像同时在加载。

独立导出的两版各实跑四次直接出征和四次音乐就绪后出征。直接出征首帧 395.2 → 380.6 ms，首个移动指令 513.9 → 498.1 ms，加载提示到挂载 198.7 → 158.1 ms。首张启动提示到菜单可用 1353.0 → 1361.5 ms，到首个移动指令 1894.4 → 1899.1 ms。音乐就绪后出征的首帧 421.0 → 393.6 ms，首个移动指令 539.4 → 504.6 ms。最长绘制间隔中位数在两个条件分别为 195.8 → 206.9 ms 和 210.1 → 213.9 ms。候选 e66d5047 采用这两张贴图的提前读取。进场的最长绘制间隔仍需单独处理。

两张贴图仍在加载时退出，隔离进程返回 0，音频资源释放，存档字节一致。六入口短测 94.7 秒、15 次，均可进场和返回，战役进度保持一致。本次计时来自隔离 Windows 离线进程。 [Windows 验收收据](../qa/battle_entry_timing_20261116/windows_startup_surface_prefetch_e66d5047.json)

## 2026-11-24 战场地形图与 Windows 进场

Windows 地形实验从连续像素数据生成高度图和地表权重图，保留写入着色器的格式。八章和边界夹具完成 72 组高度、136 组地表对照。CPU 高度、插值、岸线保护和 GPU 像素逐字节一致，存档高度段沿用原值。黄泥冈的高度图生成 3.240 → 1.486 ms，自然地表权重 4.475 → 3.876 ms。高俅的高度图生成 6.266 → 2.200 ms。 Windows 实验 8ede7f8d 与现行候选各经四个独立 Vulkan 720p 进程测量。黄泥冈点击出征至首帧的中位数 421.0 → 447.6 ms，最长绘制间隔的中位数 194.7 → 207.5 ms，加载画面至挂载 215.0 → 237.0 ms。等背景音乐就绪后再出征，各两个进程的首帧中位数为 475.4 → 527.8 ms。十二次均正常开战、下达首条移动并返回。六入口短测 15 次，正常开战、战斗活动及关键节点释放通过。黄泥冈和高俅的 Build 26752476 实战旧档各通过继续、再存及独立重启，原档摘要在四个进程后保持一致。两种出征条件的首帧中位数均增加，开发分支继续采用现行候选。出征观察器将主要差异定位在战场挂载前，记录的是渲染帧上请求列表清空的时点。 [地形与成品对照](../qa/battle_entry_timing_20261116/windows_terrain_images_8ede7f8d.json)

Windows 候选 5b4b89ea 的六入口长测通过。602.401 秒内进退 96 次，战斗活动、关键节点释放和战役进度字节检查全部通过。最差完整分钟 P95/P99 为 6.019/10.993 ms。黄泥冈出现一次 213.6 ms 的进场间隔，最大重叠段为 HUD 至首个单位。 [六入口长测](../qa/battle_entry_timing_20261116/windows_candidate_5b4b89ea_mode_soak_600.json)

## 2026-11-24 祝家庄偏门接应与 Windows 成品复测

正式 Build 26873421 的正门强攻、偏门接应均走普通菜单并实际获胜。南营分别出击 6 队、1 队，演义分别为 1/3、3/3，两条路线均显示四语重玩建议。首轮正攻采样引用已耗尽的金矿，修正采样后同一正式包重跑通过。

祝家庄 PC 任务栏新增「派孙立去偏门」。只发孙立本人，正门队伍、选择和镜头保持。道路受阻时保留原指令，重复点击保留在途路线，可用停止或改令接管。孙立要实际到场并完成原接应时间，军队随后由玩家指挥进入。候选 5b4b89ea 完整跑通北矿、断援、正门佯攻、按钮派令、偏门入庄并获胜。本局在时迁归营后收军，演义 2/3。另在两个 Windows 进程实点按钮、暂停保存与继续，保存前后同一孙立、原路点和命令摘要一致，从北侧就位后实际续走开门。原营直接出发的对照中，孙立被守军击杀。 [祝家庄验收收据](../qa/campaign_siege_20261116/windows_zhu_side_dispatch_5b4b89ea.json)

Build 26873421 对照 Windows 候选 5b4b89ea，每包两个独立进程、Vulkan Forward+ 720p。黄泥冈点击至战场首帧中位数 416.5 → 389.2 ms，点击至加载画面 14.1 → 10.8 ms，最长单次绘制间隔的中位数 222.6 → 198.7 ms。四次均完成原出征、首条移动及回菜单，战役进度字节一致。四个样本用于整包对照。 [黄泥冈成品对照](../qa/battle_entry_timing_20261116/windows_nav_entry_compare_5b4b89ea.json)

## 2026-11-24 战场寻路烘焙

战场创建时按地图行合并同类地形，批量设置水陆寻路的通行状态和移动权重。Windows 同进程对照覆盖八章和一张离散压力图。144 次新建及同尺寸重烘焙的五套网格逐格一致，包含建筑临时阻挡的复位。八章首次烘焙中位数降幅为 78.9%–85.4%，黄泥冈从 3.321 ms 降至 0.540 ms。驻守寻路 955 项通过，源码在 Vulkan 窗口走完六种入口共 9 次，正常开战和关键节点释放均通过。进场首帧耗时仍需用成品对照。 [寻路对照与入口短测](../qa/battle_entry_timing_20261116/windows_map_bake_row_spans_20261124.json)

## 2026-11-24 正式版四语战斗反馈

正式 Build 26873421 的快活林在隔离 Windows 窗口验证四语暂停与结算。720p 和 1080p 合计 68 项通过，包括首次与重复暂停、继续、按钮布局、当前内容版本和最近五条战报。输入来自窗口内部事件。系统剪贴板及实体键鼠待验。 [四语窗口收据](../qa/battle_entry_timing_20261116/windows_published_26873421_feedback_layout.json)

## 2026-11-24 正式版高俅水战长测

正式 Build 26873421 的高俅水战以默认 Vulkan Forward+、1440×900、标准特效和一倍速跑满十分钟。三波水陆交战均触发，付费排产 18 艘战船，13 项完整性检查通过。P95/P99 为 9.565/11.929 ms，达到 16.7/33.3 ms 门槛。最长一帧 98.793 ms，第 8 分钟有 42 帧超过 33.3 ms。 [正式版水战收据](../qa/campaign_sustained_performance_20261116/windows_published_26873421_default_water_600.json)

## 2026-11-24 正式版八章旧档回归

从 Build 26752476 原生实战保存的八个第 1 代档和账本各取一份，按上轮发布样本逐文件核对 SHA-256。Build 26873421 以普通玩家菜单继续、暂停再存、独立进程重读。18 个进程全部成功，原槽及对应账本保持原字节。野猪林另外覆盖受控败局终结和重启拒绝旧槽。实跑为隔离 Windows 离线窗口，真人首通和真实新奖励另验。 [旧档回归收据](../qa/battle_entry_timing_20261116/windows_published_26873421_legacy_matrix.json)

## 2026-11-24 正式版 PC 六入口长测

从本机 Steam Build 26873421 复制并核对七个发布文件，在 Vulkan Forward+ 1280×720 隔离桌面按一倍速运行 604.766 秒。六入口进退 96 次，战斗活动、关键节点释放和隔离战役进度字节检查通过。最差完整分钟 P95/P99 为 14.501/31.088 ms。工作集和私有字节较首轮回菜单分别增加 23.7、30.4 MiB。黄泥冈单次最大绘制间隔 215.6 ms。 [验收收据](../qa/battle_entry_timing_20261116/windows_published_26873421_mode_soak_600.json)

## 2026-11-24 Steam 正式版和 GitHub 整理

Steam Windows 正式 Build 26873421 已核验。发行来源 `ee9f29f5`，七文件完整干净下载，原生隔离启动通过。四语补丁说明已公开。 [发布与验收](STEAM_UPDATE_20261124.md) 更新首页、版本历史、Steam 白名单、文档索引和发布 QA。

## 2026-11-24 黄泥冈开场读取

黄泥冈 Windows 开场后台准备七张商客头像。对白按场上人物的外观直接取图，省掉随后会被覆盖的吴用普通头像。本版成品不再读入那张 1.63 MiB 的导入纹理。开场三页、七名好汉的头像路径与原版一致。 同机四次普通菜单出征中，点击至战场首帧中位数 505 → 490 毫秒，每版两次。进程启动至主菜单可操作的中位数为 7.31 → 7.80 秒。确认减少一次读取，整体耗时仍需更多样本。 六种菜单入口各首进和重进一次，12 次均能开战、下达首条移动并返回。祝家庄和高俅等开场共核对 26 页实际头像或占位。Steam 前台、云档和十分钟帧时另验。 [开场读取与进场数据](../qa/battle_entry_timing_20261116/windows_opening_portrait_entry_ee9f29f5.json)

另一轮试验将整个战场场景与开场素材并行读取。黄泥冈首帧中位数 580 → 602 毫秒，每版三次。四进程 48 次模式出入和黄泥冈、高俅两次加载中退出通过。祝家庄与高俅部分样本更快，黄泥冈和 1v1 的首进增加，本轮交付采用减少头像读取的改动。 [开场读取与进场数据](../qa/battle_entry_timing_20261116/windows_opening_portrait_entry_ee9f29f5.json)

## 2026-11-24 黄泥冈批量装货

黄泥冈 PC 任务栏可点「送待令空车去装货」。每辆待令空车前往自己的装车点。已在路上、改道或正在据守的车辆保持原命令。可用 S 停止，随后重新下令。到场才装货，出冈与最后集合仍各由玩家决定。

正式 Build 26752476 的酒计实战档有七辆空车，其中一辆已驶向装车点。Windows 候选 42604585 从主菜单继续。960×540 四语下，一次点击派出四辆待令车，原装货令、改道和据守均保留。之后停止三辆并重新下令，在途从暂停菜单保存退出。独立重启继续原七条路线，七车实际装货，再下令出冈并集合，运出十一担，演义 4/4。四个隔离离线进程共 87 项通过，含终局旧档拦截。真人试玩和此候选的 Steam 前台与云档待验。 [Windows 空车装货验收](../qa/campaign_transport_groups_20261116/windows_empty_cart_dispatch_42604585.json)

## 2026-11-24 黄泥冈首次出征分段复查

Windows 拆包候选 104ae848 与内嵌候选 fb368b0f 用八个隔离原生进程复测同一黄泥冈出征。菜单就绪即出征时，点击至战场首帧中位数 467 → 564 毫秒，加载提示至挂载 223 → 301 毫秒。等八首背景音乐就绪后再出征，分别为 432 → 477 和 219 → 256 毫秒。每种条件两次，首个加载提示均约 14 毫秒。额外等待主要集中在场景挂载前，复测尚不足以区分数据读取、资源解码与线程调度。 [出征分段对照](../qa/battle_entry_timing_20261116/windows_split_sortie_phase_control_104ae848.json)

## 2026-11-24 Windows 六入口长测

Windows 拆包候选 104ae848 在 1280×720 Vulkan Forward+ 隔离原生窗口以一倍速切换六入口，实跑 603.751 秒。95 次均通过正常开战、实际战斗活动和关键节点释放，战役进度字节一致。结束菜单节点 74 个、孤立节点 0 个。工作集和私有字节较首轮结束分别增加 43.2、49.3 MiB，均在现有回收阈值内。第 3 分钟 P95/P99 达到 18.803/46.758 毫秒，超过 16.7/33.3 毫秒门槛，十分钟帧时验收未通过。全部进场中最长绘制间隔出现在高俅，为 286.4 毫秒，其中与地图节点至 HUD 阶段重叠 135.8 毫秒。 [六入口原生长测](../qa/battle_entry_timing_20261116/windows_mode_soak_600_104ae848.json)

## 2026-11-24 Windows 拆包候选

本机四次隔离对照中，主菜单可操作中位数从 10.80 秒降至 7.49 秒，点击出征到战场首帧从 429 毫秒增至 584 毫秒。 拆包版的存档身份同时校验 EXE 与 PCK。启动前替换 PCK 会保留原档并提示版本不匹配，运行中替换 PCK 会阻止进入战斗并提示重启。 正式 Build 26752476 的连环马旧档可在候选版继续。投石车南路指令、S 停止、右键改道、途中再存与独立进程续玩均通过，实战演义达成 4/4。 Steam 前台、云档、其他模式进场和真人试玩仍待用此候选验收。 [Windows 拆包验收](../qa/battle_entry_timing_20261116/windows_split_payload_and_resume_104ae848.json)

## 2026-11-24 PC 首帧与背景音乐

Windows 候选 fb368b0f 先绘制菜单，再在后台合成曲目和转换 PCM。按旧包、新包、新包、旧包运行四个离线成品进程，首张进度画面中位数 11.15 → 9.67 秒，主菜单可操作中位数 12.68 → 11.06 秒。新版首张菜单画面已绘制后 302–304 毫秒开始播放首曲。普通战役开战切换战曲，回菜单恢复经营曲。8 首固定种子音轨 PCM 数据逐字节一致，首曲合成期间退出亦通过。

上一轮用相同内容试验了 Windows EXE 和 PCK 分离，调用 Windows 创建进程至返回的中位数从 5.01 秒降至 0.33 秒。上一版 fb368b0f 的试玩包维持内嵌布局，存档身份绑定 EXE。 [Windows 启动与音频验收](../qa/battle_entry_timing_20261116/windows_startup_music_and_pack_fb368b0f.json)

## 2026-11-23 PC 模式切换内存

六入口十分钟长测第 1 分钟私有字节较热身后增加 137.8 MiB，第 8 到第 10 分钟变化 +0.09 MiB。随后分别在上一个 Windows 包 1ccb8af6 和新版 bf99bd12 走两轮相同入口，逐次返回菜单取进程内存。从第一轮至第二轮末，旧包工作集和私有字节增加 7.5、8.4 MiB，新版增加 4.3、4.2 MiB。新版两轮之间，最大单段私有字节增长出现在返回经典驻守后的采样，增加 2.3 MiB。新版长测热身点的私有字节为 1883.6 MiB，逐次短测首轮结束为 2006.0 MiB。每版一次短测，记录显示首轮采样的内存存在较大差异，完整十分钟内存验收仍待通过。 [逐次返回采样](../qa/battle_entry_timing_20261116/windows_mode_memory_followup_bf99bd12.json)

## 2026-11-23 PC 启动到出征

以正式版、候选、候选、正式版的顺序运行四个独立 Windows 进程。在共用的系统文件缓存下，进程启动到首次画出进度提示与主菜单可操作的中位数分别为 9533.1/9207.9 和 10838.1/10495.9 ms，进程启动到黄泥冈出征按钮显示为 10866.6/10522.4 ms。点击出征到画出加载提示、战场首帧、首次下令画出分别为 15.3/14.3、407.4/392.0、521.8/498.0 ms。四次实际点进正常战役，通过游戏选兵接口选中单位后均能用右键移动，隔离战役进度字节一致。 本机 Steam 安装的清单和六个文件摘要与 Build 26752476 一致。本次启动计时从游戏进程创建开始，使用原主场景和隔离离线档，读对白时间和 Steam 客户端前台体验另验。 [启动与出征收据](../qa/battle_entry_timing_20261116/windows_fresh_process_startup_bf99bd12.json)

## 2026-11-23 PC 六入口十分钟复测

从最新版离线试玩 ZIP 的干净解包复验六入口进退、回收与十分钟帧时。

Windows 候选 `bf99bd12` 实跑 602.669 秒，六入口 96 次进出。战斗活动 96/96，关键节点释放 96/96，战役进度字节一致。最差完整分钟 P95/P99 6.071/8.297 ms。十分钟验收未通过，原因保留在收据。结束菜单节点 74 个，较首轮结束 +0 个。孤立节点 0 个。工作集和私有字节分别较首轮结束 +172.9、+174.1 MiB。高俅直接进场共 16 次，重进首帧中位数 257.2 ms，进场最长绘制间隔 172.4 ms。该次场景挂载到就绪用 101.8 ms。六入口最大进场绘制间隔 340.6 ms，出现在黄泥冈，其中与「地图节点至 HUD」阶段重叠 88.3 ms。在隔离 Windows 离线窗口按一倍速进场。Steam 前台与真人体验待验。 [十分钟成品收据](../qa/battle_entry_timing_20261116/windows_mode_soak_600_bf99bd12.json)

## 2026-11-23 连环马一键南侧绕行

大破连环马击溃十二骑后，展开任务栏即可点「投石车绕南侧」。选中投石车时派选中的，未选时派空闲的。投石车沿南缘到敌营东边，玩家可用 S 停止、右键改道，并自行决定抓韩滔与攻营的先后。

用正式 Build 26752476 在普通战役里生成十二骑已破的本地存档。Windows 候选 bf99bd12 从该档继续，验过 960×540 四语按钮、保留现有命令、S 停止、右键改道、在途保存及独立进程恢复。两辆投石车在续玩后用 132.67 游戏秒沿南缘到位。步军随后生擒韩滔，明确下达攻城令后击破大营，自然通关并达成演义 4/4。五个隔离原生成品进程共 104 项通过。 [Windows 验收收据](../qa/campaign_cavalry_escort_20261116/windows_lianhuanma_southern_siege_bf99bd12.json)

## 2026-11-23 连环马同局演义 4/4

Windows 离线候选 1ccb8af6 从正常菜单开始新局，实际走完引骑、撤步和徐宁与钩镰手的近身合击，在 32.55 游戏秒完成教场后保存。独立重启原样读回军资、十二骑身份与两路计时。守住中军后逐骑记录先破阵再击溃，韩滔被擒，官军大营被毁，呼延灼退走。808.55 游戏秒通关，演义 4/4，中军剩 1500 生命。三进程共 37 项通过，终局旧档被拦截，存档和已入账的战果摘要一致。 [Windows 验收收据](../qa/campaign_cavalry_escort_20261116/windows_lianhuanma_all_four_seals_1ccb8af6.json)

## 2026-11-23 梁山布景加载帧分批校验

高俅、经典驻守和自定义驻守先显示加载画面，再用原像素校验逐批处理预读布景。同机四个原生进程对照中，高俅首次进场最长绘制间隔的中位数由 297.4 ms 变为 219.8 ms，场景挂载至就绪由 200.3 ms 变为 130.0 ms。点击到战场首帧由 422.7 ms 变为 420.5 ms。

六种普通入口各首进、重进，两版合计 48 次均可下令和返回，战斗场景释放，战役进度字节一致。经典驻守与自定义驻守另从独立进程首进和重进。高俅与两种驻守的布景、阴影和地表签名一致。高俅和自定义驻守在校验途中退出时均未挂入战场，恢复原 144 FPS 上限。 [Windows 进场验收](../qa/battle_entry_timing_20261116/windows_liangshan_loading_calibration_1ccb8af6.json)

## 2026-11-23 快活林收尾快捷操作

快活林打赢后，PC 任务栏可点「让施恩接店」直接交割，也可以先点「让武松说清条件」，谈妥后再接店。到旗标后仍需现场办理，可手动停止或改道。

从正式 Build 26752476 真实打赢蒋门神后的旧档继续。Windows 候选 `94629f93` 的 960×540 窗口四语操作通过，谈完派施恩途中保存并独立重启，原路到场结算演义 2/4。同一旧档另一份直接接店，演义 1/4。五个隔离进程共 97 项通过。 终局拒绝旧档一次，战役进度摘要一致。 [Windows 验收收据](../qa/campaign_counter_window_20261116/windows_shop_handover_94629f93.json)

## 2026-11-23 正式版与当前 Windows 进场对照

按正式版、候选、候选、正式版顺序运行四个独立 Windows 进程。六个入口各首进和重进一次，共 48 次。自定义驻守首进显示加载反馈的时间从 165.7 ms 降至 12.0 ms。最长单次进场绘制间隔在正式版和候选均出现在高俅首进，分别为 338.6 和 233.5 ms。祝家庄的两版首进首帧中位数分别为 349.4 和 355.1 ms。 [Windows 进场对照](../qa/battle_entry_timing_20261116/windows_release_compare_201c2c5f.json)

## 2026-11-23 江州送获救者登船

江州救下宋江、戴宗后，PC 任务栏可点「送获救者登船」。二人各走向自己的旗标，护卫继续原有指令。撤离途中仍可停止、改道或先走白龙庙。两人上船后由玩家决定何时开船。

候选 `201c2c5f` 从正式 Build 26752476 实战生成的双人登船前旧档继续。960×540 窗口点击一次后保存，独立重启按原路径完成登船，另下令撤回燕顺及开船，演义 4/4。再次继续时拒绝终局旧档。五个隔离进程共 73 项通过。 八条四语文案严格构建通过，本地试玩 ZIP 已干净解压并启动验证。 [Windows 验收收据](../qa/campaign_pursuit_20261116/windows_jiang_boarding_201c2c5f.json)

## 2026-11-23 Windows 经典驻守完整 30 波

离线候选 `cf173596` 正常 1 倍速运行经典驻守，核对原编制 778 名敌军。三次保存和独立恢复覆盖经营、两个技能的施法前摇、第二波切换。1040.00 游戏秒自然胜利，忠义堂 1500/1500。两次正常退出复验均拒绝终局旧槽，保留存档与本地账本字节。成功进程共 368 项通过。最差完整分钟 P95/P99 为 17.746/25.791 ms，两分钟 P95 高于 16.7 ms。 [Windows 验收收据](../qa/classic30_continue_20260909/windows_full_cf173596.json)

## 2026-11-23 同局续玩少一次保存确认

成功续玩后记录当前战斗引用和读入的存档指纹。仍是该战斗与该存档时，暂停菜单一次点击即进入原保存流程。新开战斗或存档已变化仍会询问。写入继续执行原记录代数和 SHA-256 校验。 [Windows 验收收据](../qa/battle_entry_timing_20261116/windows_same_checkpoint_resave_cf173596.json)

正式版野猪林旧档在歇脚途中一次点击再存，重启按原路径走完并通关。新开同一关的覆盖提示、取消、确认前与保存发起后两种存档变化均通过，较新的文件按字节保留。经典驻守第 0 波的有费生产队列同样通过两进程保存、读回和再存。八个 Windows 隔离进程共 142 项通过，已验证本地试玩 ZIP。

## 2026-11-23 野猪林救人后直接下令

PC 任务栏加入「带队去歇脚」「带队出林」。原四人在相送阶段等待玩家决定。一次点击直接下令并选中林冲，重复点击保留已在执行的同一命令。按停止可停下全队。 [Windows 验收收据](../qa/campaign_escort_arrival_20261116/windows_escort_shortcuts_42f13534.json)

正式版北路旧档用新按钮并在歇脚路上再存，重启沿原路径走完，四人出林、演义 3/3。另一份同源旧档直接出林，四人到齐、演义 1/3。候选四个隔离进程共 80 项通过，包含四语、窄窗及终局旧档拦截。Windows 本地试玩 ZIP 已验证。 [本地包目录](DIRECTORY_INDEX.md)

## 2026-11-23 Windows 黄泥冈重进复用地面图集

Windows 首次加载共用地面图集时保留一份纹理。黄泥冈下次出征沿用。原生对照中，重进道具及小景初始化中位数由 26.97 ms 降至 2.44 ms，点击到战场首帧由 250.98 ms 降至 230.45 ms。两版短测均有内存回收超限。新候选 `a8ba93b8` 六入口 603.7 秒、96 次进出验收通过，最差完整分钟 P95/P99 为 6.72/14.49 ms，内存回收通过。 [Windows 验收收据](../qa/battle_entry_timing_20261116/windows_ground_overlay_atlas_a8ba93b8.json)

正式 Build 26752476 黄泥冈旧档完成续玩、再存和重启，七个地面小景及原槽、账本一致。当前离线试玩 ZIP 通过八成员校验和干净解压后的启动短检。 [本地包目录](DIRECTORY_INDEX.md)

## 2026-11-23 黄泥冈布景进场分段

Windows 候选 `913ee3ec` 在隔离桌面完成两组黄泥冈进出诊断，共 17 次。五次细分重进中，环境初始化 37.6–40.4 ms，布景道具及地面小景占 26.6–28.6 ms。两组短测均有两项内存回收超限，混合入口偶发长帧仍待定位。 [诊断收据](../qa/battle_entry_timing_20261116/windows_huangnigang_environment_spans_913ee3ec.json)

## 2026-11-23 六入口进场长帧复查

Windows 候选 913ee3ec 使用六入口原顺序混跑 604.6 秒，共 96 次进出。战斗活动、关键节点释放和战役进度字节检查通过。最差完整分钟 P95/P99 为 6.7/11.9 ms。按现有十分钟验收阈值通过。1v1 共 16 次，最长进场绘制间隔 88.5 ms。历史峰值仍待复现定位。

本次六入口最长进场间隔为黄泥冈 413.0 ms，其中最大一段在地图节点到 HUD，覆盖 129.1 ms。这一局点击后 2.1 ms 画出加载提示，835.1 ms 画出战场首帧。信号用于观察时间边界。该间隔周边的 636 ms 采样窗口中，机器总 CPU 利用率约 85%，窗口也包含卡顿前后的活动。Steam 前台实测待验。 [Windows 混合入口分段收据](../qa/battle_entry_timing_20261116/windows_mixed_entry_phases_913ee3ec.json)

## 2026-11-23 黄泥冈强夺接力批量交付

Windows 候选 913ee3ec 补验黄泥冈强夺。吴用在实战中倒下，原第 2 车带两担落地。暂停保存并独立重启后，晁盖接回同一辆重车，公孙胜为第 3 车装货。任务栏点一次后两车各到原交付点，随后完成七车十一担并收拢幸存者，基础胜利、演义 0/4，终局旧档拦截通过。三个隔离 Windows 进程共 47 项。使用已有离线试玩包，真人体验和本候选 Steam 云档待验。 [Windows 强夺接力验收](../qa/campaign_transport_groups_20261116/windows_force_relay_dispatch_913ee3ec.json)

## 2026-11-23 黄泥冈批量交付货车

黄泥冈 PC 任务栏可点「送已装货的车出冈」，一次给待令货车下达各自的交付命令。车到旗标后仍要完成原交付，已在途的车保留原命令。玩家可随时停下和改道；取车、装货和最后集合仍按原规则办理。

从正式 Build 26752476 的酒计实战旧档继续。原有七辆车已装货，晁盖已在推第一辆车。候选 913ee3ec 点一次派出其余六辆，保留点在旗标边缘的原命令；旧档恢复默认滚动位置时，960×540 任务栏首次展开已完整显示按钮。途中保存重启后，七条独立命令照常把十一担交完，再由玩家令八人集合，正常结算演义 4/4。四个隔离 Windows 进程共 78 项通过。真人体验和当前候选 Steam 云档待验。 [Windows 黄泥冈验收](../qa/campaign_transport_groups_20261116/windows_loaded_cart_dispatch_913ee3ec.json)

## 2026-11-23 大名府一键撤伤员

大名府解枷且南门打开后，PC 任务面板可点「送伤员出城」。只向仍待撤且未在撤离途中的原伤员下达行军令。南门或接应地有可见守军时提示派战友清路。护卫命令、选区和镜头保持，玩家可手动改道。两人实际抵达且前营守住才结算。

正式 Build 26752476 的实际强攻旧档已撤出卢俊义。Windows 候选 5256f8d3 在 960×540 的任务栏点一次，让石秀向接应地行军。途中保存并用独立进程续玩，石秀沿原命令在 20.27 游戏秒抵达，基础胜利、演义 0/3，旧档拒绝重复结算。四个实战阶段共 56 项通过。另有 19 项原生受控检查，覆盖门未开、可见守军、部分伤员可达、停止后再下令。真人体验和当前候选 Steam 云档待验。 [Windows 大名府验收](../qa/campaign_wounded_selection_20261116/windows_daming_evacuation_5256f8d3.json)

## 2026-11-23 正式版八章存档与离线试玩包

Windows 候选 91ab70df 已用公开下载的 Build 26752476 从普通选关菜单在八章各生成一份开战初期存档。新版逐章继续、再存、独立重启，原第 1 代槽与运行账本的字节保留。野猪林另以受控失败提交原运行终局，重启后拒绝继续该旧槽。共 26 个隔离 Windows 进程退出 0。

本地试玩 ZIP 同时包含六个发行文件、启动器和试玩说明。干净解压和启动器短检通过。野猪林用同一离线启动参数经两个隔离实窗完成选关、移动、保存退出、重启续玩，原移动路径接着执行，共 51 项通过。 本批覆盖开战初期旧档及隔离离线运行。真人首玩、重玩、当前候选的 Steam 奖励和云档，以及实体键鼠和剪贴板另行验收。 [本地试玩与八章兼容收据](../qa/battle_entry_timing_20261116/windows_playtest_and_legacy_26752476_91ab70df.json)

江州完成码头收队且宋江、戴宗已登船后，PC 任务栏可点「撤回岸上好汉」。只向仍在岸上且尚未返程的可指挥好汉下令。码头有可见官军时提示先清开登船点。到场仍按原登船条件处理，出航由玩家决定。

Windows 候选 91ab70df 从正式版实战衍生的旧档继续。原五名好汉已登船，燕顺在岸上。点击一次给燕顺下令，在途保存。独立进程恢复原行军，燕顺实际抵达并登船。玩家另点击出航，演义 4/4，重复打开旧槽被拦截。三个隔离离线进程共 37 项通过。 [Windows 成品验收](../qa/campaign_pursuit_20261116/windows_jiang_return_party_91ab70df.json)

Windows 候选 a7529752 在隔离桌面针对经典 1v1 连续进出 25 次，全部完成开战、实际敌军下令及返回，战役进度字节一致。重进最长绘制间隔的中位数为 71.9 ms，全批最大为 111.0 ms。本次单模式复测未再出现 400 ms 以上的间隔，六入口混跑中出现的 463.2 ms 峰值仍需定位。 [1v1 进场记录](../qa/battle_entry_timing_20261116/windows_1v1_entry_followup_a7529752.json)

祝家庄攻破大营并解救伤员后，PC 任务栏可点「送伤员回前营」。快捷命令只派尚未归营且尚未在归营途中的伤员，玩家可手动停止或改令。

Windows 隔离源码场景通过 21 项定向检查，覆盖 960×540 四语布局、重复点击、手动停止、原路线行军及实际抵达后的演义判定。检查通过任务按钮的生产信号触发，使用受控战场状态。

Windows 候选 a7529752 从正式版实战衍生的前营旧档继续。原时迁已到，点击一次派回其余六人，在途正常保存。独立重启恢复原命令与路径，六人走回前营，再由宋江收军。七人全返演义单次本地结算，旧槽拒绝重复结算。三个隔离离线进程共 44 项通过。 [Windows 成品验收](../qa/campaign_siege_20261116/windows_zhu_wounded_return_a7529752.json) [定向检查](../qa/campaign_siege_20261116/README.md#pc-一键送伤员回前营)

在高俅一键押送的 Windows 包复验六入口进退、回收与十分钟帧时。

Windows 候选 `f6eab724` 实跑 607.780 秒，六入口 95 次进出。战斗活动 95/95，关键节点释放 95/95，战役进度字节一致。最差完整分钟 P95/P99 13.506/27.810 ms。十分钟验收通过。1v1 的最长进场绘制间隔为 463.2 ms，单次峰值继续跟踪。结束菜单节点 74 个，较首轮结束 +0 个。孤立节点 0 个。工作集和私有字节分别较首轮结束 +31.8、+36.6 MiB。高俅直接进场共 15 次，重进首帧中位数 292.2 ms，进场最长绘制间隔 290.6 ms。该次场景挂载到就绪用 183.7 ms。在隔离 Windows 离线窗口按一倍速直接进场。同机同期运行祝家庄短时源码检查和下一候选导出。实体操作、真人感受和 Steam 前台待验。 [十分钟成品收据](../qa/battle_entry_timing_20261116/windows_mode_soak_600_f6eab724.json)

高俅上岸后，PC 任务栏可点击「押送高俅回堂」。附近最近的一名空闲岸军与高俅同行，走快了会等高俅跟上。高俅可穿过同阵营人群，岸军不必移开让路。没有空闲岸军时定位高俅并提示如何叫人，正在据守的部队保留原命令。玩家仍可手动选人指挥。

Windows 候选 f6eab724 读入上一候选从正式 Build 26752476 实战产生的登岸等待档，保留原俘虏、火攻与登岸事件。在 960×540 的任务栏以鼠标事件下达一次押送，保存退出。独立重启后原押送队按原命令穿过码头友军并抵达忠义堂，完成演义 4/4。四语按钮、无空闲护卫提示、重复点击、单次结算和旧槽拦截均通过。三个隔离离线进程共 61 项通过，真人试玩及本候选 Steam 云档待验。 [Windows 验收收据](../qa/campaign_fire_readiness_20261116/windows_gao_one_click_escort_f6eab724.json)

高俅上岸后失去岸军护卫会原地等候并保留原行军命令。地面战斗单位赶到后继续原路线，驻扎中的士兵不计入护卫。查看高俅可读当前等待或可押送状态。

Windows 候选 bbe6fc01 从正式 Build 26752476 的备火档继续，实际完成举火、撤离、接俘与登岸。用正常指令让护卫先离开，单独向高俅下达押堂命令，等待 3.2 游戏秒后暂停保存。独立重启读回原俘虏、地点与原路径，只给岸军下令返回，高俅继续原命令抵达忠义堂，结算演义 4/4。四语提示、本地单次结算及旧槽拦截均通过。三个隔离离线进程共 64 项通过，真人试玩和新版 Steam 云档待验。 [Windows 验收收据](../qa/campaign_fire_readiness_20261116/windows_gao_shore_escort_bbe6fc01.json)

连环马在营破后让仍在待命的原甲马沿原路线出击。查看可见大营会提示留兵守中军，战报显示对应路线实际由营破触发。按时出击的骑队、已出击部队及原断援收益沿用各自规则。

正式 Build 26752476 实际经营、双路断援和绕侧攻营，在 249.87 游戏秒攻破大营。南路原骑仍在等待并正常写档。候选 dbff5ccd 从普通菜单读入原档，恢复战斗后 0.133 游戏秒观察到原待命骑队出击。再保存和独立重启后继续按正常指令击溃十二骑，基本胜利、演义 2/4，四语战报与旧槽拦截通过。四个隔离离线进程合计 69 项，真人键鼠与新版 Steam 云档待验。 [Windows 验收收据](../qa/campaign_cavalry_escort_20261116/windows_lianhuanma_camp_fall_dbff5ccd.json)

祝家庄解救伤员后新增「选中 · 尚未归营伤员」。大营被攻破后，顶栏显示归营与阵亡人数。时迁回营时，任务区分可以先收军、七人全返已达成和已有伤亡三种情况。

正式 Build 26752476 沿偏门路线经营、断援、破营救出原七人，460.68 游戏秒在时迁已回营、其余六人未回营时保存。候选 e336e5ee 从普通菜单读入旧档，在滚动过任务栏后再存，独立重启返回 PRESENTATION_LAYOUT_TIMEOUT。修订候选 025ef7ad 读取同一档，恢复原 347 像素滚动位置，再存、独立重读、四语提示和选择均通过。用实际指令送回六人后由宋江收军，结算演义 3/3，旧槽拦截通过。五个成功的隔离离线进程合计 96 项通过。真实 Steam 云档和真人首玩待验。 [Windows 验收收据](../qa/campaign_siege_20261116/windows_evacuate_camp_025ef7ad.json)

江州办理码头收队后，任务栏新增「选中 · 岸上好汉」，只选仍留在岸上且可指挥的原队员。「查看 · 岸上好汉」用于定位，由玩家另下撤回命令。可选队员全部登船后，选择按钮变灰。

正式 Build 26752476 实跑到宋江、戴宗及 5 名好汉登船，燕顺留岸并保存退出。Windows 候选 f47fb1e0 读回原档，恢复战斗后补齐一个新按钮，再保存并独立重读。简繁中、英文和日文的按钮、悬停说明与人数提示通过。随后实际下令让燕顺归队，演义 4/4，旧槽拦截通过。四个隔离离线进程共 62 项通过。自动战斗以四倍速进行，真人键鼠和新版 Steam 云档待验。 [Windows 验收收据](../qa/campaign_pursuit_20261116/windows_jiangzhou_shore_selection_f47fb1e0.json)

Windows 候选 `cbf5fd2c` 在驻守选关和非空的自定义配置页显示 120 ms 后，每帧最多校验一张梁山贴图。页面切换时收取在途请求，已校验的贴图复用原缓存。经典驻守选关停留约 820 ms 后点击，首次挂载到就绪中位数 174.9 → 108.9 ms，点击到战场首帧 303.9 → 252.6 ms，每版两个独立进程。选关等待阶段最长绘制间隔 18.1 → 20.9 ms。

自定义配置页单次对照点击到首帧 329.5 → 284.9 ms，实际初始金、技能半径和治疗量均采用选中的预设。直接出征、预取中返回、预取中进入自定义配置、空配置和重开选关均通过。22 次驻守进场的地表、布景位置、脚点和阴影数据一致。六入口 12 次进出释放，另复验高俅卡片提前校验。样本来自隔离 Windows 离线窗口。上次长测的 499 ms 经典驻守长帧尚未复现，当前证据覆盖提前校验与同机首进对照。 [Windows 预校验收据](../qa/battle_entry_timing_20261116/windows_defense_scenery_preview_cbf5fd2c.json)

Windows 源码和私有长测入口默认 600 秒，至少 10 个完整分钟才计完整验收。PowerShell 输出保留原生告警，短测可作为工具调试。

Windows 候选 `7ea5b5d3` 实跑 604.218 秒，六入口 96 次进出。战斗活动 96/96，关键节点释放 96/96，隔离档案未写入战役进度。最差完整分钟 P95/P99 7.988/13.760 ms。十分钟验收通过。结束菜单节点 74 个，较首轮结束 +0 个。孤立节点 0 个。工作集和私有字节分别较首轮结束 +40.8、+44.4 MiB。高俅直接进场共 16 次，重进首帧中位数 259.4 ms，进场最长绘制间隔 165.2 ms。该次场景挂载到就绪用 98.6 ms。本轮最大间隔出现在经典驻守的第十次进入，为 499.5 ms，其中场景挂载到就绪 382.1 ms。经典驻守其余 15 次的最大间隔为 211.4 ms。在隔离 Windows 离线窗口按一倍速运行。条件为直接进场，实体操作、真人感受和 Steam 前台待验。 [十分钟成品收据](../qa/battle_entry_timing_20261116/windows_mode_soak_600_7ea5b5d3.json)

Windows 候选 `7ea5b5d3` 在高俅出征按钮连续悬停或聚焦 120 ms 后，使用既有校验器和缓存，每个绘制间隔最多处理一张贴图。持续聚焦约 820 ms 后点击，首次挂载到就绪中位数 214.2 → 141.3 ms，点击到战场首帧 377.1 → 279.6 ms。每版两个独立进程。同一轮选关聚焦期间，旧包与新包最长绘制间隔分别 17.7、20.2 ms。

直接点击和短暂聚焦未开始预校验。部分预校验时可直接出征。完成后切回焦点无需再次提交贴图请求。关闭选关后检索不到未收取的贴图请求，可以重新进入。隔离视口内的鼠标悬停也在点击前准备齐 15 张。黄泥冈原有 15 项开场预读也通过短焦点、就绪返回和请求中返回。22 次高俅进场的地表权重、静态布景位置、脚点、纹理及地面阴影摘要一致。新版六入口另有 12 次进出，均完成首条移动和战斗节点释放。样本来自隔离 Windows 离线窗口。Steam 前台、物理键鼠与长时内存回落另验。 [Windows 对照收据](../qa/battle_entry_timing_20261116/windows_gao_scenery_calibration_preview_7ea5b5d3.json)

Windows 候选 `58cbcdb5` 缩短开局技能特效计算。各 14 次技能特效初始化的中位数 19.5 → 11.0 ms。原始数据、当前内容包、含重叠关键词和自定义效果的配置、空输入四组输出完全一致。

成品隔离包六入口共 48 次进出，均完成首条移动和战斗节点释放。新候选高俅点击到首帧 177.6–314.0 ms，最长绘制间隔 269.5 ms。首轮旧包同时有一次离线旧档复验。当前证据只确认技能初始化提速，整段进场仍需单独对照。正式 Build `26752476` 的高俅备火档经正常菜单续玩、再保存和独立进程重读。原一代档与账本文件指纹一致，每次读回的 468 项技能特效字段与旧算法相同。本轮为 Windows 候选包隔离离线验收，Steam 前台与此候选的长时内存回落待验。 [Windows 验收收据](../qa/battle_entry_timing_20261116/windows_skill_visual_initialization_58cbcdb5.json)

Windows 候选 `83f62108` 将自定义驻守的颜色字段扫描移到技能覆盖循环外。默认预设包含 468 项技能，原有配置解码结果逐项相同，15 项定向通过。

本地成品包对照中，自定义驻守确认到加载提示的中位数 163.0 → 10.8 ms，到战场首帧 335.5 → 189.0 ms。六入口共 48 次进出，均发出首条移动令并释放战斗节点，未写入战役进度。新版最大帧间隔 234.1 ms，出现在高俅。测试在隔离 Windows 窗口离线进行。候选包未提交 Steam，正式客户端前台实测仍待补。 [原生进场收据](../qa/battle_entry_timing_20261116/windows_custom_config_decode_83f62108.json)

连环马查看可见辎重营时会说明断援的实际效果。原骑尚未出击且仍在场，毁营会停止补军并推迟冲锋 45 秒。已经出击的骑队照常作战。原骑提前全歼时，后拆营只停止补军，战报记录原骑未出击即被歼灭。北路或南路已断援时，任务改为提示布阵。四语、窄窗和三种断援情形的源码定向共 23 项。

Windows 候选 `d08f639b` 用普通指令在游戏 54.68、102.88 秒分别首次观察到北、南营被毁。两路原骑推迟至 195、315 秒出击，十二骑仍在。保存并独立重启后，原队伍、军资、倒计时、任务和存档字节读回一致。继续实际守住两路，从侧翼用投石车攻下大营，结算四语均列出实际延迟。三个隔离离线进程共 44 项通过，包括单次本地结算及终局旧档拦截。普通指令由自动化以四倍速执行，真人体验待验。 [Windows 连环马验收](../qa/campaign_cavalry_escort_20261116/windows_lianhuanma_supply_d08f639b.json)

黄泥冈旧版在七车十一担运完后，将右键西冈口集合误当成「先行收队」。酒计实跑时白胜仍距出口 590 像素，战役已结束并丢失全员生还。新版把先行收队旗标移到西冈口西侧。顶栏显示已到人数，任务可选中尚未到达的幸存者，由玩家另下移动令。源码实际酒计路线 29 项通过。

Windows 候选 `e384d66c` 用正常入口在七人到齐时保存。独立重启后从任务栏只选中白胜，右键集合，八人齐到，演义 4/4。另用正式 Build 26752476 生成七人到齐的旧档。新版读回只迁移未办理的收队旗标，原人物、车货、位置和存档文件校验一致。明确右键新收队旗标，取得基础胜利、演义 3/4。两路共 130 项从成品包通过，含四语人数、单次本地结算与旧槽拦截。均为隔离离线、四倍速自动指挥，真人试玩待验。 [Windows 黄泥冈验收](../qa/campaign_transport_groups_20261116/windows_huangnigang_rally_e384d66c.json)

快活林在破绽中按实际技能和距离更新顶栏、任务栏。鸳鸯脚就绪时优先提示出脚。鸳鸯脚冷却时可改用就绪的迎面直拳。桌面提示读取玩家的实际快捷键。旧提示在破绽剩 1.1 秒、鸳鸯脚还需 9 秒冷却时仍要求出脚。新版四语、英文 960×540 实窗和改键定向共 36 项通过。

Windows 候选 `de57f0e8` 从实际战役菜单直接挑战蒋门神。鸳鸯脚在破绽内命中后保存退出，重启读回同一破绽和直拳提示，继续用直拳命中，最终由施恩收回酒店，演义 2/4。三个隔离离线进程共 48 项通过，本地结算一次，旧槽拦截通过。实战使用四倍速自动指挥，真人首玩与 Steam 环境待验。 [Windows 快活林验收](../qa/campaign_counter_window_20261116/windows_kuaihuolin_counter_de57f0e8.json)

大名府火号到期后，任务栏继续按现场提示带队人、同伴、可见守军或右键夺门，并保留强攻选项。Windows 候选 `83087bd5` 用普通指令守满 90 秒，在南门仍关闭时保存退出。重启后重新组织接应，夺下完整南门、开枷，两人撤出，演义 3/3。共 73 项通过。

旧候选 `94d1e9a6` 在追兵警报刚出现时拒绝写档，返回 `LIT_CELLS`。大名府、江州和高俅的脚本揭雾时间统一用存档所需的数值类型。新候选 `83087bd5` 在原追兵倒计时仍有 15 秒、揭雾刚写入时，从暂停菜单保存。独立重启原样读回，完成两人撤离和演义 3/3。两次续玩、四语结算、单次本地入账及旧槽拦截共 74 项通过，源码定向另通过 56 项，江州与高俅开战时的揭雾共 11 项。使用隔离离线档案、四倍速自动指挥。真人体验和此候选的 Steam 云档待验。 [Windows 火号路线验收](../qa/campaign_coordination_20261116/windows_daming_fire_signal_83087bd5.json)

在相同 Windows 候选 `d05dcc60` 上，两次独立复跑高俅前 365 秒。默认 Vulkan Forward+、1440×900、固定镜头、标准特效和一倍速。原十分钟记录的前 365 秒共 461 帧超过 33.3 ms。逐帧分段复跑为 0 帧，最长 30.205 ms。沿用原游戏采样、只在进程外记录 Windows CPU 计数的复跑为 0 帧，最长 26.817 ms。

原第 4、5 分钟有 241 个超过 33.3 ms 的帧，两次复跑分别为 0、0 个。两次分别与原记录对齐 369、370 个逐秒战况，状态全部一致。两场均覆盖前两波、付费排产 11 艘战船及 13 项完整性检查。本次未取得能和主线程 CPU 时间配对的长帧，仍无法归因到调度、脚本或绘制。 [两次独立复跑收据](../qa/campaign_sustained_performance_20261116/windows_water_vulkan_reproduction_365_d05dcc60.json)

Windows 本地试玩包 `94d1e9a6` 可通过「PC试玩」启动器进行普通战役存档和续玩。新版启动参数跳过 Steam 连接，使用正常玩家的本地存读入口。P01、P02、P03 各有独立档案。

野猪林用两个隔离实窗进程完成选关、开战、首条移动、保存退出和主菜单继续，共 51 项通过。自动测试使用窗口消息，未使用物理键鼠。六文件 ZIP 干净解压与启动器短检通过。真人试玩记录待补。 [离线试玩包收据](../qa/battle_entry_timing_20261116/windows_playtest_package_94d1e9a6.json)

Windows 候选 `d05dcc60` 的高俅十分钟水战以默认 Vulkan Forward+、1440×900、标准特效、固定海岸镜头和一倍速运行。600.000 秒、92,214 帧，P95/P99 为 15.671/26.134 ms，达到路线图帧时分位数门槛 16.7/33.3 ms。超过 33.3 ms 的帧有 462 个，最长 253.255 ms。实际模拟推进 598.6 秒。第 4、5 分钟共出现 241 个超过 33.3 ms 的帧，最后 3 分钟为 0 个。慢帧尖峰仍待定位。

实际发生三波水陆攻防，正常付费排产 18 艘战船，13 项完整性检查通过。与前次同渲染器和脚本的样本对齐 603 个逐秒状态，其中 0 个不同。隔离离线样本使用原速度和真实付费生产，关闭垂直同步并开启视口计时。真人镜头操作和其他设备另验。 [默认渲染器性能收据](../qa/campaign_sustained_performance_20261116/windows_water_default_renderer_600_d05dcc60.json)

高俅关双船撤离后，任务继续显示刘唐返港。只有实际载他的船会显示返港提示并认领旗标。点火前是备火小船，点火后换阮小二船。刘唐上岸后，任务回到当时的舰队或开局目标。火攻失败仍可用普通舰队迎敌，并用原载船送回刘唐。第三批战事继续优先显示主战目标。

隔离 Windows 候选 `d05dcc60` 共 66 项通过。两个保存点分别在点火后和张顺接俘后。重启后原阮小二船仍是唯一可办理返港任务的船，实战撤离时显示返港，刘唐下船后清除提示。556.02 游戏秒完成 4/4，四语结算通过，旧槽无法再次结算。开局受阻的源码定向检查 22 项通过，正常下令让原船返港并读回开局目标。正式 Build 26752476 的备火旧档另外通过 23 项。读取保持原档字节，旗标只接受载人的备火小船，原刘唐可正常返港。候选使用离线隔离档案与四倍速自动指挥。真人体验与 Steam 云档待验。 [Windows 验收收据](../qa/campaign_fire_readiness_20261116/windows_gao_return_guidance_d05dcc60.json)

Windows 候选 97eab51a 从实际战役菜单走完高俅的火攻押俘路线。在 356.88 游戏秒保存退出，火区仍有 7.47 秒，原刘唐在阮小二原船上。下一进程从主菜单原样读回火区、船只、战役时钟、军资和三批出兵状态。两船安全撤离、原刘唐返港后，504.95 游戏秒在张顺原船接俘处确认覆盖，再次保存。第三进程读回后上岸押至忠义堂，554.68 游戏秒胜利，演义 4/4，忠义堂 1500 生命，实付训练 13 艘普通战船。

四个独立进程共 63 项通过。四语实际结算显示胜利、4/4、火攻撤离、座船失去战力和押俘到堂。第四进程拒绝已结算档，前两代存档共用原运行身份，磁盘账本仅有一次已入账胜利，原档和进度摘要保持。测试为隔离 Windows Compatibility、1440×900、四倍速自动执行实际指令。首次真人体验和高俅的 Steam 账号云档另验。 [两次续玩与结算验收](../qa/campaign_fire_readiness_20261116/windows_gao_two_checkpoints_97eab51a.json)

Windows 经典驻守复跑未重现此前就绪后 537 ms 停顿。两次正常进场，就绪到绘制前最长 72.296 ms，绘制前后最长 4.417 ms。拆分绘制回调后优化了岸线和寨门地形网格的组装。

同一窗口四轮交替建网格，经典驻守的岸线 17.159 → 10.760 ms，寨门地形 17.614 → 11.012 ms。高俅两项分别为 14.219 → 8.819 ms 和 18.788 → 12.559 ms。两关的顶点、纹理分组、抗锯齿顶点色与索引逐项摘要一致。经典驻守的原生出征首帧两轮中位数为 432.193 → 410.969 ms，高俅单次为 425.471 → 493.551 ms。六入口回归 14 次进出均释放关键节点，战役进度逐字节一致。最长帧间隔 455.494 ms。 [分段和网格对照](../qa/battle_entry_timing_20261116/windows_static_batch_entry_97eab51a.json) · [六入口回归](../qa/battle_entry_timing_20261116/windows_six_mode_smoke_97eab51a.json)

Windows 单入口复测未重现自定义驻守此前 1.30 秒帧间隔。改动前直接出征至首帧 458.263 ms，选关停留约 400 ms 后为 409.252 ms。驻守与高俅均减少芦苇几何分配。相同地形和原种子的隔离源码测试中，驻守生成中位数 11.152 → 3.366 ms，高俅 7.446 → 2.286 ms。

原生窗口记录驻守的芦苇缓存阶段 30.791 → 21.834 ms，高俅单次对照 26.538 → 24.840 ms。两关的芦苇顶点与脚点、初次绘制的带迷雾线网格、阴影参数逐项摘要相同。出征至首帧在驻守两轮对照的中位数为 546.984 → 453.697 ms，高俅单次为 526.172 → 596.962 ms。六入口短测 14 次进出，战场关键节点释放且进度字节一致。该轮最长帧间隔 904.153 ms。经典驻守最长的可见停顿横跨场景安装和首次绘制，其中场景就绪至首帧仍用 537.253 ms。 [原生分段与几何对照](../qa/battle_entry_timing_20261116/windows_defense_reed_geometry_081b98b8.json) · [六入口短测](../qa/battle_entry_timing_20261116/windows_six_mode_smoke_081b98b8.json)

Windows 黄泥冈出征按钮持续被指向或获得键盘焦点至少 120 ms 后，于绘制完成时后台预读七组开场动画和八张头像。在 1280×720 Vulkan Forward+ 下交替冷进两轮，指向出征按钮约 400 ms 后，开场动画和头像收取等待中位数由 107.422 ms 降至 0.176 ms，出征到战场首帧中位数由 423.409 ms 降至 292.183 ms。

指向约 40 ms 和同帧直接出征均未触发预读。指向约 155 ms 时，15 项请求尚未收取，仍正常开战，首帧前释放全部请求。短暂聚焦后离开未触发预读。持续聚焦后，资源尚未收取和全部就绪两种情况下返回，均释放 15 项资源且无战斗加载。同一候选覆盖六个入口的短测 13 次进出全部释放，战役进度逐字节一致。直接从菜单发起的短测仍有明显卡顿，自定义驻守场景挂载到首次绘制所在的最长帧间隔为 1298.334 ms。用正式 Build 26752476 生成的隔离祝家庄档已继续、再存并重启，原存档、运行身份和账本保持。 [开场验收](../qa/battle_entry_timing_20261116/windows_hn_opening_preview_22f18ca8.json) · [六模式短测](../qa/battle_entry_timing_20261116/windows_six_mode_smoke_22f18ca8.json)

Windows 剧情与驻守选择界面首次绘制后，后台预读原共享地表。选择页约停留 400 ms，各入口以两轮交替测量。收取环境资源的中位耗时，黄泥冈 94.985 → 0.099 ms，高俅 88.281 → 0.124 ms，自定义驻守 83.230 → 0.099 ms。出征到战场首帧分别为 346.024 → 339.231 ms、400.929 → 351.078 ms 和 393.925 → 297.903 ms。

黄泥冈在选择界面创建当帧直接出征，两侧均走原资源等待路径并正常开战。选择页刚发出五项地表请求时，可退出，原帧率上限保留。六模式短测 15 次进出全部释放关键节点，战役进度字节一致。Windows 进程内缓存最多五张共享地表，RGBA8 基级按源尺寸估算合计约 70 MiB。 [分段验收](../qa/battle_entry_timing_20261116/windows_picker_surface_prefetch_71ea772e.json) · [六模式短测](../qa/battle_entry_timing_20261116/windows_six_mode_smoke_71ea772e.json)

Windows 进场保留暂停及结算的外层，首次打开时创建控件。读档期间生成的暂停控件立即锁定输入和信号。黄泥冈用四个独立进程交替对照，HUD 初始化中位数 49.170 → 38.534 ms，出征调用至战场首帧 746.073 → 662.761 ms。对照额外加载诊断脚本中位数 267.752/257.050 ms。整段首帧为带探针时间，磁盘缓存与桌面调度共享。

1280×720 和 1920×1080 的四语暂停、结算共 66 项通过。首次 Esc 处理采样为 4.889–5.933 ms。野猪林通过实际窗口消息保存，并从独立进程恢复同一暂停存档，共 38 项。读档输入锁与三种离场确认定向 93 项通过。六模式短测完成 14 次进出，所有关键节点释放，战役进度字节一致。自定义驻守调用出征到首帧最慢为 792.129 ms。 [分段与验收收据](../qa/battle_entry_timing_20261116/windows_lazy_pause_debrief_c35aa3a1.json) · [六模式短测](../qa/battle_entry_timing_20261116/windows_six_mode_smoke_c35aa3a1.json)

## 2026-11-19 Windows 技能音效后台准备

Windows 在英雄抬手时后台合成技能音效。在结算时使用已就绪音频，临时来不及生成时同步播放。高俅第 7462 个物理步，吴用、公孙胜和刘唐三段音效主线程合计由 17.181 ms 降至为 0.155 ms，整组技能结算由 23.633 ms 降至 4.319 ms。两侧 170 个逐秒战况点一致，28 项源码检查通过。技能特效、伤害、冷却和播放时机沿用原入口。 [分段与复测](../qa/campaign_sustained_performance_20261116/windows_ability_audio_57adb5e2.json)

## 2026-11-19 野猪林首条操作提示

野猪林将左键选中鲁智深和右键林边移动的提示放到顶部状态条，任务栏收起时也有当前操作。下令后显示原距离状态，过近、过远时优先显示战术警告。存档记录原距离状态，续玩时直接显示战术信息。四语源码状态共 44 项通过。真人首玩仍待记录。 [源码状态检查](../qa/battle_entry_timing_20261116/windows_yezhulin_first_order_guidance_source_20261119.json)

## 2026-11-19 祝家庄双路线与四语反馈

31c567ed 的祝家庄正攻与断援走偏门两条路线均从实际菜单打到胜利，各通过 13 项，含四语重玩建议。本次正攻遇南营三队，演义 1/3；偏门接应遇一队，演义 3/3。暂停与结算反馈在 720p、1080p 实窗各通过 24 项。 [路线结果](../qa/campaign_siege_20261116/windows_native_routes_31c567ed.json) · [四语反馈](../qa/battle_entry_timing_20261116/windows_feedback_rendered_31c567ed.json)

## 2026-11-19 站姿预读版试玩包与水战

Windows 候选 6aa9d230 的 720p 和 1080p 窗口均验证四语顶栏可见和首条右键指令。首条指令前、移动途中各完成保存和独立进程继续，读取原跟随状态并保留原路径。六进程共 189 项通过。新版试玩 ZIP 的六文件、干净解压和独立启动通过。 [实窗与续玩](../qa/battle_entry_timing_20261116/windows_yezhulin_first_order_guidance_6aa9d230.json) · [新版试玩包](../qa/battle_entry_timing_20261116/windows_playtest_package_6aa9d230.json)

31c567ed 六模式 30 分钟通过，283 次进出均释放关键节点，存档字节一致。最差一分钟 P95/P99 为 13.647/23.519 ms。高俅挂载仍有 601.002 ms 的长间隔。370 秒水战分段的三帧超过 33.3 ms，物理信号到空闲信号占 21.051–22.690 ms。十分钟水战验收仍未达标。 [模式长测](../qa/battle_entry_timing_20261116/windows_scenery_prefetch_soak_1800_31c567ed.json) · [水战分段](../qa/campaign_sustained_performance_20261116/windows_water_phase_370_31c567ed.json)

高俅第二轮分段把自动化集中下令的帧单独统计。两个窗口内，单物理步的常规帧到空闲信号中位数为 2.845、3.584 ms，集中下令帧为 10.240、12.197 ms。另有一处第 7462 步的慢帧复现，技能与区域效果计时组占 15.550 ms。整轮最长 142.157 ms，两个绘制信号之间占 135.715 ms。后两项保留各自的复现条件。 [逐帧子系统复测](../qa/campaign_sustained_performance_20261116/windows_water_subsystem_370_31c567ed.json)

Windows 候选 57adb5e2 水战完整运行 600.002 秒，P95/P99 为 17.261/22.438 ms，超过 33.3 ms 的帧有 130 个。本轮仍未达到整段帧时门槛。三波水陆交战、18 艘付费船和 13 项完整性检查通过，旧版与新版共有的 605 个逐秒战况点一致。 [十分钟水战](../qa/campaign_sustained_performance_20261116/windows_water_600_57adb5e2.json)

Windows 候选 57adb5e2 用相同战况单独关闭视口 GPU 计时，完成 600.018 秒对照。开启与关闭时的 P95/P99 分别为 17.261/22.438 和 18.939/22.752 ms，超过 33.3 ms 的帧为 130 和 19。605 个共同战况点一致。两个样本为先后各一次，保留各自的整段结果。 [视口计时对照](../qa/campaign_sustained_performance_20261116/windows_water_draw_timestamps_control_57adb5e2.json)

57adb5e2 在 Windows 1280×720 Vulkan Forward+ 完成六模式 91.781 秒短测。14 次开战和返回均通过，关键战场节点释放 14/14，战役进度字节一致。 [六模式回归](../qa/battle_entry_timing_20261116/windows_six_mode_smoke_57adb5e2.json)

高俅同一 Windows 候选关闭视口额外计时后，再记录 340 秒的逐帧阶段。该次的 21 个超过 33.3 ms 的帧，耗时占比最高的区间均在物理更新与空闲信号之间，均包含自动化集中下令的物理步。两个完整采样时段，在没有集中下令的帧里 P95 仍为 22.390、24.178 ms。继续细分下令批次中选人、生产、技能和移动指令，按完整样本复测整段帧时。 [分段与指令时序](../qa/campaign_sustained_performance_20261116/windows_water_draw_phase_340_57adb5e2.json)

梁山岸线准备复用四方向常量，每格只判断一次是否允许台地边，确认要绘制岸线后才计算边的位置。高俅、原梁山和黄泥冈的岸线端点、顺序、前后层、类型与色调全部一致。高俅源码单项中位耗时 16.537 → 11.544 ms。 [岸线源码对照](../qa/battle_entry_timing_20261116/windows_source_bank_preparation_20261119.json)

高俅另做了 265 秒的集中下令分段。陆军与船队选中耗时中位数为 1.576、0.938 ms，对应移动命令为 0.419、0.185 ms。本轮 44 个超过 33.3 ms 的帧中有 4 个包含该命令批次。其他长帧分布在物理更新、绘制准备和绘制信号之间。270 个共同战况点一致。 [下令分段](../qa/campaign_sustained_performance_20261116/windows_water_order_sections_265_57adb5e2.json)

岸线优化已纳入 Windows 候选 d776a4e1。1280×720 Vulkan Forward+ 下六模式 14 次开战与返回通过，每次释放关键战场节点，存档字节一致。本轮高俅出征到首帧中位数 378.602 ms，最大 386.931 ms。 [原生六模式回归](../qa/battle_entry_timing_20261116/windows_six_mode_smoke_d776a4e1.json)

桌面切换选区时先更新英雄及物品槽引用，再统一布置背包和信息区。Windows 高俅的 187 次选区更新中，两侧实际更新中位耗时 1.241 → 1.128 ms。1280×720 窄窗口背包弹窗与 1920×1080 宽布局内嵌背包均通过，双方各 20 个界面状态的选区与背包一致。宽布局清空选区时，右侧信息抽屉与已收起底栏之间的间距从 66 px 恢复到 8 px。 [选区实窗与耗时对照](../qa/battle_entry_timing_20261116/windows_pc_inventory_selection_e5b4010a.json)

Windows 候选 e5b4010a 完成高俅十分钟实际水战。P95/P99 为 23.082/26.854 ms，73 个帧间隔超过 33.3 ms。本次仍有帧时指标高于门槛。三波水陆战、18 艘付费船与 13 项检查通过。与 57adb5e2 共有 605 个逐秒点一致。 [十分钟原生水战](../qa/campaign_sustained_performance_20261116/windows_water_600_e5b4010a.json)

Windows 将画面外的普通资源树摆动重绘延后，摆动时钟、采集和通行照常。镜头或视口改变时，回到绘制范围的树使用当前动画状态补绘。候选 64ec064e 在同一海岸镜头省去全部 49,505 次远处树木重绘，170 个共同战况点一致。实窗镜头跳到 1.8 倍树林，首帧无需额外物理步即按最新时钟重绘一次。继续摆动、返回海岸及采空回收均通过。镜头定向共 18 项通过。 [画面外树木验收](../qa/campaign_sustained_performance_20261116/windows_water_tree_sway_64ec064e.json)

同一 Windows 64ec064e 用 Compatibility 完整运行 600.000 秒，P95/P99 为 12.847/14.931 ms，达到本次单机门槛。 0 帧超过 33.3 ms，最长 29.326 ms。三波水陆交战、18 艘付费船和 13 项检查通过，与 e5b4010a 的 605 个共同战况点一致。 Windows 64ec064e 在 1280×720 Vulkan Forward+ 的六模式短测中完成 15 次开战和返回，关键战场节点全部释放，战役进度文件字节一致。最长单帧 239.860 ms。 [十分钟水战](../qa/campaign_sustained_performance_20261116/windows_water_600_64ec064e.json) · [六模式短测](../qa/battle_entry_timing_20261116/windows_six_mode_smoke_64ec064e.json)

同一 Windows e5b4010a 以 Compatibility 运行 600.019 秒逐帧分段。47,777 帧的信号顺序均有效。5,417 个超过 16.7 ms、只执行一个物理步且没有集中下令的帧中，空闲至绘制前的中位数为 7.069 ms，两个绘制信号之间为 7.168 ms。21 个超过 33.3 ms 的长帧中，15 个最长的区间是物理信号到空闲信号，集中下令只出现于 2 个长帧。 同一 EXE 按项目默认启动，日志确认 Vulkan Forward+。1440×900、标准特效、固定镜头和 1 倍速度完成 600.012 秒。P95/P99 为 14.365/17.052 ms，达到本次单机门槛。 仍有 24 帧超过 33.3 ms，最长 154.668 ms。前一轮强制 Compatibility 为 23.082/26.854 ms。两次独立运行共用战况与配置，采样时间不同。默认渲染器三波交战、18 艘付费船与 13 项检查通过，双方共有 605 个逐秒战况点一致。 [逐帧收据](../qa/campaign_sustained_performance_20261116/windows_water_all_phases_600_e5b4010a.json) · [默认渲染器十分钟](../qa/campaign_sustained_performance_20261116/windows_water_default_renderer_600_e5b4010a.json)

Windows 候选 e5b4010a 的野猪林用隔离窗口发送实际点击消息，验证两种分辨率的四语首条指令和命令回显。独立进程读回首条命令前的存档，四进程共 140 项通过。六模式短测完成 14 次开战、返回与释放，战役进度字节一致。 [输入与续玩](../qa/battle_entry_timing_20261116/windows_yezhulin_onboarding_e5b4010a.json) · [六模式](../qa/battle_entry_timing_20261116/windows_six_mode_smoke_e5b4010a.json)

Windows 候选 31c567ed 的离线试玩 ZIP 已回读六个文件，逐项校验后从干净解压目录隔离启动通过。祝家庄首次进入和同进程重进均能正常出征、右键下令和 Esc 暂停恢复，加载提示约 54 ms，首帧约 530、372 ms。 [试玩包与祝家庄入口](../qa/battle_entry_timing_20261116/windows_playtest_package_31c567ed.json)

31c567ed 从干净解压目录接入 Build 26735223 的八章旧档样本，每章继续、再存、独立重启通过。野猪林另外验证终局和旧槽拒绝。18 个隔离进程通过，旧槽与本局账本保留。 [八章旧档](../qa/battle_entry_timing_20261116/windows_player_legacy_matrix_31c567ed.json)

31c567ed 完成高俅十分钟样本，三波水陆战和 13 项完整性检查通过。P95/P99 为 21.930/28.943 ms，P95 高于 16.7 ms 目标。 [原生水战](../qa/campaign_sustained_performance_20261116/windows_water_600_31c567ed.json)

## 2026-11-19 台地优化版 Windows 候选复验

Windows 本地导出 c7312fe7 从空白档完成野猪林首次指令、保存、独立重启、原队伍四人出林和演义 3/3；终局后再次进菜单按原规则拒绝旧槽，存档与战役进度摘要一致。五进程共 111 项通过。 [野猪林验收](../qa/battle_entry_timing_20261116/windows_yezhulin_route_c7312fe7.json)

Windows 候选 31c567ed 完成六入口短测，14 次进出均释放战场，存档保持原状态。 [实窗对照和六模式短测](../qa/battle_entry_timing_20261116/windows_gao_idle_prefetch_abba_31c567ed.json)

c7312fe7 的正常速度十分钟水战完整性通过，P95/P99 为 21.902/26.411 ms。P95 高于 16.7 ms 目标，保留新版测试和旧包全部对照。 [新版水战](../qa/campaign_sustained_performance_20261116/windows_water_600_c7312fe7.json)

## 2026-11-19 高俅开场站姿后台读取

高俅在 Windows 加载画面出现后后台读取刘唐、吴用、公孙胜和喽啰的开场站姿。源码对照验证四条正常绘制路线的帧、图集、坐标和方向判定一致。原生四次冷进对照中，场景就绪到绘制前中位数 154.055 → 98.565 ms，点击到首帧 673.240 → 645.720 ms，加载提示 53.705 → 64.590 ms。四组资源提交后可正常退出。 [原生对照](../qa/battle_entry_timing_20261116/windows_gao_idle_prefetch_abba_31c567ed.json)

## 2026-11-19 高俅水战复测与首帧角色归因

f4383f2d 同包十分钟水战复测 P95 为 12.741 ms，达到 16.7 ms 目标。前一轮同包为 18.686 ms，两轮 605 个逐秒战况点一致。两轮高俅冷进也确认首帧成本集中在刘唐、吴用、公孙胜和喽啰。 [复测](../qa/campaign_sustained_performance_20261116/windows_water_600_retest_f4383f2d.json) · [角色分段](../qa/battle_entry_timing_20261116/windows_gao_opening_units_f4383f2d.json)

## 2026-11-19 梁山台地绘制与水战对照

梁山台地首轮绘制共享岩壁图集、纹理坐标和碎石贴图。两套 Windows 渲染配置均通过原始绘制命令与网格逐项对照。高俅短测的四次对照显示帧时波动，十分钟性能仍待达标。 [绘制对照](../qa/battle_entry_timing_20261116/windows_terrace_texture_reuse_20261119.json) · [水战短测](../qa/campaign_sustained_performance_20261116/windows_water_165_abba_20261119.json)

## 2026-11-19 Windows 水战与战场首帧复验

Windows 试玩包 f4383f2d 的高俅固定镜头水战覆盖 600.002 秒，三波交战和 13 项完整性通过，P95 为 18.686 ms，超过 16.7 ms 目标。随机驻守和高俅的首帧分段显示，场景就绪后的主要等待位于绘制前信号之前，继续定位该区间。 [水战帧时](../qa/campaign_sustained_performance_20261116/windows_water_600_f4383f2d.json) · [首帧分段](../qa/battle_entry_timing_20261116/windows_first_draw_f4383f2d.json)

## 2026-11-19 Windows 输入与反馈复验

f4383f2d 的五种 Windows 窗口消息路径各完成两次，包括野猪林和 1v1，首个右键可执行。暂停与结算的四语内容在 720p、1080p 实窗共通过 48 项。 [原生输入与反馈](../qa/battle_entry_timing_20261116/windows_input_and_feedback_f4383f2d.json)


## 2026-11-19 Windows 八章旧档复验

f4383f2d 已完成 Build 26735223 八章第 1 代兼容样本在原生 Windows 试玩 ZIP 中的继续、再次保存和独立重启。野猪林终局及旧槽拒绝通过，18 个隔离进程退出 0。 [八章续玩验收](../qa/battle_entry_timing_20261116/windows_player_legacy_matrix_f4383f2d.json)


## 2026-11-19 Windows 离线试玩和江州双分支

f4383f2d 离线试玩 ZIP 的六文件干净解压与隔离启动通过。从同一江州中途档分别放行、右键攻击，原六名追兵在 20.183 和 32.183 游戏秒出动，原槽与账本摘要保留。 [试玩包](../qa/battle_entry_timing_20261116/windows_playtest_package_f4383f2d.json) · [江州双分支](../qa/campaign_pursuit_20261116/windows_courier_branches_f4383f2d.json)


## 2026-11-19 Windows 战役与驻守场景素材预读

加载画面出现后后台读取黄泥冈和梁山入口的装饰素材。三路线隔离源码对照中，黄泥冈装饰创建用时约 70.0 → 0.8 ms，高俅梁山布景约 223.9 → 124.7 ms。实际战斗、回菜单及存档字节检查通过。原生包的黄泥冈冷启动交替复测退步，原候选留作对照。修订包收窄黄泥冈首批读取，冷进首帧约 382–388 ms，同时高俅约 481–484 ms。六模式短测和正式版祝家庄旧档三进程续玩通过。修订包完成 30 分钟模式切换，287 次进出，验收通过。 [30 分钟结果](../qa/battle_entry_timing_20261116/windows_scenery_prefetch_soak_1800_f4383f2d.json) [源码对照](../qa/battle_entry_timing_20261116/windows_scenery_prefetch_source_20261119.json) · [原生复测](../qa/battle_entry_timing_20261116/windows_scenery_prefetch_native_f4383f2d.json)

## 2026-11-19 Windows 战场挂载时间戳

进场增加地图、HUD、首个单位、场景就绪和首帧的可选诊断，两轮共 23 次进出通过。高俅和黄泥冈各自最慢样本跨越场景搭建和首帧绘制，最大间隔 291.005 与 381.948 ms。 [原生收据](../qa/battle_entry_timing_20261116/windows_mode_mount_trace_64965098.json)

## 2026-11-19 高俅火攻的当前目标

主任务按安全待命、举火旗标、可见连船和双船接应状态给出下一步，点火后引导两船撤离。第三批保港仍优先。Windows 源码真实渲染回归 34 项通过，自动押俘胜利、演义 4/4。 [实跑记录](../qa/campaign_fire_readiness_20261116/pc_fire_objective_20261119.json)

## 2026-11-19 Windows 进场卡顿分段诊断

64965098 原生程序完成两轮 90 秒级诊断。两轮最长停顿均在进场阶段，分别是 821.078 ms 和 333.165 ms。72 FPS 轮的 P95 仍超标，保留为诊断对照。测试增加阶段与关卡标签，并检查所有计入的渲染间隔都有标签。 [分段统计](../qa/battle_entry_timing_20261116/windows_mode_stage_timing_64965098.json)

## 2026-11-19 30 分钟模式切换回查

Windows 候选 64965098 实跑 1804.047 秒。六种入口共 274 次，返回和关键节点释放全部通过，内存测项及存档一致性通过。10 个完整分钟的 P95 超标，11 个 P99 超标。最差一分钟 P95/P99 为 48.396/97.988 ms，完整流畅度验收仍开放。 [长测结果](../qa/battle_entry_timing_20261116/windows_mode_soak_1800_64965098.json)

## 2026-11-19 大名府火号接应与四语人名

大名府按实际局势提示举火、南门集结、清开可见守军与右键夺门。火号倒计时到期后仍可继续接应，也可护送器械强攻。时迁、柴进和乐和的乔装、暴露名称补齐四语。46 项 Windows 渲染回归、15 项夺门与开枷回归通过。火号路线实跑 8 项通过，二人撤离并完成演义 3/3。 [测试收据](../qa/campaign_coordination_20261116/daming_pc_signal_20261119.json)

## 2026-11-19 Windows 候选打包与正式版旧档回查

Windows 本地试玩包 64965098 的六文件和干净解压启动通过。初版候选不能载入 Build 26752476 的现行祝家庄档案。登记已发布的内容与 EXE 指纹后，22 项来源规则通过，同一旧档可继续、再保存并独立重启。原第 1 代槽、活跃账本和战斗身份保留。 [候选收据](../qa/battle_entry_timing_20261116/windows_candidate_64965098.json)

祝家庄正攻在前一原生包完成，南营派 5 队。内应首轮在偏门打开后又尝试清正门旁箭楼，未通关。修订本地包复跑从偏门推进，经断援只遇 1 队，保留正门并达成演义 3/3。两个完成的路线各通过 13 项，包括各自四语重玩建议。 [实跑记录](../qa/campaign_siege_20261116/README.md#windows-候选的正攻与偏门复跑)

## 2026-11-19 Windows 发布后回查与祝家庄佯攻反馈

本机 Steam 安装清单为 26752476，六个文件与正式下载的大小和 SHA-256 一致。当前发布文件的离线试玩启动器已通过独立短检，提供 P01、P02、P03 档案。独立剪贴板窗口站创建被 Windows 拒绝，系统剪贴板、实体键鼠和真人首玩继续待验。 [发布后验收](../qa/battle_entry_timing_20261116/windows_post_release_26752476.json)

祝家庄的正门与任务栏按实际守军状态提示佯攻和孙立接应。若已无被牵制的守军，内应可照常开门，结算据实记录。定向 19 项、四语结算 12 项和 Windows 渲染双进程读档通过。 [战役回归](../qa/campaign_siege_20261116/README.md#2026-11-19-佯攻中的提示与战果)

## 2026-11-18 Windows 正式版 Build 26752476

同一冻结 Windows 候选用已授权的 Steam 账号完成野猪林保存、独立重启续玩、演义 3/3 和旧槽拒绝。Steam 胜场加 1、剧情成就解锁一次。独立档案及 Steam 官网云档回读均看到同一战果。用户完成 Steam 手机确认后，Steamworks 正式分支回读为 26752476。SteamCMD 从正式分支干净下载六文件，摘要全部匹配，发行 EXE 从隔离离线资料启动成功。四语补丁说明已公开，标题、六条正文和插图均已回读。 [发布和验收记录](../qa/steam_release_20261118/README.md#windows-build-26752476)

## 2026-11-18 当前 Windows 候选的八章旧档迁移

0f133709 的六文件从本地 ZIP 干净解压并核对。普通离线玩家的菜单完成八章 Build 26735223 第 1 代兼容样本继续、再存为第 2 代和独立重启，原记录字节一致。野猪林原正式活跃账本另通过受控终局与旧档拒绝。18 个进程退出均为 0。 [原生旧档矩阵](../qa/battle_entry_timing_20261116/windows_player_legacy_matrix_0f133709.json)

## 2026-11-18 Windows 野猪林原存档的自然终局和旧槽保护

0f133709 从同一私有离线存档恢复，按原规则接续赶路，再以 Windows 游戏窗口右键完成拦棍、歇脚和出林。四人全员出林，演义 3/3、演义印及原本局终局正常入账。独立重启点击同一槽收到终局拒绝，原槽和战役进度的字节摘要一致。两个进程 36 项通过。 [终局收据](../qa/battle_entry_timing_20261116/windows_yezhulin_terminal_0f133709.json)

## 2026-11-18 Windows 野猪林赶路中的保存与重启续玩

候选 0f133709 从实际「开始战役」推进到「松树将近」。鲁智深执行沿北侧移动的原生右键命令时按 Esc 暂停，从玩家菜单保存并退出。独立进程点击带章名的继续按钮，人物、原槽和未走完的路径精确恢复。再按 Esc 后不用重新下令即恢复行走并进入拦棍阶段。离线原生两进程 49 项通过。 [中途续玩收据](../qa/battle_entry_timing_20261116/windows_yezhulin_checkpoint_0f133709.json)

## 2026-11-18 Windows 候选野猪林空档开局

0f133709 的原生程序从空白档案接收实际 Windows 左键，从主菜单进野猪林、翻三页对白、开战和展开任务栏选择鲁智深。首步提示在实际像素中可见，一次真实窗口右键产生一条移动命令，鲁智深走至提示附近，任务自然推进到「松树将近」。26 项通过，包含候选身份、正常时钟和画面落点。 [开局收据](../qa/battle_entry_timing_20261116/windows_yezhulin_opening_0f133709.json)

## 2026-11-18 Windows 修订包原生水战与发布准备

候选 0f133709 的实际发行程序以正常速度跑满 600.009 秒，三波水陆战、18 艘战船付费排产及 13 项完整性检查通过。P95 13.029 ms、P99 15.136 ms。ZIP 六文件按解压后的字节回读大小、SHA-1 与 SHA-256，四语补丁说明已整理为草稿。本机 Steam 安装记录为 Build 26735223。 [原生性能和本地包收据](../qa/campaign_sustained_performance_20261116/windows_release_perf_0f133709.json) · [四语草稿](STEAM_UPDATE_20261118_CANDIDATE_0f133709.json)

## 2026-11-18 Windows 实际窗口键鼠消息与反馈布局

修订候选 0f133709 在独立桌面通过祝家庄、随机驻守、1v1 各一次首次进入和同进程重进。实际 Windows 游戏窗口收到左键进场、右键下令和 Esc 暂停与恢复。前序实验误将显卡辅助窗口视作游戏窗口，现按进程和窗口类名定位，并使用实际 DPI 下的坐标。六次验证均通过。实际 720p、1080p 的四语暂停和结算反馈共 48 项通过，系统剪贴板回读与实体键鼠待验。 [原生收据](../qa/battle_entry_timing_20261116/windows_input_and_feedback_0f133709.json)

## 2026-11-18 祝家庄原生双路线与结算修复

Windows 候选 ef991d10 的正门强攻和牵制接应各从真实菜单入场并打到本地胜利。正门受南营 12 队出击，七人归营，演义 1/3。牵制先断南营、只受 1 队出击，孙立打开偏门且正门完整，演义 2/3。修复实跑发现的结算渲染缺失字段，覆盖祝家庄两种无参数重玩建议与江州三种报信结果。源码定向回归 12 项通过，包含冻结战果、数字及四语切换。 [双路线记录](../qa/campaign_siege_20261116/README.md#windows-原生两条路线及结算修复)

修订候选 0f133709 通过祝家庄和江州原生结算的五种事件、四语共 20 项。运行输入只改动共享结算渲染。六文件本地 ZIP 已回读摘要，干净解压后离线启动退出 0、错误 0。 [原生及本地候选收据](../qa/campaign_siege_20261116/windows_native_debrief_20261118.json)

## 2026-11-18 连环马原生布阵与结算

ef991d10 原生包走付费训练、Alt 右键拖线、三人到位、北路出击后暂停保存。重启后同一阵线的两名成员协同破阵。同档继续由步队护送投石车完成南侧反攻，十二骑全破，原中军保全，演义 3/4 入账。另起进程拒绝停在战斗中的旧槽，进度和旧槽字节一致。三个阶段共 32 项通过，保留首次反攻未完成的记录。 [原生收据](../qa/campaign_cavalry_escort_20261116/windows_hook_line_ef991d10.json)

## 2026-11-18 Windows 十分钟模式切换

同一冻结原生包在隔离 Windows 桌面 Vulkan 连续进退 606.82 秒，六条路线各 16 次。96 次活动、菜单返回和关键节点释放全通过，预热后进程私有内存增加 40.54 MiB，最差一分钟 P95/P99 为 7.020/9.818 ms。峰值 300.643 ms，保留尾帧证据。六文件候选 ZIP 回读一致，干净解压后原生离线无窗口启动退出 0。 [整合收据](../qa/battle_entry_timing_20261116/windows_integrated_ef991d10.json)

## 2026-11-18 Windows 整包水战与八章旧档迁移

ef991d10 挂载精确编译包实跑高俅十分钟，P95 15.425 ms、P99 18.740 ms，三波和 13 项完整性通过，单帧峰值 75.680 ms。与上次 6,574 个运行输入对照只有菜单脚本改动，605 个逐秒战斗状态一致。八章旧格式样本在同一原生候选完成第 1 代继续、再存第 2 代、独立重启，野猪林补原账本终局与旧槽拦截，共 18 进程通过。 [整合收据](../qa/battle_entry_timing_20261116/windows_integrated_ef991d10.json)

## 2026-11-18 Windows 加载首帧与本机 Steam 安装

Windows 战役和驻守先发出加载画面，再提交原资源预取。新原生包的黄泥冈首次加载提示约 9–13 ms，旧包约 235–329 ms。战场首帧仍约半秒。八种入口、加载首帧退出、黄泥冈同版本重启续玩通过。已上线的 Build 26735223 本机 Steam 安装读回，六文件与发布记录一致。 [原生量测](../qa/battle_entry_timing_20261116/windows_loading_first_frame_ef991d10.json) · [Steam 安装回读](../qa/steam_release_20261118/client_install_verified.json)

## 2026-11-18 Windows 原生江州终局及高俅回顾

c0a3b748 实际招募、救援，白龙庙会合后由暂停菜单保存。重启后读回同一档案，两名囚犯和六名好汉完成撤离，演义 4/4 入账。第三进程拒绝旧槽，保留进度。利用该胜利档进高俅，四语 HUD 的回顾均正确，空档对照没有回顾。三阶段终局共 35 项通过。 [江州续玩](../qa/campaign_pursuit_20261116/README.md#windows-整合包的原生终局续玩) · [高俅开场](../qa/campaign_fire_readiness_20261116/README.md#pc-高俅关回忆江州)

## 2026-11-18 Windows 冷启动候选水战复测

c0a3b748 的精确编译包完成高俅 600 秒，P95 14.056 ms，P99 16.184 ms，无超过 33.3 ms 的帧。三波水陆交战和 13 项完整性全部通过，初始数据及 604 个共用状态点与上一候选一致。 [水战验收](../qa/campaign_sustained_performance_20261116/README.md#windows-候选-c0a3b748-十分钟复测)

## 2026-11-18 Windows 冷启动文件校验提速

Windows Steam 的可取消后台身份扫描通过现有原生依赖调用 CNG。1.83 GB 同文件交替对照中，新实现耗时约 1.4 秒，原实现约 5.3–5.6 秒，完整摘要相同。取消检查、无 Steam 及模拟 Steam 读统计均通过。冻结候选 c0a3b748 的新进程菜单可出征时间由约 4.85 秒缩到 1.23–1.40 秒。通过六个入口、祝家庄新档及旧格式样本矩阵，并在江州中段复原报信官差与追兵倒计时。现有 Steam 会话两次完整统计只读通过。祝家庄有一笔 228.47 ms 的加载反馈待复测。 [构建与校验证据](../qa/battle_entry_timing_20261116/windows_sha256_bridge.json) · [原生候选验收](../qa/battle_entry_timing_20261116/windows_candidate_c0a3b748.json)

## 2026-11-18 Windows 水战与原生续玩复测

本地候选 89dfee7a 的十分钟高俅防守 P95 14.828 ms，P99 17.564 ms，三波照常进攻，13 项完整性全部通过。同一候选的原生 EXE 完成祝家庄新局保存和重启、七章第 2 代兼容样本继续以及野猪林旧槽终局拒绝。冷启动测量确认完整文件 SHA-256 占约 4.8 秒，独立系统 SHA-256 得到相同摘要约耗 1.8–1.9 秒。剪贴板真实写入及 Steam 绑定仍待验证。 [水战与存档收据](../qa/campaign_sustained_performance_20261116/windows_pack_89dfee7a.json) · [冷启动诊断](../qa/battle_entry_timing_20261116/README.md#windows-候选-89dfee7a-冷启动归因)

## Windows 战役美术查询与金矿静态绘制

Windows Steam 包复用同局美术变体、朝向和缺帧结果。高俅与黄泥冈实渲检查的画面资源对应一致，168 条组合查询中位耗时降低约 19%。金矿未震动时跳过重复绘制，树木及采集归零帧按原画面刷新。新 Windows 整合包继续验收。[对照](../qa/campaign_sustained_performance_20261116/README.md#windows-战役资源重绘与美术查找)

## 2026-11-18 PC 整合水战帧时

载入最新 Windows 编译包实跑高俅 600 秒，三波攻防、付费生产及原帧率完整性 13 项通过。与前一候选的设置、初始配置和 605 个对齐状态点一致。P95 18.377 ms 高于 16.7 ms，P99 22.318 ms。继续对照同环境帧时。[本轮帧时](../qa/campaign_sustained_performance_20261116/README.md#pc-新整合候选十分钟)

追加同配置串行 165 秒对照，当前候选 P95 为 23.456 ms，正式 Build 26735223 为 18.737 ms。两次战局轨迹一致，帧时差异继续定位。整合候选保留本地待验。[同条件对照](../qa/campaign_sustained_performance_20261116/README.md#pc-新整合候选十分钟)

## 2026-11-18 PC 祝家庄两条完整打法

原规则自动实跑，正门强攻 642.00 游戏秒、演义 1/3，牵制接应 587.13 游戏秒、演义 2/3。偏门路线确认开门瞬间牵制有效，入庄时正门完整。两路分别通过六项有效生产、战斗和结算检查，待真人首通及复玩。[两路验收](../qa/campaign_siege_20261116/README.md#pc-正门强攻与牵制接应通关)

## 2026-11-18 Windows 同进程重进

野猪林原生整合包第二次出征发现重复整文件校验。修改后新战斗复核启动已预读的执行文件信息及原生依赖，必要时回落后台全量校验。复验原生 Windows 包的重进首帧为 242.30 ms，原样本为 5486.14 ms。首次菜单预读仍约 5.14 秒。两次实测均由隔离桌面中的原生包接受测试事件。[重进量测](../qa/battle_entry_timing_20261116/README.md#windows-同进程重进优化)

## 2026-11-18 PC 战役反馈入口

Windows 战役暂停及结算加入「复制本局信息」，收集版本、章节、阶段、时间和最近五条关卡战报。独立渲染桌面四语及布局共 16 项通过，探针保留系统剪贴板。竞技场公共菜单回归通过。 [反馈检查](../qa/battle_entry_timing_20261116/README.md#windows-战役反馈文本)

## 2026-11-18 PC 高俅关回忆江州

同一局成功江州救援的白龙庙会合和全员撤离可触发高俅关的新开场对白。此战果跟随进度保存，保留旧最好单局、演义和奖励。隔离战果投影、低分合资格局、分次达成、战败、回读、四语及云资料合并等 14 项通过。 [跨章验证](../qa/campaign_fire_readiness_20261116/README.md#pc-高俅关回忆江州)

## 2026-11-18 PC 连环马钩镰手布阵

两名以上钩镰手可用 Alt 加右键拖线分配守备位置；混选的其它兵种保留原指令。两进程七项检查通过，三名原枪兵实际就位，保存和继续保留各自站位，预览在暂停时清除。新增三条四语。 [布阵检查](../qa/campaign_cavalry_escort_20261116/README.md#pc-钩镰手画线布阵)

## 2026-11-18 PC 祝家庄撞车护卫

Windows 新局选中步兵右键自家撞车指定护卫。步兵随原车移动、近处接战和归队，换车、下停止令或撞车被毁时解除旧派遣。两个 Windows 源码渲染进程通过保存和续玩，保持两组车兵的原 ID 与位置。原祝家庄第二代旧格式夹具重启通过，后续用整合候选实跑完整正攻及内应路线。 [护卫检查](../qa/campaign_siege_20261116/README.md#pc-撞车指定护卫)

## 2026-11-18 PC 祝家庄正门牵制

Windows 新局两名战斗单位持续进入正门箭楼火力范围后，原守军调出两人，第三人留守。撤离后守军回原岗。孙立在牵制中开启偏门时会记录实际接应。结算按正攻、牵制和实际援军给一条重玩建议，新增七条四语文案。

定向实战七项通过。另在有渲染的独立桌面通过暂停保存、独立重启和相同档案字节核对，三名守军的位置、身份及牵制状态保持。两种打法的完整新候选实跑与真人重玩待验。[祝家庄检查](../qa/campaign_siege_20261116/README.md#pc-正门牵制和重玩建议) · [PC 后续计划](CAMPAIGN_ROADMAP_20261116.md#2026-11-18-pc-后续开发)

## 2026-11-18 Windows 正式旧档续玩兼容

Build 26735223 的准确指纹加入战役续玩。读档、再次保存和结算沿用原运行账本，当前程序身份仍独立验证。野猪林旧版格式夹具完成继续、再存、重启、受控终局和旧槽拒绝。另复制正式原生待结算记录，新版启动首次恢复 1 项，第二次 0 项，进度 SHA-256 一致。其余章节、最新原生导出与真实 Steam 绑定待验证。 [验证范围](../qa/battle_entry_timing_20261116/README.md#build-26735223-战役续玩兼容)

追加其余七章原生候选产生的早期快照和同局账本，按旧版格式制作夹具。各章源代码渲染进程通过继续、再存和独立重启。快活林复测前补齐源代码宿主的六份原有摊位导入描述，大名府等输入稳定后重试第 2 代。整合原生导出及 Steam 绑定待验。[八章夹具](../qa/battle_entry_timing_20261116/README.md#八章早期存档夹具)

## 2026-11-18 江州北哨报信

Windows 新局首次解缚时，从原法场守军派一人前往北哨。官差抵达前可拦截，命中时只延后原六名追兵 12 秒。放行、官差先前已阵亡或道路阻塞保留原出动节奏。战场标记、查看提示、军情和战果已补四语。

定向 16 项通过。另一次有真实付费、战斗和指令的自动直救路线以 134.20 游戏秒取胜。修复白龙庙会合检查读取阵亡接应人的失效引用。[江州验收](../qa/campaign_pursuit_20261116/README.md#pc-北哨报信)

有渲染的源码进程在官差报信途中保存，独立重启后核对同一官差、位置与 19.633 游戏秒追兵倒计时。

## 2026-11-18 Windows 原生存档排查

正式 Build 26735223 在独立桌面的野猪林实测保存拒绝任务面板原生布局回调。只修任务面板的候选进入地图验证后仍被同类回调挡下。任务面板、布景和两个短篇视觉道具现使用已有的 Godot Release 原生回调判定。已建立在原生 EXE 中走真实菜单按钮的专项探针。[复验过程](../qa/battle_entry_timing_20261116/README.md#windows-原生保存复验)

修订 Windows 候选的野猪林、黄泥冈、快活林分别完成离线原生保存与独立重启恢复。六个进程退出 0。旧正式版档迁移仍待完成。

## 2026-11-18 PC 战役入口首批

Windows 主菜单优先展示「开始战役」。存档槽后台读回后，有可识别的战斗时将带章名的续玩按钮放到首位；读档错误保留检查入口。选章卡片说明野猪林的故事入门和祝家庄的经营攻城。野猪林新局在选中鲁智深时短暂提示林边落点，右键命令按事件坐标处理。效果属于临时显示，恢复世界时按原战局继续。

进场探针增加启动后可出征的等待，以及第一道真实移动指令出现回显的时间。正式 Build 26735223 的原生 EXE SHA-256 已回读。新版跨版本续玩仍需单独实现和验收。[本批验证](../qa/battle_entry_timing_20261116/README.md#pc-战役入口首批)

## 2026-11-18 Steam 正式版与四语公告上线

手机确认后，Windows Build 26735223 已在 default 回读。四语公告各八条正文和图片已公开回读，关联新构建。服务器隔离下载已核对六文件 SHA-256，原生无窗口启动退出 0、错误 0。本机 Steam 因云同步失败停在启动前。 [本批发布记录](STEAM_UPDATE_20261118.md)

## 2026-11-18 Steam Windows 候选上传

当前冻结候选已上传为 Build 26735223，服务器六文件核对一致。正式上线流程被 Escape 中断，public 仍为 26719792。四语公告及客户端下载、启动待续。 [本批记录](STEAM_UPDATE_20261118.md)

## 2026-11-17 Steam 正式版发版单

按上一正式源码和当前 Windows 候选核对四语草案，复算六文件 SHA-1 和 ZIP SHA-256，归拢回退和下载回验步骤。当前候选待玩家和设备验收。 [正式版发版单](STEAM_CANDIDATE_20261117.md#正式版发版单)

## 2026-11-17 Android 触控验收离线包

用候选 492e6437 源码导出独立包名的 ARM64 APK。已验证签名、清单和资源，Windows 宿主加载该 APK 的资源实跑野猪林进场及触屏 HUD。手机和平板待实测。 [Android 本地验收包收据](../qa/android_controls_performance_20260925/android_touch_candidate_492e6437.json)

## 2026-11-17 Windows 本地试玩交接

候选 492e6437 增加独立于 Depot 的试玩启动器与玩家说明。三位玩家用不同编号建立本机档案。启动器在原生 EXE 无头短检中以隔离资料启动，真实试玩记录待收集。 [本地试玩短检](../qa/battle_entry_timing_20261116/windows_playtest_launcher_492e6437.json)

## 2026-11-17 修复候选八章进场

候选 492e6437 八章和随机驻守共九次。菜单预读完成后，从出征或开战到加载提示 1.9–20.4 ms、到战场绘制确认 0.37–0.91 秒。随机配置 17 波、间隔 41 秒实际进场并保存，返回后 45 个战场关键引用均释放。 原生 EXE 的八章、驻守、清敌及主菜单另有 11 条无头短检。 [新版进场验证](../qa/battle_entry_timing_20261116/README.md#windows-修复候选的发版短检)

## 2026-11-17 快活林发行包保存修复

Windows fa4084ff 的快活林保存被实际摊位文字面标识拦截。将该字段限定到快活林摊位后导出 492e6437，三进程通过反击窗口及原摊位恢复、通关结算与旧档拒绝。黄泥冈仍使用 fa4084ff 验证重车接力。两关通过 99 项检查。 [Windows 续玩记录](../qa/campaign_short_player_continue_20261117/README.md#windows-短篇续玩和快活林修复)

## 2026-11-17 Windows 候选大破连环马续玩

候选 fa4084ff 在北路已出击、南路尚未出击时保存。重启核对原骑兵、护军、教场与断援状态，继续守反并攻破大营。首轮进攻止于大营 318.8 生命，复跑同一存档改由先到的投石车推进。三个进程 34 项通过，含四语战果和已结算旧槽拒绝。 [连环马续玩收据](../qa/campaign_cavalry_escort_20261116/player_continue/windows_candidate_fa4084ff.json)

## 2026-11-17 Windows 候选江州分次登船续玩

候选 fa4084ff 在 117.53 游戏秒保存宋江已登船、戴宗还在岸上的进度。重启恢复原人员与码头进度，124.53 游戏秒实际开船，达成四项演义。三个进程 40 项通过，含四语结算及旧槽拒绝。 [江州续玩收据](../qa/campaign_pursuit_20261116/player_continue/windows_candidate_fa4084ff.json)

## 2026-11-17 Windows 候选高俅关火攻押俘续玩

候选 fa4084ff 在 519.27 游戏秒保存张顺已接俘但尚未上岸的进度。重启后用原船上岸，从原进度押堂收兵，567.27 游戏秒取得核心胜利和四项演义。三个进程 42 项通过，含四语结算及旧槽拒绝。 [高俅关续玩收据](../qa/campaign_fire_readiness_20261116/player_continue/windows_candidate_fa4084ff.json)

## 2026-11-17 Windows 候选大名府强攻续玩

候选 fa4084ff 使用实际战斗分别在 257.33 游戏秒存档、277.40 游戏秒通关。卢俊义先撤出，重启后只选择仍在城中的石秀，继续走原任务撤离。通关后旧槽被拒绝，四语结算显示强攻与两人已撤离。三个进程 43 项通过。 [大名府续玩收据](../qa/campaign_wounded_selection_20261116/player_continue/windows_candidate_fa4084ff.json)

## 2026-11-17 Windows 候选正常速度帧时

使用 fa4084ff 的实际 Windows 编译包运行高俅关。三批水陆战斗均发生，普通速度 600.007 秒、67,536 帧，P95 14.707 ms、P99 17.135 ms，达到路线图 P95 ≤ 16.7 ms、P99 ≤ 33.3 ms 的门槛。 六个文件已封装成同目录的 LiangshanHeroes_Steam_candidate.zip，解压回读名称、大小和 SHA-256 全部一致。 更新了首轮真人与续玩的实测清单。 [十分钟帧时收据](../qa/campaign_sustained_performance_20261116/windows_pack_fa4084ff.json)

## 2026-11-17 八章战果 Windows 候选

源码 fa4084ff 导出六文件 Windows Steam 载荷，本机离线原生启动通过。同一编译包加载八章结算，以受控战况验证四语及原战报，共 66 项。 [本地候选验证](../qa/battle_entry_localization_20261116/windows_campaign_candidate_fa4084ff.json)

## 2026-11-17 三章短篇结算战果

野猪林显示救援路线、拦棍、照料、歇脚和护送到场。黄泥冈显示酒计或强夺、出冈车货及同行人数。快活林显示饮酒地点、反击、招牌拳路和酒店交还。八章均已有本局战果，短篇实际场景与四语结算定向检查 35 项。 [短篇战果检查](../qa/battle_entry_localization_20261116/README.md#三章短篇的结算战果)

## 2026-11-17 江州与高俅的路线结算

江州记录白龙庙会合、补给、宋江戴宗及同行好汉登船。高俅关分别显示火攻撤离、座船和押堂进度。复用隔离运行检查实际结算及四语，共 82 项。 [江州与高俅战果](../qa/battle_entry_localization_20261116/README.md#江州与高俅的路线结算)

## 2026-11-17 大名府路线与撤离战果

结算显示南门方式、牢院通行方式、追兵及卢俊义与石秀各自的撤离结果。火号胜利与强攻撤出一人后失守的实际结算回调通过四语验证，共 24 项定向检查。 [大名府路线战果](../qa/campaign_wounded_selection_20261116/README.md#大名府结算的路线战果)

## 2026-11-17 连环马两路结算战果

结算按北路、南路分别显示余骑、是否出击、出击前断援推迟的秒数或出击后断援。另列协同破阵总数和韩滔是否被擒。11 项定向检查通过。 [两路战果](../qa/campaign_cavalry_escort_20261116/README.md#连环马的两路结算战果)

## 2026-11-17 祝家庄战果与读档布局的 Windows 候选

`04c8876b` 完成原生离线启动。同一编译包通过正常菜单出征、夺北矿、断南援、孙立开偏门至收军。369.02 游戏秒自然胜利，演义 3/3，四语战果与实际战况一致。野猪林两个进程通过保存和恢复，布局警告为零。 [整合候选收据](../qa/campaign_siege_20261116/windows_campaign_candidate_04c8876b.json)

## 2026-11-17 祝家庄结算路线战果

结算列出北矿占领、南营是否断援及本局已派队数、正门和偏门的结果。正攻与内应可以同时记入。四语定向检查 12 项通过。 [战果核对](../qa/campaign_siege_20261116/README.md#祝家庄结算的路线战果)

## 2026-11-17 战役续玩任务栏的拉伸布局

恢复带拉伸锚点的控件时，按锚点和偏移恢复位置，由引擎计算尺寸。野猪林读档实跑未重现六条尺寸警告，四人沿原命令续战，演义 3/3。任务栏组件的展开、滚动及跨语言校验也通过。 [读档布局收据](../qa/campaign_short_player_continue_20261117/native_entry_geometry.json)

## 2026-11-17 Windows 战役整合候选

`5acd8be2` 完成原生离线启动。精确编译包中，黄泥冈冷进首帧到次帧 389.28 → 9.23 ms。核对八章续玩准入、30 条四语回读，以及野猪林独立存档、恢复、胜利与旧档拒绝。 [候选收据](../qa/battle_entry_timing_20261116/windows_candidate_5acd8be2.json)

## 2026-11-17 黄泥冈首屏头像后台读取

首帧后的七张商贩头像和开场对白的吴用常服头像提前后台读取。黄泥冈源码前后两帧间隔 419.51 → 8.08 ms，核对英雄栏、吴用对白原头像和战场正常返回。 [黄泥冈首屏头像](../qa/battle_entry_timing_20261116/README.md#黄泥冈首屏头像后台读取)

## 2026-11-17 Windows 出征优化候选

本地 Windows 候选 4cc25919 原生离线启动，精确编译包通过祝家庄、黄泥冈和经典驻守三路出征及返回。祝家庄首帧约 394 ms，最长两帧间隔 251 ms，七组布景与七组角色帧均确认。 [候选收据](../qa/battle_entry_timing_20261116/windows_candidate_4cc25919.json)

## 2026-11-17 祝家庄开场布景贴图后台读取

Windows 出征期间后台读取祠堂和六组地饰，接入同一批环境贴图。源码单次对照的布景摆放 202.07 → 74.36 ms，七处沿用原贴图，开战与返回通过。 [祝家庄布景](../qa/battle_entry_timing_20261116/README.md#祝家庄开场布景贴图后台读取)

## 2026-11-17 祝家庄开场角色帧后台读取

Windows 出征时后台准备林冲和六名俘虏的开场帧，复用黄泥冈的读取时序。祝家庄就绪到渲染提交由 307.93 降至 75.29 ms。两关的 14 组首帧与原资源一致，进场和返回通过。Windows 新包与 Steam 待验。 [祝家庄首帧](../qa/battle_entry_timing_20261116/README.md#祝家庄开场角色帧后台读取)

## 2026-11-17 地表遮罩硬边复用

每次生成地表遮罩时在局部数组中先计算硬边，相邻格共用。祝家庄同图中位 30.75 → 10.77 ms。实际开战绑定的纹理与原算法一致，八章布局及地图边界定向共 45 项通过。[验证](../qa/battle_entry_timing_20261116/README.md#地表遮罩硬边复用)

## 2026-11-17 整合候选连续模式切换

在 `413b95bb` 精确编译包实测祝家庄、经典和史诗驻守、1v1、竞技场及重进。六次开打与返回正常，30 个旧战场引用均释放。祝家庄首次可见加载提示后仍有约 0.63 秒停帧，追加单次挂载分段以定位后续优化。[记录](../qa/battle_entry_timing_20261116/windows_mode_switch_413b95bb.json)

## 2026-11-17 八章续玩与四语整合候选

`413b95bb` 导出 Windows Steam 候选，原生 EXE 离线启动通过。编译包确认八章入口与新增的 30 条四语文案，祝家庄和随机驻守按钮至首帧约 0.70 和 0.69 秒。六文件清单及四语公告草案已整理。[收据](../qa/battle_entry_timing_20261116/windows_candidate_413b95bb.json)

## 2026-11-17 大名府战报四语

三名内应的暴露与恢复、两营断援、两名伤员撤离及失败结算改用十二条完整源句。切换四语后战报和结算随之更新，81 项定向检查通过。[验证](../qa/battle_entry_localization_20261116/README.md#大名府战报四语)

## 2026-11-17 江州与高俅界面四语

江州四个旗标与四条战报保留完整源句。高俅外港和内港举火旗标、押俘和直接收兵两条结局同样可在切换语言后刷新。四语定向检查 60 项通过。[验证](../qa/battle_entry_localization_20261116/README.md#江州与高俅界面四语)

## 2026-11-17 连环马战报四语

连环马北路、南路的集结、冲锋和断援六条消息改为完整的词库源句。定向验证四语切换后战报翻译，以及结算页读回原断援条目，47 项通过。[验证](../qa/campaign_cavalry_escort_20261116/README.md#两路战报四语)

## 2026-11-17 随机驻守首帧

随机驻守点击开战先显示加载画面，偏好事务在首帧后执行。Windows 编译包同探针对照，首帧反馈 135.12 → 21.01 ms，17 波和 41 秒间隔实际生效并写入磁盘。新版原生 EXE 离线启动通过。Steam 上传待开发收尾。[验收](../qa/battle_entry_timing_20261116/windows_candidate_e5bf9414.json)

## 2026-11-17 八章续玩 Windows 候选

按 `72952e43` 导出 Windows Steam 候选。原生 EXE 离线启动通过，精确编译包验证八章准入、野猪林读档完成演义 3/3 与终局拒绝，祝家庄和随机驻守点击到首帧分别为 0.58 和 0.54 秒。六文件载荷已核对摘要。Steam 上传待开发收尾。[收据](../qa/battle_entry_timing_20261116/windows_candidate_72952e43.json)

## 2026-11-17 三个短篇玩家续玩

野猪林、黄泥冈和快活林加入玩家续玩范围。三章分别在北路歇脚途中、载重车落地、酒路反击窗口保存，独立进程读回后都完成正常通关，并验证终局旧档拒绝。开发源码的玩家续玩已覆盖八章。[三章验收](../qa/campaign_short_player_continue_20261117/README.md)

## 2026-11-17 江州玩家续玩

江州加入玩家续玩范围。白龙庙会合后暂停保存，另起进程读回两名获救者、六名好汉、军资及会合状态，再继续登船。实战结算写入四项演义，第三进程拦截已完结存档并保留战役进度。[验证](../qa/campaign_pursuit_20261116/README.md#江州玩家续玩)

## 2026-11-17 高俅玩家续玩

高俅加入玩家续玩范围。张顺接俘后暂停保存，重启从主菜单读回原船、待交接任务和三批出兵状态，正常靠岸押堂、四项演义结算。第三进程拦截已完结存档，原档与战役进度保留。[验证](../qa/campaign_fire_readiness_20261116/README.md#高俅玩家续玩)

## 2026-11-17 大名府玩家续玩

大名府加入玩家续玩范围。强攻时卢俊义先撤，石秀和六名追兵仍在场，在暂停菜单保存退出；独立进程从主菜单恢复并完成撤离，正常结算。第三进程拒绝已完结旧档且保留原档和进度。三进程 35 项通过。[验证](../qa/campaign_wounded_selection_20261116/README.md#大名府玩家续玩)

## 2026-11-17 连环马玩家续玩

连环马加入玩家续玩范围。北路出击后暂停保存，独立进程从主菜单读回十二骑、护军、两路状态与军资，实际击溃十二骑并攻破大营。第三进程拦截已结算存档，存档和进度未被改写。三进程 24 项通过。当前为源码验证，Windows 发行包和 Steam 客户端待验。[验收](../qa/campaign_cavalry_escort_20261116/README.md#连环马玩家续玩)

## 2026-11-17 随机波次保存与出征

Windows 编译包对照中，随机波次开战至加载反馈从 671.39 ms 降至 153.00 ms，战场首帧从 1.03 秒到 0.51 秒。17 波和 41 秒间隔均落盘。[随机波次开战对照](../qa/battle_entry_timing_20261116/README.md#随机波次偏好保存与进场)

## 2026-11-17 战役结算 Windows 候选

本地 `a51c3453` 通过原生离线启动检查。发行编译包在编辑器宿主从菜单点出征，祝家庄约 0.69 秒出首帧，复用一次启动身份。[Windows 结算候选回执](../qa/campaign_siege_20261116/settlement_integration/windows_candidate_a51c3453.json)

## 2026-11-17 战役结算源码整合

合入恢复与 Steam 奖励账本，修复故障页退出并补七条四语文案。四语故障页及三进程模拟账号续玩结算通过。[战役结算源码整合](../qa/campaign_siege_20261116/README.md#战役结算源码整合)

## 2026-11-17 历史 Steam 结算与离线启动

独立候选已走通祝家庄绑定模拟账号保存、续战结算、离线重启和统计就绪后补发，23 项通过。[历史 Steam 结算的离线启动](../qa/campaign_siege_20261116/README.md#历史-steam-结算的离线启动)

## 2026-11-17 结算中断候选复验

将旧候选中的结算恢复模块合到现行源码的独立工程。祝家庄在受控中断后补写一次演义 3/3 与下一章解锁，再启动零次恢复。18 项通过。[结算中断候选复验](../qa/campaign_siege_20261116/README.md#现行版本的结算中断候选)

## 2026-11-17 祝家庄续玩候选封装

Windows 候选 `2115c08f` 原生 EXE 离线启动通过。用编辑器宿主加载同一发行编译包，两进程实际按钮保存、继续和包内身份共 33 项通过，已核对 Depot 六文件。[Windows 续玩候选回执](../qa/campaign_siege_20261116/player_continue/windows_candidate_2115c08f.json)

## 2026-11-17 祝家庄玩家续玩入口

祝家庄加入 Windows Steam 候选的玩家续玩范围。隔离双进程验证实际暂停菜单保存和主菜单继续，31 项通过。[祝家庄玩家续玩入口](../qa/campaign_siege_20261116/README.md#祝家庄玩家续玩入口)

## 2026-11-17 史诗驻守偏好与战役续玩

修复战役带着六人驻守偏好进场时的存档拒绝。用祝家庄暂停菜单保存和独立主菜单继续复验，17 项通过。[从史诗驻守返回后的战役续玩](../qa/campaign_siege_20261116/README.md#从史诗驻守返回后的战役续玩)

## 2026-11-17 祝家庄触屏操作

前营金矿、孙立偏门接应和伤员撤离按输入显示轻点或右键。七条四语，15 项定向通过。[祝家庄触屏操作](../qa/campaign_siege_20261116/README.md#前营采金接应与撤离的触屏提示)

## 2026-11-17 连环马教场与下钩提示

查看演练骑可按实际进度看到引骑、后撤与两人合击。正式战斗的下钩操作按键鼠和触屏显示，新增十条四语文案。12 项定向通过。[教场阶段与触屏下钩](../qa/campaign_cavalry_escort_20261116/README.md#教场阶段与触屏下钩)

## 2026-11-17 大名府夺门与开枷提示

南门接应分别反馈缺人或守军未清，查看栏只提示可见守军。到齐后按输入方式说明夺门和开枷，伤员可选中后轻点城外接应地。12 条四语，15 项定向通过。[大名府夺门与开枷提示](../qa/campaign_coordination_20261116/README.md#火号后的夺门与开枷提示)

## 2026-11-17 高俅举火提示与双船触屏撤离

查看栏按火点、接应船和可见连船显示准备进度及就绪提示。编组轻点被选中船只压住的任务旗标，可正确发出任务。17 项定向通过。[高俅举火与双船撤离](../qa/campaign_fire_readiness_20261116/README.md#触屏举火与双船撤离)

## 2026-11-17 江州登船提示

宋江、戴宗的查看栏会在到达登船点且可见官军靠近时提示护卫清场。清场后仍需再下令。触屏解缚和登船改用轻点提示。五条四语、13 项定向通过。[江州登船提示](../qa/campaign_pursuit_20261116/README.md#登船点危险提示与触屏指令)

## 2026-11-17 三个短篇的任务提示

野猪林触屏拦棍、护送人数，黄泥冈运输旗标定位和快活林反击技能名改用实际输入与动作名称。18 条四语、26 项定向检查通过。[三个短篇的任务提示](../qa/battle_entry_timing_20261116/README.md#三个短篇的任务提示)

## 2026-11-17 触屏任务旗标与四语提示

触屏任务定位提示改用轻点。选中可办理人物后，旗标即使与囚犯或当前所选人物重叠也能下令。桌面触屏预览实际完成野猪林拦棍，22 项定向检查通过。[触屏任务旗标](../qa/battle_entry_timing_20261116/README.md#触屏任务旗标与提示)

## 2026-11-17 Windows 战役小修候选

Windows 本地候选 `455f2c62` 已封装，原生 EXE 离线启动及黄泥冈、快活林、大名府直达短测通过。同一个编译包运行七种菜单入口，八次开战及返回，点击至战场首帧 0.57–1.02 秒。[Windows 战役小修候选](../qa/battle_entry_timing_20261116/README.md#windows-战役小修候选)

## 2026-11-17 黄泥冈实战掉车续玩

吴用载货倒下后停在原车落地、押队仍在交战的状态保存。独立读档，晁盖接回原车并交付两担，最终七车十一担。26 项检查通过。[黄泥冈重车落地后续玩](../qa/campaign_transport_groups_20261116/README.md#实战重车落地后续玩)

## 2026-11-17 黄泥冈载货阵亡与重车叠旗

实战发现重车和接手旗重合时，右键在任务识别前被判为攻击。修复后用同一重合状态复验，晁盖接手吴用留下的第 2 车，交付两担，全队最终七车十一担通关。13 项通过。[黄泥冈载货伤亡实战](../qa/campaign_transport_groups_20261116/README.md#载货途中被击倒与原车接力)

## 2026-11-17 黄泥冈重车掉落定位

顶栏提示仍待接手的重车数，空手七星的「下一步」优先定位可接的重车。实际右键接手后清除提示并转到交付。两条四语文案，22 项定向检查通过。[黄泥冈掉车定位](../qa/campaign_transport_groups_20261116/README.md#重车掉落后的定位)

## 2026-11-17 野猪林强救解缚续玩

提前现身制服两名解差，林冲正在解缚时保存。独立进程读回计时和原人，完成照伤，再下一道出林令，四人到齐，基础胜利。17 项定向检查通过。[野猪林强救解缚续玩](../qa/campaign_escort_arrival_20261116/README.md#提前强救解缚途中续玩)

## 2026-11-17 野猪林歇脚途中续玩

北路拦棍救援后，在四人往歇脚处行进时保存。独立进程读回原人、原地、原指令，直接完成歇脚，再下一道出林令，演义 3/3。18 项定向检查通过。[野猪林歇脚途中续玩](../qa/campaign_escort_arrival_20261116/README.md#歇脚途中保存与续玩)

## 2026-11-17 快活林酒路反击续玩

修复查看栏把基础冷却显示为鸳鸯脚的剩余冷却。重启后在同一个破绽反击命中，施恩收回酒店，演义 4/4。38 项通过。[快活林反击续玩](../qa/campaign_counter_window_20261116/README.md#酒路反击窗口续玩)

## 2026-11-17 黄泥冈强夺装货接力后续玩

晁盖接手第 4 车并装载后保存退出。新进程保留原车和已交付四车七担，继续交付余车并收拢，以七车十一担通关。33 项通过。[黄泥冈强夺续玩](../qa/campaign_transport_groups_20261116/README.md#强夺装货接力后续玩)

## 2026-11-17 高俅张顺接俘后续玩

接俘后保存退出，独立进程读档保留原船和待交接任务，继续用原船靠岸并押俘到忠义堂，演义 4/4。23 项通过。[押俘续玩](../qa/campaign_fire_readiness_20261116/README.md#张顺接俘后续玩)

## 2026-11-17 高俅内港举火后续玩

火区还剩 7.47 秒时保存退出，独立进程读档后保留火区和原载船。两船撤离，原刘唐返港，普通舰队收兵，火攻演义保留。21 项通过。[高俅续玩](../qa/campaign_fire_readiness_20261116/README.md#内港举火后续玩)

## 2026-11-17 大名府强攻后分批撤离续玩

修复一名伤员先撤出导致存档失败的问题。实际强攻保存退出后，独立进程保留卢俊义已撤离的战果，继续护送石秀并取胜。共 24 项通过。[大名府强攻续玩](../qa/campaign_wounded_selection_20261116/README.md#强攻后分批撤离续玩)

## 2026-11-17 大名府举火夺门后续玩

举火夺门后，在原留守队倒计时剩 14 秒时保存退出。第二进程读档后留守队按时出动，原卢俊义、石秀实际撤出，演义 3/3。两个进程共 22 项通过。[大名府续玩](../qa/campaign_wounded_selection_20261116/README.md#举火夺门后续玩)

## 2026-11-17 Windows 正式更新

冻结源码 `65ac43ac` 并导出 Windows Steam 包。Windows Build `26719792` 已在正式分支上线，四语公告已回读，本机 Steam 已完成下载和安装。[发行记录](STEAM_UPDATE_20261117.md)

## 2026-11-17 江州会合后续玩

修复江州保存时误把地图定位按钮当成开船引用的问题。独立的保存退出、主菜单读档及继续撤离共通过 21 项，六名好汉和宋江、戴宗均登船，演义 4/4。[江州会合后续玩](../qa/campaign_pursuit_20261116/README.md#白龙庙会合后续玩)

## 2026-11-17 江州白龙庙会合进度

江州定位白龙庙时显示到齐人数、缺席好汉和会合失效后的登船提示。18 项通过，实跑白龙庙路线获得演义 4/4。[江州会合进度](../qa/campaign_pursuit_20261116/README.md#白龙庙会合进度)

## 2026-11-17 继续上次战斗后台校验

继续入口接手主菜单尚在运行的身份校验。私有祝家庄档案在独立进程读回，校验期间持续出帧，无档时直接提示。19 项通过。[继续读取验证](../qa/battle_entry_timing_20261116/README.md#继续上次战斗后台校验)

## 2026-11-17 Windows 候选更新

使用 `d645e44f` 封装。Windows 原生 EXE 离线启动通过。编译包实际运行六种入口、四语和六次正常返回，祝家庄可定位可采矿点，黄泥冈原存档文字可按当前语言显示接力报告。[本地 Windows 候选](../qa/battle_entry_timing_20261116/README.md#windows-含矿点与接力补译的候选)

## 2026-11-17 祝家庄结算中断复验

独立候选 `3954f0ba` 冷导入通过。定向夹具验证终局落盘后中断、重启补写和再次重启，共三个进程、18 项通过。演义 3/3 和下一章解锁只应用一次。[终局恢复候选](../qa/campaign_siege_20261116/README.md#终局恢复候选)

## 2026-11-17 战役终局恢复候选合并

在独立候选内合并现行续玩菜单与原结算恢复模块，核对 7,187 个候选输入。共享引擎被占用，第二候选冷导入及结算中断恢复仍待执行。[终局恢复候选](../qa/campaign_siege_20261116/README.md#终局恢复候选)

## 2026-11-17 祝家庄菜单续玩

隔离配置中通过实际「保存并退出游戏」和「继续上次战斗」完成两个独立进程的 13 项检查。另回读上次实战胜利写盘的祝家庄演义 3/3 与下一章解锁。[菜单续玩与进度](../qa/campaign_siege_20261116/README.md#菜单续玩与本地进度回读)

## 2026-11-17 祝家庄战场保存、撤离与结算

修正飞行弹道导致的存档拒绝。四个独立进程验证首存、继续、再存、七人归营胜利和终局旧档拒绝，45 项通过，演义 3/3。[祝家庄实战撤离续玩](../qa/campaign_siege_20261116/README.md#实战撤离续玩)

## 2026-11-17 祝家庄前营金矿定位

任务栏可查看仍可采的前营金矿，优先定位采运工人较少的矿点并显示余量。正门破后缺金时，任务说明给出查看矿点、集市卖木和切断援军的选项。[祝家庄前营金矿](../qa/campaign_siege_20261116/README.md#前营金矿定位)

## 2026-11-17 黄泥冈伤亡接力四语

补齐伤亡和空车、载重车掉落报告的四语重译。原语言的报告文本在格式缓存清空后仍可切换为当前语言。单次定向验证 20 项通过。[黄泥冈接力文案](../qa/campaign_transport_groups_20261116/README.md#伤亡接力报告四语)

## 2026-11-17 Windows 战役提示整合候选

使用 `d8085327` 封装。原生 EXE 离线启动通过，同一编译包验证了三关战役与三种自由模式，四语加载、六次返回和运行身份一致性均通过。实测高俅首批预警和两个定位、祝家庄外营查看与迷雾约束，完整词库摘要与构建输入一致。[最新 Windows 候选](../qa/battle_entry_timing_20261116/README.md#windows-战役提示整合候选)

## 2026-11-17 祝家庄侦察后查看打法

祝家庄查看可见外营、北矿守军、正门和偏门时，面板给出断援、占矿、护械或接应的下一步。孙立到场或阵亡会更新偏门建议。四语与英文窄窗定向 12 项通过。同步修复快速返回时旧 HUD 的待处理排版。[祝家庄侦察查看](../qa/campaign_siege_20261116/README.md#侦察后查看打法)

## 2026-11-17 高俅三批预警与两线定位

高俅三批在出发前约 25 秒各提示一次。首批提示岸船互援，第二批提示备火和接应，第三批提示判断座船及护航位置。火攻失去条件、座船先停时自动提示续战。任务栏新增东山关与内港定位。新增七条四语。定向 11 项通过。[高俅三批预警与定位](../qa/campaign_flagship_escort_20261116/README.md#开战前预警与两线定位)

## 2026-11-17 高俅安全撤离后实际失船

高俅两艘接应船在 368.73 游戏秒安全撤离，随后阮小二原载船在 586.40 秒的采样前遭官船击沉。忠义堂正常支付 175 金、34 木重新集结刘唐。最终基础收兵，火攻演义保留，本局演义 3/4。9 项通过。[高俅撤离后失船实跑](../qa/campaign_naval_recovery_20261116/README.md#两船安全撤离后失船)

## 2026-11-17 Windows 黄泥冈首帧候选

使用 `d05b01d0` 封装。离线原生启动通过，四语、四类模式和黄泥冈重进由同一编译包验证。黄泥冈首次启动前七套站姿进入缓存，重进复用，六次均可回菜单。游戏内光标使用 CPU 图像。[最新 Windows 候选](../qa/battle_entry_timing_20261116/README.md#windows-黄泥冈首帧优化发行候选)

## 2026-11-17 黄泥冈开场站姿

Windows 黄泥冈加载时后台读取七名好汉的东南向站姿。定点冷进对照从场景就绪到首帧 267.31 → 69.23 ms。七套站姿在安装前已缓存，重进直接复用。[黄泥冈首帧分段](../qa/battle_entry_timing_20261116/README.md#黄泥冈首帧站姿后台读取)

## 2026-11-17 Windows 进场分段与光标

Windows 战场光标直接使用 CPU 图像。Vulkan 定向对照中，黄泥冈首次光标阶段 31.04 → 22.51 ms，重进 15.27 → 5.35 ms。竞技场也有下降，七种光标像素一致。[进场分段与光标回读](../qa/battle_entry_timing_20261116/README.md#windows-进场分段与光标)

## 2026-11-17 Windows 72 FPS 候选

使用 `7341bd27` 封装，实际运行输入与长测的 `88e03a75` 相同。离线原生启动通过，四语、四入口及高俅重进由同一编译包验证。默认加载上限 72 FPS，既有 45 FPS 上限保留。五次正常返回。[最新 Windows 候选](../qa/battle_entry_timing_20261116/README.md#windows-含-72-fps-加载上限的候选)

## 2026-11-17 Windows 72 FPS 长测

实跑 1808.448 秒，109 次进出，关键节点释放 109/109。最差一分钟 P95 14.123 ms、P99 14.371 ms。旧工具把冷启动读数计入内存趋势。修正后从预热快照起算，原数据回放显示私有内存增加 64.41 MiB，低于 128 MiB 门槛。保留实跑原判定。[72 FPS 长测结果](../qa/battle_entry_timing_20261116/README.md#windows-72-fps-模式切换三十分钟)

## 2026-11-17 Windows 加载动画帧时

分段诊断将加载限制 60 FPS 与 72 FPS 交替对照，P95 17.070 → 14.275 ms。Windows 加载上限修改后，两条正常入口验证默认上限、低上限和返回前恢复。[Windows 加载帧时分段](../qa/battle_entry_timing_20261116/README.md#windows-加载动画与场景切换帧时)

## 2026-11-17 Windows 候选四入口与重复进场

使用实际交付 EXE 中的同一编译包，原菜单进入战役、高俅重进、驻守、1v1 及竞技场。四语加载及五轮关键节点释放通过。[当前 Windows 四入口验证](../qa/battle_entry_timing_20261116/README.md#windows-候选四入口与重复进场)

## 2026-11-17 Windows Steam 候选发布准备

补齐两份许可证，独立准备 Windows Depot 六文件并读回摘要。四语公告保持草案状态。[Windows Steam 候选交接](STEAM_CANDIDATE_20261117.md)

## 2026-11-17 Windows 候选成品内容核对

从 7bd1f0e5 交付 EXE 的内嵌包核对 8,369 项，八章脚本、菜单场景和内容身份均有打包条目，4,852 条本地化键来自与 Git 源文件一致的实际载荷。[Windows 候选的成品包核对](../qa/battle_entry_timing_20261116/README.md#windows-候选成品内容核对)

## 2026-11-17 Windows 本地候选 7bd1f0e5

Windows Steam 预设导出，原生离线启动 180 帧，核对四个发行文件。候选覆盖最新源码校验优化。[Windows 本地候选 7bd1f0e5](../qa/battle_entry_timing_20261116/README.md#windows-本地候选-7bd1f0e5)

## 2026-11-17 源码清单组装优化

按原顺序一次合并身份清单行，复核扫描直接读取首遍记录。祝家庄重进至战场首帧 14.93 秒 → 11.31 秒，和独立全字节清单身份一致。[源码清单组装优化](../qa/battle_entry_timing_20261116/README.md#源码清单组装优化)

## 2026-11-17 Windows 源码目录校验复用

Windows 源码目录校验复用一个 DirAccess，保留实时父目录与链接检查。祝家庄重进到首帧 19.00 秒 → 15.65 秒，三条进场、独立文件内容身份以及三个路径判断通过。[Windows 源码目录校验复用](../qa/battle_entry_timing_20261116/README.md#windows-源码目录校验复用)

## 2026-11-17 模式切换长测接入正式菜单

六条路线均实际进入战斗并回主菜单，首轮六次抽查节点全部释放。全程 1818.864 秒，共 70 次进出。资源与内存回收均在预热基线容差内，未检出持续单调增长。最差一分钟 P95 16.991 ms、P99 17.293 ms。完整长测未通过。[模式切换长测结果](../qa/battle_entry_timing_20261116/README.md#windows-主菜单模式切换三十分钟)

## 2026-11-17 单位绘制优化 Windows 候选

`7ef55d27` 同运行源于通过十分钟帧时门槛的 `960c9408`。Windows Steam 预设导出后在独立离线档案原生启动 180 帧，四个发行文件逐项校验。[Windows 本地候选 7ef55d27](../qa/battle_entry_timing_20261116/README.md#windows-本地候选-7ef55d27)

## 2026-11-17 高俅单位绘制优化后的十分钟复测

稳定源码 `960c9408` 正常速度覆盖三批水陆战斗，13 项完整性检查通过。全段整帧 P95 17.531 → 16.045 ms，P99 20.561 → 18.634 ms。[高俅稳定分支十分钟结果](../qa/campaign_sustained_performance_20261116/README.md#单位绘制优化后的十分钟复测)


## 2026-11-17 单位绘制复用建筑贴图和标记判断

高俅每八帧 280 次单位绘制，交替 16 组中位 26.285 → 17.607 ms。高俅简中及英语、黄泥冈和快活林同视口像素一致，24 项检查通过。[单位绘制复用验证](../qa/campaign_sustained_performance_20261116/README.md#单位绘制复用建筑贴图和标记判断)

## 2026-11-17 高俅后半场慢帧定位

一次 548.015 秒正常速度诊断，13 项通过，553 条战况匹配。第 9 分钟单位绘制 P95 5.308 ms，每帧剔除精灵和建筑本体耗时后 P95 为 3.307 ms。[高俅后半场分段采样](../qa/campaign_sustained_performance_20261116/README.md#高俅后半场分段采样)

## 2026-11-17 高俅官军战船预读后的十分钟复测

稳定源码 `9f94f0f3` 正常速度覆盖三批水陆战斗，13 项完整性检查通过。全段整帧 P95 18.448 → 17.531 ms，P99 23.074 → 20.561 ms。[高俅稳定分支十分钟结果](../qa/campaign_sustained_performance_20261116/README.md#官军战船预读后的十分钟复测)


## 2026-11-17 Windows 原生英文高俅关

候选 bd057018 在独立离线目录直达高俅关，按 660 帧正常退出。视口核对英文关名、首段旁白及继续按钮。1280×720 的部分单位和技能栏文字省略显示。Windows 锁屏，Steam 前台点击及首次和再次进场时间待测。[Windows 原生英文高俅关](../qa/battle_entry_timing_20261116/README.md#windows-原生英文高俅关)

## 2026-11-17 Windows 本地候选 bd057018

Windows Steam 预设导出，实际 EXE 离线启动 180 帧，同一编译包四入口各进场开战一次。四语加载提示和高俅两张战船预读通过。[当前 Windows 本地候选](../qa/battle_entry_timing_20261116/README.md#windows-本地候选-bd057018)

## 2026-11-17 首批攻防分段与战船预读

首批出兵前后三项优化的五次同进程对照均通过。Windows 高俅入口后台读取官军战船西北和西南向常态贴图，实测两条正式贴图路由命中。[首批攻防分段与战船预读](../qa/campaign_sustained_performance_20261116/README.md#首批攻防分段与战船预读)


## 2026-11-17 高俅迷雾与地形优化后的十分钟复测

稳定源码 `aed84d03` 正常速度覆盖三批水陆战斗，13 项完整性检查通过。全段整帧 P95 17.196 → 18.448 ms，P99 20.038 → 23.074 ms。[高俅稳定分支十分钟结果](../qa/campaign_sustained_performance_20261116/README.md#迷雾与地形优化后的十分钟复测)


## 2026-11-17 平坦地形直接读取高度

四角等高的格直接取该高度。高俅实际部署位置和坡度邻点的 10,350 次查询中位 4.432 → 3.666 ms。[地形高度定向复测](../qa/campaign_sustained_performance_20261116/README.md#平坦地形直接读取高度)


## 2026-11-17 布景迷雾检查格复用

布景节点按位置和净空高度复用脚下及顶部格索引。50 次实景刷新中位 31.019 → 24.823 ms。[布景迷雾复测](../qa/campaign_sustained_performance_20261116/README.md#布景迷雾检查格复用)


## 2026-11-17 迷雾重叠视野

同一次刷新先合并相交的视野范围，再写入明亮格。高俅实际开局 20 次刷新中位 3.563 → 2.713 ms。[重叠视野复测](../qa/campaign_sustained_performance_20261116/README.md#迷雾重叠视野区间合并)


## 2026-11-17 高俅普通单位美术复用后的十分钟复测

稳定源码 `560deef6` 正常速度覆盖三批水陆战斗，13 项完整性检查通过。全段整帧 P95 20.330 → 17.196 ms，P99 24.077 → 20.038 ms。[高俅稳定分支十分钟结果](../qa/campaign_sustained_performance_20261116/README.md#普通单位美术复用后的十分钟复测)


## 2026-11-17 普通单位美术跨帧复用

普通资源的贴图、帧序列和方向解析由同场战斗复用，保留同帧的战役专用造型策略。实际兵种混合查询的 8 帧配对中位 7.752 → 1.200 ms。[普通单位美术复用](../qa/campaign_sustained_performance_20261116/README.md#普通单位美术跨帧复用)


## 2026-11-17 战船绘制复用贴图解析

船只贴图和镜像判定取自同一次解析。有战役物件贴图时跳过被覆盖的通用立绘查找。实际战场 60 次绘制回调中位 3.779 → 2.206 ms。[战船绘制定向复测](../qa/campaign_sustained_performance_20261116/README.md#战船贴图与朝向合并查询)


## 2026-11-17 高俅阴影与树冠优化后的十分钟复测

稳定源码 `cc860253` 正常速度覆盖三批水陆战斗，13 项完整性检查通过。全段整帧 P95 19.552 → 20.330 ms，P99 23.186 → 24.077 ms。[高俅稳定分支十分钟结果](../qa/campaign_sustained_performance_20261116/README.md#阴影与树冠优化后的十分钟复测)


## 2026-11-17 进场提示与 1v1 四语切换

加载提示显示对应战役关名或模式。1v1 难度规则及经济与兵种指南在切换语言时立即更新。运行验收 545 项通过。出征与模式进场等待继续追踪。[本地化复查](../qa/battle_entry_timing_20261116/README.md#四语进场文案复查) · [问题记录](DEVELOPMENT_PLAN.md#2026-11-16-出征与模式进场卡顿)

## 2026-11-17 梁山树冠遮挡范围筛选

树冠和门楼仅对附近单位检查遮挡。60 次刷新中位 20.201 → 18.046 ms，55 秒正常速度交战通过定向对照。[树冠遮挡复测](../qa/campaign_sustained_performance_20261116/README.md#梁山树冠遮挡范围筛选)


## 2026-11-17 静止单位复用阴影坡面

阴影槽位在同一坐标、同一张高度场复用原变换。24 个单位站定时从 24 次坡面重算降到零，60 次静止刷新中位 10.845 → 5.317 ms。[静止单位阴影坡面复测](../qa/campaign_sustained_performance_20261116/README.md#静止单位复用阴影坡面)


## 2026-11-17 单位阴影变换与颜色提交

同槽位变换和颜色相同就跳过渲染器写入。24 个静止单位的阴影从 48 次写入降到零，移动、重新显示、扩容及装入恢复缓冲的定向对照一致。[单位阴影复测](../qa/campaign_sustained_performance_20261116/README.md#单位阴影变换与颜色提交)


## 2026-11-17 同帧复用单位资源查询

静态贴图、动画帧和有方向的资源结果按同一帧复用。十类贴图与动画路径结果一致，重复 756 次混合查询的配对中位 4.013 → 0.805 ms。[单位资源查询复测](../qa/campaign_sustained_performance_20261116/README.md#同帧复用单位资源查询)


## 2026-11-17 高俅稳定分支十分钟复测

稳定源码 `5bf2ba1e` 正常速度覆盖三批水陆战斗，13 项完整性检查通过。全段整帧 P95 21.201 → 19.552 ms，P99 25.140 → 23.186 ms。[高俅稳定分支十分钟结果](../qa/campaign_sustained_performance_20261116/README.md#稳定分支十分钟复测)


## 2026-11-17 标签缓存与隐藏单位重绘

隐藏单位跳过物理重绘排队，显示时由引擎重绘。标签缓存按当前语言清理，重复 96 条标签对照中位 1.710 → 0.372 ms，55 秒整帧 P95 17.097 → 18.075 ms。初版字体信号在退出时报访问异常，移除后复测退出 0。[标签缓存与隐藏单位](../qa/campaign_sustained_performance_20261116/README.md#标签缓存与隐藏单位重绘)


## 2026-11-17 单位绘制去除重复查询

无静态贴图才走备用动画查询。名字和阴影共用一次排版，四种语言像素逐字节一致。高俅 165 秒定向对照后 45 秒单位绘制 P95 7.728 → 7.011 ms。[单位绘制对照](../qa/campaign_sustained_performance_20261116/README.md#单位绘制去除重复查询)


## 2026-11-17 高俅正常速度帧分段

单次 165 秒实渲覆盖首批水陆接战。13,409 帧、13 项完整性检查通过。单位绘制是已计时脚本中主要开销，样本中位 4.817 ms，后 45 秒 P95 7.728 ms。[高俅长局帧分段](../qa/campaign_sustained_performance_20261116/README.md#首批水陆接战的帧分段)


## 2026-11-17 Windows 原生高俅关直达

原生候选 `e3a752f9` 用隔离档案直达高俅，660 帧后退出 0，已查看原生视口中的关卡画面和首段对白。Windows 锁屏时暂未完成前台出征计时。[Windows 原生高俅画面](../qa/battle_entry_timing_20261116/README.md#windows-原生高俅关直达)


## 2026-11-17 Windows 进场优化候选

源提交 `e3a752f9` 已按 Windows Steam 预设导出并启动 180 帧。隔离渲染宿主挂载同一编译包，完成高俅、经典驻守、1v1 和竞技场四入口各一次开战。候选文件和两个收据保存在项目的 Windows候选 目录。[Windows 本地候选复测](../qa/battle_entry_timing_20261116/README.md#windows-本地候选四入口)


## 2026-11-17 Windows 进场地表贴图后台读取

剧情和驻守入口按关卡在加载画面准备地表贴图。高俅定向对照贴图绑定阶段 260.36 → 7.86 ms，驻守经典 30 关 7.92 ms，两条路径三张贴图均命中。[进场地表贴图复测](../qa/battle_entry_timing_20261116/README.md#进场地表贴图后台读取)


## 2026-11-17 梁山门楼与地表材质

RTS 门楼按地图的墙轴用原生门架，跳过旧正门位图读取。高俅关门楼初始化定向对照为 37.15 → 25.27 ms。地表材质单次细分为 294.46 ms，其中地表贴图路由加载及绑定约 260.36 ms。[梁山门楼与地表材质](../qa/battle_entry_timing_20261116/README.md#梁山门楼与地表材质)


## 2026-11-17 梁山布景树木校验

每次布景按三种树复用当次的贴图校验。高俅关校验从 106 次降到 3 次，战斗节点挂入至就绪的单样本对照为 851.44 → 690.98 ms。树木和地面投影数据逐项摘要一致。[梁山布景校验对照](../qa/battle_entry_timing_20261116/README.md#梁山布景树木校验)


## 2026-11-17 高俅英雄栏头像预读

Windows 高俅关在出征时后台读取英雄栏四张初始头像。定位到首次对白切换时三次绘制共 111.996 ms，定向对照点击至下一帧 147.438 → 48.090 ms。[高俅英雄栏首次绘制](../qa/battle_entry_timing_20261116/README.md#高俅英雄栏首次绘制)


## 2026-11-17 高俅首段对白与吴用资源

Windows 高俅出征后台队列加入吴用立绘与东南向行走动画。首段按钮回调实测 28.13 → 2.02 ms，首帧仍有 151.74 ms 间隔。[高俅首段对白复测](../qa/battle_entry_timing_20261116/README.md#高俅首段对白与吴用资源)


## 2026-11-17 高俅关刘唐技能图标预读

Windows 出征时后台读取四张技能图标。单次实渲复测，刘唐首次选择至画出从 149.52 ms 降到 17.69 ms，四张图标均命中缓存，小地图移动成功。进场首帧与开场连续按键的停顿仍待排查。[刘唐首次选择复测](../qa/battle_entry_timing_20261116/README.md#刘唐技能图标后台读取)


## 2026-11-16 高俅首次选择与移动分段

分开首次选择及移动后，刘唐选择首帧 149.52 ms，其中四技能图标同步读入 131.08 ms，移动首帧 3.46 ms。[高俅首条命令和选择分段](../qa/battle_entry_timing_20261116/README.md#高俅首条命令与选择分段)

## 2026-11-16 高俅出征动画预读

Windows 高俅剧情卡触发加载时并行预读，首帧前完成 12 套，开场原 132 ms 行走同步读取未重现。两侧可立即下移动指令，端到端延迟仍待改善。[高俅出征动画预读](../qa/battle_entry_timing_20261116/README.md#高俅出征时提前读取行走和攻击动画)

## 2026-11-16 刘唐行走动画后台读取

队列优先准备刘唐四向行走，实际接战时的西北向同步读取未重现。165 秒超过 33.3 ms 的帧数 6 → 3，P95 仍待达标。[刘唐行走动画后台读取](../qa/campaign_sustained_performance_20261116/README.md#高俅开场后台读取行走动画)

## 2026-11-16 高俅后台读取攻击动画

吴用、刘唐的八套四向攻击动画在开局分批后台读取。165 秒最慢帧 118.87 → 44.23 ms，超过 100 ms 的帧 2 → 0，170 条逐秒战况一致。[高俅后台读取对照](../qa/campaign_sustained_performance_20261116/README.md#高俅开场后台读取攻击动画)

## 2026-11-16 定位高俅慢帧并去掉重复动画读取

追踪确认吴用两个方向的攻击动画各重复同步读取，刘唐另有一次首次同步读取。路径验证和动画查帧现在共用已解码的原生资源，五条对照保持帧资源、顺序和偏移一致。[慢帧与动画读取记录](../qa/campaign_sustained_performance_20261116/README.md#慢帧归因与动画重复读取)

## 2026-11-16 高俅关十分钟同负载复测

604 条逐秒轨迹一致，平均 63.47 → 68.93 FPS，P95 21.396 → 21.201 ms 未达标，P99 24.924 → 25.140 ms 达标。三处最长停顿按时间定位，待补实际逐帧归因。[高俅关十分钟复测](../qa/campaign_sustained_performance_20261116/README.md#局部优化后的同负载复测)

## 2026-11-16 固定景物高度

城墙、树木等固定景物只在创建或场景挂载时同步高度，高俅、快活林和黄泥冈逐像素对照及重新挂载共 337 项通过。[固定景物高度短测](../qa/campaign_sustained_performance_20261116/README.md#固定景物高度短测)

## 2026-11-16 四模式进场和返回菜单

Windows 源码版完成五次进场和暂停确认返回主菜单。旧战场对象均释放，菜单回到 74 个节点、0 个孤儿节点。出征后 2.02–12.09 ms 绘制加载提示，返回 41.8–49.6 ms 画出主菜单。[进场与返回菜单记录](../qa/battle_entry_timing_20261116/README.md#源码版跨模式返回主菜单)


## 2026-11-16 减少水陆落点查找开销

编队及接近建筑时按原顺序只查当前圈的有效边界。高俅地图 24 艘船的目标格夹具批耗时中位数 4.04 → 1.16 ms，5008 次原规则与现行算法对照一致。整帧表现待实测。[水陆落点短测](../qa/campaign_sustained_performance_20261116/README.md#水陆编队落点短测)

## 2026-11-16 减少战场迷雾刷新开销

按行计算视野，按像素变化上传共享纹理。高俅关短测迷雾每物理步耗时中位数由 158.5 µs 降到 76.0 µs，像素和状态定向对照 9 项通过。整帧持续性能仍待优化。[迷雾短测](../qa/campaign_sustained_performance_20261116/README.md#迷雾短测对照)


## 2026-11-16 高俅关十分钟帧耗时

1×正常速度下实跑付费生产和三批水陆攻防。600 秒平均 63.47 FPS，P95 21.396 ms 未达标，P99 24.924 ms 达标，战斗释放后节点数回到开局前。四语静态复核覆盖 4,658 条显示源，缺译与格式错误为零。[高俅关持续帧耗时](../qa/campaign_sustained_performance_20261116/README.md)


## 2026-11-16 快活林起手预警

蒋门神起手时显示重拳或冲撞倒计时。冲撞警戒区把武松、施恩的碰撞半径计入，并标出前后端的危险范围。若地形完全挡住冲撞，蒋门神原地露出破绽，躲招演义只记录真正落空的招式。定向 13 项通过。[快活林起手预警](../qa/campaign_counter_window_20261116/README.md#起手倒计时与冲撞警戒区)

## 2026-11-16 黄泥冈重车接力

黄泥冈的重车落点受原推车人一侧的地面通路限制。掉落旗标优先放在车旁相通的空地，窄路上可落在本车格。接力者实际到车旁同侧才可接手，仍需另下出冈指令。11 项定向通过。[黄泥冈载重货车接力](../qa/campaign_transport_groups_20261116/README.md#载重货车掉落与接力)

## 2026-11-16 大名府夺门与追兵

夺门时核对实际带队的鲁智深或武松能否行动。已有伤员离开牢区时，仍存活的原留守队才会开始 15 秒倒计时。军情显示倒计时、追击中或已击退，玩家可以先截击留守队再带伤员撤出。17 项定向通过。[大名府夺门与撤离追兵](../qa/campaign_wounded_selection_20261116/README.md#夺门与撤离追兵)

## 2026-11-16 连环马提前歼骑与余骑定位

某路原甲马在出发前全歼时，军情显示该路余 0 骑，跳过这路后续集结预告和冲锋。北路打完而南路尚未出发时，任务指向准备南路。攻破大营后，两路军情直接显示剩余人数，「查看 · 余骑」定位离中军最近的一骑。定向 14 项通过。[连环马余骑定位](../qa/campaign_cavalry_escort_20261116/README.md#提前歼骑与余骑定位)

## 2026-11-16 祝家庄断援与破门

祝家庄拆南营后会提示庄内仍可训练守军，并在视野内提醒尚在出击或退守的旧部队。强攻偏门后，任务由已登记的破门事件保持攻庄阶段。两门可通时提示分兵，孙立阵亡后回到器械强攻建议。定向 16 项通过。[祝家庄断援与开门验收](../qa/campaign_siege_20261116/README.md#断援与开门后的战场提示)

## 2026-11-16 江州岸上好汉定位

江州的码头收队办理后，任务状态显示六名好汉已登船人数、阵亡人数和仍在岸上的人名。点击「查看 · 岸上好汉」可将镜头移到离码头最远的在世好汉。白龙庙实际路线 123.93 游戏秒完成，六名好汉及宋江、戴宗均登船，演义 4/4。16 项通过。[江州码头撤离反馈](../qa/campaign_pursuit_20261116/README.md#码头收队与岸上好汉)

## 2026-11-16 Windows 主菜单预读

等待主菜单后台校验完成后出征，Windows 诊断 EXE 的祝家庄、驻守战经典 30 关和 1v1 普通分别在 0.63、0.49、0.08 秒画出战场。刚开菜单立刻点竞技场的样本等了 5.13 秒，期间继续绘制加载。[Windows 主菜单预读](../qa/battle_entry_timing_20261116/README.md#windows-主菜单预读)

## 2026-11-16 高俅举火后接应船沉没

内港举火在 354 游戏秒观察到，阮小二载船在 368 游戏秒前被官船击沉。忠义堂花费 175 金、34 木重新集结刘唐，414 游戏秒见其在岸上出阵，460 游戏秒基础收兵。新增撤离前后失船的分支提示和绑定清理。实跑 11 项、撤离后定向 10 项通过。[举火后接应船损失](../qa/campaign_naval_recovery_20261116/README.md#举火后接应船损失)

## 2026-11-16 高俅内港举火

移近内港火点，处理已开始读条的船只挤碰，并区分三种未就绪状态。内港举火在 352 游戏秒观察到。阮氏两船完成安全撤离，原刘唐在 378 游戏秒由原船下岸。普通舰队在 458 游戏秒收兵，火攻演义保留。[内港举火实跑](../qa/campaign_fire_readiness_20261116/README.md#内港火点与举火读条)

## 2026-11-16 高俅载船沉没后重新集结

备火后仍载刘唐的原火船在 376 游戏秒的记录点前被击沉。忠义堂正常花费 175 金、34 木重新集结刘唐，423 游戏秒见其在岸上出阵。462 游戏秒收兵胜利，忠义堂剩 1500 生命。10 项实跑通过。[载船沉没后重新集结实跑](../qa/campaign_naval_recovery_20261116/README.md#载船沉没后重新集结并收兵)

## 2026-11-16 高俅关火攻受阻后改走基础胜利

备火后小船在接近内港火点时受伤，返航下令时剩 730/760 生命。原载船受玩家指令返港，原刘唐在 370 游戏秒回岸。余部继续用普通舰队和岸军作战，在 452 游戏秒基础胜利，忠义堂剩 1500 生命。10 项实跑通过。[受损后返港实跑](../qa/campaign_naval_recovery_20261116/README.md#火攻受阻后返港收兵)

## 2026-11-16 大名府潜入与开枷交接

受验前暴露指向恢复或强攻，牢院放行指向内院，南门和牢院皆通立即指向开枷。19 项定向通过。[牢院交接验收](../qa/campaign_coordination_20261116/README.md#牢院放行与开枷交接)

## 2026-11-16 高俅押俘与收兵结算

任务跟随封港、接俘、上岸及押堂进度。俘虏先到堂前、后来阵亡时，收兵判基础胜利，结算文案与演义失败一致。两种收尾共 20 项定向通过。[押俘收兵验收](../qa/campaign_flagship_escort_20261116/README.md#押俘进度与收兵结算)

## 2026-11-16 Windows 原生出征与竞技场计时

同发布模板的诊断 EXE 实测，祝家庄首次与重进耗时 6.17 s 和 5.77 s，竞技场首帧 5.23 s。三次均在后台扫描期间渲染加载状态，运行身份与同一原生进程的同步复核一致。[Windows 原生进场实测](../qa/battle_entry_timing_20261116/README.md#windows-原生-exe-进场实测)

## 2026-11-16 后台校验 Windows 发行候选

候选导入、导出和真实 EXE 独立启动均退出 0。同一编译包在隔离编辑器宿主中走完祝家庄、驻守战经典 30 关、1v1 普通难度和竞技场，各进两次并实际开打。八次加载提示均在后台校验运行期间绘制；编译包绑定身份与同步路径一致。发行 EXE 菜单计时仍待实测。[候选验证](../qa/battle_entry_timing_20261116/README.md#windows-本地发行候选)

## 2026-11-16 桌面进场后台校验

桌面主菜单转场显示四语加载动画，运行内容身份的文件读取移至后台。选择祝家庄首次和再次进场，加载提示分别在 4.24 和 2.05 毫秒画出，剧本均能正常开打，身份与保存、恢复用的同步方法一致。发行候选待验。[定向实测](../qa/battle_entry_timing_20261116/README.md#桌面后台校验)

## 2026-11-16 出征初始化分段诊断

两次源码出征中，文件树扫描和校验耗时 44.31 秒及 18.88 秒。正式包可执行文件的独立哈希耗时 5.90 秒及 7.23 秒。分段证据与正式包待验范围见[入口性能记录](../qa/battle_entry_timing_20261116/README.md#场景初始化分段)。

## 2026-11-16 出征卡顿量测

源码版三打祝家庄两次出征至首帧耗时 45.85 秒和 20.17 秒，战斗场景就绪前均未绘制新帧。已有数据落入性能待办。正式版外置计时未产出数据，隔离启动后锁屏遮挡界面，待完成实际操作量测。 [出征量测记录](../qa/battle_entry_timing_20261116/README.md)

## 2026-11-16 连环马两路余骑提示

连环马顶栏按原十二骑的所属路线更新。该路出击前显示倒计时，出击后显示活着的原骑兵数。军情第一行放两路，第二行放击溃、钩破和辎重。首次渲染发现英文 960 像素宽窗口会截断路线文字。缩短累计战况后，第二次夹具共 29 项通过，进程退出 0，脚本与引擎错误 0。已目检两路文字完整显示。[余骑提示验证](../qa/campaign_cavalry_escort_20261116/README.md#两路余骑与窄窗口军情)

## 2026-11-16 最新候选的连环马续玩链通过

最新冻结身份 `ad20ef6c` 完成四个独立进程的实际验证。首存及再存均通过原菜单动作保存并退出。恢复后原训练完成一次。原档继续后自然攻破大营，十二骑先钩破再击溃，四项演义达成。独立重启拒绝已结算的旧档 `LOCAL_RUN_TERMINAL`，保持存档、进度及奖励记录。保留首次导入原始收据和引擎锁恢复来源。首存 53 项、恢复与再存 76 项、胜利结算 167 项、旧档拒绝 65 项均通过。[最新候选续玩证据](../qa/campaign_resume_current_20261116/evidence/current_stable_07df0d96/README.md#2026-11-16-最新候选的连环马续玩链通过)

## 2026-11-16 八幕战役交接进度校对

已按有效证据校对各阶段的已验证范围和待验项，入口列出最新续玩候选、实际战役路线、四语补译及发版状态。[八幕战役路线图](CAMPAIGN_ROADMAP_20261116.md#当前落地进度)

## 2026-11-16 续玩验证复用首次导入

续玩宿主支持 `--recover-cold-lock`。首次导入及其来源校验已通过、共享引擎空闲且锁仍归该候选时，宿主可回收锁再开始验证。四个隔离夹具通过。[验证记录](../qa/campaign_resume_current_20261116/evidence/current_stable_07df0d96/README.md#首次导入锁恢复)

## 2026-11-16 最新战役续玩候选首次导入

本批从稳定源码 `07df0d96` 装配续玩候选，加入已验证的 25 个 Godot 脚本 UID，首次导入的 7,175 个规范输入保持一致。Godot 进程退出 0，耗时 76.465 秒，脚本及引擎错误 0。收尾时其他项目启动了 Godot，导入收据记录共享锁保留。本批证据覆盖首次导入和内容身份，独立保存、恢复、再保存、自然胜利及旧档拒绝仍待该候选实跑。[候选与校验记录](../qa/campaign_resume_current_20261116/evidence/current_stable_07df0d96/README.md)

## 2026-11-16 连环马同档通关与终局拒绝

在冻结来源 `627d59a1` 的原再保存槽继续。十二骑全部先钩破再击溃，733.33 游戏秒生擒韩滔，两辆付费撞车经南路由步军掩护攻破大营。自然胜利与四项演义均通过，终局落盘为第 3 代。胜利阶段 179 项通过，独立进程旧槽拒绝 65 项通过，拒绝码 `LOCAL_RUN_TERMINAL`，两阶段退出 0。复核进度、奖励及旧档字节，冻结来源一致。本批为原冻结候选的私有 Windows 验证。最新稳定源码候选需要独立导入和验证。[同档胜利与旧档拒绝原件](../qa/campaign_resume_current_20261116/evidence/protected_drill_candidate/ram_escort_terminal/)

## 2026-11-16 战役出征文案本地化与进场卡顿记录

补齐祝家庄、大名府的出征提示及城防、救援、存档确认的四语文案，修正创意工坊错误提示。已登记 Steam 版进场停顿反馈。[本地化验收](../qa/battle_entry_localization_20261116/README.md) · [问题记录](DEVELOPMENT_PLAN.md#2026-11-16-出征与模式进场卡顿)

## 2026-11-16 Steam 战役更新上线

Windows 正式分支更新至 Build `26699320`。六个发布文件经过 SteamPipe、服务端和客户端核对。Steam 客户端实跑主菜单并正常退出，四语公告已公开。[发布记录](STEAM_UPDATE_20261116.md)

## 2026-11-16 连环马反攻提示

连环马选中可见韩滔时会说明击败即可生擒。擒获后，反攻任务确认战果并指向攻破大营，正面受阻时提示步军牵制、投石车侧翼攻营。三个四语条目，无新增保存字段。25项定向检查通过，29.20秒、退出0、错误0。[反攻提示原件](../qa/campaign_cavalry_escort_20261116/README.md#擒获韩滔后的反攻提示)。

## 2026-11-16 连环马南路续玩

原再保存槽读回，十二骑全部先钩破再击溃。24人从南路出发，完成三个推进点；443.42游戏秒生擒韩滔，转入侧翼攻营时大营1435生命。7辆投石车先后抵达侧翼末段，工具记录25次点营指令。本轮自然通关未完成，独立旧槽拒绝仍待验。恢复实跑129/132项通过，1151.599秒，退出1，脚本错误0。冻结来源后验一致，自有锁已释放。[南路续玩原件](../qa/campaign_resume_current_20261116/evidence/protected_drill_candidate/south_approach/)。

## 2026-11-16 野猪林提前救援与快活林酒路

野猪林提前强救会显示仍抵抗的解差人数。制住解差后先提示鲁智深回到林冲身边，到场后显示实际解缚和照伤倒计时。16项定向及实跑检查通过，162.03实际秒；97.75游戏秒，四人出林、核心胜利、演义0/3。[野猪林原件](../qa/campaign_escort_arrival_20261116/README.md#提前强救与照伤提示)。

快活林修正未饮酒时调息结束产生酒势波动。武松查看栏显示饮酒普攻加成和移速、攻速的倍率区间，调息期间显示稳定剩余时间。26项定向及实跑检查通过，132.26实际秒；酒路68.97游戏秒，四处饮酒、实际躲招并反击三次，施恩收回酒店，演义4/4。[快活林原件](../qa/campaign_counter_window_20261116/README.md#饮酒与调息)。


## 2026-11-16 黄泥冈强夺伤亡接力

黄泥冈强夺线以实际伤亡验证接力。五名好汉倒下，其中四名有车。吴用依次接手原四车七担，阮小五、阮小七完成各自车货并与吴用在西口会合。七车十一担仅结算一次，核心胜利、演义0/4。21项通过，最后一车在283.80游戏秒交付，本批110.93实际秒、39次指令，退出0、错误0；实测4倍。[强夺路线及原件](../qa/campaign_transport_groups_20261116/README.md#强夺伤亡接力实跑)。

## 2026-11-16 连环马英雄支援反攻

同一再保存档完成教场和十二骑全部钩破后击溃。林冲、花荣按正常成本下单及出阵，共8笔英雄招募。反攻出击6次，撤回5次，每次撤回时两辆撞车仍在。补矿0次，2.5秒内被同工人伐木覆盖0次。韩滔未擒，大营未受损，未进入终局写入和旧槽拒绝。197/200项通过，1146.617秒、退出1、错误0。冻结来源后验一致，宿主锁已释放。[同档实跑原件](../qa/campaign_resume_current_20261116/evidence/protected_drill_candidate/counter_support_heroes/)。


## 2026-11-16 祝家庄样板真人记录

在既有试玩清单加入首轮目标理解与决策反馈、三种重玩选择、统一记录字段，沿用三名无攻略玩家与两次不同计划重玩的门槛。真人结果待收集。[主持人清单](PLAYTEST_CHECKLIST_20260906.md#2026-11-16-祝家庄样板验收)。

## 2026-11-16 江州解缚分工与白龙庙通关

江州第一次解缚即显示仍需救谁，并提供西巷、南巷、白龙庙定位。先登船一人时继续指向尚未救出者。两人都获救但白龙庙会合失去条件时，任务改指登船，二人登船后接续开船按钮。新增五条四语。定向18项通过，7.95秒。白龙庙路线实跑5项通过，66.93实秒、136.27游戏秒，演义4/4，六名具名好汉与宋江、戴宗均登船，两名追兵仍在场。两批退出0、错误0。此前直救路线也有自然胜利证据，人工体验与完整续玩仍待验证。[两种营救及本批原件](../qa/campaign_pursuit_20261116/README.md#解缚与撤离目标交接)。


## 2026-11-16 连环马保车反攻

同一再保存档再次完成教场和十二骑全部钩破后击溃。限制补矿预算后，本轮补矿1次，在2.5秒内被同工人伐木指令覆盖0次。5次退回集结时两辆撞车均在，步军失利使韩滔未擒、官军大营未受损，未进入终局写入和旧槽拒绝。192/195项通过，1146.714秒、退出1、错误0。运行后的冻结来源完整，宿主锁已释放。[同档实跑原件](../qa/campaign_resume_current_20261116/evidence/protected_drill_candidate/rams_held_in_reserve/)。


## 2026-11-16 高俅第二批连船进港

高俅第二批五艘原船分别向前港的五个进港点攻击移动。留出船身间距，舰队到达后仍处在相近的火攻范围。选中可见的第二批战船时，查看栏提示等多艘入火区再举火。新增一条四语。既有海战夹具15项通过，29.18秒、退出0、脚本错误0。验证五艘原船实际获得不同且可航行的目标坐标，沿途编队和自然火攻通关待实跑。[定向检查原件](../qa/campaign_flagship_escort_20261116/second_wave_front/)。


## 2026-11-16 祝家庄强攻任务提示

祝家庄在正门已破、外营仍有援军时，任务栏提示留兵守营、护送器械、集市补给或转走断援。提示在断援、救人或撤离后让位给相应任务。四语文案已同步。复用既有夹具17项通过，7.46秒，退出0、脚本错误0。只验证任务状态交接，未复跑整关或完整保存继续。[任务提示检查](../qa/campaign_siege_20261116/frontal_briefing/)。


## 2026-11-16 祝家庄纯强攻核心通关

纯强攻首次取得核心胜利：323.47游戏秒破正门，770.60游戏秒收军，北矿一直未占、外营始终未拆、无内应。拆2座塔，外营出击7次、敌军付费训练27次，前营最低采样1500生命、宋江存活、时迁归营。护送发生伤亡，演义全员回营未达成，5/6项通过，219.3秒、退出1、引擎与脚本错误0。此前断援、内应各有自然通关记录，三种打法现均有核心通关证据。真人首通与重玩、完整恢复仍待验。本次集市成交0次，不能把过关归因于交易。426.47游戏秒时三处未堵金矿余量合计2270，三处均未分配工人。终局仍有1860未采的本营金矿。资源账把交易收入与其他收入分开，其他收入包括采集和战斗赏金。[实跑原件](../qa/campaign_siege_20261116/rush_economy_observation/)。


## 2026-11-16 连环马器械预算与采集冲突

原再保存槽再次完成教场与十二骑全部钩破击溃，补充撞车的实际付费通过。四轮反攻都未伤及官军大营，韩滔未擒，未进入终局写入或旧槽拒绝。补矿124次，118次在2.5游戏秒内将同一工人重新调去伐木。矿17在补矿记录中仅从1120降至1110。采集需要同一处决策，器械需在护军到位后推进。186/189项通过，1146.393秒、退出1、脚本错误0。原候选身份不变，宿主锁已释放。[复跑原件](../qa/campaign_resume_current_20261116/evidence/protected_drill_candidate/counter_budget_stall/)。


## 2026-11-16 祝家庄前营留守与护械强攻

快攻驾驶分出最多4名留守，攻城器械与步弓护卫分别下令。本局322.67游戏秒攻破正门，当时外营完好、北矿未占。共1600.80游戏秒结束，未取得核心胜利，前营存活、宋江存活，前营最低存活采样1500.00生命。外营累计出击16次，敌军训练69次；4/6项通过、进程437.64秒、退出1、错误0。留守部队守住了前营，但主攻后期只剩2至5人，库存金2至23，未能维持攻城。优先排查本营三处金矿的占用、剩余和实际返仓，再评估纯强攻成本。[分兵实跑原件](../qa/campaign_siege_20261116/rush_split_force/)。


## 2026-11-16 祝家庄跳过外围的快速强攻

祝家庄新增快速强攻自动路线，检查破门时和结束时均未夺北矿、未拆外营，并核对七人实际归营。首跑481.60游戏秒核心通关、七人归营，但破门前外营已被拆。第二次改为沿中路普通行军，见到正门后点名攻击。219.20游戏秒破门，破门时外营仍在，未断援、未夺矿。1271.47游戏秒结束，自然战败，未完成核心胜利，外营始终完好，未取得七人全员归营。4/6项通过，进程355.47秒、退出1、脚本/引擎错误0。外营存续期间共出击12次，敌军付费训练54次。后续应留兵守前营并集中投石车与护卫推进。夺矿断援与内应两路已各有自然通关记录。 本批只改自动路线与记录。完整战役恢复和真人体验仍待验证。[复跑原件及范围](../qa/campaign_siege_20261116/README.md#跳过外围的快速强攻)。


## 2026-11-16 连环马保留器械预算并从侧翼收尾

已从原再保存槽发起攻营复跑。教场、钩破和首轮擒将策略沿用。仅在十二骑已击溃、韩滔已擒且大营剩四成以下时切到侧翼收尾。工人继续采集，暂停步弓补员以支付投石车；步军在西侧牵制，投石车各自经南侧绕到东面，再攻击可见的大营。保留原1倍速度、既有时限和四项演义断言。同一原再保存槽复跑再次完成教场、十二骑钩破及击溃，中军1500生命、宋江280生命。韩滔未被擒，大营1500生命，侧翼投石车阶段未触发。反攻后段中军附近金矿余量2890长期不动，日志最终采样金9、木1367、撞车0。应先恢复安全金矿的实际采集并预留攻城预算，再判断侧翼表现。1146.876秒、退出1、脚本错误0，139项中136项通过。终局和旧槽拒绝未执行，锁已释放。[本轮原始回执](../qa/campaign_resume_current_20261116/evidence/protected_drill_candidate/east_flank_not_reached/)。[侧翼攻营复跑](../qa/campaign_resume_current_20261116/README.md#侧翼攻营复跑)。


## 2026-11-16 连环马同一原档续跑终局

原自然路线在诱骑处退出且未改变已提交存档。只针对该已记录故障开放尾段重跑，逐项验证首存、再保存、失败报告、原日志、旧策略 Git 字节、新策略固定哈希及候选身份。重跑在同一原私有槽上继续，沿用终局、四项演义及旧槽拒绝的原断言，避免重复执行前两段。整关复跑使用同一物理再保存槽，完成教场合击、十二骑全部先钩破再击溃，以及生擒韩滔。中军1500生命、宋江280生命。三次攻营后官军大营剩217.88生命，最后一辆撞车损失后步弓兵继续消耗新采金钱，未再排出攻城器械。自然路线在既定时限内退出，1191.302秒、退出1、脚本错误0，169项中166项通过。来源后验通过、自有锁已释放。未进入终局写入或旧槽拒绝。后续应保持已通过的教场与钩破策略，韩滔被擒后保留器械预算，借用已实跑的南绕东侧攻城路径，避免重复正面消耗。[本次原始回执](../qa/campaign_resume_current_20261116/evidence/protected_drill_candidate/original_resave_assault/)。[已核对的续玩来源与执行记录](../qa/campaign_resume_current_20261116/README.md#同一原档续跑自然终局)。


## 2026-11-16 连环马续玩诱骑走位

原策略在复制的再保存档中复现，枪兵13由距演练骑547.75像素移动至200.55像素，仍在正常路径中。关卡未认定任一诱敌手。新策略用同一保存来源，让枪兵先到教场外待命，与徐宁摆骑并行。实际复验64项通过，153.365秒、退出0、脚本错误0。原枪兵13诱入、撤步，演练骑在点名前满120生命，徐宁4与原付费钩镰兵56实际合击并完成教学。修改仅限验证策略、诊断工具和证据，原关卡判定及整关胜利断言均保留。完整自然终局和旧槽拒绝仍待验。[诱骑诊断与短程复验](../qa/campaign_resume_current_20261116/README.md#诱骑走位短程复验)。


## 2026-11-16 教场修正后的续玩重验

教场修正后的候选身份627d59a1。7,173个输入中仅连环马关卡脚本变化，冷导入75.567秒、退出0、错误0。首个真实保存进程53项通过，第二进程启动前引擎占用。续接工具从已验证的一个或两个保存阶段继续，保留同一档案、身份、进程与演义断言，并等待未启动的下一阶段。续接的恢复训练／再保存通过76项，217.008秒、退出0。自然路线进程正常读回再保存档并摆骑，但指定枪兵未触发诱敌手条件，61项中60项通过，211.995秒、退出1、脚本错误0。原报告没有记录单位到达位置或实际诱敌手，原因仍待查明。终局及旧槽拒绝未验，来源后验通过、引擎锁已释放。[来源和首段回执](../qa/campaign_resume_current_20261116/evidence/protected_drill_candidate/)。


## 2026-11-16 连环马演练骑避免被自动索敌

复制私有再保存档，按原操作复现。首次诊断因复制路径未同时更新检查记录而被拒绝，修正诊断路径后恢复通过。同一局的演练骑在右键前仅42/120生命，点选正确，两人都获得攻击目标，但演练骑在搭档仍离72.28像素时已被制服。新摆的演练骑沿用战役自动索敌排除标记，允许手动攻击、提前失误和重新摆骑；原演义判定保持。[教场诊断与定向验证](../qa/campaign_resume_current_20261116/README.md)。


## 2026-11-16 当前玩法与战役续玩候选整合

将cf206b6f玩法与原26模块续玩载荷合成新私有候选；Battle三方合并无冲突，只加入四处保存/终局差异，其余14个已有模块基底一致、11个新模块未冲突。首次冷导入引擎成功但新增13份源码元数据，按来源后验失败保留；将10份PNG导入配置及3份UID明确固定后，新候选7,173输入、2,419,035,363字节，首次冷导入68.025秒/退出0/错误0，前后来源一致并生成新身份b32972f3。旧冻结候选和生产源码不变，不继承旧结果、不开放公开战役续玩。当前来源前两进程实际保存53项、独立恢复/再保存76项通过；第三进程在其他项目占用解除后接续，恢复成功但教学协同攻击未完成（229.074秒、退出1、脚本错误0），失败原件保留，终局/旧槽拒绝未通过。来源后验保持且自有锁已释放；不通过减掉教学或演义目标放行。详见[本批来源与记录](../qa/campaign_resume_current_20261116/README.md)。


## 2026-11-16 高俅座船护航与防守反攻

高俅第三批原六船中的两艘改为护航座船：集结靠拢、出发随行、座船停航后守卫附近；原船沉没才转向已知前港。保留近处可见交战和嘲讽，普通水上指令实际行军，不新增兵力、伤害、回血或保存字段。14项定向检查及英文960查看图通过；防守到第三批出发再反攻的实际路线7项通过，179.20秒、退出0/错误0。594游戏秒自然收兵，忠义堂1500生命，演义1/4；原第三批六船保留到出发，护船ID59/60各在战斗中死亡一次，存在护船时座船实际推进713.65像素。本局未备火，接应船损失仍可完成核心通关。之后仅调整出发通知措辞，避免提前击沉护船后仍固定声称两艘随行；未重跑整关。完整恢复、普通速度平衡/真人体验与M5整体仍待完成。[来源与限定证据](../qa/campaign_flagship_escort_20261116/README.md)。


## 2026-11-16 高俅火攻反馈与完整演义路线

高俅火攻查看提示加入祭风/木材准备、火船附近可见连船数、接应到位与安全撤离人数、原船返港/失去条件的补救说明；复用原200/220/120距离判定，不泄露迷雾，不改伤害、花费或胜负，不新增保存字段。最终14项定向检查与英文/日文960窄窗图通过。翻译调用修正前的同玩法来源实跑9项通过：554游戏秒完成火攻、双船撤离、原刘唐返港、张顺接俘与押堂，演义4/4，忠义堂1500生命；173.17秒、退出0/错误0。随后仅补四条Localize.text调用并复查显示，未重复整关。完整恢复、火攻失败的自然补救、三批差异和真人体验仍待验，M5未完成。[来源、初次翻译问题与实际路线](../qa/campaign_fire_readiness_20261116/README.md)。


## 2026-11-16 大名府伤员选择与双路线

大名府获救后新增“选中 · 待撤伤员”，仅选原卢俊义/石秀中仍待撤的可选人物，镜头指向距出口更远者；不自动下令、回血或替换人物。四条四语与固定按钮白名单同步，无新增Level保存字段。最终15项选择/英文960窄窗定向检查通过；实际举火177.50游戏秒核心胜利、演义3/3，实际强攻253.75秒核心胜利、演义0/3，两路原伤员均撤出且前营1500生命，进程退出0/脚本错误0。两路使用普通经营/指令，不注资源、不冻结敌军；完整恢复、真人体验与M4整体仍待完成。[来源与限定证据](../qa/campaign_wounded_selection_20261116/README.md)。


## 2026-11-16 连环马断援与侧翼

连环马新增断援实跑证据：先拆两营，再守两路，投石车经南侧绕到大营东侧、步军从西牵制，433.75游戏秒自然胜利；9项检查通过，141.87秒、退出0/错误0。两营首次毁后观察在54.80/102.87秒，未发骑队各延迟45秒，现存十二骑与南路两名护军保留；两营毁后无新护军，官军本局仅训练2名。玩家付费下单41单位（含两辆投石车），中军1500生命，十一骑钩破、演义1/4。游戏代码和数值未改；首两次正面攻营未完成的原件保留。完整恢复、人工体验与M3整体仍待完成。[来源与验证边界](../qa/campaign_cavalry_raid_20261116/README.md)。


## 2026-11-16 连环马护军配合

连环马的付费护军先候骑集结，再跟随本路甲马；该路骑兵尽失后实际退守大营，回营仍能防守。断援保留已出场部队，不改十二骑身份、成本、速度或破阵判定。阶段由既有状态派生，三条四语同步，不新增关卡保存字段。最终生产来源的20项定向检查及英文960窄窗图通过；独立实际防守攻营路线5项通过，120.51秒、退出0/错误0。后者342.50游戏秒，付费下单37个单位（含花荣和两辆撞车）、建造6次、59次队伍指令、13次技能操作；十二骑击溃、十一骑协同钩破，官军大营被毁，中军1500生命，演义2/4。普通速度体验、提前双路断援、完整恢复和人工趣味仍待验，M3及全路线图未完成。[实现与限定证据](../qa/campaign_cavalry_escort_20261116/README.md)。


## 2026-11-16 黄泥冈运输分工

黄泥冈新增推空车/已装货同伴分组，查看面板显示车号与担数；下一步定位按人物状态选择最近可办理标记，跳过失效任务。按钮只选择与定位，取车、装车、交付及收拢仍由玩家分别下令；七车十一担和结算保持，八条四语同步，无新增保存字段。最终40项定向/单路检查通过，156.90秒、退出0/错误0；简中1280与英文960两图已目检。一次酒计实际路线93.50游戏秒、29次指令，七车十一担交付、八人全员出冈、核心胜利与演义4/4。使用自动驾驶；入口请求4倍后场景初始化会重设速度，本批未记录实际倍率，不声称4倍或正常速度性能，也不代替真人体验。强夺/伤亡接力实际路线、完整恢复和人工体验仍待验，M6及八章路线图未完成。[实现与限定证据](../qa/campaign_transport_groups_20261116/README.md)。


## 2026-11-16 快活林反击窗口

快活林招式落空后，蒋门神周围显示随原计时收缩的反击环及上方倒计时；查看面板补换步、距离与鸳鸯脚冷却。原连招判定抽出共用，伤害/窗口/结算不变；八条四语同步，不新增保存节点或字段。最终22项定向检查通过，32.82秒、退出0/错误0，三图已目检。标签调整前一次direct自然胜利，演义2/4；最终仅复跑定向夹具，未重复实战。完整恢复、酒路/站桩后继来源、人工体验及M6整体仍待完成。[来源与验证边界](../qa/campaign_counter_window_20261116/README.md)。


## 2026-11-16 野猪林撤离反馈

野猪林顶栏新增歇脚/出林实际到达人数，任务列出未到齐幸存者，并提供只移镜头的掉队定位。计数与原到达门槛共用，保留同行、停止、生命及演义条件；8条四语和固定按钮白名单同步，不新增保存字段。38项定向/单路检查通过，进程99.96秒、退出0/错误0；其中北路实际49.35游戏秒、四人生还，核心胜利及演义3/3。完整恢复、提前强救、其他短篇和人工体验待验，M6未完成。[本批来源与限定证据](../qa/campaign_escort_arrival_20261116/README.md)。


## 2026-11-16 战役消息与指令栏避让

任务与消息依据实际底栏及展开任务边界避让，预览最多三行并保留完整记录；建筑/工人指令和长生产队列加入桌面紧凑滚动布局。定向实际渲染91项通过，50.05秒、退出0/脚本错误0；十张图覆盖四语、960窄窗、展开记录、满八项队列及末项取消退款、1920宽屏恢复和非战役模式。本批不授完整恢复、全语言、性能/设备或真人整关资格，M7和八章路线图未完成。[来源与原件](../qa/campaign_overlays_20261116/README.md)。


## 2026-11-16 高俅原船返港补救

刘唐备火后可由原载船返港下船，复用原人物和伤势/成长/装备；未完成火攻撤离时放弃该演义、耗材不退，已完成成果保留。死亡接应船等造成的火攻死任务停用，基础收兵继续。新放弃字段显式保存，高俅profile升v2。

定向20项通过（121.88秒）；既有assault路线4项通过（118.89秒），318.0游戏秒自然收兵，付费普通战船10艘，忠义堂剩余1500.0生命。新增返港由冻结战斗夹具中的真实指令覆盖；完整自然火攻、恢复和人工体验未授。[本批来源与限定验证](../qa/campaign_naval_recovery_20261116/README.md)。


## 2026-11-16 大名府内外接应提示

推进M4：门外集结定位与实际接应人数、牢内就位、指挥者/乔装条件、火号过期重整、内应失去转强攻、城门未开先救人及撤出0/2—2/2均从现有状态派生。人数与原夺门动作共用规则，保留提前举火、窗口结束后的夺门与直接强攻选择；不改资源、战斗或保存字段。27条四语进入catalog。

28项定向检查及六张实际渲染截图通过；首次隐藏任务正文未布局造成测量失败，原件保留，修正夹具后通过。范围为冻结场景/实际动作与显示，不是整关或完整恢复。窄窗消息/任务拥挤和旧部署提示翻译列M7。[本批来源和验证](../qa/campaign_coordination_20261116/README.md)。


## 2026-11-16 江州两路追兵搜索

推进M4：北面原有六人分搜西/南两巷，巡防营原有付费补军加入对应队伍；实际看见获救者才追赶，失去目标先到最后目击点，再继续搜索。两秒决策、目的地变化阈值、固定死亡槽及终点一次守备避免不断改令。保留有限资源、20秒预警、原部队/胜负/演义合同；更新顶栏登船进度与7条四语。新增状态显式保存，江州profile升v2。

12项定向夹具通过，另一次真实direct回放四项通过：147.73游戏秒，付费补兵15次，两路搜索进度[2,5]，宋江戴宗分别解救并登船、自然胜利。接应好汉有阵亡，演义1/4，不作全员或白龙庙验收。实战后仅补非法保存游标拒绝规则，由最终夹具覆盖；完整恢复、四语布局与真人仍待验。[本批来源、原件与复跑](../qa/campaign_pursuit_20261116/README.md)。

## 2026-11-16 祝家庄内应路线与连环马条件反馈

在干净cd197b30先跑既有内应路线一次：5项通过，419.13游戏秒自然胜利，正门完整时从偏门入庄、最终七人归营、演义3/3。真实经济与战斗，4倍自动路线，不作真人趣味或后继来源证明。[内应原件](../qa/campaign_inside_20261116/README.md)。

随后推进M3：抽出原破阵条件供模拟与单位查看共用，显示实际护阵、有效搭档和缺少的条件；钩镰/徐宁可看当前可见甲马目标。雾内不披露状态，不自动下令，不改原破阵阈值/伤害/兵力，不新增存档字段。9条四语同步catalog。单个渲染器20项定向检查通过，四语1280及英文960五张图已目检；范围为冻结条件与HUD夹具，非整关/完整恢复。窄窗长信息弹条遮挡与顶栏拥挤仍列待办。[本批记录](../qa/campaign_hooks_20261116/README.md)。

## 2026-11-16 祝家庄入口增援与营救交接

在d3b426dd后继续M2：首次打开入口调动庄内原有三名守军，第二入口不重新拉走该队，玩家可从另一侧突破；增援只有被看见才提示。救人先于破营、破营先于救人、护送、时迁到营收军分别更新目标，不重置任务办理。强攻偏门也进入攻庄阶段。显式保存新增调动状态，祝家庄profile为v3；9条四语文案同步catalog。

同一小型Godot场景16项定向夹具通过，10.68秒，退出0、脚本错误0；不是实际行军、整关或完整续玩资格。范围和待验见[本批记录](../qa/campaign_siege_20261116/README.md)。完整样板尚未完成，开发来源继续隔离其他任务，未发布Steam。

追加既有direct真实路线一次：5项通过，6次建造/38个训练排队，夺矿断援、正面破门、攻营及七人回营后自然胜利。364.47游戏秒、进程143.74秒，退出0/错误0；采用4倍自动路线，非真人时长、正常速度性能或完整恢复证明。内应绕袭与跳过外围路线待验，本批未跑全矩阵。

## 2026-11-16 八章路线图与祝家庄侦察、小队行动

按“按计划开发，少测试”推进，新增[完整路线图](CAMPAIGN_ROADMAP_20261116.md)。独立工作树基于stable c8a48b2c，未混入主工作区未提交恢复批次或其他工作树关卡文案。祝家庄沿用实际付费训练，出击队需集结，受损退守，返回者参与后续集结；断营停止新出击，保留现场部队。玩家看到外营/敌队才获动态情报，敌方观察到北矿玩家单位才增加该目标；开局全知倒计时取消。内应提示允许正攻并说明守军仍在。

新状态显式保存，祝家庄profile升为v2；12条英/日/繁中翻译同步运行catalog。Godot正常场景入口11项定向夹具通过，保存仅为Level组件往返，非完整继续资格；真实行军、整关难度与真人趣味待验。保留冷导入中止、世界入口超时和脚本入口自动加载失败记录，未跑全量矩阵。详情见[本批验证](../qa/campaign_squad_20261116/README.md)。源码同步与Steam发布分开，本批不发布。

## 2026-11-13 战役方向与连环马任务提示

围绕英雄叙事、军队经营和地图选择复核八章，先调整连环马四种阶段的任务提示及五处地图定位，补江州停刑后的解缚指引，新增英、日、繁中翻译。隔离 Godot 专项 16 项通过，实际整关与续玩仍按独立收据验收。[八章审查](CAMPAIGN_PACING.md)。

## 2026-11-02 旧生成副本退役与自动淘汰

按用户“水浒也只留最新有效版，生成新版后自动清旧副本”的要求，新增独立的安全退役与后台观察程序。按成功导入/打包记录和逐文件摘要确认最新有效载荷后，淘汰旧完整工程、运行包及隔离环境；冻结runner、生产输入、Git、真实存档、原始证据及当前暂停候选的依赖保留。14项定向文件系统测试通过；不恢复暂停开发、不启动Godot、不重跑52/61、不发布Steam。范围、验证与本机收据见[专项](../qa/generated_artifact_retention_20261102/README.md)，命令见[保留规则](GENERATED_ARTIFACT_RETENTION.md)。

## 2026-10-30 提示布局减少重复计算

从3c5f7bd4接续，只改共享标签脚本：卡片扩边移出障碍循环；候选点按首次出现去重，保留原同距离顺序；同次compute_layout复用人物故事矩形的局部字典，不跨帧存缓存或Unit引用。卡片位置规则、名字/状态/血条、人物、命令与存档字段保持，原图及Unit脚本不改。

同一实际关卡加载上一Git提交原标签模块，五状态各2次预热、9组旧/新交替；45组布局字段完整一致，173项/6图及原基线/驱动/视口、生产/私有来源、自身子进程/锁后验闭合。两份图集和两张原图样张已目检，密集旧/新整张PNG同SHA。21候选窄窗配对中位17.840→14.090ms（降21.0%），暂停日文降23.2%；交付车1977→2071微秒小增，原样记录。历史20.756ms是另任务/HUD夹具的单次样本，不作本次比较基线；组件计时不授完整帧/正常10分钟P95/P99性能。原入场、取/装/交付、摄影站位/状态及冻结边界见[本批限定对比](../qa/caption_layout_cost_20261030/README.md)。

本批一次通过，无重冻/重跑人物或故事/运输矩阵，不运行全量，不合并main或更新Steam；代码/文档按白名单同步stable。网页绘图仍保留上次人工验证请求，未绕过。

## 2026-10-30 短黄泥冈剧情状态标签避让

从be05d625接续，网页验证仍待人工完成，先修当前短章昏迷/制服/被擒文字退回世界缩放而重叠的问题。英雄/白胜及普通押队可见人物的姓名和原本地化状态进入现有共享避让层，状态行替代活动血条，普通已解决人物让位于主要人物且查看仍优先；按实际原姿态帧或原旋转/压缩回退预留保守身体矩形，查帧后还原方向绘制缓存。撤离/登船不留卡；原故事解决、角色、命令、输入和存档不改，没有新图或新增剧情。

735项/11图显示专项通过并目检，原源码/私有工程、实际驱动/视口SHA及自有子进程/锁后验闭合。首次夹具漏补普通押队入场，入口失败且无图，原件保留；用原有限队伍入场helper补齐十五人后仅重跑本状态专项，生产未重冻。初始12卡覆盖4条原姿态回退/2条原生帧，四语、普通老都管实际查看、血条开关、暂停移镜及终态清理均在范围；Gong/Yang/Bai的状态组合是显示夹具，不是新增原著剧情。21候选窄窗显示16卡，选看者优先；单组件诊断20.756ms暴露布局开销热点，接续优化，不给正常性能或完整UI/整关资格。[本批记录、原失败与图集](../qa/story_captions_20261030/README.md)。

绘图页原连接失效后重绑同一9号页，仍为Cloudflare等待状态，未新增验证请求或绕过。未跑全量、未合并main/更新Steam，按白名单同步stable。

## 2026-10-30 枣车四向同车换货准备

从9d34557f接续。核对原七辆枣车节点与弃枣装载回调：当前固定视角枣车和已采用分层载货车使用不同画稿，后续以同一载货车架只换枣筐来补四向，复用独立轮圈/轮辐；推把端点和轴点必须在原图检查后才决定采用。三份实际参考与提示词SHA、原著/游戏设计边界、接图和单局必要专项要求已存[网页请求](../qa/jujube_cart_fourview_20261030/README.md)。本批仅准备，无新生成图、生产改动或Godot测试，不称空车/装载完成。

用户先前回复已进入ChatGPT；重新打开的新页仍实际显示Cloudflare真人验证，原绘图会话绑定不可用，已保留并显示新页等待当次人工完成。未绕过验证或使用其他绘图服务/本地补画。文档按白名单同步stable，不改main或Steam。

## 2026-10-30 短黄泥冈人物/车辆共享提示层

从58fafe1e接续，只改提示层及Unit原标签资格两个脚本。七星、原非英雄白胜和杨志使用固定逻辑画布姓名/血条，选中/查看、受伤者优先；共享已交付车卡空间，避开人物/普通兵原显示区、载货车和HUD。保持原敌我色、血条开关、选择面板、角色与任务；无空位收起普通卡，剧情状态沿用原世界路线，其他章节不改，不加存档字段或输入目标。启动提示层失效Unit缓存绘制，防准备阶段旧标签残留。

首轮773项中771正向/20图，整体两项因要求窄英文饱和消息下九卡全显而失败，原件保留。仅补容量/原白胜选择/消息隐藏恢复，最终103项/3图通过，未重复原20图；首次补验另因展开信息面板后误设至少8卡而失败，原白胜优先已正确，修正数量假设后闭合。23图已目检，原生产/私有来源、驱动/图SHA及自身子进程/锁后验通过。特殊剧情大标签、其他章节与正常战斗/性能/DPI仍开放，不将局部几何或冻结FPS冒称整关验收。[本批限定结论、原失败与图集](../qa/person_captions_20261030/README.md)。

用户已回复进入ChatGPT；本批无新图，后续新画稿继续网页要求。按白名单同步stable，不跑全量、不合并main或更新Steam。

## 2026-10-30 枣车合法跟随与同车轮角承接

从082c5236接续，只改2个运输脚本。枣车前方锚点复用原地图位移限界，非直达才走原land路径，保持120px/s并做逐段通行检查；无路等待，非法旧起点仅向人物可达侧纠偏。原节点/货物身份、人物命令、速度和任务范围不改。装载或接手时先绑定原cargo，再继承该同一原车的有限轮角，避免套用接手者上一辆车的缓存；错误车/变体/交付状态拒绝，原显式恢复仍重建视觉缓存0，不加存档字段。

95项/12图及来源/私有工程、自有进程和锁后验通过并目检。原岩坡与临时阻挡/无路圈分开标注，临时引用计数恢复；原阮小七推枣车、真实移动/装载/原交付后，晁盖第1车通过真实伤害死亡依次交阮小七、公孙胜、吴用，最后共实际交付3担，部分账本仍为部分。首驱动误用“下一步”选到公孙胜自己的枣车，原失败保留；改确切第1车标记后重跑同一小场景，生产未重冻。旧轮角对照、冻结伤害/尸体及原图alpha取点的边界见[本批记录](../qa/cart_follow_relay_20261030/README.md)。

枣车固定视角、空车握把/装载过渡和不同体型接手配准仍未完成；本轮网页接口及原页重绑均不可用，未绕过或改用内置绘图。源码/文档按白名单同步stable，不跑全量、不合并main或更新Steam。

## 2026-10-30 公孙胜分层身体相位配准

从b071417a接续，修正新actor-only图继续沿用旧整车逐相位轮深度/比例造成的身体与握持点漂移。四向20身体姿态按可见握持点与各方向接触A的固定比例配准，更新8份idle/walk与manifest共9个生产资源；PNG/源图字节、固定车/轮、步态帧序、玩法/存档代码和数值不改，不钉脚或变形原图。

必要专项179项/29图通过并目检，单局实际取车/装载、四向原帧选择/握持点/比例/车锚、原Unit行走经过四相位与轮转、代表性打断和原交付恢复在范围内；来源/私有工程及自有进程/锁后验闭合。NW旧参数对照为明确同局视觉夹具，拍完逐字段恢复当前帧；资源几何统计不伪称实测像素。完整握把/自然步态仍继续。[本批来源、原参数与边界](../qa/gongsun_grip_registration_20261030/README.md)。侧边栏新绘图页仍等Cloudflare人工验证，本批先完成可独立验证的参数修正；未本地补画。按白名单同步stable，不重跑全量、不合并main或更新Steam。

## 2026-10-30 已交付车辆标签按需显示

从e9148e42接续。短黄泥冈已交付且满血的原车默认收起名字/血条；选中、查看或受损时显示固定屏幕尺寸详情卡，避开人物/地面车和实际HUD/任务面板，保留底部原信息与命中区域。按原cargo顺序布局，无空位不画重叠卡；临时HUD叠层使用Battle弱引用，暂停时只跟随镜头/选择，不推进游戏。未交付货物与英雄原标签保留，未新增美术或存档字段。

同一局走七车原取车/装载/交付，显示专项385项/14图通过并目检，四语1280×720/1600×900多选、选择/查看/伤害/血条像素及暂停移镜/缩放、布局/生命周期均在范围内；来源/私有工程和自有子进程/锁后验闭合。首次外部驱动因WeakRef类型推断被严格编译拒绝，原失败保留后补声明重跑本专项。未跑全量或整关；压力选择、冻结顶栏/FPS和恢复helper的实际边界见[本批记录](../qa/cart_captions_20261030/README.md)。人物之间标签避让、自然握把/步态、空车/装载、不同体型接力及完整续玩继续。按白名单同步stable，不合并main或更新Steam。

## 2026-10-30 交付/倒地掉车承接原车轮底

从eb0005be接续。短黄泥冈载货车交付或倒地掉落时，用原轮底注册和真实地形反投影放置同一车辆，保留松手前方向、尺寸与轮角；地面绘制复用同一三层车图，人物位置/命令及原七车十一担记账不改。阴影、地面车深度和显示尺寸同步，只使用既有位置/方向/visual_scale字段，轮角恢复仍重建0。原图未改、未新增存档字段或开放完整续玩。

单局七人四向、两个实际地形高度、现场轮面前后对照及原取车/装载/交付、真实伤害死亡与吴用接力、重复交付和十一担撤离阶段，492项/22图通过并目检。另20项不可达轮底边界通过；两进程来源/私有工程及自身子进程/锁后验闭合，未重跑全量或旧步态矩阵。首次准备拒绝开发中来源变化，失败原件保留后重新冻结。[来源、收据及边界](../qa/cart_handoff_20261030/README.md)。密集名字/血条、握把/自然步态及初次空车/装载、不同体型接力继续。按白名单同步stable，本轮不合并main/更新Steam。


## 2026-10-30 公孙胜/阮小二/阮小五分层与轮转

从eafc2d5f接续，侧边栏ChatGPT网页保存21份原生RGBA、选16份本人待机/步态图，新增36份SpriteFrames。公孙胜过渡B东南修正版和另三向原版选择保留；三人沿用本人车体配准并接入独立轮转，七位载货者均有严格本人分层路线。任务、战斗数值、存档字段未改。

首准备在最终图稿选择/换行整理中拒绝来源变化，原件保留后重新冻结。首关卡进程360秒超时，463项正向日志/公孙胜37图保留，整体不计通过；不重复该画面矩阵，仅补两位阮氏675项/74图通过。111张实际画面已查看，同一冻结来源/私有工程及自有进程/锁后验闭合。每角色checkpoint保留，后续优先同局检查多人物以减少重复来源核对；没有重跑52/61或全战役。

自然步态、握把遮挡、后视身体起伏和交付重叠继续；普通整关与完整开发计划未完成。本批只按白名单同步stable，不合并main或更新Steam。[来源、失败原件、补验及边界](../qa/remaining_carriers_layered_20261030/README.md)。


## 2026-10-30 刘唐分层推车与独立轮转

从de41955f接续，通过侧边栏ChatGPT网页编辑并保存8份原始RGBA，选5份本人待机/四相位，新增12个SpriteFrames与原字节运行副本。CampaignArt集中登记四个分层家族，Unit严格校验本人图集，刘唐载货使用固定车身与位移驱动轮辐；原三人的实际资源路径不变。任务、战斗数值和存档字段未修改。

原关卡专项332项中328通过、37张实际姿态/轮转/打断/交付画面已查看；4项负例误用刘唐本人变体，原整体失败保留。只修外部测试身份后另跑25项原演员身份隔离/实际导入尺寸，全部通过，未重复已过画面矩阵；同一冻结源码前后、进程与锁后验闭合。来源与完整边界见[本批QA](../qa/liu_tang_layered_20261030/README.md)。握把遮挡/自然步态和交付重叠、其余三人分层继续；未重跑全量、未更新Steam/main，按白名单同步stable。

## 2026-10-30 晁盖/吴用车轮与四语运输引导

从stable b5bd18d4接续玩家可见开发：共享既有车轮原图，按晁盖、吴用各自已采用的车体配准接入独立轮角，保留人物步频、存档结构与阮小七路由。运输新增“下一步 · 当前所选”定位按钮，只显示当前取车/装货/交付现场，不发移动或任务请求；空手运输选择排除白胜，收队选择仍包含白胜。四语提示同步。

隔离来源冻结/导入通过，三人限定专项338项/28图通过；四向停车、受击、实际Unit移动、恢复视觉缓存、原任务回调及导航不改业务状态已验。首批因夹具漏白胜入场和任务UI tick失败，原件保留；另162项实际视口点击、滚动及四语引导通过（未重复轮转矩阵），结果见[本批QA](../qa/transport_visuals_20261030/README.md)。只做本次必要检查，不恢复52/61或全战役，不导出/更新Steam。其余四人分层资源、完整续玩与原计划继续，按白名单同步stable，不合并main。

## 2026-10-28 Steam正式发布与交付闭合

冻结47168f00的六文件发行包已通过SteamCMD修正预览并上传，default实际回读Build26260970／Manifest7760891311054131368。首次映射误把文件名当目录的Build26260938未激活，失败预览与修正原件保留；未重导出或改变候选包。四语公告680765564125184330公开并关联正确Build，每语标题／正文9段及图片回读通过。全新下载六文件SHA一致，隔离下载版GL主菜单退出0；Steam库自动更新至新Build，实际PID66752主菜单目检、正常退出0。原有进度未变，仅云档updated_at和五份新着色器缓存变化；184个原文件私有备份保留。

本轮未跑全量52／61，未授人工整关或真人完整通关，完整战役续玩候选未采用、公开入口未开。main未合并，当前1598c7c0；本轮发布收据与交接按白名单同步stable，前批准备已回读b46680d5。[发布文档](STEAM_UPDATE_20261028.md)、[完整收据](../qa/steam_release_20261028/delivery_complete.json)。

## 2026-10-28 发行包必要验收与Steam上传准备

用户明确授权验收后更新Steam且不再跑全量。冻结47168f00：原生219、包内1169、来源／内容身份各10及EXE十一场景通过；实际键鼠完成菜单、关卡进入、选择／右键应答、白胜入场卸酒、任务滚动、F11、悬浮提示下Esc及正常退出。1646.675秒隔离进程退出0、无目标错误，源码／玩家／EXE保护和锁闭合；因自动操作等待导致的一次关内失败保留，未授人工整关运输或真人完整通关。完整战役续玩候选未采用，52／61未重跑。

六文件冻结ZIP及证据已逐字校验归档，四语公告已保存未公开。网页上传停0字节，第一次上传页控制连接中断；构建列表仍为26048429。官方SteamCMD签名有效，ASCII六文件映射准备完成，等待用户本机登录后Preview、上传与default／公告／下载／客户端回验。[本批QA](../qa/steam_release_20261028/README.md)。本轮不合并main，按白名单同步stable。

## 2026-10-27 本轮收尾与冗余清理

按用户要求停止全量测试后收尾：27个进程39383项通过、1个取消、24个未执行，原件和资格边界保持。旧12个战役快照删除52176个与保留b22缓存完全相同的导入文件，14949340024字节（约13.92GiB）；168个独有/差异缓存保留。47391个已跟踪保护文件SHA及97543个非目标文件元数据前后不变。12个实际恢复样本SHA通过，主缓存、最新b22、源码/原图、QA/私有档案和Git对象保留；没有启动游戏或全量测试。

PROJECT_STATUS、DEVELOPMENT_PLAN、SOURCE_SETUP和目录索引归并重复/过期运行日志，完整旧文档由5837d1bd Git原字节及行尾说明保留，完整验收条件不缩减。本轮只做文件保护/恢复核对、文档链接和提交检查，按白名单同步stable。[清理与恢复](../qa/storage_cleanup_20261027/README.md)。

## 本轮全量测试已按用户要求停止

2026-10-27用户明确“不用完整测试”，183950批已停止：Lu world264行／2152项、component362行／24017项、24个capture／11062项，以及Shi world264行／2152项，27个进程合计39383项全部通过。第28个Shi component（PID31660）按用户要求以exit99取消、无报告；其余24个capture未启动。来源／私有树／子进程／通道／锁后验闭合，complete、52和61均为false。后续针对实际修改执行必要测试，不自动重跑全量52／61；原版键鼠验收继续按原选择暂不恢复。

[停止记录及完整已过结果](../qa/campaign_progress_recovery_20261026/daming_continue_candidate/evidence/negative_user_stop_20261027_183950/README.md)；[前批等待预算重规划](../qa/campaign_progress_recovery_20261026/daming_continue_candidate/evidence/negative_budget_cancel_20261027_175238/README.md)。61核验器修正工程外引擎EXE路径校验，仍必须匹配已准入Flow的engine_sha256；实际8个EXE pins只取元数据，4类错误路径/哈希拒绝，默认33命名来源通过。没有执行完整61正向核验。本批已验证QA修正和证据按白名单同步stable。

## 2026-10-27 负例同步矩阵窗口事件循环修复

172552完整预算批首Lu world完成255／264行后被关闭：PID9808、838.227秒、exit0xCFFFFFFF、stopped_for为空，无最终GD报告。Windows事件1002精确匹配PID9808，同ReportId的1001为AppHangB1；同步矩阵长期未让出窗口主循环。后继仅在每个完整正例路由／负例行断言及dispose之后等待一次窗口帧，前后检查游戏仍paused、1x／60Hz不变，完整world／component分别须266／364次；原负例函数逐字保持。8GD新加载PID41148／29.719秒／退出0、错误0／72pins通过，175238_2c6e89e9新完整52批正在来源准入，单进程宿主等待仍3600秒。

[Windows无响应原件](../qa/campaign_progress_recovery_20261026/daming_continue_candidate/evidence/negative_apphang_20261027_172552/README.md)：9文件／2,883,887字节、1810pins，Windows事件只保留必要元数据及本地原XML SHA；系统SID等原事件内容不入Git。[暂停态让帧版加载原件](../qa/campaign_progress_recovery_20261026/projectile_filter_candidate/evidence/daming_event_pump_load_20261027_175125/README.md)：39文件／771,507字节、72pins。来源／私有树／子进程／通道／锁后验均闭合；新三个GD可逆还原前批原字节，30命名来源／原断言逐字审计和61核验器33命名来源通过。当前仅授新字节纯加载，暂停态让帧实际完整运行及52／61待验。

上一批stable已回读391d48d7。本批QA修复、失败原件和交接白名单同步；无生产采用、main／Steam、桌面键鼠或人工资格变更。

## 2026-10-27 完整负例批次的实测等待预算

耗时观测批164910首Lu world完成177／264行后在900.252秒达到宿主期限，原两个正例完成、无脚本错误，未生成最终报告，整批失败原件保留。依据实测每行约5秒，172552_ea00c9d2新批采用既有CLI的3600秒有限单进程等待，宿主及8GD原字节、完整52进程与所有断言／游戏时钟保持；完整来源准入已通过，首world PID9808正在执行，52及61尚未通过。

[177行后超时原件](../qa/campaign_progress_recovery_20261026/daming_continue_candidate/evidence/negative_timed_timeout_20261027_164910/README.md)：8文件／2,869,271字节，1810pins逐项分类；8EXE和8份closed-A原件／嵌套业务复制仅hash元数据，原载荷不入Git。完整来源／私有树／子进程／通道／锁后验通过。30命名来源和迁移断言逐字审计、61核验器33命名来源仍通过；没有修改已原生加载的worker，因此本次不重复纯加载代替实际执行。

前批stable已回读aa0f8050，本批等待预算文档、失败原件和交接按白名单同步；完整52和61须以新批全部终态为准，公开入口／SDK／真人／Steam未授。

## 2026-10-27 大名府负例首次超时及耗时定位

52负例首轮162116_c86e8835首Lu world（PID65816）在900.655秒超时，exit1、errors空、无最终报告；来源／私有树／子进程／锁后验闭合，整批未通过。后继仅给QA增加准入／runtime／正例／每行开始与完成的单调耗时标准输出，原负例函数／断言逐字保留，全部52进程及900秒期限保持。新8GD加载PID58156／68.429秒／退出0、错误0／72pins通过；重跑164910_c355d10c已启动，完整来源准入中，52与61仍未授。

[首轮超时原件](../qa/campaign_progress_recovery_20261026/daming_continue_candidate/evidence/negative_timeout_20261027_162116/README.md)：8文件／2,843,354字节，1810pins逐项映射；892外部文本、902内部文本、8EXE仅hash元数据、8份closed-A原件／嵌套复制仅descriptor大小和SHA，业务载荷不入Git。[耗时观测版加载原件](../qa/campaign_progress_recovery_20261026/projectile_filter_candidate/evidence/daming_negative_timing_load_20261027_164702/README.md)：39文件／767,014字节、72pins完整原字节。30命名来源与迁移断言逐字审计、61核验器33命名来源均通过；纯加载不授负例或玩法资格。

上一批stable已回读bcd2f5531666f9a1869fad130181af2474dfe875，本批仍按明确白名单提交并回读。不改生产、main或Steam；键鼠验收继续暂停。

## 2026-10-27 大名府双角色八进程1398项完整通过

153316_d6a3cb06实际八PID49896／14468／30088／70400／23572／8620／5180／14904，388／104／141／65／396／104／135／65共1398项全部通过，退出0／原生错误0；Lu698／Shi700，完整b22／自身cold、884pins、完整来源后验、自有子进程／锁owner／释放均通过，complete=true／source_flow_chain_passed=true，cleanup_errors=[]。两角色各真实单安全SaveAndExit gen1、独立Continue及gen2、另一伤员自然撤离的LC3／Intent2／ACK2终局、独立重启拒旧槽闭合。本批三项当前剧情目标实际全done。原三人140px保护、单safe、900／180秒、1x／60Hz和不注入条件保持；之前失败收据原资格不变。

[23文件／4,878,200字节完整原件](../qa/campaign_progress_recovery_20261026/daming_continue_candidate/evidence/flow_complete_20261027_153316/README.md)保留884pins分类，四份原closed-A业务record只descriptor大小／SHA，8EXE仅hash，不读取或复制；其他文本逐Git blob核固定8e9973ad。

52负例执行器162116_c86e8835已消费该完整8原件，通过完整准入并进入原生执行，整批负例尚无终态。完整61仍需52全部通过及原件核验；连环马／高俅其余同源流程与全战役／SDK／公开入口／人工均未授。本批按白名单提交回读，上一批远端8e9973ad已核；无生产采用、main合并或Steam发布，键鼠继续暂停。

## 2026-10-27 大名府近卫损失原件与预留策略修订

144758批最终五进程933项932通过，complete=false；Lu四报告746项仍成立，Shi首A PID55768／444.349秒／退出1、错误0，187项186通过。清掉牢区箭楼后原预留4不在存活组，仅75／89两近卫，双伤员仍满血、未保存；不是原140边缘漂移。初始箭楼38正持有低血4为目标，未记录最终killer，不指定最后击杀来源。完整来源、自有子进程和锁后验通过。[18文件／3,330,308字节原件](../qa/campaign_progress_recovery_20261026/daming_continue_candidate/evidence/flow_pursuit_guard_failure_20261027_144758/README.md)保留875pins，Lu两份物理业务record只descriptor元数据、8EXE仅hash，不读取或复制。

只新增普通预留护卫选择helper及两调用，优先未被当前可见敌军瞄准的健康普通护卫，英雄继续突击清障；可用四人余量，始终保留三攻击者，全预留者须实际到100px后H，原每伤员三人140px断言、单safe、900／180秒与自然进度不变。原f1cfa568逆向逐字恢复通过；新0fee9eec／30命名来源通过。[五GD纯加载](../qa/campaign_progress_recovery_20261026/projectile_filter_candidate/evidence/daming_guard_reserve_load_20261027_153202/README.md)PID29648／30.749秒／退出0、错误0，69pins终态通过，39文件／666,178字节。新profile八流程153316_d6a3cb06已开始，整批终态待验，旧Lu资格不转授。

52负例和61前置仍未满足；61核验器也已实际拒绝本次五进程部分收据，未创建输出或改原receipt。上一批远端6d6da8ec已核；本批原件／修订／文档按白名单收尾，生产未改，键鼠继续暂停，无main合并或Steam发布。

## 2026-10-27 大名府Lu四报告746项、Shi路线进行中

同一144758_3472ff46批已取得Lu四个实际报告：PID43840／2308／53204／9452，396／104／181／65共746项，均通过。两次实际保存gen1→2、正常双伤员撤离、自然LC3／Intent2／ACK2终局及菜单拒旧槽闭合；六原追兵正常交战清除，原保护与单安全条件保留。父宿主已进入独立Shi profile首A，整批八流程／最终来源／锁后验尚未完成，不授52前置、61或全战役。原报告仍留活动run，待父宿主终态后归档。

61证据核验工具11文件已推stable并回读4b3d9551c23f4ff8d622dad8be474166ebc761b8；完整正向消费仍待完整8＋52证据。本次只更新观察文档，不新增运行、修改冻结输入或发布。

## 2026-10-27 大名府新首保存396项与61证据核验器

144758_3472ff46首Lu A PID43840已通过396项，原六追兵在普通指令／自然交战中清除，两伤员原近卫保护、单人safe及实际SaveAndExit gen1闭合；第二实际进程正在从菜单Continue恢复，整批八流程未完成。原始报告留活动run，未把首阶段冒充完整终态归档。

新增qualification61只读证据核验器，复用原八Flow／closed-A准入和52执行器逐报告验证，绑定同base／source／26+1／自身cold、全部request／nonce／case／rows／冻结SHA，最终再核来源。默认33命名输入／10Python AST／帮助通过；缺收据CLI、实际旧Lu四流程633项但整批部分的094353均被拒，原件SHA不变，未创建proof目录、profile或引擎。完整正向消费尚未可验，full_61仍未授；61只限定大名府1+8+52，原19、SDK、公开入口、发行包、真人及全战役保持独立。

上一批79文件已推stable并回读4481a54b9ced502ab640099dcf67bf269d2176e6，main未变；本批工具与文档按白名单收尾，键鼠仍暂停，无Steam发布。

## 2026-10-27 C自然终局重试737项完整通过及高俅同源加载

新profile141329_f6e4c555实际四PID75344／49388／19448／59836，125／129／419／64共737项完整通过，全部退出0／原生错误0。两次原SaveAndExit同槽1→2，自然核心终局两次真实CFG_STAGE_PARENT后解除自有blocker，同Coordinator／CFG／owner／CAS／frozen事务prepared1→applied2、LC3／ACK2；独立重启拒旧槽、正常空checkpoint引用C保留槽的实际磁盘读回全过。完整来源／句柄／helper／子进程／锁终态通过。[21文件／6,507,254字节原件](../qa/campaign_progress_recovery_20261026/projectile_filter_candidate/evidence/ui_terminal_retry_complete_20261027_141329/README.md)保留905pins分类，旧131330失败收据保持false。

高俅造船／败局外部b22适配的两host25／27命名来源、13Python AST及两份帮助通过，原七GD与执行断言保持；组合七GD原生加载PID73744／42.362秒／退出0、错误0，36命名来源／83运行pins及终态通过。[45文件／602,395字节加载原件](../qa/campaign_progress_recovery_20261026/projectile_filter_candidate/evidence/gaoqiu_aux_replay_load_20261027_144549/README.md)仅授load／can_instantiate，两条实际三进程待跑。

修正集合点后的大名府新八流程144758_3472ff46已开始，终态待验；52／61前置仍未满足。前批stable远端7e6f6ea1已核，本批按白名单提交与回读；生产未采用、公开入口未开、main／Steam未更新，真人键鼠继续暂停。

## 2026-10-27 高俅b22训练／败局适配（静态阶段）

新增两个外部宿主与共同README／来源／VALIDATION，原造船三GD、败局四GD逐字匹配固定7e6f6ea1；未变更原建造／付费队列、正常训练完成、两保存、自然主将敌伤死亡、LC／CFG终局与旧槽拒绝断言。两个入口25／27命名来源、全部Python AST／帮助和组合36唯一命名输入通过；默认未开引擎或profile。原生七GD加载和两个独立三进程仍待验。C新批首进程PID75344实际保存125项通过，第二PID49388仍在自然战斗阶段，整体未授资格。

## 2026-10-27 追兵QA集合点窄修与终局新批复验

追兵截击135845批因QA误用牢内集结判定被根任务主动中断，exit99、无最终报告；后验／子进程／锁正常闭合，不作自然失败或通过。只将城南集结调用改为既有_convoy_arrived的(30,34)判断，保留初次牢内检查；五GD重新加载PID39100／33.123秒／退出0、错误0、69pins通过，新八流程待重跑。 [中断原件](../qa/campaign_progress_recovery_20261026/daming_continue_candidate/evidence/flow_pursuit_cancelled_20261027_135845/README.md)为9文件／1,033,538字节，863pins、8EXE元数据；[新加载原件](../qa/campaign_progress_recovery_20261026/projectile_filter_candidate/evidence/daming_pursuit_regroup_load_20261027_141224/README.md)为39文件／664,390字节。生产未改，未复制物理profile或存档。

C宿主修正后的新profile四进程141329_f6e4c555复验已开始，终态待验。上一批132文件已推stable并于北京时间14:08回读4d1feccfd1e3bb4dfeb1bf2e8981adc112f2c892，main1598c7c0未变；键鼠验收继续暂停，无Steam发布。

## 2026-10-27 大名府运动取证与同源连环马复跑入口

125326首Lu A PID74732／588.709秒／退出1、引擎错误0，307项306通过。普通侧向移动实际成功，出口命令安装ST_MOVE／home／非空path；仍在首次safe前Shi29自然阵亡，未保存。完整来源与自有进程／锁后验通过；13文件运动原件保留。友军射手目标中有存活官军57，未记录killer，不指定最后杀伤来源；map_open为整段可通行诊断。

当前移除无效侧向绕行，保留移动核验，在出口前普通A／可见敌军点攻击截六个原pursuit槽，双伤员原三近卫保护、900秒原总时限、单safe和保存断言保留；30命名来源通过。新增b22连环马胜4／败3适配，九原GD逐字匹配固定9939346d；26命名来源／Python AST／帮助通过。组合14GD原生加载PID59876／44.415秒／退出0、错误0，50命名来源／118pins通过；59文件原件保留，仅load／can_instantiate。新大名府八流程135845_aab0f8af已开始；连环马七进程待跑。

C自然终局131330四PID33732／50468／72508／59692均退出0／错误0，125／129／419／64共737项原GD全通过；宿主末阶段把D正常checkpoint={}当新存档检查点，取证失败，原receipt.complete=false／宿主673项。24文件失败原件保留，902pins／8EXE元数据／160B自有blocker排除闭合。仅修宿主D必须空检查点、引用已验证C保留槽并独立实际磁盘读回，新增terminal.slot_binding一致；六GD未变，43命名来源与已退出QA副本只读正向／两负例通过，profile及原失败receipt未改，仍须新四进程。D释放失败模型134727两PID17892／63184、119／35共154项通过，原continue_failed退出与独立NO_SLOT／CloseError闭合；明确fault_model=true／no_gameplay_state_injection=false，无自然故障或RetryRelease成功资格。15文件／854pins原件保留。前批stable远端9939346d已核，本批完成后按白名单同步，真人键鼠继续暂缓。

## 2026-10-27 大名府内圈实证与单人撤离修订

新批122311首Lu A PID31552，579.25秒／退出1／引擎错误0，307项306通过。原三近卫100内圈和清障后140保护均通过；出口外集结后只选Lu28普通移动，2272tick后Shi29实际阵亡，未safe／未保存，后续七进程未执行。完整来源、自有子进程与锁后验通过；13文件原始证据保留，不指定未记录的攻击者或阻塞原因。

后继QA路线增加普通侧向脱离和两次实际移动路径核验；只新增两helper／修改first_exit，其余原函数逆向逐字恢复通过、CRLF保持。30命名来源与五GD原生加载通过：PID50460／40.188秒／退出0、错误0／69pins；新八流程125326_b7c20f07已开始。B2启动恢复124055实际三进程387项通过（61396／33368／44324，27／277／83）；producer在完整prepared边界计划退出1，两reader正常退出0，旧owner实际原生证死、两次真实安装失败后解除恢复，同事务只1→2、独立重启无重复提交。完整来源、自有终态／句柄／helper／锁后验通过。本批未采用生产、合并main或发布；按本轮白名单收尾。

## 2026-10-27 设置重试406项与释放失败模型工具

B1新profile两进程PID28560／41724、323／83项，共406项全过，均退出0；真实设置保存连续受阻保持同writer／frozen_cfg／owner／CAS，解除后同事务prepared1→applied2；独立重启偏好／业务文件／journal不增长。来源、句柄、子进程及锁后验通过。B2启动恢复与C自然终局重试仍待各自实际流程。

D永久时钟故障模型两进程工具已实现，19命名输入、10Python AST及帮助通过；三GD原生纯加载PID49172／42.018秒／退出0、错误0，44pins后验通过，未执行模型。唯一abort_step注入、原RetryRelease持续拒绝与Leave确认／取消／独立NO_SLOT均明确为待验，不授自然bug或可解除成功资格。大名府内圈站位修订八流程新批20261027_122311_f2da6497已开始，尚无终态。

上一批204文件已同步并远端回读d5cc7b34，main未改；本批完成项按新的白名单提交与回读为准，键鼠验收仍暂停。

## 2026-10-27 保存重试断点与配置观察器修订

保存首跑第一进程PID3428真实保存退出30项通过，第二进程在同一初始保存栈的再次暂停处被宿主误判为Retry链，整体未通过；自有句柄／子进程／来源和锁均收尾。新增真实首失败后的arm_retry_release握手，每次断点先disable再continue，保留两次实际失败与同事务全部约束。修订四GD加载PID74964／39.481秒／退出0、错误0，43pins通过；新profile三进程20261027_115057_81aa46a4实际PID37500／75876／73876、30／137／49项，共216项全部通过。初次保存、取消继续、两次真实删除占用失败后同事务完成gen2、读取失败关闭后再恢复均闭合，来源／自有句柄／子进程和锁后验通过。[当前资格](../qa/campaign_progress_recovery_20261026/projectile_filter_candidate/tests/ui_save_retry/VALIDATION.md)。

设置首跑PID25204退出1，144项报告139通过／5失败（4次观察Codec拒绝与阶段未完成），第二进程未启动，不能写成整体通过。原生小模型PID43256证实新dot字典键为StringName、原Codec拒绝$/key5；实际RefCounted ID也可为负。只修QA观察器，保留六字段原键type／文本／顺序与逐值原Codec；三个宿主仅实例ID改为非零signed int64，PID与生产协议不改。设置／启动恢复／自然终局工具已同步来源绑定，57唯一命名输入及18Python AST组合检查通过，12GD新组合实际PID40988／39.065秒／退出0、错误0，129pins通过，仅授加载；设置新profile两进程已启动，各自实际流程另验。

前批stable已回读0217595e，main未合并、Steam未更新、候选未采用；桌面键鼠继续暂停。新失败原件、模型、工具及交接文档以本次白名单提交和远端回读为准。

## 2026-10-27 原19故障矩阵566项与B1／B2原生加载

固定b22的原19故障矩阵已实际完成：19个独立Godot进程、566项检查全部通过，退出码均为0，`complete=true/component_matrix_qualified=true`。case6仅有本案坏CFG的一条预期`Unexpected EOF while parsing simple tag.`诊断，其余18案原生错误为0；Script／Parse错误不作豁免。960项来源pins、完整来源、子进程终态和自有锁释放通过。[99文件／1,711,797字节原件](../qa/campaign_progress_recovery_20261026/projectile_filter_candidate/evidence/persistence19_matrix_20261027_103731/README.md)保留19报告、日志和固定来源映射；仅授组件矩阵，不转授自然战斗、SDK、云同步或奖励仅一次。

B1三GD纯加载：PID28348，32.059秒，退出0／错误0，36运行pins；B2三GD纯加载：PID23472，37.853秒，退出0／错误0，40运行pins。两者仅load／can_instantiate，未实例化worker，实际两／三进程待跑。分别见[B1当前验证](../qa/campaign_progress_recovery_20261026/projectile_filter_candidate/tests/ui_config_retry/VALIDATION.md)与[B2当前验证](../qa/campaign_progress_recovery_20261026/projectile_filter_candidate/tests/ui_startup_retry/VALIDATION.md)。A确认／取消／同事务保存重试三进程正在运行，尚无终态；大名府仍须新双角色八流程及随后52负例，未授完整61阶段资格。

前批stable远端回读`aed8b5010f568a57e7fcb1a9414b7f3f2e9587dc`，本批原件与文档纳入本次提交，远端状态以同步回读为准；main仍为`1598c7c0cdccdc0bf1be8968608f79f0c43dcfc9`。未采用候选到生产、未开放战役续玩、未发布Steam；原版键鼠与人工验收继续暂停。

## 2026-10-27 大名府单路线633项通过与19工具加载

大名府b22批次20261027_094353_fe54a884：卢俊义先撤离四进程325／104／139／65，共633项全部通过；真实两次保存、自然双伤员胜利、终局重启拒旧槽闭合。石秀先撤离首A175项中174通过，近卫85驻守时从距卢139.956744移至140.252071px而未满足原三近卫条件；两伤员及九护卫均存活。整批808项807通过，complete=false，52负例尚无正向前置资格。原140距离／人数不放宽，后继以普通move预先收拢留足余量；失败原件和两文件六目录closed-A元数据保留，物理存档未入Git。

修正seed冲突后原七GD加载批20261027_101643_6b41c660实际PID512退出0、错误0，39.579秒，74pins后验与锁释放通过。原19真实9／12故障协议两进程60项已通过，完整19案已启动，尚无矩阵终态。确认／取消／同事务保存重试四GD原生加载PID74924退出0、错误0；内圈护卫修订七GD加载PID59700退出0、错误0。实际三进程和新双路线仍待执行。桌面键鼠暂停，main／Steam未更新。

## 2026-10-27 高俅完整胜利续玩416项通过

b22批次20261027_091102_664dc55f的四个实际进程全部通过：A125/B131/C96/D64，共416项。两次生产SaveAndExit、独立Continue、正常三波和旗舰降服、原任务收兵按钮、真实CFG解锁第六章、终局重启拒旧槽均通过；完整来源、进程终态及自有锁释放通过。修订只修外部QA的Viewport按钮操作；没有恢复桌面键鼠。Steam关闭，无原生奖励资格，公开入口及发布状态保持。

大名府实际护送组策略已通过本源五GD加载，双路线八流程正在运行；52负例仍须等待完整正向资格。原19故障首次加载因seed辅助名与内置函数冲突失败，原输入和日志保留；只改函数及两处调用，尚待再次加载与真实故障协议验证。源代码候选、工具加载、实际路线和公开版本分别记录。

## 2026-10-27 高俅两次实际保存与新52工具加载

高俅b22 A/B真实保存退出127/133项通过，独立恢复后正常三波清场/旗舰降服；C已恢复核心就绪但QA只发pressed、未触发任务toggle，46项中1项失败，完整胜利尚未通过。保留306项/三PID原件，后继改原生Viewport按钮输入，未碰桌面键鼠。

大名府新52执行代码保留原表和完整断言，严格要求同源八Flow+owncold；8GD加载PID68484退出0/错误0，尚未实跑52。新b22大名府首A在新增全军集合条件处失败，守卫已清但尚未保存；后继恢复旧成功前半和实际护送组集合，待加载/实跑。原19故障按当前协议单独实现，尚无新原生结果，不等同本capture19。

## 2026-10-27 护送策略加载与b22首次冷导入

大名府外部策略补正常清塔、双伤员同编队分段集结、S伤员/H近卫与第一人独自撤离；所有原时限、120tick、保存及终局断言保持。新五GD原生加载PID46944退出0/错误0，41.701秒，32命名pins及锁释放通过；未运行新路线。新Daming宿主只换严格26+1及own cold准入，原fixture/八流程保持，AST/help/light通过。

新统一完整工程20261027_075456_3e4a48ab准备完成，source b22f76f7，7062文件2,402,358,281字节，较3365只Graph+203字节，374pins后验通过；缓存只有fresh extension_list98字节。自己的首次冷导入PID55952退出0/错误0，77.656秒；锁内完整冷库存、前后来源和锁释放通过，cold_import_qualified=true。新源高俅真实四进程复跑已启动，路线终态另记。原版键鼠继续暂停，公开入口与发布状态保持。

## 2026-10-27 箭矢视觉合同组件44项通过

最小Graph修复只按projectile种类要求正常_ready的MIP过滤，其余种类和所有其他渲染保护保持。第三次原生PID50952退出0/错误0，44项与12负例全部通过；capture→prepare→挂载_ready→activate→recapture直接wire为19,832字节，结构、解码后类型值及UTF8完全一致。额外双编码本次明确DEPTH_LIMIT，前两次失败仍保留各自原始事实。命名输入后验、无业务文件及锁释放通过，只授组件范围。[证据](../qa/campaign_progress_recovery_20261026/projectile_filter_candidate/evidence/component_complete_20261027_075227/README.md)。

26脚本加helper的新完整无缓存工程已启动准备；首次冷导入器在锁内、实际启动前核完整缓存库存，并拒绝失败后热重试冒充cold。准备、冷导入、真实高俅四进程与最终全回归分别记录；当前未采用生产或发布。

## 2026-10-27 大名府两次保存恢复通过，后续护送失败

3365首轮实际Lu-first A202/B104通过：正常救援后卢俊义先safe，真实SaveAndExit→独立Continue→自然120tick无重放→真实二次SaveAndExit。原件冻结2文件6目录在B推进活profile后保持。C67中66过/1失败：石秀自然阵亡，大厅1500，具体击杀者未记录；完整双角色路线尚未通过，D和Shi-first未运行。完整后验、进程终态与锁释放通过，失败原件保留。后继调整普通集结与护卫命令，原断言不降。

箭矢视觉合同最小候选及147命名输入组件工具已准备；首次原生模型因测试worker调用不存在的can_launch_new_run失败，保留原始证据后改为实际can_launch并加方法存在性检查，Graph不变。冷准备/首次冷导入工具和新高俅复跑宿主已完成静态检查，尚无新完整源资格；实际后续结果见专题VALIDATION。

## 2026-10-27 首波真实保存发现箭矢合同缺口

高俅普通点目标策略112项中110过/2失败：正常首波派发与清场已通过，实际SaveAndExit在视觉检查返回TIMED_RENDER_OVERRIDE/projectile，无保存检查点。正常箭矢_ready的LINEAR_WITH_MIPMAPS与合同统一PARENT_NODE不符，后继最小修复单独准备；不改正常战斗或等待箭矢消失规避。

大名府A闭合后原件留存已接入，53项隔离文件模型通过，真实junction拒绝通过，symlink创建明确跳过。每阶段复验冻结副本，不阻止活profile合法第二次保存；五GD加载资格保持，双路线真实运行另记。模型、加载、真实Flow、冷导入及完整61/19分别记资格。

## 2026-10-27 外部Flow加载与高俅正常波次复验

大名府driver补上异步终局检查等待，后继五GD实际autoload加载PID74076退出0、错误0，81.516秒，30来源pins后验和锁释放通过；仅load/can_instantiate，尚未执行双角色八进程。[原件](../qa/campaign_progress_recovery_20261026/daming_continue_candidate/evidence/flow_load_20261027_065614/README.md)。

高俅纯H策略实际90项中89过/1失败：首波原陆4/水3正常派发已通过，但320秒前仍有2名第一批岸军未清，未保存，其他三进程未执行。后继只用普通G姿态与精确点选已派发原组，并增加有限只读观察；原门槛保持。新GD加载PID28052退出0、错误0，89.1秒；完整路线另跑。[当前原始失败与边界](../qa/campaign_progress_recovery_20261026/gaoqiu_continue_candidate/VALIDATION.md)。原版键鼠暂停，公开入口与Steam不变。

## 2026-10-27 大名府统一新工程准备与导入通过

新3365源完整7062文件仅替Session/Core/UnitContract三件，增加10,293字节，总2,402,358,078字节；25条脚本清单只是补追踪两个已有资源，未增删游戏文件。218准备pins、完整前后来源通过；自有导入PID14016正常退出0、错误0，50.151秒，完整宿主后验与共享锁释放通过。双角色实际Flow八进程工具已完成代码和默认24项轻量来源检查，外部GD尚未编译或运行，当前没有新源玩法结果。[当前证据和剩余范围](../qa/campaign_progress_recovery_20261026/daming_continue_candidate/VALIDATION.md)。

高俅修订工具首次实际战斗69项中67过/2失败：A地板与追补援让敌军在预定波次前被截击，未达专项守城检查点；这符合游戏允许提前截击的设计，不是已确认生产缺陷。原件保留，策略只改为普通移动到营地后H据守，第三波派发后再进攻，原波次、时限和两保存四进程断言保持。新策略原生加载PID8832退出0、错误0，仅授加载；完整路线另跑。候选未采用生产，原版键鼠暂停，公开入口与Steam不变。

## 2026-10-27 高俅自然失败200项与大名府代码候选

941c高俅三进程实际保存退出、独立继续后自然战败、终局重启拒旧槽完整通过50/92/58共200项。原宋江被正常增援实体71击败，大厅存活；LC gen1→2→3闭合，失败ACK NOT_REQUIRED、CFG不存在，四目标保持实际pending，无解锁或奖励增长。431来源pins、完整后验、3进程终态与锁释放通过。[原始证据](../qa/campaign_progress_recovery_20261026/gaoqiu_continue_candidate/evidence/loss_complete_20261027_054801/README.md)。

核心胜利四进程工具首轮因driver第164行括号语法错误停止，PID68624退出1、零玩法报告；原件保留。三处等价lambda修订后，autoload正常注册的独立原生加载检查PID16356退出0、错误0；只load/can_instantiate而不运行驱动，完整玩法另跑。新大名府三脚本候选补实际Continue的正常章节定义，并严格允许一名囚犯真实安全撤离后继续；当前黄泥冈事件接线和其他章节原逻辑保持。三份diff可精确逆还原941c，32指定来源核对通过；独立准备器另通过AST/帮助/默认34项来源检查，只替三个已有文件，清单补跟踪两个已有脚本。尚未执行完整冻结、编译或原生验证。[候选范围与后续门槛](../qa/campaign_progress_recovery_20261026/daming_continue_candidate/README.md)。原版键鼠暂停，候选未采用生产，公开入口与Steam不变。

## 2026-10-27 高俅正常造船三进程190项通过

新941c源实际菜单路线通过65/80/45项，PID14364/28644/39468全部正常退出0。原工匠建船坞、付费造船、两次真实SaveAndExit及独立菜单Continue保持同槽/生命周期；造船跨进程累计28.016667秒，只生成实体71一船，再运行29秒无重复。活动人口36→39、预留3→0，槽gen1→2而LC同token同SHA保持gen1 active，未新增CFG、战役结果或奖励。完整来源、426pins与锁释放通过。

[三进程运行原件](../qa/campaign_progress_recovery_20261026/gaoqiu_continue_candidate/evidence/training_complete_20261027_052101/README.md)。本片完成活动期造船续玩验证，另准备自然失败/终局拒旧槽三进程工具，Python AST、帮助和轻量21pins核对通过，尚未编译或原生运行。完整高俅胜败及其余计划继续；未采用生产，原版键鼠与发布状态不变。

## 2026-10-27 高俅章节接线另冻与独立编译

新941c4786冻结完整7062文件仅Session增加6行306字节，保留768的Store及其余源；23脚本+helper清单、169来源pins和原始准备副本已核。实际导入PID2280退出0/错误0，48.667秒，完整来源后验与锁释放通过。新增活动期造船三进程工具，使用正常建船坞/付费造船、两次真实保存退出与两次独立继续，验证原费用、预留3人口、28秒计时和只生成一次；工具静态通过，原生结果另记。

[本候选实际状态及完整原件](../qa/campaign_progress_recovery_20261026/gaoqiu_continue_candidate/VALIDATION.md)。旧连环马/驻守战/异常恢复结果不转授新组合，完整高俅胜败和后续章节继续保留，公开入口与Steam不变。

## 2026-10-27 恢复异常专项285项通过

修订执行器从全新profile完整跑完：真实producer在原pending_verified断点中断，独立reader的12类案例248项通过；旧4MB原档逐字副本37项通过，共285项。文件/目录/owner替换、ABA、超时和伪造计划按具体错误安全拒绝，合法record/pending恢复及派生/CFG原路径符合预期。25份实际helper报告、3个进程终态、完整来源、原档不变与共享锁释放通过。旧4MB槽和LC的SHA保持，只清副本的死owner/writing；Store-only资格与新Flow88项分别记录。

高俅新增768组合准备器，保留原6行Session候选，默认轻量检查不授完整来源资格；完整准备、独立导入和自然造船续玩另行执行。原版键鼠继续暂停，生产/公开入口/Steam不变。[恢复原件及边界](../qa/campaign_progress_recovery_20261026/recovery_readset_candidate/VALIDATION.md)、[高俅准备入口](../qa/campaign_progress_recovery_20261026/gaoqiu_continue_candidate/integration_768/README.md)。

## 2026-10-27 驻守战恢复读集优化与真实Flow回归

后继候选只对exact原Slot复用已验证字节，完整读集与最初文件/目录库存逐项绑定，保留原owner、两相独立存活查询、每scope的3000ms预算及claim后完整验证；原recover函数未改。新完整768b6e59冻结7062文件仅Store一处变化，导入PID75344退出0/错误0。随后正常保存流程的新批四进程88项通过，完整pending和此前超时的已提交record均恢复成功，来源后验与锁释放通过。异常替换专项正在单独执行，尚未采用生产。

专项首轮在测试ACK的JSON数字/原生整数字典比较处停止，105项中仅该工具检查失败，恢复攻击尚未执行。原件及后续自有锁清理审计保留；仅修测试字段类型核对后从新profile重跑，未改Store或降低恢复断言。

第二轮已正确命中原保存断点，prepared102项全真；宿主随后重复创建同一profile环境而停止，reader/clone未启动，原件及来源后验、锁释放通过。环境准备现改为每profile一次、各阶段复制并用独立nonce，clone先建环境再复制；真实Python隔离检查30项通过，原生专项待从全新profile完整复跑。

[实现、原件与剩余范围](../qa/campaign_progress_recovery_20261026/recovery_readset_candidate/VALIDATION.md)。私有源码分支结果与公开入口、发行程序、SDK和原版键鼠资格分开；旧d7失败现场保留。

## 2026-10-27 驻守战恢复超时只读计时

在原失败档的逐字隔离副本上运行原API，15项诊断检查通过；inventory 359.302ms、完整chain 1479.211ms，首次inspect 3807.554ms后返回原3000ms预算超时。实际helper正常退出并报告writer已退出，Oracle观察间隔119ms。首次inspect失败后未执行preclaim或recover；原件与副本各3文件/8目录完全保持。重复严格校验的成本已实测，下一步通过完整已验证字节读集绑定减少重复解析，仍保留身份、独立查询、目录和文件替换检查，不调大预算。

[原始计时及来源](../qa/campaign_progress_recovery_20261026/evidence/classic_recovery_timing_20261027_031418/README.md)。本批只是诊断完成，恢复尚未修复，不授生产、公开入口或键鼠资格。

## 2026-10-27 驻守战中断保存基线与部分恢复结果

观察器改为发射前记录真实ONE_SHOT注册后，旧e97a四进程82项完整复现两类提前读槽拒绝。d7后继四进程只有完整pending恢复成功；record案返回PROCESS_LIVENESS_TIMEOUT，整体83项中82过/1失败，完整来源后验与锁释放通过。独立核对确认record槽、owner和LC原3文件/8目录无增删改，5份实际helper JSON均确认各自writer已退出；已有查询结果不能解释总scope为何超时。保留失败及原4MB数据，下一步只读计时定位，不加大预算或降低断言。

[基线原件](../qa/campaign_progress_recovery_20261026/evidence/classic_recovery_baseline_20261027_022930/README.md)、[部分成功与超时原件](../qa/campaign_progress_recovery_20261026/evidence/classic_recovery_fixed_partial_20261027_023731/README.md)。仅私有源码恢复分支诊断，公开入口/SDK/发行版均未验收。

## 2026-10-27 高俅章节runtime最小候选准备

在d7原Session上仅新增固定Level5Factory及严格GAO_CONTEXT分支，补正常章节定义装配；原槽/账号/本地生命周期校验顺序、失败返回和成功后释放旧Core保持。独立审查、13项来源SHA及逆去新增片段逐字还原检查通过。候选Session为420b5936，尚未冻结、导入或运行，实际高俅影响尚未原生复现，不能沿用连环马结果。[代码与来源](../qa/campaign_progress_recovery_20261026/gaoqiu_continue_candidate/README.md)。

## 2026-10-27 连环马自然胜败接续完成

当前d7f2258b候选的胜利四进程20261027_014835_c6004ced共345项通过，失败三进程20261027_020834_fe953cf1另有205项通过；所有实际子进程退出0，完整来源后验及共享锁释放均通过。两次实际保存退出与继续后，原20秒训练只产生一兵、预留人口保持2；自然四目标胜利与宋江自然阵亡分别结算，独立终局重启均拒旧槽，记录/进度/奖励不重复。原人口2→1失败继续保留。

[胜利原件](../qa/campaign_progress_recovery_20261026/evidence/lianhuanma_victory_20261027_014835/README.md)、[失败原件](../qa/campaign_progress_recovery_20261026/evidence/lianhuanma_loss_20261027_020834/README.md)。这是私有源码屏幕外GL的当前连环马路线结果；仍未采用生产，不授Steam SDK、公开战役继续或原版键鼠资格。独立classic分支工具首批因错误检查一次性信号的连接状态而停止；只有writer运行，未授存档恢复资格。失败输入保留，工具改为发射前注册取证，后续原生结果另记。

## 2026-10-27 继续入口三脚本修复另冻与磁盘模型通过

公开 classic 的提前读槽、credited 本地 gen1 绑定及连环马章节 runtime 三处接线已在独立候选修正。新 d7f2258b 冻结完整 7,062 文件仅三 GD 变化，导入进程46284退出0/错误0。旧 e97a 的独立磁盘模型复现 cold binding 拒绝；新源进程68316的30项修复回归通过，另外3项夹具与3项旧路径对照分别计数。此项是实际文件＋合成 credit/terminal 模型，不授 SDK 或自然结算资格。

原连环马人口2→1失败及旧源码保持。胜败宿主严格绑定新23脚本＋helper，两次默认只读预检通过；新的胜利四流程已开始，完整自然胜败与公开 classic 分支仍待独立结果。未接入生产，原版键鼠仍暂停。[当前实现、原始证据与剩余边界](../qa/campaign_progress_recovery_20261026/continue_binding_candidate/VALIDATION.md)。

## 2026-10-27 连环马实际继续入口发现章节参数遗漏

连环马真实菜单继续首批 20261027_011539_12cfec3e 已退出 1并释放共享锁：首次保存退出53项通过，恢复阶段40项中2项失败，胜利与终局拒槽尚未执行。实际训练队列预留人口从2变1；来源确认 Flow 通用 runtime 缺少 Level4.apply_overrides，而旧直接 Session 测试传入了专用 Factory runtime。本地记录比较的第二个失败由已有失败使 lifecycle_row 返回空字典连带产生，不能另判生命周期损坏。后继 Session 候选将按已验证的 Level4 context 装配固定 Factory runtime，再另冻验证，不放宽人口或保存断言。

[原始失败及执行输入](../qa/campaign_progress_recovery_20261026/evidence/lianhuanma_victory_failed_20261027_011539/README.md)。原生产与 e97a 冻结保持不变，原版键鼠仍暂停。

## 2026-10-27 新源文件恢复与写入交错专项通过

2026-10-27：同一 e97a 冻结已完成 23 进程／370 项真实文件故障专项，以及两种延迟写入交错共 4 进程／129 项检查。所有实际 PID、前后源码与引擎、原始 helper 结果、共享锁释放均通过独立回读。半 pending 的 ENVELOPE_JSON 仍是保留原件的安全拒绝；B 使用 Store+Receipt，不能据此声称双 Ledger 全并发或自动修复所有坏档。

23 进程批 20261027_003556_2423499b 为 14 个正常退出和 9 个指定断点中断，235 个最终 pin 不变；4 进程批 20261027_010849_dd205bef 的 first_after_clear 为 61 项，retry_under_barrier 为 68 项，191 个最终 pin 不变。两批终态完整，未覆盖 19 类／61 阶段、v2 超时隔离、完整战役或 SDK。

[文件故障原件](../qa/campaign_progress_recovery_20261026/evidence/liveness_io_v2_20261027_003556/README.md)、[写入交错原件](../qa/campaign_progress_recovery_20261026/evidence/liveness_delayed_v2_20261027_010849/README.md)、[独立执行入口](../qa/campaign_progress_recovery_20261026/process_liveness_integration_candidate/tests/io_v2/README.md)。连环马胜败宿主已显式绑定同一 23 脚本＋固定 helper，保持原自然路线和真实 Flow 保存退出；后续按实际运行结果独立记录，不沿用旧源资格。用户仍选择暂不恢复原版键鼠验收。

## 2026-10-27 活写者保护双进程专项通过

23脚本和固定helper的新冻结`20261027_000821_ba1f231b`导入退出0/错误0，实际身份`source-v1:e97a07b9ff04b677fbc1934a40976cc6e1f82479855cf39f305147ae4f6d1eea`。真实双Ledger批`20261027_001429_a52fb5dc`45项通过（A24/B21）、双退出0、完整来源后验通过、共享锁释放。A仍在写入时，B普通open明确返回WRITER_ALIVE且可重试，业务目录及全部文件原字节不变；A按原提案正常提交，B保留同Ledger/Store再打开并读到同一九字段proof，重复handoff无重复记奖或文件变更。

本结果仅修复并验证该活写者时序，尚未覆盖活claimant、全部死亡恢复/文件故障、v2超时隔离或战役路线；生产与公开继续入口保持原状态。旧f6ef误清理基线、manager退出崩溃及宿主失败全部保留。[完整来源与导入](../qa/campaign_progress_recovery_20261026/process_liveness_integration_candidate/evidence/full_freeze_20261027_000821/README.md)、[活写者保护收据](../qa/campaign_progress_recovery_20261026/evidence/live_owner_fixed_20261027_001429/README.md)。下一片继续死亡恢复与延迟写入专项，再推进连环马自然胜败。

## 2026-10-27 恢复桥接组件与退出生命周期修复

四文件桥接的真实组件测试发现Engine metadata强持有脚本对象会在退出时崩溃；独立三例对照确认原生RefCounted正常、Engine持脚本对象崩溃、根viewport持脚本对象正常。manager改由进程根viewport持有，跨场景保留oracle及quarantine，退出仅在Engine留下不含对象引用的状态，禁止退出后再建查询。旧失败源码、原生日志和宿主失败全部保留，没有在测试worker中手动清对象掩盖问题。

最终最小批`20261027_000715_3a07df82`正常导入及运行均exit0，22项报告模型、60项组件检查、7次真实helper查询通过；实际current_scene替换后manager和oracle同引用，前后目标创建身份一致、源码pin一致、共享锁释放。仅证明组件接线和正常退出，不授活锁/死者恢复或战役资格。新增`prepare_liveness.py`将原20文件与4文件覆盖合成23脚本，helper单独绑定源码/构建收据/实际exe并进入完整内容身份，默认只读预检；新完整候选另冻后验证。[详细范围及证据](../qa/campaign_progress_recovery_20261026/process_liveness_integration_candidate/README.md)。

## 2026-10-26 活写者误清理原生复现与超时控制

f6ef冻结的新批`20261026_234140_40126e64`已实际复现：A仍存活且停在真实acquire之后，B普通Ledger.open删除A的writing/owner；A继续原提案后返回LOCK_CHANGED，已提交记录未变。宿主绑定Win32 HANDLE/创建身份确认A存活，两进程退出0、诊断complete=true，slice_passed=false；这是缺陷复现，不是修复通过。[原始证据](../qa/campaign_progress_recovery_20261026/evidence/live_owner_baseline_20261026_234140/README.md)。

独立v1适配器超时批`20261026_233903_cf27b0b5`19项通过，实际3013毫秒超时，仅终止自己创建的休眠测试助手一次；宿主确认助手退出，目标全程存活且创建身份不变后自然退出。首轮宿主在退出后查询映像路径失败的原件、旧脚本均保留。此项只覆盖超时控制，不授Store或真实查询助手故障资格。[组件收据](../qa/campaign_progress_recovery_20261026/process_liveness_candidate/README.md)。基础Store、Steam Store与进程级manager的同步恢复候选已另存，运行状态见[独立入口](../qa/campaign_progress_recovery_20261026/process_liveness_integration_candidate/README.md)；生产、旧冻结和原版键鼠状态不变。

## 2026-10-26 三态查询组件原生验证

新增独立Windows C# helper和Godot begin/poll适配器，使用持有的Win32进程句柄、WaitForSingleObject和创建FILETIME，异常/权限不足保留unknown；不再用Godot的外部PID布尔查询判死。助手编译退出0，Python宿主13例通过；最小Godot批`20261026_232303_95fc2aac`另通过22项报告模型和49项组件检查，5次真实查询、exit0、pin前后不变、共享锁释放。原始provider JSON、worker、宿主和收据保留，exe仅忽略产物；没有修改Store、生产或旧冻结。timeout及恢复接线仍待独立验证，[组件状态与命令](../qa/campaign_progress_recovery_20261026/process_liveness_candidate/README.md)。

## 2026-10-26 外部进程判死风险复现与后继代码准备

延迟写入首批`20261026_223919_4ffc4c0b`两时序均在B检查活A时停止，整体exit1、来源后验通过、锁释放，目标交错尚未执行。官方4.6.3源码及同引擎最小原生探针确认：Godot只识别自身process_map进程，外部兄弟进程由Win32及Popen前后证实仍存活，Godot却返回false。基类SnapshotStore与候选Steam Store据false接管的路径存在正确性风险，优先修统一alive/dead/unknown准入；未运行夺锁或观察数据丢失。23IO已知退出前提的结果保留，不授活写者保护。39份失败原件及探针/官方来源保留于[诊断记录](../qa/campaign_progress_recovery_20261026/evidence/process_liveness_api_20261026_225300/README.md)，生产与旧冻结未修改。

另完成独立连环马自然失败三进程代码：实际保存退出、菜单继续后普通命令自然阵亡、再重启拒旧槽；严格验证同token/完整目标/loss ACK/CFG及奖励不增长。AST、帮助入口、独立静态复核通过，尚未编译或原生运行；胜利驱动源码保持。两条路线均待上述基础修复另冻后重新绑定。[失败驱动](../qa/campaign_progress_recovery_20261026/tests/lianhuanma_loss/README.md)。

## 2026-10-26 唯一目录释放真实故障专项通过

f6ef候选新批`20261026_220853_bcbb8766`完整23进程/370项worker断言符合预期：五种真实Windows文件拒绝重试、pending/record重启、cleanup/marker释放中断及恢复者再次中断后接手、删除尾段重启均完成；半pending明确拒绝而非自动修复。宿主exit0、23个独立PID、前后源码/引擎/pin一致、共享锁释放。149份原始文本证据已保留，合成账号目录副本留本机；旧宿主长路径失败原件保持。[本批收据](../qa/campaign_progress_recovery_20261026/evidence/store_protocol_io_20261026_220853/README.md)。后继两种延迟写入时序已启动，尚无终态结论；此批不授予双Ledger、完整战役、SDK或生产资格。

## 2026-10-26 连环马自然胜利四进程代码准备

新增独立外部驱动，覆盖真实菜单选择连环马、付费训练中的保存退出、独立继续成军且21秒无重复、第二次保存退出、再继续完成教场及四目标自然胜利，最后独立菜单拒绝旧槽。保存退出由生产AppLifecycle完成；不调用Session替代Flow、不注入摆位/伤害/任务进度、不加速。Python AST、帮助入口、独立源码复核和f6ef当前20文件/生成身份预检通过，尚未编译或原生执行。当前Store原生批继续占用共享引擎，后续按文件故障→延迟写入交错→连环马顺序执行。自然失败必须另用保存退出、恢复失败、重启拒槽三个进程，相关实现另行推进；不以旧两进程设想缩减真实保存流程。[代码及使用说明](../qa/campaign_progress_recovery_20261026/tests/lianhuanma/README.md)。

## 2026-10-26 经典完整回归通过，后继存档协议开始原生验证

23c源码六进程回归`20261026_205941_49da5b83`完整443项通过：经营/交战/换波三次真实保存、三个独立进程同token恢复，正常1倍速/60Hz在1029.85模拟秒自然完成30波778敌，厅1500血；终局后两个独立进程均拒绝旧槽，CFG/奖励/记录保持。原始报告、worker、旧失败、运行README和宿主均保留，4张图留本机未新增人工目检。不授真实SDK、原版键鼠、性能或后继f6ef源码资格。[完整收据](../qa/campaign_progress_recovery_20261026/evidence/handoff_classic_20261026_205941/summary.json)。

11bf Store的新冻结`20261026_211212_dd3104df`导入exit0/错误0，实际身份f6ef；14项命名/布局模型通过，23进程原生文件故障开始执行。原生测试的控制ACK改为写闭唯一临时文件后用不覆盖hardlink发布，避免测试误读半份通知；生产、冻结和worker不变。运行结果以[独立状态](../qa/campaign_progress_recovery_20261026/store_protocol_candidate/VALIDATION.md)和新收据为准。首轮原生前5类通过，第6类由宿主275字符路径读取失败而停止；原件完整保留，不计删除故障覆盖。宿主现已补齐扩展路径与后置异常记录，16项只读/隔离复制probe通过且原现场SHA不变，新profile全23阶段重跑已启动。

## 2026-10-26 经典回归重跑与存档释放并发修复

经典首批 `20261026_204744_59a00e09` 新局真实保存39项通过，第二进程在QA身份的原始JSON字典比较处失败；原始源码/引擎身份前后通过且JSON值相同。外部驱动改为生产Codec的精确类型编码与JSON摘要双核对；旧证据保留，新批 `20261026_205941_49da5b83` 使用全新隔离profile重跑六阶段。未修改23c候选或游戏档案，目前三个保存阶段41/58/49共148项通过，完整回归结果待终态收据。

独立Store后继候选采用唯一cleanup/marker保留原所有权字节，避免正常释放中断后出现无归属空锁。静态复核发现首次重试CAS冲突遗漏释放自有活锁，原199c源码与清单已保留，11bf已修正该分支并另冻`20261026_211212_dd3104df`；24项源码和10项宿主静态检查通过，导入仍在等共享引擎。原生23进程文件故障与两进程交错分别验证，不据静态检查授予完整恢复。原版键鼠继续按用户选择暂停。[当前候选](../qa/campaign_progress_recovery_20261026/store_protocol_candidate/README.md)。

延迟写入交错工具另补4个文件，宿主AST/帮助入口及实际断点唯一性检查通过，尚未编译或原生执行；B使用真实Store+Receipt以隔离Store分支，双Ledger最终回读被另一活锁阻挡的行为保留待办。连环马自然终局的可复用普通策略、新断言及旧61阶段差异已整理为[下一片接线](../qa/campaign_progress_recovery_20261026/LIANHUANMA_NEXT.md)。

## 2026-10-26 战役奖励交接与重启读回修复

20文件独立候选增加gen2→CFG→同token本地Steam终局回读→gen3交接；旧生命周期与账本保留严格历史读取。实际扩展测试发现JSON数字类型导致结算凭据及账本拒绝读回，另复现旧progress重试后尾账被新局清空、权威撤销成就被启动合并重新推导。四脚本修订后另冻为`20261026_194542_27c8aea9`，导入、99项纯模型及两类逻辑回归（8项宿主、14项Receipt、27项Session）通过。原始失败、811旧源四脚本与实际worker均保留。

真实Store/Ledger的9案例/13阶段文件专项已完成178项worker断言，前后身份与pin通过。正常写入、显式v2升级、实际WRITE_OPEN/两种LOCK_RELEASE重试、闭合pending/已rename记录的独立进程恢复均符合预期；半pending与缺owner空目录仍拒绝自动恢复。原执行器类型/时序/收据重名失败保留，正常文件通过不授予完整恢复资格。同一新源另完成黄泥冈普通酒计自然终局和独立重启拒旧槽1386项（1333+53），精确核对ACKv2、Service未记账proof与四语实际UI；首轮旧驱动ACKv1失败已原样保留，再按新严格契约验证。新源没有继承811旧源135项训练或14文件源1364项资格；未采用到生产、未开放战役继续、未发布Steam。后续异常释放所有权和半pending协议缺口见[当前候选及证据](../qa/campaign_progress_recovery_20261026/handoff_candidate/README.md)。原版键鼠仍按用户选择暂停。

## 2026-10-26 战役context候选活动期验证

14文件事务候选独立冻结导入后，连环马普通付费训练、恢复成军、同token再存及第三进程21秒防重复共135项通过（35/57/43）。lifecycle现在实际绑定level4、内容版本、引擎和离线owner，固定继续槽代际1→2→2，正常训练20秒只产生一名新兵；正式源码未采用。黄泥冈新终局首轮在开场按钮完整可见断言停下，原失败保留；修复布局等待后，两进程1364项通过，正常酒计终局写入同token gen3与CFG，重启拒绝终态旧槽且进度/奖励无重复。下一版可靠Steam本地交接仍为独立实现草稿，未编译/运行；原版键鼠继续按用户选择暂停。[本批证据和范围](../qa/campaign_progress_recovery_20261026/README.md)。

## 2026-10-26 连环马自然训练与同槽跨进程接续

在未修改生产源码的冻结版本上新增外部三进程驱动，正常支付36金24木、预占2人口并训练20秒：训练中保存、独立进程恢复成军、保留原token同槽再存、第三进程继续21秒验证无重复。最终`20261026_175247_098b8c87`共100项通过（27/43/30）、源码/引擎/驱动前后身份一致；槽代际1→2→2，仅第一次进程发出一次训练命令。首轮headless纹理读取失败与第二轮普通JSON数值类型比较失败均保留；后继使用实际GL与已有无损Codec，没有放宽生产检查。[实现与原始证据](../qa/lianhuanma_resume_20261026/README.md)。

此专项只验证现有内部活动期生命周期，其文档仍为classic context；不授予战役context终局事务、全章节通关、Steam SDK或公开续玩资格。另已编写14文件战役事务重基候选，保留七车v2、contract3、完整结算目标与现有Esc；候选未修改生产、未编译、未运行，下一步另冻结验证。黄泥冈原版键鼠验收按用户选择暂缓，四批完整计划仍保留。

## 2026-10-26 黄泥冈七车十一担：实现及自动回归

七位好汉各自取回原车、推空车装货、按2/2/2/2/1/1/1担运出冈；保留死亡接力、强夺和提前撤离，八人全活仍为可选目标。四语运输与选择按钮已接入；黄泥冈内部profile、单位图及单位组件升级v2，旧三担档拒绝且原文件保留，公开战役续玩入口仍关闭。另修正窄窗底栏姓名溢出和鼠标停在提示框上时Esc未能暂停的问题。

最终冻结`20261026_162550_230a5af6`导入、导出通过；实际包内普通计时酒计路线1206项、九阶段专项1768项通过，前后源码及包身份一致，13张路线图与24张四语多尺寸UI图分别目检。最终强夺路线为自然三人伤亡、两车接力，七车十一担交付后真实提前撤离；不沿用旧候选的四人伤亡/三车接力记录。上述由编辑器加载实际编译PCK验证，不等于原版EXE键鼠通关。

原版EXE已实际启动并正常退出，来源检查通过；用户按Esc停止界面自动操作，并选择暂不恢复、先继续代码和文档，完整实操验收保留待办。本批实现与自动证据共108文件已提交并推送既定stable分支，远端回读`f5325c25e4c8a5c6b412ab8712d60d944f0c72a5`一致；main仍为`1598c7c0`，未发布Steam。批次整体尚未验收完成。原始失败、当前证据和后续验收入口见[本批QA记录](../qa/huangnigang_production_20261020/README.md)；源码提交后的交接文档修订另行同步。

## 2026-10-20 GitHub仓库入口整理

首页改为游戏入口与当前版本表，新增CHANGELOG、协作说明、docs/QA导航和仓库约定；问题模板更新Build示例、运行来源及原著依据。回读main/stable同源、无开放PR/Issue，15个历史Release/38个标签建索引并保留，AndroidLatest与SteamWindows区分。当前协作者无管理员权限，About建议字段已列明但未应用。运行代码/生产资源和Steam不变，详见[整理收据](../qa/github_organization_20261020/README.md)。

## 2026-10-20 全部待提交文件补交

按用户明确要求，将原107个待提交文件全部入库：81份已有资源的导入配置、26份公孙胜/杨林候选工具和预览源码。14份Python AST、4份JSON、JS语法、44条原图SHA及HTML/fixture绑定检查通过；候选未运行、未采用，不更新Steam。新增候选README和[入库清单](../qa/pending_source_sync_20261020/README.md)，原文件字节保持。提交后以Git状态和远端回读确认不再遗留未跟踪文件。

## 2026-10-20 冗余整理

六份入口文档原共16,405行，已先完整ZIP归档、逐文件解压读回并核对SHA-256，再将当前入口与历史记录分开。首页、总览、计划、源码设置和目录索引只保留各自职责；原批次日志、原图、依据与QA没有永久删除。缓存清理仅限有相同SHA保留副本的旧私有导入缓存，实际数量、保护后验与磁盘变化以[本批收据](../qa/storage_cleanup_20261020/README.md)为准。

## 2026-10-20 GitHub首页与主线收尾

48042d84补齐旧stable合并历史，ffa625de补齐交接，391f2cc6纠正首页README与总览/计划。main和stable内容一致，工作区为main；107个未跟踪文件保持本地，未混入生产或文档提交。当前提交以Git历史与远端回读为准。

## 2026-10-20 Steam人物与场景更新发布

Windows default Build26048429 / Manifest697009053566575953；[四语公告](https://steamcommunity.com/games/5088120/announcements/detail/669505296465397048)已公开。生产来源0083b47a，原生219、包内1169、身份各10和EXE十一场景通过；服务器、全新下载、客户端文件与库内启动分别核实。首个失败批保留，QA断言修正未改变生产人物数据。[更新文档](STEAM_UPDATE_20261019.md)、[发布收据](../qa/steam_release_20261019/README.md)。完整续玩、全流程真人与长期性能仍未完成。

## 当前开发与历史

剩余范围和次序见[项目总览](PROJECT_STATUS.md)、[开发计划](DEVELOPMENT_PLAN.md)，人物与剧情先核对百二十回本。逐批人物/场景/工具文档仍保留，不把候选生成或技术检查当玩家功能完成。

[历史全文与恢复说明](../qa/storage_cleanup_20261020/README.md)。归档含本次整理前全部4,850行日志，可按Git快照或本地ZIP查询和恢复。以后仅在本文件新增实际完成的批次摘要，运行命令放源码设置，证据细节放对应QA。

## 2026-10-26 旧测试工程去重归档

54 个旧人物测试快照共 312,191 个非缓存文件完整归档，逐内容读回与实际整批恢复通过后移除展开副本；扣除归档约减少 81.06 GiB，另有少量审计开销。267,159 个保护文件前后SHA一致，进行中的黄泥冈修改保留。未运行玩法验收或发布，详见[清理与恢复](../qa/storage_cleanup_20261026/README.md)。

## 2026-10-26 第二轮重复文件清理

三个旧快照删除 20,189 个有当前文件和Git原字节双重保留的副本，约 6.69 GiB；845个独有文件保留。48,261文件SHA及其余目录元数据后验通过，原开发修改未混入。同步更正两份已由用户另行删除的归档状态，详见[本批记录](../qa/storage_cleanup_20261026_round2/README.md)。

### 2026-11-16 高俅三批任务提示

高俅三次出击的任务正文按战局更新，并显示下一批倒计时。火攻失败后转回常规舰队提示，座船停航后提醒击退余部。22 项定向检查通过，50.75 秒，退出 0，错误 0。[高俅阶段提示验证](../qa/campaign_flagship_escort_20261116/README.md#三批阶段提示)
