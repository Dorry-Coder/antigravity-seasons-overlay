using System;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Windows.Forms;

namespace AgySeasonsOverlay
{
    public class TrayController : IDisposable
    {
        private readonly AppConfig _config;
        private readonly string _configPath;
        private readonly OverlayWindow _overlay;
        private readonly NotifyIcon _notifyIcon;
        private readonly ContextMenuStrip _menu;
        private readonly int _selfPid;

        private Icon _currentIcon;
        private ToolStripMenuItem _statusItem;
        private ToolStripMenuItem _winterItem;
        private ToolStripMenuItem _springItem;
        private ToolStripMenuItem _summerItem;
        private ToolStripMenuItem _autumnItem;
        private ToolStripMenuItem _autoSeasonItem;

        private ToolStripMenuItem _densityLowItem;
        private ToolStripMenuItem _densityMedItem;
        private ToolStripMenuItem _densityHighItem;

        private ToolStripMenuItem _opacityLowItem;
        private ToolStripMenuItem _opacityMedItem;
        private ToolStripMenuItem _opacityHighItem;

        private ToolStripMenuItem _covChatItem;
        private ToolStripMenuItem _covFullItem;
        private ToolStripMenuItem _covDesktopItem;

        private ToolStripMenuItem _frostItem;
        private ToolStripMenuItem _pauseItem;
        private ToolStripMenuItem _autoExitItem;
        private ToolStripMenuItem _lockWindowItem;
        private ToolStripMenuItem _resetTargetItem;

        private Timer _lockCountdownTimer;
        private int _lockCountdownSec;
        private string _latestStatus = "初始化中...";

        public TrayController(AppConfig config, string configPath, OverlayWindow overlay, bool silentStartup)
        {
            _config = config;
            _configPath = configPath;
            _overlay = overlay;
            _selfPid = Process.GetCurrentProcess().Id;

            _menu = BuildMenu();
            _notifyIcon = new NotifyIcon();
            _notifyIcon.ContextMenuStrip = _menu;
            _notifyIcon.Visible = true;
            _notifyIcon.MouseClick += OnTrayMouseClick;

            _overlay.StatusChanged += OnOverlayStatusChanged;
            _overlay.AutoExitRequested += delegate { ExitApplication(); };
            _overlay.SeasonAutoChanged += delegate { RefreshTrayVisuals(); };
            RefreshTrayVisuals();
            if (!silentStartup)
            {
                _notifyIcon.ShowBalloonTip(2500, "AGY 四季特效已启动", "左键点托盘切换季节，右键可调整密度与外观。", ToolTipIcon.Info);
            }
        }

        private ContextMenuStrip BuildMenu()
        {
            ContextMenuStrip menu = new ContextMenuStrip();

            _statusItem = new ToolStripMenuItem("状态: 等待 Antigravity 窗口...");
            _statusItem.Enabled = false;
            menu.Items.Add(_statusItem);
            menu.Items.Add(new ToolStripSeparator());

            _winterItem = new ToolStripMenuItem("冬日飘雪", null, delegate { SetSeason("winter"); });
            _springItem = new ToolStripMenuItem("春日落樱", null, delegate { SetSeason("spring"); });
            _summerItem = new ToolStripMenuItem("夏夜萤火", null, delegate { SetSeason("summer"); });
            _autumnItem = new ToolStripMenuItem("秋日落叶", null, delegate { SetSeason("autumn"); });
            _autoSeasonItem = new ToolStripMenuItem("随当前月份自动 (默认)", null, delegate { SetSeason("auto"); });

            menu.Items.Add(_winterItem);
            menu.Items.Add(_springItem);
            menu.Items.Add(_summerItem);
            menu.Items.Add(_autumnItem);
            menu.Items.Add(_autoSeasonItem);
            menu.Items.Add(new ToolStripSeparator());

            ToolStripMenuItem densityMenu = new ToolStripMenuItem("粒子密度");
            _densityLowItem = new ToolStripMenuItem("稀疏 (轻柔)", null, delegate { SetDensity("low"); });
            _densityMedItem = new ToolStripMenuItem("适中", null, delegate { SetDensity("medium"); });
            _densityHighItem = new ToolStripMenuItem("纷飞 (默认)", null, delegate { SetDensity("high"); });
            densityMenu.DropDownItems.AddRange(new ToolStripItem[] { _densityLowItem, _densityMedItem, _densityHighItem });
            menu.Items.Add(densityMenu);

            ToolStripMenuItem opacityMenu = new ToolStripMenuItem("柔和透明度");
            _opacityLowItem = new ToolStripMenuItem("极淡雅 (55%)", null, delegate { SetOpacity("low"); });
            _opacityMedItem = new ToolStripMenuItem("柔和 (75%)", null, delegate { SetOpacity("medium"); });
            _opacityHighItem = new ToolStripMenuItem("清晰 (95%)", null, delegate { SetOpacity("high"); });
            opacityMenu.DropDownItems.AddRange(new ToolStripItem[] { _opacityLowItem, _opacityMedItem, _opacityHighItem });
            menu.Items.Add(opacityMenu);

            ToolStripMenuItem coverageMenu = new ToolStripMenuItem("覆盖范围");
            _covChatItem = new ToolStripMenuItem("仅主会话区 (默认)", null, delegate { SetCoverage("chat"); });
            _covFullItem = new ToolStripMenuItem("整个 AGY 窗口", null, delegate { SetCoverage("full"); });
            _covDesktopItem = new ToolStripMenuItem("整个屏幕", null, delegate { SetCoverage("desktop"); });
            coverageMenu.DropDownItems.AddRange(new ToolStripItem[] { _covChatItem, _covFullItem, _covDesktopItem });
            menu.Items.Add(coverageMenu);

            _frostItem = new ToolStripMenuItem("冬雪底部柔霜", null, delegate
            {
                _config.BottomFrost = !_config.BottomFrost;
                SaveAndApply();
            });
            menu.Items.Add(_frostItem);

            _pauseItem = new ToolStripMenuItem("暂停特效", null, delegate
            {
                _config.Paused = !_config.Paused;
                SaveAndApply();
            });
            menu.Items.Add(_pauseItem);

            _autoExitItem = new ToolStripMenuItem("随 AGY 关闭而自动退出 (默认)", null, delegate
            {
                _config.AutoExitWithAgy = !_config.AutoExitWithAgy;
                SaveAndApply();
            });
            menu.Items.Add(_autoExitItem);
            menu.Items.Add(new ToolStripSeparator());

            _lockWindowItem = new ToolStripMenuItem("5 秒后锁定当前前景窗口", null, OnStartLockCountdown);
            _resetTargetItem = new ToolStripMenuItem("恢复自动识别 Antigravity", null, delegate
            {
                _config.CustomProcessName = "";
                SaveAndApply();
            });
            menu.Items.Add(_lockWindowItem);
            menu.Items.Add(_resetTargetItem);
            menu.Items.Add(new ToolStripSeparator());

            menu.Items.Add(new ToolStripMenuItem("退出", null, delegate { ExitApplication(); }));
            return menu;
        }

        private void OnOverlayStatusChanged(string text)
        {
            _latestStatus = text;
            if (_statusItem != null)
            {
                _statusItem.Text = "状态: " + text;
            }
            UpdateTooltip();
        }

        private void OnTrayMouseClick(object sender, MouseEventArgs e)
        {
            if (e.Button == MouseButtons.Left)
            {
                string current = _config.ResolveSeason();
                string next = "winter";
                if (current == "winter") next = "spring";
                else if (current == "spring") next = "summer";
                else if (current == "summer") next = "autumn";
                else next = "winter";
                SetSeason(next);
            }
        }

        private void SetSeason(string season)
        {
            _config.Season = season;
            SaveAndApply();
        }

        private void SetDensity(string density)
        {
            _config.Density = density;
            SaveAndApply();
        }

        private void SetOpacity(string opacity)
        {
            _config.Opacity = opacity;
            SaveAndApply();
        }

        private void SetCoverage(string mode)
        {
            _config.CoverageMode = mode;
            SaveAndApply();
        }

        private void SaveAndApply()
        {
            _config.Save(_configPath);
            _overlay.ApplyConfig();
            RefreshTrayVisuals();
        }

        private void OnStartLockCountdown(object sender, EventArgs e)
        {
            if (_lockCountdownTimer != null)
            {
                _lockCountdownTimer.Stop();
                _lockCountdownTimer.Dispose();
                _lockCountdownTimer = null;
            }
            _lockCountdownSec = 5;
            _notifyIcon.ShowBalloonTip(3500, "AGY 四季特效", "请在 5 秒内切换到你想附着的窗口...", ToolTipIcon.Info);

            _lockCountdownTimer = new Timer();
            _lockCountdownTimer.Interval = 1000;
            _lockCountdownTimer.Tick += delegate
            {
                _lockCountdownSec--;
                if (_lockCountdownSec <= 0)
                {
                    _lockCountdownTimer.Stop();
                    _lockCountdownTimer.Dispose();
                    _lockCountdownTimer = null;

                    string fgProc = Win32.GetForegroundProcessName(_selfPid);
                    if (!string.IsNullOrEmpty(fgProc))
                    {
                        _config.CustomProcessName = fgProc;
                        SaveAndApply();
                        _notifyIcon.ShowBalloonTip(2500, "AGY 四季特效", "已锁定窗口进程: " + fgProc, ToolTipIcon.Info);
                    }
                    else
                    {
                        _notifyIcon.ShowBalloonTip(2500, "AGY 四季特效", "未检测到可锁定的前景窗口。", ToolTipIcon.Warning);
                    }
                }
            };
            _lockCountdownTimer.Start();
        }

        private void RefreshTrayVisuals()
        {
            _winterItem.Checked = _config.Season == "winter";
            _springItem.Checked = _config.Season == "spring";
            _summerItem.Checked = _config.Season == "summer";
            _autumnItem.Checked = _config.Season == "autumn";
            _autoSeasonItem.Checked = _config.Season == "auto";

            _densityLowItem.Checked = _config.Density == "low";
            _densityMedItem.Checked = _config.Density == "medium";
            _densityHighItem.Checked = _config.Density == "high";

            _opacityLowItem.Checked = _config.Opacity == "low";
            _opacityMedItem.Checked = _config.Opacity == "medium";
            _opacityHighItem.Checked = _config.Opacity == "high";

            _covChatItem.Checked = _config.CoverageMode == "chat";
            _covFullItem.Checked = _config.CoverageMode == "full";
            _covDesktopItem.Checked = _config.CoverageMode == "desktop";

            _frostItem.Checked = _config.BottomFrost;
            _pauseItem.Text = _config.Paused ? "恢复特效" : "暂停特效";
            _autoExitItem.Checked = _config.AutoExitWithAgy;
            _resetTargetItem.Enabled = !string.IsNullOrEmpty(_config.CustomProcessName);

            ReplaceTrayIcon(_config.ResolveSeason(), _config.Paused);
            UpdateTooltip();
        }

        private void UpdateTooltip()
        {
            string seasonLabel = "冬日飘雪";
            string resolved = _config.ResolveSeason();
            if (resolved == "spring") seasonLabel = "春日落樱";
            else if (resolved == "summer") seasonLabel = "夏夜萤火";
            else if (resolved == "autumn") seasonLabel = "秋日落叶";

            string tip = string.Format("AGY 四季特效 · {0} ({1})", seasonLabel, _latestStatus);
            if (tip.Length > 63) tip = tip.Substring(0, 63);
            _notifyIcon.Text = tip;
        }

        private void ReplaceTrayIcon(string season, bool paused)
        {
            Icon nextIcon = CreateSeasonalIcon(season, paused);
            Icon oldIcon = _currentIcon;
            _currentIcon = nextIcon;
            _notifyIcon.Icon = nextIcon;
            if (oldIcon != null)
            {
                oldIcon.Dispose();
            }
        }

        private static Icon CreateSeasonalIcon(string season, bool paused)
        {
            using (Bitmap bmp = new Bitmap(32, 32))
            using (Graphics g = Graphics.FromImage(bmp))
            {
                g.SmoothingMode = SmoothingMode.AntiAlias;
                g.Clear(Color.Transparent);

                Color bg = Color.FromArgb(245, 36, 54, 88);
                Color fg = Color.FromArgb(255, 226, 244, 255);
                if (season == "spring")
                {
                    bg = Color.FromArgb(245, 76, 44, 66);
                    fg = Color.FromArgb(255, 255, 198, 222);
                }
                else if (season == "summer")
                {
                    bg = Color.FromArgb(245, 32, 54, 48);
                    fg = Color.FromArgb(255, 220, 255, 130);
                }
                else if (season == "autumn")
                {
                    bg = Color.FromArgb(245, 74, 42, 32);
                    fg = Color.FromArgb(255, 245, 162, 76);
                }

                if (paused)
                {
                    bg = Color.FromArgb(230, 72, 76, 88);
                    fg = Color.FromArgb(220, 200, 204, 214);
                }

                using (SolidBrush bgBrush = new SolidBrush(bg))
                using (SolidBrush fgBrush = new SolidBrush(fg))
                using (Pen ringPen = new Pen(Color.FromArgb(140, fg), 1.6f))
                {
                    g.FillEllipse(bgBrush, 2, 2, 28, 28);
                    g.DrawEllipse(ringPen, 2.5f, 2.5f, 27, 27);
                    g.FillEllipse(fgBrush, 12, 11, 8, 8);
                    g.FillEllipse(fgBrush, 8, 17, 5, 5);
                    g.FillEllipse(fgBrush, 19, 8, 4.5f, 4.5f);
                }

                IntPtr hIcon = bmp.GetHicon();
                try
                {
                    using (Icon temp = Icon.FromHandle(hIcon))
                    {
                        return (Icon)temp.Clone();
                    }
                }
                finally
                {
                    Win32.DestroyIcon(hIcon);
                }
            }
        }

        private void ExitApplication()
        {
            _overlay.ShutdownCleanly();
            Dispose();
            System.Windows.Application app = System.Windows.Application.Current;
            if (app != null) app.Shutdown();
        }

        public void Dispose()
        {
            if (_lockCountdownTimer != null)
            {
                _lockCountdownTimer.Stop();
                _lockCountdownTimer.Dispose();
                _lockCountdownTimer = null;
            }
            if (_notifyIcon != null)
            {
                _notifyIcon.Visible = false;
                _notifyIcon.Dispose();
            }
            if (_menu != null)
            {
                _menu.Dispose();
            }
            if (_currentIcon != null)
            {
                _currentIcon.Dispose();
                _currentIcon = null;
            }
        }
    }
}
