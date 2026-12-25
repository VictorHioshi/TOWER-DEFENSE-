"""Extract the three original Flow poses #103 without redrawing.
Requires Pillow, NumPy and SciPy; source is private user-provided JPEG.
The source is not copied into the game. Original body pixel scale is identical.
Usage: python tools/extract_soberano_103.py source.jpg assets/world1/soberano
"""
import argparse, hashlib
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

parser=argparse.ArgumentParser()
parser.add_argument("source",type=Path);parser.add_argument("output",type=Path)
args=parser.parse_args();args.output.mkdir(parents=True,exist_ok=True)
img=np.asarray(Image.open(args.source).convert("RGB")).astype(np.float32)
assert img.shape==(768,1376,3),"Wrong source sheet size"
# Measured blue background. The three foreground components are spatially
# disjoint even where their bounding rectangles cross horizontally.
bg=np.median(img[np.r_[0:14,754:768],:,:].reshape(-1,3),axis=0)
d=np.linalg.norm(img-bg,axis=2)
# The blue sheet has local variation, including around the golden crown.
# Silver/gold/brown artwork has no saturated cyan. Use the measured blue-red
# excess to remove background even in gaps enclosed by wings and crown.
blue_excess=img[:,:,2]-img[:,:,0]
labels,num=ndi.label((d>19)&(blue_excess<68), structure=np.ones((3,3)))
counts=np.bincount(labels.ravel());components=np.argsort(counts[1:])[-3:]+1
components=sorted(components,key=lambda i:np.where(labels==i)[1].mean())
assert min(counts[components])>75000
CANVAS=(900,720);ANCHOR=(450,680)
for name,k,body_x,foot_y,flip in (("soberano_idle",components[0],195,690,False),("soberano_attack",components[1],648,690,False),("soberano_fury",components[2],1120,697,False)):
 mask=labels==k
 # Remove JPEG speckle; preserve tiny internal holes only if they really
 # represent open negative space (rather than pixels resembling the backdrop).
 holes=ndi.binary_fill_holes(mask)&~mask
 hl,_=ndi.label(holes)
 sizes=np.bincount(hl.ravel())
 mask|=(hl>0)&(sizes[hl]<48)
 # A conservative interior and one-pixel transition. JPEG chroma fringes
 # are matched to the nearest actual interior colour instead of amplified.
 deep=ndi.binary_erosion(mask,iterations=2)
 core=((ndi.binary_erosion(mask,iterations=1)&(d>38))|deep)&(blue_excess<32)
 _,nearest=ndi.distance_transform_edt(~core,return_indices=True)
 fg=img[tuple(nearest)]
 axis=fg-bg
 edge=ndi.binary_dilation(mask,iterations=1)&(d>15)&(blue_excess<82)
 projected=np.sum((img-bg)*axis,axis=2)/np.maximum(np.sum(axis*axis,axis=2),1)
 alpha=np.where(core,1,np.where(edge,np.minimum(np.clip(projected,0,1),np.clip((82-blue_excess)/54,0,1)),0))
 alpha=np.where(alpha<.12,0,alpha)
 rgb=img.copy()
 m=(alpha>0)&(alpha<1)
 rgb[m]=fg[m]
 rgba=np.concatenate([rgb,255*alpha[...,None]],axis=-1).round().astype(np.uint8)
 rgba[rgba[:,:,3]==0]=0
 out=Image.new("RGBA",CANVAS)
 source=Image.fromarray(rgba)
 box=source.getbbox();assert box
 source=source.crop(box)
 if flip:
  source=source.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
  body_x=box[2]-1-body_x
 else:body_x-=box[0]
 foot_y-=box[1]
 left=ANCHOR[0]-body_x;top=ANCHOR[1]-foot_y
 assert left>=0 and top>=0 and left+source.width<=CANVAS[0] and top+source.height<=CANVAS[1], (name,left,top,source.size)
 out.paste(source,(left,top))
 out.save(args.output/(name+".png"),optimize=True)
 print(name, "source bbox",box,"canvas",out.size,"alpha bbox",out.getbbox())
print("source SHA256",hashlib.sha256(args.source.read_bytes()).hexdigest())
