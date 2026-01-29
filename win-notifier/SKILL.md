---
name: win-notifier
description: 当 Claude Code 完成任务或等待用户输入时发送 Windows 原生通知。适用于设置桌面通知、启用任务完成提醒或配置 Claude Code 后台监控钩子。
version: 1.0.0
entry_point: scripts/notify.ps1
dependencies: []
---

# Windows Notifier for Claude Code

一个轻量级工具，当 Claude Code 发生事件时发送 Windows 原生通知，例如任务完成或等待用户输入。

## 功能特性

- Windows 10+ 原生 Toast 通知
- 旧版 Windows 自动降级为气球提示通知
- 可自定义通知声音
- 支持任务完成、权限请求和 MCP 工具输入等事件
- 零外部依赖 - 纯 PowerShell 实现

## 安装

使用安装脚本配置 Claude Code 设置中的钩子：

```powershell
# 安装钩子到 Claude Code
.\scripts\install.ps1 install

# 使用自定义声音安装
.\scripts\install.ps1 install -StopSound Notification.Mail -PermissionSound Notification.IM
```

这将自动执行以下操作：
1. 备份现有的 `%USERPROFILE%\.claude\settings.json`
2. 为任务完成和用户输入提示添加通知钩子
3. 测试通知以验证其是否正常工作

### 卸载

```powershell
.\scripts\install.ps1 uninstall
```

### 检查状态

```powershell
.\scripts\install.ps1 status
```

## 安装脚本选项

```powershell
.\scripts\install.ps1 [命令] [选项]

命令:
  install     安装钩子到 Claude Code 设置（默认）
  uninstall   从 Claude Code 设置中移除钩子
  status      显示当前钩子配置
  test        测试通知功能
  help        显示帮助信息

install 命令的选项:
  -StopSound SOUND         任务完成时的声音（默认: Notification.Default）
  -PermissionSound SOUND   权限提示时的声音（默认: Notification.IM）
  -ElicitationSound SOUND  MCP 工具输入时的声音（默认: Notification.Reminder）
```

## 手动配置

如果您更喜欢手动配置，可以在 `%USERPROFILE%\.claude\settings.json` 中添加以下内容：

```json
{
  "hooks": {
    "Stop": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "powershell.exe -ExecutionPolicy Bypass -File \"C:\\path\\to\\win-notifier\\scripts\\notify.ps1\" -Message \"任务已完成\""
          }
        ]
      }
    ],
    "PermissionRequest": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "powershell.exe -ExecutionPolicy Bypass -File \"C:\\path\\to\\win-notifier\\scripts\\notify.ps1\" -Message \"需要权限\" -Sound Notification.IM"
          }
        ]
      }
    ],
    "Notification": [
      {
        "matcher": "elicitation_dialog",
        "hooks": [
          {
            "type": "command",
            "command": "powershell.exe -ExecutionPolicy Bypass -File \"C:\\path\\to\\win-notifier\\scripts\\notify.ps1\" -Message \"MCP 工具需要输入\" -Sound Notification.Reminder"
          }
        ]
      }
    ]
  }
}
```

## 通知脚本使用方法

```powershell
# 基本通知
.\scripts\notify.ps1 -Message "你好世界"

# 使用自定义标题
.\scripts\notify.ps1 -Title "我的应用" -Message "处理完成"

# 使用副标题
.\scripts\notify.ps1 -Message "构建成功" -Subtitle "项目: my-app"

# 使用自定义声音
.\scripts\notify.ps1 -Message "需要注意" -Sound Notification.Reminder

# 静默通知（无声音）
.\scripts\notify.ps1 -Message "静默更新" -NoSound

# 显示帮助
.\scripts\notify.ps1 -Help
```

## 参数说明

| 参数 | 说明 |
|-----------|-------------|
| `-Title, -t` | 通知标题（默认: `Claude Code`） |
| `-Message, -m` | 通知消息 |
| `-Sound, -s` | 声音名称（默认: `Notification.Default`） |
| `-Subtitle` | 通知副标题 |
| `-NoSound` | 禁用通知声音 |
| `-Help, -h` | 显示帮助信息 |

## 可用声音

Windows 提供以下内置通知声音：

| 声音 | 说明 |
|-------|-------------|
| `Notification.Default` | 默认通知声音 |
| `Notification.IM` | 即时消息通知 |
| `Notification.Mail` | 邮件通知 |
| `Notification.Reminder` | 提醒通知 |
| `Notification.SMS` | 短信通知 |
| `Notification.Looping.Alarm` | 闹钟声音（循环） |
| `Notification.Looping.Call` | 来电声音（循环） |
| `ms-winsoundevent:Notification.Default` | 系统默认声音 |

## 钩子事件

Claude Code 支持多种可触发通知的钩子事件：

| 事件 | 说明 |
|-------|-------------|
| `Stop` | Claude 完成响应（立即通知） |
| `PermissionRequest` | 权限对话框出现时（立即通知） |
| `Notification` with `elicitation_dialog` | Claude Code 需要 MCP 工具输入时 |
| `SubagentStop` | 子代理任务完成 |
| `PostToolUse` | 工具执行成功后 |

> **注意**: 此技能使用 `Stop`、`PermissionRequest` 和 `Notification` (elicitation_dialog) 钩子，它们在需要人工干预时立即触发。

## 工作原理

安装脚本会修改您的 `%USERPROFILE%\.claude\settings.json` 来注册钩子：

1. **Stop Hook**: 当 Claude 完成响应您的请求时立即触发
2. **PermissionRequest Hook**: 当 Claude 需要权限执行命令时立即触发
3. **Notification Hook (elicitation_dialog)**: 当 Claude 需要 MCP 工具输入时触发

## 故障排除

### 通知未显示

1. 检查 Windows 设置 → 系统 → 通知和操作 → 确保已启用通知
2. 确保 PowerShell 执行策略允许运行脚本: `Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser`
3. 尝试运行测试命令: `.\scripts\install.ps1 test`
4. 对于 Windows 10/11: 验证专注助手未阻止通知

### 没有声音播放

1. 检查系统音量未静音
2. 验证 Windows 通知声音已在设置中启用
3. 从可用声音列表中尝试不同的声音名称

### 安装问题

1. 确保已安装 PowerShell 5.1+（使用 `$PSVersionTable` 检查）
2. 检查 `%USERPROFILE%\.claude\settings.json` 是否为有效 JSON
3. 运行 `.\scripts\install.ps1 status` 查看当前配置
4. 如果脚本无法运行，使用: `powershell.exe -ExecutionPolicy Bypass -File .\scripts\install.ps1`

### Toast 通知无法工作

如果 Windows 10/11 上的 Toast 通知无法工作，脚本会自动降级为气球通知。为获得最佳效果：
1. 确保您运行的是 Windows 10 版本 1809 或更高版本
2. 检查 Windows 通知平台是否正在运行: `Get-Service -Name "WpnService"`

## 系统要求

- 推荐 Windows 10（版本 1809 或更高）或 Windows 11 以使用 Toast 通知
- PowerShell 5.1 或更高版本
- Windows 7/8/8.1 支持气球通知降级方案

## 许可证

MIT
