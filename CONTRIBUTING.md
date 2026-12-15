# 参与《水浒英雄传》开发

[查找任务](https://github.com/winterzh/Liangshan-Heroes/issues?q=is%3Aissue%20is%3Aopen) · [新建任务](https://github.com/winterzh/Liangshan-Heroes/issues/new?template=task.yml) · [反馈问题或建议](https://github.com/winterzh/Liangshan-Heroes/issues/new/choose) · [待审 PR](https://github.com/winterzh/Liangshan-Heroes/pulls) · [项目进度](docs/PROJECT_STATUS.md)

日常 PR 的目标分支是 **`codex/sync-20260905-stable`**。GitHub 默认显示 `main`，开 PR 时请检查 **base**。维护者的日常同步和换机流程见[仓库约定](docs/GITHUB_REPOSITORY.md)与 [AGENTS.md](AGENTS.md)。

## 1. 认领一件事

先搜任务和 PR。已有任务就在原帖写清「我负责的部分、会改的文件、如何验证」。有权限时设置 Assignee，暂时没有权限可留言请维护者分配。跨模块任务先约定谁合入共享文件。

例如补齐乐和动作，可由一人处理 `assets/anim/yue_he_*` 和相应的 `.import`，另一人核对图鉴与战场表现。先向原稿持有人确认待机图的交接，再补走动、攻击、受伤和死亡。多个角色并行时，提前协调 [art_db.gd](scripts/art_db.gd) 和美术台账的改动。最新缺口见[美术台账](docs/ART_COMPLETION_20260926.md)。

## 2. 在 Windows 获取源码

使用近期 Git、Godot **4.6.3** 和 Python 3（以下检查可用 3.11+）。在新目录的上一级打开 PowerShell。已有工作区直接跳到下一节。

```powershell
git clone --filter=blob:none --sparse --branch codex/sync-20260905-stable https://github.com/winterzh/Liangshan-Heroes.git
Set-Location Liangshan-Heroes
git sparse-checkout set --no-cone '/*' '!/qa/*' '/qa/.gdignore' '/qa/README.md' '!/marketing/' '!/tools/contracts/'
git status --short --branch
```

这会保留运行资源、脚本、开发文档和 QA 索引，跳过大部分历史证据、营销资料与工具合同。按需取回单个目录，例如 `git sparse-checkout add '/qa/steam_release_20261214/'`。完整检出可在干净工作区运行 `git sparse-checkout disable`，会下载大量文件。只阅读历史记录也可在 GitHub 打开 [QA 导航](qa/README.md)。

把 Godot 可执行文件的完整路径写入根目录 `godot.local.txt`，用 UTF-8 保存为不带引号的一行。已设置 `GODOT_PATH` 或 PATH 时可省略。运行 `.\Play.cmd -Mode import` 首次导入，`.\Play.cmd -Mode editor` 打开编辑器，`.\Play.cmd` 直接启动。也可以在 Godot 打开 [project.godot](project.godot)。[启动器与换机细节](docs/SOURCE_SETUP.md#启动与导入)

## 3. 从最新开发分支开工

在已有的工作区，先运行 `git status --short --branch` 和 `git remote -v`。确认没有未完成的改动，且 origin 指向本仓库。以下用图鉴检索修复举例，换成你的任务名。

```powershell
git fetch origin
git switch --no-track -c fix/codex-search origin/codex/sync-20260905-stable
```

没有本仓库写权限时，先 Fork。若按上面命令克隆了原仓库，可用 `git remote add fork https://github.com/YOUR-NAME/Liangshan-Heroes.git` 添加自己的 Fork，推送时把 origin 换成 fork，回读远端 SHA 时也使用 fork。不要把带令牌的 URL 写进脚本或日志。

## 4. 找到代码和验证入口

| 涉及范围 | 常用入口 | 验证重点 |
| --- | --- | --- |
| 战役与部署 | [战役](scripts/campaign.gd) · [战前简报](scripts/campaign_briefing.gd) · [路线](docs/CAMPAIGN_ROUTES_20261213.md) | [战役操作回归](tools/campaign_controls_regression_qa.gd)，复查相邻关卡和续玩 |
| 战斗与驻守 | [战斗](scripts/battle.gd) · [单位](scripts/unit.gd) · [定义](scripts/defs.gd) | [战斗操作回归](tools/combat_controls_regression_qa.gd)，记录难度、速度与操作 |
| 界面与图鉴 | [HUD](scripts/hud.gd) · [图鉴](scripts/codex.gd) | 记录语言、窗口尺寸、输入方式，附同场景前后对照 |
| 美术与动画 | [资源映射](scripts/art_db.gd) · [动画](assets/anim/) | 重新导入，核对朝向、状态切换、缩放与来源 |
| 本地化 | [语言包](assets/localization/) · [加载](scripts/localization.gd) | 查缺词和占位符，再在目标语言下检查截断 |
| 存档与平台 | [存档来源](scripts/run_campaign_save_version.gd) · [Steam 云](scripts/steam_cloud.gd) | 核对来源登记后，用隔离测试档验证跨版本读取、另存和重启 |
| 文档和工具 | [文档](docs/README.md) · [工具](tools/) · [QA](qa/README.md) | 检查链接、命令与实际输出，说明跳过项 |

[协作检查](.github/workflows/collaboration.yml)会在两个长期分支的推送及目标为这两个分支的 PR 上运行。根目录可逐项复现，无需启动 Godot。

```powershell
python -X utf8 .github/scripts/check_links.py
python -X utf8 tools/manage_locales.py status
python -X utf8 tools/verify_save_origin_registry.py
python -X utf8 tools/verify_audio_provenance.py
```

这些检查只覆盖入口页相对链接、语言包、存档来源和音频清单。按改动另做实机或专题验证。共享引擎串行使用，每套回归使用全新的私有 `APPDATA` 和 `LSH_CONTINUE_FLOW_PROFILE`，避免读到玩家档或上一轮残留。见[隔离回归说明](docs/SOURCE_SETUP.md)和[试玩清单](docs/PLAYTEST_CHECKLIST_20260906.md)。

## 5. 提交与审查

- 角色、服饰、兵器和剧情注明《水浒传》百二十回本章回，区分原著与游戏表现。保留素材来源、父图、授权和 QA 证据。标清试作、采用或验证失败。
- 代码或素材变化同步更新 [WORKLOG](docs/WORKLOG.md)、[SOURCE_SETUP](docs/SOURCE_SETUP.md) 和相关实现、QA 记录。目录变化更新[目录索引](docs/DIRECTORY_INDEX.md)，用法变化更新[首页](README.md)。
- 只暂存本次文件。保留对应资源的 `.import`。排除 `.godot/`、本机配置、凭据、签名文件、Steam 缓存、玩家存档、安装包及无关备份。公开截图与日志先脱敏。

```powershell
git status --short
git add -- scripts/codex.gd
git diff --cached --check
git diff --cached --stat
git diff --cached
```

上面仅演示单个文件。把本次文档和验证记录按实际路径单独加入，核对暂存差异和文件大小后再提交。

```powershell
git commit -m "fix(codex): 修正图鉴检索后的选中状态"
git push -u origin HEAD
git rev-parse HEAD
git ls-remote origin refs/heads/fix/codex-search
```

核对两条命令的 SHA。打开 [Pull requests](https://github.com/winterzh/Liangshan-Heroes/pulls)，选择自己的分支作为 compare，按 [PR 模板](.github/PULL_REQUEST_TEMPLATE.md)填复现步骤、结果和未测项。用 `Refs #编号` 关联任务。合入开发分支后在原任务回填验证结果，验收后手动关闭。GitHub 的自动关闭关键词通常要等改动进入默认分支才生效。
