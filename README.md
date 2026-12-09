# Antigravity Seasons Overlay (AGY 四季特效浮层)

一个零侵入、纯鼠标穿透、原生硬件加速的 **Windows & macOS 双平台透明四季粒子浮层**，专为 **Google Antigravity (AGY)** 会话界面打造。

不修改 Antigravity 客户端文件、不注入插件或 Hooks，AGY 自动更新也不会失效。

> **系统要求**：
> - **Windows 10 / Windows 11 (64 位)**：无需安装 .NET SDK、Node.js 或 Python，调用系统自带 `.NET Framework 4.x` 1 秒本地编译运行。
> - **macOS 12+ (Apple Silicon & Intel)**：原生 Swift + AppKit + CoreGraphics，无需录屏/辅助功能权限，带 Xcode Command Line Tools (`swiftc`) 即可 1 秒本地编译运行。

---

## 四季效果预览

| ❄️ 冬日飘雪 (4 层晶枝雪花) | 🌸 春日落樱 (双瓣花瓣 + 光尘) |
| :---: | :---: |
| ![Winter](assets/preview/winter.png) | ![Spring](assets/preview/spring.png) |

| ✨ 夏夜萤火 (呼吸光晕 + 拖尾) | 🍁 秋日落叶 (红枫 + 银杏叶) |
| :---: | :---: |
| ![Summer](assets/preview/summer.png) | ![Autumn](assets/preview/autumn.png) |

---

## 核心特性

- **100% 鼠标键盘穿透**：透明浮层不拦截点击、打字、滚轮与划词复制。
- **贴合 AGY 窗口层级（Z-Order）**：
  - 自动锁定 `Antigravity` 窗口主会话区域（避开左侧栏与顶部标题栏）；
  - 切去桌面或分屏时特效继续飘，有其他窗口挡住 AGY 时自动退到其下方，最小化 AGY 时自动休眠暂停渲染；
  - Windows 支持每显示器独立 DPI 缩放；macOS 自动处理 Retina 与 Quartz/AppKit 坐标转换，免权限获取窗口位置；窗口缩放时自动按比例重分布粒子。
- **默认随月份自动 + 纷飞密度**：3–5 月落樱、6–8 月萤火、9–11 月秋叶、12–2 月飘雪，也支持手动切换。
- **跟随 AGY 同启同退（可选）**：平时不驻留后台；启动 AGY 时同步拉起特效，关闭 AGY 后 4 秒自动退出。

---

## 快速使用

```bash
git clone https://github.com/Dorry-Coder/antigravity-seasons-overlay.git
```

### Windows
- **直接启动**：双击 **`windows\start.bat`**（首次会自动本地编译 `windows\dist\agy-seasons-overlay.exe` 并运行，避免 SmartScreen 拦截）。
- **一站式管理**：双击 **`windows\manage.bat`** 可交互选择：启动、绑定 AGY 快捷方式（兼容 OneDrive 桌面与自定义安装路径，自动备份原版）、恢复原版快捷方式、停止、重新编译自检。
- **命令行用法**：
  ```powershell
  .\windows\manage.ps1 start     # 启动（缺失自动编译）
  .\windows\manage.ps1 bind      # 绑定桌面/开始菜单/任务栏快捷方式
  .\windows\manage.ps1 restore   # 还原原版快捷方式
  .\windows\manage.ps1 stop      # 停止运行
  .\windows\manage.ps1 test      # 编译并运行自检与离屏渲染
  ```

### macOS
```bash
cd antigravity-seasons-overlay
chmod +x macos/manage.sh

./macos/manage.sh start      # 启动（首次自动用 swiftc 编译生成 .app）
./macos/manage.sh install    # 创建 ~/Applications/Antigravity (四季特效).app（保留原版图标，不破坏签名）
./macos/manage.sh uninstall  # 卸载伴侣启动器
./macos/manage.sh stop       # 停止运行
./macos/manage.sh test       # 编译并运行自检与离屏渲染
```

---

## 托盘 / 菜单栏控制说明

运行后会在 Windows 右下角系统托盘 / macOS 右上角菜单栏显示对应季节的小图标：
- **左键单击**：快速轮换四季（冬日飘雪 → 春日落樱 → 夏夜萤火 → 秋日落叶）。
- **右键菜单**：切换四季 / 随月份自动（默认）、调整粒子密度（稀疏 34 / 适中 64 / 纷飞 108）、调整透明度（55% / 75% / 95%）、切换覆盖范围（仅主会话区 / 整个 AGY 窗口 / 整个屏幕）、开关冬雪底部柔霜、开关「随 AGY 关闭而自动退出」、5 秒锁定自定义应用、暂停 / 退出。

配置保存位置：
- Windows：`%LOCALAPPDATA%\AgySeasonsOverlay\config.json`
- macOS：`~/Library/Application Support/AgySeasonsOverlay/config.json`

---

## 项目结构

```text
├── windows/
│   ├── src/
│   │   ├── Config.cs           # 配置持久化与默认值归一化
│   │   ├── Win32.cs            # P/Invoke、DPI、Z-Order 窗口层级追踪
│   │   ├── SeasonAssets.cs     # 冻结 WPF 矢量造型与渐变画笔工厂
│   │   ├── ParticleEngine.cs   # 粒子物理步进、缩放重分布与渲染
│   │   ├── OverlayWindow.cs    # 透明穿透窗口与快速路径追踪
│   │   ├── TrayController.cs   # 系统托盘图标与中文右键菜单
│   │   ├── Diagnostics.cs      # 自检与离屏渲染测试
│   │   └── Program.cs          # 程序入口与 --launch-agy 启动器
│   ├── manage.ps1              # Windows 统一管理脚本
│   ├── start.bat               # 一键启动
│   └── manage.bat              # 交互式管理工具
├── macos/
│   ├── src/
│   │   ├── Config.swift
│   │   ├── WindowTracker.swift
│   │   ├── SeasonAssets.swift
│   │   ├── ParticleEngine.swift
│   │   ├── OverlayWindow.swift
│   │   ├── StatusBarController.swift
│   │   ├── Diagnostics.swift
│   │   └── main.swift
│   └── manage.sh               # macOS 统一管理脚本
├── assets/preview/             # 四季预览截图
├── .github/workflows/ci.yml    # Windows & macOS 双平台 CI
├── .gitattributes / .gitignore / LICENSE
```

---

## License

[MIT License](LICENSE)
