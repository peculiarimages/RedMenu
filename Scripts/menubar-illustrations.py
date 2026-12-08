import sys
from PIL import Image, ImageDraw, ImageFont, ImageFilter
S=2; W,H=900,240
INTER="/usr/share/fonts/opentype/inter/Inter-%s.otf"; JA="/usr/share/fonts/truetype/wqy/wqy-zenhei.ttc"
def f(w,sz): return ImageFont.truetype(INTER%w, sz*S)
icon=Image.open(sys.argv[1]).convert("RGBA")
def make(tint, mode_char, typed_tail, out):
    img=Image.new("RGB",(W*S,H*S))
    d=ImageDraw.Draw(img)
    for y in range(H*S):  # wallpaper gradient
        t=y/(H*S); d.line([(0,y),(W*S,y)],fill=(int(120+60*t),int(160+40*t),int(200+20*t)))
    img=img.convert("RGBA")
    bar=Image.new("RGBA",(W*S,30*S),(246,246,246,200))
    img.alpha_composite(bar,(0,0))
    d=ImageDraw.Draw(img)
    x=16*S
    for i,t in enumerate(["TextEdit","File","Edit","Format","View","Window","Help"]):
        fn=f("Bold" if i==0 else "Regular",13)
        d.text((x,15*S),t,font=fn,fill=(20,20,20),anchor="lm"); x+=d.textlength(t,font=fn)+20*S
    # right side
    clock="Tue Dec 8  9:45 AM"; fn=f("Regular",13)
    cx=W*S-16*S-d.textlength(clock,font=fn); d.text((cx,15*S),clock,font=fn,fill=(20,20,20),anchor="lm")
    bx=cx-34*S
    d.rounded_rectangle((bx,6*S,bx+22*S,24*S),4*S,outline=(20,20,20),width=int(1.5*S))
    jf=ImageFont.truetype(JA,13*S) if mode_char=="あ" else f("SemiBold",12)
    d.text((bx+11*S,15*S),mode_char,font=jf,fill=(20,20,20),anchor="mm")
    ic=icon.resize((20*S,20*S),Image.LANCZOS); img.alpha_composite(ic,(int(bx-30*S),5*S))
    # tint over the whole bar
    r,g,b=tint
    img.alpha_composite(Image.new("RGBA",(W*S,30*S),(r,g,b,int(255*0.35))),(0,0))
    # window
    wx,wy,ww,wh=150*S,62*S,600*S,150*S
    sh=Image.new("RGBA",img.size,(0,0,0,0)); ImageDraw.Draw(sh).rounded_rectangle((wx,wy+6*S,wx+ww,wy+wh+6*S),12*S,fill=(0,0,0,70))
    img.alpha_composite(sh.filter(ImageFilter.GaussianBlur(10*S)))
    d=ImageDraw.Draw(img)
    d.rounded_rectangle((wx,wy,wx+ww,wy+wh),12*S,fill=(255,255,255))
    d.rounded_rectangle((wx,wy,wx+ww,wy+28*S),12*S,fill=(236,236,236)); d.rectangle((wx,wy+16*S,wx+ww,wy+28*S),fill=(236,236,236))
    for i,c in enumerate([(255,95,87),(254,188,46),(40,200,64)]):
        d.ellipse((wx+(12+20*i)*S,wy+8*S,wx+(24+20*i)*S,wy+20*S),fill=c)
    d.text((wx+ww/2,wy+14*S),"Notes.txt",font=f("SemiBold",12),fill=(80,80,80),anchor="mm")
    ty=wy+62*S; tx=wx+24*S
    parts=[("The meeting is at 3 PM. ",f("Regular",18)),("会議は",ImageFont.truetype(JA,18*S))]
    for t,fn in parts+[(typed_tail[0],typed_tail[1](f,JA))]:
        d.text((tx,ty),t,font=fn,fill=(25,25,25),anchor="lm"); tx+=d.textlength(t,font=fn)
    d.line((tx+2*S,ty-12*S,tx+2*S,ty+12*S),fill=(30,30,30),width=2*S)
    img.convert("RGB").save(out)
make((229,51,42),"あ",("午後3時",lambda f,JA:ImageFont.truetype(JA,18*S)),sys.argv[2])
make((47,111,235),"A",("— see you there",lambda f,JA:f("Regular",18)),sys.argv[3])
