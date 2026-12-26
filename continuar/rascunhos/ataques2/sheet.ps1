param([string]$Out)
Add-Type -AssemblyName System.Drawing
$dir = "C:\Users\gabri\AppData\Local\Temp\claude\s\740198789590\scratchpad\ataques2\out"
$a = [char]0xE7; $o = [char]0xE3; $u = [char]0xE9; $oo = [char]0xE7 + [char]0xE3 + "o"
$names = @(
	"Guerreiro  -  Corte do Inverno (Gelo)",
	("Guerreiro  -  Cora" + $oo + " em Chamas (queima em volta)"),
	"Guerreiro  -  Passo do Nada (Vazio)",
	"Mago  -  Nova Congelante (Gelo)",
	"Mago  -  Muralha de Brasas (Fogo)",
	("Arqueiro  -  Salto do Falc" + $o + "o (Safira)"),
	"Arqueiro  -  Armadilha de Gelo",
	("Guardi" + $o + "o  -  Batida de Escudo (A" + $a + "o)"),
	("Guardi" + $o + "o  -  Avalanche (Gelo)"),
	("Guardi" + $o + "o  -  Carga Trovejante (Raio)")
)
$w = 960; $h = 320; $bar = 34
$sheet = New-Object System.Drawing.Bitmap ($w * 2 + 12), (($h + $bar + 8) * 5)
$g = [System.Drawing.Graphics]::FromImage($sheet)
$g.Clear([System.Drawing.Color]::FromArgb(16, 14, 26))
$g.TextRenderingHint = "AntiAliasGridFit"
$font = New-Object System.Drawing.Font "Segoe UI", 15, ([System.Drawing.FontStyle]::Bold)
for ($i = 0; $i -lt 10; $i++) {
	$x = ($i % 2) * ($w + 12); $y = [Math]::Floor($i / 2) * ($h + $bar + 8)
	$g.DrawString($names[$i], $font, [System.Drawing.Brushes]::White, ($x + 8), ($y + 3))
	$picture = [System.Drawing.Image]::FromFile("$dir\F$($i + 1).png")
	$g.DrawImage($picture, $x, ($y + $bar), $w, $h)
	$picture.Dispose()
}
$sheet.Save($Out, [System.Drawing.Imaging.ImageFormat]::Png)
$g.Dispose(); $sheet.Dispose()
