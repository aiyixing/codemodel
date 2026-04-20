Add-Type -AssemblyName System.Drawing

$screenshotPath = "C:\project\autoit\codemodel\screenshot.png"
$outputPath = "C:\project\autoit\codemodel\screenshot_marked.png"

$bitmap = [System.Drawing.Bitmap]::new($screenshotPath)
$graphics = [System.Drawing.Graphics]::FromImage($bitmap)

$pen = [System.Drawing.Pen]::new([System.Drawing.Color]::Red, 3)

$buttonX = 100
$buttonY = 100
$buttonWidth = 50
$buttonHeight = 30

$graphics.DrawRectangle($pen, $buttonX, $buttonY, $buttonWidth, $buttonHeight)

$bitmap.Save($outputPath)
$graphics.Dispose()
$bitmap.Dispose()
$pen.Dispose()

Write-Host "Marked screenshot saved to $outputPath"
Write-Host "Button position: X=$buttonX, Y=$buttonY, Width=$buttonWidth, Height=$buttonHeight"
