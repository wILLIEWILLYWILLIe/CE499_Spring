#============================================================
#  Constraints for PFD synthesis
#  Both ref_clk and fb_clk are treated as clocks.
#  Adjust the period to your PLL target frequency.
#============================================================
set REF_PERIOD 1000   ;# 1000 ps = 1 GHz (example)

create_clock -name ref_clk -period $REF_PERIOD [get_ports ref_clk]
create_clock -name fb_clk  -period $REF_PERIOD [get_ports fb_clk]

# ref_clk and fb_clk are asynchronous to each other (that is the
# whole point of a PFD) -> do not time paths between them.
set_clock_groups -asynchronous \
    -group [get_clocks ref_clk] \
    -group [get_clocks fb_clk]

set_input_delay  0 -clock ref_clk [get_ports ref_clk]
set_input_delay  0 -clock fb_clk  [get_ports fb_clk]
set_output_delay 0 -clock ref_clk [get_ports {up dn}]
