# RDP Keys

RDP Keys 是一个 macOS 菜单栏应用，在微软 Windows App 位于前台时交换 Command 与 Option。通过已有的 Windows 远程桌面服务连接即可，所有配置都在 Mac 上完成。

| Mac 物理按键 | 投递给 Windows App | 左侧按键的预期远端行为 |
| --- | --- | --- |
| Command | Option | Alt，按住 Command 连按 Tab 可切换远端窗口 |
| Option | Command | Win，例如 Option+E 打开文件资源管理器 |
| Control | Control | Ctrl，例如 Control+C/V 复制和粘贴 |

应用同时处理左右键码和修饰键标志。实际收到的快捷键取决于 Windows App、macOS 和远端应用。

## 安装与使用

1. 从 [GitHub Releases](https://github.com/lgmuyu/RDP-Keys/releases) 下载 `RDP-Keys-macOS-arm64.zip`。需要 Apple 芯片 Mac 和 macOS 15 或更高版本。
2. 解压，将 `RDP Keys.app` 移入「应用程序」并打开。若之前在终端运行过 `rdp_grab`，先在该终端按 Control+C 停止旧进程。
3. 点击或右键点击菜单栏图标，选择「授权辅助功能…」，在系统设置里允许 RDP Keys。
4. 在菜单中切换「启用键盘映射」，或选择「退出 RDP Keys」。应用会记住上次的开关状态。

物理快捷键 Control+Option+W 可切回 Finder。暂停、退出或 Windows App 失去前台焦点时，应用会向原进程投递已按下的修饰键释放事件。捕获按前台应用判断，因此 Windows App 的连接中心也在作用范围内。

## 从源码构建

在安装了 Xcode Command Line Tools 的 Mac 上运行：

```sh
./build.sh
```

应用和 ZIP 将生成在 `build/`。脚本使用本机临时签名（ad hoc）。发布包未经 Apple 公证。
