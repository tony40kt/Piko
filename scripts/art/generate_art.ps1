param(
  [string]$Only = "",
  [int]$Steps = 6,
  [double]$Cfg = 1.8,
  [switch]$SkipAlpha,
  [string]$Sampler = "dpmpp_2m",
  [string]$Scheduler = "karras",
  [int]$Seed = 4242
)

$ErrorActionPreference = "Stop"
$root = "C:\Users\fou40\Documents\GitHub\Piko"
$server = "http://127.0.0.1:8188"
$ckpt = "sd_xl_turbo_1.0_fp16.safetensors"
$alphaScript = Join-Path $root "scripts\art\make_alpha.ps1"

$style = "soft watercolour storybook illustration, thick dark brown outline, warm pastel palette, cute rounded shapes, gentle friendly mood, no text"

$negObject = "photo, photorealistic, 3d render, text, letters, numbers, watermark, signature, logo, frame, pattern, repeating, seamless, wallpaper, grid, collage, multiple objects, cluttered background, shadow, ground, floor, table, wood texture, paper texture, grain, noise, blurry, deformed, scary, extra limbs"
$negScene  = "photo, photorealistic, 3d render, text, letters, numbers, watermark, signature, logo, frame, pattern, repeating, wallpaper, grid, collage, cluttered, wood texture, grain, noise, blurry, deformed, scary, extra limbs"

# scene = true -> full bleed scene (no alpha). otherwise single object + alpha cut.
$assets = @(
  @{ name="map_base";            w=1152; h=768;  dir="assets/images/map";      scene=$true;  prompt="a small tropical island seen from above at a slight angle, calm blue sea around it, sandy beach, green forest, wooden pier with a boat, soft clouds, one empty grassy area in the middle, cheerful children map" },
  @{ name="house_interior";      w=1152; h=768;  dir="assets/images/map";      scene=$true;  prompt="cutaway view of a two storey house interior, two floors with plain cream walls and wooden floor, completely empty no furniture, windows, warm light" },
  @{ name="house_exterior";      w=1024; h=1024; dir="assets/images/map";      prompt="a colourful two storey cottage, red tile roof, cream walls, blue windows, little chimney" },
  @{ name="map_zone_beach_cloud";w=1024; h=1024; dir="assets/images/map";      prompt="a fluffy grey cloud with a small cute padlock in the middle" },
  @{ name="map_zone_forest_cloud";w=1024;h=1024; dir="assets/images/map";      prompt="a fluffy grey cloud with a small cute padlock in the middle" },
  @{ name="map_zone_pier_cloud"; w=1024; h=1024; dir="assets/images/map";      prompt="a fluffy grey cloud with a small cute padlock in the middle" },
  @{ name="map_zone_sky_cloud";  w=1024; h=1024; dir="assets/images/map";      prompt="a fluffy grey cloud with a small cute padlock in the middle" },
  @{ name="btn_arrow_toggle";    w=768;  h=768;  dir="assets/images/ui";       prompt="a round button with a simple upward arrow" },
  @{ name="panel_sticker_bar";   w=1024; h=384;  dir="assets/images/ui";       prompt="a long horizontal rounded rectangle panel, cream colour with yellow border, empty" },
  @{ name="icon_coin";           w=768;  h=768;  dir="assets/images/ui";       prompt="a shiny gold coin with a star engraved" },
  @{ name="icon_trash";          w=768;  h=768;  dir="assets/images/ui";       prompt="a cute trash bin with a smiling face, coral red" },
  @{ name="apple";               w=768;  h=768;  dir="assets/images/quiz";     prompt="one red apple" },
  @{ name="dog";                 w=768;  h=768;  dir="assets/images/quiz";     prompt="one puppy sitting" },
  @{ name="cat";                 w=768;  h=768;  dir="assets/images/quiz";     prompt="one kitten sitting" },
  @{ name="bird";                w=768;  h=768;  dir="assets/images/quiz";     prompt="one small bird" },
  @{ name="three_stars";         w=768;  h=768;  dir="assets/images/quiz";     prompt="three yellow stars side by side" },
  @{ name="sticker_sofa";        w=768;  h=768;  dir="assets/images/stickers"; prompt="one sofa with cushions, coral and cream" },
  @{ name="sticker_bed";         w=768;  h=768;  dir="assets/images/stickers"; prompt="one single bed with blanket and pillow, mint green" },
  @{ name="sticker_dog";         w=768;  h=768;  dir="assets/images/stickers"; prompt="one puppy sitting" },
  @{ name="sticker_crab";        w=768;  h=768;  dir="assets/images/stickers"; prompt="one crab with big claws, coral red" },
  @{ name="sticker_rainbow";     w=768;  h=768;  dir="assets/images/stickers"; prompt="one rainbow with two small clouds" },
  @{ name="sticker_coconut_tree";w=768;  h=768;  dir="assets/images/stickers"; prompt="one coconut palm tree" }
)

function Queue-Job($asset) {
  if ($asset.scene) {
    $pos = $style + ", " + $asset.prompt
    $negText = $negScene
  } else {
    $pos = $style + ", " + $asset.prompt + ", single subject in the centre, plain white background, nothing else"
    $negText = $negObject
  }

  $graph = @{
    "3" = @{ class_type="KSampler"; inputs=@{ seed=$Seed; steps=$Steps; cfg=$Cfg; sampler_name=$Sampler; scheduler=$Scheduler; denoise=1.0; model=@("4",0); positive=@("6",0); negative=@("7",0); latent_image=@("5",0) } }
    "4" = @{ class_type="CheckpointLoaderSimple"; inputs=@{ ckpt_name=$ckpt } }
    "5" = @{ class_type="EmptyLatentImage"; inputs=@{ width=$asset.w; height=$asset.h; batch_size=1 } }
    "6" = @{ class_type="CLIPTextEncode"; inputs=@{ text=$pos; clip=@("4",1) } }
    "7" = @{ class_type="CLIPTextEncode"; inputs=@{ text=$negText; clip=@("4",1) } }
    "8" = @{ class_type="VAEDecode"; inputs=@{ samples=@("3",0); vae=@("4",2) } }
    "9" = @{ class_type="SaveImage"; inputs=@{ filename_prefix=("piko_" + $asset.name); images=@("8",0) } }
  }
  $body = @{ prompt = $graph; client_id = "piko-art" } | ConvertTo-Json -Depth 10
  $resp = Invoke-RestMethod -Uri "$server/prompt" -Method Post -ContentType "application/json" -Body $body -TimeoutSec 60
  if ($resp.error) { throw ("queue error: " + ($resp | ConvertTo-Json -Depth 5)) }
  return $resp.prompt_id
}

function Wait-Image($promptId, $asset) {
  for ($i = 0; $i -lt 100; $i++) {
    Start-Sleep -Seconds 2
    try { $h = Invoke-RestMethod -Uri "$server/history/$promptId" -TimeoutSec 20 } catch { continue }
    if ($null -eq $h) { continue }
    $prop = $h.PSObject.Properties[$promptId]
    if ($null -eq $prop) { continue }
    $images = $prop.Value.outputs."9".images
    if (-not $images -or $images.Count -eq 0) { continue }
    $img = $images[0]
    $target = Join-Path $root (Join-Path $asset.dir ($asset.name + ".png"))
    $url = "$server/view?filename=" + [uri]::EscapeDataString($img.filename) + "&subfolder=" + [uri]::EscapeDataString($img.subfolder) + "&type=" + $img.type
    Invoke-WebRequest -Uri $url -OutFile $target -TimeoutSec 120
    return $target
  }
  throw "timeout waiting for $($asset.name)"
}

$done = @()
foreach ($a in $assets) {
  if ($Only -ne "" -and $a.name -ne $Only) { continue }
  Write-Host "generating $($a.name) ..."
  $id = Queue-Job $a
  $path = Wait-Image $id $a
  if (-not $a.scene -and -not $SkipAlpha) {
    & powershell -NoProfile -ExecutionPolicy Bypass -File $alphaScript -Path $path -MinBrightness 195 -MaxSpread 55 | Out-Null
  }
  Write-Host ("  saved " + $path)
  $done += $a.name
}
Write-Host ("DONE: " + ($done -join ", "))
