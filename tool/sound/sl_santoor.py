"""(28-12-2026 – his pick: "santoor sound mast aahe") the app's own sounds after IN, after OUT and on a birthday, made here (Karplus-Strong plucks) – nobody's recording."""
import numpy as np, subprocess
R=44100; rng=np.random.default_rng(5)
def T(d): return np.arange(int(R*d))/R
def bell(f,d=1.3,g=1):
    t=T(d); return g*sum(a*np.sin(6.2832*f*m*t)*np.exp(-t*k) for m,a,k in((1,1,4),(2,.45,6),(2.76,.28,9),(5.4,.12,15)))*(1-np.exp(-t*900))
def pluck(f,d=1.4,g=1):
    n=int(R/f); b=rng.uniform(-1,1,n); b=np.convolve(b,np.ones(4)/4,'same'); N=int(R*d); o=np.empty(N); 
    for i in range(N):
        j=i%n; o[i]=b[j]; b[j]=.498*(b[j]+b[(j+1)%n])
    return g*o*1.6
def horn(f,d=.55,g=1):
    t=T(d); e=np.minimum(1,t/.035)*np.minimum(1,(d-t)/.18); return g*e*sum(np.sin(6.2832*f*k*t+.12*np.sin(35*t))/k**1.35*(1-np.exp(-t*(60/k))) for k in range(1,9))*.6
def drum(f=70,d=.6,g=1):
    t=T(d); return g*np.sin(6.2832*(f*t+55/14*(1-np.exp(-14*t))/1))*np.exp(-t*7)
def mix(l,d):
    o=np.zeros(int(R*d))
    for at,x in l: i=int(at*R); x=x[:len(o)-i]; o[i:i+len(x)]+=x
    r=o.copy()
    for dl,g in((.031,.22),(.047,.17),(.083,.12),(.127,.08)): k=int(dl*R); r[k:]+=g*o[:-k]
    r*=np.minimum(1,(len(r)-np.arange(len(r)))/(R*.15)); return .8*r/np.abs(r).max()
C,E,Gn,A,C2,E2=1046.5,1318.5,1568,1760,2093,2637
S={'1_Ghanti':(mix([(0,bell(C)),(.11,bell(E)),(.22,bell(Gn)),(.36,bell(C2,g=1.15))],1.8),mix([(0,bell(Gn/2*1.0)),(.2,bell(E/2)),(.42,bell(C/2,1.6))],2.1)),
'2_Sinha':(mix([(0,drum(g=1.1)),(.06,horn(261.6,.2)),(.24,horn(392,.22)),(.44,horn(523.2,.75)),(.44,horn(659.3,.75,.6)),(.44,drum(g=.9)),(.5,bell(2093,g=.35))],1.7),mix([(0,horn(523.2,.3,.8)),(.28,horn(392,.3,.8)),(.56,horn(329.6,.9,.9)),(.56,horn(261.6,.9,.7)),(.56,drum(60,.8,.7))],1.9)),
'3_Santoor':(mix([(i*.085,pluck(f)) for i,f in enumerate((523.2,587.3,659.3,784,880))]+[(.45,pluck(1046.5,g=1.3)),(.45,pluck(523.2)),(.46,bell(2093,g=.25))],2.0),mix([(i*.17,pluck(f,1.6,.9)) for i,f in enumerate((1046.5,784,659.3))]+[(.54,pluck(523.2,1.8,1.1)),(.54,pluck(261.6,1.8,1))],2.4))}
import wave
for nm,x in (('in',S['3_Santoor'][0]),('out',S['3_Santoor'][1])):
    with wave.open('/tmp/t.wav','wb') as w: w.setparams((1,2,R,0,'NONE','')); w.writeframes((x*32000).astype('<i2').tobytes())
    subprocess.run(['ffmpeg','-y','-v','error','-i','/tmp/t.wav','-c:a','libmp3lame','-b:a','128k',f'assets/sound/{nm}.mp3'],check=True)
b=mix([(0,pluck(523.2)),(0,pluck(659.3)),(.18,pluck(784)),(.34,pluck(1046.5,g=1.2)),(.52,pluck(880)),(.68,pluck(1046.5)),(.84,pluck(1318.5,1.8,1.3)),(.84,bell(2093,g=.3)),(.84,pluck(523.2,1.8))],2.8)
with wave.open('/tmp/t.wav','wb') as w: w.setparams((1,2,R,0,'NONE','')); w.writeframes((b*32000).astype('<i2').tobytes())
subprocess.run(['ffmpeg','-y','-v','error','-i','/tmp/t.wav','-c:a','libmp3lame','-b:a','128k','assets/sound/bday.mp3'],check=True)
