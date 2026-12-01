const fs = require('fs');
const path = require('path');
const { execFileSync } = require('child_process');

const edge = 'C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe';
const root = 'C:\\Users\\fou40\\Documents\\GitHub\\Piko';
const previewDir = path.join(root, 'assets', 'images', 'style', 'preview');

const stickers = [
  'sticker_bed',
  'sticker_coconut_tree',
  'sticker_crab',
  'sticker_puppy',
  'sticker_rainbow',
  'sticker_sofa',
  'sticker_cat',
  'sticker_duck',
  'sticker_ball',
  'sticker_flower',
  'sticker_house_small',
  'sticker_balloon',
  'sticker_car',
  'sticker_sun',
];

const items = stickers
  .map((name) => ({ name, svg: path.join(root, 'assets', 'images', 'stickers', 'svg', name + '.svg'), w: 256, h: 256 }))
  .concat([
    { name: 'dpad', svg: path.join(root, 'assets', 'images', 'ui', 'svg', 'dpad.svg'), w: 256, h: 256 },
    { name: 'panel_sticker_bar', svg: path.join(root, 'assets', 'images', 'ui', 'svg', 'panel_sticker_bar.svg'), w: 320, h: 120 },
  ]);

for (const item of items) {
  if (!fs.existsSync(item.svg)) {
    console.log('Skip (missing):', item.name);
    continue;
  }
  const htmlPath = path.join(previewDir, item.name + '.html');
  const pngPath = path.join(previewDir, item.name + '.png');
  const svgUrl = 'file:///' + item.svg.replace(/\\/g, '/');
  const htmlUrl = 'file:///' + htmlPath.replace(/\\/g, '/');
  const html = `<html><body style='margin:0;background:#FFF8E7'><img src='${svgUrl}' width=${item.w} height=${item.h} style='display:block'></body></html>`;
  fs.writeFileSync(htmlPath, html, 'utf8');
  execFileSync(edge, [
    '--headless',
    '--disable-gpu',
    '--hide-scrollbars',
    '--force-device-scale-factor=1',
    '--window-size=' + item.w + ',' + item.h,
    '--screenshot=' + pngPath,
    htmlUrl
  ], { stdio: 'inherit' });
  console.log('Rendered:', item.name);
}
