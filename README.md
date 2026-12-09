# RDP-Keys-for-Mac

> **Remote Windows Key Control for Mac**  
> 一款专为 macOS **Windows App** 打造的轻量级键盘独占与键位适配工具。

在 macOS 上使用微软官方 **Windows App**（原 Microsoft Remote Desktop）全屏远程控制 Windows 时，常遇到两个核心痛点：

1. **Mac 本地热键抢占**：按下 `Command + Tab`、`Command + Space` 或 `Control + 方向键` 时，会直接唤起 macOS 本机的应用切换器、Spotlight 聚焦搜索或切换桌面空间，无法送达远端 Windows。
2. **修饰键习惯错位**：Windows App 默认将 `Command` 映射为 `Win` 键、`Option` 映射为 `Alt` 键，导致日常习惯用大拇指按 `Command + Tab` 切窗口或 `Command + Space` 呼出命令面板时十分别扭。

本工具基于 macOS 原生 `CGEventTap` 与进程定向投递（`postToPid`）机制构建，无需安装庞大的第三方改键驱动，**仅在 Windows App 处于前台激活状态时接管键盘事件**，切回 Mac 其他应用后自动静默放行。

---

## 核心特性

* **全局热键拦截，不唤起 Mac 本地功能**：在键盘事件进入 macOS 窗口服务器系统热键分发器前直接截获，并点对点投递给 `Windows App` 进程，有效避免全屏远控时误触本机 Spotlight、调度中心或切换桌面。
* **符合直觉的修饰键交换**：同步重写设备无关修饰位与左右键底层标志位，支持按住 `Command` 连按 `Tab` 进行 Windows 多窗口连续切换，减少复合映射导致的丢键问题。
* **安全逃逸与防卡键保护**：内置逃逸热键，切回 Mac 时自动向远端发送修饰键抬起信号，避免 `Ctrl` 或 `Alt` 在 Windows 端卡死。
* **原生轻量，零配置负担**：纯 Swift 编写，无外部依赖；仅针对 `com.microsoft.rdc.macos` 生效，不影响本地其他软件的正常快捷键。
---

## 键位对照表

| Mac 物理按键 | Windows 实际响应 | 典型使用场景 |
| :--- | :--- | :--- |
| `Control` | `Ctrl` | `Control + C / V` 复制粘贴、`Control + Tab` 切换应用内标签页 |
| `Option` | `Win` | `Option + E` 打开资源管理器、`Option + D` 显示桌面、`Option + L` 锁屏 |
| `Command` | `Alt` | `Command + Tab` 多窗口连续切换、`Command + Space` 唤出命令面板 |
| `Control + Option + W` | **逃逸切回 Mac** | 释放远端修饰键并立即切回 Mac Finder（防止全屏被困） |

---

## 使用指南
### 1. 设置 Windows App 键盘模式
打开 **Windows App → Settings（设置）→ General（通用）**，建议将 **Keyboard mode** 设为 **`Scancode`**，以获得最佳的底层扫描码透传体验。

### 2. 授予辅助功能权限
启动本应用后，前往 macOS **系统设置 → 隐私与安全性 → 辅助功能**，将本应用添加进列表并开启开关。

