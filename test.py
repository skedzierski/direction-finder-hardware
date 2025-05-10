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
frequency = 1000 # A4 note frequency (Hz)

print('Generating signal')
t = np.linspace(0, duration, int(fs * duration), endpoint=False)
S = signal.square(2 * np.pi * frequency * t)

f1 = 440
S1 = np.sin(2 * np.pi * f1 * t)

f2 = 1100
S2 = signal.sawtooth(2 * np.pi * f2 * t)

f3 = 1600
S3 = np.sin(2 * np.pi *f3 * t)

signals = [S, S1, S2, S3]

fpga = rimlib.rim_module("COM10")
for index, s in enumerate(signals):

    print('Plotting signal')
    plt.figure()
    plt.plot(t, s,'b')
    plt.title(f'Signal S{index}')
    plt.ylim(-2, 2)
    plt.grid()

    print('Computing fft on PC')
    # Applying FFT
    fft_result = np.fft.fft(s)
    freq = np.fft.fftfreq(t.shape[-1], d=1/fs)

    print('Plotting fft')
    # Plotting the spectrum
    plt.figure()
    plt.plot(freq, np.abs(fft_result))
    plt.title(f'FFT of S{index}')
    plt.xlabel('Frequency (Hz)')
    plt.ylabel('Amplitude')

    print('Inserting imaginary part to signal')
    for i in range(0, 2*len(s), 2):
        s = np.insert(s, i, 0)

    print('Converting to fixed point')
    fixed_signal = fi(s)
    fixed_signal = np.array([sample.int[0] for sample in fixed_signal], dtype=np.int16).tobytes()
    print(len(fixed_signal))

    with open(f'samples{index}.coe', 'w') as f:
        f.write('memory_initialization_radix=10;\nmemory_initialization_vector=\n')
        for i in range(0, len(fixed_signal), 4):
            f.write(f'{(fixed_signal[i] << 24) | (fixed_signal[i+1] << 16) | (fixed_signal[i+2] << 8) | (fixed_signal[i+3])},')
            f.write('\n')
        
    status = fpga.read_status(index)
    print(status.get_raw_status())
    print(f'Sending {len(fixed_signal)} bytes to FPGA')
    fpga.send_data(fixed_signal, index)     
print('Starting fft computation')
time.sleep(0.001)
fpga.start_fft_computation()

for i in range(len(signals)):
    is_proc_finished = fpga.read_status(i).proc_finished

    while not is_proc_finished:
        status = fpga.read_status(i)
        print(status)
        is_proc_finished = status.proc_finished

    print('Reading result from FPGA')
    data = fpga.get_fft_result(i)

    print('Plotting fft from FPGA')
    spectrum = []
    for j in range(0, len(data), 4):
        imag = struct.unpack('h', data[j:j+2])[0] / 2**15
        real = struct.unpack('h', data[j+2:j+4])[0] / 2**15
        cmpl = complex(real, imag)
        spectrum.append(abs(cmpl))

    freq = np.fft.fftfreq(4096, d=1/fs)

    hw_fft_result = np.array(spectrum)

    # Plotting the spectrum
    plt.figure()
    plt.plot(freq, np.abs(hw_fft_result))
    plt.title(f'FFT of S{i} from FPGA')
    plt.xlabel('Frequency (Hz)')
    plt.ylabel('Amplitude')

plt.show()
