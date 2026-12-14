"""Original chamber sketch for the Gulf, additive string/chime voices at 22.05kHz."""
import numpy as np, wave, pathlib
out=pathlib.Path(__file__).resolve().parent.parent/'assets'/'audio'
sr=22050
rng=np.random.default_rng(147)
def phrase(name,seconds,notes,air=0):
    n=int(sr*seconds)
    mix=np.zeros(n)
    for start,midi,span,power,voice in notes:
        t=np.arange(int(span*sr))/sr
        f=440*2**((midi-69)/12)
        w=t*f*np.pi*2
        if voice==0:
            a=np.sin(w)+np.sin(2.002*w)*.32+np.sin(3.01*w)*.14+np.sin(4.04*w)*.045
            a*=np.exp(-4*t/span)*(1-np.exp(-150*t))
        else:
            a=np.sin(w+np.sin(t*26)*.04)+.34*np.sin(2*w)+.13*np.sin(w*3.01)+.42*np.sin(w*1.003)
            a*=np.sin(t/span*np.pi)**1.9
        mix[(int(start*sr)+np.arange(len(t)))%n]+=a*power*np.minimum(1,(span-t)*14)
    mix+=.18*np.roll(mix,int(sr*.37))+.09*np.roll(mix,int(sr*.62))
    if air:
        a=rng.standard_normal(n)
        mix+=np.convolve(a,np.ones(24)/24,mode="same")*(.5+.4*np.sin(np.arange(n)*np.pi*12/n))*air
    with wave.open(str(out/(name+".wav")),"wb") as f:
        f.setparams((1,2,sr,0,"NONE",""))
        f.writeframes((np.tanh(mix)*29500).astype("<i2").tobytes())
for song,offset in [('harbor',0),('voyage',-5)]:
    notes=[]
    for i,chord in enumerate([(38,45,53,57),(34,41,50,53),(41,48,53,57),(36,43,50,55),(38,45,53,57),(31,38,46,53),(34,41,50,57),(36,43,48,55)]):
        for j,pitch in enumerate(chord):
            notes.append((i*4+j*.11,pitch+offset,5,.135 if j<2 else .068,1))
        for j,idx in enumerate([0,1,2,3,1,2]):
            notes.append((i*4+j*.5,chord[idx]+12+offset,2.75,.13,0))
        for j,note in enumerate([[69,72,74],[77,76,74],[72,69,65],[67,69,72],[74,69,72],[70,67,65],[62,65,69],[67,64,62]][i]):
            notes.append((i*4+[.45,1.93,2.52][j],note+offset,2.4,.13,0 if j==1 else 1))
    phrase(song,32,notes,.029 if offset else .01)
for name,scale,beat in [('tap',[76,81],.045),('turn',[50,57,62],.133),('walk',[48,45,43],.082),('city',[62,69,74,77],.145),('learn',[69,76,81],.2),('win',[50,57,62,69,74,77,81],.24),('loss',[62,60,57,53,50],.32)]:
    phrase(name,beat*(len(scale)+5),[(i*beat,p,beat*5,.25,0) for i,p in enumerate(scale)])
