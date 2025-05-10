-----------------------------------------------------------------------------------
-- Company: ISE PW
-- Engineer: dr in�. Gustaw Mazurek
-- 
-- Create Date:    28-11-2012 
-- Revision Date:  02-01-2025 
-- Module Name:    fpgatop - ar1 
-- Project Name:   RIM-LAB5
-- Target Devices: XC7A35T-1CPG236C
-- Tool versions:  AMD/Xilinx Vivado
--
-- Description: Realizacja RIM LAB. 5 (p.5.6) - badanie bloku FFT
--              do realizacji na p�ycie ewaluacyjnej Basys-3 z uk�adem Artix-7
--------------------------------------------------------------------------------------
library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all ; 
use ieee.std_logic_unsigned.all ;
use work.rim.all;


entity fft_top is
    Port ( -- Wyprowadzenia uk�adu FPGA wykorzystywane na p�ycie ewaluacyjnej
           clk : in  STD_LOGIC; -- zegar 100MHz z generatora na p�ytce ewaluacyjnej
           rxd : in  STD_LOGIC; -- szeregowe wej�cie danych z portu UART
           txd : out  STD_LOGIC;-- szeregowe wyj�cie danych do portu UART			  
			  
           btnU : in  STD_LOGIC; -- przyciski
           btnR : in  STD_LOGIC;
           btnD : in  STD_LOGIC;
           btnL : in  STD_LOGIC;
           btnC : in  STD_LOGIC;

           sw0 : in  STD_LOGIC; -- prze��czniki
           sw1 : in  STD_LOGIC;
           sw2 : in  STD_LOGIC;
           sw3 : in  STD_LOGIC;			  
           sw4 : in  STD_LOGIC;
			  			  
           led0 : out  STD_LOGIC; -- LEDy
           led1 : out  STD_LOGIC;
           led2 : out  STD_LOGIC;
           led3 : out  STD_LOGIC;
           led4 : out  STD_LOGIC;
           led5 : out  STD_LOGIC;
           led6 : out  STD_LOGIC;
           led7 : out  STD_LOGIC;
           led : out  STD_LOGIC_VECTOR(15 downto 8)
		);
end fft_top;

architecture ar1 of fft_top is

constant FFTS_NUM : natural := 4;

component rimlab01 is -- Modu� komunikacji z komputerem PC przez port UART/USB
    generic (
      FFTS_NUM : natural := 4
    );
    Port ( 
			  -- Komunikacja ze �wiatem zewn�trznym	
           CLK : in  STD_LOGIC; -- zegar 100MHz z generatora na p�ytce ewaluacyjnej
           RST : in  STD_LOGIC; -- sygna� Reset, aktywny w stanie H
           RXD : in  STD_LOGIC; -- szeregowe wej�cie danych z portu UART
           TXD : out  STD_LOGIC;-- szeregowe wyj�cie danych do portu UART			  
			  			  
			  -- Komunikacja z algorytmem przetwarzania danych
			  START_PROC : out  STD_LOGIC_VECTOR(0 to FFTS_NUM-1);  -- sygna� wyzwalaj�cy algorytm
			  PROC_WORKING : in  STD_LOGIC_VECTOR(0 to FFTS_NUM-1); -- flaga sygnalizuj�ca dzia�anie algorytmu

			  DOUT_DATA : out STD_LOGIC_2D_VECTOR (0 to FFTS_NUM-1)(31 downto 0); -- 16-bitowe dane wej�ciowe dla algorytmu
			  RD_DATA : in  STD_LOGIC_VECTOR(0 to FFTS_NUM-1); -- sygna� odczytuj�cy s�owo z dout_data

			  DIN_RESULT : in  STD_LOGIC_2D_VECTOR (0 to FFTS_NUM-1)(31 downto 0); -- 16-bitowy wynik przys�any z algorytmu
			  WR_RESULT : in  STD_LOGIC_VECTOR(0 to FFTS_NUM-1); -- sygna� wpisuj�cy nowy wynik z din_result
			  -- Testowe wyj�cia do sterowania LED
			  LED_BLINK : out STD_LOGIC
			  );
end component; 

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

signal s_clk : std_logic;

signal FFT_RFD : STD_LOGIC_VECTOR(0 to FFTS_NUM-1);
signal FFT_DIN, FFT_DOUT : STD_LOGIC_2D_VECTOR (0 to FFTS_NUM-1)(31 downto 0);

-- Sygna�y do komunikacji z algorytmem przetwarzania danych
signal START_PROC : STD_LOGIC_VECTOR(0 to FFTS_NUM-1);    -- sygna� wyzwalaj�cy algorytm
signal PROC_WORKING : STD_LOGIC_VECTOR(0 to FFTS_NUM-1);  -- flaga sygnalizuj�ca dzia�anie algorytmu

signal SRC_DATA : STD_LOGIC_2D_VECTOR (0 to FFTS_NUM-1)(31 downto 0); -- 32-bitowe dane wej�ciowe dla algorytmu
signal SRC_RD : STD_LOGIC_VECTOR(0 to FFTS_NUM-1); -- sygna� odczytuj�cy s�owo z dout_data (zezwala na podanie nast�pnego s�owa)

signal RESULT_DATA : STD_LOGIC_2D_VECTOR (0 to FFTS_NUM-1)(31 downto 0); -- 32-bitowy wynik przys�any z algorytmu
signal RESULT_WR : STD_LOGIC_VECTOR(0 to FFTS_NUM-1); -- sygna� wpisuj�cy nowy wynik podany na din_result

signal RST : STD_LOGIC; -- zerowanie wszystkich automat�w (aktywny stan H)			  
signal TXD2 : STD_LOGIC;

-- Sygna�y dla testowego algorytmu przetwarzania danych
type typy_stanow is (IDLE, RD_DAT, WR_DAT); 
type typy_stanow_vec is array (natural range <>) of typy_stanow;
signal stan_alg: typy_stanow_vec(0 to FFTS_NUM-1);  -- maszyna stanu do odczytywania i zapisywania danych

type natural_vec is array(natural range <>) of integer range 0 to 4095;
signal cnt_data : natural_vec(0 to FFTS_NUM-1); -- licznik wpisanych s��w wyniku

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

-------------------------------------------------------------

begin

s_clk <= clk;
	
-- Instacja modu�u IP z algorytmem FFT	
-- filtr_1 : fir_lab5
  -- PORT MAP (
    -- aclk => clk,
    -- s_axis_data_tvalid => SRC_RD,
    -- s_axis_data_tready => FIR_RFD,
    -- s_axis_data_tdata  => SRC_DATA,
    -- m_axis_data_tvalid => RESULT_WR,
    -- m_axis_data_tdata  => FIR_DOUT
  -- );	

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
 FFT_DIN(ii) <= SRC_DATA(ii); -- tylko cz�� rzeczywista danych na wej. 
 RESULT_DATA(ii) <= FFT_DOUT(ii); -- cz�� rzeczywista widma na wyj.

 end generate gen_fft;
 	

-- Blok komunikacji przez UART
rim1 : rimlab01 PORT MAP(
	clk => clk,
	rst => rst,
	rxd => rxd,	
--	txd => txd,
	txd => TXD2,
	
	START_PROC  =>START_PROC,
	PROC_WORKING=>PROC_WORKING,
	
	DOUT_DATA=> SRC_DATA,
	RD_DATA  => SRC_RD,
	
	DIN_RESULT=>RESULT_DATA,
	WR_RESULT =>RESULT_WR,
	LED_BLINK => led(15)
	); 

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


-- Wyprowadzenia sygna��w na zewn�trz uk�adu FPGA
RST <= btnC; -- jako Reset uk�adu
txd <= TXD2;

-- Testowe po��czenie LED�w i prze��cznik�w
LED0 <= START_PROC(0);
LED1 <= PROC_WORKING(0);
LED2 <= SRC_RD(0);

led3 <= result_wr(0);
led4 <= rst;
led5 <= not rxd;
led6 <= not txd2;
led7 <= sw0 or sw1 or sw2 or sw3 or sw4 or btnl or btnr or btnu or btnd;
led(14 downto 8) <= (others => '0');

end ar1;
