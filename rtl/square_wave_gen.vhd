library ieee;
use ieee.std_logic_1164.all;
entity square_wave_gen is
    port (
        clk : in std_logic;
        rst : in std_logic;
        sig_o : out std_logic_vector(63 downto 0)
    );
end entity square_wave_gen;

architecture rtl of square_wave_gen is
    signal period_cnt: natural;
    signal s_sig : std_logic_vector(63 downto 0);
    constant high : std_logic_vector(63 downto 0) := x"aeaeaeaeaeaeaeae";
begin
    
    sig_o <= s_sig;
    sig_gen: process(clk)
    begin
        if rising_edge(clk) then
            if rst = '0' then
                period_cnt <= 0;
                s_sig <= (others => '0');
            else
                period_cnt <= period_cnt + 1;
                if period_cnt = 9 then
                    period_cnt <= 0;
                    if s_sig = x"0000000000000000" then
                        s_sig <= high;
                    else
                        s_sig <= (others => '0');
                    end if;
                end if;
            end if;
        end if;
    end process sig_gen;
    
end architecture rtl;