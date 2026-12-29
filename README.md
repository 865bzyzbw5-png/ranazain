# ranazain

Muhammad Zain — Software Engineer portfolio.

A dark gothic personal portfolio based on the provided template.

## Files
- `index.html` — page content
- `style.css` — styling
- `images/vampire-placeholder.jpg` — temporary placeholder portrait

## Photo
- `images/me.jpg` is your processed portrait, cropped to 4:5 and color-graded to match the dark gothic/crimson theme.
- To reprocess with a tighter or looser zoom:
  `powershell -NoProfile -ExecutionPolicy Bypass -File process-image.ps1 -Zoom 1.5`
  (current `-Zoom 1.25`; use `1.0` for no zoom, higher values zoom further)
- `CropTopBias` (0 by default) shifts the vertical crop toward the top if needed.
- Current source: `C:\My Project\Project 1\Nighttime Marlboro Motorcycle Street Scene.png` (processed with `-Zoom 1.0`)

## Customize content
- Projects: edit the six `<article class="project-card">` blocks in `index.html` (NovaCart, Chrono, Pulse Dashboard, Skycast, Vault, Chatter).
- Nav brand: `ZAIN` in Cinzel serif with a crimson accent bar.
- Contact email: `mzainrana@outlook.com`
- Instagram: `https://instagram.com/zayn10__x`

## Deploy to Vercel
1. Create a GitHub repo and push this `portfolio` folder to it.
2. Go to https://vercel.com, sign in with GitHub, and choose **Add New → Project**.
3. Import the repo. Vercel auto-detects plain HTML/CSS (no build command needed).
4. Click **Deploy**.
