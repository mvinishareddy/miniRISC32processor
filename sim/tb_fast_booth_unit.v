`timescale 1ns / 1ps
// Name: Madireddy Vinisha Reddy 24CS10105, Pedavalli Vyshnavi 24CS10047
// Self-checking unit test for the fast Booth multiplier (the * below is only the reference model).

module tb_fast_booth_unit;
    reg clk = 0, reset = 1, start = 0;
    reg signed [31:0] a = 0, b = 0;
    wire signed [63:0] p;
    wire busy, done;
    integer errors = 0, k;

    fast_booth_multiplier_32 dut (.clk(clk), .reset(reset), .start(start),
        .multiplicand(a), .multiplier(b), .product(p), .busy(busy), .done(done));

    always #5 clk = ~clk;

    task run(input signed [31:0] x, input signed [31:0] y);
        reg signed [63:0] exp;
        begin
            @(negedge clk); a = x; b = y; start = 1;
            @(negedge clk); start = 0;
            wait (done == 1'b1);
            @(negedge clk);
            exp = x * y;
            if (p !== exp) begin
                $display("FAIL: %0d x %0d = %0d, expected %0d", x, y, p, exp);
                errors = errors + 1;
            end
        end
    endtask

    initial begin
        repeat (2) @(negedge clk);
        reset = 0;
        run(13, -22); run(7, 9); run(-8, -8); run(0, 123456); run(123456, 0);
        run(32'h7fffffff, 2); run(-1, -1); run(100, 25); run(-100, 25); run(-100, -25);
        run(-32'sd2147483648, 1); run(-32'sd2147483648, -1); run(-32'sd2147483648, -32'sd2147483648);
        run(32'h7fffffff, 32'h7fffffff); run(32'h12345678, 32'hAAAAAAAA); run(32'h12345678, 32'h55555555);
        run(32'h0000FFFF, 32'hFFFF0000);
        for (k = 0; k < 2000; k = k + 1) run($random, $random);
        if (errors == 0) $display("PASS: fast Booth multiplier - all tests passed");
        else $display("FAIL: %0d errors", errors);
        $finish;
    end
    initial begin #5000000; $display("TIMEOUT"); $finish; end
endmodule
