---------------------------------------------------------------------------------
-- Company: ISE PW
-- Engineer: Gustaw Mazurek
-- 
-- Create Date:    15:09:44 10/10/2012 
-- Design Name: 
-- Module Name:    fpgatop - Behavioral 
-- Project Name: 
-- Target Devices: 
-- Tool versions: 
-- Description: Komunikacja RIMLAB przez UART - odbiera komendy z RXD i wysy�a dane przez TXD (115200 bps @ CLK=50 MHz)
--
-- 2013-10-23 : Zabezpieczenie przed nadpisaniem pami�ci wynik�w przez algorytm U�ytkownika: 
--              pozwala wpisa� tylko 1024 s�owa do bloku pami�ci (ostatnie s�owo w bloku pami�ci mo�e by� wielokrotnie nadpisane)
--
-- 2024-12-01 : Przeniesienie na uk�ad Artix-7, nowe makro do generowania pami�ci: BRAM_TDP_MACRO, nowe wyj�cia testowe LED
-- 2025-01-07 : Poprawiono zliczanie wpisanych s��w wyniku (dcnt) i zabezpieczenie przed nadpisaniem pami�ci wynik�w
----------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;

package rim is
	--constant FFTS_NUM := 4;
	type std_logic_2d_vector is array (natural range <>) of std_logic_vector;
	type std_logic_32bit_vector is array (natural range <>) of std_logic_vector(31 downto 0);

end package rim;
	
library ieee;
use ieee.std_logic_1164.all;

use ieee.std_logic_arith.all; 
use ieee.std_logic_unsigned.all;
use ieee.numeric_std.all;

Library UNISIM;
use UNISIM.vcomponents.all;

Library UNIMACRO;
use UNIMACRO.vcomponents.all;

use work.rim.all;

entity rimlab01 is
	generic(
		FFTS_NUM : natural := 4;
		IS_SIM : boolean := false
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

			  DOUT_DATA : out STD_LOGIC_32bit_VECTOR (0 to FFTS_NUM-1); -- 32-bitowe dane wej�ciowe dla algorytmu
			  RD_DATA : in  STD_LOGIC_VECTOR(0 to FFTS_NUM-1); -- sygna� odczytuj�cy s�owo z dout_data

			  DIN_RESULT : in  STD_LOGIC_32bit_VECTOR (0 to FFTS_NUM-1); -- 32-bitowy wynik przys�any z algorytmu
			  WR_RESULT : in  STD_LOGIC_VECTOR (0 to FFTS_NUM-1); -- sygna� wpisuj�cy nowy wynik z din_result
			  
			  -- Komunikacja z CPU
			  bram0_we: in std_logic_vector(0 downto 0);
			  bram0_addr: in std_logic_vector(11 downto 0);
			  bram0_din: in std_logic_vector(31 downto 0);
			  bram0_dout: out std_logic_vector(31 downto 0);

			  bram1_we: in std_logic_vector(0 downto 0);
			  bram1_addr: in std_logic_vector(11 downto 0);
			  bram1_din: in std_logic_vector(31 downto 0);
			  bram1_dout: out std_logic_vector(31 downto 0);

			  bram2_we: in std_logic_vector(0 downto 0);
			  bram2_addr: in std_logic_vector(11 downto 0);
			  bram2_din: in std_logic_vector(31 downto 0);
			  bram2_dout: out std_logic_vector(31 downto 0);

			  bram3_we: in std_logic_vector(0 downto 0);
			  bram3_addr: in std_logic_vector(11 downto 0);
			  bram3_din: in std_logic_vector(31 downto 0);
			  bram3_dout: out std_logic_vector(31 downto 0);

			  fft0_status: out std_logic_vector(7 downto 0);
			  fft1_status: out std_logic_vector(7 downto 0);
			  fft2_status: out std_logic_vector(7 downto 0);
			  fft3_status: out std_logic_vector(7 downto 0);
			  
			  -- Testowe wyj�cia do sterowania LED
			  LED_BLINK : out STD_LOGIC;
			  LED_MOVE : out STD_LOGIC_VECTOR (7 downto 0)
			  );
end rimlab01;

architecture Archie of rimlab01 is

component uart_rx is
    Port ( clk,rst : in  STD_LOGIC;
           rxd : in  STD_LOGIC;
           data_ready : out  STD_LOGIC;
           data_out : out  STD_LOGIC_VECTOR (7 downto 0);
           rd : in  STD_LOGIC);
end component; 

component uart_tx is
    Port ( clk : in  STD_LOGIC;
           rst : in  STD_LOGIC;
           wren : in  STD_LOGIC;
           din : in  STD_LOGIC_VECTOR (7 downto 0);
           busy : out  STD_LOGIC;
           txd : out  STD_LOGIC);
end component;

COMPONENT fft_ram
  PORT (
    clka : IN STD_LOGIC;
    ena : IN STD_LOGIC;
    wea : IN STD_LOGIC_VECTOR(0 DOWNTO 0);
    addra : IN STD_LOGIC_VECTOR(11 DOWNTO 0);
    dina : IN STD_LOGIC_VECTOR(31 DOWNTO 0);
    douta : OUT STD_LOGIC_VECTOR(31 DOWNTO 0);
    clkb : IN STD_LOGIC;
    enb : IN STD_LOGIC;
    web : IN STD_LOGIC_VECTOR(0 DOWNTO 0);
    addrb : IN STD_LOGIC_VECTOR(13 DOWNTO 0);
    dinb : IN STD_LOGIC_VECTOR(7 DOWNTO 0);
    doutb : OUT STD_LOGIC_VECTOR(7 DOWNTO 0) 
  );
END COMPONENT;

COMPONENT fft_result_ram
  PORT (
    clka : IN STD_LOGIC;
    ena : IN STD_LOGIC;
    wea : IN STD_LOGIC_VECTOR(0 DOWNTO 0);
    addra : IN STD_LOGIC_VECTOR(11 DOWNTO 0);
    dina : IN STD_LOGIC_VECTOR(31 DOWNTO 0);
    douta : OUT STD_LOGIC_VECTOR(31 DOWNTO 0);
    clkb : IN STD_LOGIC;
    enb : IN STD_LOGIC;
    web : IN STD_LOGIC_VECTOR(0 DOWNTO 0);
    addrb : IN STD_LOGIC_VECTOR(11 DOWNTO 0);
    dinb : IN STD_LOGIC_VECTOR(31 DOWNTO 0);
    doutb : OUT STD_LOGIC_VECTOR(31 DOWNTO 0)
  );
END COMPONENT;


signal data_ready, wrn, rdn, busy: std_logic;
signal wr_gated: std_logic_vector(0 to FFTS_NUM-1);
signal data_tx,data_rx, prev_data_rx : std_logic_vector(7 downto 0);

-- Pami�� DANYCH
-- Port A: 32-bitowy odczyt
signal rd_ptr_data : std_logic_2d_vector(0 to FFTS_NUM-1)(11 downto 0); 
-- signal ZERO16:  std_logic_vector(15 downto 0);

-- Port B: 8-bitowy zapis/odczyt
signal dout_data_ram : std_logic_2d_vector(0 to FFTS_NUM-1)(7 downto 0);
signal addr_rd : std_logic_2d_vector(0 to FFTS_NUM-1)(13 downto 0);
signal addr_8bit, wr_ptr : std_logic_2d_vector(0 to FFTS_NUM-1)(13 downto 0);
signal WR_Data_RAM_8bit : std_logic_vector(0 to FFTS_NUM-1);
signal WR_Data_RAM_8bit_v : std_logic_2d_vector(0 to FFTS_NUM-1)(0 downto 0);


-- Pami�� WYNIK�W
-- Port A: 32-bitowy zapis
signal addr_result_wr : std_logic_2d_vector(0 to FFTS_NUM-1)(11 downto 0);
signal wr_result_ram2 : std_logic_2d_vector(0 to FFTS_NUM-1)(0 downto 0);

-- Port B: 32-bitowy odczyt/zapis
signal dout_result_ram  : std_logic_2d_vector(0 to FFTS_NUM-1)(31 downto 0);
signal din_result_ram   : std_logic_2d_vector(0 to FFTS_NUM-1)(31 downto 0);
signal addr_result_rd    : std_logic_2d_vector(0 to FFTS_NUM-1)(11 downto 0);
signal WR_Result_RAM_8bit : std_logic_vector(0 to FFTS_NUM-1);
signal WR_Result_RAM_32bit_v : std_logic_2d_vector(0 to FFTS_NUM-1)(0 downto 0);

type typy_stanow is (IDLE, HDR1, HDR2, HDR3, HDR4, RDMEM, SENDMEM, CCNT1, CCNT2, CCNT3, CCNT4, DCNT1, DCNT2, GET_ARG, SENDSUM1, SENDSUM2, END1, END2); 
signal stan,stan_rx: typy_stanow; 

signal DMA_START: std_logic;
--signal dma_busy : std_logic;

signal RESET_CCNT : std_logic_vector(0 to FFTS_NUM-1);
signal working : std_logic_vector(0 to FFTS_NUM-1);
signal ccnt : std_logic_2d_vector (0 to FFTS_NUM-1)(31 downto 0);
signal dcnt : std_logic_2d_vector(0 to FFTS_NUM-1)(15 downto 0);
signal dcnt_ovf : std_logic_vector(0 to FFTS_NUM-1);
signal cksum : std_logic_vector(15 downto 0);

signal rxwdt : std_logic_vector(23 downto 0);
signal RESET_RX_STAN : std_logic;
signal odczyt_mem, odczyt_mem_danych : std_logic;

signal STATUS_REGISTER : std_logic_2d_vector(0 to FFTS_NUM-1)(7 downto 0);

signal START_PROC0 : std_logic_vector(0 to FFTS_NUM-1);
signal processing_start, PROC_WORKING_REG, PROC_FINISHED : std_logic_vector(0 to FFTS_NUM-1);

signal mem_bank_select : natural range 0 to 3;
signal selected_addr_rd : std_logic_vector(13 downto 0);
signal selected_dout_data_ram : std_logic_vector(7 downto 0);
signal selected_dout_result_ram : std_logic_vector(7 downto 0);
signal selected_wr_ptr : std_logic_vector(13 downto 0);
signal selected_WR_Data_RAM_8bit : std_logic;
signal selected_WR_Result_RAM_8bit : std_logic;
signal selected_dcnt : std_logic_vector(15 downto 0);
signal selected_ccnt : std_logic_vector(31 downto 0);
--signal selected_wr_result : std_logic;
signal selected_STATUS_REGISTER : std_logic_vector(7 downto 0);


constant DIV_RATE : integer := 10000000;
signal cntdiv1 : integer range 0 to (DIV_RATE-1);

signal led_miga : std_logic;
signal led_idzie : std_logic_vector (7 downto 0);

-- ATTRIBUTE MARK_DEBUG : STRING;

-- ATTRIBUTE MARK_DEBUG OF addr_result_wr : SIGNAL IS "true";
-- ATTRIBUTE MARK_DEBUG OF din_result : SIGNAL IS "true";
-- ATTRIBUTE MARK_DEBUG OF DOUT_DATA : SIGNAL IS "true";
-- ATTRIBUTE MARK_DEBUG OF RD_DATA : SIGNAL IS "true";


-------------------------------------------------------------

begin
	
-- Odbiornik UART
u_rx : uart_rx PORT MAP(
	clk => clk,
	rst => rst,
	rxd => rxd,	
	data_ready => data_ready,
	data_out => data_rx,
	rd => rdn
	); 

-- Nadajnik UART
u_tx : uart_tx PORT MAP(
	rst => rst,
	clk => clk,
	wren => wrn,
	din => data_tx,
	busy => busy,
	txd => txd
	);

gen_mem: for ii in 0 to FFTS_NUM-1 generate

------------------------------------------------------------------------------
-- Blok pami�ci 4k x 32bit na DANE wysy�ane do zewn�trznego algorytmu
------------------------------------------------------------------------------
   --------------------------------------------------------------------------
   -- DATA_WIDTH_A/B | BRAM_SIZE | RAM Depth | ADDRA/B Width | WEA/B Width --
   -- ===============|===========|===========|===============|=============--
   --     19-36      |  "36Kb"   |    1024   |    10-bit     |    4-bit    --
   --     10-18      |  "36Kb"   |    2048   |    11-bit     |    2-bit    --
   --     10-18      |  "18Kb"   |    1024   |    10-bit     |    2-bit    --
   --      5-9       |  "36Kb"   |    4096   |    12-bit     |    1-bit    --
   --      5-9       |  "18Kb"   |    2048   |    11-bit     |    1-bit    --
   --      ...
   --------------------------------------------------------------------------

mem_data : fft_ram
   PORT MAP (

	 clka => CLK, -- 1-bit input port-A clock
	 ena => '1', -- 1-bit input port-A enable
	 wea => "0", -- Input port-A write enable, width defined by Port A depth
	 addra => rd_ptr_data(ii), -- Input port-A address, width=12
	 dina => x"00000000", -- Input port-A data, width=32
	 douta => dout_data(ii), -- Output port-A data, width=32

	-- Port B : 8-bitowy zapis z RS-232 lub testowy odczyt ca�ej pami�ci przez RS-232
	 clkb => CLK, -- 1-bit input port-B clock
	 enb => '1', -- 1-bit input port-B enable
	 web => WR_Data_RAM_8bit_v(ii), -- Input port-B write enable, width defined by Port B depth
	 addrb => addr_8bit(ii), -- Input port-B address, width=13
	 dinb => data_rx, -- Input port-B data, width=8
	 doutb => dout_data_ram(ii) -- Output port-B data, width=8
   );

WR_Data_RAM_8bit_v(ii) <= (others => WR_Data_RAM_8bit(ii));


------------------------------------------------------------------------------
-- Blok pami�ci 4k x 32 na WYNIKI wpisane z zewn�trznego algorytmu
------------------------------------------------------------------------------
mem_result : fft_result_ram
   PORT MAP (
	-- Port A : zapis 32-bitowy z zewn�trznego algorytmu
	 clka => CLK,
	 ena => '1',
	 wea => wr_result_ram2(ii),
	 addra => addr_result_wr(ii),
	 dina => din_result(ii),
	 douta => open,

	-- Port B : 32-bitowy odczyt ca�ej pami�ci przez CPU lub testowy zapis z CPU
	 clkb => CLK,
	 enb => '1',
	 web => WR_Result_RAM_32bit_v(ii),
	 addrb => addr_result_rd(ii),
	 dinb => din_result_ram(ii),
	 doutb => dout_result_ram(ii)
);

-- 32-bitowy dost�p (WR) z portu A
addr_result_wr(ii) <= dcnt(ii)(11 downto 0);
--wr_result_ram2 <= wr_result & wr_result; -- tu by�a mo�liwo�� nadpisania pocz�tku BRAM

-- zabezpieczenie przed nadpisaniem pami�ci wynik�w: pozwala wpisa� tylko 4096 s�owa do pami�ci BRAM
wr_gated(ii) <= wr_result(ii) when dcnt(ii)(15 downto 12)="0000" else '0'; 
wr_result_ram2(ii)(0) <= wr_gated(ii);

-- Prze��czanie adresu zapisu / odczytu pami�ci przez port 8-bitowy
addr_8bit(ii) <= wr_ptr(ii) when WR_Data_RAM_8bit(ii)='1' or WR_Result_RAM_8bit(ii)='1' else addr_rd(ii);

end generate gen_mem;

-- Komunikacja z CPU
WR_Result_RAM_32bit_v(0) <= bram0_we;
addr_result_rd(0) <= bram0_addr;
din_result_ram(0) <= bram0_din;
bram0_dout <= dout_result_ram(0);

WR_Result_RAM_32bit_v(1) <= bram1_we;
addr_result_rd(1) <= bram1_addr;
din_result_ram(1) <= bram1_din;
bram1_dout <= dout_result_ram(1);

WR_Result_RAM_32bit_v(2) <= bram2_we;
addr_result_rd(2) <= bram2_addr;
din_result_ram(2) <= bram2_din;
bram2_dout <= dout_result_ram(2);

WR_Result_RAM_32bit_v(3) <= bram3_we;
addr_result_rd(3) <= bram3_addr;
din_result_ram(3) <= bram3_din;
bram3_dout <= dout_result_ram(3);


--- Ten proces wysy�a przez UART po kolei: 
--  - nag��wek "D10:", 
--  - 2048 B z Block RAM, 
--  - 32 bitowy licznik czasu przetwarzania ccnt
--  - 16 bitowy licznik danych dcnt
--  - 16-bitowa suma danych z block RAM i bajt�w z licznika czasu przetwarzania (Modulo 256)
--  - zako�czenie "[]"
-- Transmisja zajmuje 0,178s przy pr�dko�ci 115200 bps

--- Przesy�anie bloku pami�ci 4k x 8 przez UART po odebraniu komendy :ST lub :SU
automat_dma: process (RST, clk)
begin
if RST='1' then
   stan <= IDLE; 
	WRN <= '0';
	selected_addr_rd <= (others => '0');
	DATA_TX <= X"00";	
--	dma_busy <='0';
	
elsif rising_edge(clk) then
	
   if stan=IDLE then -- oczekiwanie na sygna� START
		if DMA_START='1' 	then 	--dma_busy <='1';
			stan<=HDR1;
			selected_addr_rd <= (others => '0');
			cksum <= X"0000";
		end if;
	
	elsif stan=HDR1 then -- nadanie 1 znaku nag��wka
		DATA_TX <= X"44";	
		if WRN='1' and BUSY='1' then 
			WRN<='0';
			STAN<=HDR2;
		else 
			WRN <= not BUSY;
		end if;		

	elsif stan=HDR2 then -- nadanie 2 znaku nag��wka
		DATA_TX <= X"31";	
		if WRN='1' and BUSY='1' then WRN<='0';
												STAN<=HDR3;
		else WRN <= not BUSY;
		end if;		

	elsif stan=HDR3 then -- nadanie 3 znaku nag��wka
		if odczyt_mem='1' then -- Odczyt pami�ci wynik�w
			DATA_TX <= X"30";	
		elsif odczyt_mem_danych='1' then -- Odczyt pami�ci danych
			DATA_TX <= X"31";	
		else
			DATA_TX <= X"32";	 -- odczyt rejestru statusu
		end if;
		
		if WRN='1' and BUSY='1' then WRN<='0';
			STAN<=HDR4;
		else 
			WRN <= not BUSY;
		end if;		

	elsif stan=HDR4 then -- nadanie 4 znaku nag��wka
		if odczyt_mem='1' or odczyt_mem_danych='1' then
			DATA_TX <= X"3A";	
		else
			DATA_TX <= selected_STATUS_REGISTER;
		end if;
		
		if WRN='1' and BUSY='1' then WRN<='0';												
			if odczyt_mem='1' or odczyt_mem_danych='1' 
				then STAN<=RDMEM;
			else 
				STAN <= IDLE;
			end if;				
		else WRN <= not BUSY;
		end if;		
		
	-- Wysy�anie 4kB danych z RAM
	elsif stan=RDMEM then -- odczyt bajtu z RAM
		WRN <= '0';
		STAN<=SENDMEM;
		--DATA_TX <= dout_data_ram;		
		-- Odczyt 8-bitowo danych z jednej lub drugiej pami�ci
		if odczyt_mem='1' then 
			DATA_TX <= selected_dout_result_ram;	   -- :ST, Odczyt pami�ci wynik�w
		elsif odczyt_mem_danych='1' then 
			DATA_TX <= selected_dout_data_ram; -- :SU, Odczyt pami�ci danych
		end if;
	elsif stan=SENDMEM then -- wys�anie bajtu z RAM
		--DATA_TX <= dout_data_ram;		
		-- Odczyt 8-bitowo danych z jednej lub drugiej pami�ci
		if odczyt_mem='1' then 
			DATA_TX <= selected_dout_result_ram;	   -- :ST, Odczyt pami�ci wynik�w
		elsif odczyt_mem_danych='1' then 
			DATA_TX <= selected_dout_data_ram; -- :SU, Odczyt pami�ci danych
		end if;

		if WRN='1' then -- ju� wys�ano bajt do UART
			cksum <= cksum + DATA_TX; --dout_data_ram;	
			WRN <= '0';
			if selected_addr_rd=(x"3FFF") then
				stan <= CCNT1; -- Koniec przesy�ania zawarto�ci RAM
--				dma_busy <='0';
			else 
				selected_addr_rd<=selected_addr_rd+1;
				stan<=RDMEM;
			end if;			
		else WRN <= not BUSY; -- wys�a�, je�li UART gotowy
		end if;

	-- Nadanie 4 bajt�w licznika cykli
	elsif stan=CCNT1 then -- nadanie 1 bajtu z licznika cykli
		DATA_TX <= selected_ccnt (7 downto 0); --X"77";	
		if WRN='1' and BUSY='1' then WRN<='0';
			cksum <= cksum + DATA_TX;
			STAN<=CCNT2;
		else WRN <= not BUSY;
		end if;		

	elsif stan=CCNT2 then -- nadanie 2 bajtu z licznika cykli
		DATA_TX <= selected_ccnt (15 downto 8); --X"78";	
		if WRN='1' and BUSY='1' then WRN<='0';
												cksum <= cksum + DATA_TX;
												STAN<=CCNT3;
		else WRN <= not BUSY;
		end if;		


	elsif stan=CCNT3 then -- nadanie 3 bajtu z licznika cykli
		DATA_TX <= selected_ccnt (23 downto 16); --X"79";	
		if WRN='1' and BUSY='1' then WRN<='0';
			cksum <= cksum + DATA_TX;
			STAN<=CCNT4;
		else WRN <= not BUSY;
		end if;		

	elsif stan=CCNT4 then -- nadanie 4 bajtu z licznika cykli
		DATA_TX <= selected_ccnt (31 downto 24); --X"7A";	
		if WRN='1' and BUSY='1' then WRN<='0';
			cksum <= cksum + DATA_TX;
			--STAN<=SENDSUM1;
			STAN<=DCNT1;
		else WRN <= not BUSY;
		end if;		

	-- Nadanie 2 bajt�w licznika wpisanych danych "dcnt"
	elsif stan=DCNT1 then -- nadanie 1 bajtu licznika danych
		DATA_TX <= selected_dcnt (7 downto 0); 
		if WRN='1' and BUSY='1' then WRN<='0';
			cksum <= cksum + DATA_TX;
			STAN<=DCNT2;
		else WRN <= not BUSY;
		end if;		

	elsif stan=DCNT2 then -- nadanie 2 bajtu licznika danych
		DATA_TX <= selected_dcnt (15 downto 8); 
		if WRN='1' and BUSY='1' then WRN<='0';
			cksum <= cksum + DATA_TX;
			STAN<=SENDSUM1;
		else WRN <= not BUSY;
		end if;		

	-- Nadanie 2 bajt�w sumy kontrolnej "cksum"	
	elsif stan=SENDSUM1 then -- nadanie 1 bajtu sumy kontrolnej
		DATA_TX <= cksum(7 downto 0); --X"5B";	
		if WRN='1' and BUSY='1' then WRN<='0';
												STAN<=SENDSUM2;
		else WRN <= not BUSY;
		end if;		

	elsif stan=SENDSUM2 then -- nadanie 2 bajtu sumy kontrolnej
		DATA_TX <= cksum(15 downto 8); --X"5D";	
		if WRN='1' and BUSY='1' then WRN<='0';
												STAN<=END1; -- koniec przesy�ania sumy kontrolnej
		else WRN <= not BUSY;
		end if;		
   
	elsif stan=END1 then -- nadanie 1 bajtu ko�c�wki
		DATA_TX <= X"5B";	
		if WRN='1' and BUSY='1' then WRN<='0';
												STAN<=END2;
		else WRN <= not BUSY;
		end if;		

	elsif stan=END2 then -- nadanie 2 bajtu ko�c�wki
		DATA_TX <= X"5D";	
		if WRN='1' and BUSY='1' then WRN<='0';
												STAN<=IDLE; -- koniec przesy�ania danych
		else WRN <= not BUSY;
		end if;		
 
	
	else stan <= IDLE;
	end if; -- stan
	
end if; -- RST/CLK
end process;	

-- Odbi�r komend z UARTa
-- Uwaga! znaki komend musz� by� przysy�ane w odst�pach nie wi�kszych ni� 0,33s, inaczej automat odbiorczy si� resetuje
automat_odiorczy: process (RST, clk) is
	variable write_size : std_logic_vector(13 downto 0);
begin
if RST='1' then
   stan_rx <= IDLE; 	
	DMA_START<='0';
	rxwdt <= X"000000";
	RESET_RX_STAN<='0';
	processing_start<=(others => '0');
	selected_wr_ptr <= (OTHERS => '0');
	prev_data_rx <= (others => '0');
	mem_bank_select <= 0;
	
elsif rising_edge(clk) then
	
	rdn <= data_ready; -- Od razu czytamy odebrane bajty
	
	-- Obs�uga Watchdoga automatu odbiorczego
	if stan_rx=IDLE or (rdn='1' and data_ready='1') then
		rxwdt <= X"000000";
		RESET_RX_STAN<='0';
	elsif 
		rxwdt = X"FFFFFF" then RESET_RX_STAN<='1';
	else
		rxwdt <= rxwdt+1;
	end if;
	
   if stan_rx=IDLE then -- oczekiwanie na sygna� START
		DMA_START<='0';
		processing_start<=(others => '0');
		if rdn='1' and data_ready='1'	and data_rx=X"3A" then 	-- : 
			stan_rx<=HDR1;				
		end if;

	elsif stan_rx=HDR1 then 
		if rdn='1' and data_ready='1'	then
			if data_rx=X"53" then 	-- S 
					stan_rx<=HDR2;									
			else stan_RX <= IDLE;
			end if;
		elsif RESET_RX_STAN='1' then stan_RX <= IDLE;	
		end if;
	
	elsif stan_rx=HDR2 then 
		if rdn='1' and data_ready='1'	then
			if    data_rx=X"54" then stan_rx<=GET_ARG; prev_data_rx <= data_rx; -- T					
			elsif data_rx=X"49" then stan_rx<=CCNT2; 	-- I								
			elsif data_rx=X"52" then stan_rx<=GET_ARG; prev_data_rx <= data_rx; -- R
			elsif data_rx=X"44" then stan_rx<=GET_ARG; prev_data_rx <= data_rx;	-- D
			elsif data_rx=X"45" then stan_rx<=GET_ARG; prev_data_rx <= data_rx;	-- E
			elsif data_rx=X"55" then stan_rx<=GET_ARG; prev_data_rx <= data_rx;	-- U								
			else stan_RX <= IDLE;
			end if;
		elsif RESET_RX_STAN='1' then stan_RX <= IDLE;	
		end if;	

	elsif stan_rx=CCNT1 then  -- odebrano komend� :ST
		if rdn='1' and data_ready='1'	then
			if data_rx=X"0D" then odczyt_mem<='1'; odczyt_mem_danych<='0'; DMA_START<='1';-- <CR>
			end if;
			stan_RX <= IDLE;
		elsif RESET_RX_STAN='1' then stan_RX <= IDLE;	
		end if;	

	elsif stan_rx=DCNT2 then  -- odebrano komend� :SU
		if rdn='1' and data_ready='1'	then
			if data_rx=X"0D" then -- <CR> 
				odczyt_mem_danych<='1'; 
				odczyt_mem<='0'; 
				DMA_START<='1';
			end if;
			stan_RX <= IDLE;
		elsif RESET_RX_STAN='1' then stan_RX <= IDLE;	
		end if;	
	
	elsif stan_rx=CCNT2 then  -- odebrano komend� :SI
		if rdn='1' and data_ready='1'	then
			if data_rx=X"0D" then 
				processing_start<=(others =>'1');	-- <CR>
			end if;
			stan_RX <= IDLE;
		elsif RESET_RX_STAN='1' then stan_RX <= IDLE;	
		end if;	

	elsif stan_rx=CCNT3 then  -- odebrano komend� :SR
		if rdn='1' and data_ready='1'	then
			if data_rx=X"0D" then 
				odczyt_mem<='0'; 
				odczyt_mem_danych<='0';
				DMA_START<='1';	-- <CR>
			end if;
			
			stan_RX <= IDLE;
		elsif RESET_RX_STAN='1' then 
			stan_RX <= IDLE;	
		end if;	

	elsif stan_rx=GET_ARG then  -- odebrano :S(D|E)(0|1|2|3)
		if rdn='1' and data_ready='1' then
			if data_rx=X"30" then 
				mem_bank_select <= 0;
			elsif data_rx=X"31" then
				mem_bank_select <= 1;
			elsif data_rx=X"32" then
				mem_bank_select <= 2;
			elsif data_rx=X"33" then
				mem_bank_select <= 3;
			else 
				stan_RX <= IDLE;
			end if;

			if prev_data_rx = x"54" then
				stan_RX <= CCNT1;
			elsif prev_data_rx = x"45" then
				stan_RX <= DCNT1;
			elsif prev_data_rx = x"55" then
				stan_RX <= DCNT2;
			elsif prev_data_rx = x"44" then
				stan_RX <= CCNT4;
			elsif prev_data_rx = x"52" then
				stan_RX <= CCNT3;
			else
				stan_RX <= IDLE;
			end if; 			
		elsif RESET_RX_STAN='1' then 
			stan_RX <= IDLE;	
		end if;
	elsif stan_rx=CCNT4 then 
		if rdn='1' and data_ready='1' then
			if data_rx=X"3D" then
				stan_RX<=SENDMEM;
				selected_wr_ptr <= (others => '0'); -- odebrano :SD(0|1|2|3)=
 			elsif RESET_RX_STAN='1' then
				stan_RX <= IDLE;
			end if;
		end if;
	elsif stan_rx=DCNT1 then  -- odebrano :SE
		if rdn='1' and data_ready='1'	then
			if data_rx=X"3D" then 
				stan_RX<=RDMEM;
				selected_wr_ptr <= (others => '0');
			else 
				stan_RX <= IDLE;
			end if;			
		elsif RESET_RX_STAN='1' then 
			stan_RX <= IDLE;	
		end if;	

		
	elsif stan_rx=SENDMEM then  -- realizacja :SD= , wpisywanie danych z UART do pami�ci danych RAM 
		if rdn='1' and data_ready='1'	then
			if IS_SIM then
				write_size := "00" & x"003";
			else
				write_size := (x"fff" & "11");
			end if;
			if selected_wr_ptr=write_size then 
				stan_RX <= IDLE;
			else 
				selected_wr_ptr <= selected_wr_ptr +1;
			end if;
		elsif 
			RESET_RX_STAN='1' then stan_RX <= IDLE;	
		end if;	

	elsif stan_rx=RDMEM then  -- realizacja :SE= ,  wpisywanie danych z UART do pami�ci wynik�w RAM
		if rdn='1' and data_ready='1'	then
				if selected_wr_ptr=(x"fff" & "11") then stan_RX <= IDLE;
				else selected_wr_ptr <= selected_wr_ptr +1;
				end if;
		elsif RESET_RX_STAN='1' then stan_RX <= IDLE;	
		end if;	

	else stan_rx <= IDLE;
	end if; -- stan

end if; -- RST/CLK
end process;

-- realizacja :SD= , wpisywanie danych z UART do pami�ci danych RAM 
selected_WR_Data_RAM_8bit <= '1' when stan_rx=SENDMEM  and rdn='1' and data_ready='1' else '0';

-- realizacja :SE= ,  wpisywanie danych z UART do pami�ci wynik�w RAM
selected_WR_Result_RAM_8bit <= '1' when stan_rx=RDMEM  and rdn='1' and data_ready='1' else '0';


-- Uruchamianie zewn�trznego algorytmu przetwarzania danych
handshake: process (RST, clk)
begin
if RST='1' then
	for ii in 0 to FFTS_NUM-1 loop
		START_PROC0(ii) <= '0';
		PROC_WORKING_REG(ii) <= '0';
		PROC_FINISHED(ii) <= '0';
	end loop;
elsif rising_edge(clk) then
	
   for ii in 0 to FFTS_NUM-1 loop
	if processing_start(ii)='1' then -- oczekiwanie na sygna� START z automatu stanu RX, po odebraniu komendy :SI\x0D
		START_PROC0(ii) <= '1';
		PROC_WORKING_REG(ii) <= '0';
		PROC_FINISHED(ii) <= '0';	
	elsif PROC_WORKING(ii)='1' then
		START_PROC0(ii) <= '0';
		PROC_WORKING_REG(ii) <= '1';
	elsif PROC_WORKING(ii)='0' and PROC_WORKING_REG(ii)='1' then
		PROC_WORKING_REG(ii) <= '0';
		PROC_FINISHED(ii) <= '1';		
	end if;
	end loop;
	
end if; -- RST/CLK
end process;	


-- Zliczanie czasu pracy zewn�trznego algorytmu przetwarzania danych,
-- zliczanie liczby wpisanych s��w wyniku i adresowanie pami�ci wynik�w,
-- adresowanie 16-bitowego odczytu z pami�ci danych
licznik_cykli: process (RST, RESET_CCNT, clk)
begin
if RST='1' or RESET_CCNT=x"F" then
   for ii in 0 to FFTS_NUM-1 loop
		ccnt(ii) <= (others => '0');
		dcnt(ii) <= (others => '0');	
		dcnt_ovf(ii) <='0';
		rd_ptr_data(ii) <= (others => '0');
	end loop;	
	
elsif rising_edge(clk) then
	-- Zliczanie czasu pracy zewn�trznego algorytmu przetwarzania danych
	for ii in 0 to FFTS_NUM-1 loop
		if working(ii)='1' then 
			ccnt(ii) <= ccnt(ii) + 1;
		end if; -- working

		if dcnt(ii) >= X"4000" then -- sygnalizacja przepe�nienia pami�ci
			dcnt_ovf(ii)<='1';
		end if;
		-- Zliczanie liczby wpisanych s��w wyniku (i adresowanie pami�ci)
		if wr_result(ii)='1' then	   	   
		   --if not (dcnt=X"03FF") then 
	
		   if dcnt(ii)/=X"FFFF" then -- licznik dcnt zlicza tylko do 64k !
			dcnt(ii) <= dcnt(ii) + 1;
		   end if;
					
		end if; --wr_result
		-- Adresowanie 32-bitowego odczytu z pami�ci danych
		if rd_data(ii)='1' and not (rd_ptr_data(ii)=x"FFF") then
			rd_ptr_data(ii) <= rd_ptr_data(ii)+1;
		end if;  -- rd_data
	end loop;
	
	
end if; -- RST/CLK
end process;	

RESET_CCNT <= processing_start; --START_PROC0;	
START_PROC <= START_PROC0;
working <= PROC_WORKING;

-- Rejestr statusu odczytywany komend� :SR
gen_stat_reg: for ii in 0 to FFTS_NUM-1 generate 
	STATUS_REGISTER(ii) <= std_logic_vector(to_unsigned(ii, 4)) & dcnt_ovf(ii) & PROC_FINISHED(ii) & PROC_WORKING(ii) & START_PROC0(ii);
end generate gen_stat_reg;

fft0_status <= status_register(0);
fft1_status <= status_register(1);
fft2_status <= status_register(2);
fft3_status <= status_register(3);


selected_dout_data_ram <= dout_data_ram(mem_bank_select);
--selected_dout_result_ram <= dout_result_ram(mem_bank_select);
selected_dcnt <= dcnt(mem_bank_select);
selected_ccnt <= ccnt(mem_bank_select);
--selected_wr_result <= wr_result(mem_bank_select);
--selected_rd_data <= rd_data(mem_bank_select);
selected_STATUS_REGISTER <= STATUS_REGISTER(mem_bank_select);
gen_mem_bank_mux: for ii in 0 to FFTS_NUM-1 generate
	addr_rd(ii) <= selected_addr_rd when mem_bank_select = ii else (others => '0');
	wr_ptr(ii) <= selected_wr_ptr when mem_bank_select = ii else (others => '0');
	WR_Data_RAM_8bit(ii) <= selected_WR_Data_RAM_8bit when mem_bank_select = ii else '0';
	WR_Result_RAM_8bit(ii) <= selected_WR_Result_RAM_8bit when mem_bank_select = ii else '0';
end generate gen_mem_bank_mux;


dzielnik_czestotliwosci: process (clk)
begin
if rising_edge(clk) then
	if cntdiv1=(DIV_RATE-1) then	
		cntdiv1<=0;
		led_miga <= not led_miga;
		if led_idzie=X"00" then
			led_idzie <=X"01";
		else
			led_idzie <= led_idzie(6 downto 0) & led_idzie(7);
		end if;
	else
		cntdiv1 <= cntdiv1 + 1;
	end if;
end if;
end process;

LED_BLINK <= led_miga;
LED_MOVE <= led_idzie;

end Archie;

