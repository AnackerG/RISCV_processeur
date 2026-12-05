# racine du depot, deduite de l emplacement de ce script
set REPO [file normalize [file join [file dirname [file normalize [info script]]] ..]]

transcript on
if {[file exists rtl_work]} {
	vdel -lib rtl_work -all
}
vlib rtl_work
vmap work rtl_work

vcom -93 -work work "$REPO/rtl/TP1.vhd"

vcom -93 -work work "$REPO/tb/Imem.vht"

vsim -t 1ps -L altera -L lpm -L sgate -L altera_mf -L altera_lnsim -L cyclonev -L cyclonev_hssi -L rtl_work -L work -voptargs="+acc"  Imem_vhd_tst

add wave *
view structure
view signals
run -all
