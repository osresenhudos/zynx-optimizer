Add-Type -AssemblyName System.Drawing

# Paleta combinando com a foto de perfil que voce colocou no canal
$orange = [Drawing.Color]::FromArgb(232, 99, 24)
$amber  = [Drawing.Color]::FromArgb(255, 170, 60)
$tan    = [Drawing.Color]::FromArgb(160, 125, 77)
$dark   = [Drawing.Color]::FromArgb(20, 12, 8)
$cream  = [Drawing.Color]::FromArgb(255, 244, 230)
$dir    = Split-Path -Parent $MyInvocation.MyCommand.Path

$sf = New-Object Drawing.StringFormat
$sf.Alignment     = [Drawing.StringAlignment]::Center
$sf.LineAlignment = [Drawing.StringAlignment]::Center

function With-Alpha($c, [int]$a) { [Drawing.Color]::FromArgb($a, $c.R, $c.G, $c.B) }

function New-Canvas([int]$w, [int]$h) {
    $bmp = [Drawing.Bitmap]::new($w, $h)
    $g = [Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.TextRenderingHint = [Drawing.Text.TextRenderingHint]::AntiAliasGridFit
    $g.Clear($dark)
    return @{ Bmp = $bmp; G = $g; W = $w; H = $h }
}

function Add-Glow($g, [int]$x, [int]$y, [int]$rw, [int]$rh, $color, [int]$alpha) {
    $path = [Drawing.Drawing2D.GraphicsPath]::new()
    $path.AddEllipse([single]$x, [single]$y, [single]$rw, [single]$rh)
    $brush = [Drawing.Drawing2D.PathGradientBrush]::new($path)
    $brush.CenterColor = With-Alpha $color $alpha
    $brush.SurroundColors = @([Drawing.Color]::FromArgb(0, $color.R, $color.G, $color.B))
    $g.FillPath($brush, $path)
    $brush.Dispose(); $path.Dispose()
}

function Add-Grid($g, [int]$w, [int]$h, [int]$step) {
    $pen = [Drawing.Pen]::new((With-Alpha $amber 16), 1)
    for ($x = 0; $x -le $w; $x += $step) { $g.DrawLine($pen, $x, 0, $x, $h) }
    for ($y = 0; $y -le $h; $y += $step) { $g.DrawLine($pen, 0, $y, $w, $y) }
    $pen.Dispose()
}

function Add-Hex($g, [single]$cx, [single]$cy, [single]$r, $color, [int]$alpha) {
    $pts = @()
    for ($i = 0; $i -lt 6; $i++) {
        $a = [math]::PI / 180 * (60 * $i - 30)
        $pts += [Drawing.Point]::new([int]($cx + $r * [math]::Cos($a)), [int]($cy + $r * [math]::Sin($a)))
    }
    $pen = [Drawing.Pen]::new((With-Alpha $color $alpha), 2)
    $g.DrawPolygon($pen, $pts)
    $pen.Dispose()
}

function Add-GlowText($g, [string]$text, $font, $rect, $color) {
    foreach ($d in @(20, 14, 8, 3)) {
        $f = [Drawing.Font]::new($font.FontFamily, $font.Size + $d, [Drawing.FontStyle]::Bold)
        $b = [Drawing.SolidBrush]::new((With-Alpha $color ([int](6 + $d))))
        $g.DrawString($text, $f, $b, $rect, $sf)
        $f.Dispose(); $b.Dispose()
    }
}

function Add-GradientText($g, [string]$text, $font, $rect, $c1, $c2) {
    $brush = [Drawing.Drawing2D.LinearGradientBrush]::new($rect, $c1, $c2, [Drawing.Drawing2D.LinearGradientMode]::Horizontal)
    $g.DrawString($text, $font, $brush, $rect, $sf)
    $brush.Dispose()
}

function Add-Bar($g, [single]$x, [single]$y, [single]$w, [single]$h) {
    $r = [Drawing.RectangleF]::new($x, $y, $w, $h)
    $b = [Drawing.Drawing2D.LinearGradientBrush]::new($r, $orange, $amber, [Drawing.Drawing2D.LinearGradientMode]::Horizontal)
    $g.FillRectangle($b, $r)
    $b.Dispose()
}

function Save-Canvas($c, [string]$name) {
    $path = Join-Path $dir $name
    $c.Bmp.Save($path, [Drawing.Imaging.ImageFormat]::Png)
    $c.G.Dispose(); $c.Bmp.Dispose()
    Write-Host ("  {0}  ({1}x{2})" -f $path, $c.W, $c.H)
}

# -------------------------------------------------------- YouTube 2560 x 1440
$c = New-Canvas 2560 1440
Add-Glow $c.G 100 40 1500 1300 $orange 90
Add-Glow $c.G 1200 300 1350 1000 $amber 55
Add-Glow $c.G 500 1000 1500 650 $tan 35
Add-Grid $c.G 2560 1440 80
Add-Hex $c.G 1280 720 620 $orange 45
Add-Hex $c.G 1280 720 540 $amber 25
$f = [Drawing.Font]::new('Segoe UI', 240, [Drawing.FontStyle]::Bold)
$r = [Drawing.RectangleF]::new(0, 480, 2560, 310)
Add-GlowText $c.G 'ZYNX' $f $r $orange
Add-GradientText $c.G 'ZYNX' $f $r $orange $amber
$f2 = [Drawing.Font]::new('Segoe UI', 100, [Drawing.FontStyle]::Bold)
$r2 = [Drawing.RectangleF]::new(0, 790, 2560, 150)
$c.G.DrawString('OPTIMIZER', $f2, [Drawing.SolidBrush]::new($cream), $r2, $sf)
Add-Bar $c.G 960 965 640 9
$f3 = [Drawing.Font]::new('Segoe UI', 46, [Drawing.FontStyle]::Bold)
$r3 = [Drawing.RectangleF]::new(0, 995, 2560, 80)
$c.G.DrawString('OTIMIZADOR DE WINDOWS  |  GRATUITO  |  OPEN SOURCE', $f3, [Drawing.SolidBrush]::new((With-Alpha $cream 255)), $r3, $sf)
Save-Canvas $c 'banner-youtube-laranja-2560x1440.png'

# ----------------------------------------------------------- Discord 960 x 540
$c = New-Canvas 960 540
Add-Glow $c.G 0 0 640 540 $orange 85
Add-Glow $c.G 480 80 540 460 $amber 50
Add-Grid $c.G 960 540 40
Add-Hex $c.G 480 270 230 $orange 40
$f = [Drawing.Font]::new('Segoe UI', 110, [Drawing.FontStyle]::Bold)
$r = [Drawing.RectangleF]::new(0, 130, 960, 150)
Add-GlowText $c.G 'ZYNX' $f $r $orange
Add-GradientText $c.G 'ZYNX' $f $r $orange $amber
$f2 = [Drawing.Font]::new('Segoe UI', 44, [Drawing.FontStyle]::Bold)
$r2 = [Drawing.RectangleF]::new(0, 275, 960, 70)
$c.G.DrawString('OPTIMIZER', $f2, [Drawing.SolidBrush]::new($cream), $r2, $sf)
Add-Bar $c.G 370 355 220 6
$f3 = [Drawing.Font]::new('Segoe UI', 22, [Drawing.FontStyle]::Bold)
$r3 = [Drawing.RectangleF]::new(0, 370, 960, 46)
$c.G.DrawString('GRATUITO  |  OPEN SOURCE  |  SEM TELEMETRIA', $f3, [Drawing.SolidBrush]::new((With-Alpha $cream 255)), $r3, $sf)
Save-Canvas $c 'discord-banner-laranja-960x540.png'
