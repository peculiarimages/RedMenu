import sys
from PIL import Image, ImageDraw, ImageFont, ImageFilter
S=1; W,H=900,250
INTER="/usr/share/fonts/opentype/inter/Inter-%s.otf"; JA="/usr/share/fonts/truetype/wqy/wqy-zenhei.ttc"
def f(w,sz): return ImageFont.truetype(INTER%w, int(sz*S))
def ja(sz): return ImageFont.truetype(JA, int(sz*S))
icon=Image.open(sys.argv[1]).convert("RGBA").resize((20*S,20*S),Image.LANCZOS)
RED=(229,51,42); BLUE=(47,111,235)
bg=Image.new("RGBA",(W*S,H*S)); d=ImageDraw.Draw(bg)
for y in range(H*S):
    t=y/(H*S); d.line([(0,y),(W*S,y)],fill=(int(120+60*t),int(160+40*t),int(200+20*t),255))
def frame(tint, mode_char, segs, flash, cursor=True, key=None):
    img=bg.copy()
    img.alpha_composite(Image.new("RGBA",(W*S,30*S),(246,246,246,200)))
    d=ImageDraw.Draw(img)
    x=16*S
    for i,t in enumerate(["TextEdit","File","Edit","Format","View","Window","Help"]):
        fn=f("Bold" if i==0 else "Regular",13); d.text((x,15*S),t,font=fn,fill=(20,20,20),anchor="lm"); x+=d.textlength(t,font=fn)+20*S
    clock="Tue Dec 8  9:45 AM"; fn=f("Regular",13)
    cx=W*S-16*S-d.textlength(clock,font=fn); d.text((cx,15*S),clock,font=fn,fill=(20,20,20),anchor="lm")
    bx=cx-34*S
    d.rounded_rectangle((bx,6*S,bx+22*S,24*S),4*S,outline=(20,20,20),width=max(1,int(1.5*S)))
    d.text((bx+11*S,15*S),mode_char,font=ja(13) if mode_char=="あ" else f("SemiBold",12),fill=(20,20,20),anchor="mm")
    img.alpha_composite(icon,(int(bx-30*S),5*S))
    img.alpha_composite(Image.new("RGBA",(W*S,30*S),tint+(int(255*0.35),)))
    # window
    wx,wy,ww,wh=150*S,70*S,600*S,140*S
    sh=Image.new("RGBA",img.size,(0,0,0,0)); ImageDraw.Draw(sh).rounded_rectangle((wx,wy+6*S,wx+ww,wy+wh+6*S),12*S,fill=(0,0,0,60))
    img.alpha_composite(sh.filter(ImageFilter.GaussianBlur(8*S)))
    d=ImageDraw.Draw(img)
    d.rounded_rectangle((wx,wy,wx+ww,wy+wh),12*S,fill=(255,255,255,255))
    d.rounded_rectangle((wx,wy,wx+ww,wy+28*S),12*S,fill=(236,236,236,255)); d.rectangle((wx,wy+16*S,wx+ww,wy+28*S),fill=(236,236,236,255))
    for i,c in enumerate([(255,95,87),(254,188,46),(40,200,64)]):
        d.ellipse((wx+(12+20*i)*S,wy+8*S,wx+(24+20*i)*S,wy+20*S),fill=c)
    d.text((wx+ww/2,wy+14*S),"Notes.txt",font=f("SemiBold",12),fill=(80,80,80),anchor="mm")
    ty=wy+62*S; tx=wx+24*S
    for t,isja in segs:
        fn=ja(18) if isja else f("Regular",18)
        d.text((tx,ty),t,font=fn,fill=(25,25,25),anchor="lm"); tx+=d.textlength(t,font=fn)
    if cursor: d.line((tx+2*S,ty-12*S,tx+2*S,ty+12*S),fill=(30,30,30),width=2*S)
    if flash>0:
        bar=Image.new("RGBA",(W*S,30*S),tint+(int(255*0.85*flash),))
        img.alpha_composite(bar,(0,30*S))
    if key:
        kf=ja(15); tw=d.textlength(key,font=kf)
        kx=W*S/2-tw/2-14*S; ky=H*S-34*S
        d.rounded_rectangle((kx,ky,kx+tw+28*S,ky+26*S),6*S,fill=(30,30,30,220))
        d.text((W*S/2,ky+13*S),key,font=kf,fill=(255,255,255),anchor="mm")
    return img.convert("RGB")
frames=[]; dur=[]
def add(img,ms): frames.append(img); dur.append(ms)
def flash_seq(tint,char,segs,key):
    for k in range(10): add(frame(tint,char,segs,1.0,key=key if k<6 else None),100)
    for k in range(10): add(frame(tint,char,segs,1.0),100)
    for a in (0.75,0.5,0.25): add(frame(tint,char,segs,a),100)
ja1="ニホンザル"; en="wasn't monkeying around. "; ja2="チャッピーと格闘してた。"
add(frame(BLUE,"A",[],0),800)
flash_seq(RED,"あ",[],"かな  →  Hiragana")
for i in range(1,len(ja1)+1): add(frame(RED,"あ",[(ja1[:i],True)],0),140)
flash_seq(BLUE,"A",[(ja1,True)],"英数  →  English")
for i in range(1,len(en)+1,2): add(frame(BLUE,"A",[(ja1,True),(en[:i],False)],0),70)
add(frame(BLUE,"A",[(ja1,True),(en,False)],0),300)
flash_seq(RED,"あ",[(ja1,True),(en,False)],"かな  →  Hiragana")
for i in range(1,len(ja2)+1): add(frame(RED,"あ",[(ja1,True),(en,False),(ja2[:i],True)],0),160)
add(frame(RED,"あ",[(ja1,True),(en,False),(ja2,True)],0),2200)
import os
out=sys.argv[3]; os.makedirs(out,exist_ok=True)
with open(os.path.join(out,"list.txt"),"w") as lst:
    for i,(fr,ms) in enumerate(zip(frames,dur)):
        fr.save(os.path.join(out,f"f{i:03d}.png")); lst.write(f"file 'f{i:03d}.png'\nduration {ms/1000}\n")
    lst.write(f"file 'f{len(frames)-1:03d}.png'\n")
print(len(frames), sum(dur))
