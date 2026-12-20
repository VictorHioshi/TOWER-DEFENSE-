"""Extract the four tiles in each approved World 1 platform artwork as an RGBA atlas.

Install Pillow and NumPy, then run from Godot project root:
  python tools/extract_world_one_platforms.py
The output retains source coordinates, with the background removed.
"""
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[1] / "assets/world1"
REGIONS = {
    11: [(303, 118, 458, 292), (818, 116, 1270, 320),
         (62, 404, 713, 714), (817, 405, 1280, 718)],
    12: [(275, 149, 423, 302), (818, 146, 1246, 329),
         (67, 490, 693, 675), (820, 489, 1264, 686)],
    13: [(278, 117, 485, 306), (831, 117, 1303, 341),
         (49, 438, 764, 708), (819, 438, 1327, 710)],
    14: [(285, 111, 485, 312), (826, 112, 1273, 335),
         (73, 407, 700, 684), (815, 407, 1304, 675)],
}
for map_id, rois in REGIONS.items():
    pixels = np.asarray(Image.open(ROOT / f"platform_{map_id}.jpg").convert("RGB"), dtype=np.float32)
    output = np.zeros((*pixels.shape[:2], 4), dtype=np.uint8)
    for x1, y1, x2, y2 in rois:
        rgb = pixels[y1:y2, x1:x2]
        # Isolate the sprite silhouette from the locally smooth slate/blue sheet.
        # Sample both exterior columns and fit the chroma variation on each row.
        left = np.median(pixels[y1:y2, x1-11:x1-3], axis=1)[:, None, :]
        right = np.median(pixels[y1:y2, x2+3:x2+11], axis=1)[:, None, :]
        u = np.linspace(0, 1, x2-x1)[None, :, None]
        backdrop = left*(1-u) + right*u
        dist = np.max(np.abs(rgb-backdrop), axis=-1)
        alpha = np.clip((dist-8)/23, 0, 1)
        # Remove the blue/gray fringe before storing straight-alpha over the map.
        actual_rgb = backdrop + (rgb-backdrop) / np.maximum(alpha[:, :, None], .22)
        output[y1:y2, x1:x2, :3] = np.where(alpha[:, :, None] > 0, np.clip(actual_rgb, 0, 255), 0).astype(np.uint8)
        output[y1:y2, x1:x2, 3] = (alpha*255).astype(np.uint8)
    Image.fromarray(output, "RGBA").save(ROOT / f"terrain_{map_id}.png", optimize=True)
