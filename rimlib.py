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
    MEM_SIZE = 4*4096
    TIME_COUNTER_SIZE = 4
    DATA_COUNTER_SIZE = 2
    CK_SUM_SIZE = 2
    END_DATA_CHAR_SIZE = 2
    HEADER_SIZE = 4
    ST_ANS_SIZE = HEADER_SIZE+MEM_SIZE+TIME_COUNTER_SIZE+DATA_COUNTER_SIZE+CK_SUM_SIZE+END_DATA_CHAR_SIZE
    
    def __init__(self, comport: str):
        self.ser = serial.Serial(comport, 115200, timeout=2)
    
    def read_status(self):
        self.ser.write(b':SR\r')
        status = self.ser.read(4)
        ret_status = Status(status[3])
        return ret_status

    def dump_data_memory_to_file(self):
        self.ser.write(b':SU\r')
        memorydump = self.ser.read(rim_module.MEM_SIZE+rim_module.HEADER_SIZE+rim_module.END_DATA_CHAR_SIZE)
        with open('memory.bin', 'wb') as f:
            f.write(memorydump[rim_module.HEADER_SIZE:rim_module.MEM_SIZE])

    def dump_results_memory_to_file(self):
        self.ser.write(b':ST\r')
        memorydump = self.ser.read(rim_module.MEM_SIZE+rim_module.HEADER_SIZE+rim_module.END_DATA_CHAR_SIZE)
        with open('memory_results.bin', 'wb') as f:
            f.write(memorydump[rim_module.HEADER_SIZE:rim_module.MEM_SIZE])

    def send_data(self, data, bank=0):
        self.ser.write(b':SD='+data) # Send samples to compute fft

    def start_fft_computation(self):
        self.ser.write(b':SI\r') # Trigger fft computation

    def get_fft_result(self):
        # Read results
        self.ser.write(b':ST\r')
        result = bytearray(self.ser.read(rim_module.ST_ANS_SIZE))
        print(f"Read {len(result)} bytes", f"expected {rim_module.ST_ANS_SIZE} bytes")
        begin_data = 0
        end_data = rim_module.HEADER_SIZE
        header = result[begin_data:end_data].decode()
        
        begin_data = end_data
        end_data += rim_module.MEM_SIZE
        data = result[begin_data:end_data]

        begin_data = end_data
        end_data += rim_module.TIME_COUNTER_SIZE
        processing_time = struct.unpack('I', result[begin_data:end_data])[0]
        
        begin_data = end_data
        end_data += rim_module.DATA_COUNTER_SIZE
        data_counter = struct.unpack('H',result[begin_data:end_data])[0]
        
        begin_data = end_data
        end_data += rim_module.CK_SUM_SIZE
        chck_sum = struct.unpack('H', result[begin_data:end_data])[0]
        my_chk_sum = self._get_chk_sum(result[4:len(result)-4])
        
        begin_data = end_data
        end_data += rim_module.DATA_COUNTER_SIZE
        end_data = result[begin_data:end_data].decode()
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