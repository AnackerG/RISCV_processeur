library ieee;
use ieee.std_logic_1164.all;

entity controleur is
  generic (
    datawidth : integer := 32
  );
  port (
    instr   : in  std_logic_vector(datawidth - 1 downto 0);
    bRes    : in  std_logic;                      -- resultat du comparateur BC
    res10   : in  std_logic_vector(1 downto 0);   -- alu_res(1 downto 0)
    reset   : in  std_logic;
    aluOp   : out std_logic_vector(3 downto 0);   -- {bit30, funct3}
    we      : out std_logic;                      -- ecriture banc de registres
    immSel  : out std_logic;                      -- 1 : operande B = immediat
    load    : out std_logic;                      -- 1 : rd <- sortie LM
    wrMem   : out std_logic_vector(3 downto 0);   -- ecriture DM par octet
    Bsel    : out std_logic;                      -- 1 : operande A = PC
    insType : out std_logic_vector(2 downto 0);   -- type d'immediat
    pcLoad  : out std_logic                       -- 1 : PC <- sortie ALU
  );
end entity controleur;

architecture rtl of controleur is

  signal opcode : std_logic_vector(6 downto 0);
  signal funct3 : std_logic_vector(2 downto 0);

begin

  opcode <= instr(6 downto 0);
  funct3 <= instr(14 downto 12);

  process (instr, bRes, res10, reset, opcode, funct3)
  begin
    -- Valeurs par defaut
    aluOp   <= "0000";
    we      <= '0';
    immSel  <= '0';
    load    <= '0';
    wrMem   <= "0000";
    Bsel    <= '0';
    insType <= "000";
    pcLoad  <= '0';

    if reset = '0' then
      case opcode is

        when "0110011" =>                       -- R-type
          we    <= '1';
          aluOp <= instr(30) & funct3;

        when "0010011" =>                      -- I-type arithmetique
          we     <= '1';
          immSel <= '1';
          if funct3 = "101" then                -- SRLI / SRAI : bit 30 distingue
            aluOp <= instr(30) & funct3;
          else                                  -- bit 30 = bit de l'immediat
            aluOp <= '0' & funct3;
          end if;

        when "0000011" =>                      -- Load (adresse = rs1 + imm)
          we     <= '1';
          immSel <= '1';
          load   <= '1';

        when "0100011" =>                      -- Store (adresse = rs1 + imm)
          immSel  <= '1';
          insType <= "001";
          case funct3 is
            when "010" =>                       -- SW
              if res10 = "00" then
                wrMem <= "1111";
              end if;
            when "001" =>                       -- SH
              if res10 = "00" then
                wrMem <= "0011";
              elsif res10 = "10" then
                wrMem <= "1100";
              end if;
            when "000" =>                       -- SB
              case res10 is
                when "00"   => wrMem <= "0001";
                when "01"   => wrMem <= "0010";
                when "10"   => wrMem <= "0100";
                when "11"   => wrMem <= "1000";
                when others => wrMem <= "0000";
              end case;
            when others => null;
          end case;

        when "1100011" =>                      -- Branchement (cible = PC + imm)
          immSel  <= '1';
          Bsel    <= '1';
          insType <= "010";
          pcLoad  <= bRes;

        when others => null;                   -- JAL, JALR, AUIPC... non supportes
      end case;
    end if;
  end process;

end architecture rtl;