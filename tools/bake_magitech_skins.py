"""Prepare the owner's magitech concept sheets for the game's existing pivots.
Usage: python tools/bake_magitech_skins.py <weapons.jpg> <transformation.jpg>
"""
import math
from pathlib import Path
import sys
import numpy as np
from scipy import ndimage as ndi
from PIL import Image

root = Path(__file__).resolve().parents[1]
weapons = root / 'assets/characters/alise/magitech'
cannons = root / 'assets/crimson/magitech'

def isolate(image, bounds, multiple=False):
    # Mask the clean paper using its luminance; keep bright filigree
    # inside the ink outline without retaining the white around the sprite.
    src = np.asarray(image.crop(bounds).convert('RGB')).astype(float)
    luminous = src.min(axis=2)
    labels,count = ndi.label(luminous < 197)
    masses = np.bincount(labels.ravel())
    if len(masses) < 2: raise ValueError(bounds)
    masses[0] = 0
    keep = masses[labels] >= (60 if multiple else masses.max())
    core = ndi.binary_fill_holes(ndi.binary_closing(keep,iterations=1))
    fringe = ndi.binary_dilation(core,iterations=2)
    alpha = np.where(core,1.0,np.clip((250-luminous)/57.0,0,1)*fringe)
    # The paper visible through the open trigger guard is not ivory.
    paper = (luminous > 230) & ((src.max(axis=2)-luminous) < 15)
    holes,n = ndi.label(paper & core & ~keep)
    sizes = np.bincount(holes.ravel())
    sizes[0] = 0
    clear = sizes[holes] >= 18
    alpha[clear] = 0.0
    matte = np.maximum(alpha[:,:,None],.01)
    rgb = np.clip((src-(1.0-matte)*255.0)/matte,0,255)
    return Image.fromarray(np.dstack((rgb,np.rint(alpha*255))).astype('uint8'))

def attach(image, bounds, grip, muzzle, reach, view, out):
    texture = isolate(image,bounds)
    gx, gy = grip[0]-bounds[0], grip[1]-bounds[1]
    dx, dy = muzzle[0]-grip[0], muzzle[1]-grip[1]
    a = math.atan2(dy,dx)
    per = 5
    q = math.hypot(dx,dy)/(reach*per)
    x,y,w,h = view
    c,s = math.cos(a),math.sin(a)
    inverse = (q*c,-q*s,gx+per*q*(c*x-s*y),q*s,q*c,gy+per*q*(s*x+c*y))
    texture.transform((round(w*per),round(h*per)),Image.Transform.AFFINE,inverse,
                      resample=Image.Resampling.BICUBIC).save(out,optimize=True)

weapons.mkdir(parents=True,exist_ok=True)
cannons.mkdir(parents=True,exist_ok=True)
sheet = Image.open(sys.argv[1])
attach(sheet,(42,18,1328,327),(416,213),(1319,121),36,(-17,-12,55,25),weapons/'rifle.png')
attach(sheet,(116,346,741,731),(254,494),(731,438),23,(-13,-12,38,24),weapons/'magnum.png')
attach(sheet,(811,391,1194,641),(916,485),(1186,445),20,(-9,-9,31,19),weapons/'pistol_a.png')
attach(sheet,(943,502,1326,746),(1041,593),(1318,552),20,(-9,-9,31,19),weapons/'pistol_b.png')
sheet = Image.open(sys.argv[2])
for name, bounds, muzzle in [
    ('idle',(43,37,647,203),(638,119)),
    ('charge',(707,36,1314,210),(1299,119)),
    ('unfold',(679,267,1210,447),(1202,354)),
    ('fire',(31,504,647,664),(638,578)),
]:
    texture = isolate(sheet,bounds,True)
    # Align the paper crop's exact nozzle to the right-center pivot.
    # Burn effects and rings are live layers, not photographs of a ray.
    gx,gy = muzzle[0]-bounds[0],muzzle[1]-bounds[1]
    size=texture.getbbox()
    q=gx/476.0
    texture.transform((480,184),Image.Transform.AFFINE,(q,0,0,0,q,gy-92*q),
                      resample=Image.Resampling.BICUBIC).save(cannons/(name+'.png'),optimize=True)
