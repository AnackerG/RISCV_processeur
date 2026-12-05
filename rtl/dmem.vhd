library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- Memoire de donnees :
--   * lecture asynchrone (combinatoire) : la donnee est disponible dans le
--     meme cycle que l'adresse, comme il le faut pour une load mono-cycle
--   * ecriture synchrone sur front montant de clk quand we = '1'
--   * adressage par mot de 32 bits
entity dmem is
    generic (
        DATA_WIDTH : natural := 32;
        ADDR_WIDTH : natural := 8
    );
    port (
        clk      : in  std_logic;
        address  : in  std_logic_vector(ADDR_WIDTH - 1 downto 0);
        data_in  : in  std_logic_vector(DATA_WIDTH - 1 downto 0);
        we       : in  std_logic;
        data_out : out std_logic_vector(DATA_WIDTH - 1 downto 0)
    );
end entity dmem;

architecture rtl of dmem is

    type ram_t is array (0 to 2**ADDR_WIDTH - 1) of std_logic_vector(DATA_WIDTH - 1 downto 0);

    -- contenu initial : zeros partout, sauf quelques valeurs de test
    function init_ram return ram_t is
        variable m : ram_t := (others => (others => '0'));
    begin
        m(0) := x"0000000A";   -- 10
        m(1) := x"00000014";   -- 20
        m(2) := x"FFFFFFFF";   -- -1
        m(3) := x"DEADBEEF";
        return m;
    end function;

    signal ram : ram_t := init_ram;

begin

    -- ecriture synchrone
    process(clk)
    begin
        if rising_edge(clk) then
            if we = '1' then
                ram(to_integer(unsigned(address))) <= data_in;
            end if;
        end if;
    end process;

    -- lecture asynchrone
    data_out <= ram(to_integer(unsigned(address)));

end architecture rtl;