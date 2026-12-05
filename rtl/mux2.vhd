library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity mux2 is

	generic 
	(
		N : natural := 32
	);

	port 
	(
		a, b: in std_logic_vector(N-1 downto 0);
		loadAcc : in std_logic;
		y   : out std_logic_vector(N-1 downto 0)
	);

end entity mux2;

architecture rtl of mux2 is

begin	
	y <= b when loadAcc = '1' else a;
end architecture;
