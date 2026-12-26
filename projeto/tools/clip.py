# clip.py <out.gif> <delay in 1/100 s> <blob id>...: turns saved screenshots into a GIF
import glob, os, shutil, subprocess, sys, tempfile
base = '\\\\?\\' + os.path.expanduser('~') + '\\.claude\\projects'
files = {}
for folder, _, names in os.walk(base):
    if folder.endswith('tool-results'):
        for n in names:
            files[n] = os.path.join(folder, n)
work = tempfile.mkdtemp()
for i, blob in enumerate(sys.argv[3:]):
    hit = [p for n, p in files.items() if blob in n]
    shutil.copy(hit[0], os.path.join(work, 'f%03d.jpg' % i))
ps = "Add-Type -A System.Drawing; Get-ChildItem '%s\\*.jpg' | ForEach-Object { $a=[Drawing.Image]::FromFile($_.FullName); $b=New-Object Drawing.Bitmap $a.Width,$a.Height,([Drawing.Imaging.PixelFormat]::Format24bppRgb); $g=[Drawing.Graphics]::FromImage($b); $g.DrawImage($a,0,0,$a.Width,$a.Height); $b.Save(($_.FullName -replace 'jpg$','bmp'),[Drawing.Imaging.ImageFormat]::Bmp); $g.Dispose(); $b.Dispose(); $a.Dispose() }" % work
subprocess.run(['powershell', '-NoProfile', '-Command', ps], check=True)
subprocess.run([sys.executable, os.path.join(os.path.dirname(__file__), 'make_gif.py'), work, sys.argv[1], sys.argv[2]], check=True)
shutil.rmtree(work)
