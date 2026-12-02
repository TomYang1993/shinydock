const fs=require('fs');
function squircle(x,y,s,n=5){let p=[];const N=360,r=s/2,cx=x+r,cy=y+r;
 for(let i=0;i<N;i++){const t=i/N*2*Math.PI,c=Math.cos(t),si=Math.sin(t);
  p.push([cx+r*Math.sign(c)*Math.pow(Math.abs(c),2/n),cy+r*Math.sign(si)*Math.pow(Math.abs(si),2/n)]);}
 return 'M'+p.map(q=>q[0].toFixed(1)+','+q[1].toFixed(1)).join('L')+'Z';}
const BODY=squircle(100,100,824);
const svg=(defs,inner)=>`<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024" width="1024" height="1024"><defs>${defs}</defs>${inner}</svg>`;
// palette: green (AI usage), cyan, blue (CPU), violet, purple (memory)
function build(small){
 const tips= small
  ? [[250,330,'#3ee08f'],[420,215,'#35d0ea'],[604,215,'#4f8dff'],[774,330,'#b06cff']]
  : [[238,350,'#3ee08f'],[322,240,'#35d0ea'],[448,182,'#4f8dff'],[576,182,'#6f7dff'],[702,240,'#9a6cff'],[786,350,'#c06cff']];
 const W=small?40:18, R=small?50:30, base=small?30:20, n=tips.length;
 const by=640; // fibers enter the dock here
 let defs='',fib='',tipg='';
 tips.forEach(([x,y,c],i)=>{const x0=512+(i-(n-1)/2)*base;
  defs+=`<linearGradient id="f${i}" gradientUnits="userSpaceOnUse" x1="${x0}" y1="${by}" x2="${x}" y2="${y}"><stop offset="0" stop-color="#e9f3ff"/><stop offset=".35" stop-color="${c}"/><stop offset="1" stop-color="${c}"/></linearGradient>`;
  fib+=`<path d="M${x0},${by+20} C${x0},${by-(by-y)*0.62} ${x},${y+(by-y)*0.38} ${x},${y}" fill="none" stroke="url(#f${i})" stroke-width="${W}" stroke-linecap="round"/>`;
  tipg+=`<circle cx="${x}" cy="${y}" r="${R*1.9}" fill="url(#halo${i})"/><circle cx="${x}" cy="${y}" r="${R}" fill="${c}"/><circle cx="${x}" cy="${y}" r="${R*0.5}" fill="#fff"/>`;
  defs+=`<radialGradient id="halo${i}"><stop offset="0" stop-color="${c}" stop-opacity=".55"/><stop offset="1" stop-color="${c}" stop-opacity="0"/></radialGradient>`;
 });
 const bg=`<linearGradient id="bg" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#16204a"/><stop offset="1" stop-color="#080b19"/></linearGradient>
<radialGradient id="haze" cx=".5" cy=".42" r=".5"><stop offset="0" stop-color="#4f6dff" stop-opacity=".30"/><stop offset="1" stop-color="#4f6dff" stop-opacity="0"/></radialGradient>`;
 const bgInner=`<rect width="1024" height="1024" fill="url(#bg)"/><rect width="1024" height="1024" fill="url(#haze)"/>`;
 const dockDefs=`<linearGradient id="dk" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#b9c6e6" stop-opacity=".55"/><stop offset="1" stop-color="#5a6688" stop-opacity=".35"/></linearGradient>
<linearGradient id="dkHi" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fff" stop-opacity=".9"/><stop offset="1" stop-color="#fff" stop-opacity=".1"/></linearGradient>
<radialGradient id="port" cx=".5" cy=".5" r=".5"><stop offset="0" stop-color="#e9f3ff" stop-opacity=".95"/><stop offset="1" stop-color="#9fb8ff" stop-opacity="0"/></radialGradient>`;
 const dockInner=`<ellipse cx="512" cy="${by+8}" rx="${small?150:120}" ry="34" fill="url(#port)"/>
<rect x="190" y="${by}" width="644" height="150" rx="62" fill="url(#dk)"/>
<rect x="190" y="${by}" width="644" height="150" rx="62" fill="none" stroke="url(#dkHi)" stroke-width="5"/>
${small?'':`<rect x="300" y="${by+108}" width="424" height="14" rx="7" fill="#fff" opacity=".35"/>`}`;
 const glow=`<filter id="glow" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="${small?6:9}" result="b"/><feMerge><feMergeNode in="b"/><feMergeNode in="SourceGraphic"/></feMerge></filter>`;
 // master composite, squircle body with shadow + rim
 const master=svg(bg+defs+dockDefs+glow+`<clipPath id="body"><path d="${BODY}"/></clipPath>
<filter id="drop" x="-20%" y="-20%" width="140%" height="140%"><feDropShadow dx="0" dy="12" stdDeviation="14" flood-color="#000" flood-opacity=".3"/></filter>
<linearGradient id="rim" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fff" stop-opacity=".45"/><stop offset=".5" stop-color="#fff" stop-opacity=".06"/><stop offset="1" stop-color="#fff" stop-opacity=".2"/></linearGradient>`,
 `<g filter="url(#drop)"><path d="${BODY}" fill="#000"/></g><g clip-path="url(#body)">${bgInner}<g filter="url(#glow)">${fib}</g>${tipg}${dockInner}</g><path d="${BODY}" fill="none" stroke="url(#rim)" stroke-width="4"/>`);
 // flat layers for Icon Composer (no mask, no glow/shadow — Icon Composer adds glass)
 const layers={'1-background':svg(bg,bgInner),'2-fibers':svg(defs,fib),'3-tips':svg(defs.replace(/<linearGradient id="f[\s\S]*?<\/linearGradient>/g,''),tips.map(([x,y,c])=>`<circle cx="${x}" cy="${y}" r="${R}" fill="${c}"/><circle cx="${x}" cy="${y}" r="${R*0.5}" fill="#fff"/>`).join('')),'4-dock':svg(dockDefs,dockInner)};
 return {master,layers};
}
const full=build(false),small=build(true);
fs.writeFileSync('master.svg',full.master);fs.writeFileSync('master-small.svg',small.master);
fs.mkdirSync('layers',{recursive:true});for(const k in full.layers)fs.writeFileSync(`layers/${k}.svg`,full.layers[k]);
