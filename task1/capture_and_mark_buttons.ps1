Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

Add-Type @"
    using System;
    using System.Runtime.InteropServices;
    using System.Text;
    using System.Drawing;
    using System.Drawing.Imaging;
    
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
        public static extern bool GetClientRect(IntPtr hWnd, out RECT lpRect);
        
        [DllImport("user32.dll")]
        public static extern bool ClientToScreen(IntPtr hWnd, ref POINT lpPoint);
        
        [DllImport("user32.dll")]
        public static extern bool SetForegroundWindow(IntPtr hWnd);
        
        [DllImport("user32.dll")]
        public static extern bool SetCursorPos(int X, int Y);
        
        [DllImport("user32.dll")]
        public static extern void mouse_event(uint dwFlags, int dx, int dy, uint cButtons, uint dwExtraInfo);
        
        [DllImport("user32.dll")]
        public static extern int SendMessage(IntPtr hWnd, uint Msg, IntPtr wParam, IntPtr lParam);
        
        [DllImport("user32.dll")]
        public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);
        
        public const uint MOUSEEVENTF_LEFTDOWN = 0x0002;
        public const uint MOUSEEVENTF_LEFTUP = 0x0004;
        public const uint WM_SYSCOMMAND = 0x0112;
        public const uint SC_MINIMIZE = 0xF020;
        public const uint SC_MAXIMIZE = 0xF030;
        public const uint SC_CLOSE = 0xF060;
        public const uint SC_RESTORE = 0xF120;
        
        public const int SW_MINIMIZE = 6;
        public const int SW_MAXIMIZE = 3;
        public const int SW_RESTORE = 9;
        public const int SW_SHOW = 5;
        
        [StructLayout(LayoutKind.Sequential)]
        public struct RECT {
            public int Left;
            public int Top;
            public int Right;
            public int Bottom;
        }
        
        [StructLayout(LayoutKind.Sequential)]
        public struct POINT {
            public int X;
            public int Y;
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
$outputPath = "C:\project\autoit\codemodel\task1\window_screenshot_marked.png"

Write-Host "=== Window Capture and Button Marking Script ===" -ForegroundColor Cyan
Write-Host ""

Write-Host "Step 1: Looking for window containing: $windowTitlePart" -ForegroundColor Yellow

$hWnd = [WindowAndMouseHelper]::FindWindowByTitleContains($windowTitlePart)

if ($hWnd -eq [IntPtr]::Zero) {
    Write-Host "Window not found containing: $windowTitlePart" -ForegroundColor Red
    Write-Host "Using foreground window instead..." -ForegroundColor Yellow
    $hWnd = [WindowAndMouseHelper]::GetForegroundWindow()
} else {
    Write-Host "Window found! Bringing to foreground..." -ForegroundColor Green
    [WindowAndMouseHelper]::ShowWindow($hWnd, [WindowAndMouseHelper]::SW_SHOW) | Out-Null
    [WindowAndMouseHelper]::SetForegroundWindow($hWnd) | Out-Null
    Start-Sleep -Milliseconds 500
}

$rect = New-Object WindowAndMouseHelper+RECT
$success = [WindowAndMouseHelper]::GetWindowRect($hWnd, [ref]$rect)

if (-not $success) {
    Write-Host "GetWindowRect failed! Trying alternative method..." -ForegroundColor Red
}

$windowLeft = $rect.Left
$windowTop = $rect.Top
$windowWidth = $rect.Right - $rect.Left
$windowHeight = $rect.Bottom - $rect.Top

Write-Host ""
Write-Host "Window Information:" -ForegroundColor Cyan
Write-Host "  Position: Left=$windowLeft, Top=$windowTop"
Write-Host "  Size: Width=$windowWidth, Height=$windowHeight"
Write-Host ""

if ($windowWidth -le 0 -or $windowHeight -le 0) {
    Write-Host "Warning: Window size is invalid. Using screen size as fallback." -ForegroundColor Yellow
    $screen = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
    $windowLeft = $screen.Left
    $windowTop = $screen.Top
    $windowWidth = $screen.Width
    $windowHeight = $screen.Height
    Write-Host "  Fallback Position: Left=$windowLeft, Top=$windowTop"
    Write-Host "  Fallback Size: Width=$windowWidth, Height=$windowHeight"
}

Write-Host "Step 2: Calculating button positions..." -ForegroundColor Yellow

$buttonWidth = 46
$buttonHeight = 32

$closeButtonX_Relative = $windowWidth - $buttonWidth
$zoomButtonX_Relative = $closeButtonX_Relative - $buttonWidth
$minimizeButtonX_Relative = $zoomButtonX_Relative - $buttonWidth
$buttonY_Relative = 0

$closeButtonX_Screen = $windowLeft + $closeButtonX_Relative + [Math]::Floor($buttonWidth / 2)
$zoomButtonX_Screen = $windowLeft + $zoomButtonX_Relative + [Math]::Floor($buttonWidth / 2)
$minimizeButtonX_Screen = $windowLeft + $minimizeButtonX_Relative + [Math]::Floor($buttonWidth / 2)
$buttonY_Screen = $windowTop + [Math]::Floor($buttonHeight / 2)

Write-Host ""
Write-Host "=== Button Positions (Relative to Window) ===" -ForegroundColor Cyan
Write-Host ""
Write-Host "1. Minimize Button (从右数第3个):" -ForegroundColor Blue
Write-Host "   Relative: X=$minimizeButtonX_Relative, Y=$buttonY_Relative"
Write-Host "   Size: $buttonWidth x $buttonHeight"
Write-Host "   Click Position (Screen): X=$minimizeButtonX_Screen, Y=$buttonY_Screen"
Write-Host ""
Write-Host "2. Zoom/Maximize Button (从右数第2个):" -ForegroundColor Red
Write-Host "   Relative: X=$zoomButtonX_Relative, Y=$buttonY_Relative"
Write-Host "   Size: $buttonWidth x $buttonHeight"
Write-Host "   Click Position (Screen): X=$zoomButtonX_Screen, Y=$buttonY_Screen"
Write-Host ""
Write-Host "3. Close Button (从右数第1个):" -ForegroundColor Green
Write-Host "   Relative: X=$closeButtonX_Relative, Y=$buttonY_Relative"
Write-Host "   Size: $buttonWidth x $buttonHeight"
Write-Host "   Click Position (Screen): X=$closeButtonX_Screen, Y=$buttonY_Screen"
Write-Host ""

Write-Host "Step 3: Capturing window screenshot using CopyFromScreen..." -ForegroundColor Yellow

try {
    $bitmap = New-Object System.Drawing.Bitmap $windowWidth, $windowHeight
    $graphics = [System.Drawing.Graphics]::FromImage($bitmap)

    $graphics.CopyFromScreen($windowLeft, $windowTop, 0, 0, $bitmap.Size)

    Write-Host "Step 4: Marking buttons on screenshot..." -ForegroundColor Yellow

    $redPen = [System.Drawing.Pen]::new([System.Drawing.Color]::Red, 2)
    $bluePen = [System.Drawing.Pen]::new([System.Drawing.Color]::Blue, 2)
    $greenPen = [System.Drawing.Pen]::new([System.Drawing.Color]::Green, 2)

    $redBrush = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::Red)
    $blueBrush = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::Blue)
    $greenBrush = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::Green)

    $font = [System.Drawing.Font]::new("Arial", 10, [System.Drawing.FontStyle]::Bold)

    if ($minimizeButtonX_Relative -ge 0 -and $minimizeButtonX_Relative -lt $windowWidth) {
        $graphics.DrawRectangle($bluePen, $minimizeButtonX_Relative, $buttonY_Relative, $buttonWidth, $buttonHeight)
        $graphics.DrawString("1.Minimize", $font, $blueBrush, $minimizeButtonX_Relative, $buttonY_Relative + $buttonHeight + 2)

        $clickDotSize = 6
        $minimizeClickX = $minimizeButtonX_Relative + [Math]::Floor($buttonWidth / 2) - [Math]::Floor($clickDotSize / 2)
        $minimizeClickY = $buttonY_Relative + [Math]::Floor($buttonHeight / 2) - [Math]::Floor($clickDotSize / 2)
        $graphics.FillEllipse($blueBrush, $minimizeClickX, $minimizeClickY, $clickDotSize, $clickDotSize)
        $graphics.DrawString("Click", $font, $blueBrush, $minimizeClickX - 15, $minimizeClickY - 20)
    }

    if ($zoomButtonX_Relative -ge 0 -and $zoomButtonX_Relative -lt $windowWidth) {
        $graphics.DrawRectangle($redPen, $zoomButtonX_Relative, $buttonY_Relative, $buttonWidth, $buttonHeight)
        $graphics.DrawString("2.Zoom", $font, $redBrush, $zoomButtonX_Relative, $buttonY_Relative + $buttonHeight + 2)

        $zoomClickX = $zoomButtonX_Relative + [Math]::Floor($buttonWidth / 2) - [Math]::Floor($clickDotSize / 2)
        $zoomClickY = $buttonY_Relative + [Math]::Floor($buttonHeight / 2) - [Math]::Floor($clickDotSize / 2)
        $graphics.FillEllipse($redBrush, $zoomClickX, $zoomClickY, $clickDotSize, $clickDotSize)
        $graphics.DrawString("Click", $font, $redBrush, $zoomClickX - 15, $zoomClickY - 20)
    }

    if ($closeButtonX_Relative -ge 0 -and $closeButtonX_Relative -lt $windowWidth) {
        $graphics.DrawRectangle($greenPen, $closeButtonX_Relative, $buttonY_Relative, $buttonWidth, $buttonHeight)
        $graphics.DrawString("3.Close", $font, $greenBrush, $closeButtonX_Relative - 5, $buttonY_Relative + $buttonHeight + 2)

        $closeClickX = $closeButtonX_Relative + [Math]::Floor($buttonWidth / 2) - [Math]::Floor($clickDotSize / 2)
        $closeClickY = $buttonY_Relative + [Math]::Floor($buttonHeight / 2) - [Math]::Floor($clickDotSize / 2)
        $graphics.FillEllipse($greenBrush, $closeClickX, $closeClickY, $clickDotSize, $clickDotSize)
        $graphics.DrawString("Click", $font, $greenBrush, $closeClickX - 15, $closeClickY - 20)
    }

    $bitmap.Save($outputPath, [System.Drawing.Imaging.ImageFormat]::Png)
    $graphics.Dispose()
    $bitmap.Dispose()
    $redPen.Dispose()
    $bluePen.Dispose()
    $greenPen.Dispose()
    $redBrush.Dispose()
    $blueBrush.Dispose()
    $greenBrush.Dispose()
    $font.Dispose()

    Write-Host ""
    Write-Host "=== Marked Screenshot Saved ===" -ForegroundColor Green
    Write-Host "Path: $outputPath"
} catch {
    Write-Host "Error during screenshot: $_" -ForegroundColor Red
}

Write-Host ""
Write-Host "=== Click Functions Available ===" -ForegroundColor Cyan
Write-Host ""
Write-Host "To click these buttons programmatically:" -ForegroundColor Yellow
Write-Host ""
Write-Host "1. Click Minimize Button:" -ForegroundColor Blue
Write-Host "   [WindowAndMouseHelper]::ClickAtPosition($minimizeButtonX_Screen, $buttonY_Screen)"
Write-Host "   OR use window message: [WindowAndMouseHelper]::MinimizeWindow(`$hWnd)"
Write-Host ""
Write-Host "2. Click Zoom/Maximize Button:" -ForegroundColor Red
Write-Host "   [WindowAndMouseHelper]::ClickAtPosition($zoomButtonX_Screen, $buttonY_Screen)"
Write-Host "   OR use window message: [WindowAndMouseHelper]::MaximizeWindow(`$hWnd) or [WindowAndMouseHelper]::RestoreWindow(`$hWnd)"
Write-Host ""
Write-Host "3. Click Close Button:" -ForegroundColor Green
Write-Host "   [WindowAndMouseHelper]::ClickAtPosition($closeButtonX_Screen, $buttonY_Screen)"
Write-Host "   OR use window message: [WindowAndMouseHelper]::CloseWindow(`$hWnd)"
Write-Host ""
Write-Host "=== Task Completed ===" -ForegroundColor Green
