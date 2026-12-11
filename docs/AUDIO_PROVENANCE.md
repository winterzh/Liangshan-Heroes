# 音频素材来源与授权台账（AUDIO PROVENANCE LEDGER）

> 适用仓库：《水浒英雄传：八幕战役》（`assets/audio/`）
> 机器可读清单：[assets/audio/manifest.json](../assets/audio/manifest.json)
> 自动核验脚本：`py -3 -X utf8 -B tools/verify_audio_provenance.py`

## 1. 双状态交付纪律（严禁混淆）

本仓库严格区分两类里程碑状态，任何文档与 Steam 补丁说明均不得提前宣称未交付项：

| 状态项 | 当前状态 | 判定标准 |
| --- | --- | --- |
| **音频工程能力** | **已通过（D2-A / D2-B / D2-C 全部工程闭环）** | 已通过自制合法最小 WAV/OGG 测试样本在隔离环境完成 Godot 导入、8+2 优先级声道、四组全战斗 `GameplayRNG` 零污染、双/单/空情绪池防合成串播、淡出暂停解码、云设置零回归与打包缺失拦截验证 |
| **正式商业音频素材交付** | **待外部合法素材供应（`pending_external_supply`）** | 仅当真实商用/自制成品音轨逐条登记本台账及 `assets/audio/manifest.json` 并通过 `verify_audio_provenance.py` 后，方可切换为 `approved_for_release` |

在正式商业音频素材尚未入库前，运行时继续安全回退既有程序化音频合成（`scripts/sfx.gd`、`scripts/music.gd`），不报错、不静音断档。

## 2. 准入红线与仓库交接规则

1. **禁止未审入库**：严禁把来源不明、仅限个人学习、抓取自视频站、或授权条款不明的音频放进 `assets/audio/` 或提交到 Git。
2. **禁止受限原始文件混入公开仓库**：若某商用音效库允许随编译后游戏包分发、但禁止将原始 `.wav`/`.ogg` 公开托管于 Git 仓库，则 `repo_redistribution_ok` 必须记为 `false` 且不得提交进公开分支（需走本地受控供给目录或私有仓方案，并先经专项审批）。
3. **非生成式核验**：每条登记音频必须明确完成非争议性来源与非侵权核验（`non_generative_verified: true`）。
4. **体积预算硬上限**：`assets/audio/` 纳入发版的 `.ogg`/`.wav` 总字节数严格 **≤ 45 MiB（`47,185,920` 字节）**；打包脚本 `tools/build_steam_candidate.py` 与 `tools/verify_audio_provenance.py` 超额即直接拦截失败。
5. **格式与事件槽位规范**：
   - 音效（`kind: "sfx"`）：`.wav` 或 `.ogg`，允许槽位为 `select`、`order`、`cant`、`alert`、`hit`、`complete`（`build_done` 自动复用 `complete`）。
   - 背景音乐（`kind: "bgm"`）：`.ogg`（Vorbis），允许情绪池为 `calm`、`battle`。
   - 所有纳入发版的音频文件必须同时具备 Godot 生成的同名 `.import` 侧车文件，且在 `assets/audio/manifest.json` 登记精确 `bytes` 与小写 64 位 `sha256`。

## 3. 机器可读字段清单（`assets/audio/manifest.json`）

每条 `assets[]` 登记项必须包含以下全部字段，缺一不可：

- `id`：全库唯一英文标识（如 `sfx_select_01`、`bgm_calm_01`）
- `kind`：`"sfx"` 或 `"bgm"`
- `slot`：合法音效槽位或 BGM 情绪名
- `path`：`assets/audio/...` 相对 POSIX 路径（禁止 `..` / 绝对路径 / `_raw`）
- `import_path`：必须严格等于 `path + ".import"`
- `bytes`：文件精确字节数
- `sha256`：文件精确小写 64 位 SHA-256
- `provenance`：
  - `origin`：来源类别（如 `self_authored`、`licensed_commercial`、`cc0_verified`）
  - `license`：具体授权协议或订单/许可凭证编号
  - `commercial_game_ok`：`true`（允许商业游戏内随包分发）
  - `promo_trailer_ok`：`true`（允许商店宣传片与实机录像使用）
  - `repo_redistribution_ok`：`true`（允许随当前源码仓库分发）
  - `non_generative_verified`：`true`（已完成非生成式/无版权争议核验）
  - `approval_status`：必须为 `"approved"`
  - `reviewed_by`：复核人
  - `reviewed_date`：复核日期（`YYYY-MM-DD`）

## 4. 已批准正式音频台账

| ID | 类别 | 槽位 | 路径 | 体积 | 来源与授权 | 商用/宣传/入库 | 复核人/日期 | SHA-256 (前12位) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| *(当前无已入库正式商业音频)* | — | — | — | `0 B` | 待合法素材供应（运行时安全回退既有合成） | — | — | — |
