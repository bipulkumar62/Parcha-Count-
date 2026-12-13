Add-Type -AssemblyName System.Drawing

# Generates every Parcha Count icon from the master logo image.
# The clipboard mark is cropped out of the master image so launcher icons do
# not include the small "LIVE" badge or wordmark, which would be unreadable at
# launcher sizes.

$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
$source = Join-Path $root 'assets\images\WhatsApp Image 2026-12-10 at 7.23.34 PM.jpeg'

if (-not (Test-Path $source)) {
    throw "Master logo not found: $source"
}

# Tight bounds of the clipboard mark inside the 1024x1024 master image.
$markRect = New-Object System.Drawing.Rectangle(365, 235, 313, 419)

function New-RoundedRectPath {
    param(
        [System.Drawing.RectangleF]$Rect,
        [float]$Radius
    )
    $path = New-Object System.Drawing.Drawing2D.GraphicsPath
    $d = [float]($Radius * 2)
    $x = [float]$Rect.X
    $y = [float]$Rect.Y
    $right = [float]$Rect.Right
    $bottom = [float]$Rect.Bottom
    $path.AddArc($x, $y, $d, $d, [float]180, [float]90)
    $path.AddArc(($right - $d), $y, $d, $d, [float]270, [float]90)
    $path.AddArc(($right - $d), ($bottom - $d), $d, $d, [float]0, [float]90)
    $path.AddArc($x, ($bottom - $d), $d, $d, [float]90, [float]90)
    $path.CloseFigure()
    return $path
}

function Save-MarkIcon {
    param(
        [System.Drawing.Bitmap]$Mark,
        [int]$Size,
        [double]$HeightRatio,
        [double]$RadiusRatio,
        [bool]$TransparentOutside,
        [string]$Destination
    )

    $bmp = New-Object System.Drawing.Bitmap($Size, $Size, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality

    if ($TransparentOutside) {
        $g.Clear([System.Drawing.Color]::Transparent)
        if ($RadiusRatio -gt 0) {
            $rect = New-Object System.Drawing.RectangleF(0, 0, $Size, $Size)
            $path = New-RoundedRectPath -Rect $rect -Radius ([float]($Size * $RadiusRatio))
            $brush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::White)
            $g.FillPath($brush, $path)
            $brush.Dispose()
            $path.Dispose()
        }
    } else {
        $g.Clear([System.Drawing.Color]::White)
    }

    $drawH = [int]($Size * $HeightRatio)
    $drawW = [int]($Mark.Width * ($drawH / $Mark.Height))
    $x = [int](($Size - $drawW) / 2)
    $y = [int](($Size - $drawH) / 2)
    $g.DrawImage(
        $Mark,
        (New-Object System.Drawing.Rectangle($x, $y, $drawW, $drawH)),
        (New-Object System.Drawing.Rectangle(0, 0, $Mark.Width, $Mark.Height)),
        [System.Drawing.GraphicsUnit]::Pixel
    )

    $g.Dispose()
    $bmp.Save($Destination, [System.Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose()
}

$master = [System.Drawing.Bitmap]::FromFile($source)
$markCrop = New-Object System.Drawing.Bitmap($markRect.Width, $markRect.Height, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$mg = [System.Drawing.Graphics]::FromImage($markCrop)
$mg.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
$mg.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
$mg.DrawImage($master, (New-Object System.Drawing.Rectangle(0, 0, $markRect.Width, $markRect.Height)), $markRect, [System.Drawing.GraphicsUnit]::Pixel)
$mg.Dispose()

# ---------- In-app brand assets ----------
$imagesDir = Join-Path $root 'assets\images'
$mark1024 = New-Object System.Drawing.Bitmap(1024, 1024, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$g = [System.Drawing.Graphics]::FromImage($mark1024)
$g.Clear([System.Drawing.Color]::White)
$g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
$g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
$g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
$targetH = 760
$targetW = [int]($markCrop.Width * ($targetH / $markCrop.Height))
$g.DrawImage($markCrop, (New-Object System.Drawing.Rectangle([int]((1024 - $targetW) / 2), [int]((1024 - $targetH) / 2), $targetW, $targetH)), (New-Object System.Drawing.Rectangle(0, 0, $markCrop.Width, $markCrop.Height)), [System.Drawing.GraphicsUnit]::Pixel)
$g.Dispose()

$mark1024.Save((Join-Path $imagesDir 'parcha_count_logo_mark.png'), [System.Drawing.Imaging.ImageFormat]::Png)
$mark1024.Save((Join-Path $imagesDir 'parcha_count_logo_patient.png'), [System.Drawing.Imaging.ImageFormat]::Png)
$mark1024.Save((Join-Path $imagesDir 'parcha_count_logo_admin.png'), [System.Drawing.Imaging.ImageFormat]::Png)
$mark1024.Dispose()

# Full lock-up (mark + wordmark) kept as a master PNG for store/listing work.
$master.Save((Join-Path $imagesDir 'parcha_count_logo_full.png'), [System.Drawing.Imaging.ImageFormat]::Png)
$master.Dispose()

# ---------- Android launcher icons ----------
$resDir = Join-Path $root 'android\app\src\main\res'
$mipmaps = @(
    @{ Folder = 'mipmap-mdpi'; Size = 48 },
    @{ Folder = 'mipmap-hdpi'; Size = 72 },
    @{ Folder = 'mipmap-xhdpi'; Size = 96 },
    @{ Folder = 'mipmap-xxhdpi'; Size = 144 },
    @{ Folder = 'mipmap-xxxhdpi'; Size = 192 }
)
foreach ($m in $mipmaps) {
    Save-MarkIcon -Mark $markCrop -Size $m.Size -HeightRatio 0.72 -RadiusRatio 0.22 -TransparentOutside $true -Destination (Join-Path $resDir "$($m.Folder)\ic_launcher.png")
}

# Adaptive icon foreground: the safe zone is the centre 66%. Keep the mark
# inside that area so launcher masks never clip it.
Save-MarkIcon -Mark $markCrop -Size 432 -HeightRatio 0.62 -RadiusRatio 0.0 -TransparentOutside $false -Destination (Join-Path $resDir 'drawable-nodpi\ic_launcher_foreground.png')

# Launch screen mark (white launch background).
Save-MarkIcon -Mark $markCrop -Size 200 -HeightRatio 0.88 -RadiusRatio 0.0 -TransparentOutside $true -Destination (Join-Path $resDir 'drawable-nodpi\launch_mark.png')

# ---------- Web / PWA icons ----------
$webIconsDir = Join-Path $root 'web\icons'
Save-MarkIcon -Mark $markCrop -Size 192 -HeightRatio 0.78 -RadiusRatio 0.22 -TransparentOutside $true -Destination (Join-Path $webIconsDir 'Icon-192.png')
Save-MarkIcon -Mark $markCrop -Size 512 -HeightRatio 0.78 -RadiusRatio 0.22 -TransparentOutside $true -Destination (Join-Path $webIconsDir 'Icon-512.png')
Save-MarkIcon -Mark $markCrop -Size 180 -HeightRatio 0.76 -RadiusRatio 0.0 -TransparentOutside $false -Destination (Join-Path $webIconsDir 'Icon-180.png')
# Maskable icons need their content inside the centre 80% circle.
Save-MarkIcon -Mark $markCrop -Size 192 -HeightRatio 0.60 -RadiusRatio 0.0 -TransparentOutside $false -Destination (Join-Path $webIconsDir 'Icon-maskable-192.png')
Save-MarkIcon -Mark $markCrop -Size 512 -HeightRatio 0.60 -RadiusRatio 0.0 -TransparentOutside $false -Destination (Join-Path $webIconsDir 'Icon-maskable-512.png')
Save-MarkIcon -Mark $markCrop -Size 48 -HeightRatio 0.82 -RadiusRatio 0.22 -TransparentOutside $true -Destination (Join-Path $root 'web\favicon.png')

# ---------- Store icon ----------
$storeDir = Join-Path $root 'store_assets'
Save-MarkIcon -Mark $markCrop -Size 512 -HeightRatio 0.78 -RadiusRatio 0.0 -TransparentOutside $false -Destination (Join-Path $storeDir 'app_icon_512.png')

$markCrop.Dispose()

Write-Host 'Parcha Count brand assets generated.'
