library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_controleur is
end entity tb_controleur;

architecture sim of tb_controleur is

	constant datawidth : integer := 32;

	signal instr : std_logic_vector(datawidth - 1 downto 0) := (others => '0');
	signal aluOp : std_logic_vector(3 downto 0);
	signal we    : std_logic;
	signal load  : std_logic;

	constant OPCODE_R : std_logic_vector(6 downto 0) := "0110011";

	-- Construit une instruction de type R
	function make_r (
		funct7 : std_logic_vector(6 downto 0);
		rs2    : integer;
		rs1    : integer;
		funct3 : std_logic_vector(2 downto 0);
		rd     : integer
	) return std_logic_vector is
	begin
		return funct7
		     & std_logic_vector(to_unsigned(rs2, 5))
		     & std_logic_vector(to_unsigned(rs1, 5))
		     & funct3
		     & std_logic_vector(to_unsigned(rd, 5))
		     & OPCODE_R;
	end function;

begin

	uut : entity work.controleur
		generic map (datawidth => datawidth)
		port map (
			instr => instr,
			aluOp => aluOp,
			we    => we,
			load  => load
		);

	stimulus : process

		procedure check (
			i        : in std_logic_vector(31 downto 0);
			expected : in std_logic_vector(3 downto 0);
			name     : in string
		) is
		begin
			instr <= i;
			wait for 10 ns;
			assert aluOp = expected
				report "ERREUR " & name & " : aluOp incorrect"
				severity error;
			assert we = '1'
				report "ERREUR " & name & " : we devrait etre '1'"
				severity error;
			assert load = '0'
				report "ERREUR " & name & " : load devrait etre '0'"
				severity error;
		end procedure;

	begin
		check(make_r("0000000",  2,  1, "000",  3), "0000", "ADD");
		check(make_r("0100000",  5,  4, "000",  6), "0001", "SUB");
		check(make_r("0000000",  8,  7, "001",  9), "0010", "SLL");
		check(make_r("0000000", 11, 10, "010", 12), "0011", "SLT");
		check(make_r("0000000", 14, 13, "011", 15), "0100", "SLTU");
		check(make_r("0000000", 17, 16, "100", 18), "0101", "XOR");
		check(make_r("0000000", 20, 19, "101", 21), "0110", "SRL");
		check(make_r("0100000", 23, 22, "101", 24), "0111", "SRA");
		check(make_r("0000000", 26, 25, "110", 27), "1000", "OR");
		check(make_r("0000000", 29, 28, "111", 30), "1001", "AND");

		report "Simulation terminee" severity note;
		wait;
	end process;

end architecture sim;