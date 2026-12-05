"""Generates the hand-rolled textures for Clockwork Tower (The Gearworks; no third-party art):

    art/textures/clock_brick.png          the tower's soot-dark plum brick with mortar (+ _normal), 512
    art/textures/clock_plate.png          riveted iron tread plate for the floors and decks (+ _normal), 512
    art/textures/clock_dial.png           the great clock face, lit from behind: hour bars, minute
                                          ticks, a chapter ring and a rosette (UV 0..1 over the disc), 1024

    python tools/gen_textures_clock.py            (needs numpy + Pillow)
"""
import math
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


def blur(h, passes=1):
    for _ in range(passes):
        h = (h + np.roll(h, 1, 0) + np.roll(h, -1, 0) + np.roll(h, 1, 1) + np.roll(h, -1, 1)) / 5.0
    return h


def make_brick(size=512, rows=8, cols=4, seed=171):
    """Running-bond brick, each brick its own shade of soot plum, with pale mortar."""
    rng = np.random.default_rng(seed)
    albedo = np.zeros((size, size, 3))
    height = np.ones((size, size))
    bh, bw = size // rows, size // cols
    grit = periodic_noise(rng, size, beta=0.9, low_cut=20.0)
    stain = periodic_noise(rng, size, beta=2.2, low_cut=2.0)
    palette = [hexc(c) for c in ("#5a3440", "#4c2e3a", "#663a42", "#41293a", "#5c3a3a")]
    yy, xx = np.mgrid[0:size, 0:size]
    for r in range(rows):
        off = (bw // 2) * (r % 2)
        for c in range(cols + 1):
            x0 = c * bw - off
            base = palette[rng.integers(len(palette))] * rng.uniform(0.85, 1.1)
            mask = (yy >= r * bh) & (yy < (r + 1) * bh) & (((xx - x0) % size) < bw)
            albedo[mask] = base
    my = (yy % bh)
    mx = ((xx + (bw // 2) * ((yy // bh) % 2)) % bw)
    mortar = np.maximum(smooth(5, 2, my), smooth(5, 2, mx))
    height *= 1 - mortar * 0.8
    albedo = albedo * (0.82 + grit[..., None] * 0.3) * (0.8 + stain[..., None] * 0.35)
    albedo = albedo * (1 - mortar[..., None]) + hexc("#8b7c70") * (0.8 + grit[..., None] * 0.3) * mortar[..., None]
    save_rgb("clock_brick.png", albedo)
    save_rgb("clock_brick_normal.png", normal_from_height(blur(height * (0.9 + grit * 0.1), 1), 2.5))


def make_plate(size=512, seed=173):
    """Dark iron tread plate: a diamond tread, panel seams every half tile and
    brass-capped rivets along them."""
    rng = np.random.default_rng(seed)
    y = (np.arange(size)[:, None] + 0.5) / size
    x = (np.arange(size)[None, :] + 0.5) / size
    rust = periodic_noise(rng, size, beta=2.0, low_cut=2.0)
    grit = periodic_noise(rng, size, beta=0.8, low_cut=30.0)
    u, v = (x + y) * 16, (x - y) * 16
    du = np.abs((u % 1.0) - 0.5)
    dv = np.abs((v % 1.0) - 0.5)
    tread = smooth(0.18, 0.1, np.abs(du - dv) + 0.0 * dv) * smooth(0.45, 0.3, du + dv)
    height = 0.5 + tread * 0.3
    seam_d = np.minimum(np.minimum(x % 0.5, 0.5 - x % 0.5), np.minimum(y % 0.5, 0.5 - y % 0.5))
    seam = smooth(0.006, 0.002, seam_d)
    height = height * (1 - seam * 0.9)
    base = hexc("#3a3c44") * (0.85 + grit[..., None] * 0.25)
    base = base * (1 - rust[..., None] * 0.25) + hexc("#5a3a26") * rust[..., None] * 0.25
    albedo = base * (0.85 + tread[..., None] * 0.35)
    albedo = albedo * (1 - seam[..., None] * 0.6)
    rivet = np.zeros((size, size))
    for k in range(16):
        t = (k + 0.5) / 16
        for (cx, cy) in ((t, 0.03), (t, 0.53), (0.03, t), (0.53, t)):
            dx = np.minimum(np.abs(x - cx), 1 - np.abs(x - cx))
            dy = np.minimum(np.abs(y - cy), 1 - np.abs(y - cy))
            d = np.sqrt(dx * dx + dy * dy)
            rivet = np.maximum(rivet, smooth(0.011, 0.006, d))
    albedo = albedo * (1 - rivet[..., None]) + hexc("#b8903e") * (0.8 + grit[..., None] * 0.3) * rivet[..., None]
    height = np.maximum(height, rivet * 0.95)
    save_rgb("clock_plate.png", albedo)
    save_rgb("clock_plate_normal.png", normal_from_height(blur(height, 1), 3.0))


def make_dial(size=1024, seed=175):
    """The clock face seen from inside, lit by the moon behind it: milky glass
    panes in a brass chapter ring, twelve heavy hour bars, minute ticks, the
    spokes of the frame and a rosette at the hub."""
    rng = np.random.default_rng(seed)
    y = (np.arange(size)[:, None] + 0.5) / size - 0.5
    x = (np.arange(size)[None, :] + 0.5) / size - 0.5
    r = np.sqrt(x * x + y * y) * 2.0
    ang = np.arctan2(y, x)
    cloud = periodic_noise(rng, size, beta=1.8, low_cut=3.0)
    glass = hexc("#dfe9ee") * (0.82 + cloud[..., None] * 0.22)
    glass = glass * (1 - smooth(0.2, 1.0, r)[..., None] * 0.25) + hexc("#a9c7d6") * smooth(0.2, 1.0, r)[..., None] * 0.25
    albedo = glass.copy()
    brass = hexc("#3a2c1c")

    def paint(mask, colour):
        nonlocal albedo
        albedo = albedo * (1 - mask[..., None]) + colour * mask[..., None]

    # Lead lines: twelve spokes and three rings of the window frame.
    a12 = (ang / (math.tau / 12)) % 1.0
    spoke = smooth(0.012, 0.004, np.minimum(a12, 1 - a12) * r) * (r < 0.78)
    paint(spoke, brass)
    for rr in (0.3, 0.55):
        paint(smooth(0.008, 0.003, np.abs(r - rr)), brass)
    # The chapter ring with minute ticks and hour bars.
    paint(smooth(0.006, 0.0, np.abs(r - 0.8)) + smooth(0.006, 0.0, np.abs(r - 0.97)), brass)
    paint(((r > 0.8) & (r < 0.97)).astype(float) * 0.85, hexc("#1f1a16"))
    a60 = (ang / (math.tau / 60)) % 1.0
    tick = smooth(0.06, 0.02, np.minimum(a60, 1 - a60) * 60) * ((r > 0.9) & (r < 0.96))
    paint(tick, hexc("#e8cf8a"))
    bar = smooth(0.03, 0.012, np.minimum(a12, 1 - a12) * r) * ((r > 0.82) & (r < 0.96))
    paint(bar, hexc("#f2d27a"))
    paint(smooth(0.98, 1.0, r), hexc("#2a2018"))
    # The hub rosette.
    k = np.cos(ang * 8) * 0.5 + 0.5
    paint(smooth(0.07 + 0.04 * k + 0.004, 0.07 + 0.04 * k - 0.004, r), hexc("#c9a24a"))
    paint(smooth(0.045, 0.04, r), hexc("#3a2c1c"))
    save_rgb("clock_dial.png", albedo)


if __name__ == "__main__":
    import sys
    os.makedirs(OUT, exist_ok=True)
    wanted = sys.argv[1:] or ["brick", "plate", "dial"]
    for key in wanted:
        globals()["make_" + key]()
