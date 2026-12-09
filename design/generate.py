#!/usr/bin/python3 -I
"""Writes all Bêşop pictures as SVG (folder svg/). They are rendered afterwards with render.sh.
Imagery: a trail of dots that gets smaller and vanishes (bêşop = without a trace),
and a rising sun with 21 rays made of such trails. Colours as in Têkilî."""
import math, os
G1, G2, G3, G4, GOLD, PAPER = "#0FA369", "#0A5C46", "#063A2D", "#04211A", "#F5B301", "#F4F7F5"
OUT_DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "svg")
MOTTO = "Me bi ciwantî dest pê kir, em ê bi ciwantî bi ser bikevin"

def svg(name, w, h, body, vb=None):
    vb = vb or f"0 0 {w} {h}"
    with open(os.path.join(OUT_DIR, name), "w", encoding="utf-8") as f:
        f.write(f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="{vb}">\n{body}\n</svg>\n')

def trail(x0, y0, x1, y1, n, r0, r1, color=GOLD, first=None, bend=0.0, o0=1.0, o1=0.15):
    """n dots from (x0,y0) to (x1,y1), size r0→r1, opacity o0→o1; bend curves the line."""
    out = []
    dx, dy = x1 - x0, y1 - y0
    nx, ny = -dy, dx
    for i in range(n):
        t = i / (n - 1)
        b = math.sin(math.pi * t) * bend
        x, y = x0 + dx * t + nx * b, y0 + dy * t + ny * b
        r = r0 + (r1 - r0) * t
        o = o0 + (o1 - o0) * t
        c = first if (first and i == 0) else color
        out.append(f'<circle cx="{x:.2f}" cy="{y:.2f}" r="{r:.2f}" fill="{c}" fill-opacity="{o:.2f}"/>')
    return "\n".join(out)

def tile(s, rx=None, ident="k"):
    rx = rx or s * 0.22
    return (f'<defs><linearGradient id="{ident}" x1="0" y1="0" x2="1" y2="1">'
            f'<stop offset="0" stop-color="{G1}"/><stop offset="0.55" stop-color="{G2}"/><stop offset="1" stop-color="{G3}"/></linearGradient></defs>'
            f'<rect x="{s*0.03:.2f}" y="{s*0.03:.2f}" width="{s*0.94:.2f}" height="{s*0.94:.2f}" rx="{rx:.2f}" fill="url(#{ident})"/>')

# --- Mark: tile with a vanishing trail
def mark(s=128):
    return tile(s) + "\n" + trail(s*0.24, s*0.74, s*0.81, s*0.27, 5, s*0.092, s*0.028, first="#ffffff", bend=-0.16, o1=0.5)
svg("mark.svg", 128, 128, mark())
svg("mark-round.svg", 128, 128,
    f'<defs><linearGradient id="k" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="{G1}"/><stop offset="0.55" stop-color="{G2}"/><stop offset="1" stop-color="{G3}"/></linearGradient></defs>'
    f'<circle cx="64" cy="64" r="60" fill="url(#k)"/>\n' + trail(32, 90, 100, 40, 5, 13, 4, first="#ffffff", bend=-0.16, o1=0.45))

# --- Word mark (light text) and installer header (dark text)
def word(color, x, y, size, anchor="middle"):
    return f'<text x="{x}" y="{y}" text-anchor="{anchor}" font-family="Archivo" font-weight="600" font-size="{size}" letter-spacing="{size*0.01:.2f}" fill="{color}">Bêşop</text>'
svg("wordmark.svg", 640, 220, word("#ffffff", 320, 140, 120) + "\n" + trail(205, 182, 435, 182, 9, 6.5, 1.6, o1=0.2))
svg("wordmark-dark.svg", 640, 220, word(G3, 320, 140, 120) + "\n" + trail(205, 182, 435, 182, 9, 6.5, 1.6, color=G1, o1=0.2))
svg("about.svg", 700, 350, f'<g transform="translate(110,105) scale(1.1)">{mark()}</g>' + word(G3, 280, 222, 138, "start"))
svg("installer-header.svg", 269, 45, f'<g transform="translate(2,2) scale(0.32)">{mark()}</g>' + word(G3, 52, 33, 30, "start"))

# --- Splash (boot menu), 640x480
svg("splash.svg", 640, 480,
    f'<defs><radialGradient id="h" cx="0.5" cy="1.05" r="0.9"><stop offset="0" stop-color="{G2}"/><stop offset="0.6" stop-color="{G3}"/><stop offset="1" stop-color="{G4}"/></radialGradient></defs>'
    f'<rect width="640" height="480" fill="url(#h)"/>\n' + word("#ffffff", 320, 300, 84) + "\n" + trail(240, 328, 400, 328, 9, 4.6, 1.2, o1=0.2)
    + f'\n<text x="320" y="366" text-anchor="middle" font-family="Archivo" font-size="15" fill="{GOLD}">{MOTTO}</text>')

# --- Wallpaper: sun with 21 rays made of vanishing trails
def sun(w, h, cx, cy, inner, outer, brightness=1.0, points=17):
    out = []
    for k in range(21):
        a = math.pi + math.pi * (k + 0.5) / 21          # upper half circle
        ca, sa = math.cos(a), math.sin(a)
        gold = (k % 5 == 2)
        out.append(trail(cx + ca*inner, cy + sa*inner, cx + ca*outer, cy + sa*outer, points,
                        h*0.0075, h*0.0012, color=GOLD if gold else G1, o0=(0.55 if gold else 0.50)*brightness, o1=0.0))
    return "\n".join(out)
def background(name, w, h, dark=False):
    cx, cy = w*0.5, h*1.06
    a, b, c = (G3, G4, "#021410") if dark else (G2, G3, G4)
    body = (f'<defs><radialGradient id="h" gradientUnits="userSpaceOnUse" cx="{cx}" cy="{cy}" r="{w*0.75}">'
            f'<stop offset="0" stop-color="{a}"/><stop offset="0.55" stop-color="{b}"/><stop offset="1" stop-color="{c}"/></radialGradient></defs>'
            f'<rect width="{w}" height="{h}" fill="url(#h)"/>\n'
            f'<circle cx="{cx}" cy="{cy}" r="{h*0.26}" fill="{G1}" fill-opacity="{0.10 if dark else 0.16}"/>\n'
            f'<circle cx="{cx}" cy="{cy}" r="{h*0.20}" fill="{GOLD}" fill-opacity="{0.10 if dark else 0.16}"/>\n'
            + sun(w, h, cx, cy, h*0.31, h*0.95, 0.6 if dark else 1.0))
    svg(name, w, h, body)
background("wallpaper.svg", 2560, 1600)
background("lock-screen.svg", 2560, 1600, dark=True)

# --- Program icons (tile + white sign, gold as accent)
W = 'fill="#ffffff"'
def symbol(name, glyph, s=64):
    svg(name, s, s, tile(64) + "\n" + glyph, vb="0 0 64 64")
symbol("persistent-storage.svg",   # lock
    f'<path d="M22 29v-6a10 10 0 0 1 20 0v6" fill="none" stroke="{GOLD}" stroke-width="5" stroke-linecap="round"/>'
    f'<rect x="16" y="28" width="32" height="24" rx="5" {W}/><circle cx="32" cy="38" r="3.6" fill="{G2}"/><rect x="30.4" y="38" width="3.2" height="8" rx="1.6" fill="{G2}"/>')
symbol("backup.svg",       # two sticks, arrow between them
    f'<rect x="11" y="20" width="16" height="28" rx="4" {W}/><rect x="15" y="13" width="8" height="8" rx="1.5" {W} fill-opacity="0.75"/>'
    f'<rect x="37" y="20" width="16" height="28" rx="4" {W}/><rect x="41" y="13" width="8" height="8" rx="1.5" {W} fill-opacity="0.75"/>'
    f'<path d="M25 34h13m-5-5 5 5-5 5" fill="none" stroke="{GOLD}" stroke-width="4" stroke-linecap="round" stroke-linejoin="round"/>')
symbol("installer.svg",        # stick with arrow down
    f'<rect x="21" y="24" width="22" height="30" rx="5" {W}/><rect x="25.5" y="12" width="13" height="13" rx="2" {W} fill-opacity="0.75"/>'
    f'<path d="M32 30v14m-6-6 6 6 6-6" fill="none" stroke="{GOLD}" stroke-width="4" stroke-linecap="round" stroke-linejoin="round"/>', s=48)
symbol("whisperback.svg",         # speech bubble with exclamation mark
    f'<path d="M14 16h36a5 5 0 0 1 5 5v20a5 5 0 0 1-5 5H31l-10 8v-8h-7a5 5 0 0 1-5-5V21a5 5 0 0 1 5-5z" {W}/>'
    f'<rect x="29.6" y="21" width="4.8" height="13" rx="2.4" fill="{GOLD}"/><circle cx="32" cy="40" r="2.8" fill="{GOLD}"/>', s=48)

# --- Tor connection: icon and status signs
def triangle(cx, cy, r, stroke, node, line="#ffffff", base=GOLD, dot="#ffffff"):
    p = [(cx, cy - r), (cx - r*0.87, cy + r*0.6), (cx + r*0.87, cy + r*0.6)]
    return (f'<g fill="none" stroke-width="{stroke}" stroke-linecap="round"><path d="M{p[1][0]:.1f} {p[1][1]:.1f} L{p[0][0]:.1f} {p[0][1]:.1f} L{p[2][0]:.1f} {p[2][1]:.1f}" stroke="{line}"/>'
            f'<path d="M{p[1][0]:.1f} {p[1][1]:.1f} L{p[2][0]:.1f} {p[2][1]:.1f}" stroke="{base}"/></g>'
            + "".join(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{node}" fill="{dot}"/>' for x, y in p))
svg("tor-connection.svg", 128, 128,
    f'<defs><linearGradient id="k" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="{G1}"/><stop offset="0.55" stop-color="{G2}"/><stop offset="1" stop-color="{G3}"/></linearGradient></defs>'
    f'<circle cx="64" cy="64" r="60" fill="url(#k)"/>' + triangle(64, 68, 34, 6, 11))

# --- Pictures in the "Tor connection" window (350x400)
def blob(): return f'<path d="M40 150C40 70 120 30 190 45s130 60 125 150-60 160-150 165S40 240 40 150z" fill="{G1}" fill-opacity="0.13"/>'
def computer(x, y, s=1.0, color=G2):
    return (f'<g transform="translate({x},{y}) scale({s})"><rect x="0" y="0" width="84" height="56" rx="6" fill="{color}"/><rect x="7" y="7" width="70" height="42" rx="2" fill="{PAPER}"/>'
            f'<path d="M-12 62h108l-8 10H-4z" fill="{color}"/></g>')
def globe(cx, cy, r, color=G2):
    return (f'<g fill="none" stroke="{color}" stroke-width="5"><circle cx="{cx}" cy="{cy}" r="{r}" fill="{PAPER}"/><ellipse cx="{cx}" cy="{cy}" rx="{r*0.42:.1f}" ry="{r}"/>'
            f'<path d="M{cx-r} {cy}h{2*r}M{cx-r*0.86:.1f} {cy-r*0.5:.1f}h{r*1.72:.1f}M{cx-r*0.86:.1f} {cy+r*0.5:.1f}h{r*1.72:.1f}"/></g>')
def node(x, y, r=17, color=G1): return f'<circle cx="{x}" cy="{y}" r="{r}" fill="{color}"/><circle cx="{x}" cy="{y}" r="{r*0.38:.1f}" fill="#ffffff"/>'
def dashed_line(pts, color=G2):
    d = "M" + " L".join(f"{x} {y}" for x, y in pts)
    return f'<path d="{d}" fill="none" stroke="{color}" stroke-width="4" stroke-dasharray="2 11" stroke-linecap="round"/>'
route = [(88, 300), (120, 215), (215, 240), (240, 150), (262, 96)]
svg("tor-circuit.svg", 350, 400,          # connect: computer → three relays → network
    blob() + dashed_line(route) + computer(40, 300, 1.0) + node(120, 215) + node(215, 240, color=GOLD) + node(240, 150) + globe(262, 80, 34))
svg("tor-relays.svg", 350, 400,    # hide / offline: three relays, shield
    blob() + f'<path d="M175 70l95 34v78c0 62-40 108-95 132-55-24-95-70-95-132v-78z" fill="{PAPER}" stroke="{G2}" stroke-width="6" stroke-linejoin="round"/>'
    + triangle(175, 190, 62, 7, 17, line=G2, base=GOLD, dot=G1))
svg("tor-bridge.svg", 350, 400,      # bridge: arch over a gap, a trail crosses and vanishes
    blob() + f'<path d="M35 290h95v60H35zM220 290h95v60h-95z" fill="{G2}"/>'
    f'<path d="M95 290C120 170 230 170 255 290" fill="none" stroke="{G2}" stroke-width="12" stroke-linecap="round"/>'
    f'<path d="M135 290v-62M175 290v-88M215 290v-62" stroke="{G2}" stroke-width="5" stroke-linecap="round"/>'
    + trail(70, 160, 280, 120, 8, 10, 3, bend=-0.18, o1=0.25))
print("SVG written:", ", ".join(sorted(os.listdir(OUT_DIR))))
