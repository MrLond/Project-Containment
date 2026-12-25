"""Original procedural uniform and articulated pose atlas. Python 3, stdlib."""
from pathlib import Path
from math import sin,cos,pi
from struct import pack
import zlib

OUT=Path(__file__).resolve().parents[2]/'assets'
ROLES=dict(science='e8eada',guard='35475b',rapid='425355',mtf='303639',
           engineer='456777',doctor='55ac9e',d='e47b32',admin='83786b',
           service='669177',keeper='c9ac62',raid='606039')
INK='171f26'
STEEL='abb5b1'
IVORY='fff3d4'
GOLD='f8bc4e'
RED='d65241'
BLUE='75d4de'
W,H=52,52
def chunk(tag,b):
    return pack('>I',len(b))+tag+b+pack('>I',zlib.crc32(tag+b))

def shade(c,k):
    return bytes(min(255,round(x*k)) for x in bytes.fromhex(c)).hex()

def frame(role,i,f):
    canvas=[bytearray(W*4) for _ in range(H)]
    def r(x,y,w,h,c):
        x,y=round(26+x),round(49+y)
        w=min(W,x+w)-max(0,x)
        if w<=0:return
        x=max(0,x)
        b=(bytes.fromhex(c)+b'\xff')*w
        for row in range(max(y,0),min(y+h,H)):
            canvas[row][4*x:4*(x+w)]=b
    def line(x,y,u,v,w,c):
        n=round(max(abs(x-u),abs(y-v),1))
        for j in range(n+1):
            r(x+(u-x)*j/n-w//2,y+(v-y)*j/n-w//2,w,w,c)
    skin=['e8b186','bf805c','f4ceb0','995d43','d89b6d','b97c51','f5c69b','84533d'][i]
    hair=['513729','221e20','bb8950','33262a','803f29','302a26','726c63','272224'][i]
    suit=shade(ROLES[role],1+(i%3-1)*.045)
    dark=shade(suit,.62)
    hi=shade(suit,1.18)
    armed=role in ('rapid','guard','mtf','raid')
    armor=armed and role!='guard'
    pants=suit if role in ('d','doctor','service') else '303b45'
    # Each step locks its supporting boot to the ground over the contact arc.
    move=8<=f<56
    jog=20<=f<32
    run=32<=f<44
    limp=44<=f<56
    mode=(f-56)//6 if f>=56 else -1
    t=2*pi*((f-8)%12/12 if move else (f-56)%6/6 if f>=56 else f/8)
    sit=mode in (1,4,6)
    turn=mode==10
    recoil=mode==9 and f%6 in (2,3)
    lean=3 if run else 2 if limp or jog or mode==7 else 1 if move or mode in (0,1,2) else 0
    if mode==11 or recoil: lean=-2
    bob=round(abs(sin(t))*(3 if run else 2)) if move else round(.6*sin(t))
    y=-19-bob+(5 if sit else 0)+(3 if limp or jog or mode==7 else 0)
    if mode==12:y+=round(12*((f-56)%6)/5)
    for side in (-1,1):
        p=((t/(2*pi))+(0 if side==1 else .5))%1
        span=16 if run else 12
        lift=round(max(0,-sin(2*pi*p))*(10 if run else 8 if jog else 6))
        x=round(span*(1-4*p if p<.5 else 4*p-3))
        if not move:x=side*4;lift=0
        if sit:x=10+side*3;lift=0
        if limp and side==-1:lift//=3
        knee=round(x*.5+lift*.8+1) if not sit else x
        c=pants if side>0 else shade(pants,.65)
        for w,cl in [(7,INK),(5,c)]:
            line(side*2,y+2,knee,-10-lift//2,w,cl)
            line(knee,-10-lift//2,x,-4-lift,w,cl)
        r(knee-1,-12-lift//2,4,3,'465354' if armor else shade(c,1.18))
        r(x-3,-5-lift,7,5,INK);r(x,-3-lift,6,3,INK);r(x-2,-4-lift,5,2,'465053')
    x=lean
    r(x-7,y-14,14,16,INK);r(x-6,y-14,12,15,suit)
    r(x-6,y-12,3,14,dark);r(x-4,y-15,9,3,hi)
    r(x+3,y-13,1,13,dark)
    if role in ('science','admin'):
        r(x,y-14,5,12,'b1d0d5' if role=='science' else IVORY)
        r(x+2,y-13,2,10,['8e4441','385368','265856'][i%3])
        r(x-7,y-3,8,9 if role=='science' else 5,suit)
        r(x-7,y+1,2,4,dark)
        r(x+4,y-3,3,8 if role=='science' else 5,suit)
        r(x-1,y-9,4,5,'537b82');r(x,y-7,3,2,IVORY)
    else:
        r(x-6,y-2,13,3,INK);r(x+3,y-2,3,2,STEEL)
    if armed:
        r(x-7,y-13,15,10,'252e33');r(x+2,y-11,6,2,'717d77')
        for j in (-4,0,4):r(x+j,y-7,3,5,'535d5c' if role!='raid' else '88805a')
        r(x-8,y-16,3,10,INK);r(x-8,y-19,1,5,INK)
        if armor:
            r(x-11,y-13,5,14,INK);r(x-10,y-12,4,9,dark);r(x-10,y-7,4,2,suit)
    r(x-3,y-19,6,5,shade(skin,.7))
    h=y-27
    r(x-6,h,12,12,INK);r(x-4,h+1,10,10,skin)
    r(x-5,h+2,4,8,shade(skin,.75));r(x+5,h+6,3,2,skin)
    r(x+3,h+4,3,1,hair);r(x+4,h+5,2,2,INK);r(x+4,h+9,2,1,'864e3b')
    r(x-6,h-1,12,4,hair);r(x-5,h-2,7+i%4,2,hair);r(x-6,h,4,8,hair)
    r(x-3,h-1,6,1,shade(hair,1.45));r(x-3,h+5,2,3,skin)
    if i in (0,4,5):r(x-9,h,4,5,hair);r(x-8,h+4,3,9,hair)
    if i in (1,6):r(x,h+9,6,2,hair);r(x-1,h+7,2,3,hair)
    if role=='d':
        r(x+1,y-11,6,5,'edd39c')
        for d in range(3):r(x+1+2*d,y-10,1,1+((i>>d)&1)*2,INK)
    if turn:
        r(x-5,h+1,11,8,hair);r(x-4,h+8,7,2,hair)
    if role=='guard':
        r(x-6,h-2,12,5,'283947');r(x-2,h+2,12,1,INK);r(x+3,h,2,2,GOLD)
    if role=='engineer' or armor or role=='keeper':
        cap={'engineer':GOLD,'keeper':'dfd1a6','mtf':'232c33','raid':'767145'}.get(role,'455c64')
        r(x-8,h-1,15,6,INK);r(x-6,h-3,11,7,cap);r(x-7,h-1,14,5,cap)
        r(x-4,h-3,6,1,shade(cap,1.24));r(x-8,h+3,17,2,shade(cap,.69))
        r(x-6,h+1,13,1,IVORY if role=='mtf' else shade(cap,1.2))
    if role in ('mtf','keeper','raid') or role=='science' and i%2:
        r(x-2,h+4,10,4,INK);r(x+2,h+5,5,2,GOLD if role=='raid' else BLUE)
    if armor or role in ('doctor','keeper'):
        r(x,h+8,8,4,INK if role!='doctor' else 'b1dcd3')
        if role in ('mtf','keeper'):r(x+4,h+9,5,4,'49575a');r(x+6,h+10,3,2,STEEL)
    if role in ('doctor','engineer','keeper'):
        r(-9,y-2,8,8,INK);r(-8,y-1,6,6,'97573d' if role=='engineer' else dark)
        if role=='doctor':r(-6,y,2,5,IVORY);r(-8,y+2,6,1,IVORY)
    hand=skin if not armed else '202b32'
    ax,ay=x-3,y-10
    hx,hy=x+1+round(-cos(t)*8 if move else 0),y+1
    if armed and mode not in (4,5,6):hx,hy=x+7,y-5
    if (run or jog) and not armed:
        hx=x+4-round(cos(t)*(10 if run else 8))
        hy=y-(6 if run else 4)+round(2*cos(t))
    if mode in (0,1,2,7):hx,hy=x+12+round(sin(t)*2),y-6+round(cos(t)*3)
    if mode in (3,4,13) or role in ('admin','science') and not move and mode==-1:
        hx,hy=x+8,y-5
        if mode==4:
            hy-=round(6*(1+sin(t)));hx-=round(2*(1+sin(t)))
            r(hx,hy-4,6,6,IVORY);r(hx,hy-4,6,1,'855432')
        else:
            r(hx-1,hy-7,8,10,'4e6267');r(hx,hy-6,6,8,'e4dfc7')
            for j in range(3):r(hx+1,hy-5+2*j,4,1,'86949a')
    if mode in (8,9):hx,hy=x+9,y-10
    if mode==1:
        hx,hy=x+11+round(sin(t)*2),y-6+round(cos(t))
        r(hx+3,hy+1,3,2,hand)
    if mode==7:
        hx,hy=x+12,y-4+round(2*sin(t))
        r(hx+1,hy-3,3,4,IVORY)
        r(hx+2,hy-4,1,5,RED)
    if mode==11:hx,hy=x+3,y-7
    if mode==13:
        hx,hy=x+8,y-10+round(2*sin(t))
        r(hx,hy-2,7,5,'944d3d');r(hx+3,hy-2,1,5,IVORY);r(hx+1,hy,5,1,IVORY)
    if mode==6:hx,hy=x+7,y-3+round(sin(t))
    if mode==9 and (f-56)%6>3:hy+=2
    if mode==8 and (f-56)%6>=4:hy+=3
    if mode==-1 and not move and i%2==0 and f==5:r(x+4,h+5,2,2,skin)
    if armed and mode not in (4,5,6):
        bx=hx-5;by=hy-3
        r(bx-6,by,20,4,INK);r(bx+11,by+1,6,2,INK);r(bx+2,by+3,3,5,INK)
        r(bx+2,by,9,1,'606e73');r(bx+3,by-2,5,2,INK)
        r(bx+8,by+3,4,3,hand)
    if mode==2 or role=='engineer' and mode==0:
        line(hx-1,hy+2,hx+3,hy-6,2,STEEL);r(hx+2,hy-7,5,3,STEEL)
    if role=='service' and mode not in (4,5,6):
        line(hx-2,hy-13,hx+5,-2,2,'c19c6d');r(hx,-3,10,3,'bbd6cb')
    if role=='keeper' and not move and mode not in (4,5,6):
        r(hx,hy-6,6,8,INK);r(hx+1,hy-5,4,3,BLUE)
    ex=round((hx+ax)/2)-2;ey=max(ay+5,hy-1)
    for w,c in [(6,INK),(4,suit)]:
        line(ax,ay,ex,ey,w,c);line(ex,ey,hx,hy,w,c)
    r(ax-2,ay-2,5,2,hi);r(hx-1,hy-1,4,4,hand)
    if armed or role=='doctor':
        r(ax-2,ay+1,5,3,{'rapid':BLUE,'guard':GOLD,'mtf':IVORY,'doctor':IVORY,'raid':RED}[role])
        if role=='doctor':r(ax,ay,1,5,IVORY)
    if mode==8 and (f-56)%6>=4:
        line(ax,ay+2,hx-2,hy+5,4,suit)
        r(hx-3,hy+4,4,4,hand)
    if mode==5 or mode==12:
        # Reclining / collapsing from a standing pose, rotate individual pixels.
        a=pi*.5*(1 if mode==5 else ((f-56)%6)/5)
        old=canvas;canvas=[bytearray(W*4) for _ in range(H)]
        for yy,row in enumerate(old):
            for xx in range(W):
                if row[4*xx+3]:
                    dx=xx-26;dy=yy-28
                    u=round(26+dx*cos(a)+dy*sin(a));v=round(28+dy*cos(a)-dx*sin(a)+12*sin(a))
                    if 0<=u<W and 0<=v<H:canvas[v][4*u:4*u+4]=row[4*xx:4*xx+4]
    return canvas

def bake(role):
    w,h=W*70,H*16
    data=bytearray()
    for i in range(8):
        for start in (0,70):
            frames=[frame(role,i,f) for f in range(start,start+70)]
            for y in range(H):
                data+=b'\0'+b''.join(a[y] for a in frames)
    png=b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',pack('>IIBBBBB',w,h,8,6,0,0,0))+chunk(b'IDAT',zlib.compress(data,6))+chunk(b'IEND',b'')
    (OUT/('staff_'+role+'.png')).write_bytes(png)
if __name__=='__main__':
    for role in ROLES:bake(role)
