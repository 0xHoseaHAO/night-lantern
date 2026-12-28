# 《夜路灯笼》

一部可以亲手操作的红色通信史。《新民主主义革命通信史》课程作业，使用 Godot 4.8 和 GDScript 制作。

玩家扮演一名虚构的通信员，从建党初期的秘密交通，经过地下电台、红军无线电队、长征、军委二局、延安通信和西柏坡电报指挥，一直到 1949 年。序章、第一至第七章和尾声都可以游玩。

## 下载运行

在 [Releases](../../releases) 下载 `night-lantern-<版本>-windows.zip`，解压后双击 `night-lantern.exe`。无需联网，也不用安装 Godot。未签名的程序可能触发 Windows SmartScreen 提示，选择“更多信息”后点“仍要运行”。

## 从源码运行

1. 安装 Godot 4.8-stable 标准版。
2. 用 Godot 打开本目录下的 `project.godot`，或在命令行运行 `godot --path .`。
3. 导出 Windows 程序：`godot --headless --path . --export-release "Windows Desktop" build/windows/night-lantern.exe`。

运行测试：`godot --headless --path . --script res://tests/test_runner.gd`。

## 目录

- `data/`：关卡、对话、史料和开屏内容。
- `scenes/`、`scripts/`、`ui/`：界面、玩法逻辑和共用控件。
- `assets/`：美术、音频、字体和界面主题。
- `licenses/`：素材与字体许可。

史实只使用 `data/history/cards.json` 中有来源的卡片。游戏中的电码、呼号、密码规则和地图均为游戏化演绎。
