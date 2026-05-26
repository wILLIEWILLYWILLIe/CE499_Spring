//============================================================
//  pfd_mod : PFD with widened reset pulse
//------------------------------------------------------------
//  Same topology as pfd.sv (2 x DFF + NAND reset), but
//  a DLY4X1 is inserted in the reset path so that the
//  reset pulse is wide enough for the std-cell DFF master
//  to be fully cleared (and stay cleared after CK falls).
//
//  Structural Verilog -- cells are instantiated directly so
//  Genus cannot optimize the delay away.
//
//  Reset path : up & dn  -->  NAND2XL  -->  DLY4X1  -->  RN
//============================================================
`timescale 1ps/1ps

module pfd_mod (
    input  logic ref_clk,
    input  logic fb_clk,
    output logic up,
    output logic dn
);

    wire rst_n_raw;
    wire rst_n;

    // Combine the two outputs into an active-low reset.
    NAND2XL u_nand (
        .A (up),
        .B (dn),
        .Y (rst_n_raw)
    );

    // Widen the reset pulse so the FF can fully clear.
    (* dont_touch = "true" *)
    DLY4X1 u_dly (
        .A (rst_n_raw),
        .Y (rst_n)
    );

    // UP flip-flop : sampled by the reference clock.
    DFFRHQX1 u_up (
        .D  (1'b1),
        .CK (ref_clk),
        .RN (rst_n),
        .Q  (up)
    );

    // DOWN flip-flop : sampled by the feedback clock.
    DFFRHQX1 u_dn (
        .D  (1'b1),
        .CK (fb_clk),
        .RN (rst_n),
        .Q  (dn)
    );

endmodule
