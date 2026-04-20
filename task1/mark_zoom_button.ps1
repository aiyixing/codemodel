Add-Type -AssemblyName System.Drawing

$screenshotPath = "C:\project\autoit\codemodel\task1\window_screenshot.png"
$outputPath = "C:\project\autoit\codemodel\task1\window_screenshot_marked.png"

$bitmap = [System.Drawing.Bitmap]::new($screenshotPath)
$graphics = [System.Drawing.Graphics]::FromImage($bitmap)

$pen = [System.Drawing.Pen]::new([System.Drawing.Color]::Red, 3)

$windowWidth = $bitmap.Width
$windowHeight = $bitmap.Height

$buttonWidth = 46
$buttonHeight = 32
$buttonX = $windowWidth - $buttonWidth - 46
$buttonY = 0

$graphics.DrawRectangle($pen, $buttonX, $buttonY, $buttonWidth, $buttonHeight)

$bitmap.Save($outputPath)
$graphics.Dispose()
$bitmap.Dispose()
$pen.Dispose()

Write-Host "Marked screenshot saved to: $outputPath"
Write-Host "Zoom button position:"
Write-Host "  X: $buttonX"
Write-Host "  Y: $buttonY"
Write-Host "  Width: $buttonWidth"
Write-Host "  Height: $buttonHeight"
Write-Host ""
Write-Host "Description: The zoom button (maximize/restore button) is located at the top-right corner"
Write-Host "of the window, between the minimize button (-) and the close button (X)."
