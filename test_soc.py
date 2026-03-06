from scipy import signal
from numfi import numfi as fi
import numpy as np
import matplotlib.pyplot as plt
import struct
import rimlib
import time

def dump_mem(data):
    ret_str = ""
    for element in data:
        ret_str += f'{element}\n'
    return ret_str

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
fpga_memory = [None, None, None, None]

fpga = rimlib.rim_module("/dev/ttyUSB0")
for index, s in enumerate(signals):

    print('Computing fft on PC')
    # Applying FFT
    fft_result = np.fft.fft(s)
    freq = np.fft.fftfreq(t.shape[-1], d=1/fs)

    print('Plotting fft')
    # Plotting the spectrum
    plt.figure()
    plt.plot(freq, np.abs(fft_result))
    plt.title(f'FFT sygnału S{index}')
    plt.xlabel('Częstotliwość [Hz]')
    plt.ylabel('Amplituda')
    plt.savefig(f'spectra/pc_fft{index}.svg', format='svg')

    print('Inserting imaginary part to signal')
    for i in range(0, 2*len(s), 2):
        s = np.insert(s, i, 0)

    print('Converting to fixed point')
    fixed_signal = fi(s)
    fixed_signal = np.array([sample.int[0] for sample in fixed_signal], dtype=np.int16).tobytes()
    print(f'Sending {len(fixed_signal)} bytes to data memory on FPGA')
    fpga.send_data(fixed_signal, index)

print('Starting fft computation')
fpga.start_fft_computation()
time.sleep(0.001)


for i in range(len(signals)):

    print('Reading result from FPGA')
    #time.sleep(1)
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
    plt.plot(freq, hw_fft_result)
    plt.title(f'FFT sygnału S{i} z FPGA')
    plt.xlabel('Częstotliwość [Hz]')
    plt.ylabel('Amplituda')
    plt.savefig(f'spectra/fpga_fft{i}.svg', format='svg')


fpga.print_summary()
