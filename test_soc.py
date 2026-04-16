import rimlib
import matplotlib.pyplot as plt
import struct
import rimlib
import numpy as np
import gen_signals

fs = gen_signals.fs
fpga = rimlib.rim_module("/dev/ttyACM0")
for i in range(4):
    print('Waiting for fft')
    fpga.start_fft_computation()
    rdy = fpga.wait_for_fft()
    for k in range(4):
        print('Reading result from FPGA')
        data = fpga.get_fft_result(k)

        print('Plotting fft from FPGA')
        spectrum = []
        for j in range(0, len(data), 4):
            spectrum.append(struct.unpack('f', data[j:j+4])[0])

        freq = np.fft.fftfreq(4096, d=1/fs)

        hw_fft_result = np.array(spectrum)

        # Plotting the spectrum
        plt.figure()
        plt.plot(freq, hw_fft_result)
        plt.title(f'FFT sygnału S{i} z FPGA')
        plt.xlabel('Częstotliwość [Hz]')
        plt.ylabel('Amplituda')
        plt.savefig(f'spectra/fpga_fft{i}{k}.svg', format='svg')


fpga.print_summary()
