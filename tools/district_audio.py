"""Original 22 kHz cues, formant crowd and tempo-matched stems. Run in project root."""
from array import array
from math import sin, pi, exp, tanh, floor
import random, wave
rng=random.Random(926)
rate=22050
tau=pi*2

def write(name,duration,fn):
    with wave.open('assets/'+name+'.wav','wb') as f:
        f.setparams((1,2,rate,0,'NONE',''))
        f.writeframes(array('h',(int(tanh(fn(i/rate))*28500) for i in range(round(duration*rate)))).tobytes())

def chant(t):
    # A crowd syllable with two moving vowel formants.
    out=0
    for j in range(4):
        dt=t-j*.027
        if not 0<dt<.41: continue
        f=129+14*j
        p=tau*(f*dt+42*dt*dt-104*dt**3)
        v=sum(sin(p*h+j)*a for h,a in [(1,.28),(2,.32),(3,.23),(4,.17),(5,.41),(8,.18),(11,.14)])
        out+=(v*.34+rng.uniform(-.11,.11))*min(1,dt*22)*sin(pi*dt/.41)**.6
    return out
write('yell',.51,chant)
for name,f in [('smack',147),('heavy',84)]:
    def thud(t):
        grit=rng.uniform(-1,1)*exp(-t*48)
        return (.96*sin(tau*(f*t-1.6*exp(-t*47)))*exp(-t*19)+grit)*min(t*600,1)
    write(name,.33,thud)
for name,steps in [('claim',[0,7,12,16]),('lost',[7,3,0,-5])]:
    def stinger(t):
        out=0
        for i,k in enumerate(steps):
            z=t-i*.086
            if z>=0:
                p=tau*330*2**(k/12)*z
                out+=(sin(p)+.23*sin(p*2.013))*min(z*180,1)*exp(-z*8)
        return out
    write(name,.95,stinger)
for side,bpm in enumerate([144,116]):
    beat=60/bpm
    notes=([40,40,43,38,40,40,47,45,40,40,43,38,45,43,38,38] if not side else [35,35,35,36,35,35,39,38,35,35,35,36,42,38,36,36])
    def synth(t):
        b=t/beat
        step=int(4*b)
        pos=(b*4-step)*beat*.25
        k=notes[int(b)%16]+[12,19,24,19,12,24,19,31][step%8]
        f=440*2**((k-69)/12)
        a=tau*pos*f
        return (.75*sin(a)+.21*sin(a*2.005)+.3*sin(a*.997))*exp(-pos*19)*min(1,pos*325,(beat*.25-pos)*160)
    write('district_layer'+str(side),beat*16,synth)
