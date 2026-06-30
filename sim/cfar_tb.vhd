library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;

entity cfar_tb is
end cfar_tb;

architecture sim of cfar_tb is
    signal clk: std_logic;
    constant CLK_PERIOD :time := 10 ns;
    signal rst: std_logic;

    signal amplitude_i: std_logic_vector(31 downto 0);
    signal valid: std_logic;
    signal ready: std_logic;
    signal is_detected: std_logic;
    signal data_index: natural;

begin

    gen_clk: process
    begin
        clk <= '0';
        wait for CLK_PERIOD/2;
        clk <= '1';
        wait for CLK_PERIOD/2;
    end process gen_clk;

    data_source: entity work.axi_stream_vip
    generic map(
        file_name => "/home/szymon/projects/mgr/hardware/sim/resources/plt_int_data00.txt"
    )
    port map(
        clk => clk,
        rst => rst,
        axim_tdata => amplitude_i,
        axim_tvalid => valid,
        axim_tready => ready,
        data_index => data_index
    );

    dut: entity work.cfar
    generic map(
        REFERENCE_WINDOW_LEN => 128,
        GUARD_CELLS_NUMBER => 48
    )
    port map(
        clk => clk,
        rst => rst,
        axis_tdata => amplitude_i,
        axis_tvalid => valid,
        axis_tready => ready,
        select_modality => "00",
        scaling_factor => x"0007",
        is_over_threshold => is_detected,
        passed_valid => open
    );

    stimuli: process
    begin
        rst <= '1';
        wait for 10*CLK_PERIOD;
        rst <= '0';
        wait;
    end process;

end architecture;