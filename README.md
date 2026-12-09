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

### 下载代码
```bash
git clone https://github.com/Dorry-Coder/antigravity-seasons-overlay.git
```

### Windows 使用方式
1. **直接启动**：双击 **`启动四季特效.bat`**（首次自动调用系统自带 `csc.exe` 本地编译生成 `dist\agy-seasons-overlay.exe` 并运行，避免 SmartScreen 拦截）。
2. **随 AGY 自动启停（可选）**：双击 **`绑定AGY快捷方式.bat`**（自动备份桌面 / 开始菜单 / 任务栏的原版快捷方式，兼容 OneDrive 桌面与自定义安装路径）；想还原时双击 **`恢复原版AGY快捷方式.bat`** 即可。

### macOS 使用方式
1. **直接启动**：在终端运行：
   ```bash
   cd antigravity-seasons-overlay
   chmod +x macos/*.sh
   ./macos/start.sh
   ```
   *(首次运行会自动用 `swiftc` 编译生成 `macos/dist/AntigravitySeasonsOverlay.app` 并启动；若提示未装 `swiftc`，按提示运行 `xcode-select --install` 即可。)*
2. **随 AGY 自动启停（可选）**：运行 `./macos/install_launcher.sh`，会在 `~/Applications/` 下生成带原版图标的 **`Antigravity (四季特效).app`**（不改动 `/Applications/Antigravity.app` 本体与苹果签名）；卸载运行 `./macos/uninstall_launcher.sh`。
3. **关闭特效**：运行 `./macos/stop.sh`，或在菜单栏右键点击「退出」。

---

## 托盘 / 菜单栏控制说明

运行后会在 Windows 右下角系统托盘 / macOS 右上角菜单栏显示对应季节的小图标：
- **左键单击**：快速轮换四季（冬日飘雪 → 春日落樱 → 夏夜萤火 → 秋日落叶）。
- **右键菜单**：
  - 切换四季 / 随当前月份自动（默认）
  - 调整粒子密度（稀疏 34 / 适中 64 / 纷飞 108）
  - 调整柔和透明度（55% / 75% / 95%）
  - 切换覆盖范围（仅主会话区 / 整个 AGY 窗口 / 整个屏幕）
  - 开关冬雪底部柔霜、开关「随 AGY 关闭而自动退出」
  - 「5 秒后锁定当前前景窗口/应用」（适配自定义窗口）
  - 暂停 / 恢复 / 退出

配置保存位置：
- Windows：`%LOCALAPPDATA%\AgySeasonsOverlay\config.json`
- macOS：`~/Library/Application Support/AgySeasonsOverlay/config.json`

---

## 项目结构

```text
├── src/                        # Windows 版 C# WPF 源码
├── macos/                      # macOS 版原生 Swift AppKit + CoreGraphics 源码与脚本
├── assets/preview/             # 四季预览截图
├── .github/workflows/ci.yml    # Windows & macOS 双平台自动化编译与自检 CI
├── build.ps1 / 一键编译.bat
├── 启动四季特效.bat / 停止四季特效.bat
├── 绑定AGY快捷方式.bat / 恢复原版AGY快捷方式.bat
└── LICENSE
```

---

## License

[MIT License](LICENSE)
