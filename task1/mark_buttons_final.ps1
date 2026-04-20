Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

Add-Type @"
    using System;
    using System.Runtime.InteropServices;
    using System.Text;
    
    public class WindowHelper {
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
        public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);
        
        [DllImport("user32.dll")]
        public static extern bool IsIconic(IntPtr hWnd);
        
        public const int SW_SHOW = 5;
        public const int SW_RESTORE = 9;
        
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
    }
"@

$windowTitlePart = "Trae CN"
$outputPath = "C:\project\autoit\codemodel\task1\buttons_marked_final.png"

Write-Host "=== Final Window Button Marking Script ===" -ForegroundColor Cyan
Write-Host ""

Write-Host "Step 1: Looking for window containing: $windowTitlePart" -ForegroundColor Yellow

$hWnd = [WindowHelper]::FindWindowByTitleContains($windowTitlePart)

if ($hWnd -eq [IntPtr]::Zero) {
    Write-Host "Window not found containing: $windowTitlePart" -ForegroundColor Red
    Write-Host "Using foreground window instead..." -ForegroundColor Yellow
    $hWnd = [WindowHelper]::GetForegroundWindow()
} else {
    Write-Host "Window found!" -ForegroundColor Green
    
    if ([WindowHelper]::IsIconic($hWnd)) {
        Write-Host "Window is minimized. Restoring it..." -ForegroundColor Yellow
        [WindowHelper]::ShowWindow($hWnd, [WindowHelper]::SW_RESTORE) | Out-Null
        Start-Sleep -Milliseconds 300
    }
    
    Write-Host "Bringing to foreground..." -ForegroundColor Yellow
    [WindowHelper]::ShowWindow($hWnd, [WindowHelper]::SW_SHOW) | Out-Null
    [WindowHelper]::SetForegroundWindow($hWnd) | Out-Null
    Start-Sleep -Milliseconds 500
}

$rect = New-Object WindowHelper+RECT
$success = [WindowHelper]::GetWindowRect($hWnd, [ref]$rect)

Write-Host ""
Write-Host "GetWindowRect success: $success" -ForegroundColor Cyan

$windowLeft = $rect.Left
$windowTop = $rect.Top
$windowWidth = $rect.Right - $rect.Left
$windowHeight = $rect.Bottom - $rect.Top

Write-Host ""
Write-Host "Window Information (from GetWindowRect):" -ForegroundColor Cyan
Write-Host "  Position: Left=$windowLeft, Top=$windowTop"
Write-Host "  Size: Width=$windowWidth, Height=$windowHeight"
Write-Host ""

if ($windowWidth -le 0 -or $windowHeight -le 0 -or $windowLeft -eq 0 -and $windowTop -eq 0 -and $windowWidth -eq 0 -and $windowHeight -eq 0) {
    Write-Host "Warning: Window size/position is invalid." -ForegroundColor Yellow
    Write-Host "Trying to get from primary screen bounds..." -ForegroundColor Yellow
    
    $screen = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
    $windowLeft = $screen.Left
    $windowTop = $screen.Top
    $windowWidth = $screen.Width
    $windowHeight = $screen.Height
    
    Write-Host "  Using screen bounds: Left=$windowLeft, Top=$windowTop, Width=$windowWidth, Height=$windowHeight"
}

$buttonWidth = 46
$buttonHeight = 32

$closeButtonX = $windowWidth - $buttonWidth
$zoomButtonX = $closeButtonX - $buttonWidth
$minimizeButtonX = $zoomButtonX - $buttonWidth
$buttonY = 0

Write-Host ""
Write-Host "Step 2: Calculating button positions..." -ForegroundColor Yellow
Write-Host ""
Write-Host "=== Button Positions (Relative to Window) ===" -ForegroundColor Cyan
Write-Host ""
Write-Host "1. Minimize Button (从右数第3个) - 🔵 Blue:" -ForegroundColor Blue
Write-Host "   X=$minimizeButtonX, Y=$buttonY, Size: $buttonWidth x $buttonHeight"
Write-Host ""
Write-Host "2. Zoom/Maximize Button (从右数第2个) - 🔴 Red:" -ForegroundColor Red
Write-Host "   X=$zoomButtonX, Y=$buttonY, Size: $buttonWidth x $buttonHeight"
Write-Host ""
Write-Host "3. Close Button (从右数第1个) - 🟢 Green:" -ForegroundColor Green
Write-Host "   X=$closeButtonX, Y=$buttonY, Size: $buttonWidth x $buttonHeight"
Write-Host ""

Write-Host "Step 3: Capturing window screenshot using CopyFromScreen..." -ForegroundColor Yellow

try {
    $bitmap = New-Object System.Drawing.Bitmap $windowWidth, $windowHeight
    $graphics = [System.Drawing.Graphics]::FromImage($bitmap)

    Write-Host "  Copying from screen: Left=$windowLeft, Top=$windowTop, Width=$windowWidth, Height=$windowHeight" -ForegroundColor Cyan
    $graphics.CopyFromScreen($windowLeft, $windowTop, 0, 0, $bitmap.Size)

    Write-Host "Step 4: Marking buttons with boxes and dots..." -ForegroundColor Yellow

    $redPen = [System.Drawing.Pen]::new([System.Drawing.Color]::Red, 3)
    $bluePen = [System.Drawing.Pen]::new([System.Drawing.Color]::Blue, 3)
    $greenPen = [System.Drawing.Pen]::new([System.Drawing.Color]::Green, 3)

    $redBrush = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::Red)
    $blueBrush = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::Blue)
    $greenBrush = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::Green)

    $dotSize = 10

    if ($minimizeButtonX -ge 0 -and $minimizeButtonX -lt $windowWidth) {
        $graphics.DrawRectangle($bluePen, $minimizeButtonX, $buttonY, $buttonWidth, $buttonHeight)
        $minimizeDotX = $minimizeButtonX + [Math]::Floor($buttonWidth / 2) - [Math]::Floor($dotSize / 2)
        $minimizeDotY = $buttonY + [Math]::Floor($buttonHeight / 2) - [Math]::Floor($dotSize / 2)
        $graphics.FillEllipse($blueBrush, $minimizeDotX, $minimizeDotY, $dotSize, $dotSize)
        Write-Host "  Marked Minimize Button (Blue Box + Blue Dot)" -ForegroundColor Blue
    }

    if ($zoomButtonX -ge 0 -and $zoomButtonX -lt $windowWidth) {
        $graphics.DrawRectangle($redPen, $zoomButtonX, $buttonY, $buttonWidth, $buttonHeight)
        $zoomDotX = $zoomButtonX + [Math]::Floor($buttonWidth / 2) - [Math]::Floor($dotSize / 2)
        $zoomDotY = $buttonY + [Math]::Floor($buttonHeight / 2) - [Math]::Floor($dotSize / 2)
        $graphics.FillEllipse($redBrush, $zoomDotX, $zoomDotY, $dotSize, $dotSize)
        Write-Host "  Marked Zoom Button (Red Box + Red Dot)" -ForegroundColor Red
    }

    if ($closeButtonX -ge 0 -and $closeButtonX -lt $windowWidth) {
        $graphics.DrawRectangle($greenPen, $closeButtonX, $buttonY, $buttonWidth, $buttonHeight)
        $closeDotX = $closeButtonX + [Math]::Floor($buttonWidth / 2) - [Math]::Floor($dotSize / 2)
        $closeDotY = $buttonY + [Math]::Floor($buttonHeight / 2) - [Math]::Floor($dotSize / 2)
        $graphics.FillEllipse($greenBrush, $closeDotX, $closeDotY, $dotSize, $dotSize)
        Write-Host "  Marked Close Button (Green Box + Green Dot)" -ForegroundColor Green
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

    Write-Host ""
    Write-Host "=== Marked Screenshot Saved ===" -ForegroundColor Green
    Write-Host "Path: $outputPath"
} catch {
    Write-Host "Error: $_" -ForegroundColor Red
}

Write-Host ""
Write-Host "=== Final Button Marking Summary ===" -ForegroundColor Cyan
Write-Host ""
Write-Host "从右到左的按钮顺序 (Right to Left):" -ForegroundColor Yellow
Write-Host ""
Write-Host "第1个 (Rightmost) - 🟢 关闭按钮 (Close):" -ForegroundColor Green
Write-Host "  蓝色方框标记边界，蓝色圆点标记点击位置（按钮中心）"
Write-Host "  位置: X=$closeButtonX, Y=$buttonY"
Write-Host ""
Write-Host "第2个 - 🔴 放大按钮 (Zoom/Maximize):" -ForegroundColor Red
Write-Host "  红色方框标记边界，红色圆点标记点击位置（按钮中心）"
Write-Host "  位置: X=$zoomButtonX, Y=$buttonY"
Write-Host "  ⚠️ 这是您要找的放大按钮！"
Write-Host ""
Write-Host "第3个 (Leftmost) - 🔵 最小化按钮 (Minimize):" -ForegroundColor Blue
Write-Host "  绿色方框标记边界，绿色圆点标记点击位置（按钮中心）"
Write-Host "  位置: X=$minimizeButtonX, Y=$buttonY"
Write-Host ""
Write-Host "=== Task Completed ===" -ForegroundColor Green
