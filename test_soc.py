import rimlib
import matplotlib.pyplot as plt
import struct
import rimlib
import numpy as np
import gen_signals

banner = """##################
SoC result receiver
##################
"""
print(banner)

fs = gen_signals.fs
fpga = rimlib.rim_module("/dev/ttyACM0")
for i in range(4):
    print('Waiting for fft')
    fpga.start_fft_computation()
    rdy = fpga.wait_for_fft()
    for k in range(4):
        print('Reading spectrum from FPGA')
        data = fpga.get_fft_result(k, 'amplitude')

        print('Plotting fft from FPGA')
        spectrum = []
        for j in range(0, len(data), 4):
            spectrum.append(struct.unpack('f', data[j:j+4])[0])

        print('Reading phase from FPGA')
        data = fpga.get_fft_result(k, 'phase')
        phase = []
        for j in range(0, len(data), 4):
            phase.append(struct.unpack('f', data[j:j+4])[0])

        freq = np.fft.fftfreq(4096, d=1/fs)

        hw_spectrum = np.array(spectrum)
        phase_cleaned = np.where(hw_spectrum > 1e-2, phase, 0)

        # Plotting the spectrum
        plt.figure()
        plt.plot(freq, spectrum)
        plt.title(f'FFT sygnału S{i} z FPGA')
        plt.xlabel('Częstotliwość [Hz]')
        plt.ylabel('Amplituda')
        plt.savefig(f'spectra/fpga_fft{i}{k}.svg', format='svg')
    fpga.print_summary()
