from scipy import signal
from numfi import numfi as fi
import numpy as np
import matplotlib.pyplot as plt
import struct
import rimlib
import time

# Generating a sample musical note signal
fs = 4096  # Sampling frequency (Hz)
duration = 1  # seconds
frequency = 5  # A4 note frequency (Hz)

print('Generating signal')
t = np.linspace(0, duration, int(fs * duration), endpoint=False)
S = signal.square(2 * np.pi * frequency * t)

print('Plotting signal')
plt.plot(t, S,'b')
plt.ylim(-2, 2)
plt.grid()

print('Computing fft on PC')
# Applying FFT
fft_result = np.fft.fft(S)
freq = np.fft.fftfreq(t.shape[-1], d=1/fs)

print('Plotting fft')
# Plotting the spectrum
plt.figure()
plt.plot(freq, np.abs(fft_result))
plt.title('FFT of a square wave')
plt.xlabel('Frequency (Hz)')
plt.ylabel('Amplitude')

print('Inserting imaginary part to signal')
for i in range(0, 2*len(S), 2):
    S = np.insert(S, i, 0)

print('Converting to fixed point')
fixed_signal = fi(S)
fixed_signal = np.array([sample.int[0] for sample in fixed_signal], dtype=np.int16).tobytes()

with open('samples.txt', 'w') as f:
    for sample in fixed_signal:
        f.write(str(sample))
        f.write('\n')
    
fpga = rimlib.rim_module("COM10")
print(f'Sending {len(fixed_signal)} bytes to FPGA')
fpga.send_data(fixed_signal)
print('Starting fft computation')
time.sleep(0.001)
fpga.start_fft_computation()

is_proc_finished = fpga.read_status().proc_finished

while not is_proc_finished:
    status = fpga.read_status()
    print(status)
    is_proc_finished = status.proc_finished

print('Reading result from FPGA')
data = fpga.get_fft_result()

print('Plotting fft from FPGA')
spectrum = []
for i in range(0, len(data), 4):
    imag = struct.unpack('h', data[i:i+2])[0] / 2**15
    real = struct.unpack('h', data[i+2:i+4])[0] / 2**15
    cmpl = complex(real, imag)
    spectrum.append(abs(cmpl))

freq = np.fft.fftfreq(4096, d=1/fs)

hw_fft_result = np.array(spectrum)

# Plotting the spectrum
plt.figure()
plt.plot(freq, np.abs(hw_fft_result))
plt.title('FFT of square wave from FPGA')
plt.xlabel('Frequency (Hz)')
plt.ylabel('Amplitude')

plt.show()
