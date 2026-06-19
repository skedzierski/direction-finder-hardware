from scipy import signal
from numfi import numfi as fi
import numpy as np
import matplotlib.pyplot as plt
import timeit

def dump_mem(data):
    ret_str = ""
    for element in data:
        ret_str += f'{element}\n'
    return ret_str

# Generating a sample musical note signal
fs = 4096  # Sampling frequency (Hz)
duration = 1  # seconds
frequency = 1000 # A4 note frequency (Hz)

def main():
    print('Generating signal')
    t = np.linspace(0, duration, int(fs * duration), endpoint=False)
    S = signal.square(2 * np.pi * frequency * t)

    f1 = 440
    S1 = np.sin(2 * np.pi * f1 * t + (np.pi/4))

    f2 = 1100
    S2 = signal.sawtooth(2 * np.pi * f2 * t)

    f3 = 1600
    S3 = np.sin(2 * np.pi *f3 * t)

    signals = [S, S1, S2, S3]
    fixed_signals = []

    for index, s in enumerate(signals):

        print('Computing fft on PC')
        # Applying FFT
        fft_result = np.fft.fft(s)
        freq = np.fft.fftfreq(t.shape[-1], d=1/fs)

        print('Plotting fft')
        # Plotting the spectrum
        plt.figure()
        plt.plot(freq, np.abs(fft_result))
        plt.xlabel('f [Hz]')
        plt.ylabel('|X(f)|')
        plt.grid(True, linestyle='--', alpha=0.7)
        plt.savefig(f'spectra_pc/pc_fft{index}.png', format='png')

        print('Inserting imaginary part to signal')
        for i in range(0, 2*len(s), 2):
            s = np.insert(s, i, 0)

        print('Converting to fixed point')
        fixed_signal = fi(s)
        fixed_signal = np.array([sample.int[0] for sample in fixed_signal], dtype=np.int16).tobytes()
        fixed_signals.append(fixed_signal)

    with open('fixed_signal', 'w') as fix:
        for sample in range(0, len(fixed_signal), 4):
            fix.write(str(hex(int.from_bytes(fixed_signals[1][sample:sample+4]))))
            fix.write('\n')

    with open('signal_input.bin', 'wb') as sig_file:
        for i in range(0, len(fixed_signal), 4):
            sig_file.write(fixed_signals[0][i:i+4])
            sig_file.write(fixed_signals[1][i:i+4])
            sig_file.write(fixed_signals[2][i:i+4])
            sig_file.write(fixed_signals[3][i:i+4])

        for i in range(0, len(fixed_signal), 4):
            sig_file.write(fixed_signals[0][i:i+4])
            sig_file.write((0).to_bytes(4))
            sig_file.write((0).to_bytes(4))
            sig_file.write((0).to_bytes(4))

        for i in range(0, len(fixed_signal), 4):
            sig_file.write(fixed_signals[0][i:i+4])
            sig_file.write((0).to_bytes(4))
            sig_file.write((0).to_bytes(4))
            sig_file.write((0).to_bytes(4))

        for i in range(0, len(fixed_signal), 4):
            sig_file.write(fixed_signals[0][i:i+4])
            sig_file.write((0).to_bytes(4))
            sig_file.write((0).to_bytes(4))
            sig_file.write((0).to_bytes(4))

if __name__ == '__main__':
    main()