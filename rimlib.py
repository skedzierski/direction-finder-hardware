import struct
import serial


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

class rim_module:
    def __init__(self, comport: str):
        self.ser = serial.Serial(comport, 115200)
    
    def read_status(self):
        self.ser.write(b':SR\r')
        status = self.ser.read(4)
        ret_status = Status(status[3])
        return ret_status

    def dump_data_memory_to_file(self):
        self.ser.write(b':SU\r')
        memorydump = self.ser.read(4+4096+4+2+2+2)
        with open('memory.bin', 'wb') as f:
            f.write(memorydump[4:4100])

    def dump_results_memory_to_file(self):
        self.ser.write(b':ST\r')
        memorydump = self.ser.read(4+4096+4+2+2+2)
        with open('memory_results.bin', 'wb') as f:
            f.write(memorydump[4:4100])

    def send_data(self, data):
        self.ser.write(b':SD='+data) # Send samples to compute fft

    def start_fft_computation(self):
        self.ser.write(b':SI\r') # Trigger fft computation

    def get_fft_result(self):
        # Read results
        self.ser.write(b':ST\r')
        result = bytearray(self.ser.read(4+4096+4+2+2+2))
        print(f"Read {len(result)} bytes")
        header = result[0:4].decode()
        data = result[4:4100]
        processing_time = struct.unpack('I', result[4100:4104])[0]
        data_counter = struct.unpack('H',result[4104:4106])[0]
        chck_sum = struct.unpack('H', result[4106:4108])[0]
        my_chk_sum = self._get_chk_sum(result[4:len(result)-4])
        end_data = result[4108:4110].decode()
        assert header == 'D10:'
        assert my_chk_sum == chck_sum
        assert end_data == '[]'
        print(f'Processing time={processing_time/10}us')
        print(f'Data counter={data_counter}')
        return data
    
    def _get_chk_sum(self, data):
        chk_sum = 0
        for byte in data:
            chk_sum += byte
        chk_sum = chk_sum % 65_536
        return chk_sum