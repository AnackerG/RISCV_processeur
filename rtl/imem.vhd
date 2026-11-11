-- Copyright (C) 2025  Altera Corporation. All rights reserved.
-- Your use of Altera Corporation's design tools, logic functions 
-- and other software and tools, and any partner logic 
-- functions, and any output files from any of the foregoing 
-- (including device programming or simulation files), and any 
-- associated documentation or information are expressly subject 
-- to the terms and conditions of the Altera Program License 
-- Subscription Agreement, the Altera Quartus Prime License Agreement,
-- the Altera IP License Agreement, or other applicable license
-- agreement, including, without limitation, that your use is for
-- the sole purpose of programming logic devices manufactured by
-- Altera and sold by Altera or its authorized distributors.  Please
-- refer to the Altera Software License Subscription Agreements 
-- on the Quartus Prime software download page.

-- ***************************************************************************
-- This file contains a Vhdl test bench template that is freely editable to   
-- suit user's needs .Comments are provided in each section to help the user  
-- fill out necessary details.                                                
-- ***************************************************************************
-- Generated on "10/13/2026 10:49:59"
                                                            
-- Vhdl Test Bench template for design  :  Imem
-- 
-- Simulation tool : Questa Altera FPGA (VHDL)
-- 

LIBRARY ieee;                                               
USE ieee.std_logic_1164.all; 
USE ieee.numeric_std.all;                               

ENTITY Imem_vhd_tst IS
END Imem_vhd_tst;
ARCHITECTURE Imem_arch OF Imem_vhd_tst IS
-- constants             
constant clk_demi_periode : time := 5 ns;
                                    
-- signals                                                   
SIGNAL addr : natural range 0 to 64 - 1:=0;
SIGNAL clk : STD_LOGIC:='0';
SIGNAL fini : STD_LOGIC:='0';
SIGNAL q : STD_LOGIC_VECTOR(31 DOWNTO 0);
SIGNAl data	: std_logic_vector((31) downto 0);
SIGNAL we			:  std_logic := '1';
COMPONENT single_port_ram_with_init
	PORT (
		clk		: in std_logic;
		addr	: in natural range 0 to 63;
		data	: in std_logic_vector(31 downto 0);
		we		: in std_logic := '1';
		q		: out std_logic_vector( 31 downto 0)
	);
END COMPONENT;
BEGIN
	i1 : single_port_ram_with_init
	PORT MAP (
-- list connections between master ports and signals
	data => data,
	addr => addr,
	clk => clk,
	q => q
	);
clk <= not clk after clk_demi_periode when fini /= '1' else '0';
init : PROCESS                                               
-- variable declarations       
                              
BEGIN                                                        
        -- code that executes only once                      
WAIT;                                                       
END PROCESS init;
                                           
always : PROCESS                                              
-- optional sensitivity list                                  
 ( clk,addr )                                                 
-- variable declarations                                      
BEGIN                                                         
        -- code executes for every event on sensitivity list
		if falling_edge(clk) then
			--addr <= std_logic_vector(unsigned(addr)+1);
			addr <= addr + 1;
			data <= std_logic_vector(to_unsigned(15 - addr, 32));
		end if;
		--if unsigned(addr)=12 then fini <='1';
		if addr=12 then fini <='1';
		end if;
--WAIT;                                                        
END PROCESS always;                                          
END Imem_arch;
