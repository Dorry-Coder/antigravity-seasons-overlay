using System;
using System.Diagnostics;
using System.Windows;
using System.Windows.Interop;
using System.Windows.Media;
using System.Windows.Threading;

namespace AgySeasonsOverlay
{
    public class OverlayWindow : Window
    {
        private readonly AppConfig _config;
        private readonly SeasonCanvas _canvas;
        private readonly DispatcherTimer _trackTimer;
        private readonly int _selfPid;
        private readonly DateTime _createdUtc = DateTime.UtcNow;
        private readonly bool _launchedWithAgy;

        private bool _renderingHooked;
        private bool _isActiveVisible;
        private bool _trackingStarted;
        private int _trackTickCount;
        private bool _hasSeenTargetProcess;
        private DateTime _targetMissingSinceUtc = DateTime.MinValue;
        private bool _autoExitFired;
        private IntPtr _currentTargetHwnd = IntPtr.Zero;
        private string _currentTargetLabel = "Antigravity";
        private DateTime _lastFullScanUtc = DateTime.MinValue;
        private int _lastPxLeft = int.MinValue;
        private int _lastPxTop = int.MinValue;
        private int _lastPxWidth = -1;
        private int _lastPxHeight = -1;
        private bool _isDesktopMode;
        private DateTime _lastRenderUtc = DateTime.UtcNow;
        private string _lastStatusText = "";
        private string _lastCustomProcessName = "";

        public bool IsTrackingStarted
        {
            get { return _trackingStarted; }
        }

        public int TrackTickCount
        {
            get { return _trackTickCount; }
        }

        public event Action<string> StatusChanged;
        public event Action AutoExitRequested;
        public event Action SeasonAutoChanged;

        public OverlayWindow(AppConfig config) : this(config, false)
        {
        }

        public OverlayWindow(AppConfig config, bool launchedWithAgy)
        {
            _config = config;
            _launchedWithAgy = launchedWithAgy;
            _lastCustomProcessName = (_config.CustomProcessName ?? "").Trim();
            _selfPid = Process.GetCurrentProcess().Id;
            _canvas = new SeasonCanvas();

            WindowStyle = WindowStyle.None;
            AllowsTransparency = true;
            Background = Brushes.Transparent;
            Topmost = false;
            ShowInTaskbar = false;
            ShowActivated = false;
            Focusable = false;
            IsHitTestVisible = false;
            ResizeMode = ResizeMode.NoResize;
            Left = -32000;
            Top = -32000;
            Width = 300;
            Height = 200;
            Content = _canvas;

            ApplyConfig();

            _trackTimer = new DispatcherTimer();
            _trackTimer.Interval = TimeSpan.FromMilliseconds(120);
            _trackTimer.Tick += OnTrackTick;
        }

        public void StartTracking()
        {
            _trackingStarted = true;
            if (!_trackTimer.IsEnabled)
            {
                _trackTimer.Start();
            }
            UpdateTracking();
        }

        protected override void OnSourceInitialized(EventArgs e)
        {
            base.OnSourceInitialized(e);
            WindowInteropHelper helper = new WindowInteropHelper(this);
            Win32.ApplyClickThroughStyles(helper.Handle);
            if (_isDesktopMode)
            {
                Win32.EnsureTopmostNoActivate(helper.Handle);
            }
            else if (_currentTargetHwnd != IntPtr.Zero)
            {
                Win32.PlaceDirectlyAboveTarget(helper.Handle, _currentTargetHwnd);
            }
            if (!_trackingStarted && !_trackTimer.IsEnabled)
            {
                _trackingStarted = true;
                _trackTimer.Start();
            }
        }

        public void ApplyConfig()
        {
            string nextCustom = (_config.CustomProcessName ?? "").Trim();
            if (!string.Equals(nextCustom, _lastCustomProcessName, StringComparison.OrdinalIgnoreCase))
            {
                _lastCustomProcessName = nextCustom;
                _currentTargetHwnd = IntPtr.Zero;
                _lastFullScanUtc = DateTime.MinValue;
                _lastPxWidth = -1;
                _currentTargetLabel = string.IsNullOrEmpty(nextCustom) ? "Antigravity" : nextCustom;
            }

            _canvas.Configure(
                _config.ResolveSeason(),
                _config.GetParticleCount(),
                _config.GetOpacityValue(),
                _config.BottomFrost);

            if (_trackingStarted)
            {
                UpdateTracking();
            }
        }

        private void OnTrackTick(object sender, EventArgs e)
        {
            UpdateTracking();
        }

        private void UpdateTracking()
        {
            _trackTickCount++;
            DateTime nowUtc = DateTime.UtcNow;

            if (string.Equals(_config.Season, "auto", StringComparison.OrdinalIgnoreCase))
            {
                string expectedSeason = _config.ResolveSeason();
                if (!string.Equals(expectedSeason, _canvas.ActiveSeason, StringComparison.OrdinalIgnoreCase))
                {
                    _canvas.Configure(
                        expectedSeason,
                        _config.GetParticleCount(),
                        _config.GetOpacityValue(),
                        _config.BottomFrost);
                    Action seasonHandler = SeasonAutoChanged;
                    if (seasonHandler != null) seasonHandler();
                }
            }

            if (_config.Paused)
            {
                _isDesktopMode = false;
                _currentTargetHwnd = IntPtr.Zero;
                _lastPxWidth = -1;
                SetOverlayActive(false, "已暂停特效");
                CheckAutoExit(nowUtc);
                return;
            }

            if (string.Equals(_config.CoverageMode, "desktop", StringComparison.OrdinalIgnoreCase))
            {
                _isDesktopMode = true;
                _currentTargetHwnd = IntPtr.Zero;
                _lastPxWidth = -1;
                Rect work = SystemParameters.WorkArea;
                ApplyBoundsDip(work.Left, work.Top, work.Width, work.Height);
                SetOverlayActive(true, "已覆盖整个屏幕");
                IntPtr desktopOverlayHwnd = new WindowInteropHelper(this).Handle;
                if (desktopOverlayHwnd != IntPtr.Zero)
                {
                    Win32.EnsureTopmostNoActivate(desktopOverlayHwnd);
                }
                return;
            }

            IntPtr targetHwnd = IntPtr.Zero;
            RECT targetRect = new RECT();
            string targetLabel = _currentTargetLabel;

            if (_currentTargetHwnd != IntPtr.Zero &&
                (nowUtc - _lastFullScanUtc).TotalSeconds < 2.0 &&
                Win32.IsWindowValidTarget(_currentTargetHwnd) &&
                Win32.TryGetVisibleWindowRect(_currentTargetHwnd, out targetRect))
            {
                targetHwnd = _currentTargetHwnd;
            }
            else
            {
                _lastFullScanUtc = nowUtc;
                TargetWindowInfo scanned;
                if (Win32.FindTargetWindow(_config.CustomProcessName, _selfPid, out scanned) && scanned != null)
                {
                    targetHwnd = scanned.Hwnd;
                    targetRect = scanned.Rect;
                    targetLabel = string.IsNullOrEmpty(scanned.ProcessName) ? "Antigravity" : scanned.ProcessName;
                }
            }

            if (targetHwnd == IntPtr.Zero)
            {
                _isDesktopMode = false;
                _currentTargetHwnd = IntPtr.Zero;
                _lastPxWidth = -1;
                SetOverlayActive(false, "等待 Antigravity 窗口...");
                CheckAutoExit(nowUtc);
                return;
            }

            _hasSeenTargetProcess = true;
            _targetMissingSinceUtc = DateTime.MinValue;

            int rawWidth = targetRect.Right - targetRect.Left;
            int rawHeight = targetRect.Bottom - targetRect.Top;
            double dpiFactor = Win32.GetDpiFactorForWindow(targetHwnd);
            double rawWidthDip = rawWidth / dpiFactor;
            double rawHeightDip = rawHeight / dpiFactor;

            if (rawWidthDip < 120.0 || rawHeightDip < 100.0)
            {
                _lastPxWidth = -1;
                SetOverlayActive(false, "目标窗口过小");
                return;
            }

            int pxLeft = targetRect.Left;
            int pxTop = targetRect.Top;
            int pxWidth = rawWidth;
            int pxHeight = rawHeight;

            if (string.Equals(_config.CoverageMode, "chat", StringComparison.OrdinalIgnoreCase))
            {
                int topInsetPx = (int)Math.Round(38.0 * dpiFactor);
                int leftInsetPx = rawWidthDip >= 540.0 ? (int)Math.Round(Math.Min(235.0, rawWidthDip * 0.17) * dpiFactor) : 0;
                if ((pxWidth - leftInsetPx) / dpiFactor >= 220.0)
                {
                    pxLeft += leftInsetPx;
                    pxWidth -= leftInsetPx;
                }
                if ((pxHeight - topInsetPx) / dpiFactor >= 140.0)
                {
                    pxTop += topInsetPx;
                    pxHeight -= topInsetPx;
                }
            }
            else
            {
                int topInsetPx = (int)Math.Round(32.0 * dpiFactor);
                if ((pxHeight - topInsetPx) / dpiFactor >= 140.0)
                {
                    pxTop += topInsetPx;
                    pxHeight -= topInsetPx;
                }
            }

            _isDesktopMode = false;
            _currentTargetHwnd = targetHwnd;
            _currentTargetLabel = targetLabel;

            IntPtr overlayHwnd = new WindowInteropHelper(this).Handle;
            if (overlayHwnd == IntPtr.Zero)
            {
                ApplyBoundsDip(pxLeft / dpiFactor, pxTop / dpiFactor, pxWidth / dpiFactor, pxHeight / dpiFactor);
                SetOverlayActive(true, "已贴合: " + targetLabel);
                overlayHwnd = new WindowInteropHelper(this).Handle;
            }
            else
            {
                SetOverlayActive(true, "已贴合: " + targetLabel);
            }

            if (overlayHwnd != IntPtr.Zero)
            {
                if (pxLeft != _lastPxLeft || pxTop != _lastPxTop || pxWidth != _lastPxWidth || pxHeight != _lastPxHeight)
                {
                    _lastPxLeft = pxLeft;
                    _lastPxTop = pxTop;
                    _lastPxWidth = pxWidth;
                    _lastPxHeight = pxHeight;
                    Win32.SetWindowBoundsNoActivate(overlayHwnd, pxLeft, pxTop, pxWidth, pxHeight);
                }
                Win32.PlaceDirectlyAboveTarget(overlayHwnd, targetHwnd);
            }
        }

        private void CheckAutoExit(DateTime nowUtc)
        {
            if (_autoExitFired || !_config.AutoExitWithAgy)
            {
                return;
            }
            bool running = Win32.IsTargetProcessRunning(_config.CustomProcessName, _currentTargetLabel);
            if (running)
            {
                _hasSeenTargetProcess = true;
                _targetMissingSinceUtc = DateTime.MinValue;
            }
            else if (_hasSeenTargetProcess || (_launchedWithAgy && (nowUtc - _createdUtc).TotalSeconds >= 45.0))
            {
                if (_targetMissingSinceUtc == DateTime.MinValue)
                {
                    _targetMissingSinceUtc = nowUtc;
                }
                else if ((nowUtc - _targetMissingSinceUtc).TotalSeconds >= 4.0)
                {
                    _autoExitFired = true;
                    Action exitHandler = AutoExitRequested;
                    if (exitHandler != null) exitHandler();
                }
            }
        }

        private void ApplyBoundsDip(double left, double top, double width, double height)
        {
            if (Math.Abs(Left - left) > 0.6) Left = left;
            if (Math.Abs(Top - top) > 0.6) Top = top;
            if (Math.Abs(Width - width) > 0.6) Width = width;
            if (Math.Abs(Height - height) > 0.6) Height = height;
        }

        private void SetOverlayActive(bool active, string statusText)
        {
            if (statusText != _lastStatusText)
            {
                _lastStatusText = statusText;
                Action<string> handler = StatusChanged;
                if (handler != null) handler(statusText);
            }

            if (active == _isActiveVisible)
            {
                return;
            }
            _isActiveVisible = active;

            if (active)
            {
                TimeSpan activeInterval = TimeSpan.FromMilliseconds(120);
                if (_trackTimer.Interval != activeInterval) _trackTimer.Interval = activeInterval;
                _lastRenderUtc = DateTime.UtcNow;
                if (!IsVisible) Show();
                IntPtr hwnd = new WindowInteropHelper(this).Handle;
                if (hwnd != IntPtr.Zero)
                {
                    Win32.ApplyClickThroughStyles(hwnd);
                    if (_isDesktopMode)
                    {
                        Win32.EnsureTopmostNoActivate(hwnd);
                    }
                    else if (_currentTargetHwnd != IntPtr.Zero)
                    {
                        Win32.PlaceDirectlyAboveTarget(hwnd, _currentTargetHwnd);
                    }
                }
                if (!_renderingHooked)
                {
                    CompositionTarget.Rendering += OnCompositionRendering;
                    _renderingHooked = true;
                }
            }
            else
            {
                TimeSpan standbyInterval = TimeSpan.FromMilliseconds(1500);
                if (_trackTimer.Interval != standbyInterval) _trackTimer.Interval = standbyInterval;
                if (_renderingHooked)
                {
                    CompositionTarget.Rendering -= OnCompositionRendering;
                    _renderingHooked = false;
                }
                if (IsVisible) Hide();
            }
        }

        private void OnCompositionRendering(object sender, EventArgs e)
        {
            if (!_isActiveVisible || _config.Paused) return;
            DateTime now = DateTime.UtcNow;
            double dt = (now - _lastRenderUtc).TotalSeconds;
            _lastRenderUtc = now;
            if (dt <= 0.001) return;

            _canvas.Step(dt, ActualWidth, ActualHeight);
            _canvas.InvalidateVisual();
        }

        public void ShutdownCleanly()
        {
            _trackTimer.Stop();
            if (_renderingHooked)
            {
                CompositionTarget.Rendering -= OnCompositionRendering;
                _renderingHooked = false;
            }
            Close();
        }
    }
}
