library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use IEEE.numeric_std.all;

entity ace is
    port (
        clk : in std_logic;
        rst : in std_logic;
        enable: in std_logic;
        left_arg: std_logic_vector(31 downto 0);
        right_arg: std_logic_vector(31 downto 0);
        result: out std_logic_vector(31 downto 0)
    );
end ace;

architecture rtl of ace is

signal sum: std_logic_vector(31 downto 0);

begin

core: process(clk, rst) is
    variable diff: std_logic_vector(31 downto 0);
begin
    if rst = '1' then
        sum <= (others => '0');
    elsif rising_edge(clk) then
        if enable = '1' then
            diff := left_arg - right_arg;
            sum <= sum + diff;
        else
            sum <= sum;
        end if;
    end if;
end process;
result <= sum;

end architecture;