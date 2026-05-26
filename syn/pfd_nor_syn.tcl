#============================================================
#  Genus synthesis : pfd_nor -> gsclib045 netlist
#  Source-level cells (NAND/NOR/INV/AND) are already chosen.
#  We only need Genus to elaborate and emit the netlist while
#  PRESERVING the inverter delay chain (which is functionally
#  useless from Genus's point of view, so it would be removed
#  by default).
#============================================================

set GSC /vol/eecs391/GPDK045/gsclib045_all_v4.8/gsclib045/timing
set_db library [list $GSC/slow_vdd1v0_basicCells.lib]

set_db hdl_language sv
read_hdl -sv ../sv/pfd_nor.sv
elaborate pfd_nor

read_sdc pfd.sdc

# ---- Protect the delay chain from being optimised away -----
foreach inst {ui1 ui2 ui3 di1 di2 di3 uae dae uql uqn dql dqn u_nand u_inv} {
    set_dont_touch [get_db hinsts $inst]
}

syn_generic
syn_map
syn_opt

report_gates  > reports/pfd_nor_gates.rpt
report_area   > reports/pfd_nor_area.rpt
report_timing > reports/pfd_nor_timing.rpt

write_hdl > outputs/pfd_nor_netlist.v
write_sdc > outputs/pfd_nor.sdc

puts "==== cells used ===="
report_gates

exit
