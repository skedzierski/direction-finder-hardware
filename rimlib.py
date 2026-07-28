import struct
import serial
import time
from dataclasses import dataclass


class Status:
    def __init__(self, status_reg):
        self.status = status_reg
        self.id = status_reg & 0xf0
        self.overflow = status_reg & 0x8
        self.proc_finished = status_reg & 0x4
        self.proc_working = status_reg & 0x2
        self.start_proc = status_reg & 0x1
    def __repr__(self):
        return f"Status: id={self.id} ovf={self.overflow}, \
              proc_finished={self.proc_finished} \
              proc_working={self.proc_working} \
              start_proc={self.start_proc}"
    
    def get_raw_status(self):
        return self.status
    
@dataclass
class fft_stats:
    processing_time: float
    data_size: int


class rim_module:
    MEM_SIZE = 4*4096
    TIME_COUNTER_SIZE = 4
    DATA_COUNTER_SIZE = 2
    CK_SUM_SIZE = 2
    END_DATA_CHAR_SIZE = 2
    HEADER_SIZE = 4
    ST_ANS_SIZE = HEADER_SIZE+MEM_SIZE+TIME_COUNTER_SIZE+DATA_COUNTER_SIZE+CK_SUM_SIZE+END_DATA_CHAR_SIZE
    
    def __init__(self, comport: str):
        self.ser = serial.Serial(comport, 115200, timeout=None)
        self.ser.read_all()
        self.summary = []
    
    def read_status(self, bank=0):
        command = f':SR{bank}\r'
        self.ser.write(command.encode('ascii'))
        status = self.ser.read(4)
        ret_status = Status(status[3])
        return ret_status

    def dump_data_memory_to_file(self, bank=0):
        command = f":SU{bank}\r"
        self.ser.write(command.encode("ascii"))
        memorydump = self.ser.read(rim_module.MEM_SIZE+rim_module.HEADER_SIZE+rim_module.END_DATA_CHAR_SIZE)
        with open('memory.bin', 'wb') as f:
            f.write(memorydump[rim_module.HEADER_SIZE:rim_module.MEM_SIZE])

    def dump_results_memory_to_file(self, bank=0):
        command = f":ST{bank}\r"
        self.ser.write(command.encode("ascii"))
        memorydump = self.ser.read(rim_module.MEM_SIZE+rim_module.HEADER_SIZE+rim_module.END_DATA_CHAR_SIZE)
        with open('memory_results.bin', 'wb') as f:
            f.write(memorydump[rim_module.HEADER_SIZE:rim_module.MEM_SIZE])

    def send_data(self, data, bank=0):
        command = f":SD{bank}="
        self.ser.write(command.encode('ascii')+data) # Send samples to compute fft

    def send_result(self, data, bank=0):
        command = f":SE{bank}="
        self.ser.write(command.encode('ascii')+data) # Send samples to compute fft

    def start_fft_computation(self):
        self.ser.write(b':SI\r\r') # Trigger fft computation

    def wait_for_fft(self):
        rdy = self.ser.read(2).decode('ascii')
        assert rdy[0] == 'r', f"received {rdy}"
        print(self.ser.read_all().decode())
        print('FFT result is ready')
        return rdy

    def get_fft_result(self, bank=0, component='amplitude'):
        # Read results
        if component == 'amplitude':
            command = f':ST{bank}\r'
        elif component == 'phase':
            command = f':SP{bank}\r'
        self.ser.write(command.encode('ascii'))
        result = bytearray(self.ser.read(rim_module.ST_ANS_SIZE))
        print(f"Read {len(result)} bytes from result memory")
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
        #assert my_chk_sum == chck_sum
        assert end_data == '[]'
        summary = fft_stats(processing_time, data_counter)
        self.summary.insert(bank, summary)
        return data
    
    def get_energy(self):
        command = ':E\0\0\0'
        self.ser.write(command.encode('ascii'))
        energy_north = []
        energy_south = []
        energy_east = []
        energy_west = []

        end_seq = None
        cn = 0
        while cn < 732:
            cn += 1
            data = self.ser.read(16)
            energy_data_north = data[0:4]
            energy_data_south = data[4:8]
            energy_data_east = data[8:12]
            energy_data_west = data[12:16]
            energy_north.append(struct.unpack('f', energy_data_north))
            energy_south.append(struct.unpack('f', energy_data_south))
            energy_east.append(struct.unpack('f', energy_data_east))
            energy_west.append(struct.unpack('f', energy_data_west))

        command = 'END'
        self.ser.write(command.encode('ascii'))
        data = self.ser.read(2)
        end_seq = data.decode()

        assert end_seq == '[]'

        return (energy_north, energy_south, energy_east, energy_west)
    
    def track_object(self):
        command = ':DOA\r'
        self.ser.write(command.encode('ascii'))
        
        use_cfar = True

        if use_cfar:
            objs_to_track = 16
            recv_data_len = objs_to_track*4+4
            azimuth_start = 0
            azimuth_end = recv_data_len-4
            perf_start = azimuth_end
            perf_end = perf_start+4
        else:
            recv_data_len = 8
            data_offset = 0
            objs_to_track = 1
        
        azimuth = []
        perf = []

        raw_meas = []
        cn = 0
        while cn < 733:
            data = self.ser.read(recv_data_len)
            raw_meas.append(data)
            cn += 1
        
        for sample in raw_meas:
            objs = []
            azimuth_data = sample[azimuth_start:azimuth_end]
            perf_data = sample[perf_start:perf_end]
            for i in range(objs_to_track):
                sample_azimuth = struct.unpack('f', azimuth_data[i*4:(i+1)*4])[0]
                if sample_azimuth > 0:
                    objs.append(sample_azimuth)
            sample_perf = struct.unpack('I', perf_data)[0]/1000.0
            azimuth.append(tuple(objs))
            perf.append(sample_perf)
        
        command = 'END'
        self.ser.write(command.encode('ascii'))
        data = self.ser.read(2)
        end_seq = data.decode()

        assert end_seq == '[]'

        return (azimuth, perf)
    
    def read_data_memory(self, bank=0):
        command = f':SU{bank}\r'
        self.ser.write(command.encode('ascii'))
        result = bytearray(self.ser.read(rim_module.ST_ANS_SIZE))
        return result[4:rim_module.MEM_SIZE+4]
    
    def print_summary(self):
        print('-----------------------------------------------------')
        print('| FFT index | Processing time [ms] | Data count [B] |')
        print('-----------------------------------------------------')
        for i in range(4):
            print(f'|     {i}     |          {self.summary[i].processing_time}      |     {self.summary[i].data_size}      |')
        print('-----------------------------------------------------')
    
    def _get_chk_sum(self, data):
        chk_sum = 0
        for byte in data:
            chk_sum += byte
        chk_sum = chk_sum % 65_536
        return chk_sum