# 外部多语言词典（`assets/localization/`）

本目录采用「`manifest.json` 清单 + 单语扁平 JSON 词典」模式管理简体中文（`zh_CN`）之外的所有语言（当前内置启用 `zh_TW`、`en`、`ja`），业务代码统一调用 `Localize.text(...)` / `Localize.format_text(...)` / `Localize.bind_text(...)`，新增语言无需修改游戏逻辑或 UI 脚本。

## 文件约定

- `manifest.json`：声明所有语言包的 `id`、`label`、`file`、`fallback`（未翻译条目回退语言）、`os_locales`（系统语言前缀自动匹配表）与 `enabled` 开关。
- `<lang>.json`：单语扁平字典，结构为 `{"简体中文原文": "目标语言译文"}`；可选 `_char_map` 用于逐字兜底转换（如繁中动态文本）。

## 新增或更新一门语言的步骤

1. 导出或增量刷新翻译模板（保留已有译文，新增词条留空 `""`，并输出带英文参考的临时文件）：
   ```powershell
   python -B tools/manage_locales.py export --lang ko
   ```
2. 填写 `assets/localization/ko.json` 中的译文（保持 `%s`、`%d` 等占位符类型、顺序与数量一致）。
3. 检查覆盖率与占位符一致性：
   ```powershell
   python -B tools/manage_locales.py status
   ```
4. 在 `assets/localization/manifest.json` 中登记该语言并将 `"enabled"` 设为 `true`，游戏语言下拉框会自动出现该选项，运行时按需惰性加载。
