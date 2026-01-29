# Windows Notifier for Claude Code

一个轻量级工具，当 Claude Code 发生事件时发送 Windows 原生通知，例如任务完成或等待用户输入。

## 快速开始

1. 克隆或下载此仓库
2. 运行安装脚本：
   ```powershell
   .\scripts\install.ps1 install
   ```
3. 重启 Claude Code

就这样！现在当 Claude Code 完成任务或需要您的输入时，您将收到 Windows 通知。

## 功能特性

- 🎯 Windows 10+ 原生 Toast 通知
- 🔔 可自定义通知声音
- 🔄 旧版 Windows 自动降级为气球提示通知
- ⚡ 零外部依赖 - 纯 PowerShell 实现
- 🎨 支持多种通知事件

## 文档

详细文档请查看 [SKILL.md](SKILL.md)

## 系统要求

- 推荐 Windows 10 (1809+) 或 Windows 11
- PowerShell 5.1 或更高版本
- 已安装 Claude Code

## 使用示例

```powershell
# 使用默认设置安装
.\scripts\install.ps1 install

# 使用自定义声音安装
.\scripts\install.ps1 install -StopSound Notification.Mail

# 测试通知
.\scripts\install.ps1 test

# 检查安装状态
.\scripts\install.ps1 status

# 卸载
.\scripts\install.ps1 uninstall
```

## 手动发送通知

您也可以直接使用通知脚本：

```powershell
.\scripts\notify.ps1 -Message "来自 Claude 的问候！"
.\scripts\notify.ps1 -Title "构建" -Message "构建完成！" -Sound Notification.Mail
```

## 许可证

MIT
