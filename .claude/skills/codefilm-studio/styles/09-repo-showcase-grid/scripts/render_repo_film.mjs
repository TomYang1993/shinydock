#!/usr/bin/env node
/**
 * Parallel headless Chrome CDP renderer for dual-mode GitHub Repo Showcase Films
 * (supports both mode=single 1280x720 900f and mode=grid 1078x928 180f).
 */
import fs from "fs";
import path from "path";
import os from "os";
import { spawn } from "child_process";

function findChrome() {
  const candidates = [
    process.env.CHROME_PATH,
    "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome",
    "/Applications/Chromium.app/Contents/MacOS/Chromium",
    "/Applications/Microsoft Edge.app/Contents/MacOS/Microsoft Edge",
    "/usr/bin/google-chrome",
    "/usr/bin/chromium",
    "/usr/bin/chromium-browser",
  ].filter(Boolean);
  for (const c of candidates) if (fs.existsSync(c)) return c;
  throw new Error("Chrome/Chromium executable not found. Set CHROME_PATH env var.");
}

function parseArgs(argv) {
  const out = { width: 1280, height: 720, workers: 4, query: "capture=1&mode=single", frames: "all", total: 900, format: "png" };
  for (let i = 2; i < argv.length; i++) {
    const k = argv[i];
    if (k === "--html") out.html = argv[++i];
    else if (k === "--out") out.out = argv[++i];
    else if (k === "--width") out.width = parseInt(argv[++i], 10);
    else if (k === "--height") out.height = parseInt(argv[++i], 10);
    else if (k === "--workers") out.workers = parseInt(argv[++i], 10);
    else if (k === "--query") out.query = argv[++i];
    else if (k === "--frames") out.frames = argv[++i];
    else if (k === "--total") out.total = parseInt(argv[++i], 10);
    else if (k === "--format") out.format = argv[++i];
    else if (k === "--help" || k === "-h") out.help = true;
  }
  return out;
}

async function runWorker(workerId, frameList, opts, basePort, chromeBin) {
  const port = basePort + workerId;
  const userDataDir = fs.mkdtempSync(path.join(os.tmpdir(), `repo_cdp_w${workerId}_`));
  const chrome = spawn(chromeBin, [
    "--headless=new", "--disable-gpu-sandbox",
    `--remote-debugging-port=${port}`,
    `--window-size=${opts.width},${opts.height}`,
    "--hide-scrollbars", "--no-first-run", "--no-default-browser-check",
    `--user-data-dir=${userDataDir}`, "about:blank"
  ], { stdio: "ignore" });

  try {
    let wsUrl = null;
    for (let i = 0; i < 80; i++) {
      try {
        const res = await fetch(`http://127.0.0.1:${port}/json`);
        if (res.ok) {
          const list = await res.json();
          const page = list.find(t => t.type === "page");
          if (page && page.webSocketDebuggerUrl) { wsUrl = page.webSocketDebuggerUrl; break; }
        }
      } catch {}
      await new Promise(r => setTimeout(r, 100));
    }
    if (!wsUrl) throw new Error(`Worker ${workerId}: Chrome CDP failed to start`);

    const ws = new WebSocket(wsUrl);
    await new Promise((res, rej) => { ws.addEventListener("open", res); ws.addEventListener("error", rej); });

    let mid = 1;
    const pending = new Map();
    ws.addEventListener("message", ev => {
      const m = JSON.parse(ev.data);
      if (m.id && pending.has(m.id)) {
        const { res, rej } = pending.get(m.id);
        pending.delete(m.id);
        m.error ? rej(new Error(JSON.stringify(m.error))) : res(m.result);
      }
    });
    const send = (method, params = {}) => new Promise((res, rej) => {
      const id = mid++;
      pending.set(id, { res, rej });
      ws.send(JSON.stringify({ id, method, params }));
    });

    await send("Emulation.setDeviceMetricsOverride", {
      width: opts.width, height: opts.height, deviceScaleFactor: 1, mobile: false
    });
    await send("Page.enable");
    await send("Page.navigate", { url: `file://${path.resolve(opts.html)}?${opts.query}` });
    await new Promise(r => setTimeout(r, 550));

    for (let i = 0; i < 40; i++) {
      const r = await send("Runtime.evaluate", { expression: "typeof window.setFrame === 'function'", returnByValue: true });
      if (r.result && r.result.value === true) break;
      await new Promise(r => setTimeout(r, 100));
    }

    const ext = opts.format === "jpeg" ? "jpg" : "png";
    for (const f of frameList) {
      await send("Runtime.evaluate", {
        expression: `Promise.resolve(window.setFrame(${f})).then(() => new Promise(r => requestAnimationFrame(() => r(true))))`,
        awaitPromise: true, returnByValue: true
      });
      const shotParams = opts.format === "jpeg" ? { format: "jpeg", quality: 95 } : { format: "png" };
      const { data } = await send("Page.captureScreenshot", shotParams);
      fs.writeFileSync(path.join(opts.out, `frame_${String(f).padStart(4, "0")}.${ext}`), Buffer.from(data, "base64"));
    }
    ws.close();
  } finally {
    chrome.kill("SIGKILL");
    try { fs.rmSync(userDataDir, { recursive: true, force: true }); } catch {}
  }
}

(async () => {
  const opts = parseArgs(process.argv);
  if (opts.help || !opts.html || !opts.out) {
    console.log("Usage: node render_repo_film.mjs --html <file> --out <dir> [--width 1280 --height 720 --workers 4 --query capture=1&mode=single --frames all|65,110,... --total 900 --format png|jpeg]");
    process.exit(opts.help ? 0 : 1);
  }
  const chromeBin = findChrome();
  fs.mkdirSync(opts.out, { recursive: true });

  const frameList = opts.frames === "all"
    ? Array.from({ length: opts.total }, (_, i) => i)
    : opts.frames.split(",").map(x => parseInt(x.trim(), 10)).filter(x => !Number.isNaN(x));

  const nWorkers = Math.min(opts.workers, frameList.length);
  const shards = Array.from({ length: nWorkers }, () => []);
  frameList.forEach((f, idx) => shards[idx % nWorkers].push(f));

  const t0 = Date.now();
  const basePort = 19500 + Math.floor(Math.random() * 400);
  await Promise.all(shards.map((sh, i) => runWorker(i, sh, opts, basePort, chromeBin)));
  console.log(`Captured ${frameList.length} frames (${opts.width}x${opts.height}, ${nWorkers} workers) in ${((Date.now() - t0) / 1000).toFixed(2)}s -> ${opts.out}`);
})();
