# 源码设置与换机

## 2026-12-15 Windows 启动和结算回归

在 D 盘用已导出的 EXE、PCK 与三个 DLL 运行下列命令。输出目录须为新路径。脚本在隔离桌面和独立存档中模拟 Steam 云读写，进入黄泥冈战斗，分别触发胜利、战败和安装校验失效。单独运行无头启动无法覆盖账号绑定和云档合并。详见[检查记录](../qa/windows_transactions_20261215/README.md)。

```powershell
python tools/run_windows_save_compatibility.py --transactions .godot/steam_candidates/20261215_200842_e8dc0c69/windows --output D:/CodexTemp/lsh_transactions_rerun
```

## 首次参与和日常同步

首次克隆参照[轻量检出与启动](../CONTRIBUTING.md#2-在-windows-获取源码)，可跳过大部分历史 QA。多人协作使用短期分支，日常 PR 选 `codex/sync-20260905-stable`。已有维护工作区沿用[换机与 Git 同步](#换机与-git-同步)流程。检查命令见[模块与验证入口](../CONTRIBUTING.md#4-找到代码和验证入口)，平台发布另按[仓库约定](GITHUB_REPOSITORY.md)处理。

## 2026-12-15 Steam 正式版 27404859

Windows 发布源码为 [51cf0db8](https://github.com/winterzh/Liangshan-Heroes/commit/51cf0db847e02c87f02296e7769fdf1e2e3c205a)（冻结候选 `.godot/steam_candidates/20261215_153346_eda59407`，原生 QA `.godot/steam_integration_qa/20261215_152925_ff40d104`），上传 Windows Depot `5088121` 清单 `7219063074003571579` 并上线 `default`。[发布收据](../qa/steam_release_20261215/release_27404859.json)记录全部 7 文件哈希、服务端干净下载校验、四语公告与存档内容/拆包标识，对应标识已登记至 `scripts/run_campaign_save_version.gd`。

## 2026-12-15 四向五态精灵 `60/68`、成就 Mipmap 与独立隔离回归复验

本批在 `codex/sync-20260905-stable`（`731be7bc` → `4504dfe0`）新增 23 个单位的完整五态四向精灵与 `.png.import`（累计 `60/68`），开启 60 枚成就徽章与公孙胜肖像 Mipmap，并升级图鉴四向转台与全八幕四向预载。拉取源码后运行以下门禁与隔离回归可完整复验：
- 清单/门禁：`python -X utf8 tools/verify_save_origin_registry.py`、`python -X utf8 tools/verify_audio_provenance.py`、`python -X utf8 tools/build_steam_candidate.py --audit-inventory`（当前 `staged_runtime_files=7325`，53 处 `.gdignore` `0` 泄露）。
- 回归脚本：`combat_controls_regression_qa.gd`（95/95）、`campaign_controls_regression_qa.gd`（36/36）、`gao_capture_test.gd`（19/19）无头复跑时，**每套脚本须使用各自全新的 `D:/CodexTemp/<新目录>` 私有 `APPDATA`/`LSH_CONTINUE_FLOW_PROFILE`**；切勿多个脚本共用或复用含旧 `continue/v1` 残留的目录，否则会触发 `STARTUP_PENDING_SCOPE_CHANGED` 假失败或因 `_run()` 提前异常中断导致无头 Godot 不退出。
- 经用户 2026-12-15 指示已快进同步至 `main`；当前线上 Steam Build 仍为 `27375730`，未重新打包上传，后续日常开发继续使用 `codex/sync-20260905-stable`。

## 2026-12-14 全量美术补全资产复验

本批在 `codex/sync-20260905-stable` 新增 `assets/characters/unit_portraits_20261214/`（11 枚 `512×512` 头像）、`assets/ui/skills_v2/`（+100 枚 `256×256` RGBA 技能圆徽）并升级 `assets/fx_ability_projectiles.png` / `assets/fx_ability_impacts.png`（`1024×1024` RGBA 4×4）。所有 `.png.import` 均已由 Godot 4.6.3 `--headless --import` 生成并随仓提交，拉取源码后直接运行 `python tools/build_steam_candidate.py --audit-inventory` 与 Godot 4.6.3 即可验证零缺失加载（线上 Steam Build 仍保持 `27375730`，未重新出包上传）。

## 2026-12-14 Steam 正式版 27375730

Windows 发布源码为 [bcfb0513](https://github.com/winterzh/Liangshan-Heroes/commit/bcfb0513ac911aaf3cd402fe316a345b8dab1e77)。下方实战计时中的同一冻结成品已上传。使用原 ZIP 内七个文件，保留两份许可文本。[发布收据](../qa/steam_release_20261214/release_27375730.json)含文件哈希、存档内容标识和 Windows 拆包标识。后续内容变更前，用本次正式版的真实测试档复核战役和经典驻守兼容性。

## 2026-12-14 Windows 实战计时

本地成品 `.godot/steam_candidates/20261214_155343_28bc7363/windows`，PCK SHA-256 为 `91bd530236510032f2977b5eff5091b98e22ad92a99de2db70b23e0ba937963e`。启动、显示与操作设置不变。用 `tools/run_windows_campaign_entries.py --play-seconds 20` 配合成品清单和新目录检查八幕及经典驻守，完整命令、返回码和限制见[实战记录](WINDOWS_PLAY_60_20261214.md)。

## 2026-12-14 Windows 单位绘制候选（上一版）

历史成品目录为 `.godot/steam_candidates/20261214_105154_304bda44/windows`，PCK 的 SHA-256 为 `93c8ed2b9ed97eed7214cfcdf459abfdc710865ca251f07f29dad91ade3e67b7`。正常启动方式与画质设置不变。构建时可给 `tools/build_steam_candidate.py` 增加 `--wait-for-engine 秒数`，默认不等待。两包画面对照及旧版重建限制见[密集交战复测](WINDOWS_UNIT_PERFORMANCE_20261214.md)。

## 2026-12-14 Windows 图集候选（上版）

该版原载荷已不可用，历史目录为 `.godot/steam_candidates/20261214_064435_066165db/windows`，PCK 的 SHA-256 为 `c166c0415b961643f92ee76d3dc2305263b5fa5ce31e49a9e62dea194c369863`。正常运行沿用原显示配置。Windows Steam 私有构建新增 18 张 BC7 战斗图，保持原多级纹理和逻辑尺寸，八张可跨局复用。主工程直接运行无法覆盖成品压缩和复用路径。用 `tools/run_windows_atlas_comparison.py` 对比两份 Windows Split 包，环境、参数和验收条件见[性能复测](WINDOWS_PERFORMANCE_20261214.md)。

## 2026-12-14 Windows 八幕候选（性能修复前）

当时核验目录为 `.godot/steam_candidates/20261213_211652_d6cb60cf/windows`，PCK 的 SHA-256 为 `36a464a00d29b988a3ebd97d9819081c0e7a5a8c308a10a98c63e635ea509bb2`。仅本机生成，未随源码上传。测试运行独立桌面和隔离档，未调用真实 Steam。生产文件以 a238d248 为准。最终提交仅调整试炼验收等待和整理报告。

[验收记录](WINDOWS_CAMPAIGN_ACCEPTANCE_20261214.md)中列出测试范围和当时的存放位置。完整界面套件使用 `tools/run_windows_ui_acceptance.py` 配合 `--kind briefing --kind hints --kind hints_expanded --kind transition --kind trial`，各次都指定 `--bundles` 与新的 `--output`。试炼侦报仅观察游戏自然刷新，最多 500 毫秒，再检查坐标与选路。三版旧档使用 `tools/run_windows_save_compatibility.py`。模拟云端另由 `tools/run_campaign_cloud_logic_qa.py` 在禁用 Steam 的隔离环境执行。

## 2026-12-13 Windows 出征检查

源码用 `python tools/run_campaign_sorties_qa.py --output D:/CodexTemp/LSH_SortieNew --case timed_level8 --case retry_support`。每次用新目录。冻结包用 `python tools/run_windows_campaign_entries.py --bundles <本机清单> --output D:/CodexTemp/LSH_EntryNew`。沿用跨版读档的 bundles.json 格式，candidate 内按文件校验字节数与 SHA-256。单跑一场可加 `--label timed_level5_1`。完整执行覆盖八幕和两种模式，附截图、日志、采样序列与原始报告哈希。使用隔离桌面与独立用户目录，禁止连接正式档案。

## 2026-12-13 终幕与演出

`python -X utf8 tools/run_campaign_sorties_qa.py --output D:/CodexTemp/lsh_coda --case gao_orders --case gao_assault --case gao_story --case endings --case all_options`。首次运行使用空闲目录名。第一项为动作、战损和结算边界，随后两项从开局下令。末两项检查八语聚义录、尾声与全部战术选项。恢复后单独验证主动收兵、一键押送、清除末批敌军和重复提交。此组在存读档前后布置临界场景，完整打法另以实战用例核对。

跨进程用例为 `gao_boat`、`gao_shore`、`gao_escort`、`gao_interrupted`、`gao_hall`、`gao_ambush`、`gao_relief`、`gao_flanks`、`gao_fire`。导出包的界面探针用 `tools/run_windows_ui_acceptance.py`，选 `--locale zh_CN --kind endings --kind all_options` 可在单次启动的探针内部轮换八语。

## 2026-12-13 连环马与大名府专项验证

使用未占用的隔离目录运行 `python -X utf8 tools/run_campaign_sorties_qa.py --output D:/CodexTemp/lsh_maneuvers --case lhm_orders --case dm_orders --case lhm_defend --case lhm_raid --case dm_signal --case dm_assault`。前两项通过已解锁记录与定点布置对照支援效果。后四项由脚本下令，经过经营和战斗检验胜负。

跨进程读档的用例名为 `hooks_north`、`hooks_south`、`hooks_supply`、`city_fire`、`city_escape`、`city_scout`、`city_wounded`、`city_wu` 和 `city_rear`。按相同格式逐项添加。不同运行批次需要新输出目录。

## 2026-12-13 前三幕专项

在 Windows 开发目录运行 `python -X utf8 tools/run_campaign_sorties_qa.py --output D:/CodexTemp/lsh_early_check --case forest_all --case convoy_all --case convoy_relay --case convoy_boundaries --case duel_all`。输出选未用目录。用 `--case all_options` 逐项检查每种界面语言下已开放的支援选项和按键提示。另可按同样格式指定 `pine_wait`、`pine_escort`、`wine_check`、`wine_last`、`wine_relay`、`wu_road`、`wu_duel`、`jiang_rally`、`jiang_cover`、`zhu_lin` 检查保存退出和重启续玩。运行中保持生产目录内容不变，测试程序串行启动隔离进程。

野猪林以 `level6_yezhulin.gd` 为准，黄泥冈与快活林为 `level1_huangnigang_short.gd` 和 `level7_kuaihuolin_short.gd`。沿用旧档的角色字段名，第一幕西口的新敌人是无名眼线。详见[场景表](CAMPAIGN_ROUTES_20261213.md)。

## 2026-12-13 江州与祝家庄实战、读档检查

取已完成导入的 Godot 4.6.3 开发工程，将本机可执行文件路径填入被忽略的 `godot.local.txt`。在工程根运行 `python tools/run_campaign_sorties_qa.py --output D:/CodexTemp/<新目录> --case link_direct --case link_story`。脚本创建私有 Windows 桌面与测试存档，关闭 Steam，逐个启动引擎。江州的自动救援使用普通难度、固定种子 5088120 和正常交战指令。战斗自动化可以读取完整战况，不等同于真人体验。

- `support` 在 1280×720 下轮换八语检查简报、焦点和改选。`retry_support` 以江州旧胜局作前置，模拟前营失守，检查取消、长按、直接重打、降难、调整和偏好落盘。
- `play_south` 在南巷清路后直接发登船指令，`play_south_meet` 从同一位置改派白龙庙再登船。两项均核对过庙、胜局标题和支援资格。`link_direct`、`link_story` 从零开始，走真实结算、下一幕、回车出征，观察简报和布阵，窗口为 1440×900。
- `zhu_idle` 只观察待命；`zhu_north`、`zhu_south` 让三种部署分别按相同命令进攻同一目标。将实际开局记录封存后才设置佯攻、离队和破门边界。`zhu_camp`、`zhu_inside`、`zhu_quiet` 分别经南营转正门、北矿佯攻后开偏门、北矿不佯攻开偏门。独立测试的江州前置记录只写入空白隔离目录。不得将前置记录和破门边界操作当作自然过关。
- `jiang_before`、`jiang_met`、`jiang_dock`、`jiang_wounded`、`zhu_pre`、`zhu_cover`、`zhu_scout`、`zhu_return`、`zhu_prison` 走暂停菜单存档后另起进程。只在写入前构造对应节点，读回时不再写入前置战果。对比跨进程恢复前后的时钟、经济、单位、任务和随机序列。若使用外部测试目录，保存与恢复之间保持工程输入不变。
- 恢复失败时查 `matrix.json`、各阶段 `game.log` 及 `report.json`。判定以当轮收据为准，存在入口不代表已测通过。源工程需核对全部输入文件，其加载时间不作为成品性能指标。

## 2026-12-13 旧档战果与模拟云档

Windows 本机使用 Godot 4.6.3。运行 `python tools/run_campaign_tactics_qa.py --output D:/CodexTemp/<新目录>`。另加 `--seeds D:/CodexTemp/lsh_chapters_1213` 时用第 0 批的三份私有胜局，先校验原件 SHA-256 再复制到不同测试目录，并核对原件和副本未变。未提供样本时仅运行通用测试，不能算旧档复验。

模拟云档在独立进程中令 `STEAM_DISABLED=1`，把 APPDATA、LOCALAPPDATA、TEMP、TMP、XDG_DATA_HOME、XDG_CONFIG_HOME 分别指向私有空目录，再运行 `python tools/run_campaign_cloud_logic_qa.py --godot <引擎路径> --out D:/CodexTemp/<新目录>`。可加 `--suite cloud` 或 `--suite presence` 单独复验。用完整脚本、场景、配置和必要美术核对逻辑。完整素材可用 `tools/run_steam_cloud_presence_qa.py`。逐项核对输出 JSON、日志、源码漂移和退出码，不混用不同测试的整批状态。假服务不含真实帐号或 SDK。

## 2026-12-13 江州撤离与跨幕对照

使用 [第 0 批基线](../qa/campaign_routes_20261213/baseline.json) 记录的旧包和本机哈希清单。先按下方旧包复跑流程校验包文件，避免与其他引擎并行。运行 `python tools/run_windows_ui_acceptance.py --bundles <清单> --output D:/CodexTemp/<新批次> --locale zh_CN --kind before_direct --kind before_meeting` 复现旧包在两种路线共用标题和过场的问题。修订包使用 `--kind route_direct --kind route_meeting`。每条路线内部切换八语，结算后通过舆图实际打开聚义录。用例通过关卡接口解缚、把人物放到指定节点，真实检查会合、登船、离岸、进度落盘和下幕部署。超时分支使用已过期的加载期限。

源码验收在独立 Windows 桌面通过临时场景挂载 `res://tools/windows_ui_acceptance_probe.gd`，启动参数 `--rendering-method forward_plus --rendering-driver vulkan --resolution 1280x720 --max-fps 90`。每个测试必须使用全新的私有 APPDATA、LOCALAPPDATA、TEMP、TMP、XDG_DATA_HOME 和 XDG_CONFIG_HOME，设置 STEAM_DISABLED=1、CONTENT_UPDATE_NO_AUTO=1、LSH_CONTINUE_FLOW_QA=1、LSH_CONTINUE_FLOW_PROFILE 指向私有目录，APPDATA 为其 appdata 子目录。配置 LSH_ACCEPT_REPORT、LSH_ACCEPT_STAGE、LSH_SAVE_VARIANT=zh_CN。工具不切换系统桌面，模拟输入只发往测试自身。

自动交战用相同的独立环境，`JZ_ROUTE=direct` 或 `story`，RTS_TEST_OUT 指向新批次目录。以 `--headless --fixed-fps 60 --script res://tools/jiangzhou_rts_play.gd -- --offline-playtest` 启动。脚本等候启动检查，种子 5088120，真实扣费补兵并对战。测试须用隔离档验证实际结算，不能用禁止写盘的模拟交易代替。

## 2026-12-12 当前包性能证据与亲手试玩入口

[本包性能验收与保留观察项](../qa/battle_entry_timing_20261116/windows_frozen_performance_20261212.json)固定当前包五文件指纹及本机 D:/CodexTemp/lsh_perf_current_1212 下的 soak.py / soak_driver.gd、baseline.py / baseline_probe.gd、pressure_diagnostic.py / pressure_cpu_probe.gd 和原始报告。旧 D3-B 的载荷、临时脚本或成绩不能替代本批。复跑需把对应脚本及 bundles.json 复制到全新私有目录，重新核对候选五文件，保持空闲引擎槽与至少 5 GiB 空闲内存；顺序运行，不与其他 Godot 并行，不切换桌面。soak.py 固定 600 秒并轮询其他引擎；基线每幕/每轮独立进程，完整结果与帧时结论分别查看。

本机一键入口为 D:/CodexTemp/lsh_perf_current_1212/试玩当前候选.lnk，指向同目录 play_candidate.pyw。它先核验固定包哈希，使用独立 human_play 用户目录和 --offline-playtest / STEAM_DISABLED=1；不复制大包、不更改真实玩家目录。python play_candidate.pyw --check 仅做预检，不启动游戏；真正启动仅由用户点击入口。用户已回复暂时没空，亲手冷跑保持未完成，不能把入口预检记为试玩通过。

## 2026-12-12 当前候选旧档与试炼重开复跑入口

[本包旧档、状态与重开验收](../qa/battle_entry_timing_20261116/windows_frozen_state_20261212.json)记录当前 f5b1e82d… 候选的 44 阶段/680 项三版旧档闭环与组件 221+121+23 项。Windows 复跑使用 python tools/run_windows_save_compatibility.py --bundles <本机固定哈希清单> --output D:/CodexTemp/<全新批次>，可重复提供 --chain 27310426:level6:opening 选择单链。清单顶层固定 candidate、27310426、27290244、27252273，每项 directory 指向真实包目录，files 记录五个核心二进制的 bytes/sha256；仅引用已验证且受保护的旧包，不从不明来源补档。

工具核验前后包哈希，在不切换前台的独立 Windows 桌面启动；私有配置与测试存档只保留本机，按钮调用真实回调。每个成功阶段需报告及日志；合并批次时逐项核对报告 SHA、探针 SHA、包身份与完整链，不能把失败批次整体标为通过。组件测试继续使用 campaign_level_state_qa.gd / campaign_mission_state_qa.gd 的私有目录边界，本轮报告含 221、121、23 项。它们不代替实机整局或 Steam 云同步验收。

试炼复跑使用 python tools/run_windows_trial_replay.py --bundles <同一清单> --output D:/CodexTemp/<全新批次>。工具顺序跑默认和 60 波/随机/困难两套隔离设置，通过游戏内指针事件走“失败→重打、胜利→主菜单→重进”，8 语胜败页面逐项检查；原生桌面/进程清理复用 run_windows_save_compatibility.py。胜败为注入夹具，不能计作自然通关。输出的报告、probe.gd、日志和图片只留本机，公开 QA 收据记录其指纹。

## 2026-12-12 当前冻结包与复跑入口

当前候选目录 .godot/steam_candidates/20261212_211556_bb3611c9/windows，PCK SHA-256 为 f5b1e82da649f30c9b0d7222dd8641145bd5e33ae575af5e404ee715c2bbd5b8，运行时身份 d8c7d70dc1f02445c5d38011e0374a6d5a7316f05baec9640de6206e79605241。[提示布局与本包八语验收](../qa/battle_entry_timing_20261116/windows_hint_layout_20261212.json)保留完整构建收据和本机验收路径；后续先核对五个核心文件哈希。

标准离线流程仍用 tools/run_steam_integration_qa.py --native --run，再传入 tools/build_steam_candidate.py --qa-run <成功批次> --split-pck --run。此次 QA 为 .godot/steam_integration_qa/20261212_211314_1933b891，225 项通过；新包 1756 项与身份 10+10 项通过。均需空闲引擎槽、隔离用户目录和 STEAM_DISABLED=1。

UI 复跑：python tools/run_windows_ui_acceptance.py --bundles <本机固定哈希清单> --output D:/CodexTemp/<全新批次>；支持重复 --locale en 和 --kind hints，kind 可选 briefing/hints/hints_expanded/trial/transition。清单的 candidate.directory 与五个 files 的 bytes/sha256 必须指向上面的包。工具顺序创建独立 Windows 桌面，只向本测试进程注入 Godot 输入事件，不调用 SwitchDesktop；前后核验包哈希，每组保留 probe.gd、报告、日志及截图。首次提示须检查逐帧高度和按钮可达性，不能只检查文字有没有溢出。

32 组主矩阵通过不等于完整 A2。两兵营和跨幕结算使用明确的测试夹具；它们不代表自然经济流程、通关、难度平衡或真人冷跑。136 张截图中直接审阅 64 张代表画面；目标栏展开已完成[展开目标栏补测](../qa/battle_entry_timing_20261116/windows_expanded_hint_20261212.json)的简中 78 项/4 图，其余 7 语待引擎空闲后以 --kind hints_expanded --locale <语言> 在全新私有目录补跑；不可把不完整 matrix 标为通过。其他分辨率尚未覆盖。原 b0d601b5 测试记录保留为历史证据；当前新包旧档、组件、试炼重开和性能机器检查已完成本页上方复验；亲手冷跑暂缓，偶发加载/压力长帧仍保留观察。

## 2026-12-12 试炼结算复核方式

沿用侦报专项的 Windows 包（源码提交 1199163f），以独立桌面和用户目录运行，设置 STEAM_DISABLED=1。通过真实菜单和指针事件进入试炼，测试探针调用 Battle._end(false/true, "") 构造胜败结算，再操作重开、返回菜单和重新出征。默认偏好与隔离的 60 波/随机/困难偏好分别核验，后者不得写入玩家目录。

[Windows 试炼重开核验](../qa/battle_entry_timing_20261116/windows_trial_replay_20261212.json)记录完整包哈希、探针和原始日志路径及其 SHA-256。外部测试入口与隔离用户目录不属于生产包。注入结算仅用于流程检查，不作为战斗平衡、自然通关或真实奖励证明。

## 2026-12-12 Windows 侦报回归

- 使用工程指定的 Godot 4.6.3 与独立用户目录，设置 `STEAM_DISABLED=1`、`LSH_TRIAL_QA=1`，运行 `--headless --path <工程目录> --script res://tools/trial_forecast_qa.gd`。通过标志为 `TRIAL_SCOUT_PASS`。检查 8 波各路总数、投石车、改表隔离和经典建议面板的首次布局。
- `scripts/defense_wave_forecast.gd.uid` 和 `scripts/trial_challenges.gd.uid` 纳入版本管理并固定 LF。这两份资源标识参与包内源码指纹计算，沿用本次已验包的字节。未变更存档字段或 Steam 分类。
- [Windows 侦报验收](../qa/battle_entry_timing_20261116/windows_trial_scouting_20261212.json)记录独立桌面实测和包指纹。试炼缩短等待验证实际出兵，经典 30 波另用隔离 QA 旧档检查续玩。

## 2026-12-12 Windows 试炼开局复测

用 `Windows Steam Split` 离线包和独立用户目录，禁用 Steam。进入「驻守战 → 双滩告急」，结束军令后对照顶栏与右下提示，检查 60 秒、鸭嘴滩、双击选同类和右键调防。经典 30 波需继续两页旁白，应显示 120 秒。17 秒双路为隔离注入的回归用例。

原 D3-A 包未在原路径找到。改动前重建包与其源码身份相同，PCK 哈希不同。修正包源码指纹 `660f18e392918ea10bd903a4d44e700ec9da6b924aeb648fc3693511d6abf0b5`，PCK SHA-256 `25064fb5e2a2ad7afdc1f26119a0aed43926b87e7208cef80427aaf4f7a427d1`。完整对照见[Windows 专项复测](../qa/battle_entry_timing_20261116/windows_twin_shoals_opening_20261212.json)。

## 2026-12-12 D3-A / D3-B 冻结候选、长测基线与运行期存储边界

- **冻结候选指纹**（生产源提交 `d50fe4fbf3ae0d7de0627c3e4f2dce294a323d6d`，未合并 `main`、未上传 Steam）：`content_version`: `source-v1:fd9a57b4d72da3f5e71695aad4946ae522fc96c04cb25e07f8e175144d70e56e`，`split_engine_sha256`: `c5c2f882c30c5f29d6a37d7d0aedf7933e18d42304e19fd57abb42dfff5ed60a`，`LiangshanHeroes.pck` `1,384,871,140` B（SHA-256 `2fc960710e61c687c42ca71f51d1cb5ac1ba9c3dc95e393f0b4613430ca654f6`，53 处 `.gdignore` 0 泄露，选择性缓存预置跳过 110 份无引用旧文件）。
- **验证收据**：[D3-A 跨版本与包内 8 语验收](../qa/battle_entry_timing_20261116/windows_candidate_acceptance_d3a_20261212.json)（44/44 跨版本闭环 + 27/27 包内 8 语 + `1,756/1,756` 包内探针）、[D3-B 独占 600 秒 Vulkan 长测与基线](../qa/battle_entry_timing_20261116/windows_vulkan_soak_d3b_20261212.json)（`604.78s` / `98` 次切换 / `max P95=6.91ms` / `max P99=9.25ms` / 5 幕冷出征 `<0.59s` / 218 单位均值 `9.65–12.41ms`）。
- **新增运行期轻偏好与音频边界**：`scripts/battle_hint_policy.gd` 仅读写独立 `user://battle_hints.cfg`（可通过设置页「恢复操作提示」重置），不改动 `Battle` / `LevelState` / `MissionState` / `HUDState` / `Settings.cloud_text()` 结构；`scripts/battle_audio_presenter.gd` 读取 `assets/audio/manifest.json`（正式商业音频当前为 `pending_external_supply`，缺失时自动安全回退程序合成）。

## 2026-12-11 D2-A：音频授权与清单校验入口

入库或打包前运行 `py -3 -X utf8 -B tools/verify_audio_provenance.py` 校验 `assets/audio/manifest.json` 授权字段、文件 SHA-256、Godot `.import` 侧车及 45 MiB 总预算；规则详见 [AUDIO_PROVENANCE.md](AUDIO_PROVENANCE.md)，配套单测为 `py -3 -X utf8 -B tools/test_audio_provenance.py`。

## 2026-12-11 D0-D：Steam 候选构建自检与稀疏检出兼容入口

运行 `py -3 -X utf8 -B tools/build_steam_candidate.py --audit-inventory` 可只读核对动态 `.gdignore` 过滤、零泄露状态、`build_identity` 契约来源（稀疏检出自动校验并缓存至 `.godot/identity_contract_cache/`，不依赖任何外部临时目录）与分类/`>10 MiB` 体积账单；配套单测为 `py -3 -X utf8 -B tools/test_build_steam_candidate.py`。

## 2026-12-11 D0-A：发版前存档来源防漏检入口

发版前运行 `py -3 -X utf8 -B tools/verify_save_origin_registry.py` 可在完整或 sparse-checkout 仓库中核对全部 `windows_steam_release_*.json` 的 `content_version` 与 `split_engine_sha256` 均已双处登记入 `scripts/run_campaign_save_version.gd`（`APPROVED_WINDOWS_ORIGINS` 与 `classic_from_release`）。

## 2026-12-11 Windows Steam 正式版（Build 27310426）

Steam Windows `default` 正式版为 Build `27310426`（Windows Depot `5088121`，清单 `2202650356560569256`，生产源码 `75ad8ab3eb7bb37d17087eeaa948bf9fc59e5c28`，回滚基线 Build `27290244`）。内容身份 `content_version`: `source-v1:d40fc83a70f18b5a591a9b0c3b0244c978c1d732f952a1edfea627bce3a57059`，`split_engine_sha256`: `b05f6acb096198bbdff05ab806c183fa3f02a55dece7ddfb2688e566bb719438`（`LiangshanHeroes.exe` `104,886,784` B、`LiangshanHeroes.pck` `1,384,772,784` B SHA-256 `d1dacf8453e4bc6d1c8d63180ccc3945d3bb85a1bded3de8f096086f3cb1ecec`）。已完成 SteamCMD 权威回读、干净下载 7/7 文件核对、下载版隔离启动短测与四语公告公开回读。 [Steam 补丁说明](https://store.steampowered.com/news/app/5088120/view/737064457493021364) [正式版收据](../qa/battle_entry_timing_20261116/windows_steam_release_27310426.json)

## 2026-12-11 第三幕立即出征复测（已暂停）

复测使用同一 Windows 候选包，在隔离桌面为每次运行创建独立用户目录。简报出现即出征，跳过开场对话，选中武松并右键可达地面。分别记录右键派发与武松实际位移达到 8 个世界坐标单位的时点。候选包指纹、逐次打点和未完成样本见验收记录。 [查看四次实测](../qa/battle_entry_timing_20261116/windows_kuaihuolin_immediate_sortie_20261211.json)

## 2026-12-11 Windows 快活林自选酒势

在隔离 Windows 桌面和用户目录启动导出包。从主菜单进入第三幕，展开任务清单后左键第二家定位，再右键派武松到店。用于复验的正式版路途档由 Build 27290244 的暂停菜单保存；候选包从主菜单继续该档，并用另一独立进程读取候选包自己写出的缓酒途中档。界面切换八种语言，另用正式版决斗档复核破招。 [Windows 试玩及旧档记录](../qa/battle_entry_timing_20261116/windows_kuaihuolin_wine_choice_20261211.json)

## 2026-12-11 Windows 快活林战前简报

快活林简报复用驻守战已有的逐帧场景贴图校验。用正常写设置的离线 Windows 导出包分别测进入简报即出征，以及阅读 1.2 秒后出征；每个样本在独立进程和独立用户目录中运行。单独观察战场与 HUD 就绪、单位绘制通知和首次画面提交，分开记录阅读期间与加载期间的最长帧间隔。 [Windows 验收与计时](../qa/battle_entry_timing_20261116/windows_kuaihuolin_briefing_preview_20261211.json)

## 2026-12-11 Windows 快活林出征载入

第三幕沿用 Windows 出征流程的后台贴图请求，使用本关已有的美术路由解析六块摊位招牌、四处酒望、主酒楼、酒旗及路面。用独立档案在 1280×720 Vulkan 下交替启动新旧包，保留正常设置写入。计时从游戏窗口实际收取出征输入开始，最后用右键指令及武松的位置变化确认能操作。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_kuaihuolin_sortie_20261211.json)

## 2026-12-11 Windows 战役出征反馈与首条指令

计时使用 Windows Vulkan 1280×720、独立桌面与独立本地档案。保留真实设置写盘，清除 CAMPAIGN_QA；每个样本重新启动游戏，交替运行新旧包。分别从按钮松开计到简报可操作、提示首次绘制、战场首帧和第一条实际移动指令。复测时按 Campaign.STORY_ORDER 映射幕次。第三幕是 level7，第五幕是 level3。 [Windows 分幕计时与验收](../qa/battle_entry_timing_20261116/windows_story_sortie_feedback_20261211.json)

## 2026-12-11 Windows 启动校验与退出

并行测试同一 Windows 包时，先为全部实例准备好 EXE、PCK 与依赖的硬链接，再启动游戏。轮询可进入菜单状态时也要检查 ContinueFlow 的 ERROR 阶段并记录 last_result.code。校验期间新增硬链接会改变 NTFS 文件元数据，实测能触发包已变更的重启提示。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_startup_identity_wait_20261211.json)

## 2026-12-11 Windows 驻守战模式入口

Windows 驻守战使用容器随可用宽度排列设置和开战选项。复验使用隔离 Windows 桌面，通过实际菜单按键和鼠标事件检查八语界面、窄窗换行、出征和旧档续玩。截图取自 1280×720 的 Windows 导出包。 [验收记录](../qa/battle_entry_timing_20261116/windows_defense_picker_layout_20261211.json)

## 2026-12-11 Windows 八幕舆图首次打开

Windows 候选构建脚本在私有导出工程中将六张地图头像设为原始像素存储，沿用原分辨率和各自的 mipmap 设置。导入后与导出后均验证六份载荷；游戏运行时读取原头像路径。新旧包中六张原画及其所有 mip 层像素哈希逐项一致。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_campaign_map_portraits_20261211.json)

## 2026-12-11 Windows 小地图首帧与战役入口计时

本轮使用 Windows 导出包、隔离桌面和独立离线目录做八组交替测试。复验覆盖出征取消后重进、第三幕《醉打蒋门神》普通加载、小地图集结、空闲工人与正式版第五幕《三打祝家庄》旧档。收据包含两个 PCK 的 SHA-256、绘制时间和旧档摘要。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_minimap_entry_palette_20261211.json)

## 2026-12-11 Windows《三打祝家庄》出征长帧

《三打祝家庄》接入现有 Windows 地图准备流程。使用发布导出包、独立玩家目录及隔离桌面，经舆图和简报进入。保存了四组交替冷进程样本、地图一致性、取消重试和正式版中途档续玩记录。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_zhujiazhuang_sortie_20261211.json)

## 2026-12-11 Windows 工人交货后执行追加命令

采集交货与施工收尾复用行动队列的有效目标检查。使用现有采集和移动指令记录保存执行顺序。回归脚本 tools/rts_foundation_regression_qa.gd 覆盖同类满载、交货转移动和资源耗尽。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_worker_gather_queue_20261211.json)

## 2026-12-11 Windows 战役选关与聚义录翻页

卡片总览沿用已创建的舆图，卡片取得焦点时更新章回。聚义录打开期间，仅卷内控件接收键盘焦点。使用独立 Windows 桌面、1280×720 Vulkan 导出包和隔离存档复验。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_campaign_chapter_navigation_20261211.json)

## 2026-12-11 Windows 闲置工人批量派工

闲置人数、逐人定位和全选共用工人可派遣条件。轮询沿战场单位列表推进。Windows 资源栏提示使用当前绑定键，运行时切换语言和改键均会刷新。原存档沿用既有整数游标。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_idle_worker_selection_20261211.json)

## 2026-12-11 Windows 小地图集结旗与新工人去向

小地图资源拾取使用与绘制一致的 3×3 标记和探索状态。主视野继续按资源图像命中区判定，两条路径共用后续命令处理。工人读取原有建筑集结字段，已指定的资源采尽时只在已探索的安全资源中寻找同类。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_minimap_rally_20261211.json)

## 2026-12-11 Windows 双击兵营与编队补兵

建筑的单击和双击共用最近己方建筑的拾取半径。Windows 双击已完工建筑按种类、所属阵营、施工状态和当前屏幕范围筛选。控制组仍使用原存档字段，Shift 并入时反馈实际增加的成员数。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_barracks_double_click_20261211.json)

## 2026-12-11 Windows 主菜单键盘操作与一键续玩

Windows 主菜单在启动恢复结束、存档摘要就绪后选择首项。焦点随已验证的续玩按钮排序，有损坏的档位仍可进「检查战斗存档」。「更多」面板复用现有焦点范围，成就、工坊和设置关闭后回到原控件。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_main_menu_keyboard_20261211.json)

## 2026-12-11 Windows 自定义列表逐级返回

Windows 的自定义据守和关卡列表沿用模式选择器的焦点管理。打开后键盘选中第一个文件，空列表选中返回按钮。关闭列表恢复原入口焦点，取消加载恢复到选中的文件。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_custom_picker_return_20261211.json)

## 2026-12-11 Windows《大闹野猪林》进场长帧

Windows 野猪林出征复用《智取生辰纲》的共用地表装饰图集预读。已准备的地图由既有加载请求持有，取消后释放，跨次出征继续用独立请求。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_yezhulin_entry_split_20261211.json)

## 2026-12-11 Windows 多兵营训练与分派

普通训练按预计剩余生产时间选择同类建筑，队列分派和批量训练继续使用 现有训练校验与付费流程。Shift 由 Windows 键鼠传入，每座可用建筑分别下单，存档继续采用原来各建筑自己的生产队列。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_group_training_20261211.json)

## 2026-12-11 Windows 取消施工与防误拆

Windows 取消施工通过已选工地的命令卡或现有 Delete 操作。右键入口仍支持工人续建与生产建筑设集结点。公用取消逻辑移除被撤工地对应的排队建造命令，存档格式沿用现有结构。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_explicit_construction_cancel_20261211.json)

## 2026-12-11 Windows 快活林反击提示与命中范围

《醉打蒋门神》的可用反击来自武松当前技能槽，破招范围读取技能定义经英雄倍率修正后的半径。战场范围圈与提示复用当前可用技能。存档继续读取原有破绽与技能冷却。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_kuaihuolin_counter_readiness_20261211.json)

## 2026-12-11 Windows 野猪林警戒、拦棍和撤离范围

`level6_yezhulin.gd` 复用关卡原有的警戒、拦棍和撤离数值描绘地图上的实际范围。大松树定位入口在拦棍阶段按状态创建，存档继续保存原有倒计时和人物状态。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_yezhulin_tactical_ranges_20261211.json)

## 2026-12-11 Windows 高太尉火船目标预览与点火

`level5_gao_rts.gd` 先按当前可见性筛选瞬爆目标，再按原有舰队顺序取目标。船底圈用于预览瞬爆的直接目标，持续地火和后续延迟蔓延沿用原逻辑。正式版备火档可继续使用现有船只、乘员和点火状态。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_gao_fireboat_targets_20261211.json)

## 2026-12-11 Windows 连环马钩镰布阵预览

`level4_lianhuanma_rts.gd` 的钩镰阵线预览与下令共用站位取样。松手后先做直线路径检查，必要时才走地图寻路。预览坐标归入 `run_campaign_level_state.gd` 的界面临时字段，行军路径沿用现有单位存档。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_lianhuanma_hook_line_preview_20261211.json)

## 2026-12-11 Windows 祝家庄佯攻与偏门时机

祝家庄的顶栏、任务提示、孙立开门加速和守军回防使用同一有效窗口。窗口取原有 25 秒计时与解除正门压力后的回防时限。旧档继续读取原有的两个计时字段。七份外语包各增加一条局内施压进度文案。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_zhujiazhuang_feint_timing_20261211.json)

## 2026-12-11 Windows 江州撤离跟随和原地待命

撤离优先级取自护卫当前的手动移动路径。宋戴的原地待命沿用单位原有的手动指令状态，读档字段和关卡档案编号沿用原版。验收记录包含旧包和本地候选的 EXE、PCK 哈希，以及两份旧档副本的哈希。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_jiangzhou_retreat_escort_20261211.json)

## 2026-12-11 Windows 战役旗标数字和定位提示

数字牌使用旗标现有编号，位置和命中区域共用 `MissionMarker.NUMBER_BADGE`。任务定位只改变镜头和临时高亮。旧档继续按原任务编号及计时恢复。验收记录包含上版候选、本版候选和 Steam 27290244 的 EXE、PCK 哈希。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_campaign_flag_badges_20261211.json)

## 2026-12-11 Windows 战役旗圈办理进度

`campaign_mission.gd` 从原有串行和并行计时计算旗圈进度，显示按 32 段刷新。续玩后任务状态重检从存下的计时恢复进度，存档格式沿用既有字段。验收记录包含两份 Windows 成品及帧截图 SHA-256。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_campaign_flag_progress_20261211.json)

## 2026-12-11 Windows 战役旗标右键下令

Windows 实体鼠标的非排队右键经过 `battle.gd` 的旗面检测，`campaign_mission.gd` 将已探索且可办理的旗面点归到现有任务中心。选人、到场办理和存档任务凭证沿用既有逻辑。验收记录附两个冻结导出包的 EXE、PCK 和源码 SHA-256。 [Windows 验收](../qa/battle_entry_timing_20261116/windows_campaign_pennant_orders_20261211.json)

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


## 2026-12-10 战役重塑阶段 5 验收收官文档提交（C5）

在 `codex/sync-20260905-stable` 提交战役重塑 **C5** 最终验收记录（仅更新 5 份文档，未改动生产代码、未动 `main`、未上传 Steam；全部临时导出与测试目录均已清理，工作区 0 未跟踪残留）。实机隔离验证全绿：`manage_locales.py status` 7/7 6,250/6,250 100.0%、`combat_controls` 95/95、`campaign_controls` 32/32、`1280×720` 真 Vulkan 8×8 全矩阵 + Build `27252273` 八幕方案 A 拦截与 `classic30` 跨版本双进程续玩 62/62 PASS（0 报错）、冻结 `Windows Steam Split` 导出（`content_version` `source-v1:996942b9...`、`SPLIT_ID` `eaeb0fab...`、`LiangshanHeroes.pck` `1,756,646,444` B SHA-256 `86f7f6d1...`）+ `steam_package_probe.gd` 1,748/1,748 PASS（175 脚本）+ 3 DLL `exe_smoke` + `1280×720` Vulkan 离线冒烟 0 报错、独占 600 秒六入口 Vulkan Forward+ 长测 611.675s / 35 次进出 / 281/281 PASS / P95 `14.279 ms` / P99 `14.649 ms` / 0 警告 / 0 孤儿节点（收据保留于 `D:\CodexTemp\shuihu_c5_soak_20261210\out\campaign_mode_soak.json`）。

## 2026-12-10 战役重塑阶段 4 外层舆图、聚义录与结算页提交（C4）

在 `codex/sync-20260905-stable` 提交战役重塑 **C4**（新增 `scripts/campaign_chronicle.gd`、`scripts/campaign_map_view.gd`，更新 `scripts/menu.gd`、`scripts/hud.gd`、7 门外部语种词典与 5 份文档；未动 `main`、未导出成品、未上传 Steam）。实机隔离验证：`manage_locales.py status` 7/7 6,250/6,250 100.0%、`campaign_controls` 32/32 PASS、`1280×720` 真 Vulkan 8 语 `CampaignMapView`/`CampaignChronicle`/升级结算页几何审计 20/20 PASS（0 警告、0 报错）；临时测试目录已清理。

## 2026-12-10 战役重塑第 8 幕《三败高太尉》提交（C3-8）

在 `codex/sync-20260905-stable` 提交战役重塑 **C3-8**（更新 `scripts/levels/level5_gao_rts.gd`、`scripts/run_official_restore_profile.gd`、`scripts/run_campaign_legacy_data.gd`、`scripts/run_campaign_level_state.gd`、`scripts/run_level5_unit_contract.gd`、`scripts/run_unit_graph.gd`、`scripts/run_unit_state.gd`、`scripts/campaign_mission.gd`、7 门外部语种词典与 5 份文档；未动 `main`、未导出成品、未上传 Steam）。实机隔离验证：`manage_locales.py status` 7/7 6,195/6,195 100.0%、`LevelState("level5")` & `MissionState` PASS、4 路径与拆船坞/连锁火船对照 22/22 PASS、`campaign_controls` 32/32 PASS、`1280×720` 真 Vulkan `campaign_level5_v3` 两进程存读档与 4/4 演义印落盘 8/8 + 10/10 PASS（0 报错）、Build `27252273` `campaign_level5_v2` 方案 A 拦截与一键重开 6/6 + 8/8 PASS（0 报错）、8 语 UI 几何巡检 13/13 PASS（0 报错）；临时测试目录已清理。

## 2026-12-10 战役重塑第 7 幕《智取大名府》提交（C3-7）

在 `codex/sync-20260905-stable` 提交战役重塑 **C3-7**（更新 `scripts/levels/level8_daming_rts.gd`、`scripts/run_official_restore_profile.gd`、`scripts/run_campaign_level_state.gd`、`scripts/run_level8_unit_contract.gd`、`scripts/run_unit_graph.gd`、`scripts/run_unit_state.gd`、7 门外部语种词典与 5 份文档；未动 `main`、未导出成品、未上传 Steam）。实机隔离验证：`manage_locales.py status` 7/7 6,092/6,092 100.0%、`LevelState("level8")` & `MissionState` PASS、4 路径与举火永久破防对照 25/25 PASS、`campaign_controls` 32/32 PASS、`1280×720` 真 Vulkan `campaign_level8_v2` 两进程存读档与 3/3 演义印落盘 8/8 + 10/10 PASS（0 报错）、Build `27252273` `campaign_level8_v1` 方案 A 拦截与一键重开 6/6 + 8/8 PASS（0 报错）、8 语 UI 几何巡检 13/13 PASS（0 报错）；临时测试目录已清理。

## 2026-12-10 战役重塑第 6 幕《大破连环马》提交（C3-6）

在 `codex/sync-20260905-stable` 提交战役重塑 **C3-6**（更新 `scripts/levels/level4_lianhuanma_rts.gd`、`scripts/run_official_restore_profile.gd`、`scripts/run_campaign_level_state.gd`、`scripts/run_level4_unit_contract.gd`、`scripts/run_unit_graph.gd`、`scripts/run_unit_state.gd`、7 门外部语种词典与 5 份文档；未动 `main`、未导出成品、未上传 Steam）。实机隔离验证：`manage_locales.py status` 7/7 5,971/5,971 100.0%、`LevelState("level4")` & `MissionState` PASS、4 路径与混编 vs 硬冲对照 22/22 PASS、`campaign_controls` 32/32 PASS、`1280×720` 真 Vulkan `campaign_level4_v2` 两进程存读档与 4/4 演义印落盘 8/8 + 10/10 PASS（0 报错）、Build `27252273` `campaign_level4_v1` 方案 A 拦截与一键重开 6/6 + 8/8 PASS（0 报错）、8 语 UI 几何巡检 13/13 PASS（0 报错）；临时测试目录已清理。

## 2026-12-10 战役重塑第 5 幕《三打祝家庄》提交（C3-5）

在 `codex/sync-20260905-stable` 提交战役重塑 **C3-5**（更新 `scripts/levels/level3_zhujiazhuang_rts.gd`、`scripts/run_official_restore_profile.gd`、`scripts/run_campaign_legacy_data.gd`、`scripts/run_campaign_level_state.gd`、`scripts/run_unit_graph.gd`、`scripts/run_unit_state.gd`、7 门外部语种词典与 5 份文档；未动 `main`、未导出成品、未上传 Steam）。实机隔离验证：`manage_locales.py status` 7/7 5,884/5,884 100.0%、`LevelState("level3")` & `MissionState` PASS、4 路径与佯攻调兵对照 22/22 PASS、`campaign_controls` 32/32 PASS、`1280×720` 真 Vulkan `campaign_level3_v4` 两进程存读档与 3/3 演义印落盘 9/9 + 11/11 PASS（0 报错）、Build `27252273` `campaign_level3_v3` 方案 A 拦截与一键重开 6/6 + 8/8 PASS（0 报错）、8 语 UI 几何巡检 13/13 PASS（0 报错）；临时测试目录已清理。

## 2026-12-10 战役重塑第 4 幕《江州劫法场》提交（C3-4）

在 `codex/sync-20260905-stable` 提交战役重塑 **C3-4**（更新 `scripts/levels/level2_jiangzhou_rts.gd`、`scripts/run_official_restore_profile.gd`、`scripts/run_campaign_legacy_data.gd`、`scripts/run_campaign_level_state.gd`、`scripts/run_unit_graph.gd`、`scripts/run_unit_state.gd`、`scripts/campaign_environment.gd`、`scripts/run_map_state.gd`、`scripts/menu.gd`、7 门外部语种词典与 5 份文档；未动 `main`、未导出成品、未上传 Steam）。实机隔离验证：`manage_locales.py status` 7/7 5,776/5,776 100.0%、`LevelState("level2")` & `MissionState` PASS、4 路径与双路线/技能对照 33/33 PASS、`campaign_controls` 32/32 PASS、`1280×720` 真 Vulkan `campaign_level2_v3` 两进程存读档与 4/4 演义印落盘 8/8 + 11/11 PASS（0 报错）、Build `27252273` `campaign_level2_v2` 方案 A 拦截与一键重开 6/6 + 8/8 PASS（0 报错）、8 语 UI 几何巡检 13/13 PASS（0 报错）；临时测试目录已清理。

## 2026-12-10 战役重塑第 3 幕《醉打蒋门神》提交（C3-3）

在 `codex/sync-20260905-stable` 提交战役重塑 **C3-3**（更新 `scripts/levels/level7_kuaihuolin_short.gd`、`scripts/run_official_restore_profile.gd`、`scripts/run_campaign_level_state.gd`、`scripts/run_unit_graph.gd`、`scripts/run_unit_state.gd`、`scripts/run_visual_graph.gd`、`scripts/run_level7_visual_state.gd`、`scripts/campaign_mission.gd`、7 门外部语种词典与 5 份文档；未动 `main`、未导出成品、未上传 Steam）。实机隔离验证：`manage_locales.py status` 7/7 5,676/5,676 100.0%、`LevelState("level7")` & `MissionState` PASS、4 路径与策略对照 20/20 PASS、`campaign_controls` 32/32 PASS、`1280×720` 真 Vulkan `campaign_level7_v2` 两进程存读档与 4/4 演义印落盘 9/9 + 11/11 PASS（0 报错）、Build `27252273` `campaign_level7_v1` 方案 A 拦截与一键重开 6/6 + 8/8 PASS（0 报错）、8 语 UI 几何巡检 13/13 PASS（0 报错）；临时测试目录已清理。

## 2026-12-10 战役重塑第 2 幕《智取生辰纲》提交（C3-2）

在 `codex/sync-20260905-stable` 提交战役重塑 **C3-2**（更新 `scripts/levels/level1_huangnigang_short.gd`、`scripts/run_official_restore_profile.gd`、`scripts/run_campaign_level_state.gd`、`scripts/run_unit_graph.gd`、`scripts/run_unit_state.gd`、`scripts/campaign_mission.gd`、7 门外部语种词典与 5 份文档；未动 `main`、未导出成品、未上传 Steam）。实机隔离验证：`manage_locales.py status` 7/7 5,580/5,580 100.0%、`LevelState("level1")` & `MissionState` PASS、4 路径与策略对照 25/25 PASS、`campaign_controls` 32/32 PASS、`1280×720` 真 Vulkan `campaign_level1_v3` 两进程存读档与 4/4 演义印落盘 8/8 + 10/10 PASS（0 报错）、Build `27252273` `campaign_level1_v2` 方案 A 拦截与一键重开 6/6 + 8/8 PASS（0 报错）、8 语 UI 几何巡检 13/13 PASS（0 报错）；临时测试目录已清理。

## 2026-12-10 战役重塑阶段 2 战前简报与第 1 幕样板提交（C2）

在 `codex/sync-20260905-stable` 提交战役重塑阶段 2（新增 `scripts/campaign_briefing.gd`，更新 `scripts/menu.gd`、`scripts/levels/level6_yezhulin.gd`、`scripts/run_official_restore_profile.gd`、`scripts/run_campaign_level_state.gd`、`scripts/run_campaign_progress_intent.gd`、`scripts/run_unit_graph.gd`、`scripts/run_unit_state.gd`、`scripts/campaign_mission.gd`、`scripts/run_slot_store.gd`、7 门外部语种词典与 5 份文档；未动 `main`、未导出成品、未上传 Steam）。实机隔离验证：`manage_locales.py status` 7/7 5,483/5,483 100.0%、`LevelState("level6")` & `MissionState` 声明审计 PASS、4 路径与策略对照 28/28 PASS、`campaign_controls_regression_qa` 32/32 PASS、`1280×720` 真 Vulkan `campaign_level6_v2` 两进程存读档 8/8 + 13/13 PASS（0 报错）、Build `27252273` `campaign_level6_v1` 方案 A 拦截与一键重开 8/8 + 10/10 PASS（0 报错）、`classic30` 兼容 PASS、8 语 UI 几何巡检 66/66 PASS（0 报错）；临时测试目录已清理。

## 2026-12-10 战役重塑阶段 1 底座与方案 A 提交（C1-A + C1-B）

在 `codex/sync-20260905-stable` 提交战役重塑阶段 1（18 个脚本 + 7 门外部语种词典 + 5 份文档；0 新增 `Store.OPTIONS`/`CampaignMission`/`HUD` 破坏性存档字段，未动 `main`、未导出成品、未上传 Steam）。实机隔离验证：`manage_locales.py status` 7/7 5,388/5,388 100.0%、`MissionState` 与全 8 关 `LevelState.audit_declarations()` PASS、阶段 1 专项 36/36 PASS、`campaign_controls_regression_qa` 32/32、`combat_controls_regression_qa` 95/95、`rts_hud_snapshot_qa` 38/38、`rts_foundation_regression_qa` 47/47、`rts_economy_rules_qa` 66/66、`input_controls_regression_qa` 122/122、`steam_presence_regression_qa` 115/115 全绿；临时测试目录已清理。

## 2026-12-10 八幕战役重塑总计划落盘与队列切换（C0）

纯文档同步，未改动游戏代码与资产（未动 `main`、未上传 Steam）：在 `codex/sync-20260905-stable` 新增 `docs/CAMPAIGN_REWORK_PLAN_20261210.md`，切换 `docs/NIGHTLY_QUEUE.md` 为 `C0 → C5` 战役重塑队列，并同步入口文档，后续按序列推进 `C1-A` / `C1-B` / `C2` 等条目。

## 2026-12-10 Build 27250046/27252273 SPLIT_ID 纠偏、27 进程旧档兼容与冻结导出（N7 阶段收尾）

在 `codex/sync-20260905-stable` 提交 `scripts/run_campaign_save_version.gd`（`d1b3810c`，登记 Build `27252273` 并纠偏 Build `27250046`/`27252273` 真实域哈希 `SPLIT_ID`）与结构化兼容收据 `qa/battle_entry_timing_20261116/windows_build_27252273_compat_d1b3810c.json`（未动 `main`、未上传 Steam）。实机验证：Build `27252273` 9 模式 27 进程 **270/270 PASS**、Build `27250046` `level1` 实机抽检 PASS、`d1b3810c` 隔离冻结 `Windows Steam Split` 导出 `EXPORT_RC=0`（`content_version` `source-v1:f80a7d14...`、真实 `SPLIT_ID` `89183f23...`、`LiangshanHeroes.pck` SHA-256 `2e47afee...`）、`steam_package_probe.gd` **1,742/1,742 PASS**、3 DLL `exe_smoke` 与 `1280×720` Vulkan 离线冒烟全绿（临时目录 `D:\CodexTemp\compat_27252273` 与 `D:\CodexTemp\lsh_win_candidate_n7` 已清理，工作区 0 未跟踪 `.import` 残留）；2 轮独占 600 秒长测因中途他项目 `盲盒`/`修仙分身` Godot 进程并发触发 25s 源码哈希超时，原始证据保留于 `D:\CodexTemp\shuihu_n7_soak_20261210` 与 `_run2` 待静默窗口补跑。

## 2026-12-09 140 敌群交战热路径优化（N6）

在 `codex/sync-20260905-stable` 提交 4 个核心热路径脚本优化（`scripts/crowd_separation.gd`、`scripts/game_map.gd`、`scripts/battle.gd`、`scripts/unit.gd`；0 新增实例字段、0 存档格式变动，未动 `main`、未导出成品、未上传 Steam）。实机隔离验证：交错 3+3 轮真 Vulkan `1280×720` 对照 `march_140` `-9.3%`（静载 `-17.4%`）、`clash_140` `-11.5%`（静载 `-19.5%`），420 帧确定性 SHA-256 7/7 比特全同，`crowd_buffer_qa` 105/105、`segment_navigation_qa` 58/58、`enemy_candidates_qa` PASS、`combat_controls_regression_qa` 95/95、`rts_hud_snapshot_qa` 38/38 及 `level5` 两进程真 Vulkan 存读档 `P1_RC=0`/`P2_RC=0`；临时目录 `D:\CodexTemp\lsh_n6_prof` 已清理。

## 2026-12-09 剩余 7 幕战役 8 语真 Vulkan UI 巡检与非简中悬浮条存档修复（N5）

在 `codex/sync-20260905-stable` 提交 8 语剩余 7 关 UI 巡检修复（`assets/localization/{ko,ru,de,es}.json` 230 处字面 `\n` + 西语备战文案、`tools/manage_locales.py` `esc_nl` 门禁、`scripts/hud.gd` 资源栏/顶栏/建筑名/开场按钮绑定、`scripts/campaign_mission.gd` 关卡按钮折行、`scripts/zhujiazhuang_recovery_hint.gd` 初始宽度及 `scripts/run_hud_messages_state.gd` 译文悬浮条存档校验；未动 `main`、未导出成品、未上传 Steam）。实机隔离复验：`manage_locales.py status` 7/7 5,381/5,381 100%、7 关 × 8 语 808 屏真 Vulkan 0 缺陷、第三章西语两进程真 Vulkan 存读档 `P1_RC=0`/`P2_RC=0`；临时目录 `D:\CodexTemp\lsh_n5_audit` 已清理。

## 2026-12-09 Steam Windows 正式版 Build 27252273 上线与收尾

Steam Windows 正式分支 `default/public` 已上线 **Build `27252273`**（生产源码 `bc2e91ed`，已登记 Build `27250046` 旧档兼容，Windows Depot `5088121` 清单 `7010446725003913873`，`content_version` `source-v1:71327419c3dc4228b1eaae8c80d277d745dcdebcd6092836812d53d7fbc1822e`，`SPLIT_ID` `0b922e2c737469171847460ad4997b791edb15011717f3e8ce65085f3fdebd59`，回滚基线 Build `27250046`）：包内探针 `1,742/1,742 PASS`、7 文件 SteamCMD 干净下载 SHA-256 全匹配、下载版离线 Vulkan 冒烟 `DL_SMOKE_RC=0` 及四语补丁说明（Event ID `708916870625886245`、`https://store.steampowered.com/news/app/5088120/view/708916870625886245`）均已回读确认。

## 2026-12-09 重绘 60 张成就图标并发布 Steamworks（`stats` Rev 3）

已替换仓库 `assets/ui/achievements/` 下全部 60 张 `256×256` RGBA PNG（30 解锁 + 30 锁定）并同步批量上传发布至 Steamworks（`stats` Rev 3，0 待发布差异，Steam 社区成就页回读确认生效；本次未重新导出/上传游戏二进制，游戏内成就面板将于下次发版同步生效）。

## 2026-12-09 Steamworks 8 语商店页、成就与 Rich Presence 补齐上线

未改动游戏源码与二进制；Steamworks App `5088120` 已公开发布 8 语 30 项成就（8/8 语种 `60 / 60`，`stats` Rev 2 / `common` Rev 9）、8 语 Rich Presence VDF（`localization` Rev 3）及商店页 8 语支持语言与 8 语完整简介／详情（Store Rev 10），公开商店页 `https://store.steampowered.com/app/5088120/` 全部语种回读通过。

## 2026-12-09 Steam Windows 正式版 Build 27250046 上线与收尾

Steam Windows 正式分支 `default/public` 已上线 **Build `27250046`**（生产源码 `48d0a2c2`，Windows Depot `5088121` 清单 `2135818665228629938`，`content_version` `source-v1:a72548fe50fc8e9fdf19d3c8c24475ba6e674622f72b6fb511340879364ca25e`，`SPLIT_ID` `3e95335b84223765be47719be1e732e405f47eaa774cc42e84a159f2d7d9cd99`，回滚基线 Build `27231033`）：包内探针 `1,742/1,742 PASS`、7 文件 SteamCMD 干净下载 SHA-256 全匹配、下载版离线 Vulkan 冒烟 `DL_SMOKE_RC=0` 及四语补丁说明（Event ID `708916870625886232`、`https://store.steampowered.com/news/app/5088120/view/708916870625886232`）均已回读确认。

## 2026-12-09 8 语新版独占 600 秒六入口 Vulkan 长测全绿通过（N4）

未改动游戏源码与导出资产；在宿主机空闲窗口（起步空闲内存 `8.95 GB`、0 并发 Godot/游戏进程、隔离 `APPDATA`/`LOCALAPPDATA`/`TEMP`/`TMP`、`STEAM_DISABLED=1`，未动 `main`、未上传 Steam）通过 `tools/run_campaign_mode_soak.ps1` 完整 600 秒六入口 Vulkan Forward+ 长测（第 2 轮实跑 `604.826` 秒、37 次进出、P95／P99 `14.223 / 14.594 ms`、退出码 `0`、0 警告、0 孤儿节点、`passed: true`、`failures: []`，收据位于 `D:\CodexTemp\shuihu_n4_soak_20261209_run2\out\campaign_mode_soak.json`；首轮 `610.870` 秒退出偶发 `ObjectDB` 警告保留于 `D:\CodexTemp\shuihu_n4_soak_20261209_run1`）。

## 2026-12-09 8 语新版 Windows 候选包导出、包内探针与离线冒烟（N3）

未改动游戏源码与导出资产；在隔离目录 `D:\CodexTemp\lsh_win_candidate_n3` 基于 `5813247f` 完成 `Windows Steam Split` 冻结候选导出与全套探针/冒烟验证（Godot `4.6.3`、`STEAM_DISABLED=1`、隔离 `APPDATA`/`LOCALAPPDATA`/`TEMP`/`TMP`，未动 `main`、未上传 Steam，验证后已清理临时目录）：`EXPORT_RC=0`（0 未跟踪 `.import` 残留，`LiangshanHeroes.exe` `104,886,784` 字节 SHA-256 `d172e407132282594f00322cf2fb648c43eeb408ab48d7d600f8b2c151e284a4`，`LiangshanHeroes.pck` `1,752,045,440` 字节 SHA-256 `05ac72699478f2e3cd797ec72c35ed0c0ec5cde34666c05fb84b38699004dd68`，`SPLIT_ID` `45c7248767b6478f50dadb25d7881072d85bc0fa53cfc8dc797491eb90086c37`）；`steam_package_probe.gd` **1,742/1,742 PASS**（8 语清单与全量词典打包完整）；`EXE_SMOKE_RC=0` 且 `1280×720` Vulkan `1.4.357` Forward+ 离线启动 `VULKAN_SMOKE_RC=0`（0 报错）。

## 2026-12-09 Build 27231033 27 进程全模式旧档兼容闭环复验（N2）

未改动游戏源码；新增验证收据 `qa/battle_entry_timing_20261116/windows_build_27231033_compat_41fe5ace.json`。使用本机 SteamCMD 隔离版 Build `27231033`（`D:\CodexTemp\lsh_steam_dl_27231033\install\LiangshanHeroes.exe`）与当前 8 语候选（`41fe5ace`，Godot `4.6.3` Vulkan Forward+、`STEAM_DISABLED=1`、隔离 `APPDATA`/`LOCALAPPDATA`/`TEMP`/`TMP`）完成 `level1`–`level8` + `classic30` 共 9 模式 27 进程旧档兼容闭环复验，**261/261 PASS**、0 报错；临时验证目录 `D:\CodexTemp\compat_27231033` 已清理（未动 `main`、未上传 Steam）。

## 2026-12-09 8 语好友状态、Build 27231033 登记与验证脚本适配

已提交 8 语 `scripts/steam_presence.gd`、`tools/steam_presence_regression_qa.gd`、Build `27231033` 登记（`scripts/run_campaign_save_version.gd`）、`tools/verify_platform_exports.py`（8 语清单白名单）、`tools/run_rts_refinement_qa.py`（`sparse-checkout` 合同回退）及夜间队列 `docs/NIGHTLY_QUEUE.md`。验证通过 `manage_locales.py status` 7/7 100% 与 `steam_presence_regression_qa.gd` 私有快照 115/115 PASS（未动 `main`、未上传 Steam）。

## 2026-12-08 全工程 UI 一致性收口（8 语布局／标点 + 色板／返回规范）

已在 `scripts/localization.gd` 新增 `is_wide_locale()` 与 `sentence_period()` 并替换 `campaign_mission.gd`、`codex.gd`、`hud.gd`、`zhujiazhuang_recovery_hint.gd`、`steam_panels.gd` 全部 5 处 `locale == "en"` 硬编码；同步统一 `menu.gd`、`settings_panel.gd`、`steam_panels.gd`、`editor.gd`、`scenario_editor.gd` 的 `UITheme` 色板、设置页宽版列宽／分段按钮内边距与返回交互规范。实机复验 `manage_locales.py status` 7/7 100%、真 Vulkan `1280×720` 多界面一致性专项 25/25 PASS（20 屏 0 溢出）及战斗 HUD 四语 8 屏全绿（未动 `main`、未上传 Steam）。

## 2026-12-08 新增四语（韩／俄／德／西）1280×720 UI 干涉审计与修复

已完成 `ko`/`ru`/`de`/`es` 16 屏真 Vulkan Forward+ UI 布局与截图审计，修复 3 处越界／折行问题：`scripts/menu.gd`（全屏按钮补齐 `GROW_DIRECTION_BEGIN` 防西语右越界）、`assets/localization/de.json`（第二章标题精简为 `Der Raub des Tributzugs` 与底栏 `▲ Infos`/`▼ Infos`）、`assets/localization/ru.json`（底栏 `▲ Инфо`/`▼ Скрыть`）。复验 `manage_locales.py status` 7/7 100%，全部 16 屏 `overlaps`/`text_overflows`/`vp_overflows` 均为 0（0 新增实例字段，未动 `main`、未上传 Steam）。

## 2026-12-08 新增韩语、俄语、德语、西班牙语 4 门全量词典（全游戏 8 语）

已新增并启用 `assets/localization/{ko,ru,de,es}.json`（各 5,381 条，0 回退，共支持 8 语），同步更新 `assets/localization/manifest.json`、`scripts/localization.gd`（精确命中优先）与 `tools/build_steam_candidate.py`。已通过 `NotoSansCJK` 0 缺字检查、`manage_locales.py status` 7/7 100% 及 Godot 8 语运行时专项 **55/55 PASS**（未动 `main`、未上传 Steam）。

## 2026-12-08 多语言系统升级为清单驱动单语扁平词典

已将 `assets/localization/catalog.json` 替换为 `assets/localization/manifest.json` + 单语扁平 JSON（`zh_TW.json`、`en.json`、`ja.json`），新增 `scripts/locale_pack_loader.gd` 与 `tools/manage_locales.py`，同步适配 `scripts/localization.gd`、`scripts/run_campaign_presentation_state.gd`、`scripts/ui_theme.gd`、`export_presets.cfg`、`tools/build_steam_candidate.py` 与 `tools/steam_package_probe.gd`。已通过 `manage_locales.py status`（3/3 100%）、Godot 词典专项 38/38 PASS 及 `level1` 真 Vulkan 两进程旧档闭环 29/29 PASS（未动 `main`、未上传 Steam）。

## 2026-12-08 Steam Windows 正式版 Build 27231033 上线与收尾

Steam Windows 正式分支 `default/public` 已上线 **Build `27231033`**（生产源码 `e9202c68`，Windows Depot `5088121` 清单 `8676499768117947517`，`content_version` `source-v1:54763f0c19cc5720380b8cb6b0566cec9c0fe60231d330f714d6b7839e25eab3`，`SPLIT_ID` `004471a89ec9fb8af8c1b94f019311b9375a7823cadb5bf778a7001a3798f239`）：包内探针 1197/1197、7 文件 SteamCMD 干净下载 SHA-256 全匹配、下载版离线冒烟 `RC=0` 及四语补丁说明（Event ID `680768739393670674`、`https://store.steampowered.com/news/app/5088120/view/680768739393670674`）均已回读确认。

## 2026-12-08 候选 a84843b2 Windows 导出、离线冒烟与独占 600 秒长测全绿通过

已基于 `a84843b2` 在隔离目录导出 Windows 候选 `LiangshanHeroes.exe`（`1,422,412,168` 字节，SHA-256 `C759242CC60841F4E5657A3499204D42428CD843265EAB132119986B242B3A69`，`EXPORT_RC=0`，工作区零残留；离线 Vulkan 冒烟 `EXE_SMOKE_RC=0`、`0` 报错），并完成独占 600 秒六入口 Vulkan Forward+ 长测全绿验收（起步空闲内存 `12.27 GB`，实跑 `613.558` 秒、38 次进出、各分钟最高 P95／P99 `14.165 / 14.486 ms`、0 警告、0 孤儿节点、`acceptance_eligible: true`, `passed: true`, `failures: []`）。未动 `main`、未上传 Steam。

## 2026-12-08 Steam 正式版 Build 26921663 旧档兼容登记与 27 进程全绿复验

已在 `scripts/run_campaign_save_version.gd` 登记 Build `26921663` 的 `BUILD_26921663_CONTENT` 与 `BUILD_26921663_SPLIT_ID`，并补齐入库 `assets/campaign/environment/level7/` 下 10 份 `.png.import` 导入配置（消除 `level7` 源码树旧档恢复时的 `SCENERY_FIXED_STATE_CHANGED` 及导出未跟踪残留）。使用本机 Steam Build `26921663` 隔离生成的八章战役与经典 30 波共 9 份原始旧档，经当前候选 18 个独立 Vulkan 进程完成续玩、推进、二代再保存与独立重启复读，**9/9 模式、261/261 检查项全部 PASS**（未动 `main`、未上传 Steam；正式发布前需重新导出 Windows 成品并补跑 600 秒全绿长测）。

## 2026-12-08 候选 2e63a14e Windows 导出、离线冒烟与长测实况记录

已在隔离目录导出 `2e63a14e` Windows 候选 `LiangshanHeroes.exe`（`1,422,412,712` 字节，SHA-256 `B14F3131EABB057E9F4F178E6FEEA82DEBB44FC4B5764946A10015DB37B4D14F`，导出与离线冒烟均退出 `0`），并已清理导出生成的 10 个 `level7/*.png.import` 残留。正式 600 秒全绿收据与 Build `26921663` 旧档兼容复验待宿主机空闲窗口补跑；未动 `main`、未上传 Steam。

## 2026-12-04 第二章江州劫法场起事快捷按钮与 HUD 悬浮提示细节打磨

本轮改动涉及 `scripts/campaign_mission.gd`、`scripts/levels/level2_jiangzhou_rts.gd`、`scripts/hud.gd`、`assets/localization/catalog.json`（0 新增实例字段，不改存档格式）：第二章/HUD 专项 40/40、第二章两进程 Vulkan 存读档 9/9（双 `RC=0`）、等价回归 24/24、HUD 打磨 34/34 全过。未导出新成品包、未动 `main`、未上传 Steam。

## 2026-12-04 交战物理热路径优化（群体分离／索敌／寻路网格）

本轮改动涉及 `scripts/crowd_separation.gd`、`scripts/unit.gd`、`scripts/battle.gd`、`scripts/game_map.gd`（0 新增实例字段，不改存档格式）：等价回归 24/24、HUD 专项 34/34、第 8 关两进程 Vulkan 恢复 14/14 全过。未导出新成品包、未动 `main`、未上传 Steam。

## 2026-12-04 本体 HUD 逐帧性能打磨与英雄头像栏悬浮提示／复活倒计时优化

本轮改动仅涉及 `scripts/battle.gd`、`scripts/hud.gd` 与 `assets/localization/catalog.json`（0 新增 `Battle`/`Unit`/`Level` 字段，不改存档格式）：
- `HUD._process()` 146 单位实测由 181–210 us 降至 **28.0 us**（-85%～-87%）；`HeroChip` 新增桌面四语悬浮提示与复活倒计时视觉。
- 隔离实机复验：HUD 专项 34/34、等价回归 24/24、第 8 关两进程 Vulkan 存读档 14/14、独占 95 秒六入口 Vulkan 短程诊断（`98.699` 秒、7 次进出、`runtime_checks_passed: true`、`failures: []`、P95／P99 `14.072／14.283 ms`、0 孤儿节点）。未导出新成品包、未动 `main`、未上传 Steam。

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

## Windows 加载期限计时（2026-11-25）

加载期限使用系统单调时钟。验证在私有 Windows 进程中暂时屏蔽渲染完成信号，保留场景树帧推进，测到超时之后恢复渲染并实际点击返回选关。 [实际超时记录](../qa/battle_entry_timing_20261116/windows_loading_wall_clock_08d41e35.json)

## Windows 加载恢复验收（2026-11-25）

窗口隔离测试测量点击反馈、战场挂载、首帧、开战和首次右键命令。每个包使用独立存档目录，核对 EXE 与 PCK 后从正常选关流程进战斗。单次加载的 25 秒限时按实际时间计算。测试通过加载画面的取消按钮、Esc 和超时回调覆盖返回选关与再次进场，另按正式门槛执行十分钟帧时长测。 [恢复收据](../qa/battle_entry_timing_20261116/windows_loading_recovery_d9e16809.json)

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

## 2026-11-25 祝家庄候选六入口复验

Windows 候选 b8d103a8 的六入口 Vulkan 标准长测运行 603.8 秒，97 次实际交战与关键节点释放通过，战役进度字节一致。最差完整分钟 P95/P99 为 9.32/29.49 毫秒，达到门槛。收尾私有内存较首轮结束变化 +35.5 MiB，孤立节点为 0。

本轮第 24 次进场为高俅关，出现 328.4 毫秒绘制间隔，始于加载提示出现之后，结束于战场挂载之前。该次点击至战场首帧 462.6 毫秒。 [Windows 长测](../qa/battle_entry_timing_20261116/windows_zhu_b8d103a8_six_entry_soak.json)

## 2026-11-25 祝家庄断援后的任务提示

祝家庄南营断援与正门攻破后，任务栏确认两项进展，提示攻破大营、救出时迁并护送他回前营。先拆南营时孙立照常到前营，正面强攻和偏门接应都可继续。

Windows 候选 b8d103a8 从正常菜单出征。实战在 116.2 游戏秒拔除南营，孙立到前营，随后于 248.7 秒攻破正门。通过付费建设、训练和下令完成，17 项覆盖进程身份、实际战况和两段任务栏的四语显示。四语目录新增一条。真人首玩仍待记录。 [Windows 验收记录](../qa/campaign_siege_20261116/windows_zhu_objective_state_b8d103a8.json)

## 2026-11-25 祝家庄北绕与 Windows 帧时复核

0a51ebfd 是 Windows 本地候选。继续使用原稳定开发源码和既有 Steam 正式版来源。

原稳定成品复跑的最差完整分钟 P95/P99 为 14.70/33.34 毫秒，最长绘制间隔 421.4 毫秒。祝家庄同一候选调整清理程序前为 19.34/45.29 毫秒，调整后为 26.94/46.83 毫秒。本轮候选仍超出 16.7/33.3 毫秒门槛，代码保留在本地候选分支。 [Windows 验收记录](../qa/battle_entry_timing_20261116/windows_zhu_north_and_cleanup_io_20261125.json)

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


## 2026-11-25 Windows 返回主菜单背景复用

本地 Windows 候选在主菜单首次创建时保留原背景贴图，结束一局后直接复用。

独立导出的前后两版均从暂停菜单点按返回确认，每版取六入口的前两轮。确认至菜单首帧中位数由 62.44 降至 35.16 毫秒。跨返回的绘制间隔超过 33.3 毫秒的次数由 12/12 降至 9/12，返回前纹理内存中位数变化 +6.56 MiB。Esc 取消返回确认、各入口战斗活动、场景释放和进度校对通过。菜单背景纹理像素摘要一致。

六入口长测 601.4 秒内完成 94 次活动和节点释放，战役进度字节一致。最差完整分钟 P95/P99 为 38.33/80.32 毫秒。十分钟验收未通过。有 5 个完整分钟超过门槛，超过 33.3 毫秒的采样有 787/932 个在战斗阶段。本次同步对照及验收记录。 [Windows 验收记录](../qa/battle_entry_timing_20261116/windows_menu_background_ae664b39.json)


## 2026-11-25 Windows 战役选关键盘焦点

进入战役选关时，焦点落在首个可执行按钮。界面显示继续按钮时，焦点优先落在继续按钮。Tab 和 Shift+Tab 移动焦点时，窗口会滚动到按钮。Enter 执行当前操作，Esc 关闭选关。

1280×720 的 Windows 成品对照复现第二排按钮焦点跑出屏幕。修复后每幕按钮在获焦时均完整可见，正反切换通过，Esc 关闭后可重新打开，Enter 从聚焦的高俅按钮进入战斗。点击高俅出征复验两次，地面和布景签名与上一版一致。载入正式 Build 26873421 的高俅存档后，从选关按 Enter 恢复原战斗。原始和私有测试存档的字节一致。 [Windows 实窗验收](../qa/battle_entry_timing_20261116/windows_campaign_picker_focus_053a6611.json)


## 2026-11-25 Windows 出征贴图校验顺序

高俅、经典驻守和自定义驻守进入加载画面后，先校验已读完的布景贴图。所有剩余资源仍未完成时让出一帧，继续沿用既有像素校验和分批交还绘制的预算。

实际选关的两组布景、阴影和地表签名一致。取消选关并重进通过。贴图仍在读取时处理关闭窗口请求，退出码为 0，未挂入战场，战役进度字节一致。正式 Build 26873421 的黄泥冈、高俅旧档通过继续、再保存与独立重读共 60 项。

六入口成品运行 602.1 秒，95 次活动和节点释放通过，进度字节一致。最差完整分钟 P95/P99 19.95/51.97 ms，私有内存较首轮结束变化 +33.7 MiB。十分钟验收未通过，原因见收据。

本次同步对照与验收记录，代码保存在本地候选分支。 [Windows 验收收据](../qa/battle_entry_timing_20261116/windows_ready_scenery_calibration_04c156b6.json)


## 2026-11-25 Windows 键位提示按需创建

Windows 保留键位提示面板，第一次显示时才创建提示文字。键位或语言在首次显示前改动时，首次显示直接使用最新值。提示面板继续避让战报与信息抽屉。

Windows 正式 Build 26873421 的黄泥冈和高俅存档继续、再保存与独立重读共 60 项。黄泥冈以默认关闭设置实跑，高俅以已经保存的开启设置实跑。六入口成品运行 602.8 秒，共 97 次实际活动与场景释放。最差完整分钟 P95/P99 为 6.32/8.69 ms。十分钟验收通过。

本次随通过验收的 Windows 开发源码整合。 [Windows 验收收据](../qa/battle_entry_timing_20261116/windows_keyboard_help_first_display_fad60ea7.json)


## 2026-11-25 Windows 梁山岸线绘制

梁山地图绘制开始时准备四个芦苇岸线轮廓，每格复用这些轮廓。高俅关同一地图绘制中位数由 9.85 降到 8.09 ms。共 7 组原地图及混合地形对照，112,610 个寻路检查点与原有逐格地形、地图元数据一致。

正式 Build 26873421 的黄泥冈和高俅旧档通过续玩、再保存及独立重读共 50 项。六入口验证运行 604.0 秒，97 次活动与释放检查通过，进度字节一致。最差完整分钟 P95/P99 为 8.13/14.29 ms，结束私有内存较首轮变化 +38.7 MiB。十分钟验收通过。四组单关成品对照中，岸线候选有一轮超过工作集和私有内存回落门槛。带地图探针的 90 秒短测也记录了内存回落超限。原始结果见收据。

本次随已验的 Windows 开发源码整合。 [Windows 验收收据](../qa/battle_entry_timing_20261116/windows_liangshan_shoreline_cbf7db3b.json)


## 2026-11-24 Windows 高俅地图高度场构建

地图先标记水格四角，再计算剩余格点的地面高度。CPU 采样值和 GPU 的 RF 高度纹理仍使用相同的高度值。隔离 Windows 进程对同一高俅 60×60 地图交替构建 12 次，耗时中位数 5.15 → 1.65 ms。含全水、全陆、混合水岸及八种战役高度配置的 13 组检查中，采样数据、纹理字节、平地缓存和点位投影全部一致。

正式 Build 26873421 的黄泥冈和高俅旧档通过续玩、再保存及独立重读共 50 项。六入口验证运行 603.2 秒，97 次活动与释放检查通过，进度字节一致。最差完整分钟 P95/P99 为 6.08/8.81 ms，结束私有内存较首轮变化 +22.2 MiB。十分钟验收通过。两版的单关短测均有工作集和私有内存回落超过门槛，保留单关原始记录。

本次随已验的 Windows 开发源码整合。 [Windows 验收收据](../qa/battle_entry_timing_20261116/windows_liangshan_height_636f089a.json)


## 2026-11-24 Windows 黄泥冈出征贴图预读

候选 c882e734 采用 Windows 七文件拆包。开场贴图按原有战役资源路径请求。菜单携带已读取的纹理到战场就绪，随后清空菜单持有列表。继续使用原保存字段和原资源身份。正式 Build 26873421 来源的黄泥冈档通过续玩、再保存和独立重读共 25 项。用实际出征按钮验证了八张贴图全部提交后台读取。完成读取后、挂载战场前关闭游戏，退出码为 0，进度字节一致。此实现随已验的 Windows 开发源码整合。 [Windows 对照收据](../qa/battle_entry_timing_20261116/windows_huangnigang_opening_preload_c882e734.json)


## 2026-11-24 Windows 黄泥冈开场图集对照

当前稳定源码继续通过各自原贴图使用这八个黄泥冈道具。试验候选 9da97d6b 将原 Vulkan 运行时解码的 RGBA 排成 2064×1032 的无损图集，行列为 2×4。每片有效尺寸为 512×512，四边各外扩 2 像素。Vulkan 和 OpenGL Compatibility 的采样区域与原成品逐像素一致。候选保存在本地分支 codex/windows-huangnigang-texture-evidence-20261124。 [Windows 对照收据](../qa/battle_entry_timing_20261116/windows_huangnigang_opening_atlas_experiment_9da97d6b.json)

## 2026-11-24 Windows 连环马投石车绕行与到位

当前 Windows 候选 6e134685 使用七文件拆包，连环马的南侧绕行和东侧选中已在 960×540 隔离窗口验收。新按钮沿用任务栏控件和存档结构。

旧候选从 Steam Build 26752476 来源的十一月旧档复现 H 据守被覆盖。新候选同档隔离复验，途中保存并独立重开，按原路线抵达。四语窄窗、实际点击、擒韩滔后攻营、演义 4/4 和终局旧槽拦截共 68 项通过。行军和结算使用四倍速自动指挥。 [Windows 验收收据](../qa/campaign_cavalry_escort_20261116/windows_lianhuanma_east_artillery_6e134685.json)


## 2026-11-24 Windows 战役选关直接续玩

本轮 Windows 开发候选 990254a9 使用七文件拆包。选关页复用主菜单已读好的续玩摘要，沿用原存档校验与读取。Build 26873421 来源的大名府旧档已通过选关页再存和独立重读，四种语言均验证按钮和重开说明。 [Windows 验收收据](../qa/battle_entry_timing_20261116/windows_campaign_picker_continue_990254a9.json)


## 2026-11-24 高俅撤船与返港保留原令

PC 任务栏「撤出接应船」只派待令船只，「送刘唐返港」只派待令的原载船。据守、改道和已经在途的船继续执行原命令。只派一艘时直接报实际数量。没有待令船只时显示玩家绑定的停止键。两艘接应船实际到齐并压退官船后才计火攻。

同一份正式 Build 26873421 举火旧档验证了旧版的据守覆盖及修复后的分批撤离。Windows 成品 cb6b808f 以四语窄窗实际点按验证，分开派船，撤离与返港各途中存一次，再经独立进程读回原命令。原载船靠港后刘唐实际上岸。继续以正常付费生产、擒俘和押堂完成演义 4/4，重启后原结算槽正确拦截。六个候选进程合计 122 项通过，四语目录 5,312 项从源表完整重建。 [Windows 高俅验收](../qa/campaign_fire_readiness_20261116/windows_gao_naval_orders_cb6b808f.json)

## 2026-11-24 大名府撤伤员保留原令

PC 任务栏「送伤员出城」只派还未撤出且正在待令的伤员。绕路、据守、原撤离路线和护卫命令均保留。无人待令时提示玩家绑定的停止键。先清开退路，伤员须实际走到城外才能计入撤离。旧成品对照能复现覆盖据守和绕路。

Windows 候选 9e0fe884 从 Steam 正式 Build 26752476 来源的分批撤离旧档继续。在按 960×540 参数启动的隔离窗口里，四语都按实际改键显示 J。先停止石秀，再点按钮发出撤离令。途中再存，独立重启后沿原路线在 20.47 游戏秒走到接应地，自然完成强攻基础胜利，旧槽拦截通过。三个成品续玩进程与受控检查合计 75 项。 [大名府验收收据](../qa/campaign_wounded_selection_20261116/windows_daming_evacuation_preserves_orders_9e0fe884.json)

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

Windows 迷雾同步试验保留定向对照和完整帧时记录。 Windows 候选 7d5e25ef 的运行输入变更位于 `scripts/battle.gd`。 [原生视野对照](../qa/battle_entry_timing_20261116/windows_fog_refresh_7d5e25ef.json) [六入口长测](../qa/battle_entry_timing_20261116/windows_candidate_7d5e25ef_mode_soak_600.json)

实现和原生对照夹具保存在本地试验分支 `codex/windows-fog-refresh-20261124`。

## 2026-11-24 Windows 密集小队单位分离

Windows 战况中，48 至 63 个机动单位平均每个已占用的空间格超过 2.5 个单位时，使用既有批量分离算法。占位和通行边界用本次开发基线逐步对照。 冻结候选 9017cb7e 的运行输入仅变更 `scripts/battle.gd`。分离对照基线取本次修改前的稳定分支。 [位置与成品对照](../qa/battle_entry_timing_20261116/windows_compact_separation_9017cb7e.json) [六入口长测](../qa/battle_entry_timing_20261116/windows_candidate_9017cb7e_mode_soak_600.json) [首次长测](../qa/battle_entry_timing_20261116/windows_compact_separation_first_soak_9017cb7e_600.json)

## 2026-11-24 Windows 交战慢帧分段

`CAMPAIGN_SOAK_PLAY_FRAME_TRACE=1` 记录交战期间超过 33.3 毫秒的绘制间隔与物理、空闲和绘制信号。默认验收仍可直接运行。独立 60.0 秒复验核对了原生验收脚本修正后的逐局物理步数。以前的移植脚本改写了快照键，导致活动收据打印进程累计值。修正后 10 局每局 355–365 步，均有实际交战并释放关键节点。 [Windows 分段收据](../qa/battle_entry_timing_20261116/windows_play_frame_phases_f76e44fd_d09f8f4f.json)


## 2026-11-24 Windows 梁山入口台地绘制复用

Windows 本地试验复用梁山台地网格。六入口验收未通过，候选结果保留。 冻结候选 d09f8f4f 只改动运行输入 `scripts/liangshan_entrance.gd`。渲染夹具为 `tools/windows_terrace_reuse_test.gd`。 [新旧成品及渲染验证](../qa/battle_entry_timing_20261116/windows_liangshan_terrace_reuse_d09f8f4f.json) [六入口长测](../qa/battle_entry_timing_20261116/windows_candidate_d09f8f4f_mode_soak_600.json)

两轮十分钟的帧时结果见各自收据。原生隔离测试和实现保存在本地试验分支 `codex/windows-terrace-experiment-20261124`。

## 2026-11-24 自定义驻守首帧绘制与主线程取样

新增可选环境变量 CAMPAIGN_SOAK_ENTRY_DRAW_LEVEL，按关卡 ID 记录首帧画布回调顺序。进场信号模式同时标注了同步采样的起止。绘制信号表示观察边界，各回调的独占耗时需要另测。 [Windows 绘制追踪](../qa/battle_entry_timing_20261116/windows_cycle11_draw_cpu_f76e44fd.json)


## 2026-11-24 自定义驻守 Windows 地图分段加载

Windows 从已保存预设开始自定义驻守时，在加载画面内准备地形、寻路和布景。预设数值仍在正局部署时应用。冻结 f76e44fd 已核对 6,574 个运行时输入，变动在 scripts/menu.gd。 [实际预设对照](../qa/battle_entry_timing_20261116/windows_custom_defense_prepared_map_f76e44fd.json) [六入口长测](../qa/battle_entry_timing_20261116/windows_candidate_f76e44fd_mode_soak_600.json)

## 2026-11-24 高俅关 Windows 地图分段加载

Windows 选关开始高俅关时，在加载画面内准备梁山地形、寻路和布景。开场对白、部队和任务在场景挂载后初始化。冻结 27e27e9f 共核对 6,574 个运行时输入，只有 scripts/menu.gd 改动。 [出征对照与分段](../qa/battle_entry_timing_20261116/windows_gao_prepared_map_27e27e9f.json) [六入口十分钟收据](../qa/battle_entry_timing_20261116/windows_candidate_27e27e9f_mode_soak_600.json)

## 2026-11-24 黄泥冈 Windows 地图分段加载

Windows 从菜单开始黄泥冈时，加载画面先画出，随后在最后一帧加载画面前准备地形、寻路和场景物件。开场对白、部队和任务在场景挂载后按原入口初始化。本轮冻结 fb1da805，核对了 6,574 个运行时输入。对照仅更改 scripts/menu.gd 与 scripts/battle.gd。 [黄泥冈出征对照](../qa/battle_entry_timing_20261116/windows_huangnigang_prepared_map_fb1da805.json) [六入口十分钟收据](../qa/battle_entry_timing_20261116/windows_candidate_fb1da805_mode_soak_600.json)

## 2026-11-24 PC 本局信息复制与剪贴板占用反馈

暂停和结算的「复制本局信息」在 Windows 确认能读回时显示已复制。剪贴板被占用时显示「复制失败，点此重试」。原候选在占用时会误报成功。候选 acc67e63 通过独立不可见窗口站复测，受控占用时外部读回为空，按钮正确提示重试。解除占用后，暂停和结算四语共 8 次实际点击，Windows UTF-16 文本经换行归一后与对应本局信息逐份一致。两轮的交互桌面剪贴板序号和格式数量均一致。测试使用 1280×720 隔离原生窗口和受控战报，结算面板由验收场景打开。 [Windows 剪贴板验收收据](../qa/battle_entry_timing_20261116/windows_feedback_clipboard_retry_acc67e63.json)

## 2026-11-24 最新 Windows 候选六入口十分钟整合验收

候选 bdafa9ee 在 1280×720 Vulkan Forward+ 隔离 Windows 窗口以正常速度运行 600.995 秒，六入口共进退 95 次。实战活动 95/95，对应节点释放 95/95。战役进度字节一致。最差完整分钟 P95/P99 为 12.688/32.117 毫秒。收尾时工作集与私有字节较首轮分别变化 +33.5、+39.8 MiB，孤立节点 0 个。十分钟验收通过。黄泥冈单次进场最长绘制间隔为 406.7 毫秒。 [六入口长测收据](../qa/battle_entry_timing_20261116/windows_candidate_bdafa9ee_mode_soak_600.json)

## 2026-11-24 最新 Windows 候选八章续玩回归

候选 bdafa9ee 用正式 Build 26873421 先前实机生成的八份开局档逐章继续。通过原小地图指令移动同一战场单位，再从暂停保存。独立进程读回新档，核对原部队、血量、位置、路径、军资、地形摘要和任务事件。16 个隔离离线 Windows 进程共通过 200 项，原始首代槽与首代账本逐份按 SHA-256 复核一致。 [八章隔离成品回归](../qa/battle_entry_timing_20261116/windows_current_public_26873421_campaign_migration_bdafa9ee.json)

## 2026-11-24 高俅关 PC 任务栏付费重募刘唐

载刘唐的船沉没后，PC 任务栏可点「付费重募刘唐」。忠义堂按正常费用排队，玩家可继续指挥已选中的部队。资源不足沿用训练提示。成功排队后收起按钮，训练完成才在岸上出阵。

Windows 候选 bdafa9ee 从正式 Build 26873421 来源的双船撤离档继续。按普通玩家指令迎敌，原载船被官船击沉，火攻战果保留。960×540 的四语按钮均处于可点击区域。保存待重募状态并独立重启，实际点击支付 175 金、34 木，原选择和镜头保持，额外触发仍只扣一次费用。在训练途中再存，独立重启后实际出阵一人并正常收兵，演义 3/4。再次继续时，已结算旧槽被拦截。四个隔离离线 Windows 成品进程共通过 68 项。战斗使用四倍速自动指令，资源不足单独用受控点击验证。 [Windows 验收收据](../qa/campaign_naval_recovery_20261116/windows_gao_recruit_liu_tang_bdafa9ee.json)

## 2026-11-24 高俅接应船沉没后的 Windows 续玩

从 Steam Build 26873421 来源的已撤船档正常继续，送仍载刘唐的阮小二船进入交战水域。官船在 585.95 游戏秒击沉原船，火攻撤离保留。原忠义堂支付 175 金、34 木，在重募排队时用暂停菜单保存。独立重启保留原队列、计时、资源和火攻战果，于 627.22 游戏秒观察到一名新刘唐出阵，随即正常收兵，演义 3/4。第三进程拒绝已结算旧槽，战役记录与存档指纹一致，关闭提示后返回主菜单。三次隔离离线 Windows 成品进程通过 41 项，使用四倍速自动下达正常玩家指令。 [Windows 验收收据](../qa/campaign_naval_recovery_20261116/windows_gao_late_loss_resume_2656b5f0.json)

## 2026-11-24 Windows 六入口内存采样对照

短测结束私有内存，5efd3fb0 为 2011.0、2022.9 MiB，2656b5f0 为 2010.8、2017.7 MiB。四次首次观察到 128 MiB 私有提交区的返回点依次为经典驻守、自定义驻守、经典驻守、高俅关。四次高俅首进的区间还各新增 8 个 32 MiB 私有提交区。采样粒度为相邻两次返回菜单间隔，分配归属仍待定位。

已有两次十分钟长测的结束私有内存约为 2053.9、2044.8 MiB，首轮返回时相差约 125.5 MiB。短测用于定位变化时点，2656b5f0 的原十分钟内存回落判定继续为未通过。 [Windows 内存采样与原长测对照](../qa/battle_entry_timing_20261116/windows_classic_defense_memory_checkpoints_2656b5f0.json)

分帧候选 2656b5f0 的六入口长测使用冻结的七个成品文件；逐分钟帧时、战场资源释放和存档摘要见收据。 [六入口十分钟收据](../qa/battle_entry_timing_20261116/windows_candidate_2656b5f0_mode_soak_600.json)

Windows 经典驻守复用原本最后一帧加载画面。地图与布景先在场景树外准备，同一棵地图随后挂入正局。实测这一帧仍显示加载提示，战斗随机状态与 HUD 在挂入后初始化。覆盖相同的 30 波、开局部队和经济，七个实际入口覆盖世界初始化和首条移动。地形像素、网格、地形格和高度逐项一致，经典驻守的三套初始通行网格和布景也一致。在地图已准备、战局尚未挂入时换回主菜单，待挂入地图和战局释放，144 FPS 设置恢复，随后可正常重新进入。开发稳定分支采用 2656b5f0 的实现。 [经典驻守首帧与布局对照](../qa/battle_entry_timing_20261116/windows_classic_defense_prepared_map_2656b5f0.json)

当前 5efd3fb0 拆包候选的六入口原生长测核对冻结的七个文件、逐分钟帧时、战斗活动、存档和节点回收。 [六入口十分钟收据](../qa/battle_entry_timing_20261116/windows_candidate_5efd3fb0_mode_soak_600.json)

Windows 成品试验让地形首绘复用同一纹理的图集分格，并在拼网格时复用每格的两组 UV 坐标。四个另外带探针的进程中，地图首绘回调中位数 12.09 → 7.45 毫秒。七个实际菜单入口的地形像素、网格、地形格碰撞和高度摘要均一致，同时覆盖原逐格绘制。像素对照隔离地形层，固定材质时间。 渲染调整进入稳定分支，六入口长测结果已另行记录。 [配置菜单与地形首绘对照](../qa/battle_entry_timing_20261116/windows_custom_defense_terrain_first_draw_5efd3fb0.json)

试验 c6f3c895 的 Windows 拆包导入和导出通过。稳定分支沿用当前候选的短句登记实现。短句格式校验按当前登记批次复用，保留四语表、冲突检查和原子写入。隔离成品和源码对照摘要随验收记录保留。 [十分钟验收](../qa/battle_entry_timing_20261116/windows_candidate_49a27a43_mode_soak_600.json) [黄泥冈四进程对照](../qa/battle_entry_timing_20261116/windows_huangnigang_phrase_format_c6f3c895.json)

Windows 候选 49a27a43 通过 Godot 4.6.3 冻结导入和拆包导出，七个成品文件通过哈希复核。新增按钮沿用原开枷任务、三秒读条及战役保存字段。四语分片的运行条目一致，八章存档声明检查通过。 [Windows 大名府开枷验收](../qa/campaign_coordination_20261116/windows_daming_pc_unlock_49a27a43.json)

Windows 候选 5935f70f 的冻结导入与拆包导出通过。新增任务按钮沿用章节按钮白名单和原手动任务令，继续使用同一战役保存字段。术语分片九条与运行目录新增条目逐项一致，八章声明检查通过。 [Windows 江州解缚验收](../qa/campaign_pursuit_20261116/windows_jiangzhou_pc_rescue_5935f70f.json)

Windows 候选 dfe197b3 的十分钟检查使用七个冻结成品与隔离离线档。探针记录常规路线的绘制间隔、阶段节点、实战活动、返回后的节点和进程内存，每分钟帧时独立核对。 [十分钟验收收据](../qa/battle_entry_timing_20261116/windows_candidate_dfe197b3_mode_soak_600.json)

本机以 Steam Build 26873421 与 Windows 冻结候选 dfe197b3 的七个成品文件哈希为基准。四个独立离线进程按正式版、候选、候选、正式版运行，1280×720、Vulkan Forward+、60 FPS 上限。计时通过生产菜单信号和战场右键处理器完成，原始报告与日志的 SHA-256 随收据保留。 [成品进场收据](../qa/battle_entry_timing_20261116/windows_entry_compare_26873421_dfe197b3.json)

## 快活林接店与终局核对

饮酒、到店和退店动作均使用原旗标及实时战斗规则。接店的第 2 代存档保留施恩的命令和原游戏身份，独立进程继续后按原账本完成结算。 [Windows 通关验收](../qa/campaign_counter_window_20261116/windows_kuaihuolin_pc_duel_terminal_dfe197b3.json)

## 快活林开场任务按钮

开场行军沿用原旗标的移动意图与存档。路线按钮从旧档的现存动作和酒望状态恢复。饮酒仍按原到场判定增攻，决斗阶段清除开场按钮。 [Windows 验收收据](../qa/campaign_counter_window_20261116/windows_kuaihuolin_pc_road_dfe197b3.json)

## 高俅撤船与押堂存档衔接

复用已验收的第 3 代档和原出征身份。第 4 代保存普通岸军和俘虏移动路径及命令关联，独立启动以原路径完成。同局自然终局后，继续入口按原账本拒绝旧槽。 [Windows 结算验收](../qa/campaign_fire_readiness_20261116/windows_gao_pc_terminal_9289bd84.json)

## 高俅火攻后的撤船与返港

两个 PC 任务按钮沿用已登记的任务旗标、实走路径和现有的移动意图保存。撤离等两船到位再开始办理，靠岸检查仍由原关卡执行。旧档的原船、原乘员和原账本继续恢复。 [Windows 验收收据](../qa/campaign_fire_readiness_20261116/windows_gao_pc_naval_retreat_9289bd84.json)

## Windows 经典驻守旧档身份

经典 30 波只接受已核对的 Build 26873421 内容与拆包身份。恢复及再存沿用原身份和账本。其他历史经典档身份仍按原规则拒绝，原有战役兼容规则继续生效。 [Windows 续玩验收](../qa/battle_entry_timing_20261116/windows_classic30_public_26873421_migration_6164ba82.json)

## Windows 正式版存档兼容

候选 11118952 使用验收过的正式版内容与拆包身份恢复战役原档。八章验证覆盖阵容、血量、路径、资源、地形和任务事件，第二代存档沿用原版本身份。 [八章 Windows 验收](../qa/battle_entry_timing_20261116/windows_current_public_26873421_campaign_migration_11118952.json)

## 大名府火号复用任务行军

新按钮使用已有任务行军与到场读条，保存按钮标识和原行军状态。Windows 继续入口补入正式 Build 26873421 的内容与拆包身份，使用原章运行账本。兼容已在大名府真实读档与再存中验证。 [Windows 成品验收](../qa/campaign_coordination_20261116/windows_daming_send_fire_11118952.json)


## 大名府恢复乔装后接回火号路线

补验复用原乔装恢复档及运行账本的隔离副本，后续按普通玩家入口继续与结算。 [Windows 成品验收](../qa/campaign_coordination_20261116/windows_daming_cover_to_victory_55c580d5.json)


## 大名府乔装进度使用现有计时

PC 角色面板读取原有盘查和恢复字段。实际进度和提示采用同一个安全屋范围与恢复时长。存档继续沿用原角色字段。 [Windows 成品验收](../qa/campaign_coordination_20261116/windows_daming_disguise_55c580d5.json)


## Windows 寻路烘焙成品复验

逐格对照包只切换 GameMap 源码。按行版复用当前 Windows 候选。镜头和按键观测收集完毕后，用同一地形在新建地图节点上单独测编译后的烘焙函数。 [Windows 成品对照](../qa/battle_entry_timing_20261116/windows_compiled_nav_bake_93b2e9bd.json)


## 祝家庄撤离险情随战场状态刷新

桌面任务每半秒按存活且尚未归营的伤员、实际受击计时与当前视野计算提示。定位按钮复用任务栏的稳定标识和摄像机入口，收起时用同一结果显示顶部军情。顶部提示缓存登记为临时界面字段。存档沿用既有任务描述，继续战斗后随战场状态刷新。 [Windows 存读验证](../qa/campaign_siege_20261116/windows_zhu_evacuation_danger_93b2e9bd.json)


## 祝家庄偏门定位随既有任务恢复

任务状态从原孙立指令、当前接应任务及偏门开放事件计算。新定位使用任务栏已有的稳定按钮标识和恢复机制。关卡存档字段沿用原格式。 [Windows 任务验收](../qa/campaign_siege_20261116/windows_zhu_side_handoff_2f60fd63.json)


## Windows 直接重载战场使用启动校验结果

当战场没有收到主菜单提交的入口身份时，导出的 Windows 版先从 ContinueFlow 重新核对启动身份。该结果有效时用于初始化新的战斗和随机状态。无有效结果时继续完整文件身份检查。 [重开与下一关验收](../qa/battle_entry_timing_20261116/windows_campaign_reentry_a1bd61b0.json)


## 战场桌面鼠标事件坐标

战场在处理桌面鼠标按钮时，把视口事件位置换算成战场坐标，供左右键共用。设备标识为触屏模拟时沿用原指针路径。移动落点、选人规则和编队字段沿用原逻辑。 [Windows 点选回归](../qa/battle_entry_timing_20261116/windows_pc_left_click_event_position_48a6082d.json)


## Windows 编队镜头采用当前选中成员

编队双按复用战场现有选择过滤结果定位镜头。编队记录和存档字段沿用原格式。验收使用正常菜单、桌面视口数字键和出驻军的生产接口。 [原生编队复测](../qa/battle_entry_timing_20261116/windows_pc_control_group_camera_7e775856.json)


## Windows 操作提示随抽屉刷新

HUD 的抽屉切换函数复用现有的操作提示刷新。既有触屏、战报浮窗和开关状态参与同一可见性判定。战斗中在信息抽屉勾选「在主界面显示操作提示」，收起抽屉后会立即显示键鼠提示。再次打开抽屉会隐藏提示，关闭开关后收起仍保持隐藏。 [验收收据](../qa/battle_entry_timing_20261116/windows_keyboard_help_after_drawer_9c2b299d.json)

## Windows 黄泥冈地面图集读取

主菜单的 Windows 战役加载读取黄泥冈布景时，同时请求七个地面小景共用的图集。各个小景沿用原有路线和裁切信息，重新进场时沿用已读取的资源。Windows 开发候选 f6d0dbf5 采用这项调整。 [Windows 验收收据](../qa/battle_entry_timing_20261116/windows_ground_atlas_attach_f6d0dbf5.json)

## Windows 共用地表读取时机

两版的 6,574 个运行输入仅主菜单脚本有差异。对照版在 Windows 成品的主菜单首次绘制后复用共用地表预读，导出仍采用原有拆包布局。候选 e66d5047 采用这两张贴图的提前读取。进场的最长绘制间隔仍需单独处理。 [Windows 验收收据](../qa/battle_entry_timing_20261116/windows_startup_surface_prefetch_e66d5047.json)

现行 Windows 候选采用逐像素生成的地形贴图。批量生成 RF 高度图和 RGBA8 地表图的本机实验附有逐字节对照、原生进场复测和旧档兼容记录。 [地形与成品对照](../qa/battle_entry_timing_20261116/windows_terrain_images_8ede7f8d.json)

祝家庄 PC 的偏门快捷命令使用原任务和移动凭证，关卡存档字段沿用现有格式。Godot 4.6.3 在 Windows 隔离档案运行 `--script res://qa/campaign_siege_20261116/side_dispatch_probe.gd` 可复验四语布局、重复点击、堵路、停止和真实抵达。成品另验证偏门命令的途中保存及独立继续。 [祝家庄验收收据](../qa/campaign_siege_20261116/windows_zhu_side_dispatch_5b4b89ea.json)

地图寻路烘焙改为按行合并相同地形。使用 Godot 4.6.3 和隔离档案，把 STOCKADE_QA_OUTPUT 设为可写 JSON 路径，运行 --headless --script res://tools/stockade_navigation_qa.gd，可复验驻守门墙、水陆格与同尺寸地图重烘焙。 [寻路对照与入口短测](../qa/battle_entry_timing_20261116/windows_map_bake_row_spans_20261124.json)

Steam Windows 正式 Build 26873421 已核验。发行来源 `ee9f29f5`，七文件完整干净下载，原生隔离启动通过。四语补丁说明已公开。 [发布与验收](STEAM_UPDATE_20261124.md)

当前 Windows 离线试玩候选为 `ee9f29f5`。完整解压，保留同目录的 EXE 与 PCK，再运行 `Start Local Playtest.cmd`。ZIP 全量回读和干净解包启动通过。 [开场读取与进场数据](../qa/battle_entry_timing_20261116/windows_opening_portrait_entry_ee9f29f5.json)

上一 Windows 离线试玩候选 `42604585` 已通过 ZIP 全量回读、干净解包启动和缺失 PCK 提示。完整解压，将 EXE 与 PCK 放在同一目录，再运行 `Start Local Playtest.cmd`。 [Windows 空车装货验收](../qa/campaign_transport_groups_20261116/windows_empty_cart_dispatch_42604585.json)

104ae848 的本地拆包版可用于六入口进退复查。隔离实窗、95 次活动与节点释放通过，第三分钟帧时超标已记入报告。 [六入口原生长测](../qa/battle_entry_timing_20261116/windows_mode_soak_600_104ae848.json)

上一 Windows 拆包试玩候选为 `104ae848`。完整解压后运行 `Start Local Playtest.cmd`，EXE 与 PCK 留在同一目录。私有成品构建器可用 `--split-pck` 选择 `Windows Steam Split` 预设。 [Windows 拆包验收](../qa/battle_entry_timing_20261116/windows_split_payload_and_resume_104ae848.json)

Windows 首次出征使用原主菜单和隔离档验收，通过左键选关、正常开战与右键下令。 [启动与出征收据](../qa/battle_entry_timing_20261116/windows_fresh_process_startup_bf99bd12.json)

从最新版离线试玩 ZIP 的干净解包复验六入口进退、回收与十分钟帧时。六文件运行前后摘要一致，原生窗口不切换系统桌面。 [十分钟成品收据](../qa/battle_entry_timing_20261116/windows_mode_soak_600_bf99bd12.json)

连环马完整演义在现有 Windows 1ccb8af6 包通过。使用普通玩家保存与继续接口，维持原关卡状态和运行身份。 [Windows 验收收据](../qa/campaign_cavalry_escort_20261116/windows_lianhuanma_all_four_seals_1ccb8af6.json)

上一 Windows 内嵌试玩候选为 `fb368b0f`。解压后运行 `Start Local Playtest.cmd`。新版原生启动、背景音乐和干净解压启动已通过。 [Windows 启动与音频验收](../qa/battle_entry_timing_20261116/windows_startup_music_and_pack_fb368b0f.json) · [上一版连环马续玩验收](../qa/campaign_cavalry_escort_20261116/windows_lianhuanma_southern_siege_bf99bd12.json)

前一 Windows 离线试玩候选为 `94629f93`。解压后双击 `Start Local Playtest.cmd`，用同一编号继续。快活林复用任务按钮白名单、普通移动命令与原到场办理。 [Windows 验收收据](../qa/campaign_counter_window_20261116/windows_shop_handover_94629f93.json)

前一 Windows 离线候选为 `201c2c5f`。完整解压后双击 `Start Local Playtest.cmd`，使用同一编号继续本包存档。江州的任务按钮通过关卡白名单保存，二人的移动令沿用普通右键的单位路径和任务凭证字段。 [Windows 验收收据](../qa/campaign_pursuit_20261116/windows_jiang_boarding_201c2c5f.json)

前一 Windows 离线候选为 `cf173596`。完整解压后双击 `Start Local Playtest.cmd`，使用同一编号继续本包存档。继续流程在内存记录所读存档的 SHA-256，与当前存档一致时直接进入既有保存事务。 [本地包目录](DIRECTORY_INDEX.md) · [Windows 验收收据](../qa/battle_entry_timing_20261116/windows_same_checkpoint_resave_cf173596.json)

前一版本从正常 Windows 离线玩家入口补验经典驻守全 30 波。自动驱动沿用正常建造、训练及技能指令。三次实战续玩与胜利后两次旧档拦截通过。 [Windows 经典驻守收据](../qa/classic30_continue_20260909/windows_full_cf173596.json)

野猪林护送按钮注册在关卡呈现白名单，依原移动凭证和路径办理任务。 [Windows 野猪林验收](../qa/campaign_escort_arrival_20261116/windows_escort_shortcuts_42f13534.json)

Windows 战役用到共享地面小景后，环境素材解析器保留一张图集的引用，小景素材仍从原关卡清单解析。 [Windows 黄泥冈验收](../qa/battle_entry_timing_20261116/windows_ground_overlay_atlas_a8ba93b8.json)

黄泥冈布景分段使用临时继承探针，保留候选 `913ee3ec` 的 Windows EXE 字节。收据按每次进场保留战斗、地图环境和布景时间戳。 [分段诊断收据](../qa/battle_entry_timing_20261116/windows_huangnigang_environment_spans_913ee3ec.json)

现有性能工具可使用 CAMPAIGN_SOAK_ENTRY_SIGNALS=1 记录进场过程、物理帧及绘制前后回调，并为每次进场附加可与 Windows 计数对齐的时间戳。短检验证了可选开关及数据输出。 [Windows 混合入口分段收据](../qa/battle_entry_timing_20261116/windows_mixed_entry_phases_913ee3ec.json)

Windows 候选 913ee3ec 补验黄泥冈强夺。吴用在实战中倒下，原第 2 车带两担落地。暂停保存并独立重启后，晁盖接回同一辆重车，公孙胜为第 3 车装货。任务栏点一次后两车各到原交付点，随后完成七车十一担并收拢幸存者，基础胜利、演义 0/4，终局旧档拦截通过。三个隔离 Windows 进程共 47 项。使用已有离线试玩包，真人体验和本候选 Steam 云档待验。 [Windows 强夺接力验收](../qa/campaign_transport_groups_20261116/windows_force_relay_dispatch_913ee3ec.json)

黄泥冈批量交付与正式版酒计旧档在前一候选 913ee3ec 验收。 [Windows 黄泥冈验收](../qa/campaign_transport_groups_20261116/windows_loaded_cart_dispatch_913ee3ec.json)

大名府操作专项的 Windows 本地试玩包为 5256f8d3。解压后双击 Start Local Playtest.cmd，选择分配的独立档案编号。大名府撤离快捷指令和原正式强攻旧档已在该包验收。 [Windows 大名府验收](../qa/campaign_wounded_selection_20261116/windows_daming_evacuation_5256f8d3.json)

前一版 Windows 本地试玩包为 91ab70df。解压后双击 `Start Local Playtest.cmd`，选择 1、2 或 3。各编号使用独立本地档案。暂停菜单可保存退出，同一编号重新启动后在主菜单继续。 [本地试玩与八章兼容收据](../qa/battle_entry_timing_20261116/windows_playtest_and_legacy_26752476_91ab70df.json)

Windows 候选 91ab70df 使用 Godot 4.6.3 导入和导出，退出 0、错误 0。江州快捷撤回沿用任务按钮白名单和单位移动字段，六文件运行前后摘要相同，新增八条四语词条通过严格构建。 [Windows 成品验收](../qa/campaign_pursuit_20261116/windows_jiang_return_party_91ab70df.json)

祝家庄快捷归营使用既有任务按钮白名单和单位移动字段。新增七条四语词条严格构建通过，词库共 5179 条。Windows 候选 a7529752 使用 Godot 4.6.3 导入、导出，退出 0、错误 0，验证前后核对六文件。 [Windows 成品验收](../qa/campaign_siege_20261116/windows_zhu_wounded_return_a7529752.json) [定向检查](../qa/campaign_siege_20261116/README.md#pc-一键送伤员回前营)

在高俅一键押送的 Windows 包复验六入口进退、回收与十分钟帧时。六文件运行前后摘要一致，原生窗口不切换系统桌面。 [十分钟成品收据](../qa/battle_entry_timing_20261116/windows_mode_soak_600_f6eab724.json)

Windows 候选 f6eab724 用 Godot 4.6.3 导入并导出，退出 0、错误 0。验证前后核对六个包文件。押送复用既有单位移动和元数据存档结构，任务面板按白名单存读按钮。新增七条四语词条通过严格目录重建。 [Windows 验收收据](../qa/campaign_fire_readiness_20261116/windows_gao_one_click_escort_f6eab724.json)

Windows 候选 bbe6fc01 用 Godot 4.6.3 导入、导出，退出 0、错误 0。运行前后核对六个包文件。等待押俘沿用既有单位路径和移动指令字段，新增三条四语词条经过严格目录校验。 [Windows 验收收据](../qa/campaign_fire_readiness_20261116/windows_gao_shore_escort_bbe6fc01.json)

Windows 候选 dbff5ccd 用 Godot 4.6.3 导入、导出，两步退出 0、错误 0。大营破后出击沿用原任务事件和波次，保持章内存档结构。六条本地化通过严格目录生成校验。 [Windows 验收收据](../qa/campaign_cavalry_escort_20261116/windows_lianhuanma_camp_fall_dbff5ccd.json)

Windows 候选 025ef7ad 用 Godot 4.6.3 导入、导出，退出 0、错误 0，验收前后六个发布文件逐项核对。新增八条本地化，经严格目录重建核对。沿用原归营判定和任务按钮保存格式。任务面板滚动位置沿用现有存档字段，HUD 隐藏时先保留偏移，等布局可用再应用。共享任务面板源码回归 224 项。 [Windows 验收收据](../qa/campaign_siege_20261116/windows_evacuate_camp_025ef7ad.json)

Windows 候选 f47fb1e0 用 Godot 4.6.3 导入并导出，两步退出 0、错误 0。冻结运行输入只更新江州脚本、存档字段分类、任务按钮白名单和四语目录，六文件指纹在运行前后通过核对。新增按钮引用登记为临时界面字段，八章存档字段检查通过。旧档沿用已有战斗格式，恢复战斗后由关卡补齐缺少的按钮。四条四语词条经严格目录生成校验。 [Windows 验收收据](../qa/campaign_pursuit_20261116/windows_jiangzhou_shore_selection_f47fb1e0.json)

Windows 候选 `cbf5fd2c` 已用 Godot 4.6.3 重新导入并导出，两个步骤退出 0、错误 0。已复核成品的六个文件。梁山 PNG 校验共享原缓存，每次最多收取一条待处理请求。 [Windows 预校验收据](../qa/battle_entry_timing_20261116/windows_defense_scenery_preview_cbf5fd2c.json)

Windows 源码和私有长测入口默认 600 秒，至少 10 个完整分钟才计完整验收。PowerShell 输出保留原生告警，短测可作为工具调试。已用七个 PowerShell 包装层用例核对默认、指定时长、调试和错误结果。原生成品包和逐分钟门槛以独立实跑为准。 [十分钟成品收据](../qa/battle_entry_timing_20261116/windows_mode_soak_600_7ea5b5d3.json)

Windows 候选 `7ea5b5d3` 已用 Godot 4.6.3 导入与导出，两个步骤退出 0、错误 0。纯脚本改动，运行包共六文件。预校验使用原 SHA 路径和缓存，最多涉及 15 张 512×512 PNG，按 RGBA8 基级估算 15 MiB。样本来自隔离 Windows 离线窗口。Steam 前台、物理键鼠与长时内存回落另验。 [Windows 对照收据](../qa/battle_entry_timing_20261116/windows_gao_scenery_calibration_preview_7ea5b5d3.json)

Windows 本地候选 `58cbcdb5` 用 Godot 4.6.3 重新导入和导出，两个步骤退出 0、错误 0。相比 `83f62108` 冻结输入只改动 `scripts/ability_visuals.gd`。六文件指纹在原生进场与旧档复验前后均一致。 [Windows 验收收据](../qa/battle_entry_timing_20261116/windows_skill_visual_initialization_58cbcdb5.json)

Windows 本地候选 `83f62108` 用 Godot 4.6.3 导入与正式模板导出，两个步骤退出 0、错误 0。冻结包输入相对 `d08f639b` 只有 `scripts/workshop_content.gd` 一项改动，六文件指纹在原生 ABBA 运行前后均一致。测试在隔离 Windows 窗口离线进行。候选包未提交 Steam，正式客户端前台实测仍待补。 [原生进场收据](../qa/battle_entry_timing_20261116/windows_custom_config_decode_83f62108.json)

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

Windows 在英雄抬手时后台合成技能音效。在结算时使用已就绪音频，临时来不及生成时同步播放。高俅第 7462 个物理步，吴用、公孙胜和刘唐三段音效主线程合计由 17.181 ms 降至为 0.155 ms，整组技能结算由 23.633 ms 降至 4.319 ms。两侧 170 个逐秒战况点一致，28 项源码检查通过。技能特效、伤害、冷却和播放时机沿用原入口。 [分段与复测](../qa/campaign_sustained_performance_20261116/windows_ability_audio_57adb5e2.json)

野猪林将左键选中鲁智深和右键林边移动的提示放到顶部状态条，任务栏收起时也有当前操作。下令后显示原距离状态，过近、过远时优先显示战术警告。存档记录原距离状态，续玩时直接显示战术信息。四语源码状态共 44 项通过。真人首玩仍待记录。 [源码状态检查](../qa/battle_entry_timing_20261116/windows_yezhulin_first_order_guidance_source_20261119.json)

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

31c567ed 的祝家庄正攻与断援走偏门两条路线均从实际菜单打到胜利，各通过 13 项，含四语重玩建议。本次正攻遇南营三队，演义 1/3；偏门接应遇一队，演义 3/3。暂停与结算反馈在 720p、1080p 实窗各通过 24 项。 [路线结果](../qa/campaign_siege_20261116/windows_native_routes_31c567ed.json) · [四语反馈](../qa/battle_entry_timing_20261116/windows_feedback_rendered_31c567ed.json)

31c567ed 从干净解压目录接入 Build 26735223 的八章旧档样本，每章继续、再存、独立重启通过。野猪林另外验证终局和旧槽拒绝。18 个隔离进程通过，旧槽与本局账本保留。 [八章旧档](../qa/battle_entry_timing_20261116/windows_player_legacy_matrix_31c567ed.json)

31c567ed 完成高俅十分钟样本，三波水陆战和 13 项完整性检查通过。P95/P99 为 21.930/28.943 ms，P95 高于 16.7 ms 目标。 [原生水战](../qa/campaign_sustained_performance_20261116/windows_water_600_31c567ed.json)

Windows 本地导出 c7312fe7 从空白档完成野猪林首次指令、保存、独立重启、原队伍四人出林和演义 3/3；终局后再次进菜单按原规则拒绝旧槽，存档与战役进度摘要一致。五进程共 111 项通过。 [野猪林验收](../qa/battle_entry_timing_20261116/windows_yezhulin_route_c7312fe7.json)

Windows 候选 31c567ed 完成六入口短测，14 次进出均释放战场，存档保持原状态。 [实窗对照和六模式短测](../qa/battle_entry_timing_20261116/windows_gao_idle_prefetch_abba_31c567ed.json)

c7312fe7 的正常速度十分钟水战完整性通过，P95/P99 为 21.902/26.411 ms。P95 高于 16.7 ms 目标，保留新版测试和旧包全部对照。 [新版水战](../qa/campaign_sustained_performance_20261116/windows_water_600_c7312fe7.json)

高俅在 Windows 加载画面出现后后台读取刘唐、吴用、公孙胜和喽啰的开场站姿。源码对照验证四条正常绘制路线的帧、图集、坐标和方向判定一致。原生四次冷进对照中，场景就绪到绘制前中位数 154.055 → 98.565 ms，点击到首帧 673.240 → 645.720 ms，加载提示 53.705 → 64.590 ms。四组资源提交后可正常退出。 [原生对照](../qa/battle_entry_timing_20261116/windows_gao_idle_prefetch_abba_31c567ed.json)

f4383f2d 同包十分钟水战复测 P95 为 12.741 ms，达到 16.7 ms 目标。前一轮同包为 18.686 ms，两轮 605 个逐秒战况点一致。两轮高俅冷进也确认首帧成本集中在刘唐、吴用、公孙胜和喽啰。 [复测](../qa/campaign_sustained_performance_20261116/windows_water_600_retest_f4383f2d.json) · [角色分段](../qa/battle_entry_timing_20261116/windows_gao_opening_units_f4383f2d.json)

梁山台地首轮绘制共享岩壁图集、纹理坐标和碎石贴图。两套 Windows 渲染配置均通过原始绘制命令与网格逐项对照。高俅短测的四次对照显示帧时波动，十分钟性能仍待达标。 [绘制对照](../qa/battle_entry_timing_20261116/windows_terrace_texture_reuse_20261119.json) · [水战短测](../qa/campaign_sustained_performance_20261116/windows_water_165_abba_20261119.json)

Windows 试玩包 f4383f2d 的高俅固定镜头水战覆盖 600.002 秒，三波交战和 13 项完整性通过，P95 为 18.686 ms，超过 16.7 ms 目标。随机驻守和高俅的首帧分段显示，场景就绪后的主要等待位于绘制前信号之前，继续定位该区间。 [水战帧时](../qa/campaign_sustained_performance_20261116/windows_water_600_f4383f2d.json) · [首帧分段](../qa/battle_entry_timing_20261116/windows_first_draw_f4383f2d.json)

Windows 黄泥冈、高俅和驻守的挂载诊断可用 `CAMPAIGN_SOAK_MOUNT_TRACE=1`。黄泥冈与梁山开场装饰的本地候选沿用加载页后台读取。黄泥冈广预读候选的冷进场退步，修订候选 f4383f2d 仅预读黄泥冈独立布景贴图，已完成原生六入口短测、上一正式版祝家庄续玩和 30 分钟模式切换验证，完整结果见 [原生长测](../qa/battle_entry_timing_20261116/windows_scenery_prefetch_soak_1800_f4383f2d.json)。 同一冻结版可从本地 Windows 候选目录走三编号试玩入口，包内六文件均已回读并通过独立启动。 [离线试玩包](../qa/battle_entry_timing_20261116/windows_playtest_package_f4383f2d.json) · [八章原生旧档](../qa/battle_entry_timing_20261116/windows_player_legacy_matrix_f4383f2d.json) · [窗口输入与反馈](../qa/battle_entry_timing_20261116/windows_input_and_feedback_f4383f2d.json) [进场预读与源数据](../qa/battle_entry_timing_20261116/README.md#2026-11-19-windows-出征布景预读)

高俅 PC 火攻任务可用 Windows 渲染执行 `tools/gao_fire_readiness_qa.gd`，Steam 禁用并使用独立档案。使用 `FIRE_FIXTURE_ONLY=1` 可只跑定向检查，`FIRE_LIVE_ONLY=1` 可只跑自动押俘。结果和截图保存在工程 `.godot/gao-fire-readiness/`。 [实跑记录](../qa/campaign_fire_readiness_20261116/README.md#2026-11-19-pc-火攻的当前目标)

Windows 模式切换自动化支持环境变量 `CAMPAIGN_SOAK_STAGE_TIMING=1`，用于记录进场、开战、战斗和返回的逐阶段慢帧计数。`CAMPAIGN_SOAK_MOUNT_TRACE=1` 加入挂载至首帧的时间戳。阶段归属按相邻渲染帧采样，见 [运行说明](CAMPAIGN_MODE_SOAK_QA.md)。

大名府 PC 火号的渲染验证用 `tools/daming_coordination_qa.gd`。在 Windows Godot Compatibility 渲染器以独立档案运行，先等启动身份就绪，再进入真实战场构造缺指挥者、可见守军、迷雾和火号到期状态。截图及报告落在工程的 `.godot/daming-coordination/`。 [实跑与验收记录](../qa/campaign_coordination_20261116/README.md#2026-11-19-pc-火号与南门接应)

Windows 本地试玩包 64965098 从六文件 ZIP 解压启动通过，试玩启动器的 P01、P02、P03 档案分开保存。Windows 战役旧档兼容表成对登记上一正式版本的内容标识与 EXE SHA-256，保存沿用原战斗身份。 [Windows 打包与续玩记录](../qa/battle_entry_timing_20261116/README.md#windows-候选-64965098)

当前 Steam Windows 正式构建 26752476 由冻结源码 `0f13370905b8b16937135510c8cc469998b39b99` 生成，Depot 5088121 的 Manifest 为 8273375024262905155。使用六文件发布清单核对线上下载，构建 26735223 为旧档兼容和回退基线。账号续玩、奖励和云档收据只保留验收结果。 [Windows 发布收据](../qa/steam_release_20261118/release_26752476.json)

0f133709 旧档矩阵使用本地 ZIP 干净解压的六个文件，经冻结清单摘要复核后在独立 Windows 档案加载。Steam 服务脚本和普通离线菜单准入来自原编译包，Steam 连接在隔离进程初始化时关闭。只复制已审核的第 1 代兼容样本和对应账本，验证再存、独立重启及原文件摘要。 [原生旧档矩阵](../qa/battle_entry_timing_20261116/windows_player_legacy_matrix_0f133709.json)

原生 Windows 的野猪林终局探针从先前离线存档的字节一致副本执行原有旗标命令，用原范围、本局账本第 3 代、战役进度和存档摘要验证正常胜利及独立重启后的旧槽拒绝。 [终局收据](../qa/battle_entry_timing_20261116/windows_yezhulin_terminal_0f133709.json)

Windows 野猪林中途续玩验证复用原生候选和原版 Steam 服务脚本，在隔离进程启动时禁止建立账号连接，随后测试普通离线玩家入口。采用两个独立进程，复读存档摘要和同一单位的剩余路径，并通过实际 Windows Esc 确认原指令复行。 [原生存读档收据](../qa/battle_entry_timing_20261116/windows_yezhulin_checkpoint_0f133709.json)

野猪林开局验收以 Windows 原生候选、空白离线档案和独立桌面走真实按钮。任务栏默认折叠，先展开再使用选择鲁智深的章内指令。半透明落点提示用实渲画面的颜色范围校验，并读回原指令序号、单位移动和自然任务变化。 [开局收据](../qa/battle_entry_timing_20261116/windows_yezhulin_opening_0f133709.json)

候选 0f133709 的十分钟高俅水战用该候选原生 EXE 在独立 Windows 桌面运行。复用固定镜头的经济、战斗指令和采样逻辑，并读取 Windows 进程内存。收据包括原生程序摘要、十分钟性能和本地 ZIP 六个成员的两种摘要。四语补丁说明与同一源码身份绑定。 [本地发版准备](../qa/campaign_sustained_performance_20261116/windows_release_perf_0f133709.json) · [四语草稿](STEAM_UPDATE_20261118_CANDIDATE_0f133709.json)

Windows 键鼠消息验收使用独立桌面，并按进程、窗口类名定位 Godot 主窗口。Compatibility 驱动还会生成辅助窗口，不能按首个同进程窗口判定。消息坐标按原生窗口与视口变换换算，验收读取实际指令序号、落点和暂停状态。 [原生收据](../qa/battle_entry_timing_20261116/windows_input_and_feedback_0f133709.json)

战役结算的 `campaign_debrief()` 行使用 `source`，有格式占位符时另传 `args`。结算以当局冻结的战果行重绘四语。祝家庄重玩建议及江州报信状态属于无参数行。针对实际结算 HUD 的回归覆盖无参数行、数字行和语言切换。 [两条路线和结算回归](../qa/campaign_siege_20261116/README.md#windows-原生两条路线及结算修复)

ef991d10 的冻结原生程序验收复用原生存档探针和八章第 1 代旧格式样本。后续两进程验证再次保存和重启，野猪林沿用旧正式版活跃账本。整合收据另记录同一编译包的十分钟水战、原生十分钟模式切换及逐帧尾部统计。六文件 ZIP 已放在 Windows 候选目录，逐文件流式校验、干净解压及原生无窗口启动通过。 [整合收据](../qa/battle_entry_timing_20261116/windows_integrated_ef991d10.json)

Windows 战役和驻守入口在加载覆盖层绘制后提交原异步美术请求。加载首帧和战场首帧单独量测，程序退出会复原加载阶段帧率限制。 [原生加载验证](../qa/battle_entry_timing_20261116/windows_loading_first_frame_ef991d10.json)

Windows Steam 预设使用的原生依赖由 `tools/build_steam_stats_reader.py` 重建，使用 Visual Studio x64、原锁定的 godot-cpp 和 Windows 的 bcrypt 系统库，构建后核对 `vendor/steam_stats_reader/provenance.json`。加速路径只产生同格式完整 SHA-256，Windows 源码环境仍支持 Godot 摘要回退。真实只读探针复用安装器创建的临时 `.godot` 目录。冷启动候选 c0a3b748 的冻结六文件、原生续玩、只读 Steam 及十分钟水战可在同一 [整合验收收据](../qa/battle_entry_timing_20261116/windows_candidate_c0a3b748.json) 回读。 [构建证据](../qa/battle_entry_timing_20261116/windows_sha256_bridge.json)

Windows 整合候选 89dfee7a 的六文件身份、十分钟水战及同一原生 EXE 的续玩回执见 [Windows 验收收据](../qa/campaign_sustained_performance_20261116/windows_pack_89dfee7a.json)。续玩驱动、资料目录和覆盖配置仅挂载在隔离副本。

Windows Steam 包复用单位美术的本局查询结果。`Art.set_runtime_alias()` 沿用原清理入口。金矿每个物理步保留原时钟，采矿震动期间才需要持续刷新画面。[定向对照](../qa/campaign_sustained_performance_20261116/README.md#windows-战役资源重绘与美术查找)

Windows 正式模板的同进程新战斗借用启动预读的身份并复核当前文件与原生依赖。空身份回落到完整后台扫描。只读续玩准入和保存边界继续使用各自验证路径。 [原生重进复验](../qa/battle_entry_timing_20261116/README.md#windows-同进程重进优化)

PC 战役反馈由 HUD 根据当前章节及战报生成，显示安装内容指纹并省去账号、旧槽和路径数据。四语位于 `assets/localization/battle_entry_review_20261116.json`。 [反馈文本验证](../qa/battle_entry_timing_20261116/README.md#windows-战役反馈文本)

高俅关跨章回顾从 `Campaign` 的江州正式胜利进度读取。同局两项达成由原战果投影记录在原有 CFG，旧最好单局可直接识别。[跨章验证](../qa/campaign_fire_readiness_20261116/README.md#pc-高俅关回忆江州)

连环马 Windows Alt 加右键拖动布阵沿用原单位移动和守备指令，拖线两端列为临时显示字段。保存时只保留已下达的移动和守备结果。ef991d10 的原生探针复用付费生产和原战斗，重启后核对同一批单位的站位及真实破阵，再完成自然胜利与终局旧槽拒绝。 [布阵验证](../qa/campaign_cavalry_escort_20261116/README.md#pc-钩镰手画线布阵)

祝家庄新局右键撞车护卫复用现有的部队命令和守备行为。`ram_escorts` 存在关卡组件中，保存两个原实体引用。精确旧正式版 `26735223` 的战役组件保留原字段。 [护卫验证](../qa/campaign_siege_20261116/README.md#pc-撞车指定护卫)

祝家庄正门牵制沿用原关卡计时、守军槽与任务事件。仅 Windows 新局登记牵制规则，旧战斗继续原守军行为。新增 `feint` 和 `returning` 属于已审计的关卡状态。四语词条在 `assets/localization/zhujiazhuang_route_status.json`。[定向与存读档](../qa/campaign_siege_20261116/README.md#pc-正门牵制和重玩建议)

PC 旧战役槽的兼容身份定义在 `scripts/run_campaign_save_version.gd`。保存和结算继续使用原局身份，原生载荷校验按当前安装执行。八章早期迁移夹具及原正式待应用结算已在独立 Windows 资料目录验证。源码宿主需导入快活林六张原画摊位，避免重建时采用缺图回退。 [旧档验证](../qa/battle_entry_timing_20261116/README.md#build-26735223-战役续玩兼容)

江州北哨报信使用 Windows 新局的既有任务事件和原守军槽。原战斗的路径、任务事件和追兵倒计时经现有连续存档读写。词库来自 `assets/localization/campaign_pursuit.json`。 [定向验证](../qa/campaign_pursuit_20261116/README.md#pc-北哨报信)

Windows 存档发布检查使用发行 EXE 的独立桌面和资料目录，按保存及重启两进程执行。编辑器宿主与原生模板提供的回调名称存在差异，原生结果须单独落档。 [原生保存验证](../qa/battle_entry_timing_20261116/README.md#windows-原生保存复验)

Windows 源码版可从「开始战役」进入八幕选章。正式版续玩入口复用原存档验证，读回成功时显示章节。野猪林首局移动提示只在新战斗启用。进场脚本现覆盖野猪林、祝家庄、驻守和 1v1，记录模式面板、场景绘制、可下令与首个右键回显。[验证入口与状态](../qa/battle_entry_timing_20261116/README.md#pc-战役入口首批)

Steam Windows 正式 Build 26735223 使用冻结源码 492e6437 的原六文件候选，Manifest 9099660322002044845。手机确认后 default 回读和四语公告通过。服务器隔离下载六文件和无窗口启动已通过。后续只读校验确认本机 Steam 已安装同一 Build、Manifest 及六文件。客户端启动与带账号战役终局另验，完整范围见[本批记录](STEAM_UPDATE_20261118.md)。

Steam 上传来源为冻结提交 492e6437 的原六文件候选，Build 26735223、Manifest 9099660322002044845。Preview 和服务器清单核对一致。正式分支、公告和客户端验收的续接状态见[本批记录](STEAM_UPDATE_20261118.md)。

Steam 正式版发版单绑定 Windows 冻结源码、发行载荷和回退 Build。复核六文件 SHA-1 和交付 ZIP SHA-256 后保留当前候选，实际上传之前重新确认正式分支回退目标。 [正式版发版单](STEAM_CANDIDATE_20261117.md#正式版发版单)

Android 触控离线验收从 Windows 候选的冻结源码导出。仅在私有导出中变更包名、更新器及平台依赖，重建 Android 内容身份，安装资料与正式包分开。 [Android 本地验收包收据](../qa/android_controls_performance_20260925/android_touch_candidate_492e6437.json)

正式 Build 26752476 的离线试玩在 Windows 候选目录的「PC试玩」，由先前的版本固定启动器生成。复制给试玩者时将启动器放在六文件解压位置旁。P01、P02、P03 各有独立 APPDATA、LOCALAPPDATA 和临时目录，启动时禁用 Steam。带 `--check` 可用 QA 档案做无窗口短检。 [当前试玩和安装验收](../qa/battle_entry_timing_20261116/windows_post_release_26752476.json)

当前 Windows 候选使用六文件的精确 EXE 交付副本。菜单短检由 Godot 宿主加载同一编译包，原生 EXE 另以分开的离线资料验证八章、驻守、清敌及主菜单。 [新版进场验证](../qa/battle_entry_timing_20261116/README.md#windows-修复候选的发版短检)

快活林的摊牌固定标识跟随原画摊位进入场景快照，仅在该关摊位接受。恢复按关卡工厂重建后比较保存字段，禁用其它节点的摊牌元数据。 [Windows 续玩记录](../qa/campaign_short_player_continue_20261117/README.md#windows-短篇续玩和快活林修复)

连环马在已验 SHA-256 的 Windows 编译包中核对两路波次、原骑兵和护军及其指令、教场和断援状态。外部探针替换平台入口条件，战斗、存读档和奖励仍用候选包原代码。 [连环马续玩收据](../qa/campaign_cavalry_escort_20261116/player_continue/windows_candidate_fa4084ff.json)

江州在已验 SHA-256 的 Windows 编译包中检查二人分次登船。外部驱动把保存点放在首人登船后，恢复及结算使用候选包的原代码。 [江州续玩收据](../qa/campaign_pursuit_20261116/player_continue/windows_candidate_fa4084ff.json)

高俅关用已验 SHA-256 的 Windows 编译包完成火攻押俘存读档与实际结算。外部探针替换平台入口条件，原船身份、押俘任务及奖励事务来自候选包。 [高俅关续玩收据](../qa/campaign_fire_readiness_20261116/player_continue/windows_candidate_fa4084ff.json)

大名府在已验 SHA-256 的 Windows 候选中验证实际保存、恢复、战斗和结算。外部离线探针只替换平台入口条件，原存读档和数据路径来自候选编译包。 [大名府续玩收据](../qa/campaign_wounded_selection_20261116/player_continue/windows_candidate_fa4084ff.json)

高俅帧时复用既有测试路线，固定窗口、镜头、随机种子和特效。编辑器宿主挂载校验过 SHA-256 的候选 EXE；三份外置探针只调整两处继承路径。逐帧原件及宿主依赖校验见收据。 [十分钟帧时收据](../qa/campaign_sustained_performance_20261116/windows_pack_fa4084ff.json)

Windows Steam 候选 fa4084ff 按追踪文件白名单重新导入并导出。在独立原生启动与精确编译包中核验，目录含原四个二进制和两个许可文件。 [本地候选验证](../qa/battle_entry_localization_20261116/windows_campaign_candidate_fa4084ff.json)

三章短篇结算沿用战斗结束时冻结的原始任务状态。黄泥冈到场人数与原收队条件共用出口半径，快活林的交还结果读取任务事件。文案源分属 campaign_escort_arrival.json、campaign_transport_groups.json 与 campaign_counter_window.json。 [短篇战果检查](../qa/battle_entry_localization_20261116/README.md#三章短篇的结算战果)

江州与高俅关的路线结算读原队伍、任务事件和旗标，按已有冻结报告机制换语重绘。词库源为 campaign_pursuit.json 与 campaign_flagship_escort.json。 [江州与高俅战果](../qa/battle_entry_localization_20261116/README.md#江州与高俅的路线结算)

大名府结算沿用既有南门、牢院、追兵与两条撤离事件，冻结单局战果供四语重新显示。没有新增存档字段，词库使用 campaign_coordination.json。 [大名府路线战果](../qa/campaign_wounded_selection_20261116/README.md#大名府结算的路线战果)

连环马的结算读取既有两路出击、剩余骑兵、断援事件、协同破阵数和擒将事件。列出的延迟为本局排定的出击时间减去初始时刻。四语取自 campaign_cavalry_escort.json。 [两路战果](../qa/campaign_cavalry_escort_20261116/README.md#连环马的两路结算战果)

Windows 候选沿用 Windows Steam 预设。候选 `04c8876b` 的实际祝家庄通关、四语结算和独立野猪林读档均使用同一编译包，Steam 接口采用隔离离线配置。 [整合候选收据](../qa/campaign_siege_20261116/windows_campaign_candidate_04c8876b.json)

祝家庄结算从已保存的战役状态生成三条路线战果，先冻结原句和参数，再按当前语言渲染。未增加存档字段。四语来自 campaign_siege.json，严格重建后保持既有 4,986 条译文。 [战果核对](../qa/campaign_siege_20261116/README.md#祝家庄结算的路线战果)

战役续玩任务栏的拉伸控件在原生挂载前后沿用锚点及偏移，固定锚点控件仍恢复尺寸。继续捕获并校验现有布局字段。组件夹具补齐当前 HUD 所用的触屏标志和底栏边界。 [读档布局收据](../qa/campaign_short_player_continue_20261117/native_entry_geometry.json)

Windows Steam 本地候选 `5acd8be2` 由 Godot 4.6.3 导出，原生启动与六件指纹已核对。精确编译包的续玩行为用离线平台替身走野猪林，三次独立进程沿用玩家入口和实际结算。 [候选收据](../qa/battle_entry_timing_20261116/windows_candidate_5acd8be2.json)

Windows 黄泥冈正常出征时，角色站姿之外也后台读取七名商贩及对白查找的吴用常服头像。结果进入原贴图预读缓存，英雄栏与剧情继续按原人物身份选图。 [黄泥冈首屏头像](../qa/battle_entry_timing_20261116/README.md#黄泥冈首屏头像后台读取)

Windows 4cc25919 采用 Godot 4.6.3 导入与 Windows Steam 预设导出。安装身份、原生离线启动、三条编译包入口和六文件指纹已核对。 [候选收据](../qa/battle_entry_timing_20261116/windows_candidate_4cc25919.json)

祝家庄的祠堂和地饰沿用关卡原路线与 PNG／AtlasTexture 解析。Windows 正常出征期间把其纹理加入已有地表读取队列，保存到场景就绪。 [祝家庄布景](../qa/battle_entry_timing_20261116/README.md#祝家庄开场布景贴图后台读取)

Windows 正常出征时，黄泥冈的七名商贩和祝家庄的林冲、六名俘虏在加载期间读取东南待机帧，通过现有动画解析缓存交给开场绘制。使用 Godot 4.6.3 与隔离档案复核缓存、原 SpriteFrames 和两关返回。 [祝家庄首帧](../qa/battle_entry_timing_20261116/README.md#祝家庄开场角色帧后台读取)

地表遮罩生成对墙基、台阶和码头的检查用一次局部网格，保留相邻保护。八章布局及自然和回退材质的对照由 Godot 4.6.3 运行。[复现与记录](../qa/battle_entry_timing_20261116/README.md#地表遮罩硬边复用)

`413b95bb` 的精确编译包支持六次连续开打和返回。固定本机 1280×720，按真实菜单与 HUD 测量。该次额外记录进入后最长绘制间隔，供定位战场挂载和首轮绘制停顿。[记录](../qa/battle_entry_timing_20261116/windows_mode_switch_413b95bb.json)

当前 Windows 本地候选 `413b95bb` 以 Godot 4.6.3 导出。精确编译包目录的四语词库与冻结输入逐字节一致，并含所需字体和许可。独立核对实际 Windows 原生离线启动。[收据](../qa/battle_entry_timing_20261116/windows_candidate_413b95bb.json)

大名府完整战报文案增加十二条，来自 `campaign_coordination.json`。严格重建与全库静态校验通过，既有 4,974 条译文逐项一致。运行检查覆盖隔离源码 HUD 和结算。[验证](../qa/battle_entry_localization_20261116/README.md#大名府战报四语)

江州旗标、救援记录及高俅举火和结局的十二条源句由战役分片生成。静态词库校验完成，已有 4,962 条译文逐项一致。实际 Windows 发行包与 Steam 仍待验证。[记录](../qa/battle_entry_localization_20261116/README.md#江州与高俅界面四语)

连环马两路战报由 `campaign_cavalry_escort.json` 提供六条完整源句。严格重建与全库静态核对通过，既有 4,956 条译文逐项一致。本次运行检查覆盖连环马战报和结算的四语切换。[验证](../qa/campaign_cavalry_escort_20261116/README.md#两路战报四语)

Windows 随机驻守会在加载首帧后保存偏好。旧配置恢复、原有事务及其他调用方默认调度沿用原入口。本地 Windows `e5bf9414` 六文件候选已有导出和原生启动收据。[验收](../qa/battle_entry_timing_20261116/windows_candidate_e5bf9414.json)

Windows 本地候选 `72952e43` 使用 Godot 4.6.3 的 Windows Steam 预设，原生 EXE 离线启动通过。另以编辑器宿主加载同一编译包，核对全部八章准入、野猪林续玩以及两条进场路线。实际 Steam 安装包前台与线上统计待验。[收据](../qa/battle_entry_timing_20261116/windows_candidate_72952e43.json)

Windows Steam 玩家战役准入现包含全部八章。野猪林、黄泥冈和快活林的隔离源码探针只替换平台启用判断，沿用玩家准入。Windows 发行包和 Steam 客户端待验。[三章验证](../qa/campaign_short_player_continue_20261117/README.md)

江州已加入 Windows Steam 玩家战役续玩范围。隔离探针仅替换平台启用判断，经过同一玩家关卡准入，已验证会合后保存、重启恢复、登船及结算后的旧档拒绝。实际 Windows 发行包与 Steam 客户端待验。[验证](../qa/campaign_pursuit_20261116/README.md#江州玩家续玩)

高俅已加入 Windows Steam 玩家战役续玩范围。Godot 4.6.3 在隔离环境仅替换 Steam 平台启用判断，沿用玩家关卡准入。验证原船载俘、主菜单续战及胜利后旧档拦截。实际 Windows 发行包和 Steam 客户端待验。[验证](../qa/campaign_fire_readiness_20261116/README.md#高俅玩家续玩)

大名府已加入 Windows Steam 玩家续玩范围。Godot 4.6.3 隔离源码只替换平台启用判断，经过同一玩家关卡准入。保存、独立恢复、结算和终局拒绝通过。实际 Windows 发行包和 Steam 客户端待验。[验证](../qa/campaign_wounded_selection_20261116/README.md#大名府玩家续玩)

连环马与祝家庄均已加入玩家战役续玩范围。本轮在隔离用户目录以 Godot 4.6.3 验证连环马暂停保存、主菜单恢复及胜利后旧档拦截。运行源码只替换 Steam 启用判定供离线验证，仍经过玩家关卡准入。Windows 新发行包和真实 Steam 客户端待验。[验收](../qa/campaign_cavalry_escort_20261116/README.md#连环马玩家续玩)

Windows Steam 版保存偏好复用启动校验的身份。每次复核可执行文件标记、挂载与原生绑定，源码环境走现有校验。[随机波次开战对照](../qa/battle_entry_timing_20261116/README.md#随机波次偏好保存与进场)

战役结算 Windows 本地候选按 `a51c3453` 封装，Windows Depot 六文件已核对。[Windows 结算候选回执](../qa/campaign_siege_20261116/settlement_integration/windows_candidate_a51c3453.json)

战役结算采用独立候选验证过的模块。发行事务范围由 `SteamRunPolicy.uses_campaign_transactions()` 声明。Windows Steam 的首次战斗入口可消费一次后台启动校验结果，复用时复核安装状态和文件标记。[战役结算源码整合](../qa/campaign_siege_20261116/README.md#战役结算源码整合)

离线结算候选调整 `continue_flow.gd`、`steam_service.gd` 和 `run_campaign_progress_coordinator.gd`。联机统计发布前回读原账号的本地结算凭证。[历史 Steam 结算的离线启动](../qa/campaign_siege_20261116/README.md#历史-steam-结算的离线启动)

独立结算候选基于 `4ac1218a` 和旧 `20261117_081141_c3c2eb2f`，记录 24 个覆盖文件的摘要。启动安装校验在后台执行。[结算中断候选复验](../qa/campaign_siege_20261116/README.md#现行版本的结算中断候选)

Windows 续玩样板使用 `2115c08f` 构建，Windows Depot 由四个构建文件与两份已核对许可证组成。[Windows 续玩候选回执](../qa/campaign_siege_20261116/player_continue/windows_candidate_2115c08f.json)

玩家续玩章节范围由 `scripts/run_official_restore_profile.gd` 声明，菜单与恢复事务共用该范围。首章样板为祝家庄。[祝家庄玩家续玩入口](../qa/campaign_siege_20261116/README.md#祝家庄玩家续玩入口)

战役中途档的驻守英雄上限偏好由 `scripts/run_slot_store.gd` 按存档类型校验，战役接受菜单可产生的四人或六人值。[从史诗驻守返回后的战役续玩](../qa/campaign_siege_20261116/README.md#从史诗驻守返回后的战役续玩)

祝家庄触屏提示来自 `scripts/levels/level3_zhujiazhuang_rts.gd`，四语源分片为 `assets/localization/zhu_touch_controls.json`。[祝家庄触屏操作](../qa/campaign_siege_20261116/README.md#前营采金接应与撤离的触屏提示)

连环马教场和下钩提示来自 `scripts/levels/level4_lianhuanma_rts.gd`，四语源分片为 `assets/localization/lianhuanma_drill_controls.json`。[教场阶段与触屏下钩](../qa/campaign_cavalry_escort_20261116/README.md#教场阶段与触屏下钩)

大名府查看栏与办理共用南门和牢院守军距离；仅查看栏限制玩家视野。词库分片 `daming_gate_controls.json`。[大名府夺门与开枷提示](../qa/campaign_coordination_20261116/README.md#火号后的夺门与开枷提示)

任务旗标绘制和组队轻点共用 `MissionMarker.RING_RADIUS`，实际到达与资格沿用任务引擎。高俅新增 11 条四语，来源 `gao_fire_controls.json`。[高俅举火与双船撤离](../qa/campaign_fire_readiness_20261116/README.md#触屏举火与双船撤离)

江州登船检查与查看栏共享 150 距离。仅查看栏按玩家视野筛选敌人，实际办理沿用原判定。五条四语来自 `jiangzhou_boarding_controls.json`。[江州登船提示](../qa/campaign_pursuit_20261116/README.md#登船点危险提示与触屏指令)

三个短篇补齐 18 条四语，分片 `campaign_short_controls.json`。黄泥冈「下一步」复用任务定位，快活林用实际技能名提示动作，野猪林按 HUD 模式显示拦棍和撤离指令。[三个短篇的任务提示](../qa/battle_entry_timing_20261116/README.md#三个短篇的任务提示)

任务栏根据 HUD 输入模式选用触屏或键鼠文案。六条四语文案来自 `campaign_touch_instructions.json`。触屏重叠旗标沿用现有任务令牌和右键指令入口。[触屏任务旗标](../qa/battle_entry_timing_20261116/README.md#触屏任务旗标与提示)

使用 `455f2c62` 构建 Windows Steam 本地候选。包含四语词库和黄泥冈接车、快活林冷却、大名府分批撤离恢复修正。[Windows 战役小修候选](../qa/battle_entry_timing_20261116/README.md#windows-战役小修候选)

黄泥冈掉车续玩复用自然战斗驱动，在未接手重车时走隔离菜单保存。恢复比较原车、原人及旗标，车轮转角按 Unit 约定重建。[黄泥冈重车落地后续玩](../qa/campaign_transport_groups_20261116/README.md#实战重车落地后续玩)

黄泥冈重车接手旗标与原车重合时，普通右键由战场输入继续走既有任务移动路径。关卡以活跃接手动作和原车身份限制此交互。[黄泥冈载货伤亡实战](../qa/campaign_transport_groups_20261116/README.md#载货途中被击倒与原车接力)

黄泥冈的待接重车由已装货、未交付、当前取车标记派生。两条四语文案来自 `huangnigang_loaded_relay.json`；catalog 严格构建与当前差异仅为这两条。[黄泥冈掉车定位](../qa/campaign_transport_groups_20261116/README.md#重车掉落后的定位)

野猪林强救探针复用暂停保存与主菜单读取，覆盖解差由制服状态转入非战斗护送。[野猪林强救解缚续玩](../qa/campaign_escort_arrival_20261116/README.md#提前强救解缚途中续玩)

野猪林续玩探针通过隔离暂停菜单保存真实北路歇脚令，独立主菜单继续同一未完成行程。[野猪林歇脚途中续玩](../qa/campaign_escort_arrival_20261116/README.md#歇脚途中保存与续玩)

快活林反击提示读取技能槽运行中的 `cd_t`。续玩探针在实际酒路换步后保存，独立进程继续同一破绽并检查施放前后的提示。[快活林反击续玩](../qa/campaign_counter_window_20261116/README.md#酒路反击窗口续玩)

黄泥冈续玩探针沿用强夺实战路线，在首辆接力车实际装货后用隔离暂停菜单保存，第二进程走主菜单继续。[黄泥冈强夺续玩](../qa/campaign_transport_groups_20261116/README.md#强夺装货接力后续玩)

高俅续玩探针可用 `GAO_MENU_CHECKPOINT=capture` 在张顺真实接俘后保存。第二进程沿用存档并使用原任务和移动指令完成靠岸交接和押堂。[押俘续玩](../qa/campaign_fire_readiness_20261116/README.md#张顺接俘后续玩)

高俅内港举火续玩使用 Windows Godot 4.6.3 Compatibility、独立档案和隔离菜单。探针在真实点火后保存，再从主菜单读档，继续实际撤离、返港和收兵。[高俅续玩](../qa/campaign_fire_readiness_20261116/README.md#内港举火后续玩)

大名府单位契约保存已撤离的原伤员。整局存档在捕获及恢复两侧检查对应事件，使用现有单位、关卡和任务字段。复跑强攻设 `DAMING_MENU_ROUTE=assault`，沿用隔离的双进程战役菜单探针。[大名府强攻续玩](../qa/campaign_wounded_selection_20261116/README.md#强攻后分批撤离续玩)

大名府续玩复用举火路线自动驾驶与正式存档按钮。Windows Godot 4.6.3 使用独立档案，第一进程保存退出，第二进程由主菜单继续。探针只读取守军和伤员状态，撤离走既有玩家指令。[大名府举火夺门后续玩](../qa/campaign_wounded_selection_20261116/README.md#举火夺门后续玩)

Steam Windows Build `26719792` 从 `65ac43ac` 的独立检出导出。发行 ZIP 和 Windows Depot 各六个成员，服务端 Manifest `3426323641209633325` 的文件大小与 SHA-1 已逐项核对。[发行来源和收据](STEAM_UPDATE_20261117.md)

江州存档的单位图只为开船按钮登记关卡引用。定位按钮沿用任务面板序列化以及章节白名单。复跑使用 Windows Godot 4.6.3 渲染器和独立档案，不接入 Steam 帐号。[江州会合后续玩](../qa/campaign_pursuit_20261116/README.md#白龙庙会合后续玩)

江州白龙庙定位用任务固定按钮，提示和会合判定读同一四人队伍与到场距离。译文来自 `jiangzhou_bailong_meeting.json`。[江州会合进度](../qa/campaign_pursuit_20261116/README.md#白龙庙会合进度)

继续入口从主菜单接管后台校验，由 ContinueFlow 释放线程。发现预读时的 EXE 已变化会重做校验，档案仍由原 Session 校验与安装。[继续读取验证](../qa/battle_entry_timing_20261116/README.md#继续上次战斗后台校验)

使用 `d645e44f` 封装。Windows 原生 EXE 离线启动通过。编译包实际运行六种入口、四语和六次正常返回，祝家庄可定位可采矿点，黄泥冈原存档文字可按当前语言显示接力报告。[本地 Windows 候选](../qa/battle_entry_timing_20261116/README.md#windows-含矿点与接力补译的候选)

同源独立候选 `3954f0ba` 的 7,187 个文件在冷导入前后相同。结算中断夹具通过原启动恢复入口补写，第三进程比对进度文件和结算回执摘要。[终局恢复候选和回执](../qa/campaign_siege_20261116/README.md#终局恢复候选)

新战役结算候选以 `188dad91` 为现行基线，复用原私有候选的结算模块和已核对 UID。复建来源及四文件合并差异留在 QA 目录。[终局恢复候选](../qa/campaign_siege_20261116/README.md#终局恢复候选)

继续菜单在读到实际档案后识别模式。隔离 QA 条件下，官方战役由对应已安装工厂准备定义，并等待恢复布局。公开菜单沿用经典 30 波驻守限制。[祝家庄菜单续玩](../qa/campaign_siege_20261116/README.md#菜单续玩与本地进度回读)

战场保存接受弹道脚本在创建时设置的线性 MipMap 过滤，复用既有弹道状态格式。祝家庄续玩探针传入私有目录并使用当前安装内容身份，完整路径由四个独立渲染进程验证。[祝家庄实战撤离续玩](../qa/campaign_siege_20261116/README.md#实战撤离续玩)

祝家庄前营金矿定位沿用白名单任务按钮，读取原采集目标、资源余量和当前视野。译文见 `zhujiazhuang_camp_gold.json`。[祝家庄前营金矿](../qa/campaign_siege_20261116/README.md#前营金矿定位)

黄泥冈在正常进关和冷准备的共用入口登记原有伤亡接力模板。覆盖七星、白胜和七车实际担数，沿用四语词库和原报告存储格式。[黄泥冈接力文案](../qa/campaign_transport_groups_20261116/README.md#伤亡接力报告四语)

使用 `d8085327` 封装。原生 EXE 离线启动通过，同一编译包验证了三关战役与三种自由模式，四语加载、六次返回和运行身份一致性均通过。实测高俅首批预警和两个定位、祝家庄外营查看与迷雾约束，完整词库摘要与构建输入一致。[最新 Windows 候选](../qa/battle_entry_timing_20261116/README.md#windows-战役提示整合候选)

祝家庄打法提示沿用 HUD 的 unit_tactical_hint，受当前视野与原角色状态约束。词条存于 zhujiazhuang_scouting_hints.json。[祝家庄侦察查看](../qa/campaign_siege_20261116/README.md#侦察后查看打法)

高俅预警复用 waves.warned 和原有战场状态。两个定位按钮沿用通用 Mission 表现层描述符。四语载入 gao_wave_warnings.json。[高俅三批预警与定位](../qa/campaign_flagship_escort_20261116/README.md#开战前预警与两线定位)

高俅撤离后失船复用既有实战驾驶。从隔离档案运行新增证据目录中的 probe.gd，可通过常规船队指令复现撤离、失船和付费重新集结。[高俅撤离后失船实跑](../qa/campaign_naval_recovery_20261116/README.md#两船安全撤离后失船)

使用 `d05b01d0` 封装。离线原生启动通过，四语、四类模式和黄泥冈重进由同一编译包验证。黄泥冈首次启动前七套站姿进入缓存，重进复用，六次均可回菜单。游戏内光标使用 CPU 图像。[最新 Windows 候选](../qa/battle_entry_timing_20261116/README.md#windows-黄泥冈首帧优化发行候选)

黄泥冈部署和菜单预读共用七星名单，按既有路由查找站姿并写入原生动画缓存。[黄泥冈首帧分段](../qa/battle_entry_timing_20261116/README.md#黄泥冈首帧站姿后台读取)

战场光标由同一套 RGBA8 图像交给 Input，回菜单恢复系统光标。Windows 真渲染验证覆盖七种图像和两类入口。[进场分段与光标回读](../qa/battle_entry_timing_20261116/README.md#windows-进场分段与光标)

使用 `7341bd27` 封装，实际运行输入与长测的 `88e03a75` 相同。离线原生启动通过，四语、四入口及高俅重进由同一编译包验证。默认加载上限 72 FPS，既有 45 FPS 上限保留。五次正常返回。[最新 Windows 候选](../qa/battle_entry_timing_20261116/README.md#windows-含-72-fps-加载上限的候选)

Windows 主菜单加载默认 72 FPS 批次完成六路 30 分钟源码验收，沿用 Vulkan 1280×720 和独立档案。实跑旧工具报私有内存趋势未通过。现行分析从预热快照起算，继续采集冷启动峰值。[72 FPS 长测结果](../qa/battle_entry_timing_20261116/README.md#windows-72-fps-模式切换三十分钟)

Windows 菜单加载阶段按 72 FPS 限流并应用原先更低的全局设置。场景切换通过现有退出路径恢复原值，测试收据另保留 60 与 72 的分段对照。[Windows 加载帧时分段](../qa/battle_entry_timing_20261116/README.md#windows-加载动画与场景切换帧时)

候选 7bd1f0e5 的四语入口验证直接挂载 SteamDepot 中交付 EXE 的编译包，使用独立 Godot 宿主及隔离档案。[当前 Windows 四入口验证](../qa/battle_entry_timing_20261116/README.md#windows-候选四入口与重复进场)

候选 7bd1f0e5 的 SteamDepot 子目录含精确六文件；机器清单和 Git 回执在载荷目录外。[Windows Steam 候选交接](STEAM_CANDIDATE_20261117.md)

可用 tools/verify_platform_exports.py 的 pck_inventory、check_inventory 和 inspect_windows 阅读交付 EXE。核对成品翻译原始字节时，结合目录大小与摘要定位包内载荷并比对冻结源码。[Windows 候选的成品包核对](../qa/battle_entry_timing_20261116/README.md#windows-候选成品内容核对)

Windows 候选 7bd1f0e5 已用跟踪运行输入构建，在独立档案离线启动。原生文件校验及导出摘要见候选收据。[Windows 本地候选 7bd1f0e5](../qa/battle_entry_timing_20261116/README.md#windows-本地候选-7bd1f0e5)

源码身份清单仍两遍完整枚举，第一遍计算逐文件哈希，第二遍读取首遍记录复核路径、大小、修改时间及规范指纹，两遍分别建表。[源码清单组装优化](../qa/battle_entry_timing_20261116/README.md#源码清单组装优化)

Windows 源码进场校验的 DirAccess 只在源码快照期间复用。两遍枚举和逐文件哈希保留，Windows 发行包与其他宿主沿用原入口。[Windows 源码目录校验复用](../qa/battle_entry_timing_20261116/README.md#windows-源码目录校验复用)

模式切换长测保留六条既有路线，取当前主菜单异步入口及战斗 HUD 返回信号。在独立用户路径断开 Steam 和内容自动更新。[30 分钟模式切换验收](CAMPAIGN_MODE_SOAK_QA.md)

Windows 本地候选 `7ef55d27` 来自白名单快照。构建提交与高俅十分钟性能验收提交只相差 QA 和项目文档，核对四个发行文件后归档。[Windows 本地候选 7ef55d27](../qa/battle_entry_timing_20261116/README.md#windows-本地候选-7ef55d27)

高俅稳定源码复测沿用现有的正常速度 600 秒探针，汇总逐分钟帧耗时、实际出兵和付费生产。[高俅稳定分支十分钟结果](../qa/campaign_sustained_performance_20261116/README.md#单位绘制优化后的十分钟复测)


单位绘制对照在隔离渲染进程内切换父提交与候选绘制函数，记录相同回调数量、画面 SHA-256 和候选源码摘要。对照结束复查生产脚本已移除探针。[单位绘制复用验证](../qa/campaign_sustained_performance_20261116/README.md#单位绘制复用建筑贴图和标记判断)

高俅后半场使用稳定源码的独立诊断进程，在第 397–412 和 480–540 秒启用回调采样。完成后核对所有临时插桩脚本的恢复指纹。[高俅后半场分段采样](../qa/campaign_sustained_performance_20261116/README.md#高俅后半场分段采样)

高俅稳定源码复测沿用现有的正常速度 600 秒探针，汇总逐分钟帧耗时、实际出兵和付费生产。[高俅稳定分支十分钟结果](../qa/campaign_sustained_performance_20261116/README.md#官军战船预读后的十分钟复测)


核对 bd057018 候选发行文件后，以独立离线目录和内置 LEVEL=5 入口捕获原生英文视口。收据包含发行 EXE、原生日志与视口图的 SHA-256。[Windows 原生英文高俅关](../qa/battle_entry_timing_20261116/README.md#windows-原生英文高俅关)

Windows 候选由当前独立工作树的 6,550 项跟踪运行文件生成。四个发行文件已拷贝至本地候选目录，逐项核对文件长度和 SHA-256。[当前 Windows 本地候选](../qa/battle_entry_timing_20261116/README.md#windows-本地候选-bd057018)

Windows 高俅战斗使用已有启动预读队列准备官军战船两张转向贴图。方向路径由 CampaignArt 给出，战场从同一 Art 贴图路由取出预读结果。[首批攻防分段与战船预读](../qa/campaign_sustained_performance_20261116/README.md#首批攻防分段与战船预读)


高俅稳定源码复测沿用现有的正常速度 600 秒探针，汇总逐分钟帧耗时、实际出兵和付费生产。[高俅稳定分支十分钟结果](../qa/campaign_sustained_performance_20261116/README.md#迷雾与地形优化后的十分钟复测)


平坦格标记由高度样本生成，在恢复高度数据或修改样本时重算。坡面继续原插值，存档和地表纹理继续使用原格式。[地形高度定向复测](../qa/campaign_sustained_performance_20261116/README.md#平坦地形直接读取高度)


布景迷雾格索引按节点实例、逻辑位置、净空高度和地图尺寸重新计算，显隐读取当次视野数据。存档继续使用已有的布景与迷雾字段。[布景迷雾复测](../qa/campaign_sustained_performance_20261116/README.md#布景迷雾检查格复用)


迷雾刷新将当前友方视野的行范围合并后写入原视野数组。即时出生视野、技能照亮和存档数据沿用原接口。[重叠视野复测](../qa/campaign_sustained_performance_20261116/README.md#迷雾重叠视野区间合并)


高俅稳定源码复测沿用现有的正常速度 600 秒探针，汇总逐分钟帧耗时、实际出兵和付费生产。[高俅稳定分支十分钟结果](../qa/campaign_sustained_performance_20261116/README.md#普通单位美术复用后的十分钟复测)


普通单位已解析的贴图、帧序列和方向在换局、替换美术别名或安装预取的帧时失效。源码诊断若直接改下层贴图表，要调用 Art.clear_resolved_unit_art()。[普通单位美术复用](../qa/campaign_sustained_performance_20261116/README.md#普通单位美术跨帧复用)


战船绘制同时取得贴图和是否使用显式方向。旧版预览、普通图和高俅座船的旧贴图回退仍走 Art 路由。[战船绘制定向复测](../qa/campaign_sustained_performance_20261116/README.md#战船贴图与朝向合并查询)


高俅稳定源码复测沿用现有的正常速度 600 秒探针，汇总逐分钟帧耗时、实际出兵和付费生产。[高俅稳定分支十分钟结果](../qa/campaign_sustained_performance_20261116/README.md#阴影与树冠优化后的十分钟复测)


进场提示复用同一翻译模板，关卡标题和模式名从原始游戏数据取词。1v1 难度与兵种指南使用实时文本绑定。改动后重建词库并运行四语菜单验证。[本地化复查](../qa/battle_entry_timing_20261116/README.md#四语进场文案复查)

梁山树冠遮挡按屏幕矩形筛选附近单位。透明度回归包含实景、负坐标及格线样本。[树冠遮挡复测](../qa/campaign_sustained_performance_20261116/README.md#梁山树冠遮挡范围筛选)


阴影几何按槽位的单位位置及高度场实例判断是否重算。高度场建立和存档恢复使用各自的实例，阴影缓冲装入时由现有流程清空提交记录。[静止单位阴影坡面复测](../qa/campaign_sustained_performance_20261116/README.md#静止单位复用阴影坡面)


WorldShadow 的提交记录按 MultiMesh 槽位持有。扩容与恢复提交使旧记录失效，继续使用原存档缓冲格式。[单位阴影复测](../qa/campaign_sustained_performance_20261116/README.md#单位阴影变换与颜色提交)


Art 的短期结果按引擎进程帧更新，运行时美术别名更换后下一次查找立即重建。缺失资源仍按原路径处理。[单位资源查询复测](../qa/campaign_sustained_performance_20261116/README.md#同帧复用单位资源查询)


高俅稳定源码复测沿用现有的正常速度 600 秒探针，汇总逐分钟帧耗时、实际出兵和付费生产。[高俅稳定分支十分钟结果](../qa/campaign_sustained_performance_20261116/README.md#稳定分支十分钟复测)


紧凑标签缓存仅用于项目的语言字体，按文本、宽度、字号复用排版。调用语言字体切换时清空。隐藏单位依赖 CanvasItem 显示时的原生重绘。[标签缓存与隐藏单位](../qa/campaign_sustained_performance_20261116/README.md#标签缓存与隐藏单位重绘)


UITheme 的紧凑标签可为同一行同时画偏移阴影，让战场单位共用现有字号及截断逻辑。动画查帧按本次绘制已解析的单位造型选图。[单位绘制对照](../qa/campaign_sustained_performance_20261116/README.md#单位绘制去除重复查询)


高俅长局探针沿用正常速度防守输入和固定镜头，在实际帧边界累加单位及场景回调，不用引擎监视器重复值归因单帧。[高俅长局帧分段](../qa/campaign_sustained_performance_20261116/README.md#首批水陆接战的帧分段)


本地候选的原生关卡画面复核使用内置关卡与视口探针。独立用户目录及 SHA-256 见[Windows 原生高俅画面](../qa/battle_entry_timing_20261116/README.md#windows-原生高俅关直达)。


本地 Windows 候选 `e3a752f9` 从核对的稳定分支运行输入封装，生成安装身份后再次校验输入和 DLL。原生启动与编译包四入口分开采样。[Windows 本地候选复测](../qa/battle_entry_timing_20261116/README.md#windows-本地候选四入口)


Windows 主菜单根据战役章节或梁山驻守布景选择既有地表贴图路径，与运行内容校验同时发起后台读取。战场挂载时临时保留纹理引用，直至初始材质接管后释放。[进场地表贴图复测](../qa/battle_entry_timing_20261116/README.md#进场地表贴图后台读取)


梁山旧正门位图仅在传统布局调用读取和校验。RTS 门架使用当前关卡布局的双轴路线。[梁山门楼与地表材质](../qa/battle_entry_timing_20261116/README.md#梁山门楼与地表材质)


梁山布景在单次初始化内为三种树复用校准结果。每次进入新战斗重新查询美术来源与校准数据。[梁山布景校验对照](../qa/battle_entry_timing_20261116/README.md#梁山布景树木校验)


高俅出征在 Windows 先后台准备初始英雄栏四张头像，包括首段对白的吴用和公孙胜本章立绘。队列随后读取吴用的初始东南向行走、刘唐技能图标和其余开场动画。[高俅英雄栏首次绘制](../qa/battle_entry_timing_20261116/README.md#高俅英雄栏首次绘制)。[高俅首段对白复测](../qa/battle_entry_timing_20261116/README.md#高俅首段对白与吴用资源)


高俅的 Windows 菜单和关卡部署共用后台队列。HUD 与队列共用 Art 图标表，过早调用时使用正常读取路径。[刘唐首次选择复测](../qa/battle_entry_timing_20261116/README.md#刘唐技能图标后台读取)


首条指令诊断分别采集同帧连点与留出绘制帧，按各按钮、选择、移动和实际图标加载对齐。[高俅首条命令和选择分段](../qa/battle_entry_timing_20261116/README.md#高俅首条命令与选择分段)

高俅普通出征在 Windows 菜单启动共享动画预读队列，直接挂载战斗时仍由关卡部署触发。[高俅出征动画预读](../qa/battle_entry_timing_20261116/README.md#高俅出征时提前读取行走和攻击动画)

高俅预读队列按方向资源路径去重，优先读刘唐四向行走，再读两位英雄攻击；查帧已先接手时后台跳过。[刘唐行走动画后台读取](../qa/campaign_sustained_performance_20261116/README.md#高俅开场后台读取行走动画)

高俅部署后通过 Art 与 Godot 线程加载两位出场英雄的攻击资源，按路径交给原动画缓存。开战入口不等待后台队列。[高俅后台读取对照](../qa/campaign_sustained_performance_20261116/README.md#高俅开场后台读取攻击动画)

四向 `.tres` 动画通过路径验证后，将已解码帧交给原动画缓存。验收对照实际读取次数、帧源及元数据。[慢帧与动画读取记录](../qa/campaign_sustained_performance_20261116/README.md#慢帧归因与动画重复读取)

高俅关两轮 600 秒对照复用原探针、标准特效和固定镜头，复测绑定源码 dde14ad3。[高俅关十分钟复测](../qa/campaign_sustained_performance_20261116/README.md#局部优化后的同负载复测)

固定梁山与通用战役景物在创建和渲染树挂载时同步高度，动态单位与特效沿用原逐帧投影。[固定景物高度短测](../qa/campaign_sustained_performance_20261116/README.md#固定景物高度短测)

跨模式切换后验使用已导入的 Windows 源码检出，按实际菜单按钮和暂停确认信号进入及返回，采集渲染首帧、旧战场弱引用和隔离档案哈希。[进场与返回菜单记录](../qa/battle_entry_timing_20261116/README.md#源码版跨模式返回主菜单)


水陆和静态寻路已共用最近开放格查找。按圈保留行列顺序，实时读取当前导航网格。[水陆落点短测](../qa/campaign_sustained_performance_20261116/README.md#水陆编队落点短测)

迷雾改从当前 RGBA8 图像批量更新 alpha，并复用主画面与小地图共享的纹理。临时侦察期间图、值可短暂不同，下一次正常迷雾刷新按现有规则同步。[迷雾短测](../qa/campaign_sustained_performance_20261116/README.md#迷雾短测对照)


高俅正常速度负载使用 `POLISH_CASE=gao_defense`，复用原关卡付费生产、支援指令和脚本出兵时序。现有性能工具及冻结宿主的来源清单同步纳入高俅驾驶依赖。[高俅关持续帧耗时](../qa/campaign_sustained_performance_20261116/README.md)


快活林起手预警复用原招式状态，冲撞警戒区使用实际冲撞宽度与人物半径。四语分片为 `kuaihuolin_windup.json`。[快活林起手预警](../qa/campaign_counter_window_20261116/README.md#起手倒计时与冲撞警戒区)

黄泥冈重车落点沿既有地面位移限制，接力使用既有货车单元及动作 ID。四语分片为 `huangnigang_loaded_relay.json`。[黄泥冈载重货车接力](../qa/campaign_transport_groups_20261116/README.md#载重货车掉落与接力)

大名府夺门与追兵提示从当前队伍和既有波次字段派生。五条四语分片为 `daming_pursuit_status.json`。[大名府夺门与撤离追兵](../qa/campaign_wounded_selection_20261116/README.md#夺门与撤离追兵)

连环马余骑提示使用原甲马和波次，定位登记到固定任务按钮白名单。四语分片为 `lianhuanma_remaining_riders.json`。[连环马余骑定位](../qa/campaign_cavalry_escort_20261116/README.md#提前歼骑与余骑定位)

祝家庄偏门状态读取既有 `zhu_side_breached` 事件，断援与大营停产按既有状态显示。八条四语源位于 `zhujiazhuang_route_status.json`。[祝家庄断援与开门验收](../qa/campaign_siege_20261116/README.md#断援与开门后的战场提示)

江州码头的名单由六名原好汉状态派生，定位复用关卡固定按钮协议。四语分片为 `jiangzhou_dock_roster.json`。[江州码头撤离反馈](../qa/campaign_pursuit_20261116/README.md#码头收队与岸上好汉)

Windows 导出包在主菜单首帧后开始后台读取并计算程序哈希。出征时接管同一个任务，再核对文件长度、修改时间、实际装载来源、原生库和可选内容。程序文件状态有变时重新扫描。继续上次战斗时释放预读，由既有恢复流程校验。[Windows 主菜单预读](../qa/battle_entry_timing_20261116/README.md#windows-主菜单预读)

举火后载船沉没复用既有撤离与失散事件。三条失船/重新集结四语词条存于 `gao_fire_approach.json`。[举火后接应船损失](../qa/campaign_naval_recovery_20261116/README.md#举火后接应船损失)

高俅内港火攻的三条四语提示存于 gao_fire_approach.json。检测和火区共用 FIRE_ZONE_RADIUS，容差由已有 Mission 动作字段保存。[内港举火实跑](../qa/campaign_fire_readiness_20261116/README.md#内港火点与举火读条)

高俅载船沉没实跑复用现有经济和战斗驾驶。[载船沉没后重新集结实跑](../qa/campaign_naval_recovery_20261116/README.md#载船沉没后重新集结并收兵)

高俅主动止损路线上，驾驶复用现有战斗和经济指令。[受损后返港实跑](../qa/campaign_naval_recovery_20261116/README.md#火攻受阻后返港收兵)

大名府牢院交接七条文案源为 `daming_jail_handoff.json`。任务刷新复用既有关卡和动作状态。[牢院交接验收](../qa/campaign_coordination_20261116/README.md#牢院放行与开枷交接)

高俅收兵与押俘共用结算判定，五条词条由 `gao_capture_closeout.json` 合入词库。[押俘收兵验收](../qa/campaign_flagship_escort_20261116/README.md#押俘进度与收兵结算)

出征计时使用已导入的独立源码检出、Windows Godot 控制台程序和独立离线存档目录。记录提供分段采样补丁、后台校验探针、Windows 候选编译包四模式证据、同发布模板的原生诊断 EXE 样本和可执行文件哈希脚本。 [出征量测记录](../qa/battle_entry_timing_20261116/README.md)

连环马两路余骑由既有骑兵状态派生，四语模板放在 `campaign_cavalry_escort.json`。验证复用 `lianhuanma_escort_qa.gd` 窄窗口夹具。[余骑提示验证](../qa/campaign_cavalry_escort_20261116/README.md#两路余骑与窄窗口军情)

当前来源续玩验证的实际运行版本可能同时包含后来同步的开发记录，运行身份以收据中的 `ad20ef6c` 为准。[最新候选续玩证据](../qa/campaign_resume_current_20261116/evidence/current_stable_07df0d96/README.md#2026-11-16-最新候选的连环马续玩链通过)

当前八幕战役的阶段证据与待验项从 [路线图当前进度](CAMPAIGN_ROADMAP_20261116.md#当前落地进度) 查找，逐批过程记录保留在其后。

若已通过的首次导入在收尾时留下其自有引擎锁，在原续玩宿主命令追加 `--recover-cold-lock`。工具复核原收据、导入日志、生成身份及锁的归属，引擎空闲时启动实际验证。[参数与夹具](../qa/campaign_resume_current_20261116/evidence/current_stable_07df0d96/README.md#首次导入锁恢复)

续玩候选 `ad20ef6c` 基于 `07df0d96`，临时补入 25 个经核对的 `.gd.uid`，复建条目见[候选与校验记录](../qa/campaign_resume_current_20261116/evidence/current_stable_07df0d96/README.md)。

连环马 `--retry-south-tail` 固定原南路攻营报告与同一再保存档。验证策略通过原攻营命令护送撞车执行，归档与冻结身份见[同档胜利与旧档拒绝原件](../qa/campaign_resume_current_20261116/evidence/protected_drill_candidate/ram_escort_terminal/)。

四语词库重新生成后包含战役进场文案和既有 115 条运行词条的源分片，按 [本地化维护步骤](LOCALIZATION_20260908.md#维护与复现) 严格重建并执行覆盖检查。

Steam Windows Build `26699320` 由稳定分支提交 `9b9ca6a96f7004bd4ce8e36b5f972e4fc6ed2587` 的独立检出生成。Windows Depot `5088121` 和 Manifest `3231099744923356430` 已核对。[构建与客户端验收](../qa/steam_release_20261116/README.md)

连环马反攻任务由原十二骑战果、韩滔生擒事件与大营状态派生。同批合入现行目录的新增三个四语键。[反攻提示原件](../qa/campaign_cavalry_escort_20261116/README.md#擒获韩滔后的反攻提示)。

连环马 `--retry-support-tail` 固定前一轮关档并在同一原再保存槽续跑。策略只调整普通集结、南路推进与攻城指令。[南路续玩原件](../qa/campaign_resume_current_20261116/evidence/protected_drill_candidate/south_approach/)。

野猪林与快活林定向入口分别为现有 runner 的 `--force` 和 `--wine`。两次实际运行分别使用当时目录，合入六条四语后可从相应原件重建两次受测目录。[野猪林原件](../qa/campaign_escort_arrival_20261116/README.md#提前强救与照伤提示) · [快活林原件](../qa/campaign_counter_window_20261116/README.md#饮酒与调息)。

黄泥冈运输 runner 新增 `--relay`，复用正式关卡，初始化后启用4倍时间，使用隔离用户目录与宿主锁。[强夺路线及原件](../qa/campaign_transport_groups_20261116/README.md#强夺伤亡接力实跑)。

连环马 `--retry-reserve-tail` 链入此前保车尾段并复用原首存/再保存；本批驾驶用原招募、技能和单位指令增加林冲、花荣与弓手集火。[同档实跑原件](../qa/campaign_resume_current_20261116/evidence/protected_drill_candidate/counter_support_heroes/)。

祝家庄真人样板按[试玩清单](PLAYTEST_CHECKLIST_20260906.md#2026-11-16-祝家庄样板验收)记录受测源码完整 SHA 或构建号，使用隔离用户数据和正常速度；首轮观察与不同计划重玩分别归档。

江州任务目标依据现有获救、登船、接应状态刷新，新增五条 `campaign_pursuit.json` 四语文字。`live/runner.py --route story` 验证分路起事和白龙庙路线，独立输出 `.godot/jiang-story/`。[两种营救及本批原件](../qa/campaign_pursuit_20261116/README.md#解缚与撤离目标交接)。

连环马 `--retry-budget-tail` 可复用同一候选的两次真实保存，核对已关闭的补矿与器械预算尾段，再执行原终局断言。[同档实跑原件](../qa/campaign_resume_current_20261116/evidence/protected_drill_candidate/rams_held_in_reserve/)。

高俅第二批连船使用既有 `water_groups[1]` 顺序分配前港水面，借用水面体积检查及普通攻击移动。角色按原批次派生，新增查看文案在 `campaign_fire_readiness.json`，目录与祝家庄的新条目逐项合入。[定向检查原件](../qa/campaign_flagship_escort_20261116/second_wave_front/)。

祝家庄强攻提示使用现有任务标题与目标刷新，采用 `campaign_siege.json` 同步四语运行目录，未新增档案字段。源码身份发生变化，旧冻结档案验证仍归其原来源。[任务提示检查](../qa/campaign_siege_20261116/frontal_briefing/)。

祝家庄 `--route rush` 记录本营透支前后的矿量、采集分配、交易与其他收入。集市改用实际建筑热键，条件满足才成交，本局未触发。原关卡来源沿用前一批。[实跑原件](../qa/campaign_siege_20261116/rush_economy_observation/)。

连环马此轮在前两次尾段基础上由 `--retry-flank-tail` 核对侧翼未触发的历史报告与同一再保存槽，再启终局。外部驾驶检查在生产工坊实际扣费，并在反攻阶段为可见金矿尝试安排工人。命令账证明原优先采木策略会覆盖补矿指令。[复跑原件](../qa/campaign_resume_current_20261116/evidence/protected_drill_candidate/counter_budget_stall/)。

祝家庄 `--route rush` 驾驶把前营留守与投石车推进分组，仍用原生产、采集、攻击和修理命令，应从独立隔离目录复跑。[分兵实跑原件](../qa/campaign_siege_20261116/rush_split_force/)。

祝家庄快速强攻验证复用 `direct_runner.py --route rush`，独立写入 `.godot/zhu-rush/`。首跑和中路复跑保留原报告、日志、回执及驱动哈希。生产关卡、档案字段与玩家资源成本无变更。[复跑原件及范围](../qa/campaign_siege_20261116/README.md#跳过外围的快速强攻)。

原槽侧翼复跑在韩滔未擒、官军大营仍完整时结束，侧翼策略未进入。后段中军附近金矿余量固定在2890。保留原候选、再保存档链和现有终局断言，先据实战日志排查采集与攻城预算。[本轮原始回执](../qa/campaign_resume_current_20261116/evidence/protected_drill_candidate/east_flank_not_reached/)。

连环马侧翼攻营续接需同时提供原诱骑失败尾段和其后原槽攻营失败尾段（--retry-lure-tail 与 --retry-assault-tail）。两次失败的来源、报告、日志及保留的再保存链先核对，再启动两个终局验收进程。[侧翼攻营复跑](../qa/campaign_resume_current_20261116/README.md#侧翼攻营复跑)。


连环马指定诱骑失败复跑可通过 --retry-lure-tail 接续原首存及再保存，旧输入由历史Git字节复核，新策略按现行清单核验。[已核对的续玩来源与执行记录](../qa/campaign_resume_current_20261116/README.md#同一原档续跑自然终局)。


连环马当前 worker 策略新增枪兵并行预走位，逆补丁对原司机字节验证通过。诊断工具可读取已验证的尾段再保存报告并复制私有档，完整终局仍由正式验收流程判定。[诱骑诊断与短程复验](../qa/campaign_resume_current_20261116/README.md#诱骑走位短程复验)。


连环马续接工具接受原流程至少一个已通过的保存阶段，下一进程须因引擎占用而未打开日志或报告。后续启动遇相同抢占时等待，已启动的战斗失败继续保留原结果。[来源和首段回执](../qa/campaign_resume_current_20261116/evidence/protected_drill_candidate/)。


2026-11-16 连环马演练骑复用Unit已有的 campaign_no_auto_target 标记。Unit通用元数据保存和恢复按原方式保留该布尔值，无新增结构字段。本次生产内容身份变化，后续续玩验证须绑定当前来源。[教场诊断与定向验证](../qa/campaign_resume_current_20261116/README.md)。


2026-11-16 新增当前玩法续玩整合候选工具。qa/campaign_resume_current_20261116/prepare.py以Git固定blob、当前规范输入、三方合并Battle、11原UID和13明确导入元数据合成无缓存工程；native helper由--native-root指定本机来源并核对源码/构建收据/EXE，不入库二进制。当前合成身份b32972f3已通过自身首次冷导入，生产26模块尚未采用。run_lianhuanma.py绑定新来源使用原四进程完整演义断言，不能沿用旧批资格。[本批来源与记录](../qa/campaign_resume_current_20261116/README.md)。


2026-11-16 高俅第三批原末两船护航座船，角色由原groups/waves/flagship派生；只用普通Unit指令，未新增Level字段/计时器，旧冻结恢复资格不沿用。campaign_flagship_escort.json新增两条四语；QA记录器只监听原船死亡，不修改战斗。[本批来源与限定证据](../qa/campaign_flagship_escort_20261116/README.md)。


2026-11-16 高俅火攻/接应/撤离条件抽出供任务与HUD共用，原边界保持；提示实时派生，无新增Level/Visual字段，生产身份变化不沿用冻结恢复资格。新增campaign_fire_readiness.json七条四语。gao_rts_play故事驾驶增加实际返港阶段，其间专船不混入普通攻击编组；只在QA中生效。[来源与限定验证](../qa/campaign_fire_readiness_20261116/README.md)。


2026-11-16 大名府daming_select_wounded进入Mission官方按钮白名单，沿用Presentation固定回调；成员由原伤员/既有状态实时派生，无新增Level字段。新增campaign_wounded_selection.json四条四语并同步catalog。生产来源变化不沿用冻结恢复候选资格。[本批实现与双路线证据](../qa/campaign_wounded_selection_20261116/README.md)。


2026-11-16 连环马新增raid实跑入口参数；本批未改游戏代码或素材，关卡与e58f3fa3及前批防守来源同SHA。验证记录器改在Unit.died收集原十二骑ID，避免节点释放后的访问；该连接只在QA中安装。[来源与验证边界](../qa/campaign_cavalry_raid_20261116/README.md)。


2026-11-16 连环马护军角色由既有waves/riders/source_lane派生，普通指令仍由Unit保存；Level字段结构保持，生产身份改变，旧候选资格不沿用。新增campaign_cavalry_escort.json三条四语。[本批来源与验证边界](../qa/campaign_cavalry_escort_20261116/README.md)。


2026-11-16 黄泥冈运输分组实时派生，无新增Level/Visual字段；hg_empty_carts、hg_loaded_carts纳入官方按钮白名单。campaign_transport_groups.json新增八条四语并同步catalog；源码身份改变，冻结续玩资格不沿用。[来源与验证边界](../qa/campaign_transport_groups_20261116/README.md)。


2026-11-16 快活林反击标记由原exposed_left等状态在Battle Overlay重绘，不新增Level/Visual字段或节点；profile结构保持，源码身份改变，旧冻结候选资格不沿用。新增campaign_counter_window.json同步catalog。[本批来源与限定验证](../qa/campaign_counter_window_20261116/README.md)。


2026-11-16 野猪林到达反馈由现有位置/指令实时派生，不新增存档字段；pine_waiting登记到Mission官方按钮白名单，沿用固定Presentation回调。四语来源campaign_escort_arrival.json同步catalog。源码身份变化，旧冻结候选不沿用；[来源、定向检查与恢复边界](../qa/campaign_escort_arrival_20261116/README.md)。


2026-11-16 公共HUD与任务布局适配实际底栏，增加生产队列滚动容器；未增加保存字段，但生产身份已变化，旧冻结续玩候选资格不沿用。[定向布局证据与剩余范围](../qa/campaign_overlays_20261116/README.md)。


2026-11-16 高俅保存profile为`campaign_level5_v2`，新增`fire_abandoned`及载客引用一致性约束；生产身份改变，旧候选不沿用。翻译来源`campaign_naval_recovery.json`同步catalog。[本批来源与限定验证](../qa/campaign_naval_recovery_20261116/README.md)。


2026-11-16 大名府接应/撤离反馈新增`assets/localization/campaign_coordination.json`并同步catalog；关卡沿用level8 v1字段结构，状态均实时派生，不新增档案字段。本批源码改变生产身份，旧续玩候选资格不沿用。[定向验证及恢复边界](../qa/campaign_coordination_20261116/README.md)。


2026-11-16 江州新增两路追兵的搜索游标、目击状态、目的地和决策计时，六名追兵固定引用槽，恢复profile为`campaign_level2_v2`。新翻译来源`campaign_pursuit.json`同步catalog。组件往返不授完整恢复资格，冻结候选不原地覆盖；[源码/夹具/单路实战边界](../qa/campaign_pursuit_20261116/README.md)。

2026-11-16 M3首批将连环马原有破阵判定抽为`hook_conditions`，单位查看通过关卡可选接口`unit_tactical_hint`读取，不新增存档字段或改profile结构。`campaign_hooks.json`新增9条四语并同步catalog；公共HUD生产输入有变化，不沿用先前冻结候选资格。[来源与限定渲染结果](../qa/campaign_hooks_20261116/README.md)。

2026-11-16 战役深化按[路线图](CAMPAIGN_ROADMAP_20261116.md)推进。祝家庄小队与入口增援状态已登记到Level组件，当前恢复profile为`campaign_level3_v3`；旧战斗候选不猜测迁移，正式战役续玩仍按独立整合验收开放。运行翻译新增`campaign_tactics.json`、`campaign_siege.json`来源并同步catalog。首次开发使用独立工作树；冻结候选不原地覆盖。

本批[小队与侦察专项](../qa/campaign_squad_20261116/README.md)11项定向夹具通过，范围为决策和Level组件；不继承为整关或完整续玩证明。复跑命令及本机引擎锁约定见该记录。

后继[入口增援与营救交接](../qa/campaign_siege_20261116/README.md)在同一场景增加本批风险检查，共16项通过；范围仍为夹具与Level组件，未替代实际行军验收。

连环马阶段任务文案由关卡脚本提供。翻译维护在 `assets/localization/campaign.json`，运行时加载 `assets/localization/catalog.json`。任务提示改动会改变生产来源，须用新的冻结候选验收。

## 本机生成副本自动淘汰（2026-11-02）

旧生成版本已由用户退役，各类只留最新有效载荷及当前必需依赖。Windows换机后运行`powershell.exe -NoProfile -File tools/install_artifact_retention_startup.ps1`，为当前用户安装隐藏的成功记录观察程序；它每60秒检测新完成批次，按验证结果自动清理，不修改冻结生成器或真实存档。清单预览与手动命令见[规则](GENERATED_ARTIFACT_RETENTION.md)，本机状态在`.godot/artifact_retention/`。历史文档的旧完整副本路径可能已退役，不代表目前仍可复验；暂停的开发状态保持。

本机开发目录为 `D:/AI项目/水浒/开发工程`，打开其中 `project.godot`；桌面旧目录仅为历史兼容入口。当前进度见[项目总览](PROJECT_STATUS.md)，开发顺序及完整要求见[开发计划](DEVELOPMENT_PLAN.md)，逐批证据见[开发日志](WORKLOG.md)和[目录索引](DIRECTORY_INDEX.md)。

## 启动与导入

使用 Godot **4.6.3**。在仓库根目录运行 `Play.cmd`；编辑器用 `Play.cmd -Mode editor`，仅导入用 `Play.cmd -Mode import`，强制重新导入加 `-Reimport`。启动器先检查导入缓存。

本机引擎路径依次来自 `-GodotPath`、`GODOT_PATH`、被忽略的 `godot.local.txt` 和 PATH。机器路径、SDK凭据及签名配置不写进生产脚本。81份资源导入配置和26份候选工具/预览源码已补交，详见[入库记录](../qa/pending_source_sync_20261020/README.md)；`.import`设置随资源入库，`.godot`缓存不上传。

## 换机与 Git 同步

在自己的 checkout 开发，不嵌套克隆。开工先运行：

```powershell
git status --short --branch
git remote -v
git fetch origin
```

目标仓库为 `https://github.com/winterzh/Liangshan-Heroes.git`，开发分支为 `codex/sync-20260905-stable`。工作区干净且未分叉时才 `git pull --ff-only origin codex/sync-20260905-stable`；有本地修改或分叉先核对来源，不自动stash、reset或覆盖。

每轮按实际修改做验证，更新WORKLOG及涉及的文档；检查远端、白名单差异、大小及敏感内容后逐文件提交推送，回读远端SHA。玩家存档、Steam登录/缓存、Godot缓存、安装包及无关历史备份不上传。main合并和平台发布按AGENTS.md及当次授权执行。

## 验证与共享引擎

10月30日运输开发按改动做必要专项，[分批来源与实现](TRIBUTE_CART_WHEEL_UNIT_20261018.md)统一导航；每批同一私有场景取得一次实际来源身份，再交给生产新游戏API，减少重复启动和扫描。最新[原车跟随与轮角接力](../qa/cart_follow_relay_20261030/README.md)只改2个运输脚本，95项/12图及来源/进程后验闭合；原地形/临时阻挡、真实接力/旧缓存夹具与首驱动失败分开记录。公孙胜生产配准仍用其本批`build_registration.py`复验，旧构建器对应原快照。完整美术过渡、续玩和整体验收继续，局部代码验证不等于整关或平台发布。

最新[人物标签联用专项](../qa/person_captions_20261030/README.md)只改共享提示层及Unit原标签资格两个脚本。一个原关卡保留20图与两项过严断言失败，窄英文容量/原白胜选择/消息隐藏只补三图，不重复原场景矩阵；同一来源后验重新闭合。拥挤时无空位收起属于当前设计，不将原失败改写为全通过。复验命令及原始驱动见该QA。

最新[提示布局开销对比](../qa/caption_layout_cost_20261030/README.md)只改一个脚本；同场景原Git模块与新代码45组逐字段一致，173项/6图后验闭合。21候选窄窗配对中位17.840→14.090ms、暂停降23.2%，交付车小增94微秒如实记录，不授正常整帧性能。局部几何memo不跨帧，不需恢复字段。

上批[剧情状态标签专项](../qa/story_captions_20261030/README.md)735项/11图闭合：原入场helper与姿态回退夹具分开记录，首次入口失败保留。21候选拥挤布局单组件20.756ms，显示功能通过但布局开销待优化；只按本次变更复验，不授正常性能。

[枣车四向网页请求](../qa/jujube_cart_fourview_20261030/README.md)目前仅固定参考与接图要求，等当次网页人工验证后生成；无新图或生产接入，不运行引擎。新图定稿且人工目检车架/把手/轴点后再冻结，避免边接图边复制来源。

用户已取消全量52／61测试，后续按修改做必要的针对性检查；不自动恢复全量矩阵。现有27个进程39383项通过、取消及未运行范围见[原始收据](../qa/campaign_progress_recovery_20261026/daming_continue_candidate/evidence/negative_user_stop_20261027_183950/README.md)。10月28日用户另行授权发行包验收并更新Steam，已完成必要EXE与键鼠入口检查、Build26260970正式上线、四语公告、下载哈希及Steam库启动／退出验收；人工整关仍未计通过。[发布收据与原件](../qa/steam_release_20261028/README.md)。

调用Godot前检查已有进程和共享锁，等通道自然空闲并串行执行，不控制其他聊天的进程。使用与候选精确绑定的冻结、清单及自己的成功导入；默认命名来源检查只授静态结果。原失败存档和证据保留，复验使用逐字新副本，不把旧冻结的通过转授新源码。当前b22及大名府、持久化与各章节边界统一见[当前验证](../qa/campaign_progress_recovery_20261026/projectile_filter_candidate/VALIDATION.md)，具体执行命令留在相应QA目录。

## 旧快照和缓存恢复

本轮12个旧战役快照只去掉与最新b22缓存逐字相同的导入文件；复验前按[本轮映射与恢复器](../qa/storage_cleanup_20261027/README.md)补齐。最新b22缓存是恢复保留副本，后续清理不能直接删除。主缓存、各快照源码、独有缓存和原始QA/存档保留。

10月26日第二轮的三个旧快照按[既有映射](../qa/storage_cleanup_20261026_round2/README.md)恢复；上一轮54快照ZIP及9月7日7z已被用户删除，旧收据不代表当前仍有归档载荷。其他旧缓存按各批恢复说明补齐或用绑定Godot版本重新导入，不覆盖不同文件。

## 发布与历史

当前Steam Windows为Build26260970，冻结生产来源47168f00；见[更新记录](STEAM_UPDATE_20261028.md)及[发布指南](STEAM_RELEASE_GUIDE.md)。公开战役续玩未开放，经典固定30波保存/继续保留。源码同步、发行程序验证、平台上线与人工验收各自记录。

整理前的完整设置和历史工具状态保留于[Git提交5837d1bd](https://github.com/winterzh/Liangshan-Heroes/blob/5837d1bdc769f2847888a074f41b5c3d629c5529/docs/SOURCE_SETUP.md)，原10月20日文档归档说明见[历史全文与恢复](../qa/storage_cleanup_20261020/README.md)。专题入口见[文档导航](README.md)、[QA导航](../qa/README.md)及[GitHub约定](GITHUB_REPOSITORY.md)。

### 2026-11-16 高俅三批任务提示

高俅三次出击的任务正文按战局更新，并显示下一批倒计时。火攻失败后转回常规舰队提示，座船停航后提醒击退余部。22 项定向检查通过，50.75 秒，退出 0，错误 0。[高俅阶段提示验证](../qa/campaign_flagship_escort_20261116/README.md#三批阶段提示)
