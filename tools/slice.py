import sys, json
from PIL import Image
import numpy as np
from scipy import ndimage
OUT='../assets/sprites/'
def clean(img, thr=90, minpx=40):
    a=np.array(img).copy()
    m=a[...,3]>thr
    lab,n=ndimage.label(m)
    if n:
        sizes=ndimage.sum(m,lab,range(1,n+1))
        keep=np.isin(lab, [i+1 for i,s in enumerate(sizes) if s>=minpx])
    else: keep=m
    a[...,3]=np.where(keep,255,0); a[~keep]=0
    return Image.fromarray(a)
def down(img, s):
    w,h=img.size
    return img.resize((max(1,round(w*s)),max(1,round(h*s))), Image.BOX)
def strip(frames, name, fw=None, fh=None, align='center'):
    fw=fw or max(f.size[0] for f in frames); fh=fh or max(f.size[1] for f in frames)
    sheet=Image.new('RGBA',(fw*len(frames),fh),(0,0,0,0))
    for i,f in enumerate(frames):
        x=i*fw+(fw-f.size[0])//2 if align=='center' else i*fw
        sheet.paste(f,(x,fh-f.size[1]),f)
    sheet.save(OUT+name+'.png'); return {'w':fw,'h':fh,'n':len(frames)}
meta={}
# ---- player: 3x4 grid, ~5.6 src px per art pixel -> 64px frames
g=Image.open('../assets/source/Magenta-Haired Schoolgirl Sprite Sheet.png').convert('RGBA')
W,H=g.size; cw,ch=W/3,H/4; S=60/345
rows=['down','left','right','up']
for r,nm in enumerate(rows):
    fr=[]
    for c in range(3):
        cell=g.crop((int(c*cw),int(r*ch),int((c+1)*cw),int((r+1)*ch)))
        cell=cell.crop(cell.getchannel('A').point(lambda v:255 if v>128 else 0).getbbox())
        fr.append(clean(down(cell,S),110,6))
    # 64x64 frames, feet at bottom with 2px margin
    frames=[]
    for f in fr:
        c=Image.new('RGBA',(64,64)); c.paste(f,((64-f.size[0])//2,62-f.size[1]),f); frames.append(c)
    meta['player_'+nm]=strip(frames,'player_'+nm)
# ---- boss
b=Image.open('../assets/source/Possessed Student Pixel Sprite Sheet.png').convert('RGBA')
BS=0.53
anims={
 'idle':(5,135,[(185,290),(330,440),(465,570),(605,712)]),
 'walk':(135,266,[(178,292),(328,442),(458,566),(594,716)]),
 'attack1':(375,495,[(175,312),(326,490),(500,688),(700,826)]),
 'attack2':(494,593,[(176,312),(386,542),(592,820),(898,1022)]),
 'attack3':(591,692,[(174,356),(374,546)]),
 'hit':(688,790,[(174,320),(350,472)]),
 'hurt':(785,884,[(193,297),(338,452),(493,614)]),
 'death':(868,997,[(166,292),(306,444),(453,612),(613,772),(773,897),(898,1112)]),
}
for nm,(y0,y1,xs) in anims.items():
    fr=[]
    for x0,x1 in xs:
        fr.append(clean(down(clean(b.crop((x0,y0,x1,y1)),60,300),BS),100,6))
    fr=[f.crop(f.getbbox()) if f.getbbox() else f for f in fr]
    meta['boss_'+nm]=strip(fr,'boss_'+nm)
# FX
fx={'fx_slash':(826,380,916,492),'fx_rift':(556,592,770,692),'fx_tentacle':(1150,618,1335,762),'fx_eye':(1385,535,1515,695),'fx_claw':(1165,480,1295,615)}
for nm,box in fx.items():
    f=clean(down(clean(b.crop(box),60,200),BS),90,4); f=f.crop(f.getbbox()); f.save(OUT+nm+'.png'); meta[nm]={'w':f.size[0],'h':f.size[1],'n':1}
# portrait for battle intro / dialogue
p=b.crop((1182,14,1516,352)).resize((128,128),Image.BOX); p.save(OUT+'boss_portrait.png')

print(json.dumps(meta))
