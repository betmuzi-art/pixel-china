"""Deterministic, original shoe foley. No external recordings or runtime DSP."""
from pathlib import Path
import wave
import numpy as np

RATE = 24000
FOLDER = Path(__file__).resolve().parents[1] / 'assets' / 'steps'


def sample(surface, seed):
    rng = np.random.default_rng(seed)
    t = np.arange(round(.38*RATE)) / RATE
    freq = np.fft.rfftfreq(len(t), 1/RATE)

    def band(lo, hi):
        spectrum = np.fft.rfft(rng.standard_normal(len(t)))
        spectrum *= (1-np.exp(-(freq/lo)**4))*np.exp(-(freq/hi)**4)
        noise = np.fft.irfft(spectrum)
        return noise/np.std(noise)

    def hit(onset, decay, attack=.002):
        u = np.maximum(0, t-onset)
        return (1-np.exp(-u/attack))*np.exp(-u/decay)

    # Rubber heel, sole settlement, then the toe scuff on release.
    roll = rng.uniform(.049,.080)
    heel = hit(.005,.038)+.53*hit(roll,.044,.006)
    y = .73*band(53,240)*heel
    y += .33*band(140,690)*(hit(.009,.051)+.47*hit(roll,.034))
    y += .135*band(720,4100)*hit(.008,.017)
    y += .09*band(530,4300)*hit(roll+.039,.042,.014)
    if surface=='stone':
        y += .33*band(430,2000)*(hit(.006,.017)+.51*hit(roll,.023))
        y += .11*np.roll(y,round(.032*RATE))
    elif surface=='asphalt':
        y += .17*band(360,2700)*hit(.015,.080,.007)
        for _ in range(24):
            y += rng.uniform(.024,.14)*band(1500,5500)*hit(rng.uniform(.008,.15),.005,.0004)
    elif surface=='metal':
        y += .5*band(500,3300)*(hit(.007,.016)+.45*hit(roll,.023))
        # A tread resonates briefly after each contact.
        for f in (278,493,867,1393,2104):
            y += .092*np.sin(2*np.pi*t*f*rng.uniform(.95,1.05))*(hit(.009,.062)+.45*hit(roll,.055))
    elif surface=='wet':
        y += .29*band(650,4900)*(hit(.012,.058,.008)+.56*hit(roll+.025,.046,.012))
        for _ in range(30):
            onset = rng.uniform(.018,.245)
            u = t-onset
            pitch = rng.uniform(800,4300)
            y += .15*np.sin(2*np.pi*pitch*(u+17*u*u))*hit(onset,.006,.0006)
    y *= np.clip((t[-1]-t)/.035,0,1)
    return (.76*y/np.max(np.abs(y))*32767).astype('<i2')


def build():
    FOLDER.mkdir(exist_ok=True)
    for i, kind in enumerate(('stone','asphalt','metal','wet')):
        for n in range(2):
            pcm = sample(kind, 2157+i*2+n)
            with wave.open(str(FOLDER/f'{kind}_{n}.wav'), 'wb') as out:
                out.setparams((1,2,RATE,len(pcm),'NONE','not compressed'))
                out.writeframes(pcm.tobytes())


if __name__=='__main__':
    build()
