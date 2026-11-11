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

ENTITY Dmem_vhd_tst IS
END Dmem_vhd_tst;
ARCHITECTURE Dmem_arch OF Dmem_vhd_tst IS
-- constants             
constant clk_demi_periode : time := 5 ns;
                                    
-- signals                                                   
SIGNAL addr : natural range 0 to 16 - 1:=0;
SIGNAL clk : STD_LOGIC:='0';
SIGNAL we : STD_LOGIC:='0';
SIGNAL fini : STD_LOGIC:='0';
SIGNAL data : std_logic_vector(31 downto 0):=(others =>'0');
SIGNAL q : STD_LOGIC_VECTOR(31 DOWNTO 0);
COMPONENT Dmem
	PORT (
   	addr	: in natural range 0 to 16 - 1;
	clk : IN STD_LOGIC;
	we : IN STD_LOGIC;
	data : IN STD_LOGIC_VECTOR(31 DOWNTO 0);
	q : OUT STD_LOGIC_VECTOR(31 DOWNTO 0)
	);
END COMPONENT;
BEGIN
	i1 : Dmem
	PORT MAP (
-- list connections between master ports and signals
	addr => addr,
	clk => clk,
	q => q,
	we => we,
	data => data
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
-- ( clk,addr )                                                 
-- variable declarations                                      
BEGIN  
--lecture initiale
      for i in 0 to 15 loop
            addr <= i;
            wait until rising_edge(clk);
            wait for 0 ns; -- laisse le temps à Q de se mettre à jour
        end loop;
--écriture
      we <= '1';
        for i in 0 to 15 loop
            addr <= i;
	    data  <= std_logic_vector(to_unsigned(15-i, 32));
            wait until rising_edge(clk);
        end loop;
 --lecture après écriture  
 	we <= '0';
       for i in 0 to 15 loop
            addr <= i;
            wait until rising_edge(clk);
            wait for 0 ns; -- laisse le temps à Q de se mettre à jour
        end loop;
        fini <= '1';
END PROCESS always;                                          
END Dmem_arch;
