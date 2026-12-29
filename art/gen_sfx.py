#!/usr/bin/env python3
"""Original synthesized SFX + music for Catchy Cup (no samples, all generated here)."""
import numpy as np, wave, os, subprocess
SR = 44100
OUT = "/workspace/catchy-cup-repo/App/Resources/Sounds"
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(7)

def env(n, a=0.005, d=0.3, curve=4.0):
    t = np.arange(n)/SR
    e = np.minimum(1, t/a) * np.exp(-t*curve/max(d, 1e-3))
    return e
def note(f): return 440*2**((f-69)/12)
def bell(freq, dur, ratio=3.5, index=2.0, decay=0.5):
    n = int(SR*dur); t = np.arange(n)/SR
    mod = np.sin(2*np.pi*freq*ratio*t) * index * np.exp(-t*6)
    return np.sin(2*np.pi*freq*t + mod) * env(n, 0.002, decay)
def marimba(freq, dur):
    n = int(SR*dur); t = np.arange(n)/SR
    s = np.sin(2*np.pi*freq*t) + 0.35*np.sin(2*np.pi*freq*4*t)*np.exp(-t*30) + 0.15*np.sin(2*np.pi*freq*10*t)*np.exp(-t*60)
    return s * env(n, 0.002, 0.25, 5)
def pluck(freq, dur, bright=0.5):
    n = int(SR*dur); p = max(2, int(SR/freq))
    buf = rng.uniform(-1, 1, p); out = np.zeros(n)
    for i in range(n):
        out[i] = buf[i % p]
        buf[i % p] = (1-bright*0.02) * 0.5*(buf[i % p] + buf[(i+1) % p])
    return out * env(n, 0.002, dur, 2.5)
def noise(dur, lp=0.2):
    n = int(SR*dur); x = rng.uniform(-1, 1, n); y = np.zeros(n); a = lp
    for i in range(1, n): y[i] = y[i-1] + a*(x[i]-y[i-1])
    return y
def mix(*parts):
    n = max(len(p) for _, p in parts); out = np.zeros(n)
    for off, p in parts:
        o = int(off*SR); out[o:o+len(p)] += p[:max(0, n-o)]
    return out
def save(name, x, vol=0.8):
    x = x / (np.max(np.abs(x)) + 1e-9) * vol
    fade = min(len(x), 400); x[-fade:] *= np.linspace(1, 0, fade)
    d = (np.clip(x, -1, 1)*32767).astype(np.int16)
    with wave.open(f"{OUT}/{name}.wav", "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(d.tobytes())

# combo-step catch sounds: pentatonic climb (C major pentatonic from E5)
steps = [76, 79, 81, 84, 86, 88, 91, 93]
for i, m in enumerate(steps):
    f = note(m)
    s = mix((0, bell(f, 0.35, 2.0, 1.2, 0.25)), (0.0, 0.5*bell(f*2, 0.2, 3.0, 0.8, 0.12)), (0.03, 0.25*marimba(f*1.5, 0.2)))
    save(f"catch{i+1}", s, 0.7)
save("rainbow", mix(*[(k*0.045, bell(note(m), 0.4, 2.0, 1.0, 0.3)) for k, m in enumerate([72, 76, 79, 84, 88, 91])]), 0.75)
save("diamond", mix((0, bell(note(88), 0.8, 3.01, 2.5, 0.6)), (0.05, bell(note(95), 0.7, 3.5, 2.0, 0.5)), (0.1, bell(note(100), 0.6, 4.0, 1.5, 0.4))), 0.7)
n = int(SR*0.6); t = np.arange(n)/SR
sweep = np.sin(2*np.pi*np.cumsum(400 + 1600*t/0.6)/SR) * env(n, 0.02, 0.6, 3) * 0.5
save("glow", mix((0, sweep), (0.15, bell(note(91), 0.5, 2.0, 1.5, 0.4)), (0.25, bell(note(96), 0.4, 2.0, 1.5, 0.3))), 0.7)
save("heart", mix((0, marimba(note(72), 0.3)), (0.08, marimba(note(76), 0.3)), (0.16, bell(note(84), 0.5, 2.0, 1.0, 0.4))), 0.7)
n = int(SR*0.32); t = np.arange(n)/SR
buzz = np.sign(np.sin(2*np.pi*(180 + 25*np.sin(2*np.pi*28*t))*t)) * 0.5 + 0.3*noise(0.32, 0.3)[:n]
save("fly", buzz * env(n, 0.01, 0.32, 2.5) * (1 - t/0.32*0.4), 0.55)
n = int(SR*0.35); t = np.arange(n)/SR
blorp = np.sin(2*np.pi*np.cumsum(320*np.exp(-t*6) + 80)/SR) * env(n, 0.005, 0.35, 3)
save("rotten", blorp + 0.15*noise(0.35, 0.05)[:n]*env(n, 0.005, 0.2, 4), 0.7)
n = int(SR*0.7); t = np.arange(n)/SR
thump = np.sin(2*np.pi*np.cumsum(120*np.exp(-t*8) + 40)/SR) * env(n, 0.002, 0.5, 4)
save("bomb", thump*0.9 + noise(0.7, 0.08)[:n]*env(n, 0.002, 0.45, 4)*1.2, 0.85)
n = int(SR*0.25); t = np.arange(n)/SR
save("miss", np.sin(2*np.pi*np.cumsum(520*np.exp(-t*5))/SR) * env(n, 0.005, 0.25, 3), 0.5)
save("combo", mix(*[(k*0.07, bell(note(m), 0.45, 2.0, 1.3, 0.3)) for k, m in enumerate([79, 84, 88, 91])]), 0.75)
save("perfect", mix((0, bell(note(96), 0.4, 3.5, 2.0, 0.3)), (0.04, bell(note(103), 0.3, 3.5, 1.5, 0.2))), 0.6)
save("tap", mix((0, marimba(note(84), 0.12)), (0, 0.4*noise(0.02, 0.6))), 0.55)
save("coin", mix((0, bell(note(88), 0.25, 2.0, 1.0, 0.15)), (0.07, bell(note(93), 0.4, 2.0, 1.0, 0.3))), 0.6)
save("gameover", mix((0, marimba(note(72), 0.4)), (0.22, marimba(note(67), 0.4)), (0.44, marimba(note(64), 0.4)), (0.66, marimba(note(60), 0.8))), 0.7)
save("win", mix(*[(k*0.11, bell(note(m), 0.6, 2.0, 1.2, 0.4)) for k, m in enumerate([72, 76, 79, 84])] + [(0.48, bell(note(88), 0.9, 2.0, 1.0, 0.7)), (0.48, 0.6*marimba(note(76), 0.6))]), 0.75)
save("whoosh", noise(0.18, 0.12) * np.sin(np.linspace(0, np.pi, int(SR*0.18))), 0.35)
save("unlock", mix(*[(k*0.06, bell(note(m), 0.5, 3.0, 1.5, 0.4)) for k, m in enumerate([84, 88, 91, 96, 100])]), 0.7)

# music: 16 bars at 112 bpm, I-vi-IV-V in C, marimba melody + plucked chords + bass + shaker
bpm = 112; beat = 60/bpm; bars = 16; total = bars*4*beat
chords = [(60, 64, 67), (57, 60, 64), (53, 57, 60), (55, 59, 62)]
mel = [76,79,81,79, 76,74,72,74, 76,72,69,72, 74,76,74,71,  76,79,84,83, 81,79,77,76, 77,76,74,72, 71,72,74,79]
out = np.zeros(int(total*SR) + SR)
def put(t0, s, g):
    i = int(t0*SR); out[i:i+len(s)] += g*s[:len(out)-i]
for b in range(bars):
    ch = chords[b % 4]
    for k in range(4):
        t0 = (b*4 + k)*beat
        put(t0, pluck(note(ch[0]-12), beat*1.5, 0.3), 0.35)          # bass
        if k in (1, 3):
            for j, m in enumerate(ch): put(t0 + j*0.012, pluck(note(m), beat*1.2, 0.6), 0.16)
        put(t0 + beat/2, noise(0.05, 0.9) * env(int(SR*0.05), 0.001, 0.04, 5), 0.06)   # shaker
        put(t0, noise(0.03, 0.9) * env(int(SR*0.03), 0.001, 0.02, 5), 0.035)
    for k in range(2):
        m = mel[(b*2 + k) % len(mel)]
        put((b*4 + k*2)*beat, marimba(note(m), beat*1.6), 0.32)
        put((b*4 + k*2 + 1)*beat, marimba(note(m + (3 if k == 0 else -2)), beat*0.9), 0.18)
n = int(total*SR); loop = out[:n].copy(); tail = out[n:n+SR]
loop[:len(tail)] += tail   # wrap the tail for a seamless loop
loop = loop/np.max(np.abs(loop))*0.7
d = (loop*32767).astype(np.int16)
with wave.open("/tmp/cc_music.wav", "wb") as w:
    w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(d.tobytes())
subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", "/tmp/cc_music.wav", "-c:a", "aac", "-b:a", "128k", f"{OUT}/music.m4a"], check=True)
print("sounds ok", sorted(os.listdir(OUT)))
