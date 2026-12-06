library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity mux is

	generic 
	(
		N : natural := 32
	);

	port 
	(
	   dout : in std_logic_vector(N-1 downto 0);
		BusA : in std_logic_vector(N-1 downto 0);
		Bsel : in std_logic;
		y1   : out std_logic_vector(N-1 downto 0)
	);

end entity mux;

architecture rtl of mux is
begin	

	y1 <= dout when Bsel = '1' else BusA;
end architecture;
