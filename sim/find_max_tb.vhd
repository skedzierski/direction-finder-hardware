library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;
use IEEE.math_real.all;

entity find_max_tb is
end entity find_max_tb;

architecture sim of find_max_tb is

    signal s_clk: std_logic;
    constant CLOCK_PERIOD: time := 10 ns;

    signal s_rst, start_look: std_logic;
    signal s_data: std_logic_vector(15 downto 0);
    signal s_rd_addr, s_wr_addr: std_logic_vector(11 downto 0);
    signal s_max_val: std_logic_vector(15 downto 0);
    signal s_max_addr: std_logic_vector(11 downto 0);
    signal s_done, s_valid, s_ready: std_logic;

    type memory_t is array(0 to 4095) of std_logic_vector(15 downto 0);
    signal bram: memory_t;
    
begin
    
    clk_gen: process
    begin
        s_clk <= '0';
        wait for CLOCK_PERIOD/2;
        s_clk <= '1';
        wait for CLOCK_PERIOD/2;
    end process clk_gen;

    dut: entity work.find_max
    port map(
        clk => s_clk,
        rst => s_rst,
        done_i => s_done,
        data_i => s_data,
        data_valid => s_valid,
        data_ready => s_ready,
        max_val_o => s_max_val,
        max_addr_o => s_max_addr
    );

    s_data <= bram(to_integer(unsigned(s_rd_addr)));

    stimuli: process is
        	
        variable seed1, seed2 : integer := 999;
        impure function rand_slv(len : integer) return std_logic_vector is
            variable r : real;
            variable slv : std_logic_vector(len - 1 downto 0);
            begin
            for i in slv'range loop
                uniform(seed1, seed2, r);
                slv(i) := '1' when r > 0.5 else '0';
            end loop;
            return slv;
        end function;
    begin
        s_rst <= '1';
        s_done <= '0';
        s_valid <= '0';
        s_ready <= '0';
        for i in 0 to 4095 loop
            bram(i) <= rand_slv(16);
            wait for 0 ps;
        end loop;
        s_rst <= '0';
        wait for 8*CLOCK_PERIOD;
        
        for i in 0 to 4095 loop
            s_valid <= '1';
            s_ready <= '1';
            s_data <= bram(i);
            wait for CLOCK_PERIOD;
        end loop;
        s_done <= '1';
        wait for CLOCK_PERIOD;
        wait;
    end process stimuli;
    
end architecture sim;