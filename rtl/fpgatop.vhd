-----------------------------------------------------------------------------------
-- Company: ISE PW
-- Engineer: dr in¿. Gustaw Mazurek
-- 
-- Create Date:    28-11-2012 
-- Revision Date:  31-12-2024 
-- Module Name:    fpgatop - ar1 
-- Project Name:   RIM-LAB5
-- Target Devices: XC7A35T-1CPG236C
-- Tool versions:  AMD/Xilinx Vivado
--
-- Description: Realizacja RIM LAB. 5 (p.5.5)
--              do realizacji na p³ycie ewaluacyjnej Basys-3 z uk³adem Artix-7
--------------------------------------------------------------------------------------
library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all ; 
use ieee.std_logic_unsigned.all ;


entity fpgatop is
    Port ( -- Wyprowadzenia uk³adu FPGA wykorzystywane na p³ycie ewaluacyjnej
           clk : in  STD_LOGIC; -- zegar 100MHz z generatora na p³ytce ewaluacyjnej
           rxd : in  STD_LOGIC; -- szeregowe wejœcie danych z portu UART
           txd : out  STD_LOGIC;-- szeregowe wyjœcie danych do portu UART			  
			  
           btnU : in  STD_LOGIC; -- przyciski
           btnR : in  STD_LOGIC;
           btnD : in  STD_LOGIC;
           btnL : in  STD_LOGIC;
           btnC : in  STD_LOGIC;

           sw0 : in  STD_LOGIC; -- prze³¹czniki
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
end fpgatop;

architecture ar1 of fpgatop is

component rimlab01 is -- Modu³ komunikacji z komputerem PC przez port UART/USB
    Port ( 
			  -- Komunikacja ze œwiatem zewnêtrznym	
           CLK : in  STD_LOGIC; -- zegar 100MHz z generatora na p³ytce ewaluacyjnej
           RST : in  STD_LOGIC; -- sygna³ Reset, aktywny w stanie H
           RXD : in  STD_LOGIC; -- szeregowe wejœcie danych z portu UART
           TXD : out  STD_LOGIC;-- szeregowe wyjœcie danych do portu UART			  
			  			  
			  -- Komunikacja z algorytmem przetwarzania danych
			  START_PROC : out  STD_LOGIC;  -- sygna³ wyzwalaj¹cy algorytm
			  PROC_WORKING : in  STD_LOGIC; -- flaga sygnalizuj¹ca dzia³anie algorytmu

			  DOUT_DATA : out STD_LOGIC_VECTOR (15 downto 0); -- 16-bitowe dane wejœciowe dla algorytmu
			  RD_DATA : in  STD_LOGIC; -- sygna³ odczytuj¹cy s³owo z dout_data

			  DIN_RESULT : in  STD_LOGIC_VECTOR (15 downto 0); -- 16-bitowy wynik przys³any z algorytmu
			  WR_RESULT : in  STD_LOGIC; -- sygna³ wpisuj¹cy nowy wynik z din_result
			  -- Testowe wyjœcia do sterowania LED
			  LED_BLINK : out STD_LOGIC
			  );
end component; 

COMPONENT fir_lab5
  PORT (
    aclk : IN STD_LOGIC;
    s_axis_data_tvalid : IN STD_LOGIC;
    s_axis_data_tready : OUT STD_LOGIC;
    s_axis_data_tdata : IN STD_LOGIC_VECTOR(15 DOWNTO 0);
    m_axis_data_tvalid : OUT STD_LOGIC;
    m_axis_data_tdata : OUT STD_LOGIC_VECTOR(39 DOWNTO 0)
  );
END COMPONENT;

signal FIR_RFD : STD_LOGIC;
signal FIR_DOUT : STD_LOGIC_VECTOR (39 downto 0);

-- Sygna³y do komunikacji z algorytmem przetwarzania danych
signal START_PROC : STD_LOGIC;    -- sygna³ wyzwalaj¹cy algorytm
signal PROC_WORKING : STD_LOGIC;  -- flaga sygnalizuj¹ca dzia³anie algorytmu

signal SRC_DATA : STD_LOGIC_VECTOR (15 downto 0); -- 16-bitowe dane wejœciowe dla algorytmu
signal SRC_RD : STD_LOGIC; -- sygna³ odczytuj¹cy s³owo z dout_data (zezwala na podanie nastêpnego s³owa)

signal RESULT_DATA : STD_LOGIC_VECTOR (15 downto 0); -- 16-bitowy wynik przys³any z algorytmu
signal RESULT_WR : STD_LOGIC; -- sygna³ wpisuj¹cy nowy wynik podany na din_result

signal RST : STD_LOGIC; -- zerowanie wszystkich automatów (aktywny stan H)			  
signal TXD2 : STD_LOGIC;

-- Sygna³y dla testowego algorytmu przetwarzania danych
type typy_stanow is (IDLE, RD_DAT, WR_DAT); 
signal stan_alg: typy_stanow;  -- maszyna stanu do odczytywania i zapisywania danych
signal cnt_data : integer range 0 to 1023; -- licznik wpisanych s³ów wyniku

-------------------------------------------------------------

begin
	
-- Instacja modu³u IP z filtrem FIR	
filtr_1 : fir_lab5
  PORT MAP (
    aclk => clk,
    s_axis_data_tvalid => SRC_RD,
    s_axis_data_tready => FIR_RFD,
    s_axis_data_tdata  => SRC_DATA,
    m_axis_data_tvalid => RESULT_WR,
    m_axis_data_tdata  => FIR_DOUT
  );	

 SRC_RD <= FIR_RFD and PROC_WORKING; 
 RESULT_DATA <= FIR_DOUT(32 downto 17);
 	
	
	
	
	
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
-- Automat do sterowania prac¹ komponentu filtru FIR
--------------------------------------------------------------------------------
fill_mem: process (RST, clk)
begin
if RST='1' then -- zerowanie automatu
    stan_alg <= IDLE; 
	PROC_WORKING<='0';
	cnt_data<=0;
--	SRC_RD <= '0';
--	RESULT_DATA <= x"0000";
--	RESULT_WR<='0';
elsif rising_edge(clk) then
	
   if stan_alg=IDLE then -- oczekiwanie na sygna³ START dla algorytmu		
		if START_PROC='1' then -- Uruchomienie pêtli algorytmu	
				PROC_WORKING<='1'; -- sygnalizacja dzia³ania algorytmu
				cnt_data<=0;
--				SRC_RD <= '1'; 
				stan_alg<=RD_DAT; 
		else	-- oczekiwanie na sygna³ START w bezczynnoœci
				PROC_WORKING<='0';
--				SRC_RD <= '0';
--				RESULT_WR<='0';
		end if;

	elsif stan_alg=RD_DAT then -- Odczytanie s³owa z pamiêci danych i wykonywanie "przetwarzania danych"		
--		SRC_RD <= '0';
--		stan_alg<=WR_DAT;
--		RESULT_WR<='1'; -- w nast. cyklu zegara nastêpi wpis s³owa RESULT_DATA do pamiêci wyników		
--	elsif stan_alg=WR_DAT then -- Wpisanie s³owa do pamiêci wyników		
--			RESULT_WR<='0'; -- ju¿ dokonano wpisu s³owa do pamiêci wyników

         if RESULT_WR='1' then-- jeœli dokonano wpisu s³owa do pamiêci wyników:			
			if cnt_data=1023 then -- czy koniec pracy algorytmu?			 	
			         stan_alg<=IDLE;
			         PROC_WORKING<='0';  																						
			else cnt_data<=cnt_data+1; -- pobranie nastêpnego s³owa danych w kolejnym cyklu zegara
					stan_alg<=RD_DAT; 
--					SRC_RD <= '1';
			end if; -- if cnt_data
		 end if;-- RESULT_WR	
		
	else stan_alg <= IDLE;
	end if; -- stan
	
end if; -- RST/CLK
end process;	


-- Wyprowadzenia sygna³ów na zewn¹trz uk³adu FPGA
RST <= btnC; -- jako Reset uk³adu
txd <= TXD2;

-- Testowe po³¹czenie LEDów i prze³¹czników
LED0 <= START_PROC;
LED1 <= PROC_WORKING;
LED2 <= SRC_RD;

led3 <= result_wr;
led4 <= rst;
led5 <= not rxd;
led6 <= not txd2;
led7 <= sw0 or sw1 or sw2 or sw3 or sw4 or btnl or btnr or btnu or btnd;
led(14 downto 8) <= (others => '0');

end ar1;
