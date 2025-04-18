from scipy import signal
from numfi import numfi as fi
import numpy as np
import matplotlib.pyplot as plt
import struct
import rimlib

# Generating a sample musical note signal
fs = 512  # Sampling frequency (Hz)
duration = 1  # seconds
frequency = 5  # A4 note frequency (Hz)
t = np.linspace(0, duration, int(fs * duration), endpoint=False)
S = signal.square(2 * np.pi * frequency * t)

plt.plot(t, S,'b')
plt.ylim(-2, 2)
plt.grid()

# Applying FFT
fft_result = np.fft.fft(S)
freq = np.fft.fftfreq(t.shape[-1], d=1/fs)

# Plotting the spectrum
plt.figure()
plt.plot(freq, np.abs(fft_result))
plt.title('FFT of a square wave')
plt.xlabel('Frequency (Hz)')
plt.ylabel('Amplitude')

for i in range(0, 2*len(S), 2):
    S = np.insert(S, i, 0)

fixed_signal = fi(S)
fixed_signal = np.array([sample.int[0] for sample in fixed_signal], dtype=np.int16).tobytes()
    
fpga = rimlib.rim_module("COM10")
fpga.send_data(fixed_signal)
fpga.start_fft_computation()

is_proc_finished = fpga.read_status().proc_finished

while not is_proc_finished:
    status = fpga.read_status()
    print(status)
    is_proc_finished = status.proc_finished

data = fpga.get_fft_result()

spectrum = []
for i in range(0, len(data), 4):
    imag = struct.unpack('h', data[i:i+2])[0] / 2**15
    real = struct.unpack('h', data[i+2:i+4])[0] / 2**15
    cmpl = complex(real, imag)
    spectrum.append(abs(cmpl))

freq = np.fft.fftfreq(1024, d=1/fs)

hw_fft_result = np.array(spectrum)

# Plotting the spectrum
plt.figure()
plt.plot(freq, np.abs(hw_fft_result))
plt.title('FFT of square wave from FPGA')
plt.xlabel('Frequency (Hz)')
plt.ylabel('Amplitude')

plt.show()
