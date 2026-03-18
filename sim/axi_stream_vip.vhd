library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;

use std.textio.all;

entity axi_stream_vip is
    port (
        clk: in std_logic;
        rst: in std_logic;
        axim_tdata: out std_logic_vector(31 downto 0);
        axim_tvalid: out std_logic;
        axim_tready: in std_logic
    );
end entity axi_stream_vip;

architecture rtl of axi_stream_vip is
    
begin
    
    tx: process is
        file read_file : text open read_mode is "/home/szymon/projects/mgr/hardware/signal.txt";
        variable line_v: line;
        variable value: integer;
        variable good: boolean;
    begin
        axim_tdata <= (others => '0');
        axim_tvalid <= '0';
        wait until rst = '0';
        while not endfile(read_file) loop
            if endfile(read_file) then
                exit;
            end if;
            if axim_tready = '1' then
                readline(read_file, line_v);
                read(line_v, value, good);
                axim_tvalid <= '1';
                axim_tdata <= std_logic_vector(to_unsigned(value, axim_tdata'length));
            else
                axim_tvalid <= '0';
            end if;
            wait until rising_edge(clk);
        end loop;
        axim_tdata <= (others => '0');
        axim_tvalid <= '0';
        wait;
    end process tx;
    
end architecture rtl;