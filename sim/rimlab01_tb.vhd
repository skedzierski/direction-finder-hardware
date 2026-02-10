library ieee;
use ieee.std_logic_1164.all;

use work.rim.all;

entity rimlab01_tb is
end rimlab01_tb;

architecture arch of rimlab01_tb is

constant FFTS_NUM : natural := 4;
constant PERIOD : time := 10 ns;

signal clk, rst : std_logic := '0';
signal rxd, txd : std_logic;

signal s_START_PROC : STD_LOGIC_VECTOR(0 to FFTS_NUM-1);  -- sygna� wyzwalaj�cy algorytm
signal s_PROC_WORKING : STD_LOGIC_VECTOR(0 to FFTS_NUM-1); -- flaga sygnalizuj�ca dzia�anie algorytmu

signal s_DOUT_DATA : STD_LOGIC_2D_VECTOR (0 to FFTS_NUM-1)(31 downto 0); -- 32-bitowe dane wej�ciowe dla algorytmu
signal s_RD_DATA : STD_LOGIC_VECTOR(0 to FFTS_NUM-1); -- sygna� odczytuj�cy s�owo z dout_data

signal s_DIN_RESULT : STD_LOGIC_2D_VECTOR (0 to FFTS_NUM-1)(31 downto 0); -- 32-bitowy wynik przys�any z algorytmu
signal s_WR_RESULT : STD_LOGIC_VECTOR (0 to FFTS_NUM-1); -- sygna� wpisuj�cy nowy wynik z din_result			  

-- Testowe wyj�cia do sterowania LED
signal s_LED_BLINK : STD_LOGIC;
signal s_LED_MOVE : STD_LOGIC_VECTOR (7 downto 0);

signal s_trg : std_logic;

begin

dut: entity work.rimlab01
generic map(
    IS_SIM => true
)
port map (
    clk => clk,
    rst => rst,
    rxd => txd,
    txd => rxd,

    START_PROC => s_START_PROC,
    PROC_WORKING => s_PROC_WORKING,

    DOUT_DATA => s_DOUT_DATA,
    RD_DATA => s_RD_DATA,
    DIN_RESULT => s_DIN_RESULT,
    WR_RESULT => s_WR_RESULT,
    LED_BLINK => s_LED_BLINK,
    LED_MOVE => s_LED_MOVE
);

gen_clk : process
begin
    clk <= '0';
    wait for PERIOD/2;
    clk <= '1';
    wait for PERIOD/2;
end process ; -- gen_clk

sender: entity work.uart_sender
port map(
    file_path => "/home/szymon/projects/mgr/send_data.txt",
    txd => txd,
    trg => s_trg
);

stimuli: process
begin
    --txd <= '1';
    s_trg <= '0';
    rst <= '1';
    wait for PERIOD;
    rst <= '0';
    wait for PERIOD;
    s_trg <= '1';
    wait;

end process;

end architecture ; -- arch