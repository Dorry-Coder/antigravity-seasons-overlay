using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Runtime.InteropServices;
using System.Text;

namespace AgySeasonsOverlay
{
    [StructLayout(LayoutKind.Sequential)]
    public struct RECT
    {
        public int Left;
        public int Top;
        public int Right;
        public int Bottom;
    }

    public class TargetWindowInfo
    {
        public IntPtr Hwnd;
        public int Pid;
        public string ProcessName;
        public string Title;
        public RECT Rect;
        public bool IsActive;
    }

    public static class Win32
    {
        private const int GWL_EXSTYLE = -20;
        private const int WS_EX_TOPMOST = 0x00000008;
        private const int WS_EX_TRANSPARENT = 0x00000020;
        private const int WS_EX_TOOLWINDOW = 0x00000080;
        private const int WS_EX_LAYERED = 0x00080000;
        private const int WS_EX_NOACTIVATE = 0x08000000;
        private const int DWMWA_EXTENDED_FRAME_BOUNDS = 9;
        private const int DWMWA_CLOAKED = 14;
        private const uint GW_HWNDNEXT = 2;
        private const uint GW_HWNDPREV = 3;

        private delegate bool EnumWindowsProc(IntPtr hWnd, IntPtr lParam);

        [DllImport("user32.dll")]
        private static extern bool EnumWindows(EnumWindowsProc lpEnumFunc, IntPtr lParam);

        [DllImport("user32.dll")]
        private static extern bool IsWindow(IntPtr hWnd);

        [DllImport("user32.dll")]
        private static extern bool IsWindowVisible(IntPtr hWnd);

        [DllImport("user32.dll")]
        private static extern bool IsIconic(IntPtr hWnd);

        [DllImport("user32.dll")]
        private static extern IntPtr GetForegroundWindow();

        [DllImport("user32.dll", CharSet = CharSet.Unicode)]
        private static extern int GetWindowText(IntPtr hWnd, StringBuilder lpString, int nMaxCount);

        [DllImport("user32.dll")]
        private static extern int GetWindowTextLength(IntPtr hWnd);

        [DllImport("user32.dll")]
        private static extern uint GetWindowThreadProcessId(IntPtr hWnd, out uint lpdwProcessId);

        [DllImport("user32.dll")]
        private static extern bool GetWindowRect(IntPtr hWnd, out RECT lpRect);

        [DllImport("dwmapi.dll")]
        private static extern int DwmGetWindowAttribute(IntPtr hwnd, int dwAttribute, out RECT pvAttribute, int cbAttribute);

        [DllImport("dwmapi.dll")]
        private static extern int DwmGetWindowAttribute(IntPtr hwnd, int dwAttribute, out int pvAttribute, int cbAttribute);

        [DllImport("user32.dll")]
        private static extern IntPtr GetWindow(IntPtr hWnd, uint uCmd);

        [DllImport("user32.dll", EntryPoint = "GetWindowLongPtr")]
        private static extern IntPtr GetWindowLongPtr64(IntPtr hWnd, int nIndex);

        [DllImport("user32.dll", EntryPoint = "SetWindowLongPtr")]
        private static extern IntPtr SetWindowLongPtr64(IntPtr hWnd, int nIndex, IntPtr dwNewLong);

        [DllImport("user32.dll")]
        private static extern bool SetProcessDPIAware();

        [DllImport("user32.dll")]
        private static extern bool SetProcessDpiAwarenessContext(IntPtr dpiContext);

        [DllImport("user32.dll")]
        public static extern bool DestroyIcon(IntPtr hIcon);

        [DllImport("user32.dll")]
        private static extern bool SetWindowPos(IntPtr hWnd, IntPtr hWndInsertAfter, int X, int Y, int cx, int cy, uint uFlags);

        [DllImport("user32.dll")]
        private static extern uint GetDpiForWindow(IntPtr hwnd);

        public static void EnsureTopmostNoActivate(IntPtr hwnd)
        {
            if (hwnd == IntPtr.Zero) return;
            // HWND_TOPMOST = -1; SWP_NOSIZE (0x1) | SWP_NOMOVE (0x2) | SWP_NOACTIVATE (0x10) | SWP_SHOWWINDOW (0x40)
            SetWindowPos(hwnd, new IntPtr(-1), 0, 0, 0, 0, 0x0001 | 0x0002 | 0x0010 | 0x0040);
        }

        public static bool IsWindowCloaked(IntPtr hwnd)
        {
            if (hwnd == IntPtr.Zero) return false;
            try
            {
                int cloaked;
                int hr = DwmGetWindowAttribute(hwnd, DWMWA_CLOAKED, out cloaked, Marshal.SizeOf(typeof(int)));
                return hr == 0 && cloaked != 0;
            }
            catch
            {
                return false;
            }
        }

        public static bool IsWindowValidTarget(IntPtr hwnd)
        {
            return hwnd != IntPtr.Zero &&
                   IsWindow(hwnd) &&
                   IsWindowVisible(hwnd) &&
                   !IsIconic(hwnd) &&
                   !IsWindowCloaked(hwnd);
        }

        public static double GetDpiFactorForWindow(IntPtr hwnd)
        {
            try
            {
                if (hwnd != IntPtr.Zero)
                {
                    uint dpi = GetDpiForWindow(hwnd);
                    if (dpi > 0) return (double)dpi / 96.0;
                }
            }
            catch
            {
                // Fallback on older Windows versions
            }
            return 1.0;
        }

        public static void SetWindowBoundsNoActivate(IntPtr hwnd, int x, int y, int width, int height)
        {
            if (hwnd == IntPtr.Zero) return;
            // SWP_NOZORDER (0x4) | SWP_NOACTIVATE (0x10)
            SetWindowPos(hwnd, IntPtr.Zero, x, y, width, height, 0x0004 | 0x0010);
        }

        public static void PlaceDirectlyAboveTarget(IntPtr overlayHwnd, IntPtr targetHwnd)
        {
            if (overlayHwnd == IntPtr.Zero || targetHwnd == IntPtr.Zero) return;

            long targetExStyle = GetWindowLongPtr64(targetHwnd, GWL_EXSTYLE).ToInt64();
            if ((targetExStyle & WS_EX_TOPMOST) != 0)
            {
                EnsureTopmostNoActivate(overlayHwnd);
                return;
            }

            long overlayExStyle = GetWindowLongPtr64(overlayHwnd, GWL_EXSTYLE).ToInt64();
            if ((overlayExStyle & WS_EX_TOPMOST) != 0)
            {
                // HWND_NOTOPMOST = -2; SWP_NOSIZE (0x1) | SWP_NOMOVE (0x2) | SWP_NOACTIVATE (0x10)
                SetWindowPos(overlayHwnd, new IntPtr(-2), 0, 0, 0, 0, 0x0001 | 0x0002 | 0x0010);
            }

            IntPtr nextBelowOverlay = GetWindow(overlayHwnd, GW_HWNDNEXT);
            if (nextBelowOverlay == targetHwnd)
            {
                return;
            }

            IntPtr prevHwnd = GetWindow(targetHwnd, GW_HWNDPREV);
            if (prevHwnd == overlayHwnd)
            {
                return;
            }

            if (prevHwnd != IntPtr.Zero)
            {
                long prevExStyle = GetWindowLongPtr64(prevHwnd, GWL_EXSTYLE).ToInt64();
                if ((prevExStyle & WS_EX_TOPMOST) != 0)
                {
                    SetWindowPos(overlayHwnd, IntPtr.Zero, 0, 0, 0, 0, 0x0001 | 0x0002 | 0x0010);
                }
                else
                {
                    SetWindowPos(overlayHwnd, prevHwnd, 0, 0, 0, 0, 0x0001 | 0x0002 | 0x0010);
                }
            }
            else
            {
                // Target is top non-topmost window; place overlay at HWND_TOP (0)
                SetWindowPos(overlayHwnd, IntPtr.Zero, 0, 0, 0, 0, 0x0001 | 0x0002 | 0x0010);
            }
        }

        public static bool IsTargetProcessRunning(string customProcessName, string lastMatchedProcessName)
        {
            if (!string.IsNullOrEmpty(customProcessName))
            {
                return IsProcessRunning(customProcessName);
            }
            if (!string.IsNullOrEmpty(lastMatchedProcessName) && IsProcessRunning(lastMatchedProcessName))
            {
                return true;
            }
            Process[] all = null;
            try
            {
                all = Process.GetProcesses();
                if (all != null)
                {
                    for (int i = 0; i < all.Length; i++)
                    {
                        try
                        {
                            string name = all[i].ProcessName;
                            if (!string.IsNullOrEmpty(name) &&
                                name.IndexOf("antigravity", StringComparison.OrdinalIgnoreCase) >= 0)
                            {
                                return true;
                            }
                        }
                        catch
                        {
                            // Ignore exited/inaccessible process
                        }
                    }
                }
            }
            catch
            {
                // Ignore enumeration error
            }
            finally
            {
                if (all != null)
                {
                    for (int i = 0; i < all.Length; i++)
                    {
                        if (all[i] != null)
                        {
                            all[i].Dispose();
                        }
                    }
                }
            }
            return false;
        }

        public static void EnableDpiAwareness()
        {
            try
            {
                // DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2 = -4
                if (SetProcessDpiAwarenessContext(new IntPtr(-4)))
                {
                    return;
                }
            }
            catch
            {
                // Fallback for older Windows 10 / Windows 8.1
            }

            try
            {
                SetProcessDPIAware();
            }
            catch
            {
                // Ignore if unavailable
            }
        }

        public static void ApplyClickThroughStyles(IntPtr hwnd)
        {
            if (hwnd == IntPtr.Zero) return;
            long exStyle = GetWindowLongPtr64(hwnd, GWL_EXSTYLE).ToInt64();
            exStyle |= WS_EX_LAYERED | WS_EX_TRANSPARENT | WS_EX_TOOLWINDOW | WS_EX_NOACTIVATE;
            SetWindowLongPtr64(hwnd, GWL_EXSTYLE, new IntPtr(exStyle));
        }

        public static bool TryGetVisibleWindowRect(IntPtr hwnd, out RECT rect)
        {
            rect = new RECT();
            if (hwnd == IntPtr.Zero) return false;
            try
            {
                int hr = DwmGetWindowAttribute(hwnd, DWMWA_EXTENDED_FRAME_BOUNDS, out rect, Marshal.SizeOf(typeof(RECT)));
                if (hr == 0 && (rect.Right - rect.Left) > 20 && (rect.Bottom - rect.Top) > 20)
                {
                    return true;
                }
            }
            catch
            {
                // Fallback to GetWindowRect
            }

            if (GetWindowRect(hwnd, out rect))
            {
                return (rect.Right - rect.Left) > 20 && (rect.Bottom - rect.Top) > 20;
            }
            return false;
        }

        private static string GetProcessNameSafe(int pid, Dictionary<int, string> cache)
        {
            string cached;
            if (cache != null && cache.TryGetValue(pid, out cached))
            {
                return cached;
            }
            string name = "";
            try
            {
                using (Process proc = Process.GetProcessById(pid))
                {
                    name = proc.ProcessName ?? "";
                }
            }
            catch
            {
                name = "";
            }
            if (cache != null)
            {
                cache[pid] = name;
            }
            return name;
        }

        private static string GetWindowTitleSafe(IntPtr hwnd)
        {
            int len = GetWindowTextLength(hwnd);
            if (len <= 0) return "";
            StringBuilder sb = new StringBuilder(len + 2);
            GetWindowText(hwnd, sb, sb.Capacity);
            return sb.ToString();
        }

        public static bool FindTargetWindow(string customProcessName, int selfPid, out TargetWindowInfo info)
        {
            info = null;
            IntPtr fgHwnd = GetForegroundWindow();
            uint fgPidRaw = 0;
            if (fgHwnd != IntPtr.Zero)
            {
                GetWindowThreadProcessId(fgHwnd, out fgPidRaw);
            }
            int fgPid = (int)fgPidRaw;

            Dictionary<int, string> procCache = new Dictionary<int, string>();
            TargetWindowInfo bestMatch = null;
            long bestArea = 0;
            bool hasCustom = !string.IsNullOrEmpty(customProcessName);

            EnumWindows(delegate(IntPtr hwnd, IntPtr lParam)
            {
                if (!IsWindowVisible(hwnd) || IsIconic(hwnd) || IsWindowCloaked(hwnd))
                {
                    return true;
                }

                uint pidRaw;
                GetWindowThreadProcessId(hwnd, out pidRaw);
                int pid = (int)pidRaw;
                if (pid <= 0 || pid == selfPid)
                {
                    return true;
                }

                string procName = GetProcessNameSafe(pid, procCache);
                string title = GetWindowTitleSafe(hwnd);

                bool matched = false;
                if (hasCustom)
                {
                    matched = string.Equals(procName, customProcessName, StringComparison.OrdinalIgnoreCase);
                }
                else
                {
                    bool procMatch = procName.IndexOf("antigravity", StringComparison.OrdinalIgnoreCase) >= 0;
                    bool titleMatch = title.IndexOf("antigravity", StringComparison.OrdinalIgnoreCase) >= 0;
                    matched = procMatch || titleMatch;
                }

                if (!matched)
                {
                    return true;
                }

                RECT rect;
                if (!TryGetVisibleWindowRect(hwnd, out rect))
                {
                    return true;
                }
                int w = rect.Right - rect.Left;
                int h = rect.Bottom - rect.Top;
                if (w < 220 || h < 160)
                {
                    return true;
                }

                bool isActive = (pid == fgPid);
                long area = (long)w * (long)h;
                TargetWindowInfo candidate = new TargetWindowInfo
                {
                    Hwnd = hwnd,
                    Pid = pid,
                    ProcessName = procName,
                    Title = title,
                    Rect = rect,
                    IsActive = isActive
                };

                if (bestMatch == null)
                {
                    bestMatch = candidate;
                    bestArea = area;
                }
                else if (candidate.Hwnd == fgHwnd)
                {
                    bestMatch = candidate;
                    bestArea = area;
                }
                else if (bestMatch.Hwnd != fgHwnd)
                {
                    if (candidate.IsActive && !bestMatch.IsActive)
                    {
                        bestMatch = candidate;
                        bestArea = area;
                    }
                    else if (candidate.IsActive == bestMatch.IsActive && area > bestArea)
                    {
                        bestMatch = candidate;
                        bestArea = area;
                    }
                }

                if (candidate.Hwnd == fgHwnd)
                {
                    return false;
                }
                return true;
            }, IntPtr.Zero);

            info = bestMatch;
            return info != null;
        }

        public static string GetForegroundProcessName(int selfPid)
        {
            IntPtr fgHwnd = GetForegroundWindow();
            if (fgHwnd == IntPtr.Zero) return "";
            uint pidRaw;
            GetWindowThreadProcessId(fgHwnd, out pidRaw);
            int pid = (int)pidRaw;
            if (pid <= 0 || pid == selfPid) return "";
            return GetProcessNameSafe(pid, null);
        }

        public static bool IsProcessRunning(string processName)
        {
            string target = string.IsNullOrEmpty(processName) ? "Antigravity" : processName;
            try
            {
                Process[] procs = Process.GetProcessesByName(target);
                bool running = procs != null && procs.Length > 0;
                if (procs != null)
                {
                    for (int i = 0; i < procs.Length; i++)
                    {
                        procs[i].Dispose();
                    }
                }
                return running;
            }
            catch
            {
                return false;
            }
        }
    }
}
