param(
  [string]$Source = "C:\My Project\Project 1\WhatsApp Image 2026-12-30 at 3.04.59 AM.jpeg",
  [string]$Destination = "C:\My Project\Project 1\portfolio\images\me.jpg",
  [int]$CropTopBias = 0,
  [double]$Zoom = 1.25
)

Add-Type -AssemblyName System.Drawing

$csharp = @'
using System;
using System.Drawing;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;

public static class GothicPortrait
{
    public static Bitmap Process(Bitmap src, int cropTopBias, double zoom)
    {
        // Target 4:5 portrait aspect ratio, then zoom in around the upper-center focus point.
        int sw = src.Width;
        int sh = src.Height;
        double target = 4.0 / 5.0;
        int cw, ch, cx, cy;
        if ((double)sw / sh > target)
        {
            ch = sh;
            cw = (int)Math.Round(sh * target);
            cx = (sw - cw) / 2;
            cy = 0;
        }
        else
        {
            cw = sw;
            ch = (int)Math.Round(sw / target);
            cx = 0;
            int slack = sh - ch;
            // Bias crop toward the top (portrait faces) by default.
            cy = Math.Max(0, Math.Min(slack, (int)Math.Round(slack * (0.25 + cropTopBias / 100.0))));
        }

        int outW = cw;
        int outH = ch;

        int cropW = outW;
        int cropH = outH;

        // Zoom: take a smaller 4:5 region centered on the face area and upscale it.
        if (zoom > 1.0)
        {
            cropW = Math.Max(1, (int)Math.Round(outW / zoom));
            cropH = Math.Max(1, (int)Math.Round(outH / zoom));
            double focusX = cx + outW * 0.5;
            double focusY = cy + outH * 0.34;
            cx = (int)Math.Round(focusX - cropW * 0.5);
            cy = (int)Math.Round(focusY - cropH * 0.42);
            cx = Math.Max(0, Math.Min(sw - cropW, cx));
            cy = Math.Max(0, Math.Min(sh - cropH, cy));
        }

        Rectangle crop = new Rectangle(cx, cy, cropW, cropH);
        Bitmap bmp = new Bitmap(outW, outH, PixelFormat.Format24bppRgb);
        using (Graphics g = Graphics.FromImage(bmp))
        {
            g.InterpolationMode = System.Drawing.Drawing2D.InterpolationMode.HighQualityBicubic;
            g.SmoothingMode = System.Drawing.Drawing2D.SmoothingMode.HighQuality;
            g.DrawImage(src, new Rectangle(0, 0, outW, outH), crop, GraphicsUnit.Pixel);
        }

        // Copy original pixels for unsharp mask input
        BitmapData data = bmp.LockBits(new Rectangle(0, 0, cw, ch), ImageLockMode.ReadWrite, PixelFormat.Format24bppRgb);
        int stride = data.Stride;
        byte[] raw = new byte[stride * ch];
        Marshal.Copy(data.Scan0, raw, 0, raw.Length);

        byte[] graded = new byte[raw.Length];
        double saturation = 0.55;   // slightly desaturated gothic look
        double contrast = 1.14;     // deeper shadows / brighter highlights
        double brightness = 0.92;   // darker overall
        double tint = 0.10;         // subtle crimson (#8b0000) color blend
        double vignetteStrength = 0.42;

        double cxNorm = cw * 0.5;
        double cyNorm = ch * 0.42;
        double maxDist = Math.Sqrt(cxNorm * cxNorm + Math.Pow(ch - cyNorm, 2));

        for (int y = 0; y < ch; y++)
        {
            for (int x = 0; x < cw; x++)
            {
                int i = y * stride + x * 3;
                double r = raw[i + 2] / 255.0;
                double g = raw[i + 1] / 255.0;
                double b = raw[i] / 255.0;

                double luma = 0.299 * r + 0.587 * g + 0.114 * b;
                r = luma + saturation * (r - luma);
                g = luma + saturation * (g - luma);
                b = luma + saturation * (b - luma);

                // Contrast + brightness around mid-gray
                r = (r - 0.5) * contrast + 0.5 + (brightness - 1.0) * 0.5;
                g = (g - 0.5) * contrast + 0.5 + (brightness - 1.0) * 0.5;
                b = (b - 0.5) * contrast + 0.5 + (brightness - 1.0) * 0.5;

                // Blend crimson accent more into darker/mid tones (theme #8b0000)
                double shadowWeight = 1.0 - Math.Min(1.0, Math.Max(0.0, luma));
                double t = tint * (0.35 + 0.65 * shadowWeight);
                r = r * (1 - t) + (139 / 255.0) * t;
                g = g * (1 - t);
                b = b * (1 - t);

                // Radial vignette
                double dx = (x - cxNorm) / maxDist;
                double dy = (y - cyNorm) / maxDist;
                double dist = Math.Sqrt(dx * dx + dy * dy);
                double vig = 1.0 - vignetteStrength * Math.Pow(Math.Min(1.0, dist), 2.2);
                r *= vig;
                g *= vig;
                b *= vig;

                graded[i + 2] = (byte)Math.Max(0, Math.Min(255, (int)Math.Round(r * 255)));
                graded[i + 1] = (byte)Math.Max(0, Math.Min(255, (int)Math.Round(g * 255)));
                graded[i] = (byte)Math.Max(0, Math.Min(255, (int)Math.Round(b * 255)));
            }
        }

        // Light unsharp mask for clarity/quality (3x3, amount 0.35)
        double amount = 0.35;
        byte[] sharp = new byte[graded.Length];
        for (int y = 0; y < ch; y++)
        {
            for (int x = 0; x < cw; x++)
            {
                int i = y * stride + x * 3;
                for (int c = 0; c < 3; c++)
                {
                    double center = graded[i + c];
                    double blur = 0;
                    double wsum = 0;
                    for (int ky = -1; ky <= 1; ky++)
                    {
                        int yy = y + ky;
                        if (yy < 0 || yy >= ch) continue;
                        for (int kx = -1; kx <= 1; kx++)
                        {
                            int xx = x + kx;
                            if (xx < 0 || xx >= cw) continue;
                            double w = (kx == 0 && ky == 0) ? 4 : ((kx == 0 || ky == 0) ? 2 : 1);
                            blur += graded[yy * stride + xx * 3 + c] * w;
                            wsum += w;
                        }
                    }
                    blur /= wsum;
                    double v = center + amount * (center - blur);
                    sharp[i + c] = (byte)Math.Max(0, Math.Min(255, (int)Math.Round(v)));
                }
            }
        }

        Marshal.Copy(sharp, 0, data.Scan0, sharp.Length);
        bmp.UnlockBits(data);
        return bmp;
    }
}
'@

Add-Type -TypeDefinition $csharp -ReferencedAssemblies "System.Drawing" -ErrorAction Stop

$sourceImg = [System.Drawing.Image]::FromFile($Source)
$srcBitmap = New-Object System.Drawing.Bitmap($sourceImg)
$processed = [GothicPortrait]::Process($srcBitmap, $CropTopBias, $Zoom)

$dir = Split-Path -Parent $Destination
if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }

$codec = [System.Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object { $_.MimeType -eq 'image/jpeg' } | Select-Object -First 1
$params = New-Object System.Drawing.Imaging.EncoderParameters(1)
$params.Param[0] = New-Object System.Drawing.Imaging.EncoderParameter([System.Drawing.Imaging.Encoder]::Quality, 95L)

$processed.Save($Destination, $codec, $params)
$processed.Dispose()
$srcBitmap.Dispose()
$sourceImg.Dispose()
$params.Dispose()

Write-Output "Saved: $Destination ($((Get-Item $Destination).Length) bytes)"
