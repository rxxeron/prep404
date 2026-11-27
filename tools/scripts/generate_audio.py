import numpy as np
import wave
import os

def generate_cinematic_audio(output_wav_path, total_sec=6.0, sample_rate=44100):
    num_samples = int(total_sec * sample_rate)
    t = np.linspace(0, total_sec, num_samples, endpoint=False)
    audio = np.zeros(num_samples, dtype=np.float32)
    
    impact_time = 1.83  # Exact second when text collides (frame 55 @ 30fps)
    
    # 1. Atmospheric Dark Drone (0.0s - 6.0s)
    drone_freq1 = 55.0  # A1
    drone_freq2 = 110.0 # A2
    drone = 0.08 * np.sin(2 * np.pi * drone_freq1 * t) + 0.04 * np.sin(2 * np.pi * drone_freq2 * t)
    # Slow breathing modulation
    drone *= (0.7 + 0.3 * np.sin(2 * np.pi * 0.4 * t))
    audio += drone
    
    # 2. Rising Tension Whoosh / Riser (0.5s -> 1.83s)
    riser_dur = impact_time - 0.5
    riser_samples = int(riser_dur * sample_rate)
    riser_idx1 = int(0.5 * sample_rate)
    riser_t = np.linspace(0, 1, riser_samples)
    
    # Exponential frequency sweep from 80Hz to 650Hz
    sweep_freq = 80 * np.exp(riser_t * np.log(650 / 80))
    phase = 2 * np.pi * np.cumsum(sweep_freq) / sample_rate
    riser_tone = np.sin(phase) * (riser_t ** 2.5) * 0.25
    
    # Noise whoosh layered on top
    noise = np.random.uniform(-1, 1, riser_samples)
    # Filter noise envelope
    noise_env = (riser_t ** 3.0) * 0.22
    audio[riser_idx1:riser_idx1 + riser_samples] += riser_tone + noise * noise_env
    
    # 3. TITANIC IMPACT (at 1.83s)
    impact_idx = int(impact_time * sample_rate)
    rem_samples = num_samples - impact_idx
    imp_t = np.linspace(0, rem_samples / sample_rate, rem_samples)
    
    # A. Massive Sub-bass Drop (90Hz dropping to 30Hz)
    sub_freq = 90 * np.exp(-imp_t * 3.5) + 30
    sub_phase = 2 * np.pi * np.cumsum(sub_freq) / sample_rate
    sub_boom = np.sin(sub_phase) * np.exp(-imp_t * 1.6) * 0.85
    # Soft saturation clipping for heavy movie punch
    sub_boom = np.tanh(sub_boom * 1.8) * 0.7
    
    # B. High-energy Metal Clank / Transient Snap (first 0.15s)
    snap_dur = min(int(0.15 * sample_rate), rem_samples)
    snap_t = np.linspace(0, 0.15, snap_dur)
    clank = (np.sin(2 * np.pi * 880 * snap_t) + 0.6 * np.sin(2 * np.pi * 1420 * snap_t)) * np.exp(-snap_t * 35) * 0.45
    clank_noise = np.random.uniform(-1, 1, snap_dur) * np.exp(-snap_t * 40) * 0.35
    
    # C. Crystalline Chord Reverb Ring (Majestic tail)
    chord_freqs = [220.0, 329.6, 440.0, 554.4, 659.2] # A major / cinematic harmony
    ring = np.zeros(rem_samples)
    for idx, f in enumerate(chord_freqs):
        ring += (0.08 / (idx + 1)) * np.sin(2 * np.pi * f * imp_t) * np.exp(-imp_t * (0.8 + idx * 0.2))
        
    audio[impact_idx:] += sub_boom + ring
    audio[impact_idx:impact_idx + snap_dur] += clank + clank_noise
    
    # 4. Outro Fade Out (last 1.0s)
    fade_len = int(1.0 * sample_rate)
    fade_env = np.linspace(1.0, 0.0, fade_len) ** 2
    audio[-fade_len:] *= fade_env
    
    # Normalize to prevent distortion
    max_val = np.max(np.abs(audio))
    if max_val > 0.001:
        audio = (audio / max_val) * 0.92
        
    # Convert to 16-bit PCM
    audio_int16 = (audio * 32767).astype(np.int16)
    with wave.open(output_wav_path, 'wb') as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(sample_rate)
        wf.writeframes(audio_int16.tobytes())
    print(f"Generated cinematic audio: {output_wav_path} ({total_sec}s)")

if __name__ == '__main__':
    generate_cinematic_audio(r'D:\Prep404\cinematic_merge_audio.wav')
