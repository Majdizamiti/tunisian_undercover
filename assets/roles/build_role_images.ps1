Add-Type -AssemblyName System.Drawing

$outDir = "C:\Users\majdi\Desktop\game\assets\roles"
if (!(Test-Path $outDir)) {
    New-Item -ItemType Directory -Force -Path $outDir
}

function Create-RoleBase($bg1, $bg2, $borderCol) {
    $bmp = New-Object System.Drawing.Bitmap 512, 512
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit
    $g.Clear([System.Drawing.Color]::Transparent)

    # Outer circle background
    $rect = New-Object System.Drawing.Rectangle 16, 16, 480, 480
    $path = New-Object System.Drawing.Drawing2D.GraphicsPath
    $path.AddEllipse($rect)
    $brush = New-Object System.Drawing.Drawing2D.PathGradientBrush $path
    $brush.CenterColor = $bg1
    $brush.SurroundColors = @($bg2)
    $g.FillEllipse($brush, 16, 16, 480, 480)

    # Decorative inner ring
    $penInner = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(60, 255, 255, 255)), 4
    $g.DrawEllipse($penInner, 32, 32, 448, 448)

    # Outer border ring
    $penBorder = New-Object System.Drawing.Pen $borderCol, 12
    $g.DrawEllipse($penBorder, 16, 16, 480, 480)

    return @($bmp, $g)
}

function Draw-Star($g, $cx, $cy, $r1, $r2, $points, $fillBrush, $pen) {
    $pts = @()
    $angle = -[Math]::PI / 2
    $step = [Math]::PI / $points
    for ($i = 0; $i -lt ($points * 2); $i++) {
        $r = if ($i % 2 -eq 0) { $r1 } else { $r2 }
        $x = $cx + [Math]::Cos($angle) * $r
        $y = $cy + [Math]::Sin($angle) * $r
        $pts += New-Object System.Drawing.PointF $x, $y
        $angle += $step
    }
    if ($fillBrush -ne $null) {
        $g.FillPolygon($fillBrush, $pts)
    }
    if ($pen -ne $null) {
        $g.DrawPolygon($pen, $pts)
    }
}

# 1. Goddess of Justice
$pair = Create-RoleBase ([System.Drawing.Color]::FromArgb(255, 255, 215, 100)) ([System.Drawing.Color]::FromArgb(255, 180, 80, 0)) ([System.Drawing.Color]::FromArgb(255, 255, 220, 150))
$bmp = $pair[0]; $g = $pair[1]
$goldPen = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(255, 255, 230, 160)), 8
$goldBrush = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(255, 255, 210, 100))
$whitePen = New-Object System.Drawing.Pen ([System.Drawing.Color]::White), 6
$whiteBrush = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::White)

# Stand/Pillar
$g.FillRectangle($goldBrush, 240, 180, 32, 210)
$g.FillRectangle($goldBrush, 190, 380, 132, 28)
$g.FillEllipse($goldBrush, 230, 140, 52, 52)
# Beam
$g.DrawLine($goldPen, 110, 210, 402, 210)
# Left scale
$g.DrawLine($whitePen, 110, 210, 70, 290)
$g.DrawLine($whitePen, 110, 210, 150, 290)
$g.FillPie($goldBrush, 50, 280, 120, 70, 0, 180)
# Right scale
$g.DrawLine($whitePen, 402, 210, 362, 290)
$g.DrawLine($whitePen, 402, 210, 442, 290)
$g.FillPie($goldBrush, 342, 280, 120, 70, 0, 180)
# Crown on top
Draw-Star $g 256 105 35 15 5 $whiteBrush $goldPen
$bmp.Save("$outDir\goddess_of_justice.png", [System.Drawing.Imaging.ImageFormat]::Png)

# 2. Lovers
$pair = Create-RoleBase ([System.Drawing.Color]::FromArgb(255, 255, 140, 180)) ([System.Drawing.Color]::FromArgb(255, 150, 20, 70)) ([System.Drawing.Color]::FromArgb(255, 255, 200, 220))
$bmp = $pair[0]; $g = $pair[1]
$pinkPen = New-Object System.Drawing.Pen ([System.Drawing.Color]::White), 8
$pinkBrush = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(255, 255, 60, 120))
$pinkBrush2 = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(255, 255, 130, 170))

# Left Heart
$path1 = New-Object System.Drawing.Drawing2D.GraphicsPath
$path1.AddBezier(190, 270, 130, 160, 80, 230, 190, 340)
$path1.AddBezier(190, 340, 300, 230, 250, 160, 190, 270)
$g.FillPath($pinkBrush, $path1)
$g.DrawPath($pinkPen, $path1)

# Right Heart (overlapping)
$path2 = New-Object System.Drawing.Drawing2D.GraphicsPath
$path2.AddBezier(320, 270, 260, 160, 210, 230, 320, 340)
$path2.AddBezier(320, 340, 430, 230, 380, 160, 320, 270)
$g.FillPath($pinkBrush2, $path2)
$g.DrawPath($pinkPen, $path2)

# Sparkling stars around
Draw-Star $g 256 120 22 9 4 $whiteBrush $null
Draw-Star $g 120 140 16 6 4 $whiteBrush $null
Draw-Star $g 390 140 18 7 4 $whiteBrush $null
$bmp.Save("$outDir\lovers.png", [System.Drawing.Imaging.ImageFormat]::Png)

# 3. Mr Meme
$pair = Create-RoleBase ([System.Drawing.Color]::FromArgb(255, 200, 140, 255)) ([System.Drawing.Color]::FromArgb(255, 80, 20, 120)) ([System.Drawing.Color]::FromArgb(255, 230, 180, 255))
$bmp = $pair[0]; $g = $pair[1]
$purplePen = New-Object System.Drawing.Pen ([System.Drawing.Color]::White), 6
$purpleBrush = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(255, 240, 240, 255))
$blackBrush = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(255, 50, 20, 80))

# Left Mask (Happy)
$g.FillEllipse($purpleBrush, 100, 160, 150, 200)
$g.DrawEllipse($purplePen, 100, 160, 150, 200)
$g.FillEllipse($blackBrush, 135, 210, 24, 30)
$g.FillEllipse($blackBrush, 190, 210, 24, 30)
$g.DrawArc((New-Object System.Drawing.Pen $blackBrush, 7), 135, 260, 80, 60, 0, 180)

# Right Mask (Surprised/Meme)
$g.FillEllipse($purpleBrush, 260, 160, 150, 200)
$g.DrawEllipse($purplePen, 260, 160, 150, 200)
$g.FillEllipse($blackBrush, 295, 210, 24, 30)
$g.FillEllipse($blackBrush, 350, 210, 24, 30)
$g.FillEllipse($blackBrush, 320, 275, 34, 44)

# Gesture Hand lines
$g.DrawArc((New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(255, 255, 220, 100)), 8), 160, 360, 192, 70, 180, 180)
$bmp.Save("$outDir\mr_meme.png", [System.Drawing.Imaging.ImageFormat]::Png)

# 4. Revenger
$pair = Create-RoleBase ([System.Drawing.Color]::FromArgb(255, 255, 120, 100)) ([System.Drawing.Color]::FromArgb(255, 140, 20, 10)) ([System.Drawing.Color]::FromArgb(255, 255, 180, 160))
$bmp = $pair[0]; $g = $pair[1]
$redPen = New-Object System.Drawing.Pen ([System.Drawing.Color]::White), 6
$redBrush = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(255, 220, 40, 20))
$yellowBrush = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(255, 255, 210, 0))

# Vengeance Shield
$g.FillPolygon($redBrush, @(
    (New-Object System.Drawing.PointF 256, 100),
    (New-Object System.Drawing.PointF 400, 140),
    (New-Object System.Drawing.PointF 380, 330),
    (New-Object System.Drawing.PointF 256, 420),
    (New-Object System.Drawing.PointF 132, 330),
    (New-Object System.Drawing.PointF 112, 140)
))
$g.DrawPolygon($redPen, @(
    (New-Object System.Drawing.PointF 256, 100),
    (New-Object System.Drawing.PointF 400, 140),
    (New-Object System.Drawing.PointF 380, 330),
    (New-Object System.Drawing.PointF 256, 420),
    (New-Object System.Drawing.PointF 132, 330),
    (New-Object System.Drawing.PointF 112, 140)
))

# Fiery Lightning Bolt
$lightningPts = @(
    (New-Object System.Drawing.PointF 275, 140),
    (New-Object System.Drawing.PointF 215, 250),
    (New-Object System.Drawing.PointF 265, 250),
    (New-Object System.Drawing.PointF 235, 370),
    (New-Object System.Drawing.PointF 305, 240),
    (New-Object System.Drawing.PointF 255, 240)
)
$g.FillPolygon($yellowBrush, $lightningPts)
$g.DrawPolygon($redPen, $lightningPts)
$bmp.Save("$outDir\revenger.png", [System.Drawing.Imaging.ImageFormat]::Png)

# 5. Duelists
$pair = Create-RoleBase ([System.Drawing.Color]::FromArgb(255, 120, 180, 255)) ([System.Drawing.Color]::FromArgb(255, 10, 50, 130)) ([System.Drawing.Color]::FromArgb(255, 180, 220, 255))
$bmp = $pair[0]; $g = $pair[1]
$bluePen = New-Object System.Drawing.Pen ([System.Drawing.Color]::White), 10
$swordBrush = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(255, 230, 240, 255))
$hiltBrush = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(255, 255, 200, 50))

# Sword 1 (\)
$g.DrawLine($bluePen, 120, 120, 392, 392)
$g.FillEllipse($hiltBrush, 100, 100, 44, 44)
$g.FillRectangle($hiltBrush, 130, 140, 40, 14)

# Sword 2 (/)
$g.DrawLine($bluePen, 392, 120, 120, 392)
$g.FillEllipse($hiltBrush, 368, 100, 44, 44)
$g.FillRectangle($hiltBrush, 342, 140, 40, 14)

# Clash Spark in center
Draw-Star $g 256 256 50 18 8 $hiltBrush (New-Object System.Drawing.Pen ([System.Drawing.Color]::White), 4)
$bmp.Save("$outDir\duelists.png", [System.Drawing.Imaging.ImageFormat]::Png)

# 6. Ghost
$pair = Create-RoleBase ([System.Drawing.Color]::FromArgb(255, 180, 170, 255)) ([System.Drawing.Color]::FromArgb(255, 40, 30, 90)) ([System.Drawing.Color]::FromArgb(255, 210, 200, 255))
$bmp = $pair[0]; $g = $pair[1]
$ghostBrush = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(220, 245, 245, 255))
$ghostPen = New-Object System.Drawing.Pen ([System.Drawing.Color]::White), 6
$eyeBrush = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(255, 40, 30, 90))

# Floating Ghost Body
$pathGhost = New-Object System.Drawing.Drawing2D.GraphicsPath
$pathGhost.AddArc(156, 120, 200, 200, 180, 180) # Head curve
$pathGhost.AddLine(356, 220, 356, 360)
# Wavy bottom
$pathGhost.AddCurve(@(
    (New-Object System.Drawing.PointF 356, 360),
    (New-Object System.Drawing.PointF 322, 390),
    (New-Object System.Drawing.PointF 288, 360),
    (New-Object System.Drawing.PointF 256, 390),
    (New-Object System.Drawing.PointF 224, 360),
    (New-Object System.Drawing.PointF 190, 390),
    (New-Object System.Drawing.PointF 156, 360)
))
$pathGhost.AddLine(156, 360, 156, 220)
$g.FillPath($ghostBrush, $pathGhost)
$g.DrawPath($ghostPen, $pathGhost)

# Big cute ghost eyes
$g.FillEllipse($eyeBrush, 210, 200, 26, 34)
$g.FillEllipse($eyeBrush, 276, 200, 26, 34)
$g.FillEllipse($whiteBrush, 216, 206, 10, 12)
$g.FillEllipse($whiteBrush, 282, 206, 10, 12)
$bmp.Save("$outDir\ghost.png", [System.Drawing.Imaging.ImageFormat]::Png)

# 7. Falafel Vendor
$pair = Create-RoleBase ([System.Drawing.Color]::FromArgb(255, 150, 220, 140)) ([System.Drawing.Color]::FromArgb(255, 20, 90, 40)) ([System.Drawing.Color]::FromArgb(255, 190, 250, 180))
$bmp = $pair[0]; $g = $pair[1]
$cartBrush = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(255, 220, 150, 60))
$falafelBrush = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(255, 140, 80, 20))
$greenPen = New-Object System.Drawing.Pen ([System.Drawing.Color]::White), 6

# Bowl / Cart
$g.FillPie($cartBrush, 126, 220, 260, 180, 0, 180)
$g.DrawPie($greenPen, 126, 220, 260, 180, 0, 180)

# Golden crispy falafel balls
$g.FillEllipse($falafelBrush, 160, 190, 60, 60)
$g.DrawEllipse($greenPen, 160, 190, 60, 60)
$g.FillEllipse($falafelBrush, 226, 170, 60, 60)
$g.DrawEllipse($greenPen, 226, 170, 60, 60)
$g.FillEllipse($falafelBrush, 292, 190, 60, 60)
$g.DrawEllipse($greenPen, 292, 190, 60, 60)

# Chef Hat on top
$g.FillEllipse($whiteBrush, 216, 100, 80, 70)
$g.DrawEllipse($greenPen, 216, 100, 80, 70)
$bmp.Save("$outDir\falafel_vendor.png", [System.Drawing.Imaging.ImageFormat]::Png)

# 8. Boomerang
$pair = Create-RoleBase ([System.Drawing.Color]::FromArgb(255, 120, 230, 230)) ([System.Drawing.Color]::FromArgb(255, 0, 90, 100)) ([System.Drawing.Color]::FromArgb(255, 180, 255, 255))
$bmp = $pair[0]; $g = $pair[1]
$bmrBrush = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(255, 0, 170, 180))
$bmrPen = New-Object System.Drawing.Pen ([System.Drawing.Color]::White), 10

# Boomerang Curved V Shape
$pathBmr = New-Object System.Drawing.Drawing2D.GraphicsPath
$pathBmr.AddCurve(@(
    (New-Object System.Drawing.PointF 120, 360),
    (New-Object System.Drawing.PointF 256, 130),
    (New-Object System.Drawing.PointF 392, 360),
    (New-Object System.Drawing.PointF 340, 380),
    (New-Object System.Drawing.PointF 256, 210),
    (New-Object System.Drawing.PointF 170, 380)
), 0.5)
$pathBmr.CloseFigure()
$g.FillPath($bmrBrush, $pathBmr)
$g.DrawPath($bmrPen, $pathBmr)

# Motion swoosh arc
$g.DrawArc((New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(255, 255, 220, 100)), 6), 90, 90, 332, 332, 200, 140)
$bmp.Save("$outDir\boomerang.png", [System.Drawing.Imaging.ImageFormat]::Png)

# 9. Joy Fool
$pair = Create-RoleBase ([System.Drawing.Color]::FromArgb(255, 255, 210, 110)) ([System.Drawing.Color]::FromArgb(255, 190, 110, 0)) ([System.Drawing.Color]::FromArgb(255, 255, 235, 160))
$bmp = $pair[0]; $g = $pair[1]
$jesterBrush1 = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(255, 240, 50, 90))
$jesterBrush2 = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(255, 50, 130, 240))
$jesterBrush3 = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(255, 255, 200, 0))
$foolPen = New-Object System.Drawing.Pen ([System.Drawing.Color]::White), 6

# Jester Hat 3 Peaks
# Left peak
$g.FillPolygon($jesterBrush1, @((New-Object System.Drawing.PointF 256, 260), (New-Object System.Drawing.PointF 180, 240), (New-Object System.Drawing.PointF 100, 150), (New-Object System.Drawing.PointF 160, 300)))
$g.DrawPolygon($foolPen, @((New-Object System.Drawing.PointF 256, 260), (New-Object System.Drawing.PointF 180, 240), (New-Object System.Drawing.PointF 100, 150), (New-Object System.Drawing.PointF 160, 300)))
# Center peak
$g.FillPolygon($jesterBrush2, @((New-Object System.Drawing.PointF 190, 250), (New-Object System.Drawing.PointF 256, 100), (New-Object System.Drawing.PointF 322, 250)))
$g.DrawPolygon($foolPen, @((New-Object System.Drawing.PointF 190, 250), (New-Object System.Drawing.PointF 256, 100), (New-Object System.Drawing.PointF 322, 250)))
# Right peak
$g.FillPolygon($jesterBrush3, @((New-Object System.Drawing.PointF 256, 260), (New-Object System.Drawing.PointF 332, 240), (New-Object System.Drawing.PointF 412, 150), (New-Object System.Drawing.PointF 352, 300)))
$g.DrawPolygon($foolPen, @((New-Object System.Drawing.PointF 256, 260), (New-Object System.Drawing.PointF 332, 240), (New-Object System.Drawing.PointF 412, 150), (New-Object System.Drawing.PointF 352, 300)))

# Jester Bell Balls
$g.FillEllipse($whiteBrush, 85, 135, 30, 30); $g.DrawEllipse($foolPen, 85, 135, 30, 30)
$g.FillEllipse($whiteBrush, 241, 85, 30, 30); $g.DrawEllipse($foolPen, 241, 85, 30, 30)
$g.FillEllipse($whiteBrush, 397, 135, 30, 30); $g.DrawEllipse($foolPen, 397, 135, 30, 30)

# Big Laughing Mouth
$g.FillPie((New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(255, 50, 30, 10))), 160, 290, 192, 120, 0, 180)
$g.DrawPie($foolPen, 160, 290, 192, 120, 0, 180)
$bmp.Save("$outDir\joy_fool.png", [System.Drawing.Imaging.ImageFormat]::Png)

# 10. Civil
$pair = Create-RoleBase ([System.Drawing.Color]::FromArgb(255, 140, 210, 120)) ([System.Drawing.Color]::FromArgb(255, 20, 80, 30)) ([System.Drawing.Color]::FromArgb(255, 180, 240, 160))
$bmp = $pair[0]; $g = $pair[1]
$civilBrush = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(255, 35, 140, 65))
$civilPen = New-Object System.Drawing.Pen ([System.Drawing.Color]::White), 10
# Citizen Shield with Checkmark
$g.FillPolygon($civilBrush, @((New-Object System.Drawing.PointF 256, 110), (New-Object System.Drawing.PointF 380, 150), (New-Object System.Drawing.PointF 360, 330), (New-Object System.Drawing.PointF 256, 410), (New-Object System.Drawing.PointF 152, 330), (New-Object System.Drawing.PointF 132, 150)))
$g.DrawPolygon($civilPen, @((New-Object System.Drawing.PointF 256, 110), (New-Object System.Drawing.PointF 380, 150), (New-Object System.Drawing.PointF 360, 330), (New-Object System.Drawing.PointF 256, 410), (New-Object System.Drawing.PointF 152, 330), (New-Object System.Drawing.PointF 132, 150)))
$g.DrawLines((New-Object System.Drawing.Pen ([System.Drawing.Color]::White), 16), @((New-Object System.Drawing.PointF 195, 250), (New-Object System.Drawing.PointF 240, 300), (New-Object System.Drawing.PointF 320, 200)))
$bmp.Save("$outDir\civil.png", [System.Drawing.Imaging.ImageFormat]::Png)

# 11. Undercover
$pair = Create-RoleBase ([System.Drawing.Color]::FromArgb(255, 255, 120, 110)) ([System.Drawing.Color]::FromArgb(255, 110, 20, 20)) ([System.Drawing.Color]::FromArgb(255, 255, 170, 160))
$bmp = $pair[0]; $g = $pair[1]
$spyPen = New-Object System.Drawing.Pen ([System.Drawing.Color]::White), 6
$spyBrush = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(255, 30, 20, 30))
# Fedora Hat
$g.FillEllipse($spyBrush, 110, 190, 292, 70)
$g.DrawEllipse($spyPen, 110, 190, 292, 70)
$g.FillPie($spyBrush, 170, 100, 172, 150, 180, 180)
$g.DrawPie($spyPen, 170, 100, 172, 150, 180, 180)
# Sunglasses
$g.FillRectangle($spyBrush, 170, 270, 75, 45)
$g.FillRectangle($spyBrush, 267, 270, 75, 45)
$g.DrawLine((New-Object System.Drawing.Pen ([System.Drawing.Color]::White), 8), 240, 280, 272, 280)
$bmp.Save("$outDir\undercover.png", [System.Drawing.Imaging.ImageFormat]::Png)

# 12. Mr White
$pair = Create-RoleBase ([System.Drawing.Color]::FromArgb(255, 255, 230, 140)) ([System.Drawing.Color]::FromArgb(255, 170, 110, 0)) ([System.Drawing.Color]::FromArgb(255, 255, 245, 180))
$bmp = $pair[0]; $g = $pair[1]
$mwBrush = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(255, 255, 255, 255))
$mwPen = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(255, 170, 110, 0)), 8
# Mysterious Head Outline
$g.FillEllipse($mwBrush, 176, 110, 160, 190)
$g.DrawEllipse($mwPen, 176, 110, 160, 190)
# Shoulder Base
$g.FillPie($mwBrush, 126, 260, 260, 160, 180, 180)
$g.DrawPie($mwPen, 126, 260, 260, 160, 180, 180)
# Glowing Question Mark on Face
$font = [System.Drawing.Font]::new("Segoe UI", [float]85.0, [System.Drawing.FontStyle]::Bold)
$g.DrawString("?", $font, (New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(255, 190, 100, 0))), 218, 130)
$bmp.Save("$outDir\mr_white.png", [System.Drawing.Imaging.ImageFormat]::Png)

Write-Host "Generated all 12 role image files successfully in $outDir"
