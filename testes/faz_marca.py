import sys; sys.path.insert(0,'C:/JogoArena/ia_local/recorte/py')
from PIL import Image, ImageDraw, ImageFilter
import numpy as np
p,out=sys.argv[1],sys.argv[2]
def recorta(im,lim):
    """Fundo preto vira transparente; miolo escuro do desenho continua cheio."""
    a=np.asarray(im).astype(float); m=a.max(2)
    b=Image.fromarray((m>lim).astype('uint8')*255).filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.MinFilter(5))
    q=Image.new('L',(im.width+2,im.height+2),0); q.paste(b,(1,1)); ImageDraw.floodfill(q,(0,0),128)
    solido=(np.asarray(q)[1:-1,1:-1]!=128).astype('uint8')*255
    s=np.asarray(Image.fromarray(solido).filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(1.2))).astype(float)/255
    al=np.maximum(s,np.clip((m-6)/150,0,1))
    cor=np.clip(a/np.maximum(np.maximum(al,m/255),.02)[...,None],0,255)
    cor=np.where(s[...,None]>.98,a,cor)
    return Image.fromarray(np.dstack([cor,al*255]).astype('uint8'),'RGBA')
# logo: a linha de baixo vai para o meio
im=Image.open(p+'/logo_pintado.png').convert('RGB'); a=np.asarray(im).copy(); b=a.copy()
for y in range(438,768):
    k=min((y-438)/34,1); k=k*k*(3-2*k); b[y]=np.roll(a[y],-int(round(46*k)),0)
L=recorta(Image.fromarray(b),26).crop((190,14,960,718))
L.save(out+'/menu/logo.png'); print('logo',L.size)
# ícone
def icone(lado,fundo=True,frente=True,esc=1.0):
    T=1024; yy,xx=np.mgrid[0:T,0:T]/T
    f=Image.new('RGBA',(T,T),(0,0,0,0))
    if fundo:
        d=np.hypot(xx-.5,yy-.36)
        c=np.dstack([np.interp(d,[0,.30,.48,.72],v) for v in ((255,255,150,14),(170,112,22,12),(50,18,14,30))])
        # raios de luz saindo de trás da coroa
        ang=np.arctan2(yy-.40,xx-.5); r=(np.sin(ang*9+1)*.5+.5)**3*np.clip(d*2.2,0,1)*np.clip(1.15-d*1.6,0,1)
        c=c+r[...,None]*np.array([95,42,8]); v=np.clip(1.25-np.hypot(xx-.5,yy-.5)*1.05,0,1)[...,None]; c=c*v
        f=Image.fromarray(np.clip(c,0,255).astype('uint8')).convert('RGBA')
        g=np.random.default_rng(4); dr=ImageDraw.Draw(f)
        for _ in range(26):
            x,y,s=g.random()*T,g.random()*T,2+g.random()*4; dr.ellipse((x-s,y-s,x+s,y+s),fill=(255,int(140+80*g.random()),50,255))
    if frente:
        S=recorta(Image.open(p+'/caveira_pintada.png').convert('RGB'),22); S=S.crop(S.getbbox()); al=S.getchannel('A')
        rgb=np.asarray(S.convert('RGB')).astype(float); rgb=np.clip((rgb-20)*1.22+14,0,255)
        S=Image.merge('RGBA',(*Image.fromarray(rgb.astype('uint8')).split(),al))
        h=int(1180*esc); w=int(S.width*h/S.height); S=S.resize((w,h),3); al=S.getchannel('A')
        x=(T-w)//2; y=int(18 if esc==1 else (T-h)//2)
        so=Image.new('RGBA',(T,T),(0,0,0,0)); m=Image.new('L',(T,T),0); m.paste(al,(x,y))
        for r,cor,fo in ((26,(8,4,10),1.6),(9,(8,4,10),2.2)):
            mm=m.filter(ImageFilter.GaussianBlur(r)).point(lambda v:min(255,int(v*fo*.9))); so.paste(cor+(255,),(0,0),mm); f=Image.alpha_composite(f,so) if fundo else f
        k=Image.new('RGBA',(T,T),(0,0,0,0)); k.paste(S,(x,y)); f=Image.alpha_composite(f,k)
        # olhos acesos
        ol=np.asarray(k).astype(float); q=((ol[...,0]>215)&(ol[...,2]<70)&(yy>.45)).astype('uint8')*255
        q=Image.fromarray(q).filter(ImageFilter.GaussianBlur(26)); base=np.asarray(f).astype(float); base[...,:3]+=np.asarray(q)[...,None]/255*np.array([190,60,5]); f=Image.fromarray(np.clip(base,0,255).astype('uint8'),'RGBA')
    f=f.resize((lado,lado),1)
    return f.convert('RGB') if fundo else f
icone(512).save(out+'/marca/icone_512.png'); icone(192).save(out+'/marca/icone_192.png')
icone(432,True,False).save(out+'/marca/android_fundo.png'); icone(432,False,True,.72).save(out+'/marca/android_frente.png')
# tela de carregamento: o logotipo no escuro
C=Image.new('RGB',(1280,720),(13,12,18)); C.paste(L.resize((547,500),1),(366,100),L.resize((547,500),1)); C.save(out+'/marca/carregando.png')
W=Image.new('RGB',(1500,740),(60,66,80)); W.paste(L,(0,18),L); I=icone(512); W.paste(I,(790,20))
x=790
for s in (180,120,80,48): W.paste(I.resize((s,s),1),(x,550)); x+=s+16
W.save(p+'/previa.png')
