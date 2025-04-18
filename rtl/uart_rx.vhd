----------------------------------------------------------------------------------
-- Company: ISE PW
-- Engineer: Gustaw Mazurek
-- 
-- Create Date:    13:58:43 10/11/2012 
-- Design Name: Odbiornik UART
-- wejœcie zegara CLK : 100 MHz, prêdkoœæ transmisji : 115200 bps
-- Uruchomiono, sprawdzono na Spartan3A 700
----------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity uart_rx is
    Port ( clk,rst : in  STD_LOGIC;
           rxd : in  STD_LOGIC;
           data_ready : out  STD_LOGIC;	-- '1' sygnalizuje gotowoœæ nowego bajtu danych do odczytania
           data_out : out  STD_LOGIC_VECTOR (7 downto 0); -- wyjœcie odebranego bajtu
           rd : in  STD_LOGIC -- '1' odczytuje bajt i zeruje flagê data_ready
			  );
end uart_rx;

-------------------------

architecture Behavioral of uart_rx is

type typy_stanow is (IDLE, START, SH0,SH1,SH2,SH3,SH4,SH5, SH6, SH7, STOP, SWAIT); 
signal stan: typy_stanow; 

signal SHREG : STD_LOGIC_VECTOR (7 downto 0);
signal DIN : STD_LOGIC;

signal timbit: integer range 0 to 8191;

constant FULL_BIT_TIME : integer := (868-1); -- liczba cykli zegara 100 MHz na 1 bit danych
								-- 100 MHz: 868 => 115200 bps
								-- 50 MHz: 2604 => 19200 bps, 434 => 115200 bps
constant HALF_BIT_TIME : integer := (FULL_BIT_TIME+1)/2-1;

begin

-------------------------
automat_stanow: process (RST, clk)
begin
if RST='1' then
   stan <= IDLE;  
	SHREG <=(others => '0');
	DIN <= '1';
elsif rising_edge(clk) then

	DIN <= RXD;
	
   if stan=IDLE then -- oczekiwanie na bit START
		if DIN='0' then 	timbit<=0;
								stan <= START;
		end if;
	
	elsif stan=START then -- detekcja bitu START
		if DIN='0' then timbit<=timbit+1;
		else stan<=IDLE;
		end if;
		
		if timbit>=HALF_BIT_TIME then -- synchronizacja
			stan <= SH0; 
			timbit <= 0;
		end if;
	
	elsif stan=SH0 then -- odbiór bitu b0
		if timbit>=FULL_BIT_TIME then -- próbkowanie
			stan <= SH1; 
			timbit <= 0;
			SHREG <= DIN & SHREG (7 downto 1);
		else timbit<=timbit+1;
		end if;
		
	elsif stan=SH1 then -- odbiór bitu
		if timbit>=FULL_BIT_TIME then -- próbkowanie
			stan <= SH2; 
			timbit <= 0;
			SHREG <= DIN & SHREG (7 downto 1);
		else timbit<=timbit+1;
		end if;
		
	elsif stan=SH2 then -- odbiór bitu
		if timbit>=FULL_BIT_TIME then -- próbkowanie
			stan <= SH3; 
			timbit <= 0;
			SHREG <= DIN & SHREG (7 downto 1);
		else timbit<=timbit+1;
		end if;

	elsif stan=SH3 then -- odbiór bitu
		if timbit>=FULL_BIT_TIME then -- próbkowanie
			stan <= SH4; 
			timbit <= 0;
			SHREG <= DIN & SHREG (7 downto 1);
		else timbit<=timbit+1;
		end if;

	elsif stan=SH4 then -- odbiór bitu
		if timbit>=FULL_BIT_TIME then -- próbkowanie
			stan <= SH5; 
			timbit <= 0;
			SHREG <= DIN & SHREG (7 downto 1);
		else timbit<=timbit+1;
		end if;

	elsif stan=SH5 then -- odbiór bitu
		if timbit>=FULL_BIT_TIME then -- próbkowanie
			stan <= SH6; 
			timbit <= 0;
			SHREG <= DIN & SHREG (7 downto 1);
		else timbit<=timbit+1;
		end if;

	elsif stan=SH6 then -- odbiór bitu
		if timbit>=FULL_BIT_TIME then -- próbkowanie
			stan <= SH7; 
			timbit <= 0;
			SHREG <= DIN & SHREG (7 downto 1);
		else timbit<=timbit+1;
		end if;

	elsif stan=SH7 then -- odbiór bitu
		if timbit>=FULL_BIT_TIME then -- próbkowanie
			stan <= STOP; 
			timbit <= 0;
			SHREG <= DIN & SHREG (7 downto 1);
		else timbit<=timbit+1;
		end if;

	elsif stan=STOP then -- kontrola bitu STOP
		if timbit>=FULL_BIT_TIME then -- próbkowanie		
			if DIN='1' then
				stan <= SWAIT;
			else
				stan <= IDLE;
			end if;			
		else timbit<=timbit+1;
		end if;

	elsif stan=SWAIT then -- zakoñczenie odbioru bajtu
		stan <= IDLE;
	end if; -- stan
end if; -- RST/CLK
end process;	


automat_wyjscia: process (RST, clk)
begin
if RST='1' then
   data_ready <= '0';
	data_out <=(others => '0');
elsif rising_edge(clk) then

	if rd='1' then data_ready <= '0'; -- odczytano s³owo
   elsif stan=SWAIT then -- odebrano nowe s³owo
							data_ready <= '1'; 
							data_out <= SHREG;
	end if; -- RD
end if; -- RST/CLK
end process;	


end Behavioral;

