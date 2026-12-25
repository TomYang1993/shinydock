# dmgbuild settings for the SmartDock install window (used by scripts/release.sh).
# Background art lives in design/dmg-window/ (background.png + background@2x.png).
import os

app = defines["app"]            # path to SmartDock.app, passed with -D app=...
root = defines["root"]          # repo root

format = "UDZO"
files = [app]
symlinks = {"Applications": "/Applications"}
background = os.path.join(root, "design/dmg-window/background.png")  # @2x is picked up too

# 640x400 picture; window rect includes the title bar, so add its height (32 pt on macOS 26).
window_rect = ((200, 120), (640, 432))
default_view = "icon-view"
show_status_bar = show_tab_view = show_toolbar = show_pathbar = show_sidebar = False
icon_size = 128
text_size = 13
label_pos = "bottom"
# Icon centres, matching the art (design/dmg-window/gen.js: AX, BX, IY).
icon_locations = {"SmartDock.app": (160, 186), "Applications": (480, 186)}
# Let Finder handle the extension. Forcing it hidden adds com.apple.FinderInfo
# to the signed app, which fails strict code signature verification.
