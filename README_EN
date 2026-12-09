# RDP-Keys-for-Mac

> **Remote Windows Key Control for Mac**  
> A lightweight keyboard capture and key-remapping utility built specifically for **Windows App** on macOS.

When using Microsoft's official **Windows App** (formerly Microsoft Remote Desktop) in full-screen mode on macOS to control a Windows PC, two common issues get in the way:

1. **macOS Local Shortcut Hijacking**: Pressing `Command + Tab`, `Command + Space`, or `Control + Arrow keys` triggers macOS's native App Switcher, Spotlight Search, or Desktop Space switching instead of reaching the remote Windows session.
2. **Modifier Key Mismatch**: By default, Windows App maps `Command` to the `Win` key and `Option` to `Alt`, which feels unnatural when using your thumb for `Command + Tab` window switching or `Command + Space` command palettes.

Built on macOS's native `CGEventTap` and process-targeted event posting (`postToPid`), this utility requires no bulky third-party remapping drivers. **It captures keyboard events only while Windows App is the active frontmost application**, silently passing everything through the moment you switch back to another macOS app.

---

## Key Features

* **Global Shortcut Capture Without Triggering macOS Hotkeys**: Intercepts keyboard events before they reach the macOS WindowServer system hotkey dispatcher and posts them directly to the `Windows App` process, preventing accidental triggers of Spotlight, Mission Control, or Space switching during full-screen sessions.
* **Intuitive Modifier Key Swap**: Rewrites both device-independent modifier flags and left/right hardware key flags in sync, supporting holding `Command` while repeatedly pressing `Tab` for continuous Windows multi-window switching without dropped modifier states.
* **Safe Escape & Anti-Stuck Key Protection**: Includes a built-in escape shortcut that automatically sends key-up events for remote modifiers when switching back to macOS, preventing `Ctrl` or `Alt` from getting stuck on the Windows side.
* **Native, Lightweight & Zero Configuration**: Written in pure Swift with zero external dependencies. Scoped strictly to `com.microsoft.rdc.macos`, leaving all shortcuts in your other macOS apps untouched.

---

## Key Mapping Reference

| macOS Physical Key | Windows Action | Common Use Cases |
| :--- | :--- | :--- |
| `Control` | `Ctrl` | `Control + C / V` to copy/paste, `Control + Tab` to switch in-app tabs |
| `Option` | `Win` | `Option + E` for File Explorer, `Option + D` to show desktop, `Option + L` to lock screen |
| `Command` | `Alt` | `Command + Tab` for multi-window switching, `Command + Space` for command palettes |
| `Control + Option + W` | **Escape to macOS** | Releases remote modifiers and immediately switches back to macOS Finder |

---

## Setup Guide

### 1. Configure Windows App Keyboard Mode
Open **Windows App → Settings → General**, and set **Keyboard mode** to **`Scancode`** for the most reliable low-level scan code pass-through.

### 2. Grant Accessibility Permissions
After launching the app, go to macOS **System Settings → Privacy & Security → Accessibility**, add this app to the list, and toggle it on.
