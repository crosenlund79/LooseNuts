"""2D template graphics (PNG): the company-car door branding and the fictional
manufacturers' badges.  Drawn with Pillow at 4x and downsampled for clean edges.
All designs are original; none is derived from a real manufacturer's logo.

    python3 graphics.py ../../assets/graphics
"""
import math
import os
import sys
from PIL import Image, ImageDraw, ImageFont, ImageFilter

S = 4                                   # supersampling
FONT = "/usr/share/fonts/opentype/inter/Inter-Black.otf"


def hexc(h, a=255):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) + (a,)


def canvas(w, h):
    return Image.new("RGBA", (w * S, h * S), (0, 0, 0, 0))


def finish(img, w, h, path):
    img = img.resize((w, h), Image.LANCZOS)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.save(path)
    print("  wrote", path)


def poly_regular(cx, cy, r, n, rot=0.0):
    return [(cx + r * math.cos(rot + i * 2 * math.pi / n), cy + r * math.sin(rot + i * 2 * math.pi / n)) for i in range(n)]


def thick_path(d, pts, width, fill):
    d.line(pts, fill=fill, width=int(width), joint="curve")
    for p in (pts[0], pts[-1]):
        d.ellipse([p[0] - width / 2, p[1] - width / 2, p[0] + width / 2, p[1] + width / 2], fill=fill)


def text_center(d, cx, cy, txt, size, fill, stroke=0, stroke_fill=None):
    f = ImageFont.truetype(FONT, int(size))
    d.text((cx, cy), txt, font=f, fill=fill, anchor="mm", stroke_width=int(stroke), stroke_fill=stroke_fill)


# ----------------------------------------------------------------- company car

def company_door(path):
    """"LOOSE NUTS!" door branding with a hex nut and a spanner."""
    W, H = 512, 256
    img = canvas(W, H)
    d = ImageDraw.Draw(img)
    s = S
    red, cream, ink = hexc("#e2453c"), hexc("#fff6e0"), hexc("#3a2430")
    # soft drop shadow
    sh = canvas(W, H)
    sd = ImageDraw.Draw(sh)
    for dy, col in ((10, ink),):
        text_center(sd, 308 * s, 92 * s + dy * s, "LOOSE", 88 * s, col, 14 * s, col)
        text_center(sd, 308 * s, 182 * s + dy * s, "NUTS!", 88 * s, col, 14 * s, col)
    img.alpha_composite(sh.filter(ImageFilter.GaussianBlur(4 * s)))
    # hex nut emblem on the left
    cx, cy = 68 * s, 136 * s
    d.polygon(poly_regular(cx, cy, 58 * s, 6, math.pi / 6), fill=ink)
    d.polygon(poly_regular(cx, cy, 47 * s, 6, math.pi / 6), fill=hexc("#f2b632"))
    d.polygon(poly_regular(cx - 6 * s, cy - 8 * s, 30 * s, 6, math.pi / 6), fill=hexc("#ffd76a"))
    d.ellipse([cx - 19 * s, cy - 19 * s, cx + 19 * s, cy + 19 * s], fill=ink)
    # wordmark, slightly bouncy
    for i, (word, y, rot) in enumerate((("LOOSE", 92, -3), ("NUTS!", 182, 2))):
        layer = canvas(W, H)
        ld = ImageDraw.Draw(layer)
        text_center(ld, 308 * s, y * s, word, 88 * s, red, 13 * s, cream)
        layer = layer.rotate(rot, center=(308 * s, y * s), resample=Image.BICUBIC)
        img.alpha_composite(layer)
    finish(img, W, H, path)


# ----------------------------------------------------------------- brand badges
# Each badge is 256x256: an emblem shape in the brand colours with a pictogram.

def badge_base(d, shape, c1, c2, ink):
    s = S
    C = 128 * s
    if shape == "circle":
        d.ellipse([10 * s, 10 * s, 246 * s, 246 * s], fill=ink)
        d.ellipse([22 * s, 22 * s, 234 * s, 234 * s], fill=c1)
        d.ellipse([34 * s, 34 * s, 222 * s, 222 * s], fill=c2)
    elif shape == "hex":
        d.polygon(poly_regular(C, C, 122 * s, 6, math.pi / 6), fill=ink)
        d.polygon(poly_regular(C, C, 108 * s, 6, math.pi / 6), fill=c1)
        d.polygon(poly_regular(C, C, 94 * s, 6, math.pi / 6), fill=c2)
    elif shape == "rounded":
        d.rounded_rectangle([12 * s, 30 * s, 244 * s, 226 * s], 48 * s, fill=ink)
        d.rounded_rectangle([24 * s, 42 * s, 232 * s, 214 * s], 38 * s, fill=c1)
        d.rounded_rectangle([36 * s, 54 * s, 220 * s, 202 * s], 28 * s, fill=c2)
    elif shape == "square":
        d.rounded_rectangle([18 * s, 18 * s, 238 * s, 238 * s], 30 * s, fill=ink)
        d.rounded_rectangle([30 * s, 30 * s, 226 * s, 226 * s], 22 * s, fill=c1)
        d.rounded_rectangle([42 * s, 42 * s, 214 * s, 214 * s], 14 * s, fill=c2)
    elif shape == "triangle":
        pts = [(C, 14 * s), (244 * s, 226 * s), (12 * s, 226 * s)]
        d.polygon(pts, fill=ink)
        d.polygon([(C, 40 * s), (222 * s, 212 * s), (34 * s, 212 * s)], fill=c1)
        d.polygon([(C, 62 * s), (202 * s, 200 * s), (54 * s, 200 * s)], fill=c2)
    elif shape == "lozenge":       # long stretched octagon
        pts = [(40, 70), (216, 70), (248, 110), (248, 146), (216, 186), (40, 186), (8, 146), (8, 110)]
        d.polygon([(x * s, y * s) for x, y in pts], fill=ink)
        pts2 = [(46, 82), (210, 82), (236, 114), (236, 142), (210, 174), (46, 174), (20, 142), (20, 114)]
        d.polygon([(x * s, y * s) for x, y in pts2], fill=c1)
    elif shape == "cog":
        pts = []
        for i in range(48):
            a = i * 2 * math.pi / 48
            r = 122 if (i // 3) % 2 == 0 else 104
            pts.append((C + r * s * math.cos(a), C + r * s * math.sin(a)))
        d.polygon(pts, fill=ink)
        d.ellipse([30 * s, 30 * s, 226 * s, 226 * s], fill=c1)
        d.ellipse([42 * s, 42 * s, 214 * s, 214 * s], fill=c2)


def logo_fiasco(d, c1, c2, ink):
    s = S
    badge_base(d, "rounded", c1, c2, ink)
    # a cheerful puff of smoke with a little spark: the car "went fiasco"
    for (x, y, r) in ((92, 140, 34), (128, 118, 40), (166, 138, 32), (128, 152, 34)):
        d.ellipse([(x - r) * s, (y - r) * s, (x + r) * s, (y + r) * s], fill=hexc("#fff6e0"))
    star = []
    for i in range(10):
        a = -math.pi / 2 + i * math.pi / 5
        r = 30 if i % 2 == 0 else 13
        star.append(((176 + r * math.cos(a)) * s, (92 + r * math.sin(a)) * s))
    d.polygon(star, fill=hexc("#ffd23f"), outline=ink, width=4 * s)
    text_center(d, 124 * s, 140 * s, "F", 70 * s, c1)


def logo_wobbelwerk(d, c1, c2, ink):
    s = S
    badge_base(d, "cog", c1, c2, ink)
    # a boingy coil spring ("built to wobble"); deliberately no letter, so the
    # badge reads as its own mark rather than a lettered roundel
    pts = []
    for i in range(241):
        t = i / 240
        a = t * 2 * math.pi * 5.5
        x = 66 + t * 124 + 22 * math.sin(a)
        y = 128 - 40 * math.cos(a)
        pts.append((x * s, y * s))
    thick_path(d, pts, 20 * s, ink)
    thick_path(d, pts, 9 * s, hexc("#ffd23f"))
    for x in (56, 200):                                  # end caps
        d.rounded_rectangle([(x - 6) * s, 78 * s, (x + 6) * s, 178 * s], 5 * s, fill=ink)


def logo_renoodle(d, c1, c2, ink):
    s = S
    badge_base(d, "square", c1, c2, ink)
    # one long noodle tied in a loose knot (a lemniscate with a dangling end)
    pts = []
    for i in range(121):
        t = i / 120 * 2 * math.pi
        x = 128 + 70 * math.cos(t) / (1 + math.sin(t) ** 2)
        y = 122 + 70 * math.sin(t) * math.cos(t) / (1 + math.sin(t) ** 2)
        pts.append((x * s, y * s))
    tail = [(128 * s + 70 * s, 122 * s), (200 * s, 150 * s), (186 * s, 180 * s), (168 * s, 190 * s)]
    thick_path(d, pts, 22 * s, ink)
    thick_path(d, tail, 22 * s, ink)
    thick_path(d, pts, 12 * s, hexc("#ffe7a0"))
    thick_path(d, tail, 12 * s, hexc("#ffe7a0"))


def logo_bayerbolt(d, c1, c2, ink):
    s = S
    badge_base(d, "hex", c1, c2, ink)
    bolt = [(140, 44), (84, 136), (124, 136), (104, 212), (176, 108), (134, 108), (160, 44)]
    d.polygon([(x * s, y * s) for x, y in bolt], fill=hexc("#ffd23f"), outline=ink, width=7 * s)


def logo_baronstahl(d, c1, c2, ink):
    s = S
    badge_base(d, "circle", c1, c2, ink)
    # a monocle with its chain, under a little three-point coronet of dots
    d.ellipse([78 * s, 86 * s, 170 * s, 178 * s], outline=ink, width=14 * s)
    d.ellipse([92 * s, 100 * s, 156 * s, 164 * s], fill=hexc("#dff2ff"))
    d.ellipse([104 * s, 108 * s, 124 * s, 124 * s], fill=hexc("#ffffff"))
    chain = [(166 * s, 158 * s), (184 * s, 182 * s), (176 * s, 204 * s), (192 * s, 214 * s)]
    thick_path(d, chain, 6 * s, ink)
    for x in (96, 124, 152):
        d.ellipse([(x - 9) * s, 50 * s, (x + 9) * s, 68 * s], fill=ink)


def logo_schnellwerk(d, c1, c2, ink):
    s = S
    badge_base(d, "rounded", c1, c2, ink)
    # a dashing hare's head with speed lines
    for i, y in enumerate((104, 128, 152)):
        thick_path(d, [(52 * s, y * s), ((96 - i * 10) * s, y * s)], 9 * s, ink)
    d.ellipse([112 * s, 104 * s, 196 * s, 170 * s], fill=hexc("#f6efe4"), outline=ink, width=6 * s)
    for ex, rot in ((126, -30), (150, -18)):
        ear = Image.new("RGBA", (256 * s, 256 * s))
        ed = ImageDraw.Draw(ear)
        ed.ellipse([(ex - 12) * s, 40 * s, (ex + 12) * s, 120 * s], fill=hexc("#f6efe4"), outline=ink, width=6 * s)
        ear = ear.rotate(rot, center=(ex * s, 116 * s), resample=Image.BICUBIC)
        d._image.alpha_composite(ear)
    d.ellipse([166 * s, 124 * s, 178 * s, 136 * s], fill=ink)
    d.ellipse([188 * s, 140 * s, 200 * s, 152 * s], fill=hexc("#ff8fa8"))


def logo_furore(d, c1, c2, ink):
    s = S
    badge_base(d, "triangle", c1, c2, ink)
    # an erupting volcano: passion, volume, paperwork
    d.polygon([(70 * s, 192 * s), (110 * s, 128 * s), (146 * s, 128 * s), (186 * s, 192 * s)], fill=ink)
    for (x, y, r, col) in ((116, 112, 16, "#ff6a2a"), (138, 98, 20, "#ffd23f"), (128, 80, 13, "#ff6a2a")):
        d.ellipse([(x - r) * s, (y - r) * s, (x + r) * s, (y + r) * s], fill=hexc(col))


def logo_lamborweenie(d, c1, c2, ink):
    s = S
    badge_base(d, "lozenge", c1, c2, ink)
    gold = hexc("#ffcf4a")
    # a very long, very low sausage dog
    d.rounded_rectangle([58 * s, 112 * s, 190 * s, 146 * s], 17 * s, fill=gold)
    d.ellipse([172 * s, 98 * s, 214 * s, 132 * s], fill=gold)
    d.polygon([(204 * s, 110 * s), (230 * s, 118 * s), (204 * s, 128 * s)], fill=gold)
    d.polygon([(178 * s, 102 * s), (172 * s, 134 * s), (190 * s, 116 * s)], fill=c1)
    for x in (68, 92, 160, 180):
        d.rounded_rectangle([x * s, 138 * s, (x + 9) * s, 158 * s], 4 * s, fill=gold)
    thick_path(d, [(60 * s, 120 * s), (40 * s, 102 * s)], 8 * s, gold)
    d.ellipse([200 * s, 108 * s, 207 * s, 115 * s], fill=ink)


def logo_bellavelo(d, c1, c2, ink):
    s = S
    badge_base(d, "circle", c1, c2, ink)
    # a swallow in flight: swept wings, forked tail
    wings = [(40, 112), (88, 104), (118, 120), (128, 128), (138, 120), (168, 104), (216, 112),
             (170, 122), (140, 140), (128, 150), (116, 140), (86, 122)]
    d.polygon([(x * s, y * s) for x, y in wings], fill=ink)
    tail = [(118, 142), (104, 196), (128, 168), (152, 196), (138, 142)]
    d.polygon([(x * s, y * s) for x, y in tail], fill=ink)
    d.ellipse([112 * s, 98 * s, 144 * s, 150 * s], fill=ink)
    d.ellipse([116 * s, 132 * s, 140 * s, 152 * s], fill=hexc("#e8453c"))
    d.polygon([(122 * s, 100 * s), (128 * s, 86 * s), (134 * s, 100 * s)], fill=ink)


def logo_fumble(d, c1, c2, ink):
    s = S
    badge_base(d, "circle", c1, c2, ink)
    # an upside-down horseshoe (luck pouring out) with nail holes
    d.pieslice([62 * s, 70 * s, 194 * s, 202 * s], 180, 360, fill=ink)
    d.rectangle([62 * s, 135 * s, 98 * s, 190 * s], fill=ink)
    d.rectangle([158 * s, 135 * s, 194 * s, 190 * s], fill=ink)
    d.pieslice([90 * s, 98 * s, 166 * s, 174 * s], 180, 360, fill=c2)
    d.rectangle([90 * s, 135 * s, 166 * s, 196 * s], fill=c2)
    # nail holes
    for (x, y) in ((80, 160), (84, 124), (104, 92), (152, 92), (172, 124), (176, 160)):
        d.ellipse([(x - 5) * s, (y - 5) * s, (x + 5) * s, (y + 5) * s], fill=c2)
    for (x, y) in ((114, 206), (142, 214)):
        d.ellipse([(x - 6) * s, (y - 6) * s, (x + 6) * s, (y + 6) * s], fill=hexc("#ffd23f"))


def logo_chevroloco(d, c1, c2, ink):
    s = S
    badge_base(d, "circle", c1, c2, ink)
    # a spinning spiral: loco motion
    pts = []
    for i in range(200):
        t = i / 199
        a = t * 5.2 * math.pi
        r = 8 + t * 74
        pts.append(((128 + r * math.cos(a)) * s, (128 + r * math.sin(a)) * s))
    thick_path(d, pts, 16 * s, ink)
    thick_path(d, pts, 7 * s, hexc("#ffd23f"))


def logo_brikk(d, c1, c2, ink):
    s = S
    badge_base(d, "square", c1, c2, ink)
    # three stacked bricks: safely square
    brick = hexc("#e0703f")
    for (x0, y0, x1, y1) in ((60, 140, 124, 180), (132, 140, 196, 180), (96, 92, 160, 132)):
        d.rounded_rectangle([x0 * s, y0 * s, x1 * s, y1 * s], 6 * s, fill=brick, outline=ink, width=6 * s)


BRANDS = {
    # id: (draw, primary, secondary, ink)
    "fiasco": (logo_fiasco, "#e8453c", "#ffd8b8", "#3a2430"),
    "wobbelwerk": (logo_wobbelwerk, "#3fb8a4", "#fff4dc", "#1f3a3a"),
    "renoodle": (logo_renoodle, "#ffc83a", "#2c2a30", "#1a1a20"),
    "bayerbolt": (logo_bayerbolt, "#c6d0dc", "#1f3c88", "#141a2c"),
    "baronstahl": (logo_baronstahl, "#c9ced6", "#f4f1ea", "#2a2a33"),
    "schnellwerk": (logo_schnellwerk, "#d8a63a", "#2b2b2f", "#141416"),
    "furore": (logo_furore, "#ffd23f", "#d62828", "#2a1416"),
    "lamborweenie": (logo_lamborweenie, "#2a2a2e", "#2a2a2e", "#ffcf4a"),
    "bellavelo": (logo_bellavelo, "#2e9e5b", "#fff3dc", "#1f3b2c"),
    "fumble": (logo_fumble, "#fff3dc", "#2b5aa0", "#1c2c4a"),
    "chevroloco": (logo_chevroloco, "#ff7a1a", "#2a2026", "#2a2026"),
    "brikk": (logo_brikk, "#4a6f8a", "#e9eef2", "#1f2f3c"),
}


def brand_logo(bid, path):
    fn, c1, c2, ink = BRANDS[bid]
    img = canvas(256, 256)
    d = ImageDraw.Draw(img)
    fn(d, hexc(c1), hexc(c2), hexc(ink))
    finish(img, 256, 256, path)


if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else "."
    which = sys.argv[2:]
    if not which or "company" in which:
        company_door(os.path.join(out, "template_company_door.png"))
    for bid in BRANDS:
        if not which or bid in which or "brands" in which:
            brand_logo(bid, os.path.join(out, "brands", "template_logo_%s.png" % bid))
