library ieee;
use ieee.std_logic_1164.all;

use STD.textio.all;
use ieee.std_logic_textio.all;
use ieee.numeric_std.all;

entity uart_sender is
  port (
    file_path : in string;
    trg : in std_logic;
    txd : out std_logic
  );
end uart_sender;

architecture arch of uart_sender is

procedure send_byte(signal data : in std_logic_vector(7 downto 0); signal txd : out std_logic) is
    constant BAUD : natural := 115200;
    constant bit_time : time := 8.67 us;
begin
  wait for bit_time;
  txd <= '0';
    for ii in 0 to 7 loop
      wait for bit_time;
      txd <= data(ii);
    end loop;
    wait for bit_time;
    txd <= '1';
end procedure;

signal s_sample : std_logic_vector(7 downto 0);

begin

send_file: process is
  file f : text;
  variable v_line : line;
  variable sample : natural range 0 to 255;
begin
  txd <= '1';
  wait until rising_edge(trg);
  file_open(f, file_path, read_mode);
  while not endfile(f) loop
    readline(f, v_line);
    read(v_line, sample);
    s_sample <= std_logic_vector(to_unsigned(sample, s_sample'length));
    send_byte(s_sample, txd);
  end loop;
end process;

end architecture ; -- arch