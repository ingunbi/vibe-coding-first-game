"""Dawn Knight. Original procedural score and foley. Requires Python 3 and numpy."""
import wave
from pathlib import Path
import numpy as np

import sys
OUT = Path(sys.argv[1]) if len(sys.argv)>1 else Path(__file__).resolve().parents[1] / 'sounds'
OUT.mkdir(parents=True, exist_ok=True)
R = 22050
TAU = np.pi*2
rng = np.random.default_rng(82775)
beat = 12250 / R       # 108 BPM, integral frame grid
def hz(key):
    return 440 * 2**((key - 69)/12)
def timeline(sec):
    return np.arange(round(sec*R))/R
def env(t, onset=.015, tail=.06):
    return np.minimum(1,t/onset) * np.minimum(1,(t[-1]-t)/tail)
def noise(t, width):
    n = rng.normal(size=len(t)+width-1)
    return np.convolve(n, np.ones(width)/np.sqrt(width), mode='valid')
def pitch(t,f):
    return np.sin(TAU*f*t)
def write(name, wave_data, peak=.86):
    data = wave_data / np.max(np.abs(wave_data)) * peak
    assert np.isfinite(data).all()
    with wave.open(str(OUT/(name+'.wav')), 'wb') as w:
        w.setparams((1 if data.ndim == 1 else data.shape[1], 2, R, len(data), 'NONE', ''))
        w.writeframes(np.round(data * 32767).astype('<i2').tobytes())
    print(name, '%0.3f sec  %0.1f dB rms'%(len(data)/R,20*np.log10(np.sqrt(np.mean(data*data)))))
def pluck(f, duration, metal=0.0):
    t = timeline(duration)
    phase = TAU*f*t
    return env(t,.003,.065)*np.exp(-3.8*t/duration)*(
        np.sin(phase) + .38*np.sin(2.001*phase)*np.exp(-5*t)
        + (.12+.16*metal)*np.sin((3.003+1.24*metal)*phase)*np.exp(-8*t)
        + .14*metal*np.sin(1.5*phase)*np.exp(-5*t)
        + .04*noise(t,4)*np.exp(-34*t))
def bow(f, duration):
    t = timeline(duration)
    p = TAU*f*t + rng.uniform(0,TAU) + .10*pitch(t,4.5+rng.uniform(-.4,.5))
    return env(t,.21,.32) * (np.sin(p)+.29*np.sin(p*2)+.15*np.sin(p*3)+.055*np.sin(p*5))
def wind(f,duration):
    t = timeline(duration)
    p = TAU*f*t + .09*pitch(t,4.8)*np.minimum(1,3*t) - .40*(1-np.exp(-40*t))
    return env(t,.055,.09)*(1-.16*t/duration)*(
        np.sin(p) + .15*np.sin(2*p) + .08*np.sin(3*p) + .022*noise(t,5))
def drum(f=65):
    t = timeline(.42)
    return env(t,.002,.05)*np.exp(-11*t)*(np.sin(TAU*f*t+13*(1-np.exp(-80*t)))+.28*noise(t,9)*np.exp(-46*t))
def score():
    # A light keeper's march in D minor. The middle eight lifts into F, then A7 turns home.
    chords = {
        'd':(38,[50,57,62,65]),'b':(34,[50,53,58,65]),'F':(41,[48,53,57,60]),
        'C':(36,[48,55,60,64]),'g':(31,[46,50,55,62]),'a':(33,[48,52,57,64]),
        'A':(33,[49,52,57,64]),'G':(31,[47,50,55,62])}
    plan = 'dbFCgdCA'+'dbFCgdaA'+'FCdbFgCA'+'dbFGgbCA'
    # Phrases in eighths. Each tuple is a pitch and a length. None gives a rest.
    tunes = [
        [(None,4),(62,2),(65,1),(67,1)],[(69,4),(65,2),(62,2)],
        [(60,3),(62,1),(65,2),(69,2)],[(67,5),(64,1),(62,2)],
        [(58,2),(62,2),(67,3),(65,1)],[(65,4),(62,2),(57,2)],
        [(60,2),(64,2),(67,3),(65,1)],[(64,3),(61,2),(None,3)],
        [(69,3),(65,1),(62,3),(64,1)],[(65,3),(58,1),(62,2),(65,2)],
        [(60,3),(65,1),(69,3),(72,1)],[(72,2),(67,4),(64,2)],
        [(70,3),(69,1),(67,2),(62,2)],[(65,2),(64,2),(62,4)],
        [(60,4),(57,2),(60,2)],[(61,5),(64,1),(67,2)],
        [(69,4),(72,2),(69,2)],[(67,3),(64,1),(60,2),(64,2)],
        [(65,2),(69,3),(74,3)],[(70,4),(69,2),(65,2)],
        [(72,3),(69,1),(65,2),(60,2)],[(62,2),(67,3),(70,3)],
        [(67,4),(64,3),(60,1)],[(61,4),(57,2),(None,2)],
        [(62,3),(65,1),(69,2),(74,2)],[(74,3),(72,1),(70,2),(65,2)],
        [(69,4),(65,2),(60,2)],[(59,2),(62,2),(67,4)],
        [(67,2),(65,2),(62,3),(58,1)],[(58,3),(62,1),(65,2),(69,2)],
        [(67,3),(64,1),(60,4)],[(61,3),(64,1),(57,2),(None,2)]]
    frames = round(beat*4*32*R)
    track = np.zeros((frames,2))
    def put(b, a, g, pan=0.0):
        i = round(b*beat*R) % frames
        n = min(len(a), frames-i)
        sig = a[:,None] * np.sqrt([1-pan,1+pan]) * g
        track[i:i+n]+=sig[:n]
        if n < len(a):
            track[:len(a)-n]+=sig[n:]
    for bar,chord in enumerate(plan):
        b = bar*4
        section = bar//8
        bass,tones = chords[chord]
        assert sum(length for _,length in tunes[bar]) == 8
        for k,n in enumerate(tones):
            side = [-.48,.32,-.28,.48][k]
            for f,p in ((.997,side),(1.003,-side*.5)):
                put(b-.06,bow(hz(n)*f,beat*4.45),.045 if k<3 else .022,p)
        for pos,n in [(0,bass),(1.5,bass+7),(2,bass),(3.5,bass+12)]:
            put(b+pos,pluck(hz(n),.96),.22 if pos==0 else .12)
        for i,k in enumerate([[0,2,1,3,2,1,3,1],[0,1,2,3,1,2,1,3]][bar%2]):
            if section==0 and i in (1,5,7): continue
            oct_up = 12 if k<2 and i%2==1 else 0
            put(b+i*.5, pluck(hz(tones[k]+oct_up),.95), .084 if i%2==0 else .048, .35 if i%3==0 else -.27)
        tick=0
        for note,length in tunes[bar]:
            if note:
                dur=(length-.08)*beat*.5
                put(b+tick*.5,wind(hz(note),dur+.045),[.121,.14,.155,.132][section],-.085)
                if section in (1,2) or tick==0:
                    put(b+tick*.5,pluck(hz(note+12),1.22,.22),.042,.34)
            tick+=length
        if section!=0 or bar>3:
            for step in [0,2.5] if section!=2 else [0,1.5,2.5,3.75]:
                put(b+step,drum(70 if step==0 else 97), .188 if step==0 else .113)
            for step in (1,3):
                t=timeline(.22)
                put(b+step,env(t,.004,.045)*np.exp(-19*t)*(noise(t,5)*.52+pitch(t,204)),.059,-.14)
            if section in (1,2):
                t=timeline(.09)
                for step in (0.5,1.5,2.5,3.5):
                    put(b+step,env(t,.004,.02)*np.exp(-27*t)*(noise(t,1)-noise(t,3)),.015,.28)
    # Wet signals also wrap around the end so repeating the buffer never truncates a note.
    mix=track.copy()
    for i in range(1,14):
        mix += .198*(.812**i)*np.roll(track[:,::-1] if i%2 else track, round((.064*i+.009*(i%4))*R),axis=0)
    write('march',np.tanh(mix*1.88),.78)

def effects():
    def ring(f,d):
        t=timeline(d)
        return env(t,.002,.04)*sum(a*pitch(t,f*q)*np.exp(-t*(5+q*2)/d) for a,q in [(1,1),(.56,1.792),(.4,2.73),(.13,4.014)])
    def slash(d=.22):
        t=timeline(d)
        swell=(t/d)**1.9*(1-t/d)**4
        return 28*swell*(.52*noise(t,6)+.6*noise(t,25)+.37*np.sin(TAU*(740*t-1100*t*t)))
    def impact(d=.33):
        t=timeline(d)
        return env(t,.0016,.03)*np.exp(-13*t)*(noise(t,2)*.56*np.exp(-37*t)+.21*noise(t,21)+
                1.4*np.sin(520*t+10*(1-np.exp(-78*t)))+.43*np.sin(1430*t+4*np.sin(75*t)))
    def combo(name,*parts):
        buf=np.zeros(max(round(pos*R)+len(v) for pos,v,_ in parts)+round(R*.25))
        for at,v,g in parts:
            k=round(at*R)
            buf[k:k+len(v)] += v*g
        echo=np.zeros_like(buf)
        for k,g in [(1271,.14),(2253,.10),(4291,.05)]:
            echo[k:]+=buf[:-k]*g
        write(name,np.tanh((buf+echo)*1.1))
    def phrase(name,notes,step,d=.6):
        combo(name,*[(step*i,pluck(hz(n),d,.5),1-.03*i) for i,n in enumerate(notes)])
    write('click',pluck(734,.088,.2))
    phrase('start',[50,57,62,65,69],.062,.85)
    write('swing',slash())
    write('hit',impact())
    combo('crit',(0,slash(),.62),(.058,impact(),1.06),(.065,ring(617,.65),.67),(.082,ring(1229,.42),.3))
    phrase('loot',[81,86],.06,.35)
    phrase('heal',[69,74,76,81,86],.089,.94)
    combo('death',*[(k*.041,impact()*(.39 if k else .88),1/(1+.42*k)) for k in range(5)],(.03,ring(176,.7),.4))
    t=timeline(.78)
    charge=env(t,.28,.47)*np.sin(TAU*(145*t+360*t*t))*.72
    combo('skill',(0,charge,1),(.19,slash(.61),.68),(.32,impact(),1.18),(.38,drum(),1.12),(.39,ring(586,1.15),.56))
    combo('guard',(0,impact(),.5),(.009,ring(315,.8),.71),(.04,ring(441,.72),.45))
    combo('parry',(0,slash(.13),.48),(.02,ring(987,1.12),.52),(.03,ring(742,1.2),.78),(.055,impact(),.63))
    combo('warning',(0,ring(261,.46),.76),(.18,ring(261,.56),.82),(.18,drum(83),.75))
    combo('boss',(0,drum(),1),(0,bow(hz(33),1.72),.53),(.18,bow(hz(39),1.2),.35),(.32,impact(),.76),(.5,ring(295,1.5),.5))
    phrase('clear',[62,69,74,77],.103,.9)
    phrase('defeat',[65,61,57,50],.235,1.27)
    combo('win',*[(i*.124,pluck(hz(n),1.33,.24),.61) for i,n in enumerate([50,57,62,65,69,72,74,77,81,86])], (1.1,bow(293.66,1.22),.34),(1.1,bow(440,1.22),.3))
if __name__=='__main__':
    effects()
    score()
