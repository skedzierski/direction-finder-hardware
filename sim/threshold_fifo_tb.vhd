library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;
use std.env.all;

entity threshold_fifo_tb is
end entity threshold_fifo_tb;

architecture sim of threshold_fifo_tb is
  constant FIFO_SIZE: positive := 4;
  constant MIN_DISTANCE: natural := 2;
  constant CLOCK_PERIOD: time := 10 ns;

  signal clk: std_logic := '0';
  signal rst: std_logic := '1';
  signal start_proc: std_logic := '0';
  signal result_wr: std_logic := '0';
  signal proc_working: std_logic := '0';
  signal result_cnt: std_logic_vector(15 downto 0) := (others => '0');
  signal s_magnitude: std_logic_vector(31 downto 0) := (others => '0');
  signal threshold_from_cpu: std_logic_vector(15 downto 0) := (others => '0');
  signal wr_ptr_result: std_logic_vector(11 downto 0) := (others => '0');
  signal threshold_fifo_pop: std_logic := '0';
  signal threshold_addr: std_logic_vector(11 downto 0);
  signal threshold_fifo_has_data: std_logic;
begin
  clk <= not clk after CLOCK_PERIOD / 2;

  dut: entity work.threshold_fifo
    generic map (
      THRESHOLD_FIFO_SIZE => FIFO_SIZE,
      MIN_BIN_DISTANCE => MIN_DISTANCE
    )
    port map (
      clk => clk,
      rst => rst,
      start_proc => start_proc,
      result_wr => result_wr,
      proc_working => proc_working,
      result_cnt => result_cnt,
      s_magnitude => s_magnitude,
      threshold_from_cpu => threshold_from_cpu,
      wr_ptr_result => wr_ptr_result,
      threshold_fifo_pop => threshold_fifo_pop,
      threshold_addr => threshold_addr,
      threshold_fifo_has_data => threshold_fifo_has_data
    );

  stimulus: process
    procedure write_detection(address: natural) is
    begin
      proc_working <= '1';
      result_wr <= '1';
      s_magnitude <= std_logic_vector(to_unsigned(101, s_magnitude'length));
      wr_ptr_result <= std_logic_vector(to_unsigned(address + 3, wr_ptr_result'length));
      for i in 0 to MIN_DISTANCE + 1 loop
        wait until rising_edge(clk);
        wait for 1 ns;
      end loop;
    end procedure;
  begin
    threshold_from_cpu <= std_logic_vector(to_unsigned(100, threshold_from_cpu'length));
    wait for 2 * CLOCK_PERIOD;
    rst <= '0';
    wait until rising_edge(clk);
    wait for 1 ns;
    assert threshold_fifo_has_data = '0'
      report "FIFO should be empty after reset" severity failure;

    s_magnitude <= std_logic_vector(to_unsigned(100, s_magnitude'length));
    result_wr <= '1';
    proc_working <= '1';
    for i in 0 to 5 loop
      wait until rising_edge(clk);
      wait for 1 ns;
    end loop;
    assert threshold_fifo_has_data = '0'
      report "A magnitude equal to the threshold must not be stored" severity failure;

    start_proc <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    start_proc <= '0';
    result_wr <= '0';
    wait until rising_edge(clk);
    wait for 1 ns;

    write_detection(16#010#);
    assert threshold_fifo_has_data = '1' and threshold_addr = x"010"
      report "FIFO did not store the first threshold address" severity failure;
    write_detection(16#020#);
    write_detection(16#030#);
    write_detection(16#040#);
    write_detection(16#050#);
    assert threshold_fifo_has_data = '1' and threshold_addr = x"010"
      report "FIFO overflowed or changed its first entry when full" severity failure;

    result_wr <= '0';
    threshold_fifo_pop <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    assert threshold_fifo_has_data = '1' and threshold_addr = x"020"
      report "FIFO returned entries in the wrong order" severity failure;
    wait until rising_edge(clk);
    wait for 1 ns;
    assert threshold_addr = x"030"
      report "FIFO did not advance to the third entry" severity failure;
    wait until rising_edge(clk);
    wait for 1 ns;
    assert threshold_addr = x"040"
      report "FIFO did not advance to the fourth entry" severity failure;
    wait until rising_edge(clk);
    wait for 1 ns;
    assert threshold_fifo_has_data = '0' and threshold_addr = x"000"
      report "FIFO should be empty after all entries are popped" severity failure;

    wait until rising_edge(clk);
    wait for 1 ns;
    assert threshold_fifo_has_data = '0'
      report "Popping an empty FIFO must not create data" severity failure;

    threshold_fifo_pop <= '0';
    start_proc <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    start_proc <= '0';
    wait until rising_edge(clk);
    wait for 1 ns;

    write_detection(16#050#);
    assert threshold_fifo_has_data = '1' and threshold_addr = x"050"
      report "FIFO did not accept data after start_proc" severity failure;
    start_proc <= '1';
    wait until rising_edge(clk);
    wait for 1 ns;
    start_proc <= '0';
    result_wr <= '0';
    assert threshold_fifo_has_data = '0'
      report "start_proc should clear the FIFO" severity failure;

    report "threshold_fifo_tb passed" severity note;
    stop;
    wait;
  end process;
end architecture sim;
