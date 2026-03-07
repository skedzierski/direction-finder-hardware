library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity fft_status_v1_0 is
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
end fft_status_v1_0;

architecture arch_imp of fft_status_v1_0 is

	-- component declaration
	component fft_status_v1_0_S00_AXILITE is
		generic (
		C_S_AXI_DATA_WIDTH	: integer	:= 32;
		C_S_AXI_ADDR_WIDTH	: integer	:= 4
		);
		port (
		fft0_status     : in std_logic_vector(7 downto 0);
		fft1_status     : in std_logic_vector(7 downto 0);
		fft2_status     : in std_logic_vector(7 downto 0);
		fft3_status     : in std_logic_vector(7 downto 0);
		
		S_AXI_ACLK	: in std_logic;
		S_AXI_ARESETN	: in std_logic;
		S_AXI_AWADDR	: in std_logic_vector(C_S_AXI_ADDR_WIDTH-1 downto 0);
		S_AXI_AWPROT	: in std_logic_vector(2 downto 0);
		S_AXI_AWVALID	: in std_logic;
		S_AXI_AWREADY	: out std_logic;
		S_AXI_WDATA	: in std_logic_vector(C_S_AXI_DATA_WIDTH-1 downto 0);
		S_AXI_WSTRB	: in std_logic_vector((C_S_AXI_DATA_WIDTH/8)-1 downto 0);
		S_AXI_WVALID	: in std_logic;
		S_AXI_WREADY	: out std_logic;
		S_AXI_BRESP	: out std_logic_vector(1 downto 0);
		S_AXI_BVALID	: out std_logic;
		S_AXI_BREADY	: in std_logic;
		S_AXI_ARADDR	: in std_logic_vector(C_S_AXI_ADDR_WIDTH-1 downto 0);
		S_AXI_ARPROT	: in std_logic_vector(2 downto 0);
		S_AXI_ARVALID	: in std_logic;
		S_AXI_ARREADY	: out std_logic;
		S_AXI_RDATA	: out std_logic_vector(C_S_AXI_DATA_WIDTH-1 downto 0);
		S_AXI_RRESP	: out std_logic_vector(1 downto 0);
		S_AXI_RVALID	: out std_logic;
		S_AXI_RREADY	: in std_logic
		);
	end component fft_status_v1_0_S00_AXILITE;

begin

-- Instantiation of Axi Bus Interface S00_AXILITE
fft_status_v1_0_S00_AXILITE_inst : fft_status_v1_0_S00_AXILITE
	generic map (
		C_S_AXI_DATA_WIDTH	=> C_S00_AXILITE_DATA_WIDTH,
		C_S_AXI_ADDR_WIDTH	=> C_S00_AXILITE_ADDR_WIDTH
	)
	port map (
		fft0_status 		=> fft0_status,
		fft1_status 		=> fft1_status,
		fft2_status 		=> fft2_status,
		fft3_status 		=> fft3_status,

		S_AXI_ACLK	    => s00_axilite_aclk,
		S_AXI_ARESETN	=> s00_axilite_aresetn,
		S_AXI_AWADDR	=> s00_axilite_awaddr,
		S_AXI_AWPROT	=> s00_axilite_awprot,
		S_AXI_AWVALID	=> s00_axilite_awvalid,
		S_AXI_AWREADY	=> s00_axilite_awready,
		S_AXI_WDATA	=> s00_axilite_wdata,
		S_AXI_WSTRB	=> s00_axilite_wstrb,
		S_AXI_WVALID	=> s00_axilite_wvalid,
		S_AXI_WREADY	=> s00_axilite_wready,
		S_AXI_BRESP	=> s00_axilite_bresp,
		S_AXI_BVALID	=> s00_axilite_bvalid,
		S_AXI_BREADY	=> s00_axilite_bready,
		S_AXI_ARADDR	=> s00_axilite_araddr,
		S_AXI_ARPROT	=> s00_axilite_arprot,
		S_AXI_ARVALID	=> s00_axilite_arvalid,
		S_AXI_ARREADY	=> s00_axilite_arready,
		S_AXI_RDATA	=> s00_axilite_rdata,
		S_AXI_RRESP	=> s00_axilite_rresp,
		S_AXI_RVALID	=> s00_axilite_rvalid,
		S_AXI_RREADY	=> s00_axilite_rready
	);

	-- Add user logic here

	-- User logic ends

end arch_imp;
