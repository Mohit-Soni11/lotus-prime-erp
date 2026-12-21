# Regenerate the checked-in Windows resources from the original transparent logo.
using namespace System.Drawing
using namespace System.Drawing.Drawing2D
using namespace System.Drawing.Imaging

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
Add-Type -AssemblyName System.Drawing
$root = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$artwork = Join-Path $root 'installer\artwork'
[void][IO.Directory]::CreateDirectory($artwork)
$logo = [Image]::FromFile((Join-Path $root 'lib\logo\Gold Lotus Clean.png'))

function Add-LotusMark([Graphics]$Canvas, [int]$Width, [int]$X, [int]$Y) {
    $height = [int]($Width * $logo.Height / $logo.Width)
    $bounds = [Rectangle]::new([int]($X - $Width / 2), [int]($Y - $height / 2), $Width, $height)
    $Canvas.InterpolationMode = [InterpolationMode]::HighQualityBicubic
    $Canvas.PixelOffsetMode = [PixelOffsetMode]::Half
    $Canvas.DrawImage($logo, $bounds)
}

function New-LotusBadge([int]$size) {
    $badge = [Bitmap]::new(512, 512, [PixelFormat]::Format32bppArgb)
    $g = [Graphics]::FromImage($badge)
    $shape = [GraphicsPath]::new()
    $background = [LinearGradientBrush]::new([Rectangle]::new(0, 0, 512, 512),
        [Color]::FromArgb(23, 50, 69), [Color]::FromArgb(7, 17, 33), 70.0)
    $ring = [Pen]::new([Color]::FromArgb(70, 216, 183, 117), 2)
    $type = [Font]::new('Georgia', 70, [FontStyle]::Regular, [GraphicsUnit]::Pixel)
    $align = [StringFormat]::new()
    try {
        $g.SmoothingMode = [SmoothingMode]::AntiAlias
        $g.TextRenderingHint = [Drawing.Text.TextRenderingHint]::AntiAliasGridFit
        $shape.AddArc(4, 4, 180, 180, 180, 90)
        $shape.AddArc(328, 4, 180, 180, 270, 90)
        $shape.AddArc(328, 328, 180, 180, 0, 90)
        $shape.AddArc(4, 328, 180, 180, 90, 90)
        $shape.CloseFigure()
        $g.FillPath($background, $shape)
        $g.SetClip($shape)
        if ($size -ge 96) {
            foreach ($radius in @(222, 242, 277)) {
                $g.DrawEllipse($ring, (256 - $radius), (246 - $radius), (2 * $radius), (2 * $radius))
            }
            Add-LotusMark $g 360 256 199
            $align.Alignment = [StringAlignment]::Center
            $g.DrawString('Lotus ERP', $type, [Brushes]::White, [PointF]::new(256, 328), $align)
        } else {
            Add-LotusMark $g 474 256 256
        }
        return $badge
    } finally {
        foreach ($item in @($align, $type, $ring, $background, $shape, $g)) { $item.Dispose() }
    }
}

function Write-LotusIcon {
    $sizes = @(16, 20, 24, 32, 40, 48, 64, 128, 256)
    $frames = [Collections.Generic.List[byte[]]]::new()
    foreach ($size in $sizes) {
        $bitmap = [Bitmap]::new($size, $size, [PixelFormat]::Format32bppArgb)
        $graphics = [Graphics]::FromImage($bitmap)
        $frame = [IO.MemoryStream]::new()
        try {
            $badge = New-LotusBadge $size
            try {
                $graphics.InterpolationMode = [InterpolationMode]::HighQualityBicubic
                $graphics.PixelOffsetMode = [PixelOffsetMode]::Half
                $graphics.DrawImage($badge, [Rectangle]::new(0, 0, $size, $size))
            } finally { $badge.Dispose() }
            $bitmap.Save($frame, [ImageFormat]::Png)
            $frames.Add($frame.ToArray())
        } finally {
            $graphics.Dispose()
            $bitmap.Dispose()
            $frame.Dispose()
        }
    }
    $stream = [IO.MemoryStream]::new()
    $writer = [IO.BinaryWriter]::new($stream)
    try {
        $writer.Write([uint16]0)
        $writer.Write([uint16]1)
        $writer.Write([uint16]$sizes.Count)
        $offset = 6 + 16 * $frames.Count
        for ($i = 0; $i -lt $sizes.Count; $i++) {
            $dimension = [byte]($sizes[$i] % 256)
            $writer.Write($dimension)
            $writer.Write($dimension)
            $writer.Write([uint16]0)
            $writer.Write([uint16]1)
            $writer.Write([uint16]32)
            $writer.Write([uint32]$frames[$i].Length)
            $writer.Write([uint32]$offset)
            $offset += $frames[$i].Length
        }
        foreach ($frame in $frames) { $writer.Write($frame) }
        $writer.Flush()
        [IO.File]::WriteAllBytes((Join-Path $root 'windows\runner\resources\app_icon.ico'), $stream.ToArray())
    } finally {
        $writer.Dispose()
        $stream.Dispose()
    }
}

function Write-WizardPanel {
    $bitmap = [Bitmap]::new(328, 628, [PixelFormat]::Format24bppRgb)
    $g = [Graphics]::FromImage($bitmap)
    $bg = [LinearGradientBrush]::new([Rectangle]::new(0, 0, 328, 628),
        [Color]::FromArgb(23, 50, 69), [Color]::FromArgb(7, 17, 33), 70.0)
    $fine = [Pen]::new([Color]::FromArgb(56, 216, 183, 117), 1.4)
    $gold = [SolidBrush]::new([Color]::FromArgb(240, 205, 144))
    $title = [Font]::new('Georgia', 46, [FontStyle]::Regular, [GraphicsUnit]::Pixel)
    $label = [Font]::new('Segoe UI Semibold', 16, [FontStyle]::Regular, [GraphicsUnit]::Pixel)
    $align = [StringFormat]::new()
    try {
        $g.SmoothingMode = [SmoothingMode]::AntiAlias
        $g.TextRenderingHint = [Drawing.Text.TextRenderingHint]::AntiAliasGridFit
        $g.FillRectangle($bg, 0, 0, 328, 628)
        foreach ($radius in @(178, 196, 230, 284, 364)) {
            $g.DrawEllipse($fine, (164 - $radius), (273 - $radius), (2 * $radius), (2 * $radius))
        }
        Add-LotusMark $g 216 164 232
        $align.Alignment = [StringAlignment]::Center
        $g.DrawString('Lotus ERP', $title, [Brushes]::White, [PointF]::new(164, 312), $align)
        $g.DrawString('J E W E L L E R Y', $label, $gold, [PointF]::new(164, 383), $align)
        $bitmap.Save((Join-Path $artwork 'welcome.bmp'), [ImageFormat]::Bmp)
    } finally {
        foreach ($item in @($align, $title, $label, $gold, $fine, $bg, $g, $bitmap)) { $item.Dispose() }
    }
}

try {
    Write-LotusIcon
    Write-WizardPanel
    $header = [Bitmap]::new(110, 110, [PixelFormat]::Format24bppRgb)
    $canvas = [Graphics]::FromImage($header)
    try {
        $canvas.Clear([Color]::White)
        $badge = New-LotusBadge 48
        try {
            $canvas.InterpolationMode = [InterpolationMode]::HighQualityBicubic
            $canvas.DrawImage($badge, [Rectangle]::new(6, 6, 98, 98))
        } finally { $badge.Dispose() }
        $header.Save((Join-Path $artwork 'header.bmp'), [ImageFormat]::Bmp)
    } finally {
        $canvas.Dispose()
        $header.Dispose()
    }
} finally {
    $logo.Dispose()
}
