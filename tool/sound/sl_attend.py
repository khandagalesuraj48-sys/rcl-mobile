# The sound of the attendance reminder (android/app/src/main/res/raw/sl_attend.ogg) – made here from sine waves, nobody's recording. python3 tool/sound/sl_attend.py  (numpy, ffmpeg)
import numpy as np, subprocess
R = 44100; T = 4.6; out = np.zeros(int(R * T))
def bell(at, f, d=0.9, v=0.5):
    n = int(R * d); t = np.arange(n) / R; e = np.exp(-t * 5.2) * np.minimum(1, t / 0.006)
    w = np.sin(2 * np.pi * f * t) + 0.42 * np.sin(2 * np.pi * 2.0 * f * t) * np.exp(-t * 4) + 0.2 * np.sin(2 * np.pi * 3.01 * f * t) * np.exp(-t * 9)
    i = int(R * at); out[i:i + n] += v * (w * e)[:max(0, len(out) - i)]
for start in (0.0, 1.55):
    for k, f in enumerate((659.26, 830.61, 987.77, 1318.51)): bell(start + k * 0.17, f)
    bell(start + 0.86, 987.77, 0.7); bell(start + 1.03, 1318.51, 1.3)
out = np.tanh(out * 1.1); out *= 0.92 / np.abs(out).max()
p = subprocess.Popen(['ffmpeg', '-y', '-loglevel', 'error', '-f', 's16le', '-ar', str(R), '-ac', '1', '-i', '-', '-c:a', 'libvorbis', '-q:a', '3', 'android/app/src/main/res/raw/sl_attend.ogg'], stdin=subprocess.PIPE)
p.communicate((out * 32767).astype('<i2').tobytes()); print(p.returncode)
