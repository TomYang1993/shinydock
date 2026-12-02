# SmartDock app icon ("Fiber bundle")

Six glowing fibers (green → cyan → blue → violet → purple) fan up out of a glass Dock bar on deep navy. At 16 and 32 px a simpler four-fiber version is used.

| File | What it is |
| --- | --- |
| `SmartDock.icon` | Icon Composer source (Liquid Glass, Default / Dark / Mono). Open it in Icon Composer (Xcode → Open Developer Tool). |
| `layers/` | Flat SVG layers (background, fibers, tips, dock). `SmartDock.icon` uses fibers, tips and dock; its background is the navy fill. |
| `master.svg`, `master-small.svg` | Flat full-size and small-size renders of the design. |
| `exports/SmartDock-icon-1024.png` | 1024 px master PNG (for the website and videos). |
| `exports/SmartDock.icns`, `exports/AppIcon.iconset/` | macOS icon set rendered from the SVGs. |
| `fiber.js`, `render.js` | Generate the SVGs and PNGs (`node fiber.js && node render.js`, needs Playwright). |

Wired into the app build by `scripts/make-bundle.sh`: `exports/SmartDock.icns` becomes `AppIcon.icns`, and `SmartDock.icon` is compiled with `actool` into `Assets.car` (Liquid Glass on macOS 26+).
