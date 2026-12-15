-- Quartus Prime VHDL Template
-- Single-port RAM with single read/write address and initial contents	

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity pc_register is

	generic 
	(
		N : natural := 32
	);

	port 
	(
		clk		: in std_logic;
		write_enable : in std_logic;
		reset    : in std_logic;
		data_in	: in std_logic_vector((N-1) downto 0);
		data_out : out std_logic_vector(N-1 downto 0)	);

end pc_register;

architecture rtl of pc_register is
	signal reg_content : std_logic_vector(N- 1 downto 0) := (others => '0');
begin
	
	process(clk, reset)
	begin
		if reset = '1' then
			reg_content <= (others => '0');
		elsif rising_edge(clk) then
			if write_enable = '1' then
				reg_content <= data_in;
			end if;
		end if;
	end process;
		
	data_out <= reg_content;	

end rtl;
