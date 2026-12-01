param(
  [Parameter(Mandatory=$true)][string]$Path,
  [int]$MinBrightness = 210,
  [int]$MaxSpread = 42
)

$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.Drawing

$code = @"
using System;
using System.Drawing;
using System.Drawing.Imaging;
using System.IO;
using System.Collections.Generic;

public static class AlphaCut
{
    public static void Run(string path, int minBrightness, int maxSpread)
    {
        byte[] raw = File.ReadAllBytes(path);
        int w, h;
        Bitmap bmp;
        using (var ms = new MemoryStream(raw))
        using (var src = new Bitmap(ms))
        {
            w = src.Width; h = src.Height;
            bmp = new Bitmap(w, h, PixelFormat.Format32bppArgb);
            using (var g = Graphics.FromImage(bmp)) { g.DrawImage(src, 0, 0, w, h); }
        }

        var data = bmp.LockBits(new Rectangle(0, 0, w, h), ImageLockMode.ReadWrite, PixelFormat.Format32bppArgb);
        int stride = data.Stride;
        var bytes = new byte[stride * h];
        System.Runtime.InteropServices.Marshal.Copy(data.Scan0, bytes, 0, bytes.Length);

        var seen = new bool[w * h];
        var stack = new Stack<int>();
        for (int x = 0; x < w; x++) { stack.Push(x); stack.Push((h - 1) * w + x); }
        for (int y = 0; y < h; y++) { stack.Push(y * w); stack.Push(y * w + (w - 1)); }

        while (stack.Count > 0)
        {
            int idx = stack.Pop();
            if (seen[idx]) continue;
            seen[idx] = true;

            int px = idx % w, py = idx / w;
            int o = py * stride + px * 4;
            byte bl = bytes[o], gr = bytes[o + 1], rd = bytes[o + 2];
            int mn = Math.Min(rd, Math.Min(gr, bl));
            int mx = Math.Max(rd, Math.Max(gr, bl));
            if (mn < minBrightness || (mx - mn) > maxSpread) continue;

            bytes[o + 3] = 0;

            if (px + 1 < w) stack.Push(idx + 1);
            if (px - 1 >= 0) stack.Push(idx - 1);
            if (py + 1 < h) stack.Push(idx + w);
            if (py - 1 >= 0) stack.Push(idx - w);
        }

        System.Runtime.InteropServices.Marshal.Copy(bytes, 0, data.Scan0, bytes.Length);
        bmp.UnlockBits(data);

        string tmp = path + ".tmp.png";
        bmp.Save(tmp, ImageFormat.Png);
        bmp.Dispose();
        File.Delete(path);
        File.Move(tmp, path);
    }
}
"@

if (-not ("AlphaCut" -as [type])) { Add-Type -TypeDefinition $code -ReferencedAssemblies System.Drawing }

$full = (Resolve-Path $Path).Path
[AlphaCut]::Run($full, $MinBrightness, $MaxSpread)
Write-Host "alpha applied: $full"
