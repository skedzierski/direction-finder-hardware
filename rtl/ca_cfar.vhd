library IEEE;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;
use IEEE.numeric_std.all;

entity cfar is
    generic(
        REFERENCE_CELLS_NUMBER: natural := 15;
        GUARD_CELLS_NUMBER: natural := 1
    );
    port (
        clk : in std_logic;
        rst : in std_logic;
        
        axis_tdata: in std_logic_vector(31 downto 0);
        axis_tvalid: in std_logic;
        axis_tready: out std_logic;

        select_modality: in std_logic_vector(1 downto 0);
        T: in std_logic_vector(31 downto 0);
        is_over_threshold: out std_logic;
        passed_valid: out std_logic
    );
end cfar;

architecture ca_cfar of cfar is

constant REFERENCE_WINDOW_LEN: natural := 2*(REFERENCE_CELLS_NUMBER+GUARD_CELLS_NUMBER)+1;
type memory_t is array(0 to REFERENCE_WINDOW_LEN-1) of std_logic_vector(31 downto 0);
signal reference_window: memory_t;
signal reference_window_write_ptr: std_logic_vector(31 downto 0); -- TODO: calculate optimal length

constant MIDDLE_OF_THE_WINDOW: natural := (REFERENCE_WINDOW_LEN-1)/2;

signal s_ready, ace_en, ace_rst: std_logic;

signal sum_l, sum_r, avgof, maxof, minof: std_logic_vector(31 downto 0);
signal threshold: std_logic_vector(63 downto 0);
signal cell_under_test: std_logic_vector(31 downto 0);

type state_t is (GATHER_WINDOW, SHIFT_WINDOW, SUM, MODALS, THRESHOLD_T, DECISION);
signal valid_state: state_t := GATHER_WINDOW;

begin

axis_tready <= s_ready;

gather_input: process(clk, rst)
begin
    if rst = '1' then
        for i in 0 to REFERENCE_WINDOW_LEN-1 loop
            reference_window(i) <= (others => '0');
        end loop;
    elsif rising_edge(clk) then
        if axis_tvalid = '1' and s_ready = '1' then
            for i in REFERENCE_WINDOW_LEN-1 downto 1 loop
                reference_window(i) <= reference_window(i-1);
            end loop;
            reference_window(0) <= axis_tdata;
        end if;

    end if;
end process;


ace_l: entity work.ace(rtl)
port map(
    clk => clk,
    rst => ace_rst,
    left_arg => reference_window(0),
    right_arg => reference_window(MIDDLE_OF_THE_WINDOW-1),
    enable => ace_en,
    result => sum_l
);

ace_r: entity work.ace(rtl)
port map(
    clk => clk,
    rst => ace_rst,
    left_arg => reference_window(MIDDLE_OF_THE_WINDOW+GUARD_CELLS_NUMBER),
    right_arg => reference_window(REFERENCE_WINDOW_LEN-GUARD_CELLS_NUMBER),
    enable => ace_en,
    result => sum_r
);

compute_modals: process(clk, rst)
begin
    if rst = '1' then
        maxof <= (others => '0');
        minof <= (others => '0');
        avgof <= (others => '0');
    elsif rising_edge(clk) then
        if sum_l > sum_r then
            maxof <= sum_l;
            minof <= sum_r;
        elsif sum_l <= sum_r then
            maxof <= sum_r;
            minof <= sum_l;
        end if;
        avgof <= std_logic_vector(unsigned(sum_l + sum_r) srl 1);
    end if;
end process;

return_result: process(clk, rst)
begin
    if rst = '1' then
        threshold <= (others => '0');
        is_over_threshold <= '0';
    elsif rising_edge(clk) then
        case select_modality is
            when "00" =>
                threshold <= T*avgof;
            when "01" =>
                threshold <= T*maxof;
            when "10" =>
                threshold <= T*minof;
            when others => null;
        end case;
        if cell_under_test > threshold then
            is_over_threshold <= '1';
        else
            is_over_threshold <= '0';
        end if;
    end if;
end process;
cell_under_test <= reference_window(MIDDLE_OF_THE_WINDOW);

valid_fsm: process(clk, rst)
begin
    if rst = '1' then
        valid_state <= GATHER_WINDOW;
        reference_window_write_ptr <= (others => '0');
        s_ready <= '1';
        ace_rst <= '1';
        ace_en <= '1';
    elsif rising_edge(clk) then
        case valid_state is
            when GATHER_WINDOW =>
                ace_rst <= '0';
                passed_valid <= '0';
                s_ready <= '1';
                if axis_tvalid = '1' and reference_window_write_ptr < REFERENCE_WINDOW_LEN-1 then
                    reference_window_write_ptr <= reference_window_write_ptr + 1;
                elsif reference_window_write_ptr = REFERENCE_WINDOW_LEN-1 then
                    valid_state <= SUM;
                    ace_en <= '0';
                    s_ready <= '0';
                end if;
            when SUM =>
                valid_state <= MODALS;
                s_ready <= '0';
                ace_en <= '0';
            when MODALS =>
                valid_state <= THRESHOLD_T;
            when THRESHOLD_T =>
                passed_valid <= '1';
                valid_state <= DECISION;
            when DECISION =>
                valid_state <= SHIFT_WINDOW;
                s_ready <= '1';
                passed_valid <= '0';
                reference_window_write_ptr <= (others => '0');
            when SHIFT_WINDOW =>
                valid_state <= SUM;
                s_ready <= '0';
                ace_en <= '1';
            when others => null;
        end case;
    end if;
end process;

end architecture;