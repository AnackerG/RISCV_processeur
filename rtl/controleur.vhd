library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity controleur is 
	generic (
		datawidth : integer := 32
	);
	port (
		instr : in std_logic_vector(datawidth - 1 downto 0);
		aluOp : out std_logic_vector(3 downto 0);
		we : out std_logic := '1';
		load : out std_logic := '0'
		
	);
end entity controleur;

architecture rtl of controleur is

	alias rs1 : std_logic_vector(4 downto 0) is instr(19 downto 15);
	alias rs2 : std_logic_vector(4 downto 0) is instr(24 downto 20);
	alias rd  : std_logic_vector(4 downto 0) is instr(11 downto 7);
	alias funct7 : std_logic_vector(6 downto 0) is instr(31 downto 25);
	alias funct3 : std_logic_vector(2 downto 0) is instr(14 downto 12);
	alias opcode : std_logic_vector(6 downto 0) is instr(6 downto 0);

begin
	
	process(opcode, funct3, funct7)
	begin
		load <= '0';
		we <= '1';
		aluOp <= "0000";
		
		if opCode = "0110011" then 
			we <= '1';
			load <= '0';
			
			case funct3 is 
				when "000" =>
					if funct7 = "0100000" then
						aluOp <= "0001";
					else
						aluOp <= "0000"; 
					end if;
					
				when "001" =>
					aluOp <= "0010";
				
				when "010" =>
					aluOp <= "0011";
				
				when "011" => 
					aluOp <= "0100";
					
				when "100" =>
					aluOp <= "0101";
				
				when "101" =>
					if funct7 = "0000000" then
						aluOp <= "0110";
					else
						aluOp <= "0111"; 
					end if;
				
				when "110" => 
					aluOp <= "1000";
				
				when "111" => 
					aluOp <= "1001";
				when others => aluOp <= "1111";
			end case;
		end if ;
	end process;
	
	we   <= '1'; 
	load <= '0';
				

end rtl;