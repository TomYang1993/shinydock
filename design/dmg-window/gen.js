const fs=require('fs');
const W=640,H=400, AX=160, BX=480, IY=186; // icon centres (icon+label group sits centred in the window) (Finder coords), icon 128px
const PAL=['#3ee08f','#35d0ea','#4f8dff','#6f7dff','#9a6cff','#c06cff'];
const grad=(id,x1,y1,x2,y2,stops)=>`<linearGradient id="${id}" gradientUnits="userSpaceOnUse" x1="${x1}" y1="${y1}" x2="${x2}" y2="${y2}">${stops.map((c,i)=>`<stop offset="${i/(stops.length-1)}" stop-color="${c}"/>`).join('')}</linearGradient>`;
const glow=(id,s)=>`<filter id="${id}" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="${s}" result="b"/><feMerge><feMergeNode in="b"/><feMergeNode in="SourceGraphic"/></feMerge></filter>`;
const navy=`<linearGradient id="bg" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#18234f"/><stop offset="1" stop-color="#080b19"/></linearGradient><radialGradient id="haze" cx=".5" cy=".45" r=".6"><stop offset="0" stop-color="#4f6dff" stop-opacity=".28"/><stop offset="1" stop-color="#4f6dff" stop-opacity="0"/></radialGradient>`;
const navyBg=`<rect width="${W}" height="${H}" fill="url(#bg)"/><rect width="${W}" height="${H}" fill="url(#haze)"/>`;
// mid-tone name tags so Finder's label (black in Light Mode, white in Dark Mode) reads either way
const tags=(fill='#97a1c2',op=.6)=>[AX,BX].map(x=>`<rect x="${x-62}" y="${IY+65}" width="124" height="22" rx="11" fill="${fill}" fill-opacity="${op}" stroke="#fff" stroke-opacity=".18"/>`).join('');
const caption=(t,c)=>`<text x="${W/2}" y="52" text-anchor="middle" font-family="Inter" font-weight="500" font-size="15" letter-spacing=".2" fill="${c}">${t}</text>`;
const svg=(defs,inner)=>`<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${W} ${H}" width="${W}" height="${H}"><defs>${defs}</defs>${inner}</svg>`;
const O={};
// A — Fiber bridge: one glowing fiber arcs from the app over to Applications
{ const p=`M${AX+62},${IY-30} C${AX+130},${IY-110} ${BX-130},${IY-110} ${BX-70},${IY-34}`;
  let faint='';
  PAL.forEach((c,i)=>{const x=40+i*14;faint+=`<path d="M${-20},${H+10} C${80},${H-90} ${x},${H-160} ${x+40+i*6},${H-210-i*18}" stroke="${c}" stroke-width="2.5" fill="none" opacity=".35"/>`;
    faint+=`<path d="M${W+20},${H+10} C${W-80},${H-90} ${W-x},${H-160} ${W-x-40-i*6},${H-210-i*18}" stroke="${PAL[5-i]}" stroke-width="2.5" fill="none" opacity=".35"/>`;});
  O.A={name:'Fiber bridge',svg:svg(navy+grad('fg',AX+62,0,BX-70,0,PAL)+glow('g',5)+`<radialGradient id="tip"><stop offset="0" stop-color="#c06cff" stop-opacity=".8"/><stop offset="1" stop-color="#c06cff" stop-opacity="0"/></radialGradient>`,
   navyBg+`<g filter="url(#g)">${faint}</g><g filter="url(#g)"><path d="${p}" stroke="url(#fg)" stroke-width="6" fill="none" stroke-linecap="round"/></g>
   <g transform="translate(${BX-70},${IY-34}) rotate(${Math.atan2(76,60)*180/Math.PI})" filter="url(#g)"><path d="M-16,-13 L0,0 L-16,13" stroke="#c06cff" stroke-width="6" fill="none" stroke-linecap="round" stroke-linejoin="round"/></g>
   <circle cx="${AX+62}" cy="${IY-30}" r="14" fill="url(#tip)" opacity=".0"/>
   <circle cx="${AX+62}" cy="${IY-30}" r="6" fill="#3ee08f"/><circle cx="${AX+62}" cy="${IY-30}" r="2.6" fill="#fff"/>`+tags())}; }
// B — Glass shelf: both icons rest on a glass Dock bar; palette chevrons point the way
{ let chev='';for(let i=0;i<3;i++){const x=W/2-28+i*24,c=PAL[1+i*2];chev+=`<path d="M${x},${IY-14} L${x+12},${IY} L${x},${IY+14}" stroke="${c}" stroke-width="5" fill="none" stroke-linecap="round" stroke-linejoin="round" opacity="${.45+i*.27}"/>`;}
  let fib='';PAL.forEach((c,i)=>{const x0=W/2+(i-2.5)*10,x1=W/2+(i-2.5)*95;fib+=`<path d="M${x0},${H-40} C${x0},${H-110} ${x1},${H-90} ${x1},${H-170}" stroke="${c}" stroke-width="2" fill="none" opacity=".18"/>`;});
  O.B={name:'Glass shelf',svg:svg(navy+glow('g',4)+`<linearGradient id="dk" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#b9c6e6" stop-opacity=".30"/><stop offset="1" stop-color="#5a6688" stop-opacity=".18"/></linearGradient><linearGradient id="hi" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fff" stop-opacity=".7"/><stop offset="1" stop-color="#fff" stop-opacity=".05"/></linearGradient>`,
   navyBg+fib+`<rect x="56" y="${IY-80}" width="${W-112}" height="196" rx="40" fill="url(#dk)"/><rect x="56" y="${IY-80}" width="${W-112}" height="196" rx="40" fill="none" stroke="url(#hi)" stroke-width="1.5"/>
   <g filter="url(#g)">${chev}</g>`+caption('Drag SmartDock into Applications','#c9d3f2')+tags())}; }
// C — Dot-matrix arrow: the LED-panel look from the Dock overlay
{ let dots='';const S=12;// grid anchored on the window's centre column and the icons' centre row, so the arrow sits on it
  for(let y=IY%S;y<H;y+=S)for(let x=(W/2)%S;x<W;x+=S)dots+=`<circle cx="${x}" cy="${y}" r="1.2" fill="#9fb0ff" opacity=".10"/>`;
  // arrow bitmap 13x9, centred on the window
  const A=['0000000010000','0000000011000','0000000011100','1111111111110','1111111111111','1111111111110','0000000011100','0000000011000','0000000010000'];
  let arr='';const ax=W/2-6*S,ay=IY-4*S;A.forEach((r,j)=>[...r].forEach((b,i)=>{if(b==='1'){const c=PAL[Math.min(5,Math.floor(i/13*6))];arr+=`<circle cx="${ax+i*S}" cy="${ay+j*S}" r="4.4" fill="${c}"/>`;}}));
  O.C={name:'Dot-matrix arrow',svg:svg(navy+glow('g',3),navyBg+dots+`<g filter="url(#g)">${arr}</g>`+tags())}; }
// D — Daylight: light, calm, soft colour bloom and a thin gradient arrow
{ let bloom='';PAL.forEach((c,i)=>{bloom+=`<circle cx="${80+i*96}" cy="${H+10}" r="130" fill="${c}" opacity=".16"/>`;});
  O.D={name:'Daylight',svg:svg(`<linearGradient id="bg" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fbfcff"/><stop offset="1" stop-color="#e9ecfb"/></linearGradient><filter id="bl" x="-100%" y="-100%" width="300%" height="300%"><feGaussianBlur stdDeviation="40"/></filter>`+grad('ar',W/2-60,0,W/2+60,0,['#3ee08f','#4f8dff','#c06cff']),
   `<rect width="${W}" height="${H}" fill="url(#bg)"/><g filter="url(#bl)">${bloom}</g>
   <path d="M${W/2-62},${IY} L${W/2+58},${IY}" stroke="url(#ar)" stroke-width="5" stroke-linecap="round"/><path d="M${W/2+42},${IY-16} L${W/2+60},${IY} L${W/2+42},${IY+16}" stroke="#c06cff" stroke-width="5" fill="none" stroke-linecap="round" stroke-linejoin="round"/>`
   +caption('Drag SmartDock into Applications','#5a6388')+tags('#7f89ab',.75))}; }
for(const k in O) fs.writeFileSync(__dirname+`/options/${k}.svg`,O[k].svg);
