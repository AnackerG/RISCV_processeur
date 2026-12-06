library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;


entity sm is
    generic (
        DATA_WIDTH : natural := 32      
    );
    port (
        data    : in  std_logic_vector(DATA_WIDTH - 1 downto 0);   -- rs2 : donnee a ecrire
        q       : in  std_logic_vector(DATA_WIDTH - 1 downto 0);   -- mot actuel de la dmem
        funct3  : in  std_logic_vector(2 downto 0);                -- SB 000, SH 001, SW 010
        res     : in  std_logic_vector(1 downto 0);                -- alu_res(1 downto 0)
        dataOut : out std_logic_vector(DATA_WIDTH - 1 downto 0)    -- mot a reecrire dans la dmem
    );
end entity sm;

architecture rtl of sm is
begin

    process(data, res, funct3, q)
        variable m_b : std_logic_vector(3 downto 0);
        variable m_h : std_logic_vector(3 downto 0);
        variable m   : std_logic_vector(3 downto 0);
    begin

        -- masque demi-mot : 0 = octet pris dans data, 1 = octet conserve (q)
        if res(1) = '0' then
            m_h := x"C";
        else
            m_h := x"3";
        end if;

        -- masque octet
        case res(1 downto 0) is
            when "00"   => m_b := x"E";
            when "01"   => m_b := x"D";
            when "10"   => m_b := x"B";
            when others => m_b := x"7";      -- "11"
        end case;

        case funct3(1 downto 0) is
            when "00"   => m := m_b;
            when "01"   => m := m_h;
            when "10"   => m := x"0";
            when others => m := x"F";        -- funct3 invalide : on n'ecrit rien
        end case;

        -- octet 0
        if (m(0) = '0') then
            dataOut(7 downto 0) <= data(7 downto 0);
        else
            dataOut(7 downto 0) <= q(7 downto 0);
        end if;

        -- octet 1
        if (m(1) = '0') then
            if (funct3(1) = '0') and (funct3(0) = '0') then      -- SB
                dataOut(15 downto 8) <= data(7 downto 0);
            else                                                 -- SH / SW
                dataOut(15 downto 8) <= data(15 downto 8);
            end if;
        else
            dataOut(15 downto 8) <= q(15 downto 8);
        end if;

        -- octet 2
        if (m(2) = '0') then
            if (funct3(1) = '0') then                            -- SB / SH
                dataOut(23 downto 16) <= data(7 downto 0);
            else                                                 -- SW
                dataOut(23 downto 16) <= data(23 downto 16);
            end if;
        else
            dataOut(23 downto 16) <= q(23 downto 16);
        end if;

        -- octet 3
        if (m(3) = '0') then
            case funct3(1 downto 0) is
                when "00"   => dataOut(31 downto 24) <= data(7 downto 0);     -- SB
                when "01"   => dataOut(31 downto 24) <= data(15 downto 8);    -- SH
                when "10"   => dataOut(31 downto 24) <= data(31 downto 24);   -- SW
                when others => dataOut(31 downto 24) <= q(31 downto 24);
            end case;
        else
            dataOut(31 downto 24) <= q(31 downto 24);
        end if;

    end process;

end architecture rtl;