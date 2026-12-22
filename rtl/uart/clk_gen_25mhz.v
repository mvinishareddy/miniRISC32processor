`timescale 1ns / 1ps
// 100 MHz board clock -> 25 MHz processor clock using the Artix-7 MMCM (no IP wizard needed).
// VCO = 100 MHz x 8 = 800 MHz ; CLKOUT0 = 800 / 32 = 25 MHz.
module clk_gen_25mhz(
    input  wire clk_in,      // 100 MHz
    output wire clk_out,     // 25 MHz (on a global clock buffer)
    output wire locked
);
    wire clkfb, clkfb_b, clk0;
    MMCME2_BASE #(
        .BANDWIDTH("OPTIMIZED"), .DIVCLK_DIVIDE(1),
        .CLKFBOUT_MULT_F(8.000), .CLKFBOUT_PHASE(0.000),
        .CLKIN1_PERIOD(10.000),
        .CLKOUT0_DIVIDE_F(32.000), .CLKOUT0_DUTY_CYCLE(0.500), .CLKOUT0_PHASE(0.000),
        .REF_JITTER1(0.010), .STARTUP_WAIT("FALSE")
    ) mmcm_i (
        .CLKIN1(clk_in), .CLKFBIN(clkfb_b), .CLKFBOUT(clkfb),
        .CLKOUT0(clk0), .LOCKED(locked), .PWRDWN(1'b0), .RST(1'b0)
    );
    BUFG bufg_fb  (.I(clkfb), .O(clkfb_b));
    BUFG bufg_out (.I(clk0),  .O(clk_out));
endmodule
