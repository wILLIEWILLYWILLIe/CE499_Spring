#============================================================
#  Genus synthesis script : PFD -> gsclib045 std cells
#  Run from .../CE499_Spring/syn :
#      source ../env.sh        (or: source /vol/eecs391/GPDK045/cadence231.env)
#      genus -f pfd_syn.tcl
#============================================================

# ---- 1. Library setup --------------------------------------
set GSC /vol/eecs391/GPDK045/gsclib045_all_v4.8/gsclib045/timing
set_db library [list $GSC/slow_vdd1v0_basicCells.lib]

# ---- 2. Read RTL -------------------------------------------
set_db hdl_language sv
read_hdl -sv ../sv/pfd.sv
elaborate pfd

# ---- 3. Constraints ----------------------------------------
read_sdc pfd.sdc

# ---- 4. Synthesize -----------------------------------------
syn_generic
syn_map
syn_opt

# ---- 5. Reports --------------------------------------------
report_gates  > reports/pfd_gates.rpt
report_area   > reports/pfd_area.rpt
report_timing > reports/pfd_timing.rpt

# ---- 6. Write outputs --------------------------------------
write_hdl       > outputs/pfd_netlist.v
write_sdc       > outputs/pfd.sdc

puts "==== cells used ===="
report_gates

exit
