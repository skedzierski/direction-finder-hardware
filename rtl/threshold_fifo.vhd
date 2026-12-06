library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;

entity threshold_fifo is
  generic (
    THRESHOLD_FIFO_SIZE: positive := 4;
    MIN_BIN_DISTANCE: natural := 10
  );
  port (
    clk: in std_logic;
    rst: in std_logic;
    start_proc: in std_logic;
    result_wr: in std_logic;
    proc_working: in std_logic;
    result_cnt: in std_logic_vector(15 downto 0);
    s_magnitude: in std_logic_vector(31 downto 0);
    threshold_from_cpu: in std_logic_vector(15 downto 0);
    wr_ptr_result: in std_logic_vector(11 downto 0);
    threshold_fifo_pop: in std_logic;
    threshold_addr: out std_logic_vector(11 downto 0);
    threshold_fifo_has_data: out std_logic
  );
end entity threshold_fifo;

architecture rtl of threshold_fifo is
  type fifo_mem_t is array (0 to THRESHOLD_FIFO_SIZE-1) of std_logic_vector(11 downto 0);
  signal fifo_mem: fifo_mem_t;
  signal wr_count: natural range 0 to THRESHOLD_FIFO_SIZE := 0;
  signal rd_count: natural range 0 to THRESHOLD_FIFO_SIZE := 0;
  signal detection_distance: natural := 0;
begin
  process(clk, rst)
  begin
    if rst = '1' then
      wr_count <= 0;
      rd_count <= 0;
      detection_distance <= 0;
      for i in fifo_mem'range loop
        fifo_mem(i) <= (others => '0');
      end loop;
    elsif rising_edge(clk) then
      if start_proc = '1' then
        wr_count <= 0;
        rd_count <= 0;
        detection_distance <= 0;
      else
        if threshold_fifo_pop = '1' and rd_count < wr_count then
          rd_count <= rd_count + 1;
        end if;

        if result_wr = '1' and proc_working = '1' and result_cnt /= x"FFFF" then
          detection_distance <= detection_distance + 1;
          if unsigned(s_magnitude) > resize(unsigned(threshold_from_cpu), s_magnitude'length)
              and detection_distance > MIN_BIN_DISTANCE
              and wr_count < THRESHOLD_FIFO_SIZE-1 then
            fifo_mem(wr_count) <= std_logic_vector(
              unsigned(wr_ptr_result) - to_unsigned(3, wr_ptr_result'length)
            );
            wr_count <= wr_count + 1;
            detection_distance <= 0;
          end if;
        end if;
      end if;
    end if;
  end process;

  threshold_fifo_has_data <= '1' when rd_count < wr_count else '0';
  threshold_addr <= fifo_mem(rd_count) when rd_count < wr_count else (others => '0');
end architecture rtl;
