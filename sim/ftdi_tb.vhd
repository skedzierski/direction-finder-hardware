library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;
use std.textio.all;

entity ftdi_tb is
end entity ftdi_tb;

architecture sim of ftdi_tb is

    constant CLOCK_PERIOD: time := 15.150 ns;
    constant CPU_CLOCK_PERIOD: time := 10 ns;

    signal s_clk, s_cpu_clk: std_logic;
    signal s_rst: std_logic;

signal s_ft600_txe_n: std_logic;
signal s_ft600_rxf_n : std_logic;
signal s_ft600_oe_n : std_logic;
signal s_ft600_wr_n : std_logic;
signal s_ft600_rd_n : std_logic;
signal s_ft600_data : std_logic_vector(31 downto 0);
signal s_ft600_be   : std_logic_vector(3 downto 0);
signal s_ft600_siwu_n   : std_logic;
signal s_ft600_reset_n  : std_logic;
signal s_ft600_wakeup_n : std_logic;
signal s_ft600_gpio0 : std_logic;
signal s_ft600_gpio1 : std_logic;
    -- Interfejs BRAM dla CP: std_logic;
signal s_bram0_clk: std_logic;
signal s_bram0_we_in: std_logic_vector(0 downto 0);
signal s_bram0_rst: std_logic;
signal s_bram0_en: std_logic;
signal s_bram0_addr_in: std_logic_vector(13 downto 0);
signal s_bram0_din_in: std_logic_vector(31 downto 0);
signal s_bram0_dout_out: std_logic_vector(31 downto 0);
    -- Interfejs BRAM dla CP: std_logic;
signal s_bram1_clk: std_logic;
signal s_bram1_we_in: std_logic_vector(0 downto 0);
signal s_bram1_rst: std_logic;
signal s_bram1_en: std_logic;
signal s_bram1_addr_in: std_logic_vector(13 downto 0);
signal s_bram1_din_in: std_logic_vector(31 downto 0);
signal s_bram1_dout_out: std_logic_vector(31 downto 0);
    -- Interfejs BRAM dla CP: std_logic;
signal s_bram2_clk: std_logic;
signal s_bram2_we_in: std_logic_vector(0 downto 0);
signal s_bram2_rst: std_logic;
signal s_bram2_en: std_logic;
signal s_bram2_addr_in: std_logic_vector(13 downto 0);
signal s_bram2_din_in: std_logic_vector(31 downto 0);
signal s_bram2_dout_out: std_logic_vector(31 downto 0);
    -- Interfejs BRAM dla CP: std_logic;
signal s_bram3_clk: std_logic;
signal s_bram3_we_in: std_logic_vector(0 downto 0);
signal s_bram3_rst: std_logic;
signal s_bram3_en: std_logic;
signal s_bram3_addr_in: std_logic_vector(13 downto 0);
signal s_bram3_din_in: std_logic_vector(31 downto 0);
signal s_bram3_dout_out: std_logic_vector(31 downto 0);

signal s_acc_rdy: std_logic_vector(3 downto 0);
signal s_dat_mem_full: std_logic_vector(3 downto 0);
signal s_cpu_copied_result: std_logic;
signal s_cpu_start_proc: std_logic;
signal s_acc_led_out: std_logic;
signal s_t_valid : std_logic;
signal s_t_ready : std_logic;
signal s_t_fifo_ready : std_logic;
signal s_LED_SUSPEND : std_logic;
signal s_FTDI_LED_OUT : std_logic;
signal s_axis_wr_data_coun: std_logic;

begin
    
clk_gen: process
begin
    s_clk <= '1';
    wait for CLOCK_PERIOD/2;
    s_clk <= '0';
    wait for CLOCK_PERIOD/2;
end process clk_gen;

cpu_clk_gen: process
begin
    s_cpu_clk <= '1';
    wait for CPU_CLOCK_PERIOD/2;
    s_cpu_clk <= '0';
    wait for CPU_CLOCK_PERIOD/2;
end process cpu_clk_gen;


dut: entity work.acc2cpu
port map(
    clk => s_cpu_clk,
    rst => s_rst,
    ft600_clk    => s_clk,
    ft600_txe_n  => s_ft600_txe_n ,
    ft600_rxf_n  => s_ft600_rxf_n ,
    ft600_oe_n  => s_ft600_oe_n ,
    ft600_wr_n  => s_ft600_wr_n ,
    ft600_rd_n  => s_ft600_rd_n ,
    ft600_data  => s_ft600_data ,
    ft600_be    => s_ft600_be   ,

    ft600_siwu_n    => s_ft600_siwu_n   ,
    ft600_reset_n   => s_ft600_reset_n  ,
    ft600_wakeup_n  => s_ft600_wakeup_n ,
    ft600_gpio0  => s_ft600_gpio0 ,
    ft600_gpio1  => s_ft600_gpio1 ,
        
    -- Interfejs BRAM dla CPU
    bram0_clk => s_bram0_clk,
    bram0_we_in => s_bram0_we_in,
    bram0_rst => s_bram0_rst,
    bram0_en => s_bram0_en,
    bram0_addr_in => s_bram0_addr_in,
    bram0_din_in => s_bram0_din_in,
    bram0_dout_out => s_bram0_dout_out,

    -- Interfejs BRAM dla CPU
    bram1_clk => s_bram1_clk,
    bram1_we_in => s_bram1_we_in,
    bram1_rst => s_bram1_rst,
    bram1_en => s_bram1_en,
    bram1_addr_in => s_bram1_addr_in,
    bram1_din_in => s_bram1_din_in,
    bram1_dout_out => s_bram1_dout_out,

    -- Interfejs BRAM dla CPU
    bram2_clk => s_bram2_clk,
    bram2_we_in => s_bram2_we_in,
    bram2_rst => s_bram2_rst,
    bram2_en => s_bram2_en,
    bram2_addr_in => s_bram2_addr_in,
    bram2_din_in => s_bram2_din_in,
    bram2_dout_out => s_bram2_dout_out,

    -- Interfejs BRAM dla CPU
    bram3_clk => s_bram3_clk,
    bram3_we_in => s_bram3_we_in,
    bram3_rst => s_bram3_rst,
    bram3_en => s_bram3_en,
    bram3_addr_in => s_bram3_addr_in,
    bram3_din_in => s_bram3_din_in,
    bram3_dout_out => s_bram3_dout_out,

    acc_rdy => s_acc_rdy,
    dat_mem_full => s_dat_mem_full,
    cpu_copied_result => s_cpu_copied_result,
    cpu_start_proc => s_cpu_start_proc,
    acc_led_out => s_acc_led_out,

    t_valid  => s_t_valid ,
    t_ready  => s_t_ready ,
    t_fifo_ready  => s_t_fifo_ready ,

    LED_SUSPEND  => s_LED_SUSPEND ,
    FTDI_LED_OUT  => s_FTDI_LED_OUT
);

stimuli: process is
    file in_file: text is in "/home/szymon/projects/mgr/hardware/random_data.txt";
    variable v_line : line;
    variable good : boolean;
    variable v_data: integer;

begin
    s_rst <= '1';
    s_ft600_reset_n <= '0';
    s_ft600_rxf_n <= '1';
    s_ft600_txe_n <= '1';
    s_ft600_data <= (others => '1');
    s_ft600_be <= (others => '0');
    s_ft600_siwu_n <= '1';
    s_ft600_wakeup_n <= '1';
    s_ft600_gpio0 <= '0';
    s_ft600_gpio1 <= '1';
    s_bram0_addr_in <= (others => '0');
    s_bram1_addr_in <= (others => '0');
    s_bram2_addr_in <= (others => '0');
    s_bram3_addr_in <= (others => '0');
    s_bram0_we_in <= "0";
    s_bram1_we_in <= "0";
    s_bram2_we_in <= "0";
    s_bram3_we_in <= "0";
    s_bram0_en <= '1';
    s_bram1_en <= '1';
    s_bram2_en <= '1';
    s_bram3_en <= '1';
    s_bram0_din_in <= (others => '0');
    s_bram1_din_in <= (others => '0');
    s_bram2_din_in <= (others => '0');
    s_bram3_din_in <= (others => '0');
    s_cpu_copied_result <= '0';
    s_cpu_start_proc <= '0';



    wait for 2*CLOCK_PERIOD;
    s_ft600_reset_n <= '1';
    wait for 2*CPU_CLOCK_PERIOD;
    s_rst <= '0';
    s_ft600_rxf_n <= '0';
    wait for CLOCK_PERIOD/2;
    wait until s_ft600_rd_n = '0';
    while not endfile(in_file) loop
        s_ft600_be <= x"f";
        readline(in_file, v_line);
        read(v_line, v_data, good);
        s_ft600_data <= std_logic_vector(to_unsigned(v_data, s_ft600_data'length));
        wait for CLOCK_PERIOD;
    end loop;
    wait;
end process stimuli;

s_bram0_clk <= s_cpu_clk;
s_bram1_clk <= s_cpu_clk;
s_bram2_clk <= s_cpu_clk;
s_bram3_clk <= s_cpu_clk;

    
end architecture sim;