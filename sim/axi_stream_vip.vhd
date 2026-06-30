library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;

use std.textio.all;

entity axi_stream_vip is
    generic (
        file_name: string := ""
    );
    port (
        clk: in std_logic;
        rst: in std_logic;
        axim_tdata: out std_logic_vector(31 downto 0);
        axim_tvalid: out std_logic;
        axim_tready: in std_logic;
        data_index: out natural
    );
end entity axi_stream_vip;

architecture rtl of axi_stream_vip is

    signal s_data_index : natural;
    
begin
    data_index <= s_data_index;
    tx: process is
        file read_file : text open read_mode is file_name;
        variable line_v: line;
        variable im: integer;
        variable re: integer;
        variable im_vec, re_vec: std_logic_vector(15 downto 0);
        variable good: boolean;
    begin
        axim_tdata <= (others => '0');
        axim_tvalid <= '0';
        s_data_index <= 0;
        wait until rst = '0';
        while not endfile(read_file) loop
            axim_tvalid <= '1';
            if endfile(read_file) then
                axim_tvalid <= '0';
                exit;
            end if;
            if axim_tready = '1' then
                readline(read_file, line_v);
                read(line_v, im, good);
                read(line_v, re, good);
                im_vec := std_logic_vector(to_signed(im, im_vec'length));
                re_vec := std_logic_vector(to_signed(re, re_vec'length));
                axim_tdata <= im_vec & re_vec;
                s_data_index <= s_data_index + 1;
            end if;
            wait until rising_edge(clk);
        end loop;
        axim_tdata <= (others => '0');
        axim_tvalid <= '0';
    end process tx;
    
end architecture rtl;