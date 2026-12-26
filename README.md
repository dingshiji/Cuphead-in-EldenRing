# CupheadER v1.0.0 · 源码快照 / Source snapshot

《艾尔登法环》非官方单机玩法 Mod。六把指枪、卡牌与 EX、三种地面大招、飞机、骑射和独立成长系统。仅适用于离线游玩。

**玩家** 请到 [Releases](../../releases) 找作者附加的 `CupheadER-1.0.0.zip`（如已发布）。GitHub 自动生成的 Source code 不含完整游戏资源，无法直接游玩。请勿将源码目录复制到 Game。

**Players** — Look for the attached player ZIP in Releases, if available. The automatic source archives are not playable. Offline only. See [setup instructions](launcher/README.txt). This experimental build requires Windows x64, Steam, PowerShell 7.4+ and the matching Elden Ring executable (file version 2.7.2.0) and regulation data. Startup crashes have been reported. Other accounts are unverified.

## 维护声明 / Maintenance notice

> This project is provided as-is. I do not plan to maintain compatibility with future Elden Ring updates. Community contributions and compatibility fixes are welcome. Please refer to AGENTS.md for technical documentation and development history.

> 本项目按现状提供，作者没有持续适配未来艾尔登法环更新的计划。欢迎社区参与维护及兼容性修复。技术文档与开发历史请参考 AGENTS.md。

## 接手开发

先读 [AGENTS.md](AGENTS.md) 了解开发历史、存档隔离、已知问题、兼容检查和回归用例。文中没有标注的 Mod 路径相对于玩家 ZIP。旧开发工作区中的同名脚本可能依赖未公开的阶段输入。

| 路径 | 内容 |
|---|---|
| src/runtime77.lua | 从 1.0.0 模板提取的 Mod 控制器段，保留 @ROOT@ 占位符。单独文件不具备原版游戏脚本环境。 |
| src 其他 Lua | 历史模块和演进记录，以 runtime77.lua 为准。 |
| native | 73 版原生组件的 C++ 源文件、包含文件及生成头。入口为 cuphead_runtime73.cpp，内部包含 32 和 31，不要把三个文件当成独立编译单元。目标为 Windows x64，历史工具链 MSVC、Windows SDK。仅针对已验证的游戏版本。 |
| launcher | ZIP 中的实际 CMD、PowerShell、配置模板及玩家说明。启动时还需要完整的玩家包。 |
| scripts | 精选的历版构建与验证脚本、伤害倍率、事件、文本、模型和战斗统计逻辑。路径已脱敏。 |
| tests、assets/ammo.json | 测试代码与弹药参数。Lua 用例需对应版本夹具。 |

这是维护用源码快照。仓库不包含完整开发环境、历史阶段包、原版 HKS、游戏资源、账户信息、存档、日志、第三方工具二进制或私有参数读写依赖。不能仅凭本仓库从零生成完整玩家版。不要对现有安装批量执行历史脚本，部分脚本有写入行为或会重复缩放。@TOOLS@、@ROOT@ 等路径应在隔离工作区中配置。

## 可独立执行的检查

在仓库根目录使用 Python 3.11+。第一条只需要标准库，第二条需另外准备对应的玩家 ZIP。

~~~text
python tests/test_combat_report65.py
python verify_release.py ../CupheadER-1.0.0.zip
~~~

验证脚本只读检查 SHA256SUMS、归档清单、启动文件、控制器段与维护说明，不验证 DLL 编译可重现性或游戏内效果。请以实际测试结果判断兼容性。反馈问题时附版本、复现步骤和脱敏错误，勿附完整存档。

## 权利与贡献

本项目与相关游戏权利人无隶属或背书关系。开发使用了生成式 AI 协助编程、调试和文档编写。第三方名称与素材归各自权利人所有。仓库未指定开源许可证。公开可读不代表授权再分发。发布二进制和媒体素材前请分别核实许可。
