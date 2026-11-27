import numpy as np
import scipy.io.wavfile as wavfile
import os

sample_rate = 44100
duration = 16.0 # seconds
t = np.linspace(0, duration, int(sample_rate * duration), endpoint=False)
audio = np.zeros_like(t)

def synth_tone(freq, start, dur, vol=0.2, wave_type='sine'):
    idx1 = int(start * sample_rate)
    idx2 = int((start + dur) * sample_rate)
    if idx1 >= len(audio) or idx2 > len(audio): return
    cur_t = t[idx1:idx2] - start
    env = np.sin(np.pi * np.linspace(0, 1, len(cur_t))) ** 1.2
    if wave_type == 'sine':
        sig = np.sin(2 * np.pi * freq * cur_t)
    elif wave_type == 'saw':
        sig = 2.0 * (cur_t * freq - np.floor(0.5 + cur_t * freq))
    audio[idx1:idx2] += sig * env * vol

# Footstep clicks (soft thump + tap) for walking
def add_footstep(start_sec, vol=0.15):
    idx = int(start_sec * sample_rate)
    dur = int(0.06 * sample_rate)
    if idx + dur >= len(audio): return
    cur_t = np.linspace(0, 0.06, dur)
    thump = np.sin(2 * np.pi * 90 * np.exp(-cur_t * 50) * cur_t) * np.exp(-cur_t * 40)
    noise = np.random.uniform(-1, 1, dur) * np.exp(-cur_t * 60) * 0.3
    audio[idx:idx+dur] += (thump + noise) * vol

# Laser / Compass Zap sound
def add_laser_zap(start_sec, vol=0.25):
    idx = int(start_sec * sample_rate)
    dur = int(0.25 * sample_rate)
    if idx + dur >= len(audio): return
    cur_t = np.linspace(0, 0.25, dur)
    freq = 1600 * np.exp(-cur_t * 12)
    zap = np.sin(2 * np.pi * freq * cur_t) * np.exp(-cur_t * 8)
    audio[idx:idx+dur] += zap * vol

# Pop / Chime for badges
def add_chime(start_sec, pitch=1200, vol=0.18):
    idx = int(start_sec * sample_rate)
    dur = int(0.4 * sample_rate)
    if idx + dur >= len(audio): return
    cur_t = np.linspace(0, 0.4, dur)
    chime = np.sin(2 * np.pi * pitch * cur_t) * np.exp(-cur_t * 7)
    audio[idx:idx+dur] += chime * vol

# Walking steps in Scene 1 (0.2s to 2.4s, every 0.35s)
for step in np.arange(0.3, 2.3, 0.35):
    add_footstep(step)

# Compass laser zap at 2.7s (shattering the error)
add_laser_zap(2.7, 0.3)
add_chime(2.8, 1480, 0.25)

# Background chords
# 0-3.2s: Atmospheric intro (E minor)
synth_tone(164.81, 0, 3.2, 0.18)
synth_tone(196.00, 0, 3.2, 0.15)
synth_tone(246.94, 0, 3.2, 0.12)

# 3.2-6.5s: Uplifting C major 7
synth_tone(130.81, 3.2, 3.5, 0.22)
synth_tone(164.81, 3.2, 3.5, 0.18)
synth_tone(196.00, 3.2, 3.5, 0.16)
synth_tone(246.94, 3.2, 3.5, 0.14)

# University pop chimes in Scene 2
for u_t, p in zip([3.8, 4.3, 4.8, 5.3, 5.8], [987, 1174, 1318, 1568, 1760]):
    add_chime(u_t, p, 0.18)

# 6.5-9.8s: G major
synth_tone(196.00, 6.5, 3.5, 0.22)
synth_tone(246.94, 6.5, 3.5, 0.18)
synth_tone(293.66, 6.5, 3.5, 0.16)
add_laser_zap(7.5, 0.2)
add_chime(8.5, 1318, 0.22) # XP chime

# 9.8-13.2s: D major energy
synth_tone(146.83, 9.8, 3.5, 0.22)
synth_tone(220.00, 9.8, 3.5, 0.18)
synth_tone(293.66, 9.8, 3.5, 0.16)
add_chime(11.2, 1760, 0.25) # Victory fanfare note

# 13.2-16.0s: Triumphant resolution
synth_tone(164.81, 13.2, 2.8, 0.28)
synth_tone(246.94, 13.2, 2.8, 0.22)
synth_tone(329.63, 13.2, 2.8, 0.20)
synth_tone(493.88, 13.2, 2.8, 0.15)
add_chime(13.8, 1975, 0.25)

# Rhythmic drum beats from 3.2s onwards (120 BPM = 0.5s)
for beat in np.arange(3.2, 15.5, 0.5):
    idx = int(beat * sample_rate)
    dur = int(0.14 * sample_rate)
    if idx + dur < len(audio):
        cur_t = np.linspace(0, 0.14, dur)
        pitch = 130 * np.exp(-cur_t * 28)
        kick = np.sin(2 * np.pi * pitch * cur_t) * np.exp(-cur_t * 22) * 0.35
        audio[idx:idx+dur] += kick

audio = audio / np.max(np.abs(audio) + 1e-6) * 0.88
wav_int16 = (audio * 32767).astype(np.int16)

out_audio = r'D:\Prep404\mascot_exports\lively_promo_audio.wav'
wavfile.write(out_audio, sample_rate, wav_int16)
print(f"Lively audio track generated: {out_audio}")
