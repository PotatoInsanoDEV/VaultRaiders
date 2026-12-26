param($spec, $out, $cols = 4)
Add-Type -AssemblyName System.Drawing
$S = 'C:/Users/gabri/AppData/Local/Temp/claude/s/740198789590/scratchpad/mage_skills'
$items = Get-Content -Encoding UTF8 $spec
$rows = [math]::Ceiling($items.Count / $cols)
$bmp = New-Object System.Drawing.Bitmap (400 * $cols), (300 * $rows)
$g = [System.Drawing.Graphics]::FromImage($bmp); $g.SmoothingMode = 'AntiAlias'; $g.TextRenderingHint = 'AntiAlias'
$n = 0
foreach ($line in $items) {
  $f = $line.Split('|') # file | index | label
  $img = [System.Drawing.Image]::FromFile("$S/$($f[0]).png")
  $x = 400 * ($n % $cols); $y = 300 * [math]::Floor($n / $cols)
  $g.DrawImage($img, (New-Object System.Drawing.Rectangle $x, $y, 400, 300), (New-Object System.Drawing.Rectangle 0, (300 * [int]$f[1]), 400, 300), 'Pixel')
  $path = New-Object System.Drawing.Drawing2D.GraphicsPath
  $path.AddString($f[2], (New-Object System.Drawing.FontFamily 'Segoe UI'), 1, 20, (New-Object System.Drawing.PointF ($x + 8), ($y + 266)), [System.Drawing.StringFormat]::GenericDefault)
  $pen = New-Object System.Drawing.Pen ([System.Drawing.Color]::Black), 5; $pen.LineJoin = 'Round'
  $g.DrawPath($pen, $path); $g.FillPath([System.Drawing.Brushes]::White, $path)
  $img.Dispose(); $n++
}
$bmp.Save($out, [System.Drawing.Imaging.ImageFormat]::Png)
