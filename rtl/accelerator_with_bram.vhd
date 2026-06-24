library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use IEEE.numeric_std.all;
use ieee.math_real.all;

entity accelerator_with_bram is
  generic (
    CFAR_ADDR_WIDTH: natural := 3;
    CFAR_FIFO_LEN: natural := 4
  );
  port (
    clk: in std_logic;
    rst: in std_logic;

    --AXI-Stream slave interface for accelerator
    axis_tdata: in std_logic_vector(31 downto 0);
    axis_tvalid: in std_logic;
    axis_tready: out std_logic;
    axis_tlast: in std_logic;

    -- Bram output data port
    bram_clk: in std_logic;
    bram_we_in: in std_logic_vector(0 downto 0);
    bram_rst: in std_logic;
    bram_en: in std_logic;
    bram_addr_in: std_logic_vector(14 downto 0) ;
    bram_din_in: std_logic_vector(31 downto 0) ;
    bram_dout_out: out std_logic_vector(31 downto 0);

    -- Accelerator control signals
    proc_finished_o: out std_logic;
    cpu_copied_result: in std_logic;
    finder_max_val_o: out std_logic_vector(31 downto 0);
    --finder_max_addr_o: out std_logic_vector(11 downto 0);

    cfar_scaling_factor: in std_logic_vector(15 downto 0);
    cfar_modality: in std_logic_vector(1 downto 0);
    cfar_fifo_pop: in std_logic;
    cfar_fifo_has_data: out std_logic;
    threshold_sample_addr: out std_logic_vector(11 downto 0);
    select_threshold_method: in std_logic;

    led_out: out std_logic
  ) ;
end accelerator_with_bram;

architecture rtl of accelerator_with_bram is

ATTRIBUTE X_INTERFACE_INFO : string;
ATTRIBUTE X_INTERFACE_INFO OF bram_addr_in: SIGNAL IS "xilinx.com:interface:bram:1.0 BRAM_PORTA ADDR";
ATTRIBUTE X_INTERFACE_INFO OF bram_clk: SIGNAL IS "xilinx.com:interface:bram:1.0 BRAM_PORTA CLK";
ATTRIBUTE X_INTERFACE_INFO OF bram_din_in: SIGNAL IS "xilinx.com:interface:bram:1.0 BRAM_PORTA DIN";
ATTRIBUTE X_INTERFACE_INFO OF bram_dout_out: SIGNAL IS "xilinx.com:interface:bram:1.0 BRAM_PORTA DOUT";
ATTRIBUTE X_INTERFACE_INFO OF bram_en: SIGNAL IS "xilinx.com:interface:bram:1.0 BRAM_PORTA EN";
ATTRIBUTE X_INTERFACE_INFO OF bram_rst: SIGNAL IS "xilinx.com:interface:bram:1.0 BRAM_PORTA RST";
ATTRIBUTE X_INTERFACE_INFO OF bram_we_in: SIGNAL IS "xilinx.com:interface:bram:1.0 BRAM_PORTA WE";

COMPONENT fft_lab5
  PORT (
    aclk : IN STD_LOGIC;
    s_axis_config_tdata : IN STD_LOGIC_VECTOR(7 DOWNTO 0);
    s_axis_config_tvalid : IN STD_LOGIC;
    s_axis_config_tready : OUT STD_LOGIC;
    s_axis_data_tdata : IN STD_LOGIC_VECTOR(31 DOWNTO 0);
    s_axis_data_tvalid : IN STD_LOGIC;
    s_axis_data_tready : OUT STD_LOGIC;
    s_axis_data_tlast : IN STD_LOGIC;
    m_axis_data_tdata : OUT STD_LOGIC_VECTOR(63 DOWNTO 0);
    m_axis_data_tvalid : OUT STD_LOGIC;
    m_axis_data_tready : IN STD_LOGIC;
    m_axis_data_tlast : OUT STD_LOGIC;
    event_frame_started : OUT STD_LOGIC;
    event_tlast_unexpected : OUT STD_LOGIC;
    event_tlast_missing : OUT STD_LOGIC;
    event_status_channel_halt : OUT STD_LOGIC;
    event_data_in_channel_halt : OUT STD_LOGIC;
    event_data_out_channel_halt : OUT STD_LOGIC 
  );
END COMPONENT;

COMPONENT fft_result_ram
  PORT (
    clka : IN STD_LOGIC;
    ena : IN STD_LOGIC;
    wea : IN STD_LOGIC_VECTOR(0 DOWNTO 0);
    addra : IN STD_LOGIC_VECTOR(11 DOWNTO 0);
    dina : IN STD_LOGIC_VECTOR(63 DOWNTO 0);
    douta : OUT STD_LOGIC_VECTOR(63 DOWNTO 0);
    clkb : IN STD_LOGIC;
    enb : IN STD_LOGIC;
    web : IN STD_LOGIC_VECTOR(0 DOWNTO 0);
    addrb : IN STD_LOGIC_VECTOR(12 DOWNTO 0);
    dinb : IN STD_LOGIC_VECTOR(31 DOWNTO 0);
    doutb : OUT STD_LOGIC_VECTOR(31 DOWNTO 0) 
  );
END COMPONENT;

signal s_axis_tready: std_logic;

-- Sygna�y dla testowego algorytmu przetwarzania danych
type typy_stanow is (IDLE, RD_DAT, WR_DAT); 
signal stan_alg: typy_stanow;  -- maszyna stanu do odczytywania i zapisywania danych

signal rd_data_cnt : natural; -- licznik wpisanych s��w wyniku

-- Sygna�y do komunikacji z algorytmem przetwarzania danych
signal RESULT_WR: STD_LOGIC; -- sygna� odczytuj�cy s�owo z dout_data (zezwala na podanie nast�pnego s�owa)
signal processing_start, proc_working_reg, PROC_FINISHED, delay_enable: std_logic;

signal RESULT_DATA, fft_dout : STD_LOGIC_VECTOR(63 downto 0); -- 32-bitowy wynik przys�any z algorytmu
signal proc_working: std_logic;
signal fft_din: std_logic_vector(31 downto 0) ;
signal start_proc: std_logic;
signal src_rd, fft_rdy, acc_ready: std_logic;

-- Sygnały do sterowania pamięcią wejściową
signal result_cnt : std_logic_vector(15 downto 0);
signal wr_data_cnt: std_logic_vector(15 downto 0);

-- Sygnały do sterowania pamięcią wyjściową
signal wr_ptr_result: std_logic_vector(11 downto 0);
signal wr_gated: std_logic;

signal div_cnt: natural;
constant div_cnt_max: natural := 30_000_000;
--constant div_cnt_max: natural := 100;
signal s_led_out: std_logic;

-- Sygnały modułu znajdującego prążki
signal s_magnitude: std_logic_vector(31 downto 0);
signal finder_max_val: std_logic_vector(31 downto 0);
signal finder_max_addr: std_logic_vector(11 downto 0);
signal magnitude_valid: std_logic;

-- Sygnały modułu cfar
signal mag_over_threshold, cfar_over_valid, cfar_rst: std_logic;

constant CFAR_MEM_LEN: natural := 2**CFAR_ADDR_WIDTH;
type cfar_mem_t is array(0 to CFAR_MEM_LEN-1) of std_logic_vector(11 downto 0);
signal cfar_addr: cfar_mem_t;
signal cfar_wr_ptr, cfar_rd_ptr: std_logic_vector(CFAR_ADDR_WIDTH-1 downto 0);
signal s_cfar_fifo_has_data: std_logic;

--Moduł znajdujący prążki wprowadza opóźnienie wynoszące DELAY_LEN cykli zegara
--dlatego trzeba opóźnić sygnał o tyle cykli sygnał PROC_FINISHED
constant CFAR_CORE_DELAY: integer := 3;
constant MAG_CORE_DELAY: integer := 5;
constant DELAY_LEN: integer := MAG_CORE_DELAY+CFAR_CORE_DELAY;
signal delay: std_logic_vector(0 to DELAY_LEN-1);
signal mag_delay: std_logic_vector(0 to MAG_CORE_DELAY-1);


ATTRIBUTE MARK_DEBUG : STRING;
-- ATTRIBUTE MARK_DEBUG OF stan_alg : SIGNAL IS "true";
-- ATTRIBUTE MARK_DEBUG OF src_rd : SIGNAL IS "true";
-- ATTRIBUTE MARK_DEBUG OF result_data : SIGNAL IS "true";
-- ATTRIBUTE MARK_DEBUG OF result_wr : SIGNAL IS "true";
-- ATTRIBUTE MARK_DEBUG OF fft_rdy : SIGNAL IS "true";
-- ATTRIBUTE MARK_DEBUG OF proc_working : SIGNAL IS "true";
-- ATTRIBUTE MARK_DEBUG OF wr_data_cnt : signal is "true";
-- ATTRIBUTE MARK_DEBUG OF result_cnt : signal is "true";
-- ATTRIBUTE MARK_DEBUG OF acc_ready : signal is "true";
-- ATTRIBUTE MARK_DEBUG OF cpu_copied_result: signal is "true";
-- ATTRIBUTE MARK_DEBUG OF start_proc: signal is "true";
-- ATTRIBUTE MARK_DEBUG OF PROC_FINISHED: signal is "true";
-- ATTRIBUTE MARK_DEBUG OF PROC_WORKING_REG: signal is "true";
-- ATTRIBUTE MARK_DEBUG OF delay: signal is "true";
-- ATTRIBUTE MARK_DEBUG OF delay_enable: signal is "true";
ATTRIBUTE MARK_DEBUG OF cfar_rd_ptr: SIGNAL IS "true";
ATTRIBUTE MARK_DEBUG OF cfar_wr_ptr: SIGNAL IS "true";

begin

memory_output: fft_result_ram
port map(
    clka => clk,
    ena => '1',
    wea => (others => wr_gated),
    addra => wr_ptr_result,
    dina => result_data,
    douta => open,

    clkb => clk,
    enb => '1',
    web => bram_we_in,
    addrb => bram_addr_in(14 downto 2),
    dinb => bram_din_in,
    doutb => bram_dout_out
);

-- zabezpieczenie przed nadpisaniem pami�ci wynik�w: pozwala wpisa� tylko 4096 s�owa do pami�ci BRAM
wr_gated <= result_wr when result_cnt(15 downto 12)="0000" else '0'; 

wr_ptr_result <= result_cnt(11 downto 0);

blok_fft : fft_lab5
  PORT MAP (
    aclk => CLK,
    s_axis_config_tdata => (others => '0'),
    s_axis_config_tvalid => '0',
    s_axis_config_tready => open,
    
    s_axis_data_tdata => fft_din,
    s_axis_data_tvalid => src_rd,
    s_axis_data_tready => fft_rdy,    
    s_axis_data_tlast => '0',
    
    m_axis_data_tdata => FFT_DOUT,
    m_axis_data_tvalid => RESULT_WR,
    m_axis_data_tready => PROC_WORKING,
    m_axis_data_tlast => open
);

fft_din <= axis_tdata;
src_rd <= axis_tvalid and acc_ready;
s_axis_tready <= fft_rdy and acc_ready;
axis_tready <= s_axis_tready;

result_data <= fft_dout;

mag16_0: entity work.mag16
port map(
  clk => clk,
  rst => rst,
  in_re => fft_dout(31 downto 0),
  in_im => fft_dout(63 downto 32),
  mag_out => s_magnitude
);

cfar_inst: entity work.cfar
generic map(
  REFERENCE_WINDOW_LEN => 32,
  GUARD_CELLS_NUMBER => 8
)
port map(
  clk => clk,
  rst => cfar_rst,

  axis_tdata => s_magnitude,
  axis_tvalid => '1',
  axis_tready => open,

  select_modality => cfar_modality,
  scaling_factor => cfar_scaling_factor,

  is_over_threshold => mag_over_threshold,
  passed_valid => cfar_over_valid
);

threshold_sample_addr <= finder_max_addr when select_threshold_method = '0' else cfar_addr(to_integer(unsigned(cfar_rd_ptr)));

write_peak_addr: process(clk, rst)
begin
  if rst = '1' then
    for ii in 0 to CFAR_MEM_LEN-1 loop
      cfar_addr(ii) <= (others => '0');
    end loop;
    cfar_wr_ptr <= (others => '0');
    cfar_rd_ptr <= (others => '0');
  elsif rising_edge(clk) then
    if cfar_over_valid = '1' and mag_over_threshold = '1' then
      if cfar_wr_ptr < CFAR_FIFO_LEN then
        cfar_addr(to_integer(unsigned(cfar_wr_ptr))) <= wr_ptr_result-DELAY_LEN;
        cfar_wr_ptr <= cfar_wr_ptr + 1;
      end if;
    end if;
    if cfar_fifo_pop = '1' then
      if cfar_rd_ptr < CFAR_FIFO_LEN and s_cfar_fifo_has_data = '1' then
        cfar_rd_ptr <= cfar_rd_ptr + 1;
      end if;
    end if;
    if start_proc = '1' then
      cfar_wr_ptr <= (others => '0');
      cfar_rd_ptr <= (others => '0');
    end if;
  end if;
end process;
s_cfar_fifo_has_data <= '1' when cfar_rd_ptr < cfar_wr_ptr else '0';
cfar_fifo_has_data <= s_cfar_fifo_has_data;

cycle_counter: process(clk, rst) 
begin
  if rst = '1' then
        result_cnt <= (others => '0');
        wr_data_cnt <= (others => '0');
        acc_ready <= '0';
        finder_max_val <= (others => '0');
        finder_max_addr <= (others => '0');
  elsif rising_edge(clk) then
    -- Zliczanie liczby wpisanych s��w wyniku (i adresowanie pami�ci)
    if result_wr='1' and proc_working = '1' then
      if result_cnt/=X"FFFF" then -- licznik result_cnt zlicza tylko do 64k !
          result_cnt <= result_cnt + 1;
          if s_magnitude > finder_max_val then
            finder_max_val <= s_magnitude;
            finder_max_addr <= wr_ptr_result-3;
          end if;
      end if;
    elsif cpu_copied_result = '1' then
      result_cnt <= (others => '0');	
    end if;

    -- Zliczanie liczby wpisanych słów danych i adresowanie pamięci
    if wr_data_cnt < 4096 then
      if axis_tvalid = '1' and s_axis_tready = '1' then
        wr_data_cnt <= wr_data_cnt + 1;
      end if;
    elsif cpu_copied_result = '1' then
      wr_data_cnt <= (others => '0');
    end if;

    if wr_data_cnt < 4096 and stan_alg=RD_DAT then
      acc_ready <= '1';
    else
      acc_ready <= '0';
    end if;
  end if;
end process;

processing_start <= cpu_copied_result;
finder_max_val_o <= finder_max_val;

handshake: process(clk, rst)
begin
  if RST='1' then
    START_PROC  <= '0';
    PROC_WORKING_REG  <= '0';
    PROC_FINISHED  <= '0';
    delay_enable <= '1';
  elsif rising_edge(clk) then
    if processing_start = '1' then
      START_PROC  <= '1';
      PROC_WORKING_REG  <= '0';
      PROC_FINISHED  <= '0';	
    elsif PROC_WORKING ='1' then
      START_PROC  <= '0';
      PROC_WORKING_REG  <= '1';
    elsif PROC_WORKING = '0' and PROC_WORKING_REG ='1' then
      PROC_WORKING_REG  <= '0';
      PROC_FINISHED  <= '1';
    end if;
    
    if delay(DELAY_LEN-1) = '1' then
      delay_enable <= '0';
    else
      delay_enable <= '1';
    end if;
  end if; -- RST/CLK
end process;

ready_delay: process(clk, rst)
begin
  if rst = '1' then
    delay <= (others => '0');
  elsif rising_edge(clk) then
    delay(0) <= PROC_FINISHED;
    for i in 1 to DELAY_LEN-1 loop
      delay(i) <= delay(i-1);
    end loop;
    
    -- mag_delay(0) <= PROC_FINISHED;
    -- for i in 1 to MAG_CORE_DELAY-1 loop
    --   mag_delay(i) <= mag_delay(i-1);
    -- end loop;
  end if;
end process ready_delay;
proc_finished_o <= delay(DELAY_LEN-1) when delay_enable = '1' else PROC_FINISHED;
--magnitude_valid <= mag_delay(MAG_CORE_DELAY-1) when delay_enable = '1' else PROC_FINISHED;

--------------------------------------------------------------------------------
-- Automat do sterowania prac� modu�u FFT
--------------------------------------------------------------------------------
fill_mem: process (RST, clk)
begin
if RST='1' then -- zerowanie automatu
  stan_alg <= IDLE; 
    PROC_WORKING<='0';
    rd_data_cnt<=0;
    cfar_rst <= '1';
--	SRC_RD <= '0';
--	RESULT_DATA <= x"0000";
--	RESULT_WR<='0';
elsif rising_edge(clk) then
	
   if stan_alg=IDLE then -- oczekiwanie na sygna� START dla algorytmu
   cfar_rst <= '0';
		if START_PROC='1' then -- Uruchomienie p�tli algorytmu	
      PROC_WORKING<='1'; -- sygnalizacja dzia�ania algorytmu
      rd_data_cnt<=0;
      --				SRC_RD <= '1'; 
      stan_alg<=RD_DAT; 
		else	-- oczekiwanie na sygna� START w bezczynno�ci
      PROC_WORKING<='0';	
      --				SRC_RD <= '0';
--				RESULT_WR<='0';
		end if; 
  elsif stan_alg=RD_DAT then -- Odczytanie s�owa z pami�ci danych i wykonywanie "przetwarzania danych"		
--		SRC_RD <= '0';
--		stan_alg<=WR_DAT;
--		RESULT_WR<='1'; -- w nast. cyklu zegara nast�pi wpis s�owa RESULT_DATA do pami�ci wynik�w		
--	elsif stan_alg=WR_DAT then -- Wpisanie s�owa do pami�ci wynik�w		
--			RESULT_WR<='0'; -- ju� dokonano wpisu s�owa do pami�ci wynik�w
      if RESULT_WR='1' then-- je�li dokonano wpisu s�owa do pami�ci wynik�w:			
			if rd_data_cnt=4095  then -- czy koniec pracy algorytmu?			 	
			         stan_alg<=IDLE;
			         PROC_WORKING<='0';  																						
			else 
        rd_data_cnt<=rd_data_cnt+1; -- pobranie nast�pnego s�owa danych w kolejnym cyklu zegara
				stan_alg<=RD_DAT; 
--					SRC_RD <= '1';
			end if; -- if rd_data_cnt
		 end if;-- RESULT_WR	
		
	else 
    stan_alg <= IDLE;
    cfar_rst <= '1';
	end if; -- stan
	
end if; -- RST/CLK

end process;

div: process(clk, rst) is
begin
  if rst = '1' then
    div_cnt <= 0;
    s_led_out <= '0';
  elsif rising_edge(clk) then
    if div_cnt = div_cnt_max then
      s_led_out <= not s_led_out;
      div_cnt <= 0;
    else
      div_cnt <= div_cnt + 1;
    end if;
  end if;
end process;
led_out <= s_led_out;

end architecture;-- rtl