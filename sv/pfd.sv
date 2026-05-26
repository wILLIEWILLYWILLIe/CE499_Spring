//============================================================
//  Phase Frequency Detector (PFD)
//------------------------------------------------------------
//  - Standard tri-state PFD: 2 x D-FF + reset combination.
//  - D is tied to 1'b1; the FF samples a logic-1 on each
//    rising clock edge.  UP follows ref_clk, DN follows fb_clk.
//  - When UP & DN are both high, both FFs are async-cleared.
//
//  Synthesis (Genus / gsclib045) maps each always_ff to a
//  DFF with asynchronous clear -> DFFRHQX1.
//  The reset combination (rst = up & dn) maps to a NAND2X1
//  driving the active-low RN pins.
//============================================================
module pfd (
    input  logic ref_clk,   // reference clock
    input  logic fb_clk,    // feedback clock (from divider / VCO)
    output logic up,        // UP  : ref leads  -> speed VCO up
    output logic dn         // DOWN: fb  leads  -> slow VCO down
);

    // Asynchronous reset: assert when both outputs are high.
    logic rst;
    assign rst = up & dn;

    // UP flip-flop : clocked by the reference clock.
    always_ff @(posedge ref_clk or posedge rst) begin
        if (rst) up <= 1'b0;
        else     up <= 1'b1;
    end

    // DOWN flip-flop : clocked by the feedback clock.
    always_ff @(posedge fb_clk or posedge rst) begin
        if (rst) dn <= 1'b0;
        else     dn <= 1'b1;
    end

endmodule
