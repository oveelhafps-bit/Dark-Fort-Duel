## Músicas do jogo a partir do que o ACE-Step gerou (C:/FerramentasIA): acha onde a música volta a se parecer com
## o começo, emenda uma ponta na outra e acerta o volume.
## Rodar com o Python do Kokoro: python testes/faz_musica.py C:/FerramentasIA/saida som
import sys, numpy as np, soundfile as sf
R=32000
def reduz(a,r):
    n=int(len(a)*R/r); F=np.fft.rfft(a,axis=0)[:n//2+1]; return np.fft.irfft(F,n,axis=0)*n/len(a)
def traços(m,passo=R//10):
    j=4096; w=np.hanning(j); q=[]
    faixas=np.unique(np.geomspace(4,1500,40).astype(int))
    for i in range(0,len(m)-j,passo):
        s=np.abs(np.fft.rfft(m[i:i+j]*w)); q.append([np.log1p(s[x:y].mean()*10) for x,y in zip(faixas,faixas[1:])])
    q=np.array(q); return (q-q.mean(0))/(q.std(0)+1e-6)
def faz(ent,sai,ini,fim,menor,alvo,x=2.0):
    a,r=sf.read(ent); a=reduz(a,r); m=a.mean(1); T=traços(m)
    # Volume mais parelho: o baixo sobe e o alto desce, devagar
    z=np.cumsum(np.concatenate([[0],m**2])); q=np.arange(len(m)); A=np.maximum(q-R*3//2,0); B=np.minimum(q+R*3//2,len(m)); e=np.sqrt((z[B]-z[A])/(B-A))+1e-3
    a=a*np.clip((alvo/e)**.6,.4,2.5)[:,None]
    melhor=(-9,)
    for i in range(int(ini*10),int((fim-menor-3)*10)):
        for k in range(i+int(menor*10),int((fim-3)*10)):
            c=(T[i:i+30]*T[k:k+30]).mean()
            if c>melhor[0]: melhor=(c,i,k)
    c,i,k=melhor; i*=R//10; k*=R//10; n=int(x*R)
    # Ajuste fino: as ondas das duas pontas encontram a mesma fase
    p=m[i:i+n]; s=range(-R//20,R//20,8); d=max(s,key=lambda v:float((p*m[k+v:k+v+n]).sum())); k+=d
    l=a[i:k].copy(); t=np.linspace(0,np.pi/2,n)[:,None]
    l[:n]=a[i:i+n]*np.sin(t)+a[k:k+n]*np.cos(t)
    l*=alvo/np.sqrt((l**2).mean()); l=np.tanh(l/.9)*.9
    sf.write(sai,l,R,subtype='PCM_16'); print(sai,'parecença %.2f'%c,'de %.1f a %.1f s = %.1f s'%(i/R,k/R,len(l)/R),'pico %.2f'%abs(l).max(),'degrau na emenda %.4f (normal %.4f)'%(abs(l[0]-l[-1]).max(),np.abs(np.diff(l,axis=0)).max()))
E,S=sys.argv[1:3]
faz(E+'/musica_batalha.wav',S+'/musica_batalha.wav',2,57,34,.13)
faz(E+'/musica_menu.wav',S+'/musica_menu.wav',1,41,24,.09)
