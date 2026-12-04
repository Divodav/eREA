$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$apps = @(
    @{
        Name = 'erea_client'
        Background = '#FCBA00'
        Source = 'apps/erea_client/assets/images/icon_512.png'
    },
    @{
        Name = 'erea_pro'
        Background = '#111111'
        Source = 'apps/erea_pro/android/app/src/main/res/mipmap-xxxhdpi/ic_launcher_foreground.png'
    }
)

foreach ($app in $apps) {
    $catalog = Join-Path $repoRoot "apps/$($app.Name)/ios/Runner/Assets.xcassets/AppIcon.appiconset"
    $catalogJson = Get-Content (Join-Path $catalog 'Contents.json') -Raw | ConvertFrom-Json
    $sourcePath = Join-Path $repoRoot $app.Source
    $sourceImage = [System.Drawing.Image]::FromFile($sourcePath)
    $background = [System.Drawing.ColorTranslator]::FromHtml($app.Background)

    try {
        foreach ($entry in $catalogJson.images) {
            if (-not $entry.filename) { continue }

            $logicalSize = [double](($entry.size -split 'x')[0])
            $scale = [double]($entry.scale.TrimEnd('x'))
            $pixels = [int][Math]::Round($logicalSize * $scale)
            $bitmap = [System.Drawing.Bitmap]::new(
                $pixels,
                $pixels,
                [System.Drawing.Imaging.PixelFormat]::Format24bppRgb
            )
            $graphics = [System.Drawing.Graphics]::FromImage($bitmap)
            try {
                $graphics.Clear($background)
                $graphics.CompositingMode = [System.Drawing.Drawing2D.CompositingMode]::SourceOver
                $graphics.CompositingQuality = [System.Drawing.Drawing2D.CompositingQuality]::HighQuality
                $graphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
                $graphics.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
                $graphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
                $graphics.DrawImage($sourceImage, 0, 0, $pixels, $pixels)
                $bitmap.Save(
                    (Join-Path $catalog $entry.filename),
                    [System.Drawing.Imaging.ImageFormat]::Png
                )
            }
            finally {
                $graphics.Dispose()
                $bitmap.Dispose()
            }
        }
    }
    finally {
        $sourceImage.Dispose()
    }
}

Write-Output 'Generated both iOS AppIcon catalogs from the branded Android launcher artwork.'
