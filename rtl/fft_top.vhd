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
           led7 : out  STD_LOGIC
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

component accelerator is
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
  );
end component;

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

-------------------------------------------------------------

begin
	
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
	LED_BLINK => led7
);

accelerator0 : accelerator port map(
  clk => clk,
  rst => rst,
  START_PROC => START_PROC,
  FFT_RFD => FFT_RFD,
  FFT_DIN => FFT_DIN,
  FFT_DOUT => FFT_DOUT,
  RESULT_WR => RESULT_WR,
  PROC_WORKING => PROC_WORKING
);

SRC_RD <= FFT_RFD and PROC_WORKING;
RESULT_DATA <= FFT_DOUT;
FFT_DIN <= SRC_DATA;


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

end ar1;
