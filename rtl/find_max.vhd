library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;

entity find_max is
    port (
        clk: in std_logic;
        rst: in std_logic;
        done_i: in std_logic; 
        data_i: in std_logic_vector(15 downto 0);
        data_valid: in std_logic;
        data_ready: in std_logic;
        max_val_o: out std_logic_vector(15 downto 0);
        max_addr_o: out std_logic_vector(11 downto 0)
    );
end entity find_max;

architecture rtl of find_max is
    type state_t is (IDLE, LOOKING);
    signal state: state_t;
    signal cur_max: signed(15 downto 0);
    signal s_addr, s_max_addr: unsigned(15 downto 0);
begin
    
    finder: process(clk, rst)
    begin
        if rst = '1' then
            s_max_addr <= (others => '0');
            cur_max <= (others => '0');
            s_addr <= (others => '0');
            max_addr_o <= (others => '0');
            max_val_o <= (others => '0');
        elsif rising_edge(clk) then
            if data_valid = '1' and data_ready = '1' then
                s_addr <= s_addr + 1;
                if signed(data_i) > cur_max then
                    cur_max <= signed(data_i);
                    s_max_addr <= s_addr;
                end if;
            end if;

            if done_i = '1' then
                max_addr_o <= std_logic_vector(s_max_addr(11 downto 0));
                max_val_o <= std_logic_vector(cur_max);
            end if;
        end if;

    end process finder;
    
end architecture rtl;