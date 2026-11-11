library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity regbank is
    generic (
        datawidth : integer := 32
    );
    port (
        RA    : in std_logic_vector(4 downto 0);
        RB    : in std_logic_vector(4 downto 0);
        RW    : in std_logic_vector(4 downto 0);
        BusW  : in std_logic_vector(datawidth - 1 downto 0);
        BusA  : out std_logic_vector(datawidth - 1 downto 0);
        BusB  : out std_logic_vector(datawidth - 1 downto 0);
        WE    : in std_logic;
        clk   : in std_logic;
        reset : in std_logic
    );
end entity regbank;

architecture rtl of regbank is

    type regtype is array (0 to 31) of std_logic_vector(datawidth - 1 downto 0);

    -- Valeurs initiales : le registre i contient la valeur i
    function init_regs return regtype is
        variable r : regtype;
    begin
        for i in 0 to 31 loop
            r(i) := std_logic_vector(to_unsigned(i, datawidth));
        end loop;
        return r;
    end function;

    signal regbank : regtype := init_regs;

begin

    -- Reset asynchrone (retour aux valeurs initiales) et ecriture synchrone
    process (clk, reset)
    begin
        if reset = '1' then
            regbank <= init_regs;
        elsif rising_edge(clk) then
            if WE = '1' then
                -- Le registre 0 (x0) est relie physiquement a 0, on protege son ecriture
                if unsigned(RW) /= 0 then
                    regbank(to_integer(unsigned(RW))) <= BusW;
                end if;
            end if;
        end if;
    end process;

    -- Lecture asynchrone : le registre 0 retourne toujours 0
    BusA <= (others => '0') when unsigned(RA) = 0 else regbank(to_integer(unsigned(RA)));
    BusB <= (others => '0') when unsigned(RB) = 0 else regbank(to_integer(unsigned(RB)));

end rtl;