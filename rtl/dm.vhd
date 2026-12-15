library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;

entity dm is
  generic (
    ADDR_BITS : natural := 8;
    INIT_FILE : string  := ""
  );
  port (
    clk   : in  std_logic;
    addr  : in  std_logic_vector(31 downto 0);
    data  : in  std_logic_vector(31 downto 0);
    wrMem : in  std_logic_vector(3 downto 0);
    q     : out std_logic_vector(31 downto 0)
  );
end entity dm;

architecture rtl of dm is

  constant DEPTH : natural := 2**ADDR_BITS;

  type byte_bank_t is array (0 to DEPTH-1) of std_logic_vector(7 downto 0);

  -- il lit des mots de 32 bits
  function parse_hex(l : string) return std_logic_vector is
    variable r     : std_logic_vector(31 downto 0) := (others => '0');
    variable start : natural := l'low;
    variable n     : natural := 0;
    variable d     : natural;
    variable ok    : boolean;
  begin
    for i in l'range loop                      
      if l(i) = 'x' or l(i) = 'X' then start := i + 1; end if;
    end loop;
    for i in start to l'high loop
      ok := true;
      case l(i) is
        when '0' to '9' => d := character'pos(l(i)) - character'pos('0');
        when 'a' to 'f' => d := character'pos(l(i)) - character'pos('a') + 10;
        when 'A' to 'F' => d := character'pos(l(i)) - character'pos('A') + 10;
        when others     => ok := false; d := 0;
      end case;
      if ok and n < 8 then
        r := r(27 downto 0) & std_logic_vector(to_unsigned(d, 4));
        n := n + 1;
      end if;
    end loop;
    return r;
  end function;

  impure function init_bank(b : natural) return byte_bank_t is
    file     f      : text;
    variable l      : line;
    variable bank   : byte_bank_t := (others => (others => '0'));
    variable w      : std_logic_vector(31 downto 0);
    variable idx    : natural := 0;
    variable status : file_open_status;
  begin
    if INIT_FILE'length > 0 then
      file_open(status, f, INIT_FILE, read_mode);
      if status = open_ok then
        while not endfile(f) and idx < DEPTH loop
          readline(f, l);
          if l'length > 0 then
            w := parse_hex(l.all);
            bank(idx) := w(8*b+7 downto 8*b);
            idx := idx + 1;
          end if;
        end loop;
        file_close(f);
      else
        report "dm : impossible d'ouvrir " & INIT_FILE severity warning;
      end if;
    end if;
    return bank;
  end function;

  signal bank0 : byte_bank_t := init_bank(0);   -- addr
  signal bank1 : byte_bank_t := init_bank(1);   -- addr+1
  signal bank2 : byte_bank_t := init_bank(2);   -- addr+2
  signal bank3 : byte_bank_t := init_bank(3);   -- addr+3

  signal widx : natural range 0 to DEPTH-1;     
  
  signal wd0, wd1, wd2, wd3 : std_logic_vector(7 downto 0);

begin

  widx <= to_integer(unsigned(addr(ADDR_BITS+1 downto 2)));

  wd0 <= data(7 downto 0);
  wd1 <= data(15 downto 8)  when (wrMem = "0011" or wrMem = "1111") else data(7 downto 0);
  wd2 <= data(23 downto 16) when  wrMem = "1111"                     else data(7 downto 0);
  wd3 <= data(31 downto 24) when  wrMem = "1111" else
         data(15 downto 8)  when  wrMem = "1100" else
         data(7 downto 0);

  process (clk)
  begin
    if rising_edge(clk) then
      if wrMem(0) = '1' then bank0(widx) <= wd0; end if;
      if wrMem(1) = '1' then bank1(widx) <= wd1; end if;
      if wrMem(2) = '1' then bank2(widx) <= wd2; end if;
      if wrMem(3) = '1' then bank3(widx) <= wd3; end if;
    end if;
  end process;

  q <= bank3(widx) & bank2(widx) & bank1(widx) & bank0(widx);

end architecture rtl;