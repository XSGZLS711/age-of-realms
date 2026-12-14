"""Four original short looping environments. Integer-period noise and short asymmetric envelopes."""
from pathlib import Path
import numpy as np
import wave
root=Path(__file__).resolve().parent.parent/'assets'/'audio'
rate=16000
duration=9
n=rate*duration
t=np.arange(n)/rate
rng=np.random.default_rng(12292)
def noise(low,high):
    freq=np.fft.rfftfreq(n,1/rate)
    spectrum=np.fft.rfft(rng.standard_normal(n))
    out=np.fft.irfft(spectrum*np.exp(-(freq/high)**2)*(1-np.exp(-(freq/low)**2)))
    return out/out.std()
def ring(start,span,pitch,sweep=0,decay=0):
    u=np.mod(t-start,duration)
    window=np.sin(np.minimum(1,u/span)*np.pi)**2
    return np.sin(2*np.pi*(u*pitch+u*u*sweep/2))*window*np.exp(-decay*u)
def save(key,y):
    data=np.tanh(y*.125)
    with wave.open(str(root/(key+'.wav')),'wb') as f:
        f.setparams((1,2,rate,0,'NONE',''))
        f.writeframes(np.round(data*30000).astype('<i2').tobytes())
swell=(.5-.5*np.cos(t*2*np.pi*2/duration))**1.5
save('surf',noise(64,610)*(.46+.51*swell)+noise(400,4100)*(.13+.49*np.roll(swell,9100)))
river=.4*noise(180,1760)+.21*noise(1200,5400)
for i in range(63):
    river+=.27*ring(rng.uniform(0,9),rng.uniform(.05,.18),rng.uniform(440,1500),rng.uniform(500,2300))
save('brook',river)
forest=noise(100,730)*(.22+swell*.23)+noise(900,3300)*(.09+swell*.07)
for start in [1.33,1.6,4.32,5.1,7.15]:
    f=rng.uniform(1580,2400)
    forest+=.37*ring(start,.21,f,2850)+.16*ring(start+.22,.104,f+310,-1600)
save('grove',forest)
market=.32*noise(92,490)+.12*noise(320,1600)
for i in range(28):
    start=rng.uniform(0,9)
    f=rng.uniform(105,245)
    for k in (1,2,3): market+=.18/k*ring(start,.45,f*k,rng.uniform(-68,62))
for i in [1,1.4,1.78,6.1,6.34]:
    market+=.57*ring(i,.14,258,-970,7)+.25*ring(i,.17,980,-1300,6)
save('square',market)
