'use strict';
// 把 DSH-Go/Uyfonts11.ttf 放进工程 Resources，打包进 App bundle
const fs = require('fs');
const path = require('path');
const root = path.resolve(__dirname, '..');            // .../DSWatermark
const drop = path.resolve(root, '..');                 // .../DSH-Go
const resDir = path.join(root, 'DSWatermark', 'Resources');
const target = path.join(resDir, 'Uyfonts11.ttf');

if (!fs.existsSync(target)) {
  const candidates = ['Uyfonts11.ttf', 'Uyfonts11.TTF', 'uyfonts11.ttf'];
  const hit = candidates.find(n => fs.existsSync(path.join(drop, n)));
  if (!hit) {
    console.log('· 没找到字体：请把 Uyfonts11.ttf 放到 DSH-Go 目录后重试');
    process.exit(0);
  }
  fs.mkdirSync(resDir, { recursive: true });
  fs.copyFileSync(path.join(drop, hit), target);
}
const size = fs.statSync(target).size;
const buf = fs.readFileSync(target);
console.log('✓ Resources/Uyfonts11.ttf', (size / 1024).toFixed(0) + 'KB', 'ttf:', buf.subarray(0, 4).toString('hex'));
