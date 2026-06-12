import numpy as np

# 1. Define Signal Parameters
sampling_rate = 1000  
frequency = 750       
fft_length = 256     

# 2. Generate Time Vector and Sine Wave
t = np.arange(fft_length) / sampling_rate
sine_wave = np.sin(2 * np.pi * frequency * t)

# 3. Compute the FFT
fft_result = np.fft.fft(sine_wave, n=fft_length)

# 4. Compute the Float Amplitude Spectrum (Positive Frequencies Only)
amplitude_spectrum_float = np.abs(fft_result)[:fft_length // 2]

# 5. Scale and Convert to Integers
# We scale the array so the highest peak equals target_max_int.
# This prevents small amplitudes from dropping to 0.
target_max_int = 10000 
max_val = np.max(amplitude_spectrum_float)

if max_val > 0:
    # Scale, round to nearest whole number, and cast to 64-bit integers
    amplitude_spectrum_int = np.round((amplitude_spectrum_float / max_val) * target_max_int).astype(np.int64)
else:
    # Handle edge case of an empty/zero signal
    amplitude_spectrum_int = amplitude_spectrum_float.astype(np.int64)

# 6. Output to a New-Line Separated Text File
output_filename = "amplitude_spectrum_int.txt"

with open(output_filename, "w") as file:
    for value in amplitude_spectrum_int:
        # Writing as a standard integer string
        file.write(f"{value}\n")

print(f"Success! {len(amplitude_spectrum_int)} integer values saved to '{output_filename}'.")
print(f"Maximum integer value in file: {np.max(amplitude_spectrum_int)}")