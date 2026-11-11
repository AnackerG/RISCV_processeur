transcript on
if {[file exists rtl_work]} {
	vdel -lib rtl_work -all
}
vlib rtl_work
vmap work rtl_work

vcom -93 -work work {/home/gui/altera_lite/24.1std/quartus/bin/TP1.vhd}

vcom -93 -work work {/home/gui/altera_lite/24.1std/quartus/bin/simulation/questa/Imem.vht}

vsim -t 1ps -L altera -L lpm -L sgate -L altera_mf -L altera_lnsim -L cyclonev -L cyclonev_hssi -L rtl_work -L work -voptargs="+acc"  Imem_vhd_tst

add wave *
view structure
view signals
run -all
