## Logotipo do menu, tela de carregamento e ícones, a partir do emblema do dono do jogo (testes/marca/emblema.jpg).
## Rodar: python testes/faz_marca.py testes/marca arte
import sys; sys.path.insert(0,'C:/JogoArena/ia_local/recorte/py')
from PIL import Image, ImageDraw, ImageFilter
import numpy as np
p,out=sys.argv[1],sys.argv[2]
im=Image.open(p+'/emblema.jpg').convert('RGB'); a=np.asarray(im).astype(float)
# O fundo é liso e o desenho tem contorno preto: pinta de fora para dentro até bater no contorno
perto=np.abs(np.asarray(im.filter(ImageFilter.GaussianBlur(1.5))).astype(float)-a[4:40,4:40].reshape(-1,3).mean(0)).max(2)<11
q=Image.new('L',(im.width+2,im.height+2),255); q.paste(Image.fromarray(perto.astype('uint8')*255),(1,1)); ImageDraw.floodfill(q,(0,0),128)
m=Image.fromarray((np.asarray(q)[1:-1,1:-1]!=128).astype('uint8')*255).filter(ImageFilter.MinFilter(3)).filter(ImageFilter.MaxFilter(3))
# Só o pedaço do meio: migalha solta do fundo sai
q=m.convert('L').copy(); ImageDraw.floodfill(q,(im.width//2,im.height//2+300),77) if m.getpixel((im.width//2,im.height//2+300)) else None
m=Image.fromarray((np.asarray(q)==77).astype('uint8')*255).filter(ImageFilter.GaussianBlur(1.2))
L=im.convert('RGBA'); L.putalpha(m); caixa=m.point(lambda v:255*(v>20)).getbbox(); print('caixa',caixa)
L=L.crop(caixa)
# Folga em cima e dos lados para as faíscas
g=int(L.height*.03); T=Image.new('RGBA',(L.width+2*g,L.height+2*g),(0,0,0,0)); T.paste(L,(g,g)); L=T
def lado(alto): return L.resize((round(L.width*alto/L.height),alto),1)
lado(704).save(out+'/menu/logo.png'); print('logo',lado(704).size)
# Ícone: o emblema inteiro, quase encostando na borda, no fundo da própria arte
x0,y0,x1,y1=caixa; s=max(x1-x0,y1-y0)*1.05; cx,cy=(x0+x1)/2,(y0+y1)/2
I=im.crop([round(v) for v in (cx-s/2,cy-s/2,cx+s/2,cy+s/2)])
def icone(n): return I.resize((n,n),1).filter(ImageFilter.UnsharpMask(1.2,70,2))
icone(512).save(out+'/marca/icone_512.png'); icone(192).save(out+'/marca/icone_192.png')
Image.new('RGB',(432,432),(31,30,26)).save(out+'/marca/android_fundo.png')
F=Image.new('RGBA',(432,432),(0,0,0,0)); e=lado(300); F.paste(e,((432-e.width)//2,66)); F.save(out+'/marca/android_frente.png')
C=Image.new('RGB',(1280,720),(13,12,18)); e=lado(560); C.paste(e,((1280-e.width)//2,80),e); C.save(out+'/marca/carregando.png')
W=Image.new('RGB',(1500,740),(90,60,110)); W.paste(lado(704),(0,18),lado(704)); W.paste(icone(512),(790,20)); x=790
for n in (180,120,80,60): W.paste(I.resize((n,n),1),(x,550)); x+=n+16
W.save(sys.argv[3] if len(sys.argv)>3 else p+'/previa.png')
