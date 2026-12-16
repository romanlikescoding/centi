# dmgbuild layout for centi.dmg. Used by `./build.sh dmg`; positions match Tools/make-dmg-background.swift.
files = ["build/centi.app"]
symlinks = {"Applications": "/Applications"}
background = "build/dmg-background.tiff"
window_rect = ((200, 200), (640, 400))
icon_size = 128
text_size = 13
show_status_bar = show_tab_view = show_toolbar = show_pathbar = show_sidebar = False
icon_locations = {"centi.app": (160, 190), "Applications": (480, 190)}
format = "UDZO"
