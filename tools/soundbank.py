"""Regenerate the original synthesized audio bank. Python stdlib and libespeak-ng."""
import math, random, wave, array, ctypes as C
from pathlib import Path
random.seed(431)
out=Path(__file__).resolve().parents[1]/'audio'
sr=22050
tau=math.tau
def write(name,samples):
    p=out/(name+'.wav')
    p.parent.mkdir(parents=True,exist_ok=True)
    with wave.open(str(p),'wb') as f:
        f.setparams((1,2,sr,0,'NONE','NONE'))
        f.writeframes(array.array('h',(int(31000*max(-1,min(1,v))) for v in samples)).tobytes())
def tone(freq,t): return math.sin(freq*t*tau)
def noise(): return random.uniform(-1,1)
def synth(name,seconds,fn):
    write(name,(fn(i/sr) for i in range(int(seconds*sr))))
for name,f in [('click',890),('ready',540),('error',165),('income',1160)]:
    synth('ui/'+name,.28,lambda t: .37*math.exp(-13*t)*(tone(f,t)+.7*tone(f*1.5,max(0,t-.072))))
for name,f,l in [('fire',190,.38),('boom',63,1.3),('build',320,.6)]:
    buf=[]
    low=0
    for i in range(int(sr*l)):
        t=i/sr
        low=.86*low+.14*noise()
        buf.append((low*2.7+.53*tone(f/(1+3*t),t)+.24*noise()*math.exp(-12*t))*math.exp(-5*t/l))
    write('effects/'+name,buf)
synth('effects/engine',2,lambda t:.15*tone(48,t)+.09*tone(96+tone(2,t)*.3,t)+.04*noise())
wind=[]
low=0
for i in range(sr*12):
    low=low*.983+.017*noise()
    wind.append(low*(.72+.35*tone(1/6,i/sr)))
write('effects/wind',wind)
def score(t):
    # 16 bars of muted bass pulses, suspended fifths, and syncopated bells
    beat=t*2
    root=[55,55,43.654,48.999,55,65.406,43.654,48.999][int(beat/8)]
    b=beat%8
    u=b%1
    v=b%.5
    pad=(tone(root*2,b/2)+tone(root*3.003,b/2)+.55*tone(root*4.01,b/2))*math.sin(math.pi*b/8)*.081
    bass=.21*tone(root,v/2)*math.exp(-v*5)*min(1,v*40)
    bell=.077*tone(root*[8,6,9,12,8,6,4,6][int(b)],u/2)*math.exp(-u*4)
    kick=.32*tone(44+54*math.exp(-u*10),u/2)*math.exp(-u*8) if int(b)%2==0 else .07*noise()*math.exp(-u*10)
    return pad+bass+bell+kick+.038*noise()*math.exp(-v*18)
synth('music/horizon',32,score)
lib=C.CDLL('libespeak-ng.so.1')
sr=lib.espeak_Initialize(2,0,None,0)
lib.espeak_SetVoiceByName(b'en-us')
lib.espeak_SetParameter(1,182,0)
pcm=[]
@C.CFUNCTYPE(C.c_int,C.POINTER(C.c_short),C.c_int,C.c_void_p)
def grab(wav,n,events):
    if wav: pcm.extend(wav[:n])
    return 0
lib.espeak_SetSynthCallback(grab)
for name,line in {'select':'Standing by.','move':'On our way.','attack':'Engaging.','warning':'Base under attack.','online':'Construction complete.','low':'Power critical.','win':'Sector secured.','loss':'Command lost.'}.items():
    pcm.clear()
    text=line.encode()
    lib.espeak_Synth(text,len(text)+1,0,1,0,1,None,None)
    write('voices/'+name,(math.tanh(s/10300)*.62+noise()*.012 for s in pcm))

# Distinct faction scores and radio voices
for faction,roots,melody in [
    ('iron',[41,41,49,46],[2,3,4,2,6,3,4,2]),
    ('dust',[65,73,55,49],[6,8,9,12,8,6,10,9])]:
    def anthem(t):
        root=roots[int(t/4)]
        b=t*2
        u=b%1
        note=melody[int(b)%8]*root
        return (.11*tone(root*2,t)+.07*tone(root*3,t))*math.sin(math.pi*(t%4)/4)+(.24*tone(note,u/2)+.08*tone(note*1.5,u/2))*math.exp(-u*5)+.22*tone(root,u/2)*math.exp(-u*3)+noise()*.08*math.exp(-u*12)
    synth('music/'+faction,16,anthem)
    lib.espeak_SetVoiceByName(b'en-gb' if faction=='iron' else b'en-us+f3')
    lib.espeak_SetParameter(3,28 if faction=='iron' else 58,0)
    lib.espeak_SetParameter(1,151 if faction=='iron' else 193,0)
    for name,line in {'select':'Standing by.','move':'On our way.','attack':'Engaging.','warning':'Base under attack.','online':'Construction complete.','low':'Power critical.','win':'Sector secured.','loss':'Command lost.'}.items():
        pcm.clear()
        text=line.encode()
        lib.espeak_Synth(text,len(text)+1,0,1,0,1,None,None)
        write('voices/'+faction+'_'+name,(math.tanh(s/10300)*.62+noise()*.012 for s in pcm))
