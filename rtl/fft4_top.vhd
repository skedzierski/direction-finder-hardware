library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity fft4_top is
    port (
        clk : in std_logic;
        rst : in std_logic;
        start_proc : in std_logic
    );
end entity fft4_top;

architecture rtl of fft4_top is

COMPONENT fft
  PORT (
    aclk : IN STD_LOGIC;
    s_axis_config_tdata : IN STD_LOGIC_VECTOR(15 DOWNTO 0);
    s_axis_config_tvalid : IN STD_LOGIC;
    s_axis_config_tready : OUT STD_LOGIC;
    s_axis_data_tdata : IN STD_LOGIC_VECTOR(31 DOWNTO 0);
    s_axis_data_tvalid : IN STD_LOGIC;
    s_axis_data_tready : OUT STD_LOGIC;
    s_axis_data_tlast : IN STD_LOGIC;
    m_axis_data_tdata : OUT STD_LOGIC_VECTOR(31 DOWNTO 0);
    m_axis_data_tvalid : OUT STD_LOGIC;
    m_axis_data_tready : IN STD_LOGIC;
    m_axis_data_tlast : OUT STD_LOGIC;
    event_frame_started : OUT STD_LOGIC;
    event_tlast_unexpected : OUT STD_LOGIC;
    event_tlast_missing : OUT STD_LOGIC;
    event_status_channel_halt : OUT STD_LOGIC;
    event_data_in_channel_halt : OUT STD_LOGIC;
    event_data_out_channel_halt : OUT STD_LOGIC 
  );
END COMPONENT;

COMPONENT axis_broadcaster_0
  PORT (
    aclk : IN STD_LOGIC;
    aresetn : IN STD_LOGIC;
    s_axis_tvalid : IN STD_LOGIC;
    s_axis_tready : OUT STD_LOGIC;
    s_axis_tdata : IN STD_LOGIC_VECTOR(127 DOWNTO 0);
    m_axis_tvalid : OUT STD_LOGIC_VECTOR(3 DOWNTO 0);
    m_axis_tready : IN STD_LOGIC_VECTOR(3 DOWNTO 0);
    m_axis_tdata : OUT STD_LOGIC_VECTOR(127 DOWNTO 0) 
  );
END COMPONENT;

--Sygnały automatu stanów

type typy_stanow is (IDLE, RD_DAT, WR_DAT); 
type typy_stanow_vec is array(0 to 3) of typy_stanow;
type integer_vec is array(0 to 3) of integer range 0 to 4095;
signal stan_alg: typy_stanow_vec;  -- maszyna stanu do odczytywania i zapisywania danych
signal cnt_data : integer_vec; -- licznik wpisanych s��w wyniku
signal PROC_WORKING : std_logic_vector(3 downto 0);
signal RESULT_WR : std_logic_vector(3 downto 0); -- sygna� wpisuj�cy nowy wynik podany na din_result

--Sygnały AXIS Broadcaster <=> FFT

signal m_axis_tvalid : std_logic_vector(3 downto 0);
signal m_axis_tready : std_logic_vector(3 downto 0);
signal m_axis_tdata : std_logic_vector(127 downto 0);

--Sygnały generator <=> AXIS Broadcaster
signal s_sig : std_logic_vector(63 downto 0); --Sygnał wyjściowy z generatora prostokąta
signal s_axis_tvalid : std_logic;
signal s_axis_tready : std_logic;
signal s_axis_tdata : std_logic_vector(127 downto 0);


type fft_data is array(3 downto 0) of std_logic_vector(31 downto 0);
signal m_axis_data_tdata : fft_data; -- Sygnały wyjściowe z bloków FFT

begin

square_0: entity work.square_wave_gen
port map(
    clk => clk,
    rst => RST,
    sig_o => s_sig
    );

axi_broadcast: axis_broadcaster_0
    PORT MAP (
      aclk => clk,
      aresetn => rst,
      s_axis_tvalid => s_axis_tvalid,
      s_axis_tready => s_axis_tready,
      s_axis_tdata => s_axis_tdata,
      
      m_axis_tvalid => m_axis_tvalid,
      m_axis_tready => m_axis_tready,
      m_axis_tdata => m_axis_tdata
    );

    s_axis_tvalid <= s_axis_tready and PROC_WORKING(0);
        
    block_gen: for i in 0 to 3 generate
    
    s_axis_tdata(i*32 + 31 downto i*32 + 0) <= x"0000" & s_sig(i*16 + 15 downto i*16 + 0);
    fft_0 : fft
    PORT MAP (
        aclk => clk,
        s_axis_config_tdata => (others => '0'),
        s_axis_config_tvalid => '0',
        s_axis_config_tready => open,
        
        s_axis_data_tdata => m_axis_tdata(i*32 + 31 downto i*32 + 0),
        s_axis_data_tvalid => m_axis_tvalid(i),
        s_axis_data_tready => m_axis_tready(i),
        s_axis_data_tlast => '0',
        
        m_axis_data_tdata => m_axis_data_tdata(i),
        m_axis_data_tvalid => RESULT_WR(i),
        m_axis_data_tready => PROC_WORKING(i),
        m_axis_data_tlast => open
        
        -- event_frame_started => event_frame_started,
        -- event_tlast_unexpected => event_tlast_unexpected,
        -- event_tlast_missing => event_tlast_missing,
        -- event_status_channel_halt => event_status_channel_halt,
        -- event_data_in_channel_halt => event_data_in_channel_halt,
        -- event_data_out_channel_halt => event_data_out_channel_halt
    );
 
    --------------------------------------------------------------------------------
    -- Automat do sterowania prac� modu�u FFT
    --------------------------------------------------------------------------------
    fill_mem: process (RST, clk)
    begin
    if RST='0' then -- zerowanie automatu
        stan_alg(i) <= IDLE; 
        PROC_WORKING(i)<='0';
        cnt_data(i)<=0;
    elsif rising_edge(clk) then
        
       if stan_alg(i)=IDLE then -- oczekiwanie na sygna� START dla algorytmu		
            if START_PROC='1' then -- Uruchomienie p�tli algorytmu	
                PROC_WORKING(i)<='1'; -- sygnalizacja dzia�ania algorytmu
                cnt_data(i)<=0;
                stan_alg(i)<=RD_DAT; 
            else	-- oczekiwanie na sygna� START w bezczynno�ci
                PROC_WORKING(i)<='0';
            end if;
        elsif stan_alg(i)=RD_DAT then -- Odczytanie s�owa z pami�ci danych i wykonywanie "przetwarzania danych"
             if RESULT_WR(i)='1' then-- je�li dokonano wpisu s�owa do pami�ci wynik�w:			
                if cnt_data(i)=4096 then -- czy koniec pracy algorytmu?			 	
                    stan_alg(i)<=IDLE;
                    PROC_WORKING(i)<='0';  																						
                else 
                    cnt_data(i)<=cnt_data(i)+1; -- pobranie nast�pnego s�owa danych w kolejnym cyklu zegara
                    stan_alg(i)<=RD_DAT; 
                end if; -- if cnt_data(i)
             end if;-- RESULT_WR	
            
        else stan_alg(i) <= IDLE;
        end if; -- stan
        
    end if; -- RST/CLK
    end process;
	
end generate block_gen;
    
    
end architecture rtl;