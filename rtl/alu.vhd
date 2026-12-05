library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity alu is 
    generic (
        datawidth : integer := 32
    );
    port (
        opA    : in  std_logic_vector(datawidth - 1 downto 0);
        opB    : in  std_logic_vector(datawidth - 1 downto 0);
        aluOp  : in  std_logic_vector(3 downto 0);
        res    : out std_logic_vector(datawidth - 1 downto 0);
		  opcode : in  std_logic_vector(6 downto 0);
        we     : out std_logic := '1';
        load   : out std_logic := '0'
    );
end entity alu;

architecture rtl of alu is
begin

    process(opA, opB, aluOp, opcode)
        variable shamt : integer range 0 to 31;
    begin
        -- En RISC-V, la quantité de décalage utilise les 5 bits de poids faible de opB
        shamt := to_integer(unsigned(opB(4 downto 0)));

        -- Valeurs par défaut
        res  <= (others => '0');
        load <= '0';

		  -- Ecriture dans rd uniquement pour R-type et I-type arithmétique et pour les LOAD aussi 
			if opcode = "0110011" or opcode = "0010011" or opcode = "0000011" then
				 we <= '1';
			else
				 we <= '0';
			end if;

			
        case aluOp is
            when "0000" =>  -- add (funct7[5]='0', funct3="000")
                res <= std_logic_vector(unsigned(opA) + unsigned(opB));

            when "1000" =>  -- sub (funct7[5]='1', funct3="000")
                res <= std_logic_vector(unsigned(opA) - unsigned(opB));

            when "0001" =>  -- sll (funct7[5]='0', funct3="001")
                res <= std_logic_vector(shift_left(unsigned(opA), shamt));

            when "0010" =>  -- slt (funct7[5]='0', funct3="010")
                if signed(opA) < signed(opB) then
                    res <= (0 => '1', others => '0');
                end if;

            when "0011" =>  -- sltu (funct7[5]='0', funct3="011")
                if unsigned(opA) < unsigned(opB) then
                    res <= (0 => '1', others => '0');
                end if;

            when "0100" =>  -- xor (funct7[5]='0', funct3="100")
                res <= opA xor opB;

            when "0101" =>  -- srl (funct7[5]='0', funct3="101")
                res <= std_logic_vector(shift_right(unsigned(opA), shamt));

            when "1101" =>  -- sra (funct7[5]='1', funct3="101")
                res <= std_logic_vector(shift_right(signed(opA), shamt));

            when "0110" =>  -- or (funct7[5]='0', funct3="110")
                res <= opA or opB;

            when "0111" =>  -- and (funct7[5]='0', funct3="111")
                res <= opA and opB;

            when others =>
                res <= (others => '0');
        end case;
    end process;

end architecture rtl;