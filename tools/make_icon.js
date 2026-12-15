'use strict';
// 生成 1024x1024 App 图标：蓝底 + 白色 play.slash（与 App 内 Greasy Tool 标题前图标一致）
const fs = require('fs'), zlib = require('zlib'), path = require('path');
const T = (() => { const t = new Int32Array(256); for (let i = 0; i < 256; i++) { let c = i; for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1; t[i] = c; } return t; })();
const crc32 = b => { let c = -1; for (let i = 0; i < b.length; i++) c = T[(c ^ b[i]) & 0xff] ^ (c >>> 8); return (c ^ -1) >>> 0; };
const chunk = (type, data) => { const len = Buffer.alloc(4); len.writeUInt32BE(data.length, 0); const t = Buffer.from(type, 'ascii'); const c = Buffer.alloc(4); c.writeUInt32BE(crc32(Buffer.concat([t, data])), 0); return Buffer.concat([len, t, data, c]); };
function writePNG(file, w, h, rgba) {
  // App Store 要求图标不带 alpha 通道：RGBA -> RGB，color type 2
  const rgb = Buffer.alloc(w * h * 3);
  for (let i = 0, j = 0; i < rgba.length; i += 4) {
    rgb[j++] = rgba[i]; rgb[j++] = rgba[i + 1]; rgb[j++] = rgba[i + 2];
  }
  const ihdr = Buffer.alloc(13);
  ihdr.writeUInt32BE(w, 0);
  ihdr.writeUInt32BE(h, 4);
  ihdr[8] = 8;   // bit depth
  ihdr[9] = 2;   // RGB（无 alpha）
  const raw = Buffer.alloc((w * 3 + 1) * h);
  for (let y = 0; y < h; y++) {
    raw[y * (w * 3 + 1)] = 0;
    rgb.copy(raw, y * (w * 3 + 1) + 1, y * w * 3, (y + 1) * w * 3);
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
const S = 1024, buf = Buffer.alloc(S * S * 4);
const clamp = v => Math.max(0, Math.min(1, v));
const mix = (a, b, t) => a + (b - a) * t;
const smooth = (e0, e1, x) => { const t = clamp((x - e0) / (e1 - e0)); return t * t * (3 - 2 * t); };
// 播放三角
const A = [388, 326], B = [388, 698], C = [716, 512];
function inTriangle(px, py) {
  const d1 = (px - B[0]) * (A[1] - B[1]) - (A[0] - B[0]) * (py - B[1]);
  const d2 = (px - C[0]) * (B[1] - C[1]) - (B[0] - C[0]) * (py - C[1]);
  const d3 = (px - A[0]) * (C[1] - A[1]) - (C[0] - A[0]) * (py - A[1]);
  const neg = d1 < 0 || d2 < 0 || d3 < 0, pos = d1 > 0 || d2 > 0 || d3 > 0;
  return !(neg && pos);
}
function distSeg(px, py, x1, y1, x2, y2) {
  const dx = x2 - x1, dy = y2 - y1, l2 = dx * dx + dy * dy;
  let t = l2 ? ((px - x1) * dx + (py - y1) * dy) / l2 : 0; t = clamp(t);
  return Math.hypot(px - (x1 + t * dx), py - (y1 + t * dy));
}
// 蓝色底（#0A84FF → #0066E0 纵向）
function bg(y) {
  const t = y / S;
  return [mix(0.039, 0.0, t), mix(0.518, 0.400, t), mix(1.0, 0.878, t)];
}
for (let y = 0; y < S; y++) {
  for (let x = 0; x < S; x++) {
    let [r, g, b] = bg(y);
    // 白色三角
    const tri = inTriangle(x, y) ? 1 : 0;
    if (tri) { r = 1; g = 1; b = 1; }
    // 斜杠（用底色切开，模拟 play.slash）
    const d = distSeg(x, y, 690, 292, 344, 730);
    if (tri) {
      const cut = 1 - smooth(30, 34, d);
      if (cut > 0) { const [br, bg2, bb] = bg(y); r = mix(r, br, cut); g = mix(g, bg2, cut); b = mix(b, bb, cut); }
    }
    const i = (y * S + x) * 4;
    buf[i] = Math.round(clamp(r) * 255); buf[i + 1] = Math.round(clamp(g) * 255); buf[i + 2] = Math.round(clamp(b) * 255); buf[i + 3] = 255;
  }
}
const out = path.join(__dirname, '..', 'DSWatermark', 'Assets.xcassets', 'AppIcon.appiconset', 'AppIcon-1024.png');
writePNG(out, S, S, buf);
console.log('wrote', out, fs.statSync(out).size, 'bytes');
