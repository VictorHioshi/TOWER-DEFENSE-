"""Redraw Alise's sheets cleanly: anime super-resolution x4, then back to the
original size, with decontaminated colour and an antialiased silhouette.

python3 tools/restore_alise_art.py MODEL.pth sheet.png [sheet.png ...]
Model: realesr-animevideov3.pth or RealESRGAN_x4plus_anime_6B.pth (BSD-3, xinntao).
"""
import sys
import time
import cv2
import numpy as np
import torch
from torch import nn
from torch.nn import functional as F

torch.set_num_threads(2)


class Compact(nn.Module):
    def __init__(self, feat=64, convs=16):
        super().__init__()
        body = [nn.Conv2d(3, feat, 3, 1, 1), nn.PReLU(feat)]
        for _ in range(convs):
            body += [nn.Conv2d(feat, feat, 3, 1, 1), nn.PReLU(feat)]
        body.append(nn.Conv2d(feat, 48, 3, 1, 1))
        self.body = nn.ModuleList(body)

    def forward(self, x):
        y = x
        for layer in self.body:
            y = layer(y)
        return F.pixel_shuffle(y, 4) + F.interpolate(x, scale_factor=4, mode="nearest")


class Dense(nn.Module):
    def __init__(self):
        super().__init__()
        for i in range(5):
            setattr(self, f"conv{i+1}", nn.Conv2d(64 + 32 * i, 64 if i == 4 else 32, 3, 1, 1))

    def forward(self, x):
        got = [x]
        for i in range(4):
            got.append(F.leaky_relu(getattr(self, f"conv{i+1}")(torch.cat(got, 1)), 0.2))
        return self.conv5(torch.cat(got, 1)) * 0.2 + x


class RRDB(nn.Module):
    def __init__(self):
        super().__init__()
        self.rdb1, self.rdb2, self.rdb3 = Dense(), Dense(), Dense()

    def forward(self, x):
        return self.rdb3(self.rdb2(self.rdb1(x))) * 0.2 + x


class Net6B(nn.Module):
    def __init__(self):
        super().__init__()
        c = lambda a, b: nn.Conv2d(a, b, 3, 1, 1)
        self.conv_first, self.body, self.conv_body = c(3, 64), nn.Sequential(*[RRDB() for _ in range(6)]), c(64, 64)
        self.conv_up1, self.conv_up2, self.conv_hr, self.conv_last = c(64, 64), c(64, 64), c(64, 64), c(64, 3)

    def forward(self, x):
        f = self.conv_first(x)
        f = f + self.conv_body(self.body(f))
        for up in (self.conv_up1, self.conv_up2):
            f = F.leaky_relu(up(F.interpolate(f, scale_factor=2, mode="nearest")), 0.2)
        return self.conv_last(F.leaky_relu(self.conv_hr(f), 0.2))


state = torch.load(sys.argv[1], map_location="cpu", weights_only=True)
state = state.get("params_ema", state.get("params", state))
net = Net6B() if "conv_first.weight" in state else Compact()
net.load_state_dict(state)
net.eval()


def enlarge(img, tile=256, pad=12):
    h, w = img.shape[:2]
    out = np.zeros((h * 4, w * 4, 3), np.float32)
    big = cv2.copyMakeBorder(img, pad, pad, pad, pad, cv2.BORDER_REFLECT)
    with torch.inference_mode():
        for y in range(0, h, tile):
            for x in range(0, w, tile):
                th, tw = min(tile, h - y), min(tile, w - x)
                part = big[y:y + th + 2 * pad, x:x + tw + 2 * pad]
                if part.std() < 0.002:
                    out[y * 4:(y + th) * 4, x * 4:(x + tw) * 4] = part.mean((0, 1))
                    continue
                r = net(torch.from_numpy(part[..., ::-1].copy()).permute(2, 0, 1)[None])[0].permute(1, 2, 0).numpy()[..., ::-1]
                out[y * 4:(y + th) * 4, x * 4:(x + tw) * 4] = r[pad * 4:(pad + th) * 4, pad * 4:(pad + tw) * 4]
    return out.clip(0, 1)


def bleed(rgb, solid):
    """Fill untrusted pixels with a smooth average of nearby painted colour."""
    out = rgb.copy()
    known = solid.astype(np.float32)
    colour = rgb * known[..., None]
    todo = ~solid
    for sigma in (0.8, 1.6, 4, 12, 40):
        w = cv2.GaussianBlur(known, (0, 0), sigma)
        c = cv2.GaussianBlur(colour, (0, 0), sigma)
        ready = todo & (w > 0.04)
        out[ready] = (c / np.maximum(w, 1e-5)[..., None])[ready]
        todo &= ~ready
    out[todo] = 0.35
    return out


for path in sys.argv[2:]:
    t = time.time()
    src = cv2.imread(path, -1)
    rgb, alpha = src[..., :3].astype(np.float32) / 255, src[..., 3].astype(np.float32) / 255
    glow = "burst" in path  # only the Burst sheets carry a painted halo
    if not glow:
        # Pure white paper caught between strands and limbs.
        paper = ((rgb.min(2) > 0.965) & (alpha > 0.9)).astype(np.uint8)
        n, lab, st, _ = cv2.connectedComponentsWithStats(paper, connectivity=4)
        for i in range(1, n):
            if st[i, 4] > 34:
                alpha[cv2.dilate((lab == i).astype(np.uint8), np.ones((3, 3))) > 0] = 0
    hard = ((alpha > 0.04) & (alpha < 0.96)).sum() / max(1, (alpha > 0.04).sum()) < 0.06
    core = alpha > 0.6
    if hard:
        # A light rim touching the outside is matte residue, not paint.
        rim = cv2.dilate((alpha < 0.5).astype(np.uint8), np.ones((3, 3))) > 0
        light = (rgb.min(2) > 0.60) & (rgb.max(2) - rgb.min(2) < 0.10)
        core &= ~(rim & light)
    fill = np.where(core[..., None], rgb, bleed(rgb, core))
    big = enlarge(fill.astype(np.float32))
    h, w = alpha.shape
    if glow:
        a2 = alpha
        rgb2 = cv2.resize(big, (w, h), interpolation=cv2.INTER_AREA)
        # The white matte glow of the Burst sheets becomes a warm fire rim.
        light = rgb2.max(2, keepdims=True)
        ember = light * np.float32([0.22, 0.50, 1.0])
        k = np.clip((0.93 - alpha) * 1.5, 0, 1)[..., None]
        rgb2 = rgb2 * (1 - k) + ember * k
        a2 = np.where(alpha < 0.85, alpha * (0.55 + 0.45 * alpha), alpha)
    else:
        a2 = alpha
        if hard:
            a4 = cv2.resize(cv2.GaussianBlur(alpha, (0, 0), 0.75), (w * 4, h * 4), interpolation=cv2.INTER_CUBIC)
            a2 = cv2.resize(np.clip((a4 - 0.36) / 0.30, 0, 1), (w, h), interpolation=cv2.INTER_AREA)
        rgb2 = cv2.resize(big, (w, h), interpolation=cv2.INTER_AREA)
    soft = cv2.GaussianBlur(rgb2, (0, 0), 1.0)
    rgb2 = np.clip(rgb2 + (rgb2 - soft) * 0.45, 0, 1)
    out = np.dstack([rgb2, a2])
    cv2.imwrite(path, np.round(out * 255).astype(np.uint8))
    print(path, src.shape, "glow" if glow else "cut", round(time.time() - t, 1), "s", flush=True)
