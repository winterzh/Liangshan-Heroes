# 水浒自动开发与验收队列（Post-27310426 Quality & Replay Queue）

> 适用分支：`codex/sync-20260905-stable`
> 主设计文档：[NEXT_STAGE_PLAN_20261211.md](NEXT_STAGE_PLAN_20261211.md)
> 触发方式：人工 `/goal` 推进或后台定时自动化（每轮新开干净对话或按条目逐项闭环）。

## 执行红线与单轮协议（每轮必读）

1. **严格遵守 [AGENTS.md](../AGENTS.md)**：
   - 仅在 `codex/sync-20260905-stable` 分支工作；**严禁**合并 `main`、**严禁**上传或发布 Steam、**严禁**修改或上传玩家存档/凭据/Steam 缓存、**严禁**执行全盘 `git add` 或强推。
   - 推送前核对分支、差异、文件大小与敏感内容，不把无关临时产物或受限商业原始音频混入提交；只读检查无变化时不创建空提交。
2. **独占引擎槽位保护**：
   - 开始任何工作前先检查宿主机正在运行的 `Godot` 进程（含 `Godot_v4.6.3-stable_win64.exe` 或 `LiangshanHeroes.exe`）：
     - 若执行 **D3-B（600 秒独占 Vulkan 长测）**，要求全机 **0 个**任何项目的 Godot/游戏进程且空闲内存 ≥ 5 GB；否则切勿强杀，记录 `SKIP` 或等待自然空闲后再测。
     - 若执行其他条目，仅在检测到命令行指向 `D:\AI项目\水浒` 的 Godot 进程或 `LiangshanHeroes.exe` 时避让（绝不强杀其他项目进程）。
   - 运行所有 Godot 验证一律使用本机 [godot.local.txt](../godot.local.txt) 路径，强制设置 `STEAM_DISABLED=1` 与隔离的 `APPDATA` / `LOCALAPPDATA` / `TEMP` / `TMP`；临时产物统一放 `D:\CodexTemp\...` 并于完成后清理。
3. **三级验收与 UI/美术硬约束**：
   - **A1 工程验收**（每条闭环）：专项回归、8 语词典 7/7 100.0%（`missing=0 extra=0 ph_mismatch=0 esc_nl=0`）、涉及 UI 时必须执行 `1280×720` 真 Vulkan 8 语几何检查与实机截图直审（北宋水墨金漆 `UITheme` 风格一致、0 重叠、0 截断、0 越界）、涉及存档/音频时核验字段与 `GameplayRNG` 零差异。
   - **A2 候选放行**（D3 统一执行）：冻结候选全检 + 跨版本存读档闭环 + 独占 600 秒长测 + 开发者 5 分钟实机冷跑。
   - **B 投资扩张门禁**：第 2 张挑战、1v1 新地图/多性格、第 9 幕或跨平台需外部反馈/Steamworks 后台数据支撑，无数据时保持冻结。
   - **玩家体感检验句**：每条完成记录必须写明「本次改动在什么真实场景下，防止了哪类损失，或让玩家看到了/听到了什么具体变化」。
4. **每轮完成 1 个原子条目（完整闭环）**：
   - 先将其改为 `[~]`，完成后跑齐 A1 验证、同步更新 `docs/WORKLOG.md`、`docs/PROJECT_STATUS.md`、`docs/DEVELOPMENT_PLAN.md`、`docs/SOURCE_SETUP.md`，按逐文件白名单 `git add` 提交并推送 `origin codex/sync-20260905-stable`，回读远端 SHA 后改为 `[x]` 并填写结果摘要。

状态说明：`[ ]` 待执行 · `[~]` 执行中 · `[x]` 已完成并推送 · `[!]` 阻塞待人工处理

---

## 冻结后补充验收（2026-12-12）

- [~] **D3-R｜对提示布局修复后的当前 Windows 候选完成同包复验**
  - 原因：原 D3-A / D3-B 只覆盖 d50fe4fb；之后的开场文案、侦报定位与布局修正需要同包验收。
  - 范围：当前原生集成快照、候选包完整性与内容身份、跨版本测试档、8 语界面、独占 600 秒长测。开发者 5 分钟冷跑单独记账，不能以脚本代替。禁止合并 main 或上传 Steam。
  - 阶段进度：固定当前候选 20261212_211556_bb3611c9（PCK f5b1e82d…，运行时 d8c7d70d…）。[八语 UI](../qa/battle_entry_timing_20261116/windows_hint_layout_20261212.json)与[旧档/状态/重开](../qa/battle_entry_timing_20261116/windows_frozen_state_20261212.json)已完成。[本包性能验收与保留观察项](../qa/battle_entry_timing_20261116/windows_frozen_performance_20261212.json)记录同包长测 606 秒/98 次切换、P95/P99 10.07/20.909 ms、资源回收通过、五幕冷出征及三轮压力基线/三轮诊断。压力最慢一轮 24.093/34.271 ms 和第八幕 346.497 ms 加载长帧保留观察。机器部分已收齐；用户明确“暂时没空试玩”，开发者冷跑暂缓，不重复催促，不把自动化结果代替真人体验，整项仍 [~]。

- [~] **D3-R 补充｜展开目标栏提示边界**：[展开目标栏补测](../qa/battle_entry_timing_20261116/windows_expanded_hint_20261212.json)简中 78 项/4 图通过；其余 7 语等待引擎自然空闲，300 秒等待结束后未执行。仅扩展测试工具，运行时及固定候选不变；不得以简中代替八语或人工冷跑。

## 活跃任务队列（Build `27310426` 后质量与重玩主线 `D0 → D4`）

- [x] **D0-A｜登记 Build `27310426` 双处存档来源与发布前防漏检**
  - 前置依赖：无
  - 范围：在 `scripts/run_campaign_save_version.gd` 同时向 `APPROVED_WINDOWS_ORIGINS` 与 `classic_from_release` 登记 Build `27310426`（`content_version` + `split_engine_sha256`）；补齐发布收据与来源表一致性校验脚本，核验正例与错误身份负例（不改写原档）。
  - 验收：源码专项正/负例回归全绿，核对 `27310426`/`27290244`/`27252273` 兼容规则一致。
  - 完成记录（2026-12-11）：已在 `scripts/run_campaign_save_version.gd` 双处登记 `BUILD_27310426_CONTENT` 与 `BUILD_27310426_SPLIT_ID`，新增 `tools/verify_save_origin_registry.py`（兼容完整与 sparse-checkout 仓库自动核对所有 `windows_steam_release_*.json` 及其 `split_engine_sha256` 公式与双处列表）；`verify_save_origin_registry.py` 通过（`checked_builds: ["27290244","27310426"]`, `approved_origins: 11`, `classic_releases: 9`），Godot 无头 `SaveVersion.resolve()` 18/18 PASS（0 报错，覆盖 27310426 八幕 + 经典 30 波、27290244、27252273 及 6 类错误身份负例拒绝）。**玩家体感检验**：防止 Build `27310426` 玩家升级至下个正式版时发生八幕战役中途档或经典 30 波档无法续玩的断档事故。

- [x] **D0-B｜修复 `campaign_controls_regression_qa.gd` ContinueFlow 异步假失败**
  - 前置依赖：无
  - 范围：在 `tools/campaign_controls_regression_qa.gd` 中显式等待 `ContinueFlow` 启动恢复与结算状态（复用 `can_launch()` 等真实条件，区分恢复中/就绪/失败/超时，不硬写 sleep），使源码直跑无需外挂包装即可稳定 32/32 PASS，同时保留身份失败负例断言。
  - 验收：Windows 源码直跑连续 10/10 次 `rc=0`、32/32 PASS、0 报错；负例注入身份失败明确失败。
  - 完成记录（2026-12-11）：在 `tools/campaign_controls_regression_qa.gd` 新增 `_await_continue_flow_ready()`（基于 `can_launch()` 真实状态机区分 `ready` / `startup_failed` / `error` / `timeout`，绝不吞没 `startup_pending` 或 `SPLIT_PACK_` 身份失败）并覆写 `_start()` 与追加启动就绪、身份校验失败负例及超时负例 3 项断言（共 35 项）；Windows 源码直跑（不预设 `CAMPAIGN_QA`）连续 10/10 轮均 `rc=0`、`checks=35 failures=0`、0 报错。**玩家体感检验**：防止战役控制与押俘不变量回归因异步假失败被跳过或误判，确保后续每一轮改动都能拦截真实的任务/押俘逻辑退化。

- [x] **D0-C｜修复自定义据守与工坊金矿 `18,000` 跨模式串扰**
  - 前置依赖：无
  - 范围：在 `scripts/levels/skirmish.gd` 抽离 `_uses_extended_gold()` 无状态判定，由 `scripts/levels/custom_defense.gd` 覆盖为 `false`（0 新增 `LevelState` 字段、不改写玩家菜单偏好、不改动旧档恢复矿量）。
  - 验收：8 格隔离矩阵（全新/经典 30 波/60 波/随机 20 波 × 本地自定义/工坊自定义均得 `6,000`）与反向检查（60 波/随机仍得 `18,000`，旧档保留原值）全绿。
  - 完成记录（2026-12-11）：已在 `scripts/levels/skirmish.gd` 新增 `_uses_extended_gold()` 并由 `scripts/levels/custom_defense.gd` 覆写返回 `false`（0 新增字段、不修改 `Campaign.defense_waves`/`defense_random` 偏好）；Godot 无头 14/14 PASS（0 报错），完整覆盖 8 格隔离矩阵（全新/经典 30 波/60 波/随机 20 波 × 本地/工坊自定义均为 `6,000` 金矿且起始资源/波表/偏好完好）、4 项反向检查（20/30 波 `6,000`，60 波/随机 20 波 `18,000`）及 `DefenseLevelState` 构造检查。**玩家体感检验**：防止玩家打完 60 波史诗或随机波次后再进入自定义据守或创意工坊地图时，莫名获得 3 倍金矿（`18,000`）破坏挑战经济平衡。

- [x] **D0-D｜统一 `build_steam_candidate.py` `.gdignore` 过滤与工具链收口**
  - 前置依赖：无
  - 范围：修正 `tools/build_steam_candidate.py` 动态尊重全部 `.gdignore` 目录（不改动 `run_content_identity.gd` 的 `"import_ignore_is_exclusion": false` 契约）、仅预置被引用的 `.godot/imported` 缓存、收口 `build_identity` 受控定位消除对临时目录依赖，并输出分类体积与新增 >10 MiB 账单。
  - 验收：干净目录自检与资源筛选单元测试全绿，0 忽略目录泄露入候选清单。
  - 完成记录（2026-12-11）：已更新 `tools/build_steam_candidate.py` 新增动态 `discover_gdignore_dirs()` / `is_under_gdignore()` 过滤（实库 53 处 `.gdignore` 目录 0 泄露，拦下 493 个 `613.32 MiB` 忽略原图，且不改动 `scripts/run_content_identity.gd` 的 `"import_ignore_is_exclusion":false` 契约）、选择性预置 `seed_referenced_imported_cache()`（仅复制 staged `.import` 引用的导入产物与配对 `.md5`）、受控加载 `load_identity_contracts()`（支持完整与 sparse-checkout 仓库自动校验 Git `HEAD` 契约文件，彻底消除 `D:\CodexTemp` 外部依赖）、`build_size_ledger()` 分类与 `>10 MiB` 分组体积账单及只读 `--audit-inventory` 模式；新增 `tools/test_build_steam_candidate.py` 6/6 PASS，`--audit-inventory` 返回 `gdignore_dirs_count=53, staged_runtime_files=6157, gdignore_leaks=0, staged_source_mib=1505.68`。**玩家体感检验**：防止后续版本打包把 600+ MiB 参考原图或陈旧导入缓存混进 Steam 正式包，避免玩家遭遇无谓的数百 MB 更新下载膨胀与工具链缺文件阻塞发版。

- [x] **D1-A｜战役结算「下一关」接入目标幕完整战前简报**
  - 前置依赖：D0-B
  - 范围：`scripts/battle.gd` 的 `_begin_campaign_reentry(level_id, show_briefing := false)` 仅在 `next_campaign_chapter()` 传 `true`（失败重试/降难重试/读档保持 `false`，不落盘）；`scripts/menu.gd` 先缓存目标章节索引、复用 `_show_campaign_reentry_picker()` 建立舆图底页再打开 `_open_campaign_briefing(idx)`，锁定「立即出征」焦点（Enter 直出、Esc 回舆图选中目标幕），并核验后台预取性能影响。
  - 验收：7/7 相邻跨幕（含 `level6→level1`）+ 第 8 幕无下一关 + Enter 防穿透 + Esc 返回 + 取消加载不迟发 + 重试/读档不弹窗 + `1280×720` 真 Vulkan 8 语 UI 几何与截图直审全绿。
  - 完成记录（2026-12-11）：已改造 `scripts/battle.gd`、`scripts/menu.gd`、`scripts/campaign_briefing.gd`、`scripts/campaign_map_view.gd`（0 新增存档/偏好字段）：1) 仅 `next_campaign_chapter()` 传 `show_briefing=true`，经舆图底页打开目标幕完整 `CampaignBriefing` 并聚焦 `BriefingLaunch`（仅预取目标幕地表贴图避免 8 幕并发抢帧）；重试/降难重试保持 `false` 直进；2) 新增首帧绘制 + 按键释放防穿透守卫（`_rendered_once` / `_wait_accept_release`），Esc 返回舆图并精准聚焦目标幕节点，取消加载不迟发；3) 视觉截图直审同步修复两项实机 UI 缺陷：宽语种（`en`/`de`/`ru`/`es`）卡片扩宽至 `1080px` 消除底部难度条半截裁切（8 语全部 `needs_scroll=false` 一屏完整呈现），以及 `CampaignBriefing` 改用本地预览副本调用 `level.apply_overrides()` 根治第 3 幕技能栏裸露 `mengzhou_*` 内部 ID。实机真 Vulkan `1280×720` 37/37 PASS（0 报错，含 8 语 13 项几何审计与截图直审），`campaign_controls_regression_qa` 35/35 PASS，7/7 外语 100.0%。**玩家体感检验**：玩家打完任一幕点击「下一关」后不再被直接扔进陌生战场，可先一屏看清下一幕主角、本地化技能、核心目标、威胁与难度并一键回车出征或 Esc 回舆图；8 种语言下简报均无底部裁切与原始技能 ID 露出。

- [x] **D1-B｜战役任务旗面与双兵营情境提示（表现层解耦）**
  - 前置依赖：D0-B
  - 范围：新增纯表现层 `scripts/battle_hint_policy.gd` 并接入 `scripts/hud.gd`（0 新增 `Battle`/`LevelState`/`MissionState` 存档字段），仅上线 2 类高回报情境提示：1) 首次选中可执行当前任务英雄时的「右键任务旗直接派遣」；2) 场上首次有 ≥2 座已建成同类生产建筑时的「双击选中同屏兵营 / 按住 Shift 每座可用兵营各排一名」。同屏最多 1 条、不暂停、可随时关闭、完成真实操作自动消失、独立轻偏好持久化且支持设置页恢复提示。
  - 验收：7 门外语 100.0%；触发/自动消失/手动关闭/重开不轰炸/设置恢复专项回归全绿；`1280×720` 真 Vulkan 8 语水墨金漆 UI 截图直审（0 遮挡/0 截断/0 越界）。
  - 完成记录（2026-12-11）：新增纯表现层 `scripts/battle_hint_policy.gd`（独立 `user://battle_hints.cfg` 持久化，0 新增 `Battle`/`LevelState`/`MissionState`/`HUDState`/`Settings.cloud_text()` 字段），在 `scripts/campaign_mission.gd` 补只读 `has_eligible_pennant_for()`，接入 `scripts/hud.gd`、`scripts/battle.gd` 与 `scripts/settings_panel.gd`（「恢复操作提示」按钮），并补齐 7 门外语全部 7 条新词条（`6296/6296`, 100.0%）。采用北宋水墨金漆横幅（鎏金左竖饰线 + 内容自适应宽度 + 右侧 `[×]` 关闭键），自动避让顶部军情条、任务目标展开面板及 30 波侦报。真 Vulkan `1280×720` 36/36 PASS（0 报错，覆盖 2 类提示触发、真实旗面右键/双击兵营/Shift 批量自动消失、手动关闭、重开不轰炸、设置恢复、`MissionState` 0 额外字段、`Settings.cloud_text()` 零漂移及 8 语含展开任务栏/30 波侦报全截图直审）。**玩家体感检验**：新玩家首次选中任务英雄或建出双兵营时，无需打断节奏或翻帮助页即可一眼看懂右键任务旗派遣与双击/Shift 批量造兵，真实做完一次或点叉即消失永不反复打扰。

- [x] **D2-A｜音频授权台账 `AUDIO_PROVENANCE.md` 与打包白名单/缺失拦截**
  - 前置依赖：D0-D
  - 范围：新增 `docs/AUDIO_PROVENANCE.md` 与机器可读音频清单规范（记录来源、商用/宣传/仓库交接权限、非生成式核验与 SHA-256）；扩展 `tools/build_steam_candidate.py` 放行 `assets/audio/`（`.ogg`/`.wav` 及 `.import`，新增总预算 ≤45 MB）并校验已声明正式资产完整存在（缺失明确失败）；以合法自制最小测试音跑通导入与校验。
  - 验收：音频清单校验正/负例（缺失、哈希漂移、超预算、未审批来源均拦截）与打包白名单单测全绿。
  - 完成记录（2026-12-11）：新增 `docs/AUDIO_PROVENANCE.md`（明确区分「音频工程能力」与「正式商业素材交付状态=`pending_external_supply`」）、`assets/audio/manifest.json`（Schema v1、`budget_bytes=47185920` / 45 MiB 上限）与 `tools/verify_audio_provenance.py`；扩展 `tools/build_steam_candidate.py` 放行 `assets/audio/`（`manifest.json`、`.ogg`/`.wav` 及 `.import`）并接入 `validate_staged_audio()` 缺失/漂移/超预算/未审批硬拦截；同步在 `export_presets.cfg` 全 5 预设 `include_filter` 纳入 `assets/audio/manifest.json`。新增 `tools/test_audio_provenance.py` 3/3 PASS（含正例、9 类负例拦截、以及隔离工程内自制最小 WAV/OGG 经真实 Godot 4.6.3 无头 `--editor --import`、选择性 `.godot/imported` 预置与 `ResourceLoader.load()` 全闭环），`test_build_steam_candidate.py` 6/6 PASS，`verify_audio_provenance.py` 与 `--audit-inventory` 通过。**玩家体感检验**：防止未授权、损坏、缺 `.import` 或超 45 MiB 体积失控的音频混入 Steam 候选包，同时确保无外部商业素材时运行安全回退既有合成不断音。

- [x] **D2-B｜六类高频音效优先级通道与 `GameplayRNG` 零污染**
  - 前置依赖：D2-A
  - 范围：新增 `scripts/battle_audio_presenter.gd` 并改造 `scripts/sfx.gd`：升级 `select`/`order`/`cant`/`alert`/`hit`/`complete`（含复用的 `build_done`）支持外部授权 WAV/OGG 变体加载与无素材合成回退；沿用 `POOL := 10` 拆分为 8 路普通交战 + 2 路玩家指令/重要警报专用通道（不新增子总线）；音高/变体随机使用独立 `RandomNumberGenerator` 彻底隔离 `GameplayRNG`。
  - 验收：四组对照（禁用 / 静音 / 实播外部测试样本 / 注入缺失回退）权威玩法状态与 `capture_gameplay_rng()` 零差异；2 路关键通道在密集交战下不被普通交战声刷掉；退出排空 0 报错。
  - 完成记录（2026-12-11）：新增 `scripts/battle_audio_presenter.gd` 并升级 `scripts/sfx.gd`：1) 为 6 类高频事件（`select`/`order`/`cant`/`alert`/`hit`/`complete` + 别名 `build_done`）支持从 `assets/audio/manifest.json` 加载经审批的外部 WAV/OGG 多变体，缺失/未审批安全回退程序合成；2) 沿用 `POOL=10` 全走 `Master` 总线（0 新增子总线），划分为 8 路普通交战通道 `[0..7]` + 2 路玩家指令/警报/完成专用优先通道 `[8..9]`；3) 播放音高、变体挑选及 `_noise` 均改用独立 `RandomNumberGenerator`（`_audio_rng`/`_synth_rng`），彻底零触碰全局 RNG 与 `GameplayRNG`。隔离 Godot 4.6.3 真实 WAV 导入与通道压测 9/9 PASS（24 连发交战音效全落 `[0..7]` 绝不挤掉 `[8..9]`）；四组全战斗对照（禁用 / 静音 / 实播外部 WAV 变体 / 缺失回退）`capture_gameplay_rng()`、全局 RNG、27 单位血量坐标队列与资源 100% 逐位一致；`--verbose` 活体播放退出排空 `rc=0`、0 报错、0 泄露。**双状态记账**：SFX 工程能力通过，正式商业音效仍保持 `pending_external_supply`（运行时安全合成兜底）。**玩家体感检验**：大规模混战百人挥刀放箭时，玩家的选中、下令、资源不足、敌袭警报与建造完工反馈不再被交战噪音吞没，且绝不破坏战斗确定性。

- [x] **D2-C｜双情绪 BGM 成品优先、防合成串播与云设置零回归**
  - 前置依赖：D2-A
  - 范围：升级 `scripts/music.gd` 支持 `calm` / `battle` 双情绪池加载外部授权 OGG 成品曲；已加载成品的情绪池禁止后台合成线程迟到写入覆盖；淡出归零时暂停闲置播放器降低解码开销；空池安全回退既有合成；选曲随机独立于全局随机。
  - 验收：单池/双池/空池切换、交叉淡变、无合成回流、无双播、正常退出、`Settings.cloud_text()` 零结构漂移回归全绿。收据明确分列「音频工程能力通过」与「正式商业素材交付状态」。
  - 完成记录（2026-12-11）：已升级 `scripts/music.gd`：1) 启动时经 `BattleAudioPresenter.load_bgm_manifest()` 优先加载 `calm`/`battle` 外部审批 OGG 曲池（双池均命中时不启动后台合成线程）；2) 线程安全互斥 + `_add_encoded_track()` / `_add_track()` 双重防串播守卫，杜绝后台合成迟到写入已有外部曲池；3) 新增 `_sync_idle_playback()`，淡出归零或静音时立即暂停闲置播放器（`stream_paused=true` 省去静默 OGG 解码 CPU），切回时平滑恢复且无双播；4) 选曲改用独立 `_playlist_rng` 零触碰全局 RNG。隔离 Godot 4.6.3 真实 OGG 导入与单/双/空池压测 11/11 PASS（`--verbose` 0 报错/0 泄露），实库默认回退与 `Settings.cloud_text()` 零漂移回归通过。**双状态记账**：音频工程能力通过（D2-A/B/C 全通过）；正式商业音频素材交付状态=`pending_external_supply`（运行时安全回退既有程序合成，不提前对外宣称）。**玩家体感检验**：待正式古风 OGG 音轨供给入库后，菜单经营曲与战斗曲将无缝交叉淡变、不混播旧合成音、且静默通道自动暂停解码不拖累帧率。

- [x] **D4-A｜《梁山试炼·双滩告急》8 波固定挑战止损样板**
  - 前置依赖：D0-C
  - 范围：新增 1 套 8 波、10–12 分钟固定配置挑战（复用梁山地图与山前大路/鸭嘴滩/金沙滩三路，英雄上限 2，显式配置每波 `cata`、资源与前一波换边提示，复用顶栏 `_next_attack_lanes()` 预告），保持 `custom` 官方分类，不写经典 30 波续玩槽、不触发官方成就；支持自由重开与独立验收（暂不自动立项第 2 张，待 B 层决策）。
  - 验收：7 门外语 100.0%；全 8 波配置合法性、路线预告准确性、跨模式进入零矿量/倍率串扰、胜败与重开闭环、`1280×720` 真 Vulkan 8 语顶栏/UI 截图直审全绿。
  - 完成记录（2026-12-11）：新增 `scripts/trial_challenges.gd`（8 波固定试炼、420 金 / 260 木 / 28 人口 / 2 员英雄上限、`fixed_scale=true`、显式 `cata` 与 `GATES[i%3]` 精确对齐、波次总计时 `460s` 约 10–12 分钟节奏及前一波换边军令预告），扩展 `scripts/levels/custom_defense.gd`（`ignores_defense_scale()`、内置试炼 `display_title()` 本地化与 `subtitle`/`intro_text` 支持），在 `scripts/battle.gd` 与 `scripts/unit.gd` 双处拦截倍率对固定试炼的串扰（不改写玩家菜单偏好），并在 `scripts/menu.gd` 驻守选单左栏嵌入鎏金入口 `TwinShoalsTrialBtn`。7/7 外语补齐全部 13 条新词条（`6309/6309`, 100.0%）；真 Vulkan `1280×720` 专项 33/33 PASS（0 报错），覆盖 8 波配置校验、从 60 波+随机+最大倍率 `5×/3×` 跨模式直入零扩矿（`6,000`）/零倍率串扰/零偏好篡改、`mode="custom"` 零经典 30 波写槽与零官方成就解锁、全 8 波路线预告与无缩放实刷、胜败与自由重开闭环，以及全部 16 张 8 语驻守选单（0 滚动/0 重叠）与最宽三路波次顶栏截图直审。**玩家体感检验**：为想要 10–12 分钟快节奏重玩挑战的玩家提供开箱即战的双滩换边攻防试炼，顶栏清晰预告下波路线且不受既有倍率或 60 波设置串扰，打完可随时一键重开刷策。

- [x] **D3-A｜冻结 Windows Steam Split 候选与全量存档/八语/探针验收**
  - 前置依赖：D0-A, D0-B, D0-C, D0-D, D1-A, D1-B, D2-A, D2-B, D2-C
  - 范围：纯验收（不夹带功能修改）。用统一后的构建流程从干净提交冻结 `Windows Steam Split` 候选包，验证 0 `.gdignore` 泄露、`steam_package_probe.gd` 全绿、3 DLL `exe_smoke` 哈希一致、全 8 关 `LevelState` & `MissionState` 审计、Build `27310426`（8 幕 + 经典 30 波）& `27290244` 跨版本“读档 → 推进 → 再保存 → 独立重启”闭环、`27252273` 方案 A 拦截、8 语 `1280×720` 真 Vulkan 跨幕简报/情境提示/挑战顶栏全矩阵截图审验。
  - 验收：全项绿灯、0 报错、工作区 0 残留。
  - 完成记录（2026-12-12）：纯验收从干净源码提交 `d50fe4fb` 冻结 `Windows Steam Split` 候选包（`content_version=source-v1:fd9a57b4...`，`split_engine_sha256=c5c2f882...`，`LiangshanHeroes.pck` `1,384,871,140` B / `1320.72 MiB`，53 处 `.gdignore` 0 泄露，选择性缓存预置跳过 110 份无引用旧缓存，3 枚原生 DLL SHA-256 一致）：1) 静态与源码门禁全绿（`verify_save_origin_registry`、`verify_audio_provenance`、`test_build_steam_candidate` 6/6、`test_audio_provenance` 3/3、7/7 外语 `6309/6309` 100.0%、`combat_controls_regression_qa` `rc=0`、`campaign_controls_regression_qa` 35/35、8 幕 `LevelState` 335 字段 + `MissionState` 144 项双进程审计全绿）；2) 包内与身份探针全绿（`steam_package_probe.gd` + 3 DLL `exe_smoke` `1,756/1,756` PASS、`179` 份脚本，`source_identity_probe` 10/10、`content_identity_probe` 10/10）；3) 孤立桌面真 Vulkan `1280×720` 跨版本存读档闭环 **44/44 全绿**（499 项检查 0 报错：Build `27310426` 全 8 幕 + 经典 30 波波间与实交战 30/30、Build `27290244` 3 组 9/9、Build `27252273` 方案 A 旧档拦截保留原档哈希并一键重开 + 经典 30 波续玩 5/5）；4) 冻结 `.pck` 包内 8 语 `D1-A` 跨幕简报 / `D1-B` 情境提示 / `D4-A` 双滩试炼全矩阵 **27/27 PASS**（0 报错，实机截图直审全绿）。收据已落盘 `qa/battle_entry_timing_20261116/windows_candidate_acceptance_d3a_20261212.json`（仅验证，未发布 Steam；音频保持双状态记账：工程全绿、正式商业音频 `pending_external_supply`）。**玩家体感检验**：确保从 Build `27310426` / `27290244` / `27252273` 升级到下个正式版的所有玩家，无论是八幕战役、经典 30 波实交战还是跨幕简报、新手情境提示与 8 波试炼，在真实打包后的 Steam 客户端里都能不断档、不花屏、不缺字。

- [x] **D3-B｜同机独占 600 秒六入口 Vulkan 长测与性能摸底基线**
  - 前置依赖：D3-A
  - 范围：纯验收（宿主机 0 并发 Godot/游戏进程、空闲内存 ≥ 5 GB 窗口执行，否则记 `SKIP` 待空闲复跑）。用 D3-A 冻结候选执行 600 秒六入口 Vulkan Forward+ 长测（`P95 ≤ 16.7 ms`、`P99 ≤ 33.3 ms`、0 警告、0 孤儿节点），并采集经典 30 波 186 单位压力交战帧时与第 3/4/6/7/8 幕冷出征计时基线，附实机截图与收据归档。
  - 验收：长测 `passed: true` / `acceptance_eligible: true`，数据完整落盘，为后续是否定向 BC7 或分帧加载提供依据。
  - 完成记录（2026-12-12）：在宿主机完全独占窗口（**0 个** Godot/游戏进程、空闲内存 `9.73 GB` ≥ 5 GB）对 `D3-A` 冻结候选（`d50fe4fb`，`pck_sha256=2fc96071...`）完成全量实机长测与性能摸底：1) **600 秒六入口 Vulkan Forward+ 长测** `passed: true` / `acceptance_eligible: true`（`actual=604.78s`、`17` 轮、`98` 次切换、**0 错误 / 0 警告 / 0 孤儿节点**，`max_minute_p95=6.91ms ≤ 16.7ms`、`max_minute_p99=9.25ms ≤ 33.3ms`，全 10 项内存/资源回收容差通过、无单调泄漏、`campaign.cfg` 零改写）；2) **5 幕独立进程冷出征基线（5/5 PASS）**：第 3 幕 `542.3ms`、第 4 幕 `468.8ms`、第 6 幕 `367.0ms`、第 7 幕 `534.1ms`、第 8 幕 `481.4ms`（全部 `< 0.59s`，显存贴图 `345–386 MiB`，当前无需激进全局 BC7 或入侵式分帧重写）；3) **经典 30 波 218 单位 / 151 敌三波合围实交战压力基线（3/3 PASS）**：3 轮 300 帧采样均值 `9.65–12.41ms`（`~80–103 FPS`）、热态 P95 `18.14–18.58ms`、P99 `21.60–27.61ms`（约 `1,526–1,558` draw calls），并直审实机混战与第 8 幕截图。收据已落盘 `qa/battle_entry_timing_20261116/windows_vulkan_soak_d3b_20261212.json`。**玩家体感检验**：证明新候选包在连续 10 分钟高频跨模式切换与 200+ 单位三帅合围混战下仍保持流畅高帧、0 内存泄漏与半秒级冷出征响应，无卡顿崩溃隐忧。

---

## 已归档队列（2026-12-10 战役重塑主线 C0–C5，已随 Build `27290244` / `27310426` 正式上线）

- `[x]` **C0–C5（全部 12 项）**：八幕战役重塑、三档难度、战前简报、北宋水墨八幕舆图、展示型《梁山聚义录》、8 语 6,250→6,289 词条、方案 A 旧档升级及 600 秒 Vulkan 长测全绿，并已合并 `main` 发布至 Steam Windows `default` Build `27290244` 及后续打磨版 Build `27310426`（详见 [CAMPAIGN_REWORK_PLAN_20261210.md](CAMPAIGN_REWORK_PLAN_20261210.md) 与 [windows_steam_release_27310426.json](../qa/battle_entry_timing_20261116/windows_steam_release_27310426.json)）。
- `[x]` **N1–N7（2026-12-09 ~ 2026-12-10）**：8 语全量扩展、60 枚重绘成就图标、140 敌群热路径优化与旧版兼容收官。

---

## 执行日志

- `2026-12-11 18:27`：经用户批准 `/goal` 定稿，完成规划落盘（`docs/NEXT_STAGE_PLAN_20261211.md`）与 `docs/NIGHTLY_QUEUE.md` 切换至 `D0 → D4` 12 条原子队列。下一待执行条目：**D0-A**。
- `2026-12-12 01:01`：`SKIP`（拟领取 **D3-A**，保持 `[ ]`）。独占槽位检查发现宿主机存在命令行指向 `D:\AI项目\水浒\开发工程` 的运行中 Godot 进程（`PID 22320`，启动于 `2026-12-11 20:41:01`，`Godot_v4.6.3-stable_win64.exe --headless --path D:\AI项目\水浒\开发工程 --script D:\CodexTemp\lsh_d3a_audit\audit.gd`；另存在其他项目 `盲盒` 的 `PID 41912` / `17592`）。严格遵守不强杀原则，未启动 Godot、未修改源码或存档，立即结束本轮。
- `2026-12-12 02:01`：`SKIP`（拟领取 **D3-A**，保持 `[ ]`）。独占槽位检查仍检测到命令行指向 `D:\AI项目\水浒\开发工程` 的运行中 Godot 进程（`PID 22320`，启动于 `2026-12-11 20:41:01`，`Godot_v4.6.3-stable_win64.exe --headless --path D:\AI项目\水浒\开发工程 --script D:\CodexTemp\lsh_d3a_audit\audit.gd`；另存在其他项目 `盲盒` 的 `PID 41912` / `17592`）。严格遵守不强杀原则，未启动 Godot、未修改源码或存档，立即结束本轮。
- `2026-12-12 03:01`：`SKIP`（拟领取 **D3-A**，保持 `[ ]`）。独占槽位检查仍检测到命令行指向 `D:\AI项目\水浒\开发工程` 的运行中 Godot 进程（`PID 22320`，启动于 `2026-12-11 20:41:01`，`Godot_v4.6.3-stable_win64.exe --headless --path D:\AI项目\水浒\开发工程 --script D:\CodexTemp\lsh_d3a_audit\audit.gd`；另存在其他项目 `盲盒` 的 `PID 41912` / `17592`）。严格遵守不强杀原则，未启动 Godot、未修改源码或存档，立即结束本轮。
- `2026-12-12 04:01`：`SKIP`（拟领取 **D3-A**，保持 `[ ]`）。独占槽位检查仍检测到命令行指向 `D:\AI项目\水浒\开发工程` 的运行中 Godot 进程（`PID 22320`，启动于 `2026-12-11 20:41:01`，`Godot_v4.6.3-stable_win64.exe --headless --path D:\AI项目\水浒\开发工程 --script D:\CodexTemp\lsh_d3a_audit\audit.gd`；另存在其他项目 `盲盒` 的 `PID 41912` / `17592`）。严格遵守不强杀原则，未启动 Godot、未修改源码或存档，立即结束本轮。
- `2026-12-12 05:01`：`SKIP`（拟领取 **D3-A**，保持 `[ ]`）。独占槽位检查仍检测到命令行指向 `D:\AI项目\水浒\开发工程` 的运行中 Godot 进程（`PID 22320`，启动于 `2026/12/11 20:41:01`，`Godot_v4.6.3-stable_win64.exe --headless --path D:\AI项目\水浒\开发工程 --script D:\CodexTemp\lsh_d3a_audit\audit.gd`；另存在其他项目 `盲盒` 的 `PID 41912` / `17592`）。严格遵守不强杀原则，未启动 Godot、未修改源码或存档，立即结束本轮。
- `2026-12-12 06:01`：`SKIP`（拟领取 **D3-A**，保持 `[ ]`）。独占槽位检查仍检测到命令行指向 `D:\AI项目\水浒\开发工程` 的运行中 Godot 进程（`PID 22320`，启动于 `2026/12/11 20:41:01`，`Godot_v4.6.3-stable_win64.exe --headless --path D:\AI项目\水浒\开发工程 --script D:\CodexTemp\lsh_d3a_audit\audit.gd`；另存在其他项目 `盲盒` 的 `PID 41912` / `17592`）。严格遵守不强杀原则，未启动 Godot、未修改源码或存档，立即结束本轮。
- `2026-12-12 07:20`：**D0 → D4 全部 12 条原子任务已完成并验收推送**（`D0-A/B/C/D`、`D1-A/B`、`D2-A/B/C`、`D4-A`、`D3-A`、`D3-B` 12/12 `[x]`）。分支保持在 `codex/sync-20260905-stable`（未合并 `main`、未上传 Steam）；正式商业音频素材交付状态保持 `pending_external_supply`（D2 工程门禁全绿、运行时合成兜底），B 层扩张（第 2 张试炼/1v1 扩展/第 9 幕）按门禁冻结等待外部反馈数据与开发者 5 分钟实机冷跑。
- `2026-12-12 07:01`：`SKIP`（拟领取 **D3-A**，保持 `[ ]`）。独占槽位检查检测到运行中的 `LiangshanHeroes.exe` 进程（`PID 33908`，启动于 `2026/12/12 6:58:40`，`D:\CodexTemp\lsh_d3a_20261212\vulkan_checks\f2\game\LiangshanHeroes.exe --rendering-method forward_plus --rendering-driver vulkan --resolution 1280x720 --log-file D:\CodexTemp\lsh_d3a_20261212\vulkan_checks\f2\game.log -- --offline-playtest`；空闲内存 `9.09 GB`）。严格遵守不强杀原则，未启动 Godot、未修改源码或存档，立即结束本轮。
