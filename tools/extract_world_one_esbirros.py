"""Regenerate two auxiliary render masks without altering the source JPEGs.

Usage from any location: python tools/extract_world_one_esbirros.py
Dependencies: Pillow, numpy, scipy. Godot imports the completed masks.
"""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

BASE = Path(__file__).resolve().parents[1] / "assets" / "world1"
KEYS = (("knight", (108, 131, 146), 16), ("gryphon", (238, 238, 238), 12))

for name, rgb, threshold in KEYS:
    source = np.asarray(Image.open(BASE / f"{name}_11.jpg").convert("RGB"), dtype=np.float32)
    candidate = np.linalg.norm(source - np.array(rgb), axis=2) < threshold
    seeds = np.zeros_like(candidate)
    for key in (0, -1):
        seeds[key, :] = candidate[key, :]
        seeds[:, key] = candidate[:, key]
    outside = ndimage.binary_propagation(seeds, mask=candidate)

    # Large, uniform disconnected backdrop pockets are the actual gaps between limbs.
    pockets, _ = ndimage.label(candidate & ~outside)
    keep_pockets = np.bincount(pockets.ravel()) >= 2200
    keep_pockets[0] = False
    foreground = ~(outside | keep_pockets[pockets])

    # Anti-alias the outside edge only. Never key colors from solid interior steel.
    signed_dist = ndimage.distance_transform_edt(foreground) - ndimage.distance_transform_edt(~foreground)
    alpha = (np.clip((signed_dist + 1.4) / 2.8, 0, 1) * 255).astype(np.uint8)
    mask = Image.fromarray(alpha).resize((512, 512), Image.Resampling.LANCZOS)
    mask.save(BASE / f"{name}_11_mask.png", optimize=True)
