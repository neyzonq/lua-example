param(
    [Parameter(Mandatory = $true)][string]$LayoutPath,
    [Parameter(Mandatory = $true)][string]$OutputPath
)
# Synthetic layout illustration from the actual source-created GUI tree.
# Windows GDI+ and Segoe UI approximate Roblox rendering and Gotham fonts.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$layout = [IO.File]::ReadAllText([IO.Path]::GetFullPath($LayoutPath)) | ConvertFrom-Json
function Convert-Color($value, [double]$opacity = 1) {
    return [Drawing.Color]::FromArgb([int][Math]::Round([Math]::Clamp($opacity, 0, 1) * 255),
        [int][Math]::Round($value.R * 255), [int][Math]::Round($value.G * 255), [int][Math]::Round($value.B * 255))
}
function New-RoundedPath([single]$x, [single]$y, [single]$w, [single]$h, [single]$r) {
    $shape = [Drawing.Drawing2D.GraphicsPath]::new()
    if ($r -lt 0.1) { $shape.AddRectangle([Drawing.RectangleF]::new($x, $y, $w, $h)) }
    else {
        $d = $r * 2
        $shape.AddArc($x, $y, $d, $d, 180, 90)
        $shape.AddArc($x + $w - $d, $y, $d, $d, 270, 90)
        $shape.AddArc($x + $w - $d, $y + $h - $d, $d, $d, 0, 90)
        $shape.AddArc($x, $y + $h - $d, $d, $d, 90, 90)
        $shape.CloseFigure()
    }
    return ,$shape
}
$bitmap = [Drawing.Bitmap]::new([int]$layout.width + 40, [int]$layout.height + 40)
$graphics = [Drawing.Graphics]::FromImage($bitmap)
try {
    $graphics.Clear([Drawing.Color]::FromArgb(24, 24, 34))
    $graphics.SmoothingMode = [Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $graphics.TextRenderingHint = [Drawing.Text.TextRenderingHint]::AntiAliasGridFit
    foreach ($item in $layout.items) {
        if ($item.width -le 0 -or $item.height -le 0) { continue }
        $x, $y = [single]($item.x + 20), [single]($item.y + 20)
        $shape = New-RoundedPath $x $y $item.width $item.height $item.radius
        try {
            if ($item.background -and $item.transparency -lt 1) {
                $brush = [Drawing.SolidBrush]::new((Convert-Color $item.background (1 - $item.transparency)))
                try { $graphics.FillPath($brush, $shape) } finally { $brush.Dispose() }
            }
            if ($item.border) {
                $pen = [Drawing.Pen]::new((Convert-Color $item.border), [single]$item.borderWidth)
                try { $graphics.DrawPath($pen, $shape) } finally { $pen.Dispose() }
            }
        } finally { $shape.Dispose() }
        if ($item.text) {
            $fontStyle = if ($item.bold) { [Drawing.FontStyle]::Bold } else { [Drawing.FontStyle]::Regular }
            $font = [Drawing.Font]::new('Segoe UI', [single]$item.fontSize, $fontStyle, [Drawing.GraphicsUnit]::Pixel)
            $brush = [Drawing.SolidBrush]::new((Convert-Color $item.textColor))
            $format = [Drawing.StringFormat]::new([Drawing.StringFormat]::GenericTypographic)
            try {
                $format.Alignment = switch ($item.align) { 'Center' { 'Center' } 'Right' { 'Far' } default { 'Near' } }
                $format.LineAlignment = if ($item.top) { 'Near' } else { 'Center' }
                if (-not $item.wrap) { $format.FormatFlags = [Drawing.StringFormatFlags]::NoWrap }
                $rect = [Drawing.RectangleF]::new($x, $y, [single]$item.width, [single]$item.height)
                $graphics.DrawString([string]$item.text, $font, $brush, $rect, $format)
            } finally { $format.Dispose(); $brush.Dispose(); $font.Dispose() }
        }
    }
    $bitmap.Save([IO.Path]::GetFullPath($OutputPath), [Drawing.Imaging.ImageFormat]::Png)
} finally { $graphics.Dispose(); $bitmap.Dispose() }
Write-Output "Synthetic preview saved: $OutputPath"
