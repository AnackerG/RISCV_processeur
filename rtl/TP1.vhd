-- Quartus Prime VHDL Template
-- Single-Port ROM

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity single_port_rom is

	generic 
	(
		DATA_WIDTH : natural := 32;
		ADDR_WIDTH : natural := 8
	);

	port 
	(
		clk		: in std_logic;
		addr	: in natural range 0 to 11;
		q		: out std_logic_vector((DATA_WIDTH -1) downto 0)
	);

end entity;

architecture rtl of single_port_rom is

	subtype word_t is std_logic_vector((DATA_WIDTH - 1) downto 0);
	type memory_t is array(0 to 11) of word_t;

	constant rom : memory_t := (
		std_logic_vector(to_unsigned(16#12#, DATA_WIDTH)),
		std_logic_vector(to_unsigned(16#34#, DATA_WIDTH)),
		std_logic_vector(to_unsigned(16#56#, DATA_WIDTH)),
		std_logic_vector(to_unsigned(16#78#, DATA_WIDTH)),
		std_logic_vector(to_unsigned(16#9A#, DATA_WIDTH)),
		std_logic_vector(to_unsigned(16#BC#, DATA_WIDTH)),
		std_logic_vector(to_unsigned(16#DE#, DATA_WIDTH)),
		std_logic_vector(to_unsigned(16#F0#, DATA_WIDTH)),
		std_logic_vector(to_unsigned(16#AA#, DATA_WIDTH)),
		std_logic_vector(to_unsigned(16#55#, DATA_WIDTH)),
		std_logic_vector(to_unsigned(16#FF#, DATA_WIDTH)),
		std_logic_vector(to_unsigned(16#00#, DATA_WIDTH))
	);

begin

	q <= rom(addr);

end rtl;
