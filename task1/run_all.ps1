Write-Host "=== Starting Window Capture and Zoom Button Marking Process ===" -ForegroundColor Cyan
Write-Host ""

Write-Host "Step 1: Capturing window screenshot..." -ForegroundColor Yellow
& "C:\project\autoit\codemodel\task1\window_screenshot.ps1"
Write-Host ""

if (Test-Path "C:\project\autoit\codemodel\task1\window_screenshot.png") {
    Write-Host "Step 2: Marking zoom button on screenshot..." -ForegroundColor Yellow
    & "C:\project\autoit\codemodel\task1\mark_zoom_button.ps1"
    Write-Host ""
    
    if (Test-Path "C:\project\autoit\codemodel\task1\window_screenshot_marked.png") {
        Write-Host "=== Process Completed Successfully! ===" -ForegroundColor Green
        Write-Host ""
        Write-Host "Generated files:" -ForegroundColor Cyan
        Write-Host "  - Original screenshot: C:\project\autoit\codemodel\task1\window_screenshot.png"
        Write-Host "  - Marked screenshot:   C:\project\autoit\codemodel\task1\window_screenshot_marked.png"
        Write-Host ""
        Write-Host "Zoom Button Information:" -ForegroundColor Cyan
        Write-Host "  - Location: Top-right corner of the window"
        Write-Host "  - Position: Between minimize button (-) and close button (X)"
        Write-Host "  - Type: Maximize/Restore button (square icon)"
    } else {
        Write-Host "Error: Marked screenshot was not generated." -ForegroundColor Red
    }
} else {
    Write-Host "Error: Window screenshot was not captured." -ForegroundColor Red
}
