Add-Type -AssemblyName System.Drawing

# Paleta da marca Zynx (a mesma usada na interface do otimizador)
$lilac = [Drawing.Color]::FromArgb(167, 139, 250)
$cyan  = [Drawing.Color]::FromArgb(34, 211, 238)
$green = [Drawing.Color]::FromArgb(52, 211, 153)
$bg    = [Drawing.Color]::FromArgb(11, 15, 26)
$white = [Drawing.Color]::FromArgb(226, 232, 240)
$dir   = Split-Path -Parent $MyInvocation.MyCommand.Path

$sf = New-Object Drawing.StringFormat
$sf.Alignment     = [Drawing.StringAlignment]::Center
$sf.LineAlignment = [Drawing.StringAlignment]::Center

function With-Alpha($c, [int]$a) { [Drawing.Color]::FromArgb($a, $c.R, $c.G, $c.B) }

function New-Canvas([int]$w, [int]$h) {
    $bmp = [Drawing.Bitmap]::new($w, $h)
    $g = [Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.TextRenderingHint = [Drawing.Text.TextRenderingHint]::AntiAliasGridFit
    $g.Clear($bg)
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
    $pen = [Drawing.Pen]::new((With-Alpha $cyan 10), 1)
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
    foreach ($d in @(18, 12, 7, 3)) {
        $f = [Drawing.Font]::new($font.FontFamily, $font.Size + $d, [Drawing.FontStyle]::Bold)
        $b = [Drawing.SolidBrush]::new((With-Alpha $color ([int](5 + $d))))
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
    $b = [Drawing.Drawing2D.LinearGradientBrush]::new($r, $lilac, $cyan, [Drawing.Drawing2D.LinearGradientMode]::Horizontal)
    $g.FillRectangle($b, $r)
    $b.Dispose()
}

function Save-Canvas($c, [string]$name) {
    $path = Join-Path $dir $name
    $c.Bmp.Save($path, [Drawing.Imaging.ImageFormat]::Png)
    $c.G.Dispose(); $c.Bmp.Dispose()
    Write-Host ("  {0}  ({1}x{2})" -f $path, $c.W, $c.H)
}

# ------------------------------------------------------------------ Avatar 800
$c = New-Canvas 800 800
Add-Glow $c.G 60 40 680 640 $lilac 85
Add-Glow $c.G 380 380 500 460 $cyan 55
Add-Grid $c.G 800 800 40
Add-Hex $c.G 400 400 300 $lilac 45
Add-Hex $c.G 400 400 250 $cyan 25
$f = [Drawing.Font]::new('Segoe UI', 150, [Drawing.FontStyle]::Bold)
$r = [Drawing.RectangleF]::new(0, 290, 800, 180)
Add-GlowText $c.G 'ZYNX' $f $r $lilac
Add-GradientText $c.G 'ZYNX' $f $r $lilac $cyan
Add-Bar $c.G 250 492 300 7
$f2 = [Drawing.Font]::new('Segoe UI', 28, [Drawing.FontStyle]::Bold)
$r2 = [Drawing.RectangleF]::new(0, 528, 800, 56)
$c.G.DrawString('OTIMIZADOR DE WINDOWS', $f2, [Drawing.SolidBrush]::new((With-Alpha $white 255)), $r2, $sf)
Save-Canvas $c 'avatar-800.png'

# --------------------------------------------------------------- Discord 1024
$c = New-Canvas 1024 1024
Add-Glow $c.G 80 60 880 860 $lilac 80
Add-Glow $c.G 480 480 620 600 $cyan 50
Add-Grid $c.G 1024 1024 64
Add-Hex $c.G 512 512 430 $lilac 60
Add-Hex $c.G 512 512 380 $cyan 35
$f = [Drawing.Font]::new('Segoe UI', 620, [Drawing.FontStyle]::Bold)
$r = [Drawing.RectangleF]::new(0, 170, 1024, 700)
Add-GlowText $c.G 'Z' $f $r $lilac
Add-GradientText $c.G 'Z' $f $r $lilac $cyan
Save-Canvas $c 'discord-icon-1024.png'

# -------------------------------------------------------- YouTube 2560 x 1440
$c = New-Canvas 2560 1440
Add-Glow $c.G 120 60 1500 1300 $lilac 65
Add-Glow $c.G 1200 400 1300 1000 $cyan 55
Add-Glow $c.G 600 1000 1400 600 $green 25
Add-Grid $c.G 2560 1440 80
Add-Hex $c.G 1280 720 620 $lilac 30
Add-Hex $c.G 1280 720 540 $cyan 18
$f = [Drawing.Font]::new('Segoe UI', 230, [Drawing.FontStyle]::Bold)
$r = [Drawing.RectangleF]::new(0, 520, 2560, 300)
Add-GlowText $c.G 'ZYNX' $f $r $lilac
Add-GradientText $c.G 'ZYNX' $f $r $lilac $cyan
Add-Bar $c.G 960 850 640 9
$f2 = [Drawing.Font]::new('Segoe UI', 52, [Drawing.FontStyle]::Bold)
$r2 = [Drawing.RectangleF]::new(0, 884, 2560, 96)
$c.G.DrawString('OTIMIZADOR DE WINDOWS  |  GRATUITO  |  CÓDIGO ABERTO', $f2, [Drawing.SolidBrush]::new((With-Alpha $white 255)), $r2, $sf)
Save-Canvas $c 'banner-youtube-2560x1440.png'

# ---------------------------------------------------------- Discord 960 x 540
$c = New-Canvas 960 540
Add-Glow $c.G 0 0 620 540 $lilac 70
Add-Glow $c.G 480 120 520 440 $cyan 50
Add-Grid $c.G 960 540 40
Add-Hex $c.G 480 270 230 $lilac 35
$f = [Drawing.Font]::new('Segoe UI', 100, [Drawing.FontStyle]::Bold)
$r = [Drawing.RectangleF]::new(0, 150, 960, 150)
Add-GlowText $c.G 'ZYNX' $f $r $lilac
Add-GradientText $c.G 'ZYNX' $f $r $lilac $cyan
Add-Bar $c.G 370 308 220 6
$f2 = [Drawing.Font]::new('Segoe UI', 28, [Drawing.FontStyle]::Bold)
$r2 = [Drawing.RectangleF]::new(0, 326, 960, 56)
$c.G.DrawString('GRATUITO  |  OPEN SOURCE  |  SEM TELEMETRIA', $f2, [Drawing.SolidBrush]::new((With-Alpha $white 255)), $r2, $sf)
Save-Canvas $c 'discord-banner-960x540.png'
