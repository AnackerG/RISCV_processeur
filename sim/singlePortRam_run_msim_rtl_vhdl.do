transcript on
if {[file exists rtl_work]} {
	vdel -lib rtl_work -all
}
vlib rtl_work
vmap work rtl_work

vcom -93 -work work {/home/gui/altera_lite/24.1std/quartus/bin/processeur.vhd}
vcom -93 -work work {/home/gui/altera_lite/24.1std/quartus/bin/regBank.vhd}
vcom -93 -work work {/home/gui/altera_lite/24.1std/quartus/bin/singlePortRam.vhd}
vcom -93 -work work {/home/gui/altera_lite/24.1std/quartus/bin/pc.vhd}
vcom -93 -work work {/home/gui/altera_lite/24.1std/quartus/bin/controleur.vhd}
vcom -93 -work work {/home/gui/altera_lite/24.1std/quartus/bin/alu.vhd}
vcom -93 -work work {/home/gui/altera_lite/24.1std/quartus/bin/mux2.vhd}
vcom -93 -work work {/home/gui/altera_lite/24.1std/quartus/bin/dmem.vhd}
vcom -93 -work work {/home/gui/altera_lite/24.1std/quartus/bin/lm.vhd}

vcom -93 -work work {/home/gui/altera_lite/24.1std/quartus/bin/simulation/questa/tb_processeur.vht}

vsim -t 1ps -L altera -L lpm -L sgate -L altera_mf -L altera_lnsim -L cyclonev -L cyclonev_hssi -L rtl_work -L work -voptargs="+acc"  tb_processeur

add wave *
view structure
view signals
run -all
