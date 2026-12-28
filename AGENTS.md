# 《夜路灯笼》开发说明

For any game-development task, load the router skill first and follow the skill it points to.

开发技能位于 `.cursor/skills/`，入口是 `.cursor/skills/router/SKILL.md`。

## 项目约定

- 引擎固定为 Godot 4.8-stable 标准版，脚本使用 GDScript，渲染器为 Compatibility。
- 像素画面基准为 480×270，使用 viewport 拉伸、整数倍缩放和 Nearest 纹理过滤。
- 关卡、对话和史料写成 JSON，放在 `data/` 下。
- 界面使用 `Control` 节点，统一套用 `assets/art/ui/theme.tres`。字体为缝合像素字体，字号只用 12 或 24。
- 输入通过 Input Map 动作读取。发报动作为 `telegraph_key`（空格）。
- 存档写入 `user://save.json`，展示模式不改写存档。
- 移动文件时连同对应的 `.uid` 和 `.import` 文件一起移动。
- 核心操作的规则在 `scripts/operations/`，界面在 `scenes/operations/`。`scenes/workbench/` 按关卡 JSON 的 `steps` 依次播放对话和装入操作场景，新增关卡数据要用 `LevelData.validate()` 校验。
- 章节场景是 3D 房间加像素贴图，由 `scenes/workbench/stage_3d.gd` 按关卡 JSON 的 `stage` 生成。新增章节时添加 `data/chapters/<id>.json` 和 `data/dialogue/<id>.json`，并在 `data/chapters/index.json` 中登记 `level`。
- 场景的 `kind` 可为 `room`、`outdoor`、`tent`、`vista`。关卡的 `stages` 存放额外场景，步骤用 `stage` 切换。菜单场景放在 `data/stages.json`。
- 操作类型：`tuning`、`morse`、`cipher`、`map`、`choice`、`relay`、`power`。限制条件：调谐 `drift`，发报 `stealth` 和 `battery`。
- 译电的 `mode` 可为 `lookup`、`page`、`shift`、`reverse`、`grid`、`encode`、`keyed`，密本按 `pages` 分页。开屏内容在 `data/splash.json`。
- 除第二章外的章节 JSON 由 `tools/make_chapters.py` 生成。直接修改 JSON 后不要再运行该脚本，否则会覆盖。
- 史实只使用 `data/history/cards.json` 中的卡片。对话行用 `card` 标注依据，虚构台词只给通信员，历史人物由旁白介绍（`narrated: true`）。

## 目录

| 目录 | 内容 |
|---|---|
| `autoload/` | 全局状态和显示控制 |
| `scenes/` | 主菜单、时间线地图、工作台、史料图鉴、过场和可复用操作子场景 |
| `scripts/` | 与画面分离的玩法逻辑 |
| `data/` | 关卡、对话和史料 JSON |
| `ui/` | 共用界面控件 |
| `assets/` | 美术、音频、字体、界面主题、音频总线和混音脚本 |
| `licenses/` | 素材与字体许可，发布时随包附上 |
| `docs/` | 素材清单等项目资料，不进入导出包 |
| `tests/` | 无界面测试，不进入导出包 |
| `build/` | 导出产物 |

## 验证与导出

本机 Godot 控制台程序：`C:\Users\Hosea\AppData\Local\Programs\Godot\4.8-stable\Godot_v4.8-stable_win64_console.exe`

```powershell
$godot = "$env:LOCALAPPDATA\Programs\Godot\4.8-stable\Godot_v4.8-stable_win64_console.exe"
& $godot --headless --path . --import
& $godot --headless --path . --script "$PWD\.cursor\skills\godot-gdscript\assets\check_scripts_compile.gd"
& $godot --headless --path . --script res://tests/test_runner.gd
& $godot --headless --path . --quit-after 300
& $godot --headless --path . --export-release "Windows Desktop" build/windows/night-lantern.exe
```

在没有 `.godot/` 的全新检出上，第一次 `--import` 会报告项目主题和字体无法加载，因为 Godot 在导入素材之前就读取它们。导入完成后重新运行即可。

Godot 出现脚本错误时仍可能返回 0，因此除了退出码，还要检查日志中是否有 `SCRIPT ERROR` 或 `ERROR:`。

本机 Python 为 3.8。`check_godot_project.py` 和 `game-loop` 的记录脚本需要 Python 3.10 及以上；在本机改用上面的 Godot 无界面导入和试运行检查场景，打磨记录用普通笔记保存。
