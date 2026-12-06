library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity bc is

    generic (
        datawidth : integer := 32
    );
    port (
        BusA   : in std_logic_vector(datawidth - 1 downto 0);
        BusB   : in std_logic_vector(datawidth - 1 downto 0);
        bType  : in  std_logic_vector(2 downto 0);
        bRes   : out std_logic
    );
	 
end entity bc;

architecture rtl of bc is

begin	

	process(BusA, BusB, bType)
		begin
		case bType is
					when "000" =>                                  -- BEQ
                if BusA = BusB then
                    bRes <= '1';
                else
                    bRes <= '0';
                end if;

            when "001" =>                                  -- BNE
                if BusA /= BusB then
                    bRes <= '1';
                else
                    bRes <= '0';
                end if;

            when "100" =>                                  -- BLT  (signe)
                if signed(BusA) < signed(BusB) then
                    bRes <= '1';
                else
                    bRes <= '0';
                end if;

            when "101" =>                                  -- BGE  (signe)
                if signed(BusA) >= signed(BusB) then
                    bRes <= '1';
                else
                    bRes <= '0';
                end if;

            when "110" =>                                  -- BLTU (non signe)
                if unsigned(BusA) < unsigned(BusB) then
                    bRes <= '1';
                else
                    bRes <= '0';
                end if;

            when "111" =>                                  -- BGEU (non signe)
                if unsigned(BusA) >= unsigned(BusB) then
                    bRes <= '1';
                else
                    bRes <= '0';
                end if;

            when others =>                                 -- 010, 011 : pas de branchement
                bRes <= '0';

		end case;
	end process;
	
	
end architecture rtl;