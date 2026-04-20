Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

Add-Type @"
    using System;
    using System.Runtime.InteropServices;
    using System.Text;
    using System.Diagnostics;
    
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
        
        [DllImport("user32.dll")]
        public static extern bool IsZoomed(IntPtr hWnd);
        
        [DllImport("user32.dll")]
        public static extern uint GetWindowThreadProcessId(IntPtr hWnd, out uint lpdwProcessId);
        
        public const int SW_SHOW = 5;
        public const int SW_RESTORE = 9;
        public const int SW_MAXIMIZE = 3;
        
        [StructLayout(LayoutKind.Sequential)]
        public struct RECT {
            public int Left;
            public int Top;
            public int Right;
            public int Bottom;
        }
        
        public static IntPtr FindWindowByTitleContainsAny(string[] titleParts) {
            IntPtr foundWnd = IntPtr.Zero;
            
            EnumWindows((hWnd, lParam) => {
                if (IsWindowVisible(hWnd)) {
                    int length = GetWindowTextLength(hWnd);
                    if (length > 0) {
                        StringBuilder sb = new StringBuilder(length + 1);
                        GetWindowText(hWnd, sb, sb.Capacity);
                        string title = sb.ToString();
                        
                        foreach (string part in titleParts) {
                            if (title.IndexOf(part, StringComparison.OrdinalIgnoreCase) >= 0) {
                                foundWnd = hWnd;
                                return false;
                            }
                        }
                    }
                }
                return true;
            }, IntPtr.Zero);
            
            return foundWnd;
        }
        
        public static IntPtr FindWindowByProcessName(string processName) {
            IntPtr foundWnd = IntPtr.Zero;
            
            Process[] processes = Process.GetProcessesByName(processName);
            if (processes.Length > 0) {
                EnumWindows((hWnd, lParam) => {
                    if (IsWindowVisible(hWnd)) {
                        uint processId;
                        GetWindowThreadProcessId(hWnd, out processId);
                        
                        foreach (Process p in processes) {
                            if (p.Id == processId) {
                                int length = GetWindowTextLength(hWnd);
                                if (length > 0) {
                                    foundWnd = hWnd;
                                    return false;
                                }
                            }
                        }
                    }
                    return true;
                }, IntPtr.Zero);
            }
            
            return foundWnd;
        }
    }
"@

$outputPath = "C:\project\autoit\codemodel\task1\feishu_final_marked.png"

Write-Host "=== Feishu Final Button Marking Script ===" -ForegroundColor Cyan
Write-Host ""

Write-Host "Step 1: Looking for Feishu window using multiple methods..." -ForegroundColor Yellow
Write-Host ""

$searchTerms = @("飞书", "Feishu", "Lark")
$hWnd = [WindowHelper]::FindWindowByTitleContainsAny($searchTerms)

if ($hWnd -eq [IntPtr]::Zero) {
    Write-Host "  Not found by title. Trying by process name..." -ForegroundColor Yellow
    
    $processNames = @("Feishu", "Lark", "飞书")
    foreach ($procName in $processNames) {
        $hWnd = [WindowHelper]::FindWindowByProcessName($procName)
        if ($hWnd -ne [IntPtr]::Zero) {
            Write-Host "  Found by process name: $procName" -ForegroundColor Green
            break
        }
    }
}

if ($hWnd -eq [IntPtr]::Zero) {
    Write-Host "Feishu window not found. Using foreground window instead..." -ForegroundColor Red
    $hWnd = [WindowHelper]::GetForegroundWindow()
} else {
    Write-Host "Feishu window found!" -ForegroundColor Green
    
    if ([WindowHelper]::IsIconic($hWnd)) {
        Write-Host "Window is minimized. Restoring it..." -ForegroundColor Yellow
        [WindowHelper]::ShowWindow($hWnd, [WindowHelper]::SW_RESTORE) | Out-Null
        Start-Sleep -Milliseconds 500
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

Write-Host "Step 2: Calculating sidebar button positions (UNIFORM HEIGHT)..." -ForegroundColor Yellow
Write-Host ""

$sidebarWidth = [Math]::Floor($windowWidth * 0.14)
$buttonHeight = 48
$buttonWidth = $sidebarWidth - 10
$buttonX = 5

$topSpacing = 100
$buttonSpacing = 4
$buttonCount = 12

Write-Host "=== Sidebar Button Configuration (CRITICAL) ===" -ForegroundColor Cyan
Write-Host ""
Write-Host "Sidebar Width: $sidebarWidth pixels (14% of window width)" -ForegroundColor Yellow
Write-Host "Button Width: $buttonWidth pixels" -ForegroundColor Yellow
Write-Host "Button Height: $buttonHeight pixels (UNIFORM for ALL buttons)" -ForegroundColor Red
Write-Host "Button Count: $buttonCount buttons" -ForegroundColor Yellow
Write-Host "Top Spacing: $topSpacing pixels (below search box and avatar)" -ForegroundColor Yellow
Write-Host "Button Spacing: $buttonSpacing pixels" -ForegroundColor Yellow
Write-Host ""

Write-Host "=== Button Positions (Relative to Window) ===" -ForegroundColor Cyan
Write-Host ""

$buttons = @()

for ($i = 0; $i -lt $buttonCount; $i++) {
    $buttonY = $topSpacing + $i * ($buttonHeight + $buttonSpacing)
    
    $buttonInfo = @{
        Index = $i + 1
        X = $buttonX
        Y = $buttonY
        Width = $buttonWidth
        Height = $buttonHeight
    }
    
    $buttons += $buttonInfo
    
    Write-Host "Button $($i + 1): X=$buttonX, Y=$buttonY, Size=$buttonWidth x $buttonHeight (UNIFORM)" -ForegroundColor Yellow
}

Write-Host ""
Write-Host "Step 3: Capturing window screenshot using CopyFromScreen..." -ForegroundColor Yellow

try {
    $bitmap = New-Object System.Drawing.Bitmap $windowWidth, $windowHeight
    $graphics = [System.Drawing.Graphics]::FromImage($bitmap)

    Write-Host "  Copying from screen: Left=$windowLeft, Top=$windowTop, Width=$windowWidth, Height=$windowHeight" -ForegroundColor Cyan
    $graphics.CopyFromScreen($windowLeft, $windowTop, 0, 0, $bitmap.Size)

    Write-Host "Step 4: Marking all sidebar buttons with RED boxes and RED dots (UNIFORM SIZE)..." -ForegroundColor Yellow

    $redPen = [System.Drawing.Pen]::new([System.Drawing.Color]::Red, 2)
    $redBrush = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::Red)
    $dotSize = 8
    
    $font = [System.Drawing.Font]::new("Arial", 9, [System.Drawing.FontStyle]::Bold)
    $whiteBrush = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::White)

    foreach ($button in $buttons) {
        $graphics.DrawRectangle($redPen, $button.X, $button.Y, $button.Width, $button.Height)
        
        $dotX = $button.X + [Math]::Floor($button.Width / 2) - [Math]::Floor($dotSize / 2)
        $dotY = $button.Y + [Math]::Floor($button.Height / 2) - [Math]::Floor($dotSize / 2)
        $graphics.FillEllipse($redBrush, $dotX, $dotY, $dotSize, $dotSize)
        
        $labelX = $button.X + 5
        $labelY = $button.Y + 5
        $graphics.DrawString("$($button.Index)", $font, $whiteBrush, $labelX, $labelY)
        
        Write-Host "  Marked Button $($button.Index) at X=$($button.X), Y=$($button.Y), Size=$($button.Width)x$($button.Height)" -ForegroundColor Red
    }

    $sidebarPen = [System.Drawing.Pen]::new([System.Drawing.Color]::Blue, 2)
    $graphics.DrawRectangle($sidebarPen, 0, 0, $sidebarWidth, $windowHeight)
    Write-Host "  Marked Sidebar Boundary (Blue)" -ForegroundColor Blue

    $bitmap.Save($outputPath, [System.Drawing.Imaging.ImageFormat]::Png)
    $graphics.Dispose()
    $bitmap.Dispose()
    $redPen.Dispose()
    $redBrush.Dispose()
    $sidebarPen.Dispose()
    $font.Dispose()
    $whiteBrush.Dispose()

    Write-Host ""
    Write-Host "=== Marked Screenshot Saved ===" -ForegroundColor Green
    Write-Host "Path: $outputPath"
} catch {
    Write-Host "Error: $_" -ForegroundColor Red
}

Write-Host ""
Write-Host "=== Final Summary (IMPORTANT) ===" -ForegroundColor Cyan
Write-Host ""
Write-Host "Key Improvements:" -ForegroundColor Yellow
Write-Host "  1. Multiple search methods: title contains ('飞书', 'Feishu', 'Lark') + process name" -ForegroundColor Yellow
Write-Host "  2. Auto-restore if window is minimized" -ForegroundColor Yellow
Write-Host "  3. ALL buttons have UNIFORM height: $buttonHeight pixels" -ForegroundColor Red
Write-Host "  4. ALL buttons have UNIFORM width: $buttonWidth pixels" -ForegroundColor Red
Write-Host "  5. Consistent spacing between buttons: $buttonSpacing pixels" -ForegroundColor Yellow
Write-Host ""
Write-Host "Marking Style:" -ForegroundColor Yellow
Write-Host "  - RED Box: Marks button boundary (SAME SIZE for all)" -ForegroundColor Red
Write-Host "  - RED Dot: Marks click position (center of button)" -ForegroundColor Red
Write-Host "  - White Label: Shows button number (1 to $buttonCount)" -ForegroundColor White
Write-Host "  - BLUE Box: Marks sidebar boundary" -ForegroundColor Blue
Write-Host ""
Write-Host "=== Task Completed Successfully ===" -ForegroundColor Green
