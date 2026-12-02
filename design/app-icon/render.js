const {chromium}=require('playwright');const fs=require('fs');
(async()=>{const b=await chromium.launch();const p=await b.newPage({viewport:{width:1024,height:1024}});
async function r(svgFile,size,out){const s=fs.readFileSync(svgFile,'utf8');
 await p.setViewportSize({width:size,height:size});
 await p.setContent(`<html><body style="margin:0;background:transparent"><img src="data:image/svg+xml;base64,${Buffer.from(s).toString('base64')}" width="${size}" height="${size}"></body></html>`);
 await p.waitForTimeout(100);await p.screenshot({path:out,omitBackground:true});}
fs.mkdirSync('AppIcon.iconset',{recursive:true});
for(const [n,sz] of [['16x16',16],['16x16@2x',32],['32x32',32],['32x32@2x',64],['128x128',128],['128x128@2x',256],['256x256',256],['256x256@2x',512],['512x512',512],['512x512@2x',1024]])
 await r(sz<=32?'master-small.svg':'master.svg',sz,`AppIcon.iconset/icon_${n}.png`);
await r('master.svg',1024,'SmartDock-icon-1024.png');
for(const f of fs.readdirSync('layers'))await r('layers/'+f,1024,'layers/'+f.replace('.svg','.png'));
await b.close();})();
