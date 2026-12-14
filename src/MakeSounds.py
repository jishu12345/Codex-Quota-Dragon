"""Regenerate four short, original PCM clips. No source recordings or dependencies."""
from math import sin, exp, tanh, pi
from pathlib import Path
import random
import struct
import wave

DEST = Path(__file__).resolve().parents[1] / 'plugins' / 'codex-quota-dragon' / 'assets'
RATE = 24000


def render(duck, release):
    duration = (0.118 if release else 0.071) if duck else (0.092 if release else 0.061)
    phase = 0.0
    rng = random.Random(317)
    samples = bytearray()
    count = round(duration * RATE)
    for i in range(count):
        u = i / (count - 1)
        if duck:
            # Rising reed on compression and a softer downward squeak on release.
            f = (1130 - 464*u**1.5 if release else 692 + 351*(1-exp(-6*u)) - 83*u)
            f *= 1 + 0.012*sin(15*u) + 0.002*rng.uniform(-1,1)
            phase += 2*pi*f/RATE
            tone = tanh(1.6*sin(phase)+.33*sin(2*phase+.3)+.19*sin(3*phase)+.08*sin(4*phase))
            tone += .033*rng.uniform(-1,1)
            envelope = (1-exp(-37*u))*(1-u**3)**2
            sample = tone * envelope * (.31 if release else .39)
        else:
            f = (612 if release else 389) * (1.45 - .82*exp(-7*u))
            phase += 2*pi*f/RATE
            sample = .54*(sin(phase)+.085*sin(2*phase))*(1-exp(-83*u))*exp(-5*u)*(1-u**4)
        samples.extend(struct.pack('<h', round(32767*sample)))
    name = ('duck' if duck else 'drop') + ('-up' if release else '-down') + '.wav'
    with wave.open(str(DEST / name), 'wb') as out:
        out.setparams((1, 2, RATE, 0, 'NONE', 'not compressed'))
        out.writeframes(samples)


if __name__ == '__main__':
    for duck in (True, False):
        for release in (False, True):
            render(duck, release)
