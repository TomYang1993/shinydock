# Install window (the DMG)

The window people see when they open the SmartDock download: the app on the left, Applications on the right, and art showing the way.

| File | What it is |
| --- | --- |
| `background.png`, `background@2x.png` | The art in use: C Dot-matrix arrow (640×400 and its Retina copy). |
| `options/A–D.svg` | The four styles: A Fiber bridge, B Glass shelf, C Dot-matrix arrow, D Daylight. |
| `gen.js`, `render.js` | Make the styles and render the chosen one: `node gen.js && node render.js A` (needs Playwright). |

`scripts/release.sh` builds the DMG with `dmgbuild` using `scripts/dmg-settings.py`.
