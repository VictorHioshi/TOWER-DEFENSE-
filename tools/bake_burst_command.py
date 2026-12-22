"""Bake original Alise art into full-body Burst command cels (Pillow, NumPy, SciPy)."""
from pathlib import Path
import math
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import map_coordinates

SPRITES = Path(__file__).resolve().parents[1] / "assets/characters/alise/sprites"
WIDTH, HEIGHT = 352, 336
yy, xx = np.mgrid[:HEIGHT, :WIDTH].astype(float)

def smooth(lo, hi, value):
    t = np.clip((value - lo) / (hi - lo), 0, 1)
    return t * t * (3 - 2 * t)

def layer(data):
    rgba = np.asarray(data.convert("RGBA"), dtype=float) / 255
    rgba[:, :, :3] *= rgba[:, :, 3:4]
    return rgba

def rgba(data):
    out = data.copy()
    out[:, :, :3] /= np.maximum(out[:, :, 3:4], 1 / 65535)
    return Image.fromarray(np.rint(np.clip(out, 0, 1) * 255).astype("uint8"))

def paint_glove(cue):
    # Paint one relaxed, foreshortened gauntlet. The tip straightens from
    # the second knuckle; the other fingers tuck under the palm.
    canvas = Image.new("RGBA", (112, 64))
    d = ImageDraw.Draw(canvas)
    shift = -2.8 * cue
    def line(points, color, width):
        d.line([(round((x+4)*5), round((y+6)*5)) for x,y in points], fill=color, width=round(width*5), joint="curve")
    def poly(points, color):
        d.polygon([(round((x+4)*5), round((y+6)*5)) for x,y in points], fill=color)
    poly([(-2,-3.15),(1,-3.25),(3,-4.10),(5.2,-4.18),(7.3,-3.55),
          (9,-3.22),(11,-3.05+shift*.32),(14.15,-2.7+shift),(14.65,-2.05+shift),
          (14.2,-1.28+shift),(12.95,-1.05+shift),(10.7,-1.44+shift*.42),
          (8.5,-1.28),(6.65,-.65),(7.17,.62),(8.45,1.75),(8.25,2.6),
          (7.25,3.23),(6.18,2.8),(5.22,3.57),(3.93,3.6),(2.95,2.8),(-2,2.9)],
         "#271e2b")
    poly([(-1.9,-2.38),(.8,-2.56),(3.1,-3.49),(5.0,-3.45),(7,-2.85),(9,-2.64),
          (11,-2.43+shift*.32),(14.08,-2.02+shift),(13.9,-1.65+shift),
          (10.7,-1.89+shift*.42),(8.45,-1.7),(6.05,-.9),(5.7,.2),(2.9,1.92),(-2,2.25)],
         "#714b43")
    poly([(2.75,.25),(5.45,-.52),(6.23,.9),(7.52,2.31),(6.8,2.58),
          (5.6,1.89),(5.09,2.82),(4.31,2.86),(3.46,1.72)], "#4e3340")
    line([(.3,-1.1),(2.1,-2.44),(4.2,-2.8),(5.5,-2.5)], "#c0956e", .62)
    line([(6.0,-2.28),(7.8,-2.2),(9.34,-2.07)], "#aa7660", .52)
    line([(10.7,-2.05+shift*.42),(12.85,-1.83+shift*.83)], "#b68a69", .41)
    line([(3.26,.41),(4.7,1.04),(5.42,1.76)], "#2e2430", .44)
    return canvas.resize((22,13), Image.Resampling.LANCZOS)

def assemble(base, pose, cue):
    shoulder = np.array([186., 120.])
    degrees, elbow_drop, wrist_tip = pose
    a = math.radians(degrees)
    c, s = math.cos(a), math.sin(a)
    # Place the original shoulder and bracer first; bend only between
    # them. The wrist has its own rotation, rather than moving as a wand.
    dx, dy = xx - shoulder[0], yy - shoulder[1]
    lx, ly = dx*c+dy*s, -dx*s+dy*c
    u = lx / .95 + 176.0
    bend = smooth(181., 210., u) * (1-smooth(210., 241., u)) * elbow_drop
    v = (ly-bend)/.93 + np.interp(u,[176.,192.,211.,222.,246.],[114.,114.,111.,106.9,105.65])
    channels = [map_coordinates(donor[:,:,ch], [v,u], order=1, mode="constant") for ch in range(4)]
    arm_data = np.stack(channels, axis=-1)
    # Match the warm rim lighting of the Burst body while keeping the
    # original metal sculpture, laces and shadows from the Escudo cel.
    edge_light = np.clip(1.1 - np.abs(ly-bend+4.6)/7.0,0,1)
    arm_data[:,:,:3] = np.minimum(arm_data[:,:,3:4], arm_data[:,:,:3]
        + arm_data[:,:,3:4] * edge_light[:,:,None] * np.array([.100,.055,.022]))
    arm = rgba(arm_data)
    cuff_a = np.array([.95*(242.4-176),-0.18])
    wrist = shoulder + np.array([c*cuff_a[0]-s*cuff_a[1],s*cuff_a[0]+c*cuff_a[1]])
    glove = paint_glove(cue).rotate(-(degrees+wrist_tip), resample=Image.Resampling.BICUBIC,
                                    expand=False, center=(4,6))
    arm.alpha_composite(glove,(round(wrist[0]-4),round(wrist[1]-6)))
    # Preserve the painted front arm and skirt. Replace the far lowered
    # arm before compositing the body; the chest masks the shoulder root.
    body = layer(base)
    x, y = xx/2, yy/2
    edge = 96.8+np.maximum(0,y-76)*.39+np.maximum(0,y-91)*.32
    trim = smooth(edge-.45,edge+.65,x) * smooth(67,72,y) * (1-smooth(99,101,y))
    body *= (1-trim[:,:,None])
    arm.alpha_composite(rgba(body))
    return arm

donor = layer(Image.open(SPRITES/"cast_escudo/alise_cast_escudo_01.png"))
cut = smooth(173,178,xx)*(1-smooth(243.0,246.3,xx))*smooth(96,101,yy)*(1-smooth(124,128,yy))
donor *= cut[:,:,None]

bodies = [Image.open(SPRITES/f"burst_hover/alise_burst_hover_{i:02}.png").convert("RGBA") for i in range(4)]
atlas = Image.new("RGBA",(WIDTH*4,HEIGHT*4))
for i in range(4):
    # Four restrained settle cels, four distinct upper-arm entries, and
    # two two-frame articulated index accents. No extra limb draw call.
    atlas.alpha_composite(assemble(bodies[i],[(0.,3.2,-4.),(-.3,6.3,-4.7),(.3,4.1,-3.8),(.45,1.7,-4.4)][i],0),(i*WIDTH,0))
    atlas.alpha_composite(assemble(bodies[i],[(44.,9.,-14.),(29.,8.,-10.),(15.,6.,-8.),(5.,4.,-5.)][i],0),(i*WIDTH,HEIGHT))
    atlas.alpha_composite(assemble(bodies[i],[(0.,3.2,-4.),(-.3,6.3,-4.7),(.3,4.1,-3.8),(.45,1.7,-4.4)][i],1),(i*WIDTH,2*HEIGHT))
    atlas.alpha_composite(assemble(bodies[i],[(0.,3.2,-4.),(-.3,6.3,-4.7),(.3,4.1,-3.8),(.45,1.7,-4.4)][i],.52),(i*WIDTH,3*HEIGHT))
atlas.save(SPRITES/"alise_burst_command_strip.png", optimize=True)
