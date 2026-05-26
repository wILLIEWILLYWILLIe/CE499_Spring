#============================================================
#  Genus synthesis : pfd_mod -> gsclib045 netlist
#  Run with :
#      source env_genus.sh
#      genus -f syn/pfd_mod_syn.tcl
#============================================================

# ---- 1. Library setup --------------------------------------
set GSC /vol/eecs391/GPDK045/gsclib045_all_v4.8/gsclib045/timing
set_db library [list $GSC/slow_vdd1v0_basicCells.lib]

# ---- 2. Read RTL -------------------------------------------
set_db hdl_language sv
read_hdl -sv ../sv/pfd_mod.sv
elaborate pfd_mod

# ---- 3. Constraints ----------------------------------------
read_sdc pfd.sdc

# ---- 4. Make sure the reset delay survives optimisation ----
set_dont_touch [get_db hinsts u_dly]
set_dont_touch [get_db hinsts u_nand]

# ---- 5. Synthesize -----------------------------------------
syn_generic
syn_map
syn_opt

# ---- 6. Reports --------------------------------------------
report_gates  > reports/pfd_mod_gates.rpt
report_area   > reports/pfd_mod_area.rpt
report_timing > reports/pfd_mod_timing.rpt

# ---- 7. Write outputs --------------------------------------
write_hdl > outputs/pfd_mod_netlist.v
write_sdc > outputs/pfd_mod.sdc

puts "==== cells used ===="
report_gates

exit
