library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;

entity accelerator_tb is
end entity accelerator_tb;

architecture sim of accelerator_tb is
    signal s_clk: std_logic;
    constant CLK_PERIOD: time := 10 ns;

    signal s_rst: std_logic;
    signal s_tdata, s_bram_dout, bram_din, fft_rd_count: std_logic_vector(31 downto 0);
    signal s_tvalid, s_tready, s_copied_result, s_start_proc, s_acc_rdy: std_logic;
    signal fifo_pop: std_logic;
    signal s_addr, s_max_addr: std_logic_vector(11 downto 0);
    signal s_max_val: std_logic_vector(31 downto 0);
    signal s_mag, s_mag_max: std_logic_vector(15 downto 0);
begin

    gen_clk: process
    begin
        s_clk <= '0';
        wait for CLK_PERIOD/2;
        s_clk <= '1';
        wait for CLK_PERIOD/2;
    end process gen_clk;

    axis_vip: entity work.axi_stream_vip
    generic map(
        file_name => "/home/szymon/projects/mgr/hardware/sim/resources/combined_measured_signals.txt"
    )
    port map(
        clk => s_clk,
        rst => s_rst,
        axim_tdata => s_tdata,
        axim_tvalid => s_tvalid,
        axim_tready => s_tready
    );
    
    dut: entity work.accelerator_with_bram
    port map(
        clk => s_clk,
        rst => s_rst,
        axis_tdata => s_tdata,
        axis_tvalid => s_tvalid,
        axis_tready => s_tready,
        axis_tlast => '0',

        bram_clk => s_clk,
        bram_we_in => "0",
        bram_rst => '0',
        bram_en => '1',
        bram_addr_in => s_addr(11 downto 0) & "000",
        bram_din_in => (others => '0'),
        bram_dout_out => s_bram_dout,

        finder_max_val_o => s_max_val,
        threshold_sample_addr => s_max_addr,
        threshold_from_cpu => x"0fa0",
        select_threshold_method => '1',
        threshold_fifo_pop => fifo_pop,

        cpu_copied_result => s_copied_result,
        proc_finished_o => s_acc_rdy
    );

    stimuli: process
    begin
        s_addr <= (others => '0');
        fifo_pop <= '0';
        s_rst <= '1';
        s_start_proc <= '0';
        s_copied_result <= '0';
        wait for 8*CLK_PERIOD;
        s_rst <= '0';
        wait for 2*CLK_PERIOD;
        s_copied_result <= '1';
        wait for CLK_PERIOD;
        s_copied_result <= '0';
        s_mag_max <= (others => '0');
        for ii in 0 to 4 loop
            wait for 2*CLK_PERIOD;
            wait until s_acc_rdy = '1';
            for ii in 0 to 4095 loop
                s_addr <= std_logic_vector(to_unsigned(ii, s_addr'length));
                if signed(s_mag) > signed(s_mag_max) then
                    s_mag_max <= s_mag;
                end if;
                wait for CLK_PERIOD;
            end loop;
            fifo_pop <= '1';
            wait for CLK_PERIOD;
            fifo_pop <= '0';
            wait for CLK_PERIOD;
            
            fifo_pop <= '1';
            wait for CLK_PERIOD;
            fifo_pop <= '0';
            wait for CLK_PERIOD;

            fifo_pop <= '1';
            wait for CLK_PERIOD;
            fifo_pop <= '0';
            wait for CLK_PERIOD;
            
            wait for 1 us;
            s_copied_result <= '1';
            wait for CLK_PERIOD;
            s_copied_result <= '0';
        end loop;
        wait;
    end process stimuli;
    
end architecture sim;