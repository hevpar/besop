# Design of Bêşop

* `generate.py` writes all pictures as SVG into `svg/` (mark, word mark, boot splash, wallpaper, lock screen, program icons, pictures in the "Tor connection" window).
* `render.sh <tails-source-tree>` runs `generate.py` and puts the pictures in place in the source tree. It needs `inkscape`, ImageMagick and the Archivo typeface. Text is converted to paths.
* `fixed/` contains the two status icons of the top bar (Tor connected, Tor disconnected). They are drawn by hand and go to `usr/share/icons/hicolor/scalable/status/` in the source tree.
* `colors-gtk3.css` holds the colours for GTK 3 programs.
* Colours: green `#0FA369`, dark green `#0A5C46`, deep green `#063A2D`, gold `#F5B301`. White text only stands on the dark green (contrast about 8:1).
* Imagery: a trail of dots that gets smaller and vanishes (bêşop means "without a trace"), and a rising sun with 21 rays made of such trails.
* The mark is a draft.

The committed SVG files in `svg/` are exactly what `generate.py` writes.
