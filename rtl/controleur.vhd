library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity controleur is
    generic (
        datawidth : integer := 32
    );
    port (
        instr    : in  std_logic_vector(datawidth - 1 downto 0);
        bRes     : in  std_logic;   -- resultat du comparateur BC
        aluOp    : out std_logic_vector(3 downto 0);
        we       : out std_logic;   -- ecriture dans le banc de registres
        immSel   : out std_logic;   -- 1 : opB = immediat, 0 : opB = BusB
        load     : out std_logic;   -- 1 : BusW = dmem, 0 : BusW = ALU
        wrMem    : out std_logic;   -- ecriture dmem (store)
		  Bsel     : out std_logic;
		  insType  : out std_logic_vector(2 downto 0);
		  pcLoad   : out std_logic 
    );
end entity controleur;

architecture rtl of controleur is

    alias funct7 : std_logic_vector(6 downto 0) is instr(31 downto 25);
    alias funct3 : std_logic_vector(2 downto 0) is instr(14 downto 12);
    alias opcode : std_logic_vector(6 downto 0) is instr(6 downto 0);


begin

    process(opcode, funct3, funct7, bRes)
    begin
        -- valeurs par defaut : instruction inconnue = rien ne s'ecrit
        we      <= '0';
        immSel  <= '0';
        load    <= '0';
        wrMem   <= '0';
        aluOp   <= "0000";
        Bsel    <= '0';
        insType <= "000";             -- 000 : I   001 : S   010 : B   (011 : U   100 : J)
        pcLoad  <= '0';

        case opcode is

            when "0110011" =>                 -- R-type
                we <= '1';

            when "0010011" =>                 -- I-type arithmetique
                we      <= '1';
                immSel  <= '1';
                insType <= "000";             -- immediat I

            when "0000011" =>                 -- load
                we      <= '1';
                immSel  <= '1';
                load    <= '1';
                aluOp   <= "0000";            -- adresse = rs1 + imm (ADD)
                insType <= "000";             -- immediat I

            when "0100011" =>                 -- store
                we      <= '0';               -- rien a ecrire dans le banc de registres
                immSel  <= '1';
                load    <= '0';
                wrMem   <= '1';               -- ecriture dmem
                aluOp   <= "0000";            -- adresse = rs1 + imm (ADD)
                insType <= "001";             -- immediat S

            when "1100011" =>                 -- branch
                we      <= '0';               -- rien a ecrire dans le banc de registres
                immSel  <= '1';               -- opB = immediat
                load    <= '0';
                wrMem   <= '0';               -- pas d'ecriture en memoire
                aluOp   <= "0000";            -- adresse cible = PC + imm (ADD)
                Bsel    <= '1';               -- opA = PC
                insType <= "010";             -- immediat B
                pcLoad  <= bRes;              -- branchement pris : le PC charge la sortie ALU

            when others =>
                null;
        end case;

        -- decodage de l'operation ALU (R et I seulement)
        -- encodage aluOp = {bit30, funct3}, identique a celui de l'ALU
        if opcode = "0110011" or opcode = "0010011" then
            case funct3 is
                when "000" =>
                    if opcode = "0110011" and funct7 = "0100000" then
                        aluOp <= "1000";      -- SUB (R-type seulement)
                    else
                        aluOp <= "0000";      -- ADD / ADDI
                    end if;
                when "001" => aluOp <= "0001";   -- SLL / SLLI
                when "010" => aluOp <= "0010";   -- SLT / SLTI
                when "011" => aluOp <= "0011";   -- SLTU / SLTIU
                when "100" => aluOp <= "0100";   -- XOR / XORI
                when "101" =>
                    if funct7 = "0000000" then
                        aluOp <= "0101";      -- SRL / SRLI
                    else
                        aluOp <= "1101";      -- SRA / SRAI
                    end if;
                when "110" => aluOp <= "0110";   -- OR / ORI
                when "111" => aluOp <= "0111";   -- AND / ANDI
                when others => aluOp <= "1111";
            end case;
        end if;
    end process;

end architecture rtl;