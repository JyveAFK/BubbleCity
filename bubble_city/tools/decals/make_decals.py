#!/usr/bin/env python3
"""Draws the two sheets of bubble_city/decals/ from nothing: marks.png (stains, skids, scorches: white is where the mark is) and
posters.png. Needs Pillow and numpy, and the DejaVu fonts (free). Run: python3 bubble_city/tools/decals/make_decals.py
The order of the tiles is the one in bubble_city/decals/mark_tiles.gd."""
import os
import random

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "..", "decals")
FONTS = "/usr/share/fonts/truetype/dejavu/"
TILE = 256
rng = np.random.default_rng(7)
random.seed(7)


def noise(w, h, cells, octaves=4, wrap_y=False):
    """Soft noise, 0 to 1."""
    out = np.zeros((h, w))
    total = 0.0
    for o in range(octaves):
        n = cells * 2 ** o
        grid = rng.random((n + 1, n + 1)).astype(np.float32)
        if wrap_y:
            grid[-1] = grid[0]
        im = Image.fromarray(grid).resize((w, h), Image.BICUBIC)
        out += np.asarray(im) * 0.5 ** o
        total += 0.5 ** o
    out /= total
    return np.clip((out - out.min()) / (out.max() - out.min()), 0, 1)


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


yy, xx = np.mgrid[0:TILE, 0:TILE] / (TILE - 1) * 2 - 1
far = np.hypot(xx, yy)
# Nothing touches a tile's edge, or its neighbour would show when it is seen small.
edge = 1 - smooth(0.86, 0.96, np.maximum(abs(xx), abs(yy)))


def blob(size, rough, soft):
    r = far + (noise(TILE, TILE, 4) - 0.5) * rough
    return 1 - smooth(size - soft, size, r)


def drops(count, low, high, spread):
    im = Image.new("L", (TILE * 2, TILE * 2))
    d = ImageDraw.Draw(im)
    for _ in range(count):
        x, y = (random.gauss(0, spread) * TILE + TILE for _ in range(2))
        r = random.uniform(low, high) * TILE
        d.ellipse([x - r, y - r * random.uniform(0.75, 1), x + r, y + r], fill=random.randint(120, 255))
    return np.asarray(im.filter(ImageFilter.GaussianBlur(1.5)).resize((TILE, TILE), Image.LANCZOS)) / 255.0


def crack(d, x, y, turn, steps, wide):
    for i in range(steps):
        turn += random.gauss(0, 0.35)
        nx, ny = x + np.cos(turn) * 22, y + np.sin(turn) * 22
        d.line([x, y, nx, ny], fill=255, width=max(1, round(wide * (1 - i / steps))))
        if random.random() < 0.22 and wide > 2:
            crack(d, nx, ny, turn + random.choice([-1, 1]) * random.uniform(0.6, 1.2), steps // 2, wide * 0.6)
        x, y = nx, ny


def stripe(mid, half, wob=0.0):
    x = xx - mid - wob
    tread = 0.72 + 0.28 * (np.sin(x / half * np.pi * 2.5) > -0.2)
    return (1 - smooth(half * 0.75, half, abs(x))) * tread


def tiles():
    grain = noise(TILE, TILE, 32, 2)
    out = []
    # 0: a tyre's own track, the same all along, filling the tile from top to bottom.
    out.append(stripe(0.0, 0.8) * (0.75 + 0.25 * noise(TILE, TILE, 16, 2, True)))
    # 1: old skid marks of both wheels, darker towards their end.
    fade = smooth(-0.92, 0.1, yy) * (1 - smooth(0.75, 0.93, yy))
    out.append((stripe(-0.62, 0.13) + stripe(0.62, 0.13) * 0.85) * fade * (0.5 + 0.5 * noise(TILE, TILE, 12)))
    # 2: drips of oil. 3: a patch of it. 4: one that has been driven through.
    out.append(np.maximum(drops(26, 0.01, 0.05, 0.3), blob(0.28, 0.35, 0.2) * 0.8))
    out.append(np.maximum(blob(0.72, 0.7, 0.45) * (0.55 + 0.45 * noise(TILE, TILE, 5)), drops(14, 0.01, 0.03, 0.42)))
    out.append((1 - smooth(0.25, 0.6, abs(xx) + (noise(TILE, TILE, 5) - 0.5) * 0.5)) * smooth(0.95, 0.2, abs(yy)) * smooth(0.25, 0.7, noise(TILE, TILE, 24, 2)))
    # 5: a hole that was filled with tar, its rim the darkest.
    box = np.maximum(abs(xx) / 0.78, abs(yy) / 0.8) + (noise(TILE, TILE, 6) - 0.5) * 0.1
    out.append((1 - smooth(0.97, 1.0, box)) * (0.5 + 0.12 * grain) + np.exp(-((box - 0.97) / 0.035) ** 2) * 0.5)
    # 6: cracks. 7: one long crack sealed with tar.
    im = Image.new("L", (TILE * 2, TILE * 2))
    d = ImageDraw.Draw(im)
    for i in range(5):
        crack(d, TILE, TILE, i * 1.26 + random.random(), 9, 5)
    out.append(np.asarray(im.filter(ImageFilter.GaussianBlur(1)).resize((TILE, TILE), Image.LANCZOS)) / 255.0)
    down = yy[:, 0]
    wob = (0.2 * np.sin(down * 2.3 + 0.6) + 0.09 * np.sin(down * 6.1) + 0.03 * np.sin(down * 17.0))[:, None]
    out.append((1 - smooth(0.05, 0.09, abs(xx - wob) + (grain - 0.5) * 0.03)) * 0.85)
    # 8, 9: burnt ground: black in the middle, rays and soot further out.
    for i in range(2):
        rays = np.zeros_like(xx)
        turn = np.arctan2(yy, xx)
        for k in range(26):
            a, reach = random.uniform(-np.pi, np.pi), random.uniform(0.55, 0.92)
            off = np.angle(np.exp(1j * (turn - a)))
            rays = np.maximum(rays, np.exp(-(off / random.uniform(0.04, 0.12)) ** 2) * (1 - smooth(reach * 0.5, reach, far)))
        soot = 1 - smooth(0.25, 0.88, far + (noise(TILE, TILE, 6) - 0.5) * 0.45)
        out.append(np.clip(np.maximum(soot * (0.72 + 0.28 * grain), rays * 0.6) * (1.05 - 0.25 * noise(TILE, TILE, 5)), 0, 1))
    # 10: old chewing gum and dirt on a pavement. 11: a drink that was dropped.
    out.append(np.maximum(drops(34, 0.008, 0.02, 0.38), blob(0.7, 0.9, 0.6) * 0.25))
    ring = blob(0.5, 0.8, 0.06)
    inner = np.asarray(Image.fromarray((ring * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(7))) / 255.0
    out.append(np.maximum(ring * (1.0 - 0.6 * inner), drops(18, 0.008, 0.025, 0.36) * 0.6))
    return [t if i == 0 else t * edge for i, t in enumerate(out)]


def marks():
    sheet = Image.new("L", (TILE * 4, TILE * 4))
    for i, t in enumerate(tiles()):
        sheet.paste(Image.fromarray((np.clip(t, 0, 1) * 255).astype(np.uint8)), (i % 4 * TILE, i // 4 * TILE))
    sheet.save(os.path.join(OUT, "marks.png"), optimize=True)


# ---------------------------------------------------------------- posters

PW, PH, S = 256, 384, 2  # drawn twice as large


def font(size, name="DejaVuSans-Bold.ttf"):
    return ImageFont.truetype(FONTS + name, round(size * S))


def put(d, text, y, size, fill, wide=226, x=PW / 2, name="DejaVuSans-Bold.ttf"):
    """A line in the middle, made smaller if it is too wide."""
    f = font(size, name)
    while d.textlength(text, font=f) > wide * S:
        size -= 1
        f = font(size, name)
    d.text((x * S, y * S), text, font=f, fill=fill, anchor="mm")


def paper(col):
    im = Image.new("RGB", (PW * S, PH * S), col)
    return im, ImageDraw.Draw(im)


def sc(*v):
    return [a * S for a in v]


def p_pizza():
    im, d = paper((188, 42, 30))
    d.polygon(sc(128, 330, 36, 132, 220, 132), fill=(240, 196, 84))
    d.rounded_rectangle(sc(28, 112, 228, 146), 16 * S, fill=(176, 108, 48))
    for x, y in [(90, 176), (150, 190), (118, 238), (142, 276)]:
        d.ellipse(sc(x - 15, y - 15, x + 15, y + 15), fill=(160, 32, 24))
    put(d, "HOT SLICE", 52, 46, (255, 240, 214))
    put(d, "ALL NIGHT. TO YOUR DOOR.", 352, 17, (255, 240, 214))
    return im


def p_cat():
    im, d = paper((232, 228, 214))
    put(d, "LOST CAT", 44, 44, (30, 30, 34))
    d.rectangle(sc(38, 78, 218, 250), fill=(150, 156, 160))
    d.ellipse(sc(82, 120, 174, 208), fill=(44, 42, 46))
    d.polygon(sc(86, 146, 88, 96, 122, 126), fill=(44, 42, 46))
    d.polygon(sc(170, 146, 168, 96, 134, 126), fill=(44, 42, 46))
    for x in (110, 146):
        d.ellipse(sc(x - 9, 150, x + 9, 168), fill=(214, 220, 90))
        d.ellipse(sc(x - 3, 150, x + 3, 168), fill=(20, 20, 20))
    d.rectangle(sc(60, 206, 196, 250), fill=(44, 42, 46))
    put(d, "ANSWERS TO \"BOSS\"", 278, 19, (30, 30, 34))
    put(d, "ONE EYE IS CHROME", 304, 19, (30, 30, 34))
    for i in range(8):
        d.line(sc(i * 32, 332, i * 32, 384), fill=(120, 116, 104), width=2)
        d.line(sc(i * 32 + 12, 342, i * 32 + 12, 376), fill=(90, 88, 84), width=3)
    return im


def p_band():
    im, d = paper((22, 20, 30))
    for i in range(9, 0, -1):
        c = (226, 60, 130) if i % 2 else (22, 20, 30)
        r = i * 13
        d.ellipse(sc(128 - r, 176 - r, 128 + r, 176 + r), fill=c)
    put(d, "NEON TEETH", 36, 40, (246, 236, 220))
    put(d, "+ THE SUMP PUMPS", 320, 21, (246, 236, 220))
    put(d, "DOORS AT MIDNIGHT", 350, 17, (226, 60, 130))
    return im


def p_market():
    im, d = paper((24, 74, 84))
    for i, x in enumerate((52, 128, 204)):
        y = 120 + (i % 2) * 26
        d.line(sc(x, 0, x, y - 34), fill=(230, 200, 130), width=3)
        d.ellipse(sc(x - 32, y - 38, x + 32, y + 38), fill=(236, 120, 44))
        for k in (-16, 0, 16):
            d.line(sc(x + k, y - 34, x + k, y + 34), fill=(190, 84, 30), width=3)
        d.rectangle(sc(x - 14, y - 44, x + 14, y - 36), fill=(60, 30, 20))
    put(d, "NIGHT", 228, 52, (250, 232, 190))
    put(d, "MARKET", 280, 52, (250, 232, 190))
    put(d, "UNDER THE OVERPASS", 334, 18, (236, 160, 90))
    return im


def p_union():
    im, d = paper((222, 182, 56))
    d.rectangle(sc(14, 14, 242, 370), outline=(28, 26, 24), width=6 * S)
    d.rounded_rectangle(sc(92, 76, 164, 196), 18 * S, fill=(28, 26, 24))
    for i in range(4):
        d.rounded_rectangle(sc(78 + i * 26, 56, 100 + i * 26, 116), 9 * S, fill=(28, 26, 24), outline=(222, 182, 56), width=3 * S)
    d.rectangle(sc(98, 190, 158, 222), fill=(28, 26, 24))
    put(d, "COURIERS", 258, 38, (28, 26, 24), 200)
    put(d, "UNITE", 300, 46, (28, 26, 24), 200)
    put(d, "HOT PAY FOR HOT PIZZA", 342, 15, (28, 26, 24), 200)
    return im


def p_troll():
    im, d = paper((58, 96, 62))
    d.rectangle(sc(0, 250, 256, 384), fill=(34, 58, 40))
    d.ellipse(sc(58, 84, 198, 236), fill=(128, 152, 118))
    d.rectangle(sc(70, 190, 186, 250), fill=(128, 152, 118))
    for x in (100, 156):
        d.ellipse(sc(x - 10, 136, x + 10, 152), fill=(248, 230, 120))
        d.polygon(sc(x - 8, 222, x + 8, 222, x, 192), fill=(240, 236, 220))
    d.rectangle(sc(84, 218, 172, 224), fill=(50, 40, 40))
    put(d, "BIG GRUMM", 44, 40, (246, 240, 220))
    put(d, "REMOVALS", 284, 38, (246, 240, 220))
    put(d, "NO STAIRS TOO NARROW", 322, 16, (210, 220, 180))
    put(d, "(WE WIDEN THEM)", 346, 16, (210, 220, 180))
    return im


def p_vote():
    im, d = paper((216, 220, 226))
    d.rectangle(sc(0, 0, 256, 92), fill=(34, 52, 104))
    d.ellipse(sc(84, 112, 172, 216), fill=(206, 168, 140))
    d.pieslice(sc(80, 100, 176, 190), 180, 360, fill=(70, 62, 58))
    d.polygon(sc(44, 286, 212, 286, 176, 216, 80, 216), fill=(34, 52, 104))
    d.polygon(sc(118, 216, 138, 216, 128, 268), fill=(190, 40, 44))
    d.arc(sc(106, 160, 150, 198), 20, 160, fill=(120, 50, 50), width=4 * S)
    put(d, "VOTE PLINTH", 46, 34, (240, 240, 240))
    put(d, "THE RAIN WILL STOP", 312, 19, (34, 52, 104))
    put(d, "(PROBABLY)", 342, 19, (34, 52, 104))
    return im


def p_scraps():
    """What is left of several, one over the other."""
    im = Image.new("RGB", (PW * S, PH * S), (186, 178, 158))
    for make in (p_market, p_vote, p_band):
        part = make()
        mask = Image.fromarray(((noise(PW * S, PH * S, 3) > 0.52) * 255).astype(np.uint8))
        im.paste(ImageChops.offset(part, random.randint(-60, 60) * S, random.randint(-60, 60) * S), (0, 0), mask)
    return im


def worn(im, tear):
    """Creases, dirt from the rain, and torn edges. tear: how much of it is gone."""
    w, h = im.size
    a = np.asarray(im).astype(np.float32) / 255.0
    crease = noise(w, h, 7, 3)
    run = np.asarray(Image.fromarray((rng.random((3, 40)) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)) / 255.0
    a = a * (0.72 + 0.3 * crease)[..., None] * (0.84 + 0.16 * run)[..., None] + 0.02
    y, x = np.mgrid[0:h, 0:w]
    near = np.minimum(np.minimum(x, w - 1 - x), np.minimum(y, h - 1 - y)) / (S * 1.0)
    corner = np.minimum(np.hypot(x - w * random.choice([0, 1]), y - h * random.choice([0, 1])) / S, 999)
    rag = noise(w, h, 9, 4)
    inside = np.minimum(near - 3 - rag * 9 * tear, (corner - 90 * tear * (0.5 + rag)) * 0.6)
    # Torn paper is white along the tear.
    a = np.where((inside < 2.5)[..., None], a * 0.3 + 0.55, a)
    alpha = np.clip(inside + 0.5, 0, 1)
    out = np.dstack([np.clip(a, 0, 1), alpha])
    return Image.fromarray((out * 255).astype(np.uint8), "RGBA").resize((PW, PH), Image.LANCZOS)


def posters():
    sheet = Image.new("RGBA", (PW * 4, PH * 2))
    for i, (make, tear) in enumerate([(p_pizza, 0.3), (p_cat, 0.35), (p_band, 0.9), (p_market, 0.4), (p_union, 0.7), (p_troll, 0.3), (p_vote, 1.0), (p_scraps, 1.5)]):
        sheet.paste(worn(make(), tear), (i % 4 * PW, i // 4 * PH))
    sheet.save(os.path.join(OUT, "posters.png"), optimize=True)


if __name__ == "__main__":
    marks()
    posters()
