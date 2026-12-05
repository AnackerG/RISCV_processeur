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
add wave -label instruction -radix hex      /tb_processeur/uut_cpu/instruction

# --- controle ---
add wave -divider Controle
add wave -label imm_sel  /tb_processeur/uut_cpu/imm_sel
add wave -label load_sel /tb_processeur/uut_cpu/load_sel
add wave -label reg_we   /tb_processeur/uut_cpu/reg_we
add wave -label wrMem    /tb_processeur/uut_cpu/wrMem

# --- datapath ---
add wave -divider Datapath
add wave -label alu_res  -radix hex /tb_processeur/uut_cpu/alu_res
add wave -label dmem_out -radix hex /tb_processeur/uut_cpu/dmem_out
add wave -label wb_data  -radix hex /tb_processeur/uut_cpu/wb_data

# --- banque de registres (contenu interne) ---
add wave -divider Regbank
add wave -radix hex /tb_processeur/uut_cpu/inst_regbank/*

configure wave -signalnamewidth 1
configure wave -namecolwidth 160

run -all
wave zoom full
