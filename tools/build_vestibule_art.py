"""Hall art: clean cut-out + double resolution of Alise's portrait, her second
face (closed eyes, soft smile), the sway mask and the wide plaza.
python3 tools/build_vestibule_art.py MODEL.pth"""
import os
import sys
import cv2
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(__file__))
import torch
ARGS, sys.argv = sys.argv, sys.argv[:2]  # the other tool reads its own list of sheets
import restore_alise_art as sr
sys.argv = ARGS
OUT = "assets/ui/vestibule/"
os.makedirs(OUT, exist_ok=True)
net = sr.Net6B()
state = torch.load(sys.argv[1], map_location="cpu")
net.load_state_dict(state.get("params_ema", state.get("params", state)))
net.eval()
def big(rgb, tile=160, pad=12):
    h, w = rgb.shape[:2]
    out = np.zeros((h * 4, w * 4, 3), np.float32)
    x = cv2.copyMakeBorder(rgb, pad, pad, pad, pad, cv2.BORDER_REFLECT_101).astype(np.float32) / 255
    with torch.no_grad():
        for yy in range(0, h, tile):
            for xx in range(0, w, tile):
                th, tw = min(tile, h - yy), min(tile, w - xx)
                p = x[yy:yy + th + 2 * pad, xx:xx + tw + 2 * pad]
                r = net(torch.from_numpy(p.transpose(2, 0, 1).copy())[None])[0].numpy().transpose(1, 2, 0)
                out[yy * 4:(yy + th) * 4, xx * 4:(xx + tw) * 4] = r[pad * 4:(pad + th) * 4, pad * 4:(pad + tw) * 4]
    return (np.clip(out, 0, 1) * 255).astype(np.uint8)
def half(a):
    return cv2.resize(a, None, fx=.5, fy=.5, interpolation=cv2.INTER_AREA)
def cutout(path):
    im = np.array(Image.open(path).convert("RGBA"))
    rgb, a = im[..., :3], im[..., 3]
    # White paper left between locks and along the rim is not part of her.
    paper = ((rgb.min(2) > 222) & (rgb.max(2).astype(int) - rgb.min(2) < 14) & (a > 0)).astype(np.uint8)
    n, l, s, _ = cv2.connectedComponentsWithStats(paper, connectivity=8)
    out = cv2.dilate((a < 40).astype(np.uint8), np.ones((5, 5)))
    touch = np.unique(l[(out > 0) & (l > 0)])
    if im.shape[0] == 1050:  # Alise: pockets fully closed by hair; never eyes or pearl grips.
        cx, cy = _[:, 0], _[:, 1]
        shut = (s[:, 4] > 24) & (cy < 430) & ~((np.abs(cx - 342) < 50) & (cy < 175))
        touch = np.union1d(touch, np.flatnonzero(shut)[1:] if shut[0] else np.flatnonzero(shut))
    a = np.where(np.isin(l, touch), 0, a).astype(np.uint8)
    solid = cv2.erode((a > 150).astype(np.uint8), cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (3, 3)))
    solid = cv2.morphologyEx(solid, cv2.MORPH_OPEN, np.ones((2, 2)))
    inner = cv2.erode(solid, np.ones((3, 3)))
    # Colour of the rim comes from inside the drawing.
    far = (inner == 0).astype(np.uint8)
    _, lab = cv2.distanceTransformWithLabels(far, cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL)
    ys, xs = np.nonzero(inner)
    table = np.zeros((lab.max() + 1, 2), int)
    table[lab[ys, xs]] = np.stack([ys, xs], 1)
    src = table[lab]
    return rgb[src[..., 0], src[..., 1]], solid
def join(rgb, solid):
    c = half(big(rgb))
    a = cv2.resize(solid.astype(np.float32), c.shape[1::-1], interpolation=cv2.INTER_CUBIC)
    a = np.clip((cv2.GaussianBlur(a, (0, 0), 1.5) - .5) * 2.4 + .5, 0, 1)
    return np.dstack([c, (a * 255).astype(np.uint8)])
if "face" not in sys.argv:
    rgb, solid = cutout("assets/ui/alise_hall_portrait.webp")
    Image.fromarray(join(rgb, solid)).save("/tmp/alise2x.png")
if "face" not in sys.argv and "portrait" not in sys.argv:
    rgb, solid = cutout("assets/ui/lancero_hall.webp")
    Image.fromarray(join(rgb, solid)).save(OUT + "lancero.webp", quality=90, method=6)
    p = cv2.imread("assets/world1/map_14.jpg")[..., ::-1]
    p = cv2.resize(big(p), (4096, 1016), interpolation=cv2.INTER_AREA)
    Image.fromarray(p).save(OUT + "plaza.webp", quality=84, method=6)
alise = np.array(Image.open("/tmp/alise2x.png"))
# One silhouette: no crumbs of outline floating beside the hair.
c = alise[..., :3].astype(int)
loop = (c.min(2) > 205) & (c.max(2) - c.min(2) < 26)
keep = np.zeros_like(loop)
keep[150:222, 838:882] = True  # only the hole of the ribbon
loop &= keep
alise[cv2.dilate(loop.astype(np.uint8), np.ones((3, 3))) > 0, 3] = 0
whole = cv2.morphologyEx((alise[..., 3] > 127).astype(np.uint8), cv2.MORPH_OPEN, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (5, 5)))
n, l, st, _ = cv2.connectedComponentsWithStats(whole)
whole = (l == 1 + st[1:, 4].argmax()).astype(np.uint8)
whole = cv2.dilate(whole, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (5, 5)))
whole = cv2.GaussianBlur(whole.astype(np.float32), (0, 0), 1.6)
alise[..., 3] = np.minimum(alise[..., 3], np.clip((whole - .3) * 3, 0, 1) * 255).astype(np.uint8)
H, W = alise.shape[:2]
# Everything below is in source pixels (679x1050); K scales to the final one.
K = W / 679.
rgb = alise[..., :3].astype(np.float32)
yy, xx = np.mgrid[:H, :W].astype(np.float32) / K
def ell(cx, cy, rx, ry, soft):
    d = np.hypot((xx - cx) / rx, (yy - cy) / ry)
    return np.clip((1 + soft - d) / (2 * soft), 0, 1)
def curve(pts, n=60):
    p = np.array(pts, np.float32)
    t = np.linspace(0, 1, n)[:, None]
    return (1 - t) ** 2 * p[0] + 2 * t * (1 - t) * p[1] + t ** 2 * p[2]
def ink(img, pts, girth, colour, taper=(.25, 1., .35), ss=4):
    c = curve(pts) * K * ss
    ox, oy = c.min(0) - 40
    w, h = (c.max(0) - c.min(0) + 80).astype(int)
    lay = np.zeros((h, w), np.uint8)
    t = np.linspace(0, 1, len(c))
    g = np.interp(t, [0, .5, 1], taper) * girth * K * ss * .5
    for (x, y), r in zip(c, g):
        cv2.circle(lay, (int((x - ox) * 16), int((y - oy) * 16)), int(r * 16), 255, -1, cv2.LINE_AA, 4)
    M = np.float32([[1 / ss, 0, ox / ss], [0, 1 / ss, oy / ss]])
    lay = cv2.GaussianBlur(lay, (0, 0), ss * .45)
    a = cv2.warpAffine(lay, M, (W, H), flags=cv2.INTER_AREA)[..., None] / 255.
    img[:] = img * (1 - a) + np.array(colour, np.float32) * a
def heal(img, mask):
    m = (mask > .02).astype(np.uint8)
    y0, y1, x0, x1 = [int(v * K) for v in (80, 165, 290, 400)]
    part = cv2.inpaint(np.clip(img[y0:y1, x0:x1], 0, 255).astype(np.uint8), m[y0:y1, x0:x1], 7, cv2.INPAINT_TELEA).astype(np.float32)
    part = cv2.GaussianBlur(part, (0, 0), 2.2)
    k = cv2.GaussianBlur(mask, (0, 0), 1.2)[y0:y1, x0:x1, None]
    img[y0:y1, x0:x1] = img[y0:y1, x0:x1] * (1 - k) + part * k
alt = rgb.copy()
heal(alt, np.maximum(ell(317.5, 106, 13.5, 9.0, .10), ell(363.5, 104.5, 14.5, 9.5, .10)))
lid = np.maximum(ell(317.5, 106, 13, 8.0, .22), ell(363.5, 104.8, 14, 8.6, .22))[..., None]
tone = np.array((250, 222, 212), np.float32) - np.clip((108 - yy) / 9, 0, 1)[..., None] * np.array((8, 22, 20), np.float32)
alt = alt * (1 - lid) + tone * lid
heal(alt, ell(340, 143, 9.5, 4.8, .15))
LASH, WARM = (58, 42, 62), (176, 104, 108)
ink(alt, [(305.5, 107), (317, 113.5), (328, 108.5)], 2.0, LASH, (.5, 1., .45))
ink(alt, [(350, 108), (362, 113.5), (376.5, 104.5)], 2.2, LASH, (.45, 1., .6))
ink(alt, [(371, 109), (375, 108.4), (378.5, 105.8)], 1.1, LASH)
ink(alt, [(306.5, 108), (304.5, 107.6), (302.6, 105.6)], 1.0, LASH)
ink(alt, [(309, 101.5), (318, 99.6), (326, 102.5)], .7, (214, 168, 166))
ink(alt, [(354, 101.5), (363, 98.8), (373, 99.6)], .7, (214, 168, 166))
ink(alt, [(332, 141.2), (340.5, 146.4), (348, 140.4)], 1.35, WARM, (.45, 1., .5))
ink(alt, [(337, 149.4), (340.5, 150.3), (344, 149.2)], .8, (228, 180, 172))
x0, y0, x1, y1 = [int(v * K) for v in (292, 88, 390, 158)]
blush = np.maximum(ell(309, 122, 8, 4.4, .9), ell(368, 121, 9, 4.4, .9))[..., None] * .20
alt = alt * (1 - blush) + np.array((236, 132, 128), np.float32) * blush
Image.fromarray(np.clip(alt[y0:y1, x0:x1], 0, 255).astype(np.uint8)).save(OUT + "alise_cara.webp", quality=94, method=6)
print("face uv", x0 / W, y0 / H, x1 / W, y1 / H)
# Sway mask. R hair, G cloth, B head.
hsv = cv2.cvtColor(alise[..., :3], cv2.COLOR_RGB2HSV).astype(np.float32)
lav = ((hsv[..., 0] > 112) & (hsv[..., 0] < 150) & (hsv[..., 1] > 16) & (hsv[..., 1] < 110) & (hsv[..., 2] > 95)).astype(np.float32)
lav = cv2.morphologyEx(cv2.morphologyEx(lav, cv2.MORPH_OPEN, np.ones((3, 3))), cv2.MORPH_CLOSE, np.ones((15, 15)))
side = np.maximum(np.clip((262 - xx) / 50, 0, 1), np.clip((xx - 395) / 45, 0, 1))
hair = lav * np.clip((yy - 120) / 300, 0, 1) ** 1.1 * side
ribbon = ell(455, 135, 48, 62, .35) * np.clip((yy - 70) / 90, 0, 1) * np.clip((xx - 405) / 30, 0, 1)
hair = np.maximum(hair, ribbon * .55)
cloth = np.clip((yy - 545) / 260, 0, 1) ** 1.2 * np.maximum(np.clip((248 - xx) / 60, 0, 1), np.clip((xx - 440) / 60, 0, 1)) * (yy < 890)
guns = np.maximum(ell(75, 540, 95, 95, .25), ell(610, 550, 95, 105, .25))
cloth *= 1 - guns
head = np.clip((195 - yy) / 60, 0, 1) * np.clip((150 - np.abs(xx - 350)) / 40, 0, 1)
mask = np.dstack([cv2.GaussianBlur(m.astype(np.float32), (0, 0), s) for m, s in ((hair, 11), (cloth, 12), (head, 10))])
mask = cv2.resize(mask, (W // 4, H // 4), interpolation=cv2.INTER_AREA)
Image.fromarray((np.clip(mask, 0, 1) * 255).astype(np.uint8)).save(OUT + "alise_viento.png")
# Colour under the transparent rim matches the rim, so filtering stays clean.
solid = (alise[..., 3] > 200).astype(np.float32)
far = cv2.GaussianBlur(rgb * solid[..., None], (0, 0), 6) / np.maximum(cv2.GaussianBlur(solid, (0, 0), 6)[..., None], 1e-3)
rgb = np.where(solid[..., None] > 0, rgb, np.where(cv2.GaussianBlur(solid, (0, 0), 6)[..., None] > .004, far, 40))
Image.fromarray(np.dstack([np.clip(rgb, 0, 255), alise[..., 3]]).astype(np.uint8), "RGBA").save(OUT + "alise.webp", quality=92, method=6, exact=True)
