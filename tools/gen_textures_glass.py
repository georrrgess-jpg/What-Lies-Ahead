"""Generates the hand-rolled textures for the Glasshouse world (Night Conservatory):

    art/textures/glass_tiles.png      Victorian encaustic floor tiles: terracotta, cream and
                                      slate-blue squares with a quatrefoil in each (+ _normal), 512
    art/textures/glass_grate.png      cast-iron gallery decking: a diamond lattice over
                                      dark slots (+ _normal), 256
    art/textures/glass_brick.png      the plinth wall under the glass: weathered red brick
                                      with moss in the joints (+ _normal), 512
    art/textures/glass_soil.png       planting-bed soil with leaf litter, 256

    python tools/gen_textures_glass.py            (needs numpy + Pillow)
"""
import os

import numpy as np
from PIL import Image

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "art", "textures")


def hexc(h):
    h = h.lstrip("#")
    return np.array([int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)])


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3 - 2 * t)


def save_rgb(name, arr):
    img = Image.fromarray((np.clip(arr, 0, 1) * 255).astype(np.uint8), "RGB")
    img.save(os.path.join(OUT, name), optimize=True)
    print(name, img.size)


def periodic_noise(rng, size, beta=2.0, low_cut=1.0):
    """Tileable 2D noise (white noise shaped by 1/f^beta), range 0..1."""
    white = rng.normal(0, 1, (size, size))
    f = np.sqrt(np.fft.fftfreq(size)[:, None] ** 2 + np.fft.fftfreq(size)[None, :] ** 2) * size
    f[0, 0] = 1.0
    gain = 1.0 / np.maximum(f, low_cut) ** beta
    gain[0, 0] = 0.0
    n = np.real(np.fft.ifft2(np.fft.fft2(white) * gain))
    return (n - n.min()) / (n.max() - n.min() + 1e-9)


def normal_from_height(h, strength):
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * strength
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * strength
    n = np.stack([-dx, -dy, np.ones_like(h)], axis=-1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    return n * 0.5 + 0.5


def tiles(rng, size=512):
    """4 x 4 tiles per texture: a checker of terracotta and slate, cream quatrefoils, grout."""
    y, x = np.mgrid[0:size, 0:size] / size
    n = 4
    tx, ty = (x * n) % 1.0, (y * n) % 1.0
    ix, iy = np.floor(x * n).astype(int), np.floor(y * n).astype(int)
    checker = (ix + iy) % 2
    base = np.where(checker[..., None] == 0, hexc("#9c4a32"), hexc("#3c5560"))
    # Quatrefoil: four overlapping circles round the tile centre, and a small diamond.
    cx, cy = tx - 0.5, ty - 0.5
    foil = np.zeros_like(cx)
    for ox, oy in ((0.14, 0), (-0.14, 0), (0, 0.14), (0, -0.14)):
        foil = np.maximum(foil, 1.0 - smooth(0.11, 0.13, np.hypot(cx - ox, cy - oy)))
    ring = foil * (1.0 - (1.0 - smooth(0.07, 0.09, np.abs(cx) + np.abs(cy))))
    cream = hexc("#d9c9a3")
    col = base * (1 - foil[..., None]) + cream * foil[..., None]
    col = col * (1 - (1 - smooth(0.06, 0.08, np.abs(cx) + np.abs(cy)))[..., None]) + \
        np.where(checker[..., None] == 0, hexc("#3c5560"), hexc("#9c4a32")) * (1 - smooth(0.06, 0.08, np.abs(cx) + np.abs(cy)))[..., None]
    grout = 1.0 - smooth(0.012, 0.025, np.minimum(np.minimum(tx, 1 - tx), np.minimum(ty, 1 - ty)))
    col = col * (1 - grout[..., None]) + hexc("#2a2622") * grout[..., None]
    wear = periodic_noise(rng, size, 2.2)
    col *= (0.82 + 0.3 * wear)[..., None]
    grime = periodic_noise(rng, size, 1.2)
    col *= (0.9 + 0.1 * grime)[..., None]
    # Aged and dimmed: the tiles must not out-shine the night.
    grey = col.mean(axis=-1, keepdims=True)
    col = (col * 0.8 + grey * 0.2) * 0.78
    save_rgb("glass_tiles.png", col)
    h = (1 - grout) * 0.8 + ring * 0.05 + wear * 0.15
    save_rgb("glass_tiles_normal.png", normal_from_height(h, 2.5))


def grate(rng, size=256):
    """Diamond lattice of cast iron over dark slots."""
    y, x = np.mgrid[0:size, 0:size] / size
    n = 6
    u = (x + y) * n % 1.0
    v = (x - y) * n % 1.0
    bar = np.maximum(1 - smooth(0.08, 0.14, np.minimum(u, 1 - u)), 1 - smooth(0.08, 0.14, np.minimum(v, 1 - v)))
    rim = 1 - smooth(0.02, 0.05, np.minimum(np.minimum(x, 1 - x), np.minimum(y, 1 - y)))
    solid = np.maximum(bar, rim)
    rust = periodic_noise(rng, size, 1.8)
    iron = hexc("#3a3f3c") * (0.75 + 0.5 * rust)[..., None] + hexc("#5a3a26") * (0.25 * smooth(0.6, 0.9, rust))[..., None]
    hole = hexc("#0d1010")
    col = iron * solid[..., None] + hole * (1 - solid)[..., None]
    save_rgb("glass_grate.png", col)
    save_rgb("glass_grate_normal.png", normal_from_height(solid, 3.0))


def brick(rng, size=512):
    """Running-bond brick, 8 courses, mossy joints."""
    y, x = np.mgrid[0:size, 0:size] / size
    rows = 8
    cols = 4
    ry = (y * rows) % 1.0
    row = np.floor(y * rows).astype(int)
    rx = (x * cols + 0.5 * (row % 2)) % 1.0
    bid = np.floor(x * cols + 0.5 * (row % 2)).astype(int) % cols + row * cols
    joint = 1 - smooth(0.04, 0.08, np.minimum(np.minimum(rx, 1 - rx) * 2.0, np.minimum(ry, 1 - ry)))
    tint = rng.uniform(0.75, 1.15, rows * cols)[bid % (rows * cols)]
    noise = periodic_noise(rng, size, 1.6)
    col = hexc("#7e3b2a") * (tint * (0.8 + 0.35 * noise))[..., None]
    moss = smooth(0.45, 0.8, periodic_noise(rng, size, 2.4))
    mortar = hexc("#6e6a5a") * (1 - moss)[..., None] + hexc("#3f5a2a") * moss[..., None]
    col = col * (1 - joint[..., None]) + mortar * joint[..., None]
    save_rgb("glass_brick.png", col)
    save_rgb("glass_brick_normal.png", normal_from_height((1 - joint) + noise * 0.2, 2.0))


def soil(rng, size=256):
    n = periodic_noise(rng, size, 1.4)
    leaves = smooth(0.62, 0.7, periodic_noise(rng, size, 1.0))
    col = hexc("#2a1d14") * (0.7 + 0.6 * n)[..., None]
    col = col * (1 - leaves[..., None]) + hexc("#4a5a24") * leaves[..., None] * (0.7 + 0.5 * n)[..., None]
    save_rgb("glass_soil.png", col)


if __name__ == "__main__":
    r = np.random.default_rng(1800)
    tiles(r)
    grate(r)
    brick(r)
    soil(r)
