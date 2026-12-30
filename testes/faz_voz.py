## Narrador: falas do Kokoro (Apache-2.0), mais graves e com o eco de um salão de pedra.
## Rodar com o Python do Kokoro: python testes/faz_voz.py som
import sys, warnings, numpy as np, soundfile as sf
warnings.filterwarnings('ignore')
from kokoro import KPipeline
FALAS={
 'escudeiro':'O Escudeiro desafia você!','monge':'O Monge Cego se aproxima.','barao':'O Barão Negro chegou!',
 'irmas':'As Irmãs do Poço despertaram.','carrasco':'O Carrasco veio buscar você.','rainha':'A Rainha Pálida chegou. Sinta o frio.',
 'bispo':'O Bispo de Ferro marcha contra você.','senhor':'O Senhor dos Cães soltou a matilha.','viuva':'A Viúva Cinzenta veio cobrar os mortos.',
 'afogado':'O Rei Afogado saiu das águas.','comeca':'Defenda a chama do castelo!','perigo':'A chama está se apagando!',
 'vitoria':'Vitória! O campo é seu.','derrota':'O seu castelo caiu.'}
p=KPipeline(lang_code='p',repo_id='hexgrad/Kokoro-82M',device='cpu'); R=24000; g=np.random.default_rng(3)
n=int(R*1.5); q=np.arange(n)/R; ir=g.standard_normal(n)*np.exp(-q*4.2); ir=np.convolve(ir,np.ones(5)/5,'same'); ir[:int(.018*R)]=0; ir/=np.sqrt((ir**2).sum())
for k,f in FALAS.items():
    a=[]; fo=''
    for r in p(f,voice='pm_alex',speed=.98): a.append(np.asarray(r.audio)); fo+=r.phonemes
    a=np.concatenate(a); v=np.abs(a)>.012; a=a[max(np.argmax(v)-400,0):len(a)-np.argmax(v[::-1])+1500]
    a=np.interp(np.arange(0,len(a),.87),np.arange(len(a)),a)   # mais grave e mais lento
    N=len(a)+int(R*.9); m=np.fft.irfft(np.fft.rfft(a,2*N)*np.fft.rfft(ir,2*N),2*N)[:N]
    s=np.zeros(N); s[:len(a)]=a; s=s+.20*m; s[-R//3:]*=np.linspace(1,0,R//3)
    s*=.15/np.sqrt((s[np.abs(s)>.01]**2).mean()); s=np.tanh(s*1.3)/1.3; s*=.89/max(abs(s).max(),.89)
    sf.write(sys.argv[1]+'/voz_%s.wav'%k,s,R,subtype='PCM_16'); print(k,'%.1f s'%(N/R),'pico %.2f'%abs(s).max(),fo)
