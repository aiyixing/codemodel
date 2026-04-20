Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

Add-Type @"
    using System;
    using System.Runtime.InteropServices;
    using System.Text;
    
    public class WindowAndMouseHelper {
        public delegate bool EnumWindowsProc(IntPtr hWnd, IntPtr lParam);
        
        [DllImport("user32.dll")]
        public static extern bool EnumWindows(EnumWindowsProc enumProc, IntPtr lParam);
        
        [DllImport("user32.dll")]
        public static extern IntPtr GetForegroundWindow();
        
        [DllImport("user32.dll")]
        public static extern int GetWindowText(IntPtr hWnd, StringBuilder text, int count);
        
        [DllImport("user32.dll")]
        public static extern int GetWindowTextLength(IntPtr hWnd);
        
        [DllImport("user32.dll")]
        public static extern bool IsWindowVisible(IntPtr hWnd);
        
        [DllImport("user32.dll")]
        public static extern bool GetWindowRect(IntPtr hWnd, out RECT lpRect);
        
        [DllImport("user32.dll")]
        public static extern bool SetForegroundWindow(IntPtr hWnd);
        
        [DllImport("user32.dll")]
        public static extern bool SetCursorPos(int X, int Y);
        
        [DllImport("user32.dll")]
        public static extern void mouse_event(uint dwFlags, int dx, int dy, uint cButtons, uint dwExtraInfo);
        
        [DllImport("user32.dll")]
        public static extern int SendMessage(IntPtr hWnd, uint Msg, IntPtr wParam, IntPtr lParam);
        
        public const uint MOUSEEVENTF_LEFTDOWN = 0x0002;
        public const uint MOUSEEVENTF_LEFTUP = 0x0004;
        public const uint WM_SYSCOMMAND = 0x0112;
        public const uint SC_MINIMIZE = 0xF020;
        public const uint SC_MAXIMIZE = 0xF030;
        public const uint SC_CLOSE = 0xF060;
        public const uint SC_RESTORE = 0xF120;
        
        [StructLayout(LayoutKind.Sequential)]
        public struct RECT {
            public int Left;
            public int Top;
            public int Right;
            public int Bottom;
        }
        
        public static IntPtr FindWindowByTitleContains(string titlePart) {
            IntPtr foundWnd = IntPtr.Zero;
            
            EnumWindows((hWnd, lParam) => {
                if (IsWindowVisible(hWnd)) {
                    int length = GetWindowTextLength(hWnd);
                    if (length > 0) {
                        StringBuilder sb = new StringBuilder(length + 1);
                        GetWindowText(hWnd, sb, sb.Capacity);
                        string title = sb.ToString();
                        
                        if (title.IndexOf(titlePart, StringComparison.OrdinalIgnoreCase) >= 0) {
                            foundWnd = hWnd;
                            return false;
                        }
                    }
                }
                return true;
            }, IntPtr.Zero);
            
            return foundWnd;
        }
        
        public static void ClickAtPosition(int screenX, int screenY) {
            SetCursorPos(screenX, screenY);
            System.Threading.Thread.Sleep(100);
            mouse_event(MOUSEEVENTF_LEFTDOWN, 0, 0, 0, 0);
            System.Threading.Thread.Sleep(50);
            mouse_event(MOUSEEVENTF_LEFTUP, 0, 0, 0, 0);
        }
        
        public static void MinimizeWindow(IntPtr hWnd) {
            SendMessage(hWnd, WM_SYSCOMMAND, (IntPtr)SC_MINIMIZE, IntPtr.Zero);
        }
        
        public static void MaximizeWindow(IntPtr hWnd) {
            SendMessage(hWnd, WM_SYSCOMMAND, (IntPtr)SC_MAXIMIZE, IntPtr.Zero);
        }
        
        public static void RestoreWindow(IntPtr hWnd) {
            SendMessage(hWnd, WM_SYSCOMMAND, (IntPtr)SC_RESTORE, IntPtr.Zero);
        }
        
        public static void CloseWindow(IntPtr hWnd) {
            SendMessage(hWnd, WM_SYSCOMMAND, (IntPtr)SC_CLOSE, IntPtr.Zero);
        }
    }
"@

$windowTitlePart = "Trae CN"

Write-Host "=== Window Button Click Test Script ===" -ForegroundColor Cyan
Write-Host ""

Write-Host "Step 1: Looking for window containing: $windowTitlePart" -ForegroundColor Yellow

$hWnd = [WindowAndMouseHelper]::FindWindowByTitleContains($windowTitlePart)

if ($hWnd -eq [IntPtr]::Zero) {
    Write-Host "Window not found containing: $windowTitlePart" -ForegroundColor Red
    Write-Host "Using foreground window instead..." -ForegroundColor Yellow
    $hWnd = [WindowAndMouseHelper]::GetForegroundWindow()
} else {
    Write-Host "Window found! Bringing to foreground..." -ForegroundColor Green
    [WindowAndMouseHelper]::SetForegroundWindow($hWnd) | Out-Null
    Start-Sleep -Milliseconds 500
}

$rect = New-Object WindowAndMouseHelper+RECT
[WindowAndMouseHelper]::GetWindowRect($hWnd, [ref]$rect) | Out-Null

$windowLeft = $rect.Left
$windowTop = $rect.Top
$windowWidth = $rect.Right - $rect.Left
$windowHeight = $rect.Bottom - $rect.Top

$buttonWidth = 46
$buttonHeight = 32

$closeButtonX_Relative = $windowWidth - $buttonWidth
$zoomButtonX_Relative = $closeButtonX_Relative - $buttonWidth
$minimizeButtonX_Relative = $zoomButtonX_Relative - $buttonWidth

$closeButtonX_Screen = $windowLeft + $closeButtonX_Relative + [Math]::Floor($buttonWidth / 2)
$zoomButtonX_Screen = $windowLeft + $zoomButtonX_Relative + [Math]::Floor($buttonWidth / 2)
$minimizeButtonX_Screen = $windowLeft + $minimizeButtonX_Relative + [Math]::Floor($buttonWidth / 2)
$buttonY_Screen = $windowTop + [Math]::Floor($buttonHeight / 2)

Write-Host ""
Write-Host "=== Available Click Functions ===" -ForegroundColor Cyan
Write-Host ""
Write-Host "Choose an action to perform:" -ForegroundColor Yellow
Write-Host ""
Write-Host "1. Click Minimize Button (实际鼠标点击)" -ForegroundColor Blue
Write-Host "   Screen Position: X=$minimizeButtonX_Screen, Y=$buttonY_Screen"
Write-Host ""
Write-Host "2. Click Minimize Button (使用窗口消息，更安全)" -ForegroundColor Blue
Write-Host "   Using: [WindowAndMouseHelper]::MinimizeWindow(`$hWnd)"
Write-Host ""
Write-Host "3. Click Zoom/Maximize Button (实际鼠标点击)" -ForegroundColor Red
Write-Host "   Screen Position: X=$zoomButtonX_Screen, Y=$buttonY_Screen"
Write-Host ""
Write-Host "4. Click Maximize Button (使用窗口消息，更安全)" -ForegroundColor Red
Write-Host "   Using: [WindowAndMouseHelper]::MaximizeWindow(`$hWnd)"
Write-Host ""
Write-Host "5. Click Restore Button (使用窗口消息，更安全)" -ForegroundColor Red
Write-Host "   Using: [WindowAndMouseHelper]::RestoreWindow(`$hWnd)"
Write-Host ""
Write-Host "6. Click Close Button (实际鼠标点击)" -ForegroundColor Green
Write-Host "   Screen Position: X=$closeButtonX_Screen, Y=$buttonY_Screen"
Write-Host ""
Write-Host "7. Click Close Button (使用窗口消息，更安全)" -ForegroundColor Green
Write-Host "   Using: [WindowAndMouseHelper]::CloseWindow(`$hWnd)"
Write-Host ""
Write-Host "8. Exit (不执行任何操作)" -ForegroundColor Gray
Write-Host ""

$choice = Read-Host "Please enter your choice (1-8)"

switch ($choice) {
    "1" {
        Write-Host ""
        Write-Host "Performing: Click Minimize Button (实际鼠标点击)" -ForegroundColor Blue
        Write-Host "Moving cursor to: X=$minimizeButtonX_Screen, Y=$buttonY_Screen"
        [WindowAndMouseHelper]::ClickAtPosition($minimizeButtonX_Screen, $buttonY_Screen)
        Write-Host "Click completed!" -ForegroundColor Green
    }
    "2" {
        Write-Host ""
        Write-Host "Performing: Minimize Window (使用窗口消息)" -ForegroundColor Blue
        [WindowAndMouseHelper]::MinimizeWindow($hWnd)
        Write-Host "Window minimized!" -ForegroundColor Green
    }
    "3" {
        Write-Host ""
        Write-Host "Performing: Click Zoom/Maximize Button (实际鼠标点击)" -ForegroundColor Red
        Write-Host "Moving cursor to: X=$zoomButtonX_Screen, Y=$buttonY_Screen"
        [WindowAndMouseHelper]::ClickAtPosition($zoomButtonX_Screen, $buttonY_Screen)
        Write-Host "Click completed!" -ForegroundColor Green
    }
    "4" {
        Write-Host ""
        Write-Host "Performing: Maximize Window (使用窗口消息)" -ForegroundColor Red
        [WindowAndMouseHelper]::MaximizeWindow($hWnd)
        Write-Host "Window maximized!" -ForegroundColor Green
    }
    "5" {
        Write-Host ""
        Write-Host "Performing: Restore Window (使用窗口消息)" -ForegroundColor Red
        [WindowAndMouseHelper]::RestoreWindow($hWnd)
        Write-Host "Window restored!" -ForegroundColor Green
    }
    "6" {
        Write-Host ""
        Write-Host "WARNING: This will close the window!" -ForegroundColor Yellow
        $confirm = Read-Host "Are you sure? (y/n)"
        if ($confirm -eq "y" -or $confirm -eq "Y") {
            Write-Host "Performing: Click Close Button (实际鼠标点击)" -ForegroundColor Green
            Write-Host "Moving cursor to: X=$closeButtonX_Screen, Y=$buttonY_Screen"
            [WindowAndMouseHelper]::ClickAtPosition($closeButtonX_Screen, $buttonY_Screen)
            Write-Host "Click completed!" -ForegroundColor Green
        } else {
            Write-Host "Operation cancelled." -ForegroundColor Gray
        }
    }
    "7" {
        Write-Host ""
        Write-Host "WARNING: This will close the window!" -ForegroundColor Yellow
        $confirm = Read-Host "Are you sure? (y/n)"
        if ($confirm -eq "y" -or $confirm -eq "Y") {
            Write-Host "Performing: Close Window (使用窗口消息)" -ForegroundColor Green
            [WindowAndMouseHelper]::CloseWindow($hWnd)
            Write-Host "Window closed!" -ForegroundColor Green
        } else {
            Write-Host "Operation cancelled." -ForegroundColor Gray
        }
    }
    "8" {
        Write-Host ""
        Write-Host "Exiting without performing any action." -ForegroundColor Gray
    }
    default {
        Write-Host ""
        Write-Host "Invalid choice. Exiting." -ForegroundColor Red
    }
}

Write-Host ""
Write-Host "=== Test Script Completed ===" -ForegroundColor Cyan
