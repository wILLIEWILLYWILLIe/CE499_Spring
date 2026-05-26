//============================================================
//  Testbench for the Phase Frequency Detector (PFD)
//------------------------------------------------------------
//  ref_clk / fb_clk are driven with a deliberate phase (and
//  frequency) difference so we can watch UP / DN respond:
//    - ref leads fb  -> UP pulses wide,  DN narrow
//    - fb  leads ref -> DN pulses wide,  UP narrow
//    - same phase    -> both pulses very short (dead zone)
//============================================================
`timescale 1ps/1ps

module tb_pfd;

    logic ref_clk = 1'b0;
    logic fb_clk  = 1'b0;
    logic up, dn;

    // ---- DUT --------------------------------------------------
    pfd dut (
        .ref_clk (ref_clk),
        .fb_clk  (fb_clk),
        .up      (up),
        .dn      (dn)
    );

    // ---- Clock periods ---------------------------------------
    localparam REF_PERIOD = 1000;   // 1 ns -> 1 GHz
    localparam FB_PERIOD  = 1000;

    // ---- Power-on: break the X-state at t=0 ------------------
    // up/dn start as X, so rst = up&dn = X and the FFs can lock
    // at X.  Force them to 0 briefly to give a known start.
    initial begin
        force dut.up = 1'b0;
        force dut.dn = 1'b0;
        #100;
        release dut.up;
        release dut.dn;
    end

    // ---- Clock generation ------------------------------------
    // ref_clk : free running
    initial forever #(REF_PERIOD/2) ref_clk = ~ref_clk;

    // fb_clk : starts 300 ps later -> ref leads fb at first.
    initial begin
        #300;
        forever #(FB_PERIOD/2) fb_clk = ~fb_clk;
    end

    // ---- Stimulus / monitoring -------------------------------
    initial begin
        $dumpfile("pfd.vcd");
        $dumpvars(0, tb_pfd);

        $display("   time   ref fb | up dn");
        $monitor("%8t  %b   %b  | %b  %b", $time, ref_clk, fb_clk, up, dn);

        #20000;   // run 20 ns
        $display("Simulation done.");
        $finish;
    end

endmodule
