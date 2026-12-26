#!/usr/bin/env python3
"""Draw the Buba OS wallpapers from scratch: layered soft hills under a glowing sky."""
import pathlib

import numpy as np
from PIL import Image

W, H = 2560, 1440
OUT = pathlib.Path(__file__).resolve().parent.parent / "wallpapers"
# name: sky top, sky bottom, glow colour, glow x/y, far hill, near hill, seed
SETS = {
    "dusk": ("#1a1440", "#c2668f", "#ffc48a", (0.68, 0.60), "#7a4a90", "#130d2b", 4),
    "sea": ("#06263f", "#2f93a8", "#c6fff0", (0.30, 0.52), "#1c6c86", "#03141f", 9),
    "dawn": ("#cfe0ff", "#ffe3d3", "#ffffff", (0.52, 0.55), "#b9b4ea", "#7e86c8", 14),
}


def rgb(h):
    return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], float) / 255


y, x = np.mgrid[0:H, 0:W].astype(float)
x /= W
y /= H
for name, (top, bottom, glow, (gx, gy), far, near, seed) in SETS.items():
    rng = np.random.default_rng(seed)
    t = np.clip(y / 0.75, 0, 1)[..., None] ** 1.3
    img = rgb(top) * (1 - t) + rgb(bottom) * t
    d = np.hypot((x - gx) * W / H, y - gy)
    img += (rgb(glow) - img) * (0.75 * np.exp(-(d / 0.30) ** 2))[..., None]
    disc = np.clip((0.075 - d) * H / 2, 0, 1)[..., None]
    img += (rgb(glow) - img) * disc * 0.8
    layers = 6
    for i in range(layers):
        k = i / (layers - 1)
        base = 0.58 + 0.34 * k
        line = np.full(W, base)
        for f in range(1, 6):
            line += (0.050 / f) * np.sin(2 * np.pi * (f * x[0] * (0.7 + 0.5 * k) + rng.random()))
        mask = np.clip((y - line[None, :]) * H / 1.5, 0, 1)[..., None]
        colour = rgb(far) * (1 - k) + rgb(near) * k
        haze = np.exp(-np.clip(y - line[None, :], 0, 1) * 9)[..., None] * 0.16 * (1 - k)
        img = img * (1 - mask) + (colour + (rgb(bottom) - colour) * haze) * mask
    img += (rng.random((H, W, 1)) - 0.5) / 128  # dither against banding
    Image.fromarray((np.clip(img, 0, 1) * 255).astype("uint8")).save(OUT / f"{name}.png", optimize=True)
    print(name)
