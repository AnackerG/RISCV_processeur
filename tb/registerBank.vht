library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity regbank_tb is
end entity regbank_tb;

architecture sim of regbank_tb is

    constant datawidth : integer := 32;
    constant T_CLK     : time    := 10 ns;

    signal RA    : std_logic_vector(4 downto 0) := (others => '0');
    signal RB    : std_logic_vector(4 downto 0) := (others => '0');
    signal RW    : std_logic_vector(4 downto 0) := (others => '0');
    signal BusW  : std_logic_vector(datawidth - 1 downto 0) := (others => '0');
    signal BusA  : std_logic_vector(datawidth - 1 downto 0);
    signal BusB  : std_logic_vector(datawidth - 1 downto 0);
    signal WE    : std_logic := '0';
    signal clk   : std_logic := '0';
    signal reset : std_logic := '0';

    signal sim_done : boolean := false;

    -- Valeur attendue dans le registre n : (31 - n), sauf x0 qui vaut toujours 0
    function expected(n : integer) return std_logic_vector is
    begin
        if n = 0 then
            return std_logic_vector(to_unsigned(0, datawidth));
        else
            return std_logic_vector(to_unsigned(31 - n, datawidth));
        end if;
    end function;

begin

    -- Instanciation du banc de registres
    uut : entity work.regbank
        generic map (datawidth => datawidth)
        port map (
            RA    => RA,
            RB    => RB,
            RW    => RW,
            BusW  => BusW,
            BusA  => BusA,
            BusB  => BusB,
            WE    => WE,
            clk   => clk,
            reset => reset
        );

    -- Génération de l'horloge
    clk_gen : process
    begin
        while not sim_done loop
            clk <= '0';
            wait for T_CLK / 2;
            clk <= '1';
            wait for T_CLK / 2;
        end loop;
        wait;
    end process;

    -- Stimuli et vérifications
    stim : process
        variable errors : integer := 0;
    begin
        ------------------------------------------------------------------
        -- Reset initial
        ------------------------------------------------------------------
        reset <= '1';
        wait for 2 * T_CLK;
        reset <= '0';
        wait until falling_edge(clk);

        ------------------------------------------------------------------
        -- Test 1 : écrire (31 - numéro du registre) dans les 32 registres
        -- (l'écriture dans x0 est tentée mais doit être ignorée)
        ------------------------------------------------------------------
        report "Test 1 : ecriture des 32 registres" severity note;
        WE <= '1';
        for i in 0 to 31 loop
            RW   <= std_logic_vector(to_unsigned(i, 5));
            BusW <= std_logic_vector(to_unsigned(31 - i, datawidth));
            wait until falling_edge(clk);   -- un front montant a lieu entre-temps
        end loop;
        WE <= '0';

        ------------------------------------------------------------------
        -- Test 2 : lecture 2 par 2 (x0/x16, x1/x17, ...) avec WE = '0'
        -- On présente aussi des données différentes sur BusW et on balaie RW
        -- pour vérifier que rien n'est écrit quand WE = '0'.
        ------------------------------------------------------------------
        report "Test 2 : lecture 2 par 2 avec WE = 0" severity note;
        BusW <= x"DEADBEEF";
        for i in 0 to 15 loop
            RA <= std_logic_vector(to_unsigned(i, 5));
            RB <= std_logic_vector(to_unsigned(i + 16, 5));
            RW <= std_logic_vector(to_unsigned(i, 5));
            wait until rising_edge(clk);    -- front d'horloge avec WE = '0'
            wait for 1 ns;                  -- laisser le temps à la lecture asynchrone

            if BusA /= expected(i) then
                errors := errors + 1;
                report "ERREUR BusA : x" & integer'image(i) &
                       " = " & integer'image(to_integer(unsigned(BusA))) &
                       " (attendu " & integer'image(to_integer(unsigned(expected(i)))) & ")"
                       severity error;
            end if;

            if BusB /= expected(i + 16) then
                errors := errors + 1;
                report "ERREUR BusB : x" & integer'image(i + 16) &
                       " = " & integer'image(to_integer(unsigned(BusB))) &
                       " (attendu " & integer'image(to_integer(unsigned(expected(i + 16)))) & ")"
                       severity error;
            end if;

            wait until falling_edge(clk);
        end loop;

        ------------------------------------------------------------------
        -- Test 3 (bonus) : le reset asynchrone remet tous les registres à 0
        ------------------------------------------------------------------
        report "Test 3 : reset asynchrone" severity note;
        reset <= '1';
        wait for 2 ns;
        for i in 0 to 15 loop
            RA <= std_logic_vector(to_unsigned(i, 5));
            RB <= std_logic_vector(to_unsigned(i + 16, 5));
            wait for 1 ns;
            if BusA /= x"00000000" or BusB /= x"00000000" then
                errors := errors + 1;
                report "ERREUR apres reset : x" & integer'image(i) &
                       " ou x" & integer'image(i + 16) & " non nul" severity error;
            end if;
        end loop;
        reset <= '0';

        ------------------------------------------------------------------
        -- Bilan
        ------------------------------------------------------------------
        if errors = 0 then
            report "SIMULATION TERMINEE : TOUS LES TESTS SONT PASSES" severity note;
        else
            report "SIMULATION TERMINEE : " & integer'image(errors) & " erreur(s)" severity failure;
        end if;

        sim_done <= true;
        wait;
    end process;

end architecture sim;