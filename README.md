# Dragon Codex Boot 冷启动补丁

适用于 **Dragon Codex Boot 0.2.0 Windows x64 版**与 **Microsoft Store 版 Codex**。冷启动时播放动画，后台进程仍在时重新开窗直接进入 Codex。慢启动时会等主界面就绪，再交接到真正最大化的 Codex 窗口。

## 两种安装方式

**使用 ZIP**。从本仓库 [Releases](https://github.com/qichiyo/dragon-codex-boot-cold-start-patch/releases) 下载 Windows x64 补丁 ZIP，完整解压后运行 `Install.cmd`，选择原有 Dragon Codex Boot 文件夹。回退使用 `Restore.cmd`。

**使用 Codex Skill**。在 Codex 中发「用 `$skill-installer` 安装 [dragon-codex-boot](https://github.com/qichiyo/dragon-codex-boot-cold-start-patch/tree/main/.agents/skills/dragon-codex-boot)」。随后调用 `$dragon-codex-boot`，例如「帮我安装 Dragon Codex Boot 冷启动补丁」或「检查动画为什么没触发」。Skill 会使用同一套安装和回退脚本。

两种方式均需要先安装 [上游 Dragon Codex Boot 0.2.0](https://github.com/yushua0808-cpu/dragon-codex-boot/releases/tag/v0.2.0)。补丁沿用原有启动视频，添加当前用户的 Windows 登录启动项。默认最多等 60 秒，可以按 Esc 跳过。如果将来 Codex 改变就绪日志格式，可能会等到超时后交接。

[完整使用说明](使用说明.md) · [C# 源码](source/DragonCodexBoot.cs) · [MIT 许可证](LICENSE)

这是独立维护的非官方补丁，基于 [Dragon Codex Boot](https://github.com/yushua0808-cpu/dragon-codex-boot) 的 MIT 代码。感谢上游作者和贡献者。
