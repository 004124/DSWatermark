'use strict';
/*
 * 把 DSH-Go 目录里的两张赞赏码图片装进 App（内置，不依赖用户相册）
 *   用法：在 DSH-Go 里放好 qr_alipay.jpg / qr_wechat.jpg（或 png），然后
 *         node tools/import_qr.js
 */
const fs = require('fs');
const path = require('path');

const root = path.resolve(__dirname, '..');              // .../DSWatermark
const drop = path.resolve(root, '..');                   // .../DSH-Go
const assets = path.join(root, 'DSWatermark', 'Assets.xcassets');

const slots = [
  { name: 'qr_alipay', candidates: ['qr_alipay.jpg', 'qr_alipay.jpeg', 'qr_alipay.png', '支付宝.jpg', '支付宝.png'] },
  { name: 'qr_wechat', candidates: ['qr_wechat.jpg', 'qr_wechat.jpeg', 'qr_wechat.png', '微信.jpg', '微信.png'] }
];

if (!fs.existsSync(drop)) {
  console.error('找不到投放目录', drop);
  process.exit(1);
}

const dropped = fs.readdirSync(drop);
let installed = 0;

for (const slot of slots) {
  const hit = slot.candidates.find(name => dropped.includes(name));
  if (!hit) {
    console.log('· 缺少', slot.name, '（在 DSH-Go 里放', slot.candidates[0], '）');
    continue;
  }

  const ext = path.extname(hit).toLowerCase();
  const setDir = path.join(assets, slot.name + '.imageset');
  fs.mkdirSync(setDir, { recursive: true });
  for (const old of fs.readdirSync(setDir)) fs.unlinkSync(path.join(setDir, old));

  const fileName = slot.name + ext;
  fs.copyFileSync(path.join(drop, hit), path.join(setDir, fileName));

  fs.writeFileSync(path.join(setDir, 'Contents.json'), JSON.stringify({
    images: [{ filename: fileName, idiom: 'universal' }],
    info: { author: 'xcode', version: 1 }
  }, null, 2));

  const size = (fs.statSync(path.join(setDir, fileName)).size / 1024).toFixed(0);
  console.log('✓', slot.name, '<-', hit, size + 'KB');
  installed++;
}

console.log(installed === slots.length
  ? '两张都在位，可以构建了'
  : '还有 ' + (slots.length - installed) + ' 张没找到');
