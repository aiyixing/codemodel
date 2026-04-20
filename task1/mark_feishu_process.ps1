Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

Add-Type @"
    using System;
    using System.Runtime.InteropServices;
    using System.Text;
    using System.Diagnostics;
    using System.Collections.Generic;
    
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
        public static extern IntPtr SetWindowPos(IntPtr hWnd, IntPtr hWndInsertAfter, int X, int Y, int cx, int cy, uint uFlags);
        
        [DllImport("user32.dll")]
        public static extern uint GetWindowThreadProcessId(IntPtr hWnd, out uint lpdwProcessId);
        
        public static readonly IntPtr HWND_TOPMOST = new IntPtr(-1);
        public static readonly IntPtr HWND_NOTOPMOST = new IntPtr(-2);
        public static readonly IntPtr HWND_TOP = new IntPtr(0);
        public static readonly IntPtr HWND_BOTTOM = new IntPtr(1);
        
        public const uint SWP_NOSIZE = 0x0001;
        public const uint SWP_NOMOVE = 0x0002;
        public const uint SWP_SHOWWINDOW = 0x0040;
        public const uint SWP_NOACTIVATE = 0x0010;
        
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
        
        public static List<IntPtr> FindWindowsByProcessName(string processName) {
            List<IntPtr> windows = new List<IntPtr>();
            
            Process[] processes = Process.GetProcessesByName(processName);
            if (processes.Length > 0) {
                List<uint> processIds = new List<uint>();
                foreach (Process p in processes) {
                    processIds.Add((uint)p.Id);
                }
                
                EnumWindows((hWnd, lParam) => {
                    if (IsWindowVisible(hWnd)) {
                        uint processId;
                        GetWindowThreadProcessId(hWnd, out processId);
                        
                        if (processIds.Contains(processId)) {
                            int length = GetWindowTextLength(hWnd);
                            if (length > 0) {
                                windows.Add(hWnd);
                            }
                        }
                    }
                    return true;
                }, IntPtr.Zero);
            }
            
            return windows;
        }
        
        public static string GetWindowTitle(IntPtr hWnd) {
            int length = GetWindowTextLength(hWnd);
            if (length > 0) {
                StringBuilder sb = new StringBuilder(length + 1);
                GetWindowText(hWnd, sb, sb.Capacity);
                return sb.ToString();
            }
            return "";
        }
        
        public static void BringWindowToFront(IntPtr hWnd) {
            ShowWindow(hWnd, SW_RESTORE);
            SetWindowPos(hWnd, HWND_TOP, 0, 0, 0, 0, SWP_NOSIZE | SWP_NOMOVE | SWP_SHOWWINDOW);
            SetForegroundWindow(hWnd);
        }
    }
"@

$outputPath = "C:\project\autoit\codemodel\task1\feishu_process_marked.png"

Write-Host "=== Feishu Process-Based Window Finder ===" -ForegroundColor Cyan
Write-Host ""

Write-Host "Step 1: Finding Feishu windows by process name..." -ForegroundColor Yellow
Write-Host ""

$processNames = @("Feishu", "Lark")
$allWindows = @()

foreach ($procName in $processNames) {
    Write-Host "  Searching for process: $procName" -ForegroundColor Yellow
    $windows = [WindowHelper]::FindWindowsByProcessName($procName)
    
    if ($windows.Count -gt 0) {
        Write-Host "    Found $($windows.Count) window(s) for process: $procName" -ForegroundColor Green
        
        foreach ($hWnd in $windows) {
            $title = [WindowHelper]::GetWindowTitle($hWnd)
            Write-Host "      Window handle: $hWnd, Title: '$title'" -ForegroundColor Cyan
            
            $allWindows += @{
                Handle = $hWnd
                Title = $title
                Process = $procName
            }
        }
    } else {
        Write-Host "    No windows found for process: $procName" -ForegroundColor Red
    }
}

Write-Host ""
Write-Host "=== All Found Windows ===" -ForegroundColor Cyan
Write-Host ""

$mainWindow = $null

if ($allWindows.Count -gt 0) {
    for ($i = 0; $i -lt $allWindows.Count; $i++) {
        $win = $allWindows[$i]
        Write-Host "[$i] Process: $($win.Process), Handle: $($win.Handle), Title: '$($win.Title)'" -ForegroundColor Yellow
        
        if ([string]::IsNullOrEmpty($win.Title) -eq $false -and $win.Title.Length -gt 0) {
            $mainWindow = $win
        }
    }
    
    if ($mainWindow -eq $null -and $allWindows.Count -gt 0) {
        $mainWindow = $allWindows[0]
    }
    
    Write-Host ""
    Write-Host "Selected main window:" -ForegroundColor Green
    Write-Host "  Process: $($mainWindow.Process)" -ForegroundColor Green
    Write-Host "  Handle: $($mainWindow.Handle)" -ForegroundColor Green
    Write-Host "  Title: '$($mainWindow.Title)'" -ForegroundColor Green
    
    Write-Host ""
    Write-Host "Step 2: Bringing window to FRONT..." -ForegroundColor Yellow
    
    [WindowHelper]::BringWindowToFront($mainWindow.Handle)
    Start-Sleep -Milliseconds 1000
    
    [WindowHelper]::BringWindowToFront($mainWindow.Handle)
    Start-Sleep -Milliseconds 500
    
    Write-Host "  Window should now be in front!" -ForegroundColor Green
    
    $hWnd = $mainWindow.Handle
} else {
    Write-Host "No Feishu windows found. Using foreground window instead..." -ForegroundColor Red
    $hWnd = [WindowHelper]::GetForegroundWindow()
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
Write-Host "  Position: Left=$windowLeft, Top=$windowTop" -ForegroundColor Cyan
Write-Host "  Size: Width=$windowWidth, Height=$windowHeight" -ForegroundColor Cyan
Write-Host ""

if ($windowWidth -le 0 -or $windowHeight -le 0) {
    Write-Host "Warning: Window size is invalid. Using screen size as fallback." -ForegroundColor Yellow
    $screen = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
    $windowLeft = $screen.Left
    $windowTop = $screen.Top
    $windowWidth = $screen.Width
    $windowHeight = $screen.Height
}

Write-Host "Step 3: Calculating sidebar button positions (UNIFORM HEIGHT)..." -ForegroundColor Yellow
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
Write-Host "Step 4: Capturing window screenshot using CopyFromScreen..." -ForegroundColor Yellow

try {
    $bitmap = New-Object System.Drawing.Bitmap $windowWidth, $windowHeight
    $graphics = [System.Drawing.Graphics]::FromImage($bitmap)

    Write-Host "  Copying from screen: Left=$windowLeft, Top=$windowTop, Width=$windowWidth, Height=$windowHeight" -ForegroundColor Cyan
    $graphics.CopyFromScreen($windowLeft, $windowTop, 0, 0, $bitmap.Size)

    Write-Host "Step 5: Marking all sidebar buttons with RED boxes and RED dots (UNIFORM SIZE)..." -ForegroundColor Yellow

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
    Write-Host "Path: $outputPath" -ForegroundColor Green
} catch {
    Write-Host "Error: $_" -ForegroundColor Red
}

Write-Host ""
Write-Host "=== Final Summary (IMPORTANT) ===" -ForegroundColor Cyan
Write-Host ""
Write-Host "Key Features:" -ForegroundColor Yellow
Write-Host "  1. Direct process name lookup: 'Feishu', 'Lark'" -ForegroundColor Yellow
Write-Host "  2. Lists ALL windows found for each process" -ForegroundColor Yellow
Write-Host "  3. Forces window to FRONT using SetForegroundWindow + SetWindowPos" -ForegroundColor Yellow
Write-Host "  4. Double BringWindowToFront call to ensure visibility" -ForegroundColor Yellow
Write-Host "  5. ALL buttons have UNIFORM height: $buttonHeight pixels" -ForegroundColor Red
Write-Host "  6. ALL buttons have UNIFORM width: $buttonWidth pixels" -ForegroundColor Red
Write-Host ""
Write-Host "Marking Style:" -ForegroundColor Yellow
Write-Host "  - RED Box: Marks button boundary (SAME SIZE for all)" -ForegroundColor Red
Write-Host "  - RED Dot: Marks click position (center of button)" -ForegroundColor Red
Write-Host "  - White Label: Shows button number (1 to $buttonCount)" -ForegroundColor White
Write-Host "  - BLUE Box: Marks sidebar boundary" -ForegroundColor Blue
Write-Host ""
Write-Host "=== Task Completed Successfully ===" -ForegroundColor Green
