library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity compteur is end;

architecture arch_tb of compteur is

component single_port_ram_with_init is
	generic 
	(
		DATA_WIDTH : natural := 32;
		ADDR_WIDTH : natural := 3
	);
	port 
	(
		clk		: in std_logic;
		addr	: in natural range 0 to 2**ADDR_WIDTH - 1;
		data	: in std_logic_vector((DATA_WIDTH-1) downto 0);
		we		: in std_logic := '1';
		q		: out std_logic_vector((DATA_WIDTH -1) downto 0)
	);
end component;

constant clk_demi_periode : time := 5 ns;
signal clk_t   : std_logic := '0';
signal we_t    : std_logic := '1';
signal fini    : std_logic := '0';
signal addr_t  : natural range 0 to 7 := 0;
signal data_t  : std_logic_vector(31 downto 0) := (others => '0');
signal q_t     : std_logic_vector(31 downto 0);

begin

-- Instanciation de la mémoire (avec DATA_WIDTH => 32 et ADDR_WIDTH => 3 pour 8 mots)
ram_1 : single_port_ram_with_init 
	generic map (
		DATA_WIDTH => 32,
		ADDR_WIDTH => 3
	) 
	port map (
		clk  => clk_t,
		addr => addr_t,
		data => data_t,
		we   => we_t,
		q    => q_t
	);

-- Génération de l'horloge
clk_t <= not clk_t after clk_demi_periode when fini /= '1' else '0';

-- Processus de stimulation respectant la logique globale de votre modèle
stim_process: process
begin
	-- Phase 1 : Lecture initiale des 8 mots (adresse de 0 à 7, we à '0')
	we_t <= '0';
	addr_t <= 0; wait for 2 * clk_demi_periode;
	addr_t <= 1; wait for 2 * clk_demi_periode;
	addr_t <= 2; wait for 2 * clk_demi_periode;
	addr_t <= 3; wait for 2 * clk_demi_periode;
	addr_t <= 4; wait for 2 * clk_demi_periode;
	addr_t <= 5; wait for 2 * clk_demi_periode;
	addr_t <= 6; wait for 2 * clk_demi_periode;
	addr_t <= 7; wait for 2 * clk_demi_periode;

	-- Phase 2 : Écraser les valeurs avec (7 - Adresse) (we à '1')
	we_t <= '1';
	addr_t <= 0; data_t <= std_logic_vector(to_unsigned(7 - 0, 32)); wait for 2 * clk_demi_periode;
	addr_t <= 1; data_t <= std_logic_vector(to_unsigned(7 - 1, 32)); wait for 2 * clk_demi_periode;
	addr_t <= 2; data_t <= std_logic_vector(to_unsigned(7 - 2, 32)); wait for 2 * clk_demi_periode;
	addr_t <= 3; data_t <= std_logic_vector(to_unsigned(7 - 3, 32)); wait for 2 * clk_demi_periode;
	addr_t <= 4; data_t <= std_logic_vector(to_unsigned(7 - 4, 32)); wait for 2 * clk_demi_periode;
	addr_t <= 5; data_t <= std_logic_vector(to_unsigned(7 - 5, 32)); wait for 2 * clk_demi_periode;
	addr_t <= 6; data_t <= std_logic_vector(to_unsigned(7 - 6, 32)); wait for 2 * clk_demi_periode;
	addr_t <= 7; data_t <= std_logic_vector(to_unsigned(7 - 7, 32)); wait for 2 * clk_demi_periode;

	-- Phase 3 : Relecture des 8 mots mis à jour (we à '0')
	we_t <= '0';
	addr_t <= 0; wait for 2 * clk_demi_periode;
	addr_t <= 1; wait for 2 * clk_demi_periode;
	addr_t <= 2; wait for 2 * clk_demi_periode;
	addr_t <= 3; wait for 2 * clk_demi_periode;
	addr_t <= 4; wait for 2 * clk_demi_periode;
	addr_t <= 5; wait for 2 * clk_demi_periode;
	addr_t <= 6; wait for 2 * clk_demi_periode;
	addr_t <= 7; wait for 2 * clk_demi_periode;

	-- Fin de la simulation
	fini <= '1';
	wait;
end process;

end arch_tb;