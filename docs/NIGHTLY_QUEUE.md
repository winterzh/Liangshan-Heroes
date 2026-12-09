# 水浒夜间自动开发与验收队列（Nightly Queue）

> 适用分支：`codex/sync-20260905-stable`
> 触发方式：后台定时自动化 `水浒夜间自动开发与验收`（每天 `01:00–08:00 Asia/Shanghai` 每小时整点运行一轮，每轮新开干净对话）。

## 执行红线与单轮协议（每轮必读）

1. **严格遵守 [AGENTS.md](../AGENTS.md)**：
   - 仅在 `codex/sync-20260905-stable` 分支工作；**严禁**合并 `main`、**严禁**上传或发布 Steam、**严禁**修改或上传玩家存档/凭据/Steam 缓存、**严禁**执行全盘 `git add` 或强推。
   - 推送前核对分支、差异、文件大小与敏感内容，不把无关临时产物混入提交；只读检查无变化时不创建空提交。
2. **独占引擎槽位保护**：
   - 开始任何工作前先检查宿主机正在运行的 `Godot` 进程（含 `Godot_v4.6.3-stable_win64.exe` 或 `LiangshanHeroes.exe`）：
     - 若执行 **N4（600 秒 Vulkan 长测）**，要求全机 **0 个**任何项目的 Godot/游戏进程且空闲内存 ≥ 5 GB；否则切勿强杀，记录 `SKIP` 后结束本轮。
     - 若执行 **N1/N2/N3/N5/N6**，仅在检测到命令行指向 `D:\AI项目\水浒` 的 Godot 进程或 `LiangshanHeroes.exe` 时 `SKIP`（避免误被其他项目的残留窗口阻塞，但也绝不强杀其他项目进程）。
   - 运行所有 Godot 验证一律使用本机 [godot.local.txt](../godot.local.txt) 路径，并强制设置 `STEAM_DISABLED=1` 与隔离的 `APPDATA` / `LOCALAPPDATA` / `TEMP` / `TMP`；若用到 `run_rts_refinement_qa.py` 系列脚本，务必传入短输出路径 `--out D:\CodexTemp\...` 并于完成后清理。
3. **每轮只完成 1 个条目（完整闭环）**：
   - 领取下方第一个状态为 `[ ]` 且前置依赖已 `[x]` 的条目（若存在超过 90 分钟仍停留在 `[~]` 的异常中断条目，确认无 Godot 进程后可接续收尾）。
   - 先将其改为 `[~]`，完成后跑齐对应验证、同步更新 `docs/WORKLOG.md`、`docs/PROJECT_STATUS.md`、`docs/DEVELOPMENT_PLAN.md`、`docs/SOURCE_SETUP.md`，按逐文件白名单 `git add` 提交并推送 `origin codex/sync-20260905-stable`，回读远端 SHA 后改为 `[x]` 并填写结果摘要。
4. **遇阻不编造、不死循环**：
   - 若某条目需要人工授权或修复 2 轮仍未通过，保留原始失败证据，将该条目改为 `[!]` 并写清阻塞原因与日志路径，结束本轮（下一轮自动跳到下一条无阻塞依赖的任务）。

状态说明：`[ ]` 待执行 · `[~]` 执行中 · `[x]` 已完成并推送 · `[!]` 阻塞待人工处理

---

## 任务队列（按优先级串行）

- [x] **N1｜收尾当前工作区 8 语 Steam 好友状态与 Build 27231033 登记**
  - 前置依赖：无
  - 范围：核对当前工作区未提交的 3 个文件（`scripts/steam_presence.gd`、`tools/steam_presence_regression_qa.gd`、`scripts/run_campaign_save_version.gd`），补齐可能遗漏的 8 语断言或边界问题（0 新增实例字段、不改存档格式）。
  - 验收：`python tools/manage_locales.py status` 7/7 语种 100%（0 缺失、0 占位符错配）；隔离运行 `tools/steam_presence_regression_qa.gd` 全绿通过。
  - 完成记录（2026-12-09 试运行）：同步修复 `tools/verify_platform_exports.py`（8 语清单白名单替换旧 `catalog.json`）与 `tools/run_rts_refinement_qa.py`（支持 `sparse-checkout` 下受控合同 `git show HEAD:` 只读回退）；`manage_locales.py status` 7/7 5,381/5,381（100%），`steam_presence_regression_qa.gd` 隔离快照 **115/115 PASS**（`source_drift: []`、`checkout_drift: []`）。注：同批附带运行的旧套件 `steam_cloud_regression_qa.gd` 因未适配新增的 `run_campaign_progress_gate.gd` 门禁未通过，与本条目无关。

- [x] **N2｜Build 27231033 27 进程全模式旧档兼容闭环复验**
  - 前置依赖：N1
  - 范围：参考 2026-12-08 Build `26921663` 旧档复验流程，使用本机 Steam 正式版 Build `27231033`（`STEAM_DISABLED=1` + 隔离档案）覆盖 `level1`–`level8` 与 `classic30` 共 9 模式生成首代旧档，再由当前 8 语候选执行续玩恢复、实帧推进、二代再保存与独立进程复读闭环。
  - 验收：9/9 模式、27 个隔离进程全绿 PASS，0 脚本报错，原始槽位身份与内容保留完整。
  - 收尾：保存结构化收据至 `qa/`，更新 `docs/` 四份交接文档并按白名单提交推送。
  - 完成记录（2026-12-09 01:32）：以 SteamCMD 隔离版 Build `27231033`（`D:\CodexTemp\lsh_steam_dl_27231033\install\LiangshanHeroes.exe`）完成 9/9 模式首代落盘（9/9 `exit_code=0`），再由当前候选 `41fe5ace` 经 18 个独立 `1280×720` Vulkan Forward+ 进程完成续玩恢复、Build `27231033` 身份校验、实帧推进（各 `+24` tick）、二代再保存与独立重启复读，**9/9 模式、27 进程、261/261 PASS**（0 脚本/引擎报错）；结构化收据存至 `qa/battle_entry_timing_20261116/windows_build_27231033_compat_41fe5ace.json`。

- [x] **N3｜8 语新版 Windows 候选包导出、包内探针与离线冒烟**
  - 前置依赖：N1
  - 范围：使用 `tools/build_steam_candidate.py`（或既有冻结导出流程）在隔离目录导出 Windows 候选包，确认工作区零 `.import` 未跟踪残留；运行 `tools/steam_package_probe.gd`（核验 8 语清单与词典包完整打包）及导出成品隔离离线 Vulkan 启动冒烟。
  - 验收：`EXPORT_RC=0`、`steam_package_probe.gd` 全绿、`EXE_SMOKE_RC=0`、0 报错；记录产物大小与 SHA-256（切勿将导出 EXE/PCK/安装包加入 Git）。
  - 收尾：更新 `docs/` 四份交接文档并按白名单提交推送。
  - 完成记录（2026-12-09 02:10）：在隔离目录 `D:\CodexTemp\lsh_win_candidate_n3` 按冻结 `Windows Steam Split` 流程导出 `5813247f` 8 语候选包（`EXPORT_RC=0`，工作区 0 未跟踪 `.import` 残留，`content_version` `source-v1:a63a6dda1c9d9dad75d5c6a67343470a80d1aeeea5e2d0aa93755247f51bfaf4`，`SPLIT_ID` `45c7248767b6478f50dadb25d7881072d85bc0fa53cfc8dc797491eb90086c37`）；`LiangshanHeroes.exe`（`104,886,784` B，SHA-256 `d172e407132282594f00322cf2fb648c43eeb408ab48d7d600f8b2c151e284a4`）、`LiangshanHeroes.pck`（`1,752,045,440` B，SHA-256 `05ac72699478f2e3cd797ec72c35ed0c0ec5cde34666c05fb84b38699004dd68`）及 3 枚原生 DLL 哈希一致；`tools/steam_package_probe.gd` **1,742/1,742 PASS**（8 语清单与 7×5,381 词典、109 传记、172 脚本全过），`EXE_SMOKE_RC=0`、`VULKAN_SMOKE_RC=0`（`1280×720` Vulkan `1.4.357` Forward+ 0 报错），临时构建目录已清理。

- [x] **N4｜独占 600 秒六入口 Vulkan Forward+ 长测验收**
  - 前置依赖：N3
  - 范围：先核对宿主机空闲内存（建议 ≥ 5 GB）与 0 并发 Godot/游戏进程；独占运行 `tools/run_campaign_mode_soak.ps1` 完成完整 600 秒六入口 Vulkan Forward+ 长测（`1280×720`、隔离档案、`STEAM_DISABLED=1`）。
  - 验收：各完整分钟最差 P95 ≤ 16.7 ms、P99 ≤ 33.3 ms、0 警告、0 孤儿节点、资源/显存/节点收敛且 `passed: true`。若遇宿主机竞争导致失败，如实保留原始失败记录并标 `[!]`，不伪造通过。
  - 收尾：保存长测收据，更新 `docs/` 四份交接文档并按白名单提交推送。
  - 完成记录（2026-12-09 12:01）：宿主机空闲窗口（起步可用内存 `8.95 GB`、0 并发 Godot/游戏进程）独占复跑 `tools/run_campaign_mode_soak.ps1` 全绿通过（`exit_code=0`、`warnings_count=0`、`passed: true`、`acceptance_eligible: true`、`failures: []`）：实跑 `604.826` 秒、10 个完整分钟、**37 次进出**、各分钟最高 **P95／P99 `14.223 / 14.594 ms`**（门槛 `16.7 / 33.3 ms`）、`campaign.cfg` 字节未变、0 孤儿节点，热基线后 `render_texture_bytes` `-0.7 MiB`、`render_buffer_bytes` `-1.3 MiB`、`render_video_bytes` `-2.0 MiB`、`object_count` `-11`、`resource_count` `+2`、`node_count` `0`（收据保留于 `D:\CodexTemp\shuihu_n4_soak_20261209_run2\out\campaign_mode_soak.json`）。注：首轮（`run1`，`610.870` 秒、36 次进出、P95／P99 `14.211 / 14.597 ms`、`runtime_checks_passed: true`、`failures: []`）因退出瞬时出现偶发 `ObjectDB instances leaked at exit` 警告未作放行收据（原始证据保留于 `D:\CodexTemp\shuihu_n4_soak_20261209_run1`；3 轮 `--verbose` 探针与第 2 轮完整长测均 0 警告）。

- [x] **N5｜8 语全八幕战役（第 1、3、4、5、6、7、8 关）真 Vulkan UI 干涉巡检与修复**
  - 前置依赖：N1
  - 范围：此前已完成第 2 关与主菜单/设置/图鉴/编辑器巡检；本条目在 `1280×720` 真 Vulkan 下覆盖其余 7 个战役关卡的战斗 HUD、任务栏、快捷按钮、开场对白与结算页（重点查 `ko`/`ru`/`de`/`es` 与 `en` 宽语），修复发现的文本溢出、重叠或越界（0 新增实例字段、不改存档格式）。
  - 验收：`python tools/manage_locales.py status` 7/7 100%；修复后复验全部巡检屏幕 0 重叠、0 文本溢出、0 视口越界。
  - 收尾：更新 `docs/` 四份交接文档并按白名单提交推送（若改动了代码/词典，同步在队列末尾追加一轮 N3/N4 复验提示）。
  - 完成记录（2026-12-09 16:17）：在 `1280×720` 真 Vulkan 下完成第 1、3、4、5、6、7、8 关 × 8 语（808 屏，涵盖全部开场对白页、备战、战斗 HUD、展开任务栏与全部真实关卡快捷按钮、信息抽屉、建筑命令卡、祝家庄 9 态补员提示、暂停与胜负结算）巡检并修复 7 类实机问题：1) 清理 `ko`/`ru`/`de`/`es` 共 230 处字面 `\n` 转义缺陷（77/34/40/79）并在 `tools/manage_locales.py` 新增 `esc_nl` 门禁；2) 精简西语备战横幅文案避免 3 行截断；3) `scripts/hud.gd` 统一 `_res_idle` 紧凑无边距样式、宽语桌面资源栏自适应 `16px`/紧凑间距并动态联动 `_layout_hero_bar()`/`_layout_top_status()` 消除资源栏与英雄栏 `9px` 重叠；4) `scripts/campaign_mission.gd` 为 `add_level_button()` 补齐 `AUTOWRAP_WORD_SMART`；5) `scripts/hud.gd` 放宽无排队时非英雄窄窗阈值至 `1150px` 并新增 `_fit_info_name_font()` 消除长建筑名截断，同时修复 `_intro_btn.reparent()` 丢失 `Localize` 绑定；6) `scripts/zhujiazhuang_recovery_hint.gd` 补齐初始最小宽度消除首帧竖向拉高；7) 顺带修复 `scripts/run_hud_messages_state.gd` 捕获战报悬浮条时未比对译文导致非简中语种触发 `HUD_TOAST_TEXT` 的存档拦截。复验 `manage_locales.py status` 7/7 5,381/5,381（`missing=0 extra=0 ph_mismatch=0 esc_nl=0`），全部 7 关 × 8 语 808 屏 0 重叠/0 溢出/0 越界/0 字面 `\n`，第三章西语两进程真 Vulkan 存读档与 6 语实时切换 `P1_RC=0`/`P2_RC=0` 全绿。因改动了代码与词典，已于下方追加 N7（Build `27252273` 旧档兼容登记与 N3/N4 复验闭环）。

- [x] **N6｜低风险性能热点剖析与零存档改动优化（机动打磨）**
  - 前置依赖：N4, N5
  - 范围：仅在前序发版验收与 UI 巡检全部完成后执行。在不新增 `Battle`/`Unit`/`Level` 实例字段、不改动玩法数值与存档结构的前提下，做一轮 126+ 单位交战或进场热路径剖析，落地 1 组低风险可量化优化。
  - 验收：同机对照数据提升明确，既有等价回归 + HUD 专项 + 两进程 Vulkan 存读档全绿。
  - 收尾：更新 `docs/` 四份交接文档并按白名单提交推送。
  - 完成记录（2026-12-09 17:15）：在 0 新增实例字段、0 存档格式改动约束下，围绕 140 敌群（166 总单位）实机交战热路径优化 4 个核心脚本：1) `scripts/crowd_separation.gd`（单移动配置改用紧凑平坦整数数组网格 `flat_max`/`flat_arrs` 替代 3×3 `Vector2i` 字典查找、以 `nav_x0`/`nav_y0` 替代 `Rect2` 分配并内联 `is_holding_ground()`）；2) `scripts/game_map.gd`（新增 `const _SPEED_LIANG`/`_SPEED_GUAN` 64 位浮点直查表消除 `speed_mult_at()` 双层字典查找，`_segment_open()` 射线循环内直调已验 `nav.is_point_solid` 并以精确 `0.03125` 替代除 32）；3) `scripts/battle.gd`（`_grid_build()` 无高度场路径直算 `GameMap.ISO * upos` 与静态类型 `Unit` 访问、`can_unit_step()`/`_aura_pass()`/`_foe_within()` 稀疏桶直扫免 3×3/7×7 字典空查、`_auto_micro_pass()` 合并双遍历并将 `frame_mod != ai_tick_phase` 前置、`Battle._process()` 以 `_has_alive_enemy()` 短路替代全表计数、`_nearest_foe_*`/`_focus_target()` 平方距离与类型化扫描）；4) `scripts/unit.gd`（`_physics_process()` 短路无伴随角色时的冗余校验、`_phys_body()` 单次缓存 `real_battle` 避免反复 `get_script()`、`_follow_path()` 缓存 `path_size`/`cur_pos`、`_face_dir()` 内联四象限朝向复用 `sdx`）。同机交错 3+3 轮真 Vulkan `1280×720` 对照：`march_140` 中位 `5094.8 → 4619.0 us/f`（`-9.3%`，静载 `-17.4%`）、`clash_140` 中位 `5455.4 → 4827.7 us/f`（`-11.5%`，静载 `-19.5%`，`sep -10.2%`、`automicro -17.1%`、`aura -15.5%`、`unit -14.4%`、`bproc -18.4%`）；420 帧全战斗确定性 `det_equiv` 7/7 SHA-256 比特级全同；冻结回归 `crowd_buffer_qa` 105/105（82,872 位置校验）、`segment_navigation_qa` 58/58（81,000 次比对）、`enemy_candidates_qa` PASS、`combat_controls_regression_qa` 95/95、`rts_hud_snapshot_qa` 38/38 全绿；`level5`（含高度场）两进程真 Vulkan `1280×720` 存读档 `+24` tick 闭环 `P1_RC=0`/`P2_RC=0`（0 报错）。

- [!] **N7｜登记 Build 27252273 旧档兼容并复验候选导出、旧档闭环与独占 600 秒长测（N5/N6 后复验）**
  - 前置依赖：N5, N6
  - 范围：在 `scripts/run_campaign_save_version.gd` 登记 Steam Windows 正式版 Build `27252273` 身份；完成 Build `27252273` 旧档兼容复验、冻结 `Windows Steam Split` 候选导出与 `steam_package_probe.gd`（1,742/1,742）+ 离线 Vulkan 冒烟，以及宿主机空闲窗口独占 600 秒六入口 Vulkan Forward+ 长测。
  - 验收：旧档兼容全绿、包内探针与冒烟全绿、600 秒长测 P95 ≤ 16.7 ms / P99 ≤ 33.3 ms / 0 警告 / 0 孤儿节点 / `passed: true`（严禁自动合并 `main` 或上传 Steam）。
  - 收尾：保存收据，更新 `docs/` 四份交接文档并按白名单提交推送。
  - 阶段进展与阻塞记录（2026-12-10 04:24）：
    - **已完成且全绿**：1) `scripts/run_campaign_save_version.gd`（`d1b3810c`）登记 Build `27252273` 并在实机旧档复验中捕获并修复 **Build `27250046` 与 Build `27252273` 的 `SPLIT_ID` 哈希算法纠偏**（实机运行 `run_content_identity.gd` 使用 `sha256("liangshan-windows-split-v1\n<exe>\n<pck>")` 而非 `<exe>:<pck>`；正确值分别为 `668232f6fe90baa9f2e9b61fdbb42581be101c495105332bbccb309a4cfe0046` 与 `997c5dd1cd9e67312f09d3ff1e8b9ad9f6830639d33f295f60b1ffa272c1abef`）；2) Build `27252273` 真实已发布 EXE（`D:\CodexTemp\lsh_steam_dl_27252273\install\LiangshanHeroes.exe`）9 模式 27 进程隔离闭环（`level1`–`level8` + `classic30`，Vulkan Forward+ `1280×720`，各推进 `+24` tick 再存再读）**9/9 模式、27/27 进程、270/270 PASS**（0 报错，收据 `qa/battle_entry_timing_20261116/windows_build_27252273_compat_d1b3810c.json`），另实机 2 进程抽检 Build `27250046` `level1` 恢复通过（`B27250046_OK=true`、`legacy=true`）；3) `d1b3810c` 隔离冻结 `Windows Steam Split` 候选导出（`D:\CodexTemp\lsh_win_candidate_n7`，已清理，工作区 0 未跟踪 `.import` 残留）：`IMPORT_RC=0`、`EXPORT_RC=0`、`content_version` `source-v1:f80a7d14d4d5ce6ae49b72de35283576cc1795133972cc6076f4047ced542f6c`、真实 `SPLIT_ID` `89183f236cb2c9fc339631dc352b65183475879585daae979a826d9679631ad0`、`LiangshanHeroes.exe`（`104,886,784` B SHA-256 `d172e407132282594f00322cf2fb648c43eeb408ab48d7d600f8b2c151e284a4`）、`LiangshanHeroes.pck`（`1,755,534,704` B SHA-256 `2e47afee58ca437eb565c18e0c185e813d09cade24a88076cf2c9f0b29103ee5`），`steam_package_probe.gd` **1,742/1,742 PASS**，原生 3 DLL `exe_smoke` 全过、`1280×720` Vulkan 离线冒烟 `VULKAN_SMOKE_RC=0`（0 报错）。
    - **唯余阻塞（独占 600 秒长测）**：2 轮独占 600 秒 Vulkan Forward+ 长测均在 0 并发起步（`10.26 / 10.20 GB` 空闲内存）下稳定运行：第 1 轮完成 **7 次进出**（`P95 14.175–14.354 ms`、0 警告、100% 释放），第 2 轮完成 **6 个完整分钟 / 17 次进出**（`P95 14.070–14.306 ms`、`P99 14.390–15.642 ms`、0 警告、100% 释放），均因中途宿主机并行其他项目（`盲盒` 与 `修仙分身`）持续拉起 Godot 测试引发磁盘/CPU 竞争，使源码态 6,646 文件全量哈希超出 `BATTLE_LOADING_TIMEOUT_MSEC=25s` 而按超时中止。按红线第 2/4 条未强杀他项目进程且保留 2 轮原始证据（`D:\CodexTemp\shuihu_n7_soak_20261210\out`、`D:\CodexTemp\shuihu_n7_soak_20261210_run2\out`），待他项目停止并发 Godot 测试的连续 10 分钟空闲窗口直接补跑 `tools/run_campaign_mode_soak.ps1` 即可闭环。

---

## 夜间执行日志

- `2026-12-09 00:26`：初始化夜间任务队列，等待定时自动化启用后按轮推进。
- `2026-12-09 00:41`：完成 **N1** 试运行（8 语 `steam_presence` + Build `27231033` 登记 + `verify_platform_exports.py`/`run_rts_refinement_qa.py` 8 语与稀疏检出适配），`manage_locales.py status` 7/7 100%，`steam_presence_regression_qa.gd` **115/115 PASS**；同步文档并推送 `codex/sync-20260905-stable`。下一待执行条目：**N2**。
- `2026-12-09 01:32`：完成 **N2**（Build `27231033` 9 模式 27 进程全模式旧档兼容闭环复验），9/9 模式、27 进程、**261/261 PASS**（0 脚本报错，各模式实帧推进 `+24` tick，原始 `BUILD_27231033_CONTENT`/`BUILD_27231033_SPLIT_ID` 保留完整）；保存结构化收据 `qa/battle_entry_timing_20261116/windows_build_27231033_compat_41fe5ace.json`，同步文档并推送 `codex/sync-20260905-stable`。下一待执行条目：**N3**。
- `2026-12-09 01:01`：SKIP（独占槽位冲突）—— 检测到工作区存在进行中条目 **N2**（`[~]`，修改于 `00:45`）且宿主机正运行 `LiangshanHeroes.exe`（PID `13384`，`D:\CodexTemp\lsh_steam_dl_27231033\install\LiangshanHeroes.exe --windowed --resolution 1280x720`，由 `compat_27231033/run_phase1_all.py` 拉起）；按槽位保护规则未强杀进程、未推进队列，等待当前 **N2** 轮次收尾。
- `2026-12-09 02:10`：完成 **N3**（8 语新版 Windows 候选包冻结导出、包内探针与离线 Vulkan 冒烟），`EXPORT_RC=0`、工作区 0 未跟踪 `.import` 残留、`steam_package_probe.gd` **1,742/1,742 PASS**、`EXE_SMOKE_RC=0`、`VULKAN_SMOKE_RC=0`（0 报错）；记录 `LiangshanHeroes.exe`（`104,886,784` B）与 `LiangshanHeroes.pck`（`1,752,045,440` B）SHA-256，已清理临时目录并同步文档推送 `codex/sync-20260905-stable`。下一待执行条目：**N4**（需宿主机 0 并发 Godot/游戏进程且空闲内存 ≥ 5 GB）。
- `2026-12-09 03:01`：SKIP（独占槽位冲突，**N4** 要求全机 0 个任何项目的 Godot/游戏进程）—— 宿主机空闲内存 `11.88 GB`（满足 ≥ 5 GB），但检测到跨项目 Godot 进程正在运行：`Godot_v4.6.3-stable_win64_console.exe`（PID `20796`）与 `Godot_v4.6.3-stable_win64.exe`（PID `36372`），命令行指向 `c:\Users\rsb\Desktop\Godot_v4.6.3-stable_win64.exe\盲盒`（脚本 `D:\CodexTemp\manghe\ui_cohesion_20261208_2219_unbox\capture_unbox_tex.gd`）。按槽位保护规则未强杀进程、保持 **N4** 为 `[ ]` 并立即结束本轮。
- `2026-12-09 04:01`：SKIP（独占槽位冲突，**N4** 要求全机 0 个任何项目的 Godot/游戏进程）—— 宿主机空闲内存 `11.69 GB`（满足 ≥ 5 GB），但仍检测到跨项目 Godot 进程正在运行：`Godot_v4.6.3-stable_win64_console.exe`（PID `20796`）与 `Godot_v4.6.3-stable_win64.exe`（PID `36372`），命令行指向 `c:\Users\rsb\Desktop\Godot_v4.6.3-stable_win64.exe\盲盒`（脚本 `D:\CodexTemp\manghe\ui_cohesion_20261208_2219_unbox\capture_unbox_tex.gd`）。按槽位保护规则未强杀进程、保持 **N4** 为 `[ ]` 并立即结束本轮。
- `2026-12-09 05:01`：SKIP（独占槽位冲突，**N4** 要求全机 0 个任何项目的 Godot/游戏进程）—— 宿主机空闲内存 `11.69 GB`（满足 ≥ 5 GB），但仍检测到跨项目 Godot 进程正在运行：`Godot_v4.6.3-stable_win64_console.exe`（PID `20796`）与 `Godot_v4.6.3-stable_win64.exe`（PID `36372`），命令行指向 `c:\Users\rsb\Desktop\Godot_v4.6.3-stable_win64.exe\盲盒`（脚本 `D:\CodexTemp\manghe\ui_cohesion_20261208_2219_unbox\capture_unbox_tex.gd`）。按槽位保护规则未强杀进程、保持 **N4** 为 `[ ]` 并立即结束本轮。
- `2026-12-09 06:01`：SKIP（独占槽位冲突，**N4** 要求全机 0 个任何项目的 Godot/游戏进程）—— 宿主机空闲内存 `11.92 GB`（满足 ≥ 5 GB），但仍检测到跨项目 Godot 进程正在运行：`Godot_v4.6.3-stable_win64_console.exe`（PID `20796`）与 `Godot_v4.6.3-stable_win64.exe`（PID `36372`），命令行指向 `c:\Users\rsb\Desktop\Godot_v4.6.3-stable_win64.exe\盲盒`（脚本 `D:\CodexTemp\manghe\ui_cohesion_20261208_2219_unbox\capture_unbox_tex.gd`）。按槽位保护规则未强杀进程、保持 **N4** 为 `[ ]` 并立即结束本轮。
- `2026-12-09 07:01`：SKIP（独占槽位冲突，**N4** 要求全机 0 个任何项目的 Godot/游戏进程）—— 宿主机空闲内存 `11.76 GB`（满足 ≥ 5 GB），但仍检测到跨项目 Godot 进程正在运行：`Godot_v4.6.3-stable_win64_console.exe`（PID `20796`）与 `Godot_v4.6.3-stable_win64.exe`（PID `36372`），命令行指向 `c:\Users\rsb\Desktop\Godot_v4.6.3-stable_win64.exe\盲盒`（脚本 `D:\CodexTemp\manghe\ui_cohesion_20261208_2219_unbox\capture_unbox_tex.gd`）。按槽位保护规则未强杀进程、保持 **N4** 为 `[ ]` 并立即结束本轮。
- `2026-12-09 08:01`：SKIP（独占槽位冲突，**N4** 要求全机 0 个任何项目的 Godot/游戏进程）—— 宿主机空闲内存 `11.76 GB`（满足 ≥ 5 GB），但仍检测到跨项目 Godot 进程正在运行：`Godot_v4.6.3-stable_win64_console.exe`（PID `20796`）与 `Godot_v4.6.3-stable_win64.exe`（PID `36372`），命令行指向 `c:\Users\rsb\Desktop\Godot_v4.6.3-stable_win64.exe\盲盒`（脚本 `D:\CodexTemp\manghe\ui_cohesion_20261208_2219_unbox\capture_unbox_tex.gd`）。按槽位保护规则未强杀进程、保持 **N4** 为 `[ ]` 并立即结束本轮。
- `2026-12-09 12:02`：完成 **N4**（独占 600 秒六入口 Vulkan Forward+ 长测全绿通过）：第 2 轮（起步空闲内存 `8.95 GB`、0 并发 Godot/游戏进程）实跑 `604.826` 秒、37 次进出、各分钟最高 P95／P99 `14.223 / 14.594 ms`、`exit_code=0`、`warnings_count=0`、0 孤儿节点、`passed: true`（首轮 `610.870` 秒退出时遇偶发 `ObjectDB` 警告已如实保留于 `D:\CodexTemp\shuihu_n4_soak_20261209_run1`）。至此 8 语新版技术发布门槛（N1–N4）全部全绿就绪，同步文档并推送 `codex/sync-20260905-stable`。下一待执行条目：**N5**。
- `2026-12-09 16:17`：完成 **N5**（剩余 7 幕战役 8 语 `1280×720` 真 Vulkan UI 干涉巡检与修复）：修复 `ko`/`ru`/`de`/`es` 共 230 处字面 `\n` 缺陷并在 `manage_locales.py` 补齐 `esc_nl` 门禁、修复经济关资源栏与英雄栏 `9px` 重叠与宽语备战顶栏截断、补齐 `add_level_button()` 自动折行、优化 `1280×720` 建筑命令卡与单选建筑名自适应字号、修复 `_intro_btn.reparent()` 丢失绑定与祝家庄补员卡首帧高度，并顺带修复非简中语种在战报悬浮条显示期间保存被 `HUD_TOAST_TEXT` 误拒的问题；7 关 × 8 语 808 屏复验 0 缺陷、第三章西语两进程真 Vulkan 存读档全绿，追加 **N7** 复验条目，同步文档并推送 `codex/sync-20260905-stable`。下一待执行条目：**N6**。
- `2026-12-09 17:15`：完成 **N6**（140 敌群交战热路径剖析与零字段／零存档变动优化）：优化 `crowd_separation.gd`、`game_map.gd`、`battle.gd`、`unit.gd` 四处核心热路径，同机 3+3 轮真 Vulkan `1280×720` 交错对照 `march_140` `-9.3%`（静载 `-17.4%`）、`clash_140` `-11.5%`（静载 `-19.5%`）；420 帧确定性 SHA-256 7/7 比特全同，`crowd_buffer_qa` 105/105、`segment_navigation_qa` 58/58、`enemy_candidates_qa` PASS、`combat_controls_regression_qa` 95/95、`rts_hud_snapshot_qa` 38/38 及 `level5` 两进程真 Vulkan 存读档全绿，同步文档并推送 `codex/sync-20260905-stable`。下一待执行条目：**N7**。
- `2026-12-10 04:01`：SKIP（独占槽位冲突）—— 检测到本机正运行水浒 **N7** 导出进程 `Godot_v4.6.3-stable_win64.exe`（PID `7228`，`--path D:\CodexTemp\lsh_win_candidate_n7\project --export-release "Windows Steam Split" D:\CodexTemp\lsh_win_candidate_n7\windows\LiangshanHeroes.exe`，由 PID `48724` `run_export_n7.py` 拉起），且工作区已有本地未推送提交 `d1b3810c` 与未跟踪收据 `qa/battle_entry_timing_20261116/windows_build_27252273_compat_d1b3810c.json`；同时宿主机还存在跨项目 Godot 进程（`盲盒` PID `49028`/`27788`、`d:\修仙分身\创建工程` PID `41100`/`12460`，空闲内存 `8.45 GB`）。按槽位保护规则未强杀进程、保持 **N7** 为 `[ ]` 并未提交推送，等待当前运行收尾。
- `2026-12-10 04:24`：**N7** 完成前置修复、旧档兼容全绿与冻结导出探针全绿，独占 600 秒长测因宿主机跨项目并发标记 `[!]`：登记 Build `27252273` 并纠偏 Build `27250046`/`27252273` 真实 `SPLIT_ID`（`d1b3810c`），完成 Build `27252273` 9 模式 27 进程闭环 **270/270 PASS**（收据 `qa/battle_entry_timing_20261116/windows_build_27252273_compat_d1b3810c.json`）+ Build `27250046` `level1` 实机抽检 PASS + `d1b3810c` 冻结 `Windows Steam Split` 导出与 `steam_package_probe.gd` **1,742/1,742 PASS** + 3 DLL `exe_smoke` + `1280×720` Vulkan 离线冒烟 PASS；2 轮独占 600 秒 Vulkan 长测分别稳定完成 7 次与 17 次切换（6 完整分钟、`P95 14.07–14.35 ms`、0 警告、100% 释放），但中途均受宿主机并行 `盲盒`/`修仙分身` Godot 测试竞争导致 6,646 文件源码哈希超 `25s` 载入超时（原始证据保留于 `D:\CodexTemp\shuihu_n7_soak_20261210` 与 `_run2`）。已同步文档并推送 `codex/sync-20260905-stable`，待他项目静默 10 分钟窗口补跑独占 600 秒长测闭环。
