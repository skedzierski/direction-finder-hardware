library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;

entity mag16_tb is
end entity mag16_tb;

architecture sim of mag16_tb is
    signal s_re, s_im, s_mag: std_logic_vector(15 downto 0);
begin
    
dut: entity work.mag16
port map(
    clk => '0',
    in_re => s_re,
    in_im => s_im,
    mag_out => s_mag
);

stimuli: process
begin
    s_re <= (others => '0');
    s_im <= (others => '0');
    wait for 1 ns;
    s_re <= x"0004";
    s_im <= x"0001";
    wait for 1 ns;
    s_re <= x"0010";
    s_im <= x"0023";
    wait;
end process stimuli;
    
end architecture sim;