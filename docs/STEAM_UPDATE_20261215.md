# Steam Windows 正式更新 · 2026-12-15

**Build 27404859 已在 default 上线。** App `5088120`，Windows Depot `5088121`，Manifest `7219063074003571579`。Steamworks 预估更新下载量 **141.5 MB**（增量 156 chunks，仅 `LiangshanHeroes.pck` 变化）。回滚版本为 Build `27375730`，原清单 `1851334167089631455`。

[简体中文](https://store.steampowered.com/news/app/5088120/view/737064457493022731?l=schinese) · [繁體中文](https://store.steampowered.com/news/app/5088120/view/737064457493022731?l=tchinese) · [English](https://store.steampowered.com/news/app/5088120/view/737064457493022731?l=english) · [日本語](https://store.steampowered.com/news/app/5088120/view/737064457493022731?l=japanese) · [机器收据](../qa/steam_release_20261215/release_27404859.json)

## 玩家可见的变化

- **全战斗单位头像、特效与技能徽章焕新**：补齐 11 个兵种北宋工笔半身像（全部战斗单位头像 `164/164` 实装），重绘 32 格宋代水墨弹道与命中特效，补齐 156 项古铜云纹圆徽技能图标，并为独立头像、技能徽章与 60 枚成就徽章启用 Mipmap 抗锯齿。
- **26 名高频单位升级真实四向五态动作（`34 → 60/68`）**：涵盖鲁智深、李逵、白胜、戴宗、张顺、张横、燕顺、石秀、汤隆、柴进、蒋门神、栾廷玉，以及梁山五核心兵种、官军火铳兵/牢子、野猪林解差与攻城冲车等（余 8 单位待后续补齐）。
- **界面可读性与图鉴体验升级**：修复 46 项英雄技能说明数值显示错漏；八幕战前简报与战中悬浮提示全面接入古铜技能徽章与头像；英雄图鉴新增关键词检索、当前项高亮、古铜技能卡与四向转台预览；小地图新增敌我英雄菱形高亮并优化 HUD 被动栏与热键排布。
- **加载与流畅度优化**：扩展全八幕与经典驻守四向动作后台预载、减少战中 HUD 静态重绘；全面兼容 Build `27375730` 战役与经典 30 波存档。

## 同一成品的核验链

1. 用户明确指示“推送到steam”，由已快进同步至 `main` 的干净提交 [51cf0db8](https://github.com/winterzh/Liangshan-Heroes/commit/51cf0db847e02c87f02296e7769fdf1e2e3c205a) 执行原生 Steam 整合 QA（`20261215_152925_ff40d104`，`225/225` 通过）并导出冻结 Windows 拆包候选（`20261215_153346_eda59407`，`1,764/1,764` 通过，含 3 DLL `exe_smoke`、来源/内容身份探针与音频/清单门禁 0 泄露；导出期间另落盘纯文档提交 `ef9c4bf5`，经核验对全部生产文件 0 改动）。
2. 冻结候选 EXE 在隔离目录通过 900 帧无头冒烟（`exit=0`，`19.14s`，0 告警，玩家目录与候选哈希不变）；纯 ASCII 路径提取 7 文件白名单后，SteamPipe Preview（退出 0，7/7 文件大小与 SHA-1 匹配）与正式上传（退出 0，生成 Build `27404859` / Manifest `7219063074003571579`）均通过。
3. Steamworks 服务端清单 `depotmanifest/5088120/5088121/7219063074003571579` 7/7 文件名、字节数与 SHA-1 逐项核对一致；发布预览仅变更 `default` 分支与 Windows Depot `5088121`，经手机验证器批准后，Builds 页回读确认 `default` 标签且 SteamCMD `app_info_print` 回读 `branches.public.buildid = 27404859`、`5088121.public = 7219063074003571579`。
4. 四语补丁说明（Event GID `737064457493022731`，关联 Build `27404859`，共用宣传图 `announcement_800x450.png`）已公开发布，新闻列表及简中/繁中/英语/日语 4 个公开页全部逐语回读通过（标题、副标题、4 段正文与封面图加载均一致）。
5. SteamCMD 在独立空目录完成 `app_update 5088120 validate` 全新下载，核验 `buildid=27404859`、`manifest=7219063074003571579`、`StateFlags=4`、`UpdateResult=0` 及全部 7 文件 SHA-256 与冻结候选逐位一致；下载版 EXE 通过 900 帧隔离无头冒烟（`exit=0`，`19.34s`，0 告警，玩家目录零改动）。本轮未执行本机 Steam 客户端 GUI 下载启动、真人完整通关或新独占 600 秒长测。

## 后续版本所需的存档标识

- 内容版本 `source-v1:fef406f34930ccb942c359fbf3b594c64807f8ac75d79570af7e37e906ddc6b3`
- Windows 拆包身份 `10a42e0ae4adee688604d2d9a36cf3cbb94f9088fe4e0066b9c3c6c7ca3918f5`

上述标识已同步登记至 `scripts/run_campaign_save_version.gd`（`APPROVED_WINDOWS_ORIGINS` 与 `classic_from_release`），并通过 `tools/verify_save_origin_registry.py` 校验。
