import numpy as np
import scipy.io.wavfile as wavfile
import os

sample_rate = 44100
duration = 16.0 # seconds
t = np.linspace(0, duration, int(sample_rate * duration), endpoint=False)
audio = np.zeros_like(t)

# Helper for sound synthesis
def add_sound(sig, start_sec, vol=1.0):
    idx = int(start_sec * sample_rate)
    end = idx + len(sig)
    if idx >= len(audio): return
    if end > len(audio):
        sig = sig[:len(audio) - idx]
        end = len(audio)
    audio[idx:end] += sig * vol

# 1. Dramatic bass drop (0.0s to 1.5s)
dur = int(1.5 * sample_rate)
cur_t = np.linspace(0, 1.5, dur)
bass_freq = 90 * np.exp(-cur_t * 2.5) + 35
bass_drop = np.sin(2 * np.pi * bass_freq * cur_t) * np.exp(-cur_t * 1.8) * 0.4
add_sound(bass_drop, 0.0)

# 2. Buzzer sound at 1.8s (annoying wrong/alert buzz)
dur_buzz = int(0.35 * sample_rate)
tb = np.linspace(0, 0.35, dur_buzz)
buzzer = np.sign(np.sin(2 * np.pi * 140 * tb)) * np.exp(-tb * 2.0) * 0.22
add_sound(buzzer, 1.8)

# 3. Comic whoosh / kick at 5.5s
dur_w = int(0.25 * sample_rate)
tw = np.linspace(0, 0.25, dur_w)
whoosh = np.sin(2 * np.pi * (300 + 1200 * tw) * tw) * np.sin(np.pi * tw / 0.25) * 0.3
add_sound(whoosh, 5.5)

# 4. Dramatic snap-zoom orchestra hit at 6.5s
dur_hit = int(0.8 * sample_rate)
th = np.linspace(0, 0.8, dur_hit)
orch_hit = (np.sin(2 * np.pi * 220 * th) + 0.6 * np.sin(2 * np.pi * 330 * th) + 0.5 * np.sin(2 * np.pi * 440 * th)) * np.exp(-th * 4.0) * 0.35
add_sound(orch_hit, 6.5)

# 5. Rapid laser zap barrage at 10.8s
for z_i, z_t in enumerate([10.8, 11.0, 11.2]):
    dur_z = int(0.18 * sample_rate)
    tz = np.linspace(0, 0.18, dur_z)
    freq_z = (1800 - z_i * 200) * np.exp(-tz * 18)
    zap = np.sin(2 * np.pi * freq_z * tz) * np.exp(-tz * 12) * 0.28
    add_sound(zap, z_t)

# 6. Victory fanfare chord at 13.2s
dur_v = int(2.5 * sample_rate)
tv = np.linspace(0, 2.5, dur_v)
fanfare = (np.sin(2 * np.pi * 523.25 * tv) + 0.8 * np.sin(2 * np.pi * 659.25 * tv) + 0.7 * np.sin(2 * np.pi * 783.99 * tv) + 0.5 * np.sin(2 * np.pi * 1046.50 * tv)) * np.exp(-tv * 1.5) * 0.35
add_sound(fanfare, 13.2)

# 7. High-energy stomping hip-hop / synth rhythm (3.2s to 15.5s)
for beat in np.arange(3.2, 15.5, 0.45):
    # Kick
    dur_k = int(0.12 * sample_rate)
    tk = np.linspace(0, 0.12, dur_k)
    kick = np.sin(2 * np.pi * (140 * np.exp(-tk * 30)) * tk) * np.exp(-tk * 25) * 0.38
    add_sound(kick, beat)
    # Snare / clap on alternating beats
    if int((beat - 3.2) / 0.45) % 2 == 1:
        dur_s = int(0.14 * sample_rate)
        ts = np.linspace(0, 0.14, dur_s)
        noise = np.random.uniform(-1, 1, dur_s) * np.exp(-ts * 28) * 0.25
        add_sound(noise, beat)

# Normalize
audio = audio / np.max(np.abs(audio) + 1e-6) * 0.90
wav_int16 = (audio * 32767).astype(np.int16)

out_audio = r'D:\Prep404\mascot_exports\duolingo_promo_audio.wav'
wavfile.write(out_audio, sample_rate, wav_int16)
print(f"Duolingo style audio created: {out_audio}")
