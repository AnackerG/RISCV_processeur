library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity immext is
    port (
        instr   : in  std_logic_vector(31 downto 0);
        insType : in  std_logic_vector(2 downto 0);    -- 000 : I   001 : S   010 : B
        imm     : out std_logic_vector(31 downto 0)
    );
end entity immext;

architecture rtl of immext is
begin

    process(instr, insType)
        variable imm_b : std_logic_vector(12 downto 0);
    begin
        -- immediat B : imm[12] imm[11] imm[10:5] imm[4:1] imm[0]=0
        imm_b := instr(31) & instr(7) & instr(30 downto 25) & instr(11 downto 8) & '0';

        case insType is
            when "000" =>                                   -- I (12 bits)
                imm <= std_logic_vector(resize(signed(instr(31 downto 20)), 32));

            when "001" =>                                   -- S (12 bits)
                imm <= std_logic_vector(resize(signed(instr(31 downto 25) & instr(11 downto 7)), 32));

            when "010" =>                                   -- B (13 bits, bit 0 = 0)
                imm <= std_logic_vector(resize(signed(imm_b), 32));

            when others =>                                  -- U et J : pas encore geres
                imm <= (others => '0');
        end case;
    end process;

end architecture rtl;
