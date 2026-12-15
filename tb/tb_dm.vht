-- ============================================================================
-- tb_dm.vht : testbench auto-verifiant du bloc DM
--
-- Un modele de reference (tableau de mots, fonction exp_word) transcrit
-- directement la spec des diapos 98-99. Chaque store est applique au DM puis
-- le mot lu (q) est compare au modele. A la fin, TOUTE la memoire est relue
-- pour detecter une ecriture parasite dans un autre mot.
--
-- Le transcript se termine par :
--   Test unitaire DM termine : N tests, 0 erreur(s)
-- ============================================================================
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_dm is
end entity tb_dm;

architecture sim of tb_dm is

  constant ADDR_BITS : natural := 8;
  constant DEPTH     : natural := 2**ADDR_BITS;

  signal clk   : std_logic := '0';
  signal addr  : std_logic_vector(31 downto 0) := (others => '0');
  signal data  : std_logic_vector(31 downto 0) := (others => '0');
  signal wrMem : std_logic_vector(3 downto 0)  := "0000";
  signal q     : std_logic_vector(31 downto 0);
  signal done  : boolean := false;

  function hex(v : std_logic_vector) return string is
    constant digits : string(1 to 16) := "0123456789ABCDEF";
    variable r : string(1 to v'length / 4);
    variable n : natural;
  begin
    for i in r'range loop
      n := to_integer(unsigned(v(v'high - 4*(i-1) downto v'high - 4*(i-1) - 3)));
      r(i) := digits(n + 1);
    end loop;
    return r;
  end function;

begin

  dut : entity work.dm
    generic map (ADDR_BITS => ADDR_BITS, INIT_FILE => "")
    port map (clk => clk, addr => addr, data => data, wrMem => wrMem, q => q);

  clk_gen : process
  begin
    while not done loop
      clk <= '0'; wait for 5 ns;
      clk <= '1'; wait for 5 ns;
    end loop;
    wait;
  end process;

  stim : process

    type word_array_t is array (0 to DEPTH-1) of std_logic_vector(31 downto 0);
    variable model    : word_array_t := (others => (others => '0'));
    variable nb_tests : natural := 0;
    variable nb_err   : natural := 0;

    -- Resultat attendu d'un store (spec diapos 98-99)
    function exp_word(old : std_logic_vector(31 downto 0);
                      d   : std_logic_vector(31 downto 0);
                      m   : std_logic_vector(3 downto 0))
      return std_logic_vector is
    begin
      case m is
        when "1111" => return d;                                   -- SW
        when "0011" => return old(31 downto 16) & d(15 downto 0);  -- SH bas
        when "1100" => return d(15 downto 0) & old(15 downto 0);   -- SH haut
        when "0001" => return old(31 downto 8)  & d(7 downto 0);   -- SB addr
        when "0010" => return old(31 downto 16) & d(7 downto 0) & old(7 downto 0);   -- SB addr+1
        when "0100" => return old(31 downto 24) & d(7 downto 0) & old(15 downto 0);  -- SB addr+2
        when "1000" => return d(7 downto 0) & old(23 downto 0);    -- SB addr+3
        when others => return old;                                 -- "0000" : lecture seule
      end case;
    end function;

    procedure check(name : string; got, expected : std_logic_vector(31 downto 0)) is
    begin
      nb_tests := nb_tests + 1;
      if got /= expected then
        nb_err := nb_err + 1;
        report "ERREUR " & name & " : q=" & hex(got) & " attendu=" & hex(expected)
          severity error;
      end if;
    end procedure;

    -- Applique un store (adresse en octets, donnee, masque) puis verifie le mot
    procedure do_store(name : string;
                       a    : natural;
                       d    : std_logic_vector(31 downto 0);
                       m    : std_logic_vector(3 downto 0)) is
      variable w : natural := (a / 4) mod DEPTH;
    begin
      wait until falling_edge(clk);
      addr  <= std_logic_vector(to_unsigned(a, 32));
      data  <= d;
      wrMem <= m;
      wait until rising_edge(clk);          -- ecriture
      wait for 1 ns;
      wrMem <= "0000";
      wait for 1 ns;
      model(w) := exp_word(model(w), d, m);
      check(name, q, model(w));
    end procedure;

  begin
    wait for 12 ns;

    -- Ecritures de mots, puis octets a chacun des 4 decalages
    do_store("SW  @000 11223344",  16#000#, x"11223344", "1111");
    do_store("SB  @000 (0001)",    16#000#, x"AABBCCDD", "0001");
    do_store("SB  @001 (0010)",    16#001#, x"AABBCCDE", "0010");
    do_store("SB  @002 (0100)",    16#002#, x"AABBCCDF", "0100");
    do_store("SB  @003 (1000)",    16#003#, x"AABBCCE0", "1000");

    -- Mots et demi-mots
    do_store("SW  @004 AABBCCDD",  16#004#, x"AABBCCDD", "1111");
    do_store("SH  @004 (0011)",    16#004#, x"12345678", "0011");
    do_store("SH  @006 (1100)",    16#006#, x"9ABCDEF0", "1100");

    -- Lecture seule : wrMem = "0000" ne doit rien modifier
    do_store("SW  @008 F0E1D2C3",  16#008#, x"F0E1D2C3", "1111");
    do_store("RO  @008 (0000)",    16#008#, x"55555555", "0000");

    -- SB / SH sur un mot deja ecrit
    do_store("SB  @00B (1000)",    16#00B#, x"000000A5", "1000");
    do_store("SH  @008 (0011)",    16#008#, x"0000FFFF", "0011");
    do_store("SH  @00A (1100)",    16#00A#, x"00000000", "1100");

    -- Dernier mot de la memoire
    do_store("SW  @3FC DEADBEEF",  16#3FC#, x"DEADBEEF", "1111");
    do_store("SB  @3FF (1000)",    16#3FF#, x"00000011", "1000");

    -- Les 2 bits de poids faible de addr sont ignores en lecture
    wait until falling_edge(clk);
    addr <= std_logic_vector(to_unsigned(16#007#, 32));   -- mot 1
    wait for 1 ns;
    check("lecture @007 == mot @004", q, model(1));

    -- Relecture complete : aucune ecriture parasite
    for w in 0 to DEPTH-1 loop
      addr <= std_logic_vector(to_unsigned(4*w, 32));
      wait for 1 ns;
      check("relecture mot " & integer'image(w), q, model(w));
    end loop;

    report "Test unitaire DM termine : " & integer'image(nb_tests) & " tests, "
           & integer'image(nb_err) & " erreur(s)";
    done <= true;
    wait;
  end process;

end architecture sim;
