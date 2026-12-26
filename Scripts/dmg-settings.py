"""Settings consumed by dmgbuild. Only the build host needs Python."""
from pathlib import Path

base = Path.cwd()
app = base / "dist" / "YarnCat.app"
files = [str(app)]
symlinks = {"Applications": "/Applications"}
icon_locations = {"YarnCat.app": (139, 163), "Applications": (461, 163)}
icon_size = 104
text_size = 13
background = str(base / ".build" / "Install.png")
icon = str(app / "Contents" / "Resources" / "YarnCat.icns")
window_rect = ((160, 180), (600, 360))
format = "UDZO"
filesystem = "HFS+"
