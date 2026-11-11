library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_pc is
end entity;

architecture sim of tb_pc is
    constant N : natural := 32;
    constant clk_period : time := 10 ns;

    signal clk          : std_logic := '0';
    signal write_enable : std_logic := '0';
    signal data_in      : std_logic_vector(N-1 downto 0) := (others => '0');
    signal data_out     : std_logic_vector(N-1 downto 0);
begin

    -- Instanciation du registre (UUT) avec le bon nom d'entité : pc_register
    uut: entity pc_register
        generic map (N => N)
        port map (
            clk          => clk,
            write_enable => write_enable,
            data_in      => data_in,
            data_out     => data_out
        );

    -- Génération de l'horloge
    clk_process: process
    begin
        clk <= '0';
        wait for clk_period / 2;
        clk <= '1';
        wait for clk_period / 2;
    end process;

    -- Processus de stimulation
    stim_process: process
    begin
        -- Étape 1 : Écrire une valeur arbitraire
        write_enable <= '1';
        data_in <= x"12345678";
        wait for clk_period;

        -- Étape 2 : Vérifier que la valeur est conservée tant que Write_Enable = '0'
        write_enable <= '0';
        data_in <= x"AAAAAAAA"; 
        wait for 2 * clk_period;

        -- Étape 3 : Écraser cette valeur avec une autre
        write_enable <= '1';
        data_in <= x"DEADBEEF";
        wait for clk_period;

        -- Désactivation de l'écriture
        write_enable <= '0';
        wait for 2 * clk_period;

        wait;
    end process;

end sim;