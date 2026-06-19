library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;

entity mag16 is
generic(
    DATA_WIDTH: natural := 32
);
Port (
in_re : in STD_LOGIC_VECTOR (DATA_WIDTH-1 downto 0);
in_im : in STD_LOGIC_VECTOR (DATA_WIDTH-1 downto 0);
clk : in STD_LOGIC;
rst: in std_logic;
mag_out: out STD_LOGIC_VECTOR (DATA_WIDTH-1 downto 0)
);
end mag16;

architecture rtl of mag16 is
    signal I, Q: signed(DATA_WIDTH-1 downto 0);
    signal s_max, s_min, beta_dot_min: signed(DATA_WIDTH-1 downto 0);


begin
    
    process(clk, rst)
    begin
        if rst = '1' then
            mag_out <= (others => '0');
            s_max <= (others => '0');
            s_min <= (others => '0');
            beta_dot_min <= (others => '0');
            I <= (others => '0');
            Q <= (others => '0');
        elsif rising_edge(clk) then
            I <= abs(signed(in_re));
            Q <= abs(signed(in_im));
            if I >= Q then
                s_max <= I;
                s_min <= Q;
            else
                s_max <= Q;
                s_min <= I;
            end if;
            beta_dot_min <= s_min srl 3;
            mag_out <= std_logic_vector(s_max + beta_dot_min);
        end if;
    end process;
    
end architecture rtl;