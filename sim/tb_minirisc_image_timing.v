`timescale 1ns / 1ps
// Name: Madireddy Vinisha Reddy 24CS10105, Pedavalli Vyshnavi 24CS10047
// POST-IMPLEMENTATION TIMING SIMULATION testbench (fallback path, no UART).
// DUT = minirisc32_top only (uses nothing but its ports, so it works on the routed netlist).
// Expected image is written here as constants (testbench only - the design never sees them).

module tb_minirisc_image_timing;
    reg clk, reset;
    wire done;
    reg  [5:0] rd_addr;
    wire [7:0] rd_data;
    integer stable, i, errors;
    reg [7:0] exp [0:35];
    reg [7:0] got [0:35];

    minirisc32_top dut (.clk(clk), .reset(reset), .done(done), .rd_addr(rd_addr), .rd_data(rd_data));

    initial clk = 1'b0;
    always #20 clk = ~clk;                      // 40 ns, same as the XDC clock

    initial begin
        {exp[0],  exp[1],  exp[2],  exp[3],  exp[4],  exp[5]}  = {8'd16,8'd21,8'd22,8'd22,8'd21,8'd16};
        {exp[6],  exp[7],  exp[8],  exp[9],  exp[10], exp[11]} = {8'd21,8'd33,8'd42,8'd42,8'd33,8'd21};
        {exp[12], exp[13], exp[14], exp[15], exp[16], exp[17]} = {8'd22,8'd42,8'd62,8'd62,8'd42,8'd22};
        {exp[18], exp[19], exp[20], exp[21], exp[22], exp[23]} = {8'd22,8'd42,8'd62,8'd62,8'd42,8'd22};
        {exp[24], exp[25], exp[26], exp[27], exp[28], exp[29]} = {8'd21,8'd33,8'd42,8'd42,8'd33,8'd21};
        {exp[30], exp[31], exp[32], exp[33], exp[34], exp[35]} = {8'd16,8'd21,8'd22,8'd22,8'd21,8'd16};
        errors = 0; rd_addr = 0;
        reset = 1'b1;
        #400;                                   // long reset: lets GSR finish in the timing netlist
        @(negedge clk);
        reset = 1'b0;                           // release away from a rising edge

        stable = 0;                             // wait until done is high 3 clocks in a row
        while (stable < 3) begin
            @(negedge clk);
            if (done === 1'b1) stable = stable + 1; else stable = 0;
        end
        $display("done asserted at %0t", $time);

        for (i = 0; i < 36; i = i + 1) begin    // read all 36 outputs through the read-back port
            rd_addr = i; repeat (3) @(negedge clk);
            got[i] = rd_data;
            if (rd_data !== exp[i]) begin
                $display("FAIL: O[%0d] = %0d, expected %0d", i, rd_data, exp[i]); errors = errors + 1;
            end
        end
        $display("Filtered image read from data BRAM 64..99:");
        for (i = 0; i < 6; i = i + 1)
            $display("  %3d %3d %3d %3d %3d %3d", got[6*i], got[6*i+1], got[6*i+2], got[6*i+3], got[6*i+4], got[6*i+5]);

        #800;
        if (done !== 1'b1) begin $display("FAIL: done dropped after HALT"); errors = errors + 1; end
        for (i = 0; i < 36; i = i + 1) begin    // stable: nothing may change after HALT
            rd_addr = i; repeat (3) @(negedge clk);
            if (rd_data !== exp[i]) begin $display("FAIL: O[%0d] changed after HALT", i); errors = errors + 1; end
        end
        if (errors == 0) $display("PASS: all 36 outputs correct, HALT stable (post-implementation timing simulation)");
        else $display("FAIL: %0d error(s)", errors);
        $finish;
    end

    initial begin #20000000; $display("TIMEOUT: done never asserted"); $finish; end
endmodule
