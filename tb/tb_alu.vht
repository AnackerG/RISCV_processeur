library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_alu is
end entity tb_alu;

architecture sim of tb_alu is

	signal opA   : std_logic_vector(31 downto 0) := (others => '0');
	signal opB   : std_logic_vector(31 downto 0) := (others => '0');
	signal aluOp : std_logic_vector(3 downto 0)  := (others => '0');
	signal res   : std_logic_vector(31 downto 0);

begin

	uut : entity work.alu
		generic map (datawidth => 32)
		port map (opA => opA, opB => opB, aluOp => aluOp, res => res);

	stimulus : process

		procedure check (
			a    : in integer;
			b    : in integer;
			op   : in std_logic_vector(3 downto 0);
			exp  : in std_logic_vector(31 downto 0);
			name : in string
		) is
		begin
			opA   <= std_logic_vector(to_signed(a, 32));
			opB   <= std_logic_vector(to_signed(b, 32));
			aluOp <= op;
			wait for 10 ns;
			assert res = exp
				report "ERREUR " & name & " : resultat incorrect"
				severity error;
		end procedure;

		function s(v : integer) return std_logic_vector is
		begin
			return std_logic_vector(to_signed(v, 32));
		end function;

	begin
		check(10,  5, "0000", s(15),         "ADD");
		check(10,  5, "0001", s(5),          "SUB");
		check( 3,  4, "0010", s(48),         "SLL");     -- 3 << 4
		check(-2,  1, "0011", s(1),          "SLT");     -- -2 < 1
		check(-2,  1, "0100", s(0),          "SLTU");    -- 0xFFFFFFFE > 1
		check(12, 10, "0101", s(6),          "XOR");     -- 1100 xor 1010
		check(64,  3, "0110", s(8),          "SRL");     -- 64 >> 3
		check(-16, 2, "0111", s(-4),         "SRA");     -- -16 >>> 2
		check(12, 10, "1000", s(14),         "OR");
		check(12, 10, "1001", s(8),          "AND");

		report "Simulation ALU terminee" severity note;
		wait;
	end process;

end architecture sim;