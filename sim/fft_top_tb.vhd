library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.math_real.all;

entity fft_top_tb is begin
end fft_top_tb;

architecture sim of fft_top_tb is

signal s_clk : std_logic;
signal s_rst : std_logic;
signal s_trg : std_logic;
signal rxd : std_logic;
signal txd : std_logic;
constant PERIOD : time := 10 ns;

begin

dut: entity work.fft_top
port map(
    clk => s_clk,
    rxd => txd,
    txd => rxd,
    btnC => s_rst,
    btnU => '0', -- przyciski
    btnR => '0',
    btnD => '0',
    btnL => '0',

    sw0 => '0', -- prze��czniki
    sw1 => '0',
    sw2 => '0',
    sw3 => '0',			  
    sw4 => '0',
                     
    led0 => open, -- LEDy
    led1 => open,
    led2 => open,
    led3 => open,
    led4 => open,
    led5 => open,
    led6 => open,
    led7 => open
);

sender: entity work.uart_sender
port map(
    file_path => "/home/szymon/projects/mgr/uart_input.txt",
    txd => txd,
    trg => s_trg
);

process is begin
    s_clk <= '1';
    wait for PERIOD/2;
    s_clk <= '0';
    wait for PERIOD/2;
end process;

process is begin
    s_trg <= '0';
    s_rst <= '1';
    wait for PERIOD;
    s_rst <= '0';
    wait for PERIOD;
    s_trg <= '1';
    wait;
end process;

end architecture sim; -- arch
