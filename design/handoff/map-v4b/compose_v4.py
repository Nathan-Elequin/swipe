from PIL import Image, ImageDraw, ImageFont
import math, sys
T='/workspace/map-redesign/v4/cur/assets'
B='/workspace/map-redesign/v4/cur/assets/ui/map/badges'
V='/workspace/map-redesign/v4'
S=4
TRAIL0=(816,236)
SEALS=[('verdant_hollow',(962,363)),('crystal_cavern',(648,473)),('ashen_crypt',(998,567)),('cinder_forge',(659,672)),('shadow_abyss',(1020,798))]
ENDLESS=(410,856)
TRAIL_COL=(90,60,32)
LANES={'b1':[('almighty_worm',(-104,32))],'b2':[('amalgam',(-108,16)),('slime_boss',(-84,88))],
 'b3':[('death_bell',(-108,16)),('vampire',(-84,88))],'b4':[('cowardly_king',(-108,16)),('speed_demon',(-84,88))],
 'b5':[('gelatinous_cube',(-108,8)),('clockwork_knight',(-136,76)),('hydra',(-48,100))]}
POOL={'b1':0,'b2':1,'b3':2,'b4':3,'b5':4}

def dashed_seg(base,a,b,stop_a,stop_b,width=5,dash=14,gap=12,alpha=235):
  ov=Image.new('RGBA',(base.width*S,base.height*S),(0,0,0,0)); d=ImageDraw.Draw(ov)
  dx,dy=b[0]-a[0],b[1]-a[1]; L=math.hypot(dx,dy); ux,uy=dx/L,dy/L
  t=stop_a; end=L-stop_b
  while t<end:
    t2=min(t+dash,end)
    p0=((a[0]+ux*t)*S,(a[1]+uy*t)*S); p1=((a[0]+ux*t2)*S,(a[1]+uy*t2)*S)
    d.line((p0,p1),fill=TRAIL_COL+(alpha,),width=width*S)
    rr=width*S/2
    for p in (p0,p1): d.ellipse((p[0]-rr,p[1]-rr,p[0]+rr,p[1]+rr),fill=TRAIL_COL+(alpha,))
    t+=dash+gap
  base.alpha_composite(ov.resize(base.size,Image.LANCZOS))

def build(plate,badge_px=176,stamp_px=56,walker_scale=0.75,lane_push=1.0,fog=(),label=None,endless_sealed=True):
  base=Image.open(plate).convert('RGBA')
  stop=round(86*badge_px/176)
  pts=[TRAIL0]+[s[1] for s in SEALS]
  for i in range(len(pts)-1):
    a,b=pts[i],pts[i+1]
    sa=0 if i==0 else stop
    if i==0:
      dx,dy=b[0]-a[0],b[1]-a[1]; L=math.hypot(dx,dy)
      sa=(332-a[1])/(dy/L)
    dashed_seg(base,a,b,sa,stop)
  glow=Image.open(f'{T}/ui/map/trophy/node_glow_f0.png').convert('RGBA')
  gs=round(160*badge_px/176)
  glow=glow.resize((gs,gs),Image.NEAREST)
  glow.putalpha(glow.getchannel('A').point(lambda v:int(v*0.75)))
  base.alpha_composite(glow,(962-gs//2,363-gs//2))
  for slug,c in SEALS:
    b=Image.open(f'{B}/badge_{slug}.png').convert('RGBA').resize((badge_px,badge_px),Image.NEAREST)
    base.alpha_composite(b,(c[0]-badge_px//2,c[1]-badge_px//2))
  eb=Image.open(f'{B}/badge_endless.png').convert('RGBA').resize((badge_px,badge_px),Image.NEAREST)
  base.alpha_composite(eb,(ENDLESS[0]-badge_px//2,ENDLESS[1]-badge_px//2))
  for slug,c in SEALS:
    st=Image.open(f'{T}/ui/map/stamps/stamp_{slug}_idle.png').convert('RGBA').resize((stamp_px,stamp_px),Image.NEAREST)
    base.alpha_composite(st,(c[0]-stamp_px//2,c[1]-stamp_px//2))
  st=Image.open(f'{T}/ui/map/stamps/stamp_endless_{"sealed" if endless_sealed else "idle"}.png').convert('RGBA').resize((stamp_px,stamp_px),Image.NEAREST)
  base.alpha_composite(st,(ENDLESS[0]-stamp_px//2,ENDLESS[1]-stamp_px//2))
  for p,lst in LANES.items():
    c=SEALS[POOL[p]][1]
    for m,(ox,oy) in lst:
      foot=(round(c[0]+ox*lane_push),round(c[1]+oy*lane_push))
      sp=Image.open(f'{T}/dungeon/anim/facing/{m}_facing_idle_f0.png').convert('RGBA')
      sp=sp.resize((round(sp.width*walker_scale),round(sp.height*walker_scale)),Image.NEAREST)
      k=walker_scale/0.75
      sh=Image.new('RGBA',base.size,(0,0,0,0)); d=ImageDraw.Draw(sh)
      d.ellipse((foot[0]-11*k,foot[1]-5*k,foot[0]+11*k,foot[1]),fill=(58,36,20,80)); base.alpha_composite(sh)
      base.alpha_composite(sp,(round(foot[0]-sp.width/2),round(foot[1]-8*k-sp.height)))
  x=Image.open(f'{T}/ui/map/map_close_x_normal.png').convert('RGBA')
  base.alpha_composite(x,(1580,24))
  if label:
    d=ImageDraw.Draw(base)
    f=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',26)
    bb=d.textbbox((0,0),label,font=f); tw=bb[2]-bb[0]
    x0=840-tw//2-18
    d.rectangle((x0,4,x0+tw+36,44),fill=(20,14,12,225),outline=(232,195,106,255),width=2)
    d.text((x0+18,8),label,font=f,fill=(255,233,176,255))
  return base.convert('RGB')
