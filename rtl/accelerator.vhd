library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all ; 
use ieee.std_logic_unsigned.all ;
use work.rim.all;

entity accelerator is
  generic(
    FFTS_NUM: natural := 4
  );
  port (
    clk: in std_logic;
    rst: in std_logic;
    START_PROC: in STD_LOGIC_VECTOR(0 to FFTS_NUM-1);
    FFT_RFD: out STD_LOGIC_VECTOR(0 to FFTS_NUM-1);
    FFT_DIN: in STD_LOGIC_2D_VECTOR (0 to FFTS_NUM-1)(31 downto 0);
    FFT_DOUT: out STD_LOGIC_2D_VECTOR (0 to FFTS_NUM-1)(31 downto 0);
    RESULT_WR: out STD_LOGIC_VECTOR(0 to FFTS_NUM-1);
    PROC_WORKING: out STD_LOGIC_VECTOR(0 to FFTS_NUM-1)
  ) ;
end accelerator;

architecture rtl of accelerator is

COMPONENT fft_lab5
  PORT (
    aclk : IN STD_LOGIC;
    s_axis_config_tdata : IN STD_LOGIC_VECTOR(15 DOWNTO 0);
    s_axis_config_tvalid : IN STD_LOGIC;
    s_axis_config_tready : OUT STD_LOGIC;
    s_axis_data_tdata : IN STD_LOGIC_VECTOR(31 DOWNTO 0);
    s_axis_data_tvalid : IN STD_LOGIC;
    s_axis_data_tready : OUT STD_LOGIC;
    s_axis_data_tlast : IN STD_LOGIC;
    m_axis_data_tdata : OUT STD_LOGIC_VECTOR(31 DOWNTO 0);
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

-- Sygna�y dla testowego algorytmu przetwarzania danych
type typy_stanow is (IDLE, RD_DAT, WR_DAT); 
type typy_stanow_vec is array (natural range <>) of typy_stanow;
signal stan_alg: typy_stanow_vec(0 to FFTS_NUM-1);  -- maszyna stanu do odczytywania i zapisywania danych

type natural_vec is array(natural range <>) of integer range 0 to 4095;
signal cnt_data : natural_vec(0 to FFTS_NUM-1); -- licznik wpisanych s��w wyniku

-- Sygna�y do komunikacji z algorytmem przetwarzania danych

signal SRC_RD : STD_LOGIC_VECTOR(0 to FFTS_NUM-1); -- sygna� odczytuj�cy s�owo z dout_data (zezwala na podanie nast�pnego s�owa)

signal RESULT_DATA : STD_LOGIC_2D_VECTOR (0 to FFTS_NUM-1)(31 downto 0); -- 32-bitowy wynik przys�any z algorytmu

ATTRIBUTE MARK_DEBUG : STRING;
-- ATTRIBUTE MARK_DEBUG OF stan_alg : SIGNAL IS "true";
-- ATTRIBUTE MARK_DEBUG OF SRC_DATA : SIGNAL IS "true";
-- ATTRIBUTE MARK_DEBUG OF src_rd : SIGNAL IS "true";
-- ATTRIBUTE MARK_DEBUG OF result_data : SIGNAL IS "true";
-- ATTRIBUTE MARK_DEBUG OF result_wr : SIGNAL IS "true";
-- ATTRIBUTE MARK_DEBUG OF fft_rfd : SIGNAL IS "true";
-- ATTRIBUTE MARK_DEBUG OF fft_din : SIGNAL IS "true";
-- ATTRIBUTE MARK_DEBUG OF fft_dout : SIGNAL IS "true";
-- ATTRIBUTE MARK_DEBUG OF proc_working : SIGNAL IS "true";
-- ATTRIBUTE MARK_DEBUG OF s_clk : SIGNAL IS "true";

begin

gen_fft: for ii in 0 to FFTS_NUM-1 generate
blok_fft : fft_lab5
  PORT MAP (
    aclk => CLK,
    s_axis_config_tdata => X"0000",
    s_axis_config_tvalid => '0',
    s_axis_config_tready => open,
    
    s_axis_data_tdata => FFT_DIN(ii),
    s_axis_data_tvalid => SRC_RD(ii),
    s_axis_data_tready => FFT_RFD(ii),    
    s_axis_data_tlast => '0',
    
    m_axis_data_tdata => FFT_DOUT(ii),
    m_axis_data_tvalid => RESULT_WR(ii),
    m_axis_data_tready => PROC_WORKING(ii),
    m_axis_data_tlast => open
);    
--    event_frame_started => open,
--    event_tlast_unexpected => open,
--    event_tlast_missing => open,   
--    event_status_channel_halt => open,
--    event_data_in_channel_halt => open,
--    event_data_out_channel_halt => open
--  );


 SRC_RD(ii) <= FFT_RFD(ii) and PROC_WORKING(ii);

 end generate gen_fft;

 --------------------------------------------------------------------------------
-- Automat do sterowania prac� modu�u FFT
--------------------------------------------------------------------------------
gen_fill_mem: for ii in 0 to FFTS_NUM-1 generate

fill_mem: process (RST, clk)
begin
if RST='1' then -- zerowanie automatu
  stan_alg(ii) <= IDLE; 
    PROC_WORKING(ii)<='0';
    cnt_data(ii)<=0;
--	SRC_RD <= '0';
--	RESULT_DATA <= x"0000";
--	RESULT_WR<='0';
elsif rising_edge(clk) then
	
   if stan_alg(ii)=IDLE then -- oczekiwanie na sygna� START dla algorytmu		
		if START_PROC(ii)='1' then -- Uruchomienie p�tli algorytmu	
        PROC_WORKING(ii)<='1'; -- sygnalizacja dzia�ania algorytmu
				cnt_data(ii)<=0;
--				SRC_RD <= '1'; 
				stan_alg(ii)<=RD_DAT; 
		else	-- oczekiwanie na sygna� START w bezczynno�ci
				PROC_WORKING(ii)<='0';
--				SRC_RD <= '0';
--				RESULT_WR<='0';
		end if;

	elsif stan_alg(ii)=RD_DAT then -- Odczytanie s�owa z pami�ci danych i wykonywanie "przetwarzania danych"		
--		SRC_RD <= '0';
--		stan_alg(ii)<=WR_DAT;
--		RESULT_WR<='1'; -- w nast. cyklu zegara nast�pi wpis s�owa RESULT_DATA do pami�ci wynik�w		
--	elsif stan_alg(ii)=WR_DAT then -- Wpisanie s�owa do pami�ci wynik�w		
--			RESULT_WR<='0'; -- ju� dokonano wpisu s�owa do pami�ci wynik�w
      if RESULT_WR(ii)='1' then-- je�li dokonano wpisu s�owa do pami�ci wynik�w:			
			if cnt_data(ii)=4095 then -- czy koniec pracy algorytmu?			 	
			         stan_alg(ii)<=IDLE;
			         PROC_WORKING(ii)<='0';  																						
			else 
        cnt_data(ii)<=cnt_data(ii)+1; -- pobranie nast�pnego s�owa danych w kolejnym cyklu zegara
				stan_alg(ii)<=RD_DAT; 
--					SRC_RD <= '1';
			end if; -- if cnt_data
		 end if;-- RESULT_WR	
		
	else 
    stan_alg(ii) <= IDLE;
	end if; -- stan
	
end if; -- RST/CLK
end process;

end generate gen_fill_mem;

end architecture;-- rtl