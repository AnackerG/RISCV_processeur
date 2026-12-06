library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity processeur is
    port (
        clk   : in std_logic;
        reset : in std_logic
    );
end entity processeur;

architecture rtl of processeur is

    component alu is
        generic (
            datawidth : integer := 32
        );
        port (
            opA    : in  std_logic_vector(datawidth - 1 downto 0);
            opB    : in  std_logic_vector(datawidth - 1 downto 0);
            aluOp  : in  std_logic_vector(3 downto 0);
            opcode : in  std_logic_vector(6 downto 0);
            res    : out std_logic_vector(datawidth - 1 downto 0);
            we     : out std_logic := '1';
            load   : out std_logic := '0'
        );
    end component alu;

    component regbank is
        generic (
            datawidth : integer := 32
        );
        port (
            RA    : in  std_logic_vector(4 downto 0);
            RB    : in  std_logic_vector(4 downto 0);
            RW    : in  std_logic_vector(4 downto 0);
            BusW  : in  std_logic_vector(datawidth - 1 downto 0);
            BusA  : out std_logic_vector(datawidth - 1 downto 0);
            BusB  : out std_logic_vector(datawidth - 1 downto 0);
            WE    : in  std_logic;
            clk   : in  std_logic;
            reset : in  std_logic
        );
    end component regbank;

    component pc_register is
        generic (
            N : natural := 32
        );
        port (
            clk          : in  std_logic;
            write_enable : in  std_logic;
            data_in      : in  std_logic_vector((N-1) downto 0);
            data_out     : out std_logic_vector(N-1 downto 0)
        );
    end component pc_register;

    component imem is
        generic (
            DATA_WIDTH : natural := 32;
            ADDR_WIDTH : natural := 8;
            MEM_DEPTH  : natural := 200;
            INIT_FILE  : string
        );
        port (
            address  : in  std_logic_vector(ADDR_WIDTH - 1 downto 0);
            Data_Out : out std_logic_vector(DATA_WIDTH - 1 downto 0)
        );
    end component imem;

    -- ATTENTION : les ports de dmem sont a adapter a ton fichier de memoire
    -- (singlePortRam.vhd ou autre)
    component dmem is
        port (
            clk      : in  std_logic;
            address  : in  std_logic_vector(7 downto 0);
            data_in  : in  std_logic_vector(31 downto 0);
            we       : in  std_logic;
            data_out : out std_logic_vector(31 downto 0)
        );
    end component dmem;

    component mux2 is
        generic (
            N : natural := 32
        );
        port (
            a, b    : in  std_logic_vector(N-1 downto 0);
            loadAcc : in  std_logic;
            y       : out std_logic_vector(N-1 downto 0)
        );
    end component mux2;
	 
	 
	 component lm is
		   generic (
			    DATA_WIDTH : natural := 32     
		   );
		   port (
			    data    : in  std_logic_vector(DATA_WIDTH - 1 downto 0);
			    funct3  : in  std_logic_vector(2 downto 0);
			    res     : in  std_logic_vector(1 downto 0);   
			    dataOut : out std_logic_vector(DATA_WIDTH - 1 downto 0)
		   );
    end component lm;
	 
	 component sm is
		   generic (
			  DATA_WIDTH : natural := 32     
			 );
			 port (
				  data    : in  std_logic_vector(DATA_WIDTH - 1 downto 0);
				  q       : in  std_logic_vector(DATA_WIDTH - 1 downto 0);
				  funct3  : in  std_logic_vector(2 downto 0);
				  res     : in  std_logic_vector(1 downto 0);   
				  dataOut : out std_logic_vector(DATA_WIDTH - 1 downto 0)
			 );
    end component sm;
	 

    component controleur is
        generic (
            datawidth : integer := 32
        );
        port (
            instr  : in  std_logic_vector(datawidth - 1 downto 0);
            aluOp  : out std_logic_vector(3 downto 0);
            we     : out std_logic;   -- ecriture dans le banc de registres
            immSel : out std_logic;   -- 1 : opB = immediat, 0 : opB = BusB
            load   : out std_logic;   -- 1 : BusW = dmem, 0 : BusW = ALU
            wrMem  : out std_logic    -- ecriture dmem (store, plus tard)
        );
    end component controleur;

    signal pc_out      : std_logic_vector(31 downto 0);
    signal pc_in       : std_logic_vector(31 downto 0) := (others => '0');
    signal rom_addr    : std_logic_vector(7 downto 0);
    signal instruction : std_logic_vector(31 downto 0);

    signal opcode      : std_logic_vector(6 downto 0);
    signal reg_busA    : std_logic_vector(31 downto 0);
    signal reg_busB    : std_logic_vector(31 downto 0);
    signal alu_res     : std_logic_vector(31 downto 0);
    signal reg_we      : std_logic;
    signal alu_op      : std_logic_vector(3 downto 0);
    signal imm_i       : std_logic_vector(31 downto 0);
    signal opB_in      : std_logic_vector(31 downto 0);
    signal pc_we       : std_logic;

    signal imm_sel     : std_logic;
    signal load_sel    : std_logic;
    signal wrMem       : std_logic;
    signal dmem_out    : std_logic_vector(31 downto 0);
    signal wb_data     : std_logic_vector(31 downto 0);
	 
	 signal lm_out : std_logic_vector(31 downto 0);
	 
	 signal sm_out : std_logic_vector(31 downto 0);
	 signal imm_s  : std_logic_vector(31 downto 0);

begin

    -- reset : le PC est force a 0 au prochain front d'horloge, sinon PC + 1
    pc_in <= (others => '0') when reset = '1' else
             std_logic_vector(unsigned(pc_out) + 1);

    pc_we <= '1' when reset = '1' else                -- le reset doit pouvoir charger 0
             '0' when is_x(instruction)               -- mot non initialise
                      or instruction = x"00000000"    -- ou vide
                      or unsigned(pc_out) >= 199 else -- fin de la memoire
             '1';

    -- le PC compte les instructions (+1), imem est adressee par mot
    rom_addr <= pc_out(7 downto 0);

    opcode <= instruction(6 downto 0);

    -- extension de signe de l'immediat I (12 bits -> 32 bits)
    imm_i <= std_logic_vector(resize(signed(instruction(31 downto 20)), 32));
	 
	 -- extension de signe de l'immediat S (12 bits -> 32 bits)
	 imm_s <= std_logic_vector(resize(signed(instruction(31 downto 25) & instruction(11 downto 7)), 32));

	-- choix de l'operande B : immediat S (store), immediat I (I, load) ou registre (R)
	 opB_in <= imm_s when (imm_sel = '1' and opcode = "0100011") else
				  imm_i when imm_sel = '1' else
				  reg_busB;

    inst_pc : pc_register
        generic map (
            N => 32
        )
        port map (
            clk          => clk,
            write_enable => pc_we,
            data_in      => pc_in,
            data_out     => pc_out
        );

    inst_rom : imem
        generic map (
            DATA_WIDTH => 32,
            ADDR_WIDTH => 8,
            MEM_DEPTH  => 200,
            INIT_FILE  => "/home/gui/altera_lite/24.1std/quartus/bin/codeMemoire/store_01.hex"
        )
        port map (
            address  => rom_addr,
            Data_Out => instruction
        );

    inst_ctrl : controleur
        generic map (
            datawidth => 32
        )
        port map (
            instr  => instruction,
            aluOp  => alu_op,
            we     => reg_we,
            immSel => imm_sel,
            load   => load_sel,
            wrMem  => wrMem
        );

    inst_regbank : regbank
        generic map (
            datawidth => 32
        )
        port map (
            RA    => instruction(19 downto 15),   -- rs1
            RB    => instruction(24 downto 20),   -- rs2
            RW    => instruction(11 downto 7),    -- rd
            BusW  => wb_data,                     -- sortie du mux (ALU ou dmem)
            BusA  => reg_busA,
            BusB  => reg_busB,
            WE    => reg_we,
            clk   => clk,
            reset => reset
        );

    inst_alu : alu
        generic map (
            datawidth => 32
        )
        port map (
            opA    => reg_busA,
            opB    => opB_in,
            aluOp  => alu_op,
            opcode => opcode,
            res    => alu_res,
            we     => open,    
            load   => open
        );

    inst_dmem : dmem
        port map (
            clk      => clk,
            address  => alu_res(9 downto 2),   -- adresse mot (alu_res est en octets)
            data_in  => sm_out,              
            we       => wrMem,
            data_out => dmem_out
        );

    inst_mux_wb : mux2
		 generic map (
			  N => 32
		 )
		 port map (
			  a       => alu_res,
			  b       => lm_out,      
			  loadAcc => load_sel,
			  y       => wb_data
		 );
	 
	 inst_lm : lm
    generic map (
        DATA_WIDTH => 32
    )
    port map (
        data    => dmem_out,                  
        funct3  => instruction(14 downto 12),
        res     => alu_res(1 downto 0),      
        dataOut => lm_out                     
    );
	 
	 inst_sm : sm
    generic map (DATA_WIDTH => 32)
    port map (
        data    => reg_busB,
        q       => dmem_out,
        funct3  => instruction(14 downto 12),
        res     => alu_res(1 downto 0),
        dataOut => sm_out
    );

end architecture rtl;