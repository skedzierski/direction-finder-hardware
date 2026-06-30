import rimlib
import matplotlib.pyplot as plt
import struct
import rimlib
import numpy as np
import gen_signals

def get_result(k, kind='amplitude'):
    print('Reading spectrum from FPGA')
    data = fpga.get_fft_result(k, kind)

    print('Plotting fft from FPGA')
    result = []
    for j in range(0, len(data), 4):
        result.append(struct.unpack('f', data[j:j+4])[0])

    return result

def plot_result(data, kind='amplitude'):
    #freq = np.fft.fftfreq(4096, d=1/fs)
    freq = np.linspace(0, 4095, 4096)

    # Plotting the spectrum
    plt.figure()
    plt.plot(data)
    plt.title(f'FFT sygnału S{i} z FPGA')
    plt.xlabel('Częstotliwość [MHz]')
    plt.ylabel('Amplituda')
    plt.savefig(f'spectra/fpga_fft{i}{k}.svg', format='svg')

banner = """##################
SoC result receiver
##################
"""
print(banner)

fs = 2e6
fpga = rimlib.rim_module("/dev/ttyACM0")
for i in range(4):
    print('Waiting for fft')
    fpga.start_fft_computation()
    rdy = fpga.wait_for_fft()
    for k in range(4):
        data = get_result(k)
        with open(f'spectra/plt_data{i}{k}.txt', 'w') as file_data:
            for sample in data:
                file_data.write(f"{sample}\n")
        plot_result(data)

    fpga.print_summary()
