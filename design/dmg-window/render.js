// Renders the chosen install-window background: node render.js A  (needs Playwright)
const fs=require('fs'),{chromium}=require('playwright');
const pick=process.argv[2]||'A', svg=fs.readFileSync(`${__dirname}/options/${pick}.svg`,'utf8');
(async()=>{const b=await chromium.launch();
 for(const [s,f] of [[1,'background.png'],[2,'background@2x.png']]){
  const p=await b.newPage({viewport:{width:640,height:400},deviceScaleFactor:s});
  await p.setContent(`<body style="margin:0">${svg}</body>`);
  await p.screenshot({path:`${__dirname}/${f}`,clip:{x:0,y:0,width:640,height:400}});}
 await b.close();})();
