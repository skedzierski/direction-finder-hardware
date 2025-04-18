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
use ieee.std_logic_arith.all; 
use ieee.std_logic_unsigned.all;

Library UNISIM;
use UNISIM.vcomponents.all;

Library UNIMACRO;
use UNIMACRO.vcomponents.all;

entity rimlab01 is
    Port ( 
           -- Komunikacja ze �wiatem zewn�trznym	
           CLK : in  STD_LOGIC; -- zegar 100MHz z generatora na p�ytce ewaluacyjnej
           RST : in  STD_LOGIC; -- sygna� Reset, aktywny w stanie H
           RXD : in  STD_LOGIC; -- szeregowe wej�cie danych z portu UART
           TXD : out  STD_LOGIC;-- szeregowe wyj�cie danych do portu UART			  
			  			  
			  -- Komunikacja z algorytmem przetwarzania danych
			  START_PROC : out  STD_LOGIC;  -- sygna� wyzwalaj�cy algorytm
			  PROC_WORKING : in  STD_LOGIC; -- flaga sygnalizuj�ca dzia�anie algorytmu

			  DOUT_DATA : out STD_LOGIC_VECTOR (31 downto 0); -- 32-bitowe dane wej�ciowe dla algorytmu
			  RD_DATA : in  STD_LOGIC; -- sygna� odczytuj�cy s�owo z dout_data

			  DIN_RESULT : in  STD_LOGIC_VECTOR (31 downto 0); -- 32-bitowy wynik przys�any z algorytmu
			  WR_RESULT : in  STD_LOGIC; -- sygna� wpisuj�cy nowy wynik z din_result			  
			  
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

component rams_tdp_generic is
 generic (
	  ADDR_WIDTH : natural := 10;
	  DATA_DIDTH : natural := 32 );
 port(
  clka  : in  std_logic;
  clkb  : in  std_logic;
  ena   : in  std_logic;
  enb   : in  std_logic;
  wea   : in  std_logic;
  web   : in  std_logic;
  addra : in  std_logic_vector((ADDR_WIDTH-1) downto 0);
  addrb : in  std_logic_vector((ADDR_WIDTH-1) downto 0);
  dia   : in  std_logic_vector((DATA_DIDTH-1) downto 0);
  dib   : in  std_logic_vector((DATA_DIDTH-1) downto 0);
  doa   : out std_logic_vector((DATA_DIDTH-1) downto 0);
  dob   : out std_logic_vector((DATA_DIDTH-1) downto 0));
end component;


signal wrn,busy,rdn,data_ready,wr_gated: std_logic;
signal data_tx,data_rx : std_logic_vector(7 downto 0);

-- Pami�� DANYCH
-- Port A: 32-bitowy odczyt
signal rd_ptr_data : std_logic_vector(9 downto 0);
-- signal ZERO16:  std_logic_vector(15 downto 0);

-- Port B: 8-bitowy zapis/odczyt
signal dout_data_ram : std_logic_vector(7 downto 0);
signal addr_rd : std_logic_vector(11 downto 0);
signal addr_8bit, wr_ptr : std_logic_vector(11 downto 0);
signal WR_Data_RAM_8bit : std_logic;
signal WR_Data_RAM_8bit_v : std_logic_vector(0 downto 0);


-- Pami�� WYNIK�W
-- Port A: 32-bitowy zapis
signal addr_result_wr : std_logic_vector(9 downto 0);
signal wr_result_ram2 : std_logic_vector(3 downto 0);

-- Port B: 8-bitowy odczyt/zapis
signal dout_result_ram  : std_logic_vector(7 downto 0);
signal WR_Result_RAM_8bit : std_logic;
signal WR_Result_RAM_8bit_v : std_logic_vector(0 downto 0);




type typy_stanow is (IDLE, HDR1, HDR2, HDR3, HDR4, RDMEM, SENDMEM, CCNT1, CCNT2, CCNT3, CCNT4, DCNT1, DCNT2, SENDSUM1, SENDSUM2, END1, END2); 
signal stan,stan_rx: typy_stanow; 

signal DMA_START: std_logic;
--signal dma_busy : std_logic;

signal RESET_CCNT, working : std_logic;
signal ccnt : std_logic_vector (31 downto 0);
signal dcnt : std_logic_vector(15 downto 0);
signal cksum : std_logic_vector(15 downto 0);

signal rxwdt : std_logic_vector(23 downto 0);
signal RESET_RX_STAN : std_logic;
signal odczyt_mem, odczyt_mem_danych : std_logic;

signal STATUS_REGISTER : std_logic_vector(7 downto 0);

signal processing_start, START_PROC0, PROC_WORKING_REG, PROC_FINISHED, dcnt_ovf : std_logic;

constant DIV_RATE : integer := 10000000;
signal cntdiv1 : integer range 0 to (DIV_RATE-1);

signal led_miga : std_logic;
signal led_idzie : std_logic_vector (7 downto 0);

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

------------------------------------------------------------------------------
-- Blok pami�ci 1k x 16bit na DANE wysy�ane do zewn�trznego algorytmu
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
mem_data: BRAM_TDP_MACRO
   generic map (
      BRAM_SIZE => "36Kb", -- Target BRAM, "18Kb" or "36Kb" 
      DEVICE => "7SERIES", -- Target Device: "VIRTEX5", "VIRTEX6", "7SERIES", "SPARTAN6" 
      DOA_REG => 0, -- Optional port A output register (0 or 1)
      DOB_REG => 0, -- Optional port B output register (0 or 1)
      INIT_A => X"000000000", -- Initial values on A output port
      INIT_B => X"000000000", -- Initial values on B output port
      INIT_FILE => "NONE",
      READ_WIDTH_A => 32,   -- Valid values are 1-36 (19-36 only valid when BRAM_SIZE="36Kb")
      READ_WIDTH_B => 8,   -- Valid values are 1-36 (19-36 only valid when BRAM_SIZE="36Kb")
      SIM_COLLISION_CHECK => "ALL", -- Collision check enable "ALL", "WARNING_ONLY", 
                                    -- "GENERATE_X_ONLY" or "NONE" 
      SRVAL_A => X"000000000",   -- Set/Reset value for A port output
      SRVAL_B => X"000000000",   -- Set/Reset value for B port output
      WRITE_MODE_A => "WRITE_FIRST", -- "WRITE_FIRST", "READ_FIRST" or "NO_CHANGE" 
      WRITE_MODE_B => "WRITE_FIRST", -- "WRITE_FIRST", "READ_FIRST" or "NO_CHANGE" 
      WRITE_WIDTH_A => 32, -- Valid values are 1-36 (19-36 only valid when BRAM_SIZE="36Kb")
      WRITE_WIDTH_B => 8 -- Valid values are 1-36 (19-36 only valid when BRAM_SIZE="36Kb")
	  )
   port map (
		-- Port A : ODCZYT - wysy�anie danych 32-bitowych do zewn�trznego algorytmu
      DOA => dout_data, -- Output port-A data, width=32
      DIA => X"00000000",       -- Input port-A data, width=32
      ADDRA => rd_ptr_data, -- Input port-A address, width=11
      CLKA => CLK,     -- 1-bit input port-A clock
      ENA => '1',       -- 1-bit input port-A enable
      WEA => "0000",       -- Input port-A write enable, width defined by Port A depth
      REGCEA => '0', -- 1-bit input port-A output register enable
      RSTA => '0',     -- 1-bit input port-A reset

		-- Port B : 8-bitowy zapis z RS-232 lub testowy odczyt ca�ej pami�ci przez RS-232
      DOB => dout_data_ram,       -- Output port-B data, width=8
      DIB => data_rx,       -- Input port-B data, width=8
      ADDRB => addr_8bit,   -- Input port-B address, width=11
      CLKB => CLK,     -- 1-bit input port-B clock
      ENB => '1',       -- 1-bit input port-B enable
      WEB => WR_Data_RAM_8bit_v, -- Input port-B write enable, width defined by Port B depth
      REGCEB => '0', -- 1-bit input port-B output register enable
      RSTB => '0'     -- 1-bit input port-B reset
   );

WR_Data_RAM_8bit_v <= (others => WR_Data_RAM_8bit);


------------------------------------------------------------------------------
-- Blok pami�ci 1k x 32 na WYNIKI wpisane z zewn�trznego algorytmu
------------------------------------------------------------------------------
mem_result: BRAM_TDP_MACRO
   generic map (
      BRAM_SIZE => "36Kb", -- Target BRAM, "18Kb" or "36Kb" 
      DEVICE => "7SERIES", -- Target Device: "VIRTEX5", "VIRTEX6", "7SERIES", "SPARTAN6" 
      DOA_REG => 0, -- Optional port A output register (0 or 1)
      DOB_REG => 0, -- Optional port B output register (0 or 1)
      INIT_A => X"000000000", -- Initial values on A output port
      INIT_B => X"000000000", -- Initial values on B output port
      INIT_FILE => "NONE",
      READ_WIDTH_A => 32,   -- Valid values are 1-36 (19-36 only valid when BRAM_SIZE="36Kb")
      READ_WIDTH_B => 8,   -- Valid values are 1-36 (19-36 only valid when BRAM_SIZE="36Kb")
      SIM_COLLISION_CHECK => "ALL", -- Collision check enable "ALL", "WARNING_ONLY", 
                                    -- "GENERATE_X_ONLY" or "NONE" 
      SRVAL_A => X"000000000",   -- Set/Reset value for A port output
      SRVAL_B => X"000000000",   -- Set/Reset value for B port output
      WRITE_MODE_A => "WRITE_FIRST", -- "WRITE_FIRST", "READ_FIRST" or "NO_CHANGE" 
      WRITE_MODE_B => "WRITE_FIRST", -- "WRITE_FIRST", "READ_FIRST" or "NO_CHANGE" 
      WRITE_WIDTH_A => 32, -- Valid values are 1-36 (19-36 only valid when BRAM_SIZE="36Kb")
      WRITE_WIDTH_B => 8 -- Valid values are 1-36 (19-36 only valid when BRAM_SIZE="36Kb")
	  )
   port map (
		-- Port A : zapis 32-bitowy z zewn�trznego algorytmu
      DOA => open, -- Output port-A data, width=32
      DIA => din_result,       -- Input port-A data, width=32
      ADDRA => addr_result_wr, -- Input port-A address, width=10
      CLKA => CLK,     -- 1-bit input port-A clock
      ENA => '1',       -- 1-bit input port-A enable
      WEA => wr_result_ram2,       -- Input port-A write enable, width defined by Port A depth
      REGCEA => '0', -- 1-bit input port-A output register enable
      RSTA => '0',     -- 1-bit input port-A reset

		-- Port B : 8-bitowy odczyt ca�ej pami�ci przez RS-232 lub testowy zapis z RS-232
      DOB => dout_result_ram,       -- Output port-B data, width=8
      DIB => data_rx,       -- Input port-B data, width=8
      ADDRB => addr_8bit,   -- Input port-B address, width=12
      CLKB => CLK,     -- 1-bit input port-B clock
      ENB => '1',       -- 1-bit input port-B enable
      WEB => WR_Result_RAM_8bit_v, -- Input port-B write enable, width defined by Port B depth
      REGCEB => '0', -- 1-bit input port-B output register enable
      RSTB => '0'     -- 1-bit input port-B reset
   );

WR_Result_RAM_8bit_v <= (others => WR_Result_RAM_8bit);

-- 32-bitowy dost�p (WR) z portu A
addr_result_wr <= dcnt (9 downto 0);
--wr_result_ram2 <= wr_result & wr_result; -- tu by�a mo�liwo�� nadpisania pocz�tku BRAM

-- zabezpieczenie przed nadpisaniem pami�ci wynik�w: pozwala wpisa� tylko 1024 s�owa do pami�ci BRAM
wr_gated <= wr_result when dcnt(15 downto 10)="000000" else '0'; 
wr_result_ram2 <= wr_gated & wr_gated & wr_gated & wr_gated;

-- Prze��czanie adresu zapisu / odczytu pami�ci przez port 8-bitowy
addr_8bit <= wr_ptr when WR_Data_RAM_8bit='1' or WR_Result_RAM_8bit='1' else addr_rd;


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
	addr_rd <= (others => '0');
	DATA_TX <= X"00";	
--	dma_busy <='0';
	
elsif rising_edge(clk) then
	
   if stan=IDLE then -- oczekiwanie na sygna� START
		if DMA_START='1' 	then 	--dma_busy <='1';
										stan<=HDR1;
										addr_rd <= (others => '0');
										cksum <= X"0000";
		end if;
	
	elsif stan=HDR1 then -- nadanie 1 znaku nag��wka
		DATA_TX <= X"44";	
		if WRN='1' and BUSY='1' then WRN<='0';
												STAN<=HDR2;
		else WRN <= not BUSY;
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
		else WRN <= not BUSY;
		end if;		

	elsif stan=HDR4 then -- nadanie 4 znaku nag��wka
		if odczyt_mem='1' or odczyt_mem_danych='1' then
			DATA_TX <= X"3A";	
		else
			DATA_TX <= STATUS_REGISTER;
		end if;
		
		if WRN='1' and BUSY='1' then WRN<='0';												
				if odczyt_mem='1' or odczyt_mem_danych='1' then STAN<=RDMEM;
				else STAN <= IDLE;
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
			DATA_TX <= dout_result_ram;	   -- :ST, Odczyt pami�ci wynik�w
		elsif odczyt_mem_danych='1' then 
			DATA_TX <= dout_data_ram; -- :SU, Odczyt pami�ci danych
		end if;
	elsif stan=SENDMEM then -- wys�anie bajtu z RAM
		--DATA_TX <= dout_data_ram;		
		-- Odczyt 8-bitowo danych z jednej lub drugiej pami�ci
		if odczyt_mem='1' then 
			DATA_TX <= dout_result_ram;	   -- :ST, Odczyt pami�ci wynik�w
		elsif odczyt_mem_danych='1' then 
			DATA_TX <= dout_data_ram; -- :SU, Odczyt pami�ci danych
		end if;

		if WRN='1' then -- ju� wys�ano bajt do UART
			cksum <= cksum + DATA_TX; --dout_data_ram;	
			WRN <= '0';
			if addr_rd="111111111111" then
				stan <= CCNT1; -- Koniec przesy�ania zawarto�ci RAM
--				dma_busy <='0';
			else 
				addr_rd<=addr_rd+1;
				stan<=RDMEM;
			end if;			
		else WRN <= not BUSY; -- wys�a�, je�li UART gotowy
		end if;

	-- Nadanie 4 bajt�w licznika cykli
	elsif stan=CCNT1 then -- nadanie 1 bajtu z licznika cykli
		DATA_TX <= ccnt (7 downto 0); --X"77";	
		if WRN='1' and BUSY='1' then WRN<='0';
												cksum <= cksum + DATA_TX;
												STAN<=CCNT2;
		else WRN <= not BUSY;
		end if;		

	elsif stan=CCNT2 then -- nadanie 2 bajtu z licznika cykli
		DATA_TX <= ccnt (15 downto 8); --X"78";	
		if WRN='1' and BUSY='1' then WRN<='0';
												cksum <= cksum + DATA_TX;
												STAN<=CCNT3;
		else WRN <= not BUSY;
		end if;		


	elsif stan=CCNT3 then -- nadanie 3 bajtu z licznika cykli
		DATA_TX <= ccnt (23 downto 16); --X"79";	
		if WRN='1' and BUSY='1' then WRN<='0';
												cksum <= cksum + DATA_TX;
												STAN<=CCNT4;
		else WRN <= not BUSY;
		end if;		

	elsif stan=CCNT4 then -- nadanie 4 bajtu z licznika cykli
		DATA_TX <= ccnt (31 downto 24); --X"7A";	
		if WRN='1' and BUSY='1' then WRN<='0';
												cksum <= cksum + DATA_TX;
--												STAN<=SENDSUM1;
												STAN<=DCNT1;
		else WRN <= not BUSY;
		end if;		

	-- Nadanie 2 bajt�w licznika wpisanych danych "dcnt"
	elsif stan=DCNT1 then -- nadanie 1 bajtu licznika danych
		DATA_TX <= dcnt (7 downto 0); 
		if WRN='1' and BUSY='1' then WRN<='0';
												cksum <= cksum + DATA_TX;
												STAN<=DCNT2;
		else WRN <= not BUSY;
		end if;		

	elsif stan=DCNT2 then -- nadanie 2 bajtu licznika danych
		DATA_TX <= dcnt (15 downto 8); 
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
automat_odiorczy: process (RST, clk)
begin
if RST='1' then
   stan_rx <= IDLE; 	
	DMA_START<='0';
	rxwdt <= X"000000";
	RESET_RX_STAN<='0';
	processing_start<='0';
	wr_ptr <= (OTHERS => '0');
	
elsif rising_edge(clk) then
	
	rdn <= data_ready; -- Od razu czytamy odebrane bajty
	
	-- Obs�uga Watchdoga automatu odbiorczego
	if stan_rx=IDLE or (rdn='1' and data_ready='1') then
		rxwdt <= X"000000";
		RESET_RX_STAN<='0';
	elsif rxwdt = X"FFFFFF" then RESET_RX_STAN<='1';
	else rxwdt <= rxwdt+1;
	end if;
	
   if stan_rx=IDLE then -- oczekiwanie na sygna� START
		DMA_START<='0';
		processing_start<='0';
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
			if    data_rx=X"54" then stan_rx<=CCNT1; 	-- T					
			elsif data_rx=X"49" then stan_rx<=CCNT2; 	-- I								
			elsif data_rx=X"52" then stan_rx<=CCNT3; 	-- R
			elsif data_rx=X"44" then stan_rx<=CCNT4; 	-- D
			elsif data_rx=X"45" then stan_rx<=DCNT1; 	-- E
			elsif data_rx=X"55" then stan_rx<=DCNT2; 	-- U								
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
			if data_rx=X"0D" then odczyt_mem_danych<='1'; odczyt_mem<='0'; DMA_START<='1';-- <CR>
			end if;
			stan_RX <= IDLE;
		elsif RESET_RX_STAN='1' then stan_RX <= IDLE;	
		end if;	
	
	elsif stan_rx=CCNT2 then  -- odebrano komend� :SI
		if rdn='1' and data_ready='1'	then
			if data_rx=X"0D" then processing_start<='1';	-- <CR>
			end if;
			stan_RX <= IDLE;
		elsif RESET_RX_STAN='1' then stan_RX <= IDLE;	
		end if;	

	elsif stan_rx=CCNT3 then  -- odebrano komend� :SR
		if rdn='1' and data_ready='1'	then
			if data_rx=X"0D" then odczyt_mem<='0'; odczyt_mem_danych<='0'; DMA_START<='1';	-- <CR>
			end if;
			stan_RX <= IDLE;
		elsif RESET_RX_STAN='1' then stan_RX <= IDLE;	
		end if;	

	elsif stan_rx=CCNT4 then  -- odebrano :SD
		if rdn='1' and data_ready='1'	then
			if data_rx=X"3D" then stan_RX<=SENDMEM; wr_ptr <= (OTHERS => '0'); -- odebrano komend� :SD=
			else stan_RX <= IDLE;
			end if;			
		elsif RESET_RX_STAN='1' then stan_RX <= IDLE;	
		end if;	

	elsif stan_rx=DCNT1 then  -- odebrano :SE
		if rdn='1' and data_ready='1'	then
			if data_rx=X"3D" then stan_RX<=RDMEM; wr_ptr <= (OTHERS => '0'); -- odebrano komend� :SE=
			else stan_RX <= IDLE;
			end if;			
		elsif RESET_RX_STAN='1' then stan_RX <= IDLE;	
		end if;	

		
	elsif stan_rx=SENDMEM then  -- realizacja :SD= , wpisywanie danych z UART do pami�ci danych RAM 
		if rdn='1' and data_ready='1'	then
				if wr_ptr="11111111111" then stan_RX <= IDLE;
				else wr_ptr <= wr_ptr +1;
				end if;
		elsif RESET_RX_STAN='1' then stan_RX <= IDLE;	
		end if;	

	elsif stan_rx=RDMEM then  -- realizacja :SE= ,  wpisywanie danych z UART do pami�ci wynik�w RAM
		if rdn='1' and data_ready='1'	then
				if wr_ptr="11111111111" then stan_RX <= IDLE;
				else wr_ptr <= wr_ptr +1;
				end if;
		elsif RESET_RX_STAN='1' then stan_RX <= IDLE;	
		end if;	

	else stan_rx <= IDLE;
	end if; -- stan
	
end if; -- RST/CLK
end process;

-- realizacja :SD= , wpisywanie danych z UART do pami�ci danych RAM 
WR_Data_RAM_8bit <= '1' when stan_rx=SENDMEM  and rdn='1' and data_ready='1' else '0';

-- realizacja :SE= ,  wpisywanie danych z UART do pami�ci wynik�w RAM
WR_Result_RAM_8bit <= '1' when stan_rx=RDMEM  and rdn='1' and data_ready='1' else '0';


-- Uruchamianie zewn�trznego algorytmu przetwarzania danych
handshake: process (RST, clk)
begin
if RST='1' then
	START_PROC0 <= '0';
	PROC_WORKING_REG <= '0';
	PROC_FINISHED <= '0';	
elsif rising_edge(clk) then
	
   if processing_start='1' then -- oczekiwanie na sygna� START z automatu stanu RX, po odebraniu komendy :SI\x0D
		START_PROC0 <= '1';
		PROC_WORKING_REG <= '0';
		PROC_FINISHED <= '0';	
	elsif PROC_WORKING='1' then
		START_PROC0 <= '0';
		PROC_WORKING_REG <= '1';
	elsif PROC_WORKING='0' and PROC_WORKING_REG='1' then
		PROC_WORKING_REG <= '0';
		PROC_FINISHED <= '1';		
	end if;	
	
end if; -- RST/CLK
end process;	


-- Zliczanie czasu pracy zewn�trznego algorytmu przetwarzania danych,
-- zliczanie liczby wpisanych s��w wyniku i adresowanie pami�ci wynik�w,
-- adresowanie 16-bitowego odczytu z pami�ci danych
licznik_cykli: process (RST, RESET_CCNT, clk)
begin
if RST='1' or RESET_CCNT='1' then
   ccnt <= (others => '0');	
	dcnt <= (others => '0');
	dcnt_ovf <='0';	
	rd_ptr_data <= (others => '0');
	
elsif rising_edge(clk) then
	-- Zliczanie czasu pracy zewn�trznego algorytmu przetwarzania danych
	if working='1' then 
			ccnt <= ccnt + 1;
	end if; -- working
	
	-- Zliczanie liczby wpisanych s��w wyniku (i adresowanie pami�ci)
	if wr_result='1' then	   	   
	   --if not (dcnt=X"03FF") then 
	   if dcnt >= X"1000" then -- sygnalizacja przepe�nienia pami�ci
			dcnt_ovf<='1';
		end if;

	   if dcnt/=X"FFFF" then -- licznik dcnt zlicza tylko do 64k !
		  dcnt <= dcnt + 1;
		end if;
				
	end if; --wr_result
	
	-- Adresowanie 16-bitowego odczytu z pami�ci danych
	if rd_data='1' and not (rd_ptr_data="1111111111") then
		rd_ptr_data <= rd_ptr_data +1;
	end if;  -- rd_data
end if; -- RST/CLK
end process;	

RESET_CCNT <= processing_start; --START_PROC0;	
START_PROC <= START_PROC0;
working <= PROC_WORKING;

-- Rejestr statusu odczytywany komend� :SR 
STATUS_REGISTER <=  "0100" & dcnt_ovf & PROC_FINISHED & PROC_WORKING & START_PROC0;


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

