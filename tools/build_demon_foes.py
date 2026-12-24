"""Bring the demon drawings of the web edition into the Godot enemy format.

git show origin/main:aod-bodies-raw/enemy-imp.png > SRC/enemy-imp.png  (and so on)
python3 tools/build_demon_foes.py SRC
Writes a 1024x1024 WebP on flat white plus a soft matte for each creature.
"""
import sys
import cv2
import numpy as np

N = 1024
for name in ["imp", "stalker", "brute", "caster", "boss"]:
    art = cv2.imread(f"{sys.argv[1]}/enemy-{name}.png")[:, :, :3]
    edge = np.concatenate([art[:4].reshape(-1, 3), art[:, :4].reshape(-1, 3), art[:, -4:].reshape(-1, 3)])
    back = np.median(edge, 0)
    far = np.linalg.norm(cv2.GaussianBlur(art, (0, 0), 0.8).astype(np.float32) - back, axis=2)
    n, lab, st, _ = cv2.connectedComponentsWithStats((far < 16).astype(np.uint8), connectivity=4)
    rim = set(lab[0]) | set(lab[-1]) | set(lab[:, 0]) | set(lab[:, -1])
    out = np.zeros(far.shape, np.uint8)
    for i in range(1, n):
        if i in rim or st[i, cv2.CC_STAT_AREA] > 90 and far[lab == i].mean() < 9:
            out[lab == i] = 1
    n, lab, st, _ = cv2.connectedComponentsWithStats(1 - out, connectivity=8)
    for i in range(1, n):
        if st[i, cv2.CC_STAT_AREA] < 160:
            out[lab == i] = 1
    depth = cv2.distanceTransform(1 - out, cv2.DIST_L2, 5)
    alpha = np.maximum(np.clip((far - 10) / 60, 0, 1), np.clip((depth - 1.2) / 3, 0, 1)) * (out == 0)
    ys, xs = np.where(alpha > 0.4)
    y0, y1, x0, x1 = ys.min(), ys.max(), xs.min(), xs.max()
    s = min(940 / (y1 - y0), 960 / (x1 - x0))
    m = np.float32([[s, 0, N / 2 - s * (x0 + x1) / 2], [0, s, 985 - s * y1]])
    flat = cv2.warpAffine(art, m, (N, N), flags=cv2.INTER_CUBIC, borderValue=[float(v) for v in back])
    mask = cv2.warpAffine(alpha.astype(np.float32), m, (N, N), flags=cv2.INTER_LINEAR)
    cv2.imwrite(f"assets/foes/{name}.webp", flat, [cv2.IMWRITE_WEBP_QUALITY, 90])
    cv2.imwrite(f"assets/foes/{name}_mask.png", np.round(mask * 255).astype(np.uint8))
    print(name, "backdrop", back[::-1], "scale", round(s, 2))
