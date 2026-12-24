"""Pistol sheet A shipped with block-smeared hair. Its flowing hair is replaced
by the intact strands of sheet B, hung from the same gold flower and slipped
behind the body. Opaque white pockets between strands are opened as well.

python3 tools/repair_pistol_hair.py ORIGINAL_SHEET_A.png
"""
import sys
import cv2
import numpy as np

A = "assets/alise/ataque_pistola/atlas_detalle.png"
B = "assets/alise/ataque_pistola_b/atlas_detalle.png"
a = cv2.imread(sys.argv[1], -1).astype(np.float32)
b = cv2.imread(B, -1).astype(np.float32)
AW, AH, BW, BH = 464, 495, 512, 524


def flat(img):
    k = img[..., 3:] / 255
    return (img[..., :3] * k + 110 * (1 - k)).astype(np.uint8)


def hair(img):
    c = img[..., :3]
    return ((c.max(2) - c.min(2) < 80) & (c.mean(2) > 78) & (c[..., 0] >= c[..., 1] - 2) & (img[..., 3] > 60)).astype(np.uint8)


def flower(img):
    c = img[..., :3]
    gold = ((c[..., 2] > 140) & (c[..., 2] - c[..., 0] > 55) & (c[..., 1] > 80) & (img[..., 3] > 200)).astype(np.uint8)
    n, lab, st, mid = cv2.connectedComponentsWithStats(cv2.morphologyEx(gold[:170], cv2.MORPH_CLOSE, np.ones((5, 5))))
    good = [i for i in range(1, n) if st[i, 4] > 120]
    return mid[min(good, key=lambda i: st[i, 1])]


donors = []
for n in (5,):
    y, x = divmod(n, 4)
    cell = b[y * BH:(y + 1) * BH, x * BW:(x + 1) * BW]
    donors.append((n, cell, flower(cell)))
for n in range(8):
    y, x = divmod(n, 4)
    cell = a[y * AH:(y + 1) * AH, x * AW:(x + 1) * AW]
    fx, fy = flower(cell)
    yy, xx = np.mgrid[0:AH, 0:AW]
    # Everything that hangs behind her, from under the ribbon to the hip.
    reach = np.clip((yy - fy - 40) / 16, 0, 1) * np.clip((fx + 4 - xx) / 10, 0, 1) * (yy < fy + 235)
    # Armour has gray highlights too: anything sitting inside the body is not hair.
    solid_paint = ((hair(cell) == 0) & (cell[..., 3] > 120)).astype(np.uint8)
    body = cv2.morphologyEx(solid_paint, cv2.MORPH_OPEN, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (5, 5)))
    bn, blab, bst, _ = cv2.connectedComponentsWithStats(body, connectivity=8)
    body = np.isin(blab, [i for i in range(1, bn) if bst[i, 4] > 260]).astype(np.uint8)
    body = cv2.morphologyEx(body, cv2.MORPH_CLOSE, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (29, 29)))
    # Her near arm hangs in front of the hair in the lowered poses.
    if n in (0, 7):
        body[(xx > fx - 42) & (yy > fy + 142)] = 1
    own = hair(cell) * (reach > 0) * (body == 0)
    best = None
    for name, src, (gx, gy) in donors:
        m = np.float32([[1, 0, fx - gx], [0, 1, fy - gy]])
        moved = cv2.warpAffine(src, m, (AW, AH), flags=cv2.INTER_LINEAR)
        strands = hair(moved) * (reach > 0)
        iou = (strands & own).sum() / max(1, (strands | own).sum())
        if best is None or iou > best[0]:
            best = (iou, name, moved, strands)
    iou, name, moved, strands = best
    keep = (1 - own * reach)[..., None]                     # body, armour, crown hair
    # Old strand outlines are left as loose crumbs once the hair is gone.
    solid = ((cell[..., 3] * keep[..., 0]) > 50).astype(np.uint8)
    cn, clab, cst, _ = cv2.connectedComponentsWithStats(solid, connectivity=4)
    for i in range(1, cn):
        if cst[i, 4] < 420:
            keep[clab == i] = 0
    edge = (reach > 0) & (cv2.dilate((own > 0).astype(np.uint8), np.ones((3, 3))) > 0) & (cell[..., :3].mean(2) < 95)
    thin = edge & (cv2.morphologyEx(solid, cv2.MORPH_OPEN, np.ones((5, 5))) == 0)
    keep[thin & (cv2.dilate(body, np.ones((3, 3))) == 0)] = 0
    dn, dlab, dst, _ = cv2.connectedComponentsWithStats(strands.astype(np.uint8), connectivity=8)
    main = np.isin(dlab, [i for i in range(1, dn) if dst[i, 4] > 500]).astype(np.uint8)
    c = moved[..., :3]
    dull = (c.max(2) - c.min(2) < 90).astype(np.uint8)
    grow = (cv2.morphologyEx(main, cv2.MORPH_CLOSE, np.ones((5, 5))) | (cv2.dilate(main, np.ones((3, 3))) & dull)).astype(np.float32)
    ga = (moved[..., 3] / 255 * grow * reach)[..., None]
    ca = cell[..., 3:] / 255 * keep
    outa = ca + ga * (1 - ca)
    rgb = (cell[..., :3] * ca + moved[..., :3] * ga * (1 - ca)) / np.maximum(outa, 1e-4)
    cell[..., :3] = np.where(outa > 0.003, rgb, cell[..., :3])
    cell[..., 3:] = outa * 255
    crumbs = (cell[..., 3] > 20).astype(np.uint8)
    cn, clab, cst, _ = cv2.connectedComponentsWithStats(crumbs, connectivity=8)
    for i in range(1, cn):
        if cst[i, 4] < 400:
            cell[clab == i] = 0
    # A slipped row across the fringe.
    if n == 0:
        band = np.zeros(cell.shape[:2], np.uint8)
        band[47:54, int(fx) + 6:int(fx) + 82] = 255
        band[hair(cell) == 0] = 0
        cell[..., :3] = cv2.inpaint(np.clip(cell[..., :3], 0, 255).astype(np.uint8), band, 4, cv2.INPAINT_TELEA)
    print(n, "flower", round(fx), round(fy), "donor", name, "overlap", round(float(iou), 2))
cv2.imwrite(A, np.clip(a, 0, 255).astype(np.uint8))
