library ieee;
use ieee.std_logic_1164.all;

entity fft_test_tb is
end entity fft_test_tb;

architecture sim of fft_test_tb is
    signal clk : std_logic := '0';
    signal rst : std_logic := '0';
    signal s_start_proc : std_logic := '0';
    constant PERIOD : time := 10ns;
begin
    
    clk_gen: process begin
        wait for PERIOD/2;
        clk <= '1';
        wait for PERIOD/2;
        clk <= '0';
    end process;

    dut: entity work.fft4_top
    port map(
        clk => clk,
        rst => rst,
        start_proc => s_start_proc
    );

    stimulus: process begin
        wait for 2*PERIOD;
        rst <= '1';
        wait for PERIOD;
        s_start_proc <= '1';
    end process;
    
end architecture sim;