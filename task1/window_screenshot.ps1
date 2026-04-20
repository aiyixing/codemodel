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
$outputPath = "C:\project\autoit\codemodel\task1\window_screenshot.png"

Write-Host "Looking for window containing: $windowTitlePart"

$hWnd = [WindowHelper]::FindWindowByTitleContains($windowTitlePart)

if ($hWnd -eq [IntPtr]::Zero) {
    Write-Host "Window not found containing: $windowTitlePart"
    Write-Host "Using foreground window instead..."
    $hWnd = [WindowHelper]::GetForegroundWindow()
} else {
    Write-Host "Window found! Bringing to foreground..."
    [WindowHelper]::SetForegroundWindow($hWnd) | Out-Null
    Start-Sleep -Milliseconds 500
}

$rect = New-Object WindowHelper+RECT
[WindowHelper]::GetWindowRect($hWnd, [ref]$rect) | Out-Null

$left = $rect.Left
$top = $rect.Top
$width = $rect.Right - $rect.Left
$height = $rect.Bottom - $rect.Top

Write-Host "Window position: Left=$left, Top=$top, Width=$width, Height=$height"

$bitmap = New-Object System.Drawing.Bitmap $width, $height
$graphics = [System.Drawing.Graphics]::FromImage($bitmap)

$graphics.CopyFromScreen($left, $top, 0, 0, $bitmap.Size)

$bitmap.Save($outputPath, [System.Drawing.Imaging.ImageFormat]::Png)
$graphics.Dispose()
$bitmap.Dispose()

Write-Host "Window screenshot saved to: $outputPath"
