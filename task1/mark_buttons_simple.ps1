Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

Add-Type @"
    using System;
    using System.Runtime.InteropServices;
    using System.Text;
    using System.Drawing;
    using System.Drawing.Imaging;
    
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
        
        public const int SW_SHOW = 5;
        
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
$outputPath = "C:\project\autoit\codemodel\task1\buttons_marked.png"

Write-Host "=== Window Button Marking Script ===" -ForegroundColor Cyan
Write-Host ""

Write-Host "Step 1: Looking for window containing: $windowTitlePart" -ForegroundColor Yellow

$hWnd = [WindowHelper]::FindWindowByTitleContains($windowTitlePart)

if ($hWnd -eq [IntPtr]::Zero) {
    Write-Host "Window not found containing: $windowTitlePart" -ForegroundColor Red
    Write-Host "Using foreground window instead..." -ForegroundColor Yellow
    $hWnd = [WindowHelper]::GetForegroundWindow()
} else {
    Write-Host "Window found! Bringing to foreground..." -ForegroundColor Green
    [WindowHelper]::ShowWindow($hWnd, [WindowHelper]::SW_SHOW) | Out-Null
    [WindowHelper]::SetForegroundWindow($hWnd) | Out-Null
    Start-Sleep -Milliseconds 500
}

$rect = New-Object WindowHelper+RECT
[WindowHelper]::GetWindowRect($hWnd, [ref]$rect) | Out-Null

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
}

$buttonWidth = 46
$buttonHeight = 32

$closeButtonX = $windowWidth - $buttonWidth
$zoomButtonX = $closeButtonX - $buttonWidth
$minimizeButtonX = $zoomButtonX - $buttonWidth
$buttonY = 0

Write-Host "Step 2: Calculating button positions..." -ForegroundColor Yellow
Write-Host ""
Write-Host "=== Button Positions (Relative to Window) ===" -ForegroundColor Cyan
Write-Host ""
Write-Host "1. Minimize Button (从右数第3个):" -ForegroundColor Blue
Write-Host "   Position: X=$minimizeButtonX, Y=$buttonY"
Write-Host "   Size: $buttonWidth x $buttonHeight"
Write-Host ""
Write-Host "2. Zoom/Maximize Button (从右数第2个):" -ForegroundColor Red
Write-Host "   Position: X=$zoomButtonX, Y=$buttonY"
Write-Host "   Size: $buttonWidth x $buttonHeight"
Write-Host ""
Write-Host "3. Close Button (从右数第1个):" -ForegroundColor Green
Write-Host "   Position: X=$closeButtonX, Y=$buttonY"
Write-Host "   Size: $buttonWidth x $buttonHeight"
Write-Host ""

Write-Host "Step 3: Capturing window screenshot using CopyFromScreen..." -ForegroundColor Yellow

$bitmap = New-Object System.Drawing.Bitmap $windowWidth, $windowHeight
$graphics = [System.Drawing.Graphics]::FromImage($bitmap)

$graphics.CopyFromScreen($windowLeft, $windowTop, 0, 0, $bitmap.Size)

Write-Host "Step 4: Marking buttons with boxes and dots..." -ForegroundColor Yellow

$redPen = [System.Drawing.Pen]::new([System.Drawing.Color]::Red, 3)
$bluePen = [System.Drawing.Pen]::new([System.Drawing.Color]::Blue, 3)
$greenPen = [System.Drawing.Pen]::new([System.Drawing.Color]::Green, 3)

$redBrush = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::Red)
$blueBrush = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::Blue)
$greenBrush = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::Green)

$dotSize = 8

$graphics.DrawRectangle($bluePen, $minimizeButtonX, $buttonY, $buttonWidth, $buttonHeight)
$minimizeDotX = $minimizeButtonX + [Math]::Floor($buttonWidth / 2) - [Math]::Floor($dotSize / 2)
$minimizeDotY = $buttonY + [Math]::Floor($buttonHeight / 2) - [Math]::Floor($dotSize / 2)
$graphics.FillEllipse($blueBrush, $minimizeDotX, $minimizeDotY, $dotSize, $dotSize)

$graphics.DrawRectangle($redPen, $zoomButtonX, $buttonY, $buttonWidth, $buttonHeight)
$zoomDotX = $zoomButtonX + [Math]::Floor($buttonWidth / 2) - [Math]::Floor($dotSize / 2)
$zoomDotY = $buttonY + [Math]::Floor($buttonHeight / 2) - [Math]::Floor($dotSize / 2)
$graphics.FillEllipse($redBrush, $zoomDotX, $zoomDotY, $dotSize, $dotSize)

$graphics.DrawRectangle($greenPen, $closeButtonX, $buttonY, $buttonWidth, $buttonHeight)
$closeDotX = $closeButtonX + [Math]::Floor($buttonWidth / 2) - [Math]::Floor($dotSize / 2)
$closeDotY = $buttonY + [Math]::Floor($buttonHeight / 2) - [Math]::Floor($dotSize / 2)
$graphics.FillEllipse($greenBrush, $closeDotX, $closeDotY, $dotSize, $dotSize)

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
Write-Host ""
Write-Host "=== Marking Legend ===" -ForegroundColor Cyan
Write-Host ""
Write-Host "🔵 Blue Box + Blue Dot = Minimize Button (从右数第3个)" -ForegroundColor Blue
Write-Host "   - Position: X=$minimizeButtonX, Y=$buttonY"
Write-Host "   - Click point: Center of blue dot"
Write-Host ""
Write-Host "🔴 Red Box + Red Dot = Zoom/Maximize Button (从右数第2个)" -ForegroundColor Red
Write-Host "   - Position: X=$zoomButtonX, Y=$buttonY"
Write-Host "   - Click point: Center of red dot"
Write-Host ""
Write-Host "🟢 Green Box + Green Dot = Close Button (从右数第1个)" -ForegroundColor Green
Write-Host "   - Position: X=$closeButtonX, Y=$buttonY"
Write-Host "   - Click point: Center of green dot"
Write-Host ""
Write-Host "=== Task Completed ===" -ForegroundColor Green
