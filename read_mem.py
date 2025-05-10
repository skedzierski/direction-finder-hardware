import rimlib
from scipy import signal
import numpy as np
import matplotlib.pyplot as plt
from numfi import numfi as fi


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

signals = [S, S1, S2, S2]

fpga = rimlib.rim_module("COM10")
fixed_signals = []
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
    fixed_signals.append(fixed_signal)

    with open('samples.txt', 'w') as f:
        for sample in fixed_signal:
            f.write(str(sample))
            f.write('\n')
        
    status = fpga.read_status(index)
    print(status.get_raw_status())
    print(f'Sending {len(fixed_signal)} bytes to FPGA')
    fpga.send_result(fixed_signal, index)

for index, fs in enumerate(fixed_signals):
    read_mem = fpga.get_fft_result(index)
    print("fs:", fs[1:100])
    print("mem: ", read_mem[1:100])
    assert read_mem == fs