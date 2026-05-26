# ####################################################################

#  Created by Genus(TM) Synthesis Solution 18.14-s037_1 on Mon May 18 21:11:27 CDT 2026

# ####################################################################

set sdc_version 2.0

set_units -capacitance 1000.0fF
set_units -time 1000.0ps

# Set the current design
current_design pfd

create_clock -name "ref_clk" -period 1000.0 -waveform {0.0 500.0} [get_ports ref_clk]
create_clock -name "fb_clk" -period 1000.0 -waveform {0.0 500.0} [get_ports fb_clk]
set_clock_groups -asynchronous -group [get_clocks ref_clk] -group [get_clocks fb_clk]
set_clock_gating_check -setup 0.0 
set_input_delay -clock [get_clocks ref_clk] -add_delay 0.0 [get_ports ref_clk]
set_input_delay -clock [get_clocks fb_clk] -add_delay 0.0 [get_ports fb_clk]
set_output_delay -clock [get_clocks ref_clk] -add_delay 0.0 [get_ports up]
set_output_delay -clock [get_clocks ref_clk] -add_delay 0.0 [get_ports dn]
set_wire_load_mode "enclosed"
set_dont_use [get_lib_cells slow_vdd1v0/HOLDX1]
