# Antigravity Seasons Overlay (AGY 四季特效浮层)

一个零侵入、纯鼠标穿透、原生 GPU 加速的 **Windows 透明四季粒子浮层**，专为 **Google Antigravity (AGY)** 会话界面打造。

不修改 Antigravity 客户端文件、不注入插件或 Hooks，AGY 自动更新也不会失效。

> **系统要求**：仅支持 **Windows 10 / Windows 11 (64 位)**。无需安装 .NET SDK、Node.js 或 Python，直接使用系统自带的 `.NET Framework 4.x` 即可 1 秒本地编译运行。（macOS / Linux 暂不支持）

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

- **100% 鼠标键盘穿透**：采用 Win32 `WS_EX_LAYERED | WS_EX_TRANSPARENT | WS_EX_NOACTIVATE` 透明浮层，所有点击、打字、滚轮、划词复制完全不受影响。
- **贴合 AGY 窗口层级（Z-Order）**：
  - 自动锁定 `Antigravity` 窗口主会话区域（避开左侧栏与顶部标题栏）；
  - 鼠标点去桌面或分屏时特效继续飘，有其他窗口挡住 AGY 时自动退到其下方，最小化 AGY 时自动休眠暂停渲染；
  - 支持每显示器独立 DPI 缩放（跨屏拖动自动适配）与窗口缩放时粒子比例重分布。
- **默认随月份自动 + 纷飞密度**：默认按当前月份切换四季（3–5 月落樱、6–8 月萤火、9–11 月秋叶、12–2 月飘雪），也支持手动切换。
- **跟随 AGY 同启同退（可选无感绑定）**：平时不开机自启、不占后台；绑定快捷方式后，每次点开 AGY 图标自动拉起特效，关闭 AGY 后 4 秒自动退出。

---

## 快速使用

### 1. 下载代码
```bash
git clone https://github.com/Dorry-Coder/antigravity-seasons-overlay.git
```
（或直接下载 GitHub ZIP 解压到任意英文/中文目录。）

### 2. 直接启动（首次自动本地编译）
双击 **`启动四季特效.bat`**：
- 首次运行会自动调用 Windows 自带的 `.NET Framework 4.0 csc.exe` 在 1 秒内编译生成 `dist\agy-seasons-overlay.exe` 并启动（本地编译无需网络，也不会触发未签名下载的 SmartScreen 拦截）。
- 打开 Antigravity 后，四季粒子会自动浮现在主会话区域。

### 3. （可选）绑定 Antigravity 快捷方式，实现「随 AGY 启动而启动」
如果你想每次点桌面 / 开始菜单 / 任务栏的 **Antigravity** 图标时自动带上特效（且关闭 AGY 后自动退出）：
- 双击 **`绑定AGY快捷方式.bat`**（自动备份原快捷方式，保留原版图标，兼容 OneDrive 桌面及自定义安装路径）；
- 随时想恢复原样，双击 **`恢复原版AGY快捷方式.bat`** 即可一键还原。

---

## 托盘控制说明

程序运行后会在右下角系统托盘显示对应季节的小图标：
- **左键单击**：快速轮换四季（冬日飘雪 → 春日落樱 → 夏夜萤火 → 秋日落叶）。
- **右键菜单**：
  - 切换四季 / 随当前月份自动（默认）
  - 调整粒子密度（稀疏 34 / 适中 64 / 纷飞 108）
  - 调整柔和透明度（55% / 75% / 95%）
  - 切换覆盖范围（仅主会话区 / 整个 AGY 窗口 / 整个屏幕）
  - 开关冬雪底部柔霜、开关「随 AGY 关闭而自动退出」
  - 「5 秒后锁定当前前景窗口」（适用于自定义进程名适配）
  - 暂停 / 恢复 / 退出

配置自动保存在 `%LOCALAPPDATA%\AgySeasonsOverlay\config.json`。

---

## 开发者说明

```text
├── src/
│   ├── Config.cs          # 配置持久化与默认值归一化
│   ├── Win32.cs           # P/Invoke、DPI、Z-Order 窗口层级追踪
│   ├── ParticleEngine.cs  # WPF 冻结画笔与无分配 MatrixTransform 粒子引擎
│   ├── OverlayWindow.cs   # 透明穿透窗口与快速路径追踪定时器
│   ├── TrayController.cs  # 托盘图标与中文右键菜单
│   └── Program.cs         # 单实例互斥、--launch-agy 启动器及自检入口
├── assets/preview/        # 四季预览截图
├── build.ps1              # 调用 csc.exe 编译生成 dist/agy-seasons-overlay.exe
├── 一键编译.bat
├── 启动四季特效.bat
├── 停止四季特效.bat
├── 绑定AGY快捷方式.bat / 绑定AGY快捷方式.ps1
└── 恢复原版AGY快捷方式.bat / 恢复原版AGY快捷方式.ps1
```

命令行调试参数：
- `dist\agy-seasons-overlay.exe --self-test=test.log`：运行配置归一化、108 粒子四季模拟、窗口追踪自检；
- `dist\agy-seasons-overlay.exe --render-smoke=out_dir`：离屏渲染四季预览图。

---

## License

[MIT License](LICENSE)
