const fs=require('fs'),zlib=require('zlib'),path=require('path');
const T=(()=>{const t=new Int32Array(256);for(let i=0;i<256;i++){let c=i;for(let k=0;k<8;k++)c=c&1?0xedb88320^(c>>>1):c>>>1;t[i]=c;}return t;})();
const crc=b=>{let c=-1;for(let i=0;i<b.length;i++)c=T[(c^b[i])&0xff]^(c>>>8);return (c^-1)>>>0;};
const chunk=(type,data)=>{const len=Buffer.alloc(4);len.writeUInt32BE(data.length,0);const t=Buffer.from(type,'ascii');const c=Buffer.alloc(4);c.writeUInt32BE(crc(Buffer.concat([t,data])),0);return Buffer.concat([len,t,data,c]);};
function png(w,h,fn){
  const raw=Buffer.alloc((w*4+1)*h);
  for(let y=0;y<h;y++){raw[y*(w*4+1)]=0;for(let x=0;x<w;x++){const i=y*(w*4+1)+1+x*4;
    const white=(x>40&&x<w-40&&y>40&&y<h-40);
    raw[i]=white?255:0;raw[i+1]=white?255:122;raw[i+2]=white?255:255;raw[i+3]=255;}}
  const out=Buffer.concat([Buffer.from([137,80,78,71,13,10,26,10]),chunk('IHDR',(()=>{const b=Buffer.alloc(13);b.writeUInt32BE(w,0);b.writeUInt32BE(h,4);b[8]=8;b[9]=6;return b;})()),chunk('IDAT',zlib.deflateSync(raw,{level:9})),chunk('IEND',Buffer.alloc(0))]);
  fs.writeFileSync(fn,out);
}
const assets=path.resolve(__dirname,'..','DSWatermark','Assets.xcassets');
for(const name of ['qr_alipay','qr_wechat']){
  const dir=path.join(assets,name+'.imageset');fs.mkdirSync(dir,{recursive:true});
  png(512,512,path.join(dir,name+'.png'));
  fs.writeFileSync(path.join(dir,'Contents.json'),JSON.stringify({images:[{filename:name+'.png',idiom:'universal'}],info:{author:'xcode',version:1}},null,2));
}
console.log('占位图已生成（仅用于验证打包链路）');
