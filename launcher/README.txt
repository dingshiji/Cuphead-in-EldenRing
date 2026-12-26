茶杯头 × 艾尔登法环 | CupheadER 1.0.0 | 首次发布 / Initial release
Windows x64 · Steam · eldenring.exe 2.7.2.0 · PowerShell 7.4+ (x64 MSI)
https://github.com/PowerShell/PowerShell/releases
包含 me3 0.13.0，许可见 me3 文件夹 / Bundled me3 0.13.0, licenses in me3/
https://github.com/garyttierney/me3

【维护声明】
本项目按现状提供，作者没有持续适配未来艾尔登法环更新的计划。欢迎社区参与维护及兼容性修复。技术文档与开发历史请参考 AGENTS.md。

【1　首次配置与原版存档保护】
安装上方列出的 PowerShell 7.4 或更新版本，使用默认安装位置。
1. 完全解压到可写的短英文路径，如 D:\Mods\Cuphead77。请勿放进游戏文件夹。
2. 打开 GamePath.txt，写入含 eldenring.exe 的目录，单独一行。例如
E:\SteamLibrary\steamapps\common\ELDEN RING\Game
3. 登录 Steam。先用原版创建过角色并正常退出，确保有原版档及 .bak。关闭其他加载器。
4. 双击 Check-Setup.cmd 检查。看到 OK 后即可启动。检查不会写入存档。

【2　每次如何启动】
玩茶杯头：登录 Steam，双击解压目录中的 Play-Cuphead.cmd，保持离线。
首次游玩：选「新游戏」，创建角色时在「出身」列表中选择「茶杯头」（Cuphead）。
它占用原版「观星者」（Astrologer）的位置。如果列表仍显示原名，就选「观星者」。
游戏结束前保留启动窗口，不要切换账号。再次游玩选「继续游戏」。
玩原版：退出 Mod 并等待启动器完成校验，再从 Steam 游戏库启动。普通角色也请在原版创建。
启动器通过 me3 加载解压目录中的资源，不替换游戏安装文件。运行期间只读锁定原版
ER0000.sl2 和 ER0000.sl2.bak。原版角色不会显示在茶杯头的角色列表中，这是正常现象。
原版从 Steam 正常启动。切换前完全退出。不要互换存档。更新请解压到新目录。
首次从本机原版档只读取得容器，在内存副本清空角色栏和摘要，再写入独立文件。不会继承原版角色。
独立档在 %APPDATA%\EldenRing\<SteamID>\ER_Cuphead_Portable.sl2，和开发版 Balance75 分开。
备份在 %LOCALAPPDATA%\CupheadER\Backups\<SteamID>。不同内容各留一份，请留意空间。
卸载时退出后删除解压目录即可。存档和备份保留。日志在 reports。请勿发布未确认授权的素材。
实验版可能闪退，未在其他账号完成实机测试。遇到版本不匹配、存档错误请停止，不要改名覆盖原版。

==================== ENGLISH ====================
Maintenance notice
This project is provided as-is. I do not plan to maintain compatibility with future Elden Ring updates. Community contributions and compatibility fixes are welcome. Please refer to AGENTS.md for technical documentation and development history.

1. Setup and save protection
Install PowerShell 7.4+ in the default location. Extract fully outside Game to a short, writable English path such as D:\Mods\Cuphead77.
2. Put the full folder containing eldenring.exe on one line in GamePath.txt. See example above.
3. Sign in to Steam. Create a vanilla character and exit normally first. Both vanilla save and backup are required.
4. Close other loaders. Run Check-Setup.cmd and look for OK. This check does not write saves.

2. Launching the game
For Cuphead, sign in to Steam and run Play-Cuphead.cmd. Keep the console open and stay signed in.
On your first run, select New Game. In the Origin list, choose Cuphead in the Astrologer slot.
If the original class name is still displayed, choose Astrologer.
Play offline. Select Continue on later runs. For vanilla, quit fully, wait for verification and launch via Steam.
Create regular characters in vanilla. me3 loads external files without replacing the game installation.
The launcher holds read-only locks on ER0000.sl2 and ER0000.sl2.bak during play.
Use only Cuphead weapons. The first launch creates a separate container from a memory copy of your own save
with all character slots and summaries cleared. No vanilla characters are imported. Paths are shown above.
Exit fully before switching. Use Steam directly for vanilla. Never move mod saves into vanilla slots.
Extract updates to fresh folders. Delete the extracted folder to uninstall. Saves and backups remain.
Each distinct save snapshot uses additional space. Local logs are under reports. Experimental, crashes possible.
Stop on version or save errors. Other accounts are untested. Asset redistribution rights have not been cleared.
