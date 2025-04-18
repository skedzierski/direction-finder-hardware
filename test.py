import serial
from scipy import signal
from numfi import numfi as fi
import numpy as np
import matplotlib.pyplot as plt
import time
import cmath
import struct
from dataclasses import dataclass

class Status:
    def __init__(self, status_reg):
        self.overflow = status_reg & 0x8
        self.proc_finished = status_reg & 0x4
        self.proc_working = status_reg & 0x2
        self.start_proc = status_reg & 0x1
    def __repr__(self):
        return f"Status: ovf={self.overflow}, \
              proc_finished={self.proc_finished} \
              proc_working={self.proc_working} \
              start_proc={self.start_proc}"

def read_status():
    ser.write(b':SR\r')
    status = ser.read(4)
    ret_status = Status(status[3])
    return ret_status

def dump_data_memory_to_file():
    ser.write(b':SU\r')
    memorydump = ser.read(4+4096+4+2+2+2)
    with open('memory.bin', 'wb') as f:
        f.write(memorydump[4:4100])

def dump_results_memory_to_file():
    ser.write(b':ST\r')
    memorydump = ser.read(4+4096+4+2+2+2)
    with open('memory_results.bin', 'wb') as f:
        f.write(memorydump[4:4100])

def send_data(data):
    ser.write(b':SD='+data) # Send samples to compute fft

def start_fft_computation():
    ser.write(b':SI\r') # Trigger fft computation

def get_fft_result():
    # Read results
    ser.write(b':ST\r')
    result = bytearray(ser.read(4+4096+4+2+2+2))
    print(f"Read {len(result)} bytes")
    header = result[0:4].decode()
    data = result[4:4100]
    processing_time = struct.unpack('I', result[4100:4104])[0]
    data_counter = struct.unpack('H',result[4104:4106])[0]
    chck_sum = struct.unpack('H', result[4106:4108])[0]
    end_data = result[4108:4110].decode()
    assert header == 'D10:'
    assert end_data == '[]'
    print(f'Processing time={processing_time/10}us')
    print(f'Data counter={data_counter}')
    return data


# Generating a sample musical note signal
fs = 512  # Sampling frequency (Hz)
duration = 1  # seconds
frequency = 5  # A4 note frequency (Hz)
t = np.linspace(0, duration, int(fs * duration), endpoint=False)
S = signal.square(2 * np.pi * frequency * t)

plt.plot(t, S,'b')
plt.ylim(-2, 2)
plt.grid()

# Applying FFT
fft_result = np.fft.fft(S)
freq = np.fft.fftfreq(t.shape[-1], d=1/fs)

# Plotting the spectrum
plt.figure()
plt.plot(freq, np.abs(fft_result))
plt.title('FFT of a square wave')
plt.xlabel('Frequency (Hz)')
plt.ylabel('Amplitude')

for i in range(0, 2*len(S), 2):
    S = np.insert(S, i, 0)

fixed_signal = fi(S)
fixed_signal = np.array([sample.int[0] for sample in fixed_signal], dtype=np.int16).tobytes()
    
ser = serial.Serial('COM10', 115200, timeout=1)
send_data(fixed_signal)
start_fft_computation()

is_proc_finished = read_status().proc_finished

while not is_proc_finished:
    status = read_status()
    print(status)
    is_proc_finished = status.proc_finished

data = get_fft_result()

spectrum = []
for i in range(0, len(data), 4):
    imag = struct.unpack('h', data[i:i+2])[0] / 2**15
    real = struct.unpack('h', data[i+2:i+4])[0] / 2**15
    cmpl = complex(real, imag)
    spectrum.append(abs(cmpl))

print(f"Len of spectrum={len(spectrum)}")
with open('spectrum.log', 'w') as f:
    for sample in spectrum:
        f.write(str(sample))
        f.write('\n')

freq = np.fft.fftfreq(1024, d=1/fs)

hw_fft_result = np.array(spectrum)

# Plotting the spectrum
plt.figure()
plt.plot(freq, np.abs(hw_fft_result))
plt.title('FFT of square wave from FPGA')
plt.xlabel('Frequency (Hz)')
plt.ylabel('Amplitude')
plt.show()
