# --- on repart d'une fenetre Wave vide ---
quietly WaveActivateNextPane {} 0
delete wave *

# --- horloge / reset ---
add wave -divider Horloge
add wave -label clk       /tb_processeur/clk
add wave -label reset_cpu /tb_processeur/reset_cpu

# --- fetch ---
add wave -divider Fetch
add wave -label PC          -radix unsigned /tb_processeur/uut_cpu/pc_out
add wave -label pc_we                       /tb_processeur/uut_cpu/pc_we
add wave -label pc_load                     /tb_processeur/uut_cpu/pc_load
add wave -label instruction -radix hex      /tb_processeur/uut_cpu/instruction

# --- controle ---
add wave -divider Controle
add wave -label imm_sel  /tb_processeur/uut_cpu/imm_sel
add wave -label load_sel /tb_processeur/uut_cpu/load_sel
add wave -label reg_we   /tb_processeur/uut_cpu/reg_we
add wave -label wrMem    -radix binary /tb_processeur/uut_cpu/wrMem
add wave -label alu_op   -radix binary /tb_processeur/uut_cpu/alu_op

# --- datapath ---
add wave -divider Datapath
add wave -label reg_busA -radix hex /tb_processeur/uut_cpu/reg_busA
add wave -label reg_busB -radix hex /tb_processeur/uut_cpu/reg_busB
add wave -label imm_ext  -radix hex /tb_processeur/uut_cpu/imm_ext
add wave -label alu_res  -radix hex /tb_processeur/uut_cpu/alu_res
add wave -label dmem_out -radix hex /tb_processeur/uut_cpu/dmem_out
add wave -label lm_out   -radix hex /tb_processeur/uut_cpu/lm_out
add wave -label wb_data  -radix hex /tb_processeur/uut_cpu/wb_data

# --- memoire de donnees DM (4 banques d'octets) ---
# widx = indice du mot (addr[9:2]) ; wd0..wd3 = octet presente a chaque banque
# (visible meme quand wrMem n'active pas la banque) ; bank0 = octet a addr,
# bank1 = addr+1, bank2 = addr+2, bank3 = addr+3. Developper un tableau pour
# voir le contenu de la memoire.
add wave -divider DM
add wave -label widx -radix unsigned /tb_processeur/uut_cpu/inst_dm/widx
add wave -label wd0  -radix hex      /tb_processeur/uut_cpu/inst_dm/wd0
add wave -label wd1  -radix hex      /tb_processeur/uut_cpu/inst_dm/wd1
add wave -label wd2  -radix hex      /tb_processeur/uut_cpu/inst_dm/wd2
add wave -label wd3  -radix hex      /tb_processeur/uut_cpu/inst_dm/wd3
add wave -label bank0 -radix hex     /tb_processeur/uut_cpu/inst_dm/bank0
add wave -label bank1 -radix hex     /tb_processeur/uut_cpu/inst_dm/bank1
add wave -label bank2 -radix hex     /tb_processeur/uut_cpu/inst_dm/bank2
add wave -label bank3 -radix hex     /tb_processeur/uut_cpu/inst_dm/bank3

# --- banque de registres (contenu interne) ---
add wave -divider Regbank
add wave -radix hex /tb_processeur/uut_cpu/inst_regbank/*

configure wave -signalnamewidth 1
configure wave -namecolwidth 160

run -all
wave zoom full
