import serial
from scipy import signal
import numpy as np
import matplotlib.pyplot as plt
import time
import cmath
import struct

def read_status():
    ser.write(b':SR\r')
    status = ser.read(4)
    return status

def send_data(data):
    ser.write(b':SD='+data) # Send samples to compute fft

def start_fft_computation():
    ser.write(b':SI\r') # Trigger fft computation

def get_fft_result():
    # Read results
    ser.write(b':ST\r')
    result = bytearray(ser.read(4+2048+4+2+2+2))
    header = result[0:4].decode()
    data = result[4:2052]
    processing_time = struct.unpack('I', result[2052:2056])[0]
    data_counter = struct.unpack('H',result[2056:2058])[0]
    chck_sum = struct.unpack('H', result[2058:2060])[0]
    end_data = result[2060:2062].decode()

    assert header == 'D10:'
    assert end_data == '[]'
    print(f'Processing time={processing_time*10}ns')
    print(f'Data counter={data_counter}')
    return data


    

t = np.linspace(0, 1, 512, endpoint=False)
S = signal.square(2 * np.pi * 5 * t)
S = S.astype(np.int16)
# plt.plot(t, S,'b')
# plt.ylim(-2, 2)
# plt.grid()
# plt.show()

ser = serial.Serial('COM10', 115200, timeout=1)


print(read_status())

fixed_signal = S.tobytes()

send_data(fixed_signal)
start_fft_computation()

time.sleep(0.001)

data = get_fft_result()

data2 = get_fft_result()

assert data == data2


spectrum = []
for i in range(0, len(data), 4):
    imag = struct.unpack('e', data[i:i+2])[0]
    real = struct.unpack('e', data[i+2:i+4])[0]
    cmpl = complex(real, imag)
    spectrum.append(abs(cmpl))

plt.plot(t, spectrum, 'b')
plt.show()

