# GitHub 协作与分支

[开始开发](../CONTRIBUTING.md) · [分支](https://github.com/winterzh/Liangshan-Heroes/branches) · [对比 main 与开发分支](https://github.com/winterzh/Liangshan-Heroes/compare/main...codex/sync-20260905-stable) · [检查结果](https://github.com/winterzh/Liangshan-Heroes/actions/workflows/collaboration.yml)

## 谁在哪个分支工作

| 场景 | 操作 |
| --- | --- |
| 多人分工 | 从最新 `origin/codex/sync-20260905-stable` 创建短期分支。可用 `fix/`、`feat/`、`art/`、`docs/` 加任务名。PR 回到开发分支。 |
| 维护者日常同步 | 继续用 `codex/sync-20260905-stable`。开工先核对远端和本机改动，仅在该分支干净且未分叉时使用 `git pull --ff-only origin codex/sync-20260905-stable`。 |
| 主线更新 | `main` 展示首页、协作模板和已同步源码。取得当次明确授权后，核对主线是待合提交的祖先，并复查差异和验证结果，再快进同步。 |
| 平台发布 | Steam Build、GitHub Release 与源码提交单独记录。按当次发布授权处理，核对[更新记录](../CHANGELOG.md)和[发布指南](STEAM_RELEASE_GUIDE.md)。 |

远端有并发修改时先取回并检查提交，协调共同维护的文件。保留未完成内容，避免强推、重置或覆盖历史。两台电脑交替时，每次交接留下分支、完整提交号、通过项和下一步。详见 [AGENTS.md](../AGENTS.md)。

## 任务与审查

[待认领](https://github.com/winterzh/Liangshan-Heroes/issues?q=is%3Aissue%20is%3Aopen%20label%3Atask%20no%3Aassignee) · [受阻](https://github.com/winterzh/Liangshan-Heroes/issues?q=is%3Aopen%20label%3A%22status%3A%20blocked%22) · [待复测](https://github.com/winterzh/Liangshan-Heroes/issues?q=is%3Aopen%20label%3A%22status%3A%20needs-test%22) · [开发分支 PR](https://github.com/winterzh/Liangshan-Heroes/pulls?q=is%3Apr%20is%3Aopen%20base%3Acodex%2Fsync-20260905-stable)

1. [新建 Issue](https://github.com/winterzh/Liangshan-Heroes/issues/new/choose) 时选问题、建议或开发任务。模板分别附加 `bug`、`enhancement`、`task`。先确认是否已有对应追踪帖。
2. 维护者按范围添加 `area: gameplay`、`area: art`、`area: ui`、`area: localization`、`area: platform`、`area: tooling` 或已有的 `documentation`。适合首次参与的任务可加 `good first issue`。
3. 用 Assignee 表示当前负责人。受阻时加 `status: blocked` 并写明依赖，解除后移除。可复测时加 `status: needs-test`，附提交号、复现路径和预期结果。验收后移除并关闭任务。
4. 审查时先看目标分支和文件范围，再按验收条件核对行为、兼容性、来源与证据。检查失败时打开 [Actions](https://github.com/winterzh/Liangshan-Heroes/actions/workflows/collaboration.yml) 对应步骤，在本地复现。功能和美术改动仍需相应实测。

## 仓库维护

[协作检查配置](../.github/workflows/collaboration.yml)只授予读取仓库内容权限，按需检出检查输入。更改检查脚本依赖时同步更新检出清单。入口检查按 Git 跟踪路径核对相对链接，外部网址和页内锚点另行确认。

仓库资料、权限与默认分支设置由管理员管理。不要在公开任务中上传账号数据、安装包、玩家档或私有素材。历史整理见 [2026 年 10 月记录](../qa/github_organization_20261020/README.md)。
