library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;


entity lm is
    generic (
        DATA_WIDTH : natural := 32     
    );
    port (
        data    : in  std_logic_vector(DATA_WIDTH - 1 downto 0);
        funct3  : in  std_logic_vector(2 downto 0);
        res     : in  std_logic_vector(1 downto 0);   
        dataOut : out std_logic_vector(DATA_WIDTH - 1 downto 0)
    );
end entity lm;

architecture rtl of lm is
begin

    process(data, res, funct3)
        variable res_b : std_logic_vector(31 downto 0);
        variable res_h : std_logic_vector(31 downto 0);
    begin

       
        if res(1) = '0' then
            res_h(15 downto 0) := data(15 downto 0);
        else
            res_h(15 downto 0) := data(31 downto 16);
        end if;

     
        if (res_h(15) = '1') and (funct3(2) = '0') then
            res_h(31 downto 16) := x"FFFF";
        else
            res_h(31 downto 16) := x"0000";
        end if;

        -- res_b[7:0] : choix de l'octet dans le demi-mot (mux commande par res[0])
        if res(0) = '0' then
            res_b(7 downto 0) := res_h(7 downto 0);
        else
            res_b(7 downto 0) := res_h(15 downto 8);
        end if;

        -- res_b[31:8] : extension de l'octet (signe si funct3[2] = 0)
        if (res_b(7) = '1') and (funct3(2) = '0') then
            res_b(31 downto 8) := x"FFFFFF";
        else
            res_b(31 downto 8) := x"000000";
        end if;

        -- sortie : LB/LBU (00), LH/LHU (01), LW (10)
        case funct3(1 downto 0) is
            when "00"   => dataOut <= res_b;
            when "01"   => dataOut <= res_h;
            when "10"   => dataOut <= data;
            when others => dataOut <= (others => '0');
        end case;

    end process;

end architecture rtl;