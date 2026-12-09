import React from 'react';
import {
  AbsoluteFill,
  Img,
  interpolate,
  spring,
  staticFile,
  useCurrentFrame,
  useVideoConfig,
  Easing,
} from 'remotion';

const FONT = 'Inter, "Inter Display", system-ui, sans-serif';
const S = 104; // icon size
const GAP = 18;
const N = 6;
const ROW = N * S + (N - 1) * GAP;
const LEFT = 640 - ROW / 2;
const ICON_TOP = 548;
const cx = (i: number) => LEFT + S / 2 + i * (S + GAP);

const clamp = {extrapolateLeft: 'clamp', extrapolateRight: 'clamp'} as const;
const ease = Easing.bezier(0.33, 0, 0.2, 1);

// ---------- segments ----------
type Seg = {icon: number; name: string; start: number; end: number; title: string; sub: string};
const SEGS: Seg[] = [
  {icon: 1, name: 'Claude', start: 95, end: 185, title: 'AI usage left, right on the icon', sub: 'Hover Claude, Codex, Grok and more'},
  {icon: 2, name: 'ChatGPT', start: 185, end: 275, title: 'Running low? It turns red.', sub: 'LED panel look, 15% left this week'},
  {icon: 3, name: 'CapCut', start: 275, end: 365, title: 'CPU & memory at a glance', sub: 'Blue for CPU, purple for memory'},
  {icon: 4, name: 'PikPak', start: 365, end: 450, title: 'How full is your cloud drive?', sub: 'A calm grey fill shows storage used'},
];

// ---------- background ----------
const Wallpaper: React.FC = () => {
  const f = useCurrentFrame();
  const d = 0 * f;
  return (
    <AbsoluteFill
      style={{
        background: `radial-gradient(900px 600px at ${300 + d}px 180px, #2c4a8a 0%, transparent 60%),
          radial-gradient(800px 560px at ${1050 - d}px 620px, #5b3477 0%, transparent 60%),
          radial-gradient(700px 500px at 640px 760px, #1f6f8b55 0%, transparent 70%),
          linear-gradient(160deg, #0b1430 0%, #111a3a 50%, #1a1236 100%)`,
      }}
    />
  );
};

// ---------- stand-in app icons (not real logos) ----------
const IconArt: React.FC<{i: number}> = ({i}) => {
  const r = 24;
  const common = {width: S, height: S, viewBox: '0 0 104 104'};
  switch (i) {
    case 0:
      return (
        <svg {...common}>
          <defs>
            <linearGradient id="g0" x1="0" y1="0" x2="0" y2="1">
              <stop offset="0" stopColor="#8fd0ff" />
              <stop offset="1" stopColor="#3b8cf0" />
            </linearGradient>
          </defs>
          <rect width="104" height="104" rx={r} fill="url(#g0)" />
          <path d="M24 34 h20 l6 7 h30 v34 a4 4 0 0 1 -4 4 H28 a4 4 0 0 1 -4 -4z" fill="#e8f4ff" />
          <rect x="24" y="44" width="56" height="35" rx="4" fill="#ffffff" />
        </svg>
      );
    case 1: {
      const rays = Array.from({length: 12}, (_, k) => {
        const a = (k / 12) * Math.PI * 2 + 0.2;
        const len = k % 2 ? 24 : 30;
        return (
          <line key={k} x1={52 + Math.cos(a) * 6} y1={52 + Math.sin(a) * 6} x2={52 + Math.cos(a) * len} y2={52 + Math.sin(a) * len}
            stroke="#fff6f0" strokeWidth={7} strokeLinecap="round" />
        );
      });
      return (
        <svg {...common}>
          <rect width="104" height="104" rx={r} fill="#d97757" />
          {rays}
        </svg>
      );
    }
    case 2:
      return (
        <svg {...common}>
          <rect width="104" height="104" rx={r} fill="#f7f6f3" />
          {[0, 60, 120].map((a) => (
            <ellipse key={a} cx="52" cy="52" rx="29" ry="13" fill="none" stroke="#1b1b1b" strokeWidth="6" transform={`rotate(${a} 52 52)`} />
          ))}
        </svg>
      );
    case 3:
      return (
        <svg {...common}>
          <rect width="104" height="104" rx={r} fill="#f4f4f4" />
          <rect x="14" y="14" width="76" height="76" rx="18" fill="#111" />
          <path d="M30 36 L74 68 M30 68 L74 36" stroke="#fff" strokeWidth="9" strokeLinecap="round" />
          <path d="M30 36 V68 M74 36 V68" stroke="#fff" strokeWidth="9" strokeLinecap="round" />
        </svg>
      );
    case 4:
      return (
        <svg {...common}>
          <defs>
            <linearGradient id="g4" x1="0" y1="0" x2="0" y2="1">
              <stop offset="0" stopColor="#4f8dff" />
              <stop offset="1" stopColor="#2457d6" />
            </linearGradient>
          </defs>
          <rect width="104" height="104" rx={r} fill="url(#g4)" />
          <path d="M26 42 L52 28 L78 42 V70 L52 84 L26 70z" fill="#eaf1ff" />
          <path d="M26 42 L52 56 L78 42 M52 56 V84" stroke="#2457d6" strokeWidth="4" fill="none" strokeLinejoin="round" />
        </svg>
      );
    default:
      return (
        <svg {...common}>
          <defs>
            <linearGradient id="g5" x1="0" y1="0" x2="1" y2="1">
              <stop offset="0" stopColor="#ff7a8a" />
              <stop offset="1" stopColor="#c43ad6" />
            </linearGradient>
          </defs>
          <rect width="104" height="104" rx={r} fill="url(#g5)" />
          <path d="M44 30 V66 a10 10 0 1 1 -6 -9 V36 l28 -6 V60 a10 10 0 1 1 -6 -9 V30z" fill="#fff" />
        </svg>
      );
  }
};

// ---------- overlays ----------
const GlassFill: React.FC<{p: number; pct: number; tint: string; vis: number}> = ({p, pct, tint, vis}) => {
  const h = pct * p;
  return (
    <div style={{position: 'absolute', inset: 0, borderRadius: 24, overflow: 'hidden', opacity: vis}}>
      <div style={{position: 'absolute', inset: 0, background: 'rgba(10,14,28,0.18)'}} />
      <div
        style={{
          position: 'absolute', left: 0, right: 0, bottom: 0, height: `${h}%`,
          background: `linear-gradient(180deg, ${tint}cc 0%, ${tint}99 100%)`,
          borderTop: '2px solid rgba(255,255,255,0.75)',
          boxShadow: 'inset 0 6px 10px rgba(255,255,255,0.25)',
        }}
      />
      <div style={{position: 'absolute', inset: 0, display: 'grid', placeItems: 'center',
        font: `800 31px ${FONT}`, color: '#fff', letterSpacing: -0.5,
        textShadow: '0 1px 3px rgba(0,0,0,0.55), 0 0 12px rgba(0,0,0,0.25)'}}>
        {Math.round(h)}%
      </div>
    </div>
  );
};

const DIGITS: Record<string, string[]> = {
  '0': ['01110', '10001', '10011', '10101', '11001', '10001', '01110'],
  '1': ['00100', '01100', '00100', '00100', '00100', '00100', '01110'],
  '2': ['01110', '10001', '00001', '00010', '00100', '01000', '11111'],
  '3': ['11110', '00001', '00001', '01110', '00001', '00001', '11110'],
  '4': ['00010', '00110', '01010', '10010', '11111', '00010', '00010'],
  '5': ['11111', '10000', '11110', '00001', '00001', '10001', '01110'],
  '6': ['00110', '01000', '10000', '11110', '10001', '10001', '01110'],
  '7': ['11111', '00001', '00010', '00100', '01000', '01000', '01000'],
  '8': ['01110', '10001', '10001', '01110', '10001', '10001', '01110'],
  '9': ['01110', '10001', '10001', '01111', '00001', '00010', '01100'],
};

const LedPanel: React.FC<{value: number; vis: number; glow: number}> = ({value, vis, glow}) => {
  const txt = String(value);
  const dot = 5.2, step = 7;
  const w = txt.length * 5 * step + (txt.length - 1) * step;
  const h = 7 * step;
  const lit = '#ff453a';
  return (
    <div style={{position: 'absolute', inset: 0, display: 'grid', placeItems: 'center', opacity: vis}}>
      <div style={{padding: '9px 10px', borderRadius: 14, background: 'rgba(12,10,14,0.88)',
        boxShadow: `0 0 ${10 + glow * 14}px rgba(255,69,58,${0.25 + glow * 0.35}), inset 0 0 0 1px rgba(255,255,255,0.08)`}}>
        <svg width={w} height={h}>
          {txt.split('').map((ch, ci) =>
            DIGITS[ch].flatMap((row, ry) =>
              row.split('').map((b, rx) => (
                <circle key={`${ci}-${ry}-${rx}`} cx={ci * 6 * step + rx * step + step / 2} cy={ry * step + step / 2} r={dot / 2}
                  fill={b === '1' ? lit : 'rgba(255,255,255,0.07)'}
                  style={b === '1' ? {filter: `drop-shadow(0 0 ${2 + glow * 2}px ${lit})`} : undefined} />
              )),
            ),
          )}
        </svg>
      </div>
    </div>
  );
};

const Rings: React.FC<{cpu: number; mem: number; vis: number}> = ({cpu, mem, vis}) => {
  const ring = (r: number, v: number, c: string) => {
    const C = 2 * Math.PI * r;
    return (
      <>
        <circle cx="52" cy="52" r={r} fill="none" stroke="rgba(255,255,255,0.14)" strokeWidth="8" />
        <circle cx="52" cy="52" r={r} fill="none" stroke={c} strokeWidth="8" strokeLinecap="round"
          strokeDasharray={`${(C * v) / 100} ${C}`} transform="rotate(-90 52 52)" />
      </>
    );
  };
  const top = cpu >= mem;
  return (
    <div style={{position: 'absolute', inset: 0, opacity: vis}}>
      <svg width={S} height={S} viewBox="0 0 104 104">
        <circle cx="52" cy="52" r="46" fill="rgba(10,12,24,0.72)" />
        {ring(40, cpu, '#0a84ff')}
        {ring(29, mem, '#bf5af2')}
        <text x="52" y="61" textAnchor="middle" style={{font: `800 26px ${FONT}`}} fill={top ? '#4aa3ff' : '#d58cff'}>
          {Math.round(Math.max(cpu, mem))}
        </text>
      </svg>
    </div>
  );
};

// ---------- cursor ----------
const Cursor: React.FC<{x: number; y: number; o: number}> = ({x, y, o}) => (
  <svg width="28" height="36" viewBox="0 0 17 22" style={{position: 'absolute', left: x, top: y, opacity: o,
    filter: 'drop-shadow(0 2px 3px rgba(0,0,0,0.45))'}}>
    <path d="M1 1 L1 17 L5 13.3 L7.6 19.6 L10.4 18.4 L7.8 12.3 L13 12.3 Z" fill="#111" stroke="#fff" strokeWidth="1.3" strokeLinejoin="round" />
  </svg>
);

// ---------- main ----------
export const Promo: React.FC = () => {
  const f = useCurrentFrame();
  const {fps} = useVideoConfig();

  // Intro
  const introIn = spring({frame: f, fps, config: {damping: 14, mass: 0.8}});
  const introOut = interpolate(f, [62, 82], [1, 0], clamp);
  const dockY = interpolate(f, [58, 88], [220, 0], {...clamp, easing: ease});

  // Cursor path
  const target = (i: number) => ({x: cx(i) + 34, y: ICON_TOP + 76});
  const keys: {t: number; x: number; y: number}[] = [{t: 80, x: 980, y: 760}];
  SEGS.forEach((s) => {
    const p = target(s.icon);
    keys.push({t: s.start + 4, x: p.x, y: p.y});
    keys.push({t: s.end - 18, x: p.x, y: p.y});
  });
  keys.push({t: 470, x: 1020, y: 760});
  let cxp = keys[0].x, cyp = keys[0].y;
  for (let k = 0; k < keys.length - 1; k++) {
    const a = keys[k], b = keys[k + 1];
    if (f >= a.t && f <= b.t) {
      const t = interpolate(f, [a.t, b.t], [0, 1], {...clamp, easing: ease});
      cxp = a.x + (b.x - a.x) * t;
      cyp = a.y + (b.y - a.y) * t;
    } else if (f > b.t) {
      cxp = b.x;
      cyp = b.y;
    }
  }

  const hoverOf = (s: Seg) => {
    const on = interpolate(f, [s.start + 6, s.start + 14], [0, 1], clamp);
    const off = interpolate(f, [s.end - 18, s.end - 10], [1, 0], clamp);
    return Math.min(on, off);
  };
  const growOf = (s: Seg) => interpolate(f, [s.start + 8, s.start + 40], [0, 1], {...clamp, easing: ease});

  // Outro
  const outro = interpolate(f, [452, 472], [0, 1], clamp);

  return (
    <AbsoluteFill style={{fontFamily: FONT, overflow: 'hidden'}}>
      <Wallpaper />

      {/* Intro title */}
      <AbsoluteFill style={{display: 'grid', placeItems: 'center', opacity: introOut}}>
        <div style={{display: 'grid', justifyItems: 'center', gap: 18, transform: `translateY(${(1 - introIn) * 30 - 40}px)`}}>
          <Img src={staticFile('icon.png')} style={{width: 170, height: 170, transform: `scale(${0.6 + introIn * 0.4})`,
            filter: 'drop-shadow(0 18px 40px rgba(0,0,0,0.5))'}} />
          <div style={{font: `800 76px ${FONT}`, color: '#fff', letterSpacing: -2, opacity: introIn}}>SmartDock</div>
          <div style={{font: `500 30px ${FONT}`, color: 'rgba(225,232,255,0.85)', opacity: interpolate(f, [14, 30], [0, 1], clamp)}}>
            Live info on your Mac's Dock icons
          </div>
        </div>
      </AbsoluteFill>

      {/* Captions */}
      {SEGS.map((s) => {
        const o = Math.min(interpolate(f, [s.start, s.start + 12], [0, 1], clamp), interpolate(f, [s.end - 10, s.end], [1, 0], clamp));
        const y = interpolate(f, [s.start, s.start + 14], [18, 0], {...clamp, easing: ease});
        return (
          <AbsoluteFill key={s.name} style={{top: 120, alignItems: 'center', opacity: o, transform: `translateY(${y}px)`}}>
            <div style={{font: `800 56px ${FONT}`, color: '#fff', letterSpacing: -1.5, textAlign: 'center'}}>{s.title}</div>
            <div style={{font: `500 27px ${FONT}`, color: 'rgba(220,228,255,0.78)', marginTop: 14}}>{s.sub}</div>
          </AbsoluteFill>
        );
      })}

      {/* Outro */}
      <AbsoluteFill style={{top: 120, alignItems: 'center', opacity: outro, transform: `translateY(${(1 - outro) * 18}px)`}}>
        <div style={{display: 'flex', alignItems: 'center', gap: 22}}>
          <Img src={staticFile('icon.png')} style={{width: 96, height: 96}} />
          <div style={{font: `800 68px ${FONT}`, color: '#fff', letterSpacing: -2}}>SmartDock</div>
        </div>
        <div style={{font: `500 28px ${FONT}`, color: 'rgba(220,228,255,0.85)', marginTop: 18}}>
          Free and open source · for macOS
        </div>
      </AbsoluteFill>

      {/* Dock */}
      <div style={{position: 'absolute', left: 0, right: 0, top: 0, bottom: 0, transform: `translateY(${dockY}px) scale(1.35)`, transformOrigin: '640px 700px'}}>
        <div style={{position: 'absolute', left: LEFT - 16, top: ICON_TOP - 14, width: ROW + 32, height: S + 42, borderRadius: 34,
          background: 'linear-gradient(180deg, rgba(255,255,255,0.22), rgba(255,255,255,0.10))',
          border: '1px solid rgba(255,255,255,0.32)', boxShadow: '0 20px 50px rgba(0,0,0,0.35), inset 0 1px 0 rgba(255,255,255,0.35)',
          backdropFilter: 'blur(20px)'}} />
        {Array.from({length: N}, (_, i) => {
          const seg = SEGS.find((s) => s.icon === i);
          const vis = seg ? hoverOf(seg) : 0;
          const grow = seg ? growOf(seg) : 0;
          return (
            <div key={i} style={{position: 'absolute', left: cx(i) - S / 2, top: ICON_TOP, width: S, height: S}}>
              <div style={{position: 'absolute', inset: 0, filter: 'drop-shadow(0 4px 8px rgba(0,0,0,0.3))'}}>
                <IconArt i={i} />
              </div>
              {i === 1 && <GlassFill p={grow} pct={72} tint="#34c759" vis={vis} />}
              {i === 2 && <LedPanel value={Math.round(interpolate(grow, [0, 1], [42, 15]))} vis={vis}
                glow={grow >= 1 ? 0.5 + 0.5 * Math.sin((f - seg!.start) / 5) : 0} />}
              {i === 3 && <Rings cpu={interpolate(grow, [0, 1], [0, 43]) + (grow >= 1 ? Math.sin(f / 7) * 3 : 0)} mem={interpolate(grow, [0, 1], [0, 31])} vis={vis} />}
              {i === 4 && <GlassFill p={grow} pct={64} tint="#c9ccd6" vis={vis} />}
              {/* running dot */}
              <div style={{position: 'absolute', left: S / 2 - 3, top: S + 9, width: 6, height: 6, borderRadius: 3,
                background: 'rgba(255,255,255,0.75)'}} />
              {/* tooltip */}
              {seg && (
                <div style={{position: 'absolute', left: '50%', top: -58, transform: `translateX(-50%) translateY(${(1 - vis) * 6}px)`,
                  opacity: vis, padding: '8px 18px', borderRadius: 12, background: 'rgba(40,44,60,0.82)',
                  border: '1px solid rgba(255,255,255,0.18)', color: '#fff', font: `600 22px ${FONT}`, whiteSpace: 'nowrap'}}>
                  {seg.name}
                </div>
              )}
            </div>
          );
        })}
        <Cursor x={cxp} y={cyp} o={interpolate(f, [80, 92, 462, 472], [0, 1, 1, 0], clamp)} />
      </div>

    </AbsoluteFill>
  );
};
