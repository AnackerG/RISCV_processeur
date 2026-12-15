-- ============================================================================
-- tb_controleur.vht : testbench auto-verifiant du controleur
--
-- Les instructions sont construites par des fonctions d'encodage (enc_r,
-- enc_i, enc_s, enc_b) pour eviter les erreurs de saisie hexadecimale.
-- Le transcript se termine par :
--   Test unitaire controleur termine : N tests, 0 erreur(s)
-- ============================================================================
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_controleur is
end entity tb_controleur;

architecture sim of tb_controleur is

  signal instr   : std_logic_vector(31 downto 0) := (others => '0');
  signal bRes    : std_logic := '0';
  signal res10   : std_logic_vector(1 downto 0) := "00";
  signal reset   : std_logic := '0';
  signal aluOp   : std_logic_vector(3 downto 0);
  signal we      : std_logic;
  signal immSel  : std_logic;
  signal load    : std_logic;
  signal wrMem   : std_logic_vector(3 downto 0);
  signal Bsel    : std_logic;
  signal insType : std_logic_vector(2 downto 0);
  signal pcLoad  : std_logic;

  constant OP_R      : std_logic_vector(6 downto 0) := "0110011";
  constant OP_I      : std_logic_vector(6 downto 0) := "0010011";
  constant OP_LOAD   : std_logic_vector(6 downto 0) := "0000011";
  constant OP_STORE  : std_logic_vector(6 downto 0) := "0100011";
  constant OP_BRANCH : std_logic_vector(6 downto 0) := "1100011";
  constant OP_JAL    : std_logic_vector(6 downto 0) := "1101111";

  function enc_r(f7 : std_logic_vector(6 downto 0); rs2, rs1 : natural;
                 f3 : std_logic_vector(2 downto 0); rd : natural)
    return std_logic_vector is
  begin
    return f7 & std_logic_vector(to_unsigned(rs2, 5)) & std_logic_vector(to_unsigned(rs1, 5))
           & f3 & std_logic_vector(to_unsigned(rd, 5)) & OP_R;
  end function;

  function enc_i(imm : std_logic_vector(11 downto 0); rs1 : natural;
                 f3 : std_logic_vector(2 downto 0); rd : natural;
                 op : std_logic_vector(6 downto 0))
    return std_logic_vector is
  begin
    return imm & std_logic_vector(to_unsigned(rs1, 5)) & f3
           & std_logic_vector(to_unsigned(rd, 5)) & op;
  end function;

  function enc_s(imm : std_logic_vector(11 downto 0); rs2, rs1 : natural;
                 f3 : std_logic_vector(2 downto 0))
    return std_logic_vector is
  begin
    return imm(11 downto 5) & std_logic_vector(to_unsigned(rs2, 5))
           & std_logic_vector(to_unsigned(rs1, 5)) & f3 & imm(4 downto 0) & OP_STORE;
  end function;

  function enc_b(imm : std_logic_vector(12 downto 0); rs2, rs1 : natural;
                 f3 : std_logic_vector(2 downto 0))
    return std_logic_vector is
  begin
    return imm(12) & imm(10 downto 5) & std_logic_vector(to_unsigned(rs2, 5))
           & std_logic_vector(to_unsigned(rs1, 5)) & f3 & imm(4 downto 1) & imm(11) & OP_BRANCH;
  end function;

begin

  dut : entity work.controleur
    port map (instr => instr, bRes => bRes, res10 => res10, reset => reset,
              aluOp => aluOp, we => we, immSel => immSel, load => load,
              wrMem => wrMem, Bsel => Bsel, insType => insType, pcLoad => pcLoad);

  stim : process
    variable nb_tests : natural := 0;
    variable nb_err   : natural := 0;

    procedure check(name    : string;
                    i       : std_logic_vector(31 downto 0);
                    r10     : std_logic_vector(1 downto 0);
                    br      : std_logic;
                    rst     : std_logic;
                    e_aluOp : std_logic_vector(3 downto 0);
                    e_we    : std_logic;
                    e_imm   : std_logic;
                    e_load  : std_logic;
                    e_wr    : std_logic_vector(3 downto 0);
                    e_bsel  : std_logic;
                    e_ity   : std_logic_vector(2 downto 0);
                    e_pcl   : std_logic) is
      variable ok : boolean;
    begin
      instr <= i; res10 <= r10; bRes <= br; reset <= rst;
      wait for 1 ns;
      nb_tests := nb_tests + 1;
      ok := aluOp = e_aluOp and we = e_we and immSel = e_imm and load = e_load
            and wrMem = e_wr and Bsel = e_bsel and insType = e_ity and pcLoad = e_pcl;
      if not ok then
        nb_err := nb_err + 1;
        report "ERREUR " & name severity error;
      end if;
    end procedure;

  begin
    wait for 1 ns;
    --        nom              instruction                                           res10 bRes rst  aluOp   we  imm load wrMem   bsel insTy  pcLoad
    -- R-type
    check("ADD",    enc_r("0000000", 3, 2, "000", 1),                                "00", '0', '0', "0000", '1','0','0', "0000", '0', "000", '0');
    check("SUB",    enc_r("0100000", 3, 2, "000", 1),                                "00", '0', '0', "1000", '1','0','0', "0000", '0', "000", '0');
    check("SRL",    enc_r("0000000", 3, 2, "101", 1),                                "00", '0', '0', "0101", '1','0','0', "0000", '0', "000", '0');
    check("SRA",    enc_r("0100000", 3, 2, "101", 1),                                "00", '0', '0', "1101", '1','0','0', "0000", '0', "000", '0');
    check("AND",    enc_r("0000000", 3, 2, "111", 1),                                "00", '0', '0', "0111", '1','0','0', "0000", '0', "000", '0');
    -- I-type arithmetique (bit 30 de l'immediat ne doit PAS donner SUB)
    check("ADDI +", enc_i(x"005", 2, "000", 1, OP_I),                                "00", '0', '0', "0000", '1','1','0', "0000", '0', "000", '0');
    check("ADDI -1",enc_i(x"FFF", 2, "000", 1, OP_I),                                "00", '0', '0', "0000", '1','1','0', "0000", '0', "000", '0');
    check("XORI -1",enc_i(x"FFF", 2, "100", 1, OP_I),                                "00", '0', '0', "0100", '1','1','0', "0000", '0', "000", '0');
    check("SLLI",   enc_i("000000000011", 2, "001", 1, OP_I),                        "00", '0', '0', "0001", '1','1','0', "0000", '0', "000", '0');
    check("SRLI",   enc_i("000000000011", 2, "101", 1, OP_I),                        "00", '0', '0', "0101", '1','1','0', "0000", '0', "000", '0');
    check("SRAI",   enc_i("010000000011", 2, "101", 1, OP_I),                        "00", '0', '0', "1101", '1','1','0', "0000", '0', "000", '0');
    -- Loads
    check("LW",     enc_i(x"008", 2, "010", 1, OP_LOAD),                             "00", '0', '0', "0000", '1','1','1', "0000", '0', "000", '0');
    check("LBU",    enc_i(x"003", 2, "100", 1, OP_LOAD),                             "11", '0', '0', "0000", '1','1','1', "0000", '0', "000", '0');
    -- Stores : SW
    check("SW 00",  enc_s(x"004", 3, 2, "010"),                                      "00", '0', '0', "0000", '0','1','0', "1111", '0', "001", '0');
    check("SW 01",  enc_s(x"004", 3, 2, "010"),                                      "01", '0', '0', "0000", '0','1','0', "0000", '0', "001", '0');
    check("SW 10",  enc_s(x"004", 3, 2, "010"),                                      "10", '0', '0', "0000", '0','1','0', "0000", '0', "001", '0');
    check("SW 11",  enc_s(x"004", 3, 2, "010"),                                      "11", '0', '0', "0000", '0','1','0', "0000", '0', "001", '0');
    -- Stores : SH
    check("SH 00",  enc_s(x"002", 3, 2, "001"),                                      "00", '0', '0', "0000", '0','1','0', "0011", '0', "001", '0');
    check("SH 01",  enc_s(x"002", 3, 2, "001"),                                      "01", '0', '0', "0000", '0','1','0', "0000", '0', "001", '0');
    check("SH 10",  enc_s(x"002", 3, 2, "001"),                                      "10", '0', '0', "0000", '0','1','0', "1100", '0', "001", '0');
    check("SH 11",  enc_s(x"002", 3, 2, "001"),                                      "11", '0', '0', "0000", '0','1','0', "0000", '0', "001", '0');
    -- Stores : SB
    check("SB 00",  enc_s(x"001", 3, 2, "000"),                                      "00", '0', '0', "0000", '0','1','0', "0001", '0', "001", '0');
    check("SB 01",  enc_s(x"001", 3, 2, "000"),                                      "01", '0', '0', "0000", '0','1','0', "0010", '0', "001", '0');
    check("SB 10",  enc_s(x"001", 3, 2, "000"),                                      "10", '0', '0', "0000", '0','1','0', "0100", '0', "001", '0');
    check("SB 11",  enc_s(x"001", 3, 2, "000"),                                      "11", '0', '0', "0000", '0','1','0', "1000", '0', "001", '0');
    -- Store avec immediat negatif (bit 30 de l'instruction a 1 : aluOp doit rester ADD)
    check("SW imm-",enc_s(x"FF8", 3, 2, "010"),                                      "00", '0', '0', "0000", '0','1','0', "1111", '0', "001", '0');
    -- Branchements
    check("BEQ pris",     enc_b("0000000001000", 3, 2, "000"),                       "00", '1', '0', "0000", '0','1','0', "0000", '1', "010", '1');
    check("BEQ non pris", enc_b("0000000001000", 3, 2, "000"),                       "00", '0', '0', "0000", '0','1','0', "0000", '1', "010", '0');
    check("BLTU pris",    enc_b("1111111110000", 3, 2, "110"),                       "00", '1', '0', "0000", '0','1','0', "0000", '1', "010", '1');
    -- Instruction non supportee (JAL) : repos, aucune ecriture
    check("JAL",    x"008000EF",                                                     "00", '1', '0', "0000", '0','0','0', "0000", '0', "000", '0');
    -- Reset : tout au repos meme sur un store / un branchement / un R-type
    check("RESET SW",  enc_s(x"004", 3, 2, "010"),                                   "00", '0', '1', "0000", '0','0','0', "0000", '0', "000", '0');
    check("RESET BEQ", enc_b("0000000001000", 3, 2, "000"),                          "00", '1', '1', "0000", '0','0','0', "0000", '0', "000", '0');
    check("RESET ADD", enc_r("0000000", 3, 2, "000", 1),                             "00", '0', '1', "0000", '0','0','0', "0000", '0', "000", '0');
    -- Fin du reset : le controleur redecode normalement
    check("POST-RESET SW", enc_s(x"004", 3, 2, "010"),                               "00", '0', '0', "0000", '0','1','0', "1111", '0', "001", '0');

    report "Test unitaire controleur termine : " & integer'image(nb_tests) & " tests, "
           & integer'image(nb_err) & " erreur(s)";
    wait;
  end process;

end architecture sim;
