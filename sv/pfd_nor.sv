//============================================================
//  pfd_nor : NOR-based PFD (no explicit DLY cell needed)
//------------------------------------------------------------
//  Each "PFD-style D-FF" is built from
//    3 x INVX1   (delay chain for clock edge detection)
//    1 x AND2X1  (rising-edge pulse generator)
//    2 x NOR2X1  (cross-coupled SR latch -- the "FF" itself)
//
//  The 3-inverter chain naturally produces ~150 ps of delay,
//  which is what makes the edge detector fire ONLY on a true
//  rising edge of the clock.  After the latch is reset, the
//  clock being held high does NOT re-set the output, because
//  the edge detector requires a fresh 0 -> 1 transition.
//  This is the trick that lets us drop the DLY in the reset
//  path.
//
//  Reset combination : NAND2XL + INVX1 -> active-high rst
//============================================================
`timescale 1ps/1ps

module pfd_nor (
    input  logic ref_clk,
    input  logic fb_clk,
    output logic up,
    output logic dn
);

    // ------------------------------------------------------------------
    //  Reset combination : rst goes HIGH when both up and dn are HIGH
    // ------------------------------------------------------------------
    wire rst_nand;
    wire rst;
    NAND2XL u_nand (.A(up),       .B(dn), .Y(rst_nand));
    INVX1   u_inv  (.A(rst_nand), .Y(rst));

    // ------------------------------------------------------------------
    //  UP "PFD D-FF" -- clocked by ref_clk
    // ------------------------------------------------------------------
    wire ref_d1, ref_d2, ref_d3;
    wire up_set;
    wire up_n;

    (* dont_touch = "true" *) INVX1   ui1 (.A(ref_clk), .Y(ref_d1));
    (* dont_touch = "true" *) INVX1   ui2 (.A(ref_d1),  .Y(ref_d2));
    (* dont_touch = "true" *) INVX1   ui3 (.A(ref_d2),  .Y(ref_d3));
    AND2X1  uae (.A(ref_clk), .B(ref_d3), .Y(up_set));   // narrow pulse on rising ref_clk
    NOR2X1  uql (.A(rst),     .B(up_n),   .Y(up));
    NOR2X1  uqn (.A(up_set),  .B(up),     .Y(up_n));

    // ------------------------------------------------------------------
    //  DOWN "PFD D-FF" -- clocked by fb_clk
    // ------------------------------------------------------------------
    wire fb_d1, fb_d2, fb_d3;
    wire dn_set;
    wire dn_n;

    (* dont_touch = "true" *) INVX1   di1 (.A(fb_clk), .Y(fb_d1));
    (* dont_touch = "true" *) INVX1   di2 (.A(fb_d1),  .Y(fb_d2));
    (* dont_touch = "true" *) INVX1   di3 (.A(fb_d2),  .Y(fb_d3));
    AND2X1  dae (.A(fb_clk),  .B(fb_d3), .Y(dn_set));
    NOR2X1  dql (.A(rst),     .B(dn_n),  .Y(dn));
    NOR2X1  dqn (.A(dn_set),  .B(dn),    .Y(dn_n));

endmodule
