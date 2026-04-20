Add-Type @"
    using System;
    using System.Runtime.InteropServices;
    using System.Drawing;
    using System.Drawing.Imaging;
    
    public class WindowCapture {
        [DllImport("user32.dll")]
        public static extern IntPtr GetForegroundWindow();
        
        [DllImport("user32.dll")]
        public static extern IntPtr FindWindow(string lpClassName, string lpWindowName);
        
        [DllImport("user32.dll")]
        public static extern bool GetWindowRect(IntPtr hWnd, out RECT lpRect);
        
        [DllImport("user32.dll")]
        public static extern bool PrintWindow(IntPtr hWnd, IntPtr hdcBlt, int nFlags);
        
        [StructLayout(LayoutKind.Sequential)]
        public struct RECT {
            public int Left;
            public int Top;
            public int Right;
            public int Bottom;
        }
        
        public static Bitmap CaptureWindow(IntPtr hWnd) {
            RECT rect;
            GetWindowRect(hWnd, out rect);
            
            int width = rect.Right - rect.Left;
            int height = rect.Bottom - rect.Top;
            
            Bitmap bitmap = new Bitmap(width, height, PixelFormat.Format32bppArgb);
            Graphics graphics = Graphics.FromImage(bitmap);
            IntPtr hdc = graphics.GetHdc();
            
            PrintWindow(hWnd, hdc, 0);
            
            graphics.ReleaseHdc(hdc);
            graphics.Dispose();
            
            return bitmap;
        }
        
        public static IntPtr FindWindowByTitle(string title) {
            return FindWindow(null, title);
        }
    }
"@ -ReferencedAssemblies "System.Drawing", "System.Windows.Forms"

$windowTitle = "codemodel"
$outputPath = "C:\project\autoit\codemodel\task1\window_screenshot.png"

$hWnd = [WindowCapture]::FindWindowByTitle($windowTitle)

if ($hWnd -eq [IntPtr]::Zero) {
    Write-Host "Window not found: $windowTitle"
    Write-Host "Using foreground window instead..."
    $hWnd = [WindowCapture]::GetForegroundWindow()
}

$bitmap = [WindowCapture]::CaptureWindow($hWnd)
$bitmap.Save($outputPath, [System.Drawing.Imaging.ImageFormat]::Png)
$bitmap.Dispose()

Write-Host "Window screenshot saved to: $outputPath"
