"""Cuts the painted fire of Victor's VFX sheet (made in Flow) into game textures.
Usage: python3 tools/build_painted_fire.py <vfx_sheet.jpg>"""
import sys
import cv2
import numpy as np
OUT = "assets/powers/"
def ss(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)
im = cv2.imread(sys.argv[1])
if im.shape[1] != 2576:
    im = cv2.resize(im, (2576, 1449), interpolation=cv2.INTER_AREA)
P = [im[203:1320, x:x + 850].astype(np.float32) for x in (2, 863, 1721)]
def cut(p, x0, y0, x1, y1, feather=26, kill=()):
    """Premultiplied float cut-out: red-dominant paint or a clear bright heart."""
    c = P[p][y0:y1, x0:x1]
    b, g, r = c[..., 0], c[..., 1], c[..., 2]
    a = np.maximum(ss(18, 88, r - b) * ss(95, 175, r), ss(200, 238, np.minimum(r, g)))
    a = cv2.GaussianBlur(a.astype(np.float32), (0, 0), .8)
    n, l, s, _ = cv2.connectedComponentsWithStats((a > .25).astype(np.uint8))
    small = np.flatnonzero(s[:, 4] < 22)
    a[np.isin(l, small)] = 0
    h, w = a.shape
    yy, xx = np.mgrid[:h, :w]
    a = a * ss(0, feather, np.minimum(np.minimum(xx, w - 1 - xx), np.minimum(yy, h - 1 - yy)))
    for kx, ky, kr in kill:
        a *= ss(kr * .75, kr, np.hypot(xx - (kx - x0), yy - (ky - y0)))
    return np.dstack([c * a[..., None] / 255, a]).astype(np.float32)
def over(canvas, tex, cx, cy, s, ang=0., anchor=(.5, .5), sy=None):
    sy = sy or s
    h, w = tex.shape[:2]
    c, n = np.cos(ang), np.sin(ang)
    M = np.float32([[c * s, -n * sy, cx - (c * s * w * anchor[0] - n * sy * h * anchor[1])],
                    [n * s, c * sy, cy - (n * s * w * anchor[0] + c * sy * h * anchor[1])]])
    L = cv2.warpAffine(tex, M, canvas.shape[1::-1], flags=cv2.INTER_AREA if s < .7 else cv2.INTER_CUBIC)
    L = np.clip(L, 0, 1)
    canvas[:] = canvas * (1 - L[..., 3:]) + L
def save(name, tex, feather=0):
    a = np.clip(tex[..., 3:], 0, 1)
    rgb = np.where(a > .01, tex[..., :3] / np.maximum(a, .01), 0)
    # Colour bleeds under the transparent rim so mipmaps never darken it.
    m = (a > .05).astype(np.float32)
    far = cv2.GaussianBlur(rgb * m, (0, 0), 9) / np.maximum(cv2.GaussianBlur(m, (0, 0), 9)[..., None], 1e-4)
    rgb = np.where(m > 0, rgb, far)
    cv2.imwrite(OUT + name, (np.clip(np.dstack([rgb, a]), 0, 1) * 255).astype(np.uint8))
    print(name, tex.shape)
def fade(tex, x0=0, x1=0, y0=0, y1=0):
    """Soft window: how many pixels each side takes to appear."""
    h, w = tex.shape[:2]
    yy, xx = np.mgrid[:h, :w].astype(np.float32)
    k = np.ones((h, w), np.float32)
    for n, d in ((x0, xx), (x1, w - 1 - xx), (y0, yy), (y1, h - 1 - yy)):
        if n:
            k *= ss(0, n, d).astype(np.float32)
    return tex * k[..., None]
def fierce(tex, low=.30, high=.62):
    """Keeps flames, drops warm-lit stone, armour and floor lines."""
    c = tex[..., :3] / np.maximum(tex[..., 3:], .02)
    k = ss(low, high, c[..., 2] - c[..., 0])
    k = np.maximum(k, ss(.72, .9, np.minimum(c[..., 1], c[..., 2])))
    k = cv2.GaussianBlur(cv2.morphologyEx(k.astype(np.float32), cv2.MORPH_CLOSE, np.ones((5, 5))), (0, 0), .8)
    return tex * k[..., None]
# Flame: only the clean left side of the bonfire; the right one is its mirror,
# stretched and lower so the pair does not read as a reflection.
left = fierce(cut(1, 235, 640, 520, 925, 1))
left = fade(left, 20, 0, 70, 8)
wide = 285
f = np.zeros((330, 560, 4), np.float32)
r = cv2.resize(left[:, ::-1], (int(wide * .92), 255), interpolation=cv2.INTER_AREA)
R = np.zeros_like(f)
R[330 - 255:, 275:275 + r.shape[1]] = r
L = np.zeros_like(f)
L[330 - 285:, 5:5 + wide] = left
m = ss(262, 290, np.arange(560))[None, :, None].astype(np.float32)
f = np.clip(L * (1 - m) + R * m, 0, 1)
yy, xx = np.mgrid[:330, :560].astype(np.float32)
f *= ss(0, 90, yy - 70 - 26 * np.sin(xx / 17.) - np.abs(xx - 275) * .12)[..., None]
f *= (1 - ss(215, 250, np.abs(xx - 278)) * ss(215, 245, yy))[..., None]
seam = cv2.GaussianBlur(f, (0, 0), 7)
k1 = np.exp(-((xx - 276) / 7.) ** 2)[..., None]
f = np.maximum(f * (1 - k1) + seam * k1 * 1.12, L * ss(262, 268, xx)[..., None] * (1 - ss(282, 290, xx))[..., None] * ss(110, 170, yy)[..., None])
f = np.clip(f, 0, 1).astype(np.float32)
flame = f
c = np.zeros((256, 384, 4), np.float32)
over(c, flame, 192, 254, .68, 0, (.5, 1.), .76)
save("fire_flame.png", c)
# Tornado: clean column plus that bonfire.
vortex = fierce(cut(1, 330, 6, 730, 640, 1))
hh, ww = vortex.shape[:2]
yy, xx = np.mgrid[:hh, :ww].astype(np.float32)
vortex *= (1 - ss(215, 265, xx) * ss(430, 490, yy))[..., None]
vortex *= (1 - (1 - ss(60, 130, xx)) * (1 - ss(120, 190, yy)))[..., None]
vortex = fade(vortex, 20, 20, 36, 60)
c = np.zeros((768, 512, 4), np.float32)
over(c, vortex, 262, 700, 1.0, 0, (.45, 1.), 1.06)
over(c, flame, 256, 766, .88, 0, (.5, 1.), .98)
save("fire_tornado.png", c)
# Endless stream: the column laid down, tips forward, wrapped onto itself.
t = np.ascontiguousarray(np.rot90(fierce(cut(1, 360, 60, 650, 476, 1)), -1))
t = fade(t, 0, 0, 34, 34)
w = 352
ramp = ss(0, 1, np.linspace(0, 1, 64))[None, :, None].astype(np.float32)
s = t[:, :w].copy()
s[:, :64] = t[:, :64] * ramp + t[:, w:w + 64] * (1 - ramp)
save("fire_stream.png", cv2.resize(s, (512, 256), interpolation=cv2.INTER_CUBIC))
# Explosion: round copies of the painted cloud around one heart.
def disc(tex, cx, cy, r0, r1):
    yy, xx = np.mgrid[:tex.shape[0], :tex.shape[1]]
    lobes = np.arctan2(yy - cy, xx - cx)
    r0 = r0 + 9 * np.sin(lobes * 5) + 6 * np.sin(lobes * 11 + 1)
    r1 = r0 + 14
    return tex * (1 - ss(r0, r1, np.hypot(xx - cx, yy - cy))).astype(np.float32)[..., None]
cloud = cut(0, 400, 530, 680, 810, 1)
cloud = fierce(cloud, .16, .4)
yy, xx = np.mgrid[:280, :280].astype(np.float32)
cloud *= ss(50, 62, np.hypot(xx - 236, yy - 62))[..., None]
lobe = disc(cloud, 140, 140, 88, 110) * ss(120, 160, xx + (yy - 140) * .25)[..., None].astype(np.float32)
low = disc(cloud, 140, 140, 88, 110) * ss(150, 178, yy)[..., None].astype(np.float32)
c = np.zeros((384, 384, 4), np.float32)
for tex, a, k in ((lobe, 2.5, 1.2), (low, 3.0, 1.2), (lobe, -2.2, 1.12), (low, 1.35, 1.15), (lobe, -1.15, 1.1), (low, 0., 1.12), (lobe, 0., 1.05)):
    over(c, tex, 192, 192, k * 1.36, a)
save("fire_ball.png", c)
# Comet: nose and clean body only.
comet = fade(fierce(cut(2, 285, 480, 590, 790, 1), .22, .5), 6, 120, 20, 20)
save("fire_comet.png", cv2.resize(comet, (384, 256), interpolation=cv2.INTER_CUBIC))
g = fade(fierce(cut(2, 292, 775, 668, 930, 1)), 50, 50, 26, 10)
save("fire_ground.png", cv2.resize(g, (448, 176), interpolation=cv2.INTER_CUBIC))
g = fade(cut(2, 40, 900, 780, 1085, 1), 60, 60, 50, 20)
save("ground_cracks.png", cv2.resize(g, (640, 160), interpolation=cv2.INTER_AREA))
# Circle: the clean front quarter mirrored both ways.
q = cut(1, 100, 912, 516, 1064, 1)[1:151, 1:414]
yy, xx = np.mgrid[:150, :413].astype(np.float32)
q *= (1 - ss(.97, 1.03, np.hypot((413 - xx) / 408, yy / 132)) * (1 - ss(345, 375, xx)))[..., None].astype(np.float32)
q = np.hstack([q, q[:, ::-1]])
save("fire_circle.png", cv2.resize(np.vstack([q[::-1], q]), (768, 280), interpolation=cv2.INTER_AREA))
