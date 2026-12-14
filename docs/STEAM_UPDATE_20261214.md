# Steam Windows 正式更新 · 2026-12-14

**Build 27375730 已在 default 上线。** App 5088120，Windows Depot 5088121，Manifest `1851334167089631455`。Steamworks 预估更新下载量 31.0 MB。回滚版本为 27310426，原清单 `2202650356560569256`。

[简体中文](https://store.steampowered.com/news/app/5088120/view/737064457493022334?l=schinese) · [繁體中文](https://store.steampowered.com/news/app/5088120/view/737064457493022334?l=tchinese) · [English](https://store.steampowered.com/news/app/5088120/view/737064457493022334?l=english) · [日本語](https://store.steampowered.com/news/app/5088120/view/737064457493022334?l=japanese) · [机器收据](../qa/steam_release_20261214/release_27375730.json)

## 玩家可见的变化

- 前三幕的战果可用于后续战斗。江州撤离路线影响祝家庄部署，每场可直接采用推荐的一项支援。
- 终幕可在打停座船后收兵，也可继续亲押高俅。结算可重看尾声，聚义录可查看各幕记录。
- 据守增加八波《双滩告急》，点击侦报地名移镜时保留部队选择。
- 减少首次移动和大名府交手时的资源加载停顿。结算校验期间继续刷新画面，仍可能有数秒等待。

## 同一成品的核验链

1. 用户确认上传、更新正式版并发布四语说明。[开发提交](https://github.com/winterzh/Liangshan-Heroes/commit/bcfb0513ac911aaf3cd402fe316a345b8dab1e77) 的七项运行时代码改动在构建时已经写入，原生与候选收据记载的当时 HEAD 为父提交 `c46ef28b`。上传前重算候选 6,167 项及原生检查 7,186 项来源哈希，均与已提交工作区相符。私有导入工程 6,214 项运行文件与身份清单逐项相符。
2. 原生检查 225 项、成品检查 1,764 项、旧档另存及重启 168 项通过。上传使用与[实战检查](WINDOWS_PLAY_60_20261214.md)相同的冻结包 `20261214_155343_28bc7363`。SteamPipe 预览及上传均退出 0。七个根文件的名称、字节和 SHA-1 与 Steamworks 清单相符。相对上一版仅 PCK 变化。
3. 发布预览只变更 Windows 仓库。手机确认后，Steamworks 的 `default` 标签和 SteamCMD 的 `public` 均指向 27375730。未操作其他分支或平台，未合并 GitHub main。
4. 四语共用游戏现有宣传图。活动 `737064457493022334` 已关联 27375730，公开新闻列表可见。四种语言各自的标题、副标题和四段正文均与草稿一致。
5. SteamCMD 在独立空目录重新下载，核对七个文件 SHA-256。首个检查预期独立下载的 TargetBuildID 与 BuildID 相同，实测 TargetBuildID 为 0。核实已安装的 BuildID、清单、StateFlags 为 4、UpdateResult 为 0 及七个哈希后确认安装完成。原版 EXE 隔离无头运行 900 帧，退出 0，日志无错误、警告，玩家目录摘要不变。
6. 本机 Steam 库已由 27310426 更新，本地 BuildID 和 TargetBuildID 均为 27375730。七个文件一致，两次通过客户端启动并从 Steam 进程日志确认退出码 0。首次观察时浏览器遮挡部分窗口，首次进程计时无效。复测看见中文主菜单和 Steam 覆盖提示，没有载入玩家战斗。

## 后续版本所需的存档标识

- 内容版本 `source-v1:1bf2d9043d21563d77bc4e8ff32cb9d69ca208f02d773a180cc84e0ed00e043f`
- Windows 拆包身份 `f9883eaa912ce31fcadc855011c1f22593c6c14446c5dae232d7b920499edbcf`

本次没有改变已测的运行代码。下一版变更前，在战役和经典驻守来源表登记这对标识并复测跨版本续玩。本次没有开展真人完整通关或重新完成严格独占长测。
