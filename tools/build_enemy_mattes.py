"""Rebuild the World 1 enemy mattes from the original drawings.

python3 tools/build_enemy_mattes.py   (needs numpy and opencv-python)

Background is whatever connects to the frame, or to a hole of the previous
matte, without leaving the flat backdrop color. Interiors stay fully opaque;
only a narrow band next to the background gets fractional coverage.
"""
import cv2
import numpy as np

ART = "assets/world1/"
# name: (distance that is certainly paint, distance still counted as backdrop)
SETTINGS = {"knight_11": (46.0, 13.0), "gryphon_11": (40.0, 7.5)}
BAND = 3


def build(name, solid, flat):
    art = cv2.imread(f"{ART}{name}.jpg").astype(np.float32)
    old = cv2.imread(f"{ART}{name}_mask.png", cv2.IMREAD_GRAYSCALE)
    old = cv2.resize(old, art.shape[1::-1], interpolation=cv2.INTER_LINEAR)
    # Local backdrop: smooths the slight vignette and JPEG noise of the source.
    empty = (cv2.dilate(old, np.ones((9, 9))) < 10).astype(np.float32)
    weight = cv2.GaussianBlur(empty, (0, 0), 60) + 1e-4
    back = cv2.GaussianBlur(art * empty[..., None], (0, 0), 60) / weight[..., None]
    mean = art[empty > 0].mean(0)
    back = np.where(weight[..., None] > 0.05, back, mean)
    distance = np.linalg.norm(cv2.GaussianBlur(art, (0, 0), 0.6) - back, axis=2)
    near = (distance < flat).astype(np.uint8)
    count, labels = cv2.connectedComponents(near, connectivity=4)
    seeds = np.unique(labels[(old < 10) & (near > 0)])
    outside = np.isin(labels, seeds[seeds > 0]).astype(np.uint8)
    # Pinholes inside armor that happen to match the backdrop are paint.
    n, parts, stats, _ = cv2.connectedComponentsWithStats(outside, connectivity=4)
    for i in range(1, n):
        if stats[i, cv2.CC_STAT_AREA] < 40:
            outside[parts == i] = 0
    # Single specks are JPEG noise, not sparks.
    n, parts, stats, _ = cv2.connectedComponentsWithStats(1 - outside, connectivity=8)
    for i in range(1, n):
        if stats[i, cv2.CC_STAT_AREA] < 14:
            outside[parts == i] = 1
    depth = cv2.distanceTransform(1 - outside, cv2.DIST_L2, 5)
    coverage = np.clip((distance - flat * 0.6) / (solid - flat * 0.6), 0, 1)
    inner = np.clip((depth - 1.0) / BAND, 0, 1)
    alpha = np.maximum(coverage, inner) * (outside == 0)
    alpha = cv2.GaussianBlur(alpha.astype(np.float32), (0, 0), 0.55)
    cv2.imwrite(f"{ART}{name}_mask.png", np.round(alpha * 255).astype(np.uint8))


for key, values in SETTINGS.items():
    build(key, *values)
