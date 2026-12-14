'use strict';
// 生成 1024x1024 App 图标（纯 Node，无依赖）
const fs = require('fs');
const zlib = require('zlib');
const path = require('path');

const CRC_TABLE = (() => {
  const t = new Int32Array(256);
  for (let i = 0; i < 256; i++) {
    let c = i;
    for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1;
    t[i] = c;
  }
  return t;
})();
function crc32(buf) {
  let c = -1;
  for (let i = 0; i < buf.length; i++) c = CRC_TABLE[(c ^ buf[i]) & 0xff] ^ (c >>> 8);
  return (c ^ -1) >>> 0;
}
function chunk(type, data) {
  const len = Buffer.alloc(4);
  len.writeUInt32BE(data.length, 0);
  const typeBuf = Buffer.from(type, 'ascii');
  const crcBuf = Buffer.alloc(4);
  crcBuf.writeUInt32BE(crc32(Buffer.concat([typeBuf, data])), 0);
  return Buffer.concat([len, typeBuf, data, crcBuf]);
}
function writePNG(file, w, h, rgba) {
  const ihdr = Buffer.alloc(13);
  ihdr.writeUInt32BE(w, 0);
  ihdr.writeUInt32BE(h, 4);
  ihdr[8] = 8;   // bit depth
  ihdr[9] = 6;   // RGBA
  const raw = Buffer.alloc((w * 4 + 1) * h);
  for (let y = 0; y < h; y++) {
    raw[y * (w * 4 + 1)] = 0;
    rgba.copy(raw, y * (w * 4 + 1) + 1, y * w * 4, (y + 1) * w * 4);
  }
  const png = Buffer.concat([
    Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]),
    chunk('IHDR', ihdr),
    chunk('IDAT', zlib.deflateSync(raw, { level: 9 })),
    chunk('IEND', Buffer.alloc(0)),
  ]);
  fs.writeFileSync(file, png);
  return png.length;
}

const S = 1024;
const buf = Buffer.alloc(S * S * 4);
const clamp = v => Math.max(0, Math.min(1, v));
const mix = (a, b, t) => a + (b - a) * t;
const smooth = (edge0, edge1, x) => {
  const t = clamp((x - edge0) / (edge1 - edge0));
  return t * t * (3 - 2 * t);
};
function radialGlow(x, y, cx, cy, radius, color) {
  const d = Math.hypot(x - cx, y - cy) / radius;
  const a = Math.pow(clamp(1 - d), 2.2);
  return a;
}
// 三角形（播放键）
const T = [[404, 344], [404, 680], [716, 512]];
function inTriangle(px, py) {
  const [a, b, c] = T;
  const s = (a[0] - c[0]) * (py - c[1]) - (a[1] - c[1]) * (px - c[0]);
  const t = (b[0] - a[0]) * (py - a[1]) - (b[1] - a[1]) * (px - a[0]);
  if ((s < 0) !== (t < 0) && s !== 0 && t !== 0) return false;
  const d = (c[0] - b[0]) * (py - b[1]) - (c[1] - b[1]) * (px - b[0]);
  return d === 0 || (d < 0) === (s + t <= 0);
}
// 斜杠（去水印）
function distToSegment(px, py, x1, y1, x2, y2) {
  const dx = x2 - x1, dy = y2 - y1;
  const l2 = dx * dx + dy * dy;
  let t = l2 === 0 ? 0 : ((px - x1) * dx + (py - y1) * dy) / l2;
  t = clamp(t);
  const cx = x1 + t * dx, cy = y1 + t * dy;
  return Math.hypot(px - cx, py - cy);
}

for (let y = 0; y < S; y++) {
  for (let x = 0; x < S; x++) {
    const u = x / S, v = y / S;
    // 底色：深蓝黑渐变
    let r = mix(0.043, 0.016, v);
    let g = mix(0.055, 0.020, v);
    let b = mix(0.094, 0.031, v);
    // 青色光晕
    const g1 = radialGlow(x, y, S * 0.22, S * 0.20, S * 0.72);
    r = mix(r, 0.36, g1 * 0.55); g = mix(g, 0.92, g1 * 0.45); b = mix(b, 0.94, g1 * 0.45);
    // 粉色光晕
    const g2 = radialGlow(x, y, S * 0.86, S * 0.88, S * 0.66);
    r = mix(r, 0.99, g2 * 0.42); g = mix(g, 0.36, g2 * 0.32); b = mix(b, 0.56, g2 * 0.36);

    // 播放三角（白色）
    const aa = 1.2;
    let cover = 0;
    if (inTriangle(x, y)) cover = 1;
    if (cover) {
      const t = clamp((x - 380) / (740 - 380));
      r = mix(r, 0.985, 0.96); g = mix(g, 0.99, 0.96); b = mix(b, 1.0, 0.96);
      void t;
    }

    // 斜杠：粉色，带柔边
    const d = distToSegment(x, y, 704, 300, 320, 726);
    const slash = 1 - smooth(34, 56, d);
    if (slash > 0) {
      r = mix(r, 0.99, slash); g = mix(g, 0.33, slash); b = mix(b, 0.54, slash);
    }
    // 斜杠外发光
    const halo = (1 - smooth(56, 120, d)) * 0.28;
    r = mix(r, 1.0, halo); g = mix(g, 0.42, halo); b = mix(b, 0.62, halo);

    const i = (y * S + x) * 4;
    buf[i] = Math.round(clamp(r) * 255);
    buf[i + 1] = Math.round(clamp(g) * 255);
    buf[i + 2] = Math.round(clamp(b) * 255);
    buf[i + 3] = 255;
  }
}

const out = path.join(__dirname, '..', 'DSWatermark', 'Assets.xcassets', 'AppIcon.appiconset', 'AppIcon-1024.png');
const size = writePNG(out, S, S, buf);
console.log('wrote', out, size, 'bytes');
