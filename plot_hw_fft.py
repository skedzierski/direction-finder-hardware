import matplotlib.pyplot as plt
import numpy as np

# 1. Define your files and your sampling rate
files = ['spectra/plt_data00.txt', 'spectra/plt_data01.txt', 'spectra/plt_data02.txt', 'spectra/plt_data03.txt']

# REPLACE 1000 with the actual sampling rate of your original signal (in Hz)
sampling_rate = 2e6 

# 2. Set up the 2x2 grid
fig, axes = plt.subplots(nrows=2, ncols=2, figsize=(12, 8))
axes = axes.flatten()

ch = ['N', 'S', 'E', 'W']
for i, file in enumerate(files):
    # 3. Read the amplitude data
    amp = np.loadtxt(file)
    print([i for i in enumerate(amp) if i[1] > 0.5e-5])
    
    # 4. Calculate the frequency axis
    # It starts at 0, ends at (sampling_rate / 2), and has exactly as many points as your data
    freq_axis = np.fft.fftfreq(4096, d=1.0/sampling_rate)
    #freq_axis = np.linspace(0, sampling_rate / 2, len(amp))
    #amp = np.fft.fftshift(amp)
    
    # 5. Plot the data using the new frequency axis
    axes[i].plot(freq_axis, amp, color='b', linewidth=1)
    
    # 6. Format the subplot
    axes[i].set_title(f'Kanał {ch[i]}')
    axes[i].set_xlabel('Częstotliwość [Hz]')
    axes[i].set_ylabel('Amplituda')
    axes[i].grid(True, linestyle='--', alpha=0.7)

# 7. Adjust layout and display
plt.tight_layout()
plt.savefig('amplitude2x2.png')