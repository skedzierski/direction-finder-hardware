----------------------------------------------------------------------------------
-- Company: ISE PW
-- Engineer: Gustaw Mazurek
-- 
-- Create Date:    14:38:57 10/11/2012 
-- Design Name: Nadajnik UART
-- wej�cie zegara CLK : 100 MHz, pr�dko�� transmisji : 115200 bps
-- Uruchomiono, sprawdzono na Spartan3A 700
----------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;



entity uart_tx is
    Port ( clk : in  STD_LOGIC; 
           rst : in  STD_LOGIC;
           wren : in  STD_LOGIC; -- '1' wpisuje bajt do wys�ania
           din : in  STD_LOGIC_VECTOR (7 downto 0); -- wej�cie bajtu do wys�ania
           busy : out  STD_LOGIC; -- '1' sygnalizuje zaj�to�� modu�u, 0=mo�na wpisywa� dane
           txd : out  STD_LOGIC
			  );
end uart_tx;

architecture Behavioral of uart_tx is

type typy_stanow is (IDLE, START, SH0,SH1,SH2,SH3,SH4,SH5, SH6, SH7, STOP); 
signal stan: typy_stanow; 

signal SHREG : STD_LOGIC_VECTOR (9 downto 0);


signal timbit: integer range 0 to 8191;

constant FULL_BIT_TIME : integer := (868-1); -- liczba cykli zegara 100 MHz na 1 bit danych
								-- 100 MHz: 868 => 115200 bps
								-- 50 MHz: 2604 => 19200 bps, 434 => 115200 bps

begin


-------------------------
automat_stanow: process (RST, clk)
begin
if RST='1' then
   stan <= IDLE;  
	SHREG <= (others => '1');
	busy <= '0';
	
elsif rising_edge(clk) then

	TXD <= SHREG(0);
	
   if stan=IDLE then -- oczekiwanie na bit START
		if WREN='1' 	then 	timbit<=0;
									SHREG <= '1' & din & '0';
									busy<='1';
									stan<=START;
		end if;
	
	elsif stan=START then -- nadanie bitu START
		if timbit>=FULL_BIT_TIME then 
			stan <= SH0; 
			timbit <= 0;
			SHREG <= '1' & SHREG (9 downto 1);
		else timbit<=timbit+1;
		end if;
	
	elsif stan=SH0 then -- nadanie bitu b0
		if timbit>=FULL_BIT_TIME then 
			stan <= SH1; 
			timbit <= 0;
			SHREG <= '1' & SHREG (9 downto 1);
		else timbit<=timbit+1;
		end if;
		
	elsif stan=SH1 then -- nadanie bitu
		if timbit>=FULL_BIT_TIME then 
			stan <= SH2; 
			timbit <= 0;
			SHREG <= '1' & SHREG (9 downto 1);
		else timbit<=timbit+1;
		end if;

		
	elsif stan=SH2 then -- nadanie bitu
		if timbit>=FULL_BIT_TIME then 
			stan <= SH3; 
			timbit <= 0;
			SHREG <= '1' & SHREG (9 downto 1);
		else timbit<=timbit+1;
		end if;

	elsif stan=SH3 then -- nadanie bitu
		if timbit>=FULL_BIT_TIME then 
			stan <= SH4; 
			timbit <= 0;
			SHREG <= '1' & SHREG (9 downto 1);
		else timbit<=timbit+1;
		end if;

	elsif stan=SH4 then -- nadanie bitu
		if timbit>=FULL_BIT_TIME then 
			stan <= SH5; 
			timbit <= 0;
			SHREG <= '1' & SHREG (9 downto 1);
		else timbit<=timbit+1;
		end if;

	elsif stan=SH5 then -- nadanie bitu
		if timbit>=FULL_BIT_TIME then 
			stan <= SH6; 
			timbit <= 0;
			SHREG <= '1' & SHREG (9 downto 1);
		else timbit<=timbit+1;
		end if;

	elsif stan=SH6 then -- nadanie bitu
		if timbit>=FULL_BIT_TIME then 
			stan <= SH7; 
			timbit <= 0;
			SHREG <= '1' & SHREG (9 downto 1);
		else timbit<=timbit+1;
		end if;

	elsif stan=SH7 then -- nadanie bitu
		if timbit>=FULL_BIT_TIME then 
			stan <= STOP; 
			timbit <= 0;
			SHREG <= '1' & SHREG (9 downto 1);
		else timbit<=timbit+1;
		end if;

	elsif stan=STOP then -- nadanie bitu STOP
		if timbit>=FULL_BIT_TIME then 
			stan <= IDLE; 
			timbit <= 0;
			busy <= '0';
		else timbit<=timbit+1;
		end if;

	end if; -- stan
end if; -- RST/CLK
end process;	




end Behavioral;

