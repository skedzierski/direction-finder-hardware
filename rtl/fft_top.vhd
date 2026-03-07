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
  	generic (
		-- Users to add parameters here

		-- User parameters ends
		-- Do not modify the parameters beyond this line


		-- Parameters of Axi Slave Bus Interface S00_AXILITE
		C_S00_AXILITE_DATA_WIDTH	: integer	:= 32;
		C_S00_AXILITE_ADDR_WIDTH	: integer	:= 4
	);
    Port ( -- Wyprowadzenia uk�adu FPGA wykorzystywane na p�ycie ewaluacyjnej
           clk : in  STD_LOGIC; -- zegar 100MHz z generatora na p�ytce ewaluacyjnej
           rxd : in  STD_LOGIC; -- szeregowe wej�cie danych z portu UART
           txd : out  STD_LOGIC;-- szeregowe wyj�cie danych do portu UART
           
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

           axilite_awaddr	: in std_logic_vector(C_S00_AXILITE_ADDR_WIDTH-1 downto 0);
           axilite_awprot	: in std_logic_vector(2 downto 0);
           axilite_awvalid	: in std_logic;
           axilite_awready	: out std_logic;
           axilite_wdata	: in std_logic_vector(C_S00_AXILITE_DATA_WIDTH-1 downto 0);
           axilite_wstrb	: in std_logic_vector((C_S00_AXILITE_DATA_WIDTH/8)-1 downto 0);
           axilite_wvalid	: in std_logic;
           axilite_wready	: out std_logic;
           axilite_bresp	: out std_logic_vector(1 downto 0);
           axilite_bvalid	: out std_logic;
           axilite_bready	: in std_logic;
           axilite_araddr	: in std_logic_vector(C_S00_AXILITE_ADDR_WIDTH-1 downto 0);
           axilite_arprot	: in std_logic_vector(2 downto 0);
           axilite_arvalid	: in std_logic;
           axilite_arready	: out std_logic;
           axilite_rdata	: out std_logic_vector(C_S00_AXILITE_DATA_WIDTH-1 downto 0);
           axilite_rresp	: out std_logic_vector(1 downto 0);
           axilite_rvalid	: out std_logic;
           axilite_rready	: in std_logic;
			  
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

			  DOUT_DATA : out STD_LOGIC_32bit_VECTOR (0 to FFTS_NUM-1); -- 16-bitowe dane wej�ciowe dla algorytmu
			  RD_DATA : in  STD_LOGIC_VECTOR(0 to FFTS_NUM-1); -- sygna� odczytuj�cy s�owo z dout_data

			  DIN_RESULT : in  STD_LOGIC_32bit_VECTOR (0 to FFTS_NUM-1); -- 16-bitowy wynik przys�any z algorytmu
			  WR_RESULT : in  STD_LOGIC_VECTOR(0 to FFTS_NUM-1); -- sygna� wpisuj�cy nowy wynik z din_result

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
    FFT_DIN: in STD_LOGIC_32bit_VECTOR (0 to FFTS_NUM-1);
    FFT_DOUT: out STD_LOGIC_32bit_VECTOR (0 to FFTS_NUM-1);
    RESULT_WR: out STD_LOGIC_VECTOR(0 to FFTS_NUM-1);
    PROC_WORKING: out STD_LOGIC_VECTOR(0 to FFTS_NUM-1)
  );
end component;

component fft_status_v1_0 is
	generic (
		-- Users to add parameters here

		-- User parameters ends
		-- Do not modify the parameters beyond this line


		-- Parameters of Axi Slave Bus Interface S00_AXILITE
		C_S00_AXILITE_DATA_WIDTH	: integer	:= 32;
		C_S00_AXILITE_ADDR_WIDTH	: integer	:= 4
	);
	port (
		-- Users to add ports here
		fft0_status     : in std_logic_vector(7 downto 0);
		fft1_status     : in std_logic_vector(7 downto 0);
		fft2_status     : in std_logic_vector(7 downto 0);
		fft3_status     : in std_logic_vector(7 downto 0);
		-- User ports ends
		-- Do not modify the ports beyond this line


		-- Ports of Axi Slave Bus Interface S00_AXILITE
		s00_axilite_aclk	: in std_logic;
		s00_axilite_aresetn	: in std_logic;
		s00_axilite_awaddr	: in std_logic_vector(C_S00_AXILITE_ADDR_WIDTH-1 downto 0);
		s00_axilite_awprot	: in std_logic_vector(2 downto 0);
		s00_axilite_awvalid	: in std_logic;
		s00_axilite_awready	: out std_logic;
		s00_axilite_wdata	: in std_logic_vector(C_S00_AXILITE_DATA_WIDTH-1 downto 0);
		s00_axilite_wstrb	: in std_logic_vector((C_S00_AXILITE_DATA_WIDTH/8)-1 downto 0);
		s00_axilite_wvalid	: in std_logic;
		s00_axilite_wready	: out std_logic;
		s00_axilite_bresp	: out std_logic_vector(1 downto 0);
		s00_axilite_bvalid	: out std_logic;
		s00_axilite_bready	: in std_logic;
		s00_axilite_araddr	: in std_logic_vector(C_S00_AXILITE_ADDR_WIDTH-1 downto 0);
		s00_axilite_arprot	: in std_logic_vector(2 downto 0);
		s00_axilite_arvalid	: in std_logic;
		s00_axilite_arready	: out std_logic;
		s00_axilite_rdata	: out std_logic_vector(C_S00_AXILITE_DATA_WIDTH-1 downto 0);
		s00_axilite_rresp	: out std_logic_vector(1 downto 0);
		s00_axilite_rvalid	: out std_logic;
		s00_axilite_rready	: in std_logic
	);
end component;

signal FFT_RFD : STD_LOGIC_VECTOR(0 to FFTS_NUM-1);
signal FFT_DIN, FFT_DOUT : STD_LOGIC_32bit_VECTOR (0 to FFTS_NUM-1);

-- Sygna�y do komunikacji z algorytmem przetwarzania danych
signal START_PROC : STD_LOGIC_VECTOR(0 to FFTS_NUM-1);    -- sygna� wyzwalaj�cy algorytm
signal PROC_WORKING : STD_LOGIC_VECTOR(0 to FFTS_NUM-1);  -- flaga sygnalizuj�ca dzia�anie algorytmu

signal SRC_DATA : STD_LOGIC_32bit_VECTOR (0 to FFTS_NUM-1); -- 32-bitowe dane wej�ciowe dla algorytmu
signal SRC_RD : STD_LOGIC_VECTOR(0 to FFTS_NUM-1); -- sygna� odczytuj�cy s�owo z dout_data (zezwala na podanie nast�pnego s�owa)

signal RESULT_DATA : STD_LOGIC_32bit_VECTOR (0 to FFTS_NUM-1); -- 32-bitowy wynik przys�any z algorytmu
signal RESULT_WR : STD_LOGIC_VECTOR(0 to FFTS_NUM-1); -- sygna� wpisuj�cy nowy wynik podany na din_result

signal RST : STD_LOGIC; -- zerowanie wszystkich automat�w (aktywny stan H)			  
signal TXD2 : STD_LOGIC;

signal s_fft0_status, s_fft1_status, s_fft2_status, s_fft3_status: std_logic_vector(7 downto 0);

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

  bram0_we =>   bram0_we,
  bram0_addr =>   bram0_addr,
  bram0_din =>   bram0_din,
  bram0_dout =>   bram0_dout,

  bram1_we =>   bram1_we,
  bram1_addr =>   bram1_addr,
  bram1_din =>   bram1_din,
  bram1_dout =>   bram1_dout,

  bram2_we =>   bram2_we,
  bram2_addr =>   bram2_addr,
  bram2_din =>   bram2_din,
  bram2_dout =>   bram2_dout,

  bram3_we =>   bram3_we,
  bram3_addr =>   bram3_addr,
  bram3_din =>   bram3_din,
  bram3_dout =>   bram3_dout,

  fft0_status => s_fft0_status,
  fft1_status => s_fft1_status,
  fft2_status => s_fft2_status,
  fft3_status => s_fft3_status,

	LED_BLINK => led7
);

fft_status: fft_status_v1_0 port map(
		-- Users to add ports here
    fft0_status => s_fft0_status,
    fft1_status => s_fft1_status,
    fft2_status => s_fft2_status,
    fft3_status => s_fft3_status,
		-- User ports ends
		-- Do not modify the ports beyond this line


		-- Ports of Axi Slave Bus Interface S00_AXILITE
		s00_axilite_aclk	=> clk,
		s00_axilite_aresetn	=> not rst,
		s00_axilite_awaddr => axilite_awaddr,
		s00_axilite_awprot => axilite_awprot,
		s00_axilite_awvalid => axilite_awvalid,
		s00_axilite_awready => axilite_awready,
		s00_axilite_wdata => axilite_wdata,
		s00_axilite_wstrb => axilite_wstrb,
		s00_axilite_wvalid => axilite_wvalid,
		s00_axilite_wready => axilite_wready,
		s00_axilite_bresp => axilite_bresp,
		s00_axilite_bvalid => axilite_bvalid,
		s00_axilite_bready => axilite_bready,
		s00_axilite_araddr => axilite_araddr,
		s00_axilite_arprot => axilite_arprot,
		s00_axilite_arvalid => axilite_arvalid,
		s00_axilite_arready => axilite_arready,
		s00_axilite_rdata => axilite_rdata,
		s00_axilite_rresp => axilite_rresp,
		s00_axilite_rvalid => axilite_rvalid,
		s00_axilite_rready => axilite_rready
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
