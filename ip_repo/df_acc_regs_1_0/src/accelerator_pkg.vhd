library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use IEEE.numeric_std.all;
use ieee.math_real.all;

package acc_pkg is
  
  type slv32_array is array (natural range <>) of std_logic_vector(31 downto 0);
  type slv64_array is array (natural range <>) of std_logic_vector(63 downto 0);
  function bit_width(n : integer) return integer;
  
end package acc_pkg;

package body acc_pkg is
    function bit_width(n : integer) return integer is
    begin
        -- Handle the edge case where n is 0 or 1, as log2(0) is undefined
        if n <= 1 then
            return 1;
        else
            return integer(ceil(log2(real(n))));
        end if;
    end function;
end package body;
