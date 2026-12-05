library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_processeur is
end entity tb_processeur;

architecture sim of tb_processeur is

    constant CLK_PERIOD  : time    := 10 ns;
    constant PROG_CYCLES : natural := 150;   -- nb d'instructions du programme + marge

    ------------------------------------------------------------------
    -- Composants
    ------------------------------------------------------------------
    component processeur is
        port (clk : in std_logic; reset : in std_logic);
    end component;

    component alu is
        generic (datawidth : integer := 32);
        port (
            opA    : in  std_logic_vector(datawidth - 1 downto 0);
            opB    : in  std_logic_vector(datawidth - 1 downto 0);
            aluOp  : in  std_logic_vector(3 downto 0);
            opcode : in  std_logic_vector(6 downto 0);
            res    : out std_logic_vector(datawidth - 1 downto 0);
            we     : out std_logic;
            load   : out std_logic
        );
    end component;

    component regbank is
        generic (datawidth : integer := 32);
        port (
            RA, RB, RW : in  std_logic_vector(4 downto 0);
            BusW       : in  std_logic_vector(datawidth - 1 downto 0);
            BusA, BusB : out std_logic_vector(datawidth - 1 downto 0);
            WE         : in  std_logic;
            clk        : in  std_logic;
            reset      : in  std_logic
        );
    end component;

    ------------------------------------------------------------------
    -- Signaux communs : horloge + reset
    ------------------------------------------------------------------
    signal clk       : std_logic := '0';
    signal reset     : std_logic := '1';   -- reset du test unitaire (regbank + alu)
    signal reset_cpu : std_logic := '1';   -- reset du processeur : maintenu jusqu'a l'etape 3
    signal sim_done  : boolean   := false;

    ------------------------------------------------------------------
    -- Signaux du test unitaire (regbank + alu)
    ------------------------------------------------------------------
    signal ra, rb, rw     : std_logic_vector(4 downto 0) := (others => '0');
    signal busA, busB     : std_logic_vector(31 downto 0);
    signal opB_sig        : std_logic_vector(31 downto 0);  -- BusB (R) ou immediat (I / LOAD)
    signal imm_i          : std_logic_vector(31 downto 0);
    signal alu_res        : std_logic_vector(31 downto 0);
    signal alu_we, alu_ld : std_logic;
    signal alu_op         : std_logic_vector(3 downto 0) := (others => '0');
    signal opcode         : std_logic_vector(6 downto 0) := (others => '0');

    signal init_mode : std_logic := '1';
    signal init_val  : std_logic_vector(31 downto 0) := (others => '0');
    signal init_we   : std_logic := '0';
    signal busW      : std_logic_vector(31 downto 0);
    signal we_rb     : std_logic;

    ------------------------------------------------------------------
    -- Opcodes testes
    ------------------------------------------------------------------
    constant OPC_R    : std_logic_vector(6 downto 0) := "0110011";
    constant OPC_I    : std_logic_vector(6 downto 0) := "0010011";
    constant OPC_LOAD : std_logic_vector(6 downto 0) := "0000011";

    type opc_array is array (0 to 2) of std_logic_vector(6 downto 0);
    constant OPCODES : opc_array := (OPC_R, OPC_I, OPC_LOAD);

    ------------------------------------------------------------------
    -- Modele de reference
    -- aluOp = {bit30, funct3}
    -- R-type : ADD 0000, SUB 1000, SLL 0001, SLT 0010, SLTU 0011,
    --          XOR 0100, SRL 0101, SRA 1101, OR 0110, AND 0111
    -- I-type : ADDI 0000, SLLI 0001, SLTI 0010, SLTIU 0011, XORI 0100,
    --          SRLI 0101, SRAI 1101, ORI 0110, ANDI 0111  (pas de SUBI)
    -- LOAD   : l'ALU ne fait que le calcul d'adresse rs1 + imm (ADD, aluOp = 0000).
    --          funct3 (LB/LH/LW/LBU/LHU) ne concerne que la memoire de donnees,
    --          pas l'ALU : un seul aluOp est donc modelise ici.
    ------------------------------------------------------------------
    function is_known(op     : std_logic_vector(3 downto 0);
                      opcode : std_logic_vector(6 downto 0)) return boolean is
    begin
        case opcode is
            when "0110011" =>                      -- R-type
                case op is
                    when "0000" | "1000" | "0001" | "0010" | "0011" |
                         "0100" | "0101" | "1101" | "0110" | "0111" => return true;
                    when others => return false;
                end case;
            when "0010011" =>                      -- I-type (pas de SUB)
                case op is
                    when "0000" | "0001" | "0010" | "0011" |
                         "0100" | "0101" | "1101" | "0110" | "0111" => return true;
                    when others => return false;
                end case;
            when "0000011" =>                      -- LOAD : calcul d'adresse (ADD)
                case op is
                    when "0000" => return true;
                    when others => return false;
                end case;
            when others =>
                return false;
        end case;
    end function;

    function expected(op     : std_logic_vector(3 downto 0);
                      opcode : std_logic_vector(6 downto 0);
                      a, b   : std_logic_vector(31 downto 0)) return std_logic_vector is
        variable ua   : unsigned(31 downto 0) := unsigned(a);
        variable ub   : unsigned(31 downto 0) := unsigned(b);
        variable sa   : signed(31 downto 0)   := signed(a);
        variable sb   : signed(31 downto 0)   := signed(b);
        variable sh   : natural := to_integer(ub(4 downto 0));   -- shamt = imm[4:0]
        variable one  : std_logic_vector(31 downto 0) := (0 => '1', others => '0');
        variable zero : std_logic_vector(31 downto 0) := (others => '0');
    begin
        case opcode is

            when "0110011" =>                                     -- R-type
                case op is
                    when "0000" => return std_logic_vector(ua + ub);                     -- ADD
                    when "1000" => return std_logic_vector(ua - ub);                     -- SUB
                    when "0001" => return std_logic_vector(shift_left(ua, sh));          -- SLL
                    when "0010" => if sa < sb then return one; else return zero; end if; -- SLT
                    when "0011" => if ua < ub then return one; else return zero; end if; -- SLTU
                    when "0100" => return a xor b;                                       -- XOR
                    when "0101" => return std_logic_vector(shift_right(ua, sh));         -- SRL
                    when "1101" => return std_logic_vector(shift_right(sa, sh));         -- SRA
                    when "0110" => return a or b;                                        -- OR
                    when "0111" => return a and b;                                       -- AND
                    when others => return zero;
                end case;

            when "0010011" =>                                     -- I-type (b = immediat etendu)
                case op is
                    when "0000" => return std_logic_vector(ua + ub);                     -- ADDI
                    when "0001" => return std_logic_vector(shift_left(ua, sh));          -- SLLI
                    when "0010" => if sa < sb then return one; else return zero; end if; -- SLTI
                    when "0011" => if ua < ub then return one; else return zero; end if; -- SLTIU
                    when "0100" => return a xor b;                                       -- XORI
                    when "0101" => return std_logic_vector(shift_right(ua, sh));         -- SRLI
                    when "1101" => return std_logic_vector(shift_right(sa, sh));         -- SRAI
                    when "0110" => return a or b;                                        -- ORI
                    when "0111" => return a and b;                                       -- ANDI
                    when others => return zero;                                          -- (1000 : SUBI n'existe pas)
                end case;

            when "0000011" =>                                     -- LOAD : adresse = rs1 + imm
                case op is
                    when "0000" => return std_logic_vector(ua + ub);
                    when others => return zero;
                end case;

            when others =>
                return zero;
        end case;
    end function;

    type vec_t is record
        ra, rb : natural range 0 to 31;
    end record;
    type vec_array is array (natural range <>) of vec_t;

    -- Vecteurs de test : (RA, RB). Les registres 20..22 contiennent des motifs speciaux.
    constant VECTORS : vec_array := (
        (1, 2), (5, 3), (31, 1), (0, 0), (7, 7), (20, 21), (22, 1), (21, 2), (20, 20)
    );

begin

    ------------------------------------------------------------------
    -- Horloge
    ------------------------------------------------------------------
    clk <= not clk after CLK_PERIOD / 2 when not sim_done else '0';

    ------------------------------------------------------------------
    -- 1) Processeur complet (controleur + dmem + mux write-back inclus)
    ------------------------------------------------------------------
    uut_cpu : processeur
        port map (clk => clk, reset => reset_cpu);

    ------------------------------------------------------------------
    -- 2) Banc de test unitaire : regbank + alu
    ------------------------------------------------------------------
    busW  <= init_val when init_mode = '1' else alu_res;
    we_rb <= init_we  when init_mode = '1' else alu_we;

    -- Immediat I-type / LOAD : on reutilise les 12 bits bas de BusB, etendus en signe
    -- (dans le processeur reel : instruction(31 downto 20))
    imm_i   <= std_logic_vector(resize(signed(busB(11 downto 0)), 32));
    opB_sig <= imm_i when (opcode = OPC_I or opcode = OPC_LOAD) else busB;

    u_rb : regbank
        generic map (datawidth => 32)
        port map (RA => ra, RB => rb, RW => rw, BusW => busW,
                  BusA => busA, BusB => busB, WE => we_rb,
                  clk => clk, reset => reset);

    u_alu : alu
        generic map (datawidth => 32)
        port map (opA => busA, opB => opB_sig, aluOp => alu_op, opcode => opcode,
                  res => alu_res, we => alu_we, load => alu_ld);

    ------------------------------------------------------------------
    -- Stimuli
    ------------------------------------------------------------------
    stim : process
        variable known : boolean;
        variable exp   : std_logic_vector(31 downto 0);
        variable errors, tests : natural := 0;
    begin
        -- Reset initial
        reset <= '1';
        wait for 2 * CLK_PERIOD;
        wait until rising_edge(clk);
        reset <= '0';

        ----------------------------------------------------------------
        -- Etape 1 : initialiser la banque : registre i <- i
        ----------------------------------------------------------------
        report "Initialisation de la banque de registres (Ri = i)";
        init_mode <= '1';
        for i in 0 to 31 loop
            rw       <= std_logic_vector(to_unsigned(i, 5));
            init_val <= std_logic_vector(to_unsigned(i, 32));
            init_we  <= '1';
            wait until rising_edge(clk);
        end loop;

        rw <= "10100"; init_val <= x"FFFFFFFF"; wait until rising_edge(clk);  -- R20
        rw <= "10101"; init_val <= x"80000000"; wait until rising_edge(clk);  -- R21
        rw <= "10110"; init_val <= x"12345678"; wait until rising_edge(clk);  -- R22
        init_we <= '0';
        wait until rising_edge(clk);

        for i in 0 to 19 loop
            ra <= std_logic_vector(to_unsigned(i, 5));
            wait for 1 ns;
            assert to_integer(unsigned(busA)) = i
                report "Init KO : R" & integer'image(i) & " /= " & integer'image(i)
                severity error;
        end loop;

        ----------------------------------------------------------------
        -- Etape 2 : tester chaque instruction (R, I puis LOAD), sur plusieurs vecteurs
        ----------------------------------------------------------------
        init_mode <= '0';
        for k in OPCODES'range loop
            opcode <= OPCODES(k);

            case k is
                when 0      => report "=== Test des instructions de type R ===";
                when 1      => report "=== Test des instructions de type I ===";
                when others => report "=== Test des instructions LOAD (calcul d'adresse) ===";
            end case;

            for op in 0 to 15 loop
                alu_op <= std_logic_vector(to_unsigned(op, 4));
                wait for 1 ns;
                known := is_known(alu_op, opcode);

                if not known then
                    report "op=" & integer'image(op) & " non modelise pour cet opcode"
                        severity note;
                else
                    for v in VECTORS'range loop
                        ra <= std_logic_vector(to_unsigned(VECTORS(v).ra, 5));
                        rb <= std_logic_vector(to_unsigned(VECTORS(v).rb, 5));
                        rw <= "01111";                    -- destination : R15
                        wait for 2 ns;                    -- propagation combinatoire

                        exp := expected(alu_op, opcode, busA, opB_sig);

                        tests := tests + 1;
                        if alu_res /= exp then
                            errors := errors + 1;
                            report "ALU KO : opcode=" & integer'image(to_integer(unsigned(opcode))) &
                                   " op=" & integer'image(op) &
                                   " R" & integer'image(VECTORS(v).ra) &
                                   ", R" & integer'image(VECTORS(v).rb) &
                                   " -> " & integer'image(to_integer(unsigned(alu_res(30 downto 0)))) &
                                   " (bas 31 bits)" severity error;
                        end if;

                        -- ecriture dans R15 puis relecture
                        wait until rising_edge(clk);
                        wait for 1 ns;
                        ra <= "01111";
                        wait for 1 ns;
                        assert busA = exp
                            report "Write-back KO pour op=" & integer'image(op) severity error;
                    end loop;
                end if;
            end loop;
        end loop;

        report "Test unitaire termine : " & integer'image(tests) & " tests, "
               & integer'image(errors) & " erreur(s)";

        ----------------------------------------------------------------
        -- Etape 3 : processeur complet
        ----------------------------------------------------------------
        report "Lancement du programme IMEM";
        wait until rising_edge(clk);
        reset_cpu <= '0';                          -- le CPU demarre a l'adresse 0
        wait for PROG_CYCLES * CLK_PERIOD;

        report "Fin de simulation";
        sim_done <= true;
        wait;
    end process stim;

end architecture sim;
