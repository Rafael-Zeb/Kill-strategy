"""Small original chiptune/post-punk riffs and UI samples, no dependencies."""
from array import array
from math import sin, pi, exp, tanh
from random import Random
import wave
rate=22050
noise=Random(76)
def sample(name,values):
    with wave.open('assets/'+name+'.wav','wb') as out:
        out.setparams((1,2,rate,0,'NONE',''))
        out.writeframes(array('h',(int(31000*tanh(x)) for x in values)).tobytes())

def compose(side):
    beat=60/(144 if side==0 else 116)
    notes=[40,40,43,38,40,40,47,45,40,40,43,38,45,43,38,38] if not side else [35,35,35,36,35,35,39,38,35,35,35,36,42,38,36,36]
    for i in range(round(64*beat*rate)):
        t=i/rate
        b=t/beat
        step=int(2*b)
        pos=t%(beat/2)
        pitch=notes[(step//2)%16]
        f=440*2**((pitch-69)/12)*2*pi
        tail=min(1,(beat/2-pos)*100)*min(1,pos*280)
        v=.36*sin(pos*f)*tail*exp(-pos*5)
        if step%8 in ([0,1,3,4,6] if not side else [0,2,3,6]):
            v+=.19*tanh(3*(sin(pos*f*2)+.55*sin(pos*f*3)+.21*sin(pos*f*4.01)))*exp(-pos*9)*tail
        if step%8 in (0,3,4) and step%16!=11:
            v+=.83*sin(2*pi*(53*pos-3*exp(-pos*45)))*exp(-pos*22)
        n=noise.uniform(-1,1)
        if step%4==2:
            v+=(.51*n+.34*sin(pos*1140))*exp(-pos*19)
        v+=n*(.23 if step%2 else .12)*exp(-pos*67)
        if 32<=b<60 and step%4 in (0,3):
            v+=.084*sin(pos*f*(6 if step%4 else 8))*tail
        yield v*min(1,t*20,(beat*64-t)*15)

for side in range(2): sample('district'+str(side),compose(side))
for name,hz,bend,dur in [('click',680,-200,.07),('shot',190,-110,.12),('ready',650,480,.31),('alarm',430,-200,.46)]:
    sample(name,((sin(2*pi*((hz+bend*i/(rate*dur))*i/rate))+.32*noise.uniform(-1,1)*(name=='shot'))*exp(-5*i/(rate*dur)) for i in range(int(rate*dur))))
