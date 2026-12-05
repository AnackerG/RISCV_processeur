library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity controleur is
    generic (
        datawidth : integer := 32
    );
    port (
        instr  : in  std_logic_vector(datawidth - 1 downto 0);
        aluOp  : out std_logic_vector(3 downto 0);
        we     : out std_logic;   -- écriture dans le banc de registres
        immSel : out std_logic;   -- 1 : opB = immédiat, 0 : opB = BusB
        load   : out std_logic;   -- 1 : BusW = dmem, 0 : BusW = ALU
        wrMem  : out std_logic    -- écriture dmem (store, plus tard)
    );
end entity controleur;

architecture rtl of controleur is

    alias funct7 : std_logic_vector(6 downto 0) is instr(31 downto 25);
    alias funct3 : std_logic_vector(2 downto 0) is instr(14 downto 12);
    alias opcode : std_logic_vector(6 downto 0) is instr(6 downto 0);

begin

    process(opcode, funct3, funct7)
    begin
        -- valeurs par défaut : instruction inconnue = rien ne s'écrit
        we     <= '0';
        immSel <= '0';
        load   <= '0';
        wrMem  <= '0';
        aluOp  <= "0000";

        case opcode is

            when "0110011" =>                 -- R-type
                we <= '1';

            when "0010011" =>                 -- I-type arithmétique
                we     <= '1';
                immSel <= '1';

            when "0000011" =>                 -- load
                we     <= '1';
                immSel <= '1';
                load   <= '1';
                aluOp  <= "0000";             -- adresse = rs1 + imm (ADD)

            when others =>
                null;
        end case;

        -- décodage de l'opération ALU (R et I seulement)
        if opcode = "0110011" or opcode = "0010011" then
            case funct3 is
                when "000" =>
                    if opcode = "0110011" and funct7 = "0100000" then
                        aluOp <= "0001";      -- SUB (R-type seulement)
                    else
                        aluOp <= "0000";      -- ADD / ADDI
                    end if;
                when "001" => aluOp <= "0010";   -- SLL / SLLI
                when "010" => aluOp <= "0011";   -- SLT / SLTI
                when "011" => aluOp <= "0100";   -- SLTU / SLTIU
                when "100" => aluOp <= "0101";   -- XOR / XORI
                when "101" =>
                    if funct7 = "0000000" then
                        aluOp <= "0110";      -- SRL / SRLI
                    else
                        aluOp <= "0111";      -- SRA / SRAI
                    end if;
                when "110" => aluOp <= "1000";   -- OR / ORI
                when "111" => aluOp <= "1001";   -- AND / ANDI
                when others => aluOp <= "1111";
            end case;
        end if;
    end process;

end architecture rtl;