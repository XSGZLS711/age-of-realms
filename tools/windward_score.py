"""Render the original 24-bar cue and synchronized stems with NumPy + sndfile-convert."""
import subprocess
import tempfile
import wave
from pathlib import Path

import numpy as np

RATE = 24000
BEAT = .75
LENGTH = int(RATE * BEAT * 96)
RNG = np.random.default_rng(7426)
OUT = Path(__file__).resolve().parents[1] / 'assets/audio'
TAU = np.pi * 2
# D Dorian, with a borrowed B flat near the cadence. Voices are written low to high.
CHORDS = [(38,45,53,57,64), (36,43,52,55,62), (41,48,57,60,67),
          (31,43,50,59,64), (33,40,55,60,64), (34,41,53,57,62),
          (36,43,55,62,65), (38,45,53,60,65)]
FORM = [0,1,2,3,0,5,6,0, 2,1,3,4,5,2,6,4, 0,2,1,3,5,6,4,0]
# Melody events carry beat number, scale pitch in MIDI notation and the held length.
LINES = [
    [(1.5,69,.44),(2,72,.94),(3,74,1.83)],[(1,76,.78),(2,72,1.28)],
    [(.5,69,.93),(1.5,67,.4),(2,65,1.72)],[(0,67,2.4)],
    [(.5,62,1.3),(2,65,.82),(3,69,1.7)],[(1,70,.45),(1.5,69,.45),(2,65,1.8)],
    [(0,67,.85),(1,64,1.42),(2.5,60,.46),(3,64,.72)],[(0,62,2.6)],
    [],[(1,67,.72),(2,72,.92),(3,76,1.82)],[(1,74,.94),(2,71,.46),(2.5,69,.46),(3,67,.85)],
    [(0,69,2.15)],[(0,70,.85),(1,74,1.41),(2.5,77,.41),(3,74,.76)],
    [(0,72,1.3),(1.5,69,1.32)],[(1,65,.41),(1.5,67,.47),(2,72,1.2)],[(0,69,2.6)],
    [(.5,69,.42),(1,72,.88),(2,74,1.81)],[(0,77,1.5),(1.5,76,.4),(2,72,1.5)],
    [(0,67,.86),(1,64,.96),(2,67,1.32)],[(0,71,1.35),(1.5,69,.43),(2,67,1.78)],
    [(0,65,1.41),(1.5,62,.46),(2,65,1.33)],[(0,67,.95),(1,72,1.72)],
    [(0,69,.91),(1,67,.44),(1.5,64,1.27),(3,60,.76)],[(0,62,2.85)]
]


def note(track, voice, beat, midi, duration, level, pan=0.0):
    length = duration * BEAT
    t = np.arange(round(RATE * length)) / RATE
    f = 440 * 2 ** ((midi - 69) / 12)
    x = TAU * f * t
    if voice == 'bow':
        sig = np.zeros(t.size)
        for offset in (-.003, .003, 0):
            phase = x*(1+offset) + .16*np.sin(TAU*RNG.uniform(4,5.1)*t) + RNG.uniform(0, TAU)
            sig += (np.sin(phase)+.33*np.sin(phase*2)+.18*np.sin(phase*3)+.08*np.sin(phase*4))/2
        sig *= np.sin(np.pi*t/length)**1.18
    elif voice == 'pipe':
        ph = x + .9*np.exp(-t*38) + .23*np.sin(TAU*4.85*t)*np.minimum(1,t*2.2)
        air = np.convolve(RNG.normal(size=t.size),np.hanning(13)/6,mode='same')
        sig = np.sin(ph)+.14*np.sin(ph*2)+.066*np.sin(ph*3)+.043*air
        sig *= (1-np.exp(-24*t)) * (1+.036*np.sin(30*t)) * np.minimum(1,(length-t)/.13)
    elif voice == 'drum':
        sig = np.sin(x-3.6*np.exp(-32*t))*np.exp(-12*t)
        sig += .062*RNG.normal(size=t.size)*np.exp(-84*t)
    elif voice == 'glass':
        sig = np.sin(x)+.23*np.sin(2.006*x)+.116*np.sin(3.92*x)*np.exp(-5*t)
        sig *= np.exp(-2.25*t)
    else:
        sig = np.sin(x)+.36*np.sin(2.002*x)*np.exp(-3*t)+.21*np.sin(3.003*x)*np.exp(-5*t)
        sig += .13*np.sin(4.019*x)*np.exp(-7*t)+.024*RNG.normal(size=t.size)*np.exp(-70*t)
        sig *= np.exp(-t*(1.72+f*.00185))
    sig *= np.minimum(1,t*220)*np.minimum(1,(length-t)*34)*level
    start = round(beat * BEAT * RATE)
    # Carry tails and the reverberation of the last bar into the repeat.
    track[(start+np.arange(len(t))) % len(track)] += sig[:,None]*np.sqrt([1-pan,1+pan])


def encode(key, track, peak):
    wet = track.copy()
    for i,delay in enumerate([.047,.079,.119,.168,.252,.373,.48,.587,.748,.976]):
        wet += (.142*.84**i)*np.roll(track[:,::-1] if i%2 else track,round(RATE*delay),axis=0)
    wet *= peak / np.max(np.abs(wet))
    if len(track)<LENGTH:
        wet[:120] *= np.linspace(0,1,120)[:,None]
        wet[-2400:] *= np.linspace(1,0,2400)[:,None]
    with tempfile.TemporaryDirectory() as tmp:
        src = Path(tmp) / (key+'.wav')
        with wave.open(str(src),'wb') as wav:
            wav.setparams((2,2,RATE,0,'NONE','NONE'))
            wav.writeframes(np.round(wet*32767).astype('<i2').tobytes())
        subprocess.run(['sndfile-convert','-vorbis',src,OUT/(key+'.ogg')],check=True)


def compose():
    tide, strings, passage = (np.zeros((LENGTH,2)) for _ in range(3))
    for bar, c in enumerate(FORM):
        b = 4*bar
        chord = CHORDS[c]
        figure = [0,1,3,2,4,2,1,3] if bar%2==0 else [0,2,3,4,1,3,2,4]
        for n, key in enumerate(figure):
            if (bar+n)%7==3 or (bar==23 and n>3): continue
            note(tide,'harp',b+n*.5+RNG.uniform(0,.022),chord[key],2.65,
                 [.45,.15,.22,.13,.25,.11,.15,.13][n],-.26+key*.081)
        for t, pitch, length in LINES[bar]:
            note(tide,'pipe',b+t,pitch,length+.09,.262,.16)
        for i in [0,2,3,4]:
            note(strings,'bow',b-.52+.1*i,chord[i],5.18,.25 if not i else .13,[-.1,0,-.6,.52,.19][i])
        for i in (0,1.5,2.5,3.5):
            note(passage,'drum',b+i,37 if not i else 45,.79,.3 if not i else .084,-.09)
        for i in [0,1,2,3,4,5]:
            pitch = chord[[2,3,4,3,2,1][i]]+12
            note(passage,'harp',b+.5+i*.5,pitch,1.45,.087 if i%2 else .149,.43)
        if bar%4==3:
            for i in range(3):
                note(passage,'glass',b+i*.75,chord[i+2]+12,2.23,.072,-.48)
    for key, buf, peak in [('tide',tide,.62),('strings',strings,.42),('passage',passage,.41)]:
        encode(key,buf,peak)
    for key, hook in [('outbound',[50,57,64,69]),('inbound',[74,69,65,62,74])]:
        stinger=np.zeros((RATE*2,2))
        for i,m in enumerate(hook):
            note(stinger,'harp',.15+.185*i,m,1.5,.51,i*.15-.3)
            note(stinger,'glass',.15+.185*i,m+12,1.54,.14,.19)
        encode(key,stinger,.48)


if __name__ == '__main__':
    compose()
