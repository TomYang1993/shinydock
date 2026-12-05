# 8-Beat (`30.00s · 900 frames @ 30fps`) Boutique GitHub Repo Storyboard

## Dual-Mode Stage Geometry & Critical `.panel-inner` Rule

Every scene is authored on a clean **`640×360`** logical coordinate system inside `.panel-inner`:
- **Single HD Mode (`mode=single`)**: `.panel-slot` = `1280×720`, `.panel-inner` scaled `transform: scale(2.0); transform-origin: 0 0;`. Total timeline = `900 frames` (`30.00s @ 30fps`).
- **2×3 6-Panel Staggered Grid (`mode=grid`)**: Container = `1078×928` (`2 cols × 3 rows`, `gap: 16px`, `padding: 20px`), each `.panel-slot` = `505×284`, `.panel-inner` scaled `transform: scale(0.7890625); transform-origin: 0 0;`.
  - Total grid duration = `180 frames` (`6.00s @ 30fps`).
  - Stagger offsets: `PANEL_OFFSETS = [0, 144, 288, 432, 576, 720]` — every panel renders `renderMaster(panel, (gridFrame + offset) % 900)` simultaneously so the viewer sees all 6 key acts dancing in parallel!

## 8-Beat Master Timeline (`m = 0 .. 899`)

| Beat | Frames (`@30fps`) | Time | Backdrop | Visual Choreography & Synced Audio |
|---|---|---|---|---|
| **1. Mascot & Stamp** | `m000–m083` | `0.00–2.80s` | `#F6F8FA` Studio White | Physical squash-and-stretch mascot bounce (`m008`, `m026` pops) + accent brand pill drops playfully onto head (`m062` pop) |
| **2. Core Value Headline** | `m084–m155` | `2.80–5.20s` | `#F6F8FA` | Two-part calm `500`-weight Chinese/English headline flanks mascot (`把想法 [Mascot] 做成动图`) |
| **3. Live Asset Pill** | `m156–m245` | `5.20–8.20s` | `#F6F8FA` | Mascot drops smoothly below as dark pill (`#141517`) containing **3 live-animating mini-sprites** springs open (`m182`, pushing flanking words apart cleanly) |
| **4. 4-Card Live Showcase Shelf** | `m246–m413` | `8.20–13.80s` | `#F6F8FA` | 4 real repo feature cards stagger in (`m250–m265`), all animating live; spotlight focus cycles `0 → 1 → 2 → 3` every `32f` (`m272, m304, m336, m368`) with matching top caption & kalimba chime |
| **5A. Hero Vertical/Feature Trio** | `m414–m505` | `13.80–16.87s` | `#F6F8FA` | 3 real vertical/poster/feature cards tilt gently (`-3.5°, 0°, +3.5°`) with exact aspect ratios (`2:3` or `3:4`) and generous `26px` gap below top title |
| **5B. Flagship Signature Frame** | `m506–m587` | `16.87–19.60s` | `#F6F8FA` | Centered framed tablet (`240×240`, `top: 86px`) playing a flagship repo feature (e.g., 9-grid live showcase, architecture demo, or real gallery) |
| **6. Authentic macOS Chat / CLI Zoom** | `m588–m737` | `19.60–24.60s` | `#F6F8FA → #FCFCFD` | Native light-mode macOS window rises (`发句话直接出图`) → short single-line install prompt (`owner/repo`) → continuous camera zoom (`scale 1.0 → 1.46`, `camX: 0 → -290`, sidebar fades `1 → 0`) → real live-animating output card + open-source tag |
| **7. Warm Darkroom Brand Lockup** | `m738–m815` | `24.60–27.20s` | `#100E0C` Espresso Darkroom | Single disciplined hard-cut (`m738` warm sub-cut + resolving Rhodes chord); rounded squircle icon pops center, slides left (`320 → 186`) revealing optically centered wordmark (`left: 238px`) |
| **8. Open-Source Finale & Blink** | `m816–m899` | `27.20–30.00s` | `#100E0C` | `开源免费 [White Mascot] Repo Name` + clean muted footer (`github.com/owner/repo · stars · license · @author`) + playful mascot blink (`m864`) |

## Deterministic Sprite Strip Helper
```js
function setSprite(el, frame, frameCount, boxW, boxH, fps = 10) {
  const idx = Math.floor((frame / 30) * fps) % frameCount;
  el.style.backgroundSize = `${boxW * frameCount}px ${boxH}px`;
  el.style.backgroundPosition = `${-idx * boxW}px 0px`;
}
```
Always ensure `boxW / boxH` matches the exact tile aspect ratio reported by `prep_repo_assets.py`!
